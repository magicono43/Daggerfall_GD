extends RefCounted
## Read-only local contact/route solver. Placement remains the only body writer.
const MAX_HALVINGS := 8

## Optional one-step totals shared by the planning and placement solvers.
class Work extends RefCounted:
	var follows := 0
	var follow_usec := 0
	var fragments := 0
	var attempts := 0
	var probes := 0
	var rays := 0
	var routes := 0
	var joins := 0
	var bridges := 0
	var redirects := 0
	var rounded := 0
var work: Work
var a: Node3D
var space: PhysicsDirectSpaceState3D
var dimensions := {}
var tuning := {}
var walk_y := 0.0
var ticket := {}
var shape: CapsuleShape3D
func _init(authority: Node3D) -> void: a = authority
func prepare(p: Dictionary, settings: Dictionary, layout: Dictionary = {}, ground: Dictionary = {}) -> void:
	walk_y = cos(deg_to_rad(ground.walk_degrees)) if not ground.is_empty() else 0.0
	dimensions = p; tuning = settings
	ticket = layout if not layout.is_empty() else a._state.ticket
	space = a.assembly.placement_space(ticket)
	shape = a._capsule(p)
func clear(position: Vector3) -> bool: return space != null and a._volume(space,shape,position,dimensions)
func route(from: Vector3, to: Vector3) -> bool:
	if work != null: work.routes += 1
	return clear(to) and a._route(space,shape,from,to,dimensions)
func ray(from: Vector3, to: Vector3) -> Dictionary:
	if work != null: work.rays += 1
	var q := PhysicsRayQueryParameters3D.create(from,to,0xffffffff)
	if is_instance_valid(a._actor): q.exclude = [a._actor.get_rid()]
	return space.intersect_ray(q)
func contact(hit: Dictionary, center: Vector3, offset := 0.0, identity_cache: Variant = null) -> Dictionary:
	if hit.is_empty(): return {}
	if not hit.has("collider") and hit.has("collider_id"): hit.collider = instance_from_id(hit.collider_id)
	var n: Vector3 = hit.get("normal",Vector3.ZERO)
	var point: Vector3 = hit.get("position",hit.get("point",Vector3.INF))
	if not point.is_finite() or not n.is_finite() or n.length() < 0.99 or absf(n.y) > tuning.wall_y: return {}
	if hit.has("point"):
		# Jolt's penetration witness can lie inside a convex shape's rounded
		# support margin. Anchor the radial normal to an actual surface witness
		# before testing joins; a penetration point is not a topological seam.
		var actual := ray(center+Vector3.UP*offset,point-n*(float(tuning.reach)+0.05))
		if actual.is_empty() or actual.collider_id != hit.get("collider_id"): return {}
		point = actual.position
		n = (center+Vector3.UP*offset-point).normalized()
		if absf(n.y) > tuning.wall_y: return {}
	var identity := {}
	if identity_cache is Dictionary and is_instance_valid(hit.get("collider")):
		var key := str(hit.collider.get_instance_id())+":"+str(hit.get("shape",-1))
		if not identity_cache.has(key): identity_cache[key] = a.assembly.climb_surface(ticket,hit)
		identity = identity_cache[key]
	else: identity = a.assembly.climb_surface(ticket,hit)
	if not identity.ok: return {}
	var separation := (center+Vector3.UP*offset).distance_to(point)
	if separation > dimensions.radius+tuning.reach+0.001: return {}
	return {"record":identity.record,"definition":identity.definition,"point":point,"normal":n.normalized(),"offset":offset}
func probe(center: Vector3, toward: Vector3, previous: Dictionary = {}, sample_offsets: Array = []) -> Dictionary:
	if work != null: work.probes += 1
	if space == null: return {}
	# The sphere gives true radial edge normals on convex facets. A thin ray alone
	# cannot find the Minkowski offset arc around the corner of a solid pillar.
	var sphere := SphereShape3D.new(); sphere.radius = dimensions.radius+tuning.reach
	var offsets: Array = [previous.get("offset",0.0)] if not previous.is_empty() else [0.0,dimensions.height*0.5-dimensions.radius,-dimensions.height*0.5+dimensions.radius]
	if not sample_offsets.is_empty(): offsets = sample_offsets
	for offset: float in offsets:
		var q: PhysicsShapeQueryParameters3D = a._query(sphere,center+Vector3.UP*offset,0.0)
		if a.assembly.has_method("climb_contact"):
			var closest := {}; var distance := INF
			for hit: Dictionary in space.intersect_shape(q,16):
				# Fresh contact must not claim an authored walking connector.
				# Existing grips and their restore probes keep their original witness.
				if previous.is_empty(): hit.climb_entry = true
				var candidate: Dictionary
				# The generated bed is owned by WORLD and has no LOC wall mesh.
				if walk_y > 0 and hit.collider is StaticBody3D and hit.collider.has_meta("terrain_pixel") and a.assembly.has_method("terrain_owner"):
					var terrain: RefCounted = a.assembly.terrain_owner(ticket)
					if terrain == null: continue
					candidate = terrain.incline_contact(hit,center+Vector3.UP*offset,sphere.radius,walk_y)
				else:
					candidate = a.assembly.climb_contact(ticket,hit,center+Vector3.UP*offset,sphere.radius,tuning.wall_y)
				if candidate.is_empty(): continue
				candidate.offset = offset
				var separation: float = (center+Vector3.UP*offset).distance_to(candidate.point)
				if separation < distance and (previous.is_empty() or connected(previous,candidate,center)):
					closest = candidate; distance = separation
			if not closest.is_empty(): return closest
			continue
		var rest := contact(space.get_rest_info(q),center,offset)
		if not rest.is_empty() and (previous.is_empty() or connected(previous,rest,center)): return rest
	var best := {}; var best_distance := INF
	var directions: Array[Vector3] = [toward.normalized()]
	if not previous.is_empty():
		for angle in [0.0,-15.0,15.0,-45.0,45.0,-90.0,90.0]: directions.append((-previous.normal).rotated(Vector3.UP,deg_to_rad(angle)))
	for direction in directions:
		var offset: float = offsets[0]
		var origin := center+Vector3.UP*offset
		var hit := ray(origin,origin+direction*(dimensions.radius+tuning.reach))
		if previous.is_empty() and not hit.is_empty() and a._connector(hit,ticket): continue
		var found := contact(hit,center,offset)
		if found.is_empty() or (not previous.is_empty() and not connected(previous,found,center)): continue
		var distance: float = center.distance_to(found.point)
		if distance < best_distance: best = found; best_distance = distance
	return best
func connected(old: Dictionary, next: Dictionary, center: Vector3) -> bool:
	if work != null: work.joins += 1
	# Identity equality never grants a disconnected portion of the same mesh.
	var distance: float = old.point.distance_to(next.point)
	# A shared geometric vertex is itself the connection witness. A ray aimed
	# exactly at a triangulated boundary can miss both half-open triangles.
	if distance <= tuning.join_tolerance*0.01: return true
	if distance <= tuning.stride*2.1+tuning.join_tolerance:
		var normal: Vector3 = (old.normal+next.normal).normalized()
		var midpoint: Vector3 = (old.point+next.point)*0.5
		# Even very near coplanar records need a real intervening surface. This
		# rejects an unrelated gap instead of interpreting reach as a bridge.
		var tolerance: float = tuning.join_tolerance+distance*0.5
		var witness := ray(midpoint+normal*(dimensions.radius+tuning.reach),midpoint-normal*tolerance)
		return not witness.is_empty() and witness.position.distance_to(midpoint) <= tolerance
	var n: Vector3 = old.normal; var m: Vector3 = next.normal
	var cosine := n.dot(m)
	if absf(cosine) > 0.99: return false
	# Concave contacts are separated. Project the active sphere centre onto
	# the two planes' intersection line, which can lean in all three axes.
	# The displacement lies in span(n,m) and must satisfy both plane equations.
	var sample := center+Vector3.UP*float(old.get("offset",0.0))
	var d := n.dot(old.point-sample)
	var e := m.dot(next.point-sample)
	var corner := sample+(n*(d-cosine*e)+m*(e-cosine*d))/(1.0-cosine*cosine)
	if sample.distance_to(corner) > dimensions.radius*1.65+tuning.reach: return false
	# Prove BOTH faces at the seam. A plane intersection, or a hit on the
	# other face of the same mesh, cannot bridge a gap.
	for c: Dictionary in [old,next]:
		var normal: Vector3 = c.normal
		var inset: Vector3 = (c.point-corner).normalized()*float(tuning.join_tolerance)*0.25
		var witness := contact(ray(corner+inset+normal*(dimensions.radius+tuning.reach),corner+inset-normal*tuning.join_tolerance),corner+inset+normal*(dimensions.radius+tuning.gap))
		if (witness.is_empty() or witness.record != c.record or witness.definition != c.definition
				or witness.normal.dot(normal) < 0.999 or witness.point.distance_to(corner) > tuning.join_tolerance): return false
	return true
func sample_bridge(center: Vector3, old: Dictionary, next: Dictionary) -> bool:
	if work != null: work.bridges += 1
	# Changing the capsule's height sample is a contact-frame change, not body
	# travel. Prove a continuous measured surface between the two witnesses;
	# sharing a collider, or touching both with a tall capsule, is insufficient.
	var count := maxi(1,ceili(old.point.distance_to(next.point)/float(tuning.stride)))
	var previous := old
	# One synchronous read-only strip borrows the same body/shape identity.
	# Validate it once per collider shape; discard this cache before returning
	# to placement. Points, normals, reach and every join remain measured.
	var identities := {}
	for i in range(1,count+1):
		var fraction := float(i)/count
		var offset := lerpf(float(old.offset),float(next.offset),fraction)
		var point: Vector3 = old.point.lerp(next.point,fraction)
		var normal: Vector3 = old.normal.lerp(next.normal,fraction).normalized()
		if normal.is_zero_approx(): return false
		var found := contact(ray(point+normal*(dimensions.radius+tuning.reach),point-normal*tuning.reach),center,offset,identities)
		if found.is_empty() or not connected(previous,found,center): return false
		previous = found
	return previous.record == next.record and previous.definition == next.definition and previous.point.distance_to(next.point) <= tuning.join_tolerance

func follow(from: Vector3, current: Dictionary, intent: Vector2, metres: float, preview := false) -> Dictionary:
	var started := Time.get_ticks_usec() if work != null else 0
	var position := from; var support := current.duplicate(true); var spent := 0.0; var blocked := false
	var fragments := 0
	while metres-spent > 0.00001:
		fragments += 1
		if fragments > ceili(metres/float(tuning.stride))*4+16: blocked = true; break
		var budget := minf(float(tuning.stride),metres-spent)
		var part := fragment(position,support,intent,budget)
		if part.is_empty():
			# A bevel and its shaft can limit different portions of the capsule.
			# Only reconsider height samples when the current frame cannot move.
			for offset: float in [0.0,dimensions.height*0.5-dimensions.radius,-dimensions.height*0.5+dimensions.radius]:
				if absf(offset-float(support.offset)) < 0.000001: continue
				var candidate := probe(position,-support.normal,{},[offset])
				if candidate.is_empty(): continue
				var alternative := fragment(position,candidate,intent,budget)
				if not alternative.is_empty() and sample_bridge(position,support,candidate): part = alternative; break
		if part.is_empty(): blocked = true; break
		position = part.position; support = part.contact; spent += part.distance
		# Continuation only asks whether a real fragment is possible. Placement
		# still solves from current geometry after the skill and activity callbacks.
		if preview: break
	if work != null:
		work.follows += 1
		work.follow_usec += Time.get_ticks_usec()-started
	return {"position":position,"contact":support,"distance":spent,"blocked":blocked}

func fragment(position: Vector3, support: Dictionary, intent: Vector2, budget: float) -> Dictionary:
	if work != null: work.fragments += 1
	var stride := budget
	var n: Vector3 = support.normal
	var right := Vector3.UP.cross(n).normalized()
	var up := n.cross(right).normalized()
	var direction := (right*intent.x-up*intent.y).normalized()
	var redirected := false
	# Reprojection follows measured contact, with every correction charged to
	# this fragment's travel budget. Bisection shortens near obstructed routes.
	for attempt in MAX_HALVINGS+1:
		if work != null: work.attempts += 1
		var target := position+direction*stride
		var offset_y: float = support.get("offset",0.0)
		var origin := target+Vector3.UP*offset_y
		var found := contact(ray(origin,origin-n*(dimensions.radius+tuning.reach)),target,offset_y) if redirected else probe(target,-n,support)
		if not found.is_empty():
			if not redirected and found.normal.dot(n) < 0.95 and direction.dot(found.normal) < -0.2:
				# At an inside corner the old tangent runs into the new wall.
				# Change the contact frame at the existing clear pose, then spend
				# the same fragment along the connected wall. No free travel.
				n = found.normal; support = found
				if work != null: work.redirects += 1
				right = Vector3.UP.cross(n).normalized(); up = n.cross(right).normalized()
				direction = (right*intent.x-up*intent.y).normalized(); redirected = true
				continue
			var offset: Vector3 = target+Vector3.UP*float(found.offset)-found.point
			var normal: Vector3 = found.normal
			var correction := normal*(float(dimensions.radius)+float(tuning.gap)-offset.dot(normal))
			target += correction
			# Reach can exceed one fragment. Close that separation progressively,
			# charging adhesion and tangent travel to the same speed budget. Requiring
			# the complete correction at once strands otherwise reachable grips.
			target = position+(target-position).limit_length(budget)
			var travel := position.distance_to(target)
			if travel > budget+0.000001:
				# Adding a short displacement to a single-precision world pose
				# can round the endpoint back outside the budget. Leave room
				# for one float rounding error before halving a clear stride.
				if work != null: work.rounded += 1
				var allowance := target.length()*5.96046448e-8 # 2^-24
				target = position+(target-position).limit_length(maxf(budget*0.5,budget-allowance))
				travel = position.distance_to(target)
			if travel <= budget+0.000001 and travel > 0.000001:
				if route(position,target):
					var verified := probe(target,-normal,found)
					if not verified.is_empty():
						return {"position":target,"contact":verified,"distance":travel}
				elif attempt == 0 and correction.length_squared() < 1e-10 and n.dot(normal) > 0.99999:
					# On a planar tangent every halving traverses the same initial
					# corridor. If even the last prefix is obstructed, change sample
					# now. Bends and adhesion still need their own projected tests.
					var shortest := stride/(1 << MAX_HALVINGS)
					if not route(position,position+direction*shortest): return {}
		stride *= 0.5
	return {}

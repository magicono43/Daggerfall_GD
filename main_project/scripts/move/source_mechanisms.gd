extends RefCounted
## Narrow production bridge for bounded source-mesh motion. LOC owns poses and
## progress; MOVE samples, validates collision and commits one eligible slice.
## No player transform is written here. Meshes, not envelopes, remain solid.
const Motion = preload("res://scripts/move/mechanism_motion.gd")
var loc: WeakRef
var states := {}
var query_shapes := {}
var shape_incarnations := {} # Query caches attest the exact admitted mesh resource.
var revision := 0
var proposal := {}
var acknowledged := 0 # Current sequence cursor, never a receipt collection.
var policy_id := ""
var faults := {}
var obstruction := {} # Current diagnostic only; replaced by the next query.
var groups := {} # Physical assemblies only. Dispatch and support are independent.
var supports := {}
var contacts := {}
var proposed_revision := -1
var membership := {}
var measure_motion := false # Opt-in, current aggregate; caller clears after measurement.
var costs := {}

func _record(name: String, since: int) -> void:
	var elapsed := Time.get_ticks_usec()-since
	costs[name+"_calls"] = costs.get(name+"_calls",0)+1
	costs[name+"_usec"] = costs.get(name+"_usec",0)+elapsed
	costs[name+"_max_usec"] = maxi(costs.get(name+"_max_usec",0),elapsed)

func _mesh_current(key: String, s: Dictionary) -> bool:
	return (not s.is_empty() and is_instance_valid(s.node) and is_instance_valid(s.body)
		and is_instance_valid(s.collision) and s.body.is_inside_tree()
		and s.body.get_parent() == s.node and s.collision.get_parent() == s.body
		and (int(s.body.collision_layer)&1) != 0 and not s.collision.disabled
		and s.collision.transform == Transform3D.IDENTITY and s.collision.shape != null
		and s.collision.shape.get_instance_id() == shape_incarnations.get(key)
		and s.collision.shape.get_meta("climb_pristine",false))

func _init(owner: Node) -> void: loc = weakref(owner)
func owner() -> Node: return loc.get_ref()
func service_binding() -> Dictionary:
	return {"role":"source-mechanism-motion","owner":"MOVE","lifetime":"session","required":true,"ready":true,"provider":self,"actor_activity":{"id":"source-mechanism-motion","roles":["motion"]}}
func activity_current(_request: Dictionary) -> bool: return owner() != null and owner().live()
func binding_current(core: RefCounted, scope: String) -> bool:
	return owner() != null and owner().assembly.core == core and owner().scope() == scope and owner().motion_provider == self
func _coordinator_call() -> bool:
	if owner() == null or not owner().live(): return false
	var a: Node = owner().assembly.core.placement
	var ground: RefCounted = a._ground_owner.get_ref() if a._ground_owner != null else null
	return ground != null and ground._busy and ground.mechanisms._busy and ground.mechanisms.provider != null and ground.mechanisms.provider.get_ref() == self and ground.scope == owner().scope()

func prepare_geometry() -> Dictionary:
	for key: String in owner()._states:
		var s: Dictionary = owner()._states[key]
		if s.motion_definition.is_empty(): continue
		if policy_id.is_empty(): policy_id = s.motion_definition.policy
		if policy_id != s.motion_definition.policy: return owner().fail("One source motion bridge requires a coherent collision policy.")
		if s.box.size.length() > 32.0 or s.box.size.x <= 0 or s.box.size.y <= 0 or s.box.size.z <= 0: return owner().fail("Source mesh exceeds the qualified finite 32 m envelope: "+key)
		var radial: float = s.centre.length()+s.box.size.length()*0.5
		if s.motion_definition.family == "rotation" and radial*absf(float(s.motion_definition.amount))/float(s.motion_definition.duration) > 6.4: return owner().fail("Control corner speed exceeds the bounded source sweep envelope: "+key)
		if s.motion_definition.family == "translation" and (s.node.get_parent().global_basis*Vector3.UP).distance_to(Vector3.UP) > 0.00001: return owner().fail("Source carriage requires a vertical placement frame: "+key)
		if not s.collision.shape is ConcavePolygonShape3D or s.collision.transform != Transform3D.IDENTITY: return owner().fail("Qualified original source triangle collision required: "+key)
		var points: PackedVector3Array = s.collision.shape.get_faces()
		if points.size() > 768: return owner().fail("Source motion collision exceeds the qualified 256-triangle envelope.")
		states[key] = s
		shape_incarnations[key] = s.collision.shape.get_instance_id()
		var shapes := []
		# Exact axis-aligned boxes are proved from six complete rectangular faces.
		# Everything else uses its actual triangle surface, with a 0.1 mm query
		# skin. These query prisms never replace installed source collision.
		var vertices := {}
		for p: Vector3 in points: vertices[p] = true
		var box_mesh := vertices.size() == 8 and points.size() == 36
		for p: Vector3 in vertices:
			var offset: Vector3 = (p-s.centre).abs()-s.box.size*0.5
			if offset.abs().length() > 0.00001: box_mesh = false
		if box_mesh:
			var faces := {}
			for at in range(0,points.size(),3):
				var normal := (points[at+1]-points[at]).cross(points[at+2]-points[at]).normalized()
				var axis := normal.abs().max_axis_index()
				if absf(normal[axis]) < 0.99999: box_mesh = false; break
				var face := str(axis)+"/"+str(points[at][axis])
				if not faces.has(face): faces[face] = []
				faces[face].append([points[at],points[at+1],points[at+2]])
			if faces.size() != 6: box_mesh = false
			for triangles: Array in faces.values():
				if triangles.size() != 2: box_mesh = false; break
				var shared := []; var corners := {}
				for p: Vector3 in triangles[0]: corners[p] = true; if p in triangles[1]: shared.append(p)
				for p: Vector3 in triangles[1]: corners[p] = true
				if corners.size() != 4 or shared.size() != 2: box_mesh = false; break
				var diagonal: Vector3 = (shared[0]-shared[1]).abs()
				if [diagonal.x,diagonal.y,diagonal.z].filter(func(n: float): return n > 0.00001).size() != 2: box_mesh = false; break
		if s.motion_definition.family == "rotation" and not box_mesh: return owner().fail("Local-axis source controls currently require proved rectangular collision geometry: "+key)
		if box_mesh: shapes.append({"shape":s.box,"transform":Transform3D(Basis.IDENTITY,s.centre)})
		else:
			for at in range(0,points.size(),3):
				var normal := (points[at+1]-points[at]).cross(points[at+2]-points[at]).normalized()*0.0001
				if normal.is_zero_approx(): continue
				var prism := ConvexPolygonShape3D.new(); var face := PackedVector3Array()
				for p: Vector3 in points.slice(at,at+3): face.append(p+normal); face.append(p-normal)
				prism.points = face
				shapes.append({"shape":prism,"transform":Transform3D.IDENTITY})
		query_shapes[key] = shapes
	var plan: Dictionary = owner().plan
	if not plan.ok or plan.indices.size() != states.size() or plan.policy != policy_id: return owner().fail("Incomplete source plan.")
	groups = plan.groups
	membership = plan.membership
	supports = plan.supports
	contacts = plan.contacts
	return {"ok":not states.is_empty()}

func _selected_groups() -> Dictionary:
	# Empty selection means full fallback (custom/unknown, recovery, etc).
	if get_script().resource_path != "res://scripts/move/source_mechanisms.gd" or not proposal.is_empty() or acknowledged != revision: return {}
	var p: Node = owner().assembly.core.placement
	if not p.has_method("prepared_player_queries") or not p.prepared_player_queries() or not is_instance_valid(p._shape) or not p._shape.shape is CapsuleShape3D or not is_instance_valid(p._actor): return {}
	var ground: RefCounted = p._ground_owner.get_ref()
	if ground.mechanisms.reconstruction_required or not ground.mechanisms.pending_commit.is_empty(): return {}
	var support: String = ground.mechanisms.attachment.get("support","")
	if (not support.is_empty() and not supports.values().has(support)) or not ground._platform.is_empty(): return {}
	var selected := {}
	var capsule: CapsuleShape3D = p._shape.shape
	var extent := Vector3(capsule.radius,capsule.height*0.5,capsule.radius)
	# Remote stationary meshes stay in the ordinary solid route and posture
	# casts. Include nearby supports even when the current foot has a gap.
	var nearby := AABB(p._actor.global_position-extent,extent*2).grow(0.5)
	for key: String in states:
		var s: Dictionary = states[key]
		if not s.motion.is_empty() or supports[key] == support or not is_instance_valid(s.node) or nearby.intersects(s.node.global_transform*AABB(s.centre-s.box.size*0.5,s.box.size)):
			selected[membership[key]] = true
	return selected

func _members(delta: float, selected: Dictionary = {}) -> Array:
	var members := []
	for key: String in owner().plan.indices:
		if not selected.is_empty() and not selected.has(membership[key]): continue
		var s: Dictionary = states[key]
		var elapsed: float = 0.0 if s.motion.is_empty() else minf(s.motion.duration,s.motion.elapsed+delta)
		var progress: float = (1.0 if s.open else 0.0) if s.motion.is_empty() else lerpf(s.motion.from,s.motion.to,elapsed/s.motion.duration)
		var from: Transform3D = s.node.global_transform
		var to: Transform3D = s.node.get_parent().global_transform*owner()._pose(s,progress)
		members.append({"key":key,"group":membership[key],"support":supports[key],"body":s.body,"collision":s.collision,"from":from,"to":to,"dimensions":s.box.size,"centre":s.centre,"elapsed":elapsed,"moving":not s.motion.is_empty(),"blocked":false,"definition":s.definition})
	return members

func _npc_at(m: Dictionary, occupants: Array, space: PhysicsDirectSpaceState3D, slices: int) -> bool:
	for occupant: Dictionary in occupants:
		var capsule := CapsuleShape3D.new(); capsule.height = occupant.height; capsule.radius = occupant.radius
		var q := PhysicsShapeQueryParameters3D.new(); q.shape = capsule; q.margin = 0.0001
		q.collision_mask = 0xffffffff & ~owner().TARGET_LAYER
		# Query the prospective source mesh by expressing the current upright
		# capsule in its admitted current frame. This uses the original mesh and
		# current owner pose, independently of the NPC's lagging physics proxy.
		for index in range(1,slices+1):
			var pose: Transform3D = m.from.interpolate_with(m.to,float(index)/slices)
			q.transform = m.from*pose.affine_inverse()*Transform3D(Basis.IDENTITY,occupant.position)
			var before := Time.get_ticks_usec() if measure_motion else 0
			var hits := space.intersect_shape(q,128)
			if measure_motion: _record("solid_overlap",before)
			if hits.size() == 128: return true
			for hit: Dictionary in hits:
				if hit.collider == m.body:
					obstruction = {"moving":m.key,"hit":occupant.actor,"class":"CharacterBody3D","from":m.from,"to":m.to,"current_owner_pose":true}
					return true
	return false

func _empty_sweep(m: Dictionary, space: PhysicsDirectSpaceState3D, excluded: Array[RID]) -> bool:
	# Only an empty conservative envelope can bypass exact surface sweeps.
	# NPC owner poses and simultaneous peers are checked independently.
	var bounds := swept_bounds(m)
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform.origin = bounds.get_center()
	q.collision_mask = 0xffffffff & ~owner().TARGET_LAYER
	q.exclude = excluded
	return space.intersect_shape(q,1).is_empty()

func _obstructed(members: Array, simultaneous: Array[RID] = []) -> bool:
	obstruction = {}
	var a: Node = owner().assembly
	var player: Node = a.core.placement._actor
	var excluded: Array[RID] = simultaneous.duplicate()
	for m: Dictionary in members:
		if m.body.get_rid() not in excluded: excluded.append(m.body.get_rid())
	if is_instance_valid(player): excluded.append(player.get_rid())
	var space: PhysicsDirectSpaceState3D = a.placement_space(owner().ticket)
	var npc: Node = a.core.enemies.placement
	# A first-hit cast cannot be repaired by discarding its first witness.
	# Install the same owner exclusion for envelope, cast and final overlap.
	var passes: bool = is_instance_valid(npc) and npc.has_method("exclude_enemies") and owner().source_passes_enemies and npc.exclude_enemies(owner().scope(),owner().ticket,excluded)
	for m: Dictionary in members:
		if m.from == m.to: continue
		var s: Dictionary = states[m.key]
		var angle: float = m.from.basis.get_rotation_quaternion().angle_to(m.to.basis.get_rotation_quaternion())
		var corner: float = m.dimensions.length()*0.5+m.centre.length()
		var slices := maxi(1,maxi(ceili((m.from.origin.distance_to(m.to.origin)+corner*angle)/0.01),ceili(angle/deg_to_rad(1.0))))
		if slices > 64: return true
		if not passes and is_instance_valid(npc):
			var local := AABB(m.centre-m.dimensions*0.5,m.dimensions)
			var bounds: AABB = (m.from*local).merge(m.to*local).grow(corner*angle+0.005)
			if _npc_at(m,npc.source_occupants(owner().scope(),owner().ticket,bounds),space,slices): return true
		if query_shapes[m.key].size() > 1:
			var started := Time.get_ticks_usec() if measure_motion else 0
			var empty := _empty_sweep(m,space,excluded)
			if measure_motion:
				_record("envelope",started)
				if empty: costs.prism_skips = costs.get("prism_skips",0)+1
			if empty: continue
		var linear: bool = m.from.basis == m.to.basis
		if linear: slices = 1 # Exact continuous translation of each cached convex primitive.
		var q := PhysicsShapeQueryParameters3D.new()
		q.collision_mask = 0xffffffff & ~owner().TARGET_LAYER
		q.exclude = excluded
		q.margin = 0.0001
		for index in range(1,slices+1):
			for primitive: Dictionary in query_shapes[m.key]:
				q.shape = primitive.shape
				q.transform = m.from.interpolate_with(m.to,float(index)/slices)*primitive.transform
				if linear:
					q.transform = m.from*primitive.transform; q.motion = m.to.origin-m.from.origin
					var begin := Time.get_ticks_usec() if measure_motion else 0
					var swept := space.cast_motion(q)
					if measure_motion: _record("solid_cast",begin)
					if swept.size() != 2: return true
					if swept[0] < 1.0:
						q.transform.origin += q.motion*swept[1]; q.motion = Vector3.ZERO
						var witnesses := space.intersect_shape(q,1)
						var hit: Dictionary = witnesses[0] if not witnesses.is_empty() else {}
						obstruction = {"moving":m.key,"hit":a._hit_record(hit.collider,int(hit.shape)) if hit.get("collider") is StaticBody3D else "actor" if not hit.is_empty() else "continuous-sweep","class":hit.collider.get_class() if not hit.is_empty() else "solid","from":m.from,"to":m.to}
						return true
					q.motion = Vector3.ZERO; q.transform = m.to*primitive.transform
				var before := Time.get_ticks_usec() if measure_motion else 0
				var hits := space.intersect_shape(q,128)
				if measure_motion: _record("solid_overlap",before)
				if hits.size() == 128: return true
				for hit: Dictionary in hits:
					var key: String = a._hit_record(hit.collider,int(hit.shape)) if hit.collider is StaticBody3D else "actor"
					if key in s.sweep_contacts: continue
					obstruction = {"moving":m.key,"hit":key,"class":hit.collider.get_class(),"from":m.from,"to":m.to}
					return true
	return false

## A stationary group away from the current player needs no motion proposal or
## acknowledgement. Native shapes stay solid. This proof never crosses a call.
func mechanism_idle(context: Dictionary) -> bool:
	if get_script().resource_path != "res://scripts/move/source_mechanisms.gd" or not _coordinator_call() or not binding_current(owner().assembly.core,context.get("session","")): return false
	if not proposal.is_empty() or acknowledged != revision or not owner().chains.is_empty() or states.is_empty(): return false
	var placement: Node = owner().assembly.core.placement
	if not placement.has_method("prepared_player_queries") or placement.prepared_player_queries() != true: return false
	var ground: RefCounted = placement._ground_owner.get_ref()
	if not ground._platform.is_empty(): return false
	var player: CharacterBody3D = placement._actor
	if not is_instance_valid(player) or not is_instance_valid(placement._shape) or not placement._shape.shape is CapsuleShape3D: return false
	var shape: CapsuleShape3D = placement._shape.shape
	var extent := Vector3(shape.radius,shape.height*0.5,shape.radius)
	var player_bounds := AABB(player.global_position-extent,extent*2)
	for key: String in states:
		var s: Dictionary = states[key]
		if not s.motion.is_empty() or not _mesh_current(key,s) or not is_same(owner()._states.get(key),s): return false
		var expected: Transform3D = s.node.get_parent().global_transform*owner()._pose(s,1.0 if s.open else 0.0)
		if not Motion.same_physics_transform(s.node.global_transform,expected) or not Motion.same_physics_transform(s.body.global_transform,expected) or not Motion.same_physics_transform(PhysicsServer3D.body_get_state(s.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM),expected): return false
		var bounds: AABB = expected*AABB(s.centre-s.box.size*0.5,s.box.size)
		if player_bounds.intersects(bounds.grow(preload("res://scripts/data/layout_geometry_frame.gd").POSITION_TOLERANCE)): return false
	return true

static func swept_bounds(m: Dictionary) -> AABB:
	var local := AABB(m.centre-m.dimensions*0.5,m.dimensions)
	return (m.from*local).merge(m.to*local).grow(_arc(m)+0.001)

static func _arc(m: Dictionary) -> float:
	if m.from.basis == m.to.basis: return 0.0
	var angle: float = m.from.basis.get_rotation_quaternion().angle_to(m.to.basis.get_rotation_quaternion())
	return angle*(m.dimensions.length()*0.5+m.centre.length())

# The convex hull of each primitive and its translated copy is its entire
# linear sweep. Test only against the peer's real mesh in the peer's frame.
func _swept_shape(shape: Shape3D, offset: Vector3) -> Shape3D:
	if offset == Vector3.ZERO: return shape
	var points := PackedVector3Array()
	if shape is BoxShape3D:
		var box := AABB(-shape.size*0.5,shape.size)
		for i in 8: points.append(box.get_endpoint(i))
	else: points = shape.points
	for i in points.size(): points.append(points[i]+offset)
	var swept := ConvexPolygonShape3D.new()
	swept.points = points
	return swept

func _pair_contact(a: Dictionary, b: Dictionary) -> bool:
	var space: PhysicsDirectSpaceState3D = owner().assembly.placement_space(owner().ticket)
	var relative: Vector3 = (a.to.origin-a.from.origin)-(b.to.origin-b.from.origin)
	var linear: bool = a.from.basis == a.to.basis and b.from.basis == b.to.basis
	var reach := _arc(a)+_arc(b)+relative.length()
	var slices := 1 if linear else maxi(1,ceili(reach/0.01))
	if slices > 128: return true
	var q := PhysicsShapeQueryParameters3D.new()
	q.exclude = [a.body.get_rid()]
	q.margin = 0.0001 if linear else 0.0001+reach/slices
	for primitive: Dictionary in query_shapes[a.key]:
		q.transform = a.from*primitive.transform
		q.shape = _swept_shape(primitive.shape,q.transform.basis.inverse()*relative) if linear else primitive.shape
		for index in range(1,slices+1):
			if not linear:
				var t := float(index)/slices
				q.transform = b.from*b.from.interpolate_with(b.to,t).affine_inverse()*a.from.interpolate_with(a.to,t)*primitive.transform
			var hits := space.intersect_shape(q,128)
			if hits.size() == 128: return true
			for hit: Dictionary in hits:
				if hit.collider == b.body: return true
	return false

func _resolve_peers(members: Array) -> bool:
	var moving := []
	for m: Dictionary in members:
		if m.moving: moving.append(m)
	if moving.size() < 2: return false
	var changed := false
	# Resolve one simultaneous set at a time. Each nonempty pass removes
	# at least one moving group. A new hold can obstruct a following group.
	for iteration in moving.size():
		var conflicts := {}
		for i in moving.size():
			var a: Dictionary = moving[i]
			for j in range(i+1,moving.size()):
				var b: Dictionary = moving[j]
				if a.group == b.group or (a.blocked and b.blocked): continue
				if not swept_bounds(a).intersects(swept_bounds(b)): continue
				var started := Time.get_ticks_usec() if measure_motion else 0
				var touches := _pair_contact(a,b)
				if measure_motion: _record("peer",started)
				if touches:
					if not a.blocked: conflicts[a.group] = true
					if not b.blocked: conflicts[b.group] = true
		if conflicts.is_empty(): break
		changed = true
		for group: String in conflicts: _hold(members,group)
	return changed

# Preserve a shared eligible clock only for currently dispatched members.
# Other controls with the same target are outside this activation.
func _hold(members: Array, group: String) -> void:
	var held := {group:true}
	for chain: Dictionary in owner().chains.values():
		if chain.members.any(func(k): return membership.get(k) == group):
			for key: String in chain.members:
				if membership.has(key): held[membership[key]] = true
	for m: Dictionary in members:
		if m.moving and held.has(m.group):
			m.to = m.from
			m.elapsed = states[m.key].motion.elapsed
			m.blocked = true

func mechanism_sample(context: Dictionary, delta: float) -> Dictionary:
	if not _coordinator_call() or not binding_current(owner().assembly.core,context.get("session","")) or not is_finite(delta) or delta <= 0 or delta > 0.1: return {}
	var started: int = Time.get_ticks_usec() if measure_motion else 0
	var members := _members(delta,_selected_groups())
	if measure_motion: _record("members",started)
	var blocked := false
	var simultaneous: Array[RID] = []
	var components := {}
	for m: Dictionary in members:
		if not m.moving: continue
		simultaneous.append(m.body.get_rid())
		if not components.has(m.group): components[m.group] = []
		components[m.group].append(m)
	for group: String in components:
		var component: Array = components[group]
		var before := Time.get_ticks_usec() if measure_motion else 0
		var coherent: bool = component.size() == groups[group].size()
		for m: Dictionary in component:
			for key: String in contacts[m.key]:
				if not component.any(func(peer): return peer.key == key and (peer.to.origin-peer.from.origin).distance_to(m.to.origin-m.from.origin) <= 0.00001):
					coherent = false
		var obstructed := not coherent or _obstructed(component,simultaneous)
		if measure_motion: _record("group",before)
		if obstructed:
			blocked = true
			_hold(members,group)
	if _resolve_peers(members): blocked = true
	# The largest actual translating support supplies only the aggregate envelope;
	# support and push planning inspect every member's real mesh independently.
	var main: Dictionary = members[0]
	for m: Dictionary in members:
		if states[m.key].motion_definition.family == "translation" and (states[main.key].motion_definition.family != "translation" or m.dimensions.x*m.dimensions.z > main.dimensions.x*main.dimensions.z): main = m
	proposed_revision = owner().revision
	proposal = {"session":context.session,"source":context.source,"support":main.support,"revision":revision+1,"from":main.from,"to":main.to,"geometry":main.body,"dimensions":main.dimensions,"family":"source-mesh-group","members":members,"blocked":blocked,"delta":delta}
	var result: Dictionary = proposal.duplicate(true)
	if started:
		var elapsed := Time.get_ticks_usec()-started
		costs.calls = costs.get("calls",0)+1
		costs.total_usec = costs.get("total_usec",0)+elapsed
		costs.maximum_usec = maxi(costs.get("maximum_usec",0),elapsed)
	return result

func mechanism_current(sample: Dictionary) -> bool:
	if sample != proposal or owner() == null or proposed_revision != owner().revision or not owner().live(): return false
	# Omitted stationary solids must still be the admitted geometry.
	var current: Node = owner()
	for key: String in states:
		var s: Dictionary = states[key]
		if not _mesh_current(key,s) or not is_same(current._states.get(key),s): return false
		var progress: float = (1.0 if s.open else 0.0) if s.motion.is_empty() else lerpf(s.motion.from,s.motion.to,s.motion.elapsed/s.motion.duration)
		var expected: Transform3D = s.node.get_parent().global_transform*current._pose(s,progress)
		if not Motion.same_physics_transform(s.node.global_transform,expected) or not Motion.same_physics_transform(s.body.global_transform,expected) or not Motion.same_physics_transform(PhysicsServer3D.body_get_state(s.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM),expected): return false
	for m: Dictionary in sample.members:
		var s: Dictionary = states[m.key]
		if m.body != s.body or m.collision != s.collision or not Motion.same_physics_transform(s.body.global_transform,m.from): return false
	return true

func wait_for_player(sample: Dictionary, group: String) -> Dictionary:
	if not _coordinator_call() or not mechanism_current(sample): return {}
	if not sample.members.any(func(m: Dictionary): return m.group == group and m.from != m.to): return {}
	proposal.blocked = true
	_hold(proposal.members,group)
	_resolve_peers(proposal.members)
	for m: Dictionary in proposal.members:
		if m.body == proposal.geometry: proposal.to = m.to
	return proposal.duplicate(true)

func mechanism_commit(sample: Dictionary) -> bool:
	if not measure_motion: return _commit(sample)
	var started := Time.get_ticks_usec()
	if sample.revision == revision: costs.ack_retries = costs.get("ack_retries",0)+1
	elif sample.blocked: costs.blocked_ticks = costs.get("blocked_ticks",0)+1
	var result := _commit(sample)
	_record("commit",started)
	return result

func _commit(sample: Dictionary) -> bool:
	if not _coordinator_call(): return false
	if sample.revision == acknowledged: return true # Only a lost current acknowledgement can retry.
	if sample.revision == revision:
		var finished: Dictionary = owner().finish_chains()
		if finished.ok: acknowledged = revision
		return finished.ok # Geometry already committed; retry outstanding dispatch only.
	var result: Dictionary = owner().commit_source(self,sample)
	if not result.get("applied",false): return false
	revision = sample.revision
	proposal = {}
	if not result.ok: return false
	acknowledged = revision
	if faults.get("lost_ack_once",false): faults.erase("lost_ack_once"); return false
	return true

func mechanism_checkpoint() -> Dictionary:
	var poses := {}
	for key: String in states:
		var s: Dictionary = states[key]
		if not _mesh_current(key,s): return {}
		var progress: float = (1.0 if s.open else 0.0) if s.motion.is_empty() else lerpf(s.motion.from,s.motion.to,s.motion.elapsed/s.motion.duration)
		var expected: Transform3D = s.node.get_parent().global_transform*owner()._pose(s,progress)
		if not Motion.same_physics_transform(s.body.global_transform,expected) or not Motion.same_physics_transform(PhysicsServer3D.body_get_state(s.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM),expected): return {}
		poses[key] = {"definition":s.definition,"pose":s.body.global_transform,"shape":s.collision.shape.get_instance_id()}
	return {"definition":owner().definition,"revision":revision,"poses":poses}
func mechanism_checkpoint_current(state: Dictionary) -> bool: return state == mechanism_checkpoint()

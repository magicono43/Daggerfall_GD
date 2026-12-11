extends RefCounted
## Narrow production bridge for bounded source-mesh motion. LOC owns poses and
## progress; MOVE samples, validates collision and commits one eligible slice.
## No player transform is written here. Meshes, not envelopes, remain solid.
const Hash = preload("res://scripts/data/variant_resolution.gd")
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
var groups := {} # Undirected validated components; independent placed chains.
var membership := {}
var measure_motion := false # Opt-in, current aggregate; caller clears after measurement.
var costs := {}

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
	var remaining := states.keys()
	while not remaining.is_empty():
		var connected := [remaining[0]]; var at := 0
		while at < connected.size():
			var key: String = connected[at]; at += 1
			for peer: String in states:
				if peer not in connected and (states[key].link == peer or states[peer].link == key): connected.append(peer)
		connected.sort()
		var group := "group-"+Hash.digest(connected)
		groups[group] = connected
		for key: String in connected: membership[key] = group; remaining.erase(key)
	return {"ok":not states.is_empty()}

func _members(delta: float) -> Array:
	var members := []
	for key: String in states:
		var s: Dictionary = states[key]
		var elapsed: float = 0.0 if s.motion.is_empty() else minf(s.motion.duration,s.motion.elapsed+delta)
		var progress: float = (1.0 if s.open else 0.0) if s.motion.is_empty() else lerpf(s.motion.from,s.motion.to,elapsed/s.motion.duration)
		var from: Transform3D = s.node.global_transform
		var to: Transform3D = s.node.get_parent().global_transform*owner()._pose(s,progress)
		members.append({"key":key,"group":membership[key],"support":"support-"+Hash.digest([owner().ticket.request.layout,key]),"body":s.body,"collision":s.collision,"from":from,"to":to,"dimensions":s.box.size,"centre":s.centre,"elapsed":elapsed,"moving":not s.motion.is_empty(),"blocked":false,"definition":s.definition})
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
			var hits := space.intersect_shape(q,128)
			if hits.size() == 128: return true
			for hit: Dictionary in hits:
				if hit.collider == m.body:
					obstruction = {"moving":m.key,"hit":occupant.actor,"class":"CharacterBody3D","from":m.from,"to":m.to,"current_owner_pose":true}
					return true
	return false

func _obstructed(members: Array) -> bool:
	obstruction = {}
	var a: Node = owner().assembly
	var player: Node = a.core.placement._actor
	var excluded: Array[RID] = []
	for m: Dictionary in members: excluded.append(m.body.get_rid())
	if is_instance_valid(player): excluded.append(player.get_rid())
	var space: PhysicsDirectSpaceState3D = a.placement_space(owner().ticket)
	for m: Dictionary in members:
		if m.from == m.to: continue
		var s: Dictionary = states[m.key]
		var angle: float = m.from.basis.get_rotation_quaternion().angle_to(m.to.basis.get_rotation_quaternion())
		var corner: float = m.dimensions.length()*0.5+m.centre.length()
		var slices := maxi(1,maxi(ceili((m.from.origin.distance_to(m.to.origin)+corner*angle)/0.01),ceili(angle/deg_to_rad(1.0))))
		if slices > 64: return true
		var npc: Node = a.core.enemies.placement
		if is_instance_valid(npc):
			var local := AABB(m.centre-m.dimensions*0.5,m.dimensions)
			var bounds: AABB = (m.from*local).merge(m.to*local).grow(corner*angle+0.005)
			if _npc_at(m,npc.source_occupants(owner().scope(),owner().ticket,bounds),space,slices): return true
		var linear: bool = m.from.basis == m.to.basis
		if linear: slices = 1 # Exact continuous translation of each cached convex primitive.
		for index in range(1,slices+1):
			for primitive: Dictionary in query_shapes[m.key]:
				var q := PhysicsShapeQueryParameters3D.new(); q.shape = primitive.shape
				q.transform = m.from.interpolate_with(m.to,float(index)/slices)*primitive.transform; q.margin = 0.0001
				q.collision_mask = 0xffffffff & ~owner().TARGET_LAYER; q.exclude = excluded
				if linear:
					q.transform = m.from*primitive.transform; q.motion = m.to.origin-m.from.origin
					var swept := space.cast_motion(q)
					if swept.size() != 2: return true
					if swept[0] < 1.0:
						q.transform.origin += q.motion*swept[1]; q.motion = Vector3.ZERO
						var contacts := space.intersect_shape(q,1)
						var hit: Dictionary = contacts[0] if not contacts.is_empty() else {}
						obstruction = {"moving":m.key,"hit":a._hit_record(hit.collider,int(hit.shape)) if hit.get("collider") is StaticBody3D else "actor" if not hit.is_empty() else "continuous-sweep","class":hit.collider.get_class() if not hit.is_empty() else "solid","from":m.from,"to":m.to}
						return true
					q.motion = Vector3.ZERO; q.transform = m.to*primitive.transform
				var hits := space.intersect_shape(q,128)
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
		if not s.motion.is_empty() or not _mesh_current(key,s) or owner()._states.get(key,{}) != s: return false
		var expected: Transform3D = s.node.get_parent().global_transform*owner()._pose(s,1.0 if s.open else 0.0)
		if not Motion.same_physics_transform(s.node.global_transform,expected) or not Motion.same_physics_transform(s.body.global_transform,expected) or not Motion.same_physics_transform(PhysicsServer3D.body_get_state(s.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM),expected): return false
		var bounds: AABB = expected*AABB(s.centre-s.box.size*0.5,s.box.size)
		if player_bounds.intersects(bounds.grow(preload("res://scripts/data/layout_geometry_frame.gd").POSITION_TOLERANCE)): return false
	return true

func mechanism_sample(context: Dictionary, delta: float) -> Dictionary:
	if not _coordinator_call() or not binding_current(owner().assembly.core,context.get("session","")) or not is_finite(delta) or delta <= 0 or delta > 0.1: return {}
	var started: int = Time.get_ticks_usec() if measure_motion else 0
	var members := _members(delta)
	var blocked := false
	for group: String in groups:
		var component := members.filter(func(m: Dictionary): return m.group == group)
		if _obstructed(component):
			blocked = true
			for m: Dictionary in component: m.to = m.from; m.elapsed = 0.0 if states[m.key].motion.is_empty() else states[m.key].motion.elapsed; m.blocked = m.moving
	# The largest actual translating support supplies only the aggregate envelope;
	# support and push planning inspect every member's real mesh independently.
	var main: Dictionary = members[0]
	for m: Dictionary in members:
		if states[m.key].motion_definition.family == "translation" and (states[main.key].motion_definition.family != "translation" or m.dimensions.x*m.dimensions.z > main.dimensions.x*main.dimensions.z): main = m
	proposal = {"session":context.session,"source":context.source,"support":main.support,"revision":revision+1,"from":main.from,"to":main.to,"geometry":main.body,"dimensions":main.dimensions,"family":"source-mesh-group","members":members,"blocked":blocked,"delta":delta}
	var result: Dictionary = proposal.duplicate(true)
	if started:
		var elapsed := Time.get_ticks_usec()-started
		costs = {"calls":int(costs.get("calls",0))+1,"total_usec":int(costs.get("total_usec",0))+elapsed,"maximum_usec":maxi(int(costs.get("maximum_usec",0)),elapsed)}
	return result

func mechanism_current(sample: Dictionary) -> bool:
	if sample != proposal or owner() == null or not owner().live(): return false
	for m: Dictionary in sample.members:
		var s: Dictionary = states.get(m.key,{})
		if not _mesh_current(m.key,s) or owner()._states.get(m.key,{}) != s or m.body != s.body or m.collision != s.collision or not Motion.same_physics_transform(m.body.global_transform,m.from) or not Motion.same_physics_transform(PhysicsServer3D.body_get_state(m.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM),m.from): return false
		var progress: float = (1.0 if s.open else 0.0) if s.motion.is_empty() else lerpf(s.motion.from,s.motion.to,s.motion.elapsed/s.motion.duration)
		if not Motion.same_physics_transform(m.from,s.node.get_parent().global_transform*owner()._pose(s,progress)): return false
	return true

func wait_for_player(sample: Dictionary, group: String) -> Dictionary:
	if not _coordinator_call() or not mechanism_current(sample): return {}
	if not sample.members.any(func(m: Dictionary): return m.group == group and m.from != m.to): return {}
	proposal.blocked = true
	for m: Dictionary in proposal.members:
		if m.group == group: m.to = m.from; m.elapsed = 0.0 if states[m.key].motion.is_empty() else states[m.key].motion.elapsed; m.blocked = m.moving
		if m.body == proposal.geometry: proposal.to = m.to
	return proposal.duplicate(true)

func mechanism_commit(sample: Dictionary) -> bool:
	if not _coordinator_call(): return false
	if sample.revision == acknowledged: return true # Only a lost current acknowledgement can retry.
	if sample.revision == revision:
		var finished: Dictionary = owner().finish_chains()
		if finished.ok: acknowledged = revision
		return finished.ok # Geometry already committed; retry outstanding dispatch only.
	if not mechanism_current(sample): return false
	for chain: Dictionary in owner().chains.values():
		var progressing: bool = sample.members.any(func(m: Dictionary): return m.key in chain.members and m.moving and not m.blocked)
		if progressing: chain.age += sample.delta
	for m: Dictionary in sample.members:
		var s: Dictionary = states[m.key]
		if s.node.global_transform != m.to:
			s.node.global_transform = m.to
			PhysicsServer3D.body_set_state(m.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,m.to)
		if not s.motion.is_empty():
			if bool(s.blocked) != bool(m.blocked): owner().status.emit(s.key,s.motion_definition.label+(" is blocked; waiting for clearance." if m.blocked else " resumes moving."))
			s.motion.elapsed = m.elapsed
			s.blocked = m.blocked
			if s.motion.elapsed == s.motion.duration: s.open = s.motion.to == 1.0; s.motion = {}; s.blocked = false
			owner()._changed(s)
	revision = sample.revision; proposal = {}
	if not owner().finish_chains().ok: return false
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

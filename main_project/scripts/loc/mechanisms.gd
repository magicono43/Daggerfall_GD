extends Node
## LOC current facts only. This node belongs to one prepared layout incarnation.
## No completed activation IDs survive delivery. MOVE/COMBAT own input cursors.
const Data = preload("res://scripts/data/mechanisms.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Actions = preload("res://scripts/data/mechanism_actions.gd")
const STRIKE_LAYER := 1 << 22
var flat_targets := {}
var route_bindings := {}
var route_frames := {} # Original authored basis, independent of billboard animation.
const TARGET_LAYER := 1 << 20
const LEAF_LAYER := 1 << 21 # Nonblocking, targetable door leaves only.
## Matches the existing source guard and NPC exclusion. A live Lock spell
## can reach this strength even on an initially ordinary door.
const HELD_LOCK := 20
var assembly: Node
var automatic_room := false
var profile := {}
var source_passes_enemies := true
var panel_passes_enemies := true
var _states := {}
var _targets := {}
var program := {}
var scripts: RefCounted
var _ids := {} # Current ordinary stable ID -> state key, built with preparation.
var colliders := {}
var ticket := {}
var definition := ""
var revision := 0
var _local_motion := {} # Doors, panels and pending closure only.
var _openings := {} # Layout cells -> currently open or opening ordinary doors.
const OPENING_RANGE := 2.0 # metres
static var _geometry_cursor := 0
var geometry_revision := 0

func _geometry_changed() -> void:
	_geometry_cursor += 1
	geometry_revision = _geometry_cursor

func _init() -> void:
	_geometry_changed()

func map_revision() -> int:
	# Direct resource replacement cannot emit changed on the old shape.
	# Source providers also check native pose and shape on each MOVE call.
	if motion_provider != null:
		for s: Dictionary in motion_provider.states.values():
			if not is_instance_valid(s.collision) or s.collision.shape != s.get("map_shape") or s.collision.disabled:
				_geometry_changed()
				if is_instance_valid(s.collision): s.map_shape = s.collision.shape
	return geometry_revision

var _operation := {}
var _pick_pending := {}
var motion_provider: RefCounted
const Plan = preload("res://scripts/data/mechanism_plan.gd")
var plan := {}
var paths := {} # Validated immutable graph paths, indexed once per incarnation.
var chains := {} # Only active dispatch/completion work; removed when settled.
signal cue(key: String, kind: String, point: Vector3)
signal status(key: String, message: String)
signal support_moved(provider: Node, key: String)
static func resource_identity(provenance: Dictionary) -> Dictionary:
	return {"sha256":provenance.get("sha256",""),"converter":provenance.get("converter",""),"profile":provenance.get("profile","")}

func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"mechanism_unavailable","reason":reason}
static func admission(registry: RefCounted, layout_ref: String, input: Dictionary) -> Dictionary:
	var selection: Dictionary = registry.query(Data.DOMAIN,"layouts",layout_ref.get_slice("#",1))
	if not selection.ok and input.get("data",{}).has("classic_dungeon"):
		var profile_id: String = input.data.classic_dungeon.profile
		return {"ok":true,"record":{"identity":input.identity,"value":{"layout":layout_ref,"profile":profile_id,"secrets":input.data.classic_dungeon.secrets,"overrides":{}}}}
	return selection

func prepare(owner: Node, bindings: Dictionary, layout_ref: String, layout_ticket: Dictionary, room := {}, input := {}) -> Dictionary:
	assembly = owner; ticket = layout_ticket.duplicate(true)
	var selection := admission(owner.registry,layout_ref,input)
	automatic_room = not room.is_empty()
	if automatic_room:
		selection = {"ok":true,"record":{"identity":room,"value":{"layout":layout_ref,"profile":"ordinary","secrets":[],"overrides":{}}}}
	if not selection.ok: return {"ok":true} # No execution admission for undeclared layouts.
	if selection.record.value.layout != layout_ref: return fail("Mechanism layout identity differs.")
	var spec: Dictionary = selection.record.value
	var read: Dictionary = owner.registry.query(Data.DOMAIN,"profiles",spec.profile)
	if not read.ok: return fail("Required door profile missing.")
	profile = read.record.value.duplicate(true)
	plan = Plan.build(spec.secrets,layout_ref)
	if not plan.ok: return fail(plan.reason)
	if not plan.policy.is_empty():
		var policy: Dictionary = owner.registry.query("move.mechanism","policy",plan.policy)
		if not policy.ok: return fail("Required motion policy unavailable.")
		source_passes_enemies = policy.record.value.get("enemy_obstruction","pass") == "pass"
	var panel: String = profile.get("panel_enemy_obstruction","inherit")
	panel_passes_enemies = source_passes_enemies if panel == "inherit" else panel == "pass"
	paths = plan.paths
	var secrets: Dictionary = plan.nodes
	for s: Dictionary in spec.secrets:
		var b: Dictionary = bindings.get(s.key,{})
		var issue := Plan.binding_reason(s,b.get("record",{}),b.get("action_target",""),b.get("geometry_provenance",{}))
		if not issue.is_empty(): return fail(issue+" "+s.key)
		for contact: Dictionary in s.sweep_contacts:
			var peer: Dictionary = bindings.get(contact.key,{})
			if peer.is_empty() or Hash.digest(peer.record) != contact.record_sha256 or peer.get("geometry_provenance",{}).get("sha256") != contact.resource_sha256: return fail("Authored sweep contact source changed: "+contact.key)
	var identities := {}
	var generated: Dictionary = input.get("data",{}).get("classic_dungeon",{})
	if selection.record.identity == input.get("identity",{}):
		program = generated.get("program",{})
	for key: String in bindings:
		var b: Dictionary = bindings[key]
		if generated.get("sealed",{}).has(key) and not spec.overrides.has(key): continue
		if generated.get("suppressed",{}).has(key):
			if secrets.has(key) or spec.overrides.has(key): return fail("Required door was suppressed: "+key)
			continue
		var ordinary: bool = b.record.get("door_metadata",{}).get("candidate",false)
		if not ordinary and not secrets.has(key): continue
		if not is_instance_valid(b.get("node")) or not is_instance_valid(b.get("body")): return fail("Required physical mechanism resource absent: "+key)
		if ordinary and not input.get("data",{}).has("classic_dungeon") and int(b.record.get("action",{}).get("kind",0)) != 0: return fail("Ordinary door attached action needs a qualified composition: "+key)
		var lock := 0
		if ordinary:
			var raw: int = b.record.trigger_starting_lock
			if raw > 255: return fail("Unsupported source lock bits: "+key)
			lock = int(profile.lock_lookup[raw >> 4])
			if spec.overrides.has(key):
				var o: Dictionary = spec.overrides[key]
				if o.model != b.record.model_id or o.raw_lock != raw: return fail("Lock correction input guard differs: "+key)
				lock = int(o.lock)
			# A classic held lock still supports inspection and the MAGIC
			# opening request. Picking and bashing remain ineligible.
			if lock >= HELD_LOCK and not input.get("data",{}).has("classic_dungeon"): return fail("Required magical lock owner unavailable: "+key)
		var node: Node3D = b.node
		var body: StaticBody3D = b.body
		var collision: CollisionShape3D = body.get_child(0)
		var area := Area3D.new(); area.collision_layer = TARGET_LAYER; area.collision_mask = 0
		area.monitoring = false; area.monitorable = false
		if not collision.shape.changed.is_connected(_geometry_changed): collision.shape.changed.connect(_geometry_changed)
		var target := CollisionShape3D.new(); target.shape = collision.shape; target.transform = collision.transform
		area.add_child(target); node.add_child(area)
		var box := BoxShape3D.new()
		var local_bounds := AABB()
		var first := true
		var points: PackedVector3Array = collision.shape.get_faces() if collision.shape is ConcavePolygonShape3D else collision.shape.points if collision.shape is ConvexPolygonShape3D else PackedVector3Array()
		if points.is_empty(): return fail("Required mechanism collision topology unavailable: "+key)
		for point: Vector3 in points:
			var p: Vector3 = collision.transform*point
			if first: local_bounds = AABB(p,Vector3.ZERO); first = false
			else: local_bounds = local_bounds.expand(p)
		box.size = local_bounds.size.max(Vector3(0.02,0.02,0.02))
		target.shape = box; target.transform = Transform3D(Basis.IDENTITY,local_bounds.get_center())
		var guard := Plan.fingerprint(owner.registry,b.identity,b.record,resource_identity(b.geometry_provenance),spec.overrides.get(key,{}),secrets.get(key,{}),profile,selection.record.identity,read.record.identity,b.transform)
		_states[key] = {"id":"mechanism-"+Hash.digest([layout_ref,key]),"key":key,"ordinary":ordinary,"node":node,"body":body,"area":area,"base":node.transform,"box":box,"centre":local_bounds.get_center(),"definition":guard,"lock":lock,"failed_skill":null,"open":false,"pending":false,"motion":{},"revision":0,"action":b.record.get("action",{}).duplicate(true),"link":b.get("action_target",""),"trigger":int(b.record.get("trigger_starting_lock",0)),"identity":b.identity.duplicate(true)}
		_states[key].starting_lock = lock
		_states[key].special = program.get(key,{}).get("special",false)
		_states[key].magic_protected = spec.overrides.get(key,{}).get("magic_protected",false)
		_states[key].sound = int(b.record.get("sound_index",0))
		_states[key].motion_definition = secrets.get(key,{}).get("motion",{}).duplicate(true)
		_states[key].blocked = false
		_states[key].collision = collision
		_states[key].shape_id = collision.shape.get_instance_id()
		_states[key].shape_pose = collision.transform
		if not _states[key].motion_definition.is_empty():
			_states[key].sound = _states[key].motion_definition.sound
			_states[key].map_shape = collision.shape
		if ordinary:
			_ids[_states[key].id] = key
			# Closed aperture in layout space, independent of the rotating leaf.
			_states[key].frame = Transform3D(b.transform.basis,b.transform*local_bounds.get_center())
		_states[key].sweep_contacts = secrets.get(key,{}).get("sweep_contacts",[]).map(func(contact: Dictionary): return contact.key)
		colliders[body.get_instance_id()] = key; colliders[area.get_instance_id()] = key
		identities[key] = guard
	for key: String in secrets:
		var s: Dictionary = _states[key]
		if secrets[key].has("program_source") or not s.motion_definition.is_empty() or secrets[key].get("door_action",false): continue
		if s.action.kind == 30 and secrets.get(s.link,{}).get("door_action",false) and s.trigger in Plan.DIRECT: continue
		if s.action.kind == 8:
			if not s.link.is_empty() or s.trigger != 0: return fail("Rotation requires the qualified linked-only terminal mapping: "+key)
		else:
			if s.trigger not in Plan.DIRECT or s.link.is_empty() or not _states.has(s.link) or _states[s.link].ordinary or (_states[s.link].action.kind != 8 and _states[s.link].motion_definition.is_empty()): return fail("Required direct-to-motion mapping unavailable: "+key)
	for key: String in spec.overrides:
		if not _states.has(key) or not _states[key].ordinary: return fail("Lock override requires its exact ordinary door binding: "+key)
	_targets = _states.duplicate()
	if not program.is_empty():
		scripts = preload("res://scripts/loc/dungeon_actions.gd").new(self)
		var prepared: Dictionary = scripts.prepare(bindings)
		if not prepared.ok: return prepared
	definition = Hash.digest(identities) if program.is_empty() else Hash.digest([identities,program])
	if _states.values().any(func(s: Dictionary): return not s.motion_definition.is_empty()):
		motion_provider = preload("res://scripts/move/source_mechanisms.gd").new(self)
		var qualified: Dictionary = motion_provider.prepare_geometry()
		if not qualified.ok: return qualified
	return {"ok":true}

## Also used in the isolated staging world, before live() can succeed.
## A nonblocking leaf still requires its original registered shape and pose.
func registered_body(layout: Dictionary, body: StaticBody3D) -> bool:
	if ticket != layout or assembly.area_root(layout) != get_parent(): return false
	var s: Dictionary = _states.get(key_for(body),{})
	if s.is_empty() or body != s.body or body.get_parent() != s.node: return false
	var shape: CollisionShape3D = s.collision
	if not is_instance_valid(shape) or shape.get_parent() != body or shape.disabled or shape.transform != s.shape_pose or shape.shape == null or shape.shape.get_instance_id() != s.shape_id or not shape.shape.get_meta("climb_pristine",false): return false
	var rid := body.get_rid()
	if PhysicsServer3D.body_get_shape_count(rid) != 1 or PhysicsServer3D.body_get_shape(rid,0) != shape.shape.get_rid(): return false
	var layer := 0 if s.ordinary and (s.open or s.pending or not s.motion.is_empty()) else 1
	if body.collision_layer != layer or PhysicsServer3D.body_get_collision_layer(rid) != layer: return false
	var progress: float = (1.0 if s.open else 0.0) if s.motion.is_empty() else lerpf(s.motion.from,s.motion.to,s.motion.elapsed/s.motion.duration)
	var expected: Transform3D = s.node.get_parent().global_transform*_pose(s,progress)
	return body.transform == Transform3D.IDENTITY and preload("res://scripts/move/mechanism_motion.gd").same_physics_transform(body.global_transform,expected) and preload("res://scripts/move/mechanism_motion.gd").same_physics_transform(PhysicsServer3D.body_get_state(rid,PhysicsServer3D.BODY_STATE_TRANSFORM),expected)

## Only existing penetration of a qualified moving member can be separated.
## Ordinary doors, static triggers, foreign actions and replaced shapes fail.
func permits_enemy_overlap(layout: Dictionary, body: Object) -> bool:
	if ticket != layout or not body is StaticBody3D: return false
	var s: Dictionary = _states.get(key_for(body),{})
	if s.is_empty() or s.ordinary or not registered_body(layout,body): return false
	return source_passes_enemies if not s.motion_definition.is_empty() else panel_passes_enemies and s.action.kind == 8

## Translating source surfaces only. Stable values cross SAVE. The frame and
## body below are synchronous witnesses, never part of the attachment.
func corpse_frame(layout: Dictionary, support: Dictionary) -> Dictionary:
	var key: String = support.get("member","")
	var s: Dictionary = _states.get(key,{})
	if ticket != layout or motion_provider == null or s.is_empty() or not live(): return {}
	if s.motion_definition.get("family") != "translation" or not motion_provider._mesh_current(key,s) or not registered_body(layout,s.body): return {}
	if support.get("ticket") != ticket or support.get("visit") != visit() or support.get("definition") != s.definition or support.get("record") != s.identity: return {}
	var pose: Transform3D = s.body.global_transform
	pose.origin -= assembly.layout_offset(layout)
	return {"pose":pose,"body":s.body}

func scope() -> String:
	if assembly.has_method("prepared_actor_queries") and assembly.prepared_actor_queries() == true and assembly.has_method("activation_scope"):
		return assembly.activation_scope(ticket)
	var ready: Dictionary = assembly.readiness(ticket)
	return assembly._committed.get("activation_session","") if ready.get("activated",false) else ""
func visit() -> String:
	if automatic_room: return assembly.core.world._state.get("area",{}).get("visit","")
	return assembly.core.world.geometry(scope()).get("visit","")
func live() -> bool:
	return is_inside_tree() and not scope().is_empty() and scope() == assembly.core.snapshot().session
func service_binding() -> Dictionary:
	return {"role":"LOC-nonmagical-mechanisms","owner":"LOC","lifetime":"session","ready":true,"required":true,"provider":self,"random_purposes":["combat"],"formula_hooks":["loc.lockpick-raw","loc.lockpick-chance"],"rest_participant":{"id":"loc-mechanisms","version":1,"required":true,"fallback":"block","roles":["guard"]}}
func rest_current(session: String, version: int) -> bool: return live() and session == scope() and version == 1
func time_skip_status() -> Dictionary:
	var moving: bool = (scripts != null and not scripts.settled()) or not chains.is_empty() or not _pick_pending.is_empty() or _states.values().any(func(s: Dictionary): return not s.motion.is_empty())
	return {"ok":not moving,"reason":"Wait for the moving mechanism before advancing calendar activities." if moving else ""}
func rest_query(_packet: Dictionary) -> Dictionary:
	return {"kind":"allowed" if time_skip_status().ok else "blocked","reason":"restricted","revision":maxi(1,revision),"cutoff":-1}
func key_for(collider: Object) -> String: return colliders.get(collider.get_instance_id(),"") if is_instance_valid(collider) else ""
func empty() -> bool: return _targets.is_empty()
func registration_keys() -> Array: return _targets.keys()
func ordinary_keys() -> Array: return _states.keys().filter(func(key: String): return _states[key].ordinary)
func acoustic_bodies() -> Array:
	return _states.values().filter(func(s: Dictionary): return s.ordinary).map(func(s: Dictionary): return s.body)

## Read only: inspect the first actual solid along a useful NPC route. A wall or
## another actor cannot become an omniscient nearest-door lookup.
func npc_route_door(r: Dictionary) -> Dictionary:
	if not live() or r.get("session") != scope() or r.get("layout_ticket") != ticket: return fail("Stale NPC route geometry.")
	var pose: Dictionary = assembly.core.enemies.placement.sensory_pose(scope(),r.get("actor",""),ticket)
	if not pose.ok or pose.position.distance_to(r.get("position",Vector3.INF)) > 0.001 or not r.get("destination") is Vector3: return fail("Actual NPC route origin required.")
	var ray := PhysicsRayQueryParameters3D.create(pose.position,r.destination)
	ray.exclude = [pose.rid]; ray.hit_from_inside = true
	var hit: Dictionary = assembly.placement_space(ticket).intersect_ray(ray)
	var key := key_for(hit.get("collider"))
	if key.is_empty() or not _states[key].ordinary: return {"ok":true,"found":false}
	var s: Dictionary = _states[key]
	return {"ok":true,"found":true,"id":s.id,"revision":int(s.revision)+1,"position":hit.position,"closed":not s.open,"moving":not s.motion.is_empty(),"locked":s.lock > 0,"held":s.lock >= HELD_LOCK,"bash_eligible":s.lock > 0 and s.lock < HELD_LOCK,"useful":true,"provenance":"LOC first solid route contact; current lock/motion facts"}
func _npc_door(id: String) -> Dictionary:
	return _states.get(_ids.get(id,""),{})
func npc_attack_door(r: Dictionary) -> Dictionary:
	if not live() or r.get("session") != scope() or r.get("layout_ticket") != ticket: return fail("Stale NPC door geometry.")
	var s := _npc_door(r.get("door",""))
	if s.is_empty(): return fail("Required original door absent.")
	var pose: Dictionary = assembly.core.enemies.placement.sensory_pose(scope(),r.get("actor",""),ticket)
	if not pose.ok: return pose
	var centre: Vector3 = s.node.global_transform*s.centre
	var ray := PhysicsRayQueryParameters3D.create(pose.position,centre)
	ray.exclude = [pose.rid]; ray.hit_from_inside = true
	var hit: Dictionary = assembly.placement_space(ticket).intersect_ray(ray)
	var eligible: bool = not hit.is_empty() and key_for(hit.get("collider")) == s.key and s.lock > 0 and s.lock < HELD_LOCK
	return {"ok":true,"id":s.id,"revision":int(s.revision)+1,"closed":not s.open,"moving":not s.motion.is_empty(),"eligible":eligible,"position":hit.get("position",centre),"provenance":"LOC actual selected door surface and current nonmagical lock/motion"}
func npc_open(owner: Object, r: Dictionary) -> Dictionary:
	var c: RefCounted = assembly.core
	if owner != c.movement or not owner.door_request_current(r) or not live() or r.get("session") != scope() or r.get("layout_ticket") != ticket or r.get("purpose") != "open": return fail("Exact NPC opening intent required.")
	var s := _npc_door(r.get("door",""))
	if s.is_empty() or int(s.revision)+1 != r.get("revision"): return {"ok":true,"kind":"stale-door"}
	var policy: Dictionary = c.movement.profile(r.actor)
	var sensed: Dictionary = c.sensing.projection(scope(),r.actor)
	var actual := npc_route_door(r)
	if not policy.ok or not policy.value.open_doors or not sensed.ok or sensed.target != r.target or sensed.destination.is_empty() or not actual.ok or not actual.get("found",false) or actual.id != s.id or r.position.distance_to(actual.position) > float(policy.value.door_reach): return {"ok":true,"kind":"rejected-door"}
	if s.open or not s.motion.is_empty(): return {"ok":true,"kind":"door-wait"}
	if s.lock > 0 or not _pick_pending.is_empty(): return {"ok":true,"kind":"locked"}
	return _begin(s)

func npc_bash(owner: Object, r: Dictionary) -> Dictionary:
	var c: RefCounted = assembly.core
	if owner != c.physical or not owner.environment_request_current(self,r) or not live() or r.get("session") != scope() or r.intent.purpose != "door-bash" or r.layout_ticket != ticket: return fail("Exact COMBAT NPC bash commitment required.")
	var s := _npc_door(r.intent.target)
	if s.is_empty() or int(s.revision)+1 != r.contact.get("door_revision"): return {"ok":true,"kind":"stale-door"}
	var policy: Dictionary = c.movement.profile(r.intent.actor)
	if not policy.ok or not policy.value.bash_doors or s.lock <= 0 or s.lock >= HELD_LOCK or s.open or not s.motion.is_empty() or not _pick_pending.is_empty(): return {"ok":true,"kind":"door-skipped"}
	var lease: Dictionary = c.randomness.source(scope(),self,"combat")
	if not lease.ok: return lease
	var chance: int = clampi(int(profile.bash.offset)+int(profile.bash.difficulty)*int(s.lock),0,100)
	var roll := preload("res://scripts/rule/random_mapping.gd").percentile(chance,lease.source)
	if not roll.ok: return roll
	cue.emit(s.key,"bash",r.contact.point)
	if not roll.success: return {"ok":true,"kind":"bash_failed"}
	s.lock = 0; _changed(s); _begin(s)
	return {"ok":true,"kind":"bashed"}
func _capabilities(s: Dictionary) -> Array:
	if s.ordinary: return ["inspect","activate","pick","bash","open","lock"]
	return ["inspect","activate"] if s.trigger in Plan.DIRECT else ["inspect"]

func target_binding(requester: Object, key: String) -> Dictionary:
	if requester != assembly.core.interactions or not live() or not _targets.has(key): return fail("Current MOVE registration owner required.")
	var s: Dictionary = _targets[key]
	return {"ok":true,"id":s.id,"area":s.area,"body":s.body,"category":"door" if s.ordinary else "mechanism","capabilities":_capabilities(s)}
func owns_target(key: String, collider: Object) -> bool:
	return live() and _targets.has(key) and _targets[key].area == collider
func audio_projection(key: String, kind: String) -> Dictionary:
	if not live() or not _targets.has(key) or not profile.sounds.has(kind): return {"ok":false}
	var s: Dictionary = _targets[key]
	var sound: Variant = int(profile.sounds[kind]) if s.ordinary or s.get("special",false) else s.sound if not s.motion_definition.is_empty() else {"classic_id":int(s.sound)} if s.sound > 0 else 0
	return {"ok":true,"sound":sound.duplicate(true) if sound is Dictionary else sound,"revision":revision}
func audio_anchor(key: String, session: String, source: String) -> Dictionary:
	if not live() or scope() != session or not _targets.has(key): return {}
	var s: Dictionary = _targets[key]
	return {"session":session,"source":source,"position":s.node.global_transform*s.centre}
func projection(key: String) -> Dictionary:
	if not live() or not _targets.has(key): return fail("Current scoped mechanism unavailable.")
	var s: Dictionary = _targets[key]
	return {"ok":true,"id":s.id,"key":key,"session":scope(),"visit":visit(),"ticket":ticket.duplicate(true),"revision":s.revision,"definition":s.definition,"lock":s.lock,"failed_skill":s.failed_skill,"open":s.open,"moving":not s.motion.is_empty(),"blocked":s.blocked,"pending":s.pending,"ordinary":s.ordinary,"transform":s.node.global_transform,"identity":s.identity.duplicate(true)}
func target_current(t: Dictionary) -> bool:
	var p := projection(t.get("key",""))
	return p.ok and t.get("category") == ("door" if p.ordinary else "mechanism") and t.get("capabilities") == _capabilities(_targets[p.key]) and _targetable(_targets[p.key]) and p.session == t.get("session") and p.visit == t.get("visit") and p.ticket == t.get("ticket") and p.revision == t.get("owner_revision") and p.definition == t.get("definition") and p.id == t.get("id")
func _targetable(s: Dictionary) -> bool:
	if s.get("special",false): return false
	return not s.ordinary or (bool(profile.collision.target_moving) if not s.motion.is_empty() else bool(profile.collision.target_open) if s.open else true)
func _target_layer(s: Dictionary) -> void:
	var leaf: bool = s.ordinary and (s.open or not s.motion.is_empty())
	s.area.collision_layer = (TARGET_LAYER | LEAF_LAYER if leaf else TARGET_LAYER) if _targetable(s) else 0
	if s.ordinary: _index_opening(s)

## Called at motion boundaries and hydration. Index a 2 m neighbourhood
## in at most eight cells so moving actors need only one local lookup.
func _index_opening(s: Dictionary) -> void:
	var available: bool = (s.open if s.motion.is_empty() else s.motion.to == 1.0) and not s.pending and s.lock == 0
	var corner := Vector3i(((s.frame.origin-Vector3.ONE*OPENING_RANGE)/(2.0*OPENING_RANGE)).floor())
	for x in 2:
		for y in 2:
			for z in 2:
				var cell := corner+Vector3i(x,y,z)
				if available:
					if not _openings.has(cell): _openings[cell] = {}
					_openings[cell][s.key] = true
				elif _openings.has(cell):
					_openings[cell].erase(s.key)
					if _openings[cell].is_empty(): _openings.erase(cell)

## Geometry only. An ambiguous junction keeps ordinary steering. No
## door identity or permission to open, bash or bypass collision escapes.
func npc_opening(session: String, layout_ticket: Dictionary, position: Vector3) -> Dictionary:
	if _openings.is_empty() or not is_inside_tree() or layout_ticket != ticket: return {}
	var root: Transform3D = get_parent().global_transform
	var local := root.affine_inverse()*position
	var cell := Vector3i((local/(2.0*OPENING_RANGE)).floor())
	if not _openings.has(cell): return {}
	var found := {}
	for key: String in _openings[cell]:
		var s: Dictionary = _states[key]
		if local.distance_squared_to(s.frame.origin) > OPENING_RANGE*OPENING_RANGE: continue
		if not is_instance_valid(s.body) or s.body.collision_layer != 0 or s.lock != 0 or s.pending: continue
		if not found.is_empty(): return {}
		found = s
	if found.is_empty() or session.is_empty() or session != scope(): return {}
	return {"frame":root*found.frame,"size":found.box.size}

func classification(hit: Dictionary) -> Dictionary:
	var body: Object = hit.get("collider")
	if not flat_targets.is_empty() and body is Area3D and flat_targets.has(body.get_instance_id()) and live():
		var flat: Dictionary = _targets[flat_targets[body.get_instance_id()]]
		return {"ok":true,"id":flat.id,"kind":"trigger","targetable":flat.trigger in [5,8],"handling":"mechanism","record":flat.identity.duplicate(true)}
	var key := key_for(body)
	if key.is_empty() or not live(): return {}
	var s: Dictionary = _states[key]
	return {"ok":true,"id":s.id,"kind":"door" if s.ordinary else "solid","state":"moving" if not s.motion.is_empty() else "open" if s.open else "closed","targetable":_targetable(s),"handling":"mechanism","record":s.identity.duplicate(true)}
func _changed(s: Dictionary) -> void: revision += 1; s.revision += 1
func _pose(s: Dictionary, progress: float) -> Transform3D:
	if not s.motion_definition.is_empty(): return Actions.pose(s.base,s.motion_definition,progress)
	var angle: float = deg_to_rad(float(profile.angle_degrees)) if s.ordinary else PI/2 if s.special else -float(s.action.magnitude)*TAU/2048.0
	return s.base*Transform3D(Basis(Vector3.UP,angle*progress),Vector3.ZERO)
func _begin(s: Dictionary) -> Dictionary:
	if not s.motion.is_empty(): return {"ok":true,"kind":"busy","reason":"The mechanism is moving."}
	if s.ordinary and s.lock > 0 and not s.open: return {"ok":true,"kind":"locked","reason":"The door is locked."}
	var duration: float = float(s.motion_definition.duration) if not s.motion_definition.is_empty() else float(profile.duration) if s.ordinary else 1.5 if s.special else float(s.action.duration)/20.0
	if duration <= 0: return fail("Invalid motion duration.")
	s.motion = {"from":1.0 if s.open else 0.0,"to":0.0 if s.open else 1.0,"elapsed":0.0,"duration":duration}
	s.pending = false
	if s.motion_definition.is_empty(): _local_motion[s.key] = s
	if (s.ordinary or s.special) and s.body.collision_layer != 0:
		s.body.collision_layer = 0
		_geometry_changed()
	_target_layer(s)
	_changed(s)
	if not (s.ordinary or s.special) or not s.open: cue.emit(s.key,"open",s.node.global_position)
	return {"ok":true,"kind":"moving","reason":""}
## A prepared power can replace a supported door toggle, never a disabled
## interaction or an explicit picking request. Info remains a separate read.
func admits_prepared_mode(mode: String) -> bool:
	return mode in ["grab","talk"] and profile.modes.get(mode) == "toggle"

## MOVE must apply physical reach and access whenever Info can change LOC.
## Linked panels and locked or moving doors remain descriptive.
func info_operates(key: String) -> bool:
	if not live() or not _targets.has(key): return false
	var s: Dictionary = _targets[key]
	if s.ordinary: return profile.modes.info == "toggle_unlocked" and s.lock == 0 and s.motion.is_empty()
	return "info" in profile.get("direct_modes",[]) and s.trigger in Plan.DIRECT

func activate(owner: Object, target: Dictionary, mode: String) -> Dictionary:
	if owner != assembly.core.interactions or not owner.mechanism_request_current(target,mode) or not target_current(target): return fail("Stale mechanism request.")
	var s: Dictionary = _targets[target.key]
	if mode == "info" and not info_operates(s.key): return inspect(s)
	if not _pick_pending.is_empty(): return fail("A lockpicking result is still being delivered.")
	if not s.motion.is_empty(): return {"ok":true,"kind":"busy","reason":"The mechanism is moving."}
	if "activate" not in target.capabilities: return fail("This mechanism requires a linked activation.")
	if s.ordinary:
		var intent: String = profile.modes.get(mode,"unavailable")
		if intent == "unavailable": return fail("This interaction is unavailable for this door.")
		if program.has(s.key) and program[s.key].kind == 99 and s.trigger in [2,6,8,9,10] and not s.open and s.lock == 0:
			var warning: Dictionary = scripts.trigger(s.key,"door" if s.trigger == 10 else "direct",target,mode)
			if not warning.ok or warning.kind == "warned": return warning
		if s.lock > 0:
			if intent == "pick" and s.lock < HELD_LOCK: return _pick(s)
			return inspect(s,"locked")
		if program.has(s.key) and program[s.key].trigger in [2,6,8,9,10] and program[s.key].kind != 99:
			var cause := "door" if s.trigger == 10 else "direct"
			var attached: Dictionary = scripts.trigger(s.key,cause,target,mode)
			if not attached.ok or not s.motion.is_empty(): return attached
		return _begin(s)
	if mode not in profile.get("direct_modes",["grab","talk"]) or s.trigger not in Plan.DIRECT: return fail("This mechanism does not accept that trigger.")
	if program.has(s.key): return scripts.trigger(s.key,"direct",target,mode)
	return _activate_chain(s.key)

func script_current(op: Dictionary) -> bool:
	return scripts != null and live() and scripts.current(op)

func _activate_chain(key: String) -> Dictionary:
	var path: Array = paths.get(key,[])
	if path.is_empty(): return fail("Required prepared action graph unavailable.")
	for chain: Dictionary in chains.values():
		if path.any(func(member: String): return member in chain.members): return {"ok":true,"kind":"busy","reason":"The linked mechanism is moving."}
	for index in path.size():
		var member: String = path[index]
		var state: Dictionary = _states.get(member,{})
		if state.is_empty() or not is_instance_valid(state.node) or not is_instance_valid(state.body): return fail("Required linked geometry unavailable: "+member)
		if state.link != plan.nodes[member].get("program_link",path[index+1] if index+1 < path.size() else ""): return fail("Required linked graph changed before activation: "+member)
		if not state.motion.is_empty(): return {"ok":true,"kind":"busy","reason":"The linked mechanism is moving."}
	if plan.nodes[path.back()].get("door_action",false):
		return _door_controls(path)
	chains[key] = {"members":path.duplicate(),"waiting":[],"age":0.0}
	return _dispatch_chain(key,key)

## Direct source activate -> linked door actions. The whole path and all
## members were checked above. Ordinary swings retain collision, pending
## closure, audio and SAVE ownership. No separate dispatch state survives.
func _door_controls(path: Array) -> Dictionary:
	var moving := false
	for i in range(path.size()-1,0,-1):
		var result := _door_command(path[i])
		if not result.ok: return result
		moving = moving or result.kind == "moving"
	_changed(_states[path[0]])
	return {"ok":true,"kind":"moving" if moving else "handled","reason":""}

func _door_command(key: String) -> Dictionary:
	var door: Dictionary = _states[key]
	var before: int = door.lock
	var result := {"ok":true,"kind":"handled","reason":""}
	match int(door.action.kind):
		16:
			if door.lock == 0: door.lock = 16
		17: door.lock = 0
		18:
			if not door.open:
				door.lock = 0
				result = _begin(door)
		20:
			if door.open:
				result = _begin(door)
				if result.ok: door.lock = door.starting_lock
	if before != door.lock:
		door.failed_skill = null
		if door.ordinary: _index_opening(door)
		_changed(door)
	return result

func _dispatch_chain(root: String, key: String) -> Dictionary:
	var start := []; var at := key
	while not at.is_empty():
		if at in start or start.size() >= 64 or not chains.has(root) or at not in chains[root].members: return fail("Required action path no longer matches its bounded prepared graph: "+at)
		var s: Dictionary = _states.get(at,{})
		if s.is_empty() or not is_instance_valid(s.node) or not is_instance_valid(s.body): return fail("Required action path became unavailable: "+at)
		start.append(at)
		if not plan.nodes[at].link.is_empty() and s.motion_definition.get("link_timing","activation") == "completion":
			chains[root].waiting.append(at); break
		at = plan.nodes[at].link
	# DFU Play dispatches the successor before starting its own motion/cue.
	start.reverse()
	for member: String in start:
		var s: Dictionary = _states[member]
		if s.action.kind == 30: _changed(s)
		else:
			var result := _begin(s)
			if not result.ok: return result
			if not s.motion_definition.is_empty(): s.motion["start"] = chains[root].age
	return {"ok":true,"kind":"moving","reason":"The mechanism starts moving."}

## MOVE checks the physical proposal. LOC verifies the current provider,
## clocks and all participant identities before publishing any pose or cue.
func commit_source(provider: RefCounted, sample: Dictionary) -> Dictionary:
	if provider != motion_provider or not provider._coordinator_call() or sample != provider.proposal or sample.revision != provider.revision+1 or not provider.mechanism_current(sample): return fail("Stale source slice.")
	var progress := {}
	var notices := {}
	for m: Dictionary in sample.members:
		var s: Dictionary = _states[m.key]
		if m.moving != (not s.motion.is_empty()) or s.definition != m.definition: return fail("Source motion changed.")
		if not m.moving: continue
		var elapsed: float = s.motion.elapsed if m.blocked else minf(s.motion.duration,s.motion.elapsed+sample.delta)
		if elapsed != m.elapsed: return fail("Source clock changed.")
		progress[m.key] = not m.blocked
	for chain: Dictionary in chains.values():
		if chain.members.any(func(key: String): return progress.get(key,false)): chain.age += sample.delta
	for m: Dictionary in sample.members:
		if not m.moving: continue
		var s: Dictionary = _states[m.key]
		if m.blocked and s.blocked: continue
		if s.node.global_transform != m.to:
			_geometry_changed()
			s.node.global_transform = m.to
			PhysicsServer3D.body_set_state(m.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,m.to)
		if s.blocked != m.blocked:
			notices[s.key] = s.motion_definition.label+(" is blocked; waiting for clearance." if m.blocked else " resumes moving.")
		s.motion.elapsed = m.elapsed
		s.blocked = m.blocked
		if s.motion.elapsed == s.motion.duration:
			s.open = s.motion.to == 1.0
			s.motion = {}
			s.blocked = false
		_changed(s)
	# Publish only after all simultaneous members have their committed poses.
	if support_moved.has_connections():
		for m: Dictionary in sample.members:
			if m.from != m.to and _states[m.key].motion_definition.family == "translation":
				support_moved.emit(self,m.key)
	# A drive, follower and control may all stop together. Report the
	# first transitioning member in directed path order once per chain.
	if not notices.is_empty():
		for chain: Dictionary in chains.values():
			for key: String in chain.members:
				if notices.has(key):
					status.emit(key,notices[key])
					break
	var result := finish_chains(true)
	result.applied = true
	return result

func finish_chains(source_clock := true) -> Dictionary:
	for root: String in chains.keys():
		var chain: Dictionary = chains[root]
		if source_clock != chain.members.any(func(k): return plan.indices.has(k)): continue
		for key: String in chain.waiting.duplicate():
			var s: Dictionary = _states.get(key,{})
			if s.is_empty() or not is_instance_valid(s.node): return fail("Required completion path became unavailable: "+key)
			if s.motion.is_empty():
				var result := _dispatch_chain(root,s.link)
				if not result.ok: return result
				chain.waiting.erase(key)
		if chain.waiting.is_empty() and not chain.members.any(func(key: String): return not _states[key].motion.is_empty()): chains.erase(root)
	return {"ok":true}
## MAGIC supplies an exact direct or prepared request. LOC retains lock/motion authority;
## a lock commit does not promise unobstructed closure or legal entry.
## Admission does not infer anti-magic from numeric difficulty. A previous
## player Lock can legitimately set difficulty at or above HELD_LOCK.
func magic_admission(target: Dictionary, action: String, direct: bool) -> String:
	if not target_current(target) or action not in target.capabilities: return "miss"
	var s: Dictionary = _states[target.key]
	if not s.ordinary: return "miss"
	if not s.motion.is_empty() or not _pick_pending.is_empty(): return "busy"
	if s.magic_protected or not assembly.core.world.unclaimed_physical_context(scope()).ok: return "protected"
	if direct and ((action == "open") == (s.lock == 0)): return "already"
	return "eligible"

func magic_operation(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = assembly.core
	if owner != c.object_spells or not owner.door_current(request) or request.get("session") != scope() or not target_current(request.get("target",{})) or request.get("action") not in ["open","lock"] or not preload("res://scripts/data/actor_input_formats.gd").integer(request.get("power"),1,1000000): return fail("Exact current door spell operation required.")
	var s: Dictionary = _states[request.target.key]
	var admission := magic_admission(request.target,request.action,request.get("direct",false))
	if admission != "eligible": return {"ok":true,"kind":admission,"attempted":false,"reason":"This lock resists magic." if admission == "protected" else "The door cannot accept this attempt yet."}
	if request.action == "open":
		if int(s.lock) > int(request.power): return {"ok":true,"kind":"open-failed","attempted":true,"reason":_text("open_failed")}
		if s.lock != 0: s.lock = 0; s.failed_skill = null; _changed(s); cue.emit(s.key,"unlock",s.node.global_position)
		if not s.open: _begin(s)
		return {"ok":true,"kind":"opened","attempted":true,"reason":_text("opened")}
	if int(s.lock) != 0: return {"ok":true,"kind":"lock-failed","attempted":true,"reason":_text("lock_failed")}
	s.lock = int(request.power); s.failed_skill = null; _changed(s)
	if s.open: _begin(s)
	return {"ok":true,"kind":"locked","attempted":true,"reason":_text("locked")}
func _text(key: String) -> String:
	return profile.get("lock_text",Data.LOCK_TEXT)[key]
func inspect(s: Dictionary, locked_kind := "lock_info") -> Dictionary:
	if not s.ordinary:
		var busy := false
		var blocked := false
		for key: String in paths.get(s.key,[]):
			if _states[key].motion.is_empty(): continue
			busy = true
			if _states[key].blocked: blocked = true; break
		return {"ok":true,"kind":"described","reason":s.motion_definition.get("label",plan.nodes.get(s.key,{}).get("label","A mechanism"))+(" — blocked; waiting for clearance." if blocked else " — moving." if busy else ".")}
	if not s.motion.is_empty(): return {"ok":true,"kind":"described","reason":"The door is moving."}
	if s.lock == 0: return {"ok":true,"kind":"described","reason":"An unlocked door."}
	if s.lock >= HELD_LOCK: return {"ok":true,"kind":locked_kind,"reason":_text("held")}
	if not _pick_pending.is_empty(): return {"ok":true,"kind":locked_kind,"reason":"A lockpicking result is still being delivered."}
	var core: RefCounted = assembly.core
	var actor: Dictionary = core.actors.physical_projection(scope(),core.player_actor)
	if not actor.ok: return actor
	if s.failed_skill != null and int(actor.skills.lockpicking) <= int(s.failed_skill): return {"ok":true,"kind":locked_kind,"reason":_text("retry")}
	var chance := _chance(s,actor)
	_operation.clear()
	if not chance.ok: return chance
	return {"ok":true,"kind":locked_kind,"reason":difficulty_text(chance.value)}
func difficulty_text(chance: int) -> String:
	var description := ""
	for label: Dictionary in profile.difficulty_labels:
		if chance < int(label.minimum): break
		description = label.text
	return description+(" ("+str(chance)+"%)" if profile.show_exact else "")
func _chance(s: Dictionary, actor: Dictionary) -> Dictionary:
	var core: RefCounted = assembly.core
	_operation = {"key":s.key,"revision":s.revision,"actor":core.player_actor,"actor_revision":actor.revision,"session":scope()}
	var input := {"skill":int(actor.skills.lockpicking),"level":int(actor.level),"difficulty":int(s.lock),"policy":profile.pick.duplicate(true)}
	var raw: Dictionary = core.formulas.invoke("loc.lockpick-raw",input,core,self,scope(),_operation)
	if not raw.ok: _operation.clear(); return raw
	input["raw"] = raw.value
	var chance: Dictionary = core.formulas.invoke("loc.lockpick-chance",input,core,self,scope(),_operation)
	if not chance.ok or chance.value < 0 or chance.value > 100: _operation.clear(); return fail("Required lockpicking formula unavailable.")
	return chance
func _pick(s: Dictionary) -> Dictionary:
	var core: RefCounted = assembly.core
	var settled: Dictionary = core.placement.prepare_mechanism_attempt(self,scope(),core.player_actor)
	if not settled.ok: return settled
	var actor: Dictionary = core.actors.physical_projection(scope(),core.player_actor)
	if not actor.ok or not core.actors.encounter_capabilities(scope(),core.player_actor).get("voluntary",false): return fail("Current CHAR lockpicking facts unavailable.")
	var skill: int = actor.skills.lockpicking
	if s.failed_skill != null and skill <= int(s.failed_skill): return {"ok":true,"kind":"retry_blocked","reason":_text("retry")}
	var chance := _chance(s,actor)
	if not chance.ok: return chance
	var source: Dictionary = core.randomness.source(scope(),self,"combat")
	var roll: Dictionary = preload("res://scripts/rule/random_mapping.gd").percentile(chance.value,source.source) if source.ok else source
	if not roll.ok: _operation.clear(); return roll
	# Preserve an assigned result only while the actual CHAR award is outstanding.
	_pick_pending = {"request":_operation.duplicate(true),"amount":int(profile.pick.practice),"success":roll.success,"skill":skill}
	return _finish_pick()

func bash(owner: Object, request: Dictionary) -> Dictionary:
	var core: RefCounted = assembly.core
	if owner != core.physical or not owner.environment_request_current(self,request) or request.get("session") != scope() or not core.world.nonmagical_context(scope()).ok: return fail("Current admitted COMBAT environmental strike required.")
	var identity: Dictionary = request.contact.get("binding",{})
	var key: String = str(identity.get("placement",""))+"/"+str(identity.get("record",""))
	if not _targets.has(key) or request.target != _targets[key].id: return fail("Original strike binding changed.")
	var s: Dictionary = _targets[key]
	if not _pick_pending.is_empty() and _pick_pending.request.key == key: return {"ok":true,"kind":"busy"}
	if program.has(key) and program[key].trigger in [5,8]: return scripts.trigger(key,"attack",request)
	if not s.ordinary: return {"ok":true,"kind":"wrong_trigger"}
	if not s.motion.is_empty(): return {"ok":true,"kind":"busy"}
	cue.emit(key,"bash",request.contact.point)
	if s.open or s.lock == 0: return _begin(s)
	if s.lock >= HELD_LOCK: return {"ok":true,"kind":"held"}
	var source: Dictionary = core.randomness.source(scope(),self,"combat")
	if not source.ok: return source
	var chance: int = clampi(int(profile.bash.offset)+int(profile.bash.difficulty)*int(s.lock),0,100)
	var roll := preload("res://scripts/rule/random_mapping.gd").percentile(chance,source.source)
	if not roll.ok: return roll
	if not roll.success: return {"ok":true,"kind":"bash_failed"}
	s.lock = 0; _changed(s)
	_begin(s)
	return {"ok":true,"kind":"bashed"}
func practice_current(request: Dictionary) -> bool: return live() and not _pick_pending.is_empty() and _pick_pending.request == request
func formula_operation_current(operation: Dictionary) -> bool:
	if not live() or _operation.is_empty() or operation != _operation or not _states.has(operation.key) or _states[operation.key].revision != operation.revision: return false
	return assembly.core.actors.physical_projection(scope(),operation.actor).get("revision") == operation.actor_revision
func _finish_pick() -> Dictionary:
	var work: Dictionary = _pick_pending
	if work.is_empty(): return {"ok":true}
	var result: Dictionary = assembly.core.actors.lockpick_practice(self,work.request,work.amount)
	if not result.ok: return result
	var s: Dictionary = _states[work.request.key]
	if work.success: s.lock = 0
	else: s.failed_skill = work.skill
	_changed(s)
	assembly.core.actors.release_lockpick_practice(self,work.request)
	_pick_pending = {}; _operation.clear()
	if work.success: cue.emit(s.key,"unlock",s.node.global_position); _begin(s)
	var outcome := "picked" if work.success else "pick_failed"
	return {"ok":true,"kind":outcome,"reason":_text(outcome)}
func _occupied(s: Dictionary, pose: Transform3D) -> bool:
	var query := PhysicsShapeQueryParameters3D.new(); query.shape = s.box
	query.transform = s.node.get_parent().global_transform*pose*Transform3D(Basis.IDENTITY,s.centre)
	var enemies: Object = assembly.core.get("enemies")
	var placement: Node = enemies.get("placement") if enemies != null else null
	var excluded: Array[RID] = [s.body.get_rid()]
	if is_instance_valid(placement):
		var passes: bool = not s.ordinary and panel_passes_enemies and placement.has_method("exclude_enemies") and placement.exclude_enemies(scope(),ticket,excluded)
		if passes:
			if placement.player_box_occupied(scope(),ticket,query.transform,s.box.size): return true
		elif placement.current_box_occupied(scope(),ticket,query.transform,s.box.size): return true
	query.collision_mask = 0xffffffff & ~TARGET_LAYER; query.exclude = excluded
	# Actual complete solid actor/rigid shapes, never a centre-distance heuristic.
	var hits: Array = s.node.get_world_3d().direct_space_state.intersect_shape(query,128)
	if hits.size() == 128: return true # Saturation never licenses new blocking.
	for hit: Dictionary in hits:
		if hit.collider is CharacterBody3D or hit.collider is RigidBody3D: return true
		if not s.ordinary and hit.collider is StaticBody3D:
			# Only exact guarded authored peers can interpenetrate the mechanism.
			# They retain their normal player collision. Never exclude a merged body.
			if assembly._hit_record(hit.collider,int(hit.shape)) not in s.sweep_contacts: return true
	return false
func _physics_process(delta: float) -> void:
	if scripts != null and scripts.active() and live() and assembly.core.gates.simulation(): scripts.advance(delta*assembly.core.gates.intended_rate)
	if _local_motion.is_empty() and _pick_pending.is_empty(): return
	if not live() or not assembly.core.gates.simulation(): return
	if not _pick_pending.is_empty(): _finish_pick()
	var elapsed: float = delta*assembly.core.gates.intended_rate
	for s: Dictionary in _local_motion.values():
		if not s.motion.is_empty():
			var m: Dictionary = s.motion
			var next: float = minf(m.duration,m.elapsed+elapsed)
			var previous: float = m.elapsed
			var slices := 1 if s.ordinary or s.special else maxi(1,int(ceil(absf(float(s.action.magnitude))*TAU/2048.0*(next-previous)/m.duration/deg_to_rad(1.0))))
			for step in slices:
				var at := lerpf(previous,next,float(step+1)/slices)
				var pose := _pose(s,lerpf(m.from,m.to,at/m.duration))
				if not (s.ordinary or s.special) and _occupied(s,pose): break
				if s.node.transform != pose: _geometry_changed()
				m.elapsed = at; s.node.transform = pose; _changed(s)
			if m.elapsed != previous:
				# A covered crossing can validate this leaf in the same tick,
				# before Godot flushes the parent's transform notification.
				s.body.force_update_transform()
			if m.elapsed == m.duration:
				s.open = m.to == 1.0; s.motion = {}; s.pending = (s.ordinary or s.special) and not s.open
				_target_layer(s)
				if (s.ordinary or s.special) and not s.open: cue.emit(s.key,"close",s.node.global_position)
		if s.pending and not _occupied(s,s.base):
			s.body.collision_layer = 1; s.pending = false; _changed(s); _geometry_changed()
		if not s.pending and s.motion.is_empty(): _local_motion.erase(s.key)
	var finished := finish_chains(false)
	if not finished.ok: assembly.core.required_service_lost(scope(),"mechanism-chain")

func save_status() -> Dictionary:
	if scripts != null and not scripts.settled(): return fail("Finish the current dungeon action before saving.")
	for s: Dictionary in _states.values():
		if not s.motion.is_empty() and s.motion_definition.is_empty(): return {"ok":false,"reason":"Wait for the door or mechanism to finish moving."}
	var ground: RefCounted = assembly.core.placement._ground_owner.get_ref() if assembly.core.placement._ground_owner != null else null
	if ground != null and (not ground.mechanisms.pending_commit.is_empty() or ground.mechanisms.reconstruction_required or not ground.crush_pending.is_empty() or not ground.crush_outcomes.is_empty()): return {"ok":false,"reason":"Mechanism commitment or compression recovery is unfinished."}
	return {"ok":_pick_pending.is_empty(),"reason":"Lockpicking settlement is unfinished." if not _pick_pending.is_empty() else ""}
func snapshot() -> Dictionary:
	var records := {}
	for key: String in _states:
		var s: Dictionary = _states[key]
		records[key] = {"definition":s.definition,"lock":s.lock,"failed_skill":s.failed_skill,"open":s.open,"pending":s.pending}
		if not s.motion_definition.is_empty(): records[key]["motion"] = s.motion.duplicate(true); records[key]["blocked"] = s.blocked
	var result := {"schema":"mechanisms-native-v2","layout":ticket.request.layout,"visit":visit(),"definition":definition,"records":records,"motion":{"sequence":motion_provider.revision if motion_provider != null else 0,"chains":chains.duplicate(true)},"rules":assembly.core.formulas.persistence_compatibility(["loc."])}
	if scripts != null: result["actions"] = scripts.snapshot()
	return result

func hydrate(participant: Object, packet: Dictionary) -> Dictionary:
	if participant != assembly.mechanism_native_owner() or not assembly.core.reconstruction.participant_current(participant,packet) or packet.phase != "hydrate": return fail("Exact current LOC native hydration required.")
	var payload: Dictionary = packet.payload.get("room",{}) if automatic_room else packet.payload
	if payload.get("visit") != visit(): return fail("Required restored LOC visit differs.")
	if payload.definition != definition or payload.records.size() != _states.size(): return fail("Required mechanism binding set changed.")
	for key: String in _states:
		if not payload.records.has(key): return fail("Required mechanism state absent: "+key)
		var s: Dictionary = _states[key]; var r: Dictionary = payload.records[key]
		if r.definition != s.definition: return fail("Required mechanism definition changed: "+key)
	_local_motion.clear()
	for key: String in _states:
		var s: Dictionary = _states[key]; var r: Dictionary = payload.records[key]
		if r.pending: _local_motion[key] = s
		s.lock = r.lock; s.failed_skill = r.failed_skill; s.open = r.open
		s.pending = r.pending # Pending closure stays nonblocking until restored occupants exist.
		s.motion = r.get("motion",{}).duplicate(true); s.blocked = r.get("blocked",false)
		var progress: float = (1.0 if s.open else 0.0) if s.motion.is_empty() else lerpf(s.motion.from,s.motion.to,s.motion.elapsed/s.motion.duration)
		s.node.transform = _pose(s,progress)
		PhysicsServer3D.body_set_state(s.body.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,s.body.global_transform)
		if s.ordinary or s.special: s.body.collision_layer = 1 if not s.open and not s.pending else 0
		_target_layer(s)
		_changed(s)
	_geometry_changed()
	if scripts != null: scripts.restore(payload.actions)
	chains = payload.motion.chains.duplicate(true)
	if motion_provider != null: motion_provider.revision = int(payload.motion.sequence); motion_provider.acknowledged = int(payload.motion.sequence)
	return {"ok":true}

extends RefCounted
## Persistent SAVE participant; delegates writes to the current LOC incarnation.
const Visit = preload("res://scripts/world/dungeon_visit.gd")
const UNVISITED := {"schema":"mechanisms-native-v2","unvisited":true}
const Data = preload("res://scripts/data/mechanisms.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Plan = preload("res://scripts/data/mechanism_plan.gd")
const Actions = preload("res://scripts/data/mechanism_actions.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
var _assembly: WeakRef
var prepared_geometry := {} # Current locked-content native preflight only.
var prepared_definition := ""
var prepared_input := ""
var prepared_content := -1
var _source_meshes := {} # Bounded source resources for one locked content ticket.
var _mesh_content := -1
# Settled VISIT state only. The original LOC object, colliders, links into
# the scene and callbacks are released immediately upon committed departure.
var _departed := {}
var _departed_scope := ""
func depart(owner: RefCounted, ticket: Dictionary, value: Dictionary) -> void:
	var c: RefCounted = _assembly.get_ref().core
	if owner != c.world.visit or not c.crossing_current(ticket): return
	_departed_scope = ticket.scope
	_departed = value.duplicate(true)
func release_visit(owner: RefCounted) -> void:
	if owner != _assembly.get_ref().core.world.visit: return
	_departed.clear()
	_departed_scope = ""
func _outside(scope: String) -> bool:
	var c: RefCounted = _assembly.get_ref().core
	return c.world._scope == scope and c.world._state.get("area",{}).get("kind") in ["exterior","building"] and c.world._state.has("traversal")
func _init(assembly: Node) -> void: _assembly = weakref(assembly)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_native_mechanisms","reason":reason}
func save_revision(_scope: String) -> String:
	var owner: Node = _assembly.get_ref().mechanism_owner()
	if _scope == _departed_scope and not _departed.is_empty():
		return Hash.digest([_departed,owner.revision if owner != null and owner.automatic_room else 0])
	if owner == null: return "absent"
	return str(owner.revision)+"/"+str(owner.motion_provider.revision if owner.motion_provider != null else 0)
func save_capture(request: Dictionary) -> Dictionary:
	var a: Node = _assembly.get_ref(); var owner: Node = a.mechanism_owner()
	var scope: String = request.get("session","")
	if a.core._save_capture and not a.core.gates.simulation() and _outside(scope):
		var first := Visit.unvisited(a.core.world._state)
		if first and not _departed.is_empty(): return fail("Unvisited dungeon has mechanism state.")
		if not first and (scope != _departed_scope or _departed.is_empty()): return fail("Missing departed mechanism state.")
		var payload := UNVISITED.duplicate() if first else _departed.duplicate(true)
		if owner != null and owner.automatic_room:
			var ready: Dictionary = owner.save_status()
			if not ready.ok: return fail(ready.reason)
			payload["room"] = owner.snapshot()
		return {"ok":true,"payload":payload,"labels":{}}
	if not a.core._save_capture or a.core.gates.simulation() or owner == null or owner.scope() != request.get("session"): return fail("Actual gated current LOC capture required.")
	var status: Dictionary = owner.save_status()
	return {"ok":true,"payload":owner.snapshot(),"labels":{}} if status.ok else fail(status.reason)
func _dungeon(payload: Dictionary) -> Dictionary:
	if not payload.has("room"): return payload
	var result := payload.duplicate()
	result.erase("room")
	return result

func _room_valid(room: Variant) -> bool:
	if not room is Dictionary or room.size()!=7 or room.get("schema")!="mechanisms-native-v2" or not room.get("layout") is String or not room.get("visit") is String or not room.get("records") is Dictionary or room.records.size()>255: return false
	if room.get("rules") != _assembly.get_ref().core.formulas.persistence_compatibility(["loc."]) or room.get("motion") != {"sequence":0,"chains":{}}: return false
	var inputs := {}
	for key: Variant in room.records:
		var r: Variant = room.records[key]
		if not key is String or not r is Dictionary or r.size() != 5 or not r.has_all(["definition","lock","open","pending","failed_skill"]): return false
		if not r.definition is String or not N.integer(r.lock,0,1000000) or (r.failed_skill != null and not N.integer(r.failed_skill,-1000000,1000000)) or not r.open is bool or not r.pending is bool or (r.open and r.pending): return false
		inputs[key] = r.definition
	return Hash.digest(inputs) == room.get("definition")

func save_validate(payload: Dictionary) -> Dictionary:
	if payload.has("room"):
		if not _room_valid(payload.room): return fail("Invalid current room door state.")
		payload = _dungeon(payload)
	if payload == UNVISITED: return {"ok":true}
	if prepared_definition == payload.get("definition") and prepared_input == Hash.digest(payload) and prepared_content == _assembly.get_ref().registry.content_ticket(): return {"ok":true}
	prepared_geometry = {}; prepared_definition = ""
	if not preload("res://scripts/save/bounded_json.gd").plain(payload):
		var fields := []
		for key in payload:
			if not preload("res://scripts/save/bounded_json.gd").plain(payload[key]): fields.append(str(key))
		return fail("Nonportable mechanism fields: "+str(fields))
	if payload.get("rules") != _assembly.get_ref().core.formulas.persistence_compatibility(["loc."]): return fail("Effective mechanism formula policy changed.")
	if not preload("res://scripts/save/bounded_json.gd").plain(payload) or payload.size() != 7+int(payload.has("actions")) or payload.get("schema") != "mechanisms-native-v2" or not payload.get("layout") is String or not payload.get("visit") is String or payload.visit.is_empty() or not payload.get("definition") is String or not payload.get("records") is Dictionary or payload.records.size() > 1024 or payload.get("rules") != _assembly.get_ref().core.formulas.persistence_compatibility(["loc."]) or not payload.get("motion") is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(payload.motion,["sequence","chains"]) or not N.integer(payload.motion.sequence,0,1000000000) or not payload.motion.chains is Dictionary or payload.motion.chains.size() > 64: return fail("Complete required LOC visit, current-state and formula policy payload required.")
	for key: String in payload.records:
		var r: Variant = payload.records[key]
		if not r is Dictionary or r.size() != 5+2*int(r.has("motion")) or not r.get("definition") is String or not N.integer(r.get("lock"),0,1000000) or (r.get("failed_skill") != null and not N.integer(r.failed_skill,-1000000,1000000)) or typeof(r.get("open")) != TYPE_BOOL or typeof(r.get("pending")) != TYPE_BOOL or (r.pending and r.open): return fail("Invalid lock/pose/failed-skill/pending state: "+key)
	var a: Node = _assembly.get_ref()
	if _mesh_content != a.registry.content_ticket(): _source_meshes.clear(); _mesh_content = a.registry.content_ticket()
	var layout: Dictionary = a.layouts.location_inputs(a.registry,payload.layout)
	if not layout.ok: return layout
	var admission: Dictionary = preload("res://scripts/loc/mechanisms.gd").admission(a.registry,payload.layout,layout)
	var expected := {}
	var plan := Plan.build(admission.record.value.secrets if admission.ok else [],payload.layout)
	if not plan.ok: return fail(plan.reason)
	var program := {}
	if admission.ok and admission.record.identity == layout.get("identity",{}):
		program = layout.data.get("classic_dungeon",{}).get("program",{})
	if program.is_empty():
		if payload.has("actions"): return fail("Unexpected saved dungeon actions.")
	elif not preload("res://scripts/loc/dungeon_actions.gd").valid(program,payload.get("actions")):
		return fail("Invalid saved dungeon action state.")
	if admission.ok:
		if admission.record.value.layout != payload.layout: return fail("Layout mechanism identity differs.")
		var read: Dictionary = a.registry.query(Data.DOMAIN,"profiles",admission.record.value.profile)
		if not read.ok: return fail("Required mechanism policy absent.")
		var secrets: Dictionary = plan.nodes
		var blocks := {}
		var resource_identities := {}
		var source_records := {}
		var generated: Dictionary = layout.data.get("classic_dungeon",{})
		for p: Dictionary in layout.data.placements:
			if p.context != "dungeon": continue
			if not blocks.has(p.block): blocks[p.block] = a.layouts.decode_block(a.registry,p.block)
			var block: Dictionary = blocks[p.block]
			if not block.ok: return block
			for record: Dictionary in block.definition.records:
				var key: String = p.id+"/"+record.id
				if generated.get("sealed",{}).has(key) and not admission.record.value.overrides.has(key): continue
				if generated.get("suppressed",{}).has(key):
					if secrets.has(key) or admission.record.value.overrides.has(key): return fail("Required saved door was suppressed: "+key)
					continue
				source_records[key] = {"record":record,"context":block.content_context}
				if record.get("door_metadata",{}).get("candidate",false) or secrets.has(key):
					var resource_key := Hash.digest(record.get("resource",{"model_id":record.get("model_id")}))
					if not resource_identities.has(resource_key):
						var request: Dictionary = record.duplicate(true); request.content_context = block.content_context
						var resource: Dictionary = a.layouts.classic_resource(request)
						if not resource.ok: return resource
						var provenance: Dictionary = resource.value.provenance() if resource.has("value") else resource.get("provenance",{})
						resource_identities[resource_key] = preload("res://scripts/loc/mechanisms.gd").resource_identity(provenance)
					var identity := {"layout":layout.identity,"placement":p.id,"record":record.id}
					var initial: Transform3D = Frame.placement(p)*Frame.pose(record.transform)
					if secrets.has(key):
						var target: String = record.get("action",{}).get("target","")
						var issue := Plan.binding_reason(secrets[key],record,p.id+"/"+target if not target.is_empty() else "",resource_identities[resource_key])
						if not issue.is_empty(): return fail(issue+" "+key)
					expected[key] = Plan.fingerprint(a.registry,identity,record,resource_identities[resource_key],admission.record.value.overrides.get(key,{}),secrets.get(key,{}),read.record.value,admission.record.identity,read.record.identity,initial)
					if secrets.get(key,{}).has("motion"):
						var motion: Dictionary = secrets[key].motion
						if not _source_meshes.has(resource_key):
							var request: Dictionary = record.duplicate(true); request.content_context = block.content_context
							var source: Dictionary = a.layouts.classic_resource(request)
							if not source.ok: return source
							var geometry := preload("res://scripts/loc/dungeon_geometry.gd").prepare(source)
							if not geometry.ok: return geometry
							_source_meshes[resource_key] = geometry.points
						var saved: Dictionary = payload.records.get(key,{})
						if not _motion_valid(saved,motion): return fail("Invalid source motion progress or obstruction: "+key)
						var progress: float = (1.0 if saved.open else 0.0) if saved.motion.is_empty() else lerpf(saved.motion.from,saved.motion.to,saved.motion.elapsed/saved.motion.duration)
						# Translation is authored in the placement frame; local controls
						# rotate about their actual model pivot.
						var pose: Transform3D = Frame.placement(p)*Actions.pose(Frame.pose(record.transform),motion,progress)
						prepared_geometry[key] = {"definition":"","motion":motion.duplicate(true),"pose":pose,"points":_source_meshes[resource_key],"support":plan.supports[key]}
						prepared_geometry[key].initial = initial
						prepared_geometry[key].record = identity
					elif payload.records.get(key,{}).has("motion"): return fail("Unsupported motion supplied for stationary owner: "+key)
					if prepared_geometry.has(key): prepared_geometry[key].definition = expected[key]
					if secrets.has(key) and not secrets[key].get("door_action",false):
						var state: Dictionary = payload.records.get(key,{})
						var special: bool = program.get(key,{}).get("special",false)
						var stationary: bool = not special and not secrets[key].has("motion") and (secrets[key].has("program_source") or record.get("action",{}).get("kind") == 30)
						if state.get("lock",0) != 0 or state.get("failed_skill") != null or (not special and state.get("pending",false)) or (stationary and state.get("open",false)): return fail("Non-door mechanism cannot inherit door/control state: "+key)
		for s: Dictionary in secrets.values():
			for contact: Dictionary in s.sweep_contacts:
				var peer: Dictionary = source_records.get(contact.key,{})
				if peer.is_empty() or Hash.digest(peer.record) != contact.record_sha256: return fail("Required authored sweep contact changed: "+contact.key)
				var request: Dictionary = peer.record.duplicate(true); request.content_context = peer.context
				var resource: Dictionary = a.layouts.classic_resource(request)
				if not resource.ok: return resource
				var provenance: Dictionary = resource.value.provenance() if resource.has("value") else resource.get("provenance",{})
				if provenance.get("sha256") != contact.resource_sha256: return fail("Required authored sweep geometry changed: "+contact.key)
	if expected.size() != payload.records.size(): return fail("Required saved mechanism binding count changed: "+str(expected.size())+" / "+str(payload.records.size()))
	for key: String in expected:
		if not payload.records.has(key) or payload.records[key].definition != expected[key]: return fail("Required saved mechanism definition changed: "+key)
	if (Hash.digest([expected,program]) if not program.is_empty() else Hash.digest(expected) if admission.ok else "") != payload.definition: return fail("Required mechanism binding-set fingerprint differs.")
	var nodes: Dictionary = plan.nodes
	var covered := {}
	for root: String in payload.motion.chains:
		var chain: Variant = payload.motion.chains[root]
		if not chain is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(chain,["members","waiting","age"]) or not chain.members is Array or not chain.waiting is Array or not preload("res://scripts/data/enemy_archetypes.gd").number(chain.age,0,7680): return fail("Invalid unfinished mechanism dispatch.")
		var path: Array = plan.paths.get(root,[])
		if path.is_empty() or path != chain.members or chain.waiting.size() > 1: return fail("Unfinished mechanism path differs from locked linear graph.")
		var directions := {}
		var sets: Dictionary = plan.directions[root]
		for member: String in path:
			var active: Dictionary = payload.records[member].get("motion",{})
			if not active.is_empty():
				if directions.has(sets[member]) and directions[sets[member]] != active.to: return fail("Linked source directions disagree.")
				directions[sets[member]] = active.to
		if directions.is_empty(): return fail("Unfinished native chain needs current motion, not completed dispatch history.")
		var dispatched := true
		for member: String in path:
			if nodes[member].has("motion"):
				var current: Dictionary = payload.records[member]
				if not dispatched and not current.motion.is_empty(): return fail("Undispatched source successor already has motion.")
				var direction: Variant = directions.get(sets[member])
				if direction != null and current.motion.is_empty() and current.open != (direction == 1.0 if dispatched else direction == 0.0): return fail("Source endpoint contradicts unfinished chain direction.")
			if member in chain.waiting: dispatched = false
		for member: String in path:
			if covered.has(member): return fail("Conflicting active mechanism chains.")
			covered[member] = true
			var m: Dictionary = payload.records[member].get("motion",{})
			if not m.is_empty() and (m.start > chain.age or absf(float(m.elapsed)-(float(chain.age)-float(m.start))) > 0.000001): return fail("Source motion progress differs from its current dispatch clock.")
		var waiting := {}
		var blocked: Variant = null
		for member: String in path:
			if not payload.records[member].get("motion",{}).is_empty():
				if blocked != null and blocked != payload.records[member].blocked: return fail("Incoherent linked source obstruction state.")
				blocked = payload.records[member].blocked
		for member: Variant in chain.waiting:
			if not member is String or waiting.has(member) or member not in path or nodes[member].get("motion",{}).get("link_timing") != "completion" or nodes[member].link.is_empty() or payload.records[member].motion.is_empty(): return fail("Infeasible pending completion link.")
			waiting[member] = true
		if chain.waiting.is_empty() and not path.any(func(key: String): return not payload.records[key].get("motion",{}).is_empty()): return fail("Completed mechanism work must be released.")
	for group: Array in plan.groups.values():
		var first: Dictionary = payload.records[group[0]]
		for key: String in group:
			var peer: Dictionary = payload.records[key]
			if first.open != peer.open or first.motion != peer.motion or first.blocked != peer.blocked: return fail("Rigid follower disagrees with drive.")
	for key: String in prepared_geometry:
		if not payload.records[key].motion.is_empty() and not covered.has(key): return fail("Moving node lacks its current chain context.")
	prepared_definition = payload.definition
	prepared_input = Hash.digest(payload); prepared_content = a.registry.content_ticket()
	return {"ok":true}

func source_geometry(payload: Dictionary) -> Dictionary:
	if prepared_definition != payload.get("definition") or prepared_input != Hash.digest(payload) or prepared_content != _assembly.get_ref().registry.content_ticket():
		var checked := save_validate(payload)
		if not checked.ok: return checked
	# MOVE receives a detached projection, never a mutable alias into LOC's
	# validated cache. Packed geometry remains copy-on-write; no scene is copied.
	return {"ok":true,"geometry":prepared_geometry.duplicate(true)}

func _motion_valid(state: Dictionary, spec: Dictionary) -> bool:
	if not state.has("motion") or not state.motion is Dictionary or typeof(state.get("blocked")) != TYPE_BOOL: return false
	if state.motion.is_empty(): return not state.blocked
	var m: Dictionary = state.motion
	return preload("res://scripts/data/enemy_archetypes.gd").keys(m,["from","to","elapsed","duration","start"]) and (m.from == 0.0 or m.from == 1.0) and m.to == 1.0-float(m.from) and state.open == (m.from == 1.0) and preload("res://scripts/data/enemy_archetypes.gd").number(m.elapsed,0,float(spec.duration)) and preload("res://scripts/data/enemy_archetypes.gd").number(m.start,0,7680) and float(m.elapsed) < float(spec.duration) and m.duration == spec.duration
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var world: Dictionary = payloads.get("base/world",{})
	var state: Dictionary = payloads.get("base/mechanisms",{})
	var child: Dictionary = world.get("area",{})
	if state.has("room"):
		if child.get("kind") != "building" or child.get("visit") != state.room.visit or child.get("layout") != state.room.layout: return fail("Saved room mechanism visit differs.")
	if Visit.unvisited(world): return {"ok":_dungeon(state) == UNVISITED}
	if world.get("traversal",{}).get("dungeon",world.get("layout")) != state.get("layout") or world.get("visit",{}).get("id") != state.get("visit"): return fail("Saved WORLD/LOC layout or visit differs.")
	if world.get("scenario",{}).get("capability") == "dungeon-doors-native-v1" and state.get("records",{}).is_empty() and not world.get("traversal",{}).has("site"): return fail("Door capability requires actual door state.")
	return {"ok":true}
func save_restore_dependencies(_payload: Dictionary) -> Dictionary: return {"ok":true,"identities":[],"references":[],"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary: return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["hydrate","link"]}
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: Node = _assembly.get_ref()
	if not a.core.reconstruction.participant_current(self,packet): return fail("Exact LOC reconstruction phase required.")
	if _outside(packet.ticket.scope):
		var room: Node = a.mechanism_owner()
		if packet.payload.has("room") != (room != null and room.automatic_room): return fail("Occupied layout mechanism set changed.")
		if packet.phase == "hydrate":
			if packet.payload.has("room"):
				var restored: Dictionary = room.hydrate(self,packet)
				if not restored.ok: return restored
			if not Visit.unvisited(a.core.world._state):
				_departed = _dungeon(packet.payload).duplicate(true)
				_departed_scope = packet.ticket.scope
			return {"ok":true,"request":packet,"identities":[]}
		prepared_geometry.clear(); prepared_definition = ""; prepared_input = ""; _source_meshes.clear(); _mesh_content = -1
		if Visit.unvisited(a.core.world._state):
			return {"ok":true,"request":packet,"linked":_departed.is_empty() and _dungeon(packet.payload) == UNVISITED}
		return {"ok":true,"request":packet,"linked":_departed_scope == packet.ticket.scope and _departed == _dungeon(packet.payload)}
	var owner: Node = a.mechanism_owner()
	if owner == null: return fail("Required reconstructed mechanism geometry absent.")
	var result: Dictionary = owner.hydrate(self,packet) if packet.phase == "hydrate" else {"ok":owner.definition == packet.payload.definition,"linked":true}
	if packet.phase == "link": prepared_geometry.clear(); prepared_definition = ""; prepared_input = ""; _source_meshes.clear(); _mesh_content = -1
	if packet.phase == "hydrate": result.identities = []
	return result.merged({"request":packet},true)

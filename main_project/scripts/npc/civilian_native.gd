extends RefCounted
## SAVE captures settled identity plus MOVE's current world poses. No leases,
## transient choices, expired IDs, scene objects or relationship receipts.
const RECORD := "base/civilians"
const VERSION := "outdoor-civilians-v1"
const Policy = preload("res://scripts/data/civilian_policy.gd")
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Location = preload("res://scripts/world/location_context.gd")
const Motion = preload("res://scripts/move/civilian_motion.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
var _owner: WeakRef
var _pending := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func retire() -> void: _pending = {}
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_civilians","reason":reason}

func snapshot() -> Dictionary:
	var npc: RefCounted = _owner.get_ref()
	var people := {}
	for id: String in npc.actors:
		var p: Dictionary = npc.motion.poses[id]
		people[id] = {"person":npc.actors[id].person.duplicate(true),"foot":Context.vector(p.foot),"facing":Context.vector(p.facing)}
	return {"schema":VERSION,"serial":npc._serial,"town":npc.town,"vacancies":npc.vacancies.duplicate(),"people":people}

func save_revision(_scope: String) -> String: return str(hash(snapshot()))

func save_capture(request: Dictionary) -> Dictionary:
	var npc: RefCounted = _owner.get_ref()
	var c: RefCounted = npc._core.get_ref()
	if not c._save_capture or c.gates.simulation() or request.get("session")!=c.gates.session or not _pending.is_empty() or c.world.crossing.busy() or c.travel.active(): return fail("Settled civilian boundary required.")
	for row: Dictionary in npc.actors.values():
		if row.hold: return fail("Finish the conversation before saving.")
	npc.cancel_admission()
	var p := snapshot()
	var result := save_validate(p)
	return {"ok":true,"payload":p} if result.ok else result

func save_validate(p: Dictionary) -> Dictionary:
	if not Plain.plain(p) or not Policy.Streets.exact(p,["schema","serial","town","vacancies","people"]) or p.schema!=VERSION or not Policy.N.integer(p.serial,0,9007199254740991):
		return fail("Current outdoor identity allocation required.")
	if not p.town is String or (not p.town.is_empty() and not Policy.Geo.valid_ref(p.town)) or not p.vacancies is Dictionary or not p.people is Dictionary or p.people.size()>256 or (p.town.is_empty() and not p.people.is_empty()): return fail("Invalid outdoor visit.")
	var used: int = p.people.size()
	for key: String in p.vacancies:
		if not Policy.Geo.valid_ref(key) or not Policy.N.integer(p.vacancies[key],1,256): return fail("Invalid civilian vacancy.")
		used += int(p.vacancies[key])
	if used>p.serial: return fail("More current identities than allocations.")
	for actor: String in p.people:
		if actor.length()>25: return fail("Invalid civilian key.")
		var n := actor.trim_prefix("civilian-").to_int()
		var item: Variant = p.people[actor]
		if n<1 or n>p.serial or actor!="civilian-"+str(n) or not Policy.Streets.exact(item,["person","foot","facing"]): return fail("Invalid civilian key or placement.")
		if not Policy.compatible(item.person) or not Context.finite_vector(item.foot,1000000) or not Context.finite_vector(item.facing,1) or Context.unpack(item.facing) not in Motion.DIRECTIONS: return fail("Invalid civilian appearance or pose.")
	return {"ok":true}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get(RECORD,{})
	var w: Dictionary = payloads.get("base/world",{})
	if not save_validate(p).ok or not w.get("area") is Dictionary: return fail("Missing civilian visit join.")
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	var registry: RefCounted = c.actors.definitions
	for key: String in p.vacancies:
		var place: Dictionary = registry.query("geography.inputs",key.get_slice("#",0),key.get_slice("#",1))
		if not place.ok or place.record.value.kind!="location": return fail("Missing vacancy site.")
	if w.area.kind!="exterior":
		var parent: String = w.location if w.area.kind=="building" else ""
		if p.town!=parent or not p.people.is_empty(): return fail("Civilian visit differs from occupied area.")
		return {"ok":true}
	if w.has("geography") and w.has("spatial"):
		var position: Variant = payloads.get("base/movement",{}).get("player",{}).get("position")
		if not Context.finite_vector(position,1000000): return fail("Missing civilian MOVE join.")
		var membership := Location.saved_street(registry,w.layout,w.geography.pixel,Context.unpack(position),Context.unpack(w.spatial.translation))
		if not membership.ok or membership.town!=p.town: return fail("Outdoor visit differs from saved street.")
	elif not p.town.is_empty():
		return fail("Outdoor visit requires a geographic frame.")
	if p.town.is_empty(): return {"ok":true}
	var area := Buildings.site(registry,w.layout,p.town)
	if area.is_empty(): return fail("Outdoor settlement unavailable.")
	var rect: Array = area.footprint.bounds
	for actor: String in p.people:
		var foot: Array = p.people[actor].foot
		if foot[0]<rect[0] or foot[0]>=rect[2] or foot[2]<rect[1] or foot[2]>=rect[3]: return fail("Saved civilian outside settlement.")
		if payloads.get("base/character",{}).get("records",{}).has(actor) or payloads.get("base/npc",{}).get("actors",{}).has(actor): return fail("Duplicate actor claim.")
	return {"ok":true}

func save_restore_dependencies(p: Dictionary) -> Dictionary:
	var ids := []
	for id: String in p.people: ids.append({"scope":"npc","kind":"actor","id":id})
	return {"ok":true,"identities":ids,"references":[],"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var result := save_validate(packet.payload)
	if not result.ok: return result
	return {"ok":true,"request":packet,"phases":["hydrate","link","verify"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var npc: RefCounted = _owner.get_ref()
	if not npc._core.get_ref().reconstruction.participant_current(self,packet): return fail("Expired civilian reconstruction.")
	if packet.phase=="hydrate" and _pending.is_empty() and npc.actors.is_empty():
		_pending = packet.payload.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies(_pending).identities}
	if packet.phase=="link" and _pending==packet.payload: return {"ok":true,"request":packet,"linked":true}
	if packet.phase=="verify" and _pending==packet.payload:
		var built := present(packet.ticket.scope)
		if not built.ok: return built
		if npc.actors.size()!=packet.payload.people.size() or not npc.actors.has_all(packet.payload.people.keys()): return fail("Resident registration changed.")
		return {"ok":true,"request":packet,"verified":true,"geometry":npc._core.get_ref().world.geometry(packet.ticket.scope)}
	return fail("Civilian reconstruction changed.")

func sweeps(p: Dictionary, offset: Vector3) -> Array:
	var result := []
	for item: Dictionary in p.get("people",{}).values():
		result.append({"position":Context.unpack(item.foot)+offset,"radius":0.5})
	return result

func present(scope: String) -> Dictionary:
	var npc: RefCounted = _owner.get_ref()
	var c: RefCounted = npc._core.get_ref()
	if _pending.is_empty(): return fail("Missing civilian reconstruction.")
	var place: Dictionary = c.world.presence(scope)
	if _pending.town!=place.get("town",""): return fail("Resolved outdoor town changed.")
	npc.town = _pending.town
	npc._scope = scope
	npc._side = place.get("area","")
	npc._serial = int(_pending.serial)
	npc.vacancies = _pending.vacancies.duplicate()
	if not _pending.people.is_empty():
		if not npc._open() or not npc.motion.refresh(npc.site,c.placement.frame_position()): return fail("Street unavailable for restore.")
		for actor: String in _pending.people:
			var item: Dictionary = _pending.people[actor]
			var foot := Context.unpack(item.foot)
			if not npc.visuals.prepare(item.person) or not npc.motion.support(foot,true).is_finite() or not npc.motion.clear_segment(actor,foot,foot,true):
				npc._close()
				return fail("Civilian art or MOVE support unavailable for "+actor)
			npc.motion.put(actor,foot,Context.unpack(item.facing))
		# No actor is visible until every identity and pose has passed.
		for actor: String in _pending.people:
			var item: Dictionary = _pending.people[actor]
			npc.motion.remove(actor)
			npc._publish(actor,item.person,Context.unpack(item.foot),Context.unpack(item.facing))
		npc.visuals.render(npc.motion.poses,0)
	_pending = {}
	return {"ok":true}

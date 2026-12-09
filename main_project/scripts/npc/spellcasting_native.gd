extends RefCounted
## Only current fractional tactical cadence. No choices, rolls or request trees.
const VERSION := "npc-spellcasting-native-v1"
const Data = preload("res://scripts/data/npc_spellcasting.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _owner: WeakRef
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_npc_spellcasting_native","reason":reason}
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return str(hash([a._states,a._operation,a._decision,a._busy]))
func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c._save_capture or request.get("session") != a._scope or a._busy or not a._operation.is_empty() or not a._decision.is_empty(): return fail("Finish the current tactical opportunity before capture.")
	return {"ok":true,"payload":capture_state()}
func capture_state() -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var states := {}
	for actor: String in a._states:
		var s: Dictionary = a._states[actor]
		states[actor] = {"phase_ns":s.phase_ns,"policy":s.policy,"signature":s.signature}
	return {"schema":VERSION,"states":states}
func save_validate(p: Dictionary) -> Dictionary:
	if not E.keys(p,["schema","states"]) or p.schema != VERSION or not p.states is Dictionary or p.states.size() > 4096: return fail("Complete bounded NPC spell cadence required.")
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	for actor in p.states:
		var s: Variant = p.states[actor]
		if not E.IDs.valid_id(actor) or not E.keys(s,["phase_ns","policy","signature"]) or not E.IDs.valid_id(s.policy) or not s.signature is String: return fail("Typed current cadence association required.")
		var read: Dictionary = c.actors.definitions.query(Data.DOMAIN,"profiles",s.policy)
		if not read.ok or read.record.value.kind != "tactics" or Hash.digest(read.record.value) != s.signature or not E.N.integer(s.phase_ns,0,int(read.record.value.opportunity_ns)-1): return fail("Required tactical policy/phase is incompatible.")
	return {"ok":true}
func save_restore_dependencies(p: Dictionary) -> Dictionary:
	var references := []
	for actor: String in p.states: references.append({"participant":"base/npc","scope":"npc","kind":"actor","id":actor})
	return {"ok":true,"identities":[],"references":references,"later":[]}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/enemy-spells",{})
	if p.is_empty(): return {"ok":true}
	var npc: Dictionary = payloads.get("base/npc",{})
	var books: Dictionary = payloads.get("base/magic",{}).get("actors",{})
	for actor: String in p.states:
		var record: Dictionary = npc.get("records",{}).get(npc.get("actors",{}).get(actor,""),{})
		if record.get("archetype",{}).get("spellcasting","none") != p.states[actor].policy or npc.get("defeated",{}).has(actor): return fail("Cadence requires its current living assigned caster.")
		if not books.has(actor): return fail("Initialized tactical cadence requires its actual MAGIC knowledge.")
		var known: Array = books[actor].entries.values().map(func(e: Dictionary): return e.spell)
		for spell: String in E.spells_at(record.archetype,int(record.assignment.level)):
			if spell not in known: return fail("Assigned autonomous spell knowledge is missing.")
	for actor: String in books:
		if npc.get("actors",{}).has(actor) and books[actor].entries.values().any(func(e: Dictionary): return e.source.grant == "enemy-ai") and not p.states.has(actor): return fail("Autonomous knowledge requires its current tactical cadence.")
	return {"ok":true}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact NPC cadence reconstruction required.")
	if packet.phase == "hydrate":
		if not a._states.is_empty() or not a._operation.is_empty() or not a._decision.is_empty(): return fail("Retire the prior NPC cadence before hydration.")
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		a._scope = packet.ticket.scope
		for actor: String in packet.payload.states:
			a._states[actor] = packet.payload.states[actor].merged({"intent":{},"progressed":-1,"offsets":[],"offset_index":0},true)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link": return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported NPC cadence phase.")

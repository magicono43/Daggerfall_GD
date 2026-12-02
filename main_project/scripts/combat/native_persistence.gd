extends RefCounted
## Native coordinator for owner-defined assigned combat/AI outcomes. Fresh RNG
## streams belong to CORE/RULE; no generator state is captured or restored here.
const VERSION := "combat-native-v1"
const Plain = preload("res://scripts/save/bounded_json.gd")
const Context = preload("res://scripts/save/native_context.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var _owner: WeakRef
var _published := {}
var _early := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_native_combat","reason":reason}
func _owners() -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	return {"physical":a,"player":core.player_combat,"enemy":core.combat,"sensing":core.sensing,"motion":core.movement}
func save_revision(_scope: String) -> String:
	var revision := {}
	for id in _owners():
		revision[id] = _owners()[id].native_revision()
	return str(hash(revision))
func save_capture(request: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not core._save_capture: return fail("Actual SAVE capture fence required.")
	return capture_records(core.provider,request.get("session",""))
func capture_records(owner: Object, scope: String) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if owner != core.provider or scope != core.snapshot().session or not core.snapshot().ready or core.gates.simulation(): return fail("Current gated native combat boundary required.")
	var payload := {"schema":VERSION,"owners":{},"rules":core.formulas.persistence_compatibility(["combat.","move.","npc."])}
	for id in _owners():
		var captured: Dictionary = _owners()[id].native_capture()
		if not captured.ok: return fail("Combat/AI owner cannot capture its native facts: "+id+" / "+str(captured.get("kind","")))
		payload.owners[id] = captured.payload
	var checked := save_validate(payload)
	return {"ok":true,"payload":payload,"labels":{}} if checked.ok else checked
func save_validate(payload: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not Plain.plain(payload) or payload.size() != 3 or payload.get("schema") != VERSION or not payload.get("owners") is Dictionary or payload.owners.size() != 5 or payload.get("rules") != core.formulas.persistence_compatibility(["combat.","move.","npc."]): return fail("Complete compatible owner-defined combat/AI records required.")
	for id in _owners():
		if not payload.owners.get(id) is Dictionary: return fail("Missing native combat owner: "+id)
		var checked: Dictionary = _owners()[id].native_validate(payload.owners[id])
		if not checked.ok: return fail("Invalid native combat owner: "+id+" / "+str(checked.get("kind","")))
	return {"ok":true}
func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	var ids := []
	if payload.owners.physical.get("disabled",false): return {"ok":true,"identities":[],"references":[],"later":[]}
	for id in payload.owners.physical.attacks: ids.append({"scope":"combat","kind":"player-attack","id":id})
	for id in payload.owners.physical.targets: ids.append({"scope":"combat","kind":"settlement","id":id})
	var selected := {}
	for id in payload.owners.enemy.outcomes:
		ids.append({"scope":"combat","kind":"enemy-attack","id":id})
		var intent: Dictionary = payload.owners.enemy.outcomes[id].intent
		selected["npc:"+intent.actor] = {"participant":"base/npc","scope":"npc","kind":"actor","id":intent.actor}
		selected["char:"+intent.target] = {"participant":"base/character","scope":"character","kind":"actor","id":intent.target}
	for observer in payload.owners.sensing.tracks:
		selected["npc:"+observer] = {"participant":"base/npc","scope":"npc","kind":"actor","id":observer}
		for target in payload.owners.sensing.tracks[observer]: selected["char:"+target] = {"participant":"base/character","scope":"character","kind":"actor","id":target}
	for actor in payload.owners.motion.states:
		selected["npc:"+actor] = {"participant":"base/npc","scope":"npc","kind":"actor","id":actor}
		selected["body:"+actor] = {"participant":"base/movement","scope":"movement","kind":"body","id":actor}
	var refs := []; var keys := selected.keys(); keys.sort()
	for key in keys: refs.append(selected[key])
	return {"ok":true,"identities":ids,"references":refs,"later":[]}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/rules",{})
	if p.get("schema") != VERSION: return fail("Native combat assignments required.")
	if p.owners.physical.get("disabled",false) or p.owners.player.get("disabled",false):
		var world: Dictionary = payloads.get("base/world",{})
		if not p.owners.physical.get("disabled",false) or not p.owners.player.get("disabled",false) or not world.has("scenario") or not payloads.get("base/npc",{}).get("operations",{}).is_empty(): return fail("Disabled combat requires the qualified walking scenario and no NPCs.")
		for record: Dictionary in payloads.get("base/character",{}).get("records",{}).values():
			if record.record.has("combat"): return fail("Disabled combat cannot discard CHAR combat history.")
		return {"ok":true}
	var chars: Dictionary = payloads.get("base/character",{}).get("records",{})
	for id in p.owners.physical.attacks:
		var attack: Dictionary = p.owners.physical.attacks[id]
		var record: Dictionary = chars.get(attack.request.actor,{}).get("record",{})
		var retained: Dictionary = record.get("combat",{}).get("attacks",{}).get(id,{})
		if not N.equal_input(retained.get("request"),attack.cost_request) or retained.get("finished") != true: return fail("COMBAT/CHAR retained cost association differs.")
	for id in p.owners.physical.issued:
		var request: Dictionary = p.owners.physical.issued[id]
		var receipt: Dictionary = chars.get(request.actor,{}).get("record",{}).get("vitals",{}).get("receipts",{}).get(request.caller,{}).get(id,{})
		if not N.equal_input(receipt.get("request"),request) or receipt.get("acknowledged") != true: return fail("COMBAT/CHAR retained vital association differs.")
	return preload("res://scripts/combat/npc_native_links.gd").validate(payloads,_owner.get_ref()._core.get_ref().actors.definitions)
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["early","hydrate","link"]}
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return fail("Exact active combat reconstruction phase required.")
	if packet.phase == "early":
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		for id in _owners():
			if not _owners()[id].has_method("native_early"): continue
			var restored: Dictionary = _owners()[id].native_early(self,packet,packet.payload.owners[id])
			if not restored.ok: return restored
		_early = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet}
	if packet.phase == "hydrate" and _early == packet.ticket:
		var world: Dictionary = core.world.projection(packet.ticket.scope)
		var layouts := {world.state.layout:core.world.native_layout_ticket(world.state.layout)}
		for id in _owners():
			var hydrated: Dictionary = _owners()[id].native_hydrate(self,packet,packet.payload.owners[id],layouts)
			if not hydrated.ok: return hydrated
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies(packet.payload).identities}
	if packet.phase == "link": return {"ok":true,"request":packet,"linked":_published == packet.ticket}
	return fail("Unsupported or unhydrated combat phase.")

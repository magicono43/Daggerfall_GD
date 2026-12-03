extends RefCounted
## NPC retains construction outcomes and branch identity; CHAR/ITEM/MOVE retain
## their own actor, custody and physical facts. No construction API runs on load.
const VERSION := "npc-native-v2"
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Health = preload("res://scripts/rule/enemy_health.gd")
const FIELDS := ["actor","archetype","definition","body","loadout","slot","player_level","progression_context","assignment","health","gear","candidate","phase","physical","registered","available","activated","result"]
const OPTIONAL := ["inventory","loot_result","attempts"]
var _owner: WeakRef
var _published := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_npc_native","reason":reason}

## Read-only identity projection for restored records while fresh construction
## requesters remain unavailable behind CORE's load gates.
func native_actor_current(scope: String, operation: String, actor: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	var state: Dictionary = a._operations.get(operation,{})
	var admitted: bool = (_published == core.ticket() and core.snapshot().phase in ["initializing","reconstruction"]) or (core.snapshot().ready and _published.get("scope") == scope)
	return admitted and core.snapshot().session == scope and not state.is_empty() and state.request.session == scope and state.actor == actor and state.phase == "committed" and a._instances.get(actor) == operation and a._actors.get(actor) == operation

func _portable(value: Variant, scope: String, content: int) -> Variant:
	return Context.geometry_records(value,scope,content)

func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return str(a._serial)+":"+str(hash([a._operations,a._defeated,a._equipment_receipts]))

func save_capture(request: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not core._save_capture or request.get("session") != core.snapshot().session: return fail("Actual SAVE capture fence required.")
	return capture_records(core.provider,request.session)

func capture_records(owner: Object, scope: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if owner != core.provider or scope != core.snapshot().session or not core.snapshot().ready or core.gates.simulation() or a._busy: return fail("Current gated settled NPC boundary required.")
	var operations := {}
	var content: int = core.actors.definitions.content_ticket()
	for key in a._operations:
		var state: Dictionary = a._operations[key]
		if state.request.session != scope or state.owner.get_ref() != owner or state.has("closing") or state.phase not in ["committed","cancelled","retired","rejected","exhausted"]: return fail("NPC construction/requester is not settled or has no native identity contract.")
		var record := {"request":_portable(state.request,scope,content)}
		for field in FIELDS: record[field] = _portable(state[field],scope,content)
		for field in OPTIONAL:
			if state.has(field): record[field] = _portable(state[field],scope,content)
		operations[key] = record
	var slots := {}
	for key: String in a._slots:
		if not key.begins_with(scope+":"): return fail("NPC slot belongs to another session.")
		slots[key.substr(scope.length()+1)] = a._slots[key]
	var payload := {"schema":VERSION,"serial":a._serial,"operations":operations,"actors":a._actors.duplicate(true),"instances":a._instances.duplicate(true),"slots":slots,"defeated":_portable(a._defeated,scope,content),"equipment_receipts":_portable(a._equipment_receipts,scope,content)}
	var checked := save_validate(payload)
	return {"ok":true,"payload":payload,"labels":{}} if checked.ok else checked

func save_validate(payload: Dictionary) -> Dictionary:
	if not Plain.plain(payload) or payload.size() != 8 or payload.get("schema") != VERSION or not N.integer(payload.get("serial"),0,9007199254740991): return fail("Bounded complete NPC native schema required.")
	for field in ["operations","actors","instances","slots","defeated","equipment_receipts"]:
		if not payload.get(field) is Dictionary: return fail("Missing native NPC ledger: "+field)
	var a: RefCounted = _owner.get_ref()
	var actor_ids := {}
	for key in payload.operations:
		var state: Variant = payload.operations[key]
		if not state is Dictionary or state.size() != 1+FIELDS.size()+int(state.has("inventory"))+int(state.has("loot_result"))+int(state.has("attempts")): return fail("Complete native construction record required.")
		for field in FIELDS:
			if not state.has(field): return fail("Missing construction fact: "+field)
		var request: Variant = state.get("request")
		if not request is Dictionary or request.size() != 6 or request.get("session") != Context.SCOPE or request.get("operation") != key or not request.get("layout_ticket") is Dictionary or request.layout_ticket.size() != 1 or not request.layout_ticket.get("layout") is String: return fail("Native NPC source request differs.")
		if not state.actor is String or not state.actor.begins_with("enemy-") or not state.actor.substr(6).is_valid_int() or str(int(state.actor.substr(6))) != state.actor.substr(6) or int(state.actor.substr(6)) < 1 or int(state.actor.substr(6)) > payload.serial or actor_ids.has(state.actor): return fail("Duplicate or out-of-range NPC identity.")
		actor_ids[state.actor] = key
		for field in ["archetype","slot","body","loadout","definition","assignment","health","gear","progression_context","result"]:
			if not state[field] is Dictionary: return fail("Malformed construction record: "+field)
		if state.phase not in ["committed","cancelled","retired","rejected","exhausted"]: return fail("Unfinished NPC construction.")
		for field in ["physical","registered","available","activated"]:
			if typeof(state[field]) != TYPE_BOOL: return fail("Explicit NPC phase facts required.")
		if not N.integer(state.candidate,0,65536) or not N.integer(state.player_level,1,65535): return fail("Invalid retained NPC construction bounds.")
		var archetype: Dictionary = a._definition(request.get("archetype",""),"archetype")
		var slot: Dictionary = a._definition(request.get("slot",""),"slot")
		if not archetype.ok or not slot.ok: return fail("NPC source definitions unavailable.")
		var body: Dictionary = a._definition(archetype.record.value.body,"body")
		var loadout: Dictionary = a._definition(archetype.record.value.loadout,"loadout")
		if not body.ok or not loadout.ok or not N.equal_input(state.archetype,archetype.record.value) or not N.equal_input(state.slot,slot.record.value) or not N.equal_input(state.body,body.record.value) or not N.equal_input(state.loadout,loadout.record.value) or state.definition != archetype.record.identity: return fail("Selected native NPC definitions differ.")
		if request.archetype not in state.slot.archetypes or request.layout_ticket.layout != state.slot.layout: return fail("NPC slot binding differs.")
		if state.phase == "committed":
			if not state.physical or not state.registered or not state.available or not state.activated or payload.actors.get(state.actor) != key or payload.instances.get(state.actor) != key or payload.slots.get(request.slot) != key or state.result.get("ok") != true or state.result.get("actor") != state.actor: return fail("Committed NPC registration facts differ.")
			if state.assignment.size() != 2 or not N.integer(state.assignment.get("level"),int(state.archetype.level.minimum),int(state.archetype.level.maximum)) or not Health.valid_state(state.assignment.get("health")) or not state.assignment.health.settled or not N.equal_input(state.health,state.assignment.health): return fail("Invalid retained NPC assigned outcomes.")
			var profile: Dictionary = state.archetype.health.duplicate(true)
			if profile.mode == "class": profile.level = state.assignment.level
			if not N.equal_input(profile,state.health.profile): return fail("Retained NPC health policy differs.")
		else:
			if state.available or state.activated or payload.actors.has(state.actor): return fail("Closed NPC remains available.")
	for actor in payload.actors:
		if actor_ids.get(actor) != payload.actors[actor]: return fail("Orphan NPC actor registration.")
	for actor in payload.instances:
		if actor_ids.get(actor) != payload.instances[actor]: return fail("Orphan NPC instance.")
	for slot in payload.slots:
		var state: Dictionary = payload.operations.get(payload.slots[slot],{})
		if state.is_empty() or state.phase != "committed" or state.request.slot != slot: return fail("Orphan NPC slot claim.")
	for actor in payload.defeated:
		var fact: Variant = payload.defeated[actor]
		if not fact is Dictionary or fact.size() != 3 or fact.get("actor") != actor or fact.get("session") != Context.SCOPE or not fact.get("event") is Dictionary or not payload.actors.has(actor): return fail("Invalid retained defeat association.")
	return {"ok":true}

func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	var identities := []
	var references := []
	for actor in payload.actors:
		identities.append({"scope":"npc","kind":"actor","id":actor})
		references.append({"participant":"base/character","scope":"character","kind":"actor","id":actor})
	return {"ok":true,"identities":identities,"references":references,"later":[]}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var payload: Dictionary = payloads.get("base/npc",{})
	var characters: Dictionary = payloads.get("base/character",{}).get("records",{})
	if payload.get("schema") != VERSION: return fail("Native NPC payload required for cross-owner validation.")
	for actor in payload.actors:
		var state: Dictionary = payload.operations[payload.actors[actor]]
		var entry: Dictionary = characters.get(actor,{})
		if entry.get("kind") != "enemy": return fail("NPC registration has no CHAR enemy record.")
		var record: Dictionary = entry.get("record",{})
		if record.get("career") != state.request.archetype or record.get("enemy",{}).get("operation") != state.request.operation or not N.equal_input(record.enemy.get("assignment"),state.assignment): return fail("NPC and CHAR assigned generation facts differ.")
		var dead: Dictionary = record.get("lethal",{}).get("dead",{})
		if state.loadout.has("loot"):
			var fact: Dictionary = payloads.get("base/item",{}).get("loot",{}).get(actor+":"+actor+":"+actor+":spawn",{})
			if fact.is_empty() or not N.equal_input(state.get("loot_result"),fact) or fact.profile != state.loadout.loot.profile or fact.source != actor or fact.destination != state.get("inventory"): return fail("NPC lacks its exact once-assigned ITEM source fact.")
		if payload.defeated.has(actor):
			if payload.defeated[actor].event != dead or record.current.health != 0: return fail("NPC defeat differs from CHAR's retained death fact.")
		elif not dead.is_empty(): return fail("CHAR death has no NPC defeat association.")
	for actor in characters:
		if characters[actor].kind == "enemy" and not payload.actors.has(actor): return fail("CHAR enemy has no NPC registration.")
	return {"ok":true}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	var checked := save_validate(packet.payload)
	return {"ok":checked.ok and core.provider.has_method("native_layout_ticket"),"request":packet,"phases":["hydrate","link"]}

func _runtime(value: Variant, ticket: Dictionary, content: int, layout_tickets: Dictionary) -> Variant:
	return Context.bind_geometry(value,ticket.scope,content,layout_tickets)

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return fail("Exact active NPC reconstruction phase required.")
	if packet.phase == "hydrate":
		if not a._operations.is_empty() or not a._actors.is_empty() or not a._instances.is_empty(): return fail("NPC hydration requires a clean owner scope.")
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		var layouts := {}
		for state: Dictionary in packet.payload.operations.values():
			var layout: String = state.request.layout_ticket.layout
			if layouts.has(layout): continue
			var bound: Variant = core.provider.native_layout_ticket(layout)
			if not bound is Dictionary or bound.get("request",{}).get("layout") != layout or bound.request.get("session") != packet.ticket.scope or bound.request.get("content_ticket") != packet.content or not is_instance_valid(a.placement) or not a.placement.assembly.readiness(bound).get("collision_ready",false): return fail("Required actual LOC geometry binding unavailable.")
			layouts[layout] = bound.duplicate(true)
		if not core.reconstruction.participant_current(self,packet): return fail("NPC geometry query retired its request.")
		var operations := {}
		for key in packet.payload.operations:
			var state: Dictionary = _runtime(packet.payload.operations[key],packet.ticket,packet.content,layouts)
			state.owner = weakref(core.provider)
			state.content = packet.content
			operations[key] = state
		var slots := {}
		for slot in packet.payload.slots: slots[packet.ticket.scope+":"+slot] = packet.payload.slots[slot]
		# No spawn, registration signals, random assignment, grants or placement.
		a._operations = operations
		a._actors = packet.payload.actors.duplicate(true)
		a._instances = packet.payload.instances.duplicate(true)
		a._slots = slots
		a._serial = int(packet.payload.serial)
		a._defeated = _runtime(packet.payload.defeated,packet.ticket,packet.content,layouts)
		a._equipment_receipts = _runtime(packet.payload.equipment_receipts,packet.ticket,packet.content,layouts)
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies(packet.payload).identities}
	if packet.phase == "link" and _published == packet.ticket:
		for actor in a._actors:
			if not core.actors.vital_projection(packet.ticket.scope,actor).ok: return fail("Restored NPC lacks its real CHAR record.")
			if a._defeated.has(actor) and not core.actors.death_fact_current(packet.ticket.scope,actor,a._defeated[actor].event): return fail("Restored NPC death association differs.")
		return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported or unhydrated NPC phase.")

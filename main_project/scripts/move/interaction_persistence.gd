extends RefCounted
## Interaction mode and committed ITEM handoffs; input leases and collider
## capabilities are transient and cannot authorize a new request after loading.
const VERSION := "interaction-native-v1"
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var _owner: WeakRef
var _published := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_native_interaction","reason":reason}
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return str(hash([a.mode,a._serial,a._moves,a._context,a._declaration,a._lease,a.pending,a._busy,a._following]))

func _without_capabilities(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			if value.has("category") and value.has("id") and key in ["collider","incarnation","geometry_serial"]: continue
			result[key] = _without_capabilities(value[key])
		return result
	if value is Array:
		var result := []
		for child in value: result.append(_without_capabilities(child))
		return result
	return value

func save_capture(request: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not core._save_capture: return fail("Actual SAVE capture fence required.")
	return capture_records(core.provider,request.get("session",""))

func capture_records(owner: Object, scope: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if owner != core.provider or scope != a._scope or not core.snapshot().ready or core.gates.simulation() or a._busy or a._following or not a._lease.is_empty() or not a.pending.is_empty() or not a._permit.is_empty() or not a._containers.is_empty() or not a.pending_followups().is_empty(): return fail("Settled closed interaction leases and qualified target owners required.")
	if a._provider == null or a._provider.get_ref() != core.world: return fail("Actual local WORLD access owner required.")
	var payload := {"schema":VERSION,"mode":a.mode,"serial":a._serial,"moves":Context.geometry_records(_without_capabilities(a._moves),scope,core.items.definitions.content_ticket()),"context":Context.rebind(a._context,scope,Context.SCOPE,core.items.definitions.content_ticket(),0),"declaration":a._declaration.duplicate(true)}
	payload = Plain.normalize(payload)
	var checked := save_validate(payload)
	return {"ok":true,"payload":payload,"labels":{}} if checked.ok else checked

func save_validate(payload: Dictionary) -> Dictionary:
	if not Plain.plain(payload) or payload.size() != 6 or payload.get("schema") != VERSION or payload.get("mode") not in ["steal","grab","info","talk"] or not N.integer(payload.get("serial"),0,9007199254740991) or not payload.get("moves") is Dictionary or not payload.get("context") is Dictionary or not payload.get("declaration") is Dictionary: return fail("Complete versioned native interaction record required.")
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if payload.declaration != core.world.interaction_service().world_interaction: return fail("Required interaction route/spell/property provider differs.")
	for move in payload.moves.values():
		if not move is Dictionary or move.size() != 5 or not move.get("request") is Dictionary or not move.get("result") is Dictionary or not move.get("intent") is Dictionary or not move.get("fact") is Dictionary or not move.get("acks") is Dictionary: return fail("Complete committed handoff required.")
		if move.result.get("committed") != true or move.request.get("session") != Context.SCOPE or move.fact.get("session") != Context.SCOPE or move.fact.get("operation") != move.request.get("request") or move.fact.get("item") != move.request.get("id"): return fail("Committed interaction identity differs.")
		var intent: Dictionary = move.intent
		if not intent.get("target") is Dictionary or not intent.get("facts") is Dictionary or intent.target.get("category") != "corpse" or intent.facts.get("quest") != "none" or intent.facts.get("property") != "ordinary" or intent.facts.get("inspection") != "none" or intent.facts.get("required") != [] or not move.acks.is_empty(): return fail("Required LAW/QUEST followups need their qualified native owners.")
		for key in ["collider","incarnation","geometry_serial"]:
			if intent.target.has(key): return fail("Runtime interaction capabilities cannot cross transport.")
	return {"ok":true}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/interaction",{})
	var item: Dictionary = payloads.get("base/item",{})
	var corpses: Dictionary = payloads.get("base/corpse",{}).get("deaths",{})
	var chars: Dictionary = payloads.get("base/character",{})
	if p.get("schema") != VERSION or p.context.get("actor") != chars.get("player"): return fail("Actual CHAR interaction binding required.")
	var inventory := {}
	for candidate: Dictionary in item.get("containers",[]):
		if candidate.id == p.context.get("inventory"): inventory = candidate
	if inventory.is_empty() or inventory.context != p.context.get("context"): return fail("Actual ITEM player inventory binding required.")
	for move: Dictionary in p.moves.values():
		var corpse: Dictionary = corpses.get(move.intent.target.get("actor"),{})
		if corpse.get("corpse") != move.intent.target.get("id") or move.fact.get("source",{}).get("owner") != corpse.get("corpse"): return fail("Committed handoff corpse identity differs.")
		var request: Dictionary = move.request.duplicate(true); request.session = ""
		var key: String = corpse.corpse+":"+request.context+":"+request.request
		if not N.equal_input(item.get("collections",{}).get(key,{}).get("input"),request): return fail("Committed handoff lacks its exact retained ITEM request.")
	return {"ok":true}

func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	var ids := []
	var refs := [{"participant":"base/character","scope":"character","kind":"actor","id":payload.context.actor}]
	for key in payload.moves:
		ids.append({"scope":"interaction","kind":"commit","id":key})
		refs.append({"participant":"base/corpse","scope":"corpse","kind":"remains","id":payload.moves[key].intent.target.id})
	return {"ok":true,"identities":ids,"references":refs,"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["hydrate","link"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return fail("Exact active interaction reconstruction phase required.")
	if packet.phase == "hydrate":
		if not a._moves.is_empty() or not a._lease.is_empty(): return fail("Interaction hydration requires clean scope.")
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		var bound: Dictionary = a.bind_services(packet.ticket.scope,[core.world.interaction_service()])
		if not bound.ok: return bound
		var layouts := {}
		var world: Dictionary = core.world.projection(packet.ticket.scope)
		layouts[world.state.layout] = core.world.native_layout_ticket(world.state.layout)
		a.mode = packet.payload.mode
		a._serial = int(packet.payload.serial)
		a._moves = Context.bind_geometry(packet.payload.moves,packet.ticket.scope,packet.content,layouts)
		a.bind_player(core.provider,Context.rebind(packet.payload.context,Context.SCOPE,packet.ticket.scope,0,packet.content))
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies(packet.payload).identities}
	if packet.phase == "link" and _published == packet.ticket:
		var inventory: Dictionary = core.items.persistence.native_container_status(self,packet,a._context.inventory)
		return {"ok":true,"request":packet,"linked":inventory.ok and inventory.context == a._context.context and core.actors.vital_projection(packet.ticket.scope,a._context.actor).ok}
	return fail("Unsupported or unhydrated interaction phase.")

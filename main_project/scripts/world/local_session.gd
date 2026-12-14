extends RefCounted
## WORLD's bounded local-visit owner. This profile has static authored weather,
## settled access/ownership and no quest claims, live mechanisms or map records.
## Those extensions must supply their real owners before becoming supported.
const VERSION := "world-local-native-v1"
const FRESH_DUNGEON := "world-dungeon-visit-v1"
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _core: WeakRef
var _scope := ""
var _state := {}
var _ticket := {}
var _published := {}
var _geometry_work := {}
var piles: RefCounted
var population: RefCounted
var treasure: RefCounted

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	population = preload("res://scripts/world/dungeon_population.gd").new(self)
	piles = preload("res://scripts/world/ground_piles.gd").new(self)
	treasure = preload("res://scripts/world/dungeon_treasure.gd").new(self)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_local_world","reason":reason}
func _assembly() -> Node:
	var core: RefCounted = _core.get_ref()
	return core.placement.assembly if is_instance_valid(core.placement) else null

func initialize_local(owner: Object, scope: String, state: Dictionary, geometry_ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.provider or scope != core.snapshot().session or not _state.is_empty() or not core.snapshot().ready or not is_instance_valid(_assembly()): return fail("Current fresh local WORLD initialization required.")
	var checked := save_validate(state)
	if not checked.ok: return checked
	var ready: Dictionary = _assembly().readiness(geometry_ticket)
	if not ready.get("collision_ready",false) or geometry_ticket.request.layout != state.layout: return fail("Actual matching LOC geometry required.")
	_scope = scope
	_state = state.duplicate(true)
	_ticket = geometry_ticket.duplicate(true)
	return {"ok":true}

## Fresh entry is operation-scoped and remains gated until actual owner readiness.
func initialize_fresh(owner: Object, ticket: Dictionary, state: Dictionary, geometry_ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.fresh_entry_current(owner,ticket) or not _state.is_empty() or not is_instance_valid(_assembly()): return fail("Exact gated fresh-entry boundary required.")
	var checked := validate_fresh(state)
	if not checked.ok: return checked
	var ready: Dictionary = _assembly().readiness(geometry_ticket)
	if not ready.get("collision_ready",false) or geometry_ticket.request.layout != state.layout or not core.layout_operation_owns(geometry_ticket.request.core_ticket): return fail("Matching operation-owned LOC geometry required.")
	_scope = ticket.scope
	_state = state.duplicate(true)
	_ticket = geometry_ticket.duplicate(true)
	return {"ok":true}

func entry_access(candidate: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var request: Dictionary = candidate.get("ticket",{}).get("request",{})
	var allowed: bool = not _state.is_empty() and _scope == core.snapshot().session and core.layout_operation_owns(request.get("core_ticket",{})) and request.get("layout") == _state.layout and not geometry(_scope).is_empty() and _state.access.permitted
	return {"ok":allowed,"handoff_id":candidate.get("handoff_id","")}

func projection(scope: String) -> Dictionary:
	return {"ok":true,"state":_state.duplicate(true),"geometry":geometry(scope)} if scope == _scope and not _state.is_empty() else fail("Local WORLD context unavailable.")

func status_context(scope: String) -> Dictionary:
	if scope != _scope or _state.is_empty() or scope != _core.get_ref().snapshot().session: return fail("Current WORLD identity unavailable.")
	return {"ok":true,"session":scope,"location":_state.location,"layout":_state.layout}

## Actual committed dungeon visit, without contents, timestamps or entry replay.
func automap_context(scope: String) -> Dictionary:
	if scope != _scope or _state.get("area",{}).get("kind") != "dungeon" or geometry(scope).is_empty(): return fail("Current committed dungeon visit unavailable.")
	return {"ok":true,"context":{"site":_state.location,"layout":_state.layout,"visit":_state.visit.id}}

## Presentation identity only. The caller also requires CORE playable readiness.
func music_site(scope: String) -> String:
	if scope != _scope or _state.get("area",{}).get("kind") != "dungeon": return ""
	return _state.location if not geometry(scope).is_empty() else ""

func encounter_context(scope: String) -> Dictionary:
	if scope != _scope or _state.get("scenario",{}).get("capability") not in ["m2-melee-native-v1","dungeon-doors-native-v1"] or not _state.claims.is_empty() or not _state.ownership.claims.is_empty() or not _state.access.barriers.is_empty() or not _state.access.permitted or geometry(scope).is_empty(): return fail("Explicit unclaimed encounter context unavailable.")
	return {"ok":true,"layout":_state.layout,"visit":_state.visit.id,"location":_state.location,"revision":_state.access.revision}

func nonmagical_context(scope: String) -> Dictionary:
	if scope != _scope or _state.get("scenario",{}).get("capability") != "dungeon-doors-native-v1" or not _state.claims.is_empty() or not _state.ownership.claims.is_empty() or not _state.access.barriers.is_empty() or not _state.access.permitted or geometry(scope).is_empty(): return fail("Required unclaimed nonmagical WORLD context unavailable.")
	return {"ok":true,"layout":_state.layout,"visit":_state.visit.id,"location":_state.location,"revision":_state.access.revision}

## Shared absence proof for physical owners. It does not admit NPC hostility,
## LAW/MAGIC effects or mechanisms to an unrelated scenario.
func unclaimed_physical_context(scope: String) -> Dictionary:
	return nonmagical_context(scope) if _state.get("scenario",{}).get("capability") == "dungeon-doors-native-v1" else encounter_context(scope)

func native_layout_ticket(layout: String) -> Dictionary:
	return _ticket.duplicate(true) if not _state.is_empty() and _state.layout == layout else {}

## Identity-only comparison for a current synchronous owner request. Geometry
## readiness is still proved by the caller's LOC query, not this point read.
func layout_ticket_matches(layout: String, ticket: Dictionary) -> bool:
	return not _state.is_empty() and _state.layout == layout and _ticket == ticket

## Current location membership only; no access lease, contents disclosure or mint.
func utility_loot(scope: String, ticket: Dictionary) -> Dictionary:
	if scope != _scope or ticket != _ticket or geometry(scope).is_empty(): return fail("Current loaded utility location required.")
	var c: RefCounted = _core.get_ref()
	var result := []
	for records: Dictionary in [treasure.records,piles.records]:
		var ids: Array = records.keys(); ids.sort()
		for id: String in ids:
			var r: Dictionary = records[id]
			if r.layout != _state.layout or r.get("status","assigned") != "assigned": continue
			var summary: Dictionary = c.items.collections.contents_summary(scope,r.container)
			if not summary.ok: return summary
			if int(summary.count) == 0: continue
			var p: Array = r.placement
			result.append({"id":id,"kind":"loot","position":Vector3(p[0],p[1],p[2]),"treasure":true})
	var remains: Dictionary = c.corpses.utility_subjects(scope,ticket)
	if not remains.ok: return remains
	result.append_array(remains.subjects)
	return {"ok":true,"subjects":result}

func interaction_service() -> Dictionary:
	return {"role":"local-world-access","owner":"WORLD","lifetime":"session","required":true,"ready":true,"provider":self,"world_interaction":{"contract":"world-interaction-v1","spell":"none","controlled":false,"routes":[]}}

func interaction_revision() -> int:
	return int(_state.get("access",{}).get("revision",-1))

func interaction_access(request: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var target: Dictionary = request.get("target",{})
	var corpse: Dictionary = core.corpses.target_status(_scope,target.get("actor",""))
	var valid_corpse: bool = target.get("category") == "corpse" and corpse.get("ready",false) and corpse.get("corpse") == target.get("id")
	var mechanisms: Node = _assembly().mechanism_owner() if is_instance_valid(_assembly()) else null
	var valid_mechanism: bool = target.get("category") in ["door","mechanism"] and mechanisms != null and mechanisms.target_current(target)
	var valid_pile: bool = pile_target_current(target)
	if _scope.is_empty() or request.get("session") != _scope or request.get("actor") != core.player_actor or not (valid_corpse or valid_mechanism or valid_pile): return fail("Actual local scoped target access context required.")
	if not _state.claims.is_empty() or not _state.ownership.claims.is_empty() or not _state.access.barriers.is_empty(): return fail("Required property/quest owner unavailable.")
	return {"ok":true,"session":_scope,"actor":core.player_actor,"target":target.id,"revision":interaction_revision(),"quest":"none","property":"ordinary","allowed":_state.access.permitted,"required":[],"inspection":"none"}

func geometry(scope: String) -> Dictionary:
	if scope != _scope or _ticket.is_empty() or not is_instance_valid(_assembly()): return {}
	var ready: Dictionary = _assembly().geometry_context(_ticket)
	if not ready.get("collision_ready",false): return {}
	return {"layout":_state.layout,"visit":_state.visit.id,"geometry_version":ready.geometry_version,"context_version":ready.context_version}

func collection_now() -> int: return int(_core.get_ref().calendar.query().get("timestamp",-1))
func collection_revision() -> int: return interaction_revision()
func collection_admit(request: Dictionary) -> Dictionary:
	var id: String = request.get("collection",{}).get("context","")
	var source: bool = treasure.records.has(id) or treasure._work.get("record",{}).get("id") == id
	return {"ok":true} if request.get("session") == _scope and (source or piles.context_current(piles.context(id))) and unclaimed_physical_context(_scope).ok else fail("Current ordinary pile custody required.")
func pile_target_current(target: Dictionary) -> bool: return piles.target_current(target) or treasure.target_current(target)
func loot_complete(event: Dictionary) -> Dictionary: return treasure.loot_complete(event)
func money_revision() -> int: return interaction_revision()
func money_intake(request: Dictionary) -> Dictionary:
	return {"ok":true,"authorized":true} if not treasure._work.is_empty() and _core.get_ref().fresh_entry_current(_core.get_ref().provider,treasure._entry) and _core.get_ref().items.loot.coin_request_current(self,request) else fail("Only selected unfinished dungeon gold may be issued.")
func collection_intake(_request: Dictionary) -> Dictionary: return fail("Pile contents require a checked transfer.")
func collection_state(_request: Dictionary) -> Dictionary: return fail("Special pile state requires its real owner.")
func save_revision(scope: String) -> String: return Hash.digest([_state,piles.snapshot(),treasure.snapshot(),population.state]) if scope == _scope else ""
func save_capture(request: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core._save_capture: return fail("Actual SAVE capture fence required.")
	return capture_records(core.provider,request.get("session",""))

func capture_records(owner: Object, scope: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.provider or scope != _scope or not core.snapshot().ready or core.gates.simulation() or geometry(scope).is_empty(): return fail("Settled gated local WORLD context required.")
	var payload := _state.duplicate(true)
	if not piles._work.is_empty(): return fail("Finish the ground drop before saving.")
	if not treasure._work.is_empty() or not treasure._entry.is_empty(): return fail("Finish dungeon source publication before saving.")
	if not population._entry.is_empty() or not population._work.is_empty(): return fail("Finish dungeon population before saving.")
	if not population.state.is_empty(): payload["population"] = population.state.duplicate(true)
	payload["piles"] = piles.snapshot()
	if not treasure.records.is_empty(): payload["treasure"] = treasure.snapshot()
	if payload.schema == FRESH_DUNGEON: payload.schema = VERSION
	payload = Plain.normalize(payload)
	var checked := save_validate(payload)
	return {"ok":true,"payload":payload,"labels":{"known_location":payload.knowledge.label}} if checked.ok else checked

func save_validate(payload: Dictionary) -> Dictionary:
	return _validate_context(payload,false)

func validate_fresh(payload: Dictionary) -> Dictionary:
	return _validate_context(payload,true)

func _validate_context(payload: Dictionary, fresh_dungeon: bool) -> Dictionary:
	var dungeon: bool = payload.get("area") == {"kind":"dungeon"}
	if not Plain.plain(payload) or payload.size() != (13 if dungeon else 12)+int(payload.has("piles"))+int(payload.has("treasure"))+int(payload.has("population")) or payload.get("schema") != (FRESH_DUNGEON if fresh_dungeon else VERSION) or (fresh_dungeon and not dungeon): return fail("Complete bounded local WORLD profile required.")
	if payload.has("piles"):
		var checked: Dictionary = piles.validate(payload.piles,payload)
		if not checked.ok: return checked
	if dungeon:
		var scenarios := preload("res://scripts/data/m2_scenarios.gd")
		var core: RefCounted = _core.get_ref()
		var key: Variant = payload.get("scenario",{}).get("key")
		if key not in [scenarios.KEY,scenarios.MELEE_KEY,scenarios.ENTRY_KEY]: return fail("Unsupported saved scenario capability.")
		var selected: Dictionary = core.actors.definitions.query(scenarios.DOMAIN,"catalog",key)
		if not selected.ok or payload.get("scenario") != scenarios.native_identity(selected.record,payload.scenario.get("outfit","")) or payload.get("layout") != selected.record.value.layout or payload.get("location") != selected.record.value.location: return fail("Required saved walking scenario identity/capability, outfit or content changed.")
	for field in ["layout","location","definition"]:
		if not payload.get(field) is String or payload[field].is_empty(): return fail("Stable local WORLD identity required: "+field)
	for field in ["area","visit","weather","access","ownership","knowledge"]:
		if not payload.get(field) is Dictionary: return fail("Missing saved early context: "+field)
	if payload.get("variants") != [] or payload.get("claims") != []: return fail("Variants and quest claims need their qualified native providers.")
	if not dungeon and payload.area != {"kind":"exterior"}: return fail("Unsupported local WORLD area for this entry/native profile.")
	var visit: Dictionary = payload.visit
	if visit.size() != 4 or not visit.get("id") is String or visit.id.is_empty() or not N.integer(visit.get("entered_ms"),0,9007199254740991) or typeof(visit.get("reset_due_after_departure")) != TYPE_BOOL or not N.integer(visit.get("reset_eligible_ms"),0,9007199254740991): return fail("Original visit and reset eligibility required.")
	var weather: Dictionary = payload.weather
	if weather.size() != 4 or weather.get("schema") != "local-static-weather-v1" or not weather.get("id") is String or weather.id.is_empty() or not weather.get("provenance") is Dictionary or weather.provenance.is_empty() or not N.integer(weather.get("revision"),1,9007199254740991): return fail("Explicit saved static authored weather context required.")
	var access: Dictionary = payload.access
	if access.size() != 3 or not N.integer(access.get("revision"),1,9007199254740991) or typeof(access.get("permitted")) != TYPE_BOOL or access.get("barriers") != []: return fail("Explicit settled access; live barriers need their real provider.")
	var ownership: Dictionary = payload.ownership
	if ownership.size() != 2 or not N.integer(ownership.get("revision"),1,9007199254740991) or ownership.get("claims") != []: return fail("Ownership claims need their real native provider.")
	var knowledge: Dictionary = payload.knowledge
	if knowledge.size() != 3 or typeof(knowledge.get("discovered")) != TYPE_BOOL or not knowledge.get("label") is String or knowledge.label.length() > 1024 or knowledge.get("map_records") != [] or (not knowledge.discovered and not knowledge.label.is_empty()): return fail("Explicit discovery state; map records need their owner.")
	var assembly := _assembly()
	if not is_instance_valid(assembly) or assembly.layouts == null or assembly.registry == null: return fail("Actual LOC/DATA input owners required.")
	var input: Dictionary = assembly.layouts.location_inputs(assembly.registry,payload.layout)
	if not input.ok or input.data.location != payload.location or Hash.digest(input.data) != payload.definition: return fail("Saved layout/location or resolved input definition changed.")
	if not fresh_dungeon:
		var population_check: Dictionary = population.validate(payload.get("population",{}),payload)
		if not population_check.ok: return population_check
		var source_check: Dictionary = treasure.validate(payload.get("treasure",{}),payload)
		if not source_check.ok: return source_check
	return {"ok":true}

func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[{"scope":"world","kind":"visit","id":payload.visit.id}],"references":[],"later":[]}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var world: Dictionary = payloads.get("base/world",{})
	var linked: Dictionary = piles.validate_links(world,payloads.get("base/item",{}))
	if not linked.ok: return linked
	linked = treasure.validate_links(world,payloads.get("base/item",{}))
	if not linked.ok: return linked
	linked = population.validate_links(world,payloads.get("base/npc",{}))
	if not linked.ok: return linked
	if not world.has("scenario"): return {"ok":true}
	var rules: Dictionary = payloads.get("base/rules",{}).get("owners",{})
	if world.scenario.get("capability") == "dungeon-doors-native-v1":
		if rules.get("physical",{}).get("disabled",false) or rules.get("player",{}).get("disabled",false) or payloads.get("base/mechanisms",{}).get("records",{}).is_empty(): return fail("Nonmagical player-combat capability requires LOC state and enabled player combat.")
		for record: Dictionary in payloads.get("base/item",{}).get("possessions",[]):
			if not preload("res://scripts/item/construction_owner.gd").ordinary_encounter_record(record) and (not payloads.has("base/item-utility") or not _core.get_ref().items.utility.qualified_record(record)): return fail("Unsupported dungeon possession requires its real native owner.")
		var selected: Dictionary = _core.get_ref().actors.definitions.query("session.scenarios","catalog",world.scenario.key)
		if not selected.ok: return fail("Required saved door scenario unavailable.")
		var expected: Array = selected.record.value.requirements.opponents
		var operations: Dictionary = payloads.get("base/npc",{}).get("records",{})
		if not world.has("population"):
			var associations := {}
			for operation: Dictionary in operations.values():
				if associations.has(operation.request.slot): return fail("Duplicate saved authored source.")
				associations[operation.request.slot] = operation.request.archetype
			for absence: Dictionary in payloads.get("base/npc",{}).get("banished",{}).values():
				if associations.has(absence.request.slot): return fail("Banished and living actors cannot claim the same source.")
				associations[absence.request.slot] = absence.request.archetype
			var wanted := {}
			for opponent: Dictionary in expected: wanted[opponent.slot] = opponent.archetype
			if associations != wanted: return fail("Saved authored source associations differ from the scenario.")
		var combat: Dictionary = selected.record.value.requirements.combat
		if rules.physical.configuration.player_model != combat.player_model or rules.physical.configuration.origin.identity.record != combat.policy or rules.player.configuration.profile_id != combat.profile: return fail("Saved physical/player configuration differs from the required scenario definitions.")
		return {"ok":true}
	if world.scenario.get("capability") == "m2-melee-native-v1":
		var scenarios := preload("res://scripts/data/m2_scenarios.gd")
		var selected: Dictionary = _core.get_ref().actors.definitions.query(scenarios.DOMAIN,"catalog",scenarios.MELEE_KEY)
		if not selected.ok or rules.get("physical",{}).get("disabled",false) or rules.get("player",{}).get("disabled",false): return fail("Encounter requires enabled physical and player owners.")
		var npc: Dictionary = payloads.get("base/npc",{})
		if npc.get("records",{}).size() != 1: return fail("Encounter requires its original single NPC construction.")
		var operation: Dictionary = npc.records.values()[0]
		var opponent: Dictionary = selected.record.value.requirements.opponents[0]
		if operation.request.slot != opponent.slot or operation.request.archetype != opponent.archetype: return fail("Encounter slot/archetype differs.")
		for record: Dictionary in payloads.get("base/item",{}).get("possessions",[]):
			if not preload("res://scripts/item/construction_owner.gd").ordinary_encounter_record(record) and (not payloads.has("base/item-utility") or not _core.get_ref().items.utility.qualified_record(record)): return fail("Unsupported encounter possession requires its real native owner.")
		return {"ok":true}
	if rules.get("physical") != {"schema":"physical-native-v2","disabled":true} or rules.get("player") != {"schema":"player-attacks-native-v2","disabled":true}: return fail("Walking-only capability requires current disabled combat owners.")
	if not payloads.get("base/npc",{}).get("records",{}).is_empty() or not payloads.get("base/item",{}).get("possessions",[]).is_empty(): return fail("Walking-only capability has no opponents or grants.")
	return {"ok":true}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["early","geometry","hydrate","link"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return fail("Exact active WORLD phase required.")
	match packet.phase:
		"early":
			if not _state.is_empty(): return fail("WORLD early restoration requires a clean owner scope.")
			var checked := save_validate(packet.payload)
			if not checked.ok: return checked
			_scope = packet.ticket.scope
			_state = packet.payload.duplicate(true)
			var ground: Dictionary = _state.get("piles",{"serial":0,"records":{}})
			piles.serial = int(ground.serial); piles.records = ground.records.duplicate(true)
			_state.erase("piles")
			treasure.records = _state.get("treasure",{}).duplicate(true)
			_state.erase("treasure")
			population.state = _state.get("population",{}).duplicate(true)
			_state.erase("population")
			return {"ok":true,"request":packet}
		"geometry":
			var expected: Dictionary = packet.payload.duplicate(true); expected.erase("piles"); expected.erase("treasure"); expected.erase("population")
			if _scope != packet.ticket.scope or _state != expected or not _geometry_work.is_empty(): return fail("Saved early context must precede the one geometry build.")
			_geometry_work = packet.duplicate(true)
			call_deferred("_build_geometry",packet.duplicate(true))
			return {"pending":true,"request":packet}
		"hydrate":
			if geometry(packet.ticket.scope).is_empty(): return fail("Required actual collision unavailable.")
			_published = packet.ticket.duplicate(true)
			return {"ok":true,"request":packet,"identities":save_restore_dependencies(packet.payload).identities}
		"link":
			for r: Dictionary in treasure.records.values():
				if r.status == "absent": continue
				var source: Dictionary = _assembly().treasure_source(_ticket,r.id)
				if not source.ok: return source
				var supported: Dictionary = core.placement.prepare_dungeon_treasure(self,packet.ticket.scope,_ticket,source.source)
				if not supported.ok: return supported
				supported.support.erase("ticket")
				if supported.support != r.support or Vector3(r.placement[0],r.placement[1],r.placement[2]).distance_to(Vector3(supported.position[0],supported.position[1],supported.position[2])) > 0.002: return fail("Restored source support differs.")
			for r: Dictionary in piles.records.values():
				var placement: Dictionary = core.placement.validate_ground_pile(self,packet.ticket.scope,_ticket,r)
				if not placement.ok: return placement
			return {"ok":true,"request":packet,"linked":_published == packet.ticket and not geometry(packet.ticket.scope).is_empty()}
	return fail("Unsupported WORLD phase.")

func _build_geometry(packet: Dictionary) -> void:
	var core: RefCounted = _core.get_ref()
	if not core.reconstruction.participant_current(self,packet) or _geometry_work != packet: return
	var assembly := _assembly()
	var request := {"id":"native-"+packet.ticket.id,"requester":"WORLD-native-local","session":packet.ticket.scope,"core_ticket":packet.ticket.duplicate(true),"content_ticket":packet.content,"preparation":"native-local","layout":_state.layout,"area":_state.area.duplicate(true)}
	# LOC chooses RDB by the absence of area. A dungeon kind is not an RMB area.
	if _state.area.kind == "dungeon": request.erase("area")
	var result: Dictionary = assembly.begin(request)
	var build_ticket: Dictionary = result.get("ticket",{})
	while result.get("kind") == "staging":
		if not core.reconstruction.participant_current(self,packet): return
		result = assembly.step(build_ticket)
		if result.get("kind") == "staging": await assembly.get_tree().process_frame
	if result.get("kind") == "staged": result = await assembly.finish(build_ticket)
	if result.get("ok",false): result = assembly.activate(result.ticket)
	if result.get("collision_ready",false):
		_ticket = result.ticket.duplicate(true)
		# Wait for actual physics-server registration before querying its space.
		await assembly.get_tree().physics_frame
	if not core.reconstruction.participant_current(self,packet) or _geometry_work != packet: return
	_geometry_work.clear()
	var ready := geometry(packet.ticket.scope)
	var response := {"ok":not ready.is_empty(),"request":packet,"geometry":ready,"collision_ready":not ready.is_empty()}
	if ready.is_empty(): response.merge({"kind":"geometry_failed","reason":result.get("reason","Required LOC geometry failed.")})
	core.reconstruction.complete(self,packet,response)

func retire_scope(scope: String) -> void:
	if scope != _scope: return
	_scope = ""; _state.clear(); _ticket.clear(); _published.clear(); _geometry_work.clear()
	piles.retire()
	population.retire()
	treasure.retire()

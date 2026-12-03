## HISTORICAL DEFAULT COURSE / reusable setup: old history/schema assertions here
## are not current acceptance gates. Do not recreate receipts, air.outcomes,
## activity_count or old native formats to make them pass. Current lifetime
## courses: ordinary_activity_cases, combat_transient_cases, impact_transient_cases
## and m2_consequence_cases. Rebuild old course assertions only when assigned.

extends "res://tests/physical_settlement_cases.gd".Participant
## Explicit gated qualification entry. Gameplay/MAGIC stimulus is inherited from
## the labelled course; every native payload/phase is owned by the actual owner.
func lifecycle() -> RefCounted: return items._core.get_ref()
var baseline_facts := {}
var omit_restore_context := false
var fail_native_cleanup := false
func cleanup(ticket: Dictionary, old_scope: String) -> Dictionary:
	if fail_native_cleanup and not old_scope.is_empty() and lifecycle()._operation.has("native_original") and old_scope != lifecycle()._operation.native_original.scope:
		return {"ok":false,"reason":"Injected native replacement cleanup failure"}
	return super.cleanup(ticket,old_scope)
func collection_now() -> int:
	var clock: Dictionary = lifecycle().calendar.query()
	return int(clock.timestamp) if clock.get("ok",false) else -1
func native_layout_ticket(layout: String) -> Dictionary: return lifecycle().world.native_layout_ticket(layout)
func save_target_context() -> Dictionary: return {"identity":{"character":"1"}}
func save_capture_profile(_scope: String) -> Dictionary:
	var core: RefCounted = lifecycle()
	var owners := {"base/character":[core.actors.persistence,"char-native-v1"],"base/npc":[core.enemies.persistence,"npc-native-v1"],"base/corpse":[core.corpses.persistence,"corpse-native-v1"],"base/interaction":[core.interactions.persistence,"interaction-native-v1"],"base/world":[core.world,"world-local-native-v1"],"base/movement":[core.placement.persistence,"movement-native-v1"],"base/rules":[core.physical.persistence,"combat-native-v1"]}
	var profile := {}
	for id in owners: profile[id] = {"owner":owners[id][0],"schema":owners[id][1],"required":true,"recovery":"","metadata":id in ["base/character","base/world"]}
	return profile
func save_restore_profile(_ticket: Dictionary) -> Dictionary:
	var profile := save_capture_profile("")
	for id in profile:
		profile[id].erase("metadata")
		profile[id].consequence = ""
	return profile
func save_capture_boundary(scope: String) -> Dictionary:
	var core: RefCounted = lifecycle()
	return {"ok":core.snapshot().ready and scope == core.snapshot().session and not core.world.projection(scope).get("state",{}).is_empty(),"phase":"settled-owner-boundary-v1"}
func initialize_baseline(ticket: Dictionary) -> Dictionary:
	var core: RefCounted = lifecycle()
	if core._operation.has("native_original"):
		var world: Dictionary = core.world.projection(ticket.scope)
		var clock: Dictionary = core.calendar.query()
		baseline_facts = {"world":world.get("state",{}),"clock":clock,"physical_elapsed":core.physical._elapsed_ns}
		return {"ok":world.get("ok",false) and clock.get("ok",false),"services":[{"role":"native-DATA","owner":"DATA","lifetime":"session","required":true,"ready":items.definitions.content_ticket() >= 0,"provider":items.definitions},{"role":"native-TIME","owner":"TIME","lifetime":"session","required":true,"ready":clock.get("ok",false),"provider":core.calendar},{"role":"native-WORLD-context","owner":"WORLD","lifetime":"session","required":true,"ready":world.get("ok",false),"provider":core.world}]}
	return super.initialize_baseline(ticket)
func save_restore_services(ticket: Dictionary) -> Dictionary:
	var core: RefCounted = lifecycle()
	var retained: Dictionary = core.saves.restore.reconstruction_input(self,ticket)
	if not retained.ok: return retained
	var item: Dictionary = retained.payloads["base/item"]
	var groups := {"entry":[],"npc":[]}
	for key in item.contexts: groups[item.native.requesters[key]].append(item.contexts[key].duplicate(true))
	var services := [items.service_binding()]
	for role in groups:
		if groups[role].is_empty(): continue
		if omit_restore_context and role == "entry": continue
		services.append({"role":"native-item-"+role,"owner":"LOC" if role == "entry" else "NPC","lifetime":"session","required":true,"ready":true,"provider":self if role == "entry" else core.enemies,"item_contexts":groups[role]})
	return {"ok":true,"services":services}
func item_restore_links(packet: Dictionary) -> Dictionary: return items.persistence.native_restore_links(self,packet)

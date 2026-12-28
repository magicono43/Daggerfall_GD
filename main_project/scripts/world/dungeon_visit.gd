extends RefCounted
## WORLD composes the one outstanding visit change. An inactive visit retains
## dispositions only. No scene, simulation, grants, operations or replay log.
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Data = preload("res://scripts/data/enemy_archetypes.gd")
const VERSION := "dungeon-disposition-v1"
var _core: WeakRef
var _pending := {}
var dormant := {}
var _reserved := {} # Unfinished selection only. No actor IDs or generators.
var faults := {} # Isolated failure-only DEV seam. No grant or RNG override.

func _init(core: RefCounted) -> void: _core = weakref(core)
func core() -> RefCounted: return _core.get_ref()
func ticket() -> Dictionary: return _pending.get("ticket",{}).duplicate()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"visit_unavailable","reason":reason}

## The exterior presence anchors ground drops and building visits until
## the first real dungeon entry. No departed dungeon or pending reset exists.
static func unvisited(state: Dictionary) -> bool:
	return state.get("scenario") is Dictionary and state.get("traversal") is Dictionary and state.scenario.get("start") == preload("res://scripts/data/m2_scenarios.gd").EXTERIOR_START and state.get("traversal",{}).get("serial") == 0

func settled_outside(w: RefCounted) -> bool:
	if unvisited(w._state):
		return not w._state.visit.reset_due_after_departure and dormant.is_empty() and w.population.state.is_empty() and w.treasure.records.is_empty()
	return dormant.get("visit") == w._state.visit.id and w._state.visit.reset_due_after_departure

func preflight(operation: Dictionary, target_kind: String) -> Dictionary:
	var c := core()
	var w: RefCounted = c.world
	if not c.crossing_current(operation) or not _pending.is_empty() or not c.gates.blocked("save") or c.gates.simulation(): return fail("An exclusive covered crossing is required.")
	if not w._state.claims.is_empty() or not w._state.ownership.claims.is_empty(): return fail("Outstanding quest or ownership claims require their original owner.")
	if not c.items.visit_custody.settled() or not w.piles._work.is_empty() or not w.population._entry.is_empty() or not w.treasure._entry.is_empty(): return fail("Finish inventory and visit work before leaving.")
	if target_kind not in ["dungeon","exterior"] or w._state.area.kind == target_kind: return fail("This passage requires the opposite area.")
	var work := {"ticket":operation.duplicate(),"kind":target_kind,"visit":w._state.visit.id,"mechanism_id":0,"appearance":null}
	if target_kind == "exterior":
		if not dormant.is_empty() or w.population.state.is_empty() or w._state.visit.reset_due_after_departure: return fail("A current authored dungeon visit is required.")
		var loc: Node = c.placement.assembly.mechanism_owner()
		if loc == null or not loc.save_status().ok or not loc.time_skip_status().ok: return fail("Wait for the moving mechanism before leaving.")
		if not c.sensing.native_capture().ok or not c.movement.native_capture().ok or not c.combat.departure_ready(operation.scope) or not c.enemy_spells.native_capture().ok: return fail("Finish the current encounter before leaving.")
		# Do not unload the recipient while an effect, contact or retaliation
		# still needs delivery. Settled active effects stay with the player.
		if not c.physical.native_capture().ok or not c.sensing._outcomes.is_empty() or not c.timed_effects.capture_ready() or not c.conditions.capture_ready(): return fail("Finish encounter delivery before leaving.")
		var roster: Dictionary = c.enemies.visit_actors(self,operation.scope)
		if not roster.ok: return roster
		work.mechanism_id = loc.get_instance_id()
		work.mechanisms = loc.snapshot()
		work.disposition = {"schema":VERSION,"visit":work.visit,"actors":roster.actors}
		var protected: Dictionary = c.items.visit_custody.plan(self,work.disposition,true)
		if not protected.ok: return protected
	else:
		if not settled_outside(w) or not c.enemies._residents.is_empty() or not c.enemies._operations.is_empty(): return fail("Return requires the original pending dungeon visit.")
	_pending = work
	return {"ok":true}

func preparing_return(operation: Dictionary, layout: Dictionary) -> bool:
	return _pending.get("kind") == "dungeon" and _pending.ticket == operation and _pending.get("layout") == layout and core().world.crossing.owns_layout(layout)

# Only the gated return can consume this generation context. Release with
# _pending on cancellation or delivery. The settled population owns its copy.
func prepared_level(operation: Dictionary) -> int:
	if _pending.get("kind") != "dungeon" or _pending.ticket != operation: return 0
	return _pending.get("player",{}).get("level",0)

func prepare(operation: Dictionary, target_kind: String, layout: Dictionary) -> Dictionary:
	var c := core()
	if not c.crossing_current(operation) or ticket() != operation or _pending.kind != target_kind or layout.get("request",{}).get("core_ticket") != operation: return fail("The visit request changed.")
	_pending.layout = layout.duplicate(true)
	if target_kind == "dungeon":
		var scenario: Dictionary = c.actors.definitions.query("session.scenarios","catalog",c.world._state.scenario.key)
		if not scenario.ok or not scenario.record.value.requirements.get("population",false): return fail("Required dungeon population unavailable.")
		# Snapshot staged geometry while covered. Only immutable model data
		# overlaps resource qualification and construction of the new visit.
		var context: Dictionary = c.actors.enemy_generation_context(operation.scope,c.player_actor)
		if not context.ok: return context
		_pending.player = context
		_pending.registry = c.actors.definitions
		c.automap.begin_fresh_index(self,operation,layout)
		var prepared: Dictionary = c.provider.prepare_visit(layout,scenario.record.value)
		if not prepared.ok: return prepared
		_pending.appearance = prepared.appearance
	return {"ok":true}

func publish(operation: Dictionary, target_kind: String, route: Dictionary) -> Dictionary:
	var c := core()
	var w: RefCounted = c.world
	if not c.visit_entry_current(c.provider,operation) or ticket() != operation or _pending.kind != target_kind or _pending.get("layout") != w._ticket or _pending.get("committed",false): return fail("Obsolete visit preparation.")
	if w._state.area.kind != target_kind or w._state.layout != route.get(target_kind) or not w._state.claims.is_empty() or not w._state.ownership.claims.is_empty() or not w._state.access.permitted: return fail("Location or access changed.")
	if not c.items.visit_custody.settled(): return fail("Finish item delivery before crossing.")
	var loc: Node = c.placement.assembly.mechanism_owner() if target_kind == "dungeon" else null
	var bindings: Dictionary = c.visit_mechanism_bindings(self,operation,loc)
	if not bindings.ok: return fail("Required local activity bindings changed.")
	if target_kind == "exterior" or route.retention.keep_abandoned_drops:
		var support: Dictionary = w.piles.verify_destination(w.crossing.destination_residency())
		if not support.ok: return support
	var native: RefCounted = c.placement.assembly.mechanism_native_owner()
	if target_kind == "exterior":
		if w._state.visit.id != _pending.visit or not w._state.visit.reset_due_after_departure: return fail("Departure requires the same visit and pending reset.")
		var actors: Dictionary = c.enemies.visit_actors(self,operation.scope)
		if not actors.ok or actors.actors != _pending.disposition.actors: return fail("The original roster changed.")
		var protected: Dictionary = c.items.visit_custody.plan(self,_pending.disposition,true)
		if not protected.ok: return protected
		if faults.get("exit",false): return fail("Controlled departure refusal.")
		var slots: Dictionary = c.stage_visit_slots(self,operation,[])
		if not slots.ok: return slots
		# Last fallible check precedes owner release. The irreversible exit
		# retires representations and grants, never the retained contents.
		dormant = _pending.disposition
		native.depart(self,operation,_pending.mechanisms)
		c.items.visit_custody.depart(self,dormant)
		c.enemies.depart_visit(self,operation.scope)
		c.automap.depart(self,operation.scope)
	else:
		if w._state.visit.id == _pending.visit or w._state.visit.reset_due_after_departure or loc == null or (loc.empty() and not route.get("automatic_dungeon",false)): return fail("A fresh return requires current dungeon geometry and a new visit.")
		return _start_reset(operation,route.retention.keep_abandoned_drops,loc)
	c.publish_visit_bindings(self,operation,_pending.mechanism_id,bindings)
	_pending.committed = true
	return {"ok":true}

## No simulation, SAVE or delivery during the covered reset. Only WORLD drives
## the cursor. Each pause returns to the source read view with no callback open.
func _start_reset(operation: Dictionary, keep_drop: bool, loc: Node) -> Dictionary:
	var c := core()
	var w: RefCounted = c.world
	var items: RefCounted = c.items.visit_custody
	# Retry decisions and retained drops belong only to their original
	# layout. An unrelated visit must not materialize another site's piles.
	if _reserved.get("layout",w._state.layout) != w._state.layout: _reserved.clear()
	keep_drop = keep_drop and w._source.state.traversal.dungeon == w._state.layout
	var plan: Dictionary = items.plan(self,dormant,keep_drop)
	if not plan.ok: return plan
	reserving()
	if not c.randomness.begin_visit(self,operation): return fail("Current visit random sources unavailable.")
	if not items.stage(self,operation,plan):
		c.randomness.finish_visit(self,operation,false)
		return fail("Dungeon item disposition could not be staged.")
	_pending.reset = {"population":w.population.state,"treasure":w.treasure.records,
		"targets":plan.targets,"coatings":{},"slots":{},"mechanisms":loc.get_instance_id(),"revision":loc.revision,
		"alternate":w.population.alternate_random_enemy_selection,"provider":weakref(c.provider),"items":c.items.definitions}
	w.population.state = {}
	w.treasure.records = {}
	var result: Dictionary = w.population.begin(c.provider,operation,c.player_actor)
	if not result.ok: return result
	var grant: Dictionary = c.provider.visit_requester(result.slots,true)
	_pending.reset.slots = c.stage_visit_slots(self,operation,[grant])
	if not _pending.reset.slots.ok: return fail("Population requester unavailable.")
	w.crossing._mark("population")
	return _advance_reset(operation)

func _pause_reset(operation: Dictionary) -> Dictionary:
	var c := core()
	var w: RefCounted = c.world
	if not c.items.visit_custody.pause(self,operation): return fail("ITEM delivery still active.")
	var reset: Dictionary = _pending.reset
	c.release_visit_slots(self,reset.slots)
	reset.candidate = w.population.state
	w.population.state = reset.population
	w.treasure.records = reset.treasure
	w.pause_boundary(self)
	return {"ok":true,"pending":true}

func _resume_reset(operation: Dictionary) -> bool:
	var c := core()
	var w: RefCounted = c.world
	var reset: Dictionary = _pending.reset
	var current: bool = w.resume_boundary(self)
	w.population.state = reset.candidate
	reset.erase("candidate")
	w.treasure.records = {}
	return c.items.visit_custody.resume(self,operation) and current

func continue_return(owner: Object, operation: Dictionary) -> Dictionary:
	var c := core()
	var w: RefCounted = c.world
	if owner != w.crossing or ticket() != operation or not _pending.get("reset",{}).has("candidate") or not c.visit_entry_current(c.provider,operation): return fail("Obsolete visit continuation.")
	if not w.outdoors() or w._state.visit.id != _pending.visit or not settled_outside(w): return fail("Source visit changed.")
	if not _resume_reset(operation): return fail("Visit custody changed.")
	var reset: Dictionary = _pending.reset
	var loc: Node = c.placement.assembly.mechanism_owner()
	var player: Dictionary = c.actors.enemy_generation_context(operation.scope,c.player_actor)
	if player != _pending.player or reset.alternate != w.population.alternate_random_enemy_selection: return fail("Visit inputs changed.")
	if reset.provider.get_ref() != c.provider or _pending.registry != c.actors.definitions or reset.items != c.items.definitions: return fail("Visit providers changed.")
	if not is_instance_valid(loc) or loc.get_instance_id() != reset.mechanisms or loc.revision != reset.revision or not loc.live(): return fail("Destination mechanisms changed.")
	if _pending.layout != w._ticket or not c.placement.crossing_pose_current(owner,w._ticket) or not c.visit_entry_current(c.provider,operation): return fail("Destination changed.")
	if not c.resume_visit_slots(self,operation,reset.slots): return fail("Population requester changed.")
	return _advance_reset(operation)

func _advance_reset(operation: Dictionary) -> Dictionary:
	var c := core()
	var w: RefCounted = c.world
	w.crossing._mark("population_step")
	var result: Dictionary = w.population.initialize(c.provider,operation)
	w.crossing._mark("population_step_done")
	if not result.ok: return result
	if result.get("pending",false): return _pause_reset(operation)
	w.crossing._mark("treasure")
	result = w.treasure.initialize(c.provider,operation)
	w.crossing._mark("assigned")
	if not result.ok: return result
	if faults.get("after_assignment",false): return fail("Controlled return refusal after assignment.")
	# Reacquire all fallible bindings and the player's exact landing after the
	# last suspension. No owner yields from here through notification.
	var loc: Node = c.placement.assembly.mechanism_owner()
	if not is_instance_valid(loc) or loc.get_instance_id() != _pending.reset.mechanisms or loc.revision != _pending.reset.revision: return fail("Destination mechanisms changed.")
	var bindings: Dictionary = c.visit_mechanism_bindings(self,operation,loc)
	if not bindings.ok or not c.placement.placement_ready(w._ticket,operation.scope) or not c.placement.crossing_pose_current(w.crossing,w._ticket): return fail("Destination is no longer ready.")
	if not c.visit_entry_current(c.provider,operation) or not w._state.access.permitted or not w._state.claims.is_empty() or not w._state.ownership.claims.is_empty(): return fail("Access changed during visit preparation.")
	if not _reserved.is_empty() and not _guard_selections(true): return fail("Existing dungeon assignments differ from the pending visit.")
	for id: String in w.piles.records.keys():
		if _pending.reset.targets.get(id) == "drop": w.piles.forget(id)
		else: w.piles.records[id].visit = w._state.visit.id
	c.items.visit_custody.finish(self,operation,true)
	c.randomness.finish_visit(self,operation,true)
	_reserved.clear()
	_pending.erase("reset")
	c.automap.finish_fresh_index(self,operation,true)
	c.placement.assembly.mechanism_native_owner().release_visit(self)
	dormant = {}
	c.publish_visit_bindings(self,operation,_pending.mechanism_id,bindings)
	_pending.committed = true
	return {"ok":true}

func _rollback_reset(operation: Dictionary) -> void:
	var c := core()
	var w: RefCounted = c.world
	var reset: Dictionary = _pending.reset
	if reset.has("candidate"): _resume_reset(operation)
	_guard_selections(false)
	c.enemies.rollback_visit(self,operation.scope)
	c.release_visit_slots(self,reset.slots)
	w.population.retire()
	w.treasure.retire()
	w.population.state = reset.population
	w.treasure.records = reset.treasure
	c.items.visit_custody.finish(self,operation,false)
	c.randomness.finish_visit(self,operation,false)
	_pending.erase("reset")

## No live draw consumes an unfinished reservation. Identical inputs therefore
## always start from the same three stream positions. Keep the actual selections
## (including absence and empty loot) to verify reconstruction before publication.
## A level/policy change supersedes this work. Native capture cannot record RNG.
func reserving() -> bool:
	if _reserved.is_empty(): return false
	var c := core()
	var p: Dictionary = c.actors.enemy_generation_context(c.gates.session,c.player_actor)
	if p.ok and (p.level != _reserved.level or c.world.population.alternate_random_enemy_selection != _reserved.alternate):
		_reserved.clear()
	return not _reserved.is_empty()

func reserved_appearance(source: String) -> String:
	return _reserved.get("appearances",{}).get(source,"")

## The covered branch reuses the reserved stream positions. Verify the
## selected exposure (including a miss) by source, never by disposable IDs.
func confirm_coating(owner: RefCounted, work: Dictionary) -> bool:
	if owner != core().enemies or not owner.coating_current(work) or not _pending.has("reset"): return false
	var slot: String = work.request.slot
	var choice: Array = [work.coating.policy,work.coating.get("effect","")]
	var prior: Dictionary = _reserved.get("coatings",{})
	if prior.has(slot) and prior[slot] != choice: return false
	_pending.reset.coatings[slot] = choice
	return true

func _guard_selections(complete: bool) -> bool:
	var c := core()
	var pop: RefCounted = c.world.population
	var loot: RefCounted = c.world.treasure
	var coatings: Dictionary = _pending.reset.coatings
	var decisions := {}
	var appearances := {}
	var owners := {}
	for s: Dictionary in pop.state.get("sources",{}).values():
		if s.status not in ["absent","assigned"]: continue
		decisions[s.id] = [s.archetype,s.slot_index,s.status]
		if s.status == "assigned": owners[s.actor] = s.id
	for r: Dictionary in loot.records.values():
		decisions[r.id] = [r.status]
		if r.status == "assigned":
			appearances[r.id] = r.appearance
			owners[r.id] = r.id
	for assignment: Dictionary in c.items.loot._assigned.values():
		if owners.has(assignment.context):
			decisions[owners[assignment.context]].append(assignment.empty)
	# Preparation can be refused after choosing a single species or variant,
	# before the corresponding resident or collection is complete.
	var selected := {}
	if pop._work.get("_selected",false):
		selected[pop._work.id] = [pop._work.archetype,pop._work.slot_index]
	if loot._work.has("record"):
		appearances[loot._work.record.id] = loot._work.record.appearance
	if not _reserved.is_empty():
		for id: String in _reserved.coatings:
			if not coatings.has(id): return not complete
			if coatings[id] != _reserved.coatings[id]: return false
		for id: String in _reserved.selected:
			if decisions.has(id) and decisions[id].slice(0,2) != _reserved.selected[id]: return false
			if selected.has(id) and selected[id] != _reserved.selected[id]: return false
			if not decisions.has(id) and not selected.has(id): return not complete
		for id: String in _reserved.appearances:
			if not appearances.has(id): return not complete
			if appearances[id] != _reserved.appearances[id]: return false
		for id: String in _reserved.decisions:
			if not decisions.has(id) and not complete: continue
			if decisions.get(id) != _reserved.decisions[id]: return false
		if _reserved.decisions.size() > decisions.size(): return true
	if not complete and (not decisions.is_empty() or not selected.is_empty() or not appearances.is_empty()):
		_reserved = {"layout":_pending.layout.request.layout,"level":pop.state.context.level,"alternate":pop.alternate_random_enemy_selection,"decisions":decisions,"coatings":coatings,"appearances":appearances,"selected":selected}
	return true

func delivering(operation: Dictionary, appearance: RefCounted) -> bool:
	return operation == ticket() and _pending.get("committed",false) and _pending.get("appearance") == appearance

func notify_committed(operation: Dictionary) -> void:
	var c := core()
	if not c.crossing_current(operation) or ticket() != operation or not _pending.get("committed",false) or _pending.get("delivering",false): return
	_pending.delivering = true
	c.enemy_requesters_changed.emit()
	if not c.crossing_current(operation): return
	c.provider.announce_visit(operation,_pending.appearance)
	if _pending.get("kind") == "dungeon": c.enemies.announce_visit(self,operation)
	if ticket() == operation: _pending.clear()

func cancel(operation: Dictionary) -> void:
	if ticket() != operation or _pending.get("committed",false): return
	if _pending.has("reset"): _rollback_reset(operation)
	core().automap.finish_fresh_index(self,operation,false)
	_pending.clear()

func retire() -> void:
	if core() != null and is_instance_valid(core().placement) and is_instance_valid(core().placement.assembly):
		core().placement.assembly.mechanism_native_owner().release_visit(self)
	_pending.clear()
	_reserved.clear()
	dormant.clear()
	faults.clear()

func dormant_context(value: Dictionary) -> bool:
	if dormant.is_empty() or value.has("equipment") or value.get("pool") != [] or value.get("worn") != false or value.get("copy") != false or value.get("id") != value.get("custody"): return false
	var id: String = value.id
	if dormant.actors.has(id): return not dormant.actors[id].banished and value.get("loot",[]) == ([] if dormant.actors[id].loot == "" else [dormant.actors[id].loot])
	for a: Dictionary in dormant.actors.values():
		if a.corpse == id: return not value.has("loot")
	return false

func validate(w: Dictionary) -> Dictionary:
	if unvisited(w):
		if w.has("dormant") or w.has("population") or w.has("treasure") or w.visit.reset_due_after_departure or w.visit.reset_eligible_ms != 0:
			return fail("Unvisited dungeon cannot have departed state.")
		return {"ok":true}
	var d: Variant = w.get("dormant")
	if not w.has("traversal") or w.get("area",{}).get("kind") not in ["exterior","building"] or w.get("visit",{}).get("reset_due_after_departure") != true or not d is Dictionary or d.size() != 3 or d.get("schema") != VERSION or not d.get("visit") is String or d.visit != w.visit.get("id") or not d.get("actors") is Dictionary: return fail("Missing departed visit disposition.")
	var claims := {}
	for actor: String in d.actors:
		var r: Variant = d.actors[actor]
		if not actor.begins_with("enemy-") or not IDs.valid(actor.trim_prefix("enemy-")) or not Data.keys(r,["slot","inventory","corpse","container","banished","loot"]) or not r.slot is String or not r.corpse is String or typeof(r.banished) != TYPE_BOOL or not r.loot is String: return fail("Malformed departed actor disposition.")
		if r.banished and (r.inventory != {} or r.corpse != "" or r.loot != ""): return fail("Absent actor cannot claim contents.")
		if not r.corpse.is_empty():
			if not r.corpse.begins_with("corpse-") or r.corpse.length() != 71 or claims.has(r.corpse): return fail("Malformed dormant remains.")
			claims[r.corpse] = true
		if not r.loot.is_empty() and r.inventory == {}: return fail("Dormant loot requires its original inventory.")
		if (r.corpse == "") != (r.container == {}): return fail("Orphan corpse obligation.")
		for container: Variant in [r.inventory,r.container]:
			if container == {}: continue
			if not Data.keys(container,["category","number"]) or container.category != "container" or not IDs.valid(container.number) or claims.has(container.number): return fail("Conflicting dormant item disposition.")
			claims[container.number] = true
	return {"ok":true}

func validate_population(w: Dictionary, npc: Dictionary) -> Dictionary:
	if not validate(w).ok or npc.get("actors") != {} or npc.get("records") != {} or npc.get("banished") != {} or npc.get("defeated") != {}: return fail("Outside residency cannot carry a live dungeon population.")
	if unvisited(w): return {"ok":true}
	if not w.has("population"): return fail("Missing departed population.")
	var remaining: Dictionary = w.dormant.actors.duplicate()
	for s: Dictionary in w.population.sources.values():
		if s.status != "assigned": continue
		if remaining.get(s.actor,{}).get("slot") != s.id: return fail("Departed source disposition differs.")
		remaining.erase(s.actor)
	for r: Dictionary in remaining.values():
		if r.slot != "": return fail("Orphan authored actor in dormant visit.")
	for actor: String in w.dormant.actors:
		if int(actor.trim_prefix("enemy-")) > int(npc.serial): return fail("Departed actor exceeds the NPC allocation cursor.")
	return {"ok":true}

func validate_custody(w: Dictionary, item: Dictionary) -> Dictionary:
	if not validate(w).ok: return fail("Invalid departed visit.")
	var containers := {}
	var roles: Dictionary = item.get("native",{}).get("requesters",{})
	for container: Dictionary in item.get("containers",[]):
		if roles.get(container.owner+":"+container.context) != "npc": continue
		if containers.has(container.owner): return fail("Duplicate dormant NPC container.")
		containers[container.owner] = container
	var claims := {}
	var assignments := {}
	for actor: String in w.dormant.actors:
		var r: Dictionary = w.dormant.actors[actor]
		if r.banished: continue
		for id: String in [actor,r.corpse]:
			if id.is_empty(): continue
			var dest: Dictionary = r.inventory if id == actor else r.container
			if dest.is_empty() and r.corpse.is_empty(): continue
			var key := id+":"+id
			var ctx: Dictionary = item.get("contexts",{}).get(key,{})
			var profiles: Array = [r.loot] if id == actor and not r.loot.is_empty() else []
			if claims.has(key) or ctx.get("pool") != [] or ctx.get("worn") != false or ctx.get("copy") != false or ctx.has("equipment") or ctx.has("capacity") or ctx.get("loot",[]) != profiles or roles.get(key) != "npc": return fail("Unqualified dormant NPC custody.")
			if not dest.is_empty() and (containers.get(id,{}).get("id") != dest or containers[id].context != id): return fail("Missing dormant inventory or remains.")
			if not dest.is_empty(): containers.erase(id)
			if id == actor and not r.loot.is_empty():
				var assignment_key := key+":"+actor+":spawn"
				var assignment: Dictionary = item.get("loot",{}).get(assignment_key,{})
				if assignment.get("profile") != r.loot or assignment.get("destination") != dest: return fail("Dormant NPC assignment differs.")
				assignments[assignment_key] = true
			claims[key] = true
	if not containers.is_empty(): return fail("Orphan dormant NPC container.")
	for id: String in item.get("loot",{}):
		var context: String = item.loot[id].context
		if roles.get(context+":"+context) == "npc" and not assignments.has(id): return fail("Orphan dormant NPC assignment.")
	for key: String in roles:
		if roles[key] == "npc" and not claims.has(key): return fail("Orphan dormant NPC context.")
	return {"ok":true}

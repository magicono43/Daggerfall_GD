extends RefCounted
## ITEM only. A return prepares ordinary custody in private owner tables while
## CORE holds simulation, input and capture. On failure swap the old tables back.
## Existing possessions, containers and member sets are immutable in this
## operation unless explicitly selected for disposition. No acquisition event.
var _owner: WeakRef
var _staged := {}
func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)

func settled() -> bool:
	var a: RefCounted = _owner.get_ref()
	return _staged.is_empty() and a.coatings.pending.is_empty() and a._operation.is_empty() and a.loot._states.is_empty() and not a.collections._busy and a.equipment._pending.is_empty() and a.condition._pending.is_empty() and a.condition._combat_active.is_empty() and a.utility.capture_ready() and a._core.get_ref().health_effects.potions.capture_ready()

## The controlled claim input cannot downgrade an intrinsic protection.
## A mixed pile is retained only for items with a qualified ongoing owner.
static func disposition(r: Dictionary, keep_drop: bool, drop: bool, qualified: bool, required: bool, supported_special := false) -> String:
	var state: Dictionary = r.get("state",{})
	if required or state.get("quest",false) or (state.get("enchanted",false) and not supported_special) or not state.get("bindings",{}).is_empty(): return "requires-owner"
	if qualified: return "keep" if drop else "requires-owner"
	return "keep" if drop and keep_drop else "retire"

## Only current ITEM facts cross the deed boundary. The fixture admits no
## generation today, so ordinary arrivals through MOVE are deposits. A
## household generator must identify its source explicitly before admission.
static func property_kind(record: Dictionary) -> String:
	var state: Dictionary = record.state
	if state.quest or not state.bindings.is_empty(): return "protected"
	if state.provenance.has("household"): return "household"
	return "deposit"

func property_contents(owner: RefCounted, scope: String, fixtures: Dictionary, establishment: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner!=c.world.fixtures or scope!=a._scope or scope.is_empty() or not settled(): return {"ok":false}
	var rows := {}
	for id: String in fixtures:
		var entry: Dictionary = fixtures[id]
		if entry.fixture.establishment!=establishment or entry.fixture.role!="storage": continue
		var current: Dictionary = a.collections.contents_summary(scope,entry.container)
		if not current.ok or current.owner!=id or current.context!=id: return {"ok":false}
		var units := []
		for r: Dictionary in a.collections._records(entry.container):
			if r.custody.owner!=id or r.custody.context!=id: return {"ok":false}
			units.append({"id":r.id,"quantity":r.quantity,"revision":r.revision,"kind":property_kind(r),"provenance":r.state.provenance})
		rows[entry.fixture.id] = {"container":entry.container.duplicate(true),"revision":current.revision,"units":units}
	return {"ok":true,"rows":rows}

func plan(owner: RefCounted, departed: Dictionary, keep_drop: bool) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner != c.world.visit or not settled(): return a.fail("Finish ITEM delivery before changing dungeon visits.")
	var targets := {}
	if not departed.get("actors") is Dictionary and (not departed.is_empty() or not c.world.visit.unvisited(c.world._source.get("state",{}))):
		return a.fail("Missing departed dungeon custody.")
	for actor: String in departed.get("actors",{}):
		var r: Dictionary = departed.actors[actor]
		targets[actor] = "npc"
		if not r.corpse.is_empty(): targets[r.corpse] = "npc"
	for source: Dictionary in c.world.treasure.records.values():
		if source.status == "assigned": targets[source.id] = "treasure"
	for pile: Dictionary in c.world.piles.records.values():
		if not pile.has("dropped_at_ms"): targets[pile.id] = "drop"
	var retire := {}
	var keep := {}
	for key: String in a._possessions:
		var r: Dictionary = a._possessions[key]
		var id: String = r.custody.owner
		if not targets.has(id): continue
		var special: bool = a.special_record(r)
		var ordinary: bool = special or a.ordinary_encounter_record(r)
		var qualified: bool = not ordinary and a.utility.qualified_record(r)
		# A generated trap in visit loot owns only its item value. Dropped
		# units, live captures and temporary items retain their existing owner
		# even when the underlying enchantment is otherwise ordinary.
		if qualified and targets[id]!="drop" and r.state.provenance.has("contained-soul") and a.utility.valid_trap_value(r):
			ordinary = true
			qualified = false
		if r.state.summoned or a.utility._stored.has(key):
			qualified = ordinary or qualified
			ordinary = false
		var decision := disposition(r,keep_drop,targets[id] == "drop",qualified,not ordinary and not qualified,special)
		match decision:
			"requires-owner": return a.fail("Protected custody requires its original owner before dungeon reset.")
			"keep": keep[id] = true
			"retire": retire[key] = true
	for id: String in keep: targets.erase(id)
	return {"ok":true,"targets":targets,"retire":retire}

## Deactivate the wearers but retain their exact possessions, provenance,
## assignments and custody. No active equipment, effects or remote requester
## survives in the dormant NPC context. No changes to current player gear.
func depart(owner: RefCounted, departed: Dictionary) -> void:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner != c.world.visit or not c.crossing_current(owner.ticket()): return
	var contexts: Dictionary = a._contexts.get(c.enemies.get_instance_id(),{}).get("contexts",{})
	for id: String in departed.actors:
		if contexts.has(id):
			contexts[id].erase("equipment")
			contexts[id].worn = false
		for key: String in a.equipment._actors.get(id,{}).get("items",{}):
			a._possessions[key].state.equipped = false
			a._possessions[key].revision += 1
		a.equipment._actors.erase(id)
	a._serial += 1
	a._ordinary_proof.clear()

func stage(owner: RefCounted, ticket: Dictionary, plan_: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner != c.world.visit or not c.visit_entry_current(c.provider,ticket) or not settled() or not plan_.get("ok",false): return false
	_staged = {"ticket":ticket.duplicate(),"tables":[],"methods":{}}
	# All additions during construction use new monotonic identities. Existing
	# custody/declarations may be removed from the candidate but never mutated.
	_branch(a,["_possessions","_receipts","_generation","_contexts"])
	for binding: Dictionary in a._contexts.values():
		var id: int = binding.owner.get_ref().get_instance_id()
		a._contexts[id] = {"owner":binding.owner,"contexts":binding.contexts.duplicate()}
	_branch(a.collections,["_containers","_members","_ordered","_receipts","_delivery_owners"])
	_branch(a.loot,["_assigned","_states","_source_keys"])
	_branch(a.equipment,["_actors","_receipts","_pending"])
	_branch(a.condition,["_profiles","_episodes"])
	return _dispose(plan_)

## An unloaded quest actor no longer belongs to the next reset branch.
## Retire only that living actor's validated inventory and assignment.
func release_parked(owner: RefCounted, actor: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner!=c.enemies.quest or not owner.parked.has(actor) or not c.quests._busy or not settled() or not _staged.is_empty(): return false
	var retire := {}
	for key in a._possessions:
		var record: Dictionary = a._possessions[key]
		if record.custody.owner!=actor: continue
		var special: bool = a.special_record(record)
		var qualified: bool = not special and a.utility.qualified_record(record)
		var required: bool = not special and not qualified and not a.ordinary_encounter_record(record)
		if disposition(record,false,false,qualified,required,special)!="retire": return false
		retire[key] = true
	a.equipment._actors.erase(actor)
	return _dispose({"targets":{actor:"npc"},"retire":retire})

func _dispose(plan_: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var targets: Dictionary = plan_.targets
	var changed := {}
	for key: String in plan_.retire:
		var item: Dictionary = a._possessions[key]
		if not targets.has(item.custody.owner):
			# Partial disposition of a retained mixed drop.
			var container: String = a.collections._key(item.custody.container)
			if not changed.has(container):
				changed[container] = true
				a.collections._containers[container] = a.collections._containers[container].duplicate(true)
				a.collections._containers[container].revision += 1
				a.collections._members[container] = a.collections._members[container].duplicate()
				a.collections._ordered[container] = a.collections._ordered[container].duplicate()
			a.collections._members[container].erase(key)
			a.collections._ordered[container].erase(key)
		a._possessions.erase(key)
		a.condition._profiles.erase(key)
		a.condition._episodes.erase(key)
	for key: String in a.collections._containers.keys():
		if targets.has(a.collections._containers[key].owner):
			a.collections._containers.erase(key)
			a.collections._members.erase(key)
			a.collections._ordered.erase(key)
	for key: String in a.loot._assigned.keys():
		if targets.has(a.loot._assigned[key].context): a.loot._assigned.erase(key)
	for id: String in targets:
		var requester: Object = c.enemies if targets[id] == "npc" else c.world
		a._contexts.get(requester.get_instance_id(),{}).get("contexts",{}).erase(id)
	a._serial += 1
	a._ordinary_proof.clear()
	return true

## Reflection allocates every declaration on each call. The same two stock
## requesters bind every source in this visit branch. Only share their
## method lists, never a provider decision, binding, grant or callback result.
func _binding_methods(requester: Object) -> Array[Dictionary]:
	if _staged.is_empty(): return requester.get_method_list()
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	var script: Script = requester.get_script()
	if script == null or not ((requester == core.enemies and script.resource_path == "res://scripts/npc/enemy_construction.gd") or (requester == core.world and script.resource_path == "res://scripts/world/local_session.gd")):
		return requester.get_method_list()
	var key := requester.get_instance_id()
	var cached: Dictionary = _staged.methods.get(key,{})
	if cached.get("script") != script:
		cached = {"script":script,"list":requester.get_method_list()}
		_staged.methods[key] = cached
	return cached.list

## Detached inputs for the covered replacement branch. Retain only kind
## proofs for the potentially large authorized pools and resolve full profiles
## on demand. Both publication and rollback release these with the branch.
func _construction_inputs() -> Variant:
	if _staged.is_empty() or paused(): return null
	var authority: RefCounted = _owner.get_ref()
	var registry: RefCounted = authority.definitions
	if registry == null or authority.get_script().resource_path != "res://scripts/item/construction_owner.gd" or registry.get_script() != preload("res://scripts/data/definition_registry.gd"): return null
	var content: int = registry.content_ticket()
	if content < 0: return null
	if _staged.get("registry") != registry or _staged.get("content") != content:
		_staged.registry = registry
		_staged.content = content
		_staged.inputs = {"templates":{},"profiles":{},"modifiers":{}}
	return _staged.inputs

func _branch(owner: RefCounted, fields: Array) -> void:
	for field: String in fields:
		var table: Dictionary = owner.get(field)
		_staged.tables.append([owner,field,table])
		owner.set(field,table.duplicate())

func paused() -> bool:
	return _staged.has("paused")

## The old read view stays installed between slices. Exchange references
## only, independent of inventory size. Monotonic ID counters never rewind.
func pause(owner: RefCounted, ticket: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	if owner != a._core.get_ref().world.visit or _staged.get("ticket") != ticket or paused() or not a._operation.is_empty() or a.collections._busy or not a.equipment._pending.is_empty(): return false
	_staged.paused = [a._serial,a.collections._serial]
	for entry: Array in _staged.tables:
		entry.append(entry[0].get(entry[1]))
		entry[0].set(entry[1],entry[2])
	a._ordinary_proof.clear()
	return true

func resume(owner: RefCounted, ticket: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	if owner != a._core.get_ref().world.visit or _staged.get("ticket") != ticket or not paused(): return false
	var current: bool = _staged.paused == [a._serial,a.collections._serial]
	# Restore the candidate even on invalidation so rollback can release it.
	for entry: Array in _staged.tables:
		entry[0].set(entry[1],entry.pop_back())
	_staged.erase("paused")
	a._ordinary_proof.clear()
	return current

func finish(owner: RefCounted, ticket: Dictionary, publish: bool) -> void:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner != c.world.visit or _staged.get("ticket") != ticket: return
	if not publish:
		# Only newly staged actors can have opened a pending recovery here.
		for key: String in a.equipment._pending.values():
			var receipt: Dictionary = a.equipment._receipts[key]
			if receipt.has("gate"): c.gates.release(receipt.gate,receipt.gate_owner)
		for entry: Array in _staged.tables: entry[0].set(entry[1],entry[2])
		a._serial += 1
		a._ordinary_proof.clear()
	_staged.clear()

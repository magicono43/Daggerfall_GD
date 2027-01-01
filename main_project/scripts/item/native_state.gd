extends RefCounted
## ITEM-owned portable equipment/condition component. Preparation is read-only;
## publication belongs to ITEM persistence after the real owner links exist.
const VERSION := "item-native-v1"
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _owner: WeakRef

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_item_native","reason":reason}

## For one cross-owner check after ITEM validation. A decimal number
## locates a candidate only. Always compare the entire typed identity and
## custody, and never choose between duplicate claims.
static func link_containers(items: Dictionary) -> Dictionary:
	var index := {}
	for row: Dictionary in items.get("containers",[]):
		var number: Variant = row.id.get("number")
		if not number is String or index.has(number): return {}
		index[number] = row
	return index

static func owns_container(index: Dictionary, id: Dictionary, owner: String) -> bool:
	var row: Dictionary = index.get(id.get("number"),{})
	return not row.is_empty() and row.id == id and row.owner == owner and row.context == owner

func profile_current(profile: Dictionary) -> bool:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not is_instance_valid(core.placement): return false
	var required := {"base/character":[core.actors.persistence,"char-native-v4"],"base/npc":[core.enemies.persistence,"npc-native-v4"],"base/corpse":[core.corpses.persistence,"corpse-native-v2"],"base/interaction":[core.interactions.persistence,"interaction-native-v2"],"base/world":[core.world,"world-local-native-v1"],"base/movement":[core.placement.persistence,"movement-native-v6"],"base/rules":[core.physical.persistence,"combat-native-v2"]}
	for id in required:
		var declaration: Variant = profile.get(id)
		if not declaration is Dictionary or declaration.get("owner") != required[id][0] or declaration.get("schema") != required[id][1] or declaration.get("required") != true: return false
	return true

func _portable(value: Variant, scope: String, content: int) -> Variant:
	return Plain.normalize(Context.rebind(value,scope,Context.SCOPE,content,0))

func _receipts(records: Dictionary, scope: String, content: int) -> Dictionary:
	var result: Dictionary = _portable(records,scope,content)
	for record: Dictionary in result.values():
		record.erase("gate")
		record.erase("gate_owner")
	return result

func capture(scope: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a.outdoor.capture_ready(): return fail("Finish outdoor expiry, protection handoffs and deliveries before capture.")
	var e: RefCounted = a.equipment
	var c: RefCounted = a.condition
	if not e._pending.is_empty() or not c._pending.is_empty() or not c._combat_active.is_empty() or not e._permit.is_empty() or not c._permit.is_empty(): return fail("Unfinished equipment or condition work requires recovery before capture.")
	var requesters := {}
	var core: RefCounted = a._core.get_ref()
	for binding: Dictionary in a._contexts.values():
		var owner: Object = binding.owner.get_ref()
		var role := ""
		if owner == core.provider: role = "entry"
		elif owner == core.enemies: role = "npc"
		elif owner == core.world: role = "world"
		else: return fail("Requester has no native identity contract.")
		for context: Dictionary in binding.contexts.values(): requesters[context.custody+":"+context.id] = role
	var content: int = a.definitions.content_ticket()
	var combat := {}
	for key in c._combat_requests:
		var retained: Dictionary = c._combat_requests[key]
		var requester: Object = retained.requester.get_ref()
		if requester == null: return fail("Condition requester retired.")
		var custody: String = retained.custody
		var context: String = retained.request.context
		if requesters.get(custody+":"+context) != ("npc" if requester == core.enemies else "entry" if requester == core.provider else ""): return fail("Condition requester identity changed.")
		combat[key] = {"intent":_portable(retained.intent,scope,content),"request":_portable(retained.request,scope,content),"custody":custody}
	var payload := {"schema":VERSION,"requesters":requesters,"equipment":{"actors":_portable(e._actors,scope,content),"receipts":_receipts(e._receipts,scope,content)},"condition":{"receipts":_receipts(c._receipts,scope,content),"episodes":_portable(c._episodes,scope,content),"profiles":_portable(c._profiles,scope,content),"retired":_portable(c._retired,scope,content),"outcomes":_portable(c._outcomes,scope,content),"combat_requests":combat},"definitions":{}}
	var selected := _definitions(payload,a._possessions)
	if not selected.ok: return selected
	payload.definitions = selected.value
	if not a.outdoor._clocks.is_empty(): payload.outdoor = a.outdoor.snapshot()
	return {"ok":true,"value":payload}

func _definitions(component: Dictionary, possessions: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var selected := {}
	var keys: Array = ["protection-policy"]
	for state in component.equipment.actors.values():
		if not state is Dictionary or not state.get("layout") is String or not state.get("items") is Dictionary: return fail("Malformed equipment arrangement.")
		keys.append(state.layout)
		for key in state.items:
			if not possessions.has(key): return fail("Equipped source does not exist.")
			keys.append(state.layout+"-"+possessions[key].profile)
	for receipt in component.condition.receipts.values():
		if not receipt is Dictionary or not receipt.get("event") is Dictionary or not receipt.event.get("profile_id") is String or not receipt.event.get("target_profile") is String: return fail("Malformed retained condition policy.")
		keys.append(receipt.event.profile_id)
		keys.append(receipt.event.target_profile)
	for profile in component.condition.profiles.values(): keys.append(profile)
	var cursor := 0
	while cursor < keys.size():
		if not keys[cursor] is String: return fail("Selected equipment definition must have a stable string identity.")
		var key: String = keys[cursor]
		cursor += 1
		if selected.has(key): continue
		var read: Dictionary = a.definitions.query("item.equipment","profiles",key)
		if not read.ok: return fail("Missing selected equipment definition: "+key)
		selected[key] = Hash.digest_plain(read.record.value)
		for field in ["condition","protection"]:
			if read.record.value.has(field): keys.append(read.record.value[field])
	return {"ok":true,"value":selected}

# ITEM has already checked uniqueness, category and high-water bounds.
# The indexes belong only to this pass over this exact detached payload.
func validate(component: Variant, p: Dictionary, records: Dictionary, containers: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not component is Dictionary or component.size() != 5+int(component.has("outdoor")) or component.get("schema") != VERSION: return fail("Complete versioned ITEM native component required.")
	var outdoor: Dictionary = a.outdoor.validate(component.get("outdoor",{}))
	if not outdoor.ok: return outdoor
	for field in ["requesters","equipment","condition","definitions"]:
		if not component.get(field) is Dictionary: return fail("Missing native component field: "+field)
	if component.equipment.size() != 2 or not component.equipment.get("actors") is Dictionary or not component.equipment.get("receipts") is Dictionary: return fail("Equipment arrangements and receipts required.")
	if component.condition.size() != 6: return fail("Complete condition retention required.")
	for field in ["receipts","episodes","profiles","retired","outcomes","combat_requests"]:
		if not component.condition.get(field) is Dictionary: return fail("Missing condition ledger: "+field)
	if component.requesters.size() != p.contexts.size(): return fail("Every custody context needs a native requester.")
	var npc_methods: Array[Dictionary] = []
	var inspected: Object
	for key in p.contexts:
		if component.requesters.get(key) not in ["entry","npc","world"]: return fail("Unknown native requester.")
		var context: Dictionary = p.contexts[key]
		var empty_inventory: bool = component.requesters[key] == "entry" and a.empty_inventory_context(context)
		var world_custody: bool = component.requesters[key] == "world" and (context == a._core.get_ref().world.custody_context(context.id) or a._core.get_ref().world.treasure.context_valid(context))
		if component.requesters[key] == "world" and not world_custody: return fail("WORLD contexts require exact no-grant custody.")
		var npc_custody: bool = component.requesters[key] == "npc" and not context.copy and context.custody == context.id and not context.has("capacity") and (not context.has("equipment") or context.equipment.get("actor") == context.id)
		if context.pool.is_empty() and not empty_inventory and not world_custody and not npc_custody: return fail("Empty native requester pool requires retained source/corpse/WORLD custody or qualified empty inventory.")
		if context.has("equipment"):
			var core: RefCounted = a._core.get_ref()
			var requester: Object = core.enemies if component.requesters[key] == "npc" else core.provider
			if not is_instance_valid(requester): return fail("Actual native requester cannot bind equipment declaration.")
			var valid: bool
			var script: Script = requester.get_script()
			if requester == core.enemies and script != null and script.resource_path == "res://scripts/npc/enemy_construction.gd" and a.equipment.get_script() == preload("res://scripts/item/equipment.gd"):
				if requester != inspected:
					inspected = requester
					# Keep every equipment signature in declaration order.
					# The binding validator still checks each required hook.
					npc_methods = requester.get_method_list().filter(func(method: Dictionary): return str(method.name).begins_with("equipment_"))
				valid = a.equipment._binding_valid(requester,context.equipment,npc_methods)
			else:
				valid = a.equipment.binding_valid(requester,context.equipment)
			if not valid: return fail("Actual native requester cannot bind equipment declaration.")
	var selected := _definitions(component,records)
	if not selected.ok: return selected
	if component.definitions != selected.value: return fail("Selected equipment/condition definitions changed.")
	var equipped := {}
	for actor in component.equipment.actors:
		var state: Variant = component.equipment.actors[actor]
		if not state is Dictionary or state.size() != 5 or not N.integer(state.get("revision"),1,9007199254740991) or not state.get("items") is Dictionary or not state.get("inventory") is Dictionary or not state.get("context") is String or not state.get("layout") is String: return fail("Malformed native equipment arrangement.")
		var container: Dictionary = containers.get(a._id_key(state.inventory),{})
		if container.is_empty() or container.id != state.inventory: return fail("Equipment inventory is missing.")
		var context: Dictionary = p.contexts.get(container.owner+":"+state.context,{})
		if context.get("equipment",{}).get("actor") != actor or context.equipment.get("layout") != state.layout or container.context != state.context: return fail("Equipment requester differs from the saved actor/layout.")
		var occupied := {}
		var placed: Array = []
		for key in state.items:
			var slot: Variant = state.items[key]
			var record: Dictionary = records.get(key,{})
			if not slot is Dictionary or slot.size() != 5 or record.is_empty() or slot.get("id") != record.id or record.custody.get("container") != state.inventory or record.state.get("equipped") != true or equipped.has(key): return fail("Equipment reference/custody mismatch.")
			var mapping: Dictionary = a.equipment.definition(state.layout+"-"+record.profile)
			if not mapping.ok: return mapping
			if not mapping.value.get("powers",[]).is_empty(): return fail("Equipment powers require a real native MAGIC participant.")
			var placement := {"slot":slot.get("slot"),"reserves":slot.get("reserves"),"conflicts":slot.get("conflicts")}
			var layout: Dictionary = a.equipment.definition(state.layout)
			if not layout.ok: return layout
			if not a.bow_restore.placements(mapping.value,layout.value).has(placement) or slot.get("hand_role") != mapping.value.hand_role or (mapping.value.durability == "durable" and record.condition <= 0): return fail("Invalid saved equipment placement.")
			for incumbent: Dictionary in placed:
				if a.equipment._placement_conflicts(incumbent,slot): return fail("Saved equipment has conflicting placements.")
			placed.append(slot)
			for reserved in slot.reserves:
				if occupied.has(reserved): return fail("Saved equipment slots overlap.")
				occupied[reserved] = key
			equipped[key] = actor
	for key in records:
		if records[key].state.get("equipped",false) != equipped.has(key): return fail("Equipped flags and slot references differ.")
	var expected_refs := {}
	for actor in component.equipment.actors:
		for key in component.equipment.actors[actor].items:
			var slot: Dictionary = component.equipment.actors[actor].items[key]
			expected_refs[actor+":"+slot.slot+":"+key] = true
	for reference: Dictionary in p.references:
		if reference.kind != "equipment": continue
		var key: String = reference.owner+":"+reference.slot+":"+a.collections._key(reference.item)
		if not expected_refs.has(key): return fail("Foreign or duplicate equipment reference.")
		expected_refs.erase(key)
	if not expected_refs.is_empty(): return fail("Missing required equipment reference.")
	for key in component.equipment.receipts:
		var receipt: Variant = component.equipment.receipts[key]
		if not receipt is Dictionary or receipt.get("delivered") != true or not receipt.get("input") is Dictionary or not receipt.get("outcome") is Dictionary: return fail("Unsettled equipment receipt.")
		if receipt.has("transition") and (receipt.get("protection_delivered") != true or receipt.get("powers_delivered") != true or receipt.transition.get("phase") != "complete"): return fail("Unsettled equipment participant delivery.")
	var condition := _condition(component.condition,records,p)
	if not condition.ok: return condition
	return {"ok":true}

func hydrate(owner: Object, component: Dictionary, ticket: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if owner != a.persistence or a.persistence._native_publication != ticket or not a.persistence._busy or core.ticket() != ticket or core.snapshot().phase != "initializing": return fail("Exact internal ITEM native publication permit required.")
	var requesters := {}
	for binding: Dictionary in a._contexts.values():
		var requester: Object = binding.owner.get_ref()
		for context: Dictionary in binding.contexts.values():
			var key: String = context.custody+":"+context.id
			var actual := "npc" if requester == core.enemies else "entry" if requester == core.provider else "world" if requester == core.world else ""
			if component.requesters.get(key) != actual or actual.is_empty(): return fail("Actual restored ITEM requester identity differs.")
			requesters[key] = requester
	if requesters.size() != component.requesters.size(): return fail("Required native ITEM requester is missing.")
	var content: int = a.definitions.content_ticket()
	var combat := {}
	for key in component.condition.combat_requests:
		var retained: Dictionary = Context.rebind(component.condition.combat_requests[key],Context.SCOPE,ticket.scope,0,content)
		var requester: Object = requesters.get(retained.custody+":"+retained.request.context)
		if not is_instance_valid(requester): return fail("Native condition requester is missing.")
		retained.requester = weakref(requester)
		combat[key] = retained
	# Callback-free hydration. No equip, protection delivery, resource consumption,
	# feedback, break cleanup or retirement action can run inside this section.
	a.equipment._actors = Context.rebind(component.equipment.actors,Context.SCOPE,ticket.scope,0,content)
	a.equipment._receipts = Context.rebind(component.equipment.receipts,Context.SCOPE,ticket.scope,0,content)
	a.condition._receipts = Context.rebind(component.condition.receipts,Context.SCOPE,ticket.scope,0,content)
	a.condition._episodes = component.condition.episodes.duplicate(true)
	a.condition._profiles = component.condition.profiles.duplicate(true)
	a.condition._retired = component.condition.retired.duplicate(true)
	a.condition._outcomes = component.condition.outcomes.duplicate(true)
	a.condition._combat_requests = combat
	a.outdoor.hydrate(component.get("outdoor",{}),core.calendar.committed_ms(ticket.scope))
	return {"ok":true,"equipment_actors":a.equipment._actors.size(),"condition_receipts":a.condition._receipts.size(),"derived_protection_pending":true}

func _condition(c: Dictionary, records: Dictionary, p: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	for key in c.retired:
		var record: Variant = c.retired[key]
		if not record is Dictionary or not a.persistence._id(record.get("id"),"",p.counters) or a.collections._key(record.id) != key or records.has(key): return fail("Invalid retired condition identity.")
	for key in c.profiles:
		var profile: Dictionary = a.equipment.definition(c.profiles[key])
		if not profile.ok or profile.value.kind != "condition" or (not records.has(key) and not c.retired.has(key)): return fail("Invalid retained condition selection.")
	for key in c.receipts:
		var receipt: Variant = c.receipts[key]
		if not receipt is Dictionary or receipt.get("complete") != true or not receipt.get("input") is Dictionary or not receipt.get("event") is Dictionary or not receipt.get("outcome") is Dictionary: return fail("Malformed condition receipt.")
		for phase in ["payload","protected","bindings","cleanup","breaks","feedback","retirement"]:
			if receipt.get(phase+"_done") != true: return fail("Unfinished condition phase.")
		var input: Dictionary = receipt.input
		var event: Dictionary = receipt.event
		if input.get("session") != Context.SCOPE or event.get("session") != Context.SCOPE or event.get("request") != input or event.get("operation") != key or event.get("contract") != "item-condition-v1" or not input.get("id") is Dictionary: return fail("Condition receipt identity mismatch.")
		var item_key: String = a.collections._key(input.id)
		if not records.has(item_key) and not c.retired.has(item_key): return fail("Condition source identity missing.")
		if c.outcomes.get(a.condition._outcome_key(input)) != key: return fail("Condition outcome index mismatch.")
		if not event.get("before") is Dictionary or not event.get("after") is Dictionary or event.before.get("id") != input.id or event.after.get("id") != input.id: return fail("Condition source attribution differs.")
		var read: Dictionary = a.equipment.definition(event.get("profile_id",""))
		if not read.ok or not N.equal_input(read.value,event.get("profile")): return fail("Condition policy differs.")
		var old: Dictionary = event.before
		var next: Dictionary = event.after
		var old_valid: Dictionary = a.persistence._record(old,p)
		var next_valid: Dictionary = a.persistence._record(next,p)
		if not old_valid.ok or not next_valid.ok: return fail("Malformed historical condition source record.")
		if not N.integer(input.get("amount"),0,2147483647) or not N.integer(old.get("condition"),0,2147483647) or not N.integer(next.get("condition"),0,2147483647): return fail("Invalid condition arithmetic.")
		match input.get("action"):
			"wear":
				if next.condition != maxi(0,old.condition-input.amount): return fail("Retained wear arithmetic differs.")
			"repair":
				if next.condition != mini(old.maximum_condition,old.condition+input.amount): return fail("Retained repair arithmetic differs.")
			"maximum":
				if next.maximum_condition != input.amount or next.condition != mini(old.condition,input.amount): return fail("Retained maximum condition differs.")
			"charge":
				var resource: String = read.value.charge
				if resource.is_empty() or next.state.resources.get(resource) != old.state.resources.get(resource,-1)-input.amount: return fail("Retained charge arithmetic differs.")
			"profile":
				if next.state.provenance.get("condition-profile") != input.profile: return fail("Retained profile selection differs.")
			_: return fail("Unknown condition action.")
	for key in c.outcomes:
		if not c.receipts.has(c.outcomes[key]) or a.condition._outcome_key(c.receipts[c.outcomes[key]].input) != key: return fail("Orphan condition outcome.")
	for key in c.episodes:
		var episode: Variant = c.episodes[key]
		if not episode is Dictionary or episode.get("complete") != true or not N.integer(episode.get("number"),1,2147483647) or not c.receipts.has(episode.get("operation")): return fail("Unfinished condition episode.")
	for retained in c.combat_requests.values():
		if not retained is Dictionary or retained.size() != 3 or not retained.get("intent") is Dictionary or not retained.get("request") is Dictionary or not retained.get("custody") is String: return fail("Malformed retained combat wear translation.")
	return {"ok":true}

extends RefCounted
## A single durable dose belongs to this possession. The short reservation
## bridges MAGIC admission and COMBAT acknowledging the ITEM mutation.
const Data = preload("res://scripts/data/item_collections.gd")
const Enemy = preload("res://scripts/data/enemy_archetypes.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _owner: WeakRef
var pending := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func locked(id: Variant) -> bool: return not pending.is_empty() and pending.request.weapon.id == id

func _equipped(actor: String, slot: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var state: Dictionary = a.equipment._actors.get(actor,{})
	if state.is_empty() or a.equipment._pending.has(actor) or a.condition.pending(actor): return {}
	var key: String = a._id_key(slot.id)
	if state.items.get(key) != slot or slot.hand_role not in ["weapon","two-handed"]: return {}
	var item: Dictionary = a._possessions.get(key,{})
	if item.get("kind") != "weapon" or item.id != slot.id or not item.state.equipped or item.condition <= 0: return {}
	if item.quantity != 1 or item.id.category != "item" or item.custody.get("container") != state.inventory or item.custody.context != state.context: return {}
	return item

func starting_weapon(owner: Object, work: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if owner != a._core.get_ref().enemies or not owner.coating_current(work): return a.fail("Stale weapon assignment.")
	var state: Dictionary = a.equipment._actors.get(work.actor,{})
	if state.is_empty(): return {"ok":true,"weapon":{}}
	if state.inventory != work.inventory or state.layout != work.loadout.equipment_layout: return a.fail("Wrong starting inventory.")
	var layout: Dictionary = a.equipment.definition(state.layout)
	if not layout.ok: return layout
	for slot: Dictionary in state.items.values():
		if slot.hand_role not in ["weapon","two-handed"] or layout.value.slots[slot.slot].hand != "right": continue
		var item := _equipped(work.actor,slot)
		if item.is_empty() or not work.gear.values().any(func(g): return g.get("equipped",false) and g.id == item.id): return a.fail("Required starting weapon changed.")
		return {"ok":true,"weapon":{"id":item.id.duplicate(),"slot":slot.slot,"revision":item.revision,"equipment_revision":state.revision}}
	return {"ok":true,"weapon":{}}

## Lock the selected outcome, not the old odds, pool positions or the former
## wielder. Changing the definition of the selected exposure is incompatible.
func _dose(item: Dictionary, policy: String, effect: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var bound: Dictionary = a.definitions.query(Enemy.DOMAIN,"catalog",policy)
	if not bound.ok or bound.record.value.kind != "coating": return {}
	var p: Dictionary = bound.record.value
	if effect not in p.pool: return {}
	var model: Dictionary = a._core.get_ref().conditions.model(effect)
	if not model.ok or not Enemy.Contacts.weapon_model(model.value): return {}
	var signature := Hash.digest_plain([item.id,item.profile,policy,p.trigger,p.consume,effect,model.value])
	return {"policy":policy,"effect":effect,"trigger":p.trigger,"consume":p.consume,"signature":signature}

func compatible(item: Dictionary) -> bool:
	if not Data.coating_shape(item): return false
	var dose: Dictionary = item.state.coating
	return dose == _dose(item,dose.policy,dose.effect)

## No change to membership, ordering, equipped slots or protection. Invalidate
## the same possession and container views as an in-place condition edit.
func _write(item: Dictionary, dose: Dictionary) -> void:
	var a: RefCounted = _owner.get_ref()
	if dose.is_empty(): item.state.erase("coating")
	else: item.state["coating"] = dose
	item.revision += 1
	a.collections._containers[a._id_key(item.custody.container)].revision += 1
	a.collections._serial += 1
	# Removing the validated extension cannot add an unsupported source.
	# Like fuel use, carry forward only an existing, current proof.
	if dose.is_empty() and a._ordinary_proof.get("revision") == a._serial and a.ordinary_encounter_record(item):
		a._ordinary_proof.revision += 1
	else:
		a._ordinary_proof.clear()
	a._serial += 1

func attach(owner: Object, work: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var current := starting_weapon(owner,work)
	if not current.ok: return current
	var roll: Dictionary = work.coating
	if not a._operation.is_empty() or not pending.is_empty() or current.weapon.is_empty(): return a.fail("Initial weapon unavailable.")
	var item: Dictionary = a._possessions[a._id_key(current.weapon.id)]
	var dose := _dose(item,roll.policy,roll.effect)
	if dose.is_empty() or item.state.quest or item.state.summoned or item.state.expiry != 0: return a.fail("Unsupported weapon coating.")
	if item.state.has("coating"):
		if current.weapon == roll.weapon.merged({"revision":roll.weapon.revision+1},true) and item.state.coating == dose: return {"ok":true}
		return a.fail("Conflicting initial coating.")
	if current.weapon != roll.weapon or not owner.coating_current(work): return a.fail("Starting weapon changed.")
	_write(item,dose)
	return {"ok":true}

func _original(r: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var state: Dictionary = a.equipment._actors.get(r.actor,{})
	var weapon: Dictionary = r.weapon
	if state.get("revision") != weapon.equipment_revision or r.source.get("equipment_revision") != weapon.equipment_revision or r.source.get("id") != weapon.id: return {}
	var slot: Dictionary = state.items.get(a._id_key(weapon.id),{})
	if slot.get("slot") != weapon.slot: return {}
	var item := _equipped(r.actor,slot)
	if item.is_empty() or item.revision != weapon.revision or item.state.get("coating") != weapon.coating: return {}
	return item

func reserve(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner != c.physical or not owner.effect_request_current(c.conditions,r) or r.session != a._scope or not a._operation.is_empty(): return a.fail("Unissued weapon payload.")
	if not pending.is_empty(): return {"ok":true} if pending.request == r else a.fail("Previous dose still pending.")
	var item := _original(r)
	if item.is_empty() or not compatible(item): return a.fail("Weapon dose changed.")
	pending = {"request":r.duplicate(true),"settled":false}
	return {"ok":true}

func settle(owner: Object, r: Dictionary, outcome: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner != c.physical or not owner.effect_request_current(c.conditions,r) or pending.get("request") != r: return a.fail("Unissued dose settlement.")
	if not c.conditions.contacts.admitted(r,outcome): return a.fail("Missing exposure decision.")
	if not pending.settled:
		var item := _original(r)
		if item.is_empty() or not a._operation.is_empty(): return a.fail("Original dose unavailable.")
		pending.spent = item.state.coating.consume == "attempt" or outcome.kind == "applied"
		if pending.spent: _write(item,{})
		pending.settled = true
	return {"ok":true,"spent":pending.spent}

func acknowledge(owner: Object, r: Dictionary) -> bool:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if owner != c.physical or not owner.effect_request_current(c.conditions,r) or pending.get("request") != r or not pending.settled: return false
	pending.clear()
	return true

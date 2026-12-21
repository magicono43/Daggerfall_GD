extends RefCounted
## Synchronous ITEM actions. A picker holds detached choices, never a split,
## reservation or receipt. At commit both ends are reread under the ITEM lock.
static func perform(a: RefCounted, owner: Object, target: Dictionary, source: Dictionary, shell: RefCounted) -> Dictionary:
	var core: RefCounted = a._core.get_ref()
	if target.get("binding") != core.interactions.player_inventory_binding() or target.get("content") != a.definitions.content_ticket():
		return a.fail("Select a current item.","stale_item")
	if target.get("burn_revision",a.quick_revision()) != a.quick_revision():
		return a.fail("The selected item changed.","stale_item")
	var oil: bool = source.kind == "oil"
	if oil and source.state.contents.volume == 0: return a.fail("The bottle is empty.","empty_bottle")
	if oil and not target.has("lantern"): return _choices(a,owner,target,source)
	var request := {"session":target.session,"context":target.context,"actor":target.actor,"id":source.id,
		"action":"refuel" if oil else "light","request":target.get("request","")}
	if not a.Data.Paths.valid_id(request.request): return a.fail("Select a current item.","invalid_request")
	var destination := {}
	if oil:
		var checked := _destination(a,owner,target)
		if not checked.ok: return checked
		destination = checked.record
	if a.collections._busy or not a._begin(request): return a.fail("Finish the current action.","busy")
	var serial: int = a._serial
	var admission: Variant = owner.collection_revision()
	var guard := func() -> Dictionary:
		if not a.use_current(owner,target) or a._serial != serial or core.busy() or core._save_capture or core.interactions.player_inventory_binding() != target.binding or a.definitions.content_ticket() != target.content:
			return a.fail("The selected item changed.","stale_item")
		if shell != null and not shell.inventory_use_current(target): return a.fail("Select a current item.","stale_ui")
		if owner.collection_revision() != admission: return a.fail("The inventory changed.","stale_admission")
		return {"ok":true}
	var result := _plan(a,owner,request,source,destination,guard)
	return a._end(result)

static func _choices(a: RefCounted, owner: Object, target: Dictionary, source: Dictionary) -> Dictionary:
	var rows := []
	var collection: String = a._id_key(target.inventory)
	# Iterate the admitted numeric index once. Do not copy the rest of the pack.
	for key: String in a.collections._ordered.get(collection,[]):
		var r: Dictionary = a._possessions[key]
		if r.kind != "light": continue
		var policy: Dictionary = a.definition(r.profile).record.value.special
		if policy.refuel.is_empty(): continue
		if not a.special_record(r) or not a.collections.access(owner,target,r).ok or a.utility.identification_pending(r.id):
			return a.fail("A carried lantern is inaccessible.","inaccessible")
		rows.append({"id":r.id.duplicate(),"item_revision":r.revision,"name":a.utility.disclosure(r).name,
			"capacity":int(policy.fuel),"fuel":r.state.resources.fuel,"active":r.state.resources.lit == 1,
			"compatible":policy.refuel == source.profile})
	if rows.is_empty(): return a.fail("You are not carrying a lantern.","no_lantern")
	return {"ok":true,"kind":"choose_lantern","rows":rows,"volume":source.state.contents.volume,
		"revision":a.quick_revision(),"serial":a.inventory_revision(),"binding":target.binding}

static func _destination(a: RefCounted, owner: Object, target: Dictionary) -> Dictionary:
	var selected: Variant = target.lantern
	if not selected is Dictionary or not selected.get("id") is Dictionary or not selected.get("item_revision") is int or not selected.get("serial") is int or not selected.get("revision") is int:
		return a.fail("Select a lantern.","invalid_selection")
	if selected.item_revision < 1 or selected.revision != a.quick_revision() or selected.serial < selected.revision or selected.serial > a.inventory_revision():
		return a.fail("The selected item changed.","stale_item")
	var request := target.duplicate(true)
	request.erase("lantern")
	request.id = selected.id.duplicate()
	request.item_revision = selected.item_revision
	request.use_action = "light"
	# The epoch advances on any non-burn change, including a switch away and
	# back. Only the still-burning target may absorb the intervening ticks.
	if a.light.active == a._id_key(request.id):
		var ticks: int = a.inventory_revision()-selected.serial
		if request.item_revision > 9223372036854775807-ticks: return a.fail("Select a lantern.","invalid_selection")
		request.item_revision += ticks
	var checked: Dictionary = a.resolve_use(owner,request,"light")
	if not checked.ok: return checked
	if checked.record.kind != "light" or checked.record.quantity != 1:
		return a.fail("That light cannot use this oil.","incompatible_oil")
	return checked

static func _plan(a: RefCounted, owner: Object, request: Dictionary, source: Dictionary, destination: Dictionary, guard: Callable) -> Dictionary:
	var collections: RefCounted = a.collections
	var key: String = a._id_key(source.id)
	var plan := {}
	var categories := []
	var policy: Dictionary = a.definition(source.profile).record.value.special
	var result := {}
	var unit: Dictionary = source.duplicate(true)
	var check: Dictionary = collections._state_check(owner,request,source,request.action)
	if not check.ok: return check
	if destination.is_empty():
		var on: bool = a.light.active != key
		if on:
			if unit.state.resources.fuel == 0: return a.fail("This light is empty.","empty_light")
			var water: Dictionary = a.light._water(policy)
			if not water.ok or water.submerged: return a.fail("You cannot light that here.","submerged")
			if not a.light.active.is_empty():
				var prior: Dictionary = a._possessions[a.light.active].duplicate(true)
				if prior.custody != source.custody or not collections.access(owner,request,prior).ok:
					return a.fail("The burning light has moved.","stale_item")
				prior.state.resources.lit = 0
				prior.revision += 1
				plan[a.light.active] = prior
		unit.state.resources.lit = int(on)
		result = {"kind":"lit" if on else "doused","name":a.utility.disclosure(source).name}
	else:
		var lamp: Dictionary = a.definition(destination.profile).record.value.special
		if lamp.refuel != source.profile or source.state.contents.substance != policy.substance:
			return a.fail("That lantern cannot use this oil.","incompatible_oil")
		var room := int(lamp.fuel)-int(destination.state.resources.fuel)
		var amount := mini(room,int(source.state.contents.volume))
		if amount <= 0: return a.fail("That lantern is full.","full")
		var updated: Dictionary = destination.duplicate(true)
		updated.state.resources.fuel += amount
		updated.revision += 1
		plan[a._id_key(updated.id)] = updated
		unit.state.contents.volume -= amount
		result = {"kind":"refuelled","amount":amount,"remaining":unit.state.contents.volume,
			"capacity":int(policy.volume),"retained":policy.empty == "retain","name":a.utility.disclosure(destination).name}
	var discard: bool = result.get("remaining",-1) == 0 and policy.get("empty") == "consume"
	if source.quantity > 1:
		if not check.eligible or (check.cap > 0 and source.quantity > check.cap): return collections.failure("unsupported_split")
		var rest := source.duplicate(true)
		rest.quantity -= 1
		rest.revision += 1
		plan[key] = rest
		# A consumed unit has no surviving identity to allocate.
		if not discard:
			unit.id = {"category":source.id.category,"number":"pending-0"}
			categories.append(source.id.category)
			unit.quantity = 1
			unit.revision = 1
			plan[a._id_key(unit.id)] = unit
	else:
		unit.revision += 1
		plan[key] = {} if discard else unit
	for record: Dictionary in plan.values():
		if not record.is_empty() and not a.special_record(record): return collections.failure("invalid_state")
	var committed: Dictionary = collections._commit(owner,request,plan,categories,request.action,Callable(),guard)
	if not committed.ok: return committed
	if result.kind == "lit": a.light._index(a._id_key(unit.id),policy)
	result.ok = true
	result.committed = true
	result.id = source.id.duplicate() if discard else unit.id.duplicate()
	if not destination.is_empty(): result.lantern = destination.id.duplicate()
	return result

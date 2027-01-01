extends RefCounted
## ITEM owns one last-deposit clock per exterior ground container. WORLD
## keeps the original placement. Index by deadline then stable pile ID, so
## equal deadlines have the same order across reconstruction and visit reset.
const Calendar = preload("res://scripts/time/calendar.gd")
const Policies = preload("res://scripts/data/item_collections.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
var _owner: WeakRef
var _clocks := {}
var _heap: Array[String] = []
var _slots := {}
var _deferred := {} # Only while MOVE still owes a committed delivery.
var _holds := {} # Live, explicit owner obligations. No unsupported native claims.
var revision := 0

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func _core() -> RefCounted: return _owner.get_ref()._core.get_ref()
func _now() -> int: return _core().calendar.committed_ms(_owner.get_ref()._scope)
func has_clock(id: String) -> bool: return _clocks.has(id)
func deferred(id: String) -> bool: return _deferred.has(id)
func _fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"outdoor_drop","reason":reason}

func retire() -> void:
	_clocks.clear()
	_heap.clear()
	_slots.clear()
	_deferred.clear()
	_holds.clear()
	revision = 0

static func timestamp(value: Variant) -> bool:
	return IDs.valid(value,true) and (value.length() < 19 or (value.length() == 19 and value <= str(Calendar.MAX)))

static func representable(now: int, duration: int) -> bool:
	return now >= 0 and duration > 0 and now < Calendar.MAX-duration

func policy() -> Dictionary:
	var read: Dictionary = _owner.get_ref().definitions.query(Policies.DOMAIN,"policies",Policies.OUTDOOR)
	if not read.ok: return {}
	var v: Dictionary = read.record.value
	return {"id":Policies.OUTDOOR,"lifetime_ms":int(v.lifetime_ms),"protection":v.protection}

func deadline(id: String) -> int:
	var clock: Dictionary = _clocks[id]
	return clock.last_ms + clock.policy.lifetime_ms

func next_due() -> int:
	return Calendar.MAX if _heap.is_empty() else deadline(_heap[0])

func _earlier(a: String, b: String) -> bool:
	var left := deadline(a)
	var right := deadline(b)
	return left < right or (left == right and a < b)

func _swap(i: int, j: int) -> void:
	var id := _heap[i]
	_heap[i] = _heap[j]
	_heap[j] = id
	_slots[_heap[i]] = i
	_slots[id] = j

func _repair(i: int) -> void:
	while i > 0 and _earlier(_heap[i],_heap[(i-1)/2]):
		_swap(i,(i-1)/2)
		i = (i-1)/2
	while 2*i+1 < _heap.size():
		var child := 2*i+1
		if child+1 < _heap.size() and _earlier(_heap[child+1],_heap[child]): child += 1
		if not _earlier(_heap[child],_heap[i]): break
		_swap(i,child)
		i = child

func _schedule(id: String) -> void:
	if not _slots.has(id):
		_slots[id] = _heap.size()
		_heap.append(id)
	_repair(_slots[id])
	revision += 1

func _unschedule(id: String) -> void:
	if not _slots.has(id): return
	var index: int = _slots[id]
	_swap(index,_heap.size()-1)
	_heap.pop_back()
	_slots.erase(id)
	if index < _heap.size(): _repair(index)
	revision += 1

func release_pile(id: String) -> void:
	_unschedule(id)
	_clocks.erase(id)
	_deferred.erase(id)

func accessible(id: String) -> bool:
	if not has_clock(id) or deferred(id): return false
	var calendar: RefCounted = _core().calendar
	var now := _now()
	return now >= 0 and not calendar.committing() and not calendar.pending() and (not _slots.has(id) or deadline(id) > now)

func held(key: String) -> bool: return _holds.has(key)

## Called after the final pure MOVE guard, before allocating split identities.
## The plan has already established a positive, non-self transfer. Its
## destination survives even when every incoming identity is merged away.
func prepare(request: Dictionary) -> Dictionary:
	if request.get("action") not in ["transfer","transfer_coins"]: return {"ok":true}
	var a: RefCounted = _owner.get_ref()
	var c := _core()
	var piles: RefCounted = c.world.piles
	var source: String = request.context
	var container: Dictionary = request.destination
	var dest: Dictionary = a.collections._containers.get(a.collections._key(container),{})
	var id: String = dest.get("context","")
	var fresh: bool = piles.requires_guard(request)
	var outside: bool = fresh and c.world.outdoors() and c.world.spatial.active()
	var existing: bool = piles.records.get(id,{}).has("dropped_at_ms")
	if not outside and not existing: return {"ok":true}
	var state: Dictionary = c.world._state
	if dest.get("owner") != id or request.session != a._scope or state.layout != _exterior(state) or source != c.player_actor or request.quantity <= 0:
		return _fail("Current exterior drop destination required.")
	if c.calendar.committing() or c.calendar.pending() or c.world._scope != a._scope:
		return _fail("Settle current TIME work before outdoor commitment.")
	var now := _now()
	var rule := policy()
	if rule.is_empty() or not representable(now,rule.lifetime_ms):
		return _fail("Outdoor deposit deadline is outside the supported game clock.")
	var clock := {"site":state.location,"layout":state.layout,"container":container.duplicate(),"policy":rule,"last_ms":now}
	if existing:
		var previous: Dictionary = _clocks.get(id,{})
		if c.interactions._lease.get("remote",{}).get("context") != id or previous.is_empty() or not accessible(id) or previous.last_ms > now or previous.merged({"last_ms":now},true) != clock or piles.records[id].container != container:
			return _fail("Outdoor drop clock or custody changed.")
	elif piles._work.id != id or _clocks.has(id):
		return _fail("Fresh outdoor pile identity required.")
	return {"ok":true,"id":id,"clock":clock}

func publish(plan: Dictionary) -> void:
	if not plan.has("clock"): return
	_clocks[plan.id] = plan.clock
	_schedule(plan.id)

## QUEST disposition can remove the final protection while unloaded.
func protection_released(id: String) -> void:
	if not _clocks.has(id): return
	var c := _core()
	c.interactions.invalidate_pile(id)
	c.world.piles.collect_one(id)
	if not _clocks.has(id) or deadline(id)>_now(): return
	var result := _settle(id)
	if not result.ok and _clocks.has(id) and not _slots.has(id): _schedule(id)

## A protected survivor can lose its last policy protection on partial
## pickup. Empty leased piles may accept a fresh positive deposit until close.
func move_released(id: String) -> Dictionary:
	if not _clocks.has(id): return {"ok":true}
	var a: RefCounted = _owner.get_ref()
	var key: String = a.collections._key(_clocks[id].container)
	if a.collections._members[key].is_empty(): _unschedule(id)
	if deadline(id) <= _now() and not _slots.has(id):
		return _settle(id)
	return {"ok":true}

func _protected(record: Dictionary, rule: Dictionary) -> bool:
	return record.state.quest or not record.state.bindings.is_empty() or (rule.protection == "stacked" and record.quantity > 1)

## Only WORLD can present a current explicit obligation for an actual
## possession. Full QUEST/property integration and persistence remain gated.
func set_hold(owner: Object, scope: String, id: String, item: Dictionary, item_revision: int, claim: String, enable: bool) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c := _core()
	if owner != c.world or scope != a._scope or not c.snapshot().ready or c.busy() or not _clocks.has(id) or not accessible(id) or not Policies.Paths.valid_id(claim) or not a._operation.is_empty():
		return _fail("Current WORLD protection owner and pile required.")
	var key: String = a.collections._key(item)
	var r: Dictionary = a._possessions.get(key,{})
	if c.health_effects.potions.reserved(item) or r.get("id") != item or r.revision != item_revision or r.state.summoned or r.custody.owner != id or r.custody.get("container") != _clocks[id].container or _holds.get(key,{}).has(claim) == enable:
		return _fail("Current protected item and matching claim required.")
	if enable:
		if not _holds.has(key): _holds[key] = {}
		_holds[key][claim] = true
	else:
		_holds[key].erase(claim)
		if _holds[key].is_empty(): _holds.erase(key)
	a._serial += 1
	if not enable and deadline(id) <= _now():
		var result := _settle(id)
		if not result.ok:
			if not _holds.has(key): _holds[key] = {}
			_holds[key][claim] = true
		return result
	return {"ok":true}

func capture_ready() -> bool:
	return _deferred.is_empty() and _holds.is_empty() and (_heap.is_empty() or next_due() > _now())

func expire(packet: Dictionary) -> Dictionary:
	var c := _core()
	if not c.timed_effects.calendar_facade.outdoor_current(packet) or _now() != packet.timestamp:
		return _fail("Current TIME outdoor dispatch required.")
	# The endpoint notification may already have retired a last item.
	if _heap.is_empty() or next_due() != packet.timestamp: return {"ok":true}
	return _settle(_heap[0])

func _exterior(world: Dictionary) -> String:
	if world.has("traversal"): return world.traversal.get("exterior","")
	return world.get("layout","") if world.get("area",{}).get("kind")=="exterior" else ""

# A generated dungeon can be occupied long after leaving the original
# exterior. Older records carry the route instead of an explicit address.
func _host(world: Dictionary, pile: Dictionary) -> String:
	if pile.has("exterior"): return pile.exterior.host
	if world.get("traversal",{}).has("site"):
		return _core().world.routes().saved_home(world).get("route",{}).get("site","")
	return world.get("area",{}).get("parent_site",world.get("location",""))

# Check the live two-way binding before releasing physical support. Also
# used at expiry, when the host may no longer be resident.
func check_binding(id: String) -> Dictionary:
	if not _clocks.has(id): return _fail("Missing outdoor clock.")
	var a: RefCounted = _owner.get_ref()
	var c := _core()
	var clock: Dictionary = _clocks[id]
	var world: Dictionary = c.world._state
	var pile: Dictionary = c.world.piles.records.get(id,{})
	var key: String = a.collections._key(clock.container)
	var collection: Dictionary = a.collections._containers.get(key,{})
	var binding: Dictionary = a._contexts.get(c.world.get_instance_id(),{})
	if c.world._scope != a._scope or pile.get("id") != id or collection.get("id") != clock.container or not binding.get("contexts",{}).has(id) or binding.owner.get_ref() != c.world:
		return _fail("Current WORLD pile binding required.")
	if pile.get("container") != clock.container or pile.get("layout") != clock.layout or _host(world,pile) != clock.site or _exterior(world) != clock.layout or collection.get("owner") != id or collection.get("context") != id or not a.collections._members.has(key):
		return _fail("Missing required outdoor custody or scope.")
	if pile.get("dropped_at_ms",-1) < 0 or pile.dropped_at_ms > clock.last_ms or clock.last_ms > _now():
		return _fail("Invalid outdoor chronology.")
	var members: Dictionary = a.collections._members[key]
	if not a.collections._ordered.has(key) or a.collections._ordered[key].size() != members.size():
		return _fail("Outdoor collection order is incomplete.")
	for unit: String in members:
		var r: Dictionary = a._possessions.get(unit,{})
		if r.get("custody") != {"owner":id,"context":id,"container":clock.container} or a.collections._key(r.id) != unit:
			return _fail("Outdoor ITEM membership changed.")
	return {"ok":true}

func _settle(id: String) -> Dictionary:
	var checked := check_binding(id)
	if not checked.ok: return checked
	var a: RefCounted = _owner.get_ref()
	var c := _core()
	var world: Dictionary = c.world._state
	if not world.claims.is_empty() or not world.ownership.claims.is_empty() or not a.visit_custody._staged.is_empty():
		return _fail("Resolve required WORLD claims or visit work before expiry.")
	var clock: Dictionary = _clocks[id]
	var key: String = a.collections._key(clock.container)
	var collection: Dictionary = a.collections._containers[key]
	var members: Dictionary = a.collections._members[key]
	var removed := {}
	var intrinsic := false
	for unit: String in members:
		var r: Dictionary = a._possessions[unit]
		if held(unit) or _protected(r,clock.policy): continue
		if r.state.equipped or a.light.active == unit or not a.condition.mutation_status({},r).ok or a.coatings.locked(r.id) or a.utility.identification_pending(r.id) or a._using.get("target",{}).get("id") == r.id or (not a.ordinary_encounter_record(r) and not a.utility.qualified_record(r)):
			return _fail("Required item owner must settle before outdoor removal.")
		intrinsic = intrinsic or r.state.summoned
		removed[unit] = true
	if c.interactions.pile_pending(id):
		_unschedule(id)
		_deferred[id] = true
		c.interactions.invalidate_pile(id)
		return {"ok":true}
	if not a._operation.is_empty() or a.collections._busy: return _fail("Finish the current ITEM mutation before expiry.")
	_unschedule(id)
	_deferred.erase(id)
	if not removed.is_empty():
		for unit: String in removed:
			members.erase(unit)
			a._possessions.erase(unit)
			a.utility.retire_identity(unit)
			a.condition._profiles.erase(unit)
			a.condition._episodes.erase(unit)
		a.collections._ordered[key] = a.collections._ordered[key].filter(func(unit): return not removed.has(unit))
		collection.revision += 1
		a.collections._serial += 1
		a._ordinary_proof.clear()
		if not intrinsic and a.utility._expiry_cache.serial == a._serial: a.utility._expiry_cache.serial += 1
		a._serial += 1
		c.interactions.invalidate_pile(id)
	if members.is_empty(): c.world.piles.collect_one(id)
	return {"ok":true}

## Only current facts cross SAVE. Decimal strings follow base/time and
## avoid the JSON integer limit. No derived deadlines, index or leases.
func snapshot() -> Dictionary:
	var clocks := _clocks.duplicate(true)
	for clock: Dictionary in clocks.values(): clock.last_ms = str(clock.last_ms)
	return clocks

func validate(clocks: Variant) -> Dictionary:
	if not clocks is Dictionary: return _fail("Outdoor clocks must be keyed by pile.")
	if clocks.is_empty(): return {"ok":true}
	var rule := policy()
	var seen := {}
	for id in clocks:
		var clock: Variant = clocks[id]
		if not id is String or not clock is Dictionary or clock.size() != 5 or not clock.get("site") is String or not clock.get("layout") is String or not timestamp(clock.get("last_ms")):
			return _fail("Exact outdoor identity and decimal deposit timestamp required.")
		var container: Variant = clock.get("container")
		if not container is Dictionary or container.size() != 2 or container.get("category") != "container" or not IDs.valid(container.get("number")) or seen.has(container.number):
			return _fail("Outdoor clock requires a unique container.")
		seen[container.number] = true
		if rule.is_empty() or not clock.get("policy") is Dictionary or rule != clock.policy or not representable(int(clock.last_ms),rule.lifetime_ms):
			return _fail("Outdoor drop policy changed or deadline cannot be represented.")
	return {"ok":true}

func validate_links(world: Dictionary, item: Dictionary, time: Dictionary) -> Dictionary:
	var clocks: Variant = item.get("native",{}).get("outdoor",{})
	var checked := validate(clocks)
	if not checked.ok: return checked
	var counts := {}
	for pile: Dictionary in world.get("piles",{}).get("records",{}).values():
		if not pile.has("dropped_at_ms"): continue
		var clock: Dictionary = clocks.get(pile.id,{})
		if clock.is_empty() or clock.container != pile.container or clock.layout != pile.layout or clock.site != _host(world,pile) or clock.layout != _exterior(world):
			return _fail("Outdoor clock lacks its original exterior placement and container.")
		if not timestamp(time.get("timestamp")) or not timestamp(pile.dropped_at_ms) or int(pile.dropped_at_ms) > int(clock.last_ms) or int(clock.last_ms) > int(time.timestamp):
			return _fail("Outdoor chronology disagrees with saved TIME.")
		var source: Variant = item.get("source_context",{}).get(pile.id+":"+pile.id,{}).get("instant")
		if int(time.timestamp) > 9007199254740991:
			if not source is String or source != time.timestamp: return _fail("Exact outdoor requester timestamp required.")
		elif not Policies.N.integer(source,0,9007199254740991) or int(source) != int(time.timestamp):
			return _fail("Outdoor requester clock disagrees with saved TIME.")
		counts[pile.id] = 0
	if counts.size() != clocks.size(): return _fail("Orphan outdoor clock.")
	if counts.is_empty(): return {"ok":true}
	var now := int(time.timestamp)
	for r: Dictionary in item.possessions:
		var id: String = r.custody.owner
		if not counts.has(id): continue
		var clock: Dictionary = clocks[id]
		if r.custody.context != id or r.custody.get("container") != clock.container or r.state.quest or not r.state.bindings.is_empty() or (r.state.summoned and r.state.expiry <= now):
			return _fail("Outdoor possession has missing custody or intrinsic expiry.")
		if int(clock.last_ms)+int(clock.policy.lifetime_ms) <= now and not _protected(r,clock.policy):
			return _fail("Unsettled outdoor expiry cannot be restored.")
		counts[id] += 1
	for count: int in counts.values():
		if count == 0: return _fail("Empty outdoor pile cannot be restored.")
	return {"ok":true}

func hydrate(clocks: Dictionary, now: int) -> void:
	retire()
	_clocks = clocks.duplicate(true)
	for id: String in _clocks:
		var clock: Dictionary = _clocks[id]
		clock.last_ms = int(clock.last_ms)
		clock.policy.lifetime_ms = int(clock.policy.lifetime_ms)
		if deadline(id) > now: _schedule(id)

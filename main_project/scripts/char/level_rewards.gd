extends RefCounted
## CHAR-015. The queue and optional deferred draft live on the player.
## The active window ticket and its mandatory hold live only during allocation.
const Rule = preload("res://scripts/rule/progression.gd")
const F = preload("res://scripts/rule/actor_formulas.gd")
const HOLD := "char:level-reward"
var _owner: WeakRef
var windows: WeakRef
var _active := {}
var _serial := 0
var _busy := false

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"reason":reason}
func active() -> bool: return not _active.is_empty()
func owns(layer: String) -> bool: return active() and _active.layer == layer
func retire(scope: String) -> void:
	if _active.get("session") == scope: _release()

func _release() -> void:
	var hold: int = _active.hold
	_active = {}
	_owner.get_ref()._core.get_ref().gates.release(hold,HOLD)

func _remaining(draft: Dictionary) -> int:
	var remaining: int = draft.pool
	for id in draft.start: remaining -= draft.working[id]-draft.start[id]
	return remaining

## Only an exact in-progress ITEM use can append a book. There are no
## callbacks between retiring that possession and publishing the claim.
func consume_book(owner: Object, actor: String, key: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var items: RefCounted = c.items
	var use: Dictionary = items._using
	if owner!=items.enchantments or _busy or active() or actor!=c.player_actor or use.is_empty() or not items.use_current(use.owner.get_ref(),use.target): return fail("Current book use required.")
	var item: Dictionary = items._possessions.get(key,{})
	var power: Dictionary = owner.artifact(item,"oghma")
	if power.is_empty() or not owner.can_use(item) or item.state.equipped or item.condition<=0 or use.target.actor!=actor or item.id!=use.target.id or item.revision!=use.target.item_revision or item.custody.container!=use.target.inventory: return fail("The book is unavailable.")
	var begun: Dictionary = a._begin(use.target.session,{},actor)
	if not begun.ok: return begun
	var record: Dictionary = a._actors[actor].record
	if record.current.health<=0 or record.revision>=a.MAXIMUM: return a._end(fail("The reward is unavailable."))
	var claim := {"kind":"oghma","item":item.id.duplicate(),"profile":item.state.provenance.enchantment,"signature":item.state.provenance.power,"points":power.points}
	use.spent = true
	items.retire_used_unit(key)
	record.progression.pending.append(claim)
	record.revision += 1
	return a._end({"ok":true,"committed":true,"kind":"oghma"})

func valid_queue(p: Dictionary) -> bool:
	if not p.get("pending") is Array: return false
	var level: int = p.actual_level
	var books := {}
	var items: RefCounted = _owner.get_ref()._core.get_ref().items
	for claim in p.pending:
		if not claim is Dictionary: return false
		if claim.get("kind")=="level":
			level += 1
			if claim!={"kind":"level","level":level}: return false
			continue
		if claim.get("kind")!="oghma" or claim.size()!=5 or not items.collections._valid_id(claim.get("item"),"item") or books.has(claim.item.number) or not claim.get("profile") is String: return false
		var power: Dictionary = items.enchantments.profile(claim.profile)
		if not power.ok or power.signature!=claim.get("signature") or power.powers[0].trigger!="oghma" or claim.get("points")!=power.powers[0].points: return false
		books[claim.item.number] = true
	return level==p.earned_target

func valid_saved(p: Dictionary, hp: int, policy: Dictionary) -> bool:
	var d: Variant = p.get("draft")
	var r: Dictionary = policy.progression.reward
	if not d is Dictionary: return false
	if d.is_empty(): return true
	if not r.defer or p.pending.is_empty() or d.size() != 8 or d.get("claim") != p.pending[0]: return false
	var a: RefCounted = _owner.get_ref()
	if d.claim.kind=="oghma":
		if d.get("pool")!=d.claim.points or d.get("hp")!=0 or d.get("roll")!=0 or d.get("endurance")!=0 or d.get("gain")!=0: return false
	else:
		if not F.integer(d.get("pool"),int(r.pool_min),int(r.pool_max)) or not F.integer(d.get("hp"),hp,hp) or not F.integer(d.get("roll"),F.floor_ratio(hp,int(r.hp_divisor)),hp): return false
		if not F.integer(d.get("endurance"),int(policy.attributes.endurance.min),int(policy.attributes.endurance.max)) or not F.integer(d.get("gain"),1,1000000000): return false
		var growth: Dictionary = a._formula("char.growth",d.endurance)
		if not growth.ok or d.gain != Rule.gain(d.roll,growth.value,r): return false
	if not a._permanent(d.get("start"),policy.attributes) or not a._permanent(d.get("working"),policy.attributes): return false
	for id in d.start:
		if d.working[id] < d.start[id]: return false
	return _remaining(d) >= 0

func _blocked(c: RefCounted, scope: String, layer: String, hold := 0) -> bool:
	var owners := [] if layer.is_empty() else [layer]
	var exact := {}
	if hold:
		owners.append(HOLD)
		exact[HOLD] = hold
	for channel in ["simulation","input","save","admission"]:
		if c.gates.blocked_except_scoped(channel,owners,scope,exact): return true
	return false

## Only the vanilla checkpoint that CHAR actually ran for this settled
## sleep can open a pending reward in the presence of an enemy.
func rest_claim_due(scope: String) -> bool:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if not a._current_actor(scope,c.player_actor): return false
	var p: Dictionary = a._actors[c.player_actor].record.progression
	var reward: Dictionary = a._policy.value.progression.reward
	return reward.automatic and not reward.get("rest_requires_safety",false) \
		and p.policy.mode == "vanilla-ranked-v1" and not p.pending.is_empty() and p.draft.is_empty() \
		and p.pending[0].kind=="level" and c.rest.dismissing_sleep(scope,c.player_actor,p.last_advancement.instant)

func safety(scope: String, layer := "") -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var actor: String = c.player_actor
	if not a._current_actor(scope,actor) or c.busy() or not c.gates.ready or not c.gates.safe or c.snapshot().status != "alive": return fail("The character is unavailable.")
	if not layer.is_empty():
		var top: Dictionary = windows.get_ref().top()
		if top.get("id") != layer or top.get("scope") != scope or top.get("window") != "character-sheet": return fail("Open the Character Sheet to claim.")
	if _blocked(c,scope,layer): return fail("Finish the current action before claiming.")
	var v: Dictionary = a.encounter_capabilities(scope,actor)
	if not v.get("voluntary",false) or c.rest.active() or a._motion_custody.has(actor) or a.activity.pending.has(actor) or not c.timed_effects.capture_ready(): return fail("Finish the current action before claiming.")
	if rest_claim_due(scope): return {"ok":true}
	if not c.player_combat.rest_quiet() or not c.combat.rest_quiet() or not c.archery.rest_quiet() or not c.casting.rest_quiet(): return fail("Wait until combat and casting have ended.")
	if not c.rest.policy.has("safety"): return fail("Cannot check nearby threats.")
	var threat: Dictionary = c.sensing.rest_threat(scope,actor,c.rest.policy.safety)
	if not threat.ok or threat.blocked: return fail("Move away from enemies before claiming.")
	return {"ok":true}

func begin(scope: String, layer: String, expected_level: int) -> Dictionary:
	if _busy or active() or layer.is_empty(): return fail("A reward is already being processed.")
	_busy = true
	var result := _begin(scope,layer,expected_level)
	_busy = false
	return result

func _begin(scope: String, layer: String, expected_level: int) -> Dictionary:
	var safe := safety(scope,layer)
	if not safe.ok: return safe
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var actor: String = c.player_actor
	var begun: Dictionary = a._begin(scope,{},actor)
	if not begun.ok: return begun
	var record: Dictionary = a._actors[actor].record
	var p: Dictionary = record.progression
	if p.pending.is_empty() or p.pending[0].get("level",expected_level)!=expected_level or expected_level!=p.actual_level+1: return a._end(fail("That reward is no longer pending."))
	var career: Dictionary = a._career(record.career,record.choices)
	if not career.ok: return a._end(career)
	var r: Dictionary = a._policy.value.progression.reward
	var hold: int = c.gates.acquire_menu_pause(HOLD,scope,["save","admission"])
	if not a._fresh() or not c.gates.safe or _blocked(c,scope,layer,hold) or not a._current_actor(scope,actor) or windows.get_ref().top().get("id") != layer or not is_same(a._actors[actor].record,record):
		c.gates.release(hold,HOLD)
		return a._end(fail("The sheet changed while preparing this reward."))
	var prepared: bool = p.draft.is_empty()
	if prepared and p.pending[0].kind=="oghma":
		p.draft = {"claim":p.pending[0].duplicate(true),"pool":p.pending[0].points,"hp":0,"roll":0,"endurance":0,"gain":0,
			"start":record.attributes.duplicate(),"working":record.attributes.duplicate()}
		record.revision += 1
	elif prepared:
		var growth: int = a._actors[actor].derived.formulas.growth.value
		if record.base_health+Rule.gain(career.hp,growth,r) > a.MAXIMUM:
			c.gates.release(hold,HOLD)
			return a._end(fail("The selected growth formula exceeds supported health."))
		var source: Dictionary = c.randomness.source(scope,a,"progression")
		if not source.ok:
			c.gates.release(hold,HOLD)
			return a._end(fail("Progression randomness unavailable."))
		var low := F.floor_ratio(career.hp,int(r.hp_divisor))
		# Two non-yielding bounded PCG draws under the same scoped operation.
		var pool: Dictionary = source.source.bounded(int(r.pool_max)-int(r.pool_min)+1)
		var roll: Dictionary = source.source.bounded(int(career.hp)-low+1)
		if not pool.ok or not roll.ok:
			c.gates.release(hold,HOLD)
			return a._end(fail("Could not prepare the reward."))
		var endurance: int = record.attributes.endurance
		p.draft = {"claim":p.pending[0].duplicate(),"pool":int(r.pool_min)+pool.value,"hp":career.hp,"roll":low+roll.value,
			"endurance":endurance,"gain":Rule.gain(low+roll.value,growth,r),
			"start":record.attributes.duplicate(),"working":record.attributes.duplicate()}
		record.revision += 1
	_serial += 1
	_active = {"session":scope,"actor":actor,"layer":layer,"hold":hold,"serial":_serial,"edit":0}
	var view := _view(record)
	view.newly_prepared = prepared
	return a._end(view)

func _view(record: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var d: Dictionary = record.progression.draft
	var view := d.duplicate(true)
	view.ok = true
	view.ticket = _active.duplicate()
	view.remaining = _remaining(d)
	view.defer = a._policy.value.progression.reward.defer
	view.conflict = d.start != record.attributes
	view.capped = true
	view.caps = {}
	for id in d.start:
		view.caps[id] = int(a._policy.value.attributes[id].max)
		if d.working[id] < view.caps[id]: view.capped = false
	return view

func request(ticket: Dictionary, action: String, attribute := "") -> Dictionary:
	if _busy or not active() or ticket != _active or windows.get_ref().top().get("id") != _active.layer: return fail("This reward control is obsolete.")
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if not a._current_actor(ticket.session,ticket.actor) or c.busy() or not c.gates.safe or c.gates.simulation() or _blocked(c,ticket.session,ticket.layer,ticket.hold): return fail("The character is unavailable.")
	var begun: Dictionary = a._begin(ticket.session,{},ticket.actor)
	if not begun.ok: return begun
	_busy = true
	var result := _change(a,ticket.duplicate(),action,attribute)
	_busy = false
	return a._end(result)

func _change(a: RefCounted, ticket: Dictionary, action: String, attribute: String) -> Dictionary:
	var entry: Dictionary = a._actors[ticket.actor]
	var record: Dictionary = entry.record
	var d: Dictionary = record.progression.draft
	if d.is_empty() or record.progression.pending.is_empty() or d.claim != record.progression.pending[0]: return fail("The pending reward changed.")
	var view := _view(record)
	if action == "defer" and view.defer:
		_release()
		return {"ok":true,"deferred":true}
	if action == "reconcile" and view.conflict:
		# Explicitly restart allocation on current permanent values. Never
		# replace the original rolled pool or captured Endurance/health result.
		d.start = record.attributes.duplicate()
		d.working = record.attributes.duplicate()
	elif view.conflict: return fail("Attributes changed. Restart the allocation with the same rolls.")
	elif action in ["spend","refund"] and d.start.has(attribute):
		if action == "spend":
			if view.remaining <= 0 or d.working[attribute] >= view.caps[attribute]: return fail("No point can be spent here.")
			d.working[attribute] += 1
		else:
			if d.working[attribute] <= d.start[attribute]: return fail("Only allocated points can be refunded.")
			d.working[attribute] -= 1
	elif action in ["confirm","discard"]:
		if view.remaining < 0 or (view.remaining > 0 and (not view.capped or action != "discard")) or (view.remaining == 0 and action == "discard"): return fail("Spend every available point or confirm the capped remainder.")
		return _commit(a,ticket,entry,view)
	else: return fail("Unsupported allocation action.")
	record.revision += 1
	_active.edit += 1
	return _view(record)

## Reuse the committed formulas (including active effects and overrides) only
## on a new edit. No prospective value is published to other gameplay owners.
func preview(ticket: Dictionary) -> Dictionary:
	if _busy or not active() or ticket != _active or windows.get_ref().top().get("id") != ticket.layer: return fail("Obsolete reward preview.")
	var a: RefCounted = _owner.get_ref()
	var begun: Dictionary = a._begin(ticket.session,{},ticket.actor)
	if not begun.ok: return begun
	_busy = true
	var entry: Dictionary = a._actors[ticket.actor]
	var next := _candidate(entry.record,entry.record.progression.draft)
	var career: Dictionary = a._career(next.career,next.choices)
	var result: Dictionary = a._derive(next,entry.derived.sources,career) if career.ok else career
	_busy = false
	if not result.ok: return a._end(result)
	if not a._fresh() or _active != ticket: return a._end(fail("Character changed during preview."))
	return a._end({"ok":true,"maximum":result.limits,"capacity":result.formulas.capacity.value})

func _candidate(record: Dictionary, view: Dictionary) -> Dictionary:
	var next: Dictionary = record.duplicate(false)
	next.attributes = view.working.duplicate()
	next.base_health += view.gain
	return next

func _commit(a: RefCounted, ticket: Dictionary, entry: Dictionary, view: Dictionary) -> Dictionary:
	var record: Dictionary = entry.record
	if not a._permanent(view.working,a._policy.value.attributes) or not a._number(record.base_health+view.gain,1,a.MAXIMUM): return fail("Unsupported permanent reward.")
	var career: Dictionary = a._career(record.career,record.choices)
	if not career.ok: return career
	var next := _candidate(record,view)
	next.revision += 1
	next.progression = record.progression.duplicate(false)
	if view.claim.kind=="level": next.progression.actual_level = view.claim.level
	next.progression.pending = record.progression.pending.slice(1)
	next.progression.draft = {}
	var timed: RefCounted = a._core.get_ref().timed_effects
	if not timed.reward_attributes_valid(next): return fail("Active attribute effects prevent this allocation.")
	var derived: Dictionary = a._derive(next,entry.derived.sources,career)
	if not derived.ok: return derived
	for pool in record.current:
		if record.current[pool] > derived.limits[pool]: return fail("The allocation would invalidate a current pool.")
	var c: RefCounted = a._core.get_ref()
	if not a._fresh() or _active != ticket or not c.gates.safe or _blocked(c,ticket.session,ticket.layer,ticket.hold) or windows.get_ref().top().get("id") != ticket.layer or not is_same(a._actors.get(ticket.actor),entry) or not is_same(entry.record,record): return fail("Character changed during confirmation.")
	# Preserve the live entry identity used by MOVE/COMBAT reads. Increases
	# can never release ordinary attribute damage or heal current pools.
	entry.record = next
	entry.derived = derived
	_release()
	return {"ok":true,"confirmed":true,"reward":view.claim.kind,"level":next.progression.actual_level,"gain":view.gain,"discarded":view.remaining,"pending":next.progression.pending.size()}

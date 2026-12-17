extends RefCounted
## Implementation helper for the composed CHAR owner, never a second actor store.
const F = preload("res://scripts/rule/actor_formulas.gd")
const Math = preload("res://scripts/char/activity_math.gd")
const Hooks = preload("res://scripts/rule/activity_formulas.gd")
const Mapping = preload("res://scripts/rule/random_mapping.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const MINUTE := 60000000
const HOUR := 3600000000
const LIMIT := 1000000000
const INSTANT := 9000000000000000
# Outstanding depletion capacity only; never a completed-action history budget.
const RETENTION := 4096
var _owner: WeakRef
var _content := -1
var _policy: Dictionary = {}
# One in-flight result/calculation and exceptional recovery per live actor.
# Neither collection is SAVE data or completed history.
var pending := {}
var episodes := {}
var _breath_policy := {}
var _breath_signature := ""
var _breath_content := -1
const EVENT_KINDS := ["jump","climb-check","rappel-complete","breath"]

func retire_actor(actor: String) -> void:
	pending.erase(actor); episodes.erase(actor)
func receipt(scope: String, actor: String, caller: String, operation: String) -> Dictionary:
	var p: Dictionary = pending.get(actor,{})
	return {"request":p.request.duplicate(true),"result":p.result.duplicate(true)} if p.get("request",{}).get("session") == scope and p.request.caller == caller and p.request.operation == operation and p.has("result") else {}
func episode(scope: String, actor: String, id: String) -> Dictionary:
	var e: Dictionary = episodes.get(actor,{})
	return e.state.duplicate(true) if e.get("session") == scope and e.state.transition == id else {}
static func event_sequence(r: Dictionary) -> int:
	var prefix: String = r.kind+"-"
	var id: String = r.context.event
	if not id.begins_with(prefix) or r.operation != id: return -1
	var number := id.trim_prefix(prefix)
	return int(number) if number.is_valid_int() and str(int(number)) == number and int(number) >= 1 and int(number) <= LIMIT else -1

func acknowledge(owners: Dictionary, r: Dictionary, result: Dictionary) -> Dictionary:
	if receipt(r.session,r.actor,r.caller,r.operation) != {"request":r,"result":result}: return fail("Exact in-flight activity result required.")
	var roles := ["interval"] if r.kind == "exhaustion" else ["motion","interval"]
	var checked := current(owners,r,roles,false)
	if not checked.ok: return checked
	if r.kind != "exhaustion":
		var released := callback(owners.interval,"release_activity",{"request":r,"result":result})
		if not released.ok or released.value != true: return fail("Performed interval release remains pending.","technical_failure")
		checked = current(owners,r,roles,false)
		if not checked.ok: return checked
	else:
		episodes.erase(r.actor)
	pending.erase(r.actor)
	return {"ok":true,"phase":"acknowledged"}

func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)

func fail(reason: String, kind := "invalid_activity") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

func prepare() -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if a._content == _content: return {"ok":true}
	var p: Dictionary = a.definitions.query("actor.baseline","activity","player")
	var r: Dictionary = a.definitions.query("actor.baseline","recovery","player")
	if not p.ok or not r.ok: return fail("Published activity/recovery definitions required.","unavailable")
	var problem := Math.Policy.validate(p.record.value)
	if not problem.is_empty(): return fail(problem)
	_policy = {"activity":p.record.value.duplicate(true),"recovery":r.record.value.duplicate(true)}
	# DATA JSON may carry integral floats; native records use canonical integers.
	# Keep the exact recovery policy portable before comparing a restored reserve.
	_policy.recovery.breath = preload("res://scripts/save/bounded_json.gd").normalize(_policy.recovery.breath)
	_content = a._content
	return {"ok":true}

func empty(record: Dictionary) -> Dictionary:
	return {"schema":"activity-state-v1","game":record.progression.activity_baseline.instant*1000,"simulation":0,"interval_owner":"","fatigue_remainder":0,"running_remainder":0,"swimming_remainder":0,"swimming_check":{},"last_events":{"jump":0,"climb-check":0,"rappel-complete":0,"breath":0},"resolved_count":0,"resolved_transition":0,"breath":{"holding":false,"breathable":false,"delay":0,"remainder":0}}

# The closed v2 schema also enforces CHAR's plain-value boundary. All containers
# have bounded shapes and all leaves are strict Strings, integers or booleans.
# Dictionary lookup and equality alone would also admit StringName aliases.
static func _string_keys(fields: Dictionary) -> bool:
	for key in fields:
		if not key is String: return false
	return true

static func request_valid(r: Variant) -> bool:
	if not r is Dictionary or r.size() != 12 or not _string_keys(r) or not r.get("schema") is String or r.schema != "actor-activity-v2": return false
	for key in ["session","actor","caller","operation"]:
		if not Paths.valid_id(r.get(key)): return false
	if not F.integer(r.get("content"),0,LIMIT) or not F.integer(r.get("revision"),1,LIMIT) or not r.get("kind") is String or r.kind not in ["segment","jump","climb-check","rappel-complete","breath","exhaustion"]: return false
	if not r.get("context") is Dictionary or not r.get("clock") is Dictionary or not r.get("providers") is Dictionary or not r.get("source") is Dictionary or r.source.size() != 3 or not _string_keys(r.source): return false
	for key in ["source","cause","component"]:
		if not Paths.valid_id(r.source.get(key)): return false
	if r.providers.size() > 8: return false
	for role in r.providers:
		var p: Variant = r.providers[role]
		if not role is String or role not in ["motion","interval","traits","threat","time","recovery","resolution","lethal"]: return false
		if not p is Dictionary or p.size() != 2 or not _string_keys(p) or not Paths.valid_id(p.get("id")) or not F.integer(p.get("revision"),1,LIMIT): return false
	var c: Dictionary = r.context
	var clock: Dictionary = r.clock
	if r.kind == "exhaustion":
		if not clock.is_empty() or c.size() != 2 or not _string_keys(c): return false
		return c.get("transition") is String and c.transition.is_valid_int() and str(int(c.transition)) == c.transition and F.integer(int(c.transition),1,LIMIT) and c.get("action") is String and c.action in ["advance","resolve"]
	if c.size() != 5 or not Math.context_valid(c.get("motion")) or typeof(c.get("argonian")) != TYPE_BOOL or typeof(c.get("success")) != TYPE_BOOL or not Paths.valid_id(c.get("event")) or not breath_context_valid(c.get("breath")): return false
	if not _string_keys(c) or not _string_keys(c.motion) or not _string_keys(c.breath): return false
	if clock.size() != 11 or not _string_keys(clock): return false
	if not clock.get("interval") is String or clock.interval != r.operation: return false
	if not clock.get("domain") is String or clock.domain != "eligible-activity": return false
	if not clock.get("ownership") is String or clock.ownership not in ["ordinary","rest","training","travel","paused"]: return false
	if not clock.get("game_unit") is String or clock.game_unit != "game-microsecond": return false
	if not clock.get("simulation_unit") is String or clock.simulation_unit != "simulated-microsecond": return false
	for field in ["start_game","end_game","start_sim","end_sim"]:
		if not F.integer(clock.get(field),0,INSTANT): return false
	return F.integer(clock.get("numerator"),1,1000000) and F.integer(clock.get("denominator"),1,1000000)

func current(owners: Dictionary, r: Dictionary, roles: Array, attest := true) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a._fresh() or r.content != a._content or not a._actors.has(r.actor) or a._actors[r.actor].record.session != r.session: return fail("Actor/content/session retired.","stale")
	var core: SessionLifecycle = a._core.get_ref()
	for role: String in roles:
		if not r.providers.has(role) or not owners.has(role) or not is_instance_valid(owners[role]) or not core.activity_owner(r.session,owners[role],r.providers[role].id,role): return fail("Required bound "+role+" owner absent.","unavailable")
		if attest:
			var checked := callback(owners[role],"activity_current",r)
			if not checked.ok or typeof(checked.value) != TYPE_BOOL or not checked.value: return fail("Failed/stale "+role+" attestation.","unavailable")
			if not a._fresh() or not a._actors.has(r.actor): return fail("Owner callback retired context.","stale")
	return {"ok":true}

func callback(provider: Object, method: String, request: Dictionary) -> Dictionary:
	if not is_instance_valid(provider) or not provider.has_method(method): return fail("Required owner method unavailable.","unavailable")
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var value: Variant = provider.call(method,request.duplicate(true))
	OS.remove_logger(monitor)
	if not monitor.errors.is_empty(): return fail("Required callback failed; retry its retained operation.","technical_failure")
	return {"ok":true,"value":value}

func formula(hook: String, value: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	return a._core.get_ref().formulas.invoke(hook,value,a._core.get_ref(),a,a._operation.session,a._operation)

func rate(base: int, motion: Dictionary) -> Dictionary:
	var index := 0 if not motion.athleticism else (2 if motion.improved_athleticism else 1)
	var ratio: Dictionary = _policy.activity.athleticism[index]
	var value := formula("char.activity-rate",{"base":base,"numerator":int(ratio.numerator),"denominator":int(ratio.denominator)})
	if value.ok and not F.integer(value.value,0,LIMIT): return fail("Selected activity rate exceeds supported bounds.","overflow")
	return value

func clock_valid(c: Variant, s: Dictionary, event: bool) -> bool:
	if not c is Dictionary or c.size() != 11 or c.get("domain") != "eligible-activity" or not Paths.valid_id(c.get("interval")) or not c.get("ownership") is String or c.ownership not in ["ordinary","rest","training","travel","paused"] or c.get("game_unit") != "game-microsecond" or c.get("simulation_unit") != "simulated-microsecond": return false
	for key in ["start_game","end_game","start_sim","end_sim"]:
		if not F.integer(c.get(key),0,INSTANT): return false
	if not F.integer(c.get("numerator"),1,1000000) or not F.integer(c.get("denominator"),1,1000000): return false
	if c.start_game != s.game or c.start_sim != s.simulation or c.end_game < c.start_game or c.end_sim < c.start_sim: return false
	var game: int = c.end_game-c.start_game
	var sim: int = c.end_sim-c.start_sim
	if game > Math.MAX_DURATION or sim > Math.MAX_DURATION or (event and (game != 0 or sim != 0)): return false
	if c.ownership == "paused": return game == 0 and sim == 0
	return c.ownership != "ordinary" or game*c.denominator == sim*c.numerator

func ground_preview(r: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var record: Dictionary = a._actors[r.actor].record
	var state: Dictionary = record.get("activity",{})
	if state.is_empty(): state = empty(record)
	var m: Dictionary = r.context.motion
	if m.swimming or m.riding or r.clock.ownership != "ordinary" or not clock_valid(r.clock,state,false): return fail("Only ordered ordinary ground/climb intervals support preview.")
	var selected := Math.select_activity(_policy.activity.priority,m)
	var resolved := rate(int(_policy.activity.rates[selected]),m)
	if not resolved.ok: return resolved
	var requested: int = F.floor_ratio(int(resolved.value)*(r.clock.end_game-r.clock.start_game)+int(state.fatigue_remainder),MINUTE)
	return {"ok":true,"requested":requested,"settle":requested >= record.current.fatigue}

func intake(owners: Dictionary, r: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var ready := prepare()
	if not ready.ok: return ready
	var roles: Array = ["motion","interval","traits"] if r.kind != "exhaustion" else r.providers.keys()
	if not r.providers.has("interval") or r.providers.interval.id != r.caller: return fail("Bound authoritative interval caller required.","unavailable")
	var admitted := current(owners,r,roles,false)
	if not admitted.ok: return admitted
	var record: Dictionary = a._actors[r.actor].record
	var state: Dictionary = record.get("activity",{})
	var old: Dictionary = pending.get(r.actor,{})
	if not old.is_empty():
		if old.request != r: return fail("Earlier activity still needs acknowledgement.","busy")
		if old.has("result"): return finish_breath(r)
	if r.kind != "exhaustion" and not record.get("lethal",{}).get("active",{}).is_empty(): return fail("Lethal event requires resolution.","busy")
	if r.revision != record.revision: return fail("Obsolete actor revision.","stale")
	if record.revision > LIMIT-32: return fail("Actor revision exhausted.","overflow")
	admitted = current(owners,r,roles)
	if not admitted.ok: return admitted
	if r.kind == "exhaustion": return exhaustion(owners,r)
	if state.is_empty():
		if record.progression.activity_baseline.instant > INSTANT/1000: return fail("Legacy activity clock requires migration.","unavailable")
		state = empty(record)
	if not clock_valid(r.clock,state,r.kind != "segment"): return fail("Stale, overlapping or incompatible owned clocks.","stale")
	if r.providers.interval.id != r.caller or (not state.interval_owner.is_empty() and state.interval_owner != r.caller): return fail("One authoritative interval owner required.","stale")
	var c: Dictionary = r.context
	if c.size() != 5 or not Math.context_valid(c.get("motion")) or typeof(c.get("argonian")) != TYPE_BOOL or typeof(c.get("success")) != TYPE_BOOL or not breath_context_valid(c.get("breath")) or not Paths.valid_id(c.get("event")): return fail("Complete committed motion/inherited-trait/breath context required.")
	var excluded: bool = r.clock.ownership != "ordinary"
	var game: int = r.clock.end_game-r.clock.start_game
	var sim: int = r.clock.end_sim-r.clock.start_sim
	# TIME attests the performed interval's captured eligibility. A later pause or
	# producer-owned continuation hold cannot erase debt already incurred.
	if not excluded and (record.current.health == 0 or record.current.fatigue == 0 or unresolved(record) > 0): return fail("Ordinary activity is gated.","unavailable")
	var event_serial := 0
	if r.kind == "segment":
		if game == 0 and sim == 0: return fail("An activity segment must advance an owned clock.")
	else:
		event_serial = event_sequence(r)
		if event_serial <= int(state.last_events[r.kind]): return fail("Movement event already completed or obsolete.","stale")
	if r.kind != "segment" and excluded: return fail("Excluded intervals cannot manufacture movement events.")
	if r.kind == "jump" and not c.success: return fail("Only an actual qualifying jump is billable.")
	var m: Dictionary = c.motion
	var amounts: Dictionary = _policy.activity.practice_amounts
	if not excluded and r.kind == "segment" and m.running and m.voluntary_motion and not m.riding and F.floor_ratio(state.running_remainder+sim,int(_policy.activity.running_cadence_usec))*int(amounts.running) > LIMIT: return fail("Raw practice request requires smaller producer segments.","overflow")
	var selected := Math.select_activity(_policy.activity.priority,m)
	var rates := {}
	var required_rates: Array = ["jump"] if r.kind == "jump" else [selected]
	if selected == "swimming" and r.kind == "segment" and not c.argonian: required_rates.append("swimming-failure")
	for key: String in required_rates:
		var resolved := rate(int(_policy.activity.jump_cost if key == "jump" else _policy.activity.rates[key]),m)
		if not resolved.ok: return resolved
		rates[key] = resolved.value
	var highest := 0
	for value: int in rates.values(): highest = maxi(highest,value)
	var worst: int = highest if r.kind == "jump" else F.floor_ratio(highest*game+state.fatigue_remainder,MINUTE)
	if worst > LIMIT: return fail("Integrated drain requires smaller producer segments.","overflow")
	if worst >= record.current.fatigue and record.current.fatigue > 0 and (record.get("vitals",{}).get("next_transition",0) >= LIMIT or record.get("vitals",{}).get("transitions",{}).size() >= RETENTION): return fail("Depletion retention exhausted.","overflow")
	# All foreign validation/formulas precede random checks and local commitment.
	if not current(owners,r,roles,false).ok: return fail("Context retired during formula preparation.","stale")
	var next: Dictionary = state.duplicate(false)
	next.breath = state.breath.duplicate(true)
	var breath: Dictionary = record.breath.duplicate(true)
	var scheduled := schedule_breath(next.breath,breath,c.breath,sim,a._actors[r.actor].derived.limits.breath)
	if not scheduled.ok: return scheduled
	next.breath = scheduled.state
	breath = scheduled.breath
	var drowned := false
	if not excluded and c.breath.holding:
		var consumed := consume_breath(r,next.breath,breath,sim)
		if not consumed.ok: return consumed
		drowned = consumed.drowned
	var requested := 0
	var practice := {}
	var practice_game := game
	if not excluded and r.kind == "segment":
		var remaining := game
		var rem: int = state.fatigue_remainder
		if selected == "swimming":
			var source: Dictionary = a._core.get_ref().randomness.source(r.session,a,"progression")
			if not source.ok: return fail("Bound Swimming randomness unavailable.","unavailable")
			var swimming: int = state.swimming_remainder
			var check: Dictionary = state.swimming_check.duplicate(true)
			var draw_index := 0
			while remaining > 0:
				if swimming == 0:
					var chance := clampi(a._actors[r.actor].derived.skills.swimming.live,0,100)
					if not pending.has(r.actor): pending[r.actor] = {"request":r.duplicate(true),"draws":[]}
					var draws: Array = pending[r.actor].draws
					var draw: Dictionary
					if draws.size() > draw_index: draw = draws[draw_index]
					else:
						draw = Mapping.percentile(chance,source.source)
						if draw.ok: draws.append(draw.duplicate(true))
					draw_index += 1
					if not draw.ok: return fail("Swimming check unavailable; no interval committed.","unavailable")
					if not current(owners,r,roles,false).ok: return fail("Swimming request scope retired.","stale")
					check = {"chance":chance,"roll":draw.roll,"success":draw.success}
				var duration := mini(remaining,MINUTE-swimming)
				var applied_rate: int = rates["swimming-failure"] if not check.success and not c.argonian else rates.swimming
				var numerator: int = rem+duration*applied_rate
				if applied_rate > 0 and requested < record.current.fatigue and requested+F.floor_ratio(numerator,MINUTE) >= record.current.fatigue:
					var needed: int = (record.current.fatigue-requested)*MINUTE-rem
					practice_game = mini(practice_game,game-remaining+F.floor_ratio(needed+applied_rate-1,applied_rate))
				requested += F.floor_ratio(numerator,MINUTE)
				rem = numerator%MINUTE
				swimming += duration
				remaining -= duration
				if swimming == MINUTE:
					swimming = 0
					if game-remaining <= practice_game: practice["swimming"] = practice.get("swimming",0)+int(amounts.swimming)
				next.swimming_check = check if swimming > 0 else {}
			next.swimming_remainder = swimming
		else:
			var numerator: int = rem+game*int(rates[selected])
			requested = F.floor_ratio(numerator,MINUTE)
			if rates[selected] > 0 and requested >= record.current.fatigue:
				var needed: int = record.current.fatigue*MINUTE-rem
				practice_game = mini(practice_game,F.floor_ratio(needed+int(rates[selected])-1,int(rates[selected])))
			rem = numerator%MINUTE
		next.fatigue_remainder = rem
		if m.running and m.voluntary_motion and not m.riding:
			var eligible_sim := mini(sim,F.floor_ratio(practice_game*r.clock.denominator,r.clock.numerator))
			var cadence: int = state.running_remainder+eligible_sim
			practice["running"] = F.floor_ratio(cadence,int(_policy.activity.running_cadence_usec))*int(amounts.running)
			next.running_remainder = cadence%int(_policy.activity.running_cadence_usec)
	elif r.kind == "jump":
		requested = rates.jump
		practice["jumping"] = int(amounts.jumping)
	elif r.kind == "climb-check" or (r.kind == "rappel-complete" and c.success): practice["climbing"] = int(amounts.climbing if r.kind == "climb-check" else amounts.rappel)
	if requested > LIMIT: return fail("Integrated drain requires smaller producer segments.","overflow")
	var candidate: Dictionary = record.duplicate(false)
	candidate.current = record.current.duplicate()
	candidate.current.fatigue = maxi(0,record.current.fatigue-requested)
	candidate.breath = breath
	var awards := {}
	for skill: String in practice:
		awards[skill] = Math.practice(record.progression.practice[skill],practice[skill],int(_policy.activity.practice_cap))
	candidate["activity"] = next
	candidate["vitals"] = record.get("vitals",a.Vital.empty()).duplicate(false)
	if record.current.fatigue > 0 and candidate.current.fatigue == 0: candidate.vitals.transitions = candidate.vitals.transitions.duplicate(true)
	var transition: Dictionary = a._record_transitions(candidate,record.current,{"kind":"activity","caller":r.caller,"operation":r.operation,"attribution":r.source.duplicate(true)})
	if not transition.ok: return transition
	candidate.schema = "actor-state-v5" if record.has("combat") else "actor-state-v4" if record.has("lethal") else "actor-state-v3"
	candidate.revision += 1
	next.game = r.clock.end_game
	next.simulation = r.clock.end_sim
	next.interval_owner = r.caller
	var result := {"ok":true,"schema":"applied-activity-v1","kind":r.kind,"phase":"committed","session":r.session,"actor":r.actor,"caller":r.caller,"operation":r.operation,"before":record.current.fatigue,"after":candidate.current.fatigue,"requested":requested,"applied":record.current.fatigue-candidate.current.fatigue,"practice":awards,"selected":selected,"rates":rates.duplicate(),"revision":candidate.revision,"game":game,"simulation":sim}
	if r.kind != "segment":
		next.last_events = state.last_events.duplicate()
		next.last_events[r.kind] = event_serial
	if not awards.is_empty():
		var credited: Dictionary = a.advancement.credit(candidate,awards)
		if not credited.ok: return credited
	pending[r.actor] = {"request":r.duplicate(true),"result":result.duplicate(true),"drowned":drowned}
	a._actors[r.actor].record = candidate
	var events: Array = a._transition_events(candidate,record.get("vitals",{}).get("next_transition",0))
	a._sync_vital_hold(r.actor)
	a.activity_committed.emit(result.duplicate(true))
	for event: Dictionary in events: a.vital_transition.emit(event.duplicate(true))
	return finish_breath(r)

func schedule_breath(state: Dictionary, breath: Dictionary, context: Dictionary, elapsed: int, maximum: int) -> Dictionary:
	return preload("res://scripts/char/breath_schedule.gd").resolve(_policy.recovery.breath,state,breath,context,elapsed,maximum)
static func breath_context_valid(v: Variant) -> bool:
	if not v is Dictionary or v.size() not in [2,3] or typeof(v.get("holding")) != TYPE_BOOL or typeof(v.get("breathable")) != TYPE_BOOL or (v.holding and v.breathable): return false
	return v.size() == 2 or (typeof(v.get("water_breathing")) == TYPE_BOOL and not (v.water_breathing and v.holding))

func prepare_breath() -> Dictionary:
	if not _breath_policy.is_empty() and _breath_content == _owner.get_ref()._content: return {"ok":true}
	var read: Dictionary = _owner.get_ref().definitions.query("actor.breath","policy","player")
	if not read.ok: return fail("Required breath consumption policy unavailable.","unavailable")
	_breath_policy = read.record.value.duplicate(true)
	_breath_signature = preload("res://scripts/data/variant_resolution.gd").digest(_breath_policy)
	_breath_content = _owner.get_ref()._content
	return {"ok":true}

## Called only by a genuine coherent MAGIC publication, never native hydration.
## Current reserve is a CHAR gameplay fact; no receipt/history is necessary.
func magic_breath_transition(owner: Object, actor: String, previous: bool, active: bool, reserve_policy := "full-on-last-end") -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if owner != c.timed_effects or not owner._publishing or owner._change.get("actor") != actor or not owner._change.get("published",false): return fail("Current MAGIC source publication required.")
	if not previous or active or actor != c.player_actor: return {"ok":true}
	if reserve_policy == "preserve": return {"ok":true}
	if reserve_policy != "full-on-last-end": return fail("Unsupported last-source breath policy.")
	var water: Dictionary = c.placement.traversal_water_context()
	if not water.get("ok",false): return water
	if not water.submerged: return {"ok":true}
	var ready := prepare()
	if not ready.ok: return ready
	if not a._actors.has(actor) or a._actors[actor].record.revision >= LIMIT: return fail("Current breath recipient unavailable.")
	var record: Dictionary = a._actors[actor].record
	record.breath = {"state":"owner-pending","reserve":a._actors[actor].derived.limits.breath,"policy":_policy.recovery.breath.duplicate(true)}
	if record.has("activity"):
		record.activity.breath["holding"] = true
		record.activity.breath["breathable"] = false
		record.activity.breath.erase("decrement_usec"); record.activity.breath.erase("consumption")
	record.revision += 1
	return {"ok":true}

func consume_breath(r: Dictionary, state: Dictionary, breath: Dictionary, elapsed: int) -> Dictionary:
	var ready := prepare_breath()
	if not ready.ok: return ready
	var phase: int = state.get("decrement_usec",0)
	if state.has("consumption") and state.consumption != _breath_signature: return fail("Breath consumption content changed; explicit recovery required.")
	var ticks: int = (phase+elapsed)/int(_breath_policy.decrement_usec)
	state["decrement_usec"] = (phase+elapsed)%int(_breath_policy.decrement_usec)
	state["consumption"] = _breath_signature
	var a: RefCounted = _owner.get_ref()
	var draws: Array = pending.get(r.actor,{}).get("breath_draws",[])
	for index in ticks:
		if int(breath.reserve) == 0: break
		var restore := false
		if r.context.argonian:
			if not pending.has(r.actor): pending[r.actor] = {"request":r.duplicate(true),"draws":[]}
			if index >= draws.size():
				var source: Dictionary = a._core.get_ref().randomness.source(r.session,a,"progression")
				if not source.ok: return source
				var draw: Dictionary = source.source.bounded(int(_breath_policy.racial_restore.denominator))
				if not draw.ok: return draw
				draws.append(draw.value); pending[r.actor]["breath_draws"] = draws
			restore = int(draws[index]) < int(_breath_policy.racial_restore.numerator)
		if not restore: breath.reserve = maxi(0,int(breath.reserve)-int(_breath_policy.amount))
	return {"ok":true,"drowned":int(breath.reserve) == 0}

func finish_breath(r: Dictionary) -> Dictionary:
	var p: Dictionary = pending.get(r.actor,{})
	if p.get("request") != r: return fail("Activity scope retired before survival handoff.","stale")
	if not p.get("drowned",false): return p.result.duplicate(true)
	var a: RefCounted = _owner.get_ref()
	var lethal: Dictionary = a.lethal_boundary(r.session,r.actor,"drowning-"+r.operation,{"source":r.actor,"cause":"drowning","component":"breath"})
	if lethal.get("phase") not in ["dead","prevented"]: return fail("Drowning lethal settlement requires recovery.","technical_failure")
	p.result["survival"] = lethal.duplicate(true)
	if lethal.phase == "prevented":
		var event: Dictionary = a._actors[r.actor].record.lethal.events["char-exhaustion"]["drowning-"+r.operation]
		var released: Dictionary = a.lethal.release_completed(event.request,true)
		if not released.ok: return released
	p.drowned = false
	return p.result.duplicate(true)
static func unresolved(record: Dictionary) -> int:
	return record.get("vitals",{}).get("pending_count",0)-record.get("activity",{}).get("resolved_count",0)
static func settled(record: Dictionary, caller: String, operation: String) -> bool:
	# Exceptional non-activity vital receipts remain owned by the existing vital/
	# combat protocol. This fixed cursor replaces activity's settlement history.
	var through: int = record.get("activity",{}).get("resolved_transition",0)
	for id: String in record.get("vitals",{}).get("transitions",{}):
		var t: Dictionary = record.vitals.transitions[id]
		if int(id) <= through and t.context.get("caller") == caller and t.context.get("operation") == operation: return true
	return false

func exhaustion(owners: Dictionary, r: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var record: Dictionary = a._actors[r.actor].record
	var c: Dictionary = r.context
	var transition: Dictionary = record.get("vitals",{}).get("transitions",{}).get(c.transition,{})
	if transition.is_empty() or transition.pool != "fatigue" or not transition.pending or record.current.health == 0: return fail("Current living fatigue transition required.","unavailable")
	var state: Dictionary = record.get("activity",{})
	if state.is_empty():
		state = empty(record); state.interval_owner = r.caller; record["activity"] = state
		record.schema = "actor-state-v5" if record.has("combat") else "actor-state-v4" if record.has("lethal") else "actor-state-v3"
	if state.interval_owner != r.caller or int(c.transition) <= state.resolved_transition: return fail("Exhaustion interval owner/transition is obsolete.","stale")
	var active: Dictionary = episodes.get(r.actor,{})
	if not active.is_empty() and (active.session != r.session or active.state.transition != c.transition): return fail("Earlier exhaustion still needs completion.","busy")
	if active.is_empty():
		for id: String in record.vitals.transitions:
			if int(id) < int(c.transition) and int(id) > state.resolved_transition and record.vitals.transitions[id].pool == "fatigue": return fail("Earlier fatigue transition remains unresolved.","busy")
		active = {"session":r.session,"state":{"transition":c.transition,"phase":"admitted","stopped":false,"classification":"","classification_context":{},"elapsed":0,"time":{},"recovery":{},"medical":{},"resolution":{},"lethal":{},"reason":"context-required"}}
		episodes[r.actor] = active
	var e: Dictionary = active.state
	var result := continue_episode(owners,r,record,state,e)
	if a._fresh() and a._actors.has(r.actor):
		if e.phase == "resolved":
			var event: Dictionary = record.get("lethal",{}).get("events",{}).get("char-exhaustion",{}).get(e.lethal.get("request",{}).get("operation"),{})
			if not event.is_empty():
				var released: Dictionary = a.lethal.release_completed(event.request,true)
				if not released.ok: return released
			state.resolved_transition = int(c.transition)
			if transition.context.get("kind") == "activity":
				record.vitals.transitions.erase(c.transition); record.vitals.pending_count -= 1
			elif transition.context.get("kind") == "combat-cost":
				record.get("combat",{}).get("attacks",{}).erase(transition.context.attack)
				record.vitals.transitions.erase(c.transition); record.vitals.pending_count -= 1
			else: state.resolved_count += 1
			pending[r.actor] = {"request":r.duplicate(true),"result":result.duplicate(true)}
		record.revision += 1
		a._sync_vital_hold(r.actor)
		if e.phase != "dead": a.activity_committed.emit(result.duplicate(true))
	return result

func episode_result(e: Dictionary, ok := false) -> Dictionary:
	var result := {"ok":ok,"kind":"exhaustion","phase":e.phase,"episode":e.transition,"elapsed":e.elapsed,"reason":e.reason,"continuation_allowed":e.phase == "resolved"}
	if e.lethal.has("outcome"):
		result["schema"] = "exhaustion-outcome-v2"
		result["lethal_phase"] = e.lethal.outcome.phase
		result["session"] = e.lethal.outcome.session
		result["actor"] = e.lethal.outcome.actor
	return result

func query(owners: Dictionary, r: Dictionary, role: String, method := "activity_snapshot", payload: Dictionary = {}) -> Dictionary:
	var checked := current(owners,r,[role])
	if not checked.ok: return checked
	var request := r.duplicate(true)
	if not payload.is_empty(): request["continuation"] = payload
	var result := callback(owners[role],method,request)
	if not result.ok: return result
	if not current(owners,r,[role],false).ok: return fail("Callback retired episode context.","stale")
	if not result.value is Dictionary or not _owner.get_ref()._plain(result.value): return fail("Malformed required owner result.")
	var value: Dictionary = result.value
	if typeof(value.get("ok")) != TYPE_BOOL or not F.integer(value.get("revision"),r.providers[role].revision,r.providers[role].revision): return fail("Strict owner status/revision required.","unavailable")
	if role == "motion" and typeof(value.get("swimming" if method == "activity_snapshot" else "stopped")) != TYPE_BOOL: return fail("Strict committed MOVE state required.","unavailable")
	if role == "threat" and (not value.get("purpose") is String or typeof(value.get("threat")) != TYPE_BOOL): return fail("Strict purpose-specific threat state required.","unavailable")
	if role == "resolution" and typeof(value.get("resolved")) != TYPE_BOOL: return fail("Strict resolution state required.","unavailable")
	if role == "lethal" and (not value.get("episode") is String or not value.get("phase") is String): return fail("Strict lethal continuation identity required.","unavailable")
	return {"ok":true,"value":result.value}

func continue_episode(owners: Dictionary, r: Dictionary, record: Dictionary, state: Dictionary, e: Dictionary) -> Dictionary:
	if e.phase == "resolved": return episode_result(e,true)
	if r.context.action == "resolve":
		if e.phase != "incapacitated" or record.current.fatigue <= 0: return episode_result(e)
		var resolution := query(owners,r,"resolution")
		if not resolution.ok or resolution.value != {"ok":true,"revision":r.providers.resolution.revision,"resolved":true}: return episode_result(e)
		e.resolution = resolution.value
		e.phase = "resolved"
		e.reason = "owner-resolved"
		return episode_result(e,true)
	if e.phase == "incapacitated": return episode_result(e)
	if not e.stopped:
		var stopped := query(owners,r,"motion","activity_execute",{"episode":e.transition,"step":"stop","protected":true})
		if not stopped.ok or stopped.value != {"ok":true,"revision":r.providers.motion.revision,"stopped":true}: return episode_result(e)
		e.stopped = true
	if e.classification.is_empty():
		var motion := query(owners,r,"motion")
		var threat := query(owners,r,"threat")
		if not motion.ok or not threat.ok: return episode_result(e)
		var m: Dictionary = motion.value
		var t: Dictionary = threat.value
		if m.size() != 3 or m.get("ok") != true or not F.integer(m.get("revision"),r.providers.motion.revision,r.providers.motion.revision) or typeof(m.get("swimming")) != TYPE_BOOL or t.size() != 4 or t.get("ok") != true or not F.integer(t.get("revision"),r.providers.threat.revision,r.providers.threat.revision) or t.get("purpose") != "exhaustion" or typeof(t.get("threat")) != TYPE_BOOL: return episode_result(e)
		var outcome: String = _policy.recovery.outcomes["swimming" if m.swimming else ("threat" if t.threat else "safe")]
		e.classification = "lethal" if outcome == "lethal" else "safe"
		e.classification_context = {"motion":m.duplicate(true),"threat":t.duplicate(true),"providers":{"motion":r.providers.motion.duplicate(true),"threat":r.providers.threat.duplicate(true)}}
		e.phase = "classified"
	if e.classification == "lethal":
		var owner: RefCounted = _owner.get_ref()
		# Only the current CHAR lethal continuation belongs to this live episode.
		if e.lethal.is_empty(): e.lethal = {"request":{"session":r.session,"actor":r.actor,"operation":"exhaustion-"+e.transition,"attribution":r.source.duplicate(true)}}
		var intent: Dictionary = e.lethal.request
		var lethal_result: Dictionary = owner.lethal_boundary(r.session,r.actor,intent.operation,intent.attribution)
		if lethal_result.get("schema") != "lethal-outcome-v1":
			e.phase = "lethal-unavailable"
			e.reason = "lethal-admission-"+str(lethal_result.get("kind","unavailable"))
			return episode_result(e)
		e.lethal["outcome"] = lethal_result
		match lethal_result.get("phase",""):
			"prevented":
				e.phase = "incapacitated" if record.current.fatigue == 0 else "resolved"
				e.reason = "prevention-fatigue-zero" if record.current.fatigue == 0 else "prevention-settled"
				if e.phase == "resolved":
					e.resolution = {"kind":"lethal-owner-prevented"}
			"dead":
				e.phase = "dead" # Unresolved fatigue obligation survives death.
				e.reason = "confirmed-death"
			_:
				e.phase = "lethal-pending"
				e.reason = "CHAR-023-required"
		return episode_result(e,e.phase == "resolved")
	if e.recovery.is_empty():
		var time_settled: bool = e.time.get("events") == [true,true,true] and e.time.get("ok") == true and e.time.get("phase") in ["completed","interrupted"]
		if not time_settled:
			if not r.providers.has("time") or r.providers.time.id != r.providers.interval.id: return episode_result(e)
			if _owner.get_ref()._core.get_ref().gates.blocked_except("simulation","CHAR:vitals:"+r.actor): return episode_result(e)
			if state.game > INSTANT-(HOUR-e.elapsed): return fail("Forced clock endpoint overflow.","overflow")
			var time_result := query(owners,r,"time","activity_execute",{"episode":e.transition,"step":"safe-hour","protected":true,"unit":"game-microsecond","start_game":state.game-e.elapsed,"end_game":state.game-e.elapsed+HOUR,"requested_usec":HOUR,"elapsed_usec":e.elapsed,"simulation_policy":"required-owner-events","order":["QUEST","MAGIC","WORLD"]})
			if not time_result.ok: return episode_result(e)
			var t: Dictionary = time_result.value
			if t.size() != 5 or typeof(t.get("ok")) != TYPE_BOOL or not F.integer(t.get("revision"),r.providers.time.revision,r.providers.time.revision) or not F.integer(t.get("elapsed_usec"),e.elapsed,HOUR) or not t.get("phase") is String or t.phase not in ["in-progress","completed","interrupted"] or not t.get("events") is Array or t.events.size() != 3: return episode_result(e)
			var unsettled := false
			for index in 3:
				var event: Variant = t.events[index]
				if typeof(event) != TYPE_BOOL or (unsettled and event): return episode_result(e)
				if t.elapsed_usec == e.elapsed and e.time.get("events",[false,false,false])[index] and not event: return episode_result(e)
				unsettled = unsettled or not event
			if e.time.get("phase") == "interrupted" and (t.elapsed_usec != e.elapsed or t.phase != "interrupted"): return episode_result(e)
			state.game += t.elapsed_usec-e.elapsed
			e.elapsed = t.elapsed_usec
			e.time = t.duplicate(true)
			e.phase = "time-pending"
			e.reason = "required-events"
			if not t.ok or unsettled: return episode_result(e)
		if e.time.phase == "interrupted":
			e.phase = "incapacitated"
			e.reason = "unfinished-hour"
			return episode_result(e)
		if e.time.phase != "completed" or e.elapsed != HOUR: return episode_result(e)
		var context := query(owners,r,"recovery")
		if not context.ok: return episode_result(e)
		var recovery := recover(record,context.value,r.providers.recovery.revision)
		if not recovery.ok: return episode_result(e)
		e.recovery = recovery
		e.medical = recovery.medical
	if record.current.fatigue > 0:
		e.phase = "resolved"
		e.reason = "safe-hour-settled"
		e.resolution = {"kind":"completed-safe-hour"}
	else:
		e.phase = "incapacitated"
		e.reason = "fatigue-remains-zero"
	return episode_result(e,e.phase == "resolved")

func recovery_rates(record: Dictionary, context: Dictionary, revision: int) -> Dictionary:
	if not recovery_context_valid(context) or context.revision != revision: return fail("Current recovery restrictions/environment required.","unavailable")
	var a: RefCounted = _owner.get_ref()
	var d: Dictionary = a._actors[record.actor].derived
	var p: Dictionary = _policy.recovery
	var rapid: bool = context.rapid == "general" or context.rapid == context.environment
	var health := formula("char.recovery-health",{"medical":d.skills.medical.live,"endurance":d.attributes.endurance.live,"maximum":d.limits.health,"term":int(p.rapid_term if rapid else p.health_term),"divisor":int(p.health_divisor),"minimum":int(p.minimum)})
	var fatigue := formula("char.recovery-pool",{"maximum":d.limits.fatigue,"divisor":int(p.pool_divisor),"minimum":int(p.minimum),"blocked":not context.fatigue_allowed})
	var magicka := formula("char.recovery-pool",{"maximum":d.limits.magicka,"divisor":int(p.pool_divisor),"minimum":int(p.minimum),"blocked":not context.magicka_allowed or context.no_magicka})
	if not health.ok or not fatigue.ok or not magicka.ok: return fail("Selected recovery formula unavailable.","unavailable")
	if (not context.fatigue_allowed and fatigue.value != 0) or ((not context.magicka_allowed or context.no_magicka) and magicka.value != 0): return fail("Selected recovery formula violates owner restrictions.","unavailable")
	var rates := {"health":health.value if context.health_allowed else 0,"fatigue":fatigue.value,"magicka":magicka.value}
	for value: Variant in rates.values():
		if not F.integer(value,0,LIMIT): return fail("Unsupported recovery result.","overflow")
	return {"ok":true,"rates":rates,"maxima":d.limits.duplicate(),"medical_live":d.skills.medical.live,"endurance_live":d.attributes.endurance.live}

func recover(record: Dictionary, context: Dictionary, revision: int) -> Dictionary:
	var calculated := recovery_rates(record,context,revision)
	if not calculated.ok: return calculated
	var rates: Dictionary = calculated.rates
	var d: Dictionary = _owner.get_ref()._actors[record.actor].derived
	var p: Dictionary = _policy.recovery
	var before: Dictionary = record.current.duplicate()
	var applied := {}
	for pool: String in rates:
		applied[pool] = mini(d.limits[pool]-record.current[pool],rates[pool])
	var medical := Math.practice(record.progression.practice.medical,int(p.medical_amount),int(_policy.activity.practice_cap))
	# One local commitment for all pools and Medical. Breath is untouched.
	var credited: Dictionary = _owner.get_ref().advancement.credit(record,{"medical":medical})
	if not credited.ok: return credited
	for pool: String in applied: record.current[pool] += applied[pool]
	return {"ok":true,"before":before,"applied":applied,"after":record.current.duplicate(),"medical":medical,"context":context.duplicate(true),"rates":rates,"maxima":calculated.maxima,"medical_live":calculated.medical_live,"endurance_live":calculated.endurance_live}

static func recovery_context_valid(context: Variant) -> bool:
	if not context is Dictionary or context.size() != 8 or typeof(context.get("ok")) != TYPE_BOOL or not context.ok or not F.integer(context.get("revision"),1,LIMIT) or not context.get("rapid") is String or context.rapid not in ["none","general","light","darkness"] or not context.get("environment") is String or context.environment not in ["light","darkness"]: return false
	for key in ["health_allowed","fatigue_allowed","magicka_allowed","no_magicka"]:
		if typeof(context.get(key)) != TYPE_BOOL: return false
	return true

func valid(record: Dictionary) -> bool:
	# Validate a current-state snapshot. There is no activity journal to replay.
	if not prepare().ok: return false
	var s: Variant = record.get("activity")
	var fields := ["schema","game","simulation","interval_owner","fatigue_remainder","running_remainder","swimming_remainder","swimming_check","last_events","resolved_count","resolved_transition","breath"]
	if not s is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(s,fields) or s.schema != "activity-state-v1": return false
	if not F.integer(s.game,0,INSTANT) or not F.integer(s.simulation,0,INSTANT) or not s.interval_owner is String or (not s.interval_owner.is_empty() and not Paths.valid_id(s.interval_owner)): return false
	if not F.integer(s.fatigue_remainder,0,MINUTE-1) or not F.integer(s.running_remainder,0,int(_policy.activity.running_cadence_usec)-1) or not F.integer(s.swimming_remainder,0,MINUTE-1): return false
	if not s.swimming_check is Dictionary or not s.last_events is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(s.last_events,EVENT_KINDS): return false
	for key: String in EVENT_KINDS:
		if not F.integer(s.last_events[key],0,LIMIT): return false
	var check: Dictionary = s.swimming_check
	if s.swimming_remainder == 0:
		if not check.is_empty(): return false
	elif not preload("res://scripts/data/enemy_archetypes.gd").keys(check,["chance","roll","success"]) or not F.integer(check.get("chance"),0,100) or not F.integer(check.get("roll"),1,100) or typeof(check.get("success")) != TYPE_BOOL or check.success != (check.roll <= check.chance): return false
	if not F.integer(s.resolved_count,0,record.get("vitals",{}).get("pending_count",0)) or not F.integer(s.resolved_transition,0,record.get("vitals",{}).get("next_transition",0)): return false
	var resolved := 0
	for id: String in record.get("vitals",{}).get("transitions",{}):
		var t: Dictionary = record.vitals.transitions[id]
		if t.pool == "fatigue" and int(id) <= s.resolved_transition: resolved += 1
	if resolved != s.resolved_count: return false
	var b: Variant = s.breath
	if not b is Dictionary: return false
	var fields_b := ["holding","breathable","delay","remainder"]
	if b.has("consumption"):
		fields_b.append_array(["consumption","decrement_usec"])
		if not prepare_breath().ok or b.consumption != _breath_signature or not F.integer(b.get("decrement_usec"),0,int(_breath_policy.decrement_usec)-1) or not b.get("holding",false): return false
	return preload("res://scripts/data/enemy_archetypes.gd").keys(b,fields_b) and typeof(b.holding) == TYPE_BOOL and typeof(b.breathable) == TYPE_BOOL and not (b.holding and b.breathable) and F.integer(b.delay,0,int(_policy.recovery.breath.delay_usec)) and F.integer(b.remainder,0,999999)

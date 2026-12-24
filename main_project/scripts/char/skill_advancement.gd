extends RefCounted
## CHAR owns practice conversion. All callers already hold the actor operation.
## Only positive changes to this action's counters are live candidates.
signal increased(session: String, gains: Dictionary, mastery: Array, pending: int)
const Rule = preload("res://scripts/rule/progression.gd")
var _owner: WeakRef
var _end_work := {}
var _context := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)

func retire(scope: String) -> void:
	if _end_work.get("session") == scope: _end_work.clear()
	_context.clear()

func context(record: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if _context.get("content") == record.content and _context.id == record.career and _context.selection == record.identity.reflexes: return _context
	var career: Dictionary = a._career(record.career,record.choices)
	if not career.ok: return career
	var reflex: Dictionary = a._reflex_parameters(record.identity.reflexes)
	if not reflex.ok or not reflex.value.has("practice_q16"): return a.fail("The captured reflex profile is unavailable.")
	_context = {"ok":true,"content":record.content,"id":record.career,"selection":record.identity.reflexes,
		"tiers":career.tiers,"career":int(career.record.value.data.advancement_fixed_16_16),
		"reflex":{"practice_q16":int(reflex.value.practice_q16)}}
	return _context

func credit(record: Dictionary, awards: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if record.current.health <= 0: return a.fail("Living player required for practice.")
	var p: Dictionary = record.progression
	var changed := []
	for id in awards:
		if not awards[id].ok or awards[id].before != p.practice[id]: return a.fail("Obsolete practice candidate.")
		if awards[id].applied > 0: changed.append(id)
	if changed.is_empty(): return {"ok":true}
	if p.policy.mode == "live-ranked-v1":
		var counters: Dictionary = p.practice.duplicate()
		for id in changed: counters[id] = awards[id].after
		return _check(record,counters,changed)
	for id in changed: p.practice[id] = awards[id].after
	return {"ok":true}

func _check(record: Dictionary, counters: Dictionary, ids: Array) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var ctx := context(record)
	if not ctx.ok: return ctx
	var p: Dictionary = record.progression
	var rules: Dictionary = a._policy.value.progression
	var result := Rule.stage(record.skills,counters,ids,p.actual_level,ctx,a._policy.value)
	if not result.ok: return result
	var next_skills: Dictionary = record.skills
	var target: int = p.earned_target
	var sum: int = p.current_sum
	if not result.gains.is_empty():
		next_skills = record.skills.merged(result.gains,true)
		sum = Rule.rank(next_skills,ctx.tiers,rules.counts).sum
		for id in result.gains:
			var raw: int = a._actors[record.actor].derived.skills[id].raw
			if raw+next_skills[id]-record.skills[id] > a.MAXIMUM: return a.fail("Unsupported signed live skill.")
		target = Rule.earned(target,sum,p.s0,rules)
		if target > Rule.MAX_LEVEL: return a.fail("Unsupported earned level.")
	# No callbacks between the staged result and the calling operation's commit.
	# Permanent skill changes affect only their own signed derived entries.
	p.practice = counters
	for id in result.consumed: counters[id] = result.consumed[id]
	if not result.gains.is_empty():
		if not p.has("recent_skills"): p.recent_skills = {}
		for id in result.gains:
			p.recent_skills[id] = true
			var stat: Dictionary = a._actors[record.actor].derived.skills[id]
			var delta: int = next_skills[id]-record.skills[id]
			stat.permanent += delta
			stat.raw += delta
			stat.live += delta
		record.skills = next_skills
		p.current_sum = sum
		for level in range(p.earned_target+1,target+1):
			p.pending.append({"kind":"level","level":level})
		p.earned_target = target
		_announce.call_deferred(record.session,result.gains,result.mastery,p.pending.size())
	return {"ok":true}

func _announce(session: String, gains: Dictionary, mastery: Array, pending: int) -> void:
	increased.emit(session,gains,mastery,pending)

func inspect(record: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var ctx := context(record)
	if not ctx.ok: return ctx
	var prepared: Dictionary = a.activity.prepare()
	if not prepared.ok: return prepared
	var rules: Dictionary = a._policy.value.progression
	var p: Dictionary = record.progression
	var view := Rule.progress(p,rules)
	view.selected = Rule.rank(record.skills,ctx.tiers,rules.counts).selected
	view.automatic = rules.reward.automatic
	view.career = ctx.career
	view.reflex = ctx.reflex.practice_q16
	view.interval = int(rules.interval_minutes)
	view.growth = int(rules.growth_milli)
	view.scale = int(rules.scale_milli)
	view.carryover = rules.carryover
	view.max_gains = int(rules.max_gains)
	view.consume_blocked = rules.consume_blocked
	view.mastery = int(rules.mastery)
	view.restricted_at = int(rules.restricted_at) if rules.restrict else -1
	view.requirements = {}
	for id in record.skills:
		var k := int(rules.factors[id])
		var cost := Rule.requirement(record.skills[id],k,ctx.career,p.actual_level,ctx.reflex,rules)
		if not cost.ok: return cost
		cost.permanent = record.skills[id]
		cost.factor = k
		cost.cap = mini(int(rules.cap),int(a._policy.value.skills[id].max))
		cost.reachable = cost.raw <= a.activity._policy.activity.practice_cap
		view.requirements[id] = cost
	return {"ok":true,"view":view}

func service_binding() -> Dictionary:
	return {"role":"skill-advancement","owner":"CHAR","lifetime":"session","required":true,"ready":true,
		"provider":self,"rest_participant":{"id":"char.skill-advancement","version":1,"required":true,"fallback":"block","roles":["checkpoint"]}}

func rest_current(session: String, version: int) -> bool:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	return version == 1 and c != null and c.rest.scope == session and c.rest.current()

func rest_end_outcome(request: Dictionary) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if not c.rest.end_current(self,request): return {}
	if _end_work == request: return {"kind":"completed","request":request}
	return {"kind":"not-applied","request":request,"retry_authorized":_end_work.is_empty()}

func rest_apply_end(request: Dictionary) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	var admitted := rest_end_outcome(request)
	if not admitted.get("retry_authorized",false): return admitted
	if request.purpose != "checkpoint" or request.mode == "loiter" or request.elapsed_ms <= 0 or request.actor != c.player_actor or request.endpoint != c.calendar.query().timestamp: return {}
	return _checkpoint(request,true)

func travel_checkpoint(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if owner!=c.travel or not owner.completing(request,"checkpoint"): return {}
	return _checkpoint(request,false)

static func checkpoint_due(mode: String, elapsed: int, interval_minutes: int) -> bool:
	return mode=="vanilla-ranked-v1" and elapsed>interval_minutes*60000

func _checkpoint(request: Dictionary, rest: bool) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var begun: Dictionary = a._begin(request.session,{},request.actor)
	if not begun.ok: return {}
	var record: Dictionary = a._actors[request.actor].record
	var p: Dictionary = record.progression
	var elapsed: int = request.endpoint-p.last_advancement.instant
	if elapsed < 0 or record.current.health <= 0 or a._motion_custody.has(request.actor): return a._end({})
	if checkpoint_due(p.policy.mode,elapsed,int(a._policy.value.progression.interval_minutes)):
		var result := _check(record,p.practice,p.practice.keys())
		if not result.ok: return a._end({})
		p.last_advancement.instant = request.endpoint
		record.revision += 1
	if rest: _end_work = request.duplicate(true)
	return a._end({"kind":"completed","request":request})

func rest_release_end(request: Dictionary) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if not c.rest.end_current(self,request) or (not _end_work.is_empty() and request != _end_work): return {"ok":false}
	_end_work.clear()
	return {"ok":true}

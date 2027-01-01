extends RefCounted
## MAGIC owns current illnesses; timed attribute sources and CHAR own actual
## penalties/pools. Only one genuinely unfinished application/event is retained.
const D = preload("res://scripts/magic/definitions.gd")
const Rules = preload("res://scripts/data/condition_rules.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const Clock = preload("res://scripts/time/calendar_clock.gd")
var _core: WeakRef
var _scope := ""
var _states := {} # actor -> condition ID -> current lifecycle/knowledge.
var _serial := 0
var _revision := 0
var _content := -1
var _models := {}
var _compact_families := {}
var _profiles := {}
var _application := {}
var _event := {}
var _due := {}
var _attribute := {}
var _dirty := {}
var _retire_pending := {}
var _deadlines := {}
var _next_advance := Calendar.MAX
var _next_freeze := Calendar.MAX
var _busy := false
var faults := {}
var persistence: RefCounted
var contacts: RefCounted
signal changed(actor: String)
signal symptom(descriptor: Dictionary)
func _init(core: RefCounted) -> void:
	_core = weakref(core)
	persistence = preload("res://scripts/magic/conditions_native.gd").new(self)
	contacts = preload("res://scripts/magic/condition_contacts.gd").new(self)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"condition_recovery","reason":reason}
func bind(scope: String) -> void:
	if _scope != scope: retire(_scope)
	_scope = scope
func ready() -> bool: return not _scope.is_empty() and _core.get_ref().snapshot().session == _scope
func service_binding() -> Dictionary:
	return {"role":"magic-conditions","owner":"MAGIC","lifetime":"session","ready":true,"required":true,"provider":self,"vital_intake":"magic-condition","random_purposes":["magic-conditions"],"physical_phase_provider":"magic.condition-contact-v1","status_section":{"section":"conditions","version":1},"rest_participant":{"id":"magic-conditions","version":1,"required":true,"fallback":"block","roles":["guard"]}}
func physical_phase(request: Dictionary) -> Dictionary: return contacts.phase(request)
func release_physical_phase(request: Dictionary) -> Dictionary: return contacts.release(request)
func physical_supported(id: String) -> Dictionary:
	var bound: Dictionary = contacts.binding(id)
	if not bound.ok: return bound
	if bound.value.has("fatigue_per_damage"): return {"ok":true}
	if bound.value.has("paralysis_spell"): return contacts.touch_spell(bound.value.paralysis_spell)
	var read := model(bound.value.model)
	return {"ok":true} if read.ok and read.value.action in ["poison","disease"] and read.value.save_type in ["poison","disease"] else fail("Qualified ordinary physical exposure model required.")
func rest_current(scope: String, version: int) -> bool: return version == 1 and scope == _scope and ready()
func rest_query(_packet: Dictionary) -> Dictionary:
	return {"kind":"allowed" if capture_ready() else "blocked","revision":_revision+1,"reason":"complete" if capture_ready() else "restricted","cutoff":-1}
func capture_ready() -> bool: return not _busy and _application.is_empty() and _event.is_empty() and _due.is_empty() and _attribute.is_empty() and _dirty.is_empty() and _retire_pending.is_empty() and contacts.work.is_empty() and contacts.pending.is_empty()
func before_time() -> Dictionary:
	var result := maintenance()
	return result if not result.ok else {"ok":true} if capture_ready() else fail("Complete the outstanding condition boundary.")
func before_activity(elapsed_ms: int) -> Dictionary:
	if not capture_ready(): return fail("Complete the outstanding condition boundary.")
	for records: Dictionary in _states.values():
		for r: Dictionary in records.values():
			if r.state != "residual" and r.model.simulated == "freeze" and int(r.next_ms) > Calendar.MAX-elapsed_ms-1: return fail("Frozen condition phase exceeds the supported endpoint.")
	return {"ok":true}
func _load() -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if c.magic.definitions == null: return fail("Condition definitions unavailable.")
	var ticket: int = c.magic.definitions.content_ticket()
	if ticket != _content: _models.clear(); _profiles.clear(); _compact_families.clear(); _content = ticket
	return {"ok":true}
func profile(id: String) -> Dictionary:
	var loaded := _load()
	if not loaded.ok: return loaded
	if not _profiles.has(id):
		var read: Dictionary = _core.get_ref().magic.definitions.query(Rules.DOMAIN,"profiles",id)
		if not read.ok or read.record.value.kind != "lifecycle": return fail("Required ordinary condition profile absent: "+id)
		_profiles[id] = preload("res://scripts/save/bounded_json.gd").normalize(read.record.value.value)
	return {"ok":true,"value":_profiles[id].duplicate(true),"signature":Hash.digest(_profiles[id])}
func model(id: String) -> Dictionary:
	var loaded := _load()
	if not loaded.ok: return loaded
	if not _models.has(id):
		var read: Dictionary = _core.get_ref().magic.definitions.query(Rules.DOMAIN,"profiles",id)
		if not read.ok or read.record.value.kind != "model": return fail("Required condition model absent: "+id)
		var p: Dictionary = preload("res://scripts/save/bounded_json.gd").normalize(read.record.value.value)
		p["family"] = "condition"; p["profiles"] = {}
		for candidate: Dictionary in p.candidates:
			var resolved := profile(candidate.profile)
			if not resolved.ok: return resolved
			p.profiles[candidate.profile] = resolved.value
		_models[id] = p
	return {"ok":true,"value":_models[id].duplicate(true)}
func validate_component(entry: Dictionary, _level: int) -> Dictionary:
	var read := model(entry.effect)
	if not read.ok: return read
	var now: int = int(_core.get_ref().calendar.query().timestamp)
	for p: Dictionary in read.value.profiles.values():
		var onset := _span(int(p.onset[1]),p); var cadence := _span(int(p.cadence),p)
		if not onset.ok or not cadence.ok: return fail("Condition timing exceeds the supported clock domain.")
		var period: int = int(p.unit_ms)*int(p.cadence) if p.alignment == "next-boundary" else 0
		if int(onset.whole) > Calendar.MAX-now-period-1 or int(cadence.whole) > Calendar.MAX-now-period-int(onset.whole)-1: return fail("Condition timing exceeds the supported endpoint.")
		if not p.until_cured:
			var remaining: int = maxi(0,int(p.ticks[1])-1)
			var available: int = Calendar.MAX-now-period-int(onset.whole)-2
			var step: int = int(cadence.whole)+(1 if int(cadence.fraction) > 0 else 0)
			if step > 0 and remaining > available/step: return fail("Finite condition progression exceeds the supported endpoint.")
	return {"ok":true}
func _susceptible(actor: String, p: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var vital: Dictionary = c.actors.vital_projection(_scope,actor)
	if not vital.ok: return vital
	if vital.zero_health: return {"ok":true,"eligible":false}
	var context: Dictionary = c.actors.magic_context(_scope,actor,[])
	if not context.ok: return context
	return {"ok":true,"eligible":("player" if actor == c.player_actor else "npc") in p.actors and int(context.level) >= int(p.minimum_level)}
func eligible(payload: Dictionary, entry: Dictionary, target: String) -> Dictionary:
	if payload.get("session") != _scope: return fail("Current condition scope required.")
	var read := model(entry.effect)
	if not read.ok: return read
	if read.value.action.begins_with("cure-"): return {"ok":true,"eligible":true}
	for candidate: Dictionary in read.value.candidates:
		var result := _susceptible(target,read.value.profiles[candidate.profile])
		if not result.ok: return result
		if result.eligible: return {"ok":true,"eligible":true}
	return {"ok":true,"eligible":false}
func ai_useful(caster: String, target: String, entry: Dictionary, purpose: Dictionary) -> Dictionary:
	var read := model(entry.effect)
	if not read.ok: return read
	var p: Dictionary = read.value
	if p.action.begins_with("cure-"):
		return {"ok":true,"useful":caster == target and purpose.purpose == "buff-self" and not _matching(target,p.action.trim_prefix("cure-"),p.cure_profiles,true).is_empty()}
	if purpose.purpose != "harm": return {"ok":true,"useful":false}
	var eligibility := eligible({"session":_scope},entry,target)
	if not eligibility.ok or not eligibility.eligible: return eligibility if not eligibility.ok else {"ok":true,"useful":false}
	for candidate: Dictionary in p.candidates:
		var susceptible := _susceptible(target,p.profiles[candidate.profile])
		if not susceptible.ok: return susceptible
		if not susceptible.eligible: continue
		var active: bool = _states.get(target,{}).values().any(func(r: Dictionary): return r.profile == candidate.profile)
		if not active or p.profiles[candidate.profile].reexposure != "redundant": return {"ok":true,"useful":true}
	return {"ok":true,"useful":false}
func random_current(scope: String) -> bool: return _busy and scope == _scope and ready()
func _roll(bounds: Array) -> Dictionary:
	if int(bounds[0]) == int(bounds[1]): return {"ok":true,"value":int(bounds[0])}
	var source: Dictionary = _core.get_ref().randomness.source(_scope,self,"magic-conditions")
	if not source.ok: return source
	var rolled: Dictionary = source.source.bounded(int(bounds[1])-int(bounds[0])+1)
	return {"ok":true,"value":int(bounds[0])+int(rolled.value)} if rolled.ok else rolled
func _span(units: int, p: Dictionary) -> Dictionary:
	return _core.get_ref().timed_effects._span(units,{"clock":p.clock,"unit_ms":int(p.unit_ms)})
func _add(whole: int, fraction: int, span: Dictionary) -> Dictionary:
	var carry: int = (fraction+int(span.fraction))/Clock.FRACTION_SCALE
	if whole > Calendar.MAX-int(span.whole)-carry-1: return fail("Condition clock exceeds supported endpoint.")
	return {"ok":true,"whole":whole+int(span.whole)+carry,"fraction":(fraction+int(span.fraction))%Clock.FRACTION_SCALE}
func _publish(actor: String) -> void:
	if _states.get(actor,{}).is_empty(): _states.erase(actor)
	_reindex(actor)
	_revision += 1; changed.emit(actor)
## Deliberate exposure has no spell interception or creature frequency
## roll. The consumed stack may disappear while its condition is active.
const DoseMath = preload("res://scripts/rule/effect_health_math.gd")

static func dose_signature(policy: Dictionary, model_value: Dictionary) -> String:
	return Hash.digest([policy.effect,policy.elemental,policy.save,model_value])

func prepare_dose(target: Dictionary, record: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not capture_ready() or not ready() or target.session != _scope or target.actor != c.player_actor:
		return fail("Current settled exposure required.")
	var read: Dictionary = c.items.definition(record.profile)
	if not read.ok or read.record.value.type != "drug": return fail("Required dose definition is missing.")
	var policy: Dictionary = read.record.value.special
	if policy.require_identification and not record.state.knowledge.identity: return fail("Identify this dose before use.")
	var profile_read := model(policy.effect)
	if not profile_read.ok: return profile_read
	var p: Dictionary = profile_read.value
	var eligible_actor := eligible({"session":_scope},{"effect":policy.effect},target.actor)
	if not eligible_actor.ok or not eligible_actor.eligible: return fail("This actor cannot use the dose.")
	var checked := validate_component({"effect":policy.effect},1)
	if not checked.ok: return checked
	var id: String = p.candidates[0].profile
	var repeated := not _matching(target.actor,"poison",[id]).is_empty()
	if _serial >= 9007199254740990 or (_states.get(target.actor,{}).size() >= 128 and (not repeated or p.profiles[id].reexposure=="independent")):
		return fail("Condition capacity unavailable.")
	var loaded: Dictionary = c.health_effects._load()
	if not loaded.ok: return loaded
	var defender: Dictionary = c.actors.magic_defender(_scope,target.actor,c.health_effects._policy)
	if not defender.ok: return defender
	var save_policy: Dictionary = c.health_effects._policy.save
	var score := DoseMath.save_score(defender,4,save_policy,int(p.save_modifier))
	var blocked: bool = DoseMath.hard_immune(defender,"poison") or (policy.save and score.early)
	var source := {"kind":"drug","caster":target.actor,"item":record.id.number,"revision":record.revision,"profile":record.profile,"effect":policy.effect,"signature":dose_signature(policy,p)}
	var operation := "dose-"+Hash.digest_plain([record.id,record.revision])
	return {"ok":true,"dose":{"session":_scope,"operation":operation,"source":source,"model":p,"phase":"blocked" if blocked else "elemental",
		"ward":c.timed_effects.elemental_chance(target.actor,"poison") if policy.elemental else 0,
		"save":policy.save,"score":score.score,"margin":save_policy.margin}}

func apply_dose(owner: Object, w: Dictionary) -> Dictionary:
	if _busy or not ready() or _scope != w.session or owner != _core.get_ref().health_effects.potions or not owner.dose_current(w):
		return fail("Exact outstanding dose required.")
	_busy = true
	var result := _settle_dose(w)
	_busy = false
	if result.ok and w.phase == "maintenance":
		var settled := maintenance()
		if not settled.ok: return settled
	return result

func _settle_dose(w: Dictionary) -> Dictionary:
	if w.phase == "blocked": return {"ok":true,"kind":"resisted"}
	if w.phase == "elemental":
		if w.ward > 0:
			var ward := _roll([1,100])
			if not ward.ok: return ward
			if ward.value <= w.ward: return {"ok":true,"kind":"resisted"}
		w.phase = "save"
	if w.phase == "save":
		if w.save:
			var rolled := _roll([1,100])
			if not rolled.ok: return rolled
			if DoseMath.retained(w.score,rolled.value,w.margin) == 0: return {"ok":true,"kind":"resisted"}
		w.phase = "apply"
	if w.phase == "apply":
		if _application.is_empty():
			_application = {"operation":w.operation,"actor":w.source.caster,"model":w.model,"source":w.source,"phase":"select"}
		elif _application.operation != w.operation: return fail("Another exposure is pending.")
		var result := _apply()
		if not result.ok: return result
		w.outcome = result.kind
		_application.clear()
		w.phase = "maintenance"
	return {"ok":true,"kind":w.outcome}

func apply(payload: Dictionary, entry: Dictionary, target: String, operation: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _busy or not ready() or not c.health_effects.utility_operation_current(operation,target): return fail("Exact accepted condition application required.")
	if _application.is_empty():
		var read := model(entry.effect)
		if not read.ok: return read
		_application = {"operation":operation,"actor":target,"model":read.value,"source":{"kind":"spell","caster":payload.caster,"spell":payload.selection.spell,"cast":payload.cast,"effect":entry.effect},"phase":"select"}
	elif _application.operation != operation or _application.actor != target: return fail("Finish the preceding condition application.")
	_busy = true
	var result: Variant = _apply()
	_busy = false
	return result if result is Dictionary else fail("Condition application callback failed.")
func _matching(actor: String, family: String, profiles: Array = [], remedy := false) -> Array:
	var ids := []
	for r: Dictionary in _states.get(actor,{}).values():
		if r.model.family == family and (profiles.is_empty() or r.profile in profiles) and (not remedy or r.model.cure_eligible): ids.append(r.id)
	ids.sort_custom(func(a,b): return int(_states[actor][a].order) < int(_states[actor][b].order))
	return ids
func _result(kind: String, actual := 0) -> Dictionary:
	var hostile := false
	if actual > 0 and _application.has("profile_model"):
		var p: Dictionary = _application.profile_model
		hostile = int(p.tick_roll[1]) > 0 and p.payloads.any(func(q: Dictionary): return q.action in ["damage","penalty"] and int(q.roll[1]) > 0)
	_application["result"] = {"ok":true,"kind":kind,"actual":actual,"accepted":actual > 0,"hostile":hostile,"interrupted":_application.get("interrupted",false),"terminal":_core.get_ref().snapshot().status == "dead"}; _application.phase = "done"
	return _application.result.duplicate(true)
## A fresh accepted dose can restore a minimum course or add one. The
## original source owns the phase, attribution and already applied changes.
## Finished residue stays repairable without restarting exposure.
func _extend_course(actor: String, id: String) -> Dictionary:
	var current: Dictionary = _states[actor][id]
	var p: Dictionary = current.model
	if current.state=="residual": return _result("redundant")
	var count: int = current.remaining
	var next := count+int(p.ticks[0]) if p.reexposure=="accumulate" else maxi(count,int(p.ticks[0]))
	if count==next: return _result("redundant")
	# Keep sequence and time inside the same finite-course bounds as initial
	# admission, including a potential final fractional millisecond.
	if next>1000000-int(current.sequence): return _result("condition-capacity")
	var step := _span(int(p.cadence),p)
	if not step.ok: return step
	var ms := int(step.whole)+int(int(step.fraction)>0)
	if ms>0 and next-1>(Calendar.MAX-_due_at(current)-1)/ms: return _result("condition-capacity")
	current.remaining = next
	var result := _result("refreshed" if p.reexposure=="refresh" else "accumulated",next-count)
	_publish(actor)
	return result

func _apply() -> Dictionary:
	var w: Dictionary = _application; var p: Dictionary = w.model; var actor: String = w.actor
	if w.phase == "done": return w.result.duplicate(true)
	if p.action.begins_with("cure-"):
		if not w.has("ids"): w.ids = _matching(actor,p.action.trim_prefix("cure-"),p.cure_profiles,true); w.index = 0
		while w.index < w.ids.size():
			var removed := _remove(actor,w.ids[w.index],w.operation+"-"+str(w.index),false)
			if not removed.ok: return removed
			w.interrupted = w.get("interrupted",false) or removed.get("interrupted",false)
			w.index += 1
		return _result("cured" if not w.ids.is_empty() else "no-condition",w.ids.size())
	if w.phase == "select":
		var choices := []; var total := 0
		for candidate: Dictionary in p.candidates:
			var eligible := _susceptible(actor,p.profiles[candidate.profile])
			if not eligible.ok: return eligible
			if eligible.eligible: choices.append(candidate); total += int(candidate.weight)
		if choices.is_empty(): return _result("ineligible")
		var selection := _roll([0,total-1]) if choices.size() > 1 else {"ok":true,"value":0}
		if not selection.ok: return selection
		var cursor: int = selection.value
		for candidate: Dictionary in choices:
			cursor -= int(candidate.weight)
			if cursor < 0: w.profile = candidate.profile; break
		w.profile_model = p.profiles[w.profile].duplicate(true); w.phase = "matching"
	if w.phase == "matching":
		var matches := _matching(actor,w.profile_model.family,[w.profile])
		if not matches.is_empty() and w.profile_model.reexposure == "redundant": return _result("redundant")
		if not matches.is_empty() and w.profile_model.reexposure in ["refresh","accumulate"]:
			return _extend_course(actor,matches.front())
		if w.profile_model.reexposure == "replace":
			for id: String in matches:
				var removed := _remove(actor,id,w.operation+"-replace-"+id,false)
				if not removed.ok: return removed
				w.interrupted = w.get("interrupted",false) or removed.get("interrupted",false) or removed.get("terminal",false)
				if _core.get_ref().snapshot().status == "dead": return _result("session-terminal")
		if _states.get(actor,{}).size() >= 128 or _serial >= 9007199254740990:
			if w.source.kind == "weapon": return fail("Weapon exposure awaits condition capacity.")
			return _result("condition-capacity")
		w.phase = "onset"
	if w.phase == "onset":
		var onset := _roll(w.profile_model.onset)
		if not onset.ok: return onset
		w.onset = onset.value; w.phase = "count"
	if w.phase == "count":
		var ticks := _roll(w.profile_model.ticks) if not w.profile_model.until_cured else {"ok":true,"value":-1}
		if not ticks.ok: return ticks
		w.remaining = ticks.value; w.phase = "create"
	if w.phase == "create":
		if _states.get(actor,{}).size() >= 128 or _serial >= 9007199254740990:
			if w.source.kind == "weapon": return fail("Weapon exposure awaits condition capacity.")
			return _result("condition-capacity")
		var clock: Dictionary = _core.get_ref().calendar.query(); var life: Dictionary = w.profile_model
		var span := _span(int(w.onset),life)
		if not span.ok: return span
		var first: Dictionary
		if life.alignment == "next-boundary":
			var period: int = int(life.unit_ms)*int(life.cadence)
			var delta: int = period-int(clock.timestamp)%period
			if int(clock.timestamp) > Calendar.MAX-delta-1: return fail("Next condition boundary exceeds the supported endpoint.")
			first = _add(int(clock.timestamp)+delta,0,span)
		else: first = _add(int(clock.timestamp),int(clock.fraction),span)
		if not first.ok: return first
		_serial += 1; var id := "condition-"+str(_serial)
		var state := "active" if life.alignment == "relative" and int(w.onset) == 0 else "waiting"
		if not _states.has(actor): _states[actor] = {}
		_states[actor][id] = {"id":id,"order":_serial,"profile":w.profile,"model":life.duplicate(true),"signature":Hash.digest(life),"source":w.source.duplicate(true),"state":state,"next_ms":int(first.whole),"next_fraction":int(first.fraction),"remaining":int(w.remaining),"sequence":0,"knowledge":life.knowledge.initial}
		w.id = id; w.phase = "initial" if state == "active" else "finish"; _publish(actor)
	if w.phase == "initial":
		var advanced := _advance(actor,w.id,w.operation+"-initial")
		if not advanced.ok: return advanced
		w.interrupted = w.get("interrupted",false) or advanced.interrupted
		_event.clear(); w.phase = "finish"
	return _result("applied",1)
func release(operation: String) -> Dictionary:
	if _busy or _application.get("operation") != operation or _application.get("phase") != "done": return fail("Exact completed condition application required.")
	_application.clear(); return maintenance()
func attribute_request_current(request: Dictionary) -> bool: return _busy and not _attribute.is_empty() and _attribute == request
func vital_operation_current(request: Dictionary) -> bool:
	if not _busy: return false
	if contacts.work.get("phase") == "drain": return contacts.work.get("vital") == request
	return _event.get("vital") == request and _event.get("phase") in ["intake","consequence","release"]
func consequence_current(request: Dictionary, result: Dictionary) -> bool:
	if not vital_operation_current(request): return false
	return (contacts.work if contacts.work.get("phase") == "drain" else _event).get("result") == result
func physical_resource_handoff(request: Dictionary) -> Dictionary:
	if not vital_operation_current(request) or contacts.work.get("request",{}).is_empty(): return {}
	return _core.get_ref().physical.resource_handoff_context(self,contacts.work.request)
func source_attribution(scope: String, actor: String, id: String) -> Dictionary:
	if not ready() or scope != _scope or not _states.get(actor,{}).has(id): return fail("Current recorded condition attribution required.")
	var current: Dictionary = _core.get_ref().actors.vital_projection(scope,actor)
	if not current.ok: return current
	var r: Dictionary = _states[actor][id]
	return {"ok":true,"value":{"source":r.source.caster,"cause":r.model.family,"component":r.profile}}
func attribute_consequence_context(scope: String, actor: String, operation: String, source: String) -> Dictionary:
	if not attribute_request_current(_attribute) or _attribute.get("session") != scope or _attribute.get("actor") != actor or _attribute.get("operation") != operation or _attribute.get("source") != source: return fail("Exact current condition attribute consequence required.")
	var attribution := source_attribution(scope,actor,source)
	if not attribution.ok: return attribution
	var physical := {}
	if not contacts.work.get("request",{}).is_empty(): physical = _core.get_ref().physical.resource_handoff_context(self,contacts.work.request)
	return {"ok":true,"attribution":attribution.value,"physical":physical}
func _attribute_change(actor: String, r: Dictionary, operation: String, payload: Dictionary, amount: int) -> Dictionary:
	var a: RefCounted = _core.get_ref().timed_effects.attribute_damage
	if _attribute.is_empty(): _attribute = {"session":_scope,"actor":actor,"operation":operation,"source":r.id,"attribute":payload.target,"amount":amount,"healable":payload.healable,"origin":{"profile":r.profile,"signature":r.signature,"kind":r.model.family}}
	var result: Dictionary = a.damage_source(self,_attribute) if payload.action == "penalty" else a.bonus_source(self,_attribute)
	if not result.ok: return result
	var released: Dictionary = a.release(self,operation)
	if released.ok: _attribute.clear()
	return result if released.ok else released
func _remove(actor: String, id: String, operation: String, positives_only: bool) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if actor == c.player_actor and c.snapshot().status == "dead":
		return _retire_dead_recipient(actor)
	if not _states.get(actor,{}).has(id) and _attribute.is_empty(): return {"ok":true}
	if _attribute.is_empty(): _attribute = {"session":_scope,"actor":actor,"operation":operation,"source":id,"positives_only":positives_only}
	var a: RefCounted = _core.get_ref().timed_effects.attribute_damage
	var removed: Dictionary = a.remove_source(self,_attribute)
	if not removed.ok: return removed
	var released: Dictionary = a.release(self,operation)
	if not released.ok: return released
	_attribute.clear()
	# Removing a masking bonus can itself confirm death. Finish retirement at
	# this boundary; replacement/cure must not start new work in that session.
	if actor == c.player_actor and c.snapshot().status == "dead": return _retire_dead_recipient(actor)
	if not positives_only and _states.get(actor,{}).has(id): _states[actor].erase(id); _publish(actor)
	return removed
func _retire_dead_recipient(actor: String) -> Dictionary:
	# CHAR owns the terminal numeric snapshot. Its vital request has already
	# released; retire MAGIC facts without republishing a deceased actor.
	var retired: Dictionary = _core.get_ref().timed_effects._retire_recipient(actor)
	if not retired.ok: return retired
	_states.erase(actor); _dirty.erase(actor); _retire_pending.erase(actor); _publish(actor)
	return {"ok":true,"terminal":true,"interrupted":true}
func _advance(actor: String, id: String, operation: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _event.is_empty():
		if not _states.get(actor,{}).has(id): return fail("Current condition event source required.")
		_event = {"actor":actor,"id":id,"operation":operation,"phase":"roll","index":0,"actual":0,"interrupted":false,"record":_states[actor][id].duplicate(true)}
	elif _event.operation != operation: return fail("Finish the preceding condition event.")
	var w: Dictionary = _event
	if w.phase == "done": return {"ok":true,"actual":w.actual,"interrupted":w.interrupted}
	var r: Dictionary = w.record; var p: Dictionary = r.model
	if w.phase == "roll":
		# One draw per illness per day for stock disease. Only authored
		# nonconstant payload ranges below need additional draws.
		var value := _roll(p.tick_roll)
		if not value.ok: return value
		w.roll = value.value; w.phase = "payload"
	while w.index < p.payloads.size() and w.phase != "finish":
		var payload: Dictionary = p.payloads[w.index]
		if w.phase == "payload":
			var roll := _roll(payload.roll)
			if not roll.ok: return roll
			w.amount = int(w.roll)*int(roll.value)*int(payload.scale); w.phase = "attribute" if payload.kind == "attribute" else "intake"
		var child: String = "condition-work-"+Hash.digest([operation,int(w.index)])
		if w.phase == "attribute":
			var result := _attribute_change(actor,r,child,payload,int(w.amount))
			if not result.ok: return result
			w.interrupted = w.interrupted or result.get("interrupted",false) or result.get("terminal",false)
			w.phase = "next"
		if w.phase == "intake":
			if not w.has("vital"):
				var boundary: Dictionary = c.provider.magic_actor_boundary({"session":_scope,"actor":actor})
				if not boundary.ok: return boundary
				var vital: Dictionary = c.actors.vital_projection(_scope,actor)
				if not vital.ok or vital.zero_health: w.interrupted = actor == c.player_actor; w.phase = "finish"; break
				w.vital = {"schema":"vital-intake-v1","session":_scope,"actor":actor,"caller":"magic-condition","operation":child,"content":vital.content,"revision":vital.revision,"pool":payload.target,"unit":"internal-64" if payload.target == "fatigue" else payload.unit,"action":payload.action,"amount":int(w.amount),"attribution":{"source":r.source.caster,"cause":p.family,"component":r.profile}}
			var admitted: Dictionary = c.resource_consequences.admit(self,w.vital)
			if not admitted.ok: return admitted
			if not admitted.get("allowed",false):
				var reason: String = admitted.get("reason","Required condition resource consequence is unsupported.")
				if r.source.kind != "weapon" or reason != "unsupported-npc-fatigue-depletion": return fail(reason)
				# CHAR-022-D07 declines this fatigue operation before intake.
				# The exposure is already admitted. Finish this payload once
				# so neither COMBAT nor a later calendar tick waits forever.
				w.erase("vital")
				w.index += 1
				w.phase = "payload"
				c.diagnostic.emit(reason)
				continue
			var result: Dictionary = c.actors.vital_intake(self,w.vital)
			if not result.ok: return result
			w.result = result; w.phase = "consequence"
			if faults.get("after_intake",false): faults.erase("after_intake"); return fail("Committed condition payload awaits its exact result.")
		if w.phase == "consequence":
			var consequence: Dictionary = c.resource_consequences.settle(self,w.vital,w.result)
			if not consequence.ok: return consequence
			w.interrupted = w.interrupted or consequence.get("interrupted",false) or consequence.get("terminal",false)
			if actor == c.player_actor and payload.target == "health" and payload.action == "damage" and int(w.result.applied) > 0 and c.rest.active(): w.interrupted = true
			w.actual += int(w.result.applied); w.phase = "release"
		if w.phase == "release":
			if w.result.get("phase") != "dead" and not w.get("acknowledged",false):
				var acknowledged: Dictionary = c.actors.acknowledge_vital(self,w.vital)
				if not acknowledged.ok: return acknowledged
				w.acknowledged = true
			var released: Dictionary = c.actors.release_vital(self,w.vital)
			if not released.ok: return released
			w.erase("vital"); w.erase("result"); w.erase("acknowledged"); w.phase = "next"
		if w.phase == "next":
			w.index += 1; w.phase = "payload"
			var vital: Dictionary = c.actors.vital_projection(_scope,actor)
			if not vital.ok or vital.zero_health: w.interrupted = actor == c.player_actor; w.phase = "finish"; break
	if w.phase != "finish": w.phase = "finish"
	if not w.has("final"):
		var vital: Dictionary = c.actors.vital_projection(_scope,actor)
		var alive: bool = vital.get("ok",false) and not vital.get("zero_health",true) and not _retire_pending.has(actor)
		var final: Dictionary = r.duplicate(true)
		if alive:
			final.state = "active"; final.sequence = int(final.sequence)+1
			if int(final.remaining) > 0: final.remaining = int(final.remaining)-1
			if p.knowledge.identify_on_tick: final.knowledge = "identified"
			elif final.knowledge == "hidden": final.knowledge = "symptomatic"
			if int(final.remaining) == 0:
				final.state = "residual"; final.next_ms = Calendar.MAX; final.next_fraction = 0
			else:
				var span := _span(int(p.cadence),p)
				if not span.ok: return span
				var next := _add(int(final.next_ms),int(final.next_fraction),span)
				if not next.ok: return next
				final.next_ms = int(next.whole); final.next_fraction = int(next.fraction)
		w.final = final; w.alive = alive
		w.remove = not alive or (int(final.remaining) == 0 and p.completion == "clear")
		w.cleanup = not alive or int(final.remaining) == 0
	if w.cleanup and not w.get("cleaned",false):
		var removed := _remove(actor,id,operation+"-complete",not w.remove)
		if not removed.ok: return removed
		w.interrupted = w.interrupted or removed.get("interrupted",false) or removed.get("terminal",false)
		w.cleaned = true
	# Cleanup can remove a masking bonus and confirm death after this event's
	# candidate was prepared. Never republish its residue or notify as alive.
	if c.snapshot().status == "dead": w.alive = false; w.remove = true; w.interrupted = true
	if not w.get("published",false):
		if not w.remove:
			if not _states.has(actor): _states[actor] = {}
			_states[actor][id] = w.final.duplicate(true); _publish(actor)
		w.published = true
		if w.alive and actor == c.player_actor: symptom.emit({"session":_scope,"actor":actor,"text":p.knowledge.symptoms,"family":p.family})
	w.phase = "done"
	return {"ok":true,"actual":w.actual,"interrupted":w.interrupted}

func _due_at(r: Dictionary) -> int: return int(r.next_ms)+(1 if int(r.next_fraction) > 0 and int(r.next_ms) < Calendar.MAX else 0)
func next_due(packet: Dictionary) -> int:
	var due: int = mini(_next_advance,_next_freeze) if packet.get("reason") == "eligible-simulation" else _next_advance
	return due if due <= int(packet.endpoint) else Calendar.MAX
func apply_due(owner: Object, packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.timed_effects or not owner.condition_dispatch_current(packet) or _busy or not ready(): return fail("Qualified timed-owner condition dispatch required.")
	if _due.is_empty():
		var selected := []
		for actor: String in _deadlines:
			if mini(int(_deadlines[actor].advance),int(_deadlines[actor].freeze) if packet.get("reason") == "eligible-simulation" else Calendar.MAX) > int(packet.timestamp): continue
			for r: Dictionary in _states[actor].values():
				if r.state != "residual" and (r.model.simulated == "advance" or packet.get("reason") == "eligible-simulation") and _due_at(r) <= int(packet.timestamp): selected.append({"actor":actor,"id":r.id,"order":r.order})
		selected.sort_custom(func(a,b): return a.actor < b.actor if a.actor != b.actor else int(a.order) < int(b.order))
		if selected.is_empty(): return fail("Assigned condition deadline is stale.")
		_due = {"packet":packet.duplicate(true),"selected":selected[0],"operation":"condition-due-"+Hash.digest([selected[0],packet.timestamp,_revision])}
	elif _due.packet != packet: return fail("Finish the assigned condition dispatch.")
	if _due.has("outcome"): return _due.outcome.duplicate(true)
	_busy = true
	var advanced := _advance(_due.selected.actor,_due.selected.id,_due.operation)
	_busy = false
	if not advanced.ok: return advanced
	var outcome: Dictionary = packet.duplicate(true)
	outcome.kind = "interrupted" if advanced.interrupted or c.snapshot().status == "dead" else "completed"
	_due.outcome = outcome; return outcome.duplicate(true)
func due_outcome(packet: Dictionary) -> Dictionary:
	if _due.is_empty():
		var result: Dictionary = packet.duplicate(true); result.kind = "not-applied"; result["retry_authorized"] = true; return result
	if _due.get("packet") != packet: return fail("Current settled condition dispatch required.")
	return _due.outcome.duplicate(true) if _due.has("outcome") else apply_due(_core.get_ref().timed_effects,packet)
func release_due(owner: Object, packet: Dictionary) -> Dictionary:
	if owner != _core.get_ref().timed_effects or not owner.condition_dispatch_current(packet,true) or _due.get("packet") != packet or not _due.has("outcome") or _busy: return fail("Exact settled condition dispatch required.")
	_due.clear(); _event.clear(); return maintenance()
func modifiers_changed(actor: String) -> void:
	_dirty[actor] = true
	if not _busy and _event.is_empty() and _application.is_empty(): maintenance()
func maintenance() -> Dictionary:
	if _busy or not _event.is_empty() or not _application.is_empty(): return {"ok":true}
	for actor: String in _retire_pending.keys():
		_states.erase(actor); _dirty.erase(actor); _publish(actor); _retire_pending.erase(actor)
	for actor: String in _dirty.keys():
		if not _states.has(actor): continue
		for id: String in _states[actor].keys():
			if _states[actor][id].state != "residual": continue
			var remaining: Dictionary = _core.get_ref().timed_effects.attribute_damage.source_remaining(actor,id)
			if not remaining.ok: return remaining
			if int(remaining.negative) == 0 and int(remaining.positive) == 0: _states[actor].erase(id); _publish(actor)
	_dirty.clear(); return {"ok":true}
func actor_removed(scope: String, actor: String) -> void:
	if scope != _scope: return
	_retire_pending[actor] = true; maintenance()
func actor_defeated(event: Dictionary) -> void:
	if event.get("session") == _scope and (_states.has(event.actor) or _application.get("actor") == event.actor or _event.get("actor") == event.actor): _retire_pending[event.actor] = true
func _reindex(actor: String) -> void:
	var next := {"advance":Calendar.MAX,"freeze":Calendar.MAX}
	for r: Dictionary in _states.get(actor,{}).values():
		if r.state != "residual": next[r.model.simulated] = mini(int(next[r.model.simulated]),_due_at(r))
	if _states.has(actor): _deadlines[actor] = next
	else: _deadlines.erase(actor)
	_next_advance = Calendar.MAX; _next_freeze = Calendar.MAX
	for row: Dictionary in _deadlines.values():
		_next_advance = mini(_next_advance,int(row.advance)); _next_freeze = mini(_next_freeze,int(row.freeze))
func rebuild_index() -> void:
	_deadlines.clear(); _next_advance = Calendar.MAX; _next_freeze = Calendar.MAX
	for actor: String in _states: _reindex(actor)
func time_committed(owner: Object, event: Dictionary) -> void:
	if owner != _core.get_ref().timed_effects or not owner.condition_time_current(event) or event.get("session") != _scope or event.get("reason") == "eligible-simulation": return
	var elapsed: int = int(event.new)-int(event.old)
	for actor: String in _states:
		var moved := false
		for r: Dictionary in _states[actor].values():
			if r.state != "residual" and r.model.simulated == "freeze": r.next_ms += elapsed; moved = true
		if moved: _reindex(actor)
func disclosed_effects_revision(scope: String, actor: String) -> int:
	return _revision if scope == _scope and actor == _core.get_ref().player_actor else -1
func disclosed_effects(scope: String, actor: String) -> Dictionary:
	if disclosed_effects_revision(scope,actor) < 0: return {}
	var groups := []
	for r: Dictionary in _states.get(actor,{}).values():
		if r.knowledge == "hidden": continue
		var identified: bool = r.knowledge == "identified"
		# Presentation is locked with the session, independent of the captured
		# condition model. Waiting records cannot acquire a slot through policy.
		if _compact_families.is_empty():
			var view: Dictionary = _core.get_ref().actors.definitions.query("actor.baseline","vitals","player")
			if view.ok:
				for family in ["disease","poison"]:
					_compact_families[family] = view.record.value.get(family+"_icons",false)
		var compact: bool = r.state != "waiting" and _compact_families.get(r.model.family,false)
		groups.append({"id":"condition/"+r.id,"label":r.model.label if identified else ("Poison symptoms" if r.model.family == "poison" else "Illness symptoms"),"icon":"","compact":compact,"components":[{"id":r.id,"label":r.state.capitalize() if identified else "Symptoms","lifetime":"Repairable effects remain" if r.state == "residual" else "Treatment may be needed","effective":true,"suppressed":false,"warning":false}]})
	return {"schema":"disclosed-effects-v1","revision":_revision,"groups":groups}
func status_current(scope: String, version: int) -> bool: return version == 1 and scope == _scope and ready()
func _status_message(r: Dictionary, locale: String) -> String:
	var policy: Dictionary = r.model.knowledge
	if r.knowledge == "identified" and r.state == "active" and policy.has("status_record"):
		# The daily HUD cue stays generic. Resolve a diagnosis only when
		# requested for a disclosed illness, in the current display language.
		var definitions: RefCounted = _core.get_ref().magic.definitions
		var translated := preload("res://scripts/save/presentation.gd").text(definitions,locale,"condition."+r.profile,"",{},"status")
		if not translated.is_empty() and translated.length() <= 1000: return translated
		var read: Dictionary = definitions.point_query(Rules.DOMAIN,{"status_record":int(policy.status_record)})
		if read.ok: return read.text
	var label: String = r.model.label if r.knowledge == "identified" else ("Poison symptoms" if r.model.family == "poison" else "Illness symptoms")
	var treatment := "Repairable effects remain." if r.state == "residual" else "Treatment may be needed."
	return label+": "+policy.symptoms+" "+treatment

func status_read(packet: Dictionary) -> Dictionary:
	if packet.get("session") != _scope or packet.get("actor") != _core.get_ref().player_actor or packet.get("section") != "conditions" or packet.get("version") != 1: return {"kind":"unknown"}
	var messages := []
	var rows: Array = _states.get(packet.actor,{}).values()
	if rows.size() > 1: rows.sort_custom(func(a: Dictionary,b: Dictionary): return a.order < b.order)
	for r: Dictionary in rows:
		if r.knowledge == "hidden": continue
		var message := _status_message(r,packet.get("locale","en"))
		# DFU adds a blank line between complete paragraphs. Pack short
		# messages within the existing v1 bounds, including all 17 diseases.
		if not messages.is_empty() and messages[-1].length()+2+message.length() <= 1000:
			messages[-1] += "\n\n"+message
			continue
		if messages.size() == 15:
			messages.append("Other symptoms are also present."); break
		messages.append(message)
	# Hidden incubation is not diagnosed by merely opening Status. This is a
	# knowledge projection, so the absence of disclosed symptoms is intentional.
	return {"kind":"known","revision":_revision+1,"healthy":messages.is_empty(),"messages":messages}
func retire(scope: String) -> void:
	if scope != _scope: return
	_compact_families.clear()
	for d in [_states,_models,_profiles,_application,_event,_due,_attribute,_dirty,_retire_pending,_deadlines,faults]: d.clear()
	_scope = ""; _serial = 0; _revision = 0; _content = -1; _busy = false
	_next_advance = Calendar.MAX; _next_freeze = Calendar.MAX
	contacts.retire()

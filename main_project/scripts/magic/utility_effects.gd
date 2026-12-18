extends RefCounted
## Read-only current utility projections and accepted offensive source cleanup.
## Processing state lasts only until the associated removal consumer releases it.
var _core: WeakRef
var _timed: WeakRef
var _removal := {}
var _social := {}
var faults := {} # Failure-only DEV seam; never DATA, grants or native state.
var measure_reads := false # Opt-in DEV totals; caller resets/releases each sample.
var read_costs := {}
func _init(core: RefCounted, timed: RefCounted) -> void:
	_core = weakref(core); _timed = weakref(timed)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"utility_recovery","reason":reason}
func capture_ready() -> bool: return _removal.is_empty() and _social.is_empty()
func retire() -> void: _removal.clear(); _social.clear(); faults.clear(); measure_reads = false; read_costs.clear()
func concealment(actor: String) -> Dictionary:
	var live: Dictionary = _timed.get_ref()._live
	if live.has(actor): return live[actor].concealment.duplicate()
	return {"invisibility":false,"chameleon":false,"shadow":false}

func language_bonus(actor: String) -> int:
	var best := 0
	for record: Dictionary in _timed.get_ref()._states.get(actor,{}).values():
		if record.model.action == "comprehend-languages": best = maxi(best,int(record.power))
	return best
func counter(actor: String, family: String) -> bool:
	var started := Time.get_ticks_usec() if measure_reads else 0
	var c: RefCounted = _core.get_ref()
	var read: Dictionary = c.enemies.utility_actor(c.snapshot().session,actor)
	if measure_reads:
		read_costs.calls = int(read_costs.get("calls",0))+1
		read_costs.usec = int(read_costs.get("usec",0))+Time.get_ticks_usec()-started
	return read.ok and family in read.counters
func ai_useful(caster: String, target: String, entry: Dictionary, purpose: Dictionary, source: Dictionary = {}, component := 0) -> bool:
	var t: RefCounted = _timed.get_ref()
	var p: Dictionary = t.model(entry.effect).get("value",{})
	if caster != target or purpose.purpose != "buff-self" or p.get("action") not in ["light","invisibility","chameleon","shadow","detection"]: return false
	var now: int = _core.get_ref().calendar.query().timestamp
	var source_key: String = t._source(source,entry,100,component) if not source.is_empty() else ""
	var matched := false
	for r: Dictionary in t._states.get(target,{}).values():
		var matches: bool = r.source == source_key if not source_key.is_empty() else r.effect == entry.effect
		matched = matched or matches
		if matches and t._due(r)-now > int(t._span(int(p.warning_units),p.timing_profile).whole): return false
	if t._states.get(target,{}).size() >= 128 and not (matched and p.stacking in ["extend","refresh","replace"]): return false
	return true
func social_eligible(target: String, profile: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if target == c.player_actor: return {"ok":true,"eligible":false}
	var actor: Dictionary = c.enemies.utility_actor(c.snapshot().session,target)
	if not actor.ok: return actor
	return {"ok":true,"eligible":actor.categories.any(func(category): return category in profile.social.categories)}
func social_apply(payload: Dictionary, entry: Dictionary, target: String, operation: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.health_effects.utility_operation_current(operation,target): return fail("Exact admitted social effect required.")
	var model: Dictionary = c.health_effects.model(entry.effect)
	if not model.ok: return model
	var eligible := social_eligible(target,model.value)
	if not eligible.ok: return eligible
	if not eligible.eligible: return {"ok":true,"actual":0,"kind":"ineligible"}
	_social = {"operation":operation,"target":target,"caster":payload.caster,"effect":entry.effect,"policy":model.value.social.duplicate(true)}
	var applied: Dictionary = c.sensing.pacify(self,payload.session,_social)
	_social.clear()
	return applied
func social_current(request: Dictionary) -> bool: return not _social.is_empty() and _social == request
func removal_current(request: Dictionary) -> bool: return not _removal.is_empty() and _removal == request
func finish_pending() -> Dictionary:
	if _removal.is_empty(): return {"ok":true}
	var t: RefCounted = _timed.get_ref()
	var result: Dictionary = t.remove_contributions(self,_removal)
	if not result.ok: return result
	var released: Dictionary = t.release_removal(self,_removal)
	if released.ok: _removal.clear()
	return released
func break_concealment(actor: String, operation: String, trigger: String) -> Dictionary:
	var t: RefCounted = _timed.get_ref()
	if _removal.is_empty():
		var ids := []
		for r: Dictionary in t._states.get(actor,{}).values():
			if r.model.action not in ["invisibility","chameleon","shadow"]: continue
			if r.model.concealment.get("break_"+trigger,false): ids.append(r.id)
		if ids.is_empty(): return {"ok":true}
		_removal = {"session":t._scope,"actor":actor,"operation":"conceal-"+operation.sha256_text(),"ids":ids}
	elif _removal.actor != actor or _removal.operation != "conceal-"+operation.sha256_text(): return fail("A previous offensive cleanup needs recovery.")
	return finish_pending()
## Initial source acceptance is distinct from later pulses. In particular
## a duration extension may have no second immediate vital delta.
static func hostile_application(event: Dictionary) -> bool:
	return not event.get("periodic",false) and event.get("accepted",false) and event.get("hostile",true) and not event.get("absorbed",false) and int(event.modified) > 0 and event.action in ["damage","drain","paralysis","silence","damage-over-time","drain-attribute","poison","disease","soul-trap","banish"]

# A later pulse may still alert an unprotected recipient. It is never a
# second source application or a reason to remove newly established peace.
static func hostile_reaction(event: Dictionary) -> bool:
	if event.get("periodic",false): return event.action == "damage" and int(event.actual) > 0
	return hostile_application(event)

func magic_relationship_outcome(event: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.health_effects.outcome_current(event): return fail("Current accepted magical outcome required.")
	if hostile_application(event):
		return c.sensing.break_peace(self,event.session,event.target,event.caster)
	return {"ok":true}
func release_magic_outcome(event: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.health_effects.outcome_current(event): return fail("Current accepted magical outcome required.")
	if hostile_application(event): return break_concealment(event.caster,event.operation,"magic")
	return {"ok":true}
func physical_outcome(event: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if event.session != c.snapshot().session or not c.physical.outcome_current(event): return fail("Exact current settled COMBAT result required.")
	if int(event.component.D0) <= 0: return {"ok":true}
	var peace: Dictionary = c.sensing.break_peace(self,event.session,event.target,event.actor)
	if not peace.ok: return peace
	return break_concealment(event.actor,event.operation,"physical")
func presentation(scope: String, actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref(); var t: RefCounted = _timed.get_ref()
	if scope != c.snapshot().session or not c.snapshot().ready: return fail("Current ready utility scope required.")
	if faults.get("projection",false): return fail("Required current detection query unavailable.")
	var lights := []; var detectors := []; var records: Dictionary = t._states.get(actor,{})
	var families := {}
	for id: String in t.effective_ids(records):
		var r: Dictionary = records[id]
		if r.model.action == "light" and not families.has("light"):
			lights.append({"source":id,"profile":r.model.light.duplicate(true)}); families.light = true
		elif r.model.action == "detection": detectors.append(r.model.detector)
	if detectors.is_empty(): return {"ok":true,"lights":lights,"subjects":[],"refresh_ms":100}
	var refresh_ms := 1000
	for d: Dictionary in detectors: refresh_ms = mini(refresh_ms,int(d.refresh_ms))
	var current: Dictionary = c.world.encounter_context(scope)
	if not current.ok: return current
	var ticket: Dictionary = c.world.native_layout_ticket(current.layout)
	var origin: Dictionary = c.sensing._pose(actor,ticket)
	if not origin.ok: return origin
	var subjects := []; var seen := {}
	var candidates := []
	for id: String in c.enemies.sensory_roster(scope):
		if id == actor: continue
		var npc: Dictionary = c.enemies.utility_actor(scope,id)
		if not npc.ok: return npc
		if npc.layout_ticket != ticket: continue
		var pose: Dictionary = c.sensing._pose(id,ticket)
		if not pose.ok: return pose
		candidates.append({"id":id,"position":pose.position,"kind":"actor","enemy":npc.enemy,"tags":npc.tags,"magic":not t._states.get(id,{}).is_empty() or not c.object_spells.souls._marks.get(id,{}).is_empty()})
	var loot_query: Dictionary = c.world.utility_loot(scope,ticket)
	if not loot_query.ok: return loot_query
	candidates.append_array(loot_query.subjects)
	for detector: Dictionary in detectors:
		for subject: Dictionary in candidates:
			if origin.position.distance_to(subject.position) >= float(detector.range): continue
			var eligible: bool = subject.get(detector.filter,false) if detector.filter != "tags" else subject.get("tags",[]).any(func(tag): return tag in detector.tags)
			if not eligible: continue
			if detector.line_of_sight:
				var path: Dictionary = c.enemies.placement.assembly.sensory_path(ticket,origin.eye,subject.position,[],false)
				if not path.ok: return path
				if not path.clear: continue
			var key: String = subject.id+"/"+detector.category
			if not seen.has(key):
				seen[key] = subjects.size(); subjects.append({"id":subject.id,"category":detector.category,"position":subject.position,"presentations":detector.presentations.duplicate(),"color":detector.color.duplicate()})
			else:
				for representation: String in detector.presentations:
					if representation not in subjects[seen[key]].presentations: subjects[seen[key]].presentations.append(representation)
	return {"ok":true,"lights":lights,"subjects":subjects,"refresh_ms":refresh_ms}

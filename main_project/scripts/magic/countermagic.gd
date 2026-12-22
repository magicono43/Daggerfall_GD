extends RefCounted
## Interception decisions live in the current health delivery. Only an unresolved
## paid picker lives here; current surviving source provenance lives in timed MAGIC.
const D = preload("res://scripts/magic/definitions.gd")
const Rules = preload("res://scripts/data/counter_rules.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
var _owner: WeakRef
var _choice := {}
var _removing := {}
var _hold := 0
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"counter_recovery","reason":reason}
func core() -> RefCounted: return _owner.get_ref()._core.get_ref()
func model(id: String) -> Dictionary:
	var r: Dictionary = core().magic.definitions.query(Rules.DOMAIN,"profiles",id)
	if not r.ok or r.record.value.kind != "effect": return fail("Required cure/dispel model missing: "+id)
	return {"ok":true,"value":r.record.value.value.merged({"family":"counter"},true).duplicate(true)}
func policy() -> Dictionary:
	var r: Dictionary = core().magic.definitions.query(Rules.DOMAIN,"profiles","default")
	if not r.ok: return r
	# Preserve the relative order and permissions of pre-resistance v1 mods.
	var p: Dictionary = r.record.value.value
	if not p.order.has("resistance"):
		p = p.duplicate(true)
		p.order.append("resistance")
	return {"ok":true,"value":p}
func capture_ready() -> bool: return _choice.is_empty() and _removing.is_empty()
func retire() -> void: _close(); _removing.clear()
func _close() -> void:
	_choice.clear()
	var held := _hold; _hold = 0
	if held != 0: core().gates.release(held,"dispel-choice")
func chance(actor: String, action: String, incoming: Dictionary, self_cast: bool) -> Dictionary:
	var c := core(); var records: Dictionary = c.timed_effects._states.get(actor,{})
	var level := {}
	var best := 0; var source := ""
	# Counter eligibility precedes strongest selection. No full status sort or
	# caster skill projection for an absent or captured-power defense.
	for id: String in records:
		var r: Dictionary = records[id]
		if r.model.action != action or incoming.school not in r.model.counter.schools or (self_cast and not r.model.counter.self): continue
		var amount := int(r.power)
		if action == "spell-absorption":
			if level.is_empty():
				level = c.actors.magic_context(c.snapshot().session,actor,[])
				if not level.ok: return level
			amount = Math.scaled(Math.chance(r.counter.chance,int(level.level)),int(r.percentage))
		if source.is_empty() or amount > best or (amount == best and r.order < records[source].order): best = amount; source = id
	return {"ok":true,"percent":best,"source":source}
func intercept(state: Dictionary, payload: Dictionary, entry: Dictionary, profile: Dictionary, stage: String, policy_value: Dictionary) -> Dictionary:
	var h: RefCounted = _owner.get_ref(); var c := core(); var w: Dictionary = state.current
	var permissions: Dictionary = policy_value.permissions.get(entry.effect,{})
	if not permissions.get(stage,true): return {"ok":true,"kind":"continue"}
	if stage == "resistance" and payload.selection.settings.target == "self": return {"ok":true,"kind":"continue"}
	if stage == "reflection" and (int(w.get("bounces",0)) >= int(policy_value.reflection_limit) or w.target == w.get("sender",payload.caster)): return {"ok":true,"kind":"continue"}
	if not w.has("interceptions"): w.interceptions = {}
	if w.interceptions.has(stage): return w.interceptions[stage].duplicate(true)
	var q := chance(w.target,"spell-"+stage,profile,w.target == w.get("sender",payload.caster))
	if not q.ok: return q
	var amount := 0
	# Pricing a component and checking refund capacity only matter if an
	# incumbent or the current career ability can receive that refund.
	var career: bool = stage == "absorption" and absorbs(profile.school,int(w.defender.career.spell_absorption),c.timed_effects.career.in_light())
	if stage == "absorption" and (not q.source.is_empty() or career):
		var single: Dictionary = payload.selection.settings.duplicate(true); single.effects = [entry]
		var value: Dictionary = c.casting.quote(w.target,single)
		if not value.ok: return value
		amount = maxi(int(h._policy.absorption_minimum),int(value.cost))
		var v: Dictionary = c.actors.vital_projection(payload.session,w.target)
		if not v.ok: return v
		if not refund_fits(v,amount,w.target == payload.caster,int(state.get("budget",0))):
			w.interceptions[stage] = {"ok":true,"kind":"continue"}; return w.interceptions[stage]
	var accepted := false
	if not q.source.is_empty():
		var roll: Dictionary = h._roll(1,100)
		if not roll.ok: return roll
		accepted = int(roll.value) <= int(q.percent)
		q["roll"] = roll.value
	# Try deterministic career absorption after the incumbent, without another draw.
	if career: accepted = true
	var result := {"ok":true,"kind":stage if accepted else "continue","amount":amount,"source":q.source,"decision":q}
	w.interceptions[stage] = result.duplicate(true)
	return result
static func refund_fits(vital: Dictionary, amount: int, self_cast: bool, budget: int) -> bool:
	return amount > 0 and int(vital.maximum.magicka)-int(vital.current.magicka) >= amount and (not self_cast or budget >= amount)

static func absorbs(school: String, flags: int, light: bool) -> bool:
	return school == "destruction" and (flags & (5 if light else 6)) != 0

func bundles(scope: String, actor: String) -> Dictionary:
	var c := core()
	if scope != c.snapshot().session: return fail("Current source scope required.")
	var groups := {}
	for r: Dictionary in c.timed_effects._states.get(actor,{}).values():
		if not r.model.get("dispellable",false) or r.origin.kind != "spell": continue
		var key: String = r.origin.bundle
		if not groups.has(key):
			var spell: Dictionary = c.magic.definition(r.spell)
			groups[key] = {"id":key,"label":spell.spell.name if spell.ok and r.caster == actor else "External magical effect","caster":r.caster,"level":int(r.origin.level),"components":[]}
		if groups[key].caster != r.caster or groups[key].level != int(r.origin.level): return fail("Mixed source provenance within one dispellable bundle.")
		groups[key].components.append(r.id)
	for r: Dictionary in c.timed_effects.attribute_damage._states.get(actor,{}).values():
		if not r.dispellable or r.source.kind != "spell": continue
		var key: String = r.source.bundle
		if not groups.has(key): groups[key] = {"id":key,"label":r.source.label if r.source.caster == actor else "External magical effect","caster":r.source.caster,"level":int(r.source.level),"components":[]}
		if groups[key].caster != r.source.caster or groups[key].level != int(r.source.level): return fail("Mixed source provenance within one dispellable bundle.")
		groups[key].components.append(r.id)
	var souls: Dictionary = c.object_spells.souls.dispellable(actor)
	if not souls.ok: return souls
	for r: Dictionary in souls.marks:
		var key: String = r.bundle
		if not groups.has(key):
			var spell: Dictionary = c.magic.definition(r.spell)
			groups[key] = {"id":key,"label":spell.spell.name if spell.ok and r.caster == actor else "External magical effect","caster":r.caster,"level":int(r.level),"components":[]}
		if groups[key].caster != r.caster or groups[key].level != int(r.level): return fail("Mixed source provenance within one soul bundle.")
		groups[key].components.append(r.id)
	var ids: Array = groups.keys(); ids.sort()
	var result := []
	for id: String in ids: groups[id].components.sort(); result.append(groups[id])
	return {"ok":true,"choices":result}
func choice_projection(scope: String, actor: String) -> Dictionary:
	if _choice.is_empty() or _choice.session != scope or _choice.actor != actor: return {"ok":true,"operation":"","choices":[]}
	return {"ok":true,"kind":"dispel","operation":_choice.operation,"choices":_choice.choices.duplicate(true)}
func apply(payload: Dictionary, entry: Dictionary, target: String, operation: String) -> Dictionary:
	var h: RefCounted = _owner.get_ref(); var c := core()
	if not h.utility_operation_current(operation,target): return fail("Current admitted utility operation required.")
	var p := model(entry.effect)
	if not p.ok: return p
	if p.value.action == "recall":
		var opened: Dictionary = c.recall.open(payload,target,entry)
		return opened.merged({"actual":0,"kind":"choice"}) if opened.ok else opened
	if p.value.action == "cure-paralysis":
		var ids := []
		for r: Dictionary in c.timed_effects._states.get(target,{}).values():
			if r.model.action == "paralysis" and r.model.get("curable",false): ids.append(r.id)
		var removed := remove(payload.session,target,operation,ids)
		return removed.merged({"actual":removed.get("removed",[]).size(),"kind":"cured"}) if removed.ok else removed
	if target != payload.caster or target != c.player_actor: return fail("Dispel selection requires the player self adapter.")
	if not _choice.is_empty(): return {"ok":true,"actual":0,"kind":"choice"} if _choice.operation == operation else fail("Another utility choice is outstanding.")
	var current := bundles(payload.session,target)
	if not current.ok: return current
	_hold = c.gates.acquire_menu_pause("dispel-choice",payload.session,["save"])
	_choice = {"session":payload.session,"actor":target,"operation":operation,"choices":current.choices,"chance":Math.chance(entry.settings.chance,int(payload.power.level))}
	return {"ok":true,"actual":0,"kind":"choice"}
func removal_current(request: Dictionary) -> bool: return _removing == request and not _removing.is_empty()
func remove(scope: String, actor: String, operation: String, ids: Array) -> Dictionary:
	var c := core()
	var request := {"session":scope,"actor":actor,"operation":operation,"ids":ids}
	if not _removing.is_empty() and _removing != request: return fail("Previous removal requires recovery.")
	_removing = request
	var r: Dictionary = c.timed_effects.remove_contributions(self,request)
	if not r.ok: return r
	var souls: Dictionary = c.object_spells.souls.remove_selected(self,request)
	if not souls.ok: return souls
	r.removed.append_array(souls.removed)
	var released: Dictionary = c.timed_effects.release_removal(self,request)
	if not released.ok: return released
	_removing.clear(); return r
func cancel(scope: String, actor: String, operation: String) -> Dictionary:
	if _choice.is_empty() or _choice.session != scope or _choice.actor != actor or _choice.operation != operation or not _removing.is_empty(): return fail("Exact current choice required.")
	_close(); return {"ok":true,"kind":"canceled"}
func choose(scope: String, actor: String, operation: String, bundle: String) -> Dictionary:
	if _choice.is_empty() or _choice.session != scope or _choice.actor != actor or _choice.operation != operation: return fail("Exact current choice required.")
	if not _choice.has("selected"):
		var candidates: Array = _choice.choices.filter(func(r: Dictionary): return r.id == bundle)
		if candidates.is_empty(): return fail("Selected bundle was not offered.")
		var current := bundles(scope,actor)
		if not current.ok: return current
		var live: Array = current.choices.filter(func(r: Dictionary): return r.id == bundle)
		if live.is_empty() or live[0] != candidates[0]: return fail("Selected bundle changed; cancel and cast again.")
		_choice.selected = live[0].duplicate(true)
	elif _choice.selected.id != bundle: return fail("Recover the exact already assigned bundle.")
	if not _choice.has("accepted"):
		if _choice.selected.caster == actor: _choice.accepted = true
		else:
			# UI is no random authority. Assigned choice is exposed solely during
			# this synchronous owner callback to the MAGIC random source.
			var source: Dictionary = core().randomness.source(scope,_owner.get_ref(),"magic")
			if not source.ok: return source
			var roll: Dictionary = source.source.bounded(100)
			if not roll.ok: return roll
			_choice.accepted = int(roll.value)+1 <= int(_choice.chance)
	if not _choice.accepted: _close(); return {"ok":true,"kind":"chance-failed"}
	var r := remove(scope,actor,operation,_choice.selected.components)
	if not r.ok: return r
	_close(); return {"ok":true,"kind":"dispelled","removed":r.removed}
func random_current(scope: String) -> bool: return not _choice.is_empty() and _choice.session == scope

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
	var p: Dictionary = preload("res://scripts/save/bounded_json.gd").normalize(r.record.value.value.duplicate(true))
	if not p.order.has("resistance"):
		p.order.append("resistance")
	return {"ok":true,"value":p}
func capture_ready() -> bool: return _choice.is_empty() and _removing.is_empty()
func retire() -> void: _close(); _removing.clear()
func _close() -> void:
	_choice.clear()
	var held := _hold; _hold = 0
	if held != 0: core().gates.release(held,"dispel-choice")
static func origin(payload: Dictionary) -> String:
	for kind in ["potion","trap","contact"]:
		if payload.has(kind): return kind
	return "item" if payload.selection.get("source",{}).get("kind") == "item" else "spell"

static func permits(policy_value: Dictionary, payload: Dictionary, effect: String, gate: String) -> bool:
	return permits_origin(policy_value,origin(payload),effect,gate)

static func permits_origin(policy_value: Dictionary, source: String, effect: String, gate: String) -> bool:
	if not policy_value.get("permissions",{}).get(effect,{}).get(gate,true): return false
	return not policy_value.has("sources") or policy_value.sources.get(source,{}).get(gate,true)

static func live_level(p: Dictionary) -> bool:
	return p.counter.get("scaling","defender" if p.action == "spell-absorption" else "captured") == "defender"

func chance(actor: String, action: String, incoming: Dictionary, self_cast: bool) -> Dictionary:
	var c := core()
	var records: Dictionary = c.timed_effects._states.get(actor,{})
	var level := {}
	var best := 0
	var source := ""
	var persistent := ""
	for id: String in records:
		var r: Dictionary = records[id]
		if r.model.action != action: continue
		var filter: Dictionary = r.model.counter
		if incoming.school not in filter.schools or (self_cast and not filter.self): continue
		if filter.has("sources") and incoming.get("origin","spell") not in filter.sources: continue
		if filter.has("effects") and incoming.get("effect","") not in filter.effects: continue
		if r.origin.get("trigger") == "absorption":
			if persistent.is_empty() or r.order < records[persistent].order: persistent = id
			continue
		var amount := int(r.power)
		if live_level(r.model):
			if level.is_empty():
				level = c.actors.magic_context(c.snapshot().session,actor,[])
				if not level.ok: return level
			amount = Math.scaled(Math.chance(r.counter.chance,int(level.level)),int(r.percentage))
		if source.is_empty() or amount > best or (amount == best and r.order < records[source].order):
			best = amount
			source = id
	# Public availability includes deterministic equipment, never a rolled ward.
	return {"ok":true,"percent":100 if source.is_empty() and not persistent.is_empty() else best,"source":source,"persistent":persistent}

static func refund(vital: Dictionary, value: int, self_cast: bool, budget: int, rules: Dictionary) -> int:
	var room := int(vital.maximum.magicka)-int(vital.current.magicka)
	var capacity: String = rules.get("capacity","full")
	var available := mini(value,room)
	if self_cast and rules.get("refund","debit") == "debit": available = mini(available,budget)
	if value <= 0 or (capacity == "full" and available < value): return -1
	return available if available > 0 or capacity == "cancel" else -1

func intercept(state: Dictionary, payload: Dictionary, entry: Dictionary, profile: Dictionary, stage: String, policy_value: Dictionary) -> Dictionary:
	var h: RefCounted = _owner.get_ref()
	var c := core()
	var w: Dictionary = state.current
	var skip := {"ok":true,"kind":"continue"}
	if not permits(policy_value,payload,entry.effect,stage): return skip
	if stage == "resistance" and payload.selection.settings.target == "self": return skip
	var same_sender: bool = w.target == w.get("sender",payload.caster)
	if stage == "reflection" and (int(w.get("bounces",0)) >= int(policy_value.reflection_limit) or same_sender): return skip
	if not w.has("interceptions"): w.interceptions = {}
	if w.interceptions.has(stage): return w.interceptions[stage]
	var rules: Dictionary = policy_value.get("absorption",{})
	var sources: Array = ["ward"]
	var career := false
	if stage == "absorption":
		if not rules.is_empty() and (profile.school not in rules.schools or (same_sender and not rules.self)): return skip
		sources = policy_value.get("source_order",Rules.SOURCES)
		var flags := int(w.defender.career.spell_absorption)
		if "career" in sources and flags and (profile.school == "destruction" or not rules.is_empty()):
			if flags & 4: career = true
			else:
				var site: Dictionary = c.timed_effects.career.defender_light(w.target)
				if not site.ok: return site
				career = (flags & (1 if site.light else 2)) != 0
	var q := chance(w.target,"spell-"+stage,{"school":profile.school,"origin":origin(payload),"effect":entry.effect},same_sender)
	if not q.ok: return q
	if not career and (q.source.is_empty() or "ward" not in sources) and (q.persistent.is_empty() or "persistent" not in sources): return skip
	var amount := 0
	if stage == "absorption":
		var price: Variant = rules.get("value","normal")
		if price is String:
			var single: Dictionary = payload.selection.settings.duplicate()
			single.effects = [entry]
			var value: Dictionary = c.casting.quote(w.target,single)
			if not value.ok: return value
			price = maxi(int(h._policy.absorption_minimum),int(value.cost))
		var v: Dictionary = c.actors.vital_projection(payload.session,w.target)
		if not v.ok: return v
		amount = refund(v,int(price),w.target == payload.caster,int(state.budget),rules)
		if amount < 0: return skip
	var winner := ""
	for kind: String in sources:
		if kind == "ward" and not q.source.is_empty():
			var roll: Dictionary = h._roll(1,100)
			if not roll.ok: return roll
			q["roll"] = roll.value
			if int(roll.value) <= int(q.percent): winner = q.source
		elif kind == "career" and career: winner = "career"
		elif kind == "persistent": winner = q.persistent
		if not winner.is_empty(): break
	var result := {"ok":true,"kind":stage if not winner.is_empty() else "continue","amount":amount,"source":winner,"decision":q}
	w.interceptions[stage] = result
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
		for part: Dictionary in r.get("portions",[r.origin]):
			var key: String = part.bundle
			if not groups.has(key):
				var spell: Dictionary = c.magic.definition(part.get("spell",r.spell))
				groups[key] = {"id":key,"label":spell.spell.name if spell.ok and r.caster == actor else "External magical effect","caster":r.caster,"level":int(part.level),"components":[]}
			if groups[key].caster != r.caster or groups[key].level != int(part.level): return fail("Mixed source provenance within one dispellable bundle.")
			groups[key].components.append(part.get("id",r.id))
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

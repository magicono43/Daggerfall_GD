extends RefCounted
## Current source-owned penalties/bonuses, not a journal of casts or repairs.
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _timed: WeakRef
var _states := {} # actor -> current nonzero contribution facts.
var _serial := 0
var _work := {} # Exact assigned publication/result until its actual consumer releases.
func _init(timed: RefCounted) -> void: _timed = weakref(timed)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"attribute_damage_recovery","reason":reason}
func core() -> RefCounted: return _timed.get_ref()._core.get_ref()
func ready() -> bool: return _timed.get_ref().ready()
static func rows(records: Dictionary) -> Array:
	var result := []; var ids: Array = records.keys(); ids.sort()
	for id: String in ids:
		var r: Dictionary = records[id]
		result.append({"id":id,"kind":"attribute","target":r.attribute,"value":int(r.remaining)*(1 if r.kind == "bonus" else -1)})
	return result
func _spell(payload: Dictionary, entry: Dictionary, operation: String, target: String, amount: int, repair: bool) -> Dictionary:
	var c: RefCounted = core()
	if not ready() or payload.session != c.snapshot().session or not c.casting.effect_request_current(payload) or not c.health_effects.attribute_operation_current(operation,target,amount,"heal-attribute" if repair else "drain-attribute"): return fail("Exact current attributed spell mutation required.")
	var model: Dictionary = c.health_effects.model(entry.effect)
	if not model.ok or model.value.get("family") != "attribute": return fail("Qualified attribute model required.")
	var p: Dictionary = model.value
	var origin := {"kind":"spell","id":operation,"profile":entry.effect,"signature":Hash.digest(p),"caster":payload.caster,"label":payload.selection.settings.name if payload.selection.settings.has("name") else entry.effect,"bundle":payload.cast,"level":int(payload.power.level)}
	origin.label = _timed.get_ref().hud_label(origin.label)
	var request := {"session":payload.session,"actor":target,"operation":operation,"source":operation,"attribute":p.attribute,"amount":amount,"healable":p.healable,"origin":origin,"ordinary":p.ordinary_limit,"dispellable":p.dispellable,"order":p.repair_order}
	return _execute(c.health_effects,request,"repair" if repair else "damage")
func apply_spell(payload: Dictionary, entry: Dictionary, operation: String, target: String, amount: int) -> Dictionary: return _spell(payload,entry,operation,target,amount,false)
func repair_spell(payload: Dictionary, entry: Dictionary, operation: String, target: String, amount: int) -> Dictionary: return _spell(payload,entry,operation,target,amount,true)
func _condition(owner: Object, request: Dictionary, kind: String) -> Dictionary:
	var c: RefCounted = core()
	if owner != c.conditions or not owner.attribute_request_current(request) or not D.keys(request,["session","actor","operation","source","attribute","amount","healable","origin"]) or not D.keys(request.origin,["profile","signature","kind"]) or request.origin.kind not in ["poison","disease"]: return fail("Exact condition-owned contribution mutation required.")
	var r: Dictionary = request.duplicate(true)
	r.origin = {"kind":"condition","id":r.source,"profile":r.origin.profile,"signature":r.origin.signature,"caster":"","label":r.origin.profile,"bundle":"","level":0}
	if not valid_source(r.origin): return fail("Stable condition profile and signature required.")
	r.ordinary = false; r.dispellable = false; r.order = "oldest"
	return _execute(owner,r,kind)
func damage_source(owner: Object, request: Dictionary) -> Dictionary: return _condition(owner,request,"damage")
func bonus_source(owner: Object, request: Dictionary) -> Dictionary: return _condition(owner,request,"bonus")
func remove_source(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = core()
	if owner != c.conditions or not owner.attribute_request_current(request) or not D.keys(request,["session","actor","operation","source"]+(["positives_only"] if request.has("positives_only") else [])) or (request.has("positives_only") and not request.positives_only is bool): return fail("Exact condition-owned cleanup required.")
	return _execute(owner,request,"remove")
func _execute(owner: Object, request: Dictionary, kind: String) -> Dictionary:
	var t: RefCounted = _timed.get_ref(); var c: RefCounted = core()
	if not ready() or request.session != t._scope or not D.IDs.valid_id(request.get("actor")) or not D.IDs.valid_id(request.get("operation")) or not D.IDs.valid_id(request.get("source")): return fail("Current typed source mutation required.")
	if not _work.is_empty():
		if _work.owner.get_ref() != owner or _work.request != request or _work.kind != kind: return fail("An earlier attribute boundary needs its actual consumer.")
		return _continue()
	var vital: Dictionary = c.actors.vital_projection(request.session,request.actor)
	if not vital.ok: return vital
	if vital.zero_health and kind != "remove": return fail("Ordinary attribute operations require a living current recipient.")
	var records: Dictionary = _states.get(request.actor,{}).duplicate(true)
	var actual := 0; var contribution := ""; var removed := []; var allocated := false
	if kind == "remove":
		for id: String in records.keys():
			if records[id].source.kind == "condition" and records[id].source.id == request.source and (not request.get("positives_only",false) or records[id].kind == "bonus"):
				actual += int(records[id].remaining); records.erase(id)
	else:
		if request.attribute not in preload("res://scripts/data/timed_effect_rules.gd").ATTRIBUTES or not D.N.integer(request.amount,0,1000000000) or not request.healable is bool: return fail("Safe typed attribute and magnitude required.")
		var budget: int = request.amount
		if kind == "repair":
			var ids: Array = records.keys(); ids.sort_custom(func(a,b): return int(records[a].order) < int(records[b].order))
			if request.order == "newest": ids.reverse()
			for id: String in ids:
				var r: Dictionary = records[id]
				if r.attribute != request.attribute or r.kind != "damage" or not r.healable: continue
				var repaired := mini(budget,int(r.remaining)); r.remaining -= repaired; budget -= repaired; actual += repaired
				if r.remaining == 0: records.erase(id)
				if budget == 0: break
		else:
			if request.ordinary:
				var attribute: Dictionary = c.actors.attribute_projection(request.session,request.actor,request.attribute)
				if not attribute.ok: return attribute
				var existing := 0
				for r: Dictionary in records.values():
					if r.attribute == request.attribute and r.kind == "damage" and r.ordinary: existing += int(r.remaining)
				budget = mini(budget,maxi(0,int(attribute.permanent)-1-existing))
			actual = budget
			if budget > 0:
				for id: String in records:
					if records[id].source == request.origin and records[id].attribute == request.attribute and records[id].kind == kind and records[id].healable == request.healable and records[id].ordinary == request.ordinary: contribution = id; break
				if contribution.is_empty():
					if records.size() >= 128 or _serial >= 9007199254740990: return _ordinary(owner,request,kind,"source-limit")
					contribution = "attribute-"+str(_serial+1); allocated = true
					records[contribution] = {"id":contribution,"order":_serial+1,"attribute":request.attribute,"kind":kind,"remaining":0,"healable":request.healable,"ordinary":request.ordinary,"dispellable":request.dispellable,"source":request.origin.duplicate(true)}
				if budget > 1000000000-int(records[contribution].remaining): return _ordinary(owner,request,kind,"numeric-limit")
				records[contribution].remaining += budget
	var candidate_rows: Array = t.numeric_rows(t._states.get(request.actor,{}),records)
	if c.actors.magic_modifiers.npc_would_exhaust(request.session,request.actor,candidate_rows) or c.actors.magic_modifiers.npc_would_exhaust(request.session,request.actor,candidate_rows,true):
		if kind not in ["damage","bonus"]: return fail("Required NPC source-removal exhaustion adapter is unavailable; current source retained for recovery.")
		return _ordinary(owner,request,kind,"unsupported-npc-fatigue-depletion")
	if not t.fits_stats(request.actor,t._states.get(request.actor,{}),records):
		if kind in ["damage","bonus"]: return _ordinary(owner,request,kind,"numeric-limit")
		return fail("Current signed source totals exceed CHAR's supported domain.")
	if allocated: _serial += 1
	_work = {"owner":weakref(owner),"request":request.duplicate(true),"kind":kind,"records":records,"result":{"ok":true,"kind":"repaired" if kind == "repair" else "removed" if kind == "remove" else "applied","actual":actual,"contribution":contribution,"removed":removed},"published":false}
	return _continue()
func _ordinary(owner: Object, request: Dictionary, kind: String, reason: String) -> Dictionary:
	_work = {"owner":weakref(owner),"request":request.duplicate(true),"kind":kind,"result":{"ok":true,"kind":reason,"actual":0,"contribution":"","removed":[]},"published":true}
	return _work.result.duplicate(true)
func _continue() -> Dictionary:
	if not _work.published:
		var t: RefCounted = _timed.get_ref()
		var done: Dictionary = t._publish(_work.request.actor,t._states.get(_work.request.actor,{}).duplicate(true),_work.request.operation,_work.records,_work.get("permanent"))
		if not done.ok: return done
		_work.result.interrupted = done.get("interrupted",false); _work.result.terminal = done.get("terminal",false)
		_work.published = true; _work.erase("records")
	return _work.result.duplicate(true)
func release(owner: Object, operation: String) -> Dictionary:
	if _work.is_empty() or _work.owner.get_ref() != owner or _work.request.operation != operation or not _work.published: return fail("Assigned consumed attribute result required.")
	var actor: String = _work.request.actor
	_work.clear()
	var c: RefCounted = core()
	if c.conditions != null and c.conditions.has_method("modifiers_changed"): c.conditions.modifiers_changed(actor)
	return {"ok":true}
func source_remaining(actor: String, source: String) -> Dictionary:
	var result := {"ok":true,"negative":0,"positive":0}
	for r: Dictionary in _states.get(actor,{}).values():
		if r.source.id == source: result["positive" if r.kind == "bonus" else "negative"] += int(r.remaining)
	return result
## Current source eligibility only; no saving throws, hidden defenses or rolls.
func drain_available(actor: String, profile: Dictionary) -> Dictionary:
	var c: RefCounted = core()
	var attribute: Dictionary = c.actors.attribute_projection(_timed.get_ref()._scope,actor,profile.attribute)
	if not attribute.ok: return attribute
	var records: Dictionary = _states.get(actor,{})
	if records.size() >= 128: return {"ok":true,"available":false}
	if not profile.ordinary_limit: return {"ok":true,"available":true}
	var total := 0
	for r: Dictionary in records.values():
		if r.kind == "damage" and r.ordinary and r.attribute == profile.attribute: total += int(r.remaining)
	return {"ok":true,"available":total < maxi(0,int(attribute.permanent)-1)}
func retire() -> void: _states.clear(); _work.clear(); _serial = 0
func permanent_change(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = core(); var t: RefCounted = _timed.get_ref()
	if owner != c.actors.magic_modifiers or not owner.permanent_request_current(request) or not ready() or request.session != t._scope: return fail("CHAR-owned current permanent change required.")
	if not _work.is_empty(): return _continue() if _work.owner.get_ref() == owner and _work.request == request and _work.kind == "permanent" else fail("Current source mutation still needs recovery.")
	var records: Dictionary = _states.get(request.actor,{}).duplicate(true)
	var total := 0
	for r: Dictionary in records.values():
		if r.ordinary and r.kind == "damage" and r.attribute == request.attribute: total += int(r.remaining)
	var excess := maxi(0,total-maxi(0,int(request.value)-1)); var reconciled := excess
	# Preserve oldest damage. Only the newest excess is released on a permanent
	# decrease; later increases never resurrect released penalties.
	var ids: Array = records.keys(); ids.sort_custom(func(a,b): return int(records[a].order) > int(records[b].order))
	for id: String in ids:
		var r: Dictionary = records[id]
		if not r.ordinary or r.kind != "damage" or r.attribute != request.attribute: continue
		var removed := mini(excess,int(r.remaining)); r.remaining -= removed; excess -= removed
		if r.remaining == 0: records.erase(id)
		if excess == 0: break
	var candidate: Dictionary = c.actors._actors[request.actor].record.duplicate(true)
	candidate.attributes[request.attribute] = int(request.value)
	var damage_rows := rows(records)
	if not c.actors.magic_modifiers.validate_source_envelopes(candidate,t.potential_stat_rows(t._states.get(request.actor,{})),damage_rows): return fail("Permanent/source combination exceeds CHAR's supported future domains.")
	_work = {"owner":weakref(owner),"request":request.duplicate(true),"kind":"permanent","records":records,"permanent":request.duplicate(true),"result":{"ok":true,"kind":"permanent-reconciled","actual":reconciled},"published":false}
	return _continue()
static func valid_source(s: Variant) -> bool:
	if not D.keys(s,["kind","id","profile","signature","caster","label","bundle","level"]) or s.kind not in ["spell","condition","artifact"] or not D.IDs.valid_id(s.id) or not D.IDs.valid_id(s.profile) or not s.signature is String or s.signature.length() != 64 or not s.label is String or s.label.length() > 256: return false
	return (D.IDs.valid_id(s.caster) and D.IDs.valid_id(s.bundle) and D.N.integer(s.level,1,1000000)) if s.kind != "condition" else (s.caster == "" and s.bundle == "" and s.level == 0)
func validate_native(states: Variant, serial: Variant) -> Dictionary:
	if not states is Dictionary or states.size() > 4096 or not D.N.integer(serial,0,9007199254740990): return fail("Bounded current attribute state and identity cursor required.")
	var ids := {}
	for actor in states:
		if not D.IDs.valid_id(actor) or not states[actor] is Dictionary or states[actor].is_empty() or states[actor].size() > 128: return fail("Typed current attribute recipient required.")
		for id in states[actor]:
			var r: Variant = states[actor][id]
			if not D.keys(r,["id","order","attribute","kind","remaining","healable","ordinary","dispellable","source"]) or r.id != id or ids.has(id) or not D.N.integer(r.order,1,serial) or id != "attribute-"+str(int(r.order)) or r.attribute not in preload("res://scripts/data/timed_effect_rules.gd").ATTRIBUTES or r.kind not in ["damage","bonus"] or not D.N.integer(r.remaining,1,1000000000) or not r.healable is bool or not r.ordinary is bool or not r.dispellable is bool or not valid_source(r.source): return fail("Invalid nonzero source-owned attribute contribution.")
			if r.kind == "bonus" and (r.healable or r.ordinary): return fail("Temporary bonuses are not healable ordinary drain.")
			if r.source.kind == "condition" and (r.ordinary or r.dispellable): return fail("Condition penalties require their own removal owner.")
			if r.source.kind=="artifact":
				var profile: Dictionary = core().items.enchantments.profile(r.source.profile)
				if not profile.ok or profile.signature!=r.source.signature or profile.powers[0].trigger!="molag" or r.kind!="damage" or not r.ordinary or not r.healable or r.attribute!="strength" or r.dispellable or r.source.id!=r.source.bundle: return fail("Invalid artifact drain.")
			if r.source.kind == "spell":
				var read: Dictionary = core().health_effects.model(r.source.profile)
				if r.kind != "damage" or not read.ok or read.value.get("family") != "attribute" or read.value.action not in ["drain-attribute","transfer-attribute"] or Hash.digest(read.value) != r.source.signature or read.value.attribute != r.attribute or read.value.healable != r.healable or read.value.ordinary_limit != r.ordinary or read.value.dispellable != r.dispellable: return fail("Required attribute source definition changed.")
			ids[id] = true
	return {"ok":true}

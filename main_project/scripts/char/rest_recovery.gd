extends RefCounted
## CHAR owns current rates/pools/practice; one result until TIME accepts it.
var _owner: WeakRef
var pending := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"reason":reason}
func context(scope: String, actor: String, restrictions: Dictionary, environment: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var view: Dictionary = a.vital_projection(scope,actor)
	if not view.ok or view.zero_health: return fail("Living current actor required.")
	var record: Dictionary = a._actors[actor].record
	if not a.qualified_magic_sources(record) or not record.obligations.is_empty(): return fail("Required effective rest sources are not resolved.")
	var flags := {}
	if record.choices.custom_career.is_empty():
		var career: Dictionary = a._career(record.career,record.choices)
		if not career.ok: return career
		flags = career.record.value.data.flags
	var traits := recovery_traits(record.choices.custom_career,flags)
	var result := {"ok":true,"revision":view.revision,"rapid":traits.rapid,"environment":environment,"health_allowed":true,"fatigue_allowed":true,"magicka_allowed":true,"no_magicka":traits.no_magicka}
	for key in restrictions:
		if key not in ["health_allowed","fatigue_allowed","magicka_allowed"] or typeof(restrictions[key]) != TYPE_BOOL: return fail("Unsupported recovery restriction.")
		result[key] = restrictions[key]
	return result

var _refill := {}

func vital_operation_current(request: Dictionary) -> bool:
	return not _refill.is_empty() and request==_refill

func guild_recharge(owner: RefCounted, scope: String, sequence: int) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	if owner!=c.factions.membership.benefits or not _refill.is_empty(): return fail("Unauthenticated visit.")
	var actor: String = c.player_actor
	var traits := context(scope,actor,{},"indoors")
	var v: Dictionary = a.vital_projection(scope,actor)
	if not traits.ok or not v.ok: return fail("Unavailable career.")
	var amount: int = v.maximum.magicka-v.current.magicka
	if not traits.no_magicka or amount<=0: return {"ok":true,"amount":0}
	if not owner.entry_current(scope,sequence): return fail("Stale visit.")
	_refill = {"schema":"vital-intake-v1","session":scope,"actor":actor,"caller":"guild-recharge",
		"operation":"entry-"+str(sequence),"content":v.content,"revision":v.revision,"action":"recover",
		"pool":"magicka","unit":"points","amount":amount,"attribution":{"source":"guild","cause":"visit","component":"recharge"}}
	var result: Dictionary = a.vital_intake(self,_refill)
	if result.ok: result = a.acknowledge_vital(self,_refill)
	if result.ok: result = a.release_vital(self,_refill)
	_refill = {}
	return {"ok":true,"amount":amount} if result.ok else result

static func recovery_traits(custom: Dictionary, flags: Dictionary) -> Dictionary:
	var mask := int(flags.get("rapid_healing",0))
	var blocked := bool(int(flags.get("ability_spell_points",0)) & 8)
	if not custom.is_empty():
		blocked = "no_spell_point_regeneration" in custom.traits
		mask = int("rapid_healing/light" in custom.traits) | (int("rapid_healing/darkness" in custom.traits) << 1)
		if "rapid_healing/general" in custom.traits: mask |= 4
	# A class can select more than one environmental option. Each qualifying
	# source switches the same hourly term once, independent of selection order.
	var variant := "general" if mask & 4 or mask == 3 else "light" if mask & 1 else "darkness" if mask & 2 else "none"
	return {"rapid":variant,"no_magicka":blocked}

func inspect(scope: String, actor: String, restrictions: Dictionary, environment: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c := context(scope,actor,restrictions,environment)
	if not c.ok: return c
	var admitted: Dictionary = a._begin(scope,{},actor)
	if not admitted.ok: return admitted
	var prepared: Dictionary = a.activity.prepare()
	if not prepared.ok: return a._end(prepared)
	var record: Dictionary = a._actors[actor].record
	var calculated: Dictionary = a.activity.recovery_rates(record,c,c.revision)
	if not calculated.ok: return a._end(calculated)
	var full := true
	var missing := ""
	for pool in ["health","fatigue","magicka"]:
		if pool == "magicka" and c.no_magicka: continue
		if record.current[pool] < calculated.maxima[pool]:
			full = false
			if calculated.rates[pool] == 0: missing = pool
	calculated.merge({"full":full,"unrecoverable":missing,"context":c,"current":record.current.duplicate()})
	return a._end(calculated)

## One synchronous completion, after supported MOVE placement and current
## MAGIC modifiers. This grants no rest tick, practice, or sleep benefit.
func arrive(owner: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if owner!=core.travel or not owner.completing(request,"refill"): return fail("Current cautious arrival required.")
	var info := context(request.session,request.actor,{},"general")
	if not info.ok: return info
	var begun: Dictionary = a._begin(request.session,{},request.actor)
	if not begun.ok: return begun
	var entry: Dictionary = a._actors[request.actor]
	if a._motion_custody.has(request.actor) or a.activity.unresolved(entry.record)>0: return a._end(fail("Physical work still pending."))
	var record: Dictionary = entry.record
	var before: Dictionary = record.current.duplicate()
	for pool: String in request.pools:
		if info[pool+"_allowed"] and not (pool=="magicka" and info.no_magicka):
			record.current[pool] = entry.derived.limits[pool]
	if record.current!=before: record.revision += 1
	return a._end({"ok":true,"current":record.current.duplicate()})

func apply_hour(owner: Object, request: Dictionary, restrictions: Dictionary, environment: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if owner != core.rest or not owner.recovery_current(request): return fail("Current TIME sleep-hour request required.")
	if not pending.is_empty(): return pending.result.duplicate(true) if pending.request == request else fail("Previous hour requires acknowledgement.")
	var c := context(request.session,request.actor,restrictions,environment)
	if not c.ok: return c
	var admitted: Dictionary = a._begin(request.session,{},request.actor)
	if not admitted.ok: return admitted
	var prepared: Dictionary = a.activity.prepare()
	if not prepared.ok: return a._end(prepared)
	var entry: Dictionary = a._actors[request.actor]
	if a._motion_custody.has(request.actor) or a.activity.unresolved(entry.record) > 0: return a._end(fail("Ordinary work must settle before rest recovery."))
	var result: Dictionary = a.activity.recover(entry.record,c,c.revision)
	if result.ok:
		entry.record.revision += 1
		result.request = request.duplicate(true)
		pending = {"request":request.duplicate(true),"result":result.duplicate(true)}
	return a._end(result)

func release_hour(owner: Object, request: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if owner != core.rest or not owner.recovery_current(request) or (not pending.is_empty() and pending.request != request): return fail("Current hour consumer required.")
	pending.clear()
	return {"ok":true}
func reconcile_hour(owner: Object, request: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if owner != core.rest or not owner.recovery_current(request) or pending.get("request") != request: return fail("No assigned current hour result.")
	return pending.result.duplicate(true)
func retire(scope: String) -> void:
	if pending.get("request",{}).get("session") == scope: pending.clear()

extends RefCounted
## Numeric operation reducer. COMBAT supplies one coherent owner snapshot per
## component and retains returned state before obtaining the requested draw/hook.
## It cannot proceed to the next component or mutate health/equipment itself.
const R = preload("res://scripts/rule/physical_hit.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const SCHEMA := "physical-numeric-v1"

static func fail(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
static func valid_input(v: Dictionary) -> bool:
	if not E.keys(v,["route","range","rank","required_rank","unarmed_bypass","part_policy","parts","shared_part","gate","attacker","defender","armor","route_modifier","supplied_damage","strength","material_damage","enemy_damage","factors","backstab","elapsed_ms","policy"]): return false
	if v.route not in ["weapon","humanoid","monster"] or not R.range_valid(v.range,v.route == "monster") or not R.integer(v.rank,0) or not R.integer(v.required_rank,0) or typeof(v.unarmed_bypass) != TYPE_BOOL: return false
	if v.part_policy not in ["shared","component"] or not v.parts is Dictionary or not v.shared_part is String or (not v.shared_part.is_empty() and v.shared_part not in R.PARTS): return false
	if not R.part(v.parts,0).ok or not R.actor_valid(v.attacker) or not R.actor_valid(v.defender) or not v.armor is Dictionary or v.armor.size() != R.PARTS.size(): return false
	if v.attacker.health == 0 or v.defender.health == 0: return false
	if (v.route == "monster" and v.attacker["class"] != "monster") or (v.route == "humanoid" and v.attacker["class"] == "monster") or (v.part_policy == "component" and not v.shared_part.is_empty()): return false
	for part in R.PARTS:
		if not R.integer(v.armor.get(part)): return false
	for key in ["route_modifier","supplied_damage","strength","material_damage","enemy_damage"]:
		if not R.integer(v[key]): return false
	if not R.integer(v.gate,0,100) or not R.integer(v.backstab) or not R.integer(v.elapsed_ms,0,1000000000000) or not v.policy is Dictionary or not R.validate_policy(v.policy).is_empty() or not v.factors is Array: return false
	# Preflight creature adjustment operands before any draw can be requested.
	return R.ordinary_damage(v.route,0,v.supplied_damage,v.strength,v.material_damage,v.enemy_damage,v.attacker["class"] == "player",v.factors).ok
static func begin(session: String, operation: String, input: Dictionary) -> Dictionary:
	if not E.IDs.valid_id(session) or not E.IDs.valid_id(operation) or not valid_input(input): return fail("invalid_numeric_context")
	var state := {"schema":SCHEMA,"session":session,"operation":operation,"input":input.duplicate(true),"draws":{},"hooks":{},"trace":[],"result":{},"part":input.shared_part,"critical":false,"stage":"material"}
	return {"ok":true,"state":state}
static func _draw(s: Dictionary, key: String, bound: int, supplied: Dictionary) -> Dictionary:
	if not s.draws.has(key):
		if not supplied.has(key): return {"ok":true,"pending":"draw","key":key,"bound":bound}
		if not R.integer(supplied[key],0,bound-1): return fail("invalid_numeric_draw")
		s.draws[key] = supplied[key]
		s.trace.append("draw:"+key)
	return {"ok":true,"value":s.draws[key]}
static func _hook(s: Dictionary, key: String, value: int, supplied: Dictionary) -> Dictionary:
	if not s.hooks.has(key):
		if not supplied.has(key): return {"ok":true,"pending":"hook","key":key,"value":value,"elapsed_ms":s.input.elapsed_ms}
		# A failed selected hook is explicit recovery, never a pass-through fallback.
		var receipt: Variant = supplied[key]
		var limit := 1000000000 if key == "combat.weapon-damage" else 1000000
		if not E.keys(receipt,["ok","value","provider"]) or receipt.ok != true or typeof(receipt.ok) != TYPE_BOOL or not R.integer(receipt.value,-limit,limit) or not receipt.provider is String or receipt.provider.is_empty(): return fail("numeric_hook_failure")
		s.hooks[key] = receipt.duplicate(true)
		s.trace.append("hook:"+key)
	return {"ok":true,"value":s.hooks[key].value}
static func _finish(s: Dictionary, kind: String, damage := 0) -> Dictionary:
	s.stage = "complete"
	s.result = {"kind":kind,"D0":damage,"Dp":damage,"part":s.part,"critical":s.critical}
	return {"ok":true,"complete":true,"result":s.result.duplicate(true)}
## State is private owner-held progress, never accepted as an untrusted snapshot.
## Values may provide only the outstanding assigned draw/hook. Unsolicited values
## are ignored and do not become retained draws. Exact re-entry is effect-free.
static func advance(s: Dictionary, draws: Dictionary = {}, hooks: Dictionary = {}) -> Dictionary:
	if s.get("schema") != SCHEMA: return fail("invalid_numeric_state")
	if s.stage == "complete": return {"ok":true,"complete":true,"result":s.result.duplicate(true)}
	var v: Dictionary = s.input
	var p: Dictionary = v.policy
	if s.stage == "material":
		var eligible := R.material(v.route,v.rank,v.required_rank,v.unarmed_bypass)
		if not eligible.ok: return eligible
		if not eligible.eligible: return _finish(s,"ineffective")
		s.stage = "hit-adjustment"
	if s.stage == "hit-adjustment":
		s["route_modifier"] = v.route_modifier
		if v.route == "weapon":
			var adjusted := _hook(s,"combat.weapon-hit",v.route_modifier,hooks)
			if not adjusted.ok or adjusted.has("pending"): return adjusted
			s.route_modifier = adjusted.value
		s.stage = "shared-part"
	if s.stage == "shared-part":
		if s.part.is_empty() and (v.part_policy == "shared" or v.route != "monster"):
			var total := 0
			for weight in v.parts.values(): total += int(weight)
			var draw := _draw(s,"part",total,draws)
			if not draw.ok or draw.has("pending"): return draw
			s.part = R.part(v.parts,draw.value).part
		s.stage = "gate"
	if s.stage == "gate":
		if v.route == "monster":
			var draw := _draw(s,"gate",100,draws)
			if not draw.ok or draw.has("pending"): return draw
			if not R.percentile(v.gate,draw.value).success: return _finish(s,"gate-failed")
		s.stage = "component-part"
	if s.stage == "component-part":
		if s.part.is_empty():
			var total := 0
			for weight in v.parts.values(): total += int(weight)
			var draw := _draw(s,"part",total,draws)
			if not draw.ok or draw.has("pending"): return draw
			s.part = R.part(v.parts,draw.value).part
		s.stage = "critical"
	if s.stage == "critical":
		var draw := _draw(s,"critical",100,draws)
		if not draw.ok or draw.has("pending"): return draw
		s.critical = R.percentile(v.attacker.critical,draw.value).success
		s.stage = "accuracy"
	if s.stage == "accuracy":
		var accuracy := R.accuracy(s.route_modifier,v.armor[s.part],v.attacker,v.defender,s.critical,p)
		if not accuracy.ok: return accuracy
		s["accuracy"] = accuracy
		s.stage = "hit"
	if s.stage == "hit":
		var draw := _draw(s,"hit",100,draws)
		if not draw.ok or draw.has("pending"): return draw
		if not R.percentile(s.accuracy.chance,draw.value).success: return _finish(s,"miss")
		s.stage = "damage"
	if s.stage == "damage":
		var draw := _draw(s,"damage",v.range[1]-v.range[0]+1,draws)
		if not draw.ok or draw.has("pending"): return draw
		var ordinary := R.ordinary_damage(v.route,int(v.range[0])+int(draw.value),v.supplied_damage,v.strength,v.material_damage,v.enemy_damage,v.attacker["class"] == "player",v.factors)
		if not ordinary.ok: return ordinary
		s["ordinary"] = ordinary.value
		s.stage = "damage-adjustment"
	if s.stage == "damage-adjustment":
		if v.route == "weapon":
			var adjusted := _hook(s,"combat.weapon-damage",s.ordinary,hooks)
			if not adjusted.ok or adjusted.has("pending"): return adjusted
			s.ordinary = adjusted.value
		s.stage = "backstab"
	if s.stage == "backstab":
		var backstab := false
		if v.route != "monster" and v.backstab > p.backstab_threshold:
			var draw := _draw(s,"backstab",100,draws)
			if not draw.ok or draw.has("pending"): return draw
			backstab = R.percentile(v.backstab,draw.value).success
		var final := R.finish_damage(s.ordinary,backstab,s.critical,p)
		if not final.ok: return final
		s["backstab"] = backstab
		return _finish(s,final.kind,final.damage)
	return fail("invalid_numeric_stage")

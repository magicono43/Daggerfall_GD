extends RefCounted
## Optional per-spell overrides. Distances are native metres. Durations use eligible ms.
const D = preload("res://scripts/magic/definitions.gd")
const RELATIONS := ["self","enemy","ally","peaceful","civilian"]
const RANGES := {"speed":[0.01,500],"radius":[0.001,4],"range":[0.01,500],"touch_reach":[0.01,30],"touch_radius":[0.001,3],"area_radius":[0.01,40],"turn_degrees":[1,720]}
const AREA := ["area_radius","shape","obstruction","caster","falloff","distribution","field"]
const RANGED := ["speed","radius","lifetime_ms","range","pass","pierce","turn_degrees"]

static func check(p: Variant) -> String:
	if not p is Dictionary or p.is_empty(): return "delivery must be a nonempty object"
	for k: String in p:
		var v: Variant = p[k]
		if RANGES.has(k):
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)) or v<RANGES[k][0] or v>RANGES[k][1]: return "invalid delivery."+k
		elif k=="lifetime_ms" and D.N.integer(v,1,60000): continue
		elif k=="pierce" and D.N.integer(v,1,16): continue
		elif k=="shape" and v in ["sphere","cube"]: continue
		elif k=="obstruction" and v in ["clear","ignore"]: continue
		elif k=="caster" and v is bool: continue
		elif k=="falloff" and v in ["full","linear"]: continue
		elif k=="distribution" and v in ["each","split"]: continue
		elif k=="pass" and D.strings(v,["enemy","ally","peaceful","civilian"],true): continue
		elif k=="recipients" and D.strings(v,RELATIONS): continue
		elif k=="effects" and v is Dictionary:
			for effect in v:
				if not D.IDs.valid_id(effect) or not D.strings(v[effect],RELATIONS): return "invalid delivery.effects."+str(effect)
		elif k=="field":
			if not D.keys(v,["duration_ms","pulse_ms","entry","cooldown_ms","anchor","loss","stack"]): return "complete delivery.field required"
			if not D.N.integer(v.duration_ms,101,60000) or not D.N.integer(v.pulse_ms,0,v.duration_ms-1) or not v.entry is bool or not D.N.integer(v.cooldown_ms,0,60000): return "invalid delivery.field timing"
			if (v.pulse_ms==0 and not v.entry) or (v.pulse_ms!=0 and (v.pulse_ms<100 or int(v.pulse_ms)%100!=0)) or (not v.entry and v.cooldown_ms!=0): return "invalid delivery.field cadence or entry cooldown"
			if v.anchor not in ["fixed","caster"] or v.loss not in ["expire","freeze"] or (v.anchor=="fixed" and v.loss!="freeze") or v.stack not in ["stack","refresh","replace"]: return "invalid delivery.field anchor, loss or stacking"
			for required in ["shape","area_radius","caster","recipients"]:
				if not p.has(required): return "field requires delivery."+required
		else: return "invalid delivery."+k
	return ""

static func compatible(p: Dictionary, spell: Dictionary, effects: Dictionary) -> String:
	for k in p:
		if k in AREA and spell.target not in ["area-range","area-self"]: return k+" requires area delivery"
		if k in RANGED and spell.target not in ["projectile","area-range"]: return k+" requires ranged delivery"
		if k.begins_with("touch_") and spell.target!="touch": return k+" requires touch"
	if spell.target=="self": return "self delivery cannot be redirected"
	if p.has("pierce") and (spell.target!="projectile" or p.has("turn_degrees")): return "pierce requires a straight single projectile"
	if p.has("caster") and p.has("recipients") and p.caster!=("self" in p.recipients): return "conflicting caster and recipient policies"
	var ids := {}
	for e: Dictionary in spell.effects:
		ids[e.effect] = true
		var provider: String = effects.get(e.effect,{}).get("value",{}).get("provider","")
		if provider in ["magic.lock","magic.open"]:
			for key in p:
				if key not in ["speed","radius","range","lifetime_ms","touch_radius","touch_reach"]: return "door shots require ordinary collision"
		if p.has("field") or p.has("pierce") or p.has("distribution") or p.has("falloff"):
			if provider not in ["magic.heal-health","magic.damage-health"]: return "repetition and scaling require immediate health effects"
	for key in p.get("effects",{}):
		if not ids.has(key): return "absent component "+key
	return ""

static func bound(p: Dictionary) -> float:
	return float(p.area_radius)*(sqrt(3.0) if p.get("shape")=="cube" else 1.0)

static func accepts(p: Dictionary, relation: String, effect: String) -> bool:
	return (not p.has("recipients") or relation in p.recipients) and relation in p.get("effects",{}).get(effect,RELATIONS)

extends RefCounted
## Immutable calculation/timing policy. Quotes are pure and never authorize use.
const D = preload("res://scripts/magic/definitions.gd")
const Delivery = preload("res://scripts/data/spell_delivery.gd")
const DOMAIN := "magic.casting"
const VERSION := "magic-casting-v1"
const SCHOOLS := ["alteration","destruction","illusion","mysticism","restoration","thaumaturgy"]
const MODES := ["full","positive","free"]
static func npc_policy(policy: Dictionary, template: String, spell: String) -> Dictionary:
	var enemy: Dictionary = policy.enemies.get(template,{})
	if enemy.get("spells",{}).has(spell): return {"mode":enemy.spells[spell],"source":"enemy-spell"}
	if not enemy.is_empty(): return {"mode":enemy.mode,"source":"enemy"}
	if policy.spells.has(spell): return {"mode":policy.spells[spell].npc_mode,"source":"spell"}
	return {"mode":"full","source":"default"}
static func payment(mode: String, magicka: int, cost: int) -> Dictionary:
	return {"allowed":magicka >= cost if mode == "full" else magicka > 0 if mode == "positive" else mode == "free","debit":cost if mode == "full" else mini(magicka,cost) if mode == "positive" else 0}
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"item-spell.inputs","npc.archetypes","media.assets"],"reference_projection":{"item-spell.inputs":"kinds","npc.archetypes":"kinds"},"capabilities":["data."+VERSION]}
func validate_resource_path(p: String) -> String: return "" if p == "profiles" else "Casting profiles required."
func bundled_contributions() -> Array:
	var result := []
	for file in ["casting.json","timed_costs.json","defense_costs.json","counter_costs.json","utility_costs.json","movement_costs.json","resource_costs.json","attribute_costs.json","condition_costs.json","object_costs.json","additional_costs.json"]: result.append({"root":"res://content/magic","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/"+file)})
	return result
func patch_record(old: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":old.merged(fields,true).duplicate(true)}
static func number(n: Variant, low: float, high: float) -> bool: return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(n)) and n >= low and n <= high
func validate_record(id: String, p: Dictionary) -> String:
	if not D.keys(p,["schema","kind","value","provenance"]) or p.schema != VERSION or not p.provenance is Dictionary or p.provenance.is_empty(): return "Complete casting schema/provenance required."
	var v: Variant = p.value
	if p.kind == "effect":
		if id == "default": return "The default policy identity is reserved."
		if not v is Dictionary: return "Effect cost model required."
		var fields := ["school","components","fixed"]
		if v.has("classic_components"): fields.append("classic_components")
		if not D.keys(v,fields) or v.school not in SCHOOLS or not v.components is Dictionary or not number(v.fixed,0,1000000): return "Explicit effect school/component/fixed costs required."
		for field in ["components","classic_components"]:
			if not v.has(field): continue
			if not D.keys(v[field],v.components.keys()): return "Classic costs must cover exactly the same components."
			for component in v[field]:
				if component not in ["duration","chance","magnitude"] or not D.keys(v[field][component],["offset","a","b"]): return "Complete supported component costs required."
				for n in v[field][component].values():
					if not number(n,0,1000000): return "Invalid component coefficient."
	elif p.kind == "policy" and id == "default":
		if not D.keys(v,["minimum","skill_origin","skill_divisor","targets","automatic","timing","interrupt","practice","spells","enemies","flight","hands"]): return "Complete casting policy required."
		if not D.N.integer(v.minimum,0,1000000) or not D.N.integer(v.skill_origin,0,1000000) or not D.N.integer(v.skill_divisor,1,1000000): return "Invalid quote domain."
		if not D.keys(v.targets,D.TARGETS) or not D.keys(v.automatic,D.TARGETS): return "Every target policy required."
		for target in D.TARGETS:
			if not number(v.targets[target],0,100) or not v.automatic[target] is bool: return "Invalid target policy."
		var flags := ["climbing","paralyzed","damage"]
		if v.interrupt is Dictionary and v.interrupt.has("npc_paralyzed"): flags.append("npc_paralyzed")
		if not D.keys(v.timing,["player","npc"]) or not D.keys(v.interrupt,flags) or not D.keys(v.practice,["mode","numerator","denominator"]): return "Timing/interruption/practice policy required."
		for route in v.timing:
			if not D.keys(v.timing[route],["windup_ms","recovery_ms"]): return "Explicit timing phases required."
			for n in v.timing[route].values():
				if not D.N.integer(n,0,60000): return "Invalid eligible timing."
		for n in v.interrupt.values():
			if not n is bool: return "Explicit interruption flags required."
		if v.practice.mode not in ["per-effect","distinct-school","calculated-cost","actual-debit"] or not D.N.integer(v.practice.numerator,0,1000000) or not D.N.integer(v.practice.denominator,1,1000000): return "Invalid practice calculation."
		if not v.spells is Dictionary or not v.enemies is Dictionary: return "Explicit spell/enemy selectors required."
		for spell in v.spells:
			var s: Variant = v.spells[spell]
			if not D.IDs.valid_id(spell) or not D.keys(s,["automatic","npc_mode"]+(["delivery"] if s is Dictionary and s.has("delivery") else [])) or not s.automatic is bool or s.npc_mode not in MODES: return "Invalid spell policy."
			if s.has("delivery"):
				var reason := Delivery.check(s.delivery)
				if not reason.is_empty(): return spell+": "+reason
		for enemy in v.enemies:
			var e: Variant = v.enemies[enemy]
			if not D.IDs.valid_id(enemy) or not D.keys(e,["mode","spells"]) or e.mode not in MODES or not e.spells is Dictionary: return "Explicit enemy template selector required."
			for spell in e.spells:
				if not D.IDs.valid_id(spell) or e.spells[spell] not in MODES: return "Invalid particular-enemy spell policy."
		if not D.keys(v.flight,["speed","radius","lifetime_ms","area_radius","touch_reach","touch_radius"]) or not D.keys(v.hands,D.ELEMENTS): return "Complete delivery and hand profiles required."
		if not D.N.integer(v.flight.lifetime_ms,1,60000): return "Whole positive flight milliseconds required."
		for key in v.flight:
			if not number(v.flight[key],0.001,60000): return "Invalid delivery dimensions."
		for element in v.hands:
			var h: Variant = v.hands[element]
			if not D.keys(h,["file","frames","small","small_offset","images"]) or h.file not in ["FIRE00C6.CIF","FRST00C6.CIF","POIS00C6.CIF","SHOK00C6.CIF","MJIC00C6.CIF"] or (not h.frames is Array or h.frames.size() != 7) or not h.small is Array or not number(h.small_offset,0,0.5) or not h.images is Array or (not h.images.is_empty() and h.images.size() != 6): return "Explicit six-record hand artwork required."
			for i in 7:
				if h.frames[i] != [0,1,2,3,4,5,0][i]: return "Invalid hand frame sequence."
			for n in h.small:
				if not D.N.integer(n,0,5): return "Invalid small hand frame."
			for ref in h.images:
				if not D.keys(ref,["provider","key"]) or (ref.provider != "@loose" and not D.IDs.valid_id(ref.provider)) or not D.IDs.valid_id(ref.key): return "Explicit media export required."
	else: return "Unknown casting record."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var effects: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{})
	var issues := []
	if not rows.has("default"): issues.append({"source":DOMAIN,"reason":"Required casting policy missing."})
	else:
		var policy: Dictionary = rows.default.value.value
		var spell_ids: Array = policy.spells.keys()
		for template: String in policy.enemies:
			if resources.get("npc.archetypes:catalog",{}).get("records",{}).get(template,{}).get("value",{}).get("kind") != "archetype": issues.append({"source":template,"reason":"Required enemy template selector absent."})
			spell_ids.append_array(policy.enemies[template].spells.keys())
		for spell: String in spell_ids:
			if effects.get(spell,{}).get("value",{}).get("kind") != "spell" and resources.get("item-spell.inputs:catalog",{}).get("records",{}).get(spell,{}).get("value",{}).get("kind") != "spell_source": issues.append({"source":spell,"reason":"Required spell policy reference absent."})
		for hand: Dictionary in rows.default.value.value.hands.values():
			for ref: Dictionary in hand.images:
				if resources.get("media.assets:exports/"+ref.provider,{}).get("records",{}).get(ref.key,{}).get("value",{}).get("type") != "image": issues.append({"source":DOMAIN,"reason":"Required hand replacement export missing."})
	for id in rows:
		if rows[id].value.kind != "effect": continue
		if effects.get(id,{}).get("value",{}).get("kind") != "effect" or rows[id].value.value.components.keys().size() != effects[id].value.components.size() or not rows[id].value.value.components.has_all(effects[id].value.components): issues.append({"source":id,"reason":"Cost model must match complete effect components."})
	return issues

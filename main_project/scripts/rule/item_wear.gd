extends RefCounted
## Pure RULE-016 routing over captured source facts. COMBAT retains this result
## and each fallback draw; ITEM accepts only an independently authorized outcome.
const N = preload("res://scripts/data/actor_input_formats.gd")
static func resolve(policy: Dictionary, damage: Variant, part: String, weapon: Dictionary, shield: Dictionary, armor: Dictionary, draws: Dictionary) -> Dictionary:
	if not N.integer(damage,0,2147483647) or not policy.get("weapon") is bool or not policy.get("defense") is bool or not policy.get("shield_replaces_armor") is bool or not policy.get("require_weapon") is bool: return {"ok":false,"kind":"invalid_wear_input"}
	for field in ["numerator","offset","denominator","fallback_percent"]:
		if not N.integer(policy.get(field),1 if field == "denominator" else 0,1000000): return {"ok":false,"kind":"invalid_wear_policy"}
	if policy.fallback_percent > 100: return {"ok":false,"kind":"invalid_wear_policy"}
	var selected: Array = []
	if damage > 0 and (not policy.require_weapon or not weapon.is_empty()):
		if policy.weapon and not weapon.is_empty(): selected.append(weapon)
		if policy.defense:
			var covering: bool = not shield.is_empty() and part in shield.get("coverage",[])
			if covering: selected.append(shield)
			if not armor.is_empty() and (not covering or not policy.shield_replaces_armor): selected.append(armor)
	var targets := {}
	var amount: int = (int(damage)*int(policy.numerator)+int(policy.offset))/int(policy.denominator)
	for source: Dictionary in selected:
		if not source.get("id") is Dictionary or not N.integer(source.get("revision"),1,9007199254740991): return {"ok":false,"kind":"invalid_wear_source"}
		var key: String = str(source.id.get("category"))+":"+str(source.id.get("number"))
		if targets.has(key): return {"ok":false,"kind":"duplicate_wear_source"}
		var applied: int = amount
		if amount == 0:
			if not N.integer(draws.get(key),0,99): return {"ok":false,"kind":"required_retained_wear_draw","source":key}
			applied = int(draws[key] < policy.fallback_percent)
		targets[key] = {"id":source.id.duplicate(true),"revision":source.revision,"amount":applied,"draw":draws[key] if amount == 0 else -1}
	return {"ok":true,"targets":targets}

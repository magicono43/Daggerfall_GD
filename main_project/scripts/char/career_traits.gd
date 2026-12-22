extends RefCounted
## CHAR's selected career facts. Keep packed CLASS values and creator IDs
## equivalent. No calendar, equipment or effect state belongs to a career.
## Ordered by the CLASS proficiency bits from 1 through 32.
const WEAPONS := {"short_blade":"short-blade","long_blade":"long-blade","hand_to_hand":"hand-to-hand","axe":"axe","blunt":"blunt-weapon","missile":"archery"}
const REGENERATION := {"light":1,"darkness":2,"immersed":4,"general":8}
## CLASS uses the same order for the low and high attack nibbles.
const GROUPS := ["undead","daedra","humanoid","animals"]

static func passives(custom: Dictionary, flags: Dictionary) -> Dictionary:
	var ability := int(flags.get("ability_spell_points",0))
	var regeneration := int(flags.get("regeneration",0))
	if not custom.is_empty():
		var traits: Array = custom.traits
		ability = int("acute_hearing" in traits)
		if "damage/sunlight" in traits: ability |= 16
		if "damage/holy_places" in traits: ability |= 32
		if "light_powered_magery/unable_darkness" in traits: ability |= 1 << 6
		if "light_powered_magery/lower_darkness" in traits: ability |= 2 << 6
		if "darkness_powered_magery/unable_daylight" in traits: ability |= 1 << 8
		if "darkness_powered_magery/lower_daylight" in traits: ability |= 2 << 8
		regeneration = 0
		for mode in REGENERATION:
			if "regenerate_health/"+mode in traits:
				regeneration |= int(REGENERATION[mode])
	return {"hearing":bool(ability & 1),"sun":bool(ability & 16),"holy":bool(ability & 32),
		"light_powered":(ability >> 6) & 3,"darkness_powered":(ability >> 8) & 3,"regeneration":regeneration}

static func combat(custom: Dictionary, flags: Dictionary) -> Dictionary:
	var traits: Array = custom.get("traits",[])
	var expertise := []
	var groups := {}
	var attack := int(flags.get("attack_modifier",0))
	var packed := int(flags.get("weapon_armor_shields",0)) >> 16
	var bit := 1
	for key in WEAPONS:
		var trained: bool = bool(packed & bit) if custom.is_empty() else ("expertise/"+key in traits)
		if trained:
			expertise.append(WEAPONS[key])
		bit <<= 1
	bit = 1
	for group in GROUPS:
		if custom.is_empty():
			groups[group] = int(bool(attack & bit))-int(bool(attack & (bit << 4)))
		else:
			groups[group] = int("bonus_to_hit/"+group in traits)-int("phobia/"+group in traits)
		bit <<= 1
	var adrenaline := bool(int(flags.get("ability_spell_points",0)) & 4) if custom.is_empty() else "adrenaline_rush" in traits
	return {"adrenaline":adrenaline,"expertise":expertise,"group_modifiers":groups}

## The penalty is on raw max, before flat contributions. "Unable" also
## suppresses positive contributions. Changing capacity never refills a pool.
static func capacity(raw: int, bonus: int, penalty: int) -> int:
	return 0 if penalty == 100 else maxi(0,raw-raw*penalty/100+bonus)

extends RefCounted
## Arithmetic only. NPC owns opportunity eligibility and the retained draw.
static func tuning(policy: Dictionary, enhanced: bool) -> Dictionary:
	var value: Dictionary = policy.get("selection",{})
	var mode: String = value.get("mode","uniform")
	return value if mode == "weighted" or (mode == "enhanced" and enhanced) else {}

static func below(vital: Dictionary, percent: int) -> bool:
	return int(vital.current.health)*100 < int(vital.maximum.health)*percent

static func conserve(payment: Dictionary, reserve: int) -> bool:
	return reserve > 0 and int(payment.get("debit",0)) > 0 and int(payment.remaining) < reserve

static func weight(metadata: Dictionary, settings: Dictionary, context: Dictionary) -> int:
	if settings.is_empty(): return 1
	var value := int(metadata.get("weight",1))
	var preference: String = metadata.get("preference","")
	if preference == "immediate":
		if context.get("critical",false): value *= int(settings.critical_multiplier)
	elif context.get(preference,false): value *= int(settings.defense_multiplier)
	return value

## One bounded npc-tactics draw covers the physical share and every spell.
## 64 assigned spells × 1000 × 100 × 100 fits the existing 32-bit draw.
static func distribution(choices: Array, melee_percent: int) -> Dictionary:
	var total := 0
	for candidate: Dictionary in choices: total += int(candidate.get("weight",1))
	return {"bound":total*(100 if melee_percent else 1),"physical":total*melee_percent,"scale":100-melee_percent if melee_percent else 1}

static func index(choices: Array, distribution_value: Dictionary, draw: int) -> int:
	if draw < int(distribution_value.physical): return -1
	draw -= int(distribution_value.physical)
	for i in choices.size():
		draw -= int(choices[i].get("weight",1))*int(distribution_value.scale)
		if draw < 0: return i
	assert(false,"Tactical draw outside its assigned distribution")
	return -1

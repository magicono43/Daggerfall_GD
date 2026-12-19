extends RefCounted
## RULE-018 staged truncation. Explicit live caster skills; no RNG or mutation.
const D = preload("res://scripts/magic/definitions.gd")
const LIMIT := 1000000000
static func quote(spell: Dictionary, models: Dictionary, skills: Dictionary, policy: Dictionary) -> Dictionary:
	if spell.effects.is_empty(): return {"ok":true,"cost":0,"gold":0,"castable":false,"effects":[],"schools":[],"purpose":"ordinary-cast"}
	var gold := 0; var cost := 0; var details := []; var schools := []
	for effect: Dictionary in spell.effects:
		if not models.has(effect.effect): return D.fail("missing_cost_model","Required effect cost model unavailable: "+effect.effect)
		var model: Dictionary = models[effect.effect]
		if not skills.has(model.school) or not D.N.integer(skills[model.school],-1000000,1000000): return D.fail("missing_caster_skill","Explicit live caster school required.")
		var basis: int = int(model.fixed) if model.components.is_empty() else 0
		var components := {}
		# Keep native training spells affordable when a classic recipe shares
		# their effect provider. Both cost schedules are part of the locked model.
		var rates: Dictionary = model.get("classic_components",model.components) if spell.get("variant") == "classic" else model.components
		for component: String in rates:
			var settings: Dictionary = effect.settings[component]; var coefficient: Dictionary = rates[component]
			var start: int = int((int(settings.base_min)+int(settings.base_max))/2) if component == "magnitude" else int(settings.base)
			var increase: int = int((int(settings.plus_min)+int(settings.plus_max))/2) if component == "magnitude" else int(settings.plus)
			var n: float = float(coefficient.offset)+float(coefficient.a)*start+float(coefficient.b)*int(increase/int(settings.per_level))
			if not is_finite(n) or n < 0 or n > LIMIT: return D.fail("cost_overflow","Supported component cost exceeded safe domain.")
			components[component] = int(n); basis += int(n)
		var reduction: int = maxi(0,int(policy.skill_origin)-int(skills[model.school]))
		var points: int = int(basis*reduction/int(policy.skill_divisor))
		gold += basis; cost += points; schools.append(model.school)
		if gold > LIMIT or cost > LIMIT: return D.fail("cost_overflow","Spell total exceeded safe domain.")
		details.append({"effect":effect.effect,"school":model.school,"skill":skills[model.school],"components":components,"gold":basis,"cost":points})
	gold = int(gold*float(policy.targets[spell.target])); cost = maxi(int(policy.minimum),int(cost*float(policy.targets[spell.target])))
	if gold > LIMIT or cost > LIMIT: return D.fail("cost_overflow","Target total exceeded safe domain.")
	return {"ok":true,"cost":cost,"gold":gold,"effects":details,"schools":schools,"purpose":"ordinary-cast"}

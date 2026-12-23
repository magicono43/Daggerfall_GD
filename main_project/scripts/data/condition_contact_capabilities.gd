extends RefCounted
## Shared DATA capability boundary for the qualified ordinary contact adapter.
## All lookup inputs are the current candidate, never a live/stale publication.
## A weapon chooses a specific poison at construction. A random spell or a
## creature phase cannot stand in for that exposure.
static func weapon_model(model: Dictionary) -> bool:
	if model.get("action") != "poison" or model.get("save_type") != "poison": return false
	if model.get("recipients") not in ["living-any","living-others"]: return false
	return model.get("candidates") is Array and model.candidates.size() == 1

static func physical_model(resources: Dictionary, model: Dictionary) -> bool:
	if model.get("kind") != "model" or model.get("payload") != "none" or model.get("reaction") != "none": return false
	var id: String = model.get("strike","")
	if id == "none": return true
	var phase: Dictionary = resources.get("combat.physical:profiles",{}).get("records",{}).get(id,{}).get("value",{})
	var conditions: Dictionary = resources.get("magic.conditions:profiles",{}).get("records",{})
	var binding: Dictionary = conditions.get(id,{}).get("value",{})
	var exposure: Dictionary = conditions.get(binding.get("value",{}).get("model",""),{}).get("value",{})
	var qualified: bool = model.get("model") == "monster" and phase.get("kind") == "phase" and phase.get("phase") == "strike" and phase.get("provider") == "magic.condition-contact-v1" and phase.get("routes") == ["monster"] and binding.get("kind") == "contact"
	if not qualified: return false
	if binding.value.has("fatigue_per_damage") or binding.value.has("paralysis_spell"): return true
	return exposure.get("kind") == "model" and exposure.get("value",{}).get("action") in ["poison","disease"]

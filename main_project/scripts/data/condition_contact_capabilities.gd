extends RefCounted
## Shared DATA capability boundary for the qualified ordinary contact adapter.
## All lookup inputs are the current candidate, never a live/stale publication.
static func physical_model(resources: Dictionary, model: Dictionary) -> bool:
	if model.get("kind") != "model" or model.get("payload") != "none" or model.get("reaction") != "none": return false
	var id: String = model.get("strike","")
	if id == "none": return true
	var phase: Dictionary = resources.get("combat.physical:profiles",{}).get("records",{}).get(id,{}).get("value",{})
	var conditions: Dictionary = resources.get("magic.conditions:profiles",{}).get("records",{})
	var binding: Dictionary = conditions.get(id,{}).get("value",{})
	var exposure: Dictionary = conditions.get(binding.get("value",{}).get("model",""),{}).get("value",{})
	return model.get("model") == "monster" and phase.get("kind") == "phase" and phase.get("phase") == "strike" and phase.get("provider") == "magic.condition-contact-v1" and phase.get("routes") == ["monster"] and binding.get("kind") == "contact" and exposure.get("kind") == "model" and exposure.get("value",{}).get("action") in ["poison","disease"]

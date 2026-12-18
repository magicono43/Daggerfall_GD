extends RefCounted
## Validated utility profiles; all units are native metres/seconds.
const D = preload("res://scripts/magic/definitions.gd")
const ACTIONS := ["light","invisibility","chameleon","shadow","detection","comprehend-languages"]
static func fields(action: String) -> Array:
	return ["light"] if action == "light" else ["concealment"] if action in ["invisibility","chameleon","shadow"] else ["detector"] if action == "detection" else []
static func color(v: Variant) -> bool:
	if not v is Array or v.size() != 3: return false
	for n: Variant in v:
		if not preload("res://scripts/data/enemy_archetypes.gd").number(n,0,1): return false
	return true
static func reason(p: Dictionary) -> String:
	if p.stacking == "strongest": return "Utility strongest composition needs a family-specific comparison contract; use extend, refresh, replace or independent."
	if p.action == "comprehend-languages" and p.recipients != "living-self": return "Comprehension requires a self recipient."
	if p.action == "light":
		var v: Variant = p.light
		if not D.keys(v,["color","energy","range","offset","appearance"]) or not color(v.color) or not preload("res://scripts/data/enemy_archetypes.gd").number(v.energy,0.01,16) or not preload("res://scripts/data/enemy_archetypes.gd").number(v.range,0.1,64) or not preload("res://scripts/data/enemy_archetypes.gd").number(v.offset,0,2) or v.appearance not in ["candle","glow"]: return "Explicit finite nonblocking light profile required."
	elif p.action in ["invisibility","chameleon","shadow"]:
		if not D.keys(p.concealment,["tier","break_physical","break_magic"]) or p.concealment.tier not in ["normal","true"] or typeof(p.concealment.break_physical) != TYPE_BOOL or typeof(p.concealment.break_magic) != TYPE_BOOL: return "Explicit concealment tier and offensive break predicates required."
	elif p.action == "detection":
		var v: Variant = p.detector
		if not D.keys(v,["category","filter","tags","range","line_of_sight","presentations","color","refresh_ms"]) or not D.IDs.valid_id(v.category) or v.filter not in ["enemy","magic","treasure","tags"] or not D.ids(v.tags) or (v.filter == "tags" and v.tags.is_empty()) or not preload("res://scripts/data/enemy_archetypes.gd").number(v.range,0.01,512) or typeof(v.line_of_sight) != TYPE_BOOL or not D.strings(v.presentations,["compass","aura"]) or v.presentations.is_empty() or not color(v.color) or not D.N.integer(v.refresh_ms,1,1000): return "Explicit detector eligibility, disclosure, eligible-gameplay cadence and representation profile required."
	return ""

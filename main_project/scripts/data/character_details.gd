extends RefCounted
## Presentation metadata only. Gameplay numbers come from qualified owners.
const A = preload("res://scripts/data/actor_baseline.gd")
const WORDS = preload("res://scripts/data/status_profile.gd")
const PARAMETERS := {
	"rating":["attribute","value","rating"],"damage":["value"],"capacity":["value"],
	"magicka":["current","maximum"],"resistance":["value"],"agility":["value"],
	"growth":["value"],"healing":["value"],"hand":["skill","minimum","maximum"],
	"region":[],"account":[],"loan":[],"due":[]}
static func validate(v: Dictionary) -> String:
	if v.size() != 6 or v.get("schema") != "character-sheet-details-v1": return "Complete Character Sheet details required."
	if not v.get("skill_attributes") is Dictionary or v.skill_attributes.size() != A.SKILLS.size() or not v.skill_attributes.has_all(A.SKILLS): return "Complete skill attribute display map required."
	for attribute in v.skill_attributes.values():
		if attribute not in A.ATTRIBUTES: return "Unsupported governing display attribute."
	if not v.get("attributes") is Dictionary or v.attributes.size() != 8 or not v.attributes.has_all(A.ATTRIBUTES): return "Complete attribute descriptions required."
	for value in v.attributes.values():
		if not value is Dictionary or value.size() != 3 or not WORDS.words(value.get("title")) or not WORDS.words(value.get("description")) or not value.get("ratings") is Array or value.ratings.size() != 10: return "Attribute title, description and ten ratings required."
		for rating in value.ratings:
			if not WORDS.words(rating): return "Readable attribute rating required."
	if not v.get("templates") is Dictionary or v.templates.size() != PARAMETERS.size()+int(v.templates.has("empty")) or not v.templates.has_all(PARAMETERS.keys()): return "Complete Character Sheet detail templates required."
	var pattern := RegEx.create_from_string("\\{([^{}]+)\\}")
	# Existing complete sheet replacements predate the empty-account text.
	var parameters := PARAMETERS.merged({"empty":[]})
	for key in v.templates:
		if not WORDS.words(v.templates[key]): return "Readable detail template required."
		for match_ in pattern.search_all(v.templates[key]):
			if match_.get_string(1) not in parameters[key]: return "Unsupported detail placeholder: "+key
		var remainder: String = pattern.sub(v.templates[key],"",true)
		if remainder.contains("{") or remainder.contains("}"): return "Malformed detail placeholder."
	var layout: Variant = v.get("layout")
	if not layout is Dictionary or layout.size() != 4 or not layout.has_all(["padding","line_height","maximum_width","maximum_height"]): return "Complete detail layout required."
	for key in layout:
		if typeof(layout[key]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(layout[key])): return "Finite detail geometry required."
	if layout.padding < 8 or layout.padding > 24 or layout.line_height < 8 or layout.line_height > 16 or layout.maximum_width < 2*layout.padding+192 or layout.maximum_width > 312 or layout.maximum_height < 80 or layout.maximum_height > 192: return "Unsupported detail geometry."
	if not v.get("provenance") is Dictionary or v.provenance.size() != 2 or not WORDS.words(v.provenance.get("source")) or not WORDS.words(v.provenance.get("license")): return "Detail provenance required."
	return ""

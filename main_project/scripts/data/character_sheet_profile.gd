extends RefCounted
const DOMAIN := "ui.character"
const VERSION := "character-sheet-profile-v1"
const CONTROLS := ["name","level","gold","health","affiliations","primary","major","minor","miscellaneous","inventory","spellbook","log","history","exit"]
const VALUES := ["name","race","career","level","gold","fatigue","health","encumbrance"]
const ATTRIBUTE_LABELS := ["attribute.strength","attribute.intelligence","attribute.willpower","attribute.agility","attribute.endurance","attribute.personality","attribute.speed","attribute.luck"]
const MESSAGES := ["rename","unknown","level","affiliations","spellbook","log","history","bank","permanent","effective","pending","details"]
var views: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Character profiles required."
func bundled_contributions() -> Array:
	var result: Array = []
	for file in ["character_sheet.json","character_details.json"]:
		result.append({"root":"res://content/ui","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/ui/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func rect(v: Variant) -> bool:
	if not v is Array or v.size() != 4: return false
	for n in v:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(n)): return false
	return v[0] >= 0 and v[1] >= 0 and v[2] > 0 and v[3] > 0 and v[0]+v[2] <= 320 and v[1]+v[3] <= 200
static func words(v: Variant) -> bool: return v is String and not v.strip_edges().is_empty() and v.length() <= 2000
func validate_record(id: String, v: Dictionary) -> String:
	if id == "details": return preload("res://scripts/data/character_details.gd").validate(v)
	var fields_expected := 10
	if v.has("recent_skill_color"):
		var color: Variant = v.recent_skill_color
		if not color is String or color.length() != 7 or not color.begins_with("#") or not Color.html_is_valid(color): return "Recent skill color must be #RRGGBB."
		fields_expected += 1
	for key in ["detailed_progression","level_up_sound"]:
		if not v.has(key): continue
		if not v[key] is bool: return "Character Sheet "+key+" must be boolean."
		fields_expected += 1
	if id != "default" or v.size() != fields_expected or v.get("schema") != VERSION or not preload("res://scripts/mod/package_library.gd").valid_id(v.get("view")): return "Complete Character Sheet profile required."
	if not rect(v.get("doll")) or not rect(v.get("attribute_rect")) or v.attribute_rect[2] < 3 or v.attribute_rect[3] < 19: return "Bounded Character Sheet geometry required."
	if not v.get("attributes") is Array or v.attributes.size() != 8 or not preload("res://scripts/data/actor_baseline.gd").ATTRIBUTES.all(func(id): return id in v.attributes): return "Eight distinct supported attributes required."
	if typeof(v.get("attribute_step")) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v.attribute_step)) or v.attribute_step < v.attribute_rect[3] or v.attribute_rect[1]+7*v.attribute_step+v.attribute_rect[3] > 200: return "Bounded attribute column required."
	for pair in [["controls",CONTROLS],["values",VALUES],["labels",CONTROLS+ATTRIBUTE_LABELS],["messages",MESSAGES]]:
		var fields: Variant = v.get(pair[0])
		if not fields is Dictionary or fields.size() != pair[1].size() or not fields.has_all(pair[1]): return "Complete Character Sheet fields required: "+pair[0]
		for key in fields:
			if not (rect(fields[key]) if pair[0] in ["controls","values"] else words(fields[key])): return "Invalid Character Sheet field: "+key
			if pair[0] == "controls" and (fields[key][2] < 3 or fields[key][3] < 8): return "Character controls require at least 3x8 logical pixels."
			if pair[0] == "values" and (fields[key][2] < 1 or fields[key][3] < 8): return "Character values require at least 1x8 logical pixels."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var record: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("default",{})
	var details: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("details",{})
	return [] if not record.is_empty() and not details.is_empty() and views != null and views.available(record.value.view) else [{"source":DOMAIN,"reason":"Character Sheet details/selected view unavailable."}]

extends RefCounted
## All targets are in the 200x128 frame's logical coordinates. A 32-pixel
## margin below it is available for UI-014 detail and refusal messages.
const DOMAIN := "ui.quick-use"
const VERSION := "quick-use-profile-v1"
const STOCK := "stock.quick-use-v1"
const FIELDS := ["list","previous","next","track","detail","use","back"]
const COLORS := ["normal","hover","selected","selected_hover"]
const OPTIONS := ["show_actions","empty_window"]
var views: RefCounted

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"reference_domains":[DOMAIN],"required_resources":["profiles"],"capabilities":["data."+VERSION]}

func validate_resource_path(path: String) -> String:
	return "" if path == "profiles" else "Quick-use profiles required."

func bundled_contributions() -> Array:
	return [{"root":"res://content/ui","file":"quick_use.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/ui/quick_use.json")}]

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}

static func rect(value: Array) -> Rect2:
	return Rect2(value[0],value[1],value[2],value[3])

func validate_record(id: String, v: Dictionary) -> String:
	var D = preload("res://scripts/magic/definitions.gd")
	var fields := ["schema","view","sort"]+FIELDS+COLORS
	for option: String in OPTIONS:
		if not v.has(option): continue
		if not v[option] is bool: return "Boolean required for "+option
		fields.append(option)
	if id != "default" or not D.keys(v,fields) or v.schema != VERSION or not D.IDs.valid_id(v.view):
		return "Complete quick-use profile and stable view required."
	if v.sort not in ["carried","name"]: return "sort must use carried order or disclosed name."
	for field: String in COLORS:
		if not v[field] is String or v[field].length() != 6 or not v[field].is_valid_html_color(): return "Invalid RGB color for "+field
	var bounds := []
	for field: String in FIELDS:
		var box: Variant = v[field]
		if not box is Array or box.size() != 4: return "Rectangle required for "+field
		for n in box:
			if not D.N.integer(n,0,200): return "Invalid coordinate for "+field
		var r := rect(box)
		var minimum: Vector2 = {"list":Vector2(48,72),"track":Vector2(3,16),"detail":Vector2(60,16),"use":Vector2(20,9),"back":Vector2(20,9)}.get(field,Vector2(8,8))
		if r.size.x < minimum.x or r.size.y < minimum.y or not Rect2(0,0,200,160).encloses(r): return "Unreachable quick-use target "+field
		for other: Rect2 in bounds:
			if r.intersects(other): return "Overlapping quick-use target "+field
		bounds.append(r)
	return ""

func validate_references(resources: Dictionary) -> Array:
	var row: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("default",{})
	if not row.is_empty() and views != null and views.available(row.value.view): return []
	var provider: Dictionary = row.get("fields",{}).get("view",{})
	var token: String = provider.get("token","")
	return [{"source":"default","referring":row.get("identity",{}),"target":row.get("value",{}).get("view",""),"provider":provider,"token":token,"omittable":not token.is_empty() and not str(provider.get("provider","")).begins_with("@shipped/"),"reason":"Selected quick-use view unavailable."}]

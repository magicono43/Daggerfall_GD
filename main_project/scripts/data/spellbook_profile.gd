extends RefCounted
const DOMAIN := "ui.spellbook"
const VERSION := "spellbook-profile-v1"
const CONTROLS := ["forget","up","sort","down","exit"]
const FIELDS := ["list","details","name","icon","target","element","notice"]
const MESSAGES := ["empty","cost","ready","forget","protected","manual","name","cost_sort","review"]
# DFU 1.1.1 ListBox.DecideTextColor / DaggerfallSpellBookWindow.PopulateSpellsList.
# Optional for older complete v1 layouts; the shipped profile declares these too.
const ROW_COLORS := {"normal":"f3ef2c","hover":"ff8228","selected":"a2240c","selected_hover":"fe3812","unaffordable":"808080","unaffordable_mix":0.75}
static func row_colors(profile: Dictionary) -> Dictionary: return profile.get("row_colors",ROW_COLORS).duplicate(true)
var views: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"reference_domains":[DOMAIN],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Spellbook profiles required."
func bundled_contributions() -> Array:
	return [{"root":"res://content/ui","file":"spellbook.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/ui/spellbook.json")}]

# Explicit UI-003 retry only. Read the small shipped profile through its DATA
# adapter without mutating the locked catalog or its selected view.
func built_in() -> Dictionary:
	var envelope: Variant = JSON.parse_string(bundled_contributions()[0].bytes.get_string_from_utf8())
	if envelope is Dictionary and envelope.get("domain") == DOMAIN and envelope.get("entries") is Array:
		for row in envelope.entries:
			if row is Dictionary and row.get("id") == "default" and row.get("value") is Dictionary and row.value.get("view") == "stock.spellbook-v1" and validate_record("default",row.value).is_empty():
				return {"ok":true,"record":row}
	return {"ok":false,"kind":"unavailable","reason":"Built-in Spellbook layout unavailable."}

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func rect(v: Variant) -> bool:
	if not v is Array or v.size() != 4: return false
	for n in v:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(n)): return false
	return v[0] >= 0 and v[1] >= 0 and v[2] >= 3 and v[3] >= 8 and v[0]+v[2] <= 259 and v[1]+v[3] <= 200
func validate_record(id: String, v: Dictionary) -> String:
	var D = preload("res://scripts/magic/definitions.gd")
	if id != "default" or not D.keys(v,["schema","view","controls","fields","labels","messages","sorts"]+(["row_colors"] if v.has("row_colors") else [])+(["views"] if v.has("views") else [])) or v.schema != VERSION or not D.IDs.valid_id(v.view): return "Complete spellbook profile required."
	if v.has("row_colors"):
		if not D.keys(v.row_colors,ROW_COLORS.keys()): return "Complete spellbook row colors required."
		for key: String in ROW_COLORS:
			var value: Variant = v.row_colors[key]
			if key == "unaffordable_mix":
				if not preload("res://scripts/data/casting_rules.gd").number(value,0,1): return "Invalid unaffordable color blend."
			else:
				if not value is String or value.length() != 6: return "Six-digit RGB spellbook colors required."
				for digit in value.to_lower():
					if digit not in "0123456789abcdef": return "Six-digit RGB spellbook colors required."
	for pair in [["controls",CONTROLS],["fields",FIELDS],["labels",CONTROLS],["messages",MESSAGES]]:
		var checked: Variant = v.get(pair[0])
		if pair[0] == "fields" and checked is Dictionary:
			checked = checked.duplicate(); checked.erase("magicka") # Optional extension; existing v1 layouts remain valid.
		if pair[0] in ["controls","labels"] and checked is Dictionary:
			checked = checked.duplicate(); checked.erase("ready") # Accepted legacy metadata; stock has no Ready button.
		if not D.keys(checked,pair[1]): return "Complete spellbook fields required: "+pair[0]
		for key in v[pair[0]]:
			var value: Variant = v[pair[0]][key]
			if pair[0] in ["controls","fields"]:
				if not rect(value): return "Invalid spellbook field: "+pair[0]
			elif not value is String or value.length() > 2000 or (value.is_empty() and not (pair[0] == "messages" and key == "empty")):
				return "Invalid spellbook field: "+pair[0]+"."+str(key)
	var views: Variant = v.get("views",{})
	if not views is Dictionary or views.size()>32 or not v.sorts is Array: return "Invalid spellbook views."
	for key in views:
		var option: Variant = views[key]
		if not D.IDs.valid_id(key) or key in ["manual","name","cost"] or key not in v.sorts or not D.keys(option,["sort","filter","display","caption"]): return "Explicit distinct spellbook view required."
		if option.sort not in ["manual","name","cost","element","target"] or option.display not in ["normal","element","target"] or not option.caption is String or option.caption.strip_edges().is_empty() or option.caption.length()>80: return "Invalid view sort, display or caption."
		if not option.filter is Dictionary: return "Explicit view filter required."
		for field in option.filter:
			if field not in ["element","target"] or not D.strings(option.filter[field],D.ELEMENTS if field=="element" else D.TARGETS): return "Invalid spellbook filter."
	if not D.strings(v.sorts,["manual","name","cost"]+views.keys()) or "manual" not in v.sorts: return "Unique supported sorts including manual required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var r: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("default",{})
	return [] if not r.is_empty() and views != null and views.available(r.value.view) else [{"source":DOMAIN,"reason":"Required selected spellbook view unavailable."}]

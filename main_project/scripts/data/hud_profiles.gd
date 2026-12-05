extends RefCounted
## UI-007 declarative appearance/policy. No package script paths execute here.
const DOMAIN := "ui.hud"
const VERSION := "hud-profiles-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const TARGETS := ["crosshair","compass","mode","vitals","effects","routine","announcement"]
var views: RefCounted
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "HUD definitions use profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/ui","file":"hud.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/ui/hud.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func pair(v: Variant, low: float, high: float) -> bool:
	return v is Array and v.size() == 2 and E.number(v[0],low,high) and E.number(v[1],low,high)
static func rgba(v: Variant) -> bool:
	if not v is Array or v.size() != 4: return false
	for n: Variant in v:
		if not E.number(n,0,1): return false
	return true
func validate_record(id: String, v: Dictionary) -> String:
	if id != "minimal" or not E.keys(v,["schema","provider","targets","assets","notices","provenance"]) or v.schema != VERSION or not E.IDs.valid_id(v.provider) or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete versioned minimal HUD profile required."
	if not v.targets is Dictionary or v.targets.size() != TARGETS.size(): return "All stable HUD targets required."
	for target in TARGETS:
		var t: Variant = v.targets.get(target)
		if not t is Dictionary or not E.keys(t,["anchor","offset","size","color","label"]) or not pair(t.anchor,0,1) or not pair(t.offset,-320,320) or not pair(t.size,1,320) or not rgba(t.color) or not t.label is String or t.label.is_empty() or t.label.length() > 128: return "Invalid HUD target: "+target
	if not v.assets is Dictionary or v.assets.size() != 11: return "Complete HUD image target map required."
	for key in ["crosshair","health","fatigue","magicka","breath","compass","compass-strip","steal","grab","info","talk"]:
		if not v.assets.get(key) is String or (not v.assets[key].is_empty() and not E.IDs.valid_id(v.assets[key])): return "Stable optional media target required: "+key
	var n: Variant = v.notices
	if not n is Dictionary or not E.keys(n,["duration","merge_seconds","queued_seconds","capacity","font_size","merge","mode_template","repeat_template","hand_template","drawn_text","holstered_text"]) or not E.number(n.duration,0.1,30) or not E.number(n.merge_seconds,0,10) or not E.number(n.queued_seconds,0.1,60) or not E.N.integer(n.capacity,1,16) or not E.N.integer(n.font_size,8,32) or typeof(n.merge) != TYPE_BOOL: return "Invalid bounded real-time notice policy."
	for key in ["mode_template","repeat_template","hand_template","drawn_text","holstered_text"]:
		if not n[key] is String or n[key].length() > 256 or n[key].is_empty(): return "Bounded notice templates required."
	if not n.mode_template.contains("{mode}") or not n.repeat_template.contains("{text}") or not n.repeat_template.contains("{count}") or not n.hand_template.contains("{hand}"): return "Notice template placeholders required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var r: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("minimal",{})
	if r.is_empty() or views == null or not views.available(r.value.provider): return [{"source":DOMAIN,"reason":"Required HUD view provider unavailable.","provider":r.get("value",{}).get("provider","")}]
	return []

extends RefCounted
## UI-007 declarative appearance/policy. No package script paths execute here.
const DOMAIN := "ui.hud"
const VERSION := "hud-profiles-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const TARGETS := ["crosshair","compass","mode","vitals","effects","routine","announcement"]
const NOTICE_DEFAULTS := {"scroll_seconds":1.0,"rows":7,"spacing":1.0,"acceleration":0.8,"announcement_duration":1.5,"routes":{"combat.ammunition":"announcement","combat.hand":"routine","combat.ready":"off","session.loaded":"routine","session.saved":"routine","interaction.mode":"announcement","interaction.too_far":"announcement","interaction.description":"off","interaction.mechanism.described":"off","interaction.mechanism.lock_info":"announcement","interaction.mechanism.locked":"announcement","interaction.mechanism.picked":"routine","interaction.mechanism.pick_failed":"routine"}}
const ANIMATION_DEFAULTS := {"enabled":true,"hold":0.5,"retrigger":0.25,"seconds":0.4,"loss_colors":{"health":[0,0.22,0,1],"fatigue":[0.44,0,0,1],"magicka":[0,0,0.44,1]},"gain_colors":{"health":[0.6,1,0.6,1],"fatigue":[1,0.5,0.5,1],"magicka":[0.7,0.7,1,1]}}
static func notice_policy(value: Dictionary) -> Dictionary: return NOTICE_DEFAULTS.merged(value,true).duplicate(true)
static func animation_policy(value: Dictionary) -> Dictionary: return ANIMATION_DEFAULTS.merged(value,true).duplicate(true)
static func fields(value: Dictionary, required: Array, optional: Array) -> bool:
	for key: String in required:
		if not value.has(key): return false
	for key: Variant in value:
		if key not in required and key not in optional: return false
	return true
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
	if id != "minimal" or not fields(v,["schema","provider","targets","assets","notices","provenance"],["vitals_animation"]) or v.schema != VERSION or not E.IDs.valid_id(v.provider) or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete versioned minimal HUD profile required."
	if not v.targets is Dictionary or v.targets.size() != TARGETS.size(): return "All stable HUD targets required."
	for target in TARGETS:
		var t: Variant = v.targets.get(target)
		if not t is Dictionary or not E.keys(t,["anchor","offset","size","color","label"]) or not pair(t.anchor,0,1) or not pair(t.offset,-320,320) or not pair(t.size,1,320) or not rgba(t.color) or not t.label is String or t.label.is_empty() or t.label.length() > 128: return "Invalid HUD target: "+target
	if not v.assets is Dictionary or v.assets.size() != 11: return "Complete HUD image target map required."
	for key in ["crosshair","health","fatigue","magicka","breath","compass","compass-strip","steal","grab","info","talk"]:
		if not v.assets.get(key) is String or (not v.assets[key].is_empty() and not E.IDs.valid_id(v.assets[key])): return "Stable optional media target required: "+key
	var n: Variant = v.notices
	if not n is Dictionary or not fields(n,["duration","merge_seconds","queued_seconds","capacity","font_size","merge","mode_template","repeat_template","hand_template","drawn_text","holstered_text"],NOTICE_DEFAULTS.keys()) or not E.number(n.duration,0.1,30) or not E.number(n.merge_seconds,0,10) or not E.number(n.queued_seconds,0.1,60) or not E.N.integer(n.capacity,1,64) or not E.N.integer(n.font_size,8,32) or typeof(n.merge) != TYPE_BOOL: return "Invalid bounded real-time notice policy."
	n = notice_policy(n)
	if not E.number(n.scroll_seconds,0.1,10) or not E.N.integer(n.rows,1,16) or not E.number(n.spacing,0,16) or not E.number(n.acceleration,0,4) or not E.number(n.announcement_duration,0.1,30) or not n.routes is Dictionary or n.routes.size() > 64: return "Invalid scrolling/channel policy."
	for key: Variant in n.routes:
		if not key is String or not E.IDs.valid_id(key) or n.routes[key] not in ["off","routine","announcement"]: return "Invalid semantic notice route."
	for key in ["mode_template","repeat_template","hand_template","drawn_text","holstered_text"]:
		if not n[key] is String or n[key].length() > 256 or n[key].is_empty(): return "Bounded notice templates required."
	if not n.mode_template.contains("{mode}") or not n.repeat_template.contains("{text}") or not n.repeat_template.contains("{count}") or not n.hand_template.contains("{hand}"): return "Notice template placeholders required."
	var a: Variant = v.get("vitals_animation",{})
	if not a is Dictionary: return "Vital animation policy must be an object."
	a = animation_policy(a)
	if not E.keys(a,ANIMATION_DEFAULTS.keys()) or typeof(a.enabled) != TYPE_BOOL or not E.number(a.hold,0,3) or not E.number(a.retrigger,0,3) or not E.number(a.seconds,0.01,3): return "Invalid vital animation timing."
	for key in ["loss_colors","gain_colors"]:
		if not a[key] is Dictionary or not E.keys(a[key],["health","fatigue","magicka"]): return "Complete vital animation colors required."
		for color: Variant in a[key].values():
			if not rgba(color): return "Finite animation RGBA colors required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var r: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{}).get("minimal",{})
	if r.is_empty() or views == null or not views.available(r.value.provider): return [{"source":DOMAIN,"reason":"Required HUD view provider unavailable.","provider":r.get("value",{}).get("provider","")}]
	return []

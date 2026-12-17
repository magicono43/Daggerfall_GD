extends RefCounted
## AV-only definitions. Source light records and fixture poses stay with LOC.
const DOMAIN := "av.dungeon-lighting"
const PATH := "profiles"
const VERSION := "dungeon-lighting-v1"
const STOCK := "privateers-hold"
const DEFAULT_TURN := 3.0
const DEFAULT_SNAP := 30.0
const FILE := "res://content/av/dungeon_lighting.json"
const E = preload("res://scripts/data/enemy_archetypes.gd")

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[],"operations":["add","replace","patch"],
		"required_resources":[PATH],"capabilities":["data."+VERSION]}

func validate_resource_path(path: String) -> String:
	return "" if path == PATH else "Dungeon lighting uses the profiles resource."

func bundled_contributions() -> Array:
	return [{"root":FILE.get_base_dir(),"file":FILE.get_file(),"version":VERSION,"bytes":FileAccess.get_file_as_bytes(FILE)}]

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}

static func flat_id(archive: int, record: int) -> String:
	return "flat-%d-%d" % [archive,record]

static func color(rgb: Array) -> Color:
	return Color(rgb[0],rgb[1],rgb[2])

static func _color(value: Variant) -> bool:
	if not value is Array or value.size() != 3: return false
	for channel: Variant in value:
		if not E.number(channel,0,1): return false
	return true

func validate_references(_resources: Dictionary) -> Array:
	return [] # All profile fields are inline. Scenario DATA qualifies profile selection.

func validate_record(_id: String, p: Dictionary) -> String:
	var fields := ["schema","ambient","classic","fixtures","match_metres","view_distance","shadow_limit","provenance"]
	for optional in ["light_limit","cluster_depth_metres","view_bias","turn_degrees","snap_degrees","swap_seconds"]:
		if p.has(optional): fields.append(optional)
	if not E.keys(p,fields) or p.schema != VERSION:
		return "Complete versioned dungeon lighting profile required."
	if not p.provenance is Dictionary or p.provenance.is_empty():
		return "Dungeon lighting provenance required."
	if not E.keys(p.ambient,["background","color","energy"]) or not _color(p.ambient.background) or not _color(p.ambient.color) or not E.number(p.ambient.energy,0,1):
		return "Dungeon atmosphere requires bounded RGB and ambient energy."
	if not E.keys(p.classic,["color","energy","range_scale","min_metres","max_metres","attenuation"]):
		return "Explicit source light range, color and attenuation required."
	var classic: Dictionary = p.classic
	if not _color(classic.color) or not E.number(classic.energy,0,4) or not E.number(classic.range_scale,0.25,6) or not E.number(classic.min_metres,0.25,5) or not E.number(classic.max_metres,classic.min_metres,20) or not E.number(classic.attenuation,0.5,4):
		return "Invalid dungeon source light tuning."
	# Continue validating legacy v1 turn and blend settings on older overrides.
	# Neither uncapped nor capped rigs use them for selection.
	if not E.number(p.get("view_bias",0),0,8) or not E.number(p.get("swap_seconds",0),0,0.5):
		return "Invalid dungeon light view priority or swap duration."
	if not E.number(p.get("cluster_depth_metres",0),0,4000):
		return "Invalid dungeon lighting depth in metres."
	var turn: Variant = p.get("turn_degrees",DEFAULT_TURN)
	if not E.number(turn,1,15) or not E.number(p.get("snap_degrees",DEFAULT_SNAP),turn,180):
		return "Invalid dungeon light turn or snap angle."
	# Zero explicitly clears an inherited cap. Never allocate from this number.
	var limit: Variant = p.get("light_limit",0)
	if not E.number(p.match_metres,0,4) or not E.number(p.view_distance,12,64) or not E.N.integer(limit,0,2147483647) or not E.N.integer(p.shadow_limit,0,2) or (limit > 0 and p.shadow_limit > limit):
		return "Invalid fixture association or local light budget."
	if not p.fixtures is Dictionary or p.fixtures.size() > 128:
		return "Bounded fixture selector map required."
	for id: String in p.fixtures:
		var rule: Variant = p.fixtures[id]
		# LOC flat_texture packs nine archive bits and seven record bits.
		if not E.keys(rule,["archive","record","color","energy","range_metres","height_metres"]) or not E.N.integer(rule.archive,0,511) or not E.N.integer(rule.record,0,127) or id != flat_id(int(rule.archive),int(rule.record)):
			return "Invalid dungeon flat selector: "+id
		if not _color(rule.color) or not E.number(rule.energy,0,4) or not E.number(rule.range_metres,0.25,12) or not E.number(rule.height_metres,-2,2):
			return "Invalid dungeon fixture tuning: "+id
	return ""

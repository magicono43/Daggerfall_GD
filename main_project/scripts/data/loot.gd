extends RefCounted
## Locked DATA definitions. Extracted baseline does not imply enabled constructors.
const DOMAIN := "item.loot"
const VERSION := "loot-v1"
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const ORDER := ["WP","AM","C1","C2","C3","P1","P2","M1","M2","MI","CL","BK","RL"]
const MAX_ITEMS := 1024
const MAX_CHANCE := 1000000
static func fields(v: Dictionary, names: Array) -> bool:
	return v.size() == names.size() and names.all(func(key: String): return v.has(key))
static func ids(v: Variant, empty := false) -> bool:
	if not v is Array or v.size() > MAX_ITEMS or (v.is_empty() and not empty): return false
	var seen := {}
	for id in v:
		if not id is String or not Paths.valid_id(id) or seen.has(id): return false
		seen[id] = true
	return true
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"item.construction","item.capacity-tender"],"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "Loot uses catalog."
func bundled_contributions() -> Array:
	return [{"root":"res://content/items","file":"loot.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/items/loot.json")}]
func patch_record(previous: Dictionary, patch: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(patch,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Loot version/provenance required."
	match v.get("kind"):
		"table":
			if not fields(v,["schema","kind","classic_key","gold","chances","provenance"]) or not v.classic_key is String or not v.gold is Array or v.gold.size() != 2 or not N.integer(v.gold[0],0,1000000) or not N.integer(v.gold[1],v.gold[0],1000000) or not v.chances is Dictionary or not fields(v.chances,ORDER): return "Complete bounded matrix required."
			for chance in v.chances.values():
				if not (chance is int or chance is float) or not is_finite(float(chance)) or chance < 0 or chance > MAX_CHANCE: return "Chance outside finite 0..1000000 domain."
		"mapping":
			if not fields(v,["schema","kind","index","name","table","provenance"]) or not N.integer(v.index,0,65535) or not v.name is String or not Paths.valid_id(v.table): return "Typed dungeon mapping required."
		"supplement":
			if not fields(v,["schema","kind","table","stages","provenance"]) or not Paths.valid_id(v.table) or not v.stages is Array or v.stages.size() > 32: return "Bounded supplement metadata required."
			for stage in v.stages:
				if not stage is Dictionary or not fields(stage,["id","chance","provider"]) or not Paths.valid_id(stage.id) or not Paths.valid_id(stage.provider) or not N.integer(stage.chance,0,100): return "Typed supplemental baseline required."
		"pool":
			if not fields(v,["schema","kind","provider","candidates","provenance"]) or v.provider not in ["item.generated-v1","pending.magic","pending.map","pending.potion","pending.recipe","pending.ingredients","pending.book","pending.religious"] or not ids(v.candidates): return "Explicit finite supported/pending provider pool required."
		"profile":
			if not fields(v,["schema","kind","table","level_mode","scaling","probability","pools","gold","stages","limit","provenance"]) or not Paths.valid_id(v.table) or v.level_mode not in ["player","enemy","location","fixed"] or v.scaling not in ["baseline-level","fixed"] or v.probability not in ["repeat-truncate-v1","count-v1"] or not v.pools is Dictionary or not N.integer(v.limit,1,MAX_ITEMS) or not v.stages is Array or v.stages.size() > 32: return "Complete bounded declared loot profile required."
			if not v.gold is String or (not v.gold.is_empty() and not Paths.valid_id(v.gold)): return "Explicit denomination or disabled gold required."
			for category in v.pools:
				if category not in ORDER or not Paths.valid_id(v.pools[category]): return "Unknown category/pool."
			var seen := {}
			for stage in v.stages:
				if not stage is Dictionary or not fields(stage,["id","mode","chance","count","pool","provenance"]) or not Paths.valid_id(stage.id) or seen.has(stage.id) or stage.mode not in ["chance","guaranteed"] or not N.integer(stage.chance,0,100) or not N.integer(stage.count,1,MAX_ITEMS) or not Paths.valid_id(stage.pool) or not stage.provenance is Dictionary or stage.provenance.is_empty(): return "Unique ordered finite stage required."
				seen[stage.id] = true
		_: return "Unsupported loot kind."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var issues: Array = []
	for id in records:
		var v: Dictionary = records[id].value
		var refs := {}
		if v.kind in ["mapping","supplement","profile"]: refs[v.table] = "table"
		if v.kind == "profile":
			for pool in v.pools.values(): refs[pool] = "pool"
			for stage in v.stages: refs[stage.pool] = "pool"
			var table: Dictionary = records.get(v.table,{}).get("value",{})
			for category in table.get("chances",{}):
				if table.chances[category] > 0 and not v.pools.has(category): issues.append({"source":id,"reason":"Nonzero category lacks explicit pool: "+category})
				if v.probability == "count-v1" and float(table.chances[category]) != floor(float(table.chances[category])): issues.append({"source":id,"reason":"Count policy requires whole category counts."})
			if table.get("gold",[0,0])[1] > 0 and v.gold.is_empty(): issues.append({"source":id,"reason":"Nonzero gold lacks denomination."})
			if not v.gold.is_empty() and resources.get("item.capacity-tender:profiles",{}).get("records",{}).get(v.gold,{}).get("value",{}).get("kind") != "denomination": issues.append({"source":id,"reason":"Missing gold denomination."})
		if v.kind == "pool" and v.provider == "item.generated-v1":
			for candidate in v.candidates:
				if resources.get("item.construction:profiles",{}).get("records",{}).get(candidate,{}).get("value",{}).get("kind") != "template": issues.append({"source":id,"reason":"Missing ITEM template: "+candidate})
		for ref in refs:
			if records.get(ref,{}).get("value",{}).get("kind") != refs[ref]: issues.append({"source":id,"reason":"Missing typed loot reference: "+ref})
	return issues

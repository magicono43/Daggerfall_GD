extends RefCounted
## Layout-owned declarations; ITEM owns generation and the only contents store.
const L = preload("res://scripts/data/loot.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
static func classic_pose(t: Dictionary) -> bool:
	if not L.fields(t,["frame","position","position_unit","rotation","rotation_unit","scale"]) or t.frame != "classic-block-local-v1" or t.position_unit != "classic-layout-integer" or t.rotation_unit != "classic-angle-2048" or not L.N.equal_input(t.scale,[1,1,1]): return false
	return preload("res://scripts/data/dungeon_assembly_schema.gd").triple(t.position) and preload("res://scripts/data/dungeon_assembly_schema.gd").triple(t.rotation)
static func reason(sources: Variant) -> String:
	if not sources is Array or sources.size() > 1024: return "Bounded dungeon treasure declarations required."
	var seen := {}
	for s in sources:
		if not s is Dictionary or not L.fields(s,["placement","record","role","enabled","required","guard","profile","level_mode","level","body","appearances","placement_policy","provenance"]): return "Complete treasure declaration required."
		if not L.Paths.valid_id(s.placement) or not L.Paths.valid_id(s.record) or s.role != "random-treasure" or typeof(s.enabled) != TYPE_BOOL or typeof(s.required) != TYPE_BOOL or seen.has(s.placement+"/"+s.record): return "Distinct placed record/treasure role required."
		seen[s.placement+"/"+s.record] = true
		if not L.Paths.valid_id(s.profile) or s.level_mode not in ["player","location","fixed"] or not L.N.integer(s.level,1,1000) or not L.Paths.valid_id(s.body) or not L.Paths.valid_id(s.appearances): return "Explicit treasure profile, level and appearance context required."
		if not s.guard is Dictionary or s.guard.size() != 2+int(s.guard.has("payload_sha256")) or not preload("res://scripts/data/geography_inputs.gd").valid_ref(s.guard.get("block")) or not s.guard.get("transform") is Dictionary: return "Original block/pose guard required."
		var t: Dictionary = s.guard.transform
		if not (Frame.valid_native(t) if t.get("frame") == Frame.FRAME else classic_pose(t)): return "Supported source pose required."
		if s.guard.has("payload_sha256") and (not s.guard.payload_sha256 is String or s.guard.payload_sha256.length() != 64 or not s.guard.payload_sha256.is_valid_hex_number(false)): return "Classic payload guard must be SHA-256."
		var p: Variant = s.placement_policy
		if not p is Dictionary or not L.fields(p,["bottom_offset","lift","depth"]) or not p.values().all(func(v): return (v is int or v is float) and is_finite(float(v))) or p.bottom_offset < 0 or p.bottom_offset > 2 or p.lift < 0.05 or p.lift > 1 or p.depth < p.lift or p.depth > 4: return "Bounded vertical treasure support policy required."
		if not s.provenance is Dictionary or s.provenance.is_empty(): return "Treasure provenance required."
	return ""

static func references(sources: Array, resources: Dictionary) -> Array:
	var issues := []
	for s: Dictionary in sources:
		# Disabled declarations retain their stable address but require no providers.
		if not s.enabled: continue
		var p: Dictionary = resources.get("item.loot:catalog",{}).get("records",{}).get(s.profile,{}).get("value",{})
		var a: Dictionary = resources.get("av.world-presentation:catalog",{}).get("records",{}).get(s.appearances,{}).get("value",{})
		if p.get("kind") != "profile" or p.get("level_mode") != s.level_mode or a.get("kind") != "dropped-loot": issues.append({"source":s.placement+"/"+s.record,"reason":"Required typed treasure profile/level/appearance reference missing or incompatible."})
		var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
		if s.body not in construction.get("policy",{}).get("value",{}).get("bodies",[]): issues.append({"source":s.record,"reason":"Required treasure body context unavailable."})
		var pools: Array = p.get("pools",{}).values()
		for stage: Dictionary in p.get("stages",[]): pools.append(stage.pool)
		for pool_id: String in pools:
			var pool: Dictionary = resources.get("item.loot:catalog",{}).get("records",{}).get(pool_id,{}).get("value",{})
			if pool.get("provider") != "item.generated-v1": continue
			for candidate: String in pool.candidates:
				var template: Dictionary = construction.get(candidate,{}).get("value",{})
				if template.get("kind") != "template" or s.body not in template.get("bodies",[]): issues.append({"source":s.record,"reason":"Treasure candidate pool is not closed over the declared body: "+candidate})
	return issues

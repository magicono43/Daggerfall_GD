extends RefCounted
## Effective source identity and checked transforms, independent of visit selection.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
static func source_id(input: Dictionary, s: Dictionary) -> String:
	return "enemy-"+Hash.digest({"layout":input.identity,"placement":s.placement,"record":s.record,"role":s.role})
static func declarations(input: Dictionary, registry: RefCounted) -> Dictionary:
	var result := {}
	var profiles := {}
	var pools := {}
	var declarations: Array = input.data.get("population",{}).get("sources",[]).duplicate()
	declarations.sort_custom(func(a: Dictionary, b: Dictionary):
		return a.record < b.record if a.placement == b.placement else a.placement < b.placement)
	for s: Dictionary in declarations:
		var archetypes := []
		if s.enabled and s.selection.kind == "fixed": archetypes = [s.selection.id]
		if s.enabled and s.selection.kind == "profile":
			var profile: String = s.selection.id
			if not profiles.has(profile):
				var read: Dictionary = registry.query("npc.archetypes","catalog",profile)
				if not read.ok or read.record.value.kind != "population": return {"ok":false,"kind":"population_profile_unavailable"}
				profiles[profile] = read.record.value
			var value: Dictionary = profiles[profile]
			var flag := int(s.guard.parameters.flags)
			if not E.ordered(value) and value.candidates[0].has("flag"):
				archetypes = E.population_choices(value,flag)
			else:
				if not pools.has(profile): pools[profile] = E.population_choices(value,flag)
				archetypes = pools[profile].duplicate()
		var placed: Array = input.data.placements.filter(func(p: Dictionary): return p.id == s.placement and p.block == s.guard.block)
		if placed.size() != 1: return {"ok":false,"kind":"population_placement_changed"}
		var t: Transform3D = Frame.placement(placed[0])*Frame.pose(s.guard.transform)
		var poses := []
		for offset: Array in [[0,0,0]]+s.alternatives:
			var sole: Vector3 = t*Frame.vector(offset)
			var forward: Vector3 = -t.basis.z
			if absf(forward.y) > 0.000001 or absf((t.basis*Vector3.UP).dot(Vector3.UP)-1) > 0.000001: return {"ok":false,"kind":"unsupported_enemy_source_orientation"}
			poses.append({"sole":[sole.x,sole.y,sole.z],"forward":[forward.x,forward.y,forward.z]})
		var id := source_id(input,s)
		var identity := {"layout":input.identity.duplicate(true),"placement":s.placement,"record":s.record,"role":s.role}
		result[id] = {"id":id,"identity":identity,"definition":Hash.digest_plain([s,placed[0]]),"declaration":s.duplicate(true),"slot":{"schema":"npc-archetypes-v1","kind":"slot","layout":input.identity.local,"placement":s.placement,"record":s.record,"archetypes":archetypes,"poses":poses,"required":s.required,"support":s.support.duplicate(true),"provenance":s.provenance.duplicate(true)}}
		if input.data.has("classic_dungeon"): result[id].site_seed = input.data.classic_dungeon.seed
	return {"ok":true,"sources":result}
static func prepare(input: Dictionary, bindings: Dictionary, blocks: Dictionary, registry: RefCounted) -> Dictionary:
	var prepared := declarations(input,registry)
	if not prepared.ok: return prepared
	var covered := {}
	for source: Dictionary in prepared.sources.values():
		var s: Dictionary = source.declaration
		var key: String = s.placement+"/"+s.record
		covered[key] = true
		var b: Dictionary = bindings.get(key,{})
		var block: Dictionary = blocks.get(s.guard.block,{})
		var r: Dictionary = b.get("record",{})
		var params := {"flags":r.get("flags"),"magnitude":r.get("magnitude"),"sound_index":r.get("sound_index"),"action":r.get("action",r.get("unused_action",{}))}
		if b.is_empty() or block.is_empty() or b.definition != block.identity or not preload("res://scripts/loc/dungeon_treasure.gd").guard_matches(s,r,block) or not N.equal_input(params,s.guard.parameters) or not b.transform.is_equal_approx(Frame.placement(input.data.placements.filter(func(p): return p.id == s.placement)[0])*Frame.pose(s.guard.transform)):
			return {"ok":false,"kind":"incompatible_enemy_source","reason":"Enemy source role, parameters, pose, block or payload changed: "+key,"referring":key}
	if input.data.has("population"):
		for key: String in bindings:
			if bindings[key].record.get("marker_purpose") in ["fixed-enemy","random-enemy"] and not covered.has(key): return {"ok":false,"kind":"undeclared_enemy_source","reason":"Every effective enemy marker requires a declared outcome: "+key}
	return prepared

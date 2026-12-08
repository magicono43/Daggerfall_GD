extends RefCounted
## LOC declarations and DATA candidate closure. No selection or actor state.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const T = preload("res://scripts/data/dungeon_treasure.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
static func reason(v: Variant) -> String:
	if not E.keys(v,["schema","claims","dungeon_type","sources","provenance"]) or v.schema != "dungeon-population-v1" or v.claims != "ordinary-unclaimed-only-v1" or not E.N.integer(v.dungeon_type,0,255) or not v.sources is Array or v.sources.size() > 1024 or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete bounded ordinary population declaration required; QUEST claims need their owner."
	var seen := {}
	for s: Variant in v.sources:
		if not E.keys(s,["placement","record","role","enabled","required","guard","selection","support","alternatives","provenance"]) or not E.IDs.valid_id(s.placement) or not E.IDs.valid_id(s.record) or s.role not in ["fixed-enemy","random-enemy"] or typeof(s.enabled) != TYPE_BOOL or typeof(s.required) != TYPE_BOOL or seen.has(s.placement+"/"+s.record): return "Distinct explicit enemy source, role and policy required."
		seen[s.placement+"/"+s.record] = true
		var guard: Variant = s.guard
		if not guard is Dictionary or guard.size() != 3+int(guard.has("payload_sha256")) or not preload("res://scripts/data/geography_inputs.gd").valid_ref(guard.get("block")) or not (Frame.valid_native(guard.get("transform")) or (guard.get("transform") is Dictionary and T.classic_pose(guard.transform))) or not E.keys(guard.get("parameters"),["flags","magnitude","sound_index","action"]): return "Original block, pose and complete marker parameters required."
		for field in ["flags","magnitude","sound_index"]:
			if not E.N.integer(guard.parameters[field],0,65535 if field == "flags" else 255): return "Invalid original marker parameters."
		if not guard.parameters.action is Dictionary: return "Original action metadata required."
		if guard.has("payload_sha256") and (not guard.payload_sha256 is String or guard.payload_sha256.length() != 64 or not guard.payload_sha256.is_valid_hex_number(false)): return "Classic payload SHA-256 required."
		var select: Variant = s.selection
		if not E.keys(select,["kind","id","pending"]) or select.kind not in ["fixed","profile","excluded"] or not select.id is String or not select.pending is Array or select.pending.any(func(x): return not x is String or x.is_empty()): return "Explicit fixed/profile/excluded selection required."
		if select.kind != "excluded" and (not E.IDs.valid_id(select.id) or not select.pending.is_empty()): return "Typed supported selection required."
		if select.kind == "excluded" and (select.id.is_empty() or select.pending.is_empty()): return "Capability exclusion must retain its original type and pending reasons."
		if select.kind == "profile" and s.role != "random-enemy": return "Random profile requires a random source."
		var support_fields := ["lift","depth"]
		if s.support is Dictionary and s.support.has("flying_centre_y"):
			support_fields.append("flying_centre_y")
			if not E.number(s.support.flying_centre_y,-2,2): return "Bounded flying marker centre offset required."
		if not E.keys(s.support,support_fields) or not E.number(s.support.lift,0,2) or not E.number(s.support.depth,0.08,4) or s.support.depth < s.support.lift: return "Bounded source placement policy required."
		if not s.alternatives is Array or s.alternatives.size() > 15: return "Bounded authored alternatives required."
		for offset in s.alternatives:
			if not offset is Array or offset.size() != 3 or offset.any(func(n): return not E.number(n,-2,2)): return "Alternatives are explicit marker-local metre offsets within two metres."
		if not s.provenance is Dictionary or s.provenance.is_empty(): return "Source provenance required."
	return ""
static func closure(s: Dictionary, records: Dictionary) -> Array:
	if s.selection.kind == "fixed": return [s.selection.id]
	if s.selection.kind == "profile": return records.get(s.selection.id,{}).get("value",{}).get("candidates",[]).map(func(c: Dictionary): return c.archetype)
	return []
static func references(v: Dictionary, resources: Dictionary) -> Array:
	var issues := []
	var records: Dictionary = resources.get("npc.archetypes:catalog",{}).get("records",{})
	for s: Dictionary in v.sources:
		if not s.enabled or s.selection.kind == "excluded": continue
		if s.selection.kind == "profile":
			var p: Dictionary = records.get(s.selection.id,{}).get("value",{})
			if p.get("kind") != "population" or p.get("dungeon_type") != v.dungeon_type: issues.append({"source":s.record,"reason":"Required typed population profile/context missing."})
		for id: String in closure(s,records):
			var boundary := E.population_archetype_reason(resources,id)
			if not boundary.is_empty(): issues.append({"source":s.record,"reason":boundary})
			var a: Dictionary = records.get(id,{}).get("value",{})
			var b: Dictionary = records.get(a.get("body",""),{}).get("value",{})
			var m: Dictionary = resources.get("combat.physical:profiles",{}).get("records",{}).get(a.get("physical",""),{}).get("value",{})
			var corpse: Dictionary = resources.get("combat.corpses:profiles",{}).get("records",{}).get(a.get("corpse",""),{}).get("value",{})
			if a.get("kind") != "archetype" or a.get("spells") != {"mode":"explicit","entries":[],"tiers":[]} or b.get("locomotion") not in ["ground","flying"] or b.get("water") != "dry" or a.get("reaction") != "hostile" or m.get("kind") != "model" or m.get("payload") != "none" or m.get("strike") != "none" or m.get("reaction") != "none" or corpse.get("interaction") != "ordinary" or corpse.get("work") != [] or a.get("visual","none") == "none": issues.append({"source":s.record,"reason":"Entire candidate closure requires qualified ordinary noncasting locomotion/melee, art and corpse support: "+id})
	return issues

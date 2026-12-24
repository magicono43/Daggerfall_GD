extends RefCounted
## The declaration is a guard on the resolved layout. Never manufacture
## missing occurrences or infer a link from MAPS building/door row numbers.
const D = preload("res://scripts/data/location_doorway_schema.gd")
const N = D.Common
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const SIDE := 4096 * Frame.CLASSIC_METRES
const TILE := SIDE/16.0
const ROOM_LIGHT := {"ambient":0.86,"energy":0.5,"range":5.0}
const Numbers = preload("res://scripts/data/enemy_archetypes.gd")

static func exact(v: Variant, keys: Array) -> bool:
	return v is Dictionary and v.size() == keys.size() and v.has_all(keys)

static func digest(v: Variant) -> bool:
	return v is String and v.length() == 64 and v.is_valid_hex_number(false) and v == v.to_lower()

static func layout_reason(s: Variant, doors: Dictionary) -> String:
	if not exact(s,["width","height","blocks","models","people","unlinked","climate","provenance"]) or not s.provenance is Dictionary or s.provenance.is_empty() or s.unlinked != "unavailable":
		return "Explicit street grid, model guards, occupants and unavailable surface policy required."
	if not N.integer(s.width,1,8) or not N.integer(s.height,1,8) or not s.blocks is Array or s.blocks.size() != s.width*s.height:
		return "Expected a filled grid of RMB occurrences."
	var ids := {}
	for p: Variant in s.blocks:
		if not exact(p,["id","block","payload"]) or not D.stable_id(p.id) or ids.has(p.id) or not Geo.valid_ref(p.block) or (p.payload != "" and not digest(p.payload)): return "Distinct guarded street placements required."
		ids[p.id] = true
	if not s.models is Array or not s.people is Array or not s.climate is Dictionary: return "Expected model and person lists and a climate palette."
	var seen := {}
	for item: Variant in s.models:
		if not exact(item,["placement","record","id","ordinal","sha256"]) or not ids.has(item.placement) or not D.stable_id(item.record) or not N.integer(item.id,0,4294967295) or not N.integer(item.ordinal,0,32766) or not digest(item.sha256): return "Expected a scoped classic model and exact ordinal and payload."
		var key: String = item.placement+"/"+item.record
		if seen.has(key): return "Ambiguous model resolution "+key
		seen[key] = true
	for k: Variant in s.climate:
		if not k is String or not k.is_valid_int() or str(k.to_int()) != k or not N.integer(k.to_int(),0,511) or not N.integer(s.climate[k],0,511): return "Invalid climate archive substitution."
	var interiors := {}
	for item: Dictionary in doors.get("interiors",[]):
		if not ids.has(item.placement): return "Missing interior placement "+item.placement
		interiors[item.id] = item
	for link: Dictionary in doors.get("links",[]):
		if not ids.has(link.exterior.placement): return "Missing exterior placement for "+link.id
		if not link.has("entry_alias_of") and (link.exterior.placement != interiors[link.interior].placement or link.exit.placement != link.exterior.placement): return "Cross-building entrance or return link "+link.id
	seen.clear()
	for item: Variant in s.people:
		if not exact(item,["interior","record","texture","faction"]) or not interiors.has(item.interior) or not D.stable_id(item.record) or not N.integer(item.faction,-32768,32767) or not _person_image(item.texture): return "Expected placed occupant, faction and sprite guards."
		var key: String = item.interior+"/"+item.record
		if seen.has(key): return "Duplicate occupant "+key
		seen[key] = true
	return ""

static func _person_image(v: Variant) -> bool:
	if v is Array: return v.size()==2 and N.integer(v[0],0,511) and N.integer(v[1],0,127)
	return exact(v,["provider","key","type"]) and v.type=="image" and D.stable_id(v.provider) and D.stable_id(v.key)

static func valid_name(v: Variant) -> bool:
	if v is String: return v.length()<=256 and v.strip_edges()==v
	if not v is Dictionary or v.get("source")!="classic-seed": return false
	return v.size()==1 or (v.size()==2 and v.get("previous") is String and v.previous.length()<=256)

static func reason(v: Dictionary) -> String:
	if not exact(v,["schema","kind","site","layout","host","tile_origin","priority","hidden","buildings","markers","fade","blocked","provenance"]) or not Geo.valid_ref(v.site) or not Geo.valid_ref(v.layout) or v.host == v.layout or not v.tile_origin is Array or v.tile_origin.size() != 2:
		return "Expected geographic settlement with explicit southwest tile origin."
	for n: Variant in v.tile_origin:
		if not N.integer(n,0,127) or int(n)%4 != 0: return "Street terrain fit requires a four-tile aligned origin."
	if not N.integer(v.priority,-32768,32767) or not v.hidden is bool or not v.buildings is Array or not v.markers is Array or v.markers.is_empty() or not D.text(v.blocked) or not exact(v.fade,["enter","exit","first"]): return "Incomplete settlement policy."
	for t: Variant in v.fade.values():
		if not (t is float or t is int) or not is_finite(t) or t < 0 or t > 10: return "Invalid settlement fade duration."
	var seen := {}
	for b: Variant in v.buildings:
		if not b is Dictionary or not exact(b,["placement","building","inspect","enter","name","access"]+(["lighting"] if b.has("lighting") else [])+(["disclosures"] if b.has("disclosures") else [])) or not D.stable_id(b.placement) or not D.stable_id(b.building) or not b.inspect is bool or not b.enter is bool or not valid_name(b.name) or not Geo.valid_disclosures(b.get("disclosures",{})): return "Scoped building discovery and access required."
		var key: String = b.placement+"/"+b.building
		if seen.has(key): return "Duplicate building policy "+key
		seen[key] = true
		var light: Variant = b.get("lighting",ROOM_LIGHT)
		if not exact(light,["ambient","energy","range"]) or not Numbers.number(light.ambient,0.05,1.0) or not Numbers.number(light.energy,0,3) or not Numbers.number(light.range,2,20): return "Bounded room lighting required for "+key
		var a: Variant = b.access
		if not exact(a,["type","quality","name_seed","faction","open","close","closures","permission","locked","quality_text"]) or not N.integer(a.type,0,255) or not N.integer(a.quality,0,255) or not N.integer(a.name_seed,0,65535) or not N.integer(a.faction,0,65535) or not N.integer(a.open,0,23) or not N.integer(a.close,int(a.open)+1,24) or not a.closures is Array or not a.closures.all(D.stable_id) or not a.permission is bool or not a.locked is bool or not N.integer(a.quality_text,0,65534): return "Invalid opening, public permission or lock policy for "+key
	seen.clear()
	for marker: Variant in v.markers:
		if not exact(marker,["id","position","yaw"]) or not D.stable_id(marker.id) or seen.has(marker.id) or not D.vector(marker.position) or not Frame.bounded(Frame.vector(marker.position)) or not (marker.yaw is int or marker.yaw is float) or not is_finite(marker.yaw) or absf(marker.yaw)>180: return "Distinct finite settlement approaches required."
		seen[marker.id] = true
	return ""

static func rect(v: Dictionary, s: Dictionary) -> Array:
	var x: float = v.tile_origin[0]*TILE
	var z: float = (128-v.tile_origin[1])*TILE
	return [x,z-s.height*SIDE,x+s.width*SIDE,z]

static func check_grid(s: Dictionary, placements: Array) -> String:
	var rows := {}
	for p: Dictionary in placements:
		if p.context == "exterior": rows[p.id] = p
	if rows.size() != s.blocks.size(): return "Effective RMB count differs from street grid."
	for i: int in s.blocks.size():
		var expected: Dictionary = s.blocks[i]
		var p: Dictionary = rows.get(expected.id,{})
		if p.get("block") != expected.block: return "Required block changed for "+expected.id
		var x := i%int(s.width)
		var y := i/int(s.width)
		if p.has("transform"):
			var t := Frame.pose(p.transform)
			if t.basis != Basis.IDENTITY or t.origin.distance_to(Vector3(x*SIDE,0,-y*SIDE)) > Frame.POSITION_TOLERANCE: return "Misaligned street transform "+p.id
		elif not N.equal_input(p.get("grid"),[x,y]): return "MAPS grid mismatch "+p.id
	return ""

const NAMED := [0,2,3,5,6,7,8,9,10,11,12,13,14,15,16]

## DFU RMBLayout.GetLocationBuildingData, matching by building type in
## southwest-first MAPS order. Only the fields used by a supported doorway
## are joined. A missing association cannot open a building.
static func metadata(input: Dictionary, blocks: Dictionary, item: Dictionary) -> Dictionary:
	var s: Dictionary = input.location_assembly.streets
	var pool: Array = input.get("exterior",{}).get("buildings",[])
	var counts := {}
	for p: Dictionary in s.blocks:
		var block: Dictionary = blocks[p.block].definition
		for b: Dictionary in block.building_inputs.values():
			var kind: int = b.metadata.building_type
			var index: int = counts.get(kind,0)
			counts[kind] = index+1
			if p.id != item.placement or b.id != item.building: continue
			if input.get("mode") == "authored" or block.get("mode") == "authored" or kind not in NAMED: return b.metadata
			for record: Dictionary in pool:
				if record.building_type != kind: continue
				if index == 0: return record
				index -= 1
			return {}
	return {}

extends RefCounted
## Native authoring. A tier changes only the search, never the required links.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Paths = preload("res://scripts/mod/package_library.gd")

static func _only(row: Dictionary, fields: Array) -> bool:
	for key in row:
		if key not in fields: return false
	return true

static func _number(value: Variant, maximum: int) -> bool:
	return (value is int or value is float) and value>=0 and value<=maximum and value==int(value)

static func _point(value: Variant) -> bool:
	if not value is Array or value.size()!=3: return false
	for n in value:
		if not (n is int or n is float) or not is_finite(n) or absf(n)>8192: return false
	return true

static func inside(box: Array, p: Vector3) -> bool:
	for i in 3:
		if p[i]<box[0][i] or p[i]>=box[1][i]: return false
	return true

static func validate(v: Dictionary) -> String:
	if not _only(v,["kind","tiers","exclusive","links","room","entrance","reveal","temporary","layout","placement","building","interior"]): return "unknown place field"
	if v.get("kind") not in ["settlement","building","dungeon","exterior"]: return "site kind"
	if not v.get("exclusive",false) is bool or not v.get("temporary",false) is bool or v.get("reveal","none") not in ["none","text","partial","exact"]: return "disclosure or reservation policy"
	if v.get("temporary",false) and v.get("reveal") not in ["partial","exact"]: return "temporary map disclosure"
	if v.has("layout") and not Geo.valid_ref(v.layout): return "stable layout"
	for field in ["placement","building","interior","entrance"]:
		if v.has(field) and not Paths.valid_id(v[field]): return "stable "+field
	if (v.has("building") or v.has("interior")) and v.kind!="building": return "building scope"
	if v.has("building") and not v.has("placement"): return "placed building"
	if v.has("placement") and v.kind not in ["dungeon","building"]: return "placement needs an interior or dungeon"
	if v.has("room"):
		if v.kind not in ["dungeon","building"] or not v.room is Array or v.room.size()!=2 or not _point(v.room[0]) or not _point(v.room[1]): return "room bounds in layout metres"
		for i in 3:
			if v.room[0][i]>=v.room[1][i]: return "nonempty room"
	if v.has("entrance") and (v.has("room") or v.kind not in ["building","dungeon"]): return "verified threshold"
	if not v.get("tiers") is Array or v.tiers.is_empty(): return "ordered tiers"
	for t in v.tiers:
		if not t is Dictionary or not _only(t,["scope","sites","regions","type","issuer"]): return "tier fields"
		if t.get("scope") not in ["fixed","local","remote","wide","cross"]: return "selector scope"
		if t.scope=="fixed" and not t.has("sites"): return "fixed IDs"
		if t.has("issuer") and (t.scope!="local" or v.kind!="building" or not t.issuer is bool or not t.issuer): return "issuing building"
		for field in ["sites","regions"]:
			if not t.has(field): continue
			if not t[field] is Array or t[field].is_empty(): return "nonempty "+field
			for id in t[field]:
				if not Geo.valid_ref(id): return "stable "+field
		if t.has("type"):
			if not _number(t.type,{"building":255,"dungeon":254,"exterior":31,"settlement":31}[v.kind]): return "type range"
			t.type = int(t.type)
	if not v.get("links",{}) is Dictionary: return "resource requirements"
	for id in v.get("links",{}):
		var link: Variant = v.links[id]
		if not Paths.valid_id(id) or not link is Dictionary or not _only(link,["role","slots","capacity"]): return "logical resource"
		if link.get("role") not in ["person","item","foe"] or not link.get("slots") is Array or link.slots.is_empty(): return "role and ordered slots"
		if not _number(link.get("capacity",1),2147483647) or link.get("capacity",1)<1: return "positive capacity"
		link.capacity = int(link.get("capacity",1))
		for slot in link.slots:
			if not slot is Dictionary: return "slot"
			if slot.has("point"):
				if slot.size()!=1 or not v.has("room") or not _point(slot.point) or not inside(v.room,Vector3(slot.point[0],slot.point[1],slot.point[2])): return "bounded local point"
			else:
				if not _only(slot,["placement","record","replace"]) or not Paths.valid_id(slot.get("placement")) or not Paths.valid_id(slot.get("record")): return "placed record"
				if v.has("placement") and v.placement!=slot.placement: return "allowed placement"
				if slot.has("replace") and (link.role!="foe" or link.capacity!=1 or not slot.replace is bool or not slot.replace): return "exclusive foe slot"
				if v.kind not in ["building","dungeon"]: return "interior marker"
	return ""

static func imported(v: Dictionary) -> Dictionary:
	var row: Dictionary = v.parameters
	if row.p1==0 and row.p2==-1: return {}
	var scope: String = v.selector
	if row.p1==1: scope = "remote"
	var t := {"scope":scope}
	if row.p2>=0: t.type = int(row.p2)
	var tiers := [t]
	if row.p1==1 and row.p2>=0: tiers.append({"scope":"remote"})
	return {"kind":["building","dungeon","exterior"][int(row.p1)],"tiers":tiers,"reveal":"exact"}

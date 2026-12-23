extends RefCounted
## Supplemental dry areas on a bounded, continuous RMB host floor. The
## placement, site and host are independent identities. No terrain inferred.
const VERSION := "exterior-area-v1"
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Door = preload("res://scripts/data/location_doorway_schema.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Registry = preload("res://scripts/data/definition_registry.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const CELL := 8.0
const Streets = preload("res://scripts/data/settlement_inputs.gd")
var _districts := {}
var _hosts := {}
var _frames := {}
var _areas := {}
var _sites := {}

static func _number(n: Variant) -> bool:
	return (n is float or n is int) and is_finite(float(n)) and absf(n) <= Frame.MAX_LOCAL_METRES

static func validate(v: Dictionary) -> String:
	if not Geo.valid_ref(v.get("host")) or not v.get("provenance") is Dictionary or v.provenance.is_empty():
		return "Expected an exterior host layout and provenance."
	match v.get("kind"):
		"settlement": return Streets.reason(v)
		"frame":
			if v.size() != 6 or not Geo.valid_ref(v.get("site")) or not v.get("tile_origin") is Array or v.tile_origin.size() != 2 or not N.integer(v.tile_origin[0],0,127) or not N.integer(v.tile_origin[1],0,127):
				return "Expected one site and southwest tile origin."
			return ""
		"town":
			if v.size() != 9+int(v.has("footprint"))+int(v.has("areas"))+int(v.has("buildings")) or not Geo.valid_ref(v.get("site")) or not Geo.valid_ref(v.get("layout")) or v.host == v.layout or not v.get("markers") is Array or v.markers.is_empty():
				return "Town requires a distinct layout, geographic site and ordered arrival markers."
			if v.has("buildings"):
				if not v.buildings is Array or not v.has("footprint"): return "Building discovery requires a footprint and an array of policies."
				var seen := {}
				for b: Variant in v.buildings:
					if not b is Dictionary or b.size() != 5+int(b.has("disclosures")) or not Door.stable_id(b.get("placement")) or not Door.stable_id(b.get("building")) or not b.get("inspect") is bool or not b.get("enter") is bool or not b.get("name") is String or b.name.length() > 256 or b.name != b.name.strip_edges() or not Geo.valid_disclosures(b.get("disclosures",{})):
						return "Expected placement, building, inspect, enter, name and optional authorized disclosures."
					var key: String = b.placement+"/"+b.building
					if seen.has(key): return "Duplicate building discovery policy for "+key
					seen[key] = true
			if v.has("footprint"):
				var f: Variant = v.footprint
				if not f is Dictionary or f.size() != 3 or not _rectangle(f.get("bounds")) or not N.integer(f.get("priority"),-32768,32767) or not f.get("hidden") is bool:
					return "footprint requires ordered X/Z bounds, integer priority and explicit hidden flag."
			if v.has("areas"):
				if not v.areas is Dictionary or not v.has("footprint"): return "areas require a town footprint."
				for policy: String in v.areas:
					if policy not in ["law","ambience","discovery"] or not _rectangle(v.areas[policy]):
						return "areas requires independent law, ambience or discovery X/Z bounds."
		"feature":
			if v.size() != 6+int(v.has("tint")): return "Independent features take center, size and optional tint."
			if v.has("tint"):
				if not Door.vector(v.tint): return "Expected an RGB tint."
				for channel: Variant in v.tint:
					if not _number(channel) or channel < 0 or channel > 1: return "Expected RGB channels from zero to one."
		_: return "Unsupported exterior area kind."
	if not Door.vector(v.get("center")) or not Door.vector(v.get("size")): return "Expected center and size in metres."
	for axis in 3:
		if not _number(v.center[axis]) or not _number(v.size[axis]) or v.size[axis] < 0.05: return "Unsafe exterior area dimensions."
	if v.kind == "feature": return ""
	var ids := {}
	for m: Variant in v.markers:
		if not m is Dictionary or m.size() != 3 or not Door.stable_id(m.get("id")) or ids.has(m.id) or not Door.vector(m.get("position")) or not _number(m.get("yaw")) or absf(m.yaw) > 180.0:
			return "Expected distinct arrival IDs, capsule centers and yaw in degrees."
		ids[m.id] = true
		if not box(v).has_point(Frame.vector(m.position)): return "Arrival leaves its authored area."
	return ""

static func _rectangle(bounds: Variant) -> bool:
	if not bounds is Array or bounds.size() != 4: return false
	for n: Variant in bounds:
		if not _number(n): return false
	return bounds[2]-bounds[0] >= 0.05 and bounds[3]-bounds[1] >= 0.05

## Half-open rectangles in authored host metres. Use scalar endpoints, not
## Rect2.end (another float32 addition can move an otherwise shared edge).
static func _overlap(a: Array, b: Array) -> bool:
	return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]

static func _check_presence(row: Dictionary, lo: Vector3, hi: Vector3, seen: Dictionary, issue: Callable) -> Dictionary:
	var v: Dictionary = row.value
	var f: Dictionary = v.footprint
	for bounds: Array in [f.bounds]+v.get("areas",{}).values():
		if bounds[0] < lo.x or bounds[1] < lo.z or bounds[2] > hi.x or bounds[3] > hi.z:
			return issue.call(row,"footprint" if is_same(bounds,f.bounds) else "areas","Presence outside prepared host.",v.host)
	var group: String = "presence/"+v.host+"/"+str(int(f.priority))
	if not seen.has(group): seen[group] = []
	for other: Dictionary in seen[group]:
		if _overlap(f.bounds,other.value.footprint.bounds):
			var previous: Dictionary = other.fields.footprint
			var changed_here: bool = row.fields.footprint != row.contributors.front()
			var blame: Dictionary = other if previous.provider == "@loose" or (not changed_here and previous != other.contributors.front()) else row
			return issue.call(blame,"footprint","Overlapping towns require distinct priorities.",other.value.site if blame == row else v.site)
	seen[group].append(row)
	return {}

static func box(v: Dictionary) -> AABB:
	if v.kind == "settlement":
		if v.has("bounds"): return v.bounds
		return AABB(Frame.vector(v.center)-Vector3(0,64,v.size[2]),Frame.vector(v.size))
	var size := Frame.vector(v.size)
	return AABB(Frame.vector(v.center)-size*0.5,size)

static func references(v: Dictionary, domain: String) -> Array:
	if domain == Geo.DOMAIN: return [v.site] if v.has("site") else []
	return [v.host,v.layout] if v.has("layout") else [v.host]

static func blocks(resources: Dictionary, v: Dictionary, lookup: Callable) -> Array:
	var result := []
	for layout: String in references(v,"layout.inputs"):
		for p: Dictionary in lookup.call(resources,"layout.inputs",layout).get("data",{}).get("location_assembly",{}).get("streets",{}).get("blocks",[]):
			result.append(p.block)
		for p: Dictionary in lookup.call(resources,"layout.inputs",layout).get("data",{}).get("placements",[]):
			if p.context == "exterior": result.append(p.block)
	return result

static func check(resources: Dictionary, row: Dictionary, lookup: Callable, issue: Callable, seen: Dictionary) -> Dictionary:
	var v: Dictionary = row.value
	var host: Dictionary = lookup.call(resources,"layout.inputs",v.host)
	var env: Dictionary = host.get("data",{}).get("location_assembly",{}).get("actor_environment",{})
	if host.get("kind") != "layout" or env.get("water") != "dry" or not env.has("bounds"):
		return issue.call(row,"host","Bounded dry RMB host required.",v.host)
	var lo := Frame.vector(env.bounds.minimum)
	var hi := Frame.vector(env.bounds.maximum)
	var side := Frame.point([4096,0,0]).x
	if hi.x-lo.x > side or hi.z-lo.z > side: return issue.call(row,"host","Extent exceeds the single qualified RMB floor.",v.host)
	if v.kind == "settlement": return _check_streets(resources,row,lookup,issue,seen)
	if v.kind != "frame":
		var b := box(v)
		if not b.position.is_finite() or not b.end.is_finite() or not AABB(lo,hi-lo).encloses(b):
			# A later unrelated field edit must not take the blame. Walk the
			# actual contributor order back to the last changed bound.
			var field := "center"
			for source: Dictionary in row.contributors:
				if source == row.fields.center: field = "center"
				elif source == row.fields.size: field = "size"
			return issue.call(row,field,"Area outside bounded host collision.",v.host)
	if v.kind == "feature": return {}
	var site: Dictionary = lookup.call(resources,Geo.DOMAIN,v.site)
	if site.get("kind") != "location": return issue.call(row,"site","Unknown exterior site.",v.site)
	var key: String = "frame/"+v.host if v.kind == "frame" else "town/"+v.host+"/"+v.site
	if seen.has(key): return issue.call(row,"site","Ambiguous area binding.",key)
	seen[key] = row
	if v.kind == "frame":
		if host.data.location != v.site: return issue.call(row,"site","Frame site differs from host.",v.site)
		for p in [lo,hi]:
			var local := Vector2(v.tile_origin[0]*6.4+p.x,(128-v.tile_origin[1])*6.4+p.z)
			if local.x < 0 or local.y < 0 or maxf(local.x,local.y) >= 819.2: return issue.call(row,"tile_origin","Frame exceeds its prepared pixel.",v.host)
		return {}
	var layout: Dictionary = lookup.call(resources,"layout.inputs",v.layout)
	if layout.get("kind") != "layout" or layout.data.location != v.site or not layout.data.get("location_assembly",{}).has("doorways") or layout.data.placements.is_empty():
		return issue.call(row,"layout","Town requires its own linked RMB building layout.",v.layout)
	for b: Dictionary in v.get("buildings",[]):
		if not bound(layout.data,b.placement,b.building):
			return issue.call(row,"buildings","Discovery requires a linked placement and building in "+v.layout,b.placement+"/"+b.building)
	for p: Dictionary in layout.data.placements:
		var block: Dictionary = lookup.call(resources,"layout.inputs",p.block)
		if p.context != "exterior" or block.get("kind") != "block" or block.data.format != "RMB" or block.data.mode != "authored":
			return issue.call(row,"layout","Authored exterior RMB occurrences required.",v.layout)
	if v.has("footprint"): return _check_presence(row,lo,hi,seen,issue)
	return {}

static func _check_streets(resources: Dictionary, row: Dictionary, lookup: Callable, issue: Callable, seen: Dictionary) -> Dictionary:
	var v: Dictionary = row.value
	var site: Dictionary = lookup.call(resources,Geo.DOMAIN,v.site)
	if site.get("kind") != "location": return issue.call(row,"site","Unknown geographic settlement.",v.site)
	var key: String = "town/"+v.host+"/"+v.site
	if seen.has(key): return issue.call(row,"site","Duplicate settlement.",key)
	seen[key] = row
	var layout: Dictionary = lookup.call(resources,"layout.inputs",v.layout).get("data",{})
	var s: Dictionary = layout.get("location_assembly",{}).get("streets",{})
	if s.is_empty() or layout.location != v.site: return issue.call(row,"layout","A matching street layout is required.",v.layout)
	if layout.mode == "authored":
		var problem := Streets.check_grid(s,layout.placements)
		if not problem.is_empty(): return issue.call(row,"layout",problem,v.layout)
	for p: Dictionary in s.blocks:
		var block: Dictionary = lookup.call(resources,"layout.inputs",p.block)
		if block.get("data",{}).get("format") != "RMB" or (block.data.mode == "classic-source" and block.input.payload_sha256 != p.payload) or (block.data.mode == "authored" and p.payload != ""):
			return issue.call(row,"layout","Street block or payload mismatch at "+p.id,p.block)
	for b: Dictionary in v.buildings:
		if not bound(layout,b.placement,b.building): return issue.call(row,"buildings","Missing placed doorway for "+v.layout,b.placement+"/"+b.building)
	for item: Dictionary in layout.location_assembly.get("doorways",{}).get("interiors",[]):
		if not building_policy(v,item.placement,item.building).has("access") or not bound(layout,item.placement,item.building,"",item.id):
			return issue.call(row,"buildings","Missing required access or return link.",item.id)
	var rect := Streets.rect(v,s)
	if minf(rect[0],rect[1]) < 25.6 or maxf(rect[2],rect[3]) > 793.6:
		return issue.call(row,"tile_origin","The dry support stencil must fit in the site pixel.",v.site)
	var pixel := "bed/%d/%d" % [int(site.data.position[0]),int(site.data.position[1])]
	if not seen.has(pixel): seen[pixel] = []
	for other: Dictionary in seen[pixel]:
		if _overlap(rect,other.rect): return issue.call(row,"tile_origin","Overlapping physical street beds.",other.site)
	seen[pixel].append({"rect":rect,"site":v.site})
	for m: Dictionary in v.markers:
		if absf(m.position[1]) > 3 or m.position[0] < -Streets.TILE or m.position[0] > s.width*Streets.SIDE+Streets.TILE or m.position[2] > Streets.TILE or m.position[2] < -s.height*Streets.SIDE-Streets.TILE:
			return issue.call(row,"markers","Arrival outside the fitted street approach.",m.id)
	return {}

static func bound(layout: Dictionary, placement: String, building: String, entrance := "", interior := "") -> bool:
	var doors: Dictionary = layout.get("location_assembly",{}).get("doorways",{})
	for entry: Dictionary in doors.get("interiors",[]):
		if entry.placement != placement or entry.building != building: continue
		if not interior.is_empty() and entry.id != interior: continue
		for link: Dictionary in doors.links:
			if link.get("return_only",false): continue
			if not entrance.is_empty() and link.id != entrance: continue
			var canonical := link
			if link.has("entry_alias_of"):
				for other: Dictionary in doors.links:
					if other.id == link.entry_alias_of: canonical = other
			if canonical.get("interior") == entry.id and link.exterior.placement == placement: return true
	return false

static func building_policy(area: Dictionary, placement: String, building: String) -> Dictionary:
	for row: Dictionary in area.get("buildings",[]):
		if row.placement == placement and row.building == building: return row
	return {"inspect":true,"enter":true,"name":""}

static func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

static func _index_presence(grid: Dictionary, a: Dictionary, region: String) -> void:
	if not a.has("footprint"): return
	var policies: Dictionary = a.get("areas",{}).merged({"town":a.footprint.bounds})
	for policy: String in policies:
		var b: Array = policies[policy]
		var area := {"policy":policy,"site":a.site,"region":region,"bounds":b,"priority":int(a.footprint.priority),
			"hidden":a.footprint.hidden,"separate_discovery":policies.has("discovery")}
		for x in range(floori(b[0]/CELL),floori(b[2]/CELL)+1):
			for z in range(floori(b[1]/CELL),floori(b[3]/CELL)+1):
				var k := Vector2i(x,z)
				if not grid.has(k): grid[k] = []
				grid[k].append(area)

func publish(resources: Dictionary, rows: Array, lookup: Callable, anchors := {}, names := preload("res://scripts/data/placed_name_compatibility.gd").new()) -> void:
	var versions := {}
	for row: Dictionary in rows:
		var a: Dictionary = row.value.duplicate(true)
		a.id = row.identity.local
		var inputs := [names.crossing(row)]
		var layouts := references(a,"layout.inputs")+blocks(resources,a,lookup)
		for ref_: String in layouts+references(a,Geo.DOMAIN):
			var domain := "layout.inputs" if ref_ in layouts else Geo.DOMAIN
			var key := domain+":"+ref_
			if not versions.has(key):
				var target: Dictionary = resources[domain+":"+ref_.get_slice("#",0)].records[ref_.get_slice("#",1)]
				versions[key] = Hash.digest_plain(names.geography(target) if domain==Geo.DOMAIN else Registry.persistence_record(target))
			inputs.append(versions[key])
		a.version = Hash.digest_plain(inputs)
		if not _hosts.has(a.host): _hosts[a.host] = {"ids":{},"grid":{},"bounds":{},"presence":{}}
		var group: Dictionary = _hosts[a.host]
		group.ids[a.id] = a.version
		if a.kind == "frame":
			var site: Dictionary = lookup.call(resources,Geo.DOMAIN,a.site).data
			a.pixel = site.position.duplicate()
			a.site_region = site.region
			a.extent = lookup.call(resources,"layout.inputs",a.host).data.location_assembly.actor_environment.bounds.duplicate(true)
			_frames[a.host] = a
			continue
		if a.kind == "settlement":
			var site: Dictionary = lookup.call(resources,Geo.DOMAIN,a.site).data
			var home: Dictionary = anchors[a.host]
			var grid: Dictionary = lookup.call(resources,"layout.inputs",a.layout).data.location_assembly.streets
			var x: float = ((site.position[0]-home.pixel[0])*128+a.tile_origin[0]-home.tile_origin[0])*Streets.TILE
			var z: float = ((site.position[1]-home.pixel[1])*128+home.tile_origin[1]-a.tile_origin[1])*Streets.TILE
			var b := [x,z-grid.height*Streets.SIDE,x+grid.width*Streets.SIDE,z]
			a.center = [x,0,z] # Southwest origin of the grid.
			a.pixel = [int(site.position[0]),int(site.position[1])]
			a.region = site.region
			a.footprint = {"bounds":b,"priority":a.priority,"hidden":a.hidden}
			a.size = [grid.width*Streets.SIDE,128,grid.height*Streets.SIDE]
			for marker: Dictionary in a.markers:
				marker.position[0] += x
				marker.position[2] += z
			var pixel := Vector2i(site.position[0],site.position[1])
			if not _districts.has(a.host): _districts[a.host] = {}
			if not _districts[a.host].has(pixel): _districts[a.host][pixel] = []
			var district := {"id":a.id,"site":a.site,"region":site.region,"policy":"town","bounds":b,"priority":a.priority,
				"hidden":a.hidden,"separate_discovery":false,"blocks":[]}
			for i in grid.blocks.size():
				var p: Dictionary = grid.blocks[i]
				var id: String = a.id+"/"+p.id
				var origin := Vector3(x+(i%int(grid.width))*Streets.SIDE,-64,z-(1+i/int(grid.width))*Streets.SIDE)
				var box_ := AABB(origin,Vector3(Streets.SIDE,128,Streets.SIDE))
				district.blocks.append({"id":id,"box":box_})
				_areas[id] = a.merged({"id":id,"placement":p.id,"bounds":box_,"settlement":a.id},true)
			_districts[a.host][pixel].append(district)
			_sites[a.host+"/"+a.site] = a.id
			_areas[a.id] = a
			continue
		if a.kind == "town":
			_sites[a.host+"/"+a.site] = a.id
			_index_presence(group.presence,a,lookup.call(resources,Geo.DOMAIN,a.site).data.region)
		var bounds := box(a)
		group.bounds[a.id] = bounds
		var first := cell(bounds.position)
		var last := cell(bounds.end)
		for x in range(first.x,last.x+1):
			for z in range(first.y,last.y+1):
				var k := Vector2i(x,z)
				if not group.grid.has(k): group.grid[k] = []
				group.grid[k].append(a.id)
		_areas[a.id] = a
	for group: Dictionary in _hosts.values():
		group.version = Hash.digest_plain(group.ids)
		group.erase("ids")
		for ids: Array in group.grid.values(): ids.sort()

func version(host: String) -> String:
	return _hosts.get(host,{}).get("version","")

func query(q: Dictionary) -> Dictionary:
	var host: String = q.host
	match q.get("op"):
		"frame":
			var route: Dictionary = _frames.get(host,{})
			return {"ok":true,"route":route.merged({"coverage":version(host)}) if not route.is_empty() else {}}
		"district": return {"ok":true,"sites":_districts.get(host,{}).get(q.get("pixel"),[])}
		"coverage": return {"ok":true,"streets":_districts.has(host),"version":version(host),"grid":_hosts.get(host,{}).get("grid",{}),"bounds":_hosts.get(host,{}).get("bounds",{}),"presence":_hosts.get(host,{}).get("presence",{})}
		"area":
			var id: Variant = q.get("id","")
			if q.get("site") is String: id = _sites.get(host+"/"+q.site,"")
			if id is String and _areas.has(id) and _areas[id].host == host:
				return {"ok":true,"area":_areas[id]}
	return {"ok":false,"reason":"Required exterior identity unavailable."}

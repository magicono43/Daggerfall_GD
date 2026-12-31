extends RefCounted
## Resolve settlements against the published geographic pixel index. The same
## grid drives terrain, residency, placed interaction and cold restore.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const LAYOUT := "layout.inputs"
const WIDTH := Streets.TILE * 128
var hosts := {}
var policies := {}
var _registry: WeakRef
var _areas: RefCounted

func _init(registry: RefCounted, areas: RefCounted) -> void:
	_registry = weakref(registry)
	_areas = areas

func _grid(host: String, site: String) -> Dictionary:
	if site == hosts[host].site or _areas.query({"op":"area","host":host,"site":site}).ok:
		return {"ok":false,"kind":"not_classic"}
	return _registry.get_ref().point_query(LAYOUT,{"op":"classic-grid","site":site})

func _pixel(host: String, pixel: Vector2i) -> Dictionary:
	var found: Dictionary = _registry.get_ref().point_query(Geo.DOMAIN,{"op":"sites","pixel":[pixel.x,pixel.y]})
	if not found.ok: return found
	var grids := []
	for site: String in found.sites:
		var grid := _grid(host,site)
		if grid.ok: grids.append(grid)
		elif grid.get("kind") != "not_classic": return grid
	return {"ok":true,"grids":grids}

func beds(pixel: Vector2i, pad: float, bounds: Array) -> Dictionary:
	var effects := []
	for host: String in hosts:
		for i in range(-1,2):
			for j in range(-1,2):
				var near := pixel-Vector2i(i,j)
				if not Geo.contains(bounds,near.x,near.y): continue
				var read := _pixel(host,near)
				if not read.ok: return read
				for g: Dictionary in read.grids:
					var b := Streets.rect(g,g)
					if b[2]+pad < i*WIDTH or b[0]-pad > (i+1)*WIDTH or b[3]+pad < j*WIDTH or b[1]-pad > (j+1)*WIDTH: continue
					effects.append({"id":g.site,"kind":"host","pixel":g.pixel,"rect_m":b,
						"site":g.site,"water":"dry","streets":g.blocks.map(func(p: Dictionary): return p.id),
						"width":int(g.width),"host":host,"version":g.version})
	return {"ok":true,"effects":effects}

func _area(host: String, g: Dictionary) -> Dictionary:
	var home: Dictionary = hosts[host]
	var x: float = ((g.pixel[0]-home.pixel[0])*128+g.tile_origin[0]-home.tile_origin[0])*Streets.TILE
	var z: float = ((g.pixel[1]-home.pixel[1])*128+home.tile_origin[1]-g.tile_origin[1])*Streets.TILE
	var w: float = g.width*Streets.SIDE
	var h: float = g.height*Streets.SIDE
	return {"schema":"exterior-area-v1","kind":"settlement","site":g.site,"layout":g.site,"host":host,
		"id":g.site,"pixel":g.pixel,"region":g.region,"tile_origin":g.tile_origin,"priority":0,"hidden":false,
		"center":[x,0,z],"size":[w,128,h],"footprint":{"bounds":[x,z-h,x+w,z],"priority":0,"hidden":false},
		"markers":[{"id":"south-approach","position":[x+w/2,0.91,z-1.5],"yaw":0}],
		"automatic":true,"version":Hash.digest_plain([g.version,home,host]),"buildings":[],
		"fade":home.fade,"blocked":home.blocked,"provenance":{"source":"Classic exterior grid"}}

static func _box(area: Dictionary, g: Dictionary, i: int) -> AABB:
	var x: float = area.center[0]+(i%int(g.width))*Streets.SIDE
	var z: float = area.center[2]-(1+i/int(g.width))*Streets.SIDE
	return AABB(Vector3(x,-64,z),Vector3(Streets.SIDE,128,Streets.SIDE))

func query(q: Dictionary) -> Dictionary:
	var read: Dictionary = _areas.query(q)
	var host: String = q.host
	if not hosts.has(host): return read
	match q.get("op"):
		"map-restrictions":
			var blocked := []
			if not Geo.valid_ref(q.get("site")): return {"ok":false}
			var overrides: Dictionary = policies[host].rules.overrides
			var prefix: String = q.site.get_slice("#",1)+"/"
			for key: String in overrides:
				if not key.begins_with(prefix): continue
				var rule: Dictionary = overrides[key]
				if not rule.get("inspect",true) and not rule.get("enter",true): blocked.append([key.get_slice("/",1),key.get_slice("/",2)])
			return {"ok":true,"blocked":blocked}
		"building-name":
			if not q.get("access") is Dictionary or not q.access.has_all(["type","name_seed","faction"]) or not Geo.valid_ref(q.get("site")):
				return {"ok":false,"kind":"invalid_name_context"}
			return policies[host].candidate(_registry.get_ref(),q.site,q.access)
		"coverage":
			read.streets = true
			return read
		"district":
			if not q.get("pixel") is Vector2i: return read
			var found := _pixel(host,q.pixel)
			if not found.ok: return found
			var sites: Array = read.sites.duplicate()
			for g: Dictionary in found.grids:
				var area := _area(host,g)
				var blocks := []
				for i in g.blocks.size():
					blocks.append({"id":area.id+"/"+g.blocks[i].id,"box":_box(area,g,i)})
				sites.append({"id":area.id,"site":area.site,"region":area.region,"policy":"town",
					"bounds":area.footprint.bounds,"priority":area.priority,"hidden":area.hidden,
					"separate_discovery":false,"blocks":blocks})
			return {"ok":true,"sites":sites}
		"area":
			if read.ok:
				if read.area.kind != "settlement" or read.area.layout != read.area.site: return read
				return _with_unit(read.area,q)
			var site: Variant = q.get("site",q.get("id",""))
			if not site is String: return read
			var placement := ""
			if not q.has("site") and site.contains("#") and site.get_slice("#",1).contains("/"):
				placement = site.get_slice("#",1).get_slice("/",1)
				site = site.left(site.rfind("/"))
			var g := _grid(host,site)
			if not g.ok: return read if g.get("kind") == "not_classic" else g
			var area := _area(host,g)
			if not placement.is_empty():
				var index: int = g.blocks.find_custom(func(p: Dictionary): return p.id == placement)
				if index < 0 or q.id != site+"/"+placement: return read
				area.merge({"placement":placement,"settlement":site,"id":q.id,"bounds":_box(area,g,index)},true)
				# Explicit areas already returned above. Reserve this generated
				# occurrence before doing any per-building work.
				if q.get("reserve",false)==true:
					return {"ok":true,"area":area,"block":g.blocks[index],"grid_version":g.version}
			return _with_unit(area,q)
	return read

func _with_unit(area: Dictionary, q: Dictionary) -> Dictionary:
	var placement: Variant = area.get("placement",q.get("placement",""))
	if placement == "": return {"ok":true,"area":area}
	var unit_query := {"op":"classic-unit","site":area.site,"placement":placement}
	if q.get("signs_only",false)==true: unit_query.signs_only = true
	var unit: Dictionary = _registry.get_ref().point_query(LAYOUT,unit_query)
	if not unit.ok:
		if unit.get("kind") == "not_classic" and not area.get("automatic",false): return {"ok":true,"area":area}
		return unit
	var buildings: Array = area.buildings.duplicate()
	for i in buildings.size():
		var building: Dictionary = buildings[i]
		if building.placement!=placement or not building.name is Dictionary: continue
		# A seeded sign opts into the placed classic override. Explicit
		# authored literals, including an empty name, retain precedence.
		var address: String = area.site.get_slice("#",1)+"/"+placement+"/"+building.building
		var override: Dictionary = policies[area.host].rules.overrides.get(address,{})
		if override.has("name"): buildings[i] = building.merged({"name":override.name},true)
	for id: String in unit.metadata:
		if not buildings.any(func(other: Dictionary): return other.placement == placement and other.building == id):
			buildings.append(policies[area.host].resolve(_registry.get_ref(),area,placement,id,unit.metadata[id]))
	var resolved := area.merged({"buildings":buildings,"automatic":true},true)
	if unit.has("rooms"):
		return {"ok":true,"rooms":unit.rooms,"area":{"layout":area.layout,"center":area.center,"hidden":area.hidden,
			"buildings":buildings.filter(func(b):return b.placement==placement)}}
	return {"ok":true,"area":resolved,"doorways":unit.doorways,"issues":unit.issues,"portals":unit.portals,"dungeon":unit.get("dungeon",{})}

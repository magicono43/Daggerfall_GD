extends RefCounted
## Ordered DATA adapter. Build a small spatial index only for authored
## influences. Unoccupied geography costs no terrain storage at startup.
const Schema = preload("res://scripts/data/terrain_schema.gd")
const Geo = Schema.Geo
const Routes = Schema.Routes
const Crossings = preload("res://scripts/data/dungeon_crossings.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const DOMAIN := "world.terrain"
const ACTIVE := "packs/stock#active"
const ROOT := "res://content/geography"
const WIDTH := Routes.PIXEL_METRES
var _registry: WeakRef
var _automatic := false
var _ticket := -1
var _common := {}
var _cells := {}
var _bounds := []
var _window := {}
var _shipped_window := {}

func declaration() -> Dictionary:
	return {"id":Schema.VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],
		"reference_domains":[DOMAIN,Routes.DOMAIN,Geo.DOMAIN,Crossings.LAYOUT],
		"reference_projection":{Geo.DOMAIN:"selected_values",Crossings.LAYOUT:"selected_values"},
		"required_resources":["packs/stock"],"capabilities":["data."+Schema.VERSION]}

func bundled_contributions() -> Array:
	return [{"root":ROOT,"file":"terrain.json","version":Schema.VERSION,"bytes":FileAccess.get_file_as_bytes(ROOT+"/terrain.json")}]

func validate_resource_path(path: String) -> String:
	return "" if path.get_slice_count("/") == 2 and path.begins_with("packs/") and Schema.IDs.valid_id(path.get_slice("/",1)) else "Use packs/<origin package ID>."

func validate_source_record(_id: String, v: Dictionary, _fields: Dictionary, path: String, source: Dictionary, identity: Dictionary) -> Dictionary:
	if (identity.local == ACTIVE) != (v.kind == "profile"): return {"ok":false,"reason":"Only packs/stock#active selects the terrain profile."}
	if identity.local == ACTIVE and source.provider == "@shipped/"+Schema.VERSION:
		if not v.has("window"): return {"ok":false,"reason":"Shipped terrain window missing."}
		_shipped_window = v.window.duplicate()
	if identity.package == source.provider and not str(source.provider).begins_with("@shipped/") and path != "packs/"+("loose" if source.provider == "@loose" else str(source.provider)):
		return {"ok":false,"reason":"Terrain additions require their origin namespace."}
	return {"ok":true}

func validate_replace(previous: Dictionary, entries: Array) -> Dictionary:
	var required: Dictionary = previous.records.duplicate()
	for entry: Variant in entries:
		if not entry is Dictionary or not entry.get("value") is Dictionary: continue
		if required.has(entry.get("id")) and required[entry.id].value.kind == entry.value.get("kind"): required.erase(entry.id)
	return {"ok":required.is_empty(),"reason":"Keep each terrain identity and type."}

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":fields.get("kind",previous.kind) == previous.kind,"value":previous.merged(fields,true),"reason":"Terrain type changes require a new ID."}

func validate_record(_id: String, value: Dictionary) -> String:
	return Schema.validate(value)

static func _rows(resources: Dictionary) -> Dictionary:
	var rows := {}
	for key: String in resources:
		if not key.begins_with(DOMAIN+":"): continue
		for row: Dictionary in resources[key].records.values(): rows[row.identity.local] = row
	return rows

func reference_targets(domain: String, resources: Dictionary) -> Array:
	var targets := {}
	if domain == Geo.DOMAIN:
		targets[Geo.ref("extent")] = true
		for row: Dictionary in _rows(resources).values():
			for climate: String in row.value.get("climates",[]): targets[climate] = true
			if row.value.get("site","") != "": targets[row.value.site] = true
	for row: Dictionary in Crossings._records(resources):
		var v: Dictionary = row.value
		if domain == Geo.DOMAIN:
			if v.has("site"): targets[v.site] = true
		else:
			targets[v.get("host",v.get("exterior"))] = true
			if v.get("kind") == "settlement": targets[v.layout] = true
	return targets.keys()

static func _ref(issues: Array, rows: Dictionary, row: Dictionary, field: String, target: String, kind: String) -> void:
	if rows.get(target,{}).get("value",{}).get("kind") != kind:
		issues.append(Crossings._issue(row,field,"Missing typed terrain "+kind+".",target))

## Compare influences in one local frame. Blend margins affect height only.
static func _conflict(a: Dictionary, b: Dictionary) -> String:
	if a.priority != b.priority: return ""
	for key: String in a.channels:
		if key == "exclude" or not b.channels.has(key): continue
		var pad: float = a.blend_m+b.blend_m if key == "height_m" else 0.0
		var intersect := true
		for i in 2:
			var delta: float = (b.pixel[i]-a.pixel[i])*WIDTH
			if a.rect_m[i+2]+pad <= b.rect_m[i]+delta or b.rect_m[i+2]+delta+pad <= a.rect_m[i]: intersect = false
		if intersect: return key
	return ""

static func _overlap_issue(row: Dictionary, other: Dictionary, channel: String) -> Dictionary:
	# A patch can move an earlier record onto a later one. Prefer the
	# winning geometry/channel patch to either original declaration.
	var fields := ["pixel","rect_m","channels","priority"]
	if channel == "height_m": fields.append("blend_m")
	var reason := "Overlapping "+channel+" channel requires distinct priority."
	for candidate: Dictionary in [row,other]:
		for i in range(candidate.contributors.size()-1,0,-1):
			for key: String in fields:
				if candidate.fields[key] == candidate.contributors[i]:
					return Crossings._issue(candidate,key,reason,other.identity.local if is_same(candidate,row) else row.identity.local)
	return Crossings._issue(row,"priority",reason,other.identity.local)

func validate_references(resources: Dictionary) -> Array:
	var rows := _rows(resources)
	var issues := []
	if not rows.has(ACTIVE): return [{"source":DOMAIN,"reason":"Required terrain profile missing."}]
	var context := Crossings._value(resources,Geo.DOMAIN,Geo.ref("extent"))
	if context.get("kind") != "context": return [{"source":DOMAIN,"reason":"Terrain requires geographic extent."}]
	var edits := {}
	for row: Dictionary in rows.values():
		var v: Dictionary = row.value
		match v.kind:
			"profile":
				for key: String in Schema.SURFACES: _ref(issues,rows,row,key,v[key],"surface")
			"surface": _ref(issues,rows,row,"appearance",v.appearance,"appearance")
			"plant":
				for id: String in v.surfaces: _ref(issues,rows,row,"surfaces",id,"surface")
				for id: String in v.climates:
					if Crossings._value(resources,Geo.DOMAIN,id).get("kind") != "climate":
						issues.append(Crossings._issue(row,"climates","Unknown plant climate.",id))
			"edit":
				if not Geo.contains(context.data.bounds,int(v.pixel[0]),int(v.pixel[1])):
					issues.append(Crossings._issue(row,"pixel","Terrain edit outside coverage.",row.identity.local))
				if v.site != "":
					var site := Crossings._value(resources,Geo.DOMAIN,v.site)
					if site.get("kind") != "location" or not Schema.N.equal_input(site.data.position,v.pixel):
						issues.append(Crossings._issue(row,"site","Expected a location in the edit pixel.",v.site))
				for key: String in ["surface","appearance"]:
					if v.channels.has(key): _ref(issues,rows,row,"channels",v.channels[key],key)
				var p := Vector2i(v.pixel[0],v.pixel[1])
				# Two maximum margins can span one intervening pixel.
				for x in range(p.x-2,p.x+3):
					for y in range(p.y-2,p.y+3):
						for other: Dictionary in edits.get(Vector2i(x,y),[]):
							var channel := _conflict(v,other.value)
							if not channel.is_empty(): issues.append(_overlap_issue(row,other,channel))
				if not edits.has(p): edits[p] = []
				edits[p].append(row)
	for row: Dictionary in Crossings._records(resources):
		var a: Dictionary = row.value
		if a.get("kind") != "settlement": continue
		var s: Dictionary = Crossings._value(resources,Crossings.LAYOUT,a.layout).get("data",{}).get("location_assembly",{}).get("streets",{})
		var point: Array = Crossings._value(resources,Geo.DOMAIN,a.site).get("data",{}).get("position",[])
		if s.is_empty() or point.is_empty(): continue # The referring adapter reports missing definitions.
		var rect := Crossings.Areas.Streets.rect(a,s)
		for edit: Dictionary in edits.get(Vector2i(point[0],point[1]),[]):
			var v: Dictionary = edit.value
			if not v.channels.has("water") and not v.channels.has("height_m"): continue
			var pad: float = v.blend_m+Schema.STEP
			if Crossings.Areas._overlap(rect,[v.rect_m[0]-pad,v.rect_m[1]-pad,v.rect_m[2]+pad,v.rect_m[3]+pad]):
				issues.append(Crossings._issue(edit,"channels","Terrain edit conflicts with dry street support.",a.site))
	return issues

func begin_candidate(_mods: RefCounted, ticket: int, registry: RefCounted) -> void:
	_ticket = ticket
	_registry = weakref(registry)
	_automatic = false
	_window = {}
	_shipped_window = {}
	_common = {}
	_cells = {}
	_bounds = []

func _index(effect: Dictionary, margin: float) -> void:
	# Include the one-vertex halo used for transitions and slope.
	var b: Array = effect.rect_m
	for x in range(-1,2):
		for y in range(-1,2):
			var pad := margin+Schema.STEP
			if b[2]+pad < x*WIDTH or b[0]-pad > (x+1)*WIDTH or b[3]+pad < y*WIDTH or b[1]-pad > (y+1)*WIDTH: continue
			var key := Vector2i(effect.pixel[0]+x,effect.pixel[1]+y)
			if not _cells.has(key): _cells[key] = []
			_cells[key].append(effect)

func _hosts(resources: Dictionary) -> void:
	var hosts := {}
	var areas := []
	for row: Dictionary in Crossings._records(resources):
		var v: Dictionary = row.value
		if v.has("kind") and v.kind != "frame":
			areas.append(row)
			continue
		var host: String = v.get("host",v.get("exterior"))
		if hosts.has(host): continue
		var env: Dictionary = Crossings._value(resources,Crossings.LAYOUT,host).data.location_assembly.actor_environment
		var site: Dictionary = Crossings._value(resources,Geo.DOMAIN,v.site).data
		var x: float = v.tile_origin[0]*Routes.TILE_METRES
		var y: float = (128-v.tile_origin[1])*Routes.TILE_METRES
		var b: Dictionary = env.bounds
		var rect := [x+b.minimum[0],y+b.minimum[2],x+b.maximum[0],y+b.maximum[2]]
		var fit := {"id":host,"kind":"host","pixel":site.position,"rect_m":rect,"origin":[x,y],"site":v.site,"water":env.water}
		hosts[host] = fit
		_index(fit,maxf(_common.profile.blend_m+Schema.STEP,_common.profile.clearance_m))
	for row: Dictionary in areas:
		var a: Dictionary = row.value
		if a.kind == "settlement":
			var grid: Dictionary = Crossings._value(resources,Crossings.LAYOUT,a.layout).data.location_assembly.streets
			var site: Dictionary = Crossings._value(resources,Geo.DOMAIN,a.site).data
			var rect := Crossings.Areas.Streets.rect(a,grid)
			_index({"id":row.identity.local,"kind":"host","pixel":site.position,"rect_m":rect,
				"site":a.site,"layout":a.layout,"water":"dry","streets":grid.blocks.map(func(p: Dictionary): return p.id),
				"width":int(grid.width),"host":a.host},maxf(_common.profile.blend_m+Schema.STEP,_common.profile.clearance_m))
			continue
		var host: Dictionary = hosts[a.host]
		var b := Crossings.Areas.box(a)
		var x: float = host.origin[0]
		var y: float = host.origin[1]
		_index({"id":row.identity.local,"kind":a.kind,"pixel":host.pixel,
			"rect_m":[x+b.position.x,y+b.position.z,x+b.end.x,y+b.end.z]},_common.profile.clearance_m)

func finish_candidate(resources: Dictionary, valid: bool) -> void:
	var defaults := _shipped_window
	_shipped_window = {}
	_common = {}
	_window = {}
	_cells = {}
	_bounds = []
	if not valid: return
	var rows := _rows(resources)
	var keys := rows.keys()
	_bounds = Crossings._value(resources,Geo.DOMAIN,Geo.ref("extent")).data.bounds
	keys.sort()
	# Older complete v1 replacements can omit window. In that
	# case inherit just the shipped policy, never the replaced landscape.
	var profile: Dictionary = rows[ACTIVE].value.duplicate(true)
	if profile.has("street_water"):
		for key: String in ["full","shallow"]:
			profile.street_water[key] = profile.street_water[key].map(func(v): return int(v))
	_window = profile.get("window",defaults)
	profile.erase("window")
	_common = {"profile":profile,"pools":{"":[]},"surfaces":{},"appearances":{},
		"classic_heights":true,"classic_ground":true,"classic_plants":true,"additional":{},"extra_climates":{}}
	for id: String in keys:
		var v: Dictionary = rows[id].value
		# Leave explicit v1 rule winners in charge, including replacements
		# that remove an original climate from a plant's eligibility.
		if v.kind=="plant" and id not in ["packs/stock#woodland","packs/stock#scrub"]:
			_common.additional[id] = true
			for climate: String in ([""] if v.climates.is_empty() else v.climates):
				_common.extra_climates[climate] = true
		elif v.kind!="edit" and id.begins_with("packs/stock#"):
			for field: String in rows[id].fields:
				if field in ["window","provenance"] or rows[id].fields[field].provider=="@shipped/"+Schema.VERSION: continue
				if v.kind=="profile" and field in ["coarse_m","local_m","seed","detail_m","sea_m","beach_m"]:
					_common.classic_heights = false
				if v.kind=="plant": _common.classic_plants = false
				elif v.kind!="profile" or field in Schema.SURFACES: _common.classic_ground = false
		match v.kind:
			"surface": _common.surfaces[id] = v.appearance
			"appearance": _common.appearances[id] = v
			"plant":
				var plant := v.merged({"id":id})
				for climate: String in ([""] if v.climates.is_empty() else v.climates):
					if not _common.pools.has(climate): _common.pools[climate] = []
					_common.pools[climate].append(plant)
			"edit": _index(v.merged({"id":id}),v.blend_m)
	_automatic = Crossings._records(resources).any(func(r: Dictionary): return r.value.get("classic_locations",false))
	_hosts(resources)
	for values: Array in _cells.values():
		values.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
			var first: int = a.get("priority",-32769)
			var second: int = b.get("priority",-32769)
			return first < second or (first == second and a.id < b.id))

## Select only this pixel's actual occurrences. Resolve authoring once, before
## handing detached sparse offsets to WORLD. Never mutate the published index.
func _street_water(effects: Array, pixel: Array, policy: Dictionary) -> Dictionary:
	var selected := effects.duplicate()
	for index in effects.size():
		var host: Dictionary = effects[index]
		if not host.has("streets") or host.get("layout",host.site)!=host.site: continue
		if int(host.pixel[0])!=pixel[0] or int(host.pixel[1])!=pixel[1]: continue
		var source: Dictionary = _registry.get_ref().point_query(Crossings.LAYOUT,{"op":"classic-grid","site":host.site,"ground_tiles":true})
		if not source.ok:
			if source.get("kind")=="not_classic": continue
			return source
		if not source.get("tiles") is Array or source.tiles.size()!=host.streets.size() or source.width!=host.width or source.blocks.size()!=host.streets.size() or source.version!=host.get("version",source.version):
			return {"ok":false,"reason":"Changed water grid for "+host.site}
		var full := []
		var shallow := []
		for n in source.blocks.size():
			if source.blocks[n].id!=host.streets[n]: return {"ok":false,"reason":"Changed water placement for "+host.site}
			var tiles: PackedByteArray = source.tiles[n]
			if tiles.size()!=(0 if source.blocks[n].payload.is_empty() else 256):
				return {"ok":false,"reason":"Invalid street water header for "+host.site}
			for slot in tiles.size():
				var record := tiles[slot]&63
				if record in policy.full: full.append(n*256+slot)
				elif record in policy.shallow: shallow.append(n*256+slot)
		if not full.is_empty() or not shallow.is_empty():
			selected[index] = host.merged({"wet":{"full":full,"shallow":shallow,"source":source.version}})
	return {"ok":true,"effects":selected}

func point_query(ticket: int, request: Dictionary) -> Dictionary:
	if ticket == _ticket and not _window.is_empty() and request == {"op":"window"}:
		return {"ok":true,"bounds":_bounds,"policy":_window}
	var pixel: Variant = request.get("pixel")
	if ticket != _ticket or _common.is_empty() or not pixel is Array or pixel.size() != 2 or not pixel[0] is int or not pixel[1] is int or not Geo.contains(_bounds,pixel[0],pixel[1]):
		return {"ok":false,"reason":"Current terrain profile and integral covered pixel required."}
	# Registry detaches the projection. Select first, so unrelated mod
	# catalogs and unrelated seasonal rules never reach the cell.
	var climate: Variant = request.get("climate")
	if not Geo.valid_ref(climate): return {"ok":false,"reason":"Resolved geographic climate required."}
	var effects: Array = _cells.get(Vector2i(pixel[0],pixel[1]),[])
	if _automatic:
		var pad := maxf(_common.profile.blend_m+Schema.STEP,_common.profile.clearance_m)+Schema.STEP
		var read: Dictionary = _registry.get_ref().point_query(Routes.DOMAIN,{"op":"beds","pixel":Vector2i(pixel[0],pixel[1]),"pad":pad})
		if not read.ok: return read
		if not read.effects.is_empty(): effects = read.effects + effects
	if not effects.is_empty() and _common.profile.has("street_water"):
		var streets := _street_water(effects,pixel,_common.profile.street_water)
		if not streets.ok: return streets
		effects = streets.effects
	var surfaces := {}
	var art := {}
	for key: String in Schema.SURFACES:
		var id: String = _common.profile[key]
		surfaces[id] = _common.surfaces[id]
	for effect: Dictionary in effects:
		var c: Dictionary = effect.get("channels",{})
		if c.has("surface"): surfaces[c.surface] = _common.surfaces[c.surface]
		if c.has("appearance"): art[c.appearance] = _common.appearances[c.appearance]
	for id: String in surfaces.values(): art[id] = _common.appearances[id]
	var plants := []
	var seasonal := false
	var classic_plants: bool = _common.classic_plants and climate.begins_with("packs/classic#climate-")
	for pool: Array in [_common.pools[""],_common.pools.get(climate,[])]:
		for plant: Dictionary in pool:
			if not plant.surfaces.is_empty() and not plant.surfaces.any(func(id: String) -> bool: return surfaces.has(id)): continue
			plants.append(plant)
			if _common.additional.has(plant.id): classic_plants = false
			if not plant.seasons.is_empty(): seasonal = true
	plants.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.id < b.id)
	var selected := {"profile":_common.profile,"plants":plants,"surfaces":surfaces,"appearances":art,"seasonal":seasonal}
	# Where a v1 pool can own the next north edge, reserve its 32
	# coarse sites. The other 96 fine sites still belong to this cell.
	var south: Variant = request.get("south_climate",climate)
	if not Geo.valid_ref(south): return {"ok":false,"reason":"Resolved neighboring climate required."}
	var reserve: bool = not south.begins_with("packs/classic#climate-") or _common.extra_climates.has("") or _common.extra_climates.has(south)
	return selected.merged({"ok":true,"effects":effects,"version":Hash.digest_plain(selected),"reserve_south":reserve,
		"classic_plants":classic_plants,"classic_ground":_common.classic_ground,"classic_heights":_common.classic_heights})

extends RefCounted
## One resumable world-coordinate data build. No engine-local pose,
## generation lease, gameplay stream, engine noise state or scene handles.
const Inputs = preload("res://scripts/data/terrain_inputs.gd")
const Schema = Inputs.Schema
const Geo = Inputs.Geo
const Hash = Inputs.Hash
const VERSION := "world-terrain-2"
const Heights = preload("res://scripts/world/terrain_heights.gd")
const SIDE := Schema.SIDE
const STEP := Schema.STEP
const STRIDE := SIDE+3 # Shared endpoints plus one neighbor on each side.
const COUNT := STRIDE*STRIDE
const NEIGHBORS := [-STRIDE,1,STRIDE,-1] # N,E,S,W
var _pixel: Vector2i
var _source := {}
var _heights := PackedFloat64Array()
var _surface := PackedStringArray()
var _visual := PackedStringArray()
var _water := []
var _excluded := PackedByteArray()
var _art := {}
var _nature := {}
var _painted := PackedByteArray()
var detail: RefCounted
var _revision := ""
var _season := ""
var _hosts := {}
# Only wet street tiles have a 3x3 depth stencil. Integer fine coordinates
# are pixel-local, increasing east and south. Shared edges use the lesser
# depth so the bank reaches the original flat pad at every dry neighbor.
var _street_depths := {}
var _street_surface := ""
var _street_appearance := ""
var _climate := ""
var _sea_m := 0.0
var _work := {} # Detached inputs only until completion or slot release.

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

static func index(x: int, y: int) -> int:
	return (y+1)*STRIDE+x+1

## Stateless coordinate variation. Keep the mixer inside signed int64.
static func noise(x: int, y: int, salt: int) -> float:
	var n := (x*73856093 ^ y*19349663 ^ salt*83492791) & 0x7fffffff
	n = ((n ^ (n >> 16))*73244475) & 0x7fffffff
	n = ((n ^ (n >> 16))*73244475) & 0x7fffffff
	return float(n ^ (n >> 16))/2147483648.0

func generate(registry: RefCounted, pixel: Array, season: String, ticket: int) -> Dictionary:
	var started := begin_build(registry,pixel,season,ticket)
	if not started.ok: return started
	while not advance(SIDE): pass
	return {"ok":true} if registry.content_ticket() == ticket else fail("Terrain inputs superseded.")

func begin_build(registry: RefCounted, pixel: Array, season: String, ticket: int) -> Dictionary:
	if not _source.is_empty() or ticket < 0 or ticket != registry.content_ticket() or season not in Schema.SEASONS:
		return fail("Current terrain request and season required.")
	var grid: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"terrain","pixel":pixel})
	if not grid.ok: return grid
	if grid.get("frame") != Geo.Formats.FRAME or grid.get("unit") != "classic-height-u8" or grid.get("taps",[]).size() != 9:
		return fail("Required geography neighborhood missing.")
	_pixel = Vector2i(pixel[0],pixel[1])
	_climate = grid.taps[4].climate
	var data: Dictionary = registry.point_query(Inputs.DOMAIN,{"pixel":pixel,"climate":_climate,"south_climate":grid.taps[7].climate})
	if not data.ok: return data
	var elevation := {}
	var inputs := [grid.frame,grid.unit,grid.taps]
	if data.classic_heights:
		var ring: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"elevation","pixel":pixel})
		if not ring.ok: return ring
		if ring.coarse.size()!=25: return fail("Incomplete elevation stencil.")
		inputs.append(ring.coarse.hex_encode())
		grid.reads = ring.reads
		var inner := PackedByteArray()
		inner.resize(81)
		for k in 9:
			for j in 9:
				inner[((k/3)*3+j/3)*9+(k%3)*3+j%3] = grid.taps[k].inner[j]
		elevation = {"coarse":ring.coarse,"inner":inner}
	_art = data.appearances
	_heights.resize(COUNT)
	_surface.resize(COUNT)
	_visual.resize(COUNT)
	_water.resize(COUNT)
	_water.fill({})
	_excluded.resize(COUNT)
	var ids := []
	for effect: Dictionary in data.effects: ids.append(effect.id)
	_source = {"version":VERSION,"pixel":pixel.duplicate(),"bounds":grid.bounds,"spacing_m":STEP,
		"intervals":SIDE,"seed":data.profile.seed,"profile":data.version,"climate":_climate,
		"geography":Hash.digest_plain(inputs),"source_reads":grid.reads,
		"tile":grid.taps[4].tile,"effects":ids,"edits":Hash.digest_plain(data.effects),"seasonal":data.seasonal}
	_season = season if data.seasonal else ""
	_work = {"data":data,"elevation":elevation,"taps":grid.taps,"stage":"height","revision":Hash.digest_plain([_source,_season])}
	if registry.content_ticket() != ticket: return fail("Terrain inputs superseded.")
	return {"ok":true,"revision":_work.revision}

## Each call advances exactly one stage. No partial revision is readable.
func advance(rows: int) -> bool:
	match _work.stage:
		"height":
			if _work.data.classic_heights:
				_heights = Heights.sample(_pixel,_work.elevation,_work.data.profile)
			else:
				_interpolate(_work.taps,_work.data.profile)
			_work.erase("elevation")
			_work.stage = "surface" if _work.data.effects.is_empty() else "effects"
			_work.next = 0
			_work.weights = {}
		"effects":
			# DATA orders the host and area footprints before priority edits.
			# Even a full-pixel authored influence occupies only one dispatch.
			var effect: Dictionary = _work.data.effects[_work.next]
			if effect.kind == "edit": _edit(effect)
			else: _footprint(effect,_work.data.profile,_work.taps,_work.weights)
			_work.next += 1
			if _work.next == _work.data.effects.size(): _work.stage = "surface"
			if not _work.weights.is_empty() and (_work.stage == "surface" or _work.data.effects[_work.next].kind == "edit"):
				_blend(_work.weights)
				_work.weights.clear()
		"surface":
			_classify(_work.data)
			_street_beds(_work.data)
			var data: Dictionary = _work.data
			if data.classic_ground or data.classic_plants:
				detail = preload("res://scripts/world/terrain_tiles.gd").new(data,_work.taps[4].coarse,_climate)
			var pool := [] if data.classic_plants else _eligible(data,_season)
			_work = {"stage":"nature","pool":pool,"row":0,"revision":_work.revision}
		"nature":
			var end := mini(SIDE,_work.row+rows)
			if detail != null: detail.rows(self,_work.row,end)
			_populate(_work.pool,_work.row,end)
			_work.row = end
			if end == SIDE or (detail == null and _work.pool.is_empty()):
				_painted.clear()
				_revision = _work.revision
				_work = {}
				return true
	return false

## Pixel-center coarse samples and three equally spaced subpixel centers.
## Express fractions as integer lattice offsets before converting to doubles.
## Thus (cell,32) and (cell+1,0) share the very same taps and fractions.
static func _bilinear(values: PackedFloat64Array, width: int, u: float, v: float) -> float:
	var x := floori(u)
	var y := floori(v)
	var i := y*width+x
	return lerpf(lerpf(values[i],values[i+1],u-x),lerpf(values[i+width],values[i+width+1],u-x),v-y)

func _interpolate(taps: Array, profile: Dictionary) -> void:
	var coarse := PackedFloat64Array()
	var inner_heights := PackedFloat64Array()
	inner_heights.resize(81)
	for k in 9:
		coarse.append(taps[k].coarse)
		for j in 9:
			inner_heights[(floori(k/3.0)*3+floori(j/3.0))*9+(k%3)*3+j%3] = taps[k].inner[j]
	var seed: int = profile.seed
	var sea: float = profile.sea_m
	var base: float = profile.coarse_m
	var local: float = profile.local_m
	var amplitude: float = profile.detail_m
	for y in range(-1,SIDE+2):
		var v := float(y)/SIDE
		for x in range(-1,SIDE+2):
			var u := float(x)/SIDE
			var broad := _bilinear(coarse,3,0.5+u,0.5+v)
			var fine := _bilinear(inner_heights,9,2.5+3*u,2.5+3*v)
			var shore := broad*(base+local)-sea
			var height := broad*base+fine*local
			var variation := noise(_pixel.x*SIDE+x,_pixel.y*SIDE+y,seed)*2.0-1.0
			height += variation*amplitude*smoothstep(0.0,12.8,absf(shore))
			# Preserve coarse shoreline connectivity even beside steep cliffs.
			_heights[index(x,y)] = minf(height,sea) if shore <= 0 else maxf(height,sea+0.001)

static func _distance(x: float, y: float, b: Array) -> float:
	return maxf(maxf(b[0]-x,x-b[2]),maxf(b[1]-y,y-b[3]))

func _footprint(e: Dictionary, p: Dictionary, taps: Array, sums: Dictionary) -> void:
	# A dry host protects the complete support stencil and blends into its
	# surroundings. Multiple protected margins compose by weighted mean.
	var dx := _pixel.x-int(e.pixel[0])
	var dy := _pixel.y-int(e.pixel[1])
	var b: Array = e.rect_m
	var pad := maxf(p.clearance_m,STEP+p.blend_m)
	var tap: Dictionary = taps[(1-dy)*3+1-dx]
	var floor_m: float = tap.coarse*p.coarse_m+tap.inner[4]*p.local_m
	if e.kind == "host" and dx == 0 and dy == 0: _hosts[e.id] = e
	for y in range(maxi(-1,ceili((b[1]-pad)/STEP)-dy*SIDE),mini(SIDE+2,floori((b[3]+pad)/STEP)-dy*SIDE+1)):
		for x in range(maxi(-1,ceili((b[0]-pad)/STEP)-dx*SIDE),mini(SIDE+2,floori((b[2]+pad)/STEP)-dx*SIDE+1)):
			var d := _distance((dx*SIDE+x)*STEP,(dy*SIDE+y)*STEP,b)
			var i := index(x,y)
			if d <= p.clearance_m or (e.kind == "host" and d <= STEP): _excluded[i] = 1
			if e.kind != "host" or d > STEP+p.blend_m: continue
			var alpha := 1.0 if d <= STEP else 1.0-smoothstep(STEP,STEP+p.blend_m,d)
			if alpha <= 0.0: continue
			var weights: Array = sums.get(i,[0.0,0.0,0.0])
			weights[0] += floor_m*alpha
			weights[1] += alpha
			weights[2] = maxf(weights[2],alpha)
			sums[i] = weights

func _blend(sums: Dictionary) -> void:
	for i: int in sums:
		var w: Array = sums[i]
		_heights[i] = lerpf(_heights[i],w[0]/w[1],w[2])

func _edit(e: Dictionary) -> void:
	var dx := (_pixel.x-int(e.pixel[0]))*SIDE
	var dy := (_pixel.y-int(e.pixel[1]))*SIDE
	var b: Array = e.rect_m
	var pad: float = e.blend_m
	var c: Dictionary = e.channels
	for y in range(maxi(-1,floori((b[1]-pad)/STEP)-dy),mini(SIDE+2,ceili((b[3]+pad)/STEP)-dy+1)):
		for x in range(maxi(-1,floori((b[0]-pad)/STEP)-dx),mini(SIDE+2,ceili((b[2]+pad)/STEP)-dx+1)):
			var east := (dx+x)*STEP
			var south := (dy+y)*STEP
			var i := index(x,y)
			var inside: bool = east >= b[0] and east < b[2] and south >= b[1] and south < b[3]
			if c.has("height_m"):
				if inside: _heights[i] = c.height_m
				elif pad > 0: _heights[i] = lerpf(_heights[i],c.height_m,1.0-smoothstep(0.0,pad,_distance(east,south,b)))
			if not inside: continue
			if c.has("surface") or c.has("appearance") or c.has("water"):
				if _painted.is_empty(): _painted.resize(COUNT)
				_painted[i] = 1
			if c.has("surface"): _surface[i] = c.surface
			if c.has("appearance"): _visual[i] = c.appearance
			if c.has("water"): _water[i] = c.water
			if c.has("exclude"): _excluded[i] = 1

func _classify(data: Dictionary) -> void:
	var p: Dictionary = data.profile
	_sea_m = p.sea_m
	var ocean := {"reference":"ocean","mode":"surface-only","level_m":p.sea_m}
	for i in COUNT:
		var h := _heights[i]
		if _water[i].is_empty() and h <= p.sea_m: _water[i] = ocean
		if not _water[i].is_empty() and h > _water[i].level_m: _water[i] = {}
		if _surface[i].is_empty():
			if not _water[i].is_empty(): _surface[i] = p.water
			elif h <= p.sea_m+p.beach_m: _surface[i] = p.beach
			elif h >= p.rock_m: _surface[i] = p.rock
			else: _surface[i] = p.land
		if _visual[i].is_empty(): _visual[i] = data.surfaces[_surface[i]]

func _shore(i: int) -> bool:
	for n: int in NEIGHBORS:
		if _water[i].is_empty() != _water[i+n].is_empty(): return true
	return false

func _slope(i: int) -> float:
	var rise := 0.0
	for n: int in NEIGHBORS:
		rise = maxf(rise,absf(_heights[i+n]-_heights[i]))
	return rad_to_deg(atan(rise/STEP))

## Each cell owns its west and north edges, excluding the opposite ends.
## An exact shared corner belongs to the cell starting at that corner.
func _eligible(data: Dictionary, season: String) -> Array:
	var pool := []
	for plant: Dictionary in data.plants:
		if not plant.climates.is_empty() and _climate not in plant.climates: continue
		if not plant.seasons.is_empty() and season not in plant.seasons: continue
		pool.append(plant.merged({"salt":int(plant.id.hash()) ^ int(_source.seed)}))
	return pool

func _populate(pool: Array, first: int, end: int) -> void:
	if pool.is_empty(): return
	for y in range(first,end):
		for x in SIDE:
			var i := index(x,y)
			if _excluded[i]: continue
			var wx := _pixel.x*SIDE+x
			var wy := _pixel.y*SIDE+y
			var wet: bool = not _water[i].is_empty()
			var elevation: float = _water[i].level_m if wet else _heights[i]
			var slope := -1.0
			var weight := 0
			var choice := {}
			for rule: Dictionary in pool:
				if wet != (rule.habitat == "aquatic"): continue
				if elevation < rule.height_m[0] or elevation > rule.height_m[1]: continue
				if not rule.surfaces.is_empty() and _surface[i] not in rule.surfaces: continue
				if noise(wx,wy,rule.salt) >= rule.density: continue
				if rule.habitat == "shore" and not _shore(i): continue
				if slope < 0.0: slope = _slope(i)
				if slope > rule.max_slope_deg: continue
				# Weighted reservoir in stable ID order. No temporary candidate list.
				weight += int(rule.weight)
				if noise(wx,wy,rule.salt ^ 0x5313)*weight < rule.weight: choice = rule
			if choice.is_empty(): continue
			var variant := floori(noise(wx,wy,choice.salt ^ 0x1623)*choice.variants)
			_nature[i] = {"id":"%s@%d,%d" % [choice.id,wx,wy],"plant":choice.id,"variant":variant,
				"offset_m":[x*STEP,y*STEP],"elevation_m":elevation,"anchor":_water[i].reference if wet else "terrain",
				"surface":_surface[i],"behavior":"decorative"}

func refresh_season(registry: RefCounted, ticket: int, season: String) -> bool:
	if ticket < 0 or registry.content_ticket() != ticket or season not in Schema.SEASONS or _revision.is_empty(): return false
	if not _source.seasonal or season == _season: return true
	var data: Dictionary = registry.point_query(Inputs.DOMAIN,{"pixel":_source.pixel,"climate":_climate})
	if not data.ok or data.version != _source.profile or Hash.digest_plain(data.effects) != _source.edits: return false
	_nature = {}
	_season = season
	_populate(_eligible(data,season),0,SIDE)
	_revision = Hash.digest_plain([_source,_season])
	return true

func summary() -> Dictionary:
	if _revision.is_empty(): return fail("Terrain construction incomplete.")
	return _source.merged({"ok":true,"revision":_revision,"season":_season,
		"placements":_nature.size()+(detail.count if detail!=null else 0),"vertices":(SIDE+1)*(SIDE+1),"installed":false}).duplicate(true)

## Evaluate the visual edge assignments from the resolved halo. Both
## endpoints use the dry material's shoreline rule, even on direct edges.
func vertex(x: int, y: int) -> Dictionary:
	if x < 0 or x > SIDE or y < 0 or y > SIDE or _revision.is_empty(): return fail("Outside generated lattice.")
	var i := index(x,y)
	var transitions := []
	for n: int in NEIGHBORS:
		var j := i+n
		if _visual[i] == _visual[j] and _water[i].is_empty() == _water[j].is_empty():
			transitions.append({})
			continue
		var dry: int = j if not _water[i].is_empty() else i
		var boundary: bool = _water[i].is_empty() != _water[j].is_empty()
		transitions.append({"to":_visual[j],"shore":boundary,
			"rule":_art[_visual[dry]].transition if boundary else _art[_visual[j]].transition})
	var art: Dictionary = _art[_visual[i]]
	return {"ok":true,"revision":_revision,"height_m":_heights[i],"slope_deg":_slope(i),
		"surface":_surface[i],"appearance":_visual[i],"tile":art.tile,"turns":art.turns,"material":art.material,
		"transitions":transitions,"water":_water[i].duplicate(),"excluded":bool(_excluded[i]),
		"placement":_placement(x,y,i)}

func _placement(x: int, y: int, i: int) -> Dictionary:
	var record: int = detail.record_at(x,y) if detail!=null else 0
	if record==0: return _nature.get(i,{}).duplicate(true)
	var address := _pixel*SIDE+Vector2i(x,y)
	return {"id":"classic-nature@%d,%d"%[address.x*4,address.y*4],"record":record,
		"offset_m":[x*STEP,y*STEP],"elevation_m":_heights[i],"anchor":"terrain",
		"surface":_surface[i],"behavior":"decorative"}

func _street_beds(data: Dictionary) -> void:
	var depths := {}
	for host: Dictionary in _hosts.values():
		if not host.has("wet"): continue
		var policy: Dictionary = data.profile.street_water
		var origin := Vector2i(roundi(host.rect_m[0]/Schema.Routes.TILE_METRES),roundi(host.rect_m[3]/Schema.Routes.TILE_METRES))
		for kind: String in ["full","shallow"]:
			for index: int in host.wet[kind]:
				var block := index/256
				var tile := origin+Vector2i(16*(block%host.width)+index%16,-16*(1+block/host.width)+index%256/16)
				depths[tile] = policy[kind+"_m"]
	if depths.is_empty(): return
	_street_surface = data.profile.water
	_street_appearance = data.surfaces[_street_surface]
	for tile: Vector2i in depths:
		var nodes := PackedFloat32Array()
		for j in range(-1,2):
			for i in range(-1,2):
				var edge := minf(depths.get(tile+Vector2i(i,0),0.0),depths.get(tile+Vector2i(0,j),0.0))
				nodes.append(minf(minf(edge,depths[tile]),depths.get(tile+Vector2i(i,j),0.0)))
		_street_depths[tile] = nodes

## Same half-tile triangles as TerrainSurface. Height and level share the
## fitted datum. Peripheral dry corners never grant protection.
func _street_sample(nodes: PackedFloat32Array, x: float, z: float, level: float) -> Dictionary:
	var i := mini(1,floori(x))
	var j := mini(1,floori(z))
	var n := i+3*j
	var first := x-i>=z-j
	var dx := nodes[n+1]-nodes[n] if first else nodes[n+4]-nodes[n+3]
	var dz := nodes[n+4]-nodes[n+1] if first else nodes[n+3]-nodes[n]
	var depth := nodes[n]+dx*(x-i)+dz*(z-j)
	var art: Dictionary = _art[_street_appearance]
	return {"ok":true,"height_m":level-depth,"normal":Vector3(dx,Schema.Routes.TILE_METRES*0.5,dz).normalized(),
		"surface":_street_surface,"appearance":_street_appearance,"tile":art.tile,"turns":art.turns,
		"material":art.material,"street_bed":true,"water":{"reference":"street","level_m":level,"mode":"surface-only"} if depth>0.0 else {}}

## The two clockwise ground triangles share the NW-SE diagonal. The
## classification is the nearest lattice assignment, ties east and south.
## A declared plane is limited to its own half-step footprint. The ocean
## follows the intersection with the actual triangular bed.
func ground(offset: Array) -> Dictionary:
	var u: float = offset[0]/STEP
	var v: float = offset[1]/STEP
	if _revision.is_empty() or u < 0 or v < 0 or u > SIDE or v > SIDE: return fail("Outside terrain.")
	var x := mini(SIDE-1,floori(u))
	var z := mini(SIDE-1,floori(v))
	var i := index(x,z)
	var a := _heights[i]
	var b := _heights[i+1]
	var c := _heights[i+STRIDE]
	var d := _heights[i+STRIDE+1]
	var first := u-x >= v-z
	var dx := b-a if first else d-c
	var dz := d-b if first else c-a
	var bed := a+(u-x)*dx+(v-z)*dz
	if not _street_depths.is_empty():
		var tile := Vector2i(floori(u*4),floori(v*4))
		if _street_depths.has(tile):
			return _street_sample(_street_depths[tile],(u*4-tile.x)*2,(v*4-tile.y)*2,bed)
	var k := index(roundi(u),roundi(v))
	var wet: Dictionary = _water[k]
	if not wet.is_empty() and wet.level_m < bed: wet = {}
	elif wet.is_empty() and bed <= _sea_m: wet = {"mode":"surface-only","reference":"ocean","level_m":_sea_m}
	var art: Dictionary = _art[_visual[k]]
	return {"ok":true,"height_m":bed,"normal":Vector3(-dx,STEP,-dz).normalized(),
		"surface":_surface[k],"appearance":_visual[k],"tile":art.tile,"turns":art.turns,
		"material":art.material,"water":wet.duplicate()}

## LOC owns its floor and doorway poses. Sample that floor's support stencil
## at the projected destination. No use of the actor's vertical coordinate.
func _point(offset: Array) -> Dictionary:
	var u: float = offset[0]/STEP
	var v: float = offset[1]/STEP
	var result := vertex(roundi(u),roundi(v))
	result.erase("revision")
	result.height_m = _bilinear(_heights,STRIDE,u+1,v+1)
	result.offset_m = offset.duplicate()
	return result

func fit(host: String, site: String, point: Dictionary, entrances: Dictionary, registry: RefCounted = null) -> Dictionary:
	if _revision.is_empty(): return fail("Terrain construction incomplete.")
	var area: Dictionary = _hosts.get(host,{})
	if area.is_empty() or area.site != site or area.water != "dry" or point.pixel != _source.pixel:
		return fail("Required dry host %s (%s) at %s absent from terrain %s (%s)." % [host,site,point.pixel,_source.pixel,_hosts.keys()])
	var b: Array = area.rect_m
	var x0 := floori(b[0]/STEP)
	var y0 := floori(b[1]/STEP)
	var floor_m := _heights[index(x0,y0)]
	var checked := 0
	for y in range(y0,ceili(b[3]/STEP)+1):
		for x in range(x0,ceili(b[2]/STEP)+1):
			var i := index(x,y)
			if not _water[i].is_empty() or absf(_heights[i]-floor_m) > 0.001:
				return _unsafe_fit(registry,host,Vector2i(x0,y0),Vector2i(x,y))
			if _nature.has(i) or (detail!=null and detail.record_at(x,y)>0): return fail("Vegetation obstructs the protected approach.")
			checked += 1
	var doors := {}
	for id: String in entrances:
		var door: Dictionary = entrances[id]
		if door.pixel != _source.pixel: return fail("Entrance outside prepared cell.")
		doors[id] = _point(door.offset)
		if not doors[id].water.is_empty() or not doors[id].excluded: return fail("Invalid entrance clearance.")
	var landing := _point(point.offset)
	if not landing.water.is_empty() or not landing.excluded: return fail("Invalid landing clearance.")
	return {"ok":true,"host":host,"floor_m":floor_m,"stencil":checked,
		"landing":landing,"entrances":doors,"footprint_m":b.duplicate()}

## Only on refusal, name the locked inputs touching the two disagreeing
## samples. A later patch to provenance or appearance cannot take blame.
func _unsafe_fit(registry: RefCounted, host: String, first: Vector2i, other: Vector2i) -> Dictionary:
	var result := fail("Terrain edit would flood or break the supported dry floor.")
	if registry == null: return result
	var edits := []
	for id: String in _source.effects:
		if not Geo.valid_ref(id): continue
		var row: Dictionary = registry.query(Inputs.DOMAIN,id.get_slice("#",0),id.get_slice("#",1))
		if not row.ok or row.record.value.kind != "edit": continue
		var value: Dictionary = row.record.value
		if not value.channels.has("height_m") and not value.channels.has("water"): continue
		var offset := (_pixel-Vector2i(value.pixel[0],value.pixel[1]))*SIDE
		var rect: Array = value.rect_m
		var pad: float = value.blend_m if value.channels.has("height_m") else 0.0
		for sample: Vector2i in [first,other]:
			var local := sample+offset
			var x := local.x*STEP
			var y := local.y*STEP
			if _distance(x,y,rect) >= pad and (x < rect[0] or y < rect[1] or x >= rect[2] or y >= rect[3]): continue
			var fields := {}
			for field: String in ["pixel","rect_m","channels","priority","blend_m"]:
				var source: Dictionary = row.record.fields[field]
				fields[field] = "%s/%s" % [source.provider,source.get("file","")]
			edits.append({"id":id,"fields":fields})
			break
	result.reason += " %s at %s / %s. %s" % [host,first,other,edits]
	result.edits = edits
	return result

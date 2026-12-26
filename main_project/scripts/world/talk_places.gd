extends RefCounted
## A single settlement's public, bound signs. No discovery or assignment
## writes during list construction. Cache belongs to the locked session.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const Names = preload("res://scripts/loc/building_names.gd")
const Assembly = preload("res://scripts/loc/location_assembly.gd")
var host := ""
var site := ""
var region := ""
var town_name := ""
var region_name := ""
var pixel := Vector2.ZERO
var signs := {}
var staff := []
var builds := 0
var build_us := 0

static func geography(registry: RefCounted, id: String) -> Dictionary:
	var read: Dictionary = registry.query(Geo.DOMAIN,id.get_slice("#",0),id.get_slice("#",1))
	return read.record.value.data if read.ok else {}

func prepare(c: RefCounted, speaker: Dictionary) -> bool:
	if site==speaker.town and host==speaker.host and region==speaker.region: return true
	var started := Time.get_ticks_usec()
	var defs: RefCounted = c.actors.definitions
	var town := geography(defs,speaker.town)
	var province := geography(defs,speaker.region)
	if town.get("region")!=speaker.region or not province.has("name"): return false
	site = speaker.town
	host = speaker.host
	region = speaker.region
	town_name = town.name
	region_name = province.name
	pixel = Vector2(town.position[0],town.position[1])
	signs = {}
	staff = []
	builds += 1
	var grid: Dictionary = defs.point_query("layout.inputs",{"op":"classic-grid","site":site})
	if not grid.ok:
		build_us = Time.get_ticks_usec()-started
		return true
	for i in grid.blocks.size():
		var placement: String = grid.blocks[i].id
		var read: Dictionary = defs.point_query("world.arrivals",{"op":"area","site":site,"host":host,"placement":placement,"signs_only":true})
		if not read.ok or not read.has("rooms") or read.area.hidden: continue
		var area: Dictionary = read.area
		var origin := Vector3(area.center[0]+(i%int(grid.width))*Streets.SIDE,0,area.center[2]-(i/int(grid.width))*Streets.SIDE)
		for room in read.rooms:
			var key := [site,area.layout,placement,room.building]
			var policy := preload("res://scripts/data/exterior_areas.gd").building_policy(area,placement,room.building)
			if not policy.has("access") or not policy.inspect: continue
			var id := JSON.stringify(key)
			var facts := {"assignments":{}}
			var assigned: Dictionary = c.world.discovery._facts().assignments.get(id,{})
			if not assigned.is_empty(): facts.assignments[id] = assigned
			var binding := {"policy":policy,"host":host,"identity":{},"layout":{}}
			if not Names.assign(defs,facts,binding,key).ok: continue
			var name: String = facts.assignments[id].value.name
			if name.is_empty(): continue
			if not room.staff.is_empty():
				staff.append({"room":key+[room.id],"records":room.staff,"rule":policy.access,"label":name,
					"block":grid.blocks[i],"ordinal":i,"width":int(grid.width)})
			var point := origin+Assembly.building_pose({"transform":room.parent},true).origin
			signs[id] = {"id":"building/"+id,"kind":"building","category":"place","index":0,
				"key":key,"label":name,"point":point,"host":host}
	build_us = Time.get_ticks_usec()-started
	return true

func regional(c: RefCounted, mode: String, random: RefCounted) -> Dictionary:
	var defs: RefCounted = c.actors.definitions
	var read: Dictionary = defs.point_query("layout.inputs",{"op":"regional-banks","region":region})
	if not read.ok or read.records.is_empty(): return {}
	var chosen: Dictionary = read.records[0]
	if mode=="nearest":
		var distance := INF
		for row in read.records:
			var d := pixel.distance_squared_to(Vector2(row.pixel[0],row.pixel[1]))
			if d<distance:
				chosen = row
				distance = d
	else:
		var roll: Dictionary = random.bounded(read.records.size())
		if not roll.ok: return {}
		chosen = read.records[roll.value]
	var target := geography(defs,chosen.site)
	if target.get("region")!=region or not preload("res://scripts/data/actor_input_formats.gd").equal_input(target.position,chosen.pixel): return {}
	return {"settlement":chosen.site,"name":target.name}

func bearing(c: RefCounted, building: Array, point: Vector3) -> int:
	var start: Vector3 = c.placement.frame_position()-c.world.spatial.translation
	if not building.is_empty():
		var source: Dictionary = signs.get(JSON.stringify(building),{})
		if not source.has("point"): return -1
		start = source.point
	var delta := point-start
	if Vector2(delta.x,delta.z).length_squared()<0.01: return -1
	return posmod(roundi(atan2(delta.x,-delta.z)*4.0/PI),8)

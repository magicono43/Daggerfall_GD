extends RefCounted
## Derive ephemeral LOC declarations from the locked winners, not from live
## nodes. The same transformation runs for preparation and native validation.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Context = preload("res://scripts/data/dungeon_context_schema.gd")
const Markers = preload("res://scripts/data/dungeon_marker_schema.gd")
const Population = preload("res://scripts/data/dungeon_population.gd")
const Treasure = preload("res://scripts/data/dungeon_treasure.gd")
const SOURCE := {"source":"MAPDITEM / BLOCKS / ARCH3D, DFU 1.1.1 RDBLayout","license":"External classic data, DFU MIT"}
const SIDE := Frame.CLASSIC_METRES*Frame.GRID_SIDE

static func build(owner: RefCounted, registry: RefCounted, input: Dictionary, found: Dictionary) -> Dictionary:
	var data: Dictionary = input.data
	var site: String = data.location
	var read: Dictionary = registry.query(Geo.DOMAIN,found.climate.get_slice("#",0),found.climate.get_slice("#",1))
	if not read.ok: return read
	var palette := _palette(read.record.value.data.category,int(found.seed))
	if palette.is_empty(): return owner.F.fail("Unsupported dungeon climate.",site)
	var context := {"schema":Context.VERSION,"baseline":palette,"fixed":false,"eligible":false,
		"climates":{},"override":{},"water":[],"areas":[],"classic_environment":{}}
	var treasure := []
	var population := {"schema":"dungeon-population-v1","dungeon_type":found.type,"claims":"ordinary-unclaimed-only-v1",
		"provenance":SOURCE,"sources":[]}
	var blocks := {}
	var cells := {}
	var leaves := {}
	var relationships := []
	var suppressed := {}
	var sealed := {}
	var linked := {}
	for p: Dictionary in data.dungeon.placements:
		var key := Vector2i(int(p.grid[0]),int(p.grid[1]))
		if cells.has(key): return owner.F.fail("Overlapping signed dungeon grid.",site,p.id)
		cells[key] = p.id
	for p: Dictionary in data.dungeon.placements:
		if not blocks.has(p.block):
			var block: Dictionary = owner.decode_block(registry,p.block)
			if not block.ok: return block
			if block.definition.format != "RDB": return owner.F.fail("Expected dungeon block.",site,p.id)
			blocks[p.block] = block
		var selected: Dictionary = blocks[p.block]
		var observed: Dictionary = selected.definition.get("environment_observation",{})
		if not observed.is_empty() and not observed.ok and not data.has("context"): return observed
		var payload: String = observed.get("source_input",{}).get("payload_sha256","")
		if observed.get("ok",false): _environment(context,p,observed,payload,selected.identity.record)
		for record: Dictionary in selected.definition.records:
			var target: String = record.get("action",{}).get("target","")
			if not target.is_empty(): linked[p.id+"/"+target] = true
			if not data.has("assembly") and not payload.is_empty() and record.get("door_metadata",{}).get("candidate",false):
				var key_: String = p.id+"/"+record.id
				var origin := (Frame.placement(p)*Frame.pose(record.transform)).origin
				var retained := _register_door(leaves,key_,origin)
				if retained == key_ and _unused_border(p,record,cells):
					sealed[key_] = true
				if retained != key_:
					suppressed[key_] = retained
					relationships.append({"kind":"duplicate","a":retained,"b":key_,"retained":retained})
			var role: String = record.get("marker_purpose","")
			if role not in ["random-treasure","fixed-enemy","random-enemy"]: continue
			var s := {"placement":p.id,"record":record.id,"role":role,"enabled":true,"required":false,
				"guard":_guard(p.block,record.transform,payload),"provenance":SOURCE}
			if role == "random-treasure":
				s.merge({"profile":found.rules.treasure,"level_mode":"player","level":1,"body":"male-human",
					"appearances":"dropped-loot","placement_policy":{"bottom_offset":0.5,"lift":0.2,"depth":4.0}})
				treasure.append(s)
			else:
				_enemy(s,record,found.rules,observed)
				population.sources.append(s)
	if context.classic_environment.size() != cells.size(): context.erase("classic_environment")
	# Declared data (including installed and loose patches) has precedence.
	data.merge({"assembly":{"schema":"dungeon-assembly-declarations-v1","connections":[],"door_relationships":relationships,"required_bindings":[]},
		"context":context,"arrivals":_arrivals(site,found.routes),"population":population,"treasure":treasure})
	for error: String in [owner.AssemblySchema.reason(data.assembly),Context.reason(data.context),Markers.reason(data.arrivals),
			Population.reason(data.population),Treasure.reason(data.treasure)]:
		if not error.is_empty(): return owner.F.fail(error,site)
	for relation: Dictionary in data.assembly.door_relationships:
		if relation.kind == "duplicate":
			suppressed[relation.a if relation.b == relation.retained else relation.b] = relation.retained
	var actions := preload("res://scripts/data/classic_dungeon_actions.gd").new().declarations(owner,data.dungeon.placements,
		blocks,site,found.rules.get("actions",{}),found.rules.get("rotation_contacts",{}))
	if not actions.ok: return actions
	for op: Dictionary in actions.program.values():
		if op.patch.has("spell"):
			var spell: Dictionary = registry.point_query("magic.definitions",{"op":"classic","legacy":int(op.patch.spell)})
			if not spell.ok: return preload("res://scripts/data/dungeon_program.gd").invalid(op.key,"Unresolved dungeon spell override.")
	for key: String in linked: sealed.erase(key)
	data.classic_dungeon = {"sealed":sealed,"seed":found.seed,"profile":found.rules.doors,"suppressed":suppressed,"secrets":actions.secrets,"program":actions.program}
	return input

## Border pieces contain independent corridors for several orientations.
## A leaf at an unused outer edge has no other room. Keep the original
## visible, solid model there. Never remove a link or alter an authored grid.
static func _unused_border(p: Dictionary, record: Dictionary, cells: Dictionary) -> bool:
	if not p.block_name.begins_with("B") or record.has("unused_action") or record.get("action",{}).get("kind",0) != 0: return false
	var at := Frame.pose(record.transform).origin
	var cell := Vector2i(int(p.grid[0]),int(p.grid[1]))
	# Allow the original 6-unit thickness at the seam.
	const EDGE := Frame.CLASSIC_METRES*6.0+Frame.POSITION_TOLERANCE
	if absf(at.x) <= EDGE: return not cells.has(cell+Vector2i.LEFT)
	if absf(at.x-SIDE) <= EDGE: return not cells.has(cell+Vector2i.RIGHT)
	if absf(at.z) <= EDGE: return not cells.has(cell+Vector2i.UP)
	if absf(at.z+SIDE) <= EDGE: return not cells.has(cell+Vector2i.DOWN)
	return false

## DFU RemoveOverlappingDoors. Use original block and record order, with
## a local bin index so the number of comparisons follows nearby doors.
## LOC still rejects attempts to suppress a required link or action.
static func _register_door(bins: Dictionary, key: String, origin: Vector3) -> String:
	const DISTANCE := 1.4
	var cell := Vector2i(floori(origin.x/DISTANCE),floori(origin.z/DISTANCE))
	var best := {}
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			for door: Dictionary in bins.get(Vector2i(x,z),[]):
				if origin.distance_squared_to(door.position) < DISTANCE*DISTANCE and (best.is_empty() or door.key < best.key):
					best = door
	if not best.is_empty(): return best.key
	if not bins.has(cell): bins[cell] = []
	bins[cell].append({"key":key,"position":origin})
	return key

static func _guard(block: String, transform: Dictionary, hash_: String) -> Dictionary:
	var result := {"block":block,"transform":transform}
	if not hash_.is_empty(): result.payload_sha256 = hash_
	return result

static func _arrivals(site: String, routes: Array) -> Dictionary:
	var gate: Dictionary = routes[0].entrance
	var marker: Dictionary = gate.start
	var t: Dictionary = marker.guard.transform
	var forward := Frame.pose(t).basis.inverse()*Frame.vector(gate.exit.forward)
	if t.frame != Frame.FRAME: forward = Frame.AXES.inverse()*forward
	var start := {"id":"ordinary-start","placement":marker.placement,"record":marker.record,"purpose":"dungeon-start",
		"frame":t.frame,"forward":[forward.x,forward.y,forward.z],"guard":_guard(marker.block,t,marker.guard.payload_sha256),
		"provenance":SOURCE}
	var result := {"schema":Markers.VERSION,"landings":[start],"routes":[]}
	for route: Dictionary in routes:
		result.routes.append({"id":route.arrival,"kind":"doorway","doorway":route.doorway,"default":start.id,
			"backups":[],"selection":"authored-order","return":{"id":route.doorway,"location":site,"layout":site,
			"placement":route.entrance.placement,"record":route.entrance.record,"provenance":SOURCE}})
	return result

static func _enemy(s: Dictionary, r: Dictionary, rules: Dictionary, observed: Dictionary) -> void:
	s.guard.parameters = {"flags":r.flags,"magnitude":r.magnitude,"sound_index":r.sound_index,
		"action":r.get("action",r.get("unused_action",{}))}
	s.support = {"lift":0.5,"depth":4}
	s.alternatives = [[0.5,0,0],[-0.5,0,0],[0,0,0.5],[0,0,-0.5]]
	var id := str(int(r.magnitude)&255)
	if s.role == "fixed-enemy":
		if rules.fixed.has(id): s.selection = {"kind":"fixed","id":rules.fixed[id],"pending":[]}
		else: s.selection = {"kind":"excluded","id":"mobile-"+id,"pending":["unsupported-fixed-archetype"]}
	elif observed.get("water_present",false) and Frame.pose(r.transform).origin.y < -float(observed.native_height)*Frame.CLASSIC_METRES:
		s.selection = {"kind":"profile","id":rules.underwater,"pending":[]} if not rules.underwater.is_empty() else {"kind":"excluded","id":"underwater","pending":["missing-water-profile"]}
	else:
		s.selection = {"kind":"profile","id":rules.profile,"pending":[]}

static func _environment(c: Dictionary, p: Dictionary, obs: Dictionary, payload: String, record: String) -> void:
	var x := int(p.grid[0])*SIDE
	var z := -int(p.grid[1])*SIDE
	var t := {"frame":Frame.FRAME,"position_unit":"metre","rotation_unit":"radian","position":[x,0,z],
		"rotation":[0,0,0],"scale":[1,1,1]}
	c.classic_environment[p.id] = {"block":p.block,"sha256":payload,"transform":t,"native_height":obs.native_height,"castle":obs.castle}
	var source := {"placement":p.id,"block":record,"sha256":payload}
	if obs.water_present:
		var surface := -float(obs.native_height)*Frame.CLASSIC_METRES
		c.water.append({"id":"water-"+p.id,"pool":p.id,"priority":0,"bounds":[[x,-128,z-SIDE],[x+SIDE,surface,z]],
			"surface":surface,"source":source.merged({"marker":obs.markers[0].record})})
	for role: String in obs.get("special_roles",[]):
		c.areas.append({"id":role+"-"+p.id,"bounds":[[x,-128,z-SIDE],[x+SIDE,128,z]],"uses":[role],
			"source":source.merged({"classic_role":role})})

## DFU DungeonTextureTables.RandomTextureTableClassic. Local classic LCG,
## independent of the session stream and of order of discovery.
static func _palette(category: String, seed_: int) -> Dictionary:
	var i := ["Ocean","Desert","Desert2","Mountain","Rainforest","Swamp","Subtropical","MountainWoods","Woodlands","HauntedWoodlands"].find(category)
	if i < 0: return {}
	if i == 0: i = 5
	var archives := [0,0,1,4,4,0,3,3,3,0]
	var base: int = [19,119,319,419,119][archives[[0,0,0,1,2,3,4,5,5,5][i]]]
	var result := {"168":68+100*archives[i-1]}
	for slot in ["119","120","122","123","124"]:
		seed_ = (seed_*1103515245+12345)&0xffffffff
		var offset := ((seed_>>16)&32767)%5
		result[slot] = base+(4 if offset == 2 else offset)
	return result

extends RefCounted
## DATA read model, one per locked publication. No scene or per-character state.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Placement = preload("res://scripts/data/layout_placements.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Registry = preload("res://scripts/data/definition_registry.gd")
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const Doors = preload("res://scripts/data/classic_buildings.gd")
const VERSION := "maps-rmb-sites-v1"
var _plans := {}
var _units := {}
var _doors := Doors.new()
var _maps_stamp := 0

static func failure(reason: String, context: String) -> Dictionary:
	return {"ok":false,"kind":"classic_location","reason":context+": "+reason}

static func remember(cache: Dictionary, id: String, result: Dictionary, capacity: int) -> Dictionary:
	# Only immutable reconstructible projections. Eviction never changes
	# a published identity or the lifetime of a registered occurrence.
	if result.ok:
		if cache.size() >= capacity: cache.erase(cache.keys()[0])
		cache[id] = result
	return result

func maps_current(owner: RefCounted) -> bool:
	var source: String = owner._source_paths.get("MAPS.BSA","")
	if _maps_stamp == 0: _maps_stamp = owner._published_maps_stamp
	var stamp := FileAccess.get_modified_time(source)
	if stamp == 0 or (stamp != _maps_stamp and FileAccess.get_sha256(source) != owner._profile.files["MAPS.BSA"]): return false
	_maps_stamp = stamp
	return true

# On demand only. One regional MAPS read per source region, no RMB
# geometry. Keep duplicate banks in a town as distinct opportunities.
var _bank_region := ""
var _banks := []

func regional_banks(owner: RefCounted, registry: RefCounted, region: Variant) -> Dictionary:
	if not Geo.valid_ref(region) or not maps_current(owner): return {"ok":false}
	if region==_bank_region: return {"ok":true,"records":_banks}
	var places: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"quest-sites","regions":[region],"settlement":true})
	if not places.ok: return places
	var records := []
	var files := {}
	for place in places.ids:
		var id: String = place.id.get_slice("#",1)
		if not owner._locations.has(id) or place.id!=owner.BASE_PATH+"#"+id: continue
		var read: Dictionary = owner.lookup(registry,place.id)
		if not read.ok or read.record.value.data.get("mode")!="classic-source" or read.record.value.data.get("mapping")!=id: continue
		var mapping: Dictionary = owner._locations[id]
		var ordinal := int(mapping.region)*4
		if not files.has(ordinal):
			var file: Dictionary = owner.classic.read_record("MAPS.BSA",{"ordinal":ordinal})
			if not file.ok: return file
			files[ordinal] = file
		var raw: Dictionary = files[ordinal]
		var ext := Placement.bank_records(raw.bytes,int(mapping.pitem_offset),raw.source)
		if not ext.ok: return ext
		for i in ext.matches:
			records.append({"site":place.id,"pixel":place.pixel,"record":i})
	_bank_region = region
	_banks = records
	return {"ok":true,"records":records}

func query(owner: RefCounted, registry: RefCounted, request: Dictionary, prepared := {}) -> Dictionary:
	var site: Variant = request.get("site")
	if not Geo.valid_ref(site) or not owner._locations.has(site.get_slice("#",1)) or site.get_slice("#",0) != owner.BASE_PATH:
		return {"ok":false,"kind":"not_classic"}
	if not maps_current(owner): return failure("MAPS source changed. Restart with the published edition.",site)
	if not _plans.has(site):
		var loaded := _read(owner,registry,site)
		if not loaded.ok: return loaded
		remember(_plans,site,loaded,32)
	var plan: Dictionary = _plans[site]
	if request.op == "classic-grid" and request.get("ground_tiles",false)==true:
		# Header only, once per distinct verified source in this cell build.
		# An authored replacement has no classic payload. Its art is not a
		# declaration of gameplay water.
		var headers := {}
		var tiles := []
		for block: Dictionary in plan.header.blocks:
			if block.payload.is_empty():
				tiles.append(PackedByteArray())
				continue
			if not headers.has(block.block):
				var header: Dictionary = owner.map_block(registry,block.block,[])
				if not header.ok: return header
				headers[block.block] = header.tiles
			tiles.append(headers[block.block])
		return plan.header.merged({"tiles":tiles})
	if request.op == "dungeon-gates":
		# Deliberate traversal or restore only. Walking by a gate never
		# decodes the other RMBs or assembles a dungeon.
		var gates := []
		if plan.header.dungeon == 255: return {"ok":true,"gates":[]}
		for id: String in plan.by_id:
			var selected := query(owner,registry,{"op":"classic-unit","site":site,"placement":id})
			if not selected.ok: return selected
			# A unit may outlive its plan when the player visits other sites.
			if selected.has("dungeon"): plan.dungeon = selected.dungeon
			for gate: Dictionary in selected.portals:
				if gate.has("start"): gates.append(gate)
		return {"ok":true,"header":plan.header,"gates":gates,"dungeon":plan.get("dungeon",{})}
	if not request.has("placement"): return plan.header
	var placement: Variant = request.placement
	if not placement is String or not plan.by_id.has(placement): return failure("Unknown placed RMB.",site)
	var key: String = site+"/"+placement
	if not _units.has(key):
		var unit: Dictionary
		if prepared.is_empty():
			unit = _doors.build(owner,registry,plan,plan.by_id[placement])
		else:
			if plan.by_id[placement] != prepared.placement or plan.header.version != prepared.version:
				return failure("Changed street placement.",key)
			unit = Doors.assign_metadata(owner,registry,plan,prepared.placement,prepared.block.definition,prepared.unit)
		if not unit.ok: return unit
		if not unit.portals.is_empty():
			if not plan.has("dungeon"):
				plan.dungeon = preload("res://scripts/data/classic_dungeon_portals.gd").resolve(owner,registry,site,_doors)
			var dungeon: Dictionary = plan.dungeon
			if not dungeon.ok: return dungeon
			unit.dungeon = dungeon
			for gate: Dictionary in unit.portals:
				gate.id = "%s/%s/plane-%d" % [placement,gate.record,gate.plane]
				gate.site = site
				gate.doorway = "rdb-"+gate.id.replace("/","-")
				if dungeon.connected:
					gate.start = dungeon.starts[0]
					gate.exit = dungeon.exits[0]
				else:
					unit.issues.append({"entrance":gate.id,"reason":"Unresolved dungeon start or exit."})
		remember(_units,key,unit,24)
	var resolved: Dictionary = _units[key]
	if request.get("op")=="classic-unit" and request.get("signs_only",false)==true:
		# Keep the normal doorway qualification but leave model, person,
		# portal and full entrance graphs behind the DATA boundary.
		var linked := {}
		for link in resolved.doorways.links:
			if link.has("interior") and not link.get("return_only",false): linked[link.interior] = true
		var rooms := []
		var metadata := {}
		var occupants := {}
		for person in resolved.people:
			if not occupants.has(person.interior): occupants[person.interior] = []
			occupants[person.interior].append(person)
		for room in resolved.doorways.interiors:
			if room.placement!=placement or not linked.has(room.id): continue
			var staff: Dictionary = resolved.staff.get(room.building,{})
			var people := {}
			for guard in occupants.get(room.id,[]):
				if not staff.has(guard.record): continue
				var person: Dictionary = staff[guard.record]
				if person.faction_id==guard.faction and preload("res://scripts/data/actor_input_formats.gd").equal_input(person.resource,guard.texture): people[guard.record] = person
			rooms.append({"id":room.id,"building":room.building,"parent":room.parent,"staff":people})
			if resolved.metadata.has(room.building): metadata[room.building] = resolved.metadata[room.building]
		return {"ok":true,"rooms":rooms,"metadata":metadata}
	if request.get("op") == "street-input":
		var input: Dictionary = plan.input.duplicate(true)
		var a: Dictionary = input.data.location_assembly
		# The small authored Gothway volume describes its listed rooms. An
		# additional generated RMB uses the ordinary classic local envelope.
		# Keep authored rooms and custom environment declarations intact.
		var room: String = request.get("interior","")
		if room!="" and a.has("doorways") and not a.doorways.interiors.any(func(row):return row.id==room):
			var env: Dictionary = a.actor_environment
			if env.provenance.get("source")=="Dry interior metres. Block grounds fit separately." and preload("res://scripts/data/actor_input_formats.gd").equal_input(env.bounds,{"minimum":[-6,-2,-6],"maximum":[6,6,6]}):
				env.bounds = {"minimum":[-128,-128,-128],"maximum":[128,128,128]}
				env.provenance = {"source":VERSION}
		a.doorways = resolved.doorways
		input.automatic = true
		input.portals = resolved.portals
		input.building_metadata = resolved.metadata
		a.streets.people = resolved.people
		a.streets.models = resolved.models
		return input
	return resolved

func _read(owner: RefCounted, registry: RefCounted, site: String) -> Dictionary:
	var id := site.get_slice("#",1)
	var location: Dictionary = registry.query(Geo.DOMAIN,owner.BASE_PATH,id)
	var read: Dictionary = owner.lookup(registry,site)
	if not location.ok or not read.ok or read.record.value.data.get("mode") != "classic-source": return {"ok":false,"kind":"not_classic"}
	var layout: Dictionary = read.record.value.data
	if layout.get("location") != site or layout.get("mapping") != id: return failure("Inconsistent classic layout winner.",site)
	var mapping: Dictionary = owner._locations[id]
	var raw: Dictionary = owner.classic.read_record("MAPS.BSA",{"ordinal":int(mapping.region)*4})
	if not raw.ok: return raw
	var ext := Placement.exterior(raw.bytes,int(mapping.pitem_offset),raw.source)
	if not ext.ok: return ext
	var geo: Dictionary = location.record.value.data
	var blocks := []
	var by_id := {}
	var inputs := [VERSION,preload("res://scripts/data/placed_name_compatibility.gd").geography(location.record),Registry.persistence_record(read.record)]
	for p: Dictionary in ext.placements:
		var address := "exterior/"+str(int(p.source_ordinal))
		if not mapping.placements.has(address): return failure("Unmapped "+address,site)
		p.id = mapping.placements[address]
		var name: String = owner.rmb_name(owner._index.names,p.block_name)
		if not owner._index.names.has(name): return failure("No RMB for "+p.block_name,site+"/"+p.id)
		p.block = owner._index.names[name]
		var block: Dictionary = owner.lookup(registry,p.block)
		if not block.ok or block.record.value.data.get("format") != "RMB": return failure("Missing effective RMB "+p.block,site+"/"+p.id)
		var v: Dictionary = block.record.value
		var payload: String = v.input.payload_sha256 if v.data.mode == "classic-source" else ""
		var b := {"id":p.id,"block":p.block,"payload":payload}
		blocks.append(b)
		by_id[p.id] = b
		inputs.append([p.id,p.block,name,payload if not payload.is_empty() else Hash.digest_plain(Registry.persistence_record(block.record))])
	var origin := [64-8*int(ext.width),64-8*int(ext.height)]
	if blocks.size()==1 and ext.placements[0].block_name.begins_with("CUST"): origin = [72,55]
	var climate: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"terrain","pixel":[int(geo.position[0]),int(geo.position[1])]})
	if not climate.ok: return climate
	var palette := _palette(registry,climate.taps[4].climate)
	if not palette.ok: return palette
	inputs.append([palette.base,palette.nature])
	var derived := {"width":ext.width,"height":ext.height,"blocks":blocks,"models":[],"people":[],
		"unlinked":"unavailable","climate":palette.slots,"provenance":{"source":VERSION}}
	var assembly: Dictionary = layout.get("location_assembly",{}).duplicate(true)
	var derived_art := assembly.is_empty()
	if assembly.has("streets"):
		var issue := Streets.check_grid(assembly.streets,ext.placements)
		if not issue.is_empty(): return failure(issue,site)
	else: assembly.streets = derived
	assembly.merge({"schema":"location-assembly-declarations-v1","ground_archive":palette.ground,"nature_archive":palette.nature,
		"required_bindings":[],"hit_rules":[],"actor_environment":{"schema":"authored-actor-environment-v1","water":"dry",
		"bounds":{"minimum":[-128,-128,-128],"maximum":[128,128,128]},"provenance":{"source":VERSION}}})
	var input := {"ok":true,"derived_art":derived_art,"identity":read.record.identity,"winner":read.record.winner,"contributors":read.record.contributors,
		"content_context":{"ticket":owner._ticket,"profile":owner.PROFILE_HASH},
		"data":{"location":site,"placements":ext.placements,"exterior":ext,"location_assembly":assembly}}
	var header := {"ok":true,"site":site,"name":geo.name,"pixel":[int(geo.position[0]),int(geo.position[1])],
		"region":geo.region,"tile_origin":origin,"width":ext.width,"height":ext.height,"blocks":blocks,
		"version":Hash.digest_plain(inputs),"climate":climate.taps[4].climate,"dungeon":geo.get("dungeon",0)}
	return {"ok":true,"header":header,"input":input,"by_id":by_id,"headers":{}}

static func _palette(registry: RefCounted, climate: String) -> Dictionary:
	var read: Dictionary = registry.query(Geo.DOMAIN,climate.get_slice("#",0),climate.get_slice("#",1))
	if not read.ok: return read
	var sets := {"Ocean":[400,504],"Desert":[0,503],"Desert2":[0,503],"Mountain":[100,510],
		"Rainforest":[400,500],"Swamp":[400,502],"Subtropical":[0,501],"MountainWoods":[300,506],
		"Woodlands":[300,504],"HauntedWoodlands":[300,508]}
	var category: String = read.record.value.data.category
	if not sets.has(category): return failure("No classic building palette for "+category,climate)
	var base: int = sets[category][0]
	var slots := {}
	for prefix in [0,100,200,300,400]:
		for group in [2,7,8,9,11,12,14,16,17,19,20,22,23,24,25,26,28,29,35,37,38,40,41,42,44,45,47,48,58,60,61,63,64,66,68,69,74]:
			if base == 400 and group == 41: continue
			if prefix != base: slots[str(prefix+group)] = base+group
	return {"ok":true,"base":base,"ground":102 if category=="MountainWoods" else base+2,"nature":sets[category][1],"slots":slots}

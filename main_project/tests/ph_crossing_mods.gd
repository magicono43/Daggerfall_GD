extends RefCounted
## Test-only installer. The supplied MOD owner must already use the fixture root.
## All contributions on disk are ordinary data files read by the production intake.
const ID := "woodland.gate"
const NEIGHBOR := "arrival.neighbor"
const DOMAIN := "world.arrivals"
const STOCK := "res://content/scenarios/"

## Share the real locked-publication assertions only after the trip and
## its frame observations have finished.
static func review_publication(test: RefCounted, stage: String) -> void:
	var review: RefCounted = load("res://tests/ph_arrival_data.gd").new()
	review.stage = stage
	var registry: RefCounted = test.host.controller.providers.definitions
	review.review_locked(registry,16 if stage == "growth" else 0)
	test.checks.append_array(review.checks)
	test.observations.arrival_data = review.observations
	test.observations.arrival_data.validators = registry.timings.validators[DOMAIN]

static func _put(path: String, data: Dictionary) -> bool:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK: return false
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(data,"  ",true,true))
	file.close()
	return true

static func envelope(domain: String, path: String, operation: String, rows: Array) -> Dictionary:
	return {"domain":domain,"path":path,"operation":operation,"entries":rows}

static func _enable(mods: RefCounted, id: String) -> bool:
	mods.rescan()
	if not mods.rows().any(func(row): return row.id == id and row.enabled): mods.edit(id,"toggle")
	return mods.rows().any(func(row): return row.id == id and row.enabled)

static func install(mods: RefCounted, mode: String) -> bool:
	if mode not in ["installed","loose","invalid"]: return false
	var root: String = mods.root.path_join("Mods/WoodlandGate")
	var manifest := {"manifest_version":1,"id":ID,"name":"Woodland gate","version":"1.0.0",
		"capabilities":["data.dungeon-crossing-v1","data.layout-inputs-v1"],"content":["arrival.json","layout.json"]}
	if not _put(root.path_join("mod.json"),manifest): return false
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STOCK+"ph_geometry_layout.json")).entries[0].value.data
	for route: Dictionary in data.arrivals.routes:
		if route.id != "ordinary-return": continue
		route.id = "woodland-return"
		route.doorway = "woodland-gate"
		route["return"].id = "woodland-gate"
	var layout := envelope("layout.inputs","packs/ph","patch",[{"id":"privateers-hold","value":{"data":data}}])
	if not _put(root.path_join("layout.json"),layout): return false
	var replacement := {"doorway":"woodland-gate","arrival":"woodland-return","outside_offset":[-0.5656854,0,0.5656854],
		"blocked":"The woodland gate is blocked."}
	if mode == "invalid": replacement.arrival = "missing-return"
	if not _put(root.path_join("arrival.json"),envelope(DOMAIN,"packs/ph","patch",[{"id":"entrance","value":replacement}])): return false
	if mode != "installed":
		var override := {"outside_offset":[-0.8485281,0,0.8485281],"retention":{"keep_abandoned_drops":true}}
		if not _put(mods.root.path_join("Overrides/landing.json"),envelope(DOMAIN,"packs/ph","patch",[{"id":"entrance","value":override}])): return false
	return _enable(mods,ID)

## Same-pixel sites with paired independent doors, for delayed provider and
## indexing tests. These are layout/route fixtures, not playable stock visits.
static func install_neighbors(mods: RefCounted, count := 1, invalid := false) -> bool:
	var root: String = mods.root.path_join("Mods/Neighbors")
	var path := "packs/"+NEIGHBOR
	var manifest := {"manifest_version":1,"id":NEIGHBOR,"name":"Neighbors","version":"1.0.0",
		"capabilities":["data.dungeon-crossing-v1","data.layout-inputs-v1","data.geography-inputs-v1"],
		"content":["sites.json","layouts.json","bindings.json"]}
	if not _put(root.path_join("mod.json"),manifest): return false
	var layouts: Array = JSON.parse_string(FileAccess.get_file_as_string(STOCK+"ph_geometry_layout.json")).entries
	var door: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STOCK+"ph_crossing.json")).entries[0].value
	var arrivals: Dictionary = layouts[0].value.data.arrivals
	var start: Dictionary = arrivals.landings.filter(func(x): return x.id == "ordinary-start").front()
	var ordinary: Dictionary = arrivals.routes.filter(func(x): return x.id == "ordinary-return").front()
	var sites := []
	var declarations := []
	var bindings := []
	for index in count:
		var suffix := str(index)
		var site := path+"#site-"+suffix
		var dungeon := path+"#dungeon-"+suffix
		var exterior := path+"#exterior-"+suffix
		sites.append({"id":"site-"+suffix,"value":{"schema":"geography-inputs-v1","kind":"location","mappings":[],"data":{
			"name":"Neighbor "+suffix,"region":"packs/classic#region-17","position":[109,158],"type":0,"dungeon":2,
			"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false}}}})
		var indoor: Dictionary = layouts[0].value.duplicate()
		indoor.data = {"mode":"authored","location":site,"placements":[],"arrivals":{"schema":arrivals.schema,"landings":[],"routes":[]}}
		var outdoor: Dictionary = layouts[1].value.duplicate(true)
		outdoor.data.location = site
		outdoor.data.placements = []
		outdoor.data.location_assembly.actor_environment.bounds.maximum[0] = 204.8
		for second: bool in [false,true]:
			var key := suffix+("-east" if second else "")
			var link := door.duplicate(true)
			link.site = site
			link.dungeon = dungeon
			link.exterior = exterior
			link.doorway = "gate-"+key
			link.arrival = "return-"+key
			link.tile_origin = [16,24]
			var marker := start.duplicate(true)
			marker.id = "start-"+key
			var route := ordinary.duplicate(true)
			route.id = link.arrival
			route.doorway = link.doorway
			route.default = marker.id
			route["return"].id = link.doorway
			route["return"].location = site
			route["return"].layout = exterior
			for end: String in ["exit","entrance"]:
				var placement: Dictionary = (layouts[0 if end == "exit" else 1].value.data.placements[0]).duplicate(true)
				placement.id = end+"-"+key
				if second: placement.transform.position[0] = 4096
				link[end].occurrence = placement.transform
				link[end].placement = placement.id
				if end == "exit":
					marker.placement = placement.id
					indoor.data.placements.append(placement)
				else:
					route["return"].placement = placement.id
					outdoor.data.placements.append(placement)
			indoor.data.arrivals.landings.append(marker)
			indoor.data.arrivals.routes.append(route)
			bindings.append({"id":"link-"+key,"value":link})
		declarations.append_array([{"id":"dungeon-"+suffix,"value":indoor},{"id":"exterior-"+suffix,"value":outdoor}])
	if invalid:
		# One duplicate pair, an unrelated door with a stale Start and a
		# stale block guard must all reject the one candidate together.
		bindings.append({"id":"ambiguous","value":bindings[0].value.duplicate(true)})
		declarations[0].value.data.arrivals.landings[1].guard.payload_sha256 = "0".repeat(64)
		var stale: Dictionary = bindings[0].value.duplicate(true)
		stale.exit.guard.payload_sha256 = "0".repeat(64)
		bindings.append({"id":"stale","value":stale})
	if not _put(root.path_join("sites.json"),envelope("geography.inputs",path,"add",sites)): return false
	if not _put(root.path_join("layouts.json"),envelope("layout.inputs",path,"add",declarations)): return false
	if not _put(root.path_join("bindings.json"),envelope(DOMAIN,path,"add",bindings)): return false
	return _enable(mods,NEIGHBOR)

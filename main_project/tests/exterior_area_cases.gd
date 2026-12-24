extends "res://tests/world_origin_cases.gd"
## Reuse the short stock approach, normal crossing, cumulative assertions
## and outdoor save. All definitions pass through installed/loose DATA.
const Areas = preload("res://scripts/data/exterior_areas.gd")
const BASE := "packs/hamlets"
const FLOOR := "packs/ph#exterior"
const WEST := BASE+"#west"
const EAST := BASE+"#east"
const ROCK := BASE+"#rock"
const HIDDEN := BASE+"#hidden"
const Reading = preload("res://tests/discovery_cases.gd")
const GROWTH := 512
const MAPPING := "selected-classic-v1/full/4294967295"
const ARCHIVE := BASE+"#archive"
const ANNEX := [BASE+"#annex",ARCHIVE+"-layout","a","hall"]
const GRANTS := {"brief":{"precision":"exact","duration_ms":120000,"revocable":true},
	"standing":{"precision":"exact","duration_ms":0,"revocable":false}}
const ABSENT := ["area-removed","area-timer"]
var discoveries := false
var population := false
const Location = preload("res://scripts/world/location_context.gd")
var changes := []
var reactions := []
var offers := []
var authored := false
var pending := []
var delay := ""
var notice := "Please wait..."

func source_pose(position := [0,0,0], rotation := [0,0,0]) -> Dictionary:
	return preload("res://scripts/data/layout_formats.gd").transform(position,rotation)

func declarations() -> Dictionary:
	return {"schema":"location-assembly-declarations-v1","ground_archive":2,"required_bindings":[],"hit_rules":[]}

func _marker(id: String, x: float, z: float) -> Dictionary:
	return {"id":id,"position":[x,0.91,z],"yaw":90.0}

func _feature(center: Array) -> Dictionary:
	return {"schema":Areas.VERSION,"host":FLOOR,"kind":"feature","center":center,"size":[2,2,2],"provenance":{"fixture":"bounded rock"}}

func install(h) -> bool:
	discoveries = h.case_mode in ["origin-areas-discovery","origin-areas-world","origin-areas-invalid"]
	population = h.case_mode in ["origin-areas-catalog","origin-areas-known"]
	authored = discoveries or population or h.case_mode in ["origin-areas-presence","origin-areas-edge","origin-areas-review"]
	if h.stage == "outside": return true
	var prior: String = h.stage
	if prior == "origin-changed": h.stage = "origin-areas"
	if prior == "origin-areas-edge": h.stage = "origin-edge"
	var active := super.install(h)
	h.stage = prior
	if not active: return false
	var mods: RefCounted = h.host.controller.mods
	if h.case_mode in ["origin-areas-terrain","origin-areas-fit"]:
		var terrain := preload("res://tests/terrain_cases.gd")
		if not terrain.garden(mods,false,prior.begins_with("area-"),prior == "area-recolor",true,prior == "origin-areas-fit"): return false
		if prior == "area-capacity":
			var small := {"radius":1,"capacity":1,"inactive":0,"rows_per_tick":1}
			if not Mods._put(mods.root.path_join("Overrides/window.json"),terrain._limits(small)): return false
	var folder: String = mods.root.path_join("Mods/hamlets")
	var manifest := {"manifest_version":1,"id":"hamlets","version":"1.0.0","name":"Twin towns",
		"capabilities":["data.dungeon-crossing-v1","data.layout-inputs-v1","data.geography-inputs-v1"],
		"content":["sites.json","layouts.json","areas.json"]}
	var pair: Dictionary = preload("res://tests/location_doorway_cases.gd").new().authored_pair(self,[])
	var locations := []
	var layouts := [{"id":"hall","value":pair.block}]
	var areas := [{"id":"rock","value":_feature([58.5,1,-63.6])}]
	for key: String in (["west","east","hidden"] if authored else ["west","east"]):
		var x := 49.0 if key == "west" else (81.0 if key == "east" else 17.0)
		var site := BASE+"#"+key
		locations.append({"id":key,"value":{"schema":"geography-inputs-v1","kind":"location","mappings":[],
			"data":{"name":"Twin Falls","region":"packs/classic#region-17","position":[109,158],"type":0,"dungeon":2,
			"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false}}}})
		var layout: Dictionary = pair.layout.duplicate(true)
		layout.data.location = site
		layout.data.placements.resize(1)
		layout.data.placements[0].block = BASE+"#hall"
		layout.data.location_assembly.doorways.links.resize(2)
		layout.data.location_assembly.doorways.interiors.resize(1)
		layouts.append({"id":key+"-layout","value":layout})
		var town := {"schema":Areas.VERSION,"kind":"town","host":FLOOR,"site":site,"layout":site+"-layout",
			"center":[x,10,-70],"size":[29,23.8,50],"markers":[_marker("square",x,-56)],"provenance":{"fixture":"two guarded building links"}}
		if authored:
			var edge: bool = h.stage == "origin-areas-edge"
			var bounds := [35,-95,63,-45] if key == "west" else [64 if edge else 65,-95,96,-45]
			if key == "hidden": bounds = [63.5,-95,64.5,-45] if edge else [64.25,-59,64.75,-52]
			town.footprint = {"bounds":bounds,"priority":-1 if key == "hidden" else 0,"hidden":key == "hidden"}
			if key == "west": town.areas = {"law":[35,-95,63,-45],"ambience":[35,-95,62,-45]}
		if discoveries:
			if key == "hidden": locations.back().value.data["map_reveal"] = true
			if key == "east": town.areas = {"discovery":[65,-60,95,-50]}
			if key == "west": town.buildings = [_hall(false)]
		areas.append({"id":key,"value":town})
	if discoveries or population:
		if not _atlas(h,mods,folder,manifest,locations[0].value): return false
	if h.stage == "origin-areas-live":
		# Short, off-path live boxes around the same landing. Only
		# live dependencies change, never the player's movement course.
		for i in 16:
			var extra := _feature([65.2+0.24*(i%4),0.1,-69.1-0.24*floori(i/4.0)])
			extra.size = [0.15,0.2,0.15]
			areas.append({"id":"near-"+str(i),"value":extra})
	if h.stage == "origin-areas-smoke" or h.case_mode in ["origin-areas-terrain","origin-areas-fit","origin-areas-world"]:
		var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json"))
		var dry: Dictionary = source.entries.filter(func(e): return e.id == "exterior")[0].value
		dry.data.location = WEST
		layouts.append({"id":"dry","value":dry})
		areas.append({"id":"dry-frame","value":{"schema":Areas.VERSION,"kind":"frame","host":BASE+"#dry",
			"tile_origin":[50,40],"site":WEST,"provenance":{"fixture":"independent dry layout"}}})
		var dry_town: Dictionary = areas[2].value.duplicate(true)
		dry_town.host = BASE+"#dry"
		dry_town.footprint = {"bounds":[65,-95,96,-45],"priority":0,"hidden":false}
		areas.append({"id":"dry-east","value":dry_town})
		if h.case_mode=="origin-areas-world":
			if not _outdoor_policy(h,mods,manifest,folder): return false
			if h.stage not in ABSENT:
				# No traversal, placed occupant or custody requires the dry host.
				var annex: Dictionary = areas[1].value.duplicate(true)
				annex.host = BASE+"#dry"
				annex.site = ANNEX[0]
				annex.layout = ANNEX[1]
				annex.buildings = [_hall(true).merged({"disclosures":GRANTS})]
				var plan: Dictionary = layouts[1].value.duplicate(true)
				plan.data.location = ANNEX[0]
				layouts.append({"id":"archive-layout","value":plan})
				areas.append({"id":"archive-town","value":annex})
	if h.stage == "origin-areas-growth":
		for i in 128:
			var extra := _feature([3+(i%16)*2,1,-5-floori(i/16.0)*2])
			areas.append({"id":"remote-"+str(i),"value":extra})
	if h.stage != "origin-areas-smoke":
		areas.reverse()
		layouts.reverse()
		locations.reverse()
	if not Mods._put(folder.path_join("sites.json"),Mods.envelope("geography.inputs",BASE,"add",locations)): return false
	if not Mods._put(folder.path_join("layouts.json"),Mods.envelope("layout.inputs",BASE,"add",layouts)): return false
	if not Mods._put(folder.path_join("areas.json"),Mods.envelope("world.arrivals",BASE,"add",areas)): return false
	if h.stage == "origin-areas-review":
		manifest.content.append_array(["overlap.json","extent.json","reference.json"])
		var bad := {"overlap":{"footprint":{"bounds":[60,-95,90,-45],"priority":-1,"hidden":false}},
			"extent":{"areas":{"law":[-1,-95,90,-45]}},"reference":{"site":BASE+"#absent"}}
		for file: String in bad:
			if not Mods._put(folder.path_join(file+".json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",[{"id":"east","value":bad[file]}])): return false
		manifest.content.append_array(["duplicate.json","unsafe.json","broken.json"])
		var bad_ids := [{"id":"repeat","value":_feature([14,1,-60])},{"id":"repeat","value":_feature([20,1,-60])}]
		if not Mods._put(folder.path_join("duplicate.json"),Mods.envelope(Mods.DOMAIN,BASE,"add",bad_ids)): return false
		if not Mods._put(folder.path_join("unsafe.json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",[{"id":"rock","value":{"size":[2,2,200]}}])): return false
		if not Mods._put(folder.path_join("broken.json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",[{"id":"west","value":{"layout":BASE+"#absent"}}])): return false
	if not Mods._put(folder.path_join("mod.json"),manifest) or not Mods._enable(mods,"hamlets"): return false
	var replacement := [_marker("square",50,-56),_marker("bridge",51,-56)]
	if prior == "origin-changed" and not authored: replacement[0].position[0] = 52
	var patch := [{"id":"west","value":{"markers":replacement}}]
	if authored:
		var next: String = mods.root.path_join("Mods/limits")
		var second := {"manifest_version":1,"id":"limits","version":"1.0.0","name":"Town limits",
			"dependencies":[{"id":"hamlets","version":"1.0.0"}],"capabilities":["data.dungeon-crossing-v1"],"content":["limits.json"]}
		var policies := {"law":[35,-95,65.5,-45],"ambience":[35,-95,62,-45]}
		var installed := [{"id":"west","value":{"areas":policies,"footprint":{"bounds":[35,-95,63.5,-45],"priority":0,"hidden":false}}}]
		if not Mods._put(next.path_join("limits.json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",installed)): return false
		if not Mods._put(next.path_join("mod.json"),second) or not Mods._enable(mods,"limits"): return false
		patch[0].value.footprint = {"bounds":[35,-95,63.75 if prior == "origin-changed" else 64,-45],"priority":0,"hidden":false}
		patch.append({"id":"east","value":{"markers":[_marker("square",81,-56),_marker("second",82,-56)]}})
		if discoveries:
			patch[0].value.areas = policies.merged({"discovery":[35,-90,63.5,-46]})
			patch[0].value.buildings = [_hall(true)]
	if not Mods._put(mods.root.path_join("Overrides/hamlets.json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",patch)): return false
	if prior == "area-flight":
		var csv := FileAccess.open(mods.root.path_join("Overrides/streaming.csv"),FileAccess.WRITE)
		if csv == null: return false
		notice = "Preparing the path..."
		csv.store_line("schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value")
		csv.store_line("text-catalog-v1,text-token-v1,recovery,en,play.streaming,replace,en,false,false,,false,"+notice)
		csv.close()
	mods.rescan()
	return true

func _outdoor_policy(h, mods: RefCounted, manifest: Dictionary, folder: String) -> bool:
	manifest.content.append("drops.json")
	manifest.capabilities.append("data.item-collections-v1")
	var expiry := preload("res://tests/outdoor_drop_cases.gd").new()
	if not Mods._put(folder.path_join("drops.json"),expiry._policy({"lifetime_ms":3600000,"protection":"stacked"})): return false
	if h.stage=="area-timer":
		var csv := FileAccess.open(mods.root.path_join("Overrides/map.csv"),FileAccess.WRITE)
		if csv==null: return false
		csv.store_line("schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value")
		csv.store_line("text-catalog-v1,text-token-v1,save-slots,en,load.inactive_map,replace,en,false,false,,false,Your unavailable marks will be kept.")
		csv.close()
	return Mods._put(mods.root.path_join("Overrides/drops.json"),expiry._policy({"lifetime_ms":1800001 if h.stage=="area-policy" else 1800000}))

func _hall(allowed: bool) -> Dictionary:
	return {"placement":"a","building":"hall","inspect":allowed,"enter":true,"name":""}

func _atlas(h, mods: RefCounted, folder: String, manifest: Dictionary, template: Dictionary) -> bool:
	var rows := []
	var moved: bool = h.stage=="area-moved" or h.stage in ABSENT
	var keys := ["archive","neighbor"]
	if h.case_mode=="origin-areas-world" and h.stage not in ABSENT: keys.append("annex")
	if moved: keys.append("new")
	if h.stage in ABSENT: keys.erase("archive")
	for i in (GROWTH if population else keys.size()):
		var key: String = ("remote-"+str(i)) if population else keys[i]
		var v := template.duplicate(true)
		if h.stage=="origin-areas-invalid" and key=="archive": v.mappings = [MAPPING]
		var known := (key == "archive") != moved
		v.data.initial_discovery.value = h.case_mode == "origin-areas-known" if population else known
		if h.case_mode=="origin-areas-world" and key in ["archive","annex"]: v.data["disclosures"] = GRANTS
		v.data.name = "Moved Archive" if moved and key == "archive" else "Archive"
		v.data.position = [111 if moved and key == "archive" else 110,158]
		if key=="annex":
			v.data.position = [109,158]
			v.data.initial_discovery.value = false
		rows.append({"id":key,"value":v})
	manifest.content.append("atlas.json")
	if not Mods._put(folder.path_join("atlas.json"),Mods.envelope("geography.inputs",BASE,"add",rows)): return false
	if population: return true
	manifest.content.append("pool.json")
	manifest.capabilities.append("data.readable-v1")
	var pool := [{"id":"map-stock","value":{"include":[HIDDEN]}}]
	if not Mods._put(folder.path_join("pool.json"),Mods.envelope("readables.works","catalog","patch",pool)): return false
	var fixed := [{"id":"map-stock","value":{"fixed":HIDDEN}}]
	if not Mods._put(mods.root.path_join("Overrides/target.json"),Mods.envelope("readables.works","catalog","patch",fixed)): return false
	if h.stage == "area-discovery-loose":
		var csv := FileAccess.open(mods.root.path_join("Overrides/local.csv"),FileAccess.WRITE)
		if csv == null: return false
		csv.store_line("schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value")
		csv.store_line("text-catalog-v1,text-token-v1,hud,en,building.unnamed,add,en,false,false,,false,Local dwelling")
		csv.close()
	if h.stage == "origin-areas-invalid":
		var broken := _hall(true)
		broken.building = "unbound"
		manifest.content.append("unbound.json")
		var bad := [{"id":"east","value":{"buildings":[broken]}}]
		if not Mods._put(folder.path_join("unbound.json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",bad)): return false
	return true

func recover(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var expected := {"broken.json":"layout","unsafe.json":"size","duplicate.json":"","extent.json":"areas","reference.json":"site","overlap.json":"footprint"}
	if discoveries: expected = {"unbound.json":"buildings"}
	h.observations.rejected = []
	for step in expected.size():
		var failed: Dictionary = controller.prepared_content
		h.check("bad candidate prevents publication "+str(step),true,not failed.ok and registry.content_ticket() < 0 and not registry.check_commit(failed.ticket,controller.mods).ok)
		if not h.result().ok or failed.get("issues",[]).is_empty(): return false
		var issue: Dictionary = failed.issues[0]
		h.observations.rejected.append(issue)
		var file: String = issue.get("provider",{}).get("file","")
		if file.is_empty() and issue.source.contains("duplicate.json"): file = "duplicate.json"
		h.check("only responsible edit attributed "+str(step),true,issue.omittable and expected.has(file) and (expected[file] == "" or issue.get("record") == expected[file]))
		if not h.result().ok: return false
		expected.erase(file)
		h.check("omit offending file "+file,true,registry.omit(issue.token,failed.ticket,controller.mods).ok)
		controller.check_content()
		h.check("spent candidate rejected "+str(step),false,registry.omit(issue.token,failed.ticket,controller.mods).ok)
	h.check("all edits diagnosed",true,expected.is_empty() and controller.prepared_content.ok)
	if discoveries and h.result().ok:
		# A successful candidate must also become obsolete once the winning
		# building policy changes. A new revision drops temporary omissions.
		var ready: int = controller.prepared_content.ticket
		h.check("prepared discovery ready but private",true,registry.check_commit(ready,controller.mods).ok and not registry.point_query("geography.inputs",{"op":"initial-sites"}).ok)
		if not h.result().ok: return false
		var corrected := [{"id":"east","value":{"buildings":[_hall(false)]}}]
		var file: String = controller.mods.root.path_join("Mods/hamlets/unbound.json")
		if not Mods._put(file,Mods.envelope(Mods.DOMAIN,BASE,"patch",corrected)): return false
		controller.mods.rescan()
		h.check("rescanned winner invalidates the earlier valid preparation",true,registry.check_commit(ready,controller.mods).get("kind") == "stale" and not registry.reserve_commit(ready,controller.mods).ok)
		if not h.result().ok: return false
		controller.check_content()
		h.check("newly prepared linked policy",true,controller.prepared_content.ok and controller.prepared_content.ticket != ready)
	return h.result().ok

func publication(h) -> bool:
	var registry: RefCounted = h.host.controller.providers.definitions
	if h.case_mode in ["origin-areas-fit","origin-areas-terrain"]:
		var dry := BASE+"#dry"
		var anchors := Routes.new(registry).anchors(dry,"exterior")
		var cell := preload("res://scripts/world/terrain_cell.gd").new()
		var built := cell.generate(registry,[109,158],"winter",registry.content_ticket())
		h.check("terrain and second dry anchor",true,built.ok and anchors.size() == 1)
		if not h.result().ok: return false
		var point := Routes.geography(anchors[0],Vector3(80,0.91,-68))
		var fit := cell.fit(dry,WEST,point,{},registry)
		h.observations.dry_fit = fit
		h.check("authored margin rechecked against separate host",h.stage != "origin-areas-fit",fit.ok)
		if h.stage == "origin-areas-fit":
			h.check("uneven support refused before placement",true,fit.get("reason","").contains("dry floor") and fit.get("edits",[]).any(func(e): return e.id == "packs/garden#floor" and e.fields.rect_m == "garden/plant.json"))
			return false
		if not h.result().ok: return false
	var sites: Dictionary = registry.point_query("geography.inputs",{"op":"sites","pixel":[109,158]})
	h.check("multiple same-pixel identities, no feature membership",true,sites.ok and sites.ambiguous and WEST in sites.sites and EAST in sites.sites and ROCK not in sites.sites)
	var a: Dictionary = registry.point_query(Mods.DOMAIN,{"host":FLOOR,"op":"area","site":WEST})
	var b: Dictionary = registry.point_query(Mods.DOMAIN,{"host":FLOOR,"op":"area","site":EAST})
	h.check("both scoped sites",true,a.ok and b.ok and a.area.id == WEST and b.area.id == EAST)
	if not h.result().ok: return false
	h.check("unrelated entrance unchanged",81.0,b.area.markers[0].position[0])
	h.check("selected loose marker",52.0 if h.stage == "origin-changed" and not authored else 50.0,a.area.markers[0].position[0])
	if authored:
		if discoveries:
			if h.stage == "origin-areas-invalid":
				h.check("repaired binding takes effect",true,b.area.get("buildings") == [_hall(false)])
				var geo := preload("res://scripts/data/geography_inputs.gd")
				var mapped: Dictionary = geo.search(registry,MAPPING,"mapping")
				h.check("independent authored mapping preserved",true,mapped.ok and mapped.records.size()==1 and mapped.records[0].identity.local==ARCHIVE)
				if not h.result().ok: return false
				var conflict: Dictionary = registry.query(geo.DOMAIN,BASE,"neighbor").record
				conflict.value.mappings = [MAPPING]
				var index: Dictionary = geo.indexes({geo.DOMAIN+":"+BASE:{"records":{"archive":mapped.records[0],"neighbor":conflict}}})
				h.check("ambiguous mapping identified",true,not index.ok and index.issues.any(func(issue):return issue.get("target")==MAPPING and issue.source==BASE+"#neighbor" and issue.reason.contains("Ambiguous")))
			h.check("loose Info permission replaces package prohibition",true,a.area.buildings == [_hall(true)] and a.area.areas.discovery[2] == 63.5)
			var winner: Dictionary = registry.query(Mods.DOMAIN,BASE,"west").record
			var target: Dictionary = registry.query("readables.works","catalog","map-stock").record
			h.check("actual loose winning fields",true,winner.fields.buildings.provider == "@loose" and target.fields.fixed.provider == "@loose" and target.fields.include.provider == "hamlets")
			var ticket: int = registry.content_ticket()
			var blocked: Dictionary = registry.prepare(h.host.controller.mods,false)
			h.check("published policies remain locked and readable",true,blocked.get("kind") == "locked" and registry.content_ticket() == ticket and registry.point_query("geography.inputs",{"op":"initial-sites"}).ok and registry.query(Mods.DOMAIN,BASE,"west").record == winner)
			if not h.result().ok: return false
		h.check("ordered package policy and later loose marker survive",true,a.area.areas.law[2] == 65.5 and b.area.markers[1].id == "second")
		h.check("loose footprint independent of unchanged collision",true,a.area.footprint.bounds[2] == (63.75 if h.stage == "origin-changed" else 64.0) and a.area.center[0] == 49)
		_bounds_checks(h,a.area,b.area)
		if not h.result().ok: return false
	var bad := {"schema":Areas.VERSION,"kind":"town","host":FLOOR,"site":WEST,"layout":WEST+"-layout",
		"center":[49,10,-70],"size":[29,23.8,50],"markers":[_marker("a",49,-56),_marker("a",50,-56)],"provenance":{"fixture":"duplicates"}}
	h.check("duplicate marker IDs refused",true,not Areas.validate(bad).is_empty())
	bad.markers = [_marker("only",100,-56)]
	h.check("unsafe approach outside declared area refused",true,not Areas.validate(bad).is_empty())
	var altered: Dictionary = a.area
	altered.markers[0].position[0] = -111.0
	var started := Time.get_ticks_usec()
	for i in 256:
		a = registry.point_query(Mods.DOMAIN,{"host":FLOOR,"op":"area","site":WEST})
	h.observations.area_lookup_usec = Time.get_ticks_usec()-started
	h.check("published candidate detached",true,a.area.markers[0].position[0] > 0)
	h.observations.validator = registry.timings.validators[Mods.DOMAIN]
	var building: Dictionary = h.shell.dungeon_assembly.building_definition(a.area.layout,"a","hall")
	h.check("definition before live scene",true,building.ok and not building.record.geometry_ready and not h.core.world.residency.handle(WEST).ok)
	if h.stage in ["area-seam","area-play","area-failure","area-flight","origin-view"]: delay = ROCK
	h.core.world.area_scheduler = dispatch
	return h.result().ok and h.stage not in ["origin-areas-review","origin-areas-growth","origin-areas-invalid"]

func dispatch(lease: Dictionary, callback: Callable) -> void:
	if lease.id == delay:
		pending.append({"lease":lease,"callback":callback})
	else: callback.call(lease,true)

func _live(h) -> bool:
	var w: RefCounted = h.core.world
	var r: RefCounted = w.residency
	var a: Dictionary = r.door(r.handle(WEST),"a-front")
	var b: Dictionary = r.door(r.handle(EAST),"a-front")
	h.observations.doors = [a,b]
	h.check("two simultaneously live guarded doors",true,a.ok and b.ok and a.site == WEST and b.site == EAST and a.interior == b.interior and a.position.distance_to(b.position) > 30)
	if not h.result().ok: return false
	var point: Vector3 = a.position
	var query := PhysicsRayQueryParameters3D.create(point+a.normal,point-a.normal)
	var hit: Dictionary = h.shell.placement.get_world_3d().direct_space_state.intersect_ray(query)
	h.check("live WEST model collision",true,not hit.is_empty() and hit.collider.get_meta("exterior_area","") == WEST)
	if not h.result().ok: return false
	var surface: Dictionary = w._assembly().attack_surface(w._ticket,hit)
	var ray: Dictionary = w._assembly().geometry_ray(w._ticket,point+a.normal,point-a.normal)
	h.check("scoped physical contact and ray agree",true,surface.ok and ray.get("entrance",{}).get("site") == WEST and ray.record == surface.record and ray.entrance.area == a.area)
	return h.result().ok

func indoor(h) -> bool:
	var stage: String = h.stage
	if discoveries and (not Reading.opening(h,1) or not await Reading.obtain(h)): return false
	if stage == "origin-areas-edge": h.stage = "origin-edge"
	var answer := await super.indoor(h)
	h.stage = stage
	return answer

func _before_reverse(h) -> void:
	var r: RefCounted = h.core.world.residency
	h.check("unpublished feature before combined step",true,not pending.is_empty() and not r.handle(ROCK).ok)
	if pending.is_empty(): return
	var job: Dictionary = pending.back()
	job.callback.call(job.lease,true)
	h.observations.combined_tick = Engine.get_physics_frames()

func _standalone(h) -> void:
	var w: RefCounted = h.core.world
	var loc: Node = w._assembly()
	var id := BASE+"#dry"
	var anchors: Array = w.routes().anchors(id,"exterior")
	h.check("standalone site has no invented doorway",true,anchors.size() == 1 and not anchors[0].has("doorway") and anchors[0].site == WEST and not anchors[0].coverage.is_empty())
	if not h.result().ok: return
	var operation: Dictionary = h.core.admit_crossing(w.crossing,w._scope)
	h.check("exclusive standalone preparation ticket",true,not operation.is_empty())
	if operation.is_empty(): return
	var request := {"id":"independent-floor","requester":"area-test","session":w._scope,"core_ticket":operation,
		"content_ticket":loc.registry.content_ticket(),"preparation":"area-test","layout":id,"area":{"kind":"exterior"}}
	var build: Dictionary = loc.begin(request)
	var ticket: Dictionary = build.get("ticket",{})
	while build.get("kind") == "staging": build = loc.step(ticket)
	if build.get("kind") == "staged": build = await loc.finish(ticket)
	h.check("registered standalone dry floor",true,build.ok and loc.registered(ticket))
	if not h.result().ok:
		h.core.finish_crossing(w.crossing,operation)
		h.observations.standalone_failure = build.get("reason",build.get("kind",""))
		return
	var assignment := preload("res://scripts/world/exterior_residency.gd").new(w)
	var pose := Vector3(80,0.91,-68)
	h.check("another assignment cannot supply footprints",false,w.spatial.prepare(anchors[0],"exterior",pose).ok)
	h.check("standalone assignment prepared",true,assignment.configure(ticket,1).ok)
	var stage: Dictionary = w.spatial.prepare(anchors[0],"exterior",pose,Vector3.ZERO,assignment)
	if not stage.ok: h.observations.standalone_failure = stage
	h.check("standalone placement resolves independently",true,stage.ok and stage.resolved.point.pixel == [109,158] and stage.resolved.membership.town == EAST)
	if stage.ok:
		h.check("independent host has its own terrain fit, no invented door",true,assignment._fit.host == id and assignment._fit.entrances.is_empty() and assignment._terrain != w.residency._terrain)
		var saved := {"layout":id,"location":WEST,"geography":stage.resolved.point,"spatial":{"frame":Routes.FRAME,"translation":[0,0,0],
			"site_region":anchors[0].site_region,"region":stage.resolved.region,"anchor":Routes.geography(anchors[0],Vector3.ZERO,"dungeon"),"coverage":anchors[0].coverage}}
		h.check("standalone native compatibility",true,w._validate_spatial(saved,false).ok)
		if h.stage=="area-scopes": _standalone_pile(h,saved,anchors[0])
		saved.spatial.coverage = "stale"
		h.check("standalone changed assignment rejected",false,w._validate_spatial(saved,false).ok)
	assignment.retire()
	h.check("standalone retirement drops provisional terrain",true,assignment._terrain == null and assignment._fit.is_empty())
	loc.cancel(ticket)
	h.core.finish_crossing(w.crossing,operation)
	h.check("no assignment or control loss after preparation",true,w.playable(w._scope) and not loc.registered(ticket))

# Exercise detached owner joins on a second registered host. The controlled
# projection never publishes a new container or moves the original item.
func _standalone_pile(h, saved: Dictionary, route: Dictionary) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var p: Dictionary = h.expected.pile
	var ground: Dictionary = w.piles.snapshot()
	var r: Dictionary = ground.records[p.id]
	var layout: Dictionary = c.items.definitions.query("layout.inputs",BASE,"dry")
	h.check("dry floor uses the same physical source block",true,layout.ok and r.support.policy=="original-static-geometry-v1")
	if not h.result().ok: return
	r.layout = saved.layout
	r.support.record.layout = layout.record.identity
	r.exterior = w.piles._address(route,saved.layout,r.placement)
	saved["visit"] = w._state.visit.duplicate()
	saved["area"] = {"kind":"exterior"}
	saved["piles"] = ground
	var check: Dictionary = w.piles.validate(ground,saved)
	h.observations.dry_ground = [r,check]
	h.check("independent host accepts only its placement",true,check.ok and r.exterior.get("host")==WEST)
	if not h.result().ok: return
	var now: int = c.calendar.committed_ms(w._scope)
	var timer: RefCounted = c.items.outdoor
	var rows: Array = c.items.collections._records(p.container)
	var item := {"native":{"outdoor":timer.snapshot()},"source_context":{p.id+":"+p.id:{"instant":now}},"possessions":rows}
	var time := {"timestamp":str(now)}
	h.check("paired clock cannot claim standalone layout",false,timer.validate_links(saved,item,time).ok)
	var clock: Dictionary = item.native.outdoor[p.id]
	clock.layout = saved.layout
	clock.site = WEST
	h.check("standalone clock joins exact host",true,timer.validate_links(saved,item,time).ok)
	saved.spatial.coverage = "stale"
	h.check("stale independent floor rejected",false,w.piles.validate(ground,saved).ok)

func play(h) -> void:
	if h.stage == "origin-areas-edge":
		delay = ROCK
		await _edge(h)
		if h.result().ok and _live(h):
			h.check("same-step activation survives combined shift",true,h.core.world.residency.handle(ROCK).ok and events[4].tick == h.observations.combined_tick)
			var crossings := changes.filter(func(e): return "pixel" in e.fields and e.cause == "movement")
			h.check("both synthetic pixel transitions, no event for rebase",true,crossings.size() == 2 and crossings[0].from == EAST and crossings[0].to == WEST and crossings[1].from == WEST and crossings[1].to == EAST and crossings[1].generation == _context(h).generation)
			if not h.result().ok: return
			h.check("overlap spans seam with stable public winner",true,HIDDEN in _context(h).towns and _context(h).town == EAST and HIDDEN not in offers)
			h.check("one ordered shared-edge reaction",true,reactions.slice(-2) == [["exit",WEST,crossings.back().transition],["entry",EAST,crossings.back().transition]])
		return
	delay = ROCK
	await super.play(h)
	if not h.result().ok or not _live(h): return
	h.expected.origin = Context.vector(_context(h).origin)
	if h.stage == "origin-areas-smoke":
		await _standalone(h)
		return
	if h.stage == "origin-areas-world":
		await _standalone(h)
		if not h.result().ok: return
		var item: RefCounted = h.core.items
		var pile: Dictionary = h.core.world.piles.records[h.expected.pile.id]
		var policy: Dictionary = item.definitions.query("item.collections","policies","outdoor-drop").record
		h.check("later loose time and installed protection reach ITEM",true,policy.fields.lifetime_ms.provider=="@loose" and policy.fields.protection.provider=="hamlets" and item.outdoor.deadline(pile.id)==pile.dropped_at_ms+1800000 and item.outdoor.policy().protection=="stacked")
		if not h.result().ok: return
	if h.stage == "origin-areas-terrain":
		await _standalone(h)
		if not h.result().ok: return
		var window: RefCounted = h.core.world.residency._window
		h.check("loose policy drives bounded live window",true,window.policy == preload("res://tests/terrain_cases.gd").MOD_WINDOW and window._slots.size() == 16 and window.pending())
		h.expected.terrain = preload("res://tests/terrain_cases.gd").live(h)
		if not h.result().ok: return
		if h.rendered: await h.capture(h.host,"terrain-after-walk")
	if h.stage == "origin-areas-live":
		var count := 0
		for i in 16: count += int(h.core.world.residency.handle(BASE+"#near-"+str(i)).ok)
		h.observations.live_features = count
		h.check("all near features live",16,count)
		return
	if authored:
		if not await _save_edge(h): return
	if discoveries:
		h.check("writer outside both discovery areas",true,offers.is_empty() and _unknown(h))
		if not h.result().ok: return
		h.expected.discovered = Reading.snapshot(h)
	if not await h._save("outside"): return
	h.check("exterior writer with two live towns",true,h.expected.has("outside"))

func reader(h) -> bool:
	if not _live(h): return false
	if h.stage == "area-capacity":
		await _capacity(h)
		return false
	if h.stage in ["area-terrain","area-winter","area-recolor"]:
		var witness := preload("res://tests/terrain_cases.gd").live(h)
		var expected: Dictionary = h.expected.terrain.duplicate(true)
		if h.stage == "area-recolor":
			h.check("new appearance invalidates old generation only",true,witness.revision != expected.revision and witness.material != expected.material)
			for key: String in ["material","revision"]:
				witness.erase(key)
				expected.erase(key)
		h.check("cold owner data including all placements and heights",true,Routes.N.equal_input(expected,witness))
		if not h.result().ok: return false
		if h.stage in ["area-winter","area-recolor"]:
			await _meadow(h)
			return false
		return await super.reader(h)
	if authored:
		h.check("restored presence without an entry",true,changes.is_empty() and offers.is_empty() and _context(h).town.is_empty())
		if not h.result().ok: return false
		if h.stage=="area-flight" and h.case_mode=="origin-areas-world":
			var c: RefCounted = h.core
			var piles: Dictionary = c.world.piles.snapshot()
			var clocks: Dictionary = c.items.outdoor.snapshot()
			await _seam(h)
			h.check("flight settles independently of resident custody",true,c.world.piles.snapshot()==piles and c.items.outdoor.snapshot()==clocks and h.shell.interaction_targets.instances.has(h.expected.pile.id))
			return false
		if h.stage=="area-scopes":
			await _standalone(h)
			if h.result().ok: await _pile_scopes(h)
			return false
		if discoveries:
			await _discover(h)
			return false
		if h.stage in ["outside","area-presence"]: return await _read_edge(h)
	if h.stage.begins_with("area-"):
		if h.stage == "area-routes": await _routes(h)
		elif h.stage == "area-loss": await _lost(h)
		elif h.stage == "area-local-loss": await _local_loss(h)
		else: await _seam(h)
		return h.stage == "area-play" and h.result().ok
	return await super.reader(h)

func _meadow(h) -> void:
	# Both readers start from identical saved bytes. Stand on the first
	# generated grass strip, looking along the mod's 318 m approach.
	var w: RefCounted = h.core.world
	var p := Vector3(110,0.91,-59)
	var result := await _complete(h,_teleport(h,p))
	h.check("walkable edited landing beside approach",true,result.ok and result.get("correction") == 0)
	if not h.result().ok: return
	await h.frames(8)
	var terrain: Dictionary = _context(h).terrain
	var point: Vector3 = h.shell.placement.frame_position()
	var excluded: Array[RID] = [h.shell.placement._actor.get_rid()]
	var hit: Dictionary = w._assembly().geometry_ray(w._ticket,point,point+Vector3.DOWN*2,excluded)
	var paving: Vector3 = Vector3(19*25.6-73*6.4,2,16*25.6-73*6.4)+w.spatial.translation
	var authored: Dictionary = w._assembly().geometry_ray(w._ticket,paving,paving-Vector3.UP*4,excluded)
	h.observations.paving = authored.get("surface")
	h.check("resolved paving on original RMB",true,authored.get("surface") == "packs/stock#stone" and authored.record.record == "@ground")
	var b: RefCounted = w.residency._window.coverage.active[Vector2i(109,158)]
	var arrays: Array = b.mesh.surface_get_arrays(0)
	var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][16*33+23]
	var tint: Color = arrays[Mesh.ARRAY_COLOR][16*33+23]
	var amber: bool = h.stage == "area-recolor"
	h.observations.rendered_meadow = {"position":_position(h),"terrain":terrain,"turn":uv,"tint":tint}
	h.check("loose material at live contact",true,terrain.available and not terrain.authored and terrain.surface == "packs/stock#grass" and terrain.height_m == 318 and terrain.material == ("amber" if amber else "winter") and terrain.turns == 1 and hit.get("terrain",{}).get("surface") == terrain.surface and absf(hit.position.y-terrain.local_y) < 0.002)
	h.check("ground mesh has the turn and tint",true,uv.is_equal_approx(Vector2.DOWN) and (tint.r > tint.b) == amber and b.visual.is_visible_in_tree() and b.mesh.surface_get_material(0) == w.residency._window.coverage.display.ground)
	if h.rendered and h.result().ok:
		h.aim(w.spatial.translation+Vector3(116,0,-45))
		await h.frames(3)
		await h.capture(h.host,"meadow")

func _capacity(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var r: RefCounted = w.residency
	var window: RefCounted = r._window
	for tick in 40:
		if not window.pending(): break
		await h.frames(1)
	var token: Dictionary = window.handle(Vector2i(109,158))
	h.check("only host fits, same saved landscape",true,window.policy.capacity == 1 and window._slots.size() == 1 and not window.pending() and token.get("revision") == h.expected.terrain.revision and c.gates.simulation() and window.coverage.usable(Vector2i(109,158)))
	if not h.result().ok: return
	var frozen: Dictionary = h.shell.placement.snapshot()
	var when: int = c.calendar.query().timestamp
	# Only the next motion envelope is synthetic. Place a geographic edge
	# at authored X=64 m. No new landing, physical crossing or event.
	var route: Dictionary = w.spatial._route.duplicate(true)
	route.tile_origin = [118,55]
	r._anchor = route
	r._last_position = Vector3.INF
	await h.frames(3)
	h.check("required shortage reaches CORE before dispatch",true,r.failed and c.snapshot().application == "recovery" and not c.gates.simulation() and not c.gates.gameplay_input() and not w.capture_records(c.provider,w._scope).ok)
	h.check("no movement, TIME, crossing or replacement on shortage",true,frozen == h.shell.placement.snapshot() and when == c.calendar.query().timestamp and events.is_empty() and h.boundaries.is_empty() and window._slots.size() == 1)

func review_outdoors(h) -> void:
	# Loaded only by the rendered disposable reader. Keep the ordinary
	# gameplay loop and input devices in control for a short human check.
	if not authored: await _look_out(h)
	var release_at := 0
	var end := Time.get_ticks_msec()+25000
	while Time.get_ticks_msec() < end and h.core.snapshot().ready and h.core.world.outdoors():
		var r: RefCounted = h.core.world.residency
		if r.waiting() and not pending.is_empty() and not delay.is_empty():
			if release_at == 0: release_at = Time.get_ticks_msec()+h.edge_delay_ms
			if Time.get_ticks_msec() >= release_at:
				delay = ""
				var job: Dictionary = pending.back()
				job.callback.call(job.lease,true)
		await h.frames(1)

func _look_out(h) -> void:
	var direction := Vector3(-1,0,1).normalized()
	h.aim(h.shell.placement.frame_position()+direction*8+Vector3.UP*0.6)
	await h.frames(3)

func _seam(h) -> void:
	var c: RefCounted = h.core
	var r: RefCounted = c.world.residency
	var p: Node3D = h.shell.placement
	var first: Dictionary = r.handle(WEST)
	var point := _position(h)
	h.check("pending rock, usable town and closed path",true,not pending.is_empty() and r.door(first,"a-front").ok and not r.handle(ROCK).ok and not r.path_ready(first,p.frame_position(),Vector3(58.5,1,-63.6)+c.world.spatial.translation,0.3))
	if not h.result().ok: return
	var obstacle: Vector3 = Vector3(58.5,1,-63.6)+c.world.spatial.translation
	h.check("missing foreground cannot reveal distant target",false,r.sight_ready(c.world._ticket,p.frame_position(),obstacle))
	await _look_out(h)
	var flight: bool = h.stage == "area-flight"
	if flight:
		if not await _cast(h,"starter-fire-dart"): return
	else:
		h.key(KEY_W,true)
		await h.frames(6)
		h.check("moving freely before seam",true,not r.waiting() and _position(h).distance_to(point) > 0.1 and r.loading.is_empty())
		if h.stage == "area-seam":
			h.key(KEY_SPACE,true)
			await h.frames(2)
			h.key(KEY_SPACE,false)
	for i in 110:
		if r.waiting() or not c.gates.safe: break
		await h.frames(1)
	h.observations.edge = {"from":point,"to":_position(h),"pending":pending.size(),"phase":r.handle(ROCK),"holds":c.gates._holds.duplicate(true),"velocity":p.air.velocity,"peak":p.air.peak,"air":p.air.airborne}
	h.check("pre-simulation coverage hold",true,r.waiting() and not c.gates.simulation() and not c.gates.gameplay_input() and c.gates.blocked("save") and not c.world.capture_records(c.provider,c.gates.session).ok)
	if not r.waiting(): return
	var frozen: Dictionary = p.snapshot()
	var frozen_point := _position(h)
	var peak: float = p.air.peak
	var now: int = c.calendar.query().timestamp
	var segment: int = p.air.segment
	var arrows: Dictionary = c.casting._flights.duplicate(true)
	var events_before := events.size()
	await h.frames(5)
	# Several physics steps can occur between two rendered frames.
	await h.host.get_tree().process_frame
	await h.host.get_tree().process_frame
	h.check("actual localized wait notice",true,h.shell.gameplay_hud.visible and h.shell.gameplay_hud.canvas._announcement.text == notice and h.shell.windows.top().is_empty())
	if h.edge_delay_ms > 0: await h.host.get_tree().create_timer(h.edge_delay_ms/1000.0,true,false,true).timeout
	if h.rendered: await h.capture(h.host,"edge-loading")
	h.check("frozen pose, momentum, time, fall and deliveries",true,frozen == p.snapshot() and peak == p.air.peak and segment == p.air.segment and now == c.calendar.query().timestamp and events_before == events.size() and arrows == c.casting._flights)
	if flight: h.check("real paid flight needs the feature",true,not arrows.is_empty())
	if h.stage == "area-seam": h.check("airborne at seam",true,p.air.airborne)
	var callback: Dictionary = pending.back()
	if h.stage == "area-failure":
		callback.callback.call(callback.lease,false)
		await h.frames(4)
		h.check("failed required content enters CORE recovery",true,c.snapshot().application == "recovery" and not c.gates.simulation() and p.snapshot() == frozen and now == c.calendar.query().timestamp)
		await h.host.get_tree().process_frame
		await h.host.get_tree().process_frame
		var owner: Control = h.host.get_viewport().gui_get_focus_owner()
		h.check("current recovery message and focus",true,h.shell.message.is_empty() and owner is Button and owner.text == "Return to Title")
		if h.rendered: await h.capture(h.host,"edge-recovery")
		return
	var pause: int = c.gates.acquire("other-pause",c.gates.session,["simulation"])
	if pending.size() > 1:
		var old: Dictionary = pending.front()
		old.callback.call(old.lease,true)
		old.callback.call(old.lease,true)
		await h.frames(2)
		h.check("old frame cannot install or release",true,r.waiting() and not r.handle(ROCK).ok and frozen == p.snapshot())
	delay = ""
	callback.callback.call(callback.lease,true)
	callback.callback.call(callback.lease,false)
	await h.frames(3)
	h.check("other pause still owns its suspension",true,not r.waiting() and r.handle(ROCK).ok and not c.gates.simulation() and p.snapshot() == frozen and now == c.calendar.query().timestamp)
	await h.host.get_tree().process_frame
	await h.host.get_tree().process_frame
	h.check("no stale hold announcement",true,h.shell.gameplay_hud.canvas._announcement.text != notice)
	c.gates.release(pause,"other-pause")
	await h.frames(6)
	if h.rendered: await h.capture(h.host,"edge-resumed")
	h.check("ordinary simulation resumed",true,c.gates.simulation() and c.calendar.query().timestamp > now and h.boundaries.is_empty())
	if flight:
		await h.frames(30)
		h.check("pending delivery settles",true,c.casting._flights.is_empty() and c.casting._step.is_empty())
		return
	h.check("same held key carries across ready path",true,_position(h).distance_to(frozen_point) > 0.08)
	h.key(KEY_W,false)
	await h.frames(55)
	h.check("fall resolves through MOVE",true,not p.air.airborne and p.air.pending.is_empty() and h.shell.ground.reason.is_empty())
	var translated: Vector3 = c.world.spatial.translation+Vector3(58.5,1,-63.6)
	var ray := PhysicsRayQueryParameters3D.create(translated+Vector3.UP*3,translated-Vector3.UP)
	var contact: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(ray)
	h.check("collision attached to translated host once",true,not contact.is_empty() and contact.collider.get_meta("exterior_area","") == ROCK and absf(contact.position.y-translated.y-1) < 0.005)
	h.key(KEY_S,true)
	if h.stage == "area-play":
		for tick in 60:
			if _position(h).distance_to(point) < 0.09: break
			await h.frames(1)
	else: await h.frames(14)
	h.key(KEY_S,false)
	await h.frames(3)
	h.check("ready reversal has no wait or synthetic crossing",true,r.handle(ROCK).ok and r.loading.is_empty() and not r.waiting() and h.boundaries.is_empty() and h.outcomes.is_empty())
	if h.stage == "area-play":
		var target: Area3D = h.shell.interaction_targets.instances.get(h.expected.pile.id)
		h.check("pile after seam",true,is_instance_valid(target) and await _aim(h,target))
		if h.rendered: await h.capture(h.host,"edge-pile")
		h.key(KEY_W,true)
		await h.frames(12)
		h.key(KEY_W,false)
		await h.frames(3)

var spell_sequence := 0
func _cast(h, spell: String) -> bool:
	var c: RefCounted = h.core
	var scope: String = c.gates.session
	for i in 100:
		if c.casting._casts.is_empty(): break
		await h.frames(1)
	var listed: Dictionary = c.magic.browse(scope,c.player_actor)
	if not listed.ok:
		h.check("spell list available",true,false)
		return false
	for entry: Dictionary in listed.entries:
		if entry.spell != spell: continue
		var selected: Dictionary = c.magic.capture(scope,c.player_actor,entry.id)
		var paid: Dictionary = c.casting.ready(c.magic,selected.intent)
		spell_sequence += 1
		if paid.ok: paid = c.casting.attempt(c.provider,{"session":scope,"actor":c.player_actor,"ready":c.casting.ready_context(scope,c.player_actor),"origin":"coordinator","sequence":spell_sequence})
		h.check("paid cast "+spell,true,paid.ok)
		if not paid.ok: h.observations.cast_failure = paid
		return paid.ok
	h.check("spell available "+spell,true,false)
	return false

var revoked := ""
var access_calls := []

func _access(ticket: Dictionary, site: String, marker: String) -> bool:
	access_calls.append([ticket.id,site,marker])
	return revoked.is_empty() or marker != revoked

func _teleport(h, target: Variant) -> Dictionary:
	var c: RefCounted = h.core
	var request := {"session":c.gates.session,"layout":FLOOR,"generation":c.world.spatial.generation()}
	if target is Vector3:
		request.intent = "coordinate"
		request.point = {"position":Context.vector(target),"yaw":0.0}
	else:
		request.intent = "general"
		request.site = target
	return c.world.crossing.teleport(c.provider,request,_access)

func _complete(h, result: Dictionary) -> Dictionary:
	if result.get("kind") != "pending": return result
	for tick in 120:
		await h.frames(1)
		if not h.core.world.crossing.busy(): break
	if h.outcomes.is_empty() or h.outcomes.back().ticket != result.ticket: return {"ok":false,"reason":"Missing terminal outcome."}
	return h.outcomes.back()

func _block(h, point: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.55,3,0.55)
	shape.shape = box
	body.add_child(shape)
	body.position = point
	h.shell.dungeon_assembly._live.add_child(body)
	return body

func _recall(h, choice: String) -> Dictionary:
	if not await _cast(h,"starter-recall"): return {"ok":false}
	for i in 60:
		await h.frames(1)
		if h.shell.windows.top().get("window") == "magic-choice": break
	var top: Dictionary = h.shell.windows.top()
	h.check("real Recall menu and save gate",true,top.get("window") == "magic-choice" and h.core.gates.blocked("save"))
	if top.get("window") != "magic-choice": return {"ok":false}
	var paid: int = h.core.actors.vital_projection(top.scope,h.core.player_actor).current.magicka
	var answer: Dictionary = h.shell.respond_magic_choice(top,choice)
	var result := await _complete(h,answer)
	h.check("payment unchanged through choice",paid,h.core.actors.vital_projection(top.scope,h.core.player_actor).current.magicka)
	h.check("spent choice cannot run twice",false,h.core.recall.choose(top.data.token,choice).ok)
	return result

func _routes(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var r: RefCounted = w.residency
	var original_cell: WeakRef = weakref(r._terrain)
	var x: RefCounted = w.crossing
	var start := _position(h)
	var saved_visit: Dictionary = w.visit.dormant.duplicate(true)
	if authored:
		_profile_presence(h,r._presence)
		if not h.result().ok: return
	var request := {"session":w._scope,"generation":w.spatial.generation(),"intent":"general","layout":FLOOR,"site":WEST}
	h.check("foreign requester denied",false,x.teleport(self,request,_access).ok)
	request.generation -= 1
	h.check("old frame denied",false,x.teleport(c.provider,request,_access).ok)
	h.check("no unowned live preparation",false,r.destination(Vector3(81,1,-56)).ok)
	h.check("unowned LOC worker denied",true,w._assembly().prepare_occurrence(self,{}) == null)
	var front: Dictionary = r.door(r.handle(WEST),"a-front")
	var approach: Vector3 = front.position-w.spatial.translation+front.normal*1.25
	approach.y = 0.91
	var moved := await _complete(h,_teleport(h,approach))
	h.check("clear authored building approach",true,moved.ok)
	if not h.result().ok: return
	if authored:
		var parent := _context(h)
		var child: Dictionary = w.containment(w._scope,r.handle(WEST),front.entrance)
		h.check("controlled LOC child of verified occurrence",true,child.ok and child.town == WEST and child.building == [WEST,front.layout,"a","hall"] and child.interior == child.building+[front.interior])
		if not h.result().ok: return
		var nested := Location.change(parent,child,"door",1,front.entrance)
		h.check("nested door changes child without crossing parent",true,nested.entrance == "a-front" and not nested.fields.has("towns") and nested.offers.is_empty() and nested.reactions.size() == 2)
		h.check("unavailable building and unrelated site stay unbound",true,not w.containment(w._scope,{},"a-front").ok and not w.containment(w._scope,r.handle(EAST),"a-front").ok)
	await h.frames(4)
	h.aim(r.door(r.handle(WEST),"a-front").position)
	await h.frames(3)
	var entrance: Dictionary = c.interactions.target().get("target",{})
	h.observations.entrance = entrance
	h.check("stock aim selects only this activation",true,entrance.get("category") == "entrance" and entrance.site == WEST and entrance.id == "a-front" and c.interactions._current(entrance))
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"town-entrance")
	var first_east: Dictionary = r.handle(EAST)
	var now: int = c.calendar.query().timestamp
	var exact := _teleport(h,Vector3(63,0.91,-68))
	h.check("ready coordinate exact",true,exact.ok and exact.get("placement") == "exact" and _position(h).distance_to(Vector3(63,0.91,-68)) < 0.001)
	var corrected := _teleport(h,Vector3(63,0.97,-68))
	h.check("bounded ordered correction",true,corrected.ok and corrected.get("placement") == "corrected" and corrected.correction == 1 and absf(corrected.displacement.y+0.025) < 0.00001)
	if authored:
		h.check("corrected geography matches accepted capsule",true,absf(_context(h).height-_position(h).y) < 0.0001 and _context(h).town == WEST)
	h.check("no added travel time",now,c.calendar.query().timestamp)
	if not h.result().ok: return
	var before := _position(h)
	var before_failures := changes.size()
	var blocked := await _complete(h,_teleport(h,Vector3(58.5,0.91,-63.6)))
	h.check("specific obstruction retains exact source",true,not blocked.ok and blocked.get("unplaceable",false) and before == _position(h))
	h.check("absent general site explicitly refused",false,_teleport(h,BASE+"#absent").ok)
	h.check("no failed placement event",before_failures,changes.size())
	var anchor := await _recall(h,"anchor")
	h.check("real paid Recall anchor",true,anchor.ok and c.recall.current_anchor().has("position"))
	if not h.result().ok: return
	var recorded: Dictionary = c.recall.current_anchor()
	if authored:
		var hidden := await _complete(h,_teleport(h,Vector3(64.5,0.91,-56)))
		h.check("hidden presence does not authorize disclosure",true,hidden.ok and _context(h).town == HIDDEN and HIDDEN not in offers and w.status_context(w._scope).location == _context(h).region)
		if not h.result().ok or not await _status(h,"Daggerfall","status-hidden"): return
	var landing := await _complete(h,_teleport(h,WEST))
	h.check("effective overridden default",true,landing.ok and landing.marker == "square" and landing.backup == 0 and _position(h).distance_to(Vector3(50,0.91,-56)) < 0.002)
	if not h.result().ok: return
	await h.frames(5)
	h.check("retired other town and stale live entrance",true,not r.handle(EAST).ok and not r.door(first_east,"a-front").ok and r.handle(WEST).ok)
	if authored:
		h.check("unloaded occurrence supplies no subject or live child",true,r.subject_coverage(Vector3(81,1,-56)) == "unloaded" and not w.containment(w._scope,first_east,"a-front").ok)
		_coverage_probe(h,false)
	h.check("old aimed hit invalid",false,c.interactions._current(entrance))
	var obstruction := _block(h,Context.unpack(recorded.position))
	await h.frames(2)
	var failed := await _recall(h,"teleport")
	h.check("obstructed Recall paid, anchor intact",true,not failed.ok and failed.get("reason","").contains("obstructed") and c.recall.current_anchor() == recorded)
	obstruction.free()
	if not h.result().ok: return
	await h.frames(3)
	var accepted := await _recall(h,"teleport")
	h.check("successful Recall consumes once",true,accepted.ok and c.recall.current_anchor().is_empty() and _position(h).distance_to(Context.unpack(recorded.position)) < 0.002)
	h.check("Recall keeps host and releases its claim",true,r._terrain == original_cell.get_ref() and r._arrival.is_empty() and not r._window._claims.has("arrival"))
	if not h.result().ok: return
	await h.frames(15)
	var block := _block(h,Vector3(50,0.91,-56))
	await h.frames(2)
	revoked = "bridge"
	before = _position(h)
	var refused := await _complete(h,_teleport(h,WEST))
	h.check("revoked backup cannot bypass access",true,not refused.ok and refused.get("reason","").contains("revoked") and _position(h) == before)
	revoked = ""
	var backup := await _complete(h,_teleport(h,WEST))
	h.check("ordered authored backup",true,backup.ok and backup.marker == "bridge" and backup.backup == 1 and _position(h).distance_to(Vector3(51,0.91,-56)) < 0.002)
	block.free()
	h.observations.access_calls = access_calls
	if not h.result().ok: return
	await h.frames(5)
	delay = EAST
	var previous_context := _context(h)
	var before_east := changes.size()
	var old := _teleport(h,EAST)
	h.check("unready area admitted under exclusive hold",true,old.get("kind") == "pending" and not pending.is_empty() and c.gates.blocked("save") and not _teleport(h,WEST).ok)
	if not h.result().ok: return
	h.check("west still usable during east construction",true,r.door(r.handle(WEST),"a-front").ok and not r.handle(EAST).ok)
	if authored: _coverage_probe(h,false,true)
	var obsolete: Dictionary = pending.back()
	var event_count: int = h.outcomes.size()
	before = _position(h)
	h.check("cancellation preserves original source",true,x.cancel(old.ticket) and not x.busy() and c.gates.simulation() and before == _position(h))
	h.check("cancelled destination leaves movement in control",true,r._terrain == original_cell.get_ref() and not r._window._claims.has("arrival") and r._window._claims.has("motion") and not r._window._claims.has("host"))
	var expiring := _teleport(h,EAST)
	if expiring.get("kind") != "pending":
		h.check("deadline fixture admitted",true,false)
		return
	x._work.deadline_ms = Time.get_ticks_msec() # Controlled wall deadline, no game ticks.
	await h.frames(2)
	h.check("timeout returns once to source",true,not x.busy() and not h.outcomes.back().ok and h.outcomes.back().reason.contains("timed out") and c.gates.simulation() and _position(h).distance_to(before) < 0.01 and h.outcomes.size() == event_count+2)
	if not h.result().ok: return
	event_count += 1
	before = _position(h)
	var fresh := _teleport(h,EAST)
	var current: Dictionary = pending.back()
	h.check("new assignment differs",true,fresh.get("kind") == "pending" and current.lease.assignment != obsolete.lease.assignment)
	if not h.result().ok: return
	obsolete.callback.call(obsolete.lease,true)
	obsolete.callback.call(obsolete.lease,true)
	await h.frames(3)
	h.check("two stale completions cannot publish or release",true,x.current(fresh.ticket) and not c.gates.simulation() and not r.handle(EAST).ok and before == _position(h) and event_count+1 == h.outcomes.size())
	h.check("pending, cancelled, revoked and stale preserve public source",true,changes.size() == before_east and _context(h) == previous_context)
	delay = ""
	current.callback.call(current.lease,true)
	current.callback.call(current.lease,true)
	var destination := await _complete(h,fresh)
	h.check("only B commits to its own unchanged marker",true,destination.ok and destination.site == EAST and event_count+2 == h.outcomes.size() and _position(h).distance_to(Vector3(81,0.91,-56)) < 0.05)
	h.check("local placement retains only live terrain demand",true,r._terrain == original_cell.get_ref() and r._arrival.is_empty() and not r._window._claims.has("arrival"))
	if authored and destination.ok:
		_coverage_probe(h,true)
		h.check("old instance still stale at the same site",false,w.containment(w._scope,first_east,"a-front").ok)
		h.check("teleport skips intervening site",true,changes.size() == before_east+1 and changes.back().from == WEST and changes.back().to == EAST and changes.back().cause == "general")
		var serial: int = changes.back().transition
		h.check("ordered dispatch with matching transition",true,reactions.slice(-2) == [["exit",WEST,serial],["entry",EAST,serial]] and offers.back() == EAST and HIDDEN not in offers)
		w.placed(c.placement.snapshot())
		current.callback.call(current.lease,true)
		h.check("repeated pose and completion never redispatch",before_east+1,changes.size())
	if not h.result().ok: return
	var populations := []
	for n in 4:
		var id := WEST if n%2 == 0 else EAST
		var result := await _complete(h,_teleport(h,id))
		await h.frames(4)
		var active: Dictionary = r.handle(id)
		var count: int = h.shell.dungeon_assembly._live.find_children("*","StaticBody3D",true,false).size()
		populations.append(count)
		h.check("rebuild only current site "+str(n),true,result.ok and active.ok and r.door(active,"a-back").ok and not r.handle(EAST if id == WEST else WEST).ok)
	h.observations.live_bodies = populations
	h.check("bounded repeated release",true,populations[0] == populations[2] and populations[1] == populations[3])
	h.check("no visit, pile, boundary or reset replay",true,w.visit.dormant == saved_visit and w.piles.records.has(h.expected.pile.id) and h.boundaries.is_empty() and not r.door(first_east,"a-front").ok and start != _position(h))

## Opt-in point-query cost, outside ordinary frame measurements. Increase
## only distant definitions. No additional scene or content publication.
func _profile_presence(h, grid: Dictionary) -> void:
	var offset: Vector3 = h.core.world.spatial.translation
	var p := Vector3(63.9,0.91,-69.25)+offset
	var more := grid.duplicate(true)
	for i in 128:
		var x := 2+2*(i%16)
		var z := -5-2*floori(i/16.0)
		Areas._index_presence(more,{"site":"remote-"+str(i),"footprint":{"bounds":[x,z,x+1,z+1],"priority":0,"hidden":false}},"region")
	var view: Dictionary = _context(h)
	var cost := {}
	for label: String in ["empty","active","remote"]:
		var selected: Dictionary = {} if label == "empty" else grid if label == "active" else more
		var last := {}
		var start := Time.get_ticks_usec()
		for i in 256: last = Location.at(selected,p,offset)
		cost[label] = Time.get_ticks_usec()-start
		h.check("same point with "+label+" definitions","" if label == "empty" else WEST,last.town)
	var next := view.duplicate(true)
	var start := Time.get_ticks_usec()
	var delta := {}
	for i in 256: delta = Location.change(view,next,"movement",1)
	cost.unchanged = Time.get_ticks_usec()-start
	h.check("new coordinate sample without a boundary",{},delta)
	h.observations.presence_256_usec = cost

## Controlled occurrence subject on the real registered host. No spawn,
## demand, inventory grant or new controller for this policy probe.
func _coverage_probe(h, loaded: bool, preparing := false) -> void:
	var w: RefCounted = h.core.world
	var profile: Dictionary = h.core.timed_effects.model("detect-treasure").value.detector.duplicate(true)
	profile.range = 50
	var scoped := profile.duplicate(true)
	scoped.scope = "same-settlement"
	var origin := {"position":h.shell.placement.frame_position()}
	var candidate := {"position":Vector3(81,1,-56)+w.spatial.translation,"id":"probe","kind":"pile","treasure":true}
	var jobs: Array = w.residency._jobs.keys()
	var observed := preload("res://scripts/world/nearby_objects.gd")._filter(w,origin,w._ticket,[profile,scoped],[candidate,candidate])
	if preparing:
		h.check("requested subject coverage unavailable without demand",true,not observed.ok and observed.kind == "unavailable" and jobs == w.residency._jobs.keys())
		return
	h.check("active occurrence and duplicate identity "+str(loaded),true,observed.ok and observed.matches[0].size() == int(loaded) and observed.matches[1].size() == int(loaded) and jobs == w.residency._jobs.keys())

func _local_loss(h) -> void:
	var w: RefCounted = h.core.world
	var r: RefCounted = w.residency
	var result := await _complete(h,_teleport(h,WEST))
	await h.frames(5)
	h.check("only the source town is required",true,result.ok and w.playable(w._scope) and r.handle(WEST).ok and not r.handle(EAST).ok)
	if not h.result().ok: return
	delay = EAST
	var trip := _teleport(h,EAST)
	h.check("pending before local source loss",true,trip.get("kind") == "pending" and not pending.is_empty())
	if not h.result().ok: return
	var old: Dictionary = pending.back()
	var count: int = h.outcomes.size()
	# The host assignment is intact. Remove one required building body only.
	r._jobs[WEST].unit.bodies[0].collision_layer = 0
	h.check("lost source occurrence, intact host",true,w._assembly().registered(w._ticket) and not w.playable(w._scope))
	if not h.result().ok: return
	w.crossing.cancel(trip.ticket)
	await h.confirm_lost_source(false)
	if not h.result().ok: return
	old.callback.call(old.lease,true)
	old.callback.call(old.lease,false)
	h.check("one recovery, no callback after retirement",true,h.outcomes.size() == count+1 and h.outcomes.back().get("recovery",false) and not r.handle(EAST).ok)

func _lost(h) -> void:
	await h._lost_source()
	h.check("one terminal recovery outcome",true,h.outcomes.size() == 1 and h.outcomes[0].get("recovery",false))

func observe_session(h) -> void:
	super.observe_session(h)
	h.core.world.context_changed.connect(_context_change)
	h.core.world.scope_changed.connect(_reaction)
	h.core.world.discovery_entry.connect(_offer)

func finish(h) -> void:
	h.core.world.context_changed.disconnect(_context_change)
	h.core.world.scope_changed.disconnect(_reaction)
	h.core.world.discovery_entry.disconnect(_offer)
	h.observations.context_changes = changes
	h.observations.discovery_offers = offers
	super.finish(h)

func _context_change(change: Dictionary) -> void:
	var h = _host.get_ref()
	var w: RefCounted = h.core.world
	var pose: Vector3 = h.shell.placement.frame_position()
	var current: Dictionary = w.presence(w._scope)
	var expected := Routes.geography(w.spatial._route,pose,current.area,current.origin)
	h.check("first callback reads matching frame and MOVE pose",true,current == change.current and w.spatial.current(h.shell.placement) and expected.ok and expected.pixel == current.pixel and expected.offset == current.offset)
	h.check("monotone transition in this session",true,changes.is_empty() or changes.back().session != change.session or change.transition > changes.back().transition)
	changes.append({"session":change.session,"transition":change.transition,"from":change.previous.town,"to":current.town,"fields":change.fields,"cause":change.cause,"entrance":change.entrance,"ordered":change.reactions,"generation":current.generation})
	change.current.towns.clear()
	h.check("detached reentrant presence",current,w.presence(w._scope))

func _reaction(event: Dictionary) -> void:
	if event.scope == "towns": reactions.append([event.phase,event.id,event.transition])

func _offer(event: Dictionary) -> void:
	offers.append(event.site)

func _bounds_checks(h, a: Dictionary, b: Dictionary) -> void:
	var grid := {}
	var west := a.duplicate(true)
	var east := b.duplicate(true)
	west.footprint.bounds[2] = 64
	east.footprint.bounds[0] = 64
	for area: Dictionary in [west,east]: Areas._index_presence(grid,area,"region")
	var p := Vector3(64,0.91,-70)
	h.check("half-open exact shared edge",EAST,Location.at(grid,p,Vector3.ZERO).town)
	h.check("above and below shared edge",[WEST,EAST],[Location.at(grid,p-Vector3.RIGHT*0.0001,Vector3.ZERO).town,Location.at(grid,p+Vector3.RIGHT*0.0001,Vector3.ZERO).town])
	west.footprint.bounds[2] = 66
	for order: Array in [[east,west],[west,east]]:
		grid.clear()
		for area: Dictionary in order: Areas._index_presence(grid,area,"region")
		h.check("ambiguous single answer fails","ambiguous",Location.at(grid,p,Vector3.ZERO).get("kind"))
		west.footprint.priority = 1
		grid.clear()
		for area: Dictionary in order: Areas._index_presence(grid,area,"region")
		var resolved := Location.at(grid,p,Vector3.ZERO)
		h.check("all matches with explicit winner after reorder",true,resolved.overlap and resolved.towns == [EAST,WEST] and resolved.town == WEST)
		west.footprint.priority = 0
	grid.clear()
	west.areas.discovery = [61,-90,62,-55]
	Areas._index_presence(grid,west,"region")
	var before := Location.at(grid,Vector3(60.99,1,-70),Vector3.ZERO)
	var eligible := Location.at(grid,Vector3(61,1,-70),Vector3.ZERO)
	var after := Location.at(grid,Vector3(62,1,-70),Vector3.ZERO)
	h.check("optional discovery gates only the offer",true,before.town == WEST and before.eligible.is_empty() and eligible.town == WEST and eligible.eligible == [WEST] and after.town == WEST and after.eligible.is_empty())
	h.check("optional ambience ends separately from law",true,before.ambience == [WEST] and after.ambience.is_empty() and after.law == [WEST])
	for bounds: Array in [[NAN,0,1,1],[0,0,INF,1],[1,0,0,1],[0,0,0,1]]:
		var bad := a.duplicate(true)
		bad.erase("id")
		bad.erase("version")
		bad.footprint.bounds = bounds
		h.check("unsafe footprint rejected",true,Areas.validate(bad).contains("footprint"))
	h.check("missing pose distinct from empty","unavailable",Location.at({},Vector3(INF,0,0),Vector3.ZERO).kind)

func _press(h, code: Key) -> void:
	h.key(code,true)
	await h.frames(2)
	h.key(code,false)
	await h.frames(2)

func _status(h, expected: String, label: String) -> bool:
	var w: RefCounted = h.core.world
	var knowledge: Dictionary = w._state.knowledge.duplicate(true)
	var before := changes.size()
	await _press(h,KEY_H)
	var view: Control = h.shell.status_view
	var line: String = view.model.get("summary","").get_slice("\n",0)
	h.observations[label] = line
	h.check("actual H summary "+label,true,view.active() and line == "You are in "+expected+".")
	if not view.active(): return false
	if h.rendered: await h.capture(h.host,label)
	await _press(h,KEY_H)
	h.check("H advances to health "+label,true,view.active() and view._panels.size() == 2)
	await _press(h,KEY_H)
	h.check("H closes without entry or disclosure",true,not view.active() and knowledge == w._state.knowledge and before == changes.size())
	return h.result().ok

func _save_edge(h) -> bool:
	var w: RefCounted = h.core.world
	h.check("arch only, no live initialization",true,not changes.is_empty() and changes[0].cause == "door" and changes[0].entrance == h.doorway and h.boundaries.size() == 1)
	if not h.result().ok: return false
	var edge := await _complete(h,_teleport(h,Vector3(64,0.91,-69.25)))
	h.check("accepted edge has independent law but no town",true,edge.ok and _context(h).town.is_empty() and _context(h).law == [WEST])
	if not h.result().ok or not await _cast(h,"starter-detect-treasure"): return false
	await h.frames(32)
	var av: Node3D = h.shell.utility_presentation
	av.refresh()
	h.observations.edge_detector = {"diagnostics":av.diagnostics.duplicate(true),"subjects":av._subjects.duplicate(true),"point":_position(h)}
	h.check("one live pile on the ready neighbor",true,av._subjects.size() == 1 and av._subjects[0].kind == "pile" and av._subjects[0].id == h.expected.pile.id and av.markers.size() == 1)
	if not h.result().ok: return false
	h.expected.origin = Context.vector(_context(h).origin)
	h.expected.active = h.core.timed_effects._states[h.core.player_actor].keys()
	h.check("unrelated host visit still current",true,w._state.location == _context(h).site and w._state.visit.reset_due_after_departure)
	_sample_discovery(h)
	return h.result().ok

func _sample_discovery(h) -> void:
	var w: RefCounted = h.core.world
	var start := Time.get_ticks_usec()
	var view: Dictionary = w.status_context(w._scope)
	var first := Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	for i in 256: view = w.status_context(w._scope)
	var reads := Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	var revision: String = w.save_revision(w._scope)
	h.observations.discovery = {"status_first_us":first,"status_256_us":reads,"revision_us":Time.get_ticks_usec()-start,
		"notes":w._state.knowledge.map_records.size(),"region":view.get("location","")}
	h.observations.discovery.exact = w.discovery._exact.size()
	h.observations.discovery.defaults = w.discovery._exact.values().count(preload("res://scripts/world/discovery.gd").ExactSource.STARTING)
	h.observations.discovery.validator = h.core.items.definitions.timings.validators["geography.inputs"]
	var definitions: RefCounted = h.core.items.definitions
	var stock: Dictionary = definitions.query("readables.works","catalog","map-stock").record.value
	start = Time.get_ticks_usec()
	var sites: Array = definitions.point_query("geography.inputs",{"op":"map-sites","region":view.location}).sites
	var pool: Array = w.discovery.candidates(w._scope,sites,stock)
	h.observations.discovery.pool_us = Time.get_ticks_usec()-start
	h.observations.discovery.pool = [sites.size(),pool.size()]
	h.check("only actual published starting grants",11200+(GROWTH if h.stage == "origin-areas-known" else int(discoveries)),h.observations.discovery.defaults)
	h.check("public gap status and save revision",true,view.ok and view.location == _context(h).region and not revision.is_empty())

func _unknown(h) -> bool:
	var w: RefCounted = h.core.world
	h.observations.early_offers = offers.duplicate()
	return [WEST,EAST,HIDDEN,BASE+"#neighbor"].all(func(id): return w.discovery.site(w._scope,id).get("precision") == "none") and w._state.knowledge.discovery.buildings.is_empty() and w._state.knowledge.map_records.is_empty()

func new_character(h) -> bool:
	var w: RefCounted = h.core.world
	h.check("new profile gets only current defaults",true,w.discovery.exact(w._scope,BASE+"#new") and w.discovery.exact(w._scope,BASE+"#neighbor") and not w.discovery.exact(w._scope,BASE+"#archive") and not w.discovery.exact(w._scope,WEST))
	return h.result().ok

func _pile_scopes(h) -> void:
	var w: RefCounted = h.core.world
	var drops := preload("res://tests/outdoor_drop_cases.gd").new()
	drops.h = h
	drops._bind()
	var targets: Node = h.shell.interaction_targets
	var coins: Array = drops.entries("gold")
	h.check("adjacent scope setup",true,coins.size()==1 and coins[0].quantity>=3 and w.piles.records.has(h.expected.pile.id))
	if not h.result().ok: return
	var placed := {}
	for site: String in [WEST,EAST]:
		var landing := await _complete(h,_teleport(h,site))
		h.check("same pixel arrival "+site,true,landing.ok and _context(h).town==site)
		if not h.result().ok: return
		await h.frames(8)
		var pile := drops._drop_item(drops.entries("gold")[0])
		if not h.result().ok: return
		await h.frames(4)
		placed[site] = pile
		h.check("one usable local placement "+site,true,pile.exterior.town==site and targets.instances.has(pile.id))
		if not h.result().ok: return
		if site==WEST:
			var clock: Dictionary = h.core.items.outdoor._clocks[pile.id]
			var host: String = clock.site
			clock.site = EAST
			var denied := _teleport(h,EAST)
			clock.site = host
			h.check("unsafe retirement refused at source",true,not denied.ok and not w.crossing.busy() and targets.instances.has(pile.id) and _context(h).town==WEST)
			if not h.result().ok: return
	var west: Dictionary = placed[WEST]
	var east: Dictionary = placed[EAST]
	h.check("one retired and the other usable",true,west.exterior.point.pixel==east.exterior.point.pixel and not targets.instances.has(west.id) and w.piles.records.has(west.id) and not w.piles.supported(west) and w.piles.supported(east))
	if not h.result().ok: return
	var visit := preload("res://tests/ph_visit_checks.gd").new()
	if not await visit._take(h,east.id,h.core.items.collections._records(east.container)[0]): return
	var back := await _complete(h,_teleport(h,WEST))
	await h.frames(6)
	h.check("return restores only surviving pile",true,back.ok and targets.instances.has(west.id) and not w.piles.records.has(east.id) and w.piles.records[west.id]==west)
	if h.result().ok: await visit._take(h,west.id,h.core.items.collections._records(west.container)[0])

func _discover(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var d: RefCounted = w.discovery
	var scope: String = w._scope
	var hall := [WEST,WEST+"-layout","a","hall"]
	var twin := [EAST,EAST+"-layout","a","hall"]
	var records: Dictionary = w._state.knowledge
	var archive: Dictionary = d.site(scope,BASE+"#archive")
	if h.stage in ABSENT:
		if h.case_mode=="origin-areas-world":
			var id := JSON.stringify(ANNEX)
			h.check("retained without map or edit permission",true,d.building(scope,ANNEX).precision=="none" and d.edit_token(scope,ANNEX).is_empty() and records.discovery.assignments[id].value.name=="" and records.discovery.labels[id]=="Personal annex" and records.discovery.sites.has(ARCHIVE))
			if not h.result().ok: return
			var expiry := preload("res://tests/outdoor_drop_cases.gd").new()
			expiry.h = h
			expiry._bind()
			var deadline := int(records.discovery.sites[ARCHIVE].grants["source/brief"].until)
			for fault: String in ["identity","precision","deadline","orphan","duplicate","quest","layout"]:
				var bad: Dictionary = records.duplicate(true)
				var f: Dictionary = bad.discovery
				match fault:
					"identity": f.sites[ARCHIVE].identity.package = "copy"
					"precision": f.buildings[id].grants["source/brief"].precision = "all"
					"deadline": f.sites[ARCHIVE].grants["source/brief"].until = "01"
					"orphan": bad.map_records.clear()
					"duplicate": bad.map_records.append(bad.map_records.front())
					"quest": f.buildings[id].grants["source/brief"]["quest"] = true
					"layout": f.assignments[id].layout.local = WEST
				h.check("reject contradictory "+fault,false,preload("res://scripts/world/readables.gd").validate(w._assembly().registry,bad).ok)
			if not h.result().ok or not expiry._until(deadline): return
			h.check("only temporary grant expired while inactive",true,records.discovery.sites[ARCHIVE].grants.keys()==["source/standing"] and records.discovery.buildings[id].grants.keys()==["source/standing"])
			if not h.result().ok: return
		h.check("absent grant retained without new defaults",true,archive.get("precision")=="none" and not d.exact(scope,BASE+"#new") and not d.exact(scope,BASE+"#neighbor") and d.exact(scope,WEST) and not d.places(scope,"packs/classic#region-17").any(func(p): return p.id==BASE+"#archive"))
		if not h.result().ok: return
		h.expected.discovered = Reading.snapshot(h)
		h.expected.discovered.exact += 2 if h.case_mode=="origin-areas-world" else 1
		h.check("save while missing",true,await h._save("outside"))
		return
	var moved: bool = h.stage == "area-moved"
	h.observations.archive = archive
	h.check("starting mark follows stable identity",true,archive.get("name") == ("Moved Archive" if moved else "Archive") and int(archive.pixel[0]) == (111 if moved else 110))
	h.check("unseen neighbor stays hidden",true,d.site(scope,BASE+"#neighbor") == {"ok":true,"precision":"none"} and not d.exact(scope,BASE+"#new"))
	if not h.result().ok: return
	if h.stage in ["area-knowledge","area-moved","area-reactivate"]:
		var pins: Array = d.places(scope,"packs/classic#region-17").filter(func(p): return p.id==BASE+"#archive")
		h.check("effective public map position",true,pins.size()==1 and pins[0].pixel.x==(111 if moved else 110) and archive.precision=="exact")
		if h.stage=="area-reactivate":
			if h.case_mode=="origin-areas-world":
				var mark: Dictionary = d.building(scope,ANNEX)
				h.check("permanent label and empty literal return without expiry replay",true,mark.get("label")=="Personal annex" and mark.name=="" and d._due.is_empty() and records.discovery.sites[ARCHIVE].grants.keys()==["source/standing"] and not d.edit_token(scope,ANNEX).is_empty())
			return
		h.check("saved discovery never seeds or leaks to another hall",true,d.exact(scope,WEST) and d.exact(scope,EAST) and d.exact(scope,HIDDEN) and d.building(scope,hall).get("name") == "" and d.building(scope,twin).precision == "none")
		if not h.result().ok: return
		if moved:
			var maps: RefCounted = load("res://tests/map_cases.gd").new()
			if not await maps._open(h,KEY_M,"moved"): return
			var v: Control = h.shell.place_map
			var before: Array = maps._effects(h)
			var visible: Array = v.pins.filter(func(row): return row.id==ARCHIVE)
			h.check("one visible moved pin",true,v.sheet==17 and visible.size()==1 and visible[0].pixel==Vector2i(111,158))
			if not h.result().ok: return
			await maps.click(h,v.buttons.find)
			h.check("active Find",true,v.dialog.kind=="find" and v.dialog.editor.has_focus())
			if not h.result().ok: return
			v.dialog.editor.text = "Moved Archive"
			await maps.press(h,KEY_ENTER)
			if v.dialog.kind=="choices": await maps.press(h,KEY_ENTER)
			if not await maps._preview(h,v,ARCHIVE): return
			h.check("moved preview earns nothing",before,maps._effects(h))
			await maps._close(h,KEY_M)
			return
		var loaded := await _complete(h,_teleport(h,WEST))
		h.check("permanent building remembers the same return",true,loaded.ok and d.building(scope,hall).get("building") == hall and d.building(scope,twin).precision == "none" and records.map_records.size() == 1)
		if not h.result().ok: return
		var door := await _complete(h,_teleport(h,Vector3(64.25,0.91,-69.5)))
		h.check("return landing before real arch activation",true,door.ok)
		if not h.result().ok: return
		await h.frames(4)
		var prior: Dictionary = c.automap.memory.dungeon(w._state.location,w._state.traversal.dungeon).duplicate(true)
		h.check("departed PH retains its exploration without highlights",true,not prior.discovery.is_empty() and prior.highlights.is_empty())
		if not h.result().ok or not await h._cross("enter"): return
		returned(h)
		var live: Dictionary = c.automap.memory.current()
		h.check("compatible PH exploration survives the actual exit and return",true,live.visit != prior.visit and prior.discovery.keys().all(func(id): return live.discovery.get(id) == prior.discovery[id]))
		h.check("return preserves the same character, distinct grants and custody",true,w._state.knowledge == records and not c.items.inspect(scope,h.expected.map_item).ok and d.building(scope,hall).get("name") == "" and not d.exact(scope,BASE+"#neighbor"))
		if h.result().ok: h.check("original notebook entry inside PH",true,await Reading.new().notebook(h))
		return
	h.check("unseen seam with real carried map",true,_unknown(h) and c.items.inspect(scope,h.expected.map_item).ok and _position(h).x == 64.0)
	if not h.result().ok or not await _status(h,"Daggerfall","discovery-gap"): return
	d.entered(w.spatial,{"session":scope,"site":WEST,"transition":w.spatial._transition,"cause":"movement"})
	var blocked := await _complete(h,_teleport(h,Vector3(58.5,0.91,-63.6)))
	h.check("failed placement and copied offers give nothing",true,not blocked.ok and blocked.get("unplaceable",false) and _unknown(h))
	if not h.result().ok or not await _walk_to(h,KEY_A,WEST): return
	h.check("public town precedes offset discovery",true,_position(h).x > 63.5 and _unknown(h))
	if not h.result().ok or not await _status(h,"Twin Falls","discovery-before"): return
	h.key(KEY_A,true)
	for tick in 30:
		await h.frames(1)
		if _position(h).x < 63.45: break
	h.key(KEY_A,false)
	await h.frames(2)
	h.observations.first_discovery = [_position(h),offers.duplicate(),d.site(scope,WEST),d.site(scope,EAST)]
	h.check("walking earns only the first settlement",true,offers == [WEST] and d.exact(scope,WEST) and not d.exact(scope,EAST) and records.map_records.is_empty())
	if not h.result().ok or not await _walk_to(h,KEY_D,"") or not await _walk_to(h,KEY_D,EAST): return
	h.check("other town outside its disclosure rectangle",true,not d.exact(scope,EAST) and not d.exact(scope,HIDDEN))
	if not h.result().ok: return
	var r: RefCounted = w.residency
	# The text override inspects the matching hall in the *unknown* town.
	var inspected := WEST
	if h.stage == "area-discovery-loose":
		inspected = EAST
		twin = hall
		hall = [EAST,EAST+"-layout","a","hall"]
	var original: Dictionary = r.handle(inspected)
	var front: Dictionary = r.door(original,"a-front")
	h.check("live approach before teleport",true,front.ok)
	if not front.ok: return
	var approach: Vector3 = front.position-w.spatial.translation+front.normal*1.25
	approach.y = 0.91
	var near := await _complete(h,_teleport(h,approach))
	h.check("clear approach and two doors, one local identity",true,near.ok and w.containment(scope,original,"a-front").get("building") == hall and w.containment(scope,original,"a-back").get("building") == hall)
	if not h.result().ok: return
	await h.frames(4)
	original = r.handle(inspected)
	front = r.door(original,"a-front")
	h.check("current entrance after origin shift",true,front.ok)
	if not front.ok: return
	h.aim(front.position)
	await h.frames(3)
	var move: RefCounted = c.interactions
	var target: Dictionary = move.target().get("target",{})
	h.observations.entrance = target
	h.check("ordinary aim and reach before inspection",true,target.get("category") == "entrance" and target.site == inspected and target.id == "a-front" and move._current(target) and target.distance <= move.policy().record.value.info_reach.door and records.discovery.buildings.is_empty() and not d.exact(scope,EAST))
	if not h.result().ok: return
	if not await _inspect(h,target,hall,twin): return
	if h.stage == "area-discovery-loose":
		h.check("a building cannot disclose its parent",true,w.maps.context(scope).town=="" and d.edit_token(scope,hall).is_empty() and not w.maps.town(scope,EAST,"en",{}).ok)
		return
	var token: Dictionary = d.edit_token(scope,hall)
	var other := token.merged({"character":"foreign"},true)
	h.check("only the scoped hall on an exact site can be edited",true,not token.is_empty() and not d.edit(other,"set","Wrong hall").ok and d.edit_token(scope,twin).is_empty() and d.edit(token,"set","West hall").ok)
	if not h.result().ok: return
	var projected: Dictionary = w.maps.town(scope,WEST,"en",{})
	h.check("two doors and one named mark after the rebase",true,projected.ok and projected.marks.size()==1 and projected.marks.front().label=="West hall" and w.maps.context(scope).town==WEST)
	if not h.result().ok: return
	var east := await _complete(h,_teleport(h,EAST))
	await h.frames(5)
	h.check("general marker grants east and unloads west",true,east.ok and east.site == EAST and d.exact(scope,EAST) and not r.handle(WEST).ok and not d.exact(scope,HIDDEN))
	if not h.result().ok: return
	var remote: Dictionary = w.maps.town(scope,WEST,"en",{})
	var local_map: Dictionary = w.maps.town(scope,EAST,"en",{})
	h.check("same pixel direct town change, distinct halls",true,w.maps.context(scope).town==EAST and remote.ok and remote.marks.front().label=="West hall" and local_map.ok and local_map.marks.is_empty() and w.maps.marker(scope,WEST,remote.origin,Vector3.FORWARD).kind=="elsewhere" and w.maps.marker(scope,EAST,local_map.origin,Vector3.FORWARD).kind=="player")
	if not h.result().ok: return
	var back := await _complete(h,_teleport(h,approach))
	await h.frames(4)
	var replacement: Dictionary = r.door(r.handle(WEST),"a-front")
	h.check("new occurrence ready at return",true,back.ok and replacement.ok)
	if not h.result().ok: return
	h.aim(replacement.position)
	await h.frames(3)
	var fresh: Dictionary = move.target().get("target",{})
	h.check("replacement rejects old occurrence, detached request and hit",true,back.ok and fresh.get("site") == WEST and not r.door(original,"a-front").ok and not move._current(target) and not d.inspect(move,target).ok and move._activate({"ok":true,"target":target},"info").kind == "blocked")
	h.check("exact anonymous building survives unload and return",true,d.building(scope,hall).get("name") == "" and records.discovery.buildings.size() == 1 and records.map_records.is_empty())
	if not h.result().ok: return
	h.check("forgotten edit token and clear to explicit empty",true,not d.edit(token,"clear").ok and d.edit(d.edit_token(scope,hall),"clear").ok and d.building(scope,hall).label=="")
	var hidden := await _complete(h,_teleport(h,Vector3(64.5,0.91,-56)))
	h.check("hidden membership grants no disclosure",true,hidden.ok and _context(h).town == HIDDEN and not d.exact(scope,HIDDEN) and HIDDEN not in offers)
	if not h.result().ok or not await _status(h,"Daggerfall","discovery-hidden"): return
	if not await Reading.new().use_map(h,HIDDEN) or not await _status(h,"Twin Falls","discovery-known"): return
	var gap := await _complete(h,_teleport(h,Vector3(64,0.91,-69.25)))
	await h.frames(6)
	h.check("same gap, distinct current grants",true,gap.ok and _context(h).town == "" and records.discovery.sites.size() == 3 and records.discovery.buildings.size() == 1 and records.map_records.size() == 1)
	if not h.result().ok: return
	if h.case_mode=="origin-areas-world":
		var permits := preload("res://tests/map_mod_cases.gd").new()
		for source: String in GRANTS:
			h.check("real grants "+source,true,permits.grant(h,ARCHIVE,source) and permits.grant(h,ANNEX,source,false,BASE+"#dry"))
		h.check("building alone never authorizes a label",true,d.edit_token(scope,ANNEX).is_empty())
		h.check("independent parent disclosure",true,permits.grant(h,ANNEX[0],"standing"))
		if not h.result().ok: return
		h.check("personal label on an independent placed hall",true,d.edit(d.edit_token(scope,ANNEX),"set","Personal annex").ok)
		if not h.result().ok: return
	h.expected.discovered = Reading.snapshot(h)
	h.check("earned knowledge saved after departure",true,await h._save("outside"))

func _click_entrance(h) -> Dictionary:
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = h.host.controller.providers.view_composition.world_center()
		h.host.get_viewport().push_input(event)
		h.shell.deliver_input()
		await h.frames(2)
	return h.core.interactions.last_result.duplicate(true)

func _inspect(h, target: Dictionary, hall: Array, twin: Array) -> bool:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var d: RefCounted = w.discovery
	var hud: Control = h.shell.gameplay_hud
	var move: RefCounted = c.interactions
	var scope: String = w._scope
	var expected := "Local dwelling" if h.stage == "area-discovery-loose" else "Residence"
	await _press(h,KEY_2)
	var attempt := await _click_entrance(h)
	h.check("unavailable traversal cannot count",true,attempt.get("kind") == "blocked" and d.building(scope,hall).precision == "none")
	if not h.result().ok: return false
	await _press(h,KEY_3)
	await h.frames(135)
	h.check("Info is ready without a grant",true,move.mode == "info" and move.target().get("target",{}).get("id") == "a-front" and not d.inspect(move,target).ok and d.building(scope,hall).precision == "none")
	if not h.result().ok: return false
	var prior: Dictionary = c.randomness.snapshot().sources
	var submitted: int = hud.submitted
	var info := await _click_entrance(h)
	h.observations.info = {"outcome":info,"rows":hud.notices.rows(),"timer":hud.notices.timer,"policy":hud.notices.policy.duplicate(true)}
	h.check("deliberate inspection uses authorized HUD text",true,info.get("notice_key") == "building" and info.reason == expected and hud.submitted == submitted+1 and hud.notices.rows() == [expected] and hud.notices.timer > 0.5 and hud.notices.timer <= 1.0)
	var known: Dictionary = d.building(scope,hall)
	h.check("unnamed scoped building, no implication for its twin",true,known.get("name") == "" and known.building == hall and d.building(scope,twin).precision == "none" and not d.exact(scope,EAST))
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"discovery-info")
	known.building.clear()
	var previous: Dictionary = w._state.knowledge.duplicate(true)
	var prefs: RefCounted = h.host.controller.providers.presentation
	var locale: String = prefs.locale
	prefs.locale = "fr"
	for i in 16:
		d.site(scope,WEST)
		d.building(scope,hall)
		w.status_context(scope)
	h.shell.render()
	prefs.locale = locale
	var after: Dictionary = c.randomness.snapshot().sources
	var changed := []
	for key: String in prior:
		if prior[key] != after[key]: changed.append(key)
	h.observations.info_changed_sources = changed
	h.check("detached reads, language, render and Info draw no names",true,changed.is_empty() and previous == w._state.knowledge and d.building(scope,hall).building == hall)
	if not h.result().ok: return false
	await h.frames(128)
	h.check("notice expires without focus or modal capture",true,hud.notices.rows().is_empty() and h.shell.windows.top().is_empty() and move.mode == "info")
	return h.result().ok

func _walk_to(h, direction: Key, town: String) -> bool:
	h.key(direction,true)
	for tick in 55:
		await h.frames(1)
		if _context(h).town == town: break
	h.key(direction,false)
	await h.frames(2)
	h.check("walking selects "+town,true,_context(h).town == town and _context(h).pixel == [109,158] and h.boundaries.is_empty())
	return h.result().ok

func _read_edge(h) -> bool:
	var w: RefCounted = h.core.world
	var av: Node3D = h.shell.utility_presentation
	var target: Area3D = h.shell.interaction_targets.instances.get(h.expected.pile.id)
	var view := _context(h)
	var near: Dictionary = h.core.timed_effects.model("detect-treasure").value.detector.duplicate(true)
	var restricted := near.duplicate(true)
	restricted.scope = "same-settlement"
	var observed: Dictionary = w.nearby.detect(h.core.timed_effects.utility,w._scope,h.core.player_actor,[near,restricted])
	h.check("loaded seam and empty settlement scope",true,observed.ok and observed.matches[0].size() == 1 and observed.matches[1].is_empty())
	h.check("cold edge without replay",true,events.is_empty() and view.origin == Context.unpack(h.expected.origin) and view.law == [WEST] and _position(h).x == 64.0)
	h.check("same active contribution and rebuilt HUD",true,h.core.timed_effects._states.get(h.core.player_actor,{}).keys() == h.expected.active and av.markers.size() == 1 and av._subjects[0].id == h.expected.pile.id)
	if not h.result().ok: return false
	var direction: float = av.markers.values()[0].fraction
	h.check("north-facing pile ahead and right",true,direction > 0.65 and direction < 0.8)
	h.check("quarter turns centre and clamp",true,av.bearing(Vector3.RIGHT,Vector3.RIGHT) == 0.5 and av.bearing(Vector3.FORWARD,Vector3.LEFT) == 0 and av.bearing(Vector3.FORWARD,Vector3.RIGHT) == 1)
	if h.rendered: await h.capture(h.host,"edge-compass")
	if not await _status(h,"Daggerfall","status-gap"): return false
	if not await _walk_to(h,KEY_A,WEST): return false
	h.check("loose bound crossed before package bound",true,_position(h).x > 63.5 and _context(h).ambience.is_empty())
	if not await _status(h,"Twin Falls","status-west"): return false
	if not await _walk_to(h,KEY_D,"") or not await _walk_to(h,KEY_D,EAST): return false
	h.check("separate IDs and ordered discovery",true,offers == [WEST,EAST] and _context(h).law == [WEST] and w._state.location != EAST)
	if not await _status(h,"Twin Falls","status-east"): return false
	h.check("walking east centres the same pointer",true,av.markers.size() == 1 and absf(av.markers.values()[0].fraction-0.5) < 0.08)
	if not h.result().ok: return false
	var initial: Dictionary = av._binding
	var count := changes.size()
	var shifted := []
	var on_shift := func(event: Dictionary):
		var position: Vector3 = Context.unpack(w.piles.records[h.expected.pile.id].placement)+event.origin
		shifted.append(av._subjects.size() == 1 and av._subjects[0].id == h.expected.pile.id and av._subjects[0].position.distance_to(position) < 0.001 and not w.nearby.current(initial))
	w.origin_shifted.connect(on_shift)
	h.key(KEY_D,true)
	for i in 24:
		await h.frames(1)
		if not shifted.is_empty(): break
	h.key(KEY_D,false)
	w.origin_shifted.disconnect(on_shift)
	av.refresh()
	h.check("active pile translated once at shift callback",[true],shifted)
	h.check("one current indicator across a real origin shift",true,changes.size() == count and av.markers.size() == 1 and av._binding.get("frame") == w.spatial.generation() and av._binding.frame != initial.frame)
	if not h.result().ok: return false
	var old: Dictionary = av._binding
	var landing := await _complete(h,_teleport(h,Vector3(64.25,0.91,-69.5)))
	h.check("placement invalidates old observation",true,landing.ok and not w.nearby.current(old))
	if not h.result().ok: return false
	await h.frames(4)
	h.check("real pile ray after rebase",true,is_instance_valid(target) and await _aim(h,target))
	if not h.result().ok: return false
	h.check("single translation",true,av._subjects.size() == 1 and av._subjects[0].position.distance_to(Context.unpack(w.piles.records[h.expected.pile.id].placement)+w.spatial.translation) < 0.001)
	var rows: Array = h.core.items.collections._records(h.expected.pile.container)
	h.check("current nonempty pile",1,rows.size())
	if not h.result().ok: return false
	# Same Grab key and centre click as the arch, from the accepted eye.
	# Never place a synthetic eye inside the pile's reach.
	await h.activate_door(KEY_2)
	var ui: RefCounted = h.shell.inventory_view
	h.check("actual Grab on "+h.expected.pile.id,true,ui.active() and ui.context.has("remote"))
	if not h.result().ok:
		h.observations.activation = h.core.interactions.last_result
		return false
	var before: int = h.core.sensing._elapsed
	var taken: Dictionary = ui.activate(ui._capture(rows[0],ui.context.remote),int(rows[0].quantity))
	h.check("actual transfer from "+h.expected.pile.id,true,taken.ok)
	if not taken.ok:
		h.observations.transfer = taken
		return false
	av.refresh()
	h.check("last pickup clears indicator before timeout",true,h.core.sensing._elapsed == before and av.markers.is_empty() and av._subjects.is_empty() and av.diagnostics.is_empty())
	h.check("open inventory still holds the empty pile",true,w.piles.records.has(h.expected.pile.id) and h.core.items.collections.contents_summary(w._scope,h.expected.pile.container).count == 0)
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	ui.close()
	h.shell.render()
	await h.frames(3)
	h.check("closing inventory releases pile without rediscovery",true,not w.piles.records.has(h.expected.pile.id) and not is_instance_valid(target) and av.markers.is_empty())
	if h.rendered: await h.capture(h.host,"edge-empty")
	return h.result().ok

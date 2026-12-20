extends "res://tests/m2_entry_cases.gd"
## Real content selection, actual menu lock and point readers. No scene acceptance.
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Adapter = preload("res://scripts/data/dungeon_crossings.gd")
const Fixture = preload("res://tests/ph_crossing_mods.gd")
const SITE := "packs/classic#place-04310"
const DOMAIN := Routes.DOMAIN
const PH := DOMAIN+":packs/ph"
var stage := ""

func result() -> Dictionary:
	return super.result().merged({"fixture":"ph-arrival-data-v1","stage":stage},true)

func run(h: Control, fixture: Dictionary) -> Dictionary:
	if fixture.stage == "delayed":
		return await load("res://tests/ph_neighbor_crossing.gd").new().run(h,fixture)
	host = h
	shell = h.session_shell
	stage = fixture.stage
	var controller: RefCounted = h.controller
	var registry: RefCounted = controller.providers.definitions
	var routes := Routes.new(registry)
	var package := stage in ["installed","loose","invalid"]
	var count := 32 if stage == "growth" else 1 if stage in ["neighbors","invalid"] else 0
	if package: check("installed package enabled",true,Fixture.install(controller.mods,stage))
	if count: check("synthetic neighbors enabled",true,Fixture.install_neighbors(controller.mods,count,stage == "invalid"))
	if not checks.all(func(row): return row.actual == row.expected): return result()
	controller.select_folder(fixture.classic_source)
	var prepared: Dictionary = controller.prepared_content
	check("no route before actual publication",false,routes.resolve(SITE,"main-entrance","exit").ok)
	if stage == "invalid":
		check("malformed installed return prevents atomic publication",false,prepared.ok)
		check("no partial ticket",-1,registry.content_ticket())
		observations.issues = prepared.get("issues",[])
		var attributed: Array = observations.issues.filter(func(issue): return issue.get("record") == "arrival" and issue.get("provider",{}).get("provider") == Fixture.ID and issue.get("omittable",false))
		check("unrelated later loose patch cannot steal invalid field",1,attributed.size())
		var conflicts: Array = observations.issues.filter(func(issue): return issue.get("provider",{}).get("provider") == Fixture.NEIGHBOR)
		check("ambiguous arrival and static planes reject",true,conflicts.filter(func(issue): return issue.reason.begins_with("Ambiguous")).size() == 4)
		check("stale Start rejects before activation",true,conflicts.any(func(issue): return issue.source.ends_with("#link-0-east") and issue.record == "arrival"))
		check("stale payload rejects before activation",true,conflicts.any(func(issue): return issue.source.ends_with("#stale") and issue.record == "exit"))
		return result()
	check("full candidate valid",true,prepared.ok)
	if not prepared.ok:
		observations.issues = prepared.get("issues",[])
		return result()
	observations.validators = registry.timings.validators[DOMAIN]
	controller.continue_to_menu("run")
	host.render()
	shell.synchronize_startup()
	check("real title lock","main_menu",controller.route)
	review_locked(registry,count)
	return result()

func review_locked(registry: RefCounted, count: int) -> void:
	var routes := Routes.new(registry)
	var package := stage in ["installed","loose"]
	check("new preparation refused","locked",registry.preparation_gate().get("kind"))
	if registry.content_ticket() == -1: return
	var doorway := "woodland-gate" if package else "main-entrance"
	var outgoing := routes.resolve(SITE,doorway,"exit")
	check("named outbound",true,outgoing.ok)
	if not outgoing.ok: return
	var route: Dictionary = outgoing.route
	var incoming := routes.resolve(SITE,doorway,"enter")
	check("same exact inward route",true,route == incoming.get("route"))
	check("outward layout",route.exterior,outgoing.destination)
	check("inward layout",route.dungeon,incoming.get("destination"))
	check("unrecognized direction rejects",false,routes.resolve(SITE,doorway,"nearby").ok)
	check("missing door rejects",false,routes.resolve(SITE,"unknown","exit").ok)
	check("one physical PH binding only",true,[route] == routes.for_layout(route.exterior,"exterior"))
	check("same-pixel geography",true,Adapter.N.equal_input([109,158],route.pixel))
	var winner: Dictionary = registry.query(DOMAIN,"packs/ph","entrance").record
	check("preserved origin",true,str(winner.identity.package).begins_with("@shipped/"))
	if package:
		check("old door unavailable",false,routes.resolve(SITE,"main-entrance","exit").ok)
		check("named override",Fixture.ID,winner.fields.doorway.provider)
		check("linked marker","woodland-return",route.arrival)
		check("installed branch remains","The woodland gate is blocked.",route.blocked)
		check("independent field winner","@loose" if stage == "loose" else Fixture.ID,winner.fields.outside_offset.provider)
	check("drop retention",stage == "loose",route.retention.keep_abandoned_drops)
	var distance := 1.2 if stage == "loose" else 0.8 if package else 0.4
	check("resolved landing distance",true,absf(distance-Routes.Frame.vector(route.outside_offset).length()) < 0.00001)
	if count:
		var other := "packs/arrival.neighbor#site-0"
		var west := routes.resolve(other,"gate-0","enter")
		var east := routes.resolve(other,"gate-0-east","exit")
		check("other named doors",true,west.ok and east.ok)
		if not west.ok or not east.ok: return
		check("same pixel, distinct site",true,west.route.pixel == route.pixel and west.route.site != route.site)
		check("two surfaces on same dungeon",true,west.route.dungeon == east.route.dungeon and west.route.entrance.placement != east.route.entrance.placement and west.route.exit.placement != east.route.exit.placement)
		check("unrelated door cannot cross site",false,routes.resolve(SITE,"gate-0","exit").ok)
		check("side index stable",true,[west.route,east.route] == routes.for_layout(west.route.dungeon,"dungeon"))
		check("last neighbor",true,routes.resolve("packs/arrival.neighbor#site-"+str(count-1),"gate-"+str(count-1),"enter").ok)
	_geography(route)
	_rejections(registry)
	var changed: Dictionary = routes.resolve(SITE,doorway,"exit").route
	changed.entrance.plane = 9999
	check("returned copy is detached",true,route == routes.resolve(SITE,doorway,"exit").route)
	var started := Time.get_ticks_usec()
	var delivered := 0
	for i in 1024:
		var selected := routes.resolve(SITE,doorway,"exit")
		if selected.ok and selected.route.version == route.version and selected.destination == route.exterior: delivered += 1
	observations.lookup = {"usec":Time.get_ticks_usec()-started,"delivered":delivered,"bindings":1+2*count,"version":route.version,"destination":route.exterior}
	check("all point reads select same target",1024,delivered)

func _geography(route: Dictionary) -> void:
	var p := Vector3(65.125,0.91,-31.75)
	var delta := Vector3(22,4,11)
	var world := Routes.geography(route,p)
	check("continuous exterior",true,world.ok)
	if not world.ok: return
	check("subpixel east/south",true,absf(world.offset[0]-525.925)<0.00001 and absf(world.offset[1]-435.45)<0.00001)
	var shifted := Routes.geography(route,p+delta,"exterior",delta)
	check("origin does not change horizontal geography",world.offset,shifted.get("offset"))
	check("origin does not change height",true,absf(shifted.height-world.height)<0.00001)
	check("indoor movement keeps site anchor",Routes.geography(route,p,"dungeon"),Routes.geography(route,p+delta,"dungeon"))
	var restored := Routes.local_position(route,world,delta)
	check("subpixel restore in a new origin",true,restored.ok and restored.position.distance_to(p+delta)<0.00001)
	check("unknown frame unavailable",false,Routes.local_position(route,world.merged({"frame":"other"},true)).ok)
	check("outside bounded geometry unavailable",false,Routes.geography(route,Vector3(-0.1,0,-1)).ok)
	check("nonfinite local unavailable",false,Routes.geography(route,Vector3.INF).ok)

func _rejections(registry: RefCounted) -> void:
	# Reuse a detached projection containing the same selected dependencies as
	# the launch. Do not validate or mutate the active adapter's lookup table.
	var schema := Adapter.new()
	var resources := {PH:{"domain":DOMAIN,"path":"packs/ph","contributors":[],"winner":{},"records":{"entrance":registry.query(DOMAIN,"packs/ph","entrance").record}}}
	for domain: String in ["geography.inputs","layout.inputs"]:
		for target: String in schema.reference_targets(domain,resources):
			var path := target.get_slice("#",0)
			var id := target.get_slice("#",1)
			var key := domain+":"+path
			if not resources.has(key): resources[key] = {"records":{}}
			resources[key].records[id] = registry.query(domain,path,id).record
	var row: Dictionary = resources[PH].records.entrance
	var baseline: Dictionary = row.value.duplicate(true)
	check("projected refs",[],schema.validate_references(resources))
	for patch: Dictionary in [{"schema":"dungeon-crossing-v0"},{"outside_offset":[0,1,0]},{"retention":{"keep_abandoned_drops":1}},{"fade":{"first":1}},
		{"exit":baseline.exit.merged({"plane":-1},true)},{"entrance":baseline.entrance.merged({"occurrence":false},true)}]:
		check("malformed "+str(patch.keys()[0]),false,schema.validate_record("entrance",baseline.merged(patch,true)).is_empty())
	row.value.exit.guard.payload_sha256 = "0".repeat(64)
	check("stale payload rejects",true,not schema.validate_references(resources).is_empty())
	row.value = baseline.duplicate(true)
	row.value.entrance.occurrence.position[1] = 1
	check("changed occurrence rejects",true,not schema.validate_references(resources).is_empty())
	row.value = baseline.duplicate(true)
	row.value.entrance.record = "record-00009"
	check("mismatched return rejects",true,not schema.validate_references(resources).is_empty())
	row.value = baseline
	var marker := Adapter._start(resources["layout.inputs:packs/ph"].records["privateers-hold"].value.data,baseline.arrival)
	var digest: String = marker.guard.payload_sha256
	marker.guard.payload_sha256 = "0".repeat(64)
	check("stale Start guard rejects",true,not schema.validate_references(resources).is_empty())
	marker.guard.payload_sha256 = digest
	var exterior: Dictionary = resources["layout.inputs:packs/ph"].records.exterior.value.data.location_assembly
	exterior.doorways = {"links":[{"id":"house","exterior":baseline.entrance}]}
	check("shared building and dungeon plane rejects",true,not schema.validate_references(resources).is_empty())
	exterior.erase("doorways")
	resources[PH].records.other = row.duplicate(true)
	var conflicts := schema.validate_references(resources).map(func(issue): return issue.record)
	check("duplicate arrival and plane reject",true,conflicts.has("arrival") and conflicts.has("entrance"))
	resources["layout.inputs:packs/ph"].records.other = resources["layout.inputs:packs/ph"].records["privateers-hold"].duplicate(true)
	resources[PH].records.other.value.dungeon = "packs/ph#other"
	check("shared exterior cannot consume another dungeon's pending visit",true,schema.validate_references(resources).any(func(issue): return issue.record == "dungeon"))
	var bad := Fixture.envelope(DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"blocked":"This cannot survive."}},{"id":"entrance","value":{"arrival":""}}])
	var issue: Dictionary = registry.apply_contribution({PH:resources[PH]},JSON.stringify(bad).to_utf8_buffer(),{"provider":"negative","file":"invalid.json"})
	check("failed multi-row file rejects atomically",true,not issue.ok and registry.query(DOMAIN,"packs/ph","entrance").record.value.blocked != "This cannot survive.")

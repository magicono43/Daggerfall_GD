extends "res://tests/world_origin_cases.gd"
## Reuse the short stock approach, normal crossing, cumulative assertions
## and outdoor save. All definitions pass through installed/loose DATA.
const Areas = preload("res://scripts/data/exterior_areas.gd")
const BASE := "packs/hamlets"
const FLOOR := "packs/ph#exterior"
const WEST := BASE+"#west"
const EAST := BASE+"#east"
const ROCK := BASE+"#rock"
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
	if h.stage == "outside": return true
	var prior: String = h.stage
	if prior == "origin-changed": h.stage = "origin-areas"
	if prior == "origin-areas-edge": h.stage = "origin-edge"
	var active := super.install(h)
	h.stage = prior
	if not active: return false
	var mods: RefCounted = h.host.controller.mods
	var folder: String = mods.root.path_join("Mods/hamlets")
	var manifest := {"manifest_version":1,"id":"hamlets","version":"1.0.0","name":"Twin towns",
		"capabilities":["data.dungeon-crossing-v1","data.layout-inputs-v1","data.geography-inputs-v1"],
		"content":["sites.json","layouts.json","areas.json"]}
	var pair: Dictionary = preload("res://tests/location_doorway_cases.gd").new().authored_pair(self,[])
	var locations := []
	var layouts := [{"id":"hall","value":pair.block}]
	var areas := [{"id":"rock","value":_feature([58.5,1,-63.6])}]
	for key: String in ["west","east"]:
		var x := 49.0 if key == "west" else 81.0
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
		areas.append({"id":key,"value":town})
	if h.stage == "origin-areas-live":
		# Short, off-path live boxes around the same landing. Only
		# live dependencies change, never the player's movement course.
		for i in 16:
			var extra := _feature([65.2+0.24*(i%4),0.1,-69.1-0.24*floori(i/4.0)])
			extra.size = [0.15,0.2,0.15]
			areas.append({"id":"near-"+str(i),"value":extra})
	if h.stage == "origin-areas-smoke":
		var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json"))
		var dry: Dictionary = source.entries.filter(func(e): return e.id == "exterior")[0].value
		dry.data.location = WEST
		layouts.append({"id":"dry","value":dry})
		areas.append({"id":"dry-frame","value":{"schema":Areas.VERSION,"kind":"frame","host":BASE+"#dry",
			"tile_origin":[50,40],"site":WEST,"provenance":{"fixture":"independent dry layout"}}})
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
		manifest.content.append_array(["duplicate.json","unsafe.json","broken.json"])
		var bad_ids := [{"id":"repeat","value":_feature([14,1,-60])},{"id":"repeat","value":_feature([20,1,-60])}]
		if not Mods._put(folder.path_join("duplicate.json"),Mods.envelope(Mods.DOMAIN,BASE,"add",bad_ids)): return false
		if not Mods._put(folder.path_join("unsafe.json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",[{"id":"rock","value":{"size":[2,2,200]}}])): return false
		if not Mods._put(folder.path_join("broken.json"),Mods.envelope(Mods.DOMAIN,BASE,"patch",[{"id":"west","value":{"layout":BASE+"#absent"}}])): return false
	if not Mods._put(folder.path_join("mod.json"),manifest) or not Mods._enable(mods,"hamlets"): return false
	var replacement := [_marker("square",50,-56),_marker("bridge",51,-56)]
	if prior == "origin-changed": replacement[0].position[0] = 52
	var patch := [{"id":"west","value":{"markers":replacement}}]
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

func recover(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var expected := {"broken.json":"layout","unsafe.json":"size","duplicate.json":""}
	h.observations.rejected = []
	for step in 3:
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
	return h.result().ok

func publication(h) -> bool:
	var registry: RefCounted = h.host.controller.providers.definitions
	var sites: Dictionary = registry.point_query("geography.inputs",{"op":"sites","pixel":[109,158]})
	h.check("multiple same-pixel identities, no feature membership",true,sites.ok and sites.ambiguous and WEST in sites.sites and EAST in sites.sites and ROCK not in sites.sites)
	var a: Dictionary = registry.point_query(Mods.DOMAIN,{"host":FLOOR,"op":"area","site":WEST})
	var b: Dictionary = registry.point_query(Mods.DOMAIN,{"host":FLOOR,"op":"area","site":EAST})
	h.check("both scoped sites",true,a.ok and b.ok and a.area.id == WEST and b.area.id == EAST)
	if not h.result().ok: return false
	h.check("unrelated entrance unchanged",81.0,b.area.markers[0].position[0])
	h.check("selected loose marker",52.0 if h.stage == "origin-changed" else 50.0,a.area.markers[0].position[0])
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
	return h.result().ok and h.stage not in ["origin-areas-review","origin-areas-growth"]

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
	var stage: Dictionary = w.spatial.prepare(anchors[0],"exterior",Vector3(63,0.91,-68))
	h.check("standalone placement resolves independently",true,stage.ok and stage.resolved.point.pixel == [109,158])
	if stage.ok:
		var saved := {"layout":id,"location":WEST,"geography":stage.resolved.point,"spatial":{"frame":Routes.FRAME,"translation":[0,0,0],
			"site_region":anchors[0].site_region,"region":stage.resolved.region,"anchor":Routes.geography(anchors[0],Vector3.ZERO,"dungeon"),"coverage":anchors[0].coverage}}
		h.check("standalone native compatibility",true,w._validate_spatial(saved,false).ok)
		saved.spatial.coverage = "stale"
		h.check("standalone changed assignment rejected",false,w._validate_spatial(saved,false).ok)
	loc.cancel(ticket)
	h.core.finish_crossing(w.crossing,operation)
	h.check("no assignment or control loss after preparation",true,w.playable(w._scope) and not loc.registered(ticket))

func play(h) -> void:
	if h.stage == "origin-areas-edge":
		delay = ROCK
		await _edge(h)
		if h.result().ok and _live(h):
			h.check("same-step activation survives combined shift",true,h.core.world.residency.handle(ROCK).ok and events[4].tick == h.observations.combined_tick)
		return
	delay = ROCK
	await super.play(h)
	if not h.result().ok or not _live(h): return
	h.expected.origin = Context.vector(_context(h).origin)
	if h.stage == "origin-areas-smoke":
		await _standalone(h)
		return
	if h.stage == "origin-areas-live":
		var count := 0
		for i in 16: count += int(h.core.world.residency.handle(BASE+"#near-"+str(i)).ok)
		h.observations.live_features = count
		h.check("all near features live",16,count)
		return
	if not await h._save("outside"): return
	h.check("exterior writer with two live towns",true,h.expected.has("outside"))

func reader(h) -> bool:
	if not _live(h): return false
	if h.stage.begins_with("area-"):
		if h.stage == "area-routes": await _routes(h)
		elif h.stage == "area-loss": await _lost(h)
		elif h.stage == "area-local-loss": await _local_loss(h)
		else: await _seam(h)
		return h.stage == "area-play" and h.result().ok
	return await super.reader(h)

func review_outdoors(h) -> void:
	# Loaded only by the rendered disposable reader. Keep the ordinary
	# gameplay loop and input devices in control for a short human check.
	await _look_out(h)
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
	var x: RefCounted = w.crossing
	var start := _position(h)
	var saved_visit: Dictionary = w.visit.dormant.duplicate(true)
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
	h.check("no added travel time",now,c.calendar.query().timestamp)
	if not h.result().ok: return
	var before := _position(h)
	var blocked := await _complete(h,_teleport(h,Vector3(58.5,0.91,-63.6)))
	h.check("specific obstruction retains exact source",true,not blocked.ok and blocked.get("unplaceable",false) and before == _position(h))
	h.check("absent general site explicitly refused",false,_teleport(h,BASE+"#absent").ok)
	var anchor := await _recall(h,"anchor")
	h.check("real paid Recall anchor",true,anchor.ok and c.recall.current_anchor().has("position"))
	if not h.result().ok: return
	var recorded: Dictionary = c.recall.current_anchor()
	var landing := await _complete(h,_teleport(h,WEST))
	h.check("effective overridden default",true,landing.ok and landing.marker == "square" and landing.backup == 0 and _position(h).distance_to(Vector3(50,0.91,-56)) < 0.002)
	if not h.result().ok: return
	await h.frames(5)
	h.check("retired other town and stale live entrance",true,not r.handle(EAST).ok and not r.door(first_east,"a-front").ok and r.handle(WEST).ok)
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
	var old := _teleport(h,EAST)
	h.check("unready area admitted under exclusive hold",true,old.get("kind") == "pending" and not pending.is_empty() and c.gates.blocked("save") and not _teleport(h,WEST).ok)
	if not h.result().ok: return
	h.check("west still usable during east construction",true,r.door(r.handle(WEST),"a-front").ok and not r.handle(EAST).ok)
	var obsolete: Dictionary = pending.back()
	var event_count: int = h.outcomes.size()
	before = _position(h)
	h.check("cancellation preserves original source",true,x.cancel(old.ticket) and not x.busy() and c.gates.simulation() and before == _position(h))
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
	delay = ""
	current.callback.call(current.lease,true)
	current.callback.call(current.lease,true)
	var destination := await _complete(h,fresh)
	h.check("only B commits to its own unchanged marker",true,destination.ok and destination.site == EAST and event_count+2 == h.outcomes.size() and _position(h).distance_to(Vector3(81,0.91,-56)) < 0.05)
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

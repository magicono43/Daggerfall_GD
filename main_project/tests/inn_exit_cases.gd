extends "res://tests/town_pace_cases.gd"
## Two real door activations per visit, starting from the settled writer.
const STREET := SITE_ID+"/placement-00005"
const DOOR := "rmb-00005-0001-record-00104-11"
const Routes = preload("res://scripts/world/building_routes.gd")
const ExitProbe = preload("res://tests/inn_exit_probe.gd")
const Grove = preload("res://tests/town_foliage_probe.gd")
var visual := false
var timing := false
var label := ""
var reference := {}
var return_id := ""
var approach := Vector3.ZERO
var modded := false

# Separate owner progress and draw stalls during the first covered load.
# Record through the settled street so deferring work cannot hide a cost.
class RestoreProbe:
	var began := 0
	var core: RefCounted
	var rows := []
	var counters := {}
	var tree: SceneTree

	func begin(h) -> void:
		core = h.core
		core.state_changed.connect(_stage)
		tree = h.host.get_tree()
		for key: String in ClassDB.class_get_integer_constant_list("Performance"):
			if key.begins_with("PIPELINE_COMPILATIONS_"):
				counters[key.trim_prefix("PIPELINE_COMPILATIONS_")] = ClassDB.class_get_integer_constant("Performance",key)
		began = Time.get_ticks_usec()
		tree.process_frame.connect(_process_start)
		RenderingServer.frame_pre_draw.connect(_pre)
		RenderingServer.frame_post_draw.connect(_post)
		_sample("begin")

	func _stage(_previous, _state, reason) -> void:
		_sample(reason)

	func _process_start() -> void: _sample("process")
	func _pre() -> void: _sample("pre")
	func _post() -> void: _sample("post")

	func _sample(tag: String) -> void:
		if rows.size()>=3600: return
		var phase: Dictionary = core._operation.get("reconstruction_progress",{})
		var row := [Time.get_ticks_usec()-began,tag,core.snapshot().phase,phase.get("participant",""),
			Engine.get_physics_frames(),Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]
		for monitor: int in counters.values(): row.append(Performance.get_monitor(monitor))
		rows.append(row)

	func finish() -> Dictionary:
		core.state_changed.disconnect(_stage)
		tree.process_frame.disconnect(_process_start)
		RenderingServer.frame_pre_draw.disconnect(_pre)
		RenderingServer.frame_post_draw.disconnect(_post)
		return {"counters":counters.keys(),"rows":rows,"elapsed_us":Time.get_ticks_usec()-began}

func inn(h) -> void:
	mode = variant(h)
	modded = mode in ["inn-invalid","inn-loose"]
	visual = h.rendered and mode in ["inn-visual","inn-day"]
	timing = mode!="inn-plain"
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(h.sandbox.path_join("settled.json")))
	h.observations.inn = logbook
	h.observations.placements = []
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	logbook.validator_us = h.host.controller.providers.definitions.timings.validators.get("av.world-presentation")
	if mode=="inn-room":
		await _restore_room(h)
		return
	var restore: RestoreProbe
	if h.rendered and mode in ["inn","inn-title"]:
		# Keep the immediate route comparable to Q and AE. Separately let
		# the title draw before selecting Load as a player normally would.
		if mode=="inn-title": await h.frames(120)
		restore = RestoreProbe.new()
		restore.begin(h)
	var start := Time.get_ticks_usec()
	await h.load_slot(saved.slot)
	logbook.load_us = Time.get_ticks_usec()-start
	if restore: restore._sample("loaded")
	h.player = c.saves.current_character()
	h.check("restored registered street",true,w.outdoors() and w.playable(w._scope) and w.residency.ready(_position(h)) and not c.travel.active())
	if not h.result().ok:
		if restore: logbook.restore = restore.finish()
		return
	h.check("no trip replay",true,h.player==saved.slot.character and Travel.funds(c)==saved.funds and abs(c.calendar.query().timestamp-saved.time)<60000 and str(_position(h))==saved.point)
	if h.shell.windows.top().get("window")=="pause": await h.resume_play()
	if h.rendered and h.shell._focus_hold!=0: h.shell.focus_changed(true)
	var settled: bool = await _stable(h,"restore")
	if restore:
		logbook.restore = restore.finish()
		h.check("complete restore probe",true,logbook.restore.rows.size()<3600 and logbook.restore.elapsed_us>=logbook.load_us)
	if not settled: return
	logbook.environment = [RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_current_rendering_method(),h.host.get_window().size,h.shell.view_camera.get_viewport().size,
		Engine.max_fps,DisplayServer.window_get_vsync_mode(),Engine.physics_ticks_per_second,mode]
	h.check("restored winter inn",true,w.residency._jobs.size()==9 and _lamps(h)==[37,37] and w.residency._jobs[STREET].unit.doors.has(DOOR))
	if not h.result().ok: return
	if mode=="inn-day":
		if not timer._advance(h,43200000,"noon"): return
		await h.frames(90)
	var unit: RefCounted = w.residency._jobs[STREET].unit
	return_id = unit.doors[DOOR].return_id
	var link: Dictionary = unit.doors[return_id].link
	var outward: Vector3 = link.outside_forward
	var point: Vector3 = unit.root.global_position+link.outside_position-w.spatial.translation
	approach = _position(h)
	unit = null
	logbook.route = [DOOR,return_id,point,outward,approach,c.calendar.query(),c.climate.view.duplicate(true)]
	if not await terrain._place(h,point.x,point.z,rad_to_deg(atan2(outward.x,-outward.z))) or not await _stable(h,"reference"): return
	reference = _camera(h)
	logbook.reference = reference
	await _settled(h,"before")
	if not h.result().ok: return
	if mode=="inn-air":
		await preload("res://tests/exterior_atmosphere_probe.gd").weather(h,self)
		var bindings := _retiring(h)
		await h.return_title()
		await h.frames(5)
		_retired(h,bindings)
		return
	if visual:
		await preload("res://tests/exterior_atmosphere_probe.gd").inspect(h,self)
		if not h.result().ok: return
	if h.rendered and mode in ["inn","inn-title","inn-visual","inn-loose","inn-invalid"]:
		await _canopy(h)
		if not h.result().ok: return
	if timing and not visual:
		probe = ExitProbe.new()
		probe.begin(h,"control",false)
		await h.frames(120)
		logbook.control = probe.finish()
		probe = null
	for visit in ["hold","prompt"]:
		label = visit
		if not await _enter_inn(h): return
		if mode=="inn-failure" and not await _interrupt(h): return
		if not await _leave_inn(h): return
		if mode=="inn-failure": break
	if modded and h.rendered: await _mod_views(h)
	var old := _retiring(h)
	await h.return_title()
	await h.frames(5)
	_retired(h,old)

func _canopy(h) -> void:
	var yaw: float = h.shell.view.facing.x
	var view: Camera3D = h.shell.view_camera
	var lighting: Node = h.core.provider._lighting
	var uploads: int = lighting.classic_sky.uploads
	logbook.canopy = {}
	for side in ["away","toward"]:
		await Turn.new()._turn(h,yaw+180 if side=="away" else yaw,0)
		var block := {"pose":_camera(h),"landscape":_landscape(h)}
		if visual:
			await _picture(h,side)
		else:
			block.sample = await Sampler.measure(view.get_viewport())
			h.check(side+" fresh timing",true,block.sample.ok)
		logbook.canopy[side] = block
	logbook.sky_upload_delta = lighting.classic_sky.uploads-uploads

func _camera(h) -> Dictionary:
	var camera: Camera3D = h.shell.view_camera
	return {"position":_position(h),"eye":camera.global_position-h.core.world.spatial.translation,
		"facing":h.shell.view.facing,"fov":camera.fov,"basis":camera.global_basis}

func _restore_room(h) -> void:
	var w: RefCounted = h.core.world
	var room: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(h.sandbox.path_join("room.json")))
	await h.load_slot(room.slot)
	h.player = h.core.saves.current_character()
	return_id = room.return_id
	h.check("restore occupied room without replay",true,w.playable(w._scope) and w._state.area.kind=="building" and w._state.area.return_id==return_id and w.residency._window==null and abs(h.core.calendar.query().timestamp-room.time)<60000 and Travel.funds(h.core)==room.funds and not h.core.travel.active())
	if not h.result().ok: return
	if h.shell.windows.top().get("window")=="pause": await h.resume_play()
	await use._press(h,KEY_2)
	label = "restored"
	if not await _leave_inn(h): return
	var old := _retiring(h)
	await h.return_title()
	await h.frames(5)
	_retired(h,old)

func _interrupt(h) -> bool:
	var w: RefCounted = h.core.world
	var op: RefCounted = w.crossing
	var slot: Dictionary = await h.save_named("Occupied Arkhope")
	if not h.result().ok: return false
	h.write(h.sandbox.path_join("room.json"),JSON.stringify({"slot":slot,"return_id":return_id,"time":h.core.calendar.query().timestamp,"funds":Travel.funds(h.core)}))
	await h.resume_play()
	var link: Dictionary = w._assembly().building_link(w._ticket,return_id)
	h.aim(link.exit.position)
	await h.frames(6)
	var root: Node = w._assembly()._live
	var knowledge: Dictionary = w._state.knowledge.duplicate(true)
	var visit: Dictionary = w._state.visit.duplicate(true)
	var boundaries: int = h.boundaries.size()
	var old: Callable = op.observer
	var stale := {}
	for fault in ["cancel","refuse"]:
		var count: int = h.outcomes.size()
		var refs := []
		var capture := {}
		op.observer = func(stage: String, usec: int):
			old.call(stage,usec)
			if stage=="placement":
				var r: RefCounted = op._work.areas
				refs.append(weakref(r._window))
				for view in r._patch_scenery.values(): refs.append(weakref(view))
				if not stale.is_empty(): op.complete(stale,{"ok":false,"reason":"stale callback"})
				capture.lease = op._work.lease.duplicate(true)
				if fault=="cancel": op.invalidate(capture.lease,true)
			elif stage=="join" and fault=="refuse":
				op._work.areas._jobs[STREET].unit.bodies[0].collision_layer = 0
		await use._click_entrance(h)
		for i in 500:
			if not op.busy() or op.phase()=="recovery": break
			await h.frames(1)
		op.observer = old
		stale = capture.get("lease",{})
		op.complete(stale,{"ok":false,"reason":"late callback"})
		await h.frames(5)
		var result: Dictionary = h.outcomes.back()
		logbook[fault] = [refs.size(),result]
		h.check(fault+" rejected once",true,h.outcomes.size()==count+1 and not result.ok and not op.busy() and result.reason.contains("cancelled" if fault=="cancel" else "Live collision registration failed"))
		h.check(fault+" rollback",true,w._assembly()._live==root and w.playable(w._scope) and h.core.gates.gameplay_input() and not h.core.gates.blocked("save") and w._state.visit==visit and w._state.knowledge==knowledge and boundaries==h.boundaries.size())
		h.check(fault+" abandoned previews",true,refs.size()>1 and w.residency._window==null)
		_retired(h,refs)
		if not h.result().ok: return false
	return true

func _retiring(h) -> Array:
	var r: RefCounted = h.core.world.residency
	var refs := [weakref(r._window),weakref(r._window.coverage.active[PIXEL].art.trees[12].material)]
	for job: Dictionary in r._jobs.values(): refs.append(weakref(job.unit.root))
	return refs

func _retired(h, refs: Array) -> void:
	h.check("prior window, trees and streets released",true,refs.all(func(ref): return ref.get_ref()==null))
	h.check("no street lamps",true,_lamps(h)==[0,0] and h.core.climate.lamps_changed.get_connections().all(func(link):return not link.callable.get_object() is OmniLight3D))

func _enter_inn(h) -> bool:
	var w: RefCounted = h.core.world
	if not await terrain._place(h,approach.x,approach.z,-90): return false
	var job: Dictionary = w.residency._jobs[STREET]
	h.aim(job.unit.root.global_position+job.unit.doors[DOOR].link.exterior.position)
	job = {}
	await h.frames(6)
	await use._press(h,KEY_3)
	var target: Dictionary = h.core.interactions.target().get("target",{})
	h.check(label+" door",DOOR,target.get("id",""))
	if not h.result().ok: return false
	var access := Routes.status(w,target)
	var info := await use._click_entrance(h)
	logbook[label+"_info"] = [info,access.get("allowed"),access.get("hour"),_camera(h)]
	h.check("open and identified",true,access.ok and access.allowed and info.kind=="handled" and info.reason.contains("Devil's Barbarian") and not w.crossing.busy())
	if not h.result().ok: return false
	await use._press(h,KEY_2)
	var old := _retiring(h)
	if not await _trip(h,use,"building",false,_window_sample if timing else Callable()): return false
	await h.frames(9)
	_retired(h,old)
	logbook[label+"_room"] = [w._state.area,_camera(h),_resources(h)]
	h.check("paired room",true,w._state.area.return_id==return_id and w._state.area.entrance==DOOR and w.residency._window==null and w.residency._jobs.is_empty())
	return h.result().ok

func _leave_inn(h) -> bool:
	var w: RefCounted = h.core.world
	var link: Dictionary = w._assembly().building_link(w._ticket,return_id)
	h.aim(link.exit.position)
	await h.frames(6)
	var target: Dictionary = h.core.interactions.target().get("target",{})
	h.check("paired exit",true,target.get("id")==return_id and Routes.select(w,target).ok and h.core.interactions.crossing_ready())
	if not h.result().ok: return false
	if not await _trip(h,use,"exterior",false,_window_sample if timing else Callable()): return false
	h.check("correct registered return",true,h.outcomes.back().doorway==return_id and w.presence(w._scope).town==SITE_ID and w.residency.ready(_position(h)) and w.residency._usable(STREET))
	h.check("known inn",true,w._state.knowledge.discovery.buildings.has(JSON.stringify([SITE_ID,SITE_ID,"placement-00005","building-0001"])))
	if not timing: await h.frames(360)
	if not await _stable(h,label): return false
	await _settled(h,label)
	if not h.result().ok: return false
	if timing:
		probe = ExitProbe.new()
		probe.begin(h,label+"-walk",false)
	await Turn.new()._turn(h,-148.3,1.2)
	var start := _position(h)
	h.key(KEY_W,true)
	await h.frames(32)
	h.key(KEY_W,false)
	await h.frames(15)
	if timing:
		logbook[label+"_walk"] = probe.finish()
		probe = null
	h.check("ordinary turn and walk",true,start.distance_to(_position(h))>0.1 and not w.residency.waiting())
	return h.result().ok

func _window_sample(h, stage: String) -> void:
	if stage=="click":
		probe = ExitProbe.new()
		probe.begin(h,label,visual and not h.core.world.outdoors())
		return
	var outside: bool = h.core.world.outdoors()
	if outside and h.core.gates.gameplay_input():
		var pose := _camera(h)
		logbook[label+"_exit"] = [pose,h.core.climate.view.duplicate(true)]
		if label=="prompt" and not visual:
			probe.origin = _position(h)
			probe.stamp("W")
			h.key(KEY_W,true)
			await h.frames(30)
			h.key(KEY_W,false)
		await h.frames(360)
	var tag := label+("_outside" if outside else "_inside")
	logbook[tag] = probe.finish()
	probe = null
	if not outside: return
	var first: Dictionary = logbook[tag].first
	var exit: Dictionary = logbook[label+"_exit"][0]
	h.check("outward corrected pose",true,exit.position.distance_to(Vector3(6423.3,156.935,5688.625))<0.002 and exit.eye.distance_to(Vector3(6423.3,157.635,5688.625))<0.002 and exit.facing.distance_to(Vector2(90,0))<0.01 and exit.fov==75)
	h.check("landing and distant canopy before fade",true,first.registered==1 and first.decorated==1 and first.cells==1 and STREET not in first.patches and SITE_ID+"/placement-00009" in first.patches and SITE_ID+"/placement-00006" in first.patches)
	h.check("all seasonal bindings on reparent",true,first.views==first.registered+first.patches.size()+1 and first.season=="winter" and first.weather=="Overcast")
	var marks: Dictionary = logbook[tag].marks
	h.check("control and detail",true,marks.has("control") and marks.has("detail") and not logbook[tag].ticks.any(func(row): return row[6]))
	if label=="prompt" and not visual: h.check("W accepted and moved",true,marks.has("input") and marks.has("moved"))
	if h.rendered: h.check("fade draws",true,marks.has_all(["black","exposed","mid","full"]))

func _resources(h) -> Array:
	var w: RefCounted = h.core.world
	return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),
		w.residency._jobs.size(),_lamps(h),h.core.climate.lamps_changed.get_connections().size(),
		h.shell.dungeon_assembly.street_thread.count(),h.core.civilians.actors.size()]

func _settled(h, tag: String) -> void:
	var c: RefCounted = h.core
	var r: RefCounted = c.world.residency
	var bank: Dictionary = r._window.coverage.active[PIXEL].art
	var art: RefCounted = r._jobs[STREET].unit.root.get_meta("exterior_art")
	h.check(tag+" live views only",true,r._patch_scenery.is_empty() and r._window.coverage._views.size()==10 and h.shell.dungeon_assembly.street_thread.count()==0)
	h.check(tag+" street population",24 if mode=="inn-day" else 0,c.civilians.actors.size())
	logbook[tag+"_settled"] = [_camera(h),_resources(h),c.climate.view.duplicate(true),c.calendar.query(),r._jobs.keys(),bank.selection,art.selection]
	h.check(tag+" winter street",true,r._jobs.size()==9 and _lamps(h)==[37,0 if mode=="inn-day" else 37] and bank.selection.nature==505 and art.selection.nature==505 and c.climate.view.season=="winter")
	if modded:
		Grove.street(h,"snapshot-boards-invalid" if mode=="inn-invalid" else "snapshot-boards")
		var material: ShaderMaterial = bank.trees[12].material
		h.check(tag+" generated lighting",mode=="inn-loose",material.shader.code.contains("unshaded"))
		h.check(tag+" generated tint",true,material.get_shader_parameter("tint").is_equal_approx(Color(0.3,1,0.3)))
		logbook[tag+"_art"] = h.observations.street_art
	if visual:
		if tag!="before":
			var roots := {}
			for id in r._jobs: roots[id] = r._jobs[id].unit.root
			var final := ExitProbe.anchors(roots,c.world.spatial.translation)
			var initial: Dictionary = logbook[tag+"_outside"].first.anchors
			var matched := 0
			for id in initial:
				if final.has(id) and initial[id][0].distance_to(final[id][0])<0.002 and initial[id][1]==final[id][1]: matched += 1
			h.check(tag+" patch IDs, poses and profiles",initial.size(),matched)
		await RenderingServer.frame_post_draw
		var image: Image = h.shell.view_camera.get_viewport().get_texture().get_image()
		h.check(tag+" world",OK,image.save_png(h.sandbox.path_join(tag+".png")))
		h._read_frame(tag+"-screen")
		if tag=="before":
			# MOVE candidate 1 rests 5.7 cm above walking support until the
			# first ungated ticks. Match its eye for a second reference.
			var camera: Camera3D = h.shell.view_camera
			camera.v_offset = 156.935-_position(h).y
			await _picture(h,"landing")
			camera.v_offset = 0
		await _witness(h,tag)

func _picture(h, tag: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = h.shell.view_camera.get_viewport().get_texture().get_image()
	h.check(tag+" image",OK,image.save_png(h.sandbox.path_join(tag+".png")))

# Isolate individual profile batches after the last walk. A new camera
# observes the live world without moving the player or affecting timing.
func _mod_views(h) -> void:
	var w: RefCounted = h.core.world
	var r: RefCounted = w.residency
	var surface: RefCounted = r._window.coverage.active[PIXEL]
	var town: RefCounted = r._jobs[SITE_ID+"/placement-00009"].unit.root.get_meta("exterior_art")
	var targets := {}
	for group in town.scenery:
		if group.view._batches.has(Grove.PROFILE): targets.town = group.view._batches[Grove.PROFILE].node
	for batch in surface.scenery.get_children():
		if batch.multimesh.mesh==surface.art.trees[12]: targets.generated = batch
	h.check("two live profile witnesses",2,targets.size())
	var camera := Camera3D.new()
	h.shell.view_camera.get_parent().add_child(camera)
	camera.make_current()
	for key in targets:
		var node: MultiMeshInstance3D = targets[key]
		h.check(key+" lighting",mode=="inn-loose",node.multimesh.mesh.material.shader.code.contains("unshaded"))
		var desired := Vector3(6496,155.95,5600) if key=="town" else Vector3(6643.2,157.336,5875.2)
		var best := Vector3.INF
		for i in node.multimesh.instance_count:
			var p: Vector3 = node.to_global(node.multimesh.get_instance_transform(i).origin)-w.spatial.translation
			if p.distance_squared_to(desired)<best.distance_squared_to(desired): best = p
		logbook[key+"_tree"] = [best,node.multimesh.mesh.size]
		h.check(key+" known tree",true,best.distance_to(desired)<0.01)
		camera.global_position = best+w.spatial.translation+Vector3(-12,3,0)
		camera.look_at(best+w.spatial.translation+Vector3.UP*3)
		await h.frames(3)
		await _picture(h,key)
		node.hide()
		await _picture(h,key+"-hidden")
		node.show()
		await _picture(h,key+"-restored")
	h.shell.view_camera.make_current()
	camera.free()

# Only the reference pass isolates layers. Return frames remain untouched.
func _witness(h, tag: String) -> void:
	var w: RefCounted = h.core.world
	var camera: Camera3D = h.shell.view_camera
	var r: RefCounted = w.residency
	var rows := []
	var boards := []
	var plants := []
	for job: Dictionary in r._jobs.values():
		for group: Dictionary in job.unit.root.get_meta("exterior_art").scenery:
			boards.append(group.view)
			for plant in group.items:
				var p: Vector3 = group.view.to_global(plant.anchor)
				if camera.is_position_behind(p): continue
				rows.append([job.area.placement,plant.record,p-w.spatial.translation,camera.global_position.distance_to(p),
					camera.unproject_position(p),group.view._instances[plant.id].profile,plant.id])
	for surface: RefCounted in r._window.coverage.active.values():
		plants.append(surface.scenery)
		var origin: Vector3 = r._window.coverage.root.global_position+surface.corner
		for index in surface.cell.detail.groups.size():
			for item: Vector4 in surface.cell.detail.groups[index]:
				var p := origin+Vector3(item.x,item.y-item.w,item.z)
				var distance := camera.global_position.distance_to(p)
				if distance>819.2 or camera.is_position_behind(p): continue
				var screen := camera.unproject_position(p)
				if screen.x<0 or screen.x>camera.get_viewport().size.x: continue
				var mesh: QuadMesh = surface.art.trees[index+1]
				if distance>maxf(200,100*mesh.size.y): continue
				rows.append([surface.pixel,index+1,p-w.spatial.translation,distance,screen,mesh.size])
	h.write(h.sandbox.path_join(tag+"-plants.json"),JSON.stringify(rows))
	for node in boards: node.hide()
	await _picture(h,tag+"-no-street")
	for node in boards: node.show()
	for node in plants: node.hide()
	await _picture(h,tag+"-no-terrain")
	for node in plants: node.show()
	await _picture(h,tag+"-restored")
	if tag!="before": return
	for job: Dictionary in r._jobs.values():
		var groups: Array = job.unit.root.get_meta("exterior_art").scenery
		for group in groups: group.view.hide()
		await _picture(h,"without-"+job.area.placement)
		for group in groups: group.view.show()
	for surface: RefCounted in r._window.coverage.active.values():
		surface.scenery.hide()
		await _picture(h,"without-"+str(surface.pixel.x)+"-"+str(surface.pixel.y))
		surface.scenery.show()
	if mode=="inn-day": await _skyline(h,r._window.coverage.active[PIXEL].scenery)

# The combined near/far pair shares a buffer. Move one candidate below
# ground for a single reference image, then restore it before play.
func _skyline(h, scenery: Node3D) -> void:
	var locations := [Vector2(6636.8,5401.6),Vector2(6656,5414.4),Vector2(6598.4,5465.6)]
	var found := {}
	for node: MultiMeshInstance3D in scenery.get_children():
		if node.material_override!=null: continue
		var mesh := node.multimesh
		for i in mesh.instance_count:
			var pose := mesh.get_instance_transform(i)
			var p: Vector3 = node.to_global(pose.origin)-h.core.world.spatial.translation
			for j in locations.size():
				if Vector2(p.x,p.z).distance_to(locations[j])>=0.01: continue
				found[j] = [p,int(mesh.get_instance_custom_data(i).r)+1]
				mesh.set_instance_transform(i,pose.translated(Vector3.DOWN*100))
				await _picture(h,"skyline-"+str(j))
				mesh.set_instance_transform(i,pose)
	logbook.skyline = found
	h.check("individual generated trees",3,found.size())
	await _picture(h,"skyline-restored")

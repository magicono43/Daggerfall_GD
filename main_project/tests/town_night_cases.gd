extends "res://tests/settlement_cases.gd"
## Disposable Burgley native generation. All comparisons start on the street
## via the normal Load Game picker, never by changing live player storage.
const Placed = preload("res://tests/placed_cases.gd")
const Boards = preload("res://scripts/av/world_billboards.gd")
const BLOCK := Placed.BURGLEY+"/placement-00000"
var terrain := preload("res://tests/terrain_play_cases.gd").new()

func writer(h) -> void:
	h.observations.placements = []
	if not await terrain._settle(h): return
	# Overlapping checked placements from the existing inn course.
	for marker in [Vector2(270,405),Vector2(686,544),Vector2(1070,744),Vector2(1490,810)]:
		if not await terrain._place(h,marker.x,marker.y,90): return
		if not await terrain._settle(h): return
	if not await _settle_streets(h,"generated"): return
	var w: RefCounted = h.core.world
	var job: Dictionary = w.residency._jobs.get(BLOCK,{})
	h.check("Burgley inn resident",true,not job.is_empty() and job.unit.doors.has(Placed.INN))
	if not h.result().ok: return
	var door: Dictionary = job.unit.doors[Placed.INN].link.exterior
	var target: Vector3 = job.unit.root.global_position+door.position
	var point: Vector3 = target+door.normal*1.7-w.spatial.translation
	if not await terrain._place(h,point.x,point.z,0): return
	h.aim(target)
	await h.frames(6)
	h.check("actual inn",Placed.INN,h.core.interactions.target().get("target",{}).get("id",""))
	h.observations.scene = [_position(h),target-w.spatial.translation,door.normal,h.core.calendar.query(),h.core.climate.view]
	if h.result().ok: await h._save("outside")

const Turn = preload("res://tests/terrain_climb_cases.gd")
const Sampler = preload("res://tests/held_view_sampler.gd")
const ANCHOR := Vector3(25.15,0,-43.65)
const EYE_XZ := Vector2(1566.15,820.35)
var use := preload("res://tests/exterior_area_cases.gd").new()
var mode := ""
var board_ids := []
var probe: RefCounted
var street_lamps := []
var target_id := 0
var edges := []
var timer := Placed.new()


static func variant(h) -> String:
	return FileAccess.get_file_as_string(h.sandbox.path_join("night-case")).strip_edges()

static func install_schedule(h) -> bool:
	var selected := variant(h)
	if selected=="inn-air":
		return preload("res://tests/exterior_atmosphere_probe.gd").install(h.host.controller.mods)
	if selected in ["inn-loose","inn-invalid"]:
		return preload("res://tests/town_foliage_probe.gd").install_boards(h.host.controller.mods,selected=="inn-invalid",true)
	if selected in ["street","street-fallback"]:
		var library: RefCounted = h.host.controller.mods
		var path: String = library.root.path_join("Mods/Street")
		var record := {"id":"place-04469","value":{"data":{"mode":"classic-source","mapping":"place-04469",
			"location":"packs/classic#place-04469","location_assembly":{"schema":"location-assembly-declarations-v1",
			"ground_archive":302,"nature_archive":504,"seasonal_art":true,"nature_border":[2],"required_bindings":[],"hit_rules":[]}}}}
		var patch: Dictionary = Mods.envelope("layout.inputs","packs/classic","patch",[record])
		if not Mods._put(path.path_join("mod.json"),{"manifest_version":1,"id":"street","version":"1.0.0",
				"name":"Street","capabilities":["data.layout-inputs-v1"],"content":["street.json"]}): return false
		if not Mods._put(path.path_join("street.json"),patch): return false
		record.value.data.location_assembly.nature_border = [3]
		if not Mods._put(library.root.path_join("Overrides/street.json"),patch): return false
		return Mods._enable(library,"street")
	if selected.begins_with("snapshot-boards"):
		return preload("res://tests/town_foliage_probe.gd").install_boards(h.host.controller.mods,selected=="snapshot-boards-invalid")
	if selected in ["snapshot-tint","snapshot-invalid"]:
		return preload("res://tests/town_foliage_probe.gd").install(h.host.controller.mods,selected)
	if selected not in ["installed","loose","invalid"]: return true
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/Coast")
	var manifest := {"manifest_version":1,"id":"coast","version":"1.0.0","name":"Coast",
		"capabilities":["data.dungeon-crossing-v1"],"content":["hours.json"]}
	if not Mods._put(root.path_join("mod.json"),manifest): return false
	if not Mods._put(root.path_join("hours.json"),_hours(16)): return false
	if selected!="installed":
		if not Mods._put(mods.root.path_join("Overrides/lamps.json"),_hours(8 if selected=="invalid" else 15)): return false
	return Mods._enable(mods,"coast")

static func _hours(hour: int) -> Dictionary:
	return preload("res://tests/fast_travel_cases.gd")._policy({"schedules":{"default":[6,18,hour,8]}})

static func recover_schedule(h) -> bool:
	var selected := variant(h)
	if selected not in ["invalid","snapshot-invalid","snapshot-boards-invalid","inn-invalid","inn-air"]: return true
	var foliage := selected=="snapshot-invalid"
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var failed: Dictionary = controller.prepared_content
	h.check("malformed override private",true,not failed.ok and registry.content_ticket()<0 and not failed.get("issues",[]).is_empty() and not registry.check_commit(failed.ticket,controller.mods).ok)
	if not h.result().ok: return false
	var issue: Dictionary = failed.issues[0]
	h.observations.rejected = issue
	var file: String = issue.get("provider",{}).get("file","")
	if file.is_empty() and issue.get("source","").begins_with("{"): file = JSON.parse_string(issue.source).file
	if selected=="inn-air":
		h.check("sky error belongs to earlier file",true,file=="a-sky.json" and issue.omittable and issue.reason.contains("panorama"))
	elif selected in ["snapshot-boards-invalid","inn-invalid"]:
		h.check("attributed board size",true,file=="size.json" and issue.omittable and issue.reason.contains("Bounded dimensions") and issue.record==preload("res://tests/town_foliage_probe.gd").PROFILE)
	elif foliage:
		h.check("attributed tint error",true,file=="tint.json" and issue.omittable and issue.reason.contains("Invalid foliage multiplier") and issue.record=="exterior-woodlands")
	else:
		h.check("attributed equal on/off",true,file=="lamps.json" and issue.omittable and issue.reason.contains("Invalid dawn, dusk or city lights") and issue.record=="entrance")
	if not h.result().ok: return false
	h.check("omit only malformed override",true,registry.omit(issue.token,failed.ticket,controller.mods).ok)
	if not h.result().ok: return false
	controller.check_content()
	h.check("recovered private candidate",true,controller.prepared_content.ok and registry.content_ticket()<0 and not registry.omit(issue.token,failed.ticket,controller.mods).ok)
	return h.result().ok

static func published_schedule(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var row: Dictionary = registry.query(Mods.DOMAIN,"packs/ph","entrance").record
	var provider: String = row.fields.get("travel.schedules.default",{}).get("provider","")
	var ticket: int = registry.content_ticket()
	var query := {"op":"travel","host":"packs/ph#exterior"}
	var read: Dictionary = registry.point_query(Mods.DOMAIN,query)
	var selected := variant(h)
	var expected: String = {"installed":"coast","loose":"@loose","invalid":"coast"}.get(selected,"")
	h.observations.publication = [provider,ticket,read.policy.schedules,registry.timings.validators.get(Mods.DOMAIN)]
	if selected in ["street","street-fallback"]:
		var layout: Dictionary = registry.query("layout.inputs","packs/classic","place-04469").record
		h.observations.street_winner = [layout.winner,layout.contributors]
		h.check("installed then loose layout",true,layout.winner.provider=="@loose" and layout.contributors.map(func(x): return x.provider)==["@shipped/layout-inputs-v1","street","@loose"] and preload("res://scripts/data/actor_input_formats.gd").equal_input(layout.value.data.location_assembly.nature_border,[3]))
	h.check("schedule provider",expected,provider)
	h.check("publication locked",true,controller.mods.locked and ticket>0 and registry.preparation_gate().kind=="locked" and registry.prepare(controller.mods,false).get("kind")=="locked" and registry.content_ticket()==ticket)
	h.check("same policy after refusal",read.policy.schedules,registry.point_query(Mods.DOMAIN,query).policy.schedules)
	return h.result().ok

func _source(h) -> bool:
	var loc: Node = h.shell.dungeon_assembly
	var input: Dictionary = loc.registry.point_query("layout.inputs",{"op":"street-input","site":Placed.BURGLEY,"placement":"placement-00000"})
	h.check("live layout",true,input.ok)
	if not input.ok: return false
	for p: Dictionary in input.data.placements:
		if p.id!="placement-00000": continue
		var block: Dictionary = loc.layouts.decode_block(loc.registry,p.block)
		if not block.ok: break
		for r: Dictionary in block.definition.records:
			if r.type!="flat" or r.record_context!="exterior" or r.texture.archive!=210: continue
			if not Loc._rmb_record_pose(r,block,{"kind":"exterior"}).origin.is_equal_approx(ANCHOR): continue
			var selector: Dictionary = loc.registry.point_query("av.world-presentation",{"archive":210,"record":r.texture.record})
			h.observations.source = [BLOCK,p.block,r.id,r.texture,selector]
			h.check("pinned source",["packs/classic#block-0713","record-00749",29],[p.block,r.id,r.texture.record])
			h.check("static scenery selector",true,selector.ok and selector.profile.is_empty())
			return h.result().ok
	h.check("lamp source found",true,false)
	return false

func _lights(h, label: String, expected_on: bool) -> bool:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var jobs: Dictionary = w.residency._jobs
	var attached := []
	var lit := 0
	var boards := 0
	var batches := 0
	var sprites := 0
	board_ids.clear()
	target_id = 0
	for id: String in jobs:
		var unit: RefCounted = jobs[id].unit
		h.check(label+" live "+id,true,w.residency._usable(id) and unit._viewport==null)
		if not h.result().ok: return false
		for node: Node3D in unit.root.find_children("*","Node3D",true,false):
			if node is Boards:
				board_ids.append(node.get_instance_id())
				boards += node._instances.size()
				batches += node._batches.size()
			if node is Sprite3D: sprites += 1
			if not node is OmniLight3D: continue
			attached.append(node.get_instance_id())
			if node.is_visible_in_tree(): lit += 1
			if id!=BLOCK or not node.position.is_equal_approx(ANCHOR+Vector3.UP*1.6): continue
			target_id = node.get_instance_id()
			var found := 0
			for child in node.get_parent().get_children():
				if child is Sprite3D and child.is_visible_in_tree() and child.texture!=null:
					var base: Vector3 = child.position-Vector3.UP*child.pixel_size*child.texture.get_height()*0.5
					if base.is_equal_approx(ANCHOR):
						found += 1
						h.observations.sprite = [base,child.texture.get_size(),child.billboard,child.alpha_cut]
			h.check(label+" paired static sprite",1,found)
	var connected := []
	for link in c.climate.lamps_changed.get_connections():
		var receiver: Object = link.callable.get_object()
		if receiver is OmniLight3D: connected.append(receiver.get_instance_id())
	attached.sort()
	connected.sort()
	h.check(label+" one binding per resident lamp",attached,connected)
	h.check(label+" town and fixture",true,target_id!=0 and w.presence(w._scope).town==Placed.BURGLEY and attached.size()==5)
	h.check(label+" local schedule",[expected_on,attached.size() if expected_on else 0],[c.climate.view.city_lights,lit])
	street_lamps = attached
	var coverage: RefCounted = w.residency._window.coverage
	var users := 0
	for bank: Dictionary in coverage.display._banks.values(): users += bank.users
	h.check(label+" nine bank users",9,users)
	h.observations[label] = {"time":c.calendar.query().calendar,"climate":c.climate.view.duplicate(true),
		"pose":_position(h),"facing":h.shell.view.facing,"jobs":jobs.keys(),"lamps":attached.size(),"lit":lit,
		"actors":c.civilians.actors.size(),"boards":boards,"batches":batches,"sprites":sprites,"bank_users":users,
		"materials":h.shell.dungeon_assembly.presentation.resource_counts(),"sky_uploads":c.provider._lighting.classic_sky.uploads,
		"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)}
	return h.result().ok

func _turns(h, label: String) -> bool:
	var from := _position(h)
	var view: Camera3D = h.shell.view_camera
	var point: Vector3 = instance_from_id(target_id).global_position
	var turn := Turn.new()
	for step: String in ["away","toward","back"]:
		var tag := label+"-"+step
		_phase(h,tag)
		if probe!=null and h.rendered: probe.watch_boards(board_ids)
		var toward := step=="toward"
		await turn._turn(h,-90 if toward else 90,5)
		var distance := view.global_position.distance_to(point)
		h.observations[tag] = {"facing":h.shell.view.facing,"distance":distance,"forward":-view.global_basis.z,"pose":_position(h)}
		h.check(tag+" camera",true,view.is_position_in_frustum(point)==toward and distance<7 and from.distance_to(_position(h))<0.02 and h.core.gates.gameplay_input())
		if not h.result().ok: return false
		if h.rendered:
			var sample: Dictionary = await Sampler.measure(view.get_viewport(),mode!="plain")
			h.observations[tag].sample = sample
			h.check(tag+" complete draws",true,sample.ok and sample.get("draws",[]).size()==Sampler.SAMPLES)
			if probe!=null: probe.watch_boards([])
			if mode=="capture": await h.capture(h.host,tag)
		else: await h.frames(8)
		if not h.result().ok: return false
	return h.result().ok

func _winner_view(h, lit: bool) -> bool:
	if not await _clock(h,930,"matched-hours"): return false
	await Turn.new()._turn(h,-90,5)
	if not _lights(h,"winner",lit): return false
	h.check("15:30 scheduled ground light",true,h.shell.view_camera.is_position_in_frustum(instance_from_id(target_id).global_position) and h.core.climate.view.minute==930)
	if h.rendered: await h.capture(h.host,"winner")
	return h.result().ok

func _clock(h, minute: int, label: String) -> bool:
	_phase(h,label)
	var elapsed: int = minute*60000-h.core.calendar.query().timestamp%86400000
	if not timer._advance(h,elapsed,label): return false
	await h.frames(40)
	return h.result().ok

func _changed(value: bool) -> void:
	edges.append(value)

func _compare_street(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	h.check("Burgley",Placed.BURGLEY,w.presence(w._scope).town)
	if not h.result().ok: return
	# A background launch can lose focus during the load itself. Record
	# that boundary and simulate one return before the controlled inputs.
	h.observations.restore_focus_hold = h.shell._focus_hold
	if h.rendered and h.shell._focus_hold!=0: h.shell.focus_changed(true)
	if not await terrain._settle(h):
		var window: RefCounted = w.residency._window
		h.observations.unsettled = {"focus":h.shell._focus_hold,"gates":c.gates._holds.duplicate(true),
			"queue":window._queue.size(),"active":window.coverage.active.size() if window.coverage!=null else -1} if window!=null else {}
		return
	if not await _settle_streets(h,"loaded"): return
	h.observations.placements = []
	if mode=="refusal":
		await _boundary(h)
		return
	if not _source(h): return
	if not await terrain._place(h,EYE_XZ.x,EYE_XZ.y,90): return
	if not await _settle_streets(h,"lamppost"): return
	if not _lights(h,"day",false): return
	var original := street_lamps
	if not await _turns(h,"day"): return
	var hour: int = {"installed":16,"invalid":16,"loose":15}.get(mode,17)
	var hours: Array = c.climate.view.hours
	h.check("winning schedule",true,hours.size()==4 and hours[0]==6 and hours[1]==18 and hours[2]==hour and hours[3]==8)
	if not h.result().ok: return
	if hour==16 and not await _winner_view(h,false): return
	if not await _clock(h,hour*60-1,"before-on") or not _lights(h,"prior",false): return
	if not await _clock(h,hour*60,"lights-on") or not _lights(h,"on",true): return
	if hour==15 and not await _winner_view(h,true): return
	if not await _clock(h,19*60,"after-dusk") or not _lights(h,"night",true): return
	h.check("one schedule edge",[true],edges)
	h.check("same resident lights",original,street_lamps)
	h.check("night in same weather",true,not c.climate.view.daylight and c.climate.view.weather==h.observations.day.climate.weather)
	if not h.result().ok or not await _turns(h,"night"): return
	await _after_turn(h)

func street(h) -> void:
	mode = variant(h)
	h.observations.environment = {"gpu":RenderingServer.get_video_adapter_name(),"api":RenderingServer.get_current_rendering_driver_name(),
		"renderer":RenderingServer.get_current_rendering_method(),"window":h.host.get_window().size,"viewport":h.shell.view_camera.get_viewport().size,
		"max_fps":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),"physics_hz":Engine.physics_ticks_per_second,"mode":mode}
	if mode!="plain":
		probe = preload("res://tests/town_night_probe.gd").new()
		probe.attach(h)
	h.core.climate.lamps_changed.connect(_changed)
	await _compare_street(h)
	h.core.climate.lamps_changed.disconnect(_changed)
	if probe!=null:
		probe.phase(h,"finished")
		probe.detach(h)


## An isolated, compatible native slot may predate the crossing fixture.
## No fabricated writer assertions or changes to the saved clock and pose.
func snapshot(h, identity: Dictionary) -> void:
	await h.load_slot(identity)
	h.player = h.core.saves.current_character()
	h.check("snapshot loaded",true,h.core.snapshot().ready and h.player==identity.character and h.core.world.outdoors())
	if not h.result().ok: return
	if h.shell.windows.top().get("window")=="pause": await h.resume_play()
	if h.rendered and h.shell._focus_hold!=0: h.shell.focus_changed(true)
	probe = preload("res://tests/town_night_probe.gd").new()
	probe.attach(h)
	await _walk_snapshot(h)
	probe.phase(h,"finished")
	probe.detach(h)
	if variant(h).begins_with("snapshot-boards") and h.result().ok:
		await preload("res://tests/town_foliage_probe.gd").release_street(h)

# Count CPU-side candidates only, outside the measured intervals. Frustum
# inclusion says nothing about occlusion, alpha coverage or GPU completion.
func _landscape(h) -> Dictionary:
	var r: RefCounted = h.core.world.residency
	var window: RefCounted = r._window
	var coverage: RefCounted = window.coverage
	var camera: Camera3D = h.shell.view_camera
	var near_count := 0
	var far_count := 0
	var sectors := 0
	var trees := 0
	for binding: RefCounted in coverage.active.values():
		if not is_instance_valid(binding.scenery) or not binding.scenery.has_meta("combined"): continue
		sectors += binding.scenery.get_child_count()
		var origin: Vector3 = coverage.root.global_position+binding.corner
		var limit: float = binding.art.distant.get_shader_parameter("range_m")
		for group: PackedVector4Array in binding.cell.detail.groups:
			trees += group.size()
			for p in group:
				var point := origin+Vector3(p.x,p.y-p.w,p.z)
				var distance := point.distance_to(camera.global_position)
				if distance>limit or not camera.is_position_in_frustum(point): continue
				if distance<=200: near_count += 1
				else: far_count += 1
	return {"pixel":window._center,"cells":coverage.active.keys(),"assignments":window._serial,
		"revision":coverage.revision,"streets":r.revision,"sectors":sectors,"sites":trees,
		"near":near_count,"far":far_count,"facing":h.shell.view.facing,"actors":h.core.civilians.actors.size()}

func _walk_snapshot(h) -> void:
	var w: RefCounted = h.core.world
	var view: Camera3D = h.shell.view_camera
	if not await terrain._settle(h) or not await _settle_streets(h,"loaded"): return
	var start := _position(h)
	h.observations.saved_view = {"town":w.presence(w._scope).town,"time":h.core.calendar.query().calendar,
		"pose":start,"facing":h.shell.view.facing,"climate":h.core.climate.view.duplicate(true)}
	h.check("night street input",true,h.core.climate.view.city_lights and h.core.gates.gameplay_input())
	if not h.result().ok: return
	h.observations.landscape = {"initial":_landscape(h)}
	var selected := variant(h)
	if selected.begins_with("snapshot-") and not selected.begins_with("snapshot-boards"):
		var foliage := preload("res://tests/town_foliage_probe.gd").new()
		foliage.begin(h,variant(h))
		if h.result().ok: await _edges(h,start,foliage)
		foliage.finish(h)
		return
	if h.rendered: await h.capture(h.host,"saved-view")
	_phase(h,"walk")
	h.key(KEY_W,true)
	await h.frames(60)
	h.key(KEY_W,false)
	if not await _settle_streets(h,"walked"): return
	_phase(h,"walk-end")
	preload("res://tests/town_foliage_probe.gd").street(h,selected)
	if not h.result().ok: return
	h.observations.landscape.walked = _landscape(h)
	var after := _position(h)
	var closest := 45.0
	var point := Vector3.ZERO
	var lamps := []
	for id: String in w.residency._jobs:
		var root: Node3D = w.residency._jobs[id].unit.root
		for light: OmniLight3D in root.find_children("*","OmniLight3D",true,false):
			var distance := view.global_position.distance_to(light.global_position)
			lamps.append([id,light.position,distance,light.is_visible_in_tree()])
			if light.is_visible_in_tree() and distance<closest:
				closest = distance
				point = light.global_position
	h.observations.walked_view = {"pose":after,"lamps":lamps,"target":point-w.spatial.translation,"distance":closest}
	h.check("walked in saved direction",true,start.distance_to(after)>0.5)
	h.check("near lit fixture",true,closest<45)
	if not h.result().ok: return
	var offset := point-view.global_position
	var yaw := rad_to_deg(atan2(offset.x,-offset.z))
	for step: String in ["away","toward","back"]:
		_phase(h,step)
		await Turn.new()._turn(h,yaw if step=="toward" else yaw+180,5)
		h.check(step+" input",true,h.core.gates.gameplay_input() and view.is_position_in_frustum(point)==(step=="toward"))
		if not h.result().ok: return
		if h.rendered:
			var sample: Dictionary = await Sampler.measure(view.get_viewport())
			h.observations[step] = sample
			h.check(step+" complete",true,sample.ok and sample.get("draws",[]).size()==Sampler.SAMPLES)
			_phase(h,step+"-capture")
			h.observations.landscape[step] = _landscape(h)
			await h.capture(h.host,step)
		else: await h.frames(8)

## A northbound town walk versus a real pixel change. The seam control
## starts on installed wilderness ground, not at the reported incident.
func _edges(h, start: Vector3, foliage: RefCounted) -> void:
	var r: RefCounted = h.core.world.residency
	var window: RefCounted = r._window
	var pixel: Vector2i = window._center
	var west: float = window.coverage.active[pixel].corner.x
	var landscape: Dictionary = h.observations.landscape
	await Turn.new()._turn(h,0,5)
	await h.frames(12)
	_phase(h,"north")
	h.key(KEY_W,true)
	await h.frames(390)
	h.key(KEY_W,false)
	if not await _settle_streets(h,"north"): return
	_phase(h,"setup-west")
	landscape.north = _landscape(h)
	landscape.north.pose = _position(h)
	h.check("north walk remains in town pixel",true,pixel==window._center and start.distance_to(_position(h))>1)
	if not h.result().ok: return
	h.observations.placements = []
	if not await terrain._place(h,west+2,start.z,-90): return
	if not await terrain._settle(h): return
	landscape.edge = _landscape(h)
	foliage.inspect(h,"before_passes")
	if not h.result().ok: return
	await h.frames(12)
	_phase(h,"pixel")
	# Compare against the interrupted run's phase marker. The first
	# physics_frame after a change sees the preceding tick's work.
	var timing := {"start":Engine.get_physics_frames()}
	h.observations.seam = timing
	probe.current.seam = timing
	var sample := func():
		if window.coverage==null: return
		var elapsed := Engine.get_physics_frames()-int(timing.start)
		if elapsed==15:
			timing.at_15 = [_position(h),window._center,window._serial,window.coverage.revision,window.pending()]
		if window._center!=pixel and not timing.has("center"): timing.center = elapsed
		if window._serial!=landscape.edge.assignments and not timing.has("assignment"): timing.assignment = elapsed
		if window.coverage.revision!=landscape.edge.revision and not timing.has("exchange"): timing.exchange = elapsed
	var tree: SceneTree = h.host.get_tree()
	tree.physics_frame.connect(sample)
	var crossed := await _leg(h,"west",Vector2(west-2,start.z),false)
	var settled: bool = crossed and await terrain._settle(h)
	tree.physics_frame.disconnect(sample)
	if not settled: return
	await h.frames(20)
	_phase(h,"settled")
	landscape.west = _landscape(h)
	foliage.inspect(h,"after_passes")
	if h.rendered:
		h.observations.west_hold = await Sampler.measure(h.shell.view_camera.get_viewport())
		h.check("west hold",true,h.observations.west_hold.ok)
		_phase(h,"capture")
		await h.capture(h.host,"west")
	h.check("new pixel and ring",true,window._center==pixel+Vector2i.LEFT and landscape.west.assignments>landscape.edge.assignments)
	h.check("seam checkpoints",true,timing.has_all(["at_15","center","assignment","exchange"]))
	h.check("matched walk before turnover",true,timing.has("at_15") and timing.at_15[1]==pixel and not timing.at_15[4] and timing.get("assignment",0)>15)
	h.check("three replacements settled",true,landscape.west.assignments-landscape.edge.assignments==3 and landscape.west.revision-landscape.edge.revision==6)

func _phase(h, label: String) -> void:
	if probe!=null: probe.phase(h,label)

func _after_turn(h) -> void:
	var w: RefCounted = h.core.world
	var s: RefCounted = h.shell
	_phase(h,"focus")
	var generation: int = h.host.render_generation
	var editors: int = probe.ui.editors if probe!=null else 0
	h.host._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await h.frames(4)
	h.check("focus gate alone stays native",true,s.native_gameplay_view() and s._focus_hold!=0 and not h.core.gates.gameplay_input())
	h.host._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	await h.frames(4)
	h.check("focus released",true,s.native_gameplay_view() and h.core.gates.gameplay_input() and h.host.render_generation>=generation+2)
	if probe!=null: h.check("focus alone no language control",editors,probe.ui.editors)
	if not h.result().ok: return
	_phase(h,"pause")
	await use._press(h,KEY_ESCAPE)
	await h.frames(5)
	h.check("Pause reached shared controls",true,s.windows.top().get("window")=="pause" and is_instance_valid(h.host.locale_editor))
	if not h.result().ok: return
	var old: int = h.host.locale_editor.get_instance_id()
	_phase(h,"resume")
	h.select_control("Resume")
	await h.frames(6)
	h.check("released control and input restored",true,not is_instance_id_valid(old) and s.native_gameplay_view() and h.core.gates.gameplay_input())
	if not h.result().ok: return
	for i in 2:
		var label := "visit-"+str(i+1)
		_phase(h,label+"-approach")
		var door: Dictionary = w.residency._jobs[BLOCK].unit.doors[Placed.INN].link.exterior
		var target: Vector3 = w.residency._jobs[BLOCK].unit.root.global_position+door.position
		var point: Vector3 = target+door.normal*1.7-w.spatial.translation
		if not await terrain._place(h,point.x,point.z,0): return
		h.aim(target)
		await h.frames(6)
		await use._press(h,KEY_2)
		h.check(label+" inn target",Placed.INN,h.core.interactions.target().get("target",{}).get("id",""))
		if not h.result().ok or not _lights(h,label+"-door",true): return
		var retired := street_lamps
		_phase(h,label+"-enter")
		if not await _trip(h,use,"building",false): return
		await h.frames(8)
		h.check(label+" old lights freed",true,retired.all(func(id):return not is_instance_id_valid(id)))
		h.check(label+" no retired subscribers",0,h.core.climate.lamps_changed.get_connections().filter(func(link):return link.callable.get_object() is OmniLight3D).size())
		if not h.result().ok: return
		var link: Dictionary = w._assembly().building_link(w._ticket,Placed.INN)
		h.aim(link.exit.position)
		await h.frames(5)
		_phase(h,label+"-exit")
		if not await _trip(h,use,"exterior"): return
		_phase(h,label+"-settle")
		if not await terrain._settle(h) or not await _settle_streets(h,label+"-street"): return
		if not await terrain._place(h,EYE_XZ.x,EYE_XZ.y,90): return
		await Turn.new()._turn(h,-90,5)
		await h.frames(30)
		if not _lights(h,label,true): return
		h.check(label+" restored lit view",true,s.view_camera.is_position_in_frustum(instance_from_id(target_id).global_position) and h.core.gates.gameplay_input())
		if mode=="capture": await h.capture(h.host,label)
		if not h.result().ok: return
	for key: String in ["boards","batches","sprites","lamps","lit","bank_users","materials"]:
		h.check("settled repeat "+key,h.observations["visit-1"][key],h.observations["visit-2"][key])
	if h.result().ok: await _boundary(h)

func _boundary(h) -> void:
	# The north block's southern face is z=761.6. Cross the actual
	# lookahead envelope on foot, distinct from the edge of town.
	var w: RefCounted = h.core.world
	var r: RefCounted = w.residency
	var other := Placed.BURGLEY+"/placement-00001"
	var reach: float = h.shell.ground.exterior_reach(h.core.gates.intended_rate/float(Engine.physics_ticks_per_second))
	var edge: float = 761.6+r.SIGHT+Loc.Streets.TILE+reach
	_phase(h,"edge-setup")
	if not await terrain._place(h,1587.2,edge-1.8,180): return
	if not await _settle_streets(h,"edge-street"): return
	h.check("north block before walk",true,r._usable(other))
	if not h.result().ok: return
	var lease: Dictionary = r._jobs[other].lease.duplicate(true)
	var retired: int = r._jobs[other].unit.root.get_instance_id()
	var lights: Array = r._jobs[other].unit.root.find_children("*","OmniLight3D",true,false).map(func(node):return node.get_instance_id())
	_phase(h,"walk")
	if not await _leg(h,"walk-out",Vector2(1587.2,edge+1.8),false): return
	await h.frames(4)
	h.check("walk retired just the northern street",true,not r._jobs.has(other) and r._usable(BLOCK) and not is_instance_id_valid(retired))
	if not h.result().ok: return
	h.check("retired light freed",true,lights.size()==1 and not is_instance_id_valid(lights.front()))
	if not h.result().ok: return
	if mode=="refusal" and not await _refusals(h,other,edge): return
	_phase(h,"walk-back")
	if not await _leg(h,"walk-in",Vector2(1587.2,edge-1.8),false): return
	if not await _settle_streets(h,"walk-return"): return
	h.check("replaced lease",true,r._usable(other) and r._jobs[other].lease!=lease)
	r.admit(lease,false)
	h.check("late refusal ignored",true,r._usable(other))
	h.check("fresh north light",true,r._usable(other) and r._jobs[other].unit.root.find_children("*","OmniLight3D",true,false).size()==1)

## Fail only the private north-block candidate. Keep the same live street,
## definitions and admission checks. Re-enter range to retry normally.
var fault := ""

func _admit(lease: Dictionary, admit: Callable) -> void:
	var r: RefCounted = admit.get_object()
	var job: Dictionary = r._jobs[lease.id]
	var original: Callable = r.street_probe
	if fault=="build":
		# Corrupt the private footprint after the locked occurrence resolves.
		r.street_probe = func(serial,stage,_start,_end,_detail):
			if serial==lease.assignment and stage=="begin": job.area.bounds = AABB(Vector3.ZERO,Vector3.ONE)
	await admit.call(lease,true)
	if fault=="build": r.street_probe = original
	if fault=="registration" and job.phase=="prepared" and r._jobs.get(lease.id,{}).get("lease")==lease:
		# Fail the final physics registration check after reparenting.
		job.unit.bodies[0].collision_layer = 0

func _refusals(h, other: String, edge: float) -> bool:
	var r: RefCounted = h.core.world.residency
	h.check("unmodified admission",false,r._observer.is_valid())
	if not h.result().ok: return false
	for kind: String in ["build","registration"]:
		fault = kind
		r._observer = _admit
		_phase(h,kind)
		var entered := await _leg(h,kind+"-walk-in",Vector2(1587.2,edge-1.8),false)
		r._observer = Callable()
		if not entered: return false
		for i in 180:
			if r._jobs.get(other,{}).get("phase")=="failed": break
			await h.frames(1)
		await h.frames(8)
		var j: Dictionary = r._jobs.get(other,{})
		h.check(kind+" rejected","failed",j.get("phase"))
		if not h.result().ok: return false
		var unit: RefCounted = j.unit
		var connected: Array = h.core.climate.lamps_changed.get_connections().filter(func(link):return link.callable.get_object() is OmniLight3D)
		var row := {"reason":j.reason,"viewport":is_instance_valid(unit._viewport),"root":is_instance_valid(unit.root),
			"lights":connected.size(),"street_floor":j.bed.visible,"bodies":unit.bodies.size(),
			"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"materials":h.shell.dungeon_assembly.presentation.resource_counts()}
		h.observations[kind] = row
		var required: Dictionary = r._apply({other:true},false)
		h.check(kind+" still refuses required demand",true,not required.ok and required.reason==other+": "+j.reason)
		h.check(kind+" correct refusal",true,j.reason.begins_with("Town collision" if kind=="build" else "Unregistered live geometry"))
		h.check(kind+" preserves neighbor",true,r._usable(BLOCK) and not r._usable(other) and h.core.gates.gameplay_input())
		if not h.result().ok: return false
		if not await _leg(h,kind+"-walk-out",Vector2(1587.2,edge+1.8),false): return false
		h.check(kind+" failed lease retired",false,r._jobs.has(other))
		if not h.result().ok: return false
	for kind: String in ["build","registration"]:
		var row: Dictionary = h.observations[kind]
		h.check(kind+" no retained representation",[false,false,4,true,0],[row.viewport,row.root,row.lights,row.street_floor,row.bodies])
	return h.result().ok

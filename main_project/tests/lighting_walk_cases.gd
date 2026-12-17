extends RefCounted
## A single physical cave/stair approach. Record live selection changes and
## draw gaps first. Revisit the transitions under a hold for pixel readback.
const Walk = preload("res://tests/ph_movement_cases.gd")
const Stats = preload("res://scripts/performance/collector.gd")
const OWNER := "DEV-lighting-transition"
const MAX_DRAWS := 2400
const MAX_CHANGES := 128
var _rig: Node3D
var _camera: Camera3D
var _world: SubViewport
var _sample := Vector3.INF
var _previous := {}
var _changes := []
var _intervals := []
var _last := 0
var _overflow := false
var _replacement := {}
var _switch := {}
var _max_gap := {}
var _start_frame := 0

static func install(t: RefCounted) -> void:
	var mods: RefCounted = t.host.controller.mods
	var id := "test.lighting-walk"
	var folder: String = mods.root.path_join("Mods/"+id)
	var package: Dictionary = t.manifest(id)
	package.capabilities = ["data."+t.LightingData.VERSION]
	package.content = ["lighting.json"]
	t.write(folder.path_join("mod.json"),JSON.stringify(package))
	t.write(folder.path_join("lighting.json"),JSON.stringify({
		"domain":t.LightingData.DOMAIN,"path":t.LightingData.PATH,"operation":"patch",
		"entries":[{"id":t.LightingData.STOCK,"value":{"light_limit":24,"shadow_limit":1}}]}))
	t.write(mods.root.path_join("Overrides/lighting.json"),JSON.stringify({
		"domain":t.LightingData.DOMAIN,"path":t.LightingData.PATH,"operation":"patch",
		"entries":[{"id":t.LightingData.STOCK,"value":{"light_limit":0}}]}))
	mods.rescan()
	mods.edit(id,"toggle")
	t.check("enabled capped lighting package",[id],mods.validate_dependencies().get("order",[]))

func _state() -> Dictionary:
	var ids := []
	var energies := []
	var shadow := ""
	for light: OmniLight3D in _rig._pool:
		var id: String = light.get_meta("source") if light.visible else ""
		ids.append(id)
		energies.append(light.light_energy if light.visible else 0.0)
		if light.visible and light.shadow_enabled: shadow = id
	return {"slots":ids,"energies":energies,"shadow":shadow,"pose":_camera.global_transform}

func _observe() -> void:
	var now := Time.get_ticks_usec()
	if _intervals.size() >= MAX_DRAWS or _changes.size() >= MAX_CHANGES:
		_overflow = true
		return
	if not is_instance_valid(_rig) or not is_instance_valid(_camera): return
	var frame := Engine.get_frames_drawn()-_start_frame
	var gap := now-_last if _last else 0
	if _last:
		_intervals.append(gap)
		if gap > _max_gap.get("us",0): _max_gap = {"us":gap,"draw":frame,"eye":str(_rig._last_sample)}
	_last = now
	var current := _state()
	if _sample == _rig._last_sample and current.slots == _previous.slots and current.shadow == _previous.shadow:
		_previous = current
		return
	_sample = _rig._last_sample
	var incoming := []
	var outgoing := []
	var old: Array = _previous.get("slots",[])
	for id: String in current.slots:
		if id != "" and id not in old: incoming.append(id)
	for id: String in old:
		if id != "" and id not in current.slots: outgoing.append(id)
	var replaced := mini(incoming.size(),outgoing.size())
	var switched: bool = not _previous.is_empty() and current.shadow != _previous.shadow
	var row := {"draw":frame,"gap_us":gap,"eye":str(_sample),"camera":str(current.pose),"selected":current.slots,
		"in":incoming,"out":outgoing,"replaced":replaced,"shadow":current.shadow,"switch":switched}
	if _world != null:
		row.shadow_calls = RenderingServer.viewport_get_render_info(_world.get_viewport_rid(),RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	_changes.append(row)
	# The rolling previous pose advances between samples. Freeze the actual
	# adjacent draws here so later turns cannot change either witness.
	if not old.is_empty() and (not incoming.is_empty() or not outgoing.is_empty()) and _replacement.is_empty():
		_replacement = {"before":_previous,"after":current.duplicate(),"draw":frame}
	if switched and not current.shadow.is_empty() and not _previous.shadow.is_empty():
		_switch = {"before":_previous,"after":current.duplicate(),"draw":frame}
	_previous = current

# Replay the tested bends from the source-floor planner. The walker admits
# at most 35 physics ticks per waypoint. Keep the straight segments short.
static func _path(origin: Vector3) -> Array:
	var path := []
	for goal: Vector3 in [Vector3(13.75,0.91,-41.8),Vector3(13.75,0.91,-25.0),
			Vector3(14.35,0.91,-25.0),Vector3(14.35,0.98,-20.6),
			Vector3(20.75,0.91,-20.6),Vector3(20.75,0.95,-19.4),Vector3(21.75,0.91,-19.4)]:
		var steps := ceili(origin.distance_to(goal)/1.2)
		for index in steps: path.append(origin.lerp(goal,float(index+1)/steps))
		origin = goal
	return path

func run(t: RefCounted, rig: Node3D) -> void:
	_rig = rig
	_camera = t.shell.view.camera
	_world = t.host.controller.providers.view_composition.world
	var route := Walk.new()
	route.host = t.host
	route.shell = t.shell
	route.core = t.core
	t.check("loose zero clears the package cap and keeps its shadow",true,rig._light_limit == 0 and rig._active.size() > 24 and rig._shadow_limit == 1)
	if not t.result().ok: return
	await t.frames(12)
	var points := _path(t.shell.placement.snapshot().position)
	_start_frame = Engine.get_frames_drawn()
	RenderingServer.frame_post_draw.connect(_observe)
	var reached := await route.walk_path(points,0.08)
	route.key(KEY_W,false)
	await t.frames(12)
	RenderingServer.frame_post_draw.disconnect(_observe)
	var end: Vector3 = t.shell.placement.snapshot().position
	t.observations.end = str(end)
	t.check("cave exit to stair approach under ordinary movement",true,reached and end.distance_to(points.back()) < 0.3)
	for change: Dictionary in _changes:
		if not change["in"].is_empty() or not change.out.is_empty() or change.switch:
			# First interval ends at relative draw 1.
			change.next_intervals_us = _intervals.slice(change.draw,change.draw+3)
	t.observations.motion = {"changes":_changes,"interval":Stats.stats(_intervals,"us","elapsed"),"peak":_max_gap,
		"stop":route.observations.get("route_stopped",{})}
	if not t.result().ok: return
	t.check("bounded motion samples",true,not _overflow and not _changes.is_empty())
	t.check("live admission or departure across the distance boundary",true,not _replacement.is_empty())
	t.check("shadow ownership changed",true,not _switch.is_empty())
	if _world != null and t.result().ok: await _witness(t)

func _apply(state: Dictionary, emitters: Dictionary) -> void:
	for index in _rig._pool.size():
		var light: OmniLight3D = _rig._pool[index]
		var id: String = state.slots[index] if index < state.slots.size() else ""
		light.visible = not id.is_empty()
		if light.visible:
			var source: Dictionary = emitters[id]
			light.position = source.position
			light.light_color = source.color
			light.light_energy = state.energies[index]
			light.omni_range = source.range
			light.shadow_enabled = id == state.shadow

func _witness(t: RefCounted) -> void:
	var hold: int = t.core.gates.acquire(OWNER,_rig.scope,["simulation","input","save"])
	var emitters := {}
	for bucket: Array in _rig._cells.values():
		for source: Dictionary in bucket: emitters[source.id] = source
	var saved := _state()
	var comparisons := {}
	for label: String in ["replacement","shadow"]:
		var event := _replacement if label == "replacement" else _switch
		var row: Dictionary = _changes.filter(func(c): return c.draw == event.draw).front()
		t.check("preserved recorded transition pose "+label,row.camera,str(event.after.pose))
		if not t.result().ok: break
		_camera.global_transform = event.before.pose
		_apply(event.before,emitters)
		await t.frames(4)
		await t._capture(label+"-before")
		_camera.global_transform = event.after.pose
		await t.frames(4)
		var control: Image = await t._capture(label+"-prior-lights")
		_apply(event.after,emitters)
		await t.frames(4)
		var after: Image = await t._capture(label+"-after")
		t.check("fixed camera for "+label,true,_camera.global_transform.is_equal_approx(event.after.pose))
		if control.is_empty() or after.is_empty(): break
		var changed := 0
		var lost := 0
		var total := 0
		for x in range(0,after.get_width(),4):
			for y in range(0,after.get_height(),4):
				var delta := after.get_pixel(x,y).get_luminance()-control.get_pixel(x,y).get_luminance()
				changed += int(absf(delta) > 0.04)
				lost += int(delta < -0.04)
				total += 1
		comparisons[label] = {"draw":event.draw,"changed":changed,"darker":lost,"samples":total,
			"before":str(event.before.pose),"after":str(event.after.pose)}
	t.observations.witness = comparisons
	_apply(saved,emitters)
	_camera.global_transform = saved.pose
	t.check("transition witness released",true,t.core.gates.release(hold,OWNER))
	t.check("live selection and view restored",true,_state() == saved)

extends RefCounted
## Native exterior save. Reach the bank and turn uphill using stock viewport inputs.
func _turn(h: RefCounted, yaw: float, pitch: float) -> void:
	var event := InputEventMouseMotion.new()
	var view: Variant = h.shell.view
	event.relative = Vector2(wrapf(yaw-view.facing.x,-180,180)/view._response.mouse_x,(pitch-view.facing.y)/view._response.mouse_y)
	event.position = h.host.get_viewport_rect().get_center()
	h.host.get_viewport().push_input(event,true)
	await h.frames(4)

func run(h: RefCounted) -> void:
	var read: bool = h.stage.ends_with("-read")
	var identity: Dictionary = h.expected["grip" if read else "outside"].identity
	await h.load_slot(identity)
	h.player = h.core.saves.current_character()
	h.check("fresh outdoor load",true,h.core.snapshot().ready and h.player==identity.character)
	if not h.result().ok:
		h.observations.load_failure = h.core.operation_details()
		return
	if not await h.origin_cases._settle(h): return
	var w: RefCounted = h.core.world
	var a: Node3D = h.shell.placement
	var g: RefCounted = h.shell.ground
	var c: RefCounted = g.climbing
	var bed: RefCounted = w.residency._window.coverage
	# An ordinary origin-ground writer can reproduce the same shoreline
	# without retaining a player's save. Stay within the floating origin
	# placement bounds and let WORLD settle each setup hop.
	var stock: bool = not read and h.expected.has("arch")
	if stock:
		h.observations.placements = []
		for point in [Vector3(40,0,-43),Vector3(-160,0,-390),Vector3(-160,0,-465.2),Vector3(-257.5,0,-721.25),Vector3(-368.54584,0,-849.97302)]:
			var ground: Dictionary = bed.at(point+w.spatial.translation)
			var seam: bool = is_equal_approx(point.z,-465.2)
			if not await h.origin_cases._place(h,point.x,point.z,0 if seam else 53.7,0.61+0.301/ground.normal.y): return
			if not await h.origin_cases._settle(h): return
			if seam:
				# Cross into the coastal climate on foot so the daily weather
				# is established before the eventual native grip save.
				if not await h.origin_cases._walk(h,"north to shore",Vector3.FORWARD,4,KEY_W,1): return
				if not await h.origin_cases._settle(h): return
				h.check("current coast climate",true,h.core.climate.current_outside(h.core.snapshot().session))
				if not h.result().ok: return
	var start: Vector3 = a.frame_position()
	var forward: Vector3 = a._state.forward
	h.observations.start = [start,forward,w.spatial.translation,bed.at(start),c.state.duplicate(true)]
	if not read:
		if h.rendered: await h.capture(h.host,"shore")
		if h.rendered: await h.frames(2)
		h.key(KEY_W,true)
		var approach := []
		var origin: Vector3 = start-w.spatial.translation
		var checks_before: int = c.state.check_sequence
		for i in (720 if stock else 395):
			await h.frames(1)
			approach.append(h.shell.update_costs.player_motion_usec)
			if stock and (a.frame_position()-w.spatial.translation-origin).dot(forward)>=35.84: break
		h.observations.approach_us = approach
		h.key(KEY_W,false)
		await h.frames(8)
		var slope: Dictionary = bed.at(a.frame_position())
		h.observations.slope = [a.frame_position(),slope,c.state.duplicate(true)]
		h.check("dry steep bank without unintended grip",true,slope.available and slope.water.is_empty() and slope.normal.y<0.707 and not c.active() and c.state.check_sequence==checks_before and not a.air.airborne)
		if not h.result().ok: return
		await _turn(h,179,-25)
		h.observations.facing = h.shell.view.facing
		h.check("looking uphill",true,absf(h.shell.view.facing.x-179)<0.1)
		if not h.result().ok: return
	if read:
		h.check("grip restored without a new roll",true,c.state.mode=="secure" and c.state.check_sequence==h.expected.checks and c.state.phase==h.expected.phase and start==preload("res://scripts/save/native_context.gd").unpack(h.expected.pose))
		if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"approach")
	if h.rendered: await h.frames(2)
	var trace := []
	var costs := []
	h.key(KEY_W,true)
	var count := 240 if not read else 1200
	var before: int = c.state.check_sequence
	var launch := -1
	var exit := -1
	var topped := false
	var last_sequence: int = g._sequence
	var first_gain := 0.0
	var uphill: Vector3 = a.frame_position()
	for i in count:
		await h.frames(1)
		if g._sequence != last_sequence+1 or not g.reason.is_empty():
			h.check("eligible movement each tick",true,false)
			break
		last_sequence = g._sequence
		if not read and i<46: first_gain = maxf(first_gain,a.frame_position().y-uphill.y)
		if c.state.mode=="top-out": topped = true
		costs.append(h.shell.update_costs.player_motion_usec)
		if c.state.mode=="secure" and launch<0: launch=i
		if launch>=0 and not c.active() and exit<0: exit=i
		if i%12==0 or i==239 or exit==i:
			var p: Vector3 = a.frame_position()
			trace.append([i,p,c.state.mode,c.state.entry,c.state.check_sequence,g.last.get("contact_reason",""),bed.at(p).get("normal"),g.last.get("edge_attempt",{})])
		if exit>=0 and i>exit+60: break
	h.key(KEY_W,false)
	h.observations.launch = launch
	h.observations.exit = exit
	h.observations.gain = a.frame_position()-uphill
	h.observations.trace = trace
	h.observations.motion_us = costs
	h.observations.finish = c.state.duplicate(true)
	if h.rendered: await h.capture(h.host,"on-bank")
	if h.rendered: await h.frames(2)
	if read:
		h.check("back to walking above the lip",true,topped and exit>0 and not a.air.airborne and not c.active() and h.observations.gain.y>5 and bed.at(a.frame_position()).normal.y>0.7071 and g.reason=="")
		return
	h.check("deliberate standing grip after entry delay",true,first_gain<0.0001 and launch==46 and c.state.contact.record.get("kind")=="terrain-face" and c.state.mode=="secure" and c.state.check_sequence>before and h.observations.gain.y>3)
	if not h.result().ok: return
	var here: Vector3 = a.frame_position()
	var checks: int = c.state.check_sequence
	await h.frames(62)
	h.check("secure rest without extra checks",true,c.state.mode=="secure" and c.state.check_sequence==checks and a.frame_position()==here)
	if not h.result().ok: return
	h.expected.pose = preload("res://scripts/save/native_context.gd").vector(here)
	h.expected.checks = checks
	h.expected.phase = c.state.phase
	h.shell.pause()
	h.shell.render()
	h.check("settle held activity",true,g.prepare_save_capture(h.core.snapshot().session).ok)
	if not h.result().ok: return
	var saved: Dictionary = a.persistence.capture_records(h.core.provider,h.core.snapshot().session)
	var actual: Dictionary = a.persistence.validate_pose(saved.payload,a._state.ticket) if saved.ok else saved
	h.observations.pose = actual
	h.check("stable exact pose admitted",true,actual.ok)
	if not h.result().ok: return
	saved.payload.player.climb.contact.definition = "0".repeat(64)
	var rejected: Dictionary = a.persistence.validate_pose(saved.payload,a._state.ticket)
	h.check("changed face rejected",true,not rejected.ok and rejected.reason.contains("missing_or_changed_climbing_support"))
	if not h.result().ok or not await h._save("grip"): return
	h.key(KEY_S,true)
	await h.frames(40)
	h.key(KEY_S,false)
	h.check("back down onto supported ground",true,not c.active() and not a.air.airborne and a.frame_position().y<here.y-1 and g.reason.is_empty())

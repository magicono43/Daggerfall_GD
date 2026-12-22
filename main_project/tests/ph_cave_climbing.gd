extends RefCounted
## Real 60 Hz entry and held controls beside the west wall of the opening cave.
const Surface = preload("res://scripts/move/climb_surface.gd")
const CAVE := "placement-00001/record-00286"
const SOLE := Vector3(8.4,0,-40.9)
const WEST := Vector3(-0.977802,0,-0.209532)
const WALL := Vector3(0.965168,-0.160236,0.206822)
const NEXT := Vector3(0.775515,-0.107182,-0.622165)
var t: RefCounted
var a: Node3D
var g: RefCounted
var surface: RefCounted
var climb: RefCounted

static func install(test: RefCounted, mods: RefCounted) -> void:
	preload("res://tests/ph_border_slopes.gd").install_markers(test,mods,{CAVE:[SOLE,WEST.normalized()]})

func arrive() -> bool:
	var entry: Dictionary = t.request_scenario("border-0")
	t.check("marker selected","pending",entry.get("kind"))
	if entry.get("kind") != "pending": return false
	await t.wait_entry()
	t.check("live cave",true,t.core.snapshot().ready)
	if not t.core.snapshot().ready:
		t.observations.failure = t.core._receipts.get(t.core.last_intent.id,{})
		return false
	await t.frames(6)
	var receipt: Dictionary = a._receipts[a._state.handoff_id]
	var support: Dictionary = t.support_observation()
	t.observations.start = [receipt.kind,receipt.anchor,a._actor.position,a._state.forward,support]
	var ready: bool = (Engine.physics_ticks_per_second == 60 and receipt.kind == "exact"
		and receipt.anchor.distance_to(SOLE) < 0.001 and a._actor.position.distance_to(receipt.position) < 0.001
		and support.ok and support.normal.y > 0.9999 and a._state.forward.dot(WEST) > 0.9999
		and not a.air.airborne and not climb.active() and g.reason.is_empty() and not g.last.is_empty())
	t.check("exact flat footing facing west wall",true,ready)
	if not ready: return false
	surface = climb.solver(g.last.posture)
	return true

func run(test: RefCounted) -> void:
	t = test
	a = t.shell.placement
	g = t.shell.ground
	climb = g.climbing
	if not await arrive(): return
	if not verify_seam(): return
	if t.host.fixture.get("play_seconds",0) > 0:
		await t.host.get_tree().create_timer(t.host.fixture.play_seconds).timeout
		if t.core.snapshot().ready: await t.return_title()
		t.check("released manual review",true,a.assembly._committed.is_empty())
		return
	await view_join()
	var token: Dictionary = t.shell.view.reserve_mouse("cave-climb",g.scope,true)
	t.check("fixed heading",true,not token.is_empty())
	if token.is_empty(): return
	await course()
	if RenderingServer.frame_post_draw.is_connected(draw): RenderingServer.frame_post_draw.disconnect(draw)
	t.host.physics_probe = null
	climb.work = null
	t.check("release heading",true,t.shell.view.release_mouse(token))
	await t.return_title()

func verify_seam() -> bool:
	var lower := Vector3(6.45,0,-39.625)
	var upper := Vector3(7.475,6.4,-39.4499)
	var edge := lower.lerp(upper,3.6/6.4)
	for n: Vector3 in [WALL,NEXT]:
		var point := edge+Vector3.UP.cross(n).normalized()*(0.3 if n == WALL else -0.3)
		var hit: Dictionary = surface.ray(point+n,point-n*0.1)
		var valid: bool = (not hit.is_empty() and a.assembly._hit_record(hit.collider,hit.shape) == CAVE
			and hit.position.distance_to(point) < 0.001 and hit.normal.dot(n) > 0.9999)
		# The physics ray may return face_index -1. Check the actual placed
		# collision triangle and both shared vertices independently.
		var face := 17 if n == WALL else 20
		if valid:
			var collision: CollisionShape3D = hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
			var points: PackedVector3Array = collision.get_meta("climb_mesh").points
			var vertices := PackedVector3Array()
			for i in 3: vertices.append(collision.global_transform*points[3*face+i])
			valid = (a.assembly._committed.bindings[CAVE].record.model_id == 60200
				and vertices[1].distance_to(lower if face == 17 else upper) < 0.001
				and vertices[2].distance_to(upper if face == 17 else lower) < 0.001
				and (vertices[2]-vertices[0]).cross(vertices[1]-vertices[0]).normalized().dot(n) > 0.9999)
			t.observations["face_"+str(face)] = [hit.normal,hit.position,vertices]
		t.check("assembled 60200 cave triangle "+str(face),true,valid)
		if not valid: return false
	return true

func view_join() -> void:
	var view: RefCounted = t.shell.view
	if DisplayServer.get_name() != "headless":
		view.place_facing(g.scope,{"version":1,"yaw":-134.0,"pitch":-27.0})
		var panel := PanelContainer.new()
		panel.position = Vector2(14,14)
		var label := Label.new()
		label.text = "Opening cave  /  west wall  /  model 60200\nLeft to 20    ←    angled join    ←    climb up 17"
		panel.add_child(label)
		t.host.add_child(panel)
		await t.capture(t.host,"cave-west")
		panel.free()
	view.place_facing(g.scope,{"version":1,"yaw":rad_to_deg(atan2(WEST.x,-WEST.z)),"pitch":0.0})
	await t.frames(6)

var window := ""
var draw_window := ""
var previous_draw := 0
var steps := 0
var draws := {}
var host_usec := 0

# Count every host step between real post-draw signals, keeping mixed windows
# separate. One window's player times come from startup's existing MOVE timer.
func observe(started: int, _shell: RefCounted) -> void:
	host_usec = Time.get_ticks_usec()-started
	if steps == 0: draw_window = window
	if draw_window != window: draw_window = "mixed"
	steps += 1

func draw() -> void:
	var now := Time.get_ticks_usec()
	if previous_draw > 0 and not draw_window.is_empty():
		if not draws.has(draw_window): draws[draw_window] = []
		if draws[draw_window].size() < 512: draws[draw_window].append([now-previous_draw,steps])
	previous_draw = now
	steps = 0

func summary(values: Array) -> Array:
	values.sort()
	return [values[ceili(values.size()*0.5)-1],values[ceili(values.size()*0.95)-1],values[-1]]

func practice() -> int:
	return t.core.actors.projection(g.scope,"player").record.progression.practice.climbing

func measure(label: String, keys: Array, count: int) -> Dictionary:
	window = label
	var start: Vector3 = a._actor.position
	var rng: Dictionary = t.core.randomness.snapshot().sources.climbing
	var stats := {"start":start,"ticks":count,"blocked":0,"stationary":0,"changes":0,"metres":0.0,"secure":true,
		"practice":practice(),"checks":climb.state.check_sequence,"top_out":0,"peak":0.0}
	var metrics := {}
	for key: Key in keys: t.key(key,true)
	for tick in count:
		var w := Surface.Work.new()
		climb.work = w
		var before: Vector3 = a._actor.position
		var normal: Vector3 = climb.state.contact.normal
		await t.frames(1)
		var distance := before.distance_to(a._actor.position)
		if normal.dot(climb.state.contact.get("normal",Vector3.ZERO)) < 0.95: stats.changes += 1
		var row := {"player_us":t.shell.update_costs.player_motion_usec,"host_us":host_usec,
			"follow_us":w.follow_usec,"follows":w.follows,"fragments":w.fragments,"attempts":w.attempts,
			"probes":w.probes,"rays":w.rays,"routes":w.routes,"joins":w.joins,"bridges":w.bridges,"redirects":w.redirects,"rounded":w.rounded}
		for field: String in row:
			if tick == 0: metrics[field] = []
			metrics[field].append(row[field])
		if tick == 0: stats.first = distance
		if distance < 0.00001: stats.stationary += 1
		if g.last.get("blocked",false): stats.blocked += 1
		if g.last.has("edge_attempt"):
			stats.top_out += 1
			stats.edge = g.last.edge_attempt.get("reason","accepted")
		if w.redirects > 0 or (stats.blocked == 1 and g.last.get("blocked",false)):
			stats.transition = [tick,a._actor.position,climb.state.contact.get("point"),row]
		stats.metres += distance
		stats.peak = maxf(stats.peak,distance)
		if climb.state.mode != "secure" or not g.reason.is_empty() or w.probes == 0:
			stats.secure = false
			break
	for key: Key in keys: t.key(key,false)
	climb.work = null
	stats.end = a._actor.position
	stats.contact = climb.state.contact
	stats.checks = climb.state.check_sequence-stats.checks
	stats.practice = practice()-stats.practice
	stats.rng_changed = rng != t.core.randomness.snapshot().sources.climbing
	for field: String in metrics: stats[field] = summary(metrics[field])
	t.observations[label] = stats
	return stats

func course() -> void:
	t.key(KEY_W,true)
	for i in 110:
		await t.frames(1)
		if climb.active(): break
	t.key(KEY_W,false)
	t.observations.grip = [a._actor.position,climb.state.duplicate(true),g.reason]
	var c: Dictionary = climb.state.contact
	var valid: bool = (climb.state.mode == "secure" and climb.state.check_sequence == 1
		and c.record.placement+"/"+c.record.record == CAVE and c.normal.dot(WALL) > 0.999
		and absf(c.offset-0.6) < 0.001 and a._actor.position.distance_to(Vector3(7.35006,0.93062,-41.14637)) < 0.01)
	t.check("real upper-cap grip on west wall",true,valid)
	if not valid: return
	t.host.physics_probe = self
	if DisplayServer.get_name() != "headless": RenderingServer.frame_post_draw.connect(draw)
	for stage in [["warm",[KEY_W],12],["ascent",[KEY_W],120],["idle",[],90],
			["approach",[KEY_W],114],["ceiling",[KEY_W],120],["reverse",[KEY_S],110],
			["left",[KEY_A],52],["seam",[KEY_A],108],["return",[KEY_D],140],["diagonal",[KEY_W,KEY_A],108]]:
		if stage[0] == "seam":
			var ready: bool = (a._actor.position.distance_to(Vector3(7.41143,2.98586,-39.82495)) < 0.001
				and climb.state.contact.normal.dot(WALL) > 0.9999)
			t.check("at the upper cap approach to 17 / 20",true,ready)
			if not ready: return
		var stats := await measure(stage[0],stage[1],stage[2])
		t.check(stage[0]+" secure, capped, practice per check",true,stats.secure and stats.peak <= 0.02462 and stats.practice == stats.checks)
		if not stats.secure: return
	window = ""
	await t.frames(3)
	for phase: String in draws:
		var samples: Array = draws[phase]
		var intervals := samples.map(func(row): return row[0])
		var ticks := samples.map(func(row): return row[1])
		t.observations["frames_"+phase] = {"draws":samples.size(),"interval_us":summary(intervals),"ticks":summary(ticks),
			"multiple":ticks.filter(func(n): return n > 1).size(),"max_interval_ticks":samples[samples.find_custom(func(row): return row[0] == intervals[-1])][1]}
	var ceiling: Dictionary = t.observations.ceiling
	var tangent := WALL.cross(Vector3.UP.cross(WALL)).normalized()
	t.check("held into solid ceiling, no practice or RNG",true,ceiling.blocked == 120 and ceiling.stationary == 120
		and ceiling.top_out == 120 and ceiling.checks == 0 and not ceiling.rng_changed
		and not surface.route(ceiling.end,ceiling.end+tangent*0.015))
	t.check("due preview and placement stop at the blocked prefix",true,ceiling.follows[0] == 2
		and ceiling.attempts[-1] <= 2 and ceiling.rays[-1] <= 7 and ceiling.routes[-1] <= 4)
	var idle: Dictionary = t.observations.idle
	t.check("release holds and reverse responds",true,idle.stationary == 90 and idle.follows[-1] == 0
		and idle.checks == 0 and not idle.rng_changed and t.observations.reverse.first > 0.02)
	var ascent: Dictionary = t.observations.ascent
	t.check("ordinary W, two fragments and at most one preview",true,ascent.metres > 2.95
		and ascent.checks == 2 and ascent.rng_changed and ascent.fragments[-1] <= 3)
	for label: String in ["seam","return","diagonal"]:
		var crossing: Dictionary = t.observations[label]
		var goal := WALL if label == "return" else NEXT
		t.check(label+" single change of face at climbing speed",true,crossing.changes == 1 and crossing.blocked == 0
			and crossing.stationary == 0 and crossing.contact.normal.dot(goal) > 0.999 and crossing.metres > 0.0245*crossing.ticks)
		t.check(label+" bounded continuation and clearance work",true,crossing.attempts[-1] <= 5
			and crossing.rays[-1] <= 10 and crossing.probes[-1] <= 10 and crossing.routes[-1] <= 4)
	for label: String in ["ascent","idle","seam","ceiling"]:
		if DisplayServer.get_name() != "headless": t.check(label+" captured draws",true,draws.has(label) and draws[label].size() < 512)

extends RefCounted
## Simulated viewport keys on assembled PH geometry. No planner or pose writes.
const RAT := "placement-00001/record-00102"
const THIEF := "placement-00001/record-00376"
const UPPER := "placement-00004/record-00011"
const LOWER := "placement-00004/record-00050"
const TURN := "placement-00004/record-00048"
# Marker sole, lower landing floor, heading. 11 and 50 share a tilted tread.
const FLIGHTS := {
	RAT:[Vector3(18.5,6.4,-16),Vector3(25.95,0,-16),Vector3.RIGHT],
	THIEF:[Vector3(24.9,6.4,-35.2),Vector3(32.35,0,-35.2),Vector3.RIGHT],
	UPPER:[Vector3(54.4,32,-18.5),Vector3(54.4,19.2,-32.4),Vector3.FORWARD],
	TURN:[Vector3(56.9,19.2,-35.2),Vector3(64.4,12.8,-35.2),Vector3.RIGHT]
}
const JUNCTION := Vector3(60.8,12.875,-24.8)

static func markers() -> Dictionary:
	var rows := {}
	for id: String in FLIGHTS:
		var dir: Vector3 = FLIGHTS[id][2]
		rows[id] = [FLIGHTS[id][0],dir]
		rows[id+" offset"] = [FLIGHTS[id][0]+dir.cross(Vector3.UP)*0.2,dir]
	rows[TURN][0].y += 0.025 # Clear the marker cast tolerance at the elbow.
	rows[TURN+" offset"][0].y += 0.025
	rows.bottom = [FLIGHTS[RAT][1],Vector3.RIGHT]
	rows.junction = [JUNCTION,Vector3.BACK]
	return rows

var t: RefCounted
var a: Node3D
var g: RefCounted
var rendered := false
var probe := false
var feedback := {}
var cues := 0
var motion := {}
var draws := []
var images := []
var capture_views := false
var health_events := []
var progress := 0.0

func _noise(value: Dictionary) -> void: feedback = value
func _cue(value: Dictionary) -> void:
	if value.kind=="step": cues += 1
func _commit(value: Dictionary) -> void: motion = value

func _vital(value: Dictionary) -> void:
	if value.actor=="player" and value.pool=="health" and value.applied>0:
		health_events.append([value.caller,value.action,value.attribution,value.applied])

func _draw() -> void:
	draws.append([g._sequence,Time.get_ticks_usec(),t.shell.view.camera.global_position])
	if capture_views and images.size()<3 and progress>0.2+images.size()*0.29:
		images.append(t.host.get_viewport().get_texture().get_image())

func _start(key: String) -> bool:
	var routes := markers()
	var start := Time.get_ticks_usec()
	if not t.start_scenario("border-"+str(routes.keys().find(key))): return false
	await t.wait_entry()
	t.check(key+" live entry",true,t.core.snapshot().ready)
	if not t.core.snapshot().ready:
		t.observations.failure = t.core._receipts.get(t.core.last_intent.id,{})
		return false
	await t.frames(6)
	var receipt: Dictionary = a._receipts[a._state.handoff_id]
	var ok: bool = absf(a._actor.position.y-g.last.base.y-0.9)<0.001 and is_equal_approx(a._shape.shape.radius,0.30) and receipt.kind=="exact" and receipt.anchor.distance_to(routes[key][0])<0.001 and a._state.forward.dot(routes[key][1])>0.9999 and t.support_observation().ok and not a.air.airborne and g.reason.is_empty()
	t.observations[key+" arrival"] = [receipt.kind,receipt.anchor,receipt.position,a._actor.position,t.shell.view.facing,Time.get_ticks_usec()-start]
	t.check(key+" exact supported marker",true,ok)
	return ok

func _ray(start: Vector3, end: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(start,end,1,[a._actor.get_rid()])
	return a._actor.get_world_3d().direct_space_state.intersect_ray(query)

func _survey() -> void:
	var rows := {}
	for shape: CollisionShape3D in t.shell.dungeon_assembly._live.find_children("*","CollisionShape3D",true,false):
		var id: String = shape.get_meta("scoped_record","")
		if not FLIGHTS.has(id) and id!=LOWER: continue
		var faces := []
		var points: PackedVector3Array = shape.shape.get_faces()
		for i in range(0,points.size(),3):
			var b: Vector3 = shape.global_transform*points[i]
			var c: Vector3 = shape.global_transform*points[i+1]
			var d: Vector3 = shape.global_transform*points[i+2]
			var normal := (d-b).cross(c-b).normalized()
			if normal.y > 0.01: faces.append([b,c,d,normal])
		rows[id] = faces
	t.observations.treads = rows
	for id: String in [RAT,THIEF,UPPER,LOWER,TURN]:
		t.check(id+" transformed upward triangles",40 if id in [RAT,THIEF] else 32,rows.get(id,[]).size())
	var residents := {}
	for source: Dictionary in t.core.world.population.state.sources.values():
		var key: String = source.identity.placement+"/"+source.identity.record
		if key not in ["placement-00001/record-00117","placement-00001/record-00299","placement-00004/record-00000","placement-00004/record-00001"]: continue
		var pose: Dictionary = t.core.enemies.placement.sensory_pose(g.scope,source.actor,t.core.world._ticket)
		residents[key] = [source.archetype,pose.get("position")]
		t.check(key+" live occupancy rejects a player capsule",true,pose.ok and not a._current_actor_volume(a._shape.shape,pose.position,g.profile.surface.motion_margin))
	t.observations.residents = residents
	var doors := {}
	for key: String in t.shell.dungeon_assembly.mechanism_owner()._states:
		var door: Dictionary = t.shell.dungeon_assembly.mechanism_owner()._states[key]
		if door.ordinary and key.begins_with("placement-00004/"):
			doors[key] = door.node.global_transform*door.centre
	t.observations.doors = doors
	t.observations.turn = []
	for x in [54.4,55.0,56.5,56.9,57.2,57.5,64.2,64.4,64.8,65.4]:
		var start := Vector3(x,20 if x<60 else 14,-35.2)
		var hit := _ray(start,start-Vector3.UP*2)
		t.observations.turn.append([x,hit.get("position"),a.assembly._hit_record(hit.collider,hit.shape) if not hit.is_empty() else ""])

const PACKAGE := "stairs.review"
func _install_limit(limit: float, path: String) -> void:
	var surface: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/ground.json")).entries[0].value.surface
	surface.step_down = limit
	t.write(path,JSON.stringify({"domain":"move.ground","path":"policy","operation":"patch","entries":[{"id":"player","value":{"surface":surface}}]}))

func prepare(test: RefCounted, classic: String) -> bool:
	t = test
	var controller: RefCounted = t.host.controller
	var mods: RefCounted = controller.mods
	var registry: RefCounted = controller.providers.definitions
	var mod: bool = t.movement_focus=="descent-mod"
	var loose: bool = t.movement_focus=="descent-loose"
	var writing: bool = t.stage=="movement-review"
	var file: String = mods.root.path_join("Mods/Stairs/surface.json")
	var start := Time.get_ticks_usec()
	if writing:
		preload("res://tests/ph_border_slopes.gd").install_markers(t,mods,markers())
		if mod or loose:
			var package: Dictionary = t.manifest(PACKAGE)
			package.capabilities = ["data.ground-motor-v1"]
			package.content = ["surface.json"]
			t.write(file.get_base_dir().path_join("mod.json"),JSON.stringify(package))
			_install_limit(0.51 if mod else 0.2,file)
			if loose: _install_limit(0.45,mods.root.path_join("Overrides/step.json"))
			mods.rescan()
			mods.edit(PACKAGE,"toggle")
		t.check("isolated marker profile",true,mods.save_profile().ok)
	controller.select_folder(classic)
	if writing and mod:
		var rejected: Dictionary = controller.prepared_content
		t.observations.rejection = rejected.get("issues",[])
		var attributed: bool = not rejected.ok and registry.content_ticket()<0 and rejected.issues.any(func(issue): return issue.provider.provider==PACKAGE and issue.provider.file=="surface.json" and issue.reason.contains("step_down"))
		t.check("bad limit attributed before publication",true,attributed)
		if not attributed: return false
		t.check("failed candidate rejected",false,registry.check_commit(rejected.ticket,mods).ok)
		_install_limit(0.2,file)
		mods.rescan()
		controller.check_content()
		t.check("rebuild rejects stale ticket",false,registry.check_commit(rejected.ticket,mods).ok)
	t.check("prepared content",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok:
		t.observations.failure = controller.prepared_content.get("issues",[])
		return false
	controller.continue_to_menu("run")
	t.host.render()
	t.shell.synchronize_startup()
	t.observations.prepare_usec = Time.get_ticks_usec()-start
	var record: Dictionary = registry.query("move.ground","policy","player").record
	t.observations.surface = [record.identity,record.fields.surface,record.value.surface]
	t.check("stable player motor","@shipped/ground-motor-v1",record.identity.package)
	t.check("surface winner","@loose" if loose else PACKAGE if mod else record.identity.package,record.fields.surface.provider)
	t.check("content locked","locked",registry.preparation_gate().kind)
	t.check("down limit only",[0.5,0.45 if loose else 0.2 if mod else 0.5],[record.value.surface.step_up,record.value.surface.step_down])
	return controller.menu_entered

static func measured_motion(m: Dictionary, delta: Vector3, seconds: float) -> bool:
	return (m.get("surface_distance",INF)<=m.get("requested_displacement",Vector3.ZERO).length()+0.0001
		and m.get("performed_velocity",Vector3.INF).distance_to(delta/seconds)<0.001)

func _travel(id: String, running: bool, reverse := false, pause := false) -> bool:
	var heading: Vector3 = FLIGHTS[id][2]
	var direction := -heading if reverse else heading
	var start: Vector3 = a._actor.position
	var end: Vector3 = FLIGHTS[id][0 if reverse else 1]
	var length := (end-start).dot(direction)
	var action := KEY_S if reverse else KEY_W
	var gait := "run" if running else "walk"
	var label := id+(" offset" if absf((start-FLIGHTS[id][0]).cross(direction).y)>0.15 else "")+" "+gait+(" reverse" if reverse else " resume" if pause else " down")
	var row := {"start":start,"gait":gait,"ticks":[],"camera_max_dy":0.0,"lane":0.0,"clearance":INF,"support":0,"routes":0,"redirects":0,"surface":0.0,"correction":0.0,"treads":{}}
	t.observations[label] = row
	var initial: Dictionary = t.core.actors.activity_projection(g.scope,"player")
	health_events = []
	t.core.actors.vital_committed.connect(_vital)
	var floor_y: float = start.y-0.91
	row.risers = {}
	row.minimum_progress = INF
	var landing_count: int = t.landings.size()
	var prior_steps: int = g.feedback.steps
	var prior_phase: float = g.feedback.phase
	var previous_eye: float = g.last.view_position.y
	var witness := rendered and not reverse and not pause
	capture_views = witness and not running
	progress = 0
	draws = []
	images = []
	cues = 0
	if witness: RenderingServer.frame_post_draw.connect(_draw)
	if running: t.key(KEY_SHIFT,true)
	t.key(action,true)
	var valid := true
	var pauses := 0
	var last: Vector3 = start
	for i in 280:
		var sequence: int = g._sequence
		if probe: a.ground_sample = {"support":0,"routes":0,"volumes":0,"contacts":[],"detail":[]}
		await t.frames(1)
		var sample: Variant = a.ground_sample
		a.ground_sample = null
		if not t.core.snapshot().ready or not g.reason.is_empty() or g._sequence!=sequence+1 or motion.get("sequence")!=g._sequence:
			row.failure = [g.reason,t.core.snapshot(),g._sequence,sequence]
			valid = false
			break
		var pos: Vector3 = motion.position
		var delta := pos-last
		var amount := (pos-start).dot(direction)
		progress = amount/length
		var requested: Vector3 = motion.get("requested_displacement",Vector3.ZERO)
		var surface: float = motion.get("surface_distance",0.0)
		var correction: float = motion.get("stair_correction",0.0)
		var floor_hit := _ray(pos,pos+Vector3.DOWN*1.8)
		var ceiling := _ray(pos,pos+Vector3.UP*6)
		var support: Dictionary = t.support_observation()
		var source := ""
		if not floor_hit.is_empty():
			source = a.assembly._hit_record(floor_hit.collider,floor_hit.shape)
			if not reverse and floor_y-floor_hit.position.y>0.15:
				row.risers[source] = row.risers.get(source,0)+1
			floor_y = floor_hit.position.y
			if not ceiling.is_empty(): row.clearance = minf(row.clearance,ceiling.position.y-floor_hit.position.y)
			if source not in row.treads: row.treads[source] = [i,pos,floor_hit.position]
		row.camera_max_dy = maxf(row.camera_max_dy,absf(motion.view_position.y-previous_eye))
		row.minimum_progress = minf(row.minimum_progress,delta.dot(direction))
		row.lane = maxf(row.lane,absf(direction.cross(pos-start).y))
		row.surface += surface
		row.correction += correction
		row.ticks.append([i,pos,motion.view_position,source,delta.dot(direction),surface,correction,motion.get("contact_reason",""),t.shell.update_costs.player_motion_usec])
		if probe:
			for key in ["support","routes","redirects"]: row[key] += sample.get(key,0)
			if not row.has("lip") and absf(correction)>0.02: row.lip = sample
		var moving: bool = requested.dot(direction)>0.001 and delta.dot(direction)>0.0001 and motion.gait.gait==gait
		var grounded: bool = support.ok and not floor_hit.is_empty() and not a.air.airborne and not motion.get("handoff_pending",false) and motion.posture.actual=="standing"
		var paid: bool = measured_motion(motion,delta,1.0/60.0) and surface>0 and feedback.get("sequence")==g._sequence and absf(feedback.metres-surface)<0.00001
		if not moving or not grounded or not paid:
			row.failure = [i,moving,grounded,paid,requested,motion.gait.gait,motion.get("contact_reason"),sample]
			valid = false
			break
		previous_eye = motion.view_position.y
		last = pos
		if progress>=1: break
		if pause and ((pauses==0 and progress>=(0.25 if id==UPPER else 0.45)) or (id==UPPER and pauses==1 and progress>=0.75)):
			t.key(action,false)
			for tick in 10:
				await t.frames(1)
				valid = valid and a._actor.position.distance_to(pos)<0.0001 and not a.air.airborne and g.last.surface_distance==0
				row.camera_max_dy = maxf(row.camera_max_dy,absf(g.last.view_position.y-previous_eye))
				previous_eye = g.last.view_position.y
			row["stop"+str(pauses)] = pos
			t.key(action,true)
			pauses += 1
	t.key(action,false)
	if running: t.key(KEY_SHIFT,false)
	if witness:
		RenderingServer.frame_post_draw.disconnect(_draw)
		row.draws = draws
		t.check(label+" rendered motion sampled",true,draws.size()>2 and (not capture_views or images.size()==3))
		for i in images.size():
			t.check(label+" moving view "+str(i),OK,images[i].save_png(t.sandbox.path_join(id.right(5)+"-"+str(i)+".png")))
		images.clear()
	for tick in 3:
		await t.frames(1)
		if g.last.has("view_position"):
			row.camera_max_dy = maxf(row.camera_max_dy,absf(g.last.view_position.y-previous_eye))
			previous_eye = g.last.view_position.y
	row.end = a._actor.position
	row.cues = cues
	var arrived: bool = progress>=1 and progress<1.03 and absf(row.end.y-end.y-0.91)<0.003 and row.lane<0.01 and row.treads.has(id) and (id!=UPPER or row.treads.has(LOWER))
	t.check(label+" forward each eligible tick, grounded and paid",true,valid and pauses==((2 if id==UPPER else 1) if pause else 0))
	t.check(label+" reaches same lane landing",true,arrived)
	t.check(label+" camera step under 18 cm",true,row.camera_max_dy<0.18)
	var settled: Dictionary = g.retry_activity()
	var final: Dictionary = t.core.actors.activity_projection(g.scope,"player")
	t.core.actors.vital_committed.disconnect(_vital)
	# A live thief can reach the foot. Reconcile only confirmed enemy
	# melee against health. Any landing or unexplained change still fails.
	row.health_events = health_events
	var melee := 0
	for event: Array in health_events:
		if event[0]=="combat-physical" and event[1]=="damage" and event[2].cause=="physical-melee":
			melee += event[3]
	t.check(label+" no fall, movement damage or recovery",true,t.landings.size()==landing_count and final.current.health==initial.current.health-melee and g.reason.is_empty())
	row.activity = [initial.current.fatigue,final.current.fatigue,initial.practice.get("running",0),final.practice.get("running",0)]
	t.check(label+" performed running practice and released activity",true,settled.ok and g._pending.is_empty() and (final.practice.get("running",0)>initial.practice.get("running",0) if running else final.practice.get("running",0)==initial.practice.get("running",0)))
	if not reverse:
		var landing: String = {RAT:"00001/record-00100",THIEF:"00001/record-00293",UPPER:"00004/record-00049",TURN:"00004/record-00047"}[id]
		t.check(label+" lower floor source","placement-"+landing,row.ticks.back()[3] if not row.ticks.is_empty() else "")
		t.check(label+" fatigue and downward correction",true,final.current.fatigue<initial.current.fatigue and row.correction<0.0)
		t.check(label+" each measured riser",16,row.risers.get(id,0))
		if id==UPPER: t.check(label+" lower flight risers",16,row.risers.get(LOWER,0))
	t.check(label+" stride cues from voluntary metres",true,cues>0 and cues==g.feedback.steps-prior_steps and cues==floori(prior_phase+row.surface/g.feedback.policy.strides[gait]))
	print(label," ",row.end," ",row.get("failure",[]).slice(0,7)," camera ",row.camera_max_dy)
	return valid and arrived

func _save() -> void:
	t.core.saves.terminal.connect(t._record_save_terminal)
	var identity: Dictionary = await t.save_named("Stair landing")
	t.check("native generation",true,not identity.is_empty())
	var pose: Vector3 = a.frame_position()
	var actor: Dictionary = t.core.actors.activity_projection(g.scope,"player")
	t.write(t.sandbox.path_join("descent.json"),JSON.stringify({"identity":identity,"position":[pose.x,pose.y,pose.z],"practice":actor.practice}))
	await t.return_title()

func _restore() -> bool:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(t.sandbox.path_join("descent.json")))
	await t.load_slot(expected.identity)
	t.check("stock Load Game",true,t.core.snapshot().ready)
	if not t.core.snapshot().ready: return false
	var point := Vector3(expected.position[0],expected.position[1],expected.position[2])
	t.check("same practice",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.practice,t.core.actors.activity_projection(g.scope,"player").practice))
	await t.frames(8)
	t.check("exact stationary support without replay",true,a.frame_position().distance_to(point)<0.0001 and t.support_observation().ok and t.landings.is_empty() and not a.air.airborne and g.reason.is_empty())
	return true

func _policy_course() -> void:
	var restricted: bool = t.movement_focus=="descent-mod"
	if t.stage=="movement-review":
		if not await _start(RAT): return
		t.check("entry tuning",t.host.controller.providers.definitions.query("move.ground","policy","player").record.value.surface,g.profile.surface)
		await _save()
		return
	if not await _restore(): return
	t.check("restored tuning",t.host.controller.providers.definitions.query("move.ground","policy","player").record.value.surface,g.profile.surface)
	if restricted:
		var handoffs := 0
		var airborne := 0
		var ticks := []
		t.key(KEY_W,true)
		for i in 50:
			await t.frames(1)
			handoffs += int(g.last.get("handoff_pending",false))
			airborne += int(a.air.airborne)
			ticks.append([a.frame_position(),handoffs,a.air.airborne,g.reason])
			if not t.landings.is_empty() or not g.reason.is_empty(): break
		t.key(KEY_W,false)
		t.observations.departure = [ticks,t.landings]
		t.check("first 25 cm riser hands off once",true,handoffs==1 and airborne>0 and t.landings.size()==1 and t.landings[0].damage==0 and not a.air.airborne and g.reason.is_empty())
	else:
		await _travel(RAT,false)
	await t.return_title()
	if await _start("bottom"):
		await _travel(RAT,false,true)
		await t.return_title()

func run(test: RefCounted) -> void:
	t = test
	a = t.shell.placement
	g = t.shell.ground
	rendered = DisplayServer.get_name()!="headless"
	probe = t.movement_focus=="descent-probe"
	t.check("physics cadence",60,Engine.physics_ticks_per_second)
	g.committed.connect(_commit)
	g.feedback.noise_distance.connect(_noise)
	g.feedback.cue.connect(_cue)
	if t.movement_focus in ["descent-save","descent-mod","descent-loose"]:
		await _policy_course()
	else:
		await _flights()
		await _controls()
	g.committed.disconnect(_commit)
	g.feedback.noise_distance.disconnect(_noise)
	g.feedback.cue.disconnect(_cue)

func _flights() -> void:
	for id: String in FLIGHTS:
		for running in [false,true]:
			if not await _start(id+(" offset" if running else "")): return
			if id==RAT and not running: _survey()
			t.shell.view.place_facing(g.scope,{"version":1,"yaw":90.0 if FLIGHTS[id][2]==Vector3.RIGHT else 0.0,"pitch":32.0})
			await t.frames(3)
			# Frame readback resumes after drawing. Rejoin physics_frame
			# before pressing a key so each sample spans exactly one tick.
			if rendered and not running:
				await t.capture(t.host,id.right(5)+"-top")
				await t.frames(1)
			if await _travel(id,running):
				if rendered and not running:
					await t.capture(t.host,id.right(5)+"-bottom")
					await t.frames(1)
				# The thief can reach the foot during a Walk return.
				# Reverse from the earlier Run arrival while the lane is clear.
				if id!=THIEF or running: await _travel(id,running,true)
			await t.return_title()
			t.check(id+" retired",true,g.last.is_empty())
		if not await _start(id): return
		await _travel(id,false,false,true)
		await t.return_title()

func _controls() -> void:
	if not await _start(RAT): return
	# Disposable 1.40 m opening on the approach. Leave the production
	# collision layers, standing body and posture provider in place.
	var root := Node3D.new()
	t.host.add_child(root)
	t.fixture_box(root,Vector3(0.4,0.2,2),Vector3(19.25,7.9,-16))
	await t.frames(2)
	t.key(KEY_W,true)
	await t.frames(15)
	t.key(KEY_W,false)
	var stopped: Vector3 = a.frame_position()
	t.check("low ceiling blocks standing",true,stopped.x>18.55 and stopped.x<18.8 and g.last.posture.actual=="standing" and g.last.surface_distance==0 and not a.air.airborne)
	t.key(KEY_CTRL,true)
	await t.frames(3)
	t.key(KEY_W,true)
	await t.frames(10)
	t.key(KEY_W,false)
	t.check("deliberate crouch enters low opening",true,g.last.posture.actual=="crouched" and a.frame_position().x>19.05 and not a.air.airborne)
	t.key(KEY_CTRL,false)
	root.free()
	await t.frames(2)
	await t.support_boundary_checks()

	await t.return_title()
	if not await _start("junction"): return
	if rendered:
		await t.capture(t.host,"junction-south")
		t.shell.view.place_facing(g.scope,{"version":1,"yaw":90.0,"pitch":0.0})
		await t.capture(t.host,"junction-east")
	await t.return_title()


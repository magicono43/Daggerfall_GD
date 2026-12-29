extends RefCounted
## MOVE-007. All motion after checked coordinate setup comes from viewport input.
const Context = preload("res://scripts/save/native_context.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
var h: RefCounted
var course: RefCounted
var coverage: RefCounted
var probe := false
var ticks := 0
var draws := []
var capture := ""
var landings := []

func run(test: RefCounted, terrain: RefCounted) -> void:
	h = test
	course = terrain
	coverage = h.core.world.residency._window.coverage
	probe = FileAccess.file_exists(h.sandbox.path_join("slope-probe"))
	h.observations.legs = {}
	h.shell.ground.landed.connect(_land)
	if h.stage.ends_with("ramps") or h.stage.begins_with("origin-slopes"):
		await _ramps()
	else:
		await _stock()
	h.shell.ground.landed.disconnect(_land)
	h.observations.landings = landings

func _land(outcome: Dictionary) -> void:
	landings.append(outcome)

func _draw() -> void:
	if capture!="" and ticks>=72:
		var image: Image = h.host.get_viewport().get_texture().get_image()
		h.check("moving viewport "+capture,true,not image.is_empty() and image.save_png(h.sandbox.path_join(capture+".png"))==OK)
		capture = ""
	draws.append([ticks,Time.get_ticks_usec(),h.shell.view.camera.global_position,h.shell.view.committed_eye])

func _position() -> Vector3:
	return h.shell.placement.frame_position()-h.core.world.spatial.translation

# Samples run from physics_frame to physics_frame. Exclude teleport/load, any
# capture readback and the incomplete first/last draw from interval statistics.
func _leg(label: String, keys: Array, count: int, detail := false) -> Dictionary:
	var a: Node3D = h.shell.placement
	var g: RefCounted = h.shell.ground
	var start := _position()
	var last := start
	var seq: int = g._sequence
	var row := {"start":start,"frame":h.core.world.spatial.translation,"yaw":h.shell.view.facing.x,
		"keys":keys,"path":0.0,"budget":0.0,"surface":0.0,"excess":0.0,"side":0.0,"steps":0,
		"idle":0,"air":0,"handoff":0,"support":0,"routes":0,"redirects":0,"lag":0.0,
		"motion_us":[],"contacts":[],"correction":0.0,"reasons":{},"trace":[]}
	ticks = 0
	draws = []
	if h.rendered:
		if label in ["bob off","stock"]: capture = label+"-moving"
		RenderingServer.frame_post_draw.connect(_draw)
	for key: int in keys: h.key(key,true)
	for i in count:
		if probe:
			a.ground_sample = {"support":0,"volumes":0,"routes":0}
			if detail: a.ground_sample.contacts = []
		await h.frames(1)
		ticks += 1
		if g._sequence != seq+ticks or not h.core.gates.simulation() or h.core.world.residency.waiting() or not g.reason.is_empty():
			h.check(label+" continuous eligible ticks",true,false)
			row.failure = [i,g.reason,h.core.snapshot()]
			break
		var m: Dictionary = g.last
		var pos := _position()
		var travel := pos-last
		var request: Vector3 = m.get("requested_displacement",Vector3.ZERO)
		var budget := request.length()
		var lag: float = m.view_position.y-m.base.y-g.profile.surface.standing_eye
		row.lag = maxf(row.lag,absf(lag))
		row.motion_us.append(h.shell.update_costs.player_motion_usec)
		row.air += int(a.air.airborne)
		row.handoff += int(m.get("handoff_pending",false))
		row.path += travel.length()
		row.steps += m.get("steps",0)
		row.surface += m.get("surface_distance",0.0)
		row.budget += budget
		row.idle += int(travel.length() < 0.0001)
		row.excess = maxf(row.excess,travel.length()-budget)
		row.side = maxf(row.side,absf(request.normalized().cross(travel).y))
		row.correction = maxf(row.correction,absf(m.get("stair_correction",0.0)))
		var reason: String = m.get("contact_reason","")
		if reason != "": row.reasons[reason] = row.reasons.get(reason,0)+1
		if probe:
			for key in ["support","routes","redirects"]: row[key] += a.ground_sample.get(key,0)
			if detail and not a.ground_sample.contacts.is_empty() and (i == 0 or travel.length()>budget+0.0001 or m.get("steps",0)>0 or a.ground_sample.contacts.any(func(c): return c[2]!=null and c[2].dot(c[4])<0.99999)):
				if row.contacts.size()<12: row.contacts.append([i,a.ground_sample.contacts])
		if i == 0:
			row.request = request
			row.gait = m.gait.gait
		if detail:
			row.trace.append([i,pos,travel,request,m.get("surface_distance",0),m.get("stair_correction",0),lag,m.cosmetic_offset,m.get("steps",0),m.get("collisions",0),reason])
		last = pos
	for key: int in keys: h.key(key,false)
	a.ground_sample = null
	if h.rendered:
		RenderingServer.frame_post_draw.disconnect(_draw)
		row.draws = draws
	row.end = last
	row.delta = last-start
	h.observations.legs[label] = row
	return row

# A separate, deliberately elevated strip above dry wilderness. Same two
# triangles per quad as WORLD, with shelves at both ends for legal arrivals.
func _strip(x: float, points: Array) -> StaticBody3D:
	var faces := PackedVector3Array()
	for i in range(1,points.size()):
		var a := Vector3(x-6,60+points[i-1].y,-40-points[i-1].x)
		var b := Vector3(x-6,60+points[i].y,-40-points[i].x)
		var span := Vector3.RIGHT*12
		faces.append_array([b,b+span,a+span,b,a+span,a])
	var bed := ConcavePolygonShape3D.new()
	bed.backface_collision = true
	bed.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = bed
	var body := StaticBody3D.new()
	body.add_child(shape)
	coverage.root.add_child(body)
	return body

func _shelf(x: float, along: float, rise: float) -> bool:
	var shift: Vector3 = h.core.world.spatial.translation
	var floor_y: float = coverage.at(Vector3(x,0,-40-along)+shift).local_y-shift.y
	return await course._place(h,x,-40-along,0,60+rise+0.91-floor_y)

# Each tick can contain two differently directed 50 mm-or-shorter
# fragments. The chord is shorter than their sum at a sharp join.
func _travel(label: String, row: Dictionary) -> void:
	h.check(label+" supported and within XYZ budget",true,row.air==0 and row.handoff==0 and row.idle==0 and row.steps==0 and row.side<0.0001 and row.excess<0.0001 and row.path>=row.budget*0.985 and row.surface<=row.budget+0.0001 and row.path<=row.surface+0.004 and row.surface-row.path<0.012)

func _ramps() -> void:
	var modded: bool = h.stage.begins_with("origin-slopes")
	if modded and not _policy(): return
	var x := 116.0
	for angle: float in ([40.0] if modded else [44.9,45.0,45.1,55.0,40.0]):
		var rise := tan(deg_to_rad(angle))*4.0
		x += 14.0
		_strip(x,[Vector2(-12,0),Vector2.ZERO,Vector2(4,rise),Vector2(12,rise)])
		await h.frames(2)
		var tag := str(angle)
		var steep: bool = angle>h.shell.ground.profile.surface.walk_degrees
		if not await _shelf(x,-1.5,0): return
		var up := await _leg(tag+" up",[KEY_W],110,angle==45.0 or angle==55.0)
		var pressure := {}
		var diagonal := {}
		if steep:
			pressure = await _leg(tag+" pressure",[KEY_W],90)
			diagonal = await _leg(tag+" diagonal",[KEY_W,KEY_D],36)
		if not await _shelf(x,5.5,rise): return
		var down := await _leg(tag+" down",[KEY_S],55,true)
		var rest := await _leg(tag+" rest",[],12)
		var retry := {}
		var contour := {}
		if steep:
			retry = await _leg(tag+" retry",[KEY_W],28)
			contour = await _leg(tag+" contour",[KEY_A],16)
		var finish := await _leg(tag+" finish",[KEY_S],95)
		await h.frames(2)
		if steep:
			h.check(tag+" approach stops before uphill gain",true,up.delta.z < -1 and up.delta.y<0.001 and up.air==0 and up.steps==0)
			h.check(tag+" no ratchet",true,pressure.path==0 and pressure.surface==0 and diagonal.delta.y<0.001 and diagonal.delta.z>=-0.001 and diagonal.delta.x>1)
			h.check(tag+" no diagonal speed transfer",true,absf(diagonal.delta.x-diagonal.budget/sqrt(2.0))<0.002)
			if probe: h.check(tag+" blocked support only",true,pressure.support==180 and pressure.routes==0 and pressure.redirects==0)
			h.check(tag+" steep footing permits only contour or descent",true,retry.path==0 and retry.surface==0 and contour.delta.x < -1 and absf(contour.delta.y)<0.001 and contour.air==0)
		else:
			_travel(tag+" up",up)
			h.check(tag+" reached upper shelf",true,absf(up.delta.y-rise)<0.002)
		_travel(tag+" down",down)
		h.check(tag+" stopped on incline",true,down.delta.y < -1 and rest.path==0 and rest.surface==0 and rest.air==0)
		_travel(tag+" finish",finish)
		h.check(tag+" reached lower shelf",true,absf(finish.end.y-60.91)<0.002)
		if not h.result().ok: return
	h.check("no false landings",[],landings)
	if not modded and h.result().ok: await _drop()

func _drop() -> void:
	# A small step, a second shelf for the jump, then an actual six-metre drop.
	_strip(202,[Vector2(-5,6.3),Vector2(0,6.3)])
	_strip(202,[Vector2(0,6),Vector2(6,6)])
	_strip(202,[Vector2(6,0),Vector2(20,0)])
	await h.frames(2)
	if not await _shelf(202,-1,6.3): return
	var step := await _leg("step",[KEY_W],30)
	h.check("short drop stays grounded",true,step.air==0 and absf(step.delta.y+0.3)<0.002 and landings.is_empty())
	var jump := await _leg("jump",[KEY_SPACE],65)
	h.check("one supported jump",true,jump.air>0 and jump.handoff==0 and landings.size()==1 and landings[0].damage==0)
	if not h.result().ok: return
	var before: int = h.core.actors.vital_projection(h.core.gates.session,h.core.player_actor).current.health
	var cues := []
	var receive := func(value):
		if value.kind=="landing": cues.append(value)
	h.shell.ground.feedback.cue.connect(receive)
	var drop := await _leg("fall",[KEY_W],135)
	h.shell.ground.feedback.cue.disconnect(receive)
	var after: int = h.core.actors.vital_projection(h.core.gates.session,h.core.player_actor).current.health
	h.check("single walk-off and paid landing",true,drop.air>0 and drop.handoff==1 and landings.size()==2 and absf(landings[1].distance-6)<0.05 and before-after==landings[1].damage and after<before and cues.size()==1 and h.shell.placement.air.pending.is_empty() and not h.shell.placement.air.airborne)

# Sample strictly inside each face. At the shared edge either face can win
# Jolt's tie, so compare the position there and normals on the two banks.
func _bank() -> bool:
	var binding: RefCounted = coverage.active[course.HOME]
	var arrays: Array = binding.visual.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var shift: Vector3 = h.core.world.spatial.translation
	var actor: CharacterBody3D = h.shell.placement._actor
	var space := actor.get_world_3d().direct_space_state
	var samples := []
	h.observations.bank_samples = samples
	for z in [44.7,44.8,44.9]:
		var p := Vector3(118,0,z)+shift
		var sample: Dictionary = coverage.at(p)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*20,p+Vector3.DOWN*5,0xffffffff,[actor.get_rid()]))
		if hit.is_empty() or hit.collider != binding.body: return false
		# Jolt does not always expose the triangle index. Find the indexed
		# face that actually intersects this ray with the measured normal.
		var tri := []
		var face := -1
		var plane := Plane()
		for j in range(0,indices.size(),3):
			var a: Vector3 = binding.visual.global_transform*vertices[indices[j]]
			var b: Vector3 = binding.visual.global_transform*vertices[indices[j+1]]
			var c: Vector3 = binding.visual.global_transform*vertices[indices[j+2]]
			var cross_point = Geometry3D.ray_intersects_triangle(p+Vector3.UP*20,Vector3.DOWN,a,b,c)
			if cross_point==null or cross_point.distance_to(hit.position)>0.002: continue
			plane = Plane(a,b,c)
			if absf(plane.normal.dot(hit.normal))<0.9999: continue
			tri = [a,b,c]
			face = j/3
			break
		samples.append({"point":hit.position-shift,"address":Routes.project(coverage.anchor,hit.position,shift),
			"face":face,"triangle":tri,"normal":hit.normal,"world":sample,"grade":rad_to_deg(acos(hit.normal.y))})
		if sample.authored or not sample.water.is_empty() or coverage.floor_contact(hit).get("revision")!=binding.lease.revision: return false
		if face<0 or absf(plane.distance_to(hit.position))>0.002 or absf(hit.position.y-sample.local_y)>0.002 or absf(plane.normal.dot(hit.normal))<0.9999: return false
		if z != 44.8 and hit.normal.dot(sample.normal)<0.9999: return false
	return samples[0].grade<16 and samples[2].grade>30

func _stock() -> void:
	if h.stage.ends_with("-read"):
		h.check("exact hillside with no replay",true,h.expected.has("hill") and _position()==Context.unpack(h.expected.hill) and landings.is_empty() and not h.shell.placement.air.airborne)
		if not h.result().ok: return
		var rest := await _leg("restored",[],25)
		h.check("settled eye and support after load",true,rest.path==0 and rest.lag<0.001 and h.shell.view.cosmetic_offset==Vector3.ZERO)
		_travel("restored hillside",await _leg("restart",[KEY_W],32))
		h.check("no landing replay",[],landings)
		if not h.result().ok: return
		# Reuse the stock edge control after restoring the hill, without
		# requiring another arch approach for the repaired motor.
		if not await course._place(h,course.EAST-2.0,-43,90): return
		if not await course._settle(h): return
		if not await course._walk(h,"east from hillside save",Vector3.RIGHT,4.0,KEY_W,1): return
		if not course._contact(h,"east bank"): return
		if not await course._walk(h,"west from hillside save",Vector3.LEFT,4.0,KEY_S,1): return
		course._contact(h,"west bank")
		return
	if not await course._place(h,40,-43,90,0.91): return
	if not await course._settle(h): return
	var idle := await _leg("idle",[],96)
	h.check("stationary support only",true,idle.path==0 and (not probe or (idle.support==192 and idle.routes==0)))
	_travel("level",await _leg("level",[KEY_W],96))
	var terrain: Dictionary = coverage.at(Vector3(118,0,40)+h.core.world.spatial.translation)
	var height: float = 0.609+0.301/terrain.normal.y
	if not await course._place(h,118,40,180,height): return
	if not await course._settle(h): return
	if not course._contact(h,"bank"): return
	h.check("installed mesh, WORLD and live physics on both banks",true,_bank())
	if not h.result().ok: return
	var up := await _leg("up",[KEY_W],100,true)
	var stop := await _leg("stop",[],38)
	var resume := await _leg("resume",[KEY_W],35)
	var down := await _leg("down",[KEY_S],135,true)
	var diagonal := await _leg("diagonal",[KEY_W,KEY_D],117)
	var reverse := await _leg("reverse",[KEY_S,KEY_A],117)
	var sprint := await _leg("run",[KEY_W,KEY_SHIFT],75,true)
	var settled := await _leg("settled",[],50)
	for key in ["up","resume","down","diagonal","reverse","run"]:
		_travel(key,h.observations.legs[key])
	h.check("same bank both ways",true,up.delta.y>2 and resume.delta.y>1 and down.end.distance_to(up.start)<0.1 and diagonal.delta.y>1 and reverse.end.distance_to(down.end)<0.1)
	h.check("walk and Run",true,up.gait=="walk" and sprint.gait=="run" and sprint.request.length()>up.request.length() and absf(up.request.length()-diagonal.request.length())<0.0001)
	h.check("body rests without transferring to air",true,stop.path==0 and settled.path==0 and landings.is_empty())
	if not h.result().ok: return
	# Repeat the identical approach with bob disabled, then restore stock.
	# Capture outside the timing windows, directly from a completed draw.
	var controls: RefCounted = h.host.controller.controls
	for strength in [0.0,50.0]:
		controls.begin()
		h.check("set gait bob "+str(strength),true,controls.set_response({"gait_bob_percent":strength}).ok and controls.apply().get("applied",false))
		if not h.result().ok or not await course._place(h,118,40,180,height): return
		var label := "bob off" if strength==0 else "stock"
		var again := await _leg(label,[KEY_W],100,true)
		h.check(label+" same body and vertical response",true,again.end==up.end and is_equal_approx(again.lag,up.lag))
		h.check(label+" camera treatment",strength>0,again.trace.any(func(r): return r[7]!=Vector3.ZERO))
		if h.rendered:
			h.check(label+" displayed camera matches safe eye",true,again.draws.size()>10 and again.draws.all(func(d): return d[2].distance_to(d[3])<0.04))
			h.check("moving capture reached","",capture)
		var still := await _leg(label+" rest",[],52,true)
		h.check(label+" settled eye",true,still.path==0 and absf(still.trace.back()[6])<0.001 and still.trace.back()[7].length()<0.0001)
		if h.rendered: await h.capture(h.host,label+"-rest")
	if not h.result().ok: return
	h.expected.hill = Context.vector(_position())
	await h._save("outside")

const Mods = preload("res://tests/ph_crossing_mods.gd")

static func _patch(walk: float, support: float) -> Dictionary:
	var surface: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/ground.json")).entries[0].value.surface
	surface.walk_degrees = walk
	surface.support_degrees = support
	return Mods.envelope("move.ground","policy","patch",[{"id":"player","value":{"surface":surface}}])

static func install(test: RefCounted) -> bool:
	var mods: RefCounted = test.host.controller.mods
	var folder: String = mods.root.path_join("Mods/Slope")
	var manifest := {"manifest_version":1,"id":"hill.walk","name":"Hill walk","version":"1.0.0",
		"capabilities":["data.ground-motor-v1"],"content":["slope.json"]}
	if not Mods._put(folder.path_join("mod.json"),manifest): return false
	if not Mods._put(folder.path_join("slope.json"),_patch(35,30 if test.stage.ends_with("mod") else 80)): return false
	if test.stage.ends_with("loose") and not Mods._put(mods.root.path_join("Overrides/slope.json"),_patch(45,80)): return false
	return Mods._enable(mods,"hill.walk")

static func repair(test: RefCounted) -> bool:
	var controller: RefCounted = test.host.controller
	var registry: RefCounted = controller.providers.definitions
	var failed: Dictionary = controller.prepared_content
	test.observations.rejected = failed.get("issues",[])
	test.check("inverted limits never published",true,not failed.ok and registry.content_ticket()<0 and not registry.check_commit(failed.ticket,controller.mods).ok)
	if not test.result().ok: return false
	test.check("bad installed field attributed",true,failed.issues.any(func(issue): return issue.provider.provider=="hill.walk" and issue.provider.file=="slope.json" and issue.reason.contains("Incompatible surface")))
	if not Mods._put(controller.mods.root.path_join("Mods/Slope/slope.json"),_patch(35,80)): return false
	controller.mods.rescan()
	controller.check_content()
	test.check("fresh candidate, stale ticket rejected",true,controller.prepared_content.ok and not registry.check_commit(failed.ticket,controller.mods).ok)
	return test.result().ok

func _policy() -> bool:
	var registry: RefCounted = h.host.controller.providers.definitions
	var record: Dictionary = registry.query("move.ground","policy","player").record
	var mod: bool = h.stage.ends_with("mod")
	h.observations.provider = record.fields.surface
	h.check("surface provider","hill.walk" if mod else "@loose",record.fields.surface.provider)
	h.check("stable shipped ID","@shipped/ground-motor-v1",record.identity.package)
	h.check("locked definitions","locked",registry.preparation_gate().kind)
	h.check("complete tuning delivered",record.value.surface,h.shell.ground.profile.surface)
	h.check("only walk limit changes",[35.0 if mod else 45.0,80.0],[record.value.surface.walk_degrees,record.value.surface.support_degrees])
	return h.result().ok

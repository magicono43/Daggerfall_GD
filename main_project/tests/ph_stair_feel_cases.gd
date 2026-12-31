extends "res://tests/ph_movement_cases.gd"
## Continuous stock-input stair courses: traversal alone cannot qualify footing.
var tracing := false
var trace := []
# Controlled admission surrounds the real encounter velocity consumer. This is
# not NPC placement/hostility/stealth qualification; the MOVE producer is checked
# independently against actual PH travel in continuous().
class MotionFacts extends RefCounted:
	func encounter_context(scope: String) -> Dictionary: return {"ok":scope == "controlled-motion","visit":scope}
	func ordinary_encounter_state(scope: String) -> Dictionary: return {"ok":scope == "controlled-motion"}
	func encounter_capabilities(scope: String, actor: String) -> Dictionary:
		return {"ok":scope == "controlled-motion" and actor in ["observer","player"],"living":true}
	func concealment(_target: String) -> Dictionary: return {"invisibility":false,"chameleon":false,"shadow":false}
class MotionCore extends RefCounted:
	var player_actor := "player"
	var world := MotionFacts.new()
	var items := world
	var actors := world
	var timed_effects := {"utility":world}
	func snapshot() -> Dictionary: return {"session":"controlled-motion"}
class MotionGround extends RefCounted:
	var last := {"session":"controlled-motion","gait":{"reference_metres_per_second":4.0},"performed_velocity":Vector3.ZERO}
class MotionPlacement extends RefCounted:
	var _actor := CharacterBody3D.new()
class MotionShell extends RefCounted:
	var ground := MotionGround.new()
	var placement := MotionPlacement.new()
const PerceptionProbe = preload("res://scripts/session/m2_encounter_facts.gd")
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-stair-feel-v1"; return r
func observe_motion(m: Dictionary) -> void:
	if not tracing: return
	var row := {"position":m.get("position",Vector3.ZERO),"view":m.get("view_position",Vector3.ZERO),"air":shell.placement.air.airborne,"velocity":shell.placement.air.velocity,"performed_velocity":m.get("performed_velocity",Vector3.ZERO),"handoff":m.get("handoff_pending",false),"contact":m.get("contact_reason",""),"steps":m.get("steps",0),"correction":m.get("stair_correction",0.0)}
	if not row.air and not row.contact.is_empty() and trace.filter(func(r: Dictionary): return r.has("blockage")).size() < 12:
		var p: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id].policy.duplicate(); p.margin = shell.ground.profile.surface.motion_margin
		var requested: Vector3 = shell.placement._ground_last.request.velocity.normalized()*0.05
		var collision := KinematicCollision3D.new()
		shell.placement._actor.test_move(shell.placement._actor.global_transform,requested,collision,p.margin*2.0,true)
		row.blockage = shell.placement._step_route(shell.placement._actor.get_world_3d().direct_space_state,row.position,requested,p,shell.ground.profile.surface,collision.get_normal() if collision.get_collision_count() > 0 else Vector3.ZERO)
	if row.handoff:
		row.support = support_observation()
		var p: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id].policy.duplicate(); p.margin = shell.ground.profile.surface.motion_margin
		row.deep_support = shell.placement._ground_support(shell.placement._actor.get_world_3d().direct_space_state,row.position,p,shell.ground.profile.surface,0.52)
	trace.append(row)
func continuous(label: String, target: Vector3, running := false, jumping := false, jump_at := 3, probe_controls := false) -> void:
	if not core.snapshot().ready:
		check(label+" has live movement scope",true,false)
		return
	var start: Vector3 = shell.placement.snapshot().position
	var health_before: int = core.actors.vital_projection(core.snapshot().session,"player").current.health
	var landing_start := landings.size()
	var heading := Vector3(target.x-start.x,0,target.z-start.z).normalized()
	aim(start+heading*10+Vector3.UP*0.7); await frames(2)
	trace = []; tracing = true
	if running: key(KEY_SHIFT,true)
	key(KEY_W,true)
	var reached := false
	var probed := false; var restored_controls := false
	for tick in 300:
		if jumping and tick == jump_at: key(KEY_SPACE,true)
		if jumping and tick == jump_at+2: key(KEY_SPACE,false)
		await host.get_tree().physics_frame
		if not core.snapshot().ready: break
		if probe_controls and not probed and tick > jump_at+2 and shell.placement.air.airborne:
			probed = true
			check(label+" airborne native codec preserves current command",true,air_codec_roundtrip())
			key(KEY_W,false); key(KEY_A,true); key(KEY_SHIFT,true)
			aim(shell.placement.snapshot().position+Vector3.RIGHT*10+Vector3.UP*0.7)
		if probed and not restored_controls and not shell.placement.air.airborne:
			restored_controls = true
			key(KEY_A,false); key(KEY_SHIFT,false); key(KEY_W,true)
			aim(shell.placement.snapshot().position+heading*10+Vector3.UP*0.7)
		var pose: Vector3 = shell.placement.snapshot().position
		if (pose-target).dot(heading) >= 0: reached = true; break
		if not shell.ground.reason.is_empty(): break
	key(KEY_W,false); key(KEY_A,false); key(KEY_SHIFT,false); key(KEY_SPACE,false); await frames(2)
	tracing = false
	if jumping:
		for settle in 60:
			if not shell.placement.air.airborne: break
			await host.get_tree().physics_frame
	var air_frames := 0; var still := 0; var longest_still := 0; var camera_jump := 0.0
	for i in trace.size():
		if trace[i].air: air_frames += 1
		if i == 0: continue
		var delta: Vector3 = trace[i].position-trace[i-1].position
		# Sub-millimetre cap jitter is still a blocked jump, not useful travel.
		var minimum_travel := maxf(0.0001,Vector2(trace[i].velocity.x,trace[i].velocity.z).length()/60.0*0.1) if trace[i].air else 0.0001
		still = still+1 if Vector2(delta.x,delta.z).length() < minimum_travel else 0
		longest_still = maxi(longest_still,still)
		camera_jump = maxf(camera_jump,absf(trace[i].view.y-trace[i-1].view.y))
	observations[label] = {"from":start,"to":shell.placement.snapshot().position,"reached":reached,"air_frames":air_frames,"still_frames":longest_still,"camera_max_dy":camera_jump,"trace":trace.duplicate(true)}
	check(label+" reaches destination",true,reached)
	check(label+" no recovery",true,shell.ground.reason.is_empty())
	if not jumping: check(label+" remains grounded",0,air_frames)
	else:
		check(label+" one real jump settles",1,landings.slice(landing_start).filter(func(l: Dictionary): return l.takeoff.get("kind") == "jump").size())
		if label.ends_with("late"): check(label+" clears prior whole-flight hitch",true,air_frames < 10)
		var commands: Array = trace.filter(func(row: Dictionary): return row.air)
		var retained := not commands.is_empty()
		if retained:
			var original: Vector3 = commands[0].velocity*Vector3(1,0,1)
			for row: Dictionary in commands:
				retained = retained and (row.velocity*Vector3(1,0,1)).distance_to(original) < 0.00001
		check(label+" original horizontal command survives contacts",true,retained)
		var measured := true
		for i in range(1,trace.size()):
			var actual: Vector3 = (trace[i].position-trace[i-1].position)*Vector3(1,0,1)
			measured = measured and actual.distance_to(trace[i].performed_velocity*Vector3(1,0,1)/60.0) < 0.00001
		check(label+" performed velocity reports clipped travel",true,measured)
		if probe_controls: check(label+" tested changed view, input release, strafe and gait in air",true,probed)
	check(label+" camera has no large step",true,camera_jump < 0.18)
	check(label+" no incidental stair damage",health_before,core.actors.vital_projection(core.snapshot().session,"player").get("current",{}).get("health",-1))
	print("PH FEEL ",label," reached=",reached," air=",air_frames," stalled=",longest_still," camera=",camera_jump)

const Descent = preload("res://tests/ph_stair_descent.gd")
func run(h: Control, fixture: Dictionary) -> Dictionary:
	movement_focus = fixture.get("movement_focus","")
	if not movement_focus.begins_with("descent"): return await super.run(h,fixture)
	host = h
	shell = h.session_shell
	core = shell.core
	sandbox = fixture.sandbox
	stage = fixture.stage
	var course := Descent.new()
	if not course.prepare(self,fixture.classic_source): return result()
	perception_boundary_check()
	h.get_tree().physics_frame.connect(observe_capsule)
	shell.ground.landed.connect(record_landing)
	await course.run(self)
	shell.ground.landed.disconnect(record_landing)
	h.get_tree().physics_frame.disconnect(observe_capsule)
	return result()

func movement_review() -> void:
	if movement_focus == "probes":
		start_scenario("survey-1"); await wait_entry(); await frames(6)
		var space: PhysicsDirectSpaceState3D = shell.placement._actor.get_world_3d().direct_space_state
		var hits := []
		for x in [35.0,30.0,26.2]:
			for n in 21:
				var z: float = (-39.5 if x == 35.0 else -32.5)+n*0.1
				var ray := PhysicsRayQueryParameters3D.create(Vector3(x,35,z),Vector3(x,10,z))
				var hit := space.intersect_ray(ray)
				hits.append({"x":x,"z":z,"point":hit.get("position"),"normal":hit.get("normal")})
		observations.floor_grid = hits
		await return_title()
		return
	if movement_focus == "seams":
		await seam_review()
		return
	shell.ground.committed.connect(observe_motion)
	shell.ground.landed.connect(record_landing)
	start_scenario(); await wait_entry(); await frames(6)
	check("ordinary source entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	await support_boundary_checks()
	perception_boundary_check()
	for point: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7)]:
		var path := plan(point,0.14,0.2)
		check("walk source approach "+str(point),true,not path.is_empty() and await walk_path(path,0.07))
	await continuous("dead-end walk down",Vector3(3.2,7.32,-19.7))
	await continuous("dead-end run up",Vector3(3.2,13.72,-11.7),true)
	await continuous("dead-end run down",Vector3(3.2,7.32,-19.7),true)
	if movement_focus != "surfaces":
		await continuous("dead-end walk jump up",Vector3(3.2,13.72,-11.7),false,true,3,true)
		await continuous("dead-end run down repeat",Vector3(3.2,7.32,-19.7),true)
		await continuous("dead-end run jump up",Vector3(3.2,13.72,-11.7),true,true)
		await continuous("dead-end run down offset",Vector3(3.2,7.32,-19.7),true)
		await continuous("dead-end walk jump late",Vector3(3.2,13.72,-11.7),false,true,8)
		await continuous("dead-end run down offset repeat",Vector3(3.2,7.32,-19.7),true)
		await continuous("dead-end run jump late",Vector3(3.2,13.72,-11.7),true,true,8)
	else: await continuous("dead-end run up repeat",Vector3(3.2,13.72,-11.7),true)
	await labelled_capture("feel-dead-end","Continuous movement / source dead-end stairs")
	await return_title()
	check("retired MOVE releases performed motion projection",true,shell.ground.last.is_empty())
	if movement_focus == "jumps": return
	start_scenario("survey-1"); await wait_entry(); await frames(6)
	var approach := plan(Vector3(31.2,32.92,-40),0.16,0.2)
	check("bookcase stair top reached",true,not approach.is_empty() and await walk_path(approach,0.07))
	await continuous("bookcase run down",Vector3(39,26.52,-40),true)
	await continuous("bookcase walk up",Vector3(31.2,32.92,-40))
	await continuous("bookcase walk down",Vector3(39,26.52,-40))
	# Actual source ramp occupies Z [-39,-38.25]. Aim at its interior;
	# grazing the adjacent tread edge does not qualify ramp walking.
	var edge := plan(Vector3(38.1,26.78,-38.6),0.18,0.2)
	var reached_side := not edge.is_empty() and await walk_path(edge,0.07)
	check("side ramp start reached",true,reached_side)
	if not reached_side: await return_title(); return
	await continuous("bookcase side walk up",Vector3(31.4,33,-38.6))
	await continuous("bookcase side run down",Vector3(38.1,26.78,-38.6),true)
	await continuous("bookcase side run up",Vector3(31.4,33,-38.6),true)
	await labelled_capture("feel-bookcase","Continuous bookcase stairs and side ramp")
	var giant := plan(Vector3(38.8,26.52,-25.6),0.15,0.2)
	var reached_giant := not giant.is_empty() and await walk_path(giant,0.07)
	check("giant staircase upper landing reached",true,reached_giant)
	if not reached_giant: await return_title(); return
	await continuous("giant walk down",Vector3(25.1,13.72,-25.6))
	await continuous("giant run up",Vector3(38.8,26.52,-25.6),true)
	await continuous("giant run down",Vector3(25.1,13.72,-25.6),true)
	# Z=-31.4 is a source seam, not the ramp interior [-32,-31.45].
	var side := plan(Vector3(26.2,14.5,-31.75),0.18,0.2)
	var reached_low_side := not side.is_empty() and await walk_path(side,0.07)
	check("giant side approach reached",true,reached_low_side)
	if not reached_low_side: await return_title(); return
	await continuous("giant side walk up",Vector3(38.8,26.52,-31.75))
	await continuous("giant side walk down",Vector3(26.2,14.5,-31.75))
	await continuous("giant side run up",Vector3(38.8,26.52,-31.75),true)
	await continuous("giant side run down",Vector3(26.2,14.5,-31.75),true)
	await return_title()

func perception_boundary_check() -> void:
	var provider_core := MotionCore.new(); var provider_shell := MotionShell.new()
	provider_shell.placement._actor.velocity = Vector3.RIGHT*4.0
	var provider := PerceptionProbe.new(provider_core,provider_shell)
	provider._scope = "controlled-motion"
	for velocity: Vector3 in [Vector3.ZERO,Vector3(0.4,0,0),Vector3.UP]:
		provider_shell.ground.last.performed_velocity = velocity
		var fact: Dictionary = provider.perception_context({"session":"controlled-motion","observer":"observer","target":"player"})
		var expected := Vector2(velocity.x,velocity.z).length()/4.0
		check("controlled perception uses actual travel "+str(velocity),true,fact.ok and absf(fact.speed_fraction-expected) < 0.000001 and fact.noise == (velocity != Vector3.ZERO))
	provider_shell.ground.last.session = "retired-motion"
	var stale: Dictionary = provider.perception_context({"session":"controlled-motion","observer":"observer","target":"player"})
	check("controlled perception rejects stale MOVE scope",true,stale.ok and stale.speed_fraction == 0.0 and not stale.noise)
	provider_shell.placement._actor.free()

func air_codec_roundtrip() -> bool:
	# The production native codec carries the existing current state; no new
	# resume field or processing receipt is needed for a blocked jump.
	var current: Dictionary = shell.placement.air.snapshot()
	var encoded := current.duplicate(true)
	encoded.velocity = preload("res://scripts/save/native_context.gd").vector(current.velocity)
	encoded = preload("res://scripts/move/native_history.gd").encode(encoded)
	var bytes := preload("res://scripts/save/generation_bundle.gd").json_bytes(encoded)
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(bytes)
	if not decoded.ok:
		observations.air_codec = {"decoded":decoded,"encoded":encoded}
		return false
	var state: Dictionary = shell.placement.persistence._air(decoded.value)
	var air := preload("res://scripts/move/air_history.gd").new()
	if not air.valid(state):
		observations.air_codec = {"valid":false,"state":state}
		return false
	air.restore(state)
	var same_takeoff: bool = preload("res://scripts/data/actor_input_formats.gd").equal_input(air.takeoff,current.takeoff)
	observations.air_codec = {"valid":true,"velocity_delta":air.velocity.distance_to(current.velocity),"same_segment":air.segment == current.segment,"same_takeoff":same_takeoff,"original":current,"restored":state}
	return air.airborne and air.velocity.distance_to(current.velocity) < 0.000001 and air.segment == current.segment and same_takeoff and air.pending.is_empty()

func support_boundary_checks() -> void:
	var root := Node3D.new(); host.add_child(root)
	# NPC footing has its own centre-only solver. Exercise the actual player
	# support and camera owners at the detached test positions.
	var motor: Node3D = shell.placement
	var tuning: Dictionary = shell.ground.profile.surface
	# The preceding route can finish crouched. Keep this witness standing.
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	var position := Vector3(200,0.91,200)
	var space := motor._actor.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var policy := {"margin":tuning.motion_margin}
	var plank := fixture_box(root,Vector3(6,0.2,0.2),Vector3(200,-0.1,200))
	await frames(2)
	check("long narrow support has real capsule and opposing footprint",true,motor._ground_support(space,position,policy,tuning,0.03,1.0,capsule).ok)
	plank.shape.size.x = 0.2; await frames(2)
	check("isolated tiny post cannot provide footprint",false,motor._ground_support(space,position,policy,tuning,0.03,1.0,capsule).ok)
	plank.get_parent().free()
	fixture_box(root,Vector3(2.9,0.2,3),Vector3(198.45,-0.1,200)); fixture_box(root,Vector3(2.9,0.2,3),Vector3(201.55,-0.1,200))
	await frames(2)
	check("capsule cannot bridge missing centre ground",false,motor._ground_support(space,position,policy,tuning,0.03,1.0,capsule).ok)
	var owner: RefCounted = shell.ground
	fixture_box(root,Vector3(4,0.2,3),Vector3(200,2.4,200)); await frames(2)
	var eye := Vector3(200,1.61,200); var high := eye+Vector3.UP
	var fraction: float = motor.ground_view_fraction(owner,eye,high,tuning.camera_radius)
	check("camera shortens at actual ceiling",true,fraction > 0.4 and fraction < 0.8)
	check("shortened camera remains fully clear",true,motor.ground_view_route(owner,eye,eye.lerp(high,fraction),tuning.camera_radius))
	root.free(); await frames(2)

func seam_review() -> void:
	if DisplayServer.get_name() != "headless": await atlas_boundary_probe()
	start_scenario(); await wait_entry(); await frames(6)
	var path := plan(Vector3(13.2,0.92,-19.2),0.14,0.2)
	check("cave turn reached",true,not path.is_empty() and await walk_path(path,0.07))
	aim(Vector3(10.6,1.6,-19.2)); await frames(2)
	key(KEY_W,true); await frames(20); key(KEY_W,false); await frames(3)
	for target: Vector3 in [Vector3(10.6,1.6,-19.2),Vector3(11.2,1.6,-21.8),Vector3(13.2,1.6,-22.4)]:
		aim(target); await frames(3)
		await labelled_capture("seam-"+str(target.x),"Cave turn / solid wall joins")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var view: Node = host.controller.providers.view_composition
			await view.capture_world({"content":core.actors.definitions.content_ticket(),"identity":{"fixture":"seam-layers"}},func(): return core.snapshot().ready)
			var raw: Image = view.world.get_texture().get_image()
			var background: Image = view.sky.get_texture().get_image()
			var final: Image = view.world_only.get_texture().get_image()
			var label := "layers-"+str(target.x)
			raw.save_png(sandbox.path_join(label+"-raw.png")); background.save_png(sandbox.path_join(label+"-background.png")); final.save_png(sandbox.path_join(label+"-composed.png"))
			var uncovered := 0; var leaks := 0; var white_geometry := 0
			for y in range(30,raw.get_height()-30):
				for x in range(30,raw.get_width()-30):
					var c := raw.get_pixel(x,y); var output := final.get_pixel(x,y); var sky := background.get_pixel(x,y)
					if c.a < 0.01:
						uncovered += 1
						if minf(output.r,minf(output.g,output.b)) > 0.9 and maxf(sky.r,maxf(sky.g,sky.b)) < 0.1: leaks += 1
					elif minf(output.r,minf(output.g,output.b)) > 0.9: white_geometry += 1
			observations[label] = {"uncovered":uncovered,"white_background_leaks":leaks,"white_geometry":white_geometry,"configuration":view.configuration}
			check(label+" no white background leaks",0,leaks)
			print("PH SEAM ",label," ",observations[label])
	await return_title()

func atlas_boundary_probe() -> void:
	# A real production material with a known opaque tile and its ordinary
	# transparent atlas padding. No modified shader or game geometry is used.
	var atlas := Image.create(68,68,false,Image.FORMAT_RGBA8)
	atlas.fill(Color.TRANSPARENT); atlas.fill_rect(Rect2i(2,2,64,64),Color(0,0.5,0,1))
	var palette := {"ok":true,"profile":preload("res://scripts/av/replacement_instances.gd").DUNGEON_SURFACE_PROFILE,"image":atlas,"regions":PackedVector4Array([Vector4(2,2,64,64)]),"source_sizes":PackedVector2Array([Vector2(64,64)]),"alpha_modes":PackedInt32Array([0]),"blended":false}
	var built: Dictionary = preload("res://scripts/av/replacement_instances.gd").dungeon_material(palette)
	check("production atlas boundary material",true,built.ok)
	if not built.ok: return
	var viewport := SubViewport.new(); viewport.size = Vector2i(32,32); viewport.world_3d = World3D.new(); viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(viewport)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new(); environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color.BLACK
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; environment.environment.ambient_light_color = Color.WHITE; environment.environment.ambient_light_energy = 1.0
	viewport.add_child(environment)
	var camera := Camera3D.new(); camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 2; viewport.add_child(camera); camera.position.z = 2; camera.current = true
	var light := DirectionalLight3D.new(); light.light_specular = 0; viewport.add_child(light)
	var visual := MeshInstance3D.new(); viewport.add_child(visual)
	var samples := []
	for uv: Vector2 in [Vector2(0.25,0.25),Vector2(-0.0000001,0.25),Vector2(0.25,-0.0000001),Vector2(-0.0000001,-0.0000001),Vector2(64.000001,0.25),Vector2(0.75,0.25)]:
		var scaled := uv.x == 0.75
		if scaled:
			atlas.fill_rect(Rect2i(3,2,1,64),Color.BLUE)
			built.texture.update(atlas)
			built.material.set_shader_parameter("source_sizes",PackedVector2Array([Vector2(32,32)]))
		var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1,-1,0),Vector3(-1,1,0),Vector3(1,1,0),Vector3(-1,-1,0),Vector3(1,1,0),Vector3(1,-1,0)])
		var normals := PackedVector3Array(); var uvs := PackedVector2Array(); var indices := PackedVector2Array()
		for i in 6: normals.append(Vector3.BACK); uvs.append(uv); indices.append(Vector2.ZERO)
		arrays[Mesh.ARRAY_NORMAL] = normals; arrays[Mesh.ARRAY_TEX_UV] = uvs; arrays[Mesh.ARRAY_TEX_UV2] = indices
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays); visual.mesh = mesh; visual.material_override = built.material
		await frames(3); await RenderingServer.frame_post_draw
		var pixels: Image = viewport.get_texture().get_image(); var c := pixels.get_pixel(16,16)
		samples.append({"uv":[uv.x,uv.y],"color":[c.r,c.g,c.b,c.a],"scaled_replacement":scaled})
		if scaled: check("higher-resolution replacement keeps sub-source-pixel detail",true,c.b > 0.1 and c.r < 0.1 and c.g < 0.1)
		else: check("atlas tile boundary remains green "+str(uv),true,c.g > 0.1 and c.r < 0.1 and c.b < 0.1)
		pixels.save_png(sandbox.path_join("atlas-boundary-"+str(samples.size())+".png"))
	observations.atlas_boundary = {"padding":Color.TRANSPARENT,"samples":samples}
	print("PH ATLAS ",observations.atlas_boundary)
	visual.mesh = null; viewport.free()

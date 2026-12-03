## HISTORICAL DEFAULT COURSE / reusable setup: old history/schema assertions here
## are not current acceptance gates. Do not recreate receipts, air.outcomes,
## activity_count or old native formats to make them pass. Current lifetime
## courses: ordinary_activity_cases, combat_transient_cases, impact_transient_cases
## and m2_consequence_cases. Rebuild old course assertions only when assigned.

extends "res://tests/physical_settlement_cases.gd"
## Direct, bounded source-dungeon walking review. No full story/action readiness.
const REVIEW_LAYOUT := "packs/player.course#walking-room"
var motion: RefCounted
class SurfaceOverride extends "res://scripts/combat/player_contact_world.gd":
	var surface_kind := "solid"
	var corner_surfaces := {}
	func contact_classify(r: Dictionary) -> Dictionary:
		var collider: Object = r.hit.get("collider")
		if is_instance_valid(collider) and corner_surfaces.has(collider.get_instance_id()):
			return {"ok":true,"id":corner_surfaces[collider.get_instance_id()],"kind":"solid","targetable":true,"handling":"static-impact","record":{"fixture":"controlled-corner"}}
		var value: Dictionary = super.contact_classify(r)
		if value.get("ok",false) and value.get("kind") == "solid":
			value.kind = surface_kind; value.handling = "owner-required"
			if surface_kind == "door": value.state = "closed"
		return value
func initial_actor_sources() -> Array: return [] # Actual baseline traits; no controlled speed modifier.
func publication_probe_enabled() -> bool: return false
class WalkingParticipant extends "res://tests/physical_settlement_cases.gd".Participant:
	var shell: RefCounted
	var motion: RefCounted
	func initialize(_ticket: Dictionary, _prepared: Dictionary) -> Dictionary: return {"pending":true}
	func bindings() -> Array:
		var services: Array = super.bindings().filter(func(s: Dictionary): return not s.get("actor_activity",{}).get("roles",[]).any(func(role): return role in ["motion","interval","time","traits"]))
		var scope: String = shell.core.snapshot().session
		var bound: Dictionary = motion.bind(scope,"player")
		if bound.ok: bound = shell.ground.bind(scope,"player",motion,motion.traits,motion)
		services.append(shell.ground.service_binding(scope))
		services.append(motion.time_binding()); services.append(motion.trait_binding())
		return services

func create_participant() -> RefCounted:
	var base: RefCounted = super.create_participant()
	var participant := WalkingParticipant.new()
	participant.effects = base.effects; participant.facts = base.facts
	participant.slots = base.slots; participant.exhaustion = base.exhaustion
	participant.shell = shell_owner
	motion = preload("res://scripts/session/native_local_motion.gd").new(shell_owner.core,shell_owner)
	participant.motion = motion
	return participant

func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("contact-layout.json")))
	var layout := preload("res://scripts/data/layout_inputs.gd")
	var arrivals: Dictionary = layout.arrival_annotations().data.layouts["place-04310"].duplicate(true)
	arrivals.routes = arrivals.routes.filter(func(r: Dictionary): return r.id == "new-game-opening")
	arrivals.landings = arrivals.landings.filter(func(r: Dictionary): return r.id == "opening")
	var data := {"mode":"authored","location":"packs/classic#place-04310","placements":[{"id":"placement-00001","context":"dungeon","block":"packs/classic#block-1094","transform":preload("res://scripts/data/layout_formats.gd").transform([0,0,0],[0,0,0])}],"assembly":{"schema":"dungeon-assembly-declarations-v1","connections":[],"door_relationships":[],"required_bindings":[]},"arrivals":arrivals}
	var policy: Dictionary = preload("res://scripts/data/placement_policy.gd").baseline()
	policy.id = "standing-dungeon-marker-v1"; policy.anchor_mode = "sole"
	policy.max_distance = 0.65
	policy.offsets = [[0,0,-0.025],[0,0,-0.05],[0,0,-0.1],[0,0,-0.2],[0,0,-0.3],[0,0,-0.4],[0,0,-0.5],[0,0,-0.6]]
	policy.provenance = {"source":"Project bounded walking review; existing capsule/correction dimensions, explicit source-marker sole interpretation"}
	data.location_assembly = {"schema":"location-assembly-declarations-v1","ground_archive":2,"required_bindings":[],"hit_rules":[],"placement_policy":policy,"actor_environment":{"schema":"authored-actor-environment-v1","water":"dry","bounds":{"minimum":[-10,-4,-75],"maximum":[65,60,15]},"provenance":{"source":"Bounded opening-block walking review; static dry context, no dynamic WORLD/water qualification"}}}
	# The delivered geometry-only mode intentionally uses neutral surfaces. Use
	# the established fixed dungeon material baseline to decode actual textures.
	data.context = {"schema":"dungeon-context-v1","baseline":{"119":119,"120":120,"122":122,"123":123,"124":124,"168":168},"fixed":true,"eligible":false,"climates":{},"override":{},"water":[],"areas":[]}
	layouts.entries.append({"id":"walking-room","value":layout.value("layout",data)})
	write(root.path_join("contact-layout.json"),JSON.stringify(layouts))

func prepare_player_geometry(_shell: Control) -> bool: return true

func complete_player_entry(shell: Control) -> bool:
	if not core.complete_baseline(core.ticket(),{"ok":true,"services":[core.actors.service_binding(scope)]}): return false
	check("walking room enters gated initialization",true,core.snapshot().phase == "initializing" and not core.snapshot().ready)
	if core.snapshot().phase != "initializing": observations.entry = core.snapshot(); return false
	if not await prepare_room_geometry(shell): return false
	return core.complete_readiness(core.ticket(),{"ok":true,"services":controlled.bindings()}) and core.snapshot().ready

func prepare_room_geometry(shell: Control) -> bool:
	var owner: Node = shell_owner.dungeon_assembly
	var request := {"id":"walking-room","requester":"room-review","session":scope,"core_ticket":{},"content_ticket":core.actors.definitions.content_ticket(),"preparation":"walking-room","layout":REVIEW_LAYOUT,"area":{"kind":"dungeon"},"arrival":{"route":"new-game-opening","kind":"opening","doorway":""}}
	request.erase("area") # Unified LOC selects dungeon mode by absence of RMB area.
	request.core_ticket = core.ticket()
	var prepared: Dictionary = owner.begin(request)
	if prepared.get("kind") == "staging":
		var ticket: Dictionary = prepared.ticket
		while prepared.get("kind") == "staging": prepared = owner.step(ticket)
		if prepared.get("kind") == "staged": prepared = await owner.finish(ticket)
	check("walking room real LOC geometry",true,prepared.get("collision_ready",false))
	if not prepared.get("collision_ready",false): observations.geometry = prepared; return false
	var activated: Dictionary = owner.activate(prepared.ticket)
	check("walking room original CORE operation activates geometry",true,activated.ok)
	if not activated.ok: observations.activation = activated; return false
	var body: Node3D = shell_owner.placement
	body.assembly = owner
	var candidate: Dictionary = owner.marker_candidate(prepared.ticket,"new-game-opening")
	var floor_hit: Dictionary = owner.placement_space(prepared.ticket).intersect_ray(PhysicsRayQueryParameters3D.create(candidate.position+Vector3.UP,candidate.position-Vector3.UP*4))
	observations.arrival_floor = {"anchor":str(candidate.position),"floor":str(floor_hit.get("position")),"normal":str(floor_hit.get("normal"))}
	var validated: Dictionary = body.validate(candidate,preload("res://tests/placement_cases.gd").new().physical())
	check("walking room actual player capsule validates",true,validated.kind in ["exact","corrected"])
	if validated.kind not in ["exact","corrected"]: observations.placement = validated; return false
	var altered: Dictionary = candidate.duplicate(true); altered.position += Vector3.RIGHT
	check("walking room changed source candidate rejects","stale",body.validate(altered,preload("res://tests/placement_cases.gd").new().physical()).reason)
	check("walking room doorway policy cannot substitute for marker policy","marker_sole_policy_required",body.validate(candidate,preload("res://tests/placement_cases.gd").new().physical(),body.baseline_policy()).reason)
	var rejected: Dictionary = body.commit(candidate,validated,func(_v: Dictionary): return {"ok":false})
	check("walking room rejected access retains covered entry","access_rejected",rejected.reason)
	check("walking room rejected access cannot publish pose",false,body.snapshot().get("placement_committed",false))
	var placed: Dictionary = body.commit(candidate,validated,func(v: Dictionary): return {"ok":true,"handoff_id":v.handoff_id})
	check("walking room real MOVE commit",true,placed.get("placement_committed",false))
	if not placed.get("placement_committed",false): observations.placement = placed; return false
	var serial_before: int = body.snapshot().serial
	body.commit(candidate,validated,func(v: Dictionary): return {"ok":true,"handoff_id":v.handoff_id})
	check("walking room repeated placement retains serial",serial_before,body.snapshot().serial)
	var environment := WorldEnvironment.new(); environment.name = "ReviewLighting"
	environment.environment = Environment.new(); environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.012,0.01,0.008)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.65,0.61,0.54); environment.environment.ambient_light_energy = 0.6
	shell.add_child(environment)
	var light := OmniLight3D.new(); light.name = "ReviewInspectionLight"; light.light_color = Color(1.0,0.85,0.67)
	light.light_energy = 1.8; light.omni_range = 14; shell_owner.view.camera.add_child(light)
	core.enemies.placement.assembly = owner
	contact_world = preload("res://scripts/combat/player_contact_world.gd").new(core,shell_owner.view,body,owner)
	controlled.contact_world = contact_world
	core.player_combat._contacts.bind(scope,contact_world)
	return true

func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	var body: Node3D = shell_owner.placement
	observations.published_records = 0
	for resource: Dictionary in shell.controller.providers.definitions._active.resources.values(): observations.published_records += resource.records.size()
	shell_owner.view.place_origin(shell_owner.ground.placement_view_position(body.snapshot()))
	shell_owner.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
	var composition: Node = shell.controller.providers.view_composition
	check("walking room actual view target",true,composition.recover_saved().ok)
	var banner := Label.new(); banner.position = Vector2(16,12); banner.add_theme_font_size_override("font_size",14)
	banner.text = "Privateer's Hold · walking review\nWASD move · mouse look · Enter cursor · Esc settings"
	banner.tooltip_text = "Bounded opening block. Doors/actions, full native-save agreement and audio remain pending."
	banner.add_theme_color_override("font_shadow_color",Color.BLACK)
	banner.add_theme_constant_override("shadow_offset_x",1); banner.add_theme_constant_override("shadow_offset_y",1)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE; shell.add_child(banner)
	var chrome: Control = shell.panel.get_parent().get_parent()
	var sync := func():
		var playing: bool = shell_owner.windows.top().is_empty() and not core.busy() and core.gates.gameplay_input() and shell_owner.quit_phase.is_empty()
		banner.visible = playing
		if playing: chrome.hide()
	chrome.visibility_changed.connect(sync); shell_owner.windows.changed.connect(sync); core.gates.changed.connect(sync); sync.call()
	core.gates.release(clock_hold,"player-course"); clock_hold = 0
	if fixture.get("review_smoke",false):
		for i in 8: await shell.get_tree().physics_frame
		var idle_proofs: int = motion._proofs.size()
		var idle_trace: Array = []
		for i in 120:
			await shell.get_tree().physics_frame
			if i%20 == 0:
				var capabilities: Dictionary = core.actors.ground_capabilities(scope,"player")
				idle_trace.append({"frame":i,"proofs":motion._proofs.size(),"revision":capabilities.revision,"receipts":capabilities.activity_count,"pending":shell_owner.ground._pending.duplicate(true)})
		observations.idle_trace = idle_trace
		check("walking room idle batches stable performed proofs",true,motion._proofs.size()-idle_proofs < 10)
		if DisplayServer.get_name() != "headless": await capture(shell,"walking-room-entry")
		if DisplayServer.get_name() != "headless": await measure_room_view(shell,composition,"off")
		if DisplayServer.get_name() != "headless":
			shell_owner.view.place_facing(scope,{"version":1,"yaw":90.0,"pitch":0.0})
			await capture(shell,"walking-room-look-right")
			shell_owner.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
		var before: Vector3 = body.ground_context(scope).position
		var key := InputEventKey.new(); key.physical_keycode = KEY_W; key.pressed = true
		shell.get_viewport().push_input(key)
		for i in 300: await shell.get_tree().physics_frame
		key = InputEventKey.new(); key.physical_keycode = KEY_W; key.pressed = false; shell.get_viewport().push_input(key)
		var after: Vector3 = body.ground_context(scope).position
		observations.walk = {"before":str(before),"after":str(after),"metres":before.distance_to(after)}
		check("walking room stock forward input moves actual body",true,before.distance_to(after) > 0.25)
		observations.ground = {"reason":shell_owner.ground.reason,"scope":shell_owner.ground.scope,"pose":str(body.ground_context(scope).get("position"))}
		check("walking room motor remains available",true,shell_owner.ground.reason.is_empty())
		observations.walk.proofs = motion._proofs.size()
		observations.walk.air_segments = body.air.segment
		observations.walk.air_outcomes = body.air.outcomes.size()
		observations.walk.activity_count = core.actors.ground_capabilities(scope,"player").activity_count
		check("walking room movement batches without revision cascade",true,motion._proofs.size() < 20)
		check("walking room unchanged trait facts retain revision",1,motion._trait_revision)
		check("walking room unchanged restrictions retain revision",1,motion._restriction_revision)
		# Exercise actual attack input while MOVE retains an ordinary work batch.
		press("ready_weapon"); mode("press"); press("attack")
		for i in 100: await shell.get_tree().physics_frame
		observations.punch = core.player_combat.projection()
		check("walking room punch retains gameplay without recovery",true,core.gates.gameplay_input() and shell_owner._player_recovery_packet.is_empty())
		check("walking room punch actually finishes","finished",observations.punch.attack.get("phase"))
		check("walking room empty-air punch issues no contact",[false,0],[observations.punch.attack.contacts.central.get("found",false),observations.punch.attack.contacts.completed.size()])
		check("walking room punch pays actual CHAR cost",true,observations.punch.attack.get("outcome",{}).get("cost",{}).get("applied",0) > 0)
		key = InputEventKey.new(); key.physical_keycode = KEY_S; key.pressed = true; shell.get_viewport().push_input(key)
		press("attack")
		for i in 100: await shell.get_tree().physics_frame
		key = InputEventKey.new(); key.physical_keycode = KEY_S; key.pressed = false; shell.get_viewport().push_input(key)
		var repeated: Dictionary = core.player_combat.projection().attack
		check("walking room repeated punch while moving finishes",true,repeated.get("phase") == "finished" and repeated.get("id") != observations.punch.attack.id and core.gates.gameplay_input())
		observations.moving_punch = repeated
		await environment_punch_checks(shell)
		shell_owner.pause(); shell_owner.render()
		var paused: Dictionary = shell_owner.windows.top()
		var held: Vector3 = body.ground_context(scope).position
		key = InputEventKey.new(); key.physical_keycode = KEY_S; key.pressed = true; shell.get_viewport().push_input(key)
		for i in 8: await shell.get_tree().physics_frame
		check("walking room pause retains actual body pose",held,body.ground_context(scope).position)
		shell_owner.vitals_view.refresh()
		check("walking room pause hides gameplay HUD",false,shell_owner.vitals_view.is_visible_in_tree())
		var settings: Dictionary = shell_owner.windows.open("settings",scope)
		shell_owner.render()
		if DisplayServer.get_name() != "headless": await capture(shell,"walking-room-settings")
		var resolution: OptionButton = shell.panel.find_child("ViewResolution",true,false)
		var selected := -1
		for index in resolution.item_count:
			if "320" in resolution.get_item_text(index): selected = index; break
		check("walking room stock retro choice exists",true,selected >= 0)
		if selected >= 0:
			resolution.select(selected); resolution.item_selected.emit(selected)
		check("walking room stock resolution handler applies",Vector2i(320,200),composition.world.size)
		shell_owner.render()
		var sampled: CheckButton = shell.panel.find_child("ViewHudPixelated",true,false)
		sampled.button_pressed = true
		check("walking room stock HUD handler applies",true,composition.configuration.hud_pixelated)
		shell_owner.render()
		var color: OptionButton = shell.panel.find_child("ViewColor",true,false)
		color.select(2); color.item_selected.emit(2)
		check("walking room stock palette handler applies","palette",composition.configuration.color)
		check("walking room graphics requests retain paused physical pose",held,body.ground_context(scope).position)
		shell_owner.windows.close(settings.id); shell_owner.windows.close(paused.id); shell_owner.render()
		check("walking room resume restores input",true,core.gates.gameplay_input())
		key = InputEventKey.new(); key.physical_keycode = KEY_S; key.pressed = false; shell.get_viewport().push_input(key)
		key = InputEventKey.new(); key.physical_keycode = KEY_S; key.pressed = true; shell.get_viewport().push_input(key)
		for i in 60: await shell.get_tree().physics_frame
		key = InputEventKey.new(); key.physical_keycode = KEY_S; key.pressed = false; shell.get_viewport().push_input(key)
		check("walking room fresh backward input resumes travel",true,held.distance_to(body.ground_context(scope).position) > 0.25)
		check("walking room resumed motor stays healthy",true,shell_owner.ground.reason.is_empty())
		var recovery: int = core.gates.acquire("room-review-recovery",scope,["input"])
		shell_owner.render()
		check("walking room independent recovery exposes shell",[true,false],[chrome.visible,banner.visible])
		core.gates.release(recovery,"room-review-recovery"); shell_owner.render()
		check("walking room cleared recovery restores clear view",[false,true],[chrome.visible,banner.visible])
		if DisplayServer.get_name() != "headless": await capture(shell,"walking-room-walked")
		if DisplayServer.get_name() != "headless": await measure_room_view(shell,composition,"retro-320-palette")
	else:
		while is_instance_valid(shell) and shell.is_inside_tree() and core.snapshot().session == scope:
			sync.call()
			await shell.get_tree().process_frame
	chrome.visibility_changed.disconnect(sync); shell_owner.windows.changed.disconnect(sync); core.gates.changed.disconnect(sync)
	banner.free()
	return terminal(fixture)

func environment_punch_checks(shell: Control) -> void:
	var profile: Dictionary = core.player_combat.projection().attack.contact_profile.value
	shell_owner.view.place_facing(scope,{"version":1,"yaw":90.0,"pitch":0.0})
	var walk := InputEventKey.new(); walk.physical_keycode = KEY_W; walk.pressed = true; shell.get_viewport().push_input(walk)
	for i in 240: await shell.get_tree().physics_frame
	walk = InputEventKey.new(); walk.physical_keycode = KEY_W; walk.pressed = false; shell.get_viewport().push_input(walk)
	var selected := false
	var selected_yaw := 0.0
	for yaw in range(0,360,10):
		shell_owner.view.place_facing(scope,{"version":1,"yaw":float(yaw),"pitch":0.0})
		var aim: Dictionary = core.player_combat._contacts.capture("player",profile)
		if not aim.ok: continue
		var acquired: Dictionary = core.player_combat._contacts.acquire(aim,profile)
		if acquired.get("central",{}).get("found",false):
			observations.wall_selection = acquired.central
			selected_yaw = float(yaw)
			selected = true; break
	check("walking room actual nearby scenery selected",true,selected)
	if not selected: return
	var practice_before: Dictionary = core.actors.projection(scope,"player").record.progression.practice.duplicate(true)
	press("attack")
	for i in 100: await shell.get_tree().physics_frame
	var result: Dictionary = core.player_combat.projection().attack
	observations.wall_punch = result
	check("walking room actual scenery punch completes without recovery",true,result.get("phase") == "finished" and core.gates.gameplay_input())
	if not core.gates.gameplay_input(): return
	check("walking room wall impact has one completed contact",1,result.contacts.completed.size())
	check("walking room wall impact is actual static outcome","static-impact",result.contacts.completed[0].get("outcome",{}).get("settlement",{}).get("kind"))
	check("walking room wall impact grants no practice",practice_before,core.actors.projection(scope,"player").record.progression.practice)
	# Press into the actual blocking surface, then strike again at an angle.
	var blocked := InputEventKey.new(); blocked.physical_keycode = KEY_W; blocked.pressed = true; shell.get_viewport().push_input(blocked)
	press("attack")
	for i in 100: await shell.get_tree().physics_frame
	blocked = InputEventKey.new(); blocked.physical_keycode = KEY_W; blocked.pressed = false; shell.get_viewport().push_input(blocked)
	check("walking room blocked wall punch remains playable",true,core.player_combat.projection().attack.get("phase") == "finished" and core.gates.gameplay_input())
	# Controlled classifications on the same measured collider verify that an
	# unavailable action/door owner never receives an issued contact operation.
	var controlled_world := SurfaceOverride.new(core,shell_owner.view,shell_owner.placement,shell_owner.dungeon_assembly)
	for kind in ["solid","door"]:
		controlled_world.surface_kind = kind
		core.player_combat._contacts.bind(scope,controlled_world)
		press("attack")
		for i in 100: await shell.get_tree().physics_frame
		var unsupported: Dictionary = core.player_combat.projection().attack
		observations["unsupported_"+kind] = unsupported
		check("walking room unsupported "+kind+" finishes without recovery",true,unsupported.get("phase") == "finished" and core.gates.gameplay_input())
		check("walking room unsupported "+kind+" operation not issued",["not-issued"],unsupported.contacts.completed.map(func(c: Dictionary): return c.status))
	core.player_combat._contacts.bind(scope,contact_world)
	# Lose an impact acknowledgment, then use the real stock recovery path.
	core.physical.faults.after_static_impact = true
	press("attack")
	for i in 100:
		await shell.get_tree().physics_frame
		if not shell_owner._player_recovery_packet.is_empty(): break
	check("walking room lost impact acknowledgment is recoverable",false,shell_owner._player_recovery_packet.is_empty())
	var charged: int = fatigue()
	var draws_before: int = combat_draws()
	check("walking room impact retry succeeds",true,shell_owner.retry_player_attacks().ok)
	check("walking room impact retry cannot recharge fatigue",charged,fatigue())
	check("walking room impact retry consumes no random draw",draws_before,combat_draws())
	for i in 100: await shell.get_tree().physics_frame
	check("walking room retried impact finishes",true,core.player_combat.projection().attack.get("phase") == "finished" and core.gates.gameplay_input())
	core.physical.faults.after_static_impact = true
	press("attack")
	for i in 100:
		await shell.get_tree().physics_frame
		if not shell_owner._player_recovery_packet.is_empty(): break
	charged = fatigue()
	core.player_combat.cancel("recovery_cancelled")
	check("walking room cancel completes issued impact",true,shell_owner.retry_player_attacks().ok)
	check("walking room cancelled impact retains cost without recharge",charged,fatigue())
	check("walking room cancellation restores gameplay",true,core.gates.gameplay_input())
	# Isolated measured corner geometry, explicitly controlled classification.
	# Production aim/rays, player timing, costs and settlement remain real.
	var retreat := InputEventKey.new(); retreat.physical_keycode = KEY_S; retreat.pressed = true; shell.get_viewport().push_input(retreat)
	for i in 90: await shell.get_tree().physics_frame
	retreat = InputEventKey.new(); retreat.physical_keycode = KEY_S; retreat.pressed = false; shell.get_viewport().push_input(retreat)
	var corner := Node3D.new(); shell.add_child(corner)
	var aim: Dictionary = core.player_combat._contacts.capture("player",profile)
	var forward: Vector3 = aim.forward; var right: Vector3 = forward.cross(Vector3.UP)
	controlled_world.surface_kind = "solid"
	for side in 2:
		var wall := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
		box.size = Vector3(3,3,0.08) if side == 0 else Vector3(0.08,3,3)
		shape.shape = box; wall.add_child(shape); corner.add_child(wall)
		wall.global_transform = Transform3D(Basis.looking_at(forward,Vector3.UP),aim.origin+(forward if side == 0 else right)*0.55)
		controlled_world.corner_surfaces[wall.get_instance_id()] = "corner-wall-"+str(side)
	core.player_combat._contacts.bind(scope,controlled_world)
	for i in 3: await shell.get_tree().physics_frame
	var corner_targets := []
	for angle in [40.0,50.0]:
		shell_owner.view.place_facing(scope,{"version":1,"yaw":selected_yaw+angle,"pitch":0.0})
		press("attack")
		for i in 100: await shell.get_tree().physics_frame
		var angled: Dictionary = core.player_combat.projection().attack
		observations["corner_"+str(angle)] = angled
		check("walking room controlled corner "+str(angle)+" completes",true,angled.get("phase") == "finished" and core.gates.gameplay_input())
		for completed: Dictionary in angled.contacts.completed:
			if str(completed.target).begins_with("corner-wall-"): corner_targets.append(completed.target)
	check("walking room both corner faces receive impact",true,"corner-wall-0" in corner_targets and "corner-wall-1" in corner_targets)
	core.player_combat._contacts.bind(scope,contact_world); corner.free()
	shell_owner.view.place_facing(scope,{"version":1,"yaw":selected_yaw,"pitch":0.0})

func measure_room_view(shell: Control, composition: Node, label: String) -> void:
	var targets: Array = [composition.world,composition.sky,composition.processed]
	for target: SubViewport in targets: RenderingServer.viewport_set_measure_render_time(target.get_viewport_rid(),true)
	for i in 6: await shell.get_tree().process_frame
	var cpu := 0.0; var gpu := 0.0
	for i in 8:
		await shell.get_tree().process_frame
		for target: SubViewport in targets:
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(target.get_viewport_rid())
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(target.get_viewport_rid())
	if not observations.has("render_cost"): observations.render_cost = {}
	observations.render_cost[label] = {"cpu_ms_mean":cpu/8,"gpu_ms_mean":gpu/8,"source":str(composition.world.size)}

func terminal(fixture: Dictionary) -> Dictionary:
	var result: Dictionary = super.terminal(fixture)
	result.fixture = "room-review-v1"
	result.downstream = "Source dungeon LOC/MOVE walking, real CHAR/TIME and current AV/UI; controlled no-effects review entry. Actions, native SAVE joint agreement and audio remain pending."
	return result

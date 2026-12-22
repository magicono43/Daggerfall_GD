extends "res://tests/ph_population_play_cases.gd"
## Test-only arrival and fixed source on the two throne-room ledges. All solids, entry
## checks, equipment, attack and subsequent eligible movement use stock owners.
const STEP := 1.0/60.0
const FallEffects = preload("res://tests/ph_fall_effect_saves.gd")
var landings := []
var review: RefCounted
const PLAYER_STAGES := ["fall-player","fall-run","fall-gallery-player","fall-rappel"]
var lip := Vector3(44.95,32.0,-20.0)
var run_up := 0.0
var floor_y := 25.6
var expected_damage := 7
var movement_focus := "fall"
var opponent := ""
var hit_events := []

func install() -> void:
	core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
		var material := PackedByteArray(); material.resize(32); material[0] = 12
		return preload("res://scripts/rule/seed_derivation.gd").validate_material(material)
	var mods: RefCounted = host.controller.mods
	var gallery := stage in ["fall-gallery","fall-gallery-player","fall-rappel"]
	if gallery:
		lip = Vector3(38.95,25.6,-15)
		floor_y = 12.8
		expected_damage = 39
	if stage in ["fall-level","fall-force"]: run_up = 2.5
	var start := lip+Vector3.RIGHT*run_up
	# Give the arrival probe clearance over the fractional-height gallery mesh.
	var arrival := start+Vector3.UP*0.075 if gallery else start
	if stage in PLAYER_STAGES:
		var facing := Vector3.RIGHT if stage == "fall-rappel" else Vector3.LEFT
		preload("res://tests/ph_border_slopes.gd").install_markers(self,mods,{"throne":[arrival,facing]})
		mods.rescan()
		check("player marker profile saved",true,mods.save_profile().ok)
		return
	if stage in ["fall-force","fall-air-push","fall-origin","fall-origin-base"]:
		# The stock attack recovery can outlast the whole push. Leave
		# enough supported travel for the ordinary settled SAVE boundary.
		var profiles: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries
		var force: Dictionary = profiles.filter(func(r): return r.id == "door-capable")[0].value.knockback
		if stage in ["fall-origin","fall-origin-base"]:
			# Keep the identical seeded 11-point thrust and give it enough
			# run-out to land beyond 2.25 m face-only spacing on both runs.
			force.decay = 10.0
		else:
			force.decay = 5.0 if stage == "fall-force" else 13.0
			force.speed_cap = 1.0 if stage == "fall-force" else 3.25
		write(mods.root.path_join("Overrides/remaining.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"patch","entries":[{"id":"door-capable","value":{"knockback":force}}]}))
	preload("res://tests/ph_border_slopes.gd").install_markers(self,mods,{"throne":[arrival+Vector3.RIGHT*1.45,Vector3.LEFT]})
	var layout_path: String = mods.root.path_join("Overrides/border-layout.json")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	var data: Dictionary = layout.entries[0].value.data
	var path: String = mods.root.path_join("Mods/BorderReview/block.json")
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var block: Dictionary = envelope.entries[0].value.data
	var pose := preload("res://scripts/data/layout_formats.gd").transform([roundi(start.x*40),roundi(-start.y*40),roundi(-start.z*40)],[0,0,0])
	var marker := {"id":"rim","type":"flat","transform":pose,"texture":{"archive":199,"record":16},"marker_purpose":"fixed-enemy","flags":0,"sound_index":1,"magnitude":15}
	block.records.append(marker)
	block.structure.roots[0].append("rim")
	var source: Dictionary = data.population.sources.filter(func(s): return s.selection.id == "dungeon-skeleton")[0].duplicate(true)
	source.placement = "border-markers"; source.record = "rim"; source.alternatives = []
	source.guard = {"block":"packs/border.review#markers","transform":pose,"parameters":{"flags":0,"sound_index":1,"magnitude":15,"action":{}}}
	source.provenance = {"source":"Test-only fixed ledge target"}
	if stage == "fall-effects": FallEffects.install(self)
	if stage in ["fall-flight","fall-effects"]:
		var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json")).entries
		var custom: Dictionary = catalog.filter(func(r): return r.id == "dungeon-skeleton")[0].value
		var flying: Dictionary = catalog.filter(func(r): return r.id == "dungeon-skeleton-body")[0].value
		custom.movement = "flying-melee"; custom.body = "rim-flying-body"
		custom.health = {"mode":"monster","minimum":66,"maximum":66}
		flying.locomotion = "flying"
		source.selection.id = "rim-flier"
		source.support.flying_centre_y = 1.25
		write(mods.root.path_join("Overrides/rim-flier.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":[{"id":"rim-flier","value":custom},{"id":"rim-flying-body","value":flying}]}))
	if stage == "fall-death-unknown": source.selection.id = "unnamed-rim"
	if stage == "fall-death-bat":
		source.selection.id = "dungeon-bat"
		source.support.flying_centre_y = 1.1
	data.population.sources.append(source)
	write(path,JSON.stringify(envelope))
	write(layout_path,JSON.stringify(layout))
	var hp := 20 if stage in ["fall-lethal","fall-airborne"] else 66
	if stage.begins_with("fall-death"): hp = 12
	var fields := {"health":{"mode":"monster","minimum":hp,"maximum":hp}}
	if stage == "fall-death-mod":
		fields.public_name = "Ash {Guardian}"
		write(mods.root.path_join("Overrides/defeat.csv"),csv([row("play.enemy_death","en","Defeated {name:string:plain}!","replace","en","name:string:plain",false,false,false,"recovery")]))
	var operation := "patch"
	if stage == "fall-death-unknown":
		var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json")).entries
		var original: Dictionary = catalog.filter(func(r): return r.id == "dungeon-skeleton")[0].value
		fields = original.merged(fields,true)
		fields.erase("public_name")
		operation = "add"
	var target: String = source.selection.id if stage.begins_with("fall-death") else "dungeon-skeleton"
	write(mods.root.path_join("Overrides/rim-health.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":operation,"entries":[{"id":target,"value":fields}]}))
	if stage in ["fall-mod","fall-definitions"]:
		review = preload("res://tests/ph_enemy_fall_mod.gd").new()
		review.install(self)
	mods.rescan()
	check("isolated marker profile saved",true,mods.save_profile().ok)

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage == "fall-controls":
		await preload("res://tests/npc_fall_controls.gd").new().run(self)
		return finish_population()
	if stage not in ["fall-reader","fall-changed"]: install()
	if stage == "fall-definitions":
		review.invalid(fixture.classic_source)
		return finish_population()
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	host.controller.select_folder(fixture.classic_source)
	check("publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "fall-mod": review.published()
	host.set_physics_process(false)
	if stage in ["fall-reader","fall-changed"]:
		await read_landing()
		return finish_population()
	start_scenario("border-0"); await wait_entry(); await frames(3)
	check("checked local arrival",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = {"core":core._receipts.get(core.last_intent.id,{}),"provider":core.provider.timings,"message":shell.message}
		return result()
	# No voluntary pursuit while setting up the fixed comparison.
	core.sensing._candidate_targets.clear()
	if stage in PLAYER_STAGES:
		await player_drop()
		await return_title()
		return finish_population()
	var sources: Array = core.world.population.state.sources.values().filter(func(s): return s.identity.record == "rim")
	check("one authored target",1,sources.size())
	if sources.size() == 1:
		opponent = sources[0].actor
		if stage.begins_with("fall-death"): await preload("res://tests/ph_death_notice.gd").new().inspect(self)
		else: await course()
	await return_title()
	return finish_population()

func tick(count := 1, delta := STEP) -> void:
	await super.tick(count,delta)

func hp() -> int:
	return core.actors.projection(core.snapshot().session,opponent).record.current.health

func player_floor() -> Dictionary:
	var node: CharacterBody3D = shell.placement._actor
	var at := node.global_position
	var hit := node.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+Vector3.DOWN*1.5,1,[node.get_rid()]))
	if hit.is_empty(): return {}
	return {"y":hit.position.y,"x":at.x,"z":at.z,"record":shell.dungeon_assembly._hit_record(hit.collider,hit.shape)}

func rappel_grip() -> bool:
	key(KEY_S,true)
	for i in 100:
		await tick()
		if shell.ground.climbing.state.mode == "rappel": break
	key(KEY_S,false)
	var entered: bool = shell.ground.climbing.state.mode == "rappel"
	check("backward approach starts rappel",true,entered)
	if not entered: return false
	for i in 100:
		await tick()
		if shell.ground.climbing.state.mode != "rappel": break
	var secure: bool = shell.ground.climbing.state.mode == "secure" and shell.placement.air.protections.has("@move/climb")
	check("rappel reaches protected grip",true,secure)
	return secure

func player_drop() -> void:
	opponent = core.player_actor
	if stage in ["fall-gallery-player","fall-rappel"]: await tick(8)
	var start := player_floor()
	var initial := hp()
	observations.start = start
	observations.before = initial
	var aligned: bool = not start.is_empty() and start.record == "placement-00001/record-00174" and Vector3(start.x,start.y,start.z).distance_to(lip)<0.01
	check("player at skeleton starting point on same upper floor",true,aligned)
	if not aligned: return
	if stage == "fall-gallery-player" and DisplayServer.get_name() != "headless": await capture(host,"gallery-before")
	var observer := func(outcome: Dictionary):
		landings.append({"distance":outcome.distance,"damage":outcome.damage,"loss":outcome.health.get("applied",0),"protected":outcome.protected})
	shell.ground.landed.connect(observer)
	var peak := -INF
	var running := stage == "fall-run"
	var at: Vector3 = shell.placement._actor.global_position
	var trajectory := 0.0
	var gait := ""
	var rappel := stage == "fall-rappel"
	var top := float(start.y)
	if rappel:
		if not await rappel_grip():
			observations.climb = shell.ground.climbing.state.duplicate(true)
			shell.ground.landed.disconnect(observer)
			return
		check("no damage before release",initial,hp())
		at = shell.placement._actor.global_position
		top = at.y-shell.placement.snapshot().shape.height*0.5
		observations.grip_feet = top
		key(KEY_CTRL,true)
	else:
		if running: key(KEY_SHIFT,true)
		key(KEY_W,true)
	for i in 120:
		await tick()
		if rappel and i == 0: key(KEY_CTRL,false)
		var next: Vector3 = shell.placement._actor.global_position
		trajectory += at.distance_to(next)
		at = next
		if gait.is_empty(): gait = shell.ground.last.get("gait",{}).get("gait","")
		if shell.placement.air.airborne: peak = maxf(peak,shell.placement.air.peak)
		if not landings.is_empty() or not core.gates.simulation(): break
	if not rappel: key(KEY_W,false)
	if running: key(KEY_SHIFT,false)
	observations.gait = gait
	observations.trajectory = trajectory
	if not rappel: check("ordinary approach gait","run" if running else "walk",gait)
	var finish := player_floor()
	observations.finish = finish
	if stage == "fall-gallery-player" and DisplayServer.get_name() != "headless": await capture(host,"gallery-after")
	observations.landings = landings
	observations.peak = peak if is_finite(peak) else null
	observations.after = hp()
	check("player reaches same lower platform",true,not finish.is_empty() and finish.record == start.record and absf(finish.y-floor_y)<0.01 and absf(finish.z-lip.z)<0.01)
	if core.gates.simulation(): await tick(6)
	shell.ground.landed.disconnect(observer)
	check("one actual player landing",1,landings.size())
	if landings.size() != 1 or finish.is_empty(): return
	var event: Dictionary = landings[0]
	check("player feet traverse throne drop",true,not event.protected and absf(event.distance-(top-floor_y))<0.03)
	check("stock player landing formula",int(maxf(0.0,5*(event.distance-5))),event.damage)
	if rappel: check("release omits protected height",true,event.damage < expected_damage)
	else: check("matched stock throne drop",expected_damage,event.damage)
	check("actual HP loss matches landing once",event.damage,initial-hp())
	check("settled CHAR amount",event.damage,event.loss)

func course() -> void:
	check("60 Hz physics",60,Engine.physics_ticks_per_second)
	var body: Dictionary = core.enemies.placement._bodies[opponent]
	var start: Vector3 = body.node.global_position
	var space: PhysicsDirectSpaceState3D = body.node.get_world_3d().direct_space_state
	observations.spawn = {"actor":start,"player":shell.placement.snapshot().position,"hp":hp()}
	observations.floors = []
	for offset: float in [0.2,0.01,-0.01,-0.025,-0.05,-0.1,-0.15,-0.3,-0.8,-1.8,-2.3]:
		var x := lip.x-0.15+offset
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,lip.y+0.2,lip.z),Vector3(x,floor_y-1,lip.z),1,[body.node.get_rid()]))
		if not floor_hit.is_empty(): observations.floors.append([x,floor_hit.position.y,shell.dungeon_assembly._hit_record(floor_hit.collider,floor_hit.shape)])
	var valid_spawn: bool = absf(start.x-lip.x-run_up)<0.001 and absf(start.z-lip.z)<0.001 and absf(start.y-lip.y-(1.25 if stage in ["fall-flight","fall-effects"] else 0.95))<0.02 and absf(shell.placement.snapshot().position.x-start.x-1.45)<0.01 and observations.floors.size()==11 and absf(observations.floors[0][1]-lip.y)<0.001 and absf(observations.floors[-1][1]-floor_y)<0.001
	check("aligned near two actual throne floors",true,valid_spawn)
	if not valid_spawn: return
	if stage not in ["fall-flight","fall-effects"] and not ground_checks(body,start): return
	await attack(body,start)

func ground_checks(body: Dictionary, start: Vector3) -> bool:
	var tuning: Dictionary = core.movement.profile(opponent).value.surface
	var step: Vector3 = Vector3.RIGHT*(3.0/60.0)
	var valid := 0
	var started := Time.get_ticks_usec()
	for i in 500:
		var trial: Dictionary = body.motor.segment(start,step,tuning,true)
		if trial.ok and absf(trial.position.x-start.x-step.x)<0.001: valid += 1
	observations.ground_500_usec = Time.get_ticks_usec()-started
	check("ordinary grounded step",500,valid)
	if stage not in ["fall-level","fall-force"]:
		var route: Dictionary = body.motor.ground_route(start,Vector3.LEFT*(1.0 if stage == "fall-gallery" else 0.6),tuning)
		check("voluntary motor refuses the open edge",true,not route.ok and route.kind == "unsafe_drop")
		if route.ok: return false
	return valid == 500

func attack(body: Dictionary, start: Vector3) -> void:
	var initial := hp()
	await equip_population_weapon("dfu-item-113","daedric")
	check("drawn and still lined up",true,core.player_combat._drawn and start == body.node.global_position)
	if not core.player_combat._drawn or start != body.node.global_position: return
	contact_observer = func(e: Dictionary):
		if e.target == opponent: hit_events.append(e.component.duplicate(true))
	core.physical.component_settled.connect(contact_observer)
	var observer := func(e: Dictionary):
		if e.actor == opponent: landings.append(e.duplicate(true))
	core.movement.falls.landed.connect(observer)
	await strike()
	var force: Dictionary = core.movement._impulses.get(opponent,{}).duplicate(true)
	observations.strike = hit_events
	observations.landings = landings
	observations.impulse = force
	# Pin the current seeded opening strike independently for the origin case.
	var damage := 11 if stage in ["fall-origin","fall-origin-base"] else 16
	var admitted: bool = hit_events.size() == 1 and hit_events[0].Dp == damage and hit_events[0].actual_loss == damage and hit_events[0].knockback.kind == "replaced" and hp() == initial-damage and hp() > 0 and not force.is_empty()
	check("Daedric hit accepted and survived",true,admitted)
	if admitted:
		if stage in ["fall-flight","fall-effects"]: await flight(body,start,force)
		else: await observe_push(body,start,force)
	core.movement.falls.landed.disconnect(observer)

func strike() -> void:
	for i in 100:
		if core.player_combat.readiness().get("available",false): break
		await tick()
	face_enemy(opponent)
	var mouse := InputEventMouseButton.new(); mouse.button_index = MOUSE_BUTTON_RIGHT; mouse.pressed = true
	host.get_viewport().push_input(mouse); await tick()
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(0,160)
	host.get_viewport().push_input(gesture); await tick()
	mouse = mouse.duplicate(); mouse.pressed = false; host.get_viewport().push_input(mouse)
	for i in 75:
		await tick()
		if not hit_events.is_empty(): break

func saved_force(body: Dictionary) -> void:
	var movement: RefCounted = core.movement
	var read: Dictionary = movement.native_capture()
	check("supported force can be captured",true,read.ok)
	if not read.ok:
		observations.capture = read
		return
	var payload: Dictionary = read.payload
	var impulse: Dictionary = payload.impulses[opponent]
	var profile: Dictionary = movement.profile(opponent).value
	var links = preload("res://scripts/combat/npc_native_links.gd")
	check("force tied to actor policy",true,links.matching_force(impulse,body.body,profile))
	var original: Dictionary = impulse.policy.duplicate()
	impulse.policy.resistance = 0.125
	check("valid but substituted policy rejected",false,links.matching_force(impulse,body.body,profile))
	impulse.policy.speed_cap = 0
	check("unsafe force rejected",false,movement.native_validate(payload).ok)
	impulse.policy = original
	impulse.direction = preload("res://scripts/save/native_vectors.gd").encode(Vector3.UP)
	check("upward ground launch rejected",false,links.matching_force(impulse,body.body,profile))
	impulse.direction = preload("res://scripts/save/native_vectors.gd").encode(Vector3.ZERO)
	check("zero direction rejected",false,movement.native_validate(payload).ok)

func observe_push(body: Dictionary, start: Vector3, force: Dictionary) -> void:
	var expected: float = preload("res://scripts/rule/knockback.gd").integrate(force.strength,force.strength/force.policy.decay,force.policy).distance
	observations.free = expected
	var scope: String = core.snapshot().session
	var movement: RefCounted = core.movement
	var after_hit := hp()
	check("unobstructed travel clears rim and capsule",true,expected > 0.65 and force.direction.x < -0.99)
	if expected <= 0.65: return
	observations.samples = []
	movement.measure_updates = true
	var paused := false
	var gravity_only := false
	var writer := {}
	for i in (140 if stage == "fall-force" else 95):
		await tick()
		if i == 0 and stage in ["fall-level","fall-force"]: saved_force(body)
		if stage == "fall-force":
			if writer.is_empty() and movement.knocked_back(opponent) and core.player_combat.native_capture().ok and core.combat.native_capture().ok:
				var left: float = movement._impulses[opponent].strength
				var identity := await save_named(stage)
				check("supported ongoing impulse saved",false,identity.is_empty())
				if identity.is_empty(): return
				writer = {"identity":identity,"actor":opponent,"dead":false,"hp":hp(),"strength":left,"x":body.node.global_position.x}
				shell.save_picker.back(); shell.render(); select_control("Resume")
		if stage == "fall-mod" and shell._interval_recovery.get("stage") == "npc-landing":
			review.retry(after_hit)
		if not core.gates.simulation():
			observations.error = shell.message
			observations.recovery = shell._interval_recovery
			break
		if core.enemies._defeated.has(opponent): break
		var point: Vector3 = body.node.global_position
		observations.samples.append([i,point,hp(),movement.update_measurements.get(opponent,{}).duplicate()])
		if movement.falls.active.has(opponent):
			if stage in ["fall-airborne","fall-air-push"] and i == 38:
				writer = await save_descent(point)
				if writer.is_empty(): return
			if not movement.knocked_back(opponent):
				gravity_only = true
				check("gravity after decay has an independent scheduler obligation "+str(i),true,opponent in movement.required_updates())
			if not paused and i >= 8:
				paused = true
				if stage == "fall-origin":
					var s: RefCounted = core.world.spatial
					var prior: Dictionary = movement.falls.active[opponent].snapshot()
					var rules: Dictionary = s._policy
					s._policy = rules.merged({"horizontal_m":1.0,"vertical_m":0.5},true)
					s.synchronize(shell.placement,{"position":shell.placement.snapshot().position})
					s._policy = rules
					var shift: Vector3 = s.translation
					observations.shift = shift
					var active: RefCounted = movement.falls.active[opponent]
					check("push, velocity and absolute height across combined shift",true,shift.x != 0 and shift.y != 0 and active.velocity == prior.velocity and active.peak == prior.peak and active.origin_y == -shift.y and (point+shift).distance_to(body.node.global_position)<0.001)
					point += shift
					start += shift
				check("live descent allows motion capture",true,movement.native_capture().ok)
				var before: Dictionary = movement.falls.active[opponent].snapshot()
				var left: float = movement._impulses[opponent].strength
				var hold: int = core.gates.acquire("fall-pause",scope,["simulation","input"])
				await tick(3)
				core.gates.release(hold,"fall-pause")
				check("pause preserves pose, velocity, peak and push",true,body.node.global_position == point and before == movement.falls.active[opponent].snapshot() and left == movement._impulses[opponent].strength)
				var duplicate: Dictionary = movement.advance(movement._packet)
				check("same interval cannot spend more force",true,duplicate.ok and point == body.node.global_position and left == movement._impulses[opponent].strength)
		if not landings.is_empty() or (stage in ["fall-level","fall-force"] and not movement.knocked_back(opponent)): break
	movement.measure_updates = false
	check("ordinary simulation continues",true,core.gates.simulation())
	if not core.gates.simulation(): return
	if stage in ["fall-level","fall-force"]:
		var delta: Vector3 = start-body.node.global_position
		observations.travel = delta
		check("level travel agrees with integral",true,absf(delta.x-expected) < 0.001 and absf(delta.y)<0.01 and hp() == after_hit and landings.is_empty())
		if stage == "fall-force": check("supported SAVE boundary reached while moving",false,writer.is_empty())
		if not writer.is_empty():
			writer.finish_x = body.node.global_position.x
			write(sandbox.path_join("population-expected.json"),Bundle.json_bytes(writer).get_string_from_utf8())
		return
	check("fall survives push expiry",true,paused and gravity_only)
	check("one landing",1,landings.size())
	if landings.size() != 1: return
	var landing: Dictionary = landings[0]
	var delta: Vector3 = start-landing.position
	observations.travel = delta
	check("full travel onto actual lower floor",true,absf(delta.x-expected)<0.005 and absf(delta.y-(lip.y-floor_y))<0.02 and absf(landing.distance-(start.y-body.body.height*0.5-landing.impact_base))<0.001)
	if stage == "fall-mod": review.verify(force,landing)
	else:
		check("single independent hard landing",true,landing.hard and not landing.protected and landing.damage == int(5*(landing.distance-5)))
		check("matched stock throne drop",expected_damage,landing.damage)
	check("force, fall, impulse acknowledgement and HP delivery released",true,not movement.knocked_back(opponent) and not movement.falls.active.has(opponent) and movement.falls.pending.is_empty() and movement._impulse_receipts.is_empty() and core.actors.projection(scope,opponent).record.get("vitals",{}).get("receipt_count",0) == 0)
	var dead := stage in ["fall-lethal","fall-airborne"]
	check("correct lethal transition",dead,core.enemies._defeated.has(opponent))
	if dead != core.enemies._defeated.has(opponent): return
	if not dead:
		check("duplicate landing packet accepted",true,movement.advance(movement._packet).ok)
		check("health loss once",after_hit-int(landing.damage),hp())
	await tick(16)
	check("no repeat on continuing contact",1,landings.size())
	if dead:
		var remains: Dictionary = core.corpses.projection(scope,opponent)
		observations.remains = remains
		check("ready remains after landing",true,remains.get("ready",false))
		if not remains.get("ready",false): return
		var pos: Array = remains.placement.position
		check("remains on lower floor",true,absf(pos[0]-landing.position.x)<0.05 and absf(pos[1]-25.6)<0.1)
		check("one real loot collection",true,corpse_contents(opponent).ok and not corpse_contents(opponent).entries.is_empty())
	else:
		observations.resumed = [body.node.global_position,movement._states[opponent].result.kind]
		if stage in ["fall-origin","fall-origin-base"]:
			observations.pursuit = core.sensing.movement_intent(scope,opponent).get("destination",{}).duplicate(true)
			observations.last_move = movement._states[opponent].result.duplicate(true)
		check("voluntary pursuit resumes on new floor",true,body.node.global_position.x > landing.position.x+0.1 and absf(body.node.global_position.y-landing.position.y)<0.05)
	check("settled motion can save",true,movement.native_capture().ok)
	if stage in ["fall-airborne","fall-air-push"]:
		check("saved before impact",false,writer.is_empty())
		if writer.is_empty(): return
		writer.hp = hp()
		writer.dead = dead
		writer.damage = landing.damage
		writer.loss = landing.loss
		writer.distance = landing.distance
		writer.landing = [landing.position.x,landing.position.y,landing.position.z]
		if dead:
			writer.remains = core.corpses.projection(scope,opponent).placement
			writer.items = corpse_contents(opponent).entries
		write(sandbox.path_join("population-expected.json"),Bundle.json_bytes(writer).get_string_from_utf8())
	elif stage not in ["fall-mod","fall-origin","fall-origin-base"]: await save_landing(dead)

func save_descent(point: Vector3) -> Dictionary:
	var motion: RefCounted = core.movement
	var falls: RefCounted = motion.falls
	var speed: float = motion._impulses.get(opponent,{}).get("strength",0)
	var before: Dictionary = falls.native_rows()
	var position := [point.x,point.y,point.z]
	var expected := {"actor":opponent,"flight":before[opponent],"before":hp(),"position":position,"push":speed}
	observations.airborne = expected.duplicate(true)
	check("actual in-flight snapshot",true,point.y > 27 and point.y < 32 and before[opponent].down_speed > 0 and landings.is_empty())
	check("residual push case",stage == "fall-air-push",motion.knocked_back(opponent))
	check("attack settled by ordinary simulation",true,core.player_combat.native_capture().ok and core.combat.native_capture().ok)
	var identity := await save_named(stage)
	check("stock SAVE committed mid-descent",false,identity.is_empty())
	if identity.is_empty(): return {}
	expected.identity = identity
	check("save leaves time, HP and fall intact",true,before == falls.native_rows() and not core.gates.simulation() and expected.before == hp() and landings.is_empty() and core.enemies.placement._bodies[opponent].node.global_position == point)
	var owner: RefCounted = shell.placement.persistence
	var captured: Dictionary = owner.capture_records(core.provider,core.snapshot().session)
	check("MOVE owns fall record",true,captured.ok and captured.payload.has("npc_falls"))
	if not captured.ok or not captured.payload.has("npc_falls"): return {}
	var payload: Dictionary = captured.payload
	var saved: Dictionary = payload.npc_falls
	check("actor, peak and speed retained",true,Equal.equal_input(saved.actors,before))
	var row: Dictionary = saved.actors[opponent]
	row.down_speed = 10000
	check("invalid fall speed rejected",false,owner.save_validate(payload).ok)
	row.down_speed = before[opponent].down_speed
	row.peak = point.y-5
	check("peak below feet rejected",false,owner.save_validate(payload).ok)
	row.peak = before[opponent].peak
	saved.actors["missing-actor"] = row
	check("fall requires matching body",false,owner.save_validate(payload).ok)
	saved.actors.erase("missing-actor")
	saved.policy.gravity += 1
	check("changed gravity rejected",false,owner.save_validate(payload).ok)
	saved.policy.gravity -= 1
	check("intact snapshot still valid",true,owner.save_validate(payload).ok)
	var state := melee_snapshot()
	var linked := {"base/mechanisms":shell.dungeon_assembly.mechanism_owner().snapshot()}
	for pair in [["actor","character"],["world","world"],["movement","movement"],["rules","rules"],["npc","npc"]]:
		if not state[pair[0]].ok:
			check("linked payload ready "+pair[0],true,false)
			return {}
		linked["base/"+pair[1]] = state[pair[0]].payload
	var joined: Dictionary = owner.save_validate_links(linked)
	check("airborne NPC and MOVE agree",true,joined.ok)
	if joined.ok:
		linked["base/movement"].erase("npc_falls")
		check("missing airborne record rejected",false,owner.save_validate_links(linked).ok)
	shell.save_picker.back(); shell.render(); select_control("Resume")
	return expected

func save_landing(dead: bool) -> void:
	if not await settle_play_boundary():
		check("save boundary reached",true,false)
		return
	var identity := await save_named(stage)
	check("save committed",false,identity.is_empty())
	if identity.is_empty(): return
	var expected := {"identity":identity,"actor":opponent,"dead":dead,"hp":hp()}
	if dead:
		expected.remains = core.corpses.projection(core.snapshot().session,opponent).placement
		expected.items = corpse_contents(opponent).entries
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes(expected).get_string_from_utf8())

## Controlled source contribution using current published effect models and
## MAGIC publication/expiry indexing. Spell targeting is outside this fixture.
func effects(names: Array) -> bool:
	var timed: RefCounted = core.timed_effects
	var rows := {}
	for id: String in names:
		var model: Dictionary = timed.model(id)
		if not model.ok:
			check("effect available "+id,true,false)
			return false
		rows[id] = {"id":id,"model":model.value,"order":rows.size()+1,"caster":opponent,"effect":id,"power":1,"expires_fraction":0,"expires_ms":9007199254740000}
	var result: Dictionary = timed._publish(opponent,rows,"fixture-"+str(timed._revision))
	check("actual timed publication "+str(names),true,result.ok)
	return result.ok

func flight(body: Dictionary, start: Vector3, force: Dictionary) -> void:
	var movement: RefCounted = core.movement
	var after := hp()
	# Clear only the controlled pursuit input so a flyer cannot voluntarily
	# steer back over the platform between protection changes.
	core.sensing._retaliation.erase(opponent)
	core.sensing._tracks.erase(opponent)
	core.sensing._targets.erase(opponent)
	var plan: Dictionary = body.motor._sweep(body.node.get_world_3d().direct_space_state,start,force.direction*2.2,movement.profile(opponent).value.surface)
	observations.air_sweep = str(plan)
	observations.air_steps = []
	for i in 50:
		await tick()
		observations.air_steps.append([body.node.global_position,movement._states[opponent].result.kind])
		if not movement.knocked_back(opponent): break
	var at_edge: Vector3 = body.node.global_position
	var free: float = preload("res://scripts/rule/knockback.gd").integrate(force.strength,force.strength/force.policy.decay,force.policy).distance
	observations.flight = [start,at_edge]
	check("active flier follows actual 3D force over the void",true,at_edge.x < 43.5 and (start+force.direction*free).distance_to(at_edge)<0.01 and movement.falls.active.is_empty())
	await tick(6)
	check("active flight has no gravity debt",true,body.node.global_position == at_edge and hp() == after)
	if at_edge.x >= 43.5: return
	if stage == "fall-effects":
		await FallEffects.new().writer(self)
		return
	if not effects(["paralysis"]): return
	await tick(10)
	var released: Vector3 = body.node.global_position
	check("paralyzed flyer falls without pursuit",true,released.y < at_edge.y-0.2 and movement.falls.active.has(opponent))
	if not effects([]): return
	await tick(4)
	check("recovered altitude control ends segment",true,movement.falls.active.is_empty() and body.node.global_position == released and landings.is_empty())
	if not effects(["paralysis","levitation"]): return
	await tick(8)
	check("actual levitation protects the paralyzed flyer",true,body.node.global_position == released and movement.falls.active.is_empty())
	if not effects(["paralysis","slow-fall"]): return
	await tick(12)
	var slow: Vector3 = body.node.global_position
	check("Slow Fall limits descent",true,slow.y < released.y and released.y-slow.y < 0.21 and movement.falls.active.has(opponent))
	if not effects(["paralysis"]): return
	for i in 90:
		await tick()
		if not landings.is_empty(): break
	check("paralyzed flyer reaches platform once",1,landings.size())
	if landings.is_empty(): return
	observations.flight.append_array([released,slow,body.node.global_position])
	var landing: Dictionary = landings[0]
	check("damage starts at protection loss",true,absf(landing.distance-(slow.y-body.body.height*0.5-landing.impact_base))<0.001 and landing.damage > 0 and after-hp() == landing.damage)
	await tick(4)
	if not effects(["paralysis","slow-fall"]): return
	await tick(2)
	check("settled paralyzed flyer stays landed",true,landings.size() == 1 and movement.falls.active.is_empty())
	if not effects([]): return
	# Give the recovered actor a second, short flight through the same
	# admitted capsule operation. No stale height or CHAR result may survive.
	var state: Dictionary = movement._states[opponent]
	var owner: Node3D = core.enemies.placement
	var scope: String = core.snapshot().session
	var pose: Dictionary = owner.sensory_pose(scope,opponent,body.layout_ticket)
	var request := {"session":scope,"actor":opponent,"layout_ticket":body.layout_ticket,"sequence":state.sequence+1,
		"from":pose.position,"motion":Vector3.UP*2.0,"forward":pose.forward,"mode":"air"}
	var ascent: Dictionary = owner.advance_actor(movement,request,movement.profile(opponent).value.surface)
	check("new ascent after regaining control",true,ascent.ok and ascent.travel.y > 1.99)
	if not ascent.ok: return
	state.sequence += 1
	check("second ascent acknowledged",true,owner.release_motion(movement,scope,opponent,state.sequence))
	if ascent.travel.y <= 1.99 or not effects(["paralysis"]): return
	var restored := hp()
	for i in 45:
		await tick()
		if landings.size() > 1: break
	check("second fall lands independently",true,landings.size() == 2 and landings[1].id != landing.id and absf(landings[1].distance-2.0)<0.02 and landings[1].damage == 0 and hp() == restored and movement.falls.pending.is_empty())
	effects([])

func resume_descent(expected: Dictionary) -> void:
	var movement: RefCounted = core.movement
	var body: Dictionary = core.enemies.placement._bodies[opponent]
	var position: Vector3 = body.node.global_position
	var rows: Dictionary = movement.falls.native_rows()
	observations.restored = {"position":position,"rows":rows,"hp":hp()}
	check("no second retained fall in placement",false,shell.placement.persistence._payload.has("npc_falls"))
	check("exact unresolved height and speed",true,Equal.equal_input(rows.get(opponent),expected.flight))
	check("same airborne position",true,position.distance_to(preload("res://scripts/save/native_context.gd").unpack(expected.position))<0.0001)
	check("same remaining push",true,absf(movement._impulses.get(opponent,{}).get("strength",0)-expected.push)<0.00001)
	check("no offline landing",true,landings.is_empty() and hp() == expected.before and opponent in movement.required_updates())
	if not rows.has(opponent): return
	for i in 60:
		await tick()
		if not landings.is_empty(): break
	await tick(12)
	observations.landings = landings
	check("one landing after restored ticks",1,landings.size())
	if landings.size() != 1: return
	var event: Dictionary = landings[0]
	check("uninterrupted landing site",true,event.position.distance_to(preload("res://scripts/save/native_context.gd").unpack(expected.landing))<0.0001)
	check("same distance and damage as uninterrupted",true,absf(event.distance-expected.distance)<0.0001 and event.damage == expected.damage and event.loss == expected.loss)
	check("descent released and saveable again",true,movement.falls.active.is_empty() and movement.falls.pending.is_empty() and movement.native_capture().ok)

func read_landing() -> void:
	var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json"))).value
	if expected.has("death_setting"):
		var pref: RefCounted = host.controller.providers.combat_preferences
		check("saved death message choice at fresh launch",expected.death_setting,pref.value(pref.DEATH_TEXT))
		start_scenario("border-0")
		await wait_entry()
		check("fresh entry with saved preference",true,core.snapshot().ready)
		if not core.snapshot().ready: return
		shell.windows.open("settings",core.snapshot().session)
		shell.render()
		var toggle := host.find_child("DeathText",true,false) as CheckButton
		check("settings shows saved opt-in",true,toggle != null and toggle.button_pressed == expected.death_setting)
		shell.windows.close(shell.windows.top().id)
		shell.render()
		await return_title()
		return
	opponent = expected.actor
	if expected.has("effect_saves"):
		await FallEffects.new().reader(self,expected)
		return
	var observer := func(e: Dictionary): landings.append(e)
	core.movement.falls.landed.connect(observer)
	await load_slot(expected.identity)
	check("cold entry ready",true,core.snapshot().ready)
	if core.snapshot().ready:
		if expected.has("flight"): await resume_descent(expected)
		elif expected.has("strength"):
			var body: Dictionary = core.enemies.placement._bodies[opponent]
			var remaining: float = core.movement._impulses.get(opponent,{}).get("strength",0)
			check("cold restore preserves supported push",true,absf(remaining-expected.strength)<0.00001 and absf(body.node.global_position.x-expected.x)<0.0001)
			for i in 140:
				if not core.movement.knocked_back(opponent): break
				await tick()
			check("only remaining travel spent",true,not core.movement.knocked_back(opponent) and absf(body.node.global_position.x-expected.finish_x)<0.001)
		else: await tick(6)
		check("health preserved",int(expected.hp),hp())
		if not expected.has("flight"): check("no fall restarted",true,landings.is_empty() and core.movement.falls.active.is_empty())
		check("defeat preserved",expected.dead,core.enemies._defeated.has(opponent))
		if expected.dead:
			var remains: Dictionary = core.corpses.projection(core.snapshot().session,opponent)
			check("one restored corpse on same floor",true,remains.ready and Equal.equal_input(expected.remains.position,remains.placement.position) and Equal.equal_input(expected.remains.sole,remains.placement.sole))
			check("same loot identities and quantities",true,Equal.equal_input(expected.items,corpse_contents(opponent).entries))
		await return_title()
	else: observations.failure = core._receipts
	core.movement.falls.landed.disconnect(observer)

extends "res://tests/ph_movement_cases.gd"
## Climbing production boundary course. Fixed seed and stock resolved input.
class ChanceOverride extends RefCounted:
	var calls := 0
	var failed_grabs := 0
	func calculate(value: Dictionary) -> int:
		calls += 1 # Fixture observation only; no gameplay mutation or RNG.
		if value.base == 40:
			failed_grabs += 1
			return -1000000 # Explicit MOD rejection branch for airborne-grab coverage.
		return preload("res://scripts/rule/climbing_formula.gd").new().calculate(value)-1
var rule_callback: RefCounted
var moving_surfaces := []
var wall_jump_events := []
func observe_wall_jump(value: Dictionary) -> void:
	if value.kind == "jump": wall_jump_events.append(value.duplicate(true))
func observe_mechanism(key: String, kind: String, _point: Vector3) -> void:
	if kind != "open": return
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	var state: Dictionary = mechanisms._states[key]
	moving_surfaces.append(not shell.dungeon_assembly.climb_surface(shell.placement.snapshot().ticket,{"collider":state.body,"shape":0}).get("ok",false))
func run(h: Control, fixture: Dictionary) -> Dictionary:
	if fixture.get("movement_focus") == "cave":
		preload("res://tests/ph_cave_climbing.gd").install(self,h.controller.mods)
	if fixture.get("movement_focus") == "rules":
		var root: String = h.controller.mods.root
		var package := manifest("climb.review"); package.content = ["climb.json"]; package.capabilities = ["data.climb-policy-v1"]
		write(root.path_join("Mods/Climb/mod.json"),JSON.stringify(package))
		write(root.path_join("Mods/Climb/climb.json"),JSON.stringify({"domain":"move.climb","path":"policy","operation":"patch","entries":[{"id":"player","value":{"speed_divisor":4,"entry_seconds":0.7,"start_chance":70,"grab_chance":40,"continue_chance":100,"recovery_chance":100}}]}))
		write(root.path_join("Overrides/climb.json"),JSON.stringify({"domain":"move.climb","path":"policy","operation":"patch","entries":[{"id":"player","value":{"speed_divisor":5}}]}))
		h.controller.mods.rescan()
		if not h.controller.mods.rows().any(func(r: Dictionary): return r.id == "climb.review" and r.enabled): h.controller.mods.edit("climb.review","toggle")
		rule_callback = ChanceOverride.new()
		check("climbing RULE replacement stages through MOD",true,h.controller.providers.formulas.stage("climb.review","1.0.0",[{"hook":"move.climbing-chance","contract":"climbing-formula-v1","callback":rule_callback.calculate}]).ok)
	if fixture.get("movement_focus") == "native":
		write(h.controller.mods.root.path_join("Overrides/climb-failure-review.json"),JSON.stringify({"domain":"move.climb","path":"policy","operation":"patch","entries":[{"id":"player","value":{"start_chance":70,"continue_chance":50,"grab_chance":40,"recovery_chance":20}}]}))
		observations.failure_control = "Original 70/50/40/20 published only in this isolated native course to qualify retained slipping and recovery."
	if fixture.get("movement_focus") == "pillars":
		write(h.controller.mods.root.path_join("Overrides/climb-geometry.json"),JSON.stringify({"domain":"move.climb","path":"policy","operation":"patch","entries":[{"id":"player","value":{"start_chance":100,"continue_chance":100,"grab_chance":100,"recovery_chance":100}}]}))
		observations.geometry_control = "Explicit published 100 base chances isolate pillar geometry; genuine checks/RNG/practice still run. Shipped vertical-slice baseline is now also 100/100/100/100."
	return await super.run(h,fixture)
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-climbing-v1"; return r
func movement_review() -> void:
	if movement_focus == "cave":
		await preload("res://tests/ph_cave_climbing.gd").new().run(self)
		return
	if stage == "movement-contact-reader":
		await climbing_reader()
		return
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(6)
	check("ordinary PH climbing entry",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	if movement_focus == "casting":
		await jump_spell_course()
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	mechanisms.cue.connect(observe_mechanism)
	var ordinary: Dictionary = mechanisms._states.values().filter(func(s: Dictionary): return s.ordinary and not s.open)[0]
	check("stationary solid source door has stable climb identity",true,shell.dungeon_assembly.climb_surface(shell.placement.snapshot().ticket,{"collider":ordinary.body,"shape":0}).get("ok",false))
	if movement_focus == "rappel":
		await rappel_course()
		await return_title()
		return
	if movement_focus == "rules":
		var definition: Dictionary = core.actors.definitions.query("move.climb","policy","player").record
		check("real loose wins climbing speed over MOD",true,definition.value.speed_divisor == 5 and definition.fields.speed_divisor.provider == "@loose")
		check("real MOD entry cadence reaches motor",true,shell.ground.climbing.policy.entry_seconds == 0.7 and definition.fields.entry_seconds.provider == "climb.review")
	var candidates := []
	for key: String in shell.dungeon_assembly._committed.bindings:
		var b: Dictionary = shell.dungeon_assembly._committed.bindings[key]
		if b.record.type != "model": continue
		var bounds: AABB = b.bounds
		if bounds.size.y > 4 and bounds.size.x < 8 and bounds.size.z < 8 and bounds.get_center().distance_to(Vector3(30,20,-27)) < 25:
			candidates.append({"key":key,"model":b.record.model_id,"bounds":bounds,"identity":b.identity})
	observations.pillar_candidates = candidates
	if movement_focus == "pillar-probe":
		var posture: Dictionary = shell.placement.prepare_ground_posture(shell.ground,core.snapshot().session,"standing",shell.ground.profile.surface)
		var surface: RefCounted = shell.ground.climbing.solver(posture)
		var start := Vector3(23.62659,13.73211,-15.799)
		var rows := []
		for y: float in [14.55,14.72,14.9,15.1]:
			for z: float in [-15.95,-16.1,-16.25,-16.388,-16.5]:
				var center := Vector3(start.x,y,z)
				var raised := Vector3(start.x,y,start.z)
				var floor_hit: Dictionary = surface.ray(Vector3(start.x,16,z),Vector3(start.x,12,z))
				rows.append({"center":center,"clear":surface.clear(center),"up":surface.route(start,raised),"across":surface.route(raised,center),"wall":surface.probe(center,Vector3.FORWARD),"floor":floor_hit.get("position"),"normal":floor_hit.get("normal"),"support":shell.placement._ground_support(surface.space,center,surface.dimensions,shell.ground.profile.surface,0.03)})
		observations.plinth_probe = rows
		for key: String in ["placement-00001/record-00043","placement-00001/record-00044"]:
			var binding: Dictionary = shell.dungeon_assembly._committed.bindings[key]
			observations[key] = {"bounds":binding.bounds,"model":binding.record.model_id}
		await return_title(); return
	if movement_focus == "pillars":
		await pillar_course()
		await return_title()
		return
	var approach := plan(Vector3(24.95,0.92,-20.0),0.12,0.2)
	check("ordinary passages reach a vertical source wall",true,not approach.is_empty() and await walk_path(approach,0.08))
	check("actual operating doors invalidate climb support while moving",true,not moving_surfaces.is_empty() and moving_surfaces.all(func(value): return value))
	var a: Node3D = shell.placement
	var start: Vector3 = a.snapshot().position
	observations.start = start
	var walls := []
	var all_hits := []
	for n in 16:
		var direction := Vector3.FORWARD.rotated(Vector3.UP,n*TAU/16)
		var hit: Dictionary = shell.dungeon_assembly.geometry_ray(a.snapshot().ticket,start,start+direction*12)
		all_hits.append(hit)
		if hit.get("found",false) and absf(hit.normal.y) < 0.05: walls.append(hit)
	observations.walls = walls
	observations.all_hits = all_hits
	check("opening has an eligible real wall",true,not walls.is_empty())
	if walls.is_empty(): return
	if movement_focus == "casting":
		if not core.player_combat._drawn:
			key(KEY_X,true); await frames(2); key(KEY_X,false)
		await frames(45)
		check("weapon visible before climb",true,core.player_combat.readiness().visible)
	var wall: Dictionary = walls[0]
	aim(wall.position)
	key(KEY_W,true)
	for tick in 240:
		await host.get_tree().physics_frame
		if shell.ground.climbing.active() or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); await frames(2)
	observations.attached = {"state":shell.ground.climbing.state.duplicate(true),"pose":a.snapshot(),"last":shell.ground.last,"reason":shell.ground.reason}
	check("stock forward attaches on source wall",true,shell.ground.climbing.state.mode == "secure")
	if shell.ground.climbing.state.mode != "secure": return
	if movement_focus == "casting":
		await casting_on_wall()
		await return_title()
		return
	if movement_focus == "rules": check("selected climbing hook reaches real checks once",true,rule_callback.calls == shell.ground.climbing.state.check_sequence and rule_callback.calls > 0)
	var before_inspection: Dictionary = core.randomness.snapshot().sources.climbing
	var query: RefCounted = shell.ground.climbing.solver(shell.ground.last.posture)
	for i in 12: query.probe(a.snapshot().position,-shell.ground.climbing.state.contact.normal,shell.ground.climbing.state.contact)
	check("contact inspection consumes no random draw",before_inspection,core.randomness.snapshot().sources.climbing)
	if movement_focus == "rules":
		var builds: int = shell.dungeon_assembly.measurements.unique_geometry_builds
		var times: Array[int] = []
		var found := 0
		for i in 256:
			var started := Time.get_ticks_usec()
			var hit: Dictionary = query.probe(a.snapshot().position,-shell.ground.climbing.state.contact.normal,shell.ground.climbing.state.contact)
			times.append(Time.get_ticks_usec()-started)
			if not hit.is_empty(): found += 1
		times.sort()
		observations.contact_cost = {"queries":256,"found":found,"median_usec":times[128],"p95_usec":times[243],"maximum_usec":times[-1],"geometry_instances":shell.dungeon_assembly.measurements.geometry_instances,"unique_builds_before":builds,"unique_builds_after":shell.dungeon_assembly.measurements.unique_geometry_builds,"entry_timings":core.provider.timings.duplicate(true),"composition_prepare_usec":observations.prepare_usec}
		check("full PH composition contact queries reuse prepared geometry",true,found == 256 and builds == 137 and builds == shell.dungeon_assembly.measurements.unique_geometry_builds and shell.dungeon_assembly.measurements.geometry_instances == 365)
	var before: Vector3 = a.snapshot().position
	shell.ground.retry_activity()
	var before_idle: Dictionary = core.actors.projection(core.snapshot().session,"player").record.duplicate(true)
	var before_check: int = shell.ground.climbing.state.check_sequence
	await frames(65)
	shell.ground.retry_activity()
	var after_idle: Dictionary = core.actors.projection(core.snapshot().session,"player").record
	check("secure idle holds",true,a.snapshot().position.distance_to(before) < 0.0001 and shell.ground.climbing.state.mode == "secure")
	check("idle creates no check or practice",true,before_check == shell.ground.climbing.state.check_sequence and before_idle.progression.practice.climbing == after_idle.progression.practice.climbing)
	check("idle pays real climbing fatigue",true,after_idle.current.fatigue < before_idle.current.fatigue)
	observations.idle = {"before":before_idle.current.fatigue,"after":after_idle.current.fatigue,"game_usec":after_idle.activity.game-before_idle.activity.game,"phase":shell.ground.climbing.state.phase}
	key(KEY_W,true); await frames(24); key(KEY_W,false); await frames(2)
	check("forward climbs upward",true,a.snapshot().position.y > before.y+0.1)
	if movement_focus == "rules":
		key(KEY_W,true); await frames(2)
		check("resolved loose speed used by physical consumer",true,absf(shell.ground.last.actual_metres_per_second-shell.ground.last.gait.reference_metres_per_second/5.0) < 0.001)
		for tick in 600:
			await host.get_tree().physics_frame
			if a.snapshot().position.y > before.y+2.5 or not shell.ground.reason.is_empty(): break
		key(KEY_W,false)
		observations.before_failed_grab = {"pose":a.snapshot().position,"mode":shell.ground.climbing.state.mode,"reason":shell.ground.reason}
		key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(2)
		var peak: float = a.air.peak
		var failures_before: int = rule_callback.failed_grabs
		key(KEY_W,true)
		for tick in 35:
			await host.get_tree().physics_frame
			if rule_callback.failed_grabs > failures_before: break
		key(KEY_W,false)
		check("real MOD failed air grab does not end fall history",true,rule_callback.failed_grabs > failures_before and a.air.airborne and shell.ground.climbing.state.mode == "" and not a.air.protections.has("@move/climb") and a.air.peak == peak)
		observations.failed_air_grab = {"calls":rule_callback.failed_grabs,"state":shell.ground.climbing.state.duplicate(true),"pose":a.snapshot(),"peak_before":peak,"air":a.air.snapshot()}
		await return_title()
		return
	if movement_focus == "native":
		await climbing_writer()
		await return_title()
		return
	key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(2)
	check("crouch releases without toggle",true,not shell.ground.climbing.active() and not shell.ground.gait.crouch_selected)
	if movement_focus == "contact":
		await approach_angle_course()
		await posture_and_analog()
	await return_title()

func casting_on_wall() -> void:
	var actor: String = core.player_actor
	var scope: String = core.snapshot().session
	var weapon: Dictionary = core.player_combat.readiness()
	check("climbing hides weapon and prevents attacks",true,weapon.restrictions.climbing and not weapon.visible and not weapon.available)
	var prior: String = shell.message
	key(KEY_X,true); await frames(2); key(KEY_X,false)
	check("climb keeps weapon hidden silently",[false,prior],[core.player_combat.readiness().visible,shell.message])
	key(KEY_F,true); await frames(3); key(KEY_F,false); await frames(2)
	check("stock spellbook opens on wall",true,shell.spellbook_view.active())
	if not shell.spellbook_view.active(): return
	var entry: Dictionary = core.magic.browse(scope,actor).entries.filter(func(e: Dictionary): return e.spell == "starter-fortify-strength")[0]
	var quote: Dictionary = core.casting.selection_quote(core.magic.capture(scope,actor,entry.id).intent)
	var mana: int = core.actors.vital_projection(scope,actor).current.magicka
	var strength: int = core.actors.attribute_projection(scope,actor,"strength").live
	shell.spellbook_view.highlight(entry.id)
	shell.spellbook_view.activate("ready")
	await frames(2)
	check("cast admitted on wall",true,core.casting.casting(actor) and shell.ground.climbing.active())
	for i in 24: await host.get_tree().physics_frame
	check("cast paid exactly once",mana-int(quote.cost),core.actors.vital_projection(scope,actor).current.magicka)
	check("effect applied while attached",true,shell.ground.climbing.active() and core.actors.attribute_projection(scope,actor,"strength").live > strength)
	await climbing_spell_course()
	var y: float = shell.placement.snapshot().position.y
	key(KEY_W,true); await frames(12); key(KEY_W,false)
	check("climb control returns",true,shell.placement.snapshot().position.y > y)
	key(KEY_CTRL,true); await frames(2); key(KEY_CTRL,false); await frames(3)
	check("release restores ordinary control",true,not shell.ground.climbing.active() and core.gates.gameplay_input() and not core.casting.casting(actor))

func spell_step() -> void:
	host._physics_process(1.0/60.0)

func cast_from_book(spell: String) -> bool:
	key(KEY_F,true); shell.deliver_input(); key(KEY_F,false); await frames(2)
	var view: Control = shell.spellbook_view
	check("book opens for "+spell,true,view.active())
	if not view.active(): return false
	for entry: Dictionary in view.model.entries:
		if entry.spell == spell:
			view.highlight(entry.id); view.activate("ready"); await frames(2)
			for i in 20: spell_step()
			var sources: Dictionary = core.timed_effects._states.get(core.player_actor,{})
			var applied := sources.values().any(func(r: Dictionary): return r.spell == spell)
			check("paid stock source active "+spell,true,applied)
			return applied
	check("stock grant "+spell,true,false)
	return false

func approach_expiry(action: String, seconds: float) -> void:
	# Advance the ordinary TIME owner while stationary. Leave only the short
	# last interval for fixed-step takeoff or wall travel.
	shell.ground.retry_activity()
	for i in 150:
		var rows: Array = core.timed_effects._states.get(core.player_actor,{}).values().filter(func(r: Dictionary): return r.model.action == action)
		if rows.is_empty(): break
		var clock: Dictionary = core.calendar.query()
		var left: float = (core.timed_effects._due(rows[0])-float(clock.timestamp))*1000.0/float(clock.rate_units)
		if left <= seconds+0.001: break
		if not shell.advance_calendar(minf(1.0,left-seconds)): break

func jump_trial() -> Dictionary:
	var air: RefCounted = shell.placement.air
	var y: float = shell.placement.snapshot().position.y
	key(KEY_SPACE,true); spell_step(); key(KEY_SPACE,false)
	var result := {"velocity":air.velocity.y,"apex":0.0,"lost_midair":false,"ticks":0}
	for i in 100:
		spell_step()
		result.apex = maxf(result.apex,shell.placement.snapshot().position.y-y)
		result.ticks += 1
		if not air.airborne: break
		if not core.timed_effects.traversal_for(core.player_actor).jumping: result.lost_midair = true
	check("ordinary landing",true,not air.airborne and shell.ground.reason.is_empty())
	for i in 3: spell_step()
	return result

func jump_spell_course() -> void:
	host.set_physics_process(false)
	var first := jump_trial()
	if await cast_from_book("classic-spell-036") and await cast_from_book("classic-spell-036"):
		check("jump recast extends one source",1,core.timed_effects._states[core.player_actor].size())
		check("jump alone cannot enhance climbing",false,core.timed_effects.traversal_for(core.player_actor).climbing)
		approach_expiry("jumping",0.16)
		var high := jump_trial()
		var last := jump_trial()
		observations.jump = [first,high,last]
		check("one E=0.6 impulse at actual takeoff",true,absf(high.velocity-first.velocity-4.5*0.6)<0.001)
		check("midair expiry preserves raised apex",true,high.lost_midair and high.apex>first.apex+0.2)
		check("ordinary next jump",true,first.velocity>0 and absf(first.velocity-last.velocity)<0.001 and absf(first.apex-last.apex)<0.01)
	if await cast_from_book("starter-slow-fall"):
		check("Slow Fall blocks takeoff",0.0,jump_trial().velocity)
		approach_expiry("slow-fall",0.0)
		for i in 3: spell_step()
	host.set_physics_process(true)

func wall_sample() -> Dictionary:
	var g: RefCounted = shell.ground
	var facts: Dictionary = core.actors.native_climbing_traits(core.snapshot().session,core.player_actor)
	var cap: Dictionary = core.actors.climbing_capabilities(core.snapshot().session,core.player_actor)
	var p: Dictionary = g.climbing.policy
	var values := {"profile":p,"base":int(p.continue_chance),"climbing":cap.climbing,"luck":cap.luck,"khajiit":facts.khajiit,"enhanced":facts.enhanced}
	var rule := preload("res://scripts/rule/climbing_formula.gd").new()
	var raw := rule.calculate(values)
	values.base = 40 # Stock checks are already guaranteed. Expose the skill term independently.
	var start: float = shell.placement.snapshot().position.y
	var times := []
	key(KEY_W,true)
	for i in 10:
		var t := Time.get_ticks_usec()
		spell_step()
		times.append(Time.get_ticks_usec()-t)
	key(KEY_W,false)
	var speed: float = (shell.placement.snapshot().position.y-start)*6.0
	var walk: float = g.last.gait.reference_metres_per_second
	spell_step()
	return {"speed":speed,"walk":walk,"ticks_us":times,"stock":raw,"base40":rule.calculate(values),"enhanced":facts.enhanced,"grip":g.climbing.active()}

func climbing_spell_course() -> void:
	host.set_physics_process(false)
	var before := wall_sample()
	if await cast_from_book("starter-climbing"):
		check("climbing cannot enhance jump",false,core.timed_effects.traversal_for(core.player_actor).jumping)
		var during := wall_sample()
		approach_expiry("climbing",0.0)
		spell_step()
		var after := wall_sample()
		observations.wall_spell = [before,during,after]
		check("wall grip and independent live capability",true,before.grip and during.grip and after.grip and not before.enhanced and during.enhanced and not after.enhanced)
		check("same wall Walk/3 doubles and reverts",true,absf(before.speed-before.walk/3)<0.01 and absf(during.speed-minf(3.0,2*before.speed))<0.01 and absf(after.speed-before.speed)<0.01)
		check("stock guaranteed checks and uncapped skill benefit",true,before.stock>=100 and during.stock>=100 and after.stock>=100 and during.base40>before.base40 and after.base40==before.base40)
	host.set_physics_process(true)

func approach_angle_course() -> void:
	await frames(45)
	var forward: Vector3 = shell.placement.snapshot().forward
	var count: int = shell.ground.climbing.state.check_sequence
	var random_before: Dictionary = core.randomness.snapshot().sources.climbing.duplicate(true)
	var origin: Vector3 = shell.placement.snapshot().position
	aim(origin+forward.rotated(Vector3.UP,deg_to_rad(25))*10+Vector3.UP*0.65); await frames(2)
	key(KEY_W,true); await frames(55); key(KEY_W,false); await frames(2)
	check("stock oblique wall slide never initiates climbing",true,not shell.ground.climbing.active() and shell.ground.climbing.state.check_sequence == count)
	check("rejected approach draws no climbing RNG",random_before,core.randomness.snapshot().sources.climbing)
	aim(shell.placement.snapshot().position+forward*10+Vector3.UP*0.65); await frames(2)

func wait_grip() -> bool:
	key(KEY_W,true)
	for tick in 240:
		await host.get_tree().physics_frame
		if shell.ground.climbing.state.mode == "secure" or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); await frames(2)
	return shell.ground.climbing.state.mode == "secure"
func axis(control: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new(); event.device = 71; event.axis = control; event.axis_value = value
	host.get_viewport().push_input(event)
func posture_and_analog() -> void:
	await frames(50)
	key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(8)
	check("ordinary crouch selected before wall entry",true,shell.placement.snapshot().physical.posture == "crouched")
	var low := Node3D.new(); host.add_child(low)
	var pose: Dictionary = shell.placement.snapshot()
	var ceiling: Vector3 = pose.position+Vector3.UP*(pose.shape.height*0.5+0.10)
	fixture_box(low,Vector3(1.0,0.08,1.0),ceiling)
	await frames(2)
	var blocked_checks: int = shell.ground.climbing.state.check_sequence
	key(KEY_W,true); await frames(55); key(KEY_W,false)
	check("insufficient standing clearance rejects entry without check",true,not shell.ground.climbing.active() and shell.ground.climbing.state.check_sequence == blocked_checks and shell.placement.snapshot().physical.posture == "crouched")
	low.free(); await frames(2)
	check("crouched approach can enter with standing clearance",true,await wait_grip())
	check("climb stands while retaining desired crouch",true,shell.placement.snapshot().physical.posture == "standing" and shell.placement.snapshot().desired_posture == "crouched")
	key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(35)
	check("exit restores actual desired crouch safely",true,not shell.ground.climbing.active() and shell.placement.snapshot().physical.posture == "crouched")
	key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(8)
	var configuration: Dictionary = preload("res://scripts/input/binding_configuration.gd").defaults()
	configuration.response.crouch_mode = "hold"
	check("existing MOVE configuration admits hold posture",true,shell.ground.configure(configuration))
	check("hold-mode entry",true,await wait_grip())
	key(KEY_CTRL,true); await frames(6)
	check("held Crouch release cannot resize posture",true,not shell.ground.climbing.active() and shell.placement.snapshot().physical.posture == "standing")
	key(KEY_CTRL,false); await frames(35)
	check("analog course attached",true,await wait_grip())
	shell.ground.input.connection_changed(71,true)
	check("simulated controller selected through normal owner",true,shell.ground.input.select_controller(71))
	axis(JOY_AXIS_LEFT_X,-0.5); await frames(8)
	var expected: float = shell.ground.last.gait.reference_metres_per_second/shell.ground.climbing.policy.speed_divisor*((0.5-0.15)/0.85)
	check("analog lateral strength reaches physical motion",true,absf(shell.ground.last.actual_metres_per_second-expected) < 0.002)
	key(KEY_SHIFT,true); key(KEY_ALT,true); await frames(4)
	check("run/sneak confer no climbing speed bonus",true,absf(shell.ground.last.actual_metres_per_second-expected) < 0.002)
	key(KEY_SHIFT,false); key(KEY_ALT,false); axis(JOY_AXIS_LEFT_X,0); axis(JOY_AXIS_LEFT_Y,-0.6); await frames(2)
	var checks_before: int = shell.ground.climbing.state.check_sequence
	key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(30)
	check("held analog Forward cannot regrab after voluntary exit",true,not shell.ground.climbing.active() and shell.ground.climbing.state.check_sequence == checks_before and not shell.placement.air.protections.has("@move/climb"))
	axis(JOY_AXIS_LEFT_Y,0); await frames(3)
	check("neutral analog intent releases regrab gate",false,shell.ground.climbing.state.gate)
	check("deliberate fresh approach regrabs",true,await wait_grip())
	await check_delivery_retry()
	if not shell.ground.climbing.active(): check("post-retry wall grip",true,await wait_grip())
	shell.ground.retry_activity()
	var jumping_before: int = core.actors.projection(core.snapshot().session,"player").record.progression.practice.jumping
	var normal: Vector3 = shell.ground.climbing.state.contact.normal
	core.actors.activity_committed.connect(observe_wall_jump)
	key(KEY_W,true); key(KEY_SPACE,true); await frames(2)
	check("wall Jump has bounded actual upward/outward flight",true,shell.placement.air.airborne and shell.placement.air.takeoff.get("kind") == "wall-exit" and shell.placement.air.velocity.y > 0 and shell.placement.air.velocity.dot(normal) > 0 and shell.placement.air.velocity.length() < 4.0)
	await frames(8); key(KEY_SPACE,false); await frames(40); key(KEY_W,false)
	core.actors.activity_committed.disconnect(observe_wall_jump)
	check("held wall Jump pays/awards exactly once",true,wall_jump_events.size() == 1 and wall_jump_events[0].requested > 0 and core.actors.projection(core.snapshot().session,"player").record.progression.practice.jumping == jumping_before+1)
	check("held Forward does not turn wall exit into regrab",true,not shell.ground.climbing.active())
	check("exit leaves a valid current native climbing record",true,preload("res://scripts/move/climbing.gd").valid(shell.ground.climbing.state,shell.ground.climbing.policy))

func check_delivery_retry() -> void:
	key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(40)
	shell.ground.retry_activity()
	var before: int = core.actors.projection(core.snapshot().session,"player").record.progression.practice.climbing
	var draws: int = core.randomness.snapshot().sources.climbing.logical_count
	shell.ground.time_owner.faults.lost_climb_release_once = true
	key(KEY_W,true)
	for tick in 240:
		await host.get_tree().physics_frame
		if not shell.ground._jump_debt.is_empty() or not shell.ground.reason.is_empty(): break
	key(KEY_W,false)
	check("lost acknowledgement retains assigned check delivery",true,not shell.ground.climbing.pending.is_empty() and not shell.ground._jump_debt.is_empty())
	var success: bool = shell.ground.climbing.pending.get("result",{}).get("success",false)
	check("lost acknowledgement charges one actual practice use",before+1,core.actors.projection(core.snapshot().session,"player").record.progression.practice.climbing)
	var retried: Dictionary = shell.ground.retry_activity()
	check("technical retry resolves original result",true,retried.ok and (shell.ground.climbing.state.mode == "secure") == success)
	check("technical retry draws and awards once",true,core.randomness.snapshot().sources.climbing.logical_count == draws+1 and core.actors.projection(core.snapshot().session,"player").record.progression.practice.climbing == before+1)
	check("completed retry work and unperformed TIME proposal released",true,shell.ground.climbing.pending.is_empty() and shell.ground._jump_debt.is_empty() and core.actors.activity.pending.is_empty() and shell.ground.time_owner._proofs.is_empty() and shell.ground.time_owner._proposal.is_empty())
	await frames(2)

func climb_observation() -> Dictionary:
	var scope: String = core.snapshot().session
	var actor: Dictionary = core.actors.projection(scope,"player").record
	return {"climb":preload("res://scripts/move/climbing.gd").portable(shell.ground.climbing.state),"position":preload("res://scripts/save/native_context.gd").vector(shell.placement.snapshot().position),"pools":actor.current.duplicate(true),"practice":actor.progression.practice.duplicate(true),"events":actor.activity.last_events.duplicate(true),"posture":shell.placement.snapshot().desired_posture}

func climbing_writer() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var expected := []
	for mode: String in ["secure","slipping"]:
		if mode == "slipping":
			if shell.save_picker.active(): shell.save_picker.back()
			shell.render(); select_control("Resume"); await frames(2)
			key(KEY_A,true)
			for tick in 360:
				await host.get_tree().physics_frame
				if shell.ground.climbing.state.mode == "slipping" or not shell.ground.climbing.active() or not shell.ground.reason.is_empty(): break
			key(KEY_A,false)
			check("natural continuation failure produces slipping",true,shell.ground.climbing.state.mode == "slipping")
			if shell.ground.climbing.state.mode != "slipping": break
		var identity := await save_named("Climbing "+mode)
		check("new native "+mode+" save",true,not identity.is_empty())
		if identity.is_empty(): observations.native_failure = shell.placement.persistence.capture_records(core.provider,core.snapshot().session); return
		var observation := climb_observation(); observation.identity = identity; observation.mode = mode; expected.append(observation)
		var payload: Dictionary = shell.placement.persistence.capture_records(core.provider,core.snapshot().session).payload
		var changed := payload.duplicate(true); changed.player.climb.contact.definition = "0".repeat(64)
		check("changed support uses explicit native placement failure "+mode,false,shell.placement.persistence.validate_pose(changed,shell.placement.snapshot().ticket).ok)
		changed = payload.duplicate(true); changed.player.climb.phase = 99
		check("native phase rejects impossible schedule "+mode,false,shell.placement.persistence.save_validate(changed).ok)
		changed = payload.duplicate(true); changed.ground.climb_policy.speed_divisor = 17
		check("native locked climbing policy cannot change "+mode,false,shell.placement.persistence.save_validate(changed).ok)
		check("settled check data released "+mode,true,shell.ground.climbing.pending.is_empty() and shell.ground._jump_debt.is_empty() and core.actors.activity.pending.is_empty())
	write(sandbox.path_join("climb-native.json"),Bundle.json_bytes(expected).get_string_from_utf8())
	check("writer produced both current modes",2,expected.size())

func climbing_reader() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("climb-native.json")))
	check("cold expected state uses exact bounded decimal inverse",true,decoded.ok)
	if not decoded.ok: return
	var expected: Array = decoded.value
	check("cold reader receives two new saves",2,expected.size())
	for saved: Dictionary in expected:
		var hold: int = core.gates.acquire("climb-observation","",["simulation","input"])
		await load_slot(saved.identity)
		check("cold "+saved.mode+" restore ready",true,core.snapshot().ready)
		if not core.snapshot().ready:
			observations.native_load_failure = core._receipts.get(core.last_intent.id,{})
			core.gates.release(hold,"climb-observation"); return
		var actual := climb_observation()
		observations["native_actual_"+saved.mode] = actual
		observations["native_expected_"+saved.mode] = saved
		for field in ["climb","position","pools","practice","events","posture"]:
			check("cold "+saved.mode+" retains "+field,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(saved[field],actual[field]))
		var mode: String = shell.ground.climbing.state.mode
		var phase: float = shell.ground.climbing.state.phase
		await frames(20)
		check("paused "+saved.mode+" preserves timer and mode",true,shell.ground.climbing.state.mode == mode and shell.ground.climbing.state.phase == phase)
		core.gates.release(hold,"climb-observation")
		var before: Vector3 = shell.placement.snapshot().position
		key(KEY_W,true); await frames(8); key(KEY_W,false)
		check("cold "+saved.mode+" resumes physical motion",true,shell.placement.snapshot().position.distance_to(before) > 0.02 and shell.ground.reason.is_empty())
		await return_title()

func pillar_course() -> void:
	# First reach the real room on foot from Explore, with actual doors. The
	# following detached probes inspect collision and never relocate the player.
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6)]:
		var approach := plan(waypoint,0.18,0.2)
		var reached: bool = not approach.is_empty() and await walk_path(approach,0.08)
		check("ordinary pillar room route "+str(waypoint),true,reached)
		if not reached: observations.pillar_route_failure = shell.ground.last; return
	var a: Node3D = shell.placement
	var posture: Dictionary = a.prepare_ground_posture(shell.ground,core.snapshot().session,"standing",shell.ground.profile.surface)
	var surface: RefCounted = shell.ground.climbing.solver(posture)
	var reports := []
	for key: String in ["placement-00001/record-00043","placement-00001/record-00244"]:
		var b: Dictionary = shell.dungeon_assembly._committed.bindings[key]
		var bounds: AABB = b.bounds
		var centre := bounds.get_center()
		for height: float in [20.0]:
			var origin := Vector3(centre.x,height,bounds.end.z+2)
			var hit: Dictionary = surface.ray(origin,Vector3(centre.x,height,centre.z))
			if hit.is_empty(): continue
			var start: Vector3 = hit.position+hit.normal*(surface.dimensions.radius+shell.ground.climbing.policy.gap)
			for sign_value: float in [-1.0,1.0]:
				var position := start; var contact: Dictionary = surface.probe(position,-hit.normal)
				if not surface.clear(position) or contact.is_empty():
					reports.append({"key":key,"height":height,"sign":sign_value,"clear":false,"start":start}); continue
				var winding := 0.0; var distance := 0.0; var blocked := false; var normals := {}
				for fragment in 1200:
					var result: Dictionary = surface.follow(position,contact,Vector2(sign_value,0),0.02)
					if result.distance < 0.0001: blocked = true; break
					var old_angle := atan2(position.x-centre.x,position.z-centre.z)
					position = result.position; contact = result.contact; distance += result.distance
					winding += wrapf(atan2(position.x-centre.x,position.z-centre.z)-old_angle,-PI,PI)
					normals[str(Vector3(snappedf(contact.normal.x,0.1),0,snappedf(contact.normal.z,0.1)))] = true
					if absf(winding) >= TAU-0.02: break
				reports.append({"key":key,"height":height,"sign":sign_value,"clear":true,"blocked":blocked,"winding":winding,"distance":distance,"from":start,"to":position,"contact":contact,"normals":normals.size()})
				print("PH PILLAR ",reports[-1])
		var usable: Array = reports.filter(func(row: Dictionary): return row.key == key and row.get("clear",false) and not row.get("blocked",true) and absf(row.get("winding",0)) > TAU-0.03)
		check("actual source pillar has a full clear circuit both ways "+key,true,usable.any(func(row): return row.sign < 0) and usable.any(func(row): return row.sign > 0))
	observations.pillar_circuits = reports
	await physical_pillar_routes()

func physical_pillar_routes() -> void:
	for key: String in ["placement-00001/record-00043","placement-00001/record-00244"]:
		var b: Dictionary = shell.dungeon_assembly._committed.bindings[key]
		var bounds: AABB = b.bounds
		var centre := bounds.get_center()
		var path := plan(Vector3(centre.x,13.72,bounds.end.z+1.2),0.16,0.2)
		var reached: bool = not path.is_empty() and await walk_path(path,0.07)
		check("stock walk reaches pillar plinth "+key,true,reached)
		if not reached: return
		aim(Vector3(centre.x,20,centre.z)); await frames(2)
		key(KEY_W,true)
		var transitions := []; var previous_mode := ""
		for tick in 600:
			await host.get_tree().physics_frame
			var mode: String = shell.ground.climbing.state.mode
			if mode != previous_mode or shell.ground.last.has("climb_transition"):
				transitions.append({"tick":tick,"mode":mode,"pose":shell.placement.snapshot().position,"motion":shell.ground.last.duplicate(true)}); previous_mode = mode
			if shell.placement.snapshot().position.y >= 20 or not shell.ground.reason.is_empty(): break
		var held_motion: Dictionary = shell.ground.last.duplicate(true)
		key(KEY_W,false); await frames(2)
		var attached: bool = shell.ground.climbing.state.mode == "secure" and shell.placement.snapshot().position.y >= 20
		check("stock climb reaches usable pillar band "+key,true,attached)
		if not attached:
			observations["pillar_attach_"+key] = {"pose":shell.placement.snapshot(),"state":shell.ground.climbing.state.duplicate(true),"last":held_motion,"reason":shell.ground.reason,"edge":shell.ground.climbing.rappel.duplicate(true),"transitions":transitions}
			return
		key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(2)
		var grabs: int = shell.ground.climbing.state.check_sequence
		check("actual airborne release is unprotected "+key,true,shell.placement.air.airborne and not shell.placement.air.protections.has("@move/climb"))
		check("fresh deliberate airborne grab succeeds "+key,true,await wait_grip() and shell.ground.climbing.state.check_sequence == grabs+1 and shell.placement.air.protections.has("@move/climb"))
		await actual_wrap(key,centre,KEY_D,TAU)
		await actual_wrap(key,centre,KEY_A,PI)
		await actual_wrap(key,centre,KEY_D,PI)
		await actual_wrap(key,centre,KEY_A,TAU)
		key(KEY_D,true); key(KEY_W,true); await frames(25); key(KEY_W,false); key(KEY_S,true); await frames(25); key(KEY_D,false); key(KEY_S,false)
		check("diagonal up/down stays on pillar "+key,true,shell.ground.climbing.state.mode == "secure" and shell.ground.reason.is_empty())
		var position: Vector3 = shell.placement.snapshot().position
		var phase: float = shell.ground.climbing.state.phase
		var count: int = shell.ground.climbing.state.check_sequence
		await frames(60)
		check("post-corner idle preserves grip phase without checks "+key,true,shell.placement.snapshot().position.distance_to(position) < 0.0001 and shell.ground.climbing.state.phase == phase and shell.ground.climbing.state.check_sequence == count)
		await labelled_capture("climb-pillar-"+b.record.id,"Actual pillar wrap — stock input; explicit geometry-test check probabilities")
		# Descend through the actual supported base and resume ordinary walking.
		key(KEY_S,true)
		for tick in 600:
			await host.get_tree().physics_frame
			if not shell.ground.climbing.active() or not shell.ground.reason.is_empty(): break
		key(KEY_S,false); await frames(3)
		if shell.ground.climbing.active(): key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(120)
		# The shaft may return onto its real 0.85m plinth. Back off that ledge
		# through ordinary air/landing before asking the ground-only route planner
		# for the next pillar; the planner must not relocate us off the plinth.
		key(KEY_S,true)
		for tick in 160:
			await host.get_tree().physics_frame
			if shell.placement.snapshot().position.y < 14.0 and not shell.placement.air.airborne: break
		key(KEY_S,false); await frames(3)
		check("ordinary short-drop departure leaves pillar plinth "+key,true,shell.placement.snapshot().position.y < 14.0 and not shell.ground.climbing.active() and shell.ground.reason.is_empty())

func actual_wrap(label: String, centre: Vector3, control: Key, required: float) -> void:
	var a: Node3D = shell.placement
	var winding := 0.0; var previous: Vector3 = a.snapshot().position
	var start: Vector3 = previous
	var phase: float = shell.ground.climbing.state.phase
	var entry: int = shell.ground.climbing.state.check_sequence
	key(control,true)
	for tick in 600:
		await host.get_tree().physics_frame
		var position: Vector3 = a.snapshot().position
		winding += wrapf(atan2(position.x-centre.x,position.z-centre.z)-atan2(previous.x-centre.x,previous.z-centre.z),-PI,PI)
		previous = position
		if absf(winding) >= required-0.02 or shell.ground.climbing.state.mode != "secure" or not shell.ground.reason.is_empty(): break
	key(control,false); await frames(2)
	var record := {"from":start,"to":a.snapshot().position,"winding":winding,"mode":shell.ground.climbing.state.mode,"phase_start":phase,"phase_end":shell.ground.climbing.state.phase,"checks":shell.ground.climbing.state.check_sequence-entry,"reason":shell.ground.reason}
	observations[label+"_wrap_"+str(control)+"_"+str(required)] = record
	print("ACTUAL WRAP ",label," ",record)
	check("actual pillar "+label+" wrap "+str(control)+" "+str(required),true,absf(winding) >= required-0.02 and shell.ground.climbing.state.mode == "secure" and shell.ground.reason.is_empty())

func begin_rappel(edge: Dictionary) -> bool:
	var path := plan(edge.point,0.12,0.2)
	if path.is_empty() or not await walk_path(path,0.06): return false
	var origin: Vector3 = shell.placement.snapshot().position
	aim(origin-edge.axis*10+Vector3.UP*0.65); await frames(2)
	key(KEY_S,true)
	for tick in 100:
		await host.get_tree().physics_frame
		if shell.ground.climbing.state.mode == "rappel" or not shell.ground.reason.is_empty(): break
	key(KEY_S,false)
	return shell.ground.climbing.state.mode == "rappel"

func rappel_course() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	# The source ledge is approached through real passages and doors. Repeated
	# interruption cases restore a new standing save of that same ordinary visit.
	for waypoint: Vector3 in [Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(3.2,13.72,-11.7),Vector3(25,13.72,-25.6),Vector3(39,26.52,-40)]:
		var route := plan(waypoint,0.18,0.2)
		if route.is_empty() or not await walk_path(route,0.08): check("rappel ledge approach",true,false); return
	var edge := ledge(5.5,11.0)
	check("real reachable rappel ledge",true,not edge.is_empty())
	if edge.is_empty(): return
	observations.rappel_ledge = edge
	var path := plan(edge.point,0.12,0.2)
	check("real rappel ledge walked",true,not path.is_empty() and await walk_path(path,0.06))
	var identity := await save_named("Climbing ledge interruptions")
	check("new standing ledge save",true,not identity.is_empty())
	if identity.is_empty(): return
	if shell.save_picker.active(): shell.save_picker.back()
	shell.render(); select_control("Resume"); await frames(2)
	for purpose: String in ["complete","blocked","abort","replacement"]:
		if purpose != "complete": await load_slot(identity); await frames(3)
		var before: int = core.actors.projection(core.snapshot().session,"player").record.progression.practice.climbing
		var started := await begin_rappel(edge)
		check("backward departure starts checked rappel "+purpose,true,started)
		if not started:
			observations["rappel_failure_"+purpose] = {"pose":shell.placement.snapshot(),"state":shell.ground.climbing.state.duplicate(true),"last":shell.ground.last.duplicate(true),"reason":shell.ground.reason}
			return
		var token: int = shell.ground.climbing.save_hold
		var sequence: int = shell.ground.climbing.state.check_sequence
		check("rappel blocks save without freezing simulation "+purpose,true,token != 0 and core.gates.blocked("save") and core.gates.simulation() and not core.provider.save_capture_boundary(core.snapshot().session).ok)
		check("positioning never protects a fall "+purpose,true,not shell.placement.air.protections.has("@move/climb"))
		if purpose == "replacement":
			await load_slot(identity); await frames(2)
			check("session replacement releases old rappel token",true,not core.gates._holds.has(token) and not shell.ground.climbing.active() and shell.ground.climbing.save_hold == 0)
			continue
		shell.pause(); var elapsed: float = shell.ground.climbing.rappel.elapsed; var pose: Vector3 = shell.placement.snapshot().position
		await frames(25)
		check("pause retains rappel stage and save ownership "+purpose,true,shell.ground.climbing.rappel.elapsed == elapsed and shell.placement.snapshot().position == pose and core.gates._holds.has(token))
		shell.render(); select_control("Resume")
		if purpose == "blocked":
			var target: Vector3 = shell.ground.climbing.rappel.points[-1]
			var fixture := Node3D.new(); host.add_child(fixture)
			fixture_box(fixture,Vector3(2,0.1,2),target+Vector3.DOWN*0.65)
			for tick in 100:
				await host.get_tree().physics_frame
				if shell.ground.climbing.state.mode != "rappel": break
			check("new obstruction aborts positioning without grip/practice",true,not shell.ground.climbing.active() and not shell.placement.air.protections.has("@move/climb") and shell.ground.climbing.save_hold == 0 and core.actors.projection(core.snapshot().session,"player").record.progression.practice.climbing == before)
			fixture.free(); await frames(2)
		elif purpose == "abort":
			var independent: int = core.gates.acquire("climb-other",core.snapshot().session,["save"])
			key(KEY_CTRL,true); await frames(1); key(KEY_CTRL,false); await frames(1)
			check("Crouch abort consumes edge and releases only own block",true,not shell.ground.climbing.active() and not shell.ground.gait.crouch_selected and not core.gates._holds.has(token) and core.gates._holds.has(independent))
			core.gates.release(independent,"climb-other")
		else:
			for tick in 100:
				await host.get_tree().physics_frame
				if shell.ground.climbing.state.mode != "rappel" or not shell.ground.reason.is_empty(): break
			shell.ground.retry_activity()
			check("released Backward continues to actual guaranteed grip",true,shell.ground.climbing.state.mode == "secure" and shell.placement.air.protections.has("@move/climb") and shell.ground.reason.is_empty())
			check("rappel has one completion use and no entry roll",true,core.actors.projection(core.snapshot().session,"player").record.progression.practice.climbing == before+1 and shell.ground.climbing.state.check_sequence == sequence)
			check("completed rappel work/save block released",true,shell.ground.climbing.rappel.is_empty() and not shell.ground.climbing.completion_pending and shell.ground.climbing.save_hold == 0 and not core.gates._holds.has(token))
			await labelled_capture("climb-rappel","Actual source ledge to climbing handoff")



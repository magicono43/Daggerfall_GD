extends "res://tests/m2_persistence_cases.gd"
## Stock entry/owners and fixed eligible inputs; no substitute successful provider.
func result() -> Dictionary:
	if RenderingServer.frame_pre_draw.is_connected(observe_native_cover):
		RenderingServer.frame_pre_draw.disconnect(observe_native_cover)
		if stage == "encounter-reader":
			check("P3 native load never renders uncovered",0,_uncovered_frames)
			check("P3 native load actually renders covered frames",true,_covered_frames > 0)
		observations.covered_frames = _covered_frames
	return super.result()
func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		# Rendered automation supplies focused input through the stock focus owner.
		# A background desktop launch must not freeze the controlled eligible clock.
		if shell._focus_hold != 0: shell.focus_changed(true)
		host._physics_process(delta)
		await host.get_tree().physics_frame
		if core.snapshot().ready and shell.windows.top().is_empty() and not core.gates.simulation() and not observations.has("first_hold"):
			observations.first_hold = {"core":core.snapshot(),"message":shell.message,"ground":shell.ground.reason,"player_recovery":shell._player_recovery_packet,"enemy_recovery":shell._attack_recovery_packet,"motion":str(core.movement._result)}
func melee_snapshot() -> Dictionary:
	var state := snapshot()
	state["rules"] = core.physical.persistence.capture_records(core.provider,core.snapshot().session)
	state["npc"] = core.enemies.persistence.capture_records(core.provider,core.snapshot().session)
	return state
func close_picker() -> void:
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume")
func punch(down := false) -> void:
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true
	host.get_viewport().push_input(event); await tick()
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(0,160) if down else Vector2(-160,0)
	host.get_viewport().push_input(gesture); await tick()
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
	await tick(22)
func face_enemy(opponent: String) -> void:
	var enemy: Dictionary = core.enemies.placement.projection(core.snapshot().session,opponent)
	var delta: Vector3 = enemy.position-shell.placement.snapshot().position
	var vertical: float = shell.view.camera.global_position.y-enemy.position.y
	shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(delta.x,-delta.z)),"pitch":rad_to_deg(atan2(vertical,Vector2(delta.x,delta.z).length()))})
func settle_play_boundary() -> bool:
	for i in 160:
		if core.combat.native_capture().ok and core.player_combat.native_capture().ok and core.movement.native_capture().ok: return true
		if not core.gates.simulation(): return false
		await tick()
	return false
func additional_checks(_identity: Dictionary, _state: Dictionary) -> void: pass
func before_encounter() -> Dictionary: return {}
func encounter_probe(_opponent: String) -> bool: return false
func prepare_appearance() -> void:
	var controller: RefCounted = host.controller
	if stage == "encounter-writer":
		var package: Dictionary = manifest("p3.appearance")
		package.capabilities = ["data.enemy-visuals-v1"]; package.content = ["appearance.json"]
		var root: String = controller.mods.root.path_join("Mods/P3Appearance")
		write(root.path_join("mod.json"),JSON.stringify(package))
		write(root.path_join("appearance.json"),JSON.stringify({"domain":"av.enemy-visuals","path":"catalog","operation":"patch","entries":[{"id":"rat","value":{"scale":0.95}}]}))
		write(controller.mods.root.path_join("Overrides/p3-appearance.json"),JSON.stringify({"domain":"av.enemy-visuals","path":"catalog","operation":"patch","entries":[{"id":"rat","value":{"scale":1.05}}]}))
		controller.mods.rescan(); controller.mods.edit("p3.appearance","toggle")
func appearance_check(opponent: String, expected: float) -> void:
	var read: Dictionary = core.actors.definitions.query("av.enemy-visuals","catalog","rat")
	check("P3 real loose appearance attribution",true,read.ok and read.record.fields.scale.provider == "@loose")
	check("P3 appearance override reaches actual renderer",true,shell.enemy_visuals.instances.has(opponent) and absf(float(shell.enemy_visuals.instances[opponent].profile.value.scale)-expected) < 0.000001)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.connect(observe_native_cover)
	var started := Time.get_ticks_usec()
	if stage.begins_with("encounter-invalid-"):
		var requirements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/m2_melee.json")).entries[0].value.requirements
		match stage.trim_prefix("encounter-invalid-"):
			"slot": requirements.opponents[0].slot = "missing-required-slot"
			"archetype": requirements.opponents[0].archetype = "missing-required-archetype"
			"policy": requirements.combat.policy = "missing-required-policy"
		write(host.controller.mods.root.path_join("Overrides/p3-invalid.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"m2-melee-room","value":{"requirements":requirements}}]}))
		host.controller.select_folder(fixture.classic_source)
		check("P3 invalid required reference rejects actual publication",false,host.controller.prepared_content.ok)
		check("P3 invalid reference leaves no published ticket",-1,host.controller.providers.definitions.content_ticket())
		observations.invalid_reference = {"selection":stage,"reason":host.controller.prepared_content.get("reason",""),"issues":host.controller.prepared_content.get("issues",[])}
		return result()
	prepare_appearance()
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("P3 complete production publication",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.publication = {"reason":host.controller.prepared_content.get("reason",""),"issues":host.controller.prepared_content.get("issues",[])}; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	host.set_physics_process(false) # Fixed eligible ticks begin only in tick().
	observations.owner_checks = await before_encounter()
	if observations.owner_checks.has("failed"): return result()
	check("P3 normal title","main_menu",host.controller.route)
	if stage == "encounter-reader":
		host.set_physics_process(false)
		var read: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("p3-expected.json")))
		check("P3 separate writer expectation exists",true,read.ok)
		if not read.ok: return result()
		await load_slot(read.value.identity)
		check("P3 cold native ready",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.completion = core._receipts; return result()
		shell.pause(); shell.render()
		var restored := melee_snapshot()
		for owner in ["actor","world","movement","time","item","rules","npc"]:
			check("P3 cold retained "+owner,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(read.value.state[owner],restored[owner]))
		observations.restored = restored
		var opponent: String = read.value.opponent
		appearance_check(opponent,1.15)
		close_picker(); shell.render()
		var prior_serial: int = core.combat._serial
		key(KEY_SPACE,true); await tick(2); key(KEY_SPACE,false); await tick(26)
		check("P3 cold first stationary jump advances durable ID",true,shell.ground._jump_sequence > int(read.value.state.movement.payload.ground.jump_sequence))
		key(KEY_A,true); await tick(4); key(KEY_A,false); await tick(2)
		face_enemy(opponent)
		await punch()
		await tick(30)
		check("P3 cold autonomous cadence continues",true,core.combat._serial > prior_serial)
		check("P3 cold player attack IDs advance",true,core.player_combat._serial > int(read.value.state.rules.payload.owners.player.serial))
		check("P3 cold continuation remains usable",true,core.snapshot().ready and core.gates.simulation())
		check("P3 second boundary available",true,await settle_play_boundary())
		var second := await save_named("P3 continued encounter")
		check("P3 second living generation committed",true,not second.is_empty())
		var second_state := melee_snapshot()
		for ledger in ["attacks","targets","issued","costs","practice","wear","impulses"]:
			var unchanged := true
			for id in read.value.state.rules.payload.owners.physical[ledger]: unchanged = unchanged and preload("res://scripts/data/actor_input_formats.gd").equal_input(read.value.state.rules.payload.owners.physical[ledger][id],second_state.rules.payload.owners.physical[ledger].get(id))
			check("P3 prior physical receipts immutable: "+ledger,true,unchanged)
		var old_packet: Dictionary = core._calendar_current.duplicate(true)
		key(KEY_SPACE,true)
		await load_slot(second)
		check("P3 second native replacement ready",true,core.snapshot().ready)
		if core.snapshot().ready:
			shell.pause(); shell.render()
			var repeated := melee_snapshot()
			for owner in ["actor","world","movement","time","item","rules","npc"]: check("P3 repeated load retains "+owner,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(second_state[owner],repeated[owner]))
			check("P3 stale enemy interval rejects",false,core.combat.advance(old_packet).ok)
			close_picker(); await tick(2)
			check("P3 held jump remains quarantined",int(second_state.movement.payload.ground.jump_sequence),shell.ground._jump_sequence)
			key(KEY_SPACE,false); await tick(); key(KEY_SPACE,true); await tick(2); key(KEY_SPACE,false); await tick(26)
			check("P3 fresh jump after held release advances",true,shell.ground._jump_sequence > int(second_state.movement.payload.ground.jump_sequence))
		if DisplayServer.get_name() != "headless": await capture(host,"p3-cold-continued")
		shell.request_quit(); shell.render(); select_control("Discard and Quit")
		return result()
	var lease := [{}]
	var probe := func(_fact: Dictionary):
		var requester := {"role":"m2-authored-opponents","owner":"LOC","lifetime":"session","ready":true,"required":true,"provider":core.provider,"enemy_contexts":{"m2-opening":["m2-opening-sentinel"]}}
		check("P3 covered construction still has no gameplay",false,core.snapshot().ready or core.gates.simulation())
		check("P3 exact fresh grant retry accepted",true,core.initialize_enemy_entry(core.provider,core.ticket(),[requester],"player").ok)
		requester.enemy_contexts["m2-opening"] = ["absent-slot"]
		check("P3 changed fresh grant retry rejects",false,core.initialize_enemy_entry(core.provider,core.ticket(),[requester],"player").ok)
		lease[0] = core.enemy_random_source(core.enemies,core.snapshot().session)
	core.enemies.actor_available.connect(probe)
	select_control("Start M2 Encounter"); await wait_entry()
	core.enemies.actor_available.disconnect(probe)
	check("P3 covered entry ready",true,core.snapshot().ready)
	observations.entry = core.snapshot(); observations.message = shell.message; observations.timings = core.provider.timings
	if not core.snapshot().ready:
		observations.terminal = core._receipts; observations.npc = str(core.enemies._operations); return result()
	host.set_physics_process(false)
	check("P3 initialization RNG handle revoked after reveal",false,lease[0].get("source").bounded(1).ok if lease[0].get("ok",false) else true)
	lease.clear()
	var scope: String = core.snapshot().session
	check("P3 explicit capability","m2-melee-native-v1",core.world.projection(scope).state.scenario.capability)
	check("P3 one live opponent",1,core.enemies.sensory_roster(scope).size())
	check("P3 real physical settlement",true,core.physical.available() and core.combat.real_settlement() and core.player_combat.available())
	check("P3 actual perception/movement providers",true,core.sensing._provider != null and core.movement._provider != null)
	check("P3 actual art instantiated",1,shell.enemy_visuals.instances.size())
	check("P3 art available",true,shell.enemy_visuals.failures.is_empty())
	check("P3 actual empty possessions",0,core.items.counters().possessions)
	var opponent: String = core.enemies.sensory_roster(scope)[0]
	observations.initial_enemy = core.enemies.placement.projection(scope,opponent)
	shell.render()
	if DisplayServer.get_name() != "headless": await capture(host,"p3-initial-opponent")
	if await encounter_probe(opponent):
		shell.request_quit(); shell.render(); select_control("Discard and Quit")
		return result()
	for i in 100:
		await tick()
		if not core.snapshot().ready or not core.gates.simulation(): break
	check("P3 real sensing retains target","player",core.sensing.projection(scope,opponent).get("target"))
	check("P3 real NPC MOVE sequence advances",true,core.enemies.placement._bodies.get(opponent,{}).get("sequence",0) > 0)
	check("P3 real attack history populated",true,not core.combat._outcomes.is_empty())
	check("P3 no owner recovery fault",true,core.gates.simulation())
	observations.message = shell.message; observations.enemy = core.enemies.placement.projection(scope,opponent)
	observations.sensing_tracks = core.sensing._tracks.size(); observations.attack_count = core.combat._outcomes.size()
	observations.movement = str(core.movement._result)
	if stage == "encounter-deaths":
		face_enemy(opponent); key(KEY_X,true); await tick(); key(KEY_X,false); await tick(12)
		for attempt in 100:
			if core.enemies._defeated.has(opponent) or core.snapshot().status == "dead" or not core.gates.simulation(): break
			face_enemy(opponent); key(KEY_W,true); await tick(2); key(KEY_W,false); await tick()
			await punch(true)
		check("P3 real combat defeats opponent",true,core.enemies._defeated.has(opponent))
		if not core.enemies._defeated.has(opponent): observations.death_failure = {"state":core.snapshot(),"message":shell.message}; return result()
		await frames(3)
		var death: Dictionary = core.enemies._defeated[opponent].duplicate(true)
		check("P3 actual corpse acknowledgement ready",true,core.corpses.projection(scope,opponent).get("ready",false))
		check("P3 defeated body stops blocking",0,core.enemies.placement._bodies[opponent].node.collision_layer)
		check("P3 defeated actor leaves live sensing",0,core.enemies.sensory_roster(scope).size())
		var serial: int = core.combat._serial
		await tick(80)
		check("P3 defeated enemy cannot start another attack",serial,core.combat._serial)
		check("P3 death association remains once only",death,core.enemies._defeated[opponent])
		if DisplayServer.get_name() != "headless": await capture(host,"p3-settled-opponent-death")
		shell.pause(); shell.render(); await save_named("P3 death-boundary unavailable",false)
		check("P3 death save limitation explicit",true,not terminals.is_empty() and str(terminals[-1].get("reason","")).contains("opponent defeat"))
		observations.death_save = {"result":terminals[-1] if not terminals.is_empty() else {},"message":shell.message,"corpse":core.corpses.projection(scope,opponent)}
		close_picker(); await return_title()
		select_control("Start M2 Encounter"); await wait_entry()
		check("P3 fresh encounter after defeat ready",true,core.snapshot().ready)
		for i in 6000:
			if core.snapshot().status == "dead" or not core.gates.simulation(): break
			await tick()
		check("P3 real enemy attacks settle player death","dead",core.snapshot().status)
		observations.player_death = {"state":core.snapshot(),"message":shell.message,"health":core.actors.vital_projection(core.snapshot().session,"player")}
		check("P3 player death retains actual zero health",true,core.actors.vital_projection(core.snapshot().session,"player").get("zero_health",false))
		shell.render()
		check("P3 death has visible exit/recovery",true,host.panel.is_visible_in_tree() or shell.death_view.is_visible_in_tree())
		check("P3 death exposes stock title return",true,is_instance_valid(button("Return to Title")))
		if DisplayServer.get_name() != "headless": await capture(host,"p3-player-death")
		await return_title()
		check("P3 actual dead session retires to title",true,core.snapshot().session.is_empty() and not core.busy())
		shell.request_quit(); shell.render()
		if is_instance_valid(button("Discard and Quit")): select_control("Discard and Quit")
		return result()
	if stage == "encounter-writer":
		appearance_check(opponent,1.05)
		check("P3 enemy causes real health loss",true,core.actors.vital_projection(scope,"player").current.health < core.actors.vital_projection(scope,"player").maximum.health)
		var unfinished := false
		for i in 100:
			var attack: Dictionary = core.combat.projection(scope,opponent).get("state",{}).get("attack",{})
			if not attack.is_empty() and attack.phase == "windup": unfinished = true; break
			await tick()
		check("P3 ordinary play reaches an unfinished attack",true,unfinished)
		if unfinished:
			if DisplayServer.get_name() != "headless": await capture(host,"p3-live-windup")
			shell.pause(); shell.render()
			var retained_revision: int = core.combat.native_revision()
			await save_named("P3 unsupported windup",false)
			check("P3 rejected capture retains exact attack history",retained_revision,core.combat.native_revision())
			check("P3 rejection identifies owner phase",true,str(terminals[-1].get("reason","")).contains("unfinished_native_enemy_attack"))
			close_picker()
		face_enemy(opponent)
		key(KEY_X,true); await tick(); key(KEY_X,false); await tick(12)
		check("P3 stock ready selects actual natural source",true,core.player_combat._drawn)
		check("P3 ordinary fist art realized",true,shell.first_person_visuals._texture != null)
		var before: Vector3 = shell.placement.snapshot().position
		key(KEY_A,true); await tick(3); key(KEY_A,false); await tick()
		key(KEY_D,true); await tick(3); key(KEY_D,false); await tick()
		check("P3 player moves during live encounter",true,shell.placement.snapshot().position != before or shell.ground.last.get("surface_distance",0) > 0)
		var initial: int = core.actors.vital_projection(scope,opponent).current.health
		for i in 24:
			face_enemy(opponent)
			key(KEY_W,true); await tick(2); key(KEY_W,false); await tick()
			await punch()
			if core.actors.vital_projection(scope,opponent).current.health < initial or not core.gates.simulation(): break
		check("P3 moving player's real damage reaches enemy",true,core.actors.vital_projection(scope,opponent).current.health < initial)
		check("P3 save target stays alive",true,core.actors.vital_projection(scope,opponent).current.health > 0)
		if DisplayServer.get_name() != "headless": await capture(host,"p3-live-combat")
		observations.combat_state = {"core":core.snapshot(),"message":shell.message,"input":shell.player_combat_input.last_result,"player":core.player_combat.projection(),"enemy_health":core.actors.vital_projection(scope,opponent),"player_health":core.actors.vital_projection(scope,"player")}
		observations.physical_states = []
		for s: Dictionary in core.physical._targets.values(): observations.physical_states.append({"id":s.id,"complete":s.complete,"termination":s.termination,"phase":s.component.get("phase"),"origin":s.request.origin,"components":s.components.size()})
		check("P3 settled play boundary available",true,await settle_play_boundary())
		var identity := await save_named("P3 living encounter")
		if identity.is_empty():
			observations.rules_capture = core.physical.persistence.capture_records(core.provider,scope)
			return result()
		var state := melee_snapshot()
		for owner in ["actor","world","movement","time","item","rules","npc"]: check("P3 writer settled "+owner,true,state[owner].get("ok",false))
		var populated: bool = state.rules.payload.owners.enemy.states.has(opponent) and state.rules.payload.owners.sensing.tracks.get(opponent,{}).has("player") and state.rules.payload.owners.motion.states.has(opponent)
		check("P3 captured living AI histories remain populated",true,populated)
		if not populated: observations.capture_state = state; return result()
		var bad: Dictionary = state.rules.payload.duplicate(true)
		bad.owners.enemy.states[opponent].phase_ns = 1000000000000
		check("P3 malformed opportunity phase rejects",false,core.physical.persistence.save_validate(bad).ok)
		bad = state.rules.payload.duplicate(true)
		bad.owners.sensing.tracks[opponent]["player"].remaining = 0
		check("P3 inconsistent pursuit memory rejects",false,core.physical.persistence.save_validate(bad).ok)
		bad = state.rules.payload.duplicate(true)
		bad.owners.motion.states[opponent].sequence += 1
		var payloads := {"base/rules":bad,"base/character":state.actor.payload,"base/npc":state.npc.payload,"base/world":state.world.payload,"base/movement":state.movement.payload}
		check("P3 AI and physical serial disagreement rejects",false,core.physical.persistence.save_validate_links(payloads).ok)
		bad = state.rules.payload.duplicate(true); bad.owners.physical.configuration.origin.identity.record = "unrelated-policy"
		check("P3 original physical policy origin guard remains",false,core.physical.persistence.save_validate(bad).ok)
		bad = state.rules.payload.duplicate(true); bad.owners.enemy.serial = 100000
		check("P3 sparse serial high-water remains portable",true,core.physical.persistence.save_validate(bad).ok)
		var query_draws: Dictionary = core.randomness.snapshot().sources.duplicate(true)
		var query_started := Time.get_ticks_usec()
		for i in 32:
			core.sensing.projection(scope,opponent); core.combat.presentation(scope,opponent); core.player_combat.presentation(); shell.enemy_visuals.render()
		observations.query_observation = {"iterations":32,"usec":Time.get_ticks_usec()-query_started,"classic_preparations":host.controller.providers.classic_preparations,"source_models":102,"source_room_texture_archives":30,"additional_encounter_archives":[255,401],"roster":core.enemies.sensory_roster(scope).size()}
		check("P3 point observations consume no RNG",query_draws,core.randomness.snapshot().sources)
		check("P3 point observations preserve native owners",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(state,melee_snapshot()))
		write(sandbox.path_join("p3-expected.json"),Bundle.json_bytes({"identity":identity,"state":state,"opponent":opponent}).get_string_from_utf8())
		var catalog: RefCounted = core.saves.publication_catalog()
		var committed: Dictionary = catalog.catalog.duplicate(true)
		host.controller.storage.adapter.faults["catalog_stage"] = true
		shell.save_picker.begin("overwrite"); shell.render(); select_control("Confirm")
		for i in 18000:
			await host.get_tree().process_frame
			if not shell.save_picker.pending: break
		host.controller.storage.adapter.faults.clear()
		check("P3 failed overwrite preserves prior generation",committed,catalog.catalog)
		check("P3 failed overwrite reports failure",false,terminals[-1].get("committed",false))
		check("P3 failed overwrite preserves all live owners",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(state,melee_snapshot()))
		close_picker(); shell.pause(); shell.render()
		var held_state := melee_snapshot()
		select_control("Settings"); shell.render(); await tick(3)
		check("P3 stock settings freeze eligible owners",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(held_state,melee_snapshot()))
		select_control("Cancel / Back"); shell.render(); select_control("Resume")
		check("P3 actual stock inventory opens",true,shell.open_inventory().ok)
		await tick(3)
		check("P3 inventory preserves paused owner state",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(held_state,melee_snapshot()))
		shell.inventory_view.close(); shell.pause(); shell.render()
		await additional_checks(identity,state)
	if DisplayServer.get_name() != "headless": await capture(host,"p3-encounter")
	shell.request_quit(); shell.render(); select_control("Discard and Quit")
	return result()

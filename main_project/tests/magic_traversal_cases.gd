extends "res://tests/magic_timed_cases.gd"
## Focused production casts and single-authority physical movement. Input is
## simulated through the stock action boundary; real devices are not qualified.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-traversal-v1"; return r
func install_timed() -> void:
	super.install_timed()
	var root: String = host.controller.mods.root.path_join("Mods/Traversal")
	var package := manifest("traversal.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["scenario.json","spells.json","models.json","costs.json"]
	package.capabilities = ["data.m2-scenario-v1","data.magic-definitions-v1","data.magic-timed-v1","data.magic-casting-v1"]
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for id: String in ["starter-slow-fall","starter-levitation","starter-water-walking","starter-water-breathing","starter-recall"]:
		if not grants.any(func(r: Dictionary): return r.spell == id): grants.append({"spell":id,"source":"traversal-fixture","protected":false})
	var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_models.json")).entries[1].value
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_spells.json")).entries.filter(func(r: Dictionary): return r.id == "levitation")[0].value
	template.value.stacking = "independent"; template.value.traversal.speed = 2.0; definition.classic = []
	definition.variants = ["review-flight.default"]; definition.label = "Custom Flight"
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":[{"id":"review-flight","value":template}]}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":"magic.definitions","path":"catalog","operation":"add","entries":[{"id":"review-flight","value":definition},authored("review-flight-spell","self","magic",[{"effect":"review-flight","variant":"review-flight.default","settings":{"duration":{"base":3,"plus":0,"per_level":1}}}])]}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":[{"id":"review-flight","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"thaumaturgy","components":{"duration":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Custom affordable flight"}}}]}))
	grants.append({"spell":"review-flight-spell","source":"traversal-fixture","protected":false})
	package.content.append("recall.json"); package.capabilities.append("data.magic-counter-v1")
	var return_model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/recall_models.json")).entries[0].value
	return_model.value.recall.consume = false
	write(root.path_join("recall.json"),JSON.stringify({"domain":"magic.counter","path":"profiles","operation":"add","entries":[{"id":"review-return","value":return_model}]}))
	var return_def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/movement_spells.json")).entries.filter(func(r: Dictionary): return r.id == "recall")[0].value
	return_def.classic = []
	return_def.variants = ["review-return.default"]
	var spell_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("spells.json")))
	spell_data.entries.append({"id":"review-return","value":return_def})
	spell_data.entries.append(authored("review-return-spell","self","magic",[{"effect":"review-return","variant":"review-return.default","settings":{}}]))
	write(root.path_join("spells.json"),JSON.stringify(spell_data))
	var cost_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("costs.json")))
	cost_data.entries.append({"id":"review-return","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"mysticism","components":{},"fixed":5},"provenance":{"fixture":"Custom reusable Recall policy"}}})
	write(root.path_join("costs.json"),JSON.stringify(cost_data))
	grants.append({"spell":"review-return-spell","source":"traversal-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	# Real loose precedence changes custom speed; unsupported values are rejected
	# by the same candidate publication, before the owner consumes any profile.
	template.value.traversal.speed = -1.0 if stage == "invalid" else 3.0
	write(host.controller.mods.root.path_join("Overrides/traversal-speed.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"review-flight","value":{"value":template.value}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(r: Dictionary): return r.id == "traversal.fixture" and r.enabled): host.controller.mods.edit("traversal.fixture","toggle")
func step_motion(count := 1) -> Dictionary:
	var last_step := {}
	core.gates.release(hold,"casting-test"); hold = 0
	shell.deliver_input()
	for i in count:
		if not shell.advance_calendar(1.0/60.0): last_step = {"ok":false,"reason":"Calendar failed"}; break
		last_step = shell.ground.physics_step(1.0/60.0)
		if not last_step.ok: break
	var settled: Dictionary = shell.ground.retry_activity()
	if not settled.ok: last_step = settled
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if not last_step.get("ok",false): observations.motion_failure = last_step
	return last_step
func clear_traversal(action := "") -> void:
	var rows: Dictionary = core.timed_effects._states.get(core.player_actor,{})
	var ids: Array = rows.keys().filter(func(id: String): return action.is_empty() or rows[id].model.action == action)
	if not ids.is_empty(): selected_remove(ids,"traversal-remove-"+str(core.timed_effects._revision))
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("whole traversal candidate validation",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid" or not host.controller.prepared_content.ok:
		observations.publication = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage == "native" else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(started); core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage=="phase-reader":
		await call("water_reader")
		if hold: core.gates.release(hold,"casting-test"); hold = 0
		if core.snapshot().ready: await return_title()
		return result()
	start_scenario(); await wait_entry(); await frames(3)
	check("ordinary production PH enters",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry = {"state":core.snapshot(),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	observations.start_pose = shell.placement.snapshot()
	await movement_checks()
	core.gates.release(hold,"casting-test"); hold = 0
	await return_title()
	return result()
func movement_checks() -> void:
	var actor: String = core.player_actor
	check("dry actual breathing projection",false,core.placement.traversal_water_context().submerged)
	await cast_checked("starter-levitation")
	var caps := preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor)
	check("actual cast authorizes flight",true,caps.levitation)
	check("baseline flight speed is explicit",4.0,caps.levitation_speed)
	var before: Vector3 = core.placement._actor.position
	check("actual hover step succeeds",true,step_motion().ok)
	check("real MOVE mode is levitation","levitation",core.placement.snapshot().physical.mode)
	check("neutral hover cancels prior fall momentum",Vector3.ZERO,core.placement.air.velocity)
	check("hover does not drift",true,before.distance_to(core.placement._actor.position) < 0.0001)
	key(KEY_SPACE,true)
	check("fresh contextual ascent",true,step_motion(12).ok)
	key(KEY_SPACE,false)
	check("ascent moves the actual capsule",true,core.placement._actor.position.y > before.y+0.5)
	check("contextual ascent has no ordinary jump",0,shell.ground._jump_sequence)
	check("released ascent stops immediately",true,step_motion().ok and core.placement.air.velocity.length() < 0.0001)
	if DisplayServer.get_name() != "headless": await frames(2); await shot("traversal-hover")
	if stage == "native":
		await traversal_native_checks()
		return # Native restore correctly replaces the controlled test-vital provider.
	await cast_checked("review-flight-spell")
	check("loose custom speed reaches actual sources",3.0,core.timed_effects.model("review-flight").value.traversal.speed)
	check("multiple sources choose maximum",4.0,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor).levitation_speed)
	var baseline_ids: Array = core.timed_effects._states[actor].keys().filter(func(id: String): return core.timed_effects._states[actor][id].effect == "levitation")
	selected_remove(baseline_ids,"traversal-drop-fast-source")
	check("surviving custom source remains active",3.0,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,actor).levitation_speed)
	check("removing one flight source retains real hover",true,step_motion().ok and core.placement.snapshot().physical.mode == "levitation")
	clear_traversal("levitation")
	check("last source ends actual hover",true,step_motion().ok)
	check("last source selects unsupported falling","airborne",core.placement.snapshot().physical.mode)
	check("new fall has no old damaging distance",true,core.placement.air.peak-(core.placement._actor.position.y-core.placement._shape.shape.height*0.5) < 0.01)
	await cast_checked("starter-slow-fall")
	check("Slow Fall enters real air traits",true,shell.ground.traits_owner.air_traits({"session":core.snapshot().session,"actor":actor}).slow_fall)
	check("protected fall advances",true,step_motion(20).ok)
	check("real descent is capped",true,core.placement.air.velocity.y >= -1.00001)
	check("protected descent erases damaging segment",true,core.placement.air.protections.has("@effect/slow-fall") or not core.placement.air.airborne)
	check("MAGIC current sources validate natively",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)
	clear_traversal()
	check("source removals leave no processing record",true,core.timed_effects.capture_ready())
	if stage == "recall": await recall_checks()
func traversal_native_checks() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var before_effects: Dictionary = core.timed_effects.persistence.capture_state()
	var before_air: Dictionary = core.placement.air.snapshot()
	var before_position: Vector3 = core.placement._actor.position
	var before_pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current
	var slot := await save_named("Current levitation")
	check("real hovering native snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"state":core.snapshot(),"message":shell.message}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("real hovering native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("restore retains exact active flight sources",before_effects,core.timed_effects.persistence.capture_state())
	check("restore retains actual airborne history",before_air,core.placement.air.snapshot())
	check("restore retains physical hovering position",true,before_position.distance_to(core.placement._actor.position) < 0.00001)
	check("restore does not recharge character pools",before_pools,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
	check("restored mode is real levitation","levitation",core.placement.snapshot().physical.mode)
	check("restored hover advances without new entry",true,step_motion().ok)
func recall_cast(spell := "starter-recall") -> bool:
	refill()
	var paid := begin_spell(spell)
	check("Recall starts through normal casting",true,paid.ok)
	if not paid.ok: observations.recall_cast_failure = paid; return false
	check("Recall release uses actual casting",true,tick(200).ok)
	shell.sync_magic_choices(); shell.render(); await frames(2)
	check("paid Recall opens stock picker","magic-choice",shell.windows.top().get("window"))
	check("Recall unresolved choice blocks SAVE",true,core.gates.blocked("save"))
	return core.recall.choice_projection().active
func recall_checks() -> void:
	# Finish actual descent before a location choice; recalled displacement never
	# creates a landing impact or replays resources from the original anchor.
	for i in 120:
		if not core.placement.air.airborne: break
		if not step_motion().ok: return
	if not await recall_cast(): return
	var hud: Control = shell.gameplay_hud
	var missing_cost := mana()
	check("no anchor refuses",false,shell.respond_magic_choice(shell.windows.top(),"teleport").ok)
	for frame in 5: await host.get_tree().process_frame
	check("visible no-anchor feedback","No Recall anchor has been set.",hud.canvas._announcement.text)
	check("no-anchor attempt remains paid",missing_cost,mana())
	if DisplayServer.get_name() != "headless": await shot("recall-no-anchor")
	if not tick(100).ok or not await recall_cast(): return
	var submitted: int = hud.submitted
	var paid_mana := mana()
	var token: Dictionary = core.recall.choice_projection().token
	var time_before: int = core.calendar.query().timestamp
	check("choice wall delay does not simulate",true,shell.advance_calendar(0.5))
	check("choice retains exact calendar time",time_before,core.calendar.query().timestamp)
	if DisplayServer.get_name() != "headless": await shot("recall-paid-choice")
	check("cancel stock Recall picker",true,shell.respond_magic_choice(shell.windows.top(),"").ok)
	check("cancel stays quiet",submitted,hud.submitted)
	check("canceled Recall retains committed cost",paid_mana,mana())
	check("canceled Recall creates no anchor",{},core.recall.current_anchor())
	check("stale Recall callback rejects",false,core.recall.choose(token,"anchor").ok)
	check("canceled Recall recovery resumes",true,tick(100).ok)
	if not await recall_cast(): return
	check("actual anchor choice succeeds",true,shell.respond_magic_choice(shell.windows.top(),"anchor").ok)
	var anchor: Dictionary = core.recall.current_anchor()
	for frame in 5: await host.get_tree().process_frame
	check("visible capture","Anchor set.",hud.canvas._announcement.text)
	check("current anchor is retained",true,not anchor.is_empty())
	check("MOVE rejects arrival outside the owner's paid arrival phase",false,core.placement.recall_arrival(core.recall,anchor).ok)
	check("anchor choice has no old character snapshot",false,anchor.has("vitals") or anchor.has("effects"))
	check("anchor Recall recovery resumes",true,tick(100).ok)
	await cast_checked("starter-levitation")
	check("flight before local Recall advances",true,step_motion().ok)
	key(KEY_SPACE,true); check("actual departure ascent",true,step_motion(6).ok); key(KEY_SPACE,false); step_motion()
	check("departure really differs from anchor",true,core.placement._actor.position.distance_to(preload("res://scripts/save/native_context.gd").unpack(anchor.position)) > 0.2)
	if not await recall_cast(): return
	var obstruction := StaticBody3D.new()
	var solid := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(2,4,2); solid.shape = box; obstruction.add_child(solid)
	core.placement.add_child(obstruction); obstruction.position = preload("res://scripts/save/native_context.gd").unpack(anchor.position)
	await frames(2)
	paid_mana = mana()
	var rejected: Dictionary = shell.respond_magic_choice(shell.windows.top(),"teleport")
	check("current full capsule obstruction rejects arrival",false,rejected.ok)
	check("obstruction reached rather than a pending provider",true,rejected.get("reason","").contains("obstructed"))
	for frame in 5: await host.get_tree().process_frame
	check("visible blocked destination","Recall blocked. Your anchor remains set.",hud.canvas._announcement.text)
	check("failed arrival preserves selected anchor",anchor,core.recall.current_anchor())
	check("failed arrival retains committed payment",paid_mana,mana())
	obstruction.free(); await frames(2)
	check("failed arrival recovery resumes",true,tick(100).ok)
	if not await recall_cast(): return
	paid_mana = mana()
	var arrived: Dictionary = shell.respond_magic_choice(shell.windows.top(),"teleport")
	check("current-location Recall commits validated placement",true,arrived.ok)
	if not arrived.ok: observations.recall_arrival = arrived; return
	for frame in 5: await host.get_tree().process_frame
	check("visible successful arrival","You return to your anchor.",hud.canvas._announcement.text)
	check("successful default Recall consumes its anchor",{},core.recall.current_anchor())
	check("actual placement reaches intended anchor",true,core.placement._actor.position.distance_to(preload("res://scripts/save/native_context.gd").unpack(anchor.position)) < 0.00001)
	check("arrival retains current paid magicka",paid_mana,mana())
	check("arrival retains current flight sources",true,preload("res://scripts/magic/traversal.gd").capabilities(core.timed_effects,core.player_actor).levitation)
	check("Recall restarts no old momentum",Vector3.ZERO,core.placement.air.velocity)
	check("arrival recovery resumes",true,tick(100).ok)
	if not await recall_cast("review-return-spell"): return
	check("custom reusable anchor sets through real picker",true,shell.respond_magic_choice(shell.windows.top(),"anchor").ok)
	anchor = core.recall.current_anchor()
	check("custom Recall source identity persists","review-return",anchor.effect)
	check("custom anchor recovery resumes",true,tick(100).ok)
	if not await recall_cast("review-return-spell"): return
	check("custom reusable arrival succeeds",true,shell.respond_magic_choice(shell.windows.top(),"teleport").ok)
	check("nondefault consumption policy reaches real owner",anchor,core.recall.current_anchor())
	check("custom arrival recovery resumes",true,tick(100).ok)
	var saved := {"schema":core.recall.VERSION,"serial":core.recall._serial,"anchor":anchor}
	check("committed custom anchor validates natively",true,core.recall.save_validate(saved).ok)
	var incompatible: Dictionary = saved.duplicate(true); incompatible.anchor.signature = "0".repeat(64)
	check("changed required anchor definition rejects without mutation",false,core.recall.save_validate(incompatible).ok)
	check("rejected compatibility preserves current anchor",anchor,core.recall.current_anchor())
	clear_traversal()
	check("Recall native fixture resolves actual support",true,step_motion().ok)
	await recall_native_checks()
func recall_native_checks() -> void:
	# Host physics is suspended by this controlled clock.
	var map_ready: Dictionary = core.automap.ensure()
	check("current automap visit prepared for native capture",true,map_ready.ok)
	if not map_ready.ok: return
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var motion: Dictionary = core.movement.native_capture()
	check("real post-choice NPC preparation captures against sensing clock",true,motion.ok)
	if motion.ok:
		var corrupted: Dictionary = motion.payload.duplicate(true)
		var rows: Array = corrupted.states.values().filter(func(r: Dictionary): return not r.get("preparation",{}).get("observed",{}).is_empty())
		check("real choice course retains an observed NPC preparation",true,not rows.is_empty())
		if not rows.is_empty():
			rows[0].preparation.observed.sample_ns = int(core.sensing._elapsed)+1
			check("future observation beyond sensing clock rejects",false,preload("res://scripts/npc/movement.gd").native_observation_clock(corrupted,int(core.sensing._elapsed)).ok)
			check("rejected NPC observation leaves live preparation unchanged",motion,core.movement.native_capture())
	var anchor: Dictionary = core.recall.current_anchor()
	var pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current
	var slot := await save_named("Current Recall anchor")
	check("current committed anchor snapshot saves",true,not slot.is_empty())
	if slot.is_empty(): observations.anchor_save_failure = {"state":core.snapshot(),"message":shell.message}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("committed anchor native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.anchor_restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("native restore preserves exact committed anchor",anchor,core.recall.current_anchor())
	check("native restore reopens no Recall picker",false,core.recall.choice_projection().active)
	check("native restore repeats no Recall charge",pools,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)

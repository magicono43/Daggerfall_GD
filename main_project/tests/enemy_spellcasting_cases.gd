extends "res://tests/spell_presentation_cases.gd"
## Actual source population, AI opportunities, common MAGIC/CHAR/AV owners.
const Tactics = preload("res://scripts/data/npc_spellcasting.gd")
var starts := [] # Verification observations only.
class AllyObservation extends "res://scripts/npc/sensing.gd":
	var visible := true
	func spell_observation(_scope: String, _actor: String, _target: String) -> Dictionary: return {"ok":true,"eligible":true,"velocity":Vector3.ZERO}
	func visible_ally(_scope: String, _actor: String, other: String) -> Dictionary: return {"ok":true,"ally":other == "controlled-ally","visible":visible and other == "controlled-ally"}
func cast_started(event: Dictionary) -> void:
	var observed := event.duplicate(true)
	observed.spell = core.casting._casts.get(event.actor,{}).get("selection",{}).get("spell","")
	if stage == "basic": observed.offset_ns = core.casting._admission_offsets[event.cast].offset_ns
	starts.append(observed)
func pre_entry_cases() -> bool: return true
func result() -> Dictionary:
	var r := super.result(); r.fixture = "enemy-spellcasting-v1"; r.stage = stage; return r
func configure(h: Control) -> void:
	host = h; shell = h.session_shell; core = shell.core; sandbox = h.fixture.sandbox; stage = h.fixture.stage
func tick(ms: int) -> Dictionary:
	if DisplayServer.get_name() != "headless": shell.focus_changed(true) # Explicit review focus; other requester holds stay authoritative.
	core.gates.release(hold,"casting-test"); hold = 0
	var settled: Dictionary = shell.ground.retry_activity()
	var ok: bool = shell.advance_calendar(float(ms)/1000.0) if settled.ok else false
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return {"ok":ok,"message":shell.message,"ai":core.enemy_spells.last_result.duplicate(true)}
func show_frames(count := 3) -> void:
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	await super.show_frames(count)
func install_durable_target(root: String) -> void:
	var source: String = host.fixture.classic_source.path_join("CLASS16.CFG")
	var career: Dictionary = preload("res://scripts/data/actor_input_formats.gd").decode("career-cfg-v1",FileAccess.get_file_as_bytes(source),source).records.career
	career.erase("kind"); career.hit_points_per_level = 500
	write(root.path_join("career.json"),JSON.stringify({"domain":"actor.inputs","path":"catalog","operation":"patch","entries":[{"id":"class-16","value":{"data":career}}]}))

func install_casters() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/EnemySpells")
	var package := manifest("enemy.spells.fixture")
	if stage == "population":
		package.content = ["population.json"]; package.capabilities = ["data.npc-archetypes-v1"]
		write(root.path_join("mod.json"),JSON.stringify(package))
		write(root.path_join("population.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"ground-melee-baseline","value":{"candidates":[{"archetype":"dungeon-imp","weight":1},{"archetype":"dungeon-orc-shaman","weight":1}]}}]}))
		host.controller.mods.rescan()
		if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "enemy.spells.fixture" and e.enabled): host.controller.mods.edit("enemy.spells.fixture","toggle")
		return
	package.content = ["slot.json","scenario.json","layout.json"]; package.capabilities = ["data.npc-archetypes-v1","data.m2-scenario-v1","data.layout-inputs-v1"]
	write(root.path_join("mod.json"),JSON.stringify(package))
	var slot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/m2_encounter.json")).entries[0].value
	var archetype := "dungeon-imp" if stage == "library-imp" else "dungeon-orc-shaman"
	slot.layout = "packs/ph#privateers-hold"; slot.archetypes = [archetype]
	write(root.path_join("slot.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":[{"id":"enemy-spells-review","value":slot}]}))
	var requirements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.requirements
	requirements.erase("population"); requirements.opponents = [{"slot":"enemy-spells-review","archetype":archetype}]
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"requirements":requirements}}]}))
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	layout.erase("population") # One authored fixture actor, not an uninitialized population visit.
	write(root.path_join("layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout}}]}))
	if stage.begins_with("library"):
		# Hold autonomous choices for controlled requests through real MAGIC.
		package.content.append_array(["policy.json","career.json"])
		package.capabilities.append_array(["data."+Tactics.VERSION,"data.actor-inputs-v1"])
		write(root.path_join("policy.json"),JSON.stringify({"domain":Tactics.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":{"order":["bow"]}}]}))
		install_durable_target(root)
		write(root.path_join("mod.json"),JSON.stringify(package))
	elif stage == "basic":
		# Former Shock Touch course. Stock libraries have a separate fixture.
		package.content.append_array(["actor.json","uniform.json"])
		package.capabilities.append("data."+Tactics.VERSION)
		write(root.path_join("uniform.json"),JSON.stringify({"domain":Tactics.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":{"selection":{"mode":"uniform"}}}]}))
		# Preserve the original 4 m/s approach, unarmed kit and complete
		# selection pool for the exact melee-to-spell offset assertions.
		var book := preload("res://tests/ph_shaman_mod.gd").control_book()
		write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":book,"movement":"stock","loadout":"dungeon-rat-loadout"}}]}))
		write(root.path_join("mod.json"),JSON.stringify(package))
	else:
		var tactics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
		# Keep the shared physical bow route required by shipped Archer/Thief
		# definitions. This controlled Shaman has no bow, so self still wins here.
		tactics.order = ["self","bow","ranged","close","melee"]; tactics.ranged.minimum = 0
		for category in ["ranged","close","self"]: tactics[category].odds = {"numerator":1,"denominator":1}
		package.content.append("tactics.json"); package.capabilities.append("data."+Tactics.VERSION)
		write(root.path_join("tactics.json"),JSON.stringify({"domain":Tactics.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":tactics}]}))
		var melee: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
		melee.reach = 0.01
		if stage == "retry":
			# Fixed mod interval expires before the next post-recovery
			# opportunity. All faults must therefore exercise self admission.
			melee.interval_min = 300; melee.interval_max = 300
			melee.level_factor = 0; melee.interval_divisor = 1000
		package.content.append_array(["melee.json","actor.json"]); package.capabilities.append("data.enemy-attacks-v1")
		write(root.path_join("melee.json"),JSON.stringify({"domain":"combat.enemy-attacks","path":"profiles","operation":"add","entries":[{"id":"enemy-spells-review","value":melee}]}))
		var caster := {"attack":"enemy-spells-review"}
		if stage in ["boundaries","retry","native","native-reader","mod","invalid"]:
			# These courses assert an actual heal followed by a projectile.
			# Other self buffs are valid choices in the stock room, even at 1 HP.
			var projectile := "enemy-fire-dart"
			if stage in ["native","native-reader"]:
				# Exercise the stock projectile's locked classic source and
				# cost through unpaid cancellation and paid cold continuation.
				projectile = "classic-spell-006"
				package.content.append("career.json")
				package.capabilities.append("data.actor-inputs-v1")
				install_durable_target(root)
			caster.spells = {"mode":"explicit","entries":["enemy-lesser-heal",projectile],"tiers":[]}
		write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":caster}]}))
		write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "enemy.spells.fixture" and e.enabled): host.controller.mods.edit("enemy.spells.fixture","toggle")
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false)
	install_casters()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(input.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("complete normal composition validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.issues = host.controller.prepared_content.get("issues",[]).slice(0,8); return result()
	if not pre_entry_cases(): return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe)
	core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(cast_started)
	core.casting.presentation_cue.connect(cue_observed)
	core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await read_enemy_native(); core.gates.release(hold,"casting-test"); await return_title(); return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(3)
	check("ordinary source population enters",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.entry = {"state":core.snapshot(),"message":shell.message,"timings":core.provider.timings,"receipt":core._receipts.get(core.last_intent.get("id",""),{})}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("actual AI is bound",true,core.enemy_spells.available())
	var casters := []
	for actor: String in core.enemies.sensory_roster(core.snapshot().session):
		var assignment: Dictionary = core.enemies.spell_assignment(core.snapshot().session,actor)
		if assignment.policy != "none": casters.append({"actor":actor,"assignment":assignment,"pose":str(core.enemies.placement.projection(core.snapshot().session,actor))})
	observations.casters = casters
	check("controlled population selects suitable actual casters",true,not casters.is_empty())
	if stage == "population":
		check("all guarded source declarations remain present",42,core.world.population.state.sources.size())
		check("qualified physical Archer joins the full source population",42,core.enemies.sensory_roster(core.snapshot().session).size())
		check("random mixture and all three original fixed Imps are actual casters",20,casters.filter(func(c): return not c.assignment.spells.is_empty()).size())
		check("physical Archer uses the same tactical owner",1,casters.filter(func(c): return c.assignment.get("archery","none") != "none").size())
		var samples := []; var builds: int = host.controller.providers.magic_data.builds
		for i in 24:
			var r := tick(50)
			check("ordinary current population tick settles "+str(i),true,r.ok)
			samples.append(shell.update_costs.get("enemy_spells_usec",-1))
		check("tactical point queries do not rebuild MAGIC",builds,host.controller.providers.magic_data.builds)
		observations.population = {"sources":core.world.population.state.sources.size(),"actors":core.enemies.sensory_roster(core.snapshot().session).size(),"caster_count":casters.size(),"sample_usec":samples,"assignments":core.world.population.state.sources.values().map(func(s: Dictionary): return {"archetype":s.archetype,"status":s.status,"reason":s.reason})}
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	if stage.begins_with("library"):
		if casters.size() == 1: await preload("res://tests/enemy_library.gd").exercise(self,casters[0])
		else: check("single laboratory caster",1,casters.size())
		core.gates.release(hold,"casting-test"); hold = 0; await return_title()
		check("no resident assignments after retirement",0,core.enemy_spells._bindings.size())
		return result()
	if stage != "basic":
		for caster: Dictionary in casters: check("controlled wound uses CHAR "+caster.actor,true,set_pool(caster.actor,"health",1).ok)
	if stage == "retry" and not casters.is_empty():
		await retry_checks(casters[0].actor)
		if core.enemy_spells._hold != 0 or starts.is_empty(): return result()
	for i in 120:
		var r := tick(50)
		if not r.ok: observations.tick_failure = r; break
		if not starts.is_empty(): break
	check("normal AI ticks settle",true,not observations.has("tick_failure"))
	check("actual AI chooses and starts a cast",true,not starts.is_empty())
	if not starts.is_empty():
		if stage == "boundaries":
			check("boundary fixture starts its actual obsolete-heal candidate","enemy-lesser-heal",starts[0].spell)
			if starts[0].spell == "enemy-lesser-heal": await spell_boundary_checks(starts[0].actor)
		else: await exercise_cast(starts[0].actor)
		if stage == "basic": await empty_resource_fallback(starts[0].actor)
		if stage == "native": await enemy_native(starts[0].actor)
	observations.starts = starts.duplicate(true)
	observations.player = str(shell.placement.sensory_pose(core.snapshot().session,core.world._ticket))
	observations.tracks = str(core.sensing._tracks)
	observations.ai = str(core.enemy_spells._states)
	core.gates.release(hold,"casting-test"); hold = 0
	await return_title()
	return result()
func exercise_cast(actor: String) -> void:
	var scope: String = core.snapshot().session
	var cast: Dictionary = core.casting._casts[actor].duplicate(true)
	check("AI uses complete assigned spell",true,cast.selection.spell in core.enemies.spell_assignment(scope,actor).spells)
	check("stock or overridden category reaches actual cast","touch" if stage == "basic" else "self",cast.selection.settings.target)
	check("MAGIC excludes parallel melee",false,core.combat.presentation(scope,actor).get("active",false))
	check("NPC readiness projection reads actual MAGIC preparation",true,core.enemies.projection(scope,core.enemies._actors[actor]).get("casting_ready",false))
	var before: Dictionary = core.actors.vital_projection(scope,actor).current
	var before_pose: Vector3 = core.enemies.placement.projection(scope,actor).position
	var motion_policy: Dictionary = core.enemy_spells.movement_permission(actor)
	var heals_before: int = outcomes.filter(func(e: Dictionary): return e.caster == actor and e.action == "heal").size()
	var quote: Dictionary = core.casting.quote(actor,cast.selection.settings)
	check("actual NPC cost quote available",true,quote.ok)
	var snapshot: Dictionary = core.randomness.snapshot()
	var calendar: int = core.calendar.query().timestamp
	shell.advance_calendar(1.0)
	check("paused frame cannot progress owner time",calendar,core.calendar.query().timestamp)
	check("paused frame cannot draw new tactics",snapshot,core.randomness.snapshot())
	if DisplayServer.get_name() != "headless":
		face_caster(actor)
		await render_frames(1); shell.enemy_visuals.render()
		var before_image: String = shell.enemy_visuals.instances[actor].image
		check("rendered wind-up advances through actual owner time",true,tick(100).ok)
		cast = core.casting._casts[actor].duplicate(true)
		await render_frames(2); shell.enemy_visuals.render()
		check("actual Shaman casting sequence advances",true,before_image != shell.enemy_visuals.instances[actor].image)
	await render_frames(2); shell.enemy_visuals.render()
	var image: String = shell.enemy_visuals.instances.get(actor,{}).get("image","")
	var cast_images := []
	for direction: Dictionary in shell.enemy_visuals.instances[actor].profile.value.states.get("cast",shell.enemy_visuals.instances[actor].profile.value.states.attack).directions: cast_images.append_array(direction.images)
	check("actual authored casting art follows MAGIC",true,image in cast_images)
	await shot("enemy-casting-windup")
	check("release and real effects settle",true,tick(ceili(float(cast.windup_ns-cast.elapsed_ns)/1000000.0)+50).ok)
	if motion_policy.mode == "stop": check("casting stop prevents actual voluntary body travel",true,before_pose.distance_to(core.enemies.placement.projection(scope,actor).position) < 0.00001)
	check("actual full-cost NPC payment",int(before.magicka)-int(quote.cost),int(core.actors.vital_projection(scope,actor).current.magicka))
	check("real common presentation receives release",true,not cues.is_empty())
	await show_frames(2)
	if DisplayServer.get_name() != "headless" and not cues.is_empty():
		var audio_id := "spell:"+str(cues.back().cast)+":release"
		if shell.local_audio.voices.has(audio_id): await capture_impact(audio_id)
	if stage != "basic":
		check("useful self heal changes actual health",true,core.actors.vital_projection(scope,actor).current.health > int(before.health))
		check("real self healing applies once",heals_before+1,outcomes.filter(func(e: Dictionary): return e.caster == actor and e.action == "heal").size())
		check("self healing recovery settles",true,tick(100).ok)
		check("full-health setup is an actual CHAR request",true,set_pool(actor,"health",int(core.actors.vital_projection(scope,actor).maximum.health)).ok)
	for i in 160:
		if outcomes.any(func(e: Dictionary): return e.caster == actor and e.action == "damage" and e.actual > 0): break
		var r := tick(50)
		if not r.ok: observations.effect_failure = r; break
	check("AI damage reaches actual player health",true,outcomes.any(func(e: Dictionary): return e.caster == actor and e.target == core.player_actor and e.action == "damage" and e.actual > 0))
	check("caster never has concurrent melee and MAGIC",false,core.casting.casting(actor) and core.combat.presentation(scope,actor).get("active",false))
	check("all targeted effect intervals settle",false,observations.has("effect_failure"))
	observations.effects = outcomes.duplicate(true); observations.resolutions = resolutions.duplicate(true)
	observations.cues = cues.duplicate(true)
	if DisplayServer.get_name() != "headless" and stage != "basic": await rendered_enemy_shot(actor)
func rendered_enemy_shot(actor: String) -> void:
	# Let prior cosmetic impacts expire through real eligible time. Empty mana
	# prevents fresh casts while the already released work finishes normally.
	check("rendered isolation uses real CHAR mana",true,set_pool(actor,"magicka",0).ok)
	for i in 3: check("prior impacts expire through actual clock "+str(i),true,tick(1000).ok)
	await render_frames(2) # Presenter removes the elapsed nodes in its render callback.
	check("prior impact sprites have expired",{},shell.spell_presentation.impacts)
	check("rendered caster refill uses real CHAR",true,set_pool(actor,"magicka",int(core.actors.vital_projection(core.snapshot().session,actor).maximum.magicka)).ok)
	check("actual AI ranged action for rendered delivery",true,next_ranged(actor))
	if not core.casting.casting(actor): return
	face_caster(actor)
	var cast: Dictionary = core.casting._casts[actor]
	check("rendered projectile release",true,tick(ceili(float(cast.windup_ns-cast.elapsed_ns)/1000000.0)).ok)
	await show_frames(3)
	check("actual enemy projectile has a sprite",true,not shell.spell_presentation.flights.is_empty())
	await shot("enemy-projectile")
	check("rendered projectile reaches actual contact",true,tick(250).ok)
	await show_frames(3)
	await shot("enemy-impact")
	if not cues.is_empty():
		var id := "spell:"+str(cues.back().cast)+":impact"
		if shell.local_audio.voices.has(id): await capture_impact(id)
func face_caster(actor: String) -> void:
	var caster: Vector3 = core.casting.world.context().poses[actor].position
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	var toward := (caster-eye).normalized()
	shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(toward.x,-toward.z)),"pitch":-rad_to_deg(asin(toward.y))})
func next_ranged(actor: String) -> bool:
	for i in 2500:
		if core.casting._casts.get(actor,{}).get("phase") == "windup" and core.casting._casts[actor].selection.settings.target == "projectile": return true
		var r := tick(1)
		if not r.ok: observations.next_ranged_failure = r; return false
	return false
func retry_checks(actor: String) -> void:
	var scope: String = core.snapshot().session
	for fault: String in ["after_choice","after_ready","before_spell_interval","after_start"]:
		for i in 20:
			if not core.casting.casting(actor): break
			check("previous cast settles before next fault "+fault,true,tick(50).ok)
		check("retry fixture wound "+fault,true,set_pool(actor,"health",1).ok)
		var owner: RefCounted = core.combat if fault == "before_spell_interval" else core.enemy_spells
		owner.faults[fault] = true
		var failed := false
		var prior := 0
		for i in 4:
			prior = core.combat.melee_remaining_ns(actor)
			if not tick(50).ok: failed = true; break
		check("technical failure retains exact decision "+fault,true,failed)
		if not failed: return
		var packet: Dictionary = core._calendar_current.duplicate(true)
		var offset: int = core.enemy_spells._decision.offset_ns
		var expected_remaining: int = 300000000-(int(packet.elapsed_ns)-offset)
		check("opportunity after the prior interval expires "+fault,true,prior <= offset)
		check("only an accepted start commits the timer "+fault,expected_remaining if fault == "after_start" else prior,core.combat.melee_remaining_ns(actor))
		var random: Dictionary = core.randomness.snapshot()
		var before: Dictionary = core.actors.vital_projection(scope,actor).current
		var count: int = starts.size()
		check("pending decision excludes fresh clock input "+fault,false,shell.advance_calendar(1.0))
		check("pending decision preserves settled packet "+fault,packet,core._calendar_current)
		owner.faults.clear()
		core.gates.release(hold,"casting-test"); hold = 0
		shell.retry_enemy_spell_decisions()
		hold = core.gates.acquire("casting-test",scope,["simulation"])
		check("technical retry clears required hold "+fault,0,core.enemy_spells._hold)
		if core.enemy_spells._hold != 0:
			observations.retry_failure = core.enemy_spells.last_result
			return
		check("technical retry finishes exact packet "+fault,{},shell._enemy_spell_recovery_packet)
		check("technical retry never reselects "+fault,random.sources["npc-tactics"].logical_count,core.randomness.snapshot().sources["npc-tactics"].logical_count)
		var draws_due: int = {"after_choice":2,"after_ready":1,"before_spell_interval":1,"after_start":0}[fault]
		check("retry rolls only outstanding gate and interval "+fault,int(random.sources.combat.logical_count)+draws_due,int(core.randomness.snapshot().sources.combat.logical_count))
		check("shared interval advances once from admission "+fault,expected_remaining,core.combat.melee_remaining_ns(actor))
		check("technical retry admits one cast "+fault,count+(0 if fault == "after_start" else 1),starts.size())
		if starts.is_empty(): return
		check("technical retry does not pay before release "+fault,before,core.actors.vital_projection(scope,actor).current)
		check("technical processing releases decision "+fault,{},core.enemy_spells._decision)
		check("technical processing releases roster "+fault,{},core.enemy_spells._operation)
	check("untrusted requester cannot grant NPC spells",false,core.magic.initialize_npc(RefCounted.new(),scope,actor,[]).ok)
	check("untrusted requester cannot start NPC cast",false,core.casting.attempt(RefCounted.new(),starts.back().request).ok)
func enemy_native(actor: String) -> void:
	# The controlled calendar leaves host physics suspended. Initialize the
	# same current visit the ordinary physics loop supplies before capture.
	var map_ready: Dictionary = core.automap.ensure()
	check("current automap visit prepared for native capture",true,map_ready.ok)
	if not map_ready.ok: return
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	check("AI can prepare another actual ranged cast",true,next_ranged(actor))
	if not core.casting._casts.has(actor): return
	# A current unpaid wind-up is cancelled on load; no saved decision tree.
	var unpaid: String = core.casting._casts[actor].id
	var cooldown: int = core.combat.melee_remaining_ns(actor)
	check("unpaid projectile coexists with prior spell cooldown",true,cooldown > 0)
	var before: Dictionary = core.actors.vital_projection(core.snapshot().session,actor).current
	var slot := await save_named("Enemy unpaid wind-up")
	check("native captures current AI cadence",true,not slot.is_empty())
	if slot.is_empty(): return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("unpaid enemy restore is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.native_failure = core._receipts.get(core.last_intent.id,{}); return
	check("unpaid AI wind-up cancels",false,core.casting.casting(actor))
	check("unpaid AI preparation cancels",false,core.casting.readied(actor))
	check("unpaid cancellation changes no pools",before,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("unpaid cancellation preserves the exact shared timer",cooldown,core.combat.melee_remaining_ns(actor))
	check("AI may make a fresh post-load decision",true,next_ranged(actor))
	if not core.casting._casts.has(actor): return
	var cast: Dictionary = core.casting._casts[actor]
	check("fresh decision has a new cast identity",true,cast.id != unpaid)
	var remaining_ms: int = ceili(float(cast.windup_ns-cast.elapsed_ns)/1000000.0)
	check("real enemy projectile releases exactly",true,tick(remaining_ms).ok)
	check("paid enemy flight exists for native capture",1,core.casting._flights.size())
	if core.casting._flights.is_empty(): return
	var id: String = core.casting._flights.keys()[0]
	var expected := {"actor":actor,"id":id,"vitals":core.actors.vital_projection(core.snapshot().session,actor).current,"player":health(),"remaining_ns":core.casting._flights[id].remaining_ns,"elapsed_ns":core.casting._casts[actor].elapsed_ns,"phase_ns":core.enemy_spells._states[actor].phase_ns}
	expected.character = core.actors.persistence.capture_records(core.provider,core.snapshot().session).payload
	expected.cooldown_ns = core.combat.melee_remaining_ns(actor)
	check("ranged admission and payment never restart the melee interval",true,expected.cooldown_ns > 0 and expected.cooldown_ns < cooldown)
	slot = await save_named("Enemy paid flight")
	check("paid enemy flight saves",true,not slot.is_empty())
	if slot.is_empty(): return
	expected.identity = slot
	write(sandbox.path_join("enemy-native-expected.json"),JSON.stringify(expected))
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check_native(expected)
func check_native(expected: Dictionary) -> void:
	check("paid enemy restore is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.native_failure = core._receipts.get(core.last_intent.id,{}); return
	var scope: String = core.snapshot().session; var actor: String = expected.actor
	check("restore pays or heals nothing",expected.vitals,core.actors.vital_projection(scope,actor).current)
	check("restore does not hit player",expected.player,health())
	check("current fractional cadence restores",int(expected.phase_ns),int(core.enemy_spells._states[actor].phase_ns))
	check("remaining shared timer restores without reroll",int(expected.cooldown_ns),core.combat.melee_remaining_ns(actor))
	check("paid flight remaining time restores",int(expected.remaining_ns),int(core.casting._flights.get(expected.id,{}).get("remaining_ns",-1)))
	if not core.casting._flights.has(expected.id): return
	var flight: Dictionary = core.casting._flights[expected.id]
	check("restored Wizard's Fire identity and price",["classic-spell-006",24],[flight.payload.selection.spell,int(flight.payload.payment.cost)])
	var receiver: RefCounted = core.health_effects
	var pending: Dictionary = receiver._pending.get(expected.id,{})
	check("restored flight preserves the original payload fingerprint",preload("res://scripts/data/variant_resolution.gd").digest(flight.payload),pending.get("hash"))
	# Probe the already-prepared receiver separately from the active-step
	# caller gate. Neither comparison may replace the pending delivery.
	var retry: Dictionary = receiver._prepare(flight.payload.duplicate(true),flight.flight)
	check("exact delivery retry keeps its original ticket",flight.prepared.ticket,retry.get("ticket"))
	var changed: Dictionary = flight.payload.duplicate(true)
	changed.effect_rules = "changed"
	check("prepared rules still reject a mismatched restored fingerprint",false,receiver._prepare(changed,flight.flight).ok)
	changed = flight.payload.duplicate(true)
	changed.power.level += 1
	check("a changed release cannot reuse the prepared flight",false,receiver._prepare(changed,flight.flight).ok)
	check("failed retry leaves original flight ready for capture",true,receiver.capture_ready())
	check("paid caster recovery restores",int(expected.elapsed_ns),int(core.casting._casts.get(actor,{}).get("elapsed_ns",-1)))
	var count: int = starts.size()
	check("restored flight resolves through actual effects",true,tick(250).ok)
	check("flight continuation creates no new cast",count,starts.size())
	check("completed flight is released",{},core.casting._flights)
func read_enemy_native() -> void:
	var expected: Dictionary = preload("res://scripts/save/bounded_json.gd").normalize(JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("enemy-native-expected.json"))))
	observations.char_compatibility = {"expected":expected.character.compatibility,"actual":core.actors.persistence._compatibility(expected.character.records)}
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(expected.identity)
	check("fresh reconstruction emits no start",[],starts)
	check("fresh reconstruction emits no presentation cue",[],cues)
	check("fresh reconstruction applies no effect",[],outcomes)
	check_native(expected)
func empty_resource_fallback(actor: String) -> void:
	var scope: String = core.snapshot().session
	check("casting recovery settles before fallback",true,tick(100).ok)
	check("empty magicka setup uses CHAR",true,set_pool(actor,"magicka",0).ok)
	var random: Dictionary = core.randomness.snapshot()
	var policy: Dictionary = core.enemy_spells._policy("stock-caster").value
	var candidates: Dictionary = core.enemy_spells._candidates(actor,core.enemies.spell_assignment(scope,actor),policy)
	check("full-cost resource-empty spell set is not viable",[],candidates.get("candidates",["failure"]))
	check("utility/affordability queries consume no RNG",random,core.randomness.snapshot())
	check("paid close spell leaves shared time after recovery",true,core.combat.melee_remaining_ns(actor) > 0)
	var melee := false
	for i in 160:
		var before: int = core.combat.melee_remaining_ns(actor)
		if not tick(50).ok: break
		if core.combat.presentation(scope,actor).get("active",false):
			check("actual melee waits for prior spell interval",true,before <= 50000000)
			melee = true
			break
	check("resource-empty caster falls back to real melee",true,melee)
	if melee:
		check("manual exclusivity setup restores actual mana",true,set_pool(actor,"magicka",int(core.actors.vital_projection(scope,actor).maximum.magicka)).ok)
		var poses: Dictionary = core.casting.world.context().poses
		check("manual requester can prepare assigned source",true,npc_selection(actor,"enemy-shock-touch",{"origin":poses[actor].eye,"direction":(poses[core.player_actor].position-poses[actor].eye).normalized()}).ok)
		var attempt := attempt_cast(actor)
		check("existing melee blocks the shared NPC caster API","physical_action_busy",attempt.get("kind"))
		var count: int = starts.size()
		var idle_wait := false
		for i in 100:
			var before: int = core.combat.melee_remaining_ns(actor)
			if before > 50000000 and not core.combat.presentation(scope,actor).active: idle_wait = true
			# Force several early blocked opportunities and an eligible
			# one in the same ordinary calendar packet.
			var step := 250 if before <= 175000000 else 50
			if not tick(step).ok: break
			if starts.size() != count:
				var offset: int = starts.back().offset_ns
				check("close spell waits for melee timer beyond animation",true,idle_wait and before > 125000000 and offset >= before)
				check("first eligible opportunity within the long packet",true,offset-before < int(policy.opportunity_ns) and offset <= step*1000000)
				break
		check("one fresh spell after actual melee",count+1,starts.size())
func spell_boundary_checks(actor: String) -> void:
	var scope: String = core.snapshot().session
	var before: int = core.actors.vital_projection(scope,actor).current.magicka
	var cooldown: int = core.combat.melee_remaining_ns(actor)
	check("self-heal usefulness can change during wind-up",true,set_pool(actor,"health",int(core.actors.vital_projection(scope,actor).maximum.health)).ok)
	check("obsolete heal cancels at real release",true,tick(250).ok)
	check("obsolete heal pays nothing",before,int(core.actors.vital_projection(scope,actor).current.magicka))
	check("obsolete heal produces no outcome",[],outcomes)
	check("obsolete heal emits no release cue",[],cues)
	check("obsolete heal still consumes the original interval",cooldown-250000000,core.combat.melee_remaining_ns(actor))
	check("offensive fresh opportunity remains available",true,next_ranged(actor))
	check("projectile can start inside the shared timer",true,core.combat.melee_remaining_ns(actor) > 0)
	if not core.casting.casting(actor): return
	var sensing: RefCounted = core.sensing
	var track: Dictionary = sensing._tracks[actor][core.player_actor]
	var original: Dictionary = track.observation.duplicate(true)
	check("fresh accepted sight permits ranged release",true,sensing.spell_observation(scope,actor,core.player_actor).eligible)
	track.observation.simulation_ns = sensing._elapsed-1
	check("pursuit memory alone cannot permit ranged release",false,sensing.spell_observation(scope,actor,core.player_actor).eligible)
	track.observation = original
	controlled_ally_queries(actor)
	var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,core.world._ticket)
	var node: CharacterBody3D = core.enemies.placement._bodies[actor].node
	node.basis = Basis.looking_at(-pose.forward,Vector3.UP); core.enemies.placement._invalidate_pose(actor)
	before = core.actors.vital_projection(scope,actor).current.magicka
	check("lost release facing cancels through real pipeline",true,tick(250).ok)
	check("lost release facing pays nothing",before,int(core.actors.vital_projection(scope,actor).current.magicka))
	check("cancelled offense cannot retarget",[],outcomes)
	node.basis = Basis.looking_at(pose.forward,Vector3.UP); core.enemies.placement._invalidate_pose(actor)
	check("new target observation can start a later cast",true,next_ranged(actor))
	if not core.casting.casting(actor): return
	var cast: Dictionary = core.casting._casts[actor]
	check("actual paid flight releases",true,tick(ceili(float(cast.windup_ns-cast.elapsed_ns)/1000000.0)).ok)
	check("released work exists before source removal",1,core.casting._flights.size())
	core.enemies.cancel(core.provider,scope,core.enemies._actors[actor])
	check("actual source removal releases tactical state",false,core.enemy_spells._states.has(actor))
	check("actual source removal releases learned grants",false,core.magic.initialized(scope,actor))
	check("removed source has no orphaned paid recovery",false,core.casting.casting(actor))
	check("independent paid payload remains native-valid",true,core.casting.validate_native(core.casting.native_state(),core.magic._actors).ok)
	check("released delivery survives actual source removal",true,tick(250).ok)
	check("released delivery completes independently",{},core.casting._flights)
	check("independent delivery reaches real effect resolution",true,not resolutions.is_empty())
func controlled_ally_queries(actor: String) -> void:
	# Isolate relation/concealment facts and one analytic ally capsule. Real static
	# space, selected projectile geometry and NPC release/query code remain used.
	var prior_sensing: RefCounted = core.sensing; var prior_world: RefCounted = core.casting.world
	core.gates.release(hold,"casting-test"); hold = 0
	var context: Dictionary = prior_world.context()
	var own: Dictionary = context.poses[actor]; var target: Dictionary = context.poses[core.player_actor]
	var ally: Dictionary = target.duplicate(true); ally.position = own.eye.lerp(target.position,0.5); ally.eye = ally.position; ally.shape = {"radius":0.2,"height":0.5}
	context.poses["controlled-ally"] = ally
	var world := GeometryWorld.new(shell); world.fixed = context
	var observed := AllyObservation.new(core); observed.enhanced = false
	core.sensing = observed; core.casting.world = world
	var cast: Dictionary = core.casting._casts[actor]
	var policy: Dictionary = core.enemy_spells._policies[core.enemy_spells._states[actor].policy].duplicate(true)
	var shot: Dictionary = core.enemy_spells._aim(actor,core.player_actor,"ranged",cast.selection.settings,policy)
	check("visible controlled ally withholds selection",false,shot.get("eligible","failed query"))
	check("visible controlled ally also blocks retained release",false,core.enemy_spells.release_aim(core.casting,cast).get("eligible","failed query"))
	observed.visible = false
	shot = core.enemy_spells._aim(actor,core.player_actor,"ranged",cast.selection.settings,policy)
	check("unseen controlled ally is not tactical knowledge",true,shot.get("eligible","failed query"))
	var hit: Dictionary = world.sweep(context,actor,own.eye,target.position,float(core.casting.delivery_policy().radius))
	check("hidden ally remains a real analytic physical blocker","controlled-ally",hit.actor)
	observed.visible = true; policy.ally_risk = "ignore"
	check("authored ally-risk override reaches selection",true,core.enemy_spells._aim(actor,core.player_actor,"ranged",cast.selection.settings,policy).get("eligible","failed query"))
	var base := {"position":Vector3.ZERO,"forward":Vector3.FORWARD}
	check("strict stock yaw rejects boundary",false,preload("res://scripts/npc/spellcasting.gd").facing(base,Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(22.5)),22.5))
	check("strict stock yaw permits inside boundary",true,preload("res://scripts/npc/spellcasting.gd").facing(base,Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(22.49)),22.5))
	core.sensing = prior_sensing; core.casting.world = prior_world
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])

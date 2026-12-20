extends "res://tests/ph_population_cases.gd"
## Real weighted residents, stock sensing, combat and physics. Pair stages move both after verifying their markers.
const STOCK_PAIR := ["shaman-pair-stock","shaman-pair-classic"]
const START := Vector3(-1.825,12.875,-34.825)
const FACING := Vector3.BACK
const Timing = preload("res://tests/ph_concealment_performance.gd")
var tick_limit := 360
var close_pair: Array[String] = []
var saved_world: RefCounted
var timing: RefCounted
var details := false
var events := []
var cues := []
var draws := []
var previous_draw := 0
var previous_tick := 0
var movement_focus := "shaman"
var actor_id := ""
var scope := ""

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	var mods: RefCounted = host.controller.mods
	# Reproduce the weighted encounter that placed the two casters for this course.
	var candidates := [{"archetype":"dungeon-rat","weight":4},{"archetype":"dungeon-thief","weight":3},{"archetype":"dungeon-orc","weight":2},{"archetype":"dungeon-imp","weight":1},{"archetype":"dungeon-orc-shaman","weight":1}]
	write(mods.root.path_join("Overrides/shaman-encounter.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"ground-melee-baseline","value":{"correlation":"classic-flags","candidates":candidates}}]}))
	preload("res://tests/ph_border_slopes.gd").install_markers(self,mods,{"shaman":[START,FACING]})
	if stage not in STOCK_PAIR and stage not in ["shaman-mod","shaman-expanded","shaman-pair-imp"] and not fixture.interactive:
		preload("res://tests/ph_shaman_mod.gd").control(self,mods)
	if not fixture.interactive and not stage.begins_with("shaman-pair"):
		# Single-caster controls also measure the original travel time.
		# Pace changes shift movement draws before the next shared turn.
		var pace := {"speed":4,"attack_multiplier":0.5,"enhanced_slowdown_only":false}
		write(mods.root.path_join("Overrides/control-pace.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"patch","entries":[{"id":"door-capable","value":pace}]}))
	if stage == "shaman-mod": preload("res://tests/ph_shaman_mod.gd").install(self,mods)
	if stage == "shaman-expanded": preload("res://tests/ph_shaman_mod.gd").expand(self,mods)
	if stage in ["shaman-ranged","shaman-wounded"]:
		# Keep the checked room geometry, actual book, yaw and 1/40 odds.
		# Let ranged attacks qualify inside the usual six-metre minimum.
		var lane: Dictionary = preload("res://tests/ph_shaman_mod.gd").record("npc/spellcasting","stock-caster").ranged
		lane.minimum = 0
		write(mods.root.path_join("Overrides/range.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":{"ranged":lane}}]}))
	if stage in ["shaman-uniform","shaman-melee"]:
		var selection: Dictionary = {"mode":"uniform"}
		if stage == "shaman-melee":
			selection = preload("res://tests/ph_shaman_mod.gd").record("npc/spellcasting","stock-caster").selection
			selection.melee_percent = 100
		write(mods.root.path_join("Overrides/selection.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":{"selection":selection}}]}))
	if stage == "shaman-independent":
		# Preserve the original six-cast performance regression as a loose
		# policy override with the controlled demonstration book.
		var odds := {"numerator":1,"denominator":16}
		var changes := {"selection":{"mode":"uniform"},"melee_cooldown":[],"close":{"yaw":22.5,"odds":odds},"self":{"odds":odds}}
		write(mods.root.path_join("Overrides/independent.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":changes}]}))
	if stage == "shaman-quiet":
		# Separate same-seed idle control. Still require actual Orcish resolution.
		var sensing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json"))
		var language: Dictionary = sensing.entries[0].value.language
		language.sheathed = 200
		write(mods.root.path_join("Overrides/quiet.json"),JSON.stringify({"domain":"npc.sensing","path":"policies","operation":"patch","entries":[{"id":"stock","value":{"language":language}}]}))
	mods.rescan()
	if stage == "shaman-mod" and not mods.pending().entries.any(func(e): return e.id == "shaman.review" and e.enabled):
		mods.edit("shaman.review","toggle")
	var saved: Dictionary = mods.save_profile()
	check("isolated marker profile saved",true,saved.ok)
	if not saved.ok: return result()
	core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
		return preload("res://scripts/rule/seed_derivation.gd").validate_material(fixture.inputs.seed.hex_decode())
	var started := Time.get_ticks_usec()
	if stage == "shaman-mod":
		if not preload("res://tests/ph_shaman_mod.gd").check_rejection(self,mods,fixture.classic_source): return result()
	else:
		host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("ordinary composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	host.set_physics_process(false)
	select_control("Survey: border-0"); await wait_entry(); await frames(3)
	check("checked arrival",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = {"core":core._receipts.get(core.last_intent.id,{}),"message":shell.message}
		return result()
	scope = core.snapshot().session
	observations.entry = core.provider.timings.duplicate(true)
	if stage == "shaman-pair-classic":
		check("disable Enhanced through settings",true,host.apply_npc_setting("npc/enhanced_combat_ai",false).ok)
	if stage in STOCK_PAIR:
		check("live AI setting",stage == "shaman-pair-stock",core.sensing.enhanced)
	if ready_pair():
		if stage.begins_with("shaman-pair"): place_pair()
		await encounter(fixture)
		if fixture.interactive: return result()
	await return_title()
	check("residents retired",0,core.enemies._residents.size())
	check("derived spell index retired",false,core.magic._by_spell.has(actor_id))
	return finish_population()

func ready_pair() -> bool:
	var receipt: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id]
	observations.arrival = [receipt.kind, receipt.anchor, receipt.position, shell.view.facing]
	var exact: bool = receipt.kind == "exact" and receipt.anchor.distance_to(START) < 0.001 and Engine.physics_ticks_per_second == 60
	check("exact arrival at 60 Hz",true,exact)
	check("complete PH population",enabled_population_count(),core.enemies.placement._bodies.size())
	var expected := {"placement-00002":["record-00027",Vector3(-1.825,13.73,-29.325)],"placement-00003":["record-00025",Vector3(11.2,32.93,8.225)]}
	observations.pair = []
	for s: Dictionary in core.world.population.state.sources.values():
		if s.archetype != "dungeon-orc-shaman": continue
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,s.actor,core.world._ticket)
		var vital: Dictionary = core.actors.vital_projection(scope,s.actor)
		observations.pair.append([s,pose,vital])
		var marker: Array = expected.get(s.identity.placement,[])
		var live: bool = s.status == "assigned" and s.profile == "ground-melee-baseline" and s.slot_index == 6 and pose.ok and vital.ok and vital.current.magicka > 0
		var valid: bool = live and not marker.is_empty() and s.identity.record == marker[0] and pose.position.distance_to(marker[1]) < 0.05
		check("live flag 6 resident at original marker "+s.actor,true,valid)
		if not valid: return false
		expected.erase(s.identity.placement)
		if s.identity.placement == "placement-00002":
			actor_id = s.actor
			var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
			var player: CharacterBody3D = shell.placement._actor
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position,START+Vector3.DOWN*0.2,1,[player.get_rid()]))
			var lane := space.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position,pose.eye,1,[player.get_rid(),pose.rid]))
			var clear: bool = not floor_hit.is_empty() and floor_hit.normal.y > 0.99 and lane.is_empty() and absf(shell.view.facing.x) == 180.0
			check("supported sole and clear view of original caster",true,clear)
			if not clear: return false
	check("two actual Shamans",2,observations.pair.size())
	return exact and expected.is_empty() and enabled_population_count() == core.enemies.placement._bodies.size()

## Controlled simultaneous opportunity with the same actual residents and book.
## Stock pair changes positions only. The mixed pair also sets initial mana.
func place_pair() -> void:
	# First stock Fire Storm kills this unmodified 45-HP player.
	tick_limit = 16 if stage in STOCK_PAIR else 32
	if stage == "shaman-pair-imp":
		tick_limit = 16
		var imps: Array = core.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-imp" and s.identity.role == "fixed-enemy")
		check("original Imp markers",3,imps.size())
		if imps.size() != 3: return
		var imp: String = imps[0].actor
		observations.imp = imps[0]
		close_pair.assign([actor_id,imp])
		_position_resident(actor_id,0.8,3.05)
		_position_resident(imp,-0.8,3.05)
		check("prevent competing lethal Fire Storm",true,set_pool("magicka",0).ok)
		check("exact last Toxic Cloud payment available",true,set_pool("magicka",50,imp).ok)
		return
	for row: Array in observations.pair:
		var actor: String = row[0].actor
		close_pair.append(actor)
		if stage in STOCK_PAIR:
			var assigned: Dictionary = core.enemies.spell_assignment(scope,actor)
			observations.get_or_add("books",{})[actor] = assigned
			var ai: RefCounted = core.enemy_spells
			check("no healing reserve "+actor,{"ok":true,"needed":false},ai._reserve_needed(assigned.duplicate(true),preload("res://tests/ph_shaman_mod.gd").record("npc/spellcasting",assigned.policy)))
		_position_resident(actor,0.8 if actor == actor_id else -0.8,3.05 if stage in STOCK_PAIR else 2.01)

func _position_resident(actor: String, x: float, z: float) -> void:
	var owner: Node = core.enemies.placement
	var b: Dictionary = owner._bodies[actor]
	var center := START+Vector3(x,float(b.body.height)*0.5+0.01,z)
	b.node.global_position = center
	b.position = center
	b.node.look_at(Vector3(START.x,center.y,START.z))
	owner._index_body(actor)
	owner._invalidate_pose(actor)
	core.sensing.relevance.wake(actor)

func cast_event(event: Dictionary, kind: String) -> void:
	var cast: Dictionary = core.casting._casts[event.actor]
	var e := {"tick":timing.physics.size()+1,"kind":kind,"actor":event.actor,"spell":cast.selection.spell,"cast":event.cast,"spent":event.get("spent",0),"magicka":core.actors.vital_projection(scope,event.actor).current.magicka}
	if kind == "start":
		e.offset_ns = core.casting._admission_offsets[event.cast].offset_ns
		e.remaining_ns = core.combat.melee_remaining_ns(event.actor)
	if kind == "release":
		for r: Dictionary in core.timed_effects._states.get(event.actor,{}).values():
			if r.caster == event.actor and r.spell == e.spell: e.buff = [r.effect,r.power,r.expires_ms]
	events.append(e)

func cue_event(event: Dictionary) -> void:
	if event.caster == actor_id or event.caster in close_pair: cues.append([timing.physics.size()+1,event.kind,event.spell])

func drawn() -> void:
	var now := Time.get_ticks_usec()
	if timing.collecting:
		var tick: int = timing.physics.size()
		draws.append({"usec":now-previous_draw,"tick":tick,"ticks":tick-previous_tick,"process_usec":timing.process_usec})
		previous_tick = tick
		if details: timing.draw()
	previous_draw = now

func end_tick(delta: float) -> void:
	if not timing.collecting or timing.physics.size() >= tick_limit: return
	timing.end_physics(delta)
	var p: Dictionary = timing.physics[-1]
	var cast: Dictionary = core.casting._casts.get(actor_id,{})
	var track: Dictionary = core.sensing._tracks.get(actor_id,{}).get(core.player_actor,{})
	p.phase = cast.get("phase","")
	p.cooldown_ns = core.combat.melee_remaining_ns(actor_id)
	p.elapsed_ns = core._calendar_current.elapsed_ns
	p.buffs = core.timed_effects._states.get(actor_id,{}).size()
	p.draw = Engine.get_process_frames()
	p.live = core.sensing._targets.get(actor_id,"") == core.player_actor and track.get("remaining",0) > 0
	if stage == "shaman-wounded" and timing.physics.size() in [16,215]:
		p.health = core.actors.vital_projection(scope,actor_id).current.health
	if p.live and not observations.has("first_contact"):
		observations.contact_language = core.sensing._language.get(actor_id,"")
		observations.first_contact = [timing.physics.size(),core.sensing.movement_intent(scope,actor_id),core.sensing._relation(actor_id,core.player_actor),core.sensing.relevance.scheduled(scope,core._calendar_current)]
	if details:
		p.ai = core.enemy_spells.update_measurements.duplicate(true)
		p.position = str(core.enemies.placement._bodies[actor_id].node.global_position)
		p.melee = core.combat.presentation(scope,actor_id)
		if not close_pair.is_empty():
			if stage == "shaman-pair" or stage in STOCK_PAIR:
				if timing.physics.size() in [3,15]:
					core.health_effects.rules_probe = {"calls":0,"hits":0,"reads":0,"defenses":0,"compatibility_usec":0,"defense_usec":0}
				elif timing.physics.size() in [4,16]:
					p.rules = core.health_effects.rules_probe.duplicate()
					core.health_effects.rules_probe.clear()
			if timing.physics.size() == 14 and stage == "shaman-pair-blocked":
				# Clear of the sight ray, inside the wider touch sweep.
				_position_resident(actor_id,0.02,1.17)
			# Bracket only the shared release tick, with no repeated casts.
			if timing.physics.size() == 15:
				if stage == "shaman-pair-custom":
					saved_world = core.casting.world
					core.casting.world = IndividualWorld.new(shell)
				core.casting.world.context_probe = {"full":0,"narrow":0,"poses":0,"usec":0,"touch":0}
				start_release_checks()
				for actor: String in close_pair: core.casting.release_probe[actor] = 0
			if timing.physics.size() in [15,16]:
				p.player_health = core.actors.vital_projection(scope,core.player_actor).current.health
			if timing.physics.size() == 16:
				p.release_usec = core.casting.release_probe.duplicate()
				p.admission = core.casting.admission_probe.duplicate()
				p.stat_check = core.timed_effects.stat_probe.duplicate()
				p.geometry = core.casting.world.context_probe.duplicate()
				if saved_world != null: p.prepare_calls = core.casting.world.contacts
				if stage == "shaman-pair-blocked":
					p.result = core.casting.last_result.get("kind","")
					for actor: String in close_pair:
						if actor != actor_id: p.touch_mana = core.actors.vital_projection(scope,actor).current.magicka
				stop_release_probes()
			p.residents = {}
			for actor: String in close_pair:
				p.residents[actor] = {"position":str(core.enemies.placement._bodies[actor].node.global_position),
					"cooldown":core.combat.melee_remaining_ns(actor),"language":core.sensing._language.get(actor,""),
					"target":core.sensing._targets.get(actor,""),"melee":core.combat.presentation(scope,actor).active}
	if timing.physics.size() == tick_limit:
		host.set_physics_process(false)
		observations.rng = core.randomness.snapshot().sources
		observations.effects = core.timed_effects._states.get(actor_id,{}).duplicate(true)

func start_release_checks() -> void:
	core.casting.admission_probe = {"calls":0,"usec":0,"prepared":0}
	core.timed_effects.stat_probe = {"calls":0,"usec":0,"unchanged":0}

func stop_release_probes() -> void:
	core.health_effects.rules_probe.clear()
	core.casting.release_probe.clear()
	core.casting.admission_probe.clear()
	core.timed_effects.stat_probe.clear()
	core.casting.world.context_probe.clear()
	if saved_world == null: return
	core.casting.world = saved_world
	saved_world = null

func encounter(fixture: Dictionary) -> void:
	var composition: Node = host.controller.providers.view_composition
	observations.environment = {"gpu":RenderingServer.get_video_adapter_name(),"api":RenderingServer.get_current_rendering_driver_name(),"renderer":RenderingServer.get_current_rendering_method(),"window":str(host.get_window().size),"viewport":str(composition.world.size),"max_fps":Engine.max_fps,"vsync":DisplayServer.window_get_vsync_mode(),"physics_hz":Engine.physics_ticks_per_second,"settings":host.controller.settings.effective.duplicate(true)}
	if fixture.interactive:
		host.set_physics_process(true)
		while core.snapshot().ready: await host.get_tree().process_frame
		return
	details = fixture.ai_details
	if stage == "shaman-wounded":
		var wound := set_pool("health",1)
		check("actual CHAR wound before encounter",true,wound.ok)
		if not wound.ok: return
	timing = Timing.new(); timing.h = self
	if details:
		timing.viewports = [host.get_viewport(),composition.world]
		for v: Viewport in timing.viewports: RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(),true)
		timing.prepare_frame_details(composition.world)
	var first := Timing.Probe.new(); var last := Timing.Probe.new()
	first.process_priority = -10000; first.process_physics_priority = -10000
	last.process_priority = 10000; last.process_physics_priority = 10000
	first.physics_callback = timing.begin_physics; last.physics_callback = end_tick
	first.process_callback = timing.begin_process; last.process_callback = timing.end_process
	host.add_child(first); host.add_child(last)
	core.enemy_spells.measure_updates = details
	if stage == "shaman-cost": core.enemy_spells.compare_actors.append(actor_id)
	if stage == "shaman-pair-cost": core.enemy_spells.compare_actors.assign(close_pair)
	var start := cast_event.bind("start"); var release := cast_event.bind("release")
	core.casting.presentation_cue.connect(cue_event)
	core.casting.started.connect(start); core.casting.released.connect(release)
	RenderingServer.frame_post_draw.connect(drawn)
	await frames(12)
	var observe_checks := details and stage in ["shaman","shaman-mod"]
	if observe_checks: start_release_checks()
	timing.collecting = true
	host.set_physics_process(true)
	var timeout := Time.get_ticks_msec()+30000
	while timing.physics.size() < tick_limit and core.gates.simulation() and Time.get_ticks_msec() < timeout:
		await host.get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	host.set_physics_process(false)
	timing.collecting = false
	RenderingServer.frame_post_draw.disconnect(drawn)
	core.casting.presentation_cue.disconnect(cue_event)
	core.casting.started.disconnect(start); core.casting.released.disconnect(release)
	core.enemy_spells.measure_updates = false
	core.enemy_spells.compare_actors.clear()
	if observe_checks:
		observations.admission = core.casting.admission_probe.duplicate()
		observations.stat_check = core.timed_effects.stat_probe.duplicate()
	if observe_checks or not close_pair.is_empty():
		stop_release_probes()
	first.queue_free(); last.queue_free()
	observations.events = events
	observations.cues = cues
	observations.submissions = shell.spell_presentation.submissions.duplicate()
	observations.message = shell.message
	write(sandbox.path_join("room.json"),JSON.stringify({"physics":timing.physics,"frames":draws,"render":timing.frames}))
	check("fixed ticks in live game",tick_limit,timing.physics.size())
	if timing.physics.size() != tick_limit:
		timing.h = null
		return
	observations.language = core.sensing._language.get(actor_id,"")
	check("live loop draws",true,DisplayServer.get_name() == "headless" or draws.size() > 1)
	timing.h = null
	if stage == "shaman-quiet":
		check("Orcish peace throughout",true,core.sensing.protects(actor_id,core.player_actor) and not observations.has("first_contact") and events.is_empty())
		return
	var contact: Array = observations.get("first_contact",[])
	# A paid area hit can retire the observed Shaman before tick 16.
	var language: String = observations.get("contact_language","") if stage == "shaman-pair-imp" else observations.language
	check("scheduled hostile sight with failed Orcish",true,not contact.is_empty() and contact[1].track.observation.sense == "sight" and contact[2].hostile and actor_id in contact[3] and language == "failed")
	if not close_pair.is_empty():
		if stage == "shaman-pair-imp":
			var imp: String = observations.imp.actor
			var paid := []
			for e: Dictionary in events:
				if e.actor == imp: paid.append([e.tick,e.kind,e.spell,e.spent,e.magicka])
			check("autonomous exact-budget cast with no heal reserve",[[4,"start","classic-spell-027",0,50],[16,"release","classic-spell-027",50,0]],paid)
			if details:
				var contact_state: Dictionary = timing.physics[3].residents[imp]
				check("Imp fails Impish and targets player",["failed",core.player_actor],[contact_state.language,contact_state.target])
				check("player takes poison area damage",true,timing.physics[15].player_health < timing.physics[14].player_health)
			check("same area also defeats the adjacent 20 HP Shaman",true,core.enemies._defeated.has(actor_id))
			check("caster excluded from its area",false,core.enemies._defeated.has(imp))
			check("no unfinished Imp decision",{},core.enemy_spells._decision)
		elif stage in STOCK_PAIR:
			verify_stock(timing.physics)
		else: verify_pair(timing.physics)
		return
	if stage == "shaman-ranged":
		var steps := []
		for e: Dictionary in events:
			if e.actor == actor_id: steps.append([e.kind,e.tick,e.spell,e.spent,e.magicka])
		check("ranged openings, costs and release times",[
			["start",94,"enemy-fire-dart",0,230],["release",106,"enemy-fire-dart",5,225],
			["start",330,"enemy-fire-dart",0,225],["release",342,"enemy-fire-dart",5,220]],steps)
		check("actual projectile impact timing",[[106,"release","enemy-fire-dart"],[110,"impact","enemy-fire-dart"],[342,"release","enemy-fire-dart"],[346,"impact","enemy-fire-dart"]],cues)
		var rng: Dictionary = observations.rng
		check("all ranged attempts retain selection and chance draws",[88,97,97,6],[rng.combat.logical_count,rng["npc-tactics"].logical_count,rng["npc-tactics"].raw_count,rng.magic.logical_count])
		check("no shared timer for projectiles",true,timing.physics.all(func(p): return p.cooldown_ns == 0))
		if details: verify_cost(timing.physics)
		return
	if stage != "shaman-wounded": check("autonomous self buff",true,events.any(func(e): return e.actor == actor_id and e.has("buff")))
	if observe_checks:
		check("both release checks use the resolved NPC book",[4,4],[observations.admission.calls,observations.admission.prepared])
		var expected := [2,0] if stage == "shaman-mod" else [1,1]
		check("Fortify keeps numeric validation, Invisibility has no attribute change",expected,[observations.stat_check.calls,observations.stat_check.unchanged])
	if stage == "shaman-mod":
		preload("res://tests/ph_shaman_mod.gd").verify(self)
		return
	if stage in ["shaman","shaman-expanded","shaman-melee","shaman-wounded","shaman-cost"]:
		verify_tactics()
		return
	verify_sequence()

func set_pool(pool: String, amount: int, target := "") -> Dictionary:
	return set_population_pool(actor_id if target.is_empty() else target,pool,amount)

func verify_tactics() -> void:
	var ticks: Array = timing.physics
	var paid := []
	var starts := []
	for event: Dictionary in events:
		if event.actor != actor_id: continue
		if event.kind == "start": starts.append(event.tick)
		else: paid.append([event.tick,event.spell,event.spent,event.magicka])
	check("Enhanced decisions use the shared first opportunity",true,core.sensing.enhanced and not starts.is_empty() and starts.front() == 4)
	if paid.is_empty():
		check("spell release reached",true,false)
		return
	check("actual wind-up and payment",true,paid.front()[0] == 16 and paid.front()[2] > 0)
	if stage == "shaman-wounded":
		check("urgent recovery preempts clear ranged shot",[[16,"enemy-lesser-heal",5,225],[117,"enemy-silence",10,215],[215,"enemy-lesser-heal",5,210]],paid)
		check("two actual health recoveries",true,ticks[15].health > 1 and ticks[214].health > ticks[15].health)
		check("healing enters shared interval and ranged remains eligible",true,ticks[3].cooldown_ns > 0 and ticks[104].cooldown_ns > 0 and ticks[202].cooldown_ns > 0)
		check("successful heal then ranged flight and later heal",[4,105,203,353],starts)
		if details:
			var first: Dictionary = ticks[3].ai[actor_id].queries.choice
			check("immediate heal gets eight of nine outcomes",[2,9,0],[first.count,first.bound,first.index])
	else:
		check("actual opening self benefit",true,ticks[15].buffs > 0)
		if stage != "shaman-melee":
			check("stock tactical starts",[4,203],starts)
			check("opening and close release",[[16,"starter-invisibility-normal",5,225],[215,"enemy-shock-touch",5,220]],paid)
			check("actual delivery cues",[[16,"release","starter-invisibility-normal"],[16,"impact","starter-invisibility-normal"],[215,"release","enemy-shock-touch"],[215,"impact","enemy-shock-touch"]],cues)
			check("one tactical draw for melee or magic",[14,15,15,3],[observations.rng.combat.logical_count,observations.rng["npc-tactics"].logical_count,observations.rng["npc-tactics"].raw_count,observations.rng.magic.logical_count])
			check("shared interval remains until physical start",true,ticks[326].cooldown_ns > 0 and ticks[325].cooldown_ns == 0)
			verify_cooldown(ticks.slice(0,326),starts)
			if details:
				var first: Dictionary = ticks[3].ai[actor_id].queries.choice
				var close: Dictionary = ticks[202].ai[actor_id].queries.choice
				check("approach doubles two of seven useful buffs",[7,9],[first.count,first.bound])
				check("physical share and matched defenses",[4,385,1100],[close.count,close.physical,close.bound])
				check("real swing and two markers",[-1,true,1,2],[ticks[326].ai[actor_id].queries.choice.index,ticks[326].melee.active,ticks[332].melee.markers_committed,ticks[344].melee.markers_committed])
	if details:
		check("no overlapping swing and spell",true,ticks.all(func(p): return not p.melee.active or p.phase.is_empty()))
		if stage == "shaman-melee":
			check("physical preference reaches a live swing",true,ticks.any(func(p): return p.melee.active))
		if stage == "shaman-cost":
			var pairs_ok := true
			for tick: Dictionary in ticks:
				var queries: Dictionary = tick.ai[actor_id].get("queries",{})
				if queries.get("books",0) == 0: continue
				var count := 12 if queries.has("choice") else 1
				if not queries.has("pair") or queries.pair[0].size() != count or queries.pair[1].size() != count: pairs_ok = false
			check("complete pairs with no extra draws",true,pairs_ok)
		verify_cost(ticks)
	if stage in ["shaman","shaman-expanded"] and DisplayServer.get_name() == "headless": verify_provider()

func verify_stock(ticks: Array) -> void:
	for actor: String in close_pair:
		var assigned: Dictionary = observations.books[actor]
		check("Shaman exact source order "+actor,["classic-spell-005","classic-spell-006","classic-spell-020","classic-spell-023","classic-spell-029"],assigned.spells)
		var state: Dictionary = ticks[3].residents[actor]
		check("actual combat opportunity "+actor,true,state.language == "failed" and state.target == core.player_actor and state.cooldown > 0)
		var effects := []
		for e: Dictionary in events:
			if e.actor != actor: continue
			check("cast is in the stock library "+actor,true,e.spell in assigned.spells)
			if e.kind == "release": effects.append([e.tick,e.spell,e.spent,e.magicka])
		observations.get_or_add("paid",{})[actor] = effects
	check("two autonomous windups and one paid lethal release",[[4,"start","classic-spell-023",0,230],[4,"start","classic-spell-023",0,230],[16,"release","classic-spell-023",42,188]],events.map(func(e): return [e.tick,e.kind,e.spell,e.spent,e.magicka]))
	check("first area kills player before second payment","dead",core.snapshot().status)
	if details: check("actual health through area delivery",[45,0],[ticks[14].player_health,ticks[15].player_health])
	check("no unresolved decision",{},core.enemy_spells._decision)

func verify_pair(ticks: Array) -> void:
	var first: Dictionary = ticks[3]
	var expected := []
	for actor: String in close_pair:
		var state: Dictionary = first.residents[actor]
		check("hostile contact and shared cooldown "+actor,true,state.language == "failed" and state.target == core.player_actor and state.cooldown > 0 and not state.melee)
		var q: Dictionary = first.ai.get(actor,{}).get("queries",{})
		var choice: Dictionary = q.get("choice",{})
		check("tick 4 close candidates "+actor,[4,385,1100],[choice.get("count"),choice.get("physical"),choice.get("bound")])
		check("current book and grouped checks "+actor,[1,4,4,4,2],[q.get("books"),q.get("selections"),q.get("utility"),q.get("cost"),q.get("aim")])
		check("same decision shares touch geometry "+actor,true,q.get("touch_for_self",false) and q.get("touch_for_melee",false))
		if stage == "shaman-pair-cost":
			check("twelve paired warm preparations "+actor,true,q.has("pair") and q.pair[0].size() == 12 and q.pair[1].size() == 12)
		else: check("live timing excludes paired probes "+actor,false,q.has("pair"))
		var spell := "enemy-shield" if actor == actor_id else "enemy-shock-touch"
		expected.append([4,actor,"start",spell,0,230])
	for actor: String in close_pair:
		if stage == "shaman-pair-blocked" and actor != actor_id: continue
		expected.append([16,actor,"release","enemy-shield" if actor == actor_id else "enemy-shock-touch",5,225])
	var actual := []
	for e: Dictionary in events: actual.append([e.tick,e.actor,e.kind,e.spell,e.spent,e.magicka])
	check("same-tick autonomous starts and payments",expected,actual)
	if stage == "shaman-pair":
		var start: Dictionary = first.rules
		var release: Dictionary = ticks[15].rules
		check("prepare each effect once and share the published policy",[4,2,1,0],[start.calls,start.hits,start.reads,start.defenses])
		check("both releases reuse rules and still run live defenses",[4,4,0,2],[release.calls,release.hits,release.reads,release.defenses])
	check("live shield",true,ticks[15].buffs > 0)
	var reads: Dictionary = ticks[15].geometry
	var calls := 3 if stage == "shaman-pair-blocked" else 4
	check("prepared direct spell checks only on qualified release",0 if stage == "shaman-pair-custom" else calls,ticks[15].admission.prepared)
	check("Shield checks unchanged attributes once",1,ticks[15].stat_check.unchanged)
	check("one timed source and both release barriers for each paid spell",[1,calls],[ticks[15].stat_check.calls,ticks[15].admission.calls])
	if stage != "shaman-pair-custom":
		check("touch checks all bodies with one bounded roster and one sweep",[0,1,enabled_population_count()+1,1],[reads.full,reads.get("bounded"),reads.get("excluded"),reads.touch])
	if stage == "shaman-pair-blocked":
		check("new actor obstructs actual sweep",actor_id,reads.get("hit"))
		check("no retarget, payment or player damage",["npc_release_cancelled",230,45,45],[ticks[15].result,ticks[15].touch_mana,ticks[14].player_health,ticks[15].player_health])
		check("only Shield emits cues",[[16,"release","enemy-shield"],[16,"impact","enemy-shield"]],cues)
		check("blocked start still costs the shared interval",true,close_pair.all(func(actor): return ticks[15].residents[actor].cooldown > 0))
		return
	if stage == "shaman-pair-custom":
		check("derived provider receives both checks and fresh recipient reads",[3,7,0,2],[ticks[15].prepare_calls,reads.full,reads.narrow,reads.touch])
		verify_release_providers()
	else:
		check("touch builds only player and pair poses besides aim and recipients",[6,3+8],[reads.narrow,reads.poses])
	check("same paid Shock Touch target and damage",[core.player_actor,45,41],[reads.get("hit"),ticks[14].player_health,ticks[15].player_health])
	check("both release costs observed on tick 16",true,close_pair.all(func(actor): return ticks[15].release_usec.get(actor,0) > 0))
	check("both impacts",[[16,"release","enemy-shield"],[16,"impact","enemy-shield"],[16,"release","enemy-shock-touch"],[16,"impact","enemy-shock-touch"]],cues)
	check("no extra random choices",[8,4,5],[observations.rng["npc-tactics"].logical_count,observations.rng.combat.logical_count,observations.rng.magic.logical_count])

func verify_sequence() -> void:
	var releases := []
	var starts := []
	var expected_cues := []
	for e: Dictionary in events:
		if e.actor != actor_id: continue
		if e.kind == "start": starts.append(e.tick)
		else:
			releases.append([e.tick,e.spell,e.spent,e.magicka])
			for kind in ["release","impact"]: expected_cues.append([e.tick,kind,e.spell])
	check("release and impact cues at actual payment",expected_cues,cues)
	var ticks: Array = timing.physics
	var rng: Dictionary = observations.rng
	if stage == "shaman-independent":
		check("independent spell choices enter wind-up",[15,49,113,199,237,278],starts)
		check("paid buffs and offensive control",[
			[27,"enemy-spell-absorption",5,225],[61,"starter-invisibility-normal",5,220],
			[125,"enemy-paralysis",7,213],[211,"enemy-shock-touch",5,208],
			[249,"enemy-shock-touch",5,203],[290,"enemy-shock-touch",5,198]],releases)
		check("overlap then offensive concealment break",[0,1,2,1,1],[ticks[25].buffs,ticks[26].buffs,ticks[60].buffs,ticks[124].buffs,ticks[-1].buffs])
		check("independent intervals remain clear",true,ticks.all(func(p): return p.cooldown_ns == 0))
		check("original opportunity and payload draws",[72,84,85,11],[rng.combat.logical_count,rng["npc-tactics"].logical_count,rng["npc-tactics"].raw_count,rng.magic.logical_count])
	else:
		check("first eligible self then close opportunities",[4,203,327],starts)
		check("stock payments after shared waits",[[16,"starter-invisibility-normal",5,225],[215,"enemy-shock-touch",5,220],[339,"enemy-paralysis",7,213]],releases)
		check("concealment holds until offensive release",[0,1,1,0],[ticks[14].buffs,ticks[15].buffs,ticks[213].buffs,ticks[214].buffs])
		check("one gate and one interval per admitted stock spell",[6,15,15,5],[rng.combat.logical_count,rng["npc-tactics"].logical_count,rng["npc-tactics"].raw_count,rng.magic.logical_count])
		verify_cooldown(ticks,starts)
	if details: verify_cost(ticks)
	if DisplayServer.get_name() == "headless": verify_provider()

func verify_cooldown(ticks: Array, starts: Array) -> void:
	var previous := 0
	var clock_ok := true
	for i in ticks.size():
		var tick: Dictionary = ticks[i]
		if i+1 in starts:
			var start: Dictionary = events.filter(func(e): return e.actor == actor_id and e.tick == i+1 and e.kind == "start")[0]
			var duration: int = start.remaining_ns+tick.elapsed_ns-start.offset_ns
			clock_ok = clock_ok and previous <= start.offset_ns and start.remaining_ns == tick.cooldown_ns
			clock_ok = clock_ok and duration >= roundi(1950.0e9/980) and duration <= roundi(3450.0e9/980)
		else:
			clock_ok = clock_ok and tick.cooldown_ns == maxi(0,previous-int(tick.elapsed_ns))
		previous = tick.cooldown_ns
	check("level 1 Average shared interval starts once and counts from exact offset",true,clock_ok)

func verify_cost(ticks: Array) -> void:
	var totals := {"utility":0,"cost":0,"aim":0,"books":0,"builds":0,"selections":0,"ally":0}
	var opportunities := 0
	var waiting := 0
	for p: Dictionary in ticks:
		var actor: Dictionary = p.ai.get(actor_id,{})
		if actor.get("waiting",false): waiting += 1
		var queries: Dictionary = actor.get("queries",{})
		if queries.get("utility",0) > 0: opportunities += 1
		for key: String in totals: totals[key] += int(queries.get(key,0))
	observations.work = totals
	observations.waiting = waiting
	check("one index for the current assigned book",1,totals.builds)
	check("active fractional clocks use waiting reads",true,waiting > 150)
	if stage == "shaman-ranged":
		check("only ranged entries copied for 88 viable lanes",[88,264,264,264,88],[opportunities,totals.selections,totals.utility,totals.cost,totals.aim])
		check("no off-path ally probes",0,totals.ally)
	elif stage == "shaman-independent":
		check("all opportunities including failed rolls",72,opportunities)
		check("skip lower priorities and share identical lanes",true,totals.utility <= 234 and totals.cost <= 164 and totals.aim <= 82)
	elif stage in ["shaman-wounded","shaman-melee"]:
		check("tactical opportunities evaluated",true,opportunities > 0)
	elif stage in ["shaman","shaman-expanded","shaman-cost"]:
		check("stock work including two matched defenses per close choice",[3,79,18,18,15,5],[opportunities,totals.books,totals.selections,totals.utility,totals.cost,totals.aim])
	else:
		check("only viable categories materialize at stock opportunities",[3,84,14,14,11,3],[opportunities,totals.books,totals.selections,totals.utility,totals.cost,totals.aim])
	if DisplayServer.get_name() != "headless" and not timing.frames.is_empty():
		var first: Dictionary = timing.frames.front().pipelines
		var last: Dictionary = timing.frames.back().pipelines
		for key in ["PIPELINE_COMPILATIONS_SURFACE","PIPELINE_COMPILATIONS_SPECIALIZATION"]:
			if first.has(key): check("no new spell surface during live casts "+key,first[key],last[key])

class PoseBatch extends Node:
	func prepared_actor_queries() -> bool: return true

func verify_release_providers() -> void:
	# A replacement may support MOVE's pose batching without agreeing to
	# share a release context. Probe after timing and restore each binding.
	var replacement := PoseBatch.new()
	for placement: Node in [core.placement,core.enemies.placement]:
		var assembly: Node = placement.assembly
		placement.assembly = replacement
		var tactical: bool = core.casting.world.prepared_tactical_queries()
		var direct: bool = core.casting.direct_npc_queries(actor_id)
		placement.assembly = assembly
		check("pose-only assembly opts out of release shortcut "+str(placement.name),[true,false],[tactical,direct])
	replacement.free()
	check("restored stock geometry qualifies immediately",true,core.casting.direct_npc_queries(actor_id))
	verify_touch_bounds()
	var learned: Dictionary = core.magic.npc_selection(scope,actor_id,"enemy-shield")
	check("current learned Shield for release recheck",true,learned.ok)
	if not learned.ok: return
	var template: String = core.enemy_spells._binding(actor_id).binding.archetype
	var admission: Dictionary = core.casting._release_admission(learned.intent,template,true)
	check("same quote as ordinary release admission",true,admission.ok and admission == core.casting._release_admission(learned.intent,template,false))
	var changed: Dictionary = learned.intent.duplicate(true)
	changed.entry_revision += 1
	check("changed learned revision fails release",false,core.casting._release_admission(changed,template,true).ok)
	changed = learned.intent.duplicate(true)
	changed.settings.name = "changed"
	check("changed spell settings fail release",false,core.casting._release_admission(changed,template,true).ok)
	var timed: RefCounted = core.timed_effects
	var shield: Dictionary = timed._states.get(actor_id,{})
	var bonus := {"model":{"action":"fortify","attribute":"strength","stacking":"strongest","cap_bonus":core.actors.MAXIMUM},"power":0}
	check("cap-only source beside Shield must still fit",false,timed.fits_stats(actor_id,shield.merged({"extra":bonus})))
	var drains := {"a":{"kind":"penalty","attribute":"strength","remaining":500},"b":{"kind":"penalty","attribute":"endurance","remaining":500}}
	check("damaged attributes cannot strand a living NPC with zero capacity",false,timed.fits_stats(actor_id,shield,drains))

func verify_touch_bounds() -> void:
	# Compare the exact hit and complete exclusion list after the live course.
	var world: RefCounted = core.casting.world
	var full: Dictionary = world.context()
	check("real contact context after restoring the provider",true,full.ok)
	if not full.ok: return
	var caster: String = close_pair[1] if close_pair[0] == actor_id else close_pair[0]
	var start: Vector3 = full.poses[caster].eye
	var policy: Dictionary = core.casting.delivery_policy()
	var direction: Vector3 = (full.poses[core.player_actor].position-start).normalized()
	var end: Vector3 = start+direction*float(policy.touch_reach)
	var radius: float = policy.touch_radius
	var bounded: Dictionary = world._gather_context(null,{"caster":caster,"start":start,"end":end,"radius":radius})
	check("bounded contact view available",true,bounded.ok)
	if not bounded.ok: return
	check("same exclusions in the same order",true,full.exclude == bounded.exclude)
	var hit: Dictionary = world.sweep(full,caster,start,end,radius,true)
	check("the reference query reaches the player",core.player_actor,hit.actor)
	check("bounded sweep preserves exact actor, fraction and impact",hit,world.sweep(bounded,caster,start,end,radius,true))

	# Borrow a detached capsule as in MOVE's clearance probe. No change
	# to a live collision shape or the actor's position.
	var placement: Node = core.enemies.placement
	var state: Dictionary = placement._bodies[actor_id]
	var center: Vector3 = state.node.global_position
	var original: CollisionShape3D = state.motor._shape
	var volume := CollisionShape3D.new()
	volume.shape = placement._shape({"radius":1.0,"height":3.0})
	state.motor._shape = volume
	var tip := center+Vector3.UP*1.59
	var large: Dictionary = placement.touch_poses(scope,full.ticket,[actor_id],caster,tip,tip,0.1)
	var far := center+Vector3.UP*10.0
	var distant: Dictionary = placement.touch_poses(scope,full.ticket,[actor_id],caster,far,far,0.1)
	var stale: Dictionary = placement.touch_poses("stale",full.ticket,[actor_id],caster,far,far,0.1)
	volume.shape = null
	var missing: Dictionary = placement.touch_poses(scope,full.ticket,[actor_id],caster,far,far,0.1)
	state.motor._shape = original
	volume.free()
	check("tall mod capsule at initial overlap kept",true,large.ok and large.poses.has(actor_id) and world.capsule_fraction(tip,tip,large.poses[actor_id],0.1) == 0.0)
	check("distant capsule omitted only from exact tests",true,distant.ok and distant.poses.is_empty() and distant.exclude == [state.node.get_rid()])
	check("stale or missing distant body still rejects contact",[false,false],[stale.ok,missing.ok])

class IndividualWorld extends "res://scripts/combat/magic_contact_world.gd":
	var reads := 0
	var contacts := 0
	var replacement: RefCounted
	func context() -> Dictionary:
		reads += 1
		var ctx := super.context()
		if replacement != null:
			_shell.get_ref().core.casting.world = replacement
			replacement = null
		return ctx
	func prepare(actor: String, spell: Dictionary, aim: Dictionary, policy: Dictionary) -> Dictionary:
		contacts += 1
		return super.prepare(actor,spell,aim,policy)

class IndividualCounter extends "res://scripts/magic/countermagic.gd":
	var reads := 0
	func policy() -> Dictionary:
		reads += 1
		return super.policy()

class IndividualSouls extends "res://scripts/magic/soul_trap.gd":
	pass

func verify_provider() -> void:
	# Same current scene, no tactical draw. A derived contact provider must
	# see each spell in turn even when it supplies equivalent geometry.
	var ai: RefCounted = core.enemy_spells
	var bound: Dictionary = ai._binding(actor_id)
	var policy: Dictionary = bound.policy.duplicate(true)
	policy.order = ["self","close","ranged"]
	var grouped: Dictionary = ai._candidates(actor_id,bound.binding,policy)
	var world: RefCounted = core.casting.world
	var individual := IndividualWorld.new(shell)
	core.casting.world = individual
	var custom: Dictionary = ai._candidates(actor_id,bound.binding,policy)
	var prior_reads: int = individual.reads
	# Isolate the two participating categories from independent shots.
	policy.order = ["self","close"]
	policy.melee_cooldown = ["self","close"]
	var blocked_custom: Dictionary = ai._candidates(actor_id,bound.binding,policy,true)
	core.casting.world = world
	var blocked_grouped: Dictionary = ai._candidates(actor_id,bound.binding,policy,true)
	check("custom contact retains per-spell reads",true,prior_reads > 3)
	check("both selection paths exclude cooling categories",true,blocked_grouped.ok and blocked_custom.ok and blocked_grouped.candidates.is_empty() and blocked_custom.candidates.is_empty())
	check("same self choices and order",true,grouped.ok and custom.ok and grouped.candidates.size() > 1 and grouped.candidates == custom.candidates)
	if not grouped.ok or grouped.candidates.is_empty(): return
	var counter: RefCounted = core.health_effects.counter
	var replacement := IndividualCounter.new(core.health_effects)
	core.health_effects.counter = replacement
	var quoted: Dictionary = core.casting.npc_affordable(grouped.candidates[0].selection,bound.binding.archetype)
	check("custom counter retains individual compatibility callback",true,not ai._can_group(core) and quoted.ok and quoted.allowed and replacement.reads == 1)
	core.health_effects.counter = counter
	var souls: RefCounted = core.object_spells.souls
	core.object_spells.souls = IndividualSouls.new(core.object_spells)
	check("custom soul utility requires individual reads",false,ai._can_group(core))
	core.object_spells.souls = souls
	var changed: Dictionary = grouped.candidates[0].selection.duplicate(true)
	changed.entry_revision += 1
	check("stale grouped entry cannot qualify",false,core.casting.grouped_npc_affordable(changed,bound.binding.archetype,{}).get("allowed",true))
	var edited: Dictionary = grouped.candidates[0].selection.duplicate(true)
	edited.settings.effects[0].variant = "edited-review-variant"
	check("modified settings reject before quoting","stale_selection",core.magic.validate_npc_prospect(edited).get("kind"))
	check("detached edits leave the learned spell current",true,core.magic.validate_npc_prospect(grouped.candidates[0].selection).ok)
	check("stale learned entry cannot qualify",false,core.casting.npc_affordable(changed,bound.binding.archetype).get("allowed",true))
	check("missing learned source fails closed","missing_entry",core.magic.npc_selections(scope,actor_id,["missing-review-spell"]).get("kind",""))
	# Compare the whole close choice with a derived provider. Its ordinary
	# per-candidate callbacks may change geometry, so never export its poses.
	var prepared := {}
	var close: Dictionary = ai._candidates(actor_id,bound.binding,bound.policy,false,prepared)
	core.casting.world = individual
	var unshared := {}
	var separate: Dictionary = ai._candidates(actor_id,bound.binding,bound.policy,false,unshared)
	core.casting.world = world
	check("close preparation retains exact custom choices",true,close.ok and close.candidates.any(func(c): return c.category == "close") and close == separate)
	check("only stock close decision retains local poses",true,prepared.has("touch") and unshared.is_empty())
	if stage == "shaman" and close.ok and not close.candidates.is_empty():
		var next_world := IndividualWorld.new(shell)
		individual.replacement = next_world
		core.casting.world = individual
		var aim: Dictionary = ai._aim(actor_id,core.player_actor,"close",close.candidates[0].selection.settings,bound.policy)
		core.casting.world = world
		check("custom pose callback rebinds contact before the sweep",true,aim.ok and aim.eligible and next_world.contacts == 1)
	check("individual and grouped queries consume no RNG",observations.rng,core.randomness.snapshot().sources)
	if stage == "shaman": preload("res://tests/ph_shaman_mod.gd").verify_reserve(self,bound)
	preload("res://tests/ph_shaman_mod.gd").verify_index(self, bound.binding.spells)

extends "res://tests/ph_population_type_cases.gd"
## Real original source 112, real giant stair, stock input/contact/custody.
## A strong existing review outfit controls survival; enemy definitions stay stock.
var ready_events := []
var impact_capture := false
var death_sounds_primed := false
var other_sound_actor := ""
class StairRoutes extends "res://tests/ph_movement_cases.gd":
	func aim_at(point: Vector3) -> void: aim(point)
func before_population_prepare(_fixture: Dictionary) -> bool:
	# Controlled review weapon isolates first positive physical intake; source
	# skeleton stats, health, body, placement and actual COMBAT stay unchanged.
	var weapon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e: Dictionary): return e.id == "dfu-item-122")[0].value
	weapon.material_accuracy.steel = 200
	write(host.controller.mods.root.path_join("Overrides/stair-death-weapon.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"dfu-item-122","value":{"range":[100,100],"material_accuracy":weapon.material_accuracy}}]}))
	return true
func population_entry_label() -> String: return "Survey: Upper central hall"
func population_gameplay() -> void:
	await preload("res://tests/enemy_slice_feedback_cases.gd").new().run(self)
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	await equip_population_armor(); await equip_population_weapon("dfu-item-122")
	var scope: String = core.snapshot().session
	review_actor = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.identity.record == "record-00112")[0].actor
	routes = StairRoutes.new(); routes.host = host; routes.shell = shell; routes.core = core; routes.sandbox = sandbox
	observations.stair_routes = []
	# The maintained source traversal uses 0.2m sampling for these 0.4m treads.
	# Separate real waypoints also keep the independent floor search bounded.
	for destination: Vector3 in [Vector3(39,26.52,-40),Vector3(38.8,26.52,-25.6),Vector3(32,20.12,-28)]:
		var path: Array = routes.plan(destination,0.4,0.2)
		observations.stair_routes.append(routes.observations.route_plan.duplicate(true))
		check("real player route reaches stair waypoint "+str(destination),true,not path.is_empty())
		if path.is_empty(): return
		check("stock player walks stair waypoint "+str(destination),true,await walk_population_path(path))
	var voice: RefCounted = shell.combat_feedback.preferences
	voice.select(voice.VOICES,true)
	core.corpses.faults.before_ready = true
	var on_ready := func(fact: Dictionary):
		if fact.actor != review_actor: return
		var id: String = "remains:"+fact.corpse
		var active: Dictionary = shell.local_audio.voices.get(id,{})
		ready_events.append({"actor":fact.actor,"placement":fact.placement,"audible":not active.is_empty(),"point":active.get("point"),"profile":active.get("profile"),"serial":active.get("serial")})
	core.corpses.remains_ready.connect(on_ready)
	var on_dead := func(fact: Dictionary):
		if fact.actor != review_actor: return
		check("real confirmed death interrupts seeded creature sounds",true,death_sounds_primed and not shell.local_audio.voices.has("creature:"+review_actor+":bark") and not shell.local_audio.voices.has("creature:"+review_actor+":attack"))
		check("real confirmed death interrupts active pain voice",false,shell.local_audio.voices.has("death-pain-probe"))
		check("defeated actor leaves no tracked voice delivery",true,shell.combat_feedback._voices.all(func(v: Dictionary): return v.get("actor","") != review_actor))
		check("death leaves another living actor sound intact",true,shell.local_audio.voices.has("creature:"+other_sound_actor+":bark"))
		shell.local_audio.stop_source("creature:"+other_sound_actor+":bark")
		voice.select(voice.VOICES,false)
	core.enemies.actor_defeated.connect(on_dead)
	var contact := func(e: Dictionary):
		if e.target == review_actor or e.actor == review_actor:
			if not observations.has("stair_contacts"): observations.stair_contacts = []
			observations.stair_contacts.append(e.duplicate(true))
			if e.target == review_actor and e.component.actual_loss > 0:
				var cue: Dictionary = shell.combat_feedback._blood.back()
				check("actual skeletal physical injury selects bones",2,int(cue.profile.record))
				cue.node.texture.get_image().save_png(sandbox.path_join("actual-skeletal-impact-frame.png"))
				impact_capture = true
	core.physical.component_settled.connect(contact)
	for attempt in 100:
		if core.enemies._defeated.has(review_actor) or core.snapshot().status == "dead" or not core.gates.simulation(): break
		for step in 10: await kite_step()
		face_enemy(review_actor)
		if not death_sounds_primed:
			var point: Vector3 = core.enemies.placement.projection(scope,review_actor).position
			for kind: String in ["bark","attack"]:
				check("controlled voice starts before actual source kill "+kind,true,shell.local_audio.play(scope,"creature:"+review_actor+":"+kind,161,"creature-voice",point,Callable(),true,1.0,false,8).ok)
			shell.combat_feedback._sound("death-pain-probe",390,8,false,true,point,"creature-voice",review_actor)
			check("controlled pain voice is active before source death",true,shell.local_audio.voices.has("death-pain-probe"))
			if shell.local_audio.voices.has("death-pain-probe"):
				# Controlled loop guarantees the voice remains live until the real
				# terminal event. Gameplay/death is still ordinary COMBAT/CHAR.
				var stream: AudioStreamWAV = shell.local_audio.voices["death-pain-probe"].node.stream
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD; stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
			other_sound_actor = core.enemies.sensory_roster(scope).filter(func(id: String): return id != review_actor)[0]
			var other: Vector3 = core.enemies.placement.projection(scope,other_sound_actor).position
			check("other live actor sound is active for isolation check",true,shell.local_audio.play(scope,"creature:"+other_sound_actor+":bark",161,"creature-voice",other,Callable(),true,1.0,false,8).ok)
			death_sounds_primed = true
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true
		host.get_viewport().push_input(event); await kite_step(false)
		var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(0,160)
		host.get_viewport().push_input(gesture); await kite_step(false)
		event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
		for step in 22: await kite_step()
		write(sandbox.path_join("stair-death-progress.json"),JSON.stringify({"attempt":attempt,"player":str(shell.placement.snapshot().position),"enemy":str(core.enemies.placement.projection(scope,review_actor)),"ready":core.snapshot().ready,"simulation":core.gates.simulation()}))
	for code: Key in [KEY_W,KEY_S,KEY_A,KEY_D]: key(code,false)
	core.physical.component_settled.disconnect(contact)
	core.enemies.actor_defeated.disconnect(on_dead)
	check("actual physical contact defeats source stair skeleton",true,core.enemies._defeated.has(review_actor))
	if not core.enemies._defeated.has(review_actor): core.corpses.remains_ready.disconnect(on_ready); return
	await tick(2)
	var pending: Dictionary = core.corpses.projection(scope,review_actor)
	check("pending remains cannot retain a creature cue scheduler",false,shell.enemy_visuals.instances.get(review_actor,{}).has("audio"))
	check("controlled before-ready failure emits no body fall",0,ready_events.size())
	check("pending corpse retains supported giant stair identity","record-00378",pending.placement.support.record.record)
	check("source death lies above giant stair bottom",true,pending.placement.position[1] > 13)
	core.corpses.faults.clear(); shell.pause(); shell.render(); select_control("Retry remains preparation")
	shell.render(); select_control("Resume")
	await frames(2)
	var corpse: Dictionary = core.corpses.projection(scope,review_actor)
	check("stock remains retry completes real source death",true,corpse.ready)
	check("one actual readiness transition",1,ready_events.size())
	if not ready_events.is_empty():
		check("Voices Off does not suppress body fall",true,ready_events[0].audible)
		check("body fall uses actual corpse point",Vector3(corpse.placement.position[0],corpse.placement.position[1],corpse.placement.position[2]),ready_events[0].point)
	var fall_id: String = "remains:"+corpse.corpse
	check("body fall is active for scoped pause observation",true,shell.local_audio.voices.has(fall_id))
	if shell.local_audio.voices.has(fall_id):
		var fall: Dictionary = shell.local_audio.voices[fall_id]
		var elapsed: float = fall.elapsed
		var hold: int = core.gates.acquire("body-fall-pause",scope,["simulation","input"])
		shell.local_audio.advance(0.2)
		check("pause freezes actual body fall",elapsed,fall.elapsed)
		check("pause suspends body fall stream",true,fall.node.stream_paused)
		core.gates.release(hold,"body-fall-pause"); shell.local_audio.advance(0)
		check("resume releases body fall stream",false,fall.node.stream_paused)
	core.corpses.resume(scope,review_actor); core.corpses.retry_preparations(scope)
	check("ready retries cannot emit another fall",1,ready_events.size())
	check("native retains current death, no continuation trees",[{}, {}, {}, {}],[corpse.cleanup,corpse.transfers,corpse.requests,corpse.work])
	core.corpses.remains_ready.disconnect(on_ready)
	voice.select(voice.VOICES,true)
	observations.stair_remains = encode_evidence(corpse)
	observations.body_fall = encode_evidence(ready_events)
	if DisplayServer.get_name() != "headless": await population_corpse_previews("stair-skeleton")
	await save_branch("stair-skeleton")
	var state: Dictionary = branches[-1].state.corpse.payload.duplicate(true)
	state.deaths[review_actor].source.pose.shape.height += 1
	check("native rejects forged centre-origin death height",false,core.corpses.persistence.save_validate(state).ok)
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
func encode_evidence(value: Variant) -> Variant: return preload("res://scripts/save/native_vectors.gd").encode(value)
func tick(count := 1, delta := 0.05) -> void:
	for step in count:
		await super.tick(1,delta)
		if impact_capture and DisplayServer.get_name() != "headless":
			impact_capture = false
			await frames(3); await RenderingServer.frame_post_draw
			host.get_viewport().get_texture().get_image().save_png(sandbox.path_join("actual-stair-impact.png"))
func population_reader() -> void:
	var seen := [0]
	var observer := func(_fact: Dictionary): seen[0] += 1
	core.corpses.remains_ready.connect(observer)
	await super.population_reader()
	core.corpses.remains_ready.disconnect(observer)
	check("native reconstruction emits no remains-ready death cue",0,seen[0])
	check("native reconstruction plays no body fall",true,shell.local_audio.voices.keys().all(func(id: String): return not id.begins_with("remains:")))

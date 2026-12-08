extends RefCounted
## Controlled AV inputs against real locked definitions/media/playback. Actual
## combat/death and native reconstruction are qualified by the source course.
func run(c: RefCounted) -> void:
	var core: RefCounted = c.core
	var shell: RefCounted = c.shell
	var scope: String = core.snapshot().session
	var view: Node3D = shell.enemy_visuals
	var feedback: Node3D = shell.combat_feedback
	var audio: Node3D = shell.local_audio
	var preferences: RefCounted = feedback.preferences
	view.synchronize(); feedback.ensure_scope(scope)
	var rng: Dictionary = core.randomness.snapshot()
	var cursor: int = feedback._after_cue
	var sequence: int = cursor
	var results := []
	var previous_listener: Camera3D = audio.listener
	var listener := Camera3D.new(); audio.add_child(listener); audio.listener = listener
	c.check("presentation target rejects stale scope","",core.sensing.presentation_target("stale",core.enemies._actors.keys()[0]))
	c.check("presentation target rejects absent registration","",core.sensing.presentation_target(scope,"absent"))
	for type: String in ["rat","bat","orc","skeleton","thief"]:
		var source: Dictionary = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.get("archetype") == "dungeon-"+type)[0]
		var actor: String = source.actor
		c.check("presentation target matches ordinary current projection "+type,core.sensing.movement_intent(scope,actor).get("target",""),core.sensing.presentation_target(scope,actor))
		var instance: Dictionary = view.instances[actor]
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,core.world._ticket)
		var clips: Dictionary = instance.profile.value.audio
		var expected: Array = {"rat":[115,116,117],"bat":[124,125,126],"orc":[136,137,138],"skeleton":[160,161,162],"thief":[-1,-1,390]}[type]
		c.check("resolved source audio "+type,expected,[int(clips.move),int(clips.bark),int(clips.attack)])
		c.check("source attack chance "+type,5 if type == "thief" else 2,int(clips.attack_chance.denominator))
		for kind: String in ["move","bark","attack"]:
			if preload("res://scripts/data/enemy_visuals.gd").silent_clip(clips[kind]): continue
			c.check("classic cue decodes "+type+":"+kind,true,audio.prepare_sound(clips[kind]).ok)
		listener.global_position = pose.position+Vector3.BACK
		instance.audio.remaining_ns = 0
		view._advance_audio(actor,instance,pose,false,50000000)
		var move_id := "creature:"+actor+":move"
		var bark_id := "creature:"+actor+":bark"
		c.check("stationary AV attract cue reaches playback "+type,type != "thief",audio.voices.has(move_id) or audio.voices.has(bark_id))
		var cue_id: String = move_id if audio.voices.has(move_id) else bark_id
		if audio.voices.has(cue_id): c.check("voice uses actual world pose "+type,pose.position,audio.voices[cue_id].point)
		preferences.select(preferences.VOICES,false)
		view._advance_audio(actor,instance,pose,true,50000000)
		c.check("Voices Off stops source voice "+type,false,audio.voices.has(move_id))
		c.check("Voices Off stops source bark "+type,false,audio.voices.has(bark_id))
		preferences.select(preferences.VOICES,true)
		var profile: Dictionary = feedback._policy.profiles[feedback._policy.models["dungeon-"+type]]
		c.check("source impact record "+type,2 if type == "skeleton" else 0,profile.blood.record)
		c.check("source parry flag "+type,type in ["orc","skeleton","thief"],not profile.parry.is_empty())
		c.check("source body-fall cue "+type,[15],profile.body_fall.map(func(clip): return int(clip)))
		for natural: bool in [false,true]:
			sequence += 1
			var operation := "av-course:"+type+":"+str(natural)
			var e := {"session":scope,"operation":operation,"attack":operation,"cue_sequence":sequence,"actor":core.player_actor,"target":actor,"model":"monster","model_id":"dungeon-"+type,"source":{"kind":"natural" if natural else "weapon","profile":"natural"},"point":pose.position,"component":{"id":"one","kind":"miss","actual_loss":0,"death":false}}
			feedback.present(e)
			var decision: Dictionary = feedback.decisions[JSON.stringify([operation,"one",actor])]
			c.check("armed/natural source miss choice "+operation,true,decision.sound in (profile.parry if not natural and not profile.parry.is_empty() else feedback._policy.swing_sources.natural))
			results.append(decision.duplicate(true)); feedback.release_operation(operation)
	audio.listener = previous_listener; listener.free()
	# NPC missing the player must use the source miss rather than a generic
	# humanoid defender parry. This is a controlled settled AV input, not damage.
	sequence += 1
	var event := {"session":scope,"operation":"av-player-miss","attack":"av-player-miss","cue_sequence":sequence,"actor":"enemy","target":core.player_actor,"model":"humanoid","point":shell.placement.snapshot().position,"source":{"kind":"weapon","profile":"natural"},"component":{"id":"one","kind":"miss","actual_loss":0,"death":false}}
	feedback.present(event)
	c.check("NPC miss on player uses swing",true,feedback.decisions[JSON.stringify([event.operation,"one",core.player_actor])].sound in feedback._policy.swing_sources.natural)
	feedback.release_operation(event.operation); feedback._after_cue = cursor
	# Non-blood skeletal fragments remain visible under the actual Blood owner
	# preference. Red blood uses the same renderer and is suppressed.
	var point: Vector3 = core.enemies.placement.projection(scope,"enemy-11").position
	var bones: Dictionary = feedback._policy.profiles["dungeon-skeleton"].blood
	preferences.select(preferences.BLOOD,false)
	feedback._spawn_blood("bone-accessibility",bones,point)
	feedback._spawn_blood("blood-accessibility",feedback._policy.profiles["dungeon-rat"].blood,point)
	await c.frames(3)
	c.check("Blood Off preserves skeletal fragments",true,feedback._blood[-2].node.visible)
	c.check("Blood Off suppresses red impact",false,feedback._blood[-1].node.visible)
	preferences.select(preferences.BLOOD,true)
	c.check("AV choices cannot consume gameplay RNG",rng,core.randomness.snapshot())
	c.observations.slice_feedback = results

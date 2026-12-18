extends "res://tests/ph_population_cases.gd"
## Bounded installed/captured-loose publication and actual AV consumers.
var review_root := ""
func patch(path: String, domain: String, entries: Array, resource := "catalog") -> void:
	write(path,JSON.stringify({"domain":domain,"path":resource,"operation":"patch","entries":entries}))
func before_population_prepare(fixture: Dictionary) -> bool:
	# Controlled launch configuration keeps ordinary Optional Setup open while
	# testing candidates. Published definitions are deliberately restart-locked.
	host.controller.settings.effective["startup/show_setup"] = true
	review_root = host.controller.mods.root.path_join("Mods/FeedbackReview")
	var package := manifest("feedback.review")
	package.capabilities = ["data.enemy-visuals-v1","data.combat-feedback-v1","data.corpse-preparation-v1","data.media-v1"]
	package.content = ["media.json","voice.json","feedback.json","corpse.json"]
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/m2_feedback.json")).entries[0].value
	policy.profiles["dungeon-skeleton"].body_fall = [16]
	policy.profiles["dungeon-skeleton"].blood.record = 1
	patch(review_root.path_join("feedback.json"),"av.combat-feedback",[{"id":"stock","value":{"profiles":policy.profiles}}],"profiles")
	patch(review_root.path_join("voice.json"),"av.enemy-visuals",[{"id":"classic-15-male","value":{"audio":{"profile":"creature-voice","move":115,"bark":116,"attack":117,"move_ns":2000000000,"attack_chance":{"numerator":1,"denominator":1},"attract":{"delay_seconds":[2,4],"radius_metres":12,"move_chance":{"numerator":0,"denominator":1}}}}}])
	patch(review_root.path_join("corpse.json"),"combat.corpses",[{"id":"dungeon-skeleton","value":{"origin":"sole","drop":2}}],"profiles")
	var image := Image.create(6,6,false,Image.FORMAT_RGBA8); image.fill(Color.GOLD); image.save_png(review_root.path_join("fragments.png"))
	var file := FileAccess.open(review_root.path_join("fall.wav.bytes"),FileAccess.WRITE); file.store_buffer(FileAccess.get_file_as_bytes("res://content/media/verification/pcm-16-1-22050.wav.bytes")); file.close()
	write(review_root.path_join("media.json"),JSON.stringify({"domain":"media.assets","path":"exports","operation":"add","entries":[{"id":"fall","value":{"schema":"media-declarations-v1","kind":"export","type":"audio","file":"fall.wav.bytes","profile":"pcm-wav-v1"}},{"id":"fragments","value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"fragments.png","profile":"png-v1"}}]}))
	write(review_root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan(); host.controller.mods.edit("feedback.review","toggle")
	check("feedback review installed profile saves",true,host.controller.mods.save_profile().ok)
	var fall := {"provider":"feedback.review","key":"fall"}
	policy.profiles["dungeon-skeleton"].body_fall = [fall]
	policy.profiles["dungeon-skeleton"].blood.images = [{"provider":"feedback.review","key":"fragments"}]
	policy.profiles["dungeon-skeleton"].parry = [428]
	var loose: String = host.controller.mods.root.path_join("Overrides/feedback-review.json")
	patch(loose,"av.combat-feedback",[{"id":"stock","value":{"profiles":policy.profiles}}],"profiles")
	patch(host.controller.mods.root.path_join("Overrides/voice-review.json"),"av.enemy-visuals",[{"id":"classic-15-male","value":{"audio":{"profile":"creature-voice","move":fall,"bark":-1,"attack":162,"move_ns":1000000000,"attack_chance":{"numerator":0,"denominator":1},"attract":{"delay_seconds":[1,2],"radius_metres":8,"move_chance":{"numerator":1,"denominator":1}}}}}])
	patch(host.controller.mods.root.path_join("Overrides/corpse-review.json"),"combat.corpses",[{"id":"dungeon-skeleton","value":{"origin":"actor-centre","drop":12}}],"profiles")
	host.controller.mods.rescan()
	host.controller.select_folder(fixture.classic_source)
	check("complete installed and loose feedback closure publishes",true,host.controller.prepared_content.ok)
	var before: String = JSON.stringify(host.controller.providers.definitions.query("av.combat-feedback","profiles","stock").get("record",{}).get("value",{})).sha256_text()
	var invalid: Dictionary = policy.profiles.duplicate(true)
	# Loose bytes are intentionally captured at initial intake. Change the
	# installed export declaration to invalidate that captured body's reference.
	var media_path := review_root.path_join("media.json")
	var original_media := FileAccess.get_file_as_string(media_path)
	var media: Dictionary = JSON.parse_string(original_media)
	media.entries = media.entries.filter(func(e: Dictionary): return e.id != "fall")
	write(media_path,JSON.stringify(media))
	host.controller.mods.rescan(); host.controller.check_content()
	check("unresolved body-fall export rejects actual publication",false,host.controller.prepared_content.ok)
	check("rejected feedback closure cannot reserve publication",false,host.controller.providers.definitions.check_commit(int(host.controller.prepared_content.get("ticket",-1)),host.controller.mods).ok)
	check("rejected feedback closure leaves publication unchanged",before,JSON.stringify(host.controller.providers.definitions.query("av.combat-feedback","profiles","stock").get("record",{}).get("value",{})).sha256_text())
	check("rejected feedback closure constructs no actors",0,core.enemies._actors.size())
	write(media_path,original_media)
	host.controller.mods.rescan(); host.controller.check_content()
	check("valid feedback publication recovers atomically",true,host.controller.prepared_content.ok)
	var data := preload("res://scripts/data/combat_feedback.gd").new()
	var complete: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/feedback.json")).entries[0].value
	complete.profiles = invalid; complete.profiles["dungeon-skeleton"].body_fall = [-1]
	check("body fall rejects negative sound ordinal",true,not data.validate_record("stock",complete).is_empty())
	var corpse: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/m2_corpses.json")).entries.filter(func(e: Dictionary): return e.id == "dungeon-skeleton")[0].value
	corpse.origin = "invented"
	check("unknown remains origin rejects",true,not preload("res://scripts/data/corpses.gd").new().validate_record("dungeon-skeleton",corpse).is_empty())
	return true
func population_gameplay() -> void:
	var scope: String = core.snapshot().session
	var actor: String = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.archetype == "dungeon-skeleton")[0].actor
	var view: Node3D = shell.enemy_visuals
	view.synchronize()
	var instance: Dictionary = view.instances[actor]
	var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,core.world._ticket)
	var fall := {"provider":"feedback.review","key":"fall"}
	check("captured loose visual move wins installed mapping",fall,instance.profile.value.audio.move)
	check("explicit absent bark remains absent",-1,int(instance.profile.value.audio.bark))
	check("loose attack chance overrides installed always-on",0,int(instance.profile.value.audio.attack_chance.numerator))
	check("loose attract range overrides installed",8,int(instance.profile.value.audio.attract.radius_metres))
	var bad_visual: Dictionary = instance.profile.value.duplicate(true); bad_visual.audio.attack_chance.denominator = 0
	check("zero cosmetic chance denominator rejects",true,not preload("res://scripts/data/enemy_visuals.gd").new().validate_record("classic-15-male",bad_visual).is_empty())
	bad_visual = instance.profile.value.duplicate(true); bad_visual.audio.attract.delay_seconds = [9,3]
	check("reversed attract interval rejects",true,not preload("res://scripts/data/enemy_visuals.gd").new().validate_record("classic-15-male",bad_visual).is_empty())
	var feedback: Node3D = shell.combat_feedback
	feedback.ensure_scope(scope)
	var profile: Dictionary = feedback._policy.profiles["dungeon-skeleton"]
	var frames: Array = feedback._blood_frames.get(feedback._blood_key(profile.blood),[])
	check("prepared loose fragment export before contact",true,frames.size() == 1 and frames[0].get_width() == 6)
	if frames.is_empty(): return
	check("captured loose fall wins installed clip",fall,profile.body_fall[0])
	check("loose fall sound prepared before contact",true,shell.local_audio._clips.has(JSON.stringify(profile.body_fall[0])))
	check("captured loose parry list wins stock",[428],profile.parry.map(func(clip): return int(clip)))
	var corpse: Dictionary = core.items.definitions.query("combat.corpses","profiles","dungeon-skeleton").record.value
	check("captured loose origin wins installed sole","actor-centre",corpse.origin)
	check("captured loose drop wins installed two metres",12,int(corpse.drop))
	var rng: Dictionary = core.randomness.snapshot()
	instance.audio.remaining_ns = 0
	var prior_listener: Camera3D = shell.local_audio.listener
	var listener := Camera3D.new(); shell.local_audio.add_child(listener); listener.global_position = pose.position+Vector3.BACK; shell.local_audio.listener = listener
	view._advance_audio(actor,instance,pose,true,50000000)
	var source := "creature:"+actor+":move"
	if shell.local_audio.voices.has(source):
		var voice: Dictionary = shell.local_audio.voices[source]
		check("positional mod stream started",true,voice.node is AudioStreamPlayer3D and voice.started and voice.node.playing and voice.point == pose.position)
		check("zero chance and timed bark skip edge inputs",[false,false],[instance.audio.needs.attack,instance.audio.needs.target])
		var prefs: RefCounted = shell.local_audio.providers.local_audio_preferences
		for key: String in ["audio/mute","audio/effects_percent"]:
			var prior: Variant = prefs.value(key)
			prefs.select(key,true if key == "audio/mute" else 0.0)
			shell.local_audio.advance(0)
			var remaining: int = instance.audio.remaining_ns
			view._advance_audio(actor,instance,pose,false,1000000)
			check("muted playback retains eligible time "+key,[0.0,remaining-1000000],[voice.effective_gain,instance.audio.remaining_ns])
			prefs.select(key,prior)
			shell.local_audio.advance(0)
			check("restored gain "+key,true,voice.effective_gain > 0.0)
	shell.local_audio.listener = prior_listener; listener.free()
	check("mod voice export reaches real playback",true,shell.local_audio.voices.has("creature:"+actor+":move"))
	feedback._spawn_blood("mod-bone-fragments",profile.blood,pose.position)
	check("mod fragment export reaches actual sprite",6,feedback._blood.back().node.texture.get_width())
	check("first fragment uses prepared texture",true,is_same(frames[0],feedback._blood.back().node.texture))
	feedback._sound("mod-body-fall",profile.body_fall[0],2,false,false,pose.position,"world-impact")
	check("mod fall export reaches real effects playback",true,shell.local_audio.voices.has("mod-body-fall"))
	# Controlled notification at the AV boundary only. No gameplay death
	# or remains publication is fabricated in the live population.
	var other: String = view.instances.keys().filter(func(id): return id != actor)[0]
	var other_source := "creature:"+other+":bark"
	check("second living source",true,shell.local_audio.play(scope,other_source,161,"creature-voice",pose.position).ok)
	view._silence_defeated({"session":scope,"actor":actor})
	check("pending defeat drops scheduler and stops only this actor",[false,false,true,true],[instance.has("audio"),shell.local_audio.voices.has(source),shell.local_audio.voices.has(other_source),shell.local_audio.voices.has("mod-body-fall")])
	check("mod AV consumption leaves gameplay RNG",rng,core.randomness.snapshot())
	observations.resolved_feedback = profile
	observations.resolved_voice = instance.profile.value.audio
	observations.resolved_corpse = corpse

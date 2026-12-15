extends "res://tests/ph_human_combat_cases.gd"
## Force an ordinary Orc slot to the real Shaman archetype. Fixed positions,
## cosmetic seed and lethal player damage keep the live cue course short.
var falls := []

func before_population_prepare(_fixture: Dictionary) -> bool:
	var root: String = host.controller.mods.root.path_join("Overrides")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	var slot: Dictionary = data.population.sources.filter(func(s): return s.selection.get("id") == "dungeon-orc").front()
	slot.selection.id = "dungeon-orc-shaman"
	write(root.path_join("voice-cast.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":data}}]}))
	var weapon: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e): return e.id == "dfu-item-122")[0].value
	weapon.material_accuracy.steel = 200
	write(root.path_join("voice-weapon.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"dfu-item-122","value":{"range":[100,100],"material_accuracy":weapon.material_accuracy}}]}))
	return true

func _fall(fact: Dictionary) -> void:
	var voice: Dictionary = shell.combat_feedback.playback.voices.get("remains:"+fact.corpse,{})
	falls.append([fact.actor,voice.get("started",false),voice.get("menu_playback",false)])

func idle(actor: String, sounds: Array) -> void:
	var view: Node = shell.enemy_visuals
	var instance: Dictionary = view.instances[actor]
	check("bound idle schedule "+actor,true,instance.has("audio"))
	if not instance.has("audio"): return
	var policy: Dictionary = instance.profile.value.audio
	check("classic idle and attack IDs "+actor,sounds,[int(policy.move),int(policy.bark),int(policy.attack)])
	var pose: Dictionary = core.enemies.placement.projection(core.snapshot().session,actor)
	view._audio_rng.seed = 483
	var seen := {}
	for i in 24:
		instance.audio.remaining_ns = 0
		view._advance_audio(actor,instance,pose,false,16666667)
		for kind: String in ["move","bark"]:
			var id := "creature:"+actor+":"+kind
			var voice: Dictionary = view.playback.voices.get(id,{})
			if voice.get("started",false):
				seen[kind] = true
				view.playback.stop_source(id)
		if seen.size() == 2: break
	check("both stationary attract clips play "+actor,true,seen.has_all(["move","bark"]))
	var remaining: int = instance.audio.remaining_ns
	check("fresh delay "+actor,true,remaining >= 3000000000 and remaining <= 9000000000)
	view._advance_audio(actor,instance,pose,false,16666667)
	check("no immediate retrigger "+actor,remaining-16666667,instance.audio.remaining_ns)

func population_gameplay() -> void:
	var placement: Node = shell.placement
	placement._actor.position = PLAYER+Vector3.UP*(placement._shape.shape.height*0.5+0.01)
	placement._state.position = placement._actor.position
	await equip_population_weapon("dfu-item-122")
	var policy: Dictionary = shell.combat_feedback._policy
	for model in ["dungeon-rat","dungeon-bat","dungeon-skeleton","dungeon-orc","dungeon-thief","dungeon-archer","dungeon-imp","dungeon-orc-shaman"]:
		var profile: Dictionary = policy.profiles.get(policy.models.get(model,""),{})
		check("fall mapped "+model,[15],profile.get("body_fall",[]).map(func(id): return int(id)))
	core.corpses.remains_ready.connect(_fall)
	for name in ["dungeon-imp","dungeon-orc-shaman","dungeon-archer"]:
		var sources: Array = core.world.population.state.sources.values().filter(func(s): return s.get("archetype") == name)
		check("real actor available "+name,true,not sources.is_empty())
		if sources.is_empty(): break
		pinned = sources.front().actor
		await tick()
		if name == "dungeon-imp": idle(pinned,[118,119,120])
		if name == "dungeon-orc-shaman": idle(pinned,[178,179,138])
		for i in 4:
			face_enemy(pinned)
			await punch()
			if core.enemies._defeated.has(pinned) or not core.gates.simulation(): break
		await tick(4)
		check("real defeat "+name,true,core.enemies._defeated.has(pinned))
		check("one live fall "+name,[[pinned,true,true]],falls.filter(func(f): return f[0] == pinned))
		pinned = ""
		if not core.gates.simulation(): break
	core.corpses.remains_ready.disconnect(_fall)
	observations.falls = falls

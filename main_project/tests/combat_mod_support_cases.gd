extends "res://tests/combat_feedback_cases.gd"
## Focused repair regression: real publication, ITEM/COMBAT/CHAR and AV consumers.
## Inherits the feedback course's explicit controlled MAGIC/WORLD provenance.
var valid_visuals := {}
func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	var patch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("zz-patch.json")))
	var player: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/player_attacks.json")).entries[0].value
	player.directions.append("up-left"); player.sectors[0] = "up-left"
	patch.entries[0].value.directions = player.directions; patch.entries[0].value.sectors = player.sectors
	write(root.path_join("zz-patch.json"),JSON.stringify(patch))
	valid_visuals = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("view-profiles.json")))
	var views: Dictionary = valid_visuals.entries[0].value
	var dagger: Dictionary = views.profiles.dagger
	var anchors := {}; var offsets := {}
	for index in preload("res://scripts/data/first_person_visuals.gd").CLASSIC_DIRECTIONS.size():
		var direction: String = preload("res://scripts/data/first_person_visuals.gd").CLASSIC_DIRECTIONS[index]
		anchors[direction] = dagger.alignment[index]; offsets[direction] = dagger.offset[index]
	dagger.directions["up-left"] = dagger.directions.up
	anchors["up-left"] = "center"; offsets["up-left"] = 0.0
	dagger.alignment = anchors; dagger.offset = offsets
	views.profiles["course-model"].clips["up-left"] = "strike"
	views.profiles["course-sprite"].sequences["up-left"] = views.profiles["course-sprite"].sequences.idle.duplicate(true)
	for hand in ["right","left"]:
		var profile: Dictionary = views.profiles["course-model"].duplicate(true)
		profile.fov = 60 if hand == "right" else 90
		views.profiles["shared-"+hand] = profile
	views.sources["dfu-item-116"] = "shared-right"; views.sources["dfu-item-117"] = "shared-left"
	var optional: Dictionary = views.profiles["course-sprite"].duplicate(true)
	optional.required = false; optional.sequences = {"idle":optional.sequences.idle}
	views.profiles["optional-unmapped"] = optional; views.sources["dfu-item-114"] = "optional-unmapped"
	var fallback: Dictionary = optional.duplicate(true); fallback.fallback = "course-sprite"
	views.profiles["optional-fallback"] = fallback; views.sources["dfu-item-118"] = "optional-fallback"
	var required: Dictionary = optional.duplicate(true); required.required = true
	views.profiles["required-unmapped"] = required; views.sources["dfu-item-119"] = "required-unmapped"
	# Malformed content is submitted through the same full publication path.
	var malformed := valid_visuals.duplicate(true)
	var broken: Dictionary = dagger.duplicate(true); broken.fallback = "scalar"
	malformed.entries[0].value.profiles = {"broken":broken,"scalar":false}
	malformed.entries[0].value.sources = {"natural":"broken"}
	write(root.path_join("view-profiles.json"),JSON.stringify(malformed))
	var physical_content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("physical.json")))
	for entry in physical_content.entries:
		if entry.id == "stock": entry.value.offense.swings["up-left"] = {"hit":0,"damage":0}
	write(root.path_join("physical.json"),JSON.stringify(physical_content))
	var additions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("phase-models.json")))
	var stock: Dictionary = physical_content.entries.filter(func(e: Dictionary): return e.id == "stock")[0].value
	for preference in ["weapon","natural"]:
		var selected := stock.duplicate(true); selected.source_preference = preference
		additions.entries.append({"id":"mod-prefer-"+preference,"value":selected})
	var natural: Dictionary = physical_content.entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	natural.components = [{"id":"first","active":true,"range":[13,13]}]
	additions.entries.append({"id":"preference-strong","value":natural})
	write(root.path_join("phase-models.json"),JSON.stringify(additions))
	var archetypes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("settlement-archetypes.json")))
	var duelist: Dictionary = archetypes.entries.filter(func(e: Dictionary): return e.id == "settlement-duelist")[0].value.duplicate(true)
	duelist.physical = "preference-strong"
	for entry in archetypes.entries:
		if entry.value.kind == "slot": entry.value.archetypes.append("settlement-preference-strong")
	archetypes.entries.append({"id":"settlement-preference-strong","value":duelist})
	write(root.path_join("settlement-archetypes.json"),JSON.stringify(archetypes))
func extra_publication_checks(controller: RefCounted, root: String) -> void:
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new(); OS.add_logger(monitor)
	var started := Time.get_ticks_usec()
	controller.check_content()
	observations.malformed_complete_composition_usec = Time.get_ticks_usec()-started
	OS.remove_logger(monitor)
	check("mod malformed visual publication rejects atomically",[false,-1],[controller.prepared_content.ok,controller.providers.definitions.content_ticket()])
	check("mod malformed visual emits no script errors",0,monitor.errors.size())
	write(root.path_join("view-profiles.json"),JSON.stringify(valid_visuals)); controller.mods.rescan()
func equip_mod_weapon(id: int, slot := "right-hand") -> Dictionary:
	var made := grant("dfu-item-"+str(id))
	if not made.ok: return made
	var equipped := execute(made.record,"equip",slot)
	for index in 8: update(1000000000)
	return equipped
func owner_checks(shell: Control, blade: Dictionary) -> void:
	await super.owner_checks(shell,blade)
	finish_attack(); clear_actors()
	var view: Control = shell_owner.first_person_visuals
	var target := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	check("mod additional direction actor constructs",true,target.ok)
	var before_health := health(target.actor)
	check("mod additional direction actual admission",true,combat.admit("up-left").ok)
	view._process(0.0)
	check("mod additional direction captured by owner","up-left",attack().direction)
	check("mod additional classic direction realizes",true,view.diagnostic.get("ok",false) and view._texture != null)
	if DisplayServer.get_name() != "headless": await capture(shell,"mod-additional-classic")
	check("mod additional direction actual settlement",true,update(1000000000).ok)
	check("mod additional direction actual CHAR loss",12,before_health-health(target.actor))
	finish_attack(); clear_actors()
	check("mod optional missing direction equips",true,equip_mod_weapon(114).ok)
	var optional_target := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	var optional_health := health(optional_target.actor)
	check("mod optional missing direction admits",true,combat.admit("up-left").ok)
	view._process(0.0)
	check("mod optional missing direction attributable","unmapped_first_person_direction",view.diagnostic.get("kind",""))
	check("mod optional missing direction omits without hold",[true,0],[view._texture == null,view._required_hold])
	check("mod optional missing direction still settles",true,update(1000000000).ok)
	check("mod optional missing direction preserves CHAR intake",4,optional_health-health(optional_target.actor))
	finish_attack(); clear_actors(); view._process(0.0)
	check("mod optional missing direction leaves idle usable",true,view.diagnostic.get("ok",false))
	finish_attack()
	check("mod optional fallback equips",true,equip_mod_weapon(118).ok)
	check("mod optional fallback admits",true,combat.admit("up-left").ok)
	view._process(0.0)
	check("mod optional fallback realizes matching sprite",[true,"sprite"],[view.diagnostic.get("ok",false),view.diagnostic.get("kind","")])
	combat.cancel("mod-fallback-finished"); finish_attack()
	check("mod required missing direction equips",true,equip_mod_weapon(119).ok)
	check("mod required missing direction admits",true,combat.admit("up-left").ok)
	view._process(0.0)
	check("mod required missing direction owns recovery",true,view._required_hold != 0)
	combat.cancel("mod-required-direction-finished"); view.retry(); view._process(0.0)
	check("mod required direction recovery preserves independent pause",[0,false],[view._required_hold,core.gates.simulation()])
	finish_attack()
	check("mod shared model right equips",true,equip_mod_weapon(116).ok)
	check("mod shared model left equips",true,equip_mod_weapon(117,"left-hand").ok)
	if combat.presentation().hand != "right": combat.request_hand()
	for index in 8: update(1000000000)
	view._process(0.0)
	var model_key: String = view._model_key
	var draws := combat_draws()
	check("mod shared model first right FOV",60.0,view._model.camera.fov)
	if DisplayServer.get_name() != "headless": await capture(shell,"mod-right-60")
	combat.request_hand()
	for index in 8: update(1000000000)
	view._process(0.0)
	check("mod shared model left FOV",90.0,view._model.camera.fov)
	check("mod shared model retains asset identity",model_key,view._model_key)
	if DisplayServer.get_name() != "headless": await capture(shell,"mod-left-90")
	check("mod additional model direction admits",true,combat.admit("up-left").ok)
	view._process(0.0)
	check("mod additional model direction realizes",[true,"animated-model"],[view.diagnostic.get("ok",false),view.diagnostic.get("kind","")])
	combat.cancel("mod-model-direction-finished"); finish_attack()
	combat.request_hand()
	for index in 8: update(1000000000)
	view._process(0.0)
	check("mod shared model returning right FOV",60.0,view._model.camera.fov)
	check("mod presentation changes preserve gameplay draws",draws,combat_draws())
	# Select immutable, normally published policies at a controlled composition
	# boundary. Each case then uses real NPC attack capture and CHAR intake.
	for scenario in [{"policy":"mod-prefer-weapon","actor":"preference-strong","source":"weapon","components":1,"loss":12},{"policy":"mod-prefer-natural","actor":"duelist","source":"natural","components":3,"loss":12},{"policy":"stock","actor":"preference-strong","source":"natural","components":1,"loss":13}]:
		clear_actors(); effects.apply("player","heal","health",1000000)
		var services: Array = controlled.bindings()
		for service in services:
			if service.has("physical_combat"): service.physical_combat.policy = scenario.policy
		check("mod source policy binds "+scenario.policy,true,physical.bind(scope,services).ok)
		var enemy := spawn(scenario.actor)
		await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
		motion_facts.source_index = 1
		var before := health("player")
		var incoming := enemy_swing(enemy.actor)
		check("mod source policy actual attack "+scenario.policy,true,incoming.ok)
		check("mod source policy selected source "+scenario.policy,scenario.source,incoming.get("settlement",{}).get("source",{}).get("kind",""))
		check("mod source policy component count "+scenario.policy,scenario.components,incoming.get("settlement",{}).get("components",[]).size())
		check("mod source policy actual CHAR loss "+scenario.policy,scenario.loss,before-health("player"))
	physical.bind(scope,controlled.bindings()); motion_facts.source_index = 0
	clear_actors(); effects.apply("player","heal","health",1000000)
func terminal(fixture: Dictionary) -> Dictionary:
	var result := super.terminal(fixture); result.fixture = "combat-mod-support-v1"; return result

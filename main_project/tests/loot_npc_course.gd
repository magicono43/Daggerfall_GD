extends "res://tests/enemy_construction_cases.gd"
## Reuse authored course preparation; execute one real NPC source, no enemy matrix.
func prepare_content(mods: RefCounted) -> void:
	publish_course(mods)
	var path: String = mods.root.path_join("Mods/NPC/slots.json")
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	slots.entries.append({"id":"loot-only","value":{"schema":EnemyData.VERSION,"kind":"loadout","quality":"fixed","equipment_layout":"none","entries":[],"loot":{"profile":"enemy-course","body":"male-human","level":1},"provenance":{"source":"project-authored loot assignment course; no universal enemy drops"}}})
	write(path,JSON.stringify(slots))
	path = mods.root.path_join("Mods/NPC/monster.json")
	var patch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	patch.entries[0].value.loadout = "loot-only"
	write(path,JSON.stringify(patch))
	mods.rescan()
	if not mods.rows().any(func(row: Dictionary): return row.id == "npc.course" and row.enabled): mods.edit("npc.course","toggle")
func exercise(shell: Control) -> Array:
	var core: SessionLifecycle = shell.session_shell.core
	core.formulas = shell.controller.providers.formulas
	var participant := Participant.new()
	_entry = participant
	core.provider = participant
	core.startup_route_changed("main_menu")
	core.request({"id":"loot-npc-session","mode":"new","origin":""})
	var scope: String = core.snapshot().session
	var captured: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("player")
	captured.skills.erase("added-skill")
	check("loot NPC real CHAR baseline",true,core.actors.fresh(scope,core.ticket(),captured,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[]).ok)
	var actor_service: Dictionary = core.actors.service_binding(scope)
	actor_service.player_actor = "player"
	participant.services = [actor_service,core.items.service_binding(),{"role":"loot-npc-requester","owner":"LOC","provider":participant,"lifetime":"session","required":true,"ready":true,"enemy_contexts":{"authored":["valid"]}}]
	core.complete_baseline(core.ticket(),{"ok":true,"services":participant.services})
	check("loot NPC real owners ready",true,core.snapshot().ready)
	var locations: Node = shell.session_shell.dungeon_assembly
	var geometry := request(locations,"packs/npc.course#course")
	geometry.area = {"kind":"exterior"}
	var assembled: Dictionary = await assemble(locations,geometry)
	check("loot NPC real LOC course",true,assembled.ok)
	if assembled.ok:
		await shell.get_tree().physics_frame
		await shell.get_tree().physics_frame
		var input := {"session":scope,"operation":"loot-spawn","context":"authored","slot":"valid","archetype":"course-monster","layout_ticket":assembled.ticket}
		var made: Dictionary = core.enemies.request(participant,input)
		check("loot NPC actual source assignment",true,made.ok)
		if made.ok:
			var projected: Dictionary = core.enemies.projection(scope,"loot-spawn")
			check("loot NPC assignment ready","ready",projected.loot.kind)
			var state: Dictionary = core.enemies._operations["loot-spawn"]
			var contents: Dictionary = core.items.collections.projection(core.enemies,{"session":scope,"context":made.actor},state.inventory)
			check("loot NPC real ITEM custody",true,contents.ok and not contents.entries.is_empty() and contents.entries.all(func(r: Dictionary): return r.custody.owner == made.actor))
			var before: Dictionary = core.randomness.snapshot()
			check("loot NPC retry retained",made,core.enemies.request(participant,input))
			check("loot NPC retry no RNG",before,core.randomness.snapshot())
	core.request({"id":"loot-npc-return","mode":"return","origin":scope})
	if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	participant.services.clear()
	_entry = null
	return checks

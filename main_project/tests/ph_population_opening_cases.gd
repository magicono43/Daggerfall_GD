extends "res://tests/ph_population_play_cases.gd"
## Ordinary unmodified opening, actual cave traversal, source rat and empty native
## remains. No player review landing or alternate armor outfit is selected.
func before_population_entry() -> void: pass
func population_entry_label() -> String: return "Explore Privateer's Hold"
func equip_population_armor() -> void: pass
func desired_population_kills() -> int: return 1
func population_target_supported(archetype: String) -> bool: return archetype == "dungeon-rat"
func population_combat_complete(defeated: Array) -> void:
	var actor: String = defeated[0]
	var corpse: Dictionary = core.corpses.projection(core.snapshot().session,actor)
	var point := Vector3(corpse.placement.position[0],corpse.placement.position[1]+0.45,corpse.placement.position[2])
	var path: Array = routes.plan(point,0.95)
	if not path.is_empty(): check("ordinary return to source remains",true,await walk_population_path(path))
	shell.interaction_targets.synchronize(); await frames(2); aim_remains(actor)
	check("ordinary ray selects empty rat remains",corpse.corpse,core.interactions.target().get("target",{}).get("id"))
	activate_edge(true); activate_edge(false); shell.render(); await tick(2)
	check("ordinary empty rat has no fabricated possessions",0,corpse_contents(actor).entries.size())
	check("ordinary empty remains reports nothing to take",true,core.interactions.last_result.get("reason","").contains("nothing to take"))
	check("empty source remains does not open a loot pane",false,shell.inventory_view.active())
	await save_branch("opening-rat-empty")
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())

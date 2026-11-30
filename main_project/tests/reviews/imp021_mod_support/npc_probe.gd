extends "res://tests/reviews/imp021_mod_support/cases.gd"
func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("review-interactions.json")))
	p.entries.append({"id":"npc-visible","value":{"modes":{"steal":"unavailable","grab":"inspect","info":"describe","talk":"unavailable"}}})
	write(root.path_join("review-interactions.json"),JSON.stringify(p))
func extra_publication_checks(controller: RefCounted, root: String) -> void:
	super.extra_publication_checks(controller,root)
	check("NPC unsupported mapping rejected before publication",false,controller.continue_to_menu("run").ok)
	check("NPC invalid mapping publishes nothing",-1,controller.providers.definitions.content_ticket())
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("review-interactions.json")))
	for entry: Dictionary in p.entries:
		if entry.id == "npc-visible": entry.value.modes.grab = "unavailable"
	write(root.path_join("review-interactions.json"),JSON.stringify(p)); controller.mods.rescan()
func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	physical = core.physical; core.enemies.placement.assembly = contact_course
	check("NPC probe player bound",true,shell_owner.bind_inventory(controlled,view_context()).ok)
	check("NPC probe safe mapping publishes","unavailable",core.interactions.policy("npc-visible").record.value.modes.grab)
	var source := spawn()
	check("NPC probe source spawned",true,source.ok)
	if not source.ok: return terminal(fixture)
	await settle_frames(shell)
	var body: Node3D = core.enemies.placement._bodies[source.actor].node
	var point: Vector3 = body.global_position+Vector3.UP*0.4
	var direction: Vector3 = (point-shell_owner.view_camera.global_position).normalized()
	shell_owner.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})
	check("NPC probe ray resolves live NPC","npc",core.interactions.target().get("target",{}).get("category"))
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var actual: Variant = core.interactions.call("activate")
	var opener: Dictionary = core.interactions._open({"target":{"category":"npc"}})
	OS.remove_logger(monitor)
	observations.npc_activation = {"result":actual,"errors":monitor.errors.duplicate(true)}
	check("NPC unsupported mapping rejects without script error",[],monitor.errors)
	check("NPC unsupported mapping blocks","blocked",actual.get("kind","") if actual is Dictionary else "no-result")
	check("NPC cannot enter container opener","blocked",opener.kind)
	var result := terminal(fixture); result.fixture = "imp021-mod-support-npc-probe-v1"
	return result

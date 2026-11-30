extends "res://tests/world_retrieval_cases.gd"
## Independent review inputs; production code and maintained suites are untouched.
func extra_publication_checks(controller: RefCounted, root: String) -> void:
	var paths := ["review-interactions.json","review-corpses.json","loot.json"]
	var originals := {}
	for path in paths: originals[path] = FileAccess.get_file_as_string(root.path_join(path))
	var bad: Dictionary = JSON.parse_string(originals[paths[0]])
	bad.entries.append({"id":"npc-visible","value":{"reach":{"ordinary":99,"corpse":1,"npc":1}}})
	write(root.path_join(paths[0]),JSON.stringify(bad))
	bad = JSON.parse_string(originals[paths[1]]); bad.entries[0].value.interaction = "review-absent"
	write(root.path_join(paths[1]),JSON.stringify(bad))
	bad = JSON.parse_string(originals[paths[2]])
	for e: Dictionary in bad.entries:
		if e.id == "weapon-pool": e.value.provider = "arbitrary.script"
	write(root.path_join(paths[2]),JSON.stringify(bad))
	controller.mods.rescan()
	var rejected: Dictionary = controller.continue_to_menu("run")
	check("review invalid definitions block menu",false,rejected.ok)
	check("review invalid candidate publishes nothing",-1,controller.providers.definitions.content_ticket())
	check("review failed candidate cannot query",false,controller.providers.definitions.query("combat.corpses","profiles","review-remains").ok)
	observations.invalid_publication = {"ok":rejected.ok,"kind":rejected.get("kind",""),"issues":rejected.get("issues",[]).map(func(issue: Dictionary): return {"kind":issue.get("kind",""),"reason":issue.get("reason",""),"source":issue.get("source","")})}
	for path in paths: write(root.path_join(path),originals[path])
	controller.mods.rescan()
func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	var interaction: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/interactions.json"))
	interaction.operation = "patch"
	interaction.entries = [{"id":"ordinary","value":{"reach":{"ordinary":0.1,"corpse":0.1,"npc":0.1},"description":{"ordinary":"Review package container","corpse":"Review package remains","npc":"Review package NPC"},"mode_labels":{"steal":"Review Steal","grab":"Review Grab","info":"Review Info","talk":"Review Talk"},"feedback":{"unavailable":"Review unavailable","far":"Review far","empty":"Review empty","stale":"Review stale","full":"Review full","partial":"Review partial {quantity}/{remainder}","taken":"Review taken {quantity}"}}}]
	write(root.path_join("review-interactions.json"),JSON.stringify(interaction))
	write(controller.mods.root.path_join("Overrides/review-interactions.json"),JSON.stringify({"domain":"move.interactions","path":"profiles","operation":"patch","entries":[{"id":"ordinary","value":{"reach":{"ordinary":3.2,"corpse":3.75,"npc":6.4},"description":{"ordinary":"Review loose container","corpse":"Review loose remains","npc":"Review loose NPC"}}}]}))
	var corpse_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/corpses.json")).entries[0].value
	corpse_policy.radius = 0.3; corpse_policy.height = 0.12; corpse_policy.art = "corpse-rat"
	write(root.path_join("review-corpses.json"),JSON.stringify({"domain":"combat.corpses","path":"profiles","operation":"add","entries":[{"id":"review-remains","value":corpse_policy}]}))
	var npc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("settlement-archetypes.json")))
	for e: Dictionary in npc.entries:
		if e.id == "settlement-ordinary": e.value.corpse = "review-remains"
	npc.entries.reverse()
	write(root.path_join("settlement-archetypes.json"),JSON.stringify(npc))
	var loot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("loot.json")))
	for e: Dictionary in loot.entries:
		if e.id == "enemy-table": e.value.chances.WP = 0
		if e.id == "enemy-course": e.value.stages = [{"id":"review-clothes","mode":"guaranteed","chance":100,"count":2,"pool":"clothes-pool","provenance":{"source":"review: visibly different authored stage"}}]
	loot.entries.reverse(); write(root.path_join("loot.json"),JSON.stringify(loot))
	var manifest_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	manifest_data.content.append_array(["review-interactions.json","review-corpses.json"])
	write(root.path_join("mod.json"),JSON.stringify(manifest_data))
func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	physical = core.physical; core.enemies.placement.assembly = contact_course
	check("review stock player binding",true,shell_owner.bind_inventory(controlled,view_context()).ok)
	var registry: RefCounted = core.items.definitions
	var p: Dictionary = registry.query("move.interactions","profiles","ordinary").record
	check("review package labels published","Review Grab",core.interactions.mode_label())
	check("review loose wins reach",3.75,p.value.reach.corpse)
	check("review package label attribution","player.course",p.fields.mode_labels.provider)
	check("review loose reach attribution","@loose",p.fields.reach.provider)
	var locked: Dictionary = shell.controller.mods.rescan()
	check("review runtime rescan locked",false,locked.ok)
	write(shell.controller.mods.root.path_join("Overrides/review-interactions.json"),"invalid edited loose bytes")
	check("review locked loose edit does not change read",p,registry.query("move.interactions","profiles","ordinary").record)
	var source := spawn()
	check("review modded NPC spawned",true,source.ok)
	if not source.ok: return terminal(fixture)
	# Real lethal input uses the inherited owner course, without its broad cases.
	var blade := grant("dfu-item-113")
	combat.request_ready(); execute(blade.record,"equip","right-hand")
	for index in 3: update(1000000000)
	await kill_by_swing(shell,source.actor)
	var s := corpse(source.actor)
	check("review custom corpse ready",true,s.get("ready",false))
	if not s.get("ready",false): return terminal(fixture)
	check("review stable explicit corpse identity","review-remains",s.source.policy)
	check("review corpse dimensions captured",[0.3,0.12],[s.policy.radius,s.policy.height])
	var entries: Array = contents(source.actor).entries
	check("review guaranteed modded clothes count",2,entries.filter(func(e: Dictionary): return e.profile == "dfu-item-141").size())
	var draws: Dictionary = core.randomness.snapshot()
	core.corpses.resume(scope,source.actor)
	check("review corpse retry preserves items",entries,contents(source.actor).entries)
	check("review corpse retry draws nothing",draws,core.randomness.snapshot())
	shell_owner.interaction_targets.synchronize(); await settle_frames(shell)
	shell_owner.corpse_visuals.synchronize()
	check("review selected image reaches AV","corpse-rat",shell_owner.corpse_visuals.instances[source.actor].art)
	check("review selected image decodes",false,shell_owner.corpse_visuals.instances[source.actor].fallback)
	var area: Area3D = shell_owner.interaction_targets.instances[s.corpse]
	check("review target dimensions consume override",Vector3(0.6,0.12,0.6),area.get_child(0).shape.size)
	aim_at(source.actor)
	core.interactions.select_mode("info")
	check("review loose description reaches release","Review loose remains",tap().reason)
	check("review Info draws nothing",draws,core.randomness.snapshot())
	core.interactions.select_mode("grab")
	check("review loose reach permits stock opening",true,tap().ok)
	await settle_frames(shell)
	var ui: RefCounted = shell_owner.inventory_view
	check("review stock inventory opened",true,ui.active())
	if ui.active():
		var target: Dictionary = ui._capture(entries[0],ui.context.remote)
		var moved: Dictionary = ui.activate(target)
		check("review actual stock take commits",true,moved.get("committed",false))
		observations.feedback = {"published":p.value.feedback.taken,"actual":ui.notice,"expected":"Review taken "+str(entries[0].quantity)}
		check("review feedback customization reaches stock take",observations.feedback.expected,ui.notice)
		await settle_frames(shell)
		var arrow_entries: Array = contents(source.actor).entries.filter(func(e: Dictionary): return e.stack_type == "arrow")
		if not arrow_entries.is_empty():
			var arrow: Dictionary = arrow_entries[0]
			var partial: Dictionary = ui.activate(ui._capture(arrow,ui.context.remote),2)
			check("review partial stock take commits",true,partial.get("committed",false))
			check("review partial stock policy feedback","Review partial 2/"+str(arrow.quantity-2),ui.notice)
			check("review partial source quantity conserved",arrow.quantity-2,item_owner.inspect(scope,arrow.id).record.quantity)
		var interaction: RefCounted = core.interactions
		check("review full feedback projection","Review full",interaction.transfer_feedback(controlled,ui.context.world_access,{"ok":false,"kind":"admission_rejected"},1))
		check("review stale feedback projection","Review stale",interaction.transfer_feedback(controlled,ui.context.world_access,{"ok":false,"kind":"stale_world_access"},1))
		check("review required followup cannot be hidden","Items moved. Required follow-up is pending.",interaction.transfer_feedback(controlled,ui.context.world_access,{"ok":false,"committed":true},1))
		if DisplayServer.get_name() != "headless":
			shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			shell.panel.get_parent().get_parent().show()
			shell_owner.render()
			await settle_frames(shell)
			check("review host matches production viewport",shell.get_viewport_rect().size,shell.size)
			check("review stock UI actually visible",true,ui.buttons["exit"].is_visible_in_tree())
			check("review policy feedback actually rendered",ui.notice,ui._pane_nodes["hover-details"].text)
			await capture(shell,"review-mod-support")
			var item_keys: Array = ui.buttons.keys().filter(func(key: String): return key.begins_with("item-"))
			if not item_keys.is_empty():
				ui.buttons[item_keys[0]].focus_entered.emit()
				check("review focus retains transfer feedback",ui.notice,ui._pane_nodes["hover-details"].text)
				ui.buttons[item_keys[0]].mouse_entered.emit()
				check("review fresh hover restores item details","",ui.world_transfer_notice)
		close_inventory()
	var arrows := spawn("humanoid")
	check("review arrow-only source spawned",true,arrows.ok)
	if arrows.ok:
		core.enemies.placement._bodies[arrows.actor].node.position.x = -1.5
		effects.apply(arrows.actor,"damage","health",1000000)
		await settle_frames(shell); shell_owner.interaction_targets.synchronize(); await settle_frames(shell)
		aim_at(arrows.actor)
		check("review arrow target is original corpse",corpse(arrows.actor).corpse,core.interactions.target().get("target",{}).get("id"))
		check("review arrow contents actually homogeneous",true,contents(arrows.actor).entries.all(func(e: Dictionary): return e.stack_type == "arrow"))
		var shortcut := tap()
		observations.arrow_feedback = shortcut.duplicate(true)
		check("review arrow shortcut uses policy feedback",true,shortcut.get("reason","").begins_with("Review "))
	var result := terminal(fixture)
	result.fixture = "imp021-mod-support-review-v1"
	return result

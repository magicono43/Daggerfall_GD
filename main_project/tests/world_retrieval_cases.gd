extends "res://tests/corpse_preparation_cases.gd"
## Focused real death/input/ITEM/stock UI. Explicit controlled absent owner facts.
class InteractionParticipant:
	extends "res://tests/corpse_preparation_cases.gd".DeathParticipant
	var access_revision := 1
	var access_allowed := true
	var property := "ordinary"
	var quest := "none"
	var required: Array = []
	var lose_followup := false
	var followups := {}
	var spell := {"state":"none","kind":"not_applicable"}
	var route_results := {}
	var route_calls: Array = []
	var access_callback: Callable
	var admit_callback: Callable
	var capacity_callback: Callable
	var owned_actor := "player"
	# This controlled QUEST participant never advances time.
	func rest_current(session: String, version: int) -> bool:
		return version == 1 and not session.is_empty() and items._scope == session
	func rest_query(_request: Dictionary) -> Dictionary:
		return {"kind":"blocked","revision":1,"reason":"restricted","cutoff":-1}
	func bindings() -> Array:
		var services := super.bindings()
		for service: Dictionary in services:
			if service.has("corpse_work"):
				service.rest_participant = {"id":"retrieval-quest","version":1,"roles":["guard"],"required":true,"fallback":"block"}
			if service.has("item_contexts"):
				service.item_contexts[0].capacity = {"kind":"carried","actor":"player","profile":"baseline-capacity","access":"baseline-access","wagon":"","exit":""}
				service.item_contexts[0].pool.append("dfu-item-131")
				service.item_contexts.append({"id":"remote","custody":"retrieval-container","pool":["dfu-item-131","dfu-item-113"],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]}})
		services.append({"role":"retrieval-controlled-facts","owner":"DEV","lifetime":"session","required":true,"ready":true,"provider":self,"world_interaction":{"contract":"world-interaction-v1","spell":"participant","controlled":true,"routes":[{"id":"quest","role":"quest_override","order":0},{"id":"mod-b","role":"mod_replace","order":2},{"id":"mod-a","role":"mod_replace","order":1},{"id":"attempt","role":"observe_attempt","order":0},{"id":"result","role":"observe_result","order":0}]}})
		return services
	func interaction_access(r: Dictionary) -> Dictionary:
		if access_callback.is_valid():
			var callback := access_callback; access_callback = Callable(); callback.call()
		return {"ok":true,"revision":access_revision,"property":property,"quest":quest,"allowed":access_allowed,"required":required.duplicate(),"owner":owned_actor,"target":r.target.id,"actor":r.actor,"session":r.session,"inspection":"none"}
	func interaction_revision() -> int: return access_revision
	func interaction_shop(_r: Dictionary) -> Dictionary: return {"kind":"deferred","reason":"Controlled trade provider; purchases unavailable."}
	func interaction_route(r: Dictionary) -> Dictionary:
		route_calls.append(r.route)
		return route_results.get(r.route,{"kind":"not_applicable","effect_free":true}).duplicate(true)
	func collection_admit(r: Dictionary) -> Dictionary:
		if admit_callback.is_valid():
			var callback := admit_callback; admit_callback = Callable(); callback.call()
		return super.collection_admit(r)
	func item_capacity_context(r: Dictionary) -> Dictionary:
		if capacity_callback.is_valid():
			var callback := capacity_callback; capacity_callback = Callable(); callback.call()
		return super.item_capacity_context(r)
	func interaction_spell(_r: Dictionary) -> Dictionary: return spell.duplicate(true)
	func interaction_spell_state(_r: Dictionary) -> Dictionary: return {"ok":true,"state":spell.state}
	func interaction_complete(r: Dictionary) -> Dictionary:
		var key: String = r.operation+":"+r.phase
		if not followups.has(key): followups[key] = {"ok":true,"request":r.duplicate(true),"receipt":{"controlled":key}}
		return {"ok":false} if lose_followup else followups[key].duplicate(true)
var range_mod := false

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	range_mod = fixture.get("range_mod",false)
	return await super.run(shell,fixture)

func complete_player_entry(shell: Control) -> bool:
	var observe := func(_previous: Dictionary, current: Dictionary, reason: String):
		if current.phase == "replacement" and not observations.has("entry_failure"): observations.entry_failure = reason
	core.state_changed.connect(observe)
	var ready := super.complete_player_entry(shell)
	core.state_changed.disconnect(observe)
	return ready
func create_participant() -> RefCounted:
	var p := InteractionParticipant.new()
	effects = Effects.new(); motion_facts = preload("res://tests/attack_cases.gd").AttackFacts.new()
	p.effects = effects; p.facts = motion_facts
	for index in 40: p.slots.append("settlement-slot-"+str(index))
	p.slots.append("settlement-rear-slot"); p.slots.append("valid")
	return p
func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	# The inherited construction course includes a flying actor even though
	# retrieval spawns only grounded actors. Its body needs a matching policy.
	var slots_path: String = controller.mods.root.path_join("Mods/NPC/slots.json")
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(slots_path))
	for entry: Dictionary in slots.entries:
		if entry.id == "course-flying": entry.value.movement = "flying-melee"
	write(slots_path,JSON.stringify(slots))
	var manifest_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	manifest_data.capabilities.append_array(["data.world-interaction-v1","data.item-capacity-tender-v1"]); manifest_data.content.append_array(["interactions.json","retrieval-weight.json"])
	write(root.path_join("mod.json"),JSON.stringify(manifest_data))
	write(root.path_join("retrieval-weight.json"),JSON.stringify({"domain":"item.capacity-tender","path":"profiles","operation":"patch","entries":[{"id":"weight-dfu-item-131","value":{"exempt":false,"nanokg":250000000,"provenance":{"source":"Explicit weighted-arrow mod fixture for capacity/shortcut qualification; stock verified exemption remains unchanged"}}}]}))
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/interactions.json")).entries[0].value
	var private_policy := baseline.duplicate(true); private_policy.access = "participant"; private_policy.arrow_shortcut = false
	write(root.path_join("interactions.json"),JSON.stringify({"domain":"move.interactions","path":"profiles","operation":"add","entries":[{"id":"controlled-private","value":private_policy}]}))
	write(controller.mods.root.path_join("Overrides/interactions.json"),JSON.stringify({"domain":"move.interactions","path":"profiles","operation":"patch","entries":[{"id":"controlled-private","value":{"provenance":{"source":"captured loose retrieval policy"}}}]}))
	if range_mod:
		var living: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/interactions.json")).entries.filter(func(e): return e.id == "npc-visible")[0].value.info_reach
		living.npc = 84.0
		var remains: Dictionary = baseline.info_reach.duplicate()
		remains.corpse = 41.0
		manifest_data.content.append("sight.json")
		write(root.path_join("mod.json"),JSON.stringify(manifest_data))
		write(root.path_join("sight.json"),JSON.stringify({"domain":"move.interactions","path":"profiles","operation":"patch","entries":[{"id":"npc-visible","value":{"info_reach":living}},{"id":"ordinary","value":{"info_reach":remains}}]}))
		living.npc = 88.0
		write(controller.mods.root.path_join("Overrides/sight.json"),JSON.stringify({"domain":"move.interactions","path":"profiles","operation":"patch","entries":[{"id":"npc-visible","value":{"info_reach":living}}]}))
	var npc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("settlement-archetypes.json")))
	var arrows := {"id":"arrows","mode":"fixed","profile":"dfu-item-131","parameters":{"body":"male-human","category":"neutral","style":"default","quantity":100},"equipped":false,"required":true}
	for entry: Dictionary in npc.entries:
		if entry.id == "settlement-loadout": entry.value.entries.append(arrows.duplicate(true))
		if entry.id == "settlement-humanoid":
			# Same class construction facts as the shipped Archer. Keep the
			# controlled arrow-only loadout to isolate last-take behaviour.
			entry.value.loadout = "retrieval-arrows"
			entry.value.policy = "class"
			entry.value.public_name = "Archer"
			entry.value.level = {"mode":"player","minimum":1,"maximum":4096}
			entry.value.health = {"mode":"class","hp_per_level":16}
	npc.entries.append({"id":"retrieval-arrows","value":{"schema":"npc-archetypes-v1","kind":"loadout","quality":"fixed","equipment_layout":"none","entries":[arrows],"provenance":{"source":"Existing ordinary arrows; no projectile recovery"}}})
	write(root.path_join("settlement-archetypes.json"),JSON.stringify(npc))
func activate_input(down: bool, consumed := false) -> void:
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
	shell_owner.action_input.observe(event)
	if not consumed: shell_owner.action_input.accept(event)
	shell_owner.deliver_input()
func tap() -> Dictionary:
	activate_input(true); activate_input(false)
	return core.interactions.last_result.duplicate(true)
func aim_at(actor: String) -> void:
	var s := corpse(actor)
	var camera: Camera3D = shell_owner.view_camera
	var point := Vector3(s.placement.position[0],s.placement.position[1]+0.04,s.placement.position[2])
	var direction: Vector3 = (point-camera.global_position).normalized()
	shell_owner.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})
func close_inventory() -> void:
	var view: RefCounted = shell_owner.inventory_view
	if not view.feedback.is_empty(): view.dismiss_feedback()
	view.close()
func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	physical = core.physical; core.enemies.placement.assembly = contact_course
	var interaction: RefCounted = core.interactions
	check("retrieval stock player binding",true,shell_owner.bind_inventory(controlled,view_context()).ok)
	controlled.capacity_bonus = 0; controlled.revision += 1
	check("retrieval uses actual CHAR capacity",true,item_owner.capacity.projection(controlled,{"session":scope,"context":"player"},storage.player).ok)
	if fixture.get("feedback_only",false):
		var profile: Dictionary = interaction.policy().record.value.duplicate(true)
		var validator := preload("res://scripts/data/interactions.gd").new()
		check("physical action ranges unchanged",{"ordinary":3.2,"corpse":3.75,"npc":6.4,"door":3.2},profile.reach)
		for field in ["reach","info_reach"]:
			var invalid := profile.duplicate(true)
			invalid[field].corpse = 76.8 if field == "reach" else INF
			check("reject invalid "+field+" range",true,not validator.validate_record("ordinary",invalid).is_empty())
		check("published targeting range",88.0 if range_mod else 76.8,core.items.definitions.domain_index(validator.DOMAIN).get("ray_metres"))
		await arrow_shortcut_checks(shell,true)
		var report := terminal(fixture)
		report.fixture = "world-retrieval-v1"
		return report
	var blade := grant("dfu-item-113")
	combat.request_ready(); execute(blade.record,"equip","right-hand")
	for index in 3: update(1000000000)
	var source := spawn()
	check("retrieval actual assigned enemy",true,source.ok)
	if not source.ok: return terminal(fixture)
	await kill_by_swing(shell,source.actor)
	var s := corpse(source.actor)
	check("retrieval real death ready",true,s.get("ready",false))
	if not s.get("ready",false): return terminal(fixture)
	var before := contents(source.actor)
	var draws: Dictionary = core.randomness.snapshot()
	shell_owner.interaction_targets.synchronize(); await settle_frames(shell)
	check("retrieval nonblocking Area",[interaction.TARGET_LAYER,0],[shell_owner.interaction_targets.instances[s.corpse].collision_layer,shell_owner.interaction_targets.instances[s.corpse].collision_mask])
	check("retrieval corpse physical layer zero",0,core.enemies.placement._bodies[source.actor].node.collision_layer)
	var ray_space: Dictionary = interaction._physics()
	var endpoint := Vector3(s.placement.position[0],s.placement.position[1]+0.04,s.placement.position[2])
	check("retrieval corpse does not obstruct projectile ray",true,ray_space.space.intersect_ray(PhysicsRayQueryParameters3D.create(shell_owner.view_camera.global_position,endpoint,0xFFFFFFFF,ray_space.exclude)).is_empty())
	aim_at(source.actor)
	check("retrieval center resolves corpse",s.corpse,interaction.target().get("target",{}).get("id"))
	check("retrieval fresh mode Grab","grab",interaction.mode)
	activate_input(true)
	check("retrieval press does not open",false,shell_owner.inventory_view.active())
	activate_input(false)
	check("retrieval release opens stock inventory",true,shell_owner.inventory_view.active())
	if not shell_owner.inventory_view.active():
		observations.target = interaction.target(); observations.activation = interaction.last_result; observations.physics = interaction._physics().get("ok"); observations.aim = str(shell_owner.view.combat_aim(scope)); observations.placement = s.placement
		var failed := terminal(fixture); failed.fixture = "world-retrieval-v1"; return failed
	await shell.get_tree().process_frame; await shell.get_tree().process_frame
	var ui: RefCounted = shell_owner.inventory_view
	check("retrieval real stock remote",s.container,ui.context.remote.inventory)
	check("retrieval stock default Remove mode","remove",ui.mode)
	check("retrieval stock UI implementation","res://scripts/ui/inventory_view.gd",ui.get_script().resource_path)
	var record: Dictionary = before.entries[0]
	var target: Dictionary = ui._capture(record,ui.context.remote)
	check("retrieval quantity prompt opens","applied",ui.open_quantity(target).kind)
	ui.cancel_quantity()
	# UI generation is refreshed through the real production renderer.
	await shell.get_tree().process_frame; await shell.get_tree().process_frame
	target = ui._capture(record,ui.context.remote)
	var moved: Dictionary = ui.activate(target)
	check("retrieval stock handler committed",true,moved.get("committed",false))
	check("retrieval original ID now player custody",storage.player,item_owner.inspect(scope,record.id).record.custody.container)
	check("retrieval duplicate click no second mutation",false,ui.activate(target).get("committed",false))
	check("retrieval conserved state",record.state,item_owner.inspect(scope,record.id).record.state)
	await settle_frames(shell)
	var owned_record: Dictionary = item_owner.inspect(scope,record.id).record
	var deposited: Dictionary = ui.activate(ui._capture(owned_record,ui.context))
	check("retrieval stock deposit to exact corpse",true,deposited.get("committed",false))
	check("retrieval deposit keeps identity",s.container,item_owner.inspect(scope,record.id).record.custody.container)
	close_inventory(); await shell.get_tree().process_frame
	interaction.select_mode("info")
	var info := tap()
	check("retrieval pure Info handled","handled",info.kind)
	check("retrieval Info never opens",false,ui.active())
	check("retrieval current mode no-op",false,interaction.select_mode("info"))
	for value in ["steal","talk"]:
		interaction.select_mode(value); check("retrieval unsupported "+value,"blocked",tap().kind)
	interaction.select_mode("grab")
	var previous: Dictionary = interaction.last_result.duplicate(true)
	activate_input(true,true); activate_input(false)
	check("retrieval consumed HUD press no release",previous,interaction.last_result)
	activate_input(true); shell_owner.action_input.invalidate("controlled focus loss"); activate_input(false)
	check("retrieval cancelled hold no activation",previous,interaction.last_result)
	controlled.spell = {"state":"non-touch","kind":"handled"}
	check("retrieval non-touch consumes","handled",tap().kind)
	check("retrieval spell no loot UI",false,ui.active())
	controlled.spell = {"state":"touch","kind":"blocked"}
	check("retrieval touch first refusal","blocked",tap().kind)
	controlled.spell = {"state":"none","kind":"not_applicable"}
	check("retrieval reopening",true,tap().ok)
	await shell.get_tree().process_frame; await shell.get_tree().process_frame
	ui._equipment = equipment()
	var remaining: Dictionary = contents(source.actor)
	if not remaining.entries.is_empty():
		var selected: Dictionary = ui._capture(remaining.entries[0],ui.context.remote)
		controlled.access_allowed = false; controlled.access_revision += 1
		check("retrieval changed access rejects stock handler",false,ui.activate(selected).ok)
		check("retrieval rejected custody unchanged",s.container,item_owner.inspect(scope,selected.id).record.custody.container)
		controlled.access_allowed = true; controlled.access_revision += 1
		check("retrieval changed facts require fresh interaction",false,interaction.lease_current(controlled))
	close_inventory(); await shell.get_tree().process_frame
	check("retrieval opening no rerolls",draws,core.randomness.snapshot())
	check("retrieval safe save still gated","unsupported_corpse_restore",item_owner.persistence.capture(controlled,scope).kind)
	await advanced_checks(shell,source.actor)
	await boundary_checks(shell,source.actor)
	if DisplayServer.get_name() != "headless":
		tap(); await shell.get_tree().process_frame; await shell.get_tree().process_frame
		await capture(shell,"retrieval-stock")
		check("retrieval rendered stock art",true,ui._classic)
		check("retrieval stock Exit fits viewport",true,shell.get_viewport_rect().encloses(ui.buttons.exit.get_global_rect()))
		check("retrieval inventory owns HUD hide",false,shell_owner.vitals_view.visible)
		var size_before: Vector2i = shell.get_window().size
		shell.get_window().size = Vector2i(960,600); await settle_frames(shell); await settle_frames(shell)
		check("retrieval resized Exit fits viewport",true,shell.get_viewport_rect().encloses(ui.buttons.exit.get_global_rect()))
		await capture(shell,"retrieval-stock-resized")
		var record_for_quantity: Dictionary = contents(source.actor).entries.filter(func(r: Dictionary): return r.stack_type == "arrow")[0]
		ui.open_quantity(ui._capture(record_for_quantity,ui.context.remote)); await settle_frames(shell)
		check("retrieval stock quantity field focus",true,ui._quantity.has_focus())
		check("retrieval quantity fits viewport",true,shell.get_viewport_rect().encloses(ui._quantity.get_global_rect()))
		await capture(shell,"retrieval-quantity")
		ui.cancel_quantity(); await settle_frames(shell)
		shell.get_window().size = size_before; await settle_frames(shell)
		close_inventory()
	if preview: await human_retrieval(shell,source.actor,fixture.get("review_smoke",false))
	var output := terminal(fixture); output.fixture = "world-retrieval-v1"
	return output
func key_mode(code: int) -> void:
	for down in [true,false]:
		var event := InputEventKey.new(); event.physical_keycode = code; event.pressed = down
		shell_owner.action_input.observe(event); shell_owner.action_input.accept(event); shell_owner.deliver_input()
func advanced_checks(shell: Control, actor: String) -> void:
	var i: RefCounted = core.interactions
	var ui: RefCounted = shell_owner.inventory_view
	aim_at(actor)
	for pair in [[KEY_1,"steal"],[KEY_BRACKETRIGHT,"grab"],[KEY_BRACKETRIGHT,"info"],[KEY_BRACKETRIGHT,"talk"],[KEY_BRACKETRIGHT,"steal"],[KEY_BRACKETLEFT,"talk"],[KEY_2,"grab"]]:
		key_mode(pair[0]); check("retrieval bound mode "+str(pair[0])+pair[1],pair[1],i.mode)
	var original_mode: String = i.mode
	var menu: Dictionary = shell_owner.windows.open("pause",scope)
	check("retrieval menu preserves mode",original_mode,i.mode)
	activate_input(true); activate_input(false)
	check("retrieval menu cannot activate",false,ui.active())
	shell_owner.windows.close(menu.id)
	var old: Dictionary = i.last_result.duplicate(true)
	activate_input(true); shell_owner.focus_changed(false); activate_input(false); shell_owner.focus_changed(true)
	check("retrieval real focus cancellation",old,i.last_result)
	activate_input(true); shell_owner.action_input.controller_changed.emit(); activate_input(false)
	check("retrieval disconnect cancellation",old,i.last_result)
	var actions: RefCounted = shell_owner.action_input
	actions.connection_changed(7,true); actions.select_controller(7)
	var pad := InputEventJoypadButton.new(); pad.device = 7; pad.button_index = JOY_BUTTON_A; pad.pressed = true
	actions.observe(pad); actions.accept(pad); shell_owner.deliver_input()
	actions.connection_changed(7,false); pad.pressed = false
	actions.observe(pad); actions.accept(pad); shell_owner.deliver_input()
	check("retrieval selected controller loss never releases",old,i.last_result)
	actions.continue_keyboard(); actions.select_controller(-1)
	# Release target is acquired afresh. A nearer opaque barrier consumes intent.
	activate_input(true)
	shell_owner.view.advance(0.01) # Clear the view handoff fence before motion.
	var motion := InputEventMouseMotion.new(); motion.relative = Vector2(900,0)
	shell_owner.action_input.accept(motion); shell_owner.view.advance(0.01)
	activate_input(false)
	check("retrieval release resolves changed aim",false,ui.active())
	aim_at(actor)
	var blocker: StaticBody3D = contact_course.add_surface("retrieval-wall",Vector3(0,0.9,-0.45),Vector3(2,2,0.1))
	await settle_frames(shell)
	check("retrieval nearest wall blocks","blocked",tap().kind)
	check("retrieval blocked wall no inventory",false,ui.active())
	blocker.free(); await settle_frames(shell)
	# Replacement providers are deterministic; failure never falls into loot.
	controlled.route_calls.clear(); controlled.route_results.quest = {"kind":"handled"}
	check("retrieval quest override consumes","handled",tap().kind)
	check("retrieval quest precedes mod",["attempt","quest" ,"result"],controlled.route_calls.duplicate())
	controlled.route_calls.clear(); controlled.route_results.quest = {"kind":"not_applicable","effect_free":true}; controlled.route_results["mod-a"] = {"kind":"blocked","committed":true}
	check("retrieval replacement partial failure consumes","blocked",tap().kind)
	check("retrieval one selected replacement",["attempt","quest","mod-a"],controlled.route_calls.duplicate())
	check("retrieval replacement conflict diagnostic",true,not i.diagnostics.is_empty())
	controlled.route_results.clear()
	# Real exact/fitting stack moves via the stock quantity handler and capacity.
	tap(); await settle_frames(shell)
	var entries: Dictionary = contents(actor)
	var arrows: Array = entries.entries.filter(func(r: Dictionary): return r.stack_type == "arrow")
	check("retrieval mixed loot never shortcuts",true,ui.active() and arrows.size() == 1)
	if arrows.is_empty(): close_inventory(); return
	var arrow: Dictionary = arrows[0]
	var load: Dictionary = item_owner.capacity.projection(controlled,{"session":scope,"context":"player"},storage.player)
	var unit: Dictionary = item_owner.capacity.unit_weight(arrow,load.accounting)
	var desired_kg := int(ceil(float(load.load)*float(load.accounting.quantum_nanokg)/1e9))+1
	controlled.capacity_bonus = desired_kg-int(core.actors.capacity_projection(scope,"player").kg); controlled.revision += 1
	load = item_owner.capacity.projection(controlled,{"session":scope,"context":"player"},storage.player)
	var fit: int = mini(arrow.quantity,maxi(0,load.capacity-load.load)/int(unit.value))
	check("retrieval genuine partial capacity",true,fit > 0 and fit < arrow.quantity)
	var target: Dictionary = ui._capture(arrow,ui.context.remote)
	ui.open_quantity(target); await settle_frames(shell)
	var prompt: String = ui.quantity_draft.prompt
	var rejected: Dictionary = ui.submit_quantity(arrow.quantity,false,prompt)
	check("retrieval exact excess rejects unchanged",false,rejected.get("committed",false))
	check("retrieval exact source unchanged",arrow.quantity,item_owner.inspect(scope,arrow.id).record.quantity)
	ui.cancel_quantity(); await settle_frames(shell)
	ui.open_quantity(ui._capture(arrow,ui.context.remote)); await settle_frames(shell)
	prompt = ui.quantity_draft.prompt
	var valid: Dictionary = ui.submit_quantity(1,false,prompt)
	check("retrieval valid exact quantity commits",true,valid.get("committed",false))
	check("retrieval partial split retains original remainder",arrow.quantity-1,item_owner.inspect(scope,arrow.id).record.quantity)
	check("retrieval duplicate quantity confirmation rejects",false,ui.submit_quantity(1,false,prompt).get("committed",false))
	await settle_frames(shell)
	var current: Dictionary = item_owner.inspect(scope,arrow.id).record
	ui.open_quantity(ui._capture(current,ui.context.remote)); await settle_frames(shell)
	var fitted: Dictionary = ui.submit_quantity(current.quantity,true,ui.quantity_draft.prompt)
	check("retrieval stock Fit uses real capacity",fit-1,int(fitted.get("fitting",{}).get("quantity",-1)))
	check("retrieval fitting preserves remainder",arrow.quantity-fit,item_owner.inspect(scope,arrow.id).record.quantity)
	close_inventory(); await settle_frames(shell)
	controlled.capacity_bonus = 0; controlled.revision += 1
	# Original target replacement invalidates an open quantity selection forever.
	tap(); await settle_frames(shell)
	current = item_owner.inspect(scope,arrow.id).record
	ui.open_quantity(ui._capture(current,ui.context.remote)); await settle_frames(shell)
	prompt = ui.quantity_draft.prompt
	var corpse_id: String = corpse(actor).corpse
	var area: Area3D = shell_owner.interaction_targets.instances[corpse_id]
	i.unregister(area); area.queue_free(); shell_owner.interaction_targets.instances.erase(corpse_id)
	shell_owner.interaction_targets.synchronize(); await settle_frames(shell)
	check("retrieval replaced target cancels quantity",false,ui.submit_quantity(1,false,prompt).get("committed",false))
	ui.cancel_quantity(); close_inventory(); await settle_frames(shell)
	await retrieval_property_checks(shell,actor)
	await arrow_shortcut_checks(shell)
	aim_at(actor)
func boundary_checks(shell: Control, actor: String) -> void:
	var i: RefCounted = core.interactions
	var ui: RefCounted = shell_owner.inventory_view
	aim_at(actor)
	var original: Vector3 = shell_owner.view_camera.global_position
	shell_owner.view.place_origin(original+Vector3.BACK*8)
	aim_at(actor)
	var calls: int = controlled.route_calls.size()
	check("retrieval out of reach blocked","blocked",tap().kind)
	check("retrieval reach before quest attempts",calls,controlled.route_calls.size())
	shell_owner.view.place_origin(original); aim_at(actor)
	shell_owner.view.toggle(); shell_owner.view.cursor = shell.get_viewport_rect().get_center()
	check("retrieval gameplay cursor ray",corpse(actor).corpse,i.target().get("target",{}).get("id"))
	check("retrieval cursor preserves facing",true,shell_owner.view.ray_context(scope).cursor_mode)
	var facing: Dictionary = shell_owner.view.capture_facing(scope)
	shell_owner.view.cursor += Vector2(250,0)
	check("retrieval off-center cursor uses cursor point",true,i.target().get("target",{}).get("id") != corpse(actor).corpse)
	check("retrieval cursor does not rotate physical facing",facing,shell_owner.view.capture_facing(scope))
	shell_owner.view.toggle(); aim_at(actor)
	# A stale world lease cannot be revived merely by walking back into range.
	tap(); await settle_frames(shell)
	var r: Dictionary = contents(actor).entries[0]
	var selected: Dictionary = ui._capture(r,ui.context.remote)
	shell_owner.view.place_origin(original+Vector3.BACK*8)
	check("retrieval moved away rejects stock transfer",false,ui.activate(selected).ok)
	shell_owner.view.place_origin(original)
	check("retrieval return needs fresh activation",false,i.lease_current(controlled))
	close_inventory(); await settle_frames(shell); aim_at(actor)
	tap(); await settle_frames(shell)
	r = contents(actor).entries[0]; selected = ui._capture(r,ui.context.remote)
	var before: Dictionary = item_owner.inspect(scope,r.id).record
	controlled.capacity_callback = func(): controlled.access_allowed = false; controlled.access_revision += 1
	check("retrieval capacity callback cannot invalidate access then commit",false,ui.activate(selected).get("committed",false))
	check("retrieval callback rejection conserves complete item",before,item_owner.inspect(scope,r.id).record)
	controlled.access_allowed = true; controlled.access_revision += 1
	close_inventory(); await settle_frames(shell); tap(); await settle_frames(shell)
	# Required MAGIC context cannot become an implicit ordinary activation.
	close_inventory(); await settle_frames(shell)
	controlled.spell = {"state":"unknown","kind":"not_applicable"}
	check("retrieval unavailable MAGIC facts block","blocked",tap().kind)
	controlled.spell = {"state":"touch","kind":"not_applicable","effect_free":true}
	check("retrieval touch effect-free refusal permits environment",true,tap().ok)
	close_inventory(); await settle_frames(shell)
	controlled.spell = {"state":"none","kind":"not_applicable"}
	key_mode(KEY_F7); shell_owner.render()
	check("retrieval actual HUD hide handler",false,core.gates.hud_visible())
	check("retrieval hidden HUD omits mode label",false,shell.panel.get_children().any(func(n: Node): return n is Label and n.text.begins_with("Mode: ")))
	key_mode(KEY_F7); shell_owner.render()
	var pending_source := spawn("striker")
	await settle_frames(shell)
	check("retrieval pending source admitted",true,pending_source.ok)
	if not core.enemies.placement._bodies.has(pending_source.get("actor")):
		observations.pending_spawn = pending_source; return
	core.enemies.placement._bodies[pending_source.actor].node.position.x = 2.0
	effects.apply(pending_source.actor,"damage","health",1000000); await settle_frames(shell)
	shell_owner.interaction_targets.synchronize(); await settle_frames(shell); aim_at(pending_source.actor)
	check("retrieval pending corpse rejects opening","blocked",tap().kind)
	i.select_mode("info"); check("retrieval pending corpse permits descriptive Info","handled",tap().kind)
	i.select_mode("grab")
	var empty_source := spawn("reaction")
	await settle_frames(shell)
	check("retrieval empty source admitted",true,empty_source.ok)
	if not core.enemies.placement._bodies.has(empty_source.get("actor")):
		observations.empty_spawn = empty_source; return
	core.enemies.placement._bodies[empty_source.actor].node.position.x = -2.5
	effects.apply(empty_source.actor,"damage","health",1000000); await settle_frames(shell)
	shell_owner.interaction_targets.synchronize(); await settle_frames(shell); aim_at(empty_source.actor)
	check("retrieval empty corpse retained feedback",["handled",false],[tap().kind,ui.active()])
	check("retrieval empty marker still targetable",corpse(empty_source.actor).corpse,i.target().get("target",{}).get("id"))
	var p: Dictionary = i.policy().record.value
	for field in ["reach","info_reach"]:
		var bad := p.duplicate(true); bad[field].corpse = INF
		check("retrieval nonfinite "+field+" rejected",true,not preload("res://scripts/data/interactions.gd").new().validate_record("bad",bad).is_empty())
	check("retrieval loose policy attribution","@loose",i.policy("controlled-private").record.fields.provenance.provider)
	var config: RefCounted = shell.controller.controls
	var old_configuration: Dictionary = config.effective()
	old_configuration.actions.erase("next_mode"); old_configuration.actions.erase("previous_mode")
	check("retrieval compatible cycle action upgrade",true,preload("res://scripts/input/binding_configuration.gd").valid(config.upgrade(old_configuration)))
	var start := Time.get_ticks_usec()
	aim_at(actor)
	for index in 1000: i.target()
	observations.target_queries_1000_usec = Time.get_ticks_usec()-start
	check("retrieval point queries retain one target",corpse(actor).corpse,i.target().get("target",{}).get("id"))
	if DisplayServer.get_name() != "headless": check("retrieval proactive corpse labels off",false,shell_owner.corpse_visuals.instances[actor].label.visible)
func retrieval_property_checks(shell: Control, actor: String) -> void:
	var i: RefCounted = core.interactions
	var ui: RefCounted = shell_owner.inventory_view
	storage.remote = item_owner.collections.execute(controlled,request("remote").merged({"action":"create","name":"private-course"})).collection.id
	var made := grant("dfu-item-131","remote",20)
	check("retrieval controlled existing container stock",true,made.ok)
	for index in 18: grant("dfu-item-113","remote")
	var box: StaticBody3D = contact_course.add_surface("private-chest",Vector3(1.2,0.35,-1),Vector3(0.5,0.7,0.5))
	var target := {"session":scope,"id":"private-chest","category":"ordinary","context":"remote","container":storage.remote,"ticket":contact_course.candidate.ticket,"position":[1.2,0.35,-1.0],"policy":"controlled-private"}
	check("retrieval LOC container binding",true,i.register_container(controlled,box,target).ok)
	await settle_frames(shell)
	var direction: Vector3 = (box.global_position-shell_owner.view_camera.global_position).normalized()
	shell_owner.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})
	controlled.property = "private"; controlled.required = ["LAW","QUEST"]; controlled.quest = "required"; controlled.access_revision += 1
	check("retrieval private defers","deferred",tap().kind)
	var intent: Dictionary = i.pending.duplicate(true)
	await settle_frames(shell)
	check("retrieval prompt defaults safe No","no",shell_owner.windows.top().data.safe_response)
	if DisplayServer.get_name() != "headless":
		var prompts: Array = shell.panel.get_children().filter(func(n: Node): return n.get_script() == preload("res://scripts/session/session_prompt.gd"))
		check("retrieval stock private prompt focus",true,prompts.size() == 1 and prompts[0].answers.no.has_focus())
		await capture(shell,"retrieval-private-prompt")
	i.select_mode("steal")
	var no: Dictionary = shell_owner.windows.respond(intent.prompt,"no",func(answer: String,_data: Dictionary): return i.confirm(intent.id,{"response":answer}))
	check("retrieval No closes without open",true,no.ok and not ui.active())
	i.select_mode("grab"); tap(); intent = i.pending.duplicate(true)
	controlled.access_revision += 1
	shell_owner.windows.respond(intent.prompt,"yes",func(answer: String,_data: Dictionary): return i.confirm(intent.id,{"response":answer}))
	await settle_frames(shell)
	check("retrieval changed property cancels Yes",false,ui.active())
	tap(); intent = i.pending.duplicate(true); i.select_mode("talk")
	shell_owner.windows.respond(intent.prompt,"yes",func(answer: String,_data: Dictionary): return i.confirm(intent.id,{"response":answer}))
	await settle_frames(shell)
	check("retrieval Yes retains Grab intent",true,ui.active() and i._lease.mode == "grab")
	if DisplayServer.get_name() != "headless":
		check("retrieval stock remote scrolling range",true,ui._scrollers.remote.get_v_scroll_bar().max_value > ui._scrollers.remote.size.y)
		ui.buttons["scroll-remote1"].pressed.emit(); await settle_frames(shell)
		check("retrieval actual stock scroll handler",true,ui._scrollers.remote.scroll_vertical > 0)
		await capture(shell,"retrieval-container-scroll")
	var record: Dictionary = item_owner.collections.projection(controlled,{"session":scope,"context":"remote"},storage.remote).entries.filter(func(r: Dictionary): return r.stack_type == "arrow")[0]
	var selected: Dictionary = ui._capture(record,ui.context.remote)
	controlled.lose_followup = true
	var moved: Dictionary = ui.activate(selected,2)
	check("retrieval lost required ack retains commit",[false,true],[moved.ok,moved.get("committed",false)])
	check("retrieval partial acquisition actual quantity",2,moved.get("actual_quantity",-1))
	check("retrieval pending followup source deducted once",18,item_owner.inspect(scope,record.id).record.quantity)
	var retained: Dictionary = i._moves[selected.request].request.duplicate(true)
	controlled.lose_followup = false; controlled.access_allowed = false
	var reconciled: Dictionary = i.transfer(controlled,retained)
	check("retrieval retry only required work",true,reconciled.ok)
	check("retrieval retry no second deduction",18,item_owner.inspect(scope,record.id).record.quantity)
	check("retrieval LAW QUEST exact receipts",2,controlled.followups.size())
	close_inventory(); await settle_frames(shell)
	controlled.access_allowed = true; controlled.quest = "none"; controlled.required = []; controlled.property = "owned"; controlled.owned_actor = "someone-else"; controlled.access_revision += 1
	i.select_mode("grab")
	check("retrieval mismatched ownership cannot bypass warning","blocked",tap().kind)
	controlled.owned_actor = "player"; controlled.access_revision += 1
	check("retrieval matching owned storage no prompt",true,tap().ok and ui.active())
	close_inventory(); await settle_frames(shell)
	controlled.property = "shop"; controlled.required = ["LAW"]; controlled.access_revision += 1
	check("retrieval shop goes to controlled trade","deferred",tap().kind)
	check("retrieval shop never opens free loot",false,ui.active())
	controlled.access_allowed = false; controlled.access_revision += 1
	check("retrieval changed shop authorization rejects","blocked",tap().kind)
	controlled.access_allowed = true; controlled.property = "private"; controlled.required = ["LAW"]; controlled.access_revision += 1
	tap(); intent = i.pending.duplicate(true)
	i.unregister(box); i.register_container(controlled,box,target)
	shell_owner.windows.respond(intent.prompt,"yes",func(answer: String,_data: Dictionary): return i.confirm(intent.id,{"response":answer}))
	await settle_frames(shell)
	check("retrieval prompt cannot retarget replacement",false,ui.active())
	controlled.access_allowed = true; controlled.property = "ordinary"; controlled.quest = "none"; controlled.required = []; controlled.access_revision += 1
	i.unregister(box); box.free(); i.select_mode("grab"); aim_at(actor)
func description_range(shell: Control, body: Node3D, id: String, dead: bool) -> void:
	# Place the controlled eye along the clear Z axis, keeping the real
	# target and physics space. Distances are to the surface, not its pivot.
	var i: RefCounted = core.interactions
	var view: RefCounted = shell_owner.view
	var original: Vector3 = view.committed_eye
	var facing: Dictionary = view.capture_facing(scope)
	var tag := "corpse" if dead else "npc"
	var threshold := (41.0 if dead else 88.0) if range_mod else 76.8
	var record: Dictionary = i.policy("ordinary" if dead else "npc-visible").record
	check(tag+" effective descriptive range",threshold,record.value.info_reach[tag])
	if range_mod and not dead: check("loose sight winner","@loose",record.fields.info_reach.provider)
	view.place_facing(scope,{"version":1,"yaw":0,"pitch":0})
	view.place_origin(body.global_position+Vector3.BACK*4)
	var near: Dictionary = i.target().get("target",{})
	check(tag+" range reference hit",id,near.get("id"))
	if near.get("id") == id:
		var surface := body.global_position+Vector3.BACK*(4.0-float(near.distance))
		var inside := surface+Vector3.BACK*(threshold-0.02)
		view.place_origin(inside)
		var aimed: Dictionary = i.target().get("target",{})
		observations[tag+"_range"] = {"distance":aimed.get("distance"),"limit":threshold,"target":aimed.get("id")}
		check(tag+" inside description edge",true,aimed.get("id") == id and absf(float(aimed.distance)-threshold+0.02) < 0.005)
		if aimed.get("id") == id:
			for code in ([KEY_3] if dead else [KEY_2,KEY_3,KEY_4]):
				key_mode(code)
				check(tag+" distant mode "+str(code),"You see a dead person." if dead else "You see an Archer.",tap().get("reason"))
			key_mode(KEY_3)
			view.place_origin(surface+Vector3.BACK*(threshold+0.02))
			var outside := tap()
			check(tag+" beyond description edge",false,outside.get("notice_key") in ["body","enemy"])
			if dead and range_mod: check("shorter corpse policy wins inside longer ray","too_far",outside.get("notice_key"))
			check(tag+" old hit fails revalidation",false,i._current(aimed,true))
			var wall: StaticBody3D = contact_course.add_surface("sight-wall",surface+Vector3.BACK*34,Vector3(2,2,0.1))
			await settle_frames(shell)
			view.place_origin(inside)
			check(tag+" nearer wall blocks long sight",["blocked",""],[tap().kind,i.last_result.reason])
			wall.free(); await settle_frames(shell)
			if dead:
				view.place_origin(surface+Vector3.BACK*3.77)
				for code in [KEY_1,KEY_2,KEY_4]:
					key_mode(code)
					check("outside physical corpse reach "+str(code),"too_far",tap().get("notice_key"))
				check("no remote loot or quest attempts",[false,[]],[shell_owner.inventory_view.active(),controlled.route_calls.duplicate()])
	view.place_origin(original)
	view.place_facing(scope,facing)

func arrow_shortcut_checks(shell: Control, feedback_only := false) -> void:
	var source := spawn("humanoid")
	check("retrieval arrow-only actual NPC",true,source.ok)
	if not source.ok: return
	core.enemies.placement._bodies[source.actor].node.position.x = -1.5
	if feedback_only:
		await settle_frames(shell)
		var body: CharacterBody3D = core.enemies.placement._bodies[source.actor].node
		await description_range(shell,body,source.actor,false)
		var direction: Vector3 = (body.global_position-shell_owner.view_camera.global_position).normalized()
		shell_owner.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})
		check("living target",source.actor,core.interactions.target().get("target",{}).get("id"))
		key_mode(KEY_3)
		var living := tap()
		check("living Info only",["enemy","You see an Archer.",false,[]],[living.get("notice_key"),living.get("reason"),shell_owner.inventory_view.active(),controlled.route_calls.duplicate()])
		key_mode(KEY_2)
	effects.apply(source.actor,"damage","health",1000000)
	await settle_frames(shell); shell_owner.interaction_targets.synchronize(); await settle_frames(shell)
	var s := corpse(source.actor)
	check("retrieval arrow-only ready",true,s.ready)
	if not s.ready: return
	var arrows: Dictionary = contents(source.actor).entries[0]
	var before: int = arrows.quantity
	var load: Dictionary = item_owner.capacity.projection(controlled,{"session":scope,"context":"player"},storage.player)
	var kg := int(ceil(float(load.load)*float(load.accounting.quantum_nanokg)/1e9))+1
	controlled.capacity_bonus = kg-int(core.actors.capacity_projection(scope,"player").kg); controlled.revision += 1
	aim_at(source.actor)
	if feedback_only:
		await description_range(shell,shell_owner.interaction_targets.instances[s.corpse],s.corpse,true)
		aim_at(source.actor)
		check("aimed remains",s.corpse,core.interactions.target().get("target",{}).get("id"))
		key_mode(KEY_3)
		var remains := tap()
		check("remains Info only",["body","You see a dead person.",before,false],[remains.get("notice_key"),remains.get("reason"),item_owner.inspect(scope,arrows.id).record.quantity,shell_owner.inventory_view.active()])
		key_mode(KEY_2)
	var outcome := tap()
	if feedback_only: check("arrow notice","arrows",outcome.get("notice_key"))
	var remaining: int = item_owner.inspect(scope,arrows.id).record.quantity
	check("retrieval arrow shortcut partial",true,outcome.ok and remaining > 0 and remaining < before)
	check("retrieval arrow shortcut no inventory",false,shell_owner.inventory_view.active())
	check("retrieval arrow shortcut feedback",true,outcome.reason.contains(str(before-remaining)) and outcome.reason.contains(str(remaining)))
	controlled.capacity_bonus = 0; controlled.revision += 1
	var draws: Dictionary = core.randomness.snapshot()
	var last_take := tap()
	check("retrieval remaining arrows fit normal capacity",true,last_take.ok)
	check("retrieval last take updates empty owner fact",true,corpse(source.actor).empty)
	check("retrieval emptied corpse remains targetable",s.corpse,core.interactions.target().get("target",{}).get("id"))
	if feedback_only:
		check("arrow transfer text","You pluck your arrows out of the corpse.",last_take.get("reason"))
		key_mode(KEY_3)
		check("last transfer does not dismiss Info","You see a dead person.",tap().get("reason"))
		key_mode(KEY_2)
		check("empty notice",["empty",false],[tap().get("notice_key"),shell_owner.inventory_view.active()])
		check("repeat empty is quiet","",tap().get("reason"))
		key_mode(KEY_3)
		check("empty notice also retires Info","",tap().get("reason"))
	check("retrieval shortcut retry never rerolls",draws,core.randomness.snapshot())
func human_retrieval(shell: Control, _actor: String, smoke := false) -> void:
	var living := spawn()
	if not living.ok: return
	await settle_frames(shell)
	var node: CharacterBody3D = core.enemies.placement._bodies[living.actor].node
	node.position = Vector3(0,node.position.y,-1.8)
	effects.apply(living.actor,"damage","health",195)
	await settle_frames(shell)
	mode("press")
	var direction: Vector3 = (node.global_position-shell_owner.view_camera.global_position).normalized()
	shell_owner.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})
	if smoke:
		press("attack"); update(1000000000); update(1000000000); await settle_frames(shell)
		check("retrieval human route actual input confirms death",true,corpse(living.actor).get("ready",false))
		if corpse(living.actor).get("ready",false):
			shell_owner.interaction_targets.synchronize(); await settle_frames(shell); aim_at(living.actor)
			check("retrieval human route normal release opens stock",true,tap().ok and shell_owner.inventory_view.active())
			await settle_frames(shell)
			if DisplayServer.get_name() != "headless": await capture(shell,"retrieval-human-route")
			close_inventory()
		return
	preview_movement = true
	core.gates.release(clock_hold,"player-course"); clock_hold = 0
	var panel := PanelContainer.new(); panel.position = Vector2(16,16); panel.custom_minimum_size = Vector2(370,0)
	var column := VBoxContainer.new(); panel.add_child(column)
	var title := Label.new(); title.text = "TARGET & RETRIEVE"; title.add_theme_font_size_override("font_size",22); column.add_child(title)
	var text := Label.new(); text.text = "Right mouse: finish the enemy ahead.\nAim at its remains; left mouse RELEASE: loot.\n1 Steal · 2 Grab · 3 Info · 4 Talk · [ / ] cycle\nEnter: gameplay cursor · B: inventory\nRemove: take/store · right click: quantity\nInfo reveals no contents. Remains do not block.\n\nControlled absent MAGIC / QUEST / LAW facts.\nActual death, items, capacity and stock UI."; text.add_theme_font_size_override("font_size",14); column.add_child(text)
	var status := Label.new(); column.add_child(status)
	var done := {"value":false}
	var close := Button.new(); close.text = "Finish review"; close.pressed.connect(func(): done.value = true); column.add_child(close)
	shell.add_child(panel)
	while is_instance_valid(shell) and shell.is_inside_tree() and core.snapshot().session == scope and not done.value:
		var gameplay: bool = shell_owner.windows.top().is_empty()
		panel.visible = gameplay
		shell.panel.get_parent().get_parent().visible = not gameplay
		status.text = "Mode: "+core.interactions.mode.capitalize()+"\n"+shell_owner.message if core.gates.hud_visible() else ""
		await shell.get_tree().process_frame
	panel.free(); shell.panel.get_parent().get_parent().show(); preview_movement = false


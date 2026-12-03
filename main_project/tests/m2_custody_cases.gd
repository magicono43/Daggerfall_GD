extends "res://tests/m2_encounter_cases.gd"
## P4 ordinary production loop, fixed input/time and isolated storage only.
const Equal = preload("res://scripts/data/actor_input_formats.gd")

func custody_snapshot() -> Dictionary:
	var state := melee_snapshot()
	state.corpse = core.corpses.persistence.capture_records(core.provider,core.snapshot().session)
	state.interaction = core.interactions.persistence.capture_records(core.provider,core.snapshot().session)
	return state

func compare_branch(expected: Dictionary, label: String) -> void:
	var actual := custody_snapshot()
	for owner in ["actor","world","movement","time","item","rules","npc","corpse","interaction"]:
		check(label+" preserves "+owner,true,Equal.equal_input(expected[owner],actual[owner]))
		if not Equal.equal_input(expected[owner],actual[owner]): observations["mismatch-"+label+"-"+owner] = {"expected":expected[owner],"actual":actual[owner]}
	check(label+" has no temporary delivery",true,core.items.loot._states.is_empty() and core.items.loot._source_keys.is_empty() and core.items.collections._receipts.is_empty() and core.items.collections._delivery_owners.is_empty() and core.interactions._moves.is_empty())

func corpse_contents(actor: String) -> Dictionary:
	var s: Dictionary = core.corpses.access(core.snapshot().session,actor)
	return core.items.collections.projection(core.enemies,{"session":core.snapshot().session,"context":s.corpse},s.container) if s.ok else s

func aim_remains(actor: String) -> void:
	var s: Dictionary = core.corpses.projection(core.snapshot().session,actor)
	var point := Vector3(s.placement.position[0],s.placement.position[1]+0.04,s.placement.position[2])
	var direction: Vector3 = (point-shell.view.camera.global_position).normalized()
	shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})

func activate_edge(down: bool) -> void:
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
	shell.action_input.observe(event); shell.action_input.accept(event); shell.deliver_input()

func open_remains(actor: String) -> bool:
	if shell._focus_hold != 0: shell.focus_changed(true)
	shell.interaction_targets.synchronize(); await frames(2)
	aim_remains(actor)
	activate_edge(true)
	check("P4 Activate press does not open",false,shell.inventory_view.active())
	activate_edge(false); shell.render(); await tick(2)
	shell.advance_actor_presentation(0) # Explicit presentation tick under fixed fixture time.
	check("P4 Activate release opens stock inventory",true,shell.inventory_view.active())
	if not shell.inventory_view.active(): observations.target_failure = {"target":core.interactions.target(),"result":core.interactions.last_result,"corpse":core.corpses.projection(core.snapshot().session,actor)}
	return shell.inventory_view.active()

func close_inventory() -> void:
	var ui: RefCounted = shell.inventory_view
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	if not ui.quantity_draft.is_empty(): ui.cancel_quantity()
	ui.close(); shell.render(); await frames(2)
	check("P4 close releases world lease",true,core.interactions._lease.is_empty())
	shell.advance_actor_presentation(0)
	check("P4 closing releases only inventory simulation hold",true,core.gates.simulation())

func check_released() -> void:
	check("P4 fulfilled ITEM transfers released",true,core.items.collections._receipts.is_empty() and core.items.collections._delivery_owners.is_empty())
	check("P4 fulfilled interaction work released",true,core.interactions._moves.is_empty())
	for s: Dictionary in core.corpses._deaths.values():
		check("P4 fulfilled corpse processing released",true,s.requests.is_empty() and s.cleanup.is_empty() and s.transfers.is_empty() and s.work.is_empty())
	for name in ["_attacks","_targets","_issued","_costs","_practice","_wear_issued","_impulse_issued","_cue_results"]:
		check("P4 preserves physical release "+name,0,core.physical.get(name).size())
	check("P4 preserves practice delivery release",true,core.actors._perception_pending.is_empty() and core.sensing._practice_pending.is_empty())

func target_boundaries(actor: String) -> void:
	var i: RefCounted = core.interactions
	shell.interaction_targets.synchronize(); await frames(2); aim_remains(actor)
	var target: Dictionary = i.target().get("target",{})
	check("P4 actual ray selects corpse",core.corpses.projection(core.snapshot().session,actor).corpse,target.get("id"))
	if target.is_empty(): return
	var rng: Dictionary = core.randomness.snapshot()
	for n in 12:
		core.corpses.projection(core.snapshot().session,actor); corpse_contents(actor)
	i.select_mode("info"); activate_edge(true); activate_edge(false)
	check("P4 Info is query-only",true,i.last_result.ok and not shell.inventory_view.active())
	check("P4 repeated queries/Info draw no RNG",rng,core.randomness.snapshot())
	i.select_mode("grab")
	var camera: Camera3D = shell.view.camera
	var original: Vector3 = camera.global_position
	var hit := Vector3(target.hit[0],target.hit[1],target.hit[2])
	camera.global_position = original+(original-hit).normalized()*6.0
	check("P4 controlled out-of-reach view rejects original target",false,i._current(target))
	camera.global_position = original
	var wall := StaticBody3D.new(); var collision := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(0.15,0.15,0.15); collision.shape = box; wall.add_child(collision); host.add_child(wall)
	wall.global_position = original.lerp(hit,0.5); await frames(2)
	activate_edge(true); activate_edge(false)
	check("P4 controlled real solid obstruction blocks activation","blocked",i.last_result.kind)
	check("P4 obstruction never opens inventory",false,shell.inventory_view.active())
	wall.free(); await frames(2)
	var corpse_id: String = target.id
	var area: Area3D = shell.interaction_targets.instances[corpse_id]
	i.unregister(area); area.free(); shell.interaction_targets.instances.erase(corpse_id)
	shell.interaction_targets.synchronize(); await frames(2)
	check("P4 replaced Area invalidates original incarnation",false,i._current(target))
	check("P4 fresh Area can target same current corpse",corpse_id,i.target().get("target",{}).get("id"))

func malformed_links(state: Dictionary, actor: String) -> void:
	var p := {}
	for pair in [["item","item"],["actor","character"],["world","world"],["movement","movement"],["rules","rules"],["npc","npc"],["corpse","corpse"],["interaction","interaction"]]: p["base/"+pair[1]] = state[pair[0]].payload.duplicate(true)
	var bad: Dictionary = p.duplicate(true)
	bad["base/corpse"].deaths[actor].event.operation = "wrong-confirmed-death"
	check("P4 native links reject malformed death association",false,core.corpses.persistence.save_validate_links(bad).ok)
	bad = p.duplicate(true); bad["base/corpse"].deaths[actor].container = {"category":"container","number":"999"}
	check("P4 native links reject missing custody container",false,core.corpses.persistence.save_validate_links(bad).ok)
	bad = p.duplicate(true)
	var fact: Dictionary = bad["base/item"].loot.values()[0]; fact.empty = not fact.empty
	check("P4 native links reject changed assignment fact",false,core.enemies.persistence.save_validate_links(bad).ok)
	bad = p.duplicate(true)
	bad["base/item"].possessions[0].custody = {"owner":actor,"context":actor,"container":p["base/corpse"].deaths[actor].source.inventory}
	check("P4 ready corpse cannot leave unfinished source custody",false,core.corpses.persistence.save_validate_links(bad).ok)
	var corpse: Dictionary = p["base/corpse"].duplicate(true)
	corpse.deaths[actor].placement.position[0] += 1
	corpse.deaths[actor].placement.sole[0] += 1
	check("P4 cannot restore remains at another horizontal pose",false,core.corpses.persistence.save_validate(corpse).ok)
	bad = p.duplicate(true); bad["base/rules"].owners.enemy.states[actor] = {"phase_ns":0}
	check("P4 defeated actor cannot restore AI cadence",false,preload("res://scripts/combat/npc_native_links.gd").validate(bad,core.actors.definitions).ok)
	var ticket: Dictionary = core.world.native_layout_ticket(p["base/world"].layout)
	check("P4 performed stair pose uses real ground support",true,shell.placement.persistence.validate_pose(p["base/movement"],ticket).ok)
	var unsupported: Dictionary = p["base/movement"].duplicate(true)
	unsupported.player.position[1] += 20
	check("P4 unsupported native ground pose rejects",false,shell.placement.persistence.validate_pose(unsupported,ticket).ok)

func record_branch(label: String) -> Dictionary:
	var identity := await save_named("P4 "+label)
	check("P4 "+label+" generation committed",true,not identity.is_empty())
	if identity.is_empty(): return {}
	var state := custody_snapshot()
	if label == "untouched":
		check("P5 pre-capture drains finalized remains observation",true,not state.corpse.payload.deaths.is_empty() and state.corpse.payload.deaths.values()[0].presentation.get("finalized_text_observed",false))
	for owner in ["actor","world","movement","time","item","rules","npc","corpse","interaction"]: check("P4 settled "+label+" "+owner,true,state[owner].get("ok",false))
	return {"identity":identity,"state":state}

func equipment_continuation() -> void:
	check("P4 stock player inventory opens after empty-corpse load",true,shell.open_inventory().ok)
	shell.render(); shell.advance_actor_presentation(0); await frames(2)
	var ui: RefCounted = shell.inventory_view
	ui.set_mode("equip"); shell.render(); await frames(2)
	var inventory: Dictionary = core.items.collections.projection(core.provider,{"session":core.snapshot().session,"context":ui.context.context},ui.context.inventory)
	var blades: Array = inventory.entries.filter(func(r: Dictionary): return r.kind == "weapon")
	check("P4 acquired ordinary dagger is in player inventory",1,blades.size())
	if blades.is_empty(): await close_inventory(); return
	var id: Dictionary = blades[0].id
	for iteration in 4:
		var item: Dictionary = core.items.inspect(core.snapshot().session,id).record
		var slot: String = ui._equipment.items.get(core.items._id_key(id),{}).get("slot","")
		var outcome: Dictionary = ui.activate(ui._capture(item,ui.context,slot))
		check("P4 stock acquired equipment transition "+str(iteration),true,outcome.get("committed",false) and outcome.ok)
		check("P4 actual equipped state alternates",iteration%2 == 0,core.items.inspect(core.snapshot().session,id).record.state.equipped)
		check("P4 completed stock equipment receipt released",0,core.items.equipment._receipts.size())
		shell.render(); await frames(2)
	await close_inventory()

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	if DisplayServer.get_name() != "headless": RenderingServer.frame_pre_draw.connect(observe_native_cover)
	host.set_physics_process(false)
	host.controller.select_folder(fixture.classic_source)
	check("P4 complete stock composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.publication = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage == "custody-reader":
		var read: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("custody-expected.json")))
		check("P4 writer expectations exist",true,read.ok)
		if not read.ok: return result()
		for label in ["untouched","partial","empty","empty","living"]:
			var branch: Dictionary = read.value.branches[label]
			await load_slot(branch.identity)
			check("P4 cold "+label+" reaches actual readiness",true,core.snapshot().ready)
			if not core.snapshot().ready: return result()
			shell.pause(); shell.render()
			compare_branch(branch.state,"P4 cold "+label)
			var dead: bool = label != "living"
			check("P4 branch living/dead association",dead,core.enemies._defeated.has(read.value.opponent))
			check("P4 corpse count follows branch",1 if dead else 0,core.corpses._deaths.size())
			close_picker(); shell.render()
			if dead:
				check("P4 dead actor has no blocking body",false,core.enemies.placement._bodies.has(read.value.opponent))
				var attacks: int = core.combat._serial
				await tick(8)
				check("P4 dead actor never attacks",attacks,core.combat._serial)
				if label == "partial":
					if DisplayServer.get_name() != "headless":
						aim_remains(read.value.opponent); shell.advance_actor_presentation(0); await capture(host,"p4-cold-partial-world")
					check("P4 cold remaining contents accessible",true,await open_remains(read.value.opponent))
					if shell.inventory_view.active(): await close_inventory()
				if label == "empty": await equipment_continuation()
			else:
				check("P4 pre-death branch living opponent",1,core.enemies.sensory_roster(core.snapshot().session).size())
		# Finish with a defeated nonempty-player branch and real continuation.
		await load_slot(read.value.branches.partial.identity)
		check("P4 continuation load ready",true,core.snapshot().ready)
		if not core.snapshot().ready: return result()
		close_picker(); shell.render()
		var jump: int = shell.ground._jump_sequence
		key(KEY_SPACE,true); await tick(2); key(KEY_SPACE,false); await tick(26)
		check("P4 first cold jump uses a fresh activity identity",true,shell.ground._jump_sequence > jump)
		var position: Vector3 = shell.placement.snapshot().position
		key(KEY_S,true); await tick(5); key(KEY_S,false); await tick(3)
		check("P4 nonempty inventory permits walking",true,shell.placement.snapshot().position.distance_to(position) > 0.01)
		var serial: int = core.player_combat._serial
		await punch()
		check("P4 nonempty inventory permits combat input",true,core.player_combat._serial > serial)
		check("P4 ordinary continuation remains usable",true,core.gates.simulation())
		check("P4 continued save boundary settles",true,await settle_play_boundary())
		var continued := await record_branch("continued")
		check("P4 cold continued generation saves",true,not continued.is_empty())
	else:
		select_control("Start M2 Encounter"); await wait_entry()
		check("P4 ordinary title encounter ready",true,core.snapshot().ready)
		if not core.snapshot().ready:
			observations.entry = core.snapshot(); observations.message = shell.message; observations.terminal = core._receipts; observations.timings = core.provider.timings; return result()
		var scope: String = core.snapshot().session
		var opponent: String = core.enemies.sensory_roster(scope)[0]
		check("P4 loot is assigned before death",2,core.items.counters().possessions)
		check("P4 completed assignment decisions released",true,core.items.loot._states.is_empty() and core.items.loot._source_keys.is_empty())
		check("P4 retained source fact",1,core.items.loot._assigned.size())
		check("P4 real fact composition accepts ordinary possessions",true,core.provider.encounter._context(scope).ok)
		var branches := {"living":await record_branch("living")}
		if branches.living.is_empty(): return result()
		close_picker(); shell.render()
		key(KEY_X,true); await tick(); key(KEY_X,false); await tick(12)
		core.corpses.faults.after_transfer = true # Failure-only seam after actual custody commits.
		for attempt in 100:
			if core.enemies._defeated.has(opponent) or core.snapshot().status == "dead" or not core.gates.simulation(): break
			face_enemy(opponent); key(KEY_W,true); await tick(2); key(KEY_W,false); await tick()
			await punch(true)
		check("P4 actual stock punches defeat rat",true,core.enemies._defeated.has(opponent))
		if not core.enemies._defeated.has(opponent):
			observations.kill = {"state":core.snapshot(),"message":shell.message,"player":core.actors.vital_projection(scope,"player"),"enemy":core.actors.vital_projection(scope,opponent)}; return result()
		await frames(4); await tick(30)
		check("P4 controlled interruption preserves confirmed death",true,core.actors.death_fact_current(scope,opponent,core.enemies._defeated[opponent].event))
		check("P4 actual partial corpse handoff remains inaccessible","controlled-after-transfer",core.corpses.projection(scope,opponent).reason)
		var pending_state: Dictionary = core.corpses.projection(scope,opponent)
		var pending_items: Dictionary = core.items._possessions.duplicate(true)
		await save_named("P4 required corpse work pending",false)
		check("P4 failed pending capture preserves committed custody",pending_items,core.items._possessions)
		if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
		shell.render(); core.corpses.faults.clear()
		var pending_rng: Dictionary = core.randomness.snapshot()
		select_control("Retry remains preparation")
		check("P4 stock retry finishes only remaining corpse work",true,core.corpses.access(scope,opponent).ok)
		check("P4 corpse retry keeps same remains",pending_state.corpse,core.corpses.projection(scope,opponent).corpse)
		check("P4 corpse retry draws no loot",pending_rng,core.randomness.snapshot())
		close_picker(); shell.render()
		check("P4 actual corpse ready",true,core.corpses.access(scope,opponent).ok)
		if not core.corpses.access(scope,opponent).ok:
			var remains: Dictionary = core.corpses.projection(scope,opponent)
			observations.placement_probe = core.enemies.placement.place_corpse(core.corpses,remains)
			var shape := BoxShape3D.new(); shape.size = Vector3(remains.policy.radius*2,remains.policy.height,remains.policy.radius*2)
			var sole := Vector3(remains.source.pose.sole[0],remains.source.pose.sole[1],remains.source.pose.sole[2])
			var query: PhysicsShapeQueryParameters3D = core.enemies.placement._query(shape,sole+Vector3.UP*(remains.policy.height*0.5+0.01))
			observations.obstruction = []
			for hit: Dictionary in core.enemies.placement.assembly.placement_space(remains.source.layout_ticket).intersect_shape(query,8): observations.obstruction.append({"path":str(hit.collider.get_path()),"class":hit.collider.get_class(),"position":str(hit.collider.global_position)})
		check("P4 required combat settles",true,await settle_play_boundary())
		branches.untouched = await record_branch("untouched")
		if branches.untouched.is_empty():
			observations.corpse = core.corpses.projection(scope,opponent); return result()
		check_released()
		malformed_links(branches.untouched.state,opponent)
		close_picker(); shell.render()
		await target_boundaries(opponent)
		if not await open_remains(opponent): return result()
		var ui: RefCounted = shell.inventory_view
		check("P4 real remote pane",core.corpses.access(scope,opponent).container,ui.context.remote.inventory)
		check("P4 inventory holds simulation",false,core.gates.simulation())
		check("P4 inventory hides HUD",false,shell.vitals_view.is_visible_in_tree())
		check("P4 open world lease blocks capture",false,core.interactions.persistence.capture_records(core.provider,scope).ok)
		var entries: Array = corpse_contents(opponent).entries
		var arrows: Dictionary = entries.filter(func(r: Dictionary): return r.kind == "ammo")[0]
		check("P4 real constructor supplies splittable stack",true,arrows.quantity > 1)
		if arrows.quantity <= 1: return result()
		var before_rng: Dictionary = core.randomness.snapshot()
		var target: Dictionary = ui._capture(arrows,ui.context.remote)
		ui.open_quantity(target); shell.render(); await frames(2)
		if DisplayServer.get_name() != "headless":
			check("P4 quantity has stock focus",true,ui._quantity.has_focus())
			check("P4 quantity editor is inside display",true,host.get_viewport_rect().encloses(ui._quantity.get_global_rect()))
			check("P4 quantity panel is inside display",true,host.get_viewport_rect().encloses(ui._quantity_surface.panel.get_global_rect()))
			await capture(host,"p4-stock-quantity")
		var prompt: String = ui.quantity_draft.prompt
		var moved: Dictionary = ui.submit_quantity(1,false,prompt)
		check("P4 stock exact partial retrieval commits",true,moved.get("committed",false))
		check("P4 remainder keeps source identity",arrows.quantity-1,core.items.inspect(scope,arrows.id).record.quantity)
		check("P4 repeated quantity cannot commit",false,ui.submit_quantity(1,false,prompt).get("committed",false))
		check("P4 retrieval uses no RNG",before_rng,core.randomness.snapshot())
		if DisplayServer.get_name() != "headless": await capture(host,"p4-stock-partial-loot")
		await close_inventory(); check_released()
		var obsolete := {"session":scope,"context":target.context,"request":target.request,"action":"transfer","id":target.id,"quantity":1,"destination":target.destination,"mode":"automatic"}
		check("P4 closed lease rejects old transfer",false,core.interactions.transfer(core.provider,obsolete,int(target.item_revision)).ok)
		branches.partial = await record_branch("partial")
		if branches.partial.is_empty(): return result()
		close_picker(); shell.render()
		# Reopen, retrieve/deposit through the actual stock handler repeatedly;
		# temporary record counts must return to zero after every transfer.
		if not await open_remains(opponent): return result()
		var blade: Dictionary = corpse_contents(opponent).entries.filter(func(r: Dictionary): return r.kind == "weapon")[0]
		for iteration in 8:
			var current: Dictionary = core.items.inspect(scope,blade.id).record
			var pane: Dictionary = ui.context.remote if current.custody.container != ui.context.inventory else ui.context
			var selected: Dictionary = ui._capture(current,pane)
			var transfer: Dictionary = ui.activate(selected)
			check("P4 repeat transfer commits "+str(iteration),true,transfer.get("committed",false))
			check("P4 stale selected item rejects",false,ui.activate(selected).get("committed",false))
			check_released(); shell.render(); await frames(2)
		for item: Dictionary in corpse_contents(opponent).entries:
			var selected: Dictionary = ui._capture(item,ui.context.remote)
			var transfer: Dictionary
			if item.kind == "ammo":
				ui.open_quantity(selected); shell.render(); await frames(2)
				transfer = ui.submit_quantity(int(item.quantity),true,ui.quantity_draft.prompt)
				check("P4 explicit Fit reports maximum supported remainder",item.quantity,transfer.get("fitting",{}).get("quantity"))
			else: transfer = ui.activate(selected)
			check("P4 empty remaining contents through stock handler",true,transfer.get("committed",false))
			shell.render(); await frames(2)
		await close_inventory(); check_released()
		check("P4 empty marker retained",true,core.corpses.projection(scope,opponent).empty)
		check("P4 empty source remains assigned",1,core.items.loot._assigned.size())
		branches.empty = await record_branch("empty")
		if branches.empty.is_empty(): return result()
		write(sandbox.path_join("custody-expected.json"),Bundle.json_bytes({"branches":branches,"opponent":opponent}).get_string_from_utf8())
	shell.request_quit(); shell.render(); select_control("Discard and Quit")
	return result()

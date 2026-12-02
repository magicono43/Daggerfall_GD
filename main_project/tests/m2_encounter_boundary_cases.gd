extends "res://tests/m2_encounter_cases.gd"
## Only required-content preflight and actual late placement failure are selected.
func result() -> Dictionary:
	var r := super.result(); r.stage = "encounter-boundaries"; return r
func run(h: Control, fixture: Dictionary) -> Dictionary:
	var selected := fixture.duplicate(true); selected.stage = "encounter-writer"
	return await super.run(h,selected)
func additional_checks(identity: Dictionary, state: Dictionary) -> void:
	var probe := preload("res://tests/m2_persistence_boundary_cases.gd").new()
	probe.host = host; probe.shell = shell; probe.core = core; probe.sandbox = sandbox
	probe.checks = checks; probe.observations = observations; probe.stage = "p3-required-content"
	# This helper creates only an integrity-valid negative copy, never a successful
	# generation or phase provider. Actual source generation came from live play.
	await probe.invalid_required_source(identity)
	check("P3 invalid content preserves live AI too",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(state,melee_snapshot()))
	var hold: int = core.gates.acquire("p3-independent-boundary","",["simulation"])
	# Focus this failure on the continued NPC volume (after real player placement),
	# so its shared support-kernel qualification cannot hide a blocked capsule.
	var centre: Array = state.movement.payload.npcs.values()[0].position
	var blocker := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(0.2,0.2,0.2); shape.shape = box; blocker.add_child(shape)
	var original := {}
	var inject := func(_ticket: Dictionary):
		if blocker.get_parent() == null:
			original.merge(core.ticket(),true); host.add_child(blocker)
			blocker.position = Vector3(centre[0],centre[1],centre[2])
	shell.dungeon_assembly.geometry_committed.connect(inject)
	await load_slot(identity)
	shell.dungeon_assembly.geometry_committed.disconnect(inject); blocker.free()
	check("P3 actual late placement failure stays covered",true,not core.snapshot().ready and core.snapshot().application == "recovery")
	var outcome: Dictionary = core._receipts[core.last_intent.id].result
	check("P3 actual obstructed NPC capsule rejects",true,str(outcome.get("reconstruction_failure",{}).get("reason","")).contains("NPC pose") and str(outcome.get("reconstruction_failure",{}).get("reason","")).contains("blocked"))
	check("P3 late failure retires partial actual owners",true,core.actors._actors.is_empty() and core.enemies._actors.is_empty() and shell.dungeon_assembly._committed.is_empty())
	check("P3 obsolete readiness callback rejects",false,core.complete_readiness(original,{"ok":true,"services":[]}))
	shell.render()
	check("P3 independent recovery controls visible",true,host.panel.is_visible_in_tree() and is_instance_valid(button("Return to Main Menu")))
	if DisplayServer.get_name() != "headless": await capture(host,"p3-covered-placement-recovery")
	check("P3 independent hold survived failure",true,core.gates._holds.has(hold))
	check("P3 safe return to menu",true,core.recover_menu()); shell.render()
	await load_slot(identity)
	check("P3 healthy actual native retry succeeds",true,core.snapshot().ready)
	if core.snapshot().ready:
		shell.pause(); shell.render()
		check("P3 healthy retry retains all saved owners",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(state,melee_snapshot()))
	check("P3 retry preserves independent hold",true,core.gates._holds.has(hold))
	core.gates.release(hold,"p3-independent-boundary")

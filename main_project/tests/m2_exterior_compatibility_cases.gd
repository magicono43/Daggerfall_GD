extends "res://tests/native_room_cases.gd"
## One legacy exterior route. Initial actor/content/equipment use the labelled
## historical source fixture; publication and usable restoration use real owners.
## This selection skips historical combat/reconstruction/completion matrices.
func publication_probe_enabled() -> bool: return false
func review_player(host: Control, fixture: Dictionary) -> Dictionary:
	var geometry: Dictionary = await prepare_real_geometry(host)
	check("exterior source real LOC and WORLD ready",true,geometry.get("ok",false))
	if not geometry.get("ok",false): observations.geometry = geometry; return terminal(fixture)
	var blade := grant("dfu-item-113")
	check("exterior source actual ITEM constructed",true,blade.ok)
	if not blade.ok: return terminal(fixture)
	check("exterior source actual equipment committed",true,execute(blade.record,"equip","right-hand").ok)
	var allocated: Dictionary = core.saves.new_target("Legacy exterior compatibility")
	var published: Dictionary = await core.saves.publish(core.saves.save_request(allocated.target)) if allocated.ok else allocated
	check("exterior real publication committed",true,published.get("committed",false))
	if not published.get("committed",false): observations.publication = published; return terminal(fixture)
	var selected: Dictionary = core.saves.load_selection(published.identity,core.saves.publication_catalog().revision())
	check("exterior exact committed selection",true,selected.ok)
	var original_world: Dictionary = core.world.projection(scope).state
	var original_character: Dictionary = core.actors.persistence.capture_records(core.provider,scope).payload
	var original_items: Dictionary = core.items.persistence.capture_native_checkpoint(core.provider,scope).payload
	var original_position: Vector3 = shell_owner.placement.snapshot().position
	# Same production provider selected by ordinary startup; no successful phase
	# or completion result is replaced by a fixture callback.
	core.provider = preload("res://scripts/session/m2_entry_provider.gd").new(shell_owner)
	var request: Dictionary = shell_owner.request("load",selected.selection)
	check("exterior native load admitted","pending",request.kind)
	for i in 1800:
		if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
		if not core.busy(): break
		await host.get_tree().physics_frame
	check("legacy exterior usable completion",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.load = core._receipts.get(core.last_intent.id,{}); return terminal(fixture)
	scope = core.snapshot().session
	check("exterior context unchanged",original_world,core.world.projection(scope).state)
	check("exterior saved capsule centre",original_position,shell_owner.placement.snapshot().position)
	check("exterior saved character facts",original_character,core.actors.persistence.capture_records(core.provider,scope).payload)
	check("exterior saved possessions and custody",original_items,core.items.persistence.capture_native_checkpoint(core.provider,scope).payload)
	check("exterior retains combat configuration",true,core.player_combat.available() and core.physical.available())
	check("exterior does not become walking scenario",false,shell_owner.m2_walking())
	check("exterior real inventory usable",true,shell_owner.open_inventory().ok)
	shell_owner.inventory_view.close()
	core.gates.release(clock_hold,"player-course")
	var before: Vector3 = shell_owner.placement.snapshot().position
	var event := InputEventKey.new(); event.keycode = KEY_W; event.physical_keycode = KEY_W; event.pressed = true
	host.get_viewport().push_input(event)
	for i in 12: await host.get_tree().physics_frame
	event = InputEventKey.new(); event.keycode = KEY_W; event.physical_keycode = KEY_W; event.pressed = false
	host.get_viewport().push_input(event)
	check("exterior restored walking works",true,shell_owner.placement.snapshot().position.distance_to(before) > 0.01)
	shell_owner.pause()
	var settled: Dictionary = shell_owner.ground.retry_activity()
	check("exterior actual performed work settled",true,settled.get("ok",false))
	allocated = core.saves.new_target("Legacy exterior saved again")
	var again: Dictionary = await core.saves.publish(core.saves.save_request(allocated.target)) if allocated.ok else allocated
	check("exterior production re-save committed",true,again.get("committed",false))
	check("exterior re-save retains character",published.identity.character,again.get("identity",{}).get("character"))
	shell_owner.request_quit(); shell_owner.render()
	check("exterior normal shutdown confirms","confirmation",shell_owner.quit_phase)
	for control in host.panel.find_children("*","Button",true,false):
		if control.text == "Discard and Quit": control.pressed.emit(); break
	check("exterior normal shutdown retires session",true,core.snapshot().session.is_empty())
	return terminal(fixture)

func terminal(fixture: Dictionary) -> Dictionary:
	var r: Dictionary = super.terminal(fixture)
	r.fixture = "m2-persistence-v1"; r.stage = "exterior"
	return r

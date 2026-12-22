extends "res://tests/ph_population_opening_cases.gd"
## Short cave walk, input at the live rat and its own corpse, cold reload.
## Retain the population fixture's fixed simulation ticks for reproducible aim.
var inspected := ""
var hud: Control

func result() -> Dictionary:
	var report := super.result()
	report.fixture = "ph-hud-v1"
	return report

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core
	sandbox = fixture.sandbox; stage = fixture.stage
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	host.controller.select_folder(fixture.classic_source)
	check("subject composition",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	host.set_physics_process(false)
	if stage == "subjects-reader":
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("empty-rat.json")))
		await load_slot(saved.identity)
		check("cold rat save ready",true,core.snapshot().ready)
		if not core.snapshot().ready: return result()
		hud = shell.gameplay_hud
		await tick(2)
		check("restored dismissal belongs to saved death",true,core.corpses.empty_dismissed(core.snapshot().session,saved.actor))
		await check_silence(saved.actor)
	else:
		start_scenario(population_route(),population_outfit); await wait_entry(); await frames(5)
		check("stock scenario ready",true,core.snapshot().ready)
		if not core.snapshot().ready: return result()
		hud = shell.gameplay_hud
		await tick(32)
		await population_gameplay()
		check("actual live description reached",false,inspected.is_empty())
		check("body capture reached",true,FileAccess.file_exists(sandbox.path_join("empty-rat.json")))
	await return_title()
	return finish_population()

func select_and_click(code: Key) -> Dictionary:
	# This course owns fixed simulation ticks. Deliver the viewport's pending
	# input edges without advancing the actors between the four observations.
	var previous: String = core.interactions.mode
	var prior_count: int = hud.submitted
	for pressed in [true,false]:
		key(code,pressed); shell.deliver_input(); await frames(1)
	var selected: String = core.interactions.mode
	check("only actual mode changes submit "+selected,prior_count+int(previous!=selected),hud.submitted)
	if previous != selected:
		var label := "dialogue" if selected == "talk" else selected
		check("actual mid-screen mode "+selected,"Interaction is now in "+label+" mode.",hud.notices.announcement.get("text"))
	var target: Dictionary = core.interactions.target().get("target",{})
	var submitted: int = hud.submitted
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
		event.position = host.controller.providers.view_composition.world_center()
		host.get_viewport().push_input(event); shell.deliver_input(); await frames(2)
	var response: Dictionary = core.interactions.last_result.duplicate(true)
	if response.get("reason") == "": check("quiet click submits no HUD notice "+str(code),submitted,hud.submitted)
	observations.get_or_add("clicks",[]).append({"mode":core.interactions.mode,"target":target.get("id"),"distance":target.get("distance"),"response":response,"rows":hud.notices.rows()})
	return response

func punch(down := false) -> void:
	if inspected.is_empty():
		await frames(3)
		var target: Dictionary = core.interactions.target().get("target",{})
		if target.get("category") == "npc":
			inspected = target.id
			var before: Dictionary = core.randomness.snapshot()
			for code in [KEY_2,KEY_3,KEY_4,KEY_1]:
				var reply := await select_and_click(code)
				if code == KEY_1:
					check("quiet terminal theft refusal",["blocked","mode_unavailable",""],[reply.get("kind"),reply.get("notice_key"),reply.get("reason")])
					check("Steal mode announcement survives click","Interaction is now in steal mode.",hud.notices.announcement.get("text"))
					continue
				check("live public rat "+str(code),["enemy","You see a Rat."],[reply.get("notice_key"),reply.get("reason")])
				check("rat reaches actual top popup "+str(code),true,"You see a Rat." in hud.notices.rows())
				if code == KEY_2 and DisplayServer.get_name() != "headless": await capture(host,"live-rat")
			check("descriptions do not roll",before,core.randomness.snapshot())
			check("live target has no loot window",false,shell.inventory_view.active())
			key(KEY_2,true); await frames(1); key(KEY_2,false)
	await super.punch(down)

func aim_body(actor: String) -> bool:
	shell.interaction_targets.synchronize(); await frames(2); aim_remains(actor); await frames(3)
	var actual: Dictionary = core.interactions.target().get("target",{})
	check("aimed at this exact death",actor,actual.get("actor"))
	return actual.get("actor") == actor

func check_silence(actor: String) -> void:
	if not await aim_body(actor): return
	for code in [KEY_3,KEY_2,KEY_1,KEY_4]:
		var reply := await select_and_click(code)
		check("dismissed body stays quiet "+str(code),["handled","",false],[reply.get("kind"),reply.get("reason"),shell.inventory_view.active()])

func population_combat_complete(defeated: Array) -> void:
	var actor: String = defeated[0]
	check("inspected actor became the corpse",actor,inspected)
	var corpse: Dictionary = core.corpses.projection(core.snapshot().session,actor)
	var point := Vector3(corpse.placement.position[0],corpse.placement.position[1]+0.45,corpse.placement.position[2])
	var path: Array = routes.plan(point,0.95)
	if not path.is_empty(): check("walk to remains",true,await walk_population_path(path))
	if not await aim_body(actor): return
	for index in 2:
		var info := await select_and_click(KEY_3)
		check("repeat corpse Info "+str(index),["body","You see a dead Rat.",false],[info.get("notice_key"),info.get("reason"),shell.inventory_view.active()])
		check("dead rat popup",true,"You see a dead Rat." in hud.notices.rows())
		if index == 0 and DisplayServer.get_name() != "headless": await capture(host,"rat-body")
	check("real remains are empty",0,corpse_contents(actor).entries.size())
	var empty := await select_and_click(KEY_2)
	check("first empty attempt",["empty","The body has no treasure."],[empty.get("notice_key"),empty.get("reason")])
	check("empty feedback visible",true,"The body has no treasure." in hud.notices.rows())
	if DisplayServer.get_name() != "headless": await capture(host,"empty-body")
	await check_silence(actor)
	if not await settle_play_boundary(): check("settled capture",true,false); return
	var identity := await save_named("Dismissed rat")
	if not identity.is_empty(): write(sandbox.path_join("empty-rat.json"),JSON.stringify({"actor":actor,"identity":identity}))

extends "res://tests/created_entry_cases.gd"
## Real New Game, the ordinary entrance and a fresh Load with the new weapon.
var race_id: String
var outside_pose := {}

func exercise(audit: RefCounted) -> void:
	if not await prepare_title(audit): return
	race_id = audit.fixture.doll_race
	shell.focus_changed(true)
	if stage=="created-doll-read":
		var saved: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("created-save.json"))).value
		await load_slot(saved.identity)
		check("same character restored",saved.identity.character,core.saves.current_character())
		if not core.snapshot().ready or not await inspect_views("restored"): return
		await return_title()
		await settle()
		observations.created_complete = select_control("Quit")
		return
	if not await toggle_start(true): return
	button("New Game").grab_focus()
	if not await build("list","class-00",race_id) or not await submit_game(): return
	if not await inspect_views("outside"): return
	var doors := preload("res://tests/ph_crossing_cases.gd").new()
	doors.host = host
	doors.shell = shell
	doors.core = core
	doors.sandbox = sandbox
	doors.stage = stage
	doors.observations = observations
	doors.doorway = core.world._state.traversal.doorway
	if not await enter_from_outside(doors,false,true) or not await inspect_views("inside"): return
	observations.created_complete = await write_character()

func inspect_views(label: String) -> bool:
	var scope: String = core.snapshot().session
	var hold: int = core.gates.acquire("doll-review",scope,["simulation"])
	var place: Dictionary = core.world.presence(scope)
	var actor: Dictionary = core.actors.appearance_projection(scope,core.player_actor)
	check(label+" committed location",["exterior" if label=="outside" else "dungeon",[109,158]], [place.get("area"),place.get("pixel")])
	check(label+" untransformed identity",[race_id,"female",false],[actor.race,actor.gender,actor.has("form")])
	var art: RefCounted = host.controller.providers.inventory_art
	var sample := {"actor":actor,"region":place.region,"before":art.measurements.duplicate()}
	observations[label] = sample
	var before := inspection_facts(scope)
	await tap(KEY_N)
	var sheet: Control = shell.character_view
	if not sheet.active() or not sheet.model.pose.get("ok",false): return false
	var pose: Dictionary = sheet.model.pose
	sample.merge({"build_us":pose.build_usec,"builds":art.doll_compositor.builds,"art":art.measurements.duplicate(),"keys":art._doll_sources.keys()})
	var portrait: TextureRect = sheet._canvas.get_node("PaperDoll")
	var file := "SCBG00I0.IMG" if label=="outside" else "SCBG07I0.IMG"
	var source: Image = art.classic.paperdoll_image(file).image
	check(label+" expected file",file,pose.background_file)
	check(label+" native image",Vector2i(125,198),source.get_size())
	sample.file = pose.background_file
	sample.provenance = art.doll_source(file).provenance
	check(label+" native sheet",Rect2(200,8,110,184),portrait.get_rect())
	await inspect_pixels(label+"-sheet",portrait,source)
	await tap(KEY_TAB)
	check(label+" sheet keyboard focus",true,sheet.buttons.history.get_theme_stylebox("focus").border_width_left>0)
	await tap(KEY_ESCAPE)
	await tap(KEY_B)
	var inv: RefCounted = shell.inventory_view
	if not inv.active() or not inv._pane_nodes.has("paperdoll"): return false
	var doll: Control = inv._pane_nodes.paperdoll
	check(label+" shared foreground and background",true,doll.pose.texture==pose.texture)
	check(label+" native inventory",Rect2(49,13,110,184),doll.get_rect())
	await inspect_pixels(label+"-inventory",doll,source)
	var index: int = pose.hits.find(0)
	check(label+" occupied item",true,index>=0 and doll.hit(Vector2(index%110,index/110))==0)
	check(label+" empty background",-1,doll.hit(Vector2.ZERO))
	if label=="outside":
		outside_pose = pose
	elif label=="inside":
		check("unchanged equipped layers",outside_pose.entries,pose.entries)
		check("unchanged pixel ownership",true,outside_pose.hits==pose.hits)
		check("new location rebuilds exactly once",observations.outside.builds+1,sample.builds)
		check("only new background decoded",sample.before.baseline_decodes+1,sample.art.baseline_decodes)
	else:
		check("equipped weapon restored",true,"right-hand" in pose.draw_order)
	var input: RefCounted = shell.action_input
	var old: int = input.selected_controller
	input._connected[42] = true
	input.selected_controller = 42
	joy(JOY_BUTTON_DPAD_RIGHT,true)
	joy(JOY_BUTTON_DPAD_RIGHT,false)
	await settle()
	check(label+" inventory controller focus",true,inv.navigation_focus and host.get_viewport().gui_get_focus_owner() in inv.buttons.values())
	input._connected.erase(42)
	input.selected_controller = old
	check(label+" inspection read only",true,before==inspection_facts(scope))
	check(label+" idle, focus and sharing reuse pose",sample.builds,art.doll_compositor.builds)
	if label=="inside":
		inv.buttons["mode-equip"].pressed.emit()
		await settle()
		var weapon: Dictionary = possessions().filter(func(r): return r.profile==expected_weapon)[0]
		var key_: String = "item-carried-"+weapon.id.category+"-"+weapon.id.number
		if not inv.buttons.has(key_): return false
		await mouse_click(inv.buttons[key_])
		var next: Control = inv._pane_nodes.paperdoll
		check("weapon equipped",true,core.items.inspect(scope,weapon.id).record.state.equipped)
		check("one new composition",sample.builds+1,art.doll_compositor.builds)
		var hand: int = next.pose.draw_order.find("right-hand")
		var hit: int = next.pose.hits.find(next.pose.entries.find_custom(func(e): return e.id==weapon.id))
		check("visible weapon owns changed pixel",true,hand>=0 and hit>=0 and next.pose.entries[next.hit(Vector2(hit%110,hit/110))].id==weapon.id)
		sample.equipped_us = next.pose.build_usec
		await inspect_pixels("equipped",next,source)
	await tap(KEY_ESCAPE)
	check(label+" returns to play",true,shell.windows.top().is_empty())
	if label=="inside":
		await tap(KEY_N)
		check("reopened sheet sees new weapon",true,"right-hand" in sheet.model.pose.draw_order)
		await tap(KEY_ESCAPE)
		await tap(KEY_B)
		check("reopened inventory retains new pose",sample.builds+1,art.doll_compositor.builds)
		await tap(KEY_ESCAPE)
	core.gates.release(hold,"doll-review")
	return true

func inspect_pixels(label: String, node: Control, source: Image) -> void:
	const Pixels = preload("res://tests/pointer_focus_cases.gd")
	var screen: Image = await Pixels.frame(self,label)
	var native: Image = node.pose.image if node.has_method("hit") else node.texture.get_image()
	for p in [Vector2i.ZERO,Vector2i(109,0),Vector2i(0,183),Vector2i(109,183),Vector2i(103,104),Vector2i(6,24)]:
		var expected_pixel: Color = source.get_pixelv(p+Vector2i(8,7))
		var key_: String = label+str(p)
		check(key_+" classic crop",expected_pixel,native.get_pixelv(p))
		if node.has_method("hit"): check(key_+" no gear",-1,node.hit(p))
		if screen!=null:
			var at: Vector2 = node.get_global_transform_with_canvas()*(Vector2(p)+Vector2(0.5,0.5))
			check(key_+" screen",expected_pixel.to_html(false),screen.get_pixelv(Vector2i(at)).to_html(false))

func inspection_facts(scope: String) -> Array:
	return [core.calendar.query().timestamp,core.actors.appearance_projection(scope,core.player_actor),
		core.actors.protection.projection(scope,core.player_actor),possessions().duplicate(true)]

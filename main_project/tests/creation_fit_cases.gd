extends "res://tests/created_entry_cases.gd"
## Focused full-window stock creator test through New Game.
const SIZES := [Vector2i(640,480),Vector2i(1280,800),Vector2i(1366,768),Vector2i(1920,1080)]

func resize_to(pixels: Vector2i) -> void:
	var window := host.get_window()
	window.size = pixels
	if DisplayServer.get_name() == "headless": window.content_scale_size = pixels
	await settle()
	await settle()

func full_page(label: String) -> bool:
	var size := host.get_viewport_rect().size
	var extent := Vector2(320,200)*minf(size.x/320,size.y/200)
	var rect: Rect2 = view._page.get_global_rect()
	var correct := rect.size.distance_to(extent) < 1.5 and rect.get_center().distance_to(size/2) < 1.5
	check(label+" centered at native aspect",true,correct)
	check(label+" shell has no scrolling",false,host.panel.get_parent().get_v_scroll_bar().visible or host.panel.get_parent().get_h_scroll_bar().visible)
	if not correct: observations.fit_failure = [label,str(size),str(rect)]
	return correct

func point_click(point: Vector2, wheel := 0, double := false) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	host.get_viewport().push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = wheel if wheel else MOUSE_BUTTON_LEFT
		event.position = point
		event.double_click = double and pressed
		event.pressed = pressed
		host.get_viewport().push_input(event,true)
	await settle()

func hit(id: String) -> bool:
	var item: Button = view._buttons.get(id)
	var available := is_instance_valid(item) and item.is_visible_in_tree() and not item.disabled and host.get_viewport_rect().has_point(item.get_global_rect().get_center())
	check("visible "+id,true,available)
	if not available:
		observations.failed_control = [id,view.navigation.step_id(),view.notice,view._buttons.keys()]
		return false
	await mouse_click(item)
	return true

func capture_page(label: String) -> void:
	if DisplayServer.get_name() != "headless": await creator.image(host,"fit-"+label+".png")

func race_page() -> bool:
	var generation: int = view._render_generation
	var unchanged: Dictionary = view.owner.projection()
	var samples := []
	observations.fit = samples
	for target in SIZES:
		await resize_to(target)
		var label := "race "+str(target)
		samples.append([str(target),str(host.get_window().size),str(host.size),str(view._page.get_global_rect()),view._render_generation-generation])
		if target.x == 1366: await capture_page("race")
		check(label+" client size",str(target),str(host.get_window().size))
		if not full_page(label): return false
		check(label+" no redraw of controls",generation,view._render_generation)
		check(label+" no draft change",true,Equal.equal_input(unchanged,view.owner.projection()))
	var screen: Control = view._page_frame
	await mouse_click(screen.menu_button)
	check("menu tab opens",true,screen.menu.visible)
	await capture_page("menu")
	check("Close above the first action",true,screen._close.get_global_rect().end.y <= screen.scroll.global_position.y)
	if not screen.menu.visible: return false
	await tap(KEY_ESCAPE)
	check("cancel menu stays in draft",true,view.active() and not screen.menu.visible)
	var point := Vector2(-1,-1)
	for y in range(199,167,-1):
		for x in range(320):
			var race: String = view.inputs.race_at(Vector2(x,y))
			if not race.is_empty() and view.inputs.race_at(Vector2(x+2,y-2)) == race:
				point = Vector2(x+1,y-1)
				break
		if point.x >= 0: break
	check("actual southern province",true,point.x >= 0)
	if point.x < 0: return false
	var province: String = view.inputs.race_at(point)
	await point_click(view._page.get_global_transform_with_canvas()*(point*2+Vector2.ONE))
	check("mapped southern click",province,view.career_view.candidate)
	await capture_page("confirmation")
	if not await hit("confirm/no"): return false
	return view.active() and view.career_view.candidate.is_empty()

func stage_at(hook: String, index: int, picture := "") -> bool:
	await settle()
	if not view.active(): return false
	var actual: String = view.navigation.step().hook
	check("arrived at "+hook,hook,actual)
	if actual != hook:
		observations.fit_failure = [hook,actual,view.notice,view._buttons.keys()]
		return false
	var previous: Control = view._page
	var focused := host.get_viewport().gui_get_focus_owner()
	var token: Dictionary = view.owner.token()
	var generation: int = view._render_generation
	await resize_to(SIZES[index])
	if not picture.is_empty(): await capture_page(picture)
	if not full_page(hook): return false
	check(hook+" retains controls and focus",true,view._page == previous and view._render_generation == generation and host.get_viewport().gui_get_focus_owner() == focused)
	check(hook+" retains draft",true,token == view.owner.token())
	check(hook+" clear play surface",false,view._page_frame.menu.visible)
	if view._page_frame.menu.visible:
		observations.fit_failure = [hook,view.notice,shell.message]
		return false
	return true

func options() -> bool:
	await tap(KEY_F1)
	var opened: bool = view._page_frame.menu.visible
	check("F1 opens on "+str(view.navigation.step().hook),true,opened)
	return opened

func route_pages() -> bool:
	if not await options() or not await hit("province/breton") or not await hit("confirm/yes"): return false
	if not await stage_at("gender",0,"gender") or not await hit("gender/female"): return false
	if not await stage_at("class_method",1) or not await hit("choice/questionnaire"): return false
	if not await stage_at("questionnaire",2,"questions"): return false
	var animation: Node = view.career_view.questionnaire_runtime
	if not await options(): return false
	await tap(KEY_A)
	check("menu blocks underlying answer shortcut",0,animation.answer_submissions)
	await tap(KEY_ESCAPE)
	await tap(KEY_A)
	await resize_to(SIZES[0])
	var until := Time.get_ticks_msec()+7000
	while animation.playing and Time.get_ticks_msec() < until: await host.get_tree().process_frame
	await settle()
	check("one answer and one cue across resize",[1,1,1],[animation.answer_submissions,animation.ignite_submissions,view.career_view.question_position])
	if animation.playing or not await options() or not await hit("direct-route"): return false
	if not await stage_at("class",2,"picker"): return false
	if not await hit("preset/class-00"): return false
	await tap(KEY_ENTER)
	if not await hit("confirm/no"): return false
	var item: Button = view._buttons.get("preset/class-00")
	if not is_instance_valid(item): return false
	await point_click(item.get_global_rect().get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	check("wheel scrolls class list",true,view.career_view.picker_scroll > 0)
	await tap(KEY_END)
	var last: Button = view._buttons["preset/custom"]
	last.grab_focus()
	await tap(KEY_END)
	var old_index: int = view.career_view.picker_scroll
	if not await stage_at("class",0): return false
	check("scroll retained at last row",true,old_index > 0 and view.career_view.picker_scroll == old_index and last.has_focus())
	await point_click(last.get_global_rect().get_center(),0,true)
	return await stage_at("custom",1,"custom")

func custom_pages() -> bool:
	if not await hit("skill/primary/0") or not await stage_at("custom",2): return false
	check("nested skill list",true,not view.career_view.skill_slot.is_empty())
	await tap(KEY_ESCAPE)
	for panel in [1,2,3,4]:
		if not await hit("custom/panel/"+str(panel)): return false
		if not await stage_at("custom",panel%3): return false
		check("custom panel "+str(panel),panel,view.career_view.custom_tab)
		if panel in [1,2]:
			if not await hit("traits/add") or not await stage_at("custom",0,"advantages" if panel == 1 else ""): return false
			check("nested trait list","category",view.career_view.trait_stage)
			await tap(KEY_ESCAPE)
			if panel == 1:
				if not await options() or not await hit("back"): return false
			elif not await hit("custom/close-panel"): return false
		else:
			await tap(KEY_ESCAPE)
		check("panel closed",0,view.career_view.custom_tab)
	# Use the same validated custom-career setup as the native entry course.
	var local := Custom.initial(view.inputs.policy,view.owner.token().id+"/custom")
	configure_custom(local)
	local.tiers = view.inputs.preset("class-00").tiers.duplicate(true)
	if not action("edit",local): return false
	await settle()
	return await hit("custom/finish")

func review_geometry(label: String) -> bool:
	var readers: Array = view._page.find_children("*","ScrollContainer",true,false)
	for reader: ScrollContainer in readers:
		if not reader.has_meta("creation_review"): continue
		var paper: Control = reader.get_parent()
		var occupied: Array[Rect2] = [reader.get_rect()]
		for item in paper.get_children():
			if not item is Button: continue
			var bounds: Rect2 = item.get_rect()
			var fits := Rect2(Vector2.ZERO,paper.size).encloses(bounds)
			for area in occupied:
				if area.intersects(bounds): fits = false
			check(label+" clear "+str(item.get_meta("creation_action")),true,fits)
			if not fits: return false
			occupied.append(bounds)
		return true
	check(label+" has review pane",true,false)
	return false

func story_pages() -> bool:
	if not await stage_at("biography_method",2) or not await hit("choice/automatic"): return false
	if not await stage_at("biography",0,"report") or not await hit("notice/dismiss"): return false
	if not await stage_at("name",2): return false
	await tap(KEY_ESCAPE)
	if not await stage_at("biography_method",1) or not await hit("choice/manual"): return false
	if not await stage_at("biography",2,"bio"): return false
	if not await options() or not await hit("biography-history"): return false
	if not await stage_at("biography",0,"answers") or not review_geometry("answers"): return false
	if not await hit("biography-history"): return false
	check("history returns to first question",true,not view.biography_view.history and view.biography_view.position == 0)
	var value: Dictionary = view.owner.projection().selections.biography
	var template: Dictionary = view.inputs.templates[value.template]
	for q in template.questions:
		if not await hit("biography-answer/"+q.id+"/"+q.answers[0].id): return false
	if not await hit("notice/dismiss") or not await stage_at("name",1,"name"): return false
	var field: LineEdit = view._editors["name-field"]
	field.grab_focus()
	field.select_all()
	if not field.paste_candidate("Mirielle").ok: return false
	check("paste reaches visible draft field","Mirielle",view._working.get("name",""))
	field.caret_column = 4
	if not await stage_at("name",0): return false
	check("name and caret retained",true,field.has_focus() and field.text == "Mirielle" and field.caret_column == 4)
	if not await hit("apply-name") or not await stage_at("face",3,"face"): return false
	if not await hit("portrait-next"): return false
	var selected: Dictionary = view.owner.projection().selections.face
	if not await hit("portrait-previous") or not await hit("portrait-next"): return false
	check("portrait arrows round trip",true,view.owner.projection().selections.face == selected)
	return await hit("portrait-confirm")

func allocations() -> bool:
	if not await stage_at("attributes",2,"attributes"): return false
	if not await hit("allocation-confirm") or not await hit("notice/dismiss"): return false
	if not await stage_at("attributes",0): return false
	if not await hit("starting/strength/1"): return false
	var stats: Dictionary = view.owner.projection().selections.attributes
	check("one stat click at minimum size",1,stats.roll.allocated.strength)
	stats.roll.allocated.strength = stats.roll.pool
	if not action("edit",stats): return false
	await settle()
	if not await hit("allocation-confirm") or not await stage_at("skills",1,"skills"): return false
	var tiers: Dictionary = view.owner.projection().selections.custom.tiers
	for tier in ["primary","major","minor"]:
		var skill: String = tiers[tier][0]
		if not await hit("starting/"+skill+"/1"): return false
		check(tier+" skill arrow",1,view.owner.projection().selections.skills.roll.allocated[skill])
	var skills: Dictionary = view.owner.projection().selections.skills
	for tier in ["primary","major","minor"]:
		skills.roll.allocated[tiers[tier][0]] = view.inputs.starting.skills.pools[tier]
	if not action("edit",skills): return false
	await settle()
	if not await hit("allocation-confirm") or not await stage_at("reflexes",0,"reflexes"): return false
	if not await hit("reflex/high") or not await hit("reflex-confirm"): return false
	return await stage_at("summary",2,"summary")

func overview() -> bool:
	if not await options(): return false
	await capture_page("review")
	var mark := creator.checks.size()
	await creator.video_choice(host,view)
	checks.append_array(creator.checks.slice(mark))
	if not view._page_frame.menu.visible: return false
	await tap(KEY_ESCAPE)
	if not await options(): return false
	if not await hit("summary-page/history") or not await stage_at("summary",0,"history"): return false
	check("review history",2,view._summary_tab)
	if not review_geometry("history"): return false
	var reader: ScrollContainer
	for node in view._page.find_children("*","ScrollContainer",true,false):
		if node.has_meta("creation_review"): reader = node
	check("history fits width and scrolls vertically",true,reader != null and reader.get_v_scroll_bar().visible and not reader.get_h_scroll_bar().visible)
	if reader == null: return false
	await point_click(reader.get_global_rect().get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	var position := reader.scroll_vertical
	if not await stage_at("summary",2): return false
	check("history scroll retained through resize",true,position > 0 and reader.scroll_vertical == position)
	if not await hit("summary-page/career") or not await stage_at("summary",1,"details"): return false
	check("career details",1,view._summary_tab)
	if not review_geometry("details"): return false
	if not await hit("edit/face") or not await stage_at("face",0): return false
	if not await hit("portrait-confirm"): return false
	if view._summary_tab != 0 and not await hit("summary-page/overview"): return false
	check("returned to overview",0,view._summary_tab)
	if not await stage_at("summary",3): return false
	for id in ["starting/strength/-1","starting/select/endurance","starting/endurance/1"]:
		if not await hit(id): return false
	var ok := creator.overview_button(view)
	check("last point focuses OK",true,is_instance_valid(ok) and ok.has_focus())
	var checked: Dictionary = view.navigation.capture(view.navigation.context())
	check("validated summary",true,checked.ok)
	if not checked.ok: return false
	expected = checked.capture
	return await submit_game()

func exercise(audit: RefCounted) -> void:
	if audit.fixture.stage == "created-fit-reopen":
		bind_title(audit)
		await settle()
		var settings: RefCounted = host.controller.settings
		check("new process saved video preference",false,settings.value(settings.persisted,"media/creation_videos"))
		check("new process effective video preference",false,settings.effective["media/creation_videos"])
		view = await enter_creator()
		if view == null or not await options(): return
		var old: String = view.owner.token().id
		if not await hit("restart"): return
		check("restart creates a fresh draft",true,view.owner.token().id != old)
		if not await stage_at("race",0) or not await options() or not await hit("exit"): return
		observations.created_complete = title("menu exit","new_game")
		return
	if not await prepare_title(audit): return
	view = await enter_creator()
	if view == null: return
	if not await race_page(): return
	await tap(KEY_ESCAPE)
	if not title("creator exit","new_game"): return
	view = await enter_creator()
	if view == null: return
	view.inputs.generation_material = func(_operation: String): return entropy()
	view.owner.questionnaire_material = entropy
	if not await route_pages() or not await custom_pages() or not await story_pages(): return
	if not await allocations() or not await overview(): return
	check("no surviving creator controls",true,not view.active() and not is_instance_valid(view._page_frame))
	observations.created_complete = true

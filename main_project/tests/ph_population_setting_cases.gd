extends RefCounted
## Exercise the title menu before any entry or restore ticket exists.
const KEY := "npc/alternate_random_enemy_selection"
const LABEL := "Alternate Random Enemy Selection"

static func configure(t: RefCounted, enabled: bool) -> bool:
	return await _select(t,false,enabled)

static func reverse_for_reader(t: RefCounted) -> bool:
	# The fresh process must see the writer's choice. Loading with the opposite
	# choice must still restore the writer's residents without selecting again.
	return await _select(t,true,false)

static func change_during_visit(t: RefCounted, enabled := true) -> void:
	t.shell.pause()
	t.shell.render()
	if not t.select_control("Settings"): return
	t.shell.render()
	# The window change queues a second layout pass. Resolve controls from
	# the settled panel, just as the player sees them.
	await t.frames(3)
	var toggle := _control(t)
	if toggle == null: return
	if DisplayServer.get_name() != "headless":
		if not await _show(t,toggle): return
		await t.capture(t.host,"population-default")
	var population: RefCounted = t.core.world.population
	var original: Dictionary = population.state.duplicate(true)
	var randomness: Dictionary = t.core.randomness.snapshot()
	toggle.button_pressed = enabled
	_check_choice(t,"in-game preference",toggle,enabled,enabled)
	t.check("current occupants remain valid with changed preference",true,population.validate(original,t.core.world._state).ok)
	t.check("preference preserves current actors",true,original == population.state)
	t.check("preference consumes no randomness",true,randomness == t.core.randomness.snapshot())
	t.select_control("Cancel / Back")
	toggle.button_pressed = not enabled
	t.check("dismissed control cannot change selection",enabled,population.alternate_random_enemy_selection)

static func _select(t: RefCounted, initial: bool, enabled: bool) -> bool:
	if not t.select_control("Settings / Setup"): return false
	var toggle := _control(t)
	if toggle == null: return false
	var source := "fresh process restores alternate selection" if initial else "alternate selection defaults off"
	if not _check_choice(t,source,toggle,initial,initial): return false
	if t.stage == "writer":
		if not await _writer(t,toggle): return false
		# Retry saving rebuilds the setup panel.
		toggle = _control(t)
		if toggle == null: return false
		if DisplayServer.get_name() != "headless":
			if not await _show(t,toggle): return false
			await t.capture(t.host,"population-setting")
	elif initial != enabled:
		toggle.button_pressed = enabled
	if not _check_choice(t,"selection for next fresh population",toggle,enabled,enabled): return false
	if not t.select_control("Cancel"): return false
	t.check("population setup returns to title","main_menu",t.host.controller.route)
	var action: Button = t.button("Settings / Setup")
	t.check("population setup restores title focus",true,action != null and action.has_focus() and action.get_meta("title_action","") == "settings")
	return t.host.controller.route == "main_menu"

static func _control(t: RefCounted) -> CheckBox:
	var toggle := t.host.panel.find_child(KEY.get_slice("/",1),true,false) as CheckBox
	t.check("stock population selection checkbox",LABEL,toggle.text if toggle != null else "")
	return toggle if toggle != null and toggle.text == LABEL else null

static func _check_choice(t: RefCounted, label: String, toggle: CheckBox, applied: bool, saved: bool) -> bool:
	var settings: RefCounted = t.host.controller.settings
	var disk: ConfigFile = settings.load_config(settings.path)
	var live := [toggle.button_pressed,t.core.world.population.alternate_random_enemy_selection,
		settings.effective.get(KEY),settings.value(settings.accepted,KEY)]
	var durable := [settings.value(settings.persisted,KEY),settings.value(disk,KEY) if disk != null else null]
	t.check(label+" in control, WORLD, effective and accepted settings",[applied,applied,applied,applied],live)
	t.check(label+" in persisted settings and disk",[saved,saved],durable)
	return live == [applied,applied,applied,applied] and durable == [saved,saved]

static func _writer(t: RefCounted, toggle: CheckBox) -> bool:
	var population: RefCounted = t.core.world.population
	var settings: RefCounted = t.host.controller.settings
	var disk := FileAccess.get_file_as_string(settings.path)
	t.check("DFU selection help","Create random enemies in dungeons with more variability.",toggle.tooltip_text)
	t.check("population preference rejects a non-boolean",false,settings.apply({KEY:"yes"},population.apply_settings).ok)
	t.check("no real population ticket before setup",true,population._entry.is_empty())
	if not population._entry.is_empty(): return false
	# Hold only the owner's busy guard for this synchronous request.
	population._entry = {"scope":"preference-refusal"}
	toggle.button_pressed = true
	population._entry.clear()
	if not _check_choice(t,"busy population rejects selection",toggle,false,false): return false
	t.check("selection refusal is visible",true,t.host.npc_status.visible and t.host.npc_status.text.contains("not changed"))
	var rendered := DisplayServer.get_name() != "headless"
	if rendered and not await _show(t,toggle): return false
	settings.adapter.faults.settings_stage = true
	if rendered:
		var point := toggle.get_global_rect().get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = point
		motion.global_position = point
		t.host.get_viewport().push_input(motion,true)
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = point
			event.global_position = point
			t.host.get_viewport().push_input(event,true)
	else:
		toggle.button_pressed = true
	settings.adapter.faults.erase("settings_stage")
	if not _check_choice(t,"failed save keeps selection live",toggle,true,false): return false
	t.check("failed selection save preserves settings file",true,disk == FileAccess.get_file_as_string(settings.path))
	t.check("failed selection save offers retry",true,t.host.npc_status.visible and t.host.npc_status.text.contains("Retry"))
	return t.select_control("Retry saving preferences")

static func _show(t: RefCounted, toggle: CheckBox) -> bool:
	var scroll := t.host.panel.get_parent() as ScrollContainer
	await t.frames(3)
	if not is_instance_valid(toggle) or not scroll.is_ancestor_of(toggle):
		t.check("selection still belongs to the active settings panel",true,false)
		return false
	scroll.ensure_control_visible(toggle)
	await t.frames(2)
	var visible := is_instance_valid(toggle) and toggle.is_visible_in_tree() and scroll.get_global_rect().encloses(toggle.get_global_rect())
	t.check("population checkbox fully visible in setup",true,visible)
	return visible

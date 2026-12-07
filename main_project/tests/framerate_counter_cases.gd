extends RefCounted
## Actual application counter, stock settings handler and disposable persistence.
const KEY := "presentation/show_fps"
func run(h: RefCounted) -> void:
	var settings: RefCounted = h.host.controller.settings
	var counter: Label = h.host.fps_counter
	h.check("FPS defaults off",false,settings.effective[KEY])
	h.check("disabled FPS has no processing",false,counter.is_processing())
	h.check("disabled FPS is hidden",false,counter.visible)
	counter.load_effective(null)
	h.check("startup recovery without settings keeps counter off",false,counter.visible or counter.is_processing())
	counter.load_effective(settings)
	await h.open_settings()
	var toggle := h.host.panel.find_child("ShowFramerate",true,false) as CheckBox
	h.check("stock FPS toggle exists",true,is_instance_valid(toggle))
	if toggle == null: return
	if DisplayServer.get_name() != "headless":
		h.host.panel.get_parent().ensure_control_visible(toggle); await h.present_frames(3)
		var point := toggle.get_global_rect().get_center()
		var motion := InputEventMouseMotion.new(); motion.position = point; motion.global_position = point
		h.host.get_viewport().push_input(motion,true)
		for down in [true,false]:
			var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down; event.position = point; event.global_position = point
			h.host.get_viewport().push_input(event,true); await h.present_frames(1)
	else: toggle.button_pressed = true
	h.check("stock FPS toggle applies immediately",true,counter.visible and counter.is_processing())
	h.check("FPS accepted independently",true,settings.value(settings.accepted,KEY))
	h.check("FPS persisted independently",true,settings.value(settings.persisted,KEY))
	h.check("FPS overlay does not capture mouse",Control.MOUSE_FILTER_IGNORE,counter.mouse_filter)
	h.check("FPS overlay does not take keyboard focus",Control.FOCUS_NONE,counter.focus_mode)
	h.check("FPS is shown during paused settings",true,counter.is_visible_in_tree())
	var disk := FileAccess.get_file_as_string(settings.path)
	settings.adapter.faults.settings_stage = true
	toggle.button_pressed = false
	h.check("failed saving still applies FPS off",false,counter.visible or counter.is_processing())
	h.check("failed save keeps prior persisted value",true,settings.value(settings.persisted,KEY))
	h.check("failed save preserves disk",disk,FileAccess.get_file_as_string(settings.path))
	h.check("failed save has retry feedback",true,h.host.fps_setting_message.contains("not saved"))
	var invalid: Dictionary = settings.apply({KEY:"on"},counter.apply)
	h.check("invalid FPS setting rejected",false,invalid.ok)
	h.check("rejection leaves actual display off",false,counter.visible)
	var rejected: Dictionary = settings.apply({KEY:true},func(_values: Dictionary): return false)
	h.check("consumer rejection is reported",true,KEY in rejected.get("rejected",[]))
	h.check("consumer rejection leaves accepted off",false,settings.value(settings.accepted,KEY))
	settings.adapter.faults.erase("settings_stage")
	h.check("stock Retry Save remains available",true,h.select_control("Retry Save"))
	h.check("retry persists FPS off",false,settings.value(settings.persisted,KEY))
	toggle.button_pressed = true
	await h.resume()
	await h.present_frames(70)
	counter._refresh_at = 0; counter._process(0)
	h.check("display reads current engine FPS","FPS: %d" % Engine.get_frames_per_second(),counter.text)
	h.check("render-loop sample is positive",true,Engine.get_frames_per_second() > 0)
	var size: Vector2i = h.host.get_window().size
	h.host.get_window().size = Vector2i(640,480); await h.present_frames(4)
	h.check("FPS remains inside minimum viewport",true,h.host.get_viewport_rect().encloses(counter.get_global_rect()))
	if DisplayServer.get_name() != "headless": await h.capture(h.host,"fps-minimum-window")
	h.host.get_window().size = size; await h.present_frames(4)
	if DisplayServer.get_name() != "headless": await h.capture(h.host,"fps-gameplay")
	await h.open_settings()
	if DisplayServer.get_name() != "headless": await h.capture(h.host,"fps-settings")
	await h.resume()
	h.check("final FPS preference saved for cold reader",true,settings.value(settings.persisted,KEY))

func reader(h: RefCounted) -> void:
	var settings: RefCounted = h.host.controller.settings
	h.check("fresh process restores saved FPS preference",true,settings.effective[KEY])
	h.check("fresh application counter follows effective preference",true,h.host.fps_counter.visible and h.host.fps_counter.is_processing())
	await h.present_frames(3)
	h.check("title counter has FPS text",true,h.host.fps_counter.text.begins_with("FPS: "))

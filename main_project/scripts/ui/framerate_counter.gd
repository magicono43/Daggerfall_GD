extends Label
## Render-loop FPS from the engine's real-time sample, independent of TIME/AI.
const SETTING := "presentation/show_fps"
var _refresh_at := 0

func _ready() -> void:
	name = "FramerateCounter"
	z_index = 100
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -160; offset_right = -12; offset_top = 8; offset_bottom = 34
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_theme_font_size_override("font_size",18)
	add_theme_color_override("font_color",Color.WHITE)
	add_theme_color_override("font_outline_color",Color.BLACK)
	add_theme_constant_override("outline_size",4)
	show_counter(false)

func load_effective(settings: RefCounted) -> void:
	show_counter(settings != null and bool(settings.effective.get(SETTING,false)))

func apply(values: Dictionary) -> bool:
	if values.size() != 1 or not values.has(SETTING) or typeof(values[SETTING]) != TYPE_BOOL: return false
	show_counter(values[SETTING])
	return true

func show_counter(enabled: bool) -> void:
	visible = enabled
	set_process(enabled)
	_refresh_at = 0
	if enabled: _process(0)
	else: text = ""

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now < _refresh_at: return
	_refresh_at = now+250
	text = "FPS: %d" % Engine.get_frames_per_second()

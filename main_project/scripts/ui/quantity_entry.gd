extends LineEdit
## Preserve raw pasted numbers; native paste would flatten embedded newlines.
signal rejected
var maximum := 2147483647
var minimum := 1
var _context: PopupMenu
static func parse(raw: String, limit: int, lower := 1) -> Dictionary:
	var value := raw.strip_edges()
	if value.is_empty() or value.length() > 10: return {"ok":false}
	for index in value.length():
		if value.unicode_at(index) < 48 or value.unicode_at(index) > 57: return {"ok":false}
	var number := value.to_int()
	return {"ok":number >= lower and number <= limit,"value":number}
func _ready() -> void:
	max_length = 0; context_menu_enabled = false; shortcut_keys_enabled = false
	_context = PopupMenu.new(); add_child(_context)
	for item in ["Copy","Cut","Paste","Select all"]: _context.add_item(item)
	_context.id_pressed.connect(_menu_action)
func _menu_action(id: int) -> void:
	match id:
		0: menu_option(MENU_COPY)
		1: menu_option(MENU_CUT)
		2: paste_candidate(DisplayServer.clipboard_get())
		3: select_all()
func paste_candidate(raw: String) -> Dictionary:
	var position := get_selection_from_column() if has_selection() else caret_column
	var candidate := text.substr(0,position)+text.substr(get_selection_to_column()) if has_selection() else text
	candidate = candidate.insert(position,raw)
	var checked := parse(candidate,maximum,minimum)
	if not checked.ok: rejected.emit(); return checked
	if has_selection(): delete_text(get_selection_from_column(),get_selection_to_column())
	deselect(); caret_column = position; insert_text_at_caret(raw); text_changed.emit(text)
	return checked
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_context.position = Vector2i(get_global_mouse_position()); _context.popup(); accept_event(); return
	if not event is InputEventKey or not event.pressed: return
	if event.is_action_pressed("ui_paste"): paste_candidate(DisplayServer.clipboard_get()); accept_event()
	elif event.is_action_pressed("ui_copy"): menu_option(MENU_COPY); accept_event()
	elif event.is_action_pressed("ui_cut"): menu_option(MENU_CUT); accept_event()
	elif event.is_action_pressed("ui_text_select_all"): select_all(); accept_event()
	elif event.is_action_pressed("ui_undo"): menu_option(MENU_UNDO); accept_event()
	elif event.is_action_pressed("ui_redo"): menu_option(MENU_REDO); accept_event()

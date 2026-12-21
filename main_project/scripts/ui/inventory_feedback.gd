extends RefCounted
## Adapter for the existing IMP-015 notice surface; no owner or window mutation.
var inventory: RefCounted
var shell: RefCounted
var _presentation = null
var _page: Control
var _focus := ""
func _init(view: RefCounted, parent: Control) -> void:
	inventory = view; shell = view.shell
	_presentation = shell.host.controller.providers.presentation
	_page = Control.new(); _page.size = Vector2(640,400); _page.scale = Vector2(0.5,0.5)
	parent.add_child(_page)
func display_text(value: String, _field: String) -> String:
	return "Wagon access is not available yet." if value == "Wagon access requires its gameplay owner." else value
func _bind_button(button: Button, key: String, callback: Callable) -> void:
	if inventory._portable_feedback:
		button.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE
		# DaggerfallMessageBox.minTimePresented applies to pointer clicks only.
		button.set_meta("accept_pointer_after",Time.get_ticks_usec()+83300)
	inventory.buttons[key] = button
	inventory.register_focus(button,button.get_theme_stylebox("focus"))
	button.set_meta("accessible_label","Dismiss inventory message")
	var generation: int = inventory._generation
	button.pressed.connect(func():
		if inventory.shell == null or not inventory.active() or inventory._generation != generation: return
		if not inventory._portable_feedback: inventory.click()
		callback.call())
func show() -> void:
	preload("res://scripts/ui/creation_popup.gd").notice(self,inventory.feedback,inventory.dismiss_feedback,"inventory-feedback")

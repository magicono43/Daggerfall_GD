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
# Give a replacement layout's PanelContainer an unscaled child to
# arrange. It must never resize or reset the scaled parchment itself.
func fit_inside_frame(dismiss: Button = null) -> void:
	var holder := Control.new()
	var page := _page
	var parent := page.get_parent()
	parent.remove_child(page)
	parent.add_child(holder)
	holder.add_child(page)
	holder.z_index = 50
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	var resize := func():
		var factor := minf(holder.size.x/640.0,holder.size.y/400.0)
		page.scale = Vector2.ONE*factor
		page.position = ((holder.size-Vector2(640,400)*factor)/2).floor()
		if dismiss != null and factor > 0:
			dismiss.position = -page.position/factor
			dismiss.size = holder.size/factor
	holder.resized.connect(resize)
	if holder.size.x>0 and holder.size.y>0: resize.call()

func display_text(value: String, _field: String) -> String:
	return "Wagon access is not available yet." if value == "Wagon access requires its gameplay owner." else value
func _bind_button(button: Button, key: String, callback: Callable) -> void:
	if inventory._item_message:
		button.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE
		# DaggerfallMessageBox.minTimePresented applies to pointer clicks only.
		button.set_meta("accept_pointer_after",Time.get_ticks_usec()+83300)
	inventory.buttons[key] = button
	inventory.register_focus(button,button.get_theme_stylebox("focus"))
	button.set_meta("accessible_label","Dismiss inventory message")
	var generation: int = inventory._generation
	button.pressed.connect(func():
		if inventory.shell == null or not inventory.active() or inventory._generation != generation: return
		if not inventory._item_message: inventory.click()
		callback.call())
func show() -> void:
	inventory._pane_nodes["notice-scroll"] = preload("res://scripts/ui/creation_popup.gd").notice(self,inventory.feedback,inventory.dismiss_feedback,"inventory-feedback")

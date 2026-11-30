extends RefCounted
## Developer review, never an access/retrieval window. All refreshes are queries.
var buttons := {}
var scroll: ScrollContainer
var _body: VBoxContainer
var _items: RefCounted
var _requester: RefCounted
var _requests := {}
var _results := {}
var _art: RefCounted
func show_review(shell: Control, items: RefCounted, requester: RefCounted, requests: Dictionary, results: Dictionary, art: RefCounted) -> void:
	_items = items
	_requester = requester
	_requests = requests.duplicate(true)
	_results = results.duplicate(true)
	_art = art
	var backdrop := PanelContainer.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_child(backdrop)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("17232b")
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	backdrop.add_theme_stylebox_override("panel",style)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",16)
	backdrop.add_child(layout)
	var heading := Label.new()
	heading.text = "Assigned loot • owner review"
	heading.add_theme_font_size_override("font_size",28)
	layout.add_child(heading)
	var note := Label.new()
	note.text = "Retained source results. This review grants no access to pending corpse contents."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(note)
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation",12)
	layout.add_child(toolbar)
	for state in ["ready","empty","pending","rejected"]:
		var button := Button.new()
		button.text = state.capitalize()
		button.custom_minimum_size = Vector2(130,44)
		button.pressed.connect(_render.bind(state))
		toolbar.add_child(button)
		buttons[state] = button
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation",12)
	scroll.add_child(_body)
	var exit := Button.new()
	exit.text = "Close review"
	exit.custom_minimum_size.y = 44
	exit.pressed.connect(func(): shell.get_tree().quit())
	layout.add_child(exit)
	_render("ready")
	buttons.ready.grab_focus()
func _label(text: String, color := Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",color)
	_body.add_child(label)
func _render(state: String) -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var result: Dictionary = _results.get(state,{})
	_label(state.capitalize(),Color("efc979"))
	if state == "rejected":
		_label("The request belongs to an ended session. No items changed.")
		return
	var request: Dictionary = _requests[state]
	_label("Source: "+request.source.capitalize()+"  •  "+request.level_mode.capitalize()+" level "+str(request.level))
	if state == "pending":
		_label("Required content provider unavailable. The selected reward is retained for recovery.")
		_label("Nothing has been published. Retrying will reuse the selected contents.")
		_label("Diagnostic: "+str(result.get("kind","")),Color("a8bbc6"))
		return
	if state == "empty":
		_label("No treasure was assigned. This is a valid result and stays empty on inspection or retry.")
		return
	var contents: Dictionary = _items.collections.projection(_requester,request,request.destination)
	if not contents.ok:
		_label("Source is no longer available for review.")
		return
	_label("Assigned and published once • "+str(contents.entries.size())+" entries, including existing possessions")
	for record: Dictionary in contents.entries:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 48
		row.add_theme_constant_override("separation",16)
		_body.add_child(row)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(48,48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if _art != null:
			var loaded: Dictionary = _art.item_icon(record)
			if loaded.ok: icon.texture = loaded.texture
		row.add_child(icon)
		var label := Label.new()
		label.text = (record.kind.capitalize() if record.kind != "money" else "Gold")+" × "+str(record.quantity)
		if record.kind in ["weapon","armor"]:
			var material: String = record.material if not record.material.is_empty() else record.category
			label.text += "  •  "+material.capitalize()+"  •  condition "+str(record.condition)+"/"+str(record.maximum_condition)
		row.add_child(label)

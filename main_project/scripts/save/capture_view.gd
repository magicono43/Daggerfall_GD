extends PanelContainer
## Focused capture review surface, independent of the future committed slot UI.
var coordinator: RefCounted
var request := {}
var result := {}
var capture_button: Button
var status: Label
var details: Label
var preview: TextureRect
var placeholder: Label
var _attempt := 0

func _init() -> void:
	custom_minimum_size = Vector2(480,340)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("17212a")
	frame.border_color = Color("536473")
	frame.set_border_width_all(1)
	frame.set_content_margin_all(16)
	add_theme_stylebox_override("panel",frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	add_child(column)
	var title := Label.new()
	title.text = "Snapshot capture"
	title.add_theme_font_size_override("font_size",24)
	column.add_child(title)
	details = Label.new()
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(details)
	preview = TextureRect.new()
	preview.custom_minimum_size = Vector2(320,160)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(preview)
	placeholder = Label.new()
	placeholder.text = "No matching world preview"
	placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview.add_child(placeholder)
	placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	capture_button = Button.new()
	capture_button.text = "Capture snapshot"
	capture_button.pressed.connect(capture)
	column.add_child(capture_button)

func bind(owner: RefCounted, value: Dictionary) -> void:
	coordinator = owner
	request = value.duplicate(true)
	status.text = "Capture creates a candidate. Saving requires later publication."

func capture() -> void:
	if coordinator == null or capture_button.disabled: return
	capture_button.disabled = true
	status.text = "Capturing settled snapshot…"
	_attempt += 1
	var attempt := request.duplicate(true)
	attempt["operation"] = str(request.operation).left(96)+":press-"+str(_attempt)
	result = coordinator.capture(attempt)
	if result.get("ok",false):
		show_candidate(result.snapshot)
		status.text = "Snapshot captured — candidate only; not committed."
		if not result.get("disclosures",[]).is_empty(): status.text += " Optional owner data is unavailable; recovery disclosure retained."
	else:
		status.text = "Capture unavailable: "+str(result.get("reason",result.get("kind","unknown")))
		capture_button.disabled = false

func show_candidate(snapshot: Dictionary, png := PackedByteArray()) -> void:
	var m: Dictionary = snapshot.metadata
	var local_date := "Unknown real time"
	if preload("res://scripts/save/generation_bundle.gd").real_instant(m.get("utc_unix_ms")):
		var local_instant := int(m.utc_unix_ms)/1000+int(Time.get_time_zone_from_system().bias)*60
		local_date = Time.get_datetime_string_from_unix_time(local_instant,true)+" (local)"
	var game: Dictionary = preload("res://scripts/time/calendar.gd").decode(int(m.game_clock.timestamp))
	var game_date := "%04d-%02d-%02d %02d:%02d" % [game.year,game.month,game.day,game.hour,game.minute]
	details.text = str(m.character_name)+" · "+str(m.slot_name)+"\n"+str(m.get("known_location","Unknown location"))+"\nSaved "+local_date+" · Game "+game_date
	preview.texture = null
	placeholder.show()
	if not preload("res://scripts/save/generation_bundle.gd").preview_valid(png): return
	var image := Image.new()
	if image.load_png_from_buffer(png) != OK: return
	preview.texture = ImageTexture.create_from_image(image)
	placeholder.hide()

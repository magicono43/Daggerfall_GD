extends VBoxContainer
## Ordinary picker surface: bounded scrolling list, distinct selected details,
## safe confirmation focus, wrapping actions and a generation-specific placeholder.
var picker: RefCounted
var shell: RefCounted
var buttons := {}
var name_edit: LineEdit
var _focus: Control
var _pixel_ratio := 1.0
var _render_generation := -1
const Copy = preload("res://scripts/save/presentation.gd")

func locale() -> String:
	var presentation: RefCounted = shell.host.controller.providers.get("presentation")
	return presentation.locale if presentation != null else "en"

func metadata_text(metadata: Dictionary, identity: Dictionary, unknown: Array = []) -> String:
	return Copy.details(metadata,identity,shell.host.controller.providers.definitions,locale(),unknown)

func current() -> bool:
	return is_inside_tree() and picker != null and shell != null and picker.active() and shell.host.render_generation == _render_generation and shell.quit_phase.is_empty() and not shell.core.busy()

func pixels(value: float) -> int:
	return roundi(value/_pixel_ratio)

func text(key: String, fallback: String, values: Dictionary = {}) -> String:
	var definitions: RefCounted = shell.host.controller.providers.definitions
	return Copy.text(definitions,locale(),key,fallback,values)

func label_in(parent: Node, value: String, font_size := 18) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",pixels(font_size))
	parent.add_child(label)
	return label

func action(parent: Node, id: String, title: String, callback: Callable, disabled := false) -> Button:
	var button := Button.new()
	button.text = title
	button.name = id
	button.disabled = disabled
	button.custom_minimum_size.y = pixels(38)
	button.add_theme_font_size_override("font_size",pixels(18))
	parent.add_child(button)
	button.pressed.connect(func():
		if current(): callback.call())
	button.focus_entered.connect(func():
		if current(): picker.focus_id = id)
	buttons[id] = button
	if not disabled and (picker.focus_id == id or _focus == null): _focus = button
	return button

static func date(metadata: Dictionary) -> String:
	return Copy.date(metadata)

static func details(metadata: Dictionary, identity: Dictionary) -> String:
	return Copy.details(metadata,identity)

static func display_text(metadata: Dictionary, key: String, fallback: String) -> String:
	var value: Variant = metadata.get(key)
	return value if value is String and not value.strip_edges().is_empty() and value.length() <= 256 else fallback

func bind(owner: RefCounted, session_shell: RefCounted) -> void:
	picker = owner
	shell = session_shell
	_render_generation = shell.host.render_generation
	# The root canvas can retain its reference width when the native window
	# shrinks. Keep readable physical font/target sizes without changing shared
	# project stretch or the other views' layout contracts.
	_pixel_ratio = maxf(0.1,float(shell.host.get_window().size.x)/maxf(1.0,shell.host.get_viewport_rect().size.x))
	get_viewport().size_changed.connect(func():
		if picker.active(): shell.schedule_render())
	add_theme_constant_override("separation",pixels(12))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_in(self,text("title.save","Save game") if picker.mode == "save" else text("title.load","Load game"),26)
	if not picker.feedback.is_empty(): label_in(self,picker.feedback).tooltip_text = picker.feedback_diagnostic
	if picker.pending:
		var work: Dictionary = shell.core.saves.publication_state()
		if work.get("phase")=="quest_deferred":
			action(self,"cancel",text("action.cancel","Cancel"),func():
				shell.core.saves.cancel_deferred(work.session,work.operation))
			call_deferred("restore_focus")
			return
		label_in(self,text("pending","Resolving save authority. Please wait."))
		if work.get("recovery_required",false):
			action(self,"recover",text("action.recover","Retry storage recovery"),func():
				var result: Dictionary = shell.core.saves.retry_recovery()
				picker.set_feedback(result,str(picker.prompt.get("action","")))
				if not shell.core.saves.pending(): picker.operation_finished()
				shell.schedule_render())
		return
	if not picker.prompt.is_empty():
		render_prompt()
		call_deferred("restore_focus")
		return
	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation",pixels(8))
	add_child(tools)
	action(tools,"refresh",text("action.refresh","Refresh / Retry"),picker.refresh)
	action(tools,"back",text("action.back","Back"),picker.back)
	if not picker.listing.get("ok",false):
		label_in(self,text("index.error","The save index could not be read. This does not mean there are no saves.")+"\n"+str(picker.listing.get("reason","")))
		call_deferred("restore_focus")
		return
	for warning in picker.listing.warnings: label_in(self,text("result.cleanup_pending","File cleanup is pending. Retry file cleanup.")).tooltip_text = str(warning)
	if not picker.listing.warnings.is_empty(): action(self,"cleanup",text("action.cleanup","Retry file cleanup"),func(): shell.core.saves.retry_cleanup(); picker.refresh())
	var wide: bool = shell.host.get_window().size.x >= 850
	var body: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	body.add_theme_constant_override("separation",pixels(20 if wide else 10))
	add_child(body)
	var library_column := VBoxContainer.new()
	library_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	library_column.size_flags_stretch_ratio = 1.1
	library_column.add_theme_constant_override("separation",pixels(10))
	body.add_child(library_column)
	var details_column := VBoxContainer.new()
	details_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_column.size_flags_stretch_ratio = 1.0
	details_column.add_theme_constant_override("separation",pixels(10))
	body.add_child(details_column)
	var character_ids: Array = picker.listing.groups.map(func(group: Dictionary): return group.character)
	var group_index := maxi(0,character_ids.find(picker.group))
	var group_bar := HBoxContainer.new()
	group_bar.name = "Characters"
	group_bar.add_theme_constant_override("separation",pixels(8))
	library_column.add_child(group_bar)
	var navigating: bool = picker.mode == "load" and character_ids.size() > 1
	if navigating: action(group_bar,"previous-character",text("group.previous","Previous"),func(): picker.choose_group(character_ids[(group_index-1+character_ids.size())%character_ids.size()]))
	if not character_ids.is_empty():
		var character: Dictionary = picker.listing.groups[group_index]
		var group_name: String = text("group.current","Current character") if character.get("current_empty",false) else text("unknown.character_name","Unknown character") if character.get("unknown_label",false) else str(character.label)
		var label := label_in(group_bar,text("group.caption","{name:string:plain} · Character {character:string:plain} [{index:string:plain}/{count:string:plain}]",{"name":group_name,"character":character.character,"index":str(group_index+1),"count":str(character_ids.size())}))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.max_lines_visible = 2
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.tooltip_text = label.text
	if navigating: action(group_bar,"next-character",text("group.next","Next"),func(): picker.choose_group(character_ids[(group_index+1)%character_ids.size()]))
	if picker.listing.groups.is_empty(): label_in(library_column,text("empty","No committed saves in this character group."))
	var scroll := ScrollContainer.new()
	scroll.name = "SlotList"
	scroll.custom_minimum_size.y = pixels(clampf(shell.host.get_window().size.y*(0.34 if wide else 0.16),100,280 if wide else 140))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	library_column.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var row_count := 0
	for group: Dictionary in picker.listing.groups:
		if group.character != picker.group: continue
		for row: Dictionary in group.slots:
			row_count += 1
			var identity: Dictionary = row.identity.duplicate(true)
			var title: String = Copy.field(row.metadata,"slot_name","Unnamed save",shell.host.controller.providers.definitions,locale(),row.get("unknown_fields",[]))+" · "+Copy.date(row.metadata,shell.host.controller.providers.definitions,locale())
			if not row.availability.available: title += " · "+text("unavailable","Unavailable")
			var button := action(rows,"slot-"+preload("res://scripts/save/publication_catalog.gd").key(identity),title,func(): picker.choose(identity))
			button.clip_text = true
			button.tooltip_text = metadata_text(row.metadata,identity,row.get("unknown_fields",[]))+"\n"+row.availability.reason
			button.toggle_mode = true
			button.button_pressed = picker.selection.get("identity") == identity
	if row_count == 0 and not picker.listing.groups.is_empty(): label_in(rows,text("empty","No committed saves in this character group."))
	if not picker.selection.is_empty():
		var selected: Dictionary = picker.selection
		label_in(details_column,metadata_text(selected.metadata,selected.identity,selected.get("unknown_fields",[])),16)
		var placeholder := PanelContainer.new()
		placeholder.name = "GenerationPlaceholder"
		placeholder.custom_minimum_size.y = pixels(64 if wide else 48)
		details_column.add_child(placeholder)
		var box := StyleBoxFlat.new()
		box.bg_color = Color("101820")
		box.set_content_margin_all(pixels(12))
		placeholder.add_theme_stylebox_override("panel",box)
		if picker.preview_texture != null and picker.preview_identity == selected.identity:
			placeholder.name = "GenerationPreview"
			var preview := TextureRect.new(); preview.name = "WorldPreview"; preview.texture = picker.preview_texture
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.custom_minimum_size = Vector2(pixels(160),pixels(100)); placeholder.add_child(preview)
		else: label_in(placeholder,text("preview.placeholder","No matching world preview"),16)
		label_in(details_column,text("availability.preflight","Native preflight is required before loading.") if selected.availability.available else text("result.unavailable_slot","This save is unavailable. Inspect its diagnostic for details."),15).tooltip_text = selected.availability.reason
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation",pixels(8))
	add_child(actions)
	if picker.mode == "save":
		action(actions,"new",text("action.new","New Save"),func(): picker.begin("new"))
		action(actions,"overwrite",text("action.overwrite","Overwrite…"),func(): picker.begin("overwrite"),picker.selection.is_empty())
	else:
		action(actions,"load",text("action.load","Load selected save"),picker.load_selected,picker.selection.is_empty() or not picker.selection.get("availability",{}).get("available",false))
	action(actions,"rename",text("action.rename","Rename…"),func(): picker.begin("rename"),picker.selection.is_empty())
	action(actions,"delete",text("action.delete","Delete permanently…"),func(): picker.begin("delete"),picker.selection.is_empty())
	call_deferred("restore_focus")

func render_prompt() -> void:
	var prompt: Dictionary = picker.prompt
	if prompt.action == "delete": label_in(self,text("delete.warning","Permanently delete this save? There is no in-game undo."),22)
	elif prompt.action == "overwrite": label_in(self,text("overwrite.warning","Replace this exact saved generation?"),22)
	else: label_in(self,text("name.prompt","Enter a save name (up to 256 characters)."),22)
	if not prompt.identity.is_empty(): label_in(self,metadata_text(prompt.metadata,prompt.identity,prompt.get("unknown_fields",[])))
	if prompt.action in ["new","rename"]:
		name_edit = LineEdit.new()
		name_edit.name = "SaveName"
		name_edit.max_length = 256
		name_edit.add_theme_font_size_override("font_size",pixels(18))
		name_edit.custom_minimum_size.y = pixels(38)
		name_edit.text = picker.draft
		name_edit.placeholder_text = text("name.placeholder","Save name")
		add_child(name_edit)
		name_edit.text_changed.connect(func(value: String):
			if current(): picker.draft = value)
		name_edit.focus_entered.connect(func():
			if current(): picker.focus_id = "name")
		if picker.focus_id == "name": _focus = name_edit
	var choices := HFlowContainer.new()
	choices.add_theme_constant_override("h_separation",pixels(8))
	add_child(choices)
	action(choices,"cancel",text("action.cancel","Cancel"),picker.cancel_prompt)
	action(choices,"confirm",text("action.confirm_delete","Delete permanently") if prompt.action == "delete" else text("action.confirm","Confirm"),picker.submit)

func restore_focus() -> void:
	if not current(): return
	if _focus != null and is_instance_valid(_focus):
		_focus.grab_focus()
		if _focus == name_edit: name_edit.caret_column = name_edit.text.length()

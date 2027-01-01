extends Control
## UI-006 read-only owner projection. A view never advances gameplay time.
const F = preload("res://scripts/rule/actor_formulas.gd")
const VITALS := ["health","fatigue","magicka","breath"]
var core: SessionLifecycle
var windows: RefCounted
var media: RefCounted
var spellbook_art: RefCounted
var scope := ""
var actor := ""
var _rows: VBoxContainer
var _details: VBoxContainer
var _status: Button
var _bars := {}
var _labels := {}
var _effects: HFlowContainer
var _order: Array = []
var _model: Dictionary = {}
var _binding := 0
var _refreshing := false
var capacity := 8
const EFFECT_TEXT := {
	"title":"Vitals and disclosed effects",
	"close":"Close details",
	"menu":"Vitals and effects",
	"status":"Status",
	"shares":"Contributions",
	"queued":"queued, ends in",
	"details":"Vitals and effects details",
	"unavailable":"Effects projection unavailable",
	"suppressed":"suppressed",
	"effective":"effective",
	"inactive":"inactive",
	"warning":"expiry warning",
	"equipped":"while equipped",
	"saved":"saved timing",
	"unknown":"Magical effect",
	"round":"round",
	"rounds":"rounds",
	"second":"second",
	"seconds":"seconds",
	"gameplay-second":"gameplay second",
	"gameplay-seconds":"gameplay seconds",
	"expires":"expires in",
	"weakens":"weakens in",
	"absorption":"absorption",
	"cancellation":"cancellation"
}
var locale := "en"
var effect_text := EFFECT_TEXT.duplicate()
var has_warning := false
var _configuration: Dictionary = {}
var _details_scroll: ScrollContainer
var _details_window := ""
var _effects_revision := -2
var _icons := {}
var _compact := []
var passive_effects := []
var effect_rebuilds := 0
var _hud_container: SubViewportContainer
var _hud_viewport: SubViewport
var _pixelated := false
var _hud_raster := Vector2i(320,200)
var _ui_scale := 1.0
var hud_effective_shrink := 1
var _hud_scroll: ScrollContainer
var _dock_rect := Rect2()
var _layout_dirty := true
var _layout_area := Vector2.ZERO
var _display_capacity := 0
var minimal := false:
	set(value):
		if minimal == value: return
		minimal = value
		_invalidate_layout()
		# A style change may arrive after this frame's owner refresh. Update the
		# live controls now so the first reveal cannot flash the previous chrome.
		_sync_visibility()
		if not _model.is_empty() and not minimal:
			_apply_layout(get_viewport_rect().size)
			_update_buttons()
		queue_redraw()

func configure_composition(pixelated: bool, raster: Vector2i, ui_scale: float, dock_rect := Rect2()) -> void:
	_pixelated = pixelated; _hud_raster = raster; _ui_scale = ui_scale
	_dock_rect = dock_rect
	_invalidate_layout()
	if not is_instance_valid(_rows): return
	var focused := _hud_scroll.get_viewport().gui_get_focus_owner()
	var retain_focus: bool = focused != null and (_hud_scroll == focused or _hud_scroll.is_ancestor_of(focused))
	if pixelated and _hud_container == null:
		_hud_container = SubViewportContainer.new(); _hud_container.name = "GameplayHUDTarget"
		_hud_container.stretch = true; _hud_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_hud_container.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(_hud_container)
		_hud_viewport = SubViewport.new(); _hud_viewport.disable_3d = true; _hud_viewport.transparent_bg = true
		_hud_viewport.use_hdr_2d = false
		_hud_container.add_child(_hud_viewport)
		_hud_scroll.reparent(_hud_viewport,false)
	elif not pixelated and _hud_container != null:
		_hud_scroll.reparent(self,false); _hud_container.queue_free(); _hud_container = null; _hud_viewport = null
	_sync_theme()
	_rows.add_theme_constant_override("separation",roundi(4*ui_scale))
	for id in _bars:
		if _configuration.has("targets"): _bars[id].custom_minimum_size.y = _configuration.targets[id].height*ui_scale
	_sync_visibility()
	if not _model.is_empty():
		_apply_layout(get_viewport_rect().size)
		_update_buttons()
	if retain_focus and is_instance_valid(focused) and focused.is_visible_in_tree() and not (focused is BaseButton and focused.disabled): focused.grab_focus()

func _sync_theme() -> void:
	_invalidate_layout()
	var source_theme := theme
	var ancestor := get_parent_control()
	while source_theme == null and ancestor != null:
		source_theme = ancestor.theme; ancestor = ancestor.get_parent_control()
	_rows.theme = source_theme
	_hud_scroll.theme = source_theme

func _update_hud_target() -> void:
	if _hud_container == null: return
	_hud_container.size = size
	var area := get_viewport_rect().size
	# Keep at least eight raster pixels per default glyph. HUD sampling is
	# independent of the world target; details remain at display resolution.
	hud_effective_shrink = mini(maxi(1,floori(18*_ui_scale/8)),maxi(1,roundi(maxf(area.x/_hud_raster.x,area.y/_hud_raster.y))))
	_hud_container.stretch_shrink = hud_effective_shrink
	_hud_viewport.size_2d_override = Vector2i(size)
	_hud_viewport.size_2d_override_stretch = true

func release_navigation_focus() -> void:
	if _hud_viewport != null: _hud_viewport.gui_release_focus()

func toggle_details() -> void:
	if _details_window.is_empty(): open_details()
	else: close_details()

func has_disclosed_effects() -> bool:
	if scope.is_empty() or scope != core.snapshot().session: return false
	var binding := _binding
	var revision := core.disclosed_effects_revision(scope,actor)
	if not _current(binding) or revision < 0: return false
	if revision == _effects_revision:
		return _model.effects_available and not _model.effects.groups.is_empty()
	var read := core.disclosed_effects(scope,actor,effect_text)
	return _current(binding) and groups_valid(read) and read.revision == revision and not read.groups.is_empty()

func open_details() -> void:
	if windows == null or not _details_window.is_empty() or scope != core.snapshot().session or not core.snapshot().ready or not windows.top().is_empty(): return
	var binding := _binding
	var opened: Dictionary = windows.open("vitals_details",scope,{"cursor":"visible"})
	if opened.kind != "applied" or binding != _binding: return
	_details_window = opened.id
	# Window-change observers ran before this view could capture the new layer ID.
	# Reconcile its actual input scope now, including the HUD parent's focus gate.
	refresh()
	if _details_scroll.is_visible_in_tree(): _details_scroll.grab_focus()

func close_details() -> void:
	if _details_window.is_empty(): return
	var result: Dictionary = windows.close(_details_window)
	if result.kind in ["applied","stale"]:
		_details_window = ""
		_details_scroll.visible = false

func _ready() -> void:
	name = "VitalsEffects"
	z_index = 20
	resized.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	position = Vector2(18,0)
	custom_minimum_size = Vector2(280,0)
	size = custom_minimum_size
	_hud_scroll = ScrollContainer.new(); _hud_scroll.name = "GameplayHUDScroll"
	_hud_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hud_scroll.follow_focus = true
	add_child(_hud_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_scroll.add_child(_rows)
	for id in VITALS:
		var label := Label.new()
		label.name = id+"-label"
		label.text = id.capitalize()
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_rows.add_child(label)
		_labels[id] = label
		var bar := ProgressBar.new()
		bar.name = id
		bar.show_percentage = false
		bar.step = 0.0
		bar.custom_minimum_size = Vector2(0,12)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color.WHITE # Replaced from checked DATA before the view is revealed.
		bar.add_theme_stylebox_override("fill",fill)
		_rows.add_child(bar)
		_bars[id] = bar
	_effects = HFlowContainer.new()
	_rows.add_child(_effects)
	_status = Button.new()
	_status.text = "Vitals and effects details"
	_status.clip_text = true
	_status.pressed.connect(toggle_details)
	_rows.add_child(_status)
	_details_scroll = ScrollContainer.new()
	_details_scroll.position = Vector2(300,-180)
	_details_scroll.size = Vector2(360,400)
	_details_scroll.visible = false
	_details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_details_scroll.focus_mode = Control.FOCUS_ALL
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.035,0.04,0.055,0.98)
	background.content_margin_left = 12
	background.content_margin_right = 12
	_details_scroll.add_theme_stylebox_override("panel",background)
	add_child(_details_scroll)
	_details = VBoxContainer.new()
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details_scroll.add_child(_details)
	# Container minima settle after visibility, wrapping and theme changes.
	for item: Control in [_rows,_status,_effects] + _labels.values() + _bars.values():
		item.minimum_size_changed.connect(_invalidate_layout)
	visible = false
	theme_changed.connect(_sync_theme)
	if windows != null: windows.changed.connect(_window_changed)

func _draw() -> void:
	if not minimal: draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.035,0.055,0.98))

func bind(session: String, identity: String) -> bool:
	if not scope.is_empty(): retire(scope)
	if core == null or not core.actors.vital_projection(session,identity).ok: return false
	var config: Dictionary = core.actors.definitions.query("actor.baseline","vitals","player")
	if not config.ok: return false
	_binding += 1
	scope = session
	actor = identity
	core.gates.hud_bound = true
	_configuration = config.record.value.duplicate(true)
	for key: String in EFFECT_TEXT:
		effect_text[key] = preload("res://scripts/save/presentation.gd").text(core.actors.definitions,locale,"effects."+key,EFFECT_TEXT[key],{},"hud")
	capacity = int(_configuration.capacity)
	_invalidate_layout()
	custom_minimum_size.x = _configuration.width
	size.x = _configuration.width
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if _configuration.anchor == "right" else Control.PRESET_BOTTOM_LEFT)
	for id: String in _configuration.order:
		var target: Dictionary = _configuration.targets[id]
		var color: Array = target.color
		_bars[id].get_theme_stylebox("fill").bg_color = Color(color[0],color[1],color[2],color[3])
		_bars[id].custom_minimum_size.y = target.height*_ui_scale
		_rows.move_child(_labels[id],_rows.get_child_count()-1)
		_rows.move_child(_bars[id],_rows.get_child_count()-1)
	_rows.move_child(_effects,_rows.get_child_count()-1)
	_rows.move_child(_status,_rows.get_child_count()-1)
	refresh()
	return scope == session and actor == identity and not _model.is_empty()

func retire(session: String) -> void:
	if scope != session or scope.is_empty(): return
	var layer := _details_window
	_binding += 1
	_refreshing = false
	scope = ""
	actor = ""
	_order = []
	_icons = {}
	_compact = []
	passive_effects = []
	has_warning = false
	effect_text = EFFECT_TEXT.duplicate()
	_model = {}
	_configuration = {}
	_effects_revision = -2
	_invalidate_layout()
	visible = false
	_details_scroll.visible = false
	_details_window = ""
	release_navigation_focus()
	_trim(_effects,0)
	_trim(_details,0)
	if not layer.is_empty() and windows != null: windows.retire_layer(layer,session)

static func groups_valid(value: Variant) -> bool:
	if not value is Dictionary or value.size() != 3 or value.get("schema") != "disclosed-effects-v1" or not F.integer(value.get("revision"),0,1000000000) or not value.get("groups") is Array or value.groups.size() > 4096: return false
	var seen := {}
	for group: Variant in value.groups:
		if not group is Dictionary or group.size() != 5 or not group.get("id") is String or group.id.is_empty() or group.id.length() > 128 or seen.has(group.id) or not group.get("label") is String or group.label.length() > 256 or not group.get("icon") is String or group.icon.length() > 1024 or typeof(group.get("compact")) != TYPE_BOOL or not group.get("components") is Array or group.components.size() > 256: return false
		seen[group.id] = true
		var ids := {}
		for c: Variant in group.components:
			if not c is Dictionary or c.size() != 6 or not c.get("id") is String or c.id.is_empty() or c.id.length() > 128 or ids.has(c.id) or not c.get("label") is String or c.label.length() > 256 or not c.get("lifetime") is String or c.lifetime.length() > 512 or typeof(c.get("effective")) != TYPE_BOOL or typeof(c.get("suppressed")) != TYPE_BOOL or typeof(c.get("warning")) != TYPE_BOOL or (c.effective and c.suppressed): return false
			ids[c.id] = true
	return true

static func warned(group: Dictionary) -> bool:
	for c: Dictionary in group.components:
		if c.effective and not c.suppressed and c.warning: return true
	return false

func _window_changed() -> void:
	if not _details_window.is_empty() and not windows.layers().any(func(layer: Dictionary): return layer.id == _details_window and layer.window == "vitals_details"):
		_details_window = ""
	_sync_visibility()

func _sync_visibility() -> void:
	if scope.is_empty() or not is_node_ready(): return
	var state := core.snapshot()
	var ready: bool = state.session == scope and state.ready and not core.busy()
	var hud_visible := ready and core.gates.hud_visible()
	var top: Dictionary = windows.top() if windows != null else {}
	var details: bool = not _details_window.is_empty() and top.get("id") == _details_window
	var show_rows := hud_visible and not minimal
	var show_details := ready and details
	var blocked := not ready or (not top.is_empty() and not details)
	# The session shell can hide the parent independently during reconstruction.
	if visible != (hud_visible or show_details): visible = hud_visible or show_details
	if _details_scroll.visible != show_details: _details_scroll.visible = show_details
	if _rows.visible != show_rows: _rows.visible = show_rows
	if _hud_scroll.visible != show_rows: _hud_scroll.visible = show_rows
	if not blocked and get_index() != get_parent().get_child_count()-1:
		get_parent().move_child(self,get_parent().get_child_count()-1)
	var ignore := blocked or not show_rows
	var focus_gate := Control.FOCUS_BEHAVIOR_DISABLED if blocked else Control.FOCUS_BEHAVIOR_ENABLED
	if _status.disabled != blocked or focus_behavior_recursive != focus_gate:
		_apply_input(blocked)
	var filter := Control.MOUSE_FILTER_IGNORE if ignore else Control.MOUSE_FILTER_STOP
	if _hud_scroll.mouse_filter != filter: _hud_scroll.mouse_filter = filter
	if _hud_viewport != null and _hud_viewport.gui_disable_input != ignore:
		_hud_container.mouse_filter = Control.MOUSE_FILTER_IGNORE if ignore else Control.MOUSE_FILTER_PASS
		_hud_viewport.gui_disable_input = ignore
		if ignore: release_navigation_focus()

func _apply_input(blocked: bool) -> void:
	_status.disabled = blocked
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if blocked else Control.MOUSE_BEHAVIOR_ENABLED
	focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if blocked else Control.FOCUS_BEHAVIOR_ENABLED
	for button: Button in _effects.get_children(): button.disabled = blocked

func _invalidate_layout() -> void:
	_layout_dirty = true

func _apply_layout(area: Vector2) -> void:
	_layout_dirty = false
	_layout_area = area
	var margin := 18*_ui_scale
	size.x = minf(float(_configuration.get("width",280))*_ui_scale,maxf(64,area.x-margin*2))
	var available_height := minf(area.y-margin*2,_dock_rect.size.y-margin*2) if _dock_rect.has_area() else area.y-margin*2
	var height := minf(maxf(64,available_height),maxf(180*_ui_scale,_rows.get_combined_minimum_size().y))
	size.y = height
	_update_hud_target()
	position.y = area.y-height-margin
	position.x = area.x-size.x-margin if _configuration.get("anchor") == "right" else margin
	_details_scroll.size = Vector2(minf(360,area.x-36),minf(400,area.y-36))
	_details_scroll.global_position = Vector2(clampf(global_position.x+size.x+18,18,maxf(18,area.x-_details_scroll.size.x-18)),maxf(18,area.y-_details_scroll.size.y-18))
	var fixed_height: float = _status.get_combined_minimum_size().y+36
	for id: String in _bars:
		if _labels[id].visible: fixed_height += _labels[id].get_combined_minimum_size().y+4
		if _bars[id].visible: fixed_height += _bars[id].get_combined_minimum_size().y+4
	var row_height := maxf(28,_status.get_combined_minimum_size().y)+4
	var rows := maxi(0,int(floor((area.y-fixed_height)/row_height)))
	var columns := maxi(1,int(floor((size.x+4)/144)))
	_display_capacity = mini(capacity,maxi(0,rows*columns-1))
	_effects.visible = _configuration.effects_visible and rows > 0
	if not _effects.visible: _display_capacity = 0

func refresh() -> void:
	if _refreshing or core == null or scope.is_empty(): return
	_refreshing = true
	var binding := _binding
	_refresh_current(binding)
	if binding == _binding: _refreshing = false

func _current(binding: int) -> bool:
	if binding != _binding: return false
	if scope == core.snapshot().session: return true
	retire(scope)
	return false

func _refresh_current(binding: int) -> void:
	var projection: Dictionary = core.actors.presentation_projection(scope,actor)
	if not projection.ok:
		retire(scope)
		return
	var revision := core.disclosed_effects_revision(scope,actor)
	if not _current(binding): return
	var changed := false
	if revision != _effects_revision:
		var disclosed: Dictionary = core.disclosed_effects(scope,actor,effect_text) if revision >= 0 else {}
		if not _current(binding): return
		var available: bool = groups_valid(disclosed) and disclosed.revision == revision
		if not available: disclosed = {"schema":"disclosed-effects-v1","revision":0,"groups":[]}
		# The MAGIC revision includes the clock. Validate each new snapshot, but
		# compare only disclosed content and availability for control updates.
		changed = _model.is_empty() or available != _model.effects_available or disclosed.groups != _model.effects.groups
		if changed:
			if not _prepare_compact(disclosed.groups,binding): return
			_update_details(disclosed.groups,available)
			_model.order = _order
		_effects_revision = revision
		_model.effects_available = available
		_model.effects = disclosed

	_sync_visibility()
	var previous: Dictionary = _model.get("vitals",{})
	if previous.is_empty() or projection.current != previous.current or projection.maximum != previous.maximum or projection.breath != previous.breath or projection.fatigue_scale != previous.fatigue_scale:
		_update_vitals(projection,previous)
	# CHAR already detached this read, including metadata used by custom views.
	_model.vitals = projection
	var area := get_viewport_rect().size
	var layout := _layout_dirty or area != _layout_area
	if layout: _apply_layout(area)
	if changed or layout: _update_buttons()

func _update_vitals(projection: Dictionary, previous: Dictionary) -> void:
	for index in VITALS.size():
		var id: String = VITALS[index]
		var maximum: int = projection.maximum[id]
		var amount: int = projection.current[id] if id != "breath" else projection.breath.reserve
		if not previous.is_empty() and maximum == previous.maximum[id]:
			if id == "breath":
				if projection.breath == previous.breath: continue
			elif amount == previous.current[id] and (id != "fatigue" or previous.fatigue_scale == projection.fatigue_scale):
				continue
		var fraction := clampf(float(amount)/maximum,0,1) if maximum > 0 else 0.0
		var bar: ProgressBar = _bars[id]
		if bar.value != fraction*100: bar.value = fraction*100
		var target: Dictionary = _configuration.targets[id]
		var text: String
		if id == "fatigue":
			# Keep one internal64 unit visible, without trailing zeros.
			text = "%s  %s / %s" % [target.label,String.num(float(amount)/projection.fatigue_scale,6).trim_suffix(".0"),String.num(float(maximum)/projection.fatigue_scale,6).trim_suffix(".0")]
		else:
			text = "%s  %d / %d" % [target.label,amount,maximum]
		var label: Label = _labels[id]
		if label.text != text:
			label.text = text
			label.tooltip_text = text
		var exact: Label = _details.get_child(index)
		if exact.text != text: exact.text = text
		var shown: bool = target.visible and (id != "breath" or projection.breath.visible)
		var show_bar: bool = shown and _configuration.view in ["minimal","stock-bars"] and target.format == "bar"
		if bar.visible != show_bar or label.visible != shown:
			bar.visible = show_bar
			label.visible = shown
			_invalidate_layout()

func _prepare_compact(disclosed: Array, binding: int) -> bool:
	var groups := {}
	for group: Dictionary in disclosed:
		if group.compact: groups[group.id] = group
	var stable: Array = []
	var known := {}
	for id: String in _order:
		if groups.has(id):
			stable.append(id)
			known[id] = true
	var added: Array = []
	for id: String in groups:
		if not known.has(id): added.append(id)
	added.sort()
	stable.append_array(added)
	var order := []
	for warning: bool in [true,false]:
		for id: String in stable:
			if warned(groups[id]) == warning: order.append(id)
	# Keep only art needed by current slots. Build locally because resolving
	# a mod-backed target may synchronously retire or replace this binding.
	var icons := {}
	var compact := []
	var passive := []
	for index in mini(order.size(),capacity):
		var group: Dictionary = groups[order[index]]
		var key: String = group.icon
		if not icons.has(key):
			icons[key] = _icons[key] if _icons.has(key) else _resolve_icon(key)
			if not _current(binding): return false
		var warning := warned(group)
		compact.append({"label":group.label,"warning":warning,"texture":icons[key].labeled})
		if index < 16:
			passive.append({"id":group.id,"label":group.label,"warning":warning,"texture":icons[key].passive})
	_icons = icons
	_order = order
	_compact = compact
	passive_effects = passive
	has_warning = not passive.is_empty() and passive[0].warning
	return true

func _resolve_icon(key: String) -> Dictionary:
	if key.begins_with("spellbook:") and spellbook_art != null:
		var choice: Variant = JSON.parse_string(key.trim_prefix("spellbook:"))
		var resolved: Dictionary = spellbook_art.spell_icon(choice)
		return {"labeled":resolved.get("texture"),"passive":resolved.get("texture")}
	# Keep the existing per-view formats and generic fallback marker.
	if key.begins_with("res://") and key.get_extension().to_lower() in ["png","webp","jpg","svg"] and ResourceLoader.exists(key,"Texture2D"):
		var texture := load(key) as Texture2D
		return {"labeled":texture,"passive":texture}
	var texture: Texture2D
	if media != null and not key.is_empty():
		var resolved: Dictionary = media.resolve(key,"image")
		var data: Dictionary = resolved.get("resource",{})
		if resolved.get("ok",false):
			var bitmap: Image = resolved.get("image",data.get("image"))
			if bitmap == null and data.has("rgba"):
				bitmap = Image.create_from_data(data.width,data.height,false,Image.FORMAT_RGBA8,data.rgba)
			if bitmap != null and not bitmap.is_empty(): texture = ImageTexture.create_from_image(bitmap)
	return {"labeled":texture,"passive":texture}

func _update_buttons() -> void:
	var overflow := maxi(0,_order.size()-_display_capacity)
	_model.overflow = overflow
	var title: String = effect_text.details
	if not _effects.visible and _model.effects_available: title = "+%d  " % _order.size()+title
	if _status.text != title: _status.text = title
	var count := mini(_display_capacity,_compact.size())
	var total := count + int(overflow > 0)
	if total != _effects.get_child_count(): effect_rebuilds += 1
	_trim(_effects,total)
	for index in total:
		var button: Button
		if index < _effects.get_child_count():
			button = _effects.get_child(index)
		else:
			button = Button.new()
			button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			button.disabled = _status.disabled
			button.pressed.connect(open_details)
			_effects.add_child(button)
		var slot := index < count
		var entry: Dictionary = _compact[index] if slot else {}
		var title_text: String = "+"+str(overflow)
		if slot:
			title_text = ("◆ " if entry.texture == null else "")+("! " if entry.warning else "")+entry.label
		var extent := Vector2(minf(140*_ui_scale,size.x),28*_ui_scale) if slot else Vector2.ZERO
		if button.text != title_text: button.text = title_text
		if button.tooltip_text != entry.get("label",""): button.tooltip_text = entry.get("label","")
		if button.icon != entry.get("texture"): button.icon = entry.get("texture")
		if button.clip_text != slot: button.clip_text = slot
		if button.expand_icon != slot: button.expand_icon = slot
		if button.custom_minimum_size != extent: button.custom_minimum_size = extent

func _update_details(groups: Array, available: bool) -> void:
	var lines := []
	if not available: lines.append(effect_text.unavailable)
	for group: Dictionary in groups:
		lines.append(group.label)
		for c: Dictionary in group.components:
			lines.append("%s: %s (%s)%s" % [c.label,c.lifetime,effect_text.suppressed if c.suppressed else (effect_text.effective if c.effective else effect_text.inactive)," — "+effect_text.warning if c.effective and c.warning else ""])
	var total := VITALS.size()+lines.size()
	if total != _details.get_child_count(): effect_rebuilds += 1
	_trim(_details,total)
	while _details.get_child_count() < total:
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_details.add_child(label)
	for index in lines.size():
		var label: Label = _details.get_child(index+VITALS.size())
		if label.text != lines[index]: label.text = lines[index]
		var wrap := TextServer.AUTOWRAP_WORD_SMART if available else TextServer.AUTOWRAP_OFF
		if label.autowrap_mode != wrap: label.autowrap_mode = wrap

func _trim(container: Container, count: int) -> void:
	while container.get_child_count() > count:
		var child := container.get_child(-1)
		container.remove_child(child)
		child.queue_free()

func projection() -> Dictionary:
	return _model.duplicate(true)

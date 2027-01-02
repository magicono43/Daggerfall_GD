extends Control
## Host owns the window stack, grants, control routing and all hits. A
## trusted replacement receives only detached, already disclosed output.
const Profile = preload("res://scripts/data/place_map_profile.gd")
const Sheets = preload("res://scripts/data/map_sheets.gd")
const Destinations = preload("res://scripts/time/destinations.gd")
const Surface = preload("res://scripts/ui/place_surface.gd")
const Dialog = preload("res://scripts/ui/place_dialog.gd")
const Compass = preload("res://scripts/ui/automap_compass.gd")
const MapInput = preload("res://scripts/ui/place_map_input.gd")
var shell: RefCounted
var providers: RefCounted
var input: RefCounted
var scope := ""
var _origin_link := {}
var _pending_link_preview := false
var layer := ""
var local := false
var locale := ""
var settings := {}
var text := {}
var frame := {}
var model := {}
var selected := []
var marker := {}
var pins := []
var detail := false
var regions := {}
var by_sheet := {}
var destinations: RefCounted
var filters := {}
var trip_options := {"cautious":true,"inn":true}
var preferences_scope := ""
var sheet := -1
var page := 0
var sheet_image: Texture2D
var art := {}
var planes := {}
var pin_override := false
var canvas: Control
var surface: Control
var dialog: Control
var custom: Control
var icons: Control
var compass: Control
var heading: Label
var buttons := {}
var _title := ""
var navigation: RefCounted
var _ticks := 0
var _next_flash := 0
var _pending_site := ""
var _find_focus: WeakRef
var _destination_title := ""
var _poll := 0.0
var _repair := false
var _return_focus: WeakRef
var _updating := false

func bind(host: RefCounted) -> void:
	shell = host
	providers = shell.host.controller.providers
	input = MapInput.new(self)
	shell.core.retiring.connect(retire)
	shell.action_input.controller_changed.connect(release_input)

func _ready() -> void:
	name = "PlaceMap"
	z_index = 28
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	set_process(false)

func active() -> bool:
	return not layer.is_empty() and shell.windows.top().get("id") in [layer,dialog.layer] and not shell.core.busy() and shell._focus_hold==0 and shell.quit_phase.is_empty()

func _read_art(profile: Dictionary) -> bool:
	var source: RefCounted = providers.automap_art
	if source==null: return false
	if local:
		for id in ["frame","compass","compass_strip"]:
			var read: Dictionary = source.resolve(profile.art[id])
			if not read.ok: return false
			art[id] = read.texture
	else:
		planes = providers.classic.map_planes()
		if not planes.ok: return false
		if not profile.get("places",{}).get("colors",{}).has("identify"):
			settings.colors.identify = planes.colors[Sheets.PIN_COLORS].to_html(false)
		if not profile.get("places",{}).get("colors",{}).has("ink"):
			settings.colors.ink = "f3ef2c"
	for id: String in Sheets.ART:
		if local!=(id=="legend"): continue
		var read: Dictionary = source.sheet(id)
		if not read.ok: return false
		art[id] = read.texture
	return true

func parent_title() -> String:
	var read: Dictionary = shell.core.automap.profile()
	if not read.ok: return ""
	return Profile.text(Profile.settings(read.value.get("places",{})),providers.presentation.locale).parent

func open(town_map: bool, owner: Object = null, link := {}) -> Dictionary:
	var top: Dictionary = shell.windows.top()
	var scope_: String = shell.core.gates.session
	var world: RefCounted = shell.core.world
	var context: Dictionary = world.maps.context(scope_)
	var unavailable := {"ok":false,"kind":"unavailable"}
	if not layer.is_empty() or shell.core.busy() or context.is_empty() or not shell.core.snapshot().ready: return unavailable
	if top.get("window")=="journal":
		if owner!=shell.core.provider or not shell.core.quests.journal.attests(link) or town_map!=(link.precision=="exact" and not link.building.is_empty()): return unavailable
	elif not link.is_empty() or owner!=null or (not top.is_empty() and not (town_map and top.window=="automap" and context.area=="building")): return unavailable
	var read: Dictionary = shell.core.automap.profile()
	if not read.ok or read.content!=context.ticket: return unavailable
	var overrides: Dictionary = read.value.get("places",{})
	var resolved := Profile.settings(overrides)
	# Indoor visits retain an exterior host and pixel. Only the committed
	# area decides entry. TIME independently checks every quote and departure.
	if not town_map and context.area!="exterior" and not resolved.allow_indoor_browsing:
		if owner!=null and (not owner.has_method("authorizes_map_link") or not owner.authorizes_map_link(link.duplicate(true))): return unavailable
		if context!=world.maps.context(scope_) or shell.core.busy(): return unavailable
		var words := Profile.text(resolved,providers.presentation.locale)
		return {"ok":false,"kind":"travel_indoors","text":words.travel_indoors}
	local = town_map
	locale = providers.presentation.locale
	settings = resolved
	text = Profile.text(settings,locale)
	pin_override = overrides.get("colors",{}).has("pin")
	if preferences_scope!=scope_:
		preferences_scope = scope_
		trip_options = {"cautious":true,"inn":true}
		detail = settings.layers.details
		filters.clear()
	scope = scope_
	frame = context
	destinations = Destinations.new(shell.core,scope,settings,locale,filters)
	var selection := {}
	if owner!=null or not link.is_empty():
		selection = destinations.journal(owner,link)
		if not selection.ok:
			clear()
			return unavailable
		_origin_link = link.duplicate(true)
	regions = destinations.regions()
	for id: String in regions:
		var index: int = regions[id].sheet
		if Sheets.TILES.has(index): by_sheet[index] = id
	if not local and selection.is_empty():
		# JSON numbers may arrive as floats. Resolve through the same typed
		# sheet keys as hit testing and identification before the first draw.
		var player_sheet: int = regions.get(frame.region,{}).get("sheet",-1)
		if not settings.region_first or by_sheet.get(player_sheet)!=frame.region:
			destinations.change_region("")
	if not _read_art(read.value) or frame!=world.maps.context(scope):
		clear()
		return unavailable
	var previous := get_viewport().gui_get_focus_owner()
	_return_focus = weakref(previous) if previous!=null else null
	var opened: Dictionary = shell.windows.open("place-map",scope,{"hide_hud":true})
	if opened.kind!="applied" or frame!=world.maps.context(scope):
		if opened.kind=="applied": shell.windows.close(opened.id,true)
		clear()
		return unavailable
	layer = opened.id
	navigation = preload("res://scripts/ui/navigation_frame.gd").new()
	build()
	world.discovery.changed.connect(_invalidate)
	input.arm()
	show()
	set_process(true)
	fit()
	surface.grab_focus()
	if local:
		if not _origin_link.is_empty():
			if not town(_origin_link.site) or model.layout!=_origin_link.layout:
				close()
				return unavailable
			select_mark(_origin_link.building,true)
			if selected.is_empty():
				close()
				return unavailable
		elif not town(frame.town):
			_title = text.layout
			hover("")
			dialog.choices(destinations.pins(true),"town")
	else:
		if selection.is_empty(): region_view(player_point())
		else: region_view(Vector2(selection.destination.pixel) if selection.has("destination") else Vector2.INF)
		# A refusing display owns the child until the user chooses recovery.
		# Leave the attested selection with TIME, without quoting behind it.
		if not selection.is_empty():
			if _repair: _pending_link_preview = true
			else: _show_link(selection)
	if _repair and dialog.kind!="repair": dialog.repair()
	return {"ok":true}

func _show_link(selection: Dictionary) -> void:
	if selection.has("destination"): dialog.preview(selection)
	else: dialog.message(text.clue)

func retire(session: String) -> void:
	if session==scope: clear()
	if session==preferences_scope:
		filters = {}
		preferences_scope = ""

func _invalidate() -> void:
	# A grant can expire during a physics step or an owner callback.
	# Immediately withdraw the previous picture and hits. Rebuild once from
	# committed facts before the next presentation, outside the signal.
	canvas.modulate.a = 0.0
	# An external shader can ignore vertex modulation.
	if is_instance_valid(surface.camera): surface.camera.hide()
	if is_instance_valid(custom): custom.hide()
	surface.hits.clear()
	surface.dots.clear()
	pins = []

func clear() -> void:
	_origin_link = {}
	_pending_link_preview = false
	if shell.core.world.discovery.changed.is_connected(_invalidate): shell.core.world.discovery.changed.disconnect(_invalidate)
	hide()
	set_process(false)
	release_input()
	if is_instance_valid(dialog) and is_instance_valid(dialog.trip): dialog.trip.invalidate()
	if destinations!=null: destinations.retire()
	if is_instance_valid(canvas):
		canvas.hide()
		canvas.queue_free()
	layer = ""
	scope = ""
	art = {}
	planes = {}
	regions = {}
	by_sheet = {}
	frame = {}
	selected = []
	model = {}
	marker = {}
	pins = []
	text = {}
	settings = {}
	buttons = {}
	_ticks = 0
	_next_flash = 0
	_pending_site = ""
	_find_focus = null
	_destination_title = ""
	navigation = null
	sheet = -1
	page = 0
	_poll = 0
	_title = ""
	_repair = false
	destinations = null
	sheet_image = null
	canvas = null
	dialog = null
	surface = null
	custom = null
	icons = null
	compass = null
	heading = null
	_return_focus = null

func close() -> void:
	if not active(): return
	if not dialog.layer.is_empty(): dialog.dismiss(false)
	var previous: Control = _return_focus.get_ref() if _return_focus!=null else null
	if shell.windows.close(layer,true).kind!="applied": return
	clear()
	shell.action_input.native_handoff()
	shell.schedule_render()
	if is_instance_valid(previous): previous.grab_focus.call_deferred()

func back() -> void:
	if not active(): return
	if not dialog.layer.is_empty():
		if dialog.kind=="preview" and is_instance_valid(dialog.trip): dialog.trip.back()
		elif dialog.kind=="repair": close()
		else: dialog.dismiss()
	elif not _pending_site.is_empty(): cancel_target()
	elif _origin_link.is_empty() and not local and not destinations.region.is_empty(): change_region("")
	else: close()

func fit() -> void:
	var area := get_viewport_rect().size
	var factor := minf(area.x/320.0,area.y/240.0)*minf(1.0,providers.view_composition.effective_ui_scale())
	canvas.scale = Vector2(factor,1.2*factor)
	if factor>0: surface.fit_edges(canvas.scale)
	canvas.position = ((area-canvas.size*canvas.scale)*0.5).floor()

func click() -> void:
	providers.creation_art.play_dialog_click(shell.host)

func display(value: String) -> Dictionary:
	var font: Font = providers.creation_art.popup_font(ThemeDB.fallback_font)
	for i in value.length():
		var code := value.unicode_at(i)
		if code>32 and not font.has_char(code): return providers.presentation.literal(value,"small-ui")
	return {"font":font,"text":value}

func letters(control: Control, value: String) -> String:
	var render := display(value)
	control.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	control.add_theme_font_override("font",render.font)
	control.add_theme_font_size_override("font_size",7)
	control.add_theme_color_override("font_color",Color(settings.get("colors",Profile.COLORS).ink))
	control.add_theme_color_override("font_shadow_color",Color("5d4d0c"))
	control.add_theme_constant_override("shadow_offset_x",1)
	control.add_theme_constant_override("shadow_offset_y",1)
	control.add_theme_constant_override("line_spacing",0)
	return render.text

func ink(parent: Control, value: String, rect: Rect2) -> Label:
	var label := Label.new()
	label.clip_text = true
	label.position = rect.position
	label.text = letters(label,value)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.size = rect.size
	return label

func button(parent: Control, value: String, rect: Rect2, transparent: bool) -> Button:
	var item := Button.new()
	item.clip_text = true
	item.position = rect.position
	item.text = letters(item,value)
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.set_content_margin_all(0)
		style.bg_color = Color.TRANSPARENT if transparent or state=="focus" else Color("372918" if state=="normal" else "533719")
		style.border_color = Color(settings.colors.ink)
		style.set_border_width_all(1 if state=="focus" or (state=="hover" and settings.pointer_borders) else 0)
		item.add_theme_stylebox_override(state,style)
	if not settings.pointer_borders: navigation.styled(item)
	parent.add_child(item)
	item.size = rect.size
	return item

func _rect(id: String) -> Rect2:
	var r: Array = (settings.town if local else settings.region)[id]
	return Rect2(r[0],r[1],r[2],r[3])

func build() -> void:
	canvas = Control.new()
	canvas.size = Vector2(320,200)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(canvas)
	canvas.draw.connect(_frame)
	surface = Surface.new()
	canvas.add_child(surface)
	surface.setup(self)
	if settings.view!="stock.place-maps":
		var created: Dictionary = providers.automap_views.create(settings.view,true)
		if created.ok:
			custom = created.view
			custom.size = surface.size
			custom.mouse_filter = Control.MOUSE_FILTER_IGNORE
			surface.add_child(custom)
		else: _repair = true
	if local:
		var head := ColorRect.new()
		head.color = Color(0.08,0.055,0.03,0.78)
		head.position = Vector2(132,2)
		head.size = Vector2(186,11)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(head)
		compass = Compass.new()
		compass.frame = art.compass
		compass.strip = art.compass_strip
		var box := _rect("recenter")
		var factor := box.size/Vector2(74,19)
		compass.position = box.position+Vector2(0,1)*factor
		compass.size = Vector2(76,17)*factor
		compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(compass)
	var title_rect := Rect2(72,2,206,10) if settings.extra_controls else Rect2(0,2,320,10)
	heading = ink(canvas,"",Rect2(134,3,183,10) if local else title_rect)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	icons = Control.new()
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icons.size = canvas.size
	canvas.add_child(icons)
	icons.draw.connect(_icons)
	for id: String in (settings.town if local else settings.region):
		var extra: bool = id in (["town","label","inspect"] if local else ["world","list","zoom_out","zoom_in","recenter"])
		if extra and not local and not settings.extra_controls: continue
		var caption: String = {"zoom_in":"+","zoom_out":"-","recenter":"o"}.get(id,text[id]) if extra else ""
		var item := button(canvas,caption,_rect(id),not extra)
		buttons[id] = item
		item.tooltip_text = text[id]
		if settings.keys.has(id): item.tooltip_text += " ("+OS.get_keycode_string(int(settings.keys[id]))+")"
		if id in MapInput.HOLD:
			item.button_down.connect(_pointer_hold.bind(id,layer,true))
			item.button_up.connect(_pointer_hold.bind(id,layer,false))
		item.pressed.connect(_control.bind(id,layer))
	dialog = Dialog.new()
	dialog.size = canvas.size
	dialog.view = self
	dialog.hide()
	canvas.add_child(dialog)

func _pointer_hold(id: String, guard: String, pressed: bool) -> void:
	if layer!=guard: return
	if pressed and active() and dialog.layer.is_empty(): input.held.pointer = id
	else: input.held.erase("pointer")

func _control(id: String, guard: String) -> void:
	if layer!=guard or not active() or not dialog.layer.is_empty() or not refresh(): return
	if local or id in ["find","exit","world","list"]: click()
	command(id)

func _frame() -> void:
	if layer.is_empty(): return
	canvas.draw_rect(Rect2(-10000,-10000,20000,20000),Color.BLACK)
	canvas.draw_texture_rect(art.frame if local else art.overview,Rect2(0,0,320,200),false)
	if local: canvas.draw_texture_rect(art.legend,Rect2(0,190,320,10),false)
	# AMAP and the World Map exit have art baked into the frame. Cover
	# the vacated slot before drawing a moved control at its hit target.
	for id: String in (Profile.TOWN if local else Profile.REGION):
		if _moved_icon(id): canvas.draw_rect(_source_rect(id),Color("484544"))

func _source_rect(id: String) -> Rect2:
	var r: Array = (Profile.TOWN if local else Profile.REGION)[id]
	return Rect2(r[0],r[1],r[2],r[3])

func _moved_icon(id: String) -> bool:
	if local and id in ["town","inspect","label"]: return false
	if not local and id!="exit": return false
	return _source_rect(id)!=_rect(id)

func _icons() -> void:
	if layer.is_empty(): return
	for id: String in (Profile.TOWN if local else Profile.REGION):
		if _moved_icon(id) and id!="recenter":
			_crop(id,art.frame if local else art.overview,_source_rect(id),Vector2(320,200))
	if local: return
	for id: String in Profile.GROUPS:
		var texture: Texture2D = art.disabled if destinations.hidden.has(id) else art.enabled
		var rect: Array = Profile.REGION[id]
		_crop(id,texture,Rect2(rect[0]-50,rect[1]-175,rect[2],rect[3]),Vector2(179,22))
	for id in ["find","at"]:
		if buttons[id].visible: _crop(id,art.find,Rect2(0,0 if id=="find" else 11,45,11),Vector2(45,22))
	if buttons.horizontal.visible: icons.draw_texture_rect(art.right if page%2==0 else art.left,_rect("horizontal"),false)
	if buttons.vertical.visible: icons.draw_texture_rect(art.down if page<2 else art.up,_rect("vertical"),false)

func _crop(id: String, texture: Texture2D, rect: Rect2, base: Vector2) -> void:
	var factor := texture.get_size()/base
	icons.draw_texture_rect_region(texture,_rect(id),Rect2(rect.position*factor,rect.size*factor))

func _marker() -> Dictionary:
	if model.is_empty(): return {}
	var look: Dictionary = shell.view.automap_context(scope)
	if not look.ok: return {}
	return shell.core.world.maps.marker(scope,model.site,model.origin,look.forward)

func town(site: String, preserve := false) -> bool:
	if not local or site.is_empty(): return false
	var words := Profile.localized(settings.components,locale)
	var result: Dictionary = shell.core.world.maps.town(scope,site,locale,words)
	if not result.ok: return false
	var same: bool = preserve and model.get("site")==site and model.get("version")==result.version
	model = result
	if not same: selected = []
	if current_mark().is_empty(): selected = []
	marker = _marker()
	surface.reset_tiles(custom==null)
	_town_title()
	if same: surface.update_transform()
	else: surface.recenter()
	return true

func _town_title() -> void:
	_title = model.name
	var kind: String = marker.get("kind","")
	if text.has(kind): _title += " / "+text[kind]
	hover("")
	buttons.label.disabled = selected.is_empty()
	buttons.detail.tooltip_text = text.basic if detail else text.detailed

func current_mark() -> Dictionary:
	if selected.is_empty(): return {}
	for mark: Dictionary in model.get("marks",[]):
		if mark.building==selected: return mark
	return {}

func select_mark(key: Array, focus: bool) -> void:
	selected = key.duplicate()
	var mark := current_mark()
	if mark.is_empty():
		selected = []
		return
	if focus: surface.center = mark.point
	surface.update_transform()
	buttons.label.disabled = false
	dialog.inspect(mark)

func region_name() -> String:
	return regions.get(destinations.region,{}).get("name","")

func player_point() -> Vector2:
	if destinations.region.is_empty() or destinations.region!=frame.region: return Vector2.INF
	return Vector2(frame.pixel[0],frame.pixel[1])

func identify_player() -> void:
	if destinations.region.is_empty():
		var index: int = regions.get(frame.region,{}).get("sheet",-1)
		var valid: bool = index>=0 and by_sheet.get(index)==frame.region and surface.player_mask(index)
		identify(Vector2.INF,8 if valid else 0)
	elif sheet_image!=null:
		identify(Vector2(frame.pixel[0],frame.pixel[1]),8)
	else: identify(Vector2.INF,0)

func change_region(id: String, play_click := true) -> void:
	if destinations.change_region(id):
		if play_click and not id.is_empty(): click()
		region_view(player_point())

func region_view(at := Vector2.INF, forced_page := -1) -> void:
	var id: String = destinations.region
	sheet = regions.get(id,{}).get("sheet",-1)
	var count: int = Sheets.TILES.get(sheet,[]).size()
	page = forced_page if forced_page>=0 else (Sheets.page_for(sheet,at) if at.is_finite() else 0)
	sheet_image = null
	if count>0:
		var read: Dictionary = providers.automap_art.sheet(Sheets.target(sheet,page))
		if read.ok: sheet_image = read.texture
	buttons.horizontal.visible = count>1
	buttons.vertical.visible = count>2
	buttons.find.visible = not id.is_empty() or settings.scope=="world"
	if settings.extra_controls:
		for key in ["world","zoom_in","zoom_out","recenter"]: buttons[key].visible = not id.is_empty()
	if get_viewport().gui_get_focus_owner()==null: surface.grab_focus()
	_title = region_name()
	hover("")
	if forced_page>=0:
		# Page arrows change the projection only. Keep the current camera,
		# disclosure and remaining identification phases.
		surface.project_pins()
		icons.queue_redraw()
		_project_player()
		represent()
	else:
		reload_pins(false)
		surface.recenter()
	if not id.is_empty() and sheet_image==null and not _repair: dialog.message(text.layout)
	if forced_page>=0: return
	if at.is_finite() and destinations.preview().ok: identify(at,4)
	elif _origin_link.get("precision")=="partial": identify(Vector2.INF,0)
	else: identify_player()

func _project_player() -> void:
	if _ticks==0 or sheet_image==null or not _pending_site.is_empty() or not _destination_title.is_empty(): return
	surface.identify = Sheets.project(sheet,page,Vector2(frame.pixel[0],frame.pixel[1]))
	surface.overlay.queue_redraw()

func reload_pins(notify := true) -> void:
	pins = destinations.pins()
	surface.project_pins()
	icons.queue_redraw()
	if notify: represent()

func identify(at: Vector2, ticks: int) -> void:
	surface.identify = Sheets.project(sheet,page,at) if at.is_finite() else Vector2.INF
	_ticks = ticks
	_next_flash = Time.get_ticks_msec()+int(settings.identify_ms) if ticks>0 else 0
	surface.visible_flash = ticks>0
	surface.overlay.queue_redraw()

func enter_region() -> bool:
	if local or _ticks==0 or not destinations.region.is_empty() or not _origin_link.is_empty(): return false
	if not refresh(): return true
	if not regions.has(frame.region): return false
	change_region(frame.region)
	return true

func cancel_target() -> void:
	_pending_site = ""
	_restore_find_focus()
	_destination_title = ""
	destinations.cancel()
	identify(Vector2.INF,0)
	hover("")

func _restore_find_focus() -> void:
	if _find_focus==null: return
	var previous: Control = _find_focus.get_ref()
	_find_focus = null
	if surface.has_focus() and is_instance_valid(previous) and previous.is_visible_in_tree(): previous.grab_focus()

func finish_find() -> bool:
	if _pending_site.is_empty(): return false
	var id := _pending_site
	_pending_site = ""
	_restore_find_focus()
	identify(Vector2.INF,0)
	var result: Dictionary = destinations.preview()
	if result.get("site")==id and dialog.layer.is_empty(): dialog.confirm(result)
	else: cancel_target()
	return true

func select_place(id: String, from: String, ask := false) -> void:
	if not _pending_site.is_empty(): cancel_target()
	var result: Dictionary = destinations.choose(id,from)
	if not result.ok: dialog.message(text.lost); return
	if ask and not dialog.layer.is_empty(): dialog.dismiss(false)
	var at := Vector2(result.destination.pixel)
	if sheet!=regions[destinations.region].sheet or not Rect2(Vector2.ZERO,surface.size).has_point(Sheets.project(sheet,page,at)):
		region_view(at)
	else:
		var point := Sheets.project(sheet,page,at)
		if not Rect2(Vector2.ZERO,surface.size).has_point(surface.matrix*point):
			surface.center = point
			surface.update_transform()
		identify(at,4)
	if _repair:
		cancel_target()
		return
	_destination_title = region_name()+" : "+result.destination.name
	hover("")
	if not ask: dialog.preview(result)
	elif sheet_image==null:
		# A disclosed text result remains usable even without a regional raster.
		dialog.confirm(result)
	elif from in ["search","picker"]:
		_pending_site = id
		var previous := get_viewport().gui_get_focus_owner()
		if previous!=null: _find_focus = weakref(previous)
		surface.grab_focus()
	else:
		identify(Vector2.INF,0)
		dialog.confirm(result)

func _other_region(point: Vector2) -> String:
	if sheet_image==null: return ""
	var pixel := Sheets.inverse(sheet,page,surface.matrix.affine_inverse()*point)
	var read: Dictionary = shell.core.actors.definitions.point_query("geography.inputs",{"op":"political","pixel":[pixel.x,pixel.y]})
	var id: String = read.get("region","")
	return id if id!=destinations.region and regions.has(id) else ""

func hover(value: String) -> void:
	if not is_instance_valid(heading) or layer.is_empty(): return
	var label := _title if value.is_empty() else value
	if not _destination_title.is_empty(): label = _destination_title
	if heading.text!=label: heading.text = letters(heading,label)

func hover_point(p: Vector2, found: Array) -> void:
	if not found.is_empty():
		if local:
			for mark: Dictionary in model.marks:
				if found[0]==mark.building: hover(mark.label); return
		elif destinations.region.is_empty(): hover(regions[found[0]].name); return
		else: hover(region_name()+" : "+found[0].name); return
	elif not local:
		var other := _other_region(p)
		if not other.is_empty(): hover(text.switch.replace("{region}",regions[other].name)); return
	hover("")

func pick_point(p: Vector2, found: Array) -> void:
	if found.is_empty():
		if not local:
			var id := _other_region(p)
			if not id.is_empty(): change_region(id)
		return
	if local: select_mark(found[0],false)
	elif destinations.region.is_empty(): change_region(found[0])
	elif found.size()>1: dialog.choices(found,"pin")
	else: select_place(found[0].id,"pin",true)

func command(id: String, step := 0.08) -> void:
	if not active() or not dialog.layer.is_empty(): return
	if not _pending_site.is_empty() and id not in MapInput.HOLD and id!="exit": cancel_target()
	match id:
		"exit": back()
		"recenter": surface.recenter()
		"zoom_in","zoom_out": surface.magnify(pow(1.25,step/0.08*(1 if id=="zoom_in" else -1)))
		"left","right","forward","backward":
			var direction: Vector2 = {"left":Vector2.LEFT,"right":Vector2.RIGHT,"forward":Vector2.UP,"backward":Vector2.DOWN}[id]
			surface.pan(direction*step*100.0*surface.zoom)
		"rotate_left","rotate_right":
			if local:
				surface.angle += deg_to_rad(150.0*step)*(1 if id=="rotate_right" else -1)
				surface.update_transform()
		"detail":
			if local and not model.is_empty():
				detail = not detail
				surface.reset_tiles(custom==null)
				_town_title()
				surface.update_transform()
		"town","list":
			if local: dialog.choices(destinations.pins(true),"town")
			elif destinations.region.is_empty(): dialog.regions()
			else: dialog.choices(pins,"picker")
		"inspect":
			if local:
				if not selected.is_empty(): dialog.inspect(current_mark())
				elif not model.is_empty(): dialog.choices(model.marks,"marks")
				else: command("town")
			else: command("list")
		"label":
			if local and not selected.is_empty(): dialog.edit(current_mark())
		"find":
			if local or buttons.find.visible: dialog.find(local)
		"world":
			if not local:
				change_region("")
				if dialog.layer.is_empty(): surface.grab_focus()
		"at":
			if not local:
				identify_player()
				surface.grab_focus()
		"horizontal","vertical":
			if not local and buttons[id].visible: region_view(Vector2.INF,page^(1 if id=="horizontal" else 2))
		_:
			if not local and destinations.toggle(id):
				filters = destinations.hidden.duplicate()
				reload_pins()

func represent() -> void:
	if custom==null or _repair or _updating: return
	var disclosed := model.duplicate()
	disclosed.erase("version")
	disclosed.erase("origin")
	var snapshot := {"mode":"town" if local else ("world" if destinations.region.is_empty() else "region"),
		"viewport":surface.size,"transform":surface.matrix,"detail":detail,"selected":selected,
		"map":disclosed,"marker":marker,"region":destinations.region,"sheet":sheet,"page":page,
		"pins":pins,"dots":surface.dots,"filters":destinations.hidden,"title":_title}
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	_updating = true
	OS.add_logger(monitor)
	var accepted: Variant = custom.display(snapshot.duplicate(true))
	OS.remove_logger(monitor)
	_updating = false
	if layer.is_empty(): return
	if accepted!=true or not monitor.errors.is_empty() or not is_instance_valid(custom) or custom.is_queued_for_deletion() or custom.get_parent()!=surface:
		if is_instance_valid(custom): custom.hide()
		_repair = true
		dialog.repair()

func use_stock() -> void:
	if is_instance_valid(custom): custom.queue_free()
	custom = null
	_repair = false
	dialog.dismiss(false)
	if local and not model.is_empty(): surface.reset_tiles(true)
	elif not local: surface.project_pins()
	surface.update_transform()
	refresh()
	# A later display failure during navigation must not reopen the
	# original journal destination after its preview was dismissed.
	if not _pending_link_preview or not active(): return
	_pending_link_preview = false
	var selection: Dictionary = destinations.journal(shell.core.provider,_origin_link)
	if selection.ok: _show_link(selection)
	else: close()

func refresh() -> bool:
	if not active() or _updating: return false
	if not _origin_link.is_empty() and not shell.core.quests.journal.attests(_origin_link):
		close()
		return false
	var current: Dictionary = shell.core.world.maps.context(scope)
	if current.is_empty() or current.ticket!=frame.ticket or current.area!=frame.area or current.visit!=frame.visit or current.host!=frame.host:
		close()
		return false
	var language: String = providers.presentation.locale
	if current.revision!=frame.revision or language!=locale or current.town!=frame.town or current.region!=frame.region:
		var region: String = destinations.region
		var preview: bool = dialog.kind in ["preview","confirm"]
		if language!=locale:
			locale = language
			text = Profile.text(settings,locale)
			destinations.retire()
			destinations = Destinations.new(shell.core,scope,settings,locale,filters)
			destinations.change_region(region)
			regions = destinations.regions()
			for id: String in buttons:
				if not buttons[id].text.is_empty() and id not in ["zoom_in","zoom_out","recenter"]: buttons[id].text = letters(buttons[id],text[id])
		var old := frame
		frame = current
		canvas.modulate.a = 1.0
		if is_instance_valid(custom) and not _repair: custom.show()
		if not dialog.layer.is_empty() and not preview and not _repair: dialog.dismiss(false)
		if local:
			var id: String = model.get("site","")
			var follow: bool = id==old.town and old.town!=frame.town
			if not town(frame.town if follow else id,not follow):
				model = {}
				marker = {}
				selected = []
				surface.reset_tiles(false)
				surface.update_transform()
				_title = text.layout
				hover("")
				dialog.message(text.layout)
		else:
			_title = region_name()
			if not _pending_site.is_empty() and not destinations.preview().ok: cancel_target()
			elif _pending_site.is_empty():
				if not preview and old.region!=frame.region and _origin_link.is_empty(): identify_player()
				else: identify(Vector2.INF,0)
			hover("")
			reload_pins()
			if preview and not destinations.preview().ok:
				cancel_target()
				dialog.message(text.lost)
		return false
	var moved: bool = not local and _ticks>0 and frame.pixel!=current.pixel
	frame = current
	if moved: _project_player()
	if dialog.kind in ["preview","confirm"] and not destinations.preview().ok:
		cancel_target()
		dialog.message(text.lost)
		return false
	if local and shell.windows.no_ui_pause and not model.is_empty():
		var next := _marker()
		if next!=marker:
			marker = next
			_town_title()
			surface.overlay.queue_redraw()
			represent()
	return true

func _process(delta: float) -> void:
	if layer.is_empty(): return
	if shell.core.gates.session!=scope or (not active() and not shell.windows.layers().any(func(row): return row.id==layer)):
		clear()
		return
	visible = active()
	if not visible:
		release_input()
		return
	if frame.revision!=shell.core.world.discovery.revision or locale!=providers.presentation.locale or _poll>=0.15:
		_poll = 0
		if not refresh(): return
		fit()
	_poll += delta
	if _ticks>0 and Time.get_ticks_msec()>=_next_flash:
		_ticks -= 1
		_next_flash = Time.get_ticks_msec()+int(settings.identify_ms) if _ticks>0 else 0
		var lit := _ticks>0 and _ticks%2==0
		if lit!=surface.visible_flash:
			surface.visible_flash = lit
			surface.overlay.queue_redraw()
		if _ticks==0 and not _pending_site.is_empty(): finish_find()
	if is_instance_valid(dialog.trip) and dialog.trip.counting():
		dialog.trip.tick(Time.get_ticks_usec())
	elif dialog.layer.is_empty():
		input.advance(minf(delta,0.05))
		if local: compass.set_camera_yaw(surface.angle)

func release_input() -> void:
	if surface!=null: surface.drag = 0
	if input!=null: input.reset()

func route(event: InputEvent) -> bool:
	return active() and input.route(event)

extends Control
## Passive drawing only. Geometry and facts arrive from the scoped HUD presenter.
const Data = preload("res://scripts/data/hud_profiles.gd")
var model := {}
var _routine: Label
var _announcement: Label
var _popup_clip: Control
var _popup_labels: Array[Label] = []
var geometry := {} # Current display rectangles, also exposed to focused checks.
var _label_styles := {} # Last submitted style per owned label; dies with this view.
func capabilities() -> Dictionary: return {"contract":"hud-view-v1","targets":Data.TARGETS}
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_popup_clip = Control.new(); _popup_clip.clip_contents = true; _popup_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_clip)
	# Validation permits at most sixteen rows plus one outgoing row.
	for id in range(18):
		var label := Label.new(); label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true
		label.add_theme_constant_override("line_spacing",0)
		label.add_theme_color_override("font_shadow_color",Color8(93,77,12))
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.name = "Announcement" if id == 17 else "PopupRow"+str(id)
		if id == 17: add_child(label); _announcement = label
		else: _popup_clip.add_child(label); _popup_labels.append(label)
	_routine = _popup_labels[0]
func present(value: Dictionary) -> void:
	model = value # Detached bounded presentation packet; no domain authority.
	if not is_node_ready(): return
	geometry.clear()
	for key in Data.TARGETS: geometry[key] = target_rect(key)
	style_label(_announcement,model.announcement,geometry.announcement,"announcement")
	var rect: Rect2 = geometry.routine
	_popup_clip.position = model.frame.position
	_popup_clip.size = Vector2(model.frame.size.x,minf(model.frame.size.y,rect.end.y-model.frame.position.y))
	var rows: Array = model.get("routine_rows",[model.routine] if not model.routine.is_empty() else [])
	var y: float = rect.position.y-model.frame.position.y
	var spacing: float = model.profile.notices.get("spacing",1.0)*model.scale
	for i in _popup_labels.size():
		var label := _popup_labels[i]
		if i >= rows.size(): label.hide(); continue
		# Do not squeeze the label to a single pixel on every scroll frame.
		# Measure the same line height and spacing that the Label draws.
		style_label(label,rows[i],Rect2(Vector2(rect.position.x-model.frame.position.x,y),Vector2(rect.size.x,label.size.y)),"routine")
		var count := clampi(label.get_line_count(),1,4)
		var height := label.get_line_height()*count
		if i == 0: y -= (height+spacing)*float(model.get("routine_scroll",0))
		label.position.y = y
		if label.size.y != height: label.size.y = height
		y += height+spacing
	if model.get("vitals_only",false):
		_announcement.hide()
		for label: Label in _popup_labels: label.hide()
	queue_redraw()
func announcement_visible(text: String) -> bool:
	return _announcement.is_visible_in_tree() and _announcement.text==text and _announcement.size.x>0 and _announcement.size.y>=_announcement.get_line_height() and _announcement.get_line_count()<=_announcement.max_lines_visible

func style_label(label: Label, text: String, rect: Rect2, id: String) -> void:
	if label.position != rect.position: label.position = rect.position
	if label.size != rect.size: label.size = rect.size
	if label.text != text: label.text = text
	if label.visible != not text.is_empty(): label.visible = not text.is_empty()
	var font: Font = model.font if text.to_utf8_buffer().size() == text.length() else model.fallback_font
	var font_size := maxi(12,roundi(float(model.profile.notices.font_size)*model.scale))
	var shadow := maxi(1,roundi(model.scale))
	var style := [color_for(id),font,font_size,shadow]
	if _label_styles.get(label.get_instance_id(),[]) != style:
		label.add_theme_color_override("font_color",style[0])
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",font_size)
		label.add_theme_constant_override("shadow_offset_x",shadow)
		label.add_theme_constant_override("shadow_offset_y",shadow)
		_label_styles[label.get_instance_id()] = style
	var lines := 4 if id == "routine" else maxi(1,floori(rect.size.y/font.get_height(font_size)))
	if label.max_lines_visible != lines: label.max_lines_visible = lines
func color_for(key: String) -> Color:
	var c: Array = model.profile.targets[key].color
	return Color(c[0],c[1],c[2],c[3])
func target_rect(key: String) -> Rect2:
	var t: Dictionary = model.profile.targets[key]
	var frame: Rect2 = model.frame
	var area: Rect2 = model.dock if model.dock.has_area() and key in ["vitals","mode","compass","effects"] else frame
	var extent := Vector2(t.size[0],t.size[1])*float(model.scale)
	var anchor := Vector2(t.anchor[0],t.anchor[1])
	var point: Vector2 = area.position+area.size*anchor+Vector2(t.offset[0],t.offset[1])*float(model.scale)
	if key == "crosshair": point = model.aim+Vector2(t.offset[0],t.offset[1])*float(model.scale)
	var rect := Rect2(point-extent*anchor,extent)
	var labeled: Rect2 = model.get("labeled_rect",Rect2())
	if labeled.has_area() and rect.intersects(labeled):
		if key == "mode": rect.position.x = labeled.end.x+4*model.scale
		elif key == "compass": rect.position.y = labeled.position.y-rect.size.y-4*model.scale
	if key != "crosshair":
		rect.size = rect.size.min(area.size)
		rect.position = rect.position.clamp(area.position,area.end-rect.size)
	return rect
func _draw() -> void:
	if model.is_empty(): return
	var scale_: float = model.scale
	if model.crosshair and model.aim_valid:
		var r: Rect2 = geometry.crosshair
		var c := color_for("crosshair")
		var texture: Texture2D = model.textures.get("crosshair")
		if texture != null: draw_texture_rect(texture,r,false,c)
		else: draw_crosshair(r,c)
	if model.compass: draw_compass(geometry.compass)
	if model.minimal and not model.vitals.is_empty(): draw_vitals()
	if model.get("vitals_only",false): return
	var mode_rect: Rect2 = geometry.mode
	var icon: Texture2D = model.textures.get(model.mode)
	if icon != null: draw_texture_rect(icon,mode_rect,false,color_for("mode"))
	else: draw_text(model.mode_label,mode_rect,color_for("mode"),maxi(12,roundi(8*scale_)))
	if model.minimal and not model.effects.is_empty(): draw_effects(geometry.effects)
func draw_crosshair(r: Rect2, c: Color) -> void:
	var centre := r.get_center().floor()
	var radius: float = maxf(2,r.size.x/2)
	var gap: float = maxf(1,float(model.scale)*0.5)
	draw_line(centre+Vector2(-radius,0),centre+Vector2(-gap,0),Color.BLACK,2)
	draw_line(centre+Vector2(gap,0),centre+Vector2(radius,0),Color.BLACK,2)
	draw_line(centre+Vector2(0,-radius),centre+Vector2(0,-gap),Color.BLACK,2)
	draw_line(centre+Vector2(0,gap),centre+Vector2(0,radius),Color.BLACK,2)
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		draw_line(centre-axis*radius,centre-axis*gap,c,1)
		draw_line(centre+axis*gap,centre+axis*radius,c,1)
func draw_text(text: String, rect: Rect2, color: Color, font_size: int) -> void:
	var font: Font = model.fallback_font
	var shown := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
	if shown.x > rect.size.x:
		while text.length() > 1 and font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > rect.size.x: text = text.left(-1)
		text += "…"
	draw_string(font,rect.position+Vector2(1,font.get_ascent(font_size)+1),text,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x,font_size,Color.BLACK)
	draw_string(font,rect.position+Vector2(0,font.get_ascent(font_size)),text,HORIZONTAL_ALIGNMENT_LEFT,rect.size.x,font_size,color)
func draw_vitals() -> void:
	var r: Rect2 = geometry.vitals
	var config: Dictionary = model.vital_config
	var cursor := r.position
	var number_row := 0
	for id: String in config.order:
		var t: Dictionary = config.targets[id]
		if not t.visible or (id == "breath" and not model.vitals.breath.visible): continue
		var maximum: int = model.vitals.maximum[id]
		var current: int = model.vitals.breath.reserve if id == "breath" else model.vitals.current[id]
		var fraction := clampf(float(current)/maximum,0,1) if maximum > 0 else 0.0
		var height: float = r.size.y*float(t.height)/32.0
		var bar := Rect2(Vector2(cursor.x,r.end.y-height),Vector2(r.size.x,height))
		var c: Array = t.color
		var color := Color(c[0],c[1],c[2],c[3])
		if t.format == "numbers":
			var text := "%s %d/%d" % [t.label,current,maximum]
			draw_text(text,Rect2(Vector2(r.position.x,r.position.y+number_row*12*model.scale),Vector2(150*model.scale,12*model.scale)),color,maxi(12,roundi(8*model.scale)))
			number_row += 1
		else:
			var texture: Texture2D = model.textures.get(id)
			var layers: Dictionary = model.get("vital_layers",{}).get(id,{"fill":fraction,"loss":fraction,"gain":fraction})
			if maximum <= 0: layers = {"fill":0.0,"loss":0.0,"gain":0.0}
			if id != "breath" and model.profile.has("vitals_animation"):
				var a: Dictionary = model.profile.vitals_animation
				var loss: Array = a.loss_colors[id]; var gain: Array = a.gain_colors[id]
				draw_reserve(null,bar,layers.loss,Color(loss[0],loss[1],loss[2],loss[3]))
				draw_reserve(null,bar,layers.gain,Color(gain[0],gain[1],gain[2],gain[3]))
			draw_reserve(texture,bar,layers.fill,color_for("vitals") if texture != null else color)
		cursor.x += bar.size.x+4*model.scale
func draw_reserve(texture: Texture2D, bar: Rect2, fraction: float, color: Color) -> void:
	var height := roundf(bar.size.y*clampf(fraction,0,1))
	if height <= 0: return
	var dest := Rect2(Vector2(bar.position.x,bar.end.y-height),Vector2(bar.size.x,height))
	if texture == null: draw_rect(dest,color)
	else:
		var source_height: float = texture.get_height()*height/bar.size.y
		# DFU VerticalProgress samples UV 0..amount after its Unity image flip.
		# Our decoded image is top-down: retain the bright cap at the moving top.
		draw_texture_rect_region(texture,dest,Rect2(0,0,texture.get_width(),source_height),color)
func draw_effects(rect: Rect2) -> void:
	var side: float = rect.size.y
	var slots := maxi(0,floori((rect.size.x-20*model.scale)/(side+2*model.scale)))
	var count := mini(slots,model.effects.size())
	for i in count:
		var effect: Dictionary = model.effects[i]
		if effect.warning and model.get("blink_off",false): continue
		var r := Rect2(rect.position+Vector2(i*(side+2*model.scale),0),Vector2(side,side))
		if effect.texture != null: draw_texture_rect(effect.texture,r,false)
		else: draw_text("◆",r,color_for("effects"),maxi(12,roundi(8*model.scale)))
		if effect.warning:
			draw_rect(r,Color(1,0.9,0.2),false,1)
			draw_text("!",r,Color.YELLOW,maxi(12,roundi(8*model.scale)))
	if model.effect_total > count:
		draw_text("+"+str(model.effect_total-count),Rect2(rect.position+Vector2(count*(side+2*model.scale),0),Vector2(20*model.scale,side)),color_for("effects"),maxi(12,roundi(8*model.scale)))
func draw_compass(rect: Rect2) -> void:
	var frame: Texture2D = model.textures.get("compass")
	var strip: Texture2D = model.textures.get("compass-strip")
	if frame != null and strip != null:
		# Classic strip has one 258-pixel revolution plus the 64-pixel window wrap.
		var margin := rect.size/Vector2(frame.get_size())*2
		var interior := Rect2(rect.position+margin,rect.size-margin*2)
		draw_texture_rect_region(strip,interior,Rect2(floorf(fposmod(model.heading,360.0)/360.0*258),0,64,strip.get_height()))
		draw_texture_rect(frame,rect,false,color_for("compass"))
	else:
		draw_rect(rect,Color(0.20,0.14,0.07,0.94))
		draw_rect(rect,Color(0.6,0.48,0.16),false,2)
		draw_text(model.cardinal,rect.grow(-4),Color(0.95,0.83,0.48),maxi(12,roundi(9*model.scale)))
	# A directional pointer in the compass's own scale and coordinate space.
	# Only a normalized bearing and authorized tint reach the HUD.
	var unit: Vector2 = rect.size/Vector2(frame.get_size()) if frame != null else Vector2.ONE*model.scale
	for marker: Dictionary in model.get("tracking",{}).values():
		var tip: Vector2 = rect.position+Vector2((rect.size.x-5*unit.x)*marker.fraction,-3*unit.y)
		for row in 3:
			draw_rect(Rect2((tip+unit*row).round(),Vector2((5-2*row)*unit.x,unit.y).ceil()),marker.color)

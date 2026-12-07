extends SceneTree
## Actual native label styles/images must match unconditional theme submission.
const Canvas = preload("res://scripts/ui/minimal_hud_canvas.gd")
var checks := 0
var failures := []
var folder := "res://tests/.runs/hud-style-submissions-"+str(Time.get_ticks_usec())
class Legacy extends Canvas:
	func style_label(label: Label, text: String, rect: Rect2, id: String) -> void:
		label.position = rect.position; label.size = rect.size
		label.text = text; label.visible = not text.is_empty()
		label.add_theme_color_override("font_color",color_for(id))
		var font: Font = model.font if text.to_utf8_buffer().size() == text.length() else model.fallback_font
		label.add_theme_font_override("font",font)
		var font_size := maxi(12,roundi(float(model.profile.notices.font_size)*model.scale))
		label.add_theme_font_size_override("font_size",font_size)
		label.max_lines_visible = maxi(1,floori(rect.size.y/font.get_height(font_size)))
		label.add_theme_constant_override("shadow_offset_x",maxi(1,roundi(model.scale)))
		label.add_theme_constant_override("shadow_offset_y",maxi(1,roundi(model.scale)))
func _init() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--evidence-root="): folder = argument.trim_prefix("--evidence-root=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)); call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func settle() -> void:
	for index in 4: await process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
func native_state(label: Label) -> Array:
	return [label.position,label.size,label.text,label.visible,label.get_theme_color("font_color"),label.get_theme_font("font"),label.get_theme_font_size("font_size"),label.get_theme_constant("shadow_offset_x"),label.get_theme_constant("shadow_offset_y"),label.max_lines_visible,label.get_line_count()]
func compare(actual: Control, legacy: Control, viewport: SubViewport, packet: Dictionary, id: String) -> void:
	actual.present(packet); legacy.present(packet)
	actual.show(); legacy.hide(); await settle()
	check(id+" announcement native state",native_state(legacy._announcement),native_state(actual._announcement))
	for index in packet.routine_rows.size(): check(id+" routine native state "+str(index),native_state(legacy._popup_labels[index]),native_state(actual._popup_labels[index]))
	if DisplayServer.get_name() != "headless":
		var image: Image = viewport.get_texture().get_image()
		actual.hide(); legacy.show(); await settle()
		check(id+" exact held pixels",true,image.get_data() == viewport.get_texture().get_image().get_data())
		image.save_png(folder.path_join("hud-"+id+".png"))
func run() -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(640,400); viewport.disable_3d = true; viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(viewport)
	var actual := Canvas.new(); var legacy := Legacy.new(); actual.size = Vector2(640,400); legacy.size = actual.size; viewport.add_child(actual); viewport.add_child(legacy)
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/hud.json")).entries[0].value
	var packet := {"profile":profile,"frame":Rect2(0,0,640,400),"dock":Rect2(),"scale":2.0,"aim":Vector2(320,200),"aim_valid":true,"heading":0.0,"cardinal":"N","crosshair":true,"compass":false,"mode":"grab","mode_label":"Grab","minimal":false,"vitals":{},"vital_config":{},"effects":[],"effect_total":0,"textures":{},"routine":"Short notice.","announcement":"","font":ThemeDB.fallback_font,"fallback_font":ThemeDB.fallback_font,"routine_rows":["Short notice.","Another notice that wraps over more than one line when the available width becomes narrow."],"routine_scroll":0.2}
	await compare(actual,legacy,viewport,packet,"initial")
	actual.show(); legacy.hide()
	var notifications := [0]
	actual._announcement.theme_changed.connect(func(): notifications[0] += 1)
	for index in 10:
		packet.heading = float(index); actual.present(packet)
	await settle()
	check("unchanged styles do not notify label theme again",0,notifications[0])
	check("style cache is bounded by current labels",3,actual._label_styles.size())
	packet.profile = profile.duplicate(true); packet.profile.targets.announcement.color = [0.3,1.0,0.4,1.0]
	packet.profile.notices.font_size = 11; packet.scale = 1.5; packet.frame = Rect2(30,20,500,320)
	packet.announcement = "A newly visible announcement."
	await compare(actual,legacy,viewport,packet,"restyled")
	var font := FontVariation.new(); font.base_font = ThemeDB.fallback_font; packet.font = font
	packet.routine_rows = ["New font.","Accented text: café."]; packet.routine_scroll = 0.75
	await compare(actual,legacy,viewport,packet,"font")
	check("non-ASCII row uses fallback font",packet.fallback_font,actual._popup_labels[1].get_theme_font("font"))
	packet.announcement = ""; packet.routine_rows = []; packet.routine_scroll = 0.0
	await compare(actual,legacy,viewport,packet,"hidden")
	check("empty announcement hides actual label",false,actual._announcement.visible)
	packet.announcement = "Restored."; packet.routine_rows = ["New current notice."]
	await compare(actual,legacy,viewport,packet,"revealed")
	viewport.free()
	print(JSON.stringify({"suite":"hud-style-submissions","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

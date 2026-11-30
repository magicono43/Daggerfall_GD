extends RefCounted
## Full *visual catalog* qualification, not gameplay/corpus/project qualification.
const Data = preload("res://scripts/data/enemy_visuals.gd")
const Resources = preload("res://scripts/av/enemy_visual_resources.gd")
const Visual = preload("res://scripts/av/enemy_visuals.gd")
var checks: Array = []
var evidence := {}
var resources: RefCounted
var gallery: Control
var cards: Array = []
var page := 0
var direction := 0
var state := "idle"
var gender := "male"
var phase := 0.0
var done := false
var inventory: Dictionary
func check(name: String, expected: Variant, actual: Variant) -> void:
	checks.append({"scenario":name,"expected":expected,"actual":actual})
func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_string(text)
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	inventory = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/classic_visual_inventory.json"))
	var controller: RefCounted = shell.controller
	controller.settings.effective["startup/show_setup"] = true
	# Real package publication and captured loose override on the new selector.
	if fixture.get("check_catalog",false):
		var root: String = controller.mods.root
		write(root.path_join("Mods/Catalog/mod.json"),JSON.stringify({"manifest_version":1,"id":"visual.catalog-test","name":"Catalog selector probe","version":"1.0.0","capabilities":["data.enemy-visuals-v1"],"content":["selectors.json"]}))
		write(root.path_join("Mods/Catalog/selectors.json"),JSON.stringify({"domain":Data.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"classic-1","value":{"profiles":{"male":"missing-profile","female":"classic-1-male"}}}]}))
		write(root.path_join("Overrides/catalog.json"),JSON.stringify({"domain":Data.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"classic-2","value":{"profiles":{"male":"watch","female":"classic-2-male"}}}]}))
		controller.mods.rescan(); controller.mods.edit("visual.catalog-test","toggle")
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	if fixture.get("check_catalog",false):
		check("missing appearance profile rejects atomically",[false,-1],[controller.prepared_content.get("ok",false),controller.providers.definitions.content_ticket()])
		write(controller.mods.root.path_join("Mods/Catalog/selectors.json"),JSON.stringify({"domain":Data.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"classic-1","value":{"profiles":{"male":"rat","female":"classic-1-male"}}}]}))
		controller.mods.rescan(); controller.check_content()
	check("full adapter composition prepares",true,controller.prepared_content.get("ok",false))
	evidence.preparation_usec = Time.get_ticks_usec()-started
	if not controller.prepared_content.get("ok",false): evidence.preparation = controller.prepared_content; return result()
	check("catalog commits through normal startup",true,controller.continue_to_menu("run").ok)
	resources = Resources.new(); resources.definitions = controller.providers.definitions; resources.classic = controller.providers.classic; resources.media = controller.providers.media
	if fixture.get("check_catalog",false): await qualify(shell,fixture)
	if DisplayServer.get_name() != "headless": await preview(shell,fixture)
	resources.clear()
	check("catalog retirement releases realized media",true,resources._images.is_empty() and resources._profiles.is_empty() and resources._textures.is_empty())
	return result()
func qualify(shell: Control, fixture: Dictionary) -> void:
	var adapter := Data.new()
	check("pinned appearance inventory",62,inventory.appearances.size())
	check("pinned archive inventory",59,inventory.archives.size())
	check("pinned added record inventory",3839,inventory.new_records)
	var profiles := {}; var image_entries: Array = []
	for path in ["res://content/npc/visuals.json","res://content/npc/classic_visuals.json"]:
		for entry in JSON.parse_string(FileAccess.get_file_as_string(path)).entries:
			if entry.value.kind == "image": image_entries.append(entry)
			if entry.value.kind == "profile": profiles[entry.id] = entry.value
	check("pinned profile inventory",76,profiles.size())
	check("pinned frame inventory",3899,image_entries.size())
	for item in inventory.appearances:
		for sex in ["male","female"]:
			var binding := Data.appearance(resources.definitions,int(item.classic_id),sex)
			var expected: String = "rat" if item.classic_id == 1 and sex == "male" else "watch" if item.classic_id == 2 and sex == "male" else item.profiles[sex]
			check("appearance %d %s" % [item.classic_id,sex],expected,binding.get("profile","unavailable"))
	check("package selector provenance","visual.catalog-test",Data.appearance(resources.definitions,1,"male").provider.provider)
	check("loose selector provenance","@loose",Data.appearance(resources.definitions,2,"male").provider.provider)
	check("unknown gender rejects",false,Data.appearance(resources.definitions,1,"unknown").ok)
	check("unknown enemy rejects",false,Data.appearance(resources.definitions,127,"male").ok)
	check("unused horse explicitly omitted",true,Data.appearance(resources.definitions,39,"male").omitted)
	for id in profiles:
		var profile: Dictionary = resources.profile(id)
		check("profile realizes "+id,true,profile.get("ok",false))
		resources.clear()
	var errors: Array = []; var decoded := 0
	var decoder := preload("res://scripts/data/classic_image.gd").new()
	for archive in inventory.archives:
		var name: String = inventory.archives[archive].file
		var bytes := FileAccess.get_file_as_bytes(fixture.classic_source.path_join(name))
		check("pinned classic hash "+name,inventory.archives[archive].sha256,preload("res://scripts/data/actor_input_formats.gd").sha256(bytes))
		for entry in image_entries:
			if int(entry.value.source.archive) != int(archive): continue
			var read := decoder.decode(bytes,name,int(entry.value.source.record),int(entry.value.source.frame))
			if not read.ok: errors.append({"id":entry.id,"result":read})
			else: decoded += 1
		await shell.get_tree().process_frame
	check("all catalog frames decode",3899,decoded)
	check("catalog decoder failures",[],errors)
	var fish: Dictionary = profiles["classic-11-male"].states.move.directions[0]
	check("slaughterfish source identity",11,int(inventory.appearances.filter(func(v: Dictionary): return v.label == "Slaughterfish")[0].classic_id))
	check("slaughterfish ping-pong endpoints",["mobile-266-0-0","mobile-266-0-1","mobile-266-0-2","mobile-266-0-3","mobile-266-0-4","mobile-266-0-5","mobile-266-0-4","mobile-266-0-3","mobile-266-0-2","mobile-266-0-1"],fish.images)
	check("female thief idle correction","mobile-483-11-0",profiles["classic-134-female"].states.idle.directions[1].images[0])
	check("ghost special orientation",[true,false],[profiles["classic-18-male"].states.move.directions[2].mirror,profiles["classic-18-male"].states.move.directions[6].mirror])
	check("wereboar ordinary orientation",[false,true],[profiles["classic-14-male"].states.move.directions[2].mirror,profiles["classic-14-male"].states.move.directions[6].mirror])
	check("zombie ordinary movement",8,profiles["classic-17-male"].states.move.directions[0].images.size())
	check("flying idle cadence",10,profiles["classic-1-male"].states.idle.fps)
	check("ghost movement loop idle cadence",6,profiles["classic-18-male"].states.idle.fps)
	check("fish movement loop idle cadence",6,profiles["classic-11-male"].states.idle.fps)
	check("pinned diagonal correction count",2,inventory.corrections.size())
	var bad: Dictionary = {"schema":Data.VERSION,"kind":"appearance","classic_id":1,"label":"bad","profiles":{"male":"rat"},"provenance":{"source":"test"}}
	check("incomplete gender selector rejects",true,not adapter.validate_record("bad",bad).is_empty())
	bad.profiles.female = "rat"; bad.classic_id = 999
	check("unbounded source ID rejects",true,not adapter.validate_record("bad",bad).is_empty())
	var started := Time.get_ticks_usec()
	for index in 1000: Data.appearance(resources.definitions,index%39,"male")
	evidence.point_queries = {"count":1000,"usec":Time.get_ticks_usec()-started,"catalog_records":4037}
	evidence.decoded_frames = decoded; evidence.source_archives = 59
	# Actual selected package image cache identity, with detached owner projection.
	var first: Dictionary = resources.profile("rat"); var second: Dictionary = resources.profile("rat")
	check("repeated profile shares immutable texture",true,first.images["rat-0-0"].texture == second.images["rat-0-0"].texture)
	var binding := Data.appearance(resources.definitions,0,"male"); binding.profile = "corrupted-copy"
	check("selector projection detached","rat",Data.appearance(resources.definitions,0,"male").profile)
func redraw(shell: Control) -> void:
	for card in cards: card.root.queue_free()
	cards.clear(); resources.clear()
	var cells := gallery.get_node("Layout/Grid")
	for index in range(page*8,mini(page*8+8,inventory.appearances.size())):
		var item: Dictionary = inventory.appearances[index]
		var card := VBoxContainer.new(); card.custom_minimum_size = Vector2(230,245); cells.add_child(card)
		var label := Label.new(); label.text = str(int(item.classic_id))+" · "+item.label; label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; card.add_child(label)
		var image := TextureRect.new(); image.custom_minimum_size = Vector2(225,200); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; card.add_child(image)
		var binding := Data.appearance(resources.definitions,int(item.classic_id),gender)
		var value: Dictionary = resources.profile(binding.profile) if binding.ok and not binding.omitted else {}
		if not value.get("ok",false): label.text += "\nExplicitly omitted" if binding.get("omitted",false) else "\nArt unavailable"
		cards.append({"root":card,"image":image,"profile":value})
	gallery.get_node("Layout/Heading").text = "CLASSIC ENEMY ART · page %d / 8 · %s · %s · direction %d" % [page+1,gender,state,direction]
	phase = 0.0
func sample() -> void:
	for card in cards:
		if not card.profile.get("ok",false): continue
		var sequence: Dictionary = card.profile.value.states[state].directions[direction]
		var attack := {"elapsed_ns":int(phase*1000000000),"windup_ns":500000000,"recovery_ns":500000000}
		var index := Visual.frame_index(sequence,state,phase,attack)
		card.image.texture = card.profile.images[sequence.images[index]].texture
		card.image.flip_h = sequence.mirror
func preview(shell: Control, fixture: Dictionary) -> void:
	# Both the Close button and native title-bar close unwind the owned preview.
	shell.fixture.preview_close = func(): done = true
	shell.fixture.interactive_review = true
	for child in shell.get_children():
		if child is CanvasItem: child.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	gallery = PanelContainer.new(); gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shell.add_child(gallery)
	var layout := VBoxContainer.new(); layout.name = "Layout"; layout.add_theme_constant_override("separation",12); gallery.add_child(layout)
	var heading := Label.new(); heading.name = "Heading"; layout.add_child(heading)
	var note := Label.new(); note.text = "Art gallery only. Sprite size is fitted for comparison; no actor, collision, attack or new gameplay is created."; layout.add_child(note)
	var controls := HBoxContainer.new(); layout.add_child(controls)
	for name in ["Previous","Next","Gender","State","Direction","Close"]:
		var button := Button.new(); button.text = name; controls.add_child(button)
		button.pressed.connect(func():
			match name:
				"Previous": page = posmod(page-1,8)
				"Next": page = (page+1)%8
				"Gender": gender = "female" if gender == "male" else "male"
				"State": state = ["idle","move","attack","hurt"][(["idle","move","attack","hurt"].find(state)+1)%4]
				"Direction": direction = (direction+1)%8
				"Close": done = true
			if not done: redraw(shell))
	var grid := GridContainer.new(); grid.name = "Grid"; grid.columns = 4; grid.add_theme_constant_override("h_separation",12); layout.add_child(grid)
	shell.get_window().size = Vector2i(1100,750)
	redraw(shell)
	if fixture.get("review_smoke",false) and not fixture.get("check_catalog",false):
		for index in [1,2,3,4,0]: controls.get_child(index).pressed.emit()
		check("stock gallery button handlers",[0,"female","move",1],[page,gender,state,direction])
		controls.get_child(5).pressed.emit()
		check("stock gallery close handler",true,done)
		done = false
	if fixture.get("check_catalog",false) or fixture.get("review_smoke",false):
		var pages: Array = [0,1,2,6,7] if fixture.get("review_smoke",false) else [0,1,3,5,7]
		for selected in pages:
			page = selected; gender = "female" if selected in [6,7] else "male"; state = "idle" if selected == 6 else "attack" if selected == 3 else "move"; direction = 1 if selected == 6 else 2 if selected in [1,2] else 0
			redraw(shell); phase = 0.55; sample()
			for frame in 3: await shell.get_tree().process_frame
			await RenderingServer.frame_post_draw
			shell.get_viewport().get_texture().get_image().save_png(fixture.sandbox.path_join("catalog-page-%d.png" % selected))
			check("rendered page %d fits viewport" % selected,true,shell.get_viewport_rect().encloses(grid.get_global_rect()))
		shell._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		check("native gallery close unwinds preview",true,done)
	else:
		while not done:
			phase = fmod(phase+shell.get_process_delta_time()*0.6,1.0); sample()
			await shell.get_tree().process_frame
	gallery.free(); cards.clear()
	shell.fixture.erase("preview_close")
func result() -> Dictionary:
	return {"ok":checks.all(func(c: Dictionary): return c.expected == c.actual),"checks":checks,"count":checks.size(),"fixture":"enemy-visual-catalog-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"observations":evidence}

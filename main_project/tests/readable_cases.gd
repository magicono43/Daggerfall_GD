extends SceneTree
## Small owner selector. No project menu, saves, session stream or player input.
const Data = preload("res://scripts/data/readables.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const World = preload("res://scripts/world/readables.gd")
const Reader = preload("res://scripts/ui/reading_view.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Registry = preload("res://scripts/data/definition_registry.gd")
const Seed = preload("res://scripts/rule/seed_derivation.gd")
const Catalog = "readables.works:catalog"
var classic := preload("res://scripts/data/classic_access.gd").new()
var registry := Registry.new()
var data := Data.new()
var checks := []
var observations := {}
var good := true
var run_root := ""
var _preview_layout := {}

class IllustrationPackage:
	extends RefCounted
	var discovery_generation := 1
	var revision := 1
	var selected := "preview"
	var reads := 0
	func planning_input() -> Dictionary: return {}
	func read_package_file(id: String, file: String) -> Dictionary:
		if id != "extra" or file != "lantern.png": return {"ok":false,"reason":"unexpected illustration"}
		reads += 1
		var image := Image.create(12,7,false,Image.FORMAT_RGBA8)
		image.fill(Color("9a8831"))
		return {"ok":true,"bytes":image.save_png_to_buffer()}

# Controlled peers around WORLD._map. The crossing selector separately
# exercises the live ITEM commit and menu lease.
class MapPeers:
	extends RefCounted
	signal changed
	signal committed(outcome: Dictionary)
	var _core: WeakRef
	var _scope := "fixture"
	var discovery: RefCounted
	var readables: RefCounted
	var crossing: RefCounted
	var provider: RefCounted
	var completion: RefCounted:
		get: return self
	var registry: RefCounted:
		get: return self
	var calendar: RefCounted:
		get: return self
	var now := 4000
	var ticket := 1
	var position := [45,160]
	var region := "packs/test#region"
	var location_name := "Lantern "
	var authorized := true
	var landing := {}
	var policies := {"rumor":{"precision":"partial","duration_ms":0,"revocable":true},
		"service":{"precision":"exact","duration_ms":500,"revocable":true},
		"permanent":{"precision":"exact","duration_ms":0,"revocable":false}}
	var core := {}
	var windows: RefCounted
	var definitions: RefCounted
	var source_rng: RefCounted
	var work := {}
	var _state := {"area":{},"location":"packs/test#one","knowledge":{"discovered":true,"map_records":[]}}
	var refused := true
	var spent := 0
	var rule := {"fixed":"","include":[],"hidden":[],"region":"current","kind":"map","consume":true}
	func start(rng: RefCounted, character := "1") -> void:
		core = {"items":self,"randomness":self}
		_core = weakref(self)
		provider = self
		crossing = self
		windows = self
		definitions = self
		source_rng = rng
		readables = World.new(self)
		discovery = preload("res://scripts/world/discovery.gd").new(self)
		_state.knowledge["discovery"] = discovery.empty(character,{})
		discovery._bind(_scope,self,self)
	func content_ticket() -> int: return ticket
	func committed_ms(_session: String) -> int: return now
	func _assembly() -> RefCounted: return self
	func participant_current(owner: Object, _packet: Dictionary, phase: String) -> bool: return owner == self and phase == "runtime"
	func snapshot() -> Dictionary: return {"session":_scope}
	func map_region(_session: String) -> Dictionary: return {"ok":not region.is_empty(),"region":region}
	func authorizes_disclosure(_request: Dictionary) -> bool: return authorized
	func committed_building(outcome: Dictionary) -> Dictionary:
		return landing if outcome.get("operation") == "accepted" else {}
	func finish() -> void:
		discovery.retire()
		provider = null
		crossing = null
		windows = null
		definitions = null
		core.clear()
	func source(_scope: String, _owner: RefCounted, _purpose: String) -> Dictionary:
		return {"ok":true,"source":source_rng}
	func query(domain: String, path: String, id: String) -> Dictionary:
		var identity := {"domain":domain,"package":"test","local":path+"#"+id,"record":id}
		if domain == "readables.works": return {"ok":true,"record":{"identity":identity,"value":rule}}
		if domain == "layout.inputs":
			var doors := {"interiors":[{"id":"suite","placement":"a","building":"hall"}],"links":[{"id":"front","interior":"suite","exterior":{"placement":"a"}}]}
			return {"ok":true,"record":{"identity":identity,"value":{"data":{"location_assembly":{"doorways":doors}}}}}
		if domain != "geography.inputs": return {"ok":false}
		var site := {"name":location_name+id,"initial_discovery":{"value":false},"region":"packs/test#region","position":position.duplicate(),"map_reveal":true,"disclosures":policies}
		return {"ok":true,"record":{"identity":identity,"value":{"kind":"location","data":site}}}
	func point_query(domain: String, _context: Dictionary) -> Dictionary:
		if domain == "world.arrivals": return {"ok":true,"area":{"layout":"packs/test#layout","footprint":{"hidden":false},"buildings":[{"placement":"a","building":"hall","inspect":true,"enter":true,"name":"Market","disclosures":policies}]}}
		if _context.op == "work": return {"ok":true,"identity":work}
		if _context.get("id") in ["previous","next","exit"]: return {"ok":true,"text":_context.id.capitalize()}
		if domain == "geography.inputs": return {"ok":true,"sites":["packs/test#one","packs/test#two","packs/test#three"]}
		return {"ok":true,"text":"Discovered %map"}
	func use_current(_owner: Object, _target: Dictionary) -> bool: return true
	func resolve_use(_owner: Object, _target: Dictionary) -> Dictionary: return {"ok":true}
	func consume_use(_owner: Object, _target: Dictionary) -> Dictionary:
		if refused: return {"ok":false,"kind":"interrupted"}
		spent += 1
		return {"ok":true}
	func layers() -> Array: return []

func check(id: String, condition: bool) -> bool:
	good = good and condition
	checks.append({"scenario":id,"ok":condition})
	if not condition: print("FAIL ",id)
	return condition

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [2,3]: quit(2); return
	run_root = args[0]
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var ready := classic.prepare(args[1])
	if check("source available",ready.ok and classic.activate(ready).ok):
		data.classic = classic
		if check("adapter registration",registry.register_adapter(data,"",[]).ok):
			if args.size()==3 and args[2]=="reader": _reader()
			else: _test()
	if good and args.size() == 3 and args[2] == "preview": await _preview()
	classic.dispose()
	registry.dispose()
	OS.remove_logger(monitor)
	check("no script errors interrupted a case",monitor.error_count() == 0)
	var report := {"ok":good,"fixture":"readable-owner-v1","engine":Engine.get_version_info(),"checks":checks,"observations":observations}
	var out := FileAccess.open(run_root.path_join("reader.json" if args.size()==3 and args[2]=="reader" else "reading-preview.json" if args.size() == 3 else "reading-owner.json"),FileAccess.WRITE)
	if out == null: quit(2); return
	out.store_string(JSON.stringify(report,"  "))
	out.close()
	print("reading-owner ",good," ",checks.size()," checks. ", observations)
	quit(0 if good else 1)

func _preview() -> void:
	if not check("rendered preview",DisplayServer.get_name() != "headless"): return
	await process_frame
	var art := preload("res://scripts/av/creation_art.gd").new()
	art.classic = classic
	var peers := MapPeers.new()
	peers.start(null)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960,720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for journal: bool in [false,true]:
		var reader := Reader.new()
		viewport.add_child(reader)
		reader.shell = peers
		reader._fonts(art,journal)
		if journal:
			var image: Image = classic.creation_image("LGBK00I0.IMG").image
			reader._stock_journal = Data.N.sha256(image.get_data()) == Reader.STOCK_NOTEBOOK
			reader._art = ImageTexture.create_from_image(image)
			reader.edition = {"title":"Notebook","sections":[{"anchor":"one","text":"Discovered the location of Lantern Harbor after studying a map."}]}
		else:
			reader._apply_layout(_preview_layout)
			reader.edition = data.point_query(100,{"op":"edition","id":"book-0","locale":"en"})
		reader._header = reader.edition.title
		reader._canvas = Control.new()
		reader._canvas.size = Vector2(320,200)
		reader._canvas.scale = Vector2(3,3.6)
		reader._canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		reader.add_child(reader._canvas)
		reader._canvas.draw.connect(reader._paint)
		check("preview pagination",reader._paginate())
		reader.show()
		for i in 3: await process_frame
		RenderingServer.force_draw(false)
		var file := "notebook" if journal else "layout"
		var rendered := viewport.get_texture().get_image()
		check("readable "+file,rendered.get_pixel(5,5) != rendered.get_pixel(480,640) if journal else rendered.get_pixel(5,5) == Color("462d14"))
		check("actual ink "+file,rendered.get_pixel(480,640) != Color("4b4b4b") and rendered.save_png(run_root.path_join("readable-"+file+".png")) == OK)
		reader.free()
	viewport.free()
	peers.finish()
	art.dispose()

func contribution(base: Dictionary, entries: Array, provider: String, operation := "patch") -> Dictionary:
	var bytes := JSON.stringify({"domain":Data.DOMAIN,"path":"catalog","entries":entries,"operation":operation}).to_utf8_buffer()
	return registry.apply_contribution(base,bytes,{"provider":provider,"file":"books.json","root":"controlled","version":"1.0.0","token":provider+"-books"})

func _reader() -> void:
	var bundle: Dictionary = data.bundled_contributions()[0]
	var shipped := registry.apply_contribution({},bundle.bytes,{"provider":"@shipped/"+Data.VERSION,"file":bundle.file,"root":bundle.root,"version":Data.VERSION})
	if not check("published stock",shipped.ok): return
	var resources: Dictionary = shipped.resources
	var rows: Dictionary = resources[Catalog].records
	for key in rows.keys():
		if key.begins_with("book-") and key not in ["book-0","book-42","book-61"]: rows.erase(key)
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/readables.json"))
	var records := {}
	for entry in profiles.entries:
		if rows.has(entry.id) or entry.value.type=="map":
			records[entry.id] = {"identity":{"record":entry.id},"value":entry.value,"fields":{},"winner":{"provider":"@shipped/fixture"}}
	resources["item.construction:profiles"] = {"records":records}
	data.begin_candidate(null,1,registry)
	if not check("reader references",data.validate_references(resources).is_empty()): return
	data.finish_candidate(resources,true)
	var stock := data.point_query(1,{"op":"layout"})
	check("omitted settings",stock.mode=="scroll" and stock.scroll_step==24)
	var config := {"mode":"paged","scroll_step":16,"journal":{"view":"paper"}}
	var package := contribution(resources,[{"id":"reader","value":config}],"reader.review")
	if not check("installed settings",package.ok): return
	var prior: Dictionary = package.resources[Catalog].records.reader.value.duplicate(true)
	for bad in [{"mode":"fast"},{"scroll_step":0},{"scroll_step":65},{"scroll_step":2.25},{"scroll_step":"6"},{"scroll_step":true}]:
		var reject := contribution(package.resources,[{"id":"reader","value":bad}],"bad.reader")
		check("reject "+str(bad),not reject.ok and reject.provider.provider=="bad.reader" and package.resources[Catalog].records.reader.value==prior)
	var retry := contribution(package.resources,[{"id":"reader","value":{"mode":"scroll"}}],"@loose")
	if not check("corrected loose settings",retry.ok): return
	data.begin_candidate(null,9,registry)
	var ok := data.validate_references(retry.resources).is_empty()
	data.finish_candidate(retry.resources,ok)
	var profile := data.point_query(9,{"op":"layout"})
	check("independent step and journal survive",ok and profile.mode=="scroll" and profile.scroll_step==16 and data.point_query(9,{"op":"journal"}).profile.view=="paper")
	registry._active = {"resources":{Catalog:resources[Catalog]}}
	var compatibility := registry.item_persistence_compatibility()
	registry._active.resources[Catalog] = retry.resources[Catalog]
	check("mode and step outside gameplay lock",registry.item_persistence_compatibility()==compatibility)
	registry._active = {}
	var art := preload("res://scripts/av/creation_art.gd").new()
	art.classic = classic
	observations.layouts = {}
	for id in ["book-0","book-61","book-42"]:
		var ed := data.point_query(9,{"op":"edition","id":id,"locale":"fr"})
		if not check("complete explicit source "+id,ed.ok and ed.locale=="@source"): return
		_layout(id,ed,art)
		var reader := Reader.new()
		reader._fonts(art,false)
		reader.edition = ed
		reader.scrolling = true
		if not check("continuous "+id,reader._paginate() and reader.pages.size()==1): return
		var flow: Array = reader.pages[0].elements
		var joined := ""
		for row in flow: joined += row.text
		var expected := ""
		for section in ed.sections: expected += "".join(section.lines)
		check("each source run once "+id,joined==expected)
		observations[id] = [reader.limit,flow[0].y,flow[1].y,flow[2].y,flow[4].y,reader._size(reader._font),reader._size(reader._title_font)]
		if id=="book-61": check("History layout",flow[0].y==21 and flow[4].y==133 and flow[5].center)
		if id=="book-42": check("Pelagius layout",flow[0].y==21 and flow[2].y==91 and not flow[2].center)
		check("signed turn thresholds",[reader._cue(216),reader._cue(240),reader._cue(384),reader._cue(408)]==[0,-1,-1,-2])
		reader.scroll_offset = reader.limit-1
		check("bounded final step",reader.destination(1)==reader.limit and reader.destination(2)==-1)
		reader.free()
	for count in [1,22,23]:
		var view := Reader.new()
		view._fonts(art,false)
		view._body.size.y = 154
		view.scrolling = true
		view.edition = {"sections":[{"anchor":"one","text":"a\n".repeat(count)}]}
		check("short, exact and partial "+str(count),view._paginate() and view.destination(1)==(7 if count==23 else 0))
		view.free()
	_reflow(art)
	art.dispose()
	_illustrations(resources)
	_custom_layout(resources)
	_tests_for_locales(resources,records.size())

func _reflow(art: RefCounted) -> void:
	# A single authored paragraph, longer than 24 complete screens.
	var edition := {"work":{"record":"example"},"edition":"one","locale":"en",
		"sections":[{"anchor":"first","text":"A distant beacon. ".repeat(1600)}]}
	var views := []
	for width in [300,180,240]:
		var view := Reader.new()
		view._fonts(art,false)
		view.scrolling = width!=180
		view._body.size.x = width
		view.edition = edition
		check("layout "+str(width),view._paginate())
		views.append(view)
	var wide: Control = views[0]
	var paged: Control = views[1]
	var narrow: Control = views[2]
	var mark: Dictionary = wide.passage(2184).merged({"edition":"one","work":edition.work})
	var page := Reader.resume(paged.pages,mark,edition)
	check("scroll to counted page",page>0 and paged.pages[page].line<=mark.line and paged.pages[page+1].line>mark.line)
	var saved: Dictionary = paged.passage(page).merged({"edition":"one","work":edition.work})
	var at: int = narrow.restored_offset(saved)
	var row: Dictionary = narrow.passage(at)
	check("page to narrower scroll",at>0 and row.line<=saved.line and row.line+row_text_length(narrow,at)>saved.line)
	check("over 24 screens, same final words",narrow.limit>24*159 and narrow.pages[0].elements.back().text.ends_with("beacon. "))
	mark.edition = "two"
	check("explicit correspondence uses start",narrow.restored_offset(mark)==0)
	mark.anchor = "classic-305"
	check("no synthetic cross-edition mapping",Reader.resume([{"anchor":"classic-305","line":0}],mark,edition)==-1)
	for view in views: view.free()
	# A plate's caption is displayed before the prose but has a higher
	# source offset. Page starts alone would resume at the last prose page.
	var plate := Reader.new()
	plate._fonts(art,false)
	plate._textures["sample#beam"] = ImageTexture.create_from_image(Image.create(120,60,false,Image.FORMAT_RGBA8))
	edition.sections[0]["image"] = {"provider":"sample","key":"beam","caption":"A light","standalone":true}
	plate.edition = edition
	check("plate layout",plate._paginate())
	var caption: Dictionary = plate.pages[0].elements[1]
	var saved_caption := {"work":edition.work,"edition":"one","anchor":"first","line":caption.line}
	check("scroll caption to paged plate",Reader.resume(plate.pages,saved_caption,edition)==0)
	saved_caption.line = 1
	check("prose after plate",Reader.resume(plate.pages,saved_caption,edition)==1)
	plate.free()

func row_text_length(view: Control, at: int) -> int:
	return view.pages[0].elements[view._row_at(at)].text.length()

func _test() -> void:
	var bundle: Dictionary = data.bundled_contributions()[0]
	var shipped := registry.apply_contribution({},bundle.bytes,{"provider":"@shipped/"+Data.VERSION,"file":bundle.file,"root":bundle.root,"version":Data.VERSION})
	if not check("shipped definitions",shipped.ok): return
	var resources: Dictionary = shipped.resources
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/readables.json"))
	var records := {}
	for entry in profiles.entries:
		if not check(entry.id+" construction",Data.reason(entry.value).is_empty()): return
		records[entry.id] = {"identity":{"record":entry.id},"value":entry.value,"fields":{},"winner":{"provider":"@shipped/fixture"}}
	resources["item.construction:profiles"] = {"records":records}
	data.begin_candidate(null,1,registry)
	var start := Time.get_ticks_usec()
	if not check("resolved references",data.validate_references(resources).is_empty()): return
	observations["prepare_usec"] = Time.get_ticks_usec()-start
	check("candidate sealed until publication",not data.point_query(1,{"op":"edition","id":"book-0"}).ok)
	data.finish_candidate(resources,true)
	var classic_ids := range(0,10) + range(20,23) + range(25,90) + range(100,112)
	var expected := []
	var names := {}
	var art := preload("res://scripts/av/creation_art.gd").new()
	art.classic = classic
	observations["layouts"] = {}
	for number: int in classic_ids:
		var key := "book-"+str(number)
		expected.append(key)
		var ed := data.point_query(1,{"id":key,"op":"edition","locale":"fr"})
		if not check(key+" complete source fallback",ed.ok and ed.locale == "@source" and not ed.sections.is_empty() and not ed.title.is_empty()): return
		names[key] = ed.edition
		if number in [0,1,31,88,101,107,111]: _layout(key,ed,art)
		var original: Dictionary = classic.readable_book(number)
		var price: int = 300+(((original.price_seed * 1103515245 + 12345) >> 16) & 32767)%501
		var record := {"state":{},"visual":{"variant":1}}
		Data.apply(record,records[key].value)
		if not check(key+" price and cover",record.value == price and record.state.contents.cover == 1 and records[key].value.styles.neutral.size() == 2): return
	var loot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/readable_loot.json"))
	check("90 eligible works, no LiftedCurse pair",loot.entries[0].value.candidates == expected and names.size() == 90)
	observations["editions_sha256"] = Data.Hash.digest_plain(names)
	_layout("notebook",{"title":"Notebook","author":"","sections":[{"anchor":"01","text":"First entry."},{"anchor":"02","text":"Second entry."}]},art)
	art.dispose()
	for file in ["BOOK00I0.IMG","LGBK00I0.IMG"]:
		var decoded: Dictionary = classic.creation_image(file)
		check(file,decoded.ok and decoded.image.get_size() == Vector2i(320,200))
		if decoded.ok: observations[file] = Data.N.sha256(decoded.image.get_data())
	var source := classic.readable_book(0)
	source.bytes[-1] = 18
	check("missing or malformed classic content",not Data.classic_edition({}).ok and not Data.classic_edition(source).ok)
	_tests_for_maps(resources)
	_projection(resources)
	_tests_for_locales(resources)
	_illustrations(resources)
	_custom_layout(resources)
	_growth(resources)

func _illustrations(resources: Dictionary) -> void:
	# Order is significant. The production shell declares ITEM before MEDIA.
	var providers := StartupProviderBoundary.new()
	var ready := providers.enable_item_construction()
	if ready.ok: ready = providers.enable_media_replacements()
	if check("ordinary late-media registration",ready.ok): _late_media(providers,resources)
	providers.dispose()

func _late_media(providers: StartupProviderBoundary, resources: Dictionary) -> void:
	var adapter: RefCounted = providers.definitions._adapters[Data.DOMAIN].adapter
	var media: RefCounted = providers.media
	if not check("late media binding reaches registered reader",adapter.media == media and media != null): return
	var mods := IllustrationPackage.new()
	media.begin_candidate(mods,7,providers.definitions)
	var fixture := preload("res://tests/replacement_fixture.gd")
	var envelope := fixture.envelope("exports","add",[fixture.export_entry("light","lantern.png")])
	var exported := providers.definitions.apply_contribution({},JSON.stringify(envelope).to_utf8_buffer(),{"provider":"extra","root":"test","file":"exports.json","token":"light","version":"1.0.0"})
	if not check("candidate reads required illustration once",exported.ok and mods.reads == 1): return
	var image := {"provider":"extra","key":"light","required":true,"standalone":true,"alt":"Lantern","caption":"The light"}
	var edition := {"title":"The Harbor Light","author":"Mira","sections":[{"anchor":"one","text":"On shore","image":image}]}
	var installed := contribution(resources,[{"id":"book-0","value":{"editions":{"en":edition}}}],"@loose")
	if not check("late-media edition patch",installed.ok): return
	installed.resources.merge(exported.resources)
	adapter.begin_candidate(mods,7,providers.definitions)
	var projected := providers.definitions.reference_projection(installed.resources,adapter.declaration())
	var valid: bool = adapter.validate_references(projected).is_empty()
	adapter.finish_candidate(projected,valid)
	media.finish_candidate(exported.resources,valid)
	media.commit_candidate()
	var read: Dictionary = adapter.point_query(7,{"op":"edition","id":"book-0","locale":"en"})
	var pixels: Dictionary = media.export_resource("extra","light","image")
	check("late-bound required image qualifies its whole edition",read.ok and read.locale == "en" and read.title == edition.title and read.sections[0].image == image)
	check("locked illustration uses prepared bytes",pixels.ok and pixels.resource.width == 12 and pixels.resource.height == 7 and mods.reads == 1)

func _projection(resources: Dictionary) -> void:
	var active := resources.duplicate()
	var key := Geo.DOMAIN+":packs/classic"
	active[key] = {"domain":Geo.DOMAIN,"path":"packs/classic","records":{"unused":{"value":{"kind":"location"}}}}
	var declaration := data.declaration()
	var projected := registry.reference_projection(active,declaration)
	check("stock map never copies an unrequested region",not projected.has(key) and Data.issues(projected).is_empty())
	var broken := preload("res://tests/catalog_projection_faults.gd").fault(active,Data.DOMAIN)
	var narrow := Data.issues(registry.reference_projection(broken,declaration))
	var full := Data.issues(broken)
	check("missing fixed-site fault preserves projection attribution",narrow == full and narrow.size() == 1 and narrow[0].token == "test-missing-site" and narrow[0].omittable)
	check("fault leaves prior source and locked reader intact",active[Catalog].records["map-stock"].value.fixed == "" and data.point_query(1,{"op":"title","id":"book-0"}).ok)

func _custom_layout(resources: Dictionary) -> void:
	var layout := {
		"controls":{"previous":[10,176,58,16],"next":[96,176,58,16],"exit":[250,176,58,16]},
		"fields":{"title":[12,8,296,10],"body":[38,23,244,144],"page":[166,180,76,10]},
		"ink":"ffe59d","shadow":"372416","paper":"462d14"}
	var package := contribution(resources,[{"id":"reader","value":{"layout":layout}}],"book.layout")
	if not check("replacement layout accepted",package.ok): return
	var bad := layout.duplicate(true)
	bad.controls.next = bad.controls.exit
	var rejected := contribution(package.resources,[{"id":"reader","value":{"layout":bad}}],"bad.layout")
	check("overlapping required actions blocked atomically",not rejected.ok and rejected.provider.provider == "bad.layout")
	data.begin_candidate(null,4,registry)
	var errors := data.validate_references(package.resources)
	data.finish_candidate(package.resources,errors.is_empty())
	if not check("layout references",errors.is_empty()): return
	var published: Dictionary = data.point_query(4,{"op":"layout"}).layout
	_preview_layout = published.duplicate(true)
	var reader := Reader.new()
	var art := preload("res://scripts/av/creation_art.gd").new()
	art.classic = classic
	var peers := MapPeers.new()
	peers.start(null)
	reader.shell = peers
	reader._fonts(art,false)
	reader._apply_layout(published)
	reader._canvas = Control.new()
	reader.add_child(reader._canvas)
	var used := []
	for id: String in ["previous","next","exit"]:
		reader._button(id,reader._controls[id],func(): used.append(id))
		reader.buttons[id].pressed.emit()
	check("repositioned controls retain all three actions",used == ["previous","next","exit"] and reader.buttons.next.get_rect() == Rect2(96,176,58,16))
	reader.edition = data.point_query(4,{"op":"edition","id":"book-0","locale":"en"})
	reader._header = reader.edition.title
	check("custom body repaginates same work",reader._paginate() and reader.pages.size() > observations.layouts["book-0"].pages and reader._colors.ink == Color("ffe59d"))
	var mark := {"work":reader.edition.work,"anchor":"classic-611","line":0,"edition":reader.edition.edition}
	var restored := Reader.resume(reader.pages,mark,reader.edition)
	check("repagination retains passage rather than page",restored > 0 and reader.pages[restored].anchor == "classic-611")
	reader.free()
	peers.finish()
	art.dispose()

func _layout(key: String, ed: Dictionary, art: RefCounted) -> void:
	var reader := Reader.new()
	reader._fonts(art,key == "notebook")
	reader.edition = ed
	reader._header = ed.title if ed.author.is_empty() else ed.title+"  -  "+ed.author
	var started := Time.get_ticks_usec()
	var valid := reader._paginate()
	var elapsed := Time.get_ticks_usec()-started
	var widest := 0.0
	var blank := 0
	var text := ""
	for page: Dictionary in reader.pages:
		if page.elements.is_empty(): blank += 1
		for run: Dictionary in page.elements:
			var font: Font = run.font
			var height := Reader._size(font)
			var width := font.get_string_size(run.text,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x
			widest = maxf(widest,width)
			text += run.text
			valid = valid and run.y+font.get_height(height) <= reader._body.size.y
	var original := ""
	for section: Dictionary in ed.sections:
		if section.has("lines"):
			# Whitespace-only lines at a physical page end carry no glyphs.
			var last: int = section.lines.size()
			while last > 0 and section.lines[last-1].strip_edges().is_empty(): last -= 1
			original += "".join(section.lines.slice(0,last))
		else: original += section.text
	observations.layouts[key] = {"usec":elapsed,"pages":reader.pages.size(),"blank":blank,"widest":widest}
	check(key+" complete visible passages",valid and blank == 0 and widest <= reader._body.size.x and text.ends_with(original))
	if key == "notebook":
		check("multiple notebook entries use a single available page",reader.pages.size() == 1 and reader._title_font.font_name == "Daggerfall FONT0000")
	else:
		check(key+" classic fonts",reader._title_font.font_name == "Daggerfall FONT0001" and reader._font.font_name == "Daggerfall FONT0003")
	reader.free()

func _tests_for_maps(resources: Dictionary) -> void:
	var seed := PackedByteArray()
	seed.resize(32)
	var source: RefCounted = Seed.derive(seed,"world-discovery").source
	var actual := []
	for i in 6: actual.append(source.raw().value)
	check("independent world-discovery seed vector",actual == [4044494757,2067890663,4011839275,2382998222,362652345,238723910])
	var data_site := {"kind":"location","input":{},"data":{"initial_discovery":{"value":false}}}
	check("initially unknown classic",Geo.map_eligible(data_site))
	data_site.data.initial_discovery.value = true
	check("changed defaults cannot exclude an old character's unknown site",Geo.map_eligible(data_site))
	data_site.data.initial_discovery.value = false
	data_site.data.map_reveal = false
	check("hidden classic",not Geo.map_eligible(data_site))
	data_site.erase("input")
	data_site.data.erase("map_reveal")
	check("custom permission required",not Geo.map_eligible(data_site))
	data_site.data.map_reveal = true
	check("opted-in custom site",Geo.map_eligible(data_site))
	var rule: Dictionary = resources[Catalog].records["map-stock"].value.duplicate(true)
	var weighted := rule.duplicate(true)
	weighted.include = ["packs/test#two","packs/test#three"]
	weighted.weights = {"packs/test#two":3}
	check("valid explicit weighted pool",data.validate_record("map-stock",weighted).is_empty())
	for bad_weight: Variant in [0,-1,1.5,"3",0xffffffff]:
		weighted.weights["packs/test#two"] = bad_weight
		check("bad map weight "+str(bad_weight),data.validate_record("map-stock",weighted).contains("weight"))
	weighted.weights = {"packs/test#alien":1}
	check("weight cannot add another target",data.validate_record("map-stock",weighted).contains("packs/test#alien"))
	weighted.fixed = "packs/test#two"
	check("fixed weights rejected",data.validate_record("map-stock",weighted).contains("Weights"))
	rule.hidden = ["c"]
	check("exact marks and hidden sites excluded",World.candidates(["a","b","c"],rule,{"a":true}) == ["b"])
	rule.fixed = "a"
	check("known fixed map never rerolls",World.candidates(["a","b","c"],rule,{"a":true}).is_empty())
	rule.fixed = ""
	rule.include = ["a","d"]
	check("exhausted authorized region",World.candidates(["a","b","c"],rule,{"a":true}).is_empty())
	var bad := contribution(resources,[{"id":"map-stock","value":{"region":"packs/classic#absent"}}],"broken-map")
	check("attributed unresolved map region",bad.ok and Data.issues(bad.resources)[0].token == "broken-map-books")
	var peers := MapPeers.new()
	peers.start(source)
	var world: World = peers.readables
	var target := {"session":"fixture","actor":"player","id":"map-1","inventory":"carried","context":"player","item_revision":2,"layer":"opened","request":"first"}
	var map: Dictionary = peers._state.knowledge
	var request := {"session":"fixture","character":"1","source":"rumor","action":"issue","target":"packs/test#two"}
	var d: RefCounted = peers.discovery
	peers.authorized = false
	check("unattested disclosure refused",not d.disclosure(peers,request).ok)
	peers.authorized = true
	check("partial site admitted",d.disclosure(peers,request).ok)
	var clue: Dictionary = d.site("fixture",request.target)
	check("partial hides name and coordinates",clue.precision == "partial" and not clue.has("name") and not clue.has("pixel"))
	var other := MapPeers.new()
	other.start(source,"2")
	check("other character cannot see or issue this grant",other.discovery.site("fixture",request.target).precision == "none" and not other.discovery.disclosure(other,request).ok)
	other.finish()
	request.source = "service"
	check("temporary exact and retry",d.disclosure(peers,request).ok and d.exact("fixture",request.target))
	check("deadline uses the captured clock",World.validate(peers,map).ok and d.validate_time(peers,map,{"timestamp":peers.now}).ok and not d.validate_time(peers,map,{"timestamp":peers.now-1}).ok)
	peers.now += 200
	var native := map.duplicate(true)
	d.retire()
	d._bind("fixture",peers,peers)
	check("expiry listener and remaining time rebind silently",peers.committed.get_connections().size() == 1 and d.exact("fixture",request.target) and native == map)
	check("retry at later time",d.disclosure(peers,request).ok)
	peers.committed.emit({"session":"fixture","new":9999})
	check("signal cannot advance the owner clock",d.exact("fixture",request.target))
	peers.now += 300
	peers.committed.emit({"session":"fixture","new":peers.now})
	check("original deadline releases only service and listener",d.site("fixture",request.target).precision == "partial" and peers.committed.get_connections().is_empty())
	peers.rule.include = [request.target]
	var first := world._map(peers,peers,target,"map-stock","en")
	check("interrupted commit keeps map, state and selected destination",first.kind == "interrupted" and world.busy() and map.map_records.is_empty() and peers.spent == 0)
	var selected: String = world._pending.site
	check("partial eligible singleton",selected == request.target and source.logical_count == 1)
	var cursor: int = source.logical_count
	var different := target.duplicate(true)
	different.id = "map-2"
	check("other physical item cannot replace the retained selection",world._map(peers,peers,different,"map-stock","en").kind == "busy" and world._pending.site == selected and source.logical_count == cursor)
	target.request = "retry"
	peers.refused = false
	var retry := world._map(peers,peers,target,"map-stock","en")
	check("retry commits exact selection once despite new UI request",retry.ok and not world.busy() and map.map_records.size() == 1 and map.map_records[0].site.local == selected and source.logical_count == cursor and peers.spent == 1)
	check("saved mark preflight",World.validate(peers,map).ok)
	var legacy := MapPeers.new()
	legacy.start(source)
	legacy.discovery.retire()
	legacy._state.knowledge = map.duplicate(true)
	legacy._state.knowledge.erase("discovery")
	var packet := {"ticket":{"scope":"fixture"},"selection":{"reference":{"identity":{"character":"1"}}}}
	check("prior exact-only notebook validates",World.validate(legacy,legacy._state.knowledge).ok)
	var hydrated: Dictionary = legacy.discovery.restore(legacy,packet)
	check("prior notebook reconstructs only the knowable facts",hydrated.ok and World.validate(legacy,legacy._state.knowledge).ok and legacy._state.knowledge.discovery.defaults.is_empty() and legacy.discovery._exact.size() == 2 and legacy.discovery.exact("fixture",selected) and legacy.spent == 0 and source.logical_count == cursor)
	legacy.finish()
	request.action = "withdraw"
	check("withdrawal preserves independent permanent map",d.disclosure(peers,request).ok and d.exact("fixture",selected))
	peers.rule.include = []
	var knowledge := map.duplicate(true)
	var edition := data.point_query(1,{"id":"book-0","op":"edition","locale":"en"})
	peers.work = edition.work
	World._set_passage(knowledge,edition,{"anchor":edition.sections[1].anchor,"line":0})
	check("first bookmark with discovery is native plain WORLD state",Plain.plain(Plain.normalize(knowledge)) and World.validate(peers,knowledge).ok)
	var facts := {"bookmark":knowledge.bookmarks["book-0"],"consumed":{"category":"item","number":"105"},"mark":knowledge.map_records[0].duplicate(true)}
	facts.mark.pixel = [98.0,186.0]
	var prior := JSON.stringify(facts)
	var canonical: Dictionary = Plain.normalize(facts.duplicate(true))
	var review := preload("res://tests/reading_inventory_cases.gd")
	check("ordinary fixture pixels accepted, native decoder still strict",not Plain.new().decode(prior.to_utf8_buffer()).ok and review.read_observation(prior) == canonical)
	check("canonical observation independently matches",review.read_observation(JSON.stringify(canonical,"",true,true)) == canonical)
	var invalid := map.duplicate(true)
	invalid.map_records[0].pixel[1] = 0.5
	check("invalid historical pixel refused",not World.validate(peers,invalid).ok)
	peers.position = [46,170]
	peers.location_name = "Moved "
	var moved: Dictionary = d.site("fixture",selected)
	moved.pixel[0] += 1
	check("stable site survives move, rename and detached edit",World.validate(peers,map).ok and d.site("fixture",selected).pixel == peers.position and moved.name.begins_with("Moved ") and map.map_records[0].name.begins_with("Lantern "))
	invalid = map.duplicate(true)
	invalid.discovery.sites.clear()
	check("note cannot authorize a missing discovery",not World.validate(peers,invalid).ok)
	invalid = map.duplicate(true)
	invalid.map_records.append(map.map_records[0])
	check("duplicate note blocked",not World.validate(peers,invalid).ok)
	peers.rule.hidden = [selected]
	check("unauthorized site blocked",not World.validate(peers,map).ok)
	peers.rule.hidden = []
	peers.rule.fixed = selected
	target.id = "map-2"
	var exhausted := world._map(peers,peers,target,"map-stock","en")
	check("known fixed map preserves map, mark and random count",exhausted.kind == "map_exhausted" and peers.spent == 1 and map.map_records.size() == 1 and source.logical_count == cursor)
	peers.rule.fixed = ""
	peers.rule.consume = false
	var retained := world._map(peers,peers,target,"map-stock","en")
	check("reusable map discovers remaining site",retained.ok and peers.spent == 1 and map.map_records.size() == 2)
	exhausted = world._map(peers,peers,target,"map-stock","en")
	check("empty random pool does not select",exhausted.kind == "map_exhausted" and source.logical_count == cursor+1)
	peers.rule.consume = true
	peers.refused = true
	peers.finish()
	peers = MapPeers.new()
	source = Seed.derive(seed,"world-discovery").source
	peers.start(source)
	world = peers.readables
	map = peers._state.knowledge
	d = peers.discovery
	peers.rule.include = ["packs/test#two","packs/test#three"]
	peers.rule.weights = {"packs/test#two":3}
	world._map(peers,peers,target,"map-stock","en")
	selected = world._pending.site
	cursor = source.logical_count
	check("weighted choice uses one bounded draw",cursor == 1 and selected == "packs/test#two" and 4044494757 % 4 == 1)
	request.target = selected
	request.source = "permanent"
	request.action = "issue"
	check("another source grants selected site",d.disclosure(peers,request).ok)
	var changed := world._map(peers,peers,target,"map-stock","en")
	check("lost retained target distinct from exhaustion",changed.kind == "map_target_unavailable" and changed.reason == "The map's destination is unavailable." and not world.busy() and source.logical_count == cursor and map.map_records.is_empty())
	request.action = "withdraw"
	check("permanent not revocable",not d.disclosure(peers,request).ok and d.exact("fixture",selected))
	peers.region = ""
	check("absence cannot borrow host region",world._map(peers,peers,target,"map-stock","en").kind == "map_target_unavailable" and cursor == source.logical_count)
	peers.region = "packs/test#region"
	world._map(peers,peers,target,"map-stock","en")
	peers.changed.emit()
	check("abandoned uncommitted selection released",not world.busy() and peers.spent == 0 and map.map_records.is_empty())
	_building_arrival(peers)
	world._map(peers,peers,target,"map-stock","en")
	cursor = source.logical_count
	peers.ticket += 1
	check("stale publication abandons without another draw",world._map(peers,peers,target,"map-stock","en").kind == "map_target_unavailable" and not world.busy() and not d.site("fixture",selected).ok and peers.spent == 0 and source.logical_count == cursor)
	peers.finish()

func _building_arrival(peers: MapPeers) -> void:
	var d: RefCounted = peers.discovery
	var key := ["packs/test#four","packs/test#layout","a","hall"]
	var outcome := {"status":"aborted","session":"fixture","operation":"accepted"}
	peers.landing = {"ok":true,"session":"fixture","host":"packs/test#outside","doorway":"front","area":"building","building":key,"interior":key+["suite"],"towns":[key[0]]}
	check("aborted entry rejected",not d.building_arrived(peers,outcome).ok and d.building("fixture",key).precision == "none")
	outcome.status = "committed"
	check("unknown operation refused",not d.building_arrived(peers,outcome.merged({"operation":"forged"},true)).ok)
	peers.landing.doorway = "other"
	check("mismatched arrival doorway refused",not d.building_arrived(peers,outcome).ok and d.building("fixture",key).precision == "none")
	peers.landing.doorway = "front"
	peers.landing.interior = key+["unrelated"]
	check("wrong local instance refused",not d.building_arrived(peers,outcome).ok and d.building("fixture",key).precision == "none")
	peers.landing.interior = key+["suite"]
	check("controlled successful building entry",d.building_arrived(peers,outcome).ok and d.building("fixture",key).name == "Market" and not d.exact("fixture",key[0]))
	var request := {"session":"fixture","character":"1","action":"issue","source":"service","host":"packs/test#outside","target":key}
	check("independent authorized building source",d.disclosure(peers,request).ok and World.validate(peers,peers._state.knowledge).ok)
	check("building deadline requires joined clock",not d.validate_time(peers,peers._state.knowledge,{}).ok and d.validate_time(peers,peers._state.knowledge,{"timestamp":peers.now}).ok)
	request.action = "withdraw"
	check("withdrawal preserves building entry",d.disclosure(peers,request).ok and d.building("fixture",key).precision == "exact" and peers.committed.get_connections().is_empty())
	check("nothing visible across scopes",not d.building("old",key).ok and not d.site("old",key[0]).ok)
	var invalid: Dictionary = peers._state.knowledge.duplicate(true)
	invalid.discovery.buildings.values()[0].layout.package = "other"
	check("originating layout cannot be replaced by same name",not World.validate(peers,invalid).ok)

func _tests_for_locales(resources: Dictionary, expected_missing := 91) -> void:
	var image := {"provider":"extra","key":"sketch","required":true,"standalone":true,"alt":"An engraving","caption":"The gate"}
	var book := {"title":"One","author":"Reader","sections":[{"anchor":"intro","text":"Opening"}]}
	var unusable := {"title":"Translated","author":"","sections":[{"anchor":"intro","text":"Text","image":image}]}
	var patch := {"id":"book-0","value":{"editions":{"en":book,"fr":unusable}}}
	var installed := contribution(resources,[patch],"extra")
	if not check("installed translation",installed.ok): return
	data.begin_candidate(null,2,registry)
	if not check("installed references",data.validate_references(installed.resources).is_empty()): return
	data.finish_candidate(installed.resources,true)
	var fr := data.point_query(2,{"op":"edition","id":"book-0","locale":"fr"})
	check("missing required illustration uses complete base edition",fr.ok and fr.locale == "en" and fr.title == "One" and fr.sections[0].text == "Opening" and fr.problems.size() == 1)
	image.required = false
	var loose := contribution(installed.resources,[{"id":"book-0","value":{"editions":{"fr":unusable}}}],"@loose")
	if not check("loose localized edition",loose.ok): return
	data.begin_candidate(null,3,registry)
	if not check("loose references",data.validate_references(loose.resources).is_empty()): return
	data.finish_candidate(loose.resources,true)
	fr = data.point_query(3,{"op":"edition","id":"book-0","locale":"fr"})
	var row: Dictionary = loose.resources[Catalog].records["book-0"]
	check("optional illustration alternate text",fr.ok and fr.locale == "fr" and fr.sections[0].text.contains("An engraving"))
	check("independent complete locale winners",row.fields["editions.fr"].provider == "@loose" and row.fields["editions.en"].provider == "extra" and data.point_query(3,{"op":"edition","id":"book-0","locale":"it"}).title == book.title)
	check("loose winner preserves stable work, retires old ticket",row.winner.provider == "@loose" and fr.work == resources[Catalog].records["book-0"].identity and not data.point_query(2,{"op":"edition","id":"book-0"}).ok)
	var bad := patch.duplicate(true)
	bad.value.editions.fr.price = 1
	check("translation cannot change price",not contribution(installed.resources,[patch,bad],"broken").ok)
	var missing := resources.duplicate(true)
	missing[Catalog].records.erase("book-0")
	check("required work removal rejected",not Data.issues(missing).is_empty())
	check("retiring a candidate leaves earlier input intact",Data.keys(resources[Catalog].records.reader.value.messages,Data.MESSAGES))
	var replaced := contribution(resources,[{"id":"reader","value":resources[Catalog].records.reader.value}],"bad-replacement","replace")
	var issues: Array = Data.issues(replaced.resources) if replaced.ok else []
	if not check("replacement removing a shipped work is omittable",issues.size() == expected_missing and issues.all(func(issue: Dictionary): return issue.omittable and issue.token == "bad-replacement-books")):
		print(issues.slice(0,1) if replaced.ok else replaced)
	registry._active = {"resources":{Catalog:resources[Catalog]}}
	var compatibility: Dictionary = registry.item_persistence_compatibility()
	registry._active.resources[Catalog] = loose.resources[Catalog]
	check("presentation-only edition changes permit restore",registry.item_persistence_compatibility() == compatibility)
	registry._active.resources[Catalog] = contribution(resources,[{"id":"map-stock","value":{"consume":false}}],"extra").resources[Catalog]
	check("changed map rules require compatibility",registry.item_persistence_compatibility() != compatibility)
	registry._active = {}
	var layout := [{"anchor":"pre","line":0},{"anchor":"intro","line":0},{"anchor":"intro","line":12}]
	var mark := {"work":fr.work,"anchor":"intro","line":17,"edition":fr.edition}
	check("passage in same edition",Reader.resume(layout,mark,fr)==2)
	mark.edition = "new"
	check("compatible translated anchor",Reader.resume(layout,mark,fr)==1)
	mark.anchor = "other"
	check("unverified passage requests restart",Reader.resume(layout,mark,fr)==-1)
	var broken: Dictionary = resources[Catalog].records["book-0"].value.duplicate(true)
	broken.classic = -1
	broken.editions = {"en":{"title":"Unusable","author":"","sections":[]}}
	var custom := contribution(resources,[{"id":"unknown","value":broken}],"missing.book","add")
	if not check("structurally valid unreadable edition",custom.ok): return
	data.begin_candidate(null,6,registry)
	var valid := data.validate_references(custom.resources).is_empty()
	data.finish_candidate(custom.resources,valid)
	var unavailable := data.point_query(6,{"op":"edition","id":"unknown","locale":"fr"})
	check("missing final edition preserves work without title substitution",valid and not unavailable.ok and unavailable.kind == "unavailable" and not unavailable.problems.is_empty() and data.point_query(6,{"op":"work","id":"unknown"}).ok)

func _growth(resources: Dictionary) -> void:
	observations.growth = []
	for n in [10,100]:
		var additions := []
		for i in n:
			var value: Dictionary = resources[Catalog].records["book-0"].value.duplicate(true)
			value.classic = -1
			value.editions = {"en":{"title":"Extra "+str(i),"author":"","sections":[{"anchor":"one","text":"Body"}]}}
			additions.append({"id":"extra-"+str(i),"value":value})
		var extra := contribution(resources,additions,"extra","add")
		if not check("opt-in only "+str(n),extra.ok): return
		data.begin_candidate(null,n,registry)
		var start := Time.get_ticks_usec()
		if not check("extended references "+str(n),data.validate_references(extra.resources).is_empty()): return
		data.finish_candidate(extra.resources,true)
		var prepared := Time.get_ticks_usec()-start
		var result: Dictionary
		var query := {"op":"title","id":"book-0","locale":"en"}
		start = Time.get_ticks_usec()
		for i in 1000: result = data.point_query(n,query)
		var elapsed := Time.get_ticks_usec()-start
		check("fixed visible work "+str(n),result.ok and result.title == "The First Scroll of Baan Dar" and not result.has("sections"))
		observations.growth.append({"added":n,"validation_usec":prepared,"titles_1000_usec":elapsed})

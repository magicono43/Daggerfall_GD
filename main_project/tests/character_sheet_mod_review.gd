extends RefCounted
## Real installed package/loose/media/text review. Inventory intentionally exposes
## only its published methods, not the stock view's private context fields.
var _case: WeakRef
var factory := Factories.new()
var profile := {}
var path := ""
var art_path := ""
var long_text := "Translated affiliation details for this review. ".repeat(30)
class Factories:
	extends RefCounted
	func sheet() -> Control: return preload("res://scripts/ui/character_sheet_view.gd").new()
	func inventory(shell: RefCounted) -> RefCounted: return InventoryProxy.new(shell)
class InventoryProxy:
	extends RefCounted
	var _delegate: RefCounted
	func _init(shell: RefCounted) -> void: _delegate = preload("res://scripts/ui/inventory_view.gd").new(shell)
	func bind(owner: Object, value: Dictionary) -> Dictionary: return _delegate.bind(owner,value)
	func bind_native(owner: Object, value: Dictionary, packet: Dictionary) -> Dictionary: return _delegate.bind_native(owner,value,packet)
	func open() -> Dictionary: return _delegate.open()
	func active() -> bool: return _delegate.active()
	func render() -> void: _delegate.render()
	func render_quantity() -> void: _delegate.render_quantity()
	func close() -> void: _delegate.close()
	func cancel_quantity() -> void: _delegate.cancel_quantity()
	func dispose() -> void:
		if _delegate != null: _delegate.dispose(); _delegate = null
func envelope(value: Dictionary) -> String:
	return JSON.stringify({"domain":"ui.character","path":"profiles","operation":"patch","entries":[{"id":"default","value":value}]})
func install(h: RefCounted) -> void:
	_case = weakref(h)
	var root: String = h.host.controller.mods.root
	var package: Dictionary = h.manifest("sheet.review")
	package.content = ["sheet.json","inventory.json","media.json","text.csv"]
	package.capabilities = ["data.character-sheet-profile-v1","data.item-equipment-v1","data.media-v1","text-catalog-v1"]
	h.write(root.path_join("Mods/SheetReview/mod.json"),JSON.stringify(package))
	profile = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/character_sheet.json")).entries[0].value
	profile.view = "sheet.review"; profile.attributes.reverse(); profile.labels.name = "Persona"; profile.labels.history = "Origins"
	# Name value is deliberately outside its caption's row, on the other side.
	profile.controls.name = [210,0,100,8]; profile.values.name = [0,192,100,8]
	path = root.path_join("Mods/SheetReview/sheet.json")
	var candidate := profile.duplicate(true)
	if h.stage == "review-invalid": candidate.controls.name[3] = 1
	h.write(path,envelope(candidate))
	h.write(root.path_join("Mods/SheetReview/inventory.json"),JSON.stringify({"domain":"item.equipment","path":"profiles","operation":"patch","entries":[{"id":"stock-view","value":{"provider":"sheet.review"}}]}))
	var controls: Dictionary = profile.controls.duplicate(true); controls.history = [70,165,64,12]
	# Keep captured loose input fixed during rejection/recovery. Invalid geometry
	# is a package field here, not a field masked by a complete loose replacement.
	if h.stage != "review-invalid": h.write(root.path_join("Overrides/sheet-review.json"),envelope({"controls":controls}))
	var art := Image.create(640,400,false,Image.FORMAT_RGBA8); art.fill(Color("31465e"))
	art_path = root.path_join("Mods/SheetReview/frame.png"); art.save_png(art_path)
	if h.stage == "review-media-invalid": h.write(art_path,"invalid png")
	var media := preload("res://tests/replacement_fixture.gd")
	h.write(root.path_join("Mods/SheetReview/media.json"),JSON.stringify(media.envelope("exports","add",[media.export_entry("frame","frame.png")])))
	h.write(root.path_join("Overrides/sheet-review-media.json"),JSON.stringify(media.envelope("targets","replace",[media.target("character.frame","sheet.review","frame")])))
	h.write(root.path_join("Mods/SheetReview/text.csv"),h.csv([h.row("label.name","en","Alias","replace","en","",false,false,false,"character"),h.row("message.affiliations","en",long_text,"replace","en","",false,false,false,"character"),h.row("detail.empty","en","None. ".repeat(180),"replace","en","",false,false,false,"character")]))
	h.host.controller.mods.rescan(); h.host.controller.mods.edit("sheet.review","toggle")
	h.check("review Character factory attested",true,h.host.controller.providers.character_views.stage("sheet.review","1.0.0",factory.sheet).ok)
	h.check("review Inventory factory attested",true,h.host.controller.providers.inventory_views.stage("sheet.review","1.0.0",factory.inventory).ok)
func run(fixture: Dictionary) -> Dictionary:
	var h: RefCounted = _case.get_ref()
	if h.stage in ["review-invalid","review-media-invalid"]:
		h.check("unsupported candidate rejects before publication",false,h.host.controller.prepared_content.ok)
		h.check("unsupported candidate has no DATA ticket",true,h.host.controller.providers.definitions.content_ticket() < 0)
		if h.stage == "review-invalid":
			var bad := profile.duplicate(true); bad.values.health[3] = 1; h.write(path,envelope(bad))
			h.host.controller.mods.rescan(); h.host.controller.check_content()
			h.check("too-short value surface also rejects",false,h.host.controller.prepared_content.ok)
			h.check("second invalid candidate still has no DATA ticket",true,h.host.controller.providers.definitions.content_ticket() < 0)
			h.write(path,envelope(profile))
		else:
			var art := Image.create(640,400,false,Image.FORMAT_RGBA8); art.fill(Color("31465e")); art.save_png(art_path)
		h.host.controller.mods.rescan(); h.host.controller.check_content()
		h.check("corrected candidate recovers atomically",true,h.host.controller.prepared_content.ok)
		if not h.host.controller.prepared_content.ok: h.observations.failure = h.host.controller.prepared_content
		return h.result()
	h.check("combined review package publishes",true,h.host.controller.prepared_content.ok)
	if not h.host.controller.prepared_content.ok: h.observations.failure = h.host.controller.prepared_content; return h.result()
	h.host.controller.continue_to_menu("run"); h.host.render(); h.shell.synchronize_startup()
	h.start_scenario(); await h.wait_entry(); await h.frames(5)
	h.check("real PH ready with replacement Inventory",true,h.core.snapshot().ready)
	if not h.core.snapshot().ready: return h.result()
	var scope: String = h.core.snapshot().session
	var hold: int = h.core.gates.acquire("character-mod-review",scope,["simulation"])
	var before: Dictionary = h.facts()
	await h.press(KEY_N); await h.frames(3)
	var view: Control = h.shell.character_view
	h.check("real replacement Character opens",true,view.active())
	if not view.active(): return h.result()
	h.check("replacement Inventory has no stock private context",true,h.shell.inventory_view.get("context") == null)
	h.check("replacement Inventory does not erase gold","150",view.model.values.gold)
	view.buttons.gold.pressed.emit()
	await h.frames(3)
	h.check("replacement views preserve known accounts",true,h.all_text(view._popup).contains("None. ".repeat(100)))
	var wheel_gold := InputEventMouseButton.new()
	wheel_gold.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel_gold.pressed = true
	wheel_gold.position = view._scroll.get_global_rect().get_center()
	view.route(wheel_gold)
	await h.frames(2)
	h.check("localized account status scrolls",true,view._scroll.scroll_vertical > 0 and view._popup_kind=="banking")
	await h.shot("accounts-translation")
	view.dismiss()
	var expected_load := owner_load(h)
	h.check("replacement Inventory preserves current owner load",expected_load,view.model.values.encumbrance)
	h.check("replacement Inventory does not erase paper doll",true,view.model.pose.get("ok",false))
	var binding: Dictionary = h.core.interactions.player_inventory_context(scope,h.core.player_actor)
	binding.context.actor = "foreign"
	h.check("inventory context projection is detached",h.core.player_actor,h.core.interactions.player_inventory_context(scope,h.core.player_actor).context.actor)
	h.check("foreign scope cannot read the inventory binding",false,h.core.interactions.player_inventory_context(scope+"-retired",h.core.player_actor).ok)
	h.check("malformed currency context is a typed rejection",false,preload("res://scripts/ui/inventory_currency.gd").snapshot_context(h.core,binding.requester.get_ref(),{"session":scope}).ok)
	h.check("installed high-resolution frame reaches view",Vector2(640,400),view._texture.get_size())
	var frame: TextureRect
	for child in view._canvas.get_children():
		if child is TextureRect and child.texture == view._texture: frame = child
	h.check("high-resolution frame keeps logical geometry",Vector2(320,200),frame.size)
	h.check("loose control geometry wins",Vector2(70,165),view.buttons.history.position)
	h.check("catalog name beats profile fallback","Alias",view.text("name"))
	var caption: Label
	for child in view.buttons.name.get_children():
		if child is Label: caption = child
	h.check("relocated value leaves caption visible",true,caption != null and caption.size.x > 0 and caption.text == "Alias:")
	h.check("separate name value leaves full caption width",100.0,caption.size.x)
	h.check("relocated caption stays inside its control",true,caption != null and view.buttons.name.get_global_rect().encloses(caption.get_global_rect()))
	var field: Control = view._values.name.get_parent()
	h.check("relocated value clips fallback font metrics",true,field.clip_contents and field.position == Vector2(0,192) and field.size == Vector2(100,8))
	var invalid := profile.duplicate(true); invalid.controls.name[3] = 1
	h.check("tiny control rejected by actual profile validator",true,not preload("res://scripts/data/character_sheet_profile.gd").new().validate_record("default",invalid).is_empty())
	for key in ["control-width","value-width","attribute-width"]:
		invalid = profile.duplicate(true)
		if key == "control-width": invalid.controls.name[2] = 1
		elif key == "value-width": invalid.values.name[2] = 0.5
		else: invalid.attribute_rect[2] = 1
		h.check("unsupported font/control geometry rejects: "+key,true,not preload("res://scripts/data/character_sheet_profile.gd").new().validate_record("default",invalid).is_empty())
	await h.shot("character-review-layout")
	view.activate("affiliations"); await h.frames(3)
	h.check("catalog message reaches actual popup",long_text,view._scroll.get_child(0).get_child(0).text)
	var wheel := InputEventMouseButton.new(); wheel.pressed = true; wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN; wheel.position = view._scroll.get_global_rect().get_center()
	view.route(wheel); await h.frames(2)
	h.check("long catalog message scrolls without closing",true,view._scroll.scroll_vertical > 0 and is_instance_valid(view._popup))
	view.dismiss(); view.activate("inventory"); await h.frames(2); h.shell.render()
	h.check("replacement Inventory remains navigable","inventory",h.shell.windows.top().get("window"))
	h.shell.inventory_view.close(); await h.frames(3)
	view.activate("name"); view._edit.text = "Review Explorer"; await h.press(KEY_ENTER)
	h.check("relocated label still submits owner-validated rename","Review Explorer",view._values.name.text)
	h.check("inspection and rename preserve gameplay facts",before,h.facts())
	view.close(); h.core.gates.release(hold,"character-mod-review")
	await h.native_continuation()
	await h.press(KEY_N); await h.frames(3)
	h.check("native restore rebinds replacement-independent facts",true,view.model.values.gold == "150" and view.model.values.encumbrance == owner_load(h) and view.model.pose.get("ok",false))
	view.buttons.gold.pressed.emit()
	await h.frames(3)
	h.check("restored replacement views preserve known accounts",true,h.all_text(view._popup).contains("None"))
	view.dismiss()
	h.check("native restore retains new name","Review Explorer",view.model.values.name)
	var retired_scope: String = view.scope; var retired_actor: String = view.model.actor
	view.close(); await h.return_title()
	h.check("retirement releases sheet model",true,view.model.is_empty())
	h.check("retirement releases admitted inventory context",false,h.core.interactions.player_inventory_context(retired_scope,retired_actor).ok)
	h.check("binding storage is released rather than retained",true,h.core.interactions._context.is_empty() and h.core.interactions._player == null)
	return h.result()
func owner_load(h: RefCounted) -> String:
	# Independent test oracle uses the delegate's actual ITEM request, not the
	# Character Sheet model or a hardcoded fixture weight. Production never reads
	# these private UI fields; their absence is the compatibility case under test.
	var stock: RefCounted = h.shell.inventory_view._delegate
	var p: Dictionary = h.core.items.capacity.projection(stock.requester.get_ref(),stock.context,stock.context.inventory)
	return "%d/%d" % [int(float(p.load)*p.accounting.quantum_nanokg/1000000000.0),int(float(p.capacity)*p.accounting.quantum_nanokg/1000000000.0)]

extends RefCounted
## PH-14 / PH-18 focused ordinary-entry courses.
var h
var a: RefCounted
var c: RefCounted
var inv: RefCounted
var scope := ""
var actor := ""
var pack := {}
var owner: Object

class WetPoint extends Node:
	var real: Node
	var samples := 0
	func geometry_context(ticket: Dictionary) -> Dictionary:
		return real.geometry_context(ticket)
	func spatial_context(_ticket, _frame, _position, _excluded) -> Dictionary:
		samples += 1
		return {"ok":true,"water":{"pool":"test"}}

const Mods = preload("res://tests/portable_light_mods.gd")
var mods := Mods.new()

func install(test, _fixture: Dictionary) -> bool:
	var ready := mods.install(test)
	test.check("portable inputs prepared",true,ready)
	return ready

func choose(test, label: String) -> bool:
	test.shell.render()
	var control := test.host.panel.find_child("FreshEntryOutfit",true,false) as OptionButton
	test.check("title outfit selector",true,is_instance_valid(control))
	if not is_instance_valid(control): return false
	for index in control.item_count:
		if control.get_item_text(index) == label:
			control.select(index)
			control.item_selected.emit(index)
			test.check("selected "+label,label,control.get_item_text(control.selected))
			return true
	test.check("available outfit",label,"missing")
	return false

func _ok() -> bool:
	return h.checks.all(func(row): return row.expected == row.actual)

func _bind() -> void:
	c = h.core
	a = c.items
	inv = h.shell.inventory_view
	scope = c.gates.session
	actor = c.player_actor
	pack = inv.context.inventory
	owner = inv.requester.get_ref()

func entries(profile := "") -> Array:
	var all: Array = a.collections._records(pack)
	if profile.is_empty(): return all
	return all.filter(func(r): return r.profile == profile)

func _smoke() -> bool:
	var art: RefCounted = h.host.controller.providers.inventory_art
	var stock := {"247":[210,6,50,14],"248":[200,10,100,16],"252":[205,3,25,0],"253":[210,3,16,8]}
	h.check("fresh delivery accepted",true,a._fresh_inventory.is_empty() and a._receipts.values().all(func(v): return not v.input.request.begins_with("slice-")) and a.collections._receipts.values().all(func(v): return not v.input.request.begins_with("slice-")))
	h.check("ordinary encounter eligible",true,a.ordinary_encounter_state(scope).ok)
	h.check("unlit and unequipped",true,a.light.active.is_empty() and a.equipment._actors[actor].items.is_empty())
	h.check("no ordinary lights in G",[],a.quick_choices(scope,actor,"en").get("rows"))
	h.check("usual supplies and weapon",true,entries("starter-spellbook").size() == 1 and entries("ordinary-soul-container").size() == 1 and entries("gold").front().quantity == 150 and entries("dfu-item-113").size() == 1)
	for id: String in stock:
		var rows := entries("dfu-item-"+id)
		h.check("distinct carried entries "+id,2 if id == "248" else 1,rows.size())
		if not _ok(): return false
		var row: Dictionary = rows.front()
		var profile: Dictionary = a.definition(row.profile).record.value.special
		var fuel: int = row.state.contents.volume if id == "252" else row.state.resources.fuel
		h.check("profile and artwork "+id,stock[id],[row.visual.archive,row.visual.record,fuel,int(profile.get("range",0))])
		h.check("real icon "+id,true,art.item_icon(row).ok)
		h.check("exact quantity "+id,2 if id == "252" else 1,row.quantity)
		h.check("admitted "+id,true,a.special_record(row) and a.collections.access(owner,inv.context,row).ok)
	return _ok()

func play(test) -> bool:
	h = test
	_bind()
	if h.stage == "lights-mod": return await _modded()
	if not _smoke(): return false
	if h.stage == "lights-review":
		var lamp: Dictionary = entries(Mods.LAMP)[0].id
		if not _toggle(lamp).ok: return false
		h.check("recovered loose color",Mods.LOOSE,a.light.presentation().color)
		_advance(20000000000)
		h.check("recovered stock refill",24,a.use_item(owner,_pour(entries(Mods.BOTTLE)[0].id,lamp)).get("remaining"))
	if h.stage == "lights-writer": return await _writer()
	if h.stage == "lights-play": return await _play_ui()
	if h.stage == "lights-owner": return _owner_case()
	if h.stage == "lights-smoke":
		await h.return_title()
		if not choose(h,"Weapon materials (default)"): return false
		if not h.select_control("Explore Privateer's Hold"): return false
		await h.wait_entry()
		h.check("original default ready",true,c.snapshot().ready)
		if not c.snapshot().ready: return false
		_bind()
		h.check("default roster unchanged",true,entries().size() == 16 and entries("dfu-item-113").size() == 10 and entries("dfu-item-124").size() == 1 and entries("dfu-item-127").size() == 1 and entries("dfu-item-122").size() == 1 and entries("gold").front().quantity == 150 and entries(Mods.LAMP).is_empty())
		if not _ok(): return false
		await h.return_title()
		if not choose(h,"Bow and arrows"): return false
		if not h.select_control("Explore Privateer's Hold"): return false
		await h.wait_entry()
		h.check("prior outfit ready",true,c.snapshot().ready)
		if not c.snapshot().ready: return false
		_bind()
		h.check("original archery entries",true,entries("dfu-item-131").size() == 1 and entries("dfu-item-131")[0].quantity == 30 and entries("dfu-item-130").size() == 1 and entries("dfu-item-248").is_empty())
	return _ok()

var sequence := 0
func _target(r: Dictionary) -> Dictionary:
	sequence += 1
	return {"session":scope,"context":inv.context.context,"inventory":pack,"actor":actor,
		"id":r.id,"item_revision":r.revision,"binding":c.interactions.player_inventory_binding(),
		"content":a.definitions.content_ticket(),"request":"portable-test-"+str(sequence)}

func _read(id: Dictionary) -> Dictionary:
	return a.inspect(scope,id).get("record",{})

func _toggle(id: Dictionary) -> Dictionary:
	return a.use_item(owner,_target(_read(id)),"light")

func _pour(bottle: Dictionary, lamp: Dictionary) -> Dictionary:
	var target := _target(_read(bottle))
	var model: Dictionary = a.use_item(owner,target,"refuel")
	if not model.ok: return {}
	for row: Dictionary in model.rows:
		if row.id == lamp:
			target.lantern = {"id":row.id,"item_revision":row.item_revision,"revision":model.revision,"serial":model.serial}
			return target
	return {}

func _advance(ns: int) -> String:
	var packet: Dictionary = c.calendar_interval(h.shell,ns)
	h.check("eligible packet "+str(ns),false,packet.is_empty())
	var notice: Dictionary = a.light.advance(packet)
	return "" if notice.is_empty() else preload("res://scripts/ui/portable_light_text.gd").depletion(a.definitions,"en",notice)

func _load(label: String) -> int:
	var view: Dictionary = a.capacity.projection(owner,inv.context,pack)
	if not view.ok: return -1
	var actual: Dictionary = a.capacity.total_load(entries(),view.accounting)
	h.check("load matches all units "+label,actual.value,view.load)
	var ordered := entries().map(func(r): return r.id)
	var sorted := ordered.duplicate()
	sorted.sort_custom(a.IDs.less)
	h.check("numeric membership "+label,sorted,ordered)
	return view.load

func _owner_case() -> bool:
	var one: Dictionary = entries("dfu-item-248")[0].id
	var two: Dictionary = entries("dfu-item-248")[1].id
	var oil: Dictionary = entries("dfu-item-252")[0].id
	var torch: Dictionary = entries("dfu-item-247")[0].id
	var candle: Dictionary = entries("dfu-item-253")[0].id
	var original := entries()
	var load_before := _load("initial")
	var confirmed := _pour(oil,one)
	if confirmed.is_empty(): return false
	h.check("full lantern", "full",a.use_item(owner,confirmed).get("kind"))
	h.check("full unchanged",true,entries() == original)
	h.check("wrong requester",false,a.use_item(self,_target(_read(torch))).ok)
	h.check("wrong content",false,a.use_item(owner,_target(_read(torch)).merged({"content":-1},true)).ok)
	h.check("wrong actor",false,a.use_item(owner,_target(_read(torch)).merged({"actor":"someone"},true)).ok)
	h.check("activate second","lit",_toggle(two).get("kind"))
	if not _ok(): return false
	var notice := _advance(2500000000000)
	h.check("long interval retains empty lantern once","Your Lantern flickers and dies.",notice)
	h.check("zero progress at empty",[0,0,0,0],_fuel(two))
	h.check("exhaustion cannot repeat","",_advance(1))
	h.check("activate first","lit",_toggle(one).get("kind"))
	var unlit_target := _target(_read(candle))
	unlit_target.burn_revision = a.quick_revision()
	var packet: Dictionary = c.calendar_interval(h.shell,19999999999)
	a.light.advance(packet)
	a.light.advance(packet)
	h.check("one ns short, duplicate ignored",[100,19999,999999,1],_fuel(one))
	h.check("empty switch fails","empty_light",_toggle(two).get("kind"))
	h.check("active preserved",a._id_key(one),a.light.active)
	var policy: Dictionary = a.definition(Mods.LAMP).record.value
	for option in ["clock","hand","placed","multiple"]:
		var invalid := policy.duplicate(true)
		invalid.special[option] = true
		h.check("unsupported "+option,true,a.Data.LIGHT.reason(invalid).contains("Unsupported light option"))
	_advance(1)
	h.check("exact boundary",[99,0,0,1],_fuel(one))
	packet = c.calendar_interval(h.shell,7000000009)
	a.light.advance(packet)
	h.check("switch to torch","lit",_toggle(torch).get("kind"))
	a.light.advance(packet)
	h.check("switch invalidates pending light click",false,a.use_item(owner,unlit_target).ok)
	h.check("packet not charged across switch",[50,0,0,1],_fuel(torch))
	_advance(13000000001)
	h.check("switch back","lit",_toggle(one).get("kind"))
	h.check("independent fractions",[[99,7000,9,1],[50,13000,1,0]],[_fuel(one),_fuel(torch)])
	var stale := _pour(oil,one)
	if not _ok() or stale.is_empty(): return false
	_toggle(one)
	_toggle(one)
	h.check("switch away and back invalidates pour",false,a.use_item(owner,stale).ok)
	confirmed = _pour(oil,one)
	confirmed.lantern.id = candle
	h.check("incompatible destination",false,a.use_item(owner,confirmed).ok)
	confirmed = _pour(oil,one)
	var allocator: RefCounted = a._allocator
	a._allocator = a.IDs.new({"stack":a.IDs.MAXIMUM})
	var snapshot := entries()
	var failed: Dictionary = a.use_item(owner,confirmed)
	a._allocator = allocator
	h.check("denied split","identity_exhausted",failed.get("kind"))
	h.check("no isolated remainder after rejection",true,snapshot == entries())
	confirmed = _pour(oil,one)
	_advance(31999999991)
	h.check("burn while choosing",[98,19000,0,1],_fuel(one))
	if not _ok(): return false
	var result: Dictionary = a.use_item(owner,confirmed)
	h.check("successful exact partial pour","refuelled",result.get("kind"))
	if not result.ok: return false
	h.check("kept 23", [2,23,25,1,true],[result.amount,_read(result.id).state.contents.volume,_read(oil).state.contents.volume,_read(oil).quantity,oil != result.id])
	h.check("no mass lost on partial",load_before,_load("partial"))
	h.check("active refuel retains residual time",[100,19000,0,1],_fuel(one))
	h.check("duplicate confirmation",false,a.use_item(owner,confirmed).ok)
	_advance(1000000000)
	h.check("one more second", [99,0,0,1],_fuel(one))
	var pour := _pour(result.id,two)
	var emptied: Dictionary = a.use_item(owner,pour)
	h.check("empty lantern accepts remaining bottle",true,emptied.ok and _read(result.id).is_empty() and _read(oil).state.contents.volume == 25)
	h.check("conserved",[[99,0,0,1],[23,0,0,0]],[_fuel(one),_fuel(two)])
	h.check("one 0.25 kg bottle gone",load_before-100,_load("consumed"))
	h.check("usable again","lit",_toggle(two).get("kind"))
	if not _ok(): return false
	_advance(1)
	var dry: Node = c.placement.assembly
	var wet := WetPoint.new()
	wet.real = dry
	c.placement.assembly = wet
	a.light.advance(c.calendar_interval(h.shell,75000000000))
	h.check("one submerged point per packet",1,wet.samples)
	var relight := _toggle(two)
	c.placement.assembly = dry
	wet.free()
	h.check("submerged","submerged",relight.get("kind"))
	_advance(1)
	h.check("doused, residual and no relight",[23,0,1,0],_fuel(two))
	_toggle(torch)
	h.check("prior fraction on torch",[50,13000,1,1],_fuel(torch))
	h.check("torch notice","Your Torch flickers and dies.",_advance(986999999999))
	h.check("no spent torch",true,_read(torch).is_empty() and a.light.active.is_empty())
	h.check("spent torch mass",load_before-300,_load("spent"))
	_toggle(candle)
	_advance(320000000000)
	h.check("spent candle gone",true,_read(candle).is_empty())
	if not _ok(): return false
	var old := _pour(oil,one)
	for lamp: Dictionary in [one,two]:
		var request := {"session":scope,"context":actor,"request":"remove-light-"+lamp.number,"id":lamp,"quantity":1}
		var moved: Dictionary = c.world.piles.drop(owner,request,_read(lamp).revision)
		h.check("drop lantern "+lamp.number,true,moved.ok)
		if not moved.ok: return false
	h.check("cannot retarget after transfer",false,a.use_item(owner,old).ok)
	h.check("no carried lantern","no_lantern",a.use_item(owner,_target(_read(oil))).get("kind"))
	h.check("missing target spends nothing",25,_read(oil).state.contents.volume)
	return _ok()

func _fuel(id: Dictionary) -> Array:
	var state: Dictionary = _read(id).get("state",{}).get("resources",{})
	return [state.get("fuel"),state.get("progress_ms"),state.get("progress_ns"),state.get("lit")]

func _tap(code: Key) -> void:
	h.key(code,true)
	h.key(code,false)

func _mouse(point: Vector2, button: MouseButton, pressed: bool) -> void:
	var input := InputEventMouseButton.new()
	input.button_index = button
	input.pressed = pressed
	input.position = point
	h.host.get_viewport().push_input(input,true)

func _click(node: Control) -> void:
	var point := node.get_global_rect().get_center()
	_mouse(point,MOUSE_BUTTON_LEFT,true)
	_mouse(point,MOUSE_BUTTON_LEFT,false)

func _pad(code: JoyButton) -> void:
	for pressed in [true,false]:
		var input := InputEventJoypadButton.new()
		input.button_index = code
		input.device = 7
		input.pressed = pressed
		h.host.get_viewport().push_input(input)

func _capture(label: String) -> void:
	if h.rendered: await h.capture(h.host,label)

func _button(id: Dictionary) -> Button:
	return inv.buttons.get("item-carried-"+id.category+"-"+id.number)

func _open(mode: String) -> bool:
	_tap(KEY_B)
	await h.frames(3)
	h.check("B to Inventory",true,inv.active())
	if not inv.active(): return false
	_click(inv.buttons["filter-misc"])
	await h.frames(2)
	_click(inv.buttons["mode-"+mode])
	await h.frames(2)
	h.check("Misc and action",["misc",mode],[inv.category,inv.mode])
	return _ok()

func _pick(oil: Dictionary) -> bool:
	var art: RefCounted = h.host.controller.providers.spellbook_art
	var textures: int = art.measurements.textures
	var started := Time.get_ticks_usec()
	_click(_button(oil))
	var elapsed := Time.get_ticks_usec()-started
	var realized: int = art.measurements.textures-textures
	await h.frames(2)
	var picker: Control = h.shell.lantern_picker
	h.check("oil opens explicit list",true,picker.active() and picker.visible)
	if not picker.active():
		h.observations.picker_failure = {"feedback":inv.feedback,"notice":inv.notice,"windows":h.shell.windows.top(),"render":h.host.render_generation}
		return false
	var refresh := Time.get_ticks_usec()
	picker._present()
	var repaint := Time.get_ticks_usec()-refresh
	if not h.observations.has("picker_us"): h.observations.picker_us = []
	h.observations.picker_us.append({"open":elapsed,"refresh":repaint,"rows":picker._model.rows.size(),"controls":picker.surface.rows.size(),"new_textures":realized})
	h.check("no extra artwork on refresh",textures+realized,art.measurements.textures)
	return true

func _visible_art(picker: Control) -> void:
	# A visible control can still paint behind the opaque Inventory.
	var image: Image = h.host.get_viewport().get_texture().get_image()
	var panel: Image = picker.surface.frame.texture.get_image()
	var matched := 0
	for y in range(55,95,5):
		for x in range(30,170,7):
			var point: Vector2 = picker.surface.get_global_transform() * Vector2(x+0.5,y+0.5)
			var seen := image.get_pixelv(Vector2i(point))
			var art := panel.get_pixel(x,y)
			if absf(seen.r-art.r)+absf(seen.g-art.g)+absf(seen.b-art.b) < 0.025: matched += 1
	h.observations.picker_art_pixels = matched
	h.check("drawn stock picker over Inventory",true,matched >= 145)

func _play_ui() -> bool:
	var one: Dictionary = entries("dfu-item-248")[0].id
	var two: Dictionary = entries("dfu-item-248")[1].id
	var oil: Dictionary = entries("dfu-item-252")[0].id
	var torch: Dictionary = entries("dfu-item-247")[0].id
	var picker: Control = h.shell.lantern_picker
	await _capture("cave-unlit")
	if not await _open("equip"): return false
	h.check("all light types and oil visible",true,[_button(one),_button(two),_button(oil),_button(torch)].all(func(b): return is_instance_valid(b)))
	if not _ok(): return false
	var clicks: RefCounted = h.host.controller.providers.creation_art
	var before: int = clicks.click_submissions
	_click(_button(one))
	h.check("no extra item click",0,clicks.click_submissions-before)
	h.check("Equip shortcut feedback","You light the Lantern.",inv.feedback)
	if not _ok() or not await h.dismiss_light_notice(): return false
	h.check("visible gold highlight",true,_button(one).get_children().any(func(n): return n is ColorRect and n.color == Color(0.6,0.5,0,0.5)))
	h.check("only the flame",true,a.equipment._actors[actor].items.is_empty() and a.light.active == a._id_key(one))
	h.check("no paused packet",{},c.calendar_interval(h.shell,20000000000))
	h.check("paused progress",[100,0,0,1],_fuel(one))
	await _capture("inventory-lit")
	_click(inv.buttons["mode-info"])
	await h.frames(2)
	_click(_button(one))
	await h.frames(2)
	h.check("physical fuel shown",true,inv.feedback.contains("Fuel: 100 / 100"))
	await _capture("lantern-info")
	before = clicks.click_submissions
	var until: int = inv.buttons["notice/dismiss"].get_meta("accept_pointer_after")
	while Time.get_ticks_usec() < until: await h.frames(1)
	_mouse(Vector2(244,102),MOUSE_BUTTON_RIGHT,true)
	_mouse(Vector2(244,102),MOUSE_BUTTON_RIGHT,false)
	h.check("silent dismissal",0,clicks.click_submissions-before)
	await h.frames(2)
	h.check("click anywhere dismisses","",inv.feedback)
	if not _ok(): return false
	_click(_button(oil))
	await h.frames(2)
	h.check("count separate from volume",true,inv.feedback.contains("Quantity 2") and inv.feedback.contains("Oil per bottle: 25 / 25"))
	var dismiss: Button = inv.buttons["notice/dismiss"]
	var deadline: int = dismiss.get_meta("accept_pointer_after",0)
	var now := Time.get_ticks_usec()
	if deadline > now+2000:
		_click(dismiss)
		h.check("no early pointer dismissal",true,not inv.feedback.is_empty())
	h.check("DFU pointer delay configured",true,deadline > 0)
	if not _ok() or not await h.dismiss_light_notice(): return false
	_click(inv.buttons["mode-use"])
	await h.frames(2)
	var initial := entries()
	if not await _pick(oil): return false
	h.check("distinct numbered lanterns",true,picker.surface.rows[0].accessibility_name.contains("1. Lantern") and picker.surface.rows[0].accessibility_name.contains("Lit") and picker.surface.rows[1].accessibility_name.contains("2. Lantern"))
	await _capture("choose-lantern")
	if h.rendered: _visible_art(picker)
	var callback: Callable = picker._signals[picker.surface.buttons.use]
	_click(picker.surface.rows[1])
	callback.call()
	h.check("stale click cannot confirm",true,picker.active() and picker.selected == 1 and initial == entries())
	_tap(KEY_ESCAPE)
	await h.frames(2)
	h.check("Back without spending",true,not picker.active() and inv.active() and initial == entries())
	if not await _pick(oil): return false
	callback = picker._signals[picker.surface.buttons.use]
	var cover: Dictionary = h.shell.windows.open("message",scope,{"text":"Cover"})
	callback.call()
	h.shell.windows.close(cover.id,true)
	await h.frames(3)
	callback.call()
	h.check("covered and uncovered callbacks retired",true,not picker.active() and entries() == initial and inv.feedback.is_empty())
	if not _ok(): return false
	h.shell.action_input.connection_changed(7,true)
	h.check("simulated controller selected",true,h.shell.action_input.select_controller(7))
	await h.frames(3)
	if not _ok() or not await _pick(oil): return false
	_pad(JOY_BUTTON_DPAD_DOWN)
	h.check("controller highlights second",1,picker.selected)
	_pad(JOY_BUTTON_A)
	h.shell.action_input.select_controller(-1)
	h.shell.action_input.connection_changed(7,false)
	await h.frames(2)
	h.check("full lantern refusal","Your Lantern is full.",inv.feedback)
	await _capture("full-lantern")
	if not _ok() or not await h.dismiss_light_notice(): return false
	_tap(KEY_ESCAPE)
	await h.frames(4)
	h.check("real emitted light",true,is_instance_valid(h.shell._carried_light) and h.shell._carried_light.omni_range == 16 and h.shell._carried_light.light_energy == 1.25)
	await _capture("cave-lit")
	_advance(40000000000)
	if not await _open("use"): return false
	if not await _pick(oil): return false
	callback = picker._signals[picker.surface.buttons.use]
	before = clicks.click_submissions
	_click(picker.surface.buttons.use)
	callback.call()
	h.check("one confirmation click",1,clicks.click_submissions-before)
	await h.frames(2)
	h.check("partial response","You add 2 to your Lantern. The bottle holds 23.",inv.feedback)
	h.check("double confirm guarded",2,entries("dfu-item-252").size())
	await _capture("partial-pour")
	if not _ok() or not await h.dismiss_light_notice(): return false
	var bottle: Dictionary = entries("dfu-item-252")[1].id
	h.check("same oil stack focus",true,inv.selection.get("id") == oil and inv.mode == "use" and inv.category == "misc")
	_click(inv.buttons["mode-info"])
	await h.frames(2)
	_click(_button(bottle))
	await h.frames(2)
	h.check("partial volume shown",true,inv.feedback.contains("Oil per bottle: 23 / 25"))
	await _capture("oil-info")
	if not _ok() or not await h.dismiss_light_notice(): return false
	inv.close()
	await h.frames(3)
	_advance(1960000000000)
	await h.frames(3)
	h.check("low light flickers",true,a.light.presentation().low and h.shell._carried_light.light_energy < 1.1)
	await _capture("cave-low")
	if not await _open("info"): return false
	_click(_button(one))
	await h.frames(2)
	h.check("low warning",true,inv.feedback.contains("Low fuel"))
	await _capture("low-info")
	if not await h.dismiss_light_notice(): return false
	inv.close()
	await h.frames(3)
	# Cross the last eligible boundary through ordinary shell processing.
	var state: Dictionary = _read(one).state.resources
	_advance(40000000000-int(state.progress_ms)*1000000-int(state.progress_ns)-1)
	await h.frames(6)
	h.check("spent lantern and no orphan",true,_fuel(one) == [0,0,0,0] and not is_instance_valid(h.shell._carried_light))
	await _capture("cave-out")
	if not _ok(): return false
	return await _live(two,oil)

func _live(lamp: Dictionary, oil: Dictionary) -> bool:
	var picker: Control = h.shell.lantern_picker
	h.shell.windows.no_ui_pause = true
	if not await _open("use"): return false
	_click(_button(lamp))
	if not await h.dismiss_light_notice(): return false
	h.check("live Inventory advances",true,_fuel(lamp)[1] > 0)
	if not await _pick(oil): return false
	var epoch: int = inv._generation
	_tap(KEY_DOWN)
	var callback: Callable = picker._signals[picker.surface.buttons.use]
	var page: int = picker._generation
	_advance(20000000000)
	# Physics catch-up can run several steps before a single Control._process.
	# Exercise the stale callback only after the actual page refresh.
	var wait := 0
	while picker.active() and page == picker._generation and wait < 5:
		await h.host.get_tree().process_frame
		wait += 1
	h.observations.live_repaint = {"frames":wait,"before":page,"after":picker._generation,"selected":picker.selected,
		"active":picker.active(),"fuel":_fuel(lamp),"grid_before":epoch,"grid_after":inv._generation}
	h.check("live picker repaints only the list",true,picker.active() and picker.selected == 1 and picker.surface.rows[1].accessibility_name.contains("99/100") and epoch == inv._generation and page != picker._generation)
	if not _ok(): return false
	callback.call()
	h.check("obsolete row callback ignored",true,picker.active() and _fuel(lamp)[0] == 99)
	h.key(KEY_ENTER,true)
	h.key(KEY_ENTER,true)
	h.key(KEY_ENTER,false)
	await h.frames(2)
	h.check("live held confirmation once",true,_fuel(lamp)[0] == 100 and _read(oil).state.contents.volume == 24)
	if not _ok() or not await h.dismiss_light_notice(): return false
	_click(_button(lamp))
	h.check("live toggle","You douse the Lantern.",inv.feedback)
	if not await h.dismiss_light_notice(): return false
	inv.close()
	h.shell.windows.no_ui_pause = false
	await h.frames(2)
	return _ok()

func _round_trip(id: Dictionary) -> bool:
	var r := _read(id)
	var request := {"session":scope,"context":actor,"request":"failed-drop-"+id.number,"id":id,"quantity":2}
	var before := entries()
	var rejected: Dictionary = c.world.piles.drop(owner,request,r.revision)
	h.check("failed drop preserves original",true,not rejected.ok and before == entries())
	var was_active: bool = a.light.active == a._id_key(id)
	if was_active: h.check("failed drop preserves flame",1,_read(id).state.resources.lit)
	if not _ok(): return false
	if not h.shell.open_inventory().ok: return false
	inv.set_mode("remove")
	await h.frames(2)
	var dropped: Dictionary = inv.activate(inv._capture(_read(id),inv.context),1)
	h.check("successful drop",true,dropped.ok and dropped.has("pile"))
	if not dropped.has("pile"):
		h.observations.drop = dropped
		return false
	inv.close()
	await h.frames(3)
	var moved := _read(id)
	if was_active:
		h.check("transfer douses in commit",true,a.light.active.is_empty() and moved.state.resources.lit == 0 and not is_instance_valid(h.shell._carried_light))
	else:
		h.check("dropped oil retained",r.state.contents,moved.state.contents)
	var probe := preload("res://tests/ph_visit_checks.gd").new()
	var pile: String = dropped.pile.id
	var target: Area3D = h.shell.interaction_targets.instances.get(pile)
	if target == null or not probe._activate(h,pile,target.global_position): return false
	await h.frames(2)
	inv.set_mode("use")
	await h.frames(2)
	var remote: Dictionary = inv.activate(inv._capture(moved,inv.context.remote))
	h.check("remote use refuses", "retrieve_before_use",remote.get("kind"))
	if not _ok() or not await h.dismiss_light_notice(): return false
	inv.close()
	await h.frames(2)
	if not await probe._take(h,pile,moved,"remove"): return false
	var restored := _read(id)
	h.check("retrieved same unit without reset",true,restored.custody == r.custody and restored.state == moved.state)
	return _ok()

func _rest(id: Dictionary) -> bool:
	for mode in ["loiter","timed"]:
		var before := _fuel(id)
		var stamp: int = c.calendar.query().timestamp
		var opened: Dictionary = h.shell.rest_view.open()
		h.check("ordinary rest opens "+mode,true,opened.ok)
		if not opened.ok: return false
		var started: Dictionary = c.rest.start(mode,"1")
		h.check("TIME "+mode+" starts",true,started.ok and started.kind == "started")
		if not _ok():
			h.observations.rest_failure = started
			return false
		for i in 30000:
			if not c.rest.active() or c.rest.projection().phase == "failed": break
			c.rest.advance(0.05,true)
		h.check(mode+" advances an hour",3600000,c.calendar.query().timestamp-stamp)
		h.check(mode+" does not burn",before,_fuel(id))
		h.shell.rest_view.close()
		if not _ok(): return false
	return true

func _corruption() -> bool:
	var hold: int = c.gates.acquire("lamp-check",scope,["simulation","input"])
	var captured: Dictionary = a.persistence.capture_native_checkpoint(c.provider,scope)
	c.gates.release(hold,"lamp-check")
	h.check("coherent owner checkpoint",true,captured.ok)
	if not captured.ok:
		h.observations.owner_rejection = captured.get("reason","")
		return false
	for fault in ["duplicate","overfill","volume","fraction","orphan","identity","provenance","other-light","condition"]:
		var payload: Dictionary = captured.payload.duplicate(true)
		var lamp: Dictionary = payload.possessions.filter(func(r): return r.state.resources.get("lit",0) == 1)[0]
		var bottle: Dictionary = payload.possessions.filter(func(r): return r.kind == "oil")[0]
		match fault:
			"duplicate": payload.possessions.append(lamp.duplicate(true))
			"overfill": lamp.state.resources.fuel = 101
			"volume": bottle.state.contents.volume = 26
			"fraction": lamp.state.resources.progress_ns = 1000000
			"orphan": lamp.custody.erase("container")
			"identity": lamp.id.category = "stack"
			"provenance": bottle.state.provenance = {"slice-kit":"foreign"}
			"other-light":
				var second: Dictionary = payload.possessions.filter(func(r): return r.kind == "light" and r.profile == "dfu-item-253")[0]
				second.state.resources.lit = 1
			"condition": lamp.condition = lamp.maximum_condition+1
		h.check("invalid portable state "+fault,false,a.persistence.validate_payload(payload).ok)
	return _ok()

func _writer() -> bool:
	var first: Dictionary = entries("dfu-item-248")[0].id
	var second: Dictionary = entries("dfu-item-248")[1].id
	var torch: Dictionary = entries("dfu-item-247")[0].id
	var bottle: Dictionary = entries("dfu-item-252")[0].id
	_toggle(torch)
	_advance(1000000000000)
	_toggle(second)
	_advance(2000000000000)
	_toggle(first)
	_advance(40000000001)
	if not await _round_trip(first): return false
	h.check("retrieved lamp stays out",true,a.light.active.is_empty())
	if not _toggle(first).ok: return false
	var result: Dictionary = a.use_item(owner,_pour(bottle,first))
	h.check("partial from stack",23,result.get("remaining"))
	if not result.ok or not await _round_trip(result.id): return false
	if not _rest(first): return false
	await h.frames(3)
	if not _corruption(): return false
	var candle: Dictionary = entries("dfu-item-253")[0]
	var dropped: Dictionary = c.world.piles.drop(owner,{"session":scope,"context":actor,"request":"leave-candle","id":candle.id,"quantity":1},candle.revision)
	h.check("abandoned ordinary candle",true,dropped.ok and _read(candle.id).custody != candle.custody)
	if not _ok(): return false
	if not await h._approach() or not await h._aim_door(): return false
	if not await h._cross("exit"): return false
	h.check("dormant candle survives departure",true,not _read(candle.id).is_empty())
	h.check("outside keeps active custody",true,a.light.active == a._id_key(first) and _read(result.id).state.contents.volume == 23)
	if not await h._walk_outside() or not await h._aim_door(): return false
	if not await h._cross("enter"): return false
	h.check("successful reentry retires abandoned candle",true,_read(candle.id).is_empty())
	h.check("PH return keeps active custody",true,a.light.active == a._id_key(first) and _read(result.id).state.contents.volume == 23 and _read(torch).is_empty())
	if not _ok(): return false
	var progress: Array = _fuel(first)
	_advance(19000000001-int(progress[1])*1000000-int(progress[2]))
	h.expected.portable = {"lit":first,"empty":second,"gone":torch,"partial":result.id,"full":bottle}
	return await h._save("reader")

func facts(core: RefCounted) -> Dictionary:
	var units := []
	for r: Dictionary in core.items.collections._records(core.interactions._context.inventory):
		if r.kind in ["oil","light"]:
			units.append([r.id,r.profile,r.revision,r.quantity,r.custody,r.condition,r.value,r.weight_nanokg,r.state])
	return {"active":core.items.light.active,"units":units,"clock":core.calendar.query().timestamp}

func check_reader(test, before: Dictionary, after: Dictionary) -> void:
	h = test
	_bind()
	h.observations.portable = after
	h.check("cold identity, state, active index and clock",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(before,after))
	if not _ok(): return
	var ids: Dictionary = h.expected.portable
	h.check("no replay or transient prompt",true,not h.shell.lantern_picker.active() and not inv.active() and h.outcomes.is_empty())
	if h.case_mode == "lights-mod":
		h.check("restored modded state",true,inv is Mods.Inventory and a.light.presentation().color == Mods.LOOSE and _read(ids.partial).state.contents.volume == 5 and _read(ids.empty).state.contents.volume == 0 and _fuel(ids.spent) == [0,0,0,0])
		var state := _fuel(ids.lit)
		_advance(5000000000-int(state[1])*1000000-int(state[2]))
		h.check("modded next boundary",[11,0,0,1],_fuel(ids.lit))
		return
	h.check("partial and full bottles",[23,25],[_read(ids.partial).state.contents.volume,_read(ids.full).state.contents.volume])
	h.check("spent torch and empty lantern",true,_read(ids.gone).is_empty() and _fuel(ids.empty) == [0,0,0,0])
	var burn := _fuel(ids.lit)
	h.check("restored active source",true,burn[0] > 0 and burn[3] == 1)
	var ns := 20000000000-int(burn[1])*1000000-int(burn[2])
	_advance(ns-1)
	h.check("cold next boundary minus one",burn[0],_fuel(ids.lit)[0])
	_advance(1)
	h.check("cold exact next boundary",[int(burn[0])-1,0,0,1],_fuel(ids.lit))
	h.check("saved remainder pours once",23,a.use_item(owner,_pour(ids.partial,ids.empty)).get("amount"))
	h.check("saved bottle retired",true,_read(ids.partial).is_empty())
	var dry: Node = c.placement.assembly
	var wet := WetPoint.new()
	wet.real = dry
	var previous := _fuel(ids.lit)
	c.placement.assembly = wet
	var checked: Dictionary = a.light.check_environment()
	c.placement.assembly = dry
	wet.free()
	previous[3] = 0
	h.check("controlled restore water recheck",true,checked.ok and a.light.active.is_empty() and _fuel(ids.lit) == previous)

func _modded() -> bool:
	var record: Dictionary = a.definition(Mods.LAMP).record
	var profile: Dictionary = record.value.special
	h.check("installed and loose leaf provenance",true,record.fields["special.color"].provider == "@loose" and record.fields["special.interval_ms"].provider == Mods.PACKAGE)
	h.check("resolved lamp",true,profile.color == Mods.LOOSE and profile.waterproof and profile.fuel == 12 and profile.interval_ms == 5000 and profile.warning == 4 and profile.refuel == Mods.BOTTLE)
	h.check("installed Inventory selected",true,inv is Mods.Inventory)
	h.check("real scrolling kit",true,entries(Mods.LAMP).size() == 9 and entries("other-lamp").size() == 1 and entries(Mods.BOTTLE).size() == 1 and entries("dfu-item-247").size() == 1)
	if not _ok(): return false
	var lamp: Dictionary = entries(Mods.LAMP)[0].id
	var second: Dictionary = entries(Mods.LAMP)[1].id
	var other: Dictionary = entries("other-lamp")[0].id
	var oil: Dictionary = entries(Mods.BOTTLE)[0].id
	var torch: Dictionary = entries("dfu-item-247")[0].id
	h.check("stacked physical units",true,_read(torch).quantity == 2 and _read(oil).quantity == 2 and _read(oil).state.contents.volume == 7)
	var hold: int = c.gates.acquire("mod-cap",scope,["simulation","input"])
	var capture: Dictionary = a.persistence.capture_native_checkpoint(c.provider,scope)
	c.gates.release(hold,"mod-cap")
	h.check("native custom stack preflight",true,capture.ok)
	if not capture.ok: return false
	var bad: Dictionary = capture.payload.duplicate(true)
	for unit: Dictionary in bad.possessions:
		if unit.id == oil: unit.quantity = 3
	h.check("over-cap oil cannot restore",false,a.persistence.validate_payload(bad).ok)
	var before := _load("custom")
	var lit := _toggle(torch)
	h.check("one stack unit lit",true,lit.ok and lit.id != torch and _read(torch).quantity == 1 and _fuel(torch) == [2,0,0,0] and _fuel(lit.id) == [2,0,0,1])
	if not _ok(): return false
	_advance(2000000000)
	h.check("spent custom torch retained",true,a.light.active.is_empty() and _fuel(lit.id) == [0,0,0,0] and _load("retained") == before)
	var dry: Node = c.placement.assembly
	var wet := WetPoint.new()
	wet.real = dry
	c.placement.assembly = wet
	var activated := _toggle(lamp)
	_advance(4999999999)
	h.check("waterproof light bypasses water",0,wet.samples)
	var dry_only := _toggle(torch)
	h.check("ordinary attempt samples once",1,wet.samples)
	c.placement.assembly = dry
	wet.free()
	h.check("waterproof source and failed ordinary switch",true,activated.ok and not dry_only.ok and _fuel(lamp) == [12,4999,999999,1])
	_advance(1)
	h.check("installed burn interval",[11,0,0,1],_fuel(lamp))
	var test := _pour(oil,other)
	h.check("incompatible oil refused","incompatible_oil",a.use_item(owner,test).get("kind"))
	h.check("incompatible unchanged",true,_read(oil).quantity == 2 and _fuel(other)[0] == 100)
	if not _ok(): return false
	_advance(5000000000)
	await h.frames(3)
	var node: OmniLight3D = h.shell._carried_light
	h.check("actual modded light",true,is_instance_valid(node) and node.light_color.is_equal_approx(Color(Mods.LOOSE)) and node.omni_range == 11 and is_equal_approx(node.light_energy,1.6))
	await _capture("loose-light")
	var providers: RefCounted = h.host.controller.providers
	h.check("installed locale switch",true,providers.presentation.switch_locale("fr"))
	await h.frames(2)
	if not _ok() or not await _open("use"): return false
	h.check("replacement Inventory drew stock callbacks",true,inv.paints > 0)
	if not await _pick(oil): return false
	var picker: Control = h.shell.lantern_picker
	h.check("replacement picker and translated controls",true,picker.surface is Mods.Picker and picker.accessibility_name == Mods.PROMPT and picker.surface.buttons.use.accessibility_name == "Remplir" and picker.surface.buttons.back.accessibility_name == "Retour")
	h.check("display only",true,picker.surface.last.rows.all(func(row): return row.size() == 2 and row.has_all(["text","font"])) and not picker.surface.last.has("target") and picker.take_assignment(picker._generation).is_empty())
	h.check("ten choices, bounded slots",[10,9], [picker._model.rows.size(),picker.surface.rows.size()])
	await _capture("translated-lanterns")
	var original := entries()
	var callback: Callable = picker._signals[picker.surface.rows[0]]
	_tap(KEY_END)
	callback.call()
	h.check("End and recycled control",true,picker.selected == 9 and picker.offset == 1 and picker.surface.thumb.visible and picker.surface.detail.text.contains("Huile incompatible"))
	await _capture("last-lantern")
	_click(picker.surface.buttons.back)
	await h.frames(2)
	h.check("Back returns to exact stack",true,not picker.active() and inv.selection.get("id") == oil and entries() == original)
	if not _ok() or not await _pick(oil): return false
	_tap(KEY_ENTER)
	await h.frames(2)
	h.check("translated partial receipt",true,inv.feedback.contains("+2.") and inv.feedback.contains("reste 5") and _fuel(lamp)[0] == 12)
	await _capture("translated-pour")
	if not _ok() or not await h.dismiss_light_notice(): return false
	var partial: Dictionary = entries(Mods.BOTTLE)[1].id
	inv.close()
	await h.frames(2)
	h.check("five units retained",5,_read(partial).state.contents.volume)
	_toggle(second)
	_advance(45000000000)
	h.check("installed warning",true,a.light.presentation().low and _fuel(second)[0] == 3)
	_advance(15000000000)
	_toggle(lamp)
	var empty: Dictionary = a.use_item(owner,_pour(oil,second))
	h.check("spent bottle retained",true,empty.ok and empty.retained and _read(oil).state.contents.volume == 0 and _fuel(second) == [7,0,0,0])
	h.check("cannot spend an empty bottle","empty_bottle",a.use_item(owner,_target(_read(oil))).get("kind"))
	h.check("no mass discarded",before,_load("modded"))
	if not _ok(): return false
	h.expected.portable = {"lit":lamp,"empty":oil,"partial":partial,"spent":lit.id}
	return await h._save("reader")

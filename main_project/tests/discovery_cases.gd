extends "res://tests/reading_inventory_cases.gd"
## Short PH fixture. DEV-014 supplies an accessible viewpoint over an actual
## stock pile. ITEM owns the transfer. B, Info, Use and J exercise stock UI.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Visit = preload("res://tests/ph_visit_checks.gd")
const Numbers = preload("res://scripts/save/bounded_json.gd")

static func opening(h, extra := 0) -> bool:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var d: RefCounted = w.discovery
	var scope: String = w._scope
	var state: Dictionary = w._state.knowledge
	if not h.result().ok: return false
	var count: int = d._exact.size()
	h.observations.initial_sites = count
	h.check("allocated character, original PH label and no invented note",true,state.has("discovery") and state.discovery.character == c.saves.current_character() and state.map_records.is_empty() and not state.label.is_empty() and d.exact(scope,w._state.location))
	h.check("classic discovery bits plus the independent opening",11200+extra,count)
	if not h.result().ok: return false
	var initial: Dictionary = c.items.definitions.point_query(Geo.DOMAIN,{"op":"initial-sites"})
	var graveyards := []
	for index: int in [11,91]:
		var id := "packs/classic#place-%05d" % index
		var row: Dictionary = c.items.definitions.query(Geo.DOMAIN,"packs/classic",id.get_slice("#",1))
		if not row.ok: return false
		var raw: Dictionary = row.record.value.data.raw
		graveyards.append([id,int(raw.type),raw.source_discovered,d.exact(scope,id)])
	h.observations.graveyards = graveyards
	h.check("separate type 12 table observations",true,graveyards[0].slice(1) == [12,false,false] and graveyards[1].slice(1) == [12,true,true])
	h.check("detached defaults match character at creation",true,initial.ok and initial.packages == state.discovery.defaults)
	initial.packages.clear()
	h.check("release of caller copy preserves defaults",false,state.discovery.defaults.is_empty())
	return h.result().ok

static func obtain(h) -> bool:
	var c: RefCounted = h.core
	var fixture := Visit.new()
	fixture.actor = c.player_actor
	fixture.inventory = c.interactions._context.inventory.duplicate(true)
	var chosen := {}
	for pile: Dictionary in c.world.treasure.records.values():
		for r: Dictionary in c.items.collections._records(pile.container):
			if r.kind == "map": chosen = {"pile":pile.id,"row":r}
	h.check("seeded stock treasure contains a map",true,not chosen.is_empty())
	if chosen.is_empty() or not await fixture._take(h,chosen.pile,chosen.row): return false
	h.expected.map_item = chosen.row.id.duplicate()
	var carried: Dictionary = c.items.inspect(c.gates.session,h.expected.map_item)
	h.check("same physical map carried",true,carried.ok and carried.record.custody.container == fixture.inventory and carried.record.state.contents.rule == "map-stock")
	return h.result().ok

static func rolls(c: RefCounted) -> int:
	return c.randomness.snapshot().sources["world-discovery"].logical_count

func _click(id: String) -> bool:
	var button: Button = _inv.buttons.get(id)
	var active := is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled
	_h.check("visible inventory target "+id,true,active)
	if not active: return false
	var pointer := InputEventMouseButton.new()
	pointer.position = button.get_global_transform_with_canvas()*(button.size/2)
	pointer.button_index = MOUSE_BUTTON_LEFT
	var deadline: int = button.get_meta("accept_pointer_after",0)
	if id == "notice/dismiss":
		pointer.position = button.get_global_transform_with_canvas()*Vector2(6,6)
		_h.check("click-anywhere guard present",true,deadline > 0 and button.button_mask == (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE))
		if not _h.result().ok: return false
	while Time.get_ticks_usec() < deadline: await _h.host.get_tree().process_frame
	var art: RefCounted = _h.host.controller.providers.creation_art
	var prior: int = art.click_submissions
	var info: bool = id.begins_with("item-carried-") and _inv.mode == "info"
	for down: bool in [true,false]:
		pointer.pressed = down
		_h.host.get_viewport().push_input(pointer,true)
		_h.shell.deliver_input()
	await _frames()
	if id.begins_with("item-carried-") or id == "notice/dismiss":
		_h.check("one Info cue, silent Use and dismissal "+id,prior+int(info),art.click_submissions)
	if id == "notice/dismiss": _h.check("message closed by outside click",true,_inv.feedback.is_empty())
	return _h.result().ok

func use_map(h, expected := "") -> bool:
	_host = weakref(h)
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var scope: String = w._scope
	var before := rolls(c)
	var prior: int = w.discovery._exact.size()
	var item: Dictionary = c.items.inspect(scope,h.expected.map_item)
	h.check("ready unknown map and public region",true,item.ok and w._state.knowledge.map_records.is_empty() and w.map_region(scope).ok)
	if not h.result().ok: return false
	var registry: RefCounted = c.items.definitions
	var region: String = w.map_region(scope).region
	var first := Time.get_ticks_usec()
	var sites: Array = registry.point_query(Geo.DOMAIN,{"op":"map-sites","region":region}).sites
	var rule: Dictionary = registry.query(Data.DOMAIN,"catalog","map-stock").record.value
	var pool: Array = w.discovery.candidates(scope,sites,rule)
	h.observations.candidate_us = Time.get_ticks_usec()-first
	h.observations.current_pool = [region,sites.size(),pool.size(),Hash.digest_plain(pool)]
	h.check("eligible authorized targets only",true,not pool.is_empty() and (expected.is_empty() or pool == [expected]))
	if not h.result().ok: return false
	await _press(KEY_B)
	h.check("B opens real Inventory",true,_inv.active())
	if not _inv.active() or not await _click("filter-misc") or not await _click("mode-info"): return false
	var button := _key(item.record)
	if not await _click(button): return false
	h.check("Info never rolls or reveals",true,_inv.mode == "info" and not _inv.feedback.is_empty() and before == rolls(c) and w.discovery._exact.size() == prior and w._state.knowledge.map_records.is_empty())
	if not await _click("notice/dismiss") or not await _click("mode-use"): return false
	var start := Time.get_ticks_usec()
	if not await _click(button): return false
	h.observations.use_including_frames_us = Time.get_ticks_usec()-start
	h.observations.feedback = _inv.feedback
	h.check("one note and one spent physical map",true,w._state.knowledge.map_records.size() == 1 and not c.items.inspect(scope,item.record.id).ok and not w.readables.busy())
	if not h.result().ok: return false
	var mark: Dictionary = w._state.knowledge.map_records.front()
	if rule.fixed.is_empty():
		# The first independent zero-seed word clears rejection for this stock pool.
		h.check("exact uniform stock draw",pool[4044494757 % pool.size()],mark.site.local)
	h.expected.mark = mark.duplicate(true)
	var view: Dictionary = w.discovery.site(scope,mark.site.local)
	h.observations.revealed = view
	h.check("exact destination and matching localized notice",true,view.precision == "exact" and view.region == region and view.site.local in pool and view.name == mark.name and _inv.feedback.contains(view.name) and mark.note.contains(view.name))
	h.check("only one grant and specified draws",[prior+1,before+int(rule.fixed.is_empty())],[w.discovery._exact.size(),rolls(c)])
	if h.rendered: await h.capture(h.host,"discovery-map")
	if not await _click("notice/dismiss"): return false
	if not await _click("exit"): return false
	h.check("inventory released input",true,not _inv.active())
	if not h.result().ok: return false
	return await notebook(h)

func notebook(h) -> bool:
	_host = weakref(h)
	var w: RefCounted = h.core.world
	var count := rolls(h.core)
	var before := Hash.digest_plain(w._state.knowledge)
	await _press(KEY_J)
	var reader: Control = h.core.quests.journal.view
	if h.stage=="area-map" and h.case_mode=="discovery-stock":
		h.check("same personal note after native reload",true,is_instance_valid(reader) and reader.current() and reader.keys.size()==2 and reader.anchor()==["notebook",1,"note"] and reader._record.text=="[map] .*?" and reader.buttons.edit.visible and not reader.buttons.map.visible)
		if not h.result().ok: return false
		await _press(KEY_DOWN)
	h.check("J shows original entry exactly once",true,is_instance_valid(reader) and reader.current() and reader.keys.filter(func(key): return key[2]=="map").size()==1 and reader._record.text == h.expected.mark.note and not reader.buttons.edit.visible)
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"discovery-notebook")
	var journal: RefCounted = h.core.quests.journal
	if h.stage=="discovery-stock":
		await _press(KEY_A)
		reader._field.text = "[map] .*?"
		await _press(KEY_ENTER)
		h.check("literal personal text beside read-only map",true,reader.keys.size()==2 and reader._record.text=="[map] .*?" and reader.buttons.edit.visible and not reader.buttons.map.visible)
		await _press(KEY_DOWN)
		h.check("original annotation unchanged",true,reader._record.text==h.expected.mark.note and not reader.buttons.delete.visible)
		if not h.result().ok: return false
	var grant: Dictionary = journal.map_request(reader.anchor())
	var maps: RefCounted = load("res://tests/map_cases.gd").new()
	if grant.has("site") and w.discovery.exact(reader.scope,grant.site):
		if w.outdoors() or h.indoor_map=="installed":
			await _press(KEY_M)
			var map: Control = h.shell.place_map
			if h.indoor_map=="installed":
				h.check("failed journal view offers recovery before preview",true,map.active() and map.dialog.kind=="repair" and map._pending_link_preview and h.core.travel._draft.is_empty())
				if not h.result().ok: return false
				await _press(KEY_ENTER)
			h.check("earned annotation opens original site",true,map.active() and not map._pending_link_preview and map.destinations.preview().get("site")==h.expected.mark.site.local)
			if not h.result().ok: return false
			if not w.outdoors() and not await load("res://tests/fast_travel_cases.gd").new().indoor_preview(h): return false
			await _press(KEY_ESCAPE)
			await _press(KEY_M)
		else:
			var wording: String = maps.INDOORS if h.indoor_map=="" else h.map_factory.TRANSLATED
			if not await maps.denied_link(h,reader,"notebook-indoor",wording,h.stage=="area-map"): return false
			if h.stage=="discovery-stock":
				await h.host.get_tree().create_timer(2.2,true,false,true).timeout
				h.check("journal line expires in paused play",false,is_instance_valid(reader._map_notice))
				if not await maps.denied_link(h,reader,"notebook-repeat"): return false
		h.check("read-only return",true,reader.current() and reader.buttons.map.visible and not reader.buttons.edit.visible and not reader.buttons.delete.visible)
	else: h.check("unavailable annotation stays readable",true,reader._notice!="")
	await _press(KEY_ESCAPE)
	h.check("no replay or retired annotation",true,not is_instance_valid(reader) and not h.core.provider.authorizes_map_link(grant))
	h.check("dismissal preserves state and RNG",true,h.shell.windows.top().is_empty() and Hash.digest_plain(w._state.knowledge) == before and count == rolls(h.core))
	return h.result().ok

static func snapshot(h) -> Dictionary:
	var w: RefCounted = h.core.world
	var state: Dictionary = h.core.automap.memory.state
	return {"knowledge":Hash.digest_plain(Numbers.normalize(w._state.knowledge.duplicate(true))),"exact":w.discovery._exact.size(),
		"order":state.recency.duplicate(),"visit":state.active.duplicate(),"maps":Hash.digest_plain(state),
		"map_carried":h.core.items.inspect(w._scope,h.expected.map_item).ok}

static func first_ready(h) -> void:
	var observed := snapshot(h)
	h.observations.discovery_ready = observed
	h.check("first ready discoveries, visit, order and custody",true,observed == h.expected.discovered)
	h.check("load never reissues a draw or opens a reader",true,rolls(h.core) == 0 and not is_instance_valid(h.core.world.readables._view) and h.core.world.readables.busy() == false)
	if h.expected.has("mark"):
		var w: RefCounted = h.core.world
		var view: Dictionary = w.discovery.site(w._scope,h.expected.mark.site.local)
		h.check("same exact identity before first input",true,view.get("precision") == "exact" and view.site == h.expected.mark.site and not observed.map_carried)
		h.check("no replayed popup",true,h.shell.gameplay_hud.notices.rows().all(func(line): return not line.contains(h.expected.mark.name)))

func stock(h) -> void:
	if not await load("res://tests/map_cases.gd").new().dungeon(h): return
	if not opening(h) or not await obtain(h): return
	if not await use_map(h): return
	h.expected.discovered = snapshot(h)
	h.check("stock map saved from ordinary play",true,await h._save("reader"))

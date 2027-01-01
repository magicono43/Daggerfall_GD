extends "res://tests/special_loot_visit.gd"
## Same eight assigned ground piles in each mode. Only their rare draws,
## the remote eye origin and Identify chance are controlled.
const Binding = preload("res://scripts/input/binding_configuration.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const PowerCases = preload("res://tests/enchanted_inventory_cases.gd")
var mods := preload("res://tests/quick_use_mods.gd").new()
var scope := ""
var ids := {}
var selected_pile := {}
var q: Control
var c: RefCounted
var h: RefCounted
var samples := []

func install_course(test) -> bool:
	var ok := install(test.host.controller.mods,test.case_mode) and mods.install(test)
	test.check("quick-use package intake",true,ok)
	return ok

func _sample(row: Dictionary) -> void:
	if samples.size() < 32: samples.append(row)

func _ok() -> bool:
	return h.checks.all(func(row): return row.expected == row.actual)

func _record(id: Dictionary) -> Dictionary:
	return c.items.inspect(scope,id).get("record",{})

func _tap(code: Key) -> void:
	h.key(code,true)
	h.key(code,false)

func _open() -> bool:
	_tap(KEY_G)
	await h.frames(3)
	h.check("physical G opens dedicated layer",true,q.active() and q.visible and h.shell.windows.top().window == "magic_item")
	return q.active() and q.visible

func _mouse(point: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT, twice := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	event.double_click = twice
	h.host.get_viewport().push_input(event,true)

func _click(control: Control, twice := false) -> void:
	var point := control.get_global_rect().get_center()
	_mouse(point,true,MOUSE_BUTTON_LEFT,twice)
	_mouse(point,false)

func _take_id(id: Dictionary) -> bool:
	return await _take(h,selected_pile.id,_record(id))

func _index(id: Dictionary) -> int:
	for i in q._model.rows.size():
		if q._model.rows[i].target.id == id: return i
	return -1

func _highlight(id: Dictionary) -> bool:
	var index := _index(id)
	h.check("exact unit offered "+id.number,true,index >= 0)
	if index < 0: return false
	_tap(KEY_HOME)
	for i in index: _tap(KEY_DOWN)
	h.check("navigation resolves exact typed ID",index,q.selected)
	return index == q.selected

func _setup() -> bool:
	var binding: Dictionary = c.interactions.player_inventory_context(scope,actor)
	h.check("real player custody and publication",true,binding.ok and c.items.definitions.preparation_gate().get("kind") == "locked")
	if not binding.ok: return false
	inventory = binding.context.inventory
	var piles: Array = c.world.treasure.records.values()
	h.check("eight current PH piles",8,piles.size())
	if piles.size() != 8: return false
	selected_pile = piles[0]
	ids.doses = []
	ids.spares = []
	ids.drugs = []
	for r: Dictionary in c.items.collections._records(selected_pile.container):
		if r.state.enchanted:
			if r.state.provenance.enchantment == "regular-014" and ids.has("regular-014"): ids.spares.append(r.id)
			else: ids[r.state.provenance.enchantment] = r.id
		elif r.kind == "drug": ids.drugs.append(r.id)
		elif r.profile == BASES.dose: ids.doses.append(r.id)
		elif r.profile == "potion-221117": ids.ward = r.id
		elif r.profile in [BASES.candle,BASES.recipe,BASES.book,BASES.map,BASES.plant]: ids[r.kind] = r.id
	h.observations.quick_ids = ids
	if h.stage=="quick-loose":
		var pile: Array = c.items.collections._records(selected_pile.container)
		var traps := pile.filter(func(r): return r.state.provenance.has("contained-soul"))
		h.check("weighted and explicit trap generation",true,traps.size()==2 and traps.any(func(r): return r.value==55000 and r.state.provenance["contained-soul"]=="25") and traps.any(func(r): return r.state.provenance["contained-soul"] in ["1","10"]))
		h.check("no capture or disclosure on generation",true,c.items.utility._stored.is_empty() and traps.all(func(r): return not r.state.knowledge.soul))
		h.check("retained quantity and payload",true,pile.any(func(r): return r.profile in ["potion-239524","potion-4975678"] and r.quantity==3 and r.state.contents.has("payload")) and pile.any(func(r): return r.profile=="dfu-item-009" and r.quantity==5))
		ids.generated = traps.map(func(r): return r.id)
	h.check("exact rare powers, plain fixtures and ward",true,ids.has_all(forced.keys()+["ward","religious","recipe","book","map","ingredient"]))
	h.check("seven distinct stamina doses",7,ids.doses.size())
	h.check("distinct extra wands for growth",6,ids.spares.size())
	var art: RefCounted = h.host.controller.providers.spellbook_art
	var frame: Dictionary = art.resolve("quick-use.frame")
	var thumb: Dictionary = art.resolve("quick-use.thumb")
	h.check("PICK00I0 and thumb resources",true,frame.ok and thumb.ok and frame.pixel_size == Vector2i(200,128) and thumb.pixel_size == Vector2i(5,3))
	h.observations.quick_art = [frame.get("pixel_hash"),thumb.get("pixel_hash")]
	var profile: Dictionary = c.items.definitions.query("ui.quick-use","profiles","default")
	var costs: Dictionary = c.items.definitions.timings
	h.observations.preparation = {"intake":costs.intake_usec,"total":costs.prepare_usec,"layout":costs.validators["ui.quick-use"],"loot":costs.validators["item.loot"]}
	h.check("quick-use layout and stable action",true,profile.ok and h.shell.action_input.bindings.resolve("key",KEY_G,0,[]) == "magic_item")
	return _ok()

func _empty(wording := "You have no usable magic item") -> bool:
	var hud: Control = h.shell.gameplay_hud
	var art: RefCounted = h.host.controller.providers.spellbook_art
	var count: int = hud.submitted
	var clicks: int = art.submissions.confirm
	var held: Dictionary = c.gates._holds.duplicate(true)
	var mouse := Input.mouse_mode
	var focus := q.get_viewport().gui_get_focus_owner()
	var generation: int = h.shell.windows.context_generation
	var config: Dictionary = h.host.controller.providers.view_composition.configuration
	var style: String = config.hud_style
	for i in 2:
		if i == 1: config.hud_style = "labeled"
		h.key(KEY_G,true)
		await h.frames(3)
		h.key(KEY_G,true)
		h.key(KEY_G,false)
		await h.frames(2)
		h.check("empty stays in gameplay",true,not q.active() and not q.visible and q.surface == null and q._down.is_empty() and not q.is_processing() and generation == h.shell.windows.context_generation and h.shell.windows.top().is_empty())
		h.check("empty preserves holds, focus and capture",true,c.gates._holds == held and c.gates.simulation() and c.gates.gameplay_input() and q.get_viewport().gui_get_focus_owner() == focus and Input.mouse_mode == mouse)
		h.check("once per fresh press without click",true,hud.submitted == count+i+1 and art.submissions.confirm == clicks)
		var rows: Array = [hud.notices.current]+hud.notices.queued
		h.check("localized routine notice in "+config.hud_style,true,hud.visible and rows.any(func(n): return n.get("key")=="quick-use.empty" and n.text==wording and n.channel=="routine") and hud._last_packet.get("minimal") == (config.hud_style=="minimal"))
		if i==0 and h.rendered: await h.capture(h.host,"quick-empty")
	config.hud_style = style
	return _ok()

func _empty_window() -> bool:
	h.key(KEY_G,true)
	await h.frames(3)
	h.check("held opening edge presents empty state",true,q.active() and q.visible)
	if not q.active(): return false
	h.check("empty localized with Back focus",true,q.selected == -1 and q.surface.detail.text == mods.EMPTY and q.surface.buttons.back.has_focus() and q.surface.buttons.use.disabled)
	h.check("input and simulation held",true,not c.gates.gameplay_input() and not c.gates.simulation())
	h.key(KEY_G,true)
	h.key(KEY_G,false)
	h.check("repeat and original release do not close",true,q.active())
	if h.rendered: await h.capture(h.host,"quick-empty")
	h.key(KEY_G,true)
	h.check("toggle defers until release",true,q.active())
	h.key(KEY_G,false)
	await h.frames(2)
	h.check("fresh toggle closes once",true,not q.active() and c.gates.gameplay_input() and c.gates.simulation())
	return _ok()

func _page_cost() -> void:
	if h.stage != "quick-play": return
	var point: Vector2 = q.surface.rows[0].get_global_rect().get_center()
	var reads := samples.size()
	var timings := []
	for i in 6:
		var start := Time.get_ticks_usec()
		_mouse(point,true,MOUSE_BUTTON_WHEEL_DOWN if i%2 == 0 else MOUSE_BUTTON_WHEEL_UP)
		timings.append(Time.get_ticks_usec()-start)
		h.check("wheel one row or bounded",mini(q._model.rows.size()-1,1) if i%2 == 0 else 0,q.offset)
	await h.frames(4)
	h.observations["wheel_us_"+str(q._model.rows.size())] = timings
	h.check("wheel and idle reuse page",true,reads == samples.size() and q.surface.rows.size()==9)

func _short() -> bool:
	var id: Dictionary = ids.doses[0]
	if not await _take_id(id) or not await _open(): return false
	h.check("only retrieved item offered",1,q._model.rows.size())
	if q._model.rows.size() != 1: return false
	var row: Dictionary = q._model.rows[0]
	var name: String = c.items.utility.disclosure(_record(id)).name
	h.check("known dose and no payload",true,row.name == name and name == "Potion of Stamina" and _record(id).state.knowledge.identity and not JSON.stringify(q._visible_page).contains("221871"))
	if h.rendered: await h.capture(h.host,"quick-stamina")
	await _page_cost()
	q.refresh()
	var reads := samples.size()
	var control: Button = q.surface.rows[0]
	await h.frames(4)
	h.check("open idle retains row controls without scans",true,reads == samples.size() and control == q.surface.rows[0])
	var art: RefCounted = h.host.controller.providers.spellbook_art
	var clicks: int = art.submissions.confirm
	var late: Callable = q._signals[control]
	var submitted: int = h.shell.gameplay_hud.submitted
	_tap(KEY_TAB)
	_tap(KEY_RIGHT)
	_tap(KEY_ENTER)
	h.check("no implicit choice or hidden focus",true,q.active() and q.selected==-1 and control.has_focus() and not q.surface.thumb.visible and art.submissions.confirm==clicks)
	if not _ok(): return false
	_click(control)
	h.check("one click only selects",true,q.active() and q.selected==0 and _record(id).quantity == 1 and art.submissions.confirm==clicks)
	_click(q.surface.buttons.back)
	_click(q.surface.buttons.use)
	h.check("hidden controls inert",true,q.active() and not q.surface.buttons.back.visible and not q.surface.buttons.use.visible and not q.surface.detail.is_visible_in_tree() and art.submissions.confirm==clicks)
	if not _ok(): return false
	_click(control)
	_click(control,true)
	h.check("confirmation returns to gameplay",true,not q.active() and c.gates.gameplay_input())
	late.call()
	h.check("one exact drink despite late callback",true,_record(id).is_empty() and _record(ids.doses[1]).quantity == 1 and art.submissions.confirm == clicks+1)
	h.check("committed drink sound submitted separately",1,h.shell.local_audio.voices.keys().filter(func(k): return k.begins_with("inventory-use-quick-")).size())
	await h.frames(4)
	h.check("no last-drink empty notice",submitted,h.shell.gameplay_hud.submitted)
	h.check("closed idle releases rows, holds and callbacks",true,samples.size() == reads and q._model.is_empty() and q._signals.is_empty() and not q.is_processing() and not c.casting.readied(actor))
	return _ok()

func play(test) -> bool:
	h = test
	c = h.core
	q = h.shell.quick_use
	actor = c.player_actor
	scope = c.gates.session
	if not _setup(): return false
	q.sample = _sample
	h.observations.quick_samples = samples
	var success := await _course()
	if q.active(): q.close()
	q.sample = Callable()
	h = null
	return success

func _course() -> bool:
	if h.stage == "quick-smoke": return await _empty() and await _compare_drinks() and await _boundaries()
	if h.stage == "quick-writer": return await _writer()
	if h.stage == "quick-bolt":
		if not await _take_id(ids["regular-013"]): return false
		return await _bolt(true)
	if h.stage in ["quick-actions","quick-window"]: return await _options()
	if h.stage in ["quick-strict","quick-loose","quick-views"]: return await _overrides()
	return await _navigation()

func _compare_drinks() -> bool:
	var outcomes := []
	var record := func(event: Dictionary): outcomes.append([event.effect,event.requested,event.actual])
	var first: Dictionary = _record(ids.doses[0])
	var next: Dictionary = _record(ids.doses[1])
	h.check("Equivalent saved Stamina doses",first.state.contents,next.state.contents)
	c.health_effects.applied.connect(record)
	var quick := await _short()
	c.health_effects.applied.disconnect(record)
	if not quick or not await _take_id(next.id): return false
	var cues: int = h.shell.local_audio.submissions
	c.health_effects.applied.connect(record)
	var pack := await _inventory(next.id)
	c.health_effects.applied.disconnect(record)
	h.observations.drinks = outcomes
	h.check("Inventory and G resolve one equal component each",true,outcomes.size()==2 and outcomes[0]==outcomes[1])
	h.check("Inventory spends only its own dose with 349",true,pack.ok and pack.cue==349 and h.shell.local_audio.submissions==cues+1 and _record(next.id).is_empty())
	h.shell.inventory_view.close()
	await h.frames(3)
	return _ok()

# Simulate delivery of an earlier host confirmation after its opening changed.
func _late_use() -> Callable:
	if q.surface.buttons.use.visible: return q._signals[q.surface.buttons.use]
	return q._submit.bind("use",-1,q._generation)

func _boundaries() -> bool:
	var editor := LineEdit.new()
	h.host.add_child(editor)
	editor.grab_focus()
	_tap(KEY_G)
	await h.frames(2)
	h.check("text capture leaves G with editor",true,not q.active() and editor.has_focus())
	editor.release_focus()
	editor.queue_free()
	var id: Dictionary = ids["regular-014"]
	if not _ok() or not await _take_id(id) or not await _disconnect() or not await _open(): return false
	_tap(KEY_DOWN)
	var old: Callable = _late_use()
	var access: Dictionary = c.interactions.player_inventory_context(scope,actor)
	var cost: int = _record(id).condition
	var rebound: Dictionary = h.shell.bind_inventory(access.requester.get_ref(),access.context)
	old.call()
	await h.frames(3)
	h.check("same requester rebind retires old selection callback",true,rebound.ok and q.active() and not c.casting.readied(actor) and cost == _record(id).condition and q._model.binding == c.interactions.player_inventory_binding())
	if not _ok(): return false
	var pending_close: Callable = _late_use()
	h.key(KEY_G,true)
	pending_close.call()
	h.check("Use cannot race deferred dismissal",true,q.active() and not c.casting.readied(actor))
	h.key(KEY_G,false)
	await h.frames(2)
	if not _ok() or not await _open(): return false
	_tap(KEY_HOME)
	var retired: Callable = _late_use()
	h.shell.request("return")
	await h.wait_entry()
	h.confirm_discard()
	await h.wait_entry()
	h.shell.render()
	retired.call()
	h.check("retired scope clears picker and callback",true,c.snapshot().session.is_empty() and q.layer.is_empty() and q._model.is_empty() and q._signals.is_empty() and not q.visible)
	return _ok()

func _disconnect() -> bool:
	var input: RefCounted = h.shell.action_input
	var config := Binding.defaults()
	config.actions.magic_item.controller[0] = {"kind":"button","code":JOY_BUTTON_LEFT_SHOULDER}
	h.shell.controller_connection_changed(7,true)
	h.check("controller disconnect setup",true,input.select_controller(7) and input.configure(config))
	if not _ok(): return false
	_joy(JOY_BUTTON_LEFT_SHOULDER,true)
	await h.frames(3)
	_joy(JOY_BUTTON_LEFT_SHOULDER,false)
	if not q.active(): return false
	_joy(JOY_BUTTON_A,true)
	_joy(JOY_BUTTON_A,false)
	h.check("Confirm without selection does nothing",true,q.active() and q.selected==-1)
	if not _ok(): return false
	_joy(JOY_BUTTON_DPAD_DOWN,true)
	_joy(JOY_BUTTON_DPAD_DOWN,false)
	h.check("D-pad reaches first",0,q.selected)
	if not _ok(): return false
	var selected: Dictionary = q._model.rows[q.selected].target
	var stale: Callable = _late_use()
	h.shell.controller_connection_changed(7,false)
	await h.frames(4)
	var resume: Button = h.button("Continue with Keyboard / Mouse")
	h.check("real disconnect prompt covers G",true,input.disconnect_pending() and q.active() and not q.visible and is_instance_valid(resume) and resume.is_visible_in_tree())
	if not _ok(): return false
	_click(resume)
	await h.frames(3)
	stale.call()
	h.check("keyboard continuation returns to same selection behind a fresh fence",true,q.active() and q.visible and q._model.rows[q.selected].target == selected and not c.casting.readied(actor) and not input.disconnect_pending() and not c.gates.gameplay_input())
	if not _ok(): return false
	_tap(KEY_ESCAPE)
	await h.frames(2)
	return input.configure(Binding.defaults()) and not q.active()

func _take_set() -> bool:
	for id in [ids["regular-014"],ids["regular-013"],ids["regular-030"],ids.ward,ids.doses[0],ids.doses[1],ids.spares[0]]:
		if not await _take_id(id): return false
	if h.stage in ["quick-writer","quick-loose"]:
		var begin := samples.size()
		if not await _open(): return false
		q.refresh()
		h.check("six eligible units under identical added load",6,q._model.rows.size())
		h.observations.six = samples.slice(begin)
		_tap(KEY_ESCAPE)
		await h.frames(3)
	return true

func _restricted_source() -> bool:
	var eye: Vector3 = h.shell.view.committed_eye
	var facing: Dictionary = h.shell.view.capture_facing(scope)
	var body: Area3D = h.shell.interaction_targets.instances[selected_pile.id]
	if not _activate(h,selected_pile.id,body.global_position,{},"",true): return false
	var inv: RefCounted = h.shell.inventory_view
	h.shell.render()
	inv.set_mode("use")
	var original := _record(ids.doses[0])
	var result: Dictionary = inv.activate(inv._capture(original,inv.context.remote))
	h.check("installed policy disables drinking from ordinary loot",true,result.kind=="retrieve_before_use" and original==_record(original.id))
	inv.dismiss_feedback()
	inv.close()
	h.shell.view.place_origin(eye)
	h.shell.view.place_facing(scope,facing)
	await h.frames(3)
	return _ok()

func _strict() -> bool:
	var binding: Dictionary = c.interactions.player_inventory_context(scope,actor)
	var owner: Object = binding.requester.get_ref()
	var wand: Dictionary = ids["regular-014"]
	if not await _open() or not _highlight(ids.doses[0]): return false
	h.check("usable hidden dose masked in G",true,q._detail().contains("Potion of Unknown Powers") and not q._detail().contains("Trial"))
	var art: RefCounted = h.host.controller.providers.inventory_art
	var icon: Dictionary = art.item_icon(_record(ids.doses[0]))
	h.check("hidden doses share neutral art",true,icon.ok and icon.record==11 and icon.texture==art.item_icon(_record(ids.ward)).texture)
	h.check("installed policy hides unknown ward and powers",true,q._model.rows.size() == 1 and _index(ids.ward) < 0 and _index(ids.doses[0]) >= 0)
	_tap(KEY_ESCAPE)
	await h.frames(2)
	var ward := _record(ids.ward)
	var refusal := await _inventory(ids.ward)
	h.check("unknown dose remains intact",true,refusal.get("kind")=="unidentified" and _record(ids.ward)==ward)
	h.shell.inventory_view.dismiss_feedback()
	h.shell.inventory_view.close()
	await h.frames(3)
	for key: String in mods.IDS:
		var before := _record(ids[key])
		var target := {"session":scope,"actor":actor,"context":actor,"inventory":inventory,"id":before.id,"item_revision":before.revision}
		var result: Dictionary = c.items.use_item(owner,target,"enchantment")
		h.check("strict direct activation refused "+key,true,result.get("kind") == "unsupported_use" and before == _record(before.id) and not c.casting.readied(actor))
		if key != "regular-030":
			h.check("strict implicit activation refused "+key,"unsupported_use",c.items.use_item(owner,target).get("kind"))
		else:
			target.use_action = "enchantment"
			h.check("implicit argument preserves explicit candle power","unsupported_use",c.items.use_item(owner,target).get("kind"))
			h.check("conflicting argument never lights candle",true,c.items.use_item(owner,target,"light").get("kind") == "unsupported_use" and _record(before.id) == before)
	if not _ok(): return false
	var old := _record(wand)
	var attempt := await _inventory(wand)
	var inv: RefCounted = h.shell.inventory_view
	h.check("installed requirement blocks Inventory without cost or secret",true,attempt.get("kind") == "unsupported_use" and inv.active() and not inv.feedback.is_empty() and not inv.feedback.contains("Light") and _record(wand) == old)
	if not _ok(): return false
	inv.dismiss_feedback()
	inv.close()
	await h.frames(3)
	if not await _candle(true) or not await _identify(): return false
	if not await _open() or not _highlight(wand): return false
	h.check("only identified wand and ward become eligible",true,q._model.rows.size() == 3 and _index(ids.ward) >= 0 and _index(ids.spares[0]) == -1 and q._detail().contains("Light"))
	_tap(KEY_ENTER)
	await _settle()
	h.check("identified power succeeds under stricter rule",true,_record(wand).condition == old.condition-10 and c.timed_effects._states[actor].values().any(func(r): return r.effect == "light"))
	var known := await _inventory(wand)
	if not known.ok: return false
	await _settle()
	h.check("Inventory uses same identified unit",old.condition-20,_record(wand).condition)
	if not await _open() or not _highlight(ids.ward): return false
	h.check("paid identification reveals installed name","Trial Ward",q._model.rows[_index(ids.ward)].name)
	_tap(KEY_ENTER)
	await h.frames(3)
	h.check("identified strict ward consumed",true,_record(ids.ward).is_empty() and c.timed_effects.elemental_chance(actor,"poison")>0)
	var hidden := await _inventory(ids.doses[0])
	var left := _record(ids.doses[0])
	h.check("carried hidden dose usable without discovery",true,hidden.ok and left.quantity==1 and not left.state.knowledge.identity and inv._name(left)=="Potion of Unknown Powers")
	inv.close()
	return _ok()

func _options() -> bool:
	var actions: bool = h.stage=="quick-actions"
	var record: Dictionary = c.items.definitions.query("ui.quick-use","profiles","default").record
	h.check("profile option winners",true,record.value.show_actions==actions and record.fields.show_actions.provider==(mods.PACKAGE if actions else "@loose") and record.value.get("empty_window",false)==(not actions))
	if not _ok() or not h.host.controller.providers.presentation.switch_locale("fr"): return false
	if actions:
		if not await _empty(mods.EMPTY): return false
	elif not await _empty_window(): return false
	var id: Dictionary = ids.doses[0]
	if not await _take_id(id) or not await _open(): return false
	var view: Control = q.surface
	var row: Button = view.rows[0]
	h.check("package dose starts known",true,_record(id).state.knowledge.identity)
	h.check("full translated accessible name",mods.LONG_NAME,row.accessibility_name)
	h.check("long row clipped",true,row.clip_contents and row.get_node("Ink").clip_text)
	h.check("independent populated layout",true,q.selected==(0 if actions else -1) and view.buttons.use.visible==actions and view.buttons.back.visible==actions and view.detail.is_visible_in_tree()==actions)
	if not _ok(): return false
	if h.rendered: await h.capture(h.host,"quick-fr-long")
	if actions:
		h.check("quantity and tooltip",true,view.detail.text.contains("Quantity 1") and row.tooltip_text==mods.LONG_NAME)
		_tap(KEY_TAB)
		h.check("reachable Use",true,view.buttons.use.has_focus())
		_click(view.buttons.use)
	else:
		_tap(KEY_ENTER)
		h.check("plain has no default action",true,q.active() and q.selected==-1 and row.tooltip_text.is_empty())
		_tap(KEY_DOWN)
		_tap(KEY_ENTER)
	await h.frames(3)
	h.check("one dose using selected mode",true,not q.active() and _record(id).is_empty())
	return _ok()

func _overrides() -> bool:
	var loose: bool = h.stage in ["quick-loose","quick-views"]
	var providers: RefCounted = h.host.controller.providers
	for id: String in mods.IDS:
		var row: Dictionary = c.items.definitions.query("item.loot","catalog",id).record
		h.check("winner "+id,true,row.fields.require_identification.provider == ("@loose" if loose else mods.PACKAGE) and row.value.require_identification == (not loose))
	if not _ok(): return false
	if loose:
		h.check("real installed translation switch",true,providers.presentation.switch_locale("fr"))
		if not _ok() or not await _open(): return false
		h.check("translated empty state accessible",true,q.surface.detail.text.begins_with("Vous ne portez") and q.surface.detail.tooltip_text == q.surface.detail.text and q.surface.buttons.back.accessibility_name == mods.BACK)
		if h.rendered: await h.capture(h.host,"quick-fr-empty")
		_tap(KEY_ESCAPE)
		await h.frames(3)
	if not loose and not await _restricted_source(): return false
	if not await _take_set(): return false
	if not loose: return await _strict()
	var id: Dictionary = ids["regular-014"]
	if not await _open(): return false
	var labels: Array = q._model.rows.map(func(r): return r.name)
	var sorted := labels.duplicate()
	sorted.sort_custom(func(a,b): return a.naturalnocasecmp_to(b) < 0)
	h.observations.mod_page = labels
	h.check("sort disclosed text only",true,labels == sorted and labels.size() == 6 and labels.count("Wand") == 3)
	h.check("translated package view, layout, controls",true,mods.latest.get_ref() == q.surface and q.surface.name == "TrialView" and q.surface.buttons.use.position == Vector2(83,114) and q.surface.buttons.use.accessibility_name == mods.USE and q.surface.palette.selected == Color("602090"))
	var art: RefCounted = providers.spellbook_art
	h.check("both options and independent thumb reach view",true,q.selected==0 and q.surface.buttons.use.visible and q.surface.detail.is_visible_in_tree() and art.resolve("quick-use.thumb").resolution!="baseline" and q.surface.thumb.texture==art.resolve("quick-use.thumb").texture)
	h.check("actual panel and click replaced",true,art.resolve("quick-use.frame").resolution != "baseline" and art.media.resolve("quick-use.confirm","audio").get("resolution") != "baseline")
	if not _ok() or not _highlight(id): return false
	var page: Dictionary = mods.latest.get_ref().last
	h.check("bounded disclosure-safe page",true,page.rows.size() == 6 and page.detail.text.begins_with("Wand") and ["target","enchantment","Light","Bolt","regular-","payload","price","material"].all(func(word): return not JSON.stringify(page).contains(word)))
	if h.rendered: await h.capture(h.host,"quick-custom")
	var before := _record(id)
	var stale: Callable = _late_use()
	var count: int = art.submissions.confirm
	var windup := []
	var capture := func(_event: Dictionary): windup.append(_ready_links(_record(id)))
	c.casting.started.connect(capture,CONNECT_ONE_SHOT)
	_click(q.surface.buttons.use)
	stale.call()
	await _settle()
	h.check("one secret-safe replaced activation",true,art.submissions.confirm == count+1 and is_equal_approx(art._voices.confirm.stream.get_length(),0.1) and _record(id).condition == before.condition-12 and not _record(id).state.knowledge.identity)
	h.check("one automatic windup",1,windup.size())
	if not _ok(): return false
	h.check("self group can be saved after automatic handoff",true,c.magic.persistence.save_validate_links(windup.front()).ok)
	windup.front()["base/magic"].casting.ready[actor].automatic = true
	h.check("automatic handoff cannot survive windup",false,c.magic.persistence.save_validate_links(windup.front()).ok)
	if not _ok(): return false
	mods.fail_create = true
	if not await _open(): return false
	h.check("runtime failure offers safe recovery with Back",true,q._recovering and q.surface.buttons.back.has_focus() and q._model.is_empty())
	_click(q.surface.buttons.back)
	await h.frames(2)
	if not await _open(): return false
	var retry: Callable = _late_use()
	_click(q.surface.buttons.use)
	retry.call()
	stale.call()
	h.check("explicit built-in recovery invalidates both prior views",true,not q._recovering and q.active() and q._model.rows.size() == 6 and _record(id).condition == before.condition-12)
	_tap(KEY_ESCAPE)
	await h.frames(3)
	mods.fail_create = false
	if not await _open(): return false
	h.check("replacement returns on next open",true,q.surface == mods.latest.get_ref() and not q._recovering)
	var failed_page: Callable = _late_use()
	mods.latest.get_ref().reject_page = true
	_tap(KEY_DOWN)
	failed_page.call()
	h.check("failed presentation also fences stale Use",true,q._recovering and q.active() and not c.casting.readied(actor) and _record(id).condition == before.condition-12)
	if h.rendered: await h.capture(h.host,"quick-recovery")
	_tap(KEY_ESCAPE)
	await h.frames(3)
	if not _ok(): return false
	if h.stage == "quick-views": return await _broken_scroll()
	var used := await _inventory(id)
	if not used.ok: return false
	await _settle()
	h.check("loose edit permits same Inventory power",before.condition-24,_record(id).condition)
	if not _ok(): return false
	var last: Dictionary = c.casting._last.duplicate(true)
	var mana: int = c.actors.vital_projection(scope,actor).current.magicka
	for quick in [true,false]:
		if not await _bolt(quick): return false
	var bolt: Dictionary = ids["regular-013"]
	var worn: Dictionary = c.items._possessions[c.items._id_key(bolt)]
	h.check("two charges used and one retained",1,worn.state.resources.get("charges-0"))
	h.check("installed authored power reached MAGIC",true,c.timed_effects._states.get(actor,{}).values().any(func(r): return r.effect=="light" and r.spell=="trial-lamp"))
	worn.condition = 7 # Controlled last payment on the first group member.
	var luck: int = c.actors.attribute_projection(scope,actor,"luck").raw
	if not await _open() or not _highlight(bolt): return false
	_tap(KEY_ENTER)
	await h.frames(3)
	var cursor: int = c.casting._serial
	var centre: Vector2 = h.host.get_viewport_rect().get_center()
	_mouse(centre,true)
	_mouse(centre,false)
	await _settle()
	h.check("broken source stops group before aimed members",true,_record(bolt).is_empty() and c.casting._serial==cursor+1 and c.casting._flights.is_empty())
	var live: Array = c.timed_effects._states[actor].values()
	h.check("last Light survives one break",true,live.any(func(r): return r.effect=="light") and live.filter(func(r): return r.origin.kind=="item-event").size()==1)
	h.check("one break boon",luck+9,c.actors.attribute_projection(scope,actor,"luck").raw)
	var persist: RefCounted = c.timed_effects.persistence
	h.check("released event survives loss of its unit",true,persist.save_validate(persist.capture_state()).ok)
	h.check("two explicitly mapped physical drug units",2,ids.drugs.size())
	if not _ok(): return false
	var first := {}
	for unit: Dictionary in ids.drugs:
		if not await _take_id(unit): return false
		var applied := await _inventory(unit)
		h.check("dose consumed through Inventory",true,applied.ok and _record(unit).is_empty())
		if not _ok(): return false
		var records: Array = c.conditions._states.get(actor,{}).values().filter(func(r): return r.profile == "poison-indulcet")
		h.check("one matching poison instance",1,records.size())
		if not _ok(): return false
		if first.is_empty():
			first = records.front().duplicate(true)
			h.check("source survives dose retirement",true,first.source.kind == "drug" and first.source.item == unit.number and first.state == "waiting")
		else:
			h.check("redundancy leaves original onset and count",first,records.front())
		h.check("no outstanding dose or application",true,c.health_effects.potions.capture_ready() and c.conditions.capture_ready())
		h.shell.inventory_view.close()
		await h.frames(2)
	var snapshot: Dictionary = c.conditions.persistence.capture_state()
	h.check("consumed source validates without possession",true,c.conditions.persistence.save_validate(snapshot).ok)
	var links := {"base/conditions":snapshot,"base/character":{"player":actor,"records":c.actors._actors},"base/time":{"timestamp":str(c.calendar.query().timestamp)},"base/item":{"counters":c.items._allocator.projection()}}
	h.check("spent drug source links to an issued identity",true,c.conditions.persistence.save_validate_links(links).ok)
	links["base/item"].counters.stack = "0"
	h.check("unissued dose refused",false,c.conditions.persistence.save_validate_links(links).ok)
	snapshot.states[actor][first.id].source.effect = "inflict-poison-sursum"
	h.check("incompatible dose rejected",false,c.conditions.persistence.save_validate(snapshot).ok)
	h.check("mixed releases preserve recast and mana",true,c.casting._last == last and mana == c.actors.vital_projection(scope,actor).current.magicka)
	return _ok() and await _read_recipe() and await _identities() and await _relics()

func _broken_scroll() -> bool:
	for id in ids.spares.slice(1):
		if not await _take_id(id): return false
	if not await _open(): return false
	var view: Control = q.surface
	h.check("custom thumb drawn",true,view.thumb.is_visible_in_tree() and view.thumb.texture.get_image().get_pixel(0,0)==Color.CYAN)
	if not _ok(): return false
	if h.rendered: await h.capture(h.host,"quick-custom-scroll")
	var center: Vector2 = view.thumb.get_global_rect().get_center()
	_mouse(center,true)
	view.hide_list = true
	var drag := InputEventMouseMotion.new()
	drag.position = center+Vector2(0,160)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	h.host.get_viewport().push_input(drag,true)
	h.host.get_viewport().push_input(drag,true)
	_mouse(drag.position,false)
	h.check("hidden list during drag retires gesture and offers Back",true,q._recovering and q._drag<0 and q.surface.buttons.back.has_focus())
	_tap(KEY_ENTER)
	await h.frames(2)
	h.check("recovery Back returns to play",true,not q.active() and c.gates.gameplay_input())
	return _ok()

func _read_recipe() -> bool:
	if not await _take_id(ids.recipe): return false
	var inv: RefCounted = h.shell.inventory_view
	var book: Dictionary = c.magic._actors[actor].entries.duplicate(true)
	var paper := _record(ids.recipe).duplicate(true)
	var alchemy := preload("res://scripts/data/alchemy.gd")
	var instructions: String = alchemy.recipe_text(paper.state.contents,c.items.definitions)
	for i in 2:
		var opened := await _inventory(ids.recipe)
		h.check("possessed recipe through WORLD reader",true,opened.get("kind")=="read-recipe" and not instructions.is_empty() and inv.feedback.contains(instructions))
		if not _ok(): return false
		inv.dismiss_feedback()
		await h.frames(2)
		h.check("reading leaves possession and learned entries intact",true,paper==_record(ids.recipe) and c.magic._actors[actor].entries==book)
	inv.close()
	await h.frames(2)
	return _ok()

func _transition(action: String, id: String) -> Dictionary:
	var boundary: Dictionary = c.provider.magic_actor_boundary({"session":scope,"actor":actor})
	if not boundary.ok: return boundary
	return c.actors.forms.change(c.conditions,{"session":scope,"actor":actor,"revision":c.actors._actors[actor].record.revision,"id":id,"action":action})

func _morph() -> bool:
	var spell: Array = c.magic._actors[actor].entries.values().filter(func(e): return e.spell=="classic-spell-084")
	if spell.is_empty(): return false
	var before: Dictionary = c.actors.forms.current()
	_tap(KEY_F)
	await h.frames(3)
	var view: Control = h.shell.spellbook_view
	if not view.active(): return false
	view.highlight(spell[0].id)
	_tap(KEY_ENTER)
	await h.frames(4)
	if c.casting.readied(actor):
		var point: Vector2 = h.host.get_viewport_rect().get_center()
		_mouse(point,true)
		_mouse(point,false)
	await _settle()
	h.observations.morph = [view.active(),c.casting._work.get("phase",""),h.shell.player_magic_input.last_result]
	return c.actors.forms.current().beast!=before.beast

func _identities() -> bool:
	var ordinary: Dictionary = c.factions.membership.context()
	var settled: Dictionary = c.provider.magic_actor_boundary({"session":scope,"actor":actor})
	h.check("settled performed motion",true,settled.ok)
	if not settled.ok: return false
	var identity: Dictionary = c.actors._actors[actor].record.identity.duplicate(true)
	var learned: Dictionary = c.magic.learn(c.provider,scope,{"source":"char-live-form","spell":"classic-spell-003","protected":false})
	h.check("independent learned copy before condition",true,learned.ok)
	var book: Dictionary = c.magic._actors[actor].entries.duplicate(true)
	var strength: int = c.actors.attribute_projection(scope,actor,"strength").raw
	# Simulate unavailable required art at its normal provider boundary.
	var art: RefCounted = h.shell.host.controller.providers.inventory_art
	var key := "were01i0.img.0"
	var previous: Dictionary = art._doll_sources.get(key,{})
	art._doll_sources[key] = {"ok":false}
	var denied := _transition("establish","werewolf")
	if previous.is_empty(): art._doll_sources.erase(key)
	else: art._doll_sources[key] = previous
	h.check("missing dormant appearance blocks establishment",true,not denied.ok and c.actors.forms.current().is_empty() and c.magic._actors[actor].entries==book)
	if not _ok(): return false
	h.observations.transformations = []
	for id in ["vampire","werewolf","wereboar"]:
		var v: Dictionary = c.actors.vital_projection(scope,actor)
		var acquired := _transition("establish",id)
		h.observations.transformations.append([id,acquired])
		h.check("Controlled establishment "+id,true,acquired.ok)
		if not _ok(): return false
		h.check("one set of grants",false,_transition("establish",id).get("changed"))
		h.check("same birth",identity,c.actors._actors[actor].record.identity)
		h.check("acquisition does not refill",v.current,c.actors.vital_projection(scope,actor).current)
		var form: Dictionary = c.actors.forms.current()
		h.check("honor membership set","vampire" if id=="vampire" else "ordinary",c.factions.membership.context().get("set"))
		h.check("live strength",strength+(20 if id=="vampire" else 40),c.actors.attribute_projection(scope,actor,"strength").raw)
		h.check("other condition rejected",false,_transition("establish","werewolf" if id!="werewolf" else "vampire").ok)
		h.check("existing form intact",form,c.actors.forms.current())
		h.check("linked abilities",true,c.actors.forms.valid(c.actors._actors[actor].record) and c.magic._actors[actor].entries.size()==book.size()+form.abilities.size())
		if id!="vampire":
			h.check("humanoid start","",form.active)
			var enter := {"ok":await _morph()} if id=="werewolf" else _transition("enter",id)
			h.observations.transformations.append(enter)
			h.check("beast entry",true,enter.ok)
		if not _ok(): return false
		var view := preload("res://scripts/ui/character_sheet_model.gd").read(h.shell)
		h.check("effective identity",id.capitalize(),view.get("values",{}).get("race"))
		h.check("native appearance",true,view.get("pose",{}).get("ok",false))
		if h.rendered:
			if not h.shell.open_character().ok: return false
			await h.frames(4)
			await h.capture(h.host,"sheet-"+id)
			h.shell.character_view.close()
			await h.frames(2)
		if not _ok(): return false
		if id!="vampire":
			h.check("human reversion",true,await _morph() if id=="werewolf" else _transition("revert",id).ok)
			h.check("entry cooldown",false,_transition("enter",id).ok)
			h.check("condition grant survives",form.abilities,c.actors.forms.current().abilities)
		h.check("cure",true,_transition("cure",id).ok)
		h.check("release only these abilities",book,c.magic._actors[actor].entries)
		h.check("birth appearance restored",true,not c.actors.appearance_projection(scope,actor).has("form"))
		h.check("membership returns","ordinary",c.factions.membership.context().get("set"))
		if id=="vampire": h.check("old ordinary context is stale",true,c.factions.membership.context().revision>ordinary.revision)
		h.check("strength restored",strength,c.actors.attribute_projection(scope,actor,"strength").raw)
		if not _ok(): return false
	h.check("compatible ZIP conditions",true,_transition("establish","vampire").ok and _transition("establish","wereboar").ok and _transition("enter","wereboar").ok)
	var joint: Dictionary = c.actors.forms.current()
	h.check("one winning appearance", "wereboar",joint.get("active"))
	h.check("one ability two sources",["vampire","wereboar"],joint.get("abilities",{}).get("classic-spell-003"))
	h.check("one entitlement per spell",book.size()+4,c.magic._actors[actor].entries.size())
	if not _ok(): return false
	h.check("cure preserves form access",true,_transition("cure","vampire").ok and c.actors.forms.current().abilities.get("classic-spell-003")==["wereboar"] and c.magic._actors[actor].entries.size()==book.size()+2)
	h.check("revert releases form access",true,_transition("revert","wereboar").ok and c.magic._actors[actor].entries.size()==book.size()+1)
	h.check("last cure returns original book",true,_transition("cure","wereboar").ok and c.magic._actors[actor].entries==book)
	if not _ok(): return false
	h.check("beast before compatible addition",true,_transition("establish","wereboar").ok and _transition("enter","wereboar").ok)
	h.check("admit a higher priority dormant lycanthrope",true,_transition("establish","moon-wolf").ok)
	var current: Dictionary = c.actors.forms.current()
	h.check("reversion still addresses the entered form","wereboar",current.get("morph"))
	h.check("two active beasts are invalid",false,c.actors.forms._resolve(identity,{"wereboar":true,"moon-wolf":true},current.next_entry).ok)
	h.check("entry requires a deadline",false,c.actors.forms._resolve(identity,{"wereboar":true},0).ok)
	h.check("revert the original beast",true,_transition("revert","wereboar").ok and not c.actors.forms.current().beast)
	h.check("next entry follows priority and retains cooldown",true,c.actors.forms.current().morph=="moon-wolf" and not c.actors.forms.may_morph(actor).ok)
	h.check("removing the dormant priority winner cannot reset entry",true,_transition("cure","moon-wolf").ok and c.actors.forms.current().next_entry==current.next_entry and not _transition("enter","wereboar").ok)
	h.check("last beast releases the shared timer",true,_transition("cure","wereboar").ok and c.actors.forms.current().is_empty() and c.magic._actors[actor].entries==book)
	h.check("establish for prepayment check",true,_transition("establish","werewolf").ok)
	var saved_art: Dictionary = art._doll_sources[key]
	art._doll_sources[key] = {"ok":false}
	var offer: Dictionary = c.health_effects.actor_eligibility(actor,c.magic.definition("classic-spell-084").spell)
	art._doll_sources[key] = saved_art
	h.check("missing required form art blocks admission before payment",false,offer.ok)
	h.check("art repair permits admission",true,c.actors.forms.may_morph(actor).ok and _transition("cure","werewolf").ok)
	return _ok()

func _relics() -> bool:
	var inv: RefCounted = h.shell.inventory_view
	for name in ["artifact-masque","artifact-star","artifact-oghma","artifact-rose","artifact-skull","regular-027"]:
		h.check("explicit individual "+name,true,ids.has(name))
		if not _ok() or not await _take_id(ids[name]): return false
	var speaker := {"ok":true,"id":"","kind":"unaffiliated","social":2}
	var before: Dictionary = c.factions.reaction(scope,speaker)
	if not h.shell.open_inventory().ok: return false
	await h.frames(3)
	inv.set_mode("equip")
	await h.frames(2)
	for slot in ["","ring-first"]:
		var ring := _record(ids["artifact-masque"])
		var result: Dictionary = inv.activate(inv._capture(ring,inv.context,slot))
		h.check("equip Masque through Inventory",true,result.ok)
		await h.frames(3)
		var current: Dictionary = c.factions.reaction(scope,speaker)
		h.check("ZIP divisor, live group only",int(c.actors.talk_inputs(scope,"").personality)/4 if slot=="" else 0,current.get("live"))
		h.check("no permanent standing",before.get("standing"),current.get("standing"))
		if not _ok(): return false
	inv.close()
	await h.frames(2)
	for name in ["star","oghma"]:
		var id: Dictionary = ids["artifact-"+name]
		var old := _record(id)
		var used := await _inventory(id)
		h.check("explicit "+name+" result","star-empty" if name=="star" else "oghma",used.get("kind"))
		if name=="star": h.check("empty star remains",old,_record(id))
		else:
			h.check("one retired book",{},_record(id))
			var p: Dictionary = c.actors._actors[actor].record.progression
			h.check("book entitlement",true,p.pending.size()==1 and p.pending[0].points==30 and c.actors.rewards.valid_queue(p))
			h.check("no early roll",{},p.draft)
			var duplicate := p.duplicate(true)
			duplicate.pending.append(p.pending[0])
			h.check("same book cannot back two rewards",false,c.actors.rewards.valid_queue(duplicate))
		inv.dismiss_feedback()
		inv.close()
		await h.frames(2)
	return _ok() and await _allocation() and await _summons()

func _allocation() -> bool:
	var stats: Dictionary = c.actors._actors[actor].record
	var level: int = stats.progression.actual_level
	var health: int = stats.base_health
	var old: int = stats.attributes.personality
	if not h.shell.open_character().ok: return false
	await h.frames(4)
	var sheet: Control = h.shell.character_view
	var flow: RefCounted = sheet.progression
	if flow.controls.has("claim"): _click(flow.controls.claim)
	await h.frames(2)
	h.observations.claim = [sheet._popup_kind,flow.controls.keys(),flow.allocation.get("remaining"),c.actors.rewards.safety(scope,sheet.layer)]
	h.check("book opens 30-point allocation",30,flow.allocation.get("remaining"))
	if not _ok(): return false
	if flow.inline_active(): flow.select_attribute("personality")
	await h.frames(2)
	if h.rendered: await h.capture(h.host,"book-allocation")
	var ticket: Dictionary = flow.allocation.ticket
	for i in 30:
		if not flow.controls.has("spend/personality"): return false
		_click(flow.controls["spend/personality"])
		await h.frames(1)
		if flow.allocation.get("remaining")!=29-i:
			h.check("point applied",29-i,flow.allocation.get("remaining"))
			return false
	if flow.inline_active(): _click(sheet.buttons.exit)
	else: _click(flow.controls.confirm)
	await h.frames(3)
	var current: Dictionary = c.actors._actors[actor].record
	h.check("thirty permanent points",old+30,current.attributes.personality)
	h.check("no level or ordinary HP",true,current.progression.actual_level==level and current.base_health==health and current.progression.pending.is_empty())
	h.check("stale edit refused",false,c.actors.rewards.request(ticket,"confirm").ok)
	if sheet.active(): sheet.close()
	await h.frames(2)
	return _ok()

func _measure_summons(allies: RefCounted) -> void:
	var roster: Array = c.enemies.sensory_roster(scope)
	var seed: Dictionary = c.randomness.snapshot()
	var expected: Dictionary = allies.nearest()
	var samples := []
	for i in 32:
		var start := Time.get_ticks_usec()
		var read: Dictionary = allies.nearest()
		samples.append(Time.get_ticks_usec()-start)
		if read!=expected: h.check("stable nearest",expected,read)
	samples.sort()
	h.observations.summon_queries.append({"residents":roster.size(),"allies":allies.living.size(),"median_usec":samples[16],"peak_usec":samples.back()})
	h.check("no assignment or draw on repeated read",true,c.randomness.snapshot()==seed and allies._work.is_empty())

func _summons() -> bool:
	var allies: RefCounted = c.enemies.ambient.summons
	var move: Node = h.shell.placement
	var lane: Vector3 = move._actor.position-Vector3.UP*(move._shape.shape.height*0.5+0.01)
	var foe := ""
	for candidate: String in c.enemies.sensory_roster(scope):
		if c.enemies._residents[c.enemies._actors[candidate]].request.archetype=="dungeon-imp":
			foe = candidate
			break
	if foe=="": return false
	var inv: RefCounted = h.shell.inventory_view
	if not h.shell.open_inventory().ok: return false
	await h.frames(2)
	preload("res://tests/ph_stronghold_cases.gd").place(h,foe,lane,2.1)
	# The paused room supplies actual MOVE poses. Put two bodies at the
	# same distance, then remove the temporary poses before resuming play.
	var second: String = c.enemies.sensory_roster(scope).filter(func(id): return id!=foe)[0]
	var poses: Dictionary = c.enemies.placement._bodies
	var original: Vector3 = poses[second].node.global_position
	var origin: Vector3 = c.placement.sensory_pose(scope,c.world._ticket).position
	poses[foe].node.global_position = origin+Vector3.RIGHT*2
	poses[second].node.global_position = origin-Vector3.RIGHT*2
	h.check("equal distance resolves by actor identity",foe if foe<second else second,allies.nearest().get("actor"))
	poses[second].node.global_position = original
	poses[foe].node.global_position = origin+Vector3.RIGHT*4
	var skull: Dictionary = ids["artifact-skull"]
	var unchanged := _record(skull)
	var draws: Dictionary = c.randomness.snapshot()
	var outside := await _inventory(skull)
	h.check("installed Skull range excludes equality","summon-empty",outside.get("kind"))
	h.check("out of range leaves item, candidates and rolls unchanged",true,_record(skull)==unchanged and allies.living.is_empty() and allies._work.is_empty() and draws==c.randomness.snapshot())
	if not inv.feedback.is_empty(): inv.dismiss_feedback()
	preload("res://tests/ph_stronghold_cases.gd").place(h,foe,lane,2.1)
	if not _ok(): return false
	h.observations.summons = []
	h.observations.summon_queries = []
	for name in ["rose","skull"]:
		# Set up an underfunded unit, then use the real carried selection.
		var id: Dictionary = ids["artifact-"+name]
		var source: Dictionary = c.items._possessions[c.items._id_key(id)]
		var condition: int = source.condition
		source.condition = 99
		source.revision += 1
		var seed: Dictionary = c.randomness.snapshot()
		var refused := await _inventory(id)
		h.check(name+" refuses partial payment","insufficient_condition",refused.get("kind"))
		h.check(name+" preserves worn unit and spawn stream",true,source.condition==99 and allies.living.is_empty() and allies._work.is_empty() and c.randomness.snapshot()==seed)
		if not inv.feedback.is_empty(): inv.dismiss_feedback()
		source.condition = condition
		source.revision += 1
		if not _ok(): return false
	for name in ["rose","skull","rose"]:
		if allies.living.size()<2: _measure_summons(allies)
		var chosen: Dictionary = allies.nearest()
		h.check("actual eligible enemy",true,not chosen.is_empty())
		if not _ok(): return false
		var id: Dictionary = ids["artifact-"+name]
		var before: int = _record(id).condition
		var used := await _inventory(id)
		h.observations.summons.append([chosen,used])
		h.check("one paid "+name+" ally","summoned",used.get("kind"))
		if not _ok(): return false
		var ally: String = used.actor
		var state: Dictionary = c.enemies._residents[c.enemies._actors[ally]]
		h.check("fresh type","dungeon-daedroth" if name=="rose" else chosen.type,state.request.archetype)
		h.check("full charge",before-100,_record(id).condition)
		h.check("no spawn loot or soul",true,not state.has("loot_result") and not c.object_spells.souls.eligible(ally,c.object_spells.model("soul-trap").value).eligible)
		h.check("live ally can target foe",true,c.sensing._eligible(ally,foe) and not c.sensing._eligible(ally,actor))
		h.check("real placed actor",true,c.enemies.placement.projection(scope,ally).ok)
		if not inv.feedback.is_empty(): inv.dismiss_feedback()
	h.check("repeat summons",3,allies.living.size())
	_measure_summons(allies)
	inv.close()
	var snapshot := _allies()
	var contents: Array = ids.generated.map(func(id): return _record(id).state.duplicate(true))
	var tick := Time.get_ticks_usec()
	var slot: Dictionary = await h.save_named("Paid summons")
	h.observations.ally_save_usec = Time.get_ticks_usec()-tick
	h.check("same-location save",true,not slot.is_empty())
	if slot.is_empty(): return false
	tick = Time.get_ticks_usec()
	await h.load_slot(slot)
	h.observations.ally_load_usec = Time.get_ticks_usec()-tick
	h.check("new playable session after summon save",true,c.snapshot().ready and c.gates.session!=scope)
	if not _ok():
		h.observations.ally_error = [c.last_intent,h.shell.message]
		return false
	scope = c.gates.session
	h.check("restored allies retain identity and assigned stats",snapshot,_allies())
	h.check("same filled traps, no capture replay",contents,ids.generated.map(func(id):return _record(id).state))
	h.check("restored Rose charges",1300,_record(ids["artifact-rose"]).condition)
	h.check("restored Skull charges",1400,_record(ids["artifact-skull"]).condition)
	if not _ok(): return false
	var events := []
	var observed := func(event: Dictionary):
		if snapshot.has(event.actor) or snapshot.has(event.target):
			events.append([event.actor,event.target,event.component.kind,event.component.actual_loss])
	c.physical.component_settled.connect(observed)
	var resolved := func(event: Dictionary):
		if snapshot.has(event.caster) and event.target==foe:
			events.append([event.caster,event.target,event.effect,event.kind])
	c.health_effects.resolved.connect(resolved)
	var samples_usec := []
	for frame in 720:
		var start := Time.get_ticks_usec()
		await h.frames(1)
		samples_usec.append(Time.get_ticks_usec()-start)
		if events.any(func(e): return snapshot.has(e[0]) and not snapshot.has(e[1]) and e[1]!=actor): break
		if not c.gates.simulation(): break
	c.physical.component_settled.disconnect(observed)
	c.health_effects.resolved.disconnect(resolved)
	samples_usec.sort()
	h.observations.ally_contacts = events
	h.observations.ally_frames = [samples_usec.size(),samples_usec[samples_usec.size()/2],samples_usec.back()]
	h.check("autonomous combat against foe",true,events.any(func(e): return snapshot.has(e[0]) and not snapshot.has(e[1]) and e[1]!=actor))
	if not _ok(): h.observations.ally_error = [c.snapshot(),h.diagnostics,c.sensing._targets,c.gates._holds,c.enemies._defeated.keys(),c.sensing._tracks.get(snapshot.keys()[0],{})]
	if not _ok(): return false
	return await _depart_with_allies(snapshot)

func _depart_with_allies(snapshot: Dictionary) -> bool:
	# Isolate the lethal boundary after autonomous combat. This is an
	# injected D0 against the actual summoned Imp, not a hit-roll test.
	var target: String = snapshot.keys().filter(func(id): return snapshot[id][0]=="dungeon-imp").front()
	var inv: RefCounted = h.shell.inventory_view
	if not h.shell.open_inventory().ok: return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	var equipped: Dictionary = inv.activate(inv._capture(_record(ids["regular-027"]),inv.context,"right-hand"))
	h.check("ordinary strike source for death cleanup",true,equipped.ok)
	inv.close()
	if not _ok(): return false
	var contact := PowerCases.new()
	contact.c = c
	contact.scope = scope
	contact.actor = actor
	var hp: int = c.actors.vital_projection(scope,target).current.health
	var result := contact._contact(h,target,61,hp)
	if not result.ok: h.observations.summon_cleanup = result
	h.check("lethal allied hit",true,result.ok and c.enemies._defeated.has(target))
	if not _ok(): return false
	for i in 120:
		if c.corpses._deaths.get(target,{}).get("ready",false): break
		await h.frames(1)
	var corpse: Dictionary = c.corpses._deaths.get(target,{})
	h.check("summon leaves no loot",true,corpse.get("ready",false) and corpse.get("empty",false))
	h.check("only two survivors",2,c.enemies.ambient.summons.living.size())
	if not _ok(): return false
	h.check("controlled exit approach",true,await h._approach())
	if not _ok() or not await h._cross("exit"): return false
	h.check("no following summons",true,c.enemies.ambient.summons.living.is_empty() and c.enemies.ambient.summons._work.is_empty())
	for id: String in snapshot:
		h.check("actor and body retired "+id,true,not c.enemies._actors.has(id) and not c.actors._actors.has(id) and not c.corpses._deaths.has(id) and not c.enemies.placement._bodies.has(id))
	return _ok()

func _allies() -> Dictionary:
	var result := {}
	for id: String in c.enemies.ambient.summons.living:
		var resident: Dictionary = c.enemies._residents[c.enemies._actors[id]]
		result[id] = [resident.request.archetype,resident.assignment.duplicate(true)]
	return result

func _joy(code: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.device = 7
	event.button_index = code
	event.pressed = pressed
	h.host.get_viewport().push_input(event)

func _bindings() -> bool:
	var input: RefCounted = h.shell.action_input
	var config := Binding.defaults()
	config.actions.magic_item.keyboard[0].code = KEY_U
	config.actions.magic_item.controller[0] = {"kind":"button","code":JOY_BUTTON_LEFT_SHOULDER}
	h.check("admitted keyboard and controller remap",true,input.configure(config))
	if not _ok(): return false
	_tap(KEY_G)
	await h.frames(2)
	h.check("old mapping no longer opens",true,h.shell.windows.top().is_empty())
	_tap(KEY_U)
	await h.frames(3)
	h.check("rebound physical key opens",true,q.active())
	if not q.active(): return false
	_tap(KEY_U)
	await h.frames(2)
	h.check("rebound key closes",true,not q.active())
	input.connection_changed(7,true)
	h.check("selected simulated controller",true,input.select_controller(7))
	_joy(JOY_BUTTON_LEFT_SHOULDER,true)
	await h.frames(3)
	_joy(JOY_BUTTON_LEFT_SHOULDER,false)
	h.check("controller open release remains in picker",true,q.active())
	_joy(JOY_BUTTON_B,true)
	h.check("controller Back deferred",true,q.active())
	_joy(JOY_BUTTON_B,false)
	await h.frames(2)
	h.check("controller Back releases menu only",true,not q.active() and c.gates.gameplay_input())
	input.select_controller(-1)
	input.connection_changed(7,false)
	h.check("restore default fixture mapping",true,input.configure(Binding.defaults()))
	_tap(KEY_G)
	_tap(KEY_F)
	await h.frames(3)
	h.check("spellbook wins same dispatch",true,h.shell.spellbook_view.active() and not q.active())
	if not h.shell.spellbook_view.active(): return false
	_tap(KEY_G)
	h.check("covered gameplay shortcut suppressed",true,not q.active())
	h.shell.spellbook_view.close()
	await h.frames(2)
	_tap(KEY_H)
	_tap(KEY_G)
	await h.frames(3)
	h.check("picker wins over status",true,q.active())
	h.key(KEY_ESCAPE,true)
	h.check("Back does not open Pause",true,q.active())
	h.key(KEY_ESCAPE,false)
	await h.frames(3)
	h.check("Escape release returns to play",true,h.shell.windows.top().is_empty())
	return _ok()

func _hover(slot: int, color: String) -> void:
	var row: Button = q.surface.rows[slot]
	var move := InputEventMouseMotion.new()
	move.position = row.get_global_rect().get_center()
	h.host.get_viewport().push_input(move,true)
	await h.frames(2)
	var ink: Label = row.get_node("Ink")
	h.check("hover "+str(slot)+" "+color,true,ink.get_theme_color("font_color")==Color(color) and row.tooltip_text.is_empty() and row.accessibility_name==ink.text)
	h.check("shadow follows selection",Color.TRANSPARENT if slot==q.selected else Color("5d4d0c"),ink.get_theme_color("font_shadow_color"))

func _visuals() -> bool:
	var view: Control = q.surface
	h.check("classic opening",true,q.selected==-1 and q.offset==0 and view.rows[0].has_focus() and not view.buttons.back.visible and not view.buttons.use.visible and not view.detail.is_visible_in_tree() and view.thumb.visible)
	if not _ok(): return false
	await _hover(0,"ff8228")
	await _hover(8,"ff8228")
	_click(view.rows[3])
	await _hover(3,"fe3812")
	if h.rendered: await h.capture(h.host,"quick-selected")
	await _hover(2,"ff8228")
	if h.rendered: await h.capture(h.host,"quick-hover")
	h.check("hover independent of selection",true,q.selected==3 and view.rows[3].get_node("Ink").get_theme_color("font_color")==Color("a2240c"))
	var track: Rect2 = view.track.get_global_rect()
	for y in [track.end.y-1,track.position.y+1]:
		var point := Vector2(track.get_center().x,y)
		_mouse(point,true)
		_mouse(point,false)
		h.check("page preserves selection",true,q.selected==3 and q.offset==(q._model.rows.size()-9 if y>track.get_center().y else 0))
	# Layout-only large list, then restore the actual page before further input.
	view.update_thumb(1000,991)
	h.check("ten screen pixels at end",true,is_equal_approx(view.thumb.get_global_rect().size.y,10.0) and is_equal_approx(view.thumb.get_global_rect().end.y,track.end.y))
	view.update_thumb(9,0)
	h.check("one page has no thumb",false,view.thumb.visible)
	view.update_thumb(q._model.rows.size(),q.offset)
	return _ok()

func _navigation() -> bool:
	if not await _empty() or not await _short(): return false
	var wand: Dictionary = ids["regular-014"]
	if not await _take_id(wand) or not await _bindings(): return false
	h.shell.windows.no_ui_pause = true
	if not await _open(): return false
	h.check("live profile retains simulation and blocks gameplay input",true,c.gates.simulation() and not c.gates.gameplay_input())
	_tap(KEY_DOWN)
	var old: Callable = _late_use()
	var lost: Dictionary = c.world.piles.drop(c.provider,{"session":scope,"context":actor,"request":"quick-drop","id":wand,"quantity":1},_record(wand).revision)
	h.check("actual drop removes last eligible source",true,lost.has("pile"))
	if not lost.has("pile"): return false
	old.call()
	await h.frames(3)
	h.check("live loss retires last choice",true,not q.active() and q.selected == -1 and q.surface==null and not c.casting.readied(actor) and c.gates.gameplay_input())
	h.shell.windows.no_ui_pause = false
	await h.frames(3)
	if not await _take(h,lost.pile.id,_record(wand)): return false
	var ring: Dictionary = ids["regular-015"]
	if not await _take_id(ring): return false
	var strike: Dictionary = ids["regular-027"]
	if not await _take_id(strike): return false
	_tap(KEY_B)
	await h.frames(3)
	var inv: RefCounted = h.shell.inventory_view
	var hidden := _record(strike)
	var names: Dictionary = inv._name_facts(hidden)
	var draw: RefCounted = h.host.controller.providers.inventory_art
	var icon: Dictionary = draw.item_icon(hidden)
	var changed := hidden.duplicate(true)
	changed.visual.dye_adapter.code = 22
	inv.category = "magic"
	h.check("unknown weapon conceals material, magical grouping and dye",true,not hidden.state.knowledge.identity and names.material.is_empty() and names.name == c.items.enchantments.disclosure(hidden).name and not inv._matches_category(hidden) and icon.ok and icon.texture == draw.item_icon(changed).texture)
	inv.category = "misc"
	inv.set_mode("equip")
	await h.frames(2)
	var fitted: Dictionary = inv.activate(inv._capture(_record(ring),inv.context))
	h.check("actual Used ring equipped",true,fitted.ok and _record(ring).state.equipped)
	if not _ok(): return false
	inv.close()
	await h.frames(2)
	for id in [ids["regular-013"],ids["regular-030"],ids["regular-035"],ids.ward,ids.religious,ids.book,ids.map,ids.recipe,ids.ingredient]+ids.doses.slice(1)+ids.spares:
		if not await _take_id(id): return false
	var worn: Dictionary = c.items._possessions[c.items._id_key(ids.spares[0])]
	worn.condition = 9
	worn.revision += 1
	if not await _open(): return false
	var carried: Array = c.items.collections._records(inventory)
	var eligible: Array = carried.filter(func(r): return r.kind == "potion" or r.id == ring or r.state.provenance.get("enchantment") in mods.IDS)
	h.check("equipped unit offered once",1,q._model.rows.filter(func(r): return r.target.id == ring).size())
	h.check("strike-only weapon excluded",-1,_index(strike))
	h.observations.quick_growth = [carried.size(),eligible.size()]
	h.check("carried order excludes plain, remote and non-Used",eligible.map(func(r): return r.id),q._model.rows.map(func(r): return r.target.id))
	h.observations.disclosed = q._model.rows.map(func(r): return r.name)
	h.check("growth beyond page with distinct unknown wands",true,eligible.size() > 9 and q._model.rows.filter(func(r): return r.name == "Wand").size() == 8)
	h.check("one merged row for all six identical drinks",6,_record(ids.doses[1]).quantity)
	if not _ok(): return false
	if h.rendered:
		var outside := InputEventMouseMotion.new()
		outside.position = q.surface.get_global_rect().position+Vector2(5,5)
		h.host.get_viewport().push_input(outside,true)
		await h.frames(2)
		await h.capture(h.host,"quick-populated")
	await _page_cost()
	q.refresh()
	var reads := samples.size()
	var original: Button = q.surface.rows[0]
	var stale: Callable = _late_use()
	_click(q.surface.buttons.next)
	h.check("first arrow selects first",0,q.selected)
	_click(q.surface.buttons.next)
	h.check("arrow highlights next",1,q.selected)
	_click(q.surface.buttons.previous)
	h.check("arrow returns to first",0,q.selected)
	_mouse(original.get_global_rect().get_center(),true,MOUSE_BUTTON_WHEEL_DOWN)
	h.check("wheel moves page without selecting",true,q.offset == 1 and q.selected == 0)
	var center: Vector2 = q.surface.thumb.get_global_rect().get_center()
	_mouse(center,true)
	var drag := InputEventMouseMotion.new()
	drag.position = center+Vector2(0,400)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	h.host.get_viewport().push_input(drag,true)
	_mouse(drag.position,false)
	h.check("thumb drag to end",eligible.size()-9,q.offset)
	_tap(KEY_END)
	stale.call()
	await h.frames(4)
	h.check("scroll, highlight and idle keep controls without rescanning",true,reads == samples.size() and original == q.surface.rows[0] and q.selected == eligible.size()-1 and q.active() and not c.casting.readied(actor))
	if not q.active(): return false
	if h.rendered: await h.capture(h.host,"quick-mixed")
	_tap(KEY_ESCAPE)
	await h.frames(2)
	if not await _open() or not await _visuals(): return false
	if not _highlight(worn.id): return false
	_tap(KEY_ENTER)
	h.check("too little condition retains exact selection",true,q.active() and q.notice == "The item is too worn to use." and worn.condition == 9 and not c.casting.readied(actor))
	h.check("readable refusal",true,q.surface.detail.is_visible_in_tree() and q.surface.detail.text==q.notice and q.selected==_index(worn.id))
	if h.rendered: await h.capture(h.host,"quick-refusal")
	if not _highlight(wand): return false
	h.check("base name and safe detail",true,q._detail().contains("Wand") and not q._detail().contains("Light") and not q._detail().contains("Shining"))
	var old_action: Callable = _late_use()
	var cover: Dictionary = h.shell.windows.open("message",scope,{"text":"Cover"})
	old_action.call()
	h.shell.windows.close(cover.id,true)
	await h.frames(3)
	old_action.call()
	h.check("covered and uncovered old callbacks retired",true,q.active() and not c.casting.readied(actor))
	h.key(KEY_G,true)
	h.shell.focus_changed(false)
	h.key(KEY_G,false)
	h.shell.focus_changed(true)
	await h.frames(3)
	h.check("lost focus cancels deferred toggle",true,q.active() and q.visible)
	if not q.active(): return false
	var stale_render: Callable = _late_use()
	h.shell.render()
	stale_render.call()
	h.check("render invalidates old action",true,q.active() and not c.casting.readied(actor))
	var composition: Node = h.host.controller.providers.view_composition
	var prior_scale: float = composition.configuration.ui_scale
	var prior_size: float = q.surface.scale.x
	composition.configuration.ui_scale = 0.75
	q.rescale()
	var effective: float = composition.effective_ui_scale()
	h.observations.scale = [prior_scale,prior_size,effective,q.surface.scale.x,str(q.get_viewport_rect()),str(q.surface.buttons.back.get_global_rect()),str(q.surface.detail.get_global_rect())]
	var fit: float = minf(q.get_viewport_rect().size.x/320.0,q.get_viewport_rect().size.y/240.0)
	h.check("effective scale honors AV accessibility floor",true,is_equal_approx(q.surface.scale.x,minf(fit*effective,q.get_viewport_rect().size.y/230.4)))
	if h.rendered: h.check("rendered 75 percent shrinks picker",true,q.surface.scale.x < prior_size)
	h.check("scaled frame remains centered with reachable actions",true,q.surface.get_global_rect().get_center().distance_to(q.get_viewport_rect().get_center()) < 1.5 and q.get_viewport_rect().encloses(q.surface.buttons.back.get_global_rect()) and q.get_viewport_rect().encloses(q.surface.detail.get_global_rect()))
	if h.rendered: await h.capture(h.host,"quick-small")
	composition.configuration.ui_scale = prior_scale
	q.rescale()
	var target: Dictionary = q._model.rows[q.selected].target.duplicate(true)
	var access: Dictionary = c.interactions.player_inventory_context(scope,actor)
	h.check("picker cannot spoof top Inventory",false,h.shell.use_inventory_item(access.requester.get_ref(),target).ok)
	var before: int = _record(wand).condition
	var lost_again: Dictionary = c.world.piles.drop(c.provider,{"session":scope,"context":actor,"request":"quick-drop-again","id":wand,"quantity":1},_record(wand).revision)
	h.check("chosen twin removed",true,lost_again.has("pile"))
	_tap(KEY_ENTER)
	h.observations.removed = [q.active(),q.selected,q.surface.buttons.use.disabled,_record(wand).get("condition"),before,q._down.keys(),q._closing,c.casting.readied(actor),q.visible,q._paint,h.host.render_generation,q._eligible(),q._focus]
	h.check("no neighbor chosen on stale confirmation",true,q.active() and q.selected == -1 and q.surface.buttons.use.disabled and _record(wand).condition == before)
	_tap(KEY_ESCAPE)
	await h.frames(2)
	h.observations.final = [q.active(),q._down.keys(),q._closing,c.casting.readied(actor),c.gates.gameplay_input(),h.shell.windows.top().get("window",""),c.gates._holds]
	h.check("clean return after stale source",true,c.gates.gameplay_input() and not c.casting.readied(actor))
	return _ok()

func _inventory(id: Dictionary, secondary := false) -> Dictionary:
	var inv: RefCounted = h.shell.inventory_view
	if not inv.active(): _tap(KEY_B)
	await h.frames(3)
	h.check("normal Inventory opens",true,inv.active())
	if not inv.active(): return {"ok":false}
	inv.category = "misc"
	inv.set_mode("use")
	await h.frames(3)
	var key: String = "item-carried-"+id.category+"-"+id.number
	h.check("carried grid exposes selected base",true,inv.buttons.has(key))
	if not inv.buttons.has(key): return {"ok":false}
	var row := _record(id)
	var button: Button = inv.buttons[key]
	if row.state.knowledge.get("identity",true)==false:
		h.check("Inventory withholds disclosed power and price",true,inv._name(row) == c.items.utility.disclosure(row).name and not preload("res://scripts/ui/inventory_info.gd").describe(inv,row,true).contains(str(row.value)+" gold"))
	if secondary:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = true
		button.gui_input.emit(event)
		return {"ok":c.casting.readied(actor)}
	return inv.activate(inv._capture(row,inv.context))

func _settle() -> void:
	for i in 240:
		await h.frames(1)
		if not c.casting.casting(actor) and not c.casting.readied(actor) and c.casting._flights.is_empty(): break
	h.check("actual release and recovery finished",true,not c.casting.casting(actor) and not c.casting.readied(actor) and c.casting._work.is_empty())

func _identify() -> bool:
	var powers := PowerCases.new()
	powers.c = c
	powers.actor = actor
	powers.scope = scope
	powers.ids = ids
	if not await powers._identify(h,ids.ward if h.stage == "quick-strict" else {}): return false
	h.check("Identify reveals exactly one twin",true,_record(ids["regular-014"]).state.knowledge.identity and not _record(ids["regular-013"]).state.knowledge.identity)
	return _ok()

func _silent(value: bool) -> void:
	# Same synchronous controlled status seam as the worn-power test.
	c.timed_effects._live[actor].status.silenced = value

func _light() -> bool:
	var id: Dictionary = ids["regular-014"]
	var before := _record(id)
	var used := await _inventory(id)
	h.check("Inventory readies unknown self source",true,used.ok and used.get("automatic",false) and _record(id).condition == before.condition)
	if not used.ok: return false
	await _settle()
	h.check("unknown Inventory Light charged and delivered",true,_record(id).condition == before.condition-10 and c.timed_effects._states.get(actor,{}).values().any(func(r): return r.effect == "light" and r.spell == "classic-spell-004"))
	if not _ok() or not await _open() or not _highlight(id): return false
	h.check("condition loss grants no disclosure",true,q._model.rows[q.selected].name == "Wand" and not q._detail().contains("Light") and not _record(id).state.knowledge.identity)
	_silent(true)
	_tap(KEY_ENTER)
	_silent(false)
	h.check("silence retains exact inspectable choice",true,q.active() and q.selected == _index(id) and q.notice == "Silence prevents casting." and not c.casting.readied(actor))
	if not _ok(): return false
	if h.rendered: await h.capture(h.host,"quick-silenced")
	var canceled: Callable = _late_use()
	_tap(KEY_ENTER)
	h.check("picker defers self-cast until after handoff",true,not q.active() and c.casting.readied(actor) and not c.casting.casting(actor))
	if not c.casting.readied(actor): return false
	h.check("free cancel before deferred callback",true,c.casting.cancel(scope,actor,c.casting.ready_context(scope,actor)).ok)
	canceled.call()
	await h.frames(3)
	h.check("cancel and old callback spend nothing",true,_record(id).condition == before.condition-10 and not c.casting.readied(actor))
	if not await _open() or not _highlight(id): return false
	var releases := []
	var released := func(event: Dictionary):
		if event.actor == actor: releases.append(event)
	c.casting.released.connect(released)
	_tap(KEY_ENTER)
	await _settle()
	c.casting.released.disconnect(released)
	h.check("quick Light commits once and stays secret",true,releases.size() == 1 and _record(id).condition == before.condition-20 and not _record(id).state.knowledge.identity and c.timed_effects._states.get(actor,{}).values().any(func(r): return r.effect == "light"))
	return _ok()

func _pending_drink() -> bool:
	var ward: Dictionary = ids.ward
	var other: Dictionary = ids.doses[0]
	if not await _open() or not _highlight(ward): return false
	var cue: String = "inventory-use-quick-"+q.layer+"-"+str(q._generation)
	var interrupted: Callable = _late_use()
	c.health_effects.faults.after_timed_intake = true
	_silent(true)
	_tap(KEY_ENTER)
	_silent(false)
	interrupted.call()
	h.check("interrupted potion retains exact retry and blocks SAVE",true,q.active() and q.notice == "Use the same potion to finish drinking." and not c.health_effects.capture_ready() and not _record(ward).is_empty() and not h.shell.local_audio.voices.has(cue))
	if not _ok(): return false
	var effect: Array = c.timed_effects._states[actor].values().filter(func(r): return r.origin.kind == "potion")
	h.check("committed first phase is a real ward",true,effect.size() == 1 and c.timed_effects.elemental_chance(actor,"poison") > 0)
	if not _ok(): return false
	_tap(KEY_ESCAPE)
	await h.frames(3)
	h.check("Back preserves unfinished work",false,c.health_effects.capture_ready())
	h.check("pending effect holds simulation and SAVE with retry input available",true,not c.gates.simulation() and c.gates.blocked("save") and c.gates.gameplay_input())
	if not await _open(): return false
	h.check("reopen locates exact owed unit",_index(ward),q.selected)
	if not _highlight(other): return false
	_tap(KEY_ENTER)
	h.check("second bottle cannot displace retry",true,q.active() and _record(other).quantity == 2 and not c.health_effects.capture_ready())
	if not _highlight(ward): return false
	cue = "inventory-use-quick-"+q.layer+"-"+str(q._generation)
	var once: Callable = _late_use()
	_tap(KEY_ENTER)
	once.call()
	h.check("same ward finished once",true,c.health_effects.capture_ready() and _record(ward).is_empty() and _record(other).quantity == 2 and c.timed_effects._states[actor].values().filter(func(r): return r.origin.kind == "potion").size() == 1 and c.timed_effects._states[actor].has(effect[0].id))
	h.check("exact 349 after commitment",true,h.shell.local_audio.voices.get(cue,{}).get("started",false) and h.shell.local_audio._clips.has(JSON.stringify({"classic_id":349})))
	h.check("successful retry releases only drink hold",true,c.gates.simulation() and not c.gates.blocked("save"))
	await h.frames(3)
	if not _ok() or not await _open() or not _highlight(other): return false
	_tap(KEY_ENTER)
	await h.frames(2)
	h.check("one unit remains in known stack",true,_record(other).quantity == 1 and _record(other).state.knowledge.identity)
	return _ok()

func _ready_links(item: Dictionary) -> Dictionary:
	var carried := {"possessions":[item],"native":{"equipment":{"actors":c.items.equipment._actors}}}
	var knowledge := {"casting":c.casting.native_state(),"actors":{actor:c.magic._actors[actor]}}
	return {"base/item":carried,"base/magic":knowledge,"base/character":{"player":actor,"records":c.actors._actors},"base/time":{"timestamp":str(c.calendar.query().timestamp)}}

func _check_ready_group(id: Dictionary) -> void:
	var item := _record(id).duplicate(true)
	var links := _ready_links(item)
	var ready: Dictionary = links["base/magic"].casting.ready
	var now: int = c.calendar.query().timestamp
	h.check("readied mixed group passes link preflight",true,c.magic.persistence.save_validate_links(links).ok)
	ready[actor].automatic = true
	h.check("saved mixed group cannot bypass deliberate aim",false,c.magic.persistence.save_validate_links(links).ok)
	ready[actor].automatic = false
	item.state.resources["charges-0"] = 0
	h.check("exhausted member cannot remain ready",false,c.magic.persistence.save_validate_links(links).ok)
	var p: Dictionary = c.items.enchantments.profile(item.state.provenance.enchantment)
	p.powers[0].charges.minutes = 60
	var resources: Dictionary = item.state.resources
	const Charges = preload("res://scripts/item/power_resources.gd")
	resources["ready-day-0"] = (now+3600000)/Charges.DAY
	resources["ready-ms-0"] = (now+3600000)%Charges.DAY
	h.check("one full cooldown can remain",true,Charges.valid_at(p,resources,now))
	h.check("a future debit is invalid",false,Charges.valid_at(p,resources,now-1))

func _bolt(quick: bool, attempt := 1) -> bool:
	var id: Dictionary = ids["regular-013"]
	var prior: int = _record(id).condition
	var notices := []
	var on_notice := func(_scope: String, notice: Dictionary): notices.append(notice)
	c.casting.routine_notice.connect(on_notice)
	if quick:
		if not await _open() or not _highlight(id): return false
		var row: Button = q.surface.rows[q.selected-q.offset]
		if q.surface.buttons.use.visible: _click(q.surface.buttons.use)
		else:
			_click(row)
			_click(row,true)
	else:
		if not (await _inventory(id)).ok: return false
	c.casting.routine_notice.disconnect(on_notice)
	h.check("no secret in readiness feedback",true,not notices.is_empty() and notices[0].key == "magic.ready" and not JSON.stringify(notices).contains("Force Bolt") and not JSON.stringify(notices).contains("classic-spell"))
	await h.frames(4)
	h.check("confirming gesture never fires",true,c.casting.readied(actor) and not c.casting.casting(actor) and _record(id).condition == prior)
	if not _ok(): return false
	if quick and attempt == 1:
		if h.stage=="quick-loose": _check_ready_group(id)
		_tap(KEY_C)
		await h.frames(3)
		h.check("ordinary C abort is free",true,not c.casting.readied(actor) and _record(id).condition == prior)
		if not await _open() or not _highlight(id): return false
		if h.stage == "quick-bolt":
			var input: RefCounted = h.shell.action_input
			input.connection_changed(7,true)
			if not input.select_controller(7): return false
			await h.frames(3)
			_joy(JOY_BUTTON_A,true)
			_joy(JOY_BUTTON_A,false)
			h.check("controller confirms once before fresh aim",true,not q.active() and c.casting.readied(actor) and _record(id).condition==prior)
			input.select_controller(-1)
			input.connection_changed(7,false)
		else: _tap(KEY_ENTER)
		await h.frames(3)
	var shots := []
	var impacts := []
	var resolved := []
	var resolution := func(event: Dictionary):
		if event.caster == actor: resolved.append(event)
	var release := func(event: Dictionary):
		if event.actor == actor: shots.append(c.casting.native_state().flights.duplicate(true))
	var applied := func(event: Dictionary):
		if event.caster == actor: impacts.append(event)
	var view: RefCounted = h.shell.view
	var eye: Vector3 = view.committed_eye
	var facing: Dictionary = view.capture_facing(scope)
	var ctx: Dictionary = c.casting.world.context()
	h.check("real flight geometry",true,ctx.ok)
	if not ctx.ok: return false
	# Control only the camera ray, as for Grab. Fire at an actual resident
	# capsule and use the stock sweep, defenses and affected CHAR receiver.
	var enemies: Array = ctx.poses.keys().filter(func(k): return k != actor)
	enemies.sort()
	var target: String = enemies[1 if quick else 0]
	var origin: Vector3 = ctx.poses[target].position+Vector3(0,0,0.12)
	var aim := func():
		view.place_origin(origin)
	view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":0.0})
	c.casting.released.connect(release)
	c.health_effects.applied.connect(applied)
	c.health_effects.resolved.connect(resolution)
	h.host.get_tree().physics_frame.connect(aim)
	aim.call()
	var point: Vector2 = h.host.get_viewport_rect().get_center()
	_mouse(point,true)
	_mouse(point,false)
	await _settle()
	h.host.get_tree().physics_frame.disconnect(aim)
	c.casting.released.disconnect(release)
	c.health_effects.applied.disconnect(applied)
	c.health_effects.resolved.disconnect(resolution)
	view.place_origin(eye)
	view.place_facing(scope,facing)
	h.observations[("bolt_quick_" if quick else "bolt_inventory_")+str(attempt)] = {"shots":shots.size(),"target":target,"impacts":impacts,"activation":h.shell.player_magic_input.last_result,"resolved":resolved,"origin":str(origin),"flight":shots[0].values()[0].flight if shots.size() == 1 and shots[0].size() == 1 else {}}
	if h.stage == "quick-loose":
		h.check("mixed release commits three payments in order",[0,1,2],shots.map(func(f): return f.size()))
		if not _ok(): return false
		var a: Dictionary = shots.back().values()[0]
		var b: Dictionary = shots.back().values()[1]
		h.check("independent bolts share one release ray",true,a.flight.position == b.flight.position and a.flight.direction == b.flight.direction and a.payload.cast != b.payload.cast and a.payload.selection.source.index == 1 and b.payload.selection.source.index == 2)
		h.check("one original unit paid all three costs",true,a.payload.selection.source.id == id and b.payload.selection.source.id == id and _record(id).condition == prior-20)
		h.check("no outstanding group",true,c.casting._work.is_empty() and c.casting._flights.is_empty() and not c.casting.retry_release().ok)
		return _ok()
	h.check("fresh gameplay click releases one exact charged bolt",true,shots.size() == 1 and shots[0].size() == 1 and shots[0].values()[0].payload.selection.source.id == id and _record(id).condition == prior-10)
	# Respect a real successful saving throw. Each additional shot needs a
	# fresh player choice and another full payment, never an automatic retry.
	if h.stage != "quick-bolt" and attempt < 5 and _ok() and resolved.any(func(r): return r.target == target and r.effect == "damage-health" and r.kind == "resisted" and r.get("defense") == "save"):
		return await _bolt(quick,attempt+1)
	var resisted := resolved.any(func(r): return r.target == target and r.effect == "damage-health" and r.kind == "resisted" and r.get("defense") == "save")
	h.check("real Force Bolt reaches the selected actor",true,(h.stage=="quick-bolt" and resisted) or impacts.any(func(event): return event.target == target and event.effect == "damage-health" and event.actual != 0))
	if not _ok() or not await _open() or not _highlight(id): return false
	h.check("same wand remains unknown on reopen",true,q._detail().begins_with("Wand") and not q._detail().contains("Bolt") and not _record(id).state.knowledge.identity)
	_tap(KEY_ESCAPE)
	await h.frames(3)
	return _ok()

func _candle(strict: bool) -> bool:
	var id: Dictionary = ids["regular-030"]
	var inv: RefCounted = h.shell.inventory_view
	var primary := await _inventory(id)
	h.check("unknown primary action lights only","lit",primary.get("kind"))
	if not primary.ok or not await h.dismiss_light_notice(): return false
	var before := _record(id)
	var right := await _inventory(id,true)
	h.check("right-click Use follows policy",not strict,right.ok)
	h.check("secondary does not douse or identify",true,_record(id).state.resources.lit == 1 and not _record(id).state.knowledge.identity)
	if strict:
		if not inv.feedback.is_empty(): inv.dismiss_feedback()
		inv.close()
		await h.frames(3)
	else:
		if not c.casting.readied(actor): return false
		_tap(KEY_C)
		await h.frames(3)
		h.shell.windows.no_ui_pause = true
		if not await _open() or not _highlight(id): return false
		var reads := samples.size()
		await h.frames(5)
		h.check("lit candle progresses without list scans",true,_record(id).revision > before.revision and samples.size() == reads and q._detail().begins_with("Holy Candle"))
		_tap(KEY_ENTER)
		h.shell.windows.no_ui_pause = false
		await h.frames(4)
		h.check("explicit Used remains aimed during burning",true,c.casting.readied(actor) and c.items.enchantments.validate_selection(c.casting._ready[actor].selection).ok and _record(id).state.resources.lit == 1)
		if not _ok(): return false
		_tap(KEY_C)
		await h.frames(2)
	var douse := await _inventory(id)
	h.check("normal douse after secondary",true,douse.get("kind") == "doused" and _record(id).condition == before.condition)
	if not _ok() or not await h.dismiss_light_notice(): return false
	inv.close()
	await h.frames(2)
	return _ok()

func _writer() -> bool:
	if not await _empty(): return false
	if not await _take_set(): return false
	var last: Dictionary = c.casting._last.duplicate(true)
	var mana: int = c.actors.vital_projection(scope,actor).current.magicka
	var study: Dictionary = c.actors.projection(scope,actor).record.progression.practice.duplicate(true)
	if not await _light() or not await _pending_drink(): return false
	if not await _candle(false): return false
	for quick in [false,true]:
		if not await _bolt(quick): return false
	var final: Dictionary = c.items._possessions[c.items._id_key(ids.spares[0])]
	final.condition = 10
	final.revision += 1
	if not await _open() or not _highlight(ids.spares[0]): return false
	_tap(KEY_ENTER)
	await _settle()
	h.check("last paid use retires only exact wand and keeps Light",true,_record(ids.spares[0]).is_empty() and not _record(ids["regular-014"]).is_empty() and c.timed_effects._states[actor].values().any(func(r): return r.effect == "light"))
	h.check("all quick and Inventory powers preserve recast and mana",true,c.casting._last == last and mana == c.actors.vital_projection(scope,actor).current.magicka)
	var current: Dictionary = c.actors.projection(scope,actor).record.progression.practice
	for school in ["alteration","destruction","illusion","mysticism","restoration","thaumaturgy"]:
		h.check("no item spell practice "+school,true,current.has(school) and current[school] == study[school])
	if not _ok() or not await _identify(): return false
	if not await _open() or not _highlight(ids["regular-014"]): return false
	h.check("identified item details revealed",true,q._detail().contains("Light") and q._model.rows[_index(ids["regular-013"])].name == "Wand")
	if h.rendered: await h.capture(h.host,"quick-identified")
	var dose: Dictionary = ids.doses[0]
	if not _highlight(dose): return false
	h.check("identified potion discloses its name",true,_record(dose).state.knowledge.identity and q._detail().contains(c.items.utility.disclosure(_record(dose)).name))
	_tap(KEY_ENTER)
	await h.frames(3)
	h.check("identified final dose spent",true,_record(dose).is_empty() and not q.active())
	if not _ok() or not await _take_id(ids.doses[2]) or not await _open(): return false
	if not _highlight(ids["regular-013"]): return false
	_tap(KEY_ENTER)
	await h.frames(4)
	h.check("unidentified exact item ready for native save",true,c.casting.readied(actor) and not c.casting.casting(actor))
	if not _ok(): return false
	h.expected.quick_ids = ids
	var saved: Dictionary = await h.save_named("Quick use")
	if saved.is_empty(): return false
	h.expected.mode = h.case_mode
	h.expected.reader = {"identity":saved,"state":{"special":facts(c)}}
	h.write(h.sandbox.path_join("crossing.json"),JSON.stringify(Plain.normalize(h.expected.duplicate(true)),"",true,true))
	await h.resume_play()
	return _ok()

func facts(core: RefCounted) -> Dictionary:
	var player: String = core.player_actor
	var carried_now: Dictionary = core.interactions._context.inventory
	var units := []
	for row: Dictionary in core.items.collections._records(carried_now):
		if row.state.enchanted or row.kind == "potion":
			units.append([row.id,row.quantity,row.condition,row.revision,row.state.knowledge])
	var effects := []
	for row: Dictionary in core.timed_effects._states.get(player,{}).values():
		effects.append([row.id,row.effect,row.origin.kind])
	effects.sort_custom(func(a,b): return a[0] < b[0])
	var ready: Dictionary = core.casting._ready.get(player,{}).get("selection",{})
	return {"units":units,"effects":effects,"ready":ready.get("source",{}),"revision":ready.get("entry_revision",-1),"mana":core.actors.vital_projection(core.gates.session,player).current.magicka}

func check_reader(test, before: Dictionary, after: Dictionary) -> void:
	test.observations.saved_quick = before
	test.observations.loaded_quick = after
	var current: RefCounted = test.core
	var hero: String = current.player_actor
	var ready: Dictionary = current.casting._ready.get(hero,{})
	test.check("same doses, knowledge, condition, live effects and ready identity",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(before,after))
	test.check("same readied Force Bolt requires fresh input",true,after.ready.get("id") == test.expected.quick_ids["regular-013"] and not ready.get("automatic",true) and not current.casting.casting(hero))
	test.check("active Light and potion restored",true,after.effects.any(func(r): return r[1] == "light") and after.effects.any(func(r): return r[2] == "potion"))
	test.check("no restored UI, confirmation, drink or action retry",true,not test.shell.quick_use.active() and test.host.controller.providers.spellbook_art.submissions.confirm == 0 and not test.shell.local_audio.voices.keys().any(func(k): return k.begins_with("inventory-use")) and current.health_effects.potions.capture_ready())

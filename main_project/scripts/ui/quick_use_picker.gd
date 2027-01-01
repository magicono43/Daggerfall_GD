extends Control
## Session-local input and identity boundary for the dedicated magic-item list.
## A surface gets a visible page of text, never a possession or a dispatcher.
const Profile = preload("res://scripts/data/quick_use_profile.gd")
const Surface = preload("res://scripts/ui/quick_use_surface.gd")
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Literal = preload("res://scripts/save/presentation.gd")
const Names = preload("res://scripts/ui/inventory_names.gd")
const ROWS := Surface.ROWS
const FALLBACK := {"use":"Use","back":"Back","builtin":"Use built-in view","recover":"The selected view is unavailable.",
	"empty":"You have no usable magic item","list":"Magic items and potions","next":"Next item","previous":"Previous item",
	"condition":"Condition {current:string:plain} / {maximum:string:plain}","quantity":"Quantity {count:string:plain}"}
var shell: RefCounted
var scope := ""
var layer := ""
var surface: Surface
var selected := -1
var offset := 0
var notice := ""
var _profile := {}
var _model := {}
var _locale := ""
var _copy := {}
var _font: Font
var _ticket := -1
var _paint := -1
var _window := -1
var _generation := 0
var _signals := {}
var _down := {}
var _closing := ""
var _drag := -1.0
var _clicked := -1
var _busy := false
var _recovering := false
var _assignment := {}
var _focus := "list"
var _visible_page := {}
var _size := Vector2.ZERO
var _scale := 0.0
var sample: Callable # Opt-in, fixture-owned observation. No retained history.

func _ready() -> void:
	name = "QuickUse"
	z_index = 25
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	hide()
	set_process(false)
	shell.core.retiring.connect(retire)
	shell.windows.changed.connect(_boundary)
	shell.action_input.controller_changed.connect(interrupt)

func active() -> bool:
	return not layer.is_empty() and shell.windows.top().get("id") == layer

func _eligible() -> bool:
	var c: RefCounted = shell.core
	return active() and scope == c.gates.session and c.gates.ready and c.gates.safe and not c.busy() and shell.quit_phase.is_empty() and not c.gates.blocked_except("input",layer,scope)

func _valid() -> Dictionary:
	var c: RefCounted = shell.core
	var ok: bool = c.snapshot().ready and c.gates.session == scope and not c.busy() and c.items.definitions.content_ticket() == _ticket
	return {"ok":ok,"kind":"current" if ok else "stale_ui"}

func open() -> Dictionary:
	var started := Time.get_ticks_usec() if sample.is_valid() else 0
	var c: RefCounted = shell.core
	var focused := get_viewport().gui_get_focus_owner()
	if _busy or not layer.is_empty() or not shell.windows.top().is_empty() or not c.gates.gameplay_input() or c.busy() or focused is LineEdit or focused is TextEdit: return {"ok":false,"kind":"busy"}
	var read: Dictionary = c.items.definitions.query(Profile.DOMAIN,"profiles","default")
	if not read.ok: return read
	_busy = true
	scope = c.gates.session
	_ticket = c.items.definitions.content_ticket()
	_profile = read.record.value
	_locale = shell.host.controller.providers.presentation.locale
	_font = shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font)
	var result: Dictionary = shell.windows.present_child("magic_item",scope,_prepare,_valid)
	if not result.ok:
		_clear()
	else:
		_fence()
		show()
		set_process(true)
		synchronize()
	_busy = false
	if started and active(): sample.call({"event":"presented","elapsed_us":Time.get_ticks_usec()-started,"rows":_model.get("rows",[]).size(),"controls":surface.rows.size()})
	return result

func _prepare() -> Dictionary:
	var opened: Dictionary = shell.windows.open("magic_item",scope,{"hide_hud":true})
	if opened.kind != "applied": return {"ok":false,"kind":opened.kind}
	layer = opened.id
	if not _build(_profile.view):
		if not _offer_recovery(): return {"ok":false,"kind":"unavailable"}
	elif not refresh(true): return {"ok":false,"kind":"unavailable"}
	return {"ok":true,"kind":"opened"}

func _build(provider: String) -> bool:
	_unwire()
	if is_instance_valid(surface):
		surface.hide()
		surface.queue_free()
	surface = null
	var providers: RefCounted = shell.host.controller.providers
	var made: Dictionary = providers.quick_use_views.create(provider)
	if not made.ok: return false
	surface = made.view
	var art := {}
	for key in ["frame","thumb"]:
		art[key] = providers.spellbook_art.resolve("quick-use."+key).get("texture")
	var valid := surface.build(_profile.duplicate(true),art)
	if not valid or not _intact() or surface.get_parent() != null: return false
	add_child(surface)
	_size = Vector2.ZERO
	rescale()
	return true

func _intact() -> bool:
	if not is_instance_valid(surface) or surface.is_queued_for_deletion() or not surface.visible: return false
	if surface.rows.size() != ROWS or surface.buttons.size() != 4 or not surface.buttons.has_all(["use","back","previous","next"]): return false
	var distinct := {}
	for control in surface.rows+surface.buttons.values():
		if not is_instance_valid(control) or not control is Button or distinct.has(control) or not surface.is_ancestor_of(control) or control.is_queued_for_deletion(): return false
		distinct[control] = true
	for part in [surface.detail,surface.thumb,surface.track]:
		if not is_instance_valid(part) or not surface.is_ancestor_of(part) or part.is_queued_for_deletion(): return false
	return true

func _offer_recovery() -> bool:
	# Keep Back available. Recovery requires an explicit decision and applies
	# only to this opening, without changing the locked package selection.
	if _profile.view == Profile.STOCK or _recovering: return false
	_recovering = true
	_model = {}
	selected = -1
	offset = 0
	_focus = "back"
	var envelope: Dictionary = JSON.parse_string(Profile.new().bundled_contributions()[0].bytes.get_string_from_utf8())
	_profile = envelope.entries[0].value
	_profile.use = [16,114,104,11]
	_profile.back = [124,114,48,11]
	if not _build(Profile.STOCK): return false
	return _present()

func _unwire() -> void:
	for button in _signals:
		if is_instance_valid(button) and button.pressed.is_connected(_signals[button]):
			button.pressed.disconnect(_signals[button])
	_signals.clear()
	_clicked = -1
	_generation += 1

func _clear() -> void:
	_unwire()
	if is_instance_valid(surface):
		surface.hide()
		surface.queue_free()
	surface = null
	_model = {}
	_profile = {}
	_assignment = {}
	_visible_page = {}
	_copy.clear()
	_down.clear()
	_font = null
	_focus = "list"
	_closing = ""
	_drag = -1.0
	_clicked = -1
	selected = -1
	offset = 0
	notice = ""
	layer = ""
	scope = ""
	_recovering = false
	hide()
	set_process(false)

func retire(session: String) -> void:
	if scope == session: _clear()

func close() -> void:
	if not active(): return
	var id := layer
	var session := scope
	if shell.windows.close(id,true).kind != "applied": return
	if layer == id: _clear()
	if session == shell.core.gates.session:
		shell.action_input.native_handoff()
		shell.schedule_render()

func _boundary() -> void:
	if layer.is_empty(): return
	if not shell.windows.layers().any(func(row): return row.id == layer):
		_clear()
	elif not active():
		interrupt()

func interrupt() -> void:
	if layer.is_empty(): return
	hide()
	_unwire()
	_fence()

func _identity(physical: Dictionary) -> String:
	return "%s:%d:%d:%d" % [physical.kind,physical.code,physical.location,physical.device]

func _fence() -> void:
	_down.clear()
	for physical: Dictionary in shell.action_input.physical_down(): _down[_identity(physical)] = true
	_drag = -1.0
	_clicked = -1
	_closing = ""

func rescale() -> void:
	var area := get_viewport_rect().size
	var scale_: float = shell.host.controller.providers.view_composition.effective_ui_scale()
	if _size == area and _scale == scale_: return
	_size = area
	_scale = scale_
	var fit := minf(area.x/320.0,area.y/240.0)
	var factor := minf(fit*scale_,minf(area.x/200.0,area.y/(192.0*1.2)))
	surface.scale = Vector2(factor,factor*1.2)
	surface.position = ((area-Vector2(200,128)*surface.scale)/2).floor()

func _process(_delta: float) -> void:
	if shell.core.snapshot().status == "dead":
		shell.windows.retire_layer(layer,scope)
		return
	if not _eligible():
		if visible:
			_unwire()
			_fence()
			hide()
		return
	synchronize()

func synchronize() -> void:
	if not _eligible(): return
	if not is_instance_valid(surface) or surface.is_queued_for_deletion() or not surface.visible:
		if not _offer_recovery(): close()
		return
	rescale()
	var covered := not visible
	if covered:
		show()
		_fence()
	if shell.core.items.definitions.content_ticket() != _ticket:
		close()
		return
	if not _recovering and (_model.get("revision",-1) != shell.core.items.quick_revision() or _model.get("binding") != shell.core.interactions.player_inventory_binding() or _locale != shell.host.controller.providers.presentation.locale):
		refresh()
	elif covered or _paint != shell.host.render_generation or _window != shell.windows.context_generation:
		_present()

func _text(key: String, values := {}) -> String:
	if not _copy.has(key):
		var read := Catalog.lookup(shell.core.items.definitions,"quick-use",key,_locale,FALLBACK.get(key,"This item cannot be used now."))
		_copy[key] = read.get("tokens",[])
	return Literal.literal(_copy[key],values)

func _display(value: String) -> Dictionary:
	for i in value.length():
		if value.unicode_at(i) not in [10,13,32] and not _font.has_char(value.unicode_at(i)):
			var resolved: Dictionary = shell.host.controller.providers.presentation.literal(value,"small-ui")
			return {"text":resolved.text,"font":resolved.font}
	return {"text":value,"font":_font}

func refresh(first := false) -> bool:
	var started := Time.get_ticks_usec() if sample.is_valid() else 0
	var previous: Dictionary = _model.rows[selected].target if selected >= 0 else {}
	var p: RefCounted = shell.host.controller.providers.presentation
	if p.locale != _locale:
		_locale = p.locale
		_copy.clear()
	var c: RefCounted = shell.core
	_model = c.items.quick_choices(scope,c.player_actor,_locale)
	_clicked = -1
	_drag = -1.0
	selected = -1
	if not _model.ok:
		if first: return false
		_model = {"rows":[],"revision":c.items.quick_revision(),"binding":c.interactions.player_inventory_binding()}
		notice = _text("unavailable")
	for index in _model.rows.size():
		var row: Dictionary = _model.rows[index]
		if row.has("material_display"):
			var long_name := Names.resolve(c.items.definitions,p,row.material_display,row.name)
			if long_name.ok: row.name = long_name.name
			row.erase("material_display")
		row.order = index
	if _profile.sort == "name":
		_model.rows.sort_custom(func(a: Dictionary,b: Dictionary):
			var order: int = a.name.naturalnocasecmp_to(b.name)
			return order < 0 if order != 0 else int(a.order) < int(b.order))
	for i in _model.rows.size():
		var t: Dictionary = _model.rows[i].target
		if t.id == previous.get("id") and t.use_action == previous.get("use_action") and t.inventory == previous.get("inventory") and t.context == previous.get("context"):
			selected = i
			break
		if not c.health_effects.potions.capture_ready() and c.health_effects.potions.retry_current(t):
			selected = i
			notice = _text("drink_pending")
			break
	if first and selected < 0 and not _model.rows.is_empty(): selected = 0
	if selected < 0:
		_focus = "back"
		if not previous.is_empty(): notice = _text("changed")
	elif first: _focus = "list"
	_reveal()
	var success := _present()
	if started and success: sample.call({"event":"open" if first else "refresh","elapsed_us":Time.get_ticks_usec()-started,"rows":_model.get("rows",[]).size(),"controls":surface.rows.size()})
	return success

func _reveal() -> void:
	offset = clampi(offset,0,maxi(0,_model.rows.size()-ROWS))
	if selected >= 0: offset = clampi(offset,maxi(0,selected-ROWS+1),selected)

func _detail() -> String:
	if _recovering: return _text("recover")
	if _model.rows.is_empty(): return _text("empty") if _model.get("ok",false) else _text("unavailable")
	if not notice.is_empty(): return notice
	if selected < 0: return _text("select")
	var row: Dictionary = _model.rows[selected]
	var line: String = row.name
	if row.has("condition"):
		line += "   "+_text("condition",{"current":str(row.condition),"maximum":str(row.maximum)})
		if row.has("details"): line += "\n"+" · ".join(row.details)
	else:
		line += "   "+_text("quantity",{"count":str(row.quantity)})
	return line

func _present() -> bool:
	_unwire()
	_window = shell.windows.context_generation
	_paint = shell.host.render_generation
	var count: int = _model.get("rows",[]).size()
	var page := {"offset":offset,"count":count,"selected":selected-offset,"enabled":selected >= 0 or _recovering,"rows":[],"detail":_display(_detail())}
	for key in ["previous","next","back","use"]: page[key] = _display(_text("builtin" if key == "use" and _recovering else key))
	for i in range(offset,mini(offset+ROWS,count)): page.rows.append(_display(_model.rows[i].name))
	_visible_page = page
	var epoch := _generation
	accessibility_name = _text("list")
	if not surface.present(page.duplicate(true)) or not _intact() or not surface.buttons.back.visible or surface.buttons.back.disabled:
		return _offer_recovery()
	if epoch != _generation or not active(): return false
	for key: String in surface.buttons: _wire(surface.buttons[key],key,-1)
	for i in page.rows.size(): _wire(surface.rows[i],"select",i)
	_grab()
	return true

func _wire(button: Button, action: String, slot: int) -> void:
	var callback := _submit.bind(action,slot,_generation)
	button.pressed.connect(callback)
	_signals[button] = callback

func _grab() -> void:
	if not visible: return
	var button: Button = surface.buttons.back
	if _focus == "list" and selected >= offset and selected < offset+ROWS: button = surface.rows[selected-offset]
	elif _focus == "list" and selected >= 0: button = surface.rows[0]
	elif _focus == "use" and not surface.buttons.use.disabled: button = surface.buttons.use
	button.grab_focus()

func _current(epoch: int) -> bool:
	if epoch != _generation or not _closing.is_empty() or not _eligible() or not visible: return false
	if not is_instance_valid(surface) or surface.is_queued_for_deletion() or not surface.visible: return false
	return _paint == shell.host.render_generation and _window == shell.windows.context_generation and _ticket == shell.core.items.definitions.content_ticket()

func _submit(action: String, slot: int, epoch: int) -> void:
	if _busy or not _current(epoch): return
	if action == "back":
		close()
		return
	if action == "use":
		if _recovering:
			_recovering = false
			refresh(true)
		else: _use(epoch)
		return
	if _recovering: return
	if action == "select" and slot >= 0 and slot < _visible_page.rows.size(): _select(offset+slot)
	elif action == "previous": _select(maxi(0,selected-1))
	elif action == "next": _select(mini(_model.rows.size()-1,selected+1))

func _select(index: int) -> void:
	if index < 0 or index >= _model.rows.size(): return
	selected = index
	notice = ""
	_focus = "list"
	_reveal()
	_present()

func _scroll(first: int) -> void:
	var next := clampi(first,0,maxi(0,_model.rows.size()-ROWS))
	if offset == next: return
	offset = next
	_clicked = -1
	_present()

## Called once by the shell during this synchronous submission. A replacement
## cannot supply an item ID, choose another action or retain the assignment.
func take_assignment(epoch: int) -> Dictionary:
	if not _busy or not _current(epoch) or _assignment.is_empty(): return {}
	var offered := _assignment
	_assignment = {}
	return offered

func _use(epoch: int) -> void:
	if selected < 0 or _busy or not _current(epoch): return
	var c: RefCounted = shell.core
	var captured: Dictionary = _model.rows[selected].target
	var target: Dictionary = c.items.quick_target(captured,_model.revision,_model.serial)
	if target.is_empty():
		notice = _text("changed")
		refresh()
		return
	target.merge({"layer":layer,"render_generation":_paint,"window_generation":_window,"request":"quick-"+layer+"-"+str(epoch)})
	_busy = true
	_assignment = {"target":target,"owner":_model.owner}
	var result: Dictionary = shell.use_quick_item(self,epoch)
	_assignment = {}
	_busy = false
	if result.ok or not active(): return
	var kind: String = result.get("kind","")
	if kind in ["stale_item","missing_item","stale_session","stale_ui","unsupported_use","unauthorized"]:
		notice = _text("changed")
		refresh()
	else:
		notice = _text(kind if kind in ["drink_pending","remote_pending","dose_pending","unidentified","silenced","restricted","insufficient_condition","casting_busy","required_followup_pending"] else "unavailable")
		_present()

func _pointer(event: InputEvent, pressed: bool) -> bool:
	var point: Vector2 = event.position
	if event is InputEventMouseMotion:
		if _drag < 0.0: return false
		var local_y := (point.y-surface.track.get_global_rect().position.y)/surface.scale.y
		var ratio := (local_y-_drag)/(surface.track.size.y-surface.thumb.size.y)
		_scroll(roundi(ratio*(_model.rows.size()-ROWS)))
		return true
	if not pressed:
		if event.button_index == MOUSE_BUTTON_LEFT: _drag = -1.0
		return true
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if not _recovering: _scroll(offset+(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		return true
	if event.button_index != MOUSE_BUTTON_LEFT: return true
	for key: String in surface.buttons:
		var button: Button = surface.buttons[key]
		if not button.disabled and button.get_global_rect().has_point(point):
			_clicked = -1
			_submit(key,-1,_generation)
			return true
	if _recovering: return true
	if surface.thumb.visible and surface.track.get_global_rect().has_point(point):
		var box := surface.thumb.get_global_rect()
		if box.has_point(point): _drag = (point.y-box.position.y)/surface.scale.y
		else: _scroll(offset+(-ROWS if point.y < box.position.y else ROWS))
		return true
	for i in _visible_page.rows.size():
		if not surface.rows[i].get_global_rect().has_point(point): continue
		if event.double_click and selected == offset+i and _clicked == selected:
			_clicked = -1
			_submit("use",-1,_generation)
		else:
			_submit("select",i,_generation)
			_clicked = selected
		return true
	return true

func _navigate(step: int) -> void:
	var order := []
	if not _visible_page.rows.is_empty(): order.append("list")
	if not surface.buttons.use.disabled: order.append("use")
	order.append("back")
	_focus = order[posmod(order.find(_focus)+step,order.size())]
	if _focus == "list" and (selected < offset or selected >= offset+ROWS): _select(offset)
	else: _grab()

func _toggle_action() -> String:
	return "magic_item"

func route(event: InputEvent) -> bool:
	if not active(): return false
	# The shell owns controller continuation, operation and quit prompts.
	if shell.action_input.disconnect_pending() or shell.core.busy() or not shell.quit_phase.is_empty(): return false
	if _busy or not _eligible() or not visible: return true
	if not is_instance_valid(surface) or surface.is_queued_for_deletion(): return true
	if event is InputEventMouseMotion: return _pointer(event,false)
	var v: Dictionary = shell.action_input.physical_binding(event)
	if v.is_empty(): return event is InputEventJoypadButton or event is InputEventJoypadMotion
	var id := _identity(v)
	var wheel: bool = v.kind == "mouse" and v.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]
	if not v.pressed:
		_down.erase(id)
		if _closing == id:
			_closing = ""
			close()
		elif v.kind == "mouse": return _pointer(event,false)
		return true
	if v.echo or _down.has(id) or not _closing.is_empty(): return true
	if not wheel: _down[id] = true
	var action: String = v.action
	if v.kind in ["button","trigger"] and action != _toggle_action():
		action = shell.host.controller.controls.resolve_ui(v.kind,v.code)
	if action in ["ui_back",_toggle_action()] or (v.kind == "key" and v.code == KEY_ESCAPE) or (v.kind == "button" and v.code == JOY_BUTTON_START):
		if wheel: close()
		else: _closing = id
		return true
	if not _current(_generation): return true
	if v.kind == "mouse": return _pointer(event,true)
	_clicked = -1
	var key: int = v.code if v.kind == "key" else 0
	if v.kind == "button":
		key = {JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(v.code,0)
	if action == "ui_confirm" or key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		_submit("back" if _focus == "back" else "use",-1,_generation)
	elif key in [KEY_TAB,KEY_LEFT,KEY_RIGHT]:
		_navigate(-1 if key == KEY_LEFT or (key == KEY_TAB and event.shift_pressed) else 1)
	elif not _recovering and key in [KEY_UP,KEY_DOWN,KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN]:
		var last: int = _model.rows.size()-1
		var next: int = {KEY_HOME:0,KEY_END:last,KEY_UP:selected-1,KEY_DOWN:selected+1,KEY_PAGEUP:selected-ROWS,KEY_PAGEDOWN:selected+ROWS}[key]
		if last >= 0: _select(clampi(next,0,last))
	return true

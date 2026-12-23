extends Control
## Presentation only, exclusive to the pending door operation. A new click
## must start here. Releasing the click that opened the message does nothing.
const Message = preload("res://scripts/ui/status_view.gd")
const Text = preload("res://scripts/data/structured_text.gd")
var _shell: WeakRef
var _ticket := {}
var _scroll: ScrollContainer
var _pressed := ""
var _opened := 0
var body := ""

static func label(shell: RefCounted, key: String, fallback: String) -> String:
	var pv: RefCounted = shell.host.controller.providers
	var translated := Text.Catalog.lookup(pv.definitions,"hud","building."+key,pv.presentation.locale)
	return translated.text if translated.ok and not translated.text.strip_edges().is_empty() else fallback

static func closed(shell: RefCounted, status: Dictionary) -> String:
	var hours: Dictionary = status.policy.access
	var text := label(shell,"closed","Store is closed. Open from %d1:00 to %d2:00.")
	return text.replace("%d1",str(int(hours.open))).replace("%d2",str(int(hours.close)))

static func quality(shell: RefCounted, record: int) -> String:
	var pv: RefCounted = shell.host.controller.providers
	var key := "building.quality."+str(record)
	var read := Text.lookup(pv.definitions,pv.classic,"hud",key,pv.presentation.locale,{"hud/"+key:record})
	if not read.ok: return ""
	var text := ""
	for token: Dictionary in read.get("variants",[read])[0].tokens:
		if token.kind == "text": text += token.text
		elif token.kind in ["line_break","justify_left","justify_center","page_break"]: text += "\n"
	return text.strip_edges()

func open(shell: RefCounted, ticket: Dictionary, text: String) -> void:
	_shell = weakref(shell)
	_ticket = ticket.duplicate()
	body = text
	size = Vector2(320,200)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_scroll = Message.parchment(self,shell.host.controller.providers,text,"ShopQuality").scroll
	_opened = Time.get_ticks_usec()
	_process(0)

func _process(_delta: float) -> void:
	var area := get_viewport_rect().size
	var preference: float = _shell.get_ref().host.controller.providers.view_composition.effective_ui_scale()
	var factor := minf(minf(area.x/320,area.y/240)*preference,minf(area.x/284,area.y/144))
	scale = Vector2(factor,1.2*factor)
	position = (area-Vector2(320,240)*factor)*0.5

func route(event: InputEvent) -> bool:
	var shell: RefCounted = _shell.get_ref()
	if not shell.quit_phase.is_empty() or not shell.core.crossing_current(_ticket): return false
	var value: Dictionary = shell.action_input.physical_binding(event)
	if value.is_empty(): return false
	if value.echo: return true
	var key: String = "%s/%d" % [value.kind,value.code]
	if value.kind == "mouse" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if value.pressed: _scroll.scroll_vertical += -16 if value.code == MOUSE_BUTTON_WHEEL_UP else 16
		return true
	var mouse: bool = value.kind == "mouse" and value.code in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]
	var proceed: bool = value.kind == "key" and value.code in [KEY_ENTER,KEY_KP_ENTER]
	if value.kind in ["button","trigger"]: proceed = shell.host.controller.controls.resolve_ui(value.kind,value.code) == "ui_confirm"
	if not mouse and not proceed: return false # Recovery/back can still cancel.
	if value.pressed: _pressed = key
	elif key == _pressed:
		_pressed = ""
		if not mouse or Time.get_ticks_usec()-_opened >= 83300: shell.core.world.crossing.proceed(_ticket)
	return true

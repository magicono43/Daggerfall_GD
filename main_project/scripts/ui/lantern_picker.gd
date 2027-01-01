extends "res://scripts/ui/quick_use_picker.gd"
## A short-lived modal inside Inventory. Reuse the classic list, input fence,
## focus, scrolling and accessible text. The page never sees item identities.
var _source := {}
var _requester: WeakRef
var _burning := -1

func _ready() -> void:
	super()
	name = "LanternPicker"
	z_index = 50 # Inventory is drawn at 30, above the standalone G layer.

func _toggle_action() -> String:
	return "inventory"

func _show_actions(_count: int) -> bool:
	return true

func choose(owner: Object, source: Dictionary, model: Dictionary) -> bool:
	if not layer.is_empty() or not shell.inventory_use_current(source) or model.rows.is_empty(): return false
	var read: Dictionary = shell.core.items.definitions.query(Profile.DOMAIN,"profiles","default")
	if not read.ok: return false
	_profile = read.record.value
	_ticket = source.content
	_locale = shell.host.controller.providers.presentation.locale
	_font = shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font)
	_source = source.duplicate(true)
	_requester = weakref(owner)
	_model = model
	layer = source.layer
	scope = source.session
	selected = 0
	for i in _model.rows.size():
		var row: Dictionary = _model.rows[i]
		row.label = row.name
		if row.active: _burning = i
		_format(i)
	if not _eligible() or not _build(_profile.view):
		_clear()
		return false
	_fence()
	show()
	set_process(true)
	if not _present():
		_clear()
		return false
	return true

func _offer_recovery() -> bool:
	# A failed view must not acquire a different selection or action.
	return false

func _format(index: int) -> void:
	var row: Dictionary = _model.rows[index]
	row.name = _text("row",{"number":str(index+1),"name":row.label,"current":str(row.fuel),"maximum":str(row.capacity)})
	if row.active: row.name += "  "+_text("active")

func _text(key: String, values := {}) -> String:
	if not _copy.has(key):
		var read := Catalog.lookup(shell.core.items.definitions,"portable-lights",key,_locale)
		_copy[key] = read.get("tokens",[])
	return Literal.literal(_copy[key],values)

func _detail() -> String:
	var row: Dictionary = _model.rows[selected]
	var line := _text("detail",{"name":row.name,"volume":str(_model.volume)})
	return line+"\n"+(_text("list") if row.compatible else _text("incompatible"))

func _clear() -> void:
	_source = {}
	_requester = null
	_burning = -1
	super()

func close() -> void:
	if layer.is_empty(): return
	var back := active()
	_clear()
	if back:
		shell.action_input.native_handoff()
		shell.schedule_render()

func interrupt() -> void:
	close()

func _boundary() -> void:
	if not layer.is_empty() and (not active() or _window != shell.windows.context_generation): close()

func _process(_delta: float) -> void:
	if not _busy: synchronize()

func synchronize() -> void:
	if layer.is_empty(): return
	if not _eligible() or not shell.inventory_use_current(_source) or _locale != shell.host.controller.providers.presentation.locale or not is_instance_valid(surface) or surface.is_queued_for_deletion():
		close()
		return
	rescale()
	var items: RefCounted = shell.core.items
	if _model.revision != items.quick_revision() or _model.binding != shell.core.interactions.player_inventory_binding() or _ticket != items.definitions.content_ticket():
		close()
		shell.lantern_feedback({"kind":"stale_item"})
		return
	if _burning < 0: return
	var current: int = items.light.remaining()
	if current != _model.rows[_burning].fuel:
		_model.rows[_burning].fuel = current
		_format(_burning)
		if not _present(): close()

func _use(epoch: int) -> void:
	if _busy or not _current(epoch) or selected < 0: return
	var row: Dictionary = _model.rows[selected]
	_busy = true
	_assignment = {"owner":_requester,"target":_source.merged({"lantern":{"id":row.id.duplicate(),
		"item_revision":row.item_revision,"revision":_model.revision,"serial":_model.serial}})}
	var result: Dictionary = shell.confirm_lantern(self,epoch)
	_assignment = {}
	_busy = false
	if not active() or not shell.inventory_use_current(_source):
		close()
		return
	close()
	shell.lantern_feedback(result,row.label)

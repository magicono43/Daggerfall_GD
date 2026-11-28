extends Node
## Screen-local focus modality. Does not change InputMap or gameplay ownership.
var _view: WeakRef
func bind(view: RefCounted) -> void:
	_view = weakref(view)
func _input(event: InputEvent) -> void:
	var view: RefCounted = _view.get_ref() if _view != null else null
	if view == null or view.shell == null or view.context.is_empty(): return
	if view.shell.windows.top().get("window") not in ["inventory","inventory-quantity"]: return
	if event is InputEventMouseButton and event.pressed: view.set_navigation(false)
	elif event is InputEventMouseMotion and event.relative.length_squared() > 0: view.set_navigation(false)
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN,KEY_ENTER,KEY_SPACE]: view.set_navigation(true)

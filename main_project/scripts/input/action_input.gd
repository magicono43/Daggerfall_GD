extends RefCounted
## MOVE captures physical intent; CORE owns eligibility. Consumers own effects.
signal cancelled(report: Dictionary)
signal failure(report: Dictionary)
signal controller_changed
signal invalidated(reason: String)
signal mouse_motion(event: InputEventMouseMotion)
signal pointer_observed(position: Vector2)
var pointer_guard := Callable() # Actual displayed world geometry; GUI retains first refusal.
const Bindings = preload("res://scripts/input/action_bindings.gd")
const CAPACITY := 256 # Ordered logical edges, not physical events or physics frames.
const DISCONNECT_OWNER := "action-input-disconnect"
var core: SessionLifecycle
var windows: SessionWindowStack
var bindings: RefCounted
var selected_controller := -1
var last_device := ""
var movement_deadzone := 0.15
var look_deadzone := 0.10
var _analog := {"movement_pair":0,"look_pair":1,"movement_invert":false,"look_invert":false}
var _native_directions := {}
var _native_sticks := {}

## Native entry requires fresh neutral input, including continuous directions.
## Ordinary pause/window invalidation keeps its existing resume policy.
func native_handoff() -> void:
	invalidate("native final input handoff",true)
	_native_directions.clear()
	for identity in _physical: _native_directions[identity] = true
	for pair in [0,1]:
		var x := JOY_AXIS_LEFT_X if pair == 0 else JOY_AXIS_RIGHT_X
		var y := JOY_AXIS_LEFT_Y if pair == 0 else JOY_AXIS_RIGHT_Y
		if Vector2(_axes.get(x,0.0),_axes.get(y,0.0)).length() > minf(movement_deadzone,look_deadzone): _native_sticks[pair] = true

func can_configure(candidate: Dictionary) -> bool:
	return preload("res://scripts/input/binding_configuration.gd").valid(candidate)

func configure(candidate: Dictionary) -> bool:
	if not can_configure(candidate): return false
	var replacement := Bindings.new(preload("res://scripts/input/binding_configuration.gd").entries(candidate))
	invalidate("controls changed")
	bindings = replacement
	_analog = candidate.analog.duplicate(true)
	movement_deadzone = _analog.movement_deadzone
	look_deadzone = _analog.look_deadzone
	# A held direction from an old binding must not retain a stale action.
	for physical: Dictionary in _physical.values(): physical.action = ""
	_accepted_axes.clear()
	return true

func physical_down() -> Array:
	return _physical.values().duplicate(true)
var _connected: Dictionary = {}
var _physical: Dictionary = {}
var _logical: Dictionary = {}
var _delivered_holds: Dictionary = {}
var _book_attack := {}
var _queue: Array[Dictionary] = []
var _axes: Dictionary = {}
var _accepted_axes: Dictionary = {}
var _trigger_down: Dictionary = {}
var _epoch := 0
var _serial := 0
var _edge_serial := 0
var _context := ""
var _disconnect_hold := 0
var _delivering := false
var delivered_edges := 0

func _init(lifecycle: SessionLifecycle, stack: SessionWindowStack, catalog: RefCounted = null) -> void:
	core = lifecycle
	windows = stack
	bindings = Bindings.new() if catalog == null else catalog
	for device: int in Input.get_connected_joypads(): _connected[device] = true
	_context = _context_key()
	core.gates.changed.connect(_boundary_changed)
	core.state_changed.connect(_state_changed)
	core.retiring.connect(_retire)
	windows.changed.connect(_boundary_changed)

func dispose() -> void:
	invalidate("disposed")
	core.gates.changed.disconnect(_boundary_changed)
	core.state_changed.disconnect(_state_changed)
	core.retiring.disconnect(_retire)
	windows.changed.disconnect(_boundary_changed)
	_release_disconnect()
	for event: Signal in [cancelled,failure,controller_changed]:
		for connection: Dictionary in event.get_connections(): event.disconnect(connection.callable)

func _context_key() -> String:
	# Delivery remains gated. Streaming, split weather and synchronous NPC
	# melee prevention alone preserve the input epoch. Real overlaps win.
	var admitted: bool = core.gates.gameplay_input()
	if not admitted and core.gates.ready and core.gates.safe and not core.gates.session.is_empty():
		admitted = not core.gates.blocked_except("input","world-stream",core.gates.session) \
			or core.calendar.weather_split(core.gates.session,"input") or core.gates.melee_prevention_only()
	return "%s:%d:%s" % [core.gates.session, windows.context_generation, admitted]

func _state_changed(_old: Dictionary, _new: Dictionary, _reason: String) -> void:
	_boundary_changed()

func _boundary_changed() -> void:
	# A focus or technical hold can arrive while gameplay input is
	# already blocked. Check on boundaries, never on mouse motion.
	if not _book_attack.is_empty() and not _book_context_valid():
		_context = _context_key()
		invalidate("spellbook interrupted")
		return
	_synchronize()

func _synchronize() -> void:
	var current := _context_key()
	if current != _context:
		_context = current
		invalidate("context invalidated",true)

func _retire(_scope: String) -> void:
	invalidate("session retired")
	_release_disconnect()
	last_device = ""

func invalidate(reason: String, keep_book := false) -> void:
	if not keep_book and not _book_attack.is_empty():
		# Include the original delivered hold in the cancellation report.
		_delivered_holds[_book_attack.logical.hold] = _book_attack.start
		_book_attack.clear()
	_epoch += 1
	_accepted_axes.clear()
	invalidated.emit(reason)
	var pending := _queue.duplicate(true)
	var delivered := _delivered_holds.values().duplicate(true)
	_queue.clear()
	_logical.clear()
	_delivered_holds.clear()
	# Physical down identities remain quarantined until release. No synthetic up.
	if not pending.is_empty() or not delivered.is_empty():
		cancelled.emit({"reason":reason, "pending":pending, "delivered_unfinished":delivered})

## The direct spellbook may borrow one already delivered Attack hold.
## Detach it before the menu gate cancels all other gameplay input.
func suspend_book_attack() -> void:
	if not held("attack") or not _book_attack.is_empty(): return
	var logical: Dictionary = _logical.attack
	if not _delivered_holds.has(logical.hold): return
	_book_attack = {"logical":logical,"start":_delivered_holds[logical.hold],"layer":""}
	_logical.erase("attack")
	_delivered_holds.erase(logical.hold)

func bind_book_attack(layer: String) -> void:
	if _book_attack.is_empty(): return
	if layer.is_empty() and core.gates.gameplay_input() and windows.top().is_empty():
		# The view failed before opening. Return the same hold to gameplay.
		_restore_book_attack()
		return
	_book_attack.layer = layer
	if layer.is_empty() or not _book_context_valid(): invalidate("spellbook interrupted")

func book_attack_suspended() -> bool: return not _book_attack.is_empty()
func discard_book_attack() -> void: _book_attack.clear()

func _book_context_valid() -> bool:
	var scope: String = _book_attack.start.session
	if core.gates.session != scope or not core.gates.ready or not core.gates.safe: return false
	var layer: String = _book_attack.layer
	if layer.is_empty(): return true # Synchronous open, before the layer is published.
	var top := windows.top()
	if top.is_empty(): return core.gates.gameplay_input()
	return top.id == layer and top.window == "spellbook" and not core.gates.blocked_except("input",layer,scope)

func _resume_book_attack() -> void:
	# Close can apply several input handoffs. Resume at the first gameplay
	# event or delivery, before accepting any new press. Never replay Start.
	if _book_attack.layer.is_empty() or not core.gates.gameplay_input(): return
	_restore_book_attack()

func _restore_book_attack() -> void:
	var logical: Dictionary = _book_attack.logical
	var start: Dictionary = _book_attack.start
	var release_device: int = _book_attack.get("release_device",start.device)
	_book_attack.clear()
	_delivered_holds[logical.hold] = start
	if logical.contributors.is_empty():
		_append("attack","released",logical.hold,release_device)
	else:
		_logical.attack = logical

func _identity(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"kind":"key", "code":event.physical_keycode, "location":event.location, "device":-1, "pressed":event.pressed, "echo":event.echo}
	if event is InputEventMouseButton:
		return {"kind":"mouse", "code":event.button_index, "location":0, "device":-1, "pressed":event.pressed, "echo":false}
	if event is InputEventJoypadButton and event.device == selected_controller and _connected.has(event.device):
		return {"kind":"button", "code":event.button_index, "location":0, "device":event.device, "pressed":event.pressed, "echo":false}
	return {}

func _id(value: Dictionary) -> String:
	return "%s:%d:%d:%d" % [value.kind,value.code,value.location,value.device]

func observe(event: InputEvent) -> void:
	_synchronize()
	if not _book_attack.is_empty(): _resume_book_attack()
	if event is InputEventMouseMotion or event is InputEventMouseButton: pointer_observed.emit(event.position)
	if event is InputEventJoypadMotion:
		if event.device != selected_controller or not _connected.has(event.device): return
		_axes[event.axis] = event.axis_value
		for pair in _native_sticks.keys():
			var x := JOY_AXIS_LEFT_X if pair == 0 else JOY_AXIS_RIGHT_X
			var y := JOY_AXIS_LEFT_Y if pair == 0 else JOY_AXIS_RIGHT_Y
			if Vector2(_axes.get(x,0.0),_axes.get(y,0.0)).length() <= minf(movement_deadzone,look_deadzone): _native_sticks.erase(pair)
		if event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			var down: bool = _trigger_down.get(event.axis,false)
			if (not down and event.axis_value >= 0.55) or (down and event.axis_value <= 0.45):
				_trigger_down[event.axis] = not down
				_observe_value({"kind":"trigger","code":event.axis,"location":0,"device":event.device,"pressed":not down,"echo":false})
		elif core.gates.gameplay_input():
			_accepted_axes[event.axis] = false # GUI gets first refusal.
		return
	var value := _identity(event)
	if not value.is_empty():
		if value.kind == "mouse" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
			_release(_id(value)) # A previous GUI-consumed wheel step has no platform up.
		_observe_value(value)

func finish_consumed(event: InputEvent) -> void:
	# Capture owns these complete impulses, including when GUI never dispatches
	# an unhandled event. No gameplay contributor was admitted for this press.
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
		_release(_id(_identity(event)))

func _observe_value(value: Dictionary) -> void:
	var id := _id(value)
	if not value.pressed:
		_release(id)
	elif not value.echo and not _physical.has(id):
		value.epoch = _epoch
		value.accepted = false
		value.action = ""
		_physical[id] = value

func accept(event: InputEvent) -> bool:
	_synchronize()
	if event is InputEventMouseMotion:
		if core.gates.gameplay_input() and not event.relative.is_zero_approx(): last_device = "keyboard_mouse"
		if core.gates.gameplay_input(): mouse_motion.emit(event)
		return false
	if event is InputEventJoypadMotion:
		if event.device != selected_controller or not _connected.has(event.device): return false
		if event.axis not in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			if core.gates.gameplay_input():
				_accepted_axes[event.axis] = true
				var accepted_movement := not _keyboard_movement_held() and not stick(false).is_zero_approx()
				if accepted_movement or not stick(true).is_zero_approx(): last_device = "controller"
			return false
		if not _trigger_down.get(event.axis,false): return false
		return _accept_value({"kind":"trigger","code":event.axis,"location":0,"device":event.device})
	var value := _identity(event)
	if value.is_empty() or not value.pressed or value.echo: return false
	if event is InputEventMouseButton and pointer_guard.is_valid() and not pointer_guard.call(event.position):
		var identity := _id(value)
		if _physical.has(identity): _physical[identity].accepted = true
		finish_consumed(event)
		return true # Require release/new press; a resize cannot arm this held source.
	var accepted := _accept_value(value)
	if value.kind == "mouse" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:
		_release(_id(value)) # Wheel steps are complete taps; no platform up required.
	return accepted

## Pure physical binding projection for a modal's opening-action toggle. It uses
## the same selected device and held modifier identities as gameplay dispatch.
## It does not admit or queue gameplay intent under the modal's input hold.
func physical_binding(event: InputEvent) -> Dictionary:
	var value := _identity(event)
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT] and event.device == selected_controller and _connected.has(event.device):
		value = {"kind":"trigger","code":event.axis,"location":0,"device":event.device,"pressed":_trigger_down.get(event.axis,false),"echo":false}
	if value.is_empty(): return {}
	value.action = _resolve_value(value)
	return value

func _resolve_value(value: Dictionary) -> String:
	var modifiers: Array = []
	for held: Dictionary in _physical.values():
		if held.kind == "key" and held.code in [KEY_SHIFT,KEY_CTRL,KEY_ALT]: modifiers.append("%d:%d" % [held.code,held.location])
	return bindings.resolve(value.kind,value.code,value.location,modifiers)

func _accept_value(value: Dictionary) -> bool:
	var id := _id(value)
	if not _physical.has(id): return false
	var physical: Dictionary = _physical[id]
	if physical.accepted or physical.epoch != _epoch: return false
	physical.accepted = true # GUI-consumed presses never reach this boundary.
	if not core.gates.gameplay_input(): return false
	var action := _resolve_value(value)
	if action.is_empty(): return false
	physical.action = action
	last_device = "controller" if value.device >= 0 else "keyboard_mouse"
	if not _logical.has(action):
		_serial += 1
		_logical[action] = {"contributors":{}, "hold":_serial}
		if not _append(action,"started",_serial,value.device): return true
	_logical[action].contributors[id] = true
	return true

func _release(id: String) -> void:
	_native_directions.erase(id)
	if not _physical.has(id): return
	var physical: Dictionary = _physical[id]
	_physical.erase(id)
	var action: String = physical.action
	if action == "attack" and not _book_attack.is_empty():
		if _book_attack.logical.contributors.erase(id): _book_attack.release_device = physical.device
		return
	if not _logical.has(action): return
	_logical[action].contributors.erase(id)
	if _logical[action].contributors.is_empty():
		var hold: int = _logical[action].hold
		_logical.erase(action)
		_append(action,"released",hold,physical.device)

func _append(action: String, kind: String, hold: int, device: int) -> bool:
	if _queue.size() == CAPACITY:
		var report := {"reason":"Logical input overflow; unfinished input cancelled. Release and press again.", "capacity":CAPACITY, "pending_edges":_queue.size(), "delivered_edges":delivered_edges, "rejected_edge":{"action":action,"kind":kind,"hold":hold}}
		invalidate("overflow")
		failure.emit(report)
		return false
	_edge_serial += 1
	_queue.append({"action":action,"kind":kind,"hold":hold,"device":device,"sequence":_edge_serial,"session":core.gates.session,"context":windows.context_generation,"epoch":_epoch})
	return true

func pending_count() -> int:
	return _queue.size()

func context_current(edge: Dictionary) -> bool:
	_synchronize()
	return core.gates.gameplay_input() and edge.get("session") == core.gates.session and edge.get("context") == windows.context_generation and edge.get("epoch") == _epoch

func context_ticket() -> Dictionary:
	_synchronize()
	return {"session":core.gates.session,"context":windows.context_generation,"epoch":_epoch}

func held(action: String) -> bool:
	return core.gates.gameplay_input() and _logical.has(action)

## Continuous Hold gait resumes under the same context rules as directions;
## discrete Toggle edges remain quarantined after cancellation.
func continuous_held(action: String) -> bool:
	if action not in ["run","sneak","backward","crouch"] or not core.gates.gameplay_input(): return false
	for value: Dictionary in _physical.values():
		if value.action == action and (value.device == -1 or (value.device == selected_controller and not disconnect_pending())): return true
	return false

func deliver(consumer: Callable) -> Array[Dictionary]:
	_synchronize()
	if not _book_attack.is_empty(): _resume_book_attack()
	var outcomes: Array[Dictionary] = []
	if _delivering or not core.gates.gameplay_input(): return outcomes
	_delivering = true
	# Bound the batch at entry. Reentrant capture belongs to the next update.
	var remaining := _queue.size()
	var batch_epoch := _epoch
	var cutoff := -1 if _queue.is_empty() else int(_queue.back().sequence)
	while remaining > 0 and not _queue.is_empty() and core.gates.gameplay_input() and batch_epoch == _epoch and _queue.front().sequence <= cutoff:
		remaining -= 1
		var edge: Dictionary = _queue.pop_front()
		if edge.epoch != _epoch: break
		if edge.kind == "started": _delivered_holds[edge.hold] = edge.duplicate(true)
		else: _delivered_holds.erase(edge.hold)
		delivered_edges += 1
		var result: Variant = consumer.call(edge.duplicate(true))
		outcomes.append({"edge":edge,"result":result})
		_synchronize() # A consumer may open a window or retire the session.
	_delivering = false
	return outcomes

static func radial(value: Vector2, deadzone: float) -> Vector2:
	var magnitude := minf(value.length(),1.0)
	if magnitude <= deadzone or is_equal_approx(magnitude,deadzone): return Vector2.ZERO
	return value.normalized() * ((magnitude-deadzone)/(1.0-deadzone))

func stick(look: bool) -> Vector2:
	if not core.gates.gameplay_input(): return Vector2.ZERO
	var pair: int = _analog.look_pair if look else _analog.movement_pair
	if _native_sticks.has(pair): return Vector2.ZERO
	var x := JOY_AXIS_LEFT_X if pair == 0 else JOY_AXIS_RIGHT_X
	var y := JOY_AXIS_LEFT_Y if pair == 0 else JOY_AXIS_RIGHT_Y
	var value := Vector2(_axes.get(x,0.0) if _accepted_axes.get(x,false) else 0.0,_axes.get(y,0.0) if _accepted_axes.get(y,false) else 0.0)
	if _analog.look_invert if look else _analog.movement_invert: value.y = -value.y
	return radial(value,look_deadzone if look else movement_deadzone)

func movement() -> Vector2:
	if not core.gates.gameplay_input(): return Vector2.ZERO
	# Continuous movement can resume from still-held physical directions without
	# regenerating a discrete started edge in the replacement context.
	var directions: Dictionary = {}
	for identity in _physical:
		if _native_directions.has(identity): continue
		var value: Dictionary = _physical[identity]
		if value.device == -1 and value.action in ["forward","backward","strafe_left","strafe_right"]:
			directions[value.action] = true
	if not directions.is_empty():
		return Vector2(int(directions.has("strafe_right"))-int(directions.has("strafe_left")),int(directions.has("backward"))-int(directions.has("forward"))).limit_length()
	return stick(false)

func keyboard_look() -> Dictionary:
	var directions := {}
	if core.gates.gameplay_input():
		for value: Dictionary in _physical.values():
			if value.device == -1 and value.accepted and value.epoch == _epoch and value.action in ["turn_left","turn_right","look_up","look_down"]:
				directions[value.action] = true
	return {"held":not directions.is_empty(), "value":Vector2(int(directions.has("turn_right"))-int(directions.has("turn_left")),int(directions.has("look_down"))-int(directions.has("look_up")))}

func _keyboard_movement_held() -> bool:
	for value: Dictionary in _physical.values():
		if value.device == -1 and value.action in ["forward","backward","strafe_left","strafe_right"]: return true
	return false

func controllers() -> Array:
	return _connected.keys().duplicate()

func select_controller(device: int) -> bool:
	if device != -1 and not _connected.has(device): return false
	if device == selected_controller: return true
	invalidate("controller selection changed")
	_clear_controller()
	# Activity belongs to the outgoing controller, not a newly selected idle one.
	if last_device == "controller": last_device = ""
	selected_controller = device
	_prime_controller()
	controller_changed.emit()
	return true

func _clear_controller() -> void:
	_axes.clear()
	_accepted_axes.clear()
	_trigger_down.clear()
	for id: String in _physical.keys():
		if _physical[id].device >= 0: _physical.erase(id)

func connection_changed(device: int, connected: bool) -> void:
	if connected:
		_connected[device] = true
		if device == selected_controller: _prime_controller()
	else:
		_connected.erase(device)
		if device == selected_controller:
			_cancel_controller()
			_clear_controller()
			if last_device == "controller" and _disconnect_hold == 0 and not core.gates.session.is_empty():
				_disconnect_hold = core.gates.acquire(DISCONNECT_OWNER,core.gates.session,["simulation","input"])
	controller_changed.emit()

func _cancel_controller() -> void:
	var affected: Dictionary = {}
	if not _book_attack.is_empty():
		var contributors: Dictionary = _book_attack.logical.contributors
		var affected_draw: bool = contributors.is_empty() and _book_attack.get("release_device",-1) >= 0
		for id: String in contributors:
			if _physical[id].device >= 0: affected_draw = true
		if affected_draw: invalidate("selected controller disconnected")
	for edge: Dictionary in _queue:
		if edge.device >= 0: affected[edge.hold] = true
	for physical: Dictionary in _physical.values():
		if physical.device >= 0 and _logical.has(physical.action):
			affected[_logical[physical.action].hold] = true
	var pending: Array = []
	var delivered: Array = []
	for index in range(_queue.size()-1,-1,-1):
		if affected.has(_queue[index].hold): pending.push_front(_queue.pop_at(index))
	for hold: int in affected:
		if _delivered_holds.has(hold):
			delivered.append(_delivered_holds[hold])
			_delivered_holds.erase(hold)
	for action: String in _logical.keys():
		if affected.has(_logical[action].hold): _logical.erase(action)
	if not pending.is_empty() or not delivered.is_empty():
		cancelled.emit({"reason":"selected controller disconnected","pending":pending,"delivered_unfinished":delivered})

func _prime_controller() -> void:
	# Quarantine hardware buttons already down at explicit selection/reconnection.
	# No synthetic gameplay start, even if the backend emits no new down event.
	if not Input.get_connected_joypads().has(selected_controller): return
	for button in JOY_BUTTON_MAX:
		if Input.is_joy_button_pressed(selected_controller,button):
			_observe_value({"kind":"button","code":button,"location":0,"device":selected_controller,"pressed":true,"echo":false})
	for axis: int in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		var down := Input.get_joy_axis(selected_controller,axis) > 0.45
		_trigger_down[axis] = down
		if down: _observe_value({"kind":"trigger","code":axis,"location":0,"device":selected_controller,"pressed":true,"echo":false})
	# Even when selection is already eligible these observed holds are not fresh.
	for value: Dictionary in _physical.values():
		if value.device >= 0: value.accepted = true

func reconcile_focus_return() -> void:
	# A backend may omit ups while unfocused. Remove physically released
	# quarantined identities without manufacturing a logical release.
	for id: String in _physical.keys():
		var value: Dictionary = _physical[id]
		var down := true
		match value.kind:
			"key": down = Input.is_physical_key_pressed(value.code)
			"mouse": down = Input.is_mouse_button_pressed(value.code)
			"button": down = Input.is_joy_button_pressed(value.device,value.code)
			"trigger": down = Input.get_joy_axis(value.device,value.code) > 0.45
		if not down: _physical.erase(id)
	_prime_controller()

func disconnect_pending() -> bool:
	return _disconnect_hold != 0

func continue_controller() -> bool:
	if not _connected.has(selected_controller) or _disconnect_hold == 0: return false
	invalidate("explicit controller continuation")
	_release_disconnect()
	return true

func continue_keyboard() -> void:
	select_controller(-1)
	last_device = "keyboard_mouse"
	_release_disconnect()

func _release_disconnect() -> void:
	if _disconnect_hold == 0: return
	var token := _disconnect_hold
	_disconnect_hold = 0
	core.gates.release(token,DISCONNECT_OWNER)
	controller_changed.emit()

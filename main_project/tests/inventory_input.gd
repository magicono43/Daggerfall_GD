extends RefCounted
## The controlled equipment case delivers synchronously. Ordinary PH uses the
## viewport and the next physics update. Exercise both with the same B binding.

static func direct_press(ui: RefCounted) -> bool:
	var opening := InputEventKey.new()
	opening.physical_keycode = KEY_B
	opening.keycode = KEY_B
	opening.pressed = true
	ui.action_input.observe(opening)
	var accepted: bool = ui.action_input.accept(opening)
	ui.deliver_input()
	opening.pressed = false
	ui.action_input.observe(opening)
	return accepted

static func snapshot(host: Control) -> Dictionary:
	var ui: RefCounted = host.session_shell
	var gates: RefCounted = ui.core.gates
	return {"native":host.get_window().has_focus() if DisplayServer.get_name() != "headless" else null,
		"mode":DisplayServer.window_get_mode(),"cursor":Input.mouse_mode,
		"focus_token":ui._focus_hold,"holds":gates._holds.duplicate(true),
		"input":gates.gameplay_input(),"simulation":gates.simulation(),
		"window":ui.windows.top().get("window",""),"pending":ui.action_input.pending_count(),
		"delivered":ui.action_input.delivered_edges}

# A ready session can still be backgrounded. Wait only for the real focus
# transition. Never clear a hold to make a synthetic shortcut eligible.
static func wait_for_window(host: Control, focused: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	var deadline := Time.get_ticks_msec()+5000
	while host.get_window().has_focus() != focused and Time.get_ticks_msec() < deadline:
		await host.get_tree().process_frame

static func eligible(state: Dictionary) -> bool:
	return state.native != false and state.focus_token == 0 and state.input and state.window.is_empty()

static func prepare(t: RefCounted, host: Control) -> bool:
	var trace := {"entry":snapshot(host)}
	t.observations.inventory_input = trace
	await wait_for_window(host,true)
	trace.before = snapshot(host)
	if not eligible(trace.before):
		t.check("Inventory setup requires focused gameplay input",true,false)
		return false
	if not host.fixture.get("check_focus",false): return true

	# The rendered launcher hands focus to a separate native window. The
	# headless version exercises the same application notifications explicitly.
	var native := DisplayServer.get_name() != "headless"
	if native:
		t.write(t.sandbox.path_join("focus-ready"),"ready")
		await wait_for_window(host,false)
	else:
		host.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	trace.out = snapshot(host)
	var blocked: bool = trace.out.native != true and trace.out.focus_token != 0 and not trace.out.input and not trace.out.simulation
	t.check("focus loss blocks gameplay input and simulation",true,blocked)
	if blocked:
		if host.fixture.stage == "item-use-refusal":
			trace.accepted = direct_press(host.session_shell)
		else:
			await t.press(KEY_B)
		trace.blocked = snapshot(host)
		blocked = not trace.get("accepted",false) and trace.blocked.window.is_empty() and trace.blocked.pending == 0 \
			and trace.blocked.delivered == trace.before.delivered and trace.blocked.holds == trace.out.holds
		t.check("background B cannot open or queue Inventory",true,blocked)
	if native:
		t.write(t.sandbox.path_join("focus-return"),"done")
		await wait_for_window(host,true)
	else:
		host.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	await host.get_tree().physics_frame
	await host.get_tree().process_frame
	trace.returned = snapshot(host)
	var resumed: bool = eligible(trace.returned) and trace.returned.holds == trace.before.holds \
		and trace.returned.delivered == trace.before.delivered and trace.returned.pending == 0
	t.check("focus return releases only its own hold without replay",true,resumed)
	return blocked and resumed

static func check_open_menu(t: RefCounted, host: Control) -> void:
	var ui: RefCounted = host.session_shell
	var layer: String = ui.inventory_view.layer
	var before := snapshot(host)
	host.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var lost := snapshot(host)
	host.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	await host.get_tree().process_frame
	var restored := snapshot(host)
	t.observations.inventory_input.menu = restored
	t.check("focus return preserves Inventory and its independent hold",true,
		lost.focus_token != 0 and ui.inventory_view.active() and ui.inventory_view.layer == layer \
		and restored.holds == before.holds and not restored.input and not restored.simulation)

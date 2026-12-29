extends "res://tests/ph_geometry_cases.gd"
## Real PH/input/view/COMBAT; scoped simulation hold controls phase timing only.
var gesture_clock_hold := 0
var gesture_scope := ""
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-attack-look-v1"; return r
func send_input(event: InputEvent) -> void:
	host.get_viewport().push_input(event); shell.deliver_input()
func attack_button(down: bool) -> void:
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = down; event.position = host.get_viewport_rect().get_center(); send_input(event)
func motion(delta: Vector2) -> void:
	var event := InputEventMouseMotion.new(); event.relative = delta; event.position = host.get_viewport_rect().get_center(); send_input(event)
func look() -> void:
	shell.view.advance(1.0/60); shell.view.advance(1.0/60)
func phase_attack() -> Dictionary: return core.player_combat.projection().attack
func tick(seconds := 0.01) -> void:
	core.gates.release(gesture_clock_hold,"attack-look-review")
	var settled: bool = shell.advance_calendar(seconds)
	gesture_clock_hold = core.gates.acquire("attack-look-review",gesture_scope,["simulation"])
	check("controlled real owner interval settles",true,settled)
func finish_swing() -> void:
	for i in 10:
		if phase_attack().is_empty(): return
		tick(0.1)
	check("ordinary swing finishes",true,phase_attack().is_empty())
func set_mode(value: String, smoothing := true) -> void:
	var controls: RefCounted = host.controller.controls
	controls.begin(); controls.set_response({"melee_mode":value,"mouse_smoothing":smoothing})
	check("actual Controls apply: "+value,true,controls.apply().applied)
func start_swing() -> String:
	attack_button(true); motion(Vector2(100,0)); tick()
	check("ordinary gesture starts a windup","windup",phase_attack().get("phase"))
	var id: String = phase_attack().get("id",""); attack_button(false); look(); return id
func phase_hold(label: String) -> void:
	attack_button(true)
	check(label+" fresh hold reserves mouse",false,shell.player_combat_input._mouse_token.is_empty())
	var facing: Vector2 = shell.view.facing; var camera: Vector3 = shell.view_camera.rotation
	motion(Vector2(100,30)); look()
	check(label+" held drag leaves facing fixed",facing,shell.view.facing)
	check(label+" held drag leaves actual camera fixed",camera,shell.view_camera.rotation)
	check(label+" ineligible drag is not accumulated",0,shell.player_combat_input._samples.size())
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	host.controller.select_folder(fixture.classic_source)
	check("complete ordinary PH composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	start_scenario(); await wait_entry(); await frames(5)
	check("real gameplay is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	gesture_scope = core.snapshot().session
	gesture_clock_hold = core.gates.acquire("attack-look-review",gesture_scope,["simulation"])
	set_mode("gesture")
	var ready := InputEventKey.new(); ready.physical_keycode = KEY_X; ready.keycode = KEY_X; ready.pressed = true; send_input(ready); ready.pressed = false; send_input(ready)
	check("documented Ready Weapon draws",true,core.player_combat.readiness().visible)
	look(); var initial: Vector2 = shell.view.facing; motion(Vector2(30,0)); look()
	check("free mouse look actually moves camera",true,initial != shell.view.facing)
	attack_button(true); var captured: Vector2 = shell.view.facing; look(); look()
	check("capture entry clears existing smoothing tail",captured,shell.view.facing)
	attack_button(false); look()
	var id := start_swing(); var serial: int = core.player_combat._serial
	phase_hold("windup")
	check("repress cannot replace progressing attack",id,phase_attack().get("id"))
	if stage == "baseline":
		attack_button(false); finish_swing()
	else:
		var current := phase_attack()
		tick((current.marker_ns-current.elapsed_ns+1000000)/1e9)
		check("actual commitment reaches recovery","recovery",phase_attack().get("phase"))
		attack_button(false); look(); phase_hold("recovery")
		finish_swing(); tick()
		check("recovery motion cannot queue a new attack",serial,core.player_combat._serial)
		check("held capture survives ordinary recovery",false,shell.player_combat_input._mouse_token.is_empty())
		motion(Vector2(-100,0)); tick()
		check("fresh post-recovery motion starts next swing",serial+1,core.player_combat._serial)
		attack_button(false); look(); captured = shell.view.facing; look(); look()
		check("released capture never replays discarded drag",captured,shell.view.facing)
		motion(Vector2(30,0)); look()
		check("release restores looking during animation",true,captured != shell.view.facing)
		finish_swing(); var automatic: int = core.player_combat._serial
		set_mode("press",false); attack_button(true); attack_button(false)
		check("press-once still starts normally",automatic+1,core.player_combat._serial)
		look() # Settle the existing post-settings input fence before new motion.
		attack_button(true); captured = shell.view.facing; motion(Vector2(30,0)); look()
		check("press-once unavailable press does not capture",true,shell.player_combat_input._mouse_token.is_empty())
		check("press-once preserves mouse look",true,captured != shell.view.facing)
		attack_button(false); finish_swing(); set_mode("gesture")
		id = start_swing(); phase_hold("before UI")
		shell.pause(); shell.render()
		check("UI context releases gesture capture",true,shell.player_combat_input._mouse_token.is_empty() and shell.view._gestures.is_empty())
		shell.windows.close(shell.windows.top().id); shell.render(); look(); motion(Vector2(100,0)); tick()
		check("held button cannot reacquire after UI",true,shell.player_combat_input._mouse_token.is_empty())
		check("UI interruption did not replace admitted attack",id,phase_attack().get("id"))
		attack_button(false); phase_hold("before settings")
		set_mode("press")
		check("mode change releases captured motion",true,shell.player_combat_input._mouse_token.is_empty() and shell.player_combat_input._stick_token.is_empty())
		attack_button(false); finish_swing(); set_mode("gesture")
		id = start_swing()
		var actions: RefCounted = shell.action_input
		actions.connection_changed(77,true); actions.select_controller(77)
		var joy := InputEventJoypadButton.new(); joy.device = 77; joy.button_index = 3; joy.pressed = true; send_input(joy)
		check("controller fresh hold during swing reserves stick",false,shell.player_combat_input._stick_token.is_empty())
		captured = shell.view.facing
		var axis := InputEventJoypadMotion.new(); axis.device = 77; axis.axis = JOY_AXIS_RIGHT_X; axis.axis_value = 1; send_input(axis); look()
		check("reserved controller stick cannot rotate camera",captured,shell.view.facing)
		tick(); finish_swing(); var count: int = core.player_combat._serial
		tick(); check("ineligible held deflection cannot attack",count,core.player_combat._serial)
		axis.axis_value = 0; send_input(axis); tick(); axis.axis_value = 1; send_input(axis); tick()
		check("fresh neutral/deflection works after recovery",count+1,core.player_combat._serial)
		axis.axis_value = 0; send_input(axis); joy.pressed = false; send_input(joy)
		check("controller release clears its reservation",true,shell.player_combat_input._stick_token.is_empty())
		actions.connection_changed(77,false); actions.select_controller(-1)
		if actions.disconnect_pending(): actions.continue_keyboard()
		finish_swing()
		if DisplayServer.get_name() != "headless": await capture(host,"attack-look-review")
		# Repeat is deliberately armed by its press, unlike a gesture.
		set_mode("repeat",false)
		var before_repeat: int = core.player_combat._serial
		attack_button(true)
		check("repeat starts immediately",before_repeat+1,core.player_combat._serial)
		check("repeat never reserves the mouse",true,shell.view._gestures.is_empty())
		for i in 12:
			if core.player_combat._serial != before_repeat+1: break
			tick(0.1)
		check("repeat fires once on readiness without motion",before_repeat+2,core.player_combat._serial)
		attack_button(false)
		finish_swing()
		tick()
		check("release disarms repeat",before_repeat+2,core.player_combat._serial)
	core.gates.release(gesture_clock_hold,"attack-look-review")
	await return_title()
	check("retirement leaves no look reservations",true,shell.view._gestures.is_empty() and shell.view._stick_reservations.is_empty())
	return result()

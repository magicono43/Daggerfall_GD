extends "res://tests/text_cases.gd"
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	var controls: RefCounted = shell.controller.controls
	var response: Dictionary = controls.effective().response
	check("player fresh process retains melee mode","repeat",response.melee_mode)
	check("player fresh process retains sensitivity",1.5,response.gesture_sensitivity)
	check("player fresh process retains bow preference",true,response.left_hand_bows)
	check("player fresh process no active character","",shell.session_shell.core.snapshot().session)
	shell.session_shell.render()
	check("player fresh process applies bow policy",true,shell.session_shell.core.player_combat.left_hand_bows)
	check("player fresh process no restored physical hold",false,shell.session_shell.action_input.held("attack"))
	var ok := true
	for entry in checks: ok = ok and preload("res://scripts/data/actor_input_formats.gd").equal_input(entry.expected,entry.actual)
	return {"ok":ok,"checks":checks,"count":checks.size(),"fixture":fixture.fixture,"engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"inputs":fixture.inputs}

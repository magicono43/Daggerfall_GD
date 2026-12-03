extends "res://tests/m2_presentation_cases.gd"
## Current real rat/player death course; no old encounter history assertions.
## Optional death-video absence is an explicit controlled presentation input.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	host.set_physics_process(false)
	host.controller.select_folder(fixture.classic_source)
	check("P5 defeat complete ordinary composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	select_control("Start M2 Encounter"); await wait_entry()
	check("P5 defeat ordinary encounter ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var scope: String = core.snapshot().session
	for index in 6000:
		if core.snapshot().status == "dead" or not core.gates.simulation(): break
		await tick()
	check("P5 actual rat attacks defeat player","dead",core.snapshot().status)
	if core.snapshot().status != "dead": observations.failure = {"state":core.snapshot(),"health":core.actors.vital_projection(scope,core.player_actor),"message":shell.message}; return result()
	check("P5 actual CHAR death retains zero health",true,core.actors.vital_projection(scope,core.player_actor).get("zero_health",false))
	check("P5 existing death audio submitted","submitted",shell.death_view.audio.outcome)
	var source: Dictionary = shell.local_audio.voices.get("player-death",{})
	check("P5 death alert uses non-spatial presentation clock",true,not source.is_empty() and source.node is AudioStreamPlayer and source.presentation_clock)
	check("P5 dead simulation remains gated",false,core.gates.simulation())
	var count: int = shell.local_audio.submissions
	shell.death_view.observe({"session":scope,"actor":core.player_actor,"phase":"dead"})
	check("P5 repeated death notification does not replay",count,shell.local_audio.submissions)
	shell.render()
	check("P5 death/recovery presentation remains visible",true,shell.death_view.is_visible_in_tree() or host.panel.is_visible_in_tree())
	if DisplayServer.get_name() != "headless": await capture(host,"p5-actual-player-defeat")
	# Same production nullable optional-video boundary; no successful video is
	# fabricated and no gameplay owner or source bytes are replaced.
	var video: Control = shell.video_playback
	shell.video_playback = null
	observations.optional_video = "controlled unavailable observer; existing Failed-to-menu policy"
	shell.death_view.advance(3.1)
	await wait_entry()
	shell.video_playback = video
	shell.render()
	check("P5 existing optional-video bypass reaches title",true,core.snapshot().session.is_empty() and not core.busy())
	check("P5 defeat retirement releases all local playback",true,shell.local_audio.voices.is_empty() and shell.local_audio.diagnostics.is_empty())
	select_control("Start M2 Encounter"); await wait_entry()
	check("P5 re-entry after defeat remains usable",true,core.snapshot().ready and core.snapshot().session != scope)
	await return_title()
	shell.request_quit(); shell.render()
	if is_instance_valid(button("Discard and Quit")): select_control("Discard and Quit")
	return result()

extends "res://tests/m2_presentation_cases.gd"
## Three narrow pre-menu P5 failures, independently launched with the complete
## current adapter composition. No invalid input reaches an active session.
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	host.set_physics_process(false)
	configure_content()
	var root: String = host.controller.mods.root.path_join("Mods/P5Audio")
	match stage:
		"audio-invalid-routing":
			write(root.path_join("routing.json"),JSON.stringify({"domain":"av.local-audio","path":"profiles","operation":"patch","entries":[{"id":"world-impact","value":{"routing":"screen-space-guess"}}]}))
		"audio-invalid-resource":
			var file := FileAccess.open(root.path_join("shared.wav.bytes"),FileAccess.WRITE); file.store_buffer(PackedByteArray([0,1,2,3])); file.close()
		"audio-invalid-reference":
			write(host.controller.mods.root.path_join("Overrides/p5-missing.json"),JSON.stringify({"domain":"move.feedback","path":"policy","operation":"patch","entries":[{"id":"player","value":{"audio":{"step":"missing-profile","landing":"player-landing","splash":"player-landing"}}}]}))
	var started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	var prepared: Dictionary = host.controller.prepared_content
	check("P5 invalid selected content rejects publication "+stage,false,prepared.ok)
	check("P5 invalid cue cannot publish DATA",-1,host.controller.providers.definitions.content_ticket())
	check("P5 rejection constructs no session",true,core.snapshot().session.is_empty() and not core.snapshot().ready and core.enemies._actors.is_empty())
	var issues := []
	for issue: Dictionary in prepared.get("issues",[]).slice(0,8): issues.append({"reason":issue.get("reason",""),"source":issue.get("source",""),"target":issue.get("target","")})
	observations.rejection = {"stage":stage,"kind":prepared.get("kind",""),"reason":prepared.get("reason",""),"issues":issues,"complete_composition_prepare_usec":Time.get_ticks_usec()-started}
	return result()

extends "res://tests/ph_rat_frame_cases.gd"
## Real managed package, malformed atomic rejection, loose precedence and MOVE.
func before_population_prepare(fixture: Dictionary) -> bool:
	if not super.before_population_prepare(fixture): return false
	var package := manifest("turning.review")
	package.capabilities = ["data.npc-movement-v1"]; package.content = ["policy.json"]
	var folder: String = host.controller.mods.root.path_join("Mods/TurningReview")
	write(folder.path_join("mod.json"),JSON.stringify(package))
	var file: String = folder.path_join("policy.json")
	var envelope := {"domain":"npc.movement","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"turning":{"step_degrees":0.0,"interval_ns":125000000}}}]}
	write(file,JSON.stringify(envelope))
	write(host.controller.mods.root.path_join("Overrides/turning-loose.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"turning":{"interval_ns":50000000}}}]}))
	host.controller.mods.rescan(); host.controller.mods.edit("turning.review","toggle")
	host.controller.select_folder(fixture.classic_source)
	check("atomic publication rejects zero turning step",false,host.controller.prepared_content.ok)
	check("invalid turning publishes no partial profile",false,host.controller.providers.definitions.query("npc.movement","profiles","stock").ok)
	observations.turning_rejection = host.controller.prepared_content.get("issues",[])
	envelope.entries[0].value.turning.step_degrees = 10.0
	write(file,JSON.stringify(envelope)); host.controller.mods.rescan()
	return true
func population_gameplay() -> void:
	var read: Dictionary = core.actors.definitions.query("npc.movement","profiles","stock")
	check("repaired package and loose override publish",true,read.ok)
	if not read.ok: return
	check("managed turning step reaches published profile",10.0,read.record.value.turning.step_degrees)
	check("loose interval overrides managed interval",50000000,read.record.value.turning.interval_ns)
	observations.turning_winner = read.record.winner
	await super.population_gameplay()
	var steps := []
	for sample: Dictionary in physics_samples:
		for value: float in sample.heading_steps.values():
			if value > 0.05: steps.append(value)
	check("actual MOVE applies authored turning steps",true,not steps.is_empty())
	check("actual authored step remains bounded",true,not steps.is_empty() and steps.max() <= 10.001)

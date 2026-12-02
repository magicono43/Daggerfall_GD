extends "res://tests/m2_encounter_cases.gd"
## Real entry and physical intervals. Frequent ordinary owner settlement models
## actor-write boundaries; no receipt/count/health/pose is edited to reach capacity.
var selected_stage := ""
func run(h: Control, fixture: Dictionary) -> Dictionary:
	selected_stage = fixture.stage
	var selected := fixture.duplicate(true)
	if fixture.stage == "encounter-retention-reader": selected.stage = "encounter-reader"
	return await super.run(h,selected)
func result() -> Dictionary:
	var r := super.result(); r.stage = selected_stage; return r
func appearance_check(opponent: String, _expected: float) -> void:
	var read: Dictionary = core.actors.definitions.query("av.enemy-visuals","catalog","rat")
	check("retention uses actual shipped appearance",true,read.ok and shell.enemy_visuals.instances.has(opponent) and shell.enemy_visuals.instances[opponent].profile.value.scale == read.record.value.scale)
func encounter_probe(opponent: String) -> bool:
	# Retain a real jump event across multiple plain-ground checkpoints too.
	await tick(2)
	key(KEY_SPACE,true); await tick(2); key(KEY_SPACE,false); await tick(26)
	shell.ground.retry_activity()
	check("fresh real jump established before retention run",true,shell.ground._jump_sequence > 0 and not core.actors._actors.player.record.activity.events.is_empty())
	# The shared cold-combat continuation checks expect a genuinely readied source.
	key(KEY_X,true); await tick(); key(KEY_X,false); await tick(12)
	face_enemy(opponent); await punch()
	var initial: Dictionary = core.actors.ground_capabilities(core.snapshot().session,"player")
	var settled := 0
	var first := {}
	var checkpoint_times := []
	var prefix_count := 0
	for i in 4200:
		await tick(1,0.001)
		if not core.gates.simulation(): break
		var started := Time.get_ticks_usec()
		var receipt: Dictionary = shell.ground.retry_activity()
		if not receipt.get("ok",false): break
		var elapsed := Time.get_ticks_usec()-started
		if first.is_empty(): first = core.provider.motion._acknowledged.duplicate(true)
		var prefix: Dictionary = core.actors._actors.player.record.activity.get("checkpoint",{})
		if prefix.get("count",0) != prefix_count:
			prefix_count = prefix.count; checkpoint_times.append(elapsed)
		settled += 1
	observations.retention = {"settled":settled,"message":shell.message,"ground":shell.ground.reason,"capability":core.actors.ground_capabilities(core.snapshot().session,"player"),"initial":initial,"time_proofs":core.provider.motion._proofs.size(),"checkpoint_usec":checkpoint_times}
	check("sustained real performed activity passes former 4096 boundary",4200,settled)
	check("sustained encounter remains playable",true,core.snapshot().ready and core.gates.simulation())
	if settled != 4200: return true
	check("settled TIME proofs stay bounded",0,core.provider.motion._proofs.size())
	check("settled MOVE revision proofs retire",0,shell.ground._captured_revisions.size())
	check("derived CHAR receipt index stays bounded",true,core.actors.activity.ground_hashes.get(core.snapshot().session+"/player",{}).size() < 256)
	check("CHAR acknowledged prefix retired old plain segments",true,prefix_count >= 4000 and core.actors.ground_capabilities(core.snapshot().session,"player").activity_count < 256)
	var current: Dictionary = core.actors._actors.player.record
	check("real jump event receipt remains retained",true,not current.activity.events.is_empty())
	var before: Dictionary = core.actors.ground_capabilities(core.snapshot().session,"player")
	var draws: Dictionary = core.randomness.snapshot().sources.duplicate(true)
	var owners := {"motion":shell.ground,"interval":core.provider.motion,"traits":core.provider.motion.traits}
	check("retired exact request cannot replay costs", "retired_activity",core.actors.activity_intake(owners,first.request).kind)
	var changed: Dictionary = first.request.duplicate(true); changed.revision = before.revision
	check("changed retired request cannot be readmitted","retired_activity",core.actors.activity_intake(owners,changed).kind)
	var recent: Dictionary = core.provider.motion._acknowledged.duplicate(true)
	check("retained exact retry still returns original outcome",recent.result,core.actors.activity_intake(owners,recent.request))
	check("wrong checkpoint owner rejects",false,core.actors.checkpoint_ground_activity(core.provider,core.provider.motion,recent.request,recent.result).ok)
	var bad: Dictionary = recent.result.duplicate(true); bad.after += 1
	check("changed TIME acknowledgement rejects",false,core.provider.motion.acknowledge_ground(shell.ground,recent.request,bad).ok)
	check("retries consume no additional RNG",draws,core.randomness.snapshot().sources)
	await tick(1,0.001)
	var pending: Dictionary = shell.ground._pending.duplicate(true)
	check("old acknowledgement cannot retire newer performed custody",false,core.actors.checkpoint_ground_activity(shell.ground,core.provider.motion,recent.request,recent.result).ok)
	check("newer performed request remains exact",pending,shell.ground._pending)
	check("newer TIME proof remains retained",true,core.provider.motion._proofs.has(pending.operation))
	check("pending real interval still settles",true,shell.ground.retry_activity().ok)
	check("same actor remains living",true,core.actors.vital_projection(core.snapshot().session,opponent).current.health > 0)
	check("real long-run attack history remains",true,not core.combat._outcomes.is_empty())
	check("long-run save boundary settles",true,await settle_play_boundary())
	var identity := await save_named("Sustained activity checkpoint")
	check("long-run generation commits",true,not identity.is_empty())
	if identity.is_empty(): observations.char_failure = core.actors.persistence.capture_records(core.provider,core.snapshot().session); return true
	var state := melee_snapshot()
	for owner in ["actor","world","movement","time","item","rules","npc"]: check("long-run settled "+owner,true,state[owner].get("ok",false))
	var malformed: Dictionary = state.actor.payload.duplicate(true)
	malformed.records.player.record.activity.checkpoint.fatigue_remainder = 60000000
	check("invalid checkpoint arithmetic rejects",false,core.actors.persistence.save_validate(malformed).ok)
	malformed = state.actor.payload.duplicate(true); malformed.records.player.record.activity.checkpoint.through = int(state.movement.payload.ground.clock.serial)+1
	var payloads := {"base/character":malformed,"base/world":state.world.payload,"base/npc":state.npc.payload,"base/movement":state.movement.payload}
	check("checkpoint operation high-water cannot exceed saved TIME serial",false,shell.placement.persistence.save_validate_links(payloads).ok)
	write(sandbox.path_join("p3-expected.json"),Bundle.json_bytes({"identity":identity,"state":state,"opponent":opponent}).get_string_from_utf8())
	return true

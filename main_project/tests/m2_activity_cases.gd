extends "res://tests/m2_encounter_cases.gd"
## New current-state activity checks, followed by actual stock play/save and a
## separate process. No old-format migration or historical retention tests.
var selected_stage := ""
func run(h: Control, fixture: Dictionary) -> Dictionary:
	selected_stage = fixture.stage
	var selected := fixture.duplicate(true)
	selected.stage = "encounter-reader" if selected_stage == "activity-reader" else "encounter-entry"
	return await super.run(h,selected)
func result() -> Dictionary:
	var r := super.result(); r.stage = selected_stage; return r
func before_encounter() -> Dictionary:
	if selected_stage == "activity-reader": return {}
	return await preload("res://tests/ordinary_activity_cases.gd").new().run(self,host)
func appearance_check(opponent: String, _expected: float) -> void:
	var read: Dictionary = core.actors.definitions.query("av.enemy-visuals","catalog","rat")
	check("new activity save uses shipped appearance",true,read.ok and shell.enemy_visuals.instances.has(opponent) and shell.enemy_visuals.instances[opponent].profile.value.scale == read.record.value.scale)
func encounter_probe(opponent: String) -> bool:
	var scope: String = core.snapshot().session
	await tick(2)
	key(KEY_SPACE,true); await tick(2); key(KEY_SPACE,false); await tick(26)
	check("real jump has current event cursor",shell.ground._jump_sequence,core.actors._actors.player.record.activity.last_events.jump)
	check("real jump event charged",true,core.actors.activity_projection(scope,"player").practice.jumping > 0)
	key(KEY_A,true); await tick(8); key(KEY_A,false); await tick(2)
	key(KEY_D,true); await tick(8); key(KEY_D,false); await tick(2)
	key(KEY_X,true); await tick(); key(KEY_X,false); await tick(12)
	face_enemy(opponent); await punch()
	check("actual gameplay still advances",true,core.snapshot().ready and core.gates.simulation())
	check("actual living opponent remains",true,core.actors.vital_projection(scope,opponent).current.health > 0)
	check("settled living combat boundary",true,await settle_play_boundary())
	# An owner snapshot cannot erase an already-performed physical interval.
	await tick()
	shell.pause(); shell.render()
	if not shell.ground._pending.is_empty(): check("unsettled owner capture rejects",false,core.actors.persistence.capture_records(core.provider,scope).ok)
	check("actual activity preparation settles",true,shell.ground.prepare_save_capture(scope).ok)
	var air_state: Dictionary = shell.ground.capture_air_state()
	check("current physical snapshot remains usable",true,air_state.ok)
	if air_state.ok:
		check("physical snapshot has no completed jump cost",false,air_state.has("jump_result"))
		var stale: Dictionary = air_state.duplicate(true); stale.actor_revision -= 1
		check("physical snapshot cannot rewind CHAR",false,shell.ground.restore_air_state(stale).ok)
		var accounting: Dictionary = core.actors.activity_projection(scope,"player")
		check("exact current physical snapshot restores",true,shell.ground.restore_air_state(air_state).ok)
		check("physical restore does not replay activity",accounting,core.actors.activity_projection(scope,"player"))
	var identity := await save_named("Current activity state")
	check("new-format actual generation commits",true,not identity.is_empty())
	if identity.is_empty(): observations.failure = shell.message; return true
	var saved := melee_snapshot()
	for owner in ["actor","world","movement","time","item","rules","npc"]: check("current saved "+owner,true,saved[owner].get("ok",false))
	check("new CHAR format explicit","char-native-v4",saved.actor.payload.schema)
	check("new MOVE format explicit","movement-native-v4",saved.movement.payload.schema)
	check("no completed jump cost in MOVE save",false,saved.movement.payload.ground.has("jump_result"))
	var activity: Dictionary = saved.actor.payload.records.player.record.activity
	check("current activity schema explicit","activity-state-v1",activity.schema)
	check("current activity has fixed field count",12,activity.size())
	for forbidden in ["receipts","count","checks","episodes","settlements","checkpoint","digest","policy"]:
		check("activity contains no "+forbidden,false,activity.has(forbidden))
	check("current event cursors fixed",4,activity.last_events.size())
	check("acknowledged actor work disappears",true,core.actors.activity.pending.is_empty() and core.actors.activity.episodes.is_empty())
	check("acknowledged TIME proofs disappear",0,core.provider.motion._proofs.size())
	check("acknowledged MOVE proofs disappear",0,shell.ground._captured_revisions.size())
	check("acknowledged MOVE activity attestation disappears",{},shell.ground._proof)
	check("acknowledged jump attestation disappears",{},shell.ground._jump_proof)
	observations.current_activity = {"bytes":Bundle.json_bytes(activity).size(),"state":activity}
	write(sandbox.path_join("p3-expected.json"),Bundle.json_bytes({"identity":identity,"state":saved,"opponent":opponent}).get_string_from_utf8())
	if DisplayServer.get_name() != "headless": await capture(host,"activity-current-save")
	return true

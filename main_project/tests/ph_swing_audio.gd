extends "res://tests/ph_melee.gd"
## Report 23. Same paid gesture and settlement as the PH melee course.
const BLADES := {"120":347,"116":106,"113":106}
var mix_capture: AudioEffectCapture
var audio: Node
var starts := {}
var cache_before := {}

func weapon_profile() -> String: return "dfu-item-"+trial.right(3)
func multiple() -> bool: return trial.begins_with("pair")

func install_overrides(mods: RefCounted) -> void:
	details = false
	scheduler = core.sensing.relevance
	var root: String = mods.root.path_join("Overrides")
	var outfits: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.outfits
	for outfit: Dictionary in outfits:
		if outfit.id != "ph-armor-daedric": continue
		outfit.kit.entries = outfit.kit.entries.filter(func(item): return item.id == "dagger")
		for blade in ["120","116"]:
			outfit.kit.entries.append({"id":"blade-"+blade,"profile":"dfu-item-"+blade,"category":"weapon","material":"steel","body":"female-human","style":"0"})
	write(root+"/blades.json",JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch",
		"entries":[{"id":"privateers-hold-geometry","value":{"outfits":outfits}}]}))
	var entries := []
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries:
		if not entry.id.begins_with("dfu-item-") or not BLADES.has(entry.id.right(3)): continue
		var accuracy: Dictionary = entry.value.material_accuracy
		accuracy.steel = 200 if stage == "prop-swing-hit" else 0
		entries.append({"id":entry.id,"value":{"range":[1,1],"material_accuracy":accuracy}})
	write(root+"/strike.json",JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":entries}))
	if stage in ["prop-swing-installed","prop-swing-loose"]: install_audio(mods)

const PACKAGE := "blade.review"
const EXPORT := {"provider":PACKAGE,"key":"test-swing"}

func patch_swings(path: String, choice: Variant) -> void:
	# Shallow patch. Retain every unmodified sibling, including NPC sources.
	var sources: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/feedback.json")).entries[0].value.swing_sources
	sources["dfu-item-120"] = [choice]
	if stage == "prop-swing-loose": sources["dfu-item-113"] = [9999]
	write(path,JSON.stringify({"domain":"av.combat-feedback","path":"profiles","operation":"patch",
		"entries":[{"id":"stock","value":{"swing_sources":sources}}]}))

func install_audio(mods: RefCounted) -> void:
	var folder: String = mods.root.path_join("Mods/BladeReview")
	var package := manifest(PACKAGE)
	package.capabilities = ["data.combat-feedback-v1","data.media-v1","data.local-audio-v1"]
	package.content = ["exports.json","swings.json","gain.json"]
	write(folder+"/mod.json",JSON.stringify(package))
	write(folder+"/exports.json",JSON.stringify({"domain":"media.assets","path":"exports","operation":"add","entries":[
		{"id":EXPORT.key,"value":{"schema":"media-declarations-v1","kind":"export","type":"audio","file":"test.wav","profile":"pcm-wav-v1"}}]}))
	# A short synthetic click train with distinct rate and duration.
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var pcm := PackedByteArray()
	pcm.resize(8820)
	for index in [220,1100,2200,3100]: pcm.encode_s16(index*2,12000)
	stream.data = pcm
	check("test clip",OK,stream.save_to_wav(folder+"/test.wav"))
	write(folder+"/gain.json",JSON.stringify({"domain":"av.local-audio","path":"profiles","operation":"patch",
		"entries":[{"id":"player-swing","value":{"gain":0.4}},{"id":"world-impact","value":{"gain":0.5}}]}))
	var loose: String = mods.root.path_join("Overrides")
	# A later, unrelated field must not inherit blame for a broken link.
	write(loose+"/priority.json",JSON.stringify({"domain":"av.combat-feedback","path":"profiles","operation":"patch",
		"entries":[{"id":"stock","value":{"priorities":{"impact":3,"voice":1,"swing":0}}}]}))
	var path := folder+"/swings.json"
	patch_swings(path,{"provider":PACKAGE,"key":"missing"})
	mods.rescan()
	mods.edit(PACKAGE,"toggle")
	if stage == "prop-swing-installed" and DisplayServer.get_name() == "headless":
		host.controller.select_folder(host.fixture.classic_source)
		var bad: Dictionary = host.controller.prepared_content
		observations.rejected = bad.get("issues",[])
		check("atomic refusal",true,not bad.ok and core.actors.definitions._active.is_empty() and shell.local_audio._clips.is_empty())
		check("exact broken reference owner",true,observations.rejected.any(func(issue):
			return issue.get("target") == PACKAGE+"/missing" and issue.get("provider",{}).get("file") == "swings.json" and issue.omittable and not issue.token.is_empty()))
	patch_swings(path,EXPORT)
	if stage == "prop-swing-loose": patch_swings(loose+"/swing.json",106)

func encounter() -> void:
	audio = shell.local_audio
	host.controller.providers.media_preferences.select_music_mix("audio/music_mute",true)
	observations.mix = [AudioServer.get_mix_rate(),AudioServer.playback_speed_scale,AudioServer.get_driver_name()]
	observations.trials = {}
	var trials := ["miss-120","near-120","empty-120","miss-116","empty-116","miss-113","empty-113","pair-120"]
	if stage == "prop-swing-hit": trials = ["hit-120","hit-116","hit-113"]
	if stage in ["prop-swing-installed","prop-swing-loose"]: trials = ["pair-120","empty-120","miss-116"]
	if stage == "prop-swing-loose": trials.append("miss-113")
	for test: String in trials:
		if test != trials.front():
			await return_title()
			check("session cache retired",true,audio.voices.is_empty() and audio._clips.is_empty())
			if not start_scenario("border-0"): return
			await wait_entry()
			await frames(3)
			if not core.snapshot().ready: return
			scope = core.snapshot().session
			play_doors = shell.dungeon_assembly.mechanism_owner()
			play_doors.set_physics_process(false)
			if not ready_pair(): return
		trial = test
		starts = {}
		await fight()
		if not data.get("verified",false): return
	observations.melee_complete = observations.trials.size() == trials.size()

func position_rat(id: String, at: Vector3) -> bool:
	if not super.position_rat(id,at): return false
	# Keep the rat from stepping into the near miss or counterattacking.
	var timed: RefCounted = core.timed_effects
	var model: Dictionary = timed.model("paralysis").value
	timed._serial += 1
	var key := "timed-"+str(timed._serial)
	var row := {"id":key,"order":timed._serial,"caster":id,"spell":"fixture-paralysis",
		"component":0,"effect":"paralysis","variant":"paralysis.default","source":key.sha256_text(),
		"power":1,"percentage":100,"origin":{"kind":"spell","bundle":key,"level":1},
		"model":model,"signature":preload("res://scripts/data/variant_resolution.gd").digest(model),
		"expires_ms":core.calendar.query().timestamp+60000,"expires_fraction":0}
	return timed._publish(id,{key:row},"fixture-"+key).ok

func face_enemy(opponent: String) -> void:
	super.face_enemy(opponent)
	if trial.begins_with("near"): check("near miss supported",true,position_rat(rat,Vector3(17.72,12.8,-6.28)))

func next_leg() -> bool:
	match ticks.size():
		3: drag(Vector2(0,160))
		6: button_edge(false)
		72:
			if trial == "miss-120": button_edge(true)
		75: drag(Vector2(0,160))
		78: button_edge(false)
	return ticks.size() < (144 if trial == "miss-120" else 72) and core.gates.simulation()

func turn(next: int) -> void:
	cache_before = audio._clips.duplicate()
	data.initial_voices = audio.voices.keys()
	data.submissions = audio.submissions
	if mix_capture != null: mix_capture.clear_buffer()
	super.turn(next)

func natural_frames() -> void:
	await host.get_tree().create_timer(0.65).timeout
	for id: String in audio.voices:
		if audio.voices[id].background: audio.set_gain(id,0.0)
	mix_capture = AudioEffectCapture.new()
	mix_capture.buffer_length = 5.0
	var index := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,mix_capture)
	await super.natural_frames()
	var samples := mix_capture.get_buffer(mix_capture.get_frames_available())
	AudioServer.remove_bus_effect(0,index)
	data.mix_frames = samples.size()
	data.dropped = mix_capture.get_discarded_frames()
	check(trial+" complete audio",true,data.dropped == 0 and data.mix_frames > AudioServer.get_mix_rate()*0.9)
	var file := FileAccess.open(sandbox.path_join(trial+".f32"),FileAccess.WRITE)
	file.store_buffer(samples.to_byte_array())
	file.close()
	mix_capture = null

func observe_contact(event: Dictionary) -> void:
	super.observe_contact(event)
	if event.actor != core.player_actor: return
	if stage == "prop-swing-loose" and trial == "miss-113":
		var key := JSON.stringify([event.operation,event.component.id,event.target])+":impact"
		check("missing optional sound diagnosed","record_not_found",shell.combat_feedback.diagnostics.get(key,{}).get("kind"))
	observe_voices()
	var before := [audio.submissions,shell.combat_feedback._rng.state]
	shell.combat_feedback.present(event.duplicate(true))
	check(trial+" exact delivery retry",before,[audio.submissions,shell.combat_feedback._rng.state])

func drawn() -> void:
	if timing.collecting: observe_voices()
	super.drawn()

func record_step(elapsed: int) -> void:
	super.record_step(elapsed)
	observe_voices()

func observe_voices() -> void:
	for id: String in audio.voices:
		if starts.has(id) or id in data.initial_voices: continue
		var voice: Dictionary = audio.voices[id]
		var node: Node = voice.node
		var stream: AudioStreamWAV = node.stream
		if stream == null: continue
		var key := ""
		for candidate: String in audio._clips:
			var clip: AudioStream = audio._clips[candidate]
			if clip is AudioStreamWAV and clip.mix_rate == stream.mix_rate and clip.data == stream.data:
				key = candidate
				break
		var row := {"tick":ticks.size(),"clip":key,"route":voice.profile.routing,"gain":voice.effective_gain,
			"pitch":node.pitch_scale,"rate":stream.mix_rate,"length":stream.get_length(),"started":voice.started,"profile_gain":voice.profile.gain,
			"cursor":node.get_playback_position(),"mix":mix_capture.get_frames_available() if mix_capture != null else 0,
			"prepared":cache_before.has(key) and cache_before[key] == audio._clips[key],"copy":audio._clips.get(key) != stream,
			"point":voice.point,"end":-1,"released":-1}
		starts[id] = row
		node.finished.connect(func(): row.end = ticks.size())
		node.tree_exiting.connect(func(): row.released = ticks.size())

func verify_fight() -> void:
	data.starts = starts
	data.submissions = audio.submissions-data.submissions
	data.new_clips = audio._clips.size()-cache_before.size()
	cache_before.clear()
	var count := 0 if trial.begins_with("near") or trial.begins_with("empty") else subjects.size()
	var charges := [[27,"player-melee-1",11]]
	var targets := subjects.slice(0,count)
	if trial == "miss-120":
		charges.append([99,"player-melee-2",11])
		targets.append(rat)
	check(trial+" settled at marker",charges,data.charges)
	check(trial+" reach and release",[2.25,true],[data.admission.value.reach,data.released])
	check(trial+" contacts",targets,data.hits.map(func(hit): return hit.target))
	var hit := trial.begins_with("hit")
	for event: Dictionary in data.hits:
		check(trial+" outcome",["positive" if hit else "miss",hit],[event.component.kind,event.component.actual_loss > 0])
	verify_voices(targets,hit)
	write(sandbox.path_join(trial+"-voices.json"),JSON.stringify(starts))
	data.verified = true

func verify_voices(targets: Array, hit: bool) -> void:
	var blade := trial.right(3)
	var choice: Variant = BLADES[blade]
	var installed := stage == "prop-swing-installed"
	var loose := stage == "prop-swing-loose"
	if blade == "120":
		if installed: choice = EXPORT
		if loose: choice = 106
	if loose and blade == "113":
		check("no stock substitution for omitted cue",[0,{},true],[data.submissions,starts,core.snapshot().ready])
		return
	var winner: Dictionary = core.actors.definitions.query("av.combat-feedback","profiles","stock").record
	check(trial+" published swing",[choice if choice is Dictionary else float(choice)],winner.value.swing_sources[weapon_profile()])
	if installed or loose:
		check("resolved field and independent priority",["@loose" if loose else PACKAGE,3],[winner.fields.swing_sources.provider,int(winner.value.priorities.impact)])
	var expected := "111" if hit else JSON.stringify(choice)
	var ids: Array = ["swing:player-melee-1"] if targets.is_empty() else data.hits.map(func(e):
		return JSON.stringify([e.id,e.component.id,e.target])+":impact")
	check(trial+" only expected cues",[ids.size(),true],[data.submissions,starts.keys().all(func(id): return id in ids)])
	for id in ids:
		var row: Dictionary = starts.get(id,{})
		check(trial+" actual voice "+id,true,not row.is_empty())
		if row.is_empty(): continue
		var world: bool = id.ends_with(":impact")
		var gain := (0.5 if world else 0.4) if installed or loose else 0.8
		check(trial+" selected PCM and route",[expected,"world" if world else "listener",gain,1.0,22050 if choice is Dictionary else 11025],
			[row.clip.trim_suffix(".0"),row.route,row.profile_gain,row.pitch,row.rate])
		check(trial+" started from independent copy",true,row.started and row.copy and row.gain > 0)
		if DisplayServer.get_name() != "headless":
			check(trial+" retired",true,row.released > row.tick and not audio.voices.has(id))
	if installed or loose:
		var key := JSON.stringify(EXPORT)
		check(trial+" only selected export prepared",installed,audio._clips.has(key))
		if installed and audio._clips.has(key):
			var read: Dictionary = host.controller.providers.media.export_resource(PACKAGE,EXPORT.key,"audio")
			check("exact package clip",true,read.ok and read.provenance.provider == PACKAGE and read.resource.stream.data == audio._clips[key].data)

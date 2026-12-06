extends SceneTree
## Standalone focused audit regressions. No fixture storage, saves or .runs access.
var checks := 0
var failures: Array[String] = []
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append(label+": expected "+str(expected)+", got "+str(actual))
func _init() -> void: call_deferred("run")
func run() -> void:
	if OS.get_cmdline_user_args().has("--walking-links-only"):
		walking_links(); finish(); return
	var audio := preload("res://scripts/av/movement_audio.gd").new()
	root.add_child(audio)
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/feedback.json")).entries[0].value
	check("optional audio prepares without classic data",true,audio.prepare("audio-a",policy,null,7,0))
	var diagnostic_count: int = audio.diagnostics.size()
	audio.configure_response({"movement_audio_percent":0.0})
	for i in 5000:
		audio.present({"session":"audio-a","placement_serial":7,"cue_sequence":i+1,"id":"cue-"+str(i),"ordinal":42,"kind":"step"})
	check("omitted cues advance current delivery cursor",5000,audio.after_sequence)
	check("long delivery does not exhaust an ID history",5000,audio.omitted)
	check("muted repetition adds no per-event diagnostics",diagnostic_count,audio.diagnostics.size())
	var wave := AudioStreamWAV.new(); wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 11025
	var silence := PackedByteArray(); silence.resize(4096); wave.data = silence
	audio.streams[42] = wave
	audio.configure_response({"movement_audio_percent":100.0})
	var event := {"session":"audio-a","placement_serial":7,"cue_sequence":5001,"id":"current","ordinal":42,"kind":"step"}
	audio.present(event)
	check("next actual cue works beyond former cap",1,audio.submitted)
	audio.advance(1.0,true); audio.present(event)
	check("duplicate cannot play after cooldown",1,audio.submitted)
	event.cue_sequence = 4999; event.id = "changed-obsolete-id"; audio.present(event)
	check("changed ID cannot revive obsolete delivery",1,audio.submitted)
	event.cue_sequence = 5002; event.placement_serial = 8; audio.present(event)
	check("unbound placement cannot consume a cursor",5001,audio.after_sequence)
	event.placement_serial = 7; event.session = "audio-old"; audio.present(event)
	check("old scope cannot consume a cursor",5001,audio.after_sequence)
	audio.reset_delivery("audio-a",8,6000)
	event.session = "audio-a"; event.placement_serial = 7; event.cue_sequence = 6001; audio.present(event)
	check("relocated old body cannot play",1,audio.submitted)
	event.placement_serial = 8; audio.present(event)
	check("current placement resumes sound",2,audio.submitted)
	check("playback pool stays bounded",4,audio._voices.size())
	audio.retire("audio-a"); event.cue_sequence += 1; audio.present(event)
	check("retired delivery cannot play",2,audio.submitted)
	# Playback stops are mixed asynchronously even with the headless dummy driver.
	await create_timer(0.35).timeout
	audio.free()
	wave = null; audio = null
	walking_links()
	await process_frame
	finish()
func walking_links() -> void:
	var core := RefCounted.new()
	var world := preload("res://scripts/world/local_session.gd").new(core)
	var payloads := {"base/world":{"scenario":{"capability":"m2-walking-native-v1"}},"base/rules":{"owners":{"physical":{"schema":"physical-native-v2","disabled":true},"player":{"schema":"player-attacks-native-v2","disabled":true}}},"base/npc":{"records":{}},"base/item":{"possessions":[]}}
	check("fresh walking links accept current disabled owners",true,world.save_validate_links(payloads).ok)
	payloads["base/rules"].owners.physical.schema = "physical-native-v1"
	check("obsolete physical format does not masquerade as current",false,world.save_validate_links(payloads).ok)
	payloads["base/rules"].owners.physical.schema = "physical-native-v2"
	payloads["base/rules"].owners.player.schema = "player-attacks-native-v1"
	check("obsolete player format rejects",false,world.save_validate_links(payloads).ok)
	payloads["base/rules"].owners.player.schema = "player-attacks-native-v2"
	payloads["base/rules"].owners.player.disabled = false
	check("walking still cannot enable combat",false,world.save_validate_links(payloads).ok)
	payloads["base/rules"].owners.player.disabled = true
	payloads["base/npc"].records["unexpected"] = {}
	check("walking still cannot introduce NPCs",false,world.save_validate_links(payloads).ok)
	payloads["base/npc"].records.clear(); payloads["base/item"].possessions.append({})
	check("walking still cannot introduce possessions",false,world.save_validate_links(payloads).ok)
	world = null; core = null
func finish() -> void:
	print(JSON.stringify({"suite":"state-lifetime-audit","checks":checks,"failures":failures,"ok":failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

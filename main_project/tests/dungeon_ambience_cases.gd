extends RefCounted
## PH dungeon ambience. Only the presentation seed and elapsed boundary are
## controlled. The active program, listener, windows and mixer are real.
const Policy = preload("res://scripts/data/local_audio_policy.gd")
const Source = preload("res://scripts/av/dungeon_ambience.gd").SOURCE
const Media = preload("res://tests/replacement_fixture.gd")
const Package := "test.dungeon-ambience"

static func _patch(entries: Array, path := Policy.AMBIENCE) -> String:
	return JSON.stringify({"domain":Policy.DOMAIN,"path":path,"operation":"patch","entries":entries})

static func install(t: RefCounted, mods: RefCounted) -> void:
	var root: String = mods.root.path_join("Mods/Ambient")
	var package: Dictionary = t.manifest(Package)
	package.capabilities = ["data.media-v1","data.local-audio-v1"]
	package.content = ["exports.json","pool.json","extra.json"]
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	t.write(root.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("chime","clip.wav.bytes","pcm-wav-v1","audio")])))
	var wav := FileAccess.open(root.path_join("clip.wav.bytes"),FileAccess.WRITE)
	wav.store_buffer(FileAccess.get_file_as_bytes("res://content/media/native/clicks.wav.bytes"))
	wav.close()
	t.write(root.path_join("extra.json"),JSON.stringify({"domain":Policy.DOMAIN,"path":Policy.AMBIENCE,"operation":"add","entries":[
		{"id":"custom","value":{"schema":Policy.SPOT,"sound":{"provider":Package,"key":"chime"},"weight":3,"provenance":{"source":"controlled package"}}}]}))
	t.write(root.path_join("pool.json"),_patch([
		{"id":"dungeon","value":{"interval_seconds":[3,3],"distance_metres":[2,2],"placement":"horizontal","cues":["custom","grind","wind-moan"]}},
		{"id":"wind-moan","value":{"sound":{"classic_id":4294967295}}},
		{"id":"grind","value":{"weight":0}}]))
	t.write(mods.root.path_join("Overrides/timing.json"),_patch([{"id":"dungeon","value":{"interval_seconds":[2,2]}}]))
	t.write(mods.root.path_join("Overrides/mix.json"),_patch([{"id":"dungeon-ambience","value":{"gain":0.36}},{"id":"dungeon-fire","value":{"priority":2}}],"profiles"))
	mods.rescan()
	mods.edit(Package,"toggle")

static func mod_checks(t: RefCounted, spots: Node) -> void:
	var audio: Node3D = t._audio
	var row: Dictionary = audio.providers.definitions.query(Policy.DOMAIN,Policy.AMBIENCE,"dungeon").record
	t.check("package selects pool and loose timing wins",[Package,"@loose"],[row.fields.cues.provider,row.fields.interval_seconds.provider])
	t.check("zero weight removed and authored weights used",true,spots._pool.size() == 2 and spots._pool[0].id == "custom" and spots._pool[0].end == 3 and spots._total == 4)
	if not t.result().ok: return
	# Same random draw order as the actual fixed-interval schedule.
	var seeds := {}
	var probe := RandomNumberGenerator.new()
	for i in 100:
		probe.seed = i
		probe.randi_range(2,2)
		seeds[probe.randi_range(0,3)] = i
	t.check("all four weighted rolls available",4,seeds.size())
	if not t.result().ok: return
	var omitted: int = audio.omissions
	for attempt in 2:
		spots._random.seed = seeds[3]
		spots._process(3.0)
	t.check("unavailable optional classic clip diagnosed only once",true,not audio.voices.has(Source) and spots.diagnostics.keys() == ["wind-moan"] and audio.omissions == omitted+1)
	spots._random.seed = seeds[2]
	spots._process(3.0)
	t.check("custom world cue submitted",true,audio.voices.has(Source))
	if not audio.voices.has(Source): return
	var voice: Dictionary = audio.voices[Source]
	var offset: Vector3 = voice.point-audio.listener.global_position
	var clip: AudioStream = audio._clips[JSON.stringify(spots._pool[0].sound)]
	t.check("custom WAV plays as one shot",true,clip is AudioStreamWAV and voice.node.stream.data == clip.data and not voice.ongoing)
	t.check("tuned horizontal placement",true,absf(offset.y) < 0.0001 and absf(offset.length()-2.0) < 0.001)
	t.check("overrides control next wait and actual gain",true,spots._remaining == 2.0 and is_equal_approx(voice.effective_gain,0.36))
	audio.stop_source(Source)
	spots._process(2.0)
	t.check("strict boundary is quiet",false,audio.voices.has(Source))
	spots._random.seed = seeds[0]
	spots._process(0.01)
	t.check("new opportunity owns a fresh cursor",true,audio.voices.has(Source) and audio.voices[Source].serial != voice.serial)
	if not t.result().ok: return
	var prefs: RefCounted = audio.providers.local_audio_preferences
	prefs.select("audio/effects_percent",50.0)
	audio.advance(0)
	t.check("live effects mix reaches existing ambient voice",true,is_equal_approx(audio.voices[Source].effective_gain,0.18))
	prefs.select("audio/mute",true)
	audio.advance(0)
	t.check("live mute reaches ambient voice",0.0,audio.voices[Source].effective_gain)
	audio.stop_source(Source)
	spots._process(3.0)
	t.check("muted opportunity discarded",false,audio.voices.has(Source))
	prefs.select("audio/mute",false)
	prefs.select("audio/effects_percent",100.0)
	spots._random.seed = seeds[1]
	spots._process(3.0)
	t.check("next audible opportunity admitted",true,audio.voices.has(Source))
	if not t.result().ok: return
	t._budget(spots,seeds[1])
	spots._random.seed = seeds[1]
	spots._process(3.0)
	t.check("free capacity restores future eligibility",true,audio.voices.has(Source) and not spots.diagnostics.has("custom"))

static func stock(t: RefCounted, spots: Node, ticket: Dictionary) -> void:
	var audio: Node3D = t._audio
	var scope: String = t.core.snapshot().session
	var rng: Dictionary = t.core.randomness.snapshot()
	t.check("stock inclusive dungeon timer",[5,27],[int(spots._program.interval_seconds[0]),int(spots._program.interval_seconds[1])])
	t.check("14 equally likely cues",[14,14],[spots._pool.size(),spots._total])
	if not t.result().ok: return
	var seed: int = spots._random.state
	var wait: float = spots._remaining
	spots.activate(ticket)
	t.check("same committed ticket preserves countdown",true,wait == spots._remaining and seed == spots._random.state)
	var started := Time.get_ticks_usec()
	for i in 10000: spots._process(0.00001)
	t.observations.idle_usec = Time.get_ticks_usec()-started
	t.check("waiting neither decodes nor draws",true,not audio.voices.has(Source) and spots._random.state == seed and spots._remaining < wait)
	# Use fixed cosmetic seeds to exercise every shipped sound through the
	# actual selector. Time only its first dispatch, including classic decode.
	var longest := 0.0
	var longest_seed := 0
	var evidence := []
	var range_seen := [100.0,0.0]
	var seeds := {}
	var probe := RandomNumberGenerator.new()
	for i in 500:
		probe.seed = i
		probe.randi_range(5,27)
		var index := probe.randi_range(0,13)
		if not seeds.has(index): seeds[index] = i
	t.check("seed coverage",14,seeds.size())
	if not t.result().ok: return
	for i in 14:
		var cue: Dictionary = spots._pool[i]
		t.check("classic ordinal "+cue.id,i+63,int(cue.sound))
		spots._random.seed = seeds[i]
		started = Time.get_ticks_usec()
		spots._process(120.0)
		var elapsed := Time.get_ticks_usec()-started
		t.check("admitted "+cue.id,true,audio.voices.has(Source))
		if not audio.voices.has(Source):
			t.observations.media_error = spots.diagnostics.duplicate(true)
			return
		var voice: Dictionary = audio.voices[Source]
		var clip: AudioStream = voice.node.stream
		var duration := clip.get_length()
		var distance: float = audio.listener.global_position.distance_to(voice.point)
		var expected := minf(1.0,13.0/distance)
		t.check("actual PCM "+cue.id,true,clip is AudioStreamWAV and duration > 0 and duration < voice.profile.max_seconds and clip.data == audio._clips[JSON.stringify(cue.sound)].data)
		t.check("world one-shot "+cue.id,true,voice.started and voice.node is AudioStreamPlayer3D and not voice.ongoing and voice.node.stream.loop_mode == AudioStreamWAV.LOOP_DISABLED)
		t.check("stock spatial band and gain "+cue.id,true,distance >= 9.999 and distance <= 20.001 and absf(voice.effective_gain-expected)<0.0001)
		t.check("new in-range wait "+cue.id,true,spots._remaining >= 5 and spots._remaining <= 27)
		evidence.append({"id":cue.id,"duration":duration,"metres":distance,"first_usec":elapsed})
		range_seen[0] = minf(range_seen[0],distance)
		range_seen[1] = maxf(range_seen[1],distance)
		if duration > longest:
			longest = duration
			longest_seed = seeds[i]
		audio.stop_source(Source)
	t.observations.clips = evidence
	t.check("presentation leaves gameplay streams untouched",rng,t.core.randomness.snapshot())
	t.check("stock cue diagnostics empty",true,spots.diagnostics.is_empty())
	t.check("both sides of the falloff knee",true,range_seen[0] < 13 and range_seen[1] > 13)
	if not t.result().ok: return
	spots._random.seed = longest_seed
	spots._process(spots._remaining)
	t.check("no event at exact threshold",false,audio.voices.has(Source))
	# Allow an actual frame to expire the timer, then use the real pause UI.
	for frame in 3: await t.host.get_tree().process_frame
	t.observations.auto_start = {"wait":spots._remaining,"processing":spots.is_processing(),"diagnostics":spots.diagnostics.duplicate(),"voices":audio.voices.keys()}
	t.check("ordinary frame starts the cue",true,audio.voices.has(Source))
	if not audio.voices.has(Source): return
	var active: Dictionary = audio.voices[Source]
	var serial: int = active.serial
	spots._process(100.0)
	t.check("busy channel skips missed cue without overlap",true,serial == audio.voices[Source].serial and spots._remaining >= 5)
	var requests: RefCounted = t.shell.ambience_requests
	var gain: float = active.effective_gain
	var duck: int = requests.acquire("test-film",scope,0.25)
	t.check("duck reaches existing cue",true,is_equal_approx(active.effective_gain,gain*0.25))
	var silence: int = requests.acquire("test-film",scope,0.0)
	wait = spots._remaining
	spots._process(200.0)
	t.check("suppression and clock hold",true,active.effective_gain == 0 and spots._remaining == wait)
	requests.release(silence,"test-film")
	t.check("independent duck still active",true,is_equal_approx(active.effective_gain,gain*0.25))
	requests.release(duck,"test-film")
	t.check("release retains original cursor",true,serial == active.serial and is_equal_approx(active.effective_gain,gain))
	var capture: AudioEffectCapture
	if DisplayServer.get_name() != "headless":
		capture = AudioEffectCapture.new()
		capture.buffer_length = longest+2.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(active.filter_bus),capture)
	var finished := []
	active.node.finished.connect(func(): finished.append(true))
	t.shell.pause()
	t.shell.render()
	wait = spots._remaining
	seed = spots._random.state
	t.check("pause while audible",true,t.shell.windows.top().get("window") == "pause" and active.node.playing and not active.node.stream_paused)
	var submitted: int = audio.submissions
	spots._process(200.0)
	await t.host.get_tree().create_timer(longest+0.4).timeout
	spots._process(200.0)
	t.check("already playing clip finished naturally",true,finished.size() == 1 and not audio.voices.has(Source))
	t.check("no new event or clock draw while paused",true,spots._random.state == seed and spots._remaining == wait and audio.submissions == submitted)
	if capture != null:
		var samples := capture.get_buffer(capture.get_frames_available())
		var energy := 0.0
		for sample: Vector2 in samples: energy += sample.length_squared()
		t.observations.pause_mix = {"frames":samples.size(),"energy":energy,"seconds":longest}
		t.check("isolated ambient bus audible during pause",true,energy > 0.00001 and capture.get_discarded_frames() == 0)
	t.select_control("Resume")
	for frame in 3: await t.host.get_tree().process_frame
	t.check("resume retains remaining time without replay",true,t.core.gates.simulation() and spots._remaining > 0 and spots._remaining < wait and not audio.voices.has(Source))
	spots._process(120.0)
	t.check("next interval plays a distinct one-shot",true,audio.voices.has(Source) and audio.voices[Source].serial != serial)

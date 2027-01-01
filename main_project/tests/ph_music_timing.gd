extends RefCounted
## Keep timing summaries only. PCM and event payloads never leave the process.
const Native = preload("res://scripts/data/native_media.gd")
const TEST := "res://content/media/native/sequence.mid.bytes"
const FLOOR_SQUARED := 0.00000001

static func resting_signal() -> PackedByteArray:
	# Only extend the test fixture's terminal delta by 960 ticks (2 s).
	var fixture := preload("res://tests/native_fixture.gd")
	var data: PackedByteArray = fixture.smf(0)
	var track := data.slice(22,-4)+PackedByteArray([135,64,255,47,0])
	return data.slice(0,18)+fixture.be(track.size(),4)+track

static func schedule(score: Dictionary) -> Dictionary:
	var summary := {"first":-1,"last":-1,"end":score.sample_frames,"events":0}
	for event: Dictionary in score.events:
		if event.status & 240 not in [128,144]: continue
		if summary.first < 0: summary.first = event.sample
		summary.last = event.sample
		summary.events += 1
	return summary

func timeline(t) -> void:
	var bank := Native.default_bank()
	var score := Native.midi(FileAccess.get_file_as_bytes(TEST))
	t.check("validated test score and default bank",true,score.ok and bank.ok)
	if not t.result().ok: return
	t.observations.schedule = schedule(score)
	var rest := Native.midi(resting_signal())
	t.check("deliberate two second rest",[72000,168000],[schedule(rest).last,rest.sample_frames])
	for loop in [false,true]:
		var synth := Native.adapter()
		var ready: Dictionary = synth.invoke("midi",score.bytes,bank.bytes,int(loop))
		t.check("prepared synth",true,ready.ok)
		if not ready.ok: return
		var stats := trace(synth,t.observations.schedule,5 if loop else 1)
		t.observations["loop" if loop else "finite"] = stats
		synth.invoke("close")
		t.check("delivered scheduled attacks and releases",true,stats.ok)
		if loop:
			t.check("sample-clock wraps without cumulative drift",[0,72000,144000,216000,288000,360000],stats.first)
			t.check("synth resets match callbacks",stats.first.slice(1),stats.wraps)
		else:
			t.check("verified quiet post-release blocks only",true,stats.released>stats.last_fx and stats.released<stats.cursor)

static func trace(synth: RefCounted, plan: Dictionary, cycles: int) -> Dictionary:
	var stats := {"first":[],"last":[],"first_sound":-1,"last_sound":-1,"ok":false,"ended":false}
	var events := 0
	stats.last_fx = -1
	stats.last_before_wrap = -1
	stats.released = -1
	var finite := {"duration_frames":plan.end,"capacity":65535}
	stats.wraps = []
	var cursor := 0
	var limit: int = (plan.end+480000)*cycles
	while cursor < limit:
		var block: Dictionary = synth.invoke("render_frames",1024)
		if not block.ok: return stats
		var notes: PackedByteArray = block.note_events
		if block.has("wrap"): stats.wraps.append(block.wrap)
		if cycles==1 and stats.released<0:
			finite.submitted = block.sample_cursor
			preload("res://scripts/av/music_playback.gd")._finite_end(finite,block,1024)
			if finite.ended: stats.released = finite.source_end
		for i in range(0,notes.size(),24):
			var sample := notes.decode_u64(i)
			if events%plan.events==0: stats.first.append(sample)
			events += 1
			if events%plan.events==0: stats.last.append(sample)
		for frame: Vector2 in block.frames:
			if cursor<plan.end-512 and frame.length_squared()>FLOOR_SQUARED: stats.last_before_wrap = cursor
			if maxf(absf(frame.x),absf(frame.y))>=0.000001: stats.last_fx = cursor
			if frame.length_squared()>FLOOR_SQUARED:
				if stats.first_sound<0: stats.first_sound = cursor
				stats.last_sound = cursor
			cursor += 1
		if block.ended or (cycles>1 and stats.first.size()>cycles):
			stats.ended = block.ended
			stats.cursor = cursor
			stats.ok = stats.first_sound>=0 and stats.last.size()>=cycles and block.ended==(cycles==1)
			break
	return stats

var capture := AudioEffectCapture.new()
var bus := -1
var started := []
var marks := []
var rate := 0
var start_us := 0
var count := 0
var last := -1
var first := -1
var gaps := []
var peak := 0.0

func _position() -> int:
	return count+capture.get_frames_available()

func _player(node: Node) -> void:
	if not node is AudioStreamPlayer: return
	node.bus = "AD music"
	started.append([_position(),Time.get_ticks_usec()-start_us])

func _mark(event: Dictionary) -> void:
	marks.append([event.id,event.kind,event.get("sequence",0),_position(),Time.get_ticks_usec()-start_us,event.get("sample",0)])

func begin(t) -> void:
	rate = int(AudioServer.get_mix_rate())
	bus = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"AD music")
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(bus,capture)
	t._playback.child_entered_tree.connect(_player)
	t._playback.boundary.connect(_mark)
	start_us = Time.get_ticks_usec()
	t.observations.mixer = {"rate":rate,"latency":AudioServer.get_output_latency(),"starts":started,"events":marks,"gaps":gaps}

func _drain() -> void:
	var available := capture.get_frames_available()
	if available<=0: return
	for frame: Vector2 in capture.get_buffer(available):
		var power := frame.length_squared()
		peak = maxf(peak,power)
		if power>FLOOR_SQUARED:
			if first<0: first = count
			if last>=0 and count-last>rate/20: gaps.append([last,count,count-last-1])
			last = count
		count += 1

func finish(t) -> void:
	_drain()
	t._playback.child_entered_tree.disconnect(_player)
	t._playback.boundary.disconnect(_mark)
	for v: Dictionary in t._playback._instances.values(): v.player.bus = "Master"
	AudioServer.remove_bus(bus)
	t.observations.mixer.merge({"count":count,"first":first,"last":last,"peak":peak,"dropped":capture.get_discarded_frames()})
	t.check("nonempty continuous bus capture",true,count>0 and last>first and first>=0 and capture.get_discarded_frames()==0)

func measure(t, opening: Dictionary) -> void:
	var playback: Node = t._playback
	var music: Node = t._music
	var v: Dictionary = playback._instances[opening.id]
	t.check("real finite MIDI",true,not v.loop and v.duration_frames==72000)
	for tick in 600:
		_drain()
		if started.size()>1 and _position()>started[1][0]+rate/4: break
		await t.host.get_tree().process_frame
	t.observations.finite = {"end":v.duration_frames,"source_end":v.get("source_end"),"next":music.projection().id}
	t.check("finite restart reaches mixer",true,not gaps.is_empty() and gaps[0][2]<rate*1.5)
	t.check("release tail preserved without post-tail grace",true,v.get("source_end",0)>95093 and v.get("source_end",0)<168000)
	t.check("natural finite repeat",true,started.size()==2 and marks.size()==1 and marks[0][1]=="Finished" and last>started[1][0])
	if not t.result().ok:
		finish(t)
		return
	var scope: String = opening.session
	var street := {"kind":"exterior","type":0,"daylight":true,"weather":"Rain"}
	music._bind_context(scope,t.OtherSite,street)
	music._refresh()
	var loop_id: String = music.projection().id
	t.check("same active track retained",true,loop_id==t.observations.finite.next)
	# A different recording forces a fresh admission before the looping test.
	music._bind_context(scope,t.OtherSite,street.merged({"weather":"Cloudy"},true))
	music._refresh()
	await _wait(t,func(): return music.projection().track==t.Wav)
	var recording: String = music.projection().id
	t.check("deferred recording starts at finite finish",true,recording!=loop_id and music.projection().track==t.Wav)
	if not t.result().ok:
		finish(t)
		return
	await _wait(t,func(): return music.projection().id!="" and music.projection().id!=recording)
	t.check("recorded repeat after natural terminal",true,marks.any(func(m): return m[0]==recording and m[1]=="Finished"))
	t.observations.immediate = _position()
	music._bind_context(scope,t.OtherSite)
	music._refresh()
	await _wait(t,func(): return music.projection().track==t.Midi)
	loop_id = music.projection().id
	if not playback.is_active(loop_id):
		t.check("admitted loop",true,false)
		finish(t)
		return
	var looping: Dictionary = playback._instances[loop_id]
	await _wait(t,func(): return looping.boundaries>=4)
	t.check("same voice through four cycles",true,looping.loop and looping.boundaries==4 and music.projection().id==loop_id)
	music._bind_context(scope,t.OtherSite,street)
	music._refresh()
	for weather in ["Snow","Cloudy"]:
		music._bind_context(scope,t.OtherSite,street.merged({"weather":weather},true))
		music._refresh()
	t.observations.deferred = _position()
	t.check("latest weather deferred",true,music.projection().id==loop_id and not playback.preparing_music())
	await _wait(t,func(): return music.projection().track==t.Wav)
	t.check("only latest starts at loop",true,looping.boundaries==5 and music.projection().track==t.Wav)
	var boundaries := marks.filter(func(m): return m[0]==loop_id and m[1]=="LoopBoundary")
	t.check("unique and aligned mixer notifications",true,boundaries.size()==5 and absi(boundaries.back()[3]-boundaries.front()[3]-6*rate)<rate/20)
	await t.frames(12)
	music.retire(scope)
	await playback.settle()
	var request := {"session":scope,"attempt":"rest","operation":"rest"}
	var rest: Dictionary = playback.admit({"ok":true,"resource":Native.midi(resting_signal())},"midi",request)
	t.check("rest admitted",true,rest.ok)
	if rest.ok:
		playback.handoff(rest.id,0)
		var signal_voice: Dictionary = playback._instances[rest.id]
		await _wait(t,func(): return not playback.is_active(rest.id))
		t.observations.rest_end = signal_voice.get("source_end")
		t.check("full terminal rest preserved",true,signal_voice.get("source_end",0)>=168000)
	finish(t)
	t.check("no feed starvation",0,playback.measurements.underruns)

func _wait(t, done: Callable) -> void:
	for tick in 600:
		_drain()
		if done.call(): return
		await t.host.get_tree().process_frame
	t.check("timely music event",true,false)

func stock(t) -> void:
	var music: Node = t._music
	var playback: Node = t._playback
	var opening: Dictionary = music.projection()
	var voice: Dictionary = playback._instances[opening.id]
	var resolved: Dictionary = playback.media.resolve_music(opening.track)
	var input := preload("res://scripts/data/classic_hmi.gd").new().playback_input(resolved.classic_sequence)
	var plan := schedule(Native.midi(input.smf))
	t.observations.plan = plan
	t.check("stock loop admitted",true,voice.loop and voice.duration_frames==plan.end and voice.source.classic_id=="21.HMI")
	if not t.result().ok: return
	t.shell.pause()
	t.shell.render()
	var watch := Monitor.new()
	watch.native = voice.native
	watch.plan = plan
	voice.native = watch
	begin(t)
	_player(voice.player)
	var feed: AudioStreamGeneratorPlayback = voice.player.get_stream_playback()
	var before: int = voice.submitted-voice.capacity+feed.get_frames_available()
	var skips := feed.get_skips()
	t.observations.before = [before,skips]
	var limit := Time.get_ticks_msec()+int(plan.end/48)+30000
	while Time.get_ticks_msec()<limit:
		_drain()
		if voice.boundaries>0 and last>0 and watch.wrap>=0 and count>int((watch.wrap-before)*rate/48000.0)+rate: break
		await t.host.get_tree().process_frame
	t.observations.wrap = watch.wrap
	t.observations.tail = watch.tail
	t.observations.skips = feed.get_skips()
	t.check("one real whole score wrap on original voice",true,voice.boundaries==1 and music.projection().id==opening.id and watch.wrap>=0 and feed.get_skips()==skips)
	t.check("single notification matches real reset",true,marks.size()==1 and marks[0][5]==watch.wrap)
	voice.native = watch.native
	feed = null
	finish(t)
	t.select_control("Resume")
	await t.frames(3)

class Monitor extends RefCounted:
	var native: RefCounted
	var plan: Dictionary
	var wrap := -1
	var tail := -1
	func invoke(op: String, amount := 0) -> Dictionary:
		if op!="render_frames": return native.invoke(op)
		var result: Dictionary = native.invoke(op,amount)
		if result.ok and wrap<0:
			var notes: PackedByteArray = result.note_events
			for i in range(0,notes.size(),24):
				var sample := notes.decode_u64(i)
				if sample>plan.end-256 and notes.decode_s32(i+8)==144 and notes.decode_s32(i+20)>0:
					wrap = sample
					break
				tail = sample
		return result

static func stock_clock(t, playback: Node) -> void:
	var resolved: Dictionary = playback.media.resolve_music("song.21")
	var input := preload("res://scripts/data/classic_hmi.gd").new().playback_input(resolved.classic_sequence)
	var score := Native.midi(input.smf)
	var plan := schedule(score)
	var attack := -1
	for e: Dictionary in score.events:
		if (e.status&240)==144 and e.data[1]>0: attack = e.sample
	plan.last_attack = attack
	var synth := Native.adapter()
	var ready: Dictionary = synth.invoke("midi",score.bytes,playback.preferences.capture().bytes,1)
	t.check("stock clock ready",true,ready.ok)
	if not ready.ok: return
	var stats := trace(synth,plan,3)
	synth.invoke("close")
	t.observations.stock_schedule = plan
	t.observations.stock_clock = stats
	t.check("stock repeat callbacks",true,stats.ok)
	t.check("three observed resets match event clock",stats.first.slice(1),stats.wraps)

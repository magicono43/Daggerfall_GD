extends SceneTree
## Focused real classic media check. Supply the read-only ARENA2 path after --.
const SCOPE := "combat-media"
var core := SessionLifecycle.new()
var failures := []
var checks := 0
var timings := {}

class Sources extends RefCounted:
	var classic := preload("res://scripts/data/classic_access.gd").new()
	var media: RefCounted
	var definitions: RefCounted:
		get: return self
	func content_ticket() -> int: return 1
	func query(_domain: String, _resource: String, _model: String) -> Dictionary: return {"ok":false}

class FeedbackCore extends RefCounted:
	var archery: RefCounted:
		get: return self
	var actors: RefCounted:
		get: return self
	var player_actor := "player"
	func cue_current(_event: Dictionary) -> bool: return true
	func appearance_projection(_scope: String, _actor: String) -> Dictionary: return {}

class Replacement extends RefCounted:
	var missing := true
	func export_resource(provider: String, key: String, _kind: String) -> Dictionary:
		if key == "second" and missing: return {"ok":false}
		return {"ok":true,"resource":{"image":Image.create(9,7,false,Image.FORMAT_RGBA8)},"provenance":{"provider":provider,"key":key}}

var data := Sources.new()
func _init() -> void: call_deferred("run")
func check(label: String, passed: bool) -> void:
	checks += 1
	if not passed: failures.append(label)
func content(path: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://content/"+path+".json")).entries

func weapon_cases(w: Control) -> void:
	w._ticket = 1; w._scope = SCOPE
	w._profile = content("combat/first_person")[0].value
	w._sample({"ok":true,"visible":false,"session":SCOPE},0.0)
	check("disabled restore has no work",not w._frames.busy())
	var state := {"ok":true,"visible":false,"source":{"role":"bow","material":"iron","profile":"dfu-item-130"},"hand":"right","session":SCOPE,"attack":{}}
	for bow in [true,false]:
		var name := "bow" if bow else "dagger"
		if not bow: state.source = {"role":"melee","material":"iron","profile":"dfu-item-113"}
		var p: Dictionary = w._profile.profiles[name]
		state.visible = false; state.attack = {}
		var slots: int = data.classic._weapon_sources.size()
		var started := Time.get_ticks_usec()
		w._source_changed(); w._sample(state,0.0)
		var schedule := Time.get_ticks_usec()-started
		for i in 180:
			w._publish_frames()
			if not w._frames.busy(): break
			await process_frame
		var elapsed := Time.get_ticks_usec()-started
		check(name+" completed without consuming live archive slots",not w._frames.busy() and data.classic._weapon_sources.size() == slots)
		var colors: Array = w._remap(state.source)
		var record := int(p.directions.down)
		var sampled := []
		state.visible = true
		for index in (7 if bow else 5):
			var key := JSON.stringify([p.file,record,index,"iron",colors])
			check(name+" prepared "+str(index),w._textures.has(key))
			if not w._textures.has(key): return
			var cached: Dictionary = w._textures[key]
			state.attack = {"bow":bow,"phase":"windup","cancelled":false,"frame_ns":1000000,"elapsed_ns":index*1000000,"direction":"down","marker_ns":2000000,"duration_ns":5000000}
			var start := Time.get_ticks_usec()
			w._sample(state,0.0)
			sampled.append(Time.get_ticks_usec()-start)
			check(name+" unchanged frame timing "+str(index),w._last_key == key and w._texture == cached.texture)
			var actual := data.classic.weapon_image(p.file,record,index,colors)
			check(name+" matching pixels and provenance "+str(index),actual.ok and cached.provenance == actual.provenance and cached.texture.get_image().get_data() == actual.resource.image.get_data())
		timings[name] = {"submit":schedule,"ready":elapsed,"sample":sampled}
	var ref := {"provider":"pack","key":"first"}
	var replacement := {"kind":"sprite","sequences":{"idle":[ref,ref]}}
	state.source.profile = "custom"
	w._prepare_frames(state,replacement)
	w._publish_frames()
	var key := JSON.stringify(ref)
	check("replacement weapon image prepared once",w._replacements.is_empty() and w._textures.has(key) and w._textures[key].provenance == ref)
	w.retire(SCOPE)
	check("retired weapons",not w._frames.busy() and w._textures.is_empty())

func hand_cases(h: Control) -> void:
	var policy: Dictionary = content("magic/casting")[0].value.value.hands
	h.prepare({"session":SCOPE,"hands":policy.magic})
	var started := Time.get_ticks_usec()
	h.prepare({"session":SCOPE,"hands":policy.fire})
	var submit := Time.get_ticks_usec()-started
	for i in 120:
		h._process(0)
		if not h._frames.busy(): break
		await process_frame
	timings.hands = {"submit":submit,"ready":Time.get_ticks_usec()-started}
	check("reselected six frames only",h._textures.size() == 6 and h.sampled_frame == -1)
	for i in 6:
		var entry: Dictionary = h._textures.get(JSON.stringify([policy.fire,i]),{})
		check("logical hand size supports viewport scaling",entry.get("logical") is Vector2)
		var actual := data.classic.casting_image(policy.fire.file,i)
		check("fire hand "+str(i),actual.ok and not entry.is_empty() and entry.geometry == actual.provenance and entry.texture.get_image().get_data() == actual.image.get_data())
	core.casting._scope = SCOPE
	core.casting._policy = {"hands":policy}
	var cast := {"id":"check","selection":{"settings":{"element":"fire"}},"phase":"windup","elapsed_ns":0,"windup_ns":5000000,"recovery_ns":2000000}
	core.casting._casts.player = cast
	timings.hands.sample = []
	for i in 7:
		cast.elapsed_ns = i*1000000
		if i >= 5: cast.phase = "recovery"
		var start := Time.get_ticks_usec()
		h._process(0)
		timings.hands.sample.append(Time.get_ticks_usec()-start)
		check("hand timing "+str(i),h.sampled_frame == i%6 and h.diagnostic.get("frame") == i%6)
	core.casting._casts.clear()
	h.prepare({"session":SCOPE,"hands":policy.magic})
	h.retire(SCOPE)
	check("retire joins pending work",not h._frames.busy() and h._textures.is_empty())

func optional_mappings() -> void:
	var view := preload("res://scripts/av/combat_feedback.gd").new()
	view.core = FeedbackCore.new(); view.providers = data; view._scope = SCOPE
	view._policy = content("combat/feedback")[0].value
	view._policy.erase("environment"); view._policy.erase("audio")
	check("optional mapping policy",view.Data.new().validate_record("stock",view._policy).is_empty())
	var clips := []
	view.prepare_resident_effects(SCOPE,["missing"],clips)
	check("still prepares mapped bow",clips.has(view._policy.swing_sources["dfu-item-130"][0]))
	var event := {"session":SCOPE,"source":{"profile":"dfu-item-130"},"target":"","kind":"release","id":"a","actor":"player","point":[0,0,0]}
	view._arrow_cue(event)
	event.kind = "impact"
	view._arrow_cue(event)
	check("unmapped wall impact is silent",view.diagnostics.is_empty() and view.decisions.is_empty())
	view.free()

func cue_cases(av: Node3D, audio: Node3D) -> void:
	av._scope = SCOPE
	var fire: Dictionary = content("magic/presentation")[1].value
	for name in ["flight","impact"]:
		var v: Dictionary = fire[name]
		var key := JSON.stringify(v.source)
		var start := Time.get_ticks_usec()
		av._prepare_sequence(v,{})
		var ready := Time.get_ticks_usec()
		check(name+" prepared",av._resources.has(key))
		var frames: Dictionary = av.sequence(v)
		timings[name] = [ready-start,Time.get_ticks_usec()-ready]
		var cold: Dictionary = av._decode(v)
		check(name+" identical provenance",frames.ok and cold.ok and frames.provenance == cold.provenance)
		for i in frames.textures.size():
			check(name+" frame "+str(i),frames.textures[i].get_image().get_data() == cold.textures[i].get_image().get_data())
	var mod := {"source":{"kind":"images","frames":[{"provider":"pack","key":"first"},{"provider":"pack","key":"second"}]}}
	var before: int = av.prepared_pixels
	av._prepare_sequence(mod,{})
	check("no partial entry or diagnostic",av.prepared_pixels == before and not av._resources.has(JSON.stringify(mod.source)) and av.diagnostics.is_empty())
	data.media.missing = false
	var retried: Dictionary = av.sequence(mod)
	check("normal retry preserves order",retried.ok and retried.provenance[1].key == "second")
	check("no cue from preview",av.flights.is_empty() and av.impacts.is_empty() and av.pending_audio.is_empty())
	var t := Time.get_ticks_usec()
	audio.prepare_combat_sounds(SCOPE,[3,3,-1,null,{"provider":"invalid"}])
	var warmed := Time.get_ticks_usec()
	check("single prepared sound, no voice",audio._clips.size() == 1 and audio._prepared_count == 1 and audio.voices.is_empty() and audio.submissions == 0 and audio.diagnostics.is_empty())
	var result: Dictionary = audio.prepare_sound(3)
	timings.sound = [warmed-t,Time.get_ticks_usec()-warmed]
	check("bow sound hit",result.ok and not result.has("stream"))
	audio.retire(SCOPE); av.retire(SCOPE)
	check("cues retire",av._resources.is_empty() and av.prepared_pixels == 0 and audio._clips.is_empty() and audio._prepared_count == 0)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1: printerr("Supply the ARENA2 path"); quit(1); return
	var tested := data.classic.prepare(args[0])
	if not tested.ok or not data.classic.activate(tested).ok: printerr("Invalid classic source"); quit(1); return
	core._state.merge({"session":SCOPE,"status":"alive","ready":true},true)
	core._snapshot_view = {}; core.gates.session = SCOPE; core.gates.ready = true; core.player_actor = "player"
	data.media = Replacement.new()
	var weapon := preload("res://scripts/av/first_person_visuals.gd").new()
	var hands := preload("res://scripts/av/casting_hands.gd").new()
	var av := preload("res://scripts/av/spell_presentation.gd").new()
	var audio := preload("res://scripts/av/local_audio.gd").new()
	for node in [weapon,hands,av,audio]:
		node.process_mode = Node.PROCESS_MODE_DISABLED
		node.core = core; node.providers = data
		root.add_child(node)
	await weapon_cases(weapon)
	await hand_cases(hands)
	optional_mappings()
	cue_cases(av,audio)
	for node in [weapon,hands,av,audio]: node.free()
	core.dispose()
	print(JSON.stringify({"suite":"combat-media","checks":checks,"failures":failures,"usec":timings}))
	quit(0 if failures.is_empty() else 1)

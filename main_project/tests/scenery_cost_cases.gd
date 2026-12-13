extends RefCounted
## Synchronous measurements in the isolated PH fixture. Keep the actual
## listener, DATA, world obstruction callback and production voice owners.
const Policy = preload("res://scripts/data/local_audio_policy.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const Scenery = preload("res://scripts/av/dungeon_scenery_audio.gd")
const Package := "test.scenery-cost"
const Samples := 100
const ExtraExports := 512
const Far := Vector3(500,500,500)

static func _package(t: RefCounted, mods: RefCounted, files: Array, media := false) -> String:
	var root: String = mods.root.path_join("Mods/SceneryCost")
	var package: Dictionary = t.manifest(Package)
	package.capabilities = ["data.local-audio-v1"]
	if media: package.capabilities.append("data.media-v1")
	package.content = files
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	return root

static func install_range(t: RefCounted, mods: RefCounted) -> void:
	var root := _package(t,mods,["range.json","binding.json"])
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/av/local_audio.json"))
	var profile: Dictionary = profiles.entries.filter(func(e): return e.id == "dungeon-fire")[0].value
	profile.far_metres = 50.0
	t.write(root.path_join("range.json"),JSON.stringify({"domain":Policy.DOMAIN,"path":"profiles","operation":"add",
		"entries":[{"id":"wide-fire","value":profile}]}))
	var value := {"schema":Policy.SCENERY_SCHEMA,"archive":999,"record":4095,"sound":420,
		"profile":"wide-fire","provenance":{"source":"Controlled single emitter"}}
	t.write(root.path_join("binding.json"),JSON.stringify({"domain":Policy.DOMAIN,"path":Policy.SCENERY,"operation":"add",
		"entries":[{"id":"flat-999-4095","value":value}]}))
	mods.rescan()
	t.check("isolated range package enabled",true,mods.edit(Package,"toggle").ok)

class Layout extends Node:
	var loc: Node
	var wide := ""
	var tie := false
	var point: Vector3
	func dungeon_scenery_sources(ticket: Dictionary) -> Dictionary:
		var projection: Dictionary = loc.dungeon_scenery_sources(ticket)
		# A stock selector matches multiple placements. Alter one detached
		# selector only. No edits to the committed layout or resolved profiles.
		for source: Dictionary in projection.sources:
			if source.id == wide:
				source.archive = 999
				source.record = 4095
			if tie: source.position = point
		return projection

class Providers extends RefCounted:
	var real: RefCounted
	var definitions: RefCounted
	var local_audio_preferences: RefCounted
	var media: RefCounted
	var classic: RefCounted:
		get: return self
	var decoded_at := 0
	var decode_us := 0
	var decodes := 0
	func decode_sound(record: Variant) -> Dictionary:
		var started := Time.get_ticks_usec()
		var result: Dictionary = real.decode_sound(record)
		decoded_at = Time.get_ticks_usec()
		decode_us = decoded_at-started
		decodes += 1
		return result

class Playback extends "res://scripts/av/local_audio.gd":
	var conversion_us := 0
	var admission_us := 0
	func play_background_loop(session: String, source: String, sound: Variant, profile_id: String, point: Vector3) -> Dictionary:
		var started := Time.get_ticks_usec()
		var result := super.play_background_loop(session,source,sound,profile_id,point)
		admission_us = Time.get_ticks_usec()-started
		return result

	func prepare_sound(sound: Variant) -> Dictionary:
		var result := super.prepare_sound(sound)
		# Includes decoded-value projection, stream construction and cache insert.
		conversion_us = Time.get_ticks_usec()-providers.decoded_at
		return result

static func _stats(times: Array) -> Dictionary:
	times.sort()
	return {"n":times.size(),"median_us":(times[49]+times[50])/2.0,"p95_us":times[94],"max_us":times.back()}

static func _conversion(t: RefCounted, providers: Providers, stream: AudioStreamWAV) -> void:
	var raw: Dictionary = providers.real.decode_sound({"ordinal":420})
	var samples: PackedInt32Array = raw.value.projection().samples
	var pcm := stream.data
	var exact := pcm.size() == samples.size()*2 and samples.size() == 27476
	if exact:
		for i in samples.size():
			if pcm.decode_s16(2*i) != samples[i]*256:
				exact = false
				break
	t.check("Burning PCM16 matches all decoded samples",true,exact and stream.mix_rate == 11025 and not stream.stereo)
	if not exact: return
	var decode := []
	var convert := []
	for i in Samples+10:
		var clip := preload("res://scripts/av/audio_clip.gd").resolve(420,providers)
		var converted := Time.get_ticks_usec()-providers.decoded_at
		if not clip.ok or clip.stream.data != pcm:
			t.check("uncached clip parity",true,false)
			return
		if i < 10: continue
		decode.append(providers.decode_us)
		convert.append(converted)
	t.observations.uncached = {"decode":_stats(decode),"convert":_stats(convert)}

static func _steady(audio: Node3D, scenery: Node, point: Vector3) -> Dictionary:
	var selection := []
	var samples := []
	var updates := []
	var obs := {}
	var visited := 0
	for i in Samples+10:
		visited = scenery._sample(point,true,obs)
		var started := Time.get_ticks_usec()
		scenery._sample(point)
		var sampled := Time.get_ticks_usec()
		audio.advance(1.0/60.0)
		var updated := Time.get_ticks_usec()
		if i < 10: continue
		selection.append(obs.selection_us)
		samples.append(sampled-started)
		updates.append(updated-sampled)
	return {"visited":visited,"eligible":obs.eligible,"selected":obs.selected,"voices":audio.voices.size(),
		"selection":_stats(selection),"sample":_stats(samples),"advance":_stats(updates)}

static func _muffling(t: RefCounted, audio: Node3D) -> void:
	var prefs: RefCounted = audio.providers.local_audio_preferences
	var original: Callable = audio.obstruction
	var calls := [0]
	audio.obstruction = func(scope: String, start: Vector3, end: Vector3):
		calls[0] += 1
		return original.call(scope,start,end)
	prefs.select("audio/world_muffling",true)
	var times := []
	for i in Samples:
		# Price a due query separately from ordinary frames between deadlines.
		for voice: Dictionary in audio.voices.values(): voice.sample_at = 0
		var started := Time.get_ticks_usec()
		audio.advance(1.0/60.0)
		times.append(Time.get_ticks_usec()-started)
	t.observations.muffling_due = _stats(times)
	t.check("due muffling uses real LOC",Samples*audio.voices.size(),calls[0])
	prefs.select("audio/world_muffling",false)
	audio.advance(0.0)
	t.check("off skips queries",Samples*audio.voices.size(),calls[0])
	audio.obstruction = original

static func measure(t: RefCounted, ticket: Dictionary) -> void:
	var live: Node3D = t._audio
	var providers := Providers.new()
	providers.real = live.providers.classic
	providers.definitions = live.providers.definitions
	providers.media = live.providers.media
	providers.local_audio_preferences = live.providers.local_audio_preferences
	var layout := Layout.new()
	layout.loc = t.shell.dungeon_assembly
	layout.point = live.listener.global_position
	var scope: String = t.core.snapshot().session
	t._scenery.retire(scope)
	var audio := Playback.new()
	audio.core = t.core
	audio.listener = live.listener
	audio.providers = providers
	audio.obstruction = live.obstruction
	live.add_child(audio)
	var scenery := Scenery.new()
	scenery.assembly = layout
	scenery.playback = audio
	var buses := AudioServer.bus_count
	t.check("60 Hz live listener and eligible playback",true,Engine.physics_ticks_per_second == 60 and t.core.gates.simulation() and audio.listener == t.shell.view.camera)
	if t.result().ok: _course(t,ticket,layout,scenery,audio,providers)
	scenery.retire(scope)
	t.check("measured playback released",true,audio.voices.is_empty() and AudioServer.bus_count == buses)
	audio.retire(scope)
	audio.free()
	scenery.free()
	layout.free()

static func _course(t: RefCounted, ticket: Dictionary, layout: Layout, scenery: Node, audio: Playback, providers: Providers) -> void:
	var point := layout.point
	var started := Time.get_ticks_usec()
	scenery.activate(ticket)
	var activation := Time.get_ticks_usec()-started
	var scope: String = scenery._scope
	var anchors := {}
	for bucket: Array in scenery._cells.values():
		for source: Dictionary in bucket: anchors[source.id] = source.position
	t.check("53 unchanged placements",53,anchors.size())
	t.check("inactive far costs no voices",0,scenery._sample(Far,true))
	t.observations.idle = _steady(audio,scenery,Far)
	t.check("no decode until admission",0,providers.decodes)
	if not t.result().ok: return
	started = Time.get_ticks_usec()
	scenery._sample(point)
	var cold := Time.get_ticks_usec()-started
	t.check("cold opening admission",[t.OpeningFire],audio.voices.keys())
	if not t.result().ok: return
	var first: Dictionary = audio.voices[t.OpeningFire]
	var bus: String = first.filter_bus
	started = Time.get_ticks_usec()
	scenery._sample(Far)
	var release := Time.get_ticks_usec()-started
	t.check("exit frees node and bus",true,not is_instance_valid(first.node) and AudioServer.get_bus_index(bus) < 0)
	started = Time.get_ticks_usec()
	scenery._sample(point)
	var warm := Time.get_ticks_usec()-started
	var returned: Dictionary = audio.voices.get(t.OpeningFire,{})
	t.check("warm return reuses decode and creates a new player and filter bus",true,providers.decodes == 1 and returned.get("serial") != first.serial and returned.get("started",false) and AudioServer.get_bus_index(returned.filter_bus) > 0 and returned.effective_gain == first.effective_gain and first.effective_gain > 0)
	if not t.result().ok: return
	t.observations.first_use = {"activation_us":activation,"cold_sample_us":cold,"decode_us":providers.decode_us,
		"convert_cache_us":audio.conversion_us,"warm_sample_us":warm,"warm_player_bus_us":audio.admission_us,
		"exit_sample_us":release,"gain":returned.effective_gain}
	t.observations.stock = _steady(audio,scenery,point)
	t.check("stock selection",[t.OpeningFire],t.observations.stock.selected)
	t.check("stock localized lookup",1,t.observations.stock.visited)
	_conversion(t,providers,returned.node.stream)
	if not t.result().ok: return
	var ids := anchors.keys()
	ids.sort()
	for id: String in ids:
		var distance := point.distance_to(anchors[id])
		if distance > 10 and distance < 20:
			layout.wide = id.trim_prefix("dungeon-scenery:")
			break
	t.check("wide control otherwise out of range",false,layout.wide.is_empty())
	if not t.result().ok: return
	scenery.retire(scope)
	started = Time.get_ticks_usec()
	scenery.activate(ticket)
	t.observations.mixed_activation_us = Time.get_ticks_usec()-started
	var mixed := _steady(audio,scenery,point)
	t.observations.mixed = mixed
	var other := "dungeon-scenery:"+layout.wide
	t.check("mixed range admits exactly two in gain order",[other,t.OpeningFire],mixed.selected)
	t.check("actual independent loops",true,mixed.voices == 2 and mixed.eligible == 2 and audio.voices.has(other) and audio.voices[other].effective_gain > returned.effective_gain)
	t.check("only one profile changed",true,audio.voices.has(other) and audio.voices[other].profile.far_metres == 50.0 and audio.voices[t.OpeningFire].profile.far_metres == 5.0)
	if not t.result().ok: return
	_muffling(t,audio)
	scenery.retire(scope)
	layout.wide = ""
	layout.tie = true
	scenery.activate(ticket)
	var tied := _steady(audio,scenery,point)
	t.observations.tied = tied
	t.check("all tied candidates eligible",53,tied.eligible)
	t.check("four stable identity winners",ids.slice(0,4),tied.selected)
	t.check("four voices within sixteen",4,audio.voices.size())
	for i in 13: audio.play(scope,"fg-"+str(i),420,"player-step",Vector3.ZERO,Callable(),true,0.0)
	scenery._sample(point)
	t.check("foreground reclaims a loop and retains budget",true,audio.voices.size() == 16 and scenery._playing.size() == 3 and audio.voices.has("fg-12"))
	for i in 13: audio.stop_source("fg-"+str(i))

static func publication(t: RefCounted, classic_source: String, large: bool) -> void:
	var c: RefCounted = t.host.controller
	var mods: RefCounted = c.mods
	var root := _package(t,mods,["exports.json","scenery.json"],true)
	var entries := [Media.export_entry("fire","fire.wav.bytes","pcm-wav-v1","audio")]
	var wav := FileAccess.open(root.path_join("fire.wav.bytes"),FileAccess.WRITE)
	wav.store_buffer(FileAccess.get_file_as_bytes("res://content/media/native/clicks.wav.bytes"))
	wav.close()
	# Distinct real package paths, same short Vorbis payload to control size.
	var tone := FileAccess.get_file_as_bytes(Media.ROOT+"/tone.ogg.bytes")
	for index in (ExtraExports if large else 0):
		var key := "other-%04d" % index
		var file := FileAccess.open(root.path_join(key+".ogg.bytes"),FileAccess.WRITE)
		file.store_buffer(tone)
		file.close()
		entries.append(Media.export_entry(key,key+".ogg.bytes","vorbis-v1","audio"))
	t.write(root.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",entries)))
	var sound := {"provider":Package,"key":"fire"}
	t.write(root.path_join("scenery.json"),JSON.stringify({"domain":Policy.DOMAIN,"path":Policy.SCENERY,
		"operation":"patch","entries":[{"id":"flat-210-1","value":{"sound":sound}}]}))
	mods.rescan()
	t.check("media package enabled",true,mods.edit(Package,"toggle").ok)
	if not t.result().ok: return
	var registry: RefCounted = c.providers.definitions
	registry.measure_reference_inputs = true
	var started := Time.get_ticks_usec()
	c.select_folder(classic_source)
	var elapsed := Time.get_ticks_usec()-started
	t.check("complete composition prepared",true,c.prepared_content.ok)
	if not c.prepared_content.ok:
		t.observations.failure = c.prepared_content.get("issues",[]).slice(0,2)
		return
	var raw: Dictionary = registry.timings.validators[Policy.DOMAIN]
	var media: RefCounted = c.providers.media
	var counts: Dictionary = registry.catalog_counts()
	t.observations.publication = {"domains":registry._adapters.size(),"resources":counts.resources,"records":counts.records,
		"exports":entries.size(),"decoded":media.measurements.decoded_exports,"bytes":media.measurements.source_bytes,
		"local_audio":raw,"media":registry.timings.validators["media.assets"],"prepare_us":registry.timings.prepare_usec,
		"provider_us":c.providers.preparation_timings.total_usec,"select_folder_us":elapsed}
	t.check("every selected export decoded",entries.size(),media.measurements.decoded_exports)
	t.check("only one selected audio export",1,registry._candidate.resources[Policy.DOMAIN+":"+Policy.SCENERY].records.values().filter(func(row): return row.value.sound is Dictionary and row.value.sound.has("provider")).size())
	t.check("all exports present in candidate",entries.size(),registry._candidate.resources["media.assets:exports/"+Package].records.size())
	if not t.result().ok: return
	var registration: Dictionary = registry._adapters[Policy.DOMAIN]
	var projected: Dictionary = registry.reference_projection(registry._candidate.resources,registration.declaration)
	var supplied: Dictionary = projected.get("media.assets:exports/"+Package,{}).get("records",{})
	t.check("only referenced media supplied",["fire"],supplied.keys())
	t.check("one target requested",1,raw.supplied.requested_targets)
	if not t.result().ok: return
	supplied.fire.value.type = "image"
	t.check("mutating the projected export leaves DATA unchanged","audio",registry._candidate.resources["media.assets:exports/"+Package].records.fire.value.type)
	var samples := []
	var failures := 0
	for i in Samples+10:
		started = Time.get_ticks_usec()
		var projection: Dictionary = registry.reference_projection(registry._candidate.resources,registration.declaration)
		var issues: Array = registration.adapter.validate_references(projection)
		projection = {}
		var duration := Time.get_ticks_usec()-started
		if not issues.is_empty(): failures += 1
		if i >= 10: samples.append(duration)
	t.observations.publication.isolated = _stats(samples)
	t.check("all repeated validations succeed",0,failures)
	var ticket: int = c.prepared_content.ticket
	c.continue_to_menu("run")
	t.check("published current candidate and locked package order",true,c.menu_entered and registry.content_ticket() == ticket and mods.locked)
	if not c.menu_entered: return
	var binding: Dictionary = registry.query(Policy.DOMAIN,Policy.SCENERY,"flat-210-1").record
	t.check("locked selector and provenance",true,binding.value.sound == sound and binding.fields.sound.provider == Package)
	t.check("exact WAV available",true,media.export_resource(Package,"fire","audio").ok)
	if large: t.check("unrelated media remains available",true,media.export_resource(Package,"other-0511","audio").ok)
	t.check("locked rebuild rejected",false,registry.prepare(mods,false).ok)

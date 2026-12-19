extends "res://tests/spell_presentation_cases.gd"
## Real publication and presenter; only content, grants and owner clock controlled.
var _profiles_input := {}
var _loose_input := {}
func tick(ms: int) -> Dictionary:
	if stage == "mod-native-reader" and not shell.spell_presentation.flights.is_empty():
		var node: Sprite3D = shell.spell_presentation.flights.values()[0].node
		observations.restored_sprite_height = node.pixel_size*node.texture.get_height()
	return super.tick(ms)
func configure(h: Control) -> void:
	super.configure(h)
	check("fixture declares baseline cast target",true,h.controller.providers.media.register_target("review.cast","audio",["review.cast-alias"],func(): return h.controller.providers.classic.decode_sound({"ordinal":84})).ok)
	if stage == "mod-native-reader":
		# The persisted startup profile can prepare before run(). Stage this edit
		# before controller.start() captures loose bytes for the new application.
		var path := sandbox.path_join("user/Overrides/fx-policy.json")
		var edited: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		edited.entries[1].value.flight.height_metres = 0.75
		write(path,JSON.stringify(edited))
func install_review() -> void:
	var saved := stage; stage = "native"; install_cases(); stage = saved
	install_av_mod()
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_av_root.path_join("mod.json")))
	package.content = ["exports.json","profile.json","targets.json","routes.json","spells.json","sources.json","scenario.json"]
	package.capabilities.append_array(["data.local-audio-v1","data.magic-definitions-v1","data.item-spell-inputs-v1","data.m2-scenario-v1"])
	write(_av_root.path_join("mod.json"),JSON.stringify(package))
	var input: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/presentation.json"))
	for row: Dictionary in input.entries:
		if row.id == "default":
			for element in Magic.ELEMENTS: row.value.elements[element] = "review-"+element
			row.value.spells = {"starter-fire-dart":"review","review-bad-dart":"bad-impact","review-quiet-dart":"quiet","review-classic":"review-heal"}
			row.value.budget = {"flights":1,"impacts":1,"audio":2}
		else: row.id = "review-"+row.id
	_av_profile.cast_audio.clip = {"target":"review.cast-alias"}
	_av_profile.provenance = {"fixture":"Explicit mod review sprites/audio; current owner authority unchanged"}
	_av_profile.cast_audio.player = "review-route"
	_av_profile.impact_audio.clip = {"target":"asset.spell.review.hit"}
	_av_profile.impact.fps = 1 # Two-second active cue for overlapping-contact tests.
	var bad := _av_profile.duplicate(true)
	bad.impact.source = {"kind":"classic","archive":375,"record":4095}; bad.impact_audio.clip = null
	var quiet := _av_profile.duplicate(true)
	quiet.flight = null; quiet.impact = null; quiet.cast_audio.clip = null; quiet.impact_audio.clip = null; quiet.impact_modes = []
	var heal := quiet.duplicate(true); heal.cast_audio.clip = {"target":"spellbook.open"}
	heal.cast_audio.player = "player-swing"
	input.entries.append_array([{"id":"review","value":_av_profile},{"id":"bad-impact","value":bad},{"id":"quiet","value":quiet},{"id":"review-heal","value":heal}])
	input.operation = "replace"; input.entries.reverse(); _profiles_input = input
	write(_av_root.path_join("profile.json"),JSON.stringify(input))
	write(_av_root.path_join("targets.json"),JSON.stringify(MediaFixture.envelope("targets","add",[MediaFixture.target("asset.spell.review.hit","spell.review","tone","audio")])))
	var routes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/av/local_audio.json"))
	var route: Dictionary = routes.entries.filter(func(e: Dictionary): return e.id == "world-impact")[0].value
	route.gain = 0.4
	write(_av_root.path_join("routes.json"),JSON.stringify({"domain":"av.local-audio","path":"profiles","operation":"add","entries":[{"id":"review-route","value":route}]}))
	var spells: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json"))
	var dart: Dictionary = spells.entries.filter(func(e: Dictionary): return e.id == "starter-fire-dart")[0].value
	write(_av_root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":[{"id":"review-bad-dart","value":dart},{"id":"review-quiet-dart","value":dart}]}))
	var bytes := PackedByteArray(); bytes.resize(89)
	bytes[0] = 10; bytes[1] = 8
	for i in range(2,6): bytes[i] = 255
	bytes[6] = 4; bytes[23] = 100; bytes[25] = 1
	bytes[32] = 1; bytes[33] = 1; bytes[36] = 1
	var name_bytes := "review-classic".to_ascii_buffer()
	for i in name_bytes.size(): bytes[47+i] = name_bytes[i]
	var decoded: Dictionary = Magic.Inputs.Formats.decode("spells-std-v1",bytes,"controlled://spell-presentation-review")
	var data: Dictionary = decoded.records["0"]; data.erase("kind")
	var source := {"id":"review-classic","value":Magic.Inputs.value("spell_source",data,["spell:0"])}
	write(_av_root.path_join("sources.json"),JSON.stringify({"domain":Magic.Inputs.DOMAIN,"path":"catalog","operation":"add","entries":[source]}))
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Health/scenario.json")))
	for id in ["review-bad-dart","review-quiet-dart","review-classic"]: scenario.entries[0].value.magic.grants.append({"spell":id,"source":"spell-presentation-review","protected":false})
	write(_av_root.path_join("scenario.json"),JSON.stringify(scenario))
	var override_root: String = host.controller.mods.root.path_join("Overrides")
	DirAccess.make_dir_recursive_absolute(override_root.path_join("media"))
	Image.load_from_file(_av_root.path_join("frame1.png")).save_png(override_root.path_join("media/frame.png"))
	var wave := FileAccess.open(override_root.path_join("media/tone.wav"),FileAccess.WRITE)
	wave.store_buffer(FileAccess.get_file_as_bytes(_av_root.path_join("tone.wav"))); wave.close()
	write(override_root.path_join("fx-exports.json"),JSON.stringify(MediaFixture.envelope("exports","add",[MediaFixture.export_entry("frame","media/frame.png"),MediaFixture.export_entry("tone","media/tone.wav","pcm-wav-v1","audio")])))
	write(override_root.path_join("fx-targets.json"),JSON.stringify(MediaFixture.envelope("targets","patch",[{"id":"asset.spell.review.hit","value":{"asset":{"provider":"@loose","key":"tone"}}}])))
	var visual: Dictionary = _av_profile.flight.duplicate(true)
	visual.height_metres = 0.75 if stage == "mod-native-reader" else 0.55
	visual.steady_frame = 1; visual.source.frames[1] = {"provider":"@loose","key":"frame"}
	_loose_input = {"domain":AV.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"default","value":{"queue_ms":1700}},{"id":"review","value":{"flight":visual}}]}
	write(override_root.path_join("fx-policy.json"),JSON.stringify(_loose_input))
	write(sandbox.path_join(stage+"-loose-policy.json"),JSON.stringify(_loose_input))
	host.controller.mods.rescan()
func candidate_cases() -> void:
	var targets := MediaFixture.envelope("targets","add",[MediaFixture.target("asset.spell.review.hit","spell.review","tone","audio"),MediaFixture.target("review.cast","spell.review","tone","audio")])
	write(_av_root.path_join("targets.json"),JSON.stringify(targets)); host.controller.mods.rescan(); host.controller.check_content()
	check("canonical replacement validates through alias",true,host.controller.prepared_content.ok)
	var aliased: Dictionary = host.controller.providers.media.resolve("review.cast-alias","audio",host.controller.providers.definitions._serial)
	check("alias reaches selected target replacement",true,aliased.ok and aliased.get("target") == "review.cast" and aliased.get("provenance",{}).get("provider") == "spell.review")
	targets.entries.pop_back(); write(_av_root.path_join("targets.json"),JSON.stringify(targets))
	var cases := []
	for target in ["review.missing","spellbook.frame"]:
		var input := _profiles_input.duplicate(true)
		input.entries.filter(func(e: Dictionary): return e.id == "review")[0].value.cast_audio.clip = {"target":target}; cases.append(input)
	var input := _profiles_input.duplicate(true)
	input.entries.filter(func(e: Dictionary): return e.id == "default")[0].value.spells["missing-spell"] = "review"; cases.append(input)
	for i in cases.size():
		write(_av_root.path_join("profile.json"),JSON.stringify(cases[i])); host.controller.mods.rescan(); host.controller.check_content()
		check("invalid target/mapping rejects "+str(i),false,host.controller.prepared_content.ok)
		check("invalid candidate publishes no MAGIC "+str(i),true,host.controller.providers.magic_data._index.is_empty())
	write(_av_root.path_join("profile.json"),JSON.stringify(_profiles_input)); host.controller.mods.rescan(); host.controller.check_content()
	check("repaired complete candidate validates",true,host.controller.prepared_content.ok)
func captured_cases(av: Node3D, loaded: Dictionary) -> void:
	var override_root: String = host.controller.mods.root.path_join("Overrides")
	var changed := _loose_input.duplicate(true); changed.entries[1].value.flight.height_metres = 9
	write(override_root.path_join("fx-policy.json"),JSON.stringify(changed))
	check("edited loose profile is not adopted",0.55,av.profile("starter-fire-dart","fire").value.flight.height_metres)
	var pixel: Color = loaded.textures[1].get_image().get_pixel(32,32)
	var path: String = override_root.path_join("media/frame.png")
	var original := FileAccess.get_file_as_bytes(path)
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8); image.fill(Color.MAGENTA); image.save_png(path)
	var read: Dictionary = host.controller.providers.media.export_resource("@loose","frame","image")
	check("edited loose image is not adopted",pixel,read.resource.image.get_pixel(32,32))
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_buffer(original); file.close()
	write(override_root.path_join("fx-policy.json"),JSON.stringify(_loose_input))
	var media: RefCounted = host.controller.providers.media
	var detached: Dictionary = media.target_declaration("review.cast-alias"); detached.type = "image"
	check("owner target declaration is detached","audio",media.target_declaration("review.cast-alias").type)
	var started := Time.get_ticks_usec()
	for i in 1000: media.target_declaration("review.cast-alias")
	observations.target_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started,"composition":"complete current adapters / installed and loose overrides"}
func optional_cases() -> void:
	var av: Node3D = shell.spell_presentation
	refill(); check("first overlap shot starts",true,begin_spell("starter-fire-dart").ok)
	check("first overlap releases",true,tick(200).ok); check("first overlap contacts",true,tick(200).ok); await show_frames()
	check("first cue occupies the one-impact budget",1,av.impacts.size())
	if av.impacts.is_empty(): return
	var retained: String = av.impacts.keys()[0]
	check("optional bad cue shot starts",true,begin_spell("review-bad-dart").ok)
	check("optional bad cue releases",true,tick(200).ok); check("optional bad cue contact completes",true,tick(200).ok); await show_frames()
	check("unavailable optional impact preserves active valid cue",true,av.impacts.has(retained))
	check("unavailable impact identifies selected profile",true,av.diagnostics.has("bad-impact:impact"))
	check("optional media fault does not retain effect work",{},core.health_effects._pending)
	check("optional flight is finished",{},core.casting._flights)
	check("remaining cues expire",true,tick(2500).ok); await show_frames()
	var counts: Dictionary = av.submissions.duplicate(true)
	refill(); check("quiet shot starts",true,begin_spell("review-quiet-dart").ok)
	check("quiet shot releases",true,tick(200).ok); await show_frames()
	check("null flight leaves real authoritative delivery",1,core.casting._flights.size())
	check("null flight creates no substitute sprite",{},av.flights)
	check("quiet contact settles",true,tick(200).ok); await show_frames()
	check("null clips do not fall back to stock",counts,av.submissions)
	check("null impact creates no substitute sprite",{},av.impacts)
func npc_cue() -> void:
	var ctx: Dictionary = core.casting.world.context()
	var roster: Array = core.enemies.sensory_roster(core.snapshot().session)
	check("native NPC review roster is available",true,ctx.ok and not roster.is_empty())
	if not ctx.ok or roster.is_empty(): return
	var actor: String = roster[0]
	check("NPC review grant uses actual knowledge owner",true,core.magic.initialize_npc(core.provider,core.snapshot().session,actor,[{"spell":"starter-fire-dart","source":"presentation-review","protected":false}]).ok)
	check("NPC review spell prepares",true,npc_selection(actor,"starter-fire-dart",{"origin":ctx.poses[actor].eye,"direction":Vector3.FORWARD}).ok)
	check("NPC deliberately starts shared cast",true,attempt_cast(actor).ok)
	check("NPC release settles",true,tick(200).ok); await show_frames()
	var event: Dictionary = cues.back()
	var id: String = "spell:"+event.cast+":release"
	check("NPC uses exact spell profile and spatial alias clip",true,shell.local_audio.voices.has(id) and shell.local_audio.voices[id].node is AudioStreamPlayer3D)
	if stage == "mod-review": await check_menu_audio(id,"message")
	check("NPC independent flight completes",true,tick(8000).ok); await show_frames()
	check("NPC review knowledge releases",true,core.magic.release_npc(core.provider,core.snapshot().session,actor).ok)
func run(h: Control, input: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = input.sandbox; stage = input.stage
	install_review(); host.controller.select_folder(input.classic_source)
	check("registered target and alias validate in complete composition",true,host.controller.prepared_content.ok)
	observations.preparation = host.controller.providers.definitions.timings.duplicate(true)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	if stage == "mod-repro": return result()
	if stage == "mod-invalid": candidate_cases(); return result()
	host.controller.continue_to_menu("save" if stage in ["mod-native","mod-native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.casting.presentation_cue.connect(cue_observed); core.state_changed.connect(hold_native)
	if stage == "mod-native-reader":
		await cold_reader()
		check("fresh restore uses changed cosmetic profile",0.75,observations.get("restored_sprite_height"))
	else:
		select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
		check("modded ordinary PH enters",true,core.snapshot().ready)
		if not core.snapshot().ready: return result()
		host.set_physics_process(false); hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
		var av: Node3D = shell.spell_presentation
		check("reordered and renamed element IDs resolve","review-fire",av.profile("","fire").id)
		check("exact native spell mapping overrides element","review",av.profile("starter-fire-dart","fire").id)
		check("classic source mapping has its own identity","review-heal",av.profile("review-classic","magic").id)
		check("captured loose policy wins",1700,int(av._policy.queue_ms))
		check("captured loose geometry wins",0.55,av.profile("starter-fire-dart","fire").value.flight.height_metres)
		var clips := []
		av.prepare_resident_spells(core.snapshot().session,["starter-fire-dart"],clips)
		var visual: Dictionary = av.profile("starter-fire-dart","fire").value.flight
		check("exact loose sequence prepared before delivery",true,av._resources.has(JSON.stringify(visual.source)))
		var loaded: Dictionary = av.sequence(visual)
		check("loose frame provenance reaches actual resource","@loose",loaded.provenance[1].provider)
		captured_cases(av,loaded)
		var resolved: Dictionary = preload("res://scripts/av/audio_clip.gd").resolve({"target":"asset.spell.review.hit"},host.controller.providers.classic,host.controller.providers.media)
		check("loose target audio provenance reaches actual resource","@loose",resolved.provenance.provider)
		# Shared physical/AV exercise, with this review's nonzero steady frame.
		var saved := stage; stage = "mod"; await stock_shot(); stage = saved
		refill(); check("classic heal setup",true,set_pool(core.player_actor,"health",20).ok)
		observations.classic_quote = core.magic.current_quote(selection(core.player_actor,"review-classic"))
		var cast: Dictionary = begin_spell("review-classic")
		observations.classic_cast = cast
		check("classic source spell casts",true,cast.ok)
		check("classic source releases",true,tick(200).ok); await show_frames()
		check("classic source still heals actual CHAR",true,health() > 20)
		check("classic recovery",true,tick(80).ok)
		await optional_cases()
		await npc_cue()
		if stage == "mod-native": await native_checks()
	observations.cues = cues.duplicate(true)
	host.set_physics_process(true); core.gates.release(hold,"casting-test"); await return_title()
	check("review cues retire",{},shell.spell_presentation.impacts)
	check("review audio queue retires",[],shell.spell_presentation.pending_audio)
	check("return to title preserves content lock","locked",host.controller.providers.definitions.preparation_gate().kind)
	return result()

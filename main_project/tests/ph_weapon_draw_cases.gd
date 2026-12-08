extends "res://tests/ph_geometry_cases.gd"
## Direct ordinary PH draw-sound reproduction; no preceding combat suite.
const Clip = preload("res://scripts/av/audio_clip.gd")
class MissingPlayback extends Node3D:
	var listener: Camera3D
	var delegate: Node3D
	var voices := {}
	var calls := 0
	func stop_source(id: String) -> void: delegate.stop_source(id)
	func play(_session: String, _source: String, _sound: Variant, _profile: String, _point: Vector3, _anchor: Callable, _ongoing: bool, _gain: float, _presentation: bool, _priority: int) -> Dictionary:
		calls += 1; return {"ok":false,"kind":"controlled-missing-optional-draw-clip"}
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-weapon-draw-v1"; return r
func press(code: Key) -> void:
	key(code,true); await frames(1); key(code,false); await frames(1)
func draw_voices() -> Array:
	return shell.local_audio.voices.keys().filter(func(id): return id.begins_with("weapon-draw:"))
func digest(bytes: PackedByteArray) -> String:
	var hash_ := HashingContext.new(); hash_.start(HashingContext.HASH_SHA256); hash_.update(bytes); return hash_.finish().hex_encode()
func canonical_pcm(stream: AudioStreamWAV) -> PackedByteArray:
	if stream.format != AudioStreamWAV.FORMAT_8_BITS: return stream.data
	var pcm := PackedByteArray(); pcm.resize(stream.data.size()*2)
	for i in stream.data.size(): pcm.encode_s16(i*2,stream.data.decode_s8(i)*256)
	return pcm
func facts() -> Dictionary:
	return {"vitals":core.actors.vital_projection(core.snapshot().session,core.player_actor).current,"practice":core.actors.activity_projection(core.snapshot().session,core.player_actor).practice.duplicate(),"items":core.items._possessions.duplicate(true)}
func install_mod() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/DrawSound")
	var package := manifest("draw.sound"); package.content = ["sounds.json","media.json"]; package.capabilities = ["data.item-equipment-v1","data.media-v1"]
	write(root.path_join("mod.json"),JSON.stringify(package))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/equipment_sounds.json")).entries[0].value
	policy.weapons["dfu-item-113"] = "bow"
	write(root.path_join("sounds.json"),JSON.stringify({"domain":"item.equipment","path":"profiles","operation":"patch","entries":[{"id":"equip-sounds","value":{"weapons":policy.weapons}}]}))
	var wav := AudioStreamWAV.new(); wav.format = AudioStreamWAV.FORMAT_8_BITS; wav.mix_rate = 8000
	var samples := PackedByteArray(); samples.resize(4000)
	for i in samples.size(): samples[i] = 128+int(32*sin(TAU*220*i/8000.0))
	wav.data = samples; wav.save_to_wav(root.path_join("draw.wav"))
	var Media = preload("res://tests/replacement_fixture.gd")
	write(root.path_join("media.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("draw","draw.wav","pcm-wav-v1","audio")])))
	write(host.controller.mods.root.path_join("Overrides/draw.json"),JSON.stringify(Media.envelope("targets","replace",[Media.target("inventory.equip.bow","draw.sound","draw","audio")])))
	host.controller.mods.rescan(); host.controller.mods.edit("draw.sound","toggle")
func inventory_button(id: String) -> void:
	var view: RefCounted = shell.inventory_view
	check("stock Inventory control: "+id,true,is_instance_valid(view.buttons.get(id)))
	if is_instance_valid(view.buttons.get(id)): view.buttons[id].pressed.emit()
	shell.render(); await frames(2)
func equip_record(record: Dictionary) -> void:
	await press(KEY_B); shell.render(); await inventory_button("mode-equip")
	var view: RefCounted = shell.inventory_view
	for slot in ["right-hand","left-hand"]:
		if view._equipment.items.values().any(func(e): return slot in e.reserves): await inventory_button("slot-"+slot)
	var id: String = "item-carried-"+record.id.category+"-"+record.id.number
	check("real carried weapon has stock focus target",true,is_instance_valid(view.buttons.get(id)))
	if is_instance_valid(view.buttons.get(id)): view.buttons[id].grab_focus()
	await frames(2); await inventory_button("slot-right-hand"); await inventory_button("exit")
	for i in 600:
		var p: Dictionary = core.player_combat.projection()
		if p.preparation_ns.left == 0 and p.preparation_ns.right == 0: break
		await frames(1)
	check("real ITEM source matches equipped weapon",record.profile,core.player_combat.source().get("source",{}).get("profile"))
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage == "mod": install_mod()
	host.controller.select_folder(fixture.classic_source)
	check("ordinary complete PH composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
	check("ordinary PH gameplay ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var scope: String = core.snapshot().session
	var before := draw_voices().size(); await press(KEY_X)
	check("empty hands draw silently",before,draw_voices().size())
	var records: Array = core.items._possessions.values().duplicate(true)
	for profile in ["dfu-item-113","dfu-item-124","dfu-item-127","dfu-item-122"]:
		var candidates := records.filter(func(r): return r.profile == profile)
		check("ordinary review kit includes "+profile,true,not candidates.is_empty())
		if candidates.is_empty(): continue
		await equip_record(candidates[0])
		if not core.player_combat.projection().drawn: await press(KEY_X)
		var count := draw_voices().size(); await press(KEY_X)
		check("sheathing does not add draw audio: "+profile,true,draw_voices().size() <= count)
		for voice in draw_voices(): shell.local_audio.stop_source(voice)
		var unchanged := facts(); await press(KEY_X)
		check("successful unsheathe submits weapon audio: "+profile,1,draw_voices().size())
		check("draw sound changes no vitals/practice/custody: "+profile,unchanged,facts())
		if stage == "baseline": break
		if draw_voices().is_empty(): continue
		var voice: Dictionary = shell.local_audio.voices[draw_voices()[0]]
		var key: String = host.controller.providers.inventory_art.equip_sound({"kind":"weapon","profile":profile},"stock")
		var expected: Dictionary = Clip.resolve({"target":"inventory.equip."+key},host.controller.providers.classic,host.controller.providers.media)
		check("actual playback uses selected resolved clip: "+profile,digest(expected.stream.data),digest(voice.node.stream.data))
		check("draw is a real listener playback instance: "+profile,true,voice.node is AudioStreamPlayer and voice.node.playing and not voice.presentation_clock)
		check("draw uses existing effects playback profile: "+profile,"listener",voice.profile.routing)
		if stage == "mod" and profile == "dfu-item-113":
			check("installed weapon-family mapping reaches unsheathe","bow",key)
			check("captured loose media target wins","draw.sound",host.controller.providers.media.resolve("inventory.equip.bow","audio").provenance.provider)
		for i in 4: shell.combat_feedback._process(0)
		check("render polling cannot replay draw",1,draw_voices().size())
		var held := InputEventKey.new(); held.physical_keycode = KEY_X; held.pressed = true
		host.get_viewport().push_input(held); await frames(1); held.echo = true; host.get_viewport().push_input(held); await frames(1)
		check("held ready echo does not redraw",false,core.player_combat.projection().drawn)
		held.pressed = false; held.echo = false; host.get_viewport().push_input(held); await frames(1)
		await press(KEY_X)
		var gate: int = core.gates.acquire("draw-review-input",scope,["input"])
		count = draw_voices().size(); check("blocked ready request rejects",false,core.player_combat.request_ready().ok)
		check("blocked request produces no new cue",count,draw_voices().size()); core.gates.release(gate,"draw-review-input")
		for id in draw_voices(): shell.local_audio.stop_source(id)
	if stage != "baseline":
		var hashes := {}
		for pair in [["short-blade",377],["long-blade",378],["two-handed-blade",379],["staff",380],["mace",413],["flail",414],["axe",415],["bow",416]]:
			var decoded: Dictionary = Clip.resolve({"target":"inventory.equip."+pair[0]},host.controller.providers.classic,host.controller.providers.media)
			check("weapon family decodes: "+pair[0],true,decoded.ok)
			if decoded.ok:
				hashes[pair[0]] = digest(decoded.stream.data)
				if stage == "stock":
					# SoundClips values address archive ordinals, not numeric record
					# identities. Compare canonical samples across 8/16-bit storage.
					var classic: Dictionary = host.controller.providers.classic.decode_sound({"ordinal":pair[1]}).value.projection()
					var pcm := PackedByteArray(); pcm.resize(classic.samples.size()*2)
					for i in classic.samples.size(): pcm.encode_s16(i*2,classic.samples[i]*256)
					check("family resolves exact DFU archive ordinal: "+pair[0],pair[1],decoded.provenance.ordinal)
					check("family PCM matches selected archive entry: "+pair[0],digest(pcm),digest(canonical_pcm(decoded.stream)))
		observations.family_pcm_sha256 = hashes
		var real: Node3D = shell.combat_feedback.playback
		var missing := MissingPlayback.new(); missing.delegate = real; missing.voices = real.voices; missing.listener = real.listener; host.add_child(missing)
		shell.combat_feedback.playback = missing
		if core.player_combat.projection().drawn: await press(KEY_X)
		await press(KEY_X)
		check("optional failed audio does not reject draw",true,core.player_combat.projection().drawn and missing.calls == 1)
		check("optional failure retains one useful diagnostic","controlled-missing-optional-draw-clip",shell.combat_feedback.diagnostics.get("weapon-draw",{}).get("kind"))
		check("optional failure does not acquire a required-art hold",0,shell.combat_feedback._required_hold)
		shell.combat_feedback.playback = real; missing.queue_free()
		await press(KEY_X); await press(KEY_X)
		check("next successful draw releases optional fault",false,shell.combat_feedback.diagnostics.has("weapon-draw"))
		shell.combat_feedback.retire(scope)
		check("AV retirement stops its active draw voices",0,draw_voices().size())
		shell.combat_feedback._process(0)
		check("rebound AV cannot replay drawn intent",0,draw_voices().size())
		await press(KEY_X); await press(KEY_X)
		check("fresh draw after AV rebind gets a new live cue",1,draw_voices().size())
		if stage == "stock":
			var stale := {"session":scope,"actor":core.player_actor,"source":core.player_combat.source().source}
			if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
			var slot: Dictionary = await save_named("Drawn weapon silent restore")
			check("drawn weapon has settled native save",false,slot.is_empty())
			await load_slot(slot)
			check("native restores drawn intent silently",true,core.snapshot().ready and core.player_combat.projection().drawn and draw_voices().is_empty())
			shell.combat_feedback.weapon_readied(stale)
			check("retired draw callback cannot play in new scope",0,draw_voices().size())
		if DisplayServer.get_name() != "headless": await capture(host,"weapon-draw-review")
	await return_title()
	check("retirement releases live draw playback",0,draw_voices().size())
	return result()

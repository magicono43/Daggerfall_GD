extends "res://tests/ph_door_cases.gd"
## Focused PH combat course: actual entry, stock input/UI and native cold load.
var combat_samples := []
var environment_events := []
var _duplicate_checks := 0
var _last_impact_source := ""
func _on_environment(event: Dictionary) -> void:
	environment_events.append(event.duplicate(true))
	if event.kind == "mechanism":
		var sources: Array = shell.local_audio.voices.keys().filter(func(id: String): return id.begins_with("mechanism-") and id.ends_with("-bash"))
		check("real door bash retains one existing cue",1,sources.size())
		if sources.size() == 1: check("door bash uses actual strike position",event.contact.point,shell.local_audio.voices[sources[0]].point)
		var count: int = shell.local_audio.submissions
		shell.combat_feedback.present_environment(event)
		check("door receives no second generic impact",count,shell.local_audio.submissions)
		return
	if event.kind != "static-impact": return
	var feedback: Node3D = shell.combat_feedback
	var source: String = "environment:"+event.operation
	_last_impact_source = source
	check("impact owner attests current delivery",true,core.physical.environment_feedback_current(event))
	check("impact audio uses actual contact",event.contact.point,shell.local_audio.voices.get(source,{}).get("point"))
	if _duplicate_checks == 0 and shell.local_audio.voices.has(source):
		var audio: Node3D = shell.local_audio
		var preferences: RefCounted = audio.providers.local_audio_preferences
		var gain: float = audio.voices[source].effective_gain
		check("actual contact has audible default gain",true,gain > 0)
		check("mute preference applies",true,preferences.select("audio/mute",true).get("application") == "accepted")
		audio.advance(0); check("impact obeys master mute",0.0,audio.voices[source].effective_gain)
		preferences.select("audio/mute",false); preferences.select("audio/effects_percent",50.0)
		audio.advance(0); check("impact obeys effects volume",true,absf(audio.voices[source].effective_gain-gain*0.5) < 0.000001)
		preferences.select("audio/effects_percent",100.0); audio.advance(0)
		var hold: int = core.gates.acquire("ph-impact-pause",event.session,["simulation"])
		var elapsed: float = audio.voices[source].elapsed
		audio.advance(0.2)
		check("impact admission pause freezes lifetime",elapsed,audio.voices[source].elapsed)
		core.gates.release(hold,"ph-impact-pause")
	var submitted: int = shell.local_audio.submissions
	feedback.present_environment(event); feedback.present_environment(event)
	check("repeated delivery cannot replay impact",submitted,shell.local_audio.submissions)
	_duplicate_checks += 1
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-combat-v1"; return r
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	preload("res://tests/starting_coins_fixture.gd").source_only(host)
	if stage in ["writer","definitions"]: install_review_overrides()
	if stage == "hands-mod": install_hand_mirror_override()
	if stage == "definitions":
		await definition_rejections(fixture.classic_source)
		return finish_course()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("full production composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["writer","hands-mod"] else "run"); host.render(); shell.synchronize_startup()
	if stage == "reader":
		await kit_reader()
		return finish_course()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(8)
	check("ordinary PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = {"core":core._receipts.get(core.last_intent.id,{}),"provider":core.provider.timings}; return result()
	observations.entry_timings = core.provider.timings.duplicate(true)
	core.physical.environment_struck.connect(_on_environment)
	core.physical.attack_settled.connect(_strike_settled)
	key(KEY_X,true); await frames(1); key(KEY_X,false); await frames(3)
	check("stock ready handler draws",true,core.player_combat.presentation().get("visible",false))
	check("real fist art available",true,shell.first_person_visuals.diagnostic.get("ok",false))
	if stage in ["hands","hands-mod"]:
		await hand_presentation_checks()
	else:
		await labelled_capture("combat-fist-idle","PH combat / actual ready fists")
	if stage == "probe":
		await input_edge_checks()
		await pause_copy_checks()
	if stage not in ["hands","hands-mod"]:
		await sampled_swing(Vector2(100,0),"right")
		await sampled_swing(Vector2(0,-100),"up")
		await sampled_swing(Vector2(-100,0),"left")
	if stage == "probe":
		for spec: Array in [[Vector2(0,100),"down"],[Vector2(-100,100),"down-left"],[Vector2(100,100),"down-right"]]: await sampled_swing(spec[0],spec[1])
	if stage == "writer": await kit_writer()
	observations.combat_samples = combat_samples
	observations.environment_events = environment_events
	observations.feedback_connections = core.physical.environment_struck.get_connections().map(func(c: Dictionary): return str(c.callable))
	observations.feedback = {"decisions":shell.combat_feedback.decisions,"audio_submissions":shell.local_audio.submissions}
	await return_title()
	check("retirement releases playback",{},shell.local_audio.voices)
	core.physical.environment_struck.disconnect(_on_environment)
	core.physical.attack_settled.disconnect(_strike_settled)
	return finish_course()
func finish_course() -> Dictionary:
	shell.request_quit(); shell.render()
	if shell.quit_phase == "confirmation": select_control("Discard and Quit")
	return result()

func input_edge_checks() -> void:
	key(KEY_X,true); await frames(2); key(KEY_X,false); await frames(3)
	check("stock sheath hides readiness",false,core.player_combat.presentation().visible)
	# Several catch-up physics ticks can precede the next rendered sample.
	# Observe the texture only after AV has had actual process frames to hide it.
	for frame in 3: await host.get_tree().process_frame
	check("sheathed first-person texture is absent",true,shell.first_person_visuals._texture == null)
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true; event.position = host.get_viewport().get_visible_rect().get_center()
	host.get_viewport().push_input(event); await frames(2)
	check("sheathed attack press creates no timeline",{},core.player_combat.projection().attack)
	key(KEY_X,true); await frames(2); key(KEY_X,false); await frames(3)
	check("draw restores actual idle art",true,core.player_combat.presentation().visible and shell.first_person_visuals._texture != null)
	check("draw cannot queue prior held attack",{},core.player_combat.projection().attack)
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event); await frames(3)
	var serial: int = core.player_combat._serial
	var paid: int = strike_costs.size()
	event = event.duplicate(); event.pressed = true; host.get_viewport().push_input(event); await frames(2)
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(100,0); gesture.position = event.position
	host.get_viewport().push_input(gesture); await frames(2)
	check("rapid-input course admits one windup",true,not core.player_combat.presentation().attack.is_empty())
	key(KEY_X,true); await frames(1); key(KEY_X,false)
	key(KEY_Z,true); await frames(1); key(KEY_Z,false)
	check("ready request expires during attack",true,core.player_combat.projection().drawn)
	check("hand request expires during attack","right",core.player_combat.projection().hand)
	for tick in 3:
		event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event); await frames(1)
		event = event.duplicate(); event.pressed = true; host.get_viewport().push_input(event); await frames(1)
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
	await frames(100)
	check("rapid repeated presses cannot queue another swing",serial+1,core.player_combat._serial)
	check("rapid repeated presses pay once",paid+1,strike_costs.size())
	check("rapid-input recovery finishes",{},core.player_combat.projection().attack)
	var position: Vector3 = shell.placement.snapshot().position
	key(KEY_S,true)
	await sampled_swing(Vector2(100,0),"fists-moving")
	key(KEY_S,false); await frames(3)
	check("real WALK continues during attack",true,shell.placement.snapshot().position.distance_to(position) > 0.05)

func install_hand_mirror_override() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/HandMirror")
	var package := manifest("hand.mirror-review")
	package.content = ["visual.json"]; package.capabilities = ["data.first-person-visuals-v1"]
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/first_person.json")).entries[0].value.profiles
	profiles.mace.mirror_left = ["down"]
	write(root.path_join("mod.json"),JSON.stringify(package))
	write(root.path_join("visual.json"),JSON.stringify({"domain":"av.first-person","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"profiles":profiles}}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r: Dictionary): return r.id == "hand.mirror-review" and r.enabled): host.controller.mods.edit("hand.mirror-review","toggle")

func hand_presentation_checks() -> void:
	var read: Dictionary = core.items.definitions.query("av.first-person","profiles","stock")
	for id: String in read.record.value.profiles:
		var expected: Array = ["down"] if stage == "hands-mod" and id == "mace" else []
		check("explicit shipped/mod mirror policy "+id,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected,read.record.value.profiles[id].mirror_left))
	if stage == "hands-mod": check("real mirror MOD attribution","hand.mirror-review",read.record.fields.profiles.provider)
	var records := kit_entries()
	await equip_record(records.filter(func(r: Dictionary): return r.profile == "dfu-item-113")[0])
	await equip_record(records.filter(func(r: Dictionary): return r.profile == "dfu-item-124")[0],"left-hand")
	check("right hand still uses owned dagger","dfu-item-113",core.player_combat.presentation().source.profile)
	assert_hand_pose(core.player_combat.presentation())
	await labelled_capture("hand-right-dagger-idle","Hand switch / right selected / dagger")
	await sampled_swing(Vector2(0,100),"hand-right-dagger-down")
	key(KEY_Z,true); await frames(2); key(KEY_Z,false); await frames(3)
	check("stock hand switch changes selected hand","left",core.player_combat.presentation().hand)
	check("stock hand switch changes actual weapon","dfu-item-124",core.player_combat.presentation().source.profile)
	assert_hand_pose(core.player_combat.presentation())
	await labelled_capture("hand-left-mace-idle","Hand switch / left selected / mace / same HUD side")
	for spec: Array in [[Vector2(0,100),"down"],[Vector2(0,-100),"up"],[Vector2(100,0),"right"]]: await sampled_swing(spec[0],"hand-left-mace-"+spec[1])
	key(KEY_Z,true); await frames(2); key(KEY_Z,false); await frames(3)
	check("switch back restores original owned dagger","dfu-item-113",core.player_combat.presentation().source.profile)
	assert_hand_pose(core.player_combat.presentation())
	check("hand review leaves no active attack",{},core.player_combat.projection().attack)

func assert_hand_pose(state: Dictionary) -> void:
	var visual: Control = shell.first_person_visuals
	visual._sample(state,0)
	var direction: String = state.attack.get("direction","idle")
	var mirrored: bool = stage == "hands-mod" and state.hand == "left" and state.source.profile == "dfu-item-124" and direction == "down"
	var actual := {"key":visual.diagnostic.get("key"),"rect":visual._rect,"mirror":visual._mirror}
	check("actual per-hand mirror "+state.hand+"/"+direction,mirrored,actual.mirror)
	# Use the same captured source/time in a view-only right-hand reference. The
	# real selected hand/equipment/attack stays owned by COMBAT and ITEM.
	var reference := state.duplicate(true); reference.hand = "right"
	visual._sample(reference,0)
	check("hand selection preserves source frame "+state.hand+"/"+direction,actual.key,visual.diagnostic.get("key"))
	if not mirrored: check("same ordinary HUD anchor "+state.hand+"/"+direction,actual.rect,visual._rect)
	visual._sample(state,0)
	observations["hand-pose-"+str(checks.size())] = {"hand":state.hand,"source":state.source.profile,"direction":direction,"mirror":actual.mirror,"rect":str(actual.rect)}

func pause_copy_checks() -> void:
	shell.pause(); shell.render(); await frames(3)
	var labels: Array = host.panel.find_children("*","Label",true,false).map(func(n: Label): return n.text)
	check("pause combat hint describes current save gate",true,labels.has("Finish your swing and close inventory before saving."))
	check("pause points to real sound controls",true,labels.has("Sound and presentation controls are available in Settings."))
	check("retired fight/loot room is not advertised",false,labels.any(func(t: String): return t.contains("M2 encounter:") or t.contains("Sound and music controls are unavailable")))
	if DisplayServer.get_name() != "headless": await capture(host,"combat-pause-copy")
	select_control("Settings"); shell.render(); await frames(3)
	check("stock Settings exposes actual sound owner",true,is_instance_valid(host.panel.find_child("SoundMute",true,false)))
	if DisplayServer.get_name() != "headless": await capture(host,"combat-pause-settings")
	shell.windows.close(shell.windows.top().id); shell.render(); select_control("Resume"); await frames(4)
	check("Settings return resumes stock combat input",true,core.gates.gameplay_input() and core.gates.simulation())

func kit_entries() -> Array:
	return core.items._possessions.values().duplicate(true)
func inventory_button(id: String) -> void:
	var view: RefCounted = shell.inventory_view
	check("stock inventory control "+id,true,is_instance_valid(view.buttons.get(id)))
	if is_instance_valid(view.buttons.get(id)): view.buttons[id].pressed.emit()
	shell.render(); await frames(2)
func equip_record(record: Dictionary, slot := "right-hand") -> void:
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	check("stock inventory handler opens","inventory",shell.windows.top().get("window"))
	await inventory_button("mode-equip")
	var view: RefCounted = shell.inventory_view
	var mapping: Dictionary = core.items.equipment.definition("stock-"+record.profile)
	var hands: Array = ["right-hand","left-hand"] if mapping.value.hand_role == "two-handed" else [slot]
	# Occupied stock targets remove their occupant. Then keyboard focus selects
	# the carried weapon without auto-equipping it into the first free hand.
	for hand: String in hands:
		if view._equipment.items.values().any(func(e: Dictionary): return hand in e.reserves): await inventory_button("slot-"+hand)
	var id: String = "item-carried-"+record.id.category+"-"+record.id.number
	check("stock carried focus target "+record.profile,true,is_instance_valid(view.buttons.get(id)))
	if is_instance_valid(view.buttons.get(id)): view.buttons[id].grab_focus()
	await frames(2)
	await inventory_button("slot-"+slot)
	observations["equip-"+record.profile+"-"+slot] = {"notice":view.notice,"feedback":view.feedback,"equipment":view._equipment.duplicate(true),"traits":core.actors.equipment_projection(core.snapshot().session,"player")}
	check("real inventory equip result",true,core.items.inspect(core.snapshot().session,record.id).record.state.equipped)
	if DisplayServer.get_name() != "headless": await capture(host,"kit-inventory-"+record.profile)
	await inventory_button("exit")
	for tick in 600:
		await frames(1)
		var r: Dictionary = core.player_combat.readiness()
		if r.get("visible",false) and r.preparation_ns.left == 0 and r.preparation_ns.right == 0: break
	check("equipment delay completes",true,core.player_combat.presentation().get("visible",false))

func kit_writer() -> void:
	var records := kit_entries()
	check("bounded ordinary material kit",13,records.size())
	check("fresh initialization delivery released",{},core.items._fresh_inventory)
	check("no completed construction receipts",{},core.items._receipts)
	var view: RefCounted = shell.inventory_view
	var capacity: Dictionary = core.items.capacity.projection(core.provider,{"session":view.context.session,"context":view.context.context},view.context.inventory)
	check("actual carried capacity includes weapons",true,capacity.get("ok",false) and capacity.load > 0 and capacity.load <= capacity.capacity)
	observations.kit = records
	check("MOD first-person tuning wins","combat.review",core.items.definitions.query("av.first-person","profiles","stock").record.fields.profiles.provider)
	check("captured loose kit wins","@loose",core.provider.scenario().record.fields.requirements.provider)
	check("captured loose impact mapping wins",true,preload("res://scripts/data/actor_input_formats.gd").equal_input([433],core.items.definitions.query("av.combat-feedback","profiles","stock").record.value.environment.weapon))
	for record: Dictionary in records.slice(0,4):
		check("real nonmagical weapon "+record.profile,true,core.items.ordinary_encounter_record(record) and record.kind == "weapon" and record.condition == record.maximum_condition and record.material == core.provider.scenario().record.value.requirements.possessions.entries.filter(func(e): return e.id == record.state.provenance["slice-entry"])[0].material)
		await equip_record(record)
		check("selected source follows equip",record.profile,core.player_combat.presentation().get("source",{}).get("profile"))
		await sampled_swing(Vector2(100,0),record.profile+"-right")
		for spec: Array in [[Vector2(-100,0),"left"],[Vector2(0,-100),"up"],[Vector2(0,100),"down"],[Vector2(-100,100),"down-left"],[Vector2(100,100),"down-right"]]:
			await sampled_swing(spec[0],record.profile+"-"+spec[1])
		if record.profile == "dfu-item-113":
			var visual: Control = shell.first_person_visuals
			check("real MOD idle anchor sampled",true,absf(visual._rect.position.x-(visual.size.x*0.94-visual._rect.size.x)) < 0.01)
	# Explicit left-hand arrangement, using the actual stock slot target.
	var dagger: Dictionary = records.filter(func(r: Dictionary): return r.profile == "dfu-item-113")[0]
	await equip_record(dagger,"left-hand")
	key(KEY_Z,true); await frames(2); key(KEY_Z,false); await frames(3)
	check("stock switch selects left","left",core.player_combat.presentation().hand)
	await sampled_swing(Vector2(0,100),"dagger-left-down")
	await sampled_swing(Vector2(0,-100),"dagger-left-up")
	await sampled_swing(Vector2(-100,0),"dagger-left-side")
	optional_art_checks()
	await pause_and_impact_checks()
	await cancellation_check(records.filter(func(r: Dictionary): return r.profile == "dfu-item-124")[0])
	await door_impact_check()
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var identity := await save_named("PH melee kit continuation")
	check("kit native save commits",true,not identity.is_empty())
	if identity.is_empty(): return
	var saved := snapshot()
	check("current native ITEM capture",true,saved.item.get("ok",false))
	write(sandbox.path_join("expected-kit.json"),Bundle.json_bytes({"identity":identity,"state":saved}).get_string_from_utf8())
	var hold: int = core.gates.acquire("ph-combat-load-observation","",["simulation","input"])
	await load_slot(identity)
	check("same-process native restore ready",true,core.snapshot().ready)
	if core.snapshot().ready:
		shell.pause(); shell.render()
		var actual := snapshot()
		observations.same_process_item = actual.item
		check("same-process restored ITEM capture",true,actual.item.get("ok",false))
		check("same-process restore exact ITEM",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(saved.item.get("payload"),actual.item.get("payload")))
		check("load does not grant another kit",13,core.items._possessions.size())
	core.gates.release(hold,"ph-combat-load-observation")

func kit_reader() -> void:
	var expected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("expected-kit.json")))
	var hold: int = core.gates.acquire("ph-combat-load-observation","",["simulation","input"])
	await load_slot(expected.identity)
	check("cold native continuation ready",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.load_failure = core._receipts.get(core.last_intent.id,{}); return
	shell.pause(); shell.render()
	var actual := snapshot()
	observations.cold_item = actual.item
	check("cold restored ITEM capture",true,actual.item.get("ok",false))
	check("cold native ITEM exact",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(expected.state.item.get("payload"),actual.item.get("payload")))
	check("cold restore retains thirteen current items",13,core.items._possessions.size())
	check("cold restore contains no unfinished grant",{},core.items._fresh_inventory)
	check("cold restore creates no attack",{},core.player_combat.projection().attack)
	check("cold restore replays no impact",0,shell.local_audio.submissions)
	check("cold restore has real equipment",true,not core.items.equipment._actors.player.items.is_empty())
	restored_material_source(expected)
	if DisplayServer.get_name() != "headless": await capture(host,"kit-cold-restored")
	core.gates.release(hold,"ph-combat-load-observation")
	await return_title()

func restored_material_source(_expected: Dictionary) -> void: pass
func assert_material_pose(_state: Dictionary) -> void: pass

func pause_and_impact_checks() -> void:
	# Aim at a real nearest PH solid within reach; no fixture collision is added.
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	var hit := {}
	for direction: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3.DOWN,Vector3.UP]:
		var query := PhysicsRayQueryParameters3D.create(eye,eye+direction*2.2,1,[shell.placement._actor.get_rid()])
		var candidate: Dictionary = shell.placement._actor.get_world_3d().direct_space_state.intersect_ray(query)
		if not candidate.is_empty(): hit = candidate; break
	check("real reachable PH collision witness",true,not hit.is_empty())
	if hit.is_empty(): return
	check("forward swings through air produced no solid cue",0,environment_events.size())
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	var before_doors: Dictionary = mechanisms.snapshot()
	# A perfectly vertical fixture target exceeds MOVE's supported 89° pitch.
	# Use a genuine nearby slanted floor contact, never an invalid facing request.
	aim_at(hit.position+Vector3.RIGHT*0.08); await frames(4)
	observations.wall_aim = {"witness":str(hit.position),"aim":core.player_combat._contacts.capture("player",core.player_combat._profile.contact.profiles[core.player_combat._profile.contact.default])}
	core.physical.faults.after_static_impact = true
	var before := environment_events.size()
	await sampled_swing(Vector2(100,0),"real-wall-lost-ack")
	check("one committed static impact",before+1,environment_events.size())
	check("world impact callback covered",true,_duplicate_checks > 0)
	check("environment delivery released",{},core.physical._environment_pending)
	check("AV environment dedup released",true,shell.combat_feedback.decisions.is_empty())
	check("solid impact does not mutate doors",before_doors,mechanisms.snapshot())
	if environment_events.size() > before:
		var submitted: int = shell.local_audio.submissions
		shell.combat_feedback.present_environment(environment_events[-1])
		check("obsolete callback cannot replay",submitted,shell.local_audio.submissions)
	# A pause during windup freezes captured eligible time; no held input restarts.
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true; event.position = host.get_viewport().get_visible_rect().get_center()
	host.get_viewport().push_input(event); await frames(2)
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(-100,0); gesture.position = event.position
	host.get_viewport().push_input(gesture); await frames(2)
	shell.pause(); await frames(2)
	var frozen: Dictionary = core.player_combat.presentation().attack
	check("pause test has real admitted attack",false,frozen.is_empty())
	await frames(5)
	check("pause freezes attack timeline",frozen,core.player_combat.presentation().attack)
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
	shell.render(); select_control("Resume"); await frames(130)
	check("resume completes recovery once",{},core.player_combat.projection().attack)

func cancellation_check(replacement: Dictionary) -> void:
	await frames(5)
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true; event.position = host.get_viewport().get_visible_rect().get_center()
	host.get_viewport().push_input(event); await frames(2)
	var gesture := InputEventMouseMotion.new(); gesture.relative = Vector2(100,0); gesture.position = event.position
	host.get_viewport().push_input(gesture); await frames(2)
	var attack: Dictionary = core.player_combat.presentation().attack
	check("source switch starts with real precommit windup",true,not attack.is_empty() and not attack.get("marker",true))
	key(KEY_Z,true); await frames(2); key(KEY_Z,false)
	check("stock hand switch expires during attack","left",core.player_combat.presentation().hand)
	var paid := strike_costs.size()
	# Inventory pauses the old timeline. Removing/replacing its active source
	# cancels it through ITEM's real transition before any commitment.
	await equip_record(replacement,"left-hand")
	check("actual source replacement cancels old attack",{},core.player_combat.projection().attack)
	check("precommit source replacement pays no swing",paid,strike_costs.size())
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
	await frames(6)
	check("return from inventory does not queue an attack",{},core.player_combat.projection().attack)

func door_impact_check() -> void:
	var owner: Node = shell.dungeon_assembly.mechanism_owner()
	var door: Dictionary = owner._states["placement-00001/record-00091"]
	var centre: Vector3 = door.node.global_transform*door.centre
	var path := plan(Vector3(centre.x,0.92,centre.z))
	check("combat cave-door route uses actual capsule",true,not path.is_empty())
	if path.is_empty(): return
	check("stock WALK reaches cave-door approach",true,await walk_path(path))
	aim_at(centre); await frames(4)
	var before: int = environment_events.size()
	core.physical.faults.after_mechanism = true
	await sampled_swing(Vector2(100,0),"real-door-lost-ack")
	check("door lost acknowledgement delivers once",before+1,environment_events.size())
	check("door receipt retains mechanism purpose","mechanism",environment_events[-1].kind if environment_events.size() > before else "missing")
	await frames(100)
	check("normal LOC door finishes opening",true,door.open and door.motion.is_empty())
	check("ordinary open door is physically nonblocking",0,door.body.collision_layer)
	check("door delivery releases temporary result",{},core.physical._environment_pending)
	observations.door_review = {"key":door.key,"point":str(centre),"route":observations.route_plan.duplicate(true)}
	await labelled_capture("combat-cave-door","PH combat / ordinary cave door after deliberate strike")
func sampled_swing(vector: Vector2, label: String) -> void:
	await frames(4)
	shell.player_combat_input.last_result = {}
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true; event.position = host.get_viewport().get_visible_rect().get_center()
	host.get_viewport().push_input(event); await frames(3)
	var gesture := InputEventMouseMotion.new(); gesture.relative = vector; gesture.position = event.position
	host.get_viewport().push_input(gesture); await frames(3)
	check("stock gesture admits "+label,"admitted",shell.player_combat_input.last_result.get("kind",""))
	event = event.duplicate(); event.pressed = false; host.get_viewport().push_input(event)
	var samples := []; var keys := {}; var captured := false
	var playback_checked := false
	for tick in 180:
		await frames(1)
		var state: Dictionary = core.player_combat.presentation()
		var visual: Control = shell.first_person_visuals
		if state.get("attack",{}).is_empty(): break
		if stage in ["hands","hands-mod"]: visual._sample(state,0)
		var key: String = visual.diagnostic.get("key","")
		if not keys.has(key):
			if stage.begins_with("materials-"): assert_material_pose(state)
			if stage in ["hands","hands-mod"]: assert_hand_pose(state)
			keys[key] = true; samples.append({"attack":state.attack,"visual":visual.diagnostic.duplicate(true),"rect":str(visual._rect),"texture":visual._texture != null})
		if state.attack.get("marker",false) and not captured:
			captured = true; await labelled_capture("combat-"+label+"-strike","PH combat / stock gesture "+label)
		if shell._player_recovery_hold != 0: shell.retry_player_attacks()
		if label == "real-wall-lost-ack" and state.attack.get("marker",false) and not playback_checked:
			playback_checked = true
			await started_impact_pause()
	check("recovery completes "+label,{},core.player_combat.projection().attack)
	await frames(2)
	check("idle returns "+label,true,shell.first_person_visuals.diagnostic.get("ok",false))
	check("five real action frames sampled "+label,5,keys.size())
	combat_samples.append({"label":label,"admission":shell.player_combat_input.last_result.duplicate(true),"samples":samples})

func started_impact_pause() -> void:
	# AudioStreamPlayer3D queues play until a physics boundary. Observe an actual
	# started stream, then allow the audio thread to acknowledge the pause.
	await frames(3)
	var audio: Node3D = shell.local_audio
	check("committed impact retains active playback",true,audio.voices.has(_last_impact_source))
	if not audio.voices.has(_last_impact_source): return
	var voice: Dictionary = audio.voices[_last_impact_source]
	var node: AudioStreamPlayer3D = voice.node
	var hold: int = core.gates.acquire("ph-started-impact-pause",core.snapshot().session,["simulation","input"])
	var elapsed: float = voice.elapsed; var submissions: int = audio.submissions
	await host.get_tree().create_timer(0.1).timeout
	check("started impact stream pauses",true,node.stream_paused)
	check("started impact lifetime freezes",elapsed,voice.elapsed)
	observations.impact_playback = {"driver":AudioServer.get_driver_name(),"point":str(voice.point),"started":voice.started,"paused":node.stream_paused,"elapsed":voice.elapsed}
	core.gates.release(hold,"ph-started-impact-pause")
	check("resume does not readmit impact",submissions,audio.submissions)

func optional_art_checks() -> void:
	var view: Control = shell.first_person_visuals
	var before: Dictionary = core.player_combat.projection()
	view.faults.art_unavailable = true; view._process(0)
	check("missing optional art truthfully omitted",true,view._texture == null and view.diagnostic.get("required") == false)
	check("optional art cannot cancel or advance combat",before,core.player_combat.projection())
	view.faults.clear(); view.retry(); view._process(0)
	check("explicit retry restores selected art",true,view.diagnostic.get("ok",false) and view._texture != null)

func install_review_overrides() -> void:
	var root: String = host.controller.mods.root
	var package := manifest("combat.review")
	package.content = ["kit.json","feedback.json","visual.json"]
	package.capabilities = ["data.m2-scenario-v1","data.combat-feedback-v1","data.first-person-visuals-v1"]
	write(root.path_join("Mods/CombatReview/mod.json"),JSON.stringify(package))
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
	var requirements: Dictionary = scenario.requirements.duplicate(true)
	requirements.possessions.entries[0].material = "silver"
	write(root.path_join("Mods/CombatReview/kit.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":Scenario.ENTRY_KEY,"value":{"requirements":requirements}}]}))
	write(root.path_join("Overrides/combat-kit.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":Scenario.ENTRY_KEY,"value":{"requirements":scenario.requirements}}]}))
	write(root.path_join("Mods/CombatReview/feedback.json"),JSON.stringify({"domain":"av.combat-feedback","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"environment":{"natural":[109],"weapon":[428]}}}]}))
	write(root.path_join("Overrides/combat-feedback.json"),JSON.stringify({"domain":"av.combat-feedback","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"environment":{"natural":[109],"weapon":[433]}}}]}))
	var visual: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/first_person.json")).entries[0].value
	visual.profiles.dagger.offset[0] = 0.06
	write(root.path_join("Mods/CombatReview/visual.json"),JSON.stringify({"domain":"av.first-person","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"profiles":visual.profiles}}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r: Dictionary): return r.id == "combat.review" and r.enabled): host.controller.mods.edit("combat.review","toggle")

func definition_rejections(classic_source: String) -> void:
	# Package files may change before publication. Captured loose inputs require
	# restart and are deliberately left untouched throughout this recovery course.
	var root: String = host.controller.mods.root.path_join("Mods/CombatReview")
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
	var requirements: Dictionary = scenario.requirements.duplicate(true)
	requirements.possessions.entries[0].id = ""
	var kit_path: String = root.path_join("kit.json")
	var feedback_path: String = root.path_join("feedback.json")
	var good_kit: String = FileAccess.get_file_as_string(kit_path)
	var good_feedback: String = FileAccess.get_file_as_string(feedback_path)
	write(kit_path,JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":Scenario.ENTRY_KEY,"value":{"requirements":requirements}}]}))
	host.controller.mods.rescan()
	host.controller.select_folder(classic_source)
	check("real publication rejects malformed melee kit",false,host.controller.prepared_content.get("ok",false))
	check("invalid kit cannot publish active DATA",true,host.controller.providers.definitions._active.is_empty())
	check("invalid kit cannot enter a session",false,core.snapshot().ready)
	write(kit_path,good_kit)
	write(feedback_path,JSON.stringify({"domain":"av.combat-feedback","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"environment":{"natural":[109],"weapon":[-1]}}}]}))
	host.controller.mods.rescan(); host.controller.check_content()
	check("real publication rejects invalid impact clip",false,host.controller.prepared_content.get("ok",false))
	check("failed cue cannot publish active DATA",true,host.controller.providers.definitions._active.is_empty())
	write(feedback_path,good_feedback)
	host.controller.mods.rescan(); host.controller.check_content()
	check("valid sources recover publication",true,host.controller.prepared_content.get("ok",false))
	var kit: Dictionary = scenario.requirements.possessions.duplicate(true)
	kit.entries[0].profile = "dfu-item-129"
	check("resolved bow reference is rejected by melee validator",false,preload("res://scripts/data/slice_item_kit.gd").reference_reason(host.controller.providers.definitions._candidate.resources,kit).is_empty())
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	check("recovered DATA locked normally",true,not host.controller.providers.definitions._active.is_empty())
	check("recovered scenario retains declared kit",13,core.provider.scenario().record.value.requirements.possessions.entries.size())
	check("recovery has not granted any items",0,core.items._possessions.size())

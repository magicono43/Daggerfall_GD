extends "res://tests/attack_cases.gd"
const VisualData = preload("res://scripts/data/enemy_visuals.gd")
const Visual = preload("res://scripts/av/enemy_visuals.gd")
var visuals: Node3D
var mod_actor := ""
var cue_serial := 0

func publish_course(mods: RefCounted) -> void:
	super.publish_course(mods)
	var path: String = mods.root.path_join("Mods/NPC/mod.json")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	package.capabilities.append_array(["data."+VisualData.VERSION,"data.media-v1"])
	package.content.append_array(["visuals.json","visual-media.json"])
	write(path,JSON.stringify(package))
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/visuals.json")).entries
	var replacement: Dictionary = catalog.filter(func(e: Dictionary): return e.id == "rat")[0].value.duplicate(true)
	replacement.provenance = {"source":"controlled authored mod example"}
	replacement.death = "cue"; replacement.states.death = replacement.states.hurt.duplicate(true)
	for state in replacement.states:
		for direction in replacement.states[state].directions:
			for index in direction.images.size(): direction.images[index] = "mod-image"
	# Deliberately unequal orientation lengths, through actual published data.
	replacement.states.idle.directions[1].images = ["mod-image","mod-image-b","mod-image-c"]
	var image := Image.create(32,48,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	# Deliberately visible project-authored replacement, not a missing-art fallback.
	image.fill_rect(Rect2i(9,3,14,13),Color.MAGENTA)
	image.fill_rect(Rect2i(4,16,24,20),Color.DARK_VIOLET)
	image.fill_rect(Rect2i(5,36,8,12),Color.CYAN)
	image.fill_rect(Rect2i(19,36,8,12),Color.CYAN)
	image.fill_rect(Rect2i(12,7,3,3),Color.WHITE)
	image.fill_rect(Rect2i(19,7,3,3),Color.WHITE)
	image.save_png(mods.root.path_join("Mods/NPC/replacement.png"))
	write(mods.root.path_join("Mods/NPC/visual-media.json"),JSON.stringify({"domain":"media.assets","path":"exports","operation":"add","entries":[{"id":"visual-example","value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"replacement.png","profile":"png-v1"}}]}))
	write(mods.root.path_join("Mods/NPC/visuals.json"),JSON.stringify({"domain":VisualData.DOMAIN,"path":"catalog","operation":"add","entries":[{"id":"rat-replacement","value":replacement},{"id":"mod-image","value":{"schema":VisualData.VERSION,"kind":"image","source":{"kind":"media","provider":"npc.course","key":"visual-example"},"world_size":[1,1.5],"pivot":[0.5,1],"provenance":{"source":"authored example"}}}]}))
	write(mods.root.path_join("Overrides/visuals.json"),JSON.stringify({"domain":VisualData.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"rat-replacement","value":{"scale":1.25}}]}))
	var mapping_path: String = mods.root.path_join("Mods/NPC/attack-mappings.json")
	var mappings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(mapping_path))
	mappings.entries.append({"id":"course-custom","value":{"visual":"rat-replacement"}})
	write(mapping_path,JSON.stringify(mappings))
	var slots_path: String = mods.root.path_join("Mods/NPC/slots.json")
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(slots_path))
	for entry in slots.entries:
		if entry.id in ["class","watch","custom"]: entry.value.poses = [npc_pose({"class":7.0,"watch":9.0,"custom":11.0}[entry.id])]
	write(slots_path,JSON.stringify(slots))
	var failure_profile: Dictionary = replacement.duplicate(true)
	for state in failure_profile.states.values():
		for direction in state.directions:
			for index in direction.images.size(): direction.images[index] = "missing-image"
	var visuals_path: String = mods.root.path_join("Mods/NPC/visuals.json")
	var visual_entries: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(visuals_path))
	var mod_image: Dictionary = visual_entries.entries.filter(func(e: Dictionary): return e.id == "mod-image")[0].value
	for id in ["mod-image-b","mod-image-c"]: visual_entries.entries.append({"id":id,"value":mod_image.duplicate(true)})
	visual_entries.entries.append_array([{"id":"missing-profile","value":failure_profile},{"id":"missing-image","value":{"schema":VisualData.VERSION,"kind":"image","source":{"kind":"classic","archive":999,"record":0,"frame":0},"world_size":[1,1],"pivot":[0.5,1],"provenance":{"source":"controlled missing required image"}}}])
	write(visuals_path,JSON.stringify(visual_entries))
	var second := manifest("visual.second")
	second.capabilities = ["data."+VisualData.VERSION]; second.content = ["replace.json"]
	write(mods.root.path_join("Mods/VisualSecond/mod.json"),JSON.stringify(second))
	var all_entries: Array = catalog.duplicate(true)+visual_entries.entries.duplicate(true)
	for entry in all_entries:
		if entry.id == "rat-replacement": entry.value.scale = 0.75; entry.value.sampling = "linear"
	write(mods.root.path_join("Mods/VisualSecond/replace.json"),JSON.stringify({"domain":VisualData.DOMAIN,"path":"catalog","operation":"replace","entries":all_entries}))
	var archetype: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	archetype.visual = "missing-profile"
	var missing_slot: Dictionary = slots.entries.filter(func(e: Dictionary): return e.id == "valid")[0].value.duplicate(true)
	missing_slot.archetypes = ["missing-art-actor"]; missing_slot.poses = [npc_pose(15)]
	slots.entries.append_array([{"id":"missing-art-actor","value":archetype},{"id":"missing-art","value":missing_slot}])
	write(slots_path,JSON.stringify(slots))

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	review_fixture = fixture; sandbox = fixture.sandbox; shell_owner = shell.session_shell
	core = shell_owner.core; sensing = core.sensing; attacks = core.combat; movement = core.movement
	var controller: RefCounted = shell.controller
	controller.settings.effective["startup/show_setup"] = true
	publish_course(controller.mods); controller.mods.rescan(); controller.mods.edit("npc.course","toggle"); controller.mods.edit("visual.second","toggle")
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	evidence.complete_composition_prepare_usec = Time.get_ticks_usec()-started
	check("visual complete composition prepares",true,controller.prepared_content.get("ok",false))
	if not controller.prepared_content.get("ok",false): evidence.preparation = controller.prepared_content; return result(fixture)
	if not fixture.get("preview_only",false): await publication_checks(controller)
	check("visual publication commits",true,controller.continue_to_menu("run").ok)
	core.randomness._material_provider = fixed_material
	provider = create_capabilities(); provider.hold_readiness = true
	_entry = provider; core.provider = provider; core.startup_route_changed("main_menu")
	check("visual session awaits CHAR","pending",core.request({"id":"visual-session","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	var original: Dictionary = core.ticket()
	var capture: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("player")
	capture.skills.erase("added-skill")
	check("visual real CHAR player",true,core.actors.fresh(scope,original,capture,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[]).ok)
	var actor_service: Dictionary = core.actors.service_binding(scope); actor_service.player_actor = "player"
	provider.services = [actor_service,core.items.service_binding(),{"role":"visual-course","owner":"NPC","provider":provider,"lifetime":"session","ready":true,"required":true,"npc_perception":true,"npc_movement":true,"enemy_contexts":{"authored":["valid","class","watch","custom"]}}]
	configure_services()
	provider.services.filter(func(s: Dictionary): return s.has("enemy_contexts"))[0].enemy_contexts.authored.append("missing-art")
	check("visual baseline admitted",true,core.complete_baseline(original,{"ok":true,"services":provider.services}))
	loc = shell_owner.dungeon_assembly
	var geometry_request := request(loc,"packs/npc.course#course")
	geometry_request.area = {"kind":"exterior"}; geometry_request.core_ticket = original
	var assembled: Dictionary = await assemble(loc,geometry_request)
	check("visual real LOC ready",true,assembled.get("ok",false))
	if not assembled.get("ok",false): evidence.assembly = assembled; return result(fixture)
	layout_ticket = assembled.ticket
	check("visual LOC activates",true,loc.activate(layout_ticket).get("activated",false))
	var marker := Marker.new(); marker.locations = loc; shell.add_child(marker)
	var door := {"position":Vector3(5,0,-4),"normal":Vector3.FORWARD,"points":[Vector3(3,0,-4),Vector3(7,3,-4)]}
	var body: Node3D = shell_owner.placement
	marker.candidate = {"route_intent_bound":true,"ticket":layout_ticket,"route":"visual-entry","handoff_id":"visual-player-entry","activation_session":scope,"frame":"dungeon-geometry-metres-v1","position":Vector3(5,0,-7),"forward":Vector3.BACK,"pose_kind":"controlled-sole","desired_context":{"doorway_side":"interior","space":"visual-course"},"entrance":door,"exit":door,"return":{},"marker":{},"placement_policy":body.baseline_policy()}
	body.assembly = marker
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	var validated: Dictionary = body.validate(marker.candidate,preload("res://tests/placement_cases.gd").new().physical())
	var placed: Dictionary = body.commit(marker.candidate,validated,func(v: Dictionary): return {"ok":true,"handoff_id":v.handoff_id})
	check("visual player capsule commits",true,placed.get("placement_committed",false))
	player_body = body._actor
	check("visual owners ready",true,core.complete_readiness(core.ticket(),{"ok":true,"services":provider.services}) and core.snapshot().ready)
	body.assembly = loc; marker.free()
	if not core.snapshot().ready or player_body == null: return result(fixture)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	for slot in ["valid","class","watch","custom"]:
		var built: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"visual-"+slot,"context":"authored","slot":slot,"archetype":"course-"+("monster" if slot == "valid" else slot),"layout_ticket":layout_ticket})
		check("visual constructs "+slot,true,built.ok)
		if not built.ok: evidence.construction = built; return result(fixture)
		if slot == "valid": observer = built.actor
		elif slot == "class": other = built.actor
		elif slot == "custom": mod_actor = built.actor
	visuals = shell_owner.enemy_visuals
	visuals.synchronize(); visuals.bind_cues(self,true)
	if not fixture.get("preview_only",false): await functional_checks(shell)
	if DisplayServer.get_name() != "headless": await render_sensing(shell)
	if fixture.get("preview_only",false):
		core.gates.release(frame_hold,"sensing-fixture")
		core.request({"id":"retire-visual-preview","mode":"return","origin":scope}); core.confirm(core.ticket(),true)
		return result(fixture)
	var old_token: Dictionary = visuals.token(observer)
	core.enemies.cancel(provider,scope,"visual-valid"); visuals.synchronize()
	check("visual actor removal retires without death",false,visuals.instances.has(observer))
	check("visual stale cue rejects",false,visuals.cue(self,{"token":old_token,"id":"late","state":"hurt","provenance":"controlled late delivery"}).ok)
	var replace := request(loc,"packs/npc.course#course"); replace.area = {"kind":"exterior"}
	var replaced: Dictionary = await assemble(loc,replace)
	visuals.synchronize()
	check("visual layout replacement retires all",true,replaced.get("ok",false) and visuals.instances.is_empty())
	core.gates.release(frame_hold,"sensing-fixture")
	core.request({"id":"retire-visuals","mode":"return","origin":scope}); core.confirm(core.ticket(),true)
	check("visual session releases resources",true,visuals.instances.is_empty() and visuals.resources._images.is_empty())
	return result(fixture)

func publication_checks(controller: RefCounted) -> void:
	var path: String = controller.mods.root.path_join("Mods/VisualSecond/replace.json")
	var original := FileAccess.get_file_as_string(path)
	for bad in [{"sampling":"shader"}]:
		var entry: Dictionary = JSON.parse_string(original)
		entry.entries.filter(func(e: Dictionary): return e.id == "rat-replacement")[0].value.merge(bad,true)
		write(path,JSON.stringify(entry)); controller.mods.rescan(); controller.check_content()
		check("visual rejects invalid publication "+str(checks.size()),[false,-1],[controller.prepared_content.get("ok",false),controller.providers.definitions.content_ticket()])
	write(path,original)
	# Loose bytes were captured on initial intake. Later disk edits cannot change
	# this run's selected profile, including across candidate rebuilds.
	write(controller.mods.root.path_join("Overrides/visuals.json"),JSON.stringify({"domain":VisualData.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"rat-replacement","value":{"scale":9}}]}))
	controller.mods.rescan(); controller.check_content()
	check("visual repaired publication prepares",true,controller.prepared_content.get("ok",false))

func visual_step(ns := 62500000, move := false) -> Dictionary:
	core.gates.release(frame_hold,"sensing-fixture")
	var packet: Dictionary = core.calendar_interval(shell_owner,ns)
	var value: Dictionary = core.calendar.ordinary(shell_owner,packet)
	if value.ok: value = sensing.advance(packet)
	if value.ok: value = attacks.advance(packet)
	if value.ok and move: value = movement.advance(packet)
	if value.ok: visuals.advance(packet)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	return value

func functional_checks(_shell: Control) -> void:
	check("visual all real actors rendered",4,visuals.instances.size())
	check("visual required art has no failures",true,visuals.failures.is_empty())
	var missing_actor: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"visual-missing","context":"authored","slot":"missing-art","archetype":"missing-art-actor","layout_ticket":layout_ticket})
	visuals.synchronize()
	check("visual missing art preserves actor admission",true,missing_actor.ok and core.enemies.placement.sensory_pose(scope,missing_actor.actor,layout_ticket).ok)
	check("visual missing art reports attributable recovery",true,visuals.failures.has(missing_actor.actor) and visuals.failures[missing_actor.actor].get("image") == "missing-image" and not visuals.instances.has(missing_actor.actor))
	core.enemies.cancel(provider,scope,"visual-missing"); visuals.synchronize()
	var registry: RefCounted = resources_registry()
	var profile: Dictionary = registry.query(VisualData.DOMAIN,"catalog","rat").record.value
	var adapter := VisualData.new()
	var invalid: Dictionary = profile.duplicate(true); invalid.scale = NAN
	check("visual nonfinite scale rejects",false,adapter.validate_record("bad",invalid).is_empty())
	invalid = profile.duplicate(true); invalid.states.attack.directions[0].strike = 0
	check("visual invalid strike rejects",false,adapter.validate_record("bad",invalid).is_empty())
	invalid = profile.duplicate(true); invalid.states.move.directions.pop_back()
	check("visual missing direction rejects",false,adapter.validate_record("bad",invalid).is_empty())
	var legacy: Dictionary = registry.query(EnemyData.DOMAIN,"catalog","course-monster").record.value.duplicate(true)
	legacy.erase("visual")
	check("visual legacy has explicit omission compatibility",true,EnemyData.new().validate_record("legacy",legacy).is_empty())
	var headings := []
	for d in 8: headings.append(Visual.orientation(Vector3.FORWARD,Vector3.FORWARD.rotated(Vector3.UP,d*PI/4)))
	check("visual eight orientation axes",[0,1,2,3,4,5,6,7],headings)
	check("visual orientation tie deterministic",1,Visual.orientation(Vector3.FORWARD,Vector3.FORWARD.rotated(Vector3.UP,PI/8)))
	check("visual rat idle special mirror",[true,false],[profile.states.idle.directions[2].mirror,profile.states.idle.directions[6].mirror])
	var unequal := {"images":["a","b","c"],"strike":1}
	check("visual unequal direction phase maps safely",2,Visual.frame_index(unequal,"move",0.8,{}))
	check("visual visible strike at marker",3,Visual.frame_index(profile.states.attack.directions[0],"attack",0,{"elapsed_ns":375000000,"windup_ns":375000000,"recovery_ns":375000000}))
	check("visual no strike before marker",2,Visual.frame_index(profile.states.attack.directions[0],"attack",0,{"elapsed_ns":374999999,"windup_ns":375000000,"recovery_ns":375000000}))
	var source_frames := 0; var transparent := false; var opaque := false
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/visuals.json")).entries:
		if entry.value.kind != "image": continue
		var decoded: Dictionary = visuals.resources.image(entry.id)
		if not decoded.ok: continue
		source_frames += 1
		var bytes: PackedByteArray = decoded.texture.get_image().get_data()
		for i in range(3,bytes.size(),4):
			transparent = transparent or bytes[i] == 0; opaque = opaque or bytes[i] == 255
	check("visual all selected classic frames decode",195,source_frames)
	check("visual palette transparency has binary edges",[true,true],[transparent,opaque])
	var random_before: Dictionary = core.randomness.snapshot()
	var bodies_before: Dictionary = core.enemies.placement.combat_colliders(scope,observer,layout_ticket)
	var pose_before: Dictionary = core.enemies.placement.sensory_pose(scope,observer,layout_ticket)
	var started := Time.get_ticks_usec()
	for index in 1000: visuals.synchronize(); attacks.presentation(scope,observer)
	evidence.presentation_point_queries = {"count":1000,"usec":Time.get_ticks_usec()-started,"actors":visuals.instances.size(),"decoded_images":visuals.resources.decodes}
	check("visual queries preserve RNG",random_before,core.randomness.snapshot())
	check("visual queries preserve physical pose",pose_before,core.enemies.placement.sensory_pose(scope,observer,layout_ticket))
	var decode_count: int = visuals.resources.decodes
	var crowd_ok := true
	for index in 8:
		var built: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"visual-crowd-"+str(index),"context":"authored","slot":"crowd-"+str(index),"archetype":"course-monster","layout_ticket":layout_ticket})
		crowd_ok = crowd_ok and built.ok
	visuals.synchronize()
	started = Time.get_ticks_usec()
	for index in 1000: visuals.synchronize()
	evidence.bounded_roster_queries = {"actors":visuals.instances.size(),"count":1000,"usec":Time.get_ticks_usec()-started,"decodes_added":visuals.resources.decodes-decode_count}
	check("visual bounded twelve actor roster shares resources",true,crowd_ok and visuals.instances.size() == 12 and visuals.resources.decodes == decode_count)
	for index in 8: core.enemies.cancel(provider,scope,"visual-crowd-"+str(index))
	visuals.synchronize()
	var stale_actor: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"visual-stale-completion","context":"authored","slot":"crowd-0","archetype":"course-monster","layout_ticket":layout_ticket})
	visuals.child_entered_tree.connect(func(_node: Node): core.enemies.cancel(provider,scope,"visual-stale-completion"),CONNECT_ONE_SHOT)
	visuals.synchronize()
	check("visual retirement during resource attachment cannot resurrect actor",true,stale_actor.ok and not visuals.instances.has(stale_actor.actor) and not core.enemies.visual_actor(scope,stale_actor.actor).ok and visuals.get_child_count() == 4)
	check("visual instances share immutable textures",true,visuals.instances[other].profile.images["knight-0-0"].texture == visuals.resources.image("knight-0-0").texture and visuals.resources.image("mod-image-b").texture == visuals.resources.image("mod-image").texture)
	check("visual nodes have no collision",0,visuals.find_children("*","CollisionObject3D",true,false).size())
	var phase: float = visuals.instances[observer].phase
	visuals.advance(core._calendar_current)
	check("visual pause adds no animation time",phase,visuals.instances[observer].phase)
	resolver.restrictions[other] = {"disabled":true}
	face(observer,Vector3.FORWARD)
	check("visual real attack admits",true,admit().ok)
	var attack: Dictionary = attacks.presentation(scope,observer)
	check("visual narrow captured timeline",true,attack.active and attack.windup_ns > 0 and not attack.has("draws") and not attack.has("history"))
	var before := combat_draws()
	for index in 20: visuals.render(); attacks.presentation(scope,observer)
	check("visual repeated rendering draws nothing",before,combat_draws())
	check("visual skipped frames still settle owner marker",true,finish_attack().ok and active().marker)
	var receipt_count: int = resolver.receipts.size()
	visuals.render(); visuals.render()
	check("visual callbacks cannot repeat settlement",receipt_count,resolver.receipts.size())
	var token: Dictionary = visuals.token(observer)
	var cue := {"token":token,"id":"controlled-hurt","state":"hurt","provenance":"controlled preview; CHAR damage unavailable"}
	check("visual hurt accepts scoped provider",true,visuals.cue(self,cue).ok)
	check("visual duplicate hurt is idempotent",true,visuals.cue(self,cue).get("duplicate",false))
	check("visual unbound cue rejects",false,visuals.cue(provider,cue).ok)
	var capabilities: Dictionary = core.actors.attack_capabilities(scope,observer)
	check("visual hurt changes no owner living fact",true,capabilities.ok and capabilities.living)
	cue.id = "controlled-death"; cue.state = "death"
	check("visual classic death explicitly omitted",true,visuals.cue(self,cue).get("omitted",false))
	visuals.instances[observer].cue = ""
	# Real MOD export -> profile -> texture. This is a visible replacement, not a
	# private texture swap or an undeclared stock dependency.
	var mod_profile: Dictionary = visuals.resources.profile("rat-replacement")
	check("visual loose precedence reaches profile",[1.25,"@loose"],[mod_profile.value.scale,registry.query(VisualData.DOMAIN,"catalog","rat-replacement").record.fields.scale.provider])
	check("visual media export reaches actual pixels",Color.MAGENTA,mod_profile.images["mod-image"].texture.get_image().get_pixel(12,4))
	check("visual published archetype binds replacement",true,visuals.instances[mod_actor].binding.profile == "rat-replacement" and visuals.instances[mod_actor].profile == mod_profile)
	check("visual profile keeps package provenance",true,registry.query(VisualData.DOMAIN,"catalog","rat-replacement").record.contributors.any(func(c: Dictionary): return c.provider == "npc.course"))
	check("visual later package replace reaches sampling",["linear","visual.second"],[mod_profile.value.sampling,registry.query(VisualData.DOMAIN,"catalog","rat-replacement").record.fields.sampling.provider])
	var death_cue := {"token":visuals.token(mod_actor),"id":"mod-death","state":"death","provenance":"controlled mod death pose; no CHAR mutation"}
	var death_result: Dictionary = visuals.cue(self,death_cue)
	visuals.render()
	check("visual declared mod death cue renders",true,death_result.ok and not death_result.omitted and visuals.instances[mod_actor].root.visible and visuals.instances[mod_actor].image == "mod-image")
	check("visual mod scale pivot sampling reach sprite",[0.0390625,BaseMaterial3D.TEXTURE_FILTER_LINEAR,Vector2(0,24)],[visuals.instances[mod_actor].sprite.pixel_size,visuals.instances[mod_actor].sprite.texture_filter,visuals.instances[mod_actor].sprite.offset])
	visuals.instances[mod_actor].cue = ""
	var camera: Camera3D = visuals.get_viewport().get_camera_3d()
	var camera_pose := camera.global_transform
	var mod_instance: Dictionary = visuals.instances[mod_actor]
	var prior_phase: float = mod_instance.phase
	var mod_pose: Dictionary = core.enemies.placement.sensory_pose(scope,mod_actor,layout_ticket)
	mod_instance.phase = 0.8
	camera.global_position = mod_pose.position+mod_pose.forward.rotated(Vector3.UP,PI/4)*3+Vector3.UP
	visuals.render()
	var unequal_image: String = mod_instance.image
	camera.global_position = mod_pose.position+mod_pose.forward*3+Vector3.UP
	visuals.render()
	check("visual unequal direction transitions preserve real renderer phase",["mod-image-c","mod-image",0.8],[unequal_image,mod_instance.image,mod_instance.phase])
	mod_instance.phase = prior_phase; camera.global_transform = camera_pose
	var prior_profile: Dictionary = visuals.instances[observer].profile
	var contact_before := contact(false)
	var attack_before: Dictionary = attacks.presentation(scope,observer)
	var rng_before: Dictionary = core.randomness.snapshot()
	visuals.instances[observer].profile = mod_profile
	visuals.enabled = false; visuals.render(); visuals.enabled = true; visuals.render()
	check("visual on off replaced contact and combat unchanged",[contact_before,attack_before,rng_before,receipt_count],[contact(false),attacks.presentation(scope,observer),core.randomness.snapshot(),resolver.receipts.size()])
	check("visual replacement preserves collider identity",bodies_before.components[0].rid,core.enemies.placement.combat_colliders(scope,observer,layout_ticket).components[0].rid)
	check("visual replacement preserves owner counts",4,core.enemies.sensory_roster(scope).size())
	visuals.instances[observer].profile = prior_profile
	var source: Dictionary = registry.query(VisualData.DOMAIN,"catalog","rat-0-0").record.value
	var invalid_source: Dictionary = source.duplicate(true); invalid_source.source.frame = 256
	check("visual frame address bounds reject",false,adapter.validate_record("bad",invalid_source).is_empty())
	check("visual missing required classic returns failure",false,visuals.resources.classic.mobile_image(999,0,0).ok)
	check("visual missing selected export returns failure",false,visuals.resources.media.export_resource("npc.course","absent","image").ok)
	check("visual captured configuration is locked",false,registry.preparation_gate().ok)
	evidence.controlled = ["capabilities/effects/relationships","hit acknowledgements without damage","hurt/death cues","authored replacement example"]

func resources_registry() -> RefCounted: return visuals.resources.definitions
func result(fixture: Dictionary) -> Dictionary:
	if provider != null: provider.services.clear()
	return {"ok":checks.all(func(c: Dictionary): return c.expected == c.actual),"checks":checks,"count":checks.size(),"fixture":"enemy-visuals-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"observations":evidence}

func render_sensing(shell: Control) -> void:
	var interactive: bool = review_fixture.get("interactive_review",false)
	shell.get_window().size = Vector2i(1440,900)
	await shell.get_tree().process_frame
	shell.fixture.interactive_review = true
	var hidden: Array[CanvasItem] = []
	for child in shell.get_children():
		if child is CanvasItem and child.visible: hidden.append(child); child.hide()
	var hud: int = core.gates.acquire("visual-review",scope,["hud","input"])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var camera := Camera3D.new(); visuals.add_child(camera); camera.current = true
	camera.fov = 48
	var room := Node3D.new(); visuals.add_child(room)
	var environment := WorldEnvironment.new(); environment.environment = Environment.new(); environment.environment.background_mode = Environment.BG_COLOR; environment.environment.background_color = Color("182232"); room.add_child(environment)
	# A metre grid and cutaway chamber frame make sole size and depth readable.
	# These meshes are presentation only; the existing LOC ground remains solid.
	for axis in 2:
		for index in 17:
			var line := MeshInstance3D.new(); line.mesh = BoxMesh.new(); line.mesh.size = Vector3(16,0.004,0.015) if axis == 0 else Vector3(0.015,0.004,16)
			line.position = Vector3(8,0.004,-float(index)) if axis == 0 else Vector3(float(index),0.004,-8)
			var material := StandardMaterial3D.new(); material.albedo_color = Color("414e5b"); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; line.material_override = material; room.add_child(line)
	for x in [1.0,15.0]:
		for z in [-1.0,-14.0]:
			var pillar := MeshInstance3D.new(); pillar.mesh = BoxMesh.new(); pillar.mesh.size = Vector3(0.55,3.2,0.55); pillar.position = Vector3(x,1.6,z)
			var material := StandardMaterial3D.new(); material.albedo_color = Color("505a68"); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pillar.material_override = material; room.add_child(pillar)
	var controls := {"orbit":180.0,"distance":11.0,"height":3.0,"facing":0.0,"paused":false,"moving":false,"occluder":false,"closed":false}
	if interactive: shell.fixture.preview_close = func(): controls.closed = true
	for mesh in loc.find_children("*","MeshInstance3D",true,false):
		var material := StandardMaterial3D.new(); material.albedo_color = Color("343c46"); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mesh.material_override = material
	var wall := blocker(Vector3(7,1.2,-3.6),Vector3(1.8,2.4,0.25))
	var wall_mesh := MeshInstance3D.new(); wall_mesh.mesh = BoxMesh.new(); wall_mesh.mesh.size = Vector3(1.8,2.4,0.25)
	var wall_material := StandardMaterial3D.new(); wall_material.albedo_color = Color("626b76"); wall_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; wall_mesh.material_override = wall_material
	wall.add_child(wall_mesh); wall.hide()
	var panel := PanelContainer.new(); panel.position = Vector2(18,18); panel.size = Vector2(340,shell.get_viewport_rect().size.y-36)
	var style := StyleBoxFlat.new(); style.bg_color = Color("101723f5")
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,16)
	panel.add_theme_stylebox_override("panel",style)
	var scroll := ScrollContainer.new(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; panel.add_child(scroll)
	var column := VBoxContainer.new(); column.custom_minimum_size.x = 305; column.add_theme_constant_override("separation",6); scroll.add_child(column)
	var title := Label.new(); title.text = "CLASSIC ENEMIES"; title.add_theme_font_size_override("font_size",25); column.add_child(title)
	var subtitle := Label.new(); subtitle.text = "IMP-020 · appearance & animation\nReal actors / owner attack timeline"; subtitle.add_theme_font_size_override("font_size",15); subtitle.add_theme_color_override("font_color",Color("98b4d0")); column.add_child(subtitle)
	var status := Label.new(); status.custom_minimum_size = Vector2(305,90); status.add_theme_font_size_override("font_size",14); column.add_child(status)
	for field in ["orbit","distance","height","facing"]:
		var label := Label.new(); label.text = {"orbit":"Camera orbit","distance":"Camera distance","height":"Camera height","facing":"Controlled facing (stationary)"}[field]; column.add_child(label)
		var slider := HSlider.new(); slider.min_value = 4 if field == "distance" else (0.5 if field == "height" else 0); slider.max_value = 20 if field == "distance" else (6 if field == "height" else 360); slider.step = 0.1; slider.value = controls[field]
		slider.value_changed.connect(func(value: float): controls[field] = value); column.add_child(slider)
	for field in ["paused","moving","occluder"]:
		var button := CheckBox.new(); button.text = {"paused":"Pause eligible simulation","moving":"Live sensing / NPC movement","occluder":"Show solid occluder"}[field]
		button.toggled.connect(func(value: bool): controls[field] = value); column.add_child(button)
	var overlay := CheckBox.new(); overlay.text = "Collision overlay (debug)"; overlay.toggled.connect(func(value: bool): visuals.collision_overlay = value); column.add_child(overlay)
	for state_name in ["hurt","death"]:
		var button := Button.new(); button.text = "Controlled "+state_name+" cue"
		button.pressed.connect(func(): cue_serial += 1; visuals.cue(self,{"token":visuals.token(observer),"id":"preview-"+str(cue_serial),"state":state_name,"provenance":"controlled preview; no damage or death provider"}))
		column.add_child(button)
	var reset := Button.new(); reset.text = "Reset controlled cues"
	reset.pressed.connect(func():
		for instance in visuals.instances.values(): instance.cue = "")
	column.add_child(reset)
	var close := Button.new(); close.text = "Close preview"; close.pressed.connect(func(): controls.closed = true); column.add_child(close)
	var note := Label.new(); note.text = "CONTROLLED hit acknowledgements / hurt.\nClassic death omits art; no corpse or loot.\nDamage / full entry / SAVE / M2 pending."; note.add_theme_font_size_override("font_size",13); note.add_theme_color_override("font_color",Color("b2bdcc")); column.add_child(note)
	shell.add_child(panel)
	var gallery := HBoxContainer.new(); gallery.position = Vector2(390,18); gallery.add_theme_constant_override("separation",28)
	for entry in [["RAT · classic","rat-15-0"],["KNIGHT · classic","knight-15-0"],["WATCH · classic","watch-15-0"],["MOD · published","mod-image"]]:
		var card := VBoxContainer.new(); var caption := Label.new(); caption.text = entry[0]; caption.add_theme_font_size_override("font_size",14); card.add_child(caption)
		var image := TextureRect.new(); image.texture = visuals.resources.image(entry[1]).texture; image.custom_minimum_size = Vector2(115,120); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; card.add_child(image); gallery.add_child(card)
	shell.add_child(gallery)
	var tags := []
	for actor in visuals.instances:
		var tag := Label3D.new(); tag.text = {"rat":"RAT","knight":"KNIGHT","watch":"WATCH","rat-replacement":"MOD REPLACEMENT"}[visuals.instances[actor].binding.profile]; tag.font_size = 32; tag.pixel_size = 0.007; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.no_depth_test = false
		visuals.instances[actor].root.add_child(tag); tag.position.y = 2.5; tags.append(tag)
	for actor in core.enemies.sensory_roster(scope):
		if actor != observer: resolver.restrictions[actor] = {"disabled":true}; provider.forced[actor] = {"paralyzed":true}
	reset_attack(); face(observer,Vector3.FORWARD)
	var frames := 0; var markers := {}; var anchors := true; var seen_directions := {}; var moving_seen := false
	var captures := []
	var occluded := false
	while is_instance_valid(shell) and core.snapshot().session == scope:
		if not interactive or review_fixture.get("review_smoke",false):
			controls.orbit = [0.0,90.0,180.0,270.0][mini(3,frames/30)]
			controls.distance = 9.0 if frames < 60 else 13.0
			controls.moving = frames >= 90
			controls.occluder = frames < 30
		if not controls.paused:
			var updated := visual_step(50000000,controls.moving)
			if not updated.ok: evidence.preview_failure = updated
		if not controls.moving: face(observer,Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(controls.facing)))
		wall.visible = controls.occluder
		var focus := Vector3(8,0.8,-5)
		camera.global_position = focus+Vector3(sin(deg_to_rad(controls.orbit))*controls.distance,controls.height,cos(deg_to_rad(controls.orbit))*controls.distance)
		camera.look_at(focus); camera.h_offset = -1.5
		visuals.render()
		var attack: Dictionary = attacks.presentation(scope,observer)
		var instance: Dictionary = visuals.instances[observer]
		seen_directions[instance.direction] = true
		moving_seen = moving_seen or instance.state == "move"
		var physical: Dictionary = core.enemies.placement.sensory_pose(scope,observer,layout_ticket)
		anchors = anchors and absf(instance.root.global_position.y-(physical.position.y-float(physical.shape.height)*0.5)) < 0.00001
		if attack.get("marker",false): markers[attack.id] = true
		status.text = "Actor %s · %s\nDirection %d / 8 · %s\nAttack %s · marker %s\n%0.3f / %0.3f eligible seconds" % [observer,instance.state,instance.direction,instance.image,attack.get("phase","waiting"),str(attack.get("marker",false)),float(attack.get("elapsed_ns",0))/1e9,float(attack.get("windup_ns",0)+attack.get("recovery_ns",0))/1e9]
		await shell.get_tree().process_frame
		frames += 1
		if frames in [20,50,80,110]:
			if frames == 20:
				var ray := PhysicsRayQueryParameters3D.create(camera.global_position,Vector3(7,1.2,-5))
				occluded = camera.get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == wall and not visuals.instances[other].sprite.no_depth_test
			RenderingServer.force_draw(false)
			var path := sandbox.path_join("enemy-visual-%d.png" % frames)
			shell.get_viewport().get_texture().get_image().save_png(path); captures.append(path)
		if frames == 3: write(sandbox.path_join("review-ready.json"),JSON.stringify({"session":scope,"actors":visuals.instances.size(),"controlled":true}))
		if interactive and review_fixture.get("review_smoke",false) and frames >= 120: shell._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		if controls.closed or (not interactive and frames >= 120): break
		await shell.get_tree().create_timer(0.05).timeout
	if interactive and not review_fixture.get("review_smoke",false):
		# A human closes when finished; their chosen camera/time is not an automated
		# qualification run or visual acceptance. Only release owned preview state.
		panel.free(); gallery.free(); camera.free(); wall.free(); room.free()
		for tag in tags:
			if is_instance_valid(tag): tag.free()
		core.gates.release(hud,"visual-review")
		for child in hidden:
			if is_instance_valid(child): child.show()
		shell.fixture.erase("preview_close"); shell.fixture.interactive_review = interactive
		return
	check("visual rendered sole anchors stable",true,anchors)
	check("visual rendered multiple orientations",true,seen_directions.size() >= 4)
	check("visual rendered real owner marker",true,not markers.is_empty())
	check("visual rendered real motion",true,moving_seen)
	check("visual rendered captures saved",4,captures.size())
	check("visual rendered nearest baseline",BaseMaterial3D.TEXTURE_FILTER_NEAREST,visuals.instances[observer].sprite.texture_filter)
	check("visual rendered real occluder and depth",true,occluded)
	check("visual rendered controls fit viewport",true,panel.get_rect().end.y <= shell.get_viewport_rect().size.y and panel.get_rect().end.x < gallery.position.x)
	reset.grab_focus()
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await shell.get_tree().process_frame
	check("visual rendered focus and scrolling reach controls",true,reset.has_focus() and note.get_global_rect().end.y <= panel.get_global_rect().end.y and note.get_global_rect().position.y >= panel.get_global_rect().position.y)
	evidence.captures = captures
	panel.free(); gallery.free(); camera.free(); wall.free(); room.free()
	for tag in tags:
		if is_instance_valid(tag): tag.free()
	core.gates.release(hud,"visual-review")
	for child in hidden:
		if is_instance_valid(child): child.show()
	shell.fixture.interactive_review = interactive
	shell.fixture.erase("preview_close")

extends "res://tests/enemy_spellcasting_cases.gd"
## Scoped real PH input/ITEM/COMBAT/AV/native course. Fixture observations are
## deliberately outside production state; no completed gameplay history is added.
const BowCasting = preload("res://tests/bow_casting_cases.gd")
var arrow_cues := []
var physical_events := []
var controlled_world: RefCounted
var original_world: RefCounted
var geometry_view: SubViewport
var geometry_root: Node3D
var original_sensing: RefCounted
var review_root := ""
var review_loose := {}
class BowObservation extends "res://scripts/npc/sensing.gd":
	var actor := ""
	var target := "player"
	var sight := true
	var ally := ""
	func movement_intent(scope: String, observer: String) -> Dictionary:
		if observer == actor: return {"ok":true,"target":target,"track":{"remaining":1000000000},"destination":{},"mode":"pursue"}
		return super.movement_intent(scope,observer)
	func spell_observation(scope: String, observer: String, recipient: String) -> Dictionary:
		if observer == actor: return {"ok":true,"eligible":sight and recipient == target,"velocity":Vector3.ZERO}
		return super.spell_observation(scope,observer,recipient)
	func visible_ally(scope: String, observer: String, other: String) -> Dictionary:
		if observer == actor: return {"ok":true,"ally":other == ally,"visible":other == ally}
		return super.visible_ally(scope,observer,other)
func observed_physical(event: Dictionary) -> void: physical_events.append(event.duplicate(true))
func key(code: Key, pressed: bool) -> void:
	super.key(code,pressed)
	shell.deliver_input()
func result() -> Dictionary:
	var r := super.result(); r.fixture = "physical-archery-v1"; r.stage = stage; return r
func arrow_observed(event: Dictionary) -> void: arrow_cues.append(event.duplicate(true))
func ammunition(actor := "player") -> int:
	var access: Dictionary = core.items.utility._access(actor)
	if not access.get("ok",false) or not access.get("available",false): return 0
	var total := 0
	for r: Dictionary in core.items._possessions.values():
		if r.kind == "ammo" and r.custody.get("container") == access.inventory: total += int(r.quantity)
	return total
func practice(skill: String) -> int: return int(core.actors.projection(core.snapshot().session,"player").record.progression.practice[skill])
func attack_edge(pressed: bool) -> void:
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = pressed; event.position = host.get_viewport().get_visible_rect().get_center()
	host.get_viewport().push_input(event,true); shell.deliver_input(); await frames(2)
func advance_ms(ms: int) -> bool:
	var active_arrows: int = core.archery._flights.size()
	var serial_before: int = core.archery._serial
	var r := tick(ms)
	check("focused eligible interval settles",true,r.ok)
	if not r.ok: observations.last_failed_tick = {"result":r,"state":core.snapshot(),"health":core.actors.vital_projection(core.snapshot().session,"player"),"player":core.player_combat.projection(),"release":core.archery._release.keys(),"flights":core.archery._flights.keys(),"physical":core.physical._targets.keys()}
	if not observations.has("interval_costs"): observations.interval_costs = []
	if observations.interval_costs.size() < 64: observations.interval_costs.append({"arrows":core.archery._flights.size(),"costs":shell.update_costs.duplicate(true)})
	if not observations.has("arrow_costs"): observations.arrow_costs = []
	if observations.arrow_costs.size() < 64 and (active_arrows > 0 or not core.archery._flights.is_empty() or serial_before != core.archery._serial): observations.arrow_costs.append({"before":active_arrows,"after":core.archery._flights.size(),"costs":shell.update_costs.duplicate(true)})
	return r.ok
func settle_bow() -> void:
	for i in 80:
		if core.player_combat._active.is_empty() and not core.player_combat._cooling(): break
		if not advance_ms(50): break
func inventory_button(id: String) -> void:
	var view: RefCounted = shell.inventory_view
	check("stock inventory control "+id,true,is_instance_valid(view.buttons.get(id)))
	if is_instance_valid(view.buttons.get(id)): view.buttons[id].pressed.emit()
	shell.render(); await frames(2)
func equip_bow() -> void:
	var carried: Dictionary = core.items.utility._access("player").inventory
	var records: Array = core.items._possessions.values().filter(func(r: Dictionary): return r.profile == "dfu-item-130" and r.custody.get("container") == carried)
	check("normal fresh outfit has a real bow",1,records.size())
	if records.is_empty(): return
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	check("stock inventory opens","inventory",shell.windows.top().get("window"))
	await inventory_button("mode-equip")
	var view: RefCounted = shell.inventory_view
	var record: Dictionary = records[0]
	var id: String = "item-carried-"+record.id.category+"-"+record.id.number
	check("stock inventory offers the carried bow",true,is_instance_valid(view.buttons.get(id)))
	if is_instance_valid(view.buttons.get(id)): view.buttons[id].grab_focus()
	await frames(2); await inventory_button("slot-right-hand"); await inventory_button("exit")
	for i in 120:
		if core.player_combat.readiness().get("available",false): break
		if not advance_ms(50): break
	check("normal owner selects actual bow","bow",core.player_combat.source().get("source",{}).get("role"))
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false)
	if stage in ["ammo","ammo-text","mod-review"]: install_ammo_mod()
	if stage == "mod-review": install_archery_review()
	if stage in ["collision","impact","source-loss"]: install_contact_mod()
	if stage == "summoned": install_short_creation()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(input.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("complete production publication validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.issues = host.controller.prepared_content.get("issues",[]).slice(0,12); return result()
	if stage == "mod-review": review_candidates()
	if not host.controller.prepared_content.ok: return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.state_changed.connect(hold_native)
	core.archery.presentation_cue.connect(arrow_observed)
	core.physical.component_settled.connect(observed_physical)
	var builds: int = host.controller.providers.magic_data.builds
	if stage == "casting-reader":
		await BowCasting.read_save(self)
		if hold != 0: core.gates.release(hold,"casting-test")
		if core.snapshot().ready: await return_title()
		return result()
	if stage == "native-reader":
		await cold_arrow_reader(); core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	if stage == "settings-reader":
		check("fresh process restores effective bow preference","hold",host.controller.controls.effective().response.bow_mode)
		check("fresh process configures actual bow consumer","hold",core.player_combat.bow_mode)
		return result()
	if not start_scenario("","ph-archer-kit"): return result()
	await wait_entry(); await frames(3)
	check("PH fixture enters",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.entry = {"state":core.snapshot(),"message":shell.message,"receipt":core._receipts.get(core.last_intent.get("id",""),{})}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("all original population sources retained",42,core.world.population.state.sources.size())
	var archers: Array = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.identity.role == "fixed-enemy" and s.archetype == "dungeon-archer")
	check("preserved fixed archer is populated once",1,archers.size())
	if not archers.is_empty():
		check("archer has finite own arrows",12,ammunition(archers[0].actor))
		observations.original_archer = archers[0]
	key(KEY_X,true); await frames(1); key(KEY_X,false); await frames(2)
	await equip_bow()
	check("finite arrows in selected normal outfit",0 if stage == "ammo-text" else 6 if stage in ["ammo","mod-review"] else 30,ammunition())
	if stage == "ammo-text": await empty_bow("The quiver is empty.",true)
	if stage == "casting": await BowCasting.run(self)
	if stage == "spellbook": await BowCasting.spellbook(self)
	if stage == "casting-writer": await BowCasting.write_save(self)
	if stage == "origin": await origin_flights()
	if stage == "basic": await lifecycle_checks()
	if stage == "native": await arrow_native()
	if stage == "ammo": await ammunition_checks()
	if stage == "mod-review": await review_play()
	if stage in ["collision","impact"]: await contact_checks()
	if stage in ["npc","npc-native","source-loss"]: await npc_bow_checks()
	if stage == "summoned": await summoned_checks()
	observations.cues = arrow_cues
	observations.physical = physical_events
	if stage not in ["native","native-reader","npc-native"]: check("arrow/tactical point queries never rebuild the MAGIC index",builds,host.controller.providers.magic_data.builds)
	if controlled_world != null: core.casting.world = original_world
	if original_sensing != null: restore_bow_sensing()
	if is_instance_valid(geometry_view): geometry_view.free()
	core.gates.release(hold,"casting-test"); hold = 0
	await return_title(); return result()

## Control only the target pose and trigger distance. All release, swept
## contact, settlement, practice and cue consumers remain live.
func _flight_shift(vertical: bool) -> Vector3:
	var s: RefCounted = core.world.spatial
	var old: Vector3 = s.translation
	var rules: Dictionary = s._policy
	s._policy = rules.merged({"vertical_m":0.5} if vertical else {"horizontal_m":1.25},true)
	core.gates.release(hold,"casting-test")
	s.synchronize(shell.placement,{"position":shell.placement.snapshot().position})
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	s._policy = rules
	var delta: Vector3 = s.translation-old
	# The controlled contact view lives outside the active LOC tree.
	for pose: Dictionary in controlled_world.fixed.poses.values():
		pose.position += delta
		pose.eye += delta
	return delta

func origin_flights() -> void:
	var geometry := preload("res://scripts/combat/magic_contact_world.gd")
	var target: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	await isolated_geometry(target,8.0)
	var count := ammunition()
	var trained := practice("archery")
	check("real release and live arrow",true,await fire_at_marker() and core.archery._flights.size() == 1)
	if not result().ok: return
	var flight: Dictionary = core.archery._flights.values()[0]
	var old: Vector3 = geometry.point(flight.position)
	var delta := _flight_shift(false)
	check("one horizontal translation in flight",true,delta.length() > 1 and geometry.point(flight.position).distance_to(old+delta) < 0.001)
	if not advance_ms(350): return
	check("single actor contact and released arrow",true,core.archery._flights.is_empty() and physical_events.size() == 1 and physical_events[0].target == target)
	check("one unit, one award, two cues",true,ammunition() == count-1 and practice("archery") == trained+1 and arrow_cues.map(func(e): return e.kind) == ["release","impact"])
	await settle_bow()
	if not result().ok: return
	var spells := []
	var on_cue := func(e): spells.append(e.duplicate(true))
	core.casting.presentation_cue.connect(on_cue)
	observations.spell_cues = spells
	refill()
	var initial := mana()
	if not await BowCasting.Book.select_spell(self,"starter-fire-dart"): return
	await pointer(host.get_viewport_rect().get_center())
	shell.deliver_input()
	if not advance_ms(200): return
	check("released dart airborne",1,core.casting._flights.size())
	if core.casting._flights.is_empty(): return
	var dart: Dictionary = core.casting._flights.values()[0].flight
	old = geometry.point(dart.position)
	delta = _flight_shift(true)
	check("vertical translation in flight",true,delta.y != 0 and geometry.point(dart.position).distance_to(old+delta) < 0.001)
	for i in 12:
		if not advance_ms(100): return
		if core.casting._flights.is_empty(): break
	core.casting.presentation_cue.disconnect(on_cue)
	check("single paid spell impact",true,core.casting._flights.is_empty() and mana() == initial-5 and spells.map(func(e): return e.kind) == ["release","impact"])

func install_ammo_mod() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/Archery")
	var package := manifest("archery.fixture")
	package.capabilities = ["data.archery-v1","data.item-construction-v1","data.m2-scenario-v1"]
	package.content = ["ammo.json","archery.json","scenario.json"]
	var ammo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/construction.json")).entries.filter(func(r): return r.id == "dfu-item-131")[0].value.duplicate(true)
	ammo.materials = ["silver"]; ammo.default_dye = "silver"
	write(root.path_join("ammo.json"),JSON.stringify({"domain":"item.construction","path":"profiles","operation":"add","entries":[{"id":"review-silver-arrow","value":ammo}]}))
	write(root.path_join("archery.json"),JSON.stringify({"domain":"combat.archery","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"volley":3,"partial":true,"ammo":{"review-silver-arrow":0,"dfu-item-131":5},"visual":{"length":1.0,"width":0.025,"color":"55ccdd"}}}]}))
	var outfits: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.outfits
	for outfit: Dictionary in outfits:
		if outfit.id != "ph-archer-kit": continue
		if stage == "ammo-text":
			outfit.kit.entries.remove_at(1)
			package.content.append("hud.csv")
			package.capabilities.append("text-catalog-v1")
			write(root.path_join("hud.csv"),csv([row("combat.ammunition","en","The quiver is empty.","replace","en","",false,false,false,"hud")]))
			continue
		outfit.kit.entries[1] = {"id":"arrows","profile":"review-silver-arrow","category":"neutral","body":"female-human","material":"silver","style":"0","quantity":4}
		outfit.kit.entries.append({"id":"ordinary-arrows","profile":"dfu-item-131","category":"neutral","body":"female-human","style":"0","quantity":2})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"outfits":outfits}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e): return e.id == "archery.fixture" and e.enabled): host.controller.mods.edit("archery.fixture","toggle")
func isolated_geometry(target: String, distance := 2.0) -> void:
	original_world = core.casting.world
	var actual: Dictionary = original_world.context()
	geometry_view = SubViewport.new(); geometry_view.size = Vector2i(64,64); geometry_view.world_3d = World3D.new(); geometry_view.render_target_update_mode = SubViewport.UPDATE_DISABLED; host.add_child(geometry_view)
	geometry_root = Node3D.new(); geometry_view.add_child(geometry_root)
	await frames(2)
	controlled_world = GeometryWorld.new(shell)
	var own: Dictionary = actual.poses.player.duplicate(true)
	var victim: Dictionary = actual.poses[target].duplicate(true)
	var aim: Dictionary = shell.view.ray_context(core.snapshot().session)
	victim.position = aim.origin+aim.direction*distance; victim.eye = victim.position
	controlled_world.fixed = {"ok":true,"space":geometry_root.get_world_3d().direct_space_state,"poses":{"player":own,target:victim},"exclude":actual.exclude,"scope":actual.scope,"ticket":actual.ticket}
	core.casting.world = controlled_world
func fire_at_marker() -> bool:
	await attack_edge(true); await attack_edge(false)
	for i in 7:
		if not advance_ms(50): return false
	return true
func ammunition_checks() -> void:
	var p: Dictionary = core.archery.policy().value
	check("real package changes conserved volley",3,int(p.volley))
	var selected: Dictionary = core.items.ammunition.select(core.snapshot().session,"player",p)
	check("custom ammo is selected by explicit priority","review-silver-arrow",selected.units[0].profile)
	var records: Array = core.items._possessions.values().filter(func(r): return r.profile == "review-silver-arrow")
	check("custom material constructed through ITEM","silver",records[0].material)
	var target: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	await isolated_geometry(target)
	var before := ammunition(); var fatigue: int = core.actors.vital_projection(core.snapshot().session,"player").current.fatigue; var trained := practice("archery")
	core.archery.faults.after_projectile = true
	await attack_edge(true); await attack_edge(false)
	var failed := false
	for i in 7:
		if not tick(50).ok: failed = true; break
	check("partial activation technical failure is explicit",true,failed)
	check("partial volley commits exactly one consumed unit",before-1,ammunition())
	check("partial volley publishes only its first arrow",1,core.archery._flights.size())
	check("unfinished release fences native save",false,core.player_combat.native_capture().ok)
	var id: String = core.archery._flights.keys()[0]
	var unit: Dictionary = core.archery._flights[id].payload.duplicate(true)
	check("spent custom payload keeps material","silver",unit.material)
	check("spent payload is exactly one unit",1,int(unit.quantity))
	check("recovered identity differs from source stack",false,unit.id == records[0].id)
	shell.retry_player_attacks()
	check("exact retry completes only remaining volley",before-3,ammunition())
	check("exact retry creates three distinct arrows",3,core.archery._flights.size())
	check("volley charges one attack fatigue",fatigue-11,core.actors.vital_projection(core.snapshot().session,"player").current.fatigue)
	check("volley awards per-arrow practice",trained+3,practice("archery"))
	check("release transaction is retired",{},core.archery._release)
	check("ITEM consume deliveries are retired",{},core.items.ammunition._deliveries)
	if DisplayServer.get_name() != "headless": await live_arrow_capture()
	core.archery.faults.ammo_after_recovery = true
	var target_before := ammunition(target)
	var recovery_failed: bool = not tick(100).ok
	check("technical recovery transfer failure is distinct",true,recovery_failed)
	check("one recovered unit exists despite lost acknowledgement",target_before+1,ammunition(target))
	core.gates.release(hold,"casting-test"); hold = 0
	shell.retry_physical_arrows()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("exact physical retry closes its recovery gate",0,core.archery._hold)
	check("same recovery does not duplicate its unit",target_before+3,ammunition(target))
	check("all three terminal flights release",0,core.archery._flights.size())
	var recovered: Array = core.items._possessions.values().filter(func(r): return r.id == unit.id)
	check("one actual matching recovered identity",1,recovered.size())
	if not recovered.is_empty():
		for key: String in ["profile","material","condition","maximum_condition","value","weight_nanokg","visual","state"]: check("matching recovered property "+key,unit[key],recovered[0][key])
	check("impact adds no second release practice",trained+3,practice("archery"))
	check("physical processing is released",0,core.physical._targets.size())
	var random_before: Dictionary = core.randomness.snapshot()
	check("same settled arrow interval accepts a duplicate callback",true,core.archery.advance(core._calendar_current.duplicate(true)).ok)
	check("duplicate callback draws nothing",random_before,core.randomness.snapshot())
	check("duplicate callback never recovers another unit",target_before+3,ammunition(target))
	await settle_bow()
	var require_full: Dictionary = p.duplicate(true); require_full.volley = 4; require_full.partial = false
	check("full-count policy rejects insufficient carried units",false,core.items.ammunition.select(core.snapshot().session,"player",require_full).available)
	check("selection query consumes nothing",3,ammunition())
	core.archery.faults.after_cost = true; core.archery.faults.after_practice = true
	var final_fatigue: int = core.actors.vital_projection(core.snapshot().session,"player").current.fatigue
	await attack_edge(true); await attack_edge(false)
	var cost_failed := false
	for i in 7:
		if not tick(50).ok: cost_failed = true; break
	check("last mixed volley retains lost cost acknowledgement",true,cost_failed)
	check("all last units are already distinct current arrows",3,core.archery._flights.size())
	check("lost cost acknowledgement charges once",final_fatigue-11,core.actors.vital_projection(core.snapshot().session,"player").current.fatigue)
	shell.retry_player_attacks()
	check("lost practice acknowledgement remains explicit",true,not core.archery._release.is_empty())
	check("practice commits per final arrow before retry",trained+6,practice("archery"))
	shell.retry_player_attacks()
	check("final exact accounting retry settles",{},core.archery._release)
	check("exact cost/practice retry never consumes another unit",0,ammunition())
	check("exact cost retry never pays fatigue twice",final_fatigue-11,core.actors.vital_projection(core.snapshot().session,"player").current.fatigue)
	check("exact practice retry never awards twice",trained+6,practice("archery"))
	check("finite last mixed units are all consumed",0,ammunition())
	await settle_bow()
	await empty_bow("You have no arrows.")

func empty_bow(line: String, replenish := false) -> void:
	var hud: Control = shell.gameplay_hud
	var notices: RefCounted = hud.notices
	check("last release or equip is not a refused start",false,notices.announcement.get("key") == "combat.ammunition")
	var scope: String = core.snapshot().session
	var fatigue: int = core.actors.vital_projection(scope,"player").current.fatigue
	var trained := practice("archery")
	var submitted: int = hud.submitted
	var count := arrow_cues.filter(func(e): return e.kind == "release").size()
	await attack_edge(true)
	check("fresh empty bow refusal","no_ammunition",shell.player_combat_input.last_result.get("kind"))
	for i in 4: await host.get_tree().process_frame
	var n: Dictionary = notices.announcement
	check("one passive mid-screen row",[1,"combat.ammunition",line,1,line,true],[hud.submitted-submitted,n.get("key"),n.get("text"),n.get("count"),hud.canvas._announcement.text,hud.canvas._announcement.is_visible_in_tree()])
	if n.get("key") != "combat.ammunition": return
	check("1.5 seconds and no top duplicate",[1.5,false],[n.until-n.last,line in notices.rows()])
	check("held input spends nothing",[fatigue,trained],[core.actors.vital_projection(scope,"player").current.fatigue,practice("archery")])
	observations.empty_bow = n.duplicate(true)
	await shot("no-arrows")
	check("no ammo start creates no attack",{},core.player_combat._active)
	check("no ammo start creates no cooldown",false,core.player_combat._cooling())
	check("no ammo preserves drawn intent",true,core.player_combat._drawn)
	check("no phantom release",count,arrow_cues.filter(func(e): return e.kind == "release").size())
	notices.advance(n.until)
	check("warning expires without dismissal",{},notices.announcement)
	if replenish:
		var added := await create_arrows()
		if not added.ok: return
		await draw_after_spell()
		check("replenishment cannot start a held shot",true,ammunition()>0 and core.player_combat._active.is_empty() and core.archery._flights.is_empty())
	await attack_edge(false)
	if replenish:
		await attack_edge(true)
		check("fresh attack admits after replenishment",true,core.player_combat._active.get("bow",false))
		await attack_edge(false)
	else:
		check("release does not repeat the warning",submitted+1,hud.submitted)
func lifecycle_checks() -> void:
	var before := ammunition(); var archery := practice("archery"); var critical := practice("critical-strike")
	var fatigue: int = core.actors.vital_projection(core.snapshot().session,"player").current.fatigue
	await attack_edge(true)
	check("stock press admits physical bow",true,core.player_combat._active.get("bow",false))
	check("admission consumes no arrow",before,ammunition())
	for i in 8:
		if not advance_ms(50): return
	check("held press releases one arrow",before-1,ammunition())
	check("release practice Archery once",archery+1,practice("archery"))
	check("release practice Critical Strike once",critical+1,practice("critical-strike"))
	check("release fatigue once",fatigue-11,core.actors.vital_projection(core.snapshot().session,"player").current.fatigue)
	check("actual release cue observed",1,arrow_cues.filter(func(e): return e.kind == "release").size())
	var random_before_av: Dictionary = core.randomness.snapshot()
	await render_frames(2)
	check("arrow presentation never draws gameplay randomness",random_before_av,core.randomness.snapshot())
	check("actual player arrow has visible shaft projection",true,not core.archery.visible_flights().is_empty())
	await shot("player-bow-release")
	await settle_bow()
	check("held attack does not auto-repeat",before-1,ammunition())
	check("cooldown ends without queued input",{},core.player_combat._active)
	await attack_edge(false)
	await bow_settings_checks()
	check("captured mode consumer uses Hold","hold",core.player_combat.bow_mode)
	await attack_edge(true); await attack_edge(false)
	check("quick release preserves firing intent",true,core.player_combat._active.get("bow",false) and not core.player_combat._active.get("held",true))
	for i in 8:
		if not advance_ms(50): return
	check("quick deliberate release fires one full shot",before-2,ammunition())
	await settle_bow()
	await attack_edge(true)
	for i in 5:
		if not advance_ms(50): return
	check("held draw waits at full draw",true,core.player_combat.held_bow())
	await render_frames(2)
	check("actual bow hands decode for current draw",true,shell.first_person_visuals.diagnostic.get("ok",false))
	await shot("bow-full-draw")
	var activate := InputEventMouseButton.new(); activate.button_index = MOUSE_BUTTON_LEFT; activate.pressed = true
	host.get_viewport().push_input(activate,true); shell.deliver_input(); await frames(1)
	activate.pressed = false; host.get_viewport().push_input(activate,true); shell.deliver_input(); await frames(2)
	check("Activate consumes held draw cancellation",false,core.player_combat.held_bow())
	check("cancel starts captured cooldown",true,core.player_combat._cooling())
	check("cancel consumes no arrow",before-2,ammunition())
	await attack_edge(false); await settle_bow()
	await attack_edge(true)
	for i in 5:
		if not advance_ms(50): return
	var paused: int = core.player_combat._active.hold_ns
	shell.advance_calendar(1.0)
	check("requester pause suspends held timeout",paused,core.player_combat._active.hold_ns)
	for i in 11:
		if not core.player_combat.held_bow(): break
		if not advance_ms(1000): return
	check("ten eligible seconds cancel held draw",false,core.player_combat.held_bow())
	check("timeout starts captured cooldown",true,core.player_combat._cooling())
	check("timeout has no release costs",before-2,ammunition())
	await attack_edge(false); await settle_bow()
	await attack_edge(true); check("fresh input admits another held draw",true,core.player_combat.held_bow())
	shell.focus_changed(false)
	check("focus loss cancels held intent without deliberate release",false,core.player_combat.held_bow())
	shell.focus_changed(true); await attack_edge(false); await settle_bow()
	await attack_edge(true)
	var controls: RefCounted = host.controller.controls
	controls.begin(); controls.set_response({"bow_mode":"press"}); controls.apply()
	check("live mode change cancels an obsolete held draw",false,core.player_combat.held_bow())
	check("mode-change cancellation keeps captured cooldown",true,core.player_combat._cooling())
	await attack_edge(false); await settle_bow()
	var aim_before: Dictionary = shell.view.ray_context(core.snapshot().session)
	await attack_edge(true); await attack_edge(false)
	controls.begin(); controls.set_response({"bow_mode":"hold"}); controls.apply()
	check("progressing press retains its captured mode after settings change","press",core.player_combat._active.mode)
	shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":91.0,"pitch":-15.0})
	var new_aim: Dictionary = shell.view.ray_context(core.snapshot().session)
	for i in 7:
		if not advance_ms(50): return
	check("look remains available throughout bow draw",true,aim_before.direction.distance_to(new_aim.direction) > 0.1)
	if not core.archery._flights.is_empty(): check("release uses current resolved camera",preload("res://scripts/combat/magic_contact_world.gd").vector(new_aim.direction),core.archery._flights.values().back().direction)
func stock_button(title: String) -> void:
	var events := preload("res://tests/action_input_cases.gd").new()
	var button: Button = events.find_button(host,title)
	check("stock handler is available "+title,true,is_instance_valid(button))
	if is_instance_valid(button): button.pressed.emit()
	host.render(); await frames(2)
func bow_settings_checks() -> void:
	var controls: RefCounted = host.controller.controls
	var settings: RefCounted = host.controller.settings
	shell.open_controls(); host.render(); await frames(2)
	var choices: Array = host.find_children("bow_mode","OptionButton",true,false)
	check("actual stock bow selector is shown",1,choices.size())
	if choices.is_empty(): shell.close_controls(); return
	choices[0].select(1); choices[0].item_selected.emit(1)
	check("stock selector stages independently","press",controls.effective().response.bow_mode)
	var rejector := preload("res://tests/binding_config_cases.gd").RejectingConsumer.new()
	controls.attach(rejector); rejector.reject = true
	await stock_button("Apply Controls")
	check("consumer rejection preserves effective bow preference","press",controls.effective().response.bow_mode)
	check("consumer rejection preserves actual bow application","press",core.player_combat.bow_mode)
	controls.detach(rejector)
	var disk: PackedByteArray = FileAccess.get_file_as_bytes(settings.path)
	settings.adapter.faults.settings_stage = true
	await stock_button("Apply Controls")
	check("failed saving still applies accepted bow preference","hold",controls.effective().response.bow_mode)
	check("failed saving applies actual bow consumer","hold",core.player_combat.bow_mode)
	check("failed saving leaves persisted bytes unchanged",disk,FileAccess.get_file_as_bytes(settings.path))
	check("failed save feedback is truthful",true,"UNSAVED" in controls.status)
	settings.adapter.faults.erase("settings_stage")
	await stock_button("Retry Save Controls")
	check("retry persists exact applied bow preference","hold",settings.value(settings.persisted,preload("res://scripts/input/binding_configuration.gd").SETTING).response.bow_mode)
	shell.close_controls(); host.render(); await frames(2)
func arrow_native() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	await attack_edge(true); await attack_edge(false)
	for i in 7:
		if not advance_ms(50): return
	check("real arrow airborne at native boundary",1,core.archery._flights.size())
	if core.archery._flights.is_empty(): return
	var before := {"flights":core.archery._flights.duplicate(true),"ammo":ammunition(),"practice":practice("archery"),"fatigue":core.actors.vital_projection(core.snapshot().session,"player").current.fatigue,"cooldown":core.player_combat._bow.projection().captured_ns,"scope":core.snapshot().session}
	before.packet = core._calendar_current.duplicate(true)
	before.serial = core.archery._serial; native_arrow_validation()
	var slot := await save_named("Physical arrow in flight")
	check("stock native saves an airborne arrow",true,not slot.is_empty())
	if slot.is_empty():
		observations.save = {"message":shell.message,"terminal":terminals,"player":core.player_combat.native_capture()}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	await return_title()
	var controls: RefCounted = host.controller.controls
	controls.begin(); controls.set_response({"left_hand_bows":true})
	check("application bow-hand preference changes at title",true,controls.apply().get("applied",false))
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(slot)
	check("same process arrow reconstruction ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.native_failure = core._receipts.get(core.last_intent.id,{}); return
	check_restored_arrow(before)
	check("covered native completion reconciles saved right bow into current left policy","left",core.player_combat._hand)
	check("native reconciliation preserves actual bow possession",true,core.player_combat.source().source.get("profile") == "dfu-item-130")
	slot = await reverse_bow_reconciliation()
	if slot.is_empty(): return
	check_restored_arrow(before)
	before.identity = slot
	write(sandbox.path_join("arrows-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(before)))
func check_restored_arrow(before: Dictionary) -> void:
	check("native preserves COMBAT release identity cursor",int(before.serial),core.archery._serial)
	for actor: String in before.get("npc_ammo",{}): check("native never replenishes finite enemy ammo "+actor,int(before.npc_ammo[actor]),ammunition(actor))
	check("native cancels unfinished player sequence",{},core.player_combat._active)
	check("native keeps captured cooldown",int(before.cooldown),core.player_combat._bow.projection().get("remaining_ns",0))
	if int(before.cooldown) > 0: check("restored cooldown hides bow",false,core.player_combat.presentation().visible)
	check("native restores all airborne identities",before.flights.keys(),core.archery._flights.keys())
	check("native does not release/pay ammo again",int(before.ammo),ammunition())
	check("native does not award release practice again",int(before.practice),practice("archery"))
	check("native preserves actual fatigue",int(before.fatigue),core.actors.vital_projection(core.snapshot().session,"player").current.fatigue)
	for id: String in before.flights:
		if not core.archery._flights.has(id): continue
		check("native exact remaining lifetime "+id,int(before.flights[id].remaining_ns),core.archery._flights[id].remaining_ns)
		check("native no load-time motion "+id,before.flights[id].position,core.archery._flights[id].position)
		check("native captured weapon/offense "+id,before.flights[id].captured.weapon,core.archery._flights[id].captured.weapon)
	check("old complete scoped arrow interval rejects",false,core.archery.advance(before.packet).ok)
func cold_arrow_reader() -> void:
	var read: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("arrows-native-expected.json")))
	check("cold arrow input decodes",true,read.ok)
	if not read.ok: return
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(read.value.identity)
	check("separate process actual arrow reconstruction ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.native_failure = core._receipts.get(core.last_intent.id,{}); return
	check_restored_arrow(read.value)
	check("restoration emits no release cues",0,arrow_cues.size())
	for i in 12:
		if not advance_ms(50): return
	check("restored real flight can settle",{},core.archery._flights)
func install_contact_mod() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/Contact")
	var package := manifest("archery.contact")
	package.content = ["physical.json"]; package.capabilities = ["data.physical-combat-v1"]
	var numeric: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(r): return r.id == "stock")[0].value.numeric
	numeric.hit_min = 100 if stage in ["impact","source-loss"] else 0; numeric.hit_max = numeric.hit_min
	write(root.path_join("physical.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"numeric":numeric}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e): return e.id == "archery.contact" and e.enabled): host.controller.mods.edit("archery.contact","toggle")
func contact_wall(origin: Vector3, direction: Vector3, distance: float) -> StaticBody3D:
	var body := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(10,10,0.01); shape.shape = box; body.add_child(shape); geometry_root.add_child(body)
	body.global_position = origin+direction*distance; body.look_at(body.global_position+direction)
	return body
func contact_checks() -> void:
	var real: Dictionary = core.casting.world.context()
	var doors: Node = shell.dungeon_assembly.mechanism_owner()
	var actual_door := false
	for door: Dictionary in doors._states.values():
		if not door.ordinary or door.open: continue
		var axis: int = door.box.size.min_axis_index()
		var normal: Vector3 = door.node.global_basis[axis].normalized()
		var centre: Vector3 = door.node.global_transform*door.centre
		var ray := PhysicsRayQueryParameters3D.create(centre-normal*0.4,centre+normal*0.4,1,real.exclude)
		var contact: Dictionary = real.space.intersect_ray(ray)
		if contact.get("collider") != door.body: continue
		var swept: Dictionary = core.casting.world.sweep(real,"player",ray.from,ray.to,0.015)
		actual_door = swept.hit and swept.actor.is_empty()
		observations.actual_closed_door = {"key":door.key,"identity":door.identity,"contact":swept}
		break
	check("actual published closed LOC door blocks shared arrow sweep",true,actual_door)
	var roster: Array = core.enemies.sensory_roster(core.snapshot().session)
	var target: String = roster[0]
	var interceptor: String = core.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-archer")[0].actor
	await isolated_geometry(target,8.0)
	var ctx: Dictionary = controlled_world.fixed
	var aim: Dictionary = shell.view.ray_context(core.snapshot().session)
	var start: Vector3 = aim.origin; var direction: Vector3 = aim.direction
	var end: Vector3 = start+direction*20
	var radius: float = core.archery.policy().value.radius
	var hit: Dictionary = controlled_world.sweep(ctx,"player",start,end,radius)
	check("full high-speed segment reaches actual actor",target,hit.actor)
	var actor_fraction: float = hit.fraction
	var second: Dictionary = ctx.poses[target].duplicate(true); second.position = start+direction*3
	ctx.poses[interceptor] = second
	check("actual nearer interceptor wins rather than intended target",interceptor,controlled_world.sweep(ctx,"player",start,end,radius).actor)
	ctx.poses[interceptor] = ctx.poses[target].duplicate(true)
	var sorted := [target,interceptor]; sorted.sort()
	check("actor ties use stable identity",sorted[0],controlled_world.sweep(ctx,"player",start,end,radius).actor)
	ctx.poses.erase(interceptor)
	var wall := contact_wall(start,direction,2.0); await frames(3)
	hit = controlled_world.sweep(ctx,"player",start,end,radius)
	check("thin native solid stops swept arrow before actor",true,hit.hit and hit.actor.is_empty() and hit.fraction < actor_fraction)
	wall.position = start; await frames(3)
	check("native initial overlap is terminal",0.0,controlled_world.sweep(ctx,"player",start,end,radius).fraction)
	var before := ammunition(); var cues := arrow_cues.size()
	check("near-wall release is a successful physical release",true,await fire_at_marker())
	check("near-wall release consumes one unit",before-1,ammunition())
	check("near-wall offset clearance settles contact before travel",true,core.archery._flights.is_empty() and arrow_cues.size() == cues+2 and arrow_cues.back().kind == "impact" and preload("res://scripts/combat/magic_contact_world.gd").point(arrow_cues.back().point).distance_to(start) < 0.001)
	check("near-wall terminal impact settles",true,advance_ms(50))
	check("world never recovers a pickup",0,core.archery._flights.size())
	check("release and impact both reach AV cues",cues+2,arrow_cues.size())
	wall.free(); await frames(3); await settle_bow()
	# A closed effective door is the same live native solid mask. Opening the
	# body before the next interval is observed; no trajectory prediction is saved.
	var door := contact_wall(start,direction,2.0); await frames(3)
	check("closed effective solid blocks",true,controlled_world.sweep(ctx,"player",start,end,radius).actor.is_empty())
	door.collision_layer = 0; await frames(3)
	check("opening geometry is observed on next sweep",target,controlled_world.sweep(ctx,"player",start,end,radius).actor)
	door.free(); await frames(2)
	var contacted: String = interceptor if stage == "collision" else target
	var recovered_before := ammunition(contacted)
	check("actual contact shot releases",true,await fire_at_marker())
	if core.archery._flights.is_empty(): return
	var flight: Dictionary = core.archery._flights.values()[0].duplicate(true)
	var unit: Dictionary = flight.payload
	if stage == "collision":
		var late: Dictionary = ctx.poses[target].duplicate(true); late.position = start+direction*3
		ctx.poses[interceptor] = late # A current actor enters only after release.
	if stage == "impact": check("current defender is changed after release",true,set_pool(target,"health",1).ok)
	var bow: Dictionary = core.player_combat.source().source
	# Normal stock inventory changes source while the independent shot is airborne.
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	await inventory_button("mode-equip")
	var dagger: Dictionary = core.items._possessions.values().filter(func(r): return r.profile == "dfu-item-113" and r.custody.get("container") == core.items.utility._access("player").inventory)[0]
	var button: String = "item-carried-"+dagger.id.category+"-"+dagger.id.number
	if is_instance_valid(shell.inventory_view.buttons.get(button)): shell.inventory_view.buttons[button].grab_focus()
	await frames(1); await inventory_button("slot-right-hand"); await inventory_button("exit")
	check("bow swap does not recall flight",1,core.archery._flights.size())
	var replacement_before: int = core.items.inspect(core.snapshot().session,dagger.id).record.condition
	check("whole traveled interval settles through real physical owners",true,advance_ms(300))
	check("first contact releases current flight",0,core.archery._flights.size())
	check("shared physical settlement observes actual contacted identity",contacted,physical_events.back().target if not physical_events.is_empty() else "")
	if not physical_events.is_empty():
		check("airborne shot keeps release weapon despite swap",bow.id,physical_events.back().source.id)
		if stage == "collision": check("controlled zero chance produces miss",0,physical_events.back().component.actual_loss)
		else: check("current one-health defender dies through CHAR",true,physical_events.back().component.death)
	check("replacement weapon never pays original-source wear",replacement_before,core.items.inspect(core.snapshot().session,dagger.id).record.condition)
	var records: Array = core.items._possessions.values().filter(func(r): return r.id == unit.id)
	check("matching spent unit is recovered exactly once",1,records.size())
	if not records.is_empty():
		check("recovery preserves the spent unit profile",unit.profile,records[0].profile)
		if stage == "collision": check("late interceptor recovers the stopped missed arrow",recovered_before+1,ammunition(contacted))
		else: check("lethal recovery is transferred by real corpse custody",true,records[0].custody.owner != "enemy" and records[0].custody.container != core.items.equipment._actors.get(target,{}).get("inventory"))
	check("no completed arrow or ITEM delivery history",true,core.archery._release.is_empty() and core.items.ammunition._deliveries.is_empty())
	observations.contact = {"controlled_native_space":true,"released":flight,"events":physical_events,"recovered":records}
func restore_bow_sensing() -> void:
	for property: Dictionary in original_sensing.get_property_list():
		if str(property.name).begins_with("_") or property.name == "relevance": original_sensing.set(property.name,core.sensing.get(property.name))
	original_sensing.relevance._sensing = weakref(original_sensing)
	core.sensing = original_sensing
	original_sensing = null

func npc_bow_checks() -> void:
	var diagnostics := []
	observations.bow_diagnostics = diagnostics
	var diagnostic := func(reason: String):
		if diagnostics.size() < 8: diagnostics.append(reason)
	core.diagnostic.connect(diagnostic)
	await exercise_npc_bow()
	core.diagnostic.disconnect(diagnostic)

func exercise_npc_bow() -> void:
	var source: Dictionary = core.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-archer")[0]
	var actor: String = source.actor
	var actual: Dictionary = core.casting.world.context()
	await isolated_geometry(actor,10.0)
	var ctx: Dictionary = controlled_world.fixed
	ctx.poses[actor].eye = ctx.poses[actor].position
	ctx.poses[actor].forward = (ctx.poses.player.position-ctx.poses[actor].position).normalized()
	original_sensing = core.sensing
	var sense := BowObservation.new(core)
	for property: Dictionary in original_sensing.get_property_list():
		if str(property.name).begins_with("_") or property.name == "relevance": sense.set(property.name,original_sensing.get(property.name))
	# The relevance owner compares this exact sensor's current packet.
	# A copied weak link would still read the paused production sensor.
	sense.relevance._sensing = weakref(sense)
	sense.actor = actor; core.sensing = sense
	var bound: Dictionary = core.enemy_spells._binding(actor)
	check("actual fixed archer binds to shared tactics",true,bound.ok and bound.enabled)
	var p: Dictionary = bound.policy
	check("resolved exact bow opportunity",[1,1 if stage == "mod-review" else 32],[int(p.bow.odds.numerator),int(p.bow.odds.denominator)])
	check("resolved opportunity quantum",100000000 if stage == "mod-review" else 62500000,int(p.opportunity_ns))
	check("stock strict range and yaw",[6.0,51.2,22.5],[float(p.bow.minimum),float(p.bow.maximum),float(p.bow.yaw)])
	var random: Dictionary = core.randomness.snapshot()
	var chosen: Dictionary = core.enemy_spells._candidates(actor,bound.binding,p)
	check("viable finite bow is first tactical route","bow",chosen.candidates[0].category if chosen.ok and not chosen.candidates.is_empty() else "")
	check("selection query draws no random numbers",random,core.randomness.snapshot())
	sense.sight = false
	check("lost fresh sight removes bow candidate",[],core.enemy_spells._candidates(actor,bound.binding,p).candidates)
	sense.sight = true
	var ally_actor: String = core.enemies.sensory_roster(core.snapshot().session).filter(func(id): return id != actor)[0]
	var ally_pose: Dictionary = ctx.poses[actor].duplicate(true)
	ally_pose.position = ctx.poses[actor].position.lerp(ctx.poses.player.position,0.5)
	ctx.poses[ally_actor] = ally_pose; sense.ally = ally_actor
	check("visible allied actor blocks tactical bow choice",[],core.enemy_spells._candidates(actor,bound.binding,p).candidates)
	ctx.poses.erase(ally_actor); sense.ally = ""
	var original_position: Vector3 = ctx.poses[actor].position
	ctx.poses[actor].position = ctx.poses.player.position+Vector3(0,0,6)
	check("strict minimum range refuses equality",false,core.enemy_spells._aim(actor,"player","bow",core.archery.policy().value,p).eligible)
	ctx.poses[actor].position = original_position
	# Retain real resident identity and actual ammo. Only the accepted observation
	# and geometry lane are controlled; normal shell/AI admission performs draws.
	var count_before := ammunition(actor); var player_fatigue: int = core.actors.vital_projection(core.snapshot().session,"player").current.fatigue
	var started := false
	for i in 400:
		sense.relevance.wake(actor)
		if not advance_ms(50): break
		if core.enemy_spells._states.get(actor,{}).get("intent",{}).get("kind") == "bow": started = true; break
	check("ordinary shared tactical ticks admit actual enemy bow",true,started)
	if not started: observations.npc_failure = core.enemy_spells.last_result; return
	await render_frames(2); shell.enemy_visuals.render()
	var image: String = shell.enemy_visuals.instances[actor].image
	var images := []
	for direction: Dictionary in shell.enemy_visuals.instances[actor].profile.value.states.bow.directions: images.append_array(direction.images)
	check("actual ranged action art follows NPC bow windup",true,image in images)
	await shot("enemy-bow-windup")
	if DisplayServer.get_name() != "headless": await enemy_bow_capture(actor)
	check("enemy windup reserves no ammo",count_before,ammunition(actor))
	check("bow excludes simultaneous spell and melee",false,core.casting.casting(actor) or core.combat.presentation(core.snapshot().session,actor).get("active",false))
	var intent: Dictionary = core.enemy_spells._states[actor].intent.duplicate(true)
	sense.sight = false
	for i in 60:
		if core.enemy_spells._states[actor].intent.is_empty(): break
		if not advance_ms(50): break
	check("retained-target fresh-sight failure cancels release",count_before,ammunition(actor))
	check("failed windup leaves no assigned release",{},core.archery._release)
	sense.sight = true
	for i in 500:
		sense.relevance.wake(actor)
		if not advance_ms(50): break
		if ammunition(actor) < count_before: break
	var volley: int = core.archery.policy(bound.binding.archery).value.volley
	check("real enemy bow consumes its own finite volley",count_before-volley,ammunition(actor))
	check("NPC bow never imports player fatigue",player_fatigue,core.actors.vital_projection(core.snapshot().session,"player").current.fatigue)
	check("actual enemy release reaches physical presentation cue",true,arrow_cues.any(func(e): return e.kind == "release" and e.actor == actor))
	check("shared action stays exclusive after release",false,core.casting.casting(actor) or core.combat.presentation(core.snapshot().session,actor).get("active",false))
	await render_frames(2)
	check("actual incoming arrow has an AV shaft",true,host.get_children().any(func(n): return n.get_script() == preload("res://scripts/av/arrow_visuals.gd") and not n.flights.is_empty()))
	await shot("enemy-arrow-in-flight")
	if stage == "source-loss":
		var current: Dictionary = core.archery._flights.values()[0].duplicate(true)
		var recovered_before := ammunition()
		check("defender changes after release through actual CHAR",true,set_pool("player","health",40).ok)
		check("shooter dies through actual CHAR/NPC/corpse owners",true,set_pool(actor,"health",0).ok)
		await frames(3) # Existing deferred corpse custody progresses without eligible flight time.
		check("released shot survives actual shooter death",true,core.archery._flights.has(current.id))
		var original: Dictionary = core.items.inspect(core.snapshot().session,current.source.id)
		check("dead shooter's bow is transferred by corpse custody",true,original.ok and original.record.custody.container == core.corpses.projection(core.snapshot().session,actor).container)
		check("orphaned physical flight reaches actual defender",true,advance_ms(500))
		check("actual contacted player recovers one matching unit",recovered_before+1,ammunition())
		check("source loss never recalls or repeats terminal flight",{},core.archery._flights)
		check("shared physical phases attribute dead shooter",actor,physical_events.back().actor if not physical_events.is_empty() else "")
		if not physical_events.is_empty():
			check("orphaned arrow executes positive physical/wear phases",true,physical_events.back().component.actual_loss > 0)
			check("airborne offense ignores later shooter death",int(current.captured.actor.current.health),int(physical_events.back().component.numeric.input.attacker.health))
			check("impact reads current defender health",40,int(physical_events.back().component.numeric.input.defender.health))
			check("absent source never wears a corpse/replacement bow",int(original.record.condition),int(core.items.inspect(core.snapshot().session,current.source.id).record.condition))
		observations.source_loss = {"flight":current,"events":physical_events}; return
	if stage == "npc-native": await incoming_native()
	if stage == "mod-review":
		for i in 240:
			if ammunition(actor) == 0 and core.enemy_spells._states[actor].intent.is_empty(): break
			var vital: Dictionary = core.actors.vital_projection(core.snapshot().session,"player")
			if vital.current.health < vital.maximum.health: set_pool("player","health",int(vital.maximum.health))
			sense.relevance.wake(actor)
			if not advance_ms(50): break
		check("actual finite supply exhausts rather than regenerating",0,ammunition(actor))
		check("no-ammo coordinator exposes declared fallback",[],core.enemy_spells._candidates(actor,bound.binding,p).candidates)
		check("no remaining bow action monopolizes melee",true,core.enemy_spells._states[actor].intent.is_empty())
		check("finite Archer retains a real equipped melee fallback",true,core.items.equipment.attack_sources(core.snapshot().session,actor).sources.any(func(s): return s.kind == "weapon"))
		check("empty ammo releases the coordinator's melee gate",false,core.enemy_spells.blocks_melee(actor,core.enemy_spells._packet))
		check("empty ammo restores normal movement permission","free",core.enemy_spells.movement_permission(actor).mode)
	observations.npc = {"actor":actor,"captured_intent":intent,"remaining":ammunition(actor),"presentation":core.enemy_spells.bow_presentation(core.snapshot().session,actor)}
func install_archery_review() -> void:
	review_root = host.controller.mods.root.path_join("Mods/Archery")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(review_root.path_join("mod.json")))
	package.content.append_array(["addition.json","npc.json","tactics.json"])
	package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-spellcasting-v1"])
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/archery.json")).entries[0].value
	profile.speed = 20; profile.volley = 2; profile.visual.color = "ff33aa"
	write(review_root.path_join("addition.json"),JSON.stringify({"domain":"combat.archery","path":"profiles","operation":"add","entries":[{"id":"review-enemy-bow","value":profile}]}))
	var tactics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
	tactics.bow.odds = {"numerator":1,"denominator":1}; tactics.opportunity_ns = 100000000
	write(review_root.path_join("tactics.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[{"id":"review-bow-tactics","value":tactics}]}))
	write(review_root.path_join("npc.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-archer","value":{"archery":"review-enemy-bow","spellcasting":"review-bow-tactics"}}]}))
	review_loose = {"domain":"combat.archery","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"speed":70,"bows":["dfu-item-130","dfu-item-129"],"visual":{"length":1.0,"width":0.03,"color":"00ccff"}}}]}
	write(host.controller.mods.root.path_join("Overrides/arrows.json"),JSON.stringify(review_loose))
	write(review_root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
func review_candidates() -> void:
	var adapter := preload("res://scripts/data/archery.gd").new()
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/archery.json")).entries[0].value
	for pair: Array in [["speed",-1],["speed",INF],["lifetime_ns",0],["volley",1.5],["volley",17],["flight","homing"],["contact","piercing"],["release_frame",1],["hold_ns",0],["partial","yes"]]:
		var bad: Dictionary = profile.duplicate(true); bad[pair[0]] = pair[1]
		check("typed archery rejects unsupported value "+str(pair),true,not adapter.validate_record("review",bad).is_empty())
	var path: String = review_root.path_join("archery.json")
	var bytes := FileAccess.get_file_as_bytes(path)
	var input: Dictionary = JSON.parse_string(bytes.get_string_from_utf8())
	input.entries[0].value.ammo = {"missing-required-arrow":0}
	write(path,JSON.stringify(input)); host.controller.mods.rescan(); host.controller.check_content()
	check("missing required ammo rejects real candidate atomically",false,host.controller.prepared_content.ok)
	check("invalid candidate installs no catalog",true,host.controller.providers.definitions._active.is_empty())
	check("invalid candidate supplies no stock substitution",false,host.controller.providers.definitions.query("combat.archery","profiles","stock").ok)
	observations.invalid_ammo = host.controller.prepared_content.get("issues",[]).slice(0,8)
	var file := FileAccess.open(path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
	host.controller.mods.rescan(); host.controller.check_content()
	check("repaired candidate publishes all required consumers",true,host.controller.prepared_content.ok)
func review_play() -> void:
	var read: Dictionary = core.actors.definitions.query("combat.archery","profiles","stock")
	check("reordered bow IDs preserve canonical stock identity","stock",read.record.identity.record)
	check("package override has captured loose precedence",70.0,float(read.record.value.speed))
	check("loose visual reaches current physical policy","00ccff",core.archery.policy().value.visual.color)
	check("additive profile has independent stable identity","review-enemy-bow",core.actors.definitions.query("combat.archery","profiles","review-enemy-bow").record.identity.record)
	var archer: String = core.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-archer")[0].actor
	var assignment: Dictionary = core.enemies.spell_assignment(core.snapshot().session,archer)
	check("new profile reaches real NPC assignment","review-enemy-bow",assignment.archery)
	check("new tactics reach real NPC assignment","review-bow-tactics",assignment.policy)
	check("NPC finite supply is ordinary ITEM content",12,ammunition(archer))
	var altered: Dictionary = review_loose.duplicate(true); altered.entries[0].value.speed = 1
	write(host.controller.mods.root.path_join("Overrides/arrows.json"),JSON.stringify(altered))
	check("active content lock ignores edited loose bytes",70.0,float(core.archery.policy().value.speed))
	write(host.controller.mods.root.path_join("Overrides/arrows.json"),JSON.stringify(review_loose))
	await ammunition_checks()
	var profile: Dictionary = core.archery.policy().value
	profile.ammo["dfu-item-131"] = 999
	check("detached policy cannot mutate published priority",5.0,float(core.archery.policy().value.ammo["dfu-item-131"]))
	if controlled_world != null: core.casting.world = original_world; controlled_world = null
	if is_instance_valid(geometry_view): geometry_view.free()
	await npc_bow_checks()
func incoming_native() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	core.casting.world = original_world; controlled_world = null
	restore_bow_sensing()
	var before := {"flights":core.archery._flights.duplicate(true),"ammo":ammunition(),"practice":practice("archery"),"fatigue":core.actors.vital_projection(core.snapshot().session,"player").current.fatigue,"cooldown":0,"scope":core.snapshot().session,"cadence":core.enemy_spells.persistence.capture_state()}
	before.packet = core._calendar_current.duplicate(true); before.npc_ammo = {}
	for f: Dictionary in before.flights.values(): before.npc_ammo[f.actor] = ammunition(f.actor)
	before.serial = core.archery._serial; native_arrow_validation()
	check("native input is an actual incoming enemy arrow",true,before.flights.values().any(func(f): return f.actor != "player" and not f.captured.player))
	var slot := await save_named("Incoming enemy arrow")
	check("stock native saves incoming arrow",true,not slot.is_empty())
	if slot.is_empty(): observations.incoming_save_failure = terminals; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(slot)
	check("incoming arrow reconstructs through real native owners",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.incoming_restore_failure = core._receipts.get(core.last_intent.id,{}); return
	check_restored_arrow(before)
	check("NPC cadence survives actual incoming reconstruction",before.cadence,core.enemy_spells.persistence.capture_state())
	check("load cancels NPC bow animation without another release",true,core.enemy_spells._states.values().all(func(s): return s.intent.is_empty()))
	before.identity = slot; write(sandbox.path_join("arrows-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(before)))
func enemy_bow_capture(actor: String) -> void:
	var pose: Dictionary = core.enemies.placement.sensory_pose(core.snapshot().session,actor,core.world._ticket)
	var previous: Camera3D = shell.view_camera
	var observer := Camera3D.new(); observer.near = 0.03; observer.fov = 70; previous.get_parent().add_child(observer)
	observer.global_position = pose.position+pose.forward*3+Vector3.UP*0.3
	observer.look_at(pose.position); observer.make_current()
	await render_frames(3); shell.enemy_visuals.render(); await shot("actual-archer-observer")
	observer.free(); previous.make_current(); await render_frames(2)
func install_short_creation() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/ShortCreation")
	var package := manifest("archery.creation")
	package.content = ["models.json"]; package.capabilities = ["data.magic-objects-v1"]
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries.filter(func(r): return r.id == "create-item")[0].value
	model.value.options.unit_ms = 5000
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.objects","path":"profiles","operation":"patch","entries":[{"id":"create-item","value":model}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e): return e.id == "archery.creation" and e.enabled): host.controller.mods.edit("archery.creation","toggle")
func create_arrows() -> Dictionary:
	refill()
	check("actual Create Item spell admits",true,begin_spell("starter-create-item").ok)
	check("creation windup settles",true,advance_ms(200))
	shell.sync_magic_choices()
	var result: Dictionary = shell.respond_object_choice(shell.windows.top(),["create-arrows"])
	check("stock picker creates real temporary arrows",true,result.ok)
	if not result.ok: observations.creation_failure = result; return result
	check("creation recovery settles",true,advance_ms(100))
	return core.items.inspect(core.snapshot().session,result.item)
func draw_after_spell() -> void:
	if not core.player_combat._drawn:
		key(KEY_X,true); await frames(1); key(KEY_X,false); await frames(2)
	check("normal ready returns actual bow",true,core.player_combat._drawn and core.player_combat.source().source.role == "bow")
func summoned_checks() -> void:
	var p: Dictionary = core.archery.policy().value
	var first := await create_arrows()
	var second := await create_arrows()
	if not first.ok or not second.ok: return
	var selected: Dictionary = core.items.ammunition.select(core.snapshot().session,"player",p)
	check("actual summoned units precede ordinary arrows",true,selected.units[0].state.summoned)
	check("shorter actual summoned lifetime wins stable selection",first.record.id,selected.units[0].id)
	var quest: Dictionary = first.record.duplicate(true); quest.state.quest = true
	check("ITEM filter excludes a quest unit even if summoned","ineligible",preload("res://scripts/item/ammunition.gd").eligibility(quest,p,int(core.calendar.query().timestamp)))
	var target: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	await isolated_geometry(target,2.0)
	await draw_after_spell()
	var target_before := ammunition(target)
	check("summoned shot releases through normal input",true,await fire_at_marker())
	check("summoned contact settles",true,advance_ms(100))
	check("actual summoned contact never recovers a unit",target_before,ammunition(target))
	await settle_bow()
	for i in 10:
		if not core.items._possessions.values().any(func(r): return r.kind == "ammo" and r.state.summoned): break
		if not advance_ms(500): return
	check("inventory expiry restores ordinary selection",false,core.items.ammunition.select(core.snapshot().session,"player",p).units[0].state.summoned)
	# Drop ordinary arrows through the real stock inventory producer before
	# testing last-unit expiry. No custody/quantity is edited by the fixture.
	var inventory: RefCounted = shell.inventory_view
	check("normal inventory opens for actual ordinary drop",true,inventory.open().ok)
	inventory.set_mode("remove"); await frames(2)
	var ordinary: Dictionary = core.items._possessions.values().filter(func(r): return r.kind == "ammo" and not r.state.summoned and r.custody.get("container") == inventory.context.inventory)[0]
	inventory.select(inventory._capture(ordinary,inventory.context))
	check("real ITEM/WORLD transfers ordinary units out",true,inventory._transfer(inventory.selection,int(ordinary.quantity),false).ok)
	inventory.close(); await frames(2)
	check("actual carried ammo can become empty",0,ammunition())
	var last := await create_arrows()
	if not last.ok: return
	await draw_after_spell()
	for i in 20:
		var clock: Dictionary = core.calendar.query()
		var remaining: int = int(last.record.state.expiry)-int(clock.timestamp)
		if remaining <= 120: break
		if not advance_ms(clampi((remaining-120)*1000000/int(clock.rate_units),1,1000)): return
	var fatigue: int = core.actors.vital_projection(core.snapshot().session,"player").current.fatigue
	var trained := practice("archery")
	await attack_edge(true); await attack_edge(false)
	check("still-present last temporary ammo admits a draw",true,not core.player_combat._active.is_empty())
	for i in 7:
		if not advance_ms(50): return
	check("expiry at release cancels instead of launching",0,core.archery._flights.size())
	check("loss during draw is not a refused start",false,shell.gameplay_hud.notices.announcement.get("key") == "combat.ammunition")
	check("no-ammo release starts captured cooldown",true,core.player_combat._cooling())
	check("no-ammo release adds no fatigue",fatigue,core.actors.vital_projection(core.snapshot().session,"player").current.fatigue)
	check("no-ammo release adds no practice",trained,practice("archery"))
	await settle_bow()
	var airborne := await create_arrows()
	if not airborne.ok: return
	await draw_after_spell()
	var aim: Dictionary = shell.view.ray_context(core.snapshot().session)
	controlled_world.fixed.poses[target].position = aim.origin+aim.direction*300
	check("independent temporary shot releases",true,await fire_at_marker())
	if core.archery._flights.is_empty(): return
	var id: String = core.archery._flights.keys()[0]
	for i in 5:
		if not advance_ms(500): return
	check("former inventory expiry cannot recall released arrow",true,core.archery._flights.has(id) and core.archery._flights[id].payload.state.summoned)
	check("all unused temporary carried units actually expired",0,ammunition())
	for i in 8:
		if core.archery._flights.is_empty(): break
		if not advance_ms(1000): return
	check("released summoned arrow uses its captured flight lifetime",{},core.archery._flights)
	check("expiry creates no recovery or world pickup",target_before,ammunition(target))
func native_arrow_validation() -> void:
	var rows: Dictionary = core.archery._flights.duplicate(true)
	for f: Dictionary in rows.values(): f.born = -1
	var codec = preload("res://scripts/save/native_vectors.gd")
	var p: Dictionary = codec.portable({"schema":"physical-arrows-native-v1","serial":core.archery._serial,"flights":rows},core.snapshot().session,core.actors.definitions.content_ticket())
	check("complete current arrow payload validates",true,core.archery.persistence.save_validate(p).ok)
	var id: String = p.flights.keys()[0]
	check("release source metadata matches actual captured condition",p.flights[id].captured.weapon.condition,p.flights[id].source.condition)
	var bad: Dictionary = p.duplicate(true); bad.serial = 0
	check("native rejects a cursor that could reuse airborne IDs",false,core.archery.persistence.save_validate(bad).ok)
	bad = p.duplicate(true); bad.flights[id].captured.actor.skills.erase("archery")
	check("native rejects missing captured offensive skill",false,core.archery.persistence.save_validate(bad).ok)
	bad = p.duplicate(true); bad.flights[id].payload.material = "missing-material"
	check("native uses real ITEM payload validation",false,core.archery.persistence.save_validate(bad).ok)
	bad = p.duplicate(true); bad.flights[id].remaining_ns = 0
	check("native rejects already expired airborne state",false,core.archery.persistence.save_validate(bad).ok)
	bad = p.duplicate(true); bad.flights[id].captured.definition.value.range = [999,999]
	check("native rejects substituted physical weapon definition",false,core.archery.persistence.save_validate(bad).ok)
	bad = p.duplicate(true); bad.flights[id].source.condition += 1
	check("native rejects mixed admission/release source facts",false,core.archery.persistence.save_validate(bad).ok)
func reverse_bow_reconciliation() -> Dictionary:
	# This is a second concrete arrangement, with real outstanding dagger
	# preparation, rather than a synthetic saved-equipment dictionary.
	key(KEY_B,true); await frames(2); key(KEY_B,false); await frames(2); shell.render()
	await inventory_button("mode-equip")
	var carried: Dictionary = core.items.utility._access("player").inventory
	var dagger: Dictionary = core.items._possessions.values().filter(func(r): return r.profile == "dfu-item-113" and r.custody.get("container") == carried)[0]
	var button: String = "item-carried-"+dagger.id.category+"-"+dagger.id.number
	if is_instance_valid(shell.inventory_view.buttons.get(button)): shell.inventory_view.buttons[button].grab_focus()
	await frames(1); await inventory_button("slot-right-hand"); await inventory_button("exit")
	var arrangement: Dictionary = core.items.equipment._actors.player
	check("left bow and right dagger coexist through stock ITEM equip",2,arrangement.items.size())
	var delay: int = core.player_combat._delay.right
	check("actual conflicting item has unfinished preparation",true,delay > 0)
	var slot := await save_named("Left bow with right dagger recovery")
	check("stock saves the conflicting hand arrangement",true,not slot.is_empty())
	if slot.is_empty(): return {}
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	await return_title()
	var controls: RefCounted = host.controller.controls
	controls.begin(); controls.set_response({"left_hand_bows":false})
	check("current authored two-hand option applies only at title",true,controls.apply().get("applied",false))
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(slot)
	check("reverse hand reconciliation restores a ready session",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.reverse_bow_failure = core._receipts.get(core.last_intent.id,{}); return {}
	var restored: Dictionary = core.items.inspect(core.snapshot().session,dagger.id)
	check("conflicting dagger keeps its exact possession identity",true,restored.ok and restored.record.id == dagger.id)
	check("conflicting dagger remains carried",carried,restored.record.custody.container)
	check("conflicting dagger is unequipped rather than lost",false,restored.record.state.equipped)
	check("bow moves into authored right-hand arrangement","right",core.player_combat._hand)
	check("displaced dagger keeps its remaining item recovery",delay,core.player_combat._displaced.get(core.items._id_key(dagger.id),0))
	return slot
func live_arrow_capture() -> void:
	if core.archery._flights.is_empty(): return
	var f: Dictionary = core.archery._flights.values()[0]
	var point: Vector3 = preload("res://scripts/combat/magic_contact_world.gd").point(f.position)
	var previous: Camera3D = shell.view_camera
	var observer := Camera3D.new(); observer.near = 0.02; observer.cull_mask = 1 << 19; observer.fov = 60; previous.get_parent().add_child(observer)
	observer.global_position = point+Vector3(1.2,0.2,0.2); observer.look_at(point); observer.make_current()
	await render_frames(3); await shot("live-arrow-observer")
	observer.free(); previous.make_current(); await render_frames(2)

extends "res://tests/m2_custody_cases.gd"
## Focused reusable population entry and independent native continuation course.
const Stronghold = preload("res://tests/ph_stronghold_cases.gd")
const Selection = preload("res://tests/ph_population_setting_cases.gd")
var population_outfit := ""
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-population-v1"; return r
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage in ["validation","validation-rule"]:
		var completed: Variant = await load("res://tests/ph_validation_cases.gd").new().run(self,fixture)
		check("reached requested validation boundary",true,completed)
		return finish_population()
	if stage.begins_with("nightblade") and not Stronghold.install(self): return finish_population()
	if stage == "stronghold":
		# Exercise the same stock sources with a second reproducible session.
		core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
			var material := PackedByteArray(); material.resize(32); material[0] = 1
			return preload("res://scripts/rule/seed_derivation.gd").validate_material(material)
	if not before_population_prepare(fixture): return finish_population()
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("complete production composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	host.set_physics_process(false) # Fixed eligible ticks; actual owners remain composed.
	if stage in ["inventory","writer","stronghold","nightblade","nightblade-spell","retry"]:
		if not await Selection.configure(self,stage != "inventory"): return finish_population()
	observations.transitions = []
	core.state_changed.connect(func(_old: Dictionary, current: Dictionary, reason: String): observations.transitions.append({"phase":current.phase,"reason":reason}))
	if stage in ["motion-writer","motion-reader"]:
		await motion_restore()
		return finish_population()
	if stage in ["reader","retrieve","loot-reader","loot-mod-reader","relevance-reader","flight-mod-reader","stairs-reader"]:
		await population_reader()
		return finish_population()
	before_population_entry()
	start_scenario(population_route(),population_outfit); await wait_entry(); await frames(3)
	check("ordinary PH entry readiness",expected_population_ready(),core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = {"core":core._receipts.get(core.last_intent.id,{}),"provider":core.provider.timings}
		population_failure_checks()
		return finish_population()
	if stage in ["rate-walk-60","rate-walk-50"]:
		var walked: Variant = await load("res://tests/ph_rate_walk_cases.gd").new().run(self)
		check("ordinary walking diagnostic completed",true,walked)
		await return_title()
		check("walking review retires population",0,core.enemies._residents.size())
		return finish_population()
	if stage == "writer":
		await equip_population_weapon("dfu-item-113")
		check("stock wield prepares real restored presentation",true,core.player_combat.presentation().get("visible",false))
	var hold: int = core.gates.acquire("population-observation",core.snapshot().session,["simulation","input"])
	check("performed player work settles before inspection capture",true,shell.ground.prepare_save_capture(core.snapshot().session).get("ok",false))
	var currency: Dictionary = preload("res://scripts/ui/inventory_currency.gd").snapshot(shell.inventory_view)
	check("ordinary population preserves actual starting purse",150,currency.get("quantity",-1))
	var inventory := []
	for b: Dictionary in shell.dungeon_assembly._committed.bindings.values():
		if b.record.get("type") == "flat" and b.record.get("texture",{}).get("archive") == 199 and b.record.texture.record in [15,16]:
			inventory.append({"identity":b.identity,"record":b.record,"transform":preload("res://scripts/save/native_vectors.gd").encode(b.transform),"definition":b.definition})
	var careers := {}
	for id: String in ["enemy-000","enemy-003","enemy-004","enemy-007","enemy-015","class-05","class-08","class-10","class-16"]:
		careers[id] = core.actors.definitions.query("actor.inputs","catalog",id)
	write(sandbox.path_join("effective-sources.json"),JSON.stringify({"sources":inventory,"careers":careers},"  "))
	observations.entry = core.provider.timings.duplicate(true)
	check_inventory(inventory)
	population_checks()
	if stage in ["inventory","writer","stronghold","nightblade","nightblade-spell"]: Stronghold.verify(self,inventory,careers)
	check("Enhanced Combat AI defaults On",true,core.sensing.enhanced)
	if stage == "writer":
		check("actual settings owner saves explicit AI Off",true,host.apply_npc_setting("npc/enhanced_combat_ai",false).ok)
		check("actual AI owner applies Off",false,core.sensing.enhanced)
	var original: Dictionary = core.world.population.state.duplicate(true)
	var rng: Dictionary = core.randomness.snapshot()
	var query_started := Time.get_ticks_usec()
	for i in 20:
		for actor: String in core.enemies._actors:
			core.enemies.projection(core.snapshot().session,core.enemies._actors[actor])
			core.enemies.visual_actor(core.snapshot().session,actor)
	observations.point_queries = {"calls":20*core.enemies._actors.size()*2,"usec":Time.get_ticks_usec()-query_started}
	check("inspection preserves assigned population",original,core.world.population.state)
	check("inspection consumes no source",rng,core.randomness.snapshot())
	check("ready session cannot authorize fresh population",false,core.world.population.begin(core.provider,core.ticket(),core.player_actor).ok)
	check("ordinary source rejects foreign construction",false,core.enemies.request(self,{"session":core.snapshot().session,"operation":"foreign-population","context":"dungeon-population","slot":original.sources.keys()[0],"archetype":"dungeon-rat","layout_ticket":shell.dungeon_assembly._committed.ticket}).ok)
	var held_state := population_snapshot()
	native_boundaries(held_state)
	if DisplayServer.get_name() != "headless": await population_previews()
	for owner: String in held_state: check("settled current "+owner,true,held_state[owner].get("ok",false) if held_state[owner] is Dictionary and held_state[owner].has("ok") else true)
	if stage == "writer":
		var identity: Dictionary = await save_named("PH population living")
		check("population save has identity",true,not identity.is_empty())
		write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"identity":identity,"state":population_snapshot(),"settings":{"enhanced":false,"alternate":true}}).get_string_from_utf8())
		var before_rejected: Dictionary = core.world.population.state.duplicate(true)
		await rejected_load_check(identity)
		check("rejected native preflight preserves every population fact",true,Equal.equal_input(before_rejected,core.world.population.state))
	else:
		observations.native = held_state
	core.gates.release(hold,"population-observation")
	if stage != "writer":
		if shell.windows.top().get("window") == "pause": select_control("Resume")
		var started_updates := Time.get_ticks_usec()
		await tick(8,0.05)
		observations.eight_updates_usec = Time.get_ticks_usec()-started_updates
		observations.live = {"tracks":core.sensing._tracks.size(),"motion":core.movement._states.size(),"combat":core.combat._states.size(),"roster":core.enemies.sensory_roster(core.snapshot().session).size(),"simulation":core.gates.simulation()}
		check("multiple roster updates preserve readiness",true,core.snapshot().ready)
		check("all live actors retain actual bodies",core.enemies._actors.size(),core.enemies.placement._bodies.size())
		check("all live actors receive sensing",core.enemies._actors.size(),core.sensing._profiles.size())
		var scheduled: Array = core.sensing.relevance.scheduled(core.snapshot().session,core._calendar_current)
		check("all scheduled actors receive combat cadence",true,scheduled.all(func(id: String): return core.combat._states.has(id)))
		check("sleeping actors retain NPC and CHAR identity",true,core.enemies._actors.keys().all(func(id: String): return core.actors._actors.has(id)))
		check("multiple updates leave no technical recovery",true,shell._attack_recovery_packet.is_empty() and shell._player_recovery_packet.is_empty() and core.gates.simulation())
		var warm: Dictionary = observations.update_compute.duplicate()
		await tick(24,0.05)
		observations.warm_updates = {"count":24,"total_usec":observations.update_compute.total_usec-warm.total_usec}
		if stage == "stronghold" or stage.begins_with("nightblade"): await Stronghold.combat_in_lane(self)
		else: await population_gameplay()
	if stage == "inventory": await Selection.change_during_visit(self)
	await return_title()
	check("retirement releases current NPCs",0,core.enemies._residents.size())
	check("retirement releases construction work",0,core.enemies._operations.size())
	check("retirement releases visit assignments",{},core.world.population.state)
	return finish_population()
## Isolate the actual CHAR/MOVE reconstruction join from unrelated cache
## equality checks. The full population reader retains all its comparisons.
func motion_restore() -> void:
	var path: String = sandbox.path_join("motion-expected.json")
	var expected := {}
	var hold := 0
	if stage == "motion-reader":
		hold = core.gates.acquire("motion-observation","",["simulation","input"])
		expected = Plain.new().decode(FileAccess.get_file_as_bytes(path)).get("value",{})
		check("independent writer present",true,expected.has("identity"))
		if not expected.has("identity"): return
		await load_slot(expected.identity)
	else:
		start_scenario(population_route(),population_outfit); await wait_entry(); await frames(3)
	check("actual motion entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	var context := {"session":core.snapshot().session,"actor":core.player_actor}
	if stage == "motion-writer":
		# Ordinary settled time initializes the required automap visit.
		await tick(2,1.0/60.0)
		hold = core.gates.acquire("motion-observation",context.session,["simulation","input"])
		var settled: bool = core.automap.current(context.session) and shell.ground.prepare_save_capture(context.session).ok
		check("map and player ready for capture",true,settled)
		if not settled: return
	var provider: RefCounted = shell.ground.traits_owner
	var facts := {"ground":provider.ground_traits(context),"air":provider.air_traits(context),"climb":provider.climbing_traits(context)}
	for key in facts:
		check("qualified "+key,true,facts[key].ok)
		if not facts[key].ok: return
		# A local revision is scoped to this particular binding.
		facts[key].erase("revision")
	observations.motion = facts
	var read: RefCounted = core.actors.runtime_read(context.session,context.actor)
	check("current CHAR preparation",false,read._movement_traits.is_empty())
	check("creature timers bound",true,shell.enemy_visuals.instances.values().any(func(i): return i.has("audio")))
	if stage == "motion-writer":
		var identity := await save_named("PH motion")
		check("motion save committed",false,identity.is_empty())
		if identity.is_empty(): return
		write(path,Bundle.json_bytes({"identity":identity,"facts":facts}).get_string_from_utf8())
	else:
		check("cold motion facts",true,Equal.equal_input(expected.facts,facts))
		check("no creature replay",true,shell.local_audio.voices.keys().all(func(id): return not id.begins_with("creature:")))
	core.gates.release(hold,"motion-observation")
	await return_title()
	check("released motion preparation",{},read._movement_traits)

func finish_population() -> Dictionary:
	shell.request_quit(); shell.render()
	if shell.quit_phase == "confirmation": select_control("Discard and Quit")
	return result()
func population_snapshot() -> Dictionary:
	var started := Time.get_ticks_usec()
	var value := custody_snapshot()
	observations.native_capture_usec = Time.get_ticks_usec()-started
	return value
func set_population_pool(target: String, pool: String, amount: int) -> Dictionary:
	var lab := preload("res://tests/magic_casting_cases.gd").Laboratory.new()
	lab.core = weakref(core)
	var bound: Dictionary = core._validate_vital_bindings([{"role":"controlled-population-setup","owner":"CHAR","lifetime":"session","ready":true,"provider":lab,"vital_intake":"casting-laboratory"}])
	if not bound.ok: return bound
	core._vital_bindings.merge(bound.bindings,true)
	var result: Dictionary = lab.set_pool(target,pool,amount)
	for id in bound.bindings: core._vital_bindings.erase(id)
	return result

func equip_population_weapon(profile: String, material := "steel") -> void:
	key(KEY_B,true); await tick(); key(KEY_B,false); await tick(); shell.render()
	var ui: RefCounted = shell.inventory_view
	check("stock inventory opens for population kit",true,ui.active())
	if not ui.active(): return
	ui.buttons["mode-equip"].pressed.emit(); shell.render()
	var entries: Array = core.items.collections._records(ui.context.inventory).filter(func(r: Dictionary): return r.profile == profile and r.material == material)
	check("ordinary kit provides selected weapon",1,entries.size())
	if entries.is_empty(): return
	var record: Dictionary = entries[0]
	ui.buttons["item-carried-"+record.id.category+"-"+record.id.number].grab_focus(); await frames(2)
	ui.buttons["slot-right-hand"].pressed.emit(); shell.render()
	check("stock equipment handler equips actual possession",true,core.items.inspect(core.snapshot().session,record.id).record.state.equipped)
	ui.buttons["exit"].pressed.emit(); shell.render(); await frames(2)
	if not core.player_combat._drawn: key(KEY_X,true); await tick(); key(KEY_X,false)
	for i in 120:
		await tick()
		var ready: Dictionary = core.player_combat.readiness()
		if ready.get("visible",false) and ready.preparation_ns.left == 0 and ready.preparation_ns.right == 0: break
	check("actual weapon preparation settles",true,core.player_combat.readiness().get("visible",false))
func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		if shell._focus_hold != 0: shell.focus_changed(true)
		var started := Time.get_ticks_usec()
		host._physics_process(delta)
		var elapsed := Time.get_ticks_usec()-started
		var cost: Dictionary = observations.get("update_compute",{"count":0,"total_usec":0,"maximum_usec":0})
		cost.count += 1; cost.total_usec += elapsed; cost.maximum_usec = maxi(cost.maximum_usec,elapsed)
		observations.update_compute = cost
		observations.update_phases = shell.update_costs.duplicate()
		var phases: Dictionary = observations.get("update_phase_totals",{})
		for phase: String in shell.update_costs: phases[phase] = int(phases.get(phase,0))+int(shell.update_costs[phase])
		observations.update_phase_totals = phases
		await host.get_tree().physics_frame
func before_population_prepare(_fixture: Dictionary) -> bool: return true
func enabled_population_count() -> int:
	return shell.dungeon_assembly._committed.population.values().filter(func(s: Dictionary): return s.declaration.enabled and s.declaration.selection.kind != "excluded").size()
func before_population_entry() -> void: pass
func population_route() -> String: return ""
func expected_population_ready() -> bool: return true
func population_failure_checks() -> void: pass
func population_gameplay() -> void: pass
func check_inventory(inventory: Array) -> void:
	check("effective fixed inventory",25,inventory.filter(func(r: Dictionary): return r.record.texture.record == 16).size())
	check("effective random inventory",17,inventory.filter(func(r: Dictionary): return r.record.texture.record == 15).size())

func native_boundaries(snapshot: Dictionary) -> void:
	var p := {}
	for name: String in ["character","world","movement","item","rules","npc","corpse","interaction"]:
		p["base/"+name] = snapshot["actor" if name == "character" else name].get("payload",{}).duplicate(true)
	if p["base/npc"].is_empty(): return
	var npc: Dictionary = p["base/npc"]
	var world: Dictionary = p["base/world"]
	check("all native NPC associations valid",true,core.enemies.persistence.save_validate_links(p).ok)
	check("all visit/NPC links valid",true,core.world.population.validate_links(world,npc).ok)
	if stage in ["inventory","writer","stronghold"]:
		var altered := world.duplicate(true)
		for source: Dictionary in altered.population.sources.values():
			if source.identity.role != "random-enemy": continue
			source.archetype = "dungeon-rat" if source.archetype != "dungeon-rat" else "dungeon-rogue"
			break
		check("eligible replacement still conflicts with assigned NPC",false,core.world.population.validate_links(altered,npc).ok)
	var actors: Array = npc.actors.keys(); actors.reverse()
	var reversed := npc.duplicate(true); reversed.actors = {}; reversed.records = {}
	for actor: String in actors:
		var operation: String = npc.actors[actor]; reversed.actors[actor] = operation; reversed.records[operation] = npc.records[operation]
	check("native registration order independent",true,core.enemies.persistence.save_validate(reversed).ok and core.world.population.validate_links(world,reversed).ok)
	var last: String = actors[0]; var operation: String = npc.actors[last]
	var missing := npc.duplicate(true); missing.actors.erase(last); missing.records.erase(operation)
	check("omitted later source actor rejects",false,core.world.population.validate_links(world,missing).ok)
	var misbound := npc.duplicate(true); misbound.records[operation].request.slot = npc.records[npc.actors[actors[1]]].request.slot
	check("misbound later actor rejects",false,core.world.population.validate_links(world,misbound).ok)
	var extra := npc.duplicate(true); extra.actors["enemy-9999"] = operation
	check("extra source association rejects",false,core.world.population.validate_links(world,extra).ok)
	var changed: Dictionary = world.population.duplicate(true); changed.sources.erase(changed.sources.keys()[-1])
	check("omitted source disposition rejects",false,core.world.population.validate(changed,world).ok)
	changed = world.population.duplicate(true); changed.context.level += 1
	var wrong_level := world.duplicate(true); wrong_level.population = changed
	check("captured level cannot be relabeled",false,core.world.population.validate_links(wrong_level,npc).ok)
	var bodies: Array = p["base/movement"].get("npcs",{}).keys()
	if not bodies.is_empty():
		var bad := p.duplicate(true); bad["base/movement"].npcs.erase(bodies[-1])
		check("missing later living body rejects",false,shell.placement.persistence.save_validate_links(bad).ok)
		bad = p.duplicate(true); bad["base/movement"].npcs[bodies[-1]].body.radius += 0.01
		check("wrong body shape association rejects",false,shell.placement.persistence.save_validate_links(bad).ok)
	var deaths: Array = npc.defeated.keys()
	if not deaths.is_empty():
		var bad := p.duplicate(true); bad["base/npc"].defeated.erase(deaths[-1])
		check("missing actual death association rejects",false,core.enemies.persistence.save_validate_links(bad).ok)
		bad = p.duplicate(true); bad["base/corpse"].deaths[deaths[-1]].container = {"category":"container","number":"999999"}
		check("wrong actual corpse custody rejects",false,core.corpses.persistence.save_validate_links(bad).ok)
	var equipped: Array = npc.records.values().filter(func(s: Dictionary): return s.loadout.equipment_layout != "none")
	if equipped.size() >= 2:
		var bad := p.duplicate(true); var first: Dictionary = equipped[0]; var second: Dictionary = equipped[1]
		bad["base/npc"].records[first.request.operation].inventory = second.inventory
		check("wrong NPC custody association rejects",false,core.enemies.persistence.save_validate_links(bad).ok)
		bad = p.duplicate(true); bad["base/item"].native.equipment.actors[first.actor].inventory = second.inventory
		check("wrong actual equipped inventory rejects",false,core.enemies.persistence.save_validate_links(bad).ok)
	var before: Dictionary = core.world.population.state.duplicate(true)
	check("read-only native probes preserve outgoing visit",true,Equal.equal_input(before,core.world.population.state))

func population_previews() -> void:
	check("source art preview has no save-picker cover",true,shell.save_picker == null or not shell.save_picker.active())
	# Read-only inspection cameras. Actual bodies/feet remain MOVE-owned. This
	# proves presentation, not player traversal to these source points.
	var camera := Camera3D.new(); shell.view.camera.get_parent().add_child(camera)
	var viewport: Viewport = host.get_viewport()
	var binding := preload("res://scripts/av/view_camera.gd")
	var previous: Dictionary = viewport.get_meta(binding.KEY,{}).duplicate()
	binding.bind(viewport,camera,camera)
	var light := OmniLight3D.new(); light.light_energy = 1.5; light.omni_range = 8; camera.add_child(light)
	var selected := {}; var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	for source: Dictionary in core.world.population.state.sources.values():
		if source.status != "assigned": continue
		var key: String = source.archetype if source.identity.placement == "placement-00001" else "border-"+source.identity.placement
		var named: bool = source.archetype in ["dungeon-rogue","dungeon-grizzly-bear","dungeon-nightblade","dungeon-warrior"]
		if selected.has(key) and (not named or selected.has(source.archetype)): continue
		if selected.has(key): key = source.archetype
		var pose: Dictionary = core.enemies.placement.sensory_pose(core.snapshot().session,source.actor,core.world._ticket)
		var visible := false
		for offset: Vector3 in [Vector3(2,0.4,0),Vector3(-2,0.4,0),Vector3(0,0.4,2),Vector3(0,0.4,-2),Vector3(1,0.4,1)]:
			var ray := PhysicsRayQueryParameters3D.create(pose.position+offset,pose.position,1,[pose.rid])
			if not space.intersect_ray(ray).is_empty(): continue
			camera.global_position = pose.position+offset; camera.look_at(pose.position); camera.make_current(); visible = true; break
		if not visible: continue
		selected[key] = true
		await frames(3); await RenderingServer.frame_post_draw
		var pixels := viewport.get_texture().get_image()
		check("rendered actual body and art "+key,false,pixels.is_empty())
		pixels.save_png(sandbox.path_join("population-"+key+".png"))
		if named and not selected.has(source.archetype):
			selected[source.archetype] = true
			pixels.save_png(sandbox.path_join("population-"+source.archetype+".png"))
	if stage in ["inventory","writer","stronghold","nightblade","nightblade-spell"]:
		var names := ["dungeon-rogue","dungeon-grizzly-bear"]
		if stage != "inventory": names.append("dungeon-nightblade")
		if stage in ["writer","stronghold"]: names.append("dungeon-warrior")
		for name: String in names:
			check("source art in actual room "+name,true,selected.has(name))
	for kind in ["dungeon-rat","dungeon-bat","dungeon-orc","dungeon-skeleton","dungeon-thief","border-placement-00002","border-placement-00003","border-placement-00004","border-placement-00005"]: check("source preview available "+kind,true,selected.has(kind))
	shell.view.camera.make_current(); camera.free()
	if previous.is_empty(): viewport.remove_meta(binding.KEY)
	else: viewport.set_meta(binding.KEY,previous)
func population_checks() -> void:
	var p: Dictionary = core.world.population.state
	var declarations: Array = shell.dungeon_assembly._committed.population.values().map(func(s: Dictionary): return s.declaration)
	var enabled: Array = declarations.filter(func(s: Dictionary): return s.enabled and s.selection.kind != "excluded")
	check("all source dispositions",42,p.sources.size())
	check("capability exclusions",declarations.filter(func(s: Dictionary): return s.enabled and s.selection.kind == "excluded").size(),p.sources.values().filter(func(r: Dictionary): return r.status == "excluded").size())
	check("all enabled sources assigned",enabled.size(),p.sources.values().filter(func(r: Dictionary): return r.status == "assigned").size())
	check("no silently unfilled required source",0,p.sources.values().filter(func(r: Dictionary): return r.status in ["absent","disabled"]).size())
	check("actual live roster",enabled.size(),core.enemies._actors.size())
	check("current CHAR player plus roster",enabled.size()+1,core.actors._actors.size())
	check("completed NPC work released",{},core.enemies._operations)
	check("completed MOVE placements released",{},core.enemies.placement._receipts)
	var fixed := 0; var random := 0; var opening := 0; var by_type := {}
	for r: Dictionary in p.sources.values():
		if r.status != "assigned": continue
		if r.identity.role == "fixed-enemy": fixed += 1
		else: random += 1
		by_type[r.archetype] = by_type.get(r.archetype,0)+1
		if r.identity.record == "record-00216" and r.identity.placement == "placement-00001": opening += 1
		var resident: Dictionary = core.enemies._residents[core.enemies._actors[r.actor]]
		if not observations.get("qualified_types",{}).has(r.archetype):
			if not observations.has("qualified_types"): observations.qualified_types = {}
			var model: Dictionary = core.physical.definition(resident.archetype.physical,"model")
			var defense: Dictionary = core.actors.protection.projection(core.snapshot().session,r.actor)
			check("actual physical model available "+r.archetype,true,model.ok)
			check("actual owner defense available "+r.archetype,true,defense.ok)
			observations.qualified_types[r.archetype] = {"level":resident.assignment.level,"health":resident.assignment.health,"attributes":core.actors._actors[r.actor].record.attributes,"skills":core.actors._actors[r.actor].record.skills,"body":resident.body,"model":model,"defense":defense}
		check("unique source link "+r.id,r.id,resident.request.slot)
		check("source type reaches CHAR "+r.id,r.archetype,core.actors._actors[r.actor].record.career)
		check("assigned health has no roll tree "+r.id,["schema","total"],resident.assignment.health.keys())
		check("CHAR construction input released "+r.id,false,core.actors._enemy_candidates[r.actor].has("input"))
		if stage in ["writer","types"] and not core.enemies._defeated.has(r.actor):
			var scope: String = core.snapshot().session
			var protection: Dictionary = core.actors.protection.projection(scope,r.actor)
			var limit: int = int(resident.archetype.base_armor)*5
			check("native armor ceiling includes initially equipped sources "+r.id,true,protection.ok and protection.policy.get("enemy_ceiling") == limit and protection.values.values().max() <= limit)
			check("no outfit roll work on resident "+r.id,false,resident.has("outfit"))
			var book: Dictionary = core.enemies.spell_assignment(scope,r.actor)
			if r.archetype not in ["dungeon-orc-shaman","dungeon-imp","dungeon-nightblade"]: check("real noncaster "+r.id,[],book.spells)
		if r.archetype in ["dungeon-orc","dungeon-thief","dungeon-archer","dungeon-rogue","dungeon-nightblade","dungeon-warrior","dungeon-orc-shaman"] and not core.enemies._defeated.has(r.actor):
			var sources: Dictionary = core.items.equipment.attack_sources(core.snapshot().session,r.actor)
			check("armed type has actual equipped source "+r.id,true,sources.ok and sources.sources.any(func(x): return x.kind == "weapon"))
		if not core.enemies._defeated.has(r.actor): check("actual recognized art "+r.id,true,shell.enemy_visuals.instances.has(r.actor))
	check("enabled fixed source count",enabled.filter(func(s: Dictionary): return s.role == "fixed-enemy").size(),fixed)
	check("baseline random source count",17,random)
	check("no duplicate obsolete opening rat",0,opening)
	check("eight treasure sources remain",8,core.world.treasure.records.size())
	check("all ordinary doors retain owner",58,shell.dungeon_assembly.mechanism_owner().ordinary_keys().size())
	observations.population = {"by_type":by_type,"assignments":p.duplicate(true)}
static func fixed_weapon(profile := "dfu-item-118", equipped := false) -> Dictionary:
	return {"id":"weapon","mode":"fixed","profile":profile,"parameters":{"category":"weapon","material":"iron","body":"male-human","style":"0","quantity":1},"equipped":equipped,"required":true}

func population_reader() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
	var expected: Dictionary = decoded.get("value",{})
	check("cold writer expectation available",true,not expected.is_empty())
	if expected.is_empty(): return
	if stage == "reader" and expected.get("settings",{}).get("alternate",false):
		if not await Selection.reverse_for_reader(self): return
	var hold: int = core.gates.acquire("population-cold-observation","",["simulation","input"])
	var signals_seen := [0,0,0]
	core.enemies.actor_available.connect(func(_f): signals_seen[0] += 1)
	core.enemies.encounter_activated.connect(func(_f): signals_seen[1] += 1)
	core.enemies.actor_defeated.connect(func(_f): signals_seen[2] += 1)
	check("fresh process respects saved AI preference",expected.get("settings",{}).get("enhanced",true),core.sensing.enhanced)
	for branch: Dictionary in expected.get("branches",[expected]):
		await load_slot(branch.identity)
		check("cold population restore ready",true,core.snapshot().ready)
		if not core.snapshot().ready:
			observations.restore_failure = {"core":core._receipts,"transitions":observations.transitions}; return
		if branch.has("open_door"):
			var owner: Node = shell.dungeon_assembly.mechanism_owner()
			var door: Dictionary = owner._states[branch.open_door]
			var centre: Vector3 = door.node.get_parent().global_transform*door.base*door.centre
			var opening: Dictionary = owner.npc_opening(core.snapshot().session,core.world._ticket,centre)
			check("cold open frame rebuilt "+branch.label,true,door.open and not opening.is_empty() and opening.frame.origin.is_equal_approx(centre))
		if stage == "reader":
			Stronghold.verify_media(self,"fire")
			if core.world.population.state.sources.values().any(func(s): return s.archetype == "dungeon-nightblade"):
				Stronghold.verify_media(self,"cold")
			check("loading assignments draws no new population",0,core.randomness.snapshot().sources["npc-population"].logical_count)
		var actual := population_snapshot()
		write(sandbox.path_join("population-restored.json"),Bundle.json_bytes(actual).get_string_from_utf8())
		observations.native_failures = {}
		for owner: String in branch.state:
			check("cold exact current "+owner,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(branch.state[owner],actual[owner]))
			if not Equal.equal_input(branch.state[owner],actual[owner]): observations["mismatch-"+owner] = first_difference(branch.state[owner],actual[owner])
			if actual[owner] is Dictionary and actual[owner].get("ok",true) == false: observations.native_failures[owner] = actual[owner]
		population_checks()
		if DisplayServer.get_name() != "headless": await population_corpse_previews(branch.get("label","living"))
	check("native load emits no availability/activation/death replay",[0,0,0],signals_seen)
	var last: Dictionary = expected.get("branches",[expected])[-1]
	var injected := [false]
	var obstruction := func(_ticket: Dictionary):
		if injected[0]: return
		injected[0] = true
		var body := StaticBody3D.new(); var collider := CollisionShape3D.new(); var box := BoxShape3D.new()
		box.size = Vector3(4,4,4); collider.shape = box; body.add_child(collider)
		shell.dungeon_assembly._live.add_child(body)
		var position: Array = last.state.movement.payload.player.position
		body.global_position = Vector3(position[0],position[1],position[2])
	shell.dungeon_assembly.geometry_committed.connect(obstruction)
	await load_slot(last.identity)
	shell.dungeon_assembly.geometry_committed.disconnect(obstruction)
	check("post-replacement failure reaches actual collision",true,injected[0])
	check("post-replacement failure stays covered",false,core.snapshot().ready)
	check("post-replacement failure releases NPC work",{},core.enemies._operations)
	check("post-replacement failure releases visit population",{},core.world.population.state)
	check("post-replacement failure has actual menu recovery",true,core.recover_menu()); shell.render()
	await load_slot(last.identity)
	check("same native state recovers after obstruction retirement",true,core.snapshot().ready)
	core.gates.release(hold,"population-cold-observation")
	await return_title()

func population_corpse_previews(label: String) -> void:
	if core.corpses._deaths.is_empty(): return
	# Ready native owners can still have the load picker covering the world.
	# Close it through its normal UI before qualifying the restored presentation.
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume")
	shell.render(); await frames(3)
	check("native remains preview has no save-picker cover "+label,true,shell.save_picker == null or not shell.save_picker.active())
	# Inspection cameras show actual restored remains at their MOVE support. They
	# do not move the player or establish traversal between these points.
	var camera := Camera3D.new(); shell.view.camera.get_parent().add_child(camera)
	var light := OmniLight3D.new(); light.omni_range = 5; light.light_energy = 1.5; camera.add_child(light)
	var viewport: Viewport = host.get_viewport()
	var binding := preload("res://scripts/av/view_camera.gd")
	var previous: Dictionary = viewport.get_meta(binding.KEY,{}).duplicate()
	binding.bind(viewport,camera,camera)
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	for actor: String in core.corpses._deaths:
		var corpse: Dictionary = core.corpses.projection(core.snapshot().session,actor)
		var point := Vector3(corpse.placement.position[0],corpse.placement.position[1]+0.03,corpse.placement.position[2])
		var visible := false
		for offset: Vector3 in [Vector3(1,0.65,0),Vector3(-1,0.65,0),Vector3(0,0.65,1),Vector3(0,0.65,-1)]:
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(point+offset,point,1)).is_empty(): continue
			camera.global_position = point+offset; camera.look_at(point); camera.make_current(); visible = true; break
		check("restored corpse inspection view "+label+" "+actor,true,visible)
		if visible:
			await frames(3); await RenderingServer.frame_post_draw
			var pixels := viewport.get_texture().get_image()
			check("restored corpse rendered "+label+" "+actor,false,pixels.is_empty())
			pixels.save_png(sandbox.path_join("native-corpse-"+label+"-"+actor+".png"))
	shell.view.camera.make_current(); camera.free()
	if previous.is_empty(): viewport.remove_meta(binding.KEY)
	else: viewport.set_meta(binding.KEY,previous)

func first_difference(a: Variant, b: Variant, path := "") -> Dictionary:
	if typeof(a) != typeof(b) and not ((a is int or a is float) and (b is int or b is float)): return {"path":path,"types":[typeof(a),typeof(b)],"a":str(a).left(150),"b":str(b).left(150)}
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size(): return {"path":path,"a":a.keys(),"b":b.keys()}
		for key in a:
			if not b.has(key): return {"path":path,"missing":key}
			if not Equal.equal_input(a[key],b[key]): return first_difference(a[key],b[key],path+"/"+str(key))
	elif a is Array and b is Array:
		if a.size() != b.size(): return {"path":path,"sizes":[a.size(),b.size()]}
		for i in a.size():
			if not Equal.equal_input(a[i],b[i]): return first_difference(a[i],b[i],path+"/"+str(i))
	return {"path":path,"types":[typeof(a),typeof(b)],"a":str(a),"b":str(b)}

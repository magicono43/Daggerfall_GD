extends "res://tests/ph_gold_stock_cases.gd"
## Focused real-source course. Additional review routes share these owner helpers.
const PLAYER_WRITERS := {"armor-writer":"armor","clothing-writer":"clothing","weapon-writer":"weapon"}
const Outfit = preload("res://tests/dungeon_treasure_outfit.gd")
const Direct = preload("res://tests/dungeon_treasure_equip.gd")
const Alchemy = preload("res://tests/dungeon_treasure_alchemy.gd")

func result() -> Dictionary:
	var value := super.result(); value.fixture = "dungeon-treasure-v1"; return value
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage; classic_root = fixture.classic_source
	if stage.begins_with("outfit") and stage != "outfit-reader": Outfit.install(self)
	if stage.begins_with("direct-") and not stage.ends_with("-reader"): Direct.install(self)
	if stage in ["alchemy","alchemy-writer"]: Alchemy.install(self)
	if stage in PLAYER_WRITERS or stage.begins_with("katana") or stage in ["mod-writer","empty","gold-only","pending","bounded","authored","retry","optional","blocked"]: preload("res://tests/dungeon_treasure_mods.gd").install(self,stage)
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var started := Time.get_ticks_usec()
	host.controller.select_folder(classic_root)
	observations.prepare_usec = Time.get_ticks_usec()-started
	if stage == "alchemy" and not Alchemy.recover(self): return result()
	if stage == "direct-loose" and not Direct.repair(self): return result()
	check("Treasure full composition publishes",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false): observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	if stage.ends_with("reader"):
		await treasure_reader()
		return finish_course()
	start_scenario("" if stage == "entry" else "survey-lock")
	await wait_entry(); await frames(3)
	if stage == "blocked":
		check("Treasure required blocked placement rejects",false,core.snapshot().ready)
		check("Treasure blocked source reports actual MOVE boundary","ground_drop_rejected",core.provider.timings.get("initialization_failure",{}).get("kind"))
		check("Treasure blocked source never relocates or publishes partial entry",true,core.world.treasure.records.is_empty() and core.items._possessions.is_empty())
		return result()
	if stage in ["pending","bounded"]:
		check("Treasure selected unsupported provider blocks entry",false,core.snapshot().ready)
		var failure: Dictionary = core.provider.timings.get("initialization_failure",{})
		check("Treasure reports actual selected provider failure","required_loot_provider" if stage == "pending" else "loot_work_bound",failure.get("kind"))
		check("Treasure failure retains complete recovery without shortened publication",true,failure.get("recovery") == "retained-loot-v1" and not failure.get("published",true))
		check("Treasure failed entry cleans its incomplete scope",true,core.items._possessions.is_empty() and core.world.treasure.records.is_empty())
		return result()
	check("Treasure ordinary entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = core._receipts; observations.initialization = core.provider.timings; return result()
	if stage in ["alchemy","alchemy-writer"]:
		await Alchemy.run(self)
		return finish_course()
	if stage.begins_with("katana"):
		await check_katana()
		return finish_course()
	if stage.begins_with("outfit"):
		await Outfit.run(self)
		return finish_course()
	if stage.begins_with("direct-"):
		await Direct.run(self)
		return finish_course()
	var records: Dictionary = core.world.treasure.records
	var count: int = 7 if stage == "mod-writer" else 9 if stage == "authored" else 8
	check("Treasure effective source facts",count,records.size())
	var nonempty: int = records.values().filter(func(r: Dictionary): return r.status == "assigned" and not core.items.collections._records(r.container).is_empty()).size()
	check("Treasure actual visible nonempty targets",nonempty,records.keys().filter(func(id): return shell.interaction_targets.instances.has(id)).size())
	check("Treasure no completed processing retained",true,core.items.loot._states.is_empty() and core.items.loot._source_keys.is_empty() and core.world.treasure._work.is_empty())
	observations.sources = records.duplicate(true)
	observations.entry_timings = core.provider.timings.duplicate(true)
	await source_checks()
	if stage in PLAYER_WRITERS or stage == "retry":
		var player: Dictionary = core.actors.appearance_projection(core.snapshot().session,core.player_actor)
		check("Actual Explorer identity",["breton","female"],[player.race,player.gender])
		var archives := {"weapon":233,"armor":247,"clothing":237}
		var kinds: Array = archives.keys() if stage == "retry" else [PLAYER_WRITERS[stage]]
		for r: Dictionary in records.values():
			var items: Array = core.items.collections._records(r.container)
			check("Source body unchanged "+r.identity.record,"male-human",r.body)
			check("Only planned equipment "+r.identity.record,true,items.all(func(item):
				return item.kind in kinds or item.kind == "money" or (stage == "retry" and item.kind == "ammo")))
			if stage == "retry":
				var ammo := items.filter(func(item): return item.kind == "ammo")
				check("Fixed ammo independent of player and source "+r.identity.record,[["male-elf",207,16]],
					ammo.map(func(item): return [item.body,item.visual.archive,item.visual.record]))
			for kind: String in kinds:
				var drops := items.filter(func(item): return item.kind == kind)
				check("Player "+kind+" on "+r.identity.record,[["female-human",archives[kind]]],
					drops.map(func(item): return [item.body,item.visual.archive]))
	if stage == "mod-writer":
		check("Treasure runtime publication remains locked","locked",core.items.definitions.preparation_gate().get("kind"))
		for r: Dictionary in records.values():
			var contents: Array = core.items.collections._records(r.container)
			check("Treasure installed finite ordinary categories "+r.identity.record,["ammo","armor","clothing","money","weapon"],sorted_kinds(contents))
			if coin_entries(r.container).size() != 1: return result()
			check("Treasure loose table at fixed level "+r.identity.record,[2,34],[r.level,coin_entries(r.container)[0].quantity])
			check("Treasure installed body and ammunition quantity "+r.identity.record,true,contents.all(func(item):
				return item.kind == "money" or (item.body == "male-elf" and item.quantity == (7 if item.kind == "ammo" else 1))))
			check("Treasure loose appearance reaches real source "+r.identity.record,"dropped-loot-216-37",r.appearance)
		check("Treasure loose winner attribution","@loose",core.items.definitions.query("item.loot","catalog","review-ordinary-table").record.fields.gold.provider)
	if stage in ["empty","gold-only"]:
		for r: Dictionary in records.values():
			check("Treasure actual "+stage+" contents "+r.identity.record,[] if stage == "empty" else ["money"],sorted_kinds(core.items.collections._records(r.container)))
			var key: String = r.id+":"+r.id+":"+r.id+":visit-"+preload("res://scripts/data/variant_resolution.gd").digest(r.visit)
			check("Treasure assigned "+stage+" fact "+r.identity.record,stage == "empty",core.items.loot._assigned[key].empty)
		var r := focus_record()
		key(KEY_S,true); await frames(16); key(KEY_S,false); await frames(3)
		if stage == "empty":
			check("Treasure initially empty source has no visible target",false,shell.interaction_targets.instances.has(r.id))
		elif await open_target(Vector3(r.placement[0],r.placement[1]+0.12,r.placement[2])):
			check("Treasure "+stage+" opens actual remote",r.container,shell.inventory_view.context.remote.inventory)
			await close_inventory_gold()
		var branch_value := await treasure_branch(stage)
		write(sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":{stage:branch_value}}).get_string_from_utf8())
	if stage == "authored":
		var repeated: Array = records.values().filter(func(r): return r.identity.record == "record-00218")
		check("Treasure repeated block sources stay distinct",true,repeated.size() == 2 and repeated[0].id != repeated[1].id and repeated[0].container != repeated[1].container)
		check("Treasure native placement transform applied",true,repeated.any(func(r): return r.identity.placement == "repeat-native" and absf(r.placement[0]-158.4) < 0.001 and absf(r.placement[2]+11.2) < 0.001))
		var branch_value := await treasure_branch("authored")
		write(sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":{"authored":branch_value}}).get_string_from_utf8())
	if stage == "optional":
		check("Treasure optional blocked source remains absent",1,records.values().filter(func(r): return r.status == "absent").size())
		check("Treasure absent source has no ITEM requester",7,core.world.treasure.contexts().size())
		var branch_value := await treasure_branch("optional")
		write(sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":{"optional":branch_value}}).get_string_from_utf8())
	if DisplayServer.get_name() != "headless" and stage == "entry": await source_previews()
	if stage in PLAYER_WRITERS or stage in ["writer","mod-writer"]: await treasure_gameplay()
	return finish_course()

func source_previews() -> void:
	# Diagnostic inspection cameras only. These captures make no route-traversal
	# or physical player-placement claim; Grab is checked with the actual player.
	var hold: int = core.gates.acquire("treasure-source-preview",core.snapshot().session,["simulation","input"])
	var camera := Camera3D.new(); shell.view.camera.get_parent().add_child(camera)
	var viewport: Viewport = host.get_viewport()
	var previous_camera: Dictionary = viewport.get_meta(preload("res://scripts/av/view_camera.gd").KEY,{}).duplicate()
	preload("res://scripts/av/view_camera.gd").bind(viewport,camera,camera)
	var light := OmniLight3D.new(); light.light_energy = 1.5; light.omni_range = 8; camera.add_child(light)
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	for r: Dictionary in core.world.treasure.records.values():
		if r.status == "absent":
			check("Treasure absent source exposes no target "+r.identity.record,false,shell.interaction_targets.instances.has(r.id))
			continue
		var area: Area3D = shell.interaction_targets.instances[r.id]
		var p: Vector3 = area.global_position
		var visible := false
		for offset: Vector3 in [Vector3(1,1,1),Vector3(-1,1,1),Vector3(1,1,-1),Vector3(-1,1,-1),Vector3(0,1.4,0.3)]:
			var query := PhysicsRayQueryParameters3D.create(p+offset,p,1,[shell.placement._actor.get_rid()])
			if not space.intersect_ray(query).is_empty(): continue
			var target_query := PhysicsRayQueryParameters3D.create(query.from,query.to,core.interactions.TARGET_LAYER)
			target_query.collide_with_areas = true; target_query.collide_with_bodies = false
			var hit: Dictionary = space.intersect_ray(target_query)
			if hit.get("collider") != area: continue
			camera.global_position = p+offset; camera.look_at(p); camera.make_current(); visible = true; break
		check("Treasure source preview has unobstructed actual sight "+r.identity.record,true,visible)
		await frames(3); await stock_capture("treasure-preview-"+r.identity.record)
	shell.view.camera.make_current(); camera.free()
	if previous_camera.is_empty(): viewport.remove_meta(preload("res://scripts/av/view_camera.gd").KEY)
	else: viewport.set_meta(preload("res://scripts/av/view_camera.gd").KEY,previous_camera)
	core.gates.release(hold,"treasure-source-preview")

func source_checks() -> void:
	var a: Node = shell.dungeon_assembly
	var ticket: Dictionary = core.world._ticket
	var input: Dictionary = a.layouts.location_inputs(a.registry,core.world._state.layout)
	var expected: Array = input.data.treasure.filter(func(s: Dictionary): return s.enabled).map(func(s: Dictionary): return s.placement+"/"+s.record)
	var actual: Array = core.world.treasure.records.values().map(func(r: Dictionary): return r.identity.placement+"/"+r.identity.record)
	expected.sort(); actual.sort(); check("Treasure effective placed source inventory",expected,actual)
	if stage in ["entry","writer"]:
		var markers := ["00007","00105","00119","00215","00218","00228","00229","00294"]
		check("Treasure pinned archive 199/19 placements",markers.map(func(id): return "placement-00001/record-"+id),actual)
		var context: Dictionary = core.actors.enemy_generation_context(core.snapshot().session,core.player_actor)
		var matrix: Dictionary = core.items.loot.definition("dfu-n","table").record.value
		var profile: Dictionary = core.items.loot.definition("ph-ordinary-treasure","profile").record.value
		var subset: Dictionary = core.items.loot.definition(profile.table,"table").record.value
		check("Treasure N inclusive coin interval and supported chances",[matrix.gold,matrix.chances.WP,matrix.chances.AM,matrix.chances.CL,[]],[subset.gold,subset.chances.WP,subset.chances.AM,subset.chances.CL,profile.stages])
		check("Treasure stock assignment captured actual player level",true,context.ok and core.world.treasure.records.values().all(func(r):
			return r.profile == "ph-ordinary-treasure" and r.level_mode == "player" and r.level == context.level and r.body == "male-human"))
	var rng: Dictionary = core.randomness.snapshot()
	for r: Dictionary in core.world.treasure.records.values():
		if r.status == "absent":
			check("Treasure absent source exposes no target "+r.identity.record,false,shell.interaction_targets.instances.has(r.id))
			continue
		var source: Dictionary = a.treasure_source(ticket,r.id).source
		var supported: Dictionary = shell.placement.prepare_dungeon_treasure(core.world,core.snapshot().session,ticket,source)
		check("Treasure actual support "+r.identity.record,true,supported.ok)
		check("Treasure exact authored horizontal pose "+r.identity.record,true,absf(r.placement[0]-source.position.x) < 0.001 and absf(r.placement[2]-source.position.z) < 0.001)
		if not core.items.collections._records(r.container).is_empty():
			var t: Dictionary = core.interactions._containers[r.id]
			check("Treasure real WORLD access "+r.identity.record,true,core.world.interaction_access({"session":core.snapshot().session,"actor":core.player_actor,"target":t}).ok)
		else:
			check("Treasure empty assignment has no target "+r.identity.record,false,core.interactions._containers.has(r.id))
		var forged := {"session":core.snapshot().session,"context":r.id,"request":"forged-visit","source":r.id,"generation":"different-string","profile":r.profile,"level_mode":r.level_mode,"level":r.level,"body":r.body,"destination":r.container}
		check("Treasure caller string cannot authorize visit "+r.identity.record,false,core.items.loot.assign(core.world,forged).ok)
		check("Treasure no post-assignment construction grant "+r.identity.record,[],core.world.treasure.context(r.id,r.profile).pool)
	check("Treasure inspections do not draw",rng,core.randomness.snapshot())
	check("Treasure obsolete completion rejects",false,core.world.loot_complete({"session":core.snapshot().session,"context":"obsolete"}).ok)
	var serial: int = a._serial
	var started := Time.get_ticks_usec()
	for i in 1000:
		for id: String in core.world.treasure.records: a.treasure_source(ticket,id)
	observations.source_point_queries_usec = Time.get_ticks_usec()-started
	observations.source_point_queries = 1000*core.world.treasure.records.size()
	observations.adapter_domains = core.items.definitions._adapters.size()
	observations.assembly = a.measurements.duplicate(true)
	check("Treasure point queries never rebuild",serial,a._serial)
	var native: Dictionary = core.items.persistence.native.capture(core.snapshot().session)
	check("Treasure real native requester projection available",true,native.ok)
	if native.ok:
		var world: Dictionary = core.world._state.duplicate(true)
		world.treasure = core.world.treasure.snapshot(); world.piles = core.world.piles.snapshot()
		var item := {"contexts":core.items.persistence._contexts(),"native":native.value,"containers":core.items.collections._containers.values().duplicate(true),"loot":core.items.loot._assigned.duplicate(true)}
		check("Treasure actual cross-owner links agree",true,core.world.treasure.validate_links(world,item).ok)
		var r: Dictionary = world.treasure.values().filter(func(v): return v.status == "assigned")[0]
		var fact_key: String = r.id+":"+r.id+":"+r.id+":visit-"+preload("res://scripts/data/variant_resolution.gd").digest(r.visit)
		var missing: Dictionary = item.duplicate(true); missing.loot.erase(fact_key)
		check("Treasure missing assigned fact rejects",false,core.world.treasure.validate_links(world,missing).ok)
		var extra: Dictionary = item.duplicate(true); extra.loot[fact_key+"-other"] = extra.loot[fact_key].duplicate(true)
		check("Treasure extra generation history rejects",false,core.world.treasure.validate_links(world,extra).ok)
		var absent: Dictionary = world.duplicate(true); absent.treasure[r.id].status = "absent"
		check("Treasure absent source cannot retain requester custody",false,core.world.piles.validate_links(absent,item).ok)
		var changed: Dictionary = world.treasure.duplicate(true); changed[r.id].definition = "0".repeat(64)
		check("Treasure incompatible source definition rejects",false,core.world.treasure.validate(changed,world).ok)

func focus_record() -> Dictionary:
	for r: Dictionary in core.world.treasure.records.values():
		if r.identity.record == "record-00218": return r.duplicate(true)
	return {}

func equipment_cell(button_id: String, expected: Vector2) -> Texture2D:
	var button: Button = shell.inventory_view.buttons.get(button_id)
	check(button_id+" available",true,is_instance_valid(button))
	if not is_instance_valid(button): return null
	var icons := button.get_children().filter(func(node): return node is TextureRect)
	check(button_id+" single thumbnail",1,icons.size())
	if icons.size() != 1: return null
	var icon: TextureRect = icons[0]
	check(button_id+" source",expected,icon.texture.get_size())
	var interior := Vector2(19,13) if stage == "katana-installed" else Vector2(22,16) if stage == "katana-mod" else Vector2(23,17)
	var scaled := expected*minf(1.0,minf(interior.x/expected.x,interior.y/expected.y))
	check(button_id+" centered and fitted",true,icon.size.is_equal_approx(scaled) and icon.position.is_equal_approx((Vector2(25,19)-scaled)/2))
	return icon.texture

func check_other_equipment(art: RefCounted, container: Dictionary) -> bool:
	var contents: Array = core.items.collections._records(container)
	var installed := stage == "katana-installed"
	for spec in [["dfu-item-112",247,36],["dfu-item-196",237,39]]:
		var matches := contents.filter(func(v): return v.profile == spec[0])
		check(spec[0]+" forced item",1,matches.size())
		if matches.size() != 1: return false
		var item: Dictionary = matches[0]
		check(spec[0]+" retained base",[spec[1],spec[2]],[item.visual.archive,item.visual.record])
		var reference := item.duplicate(true)
		if item.kind == "armor":
			if installed: reference.visual.record = 35
		else:
			check("Gown has explicit Unchanged dye",true,item.dye == "unchanged" and item.visual.dye_adapter.code == 18)
			# Independently sample the metal or original blue ramp.
			if installed: reference.kind = "armor"
			else: reference.visual.dye_adapter.code = 0
		var source: Dictionary = art.paperdoll_icon(reference)
		check(spec[0]+" reference available",true,source.ok)
		if not source.ok: return false
		var texture := equipment_cell("item-remote-item-"+item.id.number,source.texture.get_size())
		if texture == null: return false
		var displayed: Dictionary = art.item_icon(item)
		check(spec[0]+" displayed pixels",true,displayed.ok and displayed.texture == texture and displayed.image.get_data() == source.image.get_data())
		if not displayed.ok: return false
		if item.kind == "clothing":
			var expected := Color8(122,122,137) if installed else Color8(67,67,67)
			check("Day gown trim at 54,14",expected,displayed.image.get_pixel(54,14))
		check(spec[0]+" item unchanged",item.visual,core.items.inspect(shell.inventory_view.context.session,item.id).record.visual)
	return true

func check_katana() -> void:
	var r := focus_record()
	check("Katana source found",false,r.is_empty())
	if r.is_empty(): return
	var drops: Array = core.items.collections._records(r.container).filter(func(v): return v.profile == "dfu-item-121")
	check("Forced Katana",1,drops.size())
	if drops.size() != 1: return
	var item: Dictionary = drops[0]
	check("Katana source appearance",[233,9],[item.visual.archive,item.visual.record])
	if stage == "katana-mod":
		var display: Dictionary = core.items.definitions.query("item.equipment","profiles","weapon-display").record
		check("Loose override clears installed image",["@loose",{}],[display.fields.inventory_records.provider,display.value.inventory_records])
	# The survey anchor is directly above the loot. Restore fixture input
	# before stepping back, since open_target restores it only after movement.
	if shell._focus_hold != 0: shell.focus_changed(true)
	await host.get_tree().process_frame
	key(KEY_S,true); await frames(16); key(KEY_S,false); await frames(3)
	observations.katana_aim = {"eye":shell.view.combat_aim(core.snapshot().session).origin,"source":r.placement}
	if not await open_target(Vector3(r.placement[0],r.placement[1]+0.12,r.placement[2])): return
	var ui: RefCounted = shell.inventory_view
	var art: RefCounted = host.controller.providers.inventory_art
	var expected := Vector2(93,7) if stage == "katana-mod" else Vector2(37,30)
	if stage == "katana-installed":
		var display: Dictionary = core.items.definitions.query("item.equipment","profiles","weapon-display").record
		check("Installed image provider","katana.icons",display.fields.inventory_records.provider)
		var authored := item.duplicate(true)
		authored.visual.record = 5
		var reference: Dictionary = art.paperdoll_icon(authored)
		check("Installed image available",true,reference.ok)
		if not reference.ok: return
		expected = reference.texture.get_size()
		check("Installed image matches record five",true,art.item_icon(item).texture == reference.texture)
	var remote: String = "item-remote-item-"+item.id.number
	var carried: String = "item-carried-item-"+item.id.number
	var texture := equipment_cell(remote,expected)
	if texture == null: return
	if not check_other_equipment(art,r.container): return
	var before: int = art._icons.size()
	var started := Time.get_ticks_usec()
	for i in 1000: art.item_icon(item)
	observations.katana = {"warm_1000_usec":Time.get_ticks_usec()-started,"cache_growth":art._icons.size()-before,"visual":item.visual}
	check("Warm Katana cache stable",0,observations.katana.cache_growth)
	await stock_capture("katana-remote")
	await pointer_button(remote)
	var moved := equipment_cell(carried,expected)
	if moved == null: return
	check("Same icon after pickup",true,moved == texture)
	ui.buttons[carried].grab_focus(); await frames(3)
	await stock_capture("katana-carried")
	await pointer_button("mode-equip"); await pointer_button(carried)
	var worn: Dictionary = core.items.inspect(ui.context.session,item.id).record
	check("Equipped Katana retains base record",[true,item.visual],[worn.state.equipped,worn.visual])
	var doll: Dictionary = art.paperdoll(core,ui.context,ui._equipment)
	var entries: Array = doll.get("entries",[]).filter(func(v): return v.id == item.id)
	check("Equipped right hand image",[[233,6 if stage == "katana-installed" else 10]],entries.map(func(v): return [v.archive,v.record]))
	await stock_capture("katana-equipped")
	await check_worn_images(art,r.container)

func check_worn_images(art: RefCounted, container: Dictionary) -> void:
	var ui: RefCounted = shell.inventory_view
	var gear: Array = core.items.collections._records(container).filter(func(v): return v.kind in ["clothing","armor"])
	check("Shield and gown available",2,gear.size())
	if gear.size() != 2: return
	await pointer_button("mode-remove")
	for item: Dictionary in gear:
		var remote: String = "item-remote-item-"+item.id.number
		check("Take "+item.kind,true,ui.buttons.has(remote))
		if not ui.buttons.has(remote): return
		await pointer_button(remote)
	await pointer_button("mode-equip")
	for item: Dictionary in gear:
		await pointer_button("filter-misc" if item.kind == "clothing" else "filter-equipment")
		var carried: String = "item-carried-item-"+item.id.number
		check("Carried "+item.kind,true,ui.buttons.has(carried))
		if not ui.buttons.has(carried): return
		ui.buttons[carried].grab_focus(); await frames(3)
		await pointer_button(carried)
		var worn: Dictionary = core.items.inspect(ui.context.session,item.id).record
		check("Equip retains "+item.kind+" appearance",[true,item.visual],[worn.state.equipped,worn.visual])
		if not worn.state.equipped: return
	var doll: Control = ui._pane_nodes.paperdoll
	var pose: Dictionary = doll.pose
	var installed := stage == "katana-installed"
	check("Native inventory doll",Vector2(110,184),doll.size)
	check("Equipped layer order",["shirt","right-hand","left-hand"],pose.draw_order)
	var sources := {}
	for entry: Dictionary in pose.entries: sources[entry.slot] = [entry.archive,entry.record]
	check("Worn images exclude thumbnail choices",{"shirt":[237,39],"right-hand":[233,6 if installed else 10],"left-hand":[247,33 if installed else 36]},sources)
	if stage != "katana":
		var display: Dictionary = core.items.definitions.query("item.equipment","profiles","paperdoll-stock").record
		check("Effective equipped override provider","katana.icons" if installed else "@loose",display.fields.equipped_records.provider)
	var trim := Vector2i(79,59)
	var owner: int = doll.hit(trim)
	check("Gown trim belongs to shirt",true,owner >= 0 and pose.entries[owner].slot == "shirt")
	check("Visible gown trim",Color8(122,122,137) if installed else Color8(67,67,67),pose.image.get_pixelv(trim))
	if installed:
		var shield: Dictionary = art.doll_compositor._layers.back().image
		check("Matching offset applies after record selection",Vector2i(271,70),shield.offset)
		var center: int = doll.hit(Vector2(89,83))
		check("Replacement shield owns its visible pixels",true,center >= 0 and pose.entries[center].slot == "left-hand")
	else:
		var overlap: int = doll.hit(Vector2(60,119))
		check("Off-hand shield owns overlap",true,overlap >= 0 and pose.entries[overlap].slot == "left-hand")
	var builds: int = art.doll_compositor.builds
	var started := Time.get_ticks_usec()
	for i in 32: art.paperdoll(core,ui.context,ui._equipment)
	observations.equipped = {"warm_32_usec":Time.get_ticks_usec()-started,"build_usec":pose.build_usec,"entries":pose.entries,"trim":pose.image.get_pixelv(trim).to_html()}
	check("Stable pose avoids rebuilds",builds,art.doll_compositor.builds)
	await stock_capture("equipped-inventory")
	await close_inventory_gold()
	key(KEY_N,true); await frames(2); key(KEY_N,false); await frames(2)
	var sheet: Control = shell.character_view
	check("Character Sheet opens with equipment",true,sheet.active())
	if not sheet.active(): return
	var portrait: TextureRect = sheet._canvas.get_node_or_null("PaperDoll")
	check("Sheet shows equipped art",true,portrait != null and portrait.texture == pose.texture)
	if portrait != null:
		check("Character Sheet native geometry",Rect2(200,8,112 if installed else 110,184),portrait.get_rect())
		await stock_capture("equipped-sheet")
	sheet.close(); await frames(2)

func treasure_gameplay() -> void:
	var r := focus_record()
	var point := Vector3(r.placement[0],r.placement[1]+0.12,r.placement[2])
	# The source review anchor starts over its flat. Step off it using ordinary
	# movement so the view need not request an unsupported vertical pitch.
	key(KEY_S,true); await frames(16); key(KEY_S,false); await frames(3)
	await preserved_stock_paths()
	aim_at(point); await frames(3)
	await stock_capture("dungeon-treasure-source-00218")
	check("Treasure actual source ray",r.id,core.interactions.target().get("target",{}).get("id"))
	if not await open_target(point): return
	var ui: RefCounted = shell.inventory_view
	check("Treasure stock loot starts Remove","remove",ui.mode)
	check("Treasure remote is actual source",r.container,ui.context.remote.inventory)
	if not await check_remote_grid(r): return
	var coins := coin_entries(r.container)
	check("Treasure ordinary source has actual random gold",true,not coins.is_empty() and coins[0].quantity > 1)
	if coins.is_empty(): return
	var gold: Dictionary = coins[0]
	var initial: int = gold.quantity
	var incoming: Dictionary = ui._capture(gold,ui.context.remote)
	ui.set_mode("info"); var inspected: Dictionary = ui.activate(ui._capture(gold,ui.context.remote)); shell.render(); await frames(2)
	check("Treasure Info uses real contents",true,inspected.get("kind") == "inspected" and ui.notice == preload("res://scripts/ui/inventory_info.gd").describe(ui,gold))
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	ui.set_mode("remove")
	incoming = ui._capture(gold,ui.context.remote)
	# Explicit failure-only CHAR capacity input; ITEM still plans and rejects the
	# exact real transfer. Restore it before any successful action or native save.
	var capacity: Dictionary = core.actors._actors[core.player_actor].derived.formulas.capacity
	var actual_capacity: int = capacity.value
	capacity.value = 0
	var before: Dictionary = core.items._possessions.duplicate(true)
	var rejected: Dictionary = ui.activate(incoming)
	check("Treasure exact transfer rejects insufficient capacity",false,rejected.ok)
	check("Treasure rejection is actual capacity admission","admission_rejected",rejected.get("kind"))
	check("Treasure capacity rejection preserves every possession",true,Equal.equal_input(before,core.items._possessions))
	capacity.value = actual_capacity
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	ui.open_quantity(ui._capture(gold,ui.context.remote)); shell.render(); await frames(2)
	var pickup_cues: int = host.controller.providers.inventory_art.pickup_submissions
	check("Treasure partial stock take",true,ui.submit_quantity(1).ok)
	check("Treasure committed coin pickup emits existing cue once",pickup_cues+1,host.controller.providers.inventory_art.pickup_submissions)
	check("Treasure exact remaining random gold",initial-1,coin_entries(r.container)[0].quantity)
	shell.render(); await frames(2)
	await hover_loot_button("item-remote-stack-"+coin_entries(r.container)[0].id.number)
	check("Treasure current hover Info reflects remaining coins",preload("res://scripts/ui/inventory_info.gd").describe(ui,coin_entries(r.container)[0],true),ui._pane_nodes["hover-details"].text)
	await stock_capture("dungeon-treasure-partial-loot")
	# Deposit real starting gear through the same remote access lease.
	var gear: Dictionary = core.items.collections._records(ui.context.inventory).filter(func(v): return v.kind == "weapon")[0]
	var gear_id: Dictionary = gear.id.duplicate(true)
	check("Treasure ordinary deposit",true,ui.activate(ui._capture(gear,ui.context)).ok)
	check("Treasure deposit reaches only ITEM membership",true,core.items.collections._records(r.container).any(func(v): return v.id == gear_id))
	shell.render(); await frames(2)
	var target: Dictionary = core.interactions._lease.target.duplicate(true)
	var far_contact := target.duplicate(true); far_contact.hit = [target.hit[0],target.hit[1]+128.0,target.hit[2]]
	check("Treasure controlled beyond-reach contact rejects",false,core.interactions._current(far_contact))
	await billboard_barrier_check(r)
	var original: Dictionary = core.world.treasure.snapshot()
	var rng: Dictionary = core.randomness.snapshot()
	var old_draft: Dictionary = ui._capture(coin_entries(r.container)[0],ui.context.remote)
	var current_source: Dictionary = core.world.treasure.records[r.id].duplicate(true)
	core.world.treasure.records.erase(r.id) # Failure-only source-owner retirement, restored before another frame/save.
	check("Treasure owner loss invalidates actual target",false,core.interactions._current(target))
	check("Treasure owner loss rejects actual stock transfer",false,ui.activate(old_draft).ok)
	core.world.treasure.records[r.id] = current_source
	var area: Area3D = shell.interaction_targets.instances[r.id]
	core.interactions.unregister(area); area.free(); shell.interaction_targets.instances.erase(r.id)
	shell.interaction_targets.synchronize(); await frames(2)
	check("Treasure old incarnation is stale",false,core.interactions._current(target))
	check("Treasure stale selection cannot transfer",false,ui.activate(old_draft).ok)
	await close_inventory_gold()
	shell.interaction_targets.free()
	shell.interaction_targets = preload("res://scripts/move/interaction_targets.gd").new()
	host.add_child(shell.interaction_targets); shell.interaction_targets.bind(core); shell.interaction_targets.synchronize(); await frames(2)
	check("Treasure entire target scene rebind preserves current facts",original,core.world.treasure.snapshot())
	check("Treasure rebind never rerolls",rng,core.randomness.snapshot())
	var branches := {"partial":await treasure_branch("partial")}
	if not await open_target(point): return
	if not await check_remote_grid(r): return
	var wearable := {}
	var kind: String = PLAYER_WRITERS.get(stage,"clothing")
	for entry: Dictionary in core.items.collections._records(r.container):
		var control: String = "item-remote-"+entry.id.category+"-"+entry.id.number
		check("Treasure actual Remove control "+entry.kind,true,ui.buttons.has(control))
		if not ui.buttons.has(control): return
		await pointer_button(control)
		check("Treasure full stock take "+entry.kind,false,core.items.collections._records(r.container).any(func(v): return v.id == entry.id))
		if entry.kind == kind: wearable = entry
		shell.render(); await frames(2)
	check("Treasure depleted actual contents",[],core.items.collections._records(r.container))
	check("Treasure empty active remote remains valid until close",true,core.world.treasure.visible(r.id))
	var deposit: Dictionary = core.items.collections._records(ui.context.inventory).filter(func(v): return v.kind == "weapon")[0]
	check("Treasure deposit into active empty remote commits",true,ui.activate(ui._capture(deposit,ui.context)).ok)
	check("Treasure active deposit keeps original identity",r.container,core.world.treasure.records[r.id].container)
	var deposited: Dictionary = core.items.collections._records(r.container)[0]
	check("Treasure deposited item retrieves through stock handler",true,ui.activate(ui._capture(deposited,ui.context.remote)).ok)
	check("Treasure deposit and retrieval restore empty fact",[],core.items.collections._records(r.container))
	await stock_capture("dungeon-treasure-empty")
	if stage in PLAYER_WRITERS or stage == "mod-writer":
		check("Treasure "+kind+" present",false,wearable.is_empty())
		if wearable.is_empty(): return
		if stage == "mod-writer": check("Fixed shirt ignores player form",["dfu-item-165","male-elf"],[wearable.profile,wearable.body])
		if stage == "weapon-writer": check("Loose long bow choice","dfu-item-130",wearable.profile)
		if kind == "clothing": await pointer_button("filter-misc")
		await pointer_button("mode-equip")
		var key: String = "item-carried-item-"+wearable.id.number
		check("Treasure retrieved "+kind+" appears under its carried tab",true,ui.buttons.has(key))
		if not ui.buttons.has(key): return
		ui.buttons[key].grab_focus(); await frames(3)
		await pointer_button(key)
		var worn: Dictionary = core.items.inspect(ui.context.session,wearable.id).record
		observations["shirt" if kind == "clothing" else kind] = {"entry":wearable,"equipped":worn,"notice":ui.notice,"feedback":ui.feedback}
		check("Treasure equip retains selected appearance",[true,wearable.body,wearable.style,wearable.dye,wearable.visual],[worn.state.equipped,worn.body,worn.style,worn.dye,worn.visual])
		if kind in ["armor","weapon"]:
			check("Treasure equip retains "+kind+" properties",[wearable.category,wearable.material,wearable.condition],[worn.category,worn.material,worn.condition])
		if not worn.state.equipped: return
		await stock_capture("dungeon-treasure-worn-shirt" if stage == "mod-writer" else "dungeon-treasure-player-"+kind)
	await close_inventory_gold(); shell.interaction_targets.synchronize(); await frames(2)
	check("Treasure depletion preserves original visit/source fact",true,core.world.treasure.records.has(r.id))
	check("Treasure emptied pile disappears",false,shell.interaction_targets.instances.has(r.id))
	check("Treasure emptied pile cannot be interacted with",false,core.interactions._containers.has(r.id))
	var after_depletion: Dictionary = core.randomness.snapshot()
	for i in 3: shell.interaction_targets.synchronize(); await frames(1)
	check("Treasure repeated synchronization cannot recreate depletion",false,shell.interaction_targets.instances.has(r.id))
	check("Treasure depletion never rerolls",after_depletion,core.randomness.snapshot())
	check("Treasure complete work released",true,core.items.loot._states.is_empty() and core.items.loot._source_keys.is_empty() and core.items.collections._receipts.is_empty() and core.interactions._moves.is_empty())
	branches.depleted = await treasure_branch("depleted")
	if stage in ["armor-writer","weapon-writer"] and not branches.depleted.is_empty(): branches.depleted[kind+"_id"] = wearable.id
	write(sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())
	if not branches.partial.is_empty():
		var hold: int = core.gates.acquire("treasure-stale-native","",["simulation","input"])
		await load_slot(branches.partial.identity)
		check("Treasure same-process native ready",true,core.snapshot().ready)
		check("Treasure native rejects obsolete UI selection","stale_ui",ui.activate(old_draft).get("kind"))
		core.gates.release(hold,"treasure-stale-native")

func check_remote_grid(r: Dictionary) -> bool:
	var ui: RefCounted = shell.inventory_view
	check("Treasure opens on unforced backpack filter","equipment",ui.category)
	var rows: Array = core.items.collections._records(r.container)
	for category: String in ["equipment","magic","equipment"]:
		if ui.category != category: await pointer_button("filter-"+category)
		check("Treasure stock tab selected "+category,category,ui.category)
		var visible := []
		for entry: Dictionary in rows:
			var control: Button = ui.buttons.get("item-remote-"+entry.id.category+"-"+entry.id.number)
			if is_instance_valid(control) and control.is_visible_in_tree(): visible.append(entry.profile)
		check("Treasure remote independent of carried "+category,rows.map(func(row): return row.profile),visible)
		if visible.size() != rows.size(): return false
	return true

func preserved_stock_paths() -> void:
	var view: RefCounted = shell.inventory_view
	check("Treasure preserves actual starting purse",150,coin_entries(view.context.inventory).reduce(func(total: int,r: Dictionary): return total+r.quantity,0))
	check("Treasure uses released P1 construction work",{},core.enemies._operations)
	check("Treasure preserves current population residents",true,not core.enemies._residents.is_empty())
	var inventories := {}
	for opponent: Dictionary in core.enemies._residents.values():
		var inventory: Dictionary = opponent.get("inventory",{})
		inventories[opponent.actor] = [] if inventory.is_empty() else core.items.collections._records(inventory)
		if opponent.request.archetype == "dungeon-rat": check("Treasure does not fabricate rat possessions "+opponent.actor,[],inventories[opponent.actor])
	var sources: Dictionary = core.world.treasure.snapshot()
	key(KEY_B,true); await frames(2); key(KEY_B,false); shell.render(); await frames(2)
	await pointer_button("gold")
	var dropped: Dictionary = view.submit_quantity(4)
	check("Treasure preserves stock player drop",true,dropped.ok and dropped.has("pile"))
	if not dropped.ok or not dropped.has("pile"): return
	shell.render(); await frames(2)
	var coins: Dictionary = coin_entries(dropped.pile.container)[0]
	view.set_mode("remove")
	check("Treasure preserves dropped coin recovery",true,view.activate(view._capture(coins,view.context.remote)).ok)
	await close_inventory_gold()
	check("Treasure drops retain their disposable empty policy",{},core.world.piles.records)
	check("Treasure drop cleanup preserves authored source facts",sources,core.world.treasure.snapshot())
	check("Treasure player purse remains conserved",150,coin_entries(view.context.inventory).reduce(func(total: int,r: Dictionary): return total+r.quantity,0))
	for opponent: Dictionary in core.enemies._residents.values():
		var inventory: Dictionary = opponent.get("inventory",{})
		check("Treasure leaves actual NPC inventory untouched "+opponent.actor,inventories[opponent.actor],[] if inventory.is_empty() else core.items.collections._records(inventory))

func billboard_barrier_check(r: Dictionary) -> void:
	# Failure-only presentation extent and real collision obstruction. The
	# billboard surface is in front of the obstruction; the source is behind it.
	var area: Area3D = shell.interaction_targets.instances[r.id]
	var shape: BoxShape3D = area.get_child(0).shape
	var original: Vector3 = shape.size
	shape.size = Vector3(2,2,2)
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	var anchor := Vector3(r.placement[0],r.placement[1]+0.08,r.placement[2])
	var wall := StaticBody3D.new(); var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(0.12,0.12,0.12)
	collision.shape = box; wall.add_child(collision); host.add_child(wall)
	wall.global_position = anchor+(eye-anchor).normalized()*0.25
	await frames(2)
	var query := PhysicsRayQueryParameters3D.create(eye,anchor,core.interactions.TARGET_LAYER)
	query.collide_with_areas = true; query.collide_with_bodies = false
	var hit: Dictionary = shell.dungeon_assembly.placement_space(core.world._ticket).intersect_ray(query)
	check("Treasure actual large query box is hit before source barrier",true,hit.get("collider") == area)
	if hit.get("collider") == area:
		var t: Dictionary = core.interactions._targets[area.get_instance_id()].duplicate(true)
		t.geometry_serial = shell.placement._serial; t.hit = [hit.position.x,hit.position.y,hit.position.z]
		check("Treasure billboard extent cannot bypass physical source barrier",false,core.interactions._current(t))
	wall.free(); shape.size = original; await frames(2)

func treasure_branch(name_: String) -> Dictionary:
	await settle()
	var identity := await save_named("Treasure "+name_)
	check("Treasure native branch commits "+name_,true,not identity.is_empty())
	if identity.is_empty(): return {}
	var state := gold_state()
	for owner: String in state: check("Treasure captures "+name_+" "+owner,true,state[owner].get("ok",false))
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.render(); select_control("Resume")
	return {"identity":identity,"state":state}

func treasure_reader() -> void:
	var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("treasure-expected.json"))).value
	for name_: String in expected.branches:
		var saved: Dictionary = expected.branches[name_]
		check("Treasure cold writer branch available "+name_,true,not saved.is_empty())
		if saved.is_empty(): return
		var hold: int = core.gates.acquire("treasure-cold-observation","",["simulation","input"])
		await load_slot(saved.identity)
		check("Treasure cold native ready "+name_,true,core.snapshot().ready)
		if not core.snapshot().ready: observations.load_failure = core._receipts; core.gates.release(hold,"treasure-cold-observation"); return
		shell.pause(); shell.render()
		var actual := gold_state()
		if stage == "outfit-reader":
			check("Restored footwear protection",saved.feet,Outfit.feet(self))
		if stage in ["direct-reader","direct-refusal-reader"]:
			Direct.restored(self,saved)
		if stage == "alchemy-reader": Alchemy.restored(self,saved)
		if stage in ["mod-reader","clothing-reader","armor-reader","weapon-reader"] and name_ == "depleted":
			var kind: String = PLAYER_WRITERS.get(stage.replace("-reader","-writer"),"clothing")
			var worn: Array = core.items.collections._records(shell.inventory_view.context.inventory).filter(func(row):
				if stage == "mod-reader": return row.profile == "dfu-item-165" and row.body == "male-elf" and row.state.equipped
				if kind != "clothing" and row.id != saved[kind+"_id"]: return false
				return row.kind == kind and row.body == "female-human" and row.state.equipped)
			check("Treasure cold equipped generated "+kind,1,worn.size())
		for owner: String in actual:
			var wanted: Dictionary = saved.state[owner].duplicate(true); var current: Dictionary = actual[owner].duplicate(true)
			if stage == "alchemy-reader" and owner == "item" and not saved.has("drink_source"):
				# Pre-T writer has exactly two shipped profiles in its controlled
				# draws. Compare every other field and every explicit mod flag.
				var count := 0
				for row: Dictionary in wanted.payload.possessions:
					if row.profile in [Alchemy.HEAL,Alchemy.PURIFY]:
						check("pre-change unknown "+row.id.number,false,row.state.knowledge.identity)
						row.state.knowledge.identity = true
						count += 1
				check("original input contains all retained stock labels",30,count)
			wanted.erase("revision"); current.erase("revision")
			check("Treasure cold exact "+name_+" "+owner,true,Equal.equal_input(wanted,current))
			if not Equal.equal_input(wanted,current): observations["mismatch-"+name_+"-"+owner] = {"expected":wanted,"actual":current}
		check("Treasure cold has no assignment work",true,core.items.loot._states.is_empty() and core.world.treasure._work.is_empty())
		shell.interaction_targets.synchronize(); await frames(2)
		for r: Dictionary in core.world.treasure.records.values():
			if r.status == "assigned": check("Treasure cold visible only with current contents "+name_+" "+r.identity.record,not core.items.collections._records(r.container).is_empty(),shell.interaction_targets.instances.has(r.id))
		core.gates.release(hold,"treasure-cold-observation")
		if stage == "alchemy-reader" and result().ok: await Alchemy.expire(self)

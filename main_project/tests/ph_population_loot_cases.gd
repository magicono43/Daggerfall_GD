extends "res://tests/ph_population_play_cases.gd"
## Stock scenario and live PH actors. Shorten the journey by staging the two
## initial poses in the same clear upper corridor as ph_stronghold_cases.
const CREATED_LOOT := ["loot-potion","loot-bottles","loot-levitation","loot-cast"]
var odds: RefCounted
const SOURCES := {
	"imp":["00001","00115"],
	"thief":["00001","00002"], "archer":["00001","00005"],
	"rogue":["00004","00016"], "orc":["00001","00004"], "rat":["00001","00108"],
}
const LANE := Vector3(16,38.4,-19.2)
const Currency = preload("res://scripts/ui/inventory_currency.gd")
const SHIRT := {
	"category":"CL","kind":"clothing","label":"shirt","leaf":"wardrobe-shirt","installed":"dfu-item-165","template":"dfu-item-202",
	"mapping":"ph-player-clothing","baseline":"ph-ordinary-clothing-female","body":"female-elf","archive":236,
}
const WARDROBE_STAGES := {
	"loot-mod":SHIRT, "loot-clothing":SHIRT,
	"loot-armor":{
		"category":"AM","kind":"armor","label":"gauntlets","leaf":"wardrobe-gauntlets","installed":"dfu-item-102","template":"dfu-item-103",
		"mapping":"ph-player-armor","baseline":"ph-ordinary-armor","body":"female-elf","archive":246,
	},
	"loot-weapon":{
		"category":"WP","kind":"weapon","label":"wakazashi","leaf":"wardrobe-wakazashi","installed":"dfu-item-121","template":"dfu-item-117",
		"mapping":"ph-player-weapons","baseline":"ph-ordinary-weapons","body":"male-elf","archive":234,
	},
}
var subject := ""
var kind := ""
var inventory := {}
var expected := {}
var started := 0

func run(h: Control, fixture: Dictionary) -> Dictionary:
	if fixture.stage.begins_with("loot-odds-"):
		odds = load("res://tests/ph_potion_odds.gd").new()
	elif fixture.stage not in CREATED_LOOT:
		return await super.run(h,fixture)
	host = h
	shell = host.session_shell
	core = shell.core
	sandbox = fixture.sandbox
	stage = fixture.stage
	var entered: bool
	if odds != null:
		entered = await odds.enter(self,fixture)
	else:
		entered = await preload("res://tests/ph_potion_cases.gd").enter(self,fixture)
	if entered:
		await population_gameplay()
		if shell.inventory_view.active(): await close_inventory()
		if odds != null: odds.finish(self)
		await return_title()
	return finish_population()

func before_population_entry() -> void: pass
func population_route() -> String: return ""
func population_previews() -> void: pass

func before_population_prepare(_fixture: Dictionary) -> bool:
	if stage not in WARDROBE_STAGES and stage != "loot-mod-reader": return true
	var mods: RefCounted = host.controller.mods
	if stage != "loot-mod-reader": install_wardrobe(mods)
	# Disposable launch selections are process-local. Use the original files
	# in a cold reader, with the same profile enabled for both launches.
	mods.rescan()
	if not mods.rows().any(func(row): return row.id == "loot.wardrobe" and row.enabled):
		mods.edit("loot.wardrobe","toggle")
	check("installed package enabled",true,mods.pending().entries.any(func(e): return e.id == "loot.wardrobe" and e.enabled))
	return checks.back().actual

func install_wardrobe(mods: RefCounted) -> void:
	var spec: Dictionary = WARDROBE_STAGES[stage]
	var root: String = mods.root.path_join("Mods/Wardrobe")
	var package := manifest("loot.wardrobe")
	package.capabilities = ["data.loot-v1","data.npc-archetypes-v1"]
	package.content = ["loot.json","npc.json"]
	write(root.path_join("mod.json"),JSON.stringify(package))
	var base := {"schema":"loot-v1","provenance":{"source":"Wardrobe fixture"}}
	var chances := {}
	for key: String in preload("res://scripts/data/loot.gd").ORDER: chances[key] = 0
	var table := base.merged({"kind":"table","classic_key":"wardrobe","gold":[2,2],"chances":chances})
	var pool := base.merged({"kind":"pool","provider":"item.generated-v1","candidates":[spec.installed]})
	var profile := base.merged({"kind":"profile","table":"wardrobe-table","level_mode":"fixed","scaling":"baseline-level","probability":"count-v1","pools":{},"gold":"gold","stages":[],"limit":128})
	profile.pools[spec.category] = spec.leaf if stage == "loot-mod" else spec.mapping
	write(root.path_join("loot.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"add","entries":[
		{"id":"wardrobe-table","value":table},{"id":spec.leaf,"value":pool},{"id":"wardrobe-loot","value":profile}]}))
	write(root.path_join("npc.json"),loadout_patch("male-human",2))
	chances[spec.category] = 1
	var patches := [{"id":"wardrobe-table","value":{"gold":[3,3],"chances":chances}},{"id":spec.leaf,"value":{"candidates":[spec.template]}}]
	if stage != "loot-mod":
		# Leave the original male-human source and every other player form
		# intact. The changed appearance can only come from this loose map.
		var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/loot.json"))
		var index: int = catalog.entries.find_custom(func(e): return e.id == spec.mapping)
		check("stock "+spec.mapping+" pool available",true,index >= 0)
		if index < 0: return
		var forms: Dictionary = catalog.entries[index].value.forms
		check("baseline female Breton",{"body":"female-human","pool":spec.baseline},forms.breton.female)
		forms.breton.female = {"body":spec.body,"pool":spec.leaf}
		patches.append({"id":spec.mapping,"value":{"forms":forms}})
	else:
		write(mods.root.path_join("Overrides/wardrobe.json"),loadout_patch("female-human",3))
	write(mods.root.path_join("Overrides/loot.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"patch","entries":patches}))

func loadout_patch(body: String, level: int) -> String:
	var loot := {"profile":"wardrobe-loot","body":body,"level":level}
	return JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-thief-loadout","value":{"loot":loot}}]})

func verify_mod(resident: Dictionary, rows: Array) -> void:
	var defs: RefCounted = core.items.definitions
	var spec: Dictionary = WARDROBE_STAGES[stage]
	check("installed profile","loot.wardrobe",defs.query("item.loot","catalog","wardrobe-loot").record.fields.table.provider)
	check("loose pool","@loose",defs.query("item.loot","catalog",spec.leaf).record.fields.candidates.provider)
	check("live fixed level assignment","wardrobe-loot",resident.loot_result.profile)
	if stage != "loot-mod":
		var player: Dictionary = core.actors.appearance_projection(core.snapshot().session,core.player_actor)
		check("real player appearance",["breton","female"],[player.race,player.gender])
		check("original source stays fixed",["male-human",2],[resident.loadout.loot.body,int(resident.loadout.loot.level)])
		var mapping: Dictionary = defs.query("item.loot","catalog",spec.mapping).record
		check("loose player map","@loose",mapping.fields.forms.provider)
		# Neither stock Thief outfit can supply the chosen template. Pin its
		# live ID before combat, separate from gear destined for the same corpse.
		var drops := rows.filter(func(r): return r.kind == "clothing" if spec.category == "CL" else r.profile == spec.template)
		check("mapped player "+spec.label+" only",[[spec.template,spec.kind,spec.body,spec.archive,false]],drops.map(func(r): return [r.profile,r.kind,r.body,r.visual.archive,r.state.equipped]))
		if drops.size() == 1: observations.wardrobe_drop = drops[0].duplicate(true)
		if stage == "loot-armor":
			check("other armor keeps stock outfit mapping",true,rows.filter(func(r): return r.kind == "armor" and r.profile != spec.template).all(func(r): return r.body == "female-human" and r.visual.archive == 247))
		elif stage == "loot-weapon":
			check("loose forms preserve stock ammo mapping",["item.player-weapon-v1","male-human"],[mapping.value.provider,mapping.value.ammo_body])
			check("authored short bow",[["male-human",234]],rows.filter(func(r): return r.profile == "dfu-item-129").map(func(r): return [r.body,r.visual.archive]))
			check("authored arrows",[["male-human",207,8]],rows.filter(func(r): return r.profile == "dfu-item-131").map(func(r): return [r.body,r.visual.archive,r.quantity]))
			var outfit := rows.filter(func(r): return r.kind == "weapon" and r.profile not in [spec.template,"dfu-item-129"])
			check("other weapons keep stock outfit mapping",true,not outfit.is_empty() and outfit.all(func(r): return r.body == "female-human" and r.visual.archive == 233))
		check("original level still supplies gold",[6],rows.filter(func(r): return r.kind == "money").map(func(r): return r.quantity))
		var grant: Dictionary = core.items._contexts[core.enemies.get_instance_id()].contexts[subject]
		check("settled grant and decision work released",true,grant.pool.is_empty() and core.items.loot._states.is_empty() and core.items.loot._source_keys.is_empty())
		return
	check("loose level and body","@loose",defs.query("npc.archetypes","catalog","dungeon-thief-loadout").record.fields.loot.provider)
	check("loose three times three",[9],rows.filter(func(r): return r.kind == "money").map(func(r): return r.quantity))
	check("one actual shirt",[["dfu-item-202","female-human"]],rows.filter(func(r): return r.kind == "clothing").map(func(r): return [r.profile,r.body]))

func take_wardrobe_item(ui: RefCounted) -> void:
	var spec: Dictionary = WARDROBE_STAGES[stage]
	var label: String = spec.label
	var tab := "clothing" if spec.category == "CL" else "equipment"
	var drop: Dictionary = observations.get("wardrobe_drop",{})
	var matches := visible_remote(ui,corpse_contents(subject).entries).filter(func(r): return r.kind == "clothing" if stage == "loot-mod" else r.id == drop.id)
	check("remote "+spec.kind+" visible under equipment tab",["equipment",1],[ui.category,matches.size()])
	if matches.size() != 1: return
	var item: Dictionary = matches[0]
	var key: String = item.id.category+"-"+item.id.number
	var control: Button = ui.buttons["item-remote-"+key]
	check(label+" icon rendered",true,control.get_children().any(func(n): return n is TextureRect and n.texture != null))
	control.pressed.emit(); shell.render(); await frames(2)
	check("exact "+label+" in player custody",ui.context.inventory,core.items.inspect(ui.context.session,item.id).record.custody.container)
	if tab == "clothing":
		ui.buttons["filter-misc"].pressed.emit(); shell.render(); await frames(2)
	ui.buttons["mode-equip"].pressed.emit(); shell.render(); await frames(2)
	check(label+" listed on carried "+tab+" tab",true,ui.buttons.has("item-carried-"+key))
	if not ui.buttons.has("item-carried-"+key): return
	var carried: Button = ui.buttons["item-carried-"+key]
	if tab == "equipment":
		carried.grab_focus(); await frames(3)
		check("carried "+label+" reachable",true,carried.is_visible_in_tree() and ui._scrollers.carried.get_global_rect().has_point(carried.get_global_rect().get_center()))
	carried.pressed.emit(); shell.render(); await frames(2)
	var equipped: Dictionary = core.items.inspect(ui.context.session,item.id).record
	check(label+" equipped without losing style or dye",[true,item.style,item.dye],[equipped.state.equipped,equipped.style,equipped.dye])
	if stage != "loot-mod":
		check("same mapped item after pickup and equip",[drop.id,spec.body],[equipped.id,equipped.body])
		check("same "+spec.kind+" identity, material and condition through equip",possessions([drop]),possessions([equipped]))
		check("same "+spec.kind+" art through equip",drop.visual,equipped.visual)
	observations[label] = equipped
	if DisplayServer.get_name() != "headless": await capture(host,"thief-equipped")

func death(fact: Dictionary) -> void:
	if fact.actor != subject: return
	observations.phases.append([fact.state,fact.reason,fact.ready,fact.empty])
	if fact.state == "death-confirmed":
		var rows: Array = [] if inventory.is_empty() else core.items.collections._records(inventory)
		expected = possessions(rows)
		observations.at_death = expected.duplicate(true)
		observations.equipped = rows.filter(func(r): return r.state.equipped).map(func(r): return r.id)
		started = Time.get_ticks_usec()
	elif fact.ready:
		observations.confirmed_to_ready_usec = Time.get_ticks_usec()-started

func population_gameplay() -> void:
	observations.erase("native") # The title snapshot is only needed by native_boundaries.
	kind = "archer" if stage in CREATED_LOOT else stage.trim_prefix("loot-")
	if odds != null: kind = "archer" if stage == "loot-odds-archer" else "imp"
	if not SOURCES.has(kind): kind = "thief"
	var scope: String = core.snapshot().session
	var p: Dictionary = core.world.population.state
	if odds == null and stage not in CREATED_LOOT: check("stock classic assignments at level one",[1,3,6,4,false],[p.context.level,observations.population.by_type.get("dungeon-thief"),observations.population.by_type.get("dungeon-archer"),observations.population.by_type.get("dungeon-rogue"),core.world.population.alternate_random_enemy_selection])
	var sources: Array = p.sources.values().filter(func(s): return s.identity.placement == "placement-"+SOURCES[kind][0] and s.identity.record == "record-"+SOURCES[kind][1])
	check("one actual placement",1,sources.size())
	if sources.size() != 1: return
	var source: Dictionary = sources[0]
	check("actual assignment and origin",["dungeon-"+kind,"random-enemy" if kind == "rogue" else "fixed-enemy"],[source.archetype,source.identity.role])
	if source.archetype != "dungeon-"+kind: return
	subject = source.actor
	var resident: Dictionary = core.enemies._residents[core.enemies._actors[subject]]
	inventory = resident.get("inventory",{})
	var living: Array = [] if inventory.is_empty() else core.items.collections._records(inventory)
	observations.spawn = {"source":source,"actor":subject,"body":resident.body,"level":resident.assignment.level,"loadout":resident.archetype.loadout,"loot":resident.get("loot_result",{}),"inventory":inventory,"items":possessions(living),"equipped":living.filter(func(r): return r.state.equipped).map(func(r): return r.id)}
	observations.phases = []
	check("actual armed source or unarmed control",kind not in ["rat","imp"],living.any(func(r): return r.kind == "weapon" and r.state.equipped))
	if odds != null: odds.inspect_spawn(self,resident,living)
	if kind == "rat": check("rat starts without loot",[],living)
	if stage in WARDROBE_STAGES: verify_mod(resident,living)
	if not result().ok: return
	var assigned: Dictionary = core.items.loot._assigned.duplicate(true)
	if kind == "rogue": core.corpses.faults.after_transfer = true
	core.corpses.changed.connect(death)
	if kind == "orc":
		# Short monster control only. Wound through CHAR before combat, leave
		# real equipment, lethal contact, preparation and pickup intact.
		check("wounded Orc setup",true,set_population_pool(subject,"health",8).ok)
		if not checks.back().actual: return
	if odds != null or stage in CREATED_LOOT:
		check("wounded "+kind+" setup",true,set_population_pool(subject,"health",1).ok)
		if not core.player_combat._drawn:
			key(KEY_X,true); await tick(); key(KEY_X,false)
		await tick(32)
	else:
		await equip_population_weapon("dfu-item-113","daedric")
	observations.contacts = []
	contact_observer = func(e: Dictionary): observations.contacts.append([e.actor,e.target,e.component.actual_loss])
	core.physical.component_settled.connect(contact_observer)
	var movement: Node = shell.placement
	var lane := LANE
	if odds != null or stage in CREATED_LOOT:
		var body: Dictionary = core.enemies.placement._bodies[subject]
		var foot: Vector3 = body.position-Vector3.UP*(float(body.body.height)*0.5-0.01)
		observations["original_"+kind] = str(body.position)
		var space: PhysicsDirectSpaceState3D = movement._actor.get_world_3d().direct_space_state
		var surface: Dictionary = shell.ground.profile.surface
		var policy := {"margin":surface.motion_margin}
		var clear := false
		for n in 16:
			lane = foot+Vector3.FORWARD.rotated(Vector3.UP,n*PI/8)*1.9
			if kind == "imp":
				# Flight markers are above the floor. Find nearby walking support.
				var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(lane+Vector3.UP,lane+Vector3.DOWN*3,1))
				if floor_hit.is_empty(): continue
				lane = floor_hit.position
			var start: Vector3 = lane+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
			if movement._volume(space,movement._shape.shape,start,policy) and movement._ground_support(space,start,policy,surface,0.08).ok:
				clear = true
				break
		check("clear adjacent "+kind+" start",true,clear)
		if not clear: return
		observations.lane = str(lane)
	movement._actor.position = lane+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
	movement._state.position = movement._actor.position
	if odds == null and stage not in CREATED_LOOT: Stronghold.place(self,subject,lane,2.0)
	else: core.sensing.relevance.wake(subject)
	var b: Dictionary = core.enemies.placement._bodies[subject]
	b.node.look_at(b.position+Vector3(1,0,1))
	await tick(2)
	var origin: Vector3 = movement.snapshot().position
	observations.pre_attack = [str(origin),shell.windows.top(),core.gates.simulation(),shell.message]
	for attempt in 30:
		if core.enemies._defeated.has(subject) or not core.gates.simulation(): break
		for step in 30:
			face_enemy(subject)
			var pose: Dictionary = core.enemies.placement.projection(scope,subject)
			if movement.snapshot().position.distance_to(pose.position) <= 1.18: break
			key(KEY_W,true); await tick(); key(KEY_W,false)
		face_enemy(subject)
		await punch(true)
		observations.attempts = attempt+1
	check("approach uses actual walking",true,origin.distance_to(movement.snapshot().position) > 0.1)
	check("stock melee defeats matched actor",true,core.enemies._defeated.has(subject))
	await tick(6)
	core.corpses.faults.clear()
	if kind == "rogue" and core.enemies._defeated.has(subject):
		await resume_interrupted(scope)
	core.corpses.changed.disconnect(death)
	if not core.enemies._defeated.has(subject):
		observations.failed = [core.snapshot(),core.actors.vital_projection(scope,subject),core.player_combat.presentation(),shell.message]
		return
	var corpse: Dictionary = core.corpses.projection(scope,subject)
	observations.corpse = corpse
	check("defeated actor retired from live roster",false,subject in core.enemies.sensory_roster(scope))
	check("death captures correct inventory and body",[inventory,resident.body],[corpse.source.inventory,corpse.source.body])
	check("corpse reaches ready",true,corpse.ready)
	if not corpse.ready: return
	check("death has live possessions unless empty control",kind == "rat",expected.is_empty())
	check("source inventory relinquished",true,inventory.is_empty() or core.items.collections._records(inventory).is_empty())
	var stock: Dictionary = corpse_contents(subject)
	check("corpse has exact death inventory",expected,possessions(stock.get("entries",[])))
	check("all received items unequipped",true,stock.get("entries",[]).all(func(r): return not r.state.equipped))
	check("ready emptiness agrees with live actor",expected.is_empty(),corpse.empty)
	if not stock.ok or possessions(stock.entries) != expected: return
	await retrieve(corpse,stock.entries)
	check("death, retry and reopening preserve assignment",true,Equal.equal_input(assigned,core.items.loot._assigned))
	check("finished processing work released",true,corpse.requests.is_empty() and corpse.cleanup.is_empty() and corpse.transfers.is_empty() and corpse.work.is_empty() and core.interactions._moves.is_empty() and core.interactions._lease.is_empty())

func resume_interrupted(scope: String) -> void:
	var pending: Dictionary = core.corpses.projection(scope,subject)
	check("first transfer interrupted before publication",["controlled-after-transfer",false,false],[pending.reason,pending.ready,core.corpses.access(scope,subject).ok])
	if pending.reason != "controlled-after-transfer": return
	var moved: Array = core.items.collections._records(pending.container)
	check("one move committed",1,moved.size())
	check("in-flight custody conserved",expected,possessions(moved+core.items.collections._records(inventory)))
	var rng: Dictionary = core.randomness.snapshot()
	shell.pause(); shell.render()
	check("pending work blocks native capture","Unfinished corpse owner work requires recovery before capture.",core.corpses.persistence.capture_records(core.provider,scope).get("reason"))
	if not select_control("Retry remains preparation"): return
	await frames(2)
	select_control("Resume"); await frames(2)
	var complete: Dictionary = core.corpses.resume(scope,subject)
	check("one container after retry and duplicate",[true,pending.container,rng],[complete.ready,complete.container,core.randomness.snapshot()])

func retrieve(corpse: Dictionary, entries: Array) -> void:
	shell.interaction_targets.synchronize(); await frames(2); aim_remains(subject); await frames(2)
	var visual: Dictionary = shell.corpse_visuals.instances[subject]
	var centre: Node3D = visual.root.get_child(0)
	observations.floor_aim = core.interactions.target()
	check("floor ray identifies same corpse",corpse.corpse,observations.floor_aim.get("target",{}).get("id"))
	var direction: Vector3 = (centre.global_position-shell.view.camera.global_position).normalized()
	shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(direction.y))})
	await frames(2)
	observations.visual = [visual.corpse,visual.art,visual.fallback,str(centre.global_position)]
	check("matched corpse art without fallback",[corpse.corpse,false],[visual.corpse,visual.fallback])
	var target: Dictionary = core.interactions.target()
	observations.aim = target
	check("actual ray and Grab",["grab",corpse.corpse],[core.interactions.mode,target.get("target",{}).get("id")])
	if DisplayServer.get_name() != "headless": await capture(host,kind+"-aim")
	if stage == "loot-levitation":
		key(KEY_W,true)
		key(KEY_SPACE,true)
		shell.deliver_input()
		preload("res://tests/ph_levitation_cases.gd").sample(self,"aim")
	activate_edge(true)
	check("press alone leaves HUD live",false,shell.inventory_view.active())
	var started_open := Time.get_ticks_usec()
	activate_edge(false); shell.render()
	observations.first_open_us = Time.get_ticks_usec()-started_open
	await tick(2)
	observations.centre_activation = [core.interactions.last_result, shell.inventory_view.active()]
	if kind == "rat":
		check("actual unarmed empty control",["The body has no treasure.",false],[core.interactions.last_result.get("reason"),shell.inventory_view.active()])
		return
	var ui: RefCounted = shell.inventory_view
	check("release on visible body opens stock loot",true,ui.active())
	if not ui.active(): return
	var visible := visible_remote(ui,entries)
	observations.first = {"lease":core.interactions._lease.duplicate(true),"mode":ui.mode,"filter":ui.category,"visible":possessions(visible)}
	if DisplayServer.get_name() != "headless": await capture(host,kind+"-loot")
	check("exact remote and default Remove",[corpse.container,"remove"],[ui.context.remote.inventory,ui.mode])
	if odds != null:
		await odds.retrieve(self,ui,entries)
		return
	if stage in ["loot-levitation","loot-cast"]:
		await preload("res://tests/ph_levitation_cases.gd").exercise(self,ui,entries)
		return
	if stage == "loot-potion":
		await preload("res://tests/ph_potion_cases.gd").exercise(self,ui,entries)
		return
	if stage == "loot-bottles":
		await preload("res://tests/ph_potion_cases.gd").review_bottles(self,ui,entries)
		return
	check("first pane shows all actor possessions",expected,possessions(visible))
	var weapon: Array = visible.filter(func(r): return r.kind == "weapon" and r.id in observations.equipped)
	check("previously equipped weapon visible on first pane",true,not weapon.is_empty())
	if weapon.is_empty(): await close_inventory(); return
	var item: Dictionary = weapon[0]
	var stale: Dictionary = ui._capture(item,ui.context.remote)
	if stage == "loot-equip":
		await equip_from_remains(ui,item)
		await close_inventory()
		check("closed remains reject old weapon control","stale_ui",ui.activate(stale).kind)
		return
	var transfer := Time.get_ticks_usec()
	ui.buttons["item-remote-"+item.id.category+"-"+item.id.number].pressed.emit()
	observations.pickup_usec = Time.get_ticks_usec()-transfer
	shell.render(); await frames(3)
	observations.pickup = [ui.feedback,ui.notice,core.items.inspect(ui.context.session,item.id)]
	if DisplayServer.get_name() != "headless": await capture(host,kind+"-pickup")
	check("visible stock control transfers same weapon",ui.context.inventory,observations.pickup[2].record.custody.container)
	check("ordinary weapon transfer uses ordinary feedback","Took 1.",ui.notice)
	expected.erase(item.id.category+"/"+item.id.number)
	check("remaining custody",expected,possessions(corpse_contents(subject).entries))
	await close_inventory()
	if kind == "thief": await barrier(target.target,centre.global_position)
	if not await open_remains(subject): return
	check("reopened remains reject stale control","stale_ui",ui.activate(stale).kind)
	check("no duplicate or reroll",expected,possessions(corpse_contents(subject).entries))
	await take_gold(ui)
	if stage in WARDROBE_STAGES: await take_wardrobe_item(ui)
	await close_inventory()
	if stage not in ["loot-writer","loot-mod"] or not result().ok: return
	await save_branch("partial")
	if not result().ok or not await open_remains(subject): return
	await deplete(ui)
	await close_inventory()
	if not result().ok: return
	await save_branch("depleted")
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":branches,"subject":subject}).get_string_from_utf8())

func click_loot_control(ui: RefCounted, id: String) -> bool:
	var control: Button = ui.buttons.get(id)
	check("visible loot control "+id,true,control != null and control.is_visible_in_tree() and not control.disabled)
	if not checks.back().actual: return false
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point; motion.global_position = point
	host.get_viewport().push_input(motion,true); await frames(2)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed
		event.position = point; event.global_position = point
		var start := Time.get_ticks_usec()
		host.get_viewport().push_input(event,true)
		if not pressed and observations.has("gold_cost") and not observations.gold_cost.has("release_render_us"):
			var handled := Time.get_ticks_usec()
			shell.render()
			observations.gold_cost.release_render_us = Time.get_ticks_usec()-start
			observations.gold_cost.input_us = handled-start
			observations.gold_cost.refresh_us = observations.gold_cost.release_render_us-observations.gold_cost.input_us
		await frames(2)
	shell.render(); await frames(2)
	return true

func equip_from_remains(ui: RefCounted, item: Dictionary) -> void:
	var lease: String = ui.context.world_access
	var revision: int = ui._equipment.revision
	var receipts: Array = core.items.equipment._receipts.keys()
	var cues: int = host.controller.providers.inventory_art.equip_submissions
	if not await click_loot_control(ui,"mode-equip"): return
	check("Equip selected while weapon remains on corpse",["equip",expected],[ui.mode,possessions(corpse_contents(subject).entries)])
	if not result().ok: return
	var key: String = "item-remote-"+item.id.category+"-"+item.id.number
	if not await click_loot_control(ui,key): return
	var read: Dictionary = core.items.inspect(ui.context.session,item.id)
	observations.direct_equip = {"item":read,"feedback":ui.feedback,"notice":ui.notice}
	check("same weapon survives direct equip",true,read.ok and possessions([read.record]) == possessions([item]))
	if not read.ok: return
	check("single click changes custody and equips",[ui.context.inventory,true,revision+1],[read.record.custody.container,read.record.state.equipped,ui._equipment.revision])
	check("weapon bound on player",true,ui._equipment.items.values().any(func(row): return row.id == item.id))
	check("one cue and no equipment delivery left",[cues+1,receipts],[host.controller.providers.inventory_art.equip_submissions,core.items.equipment._receipts.keys()])
	check("same lease remains open on refreshed Equip pane",[true,lease,"equip","",false],[ui.active(),core.interactions._lease.get("id"),ui.mode,ui.feedback,ui.buttons.has(key)])
	expected.erase(item.id.category+"/"+item.id.number)
	check("direct equip removes only that weapon",expected,possessions(corpse_contents(subject).entries))
	if not result().ok: return
	if DisplayServer.get_name() != "headless": await capture(host,"thief-direct-equip")
	var gold_mode := "remove" if OS.get_environment("PH_GOLD_CONTROL") == "remove" else "equip"
	if not await click_loot_control(ui,"mode-"+gold_mode): return
	check("Gold mode selected",gold_mode,ui.mode)
	await take_gold(ui)
	if not result().ok: return
	if gold_mode == "equip":
		var arrows: Array = corpse_contents(subject).entries.filter(func(row): return row.stack_type == "arrow")
		check("Mixed corpse includes arrows",true,not arrows.is_empty())
		if arrows.is_empty(): return
		var stack: Dictionary = arrows[0]
		var before: int = core.items.collections._serial
		var gear: Dictionary = ui._equipment.duplicate(true)
		if not await click_loot_control(ui,"item-remote-stack-"+stack.id.number): return
		check("Equip takes mixed arrows without displacing weapon",["Took %d." % stack.quantity,gear,before+1,false],[ui.notice,ui._equipment,core.items.collections._serial,corpse_contents(subject).entries.any(func(row): return row.id == stack.id)])
	if not await click_loot_control(ui,"mode-remove"): return
	await deplete(ui)
	check("taking remaining items updates corpse emptiness",true,core.corpses.projection(ui.context.session,subject).empty)
	check("taking remaining items preserves equipped weapon",true,core.items.inspect(ui.context.session,item.id).record.state.equipped)

func barrier(target: Dictionary, centre: Vector3) -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE*0.12
	shape.shape = box; wall.add_child(shape); host.add_child(wall)
	# Inside the sphere, beyond the first ray hit but before the source.
	var hit := Vector3(target.hit[0],target.hit[1],target.hit[2])
	wall.global_position = hit.lerp(centre,0.5); await frames(2)
	check("protruding query surface still hit",target.id,core.interactions.target().get("target",{}).get("id"))
	check("hidden body rejects access behind exposed surface",false,core.interactions._current(target))
	activate_edge(true); activate_edge(false); shell.render(); await tick(2)
	check("no lease through barrier",true,core.interactions._lease.is_empty() and not shell.inventory_view.active())
	wall.free(); await frames(2)
	check("clear sight restores eligibility",true,core.interactions._current(target))

func take_gold(ui: RefCounted) -> void:
	var coins := visible_remote(ui,corpse_contents(subject).entries).filter(func(r): return r.kind == "money")
	check("actual gold visible on reopen",1,coins.size())
	if coins.size() != 1: return
	var coin: Dictionary = coins[0]
	var purse: int = Currency.snapshot(ui).quantity
	var key: String = "item-remote-"+coin.id.category+"-"+coin.id.number
	var mode: String = ui.mode
	var art: RefCounted = host.controller.providers.inventory_art
	var serial: int = core.items.collections._serial
	var worn: Dictionary = ui._equipment.duplicate(true)
	var stale: Dictionary = ui._capture(coin,ui.context.remote)
	var cues := [art.pickup_submissions,art.equip_submissions]
	if OS.get_environment("PH_GOLD_COST") == "1":
		var epoch: int = ui._generation
		await frames(10)
		var samples := []
		for i in 24:
			var start := Time.get_ticks_usec()
			ui.set_mode("remove" if i%2 == 0 else "equip")
			samples.append(Time.get_ticks_usec()-start)
		ui.set_mode(mode)
		observations.gold_cost = {"mode_us":samples,"idle_builds":ui._generation-epoch,"buttons":ui.buttons.size(),"rows":expected.size(),"pack":core.items.collections._records(ui.context.inventory).size()}
		check("No idle or mode builds",epoch,ui._generation)
	if not await click_loot_control(ui,key): return
	observations.gold_action = [mode,ui.notice,ui.feedback,art.pickup_submissions-cues[0],core.items.collections._serial-serial]
	check("Gold feedback and one transfer",[mode,"Took %d." % coin.quantity,"",1,1],observations.gold_action)
	check("Retired control","stale_ui",ui.activate(stale).kind)
	check("Gold refresh preserves gear and mode",[mode,worn,false,cues[0]+1,cues[1],serial+1],[ui.mode,ui._equipment,ui.buttons.has(key),art.pickup_submissions,art.equip_submissions,core.items.collections._serial])
	observations.gold = [purse,coin.quantity,Currency.snapshot(ui).quantity]
	check("gold adds exactly once",purse+coin.quantity,observations.gold[2])
	expected.erase(coin.id.category+"/"+coin.id.number)
	check("only coin stack removed",expected,possessions(corpse_contents(subject).entries))

func deplete(ui: RefCounted) -> void:
	for item: Dictionary in corpse_contents(subject).entries:
		var key: String = "item-remote-"+item.id.category+"-"+item.id.number
		check("remaining control available "+key,true,ui.buttons.has(key))
		if not ui.buttons.has(key): return
		ui.buttons[key].pressed.emit(); shell.render(); await frames(2)
		check("remaining possession transferred "+key,true,ui.feedback.is_empty() and not possessions(corpse_contents(subject).entries).has(item.id.category+"/"+item.id.number))
		if not checks.back().actual: return
	check("depleted corpse empty",[],corpse_contents(subject).entries)

func population_reader() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
	var saved: Dictionary = decoded.get("value",{})
	check("two real branches available",2,saved.get("branches",[]).size())
	if saved.get("branches",[]).size() != 2: return
	subject = saved.subject
	for branch: Dictionary in saved.branches:
		await load_slot(branch.identity)
		check("native continuation ready "+branch.label,true,core.snapshot().ready)
		if not core.snapshot().ready: observations.failure = core._receipts; return
		var hold: int = core.gates.acquire("loot-restore",core.snapshot().session,["simulation","input"])
		compare_branch(branch.state,branch.label)
		core.gates.release(hold,"loot-restore")
		var entries: Array = corpse_contents(subject).entries
		if branch.label == "partial":
			check("partial contents remain",true,not entries.is_empty())
			if not await open_remains(subject): return
			check("actual restored first pane",possessions(entries),possessions(visible_remote(shell.inventory_view,entries)))
			await close_inventory()
			await return_title()
		else:
			check("no refill after load",[],entries)
			shell.interaction_targets.synchronize(); await frames(2); aim_remains(subject)
			activate_edge(true); activate_edge(false); shell.render(); await tick(2)
			check("depleted remains correctly report empty","The body has no treasure.",core.interactions.last_result.get("reason"))
	await return_title()

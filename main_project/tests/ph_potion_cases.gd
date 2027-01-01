extends RefCounted
## Only the archer supplement is controlled. The player starts via New Game.
const Files = preload("res://tests/ph_crossing_mods.gd")
const HEAL := "potion-4975678"

static func enter(t, fixture: Dictionary) -> bool:
	var controller: RefCounted = t.host.controller
	var mods: RefCounted = controller.mods
	var root: String = mods.root.path_join("Mods/Archer")
	var package: Dictionary = t.manifest("archer.doses")
	package.capabilities = ["data.loot-v1"]
	package.content = ["pool.json","stage.json"]
	var source := {"source":"Controlled Healing and contextual pickup supplement"}
	var pool := {"id":"archer-healing","value":{"schema":"loot-v1","kind":"pool","provider":"item.generated-v1","candidates":[HEAL],"provenance":source}}
	var stage := {"id":"healing","mode":"guaranteed","chance":100,"count":3,"pool":pool.id,"provenance":source}
	var flight: bool = t.stage in ["loot-levitation","loot-cast"]
	if flight:
		pool.value.candidates = ["potion-228890"]
		source.source = "Controlled Levitation supplement"
	var pools := [pool]
	var stages := [stage]
	for profile: String in ["dfu-item-008","dfu-item-140","dfu-item-135"]:
		if flight: break
		var id := "archer-"+profile
		pools.append({"id":id,"value":pool.value.merged({"candidates":[profile]},true)})
		stages.append(stage.merged({"id":id,"pool":id,"count":1},true))
	var patch := {"id":"dungeon-archer-loot","value":{"stages":stages}}
	if not Files._put(root.path_join("pool.json"),Files.envelope("item.loot","catalog","add",pools)) or not Files._put(root.path_join("stage.json"),Files.envelope("item.loot","catalog","patch",[patch])) or not Files._put(root.path_join("mod.json"),package) or not Files._enable(mods,package.id): return false
	controller.select_folder(fixture.classic_source)
	t.check("controlled supplement published",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok:
		t.observations.failure = controller.prepared_content
		return false
	controller.continue_to_menu("run")
	t.host.render()
	t.shell.synchronize_startup()
	t.host.set_physics_process(false)
	var course = load("res://tests/created_entry_cases.gd").new()
	course.host = t.host
	course.core = t.core
	course.shell = t.shell
	course.sandbox = t.sandbox
	course.stage = t.stage
	course.checks = t.checks
	course.observations = t.observations
	t.core.terminal.connect(func(outcome):
		course.ready_at = Time.get_ticks_usec()
		course.outcomes.append(outcome.duplicate(true))
		if t.core.snapshot().ready: t.observations.ready_clock = t.core.calendar.query()
	,CONNECT_ONE_SHOT)
	course.creator.sandbox = t.sandbox
	controller.settings.effective["media/creation_videos"] = false
	await course.settle()
	var ready: bool = await course.build("list","class-16") and await course.submit_game()
	t.check("created PH player",true,ready)
	return ready

static func _storage(t) -> void:
	var move: RefCounted = t.core.interactions
	var actor: String = t.core.player_actor
	var facts := {"property":"owned","owner":actor,"quest":"none","inspection":"none","required":[]}
	var fixture := {"category":"fixture","fixture":{"role":"storage"}}
	for target: Dictionary in [fixture,{"category":"ordinary"}]:
		t.check("Owned "+target.category+" needs explicit storage policy","owned_storage",move._drink_permission(target,facts,actor))
		for denied: Dictionary in [{"owner":"another"},{"property":"private"},{"property":"shop"},{"quest":"required"},{"inspection":"required"},{"required":["LAW"]},{"required":["QUEST"]}]:
			t.check("Reject "+target.category+" "+str(denied),"",move._drink_permission(target,facts.merged(denied,true),actor))
	fixture.fixture.role = "shop"
	t.check("No ownership shortcut for shop shelf","",move._drink_permission(fixture,facts,actor))

static func _contextual(t, ui: RefCounted, entries: Array) -> bool:
	var items: RefCounted = t.core.items
	var art: RefCounted = t.host.controller.providers.inventory_art
	if not await t.click_loot_control(ui,"mode-equip"): return false
	await t.take_gold(ui)
	if not t.result().ok: return false
	for profile: String in ["dfu-item-008","dfu-item-140","dfu-item-135",HEAL]:
		var rows: Array = entries.filter(func(r): return r.profile == profile)
		t.check("generated "+profile,true,not rows.is_empty())
		if rows.is_empty(): return false
		var row: Dictionary = rows[0]
		var key: String = "item-remote-"+row.id.category+"-"+row.id.number
		t.check("Visible "+profile,true,ui.buttons.has(key))
		if not ui.buttons.has(key): return false
		ui.buttons[key].grab_focus()
		await t.frames(3)
		var wear := profile == "dfu-item-135"
		var prior := [ui._equipment.revision,art.equip_submissions,items.collections._serial]
		if not await t.click_loot_control(ui,key): return false
		var read: Dictionary = items.inspect(ui.context.session,row.id)
		t.observations[profile] = [ui.notice,ui.feedback,read]
		var sound := wear and not str(art.equip_sound(row,ui.context.layout)).is_empty()
		t.check("One click "+profile,["equip","",prior[0]+int(wear),prior[1]+int(sound),prior[2]+1,false],
			[ui.mode,ui.feedback,ui._equipment.revision,art.equip_submissions,items.collections._serial,ui.buttons.has(key)])
		t.check("Preserve unit "+profile,true,read.ok and read.record.custody.container == ui.context.inventory and read.record.state == row.state.merged({"equipped":wear},true))
		if wear:
			t.check("Ring uses actual slot",true,ui._equipment.items.values().any(func(v): return v.id == row.id and v.slot.begins_with("ring-")))
			t.check("Worn ring retains valid contents",true,items.special_record(read.record))
		if not t.result().ok: return false
	return true

static func exercise(t, ui: RefCounted, entries: Array) -> void:
	_storage(t)
	var bottles := entries.filter(func(r): return r.profile == HEAL)
	t.check("guaranteed archer drop",[1,1,1],bottles.map(func(r): return r.quantity))
	if bottles.size() != 3: return
	var items: RefCounted = t.core.items
	if not await _contextual(t,ui,entries): return
	if not await t.click_loot_control(ui,"mode-remove"): return
	for dose: Dictionary in bottles.slice(1):
		if not await t.click_loot_control(ui,"item-remote-"+dose.id.category+"-"+dose.id.number): return
		t.check("Remove takes Healing",false,items.inspect(ui.context.session,dose.id).ok)
	if not t.result().ok: return
	var stack: Dictionary = items.collections._records(ui.context.inventory).filter(func(r): return r.profile==HEAL)[0]
	var put: Dictionary = ui._transfer(ui._capture(stack,ui.context),2,false)
	t.check("return two merged doses",true,put.ok)
	if not put.ok:
		t.observations.put = put
		return
	var bottle: Dictionary = items.collections._records(ui.context.remote.inventory).filter(func(r): return r.profile==HEAL)[0]
	t.shell.render()
	await t.frames(3)
	var remote: Dictionary = items.inspect(ui.context.session,bottle.id).record
	var pack: Array = items.collections._records(ui.context.inventory)
	var carried: Array = pack.filter(func(r): return r.profile == HEAL)
	t.check("two remote and one carried",true,remote.quantity == 2 and carried.size()==1 and carried[0].quantity==1)
	if carried.is_empty(): return
	var samples := []
	for i in 12:
		var start := Time.get_ticks_usec()
		t.shell.render()
		samples.append(Time.get_ticks_usec()-start)
		await t.frames(1)
	var epoch: int = ui._generation
	await t.frames(6)
	t.observations.refresh = {"us":samples,"remote":items.collections._records(ui.context.remote.inventory).size(),"pack":pack.size(),"buttons":ui.buttons.size(),"idle_builds":ui._generation-epoch}
	t.check("idle retains controls",epoch,ui._generation)
	var key: String = "item-remote-"+remote.id.category+"-"+remote.id.number
	ui.buttons[key].grab_focus()
	await t.frames(3)
	var point: Vector2 = ui.buttons[key].get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	t.host.get_viewport().push_input(motion,true)
	await t.frames(4)
	t.check("localized hover name","Potion of Healing",ui._name(remote))
	if DisplayServer.get_name() != "headless": await t.capture(t.host,"healing-hover")
	if not await t.click_loot_control(ui,"mode-info") or not await t.click_loot_control(ui,key): return
	t.observations.potion_info = ui.feedback
	if DisplayServer.get_name() != "headless": await t.capture(t.host,"healing-info")
	t.check("localized stack Info","Potion of Healing\nWorth: 100 gold\nWeight: 0.50 kilograms",ui.feedback)
	if not await t.click_loot_control(ui,"notice/dismiss"): return
	t.shell.render()
	await t.frames(2)
	if not await t.click_loot_control(ui,"mode-use"): return
	var scope: String = ui.context.session
	var owner: Object = ui.requester.get_ref()
	var stale: Dictionary = ui._capture(remote,ui.context.remote)
	var c: RefCounted = t.core
	var actor: String = c.player_actor
	var capacity: Dictionary = items.capacity.projection(owner,ui.context,ui.context.inventory)
	# Ballast on one unrelated item in this disposable session. Preserve
	# the real CHAR limit, accounting quantum and positive intake check.
	var ballast: Dictionary = pack.filter(func(r): return r.quantity == 1 and r.kind != "money" and r.kind != "potion")[0]
	var live: Dictionary = items._possessions[items._id_key(ballast.id)]
	var previous: int = live.weight_nanokg
	live.weight_nanokg += (capacity.capacity-capacity.load)*int(capacity.accounting.quantum_nanokg)
	items.capacity._loads.clear()
	var full: Dictionary = items.capacity.projection(owner,ui.context,ui.context.inventory)
	t.check("at capacity",full.capacity,full.load)
	t.check("actual Take cannot fit even one","admission_rejected",ui._transfer(stale,1,false).kind)
	var maximum: int = c.actors.vital_projection(scope,actor).maximum.health
	t.check("injured drinker",true,t.set_population_pool(actor,"health",maximum-5).ok)
	var events := []
	var audio: Variant = t.shell.local_audio
	var before: int = audio.submissions
	var hear := func(event: Dictionary): events.append([event.actual,audio.submissions-before])
	c.health_effects.applied.connect(hear)
	if not await t.click_loot_control(ui,key): return
	t.observations.use = [ui.feedback,items.inspect(scope,remote.id)]
	var one: Dictionary = items.inspect(scope,remote.id).get("record",{})
	t.check("one under same ID with advanced revision",true,one.get("quantity")==1 and one.revision==remote.revision+1 and one.state == remote.state)
	t.check("exact recovery and one cue after delivery",true,events == [[5,0]] and audio.submissions==before+1 and c.actors.vital_projection(scope,actor).current.health==maximum)
	t.check("old row cannot spend more",false,ui.activate(stale).ok)
	t.check("still open with refreshed row",true,ui.active() and ui.mode=="use" and ui.buttons.has(key))
	if DisplayServer.get_name() != "headless": await t.capture(t.host,"healing-after")
	if one.get("quantity")==1 and ui.buttons.has(key):
		await t.click_loot_control(ui,key)
		t.check("no-benefit drink retires last unit",true,not items.inspect(scope,remote.id).ok and not ui.buttons.has(key))
		t.check("one cue per committed drink",true,events==[[5,0],[0,1]] and audio.submissions==before+2 and audio._clips.has(JSON.stringify({"classic_id":349})))
	t.observations.drinks = [events,audio.submissions-before]
	c.health_effects.applied.disconnect(hear)
	live.weight_nanokg = previous
	items.capacity._loads.clear()
	t.check("identical carried unit untouched",carried[0],items.inspect(scope,carried[0].id).record)
	await t.close_inventory()
	t.check("closed lease rejected",false,items.use_item(owner,stale).ok)
	if not await t.open_population_remains(t.subject): return
	t.check("depletion persists through Grab",true,ui.active() and not ui.buttons.has(key) and ui.context.world_access != stale.world_access)
	await t.close_inventory()

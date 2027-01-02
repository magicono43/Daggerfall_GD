extends "res://tests/title_cases.gd"
## Production title, real providers and immutable captures. Only entropy,
## hardware events and the explicitly selected failure boundary are controlled.
const Creator = preload("res://tests/creation_identity_ui_cases.gd")
const Custom = preload("res://scripts/char/custom_career.gd")
const Gate = preload("res://tests/ph_crossing_mods.gd")
const Climate = preload("res://tests/climate_course.gd")
var storm := false
var gate := ""
var opening_case := ""
var reread := false
const OpeningCases = preload("res://tests/opening_cases.gd")
var creator := Creator.new()
var view: RefCounted
var outcomes := []
var admitted := {}
var expected := {}
var mode := "vanilla-ranked-v1"
var modified := false
var expanded := false
var measured := []
var character_ids := []
var visible_course := false
var lights := false
var expected_weapon := ""
var submitted_at := 0
var ready_at := 0
var expected_opening: int = preload("res://scripts/time/calendar.gd").from_classic(523530).timestamp
var biography_case := ""
const REGION := "packs/classic#region-17"
const OTHER := "packs/classic#region-18"
const EXTRA := "packs/ph.creation#coast"

class Probe extends "res://scripts/econ/accounts.gd":
	var installs := 0
	var callbacks := []
	var reservations := []
	var deny := false
	var reads := 0
	var gated := false

	func _install(scope: String, facts: Dictionary, linked: bool) -> void:
		installs += 1
		super._install(scope,facts,linked)

	func status(scope: String, character: String, locale: String) -> Dictionary:
		reads += 1
		return super.status(scope,character,locale)

	func _baseline(character: Variant) -> Dictionary:
		if deny:
			deny = false
			return failure("Regional account setup failed.")
		return super._baseline(character)

	func initialize(owner: Object, ticket: Dictionary, character: String) -> Dictionary:
		var core: RefCounted = _core.get_ref()
		if core.fresh_entry_current(owner,ticket): reservations.append(character)
		var result := super.initialize(owner,ticket,character)
		if not result.ok: return result
		var again := super.initialize(owner,ticket.duplicate(),character)
		var wrong := super.initialize(owner,ticket,character+"0")
		var foreign := super.initialize(self,ticket,character)
		var stale := super.initialize(owner,ticket.merged({"scope":"other"},true),character)
		var retry: Dictionary = core.actors.save_characters.allocate(owner,ticket)
		var clock: Dictionary = core.calendar.query()
		gated = clock.session==ticket.scope and clock.timestamp==core.calendar._fresh_origin and clock.fraction==0 and not core.gates.gameplay_input()
		callbacks.append([ticket,character,again==result and not wrong.ok and not foreign.ok and not stale.ok and retry.get("character")==character and not core.snapshot().ready and not core.gates.simulation() and revision==1 and _facts.balances.is_empty()])
		return result

func probe() -> Probe:
	core.retiring.disconnect(core.economy.retire)
	core.economy = Probe.new(core)
	core.retiring.connect(core.economy.retire)
	return core.economy

func accounts(amount := 0) -> bool:
	var e: RefCounted = core.economy
	var scope: String = core.snapshot().session
	var id: String = core.saves.current_character()
	var first: Dictionary = e.account(scope,id,REGION)
	check("regional account ready",true,first.ok)
	if not first.ok: return false
	var coverage: Dictionary = e._facts.coverage
	check("all published regions",62+(64 if expanded else 0),coverage.size())
	check("origin keys",true,coverage.keys().all(func(key): return e.account(scope,id,key).region.package==coverage[key]))
	check("separate regional balances",[amount,0,0],[first.deposit,e.account(scope,id,OTHER).deposit,e.account(scope,id,"packs/classic#region-02").deposit])
	check("no loan or default",true,first.debt==0 and first.loan==null and first.due==null and not first.defaulted)
	check("unknown and foreign fail",true,not e.account(scope,id,"unknown").ok and not e.account(scope,id+"0",REGION).ok and e.status("old",id,"en").kind=="stale")
	var rights: Dictionary = e.property(scope,id)
	check("no property",true,rights.ok and rights.ship==null and rights.homes.is_empty() and rights.storage.is_empty())
	rights.homes.append("foreign")
	first.region.package = "fake"
	check("detached reads",true,e.account(scope,id,REGION).region.package==coverage[REGION] and e.property(scope,id).homes.is_empty())
	check("no initializer after reveal",false,e.initialize(core.provider,core.ticket(),id).ok)
	if expanded: check("authored fresh coverage",true,coverage.get(EXTRA)==PACKAGE and e.account(scope,id,EXTRA).deposit==0)
	if stage=="created-smoke":
		for fault in ["currency","fraction","overflow","duplicate","rights","origin","missing","kind","loan","negative","zero"]:
			var p: Dictionary = e._facts.duplicate(true)
			match fault:
				"currency": p.unit = "incompatible"
				"fraction": p.balances[REGION] = 0.125
				"overflow": p.balances[REGION] = 9007199254740992
				"duplicate":
					var encoded := Bundle.json_bytes(p).get_string_from_utf8()
					var key := JSON.stringify(REGION)+":"
					check("duplicate region key rejected",false,Plain.new().decode(encoded.replace(key,key+"\"duplicate\","+key).to_utf8_buffer()).ok)
					continue
				"rights": p.property.ship = "unapproved"
				"origin": p.coverage[REGION] = "other"
				"missing": p.coverage.erase(OTHER)
				"kind": p.coverage["packs/classic#extent"] = "wrong-kind"
				"loan": p.loan = 1
				"negative": p.balances[REGION] = -1
				"zero": p.balances[REGION] = 0
			check("reject "+fault,false,e.save_validate(p).ok)
	check("no retained CHAR proof",false,core._operation.has("character_reservation"))
	return true

func exercise(audit: RefCounted) -> void:
	if not await prepare_title(audit): return
	await created_course()

func prepare_title(audit: RefCounted) -> bool:
	bind_title(audit)
	gate = audit.fixture.get("gate","")
	storm = audit.fixture.get("climate",false)
	opening_case = audit.fixture.get("opening","")
	reread = audit.fixture.get("reread",false)
	expanded = audit.fixture.get("extra_regions",false) or audit.fixture.get("created_mod",false)
	biography_case = audit.fixture.get("biography_case","")
	creator.sandbox = sandbox
	var c: RefCounted = host.controller
	if stage not in ["created-read","created-doll-read","traits-read","created-first","created-return","created-travel","created-market","created-changed"]:
		if c.route != "mandatory_setup": return false
		c.settings.effective["startup/show_setup"] = true
		if stage=="created-failure":
			# Day 152 is normally summer. Shift its boundary and the opening
			# date together so neither stock seasons nor stock winter can pass.
			var opening := {"year":405,"month":6,"day":2,"hour":13,"minute":30,"second":0,"millisecond":0}
			var dates := {"opening":opening,"seasons":{"winter":331,"spring":61,"summer":153,"fall":241}}
			expected_opening = preload("res://scripts/time/calendar.gd").encode(opening).timestamp
			write(c.mods.root.path_join("Overrides/calendar.json"),JSON.stringify({"domain":"time.calendar","path":"policy","operation":"patch","entries":[{"id":"world","value":dates}]}))
		if biography_case in ["direct","split"]:
			var formats = preload("res://scripts/data/actor_input_formats.gd")
			var bytes := FileAccess.get_file_as_bytes(audit.fixture.classic_source.path_join("BIOG00T0.TXT"))
			var template: Dictionary = formats.biography(bytes,"BIOG00T0.TXT").records.biography
			template.erase("kind")
			if biography_case=="split":
				var part: Dictionary = formats.effect("rf82 +1").value
				part.policy = "dfu"
				template.questions[10].answers[1].effects = [part,part]
			patch(c.mods.root.path_join("Overrides/arkay.json"),{"data":template},"actor.inputs","biog00t0")
		if expanded:
			var directory: String = c.mods.root.path_join("Mods/Origin")
			write_regions(directory)
			if stage!="created-mod":
				var package := manifest(PACKAGE)
				package.content = ["regions.json"]
				package.capabilities = ["data.geography-inputs-v1"]
				write(directory.path_join("mod.json"),JSON.stringify(package))
				c.mods.rescan()
				if not c.mods.edit(PACKAGE,"toggle").ok or not c.mods.save_profile().ok: return false
		if stage == "created-mod":
			if not await install(audit): return false
		else:
			if gate != "":
				if not Gate.install(c.mods,"invalid" if gate=="loose" else gate) or not c.mods.save_profile().ok: return false
			if storm and not Climate.install(self,c): return false
			c.select_folder(audit.fixture.classic_source)
			await audit.wait_route()
			if gate=="loose":
				var issues: Array = c.prepared_content.get("issues",[])
				observations.rejected = issues
				check("bad return blocks publication",true,c.route=="package_recovery" and c.providers.definitions.content_ticket()==-1 and issues.any(func(i): return i.get("record")=="arrival" and i.get("provider",{}).get("provider")==Gate.ID))
				if not Gate.install(c.mods,gate) or not select_control("Retry"): return false
				await audit.wait_route()
		if c.route != "optional_setup": observations.issues = c.prepared_content.get("issues",[c.result])
		check("source ready","optional_setup",c.route)
		if c.route != "optional_setup": return false
		check("direct cold load",true,c.settings.apply({"startup/show_setup":false}).ok)
		if not select_control("Continue"): return false
		await audit.wait_route()
		if c.result.get("kind") == "unsaved_profile":
			if not select_control("Save and Continue"): return false
			await audit.wait_route()
	check("stock locked publication",true,c.menu_entered and c.providers.definitions.content_ticket() >= 0)
	if not c.menu_entered: return false
	if storm: Climate.publication(self,c)
	if gate != "":
		var registry: RefCounted = c.providers.definitions
		var winner: Dictionary = registry.query(Gate.DOMAIN,"packs/ph","entrance").record
		check("locked gate",true,c.mods.locked and registry.preparation_gate().kind=="locked")
		check("named installed door",true,winner.fields.doorway.provider==Gate.ID and winner.value.doorway=="woodland-gate" and winner.value.arrival=="woodland-return")
		check("offset field winner","@loose" if gate=="loose" else Gate.ID,winner.fields.outside_offset.provider)
	await settle()
	core.terminal.connect(func(r: Dictionary):
		ready_at = Time.get_ticks_usec()
		if r.kind == "Succeeded" and core.snapshot().ready:
			observations.ready_clock = core.calendar.query()
			observations.ready_memory = OS.get_static_memory_usage()
			observations.ready_weather = core.world._state.weather.duplicate(true)
		outcomes.append(r.duplicate(true)))
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	c.settings.effective["media/creation_videos"] = stage in ["created-read","created-clips"]
	modified = audit.fixture.get("created_mod",false)
	if modified: modified_content(c)
	elif stage == "created-smoke":
		var registry: RefCounted = c.providers.definitions
		var raw: Dictionary = registry.query("item-spell.inputs","catalog","classic-spell-001").record.value
		check("native ITEM source stays unchanged",true,raw.data.element == 1 and not raw.input.has("correction"))
		var spell: Dictionary = registry.point_query("magic.definitions",{"op":"spell","id":"classic-spell-001"})
		check("only MAGIC interprets pinned Buoyancy",true,spell.ok and spell.spell.element == "magic" and spell.spell.provenance.raw.element == 1 and spell.spell.provenance.input.correction.rule == "ph-buoyancy-element-v1")
	if opening_case=="pack" and stage=="created-mod": OpeningCases.Packs.remap(self,c)
	var clips := []
	shell.creation_cinematics.attempt_ended.connect(func(target: String, kind: String): clips.append({"target":target,"kind":kind}))
	observations.clips = clips
	return true

func created_course() -> void:
	if stage=="created-market":
		await Climate.reader(self,Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("created-save.json"))).value)
		return
	if opening_case=="warning": OpeningCases.deny(self,"@quest:if-away")
	if biography_case!="":
		await arkay()
		return
	if stage in ["created-first","created-return","created-travel","created-changed"]:
		await exterior_reader()
		return
	if stage == "created-read":
		if not reread and opening_case!="changed" and not await toggle_start(true): return
		await read_character()
		return
	if stage == "created-failure":
		if not await outside_failure(): return
	elif stage == "created-outside":
		visible_course = true
		if not await preferences() or not await build("list") or not await submit_game(): return
		var window: RefCounted = core.world.residency._window
		if gate=="installed":
			window.metrics = {"initial":window._slots.size()}
			for i in 600:
				if not window.pending(): break
				await frames(1)
			observations.neighbors = window.metrics.duplicate()
			window.metrics = {"slots":window._slots.size()}
			await frames(12)
			observations.idle = window.metrics.duplicate()
			check("settled terrain idle",true,not window.pending() and window.metrics.size()==1)
			window.metrics.clear()
		await creator.image(host,"outside.png")
		if storm: Climate.inspect_view(self,false,"created_exterior")
		if not await write_character(): return
	elif stage == "created-repeat":
		if not await repeat(): return
	elif stage == "created-exit":
		if not await build("list") or not await submit_game() or not await passage(): return
	elif stage == "created-recovery":
		if not await recovery(): return
	elif stage in ["created-write","created-mod"]:
		visible_course = true
		if not await preferences(): return
		if not await build("list" if modified else "custom"): return
		if not await submit_game(): return
		if not await play(): return
		if not await write_character(): return
	else:
		if stage == "created-clips":
			var cases := preload("res://tests/creation_cinematic_cases.gd").new()
			checks.append_array(await cases.qualify(host))
			if not checks.all(func(r): return r.expected == r.actual): return
		if not await build("list"): return
		if not await submit_game(): return
		if stage == "created-clips" and not await quit_during_intro(): return
		if opening_case=="pointer":
			var lessons := OpeningCases.new()
			lessons.setup(self)
			if not lessons.expire(1,"page1") or not await lessons.page("1013",KEY_N): return
			await frames(14)
			check("tutorial decline settled",true,core.quests.view(1).is_empty() and core.quests._flags.get("dfu:await-quest-255",false))
		elif stage == "created-smoke" and not await history_keys(): return
	observations.created_complete = true

func arkay() -> void:
	var file := sandbox.path_join("created-save.json")
	var f: RefCounted = core.factions
	var saved := {}
	if stage=="created-read":
		saved = Plain.new().decode(FileAccess.get_file_as_bytes(file)).value
		var started := Time.get_ticks_usec()
		await load_slot(saved.identity)
		observations.load_us = Time.get_ticks_usec()-started
		check("fresh loaded",true,core.snapshot().ready and f._values==saved.values and f.revision==1 and core.creation.token().is_empty())
		if not core.snapshot().ready: return
	else:
		visible_course = true
		if not await build("list"): return
		var active := preload("res://scripts/char/created_player.gd").faction_effects(expected)
		observations.effects = active
		check("isolated Arkay obligations",true,active.size()==(2 if biography_case=="split" else 1) and active.all(func(e): return e.target=="classic.faction:82" and e.policy==("direct" if biography_case=="direct" else "dfu")))
		if not await submit_game(): return
	var vector := [[98,-2],[21,5],[82,5],[83,2],[453,2],[454,2],[456,2],[455,2],[241,2],[450,5],[240,5],[810,2],[813,2],[811,2]]
	var data: Dictionary = f._read("initial")
	var writes := []
	for item in vector:
		var id: String = data.aliases[str(item[0])]
		writes.append([id,item[1]])
		var delta: int = item[1]
		if biography_case=="direct": delta = 5 if item[0]==82 else 0
		if biography_case=="split": delta = 2 if item[1]==5 else 0
		data.values[id] += delta
	var order: Array = f.Routes.legacy_writes(f._links,data.aliases["82"],5)
	observations.arkay = order
	check("ordered compatibility contributions",writes,order)
	check("all standing values match exactly",true,f._values==data.values)
	check("one +2 differs from two +1",true,f.Routes.plan(f._links,data.values,data.aliases["82"],2,"dfu").results[data.aliases["98"]].actual==-1)
	if stage!="created-read":
		var started := Time.get_ticks_usec()
		var identity := await save_named("Arkay")
		observations.save_us = Time.get_ticks_usec()-started
		if identity.is_empty(): return
		write(file,Bundle.json_bytes({"identity":identity,"values":f._values}).get_string_from_utf8())
	await return_title()
	check("retire political state",true,f._links.graph.is_empty() and f._values.is_empty() and f._pending.is_empty())
	observations.created_complete = true

func grant_table() -> bool:
	var mage := [0,35,1,86,7]
	var hybrid := [7,41,35]
	var spells := [mage,hybrid,[7,1,35],mage,[86,1,0,35],[41,1],[35]]
	var weapons := [116,119,119,116,124,116,116,114,119,116,116,120,115,130,127,126,118,120,120,120]
	var table: Dictionary = core.actors.definitions.query("session.scenarios","catalog",GRANTS).record.value
	var input := expected.duplicate(true)
	var player := preload("res://scripts/char/created_player.gd").capture(input)
	var bad := table.duplicate(true)
	bad["class-00"].spells.append("missing-spell")
	check("required unknown spell fails",false,core.provider.plan_grants(input,player,bad).ok)
	var obligations: Array = input.draft.selections.biography.intent.obligations
	input.draft.retained["ignored-biography"] = obligations.duplicate(true)
	input.draft.selections.biography.intent.obligations = []
	for n in weapons.size():
		player.career = "class-%02d"%n if n<18 else "custom"
		if n>=18:
			player.choices.custom_career = {"tiers":{"primary":["running"],"major":["mysticism" if n==18 else "climbing"],"minor":["destruction"]}}
		var known: Array = spells[n] if n<7 else (hybrid if n==18 else [])
		var wanted := [["dfu-item-"+str(weapons[n]),"steel" if n in [0,3,7,12,14] else "iron",1]]
		if n==13: wanted.append_array([["dfu-item-127","steel",1],["dfu-item-131","",24]])
		for use_lights in [false,true]:
			input.start.item_lights = use_lights
			var plan: Dictionary = core.provider.plan_grants(input,player,table)
			if not plan.ok: return false
			var gear := []
			var supplies := {}
			for grant in plan.kit.entries:
				if grant.has("slot"): supplies[grant.slot] = grant.profile
				elif grant.has("material") or grant.profile=="dfu-item-131": gear.append([grant.profile,grant.get("material",""),grant.quantity])
				else: supplies[grant.profile] = supplies.get(grant.profile,0)+1
			var clothing := {"shirt":"dfu-item-206","pants":"dfu-item-190"}
			if use_lights: clothing.merge({"dfu-item-247":5,"dfu-item-253":2})
			check("equipment %d lights %s"%[n,use_lights],wanted,gear)
			check("supplies %d lights %s"%[n,use_lights],true,supplies==clothing and plan.kit.coins[0].quantity==100 and plan.kit.supplies[0].profile=="starter-spellbook")
			check("resolved spells %d lights %s"%[n,use_lights],known.map(func(i):return "classic-spell-%03d"%i),plan.grants.map(func(g):return g.spell))
	return true

func history_keys() -> bool:
	if not grant_table(): return false
	await tap(KEY_N)
	var sheet: Control = shell.character_view
	if not sheet.active(): return false
	key(KEY_T,true)
	await settle()
	check("T defers class specials",true,sheet.active() and sheet._popup_kind.is_empty())
	key(KEY_T,false)
	await settle()
	check("T release shows abilities","history-specials",sheet._popup_kind)
	if sheet._popup_kind != "history-specials": return false
	await creator.image(host,"specials.png")
	await tap(KEY_ENTER)
	var reader: Control = core.world.readables._view
	if not is_instance_valid(reader) or not reader.active(): return false
	var audio: int = reader._audio
	check("History open cue",1,audio)
	await tap(KEY_DOWN)
	check("next and cue",true,reader.page == 1 and reader._audio == audio+1)
	await tap(KEY_UP)
	check("previous and cue",true,reader.page == 0 and reader._audio == audio+2)
	key(KEY_E,true)
	await settle()
	check("E clicks before closing",true,reader.active() and reader._audio == audio+3)
	key(KEY_E,false)
	await settle()
	check("E release restores sheet",true,sheet.active() and sheet._down.is_empty())
	sheet.back()
	await settle()
	return true

func action(id: String, value: Variant = null) -> bool:
	var hook: String = view.navigation.step().get("hook","")
	var result: Dictionary = view.action(id,view.navigation.context(),value)
	check("creator "+hook+" / "+id,true,result.ok)
	if not result.ok: observations.creator_error = result
	return result.ok

func choose(value: Variant) -> bool:
	return action("edit",value) and action("next")

func entropy() -> Dictionary:
	var bytes := PackedByteArray()
	bytes.resize(32)
	bytes.fill(41)
	return {"ok":true,"material":bytes}

func configure_custom(local: Dictionary) -> void:
	local.name = "Stone Reader"
	local.hit_points_per_level = 11
	local.traits = ["increased_magery/1.5","athleticism","resistance/fire","forbidden_weaponry/axe"]

func build(branch: String, career := "class-00", race := "breton", gender := "female") -> bool:
	view = await enter_creator()
	if view == null: return false
	var provider: RefCounted = view.inputs
	provider.generation_material = func(_operation: String): return entropy()
	view.owner.questionnaire_material = entropy
	if visible_course:
		for id in ["province/breton","confirm/yes","gender/female","choice/list"]:
			if not await press_creation(id): return false
		if branch == "custom":
			if not action("career-route","custom"): return false
		elif branch == "list":
			if not await press_creation("preset/"+career) or not await press_creation("confirm/yes"): return false
	elif not choose(race) or not choose(gender) or not choose(branch): return false
	var tiers: Dictionary
	if branch == "custom":
		var local := Custom.initial(provider.policy,view.owner.token().id+"/custom")
		configure_custom(local)
		local.tiers = provider.preset(career).tiers.duplicate(true)
		if not choose(local): return false
		tiers = local.tiers
	else:
		if branch == "questionnaire":
			var q: Dictionary = view.owner.projection().selections.questionnaire
			for id in q.questions: q.answers[id] = 0
			if not choose(q): return false
			career = provider.suggestion(q).id
		tiers = provider.preset(career).tiers
		if not visible_course and not choose(career): return false
	if visible_course:
		if not await manual_biography(): return false
		await creator.name_text(host,view,"Mirielle")
		for id in ["apply-name","portrait-next","portrait-next","portrait-confirm"]:
			if not await press_creation(id): return false
	else:
		if not choose("automatic") or not action("biography-operation",{"operation":"automatic"}) or not action("next"): return false
		view._working.name = "Orin" if branch == "questionnaire" else "Mirielle"
		if not action("next") or not action("identity-operation","portrait-next") or not action("identity-operation","portrait-next") or not action("next"): return false
	var value: Dictionary = view.owner.projection().selections.attributes
	value.roll.allocated.strength = value.roll.pool
	if not choose(value): return false
	value = view.owner.projection().selections.skills
	for tier in ["primary","major","minor"]: value.roll.allocated[tiers[tier][0]] = provider.starting.skills.pools[tier]
	if not choose(value) or not choose("high"): return false
	var stats: Dictionary = view.owner.projection().selections.attributes
	stats.roll.allocated.strength -= 1
	stats.roll.allocated.endurance += 1
	if visible_course or stage == "created-recovery":
		for id in ["starting/strength/-1","starting/select/endurance","starting/endurance/1"]:
			if not await press_creation(id): return false
		check("actual summary reallocation",stats.roll.allocated,view.owner.projection().selections.attributes.roll.allocated)
		await creator.refresh(host)
		check("last point leaves focus on OK",true,host.get_viewport().gui_get_focus_owner() == creator.overview_button(view))
		if stage == "created-recovery": await creator.image(host,"overview.png")
	else:
		if not action("summary-change",{"section":"attributes","value":stats}): return false
	var checked: Dictionary = view.navigation.capture(view.navigation.context())
	check("final validation",true,checked.ok)
	if not checked.ok:
		observations.creator_error = checked
		return false
	expected = checked.capture
	observations.rewards = expected.draft.selections.biography.intent.obligations.filter(func(o: Dictionary): return o.has("reward")).map(func(o: Dictionary): return o.reward.definition.record)
	await creator.refresh(host)
	return true

func inspect_opening() -> void:
	var registry: RefCounted = core.actors.definitions
	observations.admission = {}
	for suffix: String in ["021","022","255","257"]:
		var id := "packs/dfu#quest-"+suffix
		var status := {}
		for kind in ["inspect","definition"]:
			var result := preload("res://scripts/quest/definition_catalog.gd").read(registry,registry.content_ticket(),kind,id)
			status[kind] = result.get("value",{}).get("validated",result.ok)
			if kind=="inspect": status.issues = result.value.issues.slice(0,1)
		status.runtime = core.quests.capability(core.provider,core.gates.session,id)
		observations.admission[id] = status
		var supported: bool = suffix in ["021","022"]
		check("admission "+id,[supported,supported,supported and not (opening_case=="warning" and suffix=="022")],[status.inspect,status.definition,status.runtime.runtime_available])
	OpeningCases.ordering(self)

func opening_dialogs() -> void:
	var accept: bool = (opening_case=="pack" or stage in ["created-smoke","created-outside","created-clips","created-mod","created-exit"]) and opening_case not in ["decline","warning"]
	var held := 0
	var count := outcomes.size()
	var seen := []
	var first := 0
	var last := 0
	var previous := ""
	for frame in 1800:
		if not core.busy(): break
		await host.get_tree().process_frame
		var ui: Control = shell.dungeon_message
		if not is_instance_valid(ui) or not ui._shown or ui.layer.id==previous: continue
		previous = ui.layer.id
		if first==0: first = Time.get_ticks_usec()
		var msg: Dictionary = ui._plan.scope
		seen.append([msg.quest,msg.message])
		observations.opening = seen
		observations["text-"+msg.quest+"-"+msg.message] = ui._pages
		check("suspended "+previous,true,core.busy() and not core.snapshot().ready and not core.gates.gameplay_input() and not core.gates.simulation() and not core.begin_save_capture(core.saves,core.gates.session).ok)
		check("clock held "+previous,true,core.calendar.query().fraction==0 and core.calendar.query().timestamp==expected_opening)
		if seen.size()==1:
			held = core.gates.acquire("separate-modal",core.gates.session,["simulation"])
			var driver: RefCounted = core.quests.opening
			var pose: Dictionary = shell.placement.snapshot()
			var elapsed: int = core.quests._elapsed
			key(KEY_W,true)
			key(KEY_B,true)
			key(KEY_B,false)
			await frames(3)
			key(KEY_W,false)
			check("no movement or catch up",true,pose==shell.placement.snapshot() and core.quests._elapsed==elapsed and shell.windows.top().id==previous)
			check("ordinary starts blocked",false,core.quests.capability(core.provider,core.gates.session,msg.quest).ok)
			driver._present()
			check("reentrant open ignored",true,shell.windows.top().id==previous and core.busy())
		check("no early terminal",count,outcomes.size())
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			host.get_viewport().get_texture().get_image().save_png(sandbox.path_join(stage+"-opening-"+str(seen.size())+".png"))
		var code := KEY_ENTER
		if not ui.answers.is_empty():
			key(KEY_ESCAPE,true)
			key(KEY_ESCAPE,false)
			check("offer locked",previous,shell.windows.top().get("id"))
			code = KEY_Y if accept else KEY_N
		last = Time.get_ticks_usec()
		var clicks: int = host.controller.providers.creation_art.click_submissions
		if not ui.answers.is_empty() and (stage=="created-outside" or opening_case=="pointer"):
			await OpeningCases.pointer_answer(self,ui,"yes" if accept else "no")
		elif ui.answers.is_empty() and stage=="created-outside":
			# Click well outside the frame. Information accepts this while
			# a question still requires a specific button.
			for down in [true,false]:
				var mouse := InputEventMouseButton.new()
				mouse.button_index = MOUSE_BUTTON_LEFT
				mouse.position = Vector2(16,16)
				mouse.pressed = down
				host.get_viewport().push_input(mouse,true)
		elif stage=="created-clips" and not ui.answers.is_empty():
			var input: RefCounted = shell.action_input
			var old: int = input.selected_controller
			input._connected[42] = true
			input.selected_controller = 42
			joy(JOY_BUTTON_DPAD_RIGHT,true)
			joy(JOY_BUTTON_DPAD_RIGHT,false)
			if ui._selected!="yes":
				joy(JOY_BUTTON_DPAD_LEFT,true)
				joy(JOY_BUTTON_DPAD_LEFT,false)
			check("gamepad focus","yes",ui._selected)
			joy(JOY_BUTTON_A,true)
			check("gamepad press cue",clicks+1,host.controller.providers.creation_art.click_submissions)
			joy(JOY_BUTTON_A,false)
			input._connected.erase(42)
			input.selected_controller = old
		else:
			if ui.answers.is_empty() and stage=="created-smoke": code = KEY_ESCAPE
			key(code,true)
			if code!=KEY_ESCAPE: check("held until release",previous,shell.windows.top().get("id"))
			key(code,false)
		check("one answer cue, quiet information "+previous,clicks+int(code in [KEY_Y,KEY_N]),host.controller.providers.creation_art.click_submissions)
		check("prompt consumed "+previous,true,shell.windows.top().get("id")!=previous)
		if shell.windows.top().get("id")==previous: return
		check("obsolete prompt refused",false,core.quests.messages.respond({"prompt":previous,"response":"yes"}).ok)
	var plan := preload("res://scripts/quest/startup_plan.gd")
	var order := [[plan.TUTORIAL,"1010"],[plan.STORY,"1025"]]
	if opening_case=="warning": order[0][1] = "startup-warning"
	if accept: order.append([plan.TUTORIAL,"1012"])
	if opening_case=="pack": order.append_array(OpeningCases.Packs.ORDER)
	check("opening sequence",order,seen)
	if held:
		check("other hold survives ready",true,core.snapshot().ready and not core.gates.simulation() and outcomes.size()==count+1)
		core.gates.release(held,"separate-modal")
	if first:
		observations.to_prompt_us = first-submitted_at
		observations.dialog_us = last-first
		observations.release_dialog_us = ready_at-last
	if core.busy():
		observations.stalled = [core.snapshot(),shell.windows.top(),core.quests.messages.active]
		check("opening settled",false,true)

func submit_game(retry := false) -> bool:
	if stage=="created-smoke" and opening_case=="": OpeningCases.deny(self,"")
	var before_saves := terminals.size()
	var ok: Button = view._buttons.get("retry") if retry else creator.overview_button(view)
	check("visible final control",true,is_instance_valid(ok) and ok.is_visible_in_tree() and not ok.disabled)
	if not is_instance_valid(ok) or not ok.is_visible_in_tree() or ok.disabled: return false
	var gaps := {"previous":Time.get_ticks_usec(),"max":0}
	var frame := func():
		var now := Time.get_ticks_usec()
		gaps.max = maxi(gaps.max,now-gaps.previous)
		gaps.previous = now
	host.get_tree().process_frame.connect(frame)
	if visible_course:
		var field: LineEdit = view._editors["summary/name"]
		field.text = "Mirielle Ash"
		field.text_changed.emit(field.text)
		await creator.image(host,"overview.png")
		var old := expected.duplicate(true)
		submitted_at = Time.get_ticks_usec()
		gaps.previous = submitted_at
		gaps.max = 0
		ok.pressed.emit()
		check("OK commits last field edit",true,core.busy() and core.last_intent.selection.creation.draft.selections.name == "Mirielle Ash")
		check("earlier revision retired",false,core.creation.submit(core,old).get("ok",false))
		if core.busy(): expected = core.last_intent.selection.creation
	else:
		submitted_at = Time.get_ticks_usec()
		gaps.previous = submitted_at
		gaps.max = 0
		ok.pressed.emit()
	check("overview OK admitted",true,core.busy())
	if not core.busy():
		host.get_tree().process_frame.disconnect(frame)
		observations.creator_error = view.notice
		observations.outcomes = outcomes
		return false
	admitted = core.last_intent.duplicate(true)
	if retry: check("new attempt with identical decisions",true,admitted.id != expected.id and admitted.selection.creation == expected)
	if stage == "created-clips":
		var mark: int = creator.checks.size()
		await creator.skip_intro(host,view)
		checks.append_array(creator.checks.slice(mark))
		check("real skips",true,observations.clips.any(func(o): return o.kind == "Skipped"))
		check("AV released before dungeon preflight",true,shell.video_playback._attempt.is_empty() and core.busy() and not core.snapshot().ready)
	check("same creator request pending","pending",core.request(admitted).kind)
	var tampered := admitted.duplicate(true)
	tampered.selection.creation.start.shirt_dye = "fake"
	check("changed pending input refused","invalid",core.request(tampered).kind)
	check("admitted draft cannot change","submitted",core.creation.edit("name",core.creation.token(),"Changed").kind)
	check("entry gated",true,not core.gates.simulation() and not core.snapshot().ready)
	if not expected.start.in_dungeon:
		var registry: RefCounted = core.calendar.definitions
		var content: int = registry.content_ticket()
		var ticket: Dictionary = core.ticket()
		check("stale opening ticket rejected",false,core.calendar.opening_context(ticket.merged({"generation":ticket.generation+1},true),registry,content).ok)
		check("stale opening publication rejected",false,core.calendar.opening_context(ticket,registry,content+1).ok)
		check("no calendar published during outdoor preflight",false,core.calendar.query().ok)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		observations.draw_phase = core.snapshot().phase
		if not expected.start.in_dungeon:
			check("first exterior draw covered",true,core.busy() and not core.snapshot().ready and not core.gates.gameplay_input() and core.gates.blocked("save"))
		host.get_viewport().get_texture().get_image().save_png(sandbox.path_join(stage+"-entering.png"))
	await opening_dialogs()
	if core.busy():
		host.get_tree().process_frame.disconnect(frame)
		return false
	await wait_entry()
	if core.snapshot().ready and DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	host.get_tree().process_frame.disconnect(frame)
	measured.append({"largest_gap_us":gaps.max,"ready_us":ready_at-submitted_at,"playable_frame_us":Time.get_ticks_usec()-submitted_at,"stages":core.provider.timings.stages.duplicate(true)})
	observations.measurements = measured
	observations.submit_us = ready_at-submitted_at
	observations.timings = core.provider.timings
	observations.outcomes = outcomes
	check("created entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return false
	OpeningCases.started(self)
	if stage=="created-smoke" and opening_case=="": OpeningCases.probe_results(self)
	if DisplayServer.get_name()!="headless" and stage.begins_with("created-") and stage!="created-doll":
		await creator.image(host,stage+"-playable.png")
		await tap(KEY_K)
		var journal: Control = core.quests.journal.view
		check("visible mission",true,is_instance_valid(journal) and journal.current() and journal.visible_text.contains("mission"))
		await creator.image(host,stage+"-mission.png")
		await tap(KEY_ESCAPE)
	if stage=="created-smoke": inspect_opening()
	var instant := expected_opening
	var now: Dictionary = core.calendar.query()
	check("exact opening instant",true,observations.ready_clock.timestamp==instant and observations.ready_clock.fraction==0 and core.calendar._fresh_origin==instant)
	check("no first-frame catch-up",true,now.timestamp>=instant and now.timestamp-instant<60000)
	check("no entry save",before_saves,terminals.size())
	check("standing region agrees",core.world.presence(core.gates.session).region,core.world.regional(core.gates.session).region)
	await settle()
	var actor: Dictionary = core.actors.projection(core.snapshot().session,"player").record
	var s: Dictionary = expected.draft.selections
	check("confirmed name",s.name,actor.identity.name)
	var biography: Dictionary = s.biography.intent
	var origin: Dictionary = actor.choices.origin
	if stage=="created-recovery":
		var active := preload("res://scripts/char/created_player.gd").faction_effects(expected)
		observations.automatic_factions = active
		var f: RefCounted = core.factions
		var initial: Dictionary = f._read("initial")
		for e in active:
			for pair in f.Routes.legacy_writes(f._links,e.id,e.amount):
				initial.values[pair[0]] = clampi(initial.values[pair[0]]+pair[1],-100,100)
		check("automatic retry applies active effects once",true,not active.is_empty() and f._values==initial.values)
	check("active modifiers and deferred facts",true,origin.modifiers == biography.modifiers_last_assignment and origin.declarations == biography.nonexecuting_declarations and origin.social == biography.social_additions and origin.factions == biography.faction_additions)
	check("confirmed portrait",s.face.id,actor.identity.portrait)
	check("same history",true,actor.identity.biography == expected.draft.validated.biography.provenance.resolved_history)
	check("final skill adjustments once",true,actor.skills == expected.draft.validated.skills.provenance.evaluation.final)
	check("attribute reallocation",true,actor.attributes == expected.draft.validated.attributes.provenance.evaluation.final)
	check("mode",mode,actor.progression.policy.mode)
	if expected.start.in_dungeon:
		check("real opening",true,shell.placement.snapshot().position.distance_to(Vector3(12.75,0.91,-41.8)) < 0.08 and -shell.view_camera.global_basis.z.dot(Vector3.FORWARD)>0.999)
		check("lazy indoor climate",{},core.world._state.weather.groups)
	else:
		if not doorstep(): return false
	check("confirmed race and sex",true,actor.identity.race == s.race and actor.identity.gender == s.gender)
	check("reflexes",s.reflexes,actor.identity.reflexes)
	check("created service",true,core.player_actor == "player" and shell.vitals_view.actor == "player" and core.physical.available() and core.player_combat.available())
	check("created scope live",true,core.gates.simulation() and shell.windows.top().is_empty())
	check("different durable character",true,not core.saves.current_character().is_empty() and core.saves.current_character() not in character_ids)
	character_ids.append(core.saves.current_character())
	check("delivery release",true,core.creation.token().is_empty() and core.creation._requests.is_empty() and core.last_intent.is_empty() and core.provider._entry.is_empty() and core.actors._fresh_receipts.is_empty() and core.items._fresh_inventory.is_empty())
	return accounts() and grants(actor)


func doorstep() -> bool:
	var w: RefCounted = core.world
	var scope: String = core.snapshot().session
	var pose: Dictionary = shell.placement.snapshot()
	var geo: Dictionary = w.presence(scope)
	var door: Dictionary = shell.dungeon_assembly.traversal_binding(w._ticket,geo.doorway)
	check("real exterior",true,w.outdoors() and w.visit.unvisited(w._state) and door.ok)
	if not door.ok: return false
	if gate=="" and stage in ["created-outside","created-failure","created-first"]:
		var root: Node3D = shell.dungeon_assembly.area_root(w._ticket)
		var art: RefCounted = root.get_meta("exterior_art",null) if root!=null and root.has_meta("exterior_art") else null
		var season: String = core.calendar.query().calendar.season
		observations.exterior_seasons = [season,art.context().season if art!=null else "",w.residency._window._season]
		check("calendar, entrance and terrain seasons agree",[season,season,season],observations.exterior_seasons)
	var heading: Vector3 = -shell.view_camera.global_basis.z
	var distance: float = (pose.position-door.position).dot(door.normal)
	observations.doorstep = [geo.site,geo.pixel,door.doorway,door.route.version,pose.position,heading,distance]
	check("published entrance",true,geo.site=="packs/classic#place-04310" and geo.pixel==[109,158] and door.route.exterior=="packs/ph#exterior" and door.placement=="placement-00000" and door.record=="record-00000" and door.plane==17)
	check("effective doorway","main-entrance" if gate=="" else "woodland-gate",geo.doorway)
	var offset: float = {"":0.4,"installed":0.8,"loose":1.2}[gate]
	check("standing and facing out",true,absf(distance-offset)<0.002 and heading.dot(door.normal)>0.9999 and pose.forward.dot(door.normal)>0.9999 and w.playable(scope))
	check("unvisited",true,w.visit.dormant.is_empty() and w.population.state.is_empty() and w.treasure.records.is_empty() and core.automap.memory.state.maps.is_empty() and w._state.visit.reset_eligible_ms==0 and not w._state.visit.reset_due_after_departure)
	check("one active climate",true,w._state.weather.groups.size()==1 and core.climate.view.weather==w._state.weather.id and (opening_case in ["terminal","meeting"] or core.climate.view.daylight) and is_instance_valid(core.provider._lighting))
	return true

func press_creation(id: String) -> bool:
	var ok := await creator.press(host,view,id)
	check("visible creation control "+id,true,ok)
	if not ok: observations.failed_control = [id,view.navigation.step_id(),view.notice,view._buttons.keys()]
	return ok

func manual_biography() -> bool:
	if not await press_creation("choice/manual"): return false
	var state: Dictionary = view.owner.projection().selections.get("biography",{})
	if state.is_empty(): return false
	var template: Dictionary = view.inputs.templates[state.template]
	for q in template.questions:
		var choice: String = q.answers[0].id
		for answer in q.answers:
			for effect in answer.effects:
				if effect.type == "item_grant" and effect.parameters.group in [2,3,7]: choice = answer.id
		if biography_case!="" and q.id=="q11":
			if not await press_creation("biography-answer/q11/c") or not await press_creation("biography-previous"): return false
			check("revision and redraw still private",true,core.factions._values.is_empty() and state.template=="biog00t0")
			choice = "b"
		if not await press_creation("biography-answer/"+q.id+"/"+choice): return false
	if not await press_creation("notice/dismiss"): return false
	return view.navigation.step().hook == "name"

func preferences() -> bool:
	if not select_control("Settings / Setup"): return false
	await settle()
	var settings: RefCounted = host.controller.settings
	for option in ["live_advancement","item_lights","start_in_dungeon"]:
		var default_on: bool = option=="start_in_dungeon"
		var button_: CheckBox = host.panel.find_child("Creation_"+option,true,false)
		if button_ == null: return false
		var path: String = "creation/"+option
		check("default "+option,default_on,button_.button_pressed)
		if default_on:
			button_.grab_focus()
			host.panel.get_parent().ensure_control_visible(button_)
			await settle()
			await creator.image(host,"default-start.png")
		var validator: Callable = settings.schema[path].validate
		settings.schema[path].validate = func(_v): return false
		button_.button_pressed = not default_on
		check("rejected "+option,true,button_.button_pressed==default_on and settings.effective[path]==default_on)
		settings.schema[path].validate = validator
		settings.adapter.faults.settings_publish = true
		button_.button_pressed = not default_on
		check("failed saving retains application "+option,true,button_.button_pressed!=default_on and settings.effective[path]!=default_on and settings.value(settings.persisted,path)==default_on)
		if default_on:
			await settle()
			await creator.image(host,"unsaved-start.png")
		settings.adapter.faults.clear()
		if not select_control("Retry saving preferences"): return false
		await settle()
		button_ = host.panel.find_child("Creation_"+option,true,false)
		check("retry persistence "+option,true,settings.value(settings.persisted,path)!=default_on and button_.button_pressed!=default_on)
		host.panel.get_parent().ensure_control_visible(button_)
		await settle()
	var start: CheckBox = host.panel.find_child("Creation_start_in_dungeon",true,false)
	if start == null: return false
	check_setting(start)
	start.grab_focus()
	host.panel.get_parent().ensure_control_visible(start)
	await settle()
	await mouse_click(start)
	check("mouse enables dungeon",true,start.button_pressed and start.has_focus())
	if stage == "created-outside":
		joy(JOY_BUTTON_A,true)
		joy(JOY_BUTTON_A,true)
		await settle()
		joy(JOY_BUTTON_A,false)
		await settle()
		check("controller outdoor start",false,settings.value(settings.persisted,"creation/start_in_dungeon"))
	await settle()
	check_start_status(start)
	await creator.image(host,"new-character-settings.png")
	if not select_control("Cancel"): return false
	await settle()
	mode = "live-ranked-v1"
	lights = true
	button("New Game").grab_focus()
	return true

func possessions() -> Array:
	return core.items.collections._records(shell.inventory_view.context.inventory)

func knowledge() -> Array:
	var book: Dictionary = core.magic._state("player")
	var spells := []
	for key_ in book.order: spells.append(book.entries[key_].spell)
	return spells

func grants(actor: Dictionary) -> bool:
	var s: Dictionary = expected.draft.selections
	var career: String = "custom" if s.class_method == "custom" else s["class"]
	check("career identity",career,actor.career)
	var facts: Dictionary = core.actors.sheet_projection(core.snapshot().session,"player")
	if not facts.ok: return false
	var row: Dictionary = core.actors.definitions.query("session.scenarios","catalog","privateers-hold-grants").record.value[career]
	var known: Array = row.spells
	if stage == "created-recovery": check("custom with no primary or major school",[],knowledge())
	if career == "custom":
		check("custom name and tiers",true,facts.career_name == s.custom.name and facts.groups == s.custom.tiers)
		check("custom HP and magery",true,facts.maximum.health == 36 and facts.maximum.magicka == int(s.attributes.roll.base.intelligence*1.5))
		var policy: Dictionary = core.actors.definitions.query("magic.health","profiles","default")
		if not policy.ok: return false
		var rules: Dictionary = policy.record.value.value
		var defender: Dictionary = core.actors.magic_defender(core.snapshot().session,"player",rules)
		check("custom resistance and biography reach MAGIC",true,defender.ok and defender.career.resistance == 8 and defender.biography_modifiers == actor.choices.origin.modifiers)
		check("custom equipment restrictions",true,"forbidden_weaponry/axe" in core.actors.equipment_projection(core.snapshot().session,"player").restrictions)
		if not (s.custom.tiers.primary+s.custom.tiers.major).any(func(id): return id in ["destruction","alteration","restoration","mysticism","illusion","thaumaturgy"]): known = []
	check("exact ordered spells",known,knowledge())
	if modified and career=="class-00":
		check_lake_walker()
	var progress: Dictionary = actor.progression
	check("post-biography progression baseline",true,progress.current_sum==progress.s0 and progress.actual_level==1 and progress.earned_target==1 and progress.pending.is_empty())
	check("practice starts at zero",true,actor.progression.practice.values().all(func(n): return n == 0))
	var gold := 0
	var shirt := "dfu-item-206" if s.gender == "female" else "dfu-item-165"
	var pants := "dfu-item-190" if s.gender == "female" else "dfu-item-151"
	var wanted := {shirt:1,pants:1,"starter-spellbook":1}
	var worn := []
	if lights: wanted.merge({"dfu-item-247":5,"dfu-item-253":2})
	for action_ in s.biography.intent.obligations:
		if action_.effect.type == "gold_adjustment": gold = maxi(0,gold+int(action_.effect.parameters.amount))
		if action_.has("reward"):
			var reward: Dictionary = action_.reward
			var profile: String = "book-"+str(reward.book_id) if reward.group == 7 else reward.definition.record
			wanted[profile] = wanted.get(profile,0)+int(reward.quantity)
	for item in row.equipment: wanted[item.profile] = wanted.get(item.profile,0)+int(item.quantity)
	expected_weapon = row.equipment[0].profile
	var count := {}
	var coins := 0
	for item in possessions():
		if item.kind == "money": coins += item.quantity
		else: count[item.profile] = count.get(item.profile,0)+item.quantity
		if item.state.equipped: worn.append(item.profile)
		if item.profile == shirt: check("shirt dye",expected.start.shirt_dye,item.dye)
		if item.profile == pants: check("pants variant",expected.start.pants_style,item.style)
	worn.sort()
	var clothing := [pants,shirt]
	clothing.sort()
	check("equipped clothing",clothing,worn)
	check("only active rewards and class equipment",wanted,count)
	check("gold after ordered adjustments",gold+(163 if modified else 100),coins)
	observations.inventory = count
	observations.coins = coins
	observations.spells = knowledge()
	measured[-1].grants = possessions().size()
	return checks.all(func(c): return c.expected == c.actual)

func play() -> bool:
	await creator.image(host,"opening.png")
	var before: Vector3 = shell.placement.snapshot().position
	var run := InputEventKey.new()
	run.keycode = KEY_SHIFT
	run.physical_keycode = KEY_SHIFT
	run.location = KEY_LOCATION_LEFT
	run.pressed = true
	host.get_viewport().push_input(run)
	key(KEY_S,true)
	await frames(28)
	key(KEY_S,false)
	var released: InputEventKey = run.duplicate()
	released.pressed = false
	host.get_viewport().push_input(released)
	await frames(5)
	var practice: Dictionary = core.actors.projection(core.snapshot().session,"player").record.progression.practice
	check("earned practice before saving",true,practice.running > 0)
	observations.running = practice.running
	check("walked from marker",true,shell.placement.snapshot().position.distance_to(before) > 0.1)
	await tap(KEY_3)
	check("Info mode reaches interaction owner and HUD",true,core.interactions.mode == "info" and shell.gameplay_hud.canvas.model.mode == "info")
	await tap(KEY_N)
	var sheet: Control = shell.character_view
	check("real sheet opens",true,sheet.active())
	if not sheet.active(): return false
	check("displayed name","Mirielle Ash",sheet.model.values.name)
	await creator.image(host,"sheet.png")
	if not await inspect_gold(sheet): return false
	if modified: await tap(KEY_T)
	else: sheet.buttons.history.pressed.emit()
	await settle()
	check("History opens the class specials first","history-specials",sheet._popup_kind)
	if sheet._popup_kind != "history-specials": return false
	var lines: String = sheet._scroll.get_child(0).get_child(0).text
	observations.specials = lines
	check("Breton racial ability once",1,lines.count("Resistance To Magic"))
	if not modified:
		check("custom class details","Resistance To Fire\nForbidden Weaponry Axe\nIncreased Magery 1.5X INT In Spell Points\nAthleticism\nResistance To Magic",lines)
	await creator.image(host,"specials.png")
	await tap(KEY_ENTER)
	await settle()
	var reader: Control = core.world.readables._view
	check("History opens a separate notebook",true,is_instance_valid(reader) and reader.active() and reader._history)
	if not is_instance_valid(reader) or not reader.active(): return false
	check("history content",true,expected.draft.validated.biography.provenance.resolved_history == reader.edition.sections[0].text)
	observations.history = {"pages":reader.pages.size(),"first_height":reader.pages[0].height,"font":reader._font.get_font_name(),"row_px":reader._size(reader._font)}
	await creator.image(host,"history.png")
	reader.buttons.next.pressed.emit()
	check("history next page",1,reader.page)
	await tap(KEY_PAGEUP)
	check("history previous",0,reader.page)
	if modified: await tap(KEY_E)
	else: reader.buttons.exit.pressed.emit()
	await settle()
	check("History returns to sheet",true,sheet.active())
	sheet.back()
	await settle()
	await tap(KEY_B)
	var inv: RefCounted = shell.inventory_view
	check("inventory paper doll",true,inv.active() and inv._pane_nodes.has("paperdoll"))
	if not inv.active(): return false
	await creator.image(host,"inventory.png")
	inv.buttons["mode-equip"].pressed.emit()
	await settle()
	var weapon: Dictionary = possessions().filter(func(r): return r.profile == expected_weapon)[0]
	var button_id: String = "item-carried-"+weapon.id.category+"-"+weapon.id.number
	if modified: check("actual installed material","silver",weapon.material)
	if not inv.buttons.has(button_id):
		observations.missing = [button_id,inv.buttons.keys()]
		return false
	inv.buttons[button_id].pressed.emit()
	await settle()
	check("changed weapon equipment",true,core.items.inspect(core.snapshot().session,weapon.id).record.state.equipped)
	inv.close(); await settle()
	if not shell.open_spellbook().ok: return false
	await settle()
	check("real spellbook",true,shell.windows.top().get("window") == "spellbook")
	await creator.image(host,"spells.png")
	await tap(KEY_ESCAPE)
	await frames(45)
	await tap(KEY_X)
	for frame in 600:
		await frames(1)
		if core.player_combat.readiness().get("available",false): break
	var ready: Dictionary = core.player_combat.readiness()
	observations.hand = ready
	check("readied created weapon",true,ready.get("available",false) and ready.source.profile == expected_weapon)
	if not ready.get("available",false): return false
	var prior: int = core.player_combat._serial
	var down := InputEventMouseButton.new()
	down.position = host.controller.providers.view_composition.world_center()
	down.button_index = MOUSE_BUTTON_RIGHT
	down.pressed = true
	host.get_viewport().push_input(down)
	await frames(2)
	var swing := InputEventMouseMotion.new()
	swing.position = down.position
	swing.relative = Vector2(100,0)
	host.get_viewport().push_input(swing)
	await frames(2)
	var up: InputEventMouseButton = down.duplicate()
	up.pressed = false
	host.get_viewport().push_input(up)
	await frames(95)
	observations.gesture = shell.player_combat_input.last_result
	check("attack via player combat",prior+1,core.player_combat._serial)
	if core.player_combat._serial != prior+1: return false
	await tap(KEY_X)
	await frames(45)
	return true

func snapshot() -> Dictionary:
	var result := super.snapshot()
	result.economy = {"ok":core.economy.ready(core.snapshot().session,result.character),"payload":core.economy._facts.duplicate(true)}
	return result

func inspect_gold(sheet: Control, amount := 0) -> bool:
	if not sheet.active(): return false
	var scope: String = core.snapshot().session
	var e: RefCounted = core.economy
	var coins := 0
	for item in possessions():
		if item.kind=="money": coins += item.quantity
	check("overview uses carried coins",str(coins),sheet.model.values.gold)
	var revision: int = e.revision
	var practice: Dictionary = core.actors.activity_projection(scope,core.player_actor).practice.duplicate()
	var now: int = core.calendar.query().timestamp
	var samples := []
	var art: RefCounted = host.controller.providers.creation_art
	for i in 4:
		var clicks: int = art.click_submissions
		var start := Time.get_ticks_usec()
		sheet.buttons.gold.pressed.emit()
		samples.append(Time.get_ticks_usec()-start)
		check("one synchronous ButtonClick",clicks+1,art.click_submissions)
		if not is_instance_valid(sheet._popup): return false
		await settle()
		var list: Control = sheet._scroll.get_child(0)
		var cells: Array = list.get_child(1).get_children().map(func(cell): return cell.text)
		var headings := ["Land","Savings","Debt","Pay by"] if modified else ["Region","Account","Loan","Loan Due Date"]
		if amount:
			headings.append_array(["High Coast" if modified else "Daggerfall",str(amount),"0",""])
		else:
			check("empty result","No deposits" if modified else "None",list.get_child(2).text)
		check("four columns and only funded rows",headings,cells)
		if i==0: await creator.image(host,"gold-"+stage+"-"+str(amount)+".png")
		await tap(KEY_ESCAPE)
		check("quiet Gold dismissal",clicks+1,art.click_submissions)
		if is_instance_valid(sheet._popup) or not sheet.active(): return false
	check("Gold inspection preserves revision, gates, practice and time",true,revision==e.revision and not core.gates.gameplay_input() and core.calendar.query().timestamp==now and core.actors.activity_projection(scope,core.player_actor).practice==practice)
	observations["gold_us" if not amount else "funded_us"] = samples
	return true

func write_character() -> bool:
	var timing := {}
	core.saves.progress.connect(func(value):
		if value.kind=="capturing": timing.start = Time.get_ticks_usec()
		if value.kind=="encoding": observations.capture_us = Time.get_ticks_usec()-timing.start)
	var start := Time.get_ticks_usec()
	var identity := await save_named("PH created")
	observations.save_us = Time.get_ticks_usec()-start
	if identity.is_empty(): return false
	var saved := snapshot()
	for owner in ["actor","world","movement","time","item","economy"]:
		check("settled "+owner,true,saved[owner].ok)
		if not saved[owner].ok: return false
	if stage in ["created-outside","created-first"]:
		var world: Dictionary = saved.world.payload
		for fault in (["dormant","treasure","population","version","reset","serial"] if stage=="created-outside" else ["removed","unearned"]):
			var changed := world.duplicate(true)
			match fault:
				"removed": changed.erase("dormant")
				"unearned": changed.traversal.serial = 0
				"serial": changed.traversal.serial = 1
				"version": changed.traversal.version = "wrong"
				"reset": changed.visit.reset_due_after_departure = true
				_: changed[fault] = {}
			check("WORLD refuses "+fault,false,core.world.save_validate(changed).ok)
	var invalid: Dictionary = saved.actor.payload.duplicate(true)
	check("current CHAR payload accepted",true,core.actors.persistence.save_validate(invalid).ok)
	invalid.records.player.record.choices.origin.portrait_set = "fake"
	check("wrong portrait set rejected",false,core.actors.persistence.save_validate(invalid).ok)
	if not modified and not expected.is_empty() and expected.draft.selections.class_method == "custom":
		invalid = saved.actor.payload.duplicate(true)
		invalid.records.player.record.choices.custom_career.hit_points_per_level += 1
		check("unmatched custom career fingerprint rejected","incompatible_character",core.actors.persistence.save_validate(invalid).get("kind"))
	var funded := {}
	if stage in ["created-write","created-mod"]:
		funded = variant_slot(identity,"funded")
		if funded.is_empty(): return false
	write(sandbox.path_join("created-save.json"),Bundle.json_bytes({"identity":identity,"funded":funded,"state":saved,"spells":knowledge(),"quests":OpeningCases.facts(core.quests)}).get_string_from_utf8())
	var retire_at := Time.get_ticks_usec()
	await return_title()
	await settle()
	observations.release_us = Time.get_ticks_usec()-retire_at
	observations.release_memory = OS.get_static_memory_usage()
	check("world and presentation retired",true,core.world._scope=="" and core.world.residency._window==null and core.climate.view.is_empty() and not is_instance_valid(core.provider._lighting))
	if not title("saved return","new_game"): return false
	if stage=="created-first" and gate=="":
		character_ids.append(identity.character)
		mode = "live-ranked-v1"
		lights = true
		if not await build("list","class-13"): return false
		check("next New Game inside",true,expected.start.in_dungeon)
		return await submit_game()
	return select_control("Quit")

func check_lake_walker() -> void:
	var book: Dictionary = core.magic.browse(core.gates.session,"player")
	check("learned loose spell name",true,book.ok and book.entries.any(func(entry): return entry.spell=="classic-spell-001" and entry.name=="Lake Walker"))

func check_start_status(control: CheckBox) -> void:
	var message: Label = host.panel.get_child(control.get_index()+1)
	var viewport: Rect2 = host.panel.get_parent().get_global_rect()
	check("setting and feedback in view",true,control.has_focus() and viewport.encloses(control.get_global_rect()) and message.is_visible_in_tree() and viewport.encloses(message.get_global_rect()))

func check_setting(control: CheckBox) -> void:
	check("start label","Begin in the cave" if modified else "Start In Dungeon",control.text)
	check("start help","Begin inside Privateer's Hold" if modified else "Start new game inside the first dungeon",control.tooltip_text)

func toggle_start(expected_inside: bool) -> bool:
	if not select_control("Settings / Setup"): return false
	await settle()
	var button_: CheckBox = host.panel.find_child("Creation_start_in_dungeon",true,false)
	if button_ == null: return false
	check_setting(button_)
	check("persisted start on relaunch",expected_inside,button_.button_pressed)
	button_.grab_focus()
	host.panel.get_parent().ensure_control_visible(button_)
	await settle()
	await tap(KEY_SPACE)
	await settle()
	check_start_status(button_)
	await creator.image(host,"relaunch-setting.png")
	check("keyboard toggle retains focus",true,button_.has_focus() and button_.button_pressed != expected_inside)
	check("new choice persisted",not expected_inside,host.controller.settings.value(host.controller.settings.persisted,"creation/start_in_dungeon"))
	if not select_control("Cancel"): return false
	await settle()
	return true

func exterior_reader() -> void:
	var saved: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("created-save.json"))).value
	var departed := stage == "created-return"
	if not await toggle_start(departed or opening_case in ["terminal","meeting"]): return
	var hold: int = core.gates.acquire("created-observe","",["simulation","input"])
	var start := Time.get_ticks_usec()
	await load_slot(saved.identity)
	observations.load_us = Time.get_ticks_usec()-start
	observations.outcomes = outcomes
	if stage=="created-changed":
		var catalog: RefCounted = core.saves.publication_catalog()
		var source: Dictionary = catalog.selected(saved.identity).reference
		check("changed landing denied before allocation",true,outcomes.back().kind=="Failed" and outcomes.back().get("failure_kind")=="invalid_local_world" and not core.snapshot().ready and core.world._scope=="" and core.provider._entry.is_empty())
		check("original slot preserved",source.sha256,FileAccess.get_sha256(catalog.root.path_join(source.file)))
		core.gates.release(hold,"created-observe")
		observations.created_complete = true
		return
	check("native exterior ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	OpeningCases.loaded(self,saved)
	shell.pause()
	shell.render()
	var actual := snapshot()
	for owner in ["actor","world","movement","time","item","economy"]:
		check("same saved "+owner,true,actual[owner].ok and Equal.equal_input(actual[owner].payload,saved.state[owner].payload))
	check("same character",saved.identity.character,core.saves.current_character())
	check("same spellbook",saved.spells,knowledge())
	check("no replay",true,core.creation.token().is_empty() and core.provider._entry.is_empty() and observations.clips.is_empty() and core.items._fresh_inventory.is_empty())
	if not departed and not doorstep(): return
	if not accounts(): return
	core.gates.release(hold,"created-observe")
	if not select_control("Resume"): return
	await settle()
	var doors := preload("res://tests/ph_crossing_cases.gd").new()
	doors.host = host
	doors.shell = shell
	doors.core = core
	doors.sandbox = sandbox
	doors.stage = stage
	doors.observations = observations
	doors.doorway = core.world._state.traversal.doorway
	if stage == "created-travel":
		core.world.crossing.finished.connect(doors._finished)
		core.world.crossing.observer = doors._mark
		host.get_tree().process_frame.connect(doors._sample_frame)
		if opening_case!="": await OpeningCases.new().exercise(self,doors)
		else: await travel_before_entry(doors)
		host.get_tree().process_frame.disconnect(doors._sample_frame)
		core.world.crossing.observer = Callable()
		core.world.crossing.finished.disconnect(doors._finished)
		checks.append_array(doors.checks)
		return
	if not departed and gate=="":
		if not await use_exterior_services(): return
	if not await enter_from_outside(doors,departed): return
	if not departed:
		if not await write_character(): return
	else:
		await return_title()
		await settle()
	observations.created_complete = true

func use_exterior_services() -> bool:
	await tap(KEY_B)
	check("outdoor inventory",true,shell.inventory_view.active() and not possessions().is_empty())
	if not shell.inventory_view.active(): return false
	shell.inventory_view.close()
	await settle()
	var scope: String = core.gates.session
	await shell.quicksave()
	var target: Dictionary = core.saves.quick_target()
	check("quick save before visiting",true,target.ok)
	if not target.ok or shell.quickload().kind!="pending": return false
	await wait_entry()
	confirm_discard()
	await wait_entry()
	shell.render()
	await settle()
	check("unvisited quick load",true,core.snapshot().ready and core.gates.session!=scope and doorstep())
	if not core.snapshot().ready: return false
	scope = core.gates.session
	var book: Dictionary = core.magic.browse(scope,"player")
	for entry: Dictionary in book.get("entries",[]):
		if entry.spell!="classic-spell-001": continue
		var choice: Dictionary = core.magic.capture(scope,"player",entry.id)
		if not choice.ok or not core.casting.ready(core.magic,choice.intent).ok: return false
		var attempt: Dictionary = core.casting.attempt(core.provider,{"session":scope,"actor":"player","ready":core.casting.ready_context(scope,"player"),"origin":"coordinator","sequence":1})
		observations.cast = attempt
		check("granted Buoyancy cast",true,attempt.ok)
		for i in 100:
			await frames(1)
			if core.casting.crossing_ready(): break
		return attempt.ok and core.casting.crossing_ready()
	return false

func enter_from_outside(doors: RefCounted, departed: bool, entry_only := false) -> bool:
	var w: RefCounted = core.world
	var events := []
	w.crossing.finished.connect(func(r: Dictionary): events.append(r))
	var sky: Dictionary = w._state.weather.groups.duplicate()
	var original: String = w._state.visit.id
	check("source matches history",departed,w._state.visit.reset_due_after_departure and not w.visit.dormant.is_empty())
	for direction in (["enter"] if departed or entry_only else ["enter","exit"]):
		if direction=="exit" and not await doors._approach(): return false
		var seen: bool = await doors._aim_door()
		check("actual entrance target "+direction,true,seen)
		if not seen: return false
		if direction=="enter": await creator.image(host,"door.png")
		if direction=="enter" and not departed and gate=="" and not entry_only:
			var source := possessions().duplicate(true)
			var streams: Dictionary = core.randomness.snapshot().sources
			w.visit.faults.after_assignment = true
			await doors.activate_door()
			for tick in 1200:
				if not events.is_empty() or (tick>15 and not w.crossing.busy()): break
				await frames(1)
			w.visit.faults.clear()
			observations.refusal = events.duplicate(true)
			check("late visit failure rolls back",true,events.size()==1 and not events.back().ok and w.outdoors() and w.visit.settled_outside(w) and w._state.visit.id==original and source==possessions() and core.randomness.snapshot().sources==streams)
			await frames(5)
			if not await doors._aim_door(): return false
		var count := events.size()
		await doors.activate_door()
		for tick in 1200:
			if events.size()>count or (tick>15 and not w.crossing.busy()): break
			await host.get_tree().process_frame
		observations.passage = events
		check("one successful "+direction,true,events.size()==count+1 and events.back().ok)
		if events.size()!=count+1 or not events.back().ok: return false
		await frames(4)
		check("same day climate",sky,w._state.weather.groups)
		if direction=="enter":
			check("ordinary start",true,not w.outdoors() and w._state.visit.id!=original and w._state.traversal.serial==(2 if departed else 1) and not w.population.state.is_empty() and not w.treasure.records.is_empty() and w.visit.dormant.is_empty() and core.automap.current(core.gates.session))
		else:
			check("real departure",true,w.outdoors() and w._state.visit.reset_due_after_departure and w.visit.dormant.visit==w._state.visit.id)
	return true

func street_spell(doors: RefCounted, travel: RefCounted) -> Dictionary:
	var c: RefCounted = core.casting
	var world: RefCounted = c.world
	var scope: String = core.gates.session
	var people: RefCounted = core.civilians
	var ctx: Dictionary = world.context()
	observations.street = {"count":people.actors.size(),"context":ctx.get("reason","ready")}
	check("live populated street geometry",true,ctx.ok and not people.actors.is_empty())
	if not ctx.ok or people.actors.is_empty(): return {}
	var actor: String = people.actors.keys()[0]
	var token: Dictionary = people.actors[actor].token
	var point: Vector3 = people.motion.poses[actor].foot+core.world.spatial.translation+Vector3.UP*people.motion.HEIGHT
	var p: Dictionary = c.delivery_policy("starter-fire-dart")
	var area: Dictionary = world.blast(ctx,point,"player","area-range",p)
	check("actual pedestrian inside area",true,area.ok and area.people.get(actor)==token and not people.subject(token).is_empty())
	if not area.ok: observations.street.failure = area; return {}
	check("no invented CHAR receiver",true,world.qualify(area,"player",{}).ok and not area.targets.has(actor))
	var stale: Dictionary = world.context()
	stale.ticket = {}
	check("retired location refuses query",false,world.people(stale,point,point,1.0))
	var f := {"mode":"projectile","position":world.vector(point),"direction":[0,1,0],"speed":25,"radius":0.1,"profile":p}
	var collision: Dictionary = world.flight("player",f,0.001)
	p["pass"] = ["civilian"]
	var through: Dictionary = world.flight("player",f,0.001)
	check("body blocks without damage and explicit pass clears",true,collision.ok and collision.impact and collision.delivery.targets.is_empty() and through.ok and not through.impact)
	var grant := {"spell":"starter-fire-dart","source":"created-course","protected":false}
	var learned: Dictionary = core.magic.learn(core.provider,scope,grant)
	check("created actor learns supported spell",true,learned.ok)
	if not learned.ok: observations.street.failure = learned; return {}
	var serial: String = core.magic._serial
	check("default duplicate has no allocation",true,core.magic.learn(core.provider,scope,grant).get("kind")=="already_known" and core.magic._serial==serial)
	var intent: Dictionary = core.magic.capture(scope,"player",learned.entries[0]).intent
	var cost: Dictionary = core.magic.current_quote(intent)
	var before: Dictionary = core.actors.vital_projection(scope,"player").current
	observations.street["before"] = before
	observations.street["quote"] = cost
	# Walk clear of the market overhang and fire away from the facade.
	var market: Dictionary = core.world.residency._jobs[travel.AWAY+"/placement-00000"]
	var door: Dictionary = market.unit.doors[travel.towns.SHOP].link.exterior
	var near: Vector3 = market.unit.root.global_position+door.position+door.normal*1.7-core.world.spatial.translation
	if not await travel.towns._leg(doors,"clear eaves",Vector2(near.x,near.z),false): return {}
	var origin: Vector3 = shell.view.combat_aim(scope).origin
	var end: Vector3 = origin+Vector3.UP*14+door.normal*10
	var clear: Dictionary = world.sweep(world.context(),"player",origin,end,p.radius)
	observations.street["lane"] = [origin,end,clear]
	check("checked clear sky lane",false,clear.hit)
	doors.aim(end)
	await tap(KEY_F)
	var view: Control = shell.spellbook_view
	check("ordinary F at market",true,view.active())
	if not view.active(): return {}
	view.highlight(intent.entry)
	await tap(KEY_ENTER)
	check("keyboard readiness",true,c.readied("player"))
	if not c.readied("player"): return {}
	var release := {}
	var watch := func(event: Dictionary):
		if event.actor=="player":
			release.merge(event)
			release["hold"] = core.gates.acquire("street-spell",scope,["simulation"])
	c.released.connect(watch)
	var click := InputEventMouseButton.new()
	click.position = host.get_viewport_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	host.get_viewport().push_input(click,true)
	await frames(2)
	click.pressed = false
	host.get_viewport().push_input(click,true)
	for i in 120:
		if not release.is_empty(): break
		await frames(1)
	c.released.disconnect(watch)
	observations.street.release = release
	check("fresh activation paid and released",true,c._flights.has(release.get("cast")) and release.spent==cost.cost)
	if not release.is_empty():
		check("forgotten source leaves independent flight",true,core.magic.forget(intent,true).ok and c._flights.has(release.cast))
	return release

func interrupted_wait() -> bool:
	var view: Control = shell.rest_view
	if not view.open().ok: return false
	var start: int = core.calendar.query().timestamp
	var rest: RefCounted = core.rest
	var started: Dictionary = rest.start("loiter","2")
	observations.interrupted_wait = {"start":started}
	if not started.ok or not rest.active():
		view.close()
		return false
	var id: String = rest.projection().activity
	for i in 60:
		rest.advance(0.05,true)
		if not rest.active() or rest.projection().elapsed_ms>0: break
	var elapsed: int = rest.projection().elapsed_ms
	var stop: Dictionary = rest.stop(id)
	for i in 60:
		if not rest.active(): break
		rest.advance(0.05,true)
	observations.interrupted_wait.elapsed = elapsed
	observations.interrupted_wait.result = rest.projection()
	var correct: bool = stop.ok and not rest.active() and elapsed>0 and elapsed<7200000 and core.calendar.query().timestamp==start+elapsed and not rest.stop(id).ok
	view.close()
	await frames(2)
	return correct

func departure_group() -> bool:
	var key: String = await preload("res://tests/effect_gear.gd").grant(self,"dfu-item-140","regular-014",false)
	if key.is_empty(): return false
	var item: Dictionary = core.items._possessions[key]
	var original: int = item.condition
	var mana: int = core.actors.vital_projection(core.gates.session,"player").current.magicka
	var last: Dictionary = core.casting._last.duplicate(true)
	await tap(KEY_G)
	var q: Control = shell.quick_use
	if not q.active(): return false
	var index: int = q._model.rows.find_custom(func(row): return row.target.id==item.id)
	if index<0: return false
	await tap(KEY_HOME)
	for i in index: await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	for i in 240:
		await frames(1)
		if not core.casting.casting("player") and not core.casting.readied("player"): break
	var effects: Array = core.timed_effects._states.get("player",{}).values().map(func(r): return r.effect)
	observations.group = {"original":original,"condition":core.items._possessions[key].condition,"effects":effects}
	var charged: Dictionary = core.items._possessions[key]
	var resource := preload("res://scripts/item/power_resources.gd")
	var power: Dictionary = core.items.enchantments.profile("regular-014").powers[0]
	observations.group.key = key
	observations.group.resources = charged.state.resources.duplicate(true)
	check("one independent charge spent",2,charged.state.resources.get("charges-0"))
	if not charged.state.resources.has("charges-0"): return false
	var end := resource.deadline(charged.state.resources,0)
	check("cooldown blocks at departure",false,resource.available(charged,power,0,core.calendar.query().timestamp))
	check("exact calendar cooldown",true,not resource.available(charged,power,0,end-1) and resource.available(charged,power,0,end))
	return not q.active() and observations.group.condition==original-14 and "light" in effects and "free-action" in effects and core.casting._last==last and core.actors.vital_projection(core.gates.session,"player").current.magicka==mana

func departure_effects() -> String:
	const Gear = preload("res://tests/effect_gear.gd")
	var ring: String = await Gear.equip(self)
	if ring.is_empty(): return ""
	check("G releases both self powers for item condition only",true,await departure_group())
	var scope: String = core.snapshot().session
	var grant := {"spell":"starter-spell-absorption","source":"created-course","protected":false}
	var learned: Dictionary = core.magic.learn(core.provider,scope,grant)
	check("ward learned at departure",true,learned.ok)
	if not learned.ok: return ring
	var intent: Dictionary = core.magic.capture(scope,"player",learned.entries[0]).intent
	observations.ward = {"quote":core.magic.current_quote(intent),"before":core.actors.vital_projection(scope,"player").current}
	await tap(KEY_F)
	var view: Control = shell.spellbook_view
	check("F opens book at departure",true,view.active())
	if not view.active(): return ring
	view.highlight(intent.entry)
	await tap(KEY_ENTER)
	if core.casting.readied("player"):
		var click := InputEventMouseButton.new()
		click.position = host.get_viewport_rect().get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		host.get_viewport().push_input(click,true)
		await frames(2)
		click.pressed = false
		host.get_viewport().push_input(click,true)
	for i in 180:
		if not effect_wards().is_empty(): break
		await frames(1)
	await frames(18)
	observations.ward["after"] = core.actors.vital_projection(scope,"player").current
	check("real ward and equipped item overlap",true,effect_wards().size()==1 and not Gear.active(core,ring).is_empty())
	await tap(KEY_H)
	check("ward and gear still open summary",["status-info",1],[shell.windows.top().get("window"),shell.status_view.stage])
	if not shell.status_view.active(): return ring
	await tap(KEY_H)
	check("health above summary",2,shell.status_view.stage)
	await tap(KEY_ESCAPE)
	await tap(KEY_I)
	check("I reaches all effects","vitals_details",shell.windows.top().get("window"))
	await tap(KEY_ESCAPE)
	check("Escape returns from details",true,shell.windows.top().is_empty())
	observations.ward["ring"] = Gear.active(core,ring).duplicate(true)
	observations.ward["condition"] = core.items._possessions[ring].condition
	return ring

func effect_wards() -> Array:
	return core.timed_effects._states.get("player",{}).values().filter(func(r): return r.effect == "spell-absorption")

func travel_before_entry(doors: RefCounted) -> void:
	const Gear = preload("res://tests/effect_gear.gd")
	var ring := await departure_effects()
	doors.check("unvisited source",true,core.world.outdoors() and core.world.visit.unvisited(core.world._state))

	var travel := preload("res://tests/fast_travel_cases.gd").new()
	var w: RefCounted = core.world
	if not await travel.map._open(doors,KEY_M,"world"): return
	var menu: Control = shell.place_map
	menu.select_place(travel.AWAY,"picker")
	await frames(3)
	observations.destination = menu.dialog
	if menu.dialog.get("kind") != "preview" or not menu.dialog.token.ok: return
	await travel.map.press(doors,KEY_S)
	await travel.map.press(doors,KEY_N)
	await travel.map.press(doors,KEY_B)
	if not await travel.map.await_departure(doors): return
	for i in 1200:
		if not core.travel.active() or core.travel.failed(): break
		await frames(1)
	observations.travel = [core.travel.projection(),w.presence(w._scope)]
	if w.presence(w._scope).town != travel.AWAY: return
	if not ring.is_empty() and observations.has("ward"):
		var held := Gear.active(core,ring)
		observations.ward["arrival"] = held.duplicate(true)
		check("travel expires temporary ward",[],effect_wards())
		check("both G effects end on the journey",true,core.timed_effects._states.get("player",{}).values().all(func(r): return r.spell not in ["classic-spell-004","classic-spell-009"]))
		check("wear and phase advance in transit",true,not held.is_empty() and held.id==observations.ward.ring.id and int(held.expires_ms)>int(observations.ward.ring.expires_ms) and core.items._possessions[ring].condition<observations.ward.condition)
	if core.quests._instances.has(1) and core.quests.view(1).definition==OpeningCases.Plan.TUTORIAL:
		var later := OpeningCases.new()
		later.h = self
		later.r = core.quests
		observations.pages = []
		if not await later.page("1013",KEY_N): return
		await frames(12)
		check("village skips city page",true,core.quests.outcome(1).journal.is_empty() and observations.pages.size()==1)
	if not await travel.towns._settle_streets(doors,"destination"): return
	if storm:
		Climate.inspect_view(self,false,"travel_landing")
		if DisplayServer.get_name()!="headless": await capture(host,"storm-landing")
	if not await travel._shop(doors): return
	check("regional interaction before entry",true,w.regional(w._scope).ok and w.visit.unvisited(w._state) and w.visit.dormant.is_empty())
	var scope: String = w._scope
	var memory: Dictionary = core.automap.memory.state.duplicate(true)
	var release := await street_spell(doors,travel)
	var restored := {}
	var watch := func(_before, current, _reason):
		if current.ready and current.session!=scope and restored.is_empty():
			restored["flight"] = core.casting._flights.get(release.get("cast"),{}).duplicate(true)
	if not release.is_empty(): core.state_changed.connect(watch)
	await shell.quicksave()
	if not release.is_empty(): core.gates.release(release.hold,"street-spell")
	if not core.saves.quick_target().ok or shell.quickload().kind!="pending": return
	await wait_entry()
	confirm_discard()
	await wait_entry()
	shell.render()
	await settle()
	observations.travel_load = outcomes.back()
	if not release.is_empty():
		core.state_changed.disconnect(watch)
		var resumed: Dictionary = restored.get("flight",{})
		check("same missile after load without grant",true,not resumed.is_empty() and resumed.payload.session==core.gates.session and not knowledge().has("starter-fire-dart"))
		if not resumed.is_empty():
			var current: Dictionary = core.casting._flights.get(release.cast,{})
			check("resumed independent motion",true,current.is_empty() or current.remaining_ns<resumed.remaining_ns)
	if not ring.is_empty() and core.snapshot().ready:
		check("travelled held source reconstructed",true,not Gear.active(core,ring).is_empty())
		if observations.get("group",{}).has("key"):
			var charged: Dictionary = core.items._possessions[observations.group.key]
			check("travel and load preserve spent charges and absolute deadline",observations.group.resources,charged.state.resources)
			var power: Dictionary = core.items.enchantments.profile("regular-014").powers[0]
			check("cooldown cleared in transit",true,preload("res://scripts/item/power_resources.gd").available(charged,power,0,core.calendar.query().timestamp))
		await Gear.remove(self,ring)
	check("unvisited after travelled reload",true,core.snapshot().ready and w._scope!=scope and w.presence(w._scope).town==travel.AWAY and w.visit.settled_outside(w))
	check("only earned room exploration",true,not memory.maps.is_empty() and Equal.equal_input(memory,core.automap.memory.state))
	if not release.is_empty() and core.snapshot().ready:
		var market: Dictionary = w.residency._jobs[travel.AWAY+"/placement-00000"]
		var entrance: Dictionary = market.unit.doors[travel.towns.SHOP].link.exterior
		doors.aim(market.unit.root.global_position+entrance.position)
		await frames(10)
		check("outside flight still live before crossing",true,core.casting._flights.has(release.cast))
		check("ordinary paid flight permits departure",true,core.casting.crossing_ready())
		if not await travel.towns._trip(doors,travel.map.move,"building"): return
		check("market releases street delivery and pending receiver",true,not core.casting._flights.has(release.cast) and not core.health_effects._pending.has(release.cast))
		await frames(8)
		check("created character interrupts market loiter at committed time",true,await interrupted_wait())
		if storm:
			if DisplayServer.get_name()!="headless":
				var window: Node3D = core.provider._lighting.get_node("ExteriorWindow")
				doors.aim(window.global_position)
				await frames(8)
				var camera: Camera3D = shell.view_camera
				check("window in market camera",true,camera.is_position_in_frustum(window.global_position) and window._pane.is_visible_in_tree())
				observations.pane = [window.global_position,camera.global_position,camera.unproject_position(window.global_position)]
			if not await Climate.wait_inside(self) or not await write_character(): return
	observations.created_complete = true

func read_character() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("created-save.json")))
	if not decoded.ok: return
	var saved: Dictionary = decoded.value
	var settings: RefCounted = host.controller.settings
	check("cold application settings",true,settings.effective["creation/live_advancement"] and settings.effective["creation/item_lights"])
	var hold: int = core.gates.acquire("created-observe","",["simulation","input"])
	var start := Time.get_ticks_usec()
	core.state_changed.connect(func(previous, current, _reason):
		if previous.phase == "preflight" and current.phase != "preflight" and not observations.has("preflight_us"):
			observations.preflight_us = Time.get_ticks_usec()-start)
	await load_slot(saved.identity)
	observations.load_us = Time.get_ticks_usec()-start
	if opening_case=="changed":
		var catalog: RefCounted = core.saves.publication_catalog()
		var original: Dictionary = catalog.selected(saved.identity).reference
		observations.incompatible = outcomes.back()
		check("incompatible active winner rejected",true,outcomes.back().kind=="Failed" and outcomes.back().get("failure_kind")=="invalid_quest" and outcomes.back().reason.contains("packs/daybreak#torch") and core.world._scope=="" and not core.snapshot().ready)
		check("original intact",original.sha256,FileAccess.get_sha256(catalog.root.path_join(original.file)))
		core.gates.release(hold,"created-observe")
		observations.created_complete = true
		return
	check("fresh process restored",true,core.snapshot().ready)
	observations.outcomes = outcomes
	if not core.snapshot().ready: return
	OpeningCases.loaded(self,saved)
	shell.pause(); shell.render()
	var actual := snapshot()
	for owner in ["actor","world","movement","time","item","economy"]:
		check("same saved "+owner,true,actual[owner].ok and Equal.equal_input(actual[owner].payload,saved.state[owner].payload))
	check("same character",saved.identity.character,core.saves.current_character())
	check("same spellbook",saved.spells,knowledge())
	check("no creator, intro or grants",true,core.creation.token().is_empty() and core.provider._entry.is_empty() and observations.clips.is_empty() and core.items._fresh_inventory.is_empty())
	if modified: check_lake_walker()
	if not await check_restore(saved,hold): return
	character_ids.append(saved.identity.character)
	await return_title()
	await settle()
	settings.effective["media/creation_videos"] = false
	mode = "live-ranked-v1"; lights = true
	if not await build("questionnaire"): return
	check("next character follows changed preference",false,expected.start.in_dungeon)
	if opening_case=="pack":
		# Tutorial fails, optional watch is blocked and required chart
		# depends on watch. A partial story must never escape recovery.
		OpeningCases.deny(self,"@quest:if-away")
		if not action("begin"): return
		await wait_entry()
		await settle()
		observations.blocked = view.notice
		check("blocked dependent names cause",true,view.active() and view.notice.contains("chart") and view.notice.contains("watch") and view.notice.contains("tutorial"))
		check("retired partial pack",true,not core.snapshot().ready and core.quests._instances.is_empty() and core.quests._history.is_empty() and core.quests.messages.pending.is_empty())
		core.quests.ports.unavailable = ""
		if not await submit_game(true): return
		observations.created_complete = true
		return
	if not await submit_game(): return
	observations.created_complete = true

# Intact, separately committed fixture generations. Production never offers
# nonzero starting money or a ledger setter. Preserve the original generation.
func variant_slot(identity: Dictionary, variant: String) -> Dictionary:
	var catalog: RefCounted = core.saves.publication_catalog()
	var ref: Dictionary = catalog.selected(identity).reference
	var entries: Dictionary = Bundle.Zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(ref.file))).entries
	var meta: Dictionary = Plain.new().decode(entries["manifest.json"]).value
	var target: Dictionary = catalog.allocate(identity.character,"Accounts "+variant).target
	meta.identity = target.identity
	meta.metadata.slot_name = target.slot_name
	if meta.preview.state == "present": meta.preview.identity = target.identity
	# Each controlled copy has its own generation, including QUEST's envelope.
	var quest: Dictionary = meta.records[Bundle.QUEST]
	var payload: Dictionary = Plain.new().decode(entries[quest.path]).value
	payload.identity = target.identity
	entries[quest.path] = Bundle.json_bytes(payload)
	quest.bytes = str(entries[quest.path].size())
	quest.sha256 = Bundle.digest(entries[quest.path])
	var name: String = "base/world" if variant=="weather" else core.economy.RECORD
	var path: String = meta.records[name].path
	var facts: Dictionary = Plain.new().decode(entries[path]).value
	match variant:
		"weather": facts.weather.groups.Coast = "RemovedSky"
		"legacy":
			entries.erase(path)
			meta.records.erase(name)
		"foreign": facts.character = "99999"
		"damage": facts.balances[REGION] = -1
		"region": facts.coverage.erase(EXTRA if modified else OTHER)
		"removed":
			facts.coverage["packs/ph.creation#missing"] = PACKAGE
			facts.balances["packs/ph.creation#missing"] = 37
		"funded": facts.balances[REGION] = 37
		_: return {}
	if variant != "legacy":
		entries[path] = Bundle.json_bytes(facts)
		meta.records[name].bytes = str(entries[path].size())
		meta.records[name].sha256 = Bundle.digest(entries[path])
	entries["manifest.json"] = Bundle.json_bytes(meta)
	var bytes: PackedByteArray = Bundle.Zip.encode(entries).bytes
	var staged: Dictionary = catalog.prepare(target,{"ok":true,"manifest":meta,"bytes":bytes},{})
	check("separate controlled slot "+variant,true,staged.ok)
	if not staged.ok: return {}
	var file := FileAccess.open(staged.path,FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var result: Dictionary = catalog.commit(target)
	catalog.settle()
	return target.identity if result.get("committed",false) else {}

func check_restore(saved: Dictionary, observe: int) -> bool:
	var e: RefCounted = core.economy
	if not accounts(): return false
	var catalog: RefCounted = core.saves.publication_catalog()
	var ref: Dictionary = catalog.selected(saved.identity).reference
	var scope: String = core.snapshot().session
	var seq: String = catalog.root.path_join("character-sequence.json")
	var before := FileAccess.get_sha256(seq)
	var current := snapshot()
	var faults := ["region","removed"] if modified else ["legacy","foreign","damage"]
	for fault in faults:
		var bad := variant_slot(saved.identity,fault)
		if bad.is_empty(): return false
		var source: Dictionary = catalog.selected(bad).reference
		await load_slot(bad)
		var terminal: Dictionary = outcomes.back()
		check("preflight "+fault,true,terminal.kind=="Failed" and core.snapshot().session==scope and core.snapshot().ready)
		check("specific rejection "+fault,{"legacy":"unsupported_participant_version","damage":"invalid_economy","region":"invalid_economy","removed":"invalid_economy","foreign":"invalid_owner_links"}[fault],terminal.get("failure_kind"))
		if shell.save_picker.active(): shell.save_picker.back()
		check("outgoing game untouched "+fault,true,Equal.equal_input(current,snapshot()) and FileAccess.get_sha256(catalog.root.path_join(source.file))==source.sha256)
	core.gates.release(observe,"created-observe")
	shell.render()
	if shell.windows.top().get("window")=="pause": select_control("Resume")
	await settle()
	await tap(KEY_N)
	if not await inspect_gold(shell.character_view): return false
	shell.character_view.back()
	await settle()
	var hold: int = core.gates.acquire("restore-balance","",["simulation","input"])
	await load_slot(saved.funded)
	if not core.snapshot().ready or not accounts(37): return false
	var shown: Dictionary = e.status(core.snapshot().session,saved.identity.character,"en")
	check("held status scoped",true,shown.ok and shown.rows.size()==1)
	if not shown.ok or shown.rows.is_empty(): return false
	shown.rows[0].deposit = 999
	check("status detached",37,e.status(core.snapshot().session,saved.identity.character,"en").rows[0].deposit)
	check("hydrated rather than reset",true,core.snapshot().session!=scope and e._facts.balances=={REGION:37} and e.account(core.snapshot().session,saved.identity.character,OTHER).deposit==0)
	check("no fresh reservation or grants",true,before==FileAccess.get_sha256(seq) and core.items._fresh_inventory.is_empty() and knowledge()==saved.spells)
	check("saved owner time and possessions",true,Equal.equal_input(snapshot().time.payload,saved.state.time.payload) and Equal.equal_input(snapshot().item.payload,saved.state.item.payload))
	core.gates.release(hold,"restore-balance")
	await tap(KEY_N)
	if not await inspect_gold(shell.character_view,37): return false
	shell.character_view.back()
	await settle()
	var resaved := await save_named("Balance again")
	if resaved.is_empty(): return false
	var next: Dictionary = catalog.selected(resaved).reference
	var files: Dictionary = Bundle.Zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(next.file))).entries
	check("funded owner saved again",true,Plain.new().decode(files["base/economy.json"]).value==e._facts and e._facts.balances.get(REGION)==37)
	check("original generation intact",ref.sha256,FileAccess.get_sha256(catalog.root.path_join(ref.file)))
	return true

const PACKAGE := "ph.creation"
const GRANTS := "privateers-hold-grants"

func patch(file: String, changes: Dictionary, domain := "session.scenarios", id := GRANTS) -> void:
	write(file,JSON.stringify({"domain":domain,"path":"catalog","operation":"patch","entries":[{"id":id,"value":changes}]}))

func write_regions(directory: String) -> void:
	var geo = preload("res://scripts/data/geography_inputs.gd")
	var additions := [{"id":"coast","value":geo.value("region",{"name":"Coast"})}]
	for n in 63:
		additions.push_front({"id":"ridge-%02d"%n,"value":geo.value("region",{"name":"Ridge %d"%n})})
	write(directory.path_join("regions.json"),JSON.stringify({"domain":geo.DOMAIN,"path":"packs/"+PACKAGE,"operation":"add","entries":additions}))

func install(audit: RefCounted) -> bool:
	var c: RefCounted = host.controller
	var root: String = c.mods.root
	var directory := root.path_join("Mods/Origin")
	var package := manifest(PACKAGE)
	package.content = ["starting.json","regions.json"]
	var geo = preload("res://scripts/data/geography_inputs.gd")
	var wording := manifest("ph.accounts")
	wording.content = ["bank.csv"]
	wording.capabilities = ["text-catalog-v1"]
	var labels := []
	var words := {"region":"Land","account":"Savings","loan":"Debt","due":"Pay by","empty":"Vacant"}
	for key in words:
		var value: String = words[key]
		labels.append(row("detail."+key,"en",value,"replace","en","",false,false,false,"character"))
	labels.append(row("creation.start_in_dungeon","en","Begin in the cave","add","en","",false,false,false,"settings"))
	labels.append(row("creation.start_in_dungeon_info","en","Begin inside Privateer's Hold","add","en","",false,false,false,"settings"))
	archive(root.path_join("Mods/Bank.zip"),{"mod.json":JSON.stringify(wording),"bank.csv":csv(labels)})
	write(root.path_join("Overrides/bank.csv"),csv([row("detail.empty","en","No deposits","replace","en","",false,false,false,"character")]))
	write(root.path_join("Overrides/area.json"),JSON.stringify({"domain":geo.DOMAIN,"path":"packs/classic","operation":"patch","entries":[{"id":"region-17","value":{"data":{"name":"Coastal","map_text":{"en":{"name":"High Coast"}}}}}]}))
	write(directory.path_join("mod.json"),JSON.stringify(package))
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_grants.json")).entries[0].value
	var mage: Dictionary = stock["class-00"]
	mage.equipment[0].material = "silver"
	var row := mage.duplicate(true)
	row.spells.append("unknown-beginner-spell")
	var file := directory.path_join("starting.json")
	patch(file,{"class-00":row,"gold":120})
	patch(root.path_join("Overrides/later.json"),{"gold":163})
	var spells: Dictionary = preload("res://scripts/data/item_spell_formats.gd").decode("spells-std-v1",FileAccess.get_file_as_bytes(audit.fixture.classic_source.path_join("SPELLS.STD")))
	if not spells.ok: return false
	var buoyancy: Dictionary = spells.records["1"]
	buoyancy.erase("kind")
	var foreign := buoyancy.duplicate(true)
	foreign.source_record.sha256 = "0".repeat(64)
	var source := preload("res://scripts/magic/definitions.gd")
	var shipped := "@shipped/"+source.Inputs.VERSION
	check("different input untouched",false,source.pinned_buoyancy(foreign,shipped))
	check("only pinned Buoyancy qualifies",true,source.pinned_buoyancy(buoyancy,shipped))
	check("later data with original digest owns element",false,source.pinned_buoyancy(buoyancy,"@loose"))
	buoyancy.element = 4
	buoyancy.name = "Lake Walker"
	patch(root.path_join("Overrides/spell.json"),{"data":buoyancy},"item-spell.inputs","classic-spell-001")
	if opening_case=="pack" and not OpeningCases.Packs.install(self,c): return false
	c.mods.rescan()
	check("enable package",true,c.mods.edit(PACKAGE,"toggle").ok and c.mods.edit("ph.accounts","toggle").ok and c.mods.save_profile().ok)
	c.select_folder(audit.fixture.classic_source)
	await audit.wait_route()
	var issues: Array = c.prepared_content.get("issues",[])
	observations.rejected = issues
	check("wrong spell attributed to class row",true,issues.any(func(i):return i.source==PACKAGE+"/starting.json" and i.target=="unknown-beginner-spell" and i.omittable) and (opening_case=="pack" or issues.size()==1))
	if opening_case=="pack":
		check("registration field keeps provider",true,issues.any(func(i):return i.get("record")=="torch" and i.get("field")=="startup_v1" and i.provider.provider=="daybreak" and i.target=="packs/daybreak#missing"))
		for needle in ["cycle","missing","chart","Malformed registration","not-available","Duplicate registration","Duplicate definition"]:
			check("registration error "+needle,true,issues.any(func(i):return i.get("provider",{}).get("provider")=="daybreak" and str(i).contains(needle)))
		OpeningCases.Packs.folder(self,root,false)
	check("failed candidate never visible",true,c.route == "package_recovery" and not c.menu_entered and c.providers.definitions.content_ticket() == -1 and button("New Game") == null)
	if c.route != "package_recovery": return false
	patch(file,{"class-00":mage,"gold":120})
	if not select_control("Retry"): return false
	await audit.wait_route()
	return true

func modified_content(c: RefCounted) -> void:
	var registry: RefCounted = c.providers.definitions
	check("locked until restart",true,c.mods.locked and registry.prepare(c.mods).kind == "locked")
	var area: Dictionary = registry.query("geography.inputs","packs/classic","region-17").record
	check("loose localized region retains origin",true,area.identity.package=="@shipped/geography-inputs-v1" and area.fields.data.provider=="@loose" and area.value.data.map_text.en.name=="High Coast")
	for key in ["region","empty"]:
		var text: Dictionary = preload("res://scripts/data/text_catalog.gd").lookup(registry,"character","detail."+key,"en")
		check("account text winner "+key,"@loose" if key=="empty" else "ph.accounts",text.get("winner",{}).get("provider"))
	var entry: Dictionary = registry.query("session.scenarios","catalog",GRANTS).record
	check("installed class and later loose gold",true,entry.fields["class-00"].provider == PACKAGE and entry.fields.gold.provider == "@loose" and entry.value.gold == 163)
	var spell: Dictionary = registry.query("item-spell.inputs","catalog","classic-spell-001").record
	check("loose spell edits survive baseline correction",true,spell.fields.data.provider == "@loose" and spell.value.data.name == "Lake Walker" and spell.value.data.element == 4)
	var converted: Dictionary = registry.point_query("magic.definitions",{"op":"spell","id":"classic-spell-001"})
	check("loose spell converts without stock correction",true,converted.ok and converted.spell.name == "Lake Walker" and not converted.spell.provenance.input.has("correction"))

class DoorstepFaults extends "res://scripts/session/m2_entry_provider.gd":
	var staged_seasons := []
	func _check_entrance(shell: RefCounted) -> Dictionary:
		if lifecycle().snapshot().phase=="preflight":
			var root: Node3D = shell.dungeon_assembly.area_root(_entry.layout)
			var art: RefCounted = root.get_meta("exterior_art") if root.has_meta("exterior_art") else null
			staged_seasons.append([art.context().season if art!=null else "",lifecycle().calendar.query().ok])
		return super._check_entrance(shell)

	var obstruction := true
	var old_window: RefCounted
	var old_lease := {}
	var refuse_cleanup := true
	func _prepare_outside(ticket: Dictionary, shell: RefCounted) -> Dictionary:
		var win: RefCounted = lifecycle().world.residency._window
		if obstruction:
			old_window = win
			win._admission = func(lease: Dictionary):
				old_lease = lease
				return true
		var result := await super._prepare_outside(ticket,shell)
		if not result.ok or not obstruction: return result
		obstruction = false
		var body := StaticBody3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4,4,4)
		var shape := CollisionShape3D.new()
		shape.shape = box
		body.add_child(shape)
		body.position = shell.dungeon_assembly.marker_candidate(_entry.layout,_entry.route).position
		shell.dungeon_assembly.area_root(_entry.layout).add_child(body)
		body.force_update_transform()
		await shell.host.get_tree().physics_frame
		return result
	func cleanup(ticket: Dictionary, scope: String) -> Dictionary:
		if not scope.is_empty() and refuse_cleanup:
			refuse_cleanup = false
			return unavailable("Controlled cleanup interruption.")
		return super.cleanup(ticket,scope)

class WeatherFault extends "res://scripts/time/exterior_climate.gd":
	var refuse := true
	var guarded := false
	func establish(scope: String, changed := true, fresh_ticket := {}) -> bool:
		if refuse and not fresh_ticket.is_empty():
			refuse = false
			return false
		var c: RefCounted = _core.get_ref()
		var sealed: bool = not c.randomness.source(scope,self,"weather").ok and c.randomness.initial_weather(c.provider,fresh_ticket)==""
		var ok := super.establish(scope,changed,fresh_ticket)
		guarded = sealed and ok and c.randomness.initial_weather(self,fresh_ticket)=="" and not c.gates.gameplay_input() and c.gates.blocked("save") and not c.gates.simulation()
		return ok

func outside_failure() -> bool:
	var e := probe()
	e.deny = true
	var provider := DoorstepFaults.new(shell)
	provider.creation_video = core.provider.creation_video
	provider.cancel_creation_video = core.provider.cancel_creation_video
	core.provider = provider
	core.retiring.disconnect(core.climate.retire)
	core.climate = WeatherFault.new(core)
	core.retiring.connect(core.climate.retire)
	if not await build("list"): return false
	var old: Dictionary = expected
	var settings: RefCounted = host.controller.settings
	check("choice applied at overview",true,settings.apply({"creation/start_in_dungeon":false},func(v): return v=={"creation/start_in_dungeon":false}).ok and not settings.effective["creation/start_in_dungeon"])
	check("cached preview cannot submit","settings",core.creation.submit(core,old).kind)
	if not action("begin"): return false
	expected = core.last_intent.selection.creation
	var ticket: Dictionary = core.ticket()
	check("new preview keeps clothing",true,expected.id!=old.id and expected.start.shirt_dye==old.start.shirt_dye and not expected.start.in_dungeon)
	check("choice changed after admission",true,settings.apply({"creation/start_in_dungeon":true},func(v): return v=={"creation/start_in_dungeon":true}).ok and settings.effective["creation/start_in_dungeon"])
	provider._resume_created(ticket)
	for i in 300:
		if core.cleanup_blocked() or not core.busy(): break
		await host.get_tree().process_frame
	check("failed cleanup covered",true,core.cleanup_blocked() and not core.gates.simulation() and not core.snapshot().ready)
	await settle()
	if not select_control("Retry Cleanup"): return false
	await settle()
	observations.obstructed = [outcomes.duplicate(true),view.notice,view._buttons.keys(),core.snapshot()]
	check("blocked placement precedes allocation",[],e.reservations)
	check("obstructed landing failed",true,outcomes.back().kind=="Failed" and view.notice.contains("blocked"))
	check("retired terrain response",true,not provider.old_lease.is_empty() and not provider.old_window.complete(provider.old_lease,{"ok":false}) and provider.old_window._slots.is_empty())
	await creator.image(host,"obstructed.png")
	for notice in ["Regional account setup failed.","Required outdoor weather"]:
		if not view._buttons.has("retry"): return false
		view._buttons.retry.pressed.emit()
		provider._resume_created(ticket)
		check("immutable retry",true,core.last_intent.selection.creation==expected)
		await wait_entry()
		await settle()
		check("owned failure "+notice,true,outcomes.back().kind=="Failed" and view.notice.contains(notice) and not core.snapshot().ready)
		check("partial world retired",true,core.world._scope.is_empty() and e._facts.is_empty() and core.actors._actors.is_empty() and core.world.residency._window==null and core.provider._entry.is_empty())
	if not await submit_game(true): return false
	check("all four attempts stage the overridden season before TIME starts",[["spring",false],["spring",false],["spring",false],["spring",false]],provider.staged_seasons)
	check("only initial TIME draw allowed under cover",true,core.climate.guarded and not core.randomness._active.has("weather_drawn"))
	check("one reservation per admitted landing",["1","2","3"],e.reservations)
	check("one success",1,outcomes.filter(func(r):return r.kind=="Succeeded").size())
	return true

class DenyOnce extends "res://scripts/session/m2_entry_provider.gd":
	var late := true
	var fail_cleanup := false
	func _prepare_lighting(policy: Dictionary, layout: Dictionary, scope: String) -> Dictionary:
		if late:
			late = false
			return unavailable("Late lighting failure.")
		return super._prepare_lighting(policy,layout,scope)
	func cleanup(ticket: Dictionary, scope: String) -> Dictionary:
		if fail_cleanup and not scope.is_empty():
			fail_cleanup = false
			return unavailable("Controlled cleanup interruption.")
		return super.cleanup(ticket,scope)
	var refusals := 0
	func starting_inventory_current(ticket: Dictionary, kit: Dictionary) -> bool:
		if not super.starting_inventory_current(ticket,kit): return false
		if refusals == 0:
			refusals += 1
			return false
		return true

func recovery() -> bool:
	var e := probe()
	e.deny = true
	var provider := DenyOnce.new(shell)
	provider.creation_video = core.provider.creation_video
	provider.cancel_creation_video = core.provider.cancel_creation_video
	provider.death_video = core.provider.death_video
	core.provider = provider
	if not await build("custom","class-16"): return false
	var fake := expected.duplicate(true)
	fake.draft.selections.name = "Different Name"
	check("forged payload refused","identity",core.creation.submit(core,fake).kind)
	check("unadmitted capture cannot start","Failed",core.request({"id":"forged","mode":"new","origin":"","selection":{"creation":expected}}).kind)
	check("no forged preflight",true,provider._entry.is_empty() and core.last_intent.is_empty())
	if not action("begin"): return false
	var stale: Dictionary = core.ticket()
	var first: Dictionary = core.last_intent.duplicate(true)
	check("cancel before replacement",true,core.cancel(stale))
	provider._resume_created(stale)
	await settle()
	check("cancel releases reservations and requests",true,not core.busy() and not core.complete_preflight(stale,{"ok":true}) and core.snapshot().session.is_empty() and provider._entry.is_empty() and core.creation._requests.is_empty() and view.active())
	check("cancelled submission cannot be replayed","Failed",core.request(first).kind)
	if not action("begin"): return false
	var trial: Dictionary = core.last_intent.duplicate(true)
	check("new ID, same choices after cancel",true,trial.id != first.id and trial.selection.creation.start == first.selection.creation.start and trial.selection.creation.draft == first.selection.creation.draft)
	expected = trial.selection.creation
	await wait_entry()
	await settle()
	observations.failure = [outcomes.duplicate(true),view.notice,view._buttons.keys()]
	check("failed grants release staged standing",true,core.factions._values.is_empty() and core.factions._links.graph.is_empty())
	check("required grant refused after commitment",true,provider.refusals == 1 and outcomes.back().kind == "Failed" and not view.notice.is_empty())
	check("cleanup precedes retry",true,not core.busy() and core.snapshot().session.is_empty() and core.actors._actors.is_empty() and core.items._fresh_inventory.is_empty() and provider._entry.is_empty() and core.saves.current_character().is_empty() and core.last_intent.is_empty() and not core._receipts.has(trial.id))
	check("owner reason without an internal status prefix",true,view.notice.begins_with("Could not prepare starting items."))
	check("actionable recovery",true,view.active() and view._buttons.has_all(["restart","exit","retry"]) and not view._buttons.retry.disabled)
	if not view.active() or not view._buttons.has("retry"): return false
	check("retry takes focus",true,host.get_viewport().gui_get_focus_owner() == view._buttons.retry)
	await creator.image(host,"retry.png")
	check("no second Begin after failure",false,view.action("begin",view.navigation.context()).ok)
	for notice in ["Regional account setup failed.","Late lighting failure."]:
		view._buttons.retry.pressed.emit()
		check("retained inputs",true,core.busy() and core.last_intent.selection.creation==expected)
		await wait_entry()
		await settle()
		check("failed admission "+notice,true,outcomes.back().kind=="Failed" and not core.snapshot().ready and view.notice.contains(notice) and view.active())
		check("clean retry",true,e._scope.is_empty() and e._facts.is_empty() and core.automap._fresh.is_empty() and core._operation.is_empty() and provider._entry.is_empty() and not view._buttons.retry.disabled)
		if not view.active(): return false
	OpeningCases.deny(self,"@quest:reward")
	provider.fail_cleanup = true
	view._buttons.retry.pressed.emit()
	for i in 900:
		if core.cleanup_blocked() or not core.busy(): break
		await frames(1)
	check("required failure stays covered",true,core.cleanup_blocked() and not core.snapshot().ready and not core.gates.simulation())
	await settle()
	if not select_control("Retry Cleanup"): return false
	await wait_entry()
	await settle()
	observations.required = [view.notice,core.snapshot(),outcomes.back()]
	check("no partial story",true,view.active() and view.notice.contains("brisienna") and core.quests._instances.is_empty() and core.quests._history.is_empty() and core.world._scope=="" and core.quests.messages.pending.is_empty() and e._facts.is_empty())
	core.quests.ports.unavailable = ""
	if not await submit_game(true): return false
	check("failed and retired identities burned",["2","3","4","5"],e.reservations)
	check("only placed candidates installed",3,e.installs)
	check("abandoned callback rejected",false,e.initialize(provider,e.callbacks[0][0],e.callbacks[0][1]).ok)
	provider.fail_cleanup = true
	await return_title()
	check("cleanup interruption stays gated",true,core.cleanup_blocked() and not core.snapshot().ready and e._facts.is_empty())
	check("safe cleanup retry",true,core.retry_cleanup() and not core.cleanup_blocked() and core.snapshot().session.is_empty())
	return true

func repeat() -> bool:
	var e := probe()
	for run in 3:
		lights = run == 2
		host.controller.settings.effective["creation/item_lights"] = lights
		if not await build("list","class-13","argonian","male"): return false
		var attempts := []
		var retry := allocation_retry(attempts)
		core.state_changed.connect(retry)
		var started := await submit_game()
		core.state_changed.disconnect(retry)
		if not started: return false
		check("gated CHAR retry supplies this character",true,attempts.size()==2 and attempts[0]==attempts[1] and attempts[0].get("character")==core.saves.current_character())
		check("no gameplay time or input during ECON admission",true,e.gated)
		var read_count := e.reads
		await frames(8)
		check("no idle status reads",read_count,e.reads)
		check("one install with exact retries",true,e.installs==run+1 and e.callbacks.size()==run+1 and e.callbacks.back()[2])
		check("stale callback rejected",false,e.initialize(core.provider,e.callbacks[0][0],e.callbacks[0][1]).ok)
		if run==0:
			await tap(KEY_N)
			var sheet: Control = shell.character_view
			sheet.activate("name")
			sheet._edit.text = "Renamed Explorer"
			sheet.submit_name()
			await settle()
			check("rename keeps accounts",true,sheet.model.values.name=="Renamed Explorer" and accounts() and e.installs==1)
			sheet.back()
			await settle()
		if run == 2: break
		var start := Time.get_ticks_usec()
		await return_title()
		measured[-1].release_us = Time.get_ticks_usec()-start
		await settle()
		check("accounts retired",true,e._facts.is_empty() and e._data==null and e.revision==0 and e.status("old","1","en").kind=="unavailable")
		check("released on return",true,core.provider._entry.is_empty() and core.provider._inventory_services.is_empty() and core.actors._actors.is_empty() and core.creation._captures.is_empty() and core.creation._requests.is_empty() and core.creation._failed.is_empty())
	check("identical first and retired inputs then seven additional lights",true,measured[0].grants == measured[1].grants and measured[2].grants == measured[1].grants+7)
	return true

func check_crossing(_direction: String) -> bool:
	return true

func passage() -> bool:
	# Controlled approach only, after the real opening spawn. Neither
	# destination is assigned by this helper.
	var doors := preload("res://tests/ph_crossing_cases.gd").new()
	doors.host = host
	doors.shell = shell
	doors.core = core
	doors.sandbox = sandbox
	doors.stage = stage
	doors.observations = observations
	var original: Dictionary = core.actors.projection(core.snapshot().session,"player").record.identity
	var character: String = core.saves.current_character()
	var before := possessions().duplicate(true)
	var events := []
	core.world.crossing.finished.connect(func(r: Dictionary): events.append(r))
	var frame: Dictionary = core.world.geography(core.gates.session)
	check("created character acquired indoor anchor",true,frame.ok and frame.area == "dungeon" and frame.doorway.is_empty() and frame.pixel == [109,158] and core.world.spatial.current(shell.placement))
	if not frame.ok: return false
	check("controlled source capsule",true,await doors._approach())
	var lessons := OpeningCases.new()
	if stage=="created-exit":
		lessons.setup(self)
		if opening_case!="early" and not await lessons.lessons(): return false
	for direction in ["exit","enter"]:
		var ready := await doors._aim_door()
		check("player sees actual door "+direction,true,ready)
		if not ready: return false
		var count := events.size()
		await doors.activate_door()
		for tick in 1200:
			if events.size() > count or (tick > 15 and not core.world.crossing.busy()): break
			await host.get_tree().process_frame
		observations.passage = events
		check("one successful crossing "+direction,true,events.size() == count+1 and events.back().ok and core.world.outdoors() == (direction == "exit"))
		if events.size() <= count or not events.back().ok: return false
		if stage=="created-exit" and direction=="exit":
			if opening_case=="early" and not await lessons.lessons(): return false
			if not await lessons.page("1042",KEY_N): return false
			await frames(15)
			check("exit lesson consumed",true,core.quests.view(1).is_empty() and core.quests._flags.get("dfu:await-quest-255",false))
		check("live created player "+direction,true,core.actors.projection(core.snapshot().session,"player").record.identity == original and core.saves.current_character() == character and core.gates.gameplay_input())
		check("regional coverage survives "+direction,true,accounts() and core.economy.revision==1)
		check("personal equipment survives "+direction,true,possessions() == before)
		if not check_crossing(direction): return false
		var landing: Dictionary = core.world.geography(core.gates.session)
		check("created player landing "+direction,true,landing.ok and landing.site == frame.site and landing.doorway == doors.doorway and landing.area == ("exterior" if direction == "exit" else "dungeon") and core.world.spatial.current(shell.placement))
		if direction == "exit":
			check("ordinary exterior movement",true,await doors._walk_outside())
			check("created player walks through world",true,landing.offset != core.world.geography(core.gates.session).offset)
		else: check("restored site anchor",frame.offset,landing.offset)
	return true

func quit_during_intro() -> bool:
	await return_title()
	await settle()
	if not await build("list") or not action("begin"): return false
	var ticket: Dictionary = core.ticket()
	for step in 90:
		await host.get_tree().process_frame
		if not shell.video_playback._attempt.is_empty(): break
	check("optional playback in flight",true,not shell.video_playback._attempt.is_empty() and not core.snapshot().ready)
	# Pause shutdown at the existing preferences retry so the native player
	# can relinquish its scope before the last assertion is published.
	var adapter: RefCounted = host.controller.settings.adapter
	adapter.faults.settings_stage = true
	var unsaved: Dictionary = host.controller.settings.apply({"startup/show_setup":true})
	check("unsaved preference holds shutdown",true,not unsaved.ok and unsaved.get("unsaved",false))
	if unsaved.ok: return false
	shell.request_quit()
	for step in 90:
		await host.get_tree().process_frame
		if shell.video_playback._ending.is_empty() and button("Retry") != null: break
	adapter.faults.erase("settings_stage")
	check("quit releases video before retry",true,shell.quit_phase == "preferences" and shell.video_playback._attempt.is_empty() and shell.video_playback._ending.is_empty())
	core.provider._resume_created(ticket)
	check("shutdown revokes resume and draft",true,not core.busy() and core.creation.token().is_empty() and core.provider._entry.is_empty() and shell.creation_cinematics._ticket.is_empty() and core.snapshot().session.is_empty())
	check("cancelled entry delivered once",1,outcomes.filter(func(r): return r.id == ticket.id and r.kind == "Cancelled").size())
	return select_control("Retry")

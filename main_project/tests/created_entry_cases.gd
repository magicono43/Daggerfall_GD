extends "res://tests/title_cases.gd"
## Production title, real providers and immutable captures. Only entropy,
## hardware events and the explicitly selected failure boundary are controlled.
const Creator = preload("res://tests/creation_identity_ui_cases.gd")
const Custom = preload("res://scripts/char/custom_career.gd")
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
	expanded = audit.fixture.get("extra_regions",false) or audit.fixture.get("created_mod",false)
	biography_case = audit.fixture.get("biography_case","")
	creator.sandbox = sandbox
	var c: RefCounted = host.controller
	if stage not in ["created-read","traits-read"]:
		if c.route != "mandatory_setup": return false
		c.settings.effective["startup/show_setup"] = true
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
			c.select_folder(audit.fixture.classic_source)
			await audit.wait_route()
		if c.route != "optional_setup": observations.issues = c.prepared_content.get("issues",[])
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
	await settle()
	core.terminal.connect(func(r: Dictionary):
		ready_at = Time.get_ticks_usec()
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
	var clips := []
	shell.creation_cinematics.attempt_ended.connect(func(target: String, kind: String): clips.append({"target":target,"kind":kind}))
	observations.clips = clips
	return true

func created_course() -> void:
	if biography_case!="":
		await arkay()
		return
	if stage == "created-read":
		await read_character()
		return
	if stage == "created-repeat":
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
		if stage == "created-smoke" and not await history_keys(): return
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

func history_keys() -> bool:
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

func submit_game(retry := false) -> bool:
	var ok: Button = view._buttons.get("retry") if retry else creator.overview_button(view)
	check("visible final control",true,is_instance_valid(ok) and ok.is_visible_in_tree() and not ok.disabled)
	if not is_instance_valid(ok) or not ok.is_visible_in_tree() or ok.disabled: return false
	if visible_course:
		var field: LineEdit = view._editors["summary/name"]
		field.text = "Mirielle Ash"
		field.text_changed.emit(field.text)
		await creator.image(host,"overview.png")
		var old := expected.duplicate(true)
		submitted_at = Time.get_ticks_usec()
		ok.pressed.emit()
		check("OK commits last field edit",true,core.busy() and core.last_intent.selection.creation.draft.selections.name == "Mirielle Ash")
		check("earlier revision retired",false,core.creation.submit(core,old).get("ok",false))
		if core.busy(): expected = core.last_intent.selection.creation
	else:
		submitted_at = Time.get_ticks_usec()
		ok.pressed.emit()
	check("overview OK admitted",true,core.busy())
	if not core.busy():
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
	await wait_entry()
	if core.snapshot().ready and DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	measured.append({"ready_us":ready_at-submitted_at,"playable_frame_us":Time.get_ticks_usec()-submitted_at,"stages":core.provider.timings.stages.duplicate(true)})
	observations.measurements = measured
	observations.submit_us = ready_at-submitted_at
	observations.timings = core.provider.timings
	observations.outcomes = outcomes
	check("created entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return false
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
	check("real opening",true,shell.placement.snapshot().position.distance_to(Vector3(12.75,0.91,-41.8)) < 0.08)
	check("confirmed race and sex",true,actor.identity.race == s.race and actor.identity.gender == s.gender)
	check("reflexes",s.reflexes,actor.identity.reflexes)
	check("created service",true,core.player_actor == "player" and shell.vitals_view.actor == "player" and core.physical.available() and core.player_combat.available())
	check("created scope live",true,core.gates.simulation() and shell.windows.top().is_empty())
	check("different durable character",true,not core.saves.current_character().is_empty() and core.saves.current_character() not in character_ids)
	character_ids.append(core.saves.current_character())
	check("delivery release",true,core.creation.token().is_empty() and core.creation._requests.is_empty() and core.last_intent.is_empty() and core.provider._entry.is_empty() and core.actors._fresh_receipts.is_empty() and core.items._fresh_inventory.is_empty())
	return accounts() and grants(actor)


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
	for option in ["live_advancement","item_lights"]:
		var button_: CheckBox = host.panel.find_child("Creation_"+option,true,false)
		if button_ == null: return false
		var path: String = "creation/"+option
		check("default off "+option,false,button_.button_pressed)
		var validator: Callable = settings.schema[path].validate
		settings.schema[path].validate = func(_v): return false
		button_.button_pressed = true
		check("rejected "+option,true,not button_.button_pressed and not settings.effective[path])
		settings.schema[path].validate = validator
		settings.adapter.faults.settings_publish = true
		button_.button_pressed = true
		check("failed saving retains application "+option,true,button_.button_pressed and settings.effective[path] and not settings.value(settings.persisted,path))
		settings.adapter.faults.clear()
		if not select_control("Retry saving preferences"): return false
		await settle()
		button_ = host.panel.find_child("Creation_"+option,true,false)
		check("retry persistence "+option,true,settings.value(settings.persisted,path) and button_.button_pressed)
		host.panel.get_parent().ensure_control_visible(button_)
		await settle()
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
	var invalid: Dictionary = saved.actor.payload.duplicate(true)
	check("current CHAR payload accepted",true,core.actors.persistence.save_validate(invalid).ok)
	invalid.records.player.record.choices.origin.portrait_set = "fake"
	check("wrong portrait set rejected",false,core.actors.persistence.save_validate(invalid).ok)
	if not modified:
		invalid = saved.actor.payload.duplicate(true)
		invalid.records.player.record.choices.custom_career.hit_points_per_level += 1
		check("unmatched custom career fingerprint rejected","incompatible_character",core.actors.persistence.save_validate(invalid).get("kind"))
	var funded := variant_slot(identity,"funded")
	if funded.is_empty(): return false
	write(sandbox.path_join("created-save.json"),Bundle.json_bytes({"identity":identity,"funded":funded,"state":saved,"spells":knowledge()}).get_string_from_utf8())
	await return_title()
	await settle()
	if not title("saved return","new_game"): return false
	return select_control("Quit")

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
	check("fresh process restored",true,core.snapshot().ready)
	observations.outcomes = outcomes
	if not core.snapshot().ready: return
	shell.pause(); shell.render()
	var actual := snapshot()
	for owner in ["actor","world","movement","time","item","economy"]:
		check("same saved "+owner,true,actual[owner].ok and Equal.equal_input(actual[owner].payload,saved.state[owner].payload))
	check("same character",saved.identity.character,core.saves.current_character())
	check("same spellbook",saved.spells,knowledge())
	check("no creator, intro or grants",true,core.creation.token().is_empty() and core.provider._entry.is_empty() and observations.clips.is_empty() and core.items._fresh_inventory.is_empty())
	if not await check_restore(saved,hold): return
	character_ids.append(saved.identity.character)
	await return_title()
	await settle()
	settings.effective["media/creation_videos"] = false
	mode = "live-ranked-v1"; lights = true
	if not await build("questionnaire"): return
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
	var name: String = core.economy.RECORD
	var path: String = meta.records[name].path
	var facts: Dictionary = Plain.new().decode(entries[path]).value
	match variant:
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
	c.mods.rescan()
	check("enable package",true,c.mods.edit(PACKAGE,"toggle").ok and c.mods.edit("ph.accounts","toggle").ok and c.mods.save_profile().ok)
	c.select_folder(audit.fixture.classic_source)
	await audit.wait_route()
	var issues: Array = c.prepared_content.get("issues",[])
	observations.rejected = issues
	check("wrong spell attributed to class row",true,issues.size() == 1 and issues[0].source == PACKAGE+"/starting.json" and issues[0].target == "unknown-beginner-spell" and issues[0].omittable)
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

class DenyOnce extends "res://scripts/session/m2_entry_provider.gd":
	var late := true
	var fail_cleanup := false
	func _prepare_lighting(policy: Dictionary, layout: Dictionary, scope: String) -> Dictionary:
		if late:
			late = false
			return unavailable("Late lighting failure.")
		return super._prepare_lighting(policy,layout,scope)
	func cleanup(ticket: Dictionary, scope: String) -> Dictionary:
		if fail_cleanup:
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
	if not await submit_game(true): return false
	check("failed and retired identities burned",["2","3","4"],e.reservations)
	check("only late failure and final admission installed",2,e.installs)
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

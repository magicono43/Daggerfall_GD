extends RefCounted
## Controlled level and accepted exposure, then production MAGIC and TIME.
## The English oracle is independent of the live Status and RSC readers.
const ROT := "disease-stomach-rot"
const TEXT := "You have contracted Stomach Rot.\nIt is a permanent condition, unless\nyou are cured, characterized by a\nslight daily drop in health."
const DAY := 86400000

static func policy(disease: Variant, poison: Variant) -> String:
	return JSON.stringify({"domain":"actor.baseline","path":"vitals","operation":"patch",
		"entries":[{"id":"player","value":{"disease_icons":disease,"poison_icons":poison}}]})

static func install(t) -> void:
	var mods: RefCounted = t.host.controller.mods
	var package: Dictionary = t.manifest("review.visibility")
	package.capabilities = ["data.actor-baseline-v1"]
	package.content = ["vitals.json"]
	t.write(mods.root.path_join("Mods/Visibility/mod.json"),JSON.stringify(package))
	t.write(mods.root.path_join("Mods/Visibility/vitals.json"),policy(1 if t.stage == "icons-package" else true,false))
	if t.stage == "icons-loose": t.write(mods.root.path_join("Overrides/vitals.json"),policy(false,true))
	mods.rescan()
	mods.edit("review.visibility","toggle")

static func repair(t) -> void:
	var controller: RefCounted = t.host.controller
	var issues: Array = controller.prepared_content.get("issues",[])
	t.observations.rejection = issues
	t.check("bad visibility patch rejects before publication",true,not controller.prepared_content.ok and controller.providers.definitions.content_ticket() < 0)
	t.check("bad flag attributed to package",true,issues.size() == 1 and issues[0].provider.provider == "review.visibility" and issues[0].reason.contains("disease_icons"))
	t.write(controller.mods.root.path_join("Mods/Visibility/vitals.json"),policy(true,false))
	controller.mods.rescan()
	controller.check_content()

static func dock(t, phase: String, expected: Dictionary) -> void:
	var ui: Control = t.shell.vitals_view
	var composition: Node = t.host.controller.providers.view_composition
	var hud: Control = t.shell.gameplay_hud
	for style in ["labeled","minimal"]:
		composition.select("hud_style",style)
		# Composition invalidates the old packet until the HUD presents again.
		for i in 4: await t.host.get_tree().process_frame
		var context: String = phase+" "+style
		if not hud.canvas.model.has("effect_total"):
			t.check(context+" presented packet",true,false)
			return
		t.check(context+" exact slots",true,ui._order.size()==expected.size() and expected.has_all(ui._order))
		t.check(context+" detail access",phase!="hidden",ui.has_disclosed_effects())
		t.check(context+" no extra count",expected.size(),hud.canvas.model.effect_total)
		t.check(context+" no diagnosis leak",false,str(ui._model.effects).to_lower().contains("nux"))
		if style=="minimal":
			t.check(context+" passive",true,ui.minimal and hud.canvas.model.effects.size()==expected.size())
		else:
			t.check(context+" buttons",true,not ui.minimal and ui._effects.get_child_count()==expected.size() and ui._model.overflow==0)
		for i in ui._order.size():
			var id: String = ui._order[i]
			if not expected.has(id): continue
			var light: bool = expected[id]=="Light"
			var slot: Dictionary = ui.passive_effects[i]
			t.check(context+" identity "+id,[id,expected[id],light],[slot.id,slot.label,slot.texture!=null])
			if light:
				t.check(context+" cell zero",true,slot.texture is AtlasTexture and slot.texture.region==Rect2(0,0,16,16))
				if slot.texture is AtlasTexture and DisplayServer.get_name()!="headless":
					t.check(context+" transparent corner",0.0,slot.texture.atlas.get_image().get_pixel(0,0).a)
			if style=="labeled" and i<ui._effects.get_child_count():
				var b: Button = ui._effects.get_child(i)
				t.check(context+" art and tooltip "+id,true,b.tooltip_text==expected[id] and b.icon==slot.texture and b.text.contains("◆")!=light)
		if phase in ["mixed","poison"]: await t.shot(phase+"-"+style)

static func item_art(t) -> void:
	var gear := preload("res://tests/effect_gear.gd")
	var c: RefCounted = t.core
	var scope: String = c.snapshot().session
	var actor: String = c.player_actor
	var ui: Control = t.shell.vitals_view
	var ring: String = await gear.equip(t)
	if ring.is_empty(): return
	ui.refresh()
	t.check("identified held power details only",true,not gear.active(c,ring).is_empty() and ui.has_disclosed_effects() and ui._order.is_empty())
	var wand: String = await gear.grant(t,"dfu-item-140","regular-014",false)
	if wand.is_empty(): return
	var inv: RefCounted = t.shell.inventory_view
	await t.press(KEY_B)
	if not inv.active(): t.check("inventory opens",true,false); return
	inv.category = "misc"
	inv.set_mode("use")
	await t.frames(3)
	var record: Dictionary = c.items._possessions[wand]
	var before: int = record.condition
	var result: Dictionary = inv.activate(inv._capture(record,inv.context))
	t.check("identified wand automatic",true,result.ok and result.get("automatic",false))
	if not result.ok: return
	for i in 120:
		await t.frames(1)
		if not c.casting.casting(actor) and not c.casting.readied(actor): break
	t.check("Used spends exactly once",before-10,c.items._possessions[wand].condition)
	var rows: Array = c.timed_effects._states[actor].values().filter(func(r): return r.effect=="light")
	t.check("one real wand Light",1,rows.size())
	if rows.size()!=1: return
	var key: String = rows[0].origin.bundle
	var saved: Dictionary = c.timed_effects.persistence.capture_state()
	t.check("Used and held provenance validates",true,c.timed_effects.persistence.save_validate(saved).ok)
	saved.states[actor][rows[0].id].origin.used = "invalid unit"
	t.check("reject malformed Used identity",false,c.timed_effects.persistence.save_validate(saved).ok)
	# Exercise the merge and retirement boundary on a detached copy of the cast.
	var shares := preload("res://scripts/magic/lifetime_shares.gd")
	var merged: Dictionary = rows[0].duplicate(true)
	var learned := {"cast":"second","power":{"level":2},"selection":{"spell":merged.spell,"source":{"kind":"learned"}}}
	shares.add(merged,learned,merged.source,merged.expires_ms+1000,merged.expires_fraction,merged.order+1)
	t.check("Used link belongs only to its live share",true,not merged.origin.has("used") and not merged.portions[0].used.is_empty())
	t.check("first expiry releases Used link",true,shares.remove(merged,[],rows[0].expires_ms,rows[0].expires_fraction) and merged.portions.size()==1 and merged.portions[0].used=="")
	var hold: int = c.gates.acquire("controlled-status-observation",scope,["simulation"])
	for style in ["minimal","labeled"]:
		t.host.controller.providers.view_composition.select("hud_style",style)
		for i in 4: await t.host.get_tree().process_frame
		t.check("Used slot only "+style,[key],ui._order)
		if ui._order != [key]: break
		var texture: Texture2D = ui.passive_effects[0].texture
		t.check("classic Light 004 cell 2 "+style,true,texture is AtlasTexture and texture.region==Rect2(32,0,16,16) and ui._effects.get_child(0).icon == texture and ui._effects.get_child(0).text=="Light")
		await t.shot("wand-"+style)
	# Change only the test knowledge fact and publish an inventory revision.
	var unit: Dictionary = c.items._possessions[wand]
	for known in [false,true]:
		unit.state.knowledge.identity = known
		c.items._serial += 1
		ui.refresh()
		var cell := Rect2(32 if known else 16,0,16,16)
		t.check("item knowledge invalidates art "+str(known),true,ui._order==[key] and ui.passive_effects[0].texture is AtlasTexture and ui.passive_effects[0].texture.region==cell and ui._effects.get_child(0).icon==ui.passive_effects[0].texture and ui._effects.get_child(0).tooltip_text==("Light" if known else "Magical effect"))
	c.gates.release(hold,"controlled-status-observation")

static func expose(t, profile: String, expected := "applied") -> bool:
	var owner: RefCounted = t.core.conditions
	var effect := "inflict-"+profile
	var read: Dictionary = owner.model(effect)
	t.check("stock exposure "+profile,true,read.ok and owner.capture_ready() and read.value.candidates.front().profile == profile)
	if not read.ok or not owner.capture_ready(): return false
	var actor: String = t.core.player_actor
	var op := "status-"+profile+("-"+expected if expected != "applied" else "")
	# Like save_cost_cases.infect, supply the accepted source. Start at
	# selection so actual level, susceptibility and onset rules all run.
	var source := {"kind":"spell","caster":actor,"spell":"starter-"+effect,"cast":op,"effect":effect}
	owner._application = {"actor":actor,"operation":op,"source":source,"phase":"select","model":read.value}
	owner._busy = true
	var result: Dictionary = owner._apply()
	owner._busy = false
	t.observations[profile if expected=="applied" else op] = result
	var released: bool = result.ok and owner.release(op).ok
	t.check("selection "+op,[expected,expected=="applied",true],[result.get("kind"),result.get("accepted"),released])
	return released and result.kind == expected

static func advance(t, target: int, on_failure := Callable()) -> bool:
	var calendar: RefCounted = t.core.calendar
	var clock := preload("res://tests/magic_conditions_cases.gd").CourseClock.new()
	clock.request = {"session":t.core.gates.session,"owner":"condition-course","operation":"status-"+str(target),"reason":"condition-course","duration_ms":target-int(calendar.query().timestamp)}
	calendar._activities["condition-course"] = weakref(clock)
	var outcome: Dictionary = calendar.activity(clock,clock.request)
	for i in 200:
		if not outcome.ok and calendar.pending() and on_failure.is_valid():
			on_failure.call(outcome)
			on_failure = Callable()
			outcome = calendar.scheduler.recover(clock,calendar.scheduler.ticket())
		if not outcome.ok or not calendar.pending(): break
		outcome = calendar.continue_pending(clock,calendar.scheduler.ticket())
	if outcome.ok and not calendar.pending(): outcome = calendar.release_activity(clock,clock.request)
	calendar._activities.erase("condition-course")
	var reached: bool = outcome.ok and int(calendar.query().timestamp) == target
	t.check("settled calendar "+str(target),true,reached)
	if not reached: t.observations.calendar_failure = outcome
	return reached

static func inspect(t, expected: String, label: String) -> void:
	var before: Array = [t.facts(),t.core.conditions.persistence.capture_state(),t.core.randomness.snapshot()]
	await t.press(KEY_H)
	await t.messages(label,expected,KEY_H,label)
	if not t.shell.windows.top().is_empty(): return
	await t.press(KEY_N)
	var sheet: Control = t.shell.character_view
	t.check("sheet opens "+label,true,sheet.active() and sheet.buttons.has("health"))
	if not sheet.active() or not sheet.buttons.has("health"): return
	sheet.buttons.health.grab_focus()
	await t.press(KEY_ENTER)
	t.check("sheet Health popup "+label,true,is_instance_valid(sheet._scroll))
	if is_instance_valid(sheet._scroll):
		t.check("sheet Health only "+label,expected,sheet._scroll.get_child(0).get_child(0).text)
		await t.shot(label+"-sheet")
		await t.press(KEY_ESCAPE)
		t.check("Health returns to sheet",true,sheet.active() and not t.shell.status_view.active())
	await t.press(KEY_ESCAPE)
	t.check("read-only "+label,before,[t.facts(),t.core.conditions.persistence.capture_state(),t.core.randomness.snapshot()])

static func run(t, hold: int) -> void:
	var c: RefCounted = t.core
	var policy_reader := preload("res://scripts/data/vitals_policy.gd")
	var view_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/vitals.json")).entries[0].value
	for fields in [{},{"disease_icons":false},{"poison_icons":true},{"blink":true,"poison_icons":false,"disease_icons":true}]:
		t.check("supported Vitals flags "+str(fields),"",policy_reader.validate(view_policy.merged(fields)))
	for fields in [{"disease_icons":0},{"poison_icons":null},{"disease_icons":"true"},{"poison_icons":1},{"unknown":true}]:
		t.check("invalid Vitals flags "+str(fields),false,policy_reader.validate(view_policy.merged(fields)).is_empty())
	var rules := preload("res://scripts/data/timed_effect_rules.gd").new()
	var light: Dictionary = c.magic.definitions.query("magic.timed","profiles","light").record.value
	t.check("Light omits opt-in",false,light.value.has("spell_icon"))
	for value in [true,false,1,"true",null]:
		light.value["spell_icon"] = value
		t.check("strict timed art flag "+str(value),value is bool,rules.validate_record("light",light).is_empty())
	var actor: String = c.player_actor
	var scope: String = c.snapshot().session
	var expected := {}
	if t.stage.begins_with("icons-"):
		var view: Dictionary = c.actors.definitions.query("actor.baseline","vitals","player").record
		var winner := "@loose" if t.stage=="icons-loose" else "review.visibility"
		t.check("both fields from winner",[winner,winner],[view.fields.disease_icons.provider,view.fields.poison_icons.provider])
		t.check("locked during play",true,t.host.controller.mods.locked and not t.host.controller.mods.rescan().ok)
	var progression: Dictionary = c.actors._actors[actor].record.progression
	progression.actual_level = 2
	progression.earned_target = 2
	t.check("eligible created player",2,c.actors.magic_context(scope,actor,[]).level)
	t.check("independent RSC 103",preload("res://tests/disease_profile_cases.gd").STATUS[103][2],TEXT.sha256_text())
	if not expose(t,ROT): return
	var row: Dictionary = c.conditions._states[actor].values().front()
	var day := (int(c.calendar.query().timestamp)/DAY+1)*DAY
	t.check("incubation",["waiting","hidden",day],[row.state,row.knowledge,row.next_ms])
	await dock(t,"hidden",expected)
	await inspect(t,"You are healthy.","hidden")
	c.gates.release(hold,"controlled-status-observation")
	if not advance(t,day): return
	hold = c.gates.acquire("controlled-status-observation",scope,["simulation"])
	row = c.conditions._states[actor][row.id]
	t.check("first eligible day",["active","identified",1],[row.state,row.knowledge,row.sequence])
	t.check("generic disease notice",true,t.shell.gameplay_hud.notices.rows().has("You feel somewhat bad."))
	if t.stage=="icons-package": expected["condition/"+row.id] = "Stomach Rot"
	await dock(t,"identified",expected)
	await inspect(t,TEXT,"identified")
	c.gates.release(hold,"controlled-status-observation")
	var grant: Dictionary = c.magic.learn(c.provider,scope,{"spell":"starter-light","source":"status-course","protected":false})
	t.check("learn Light",true,grant.ok)
	if grant.ok and await t.cast_light(2):
		hold = c.gates.acquire("controlled-status-observation",scope,["simulation"])
		await inspect(t,TEXT,"mixed")
		await t.press(KEY_I)
		t.check("separate mixed details",true,t.shell.windows.top().get("window") == "vitals_details" and t.shell.vitals_view._details.get_child_count() >= 8)
		await t.shot("mixed-details")
		await t.press(KEY_ESCAPE)
		await t.shot("mixed-return")
		expected[c.timed_effects._states[actor].values()[0].origin.bundle] = "Light"
		await dock(t,"mixed",expected)
		if t.stage=="illness" and await t.open_labeled_details(true):
			await t.press(KEY_ESCAPE)
			t.restore_game_cursor()
		c.gates.release(hold,"controlled-status-observation")
	if expose(t,"poison-nux-vomica"):
		var poison: Dictionary = c.conditions._states[actor].values().back()
		var due := int(poison.next_ms)+int(poison.next_fraction > 0)
		hold = c.gates.acquire("controlled-status-observation",scope,["simulation"])
		await dock(t,"waiting",expected)
		c.gates.release(hold,"controlled-status-observation")
		if advance(t,due):
			t.check("partial poison knowledge","symptomatic",c.conditions._states[actor][poison.id].knowledge)
			hold = c.gates.acquire("controlled-status-observation",scope,["simulation"])
			if not c.timed_effects._states.has(actor):
				for key in expected.keys():
					if expected[key]=="Light": expected.erase(key)
			if t.stage=="icons-loose": expected["condition/"+poison.id] = "Poison symptoms"
			await dock(t,"poison",expected)
			await inspect(t,TEXT+"\n\nPoison symptoms: You feel unwell. Treatment may be needed.","poison")
			c.gates.release(hold,"controlled-status-observation")
	await t.return_title()

extends "res://tests/magic_counter_cases.gd"
## Seven PH effects. Ordinary frontend, engine clock, spell delivery and CHAR;
## isolated setup uses the inherited provider for explicit resource preparation.
const SPELLS := {
	"starter-climbing":["climbing","alteration"],
	"classic-spell-036":["jumping","alteration"],
	"classic-spell-042":["shadow-normal","illusion"],
	"starter-shadow-true":["shadow-true","illusion"],
	"classic-spell-045":["comprehend-languages","mysticism"],
	"classic-spell-037":["spell-resistance","thaumaturgy"],
	"classic-spell-051":["disintegrate","destruction"]}
var actor := ""
var scope := ""

func result() -> Dictionary:
	var report := super.result()
	report.fixture = "magic-utility-v1"
	return report

func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h)
	host.set_physics_process(false)
	if stage == "seven-approach":
		core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
			var material := PackedByteArray(); material.resize(32); material[0] = 109
			return preload("res://scripts/rule/seed_derivation.gd").validate_material(material)
	if stage not in ["seven-book","seven-approach"]: install_seven()
	host.controller.select_folder(input.classic_source)
	check("validated current providers",stage != "seven-invalid",host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.publication_failure = host.controller.prepared_content
		if stage=="seven-invalid":
			check("duplicate interception stage rejects entire candidate",true,str(observations.publication_failure).contains("Finite reflection limit and explicit stage order required"))
			check("failed candidate cannot start gameplay",false,core.snapshot().ready)
		return result()
	host.controller.continue_to_menu("save" if stage in ["seven-save","seven-reader","seven-defense","seven-corpse"] else "run")
	host.render(); shell.synchronize_startup()
	if stage != "seven-approach":
		core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(started)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage in ["seven-reader","seven-corpse"]:
		await read_seven()
	else:
		start_scenario("survey-1" if stage == "seven-approach" else "")
		await wait_entry(); await frames(3)
		check("ordinary PH entry",true,core.snapshot().ready)
		if not core.snapshot().ready:
			observations.failure = [core.snapshot(),shell.message]
			return result()
		actor = core.player_actor; scope = core.snapshot().session
		hold = core.gates.acquire("casting-test",scope,["simulation"])
		if stage == "seven-book": await book()
		elif stage == "seven-approach": await approach()
		else: await exercise()
	if hold != 0: core.gates.release(hold,"casting-test"); hold = 0
	if core.snapshot().ready or core.snapshot().status == "dead": await return_title()
	return result()

func practice(skill: String) -> int:
	return int(core.actors.projection(scope,actor).record.progression.practice[skill])

func measure_book(view: Control) -> void:
	# Bounded fixture-only samples. The full stock book remains live and ordered.
	var rebuild := []; var descriptions := []
	var entries: Array = view.model.entries
	var selections := []
	for row: Dictionary in entries:
		var read: Dictionary = core.magic.capture(scope,actor,row.id)
		if not read.ok: check("capture for book sample",true,false); return
		selections.append(read.intent.settings)
	var builds: int = host.controller.providers.magic_data.builds
	for sample in 7:
		var start := Time.get_ticks_usec()
		view.rebuild_rows()
		rebuild.append(Time.get_ticks_usec()-start)
		start = Time.get_ticks_usec()
		for spell: Dictionary in selections:
			for entry: Dictionary in spell.effects:
				preload("res://scripts/ui/spellbook_text.gd").describe(core.magic.definitions,"en",entry,spell.target)
		descriptions.append(Time.get_ticks_usec()-start)
	check("book samples preserve published index",builds,host.controller.providers.magic_data.builds)
	observations.book_samples = {"entries":entries.size(),"rebuild_us":rebuild,"description_batch_us":descriptions}

func warning_checks() -> void:
	var timed: RefCounted = core.timed_effects
	var records := {}
	for id: String in ["detect-enemy","detect-treasure","regenerate-health","regenerate-fatigue","resist-fire","shadow-normal","shadow-true","paralysis"]:
		var read: Dictionary = timed.model(id)
		check("fixture uses active model "+id,true,read.ok)
		if not read.ok: return
		records[id] = {"model":read.value,"power":30,"order":records.size(),"id":id,"expires_ms":1000,"expires_fraction":0}
	for id: String in ["detect-treasure","regenerate-fatigue","shadow-normal"]: records[id].expires_ms = 2000
	var later: Dictionary = records["resist-fire"].duplicate(true)
	later.id = "other"; later.power = 20; later.expires_ms = 2000; records.other = later
	var warnings: Dictionary = timed.warning_losses(records,records.keys(),true)
	check("later treasure cannot replace enemy detection","expires",warnings.get("detect-enemy"))
	check("later fatigue cannot replace health regeneration","expires",warnings.get("regenerate-health"))
	check("later weak ward leaves a partial loss","weakens",warnings.get("resist-fire"))
	check("later Normal cannot cover True","weakens",warnings.get("shadow-true"))
	check("suppressed paralysis is quiet",false,warnings.has("paralysis"))
	later.power = 100; records["detect-treasure"].model = records["detect-enemy"].model
	warnings = timed.warning_losses(records,records.keys(),false)
	check("capped remaining strength and equivalent detection cover the loss",false,warnings.has("resist-fire") or warnings.has("detect-enemy"))
	warnings = timed.warning_losses(records,["resist-fire","detect-enemy"],false)
	check("suppressed replacements cannot hide real loss",true,warnings.has_all(["resist-fire","detect-enemy"]))
	var ward: Dictionary = timed.model("spell-reflection").value
	var narrow := ward.duplicate(true)
	narrow.counter["effects"] = ["paralysis"]
	narrow.counter["sources"] = ["spell"]
	var pair := {"first":{"id":"first","model":ward,"power":50,"expires_ms":1000,"expires_fraction":0},
		"last":{"id":"last","model":narrow,"power":50,"expires_ms":2000,"expires_fraction":0}}
	check("narrow ward leaves a loss",true,timed.warning_losses(pair,pair.keys(),false).has("first"))
	pair.first.model = narrow; pair.last.model = ward
	check("later broad coverage suffices",false,timed.warning_losses(pair,pair.keys(),false).has("first"))
	pair.last.expires_ms = 1000
	check("simultaneous loss warns both",true,timed.warning_losses(pair,pair.keys(),false).has_all(pair.keys()))
	var queue := preload("res://scripts/ui/hud_notices.gd").new()
	queue.bind(scope,shell.gameplay_hud.profile.notices)
	for line: String in ["Spell effect failed.","No effect.","No effect."]:
		queue.submit(scope,{"key":"magic.ready","context":"same","text":line},float(queue.rows().size())/10.0)
	check("only equal displayed substitutions merge",["Spell effect failed.","No effect. x2"],queue.rows())
	queue.retire(scope)

func presentation_checks() -> void:
	var copy = preload("res://scripts/ui/spellbook_text.gd")
	var data: RefCounted = core.magic.definitions
	var fixed := {"base_min":1,"base_max":1,"plus_min":0,"plus_max":0,"per_level":2}
	check("fixed singular and no zero increase","1 point",copy.magnitude(data,"en",fixed))
	fixed.plus_min = 2; fixed.plus_max = 10
	check("divisor survives compact wording","1 point, plus 2 to 10\nfor every 2 levels of the caster",copy.magnitude(data,"en",fixed))
	var descriptions := {}
	for id: String in ["starter-heal-fatigue","starter-heal-strength","starter-resist-fire","starter-soul-trap"]:
		var source: Dictionary = core.magic.definition(id)
		check("published source "+id,true,source.ok)
		if not source.ok: return
		descriptions[id] = copy.describe(data,"en",source.spell.effects[0],source.spell.target).description
	observations.spot_checks = descriptions
	check("fixed fatigue recovery is explained",true,descriptions["starter-heal-fatigue"].contains("Restores 4 points"))
	check("repair is not a permanent increase",true,descriptions["starter-heal-strength"].contains("Restores lost Strength"))
	check("cancellation percent on both terms",true,descriptions["starter-resist-fire"].contains("25% + 5% per level"))
	check("Soul Trap explains lethal timing",true,descriptions["starter-soul-trap"].contains("When it would die"))
	var unknown: Dictionary = copy.heading(data,"en",{"effect":"not-a-defined-effect"})
	check("missing content keeps raw ID out of view","Effect unavailable",unknown.label)

func hud_costs(label: String) -> void:
	if not host.fixture.inputs.get("hud_costs",false): return
	var ui: Control = shell.vitals_view
	ui.refresh()
	effect_costs(label)
	var art: Dictionary = ui.spellbook_art.measurements
	for changed in [false,true]:
		var before := [art.requests,art.textures,art.baseline_decodes,ui.effect_rebuilds]
		var sample := cost_start()
		var peak := 0
		var key := label+("-changed16" if changed else "-steady128")
		for i in (16 if changed else 128):
			# Invalidate the fixture's snapshot to force full disclosure and
			# control updates. Current slot textures should survive every pass.
			if changed:
				ui._effects_revision = -2
				ui._model.effects.groups = []
			var start := Time.get_ticks_usec()
			ui.refresh()
			peak = maxi(peak,Time.get_ticks_usec()-start)
		cost_end(key,sample)
		var row: Dictionary = observations.effect_cost[key]
		row.merge({"peak_us":peak,"groups":ui._order.size(),"slots":ui.passive_effects.size(),
			"requests":art.requests-before[0],"textures":art.textures-before[1],
			"decodes":art.baseline_decodes-before[2],"rebuilds":ui.effect_rebuilds-before[3]})
		check(key+" stable art and controls",[0,0,0,0],[row.requests,row.textures,row.decodes,row.rebuilds])

func active_checks() -> void:
	var hud: Control = shell.gameplay_hud
	var vital: Dictionary = core.actors.vital_projection(scope,actor)
	check("regeneration begins at full health",true,set_pool(actor,"health",int(vital.maximum.health)).ok)
	if not await cast_checked("starter-regeneration"):
		observations.regeneration_release = [core.casting.last_result,core.casting._work.get("phase"),core.timed_effects._application.get("result"),core.health_effects._pending.values().map(func(p): return p.get("current",{}).get("phase"))]
		return
	check("start popup despite zero healing",true,"You are regenerating." in hud.notices.rows())
	var before: int = hud.submitted
	if not await cast_checked("starter-regeneration"): return
	check("periodic extension has no new start",before,hud.submitted)
	if not await cast_checked("starter-detect-enemy"): return
	var first: Dictionary = effect_rows("detect-enemy")[0]
	var unit: int = first.model.timing_profile.unit_ms
	# Cross one real shared boundary before adding a different category.
	var until := int(first.expires_ms)-unit
	var later := false
	for i in 120:
		var now: int = core.calendar.query().timestamp
		if now >= until: break
		if not later and now >= until-unit:
			later = true
			if not await cast_checked("starter-detect-treasure"): return
		var step := tick(500)
		if not step.ok: observations.warning_step = step; check("warning clock",true,false); return
	var view: Dictionary = core.timed_effects.disclosed_effects(scope,actor)
	var enemy: Array = view.groups.filter(func(g): return g.id == first.origin.bundle)
	check("active Treasure leaves Enemy expiry warning",true,later and enemy.size() == 1 and enemy[0].components[0].warning and enemy[0].components[0].lifetime == "expires in 1 round")
	if DisplayServer.get_name() != "headless":
		await frames(2); await shot("staggered-warning")
	for id in ["starter-free-action","starter-light","starter-water-walking","starter-water-breathing","starter-shield","starter-detect-magic","starter-spell-absorption","starter-spell-reflection"]:
		if shell.vitals_view._order.size() > shell.vitals_view.capacity: break
		if not await cast_checked(id): return
		await frames(2)
	var ui: Control = shell.vitals_view
	check("full list exceeds compact capacity",true,ui._order.size()>ui.capacity and ui.passive_effects.size()==ui.capacity)
	hud_costs("overflow")
	await shot("active-overflow")
	var facts := current_timed_facts()
	await press(KEY_H); shell.deliver_input(); await frames(3)
	check("overflow H reaches summary",["status-info",1],[shell.windows.top().get("window"),shell.status_view.stage])
	if not shell.status_view.active(): return
	await press(KEY_H)
	check("ordinary magic still healthy",[2,"You are healthy."],[shell.status_view.stage,shell.status_view._scroll.get_child(0).text])
	await press(KEY_ESCAPE)
	await press(KEY_I); shell.deliver_input(); await frames(3)
	check("I reaches full list","vitals_details",shell.windows.top().get("window"))
	check("details visible and focused",true,shell.vitals_view._details_scroll.is_visible_in_tree() and host.get_viewport().gui_get_focus_owner()!=null)
	await shot("active-details")
	var scroll: ScrollContainer = ui._details_scroll
	for i in 22:
		var wheel := InputEventMouseButton.new()
		wheel.position = scroll.get_global_rect().get_center()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN; wheel.pressed = true
		host.get_viewport().push_input(wheel,true)
	await frames(3)
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	check("overflow reaches final row",true,scroll.scroll_vertical > 0 and bar.value >= bar.max_value-bar.page-1)
	await shot("active-tail")
	await press(KEY_ESCAPE); shell.deliver_input(); await frames(3)
	check("Escape returns",true,shell.windows.top().is_empty())
	check("inspection is inert",facts,current_timed_facts())
	var baseline: Dictionary = host.controller.controls.effective()
	var remap := baseline.duplicate(true)
	remap.actions.status.keyboard[0] = {"kind":"key","code":KEY_P}
	remap.actions.status.controller[0] = {"kind":"button","code":JOY_BUTTON_LEFT_STICK}
	remap.actions.vitals.keyboard[0] = {"kind":"key","code":KEY_U}
	remap.actions.vitals.controller[0] = {"kind":"button","code":JOY_BUTTON_RIGHT_STICK}
	check("remap effect inspection",true,shell.action_input.configure(remap))
	await press(KEY_H); shell.deliver_input()
	check("old binding stays idle",true,shell.windows.top().is_empty())
	await press(KEY_P); shell.deliver_input()
	check("mapped Status reaches summary",1,shell.status_view.stage)
	await press(KEY_P); await press(KEY_ESCAPE)
	await press(KEY_U); shell.deliver_input()
	check("mapped Vitals reaches details","vitals_details",shell.windows.top().get("window"))
	await frames(2)
	select_control("Status"); await frames(3)
	check("ordinary status still reachable","status-info",shell.windows.top().get("window"))
	for step in 2:
		if not shell.status_view.active(): break
		await press(KEY_ESCAPE); shell.deliver_input(); await frames(2)
	check("ordinary status returns to play",true,shell.windows.top().is_empty())
	var prior: int = shell.action_input.selected_controller
	shell.action_input.connection_changed(42,true)
	check("select connected test controller",true,shell.action_input.select_controller(42))
	for down: bool in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = 42; event.button_index = JOY_BUTTON_LEFT_STICK; event.pressed = down
		host.get_viewport().push_input(event)
		await frames(2); shell.deliver_input()
	check("selected pad reaches summary",1,shell.status_view.stage)
	await press(KEY_P); await press(KEY_ESCAPE)
	for down: bool in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = 42; event.button_index = JOY_BUTTON_RIGHT_STICK; event.pressed = down
		host.get_viewport().push_input(event)
		await frames(2); shell.deliver_input()
	check("selected pad reaches details","vitals_details",shell.windows.top().get("window"))
	shell.action_input.select_controller(prior)
	shell.action_input.connection_changed(42,false)
	if shell.windows.top().get("window") == "vitals_details":
		await press(KEY_ESCAPE); shell.deliver_input()
	shell.action_input.configure(baseline)
	for step in 16:
		if effect_rows("detect-enemy").is_empty(): break
		if not tick(500).ok: break
	await frames(3)
	check("expired icon releases while later magic remains",true,effect_rows("detect-enemy").is_empty() and first.origin.bundle not in ui._order and not ui._order.is_empty())
	await frames(3); await shot("after-expiry")

func classic_cell(texture: Texture2D, index: int) -> bool:
	var cell := Rect2i((index%20)*16,(index/20)*16,16,16)
	if not texture is AtlasTexture or texture.region != Rect2(cell): return false
	if DisplayServer.get_name()=="headless": return true
	var raw := FileAccess.get_file_as_bytes(host.fixture.classic_source.path_join("ICON00I0.IMG"))
	var palette := FileAccess.get_file_as_bytes(host.fixture.classic_source.path_join("ART_PAL.COL"))
	var bitmap: Image = texture.atlas.get_image()
	if raw.size()!=320*64 or palette.size()!=776 or bitmap.get_size()!=Vector2i(320,64): return false
	for y in 16:
		for x in 16:
			var at := cell.position+Vector2i(x,y)
			var value := raw[at.y*320+at.x]
			var rgb := 8+value*3
			var color := bitmap.get_pixelv(at)
			if value==0:
				if color.a!=0: return false
			elif color!=Color8(palette[rgb],palette[rgb+1],palette[rgb+2]): return false
	return true

func mixed_art() -> void:
	# Controlled bundle over two real released components. Change only
	# presentation policy / grouping, restoring owner inputs before play.
	var timed: RefCounted = core.timed_effects
	var first: Dictionary = effect_rows("climbing")[0]
	var next: Dictionary = effect_rows("shadow-normal")[0]
	var actual: String = next.origin.bundle
	var policy: Dictionary = timed._definition_art.duplicate()
	var group := func():
		return timed.disclosed_effects(scope,actor).groups.filter(func(g): return g.id==first.origin.bundle)[0]
	timed._definition_art.climbing = false
	check("explicit false uses the generic spell symbol","spellbook:1",group.call().icon)
	next.origin.bundle = first.origin.bundle
	check("later eligible component replaces default","spellbook:15",group.call().icon)
	timed._definition_art["shadow-normal"] = false
	check("no eligible art remains generic","spellbook:1",group.call().icon)
	timed._definition_art.erase("shadow-normal")
	check("omission enables art","spellbook:15",group.call().icon)
	next.origin.bundle = actual
	timed._definition_art = policy
	# Force ID collisions. Neither non-spell source owns the matching spell art.
	for kind in ["potion","item-event"]:
		first.origin.kind = kind
		check(kind+" collision stays generic","",group.call().icon)
	first.origin.kind = "spell"
	first.caster = "other"
	check("unknown caster stays generic","spellbook:1",group.call().icon)
	first.caster = actor
	var captured: Dictionary = timed.persistence.capture_state()
	var legacy: Dictionary = captured.states[actor][first.id]
	check("art policy outside active SAVE",false,legacy.model.has("spell_icon"))
	legacy.model["spell_icon"] = false
	legacy.signature = timed.Hash.digest(legacy.model)
	check("earlier signed v5 art flags remain compatible",true,timed.persistence.save_validate(captured).ok)
	legacy.model.warning_units += 1
	legacy.signature = timed.Hash.digest(legacy.model)
	check("gameplay mismatch still fails",false,timed.persistence.save_validate(captured).ok)

func book() -> void:
	presentation_checks()
	warning_checks()
	observations.book = {}
	shell.focus_changed(true)
	for id: String in SPELLS:
		var effect: String = SPELLS[id][0]
		var school: String = SPELLS[id][1]
		refill()
		var intent := selection(actor,id)
		check("learned stable spell "+id,true,not intent.is_empty())
		if intent.is_empty(): return
		var quote: Dictionary = core.casting.selection_quote(intent)
		# Controlled expert projection for expensive classic recipes. Keep
		# authored prices, school practice and real payment.
		if quote.ok and quote.cost > mana():
			core.actors._actors[actor].derived.skills[school].live = 110
			observations.book[id+"-skill"] = 110
			quote = core.casting.selection_quote(intent)
		check("affordable "+id,true,quote.ok and quote.cost <= mana())
		if not quote.ok or quote.cost > mana(): observations.failure = quote; return
		var before := mana(); var uses := practice(school)
		var cues: Dictionary = host.controller.providers.spellbook_art.submissions
		var initial := cues.duplicate()
		await press(KEY_F); shell.deliver_input(); await frames(2)
		var view: Control = shell.spellbook_view
		check("Cast Spell opens the book "+id,true,view.active())
		if not view.active(): observations.failure = [shell.message,core.gates.snapshot()]; return
		if not observations.has("book_samples"):
			check("opening inspects first learned row without casting",view.model.entries[0].id,view.intent.get("entry"))
			measure_book(view)
		view.highlight(intent.entry); await frames(2)
		if id=="classic-spell-036":
			check("SPELLS.STD record 36 and book cell 1",true,int(intent.settings.provenance.raw.icon)==1 and classic_cell(view._icons.icon.texture,1))
			await shot("book-jumping")
		check("one book opening cue "+id,initial.open+1,cues.open)
		check("resolved mapping "+id,effect,view.intent.settings.effects[0].effect)
		check("target "+id,"projectile" if effect == "disintegrate" else "self",view.intent.settings.target)
		if effect in ["comprehend-languages","shadow-normal"]: await shot("book-"+effect)
		await pointer(view._effect_buttons[0].get_global_rect().get_center()); await frames(2)
		check("effect description "+id,true,view.modal())
		if not view.modal(): return
		var description: String = view._popup.get_meta("text")
		observations.book[id] = {"description":description,"cost":quote.cost,"name":intent.settings.name}
		check("complete localized text "+id,true,description.contains("Chance:") and description.contains("\n\"") and description.ends_with("\"") and not description.contains("\n\n") and not description.contains("{"))
		check("description inside viewport "+id,true,host.get_viewport_rect().grow(1).encloses(view._popup.get_global_rect()))
		var scroll: ScrollContainer = view._popup.get_meta("scroll")
		check("stock text fits without scrolling "+id,true,scroll.get_v_scroll_bar().max_value <= scroll.get_v_scroll_bar().page)
		await shot("description-"+effect)
		while Time.get_ticks_usec() <= view._dismiss_after: await frames(1)
		await pointer(view._popup.get_global_rect().get_center())
		check("dismiss restores selection "+id,true,not view.modal() and view.intent.entry == intent.entry)
		if view.modal():
			observations.click_failure = [str(host.get_viewport().gui_get_hovered_control()),str(view._popup.get_global_rect()),Time.get_ticks_usec()-view._dismiss_after]
			view.back()
			return
		check("inspection does not turn a page "+id,[initial.close,initial.edit],[cues.close,cues.edit])
		view.activate("ready"); await frames(2)
		check("one closing page cue "+id,initial.close+1,cues.close)
		if effect == "disintegrate":
			check("ranged Ready waits for fresh activation",true,not core.casting.casting(actor) and mana() == before)
			check("manual selection shows fire prompt",true,"Press button to fire spell." in shell.gameplay_hud.notices.rows())
			await shot("ready-to-fire")
			check("fresh target activation",true,attempt_cast(actor).ok)
		check("unpaid windup "+id,true,core.casting.casting(actor) and mana() == before)
		if not core.casting.casting(actor): observations.failure = [shell.message,core.casting.ready_context(scope,actor)]; return
		check("before release "+id,true,tick(120).ok and mana() == before)
		await frames(2)
		if DisplayServer.get_name() != "headless": check("casting hands "+id,3,shell.first_person_visuals.casting_hands.sampled_frame)
		var paid := tick(80)
		check("paid release "+id,true,paid.ok)
		if not paid.ok: observations.failure = paid; return
		check("no stale aim after release "+id,false,"Press button to fire spell." in shell.gameplay_hud.notices.rows())
		check("one payment "+id,before-int(quote.cost),mana())
		check("one school practice "+id,uses+1,practice(school))
		check("recovery "+id,true,tick(80).ok)
		if effect != "disintegrate":
			if effect == "climbing": hud_costs("one")
			check("one live contribution "+id,1,effect_rows(effect).size())
			if effect_rows(effect).size() != 1: observations.failure = resolutions; return
			if effect=="shadow-normal": mixed_art()
			if effect=="jumping":
				var ui: Control = shell.vitals_view
				for style in ["labeled","minimal"]:
					host.controller.providers.view_composition.select("hud_style",style)
					await frames(4)
					var index: int = ui._order.find(effect_rows(effect)[0].origin.bundle)
					check("unedited classic Jumping "+style,true,index>=0 and classic_cell(ui.passive_effects[index].texture,1) and ui._effects.get_child(index).icon==ui.passive_effects[index].texture and not ui._effects.get_child(index).text.contains("◆"))
					await shot("jumping-"+style)
				var hud: Control = shell.gameplay_hud
				var hidden: int = core.gates.acquire("spell-icon-check",scope,["hud"])
				for i in 3: await host.get_tree().process_frame
				check("hide with live effects",false,hud.is_visible_in_tree())
				core.gates.release(hidden,"spell-icon-check")
				for i in 3: await host.get_tree().process_frame
				var visible_slots: Array = hud.canvas.model.get("effects",[])
				check("reveal current spell textures",true,hud.is_visible_in_tree() and visible_slots.size()==2 and visible_slots.all(func(slot): return classic_cell(slot.texture,1)))
			if effect == "spell-resistance":
				await frames(3); await shot("active-six")
				var groups: Array = core.timed_effects.disclosed_effects(scope,actor).groups
				var started_us := Time.get_ticks_usec()
				for sample in 100: core.timed_effects.disclosed_effects(scope,actor)
				observations.book_samples["six_groups_100_us"] = Time.get_ticks_usec()-started_us
				check("timed sources visible",6,groups.size())
				check("active self icons",true,groups.all(func(group): return group.icon.begins_with("spellbook:") and shell.vitals_view._resolve_icon(group.icon).passive != null))
				var original: Variant = intent.settings.icon
				var choice := 17 if original != 17 else 18
				var stamp: int = core.timed_effects.disclosed_effects_revision(scope,actor)
				check("real icon edit after cast",true,core.magic.set_icon(intent,original,choice).ok)
				var disclosed: Dictionary = core.timed_effects.disclosed_effects(scope,actor)
				check("icon edit invalidates HUD and follows the correct spell",true,disclosed.revision != stamp and disclosed.groups.any(func(group): return group.label == intent.settings.name and group.icon == "spellbook:"+str(choice)))
				check("reset uses the definition again",true,core.magic.set_icon(intent,choice,null).ok)
	observations.resolutions = resolutions
	check("inadequate funds setup",true,set_pool(actor,"magicka",0).ok)
	var book_view: Control = shell.spellbook_view
	check("real poor caster opens book",true,shell.open_spellbook().ok)
	if book_view.active():
		book_view.highlight(selection(actor,"starter-climbing").entry)
		book_view.activate("ready")
		check("insufficient points line remains in book","You don't have the spell points.",book_view._notice.text)
		await frames(2); await shot("book-refused")
		book_view.close()
	check("unaffordable spell rejected",false,begin_spell("starter-climbing").ok)
	check("rejection cannot debit",0,mana())
	await active_checks()

func install_seven() -> void:
	install_timed()
	var root: String = host.controller.mods.root.path_join("Mods/Seven")
	var package := manifest("seven.fixture")
	package.dependencies = [{"id":"counter.fixture","version":"1.0.0"}]
	package.capabilities = ["data.magic-definitions-v1","data.magic-casting-v1","data.magic-health-v1","data.magic-timed-v1","data.magic-counter-v1","data.npc-archetypes-v1","data.npc-sensing-v1","data.m2-scenario-v1","data.magic-objects-v1"]
	package.content = []
	var extras := []
	for chance in [0,100]:
		extras.append(authored("seven-ward-"+str(chance),"self","magic",[counter_component("spell-resistance",chance)]))
		var death := {"effect":"disintegrate","variant":"disintegrate.default","settings":{"chance":{"base":chance,"plus":0,"per_level":1}}}
		extras.append(authored("seven-death-"+str(chance),"projectile","magic",[death]))
		if chance == 100: extras.append(authored("seven-immune","projectile","cold",[death]))
	extras.append(authored("seven-voice","self","magic",[counter_component("comprehend-languages",200,2)]))
	extras.append(authored("seven-mark","projectile","magic",[counter_component("soul-trap",100)]))
	extras.append(authored("seven-mixed","area-range","fire",[component("counter-hit",0),component("counter-hit",0)]))
	extras.append(authored("seven-overlap","self","magic",[duration_only("shadow-normal"),duration_only("shadow-true"),duration_only("chameleon-normal"),duration_only("invisibility-normal")]))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Counter/scenario.json"))).entries[0].value.magic.grants
	for spell: Dictionary in extras: grants.append({"spell":spell.id,"source":"seven-test","protected":false})
	add_content(package,root,"spells",Magic.DOMAIN,"catalog","add",extras)
	add_content(package,root,"grants","session.scenarios","catalog","patch",[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}])
	var cheap := []
	for pair in [["spell-resistance","thaumaturgy"],["comprehend-languages","mysticism"],["disintegrate","destruction"],["soul-trap","mysticism"]]:
		var fields := {"chance":{"offset":0,"a":0,"b":1}}
		if pair[0] != "disintegrate": fields["duration"] = {"offset":0,"a":1,"b":1}
		cheap.append({"id":pair[0],"value":{"value":{"school":pair[1],"components":fields,"fixed":0}}})
	add_content(package,root,"prices","magic.casting","profiles","patch",cheap)
	var hp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Counter/save-policy.json"))).entries[0].value.value
	hp.npcs["dungeon-orc-shaman"] = hp.npc_default.duplicate(true)
	hp.npcs["dungeon-orc-shaman"].immunity = 16
	hp.save.maximum = 0
	add_content(package,root,"binary","magic.health","profiles","patch",[{"id":"default","value":{"value":hp}}])
	var subjects := [{"id":"dungeon-orc-shaman","value":{"health":{"mode":"monster","minimum":750,"maximum":750}}}]
	if stage=="seven-mod": install_mod_overrides(root,package,subjects)
	add_content(package,root,"actor","npc.archetypes","catalog","patch",subjects)
	var policy := {"reflection_limit":1,"order":["absorption","reflection","resistance"],"permissions":{}}
	if stage == "seven-invalid": policy.order = ["reflection","reflection","absorption"]
	add_content(package,root,"policy","magic.counter","profiles","patch",[{"id":"default","value":{"value":policy}}])
	if stage in ["seven-save","seven-reader","seven-language"]:
		add_content(package,root,"vision","npc.sensing","policies","patch",[{"id":"stock","value":{"sight_range":1.5,"stealth_range":0.1,"hearing_range":0.1}}])
	if stage == "seven-hearing":
		var language_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value.language
		language_policy.sheathed = 200
		language_policy.drawn = 200
		add_content(package,root,"hearing","npc.sensing","policies","patch",[{"id":"stock","value":{"sight_range":0.1,"stealth_range":0.1,"noise_acquisition":true,"language":language_policy}}])
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "seven.fixture" and e.enabled): host.controller.mods.edit("seven.fixture","toggle")

func install_mod_overrides(root: String, package: Dictionary, subjects: Array) -> void:
	package.capabilities.append_array(["data.npc-spellcasting-v1","text-catalog-v1"])
	# Use an actual NPC release with an authored self-buff purpose.
	subjects[0].value.spells = {"mode":"explicit","tiers":[],"entries":["counter-bolt","starter-shadow-true"]}
	add_content(package,root,"purpose","npc.spellcasting","profiles","add",[{"id":"starter-shadow-true","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"buff-self","provenance":{"fixture":"Real NPC self Shadow"}}}])
	add_content(package,root,"vision","npc.sensing","policies","patch",[{"id":"stock","value":{"shadow_percent":19}}])
	add_content(package,root,"labels",Magic.DOMAIN,"catalog","patch",[{"id":"shadow-true","value":{"label":"Umbral veil"}}])
	package.content.append("text.csv")
	write(root.path_join("text.csv"),csv([row("effects.shadow-true.description","en","A persistent veil.","replace","en","",false,false,false,"spellbook")]))
	var loose: String = host.controller.mods.root.path_join("Overrides")
	DirAccess.make_dir_recursive_absolute(loose)
	var price := {"school":"thaumaturgy","components":{"chance":{"offset":12,"a":0,"b":0},"duration":{"offset":0,"a":1,"b":1}},"fixed":0}
	write(loose.path_join("ward.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"spell-resistance","value":{"value":price}}]}))
	var policy := {"reflection_limit":1,"order":["resistance","reflection","absorption"],"permissions":{"counter-hit":{"absorption":true,"reflection":true,"resistance":false}}}
	write(loose.path_join("order.json"),JSON.stringify({"domain":"magic.counter","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":policy}}]}))
	write(loose.path_join("veil.csv"),csv([row("effects.shadow-true.description","en","A veil that survives an attack.","replace","en","",false,false,false,"spellbook")]))

func mod_checks(npc: String) -> void:
	var data: RefCounted = core.magic.definitions
	check("package changes label","Umbral veil",data.query(Magic.DOMAIN,"catalog","shadow-true").record.value.label)
	check("loose cost wins","@loose",data.query("magic.casting","profiles","spell-resistance").record.winner.provider)
	check("configured defense order",["resistance","reflection","absorption"],core.health_effects.counter.policy().value.order)
	check("configured perception",19,int(data.query("npc.sensing","policies","stock").record.value.shadow_percent))
	var intent := selection(actor,"seven-ward-100")
	var quote: Dictionary = core.casting.selection_quote(intent)
	check("usable custom price",true,quote.ok and quote.has("effects") and quote.cost<=mana())
	if not quote.ok or not quote.has("effects") or quote.cost>mana(): observations.failure=quote; return
	check("custom recipe cost",12,quote.effects[0].components.chance)
	check("canonical ward unaffected identity","spell-resistance",selection(actor,"classic-spell-037").settings.effects[0].effect)
	refill()
	var before := mana()
	if not await cast_checked("seven-ward-100"): return
	check("actual loose cost paid",before-int(quote.cost),mana())
	var hp := health(); var rolls := draws()
	check("explicit resistance exception",true,incoming(npc,"counter-bolt") and health()==hp-7 and draws()-rolls==3)
	check("real NPC Shadow release",true,incoming(npc,"starter-shadow-true"))
	check("NPC target projection",true,core.provider.encounter.perception_context({"session":scope,"observer":actor,"target":npc}).get("shadow",false))
	shell.focus_changed(true)
	await press(KEY_F); shell.deliver_input(); await frames(2)
	var view: Control = shell.spellbook_view
	view.highlight(selection(actor,"starter-shadow-true").entry); await frames(2)
	await pointer(view._effect_buttons[0].get_global_rect().get_center()); await frames(2)
	check("package label supersedes stock caption","Umbral veil",view._effect_buttons[0].get_child(0).text)
	check("loose localized text reaches book",true,view.modal() and view._popup.get_meta("text").contains("A veil that survives an attack."))
	if view.modal():
		while Time.get_ticks_usec() <= view._dismiss_after: await frames(1)
		await pointer(view._popup.get_global_rect().get_center())
	view.activate("exit"); await frames(2)
	await until_expiry()
	projected_cost("expired")
	check("NPC and player sources expire",true,not core.timed_effects.utility.concealment(npc).shadow and effect_rows("spell-resistance").is_empty())
	var start := draws(); hp = health()
	check("expired resistance no longer rolls",true,incoming(npc,"counter-bolt") and health()==hp-7 and draws()-start==3)

func duration_only(id: String) -> Dictionary:
	return {"effect":id,"variant":id+".default","settings":{"duration":{"base":6,"plus":0,"per_level":1}}}

func add_content(package: Dictionary, root: String, file: String, domain: String, path: String, operation: String, entries: Array) -> void:
	package.content.append(file+".json")
	write(root.path_join(file+".json"),JSON.stringify({"domain":domain,"path":path,"operation":operation,"entries":entries}))

func point_at(npc: String) -> void:
	var eye: Vector3 = shell.view.combat_aim(scope).origin
	var d: Vector3 = (core.casting.world.context().poses[npc].position-eye).normalized()
	check("actual MOVE view",true,shell.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))}))

func incoming(npc: String, spell: String) -> bool:
	var ctx: Dictionary = core.casting.world.context()
	var origin: Vector3 = ctx.poses[npc].eye
	var aim := {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	var ready := npc_selection(npc,spell,aim)
	if not ready.ok: observations.failure = ready; return false
	return attempt_cast(npc).ok and tick(200).ok and tick(1000).ok

func draws(purpose := "magic") -> int:
	return int(core.randomness.snapshot().sources[purpose].logical_count)

func shoot(npc: String, spell: String, interrupt := false) -> bool:
	if stage != "seven-reader": refill()
	point_at(npc)
	if not begin_spell(spell).ok: return false
	if interrupt: core.health_effects.faults.after_intake = true
	for i in 50:
		var step := tick(50)
		if not step.ok:
			if not interrupt: observations.failure = step; return false
			var assigned := draws()
			check("lost intake recovers",true,retry_stock_timing())
			check("no new draw during retry",assigned,draws())
			interrupt = false
		if core.snapshot().status == "dead" or (not core.casting.casting(actor) and core.casting._flights.is_empty()): return not interrupt
	return false

# The opt-in probe times the actual policy and per-stage callbacks. It keeps
# only this short course's finite inputs, with no observer in production play.
class MeasuredCounter extends "res://scripts/magic/countermagic.gd":
	var samples := []
	var read_usec := 0

	func policy() -> Dictionary:
		var started_at := Time.get_ticks_usec()
		var result := super.policy()
		read_usec = Time.get_ticks_usec()-started_at
		return result

	func intercept(state: Dictionary, payload: Dictionary, entry: Dictionary, profile: Dictionary, stage: String, policy_value: Dictionary) -> Dictionary:
		var started_at := Time.get_ticks_usec()
		var result := super.intercept(state,payload,entry,profile,stage,policy_value)
		var cost := Time.get_ticks_usec()-started_at
		var w: Dictionary = state.current
		if int(w.defense_index)==0:
			samples.append({"effect":entry.effect,"actor":w.target,"sources":core().timed_effects._states.get(w.target,{}).size(),"policy_usec":read_usec})
		samples.back()[stage] = cost
		return result

func projected_cost(label: String) -> void:
	var owner: RefCounted = core.timed_effects
	var records: Dictionary = owner._states.get(actor,{})
	var traversal := preload("res://scripts/magic/traversal.gd")
	var counter: RefCounted = core.health_effects.counter
	var profile := {"school":"destruction"}
	var begin := Time.get_ticks_usec()
	var actual: Dictionary = owner.traversal_for(actor)
	var first := Time.get_ticks_usec()-begin
	check("fresh traversal "+label,traversal.from_records(records),actual)
	var timing := []
	for i in 4:
		begin = Time.get_ticks_usec()
		for j in 256: owner.traversal_for(actor)
		var cached := Time.get_ticks_usec()-begin
		begin = Time.get_ticks_usec()
		for j in 256: traversal.from_records(records)
		var full := Time.get_ticks_usec()-begin
		begin = Time.get_ticks_usec()
		for j in 256: counter.chance(actor,"spell-resistance",profile,false)
		timing.append([cached,full,Time.get_ticks_usec()-begin])
	observations[label] = {"count":records.size(),"first":first,"times":timing}

func defense(npc: String) -> void:
	var measured := MeasuredCounter.new(core.health_effects)
	core.health_effects.counter = measured
	observations.interception = measured.samples
	projected_cost("absent")
	for chance in [0,100]:
		clear_sources()
		var start := draws()
		if not await cast_checked("seven-ward-"+str(chance)): return
		check("no cast roll for ward",start,draws())
		check("captured resistance",chance,effect_rows("spell-resistance")[0].power)
		var before := health()
		check("real incoming hostile bolt",true,incoming(npc,"counter-bolt"))
		check("ward cancellation "+str(chance),before-(7 if chance==0 else 0),health())
		check("resistance then only surviving save and magnitude draws",1 if chance else 4,draws()-start)
	projected_cost("single")
	var previous: int = effect_rows("spell-resistance")[0].expires_ms
	await cast_checked("seven-ward-100")
	check("recast extends single source",true,effect_rows("spell-resistance").size()==1 and effect_rows("spell-resistance")[0].expires_ms>previous)
	var start := draws()
	var hp := health()
	var offset := resolutions.size()
	check("real ranged area impact",true,shoot(npc,"seven-mixed"))
	var results := resolutions.slice(offset)
	check("area ward gives the resistance line",true,shell.gameplay_hud.notices.rows().any(func(line): return line.begins_with("Spell was resisted.")))
	check("area includes caster and resists both entries",2,results.filter(func(r): return r.target==actor and r.kind=="resisted").size())
	check("both entries also reach other recipient",2,results.filter(func(r): return r.target==npc and r.kind=="applied").size())
	check("two resistance draws and two surviving save/magnitude sequences",8,draws()-start)
	await cast_checked("counter-self-absorb")
	set_pool(actor,"magicka",0)
	start = draws()
	check("absorption precedes ward",true,incoming(npc,"counter-bolt") and mana()>0)
	check("no ward draw after refund",1,draws()-start)
	clear_sources()
	if stage == "seven-return":
		check("real NPC reflector",true,incoming(npc,"counter-npc-reflect"))
		await cast_checked("seven-ward-100")
		check("return can be resisted",true,shoot(npc,"seven-death-100") and health()==hp and resolutions.back().kind=="resisted")
		clear_sources()
		check("reflected disintegration",true,shoot(npc,"seven-death-100"))
		check("caster dies once on return","dead",core.snapshot().status)
		check("returned lethal attribution",true,outcomes.back().caster==actor and outcomes.back().reflector==npc and outcomes.back().return_count==1)
		return
	await cast_checked("seven-overlap")
	await cast_checked("starter-climbing")
	await cast_checked("seven-ward-100")
	projected_cost("six")
	start = draws()
	check("real incoming under six sources",true,incoming(npc,"counter-bolt") and draws()==start+1 and health()==hp)
	var ward: Dictionary = effect_rows("spell-resistance")[0]
	await cast_checked("starter-dispel-magic")
	check("Dispel removes ward independently",true,respond_choice(ward.origin.bundle).ok and effect_rows("spell-resistance").is_empty())
	check("ward picker closes",true,tick(100).ok)
	check("Dispel success on the visible HUD","Dispel magic was a success...",shell.gameplay_hud.notices.announcement.get("text"))
	check("no stale Dispel echo in shell","",shell.message)
	if DisplayServer.get_name() != "headless": await frames(2); await shot("dispel-result")
	check("coexisting illusion projection",{"invisibility":true,"chameleon":true,"shadow":true},core.timed_effects.utility.concealment(actor))
	var victim: Dictionary = core.actors.vital_projection(scope,npc)
	check("healthy high HP victim",750,victim.current.health)
	start = draws()
	check("failed lethal chance",true,shoot(npc,"seven-death-0") and resolutions.back().kind=="chance-failed")
	check("failed chance stops before save",1,draws()-start)
	check("cold immunity cancels binary effect",true,shoot(npc,"seven-immune") and resolutions.back().kind=="resisted")
	check("no ordinary draw for immunity",2,draws()-start)
	check("no harm or offensive break",true,core.actors.vital_projection(scope,npc).current.health==750 and effect_rows("shadow-normal").size()==1)
	check("mark through real soul trap",true,shoot(npc,"seven-mark") and core.object_spells.souls._marks.has(npc))
	check("successful hostile break spares True",true,effect_rows("shadow-normal").is_empty() and effect_rows("shadow-true").size()==1)
	check("lethal delivery and duplicate",true,shoot(npc,"seven-death-100",true))
	check("one exact lethal result",true,outcomes.back().death and outcomes.back().actual==750 and outcomes.back().caster==actor)
	check("defeat and ordinary corpse",true,core.enemies._defeated.has(npc) and core.corpses._deaths.has(npc))
	check("one stored soul",1,core.items.utility._stored.size())
	check("delivery, marks and lethal decisions released",true,core.health_effects._pending.is_empty() and core.object_spells.souls._marks.is_empty() and core.object_spells.souls._lethal.is_empty())

	for i in 120:
		core.corpses.retry_preparations(scope)
		if core.corpses.projection(scope,npc).get("ready",false): break
		await frames(1)
	observations.corpse = core.corpses.projection(scope,npc)
	check("corpse container and placement ready",true,observations.corpse.get("ready",false))
	if observations.corpse.get("ready",false): await write_seven()

func encounter_state() -> Dictionary:
	var state := current_timed_facts()
	state["language"] = core.sensing._language.duplicate()
	state["defeated"] = core.enemies._defeated.keys()
	state["corpses"] = core.corpses._deaths.keys()
	state["souls"] = core.items.utility._stored.keys()
	return state

func write_seven() -> void:
	if not core.automap.ensure().ok: check("current map ready",true,false); return
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var expected := encounter_state()
	if stage == "seven-save": check_incompatible_power(expected)
	var slot := await save_named("Seven effects")
	check("current effects and encounter outcome commit",true,not slot.is_empty())
	if slot.is_empty(): observations.failure = [shell.message,core.snapshot()]; return
	expected.identity = slot
	write(sandbox.path_join("seven-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)

func check_incompatible_power(expected: Dictionary) -> void:
	var altered: Dictionary = expected.effects.duplicate(true)
	var language_source: Dictionary = effect_rows("comprehend-languages")[0]
	altered.states[actor][language_source.id].bonus.base += 1
	check("capture rejects conflicting release power",false,core.timed_effects.persistence.save_validate(altered).ok)
	check("rejected snapshot cannot mutate sources",expected.effects,core.timed_effects.persistence.capture_state())

func read_seven() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("seven-expected.json")))
	check("writer evidence",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	_native_origin = ""; _pause_native = true
	await load_slot(expected.identity)
	check("cold restoration reaches ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = [core.snapshot(),shell.message]; return
	actor = core.player_actor; scope = core.snapshot().session
	expected.erase("identity")
	check("exact source, power, practice, vitals and relationship restore",expected,encounter_state())
	check("no synthetic detection or magic roll in the fresh process",[0,0],[draws("npc-perception"),draws()])
	check("no synthetic cast or application",true,ai_starts.is_empty() and outcomes.is_empty())
	check("cold load has no encounter notice",[],language_lines())
	if stage=="seven-corpse":
		check("one defeat, corpse and captured soul remain",true,core.enemies._defeated.size()==1 and core.corpses._deaths.size()==1 and core.items.utility._stored.size()==1)
		check("no lethal work replayed",true,core.health_effects._pending.is_empty() and core.object_spells.souls._lethal.is_empty())
		return
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var uses := practice("orcish")
	check("cold peace starts without targeting, alert or a delivery cursor",[false,{},0],[core.sensing._targets.has(npc),core.sensing._alerts.duplicate(),core.sensing._notice_sequence])
	check("hydrated traversal flags",true,core.timed_effects.traversal_for(actor).jumping and core.timed_effects.traversal_for(actor).climbing)
	check("hydrated Shadow and language",true,core.timed_effects.utility.concealment(actor).shadow and core.timed_effects.utility.language_bonus(actor)==200)
	await until_expiry()
	check("all current timers expire",{},core.timed_effects._states)
	check("no stale effect flags",true,not core.timed_effects.traversal_for(actor).jumping and not core.timed_effects.utility.concealment(actor).shadow and core.timed_effects.utility.language_bonus(actor)==0)
	check("lasting relationship despite expiry",true,core.sensing.protects(npc,actor))
	check("repeated observation cannot start a protected attack or alert",[false,{},0],[core.sensing._targets.has(npc),core.sensing._alerts.duplicate(),core.sensing._notice_sequence])
	check("no repeated language draw",0,draws("npc-perception"))
	check("no repeated practice",uses,practice("orcish"))
	check("accepted hostile mark after restore",true,shoot(npc,"seven-mark") and core.object_spells.souls._marks.has(npc))
	check("post-restore hostility ends peace without retry",true,not core.sensing.protects(npc,actor) and core.sensing._language.get(npc)=="broken" and practice("orcish")==uses and draws("npc-perception")==0)
	check("expiry and broken peace publish nothing",[],language_lines())

func language_lines() -> Array:
	var notices: RefCounted = shell.gameplay_hud.notices
	var lines := []
	for n: Dictionary in [notices.current,notices.announcement]+notices.queued:
		if n.get("key") == "encounter.pacified": lines.append([n.text,n.channel,n.count,n.hold_scale,n.group])
	return lines

func named_line(text: String) -> Array:
	return [[text,"routine",1,5.0,"encounter"]]

func language(npc: String) -> void:
	var rule := preload("res://scripts/rule/language_pacification.gd")
	var policy: Dictionary = core.actors.definitions.query("npc.sensing","policies","stock").record.value.language
	check("social formula",21,rule.score("etiquette",19,54,true,0,policy))
	check("drawn creature formula",2,rule.score("orcish",17,50,false,5,policy))
	check("social failure gets no practice",0,rule.practice("streetwise",false,policy))
	var enabled := stage == "seven-save"
	var uses := practice("orcish")
	var rolls := draws("npc-perception")
	var magic_before := draws()
	if not await cast_checked("classic-spell-045"): return
	check("stock bonus is score, no extra roll",[22,magic_before],[core.timed_effects.utility.language_bonus(actor),draws()])
	var end: int = effect_rows("comprehend-languages")[0].expires_ms
	if not await cast_checked("seven-voice"): return
	check("recast extends original power across recipes",true,effect_rows("comprehend-languages").size()==1 and effect_rows("comprehend-languages")[0].expires_ms>end and core.timed_effects.utility.language_bonus(actor)==22)
	await until_expiry()
	check("expiry before detection removes bonus",0,core.timed_effects.utility.language_bonus(actor))
	if enabled:
		for spell in ["starter-climbing","classic-spell-036","classic-spell-037","seven-voice"]:
			if not await cast_checked(spell): return
	check("no check before detection",true,not core.sensing._language.has(npc) and draws("npc-perception")==rolls)
	check("Tongues alone is silent",[],language_lines())
	if core.sensing._language.has(npc): return
	point_at(npc)
	var times := []
	core.gates.release(hold,"casting-test"); hold = 0
	key(KEY_W,true)
	for i in 80:
		host._physics_process(1.0/60.0)
		times.append(shell.update_costs.get("sensing_usec",-1))
		if core.sensing._language.has(npc) or not shell.ground.reason.is_empty(): break
	key(KEY_W,false); host._physics_process(1.0/60.0)
	shell.ground.retry_activity()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	observations.encounter = {"times":times,"state":core.sensing._language.duplicate(),"message":shell.message,"motion":shell.ground.reason,"alerts":core.sensing._alerts.duplicate(true),"facing":shell.placement.snapshot().forward,"drawn":core.player_combat.drawn_intent(),"position":shell.placement.snapshot().position}
	check("accepted detection uses one draw",1,draws("npc-perception")-rolls)
	check("one practice settlement",uses+(3 if enabled else 1),practice("orcish"))
	check("bonus changes the same first encounter","peace" if enabled else "failed",core.sensing._language.get(npc,"missing"))
	check("protection before first attack and alert",enabled,core.sensing.protects(npc,actor) and core.sensing._alerts.is_empty() and not core.sensing._targets.has(npc))
	if not core.sensing._language.has(npc): return
	if enabled:
		var notices: RefCounted = shell.gameplay_hud.notices
		observations.language_notice = [notices.current,notices.announcement,notices.queued].duplicate(true)
		check("one sight popup with the mapped label",named_line("Pacified Orc Shaman using Orcish skill."),language_lines())
		for i in 2: await host.get_tree().process_frame
		await shot("pacified")
		check("actual top stack shows the exact success",1,shell.gameplay_hud.canvas.model.routine_rows.count("Pacified Orc Shaman using Orcish skill."))
		var capture: Dictionary = core.sensing.native_capture()
		check("settled language state is capturable",true,capture.ok)
		if not capture.ok: return
		var incompatible: Dictionary = capture.payload.duplicate(true)
		incompatible.policies.stock.language.disclosure = "sight"
		check("changed language policy rejects restore",false,core.sensing.native_validate(incompatible).ok)
		check("same policy remains compatible",true,core.sensing.native_validate(capture.payload).ok)
		for spell in ["classic-spell-042","starter-shadow-true"]:
			if not await cast_checked(spell): return
		await write_seven()
	else:
		if not await cast_checked("seven-voice"): return
		check("late buff never retries",true,core.sensing._language[npc]=="failed" and not core.sensing.protects(npc,actor) and practice("orcish")==uses+1 and draws("npc-perception")==rolls+1)
		await shadow_checks(npc)
		check("failure, late buff and reacquisition stay silent",[],language_lines())

func sense(npc: String, label: String) -> Dictionary:
	var base := draws("npc-perception")
	var elapsed: int = core.sensing._elapsed
	var window: int = core.sensing._policy.illusion_ns
	var previous: int = core.sensing._tracks[npc][actor].illusion.get("window",-1)
	var assigned := 0
	var times := []
	core.gates.release(hold,"casting-test"); hold = 0
	for i in 12:
		host._physics_process(1.0/60.0)
		times.append(shell.update_costs.get("sensing_usec",-1))
		var current: int = core.sensing._tracks[npc][actor].illusion.get("window",-1)
		if current != previous: assigned += 1; previous = current
		if core.sensing._elapsed/window > elapsed/window: break
	shell.ground.retry_activity()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	var track: Dictionary = core.sensing._tracks[npc][actor].duplicate(true)
	observations[label] = {"cost":times,"assigned":track.illusion,"reason":track.reason,"remaining":track.remaining}
	check(label+" observer window",true,core.sensing._elapsed/window == elapsed/window+1)
	check(label+" eligible draws",assigned,draws("npc-perception")-base)
	check(label+" one assignment per eligible window",2 if label=="chameleon" else 1 if label=="shadow" else 0,assigned)
	return track

func shadow_checks(npc: String) -> void:
	var uses := practice("orcish")
	if not await cast_checked("seven-overlap"): return
	var policy: Dictionary = core.sensing._policy
	check("illusion odds and cadence",[8,4,62500000],[int(policy.chameleon_percent),int(policy.shadow_percent),int(policy.illusion_ns)])
	var full := sense(npc,"invisible")
	check("invisibility prevents detection but retains pursuit",true,not full.detected and full.remaining>0 and full.illusion.is_empty())
	selected_remove([effect_rows("invisibility-normal")[0].id],"drop-invisibility")
	var stronger := sense(npc,"chameleon")
	check("one Chameleon check over both Shadows","chameleon",stronger.illusion.get("family",""))
	selected_remove([effect_rows("chameleon-normal")[0].id],"drop-chameleon")
	var shadow := sense(npc,"shadow")
	check("one Shadow check over two sources","shadow",shadow.illusion.get("family",""))
	check("blocked eligible acquisition with retained memory",true,not shadow.detected and shadow.remaining>0 and not shadow.observation.is_empty())
	selected_remove([effect_rows("shadow-normal")[0].id],"drop-normal")
	check("True remains independently effective",true,core.timed_effects.utility.concealment(actor).shadow)
	var bundle: String = effect_rows("shadow-true")[0].origin.bundle
	if not await cast_checked("starter-dispel-magic"): return
	check("paid Dispel removes selected True",true,respond_choice(bundle).ok and not core.timed_effects.utility.concealment(actor).shadow)
	check("picker recovery",true,tick(100).ok)
	var seen := sense(npc,"revealed")
	check("real sight reacquisition without new language check",true,seen.detected and seen.reason=="accepted-sight" and practice("orcish")==uses and core.sensing._language[npc]=="failed")

func hearing(npc: String) -> void:
	var hud: Control = shell.gameplay_hud
	var npc_owner: RefCounted = core.sensing
	check("current HUD and fresh encounter",[scope,{}],[hud.scope,npc_owner._language])
	if hud.scope != scope or not npc_owner._language.is_empty(): return
	var uses := practice("orcish")
	var before := draws("npc-perception")
	point_at(npc)
	core.gates.release(hold,"casting-test"); hold = 0
	key(KEY_W,true)
	for i in 12:
		host._physics_process(1.0/60.0)
		if npc_owner._language.has(npc): break
	key(KEY_W,false)
	var track: Dictionary = npc_owner._tracks.get(npc,{}).get(actor,{})
	observations.first = [track.get("reason"),npc_owner._language.duplicate(),hud.notices.rows(),hud.notices.timer,draws("npc-perception")-before]
	check("actual hearing, committed peace",["accepted-hearing","peace"],[track.get("reason"),npc_owner._language.get(npc)])
	if npc_owner._language.get(npc) != "peace": return
	check("one draw and practice",[1,uses+3],[draws("npc-perception")-before,practice("orcish")])
	var line := "Pacified Orc Shaman using Orcish skill."
	check("nonvisual public name and mapped skill",[line],hud.notices.rows())
	check("channel and initial hold",[named_line(line),5.0],[language_lines(),hud.notices.timer])
	check("no sight, destination, target or initial alert",[{}, {},false,{}],[track.visual,track.destination,npc_owner._targets.has(npc),npc_owner._alerts])
	if not result().ok: return
	core.casting.ready_cleared.emit(scope)
	hud._language_pacified("retired","private","orcish",1)
	host._physics_process(1.0/60.0)
	shell.ground.retry_activity()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	for i in 2: await host.get_tree().process_frame
	await shot("heard")
	check("stale callbacks, aim cancellation and repeat do not affect the row",[[line],1,uses+3],[hud.canvas.model.routine_rows,draws("npc-perception")-before,practice("orcish")])
	check("visible passive row",[true,line,1],[hud.canvas._routine.is_visible_in_tree(),hud.canvas._routine.text,hud.canvas._routine.get_line_count()])
	var started: float = hud.notices.current.last
	hud.notices.advance(started+5.5)
	check("halfway through outgoing scroll",0.5,hud.notices.scroll_fraction())
	hud.notices.advance(started+6.0)
	check("automatic dismissal",[],hud.notices.rows())

func approach() -> void:
	var sensing: RefCounted = core.sensing
	var source: Dictionary = core.world.population.state.sources
	check("stock population",42,source.size())
	var before := draws("npc-perception")
	var uses := practice("impish")
	core.gates.release(hold,"casting-test"); hold = 0
	if core.player_combat.drawn_intent():
		key(KEY_X,true); shell.deliver_input(); key(KEY_X,false); shell.deliver_input()
	check("sheathed with no Tongues",[false,0],[core.player_combat.drawn_intent(),core.timed_effects.utility.language_bonus(actor)])
	key(KEY_W,true)
	for i in 80:
		host._physics_process(1.0/60.0)
		if "peace" in sensing._language.values(): break
	key(KEY_W,false)
	shell.ground.retry_activity()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	observations.opening = {"draws":draws("npc-perception")-before,"lines":language_lines(),"actors":[],"position":str(shell.placement.snapshot().position)}
	for npc: String in sensing._tracks:
		var t: Dictionary = sensing._tracks[npc].get(actor,{})
		observations.opening.actors.append([npc,core.enemies.interaction_subject(scope,npc,false).get("name"),t.get("reason"),t.get("stealth"),sensing._language.get(npc)])
	var line := "Pacified Imp using Impish skill."
	check("ordinary upper hall encounter",named_line(line),language_lines())
	check("one Stealth and one language draw plus real practice",[2,uses+3],[draws("npc-perception")-before,practice("impish")])
	var seen: Array = observations.opening.actors.filter(func(row): return row[1]=="Imp" and row[2]=="accepted-stealth-clue" and row[4]=="peace")
	check("Imp failed to overlook the player once",true,seen.size()==1 and seen[0][3].roll.failure)
	for i in 2: await host.get_tree().process_frame
	check("ordinary visible row",[line],shell.gameplay_hud.canvas.model.routine_rows)
	await shot("approach")

func exercise() -> void:
	var roster: Array = core.enemies.sensory_roster(scope)
	check("one real shaman",1,roster.size())
	if roster.size() != 1: return
	var npc: String = roster[0]
	observations.start = [str(core.casting.world.context().poses[actor].position),str(core.casting.world.context().poses[npc].position)]
	if stage=="seven-mod": await mod_checks(npc)
	if stage=="seven-hearing": await hearing(npc)
	if stage in ["seven-defense","seven-return"]: await defense(npc)
	if stage in ["seven-save","seven-language"]: await language(npc)
	observations.resolutions = resolutions; observations.events = outcomes

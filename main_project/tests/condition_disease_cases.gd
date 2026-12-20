extends RefCounted
## Two paid, controlled exposures. Stock disease payloads, timing and text.
const POX := "disease-witches-pox"
const CONSUMPTION := "disease-consumption"
const DAY := 86400000
# TEXT.RSC 100 and 104. Check line breaks on both real presentation paths.
const POX_TEXT := "You have contracted Witches' Pox.\nIt will slowly deteriorate your strength,\nendurance, and health until you are cured\nor dead."
const CONSUMPTION_TEXT := "You have contracted Consumption.\nYour willpower, agility, and strength\nwill slowly leave you, until you are\ncured or you die."

static func install(t: RefCounted, root: String, package: Dictionary, models: Array) -> void:
	# Only lift the stock level gate for this level-one fixture. Retarget two
	# existing single-candidate laboratory spells with guaranteed exposure.
	var entries := []
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_profiles.json")).entries:
		if row.id not in [POX,CONSUMPTION]: continue
		row.value.value.minimum_level = 1
		entries.append({"id":row.id,"value":{"value":row.value.value}})
	package.content.append("susceptibility.json")
	t.write(t.host.controller.mods.root.path_join("Overrides/disease-status.csv"),t.csv([
		t.row("condition."+POX,"zz-Test","Custom diagnosis","add","en","",false,false,false,"status")]))
	t.write(root.path_join("susceptibility.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"patch","entries":entries}))
	for model: Dictionary in models:
		if model.id == "inflict-course-disease": model.value.value.candidates[0].profile = POX
		if model.id == "inflict-course-until": model.value.value.candidates[0].profile = CONSUMPTION

static func draws(t: RefCounted) -> int:
	return int(t.core.randomness.snapshot().sources["magic-conditions"].logical_count)

static func measure_status(t: RefCounted, name: String, expected: String) -> void:
	var before := draws(t)
	var correct := 0
	var started := Time.get_ticks_usec()
	for i in 16:
		var read: Dictionary = t.core.status_info.query("en")
		if read.get("health") == expected: correct += 1
	t.observations[name] = {"calls":16,"usec":Time.get_ticks_usec()-started}
	t.check(name+" correct without RNG",[16,before],[correct,draws(t)])

# Save one disclosed and one incubating illness in the same character.
static func write_save(t: RefCounted) -> void:
	if not await t.cast_checked("course-disease-spell"): return
	measure_status(t,"hidden_status","You are healthy.")
	var day := int(t.condition_row(POX).get("next_ms",0))
	if day == 0 or not advance_to(t,day): return
	if not await t.cast_checked("course-until-spell"): return
	# Native reconstruction restores the ordinary gameplay clock. Arrange
	# for a short, normal simulation step to cross the next day after load.
	if not advance_to(t,day+DAY-1000): return
	t.check("only active illness identified before saving",POX_TEXT,t.core.status_info.query("en").health)
	measure_status(t,"one_diagnosis",POX_TEXT)
	if not t.core.saves.terminal.is_connected(t._record_save_terminal): t.core.saves.terminal.connect(t._record_save_terminal)
	var slot: Dictionary = await t.save_named("Disease disclosure")
	t.check("native illness slot committed",false,slot.is_empty())
	if slot.is_empty(): return
	var expected := {"identity":slot,"conditions":t.core.conditions.persistence.capture_state(),"health":t.health(),
		"strength":t.attribute("strength"),"endurance":t.attribute("endurance")}
	t.write(t.sandbox.path_join("disease-expected.json"),preload("res://scripts/save/generation_bundle.gd").json_bytes(expected).get_string_from_utf8())

static func read_save(t: RefCounted) -> void:
	var decoded := preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(t.sandbox.path_join("disease-expected.json")))
	t.check("independent disease snapshot available",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	t._pause_native = true
	await t.load_slot(expected.identity)
	t.check("fresh process restores both illnesses",true,t.core.snapshot().ready)
	if not t.core.snapshot().ready: return
	t.check("current illness state restored",expected.conditions,t.core.conditions.persistence.capture_state())
	t.check("no replayed symptoms or draws",[0,0],[t.symptoms.size(),draws(t)])
	t.check("damage restored once",[expected.health,expected.strength,expected.endurance],[t.health(),t.attribute("strength"),t.attribute("endurance")])
	t.check("only active diagnosis disclosed on load",POX_TEXT,t.core.status_info.query("en").health)
	var next_day := int(t.condition_row(CONSUMPTION).get("next_ms",0))
	t.check("saved just before second illness starts",1000,next_day-int(t.core.calendar.query().timestamp))
	var step: Dictionary = t.tick(100)
	t.check("ordinary game time crosses the restored day boundary",true,step.ok and int(t.core.calendar.query().timestamp) >= next_day)
	if not step.ok: return
	t.check("next day progresses both sources once",[2,2],[t.symptoms.size(),draws(t)])
	t.check("both diagnoses after restored incubation",POX_TEXT+"\n\n"+CONSUMPTION_TEXT,t.core.status_info.query("en").health)
	measure_status(t,"two_diagnoses",POX_TEXT+"\n\n"+CONSUMPTION_TEXT)

static func advance_to(t: RefCounted, timestamp: int) -> bool:
	var remaining := timestamp-int(t.core.calendar.query().timestamp)
	var outcome: Dictionary = t.elapsed(remaining)
	t.check("calendar reaches "+str(timestamp),true,outcome.ok and int(t.core.calendar.query().timestamp) == timestamp)
	return outcome.ok and int(t.core.calendar.query().timestamp) == timestamp

static func damage(t: RefCounted, base: Dictionary, pox: int, consumption: int) -> void:
	var expected := {}
	if pox > 0: expected[POX] = {"strength":pox,"endurance":pox}
	if consumption > 0: expected[CONSUMPTION] = {"strength":consumption,"willpower":consumption,"agility":consumption}
	var actual := {}
	for record: Dictionary in t.core.timed_effects.attribute_damage._states.get(t.core.player_actor,{}).values():
		if record.source.kind != "condition": continue
		var profile: String = record.source.profile
		if not actual.has(profile): actual[profile] = {}
		t.check("damage belongs to the active source "+profile,["damage",t.condition_row(profile).get("id")],[record.kind,record.source.id])
		actual[profile][record.attribute] = int(record.remaining)
	t.check("independent accumulated attribute damage by disease",expected,actual)
	for attribute: String in base:
		var lost := 0
		for source: Dictionary in expected.values(): lost += int(source.get(attribute,0))
		t.check("current CHAR "+attribute,int(base[attribute])-lost,t.attribute(attribute))

static func inspect(t: RefCounted, text: String, capture: String, sheet := false) -> void:
	var state: Dictionary = t.core.conditions.persistence.capture_state()
	var rng: Dictionary = t.core.randomness.snapshot()
	var opened: Dictionary = t.shell.open_status()
	t.check("stock Status opens "+capture,true,opened.ok)
	if not opened.ok: return
	var status: Control = t.shell.status_view
	status.proceed()
	await t.frames(2)
	t.check("Status second panel "+capture,[2,text],[status.stage,status._scroll.get_child(0).text])
	await t.shot(capture+"-status")
	status.close()
	await t.frames(2)
	if sheet:
		opened = t.shell.open_character()
		t.check("stock character sheet opens",true,opened.ok)
		if not opened.ok: return
		var view: Control = t.shell.character_view
		view.activate("health")
		await t.frames(2)
		t.check("Health opens its own details",true,is_instance_valid(view._scroll))
		if is_instance_valid(view._scroll):
			t.check("character Health matches Status",text,view._scroll.get_child(0).get_child(0).text)
			await t.shot(capture+"-health")
			view.dismiss()
		view.close()
		await t.frames(2)
	t.check("inspection preserves active illness and phase",state,t.core.conditions.persistence.capture_state())
	t.check("inspection never rerolls",rng,t.core.randomness.snapshot())

static func run(t: RefCounted) -> void:
	preload("res://tests/disease_profile_cases.gd").verify(t)
	var base := {}
	for attribute: String in ["strength","endurance","willpower","agility"]: base[attribute] = t.attribute(attribute)
	var health: int = t.health()
	if not await t.cast_checked("course-disease-spell"): return
	var first: Dictionary = t.condition_row(POX)
	var day := (int(t.core.calendar.query().timestamp)/DAY+1)*DAY
	t.check("stock Pox awaits next shared day",["waiting","hidden",day],[first.get("state"),first.get("knowledge"),first.get("next_ms")])
	if first.is_empty(): return
	if not advance_to(t,day-1): return
	t.check("incubation has no damage, symptoms or progression draws",[health,0,0],[t.health(),t.symptoms.size(),draws(t)])
	damage(t,base,0,0)
	t.check("translation does not reveal incubation",false,t.core.status_info.query("zz-Test").health.contains("Custom diagnosis"))
	await inspect(t,"You are healthy.","disease-hidden")

	# Zero fixture material gives 8, 7, 8 for the first three 2..10 rolls
	# on magic-conditions. Each disease shares its own draw across all targets.
	if not advance_to(t,day): return
	t.check("Pox first day consumes one roll and damages health",[1,health-8],[draws(t),t.health()])
	t.check("first progression identifies Pox","identified",t.condition_row(POX).get("knowledge"))
	damage(t,base,8,0)
	var notices: RefCounted = t.shell.gameplay_hud.notices
	t.check("generic symptom reaches the HUD",true,notices.rows().has("You feel somewhat bad."))
	t.check("one player symptom at first progression",1,t.symptoms.size())
	t.check("localized diagnosis overrides the classic record","Custom diagnosis",t.core.status_info.query("zz-Test").health)
	await inspect(t,POX_TEXT,"disease-pox")
	if not await t.cast_checked("course-until-spell"): return
	var second: Dictionary = t.condition_row(CONSUMPTION)
	t.check("Consumption incubates independently",["hidden",day+DAY],[second.get("knowledge"),second.get("next_ms")])
	if second.is_empty(): return
	t.check("first diagnosis never reveals incubating second illness",POX_TEXT,t.core.status_info.query("en").health)
	t.check("second exposure does not roll progression",1,draws(t))
	if not advance_to(t,day+DAY): return
	t.check("two distinct daily rolls and only one HP payload",[3,health-15],[draws(t),t.health()])
	damage(t,base,15,8)
	t.check("one generic symptom per living progression",true,t.symptoms.size() == 3 and t.symptoms.all(func(e): return e.family == "disease" and e.text == "You feel unwell."))
	var saved: Dictionary = t.core.conditions.persistence.capture_state()
	t.check("settled disease capture validates",true,t.core.conditions.capture_ready() and t.core.conditions.persistence.save_validate(saved).ok)
	var active: Dictionary = saved.states.get(t.core.player_actor,{})
	t.check("both native sources keep their own phase",[2,1],[active.get(first.id,{}).get("sequence"),active.get(second.id,{}).get("sequence")])
	t.check("native capture retains identified knowledge",true,active.size() == 2 and active.values().all(func(r): return r.knowledge == "identified" and int(r.next_ms) == day+2*DAY))
	await inspect(t,POX_TEXT+"\n\n"+CONSUMPTION_TEXT,"disease-both",true)
	if not await t.cast_checked("course-cure-disease"): return
	t.check("shared cure removes both diagnoses without restoring HP",[0,health-15,"You are healthy."],[t.rows().size(),t.health(),t.core.status_info.query("en").health])
	damage(t,base,0,0)
	if not advance_to(t,day+2*DAY): return
	t.check("no draws, symptoms or loss after cure",[3,3,health-15],[draws(t),t.symptoms.size(),t.health()])

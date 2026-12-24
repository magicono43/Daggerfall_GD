extends "res://tests/mod_cases.gd"
const Q = preload("res://scripts/quest/definition_catalog.gd")
const Inputs = preload("res://scripts/data/faction_quest_inputs.gd")
const ROOT := "res://tests/fixtures/quest/Lantern/"
const PACK := "packs/lantern.pack"
const ID := PACK+"#lantern"
const LIST := PACK+"#offers"
const ZIP := "packs/night.pack"
const OTHER := ZIP+"#lantern"
const A := {"list":LIST,"entry":"first"}
const A2 := {"list":ZIP+"#offers","entry":"again"}
const B := {"list":ZIP+"#offers","entry":"second"}
var _audit: RefCounted
var _host: Control
var _registry: RefCounted
var _ticket := -1

func patch(entries: Array) -> String:
	return JSON.stringify({"domain":Inputs.DOMAIN,"path":PACK,"operation":"patch","entries":entries})

func edit(fields: Dictionary) -> Dictionary:
	return {"id":"offers","value":{"list_edit_v1":[{"id":"first","op":"patch","fields":fields}]}}

func install(root: String, repair: bool) -> String:
	var path := root.path_join("Mods/Lantern/quests.json")
	var text := FileAccess.get_file_as_string(ROOT+"quests.json")
	write(path.get_base_dir().path_join("mod.json"),FileAccess.get_file_as_string(ROOT+"mod.json"))
	if not repair:
		write(path,text)
		return path
	var broken: Dictionary = JSON.parse_string(text)
	var script: Dictionary = broken.entries[0].value.data
	script.text = script.text.replace("say@1 1010","say@1 9999")+"\noperation demo.pack:juggle@1 5"
	script.line_count += 1
	broken.entries[2].value.data.targets.first.id = "missing"
	write(path,JSON.stringify(broken))
	var zip := manifest("night.pack")
	zip.dependencies = [{"id":"lantern.pack"}]
	zip.capabilities = ["data."+Inputs.VERSION]
	zip.content = ["quests.json","z-override.json","labels.csv"]
	var list: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nagain,FightersGuild,M,2,0,\nsecond,FightersGuild,M,1,0,").value
	list.data.targets = {"again":Inputs.ref(PACK,"lantern"),"second":Inputs.ref(ZIP,"lantern")}
	var quest: Dictionary = Inputs.from_text("quest","Quest: Night\nQRC:\nMessage: 12\nMoonlight\n\nQBN:\nsay 12").value
	var body := {"domain":Inputs.DOMAIN,"path":ZIP,"operation":"add","entries":[{"id":"offers","value":list},{"id":"lantern","value":quest}]}
	var replace: Dictionary = Inputs.from_text("quest","Quest: LanternFollowup\nQRC:\nMessage: 77\nNight\n\nQBN:\nsay 77").value.data
	var overlay := patch([edit({"minReq":4,"notes":"Night"}),{"id":"lantern","value":{"mappings":[]}},{"id":"after","value":{"data":replace}}])
	var csv := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,recovery,zz-Test,quest.missing,add,en,false,false,,false,Missing lantern reference"
	archive(root.path_join("Mods/Night.zip"),{"mod.json":JSON.stringify(zip),"quests.json":JSON.stringify(body),"z-override.json":overlay,"labels.csv":csv})
	write(root.path_join("Overrides/night.json"),patch([edit({"notes":"Loose"})]))
	return path

func runnable(root: String, overlays: bool) -> void:
	var path := install(root,false)
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for id: String in ["errand","return","modes","monitor","hats","courier","receipt","crossing","closing","hourglass","parent","child","route"]:
		var text := FileAccess.get_file_as_string(ROOT+"../"+id+".txt").strip_edges()
		body.entries.append({"id":id,"value":Inputs.from_text("quest",text).value})
	if not overlays:
		timing_fixtures(body)
		var text := "QuestFormat: 1\nQuest: Letter\nStart: giverless loaded repeat\nQRC:\nMessage: 1\n"
		text += "Our ships sail when the harbor bell rings. Bring this letter to the guild before we leave.\n"
		for i in 22: text += "Line "+str(i+2)+"\n"
		text += "Farewell.\n\nQBN:\ntask $entry entry\noperation @quest:say@1 1"
		body.entries.append({"id":"letter","value":Inputs.from_text("quest",text).value})
	write(path,JSON.stringify(body))
	if not overlays: return
	var zip := manifest("night.pack")
	zip.dependencies = [{"id":"lantern.pack"}]
	zip.capabilities = ["data."+Inputs.VERSION]
	zip.content = ["errand.json"]
	var source := {}
	for entry in body.entries: source[entry.id] = entry.value.data
	var text: String = source.errand.text.replace("The Brass Key","The Night Watch").replace("You have found the key.","Night falls.")
	text = text.replace("when@1 ready","when@1 ready and not delivered")
	var data: Dictionary = Inputs.from_text("quest",text).value.data
	var courier: String = source.courier.text.replace("00:03","00:02").replace("The clerk has gone off duty.","The watch is over.")
	var night := Inputs.from_text("quest","QuestFormat: 1\nQuest: Night\nStart: giverless deferred repeat\nQRC:\nQBN:\nstory local night.pack:served bool false night.pack night.pack\nuse remote lantern.pack:served read\ntask flag rising\ncondition @quest:when@1 remote\noperation @quest:write@1 local")
	zip.content.append("story.json")
	var night_pack := {"domain":Inputs.DOMAIN,"path":ZIP,"operation":"add","entries":[{"id":"night","value":night.value}]}
	archive(root.path_join("Mods/Night.zip"),{"mod.json":JSON.stringify(zip),"story.json":JSON.stringify(night_pack),"errand.json":patch([{"id":"errand","value":{"data":data}},{"id":"courier","value":{"data":Inputs.from_text("quest",courier).value.data}}])})
	text = text.replace("Night falls.","The watch has begun.").replace("when@1 ready and not delivered","when@1 ready and not other")
	data = Inputs.from_text("quest",text).value.data
	courier = courier.replace("fail@1","fail@1\noperation @quest:journal@1 5").replace("00:02","00:01").replace("The watch is over.","La garde est terminee.").replace("The letter arrived too late.","La lettre est en retard.")
	write(root.path_join("Overrides/watch.json"),patch([{"id":"errand","value":{"data":data}},{"id":"courier","value":{"data":Inputs.from_text("quest",courier).value.data}}]))

func press(label: String) -> bool:
	var button := find_button(_host.panel,label)
	check("setup control "+label,true,button != null and not button.disabled)
	if button == null or button.disabled: return false
	button.grab_focus()
	button.pressed.emit()
	return true

func facts(core: RefCounted) -> Dictionary:
	return {"time":core.calendar.query(),"streams":core.randomness.snapshot(),"flags":core.dungeon_flags.save_revision(core.snapshot().session),
		"inventory":core.items.persistence.capture_revision(),"character":core.saves.current_character(),"session":core.snapshot().session}

func exercise(audit: RefCounted) -> void:
	_audit = audit
	checks = audit.checks
	_host = audit.host
	var c: RefCounted = _host.controller
	var core: RefCounted = _host.session_shell.core
	_registry = c.providers.definitions
	var repair: bool = audit.fixture.stage == "quest-repair"
	var before := facts(core)
	var path := install(c.mods.root,repair)
	if audit.fixture.stage in ["quest-execute","quest-time"]: runnable(c.mods.root,false)
	if not press("Rescan Mods") or not press("Enable · lantern.pack"): return
	if repair:
		if not press("Enable · night.pack"): return
		if not press("Move up · night.pack"): return
		check("bad dependency order cannot prepare",false,c.mods.validate_dependencies().ok)
		if not press("Move down · night.pack"): return
		check("dependency order restored",["lantern.pack","night.pack"],c.mods.validate_dependencies().order)
	c.settings.effective["startup/show_setup"] = true
	c.select_folder(audit.fixture.classic_source)
	await audit.wait_route()
	audit.observations.setup_preparation = _registry.timings.duplicate(true)
	if repair:
		if not await _recover(c,path): return
	check("setup prepared","optional_setup",c.route)
	if not c.prepared_content.get("ok",false):
		audit.observations.failure = c.prepared_content.get("issues",[])
		return
	_ticket = c.prepared_content.ticket
	check("staged definition private","before_readiness",read("definition",ID).kind)
	check("validation made no gameplay changes",before,facts(core))
	if not press("Continue"): return
	await audit.wait_route()
	check("profile choice retained","unsaved_profile",c.result.get("kind"))
	if repair:
		var committed: Dictionary = c.mods.committed.duplicate(true)
		c.storage.adapter.faults.mod_profiles_publish = true
		if not press("Save and Continue"): return
		await audit.wait_route()
		c.storage.adapter.faults.erase("mod_profiles_publish")
		check("failed profile save keeps unpublished plan",true,c.route == "package_recovery" and not c.mods.locked and _registry.content_ticket() < 0 and c.mods.committed == committed)
		if c.menu_entered: return
		if not press("Validate and Continue"): return
		await audit.wait_route()
	if not press("Save and Continue"): return
	await audit.wait_route()
	await _host.get_tree().process_frame
	check("unchanged Continue reuses validation",true,c.providers.preparation_timings.reused_data)
	check("menu committed exact plan",true,c.menu_entered and c.mods.locked and _registry.content_ticket() == _ticket)
	if not c.menu_entered: return
	check("post-menu edits locked",false,c.mods.edit("lantern.pack","toggle").ok)
	check("post-menu rebuild locked","locked",_registry.prepare(c.mods).kind)
	check("stale ticket rejected","stale",Q.read(_registry,_ticket-1,"definition",ID).kind)
	var started := Time.get_ticks_usec()
	var quest := read("definition",ID)
	var first := Time.get_ticks_usec()-started
	check("quest available",true,quest.ok and not quest.runtime_available)
	if not quest.ok: return
	started = Time.get_ticks_usec()
	for i in 100: read("definition",ID)
	audit.observations.lookups = {"first_us":first,"next_100_us":Time.get_ticks_usec()-started}
	var definition: Dictionary = quest.value.duplicate(true)
	quest.value.model.messages.clear()
	check("detached message",["  The lantern is lit."],read("definition",ID).value.model.messages["1010"])
	check("typed resources","clock",definition.model.resources.cutoff.kind)
	check("ordered owner calls",["@quest:give","@quest:say"],definition.model.tasks[1].commands.slice(3,5).map(func(call: Dictionary): return call.id))
	check("committed built-in","operation",read("command","@quest:give").value.role)
	check("stable editable membership",ID,read("list",LIST).value.entries.first.quest)
	_stock()
	if repair: _overlays()
	else:
		var play := preload("res://tests/m2_entry_cases.gd").new()
		play.host = _host
		play.shell = _host.session_shell
		play.core = core
		play.checks = checks
		if not play.start_scenario(): return
		await play.wait_entry()
		check("short PH entry",true,core.snapshot().ready)
		if not core.snapshot().ready: return
		var session := facts(core)
		audit.measure_quest_reads(core.actors.definitions)
		check("ordinary session same definition",definition,Q.read(core.actors.definitions,_ticket,"definition",ID).value)
		check("session query inert",session,facts(core))
		if audit.fixture.stage=="quest-time" and audit.result().ok:
			load("res://tests/quest_time_cases.gd").new().exercise(audit,play)
		if audit.fixture.stage=="quest-execute":
			if not audit.result().ok: return
			await load("res://tests/quest_execution_cases.gd").new().exercise(audit,play)
	audit.observations.quest_complete = true

func read(kind: String, id: String) -> Dictionary:
	return Q.read(_registry,_ticket,kind,id)

func _recover(c: RefCounted, path: String) -> bool:
	var issues: Array = c.prepared_content.get("issues",[])
	_audit.observations.rejected = issues
	check("rejected before commit",true,c.route == "package_recovery" and not c.menu_entered and _registry.content_ticket() < 0 and not c.mods.locked)
	if c.route != "package_recovery" or issues.is_empty(): return false
	check("three independent errors",3,issues.size())
	var report := preload("res://scripts/quest/recovery.gd").application.report()
	check("detached validation without a live episode",true,_host.session_shell.core.quests.episodes.notices.is_empty() and report.rows.any(func(row):
		return row.phase=="validation" and row.definition==ID and row.line==24 and row.provider=="lantern.pack" and row.requester=="DATA" and row.instance==0))
	check("original command source",true,issues.any(func(e: Dictionary): return e.get("quest") == ID and e.line == 24 and e.target == "9999" and e.provider.provider == "lantern.pack" and e.field == "data" and e.compatibility == 1))
	check("unknown final instruction",true,issues.any(func(e: Dictionary): return e.get("command") == "demo.pack:juggle@1" and e.line == 29 and e.code == "unsupported"))
	check("A target survives unrelated B and loose edits",true,issues.any(func(e: Dictionary): return e.get("target") == PACK+"#missing" and e.provider.provider == "lantern.pack" and e.field == "entry/first/target"))
	var old: int = c.prepared_content.ticket
	var label: Label
	for child in _host.panel.get_children():
		if child is Label and child.text.contains("9999"): label = child
	check("stock diagnostic and command",true,label != null and label.text.contains("Missing quest reference") and label.text.contains("@quest:say@1"))
	if label == null: return false
	await _host.get_tree().process_frame
	_host.panel.get_parent().ensure_control_visible(label)
	await _host.get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_host.get_viewport().get_texture().get_image().save_png(_audit.fixture.sandbox.path_join("quest-stock.png"))
	c.settings.effective["presentation/locale"] = "zz-Test"
	_host.render()
	label = null
	for child in _host.panel.get_children():
		if child is Label and child.text.contains("9999"): label = child
	check("actual localized diagnostic",true,label != null and label.text.contains("Missing lantern reference") and label.text.contains(ID) and label.text.contains("lantern.pack · quests.json") and label.text.contains("24:1") and not label.text.contains(c.mods.root))
	if label == null: return false
	_audit.observations.label = label.text
	await _host.get_tree().process_frame
	check("diagnostics keyboard focus",true,find_button(_host.panel,"Content Diagnostics").has_focus())
	_host.panel.get_parent().ensure_control_visible(label)
	await _host.get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_host.get_viewport().get_texture().get_image().save_png(_audit.fixture.sandbox.path_join("quest-recovery.png"))
	check("diagnostic fits panel",true,label.size.x <= _host.panel.size.x and label.size.y >= label.get_minimum_size().y)
	check("rejection releases index",true,_registry._adapters[Inputs.DOMAIN].adapter._quests == null)
	if not press("Content Diagnostics"): return false
	await _host.get_tree().process_frame
	var dialog: AcceptDialog
	for child in _host.get_children():
		if child is AcceptDialog: dialog = child
	check("diagnostics dialog opened",true,dialog != null and dialog.visible)
	if dialog == null: return false
	check("deterministic fresh validation",issues,c.prepared_content.issues)
	check("dialog has same actionable label",true,dialog.find_children("*","Label",true,false).any(func(child: Label): return child.text == label.text))
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_host.get_viewport().get_texture().get_image().save_png(_audit.fixture.sandbox.path_join("quest-dialog.png"))
	dialog.get_ok_button().pressed.emit()
	await _host.get_tree().process_frame
	check("dismissal leaves setup and no menu",true,not is_instance_valid(dialog) and not c.menu_entered)
	write(path,FileAccess.get_file_as_string(ROOT+"quests.json"))
	var stale := find_button(_host.panel,"Retry")
	if not press("Retry"): return false
	if is_instance_valid(stale): stale.pressed.emit()
	await _audit.wait_route()
	check("stale candidate cannot publish",false,_registry.reserve_commit(old,c.mods).ok)
	check("repaired winner rechecked",true,c.prepared_content.get("ok",false) and old != c.prepared_content.ticket)
	return true

func _stock() -> void:
	var demo := read("definition","packs/dfu#quest-001")
	check("stock demo accepted",true,demo.ok)
	var juggle := read("inspect","packs/dfu#quest-000")
	check("juggle inspection only",true,not juggle.value.validated and juggle.value.issues[0].line == 12)
	var journal := read("inspect","packs/dfu#quest-002")
	check("name mismatch without alias",true,journal.value.metadata.name == "__DEMO02" and journal.value.issues.any(func(e: Dictionary): return e.code == "mismatch"))
	var custom := read("inspect","packs/dfu#quest-088")
	check("CUSTOM01 unsupported line",true,not custom.value.validated and custom.value.issues.any(func(e: Dictionary): return e.get("command") == "pc"))
	var list := read("list","packs/dfu#questlist-dfu")
	check("CUSTOM01 remains listed","packs/dfu#quest-088",list.value.entries.CUSTOM01.quest)
	check("classic entries intact",187,read("list","packs/dfu#questlist-classic").value.entries.size())
	check("unsupported row never silently dropped","unavailable",Q.pool(_registry,_ticket,[A,{"list":"packs/dfu#questlist-dfu","entry":"CUSTOM01"}]).kind)
	var index: RefCounted = _registry._adapters[Inputs.DOMAIN].adapter._quests
	_audit.observations.catalog = {"validated":index._definitions.keys(),"inspected":index._inspection.size(),"commands":index._commands.declarations.size()}

func _overlays() -> void:
	var list: Dictionary = read("list",LIST).value
	check("B patch and loose winner",["Loose",4,"M"],[list.entries.first.values.notes,list.entries.first.values.minReq,list.entries.first.values.membership])
	check("field provenance",["@loose","night.pack"],[list.fields["entry/first/notes"].provider,list.fields["entry/first/minReq"].provider])
	check("explicit replacement",["Night"],read("definition",PACK+"#after").value.model.messages["77"])
	check("same filename independent origins",["Moonlight"],read("definition",OTHER).value.model.messages["12"])
	for pair in [[[A,A2,B],2],[[A,B],2],[[A2,B],2],[[B],1],[[],0]]:
		check("eligible "+str(pair[0]),pair[1],Q.pool(_registry,_ticket,pair[0]).slots.size())
	check("qualifying sources preserved",[A,A2],Q.pool(_registry,_ticket,[A,A,A2,B]).slots[0].sources)

func timing_fixtures(body: Dictionary) -> void:
	var header := "QuestFormat: 1\nQuest: Trial\nStart: giverless deferred repeat\nQRC:\nMessage: 1\nRetired.\n\nQBN:\n"
	var child := "variable done\ntask $entry entry\noperation @quest:set@1 done"
	var parent := "variable yes\nvariable no\nvariable unavailable\nending abandoned 1\ntask $entry entry\noperation @quest:link@1 packs/lantern.pack#"
	var yes := " yes no unavailable"
	var gate := "Clock due 00:01 activation\nItem stamp exact dfu-item-000\nvariable late\ntask deliver rising\ncondition @quest:before@1 due\noperation @quest:give@1 stamp\noperation @quest:end@1\ntask due deadline\noperation @quest:set@1 late"
	var scripts := {
		"watch":parent+"watching continue"+yes,
		"watching":"variable found\ntask wait rising\ncondition @quest:when@1 found\noperation @quest:end@1",
		"reader":"variable found\ntask find rising\ncondition @quest:has-category@1 plate 3\noperation @quest:set@1 found",
		"protected":child,"retire":"ending abandoned 1\n"+child,
		"continue":parent+"protected continue"+yes,
		"cancel":parent+"retire cancel"+yes,
		"refused":parent+"protected cancel"+yes,
		"handoff":gate,
		"overdue":"variable finished\nvariable rang\nClock first 00:01 activation\nClock second 00:03 activation\nClock third 00:05 activation\nClock exit 00:07 activation\nevery bell 2 replay 4\ntask first deadline\noperation @quest:say@1 1\ntask third deadline\noperation @quest:set@1 finished\noperation @quest:clear@1 rang\ntask second deadline\noperation @quest:clear@1 finished\ntask bell recurring\noperation @quest:set@1 rang\ntask exit deadline\noperation @quest:fail@1",
		"once":"task $entry entry\noperation @quest:fail@1",
		"consumed":parent+"once continue"+yes,
		"change":"Clock sooner 00:01 activation\nClock later 00:02 activation\nClock added 00:02\ntask sooner deadline\noperation @quest:stop-clock@1 later\noperation @quest:start-clock@1 added\ntask later deadline\noperation @quest:fail@1\ntask added deadline\noperation @quest:fail@1",
		"window":"variable visited\ntask visit rising\ncondition @quest:window@1 811 812\noperation @quest:set@1 visited",
		"cooldown":"Clock cooldown 00:01 activation\nvariable ready\ntask cooldown deadline\noperation @quest:set@1 ready\ntask next rising\ncondition @quest:when@1 ready\noperation @quest:restart-clock@1 cooldown\noperation @quest:clear@1 ready\noperation @quest:schedule@1 packs/lantern.pack#child"
	}
	for id in scripts:
		var text: String = header+scripts[id]
		if id=="once": text = text.replace("deferred repeat","deferred once")
		body.entries.append({"id":id,"value":Inputs.from_text("quest",text).value})

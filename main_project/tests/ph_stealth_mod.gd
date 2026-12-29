extends "res://tests/ph_back_room_mod.gd"
## A distant bat rolls before both orcs. Only the first profile supplies the amount.
const EAST := "east-observer"
const VALUE := "practice.json"

func expected_actor(marker: String) -> String:
	return "dungeon-orc" if marker == "00000" else EAST

func amount(value: Variant) -> void:
	file(package_dir+"/"+VALUE,"npc.sensing","policies",[mod_row("stock",{"practice_amount":value})],"patch")

func install_overrides(mods: RefCounted) -> void:
	package_dir = mods.root.path_join("Mods/Junction")
	var package: Dictionary = manifest(PACKAGE)
	package.capabilities = ["data.npc-archetypes-v1","data.npc-sensing-v1"]
	package.content = ["actors.json","east.json","south.json",VALUE]
	write(package_dir+"/mod.json",JSON.stringify(package))
	var catalog := {}
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json")).entries:
		catalog[entry.id] = entry.value
	var east: Dictionary = catalog["dungeon-orc"].duplicate(true)
	east.sensing = EAST
	var actors_added := [mod_row(EAST,east)]
	var path: String = mods.root.path_join("Overrides/border-layout.json")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for source: Dictionary in layout.entries[0].value.data.population.sources:
		var marker: String = source.record.trim_prefix("record-")
		if source.placement != "placement-00004" or marker not in PAIR: continue
		var profile: Dictionary = catalog["ground-melee-baseline"].duplicate(true)
		profile.correlation = "source"
		profile.candidates = [{"archetype":expected_actor(marker),"weight":1}]
		source.selection.id = "junction-"+marker
		actors_added.append(mod_row(source.selection.id,profile))
	write(path,JSON.stringify(layout))
	file(package_dir+"/actors.json","npc.archetypes","catalog",actors_added)
	file(package_dir+"/south.json","npc.archetypes","catalog",[mod_row("dungeon-orc",{"sensing":EAST})],"patch")
	file(mods.root.path_join("Overrides/language.json"),"npc.archetypes","catalog",[mod_row("dungeon-orc-body",{"language":"none"})],"patch")
	var sense: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	sense.practice_amount = 7
	sense.stealth_minutes = 5
	file(package_dir+"/east.json","npc.sensing","policies",[mod_row(EAST,sense)])
	amount(101 if stage == "stealth-invalid" else 2)
	if stage == "stealth-loose":
		file(mods.root.path_join("Overrides/zero.json"),"npc.sensing","policies",[mod_row("stock",{"practice_amount":0})],"patch")
	mods.rescan()
	mods.edit(PACKAGE,"toggle")

func invalid() -> void:
	var defs: RefCounted = host.controller.providers.definitions
	observations.rejections = []
	for replacement in ["2",2]:
		var failed: Dictionary = host.controller.prepared_content
		observations.rejections.append(failed.get("issues",[]))
		check("invalid policy unpublished",true,not failed.ok and defs._active.is_empty() and core.enemies._actors.is_empty())
		if failed.ok: return
		var attributed := false
		for issue: Dictionary in failed.get("issues",[]):
			if issue.kind != "invalid" or not issue.omittable: continue
			var source: Variant = JSON.parse_string(issue.source)
			if source is Dictionary and source.file == VALUE and "cadence" in issue.reason: attributed = true
		check("bad practice amount identifies the patch",true,attributed)
		amount(replacement)
		host.controller.mods.rescan()
		host.controller.check_content()
	check("corrected policy prepares",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return
	host.controller.continue_to_menu("run")
	host.render()
	shell.synchronize_startup()
	check("corrected publication locks",true,host.controller.mods.locked and defs.query("npc.sensing","policies","stock").record.value.practice_amount == 2)

func encounter() -> void:
	var loose := stage == "stealth-loose"
	var expected := 0 if loose else 2
	var defs: RefCounted = host.controller.providers.definitions
	var ticket: int = defs.content_ticket()
	var policy: Dictionary = defs.query("npc.sensing","policies","stock").record
	var other: Dictionary = defs.query("npc.sensing","policies",EAST).record
	check("retained identity and field provider",[PACKAGE,"@loose" if loose else PACKAGE,expected],
		[other.identity.package,policy.fields.practice_amount.provider,int(policy.value.practice_amount)])
	check("locked during play",[true,false,ticket],[host.controller.mods.locked,host.controller.mods.rescan().ok,defs.content_ticket()])
	check("Rest character", "vanilla-ranked-v1",core.actors._actors[core.player_actor].record.progression.policy.mode)
	if loose: await tick(1,STEP)
	else: await save_stealth()
	var state := stealth_state()
	if state.is_empty(): check("settled mixed profiles",true,false); return
	var minute := int(core.calendar.query().timestamp/60000.0)
	var bat := ""
	for source: Dictionary in core.world.population.state.sources.values():
		if source.identity.placement == "placement-00001" and source.identity.record == "record-00111" and source.get("archetype") == "dungeon-bat":
			bat = source.actor
	var observers := [bat,actors[0],actors[1]]
	var rolling := []
	for id: String in state.sensing.tracks:
		if state.sensing.tracks[id].get(core.player_actor,{}).get("stealth",{}).has("roll"): rolling.append(id)
	rolling.sort()
	check("all rolling observers in stable order",observers,rolling)
	if observers != rolling: return
	var rolls := {}
	for actor: String in observers:
		var t: Dictionary = state.sensing.tracks[actor][core.player_actor]
		rolls[actor] = t.stealth
		check("covered genuine player roll "+actor,true,t.stealth.get("minute") == minute and t.observation.get("sense") == "stealth-clue")
	observations.rolls = rolls
	observations.fields = [policy.fields.practice_amount,other.fields.practice_amount]
	check("actual mixed observer amounts",[expected,7,7],observers.map(func(id): return int(core.sensing._profiles[id].practice_amount)))
	check("first observer controls even zero and both copies release",[expected,minute+1,minute+1,{},{}],
		[state.practice,state.sensing.practice_cursor,core.actors._actors[core.player_actor].record.stealth_practice_cursor,core.sensing._practice_pending,core.actors._perception_pending])
	check("stable stock roll sequence",[46,41,22],observers.map(func(id): return rolls[id].roll.roll))
	# South now has hearing. The bat can roll again within the east orc's window.
	for seconds in [10,20]:
		var packet: Dictionary = core.calendar_interval(shell,seconds*1000000000)
		check("settled controlled time",true,core.calendar.ordinary(shell,packet).ok)
		await tick(1,STEP)
		var now := stealth_state()
		var new_window: bool = seconds == 20
		var current := minute+(6 if new_window else 2)
		check("east five-minute window "+str(seconds),[current if new_window else minute,current,expected*(3 if new_window else 2),current+1,current+1],
			[now.sensing.tracks[actors[1]][core.player_actor].stealth.minute,now.sensing.tracks[bat][core.player_actor].stealth.minute,
			now.practice,now.sensing.practice_cursor,core.actors._actors[core.player_actor].record.stealth_practice_cursor])

extends RefCounted
const Q = preload("res://scripts/quest/definition_catalog.gd")
const Inputs = preload("res://scripts/data/faction_quest_inputs.gd")
const Commands = preload("res://scripts/quest/command_registry.gd")
const Parser = preload("res://scripts/quest/definition_parser.gd")
const ROOT := "res://tests/fixtures/quest/"
const PACK := "packs/lantern.pack"
const ID := PACK+"#lantern"
const SOURCE := {"provider":"lantern.pack","file":"quests.json","version":"1.0.0"}
var _audit: RefCounted
var _indexes := {"tables":{},"names":{"LanternFollowup":PACK+"#after"},"quests":{PACK+"#after":true},"items":{"dfu-item-000":true},"categories":{"plate":true}}
var _commands := Commands.new()

func check(label: String, expected: Variant, actual: Variant) -> void:
	_audit.check(label,expected,actual)

func parse(text: String, consumer := "lantern.pack") -> Dictionary:
	return Parser.new().parse(text,Q.context(ID,{"provider":consumer,"file":"quests.json"}),_indexes,_commands)

func _rewards() -> void:
	_indexes.factions = {"packs/dfu#faction-40":true}
	var source := FileAccess.get_file_as_string("res://content/faction_quest/BlueChalk.txt")
	check("stock settlement",[],parse(source).issues)
	for pair in [["wages gold","blade gold"],["fixed 12","fixed -1"],["fixed 12","fixed 2147483648"],
			["fixed 12","ranged 7 2"],["fixed 12","fixed 1.5"],["issuer 1","person:nobody 1"],
			["issuer 1","packs/dfu#void 1"],["issuer 1","issuer 1 after=blade"],["iron","iron after=blade"],
			["gold player","gold bank"],["6 -","0 -"],["6 -","6 - post"],["1 iron","1 iron after=missing"],
			["issuer 1","issuer -5 when=wages:paid"],["gold player fixed 12","pay issuer 12 coins 0"],
			["gold player fixed 12","membership issuer 1"],["@quest:reward@1","@quest:reward@2"],
			["success 1004 collect","success 1004"],["success 1004 collect","failure 1004 collect"],["issuer 1","current-region 5"]]:
		var bad := source.replace(pair[0],pair[1])
		if pair[1]=="6 - post": bad = bad.replace("1 iron","1 iron after=shafts")
		check("reward rejection "+pair[1],false,parse(bad).ok)
	var plan := "pay issuer 7 tender 1\nreward-v1 inspection fee gold player fixed 1 when=wages:paid\nreward-v1 inspection cancel standing issuer -1 when=wages:refused\nreward-v1 inspection broke standing issuer -2 when=wages:unpaid"
	check("distinct alternatives",[],parse(source.replace("gold player fixed 12",plan)).issues)

func exercise(audit: RefCounted) -> void:
	_audit = audit
	var scripts := {}
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Inputs.ROOT+"profile.json"))
	for row: Dictionary in profile.resources:
		if row.legacy not in ["__DEMO01","__DEMO02","__DEMO03","CUSTOM01","Quests-StaticMessages","Quests-GlobalVars","Quests-Factions","Quests-Places","Quests-Foes"]: continue
		var text := FileAccess.get_file_as_string(Inputs.ROOT+row.file)
		var checked := Inputs.from_text(row.kind,text)
		check("source "+row.id,true,checked.ok)
		if not checked.ok: return
		if row.kind == "table": _indexes.tables[row.legacy] = JSON.parse_string(JSON.stringify(checked.value.data))
		else: scripts[row.legacy] = text
	check("selected sources",[4,5],[scripts.size(),_indexes.tables.size()])
	if scripts.size() != 4 or _indexes.tables.size() != 5: return
	_rewards()
	_actions()
	_prompts()
	var demo := parse(scripts.__DEMO02)
	check("legacy demo",[],demo.issues)
	if not demo.ok: return
	var native := parse("QuestFormat: 1\nQuest: Hats\nQRC:\nMessage: 1010\nWearing hat and shades\n\nQBN:\nvariable hat\nvariable shades\ntask $entry entry\noperation @quest:set@1 hat\noperation @quest:set@1 shades\ntask _HatAndShades_ legacy\ncondition @quest:when@1 hat and shades\noperation @quest:say@1 1010")
	check("native demo",[],native.issues)
	if not native.ok: return
	check("same complete model",demo.definition.model,native.definition.model)
	check("setvar order",["hat","shades"],demo.definition.model.tasks[0].commands.map(func(call: Dictionary): return call.args[0].value))
	check("juggle rejected at physical line",12,parse(scripts.__DEMO01).issues[0].line)
	var custom := parse(scripts.CUSTOM01)
	check("broken title available","From Dusk Till Dead",custom.metadata.title)
	check("unsupported instruction stays blocking",true,custom.issues.any(func(e: Dictionary): return e.get("command") == "pc"))
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"Lantern/quests.json"))
	var text: String = body.entries[0].value.data.text
	var integration := parse(text)
	var legacy := parse(FileAccess.get_file_as_string(ROOT+"lantern-legacy.txt"))
	check("integration fixture",[],integration.issues+legacy.issues)
	if not integration.ok or not legacy.ok: return
	check("same starts, operands, references, order and rearm",integration.definition.model,legacy.definition.model)
	check("deadline milliseconds",5400000,integration.definition.model.resources.cutoff.duration_ms)
	check("literal indentation",["  The lantern is lit."],integration.definition.model.messages["1010"])
	check("permanent table key is not a remote selector",false,parse(text.replace("graveyard","DaggerfallCity1")).ok)
	check("empty program cannot publish",false,parse("Quest: Empty\nQRC:\nQBN:").ok)
	var advisory := parse("Quest: Unused\nQRC:\nMessage: 9\nMessage\nQBN:\nvariable spare\nsay 9")
	check("advisory preserves complete program",true,advisory.ok and advisory.warnings.size() == 1 and advisory.warnings[0].line == 6 and advisory.definition.model.messages["9"] == ["Message"])
	check("used variables have no advisory",[],demo.warnings)
	for pair in [["3","-1"],["3","0"],["3","1.2"],["3","2147483648"],["3","3 trailing"],["plate","glass"],["dfu-item-000","unknown"],["remote","arbitrary"],["graveyard","graveyards"],["01:30","10:65"],["variable lit","variable lit\nvariable lit"],["operation @quest:say@1 1010","operation @quest:say@1 99"],["give@1 reward","give@1 host"],["and not prior","and not"],["start-clock@1","start-clock@2"],["operation @quest:set","condition @quest:set"],["#after","#missing"],["QuestFormat: 1","QuestFormat: 2"],["global-00","global-64"],["operation @quest:fail@1","operation @quest:fail@1\njuggle"]]:
		var broken := parse(text.replace(pair[0],pair[1]))
		check("reject "+str(pair),true,not broken.ok and not broken.has("definition") and broken.issues[0].provider.provider == SOURCE.provider)
	var more := parse(String.chr(0xfeff)+"- heading\r\nQuest: More\r\nQRC:\r\nQBN:\r\nsay 91\r\n  juggle 4\r\nsetvar later\r\nvariable later")
	check("independent errors, forward symbol",2,more.issues.size())
	check("physical BOM/comment span",true,more.issues.any(func(e: Dictionary): return e.line == 6 and e.column == 3 and e.code == "unsupported"))
	check("explicit optional typed operation",true,parse(text.replace("operation @quest:say","optional operation @quest:say")).ok)
	check("optional cannot hide unknown",false,parse(text.replace("operation @quest:say","optional operation @quest:unknown")).ok)
	check("quantity accepts integral digits only",false,parse(text.replace("plate 3","plate +3")).ok)
	check("bad tail after valid legacy instruction",false,parse("Quest: Bad\nQRC:\nQBN:\nend quest\njuggle 5 apples").ok)
	check("malformed predicate rejected",false,parse("Quest: Bad\nQRC:\nQBN:\nvariable x\nwhen x and").ok)
	check("forward message and variable",true,parse("Quest: Wait\nQRC:\nMessage: 5\n ready\n\nQBN:\nsetvar later\nsay 5\nvariable later").ok)
	check("native explicit role required",false,parse(text.replace("operation @quest:give@1 reward","give pc reward")).ok)
	_factions(audit.host.controller.providers.definitions)
	_resource_cases()
	_sites()
	_providers()
	_lists(audit.host.controller.providers.definitions,body)
	_story_cases(audit.host.controller.providers.definitions)
	audit.observations.quest_complete = true

func _prompts() -> void:
	var legacy := "Quest: Bell\nQRC:\nMessage: 55\n%pcn, ask _host_.\n\nQBN:\nPerson host group Questor male\nvariable done\nprompt 55 yes ring no quiet\nring task:\nsetvar done\nquiet task:\nclear done"
	var native := "QuestFormat: 1\nQuest: Bell\nQRC:\nMessage: 55\n{player:string:plain}, ask {resource.host:string:plain}.\n\nQBN:\nPerson host group Questor male\nvariable done\ntask $entry entry\noperation @quest:prompt@1 55 yes ring no quiet\ntask ring legacy\noperation @quest:set@1 done\ntask quiet legacy\noperation @quest:clear@1 done"
	var a := parse(legacy)
	var b := parse(native)
	check("prompt admission",[],a.issues+b.issues)
	if a.ok and b.ok:
		check("same task binding",a.definition.model.tasks,b.definition.model.tasks)
		check("same resolved macros",a.definition.model.templates,b.definition.model.templates)
	check("unknown import fails entire definition",false,parse(legacy.replace("%pcn","%execute")).ok)
	check("import button aliases",true,parse(legacy.replace("prompt 55 yes ring no quiet","promptmulti 55 3:ring ring 4:quiet quiet")).ok)
	check("duplicate answer rejected",false,parse(native.replace("prompt@1 55 yes ring no","promptmulti@1 55 ring ring ring")).ok)
	check("target lost",false,parse(native.replace("yes ring","yes missing")).ok)
	check("empty variant keeps IDs",["0","2"],parse(native.replace(".\n\nQBN:",".\n<--->\n<--->\nAnother.\n\nQBN:")).get("definition",{}).get("model",{}).get("templates",{}).get("55",{}).keys())
	check("unknown declaration",false,parse(native.replace("resource.host","resource.other")).ok)
	check("unavailable speaker",false,parse(native.replace("QRC:","Start: giverless deferred repeat\nQRC:").replace("player:string","speaker:string")).ok)

func _factions(registry: RefCounted) -> void:
	var cases = load("res://tests/quest_fact_cases.gd")
	var text := FileAccess.get_file_as_string(ROOT+"standing.txt")
	check("standing script",true,parse(text).ok)
	for swap in [["standing@1 0","standing@1 2.5"],["reaction@1 -20","reaction@1 -2147483649"],["required deferred","giverless deferred"],["Person sender giver",'Person sender bound {"slot":"packs/inn.staff#assistant"}']]:
		check("reject "+swap[1],false,parse(text.replace(swap[0],swap[1])).ok)
	var zip := {"provider":"night.pack","file":"rules.json","version":"1.0.0"}
	var patch := {"domain":Inputs.DOMAIN,"path":PACK,"operation":"patch","entries":[{"id":"chapter","value":{"fact_v1":{"normalize":false}}}]}
	var source := {"domain":Inputs.DOMAIN,"path":PACK,"operation":"add","entries":cases.additions()}
	for target in ["absent","standing","neighbor"]:
		source.entries[1].value.data.parent.id = target
		var initial := _apply(registry,{},source)
		if not initial.ok:
			check("valid envelope",true,false)
			return
		var edited: Dictionary = registry.apply_contribution(initial.resources,JSON.stringify(patch).to_utf8_buffer(),zip)
		check("dependent policy",true,edited.ok)
		if not edited.ok: return
		var graph := Inputs.graph(edited.resources)
		if target!="neighbor":
			check("original reference source "+target,true,not graph.ok and graph.issues[0].provider.provider=="lantern.pack" and graph.issues[0].field=="data" and graph.issues[0].code==("missing" if target=="absent" else "wrong_kind"))
			continue
		var index := preload("res://scripts/fact/catalog.gd").new()
		var records := Inputs.catalog(edited.resources)
		check("repair preserves override",true,graph.ok and index.build(records,graph,{}).is_empty() and index.exempt.has(cases.ISSUER) and records[cases.ISSUER].fields.fact_v1.provider=="night.pack")
		var removal := {"domain":Inputs.DOMAIN,"path":PACK,"operation":"replace","entries":[source.entries[1]]}
		var replacement: Dictionary = registry.apply_contribution(initial.resources,JSON.stringify(removal).to_utf8_buffer(),zip)
		check("broken target tracked",true,replacement.ok and Inputs.graph(replacement.resources).issues[0].target_provider.get("provider")=="night.pack")
		for invalid in [{"normalize":0},{"guild":{"group":"a","variant":"b","skills":["axe","axe"],"rows":[[0,22,4]]}},{"guild":{"group":"a","variant":"b","skills":["axe","archery"],"rows":[[0,22,4],[-1,23,5]]}},{"unknown":true}]:
			var bad := patch.duplicate(true)
			bad.entries.append({"id":"neighbor","value":{"fact_v1":invalid}})
			check("late invalid policy atomic",true,not registry.apply_contribution(initial.resources,JSON.stringify(bad).to_utf8_buffer(),zip).ok and not Inputs.catalog(initial.resources)[cases.ISSUER].value.fact_v1.has("normalize"))
	for problem in ["alias","cycle","roles","missing","bounds","provider"]:
		var rows: Array = cases.additions().slice(0,2)
		var required := {}
		match problem:
			"alias":
				for row in rows: row.value.mappings = ["faction:10"]
			"cycle": rows[0].value.data.parent = Inputs.ref(PACK,"chapter")
			"roles","missing":
				required["people/"+cases.REGION] = cases.ISSUER
				if problem=="roles":
					for row in rows: row.value.data.metadata = {"type":15,"name":"Same","sgroup":0,"ggroup":4,"region":18}
			"bounds": rows[0].value.data.defaults.rep = -101
			"provider": rows[0].value.fact_v1 = {"provider":PACK+"#absent"}
		var input := _apply(registry,{},source.merged({"entries":rows},true))
		var graph := Inputs.graph(input.resources)
		var issues: Array = graph.issues if not graph.ok else preload("res://scripts/fact/catalog.gd").new().build(Inputs.catalog(input.resources),graph,required)
		check("reject "+problem,true,not issues.is_empty() and (problem!="roles" or issues.size()==2))

func _resource_cases() -> void:
	var text := FileAccess.get_file_as_string(ROOT+"dispatch.txt")
	var policy := {"categories":{"plate":{}}}
	var lookup := Q._indexes({},{"item.construction:profiles":{"records":{"policy":{"value":policy}}}})
	check("fixed categories supplement policy without editing it",true,lookup.categories.has_all(["weapon","neutral","plate"]) and policy.categories.keys()==["plate"])
	_indexes.slots = {"packs/inn.staff#clerk":{"room":[],"record":"record-00661"}}
	_indexes.profiles = {"book-0":{"value":{"kind":"template","type":"book","styles":{"neutral":{}}}}}
	check("explicit roles",[],parse(text).issues)
	for pair in [["#clerk","#missing"],["book-0","missing"],["quantity\":1","quantity\":0"],["permanent","delete"],["block","unknown"],["letter recipient","letter sender"],["consume talk","observe talk"],["cleanup item",""]]:
		check("binding rejected "+pair[0],false,parse(text.replace(pair[0],pair[1])).ok)
	var exchange := FileAccess.get_file_as_string(ROOT+"exchange.txt")
	check("explicit forfeit",[],parse(exchange).issues)
	check("no implicit loss",false,parse(exchange.replace(',"loss":"replace"',"")).ok)
	check("unknown loss",false,parse(exchange.replace("replace","guess")).ok)
	check("unknown permission",false,parse(exchange.replace('"loss"', '"sell":true,"loss"')).ok)
	var replacement := FileAccess.get_file_as_string(ROOT+"deputy.txt")
	check("unknown successor",false,parse(replacement).ok)
	_indexes.slots["packs/inn.staff#clerk"].successors = {"deputy":{}}
	check("service authorization separate",false,parse(replacement).ok)
	check("nonprovider successor",[],parse(replacement.replace("true","false")).issues)
	var reordered := text.replace("Person sender giver\n","").replace("Item letter","Person sender giver\nItem letter")
	check("selector independent of declaration order",parse(text).definition.model.resources,parse(reordered).definition.model.resources)
	var ordinary := text.replace('{"source":"grant","profile":"book-0","quantity":1,"use":"block","ending":"permanent"}','{"match":"category","key":"plate","quantity":2,"partial":false}').replace("task $entry entry\noperation @quest:give@1 letter","")
	check("typed ordinary matches",[],parse(ordinary).issues)
	check("unknown category",false,parse(ordinary.replace("plate","gold")).ok)

func _sites() -> void:
	const Sites = preload("res://scripts/quest/site_bindings.gd")
	var text := FileAccess.get_file_as_string(ROOT+"gate.txt")
	var parsed := parse(text)
	check("typed place and event",[],parsed.issues)
	if not parsed.ok: return
	for pair in [['"capacity":2','"capacity":0'],['"scope":"fixed"','"scope":"world"'],['"role":"item"','"role":"arrival"'],['"record-00144"','null'],['@quest:enter@1','@quest:enter@2']]:
		check("place rejection "+pair[1],false,parse(text.replace(pair[0],pair[1])).ok)
	var repl := {"mode":"replace"}
	var report := {"owner":"NPC","slot":repl,"occupant":"original","revision":1,"free":true,"defeated":false,"looted":false,"reserved":false}
	check("replacement requires typed facts",true,Sites.status(repl,report)=="free" and Sites.status(repl,report.merged({"owner":true},true))=="invalid" and Sites.status(repl,report.merged({"slot":true},true))=="invalid")
	check("temporary obstruction","blocked",Sites.status(repl,report.merged({"free":false},true)))
	check("defeated takes precedence","invalid",Sites.status(repl,report.merged({"free":false,"defeated":true},true)))
	check("typed imported exterior",true,parse("Quest: Outside\nQRC:\nQBN:\nvariable reached\narrive task:\nwhen pc enters hamlet\nsetvar reached").ok)
	check("late import trigger refused",false,parse("Quest: Outside\nQRC:\nQBN:\nvariable reached\narrive task:\nsetvar reached\nwhen pc enters hamlet").ok)
	check("ignored placement refused",false,parse(text.replace('"kind":"dungeon"','"kind":"settlement","placement":"first"')).ok)
	check("wrong type command refused",false,parse(text.replace("@quest:enter@1 keep","@quest:enter-type@1 dungeon 255")).ok)
	var home := {"id":"a","region":"x"}
	for dest in [home,{"id":"b","region":"x"},{"id":"c","region":"y"}]:
		check("default scope "+dest.id,dest.id=="b",Sites.accepts({"scope":"remote"},dest,home))
		check("cross region "+dest.id,dest.id=="c",Sites.accepts({"scope":"cross"},dest,home))
	var slot := {"mode":"marker","capacity":1,"placement":"first","record":"item"}
	var row := {"site":"a","layout":"hall","room":[],"exclusive":false,"options":{"parcel":[slot]}}
	var first := Sites.reserve(row,[])
	check("single consumption",true,not first.is_empty() and Sites.reserve(row,[first]).is_empty())
	row.options.parcel.append(slot.merged({"placement":"second"},true))
	check("repeated block ordered alternative","second",Sites.reserve(row,[first]).links.parcel.placement)
	var second := row.options.parcel[1] as Dictionary
	row.options.other = [slot]
	var assigned := Sites.reserve(row,[])
	check("backtrack for single choice",true,assigned.get("links",{})=={"parcel":second,"other":slot})
	row.exclusive = true
	check("exclusive site",{},Sites.reserve(row,[first]))

func _actions() -> void:
	var rows := []
	for line in FileAccess.get_file_as_string("res://scripts/quest/COMMANDS.md").split("\n"):
		if line.begins_with("| `@quest:"): rows.append(line.split("`")[1])
	var expected := []
	for spec in Commands.BUILTINS:
		var op: Dictionary = _commands.declarations["@quest:"+spec[0]]
		check("one handler "+spec[0],true,Commands.executable(op) and ((spec[0] in Commands.LOCAL)!=(spec[0] in Commands.EXTERNAL)))
		expected.append(op.id+"@"+str(op.version)+" "+op.role+(" "+ " ".join(op.types) if not op.types.is_empty() else ""))
	check("command inventory",expected,rows)
	check("no undeclared route",expected.size(),Commands.LOCAL.size()+Commands.EXTERNAL.size())
	var sky := FileAccess.get_file_as_string("res://content/faction_quest/SkyLedger.txt")
	check("complete ledger",[],parse(sky).issues)
	for pair in [["transport@1","transport@2"],["operation @quest:transport","optional operation @quest:transport"],
			["waive-spell-cost","waive-all"],["general waive","coordinate waive"],["brought walk","walk walk"],
			["brought walk","leave walk"],["yes depart no walk","yes walk no depart"],["road Sunny","road sunny"],
			["enter@1 road","cast@1 npc spell fire"],["enter@1 road","cast@1 player-learned effects x,x"],
			["enter@1 road","cast@1 player-learned spell x,y"],["enter@1 road","cast@1 player-learned effects x\ncondition @quest:enter@1 road"],
			["operation @quest:reward@1 report","operation @quest:reward@1 report\noperation @quest:missing@1"],
			["operation @quest:reward@1 report","operation @quest:reward@1 report\noptional operation @quest:train@1 free"]]:
		var bad := parse(sky.replace(pair[0],pair[1]))
		check("no prefix "+pair[1],true,not bad.ok and not bad.has("definition") and bad.issues[0].line>0)
	var signal_text := sky.replace("enter@1 road","cast@1 player-learned effects x,y")
	check("typed learned cast",[],parse(signal_text).issues)
	check("typed item cast",[],parse(signal_text.replace("player-learned","player-item")).issues)
	check("no mixed event source",false,parse(signal_text.replace("effects x,y","effects x,y\ncondition @quest:cast@1 player-item spell x")).ok)

# A host-only allowlist, independent of any executable package. This
# adapter can only delegate an already-authorized, exact transport cursor.
class HostPlan:
	var commands := Commands.new()
	var declaration := {"provider":"tools.pack","id":"tools.pack:passage","version":1,"role":"operation","types":["place","clock","markers","exception","task","task"],"legacy":[]}
	func install() -> bool:
		return commands.register_plan(["tools.pack","consumer.pack"],{"consumer.pack":["tools.pack"]},{"tools.pack":[declaration]}).ok
	func resolve(token: String, call: Dictionary) -> bool:
		var words := PackedStringArray(["operation",token])
		for arg in call.args: words.append(arg.value)
		var binding: Dictionary = commands.resolve(words,true,"consumer.pack")
		return binding.ok and binding.declaration==declaration and call.id=="@quest:transport" and Commands.executable(call) and declaration.types==commands.declarations[call.id].types
	func dispatch(ports: RefCounted, token: String, op: Dictionary) -> Dictionary:
		var r: RefCounted = ports.core.get_ref().quests
		if op!=r._operation or not r.transport._bound(op): return {}
		var q: RefCounted = r._instances[op.instance]
		var call: Dictionary = q.definition.model.tasks[q.state.resume].commands[0]
		if not resolve(token,call) or not ports.supports(call.id): return {}
		return r.core().provider.quest_transfer(r,op)

func _providers() -> void:
	var decl := {"provider":"tools.pack","id":"tools.pack:ring","version":2,"role":"operation","types":["quantity"],"legacy":["ring","say"]}
	var order := ["tools.pack","lantern.pack"]
	var deps := {"lantern.pack":["tools.pack"]}
	var permitted := {"tools.pack":[decl]}
	check("no duplicate dependency","duplicate_dependency",_commands.register_plan(order,{"lantern.pack":["tools.pack","tools.pack"]},permitted).kind)
	var host := HostPlan.new()
	check("host whitelist",true,host.install() and not Commands.executable(host.declaration))
	check("provider order","dependency_order",_commands.register_plan(["lantern.pack","tools.pack"],deps,permitted).kind)
	check("provider unavailable","unavailable",_commands.register_plan([],{},permitted).kind)
	check("duplicate command","duplicate",_commands.register_plan(order,deps,{"tools.pack":[decl,decl]}).kind)
	check("undeclared dependent",false,_commands.register_plan(order,{"ghost":["tools.pack"]},permitted).ok)
	for wrong in [{"provider":"other"},{"id":"other:ring"},{"role":"both"},{"version":0},{"types":["code"]}]:
		check("invalid declaration "+str(wrong),false,_commands.register_plan(order,deps,{"tools.pack":[decl.merged(wrong,true)]}).ok)
	var text := "QuestFormat: 1\nQuest: Bell\nQRC:\nQBN:\ntask $entry entry\noperation tools.pack:ring@2 4"
	check("no self registration",false,parse(text).ok)
	check("controlled declaration",true,_commands.register_plan(order,deps,permitted).ok)
	var result := parse(text)
	check("typed provider",[],result.issues)
	if not result.ok: return
	check("bound version",2,result.definition.model.tasks[0].commands[0].version)
	check("undeclared provider","undeclared",parse(text,"other").issues[0].code)
	check("wrong version",false,parse(text.replace("@2","@3")).ok)
	check("wrong role",false,parse(text.replace("operation","condition")).ok)
	check("wrong type",false,parse(text.replace(" 4"," word")).ok)
	check("legacy candidates",["@quest:say","tools.pack:ring"],parse("Quest: Bell\nQRC:\nQBN:\nsay 1").issues[0].candidates)
	check("registration closes after preparation","closed",_commands.register_plan(order,deps,permitted).kind)

func _apply(registry: RefCounted, base: Dictionary, body: Dictionary) -> Dictionary:
	return registry.apply_contribution(base,JSON.stringify(body).to_utf8_buffer(),SOURCE)

func _lists(registry: RefCounted, body: Dictionary) -> void:
	var initial := _apply(registry,{},body)
	check("example envelope",true,initial.ok)
	if not initial.ok: return
	var row: Dictionary = body.entries[2].value
	var list_key := Inputs.DOMAIN+":"+PACK
	var add := {"id":"second","op":"add","fields":{"target":Inputs.ref(PACK,"after"),"group":"FightersGuild","membership":"M","minReq":2,"flag":"0","notes":"extra"}}
	var patch := {"op":"patch","id":"second","fields":{"notes":"edited"}}
	var remove := {"op":"remove","id":"second"}
	var edits := {"list_edit_v1":[add,patch]}
	var request := {"domain":Inputs.DOMAIN,"path":PACK,"operation":"patch","entries":[{"id":"offers","value":edits}]}
	var edited := _apply(registry,initial.resources,request)
	check("ordered add and patch","",edited.get("reason",""))
	if not edited.ok: return
	var second: Dictionary = edited.resources[list_key].records.offers.value.data.rows[1].values
	check("omitted fields survive",["edited",2],[second.notes,second.minReq])
	edits.list_edit_v1 = [remove]
	var removed := _apply(registry,edited.resources,request)
	check("remove only membership",true,removed.ok and removed.resources[list_key].records.offers.value.data.rows.size() == 1 and removed.resources[list_key].records.has("after"))
	edits.list_edit_v1 = [add,patch,remove,add]
	var restored := _apply(registry,initial.resources,request)
	check("re-added row has only fresh values",true,restored.ok and restored.resources[list_key].records.offers.value.data.rows[1].values.notes == "extra" and restored.resources[list_key].records.offers.fields.has("entry/second/notes"))
	for invalid in [[patch],[remove],[add,add],[add,{"op":"patch","id":"second","fields":{"target":Inputs.ref(PACK,"lantern")}}],[add,{"op":"patch","id":"second","fields":{"notes":"x,y"}}],[{"op":"delete","id":"first"}],[]]:
		edits.list_edit_v1 = invalid
		check("invalid list operation "+str(invalid),false,_apply(registry,initial.resources,request).ok)
	request.entries[0].value = {"data":row.data}
	var replaced := _apply(registry,edited.resources,request)
	check("whole-list replacement clears overrides",true,replaced.ok and replaced.resources[list_key].records.offers.value.data.rows.size() == 1 and not replaced.resources[list_key].records.offers.fields.has("entry/second/target"))
	var alias := body.duplicate(true)
	alias.entries.append(alias.entries[0])
	var collision := _apply(registry,{},alias)
	check("duplicate quest ID rejected",true,not collision.ok and collision.get("quest") == ID and collision.get("code") == "duplicate")
	var duplicate := body.duplicate(true)
	duplicate.entries[0].value.mappings = duplicate.entries[1].value.mappings
	var mapped := _apply(registry,{},duplicate)
	var conflict: Dictionary = Inputs.graph(mapped.resources).issues[0]
	check("mapping conflict has both identities and field",true,conflict.candidates == [ID,PACK+"#after"] and conflict.field == "mappings" and conflict.provider.provider == SOURCE.provider)
	var missing: Dictionary = initial.resources.duplicate(true)
	missing[list_key].records.erase("lantern")
	missing[list_key].replacement_source = {"provider":"replacement","file":"removed.json"}
	var issue: Dictionary = Inputs.graph(missing).issues[0]
	check("removed target retains both providers",["lantern.pack","replacement"],[issue.provider.provider,issue.target_provider.provider])
	var bad := body.duplicate(true)
	bad.entries[0].value.data = Inputs.from_text("quest","Quest: Broken\nQRC:\nQBN:\njuggle 5 apples").value.data
	var raw := _apply(registry,{},bad)
	check("structural admission is separate",true,raw.ok)
	if not raw.ok: return
	var catalog := Q.new()
	var issues := catalog.prepare(Inputs.catalog(raw.resources),raw.resources,{})
	check("required juggle blocking",true,issues.size() == 1 and issues[0].command == "juggle" and issues[0].line == 4)
	for loop in [true,false]:
		var program := "Quest: Start\nQRC:\nQBN:\nstart quest LanternFollowup" if loop else "Quest: Start\nQRC:\nQBN:\nend quest"
		bad.entries[0].value.data = Inputs.from_text("quest",program).value.data
		bad.entries[0].value.mappings = ["quest:Start"]
		bad.entries[1].value.data = Inputs.from_text("quest","Quest: LanternFollowup\nQRC:\nQBN:\nstart quest Start").value.data
		raw = _apply(registry,{},bad)
		issues = Q.new().prepare(Inputs.catalog(raw.resources),raw.resources,{})
		check("automatic cycle "+str(loop),2 if loop else 0,issues.size())
	bad.entries[0].value.data = Inputs.from_text("quest","Quest: Start\nQRC:\nQBN:\njuggle 4").value.data
	var ancestor := Inputs.from_text("quest","Quest: Parent\nQRC:\nQBN:\nstart quest LanternFollowup")
	bad.entries.append({"id":"parent","value":ancestor.value})
	raw = _apply(registry,{},bad)
	if not raw.ok:
		check("ancestor fixture",true,raw.ok)
		return
	issues = Q.new().prepare(Inputs.catalog(raw.resources),raw.resources,{})
	check("rejected descendant is not a cycle",["unsupported","unavailable","unavailable"],issues.map(func(e: Dictionary): return e.code))

func _story_cases(registry: RefCounted) -> void:
	var header := "QuestFormat: 1\nQuest: Story\nQRC:\nQBN:\n"
	var def := header+"story lamp lantern.pack:lamp bool false lantern.pack,night.pack lantern.pack\ntask $entry entry\noperation @quest:write@1 lamp"
	var source := {"provider":"night.pack","file":"clock.json","version":"1.0.0","quest_dependencies":["lantern.pack"]}
	var base := {"domain":Inputs.DOMAIN,"path":PACK,"operation":"add","entries":[{"id":"source","value":Inputs.from_text("quest",def).value}]}
	var initial := _apply(registry,{},base)
	check("flag pack",true,initial.ok)
	if not initial.ok: return
	var valid := "use lamp lantern.pack:lamp read\nvariable ok\ntask t rising\ncondition @quest:when@1 lamp\noperation @quest:set@1 ok"
	for key in ["no_dependency","reader","writer","readonly","range","invalid","missing","cycle","valid","fresh"]:
		var text := valid
		match key:
			"writer": text = "use lamp lantern.pack:lamp write\ntask $entry entry\noperation @quest:unset@1 lamp"
			"readonly": text += "\noperation @quest:write@1 lamp"
			"range": text = "Clock t random 8 1 activation\ntask t deadline\noperation @quest:fail@1"
			"invalid": text = "Clock t 00:00 activation\ntask t deadline\noperation @quest:fail@1"
			"missing": text += "\noperation @quest:schedule@1 packs/lantern.pack#absent"
			"cycle": text += "\noperation @quest:schedule@1 packs/night.pack#reader"
			"fresh": text = "Person host giver\ntask t event consume talk\ncondition @quest:clicked@1 host\noperation @quest:schedule@1 packs/night.pack#reader"
		var input := {"domain":Inputs.DOMAIN,"path":"packs/night.pack","operation":"add","entries":[{"id":"reader","value":Inputs.from_text("quest",header+text).value}]}
		var winner := source.duplicate(true)
		if key=="no_dependency": winner.quest_dependencies = []
		var data: Dictionary = initial.resources
		if key=="reader":
			var private := base.duplicate(true)
			private.entries[0].value = Inputs.from_text("quest",def.replace(",night.pack","")).value
			data = _apply(registry,{},private).resources
		var raw: Dictionary = registry.apply_contribution(data,JSON.stringify(input).to_utf8_buffer(),winner)
		check("typed story contribution "+key,true,raw.ok)
		if not raw.ok: return
		input.operation = "patch"
		input.entries[0].value = {"mappings":[]}
		var patch: Dictionary = registry.apply_contribution(raw.resources,JSON.stringify(input).to_utf8_buffer(),{"provider":"@loose","file":"later.json"})
		check("unrelated patch "+key,true,patch.ok)
		if not patch.ok: return
		var issues := Q.new().prepare(Inputs.catalog(patch.resources),patch.resources,{})
		if key in ["valid","fresh"]: check("accept "+key,[],issues)
		else: check("reject at defining field "+key,true,not issues.is_empty() and issues[0].provider.file=="clock.json" and issues[0].field=="data" and issues[0].line>=5)

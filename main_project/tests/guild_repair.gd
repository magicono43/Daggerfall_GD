extends RefCounted
const Cases = preload("res://tests/quest_fact_cases.gd")
const Rules = Cases.Catalog.Rules
const Inputs = Cases.Inputs
const PACK = Cases.PACK

static func install(author, root: String,path: String,broken: bool) -> void:
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(author.ROOT+"quests.json"))
	for name in ["east","west","archive","library","seal","ink","smith","forge","anvil"]:
		var g := Cases.Catalog.Guild.duplicate(true)
		g.variant = name
		g.group = "historians"
		g.rules = {"base":Rules.BASE}
		if broken:
			match name:
				"smith": g.rules.benefits = {"partners":[PACK+"missing"],"limit":1}
				"forge","anvil": g.rules.benefits = {"partners":[PACK+("forge" if name=="anvil" else "anvil")],"limit":2}
				"east": g.rules.requires = {"admit":[PACK+"missing","rank-0"]}
				"west": g.rules.requires = {"admit":[PACK+"east","absent"]}
				"library": g.rules.requires = {"rank-1":[PACK+"archive","rank-2"]}
				"archive": g.rules.requires = {"admit":[PACK+"library","rank-1"]}
				"seal","ink":
					g.rules.recruit = {"weights":{"theft":2},"threshold":2,"minutes":5,"retry":-1,"context":"town","quest":PACK+("lantern" if name=="seal" else "missing")}
		body.entries.append(Cases.entry(name,"",0,{"guild":g}))
	var source := FileAccess.get_file_as_string("res://content/faction_quest/BlueChalk.txt")
	body.entries.append({"id":"bad-target","value":Inputs.from_text("quest",source).value})
	if broken:
		var list: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nChair,historians,N,0,0,Chair").value
		list.data.targets = {"Chair":Inputs.ref("packs/dfu","cold-draft")}
		body.entries.append({"id":"chairs","value":list})
	author.write(path,JSON.stringify(body))
	if not broken: return
	var zip: Dictionary = author.manifest("night.pack")
	zip.dependencies = [{"id":"lantern.pack"}]
	zip.capabilities = ["data."+Inputs.VERSION]
	zip.content = ["name.json"]
	var label: Dictionary = Cases.entry("east","",0).value.data
	label.metadata.name = "Night school"
	author.archive(root.path_join("Mods/Night.zip"),{"mod.json":JSON.stringify(zip),"name.json":author.patch([{"id":"bad-target","value":{"mappings":[]}},{"id":"east","value":{"data":label}},{"id":"smith","value":{"data":label}},
		{"id":"chairs","value":{"list_edit_v1":[{"id":"Chair","op":"patch","fields":{"notes":"ZIP relabel"}}]}}])})

static func recover(author,c: RefCounted,path: String) -> bool:
	var a: RefCounted = author._audit
	var issues: Array = c.prepared_content.get("issues",[])
	a.observations.rejected = issues
	a.check("atomic package failure",true,c.route=="package_recovery" and not c.mods.locked and not c.menu_entered and author._registry.content_ticket()<0)
	a.check("earlier dependency writer",true,issues.any(func(v):return v.get("source")==PACK+"east" and v.get("target")==PACK+"missing" and v.provider.provider=="lantern.pack" and v.field=="fact_v1"))
	a.check("earlier partner before unrelated relabel",true,issues.any(func(v):return v.get("source")==PACK+"smith" and v.get("target")==PACK+"missing" and v.provider.provider=="lantern.pack" and v.field=="fact_v1" and v.reason=="Missing partner guild."))
	a.check("partner cycle",true,issues.any(func(v):return v.get("source") in [PACK+"anvil",PACK+"forge"] and v.reason=="Circular guild prerequisite."))
	for reason in ["Missing required guild or rank.","Circular guild prerequisite.","Incompatible initiation.","Unavailable initiation."]:
		a.check(reason,true,issues.any(func(v):return v.get("reason")==reason))
	if not a.result().ok: return false
	var old: int = c.prepared_content.ticket
	install(author,c.mods.root,path,false)
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var list: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nChair,historians,N,0,0,Chair").value
	list.data.targets = {"Chair":Inputs.ref("packs/dfu","cold-draft")}
	list.guild_v1 = {"Chair":{"outcome":{"quest":PACK+"missing","status":"success","selector":"latest"}}}
	plan.entries.append({"id":"chairs","value":list})
	var wrong: Dictionary = plan.duplicate(true)
	wrong.entries.append(Cases.entry("rogue","",0,{"guild":Cases.Catalog.Guild.merged({"offers":{"target":PACK+"unknown"}})}))
	for spec in [["Audience","F",0,0],["Once","N",0,1],["Threshold","N",101,0]]:
		var invalid: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nBad,historians,"+spec[1]+","+str(spec[2])+","+str(spec[3])+",Bad").value
		invalid.data.targets = {"Bad":Inputs.ref("packs/dfu","cold-draft")}
		invalid.guild_v1 = {"Bad":{}}
		wrong.entries.append({"id":spec[0].to_lower(),"value":invalid})
	var script := FileAccess.get_file_as_string("res://content/faction_quest/ColdDraft.txt").replace("@quest:end@1","demo.pack:missing@1")
	wrong.entries.append({"id":"unsupported","value":Inputs.from_text("quest",script).value})
	var unbound := FileAccess.get_file_as_string("res://content/faction_quest/ColdDraft.txt").replace("QBN:","QBN:\ncleanup topic")
	wrong.entries.append({"id":"topic","value":Inputs.from_text("quest",unbound).value})
	var unavailable: Dictionary = list.duplicate(true)
	unavailable.data.targets.Chair = Inputs.ref("packs/lantern.pack","topic")
	unavailable.guild_v1.Chair = {}
	wrong.entries.append({"id":"topic-list","value":unavailable})
	var source := FileAccess.get_file_as_string("res://content/faction_quest/BlueChalk.txt")
	var rejected := {"after-valid":["operation @quest:reward@1 inspection","operation @quest:reward@1 inspection\noptional operation @quest:train@1 free"],"duplicate":["wages gold","blade gold"],"negative":["fixed 12","fixed -1"],
		"cycle":["1 iron","1 iron after=blade"],"duplicate-guild":["standing issuer 1","membership issuer 1"],
		"handler":["@quest:reward@1","@quest:reward@2"],"bad-target":["issuer 1","packs/dfu#void 1"]}
	for key in rejected:
		var bad: Dictionary = Inputs.from_text("quest",source.replace(rejected[key][0],rejected[key][1])).value
		if key=="bad-target":
			for entry in wrong.entries:
				if entry.id==key: entry.value = bad
		else: wrong.entries.append({"id":key,"value":bad})
	author.write(path,JSON.stringify(wrong))
	if not author.press("Retry"): return false
	await a.wait_route()
	var failures: Array = c.prepared_content.get("issues",[])
	a.observations.guild_rejected = failures
	a.check("atomic guild offer rejection",true,c.route=="package_recovery" and not c.mods.locked and author._registry.content_ticket()<0 and author._registry._adapters[Inputs.DOMAIN].adapter._quests==null)
	for key in ["chairs","rogue","audience","once","threshold","unsupported","topic"]+rejected.keys():
		a.check("responsible offer source "+key,true,failures.any(func(v):return v.get("source")==PACK+key and v.provider.provider=="lantern.pack"))
	a.check("broken target owns data before ZIP overlay",true,failures.any(func(v):return v.get("source")==PACK+"bad-target" and v.get("target")=="packs/dfu#void" and v.field=="data" and v.provider.provider=="lantern.pack"))
	if not a.result().ok: return false
	list.guild_v1.Chair.outcome.quest = "packs/dfu#blue-chalk"
	var incompatible := plan.duplicate(true)
	incompatible.entries.append({"id":"impossible","value":Inputs.from_text("quest",source.replace("1 iron","2 iron")).value})
	var observer := "QuestFormat: 1\nQuest: Signal\nStart: giverless deferred repeat\nQRC:\nQBN:\ntask fire event\ncondition @quest:cast@1 player-learned spell absent\noperation @quest:end@1"
	for row in incompatible.entries:
		if row.id=="bad-target": row.value = Inputs.from_text("quest",observer).value
	incompatible.entries.append({"id":"unknown-effect","value":Inputs.from_text("quest",observer.replace("spell absent","effects absent")).value})
	author.write(path,JSON.stringify(incompatible))
	if not author.press("Retry"): return false
	await a.wait_route()
	var invalid: Array = c.prepared_content.get("issues",[])
	a.observations.incompatible = invalid
	for key in ["bad-target","unknown-effect"]:
		a.check("original MAGIC writer "+key,true,invalid.any(func(v):return v.get("source")==PACK+key and v.get("target")=="absent" and v.get("command")=="@quest:cast" and v.provider.provider=="lantern.pack" and v.line>0))
	a.check("no prefix with incompatible weapon",true,c.route=="package_recovery" and not c.mods.locked and author._registry.content_ticket()<0 and invalid.any(func(v):return v.get("source")==PACK+"impossible" and v.get("expected")=="Incompatible reward item"))
	if not a.result().ok: return false
	author.write(path,JSON.stringify(plan))
	if not author.press("Retry"): return false
	await a.wait_route()
	a.check("no stale ticket",false,author._registry.reserve_commit(old,c.mods).ok)
	a.check("new validation",true,c.prepared_content.get("ok",false) and old!=c.prepared_content.ticket)
	return a.result().ok

static func validate(a,c: RefCounted) -> void:
	var index: RefCounted = c.actors.definitions
	var desk := preload("res://scripts/quest/definition_catalog.gd").read(index,index.content_ticket(),"list",PACK+"chairs")
	a.check("repaired folder with later field",true,desk.ok and desk.value.entries.Chair.values.notes=="ZIP relabel")
	var m: RefCounted = c.factions.membership
	var q: Dictionary = m.qualify(c.gates.session,PACK+"east")
	a.check("ZIP relabel survives folder repair",true,q.ok and q.name=="Night school" and q.variant=="east" and m.qualify(c.gates.session,PACK+"smith").name=="Night school")
	var g := Cases.Catalog.Guild.duplicate(true)
	var rules := Rules.defaults(g)
	rules.ranks[1][0] = rules.ranks[0][0]
	for delta in [{"skills":["axe","axe"]},{"skills":["axe","unknown"]},{"rules":rules},{"rules":{"review":2}},
			{"rules":{"base":Rules.BASE,"entry":11}},{"rows":[[0,4,10]]},{"rows":[[0,22,4],[1,21,8]]}]:
		a.check("invalid policy "+str(delta.keys()),false,Cases.Catalog.policy_error({"guild":g.merged(delta,true)}).is_empty())
	var records := {}
	for name in ["pair","other"]:
		var row := Cases.entry(name,"",1,{"guild":g,"provider":PACK+"other"})
		records[name] = {"value":row.value,"fields":{},"winner":{}}
	var resources := {Inputs.DOMAIN+":packs/lantern.pack":{"records":records}}
	var catalog := Cases.Catalog.new()
	a.check("conflicting identity",true,not catalog.build(Inputs.catalog(resources),Inputs.graph(resources),{}).is_empty())

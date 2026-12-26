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
	author.write(path,JSON.stringify(body))
	if not broken: return
	var zip: Dictionary = author.manifest("night.pack")
	zip.dependencies = [{"id":"lantern.pack"}]
	zip.capabilities = ["data."+Inputs.VERSION]
	zip.content = ["name.json"]
	var label: Dictionary = Cases.entry("east","",0).value.data
	label.metadata.name = "Night school"
	author.archive(root.path_join("Mods/Night.zip"),{"mod.json":JSON.stringify(zip),"name.json":author.patch([{"id":"east","value":{"data":label}},{"id":"smith","value":{"data":label}}])})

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
	if not author.press("Retry"): return false
	await a.wait_route()
	a.check("no stale ticket",false,author._registry.reserve_commit(old,c.mods).ok)
	a.check("new validation",true,c.prepared_content.get("ok",false) and old!=c.prepared_content.ticket)
	return a.result().ok

static func validate(a,c: RefCounted) -> void:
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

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
	var work: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nLocal,Merchants,F,0,0,").value
	work.data.targets = {"Local":Inputs.ref("packs/dfu","street-watch")}
	broken.entries.append({"id":"work","value":work})
	var branch: Dictionary = load("res://tests/quest_fact_cases.gd").entry("branch","",0)
	branch.value.data.enemies = [Inputs.ref(PACK,"lost")]
	branch.value.data.metadata.type = 3
	broken.entries.append(branch)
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
	var overlay := patch([{"id":"work","value":{"list_edit_v1":[{"id":"Local","op":"patch","fields":{"minimum":-40}}]}},edit({"minReq":4,"notes":"Night"}),{"id":"lantern","value":{"mappings":[]}},{"id":"after","value":{"data":replace}}])
	var later: Dictionary = JSON.parse_string(overlay)
	later.entries.append({"id":"branch","value":{"politics_v1":{"capacity":4,"participant":{"active":true,"order":-9,"immune":true}}}})
	overlay = JSON.stringify(later)
	var csv := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,recovery,zz-Test,quest.missing,add,en,false,false,,false,Missing lantern reference"
	archive(root.path_join("Mods/Night.zip"),{"mod.json":JSON.stringify(zip),"quests.json":JSON.stringify(body),"z-override.json":overlay,"labels.csv":csv})
	write(root.path_join("Overrides/night.json"),patch([edit({"notes":"Loose"}),{"id":"work","value":{"list_edit_v1":[{"id":"Local","op":"patch","fields":{"maximum":-10,"notes":"Late"}}]}}]))
	return path

var journal_mod := false
var work := false
var standing := false
var politics := false
var regional := false
var updates := ""
var fixed_id := "fixed"
var deaths := false
var group := false
func runnable(root: String, overlays: bool, sites := false, travel := false, resources := "") -> void:
	var path := install(root,false)
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	# The detached ITEM failure participant has no RULE lease. Give its
	# quest a single eligible remote site. The real runner tests the draw.
	var controlled: Dictionary = body.entries[0].value.data
	controlled.text = controlled.text.replace("Place site remote graveyard",'Place site site {"kind":"settlement","tiers":[{"scope":"remote","sites":["packs/classic#place-04329"]}]}')
	for id: String in ["errand","return","modes","monitor","hats","courier","receipt","crossing","closing","hourglass","parent","child","route"]:
		var text := FileAccess.get_file_as_string(ROOT+"../"+id+".txt").strip_edges()
		body.entries.append({"id":id,"value":Inputs.from_text("quest",text).value})
	if journal_mod:
		var archive_text := "QuestFormat: 1\nQuest: Ledger\nDisplayName: The Watchman's Letter\nStart: required deferred repeat\nQRC:\nMessage: 1\nRead the letter.\n\nMessage: 2\nReturn the seal.\n\nMessage: 3\nThe letter was withdrawn.\n\nQBN:\nPerson host giver\nobjective 1 note\nobjective 2 note\nending abandoned 3\ntask $entry entry\noperation @quest:journal@1 1\noperation @quest:journal@1 2\noperation @quest:journal@1 1"
		body.entries.append({"id":"ledger","value":Inputs.from_text("quest",archive_text).value})
	if standing:
		var added: Array = load("res://tests/quest_fact_cases.gd").additions()
		added[2].id = fixed_id
		added[2].value.fact_v1.normalize = true
		if politics:
			added[2].value.data.allies = [Inputs.ref(PACK,"neighbor")]
		if updates!="":
			var subject := "packs/lantern.pack#harbor"
			var program: String = load("res://tests/quest_fact_cases.gd").observer()
			if updates.begins_with("mod"):
				var harbor: Dictionary = load("res://tests/quest_fact_cases.gd").entry("harbor","",0,{"region":"packs/classic#region-23"})
				harbor.value.data.metadata = {"type":7,"name":"Old Harbor","power":8,"race":0,"ruler":1,"flags":16}
				harbor.value.data.enemies = [Inputs.ref("packs/dfu","faction-201")]
				added.append(harbor)
				program = program.replace("packs/dfu#faction-201",subject).replace("declaration","succession")
			if regional:
				program = "QuestFormat: 1\nQuest: Observer\nStart: giverless deferred repeat\nQRC:\nQBN:\nvariable informed\ntask response rising\ncondition @quest:regional@1 packs/classic#region-17 persecution active packs/dfu#faction-36\ncondition @quest:transition@1 packs/classic#region-17 plague ongoing none\noperation @quest:set@1 informed"
			var control := "QuestFormat: 1\nQuest: Control\nStart: required deferred repeat\nQRC:\nQBN:\nPerson sender giver\nClock bell 23:59 activation\ntask bell deadline\noperation @quest:fail@1"
			for key in ["observer","control"]:
				added.append({"id":key,"value":Inputs.from_text("quest",program if key=="observer" else control).value})
		added.reverse()
		body.entries.append_array(added)
	if work:
		var list: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nVisit,Merchants,N,0,0,Second source").value
		list.data.targets = {"Visit":Inputs.ref("packs/dfu","street-watch")}
		body.entries.append({"id":"referral","value":list})
	if sites:
		for id in ["gate","threshold","scout","member"]:
			var script := FileAccess.get_file_as_string(ROOT+"../"+id+".txt").strip_edges()
			if id=="gate": script = script.replace('"capacity":2','"capacity":4')
			body.entries.append({"id":id,"value":Inputs.from_text("quest",script).value})
	if resources=="rdb-gate":
		var tower := FileAccess.get_file_as_string(ROOT+("../remains.txt" if deaths else "../tower.txt"))
		body.entries.append({"id":"tower","value":Inputs.from_text("quest",tower).value})
	if resources=="town-placed-quest-read":
		for key in ["copy","library","hold","cache","deputy","exchange","arsenal"]:
			var program := FileAccess.get_file_as_string(ROOT+"../"+key+".txt")
			body.entries.append({"id":key,"value":Inputs.from_text("quest",program).value})
		var dispatch := FileAccess.get_file_as_string(ROOT+"../dispatch.txt")
		body.entries.append({"id":"dispatch","value":Inputs.from_text("quest",dispatch).value})
	if sites and travel:
		add_clue(root,body)
		var temporary := 'QuestFormat: 1\nQuest: Temporary\nStart: giverless deferred repeat\nQRC:\nMessage: 1\nI returned the borrowed map.\n\nQBN:\nPlace camp site {"kind":"exterior","tiers":[{"scope":"fixed","sites":["packs/lantern.pack#words"]}],"reveal":"exact","temporary":true}\ncleanup site\nending abandoned 1\ntask $entry entry\noperation @quest:reveal@1 camp'
		body.entries.append({"id":"temporary","value":Inputs.from_text("quest",temporary).value})
	elif sites:
		var no_match := 'QuestFormat: 1\nQuest: Empty\nStart: required deferred repeat\nQRC:\nQBN:\nPlace site site {"kind":"settlement","tiers":[{"scope":"remote","sites":["packs/classic#place-04328"]}]}\nvariable seen\ntask visit event\ncondition @quest:enter@1 site\noperation @quest:set@1 seen'
		body.entries.append({"id":"empty","value":Inputs.from_text("quest",no_match).value})
		# Valid selectors and a deliberately unreachable explicit route.
		var late := FileAccess.get_file_as_string(ROOT+"../gate.txt").strip_edges().replace("Quest: Gate","Quest: Late").replace("giverless deferred repeat","required deferred once")
		late += "\nPerson host giver\nClock due route 999999 999999 1000000 1000000 1 5 cautious inn foot activation\ntask due deadline\noperation @quest:fail@1\ntask talk event consume talk\ncondition @quest:clicked@1 host\noperation @quest:set@1 arrived"
		body.entries.append({"id":"late","value":Inputs.from_text("quest",late).value})
	if not overlays:
		timing_fixtures(body)
		var text := "QuestFormat: 1\nQuest: Letter\nStart: giverless loaded repeat\nQRC:\nMessage: 1\n"
		text += "Our ships sail when the harbor bell rings. Bring this letter to the guild before we leave.\n"
		for i in 22: text += "Line "+str(i+2)+"\n"
		text += "Farewell.\n\nQBN:\ntask $entry entry\noperation @quest:say@1 1"
		body.entries.append({"id":"letter","value":Inputs.from_text("quest",text).value})
		# A required glyph absent from both fonts must not turn into an answer.
		var broken := "QuestFormat: 1\nQuest: Unreadable\nStart: giverless loaded repeat\nQRC:\nMessage: 8\nChoose "+String.chr(0x10fffd)+"\n\nQBN:\nvariable ready\ntask $entry entry\noperation @quest:prompt@1 8 yes accept no refuse\ntask accept legacy\noperation @quest:set@1 ready\ntask refuse legacy\noperation @quest:clear@1 ready"
		body.entries.append({"id":"unreadable","value":Inputs.from_text("quest",broken).value})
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
	var installed := []
	var loose := []
	if work:
		installed.append({"id":"referral","value":{"list_edit_v1":[{"op":"patch","id":"Visit","fields":{"minimum":20}}]}})
		loose.append({"id":"referral","value":{"list_edit_v1":[{"op":"patch","id":"Visit","fields":{"maximum":60}}]}})
	if standing:
		var facts = load("res://tests/quest_fact_cases.gd")
		var chapter: Dictionary = facts.entry("chapter",facts.FIGHTERS,-1).value.data
		chapter.metadata.name = "Guild clerks"
		installed.append({"id":"chapter","value":{"data":chapter}})
		var custom: Dictionary = facts.Catalog.Guild.duplicate(true)
		custom.group = "clerks"
		custom.skills = ["long-blade","axe","archery","short-blade","blunt-weapon","dodging","critical-strike","hand-to-hand"]
		custom.variant = "east"
		custom.rows = [[-1,10,10],[0,11,10]]
		loose.append({"id":"chapter","value":{"fact_v1":{"guild":custom}}})
		loose.append({"id":fixed_id,"value":{"fact_v1":{"normalize":false}}})
		if politics:
			var changed: Dictionary = source[fixed_id].duplicate(true)
			changed.allies = [{},Inputs.ref(PACK,"chapter"),Inputs.ref("packs/dfu","faction-201")]
			installed.append({"id":fixed_id,"value":{"data":changed}})
			var route := {"path":["allies"],"weight":1,"divisor":2,"round":"nearest","repeat":false}
			loose.append({"id":fixed_id,"value":{"politics_v1":{"capacity":4,"policies":{"patron":[route]}}}})
			var borders := preload("res://scripts/world/province_borders.gd").baseline()
			borders.pairs.append(["packs/classic#region-17","packs/classic#region-23"])
			write(root.path_join("Overrides/borders.json"),JSON.stringify({"domain":Inputs.DOMAIN,"path":"packs/dfu","operation":"patch","entries":[{"id":"province-borders","value":{"data":borders,"simulation_v1":{"period":1000000}}}]}))
		if updates.begins_with("mod"):
			var harbor: Dictionary = source.harbor.duplicate(true)
			harbor.metadata.name = "North Harbor"
			var actor := {"active":true,"immune":false,"bonus":20,"order":-10,"bank":"Nord","news":true}
			installed.append({"id":"harbor","value":{"data":harbor,"politics_v1":{"participant":actor}}})
			var borders := preload("res://scripts/world/province_borders.gd").baseline()
			borders.pairs.append(["packs/classic#region-17","packs/classic#region-23"])
			var update := {"battle":100,"replacement":100,"bonus_divisor":100,"minutes":30000,"ally_divisor":100}
			write(root.path_join("Overrides/borders.json"),JSON.stringify({"domain":Inputs.DOMAIN,"path":"packs/dfu","operation":"patch","entries":[{"id":"province-borders","value":{"data":borders,"simulation_v1":update}}]}))
			var bio: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/char/biography.json"))
			var banks: Dictionary = bio.entries[0].value.name_banks
			banks.Nord = [["Ul"],["ric"],["Hel"],["ga"]]
			bio.operation = "patch"
			bio.entries = [{"id":"stock","value":{"name_banks":banks}}]
			write(root.path_join("Overrides/names.json"),JSON.stringify(bio))
			var lines := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
			for channel in ["spoken","notice"]:
				lines += "text-catalog-v1,text-token-v1,hud,en,talk.politics.declaration."+channel+",add,en,false,false,first:string:plain|second:string:plain,false,The fleets of {first:string:plain} sail against {second:string:plain}.\n"
			write(root.path_join("Overrides/news.csv"),lines)
	if source.has("tower"):
		var castle: String = source.tower.text.replace("32.6,-42.2","32.6,-42.3")
		castle = castle.replace('"credit":"any"','"credit":"player"')
		installed.append({"id":"tower","value":{"data":Inputs.from_text("quest",castle).value.data}})
		castle = castle.replace("32.6,-42.3","32.6,-42.1").replace('"use":"read","ending":"reclaim","foe":"defender"','"use":"read","ending":"permanent","foe":"defender"')
		if group:
			castle = castle.replace('"target":1,"credit":"player"','"target":2,"credit":"any"').replace("fell and setDown","wounded and setDown")
		loose.append({"id":"tower","value":{"data":Inputs.from_text("quest",castle).value.data}})
	if source.has("dispatch"):
		var dispatch: String = source.dispatch.text.replace("#clerk","#assistant")
		dispatch = dispatch.replace("Person sender giver\n","").replace("Item letter","Person sender giver\nItem letter")
		installed.append({"id":"dispatch","value":{"data":Inputs.from_text("quest",dispatch).value.data}})
		dispatch = dispatch.replace('"use":"block"','"use":"read"').replace('"ending":"permanent"','"ending":"reclaim"')
		dispatch = dispatch.replace("variable received","variable received\nvariable opened\ntask read event\ncondition @quest:used@1 letter\noperation @quest:set@1 opened")
		loose.append({"id":"dispatch","value":{"data":Inputs.from_text("quest",dispatch).value.data}})
	if sites:
		var draft: String = source.threshold.text.replace('"reveal":"text"','"reveal":"partial"')
		installed.append({"id":"threshold","value":{"data":Inputs.from_text("quest",draft).value.data}})
		draft = draft.replace('"reveal":"partial","temporary":false','"reveal":"exact","temporary":true')
		draft = draft.replace('"scope":"remote","sites"','"scope":"remote","type":2,"sites"')
		loose.append({"id":"threshold","value":{"data":Inputs.from_text("quest",draft).value.data}})
		var gate: String = source.gate.text.replace('"capacity":4','"capacity":3')
		installed.append({"id":"gate","value":{"data":Inputs.from_text("quest",gate).value.data}})
		loose.append({"id":"gate","value":{"data":Inputs.from_text("quest",gate.replace('"capacity":3','"capacity":2')).value.data}})
	var files := {"story.json":JSON.stringify(night_pack)}
	if regional:
		var west := "packs/classic#region-17"
		var patch_region := {"plague":{"start":100,"guard":false,"recovery":100},
			"persecution":{"chance":100,"public":false},"crime":{"chance":0},"famine":{"start":0}}
		if updates.begins_with("mod"):
			patch_region.plague.merge({"variant":2,"temple":-2,"audience":[west,"packs/classic#region-18"]})
			patch_region.coven = "packs/dfu#faction-428"
			patch_region.burnings = {"public":false,"chance":100}
			var labels := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
			for channel in ["spoken","notice"]:
				labels += "text-catalog-v1,text-token-v1,hud,en,talk.regional.plague.beginning.2."+channel+",add,en,false,false,first:string:plain,false,The plague has reached {first:string:plain}.\n"
			write(root.path_join("Overrides/plague.csv"),labels)
		var config := {"areas":{west:patch_region}}
		if updates.begins_with("mod"): config.price_news = ["packs/classic#region-00"]
		zip.content.append("regions.json")
		files["regions.json"] = JSON.stringify({"domain":Inputs.DOMAIN,"path":"packs/dfu","operation":"patch","entries":[{"id":"province-borders","value":{"regional_v1":config}}]})
	if journal_mod:
		_install_journal(root,zip,files)
	if source.has("clue"):
		var draft: String = source.clue.text.replace("map-link 1 road exact","map-link 1 road partial").replace("objective 4 trail remove","objective 4 trail")
		installed.append({"id":"clue","value":{"data":Inputs.from_text("quest",draft).value.data}})
		loose.append({"id":"clue","value":{"data":source.clue}})
	files["mod.json"] = JSON.stringify(zip)
	files["errand.json"] = patch(installed+[{"id":"errand","value":{"data":data}},{"id":"courier","value":{"data":Inputs.from_text("quest",courier).value.data}}])
	archive(root.path_join("Mods/Night.zip"),files)
	text = text.replace("Night falls.","The watch has begun.").replace("when@1 ready and not delivered","when@1 ready and not other")
	data = Inputs.from_text("quest",text).value.data
	courier = courier.replace("fail@1","fail@1\noperation @quest:journal@1 5").replace("00:02","00:01").replace("The watch is over.","La garde est terminee.").replace("The letter arrived too late.","La lettre est en retard.")
	write(root.path_join("Overrides/watch.json"),patch(loose+[{"id":"errand","value":{"data":data}},{"id":"courier","value":{"data":Inputs.from_text("quest",courier).value.data}}]))

static func _journal_patch(fields: Dictionary) -> String:
	return JSON.stringify({"domain":"readables.works","path":"catalog","operation":"patch","entries":[{"id":"reader","value":fields}]})

func _install_journal(root: String, zip: Dictionary, files: Dictionary) -> void:
	const Media = preload("res://tests/replacement_fixture.gd")
	var folder := root.path_join("Mods/Lantern")
	var path := folder.path_join("mod.json")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	info.capabilities.append_array(["data.readable-v1","data.media-v1"])
	info.content.append_array(["ledger.json","exports.json","frame.json"])
	write(path,JSON.stringify(info))
	var image := Image.create(320,200,false,Image.FORMAT_RGBA8)
	image.fill(Color("393024"))
	image.fill_rect(Rect2i(24,18,260,155),Color("41352b"))
	image.save_png(folder.path_join("ledger.png"))
	write(folder.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("ledger","ledger.png")])))
	write(folder.path_join("frame.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("reading.notebook","lantern.pack","ledger")])))
	write(folder.path_join("ledger.json"),_journal_patch({"journal_edit":{"search":"H","shortcut":"search","ink":"eecc66","add_button":true,"add":"B","categories":["active","history","messages","notebook"]}}))
	zip.capabilities.append("data.readable-v1")
	zip.content.append("view.json")
	files["view.json"] = _journal_patch({"journal":{"view":"book","body":[31,39,236,135],"paper":"41352b","search":"Z"}})
	write(root.path_join("Overrides/ledger.json"),_journal_patch({"journal_edit":{"ink":"ffdf77"}}))

# Two hidden locations deliberately share name and pixel. Only the
# declared layout, placement and record select a member.
func add_annex(root: String) -> void:
	var folder := root.path_join("Mods/Lantern")
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("mod.json")))
	config.capabilities.append_array(["data.geography-inputs-v1","data.layout-inputs-v1"])
	config.content.append_array(["places.json","layouts.json"])
	write(folder.path_join("mod.json"),JSON.stringify(config))
	var path := folder.path_join("quests.json")
	var quests: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var script := FileAccess.get_file_as_string(ROOT+"../annex.txt").strip_edges()
	quests.entries.append({"id":"annex","value":Inputs.from_text("quest",script).value})
	write(path,JSON.stringify(quests))
	var places := []
	for key in ["east","west"]:
		places.append({"id":key,"value":{"schema":"geography-inputs-v1","kind":"location","mappings":[],
			"data":{"name":"Twin Halls","region":"packs/classic#region-17","position":[111,159],"type":7,"dungeon":0,
			"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false}}}})
	write(folder.path_join("places.json"),JSON.stringify({"domain":"geography.inputs","path":PACK,"operation":"add","entries":places}))
	var common := {"schema":"layout-inputs-v1","compatibility":{"status":"unverified","remap":{}}}
	var empty := {"mode":"authored","format":"RDB","records":[],"structure":{"width":1,"height":1,"roots":[[]],"model_references":[]}}
	var layouts := [{"id":"bare","value":common.merged({"kind":"block","data":empty})}]
	for key in ["hall","twins"]:
		var data := {"mode":"authored","location":PACK+("#east" if key=="hall" else "#west"),"placements":[]}
		for i in (1 if key=="hall" else 2):
			var pose := preload("res://scripts/data/layout_formats.gd").transform([2048*i,0,0],[0,0,0])
			data.placements.append({"id":["left","right"][i],"context":"dungeon","transform":pose,
				"block":PACK+"#bare" if key=="hall" else "packs/classic#block-0950"})
		layouts.append({"id":key,"value":common.merged({"kind":"layout","data":data})})
	write(folder.path_join("layouts.json"),JSON.stringify({"domain":"layout.inputs","path":PACK,"operation":"add","entries":layouts}))

func add_clue(root: String,body: Dictionary) -> void:
	var script := FileAccess.get_file_as_string(ROOT+"../clue.txt").strip_edges()
	body.entries.append({"id":"clue","value":Inputs.from_text("quest",script).value})
	var tables := load("res://tests/map_mod_cases.gd")
	var places := []
	for id in ["secret","rumor","words","fading"]:
		var twin: Dictionary = tables._site(id,false,tables.AREA,[111,159],"The Couriers")
		twin.value.data.map_text.default.aliases = ["Lantern Couriers"]
		places.append(twin)
	var path := root.path_join("Mods/Lantern/mod.json")
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	config.capabilities.append("data.geography-inputs-v1")
	config.content.append("places.json")
	write(path,JSON.stringify(config))
	write(path.get_base_dir().path_join("places.json"),JSON.stringify({"domain":"geography.inputs","path":PACK,"operation":"add","entries":places}))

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
	var guild_repair: bool = audit.fixture.stage=="quest-membership-repair"
	if repair:
		# Loose bytes are frozen at initial intake. Package repair rereads
		# the installed folder while preserving the independent loose edit.
		var folder: String = path.get_base_dir()
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("mod.json")))
		info.capabilities.append("data.readable-v1")
		info.content.append("journal.json")
		info.content.append("regional.json")
		write(folder.path_join("regional.json"),regional_patch({}))
		write(c.mods.root.path_join("Overrides/region-period.json"),JSON.stringify({"domain":Inputs.DOMAIN,"path":"packs/dfu","operation":"patch","entries":[{"id":"province-borders","value":{"simulation_v1":{"minutes":43141}}}]}))
		write(folder.path_join("mod.json"),JSON.stringify(info))
		write(folder.path_join("journal.json"),_journal_patch({"journal_edit":{"search":"H"}}))
		write(c.mods.root.path_join("Overrides/ledger.json"),_journal_patch({"journal_edit":{"ink":"ffdf77"}}))
	if guild_repair: load("res://tests/guild_repair.gd").install(self,c.mods.root,path,true)
	elif audit.fixture.stage.begins_with("quest-membership"): load("res://tests/membership_owner_cases.gd").install_guilds(self,c.mods.root,path,audit.fixture.stage.ends_with("-growth"))
	if audit.fixture.stage in ["quest-fact","quest-fact-growth"]: load("res://tests/quest_fact_cases.gd").install(self,c.mods.root,path,audit.fixture.stage=="quest-fact-growth")
	if audit.fixture.stage=="quest-rewards": load("res://tests/quest_reward_cases.gd").install(self,path)
	if audit.fixture.stage in ["quest-execute","quest-time"]: runnable(c.mods.root,false)
	if not press("Rescan Mods") or not press("Enable · lantern.pack"): return
	if guild_repair and not press("Enable · night.pack"): return
	if repair:
		if not press("Enable · night.pack"): return
		if not press("Disable · lantern.pack"): return
		check("disabled prerequisite blocks quest ZIP",false,c.mods.validate_dependencies().ok)
		if not press("Enable · lantern.pack"): return
		if not press("Move up · night.pack"): return
		check("bad dependency order cannot prepare",false,c.mods.validate_dependencies().ok)
		if not press("Move down · night.pack"): return
		check("dependency order restored",["lantern.pack","night.pack"],c.mods.validate_dependencies().order)
	c.settings.effective["startup/show_setup"] = true
	c.select_folder(audit.fixture.classic_source)
	await audit.wait_route()
	audit.observations.setup_preparation = _registry.timings.duplicate(true)
	if guild_repair and not await load("res://tests/guild_repair.gd").recover(self,c,path): return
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
	if repair:
		var skin: Dictionary = _registry.point_query("readables.works",{"op":"journal"})
		check("repaired control preserves loose color",true,skin.get("profile")=={"search":"H","ink":"ffdf77"})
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
	if repair:
		_overlays()
		# Publication precedes deferred title focus. Check the player can
		# actually proceed after correcting the installed journal patch.
		for frame in 3: await _host.get_tree().process_frame
		var new_game: Button = audit.control("New Game")
		check("usable title after journal repair",true,c.route=="main_menu" and is_instance_valid(new_game) and new_game.is_visible_in_tree() and new_game.has_focus() and not new_game.disabled)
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
		if audit.fixture.stage in ["quest-fact","quest-fact-growth"] and audit.result().ok:
			load("res://tests/quest_fact_cases.gd").new().exercise(audit,play)
		if guild_repair: load("res://tests/guild_repair.gd").validate(audit,core)
		elif audit.fixture.stage.begins_with("quest-membership") and audit.result().ok:
			load("res://tests/membership_owner_cases.gd").new().exercise(audit,play)
		if audit.fixture.stage=="quest-time" and audit.result().ok:
			load("res://tests/quest_time_cases.gd").new().exercise(audit,play)
		if audit.fixture.stage=="quest-rewards" and audit.result().ok:
			await load("res://tests/quest_reward_cases.gd").new().exercise(audit,play)
		if audit.fixture.stage=="quest-execute":
			if not audit.result().ok: return
			await load("res://tests/quest_execution_cases.gd").new().exercise(audit,play)
	audit.observations.quest_complete = true

func read(kind: String, id: String) -> Dictionary:
	return Q.read(_registry,_ticket,kind,id)

static func regional_patch(config: Dictionary) -> String:
	return JSON.stringify({"domain":Inputs.DOMAIN,"path":"packs/dfu","operation":"patch",
		"entries":[{"id":"province-borders","value":{"regional_v1":config}}]})

func _recover(c: RefCounted, path: String) -> bool:
	var issues: Array = c.prepared_content.get("issues",[])
	_audit.observations.rejected = issues
	check("rejected before commit",true,c.route == "package_recovery" and not c.menu_entered and _registry.content_ticket() < 0 and not c.mods.locked)
	if c.route != "package_recovery" or issues.is_empty(): return false
	check("four independent errors",4,issues.size())
	check("bad edge predates ZIP policy",true,issues.any(func(e):return e.get("target")==PACK+"#lost" and e.provider.provider=="lantern.pack" and e.field=="data"))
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
	var repair: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"quests.json"))
	var branch: Dictionary = load("res://tests/quest_fact_cases.gd").entry("branch","",0)
	branch.value.data.enemies = [Inputs.ref("packs/dfu","faction-41")]
	branch.value.data.metadata.type = 3
	repair.entries.append(branch)
	var good := FileAccess.get_file_as_string(ROOT+"../gate.txt").strip_edges()
	var invalid := repair.duplicate(true)
	var tower := FileAccess.get_file_as_string(ROOT+"../remains.txt").strip_edges()
	var watch := FileAccess.get_file_as_string(ROOT+"../watch.txt").strip_edges()
	var social: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nLocal,Merchants,Z,0,0,").value
	social.data.targets = {"Local":Inputs.ref("packs/dfu","street-watch")}
	invalid.entries.append({"id":"work","value":social})
	var response: String = load("res://tests/quest_fact_cases.gd").observer()
	invalid.entries.append({"id":"observer","value":Inputs.from_text("quest",response.replace("faction-201","faction-999999")).value})
	var wrong_link := watch.replace("objective 43 guard","objective 99 guard\nmap-link 43 host exact")
	invalid.entries.append({"id":"mistake","value":Inputs.from_text("quest",wrong_link).value})
	invalid.entries.append({"id":"watch","value":Inputs.from_text("quest",watch.replace("resource.host","resource.stranger")).value})
	var bad := tower.replace("book-0","book-absent").replace("dungeon-skeleton","unknown-enemy")
	invalid.entries.append({"id":"tower","value":Inputs.from_text("quest",bad).value})
	# A later metadata-only edit must never become the author of DATA text.
	write(c.mods.root.path_join("Overrides/late.json"),patch([{"id":"observer","value":{"mappings":["quest:Observer"]}},{"id":"mistake","value":{"mappings":["quest:Mistake"]}},{"id":"tower","value":{"mappings":["quest:Watchtower"]}},{"id":"watch","value":{"mappings":["quest:Watch"]}}]))
	for row in [["absent","place-04311","place-99999"],["wrong","record-00037","record-00144"],["removed","record-00144","record-99999"],["oversold",'"capacity":2','"capacity":1']]:
		invalid.entries.append({"id":row[0],"value":Inputs.from_text("quest",good.replace(row[1],row[2])).value})
	var fixed_layout := good.replace('"tiers":[{"scope":"fixed","sites":["packs/classic#place-04311"]}]','"layout":"packs/classic#place-04311","tiers":[{"scope":"remote"}]').replace("record-00144","record-99999")
	invalid.entries.append({"id":"implicit","value":Inputs.from_text("quest",fixed_layout).value})
	write(path,JSON.stringify(invalid))
	if not press("Retry"): return false
	await _audit.wait_route()
	var rejected: Array = c.prepared_content.get("issues",[])
	_audit.observations.message_rejection = rejected
	check("message rejects before placement",true,c.route=="package_recovery" and not c.mods.locked and _registry.content_ticket()<0)
	check("invalid place role and missing objective attributed",true,rejected.any(func(e):return e.get("quest")==PACK+"#mistake" and e.get("target")=="host" and e.provider.provider=="lantern.pack") and rejected.any(func(e):return e.get("quest")==PACK+"#mistake" and e.get("target")=="99" and e.provider.provider=="lantern.pack"))
	check("broken message attributed after loose mapping",true,rejected.any(func(e): return e.get("quest")==PACK+"#watch" and e.get("code")=="invalid_message" and e.get("reason","").contains("resource.stranger") and e.get("field")=="data" and e.provider.provider=="lantern.pack"))
	check("social contributor survives loose notes",true,rejected.any(func(e): return e.get("field")=="entry/Local/membership" and e.provider.provider=="lantern.pack"))
	check("invalid political target with later unrelated patch",true,rejected.any(func(e):return e.get("target")=="packs/dfu#faction-999999" and e.provider.provider=="lantern.pack" and e.field=="data"))
	var fixed: Dictionary = Inputs.from_text("list","schema: "+Inputs.Formats.LIST_SCHEMA+"\nLocal,Merchants,F,0,0,").value
	fixed.data.targets = social.data.targets
	for entry in invalid.entries:
		if entry.id=="observer": entry.value = Inputs.from_text("quest",response).value
		if entry.id=="mistake": entry.value = Inputs.from_text("quest",watch.replace("Quest: Watch","Quest: Mistake")).value
		if entry.id=="work": entry.value = fixed
		if entry.id=="watch": entry.value = Inputs.from_text("quest",watch).value
	write(path,JSON.stringify(invalid))
	if not press("Retry"): return false
	await _audit.wait_route()
	rejected = c.prepared_content.get("issues",[])
	_audit.observations.site_rejection = rejected
	check("fixed and capacity errors reject whole plan",true,c.route=="package_recovery" and rejected.size()==11 and not c.mods.locked and _registry.content_ticket()<0)
	for name in ["absent","wrong","removed","oversold","implicit"]:
		check("attributed "+name,true,rejected.any(func(e): return e.get("quest")==PACK+"#"+name and e.get("line")==6 and e.get("target")=="keep" and e.provider.provider=="lantern.pack"))
	for role in ["parcel","defender","sentinel","proof","note","seal"]:
		check("binding provenance "+role,true,rejected.any(func(e):return e.get("quest")==PACK+"#tower" and e.get("target")==role and e.get("line",0)>0 and e.get("field")=="data" and e.provider.provider=="lantern.pack"))
	if not _audit.result().ok: return false
	repair.entries.append({"id":"observer","value":Inputs.from_text("quest",response).value})
	repair.entries.append({"id":"mistake","value":Inputs.from_text("quest",watch.replace("Quest: Watch","Quest: Mistake")).value})
	repair.entries.append({"id":"work","value":fixed})
	repair.entries.append({"id":"watch","value":Inputs.from_text("quest",watch).value})
	repair.entries.append({"id":"tower","value":Inputs.from_text("quest",tower).value})
	repair.entries.append({"id":"repaired","value":Inputs.from_text("quest",good).value})
	write(path,JSON.stringify(repair))
	var regional_path := path.get_base_dir().path_join("regional.json")
	var area := "packs/classic#region-17"
	var bad_subject := "packs/dfu#faction-419"
	for spec in [{"areas":{area:{"coven":bad_subject}}},{"roles":{"merchant":"packs/dfu#faction-42"}},
			{"closures":[{"region":area,"service":"train","kind":"plague","phase":"active"}]},
			{"areas":{area:{"plague":{"start":101}}}}]:
		write(regional_path,regional_patch(spec))
		if not press("Retry"): return false
		await _audit.wait_route()
		var problem: Dictionary = c.prepared_content
		check("unsafe regional winner "+str(spec),true,c.route=="package_recovery" and not c.mods.locked and _registry.content_ticket()<0 and JSON.stringify(problem).contains("regional.json"))
		if spec.get("areas",{}).get(area,{}).has("coven"):
			_audit.observations.regional_failure = problem.get("issues",[])
			check("earlier regional field attribution",true,problem.get("issues",[]).any(func(e):return e.get("target")==bad_subject and e.get("field")=="regional_v1" and e.get("provider",{}).get("provider")=="lantern.pack"))
		if not _audit.result().ok: return false
	write(regional_path,regional_patch({"areas":{area:{"coven":"packs/dfu#faction-428"}}}))
	var installed: String = path.get_base_dir().path_join("journal.json")
	for bad_policy in [{"week":0},{"battle":101},{"after":["power","diplomacy"]},{"after":["standing","power","standing"]}]:
		write(installed,JSON.stringify({"domain":Inputs.DOMAIN,"path":"packs/dfu","operation":"patch","entries":[{"id":"province-borders","value":{"simulation_v1":bad_policy}}]}))
		if not press("Retry"): return false
		await _audit.wait_route()
		var failed: Dictionary = c.prepared_content
		_audit.observations["invalid_"+str(bad_policy)] = failed.get("reason","")
		check("unsafe simulation rejected "+str(bad_policy),true,c.route=="package_recovery" and not c.mods.locked and _registry.content_ticket()<0 and JSON.stringify(failed).contains("journal.json"))
		if not _audit.result().ok: return false
	for edit in [{"absent":"H"},{"search":"N"},{"categories":["active","history","messages","messages"]},{"add_button":1},{"shortcut":"search","search_enabled":false}]:
		write(installed,_journal_patch({"journal_edit":edit}))
		if not press("Retry"): return false
		await _audit.wait_route()
		var issues_now: Array = c.prepared_content.get("issues",[])
		if issues_now.is_empty():
			issues_now = [c.prepared_content.get("provider",{}),c.prepared_content.get("reason",""),c.route]
		_audit.observations["invalid_"+str(edit.keys()[0])] = issues_now
		check("Journal edit fails atomically "+str(edit),true,c.route=="package_recovery" and not c.mods.locked and _registry.content_ticket()<0 and not issues_now.is_empty() and JSON.stringify(issues_now).contains("journal.json"))
		if not _audit.result().ok: return false
	write(installed,_journal_patch({"journal_edit":{"search":"H"}}))
	var stale := find_button(_host.panel,"Retry")
	if not press("Retry"): return false
	if is_instance_valid(stale): stale.pressed.emit()
	await _audit.wait_route()
	check("stale candidate cannot publish",false,_registry.reserve_commit(old,c.mods).ok)
	check("repaired winner rechecked",true,c.prepared_content.get("ok",false) and old != c.prepared_content.ticket)
	return true

func _stock() -> void:
	var rules := preload("res://scripts/quest/list_edits.gd")
	var guild := preload("res://scripts/quest/guild_offers.gd")
	check("no implicit Lantern work",[],read("guild","fighters").value)
	check("only admitted hall jobs",4,read("guild","mages").value.size())
	check("unknown pool",[],read("guild","unlisted").value)
	var row := {"membership":"N","minReq":0,"flag":"0"}
	var b := {"member":0,"earned":-1,"substitute":false}
	var facts := {"level":8,"standing":10,"mature":false,"status":"success"}
	check("outsider unrestricted",true,guild.meets(rules.requirements(row,{}),b,facts))
	check("other temple outsider",true,rules.audience("N",false,"temple","mara") and not rules.audience("A",false,"temple","mara"))
	for code in rules.DEITIES:
		check("deity "+code,true,rules.audience(code,true,"temple",rules.DEITIES[code]) and rules.audience("M",true,"temple",rules.DEITIES[code]) and not rules.audience("P",true,"temple",rules.DEITIES[code]))
	b.member = 1
	b.earned = 2
	row.membership = "M"
	row.minReq = 9
	check("9 rank",false,guild.meets(rules.requirements(row,{}),b,facts))
	b.earned = 9
	check("rank equality",true,guild.meets(rules.requirements(row,{}),b,facts))
	row.minReq = 10
	b.earned = 2
	check("10 standing equality",true,guild.meets(rules.requirements(row,{}),b,facts))
	facts.standing = 5
	check("standing independent",false,guild.meets(rules.requirements(row,{}),b,facts))
	var rule: Dictionary = rules.requirements(row,{"rank":5,"standing":5,"outcome":{"status":"success"}})
	check("substitution off",false,guild.meets(rule,b,facts))
	b.substitute = true
	check("combined",true,guild.meets(rule,b,facts))
	check("actual rank",false,guild.meets(rule.merged({"actual_rank":5}),b,facts))
	facts.status = ""
	check("absent outcome",false,guild.meets(rule,b,facts))
	for invalid in [{"rank":1.5},{"actual_rank":-1},{"standing":101},{"mature":0},{"outcome":{"quest":ID,"status":"failure"}}]:
		check("reject "+str(invalid),true,rules.validate_guild({"data":{"targets":{"a":{}}},"guild_v1":{"a":invalid}})!="")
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
	var branch: Dictionary = _registry.query(Inputs.DOMAIN,PACK,"branch")
	check("corrected direction and preserved ZIP capacity",true,branch.ok and branch.record.value.politics_v1.capacity==4 and branch.record.value.data.enemies[0].id=="faction-41" and branch.record.fields.politics_v1.provider=="night.pack")
	var sim: Dictionary = Inputs.Facts.read(_registry,_ticket,"simulation")
	check("regional retry preserves later loose field",true,sim.ok and sim.rules.policy.minutes==43141 and sim.rules.regional.areas["packs/classic#region-17"].coven=="packs/dfu#faction-428")
	check("repair preserves later political winner",true,sim.ok and sim.rules.ids.front()==PACK+"#branch" and sim.rules.actors[PACK+"#branch"].immune and read("definition",PACK+"#observer").ok)
	var work: Dictionary = read("list",PACK+"#work").value
	_audit.observations.repaired_social = work
	check("repaired signed social row",true,work.entries.Local.values.membership=="F" and work.entries.Local.social.get("minimum")==-40 and work.fields.get("entry/Local/maximum",{}).get("provider")=="@loose" and work.fields.get("entry/Local/minimum",{}).get("provider")=="night.pack")
	var repaired := read("definition",PACK+"#tower")
	check("corrected resource",true,repaired.ok and repaired.value.model.resources.parcel.bound.profile=="book-0" and repaired.value.source.provider.provider=="lantern.pack" and repaired.value.model.resources.proof.bound.foe=="defender" and repaired.value.model.resources.note.bound.profile=="book-0")
	check("repaired site published",true,read("definition",PACK+"#repaired").ok)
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

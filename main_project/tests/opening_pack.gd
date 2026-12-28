extends RefCounted
## Installed author, dependent ZIP and loose winner, owned by the disposable profile.
const Inputs = preload("res://scripts/data/faction_quest_inputs.gd")
const Plan = preload("res://scripts/quest/startup_plan.gd")
const ROOT := "packs/daybreak"
const SECOND := "packs/sunrise"
const ORDER := [[ROOT+"#torch","10"],[ROOT+"#watch","10"],[SECOND+"#chart","10"]]

static func quest(package: String,id: String,body: String,after := [],required := false) -> Dictionary:
	var program := "QuestFormat: 1\nQuest: "+id+"\nDisplayName: "+id.capitalize()+"\nStart: giverless deferred once\nQRC:\nMessage: 10\n<ce>"+body+"\n\nQBN:\nvariable visited\ntask $entry entry\noperation @quest:say@1 10\noperation @quest:set@1 visited"
	var data: Dictionary = Inputs.from_text("quest",program).value
	var row := {"id":id,"definition":package+"#"+id,"after":after}
	if required: row.required = true
	data.startup_v1 = [row]
	return {"id":id,"value":data}

static func envelope(path: String,rows: Array,mode := "add") -> String:
	return JSON.stringify({"domain":Inputs.DOMAIN,"operation":mode,"path":path,"entries":rows})

static func folder(a,root: String,invalid: bool) -> void:
	var watch := quest(ROOT,"watch","The morning watch has arrived.",["tutorial"])
	var torch := quest(ROOT,"torch","Take the torch.")
	if invalid:
		watch.value.startup_v1[0].after = ["torch"]
		torch.value.startup_v1[0].after = ["watch"]
		# Both ZIP and loose edit torch.data. They must never be blamed for
		# the originating folder's erroneous registration field.
		torch.value.startup_v1.append({"id":"broken","definition":ROOT+"#missing"})
		torch.value.startup_v1.append({"id":"alien","definition":SECOND+"#chart"})
		torch.value.startup_v1.append({"id":"repeat","definition":ROOT+"#torch","once":false})
		torch.value.startup_v1.append({"id":"duplicate","definition":ROOT+"#torch"})
		torch.value.startup_v1.append({"id":"tutorial","definition":ROOT+"#torch"})
		var bad := quest(ROOT,"fault","Fault")
		bad.value.erase("startup_v1")
		bad.value.data = Inputs.from_text("quest",bad.value.data.text.replace("@quest:say@1","@quest:not-available@1")).value.data
		a.write(root.path_join("Mods/Daybreak/start.json"),envelope(ROOT,[watch,torch,bad]))
		return
	a.write(root.path_join("Mods/Daybreak/start.json"),envelope(ROOT,[watch,torch]))

static func overlay(a,root: String,changed := false) -> void:
	var torch := quest(ROOT,"torch","Changed lantern" if changed else "Une torche pour la route.")
	a.write(root.path_join("Overrides/torch.json"),envelope(ROOT,[{"id":"torch","value":{"data":torch.value.data}}],"patch"))

static func install(a,c) -> bool:
	var root: String = c.mods.root
	var pack: Dictionary = a.manifest("daybreak")
	pack.content = ["start.json"]
	pack.capabilities = ["data."+Inputs.VERSION]
	a.write(root.path_join("Mods/Daybreak/mod.json"),JSON.stringify(pack))
	folder(a,root,true)
	var dependent: Dictionary = a.manifest("sunrise")
	dependent.content = ["morning.json","title.json","offer.csv"]
	dependent.capabilities = ["data."+Inputs.VERSION,"text-catalog-v1"]
	dependent.dependencies = [{"id":"daybreak"}]
	var title: Dictionary = quest(ROOT,"torch","The watch offers a lamp.")
	var zip := {"mod.json":JSON.stringify(dependent),
		"morning.json":envelope(SECOND,[quest(SECOND,"chart","Consult your chart.",["watch"],true)]),
		"title.json":envelope(ROOT,[{"id":"torch","value":{"data":title.value.data}}],"patch")}
	var key := preload("res://scripts/quest/message_templates.gd").key(Plan.TUTORIAL,"1010")
	var tokens := []
	for line in ["Bienvenue dans la région de Daggerfall.","Ce didacticiel présente les commandes et les premières étapes de votre aventure.","Prenez des notes.","Voulez-vous le suivre ?"]:
		tokens.append({"kind":"text","text":line})
		tokens.append({"kind":"justify_center"})
	tokens.append({"kind":"record_end"})
	var encoded := preload("res://scripts/data/text_author.gd").encode(tokens,[0],[])
	var translated: Array = a.row(key,"en",encoded.text,"add","en","",false,false,false,"quest-text")
	translated[1] = "text-author-v1"
	zip["offer.csv"] = a.csv([translated])
	a.archive(root.path_join("Mods/Coastline.zip"),zip)
	overlay(a,root)
	c.mods.rescan()
	return c.mods.edit("daybreak","toggle").ok and c.mods.edit("sunrise","toggle").ok

static func remap(a,c) -> void:
	var controls: RefCounted = c.controls
	controls.begin()
	var chord := {"kind":"key","code":KEY_F7,"modifier":"%d:%d"%[KEY_CTRL,KEY_LOCATION_LEFT]}
	a.check("chord",true,controls.propose("forward","keyboard",1,chord).ok)
	a.check("unbound",true,controls.propose("strafe_left","keyboard",0,{}).ok)
	a.check("remap persisted",true,controls.apply().ok)

static func check_pack(a) -> void:
	var r: RefCounted = a.core.quests
	var o: Dictionary = a.observations
	var page := str(o.get("text-"+Plan.TUTORIAL+"-1012",""))
	a.check("translated tutorial",true,str(o["text-"+Plan.TUTORIAL+"-1010"]).contains("didacticiel"))
	a.check("alternate device, remap and unbound",true,page.contains("Button 3") and page.contains("F7") and page.contains("Unbound"))
	a.check("loose program visible",true,str(o["text-"+ROOT+"#torch-10"]).contains("Une torche"))
	for i in ORDER.size():
		var state: Dictionary = r.view(3+i)
		a.check("committed and continued "+str(i),true,state.get("definition")==ORDER[i][0] and state.locals.visited and r.taken(state.definition))

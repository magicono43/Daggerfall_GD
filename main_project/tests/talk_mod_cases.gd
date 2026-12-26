extends RefCounted
## Disposable, declarative packs only. No trusted script callbacks.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const A := "packs/night.streets#east-west"
const B := "packs/night.streets#east"
const BAD := "packs/night.streets#bad"
const MISSING := "packs/night.streets#missing"

static func patch(data: Dictionary) -> Dictionary:
	return Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"talk":data}}])

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var author := preload("res://tests/mod_cases.gd").new()
	var root: String = mods.root.path_join("Mods/NightStreets")
	var folder := author.manifest("night.streets")
	folder.capabilities = ["data.dungeon-crossing-v1","data.media-v1","locale-fonts-v1"]
	folder.content = ["talk.json","export.json","target.json","fonts.json"]
	var west := {"kind":"place","label":"Old Gate","context":"West","answer":"The western gate is open.","region":"packs/classic#region-17"}
	var east := west.merged({"context":"East","answer":"The eastern gate is closed."},true)
	var topics := {A:west,B:east,MISSING:west,"packs/night.streets#report":{"kind":"news","label":"The watch","answer":"The night watch has changed."}}
	for i in 80:
		topics["packs/night.streets#stall-"+str(i)] = {"kind":"item","label":"Market stall "+str(i),"answer":"Ask at the market."}
	if not Mods._put(root.path_join("talk.json"),patch({"pause":true,"allowance":3,"practice":3,"topics":topics})): return false
	var image := Image.create(18,304,false,Image.FORMAT_RGBA8)
	image.fill(Color("31819b"))
	if image.save_png(root.path_join("scroll.png"))!=OK: return false
	if not Mods._put(root.path_join("export.json"),Media.envelope("exports","add",[Media.export_entry("scroll","scroll.png")])): return false
	if not Mods._put(root.path_join("target.json"),Media.envelope("targets","add",[Media.target("talk.up","night.streets","scroll")])): return false
	var locale := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Test captions","offer":false}
	if not Mods._put(root.path_join("fonts.json"),Mods.envelope("text.fonts","installed","add",[{"id":"french","value":locale}])): return false
	if not Mods._put(root.path_join("mod.json"),folder): return false
	var zip := author.manifest("night.pack")
	zip.dependencies = [{"id":"night.streets"}]
	zip.capabilities = ["data.dungeon-crossing-v1"]
	zip.content = ["talk.json"]
	var settings := {"allowance":4,"practice":2,"questions":[5,0,50,0,50,0,0,0],"knowledge":preload("res://scripts/data/talk_policy.gd").DEFAULTS.knowledge.duplicate()}
	settings.knowledge[20] = 10
	author.archive(mods.root.path_join("Mods/Night.zip"),{"mod.json":JSON.stringify(zip),"talk.json":JSON.stringify(patch(settings))})
	var loose: String = mods.root.path_join("Overrides")
	if not Mods._put(loose.path_join("talk.json"),patch({"pause":false,"allowance":2,"topics":{MISSING:null}})): return false
	var text := "schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\n"
	for id in [A,B]:
		var key := preload("res://scripts/ui/talk_words.gd").key(id)
		text += "text-catalog-v1,text-token-v1,hud,en,talk."+key+".label,add,en,false,false,,false,The old city gate beyond the marketplace\n"
		text += "text-catalog-v1,text-token-v1,hud,fr,talk."+key+".label,add,en,false,false,,false,La grande porte de la ville\n"
	author.write(loose.path_join("talk.csv"),text)
	return Mods._enable(mods,"night.streets") and Mods._enable(mods,"night.pack") and mods.edit("night.pack","down").ok

static func exercise(h,view: Control) -> void:
	var talk: RefCounted = h.core.conversation
	var use := preload("res://tests/exterior_area_cases.gd").new()
	var id := "topic/"+A
	var other := "topic/"+B
	var actor: String = talk.speaker.actor
	var npc: RefCounted = h.core.civilians
	var foot: Vector3 = npc.motion.poses[actor].foot
	h.check("folder ZIP loose",true,talk.policy.allowance==2 and talk.policy.practice==2 and not talk.policy.pause and not talk.topics.has("topic/"+MISSING) and view.art.up.get_width()==18)
	h.check("locked",false,h.host.controller.mods.edit("night.pack","toggle").ok)
	h.check("public duplicate disambiguation",true,view.labels[id].begins_with("The old city gate") and view.labels[id]!=view.labels[other] and view.labels[id].contains("West"))
	if not h.result().ok: return
	await use._press(h,KEY_L)
	await use._press(h,KEY_A)
	for i in view.ids.find(id)+1: await use._press(h,KEY_DOWN)
	await use._press(h,KEY_RIGHT)
	h.check("unpaused scrolling",[true,id,true,true,false,true],[view.horizontal>0,view.selected,npc.motion.poses[actor].foot.is_equal_approx(foot),npc.actors[actor].hold,h.core.gates.gameplay_input(),h.core.gates.simulation()])
	var p: RefCounted = h.host.controller.providers.presentation
	var count: int = talk.count
	var random: Dictionary = h.core.randomness.snapshot().sources["npc-dialogue"]
	h.check("locale available",true,p.switch_locale("fr"))
	await h.frames(4)
	h.check("refresh keeps identity",true,view.labels[id].begins_with("La grande porte") and view.selected==id and talk.count==count and random==h.core.randomness.snapshot().sources["npc-dialogue"])
	if h.rendered: await h.capture(h.host,"translated")
	p.switch_locale("en")
	await h.frames(3)
	await use._press(h,KEY_O)
	h.check("ZIP knowledge",true,talk.spent==1 and view.transcript.back().result.answer.get("text")=="The western gate is open.")
	await use._press(h,KEY_DOWN if view.ids.find(other)>view.ids.find(id) else KEY_UP)
	await use._press(h,KEY_O)
	h.check("distinct answer",[other,2,"The eastern gate is closed."],[view.selected,talk.spent,view.transcript.back().result.answer.get("text")])
	await use._press(h,KEY_O)
	h.check("loose allowance",true,talk.spent==2 and view.transcript.back().result.answer.kind=="limit")

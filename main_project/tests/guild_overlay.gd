extends RefCounted
## Install three independent writers over an unchanged generated room.
const Cases = preload("res://tests/quest_fact_cases.gd")
const Pack = preload("res://tests/quest_pack_cases.gd")
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Guild := Cases.ISSUER
const Second := Cases.OTHER
const Other := Cases.PACK+"third"
const Room := "packs/dfu#faction-40"

static func variant(id: String) -> Dictionary:
	return {"group":"scribes","variant":id,"skills":["illusion","mysticism"],"rows":[[0,22,4],[1,25,10],[2,30,15]],
		"rules":{"base":"membership-v1","capacity":2,"ranks":[["novice","Novice"],["copyist","Copyist"],["illuminator","Illuminator"]]}}

static func install(h, mode: String) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var author := Pack.new()
	var path := author.install(mods.root,false)
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var chapter := variant("north")
	var second := variant("south")
	second.rules.resign = false
	var rows := [Cases.entry("third","",5,{"guild":variant("western")}),Cases.entry("neighbor","",10,{"guild":second}),
		Cases.entry("chapter","",4,{"guild":chapter}),Cases.entry("annex","",0,{"provider":Guild})]
	if mode not in ["mod","used"]: rows.reverse()
	if mode=="return": rows.append(Cases.entry("fresh","",7,{"initialize":"standing-default-v1"}))
	content.entries.append_array(rows)
	if mode=="reload":
		for role: String in ["observe","consume"]:
			var program := "QuestFormat: 1\nQuest: Speaker\nStart: required deferred repeat\nQRC:\nQBN:\nPerson clerk giver\nvariable heard\ntask greet event "+role+" talk\ncondition @quest:clicked@1 clerk\noperation @quest:set@1 heard"
			content.entries.append({"id":role,"value":Cases.Inputs.from_text("quest",program).value})
	author.write(path,JSON.stringify(content))
	var zip := author.manifest("night.pack")
	zip.dependencies = [{"id":"lantern.pack"}]
	zip.capabilities = ["data."+Cases.Inputs.VERSION]
	zip.content = ["clerk.json","label.json"]
	var map := Mods.envelope(Cases.Inputs.DOMAIN,"packs/dfu","patch",[{"id":"faction-40","value":{"fact_v1":{"provider":Guild}}}])
	var label: Dictionary = Cases.entry("chapter","",4).value.data
	label.metadata.name = "Keepers" if mode=="mod" else ("Clerks" if mode=="used" else "Renamed Keepers")
	var files := {"clerk.json":JSON.stringify(map),"label.json":author.patch([{"id":"chapter","value":{"data":label}}])}
	if mode=="services":
		zip.capabilities.append("data.magic-definitions-v1")
		zip.content.append("offer.json")
		var value: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries.filter(func(e): return e.id=="starter-fire-dart")[0].value
		value.name = "Torchlight Dart"
		var offer := {"schema":value.schema,"kind":"offer","usage":"purchase","service":"mage-spells","spell":"torch-dart","source":"chapter","version":"1.0.0","provenance":{"fixture":"Controlled ECON"}}
		files["offer.json"] = JSON.stringify(Mods.envelope("magic.definitions","catalog","add",[{"id":"torch-dart","value":value},{"id":"chapter-dart","value":offer}]))
	files["mod.json"] = JSON.stringify(zip)
	author.archive(mods.root.path_join("Mods/Night.zip"),files)
	chapter.rules.merge({"admit":[3,43,34],"entry":1,"review":2,"select":"highest","retain":0,"cooldown":2,
		"requires":{"admit":[Second,"novice"],"copyist":[Second,"illuminator"]}})
	if mode in ["order","claim","blocked","retry","used","inactive","return","services"]:
		# Folder identity, ZIP provider and label, then complete loose policy.
		chapter.rules.erase("requires")
		chapter.rules.benefits = {"base":"order","rooms":1,"ship":2,"rest":0,
			"materials":["iron","steel","silver"],"pieces":["dfu-item-102","dfu-item-103"],
			"gates":{"armor":2,"house":2},"overrides":{"armor":1},
			"routes":{"guild-63":["armor","Choose Armour","R",2,1],"guild-802":["house","House","H",2,-1],
				"guild-801":["repairs","Mend","S",0,-1]},
			"partners":[Cases.FIGHTERS],"limit":2,"repair":5,"trainer":["medical"],"member":75}
		if mode=="services":
			chapter.rules.cooldown = 0
			chapter.rules.benefits.routes["guild-63"] = ["mage-spells","Buy Spells","B",1,1]
			chapter.rules.benefits.routes["guild-61"] = ["training","Train","A",1,0]
			chapter.rules.benefits.routes["guild-66"] = ["scribe","Transcribe","P",1,1]
		author.write(mods.root.path_join("Overrides/order.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,hud,en,guild.service.armor,add,en,false,false,,false,Select Armour\n")
		var south := {"mode":"inactive" if mode=="inactive" else ("reactivate" if mode=="return" else "active"),
			"origin":"lantern.pack","group":second.group,"variant":second.variant,"ranks":["novice","copyist","illuminator"]}
		var optional := {"optional_v1":south}
		if mode!="inactive": optional.guild = second
		var patch := [{"id":"chapter","value":{"fact_v1":{"guild":chapter,"region":"packs/classic#region-17"}}},
			{"id":"neighbor","value":{"fact_v1":optional}}]
		author.write(mods.root.path_join("Overrides/winner.json"),author.patch(patch))
		return Mods._enable(mods,"lantern.pack") and Mods._enable(mods,"night.pack")
	if mode=="mismatch": chapter.variant = "changed"
	author.write(mods.root.path_join("Overrides/winner.json"),author.patch([{"id":"chapter","value":{"fact_v1":{"guild":chapter}}}]))
	return Mods._enable(mods,"lantern.pack") and Mods._enable(mods,"night.pack")

func exercise(h,course) -> void:
	var core: RefCounted = h.core
	var m: RefCounted = course.m
	var scope: String = core.gates.session
	var key := "ordinary/"+Guild
	var north: Dictionary = m.qualify(scope,Room)
	h.observations.north = north
	h.check("ZIP remap and dependent name",true,north.guild==Guild and north.name=="Keepers" and north.reason=="prerequisite" and north.provider==Room)
	h.check("data lock",false,h.host.controller.mods.edit("night.pack","toggle").ok)
	h.check("other stock unaffected",true,m.qualify(scope,Cases.FIGHTERS).guild==Cases.FIGHTERS)
	if not h.result().ok: return
	if not await course.open_menu(h) or not await course.press(h,KEY_J,"prerequisite") or not await course.press(h,KEY_ENTER,""): return
	# Controlled pre-existing second variant. Actual applicant uses the hall.
	var south: Dictionary = m.qualify(scope,Second)
	h.check("independent variant",true,south.admission and not south.policy.rules.resign)
	m._commit(south,0,"joined")
	if not await course.open_menu(h) or not await course.press(h,KEY_J,"confirm") or not await course.press(h,KEY_Y,"joined") or not await course.press(h,KEY_ENTER,""): return
	var members: Array = m.group(scope,"scribes").members
	h.check("custom entry and sorted group",true,members.size()==2 and members[0].rank_id=="copyist" and members[1].rank==0)
	h.check("capacity and two providers",true,m.qualify(scope,Other).reason=="conflict" and m.qualify(scope,Cases.PACK+"annex").member==m.members[key])
	var forged: Dictionary = course.Native.capture(m)
	var third: Dictionary = m.qualify(scope,Other)
	forged.serial += 1
	forged.members["ordinary/"+Other] = members[0].merged({"guild":Other,"variant":third.variant,"instance":forged.serial},true)
	h.check("over capacity",false,course.Native.valid(core.actors.definitions,forged,m.now()))
	if not course._advance(h,2*86400000,"custom-rank"): return
	if not await course.open_menu(h,"promoted") or not await course.press(h,KEY_ENTER,"menu") or not await course.press(h,KEY_E,""): return
	h.check("skip unqualified middle",true,m.members[key].rank_id=="illuminator" and m.members["ordinary/"+Second].rank==0)
	if not course.facts.write(Guild,-1).ok or not course._advance(h,2*86400000,"retain"): return
	if not await course.open_menu(h,"demoted") or not await course.press(h,KEY_ENTER,"menu"): return
	h.check("retained",0,m.members[key].rank)
	if not await course.press(h,KEY_R,"confirm") or not await course.press(h,KEY_Y,"resigned") or not await course.press(h,KEY_ENTER,""): return
	h.check("cooldown",true,course.facts.write(Guild,4).ok and m.qualify(scope,Room).reason=="cooldown")
	if not await course.open_menu(h) or not await course.press(h,KEY_J,"cooldown") or not await course.press(h,KEY_ESCAPE,""): return
	h.expected.membership = course.Native.capture(m)
	await h._save("occupied")

func read(h,course) -> void:
	var m: RefCounted = course.m
	var scope: String = h.core.gates.session
	h.check("relabel retained identity",true,m.qualify(scope,Room).name=="Renamed Keepers" and m.qualify(scope,Room).reason=="cooldown")
	if not course._advance(h,86400000,"too-soon"): return
	h.check("cooldown still live","cooldown",m.qualify(scope,Room).reason)
	if not course._advance(h,86400000,"cooldown"): return
	h.check("cooldown released",true,m.departures.is_empty() and m.qualify(scope,Room).admission)
	var c: RefCounted = h.core
	var r: RefCounted = c.quests
	var row: Dictionary = c.placed_people.live.rows["record-00230"]
	var request := Cases.Timers.Cases.request(c,1,Cases.PACK+"observe",row.actor,63)
	h.check("bind initiating observer",true,r.start(c.provider,request).ok and r.acknowledge(c.provider,scope,1))
	if not h.result().ok: return
	if not await course.open_menu(h) or not await course.press(h,KEY_J,"confirm") or not await course.press(h,KEY_Y,"joined") or not await course.press(h,KEY_ENTER,""): return
	await h.frames(12)
	h.check("ordinary route plus observation",true,r.view(1).locals.heard and r.view(1).tasks.greet.run==1)
	h.check("independent rejoin",true,m.qualify(scope,Room).member.instance>int(h.expected.membership.serial))
	request = Cases.Timers.Cases.request(c,2,Cases.PACK+"consume",row.actor,63)
	h.check("bind replacement",true,r.start(c.provider,request).ok and r.acknowledge(c.provider,scope,2))
	if not h.result().ok: return
	await course._aim(h,row)
	await course._click(h,KEY_4)
	await h.frames(12)
	h.check("claim replaces hall",true,r.view(2).locals.heard and not c.placed_people.guild.opened() and c.placed_people._choice.is_empty())
	h.check("QUEST claim requires native state",true,r.has_native_state())
	h.check("release all claims",true,r.release(c.provider,scope,2) and r.release(c.provider,scope,1))
	if not await course.open_menu(h): return
	if not await course.press(h,KEY_R,"confirm"): return
	h.check("confirmation identifies variant",true,h.shell.windows.top().data.text.contains("Renamed Keepers (North)"))
	h.check("resign exception",true,m.qualify(scope,Second).policy.rules.resign==false)
	await course.press(h,KEY_N,"")

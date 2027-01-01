extends RefCounted
## Intentional late failures after real book, candle, ingredient and potion
## selections, isolated from the separate stock-pile and actor evidence.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Data = preload("res://scripts/data/loot.gd")
const Light = preload("res://scripts/item/portable_light.gd")
const PROFILES := ["control-empty","control-real","control-missing","control-bound"]
const ITEMS := ["dfu-item-008","dfu-item-269","book-0","potion-221871","recipe-221871","dfu-item-287"]

func install(mods: RefCounted) -> bool:
	var helper: RefCounted = load("res://tests/loot_assignment_cases.gd").new()
	var path: String = mods.root.path_join("Mods/Retry")
	var rows := [{"id":"control-zero","value":helper.table({})}]
	var additions := []
	for id: String in ITEMS:
		var pool := "select-"+id
		rows.append({"id":pool,"value":helper.record("pool",{"provider":"item.generated-v1","candidates":[id]})})
		additions.append(helper.stage(id,pool))
	rows.append({"id":"control-unavailable","value":helper.record("pool",{"provider":"pending.map","candidates":["outside"]})})
	for key: String in PROFILES:
		var stages: Array = additions.duplicate(true)
		if key == "control-empty": stages = [helper.stage("zero","control-unavailable","chance",0)]
		if key == "control-missing": stages.append(helper.stage("late","control-unavailable"))
		var profile: Dictionary = helper.profile("control-zero",{},stages)
		profile.gold = ""
		if key == "control-bound": profile.limit = ITEMS.size()-1
		rows.append({"id":key,"value":profile})
	var pair: Dictionary = helper.stage("potion","select-potion-221871","chance",100)
	pair.count = 2
	var double_dose: Dictionary = helper.profile("control-zero",{},[pair])
	double_dose.gold = ""
	rows.append({"id":"control-pair","value":double_dose})
	var manifest := {"manifest_version":1,"id":"retry.loot","name":"Loot retry","version":"1.0.0","capabilities":["data.loot-v1"],"content":["records.json"]}
	return Mods._put(path.path_join("mod.json"),manifest) and Mods._put(path.path_join("records.json"),Mods.envelope("item.loot","catalog","add",rows)) and Mods._enable(mods,"retry.loot")

func run(h, probe, folder: String) -> void:
	var decoder := preload("res://scripts/data/classic_image.gd").new()
	var atlas := FileAccess.get_file_as_bytes(folder.path_join("TEXTURE.254"))
	var icon := decoder.decode(atlas,"TEXTURE.254",0,0)
	h.check("interleaved single-frame 0x101 icon",true,icon.ok)
	if not icon.ok: return
	# Independent row walk, origin 24222 + 284, stride 256, 7 by 9.
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(icon.indices)
	h.check("external gem pixels","8d86267ea377dff0eeaf3fa4c80eab9b521cb50e615ec0bbbe2bc29d551cd12b",hash.finish().hex_encode())
	var offset := atlas.decode_u32(28)
	atlas.encode_u32(offset+10,90)
	h.check("malformed interleaved extent rejected",false,decoder.decode(atlas,"TEXTURE.254",0,0).ok)
	atlas.encode_u32(offset+10,91)
	atlas.encode_u16(offset+20,2)
	h.check("unrecognized multi-frame layout rejected",false,decoder.decode(atlas,"TEXTURE.254",0,0).ok)
	probe.profiles = PROFILES+["control-pair"]
	probe.candidates = ITEMS
	if not h.admit(probe): return
	var a: RefCounted = h.core.items
	var scope: String = h.core.gates.session
	var declarations: Dictionary = a.loot.definition("control-real","profile").record
	var old: Dictionary = declarations.duplicate(true)
	declarations.value.stages[-1].pool = "absent-after-every-good-stage"
	declarations.fields.stages = {"provider":"broken","token":"wrong-stage"}
	declarations.fields.provenance = {"provider":"later","token":"later-provenance"}
	var subset := {"control-real":declarations,"control-zero":a.loot.definition("control-zero","table").record}
	for s: Dictionary in old.value.stages: subset[s.pool] = a.loot.definition(s.pool,"pool").record
	var invalid := Data.new().validate_references({"item.loot:catalog":{"records":subset}})
	h.check("late stage fault blames stages",true,invalid.any(func(issue): return issue.get("token") == "wrong-stage" and issue.get("target") == "absent-after-every-good-stage"))
	h.check("detached failed replacement leaves live profile",old,a.loot.definition("control-real","profile").record)
	var lamp: Dictionary = a.definition("dfu-item-269").record.value
	lamp.special.interval_ms = 0
	h.check("zero elapsed interval rejected",false,Light.reason(lamp).is_empty())
	for id: String in PROFILES+["control-pair"]:
		var create := {"session":scope,"context":"source","action":"create","request":"make-"+id,"name":id}
		var made: Dictionary = a.collections.execute(probe,create)
		h.check("create "+id,true,made.ok)
		if not made.ok: return
		a.collections.release_delivery(probe,create)
		var target: Dictionary = made.collection.id
		var req := {"session":scope,"context":"source","request":id,"source":id,"generation":"generation","profile":id,"level_mode":"fixed","level":1,"body":"male-human","destination":target}
		var start: Dictionary = h.core.randomness.snapshot()
		probe.reject_admit = id == "control-real"
		var result: Dictionary = a.loot.assign(probe,req)
		if id == "control-pair":
			var records: Array = a.collections._records(target)
			h.check("100 percent check once, singleton picks cost no draws",1,h.core.randomness.snapshot().sources.loot.logical_count-start.sources.loot.logical_count)
			h.check("one chance awards both individual doses",true,result.ok and records.size()==2 and records[0].id!=records[1].id and records.all(func(r): return r.profile=="potion-221871" and r.quantity==1))
			continue
		h.check("no partial publication "+id,0,a.collections._records(target).size())
		var before: Dictionary = h.core.randomness.snapshot()
		if id == "control-real":
			# book-0 alone has two neutral styles. Its constructor follows selection.
			var pending: Dictionary = a.loot.projection(probe,req).assignment
			h.check("guaranteed additions skip chance rolls",false,pending.draws.keys().any(func(k): return k.begins_with("stage-roll-")))
			h.check("singleton pools cost no draws beyond book cover",1,before.sources.loot.logical_count-start.sources.loot.logical_count)
			h.check("refused by receiver","admission_rejected",result.kind)
			if result.kind != "admission_rejected": h.observations.failure = result; return
			probe.reject_admit = false
			probe.fail_ack = true
			var follow: Dictionary = a.loot.assign(probe,req)
			h.check("interrupted downstream only",true,follow.get("published",false))
			var committed: Array = a.collections._records(target).duplicate(true)
			h.check("all authored units once",ITEMS.size(),committed.size())
			probe.fail_ack = false
			var recovered: Dictionary = a.loot.assign(probe,req)
			h.check("only source fact survives",true,recovered.ok and not a.loot.claimed(a.operation_key(probe,req)))
			h.check("reopen current assignment",recovered,a.loot.assign(probe,req))
			h.check("same exact contents after delivery",committed,a.collections._records(target))
		else:
			var kinds := {"control-empty":"empty","control-bound":"loot_work_bound","control-missing":"required_loot_provider"}
			h.check("specific result "+id,kinds[id],result.kind)
			if id == "control-empty": h.check("zero chances skip every draw",start,before)
			if id == "control-missing":
				var stalled: Dictionary = a.loot.projection(probe,req).assignment
				h.check("late absence retains prior choices",ITEMS+["outside"],stalled.selected.map(func(entry): return entry.profile))
			h.check("identical response "+id,result,a.loot.assign(probe,req))
		h.check("retry has no draws "+id,before,h.core.randomness.snapshot())
	h.observations.samples_complete = true

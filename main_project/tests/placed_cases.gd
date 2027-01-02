extends "res://tests/settlement_cases.gd"

const HOST := "packs/ph#exterior"
const BURGLEY := "packs/classic#place-04329"

func inputs(h) -> void:
	var registry: RefCounted = h.host.controller.providers.definitions
	h.observations.rooms = []
	for address in [[SITE,"placement-00003"],[BURGLEY,"placement-00000"],[SITE,"placement-00000"],[SITE,"placement-00001"],[SITE,"placement-00002"]]:
		var input: Dictionary = registry.point_query("layout.inputs",{"op":"street-input","site":address[0],"placement":address[1]})
		var read: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":HOST,"site":address[0],"placement":address[1]})
		h.check("room inputs "+str(address),true,input.ok and read.ok)
		if not h.result().ok: return
		var data: Dictionary = input.data.location_assembly
		for b: Dictionary in read.area.buildings:
			if b.placement!=address[1] or (b.access.type!=15 and b.access.type!=9): continue
			for room: Dictionary in data.doorways.interiors:
				if b.building!=room.building: continue
				var people: Array = data.streets.people.filter(func(v): return v.interior==room.id)
				var links: Array = data.doorways.links.filter(func(v): return v.get("interior")==room.id)
				h.observations.rooms.append([address,b.building,b.access.type,room.id,people,links.map(func(l):return l.id),input.data.placements[0].get("grid",[])])
	h.check("stock room definitions",true,h.observations.rooms.size()>=2)
	if not h.result().ok: return
	_asymmetric(h)
	_identities(h,registry)

func _identities(h, registry: RefCounted) -> void:
	# Use the real allocator and publication with controlled access aliases and
	# a repeated block. No commit of these fixture actors into a play session.
	var owner := preload("res://scripts/npc/placed_people.gd").new(registry)
	var stock: Dictionary = registry.point_query("char.biography",{"op":"banks","ids":["Breton"]})
	h.check("narrow name publication",true,stock.ok and stock.banks.size()==1)
	if not h.result().ok: return
	for seed: int in [232000,29583]:
		for i in 2:
			h.check("isolated preview "+str(seed),"Uthywyr Ashford" if seed==232000 else "Edwyctor Woodhouse",Policy.generate("Breton",stock.banks.Breton,seed,0))
	h.check("no accidental classic fallback","",Policy.Names.region_bank("packs/north#region-130",{}))
	h.check("extended region",FAMILY,Policy.Names.region_bank("packs/north#region-130",{"packs/north#region-130":FAMILY}))
	_name_consumers(h,registry)
	if not h.result().ok: return
	var roster := {}
	var containers := []
	var custody = preload("res://scripts/world/fixture_access.gd")
	var literal := {"male":[["O’"],["Neil"]],"female":[["Brí"]],"join":" - ","surname":[["de  León"]],"pattern":"family"}
	var preview := Policy.Names.preview(FAMILY,literal,0,0)
	h.check("literal joins and internal spacing",["O’Neil - de  León","family"],[preview.name,preview.pattern])
	h.check("malformed pattern ID",false,Policy.Names.preview(FAMILY,literal.merged({"pattern":"call()"},true),0,0).ok)
	h.check("missing bank","missing",registry.point_query("char.biography",{"op":"banks","ids":["absent"]}).kind)
	h.check("declared region fallback","Nord",Policy.Names.region_bank("packs/north#region-130",{},"Nord"))
	var addresses := []
	for placement in ["placement-00003","placement-00003","placement-00004"]:
		var room := preload("res://scripts/loc/room_population.gd").new()
		room.host = HOST
		room.room = [SITE,SITE,placement,"building-0014","general-store"]
		room.establishment = Policy.address(room.room.slice(0,4))
		containers.append(custody.custody(Policy.fixture_id(room.room,"packs/inn.staff#drawer")))
		room.profile = registry.point_query("world.arrivals",{"op":"placed","host":HOST,"room":room.room,"region":"packs/classic#region-17"})
		room.next_serial = owner.serial
		var row := {"record":CLERK,"source":"packs/classic#rmb||"+CLERK,"key":CLERK,"service":{},"seed":232000,"gender":0}
		var planned := owner._assign(room,row,"original",{},{"type":4,"name":"Ar’lé Snow"})
		h.check("fixed individual",true,planned.ok and planned.fact.name=="Ar’lé Snow")
		if not h.result().ok: return
		addresses.append(planned.actor)
		owner._publish(planned.actor,planned.fact)
		owner.serial = room.next_serial
		roster[planned.actor] = planned.fact
		var rename := owner._assign(room,row,"original",{"name":"L’Autre"},{})
		h.check("display override keeps settled assignment",true,rename.actor==planned.actor and rename.fact.name=="Ar’lé Snow")
	h.check("door aliases share fixture, repeated layout isolated",true,containers[0]==containers[1] and containers[0]!=containers[2])
	h.check("both entrances share one, copied block has another",["placed-1","placed-1","placed-2"],addresses)
	var p := {"schema":owner.persistence.VERSION,"news":[],"serial":2,"people":roster,"changes":{},"restrictions":{},"reservations":{},"room":[],"slots":{}}
	h.check("valid unloaded actors",true,owner.persistence.save_validate(p).ok)
	var broken := p.duplicate(true)
	broken.people["placed-2"] = broken.people["placed-1"]
	h.check("duplicate assignment refused",false,owner.persistence.save_validate(broken).ok)
	broken = p.duplicate(true)
	broken.room = roster["placed-1"].room
	h.check("missing active slot refused",false,owner.persistence.save_validate(broken).ok)
	broken = p.duplicate(true)
	broken.reservations["lost/talk"] = {"actor":"lost","action":"talk","mode":"observe","quest":"errand"}
	h.check("orphaned reservation refused",false,owner.persistence.save_validate(broken).ok)
	var bank := {"male":[["Jean-Luc"]],"female":[["Özlem"]],"join":" ","surname":[]}
	h.check("absent surname and Unicode","Özlem",Policy.generate(FAMILY,bank,1,1))
	bank.male = [[]]
	h.check("missing required parts refused","",Policy.generate(FAMILY,bank,1,0))
	h.check("no fallback bank","",Policy.generate("Breton",[],1,0))
	var disposition = preload("res://scripts/item/visit_custody.gd")
	var state := {"quest":false,"bindings":{},"provenance":{"household":"old-stock"}}
	h.check("household provenance","household",disposition.property_kind({"state":state}))
	state.quest = true
	h.check("protection precedes household","protected",disposition.property_kind({"state":state}))
	var rules: Dictionary = registry.point_query("world.arrivals",{"op":"placed","host":HOST,"room":[SITE,SITE,"placement-00003","building-0014","general-store"],"region":"packs/classic#region-17"}).furniture
	for model in [41035,41037,41808]:
		h.check("shelves first "+str(model),["shop","reading","decoration"],[Policy.classify(rules,model,9),Policy.classify(rules,model,11),Policy.classify(rules,model,18)])
	h.check("temple and guild membership",[11,14],rules.members)
	var changed := Policy.patch({"fixtures":{"x":{"role":"reading","members":true,"work":"book","model":41805}}},{"fixtures":{"x":{"role":"storage","container":"drawer"}}},[])
	h.check("role replacement retires old fields",{"role":"storage","container":"drawer","model":41805},changed.fixtures.x)
	var profile := {"guilds":[60,806],"merchants":{"9":"sell-repair"}}
	var shop := {"type":9,"faction":0}
	var guild := Policy.service(profile,shop,{},60,{})
	h.check("no guild from affiliation alone",true,Policy.service(profile,shop,{"ggroup":17},60,{}).is_empty() and Policy.service(profile,shop,{},806,{}).is_empty())
	h.check("divine exception",true,Policy.service(profile,{"type":14,"faction":26},{"ggroup":17},60,{}).get("id")=="guild-60")
	var sample := preload("res://scripts/loc/room_population.gd").new()
	sample.clock = {"hours":false,"hour":23,"holiday":false}
	sample.rule = shop
	sample.establishment = "guildhall"
	var provider := {"active":true,"actor":"placed-1","provider":true,"service":guild,"flags":{"qualified":true},"spec":{}}
	var access = preload("res://scripts/econ/provider_access.gd")
	h.check("guild closed","closed",access.resolve(sample,provider).reason)
	provider.flags["after-hours"] = true
	h.check("fabricated flags cannot reopen staffing","closed",access.guild_staff(sample,provider).reason)
	sample.clock.hours = true
	provider.flags = {}
	h.check("public audience","",access.guild_staff(sample,provider).reason)
	provider.flags.permission = true
	h.check("independent restriction","restricted",access.resolve(sample,provider).reason)
	sample.rule = {"type":18,"faction":806}
	h.check("members only house",false,sample.permitted(provider))
	provider.flags.member = true
	h.check("membership does not clear restriction",true,sample.permitted(provider) and access.resolve(sample,provider).reason=="restricted")
	provider.flags.ownership = true
	h.check("ownership prevents presence",false,sample.permitted(provider))
	h.check("authored media guard",true,Policy.art({"provider":"inn.staff","key":"staff","type":"image"}) and not Policy.art({"provider":"inn.staff","key":"staff","type":"model"}))

const CLERK := "record-00661"
const SHOP_NAME := "Uthywyr Ashford"
const EXTRA_PERSON := "packs/inn.staff#assistant"
const INN := "rmb-00000-0009-record-00416-33"
var use := preload("res://tests/exterior_area_cases.gd").new()

func _aim(h, row: Dictionary) -> Dictionary:
	h.aim(row.point+Vector3.UP*1.20+h.core.world.spatial.translation)
	await h.frames(4)
	return h.core.interactions.target().get("target",{})

func _click(h, code: Key) -> Dictionary:
	await use._press(h,code)
	return await use._click_entrance(h)

func _market_mask(h, row: Dictionary) -> bool:
	var c: RefCounted = h.core
	var scope: String = c.gates.session
	var before: Dictionary = c.factions.reaction(scope,row.affiliation)
	if not before.ok: return false
	var key := await preload("res://tests/effect_gear.gd").equip(h,"dfu-item-135","artifact-masque")
	if key.is_empty(): return false
	var talk := preload("res://tests/talk_cases.gd").new()
	if not await talk._merchant(h,self,row): return false
	var actual: Dictionary = c.conversation.speaker.get("reaction",{})
	var bonus: int = int(c.actors.talk_inputs(scope,"").personality)/5
	h.observations.mask = [before,actual,bonus]
	h.check("Masque reaches actual merchant greeting",true,before.group>=0 and bonus>0 and actual.get("live")==bonus and actual.value==before.value+bonus and actual.standing==before.standing)
	if not h.result().ok: return false
	for i in 3:
		if not c.conversation.busy(): break
		await use._press(h,KEY_ESCAPE)
	await h.frames(3)
	var inv: RefCounted = h.shell.inventory_view
	if not h.shell.open_inventory().ok: return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	var slot: String = c.items.equipment._actors[c.player_actor].items[key].slot
	var removed: Dictionary = inv.activate(inv._capture(c.items._possessions[key],inv.context,slot))
	if not removed.ok: return false
	inv.close()
	await h.frames(3)
	var after: Dictionary = c.factions.reaction(scope,row.affiliation)
	h.check("no lasting merchant modifier",true,after.ok and after.value==before.value and after.standing==before.standing)
	await use._press(h,KEY_2)
	return h.result().ok

func visit(h, key := CLERK, label := "stock", modified := false) -> bool:
	var c: RefCounted = h.core
	var npc: RefCounted = c.placed_people
	var room: RefCounted = npc.live
	h.check("current room before targeting "+label,true,room!=null and room.rows.has(key) and room.rows[key].active and not is_instance_valid(h.shell.greeting))
	if not h.result().ok: return false
	var row: Dictionary = room.rows[key]
	var fact: Dictionary = npc.people[row.actor]
	var route := [Vector2(0.6,1.45),Vector2(-3.2,1.45),Vector2(-3.2,-1.85),Vector2(-0.35,-1.85)]
	if label=="market" and not await _market_approach(h,row,route): return false
	var target := await _aim(h,row)
	h.observations[label] = {"room":room.room,"people":npc.people.duplicate(true),"point":row.point,
		"actor":row.actor,"target":target.get("placed",{}),"range":target.get("distance"),"clock":room.clock,"position":_position(h),
		"poses":room.rows.values().map(func(r):return [r.key,r.point,r.active,r.faction,r.provider])}
	h.check("nearest solid placed body "+label,true,npc.current(target) and target.actor==row.actor and target.distance<=6.4)
	if not h.result().ok: return false
	if not modified:
		h.check("merchant in exact establishment "+label,true,row.faction==510 and row.provider and fact.service.owner==room.establishment and fact.service.capability=="sell-repair")
		if key==CLERK: h.check("DFU flags/address/ordinal/key", [0,197,196622,232000,SHOP_NAME],[fact.gender,room.location_index,room.building_key,fact.seed,fact.name])
		else: h.check("other occupants are not providers",1,room.rows.values().filter(func(v):return v.provider).size())
	if not h.result().ok: return false
	var now: Dictionary = h.observations[label]
	await use._press(h,KEY_3)
	await _clear_feedback(h)
	var info: Dictionary = await use._click_entrance(h)
	now.info = info
	h.check("public name only "+label,true,info.get("reason")=="You see "+fact.name+"." and not info.has("interaction") and not info.has("service"))
	var notices: RefCounted = h.shell.gameplay_hud.notices
	now.notice = notices.current.duplicate(true)
	h.check("public routine line "+label,true,now.notice.get("text")==info.reason and c.gates.gameplay_input() and h.shell.windows.top().is_empty())
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,label+"-person")
	await _clear_feedback(h)
	h.check("name clears without a window "+label,true,notices.current.is_empty() and c.gates.gameplay_input())
	for mode: String in ["grab","talk"]:
		await use._press(h,KEY_2 if mode=="grab" else KEY_4)
		await _clear_feedback(h)
		var result: Dictionary = await use._click_entrance(h)
		now[mode] = result
		var offer: Dictionary = result.get("interaction",{})
		h.check("provider "+label+" "+mode,true,result.ok and c.conversation.menu==offer and offer.get("actor")==row.actor and offer.action==mode and offer.service.provider==row.actor and offer.service.owner==fact.service.owner and offer.service.service==fact.service.id and offer.dialogue)
		if not h.result().ok: return false
		await use._press(h,KEY_S)
		if offer.service.capability in ["sell","sell-repair"] and offer.service.reason=="":
			if not await _goods(h,label+"-"+mode,false): return false
		else:
			h.check("unavailable service "+mode,true,h.shell.windows.top().get("data",{}).get("kind")=="information" and c.conversation.speaker.is_empty())
			await use._press(h,KEY_ENTER)
			await use._press(h,KEY_ESCAPE)
		h.check("leave menu "+mode,true,c.gates.gameplay_input() and not c.conversation.busy())
	var denied := await _click(h,KEY_1)
	h.check("no Steal fallthrough "+label,true,denied.kind=="blocked" and denied.reason.is_empty() and not denied.has("interaction"))
	await use._press(h,KEY_2)
	if h.stage=="town-door":
		var eye: Vector3 = h.shell.view_camera.global_position
		var wall: StaticBody3D = load("res://tests/civilian_cases.gd").new()._wall(h,eye.lerp(row.point+Vector3.UP*1.2,0.45),Vector3(0.05,1.0,0.6))
		await h.frames(3)
		var blocked: Dictionary = await use._click_entrance(h)
		h.check("nearer solid wins",true,not blocked.has("interaction") and not c.interactions.target().get("target",{}).has("placed"))
		wall.free()
		await h.frames(3)
		h.check("original resumes",true,npc.current(target))
	if label=="market" and h.result().ok:
		if h.stage=="created-travel" and not await _market_mask(h,row): return false
		var sources := {}
		if not await _leg(h,"market shelf aisle",Vector2(-0.4,-2.30),false): return false
		h.observations.market_shelves = sources
		for record in ["record-00519","record-00520","record-00522"]:
			var fixture: Dictionary = room.fixtures.get(room.room[2]+"/"+record,{})
			h.check("market fixture "+record,true,fixture.get("model")== (41012 if record=="record-00522" else 41046) and fixture.facts.role=="shop")
			if not h.result().ok: return false
			var hit := await _aim_fixture(h,record)
			var cost := _measure_fixture(c.interactions,record)
			sources[fixture.facts.stock] = [fixture.bounds,hit.get("fixture",{}).get("record"),hit.get("distance"),cost]
			h.check("reachable market shelf "+record,true,cost.size()==64 and hit.fixture.stock==fixture.facts.stock and hit.distance<=3.2 and c.interactions._access(hit).ok)
			if not h.result().ok: return false
			h.check("market browse "+record,true,(await _click(h,KEY_2)).ok)
			if not await _goods(h,record,true): return false
		if not h.result().ok or not await _leg(h,"market aisle return",route.back(),false): return false
		h.check("three independent stock sources",3,sources.size())
		h.check("market seed and assignment",[29583,"Edwyctor Woodhouse"],[fact.seed,fact.name])
		route.reverse()
		route.pop_front()
		route.append(Vector2(0.625,5.35))
		for corner in route:
			if not await _leg(h,"return "+str(corner),corner,false): return false
	return h.result().ok

func _market_approach(h, row: Dictionary, route: Array) -> bool:
	h.observations.market_count = h.core.placed_people.live.fixtures.size()
	var owner: Node = h.core.world._assembly().mechanism_owner()
	var doors: Array = owner._states.values().filter(func(state):return state.frame.origin.distance_to(Vector3(-3.2,1.125,-0.075))<0.01)
	h.check("market partition",1,doors.size())
	if not h.result().ok: return false
	var key: String = doors[0].key
	h.check("back room out of view",true,not (await _aim(h,row)).has("placed") and not owner.projection(key).open)
	if not h.result().ok: return false
	for corner in route:
		if not await _leg(h,"market "+str(corner),corner,false): return false
		if corner!=route[1]: continue
		h.aim(owner._states[key].frame.origin)
		await h.frames(5)
		h.observations.leaf = h.core.interactions.target()
		h.check("back room door",key,h.observations.leaf.get("target",{}).get("key",""))
		if not h.result().ok: return false
		h.observations.opening = await _click(h,KEY_2)
		for tick in 160:
			if not owner.projection(key).moving: break
			await h.frames(1)
		h.check("ordinary leaf opens",true,owner.projection(key).open)
		if not h.result().ok: return false
		if not await _leg(h,"clear of leaf",Vector2(-3.65,1.05),false): return false
		var target := await _aim(h,row)
		h.observations.distant = target
		h.check("distant merchant in sight",true,target.get("actor")==row.actor and target.distance>6.4)
		if not h.result().ok: return false
		await use._press(h,KEY_3)
		await _clear_feedback(h)
		var info: Dictionary = await use._click_entrance(h)
		h.check("Info across room","You see "+h.core.placed_people.people[row.actor].name+".",info.get("reason"))
		if not h.result().ok: return false
		await use._press(h,KEY_2)
		await _clear_feedback(h)
		var far: Dictionary = await use._click_entrance(h)
		h.observations.far = far
		var note: Dictionary = h.shell.gameplay_hud.notices.announcement
		h.check("out of reach",true,far.get("notice_key")=="too_far" and not far.has("interaction") and note.get("text")=="You are too far away..." and is_equal_approx(note.until-note.last,1.5) and h.core.gates.gameplay_input())
		if not h.result().ok: return false
		if h.rendered: await h.capture(h.host,"far")
		await _clear_feedback(h)
		if not await _leg(h,"through partition",Vector2(-3.2,0.65),false): return false
	return true


const ROOT := "res://tests/fixtures/"
const CLERK_OVERRIDE := "packs/inn.staff#clerk"
const FAMILY := "packs/inn.staff#family"
const INN_PERSON := "packs/inn.staff#itinerant"
const Policy = preload("res://scripts/data/placed_policy.gd")

static func file_input(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(ROOT+name))

static func package_patch(change: Dictionary) -> Dictionary:
	return Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"placed":change}}])

static func setup(h, repair := false) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/InnStaff")
	var manifest := file_input("InnStaff/mod.json")
	var content := file_input("InnStaff/staff.json")
	var policy: Dictionary = content.entries[0].value.placed
	var loose := file_input("inn_staff_loose.json")
	if FileAccess.file_exists(h.sandbox.path_join("work")):
		content.entries[0].value.talk = {"work_roles":[1],"work_odds":100,"referral":"first"}
		policy.slots[CLERK_OVERRIDE].castle = true
		loose.entries[0].value.talk = {"castle_odds":0}
		if FileAccess.file_exists(h.sandbox.path_join("work-policy")):
			content.entries[0].value.talk = {"work_roles":[],"work_picker":true,"work_refresh":"daily","work_retry":false}
			loose.entries[0].value.talk = {"castle_odds":100}
			policy.slots[EXTRA_PERSON].castle = true
			policy.slots[CLERK_OVERRIDE].successors.deputy.merge({"castle":true,"affiliation":{"mode":"exact","id":"packs/lantern.pack#chapter"}})
	if FileAccess.file_exists(h.sandbox.path_join("regional")):
		loose.entries[0].value.talk = {"local_news":false,"questions":[5,0,50,0,5,0,0,0],"allowance":2}
	if FileAccess.file_exists(h.sandbox.path_join("standing")):
		if FileAccess.file_exists(h.sandbox.path_join("updates")) and FileAccess.get_file_as_string(h.sandbox.path_join("updates")).begins_with("mod"):
			loose.entries[0].value.talk = {"local_news":false,"questions":[5,0,50,0,5,0,0,0],"allowance":2}
		policy.slots[CLERK_OVERRIDE].affiliation = {"mode":"exact","id":"packs/lantern.pack#neighbor"}
		policy.slots[EXTRA_PERSON].affiliation = {"mode":"exact","id":"packs/lantern.pack#neighbor"}
		loose.entries[0].value.placed.slots[CLERK_OVERRIDE].affiliation = {"mode":"exact","id":"packs/lantern.pack#chapter"}
	if h.stage=="town-placed-invalid" and not repair:
		var clash: Dictionary = policy.slots[CLERK_OVERRIDE].duplicate(true)
		clash.erase("service")
		var cases := {"z-clash":{"packs/inn.staff#conflict":clash},"z-missing":{CLERK_OVERRIDE:{"bank":"packs/inn.staff#missing"}}}
		for key: String in cases:
			manifest.content.append(key+".json")
			if not Mods._put(root.path_join(key+".json"),package_patch({"slots":cases[key]})): return false
	if h.stage=="town-placed-invalid" and not repair:
		var wrong := {"z-fiction":{"fixtures":{"packs/inn.staff#case":{"work":"absent-work"}}},
			"z-duplicate":{"fixtures":{"packs/inn.staff#double":policy.fixtures["packs/inn.staff#drawer"]}},
			"z-part":{"banks":{FAMILY:policy.banks[FAMILY].merged({"male":[[]]},true)}}}
		for key: String in wrong:
			manifest.content.append(key+".json")
			if not Mods._put(root.path_join(key+".json"),package_patch(wrong[key])): return false
	if h.stage=="town-placed-recovery":
		policy.fixtures.erase("packs/inn.staff#drawer")
	if h.stage in ["town-placed-read","town-placed-drain","town-placed-empty"]:
		loose.entries[0].value.placed.fixtures["packs/inn.staff#drawer"] = {"tint":"a0d8ff"}
		var bank: Dictionary = policy.banks[FAMILY]
		bank.male = [["Léa d’Or"]]
		bank.female = [["Léa d’Or"]]
		policy.slots[CLERK_OVERRIDE].poses = [[0,0,0]]
		policy.slots[INN_PERSON].erase("name")
		policy.slots[INN_PERSON].bank = FAMILY
	if h.stage in ["town-placed-hours","town-placed-book","town-placed-book-read"]:
		loose.entries[0].value.placed.fixtures["packs/inn.staff#case"].members = true
		policy.slots[CLERK_OVERRIDE].presence = [6,23]
	if h.stage=="town-placed-block":
		# A small synthetic exported image exercises the asset provider in the
		# fallback case. Keep all stock and author-example renders unchanged.
		manifest.capabilities.append("data.media-v1")
		manifest.content.append("media.json")
		var marker := Image.create(22,64,false,Image.FORMAT_RGBA8)
		marker.fill(Color.CHOCOLATE)
		if DirAccess.make_dir_recursive_absolute(root)!=OK or marker.save_png(root.path_join("marker.png"))!=OK: return false
		var asset := {"schema":"media-declarations-v1","kind":"export","type":"image","file":"marker.png","profile":"png-v1"}
		if not Mods._put(root.path_join("media.json"),Mods.envelope("media.assets","exports","add",[{"id":"pin","value":asset}])): return false
		loose.entries[0].value.placed.slots[CLERK_OVERRIDE].art = {"provider":"inn.staff","key":"pin","type":"image"}
		policy.slots[CLERK_OVERRIDE].poses = [[0,9,0],[0,0,0]]
		policy.slots[EXTRA_PERSON].required = false
		policy.slots[EXTRA_PERSON].poses = [[0,9,0],[0,0,0]]
	if h.stage=="town-placed-inn" and FileAccess.file_exists(h.sandbox.path_join("regional")):
		var west := "packs/classic#region-17"
		var spec := {"areas":{west:{"plague":{"start":100,"guard":false,"recovery":100}}},
			"closures":[{"region":west,"service":"train","kind":"plague","phase":"ongoing"},
				{"region":west,"service":"sell-repair","kind":"plague","phase":"ongoing"}]}
		var patch := Mods.envelope("faction-quest.inputs","packs/dfu","patch",[{"id":"province-borders","value":{"regional_v1":spec}}])
		if not Mods._put(mods.root.path_join("Overrides/quarantine.json"),patch): return false
	if not Mods._put(root.path_join("mod.json"),manifest) or not Mods._put(root.path_join("staff.json"),content): return false
	if not Mods._put(mods.root.path_join("Overrides/placed.json"),loose): return false
	return repair or Mods._enable(mods,"inn.staff")

static func repair_package(h, ticket: int) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	if not setup(h,true): return false
	controller.mods.rescan()
	h.check("invalidated private draft",true,registry.check_commit(ticket,controller.mods).get("kind")=="stale" and not registry.reserve_commit(ticket,controller.mods).ok)
	controller.check_content()
	h.check("repair prepares cleanly",true,controller.prepared_content.ok and controller.prepared_content.ticket!=ticket)
	return h.result().ok

static func published(h) -> void:
	var registry: RefCounted = h.host.controller.providers.definitions
	var query := {"op":"placed","host":HOST,"room":[SITE,SITE,"placement-00003","building-0014","general-store"],"region":"packs/classic#region-17"}
	var result: Dictionary = registry.point_query("world.arrivals",query)
	var ticket: int = registry.content_ticket()
	h.check("loose membership wins only",true,result.fixtures["record-00650"].members==(h.stage in ["town-placed-hours","town-placed-book","town-placed-book-read"]) and result.fixtures["record-00650"].work=="book-0" and result.fixtures["record-00651"].role=="storage")
	var clerk: Dictionary = result.get("slots",{}).get(CLERK,{})
	var art: Variant = {"provider":"inn.staff","key":"pin","type":"image"} if h.stage=="town-placed-block" else [184,2]
	h.check("installed fields and later loose art",true,clerk.get("bank")==FAMILY and Policy.N.equal_input(clerk.art,art) and clerk.service.providers==["original","deputy"])
	if not h.result().ok: return
	result.slots.clear()
	h.check("locked private publication",true,registry.prepare(h.host.controller.mods,false).get("kind")=="locked" and not registry.commit(ticket,false).ok and registry.content_ticket()==ticket and registry.point_query("world.arrivals",query).slots.has(CLERK))

class Participant:
	extends RefCounted
	var want := ""
	var observations := 0
	var history := {}
	var stores := {}
	func placed_observe(packet: Dictionary) -> Dictionary:
		observations += 1
		packet.actor = "cannot-redirect"
		return {"effect_free":true}
	func placed_request(packet: Dictionary) -> String:
		return want if want!="" else packet.route
	func placed_confirm(packet: Dictionary) -> bool:
		history[packet.actor] = history.get(packet.actor,0)+1
		if packet.selected=="service":
			var key: String = packet.service.owner+"/"+packet.service.service
			if not stores.has(key): stores[key] = {"stock":"lot-"+str(stores.size()+1),"work":0}
			stores[key].work += 1
		return true

var consumer := Participant.new()
func _bind(h) -> bool:
	h.check("explicit pending owner participant",true,h.core.placed_people.bind_participant(h.core.provider,h.core.gates.session,consumer))
	return h.result().ok

func _choose(h, row: Dictionary, action := KEY_2) -> Dictionary:
	var t := await _aim(h,row)
	if t.get("actor")!=row.actor: return {}
	var answer := await _click(h,action)
	h.observations.last_choice = answer
	return answer.get("interaction",{})

func _return(h) -> bool:
	await _leave(h)
	if not h.result().ok: return false
	if h.stage=="town-placed-mod" and h.expected.has("deposit"):
		var w: RefCounted = h.core.world
		var f: Dictionary = w.fixtures.records.values()[0].fixture
		h.check("nonempty sale denied off-site",true,h.core.placed_people.live==null and not w.fixtures.change_property(property,w._scope,f.establishment,false,property.version))
		var copy: Array = f.room.duplicate()
		copy[2] = "placement-00004"
		var local: String = f.id.get_slice("|",5)
		var other: String = w.fixtures.custody(Policy.fixture_id(copy,local))
		h.check("copied instance has no claim on deposit",false,w.fixtures.records.has(other))
		h.check("unloaded owner still holds deposit",true,w.fixtures.validate(w.fixtures.records).ok and h.core.items.collections._records(h.expected.deposit.custody.container).has(h.expected.deposit))
		if not h.result().ok: return false
	h.aim(h.shell.view_camera.global_position+Vector3.LEFT)
	await h.frames(5)
	await use._press(h,KEY_2)
	if not await _trip(h,use,"building"): return false
	await h.frames(8)
	return h.result().ok

func outside(h) -> void:
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	h.observations.placements = []
	if not await terrain._settle(h): return
	if h.stage=="town-placed-inn":
		await _inn(h,terrain)
		return
	if not await terrain._place(h,51.2,430,180): return
	if not await terrain._place(h,62.6,856.625,-90): return
	if not await _settle_streets(h,"shop"): return
	published(h)
	if not h.result().ok: return
	await use._press(h,KEY_2)
	if h.stage=="town-placed-block":
		if not await _blocked(h,true) or not await _blocked(h,false): return
	if not await _trip(h,use,"building"): return
	await h.frames(8)
	var npc: RefCounted = h.core.placed_people
	var room: RefCounted = npc.live
	h.observations.points = room.rows.values().map(func(row):return [row.key,row.active,row.point])
	if h.stage=="town-placed-block":
		h.check("exact exported image",Vector2(22,64),room.rows[CLERK].sprite.texture.get_size())
		h.check("ordered fallback and optional absence",true,room.rows[CLERK].point==room.rows[CLERK].anchor and not room.rows[EXTRA_PERSON].active and room.rows[EXTRA_PERSON].body.collision_layer==0 and h.core.world._assembly()._committed.occupants.size()==1)
		return
	if h.stage=="town-placed-book":
		await cabinet(h,false)
		return
	if h.stage=="town-placed-hours":
		await _hours(h)
		return
	if FileAccess.file_exists(h.sandbox.path_join("membership")):
		if not await visit(h,CLERK,"clerk",true) or not await visit(h,EXTRA_PERSON,"assistant",true): return
		var merchant: Dictionary = room.rows[CLERK]
		var assistant: Dictionary = room.rows[EXTRA_PERSON]
		h.check("510 and lookalike give no guild access",true,merchant.faction==510 and merchant.actor!=assistant.actor and merchant.art==assistant.art and npc.people[merchant.actor].name==npc.people[assistant.actor].name and h.core.factions.membership.members.is_empty())
		return
	if not await _occupied_cost(h): return
	if h.stage=="town-placed-quest":
		if FileAccess.file_exists(h.sandbox.path_join("updates")):
			await load("res://tests/quest_politics_cases.gd").new().writer(h,self)
			return
		if FileAccess.file_exists(h.sandbox.path_join("standing")):
			if FileAccess.file_exists(h.sandbox.path_join("work-issuer")):
				# Start the issuing-shop course on the arrival day. The separate
				# standing course advances weeks and triggers a campaign courier.
				# Quest facts already preload this fixture via quest time and
				# fast travel. Resolve the return edge only for this course.
				var facts: Script = load("res://tests/quest_fact_cases.gd")
				h.check("issuing shop affiliations",true,room.rows[CLERK].affiliation.id==facts.ISSUER and room.rows[EXTRA_PERSON].affiliation.id==facts.OTHER and h.core.quests._instances.is_empty())
				if not h.result().ok: return
			elif not await load("res://tests/quest_fact_cases.gd").new().writer(h,self): return
			if FileAccess.file_exists(h.sandbox.path_join("work")):
				var course: RefCounted = load("res://tests/quest_play_cases.gd").new()
				if not await course.prepare_work(h): return
				if FileAccess.file_exists(h.sandbox.path_join("work-policy")):
					await course.work_policy(h,self)
					return
				await course.work_writer(h,self)
				if not h.result().ok: return
			elif FileAccess.file_exists(h.sandbox.path_join("talk")):
				await load("res://tests/talk_cases.gd").new().shop(h,self,false)
				if not h.result().ok: return
			await h._save("occupied")
			return
		if await h._save("occupied"): await load("res://tests/quest_play_cases.gd").new().play(h,self)
		return
	if h.stage in ["town-placed-property","town-placed-mod"]:
		if not await property_case(h,false): return
		if h.stage=="town-placed-property":
			await h._save("occupied")
			return
	if not await visit(h,CLERK,"clerk",true) or not await visit(h,EXTRA_PERSON,"assistant",true): return
	var clerk: Dictionary = room.rows[CLERK]
	var twin: Dictionary = room.rows[EXTRA_PERSON]
	var before: Dictionary = npc.people.duplicate(true)
	h.check("moved in place, duplicate names and art",true,clerk.point!=clerk.anchor and clerk.actor!=twin.actor and clerk.art==twin.art and Policy.N.equal_input(clerk.art,[184,2]) and before[clerk.actor].name=="Éloi" and before[twin.actor].name=="Éloi")
	if not h.result().ok or not await _return(h): return
	h.check("dormant deposit retains identity",true,h.core.world.fixtures.records==h.expected.furniture)
	h.check("exact re-entry, new activation",true,npc.people==before and npc.live.rows[CLERK].point==clerk.point and not is_instance_valid(clerk.body))
	if not h.result().ok or not _bind(h): return
	await _successors(h)

func _successors(h) -> void:
	var npc: RefCounted = h.core.placed_people
	var room: RefCounted = npc.live
	var row: Dictionary = room.rows[CLERK]
	var twin: Dictionary = room.rows[EXTRA_PERSON]
	var id: String = row.actor
	var offer := await _choose(h,row)
	var capture: Dictionary = h.core.begin_save_capture(h.core.saves,h.core.gates.session)
	h.check("real capture boundary",true,capture.ok)
	if not capture.ok: return
	var held: Dictionary = npc.persistence.save_capture({"session":h.core.gates.session})
	h.core.end_save_capture(h.core.saves,capture.token)
	h.check("open choice blocks save",true,not held.ok and held.reason=="Finish the interaction before saving.")
	if not h.result().ok: return
	h.check("original provider confirms once",true,npc.confirm(consumer,offer).ok and not npc.confirm(consumer,offer).ok and consumer.history=={id:1})
	if not h.result().ok: return
	var stock: String = room.establishment+"/sell-repair"
	h.check("owner-backed lot",true,consumer.stores.has(stock))
	if not h.result().ok: return
	var lot: String = consumer.stores[stock].stock
	h.check("independent reservation",true,npc.reserve(consumer,id,"talk","errand","observe") and not npc.reserve(consumer,id,"talk","other","replace"))
	offer = await _choose(h,row,KEY_4)
	h.check("attempt observer cannot redirect",true,consumer.observations==1 and offer.get("actor")==id and npc.cancel(consumer,offer))
	h.check("only owner releases",true,not npc.reserve(consumer,id,"talk","other","release") and npc.reserve(consumer,id,"talk","errand","release") and npc.reserve(consumer,id,"talk","errand","replace"))
	offer = await _choose(h,twin,KEY_4)
	h.check("same faction peer kept own provider",true,offer.get("route")=="service" and offer.service.service=="training" and npc.cancel(consumer,offer))
	offer = await _choose(h,row,KEY_4)
	h.check("actor and action scoped",true,offer.get("route")=="quest" and npc.cancel(consumer,offer))
	if not h.result().ok: return
	offer = await _choose(h,row)
	h.check("other action unchanged","service",offer.get("route"))
	var target: Dictionary = h.core.interactions.target().target
	h.check("failed substitution is atomic",true,not npc.substitute(consumer,target,"visitor","hidden",true) and not npc.substitute(consumer,target,"deputy","unknown",true) and npc.current(target) and npc.people.size()==2)
	h.check("authorized successor",true,npc.substitute(consumer,target,"deputy","away",true))
	if not h.result().ok: return
	var successor: String = row.actor
	h.check("no transfer or double occupation",true,id!=successor and not npc.substitute(consumer,target,"visitor","away",false) and not npc.current(target) and npc.people.size()==3 and room.rows.size()==2)
	h.check("old confirmation explained","stale",npc.confirm(consumer,offer).get("denial"))
	var fresh := await _choose(h,row,KEY_4)
	h.check("successor has own personal history",true,fresh.get("route")=="service" and fresh.actor==successor and fresh.reservation.is_empty() and npc.confirm(consumer,fresh).ok and consumer.history=={id:1,successor:1})
	h.check("same obligations survive change",true,consumer.stores.size()==1 and consumer.stores[stock]=={"stock":lot,"work":2})
	if not h.result().ok: return
	var stale := await _choose(h,row)
	h.check("original returns",true,npc.substitute(consumer,h.core.interactions.target().target,"original","away",true) and row.actor==id)
	h.check("reassign same deputy",true,npc.substitute(consumer,h.core.interactions.target().target,"deputy","away",true) and row.actor==successor)
	h.check("back to same provider still stale",true,not npc.confirm(consumer,stale).ok and consumer.stores[stock].work==2)
	h.check("restore original",true,npc.substitute(consumer,h.core.interactions.target().target,"original","away",true))
	if not h.result().ok: return
	h.check("substitute without service",true,npc.substitute(consumer,h.core.interactions.target().target,"visitor","hidden",false))
	var unstaffed := await _click(h,KEY_2)
	h.check("placement never grants authority",true,unstaffed.get("denial")=="unstaffed" and unstaffed.interaction.service.provider=="")
	h.check("return after leave",true,npc.substitute(consumer,h.core.interactions.target().target,"original","away",true))
	h.check("new authorized deputy",true,npc.substitute(consumer,h.core.interactions.target().target,"deputy","away",true))
	if not h.result().ok: return
	h.expected.staff = {"people":npc.people.duplicate(true),"changes":npc.changes.duplicate(true),"claims":npc.reservations.duplicate(true),"stale":stale,"history":consumer.history,"stores":consumer.stores}
	await h._save("occupied")

func restored(h) -> void:
	h.observations.placements = []
	var npc: RefCounted = h.core.placed_people
	if not await property_case(h,true): return
	var previous: Dictionary = h.expected.staff
	h.check("all actors, provider and role restored",true,npc.people==previous.people and npc.changes==previous.changes and npc.reservations==previous.claims and npc.live!=null)
	if not h.result().ok or not _bind(h): return
	var row: Dictionary = npc.live.rows[CLERK]
	h.check("old interaction refused after restart",true,not npc.confirm(consumer,previous.stale).ok)
	h.check("actor/name retained after bank edit and move",true,row.point==row.anchor and npc.people[row.original].name=="Éloi" and npc.people[row.actor].role=="deputy")
	var offer := await _choose(h,row)
	h.check("restored provider dispatch",true,offer.get("actor")==row.actor and offer.service.provider==row.actor and offer.service.owner==npc.live.establishment and npc.confirm(consumer,offer).ok)
	h.check("authorized revert",true,npc.substitute(consumer,h.core.interactions.target().target,"original","away",true))
	h.check("original quest released",true,npc.reserve(consumer,row.actor,"talk","errand","release"))
	if not h.result().ok or not await _return(h): return
	h.check("original stable across move and reload",true,npc.live.rows[CLERK].actor==row.original and npc.people[row.original].name=="Éloi")
	if not h.result().ok: return
	await _leave(h)
	if not h.result().ok: return
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	if not await terrain._place(h,51.2,430,180): return
	# Re-establish the same terrain window and rebasing origin as the
	# standalone inn case before crossing east into the next assignment.
	if not await terrain._settle(h) or not await terrain._place(h,65,10,90): return
	if not await terrain._settle(h): return
	await _inn(h,terrain)

func _blocked(h, furniture_failure: bool) -> bool:
	var npc: RefCounted = h.core.placed_people
	var w: RefCounted = h.core.world
	var op: RefCounted = w.crossing
	var people: RefCounted = h.core.civilians
	var old: Callable = op.observer
	await use._click_entrance(h)
	h.check("before obstruction",true,op.phase()=="greeting")
	if not h.result().ok: return false
	var tokens: Array = people.actors.values().map(func(v):return v.token)
	var count: int = h.outcomes.size()
	op.observer = func(phase: String, at: int):
		old.call(phase,at)
		if phase=="collision":
			var loc: Node = w._assembly()
			if furniture_failure:
				var item: Dictionary = loc._prepared_map_runtime.people.fixtures["placement-00003/record-00651"]
				item.shape.disabled = true
				return
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.5,1.0,0.5)
			shape.shape = box
			var body := StaticBody3D.new()
			body.add_child(shape)
			body.position = loc._prepared_map_runtime.people.rows[CLERK].point+Vector3.UP
			loc.area_root(op._work.layout).add_child(body)
			body.force_update_transform()
	await use._press(h,KEY_ENTER)
	for tick in 600:
		if not op.busy() or op.phase()=="recovery": break
		await h.frames(1)
	op.observer = old
	var out: Dictionary = h.outcomes.back()
	h.observations.blocked = out
	h.check("no uncommitted actor or lease loss",true,h.outcomes.size()==count+1 and not out.ok and out.reason.contains("record-00651" if furniture_failure else CLERK) and out.reason.contains("furniture collision" if furniture_failure else "solid obstruction") and w.outdoors() and w.playable(w._scope) and npc.live==null and npc.serial==0 and npc.people.is_empty() and not tokens.is_empty() and tokens.all(people.current))
	return h.result().ok

var activity := {}
func calendar_activity_current(request: Dictionary) -> bool:
	return request==activity

func _advance(h, duration: int, cause: String) -> bool:
	var clock: RefCounted = h.core.calendar
	var start: int = clock.query().timestamp
	activity = {"session":h.core.gates.session,"owner":"room-fixture","operation":cause,"reason":"loiter","duration_ms":duration,"start":start,"endpoint":start+duration}
	# Only the request source is controlled. Calendar validation, settlement,
	# discontinuous crossing, notification and release use the current owners.
	clock._activities["room-fixture"] = weakref(self)
	var result: Dictionary = clock.activity(self,activity)
	for i in 1000:
		if not clock.pending(): break
		result = clock.continue_pending(self,clock.scheduler.ticket())
	h.observations[cause] = result.duplicate(true)
	h.check(cause,true,result.ok and result.kind=="completed" and clock.query().timestamp==start+duration and clock.release_activity(self,activity).ok)
	clock._activities.erase("room-fixture")
	activity = {}
	return h.result().ok

func cabinet(h, restored: bool) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	h.check("no automatic open",false,is_instance_valid(w.readables._view))
	if not _bind(h): return
	h.check("reading permission owner",true,w.fixtures.bind(c.provider,c.gates.session,property))
	if not h.result().ok: return
	await _aim_fixture(h,"record-00650")
	var before: int = c.items.inventory_revision()
	property.member = true
	property.version += 1
	await _click(h,KEY_2)
	var book: Control = w.readables._view
	h.check("authorized physical bookcase",true,is_instance_valid(book) and book.current() and book.scrolling and book.edition.work.record=="book-0")
	if not h.result().ok: return
	if restored:
		h.check("cabinet passage retained",h.expected.cabinet,w._state.knowledge.bookmarks["book-0"])
		h.check("cabinet resumed on same row",[240,1],[book.scroll_offset,book._audio])
		await use._press(h,KEY_UP)
		h.check("reverse after restore",216,book.scroll_offset)
	else:
		for i in 10: book.move_page(1)
		h.check("unconditional scroll",240,book.scroll_offset)
		h.expected.cabinet = w._state.knowledge.bookmarks["book-0"].duplicate(true)
	await _revoke(h,book)
	h.check("no item granted",before,c.items.inventory_revision())
	if not restored and h.result().ok: await h._save("occupied")

func _revoke(h, book: Control) -> void:
	var c: RefCounted = h.core
	var saved: Dictionary = c.world._state.knowledge.get("bookmarks",{}).duplicate(true)
	var at: int = book.scroll_offset
	property.member = false
	property.version += 1
	book.move_page(1)
	h.check("membership loss blocks navigation",at,book.scroll_offset)
	await h.frames(5)
	h.check("revocation closes reader before marking",true,h.shell.windows.top().is_empty() and saved==c.world._state.knowledge.get("bookmarks",{}))

func _hours(h) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.placed_people
	var room: RefCounted = npc.live
	var row: Dictionary = room.rows[CLERK]
	var other: Dictionary = room.rows[EXTRA_PERSON]
	if not _bind(h): return
	h.check("shelf owner",true,c.world.fixtures.bind(c.provider,c.gates.session,property))
	if not h.result().ok: return
	var now: int = c.calendar.query().timestamp
	var start := _position(h)
	await _aim_fixture(h,"record-00650")
	var denied := await _click(h,KEY_2)
	h.check("membership required",true,denied.reason=="You need to be a member of sufficient rank to access this." and h.shell.windows.top().is_empty())
	if not h.result().ok: return
	property.member = true
	property.version += 1
	await _click(h,KEY_2)
	var book: Control = c.world.readables._view
	h.check("eligible member reads",true,is_instance_valid(book) and book.current())
	if not h.result().ok: return
	book.move_page(1)
	h.check("authorized step",24,book.scroll_offset)
	await _revoke(h,book)
	if not h.result().ok: return
	if not await _leg(h,"hours aisle",Vector2(-1.6,-0.65),false): return
	if not await _leg(h,"hours shelves",Vector2(1.25,-0.65),false): return
	now = c.calendar.query().timestamp
	if not _advance(h,23*3600000-now%86400000-30000,"before_close"): return
	var shelf := await _aim_fixture(h,"record-00652")
	var buy := await _click(h,KEY_2)
	var held_shelf: Dictionary = property.offer
	h.check("buy request through shelf",true,buy.ok and not held_shelf.is_empty() and held_shelf.access.stock==shelf.fixture.stock and held_shelf.access.establishment==room.establishment and c.world.fixtures.current(held_shelf.target,held_shelf.access))
	if not h.result().ok: return
	var offer := await _choose(h,row)
	h.check("eligible before closing",true,room.clock.hours and offer.get("service",{}).get("provider")==row.actor and npc.held(row.actor))
	if not h.result().ok: return
	room.probe = {"sight":0,"lookups":0}
	now = c.calendar.query().timestamp
	if not _advance(h,23*3600000-now%86400000,"closing"): return
	await h.frames(15)
	h.observations.closing_state = [room.clock.duplicate(),row.active,npc.held(row.actor),room._pending.duplicate()]
	h.check("23:00 service closed during deferral",true,room.clock.hour==23 and not room.clock.hours and row.active and other.active and npc.held(row.actor) and npc.pending())
	if not h.result().ok: return
	h.check("expired purchase cannot become theft",true,not c.world.fixtures.confirm_shelf(property,held_shelf) and not c.world.fixtures.browsing() and c.world.fixtures.records.is_empty())
	h.check("stale at the closing endpoint","stale",npc.confirm(consumer,offer).get("denial"))
	await h.frames(15)
	var closed := await _click(h,KEY_2)
	h.check("visible clerk gives closure",true,row.active and closed.get("denial")=="closed" and closed.interaction.dialogue and closed.reason=="This service is closed.")
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"closed")
	consumer.want = "dialogue"
	var talk := await _choose(h,row,KEY_4)
	h.check("independent dialogue",true,talk.get("selected")=="dialogue" and npc.confirm(consumer,talk).ok)
	var held := await _choose(h,row,KEY_4)
	h.aim(h.shell.view_camera.global_position+Vector3.RIGHT)
	await h.frames(22)
	h.check("held while out of sight",true,row.active and npc.cancel(consumer,held))
	await h.frames(22)
	h.check("individual departure on release",true,not row.active and other.active and not npc.pending() and not row.sprite.visible and row.body.collision_layer==0)
	if not h.result().ok: return
	h.check("quest exclusion retained",true,npc.restrict_actor(consumer,row.actor,"quest",true))
	if not _advance(h,32*3600000,"next_open"): return
	await h.frames(16)
	h.check("skipped boundaries reconcile endpoint",true,room.clock.hours and not row.active and not npc.pending() and other.active)
	var next := await _aim_fixture(h,"record-00653")
	var alone := await _click(h,KEY_2)
	h.check("different shelf without clerk",true,alone.ok and not row.active and property.offer.access.stock==next.fixture.stock and property.offer.access.stock!=held_shelf.access.stock and not c.world.fixtures.current(held_shelf.target,held_shelf.access))
	h.check("single use buy admission",true,c.world.fixtures.confirm_shelf(property,property.offer) and not c.world.fixtures.confirm_shelf(property,property.offer))
	if not h.result().ok or not await _leg(h,"clear assistant",Vector2(1.20,-0.98),false): return
	if not await _leg(h,"hours leave shelves",Vector2(-1.6,-0.98),false): return
	if not await _leg(h,"hours return",Vector2(start.x,start.z),false): return
	h.check("release exclusion",true,npc.restrict_actor(consumer,row.actor,"quest",false))
	await h.frames(20)
	h.check("returns once",true,row.active and not npc.pending() and room.rows.size()==2)
	if not h.result().ok: return
	var rest: RefCounted = c.rest
	var status: Dictionary = rest.query("loiter")
	h.observations.loiter = status
	if status.get("kind")=="allowed":
		now = c.calendar.query().timestamp
		var opened: Dictionary = rest.open_menu()
		h.check("loiter accepted",true,opened.ok and rest.start("loiter","1").get("kind")=="started")
		if not h.result().ok: return
		for i in 2000:
			if not rest.active() or rest.projection().phase=="failed": break
			rest.advance(0.05,true)
		h.check("real loiter committed one hour",true,not rest.active() and c.calendar.query().timestamp==now+3600000 and rest.close_menu().ok)
	else: h.check("room preserves denied loiter",true,status.get("kind") in ["blocked","failed"])
	if not h.result().ok: return
	consumer.want = ""
	await _aim(h,row)
	h.check("mute",true,npc.restrict_actor(consumer,row.actor,"muted",true))
	var original := await _choose(h,row)
	h.check("muted is independent",true,not original.get("dialogue",true) and npc.cancel(consumer,original))
	h.check("release mute",true,npc.restrict_actor(consumer,row.actor,"muted",false))
	npc.restrict_actor(consumer,row.actor,"ownership",true)
	await h.frames(12)
	npc.restrict_actor(consumer,row.actor,"ownership",false)
	h.check("obsolete pending departure gone",true,row.active and not npc.pending())
	h.observations.visibility = room.probe.duplicate()
	if not h.result().ok: return
	# The same view blocks an appearance until geometry really occludes it.
	npc.restrict_actor(consumer,row.actor,"hidden",true)
	h.aim(h.shell.view_camera.global_position+Vector3.LEFT)
	await h.frames(20)
	h.check("hidden without substitution",true,not row.active and other.active)
	await _aim(h,row)
	npc.restrict_actor(consumer,row.actor,"hidden",false)
	await h.frames(20)
	h.check("visible appearance deferred",true,npc.pending() and not row.active)
	if not h.result().ok: return
	var eye: Vector3 = h.shell.view_camera.global_position
	var cover: StaticBody3D = load("res://tests/civilian_cases.gd").new()._wall(h,eye.lerp(row.point+Vector3.UP*1.2,0.5),Vector3(0.08,3,3))
	await h.frames(22)
	h.check("occluded appearance commits once",true,row.active and not npc.pending() and not c.interactions.target().get("target",{}).has("placed"))
	cover.free()
	await h.frames(5)
	h.check("appearance target after occlusion",row.actor,c.interactions.target().get("target",{}).get("actor"))
	if h.result().ok: _record_guards(h,row)

func _record_guards(h, row: Dictionary) -> void:
	var c: RefCounted = h.core
	var native: RefCounted = c.placed_people.persistence
	var capture: Dictionary = c.begin_save_capture(c.saves,c.gates.session)
	h.check("settled guard sample",true,capture.ok)
	if not capture.ok: return
	var read: Dictionary = native.save_capture({"session":c.gates.session})
	var world: Dictionary = c.world.save_capture({"session":c.gates.session})
	c.end_save_capture(c.saves,capture.token)
	h.check("real current owners",true,read.ok and world.ok)
	if not h.result().ok: return
	var inputs := {"base/placed":read.payload,"base/world":world.payload}
	h.check("matching live actor and service links",true,native.save_validate_links(inputs).ok)
	if not h.result().ok: return
	for field in ["source","service","offset","room","slots"]:
		var bad := inputs.duplicate(true)
		var p: Dictionary = bad["base/placed"]
		var fact: Dictionary = p.people[row.actor]
		match field:
			"source": fact.source = "other-block"
			"service": fact.service.id = "other-service"
			"offset": fact.offset = [7,0,7]
			"room": bad["base/world"].area.instance = "other-room"
			"slots": p.slots.erase(row.key)
		h.check("refuse incompatible "+field,false,native.save_validate_links(bad).ok)
	h.check("rejected drafts preserve live target",true,c.placed_people.current(c.interactions.target().target))

func _quarantine(h,row: Dictionary) -> bool:
	var c: RefCounted = h.core
	var npc: RefCounted = c.placed_people
	var f: RefCounted = c.factions
	var scope: String = c.gates.session
	var west: String = npc.live.region
	h.check("assigned room","packs/classic#region-17",west)
	if not h.result().ok: return false
	if not _advance(h,f.politics.diplomacy+43200000-c.calendar.committed_ms(scope),"beginning"): return false
	if not h.rendered and not _bind(h): return false
	var pending := await _choose(h,row)
	h.check("plague alone permits training",true,c.world.regional(scope).conditions.plague.phase=="beginning" and pending.get("service",{}).get("reason")=="")
	if not h.result().ok: return false
	if h.rendered: await use._press(h,KEY_ESCAPE)
	if not _advance(h,f.politics.diplomacy+43200000-c.calendar.committed_ms(scope),"quarantine"): return false
	if not h.rendered:
		var result: Dictionary = npc.confirm(consumer,pending)
		h.check("stale submission",true,result.get("denial")=="quarantine" and consumer.stores.is_empty() and not npc.held(row.actor))
		h.check("no duplicate effect",false,npc.confirm(consumer,pending).ok)
	if not h.result().ok: return false
	var before := await _aim(h,row)
	var info := await _click(h,KEY_3)
	h.check("info unaffected",true,before.get("actor")==row.actor and info.get("reason","").begins_with("You see "))
	await _clear_feedback(h)
	var denied := await _choose(h,row,KEY_4)
	h.observations.denied = denied
	h.check("dialogue remains",true,denied.get("dialogue",false) and denied.service.reason=="quarantine")
	var keeper: Dictionary = npc.live.rows["record-00488"]
	var unaffected: Dictionary = npc._offer(keeper,"talk","choice").service
	h.observations.inn_during_closure = unaffected
	h.check("innkeeper unaffected",true,unaffected.get("capability")=="inn" and unaffected.provider==keeper.actor and unaffected.reason=="")
	var other := preload("res://scripts/loc/room_population.gd").new()
	other.region = "packs/classic#region-18"
	var outside: Dictionary = pending.service.duplicate()
	preload("res://scripts/econ/provider_access.gd").regional(c,scope,other,outside)
	h.check("training outside the closure","",outside.reason)
	# Feed the same current region into the merchant owner. Only the
	# declared capability closes. An independent sale stays available.
	for capability in ["sell-repair","sell"]:
		var service := {"capability":capability,"reason":""}
		preload("res://scripts/econ/provider_access.gd").regional(c,scope,npc.live,service)
		h.check("exact commerce closure "+capability,"quarantine" if capability=="sell-repair" else "",service.reason)
	if not h.result().ok: return false
	if h.rendered:
		await use._press(h,KEY_S)
		await h.frames(3)
		var prompt: Dictionary = h.shell.windows.top().get("data",{})
		h.check("training refusal","This service is suspended by quarantine.",prompt.get("text"))
		await h.capture(h.host,"quarantine")
		await use._press(h,KEY_ENTER)
		await use._press(h,KEY_ESCAPE)
		h.check("dismissal",true,c.gates.gameplay_input() and not c.conversation.busy())
		if not _bind(h): return false
	else:
		consumer.want = "dialogue"
		var speech := await _choose(h,row,KEY_4)
		h.check("explicit dialogue during closure",true,speech.get("selected")=="dialogue" and npc.confirm(consumer,speech).ok and consumer.stores.is_empty())
		consumer.want = ""
	if not h.result().ok: return false
	if not _advance(h,f.politics.diplomacy+43200000-c.calendar.committed_ms(scope),"lifted"): return false
	h.check("restriction ended","ending",c.world.regional(scope).conditions.plague.phase)
	return h.result().ok

func _enter_inn(h, terrain) -> void:
	var w: RefCounted = h.core.world
	for marker in [Vector2(270,405),Vector2(686,544),Vector2(1070,744),Vector2(1490,810)]:
		if not await terrain._place(h,marker.x,marker.y,90): return
		if not await terrain._settle(h): return
	if not await _settle_streets(h,"generated"): return
	var job: Dictionary = w.residency._jobs.get(BURGLEY+"/placement-00000",{})
	h.check("the actual inn",true,not job.is_empty() and job.unit.doors.has(INN))
	if not h.result().ok: return
	var door: Dictionary = job.unit.doors[INN].link.exterior
	var target: Vector3 = job.unit.root.global_position+door.position
	var point: Vector3 = target+door.normal*1.7-w.spatial.translation
	if not await terrain._place(h,point.x,point.z,0): return
	h.aim(target)
	await h.frames(6)
	h.check("actual inn door",INN,h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok: return
	await use._press(h,KEY_2)
	if not await _trip(h,use,"building",false): return
	await h.frames(6)

func _inn(h, terrain) -> void:
	await _enter_inn(h,terrain)
	if not h.result().ok: return
	var w: RefCounted = h.core.world
	var npc: RefCounted = h.core.placed_people
	var room: RefCounted = npc.live
	var row: Dictionary = room.rows["record-00491"]
	if h.stage=="town-placed-inn":
		var music: Node = h.shell.dungeon_music
		var time_data := preload("res://scripts/time/calendar.gd").to_classic(h.core.calendar.query().timestamp)
		var days: int = time_data.minute/1440
		h.check("actual tavern context","tavern",music.projection().playlist)
		if music.projection().playlist!="tavern": return
		var pool: Array = music._policy.profile.tracks
		var track: String = pool[days%pool.size()]
		for i in 360:
			if music.projection().track==track or not music.projection().issue.is_empty(): break
			await h.frames(1)
		h.observations.tavern_music = music.projection()
		h.check("audible tavern rotation",track,music.projection().track)
		if FileAccess.file_exists(h.sandbox.path_join("regional")):
			if not await _quarantine(h,row): return
		elif not _bind(h): return
	h.observations.inn = [room.room,room.rule,room.rows.values().map(func(r):return [r.key,r.point,r.faction]),_position(h),npc.people]
	h.check("factionless person in an inn",true,row.faction==0 and room.rule.type==15 and row.provider)
	if h.stage=="town-placed-read": h.check("new person uses new bank","Léa d’Or",npc.people[row.actor].name)
	if not h.result().ok: return
	var offer := await _choose(h,row)
	h.observations.inn_hit = h.core.interactions.target()
	h.check("actor owned at real target",true,offer.get("service",{}).get("owner")==row.actor and offer.service.provider==row.actor and offer.service.capability=="train" and npc.confirm(consumer,offer).ok)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"inn")
	var lot: String = row.actor+"/lessons"
	h.check("stock belongs to person",true,consumer.stores.has(lot))
	if not h.result().ok: return
	var stock: String = consumer.stores[lot].stock
	var moved: bool = false
	for index in row.poses.size():
		if row.point==row.poses[index]: continue
		moved = npc.relocate(consumer,h.core.interactions.target().target,index)
		if moved: break
	h.check("same person moves",true,moved)
	if not h.result().ok: return
	offer = await _choose(h,row)
	h.check("one owner's lot after move",true,npc.confirm(consumer,offer).ok and consumer.stores[lot]=={"stock":stock,"work":2})
	if not h.result().ok: return
	var link: Dictionary = w._assembly().building_link(w._ticket,INN)
	h.aim(link.exit.position)
	await h.frames(5)
	await _trip(h,use,"exterior")
	if h.stage=="town-placed-inn":
		await h.frames(4)
		h.check("left tavern music",false,h.shell.dungeon_music.projection().playlist=="tavern")

func _measure_fixture(move: RefCounted, record: String) -> Array:
	var times := []
	for i in 64:
		var at := Time.get_ticks_usec()
		var found: Dictionary = move.target()
		times.append(Time.get_ticks_usec()-at)
		if found.get("target",{}).get("fixture",{}).get("record")!=record: return []
	return times

func furniture(h) -> bool:
	var room: RefCounted = h.core.placed_people.live
	var hits := {}
	h.observations.furniture = {"eye":h.shell.view_camera.global_position,"foot":_position(h),"hits":hits}
	for key: String in room.fixtures:
		var f: Dictionary = room.fixtures[key]
		h.aim(f.bounds.get_center()+h.core.world.spatial.translation)
		await h.frames(3)
		var t: Dictionary = h.core.interactions.target().get("target",{})
		hits[f.facts.record] = [f.model,f.facts.role,f.bounds,t.get("fixture",{}).get("record"),t.get("distance")]
	h.check("distinct furniture",true,hits.size()>=5)
	if not h.result().ok: return false
	var c: RefCounted = h.core
	var move: RefCounted = c.interactions
	var start := _position(h)
	var target := await _aim_fixture(h,"record-00651")
	var info := await _click(h,KEY_3)
	h.check("private description only",true,info.reason=="Private property." and move.pending.is_empty() and c.world.fixtures.records.is_empty())
	if not h.result().ok: return false
	var prompt := await _click(h,KEY_2)
	h.check("private warning",true,prompt.kind=="deferred" and is_instance_valid(h.shell.dungeon_message))
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"private")
	var old: String = move.pending.id
	var no: Button = h.shell.dungeon_message.answers.no
	h.check("safe default focus",true,no.has_focus())
	if h.rendered:
		for held in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = held
			event.position = no.get_global_rect().get_center()
			h.host.get_viewport().push_input(event)
			h.shell.deliver_input()
			await h.frames(2)
	else: await use._press(h,KEY_N)
	h.check("declined and stale callback",true,move.pending.is_empty() and not move.confirm(old,{"response":"yes"}).ok and c.world.fixtures.records.is_empty())
	if not h.result().ok: return false
	await _click(h,KEY_2)
	await use._press(h,KEY_ESCAPE)
	h.check("Escape cancels inspection",true,move.pending.is_empty() and c.world.fixtures.records.is_empty())
	if not h.result().ok: return false
	var eye: Vector3 = h.shell.view_camera.global_position
	var wall: StaticBody3D = load("res://tests/civilian_cases.gd").new()._wall(h,eye.lerp(Vector3(target.hit[0],target.hit[1],target.hit[2]),0.5),Vector3(0.04,1,0.8))
	await h.frames(3)
	h.check("no click through nearer solid",true,not move.target().get("target",{}).has("fixture") and not move._access(target).ok)
	wall.free()
	await h.frames(3)
	await _aim_fixture(h,"record-00652")
	h.check("far shelf","too_far",(await _click(h,KEY_2)).get("notice_key"))
	if not h.result().ok or not await _leg(h,"aisle",Vector2(-1.6,-0.65),false): return false
	if not await _leg(h,"edge of reach",Vector2(-0.45,-0.65),false): return false
	var edge := await _aim_fixture(h,"record-00653")
	h.observations.limit = edge.get("distance")
	h.check("just outside 128 classic units",true,edge.get("distance",0)>3.2 and edge.distance<3.4 and (await _click(h,KEY_2)).get("notice_key")=="too_far")
	if not h.result().ok or not await _leg(h,"shelves",Vector2(1.25,-0.65),false): return false
	h.check("stale inspection after walking",false,move._access(target).ok)
	var sources := []
	for record in ["record-00652","record-00653"]:
		target = await _aim_fixture(h,record)
		var times := _measure_fixture(move,record)
		h.check("64 stable aims "+record,64,times.size())
		h.observations[record] = [target,times,move._access(target) if target.has("fixture") else {}]
		h.check("actual shelf "+record,true,target.get("fixture",{}).get("record")==record and target.distance<=3.2 and move._access(target).ok)
		if not h.result().ok: return false
		sources.append(target.fixture.stock)
		var answer := await _click(h,KEY_2)
		h.observations["browse-"+record] = [answer,c.world.fixtures.records,c.items.stock.pending.keys()]
		h.check("merchant owner "+record,true,answer.ok)
		if not await _goods(h,record,true): return false
	h.check("independent stock",true,sources[0]!=sources[1])
	var overlap := await _aim_fixture(h,"record-00654")
	h.check("shelf priority at overlap",true,overlap.get("fixture",{}).get("record")=="record-00654" and overlap.fixture.role=="shop" and move._access(overlap).ok)
	if not h.result().ok or not await _leg(h,"back aisle",Vector2(-1.6,-0.65),false): return false
	if not await _leg(h,"back door",Vector2(start.x,start.z),false): return false
	return h.result().ok

func items_in_stock(h,r: Dictionary) -> bool:
	var f: Dictionary = h.core.world.fixtures.records.get(r.custody.context,{})
	return not f.is_empty() and h.core.items.collections._records(f.container).has(r)

func trade_facts(h) -> Dictionary:
	var c: RefCounted = h.core
	var view: RefCounted = h.shell.inventory_view
	return {"practice":c.actors._actors[c.player_actor].record.progression.practice.duplicate(true),
		"accounts":c.economy._facts.duplicate(true),"carried":c.items.collections._records(view.context.inventory),
		"permission":c.world._state.access.duplicate(true),"pending":c.interactions.pending.duplicate(true)}

func _goods(h, label: String, buy: bool) -> bool:
	var untouched := trade_facts(h)
	var settled := false
	await h.frames(4)
	var trade: RefCounted = h.core.world.trade
	var view: RefCounted = h.shell.inventory_view
	h.check("merchandise view "+label,true,view.active() and view.trading and trade.active())
	if not h.result().ok: return false
	var rows: Array = trade.list_items(buy)
	if not buy:
		h.observations["local-"+label] = h.core.items.collections._records(view.context.inventory).map(func(r):return [r.profile,r.kind,r.state.equipped])
		if h.stage=="town-door" and not trade._shop.get("combined",false) and FileAccess.file_exists(h.sandbox.path_join("commerce")) and not trade._shop.accept.is_empty():
			h.check("merchant accepts weapons and refuses armor "+label,true,rows.any(func(r):return r.kind=="weapon") and not rows.any(func(r):return r.kind=="armor" or r.state.equipped))
	h.observations["goods-"+label] = rows.map(func(r):return [r.profile,r.id,r.quantity,r.custody])
	if trade._shop.get("combined",false):
		h.check("localized action",true,trade.phrase("select","Select")=="Reserve")
		if not buy and trade._shop.sold.has("fixture"):
			if label.begins_with("departure-"):
				await use._press(h,KEY_ESCAPE)
				return not trade.active() and h.result().ok
			if h.stage=="town-door":
				await preload("res://tests/trade_cases.gd").seller(h,label)
				if not h.result().ok: return false
			else: h.check("expiry in combined view",true,not trade.list_items(true).any(func(r):return r.state.provenance.has("merchant-sold")))
			await use._press(h,KEY_ESCAPE)
			return not trade.active() and h.result().ok
		if not buy:
			var combined: Array = trade.list_items(true)
			h.check("one shared quantity per item and no accepted goods",true,rows.is_empty() and not combined.is_empty() and combined.all(func(r):return items_in_stock(h,r)))
			buy = true
			rows = combined
	if h.rendered: await h.capture(h.host,label+"-goods")
	if buy: h.check("transport on shelf "+label,true,rows.any(func(r):return r.profile=="dfu-item-094") and rows.any(func(r):return r.profile=="dfu-item-093"))
	if not h.result().ok: return false
	var intent := {}
	if not rows.is_empty():
		var r: Dictionary = rows[0]
		var key := "item-"+("remote" if buy else "carried")+"-"+str(r.id.category)+"-"+str(r.id.number)
		h.check("listed "+label,true,view.buttons.has(key))
		if not h.result().ok: return false
		view.buttons[key].pressed.emit()
		await h.frames(3)
		if not view.quantity_draft.is_empty(): view.submit_quantity(1)
		await h.frames(3)
		intent = trade.selection()
		h.check("exact checked selection "+label,true,trade.revalidate(intent) and intent.get("id")==r.id and intent.route.price_inputs.market.ready)
		if not h.result().ok: return false
		intent.quantity += 1
		h.check("detached and immutable eligibility "+label,true,not trade.revalidate(intent) and trade.revalidate(trade.selection()))
		intent = trade.selection()
		if not h.result().ok: return false
	if not rows.is_empty() and not label.begins_with("departure-") and FileAccess.file_exists(h.sandbox.path_join("commerce")):
		var family := FileAccess.get_file_as_string(h.sandbox.path_join("commerce")).strip_edges()
		if not buy and family=="stock":
			if label=="stock-grab" and h.stage=="town-door": preload("res://tests/trade_cases.gd").sale(h,rows[0])
			if not h.result().ok: return false
			var c: RefCounted = h.core
			var money: Dictionary = c.actors._actors[c.player_actor].derived.formulas.capacity
			var capacity: int = money.value
			var paper: bool = h.stage=="town-door" and label=="stock-talk"
			var zero: bool = h.stage=="town-door" and label=="stock-grab"
			if zero: c.items._possessions[c.items._id_key(rows[0].id)].value = 0
			if paper: money.value = 0
			await use._press(h,KEY_L)
			h.check("Sell review "+label,true,view.trade_panel.get("ok",false) and view.trade_panel.quote.direction=="sell")
			if not h.result().ok: return false
			if h.rendered: await h.capture(h.host,label+"-sale")
			var events := []
			trade.receiver = func(e): events.append(e)
			view.buttons["trade-yes"].pressed.emit()
			await h.frames(4)
			h.observations["sale-"+label] = [view.feedback,view.trade_panel.get("kind"),events]
			money.value = capacity
			settled = events.size()==1
			if paper and settled:
				h.check("letter notice",true,view.feedback=="You are paid with a letter of credit." and events[0].payment.form=="letter")
				if h.rendered: await h.capture(h.host,"merchant-paper")
				view.dismiss_feedback()
				await h.frames(4)
				preload("res://tests/trade_cases.gd").inspect_letter(h)
			if settled:
				var event: Dictionary = events[0]
				var art: RefCounted = h.host.controller.providers.inventory_art
				h.check("retire and issue "+label,true,not c.items.inspect(view.context.session,rows[0].id).ok and (event.issued.is_empty() and event.value==0 if zero else event.issued.size()==1 and (event.issued[0].money.remaining if paper else event.issued[0].quantity)==event.value))
				if h.rendered: h.check("cue "+label,"inventory.trade."+("paper" if paper else "gold"),art.last_pickup_target)
			h.check("paid sale "+label,true,settled and not trade.pending() and view.feedback.is_empty() and trade_facts(h).practice.mercantile==untouched.practice.mercantile+1)
			if not h.result().ok: return false
		if family=="mod" and label.begins_with("stock-"):
			var more: Array = rows.filter(func(r):return r.custody!=rows[0].custody)
			h.check("multiple sources",true,not more.is_empty())
			if not h.result().ok: return false
			view.activate(view._capture(more.front(),view.context),1)
			await h.frames(4)
			await use._press(h,KEY_B)
			var q: Dictionary = view.trade_panel.get("quote",{})
			h.observations["combined-"+label] = [q.get("kind"),q.get("price",{}),q.get("terms",{})]
			h.check("combined terms and replacement controls",true,q.has("price") and q.lines.size()==2 and q.price.source=="@loose" and q.price.policy.condition=="durable-ratio" and q.price.policy.fee==2 and q.price.minimum==7 and q.price.policy.sell_min==3 and view.buttons["trade-details"].text=="Reckoning")
			if not h.result().ok: return false
			h.check("real hook provenance",true,q.market.source=="exchange.shop" and q.market.score=="exchange.zip" and q.price.provider=="exchange.zip" and q.price.lines.all(func(line):return line.provider=="exchange.zip"))
			if h.rendered: await h.capture(h.host,label+"-combined")
			await use._press(h,KEY_ESCAPE)
			if not h.result().ok: return false
			await preload("res://tests/trade_cases.gd").combined(h,label)
			settled = h.result().ok
			if not h.result().ok: return false
		elif buy and h.stage=="town-street":
			var fresh: Dictionary = trade.review()
			h.check("new price after load "+label,true,fresh.has("quote") and fresh.quote.has("price") and trade.reply(RefCounted.new(),true).kind=="obsolete")
			if not h.result().ok: return false
			trade.reply(fresh.token,false)
	if not settled: h.check("no payment, transfer, practice or permission change "+label,true,untouched==trade_facts(h))
	var release := Time.get_ticks_usec()
	if label=="stock-grab" and trade._shop.get("combined",false):
		view.buttons["exit"].pressed.emit()
		await h.frames(4)
	else: await use._press(h,KEY_ESCAPE)
	h.observations["release-"+label] = Time.get_ticks_usec()-release
	if trade.active() or view.active(): h.observations.failed_trade_close = [h.shell.windows.top(),view._focus,view.feedback,view.layer,trade.active()]
	h.check("discard "+label,true,not trade.active() and not trade.revalidate(intent) and not view.active())
	return h.result().ok

func _aim_fixture(h, record: String) -> Dictionary:
	var room: RefCounted = h.core.placed_people.live
	var row: Dictionary = room.fixtures[room.room[2]+"/"+record]
	h.aim(row.bounds.get_center()+h.core.world.spatial.translation)
	await h.frames(4)
	return h.core.interactions.target().get("target",{})

class PropertyParticipant:
	extends RefCounted
	var estate := ""
	var member := false
	var refuse := false
	var planned := {}
	func property_plan(request: Dictionary) -> Dictionary:
		planned = {}
		for id: String in request.fixtures:
			planned[id] = request.fixtures[id].units.map(func(r):return {"household":"convey","deposit":"retain","protected":"preserve"}.get(r.kind,"unknown"))
		return {"extra":[]} if refuse else planned
	func commit_property(request: Dictionary) -> bool:
		if request.revision!=version or request.acquire==(estate==request.property): return false
		estate = request.property if request.acquire else ""
		version += 1
		return true
	var version := 0
	var offer := {}
	func property_revision() -> int: return version
	func property_context(f: Dictionary, actor: String) -> Dictionary:
		return {"member":member,"owner":actor if estate==f.establishment else "","property":f.establishment}
	func inspect_private(_fixture: Dictionary, _actor: String) -> bool: return true
	func browse_shelf(value: Dictionary) -> bool:
		offer = value
		return true

var property := PropertyParticipant.new()

func property_case(h, reader: bool) -> bool:
	var c: RefCounted = h.core
	var world: RefCounted = c.world
	var move: RefCounted = c.interactions
	var shell: RefCounted = h.shell
	h.check("controlled property decisions",true,world.fixtures.bind(c.provider,world._scope,property))
	if not h.result().ok: return false
	var reading := await _aim_fixture(h,"record-00650")
	var before: int = c.items.inventory_revision()
	var result := await _click(h,KEY_4)
	h.observations.reader = [reading,result,shell.windows.top()]
	var book: Control = world.readables._view
	h.check("read from exact cabinet",true,is_instance_valid(book) and book.current() and book.edition.work.record=="book-0" and not book._target.is_empty())
	if not h.result().ok: return false
	if h.rendered: await h.capture(h.host,"cabinet-book")
	if reader:
		h.check("restored cabinet bookmark",h.expected.cabinet,world._state.knowledge.bookmarks["book-0"])
		h.check("restored cabinet passage",24,book.scroll_offset)
	else:
		book.move_page(1)
		h.check("passage",true,book.scrolling and book.scroll_offset==24 and world._state.knowledge.bookmarks.has("book-0"))
		h.expected.cabinet = world._state.knowledge.bookmarks["book-0"].duplicate(true)
	await use._press(h,KEY_ESCAPE)
	h.check("no possession, reader dismissed",true,c.items.inventory_revision()==before and shell.windows.top().is_empty())
	if not h.result().ok: return false
	var drawer := await _aim_fixture(h,"record-00651")
	h.check("same model, distinct role",true,drawer.get("fixture",{}).get("role")=="storage" and drawer.id!=reading.id)
	if not h.result().ok: return false
	await _click(h,KEY_2)
	h.check("designation alone insufficient",true,not move.pending.is_empty())
	if not h.result().ok: return false
	if reader:
		var expired: String = move.pending.id
		property.version += 1
		await use._press(h,KEY_Y)
		await h.frames(5)
		h.check("stale Yes discarded",true,not shell.inventory_view.active() and move.pending.is_empty() and not move.confirm(expired,{"response":"yes"}).ok)
		if not h.result().ok: return false
		await _click(h,KEY_2)
	await use._press(h,KEY_Y)
	await h.frames(5)
	h.observations.private_open = move.last_result
	h.check("confirmed inspection",true,shell.inventory_view.active() and move._lease.facts.property=="private")
	if not h.result().ok: return false
	var opened_goods: Array = c.items.collections._records(shell.inventory_view.context.remote.inventory)
	var household := opened_goods.filter(func(r):return c.items.visit_custody.property_kind(r)=="household")
	h.check("household generated under private authority",true,not household.is_empty())
	if not h.result().ok: return false
	if reader:
		var inspect: RefCounted = shell.inventory_view
		var remote: Dictionary = inspect.context.remote
		var contents: Dictionary = c.items.collections.projection(c.provider,{"session":world._scope,"context":remote.context},remote.inventory)
		h.check("same protected deposit under inspection",true,contents.ok and contents.entries.size()==1+household.size() and contents.entries.has(h.expected.deposit))
		if not h.result().ok: return false
		var blocked: Dictionary = inspect._transfer(inspect._capture(h.expected.deposit,remote),1,false)
		h.check("inspection grants no take",true,blocked.get("kind")=="required_LAW_obligation" and c.items.inventory_revision()==before)
	shell.inventory_view.close()
	await h.frames(5)
	if not h.result().ok: return false
	var title: String = drawer.fixture.establishment
	property.refuse = true
	h.check("unresolved disposition is atomic",false,world.fixtures.change_property(property,world._scope,title,true,property.version))
	property.refuse = false
	var old_version := property.version
	h.check("approved property change",true,world.fixtures.change_property(property,world._scope,title,true,old_version))
	h.check("stale deed rejected",false,world.fixtures.change_property(property,world._scope,title,true,old_version))
	h.check("reading remains independent",true,move._access(reading).facts.property=="ordinary" and property.estate==title)
	if reader:
		h.check("owner keeps restored deposit",true,property.planned[drawer.id].count("retain")==1 and property.planned[drawer.id].count("convey")==household.size())
		var source: Dictionary = world._assembly()._map_runtime.sources.get("placement-00003/record-00651",{})
		var visual: Node = source.node.get_ref() if source.has("node") else null
		h.check("live drawer mesh",true,is_instance_valid(visual) and visual.get_child(0) is MeshInstance3D)
		if not h.result().ok: return false
		var mesh: MeshInstance3D = visual.get_child(0)
		h.check("render binding has loose tint",true,mesh.material_overlay!=null and mesh.material_overlay.albedo_color.is_equal_approx(Color("a0d8ff")))
	if not h.result().ok: return false
	var opened := await _click(h,KEY_2)
	await h.frames(4)
	h.observations.storage = [opened,world.fixtures.records.duplicate(true)]
	var view: RefCounted = shell.inventory_view
	h.check("designated storage without warning",true,view.active() and move._lease.facts.property=="owned" and world.fixtures.records.size()==1)
	if not h.result().ok: return false
	var pane: Dictionary = view.context.remote if reader else view.context
	var items: Dictionary = c.items.collections.projection(c.provider,{"session":world._scope,"context":pane.context},pane.inventory)
	if not items.ok:
		h.check("storage projection",true,items.ok)
		return false
	h.observations.contents = items.entries.map(func(r):return [r.kind,r.quantity,r.revision,r.id,r.custody])
	var stacks: Array = items.entries.filter(func(r):return r.quantity>=2 and not r.state.quest and not household.has(r))
	h.check("real stack",true,not stacks.is_empty())
	if not h.result().ok: return false
	if reader and h.expected.has("deposit"):
		h.check("original item, revision and provenance",true,Policy.N.equal_input(h.expected.deposit,stacks[0]))
		if not h.result().ok: return false
	var target: Dictionary = view._capture(stacks[0],pane)
	var transferred: Dictionary = view._transfer(target,1 if reader else 2,false)
	h.observations.transfer = transferred
	h.check("split from storage" if reader else "deposit",true,transferred.ok and transferred.committed)
	if not h.result().ok: return false
	h.check("repeat is stale",false,view._transfer(target,1,false).ok)
	view.refresh()
	await h.frames(3)
	if h.rendered: await h.capture(h.host,"storage")
	var remote: Dictionary = view.context.remote
	var stored: Dictionary = c.items.collections.projection(c.provider,{"session":world._scope,"context":remote.context},remote.inventory)
	h.check("conveyed goods and separate deposit",true,household.all(func(r):return stored.entries.has(r)))
	stored.entries = stored.entries.filter(func(r):return not household.has(r))
	h.check("current custody",true,stored.ok and stored.entries.size()==1 and stored.entries[0].quantity==(1 if reader else 2))
	if not h.result().ok: return false
	if reader:
		h.check("exact restored container",true,h.expected.furniture==world.fixtures.records)
		h.check("final withdrawal",true,view._transfer(view._capture(stored.entries[0],remote),1,false).ok)
		for unit in household:
			h.check("withdraw conveyed household goods",true,view._transfer(view._capture(unit,remote),unit.quantity,false).ok)
			var conveyed: Dictionary = c.items.inspect(world._scope,unit.id)
			h.check("return would be a deposit",true,conveyed.ok and c.items.visit_custody.property_kind(conveyed.record)=="deposit" and not conveyed.record.state.provenance.has("stock-day"))
		h.check("empty retained",0,c.items.collections.contents_summary(world._scope,remote.inventory).count)
	else:
		h.expected.furniture = world.fixtures.records.duplicate(true)
		h.expected.deposit = stored.entries[0].duplicate(true)
		h.check("loss blocked while populated",false,world.fixtures.change_property(property,world._scope,title,false,property.version))
	property.version += 1
	h.check("ownership revision retires permit",false,move.lease_current(c.provider))
	view.close()
	await h.frames(6)
	return h.result().ok

func _name_consumers(h, registry: RefCounted) -> void:
	var provider := preload("res://scripts/char/creation_identity_inputs.gd").new()
	provider.definitions = registry
	provider.content = registry.content_ticket()
	provider.art = h.host.controller.providers.creation_art
	h.check("actual creation inputs",true,provider.prepare().ok)
	if not h.result().ok: return
	var draft := preload("res://scripts/char/creation_draft.gd").new()
	draft.bind(provider.content,provider.bindings())
	draft.start()
	provider.initialize_draft(draft)
	draft.edit("race",draft.token(),"breton")
	draft.edit("gender",draft.token(),"male")
	var material := PackedByteArray()
	material.resize(32)
	provider.name_material = func():return {"ok":true,"material":material}
	var before: Dictionary = h.core.randomness.snapshot()
	var rolled: Dictionary = provider.random_name(draft,draft.token())
	h.observations.creation = [rolled,draft.projection().retained.get("name",{})]
	h.check("weighted creation vector","Rodastyr Kingfield",draft.projection().selections.get("name"))
	h.check("isolated creation name",true,rolled.ok and h.core.randomness.snapshot()==before)
	if not h.result().ok: return
	provider.name_material = func():return {"ok":false}
	h.check("failed roll retains draft",false,provider.random_name(draft,draft.token()).ok)
	h.check("manual after failure",true,draft.edit("name",draft.token(),"Éloïse").ok)
	h.check("31 graphemes local to creation",false,draft.edit("name",draft.token(),"x".repeat(32)).ok)
	var policy: Dictionary = registry.query("char.biography","policy","stock").record.value
	var rng: RefCounted = preload("res://scripts/rule/seed_derivation.gd").derive(material,"progression").source
	var bio = preload("res://scripts/char/biography_evaluator.gd")
	var prepared := {}
	for key: String in ["bn","mn","fn"]:
		prepared[key] = bio.name(rng,"Breton",policy.name_banks,key=="fn")
	prepared["imp"] = policy.imperial_names[rng.bounded(policy.imperial_names.size()).value]
	h.observations.biography = prepared
	h.check("retained biography names",{"bn":"Tristyrick Ashsley","mn":"Edwyn Masterham","fn":"Lysanna Hawkston","imp":"Trabbatus"},prepared)
	h.check("three four-part names and imperial",13,rng.logical_count)
	var sign := Policy.Rules.new(registry.query("world.arrivals","packs/ph","entrance").record.value.building_rules)
	for v in [[2609,"04328","First Class Supply Store",2],[24961,"04329","Lady Perane's Market",5],[0,"05938","Doctor Rochem's Supplies",8]]:
		var result := sign.candidate(registry,"packs/classic#place-"+v[1],{"type":9,"name_seed":v[0],"faction":0})
		h.check("sign "+v[1],[v[2],v[3]],[result.get("name"),result.get("draws")])
	h.check("preview and sign leave session alone",before,h.core.randomness.snapshot())

func empty_reader(h) -> void:
	var c: RefCounted = h.core
	var world: RefCounted = c.world
	h.check("restored same empty drawer",true,world.fixtures.records==h.expected.furniture and world.fixtures.bind(c.provider,world._scope,property))
	if not h.result().ok: return
	h.check("empty acquisition",true,world.fixtures.change_property(property,world._scope,c.placed_people.live.establishment,true,property.version))
	if not h.result().ok: return
	await _aim_fixture(h,"record-00651")
	await _click(h,KEY_2)
	await h.frames(4)
	var view: RefCounted = h.shell.inventory_view
	h.check("empty storage reopens",true,view.active() and view.context.remote.inventory==world.fixtures.records.values()[0].container and c.items.collections.contents_summary(world._scope,view.context.remote.inventory).count==0)
	if not h.result().ok: return
	view.close()
	await h.frames(5)
	await _leave(h)
	if h.result().ok: await h._save("outside")

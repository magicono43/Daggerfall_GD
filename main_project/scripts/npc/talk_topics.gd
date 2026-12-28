extends RefCounted
const Policy = preload("res://scripts/data/talk_policy.gd")
const Mapping = preload("res://scripts/rule/random_mapping.gd")
const Reception = preload("res://scripts/fact/talk_reception.gd")

static func eligible(npc: RefCounted, row: Dictionary) -> bool:
	var s: Dictionary = npc.speaker
	if row.get("region",s.region)!=s.region: return false
	if row.has("expires") and row.expires>0 and row.expires<=npc.now(): return false
	if row.kind=="news" and row.has("faction") and row.faction not in [s.affiliation.id,s.reaction.organization]: return false
	return true

static func list(npc: RefCounted) -> Dictionary:
	var s: Dictionary = npc.speaker
	var c: RefCounted = npc.core()
	var rows := {
		"work":{"kind":"work","category":"work","index":3,"label":"work"},
		"news":{"kind":"rumor","category":"general","index":2,"label":"Any news?"},
		"here":{"kind":"here","category":"general","index":2,"label":"Where am I?"},
		"bank":{"kind":"regional","category":"place","index":0,"label":"Bank"}}
	for sign in npc.places.signs.values():
		rows[sign.id] = sign.duplicate()
	if not npc.places.signs.is_empty():
		rows["town/"+s.town] = {"kind":"town","category":"general","index":4,"label":npc.places.town_name}
	if not s.mobile:
		for actor in c.placed_people._by_actor:
			var row: Dictionary = c.placed_people._by_actor[actor]
			if actor==s.actor or not row.active or row.flags.has("hidden") or c.placed_people.generated.has(actor): continue
			var fact: Dictionary = c.placed_people.people[actor]
			rows["person/"+actor] = {"kind":"person","actor":actor,"category":"person","index":1,"key":fact.room.slice(0,4),"label":fact.name}
	var org: Dictionary = s.reaction.get("org",{})
	if not org.is_empty() and org.type!=7:
		rows["organization/"+org.id] = {"kind":"organization","category":"general","index":4,
			"label":org.name,"faction":org.id,"answer":org.name}
	for id in npc.policy.topics:
		var topic: Dictionary = npc.policy.topics[id]
		if topic.kind=="news" or not eligible(npc,topic): continue
		var index: int = {"place":4,"person":5,"item":6,"organization":4}[topic.kind]
		rows["topic/"+id] = topic.merged({"authored":id,"category":"general","index":index})
	for topic in c.quests.talk_topics(s.session).values():
		rows[topic.id] = topic.merged({"kind":"quest","category":"general","index":6})
	for id in rows.keys():
		if rows[id].category not in npc.policy.categories: rows.erase(id)
		else: rows[id].id = id
	return rows

static func current(npc: RefCounted, row: Dictionary) -> bool:
	if not eligible(npc,row): return false
	var c: RefCounted = npc.core()
	if row.has("actor"):
		var person: Dictionary = c.placed_people._by_actor.get(row.actor,{})
		return person.get("active",false) and not person.flags.has("hidden") and c.placed_people.bound(person) and c.placed_people.people[row.actor].room.slice(0,4)==row.key
	if row.kind=="building": return npc.places.signs.get(JSON.stringify(row.key),{})==row
	if row.kind=="quest":
		var live: Dictionary = c.quests.talk_topics(npc.speaker.session,row.instance).get(row.id,{})
		if live.get("due")!=row.due: return false
		row.answer = live.answer
		row.retained = live.retained
	return true

static func same(npc: RefCounted, row: Dictionary) -> bool:
	return npc.policy.same_building and row.has("key") and row.key==npc.speaker.building

static func spy(npc: RefCounted) -> bool:
	return npc.policy.spymaster and npc.speaker.get("spy",false) and npc.core().placed_people.guild.route.get("kind")=="authorized"

static func known(npc: RefCounted, row: Dictionary, memory: Dictionary) -> bool:
	if row.kind in ["here","rumor","regional","work"] or same(npc,row) or spy(npc): return true
	var s: Dictionary = npc.speaker
	if row.kind=="organization" and npc.policy.related and s.reaction.has("org"):
		var org: Dictionary = npc.core().factions._read("identity",row.faction)
		if org.ok and Reception.related(s.reaction.org,org): return true
	if not memory.knowledge.has(row.id):
		var expiry := int(row.get("expires",row.get("due",0)))
		var entry := {"roll":1+int(npc._rng.bounded(20).value),"expires":expiry}
		if expiry>0: npc._expires = mini(npc._expires,expiry)
		memory.knowledge[row.id] = entry
		npc.revision += 1
	return Policy.knows(memory.knowledge[row.id].roll,row.index,s.group,npc.policy)

static func _news(npc: RefCounted) -> Dictionary:
	var pool := {}
	# A public sign is a local lead, never a grant or a quest rumor.
	if npc.policy.local_news and not npc.places.signs.is_empty():
		var sign: Dictionary = npc.places.signs.values().back()
		pool[sign.id] = {"answer":sign.label}
	for id in npc.policy.topics:
		var row: Dictionary = npc.policy.topics[id]
		if row.kind=="news" and eligible(npc,row): pool[id] = row
	var s: Dictionary = npc.speaker
	for row in npc.core().quests.talk_topics(s.session,0,true).values():
		pool[row.id] = row
	for row in npc.core().quests.social.rumors.values():
		if eligible(npc,row): pool[row.id] = row
	pool.merge(npc.press.spoken(s.region,npc.now()))
	if npc.news.is_empty():
		var total := 0
		var weights := {}
		for id in pool:
			var row: Dictionary = pool[id]
			if row.get("common",false) and (row.has("faction") or row.has("political")) and Mapping.percentile(int(npc.policy.suppress),npc._rng).success: continue
			total += int(npc.policy.quest_weight if row.has("instance") else npc.policy.ambient_weight)
			weights[id] = total
		npc.news = {"id":""}
		if total>0:
			var pick: int = npc._rng.bounded(total).value
			for id in weights:
				if pick<weights[id]:
					npc.news = {"id":id,"text":pool[id].answer,"due":pool[id].get("due",0)}
					if pool[id].has("retained"): npc.news.retained = pool[id].retained
					break
	if not pool.has(npc.news.id) or pool[npc.news.id].get("due",0)!=npc.news.due: return {"kind":"quiet"}
	if npc.news.id.begins_with("building/"):
		return {"kind":"local","name":npc.news.text,"town":npc.places.town_name}
	var reply := {"kind":"news","text":npc.news.text,"source":npc.news.id}
	if pool[npc.news.id].has("political"): reply.political = pool[npc.news.id].political.duplicate(true)
	if npc.news.has("retained"): reply.retained = npc.news.retained
	return reply

static func answer(npc: RefCounted, row: Dictionary, knows: bool, band: int, m: Dictionary) -> Dictionary:
	var s: Dictionary = npc.speaker
	if row.kind=="work": return npc.work.refer(npc,band)
	if row.kind=="here":
		var here: Dictionary = npc.places.signs.get(JSON.stringify(s.building),{})
		return {"kind":"here","where":here.get("label",npc.places.town_name),"region":npc.places.town_name if not here.is_empty() else npc.places.region_name}
	if row.kind=="regional":
		var target: Dictionary = npc.places.regional(npc.core(),npc.policy.regional,npc._rng)
		return {"kind":"unknown"} if target.is_empty() else target.merged({"kind":"regional"})
	if not knows: return {"kind":"unknown"}
	if row.kind=="building":
		if row.key==s.building: return {"kind":"inside"}
		if s.mobile:
			if not m.hints.has(row.id):
				m.hints[row.id] = Mapping.percentile(int(npc.policy.mark),npc._rng).success
				npc.revision += 1
			if m.hints[row.id]: return {"kind":"marked","mark":true}
		var bearing: int = npc.places.bearing(npc.core(),s.building,row.point)
		return {"kind":"unknown"} if bearing<0 else {"kind":"direction","bearing":bearing}
	if row.has("actor"): return {"kind":"nearby"}
	var exempt := same(npc,row) or spy(npc)
	if not exempt and npc.spent>=npc.policy.allowance: return {"kind":"limit"}
	if band==0 and not exempt: return {"kind":"unhelpful"}
	if row.kind=="rumor":
		var rumor := _news(npc)
		if rumor.kind in ["news","local"]: rumor.spend = not exempt
		return rumor
	if row.kind=="town":
		return {"kind":"local","name":npc.places.signs.values().front().label,"town":row.label,"spend":not exempt}
	if row.has("retained"): return {"kind":"about","text":row.answer,"retained":row.retained,"spend":not exempt}
	return {"kind":"about" if row.has("authored") or row.kind=="quest" else "affiliated",
		"text":row.answer,"spend":not exempt}

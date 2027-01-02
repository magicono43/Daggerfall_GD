extends RefCounted
## NPC-017. CORE creates one owner. All durable state is keyed by the
## character's current branch identities. No UI or scene references in SAVE.
const Policy = preload("res://scripts/data/talk_policy.gd")
const Reception = preload("res://scripts/fact/talk_reception.gd")
const Places = preload("res://scripts/world/talk_places.gd")
const Topics = preload("res://scripts/npc/talk_topics.gd")
const Words = preload("res://scripts/ui/talk_words.gd")
const Mapping = preload("res://scripts/rule/random_mapping.gd")
const Skills := {"normal":"","polite":"etiquette","blunt":"streetwise"}
var _core: WeakRef
var memory := {}
var revision := 0
var _expires := 9223372036854775807
var _serial := 0
var speaker := {}
var policy := {}
var topics := {}
var places := Places.new()
var work := preload("res://scripts/npc/work_visit.gd").new()
var window := ""
var prompt := ""
var _reply_id := ""
var menu := {}
var greeting := {}
var facts := {}
var templates := {}

func context(topic := "", tone := "normal", option := 0) -> Dictionary:
	return {"session":speaker.session,"character":speaker.character,"actor":speaker.actor,
		"conversation":speaker.conversation,"role":speaker.get("role","pedestrian"),"topic":topic,"tone":tone,"option":option}

func delivery(packet: Dictionary) -> Dictionary:
	if _delivery.get("packet")!=packet or not valid(): return {}
	return _delivery.pair.duplicate(true)

var rolls := {}
var count := 0
var spent := 0
const Press = preload("res://scripts/npc/regional_news.gd")
var press := Press.new()
var news := {}

func notice(session: String, site: String, locale := "en") -> Dictionary:
	var c := core()
	if not c.factions.current(session) or not c.gates.ready or c.calendar.pending() or c.calendar.committing(): return {"ok":false}
	return press.notice(c.actors.definitions,site,now(),locale)
var _grant := {}
var _practice := {}
var _pending := {}
var _delivery := {}
var _opening := false
var _committing := false
var _rng: RefCounted

func _init(c: RefCounted) -> void: _core = weakref(c)
func core() -> RefCounted: return _core.get_ref()
func shell() -> RefCounted: return core().placed_people.shell.get_ref()
func now() -> int: return core().calendar.committed_ms(core().gates.session)
func busy() -> bool: return _opening or _committing or not speaker.is_empty() or not menu.is_empty()

func forget(actor: String) -> void:
	if memory.erase(actor): revision += 1
	if speaker.get("actor")==actor or menu.get("actor")==actor: close(false,true)

func quest_changed(actor: String) -> void:
	if memory.has(actor) and memory[actor].erase("refusal"): revision += 1

func retire_quest(id: int) -> void:
	for m in memory.values():
		for key: String in m.knowledge.keys():
			if key.begins_with("clock/%d/"%id) or key.begins_with("clue/%d/"%id):
				m.knowledge.erase(key)
				revision += 1

func standing_changed(targets: Dictionary) -> void:
	if memory.is_empty(): return
	for m in memory.values():
		if m.has("refusal") and targets.has(m.refusal.target):
			m.erase("refusal")
			revision += 1

func time_changed(event: Dictionary) -> void:
	core().quests.social.expire(event.new)
	if event.new<_expires: return
	_expires = 9223372036854775807
	for m in memory.values():
		if m.has("refusal"):
			if event.new>=m.refusal.until:
				m.erase("refusal")
				revision += 1
			else: _expires = mini(_expires,m.refusal.until)
		for id in m.knowledge.keys():
			var expiry: int = m.knowledge[id].get("expires",0)
			if expiry<=0: continue
			if event.new>=expiry:
				m.knowledge.erase(id)
				revision += 1
			else: _expires = mini(_expires,expiry)

func retire(_session: String) -> void:
	press = Press.new()
	work.reset()
	close()
	memory = {}
	revision = 0
	_serial = 0
	_expires = 9223372036854775807
	places = Places.new()

func restore(saved: Dictionary) -> void:
	memory = saved.duplicate(true)
	for m in memory.values():
		if m.has("refusal"): _expires = mini(_expires,m.refusal.until)
		for k in m.knowledge.values():
			if k.get("expires",0)>0: _expires = mini(_expires,k.expires)

func _reset() -> void:
	_rng = null
	speaker = {}
	policy = {}
	topics = {}
	rolls = {}
	greeting = {}
	facts = {}
	templates = {}
	news = {}
	count = 0
	spent = 0
	_pending = {}
	_delivery = {}
	_practice = {}
	_grant = {}
	window = ""

func close(back := false, invalid := false) -> void:
	if not busy(): return
	var c := core()
	var old := speaker
	var origin := menu
	var layer := window if window!="" else prompt
	prompt = ""
	_reply_id = ""
	menu = {}
	var resume: bool = not invalid and (back or policy.get("return_menu",false))
	_reset()
	if old.has("token"): c.civilians.release_dialogue(self,old.token)
	var scope: String = old.get("session",origin.get("session",""))
	if layer!="": shell().windows.retire_layer(layer,scope)
	var guild: RefCounted = c.placed_people.guild
	if old.get("guild",false):
		if resume and guild.resume_menu(old.claim): return
		guild.close()
	elif resume and not origin.is_empty() and not old.is_empty() and c.placed_people.speaking(origin,true):
		if _merchant(origin,"talk"): return
	if invalid and c.gates.session==scope and not c.busy():
		shell().gameplay_hud.notify(scope,{"key":"talk.unavailable","context":"speaker","text":c.placed_people._line("stale")})

func civilian_dialogue(token: Dictionary, subject: Dictionary, action: String) -> bool:
	var c := core()
	if busy() or not c.civilians.can_speak(token) or subject!=c.civilians.subject(token) or not c.civilians.actors[token.actor].hold: return false
	return _begin(subject.merged({"token":token,"action":action,"host":c.world._state.layout,"building":[],"mobile":true,"service":{},"special":false}))

func placed(owner: RefCounted, claim: Dictionary) -> bool:
	if busy() or owner!=core().placed_people or not owner.speaking(claim,true): return false
	return _merchant(claim) if claim.route=="service" else _from_claim(claim,false)

func _merchant(claim: Dictionary, focus := "") -> bool:
	var service: Dictionary = claim.service
	if service.capability=="inn": return _tavern(claim,focus)
	var caption: String = {"sell":"Sell","sell-repair":"Sell","bank":"Banking"}.get(service.capability,service.capability.capitalize())
	var labels := [Words.line(shell(),"talk","Talk"),Words.line(shell(),"service."+service.capability,caption),Words.line(shell(),"exit","Exit")]
	menu = claim.duplicate(true)
	prompt = shell().show_prompt({"kind":"quest-choice","dungeon":true,"hide_hud":true,"labels":labels,
		"responses":["talk","service","cancel"],"merchant":true},_reply)
	if prompt.is_empty(): menu = {}
	return not prompt.is_empty()

func _tavern(claim: Dictionary, focus: String) -> bool:
	var c := core()
	if claim.service.provider!=claim.actor or not claim.dialogue: return false
	var read: Dictionary = c.actors.definitions.point_query("world.arrivals",{"op":"talk","host":c.placed_people.live.host})
	if not read.ok: return false
	var order: Array = read.policy.tavern_order
	var responses := order.duplicate()
	responses.append("cancel")
	menu = claim.duplicate(true)
	prompt = shell().show_prompt({"kind":"quest-choice","dungeon":true,"hide_hud":true,
		"tavern":true,"order":order,"shortcuts":read.policy.tavern_keys,"responses":responses,
		"selection":focus if focus in order else "goodbye","resumed":focus!=""},_reply)
	if prompt.is_empty(): menu = {}
	return not prompt.is_empty()

func _reply(reply: Dictionary, return_to := "") -> Dictionary:
	if prompt=="" or prompt!=reply.prompt or menu.is_empty(): return {"ok":false}
	_reply_id = prompt
	prompt = ""
	# respond() drops the old layer synchronously. Bridge only the gap to
	# the deferred child so a physics tick cannot resume play between them.
	var hold := 0
	if menu.service.capability=="inn" and (return_to!="" or reply.response not in ["cancel","goodbye"]):
		var gates: RefCounted = core().gates
		hold = gates.acquire(_reply_id,menu.session,["input","hud"]) if shell().windows.no_ui_pause else gates.acquire_menu_pause(_reply_id,menu.session,["hud"])
	call_deferred("_choose",menu,reply.response,_reply_id,return_to,hold)
	return {"ok":true}

func _choose(claim: Dictionary, choice: String, old: String, return_to := "", hold := 0) -> void:
	# MOVE needs an eligible cursor for the synchronous recast below.
	if hold!=0: core().gates.release(hold,old)
	if old=="" or _reply_id!=old or not is_same(menu,claim): return
	_reply_id = ""
	var people: RefCounted = core().placed_people
	if return_to=="" and choice in ["cancel","goodbye"]:
		close()
		return
	if not shell().windows.top().is_empty() or not people.speaking(claim,true):
		close(false,true)
		return
	if claim.service.capability=="inn":
		# speaking() recast MOVE and matched the live service (including its
		# reason), provider and quest route. No M3 inn action enters trade.
		if return_to!="":
			if not _tavern(claim,return_to): close(false,true)
			return
		if choice in ["room","food"]:
			var line: String = people._line(claim.service.reason) if claim.service.reason!="" else ""
			if line.is_empty():
				line = Words.line(shell(),"tavern."+choice+".unavailable","Rooms are unavailable." if choice=="room" else "Food and drinks are unavailable.")
			prompt = shell().show_prompt({"kind":"information","dungeon":true,"hide_hud":true,
				"text":line,"responses":["ok","cancel"]},_reply.bind(choice))
			if prompt=="": close()
			return
		if choice!="talk":
			close(false,true)
			return
	if choice=="talk":
		if not _from_claim(claim,false): close(false,true)
		return
	if choice=="ok":
		if not _merchant(claim): close()
		return
	var fresh: Dictionary = people._offer(people._by_actor[claim.actor],claim.action,claim.mapping)
	var reason: String = fresh.service.reason
	if choice=="service" and reason=="" and core().world.trade.merchant(self,claim): return
	prompt = shell().show_prompt({"kind":"information","dungeon":true,"hide_hud":true,
		"text":people._line(reason if reason!="" else "unavailable"),"responses":["ok","cancel"]},_reply)
	if prompt=="": close()

func guild_talk(owner: RefCounted, claim: Dictionary) -> bool:
	if busy() or owner!=core().placed_people.guild or owner.claim!=claim or not owner.benefits().current(owner): return false
	return _from_claim(claim,true)

func _from_claim(claim: Dictionary, guild: bool) -> bool:
	var c := core()
	var npc: RefCounted = c.placed_people
	if not npc.speaking(claim,true): return false
	var row: Dictionary = npc._by_actor[claim.actor]
	var fact: Dictionary = npc.people[row.actor]
	var room: RefCounted = npc.live
	var face := 410
	var special := false
	var meta := preload("res://scripts/data/classic_building_policy.gd")._faction(c.actors.definitions,row.faction)
	if meta.get("type")==4 and meta.has("face"):
		face = int(meta.face)
		special = face<=60
	elif row.get("art") is Array and row.art.size()==2:
		var flat := preload("res://scripts/data/actor_inputs.gd").lookup(c.actors.definitions,"flat-"+str((int(row.art[0])<<7)+int(row.art[1])))
		if flat.ok: face = int(flat.record.value.data.face_index)
	var spy: bool = guild and npc.guild.route.get("id")=="spy" and npc.guild.route.get("kind")=="authorized"
	return _begin({"session":claim.session,"actor":row.actor,"claim":claim.duplicate(true),"mobile":false,
		"host":room.host,"region":room.region,"town":room.room[0],"building":room.room.slice(0,4),
		"action":claim.action,"service":claim.service,"affiliation":row.affiliation.duplicate(),"role":fact.role,
		"name":fact.name,"portrait":face,"special":special,"guild":guild,"spy":spy})

func valid(consequential := false) -> bool:
	if speaker.is_empty(): return false
	var c := core()
	if c.gates.session!=speaker.session or c.player_actor!=speaker.character or c.world.crossing.busy() or c.busy(): return false
	if c.civilians.town!=speaker.town or c.world.spatial._view.get("town")!=speaker.town: return false
	if speaker.mobile:
		if not c.civilians.can_speak(speaker.token) or not c.civilians.actors[speaker.actor].hold: return false
		if c.civilians.motion.poses[speaker.actor].foot.distance_to(c.placement.frame_position()-c.world.spatial.translation)>speaker.range: return false
	else:
		if not c.placed_people.speaking(speaker.claim): return false
		var person: Dictionary = c.placed_people._by_actor[speaker.actor]
		if person.point.distance_to(c.placement.frame_position()-c.world.spatial.translation)>speaker.range: return false
		if consequential:
			var row: Dictionary = c.placed_people._by_actor[speaker.actor]
			if not c.placed_people.bound(row): return false
			var fresh: Dictionary = c.placed_people._offer(row,speaker.action,speaker.claim.mapping)
			if fresh.route!=speaker.claim.route or fresh.service!=speaker.service: return false
			if speaker.guild and not c.placed_people.Access.guild_staff(c.placed_people.live,row,c).get("reason","invalid").is_empty(): return false
	if not c.actors.can_converse(speaker.session,speaker.character): return false
	if consequential and speaker.has("quest") and c.quests.talk_context(speaker.session,speaker.actor)!=speaker.quest: return false
	return true

func _begin(candidate: Dictionary) -> bool:
	_opening = true
	var result := _admit(candidate)
	_opening = false
	if not result: _reset()
	return result

func _admit(candidate: Dictionary) -> bool:
	var c := core()
	var read: Dictionary = c.actors.definitions.point_query("world.arrivals",{"op":"talk","host":candidate.host})
	if not read.ok or not shell().windows.top().is_empty() or not shell().ground.retry_activity().ok: return false
	var random: Dictionary = c.randomness.source(candidate.session,self,"npc-dialogue")
	if not random.ok: return false
	_rng = random.source
	policy = read.policy
	_serial += 1
	speaker = candidate.merged({"character":c.player_actor,"conversation":_serial,"range":float(c.interactions.policy("npc-visible").record.value.reach.npc if candidate.mobile else c.interactions.policy("npc-visible").record.value.placed.reach)+2.0})
	if not valid(true): return false
	var r := Reception.resolve(c.factions,speaker.session,speaker.affiliation)
	if not r.ok: return false
	var player: String = c.actors.dialogue_name(speaker.session)
	facts = {"player":player,"first":player.get_slice(" ",0),"speaker":speaker.name}
	speaker.reaction = r
	speaker.group = int(policy.groups[1+(0 if speaker.mobile else int(r.group))])
	var quest: Dictionary = c.quests.talk_context(speaker.session,speaker.actor)
	speaker.quest = quest
	var stamp := {"target":r.target,"organization":r.organization,"standing":r.standing,"social":r.social,"category":r.category,"quest":quest.get("id","")}
	var m: Dictionary = memory.get(speaker.actor,{})
	if m.has("refusal") and (now()>=m.refusal.until or m.refusal.context!=stamp):
		m.erase("refusal")
		revision += 1
	var exception: String = quest.get("except","")
	if (r.value<policy.hard and exception not in ["hard","both"]) or (m.has("refusal") and exception not in ["temporary","both"]):
		return _deny(7205)
	if m.is_empty():
		m = {"threshold":int(_rng.bounded(21).value),"knowledge":{},"hints":{}}
		memory[speaker.actor] = m
		revision += 1
	var record := Policy.generic(r.value,policy)
	if r.faction and exception not in ["temporary","both"]:
		if Reception.refused(r.reputation,int(_rng.bounded(16).value)-10):
			m["refusal"] = {"until":now()+int(policy.duration),"target":r.target,"context":stamp}
			_expires = mini(_expires,m.refusal.until)
			revision += 1
			return _deny(Reception.record(r,true))
		if r.category!=8 or r.standing<=5: record = Reception.record(r,false)
	greeting = {"record":record,"authored":quest.get("greeting","")}
	if not places.prepare(c,speaker): return false
	facts.town = places.town_name
	facts.region = places.region_name
	var follow: Dictionary = c.quests.social.greeting(speaker.actor) if not speaker.mobile else {}
	if not follow.is_empty(): greeting = follow
	elif not speaker.mobile and not c.placed_people.generated.has(speaker.actor) and work.approach(self):
		if speaker.guild: c.placed_people.guild.close()
		menu = {}
		_reset()
		return true
	elif not candidate.mobile and work.visit.get("checks",{}).get(speaker.actor)=="ready" and work.roster.get(speaker.actor,{}).get("ordinary",false) and quest.is_empty():
		# The retained opportunity no longer has a presentable offer.
		# Keep ordinary questions accessible after the no-work line.
		greeting.message = Words.classic(self,600,context(),facts,Words.phrase(self,context(),"work.empty","I have no work for you."))
	else: greeting.message = Words.greeting(self,greeting)
	topics = Topics.list(self)
	var opened: Dictionary = shell().windows.open("talk",speaker.session,{"hide_hud":true,"conversation":_serial},policy.pause)
	if opened.kind!="applied": return false
	window = opened.id
	return true

func _deny(record: int) -> bool:
	var message := Words.greeting(self,{"record":record},true)
	var output := Words.display(shell(),message,shell().host.controller.providers.presentation.locale)
	if not output.ok: return false
	var origin := speaker
	var id: String = shell().show_prompt({"kind":"information","hide_hud":true,"dungeon":true,"responses":["ok","cancel"],"text":output.text,"refusal":message},_dismiss)
	if id=="": return false
	if origin.mobile: core().civilians.release_dialogue(self,origin.token)
	if origin.get("guild",false): core().placed_people.guild.close()
	menu = {"session":origin.session,"actor":origin.actor}
	_reset()
	prompt = id
	return true

func _dismiss(reply: Dictionary) -> Dictionary:
	if reply.prompt!=prompt: return {"ok":false}
	prompt = ""
	menu = {}
	return {"ok":true}

func request(topic: String, tone: String) -> Dictionary:
	if window=="": return {}
	if not _delivery.is_empty(): return _delivery.packet.duplicate() if _delivery.packet.topic==topic and _delivery.packet.tone==tone else {}
	return {"session":speaker.session,"speaker":speaker.actor,"conversation":_serial,"topic":topic,"tone":tone,"option":count+1}

func practice_current(packet: Dictionary) -> bool:
	return _committing and not _practice.is_empty() and _practice==packet

func grant_current(grant: Dictionary) -> bool:
	return _committing and not _grant.is_empty() and _grant==grant and valid(true) and topics[grant.topic].key==grant.building

# Only the live option may be redelivered. Acknowledgement or closing
# releases its result. A deliberate repeat then has a new option number.
func acknowledge(packet: Dictionary) -> bool:
	if _delivery.is_empty() or _delivery.packet!=packet: return false
	_delivery = {}
	return true

func submit(packet: Dictionary) -> Dictionary:
	if _committing or window=="" or shell().windows.top().get("id")!=window or not packet.get("topic") is String or not Skills.has(packet.get("tone")): return {"ok":false}
	if not _pending.is_empty() and packet!=_pending.packet: return {"ok":false}
	if packet!=request(packet.topic,packet.tone) or not topics.has(packet.topic): return {"ok":false}
	if not valid(true):
		close(false,true)
		return {"ok":false}
	if not _delivery.is_empty(): return _delivery.result.duplicate(true)
	_committing = true
	var result := _commit(packet)
	_committing = false
	return result

func _commit(packet: Dictionary) -> Dictionary:
	var c := core()
	# In an unpaused window MOVE can have a fresh performed interval
	# since admission. Settle it before reading CHAR or revising practice.
	if not shell().ground.retry_activity().ok or not valid(true): return {"ok":false}
	var row: Dictionary = topics[packet.topic]
	var skill: String = Skills[packet.tone]
	var live: Dictionary = c.actors.talk_inputs(speaker.session,skill)
	if not live.ok or not Topics.current(self,row): return {"ok":false}
	if _pending.is_empty():
		var m: Dictionary = memory[speaker.actor]
		var known := Topics.known(self,row,m)
		if skill!="" and not rolls.has(packet.tone):
			var draw := Mapping.percentile(int(live.skill),_rng)
			if not draw.ok: return draw
			rolls[packet.tone] = draw.success
		var score := Policy.score(live.personality,row.index,packet.tone,speaker.group,rolls.get(packet.tone,false),policy)
		var band := Policy.band(score,m.threshold)
		var answer := Topics.answer(self,row,known,band,m)
		if answer.is_empty(): return {"ok":false}
		_pending = {"packet":packet.duplicate(),"result":{"ok":true,"score":score,"band":band,"known":known,"answer":answer}}
		if skill!="" and policy.practice>0 and count%int(policy.cadence)==0:
			_practice = {"session":speaker.session,"actor":speaker.character,"speaker":speaker.actor,"conversation":_serial,
				"option":packet.option,"topic":packet.topic,"skill":skill,"amount":int(policy.practice)}
	var result: Dictionary = _pending.result
	if not _pending.has("pair"):
		var question := Words.question(self,row,packet.tone,packet.option)
		var answer := Words.answer(self,row,result,question.scope.merged({"band":result.band}))
		_pending.pair = {"question":question,"answer":answer}
	var lang: String = shell().host.controller.providers.presentation.locale
	if not Words.display(shell(),_pending.pair.question,lang).ok or not Words.display(shell(),_pending.pair.answer,lang).ok:
		return {"ok":false,"kind":"message_unavailable"}
	if not _practice.is_empty():
		var receipt: Dictionary = c.actors.talk_practice(self,_practice)
		if not receipt.ok: return receipt
	if result.answer.get("mark",false):
		_grant = packet.merged({"building":row.key.duplicate(),"host":speaker.host})
		var mark: Dictionary = c.world.discovery.talk_mark(self,_grant)
		_grant = {}
		if not mark.ok:
			result.answer = {"kind":"unknown"}
			_pending.pair.answer = Words.answer(self,row,result,_pending.pair.question.scope)
	if not _practice.is_empty():
		c.actors.talk_practice(self,_practice,true)
		_practice = {}
	if result.answer.get("spend",false): spent += 1
	count += 1
	_delivery = _pending
	_pending = {}
	return result.duplicate(true)

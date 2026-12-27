extends RefCounted
## QUEST owns generation, the exact displayed terms and the single pending
## decision. NPC owns visit rolls and repeat display. No active pass is
## attached until the existing runner commits the selected request.
const Catalog = preload("res://scripts/quest/definition_catalog.gd")
const Rules = preload("res://scripts/quest/list_edits.gd")
const Words = preload("res://scripts/quest/message_text.gd")
const Talk = preload("res://scripts/ui/talk_words.gd")
const Pass = preload("res://scripts/quest/task_pass.gd")
var _runtime: WeakRef
var serial := 0
var offers := {}
var picker := {}
var follow := {}
var policies := {}
var retained := {}
var rumors := {}
var feedback := ""
var decision := {}
var deadline := 9223372036854775807

func _init(runtime: RefCounted) -> void: _runtime = weakref(runtime)
func runtime() -> RefCounted: return _runtime.get_ref()

func blocked() -> bool:
	return not offers.is_empty() or not decision.is_empty() or not picker.is_empty() or not follow.is_empty() or feedback!=""

# This is a same-session reconstruction. The caller checks the locked
# projection, including visit, assigned terms, policy, order and expiry.
func compatible(data: Dictionary, instances: Dictionary, outcomes: Dictionary) -> bool:
	if data.is_empty(): return true
	var r := runtime()
	for o in data.offers.values():
		if o.ticket!=r._ticket or o.session!=r.scope or o.input.character!=r._character or (o.until and o.until<=r.now()): return false
		if o.input.has("guild"):
			if not r.guild.compatible(o.input): return false
		elif not r.ports.authorized(r.ports.issuer(o.input.giver),o.input.faction): return false
		if not Words.render(r,o.message,Words.locale(r)).ok or not Words.render(r,o.refusal,Words.locale(r)).ok: return false
	for key in data.follow:
		var row: Dictionary = data.follow[key]
		if row.remaining<=0 or (row.until and row.until<=r.now()) or outcomes.get(int(key),{}).get("giver")!=row.actor or r.ports.issuer(row.actor).is_empty(): return false
	for key in data.policies:
		if not instances.has(int(key)): return false
	for key in data.rumors:
		if not instances.has(int(key)) and not outcomes.has(int(key)): return false
	return true

func restore_terms(data: Dictionary) -> void:
	if data.is_empty(): return
	serial = data.serial
	offers = data.offers
	retained = data.retained
	follow = {}
	rumors = {}
	policies = {}
	for key in data.follow: follow[int(key)] = data.follow[key]
	for key in data.rumors: rumors[int(key)] = data.rumors[key]
	for key in data.policies:
		var id := int(key)
		policies[id] = data.policies[key]
	deadline = 9223372036854775807
	for index in [offers,follow,rumors]:
		for row in index.values():
			if row.until: deadline = mini(deadline,row.until)

func depart() -> void:
	for key in offers.keys():
		if offers[key].until==0 and offers[key]!=decision: offers.erase(key)
	picker = {}
	feedback = ""

func interrupted(prompt: String) -> void:
	if picker.get("prompt")==prompt: picker = {}
	if feedback==prompt: feedback = ""

func expire(now: int) -> void:
	if now<deadline: return
	deadline = 9223372036854775807
	for index in [offers,follow,rumors]:
		for key in index.keys():
			var item: Dictionary = index[key]
			if item.until==0: continue
			if item.until<=now:
				if index==offers and (item==decision or runtime().messages.active==item.id):
					deadline = now
				else: index.erase(key)
			else: deadline = mini(deadline,item.until)

func _owner(row: Dictionary, rule: Dictionary) -> String:
	match rule.get("owner","actor"):
		"establishment": return "place/"+row.establishment if row.authorized else ""
		"organization": return "org/"+row.faction if row.authorized and row.faction!="" else ""
	return "actor/"+row.actor

func _existing(row: Dictionary) -> Dictionary:
	for type in ["actor","establishment","organization"]:
		var key := _owner(row,{"owner":type})
		if offers.has(key): return offers[key]
	return {}

func _pool(row: Dictionary, cache: Dictionary) -> Dictionary:
	var r := runtime()
	var c: RefCounted = r.core()
	if row.group<0 or row.group>=Rules.GROUPS.size() or not r._bind(c.provider,c.gates.session): return {}
	if not cache.has("level"):
		var player: Dictionary = c.actors.level_summary(r.scope,c.player_actor)
		if not player.ok: return {}
		cache.level = player.view.actual
		cache.mature = r.ports.shell.get_ref().host.controller.settings.effective.get("quest/mature",false)
	var group: String = Rules.GROUPS[row.group]
	if not cache.has(group):
		var read := Catalog.read(r._registry,r._ticket,"social",group)
		if not read.ok: return {}
		cache[group] = read.value
	var fact: Dictionary = c.factions.standing(r.scope,row.faction)
	if not fact.ok: return {}
	var inputs := {"gender":row.gender,"level":cache.level,"mature":cache.mature,"reputation":int(fact.get("value",0))}
	var slots := {}
	for entry in cache[group]:
		if entry.once and r.taken(entry.quest): continue
		if not Rules.qualifies(entry.values,entry.rule,inputs): continue
		if _owner(row,entry.rule)=="": continue
		# Eligibility can consult many people who share the same list.
		# Resolve capability once per distinct job in this request only.
		if not cache.has(entry.quest): cache[entry.quest] = r._resolve(entry.quest).ok
		if not cache[entry.quest]: continue
		if not slots.has(entry.quest): slots[entry.quest] = {"rule":entry.rule,"sources":[]}
		slots[entry.quest].sources.append({"list":entry.list,"entry":entry.entry})
	return slots

func _compatible(o: Dictionary, row: Dictionary) -> bool:
	if o.input.faction!=row.faction or o.owner!=_owner(row,o.rule): return false
	if o.input.giver==row.actor: return true
	# A change of presenter cannot rewrite an identified person or issuer site.
	if not o.origin.is_empty() and o.origin.get("room")!=row.room: return false
	for message in [o.message,o.refusal]:
		if message.values.has("speaker") or not message.entities.is_empty(): return false
	return true

func eligible(row: Dictionary, status: Variant, cache: Dictionary) -> bool:
	var old := _existing(row)
	if old.is_empty() and status!="ready": return false
	var pool := _pool(row,cache)
	return not pool.is_empty() if old.is_empty() else _compatible(old,row) and _same(old,pool)

func _same(o: Dictionary, pool: Dictionary) -> bool:
	var slot: Dictionary = pool.get(o.input.definition,{})
	return slot.get("rule")==o.rule and o.sources.any(func(source):return source in slot.sources)

func approach(talk: RefCounted, row: Dictionary, status: Variant) -> bool:
	var r := runtime()
	expire(talk.now())
	var old := _existing(row)
	if old.is_empty() and status!="ready": return false
	if not decision.is_empty() or not picker.is_empty() or feedback!="" or r.messages.active!=0: return false
	var pool := _pool(row,{})
	if pool.is_empty() and old.is_empty(): return false
	var claim: Dictionary = talk.speaker.claim.duplicate(true)
	var session := {"claim":claim,"row":row,"visit":talk.work.generation,"retry":talk.policy.work_retry,"session":r.scope}
	if not _current(session): return false
	if not old.is_empty():
		if not _same(old,pool) or not _compatible(old,row): return false
		if old.input.giver!=row.actor:
			# A newly authorized successor can present organizational work.
			# Never rewrite an already named person or a committed site.
			for role in old.actors:
				if old.actors[role]==old.input.giver: old.actors[role] = row.actor
			old.input.giver = row.actor
			old.message.scope.actor = row.actor
			old.refusal.scope.actor = row.actor
		old.merge(session,true)
		return _display(old)
	var ids := pool.keys()
	ids.sort()
	if talk.policy.work_picker:
		var labels := []
		for id in ids:
			var meta := Catalog.read(r._registry,r._ticket,"inspect",id)
			if not meta.ok: return false
			var title: String = meta.value.metadata.title
			labels.append(Words.title(r,id,title if title!="" else meta.value.metadata.name).replace("\n"," ").left(100))
		var token: String = talk.shell().show_prompt({"kind":"quest-choice","dungeon":true,"hide_hud":true,
			"labels":labels,"responses":ids+["cancel"]},_pick)
		if token=="": return false
		picker = session.merged({"prompt":token,"ids":ids})
		return true
	return _select(session,pool,ids,false)

func _pick(reply: Dictionary) -> Dictionary:
	if picker.is_empty() or picker.prompt!=reply.prompt or (reply.response!="cancel" and reply.response not in picker.ids): return {"ok":false}
	var session := picker
	picker = {}
	if reply.response!="cancel":
		picker = session
		picker.prompt = ""
		call_deferred("_picked",session,reply.response)
	return {"ok":true}

func _picked(session: Dictionary, id: String) -> void:
	if picker!=session: return
	picker = {}
	if not _current(session):
		_feedback("invalid_giver")
		return
	var pool := _pool(session.row,{})
	if not pool.has(id): _feedback("eligibility_lost")
	else: _select(session,pool,[id],true)

func _current(o: Dictionary, recast := true) -> bool:
	var r := runtime()
	var c: RefCounted = r.core()
	var work: RefCounted = c.conversation.work
	return r.current() and o.session==r.scope and work.generation==o.visit and work.roster.get(o.row.actor)==o.row and work.available(c,o.row.actor) and c.placed_people.speaking(o.claim,recast) and c.actors.can_converse(r.scope,c.player_actor)

func _select(session: Dictionary, pool: Dictionary, ids: Array, picked: bool) -> bool:
	var r := runtime()
	var last := "empty"
	while not ids.is_empty():
		var index := 0
		if not picked:
			var lease: Dictionary = r.core().randomness.source(r.scope,r,"quest")
			if not lease.ok: return _feedback("unavailable")
			var draw: Dictionary = lease.source.bounded(ids.size())
			if not draw.ok: return _feedback("unavailable")
			index = draw.value
		var id: String = ids.pop_at(index)
		var result := _generate(session,id,pool[id])
		if result.ok:
			offers[result.owner] = result
			return _display(result)
		last = result.kind
		if last!="site_exhausted" or picked or not session.retry: break
	return _feedback(last)

func _generate(session: Dictionary, id: String, slot: Dictionary) -> Dictionary:
	var r := runtime()
	var row: Dictionary = session.row
	serial += 1
	var input := {"session":r.scope,"character":r._character,"definition":id,"origin":"social",
		"giver":row.actor,"faction":row.faction,"offer":{"social":serial},"prerequisites":[],
		"wait":false,"mode":"immediate","sequence":0,"after":0}
	var guild := session.has("guild")
	if guild:
		input.origin = "guild"
		input.offer = {"guild_job":serial}
		input.guild = session.guild
	var read: Dictionary = r._resolve(id,input)
	if not read.ok: return read
	var model: Dictionary = read.value.model
	if "immediate" not in model.starts: return r.refused("invalid_policy")
	var origin: Dictionary = r.sites.origin(input,model)
	if origin.has("error"): return r.refused(origin.error)
	var q := Pass.new(read.value,input,-serial,r.now())
	q.state.origin = origin
	var generation: String = r.sites.generate(q,{})
	if generation!="": return r.refused(generation)
	# A speculative start may not stage a replacement or allocate a member.
	for v in model.resources.values():
		if v.kind=="person" and v.has("bound") and (v.bound.has("successor") or v.bound.has("name")): return r.refused("unavailable_resource")
	if not r._select_people(q): return r.refused("binding_failed")
	var operation := ("guild-" if guild else "social-")+str(serial)
	var message := Words.prepare(r,q,"1000",operation,row.actor)
	var refusal := Words.prepare(r,q,"1001",operation+"/no",row.actor)
	if not Words.render(r,message,Words.locale(r)).ok or not Words.render(r,refusal,Words.locale(r)).ok:
		return r.refused("message_unavailable")
	var until := 0
	if slot.rule.has("defer_ms"):
		until = r.now()+int(slot.rule.defer_ms)
		deadline = mini(deadline,until)
	return session.merged({"ok":true,"id":-serial,"ticket":r._ticket,"owner":"guild/"+row.actor if guild else _owner(row,slot.rule),
		"input":input,"sources":slot.sources,"rule":slot.rule,"message":message,"operation":operation,
		"until":until,"origin":origin,"actors":q.state.actors,"sites":q.state.sites,
		"refusal":refusal})

func _display(o: Dictionary) -> bool:
	var branches := {"yes":{"label":"Yes"},"no":{"label":"No"}}
	var opened: bool = runtime().messages._open({"instance":o.id,"operation":o.operation,"message":o.message,"clue":{},
		"social":o.owner,"answers":{"policy":"defer" if o.until else "cancel","branches":branches},
		"prompt":"","seen":-1,"page":0,"status":"queued","response":""})
	if not opened:
		o.erase("claim")
		o.erase("row")
	return opened

func shown(p: Dictionary) -> bool:
	var r := runtime()
	var o: Dictionary = offers.get(p.social,{})
	if o.get("id")!=p.instance: return false
	if o.input.has("guild"):
		var visit: RefCounted = r.core().placed_people.guild
		return visit.stage=="job" and visit.claim==o.claim and o.ticket==r._ticket
	if not _current(o,false): return false
	var talk: RefCounted = r.core().conversation
	talk.work.visit.checks[o.row.actor] = "spent"
	talk.revision += 1
	return true

func answer(p: Dictionary, answer_id: String) -> bool:
	var o: Dictionary = offers.get(p.social,{})
	if o.get("id")!=p.instance or not decision.is_empty(): return false
	if answer_id==p.answers.policy:
		if o.has("guild"): runtime().core().placed_people.guild.close()
		if (p.get("completed",false) and not o.until) or (o.until and runtime().now()>=o.until): offers.erase(p.social)
		else:
			o.erase("claim")
			o.erase("row")
		return true
	if not p.get("completed",false) or answer_id not in p.answers.branches: return false
	decision = o
	call_deferred("_decide",o.id,answer_id)
	return true

func reason(input: Dictionary) -> String:
	var o := decision
	if o.is_empty() or o.input!=input or offers.get(o.owner)!=o or runtime()._ticket!=o.ticket: return "unauthorized"
	if o.until and runtime().now()>=o.until: return "expired"
	if runtime().taken(input.definition): return "consumed"
	if input.has("guild"): return runtime().guild.reason(o)
	if not _current(o): return "invalid_giver"
	if not _same(o,_pool(o.row,{})): return "eligibility_lost"
	return "ready"

func _decide(id: int, answer_id: String) -> void:
	if decision.get("id")!=id: return
	var r := runtime()
	# A Yes may queue behind another modal. Admission rechecks the claim
	# once gameplay input is available and again at activation.
	var status := reason(decision.input) if answer_id=="no" or r._eligible() else "ready"
	if status!="ready":
		finished(status)
		return
	if answer_id=="no":
		var msg: Dictionary = decision.refusal
		var guild: bool = decision.input.has("guild")
		var claim: Dictionary = decision.claim
		finished("declined")
		var refusal := {"instance":id,"operation":msg.scope.operation,"message":msg,"clue":{},"social":"",
			"answers":{"policy":"locked","branches":{}},"prompt":"","seen":-1,"page":0,"status":"queued","response":""}
		if guild: refusal.return_visit = claim
		if not r.messages._open(refusal) and guild: r.core().placed_people.guild.close()
		return
	var result: Dictionary = r._submit(decision.input)
	if not result.ok and not decision.is_empty(): finished(result.kind)

func bind_pass(q: RefCounted) -> bool:
	var o := decision
	q.state.sites = o.sites.duplicate(true)
	q.state.actors = o.actors.duplicate()
	for role in q.state.actors:
		var resource: Dictionary = q.definition.model.resources[role]
		if resource.has("bound") and q.state.actors[role] not in runtime().core().placed_people.quest_people(resource.bound): return false
	q.index_roles()
	return true

func consumed(job: String) -> void:
	for key in offers.keys():
		if offers[key].input.definition==job: offers.erase(key)

func finished(kind: String, instance := 0) -> void:
	if decision.input.has("guild") and kind!="declined":
		var visit: RefCounted = runtime().core().placed_people.guild
		if visit.claim==decision.claim: visit.close()
	if instance>0 and not decision.input.has("guild"):
		policies[instance] = decision.rule
		_rumor(runtime()._instances[instance],"1005",0)
	offers.erase(decision.owner)
	decision = {}
	if kind not in ["committed","declined"]: _feedback(kind)

func _feedback(kind: String) -> bool:
	var r := runtime()
	if not r.current(): return false
	var view: RefCounted = r.ports.shell.get_ref()
	var fallback: String = {"expired":"That offer has expired.","invalid_giver":"That person is no longer available.",
		"site_exhausted":"I have no suitable work here.","site_blocked":"That place is already in use.",
		"consumed":"You already took this job.","eligibility_lost":"You no longer qualify for this work."}.get(kind,"That work is unavailable.")
	var line := Talk.line(view,"work."+kind,fallback)
	feedback = view.show_prompt({"dungeon":true,"kind":"information","text":line,"responses":["ok","cancel"]},_dismiss)
	return feedback!=""

func _rumor(q: RefCounted, msg: String, until: int) -> void:
	if not q.definition.model.templates.has(msg): return
	var id: int = q.state.instance
	var entry := Words.earn(runtime(),q,msg,"news-"+str(id))
	if entry.is_empty(): return
	rumors[id] = {"id":"news/%d/%s"%[id,msg],"kind":"news","instance":id,"until":until,"expires":until,
		"answer":entry.fallback,"retained":Words.retain(runtime(),q.definition,entry)}
	if q.state.origin.has("region"): rumors[id].region = q.state.origin.region
	if until: deadline = mini(deadline,until)

func outcome(q: RefCounted, status: String) -> void:
	var r := runtime()
	var s: Dictionary = q.state
	if s.has("guild"): return
	var rule: Dictionary = policies.get(s.instance,{})
	policies.erase(s.instance)
	rumors.erase(s.instance)
	if rule.get("retain",false):
		for role in s.clues:
			var clue: Dictionary = s.clues[role]
			var key := "clue/%d/%s"%[s.instance,role]
			retained[key] = {"id":key,"instance":s.instance,"due":0,"label":clue.entity.name,
				"answer":clue.entry.fallback,"retained":Words.retain(r,q.definition,clue.entry)}
	if status not in ["success","failure"]: return
	var until: int = r.now()+int(rule.expiry_ms) if rule.has("expiry_ms") else 0
	_rumor(q,"1007" if status=="success" else "1006",until)
	if s.giver=="": return
	var msg := "1008" if status=="success" else "1009"
	if not q.definition.model.templates.has(msg): return
	var entry := Words.earn(r,q,msg,"outcome-"+str(s.instance))
	if entry.is_empty(): return
	if until: deadline = mini(deadline,until)
	follow[s.instance] = {"actor":s.giver,"message":Words.retain(r,q.definition,entry),"remaining":int(rule.get("repeat",1)),
		"until":until,"reveal":rule.get("reveal",false),"text":entry.fallback}

func greeting(actor: String) -> Dictionary:
	expire(runtime().now())
	# Insertion is terminal commitment order, including equal clock ticks.
	var ids := follow.keys()
	ids.reverse()
	for id in ids:
		if follow[id].actor==actor: return {"outcome":id,"message":follow[id].message.duplicate(true)}
	return {}

func delivered(talk: RefCounted, layer: String) -> void:
	var r := runtime()
	if not r.current() or talk!=r.core().conversation or talk.window!=layer or not talk.valid(true): return
	var id: int = talk.greeting.get("outcome",0)
	if not follow.has(id) or follow[id].actor!=talk.speaker.actor: return
	talk.greeting.erase("outcome")
	_consume(id)

func _consume(id: int) -> void:
	if not follow.has(id): return
	var r := runtime()
	var row: Dictionary = follow[id]
	if row.reveal:
		var key := "post/"+str(id)
		retained[key] = {"id":key,"instance":id,"due":0,"label":r._outcomes[id].title,"answer":row.text,"retained":row.message}
	row.remaining -= 1
	if row.remaining==0: follow.erase(id)

func _dismiss(reply: Dictionary) -> Dictionary:
	if reply.prompt!=feedback: return {"ok":false}
	feedback = ""
	return {"ok":true}

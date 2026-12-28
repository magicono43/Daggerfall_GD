extends RefCounted
## One blocking window. The runner's authored pass and ascending committed
## instance order serialize enqueue. Deferral sleeps that pass until Journal.
const Words = preload("res://scripts/quest/message_text.gd")
var _runtime: WeakRef
# Validated but disarmed until the joint UI/resumption gate.
var restored := {}
var pending := {}
var active := 0

func _init(r: RefCounted) -> void:
	_runtime = weakref(r)

func reset() -> void:
	restored.clear()
	pending.clear()
	active = 0

func reward(operation: String, text: String) -> void:
	var r = _runtime.get_ref()
	if r.ports.shell==null or r.ports.shell.get_ref()==null: return
	var hud = r.ports.shell.get_ref().gameplay_hud
	if hud!=null: hud.notify(r.scope,{"key":"quest.reward","context":operation.sha256_text(),"text":text})

func enqueue(op: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if r==null or not r.current() or not r._busy or r._operation!=op or active!=0: return false
	var q: RefCounted = r._instances.get(op.instance)
	if q==null or q.state.resume<0: return false
	var msg := str(op.args[0].value)
	var p: Dictionary = pending.get(op.instance,{})
	if p.is_empty():
		var message := Words.prepare(r,q,msg,op.id,op.actor)
		var answers: Dictionary = op.args[1].value if op.args.size()>1 else {"policy":"locked","branches":{}}
		var clue: Dictionary = q.definition.model.get("clues",{}).get(msg,{})
		p = {"instance":op.instance,"operation":op.id,"command":op.command,"message":message,"clue":clue,
			"answers":answers,"prompt":"","seen":-1,"page":0,"status":"queued","response":""}
	elif p.operation!=op.id or p.status!="failed": return false
	if op.command=="@quest:notice":
		var output := Words.render(r,p.message,Words.locale(r))
		if not output.ok: return false
		var status: String = r.ports.shell.get_ref().gameplay_hud.notify(r.scope,{"key":"quest.notice","context":op.id,"text":output.text})
		return status not in ["invalid","stale"]
	if r.opening.current(): return r.opening.enqueue(p)
	if not _open(p):
		if r.current() and p.message.values.values().all(func(value):return value!=null):
			p.status = "failed"
			pending[p.instance] = p
		return false
	return true

func deferred() -> bool:
	for p in pending.values():
		if p.status=="deferred": return true
	return false

func reopen() -> bool:
	var r: RefCounted = _runtime.get_ref()
	if active!=0 or not r._eligible() or r._busy: return false
	for p in pending.values():
		if p.status!="deferred": continue
		if not r._instances.has(p.instance): return false
		var who: Dictionary = r.core().placed_people.quest_person(p.message.scope.actor)
		if not who.is_empty() and not who.loaded: return false
		if not _valid(p,r._instances[p.instance],""):
			p.status = "stale"
			r._wake(p.instance)
			return false
		return _open(p)
	return false

# Only a settled page can be captured. A pending delivery is represented
# by its operation, assigned values and progress, never a window callback.
func checkpoint() -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var rows := []
	for id in pending:
		var p: Dictionary = pending[id]
		if id<=0 or p.status not in ["open","deferred"] or not r._instances.has(id): return {}
		if p.status=="open":
			var shell: RefCounted = r.ports.shell.get_ref()
			if not shell.windows.settled_prompt(p.prompt): return {}
			var ui: Control = shell.dungeon_message
			if active!=id or not current(p.prompt) or not is_instance_valid(ui) or ui.layer.id!=p.prompt or not ui._shown or ui._page_index!=p.page: return {}
		elif p.answers.policy!="defer" or p.prompt!="": return {}
		if p.seen<0 or p.seen>=p.pages or p.page>p.seen: return {}
		var m: Dictionary = p.message
		rows.append({"instance":id,"operation":p.operation,"command":p.command,"status":p.status,
			"seen":p.seen,"page":p.page,"pages":p.pages,"completed":p.get("completed",false),
			"answers":p.answers.branches.keys(),"policy":p.answers.policy,"actor":m.scope.actor,
			"message":m.scope.message,"variant":m.variant,"values":m.values.duplicate(true),"entities":m.entities.duplicate(true)})
	return {"rows":rows}

func _cold(packet: Dictionary) -> bool:
	if packet.is_empty(): return false
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	return c.quests==r and r.scope==packet.ticket.scope and r._character==packet.selection.reference.identity.character and r._ticket==packet.content and c.completion.participant_current(c.provider,packet,"ui")

func prepare_native(packet: Dictionary) -> bool:
	if restored.is_empty(): return pending.is_empty() and active==0
	if not _cold(packet) or active!=0 or not pending.is_empty(): return false
	var r: RefCounted = _runtime.get_ref()
	var plan := rebuild(restored.values(),r._instances,packet)
	if plan.is_empty() or not _cold(packet): return false
	if plan.front!=0:
		var windows: RefCounted = r.ports.shell.get_ref().windows
		var prepare := func() -> Dictionary:
			return {"ok":_open(plan.pending[plan.front],"",packet)}
		var validate := func() -> Dictionary:
			return {"ok":_cold(packet)}
		if not windows.present_child("prompt",r.scope,prepare,validate).ok: return false
		if not windows.settled_prompt(plan.pending[plan.front].prompt): return false
		if not r.ports.shell.get_ref().stage_quest_prompt(packet,plan.content): return false
	pending = plan.pending
	active = plan.front
	restored.clear()
	return true

func rebuild(rows: Array, instances: Dictionary, packet := {}) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var staged := {}
	var front := 0
	var content := {}
	for row in rows:
		var q: RefCounted = instances.get(row.instance)
		if q==null or q.state.resume<0 or not q.state.fault.is_empty() or staged.has(row.instance): return {}
		var task: Dictionary = q.definition.model.tasks[q.state.resume]
		var cursor: Dictionary = q.state.tasks[task.id]
		var ordinal: int = cursor.next-1
		if ordinal<0 or ordinal not in cursor.done or q.operation_id(task.id,cursor.run,ordinal)!=row.operation: return {}
		var cmd: Dictionary = task.commands[ordinal]
		if cmd.id!=row.command or str(cmd.args[0].value)!=row.message or cmd.id not in ["@quest:prompt","@quest:promptmulti","@quest:say"]: return {}
		var answers: Dictionary = cmd.args[1].value if cmd.args.size()>1 else {"policy":"locked","branches":{}}
		if row.policy!=answers.policy or row.answers!=answers.branches.keys() or row.actor!=cursor.claim.get("actor",q.state.giver): return {}
		var tokens: Array = q.definition.model.templates.get(row.message,{}).get(str(row.variant),[])
		if tokens.is_empty() or row.completed!=(row.seen==row.pages-1) or row.page<0: return {}
		if row.message in q.definition.model.get("once",[]) and q.state.shown.has(row.message)!=row.completed: return {}
		var scope := {"quest":q.state.definition,"instance":row.instance,"session":r.scope,"character":r._character,
			"actor":row.actor,"operation":row.operation,"message":row.message,"variant":row.variant}
		var message := Words.Text.prepare(r._registry,scope,Words.COLLECTION,Words.Templates.key(q.state.definition,row.message),row.variant,tokens,row.values,q.definition.source)
		message.entities = row.entities
		var p := {"instance":row.instance,"operation":row.operation,"command":cmd.id,"message":message,
			"clue":q.definition.model.get("clues",{}).get(row.message,{}),"answers":answers,"prompt":"",
			"seen":row.seen,"page":row.page,"pages":row.pages,"status":row.status,"response":""}
		if row.completed: p.completed = true
		if not _valid(p,q,"",packet): return {}
		var result := _project(p,Words.locale(r),packet)
		if not result.ok or result.pages.size()!=row.pages: return {}
		if row.status=="open":
			if front!=0: return {}
			front = row.instance
			content = result
		staged[row.instance] = p
	return {"pending":staged,"front":front,"content":content}

# Reserve the new layer while the original request still owns its hold.
# Failure discards the provisional child before any owner is replaced.
func stage(plan: Dictionary) -> bool:
	if plan.front==0: return active==0
	var r: RefCounted = _runtime.get_ref()
	var shell: RefCounted = r.ports.shell.get_ref()
	var old: String = pending.get(active,{}).get("prompt","")
	if active!=plan.front or not shell.windows.settled_prompt(old): return false
	var prepare := func() -> Dictionary:
		return {"ok":_open(plan.pending[plan.front],old)}
	var validate := func() -> Dictionary:
		return {"ok":r.current() and active==plan.front and pending.get(active,{}).get("prompt")==old}
	return shell.windows.present_child("prompt",r.scope,prepare,validate).ok

func publish(plan: Dictionary) -> void:
	var old: String = pending.get(active,{}).get("prompt","")
	pending = plan.pending
	active = plan.front
	if active==0: return
	var r: RefCounted = _runtime.get_ref()
	var shell: RefCounted = r.ports.shell.get_ref()
	shell.windows.retire_layer(old,r.scope)
	shell.schedule_render()

func _open(p: Dictionary, replacing := "", packet := {}) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var view: RefCounted = r.ports.shell.get_ref()
	if view==null or view.windows.top().get("id","")!=replacing: return false
	var content := _project(p,Words.locale(r),packet)
	if not content.ok: return false
	var responses: Array = content.labels.keys()
	if responses.is_empty(): responses.append("ok")
	if p.answers.policy!="locked": responses.append(p.answers.policy)
	var token: String = view.show_prompt({"dungeon":true,"hide_hud":true,"kind":"information" if content.labels.is_empty() else "quest-response",
		"quest":p.operation,"authored":true,"text":content.text,"responses":responses,"page":p.page,"policy":p.answers.policy},respond)
	if token=="" or (not r.current() and not _cold(packet)) or view.windows.top().get("id")!=token: return false
	p.prompt = token
	p.status = "open"
	p.pages = content.pages.size()
	if (replacing=="" or r.opening.current()) and packet.is_empty():
		pending[p.instance] = p
		active = p.instance
	return true

func _project(p: Dictionary, lang: String, packet := {}) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var m: Dictionary = p.message
	var presentation: RefCounted = r.ports.shell.get_ref().host.controller.providers.presentation
	for symbol: String in m.values:
		if symbol.begins_with("key."): m.values[symbol] = Words.binding_label(r,symbol)
	var cold := _cold(packet)
	var result := Words.Text.resolve(r._registry,m.scope,m,lang,true,presentation) if cold else Words.render(r,m,lang,presentation)
	if not result.ok: return result
	var pages := Words.pages(result.tokens)
	if pages.is_empty(): return {"ok":false}
	var labels := {}
	var options: Dictionary = p.answers.branches
	if p.clue.get("boundary")=="activate": options = {"activate":{"label":"Ask about this"},"ok":{"label":"Close"}}
	for id in options:
		var instance := Words.literal(r._registry,m.scope,m.scope.quest,m.scope.message,options[id].label,id)
		var label := Words.Text.resolve(r._registry,m.scope,instance,lang,true,presentation,true) if cold else Words.render(r,instance,lang,presentation,true)
		if not label.ok: return label
		labels[id] = label.text
	return {"ok":true,"pages":pages,"labels":labels,"text":result.text,"scope":m.scope.duplicate(),"locale":lang}

func current(prompt: String) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var p: Dictionary = pending.get(active,{})
	return r!=null and r.current() and active!=0 and p.get("prompt")==prompt and p.status=="open" and (r._instances.has(active) or (active<0 and p.has("social"))) and r.ports.shell.get_ref().windows.top().get("id")==prompt and r.core().saves.current_character()==p.message.scope.character

func project(prompt: String, lang: String) -> Dictionary:
	if not current(prompt): return {"ok":false}
	var p: Dictionary = pending[active]
	var result := _project(p,lang)
	if not result.ok or result.pages.size()!=p.pages: return {"ok":false}
	return result

func _valid(p: Dictionary, q: RefCounted, choice: String, packet := {}) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var s: Dictionary = q.state
	if s.resume<0 or not s.fault.is_empty(): return false
	if not _cold(packet) and (not r.current() or r._character!=r.core().saves.current_character()): return false
	var t: Dictionary = q.definition.model.tasks[s.resume]
	var cursor: Dictionary = s.tasks[t.id]
	if cursor.dropped or not q.allowed(t) or q.operation_id(t.id,cursor.run,cursor.next-1)!=p.operation: return false
	for role in p.message.entities:
		if Words.resource(r,q,role).get("id")!=p.message.entities[role].get("id"): return false
	if p.answers.branches.is_empty(): return true
	if choice!="" and (not p.answers.branches.has(choice) or s.tasks[p.answers.branches[choice].task].dropped): return false
	if (t.mode!="deadline" and q.pending_expiry()) or not cursor.on or not r.ports.update_resources(s,q.definition.model): return false
	if t.has("interaction"):
		var people: RefCounted = r.core().placed_people
		var actor: String = cursor.claim.actor
		var row: Dictionary = people._by_actor.get(actor,{})
		var person: Dictionary = people.quest_person(actor)
		if actor!=p.message.scope.actor or person.is_empty(): return false
		if not person.loaded:
			if p.status!="deferred": return false
		elif cursor.claim.get("incarnation",people._incarnation)!=people._incarnation or row.is_empty() or not row.dialogue or row.flags.has("hidden") or row.flags.has("muted"): return false
		# A deferred reader may have walked away. Repeat the original MOVE
		# target/access check at commitment, never on layout or highlight.
		# The open modal quarantines MOVE rays. Only the ensuing task
		# pass can authorize a branch, after the prompt has surrendered input.
		if p.status=="answered":
			if not cursor.claim.has("incarnation"):
				if not people.renew_delivery(r,cursor.claim): return false
			elif not cursor.claim.has_all(["revision","activation","access"]) or not people.delivery_current(r,cursor.claim): return false
	if s.giver!="" and not r.ports.authorized(r.ports.issuer(s.giver),s.get("guild",{}).get("speaker",s.faction)): return false
	q._read_error = ""
	return q._matches(r,t,t.has("interaction") or t.has("crossing") or t.has("item_event") or t.has("cast_event")) and q._read_error==""

func shown(prompt: String, page: int, sender: Control) -> bool:
	if not current(prompt): return false
	var p: Dictionary = pending[active]
	var r: RefCounted = _runtime.get_ref()
	if r.ports.shell.get_ref().dungeon_message!=sender or page<0 or page>p.seen+1 or page>=p.pages: return false
	if p.has("social"):
		p.page = page
		p.seen = maxi(page,p.seen)
		if page==p.pages-1 and not p.get("completed",false):
			if p.social!="" and not r.social.shown(p): return false
			p.completed = true
		return true
	var q: RefCounted = r._instances[active]
	if not _valid(p,q,""):
		if r.opening.current(): r.opening.call_deferred("_fail","Opening conditions changed. Retry Begin Game.")
		p.status = "stale"
		p.prompt = ""
		active = 0
		r._wake(p.instance)
		return false
	p.page = page
	p.seen = maxi(page,p.seen)
	if page==p.pages-1 and not p.get("completed",false):
		p.completed = true
		var msg: String = p.message.scope.message
		if msg in q.definition.model.get("once",[]): q.state.shown[msg] = true
		_reveal(p,q,"show")
	return true

func _reveal(p: Dictionary, q: RefCounted, boundary: String) -> void:
	if p.clue.get("boundary")!=boundary or q.state.clues.has(p.clue.role): return
	var role: String = p.clue.role
	var r: RefCounted = _runtime.get_ref()
	var m: Dictionary = p.message
	var lang := Words.locale(r)
	var output := Words.render(r,m,lang,r.ports.shell.get_ref().host.controller.providers.presentation)
	if not output.ok or Words.resource(r,q,role)!=m.entities[role]: return
	var entry := {"message":m.scope.message,"variant":m.variant,"timestamp":r.now(),"values":m.values,
		"entities":m.entities,"fallback":output.text,"locale":lang}
	q.state.clues[role] = {"entity":m.entities[role],"entry":entry}

func respond(reply: Dictionary) -> Dictionary:
	if not current(reply.prompt): return {"ok":false}
	var r: RefCounted = _runtime.get_ref()
	var p: Dictionary = pending[active]
	if p.has("social"):
		if p.social=="":
			if reply.response!="ok" or not p.get("completed",false): return {"ok":false}
			if p.has("return_visit"): r.core().placed_people.guild.call_deferred("return_from_job",p.return_visit)
		elif not r.social.answer(p,reply.response): return {"ok":false}
		pending.erase(active)
		active = 0
		if r.opening.current(): r.opening.answered(p,reply.prompt)
		return {"ok":true}
	var q: RefCounted = r._instances[active]
	var id: String = reply.response
	if id=="defer" and p.answers.policy=="defer":
		p.status = "deferred"
		r._awake.erase(active)
	elif id=="cancel" and p.answers.policy=="cancel":
		p.status = "cancelled"
	else:
		if p.seen!=p.pages-1: return {"ok":false}
		if p.answers.branches.is_empty():
			if id!="ok" and not (id=="activate" and p.clue.get("boundary")=="activate"): return {"ok":false}
		elif not p.answers.branches.has(id): return {"ok":false}
		if not _valid(p,q,id): p.status = "stale"
		else:
			if p.answers.branches.is_empty(): _reveal(p,q,"activate" if id=="activate" else "ack")
			p.status = "answered"
			p.response = id
	if p.status!="deferred": r._wake(active)
	p.prompt = ""
	active = 0
	if p.answers.branches.is_empty() and p.status=="answered": pending.erase(p.instance)
	if r.opening.current() and p.status!="answered":
		r.opening.call_deferred("_fail","Opening response expired. Retry Begin Game.")
		return {"ok":true}
	if r.opening.current(): r.opening.answered(p,reply.prompt)
	return {"ok":true}

## Called on layer withdrawal, including before the first page was built.
func interrupted(prompt: String) -> void:
	var p: Dictionary = pending.get(active,{})
	if p.get("prompt")!=prompt: return
	var r: RefCounted = _runtime.get_ref()
	if r!=null and r.opening.current():
		r.opening.call_deferred("_fail","Opening presentation was interrupted. Retry Begin Game.")
		return
	if p.has("social"):
		if p.social!="" and r!=null: r.social.answer(p,p.answers.policy)
		if p.has("return_visit") and r!=null: r.core().placed_people.guild.close()
		pending.erase(active)
		active = 0
		return
	active = 0
	p.prompt = ""
	p.status = "interrupted"
	if r!=null and r.current(): r._wake(p.instance)

func resume(q: RefCounted) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var p: Dictionary = pending.get(q.state.instance,{})
	if p.is_empty() or p.status=="failed": return true
	if p.status=="deferred":
		if q.pending_expiry(): p.status = "stale"
		else: r._awake.erase(q.state.instance)
	if p.status in ["deferred","open"]: return false
	var t: Dictionary = q.definition.model.tasks[q.state.resume]
	var cursor: Dictionary = q.state.tasks[t.id]
	if p.status=="interrupted":
		# Only the unacknowledged display is owed. Never rewind past its ordinal.
		cursor.next -= 1
		cursor.done.erase(cursor.next)
		cursor.retry = "rejected"
		p.status = "failed"
		r.episodes.suspend(q,{"kind":"rejected","reason":"rejected","command":p.command,"operation":p.operation,"ordinal":cursor.next})
		return false
	pending.erase(p.instance)
	if p.status=="answered" and _valid(p,q,p.response):
		_reveal(p,q,"ack")
		q._assign(p.answers.branches[p.response].task,true,cursor)
	else:
		# Cancel or stale terms end this attempt. Pending clock tasks still run.
		cursor.next = t.commands.size()
		cursor.on = false
		cursor.reset = true
	return true

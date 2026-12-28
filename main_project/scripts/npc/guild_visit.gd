extends RefCounted
## One interaction per placed owner. Never bind a second NPC participant.
const Text = preload("res://scripts/save/presentation.gd")
const Services = preload("res://scripts/data/faction_guild_policy.gd")
var _people: WeakRef
var claim := {}
var offer := {}
var prompt := ""
var stage := ""
var operation := ""
var entered := false
var route := {}
var accepted := {}
var picker := {}
var selected := ""
var delivered := {}

func benefits() -> RefCounted: return core().factions.membership.benefits

func _init(people: RefCounted) -> void: _people = weakref(people)
func people() -> RefCounted: return _people.get_ref()
func core() -> RefCounted: return people()._core.get_ref()
func shell() -> RefCounted: return null if people().shell==null else people().shell.get_ref()
func opened() -> bool: return not claim.is_empty()

func close() -> void:
	if not opened(): return
	var id := prompt
	var scope: String = claim.session
	claim = {}
	entered = false
	route = {}
	accepted = {}
	picker = {}
	selected = ""
	delivered = {}
	offer = {}
	prompt = ""
	operation = ""
	stage = ""
	if not id.is_empty() and shell()!=null: shell().windows.retire_layer(id,scope)

func begin(packet: Dictionary) -> bool:
	if opened() or shell()==null: return false
	claim = packet.duplicate(true)
	# Settle performed motion before CHAR checks intake or rank inputs.
	if not shell().ground.retry_activity().ok:
		close()
		return false
	offer = core().factions.membership.visit(people(),claim)
	if not offer.ok:
		close()
		return false
	route = benefits().inspect(offer.terms,claim.service.service)
	var refill: Dictionary = benefits().enter(self)
	var initial: String = offer.review.get("cause","menu")
	if refill.get("amount",0)>0: initial = "refilled"
	elif not refill.ok:
		core().diagnostic.emit("Guild entry unavailable. "+str(refill.get("reason",refill)))
		initial = "technical"
	_show(initial,packet.session,packet.sequence)
	return not prompt.is_empty()

func _text(key: String, fallback: String, values := {}) -> String:
	var p: RefCounted = shell().host.controller.providers
	return Text.text(p.definitions,p.presentation.locale,"guild."+key,fallback,values,"hud")

func _classic(record: int, variant := 0) -> String:
	if record<=0: return ""
	var p: RefCounted = shell().host.controller.providers
	var raw := preload("res://scripts/data/structured_text.gd").read(p.classic,record)
	if not raw.ok: return ""
	var selected := preload("res://scripts/data/text_tokens.gd").select_classic(raw,variant)
	return preload("res://scripts/data/creation_career.gd").literal(selected)

# Preserve classic line breaks but omit promises of unimplemented services.
# Unrecognized text from a different edition falls back to catalog copy.
func _mage(kind: String,q: Dictionary) -> String:
	var line := ""
	var values := {}
	match kind:
		"confirm":
			if operation!="join": return ""
			var prompt := _classic(606)
			if not prompt.contains("Are you interested"): return ""
			line = prompt.get_slice("\n",0)+"\n"+prompt.substr(prompt.find("Are you interested"))
		"joined":
			line = _classic(5293).get_slice(" It will take",0)
		"promoted":
			if q.earned==2:
				var text := _classic(5230)
				if not text.contains("Now that"): return ""
				line = text.get_slice("Now that",0).strip_edges()+"\n"+_classic(5236,1).get_slice("\n",0)
			else: line = _classic(5236,1)
		"demoted": line = _classic(667)
		"expelled": line = _classic(668,1)
	if line.is_empty(): return ""
	if line.contains("%lev"):
		var title: Array = q.policy.rules.ranks[offer.result.rank if kind=="joined" else q.earned]
		values.rank = _text(q.variant+"."+title[0],title[1])
		line = line.replace("%lev","{rank:string:plain}")
	if line.contains("%pc"):
		var player: String = core().actors.projection(q.session,core().player_actor).record.identity.name
		if line.contains("%pcf"): values.first = player.get_slice(" ",0)
		if line.contains("%pcn"): values.player = player
		line = line.replace("%pcn","{player:string:plain}").replace("%pcf","{first:string:plain}")
	if line.contains("%"): return ""
	return _text("mages."+kind,line,values)

func _message(kind: String) -> String:
	var q: Dictionary = offer.terms
	var name: String = q.name
	if kind=="confirm" and q.group!=q.variant:
		name += " ("+_text("variant."+q.variant,q.variant.capitalize())+")"
	var values := {"guild":name}
	if q.guild=="packs/dfu#faction-40" and name=="The Mages Guild" and q.variant=="mages":
		var specific := _mage(kind,q)
		if specific!="": return specific
	match kind:
		"getting":
			var player: String = core().actors.projection(q.session,core().player_actor).record.identity.name
			return _text("gettingQuests1","Hmm, let me see what tasks we have available.")+"\n"+_text("gettingQuests2","Please have patience and wait here a moment, {first:string:plain}.",{"first":player.get_slice(" ",0)})
		"empty":
			var line := _classic(600)
			if line.is_empty() or line.contains("%"): line = "I have no work for you at present."
			return _text("quests.empty",line)
		"occupied": return _text("quests.occupied","Finish your current assignment first.")
		"lost": return _text("quests.lost","That assignment is no longer available.")
		"members": return _text(kind,"My services are reserved for members only.")
		"rank":
			var hint := _classic(3100)
			if hint.contains("%"): hint = ""
			return (hint+"\n" if hint!="" else "")+_text(kind,"You must be rank {rank:string:plain} or higher for this service.",{"rank":str(route.minimum)})
		"refilled","armor","used","house":
			var raw := _classic({"refilled":465,"armor":463,"used":461,"house":462}[kind])
			if raw!="" and not raw.contains("%"): return _text("classic."+kind,raw)
			return _text(kind,kind.capitalize())
		"technical","blocked-armor","used-house","no-house","other-town": return _text(kind,"Service unavailable.")
		"service-confirm":
			var terms: Dictionary = accepted.terms
			var line := _text("terms","{action:string:plain} for {price:string:plain} gold?",{"action":accepted.action.label,"price":str(terms.price)})
			if accepted.has("learning"):
				line = _text("spell-terms","{spell:string:plain} ({cost:string:plain} spell points)\nBuy for {price:string:plain} gold?",{"spell":accepted.learning.settings.name,"cost":str(accepted.learning.cost),"price":str(terms.price)})
			if terms.get("adjustment",0)<0:
				line = _text("discount","{guild:string:plain} discount of {amount:string:plain} gold.",{"guild":name,"amount":str(-terms.adjustment)})+"\n"+line
			return line
		"confirm":
			if operation=="resign": return _text("resign","Resign from {guild:string:plain}? You will lose member access. Your standing and accepted quests will remain.",values)
			return _text("join","Are you interested in joining {guild:string:plain}?",values)
		"conflict": return _text(kind,"You must resign from your current order before joining {guild:string:plain}.",values)
		"cooldown": return _text(kind,"It is too soon to rejoin {guild:string:plain}.",values)
		"standing","skills":
			var line := _classic(Services.denial(q.guild,kind))
			if line!="" and not line.contains("%"): return _text(q.variant+"."+kind,line)
			return _text(kind,"Your reputation is too low." if kind=="standing" else "Your skills do not yet qualify you.")
		"prerequisite": return _text(kind,"You do not meet the other requirements for membership.")
		"resigned": return _text(kind,"You have resigned from {guild:string:plain}.",values)
		"expelled": return _text(kind,"You no longer meet the requirements of {guild:string:plain}. You have been expelled.",values)
		"joined","promoted","demoted":
			var title: Array = q.policy.rules.ranks[offer.result.rank if kind=="joined" else q.earned]
			values.rank = _text(q.variant+"."+title[0],title[1])
			return _text(kind,{"joined":"Welcome to {guild:string:plain}. Your rank is {rank:string:plain}.","promoted":"Congratulations. You have been promoted to {rank:string:plain} in {guild:string:plain}.","demoted":"You have been demoted to {rank:string:plain} in {guild:string:plain}."}[kind],values)
		"exception": return _text(kind,"This order does not permit resignation.")
		"stale": return people()._line("stale")
	return people()._line("unavailable")

func _show(kind: String, session: String, sequence: int) -> void:
	if claim.get("session")!=session or claim.sequence!=sequence: return
	if shell()==null or not core().factions.current(session) or not shell().windows.top().is_empty():
		close()
		return
	stage = kind
	if kind not in ["getting","jobs","picker","armor"]: picker = {}
	var data := {"dungeon":true,"hide_hud":true,"kind":"guild","stage":stage,"responses":["ok","cancel"],"text":""}
	if stage=="menu":
		var member: bool = offer.terms.earned>=0
		var visible := route.has("id")
		var action := "resign" if member else "join"
		data["member"] = member
		data["labels"] = [_text("leave" if member else "apply","Resign" if member else "Join Guild"),_text("talk","Talk"),_text("service."+route.id,route.caption) if visible else "",_text("exit","Exit")]
		data["responses"] = [action,"talk","service","cancel"] if visible else [action,"talk","cancel"]
		data["shortcut"] = route.shortcut if visible else 0
	elif stage=="jobs":
		data.kind = "quest-choice"
		data.labels = picker.labels
		data.responses = picker.ids+["cancel"]
	elif stage=="picker":
		data.labels = []
		data.responses = []
		data.hand_in = true
		data.previews = []
		var previews := {}
		for id in picker.choices:
			var profile: String = picker.choices[id]
			if not previews.has(profile): previews[profile] = core().items.order_preview(profile,picker.material)
			var read: Dictionary = previews[profile]
			if not read.ok:
				close()
				return
			var name := preload("res://scripts/ui/inventory_names.gd").resolve(core().items.definitions,shell().host.controller.providers.presentation,read.record)
			data.labels.append(_text("piece."+profile,name.name))
			data.previews.append(read.record)
			data.responses.append(id)
		data.responses.append("cancel")
	else:
		data.text = _message(stage)
		if stage=="expelled":
			match offer.review.requirement:
				"standing": data.text += "\n"+_text("standing","Your reputation is too low.")
				"skills": data.text += "\n"+_text("skills","Your skills do not yet qualify you.")
				"prerequisite": data.text += "\n"+_text("prerequisite","You do not meet the other requirements for membership.")
		if stage in ["confirm","service-confirm"]: data.responses = ["yes","no","cancel"]
	prompt = shell().show_prompt(data,_reply)
	if prompt.is_empty(): close()

func _reply(reply: Dictionary) -> Dictionary:
	if not opened() or reply.prompt!=prompt or shell()==null or shell().windows.top().get("id")!=prompt: return {"ok":false}
	prompt = ""
	if stage=="picker" and picker.choices.has(reply.response): selected = reply.response
	# Modal input owns the pointer. Recast the original aim through MOVE
	# after the prompt has released its own gameplay gate.
	call_deferred("_choose",reply.response,claim.session,claim.sequence)
	return {"ok":true}

func _choose(choice: String, session: String, sequence: int) -> void:
	if claim.get("session")!=session or claim.sequence!=sequence: return
	if shell()==null or not shell().windows.top().is_empty():
		close()
		return
	var next := ""
	match choice:
		"ok":
			if stage=="getting": next = core().quests.guild.list_jobs(self)
			elif stage in ["empty","occupied"]:
				if resume_menu(claim): return
			elif stage in ["promoted","demoted","rank","members"]: next = "menu"
			elif stage=="refilled": next = offer.review.get("cause","menu")
			elif stage=="armor": next = "picker" if benefits().current(self,"armor") else "stale"
		"join","resign":
			operation = choice
			var q: Dictionary = offer.terms
			var fresh: Dictionary = core().factions.qualify(session,q.provider)
			if not core().factions.membership.same_terms(fresh,q) or not people().guild_current(core().factions.membership,claim): next = "stale"
			elif choice=="join" and not q.admission: next = q.reason
			elif choice=="resign" and not q.policy.rules.resign: next = "exception"
			else: next = "confirm"
		"yes" when stage=="service-confirm":
			var paid: Dictionary = benefits().commit(self)
			if not paid.ok: next = "service-confirm" if paid.get("changed",false) else ("technical" if paid.get("kind")=="unavailable" else "stale")
		"yes":
			var result: Dictionary = core().factions.membership.confirm(people(),offer,operation)
			offer.result = result
			next = result.get("cause","stale")
		"talk":
			if claim.dialogue and core().conversation.guild_talk(self,claim): return
			next = "stale"
		"service" when stage=="menu": next = _service()
		_ when stage=="jobs" and choice!="cancel": next = core().quests.guild.select(self,choice)
		_ when stage=="picker" and picker.choices.has(choice):
			var delivery: Dictionary = core().factions.membership.orders.deliver(self,choice)
			if not delivery.ok:
				match delivery.get("kind"):
					"stale": next = "stale"
					"admission_rejected": next = "blocked-armor"
					_:
						core().diagnostic.emit("Order delivery failed. "+str(delivery))
						next = "technical"
	if next.is_empty() and choice in ["no","cancel"] and stage in ["confirm","service-confirm","picker","getting","jobs"]:
		if resume_menu(claim): return
	if next.is_empty() and choice=="yes" and stage=="service-confirm":
		var settings: Dictionary = core().actors.definitions.point_query("world.arrivals",{"op":"talk","host":people().live.host})
		if settings.ok and settings.policy.return_menu and resume_menu(claim): return
	if next in ["browse","job"]:
		stage = next
		return
	if next.is_empty(): close()
	else: _show(next,session,sequence)

func return_from_job(original: Dictionary) -> void:
	if claim==original and not resume_menu(original): close()

func resume_menu(original: Dictionary) -> bool:
	if claim!=original or not people().guild_current(core().factions.membership,claim): return false
	var fresh: Dictionary = core().factions.qualify(claim.session,offer.terms.provider)
	if not fresh.ok: return false
	offer.terms = fresh
	route = benefits().inspect(fresh,claim.service.service)
	_show("menu",claim.session,claim.sequence)
	return prompt!=""

func _service() -> String:
	# QUEST verifies the complete route through benefits.quest_context.
	if route.kind=="authorized" and route.id=="quests": return core().quests.guild.request(self)
	if not benefits().current(self): return "stale"
	if route.kind=="locked":
		return "members" if route.minimum==0 else "rank"
	if route.kind!="authorized": return "technical"
	if not benefits().current(self,route.id): return "stale"
	var orders: RefCounted = core().factions.membership.orders
	match route.id:
		"items","souls","sell":
			var browse: Dictionary = core().world.trade.guild(self)
			return browse.kind if browse.ok else "technical"
		"armor":
			picker = orders.offer(self)
			return "armor" if picker.ok else ("used" if picker.get("kind")=="used" else "technical")
		"house":
			var house: Dictionary = orders.house(self)
			return "house" if house.ok else (house.kind if house.get("kind") in ["used-house","no-house","other-town","stale"] else "technical")
	accepted = benefits().quote(self)
	return "service-confirm" if accepted.ok else "technical"

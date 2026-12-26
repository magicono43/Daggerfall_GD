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
	offer = {}
	prompt = ""
	operation = ""
	stage = ""
	if not id.is_empty() and shell()!=null: shell().windows.retire_layer(id,scope)

func begin(packet: Dictionary) -> bool:
	if opened() or shell()==null: return false
	claim = packet.duplicate(true)
	offer = core().factions.membership.visit(people(),claim)
	if not offer.ok:
		close()
		return false
	_show(offer.review.get("cause","menu"),packet.session,packet.sequence)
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
	var data := {"dungeon":true,"hide_hud":true,"kind":"guild","stage":stage,"responses":["ok","cancel"],"text":""}
	if stage=="menu":
		var member: bool = offer.terms.earned>=0
		var route := Services.label(claim.service.service)
		var action := "resign" if member else "join"
		data["member"] = member
		data["labels"] = [_text("leave" if member else "apply","Resign" if member else "Join Guild"),_text("talk","Talk"),_text("service."+route[0],route[1]),_text("exit","Exit")]
		data["responses"] = [action,"talk","service","cancel"]
		data["shortcut"] = route[2]
	else:
		data.text = _message(stage)
		if stage=="expelled":
			match offer.review.requirement:
				"standing": data.text += "\n"+_text("standing","Your reputation is too low.")
				"skills": data.text += "\n"+_text("skills","Your skills do not yet qualify you.")
				"prerequisite": data.text += "\n"+_text("prerequisite","You do not meet the other requirements for membership.")
		if stage=="confirm": data.responses = ["yes","no","cancel"]
	prompt = shell().show_prompt(data,_reply)
	if prompt.is_empty(): close()

func _reply(reply: Dictionary) -> Dictionary:
	if not opened() or reply.prompt!=prompt or shell()==null or shell().windows.top().get("id")!=prompt: return {"ok":false}
	prompt = ""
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
			if stage in ["promoted","demoted"]: next = "menu"
		"join","resign":
			operation = choice
			var q: Dictionary = offer.terms
			var fresh: Dictionary = core().factions.qualify(session,q.provider)
			if not core().factions.membership.same_terms(fresh,q) or not people().guild_current(core().factions.membership,claim): next = "stale"
			elif choice=="join" and not q.admission: next = q.reason
			elif choice=="resign" and not q.policy.rules.resign: next = "exception"
			else: next = "confirm"
		"yes":
			var result: Dictionary = core().factions.membership.confirm(people(),offer,operation)
			offer.result = result
			next = result.get("cause","stale")
		"talk","service": next = "unavailable"
	if next.is_empty(): close()
	else: _show(next,session,sequence)

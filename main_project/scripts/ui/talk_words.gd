extends RefCounted
const Text = preload("res://scripts/save/presentation.gd")
const Structured = preload("res://scripts/data/structured_text.gd")
const Tokens = preload("res://scripts/data/text_tokens.gd")
const Literal = preload("res://scripts/data/creation_career.gd")
const Compass := ["north","northeast","east","southeast","south","southwest","west","northwest"]

static func line(shell: RefCounted, key: String, fallback: String, values := {}) -> String:
	var p: RefCounted = shell.host.controller.providers
	return Text.text(p.definitions,p.presentation.locale,"talk."+key,fallback,values,"hud")

static func classic(shell: RefCounted, record: int, fallback: String) -> String:
	var p: RefCounted = shell.host.controller.providers
	var read := Structured.read(p.classic,record)
	if read.ok:
		for i in read.variants.size():
			var phrase := Literal.literal(Tokens.select_classic(read,i)).replace("\n"," ").strip_edges()
			if phrase!="" and not phrase.contains("%") and not phrase.contains("{"):
				fallback = phrase
				break
	return line(shell,"record."+str(record),fallback)

static func greeting(shell: RefCounted, decision: Dictionary, refused := false) -> String:
	if decision.get("authored","")!="": return decision.authored
	return classic(shell,decision.record,"You get no response." if refused else "Greetings.")

static func key(id: String) -> String:
	var escaped := id.replace("_","__").replace("/","_s").replace("#","_h")
	return escaped if escaped.length()<=112 else "id."+id.sha256_text()

static func label(shell: RefCounted, row: Dictionary) -> String:
	if row.has("authored"): return line(shell,key(row.authored)+".label",row.label)
	if row.kind in ["here","rumor","regional"]: return line(shell,row.id,row.label)
	return row.label

static func question(shell: RefCounted, row: Dictionary, tone: String, caption := "") -> String:
	var name := label(shell,row) if caption=="" else caption
	if row.id in ["here","news"]: return name
	var template := "Tell me about {subject:string:plain}." if row.category=="general" else "Where is {subject:string:plain}?"
	if tone=="polite": template = "Please tell me about {subject:string:plain}." if row.category=="general" else "Where might I find {subject:string:plain}?"
	elif tone=="blunt": template = "What about {subject:string:plain}?" if row.category=="general" else "Where's {subject:string:plain}?"
	return line(shell,"ask."+row.category+"."+tone,template,{"subject":name})

static func answer(shell: RefCounted, row: Dictionary, result: Dictionary) -> String:
	var a: Dictionary = result.answer
	var name := label(shell,row)
	match a.kind:
		"here": return line(shell,"location","You are in {where:string:plain} in {region:string:plain}.",{"where":a.where,"region":a.region})
		"inside": return line(shell,"inside","You have found {subject:string:plain}. You are in it.",{"subject":name})
		"nearby": return line(shell,"nearby","{subject:string:plain} is around here.",{"subject":name})
		"direction": return line(shell,"direction","Look to the {compass:string:plain}.",{"compass":line(shell,Compass[a.bearing],Compass[a.bearing])})
		"regional": return line(shell,"regional","Try {town:string:plain}.",{"town":a.name})
		"marked": return line(shell,"marked","I'll mark it on your map.")
		"local": return line(shell,"local","You can find {name:string:plain} in {town:string:plain}.",{"name":a.name,"town":a.town})
		"news": return line(shell,key(a.source)+".answer",a.text)
		"about": return line(shell,key(row.get("authored",row.id))+".answer",a.text)
		"affiliated": return line(shell,"affiliated","I belong to {organization:string:plain}.",{"organization":a.text})
		"quiet": return line(shell,"quiet","I haven't heard any news.")
		"limit": return line(shell,"limit","I've told you enough.")
		"unhelpful": return line(shell,"unhelpful","Why should I tell you?")
		"stale": return line(shell,"stale","I can no longer help you with that.")
	var group: int = shell.core.conversation.speaker.group
	var records := [7251,7266,7281,7250,7265,7280,7252,7267,7282,7253,7268,7283,7304,7269,7284]
	return classic(shell,records[group*3+result.band],"I don't know.")

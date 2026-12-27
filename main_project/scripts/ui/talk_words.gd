extends RefCounted
const Text = preload("res://scripts/save/presentation.gd")
const Structured = preload("res://scripts/data/structured_text.gd")
const Tokens = preload("res://scripts/data/text_tokens.gd")
const Macros = preload("res://scripts/data/message_macros.gd")
const Compass := ["north","northeast","east","southeast","south","southwest","west","northwest"]

static func line(shell: RefCounted, key: String, fallback: String, values := {}) -> String:
	var p: RefCounted = shell.host.controller.providers
	return Text.text(p.definitions,p.presentation.locale,"talk."+key,fallback,values,"hud")

## Compile mapped records once per conversation. Preserve authored ordinals
## and reject an unsupported variant as a unit. No gameplay stream here.
static func classic(npc: RefCounted, record: int, scope: Dictionary, values: Dictionary, fallback: Dictionary) -> Dictionary:
	var p: RefCounted = npc.shell().host.controller.providers
	if not npc.templates.has(record):
		var read := Structured.read(p.classic,record)
		var variants := []
		if read.ok:
			for v in read.variants:
				if not v.usable: continue
				var tokens := []
				for token in v.tokens:
					if token.kind!="text":
						tokens.clear()
						break
					var parsed := Macros.imported(token.text,Macros.TALK,{},true)
					if not parsed.ok:
						tokens.clear()
						break
					tokens.append_array(parsed.tokens)
				if not tokens.is_empty(): variants.append({"id":v.id,"tokens":tokens,"source":read.source})
		npc.templates[record] = variants
	var pool: Array = npc.templates[record]
	if pool.is_empty(): return fallback
	var seed := "%s/%s/%s/%s/%d"%[scope.actor,scope.conversation,scope.get("topic",""),scope.get("option",0),record]
	var selected: Dictionary = pool[posmod(seed.hash(),pool.size())]
	if not Macros.expand(selected.tokens,values).ok: return fallback
	return Structured.prepare(p.definitions,scope,"hud","talk.record."+str(record),selected.id,selected.tokens,values,selected.source)

static func phrase(npc: RefCounted, scope: Dictionary, id: String, source: String, values := {}, literal := false) -> Dictionary:
	var tokens: Array = [{"kind":"text","text":source}] if literal else Tokens.parse(source,values.keys().map(func(k):return k+":string:plain")).get("tokens",[])
	return Structured.prepare(npc.core().actors.definitions,scope,"hud","talk."+id,0,tokens,values,"talk."+id)

static func greeting(npc: RefCounted, decision: Dictionary, refused := false) -> Dictionary:
	var scope: Dictionary = npc.context()
	if decision.get("authored","")!="": return phrase(npc,scope,key(scope.actor)+".greeting",decision.authored,{},true)
	var fallback := phrase(npc,scope,"refusal" if refused else "greeting","You get no response." if refused else "Greetings.")
	return classic(npc,decision.record,scope,npc.facts,fallback)

static func display(shell: RefCounted, message: Dictionary, lang: String, subject := "") -> Dictionary:
	var p: RefCounted = shell.host.controller.providers
	var scope: Dictionary = message.scope
	if shell.core.gates.session!=scope.session or scope.has("conversation") and shell.core.player_actor!=scope.character: return {"ok":false}
	var values: Dictionary = message.values.duplicate()
	if values.has("subject") and subject!="": values.subject = subject
	if values.has("compass"):
		values.compass = Text.text(p.definitions,lang,"talk."+values.compass,values.compass,{},"hud")
	if message.has("address"):
		var address := display(shell,message.address,lang)
		if not address.ok: return address
		values.speaker = address.text
	if message.has("opening"):
		var opening := display(shell,message.opening,lang)
		if not opening.ok: return opening
		values.opening = opening.text
	var output := Structured.resolve(p.definitions,scope,message.merged({"values":values},true),lang,true,p.presentation)
	if message.has("classic") and output.kind=="source":
		return display(shell,message.classic,lang,subject)
	return output

static func key(id: String) -> String:
	var escaped := id.replace("_","__").replace("/","_s").replace("#","_h")
	return escaped if escaped.length()<=112 else "id."+id.sha256_text()

static func label(shell: RefCounted, row: Dictionary, lang: String) -> String:
	var id: String = key(row.authored)+".label" if row.has("authored") else row.id
	if not row.has("authored") and row.kind not in ["here","rumor","regional","work"]: return row.label
	var p: RefCounted = shell.host.controller.providers
	var message := Structured.prepare(p.definitions,{"label":row.id},"hud","talk."+id,0,[{"kind":"text","text":row.label}],{},row.id)
	return Structured.resolve(p.definitions,message.scope,message,lang,false).text

static func question(npc: RefCounted, row: Dictionary, tone: String, option: int) -> Dictionary:
	var scope: Dictionary = npc.context(row.id,tone,option)
	if row.id=="here": return phrase(npc,scope,"here",row.label,{},true)
	var index := ["polite","normal","blunt"].find(tone)
	var intro := classic(npc,(7215 if option==1 else 7218)+index,scope,npc.facts,phrase(npc,scope,"opening","Hello"))
	if intro.values.has("speaker") and npc.speaker.reaction.value<=0:
		intro.address = classic(npc,7221+index,scope,{},phrase(npc,scope,"stranger","Stranger"))
	var subject := {"subject":row.label}
	var news: bool = row.id=="news"
	var general: bool = row.category in ["general","work"]
	var template := "Tell me about {subject:string:plain}." if general else "Where is {subject:string:plain}?"
	var fallback := phrase(npc,scope,"news" if news else "ask."+row.category+"."+tone,row.label if news else template,{} if news else subject)
	var values: Dictionary = npc.facts.merged(subject)
	values.opening = "Hello"
	var mapped := classic(npc,(7231 if news else 7212 if general else 7225)+index,scope,values,{})
	if not mapped.is_empty():
		mapped.opening = intro
		fallback.classic = mapped
	return fallback

static func answer(npc: RefCounted, row: Dictionary, result: Dictionary, scope: Dictionary) -> Dictionary:
	var a: Dictionary = result.answer
	var subject := {"subject":row.label}
	var values: Dictionary = npc.facts.merged(subject)
	match a.kind:
		"referral":
			values.provider = a.provider
			values.location = a.location
			var lead := phrase(npc,scope,"work.referral","Ask {provider:string:plain} at {location:string:plain}.",{"provider":a.provider,"location":a.location})
			var mapped := classic(npc,8075+result.band,scope,values,{})
			if not mapped.is_empty() and mapped.values.has_all(["provider","location"]): lead.classic = mapped
			return lead
		"no_work": return classic(npc,8078,scope,values,phrase(npc,scope,"work.none","I don't know of any work."))
		"work_refused": return classic(npc,8075,scope,values,phrase(npc,scope,"work.refused","Find your own work."))
		"here": return phrase(npc,scope,"location","You are in {where:string:plain} in {region:string:plain}.",{"where":a.where,"region":a.region})
		"inside": return phrase(npc,scope,"inside","You have found {subject:string:plain}. You are in it.",subject)
		"nearby": return phrase(npc,scope,"nearby","{subject:string:plain} is around here.",subject)
		"direction","marked":
			var mark: bool = a.kind=="marked"
			if not mark: values.compass = Compass[a.bearing]
			var fallback := phrase(npc,scope,"marked","I'll mark it on your map.") if mark else phrase(npc,scope,"direction","Look to the {compass:string:plain}.",{"compass":values.compass})
			var mapped := classic(npc,7332 if mark else 7333,scope,values,{})
			if not mapped.is_empty(): fallback.classic = mapped
			return fallback
		"regional": return phrase(npc,scope,"regional","Try {town:string:plain}.",{"town":a.name})
		"local": return phrase(npc,scope,"local","You can find {name:string:plain} in {town:string:plain}.",{"name":a.name,"town":a.town})
		"news","about":
			if a.has("political"):
				var copy: Dictionary = npc.press.wording(npc.core().actors.definitions,a.political,false,npc.shell().host.controller.providers.presentation.locale)
				return phrase(npc,scope,copy.key,copy.text,copy.values)
			if a.has("retained"): return a.retained
			var id: String = a.source if a.kind=="news" else row.get("authored",row.id)
			return phrase(npc,scope,key(id)+".answer",a.text,{},true)
		"affiliated": return phrase(npc,scope,"affiliated","I belong to {organization:string:plain}.",{"organization":a.text})
		"quiet": return phrase(npc,scope,"quiet","I haven't heard any news.")
		"limit": return phrase(npc,scope,"limit","I've told you enough.")
		"unhelpful": return phrase(npc,scope,"unhelpful","Why should I tell you?")
		"stale": return phrase(npc,scope,"stale","I can no longer help you with that.")
	var records := [7251,7266,7281,7250,7265,7280,7252,7267,7282,7253,7268,7283,7304,7269,7284]
	return classic(npc,records[npc.speaker.group*3+result.band],scope,values,phrase(npc,scope,"unknown","I don't know."))

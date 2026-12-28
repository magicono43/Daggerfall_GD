extends RefCounted
## Compiled with the complete symbol table, never with live game state.
const Macros = preload("res://scripts/data/message_macros.gd")
const Tokens = preload("res://scripts/data/text_tokens.gd")
const BUTTONS := {"3":"Yes","4":"No","5":"OK","0":"Accept","1":"Reject","2":"Cancel"}

static func answers(words: PackedStringArray, command: String, tasks: Dictionary, native: bool) -> Dictionary:
	var policy := "locked"
	if native and words.size()%2==1 and words[-1] in ["defer","cancel"]:
		policy = words[-1]
		words = words.slice(0,words.size()-1)
	if words.size() not in [4,6,8]: return {}
	if command=="@quest:prompt" and (words.size()!=4 or words[0]!="yes" or words[2]!="no"): return {}
	var branches := {}
	for i in range(0,words.size(),2):
		var parts := words[i].split(":")
		var id := parts[0]
		var task := words[i+1]
		if parts.size()>2 or not Tokens.identifier(id) or id in ["cancel","defer","ok","activate"] or branches.has(id): return {}
		if not native and command=="@quest:promptmulti" and not BUTTONS.has(id): return {}
		var label: String = parts[1].replace("_"," ") if parts.size()==2 else BUTTONS.get(id,id.capitalize())
		if label.strip_edges()=="" or label.length()>64 or tasks.get(task,{}).get("mode")!="legacy" or tasks[task].has("interaction"): return {}
		branches[id] = {"label":label,"task":task}
	return {"branches":branches,"policy":policy}

static func key(quest: String, message: String, answer := "") -> String:
	var prefix := quest.replace("_","__").replace("/","_s").replace("#","_h")
	var result := prefix+"."+message+(".answer."+answer if answer!="" else "")
	return result if result.length()<=128 else "q."+result.sha256_text()

static func compile(model: Dictionary, native: bool) -> Dictionary:
	var result := {"issues":[],"warnings":[]}
	var clocks := {}
	for spec in model.resources.values():
		if spec.has("display"):
			for i in spec.display.size(): clocks[spec.display[i]] = i
	var symbols := ["player","first","speaker","town","region","time"]
	if native:
		symbols.append("date")
		for action in preload("res://scripts/input/binding_configuration.gd").inventory():
			symbols.append("key."+action)
	for role in model.resources:
		if model.resources[role].kind=="place": symbols.append("destination."+role)
		if model.resources[role].kind in ["place","person","item"]: symbols.append("resource."+role)
	var allowed := symbols.map(func(s):return s+":string:plain")
	model.templates = {}
	for id: String in model.messages:
		var span := "message:"+id
		var variants := {}
		var groups := [[]]
		for line: String in model.messages[id]:
			if line.strip_edges()=="<--->": groups.append([])
			else: groups.back().append(line)
		for n in groups.size():
			var parsed := _variant(groups[n],allowed,model.resources,native,clocks.get(id,-1))
			if not parsed.ok:
				var issue := {"span":span,"target":id+"/"+str(n),"reason":parsed.reason}
				if parsed.get("kind")=="empty_variant": result.warnings.append(issue)
				else: result.issues.append(issue)
				continue
			variants[str(n)] = parsed.tokens
		if variants.is_empty(): result.issues.append({"span":span,"target":id,"reason":"No usable variants"})
		model.templates[id] = variants
	for id in model.get("once",[]):
		if not model.messages.has(id): result.issues.append({"span":"once:"+id,"target":id,"reason":"Missing message"})
	for id in model.get("clues",{}):
		var role: String = model.clues[id].role
		var variants: Dictionary = model.templates.get(id,{})
		if variants.is_empty() or variants.values().any(func(tokens):return not Tokens.references(tokens).has("resource."+role)):
			result.issues.append({"span":"clue:"+id,"target":role,"reason":"Every clue variant must name its resource"})
	if model.has("exterior") and model.resources.get("StartOutside",{}).get("kind")!="variable":
		result.issues.append({"span":"exterior","target":"StartOutside","reason":"Expected the creation context variable"})
	if model.has("dialogue"):
		var row: Dictionary = model.dialogue
		if model.resources.get(row.person,{}).get("kind")!="person" or model.resources.get(row.when,{}).get("kind")!="variable" or not model.templates.has_all([row.info,row.rumor]):
			result.issues.append({"span":"dialogue","target":row.person,"reason":"Expected a person, availability variable and two valid messages"})
	for id in model.get("exterior",[]):
		if model.templates.get(id,{}).keys()!=["0","1"] or model.exterior.count(id)!=1:
			result.issues.append({"span":"exterior","target":id,"reason":"Expected interior and exterior variants"})
	for role in model.get("letters",{}):
		var b: Dictionary = model.resources.get(role,{}).get("bound",{})
		if b.get("source")!="grant" or b.get("use")!="read" or b.get("ending")!="reclaim" or not model.templates.has(model.letters[role]):
			result.issues.append({"span":"letter:"+role,"target":role,"reason":"Expected readable grant and letter text"})
	var earned := {}
	var choices := {}
	for task in model.tasks:
		for i in task.commands.size():
			var cmd: Dictionary = task.commands[i]
			if cmd.id not in ["@quest:prompt","@quest:promptmulti","@quest:notice","@quest:say","@quest:journal"]: continue
			var id := str(cmd.args[0].value)
			if cmd.id=="@quest:journal": earned[id] = true
			var span := "command:%s:%d"%[task.id,i]
			if model.policy.giver=="giverless" and not task.has("interaction"):
				for tokens in model.templates.get(id,{}).values():
					if Tokens.references(tokens).has("speaker"):
						result.issues.append({"span":span,"target":id,"reason":"No speaker for this operation"})
			if clocks.has(id) and clocks[id]<2:
				result.issues.append({"span":span,"target":id,"reason":"Running clock display requires a clock context"})
			if cmd.id in ["@quest:notice","@quest:journal"] and model.get("clues",{}).has(id):
				result.issues.append({"span":span,"target":id,"reason":"Clues require blocking presentation"})
			if cmd.id in ["@quest:prompt","@quest:promptmulti"]:
				var response: Dictionary = cmd.args[1].value
				if id in model.get("once",[]) or choices.get(id,response)!=response or model.get("clues",{}).get(id,{}).get("boundary")=="activate":
					result.issues.append({"span":span,"target":id,"reason":"Conflicting answer or display policy"})
				choices[id] = response
	for id in model.get("objectives",{}):
		if not earned.has(id): result.issues.append({"span":"objective:"+id,"target":id,"reason":"Objective requires a journal operation"})
	for id in model.get("map_links",{}):
		var link: Dictionary = model.map_links[id]
		var place: Dictionary = model.resources.get(link.role,{})
		var ceiling: String = place.get("site",{}).get("reveal","none")
		if not earned.has(id) or place.get("kind")!="place" or not place.has("site") or ceiling=="text" or (ceiling=="partial" and link.precision=="exact"):
			result.issues.append({"span":"map-link:"+id,"target":link.role,"reason":"Journal link requires a bound place and compatible precision"})
	return result

static func _variant(lines: Array, allowed: Array, resources: Dictionary, native: bool, clock: int) -> Dictionary:
	if "\n".join(lines).strip_edges()=="": return Macros.problem("empty_variant","")
	var tokens := []
	var page := false
	for i in lines.size():
		var text: String = lines[i]
		if text=="<page>":
			if not page: return Macros.problem("empty_page","")
			page = false
			tokens.append({"kind":"page_break"})
			continue
		var center := text.begins_with("<ce>")
		if center: text = text.substr(4)
		if clock>=0:
			text = text.replace("{due}","{due:string:plain}").replace("{remaining}","{remaining:string:plain}")
		var parsed: Dictionary
		if native:
			parsed = Tokens.parse(text,allowed+(["due:string:plain","remaining:string:plain"] if clock>=0 else []),false)
		else:
			parsed = Macros.imported(text,Macros.QUEST,resources)
		if not parsed.ok: return parsed
		tokens.append_array(parsed.tokens)
		page = page or not text.strip_edges().is_empty()
		if center: tokens.append({"kind":"justify_center"})
		elif i+1<lines.size() and lines[i+1]!="<page>": tokens.append({"kind":"line_break"})
	if not page: return Macros.problem("empty_page","")
	var refs := Tokens.references(tokens)
	if (clock==0 and not refs.has("due")) or (clock in [0,1] and not refs.has("remaining")):
		return Macros.problem("missing_input","clock details")
	return {"ok":true,"tokens":tokens}

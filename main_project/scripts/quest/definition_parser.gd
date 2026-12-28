extends RefCounted
## One parser per source. The candidate lends read-only indexes. Spans are
## separate from operands so native and imported behavior can be compared.
const Messages = preload("res://scripts/quest/message_templates.gd")
var _warnings := []
const Places = preload("res://scripts/quest/place_spec.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const Flags = preload("res://scripts/quest/dungeon_flags.gd")
static var _symbol := RegEx.create_from_string("^[a-zA-Z0-9_.]+$")
static var _duration := RegEx.create_from_string("^([0-9]+):([0-5][0-9])$")
var _commands: RefCounted
var _indexes: Dictionary
var _context: Dictionary
var _native := false
var _section := "header"
var _message := ""
var _task: Dictionary
var _symbols := {}
var _unused_variables := {}
var _tasks := {}
var _calls := []
var _issues := []
var _span: Dictionary
var _spans := {}
var _metadata := {"name":"","title":"","format":"dfu"}
var _model := {"messages":{},"resources":{},"tasks":[],"starts":["immediate","scheduled"],
	"policy":{"giver":"required","attachment":"loaded","once":false}}

static func number(token: String, minimum := 0) -> int:
	if token.is_empty() or not token.is_valid_int() or token[0] in ["-","+"]: return -1
	var digits := token.lstrip("0")
	if digits.length() > 10: return -1
	var n := digits.to_int()
	return n if n >= minimum and n <= 2147483647 else -1

func _error(kind: String, target: String, expected: String, detail := {}) -> void:
	var issue := _context.merged(_span)
	issue.merge({"code":kind,"target":target,"expected":expected,"reason":"%s · %s → %s" % [kind,target,expected]})
	issue.merge(detail)
	_issues.append(issue)

func parse(text: String, context: Dictionary, indexes: Dictionary, commands: RefCounted, inspection := false) -> Dictionary:
	_context = context
	_commands = commands
	_indexes = indexes
	var lines := text.trim_prefix(String.chr(0xfeff)).replace("\r\n","\n").replace("\r","\n").split("\n")
	var first_message := -1
	var end_messages := -1
	for i in lines.size():
		var raw := lines[i]
		var line := raw.strip_edges()
		if line.is_empty(): continue
		if line.begins_with("-"): continue
		if _section == "qrc" and line.to_lower() != "qbn:": continue
		_span = span(raw,line,i)
		var lower := line.to_lower()
		if lower == "qrc:" and _section == "header":
			_section = "qrc"
			first_message = i+1
		elif lower == "qbn:" and _section == "qrc":
			_section = "qbn"
			end_messages = i
		elif _section == "header":
			_header(line)
		else:
			_qbn(line)
			# Inspection-only stock can stop on the first unbound instruction.
			# No prefix is ever returned as a definition.
			if inspection and not _issues.is_empty() and _issues.back().has("command"):
				return _finish()
	if _span.is_empty(): _span = span("","",0)
	if _metadata.name.is_empty(): _error("missing","Quest:","quest name")
	if _section != "qbn": _error("missing",_section,"ordered QRC: and QBN: sections")
	if _calls.is_empty() and _issues.is_empty(): _error("empty","QBN:","task instructions")
	# QRC bodies dominate the shipped bytes. Defer decoding until QBN
	# admission, before binding. No accepted source skips either section.
	for i in range(first_message,end_messages):
		var raw := lines[i]
		var line := raw.strip_edges()
		if raw.is_empty(): _message = ""
		elif not line.begins_with("-"):
			_span = span(raw,line,i)
			_qrc(line,raw)
	for key: String in _model.messages:
		if _model.messages[key].is_empty():
			_span = _spans["message:"+key]
			_error("empty",key,"message body")
	for call: Dictionary in _calls:
		_span = call.span
		_bind(call)
	for task: Dictionary in _model.tasks:
		if task.has("until") and _symbols.get(task.until) not in ["variable","task","global"]:
			_span = _spans["task:"+task.id]
			_error("missing",task.until,"monitor target")
		var clicks := 0
		var operations := false
		for cmd: Dictionary in task.commands:
			if cmd.id in ["@quest:enter","@quest:exit","@quest:enter-type","@quest:exit-type"]:
				if task.mode!="event" or task.has("crossing") or task.has("interaction"):
					_error("malformed",task.id,"one crossing per event task")
				task.crossing = cmd.id
			if cmd.id in ["@quest:present","@quest:present-type"] and task.mode not in ["rising","continuous","event"]:
				_error("malformed",task.id,"presence predicate mode")
			if cmd.id=="@quest:reveal" and _resource(cmd.args[0].value,"place"):
				var place: Dictionary = _model.resources[cmd.args[0].value].get("site",{})
				if place.get("reveal","none")=="none" and _native: _error("missing",cmd.args[0].value,"reveal policy")
				if place.get("temporary",false) and "site" not in _model.get("cleanup",[]): _error("missing",task.id,"cleanup site")
			if cmd.id == "@quest:clicked": clicks += 1
			if cmd.role == "operation": operations = true
			elif operations and task.mode in ["continuous","rising","event"]:
				_span = _spans["task:"+task.id]
				_error("malformed",task.id,"native conditions before operations")
		if clicks>0 and task.has("crossing"): _error("malformed",task.id,"one event source")
		if clicks > 1 or (clicks == 1 and task.mode not in ["legacy","event","closing"]) or (clicks == 0 and task.has("interaction")):
			_span = _spans["task:"+task.id]
			_error("malformed",task.id,"one clicked condition per interaction")
		if clicks == 1 and not task.has("interaction"):
			task.interaction = {"role":"consume","action":"talk"}
		if task.mode == "deadline" and not _resource(task.id,"clock"):
			_span = _spans["task:"+task.id]
			_error("missing",task.id,"clock")
		if task.mode in ["rising","continuous","event"] and not task.commands.any(func(c: Dictionary): return c.role == "condition"):
			_span = _spans["task:"+task.id]
			_error("missing",task.id,"trigger condition")
	if _issues.is_empty(): _validate_bindings()
	if _issues.is_empty() and _native: _validate_actions()
	_validate_timing()
	if _issues.is_empty() and _model.has("rewards"): preload("res://scripts/quest/reward_spec.gd").validate(self)
	if _issues.is_empty():
		var checked := Messages.compile(_model,_native)
		for issue in checked.issues:
			_span = _spans.get(issue.span,_spans.header)
			_error("invalid_message",issue.target,issue.reason)
		for warning in checked.warnings:
			_warnings.append(_context.merged(_spans[warning.span]).merged(warning))
	return _finish()

func _finish() -> Dictionary:
	if not _metadata.name.is_empty() and not _context.get("mapping","").is_empty() and _metadata.name != _context.mapping:
		_span = _spans.header
		_error("mismatch",_metadata.name,_context.mapping)
	var warnings := _warnings
	if _issues.is_empty():
		for id: String in _unused_variables:
			var warning := _context.merged(_spans["resource:"+id])
			warning.merge({"code":"unused","target":id,"reason":"Unreferenced variable "+id})
			warnings.append(warning)
	var result := {"ok":_issues.is_empty(),"metadata":_metadata,"issues":_issues,"warnings":warnings}
	if result.ok: result.definition = {"id":_context.quest,"source":_context,"spans":_spans,"metadata":_metadata,"model":_model}
	return result

static func span(raw: String, line: String, index: int) -> Dictionary:
	var column := raw.find(line)+1
	return {"line":index+1,"column":column,"end_line":index+1,"end_column":column+line.length()}

func _header(line: String) -> void:
	var parts := line.split(":",true,1)
	var value := parts[1].strip_edges() if parts.size() == 2 else ""
	var field := parts[0].to_lower()
	if value.is_empty():
		_error("malformed",line,"header: value")
	elif field == "questformat" and _spans.is_empty():
		if value != "1": _error("unsupported",value,"QuestFormat: 1")
		_native = true
		_metadata.format = "native-1"
		_spans.format = _span
	elif field == "quest" and _metadata.name.is_empty() and _symbol.search(value) != null:
		_metadata.name = value
		_spans.header = _span
	elif field == "start" and not _spans.has("policy"):
		var words := value.split(" ",false)
		if words.size()!=3 or words[0] not in ["required","giverless"] or words[1] not in ["loaded","deferred","wait"] or words[2] not in ["once","repeat"]:
			_error("malformed",line,"Start: required|giverless loaded|deferred|wait once|repeat")
			return
		_model.policy = {"giver":words[0],"attachment":words[1],"once":words[2]=="once"}
		_spans.policy = _span
	elif field == "displayname" and _metadata.title.is_empty():
		_metadata.title = value
		_spans.title = _span
	else:
		_error("malformed",line,"unique Quest: and optional DisplayName:")

func _row(table: String, key: String) -> Dictionary:
	var data: Dictionary = _indexes.tables.get(table,{})
	if not data.get("index",{}).has(key): return {}
	return data.rows[int(data.index[key])].values

func _literal(raw: String, line: int) -> void:
	_model.messages[_message].append(raw)
	var span: Dictionary = _spans["message:"+_message]
	span.end_line = line
	span.end_column = raw.length()+1

func _qrc(line: String, raw: String) -> void:
	if line.is_empty():
		if not _message.is_empty(): _literal(raw,_span.line)
		return
	var parts := line.split(":",true,1)
	var name := parts[0]
	var row := _row("Quests-StaticMessages",name) if parts.size() == 2 else {}
	if not _message.is_empty() and row.is_empty() and (parts.size() == 1 or name != "Message"):
		_literal(raw,_span.line)
		return
	_message = ""
	if row.is_empty() or not row.has("id"):
		_error("missing",name,"Quests-StaticMessages key")
		return
	var token := parts[1].strip_edges()
	var fixed := token.begins_with("[") and token.ends_with("]")
	var id := number(token.substr(1,token.length()-2) if fixed else token)
	if id < 0 or (fixed and int(row.id) != id):
		_error("malformed",token,"message ID for "+name)
	elif _model.messages.has(str(id)):
		_error("duplicate",token,"unique message ID")
	else:
		_message = str(id)
		_model.messages[_message] = []
		_spans["message:"+_message] = _span

func _resource(id: String, kind: String) -> bool:
	return _model.resources.get(id,{}).get("kind") == kind

func _new_task(id: String, mode: String) -> void:
	if mode != "monitor" and id != "$entry" and _symbol.search(id) == null:
		_error("malformed",id,"task symbol")
	elif _symbols.has(id) and _symbols[id] not in ["clock","every"]:
		_error("duplicate",id,"unique task")
	else:
		if _resource(id,"every") and mode!="recurring": _error("wrong_kind",id,"recurring task")
		if _resource(id,"clock"):
			if _native and mode != "deadline": _error("wrong_kind",id,"deadline task")
			mode = "deadline"
		_symbols[id] = "task"
		_task = {"id":id,"mode":mode,"commands":[]}
		_tasks[id] = _task
		_model.tasks.append(_task)
		_spans["task:"+id] = _span

func _qbn(line: String) -> void:
	var words := line.replace("\t"," ").split(" ",false)
	if words.is_empty(): return
	var key := words[0].to_lower()
	if _native and key=="dialogue":
		if words.size()!=5 or _model.has("dialogue"):
			_error("malformed",line,"dialogue person availability-variable information rumor")
			return
		_model.dialogue = {"person":words[1],"when":words[2],"info":words[3],"rumor":words[4]}
		_spans.dialogue = _span
		return
	if _native and key=="exterior":
		if _model.has("exterior") or words.size()<2:
			_error("malformed",line,"one exterior message list")
			return
		_model.exterior = Array(words.slice(1))
		_spans.exterior = _span
		return
	if _native and key=="letter":
		if not _model.has("letters"): _model.letters = {}
		if words.size()!=3 or _model.letters.has(words[1]):
			_error("malformed",line,"letter item message")
			return
		_model.letters[words[1]] = words[2]
		_spans["letter:"+words[1]] = _span
		return
	if _native and key=="reward-v1":
		if not _model.has("rewards"): _model.rewards = {}
		var branch := words[1] if words.size()>1 else ""
		var rows: Dictionary = _model.rewards.get(branch,{})
		var entry := preload("res://scripts/quest/reward_spec.gd").parse(words,rows)
		if entry.is_empty():
			_error("malformed",line,"unique ordered reward-v1 entry")
			return
		rows[entry.id] = entry
		_model.rewards[branch] = rows
		_spans["reward:"+branch+":"+entry.id] = _span
		return
	# Journal metadata is applied only at the first committed journal operation.
	if _native and key in ["objective","map-link"]:
		if words.size() not in [3,4] or number(words[1])<0 or str(number(words[1]))!=words[1] or _symbol.search(words[2])==null or _spans.has(key+":"+words[1]):
			_error("malformed",line,"unique journal message and symbol")
			return
		var msg := words[1]
		if key=="objective" and (words.size()==3 or words[3]=="remove"):
			if not _model.has("objectives"): _model.objectives = {}
			_model.objectives[msg] = {"slot":words[2],"remove":words.size()==4}
		elif key=="map-link" and words.size()==4 and words[3] in ["partial","exact"]:
			if not _model.has("map_links"): _model.map_links = {}
			_model.map_links[msg] = {"role":words[2],"precision":words[3]}
		else: _error("malformed",line,"objective message slot [remove] or map-link message place partial|exact")
		_spans[key+":"+msg] = _span
		return
	if _native and key in ["clue","once"]:
		if words.size()<2 or number(words[1])<0 or _spans.has(key+":"+words[1]):
			_error("malformed",line,"unique message policy")
			return
		var msg := words[1]
		if key=="clue" and words.size() in [3,4] and (words.size()==3 or words[3] in ["show","ack","activate"]):
			if not _model.has("clues"): _model.clues = {}
			_model.clues[msg] = {"role":words[2],"boundary":words[3] if words.size()==4 else "show"}
		elif key=="once" and words.size()==2:
			if not _model.has("once"): _model.once = []
			_model.once.append(msg)
		else:
			_error("malformed",line,"clue message role [show|ack|activate] or once message")
		_spans[key+":"+msg] = _span
		return
	if _native and key=="cleanup":
		if not _model.has("cleanup"): _model.cleanup = []
		if words.size()!=2 or words[1] not in ["item","site","members","topic"] or words[1] in _model.cleanup:
			_error("malformed",line,"unique cleanup item|site|members|topic")
			return
		_model.cleanup.append(words[1])
		_spans["cleanup:"+words[1]] = _span
		return
	if _native and key=="ending":
		if words.size() not in [3,4] or words[1] not in ["success","failure","abandoned"] or number(words[2])<0 or _spans.has("ending:"+words[1]):
			_error("malformed",line,"ending status message [closing-task]")
			return
		if not _model.has("endings"): _model.endings = {}
		_model.endings[words[1]] = {"message":str(number(words[2])),"task":words[3] if words.size()==4 else ""}
		_spans["ending:"+words[1]] = _span
		return
	if _native and key in ["story","use","every"]:
		_declare(key,words)
		return
	if key in ["variable","clock","item","person","place","foe"]:
		_declare(key,words)
		return
	if not _native and words.size()==3 and key=="until" and words[2]=="performed:":
		_new_task("$monitor."+str(_model.tasks.size()),"monitor")
		_task.until = words[1]
		return
	if not _native and words.size() == 2 and words[1] == "task:":
		_new_task(words[0],"legacy")
		return
	if _native and key == "task":
		var interaction := words.size()==5 and words[2] in ["event","legacy","closing"] and words[3] in ["observe","consume"] and words[4] in ["talk","grab"]
		if (words.size() != 3 and not interaction) or words[2] not in ["legacy","rising","event","continuous","deadline","entry","closing","recurring"] or (words[2] == "entry") != (words[1] == "$entry"):
			_error("malformed",line,"task symbol trigger-mode")
		else:
			_new_task(words[1],words[2])
			if interaction and not _task.is_empty(): _task.interaction = {"role":words[3],"action":words[4]}
		return
	if not _native and words.size() == 2 and not _row("Quests-GlobalVars",words[0]).is_empty():
		var index := int(_row("Quests-GlobalVars",words[0]).get("id",-1))
		_declare("global",PackedStringArray(["global",words[1],Flags.key(index)]))
		return
	if _native and key == "global":
		_declare("global",words)
		return
	# DFU WhenPcEntersExits consumes a Quests-Places exterior class,
	# never a symbol or location name. Only import a standalone trigger.
	if not _native and words.size()==4 and words[0]=="when" and words[1]=="pc" and words[2] in ["enters","exits"]:
		var row := _row("Quests-Places",words[3])
		if row.get("p1")!=2 or row.get("p2",-1)<0 or row.p2>13 or _task.get("mode")!="legacy" or (not _calls.is_empty() and is_same(_calls.back().task,_task)):
			_error("unsupported",line,"leading typed exterior trigger",{"command":"when pc"})
			return
		_task.mode = "event"
		var id := "@quest:enter-type" if words[2]=="enters" else "@quest:exit-type"
		_calls.append({"task":_task,"span":_span,"declaration":_commands.declarations[id],"args":PackedStringArray(["exterior",str(int(row.p2))]),"optional":false})
		return
	var found: Dictionary = _commands.resolve(words,_native,_context.provider.provider)
	if not found.ok:
		_error(found.kind,line,found.expected,{"command":found.get("command",words[0]),"command_provider":str(found.get("command",words[0])).get_slice(":",0),"candidates":found.get("candidates",[])})
		return
	if _task.is_empty():
		if _native:
			_error("missing",line,"explicit task")
			return
		_new_task("$entry","entry")
	_calls.append({"task":_task,"span":_span,"declaration":found.declaration,"args":found.args,"optional":found.optional})

func _declare(kind: String, words: PackedStringArray) -> void:
	if words.size() < 2 or _symbol.search(words[1]) == null:
		_error("malformed"," ".join(words),kind+" symbol")
		return
	var id := words[1]
	if _symbols.has(id) and not (kind == "clock" and _symbols[id] == "task" and not _model.resources.has(id)):
		_error("duplicate",id,"unique symbol")
		return
	var value := {"kind":kind}
	var selector := words[2] if words.size() >= 3 else ""
	if _native and selector=="bound" and kind in ["person","item","foe"]:
		var parsed := JSON.new()
		if parsed.parse(" ".join(words.slice(3)))!=OK or not parsed.data is Dictionary:
			_error("malformed",id,"bound resource JSON")
			return
		value.bound = parsed.data
		_symbols[id] = kind
		_model.resources[id] = value
		_spans["resource:"+id] = _span
		return
	match kind:
		"variable":
			_unused_variables[id] = true
			if words.size() != 2: _error("malformed"," ".join(words),"variable symbol")
		"clock":
			_clock(value,words)
		"every":
			var mode := words[3] if words.size()>3 else "latest"
			if number(selector,1)<1 or mode not in ["latest","skip","replay"] or (mode=="replay" and (words.size()!=5 or number(words[4],1)<1)) or (mode!="replay" and words.size() not in [3,4]):
				_error("malformed",id,"every symbol minutes [latest|skip|replay limit]")
				return
			value.period = number(selector)*60000
			value.policy = mode
			value.limit = number(words[4]) if mode=="replay" else 0
		"story","use":
			var package: String = _context.get("namespace",_context.get("identity",{}).get("package",""))
			var target := selector.get_slice(":",0)
			if selector.count(":")!=1 or not Paths.valid_id(target) or not Paths.valid_id(selector.get_slice(":",1)):
				_error("malformed",selector,"package:key")
				return
			value.kind = "global"
			value.story = selector
			if kind=="story":
				if target!=package or words.size()!=7 or words[3]!="bool" or words[4] not in ["true","false"]:
					_error("denied",selector,"owned story symbol package:key bool initial readers writers")
					return
				value.initial = words[4]=="true"
				value.readers = Array(words[5].split(","))
				value.writers = Array(words[6].split(","))
				for p in value.readers+value.writers:
					if not Paths.valid_id(p): _error("malformed",p,"package")
				if package not in value.readers or not value.writers.all(func(p): return p in value.readers): _error("denied",selector,"readable writers and owner")
				value.access = "write" if package in value.writers else "read"
			else:
				if words.size()!=4 or words[3] not in ["read","write"]:
					_error("malformed",selector,"use symbol package:key read|write")
					return
				value.access = words[3]
			kind = "global"
		"global":
			var index := number(selector.trim_prefix("packs/classic#global-"))
			if words.size() != 3 or selector.is_empty() or Flags.key(index) != selector:
				_error("missing",selector,"classic dungeon flag")
			value.flag = selector
			value.access = "read"
		"item":
			if words.size() == 4 and selector == "exact":
				if not _indexes.items.has(words[3]): _error("missing",words[3],"item definition")
				value.exact = words[3]
			elif words.size() == 3 and selector == "gold":
				value.currency = "gold"
			else:
				_error("unsupported"," ".join(words),"Item symbol exact ID or gold")
		"person" when _native and words.size()==3 and selector=="giver":
			value.selector = "giver"
		"place" when _native and selector=="site":
			var parsed := JSON.new()
			if parsed.parse(" ".join(words.slice(3)))!=OK or not parsed.data is Dictionary:
				_error("malformed",id,"place JSON")
				return
			value.site = parsed.data
			var reason := Places.validate(value.site)
			if not reason.is_empty(): _error("malformed",id,reason)
		"place","person","foe":
			var table: String = {"place":"Quests-Places","person":"Quests-Factions","foe":"Quests-Foes"}[kind]
			var allowed: Array = {"place":["remote","local"],"person":["group"],"foe":["is"]}[kind]
			var gender := kind == "person" and words.size() == 5 and words[4] in ["male","female"]
			if (words.size() != 4 and not gender) or selector not in allowed:
				_error("malformed"," ".join(words),kind+" symbol "+"/".join(allowed)+" table-key")
			else:
				var row := _row(table,words[3])
				if row.is_empty(): _error("missing",words[3],table)
				elif not _selector(kind,row): _error("wrong_kind",words[3],table+" "+kind+" selector")
				value.selector = selector
				value.table = table
				value.key = words[3]
				value.parameters = row
				if kind=="place" and _issues.is_empty(): value.site = Places.imported(value)
				if gender: value.gender = words[4]
	if not _symbols.has(id): _symbols[id] = kind
	elif kind == "clock":
		var task: Dictionary = _tasks[id]
		if _native and task.mode != "deadline": _error("wrong_kind",id,"deadline task")
		task.mode = "deadline"
	_model.resources[id] = value
	_spans["resource:"+id] = _span

## Only occupation groups and non-permanent site classes are imported.
## Candidate counts, marker suitability and actor binding are generation work.
static func _selector(kind: String, row: Dictionary) -> bool:
	if kind == "foe": return row.has("id") and row.id >= 0 and row.id <= 2147483647
	if not row.has_all(["p1","p2","p3"]): return false
	if kind == "person": return row.p1 == 0 and row.p2 >= 0 and row.p2 <= 21 and row.p3 == 0
	match int(row.p1):
		0:
			if row.p2 == -1: return row.p3 >= 0 and row.p3 <= 2
			return row.p2 >= 0 and row.p2 <= 23 and row.p3 == 0
		1: return row.p2 >= -1 and row.p2 <= 18 and row.p3 == 0
		2: return row.p2 >= -1 and row.p2 <= 13 and row.p3 == 0
	return false

func _predicate(words: PackedStringArray, detail: Dictionary) -> Array:
	var result := []
	var join := "when"
	var i := 0
	while i < words.size():
		if i > 0:
			join = words[i]
			if join not in ["and","or"]: break
			i += 1
		var negate := i < words.size() and words[i] == "not"
		if negate: i += 1
		if i == words.size() or words[i] in ["not","and","or"]: break
		if _symbols.get(words[i]) not in ["task","variable","global"]:
			_error("wrong_kind" if _symbols.has(words[i]) else "missing",words[i],"task, variable or flag",detail)
		_unused_variables.erase(words[i])
		result.append({"join":join,"not":negate,"symbol":words[i]})
		i += 1
		if i == words.size(): return result
	_error("malformed"," ".join(words),"symbol ([and|or] [not] symbol)*",detail)
	return []

func _bind(call: Dictionary) -> void:
	var decl: Dictionary = call.declaration
	var detail := {"command":decl.id,"command_provider":decl.provider,"compatibility":decl.version}
	var args := []
	for i in decl.types.size():
		var kind: String = decl.types[i]
		var token: String = call.args[i] if i < call.args.size() else ""
		var value: Variant = token
		var valid := true
		match kind:
			"sky": valid = preload("res://scripts/data/travel_policy.gd").identifier(token)
			"caster": valid = token in ["player-learned","player-item"]
			"filter": valid = token in ["spell","effects"]
			"identifiers":
				value = Array(token.split(","))
				var seen := {}
				for id in value:
					if not preload("res://scripts/mod/package_library.gd").valid_id(id) or seen.has(id): valid = false
					seen[id] = true
				if args[1].value=="spell" and value.size()!=1: valid = false
			"markers": valid = token in ["general","general-reverse"]
			"exception": valid = token=="waive-spell-cost"
			"bundle": valid = _native and _model.get("rewards",{}).has(token)
			"answers":
				value = Messages.answers(call.args.slice(1),decl.id,_tasks,_native)
				valid = not value.is_empty()
				if not valid: token = " ".join(call.args)
			"predicate": value = _predicate(call.args,detail)
			"place-kind": valid = token in ["settlement","exterior","dungeon","building"]
			"place-type":
				value = number(token)
				valid = i==1 and value>=0 and value<={"settlement":31,"exterior":31,"building":255,"dungeon":254}.get(call.args[0],-1)
			"area": valid = _native and _indexes.get("areas",{}).has(token)
			"condition-kind": valid = token in preload("res://scripts/fact/regional_policy.gd").KINDS
			"phase": valid = token=="inactive" or token in preload("res://scripts/fact/regional_policy.gd").phases(args[1].value)
			"subject":
				if token=="none": value = ""
				valid = preload("res://scripts/fact/regional_policy.gd").valid_filter(_indexes.get("areas",{}),args[0].value,args[1].value,args[2].value,value)
			"participant":
				valid = _native and _indexes.get("participants",{}).has(token)
			"power":
				value = number(token,1)
				valid = value>=1 and value<=100
			"political-event": valid = token in ["succession","declaration","victory"]
			"minimum":
				valid = token.is_valid_int() and token==str(int(token)) and int(token)>=-2147483648 and int(token)<=2147483647
				value = int(token) if valid else 0
			"quantity":
				value = number(token,1)
				valid = value > 0
			"message":
				value = number(token)
				if value < 0 and not _native: value = int(_row("Quests-StaticMessages",token).get("id",-1))
				valid = _model.messages.has(str(value))
			"quest":
				value = token if _native else _indexes.names.get(token,"")
				valid = _indexes.quests.has(value)
			"status": valid = token in ["success","failure","abandoned"]
			"policy": valid = token in ["continue","cancel"]
			"minute":
				value = number(token)
				valid = value>=0 and value<1440
			"flag": valid = _resource(token,"global") and _model.resources[token].access=="write"
			"branch":
				valid = _symbols.get(token)=="variable"
				_unused_variables.erase(token)
			"symbol":
				valid = (_symbols.get(token)=="task" and not _model.resources.has(token) and _tasks[token].mode!="closing") or _resource(token,"variable")
				_unused_variables.erase(token)
			"task": valid = _symbols.get(token) == "task"
			"exact": valid = _indexes.items.has(token)
			"category": valid = _indexes.categories.has(token)
			_: valid = _resource(token,kind)
		if not valid:
			var code := "malformed" if kind == "quantity" else "wrong_kind" if _symbols.has(token) else "missing"
			_error(code,token,kind,detail.merged({"argument":i+1}))
		args.append({"type":kind,"value":value})
	var calls: Array = call.task.commands
	_spans["command:%s:%d" % [call.task.id,calls.size()]] = _span
	calls.append({"id":decl.id,"provider":decl.provider,"version":decl.version,"role":decl.role,"optional":call.optional,"args":args})

func _clock(value: Dictionary, words: PackedStringArray) -> void:
	var form := words[2] if words.size()>2 else ""
	var n := 3
	var duration := _duration.search(form)
	if duration!=null and number(duration.get_string(1))>=0:
		value.duration_ms = (number(duration.get_string(1))*60+number(duration.get_string(2)))*60000
		if value.duration_ms<=0: _error("malformed",form,"positive duration")
	elif _native and form=="random" and words.size()>=5:
		n = 5
		value.low = number(words[3],1)
		value.high = number(words[4],1)
		if value.low<1 or value.high<value.low: _error("malformed",form,"positive ordered minutes")
	elif _native and ((form=="site" and words.size()>=9) or (form=="route" and words.size()>=12)):
		var start := 4 if form=="site" else 7
		if form=="site":
			value.destination = words[3]
		else:
			var coords := []
			for i in range(3,7):
				var x := number(words[i])
				if x<0 or x>1000000: _error("malformed",words[i],"map coordinate")
				coords.append(x)
			if coords.slice(0,2)==coords.slice(2): _error("malformed",form,"distinct endpoints")
			value.route = coords
		n = start+5
		value.host = "packs/ph#exterior"
		if words.size()>n and words[n].begins_with("host="):
			value.host = words[n].trim_prefix("host=")
			if value.host.is_empty(): _error("missing",form,"travel policy host")
			n += 1
		value.multiplier = number(words[start],1)
		value.minimum = number(words[start+1],1)*60000
		var mode := words[start+4]
		value.options = {"cautious":words[start+2]=="cautious","inn":words[start+3]=="inn","horse":mode=="horse","cart":mode=="cart","ship":mode=="ship"}
		if value.minimum<=0 or value.multiplier<=0 or words[start+2] not in ["cautious","reckless"] or words[start+3] not in ["inn","camp"] or mode not in ["horse","cart","foot","ship"]:
			_error("malformed",form,"positive multiplier, minimum minutes and route profile")
	else:
		_error("malformed",form,"Clock symbol HH:MM or native random / route / site")
		return
	if words.size()==n: return
	if not _native or words[n] not in ["activation","command"] or words.size() not in [n+1,n+4]:
		_error("malformed",form,"activation|command [running-message paused-message expired-message]")
		return
	value.activation = words[n]=="activation"
	if words.size()==n+4: value.display = Array(words.slice(n+1))

func _validate_bindings() -> void:
	var grouped := {}
	var grants := {}
	var claimed := {}
	var replacing := false
	for key: String in _model.resources:
		var v: Dictionary = _model.resources[key]
		if not v.has("bound"): continue
		_span = _spans["resource:"+key]
		var b: Dictionary = v.bound
		var reason := preload("res://scripts/quest/resource_spec.gd").validate(v.kind,b,_indexes)
		if not reason.is_empty():
			_error("malformed",key,reason)
			continue
		if b.has("foe"):
			var foe: Dictionary = _model.resources.get(b.foe,{})
			if foe.get("kind")!="foe" or not foe.has("bound"): _error("wrong_kind",key,"bound corpse foe "+b.foe)
		if b.has("injured"): _unused_variables.erase(b.injured)
		if b.has("injured") and _model.resources.get(b.injured,{}).get("kind")!="variable":
			_error("wrong_kind",key,"injury variable "+b.injured)
		if b.has("objective"):
			var o: Dictionary = b.objective
			if key not in o.members: _error("missing",key,"objective must include its declaring foe")
			for member in o.members:
				if not member is String or grouped.has(member) or _model.resources.get(member,{}).get("kind")!="foe" or not _model.resources[member].has("bound"):
					_error("wrong_kind",key,"distinct bound foe "+str(member))
					continue
				grouped[member] = key
				var injured: Variant = _model.resources[member].bound.get("injured","")
				if injured is String and not injured.is_empty() and injured in [o.killed,o.alternative,o.get("after")]:
					_error("malformed",key,"first injury must be distinct from this objective")
			for field in ["killed","alternative","after"]:
				if o.has(field) and o[field] is String: _unused_variables.erase(o[field])
				if o.has(field) and (not o[field] is String or _model.resources.get(o[field],{}).get("kind")!="variable"):
					_error("wrong_kind",key,field+" variable")
			if o.killed==o.alternative or o.get("after") in [o.killed,o.alternative]: _error("malformed",key,"distinct milestone and reactions")
		if b.has("successor"):
			if replacing or _model.get("cleanup",[]).find("members")!=0 or _model.resources.values().any(func(v):return v.get("bound",{}).get("source") in ["existing","marker"]):
				_error("malformed",key,"one successor with cleanup members and no simultaneous item acquisition")
			replacing = true
		if b.has("place"):
			if _model.get("cleanup",[]).find("members")!=0:
				_error("missing",key,"cleanup members before other dispositions")
			var link: Dictionary = _model.resources.get(b.place,{}).get("site",{}).get("links",{}).get(b.member,{})
			var address: Array = [b.place,b.member]
			if link.get("role")!=v.kind or claimed.has(address):
				_error("wrong_kind",key,"distinct "+v.kind+" link "+b.place+"/"+b.member)
			elif link.slots.any(func(slot): return slot.get("replace",false)!=b.has("original")):
				_error("malformed",key,"replacement disposition")
			claimed[address] = true
		if b.has("profile") and "item" not in _model.get("cleanup",[]):
			_error("missing",key,"cleanup item")
	for task: Dictionary in _model.tasks:
		var clicked := ""
		var operated := false
		for n in task.commands.size():
			var cmd: Dictionary = task.commands[n]
			_span = _spans["command:%s:%d"%[task.id,n]]
			if cmd.id=="@quest:clicked": clicked = cmd.args[0].value
			if cmd.id in ["@quest:power","@quest:political","@quest:regional","@quest:transition"] and task.mode not in ["event","rising","continuous"]:
				_error("unsupported",cmd.id,"leading political condition")
			if cmd.id in ["@quest:standing","@quest:reaction"]:
				if _model.policy.giver!="required" or task.mode not in ["event","rising","continuous"]: _error("unsupported",cmd.id,"required issuer and leading condition")
				if cmd.id=="@quest:reaction" and (task.mode!="event" or _model.resources.get(clicked,{}).get("selector")!="giver"):
					_error("unsupported",cmd.id,"preceding click on giver")
			if cmd.id in ["@quest:used","@quest:recovered","@quest:dropped"]:
				var role: String = cmd.args[0].value
				var binding: Dictionary = _model.resources[role].get("bound",{})
				if task.mode!="event" or task.has("interaction") or task.has("crossing") or task.has("item_event") or not binding.has("profile"):
					_error("malformed",role,"one linked item event")
				if cmd.id=="@quest:dropped" and not binding.has("drop"): _error("missing",role,"drop permission")
				if cmd.id=="@quest:used" and binding.get("use")=="block": _error("missing",role,"use permission")
				task.item_event = {"action":cmd.id,"role":role}
			if cmd.id=="@quest:move-person":
				var person: Dictionary = _model.resources[cmd.args[0].value].get("bound",{})
				if not person.has("name") or not person.get("place") is String or not person.get("member") is String or cmd.args[1].value>_model.resources.get(person.get("place",""),{}).get("site",{}).get("links",{}).get(person.get("member",""),{}).get("slots",[]).size():
					_error("malformed",task.id,"generated person and declared slot")
			if cmd.id in ["@quest:permanent","@quest:forfeit"]:
				var target: Dictionary = _model.resources[cmd.args[0].value].get("bound",{})
				if not target.has("profile") or (cmd.id=="@quest:forfeit" and (not target.has("loss") or task.mode=="closing")):
					_error("malformed",task.id,"linked item and explicit loss policy on forfeit")
			if cmd.id in ["@quest:deliver","@quest:carrying","@quest:give"]:
				var item: String = cmd.args[0].value
				var b: Dictionary = _model.resources[item].get("bound",{})
				if cmd.id=="@quest:give" and b.has("foe"):
					if grants.has(item): _error("malformed",item,"one later grant per identity")
					grants[item] = true
				if cmd.id=="@quest:deliver":
					if operated or task.mode!="event" or clicked!=cmd.args[1].value or task.get("interaction",{}).get("role")!="consume" or b.is_empty():
						_error("malformed",item,"first operation of a consuming event for the clicked recipient")
					task.delivery = item
				elif cmd.id=="@quest:carrying" and b.is_empty(): _error("missing",item,"bound objective")
				elif cmd.id=="@quest:give" and not b.is_empty() and b.get("source")!="grant": _error("wrong_kind",item,"grant source")
			if cmd.role=="operation": operated = true
		if not clicked.is_empty() and task.has("interaction"): task.interaction.person = clicked

	for key: String in _model.resources:
		var bound: Dictionary = _model.resources[key].get("bound",{})
		if bound.get("source")=="grant" and bound.has("foe") and not grants.has(key):
			_span = _spans["resource:"+key]
			_error("missing",key,"later corpse action requires a give operation")
		if _model.resources[key].get("bound",{}).get("use")=="intercept" and not _model.tasks.any(func(t):return t.get("item_event")=={"action":"@quest:used","role":key}):
			_span = _spans["resource:"+key]
			_error("missing",key,"use event handler")

# Transport is a one-shot positive answer. No variable write, clear,
# alternate answer or implicit legacy condition can arm the same operation.
func _validate_actions() -> void:
	var routes := {}
	var assignments := {}
	for task in _model.tasks:
		for i in task.commands.size():
			var cmd: Dictionary = task.commands[i]
			var args: Array = cmd.args
			_span = _spans["command:%s:%d"%[task.id,i]]
			var detail := {"command":cmd.id,"command_provider":cmd.provider,"compatibility":cmd.version}
			if cmd.id in ["@quest:weather","@quest:cast","@quest:transport"]: _model.actions = true
			match cmd.id:
				"@quest:if-away":
					var next: String = args[1].value
					if not _model.resources.get(args[0].value,{}).has("site") or not _model.tasks.any(func(t):return t.id==next and t.mode=="legacy" and not t.has("interaction")):
						_error("malformed",next,"bound place and local branch task",detail)
					assignments[next] = true
				"@quest:set","@quest:clear": assignments[args[0].value] = true
				"@quest:prompt","@quest:promptmulti":
					for choice in args[1].value.branches:
						var target: String = args[1].value.branches[choice].task
						if not routes.has(target): routes[target] = []
						routes[target].append(cmd.id=="@quest:prompt" and choice=="yes" and args[1].value.policy=="locked")
				"@quest:cast":
					if task.mode!="event" or task.has("cast_event"):
						_error("unsupported",task.id,"one cast event per event task",detail)
					task.cast_event = {"source":args[0].value,"filter":args[1].value,"ids":args[2].value}
					if not _commands.event_source(task): _error("malformed",task.id,"one event source",detail)
				"@quest:weather","@quest:transport":
					var place: Dictionary = _model.resources[args[0].value].get("site",{})
					if place.get("kind") not in ["settlement","exterior"]:
						_error("wrong_kind",task.id,"outdoor settlement or exterior",detail)
					elif cmd.id=="@quest:weather":
						if not _indexes.get("weather",preload("res://scripts/data/travel_policy.gd").PROFILES).has(args[1].value):
							_error("missing",args[1].value,"published weather profile",detail)
						if task.mode not in ["event","rising","continuous"]:
							_error("unsupported",task.id,"leading weather condition",detail)
					else:
						if place.kind!="settlement" or place.has("layout"): _error("unsupported",task.id,"general settlement landing",detail)
						var clock: Dictionary = _model.resources[args[1].value]
						for target in [args[4].value,args[5].value]:
							if _tasks[target].mode!="legacy" or _tasks[target].has("interaction") or target==task.id or _tasks[target].commands.is_empty() or _tasks[target].commands.any(func(c):return c.role=="condition"):
								_error("unsupported",target,"separate legacy result task",detail)
							assignments[target] = true
						if cmd.optional or task.mode!="legacy" or task.commands.size()!=1 or task.has("interaction") or args[4].value==args[5].value:
							_error("unsupported",task.id,"single required transfer with distinct result tasks",detail)
						if not clock.get("activation",false) or clock.get("destination")!=args[0].value or place.get("reveal")!="exact" or place.tiers.any(func(t): return t.scope not in ["wide","remote","cross"] or not t.has("sites")):
							_error("unsupported",task.id,"explicit nonlocal sites, exact disclosure and activated site clock",detail)
						task.transport = true
						_model.transport = true
	for task in _model.tasks:
		if (_model.has("transport") or _model.has("exterior")) and task.mode=="legacy" and not task.commands.any(func(c):return c.role=="condition"):
			task.assigned_only = true
		if task.mode=="event" and not _commands.event_source(task):
			_span = _spans["task:"+task.id]
			var first: Dictionary = task.commands[0]
			_error("malformed",task.id,"one event source",{"command":first.id,"command_provider":first.provider,"compatibility":first.version})
		if task.has("transport") and (routes.get(task.id)!=[true] or assignments.has(task.id)):
			_span = _spans["command:"+task.id+":0"]
			_error("unsupported",task.id,"one locked Yes branch only",{"command":"@quest:transport","command_provider":"@quest","compatibility":1})

func _validate_timing() -> void:
	for id: String in _model.resources:
		var v: Dictionary = _model.resources[id]
		_span = _spans["resource:"+id]
		if v.has("destination") and not _resource(v.destination,"place"): _error("missing",v.destination,"clock destination")
		if v.kind in ["clock","every"] and not _tasks.has(id): _error("missing",id,"matching task")
		if v.has("display"):
			for msg in v.display:
				if not _model.messages.has(msg): _error("missing",msg,"deadline message")
			if _issues.is_empty():
				var first := "\n".join(_model.messages[v.display[0]])
				if not first.contains("{due}") or not first.contains("{remaining}") or not "\n".join(_model.messages[v.display[1]]).contains("{remaining}"):
					_error("malformed",id,"{due} and {remaining} fields")
	for status in _model.get("endings",{}):
		var ending: Dictionary = _model.endings[status]
		_span = _spans["ending:"+status]
		if not _model.messages.has(ending.message): _error("missing",ending.message,"summary")
		if not ending.task.is_empty() and _tasks.get(ending.task,{}).get("mode")!="closing": _error("missing",ending.task,"closing task")
	for task: Dictionary in _model.tasks:
		_span = _spans["task:"+task.id]
		if task.mode in ["deadline","recurring","closing"] and task.commands.is_empty(): _error("empty",task.id,"required task operations")
		if task.mode=="recurring" and not _resource(task.id,"every"): _error("missing",task.id,"every")
		for i in task.commands.size():
			var cmd: Dictionary = task.commands[i]
			_span = _spans["command:%s:%d"%[task.id,i]]
			if task.mode=="recurring" and (cmd.id not in ["@quest:set","@quest:clear","@quest:write","@quest:unset"] or (cmd.args[0].type=="symbol" and not _resource(cmd.args[0].value,"variable"))):
				_error("unsupported",cmd.id,"destination-only local or flag write")
			if task.mode in ["recurring","deadline","closing"] and cmd.role=="condition" and cmd.id!="@quest:clicked":
				_error("unsupported",cmd.id,"unconditional steps")
			if task.mode=="closing" and cmd.id in ["@quest:end","@quest:fail","@quest:link"]: _error("unsupported",cmd.id,"nonrecursive closing step")
			if task.mode=="deadline" and cmd.id in ["@quest:start-clock","@quest:stop-clock","@quest:restart-clock"]:
				if cmd.id=="@quest:restart-clock" or task.commands.slice(0,i).any(func(c): return c.id not in ["@quest:set","@quest:clear","@quest:write","@quest:unset","@quest:start-clock","@quest:stop-clock"]):
					_error("unsupported",task.id,"schedule changes must precede deferred work")
			if cmd.id=="@quest:window" and cmd.args[0].value==cmd.args[1].value: _error("malformed",task.id,"nonempty daily window")
			if cmd.id in ["@quest:before","@quest:expired","@quest:window"] and task.mode not in ["event","continuous","rising"]:
				_error("unsupported",cmd.id,"leading native condition")

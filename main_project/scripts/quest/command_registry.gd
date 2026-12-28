extends RefCounted
## Pure declarations. The caller supplies an already authorized, ordered plan.
## No manifest data is a registration and nothing here invokes provider code.
const Paths = preload("res://scripts/mod/package_library.gd")
const TYPES := ["symbol","task","clock","item","person","place","foe","message","quest","quantity","exact","category","predicate","status","policy","minute","flag","branch","place-kind","place-type","minimum","participant","power","political-event","area","condition-kind","phase","subject","markers","exception"]
# The fixed interpreter and the owner ports have disjoint, explicit routes.
# Adding a declaration alone cannot make a command executable.
const LOCAL := ["when","set","clear","start-clock","stop-clock","restart-clock","before","expired","window",
	"schedule","end","fail","write","unset","latest","journal","link","follow","if-away"]
const EXTERNAL := ["present-type","enter-type","exit-type","present","enter","exit","reveal",
	"permanent","forfeit","used","recovered","dropped","carrying","has-item","has-category","give","deliver",
	"hide","show","mute","unmute","move-person","clicked","reward","standing","reaction","power","political",
	"regional","transition","say","prompt","promptmulti","notice","weather","cast","transport"]

static func executable(command: Dictionary) -> bool:
	if command.provider!="@quest" or command.version!=1 or not command.id.begins_with("@quest:"): return false
	var verb: String = command.id.substr(7)
	return verb in LOCAL or verb in EXTERNAL

static func event_source(task: Dictionary) -> bool:
	return int(task.has("interaction"))+int(task.has("crossing"))+int(task.has("item_event"))+int(task.has("cast_event"))==1

const BUILTINS := [
	["if-away","operation",["place","task"],[]],
	["weather","condition",["place","sky"],[]],
	["cast","condition",["caster","filter","identifiers"],[]],
	["transport","operation",["place","clock","markers","exception","task","task"],[]],
	["regional","condition",["area","condition-kind","phase","subject"],[]],
	["transition","condition",["area","condition-kind","phase","subject"],[]],
	["power","condition",["participant","power"],[]],
	["political","condition",["participant","political-event"],[]],
	["standing","condition",["minimum"],[]],
	["reaction","condition",["minimum"],[]],
	["set","operation",["symbol"],["setvar","start task"]],
	["clear","operation",["symbol"],["clear"]],
	["when","condition",["predicate"],["when"]],
	["say","operation",["message"],["say"]],
	["notice","operation",["message"],[]],
	["prompt","operation",["message","answers"],["prompt"]],
	["promptmulti","operation",["message","answers"],["promptmulti"]],
	["start-clock","operation",["clock"],["start timer"]],
	["stop-clock","operation",["clock"],["stop timer"]],
	["schedule","operation",["quest"],["start quest"]],
	["hide","operation",["person"],[]],
	["show","operation",["person"],[]],
	["mute","operation",["person"],[]],
	["unmute","operation",["person"],[]],
	["move-person","operation",["person","quantity"],[]],
	["deliver","operation",["item","person"],[]],
	["permanent","operation",["item"],[]],
	["forfeit","operation",["item"],[]],
	["used","condition",["item"],[]],
	["recovered","condition",["item"],[]],
	["dropped","condition",["item"],[]],
	["carrying","condition",["item"],[]],
	["reward","operation",["bundle"],[]],
	["give","operation",["item"],["give pc"]],
	["clicked","condition",["person"],["clicked npc"]],
	["present-type","condition",["place-kind","place-type"],[]],
	["enter-type","condition",["place-kind","place-type"],[]],
	["exit-type","condition",["place-kind","place-type"],[]],
	["present","condition",["place"],[]],
	["enter","condition",["place"],[]],
	["exit","condition",["place"],[]],
	["reveal","operation",["place"],["reveal"]],
	["has-item","condition",["exact","quantity"],["has item"]],
	["has-category","condition",["category","quantity"],["has category"]],
	["restart-clock","operation",["clock"],[]],
	["before","condition",["clock"],[]],
	["expired","condition",["clock"],[]],
	["window","condition",["minute","minute"],[]],
	["write","operation",["flag"],[]],
	["unset","operation",["flag"],[]],
	["latest","condition",["quest","status"],[]],
	["link","operation",["quest","policy","branch","branch","branch"],[]],
	["follow","operation",["quest","branch"],[]],
	["journal","operation",["message"],[]],
	["end","operation",[],["end quest"]],
	["fail","operation",[],["fail quest"]],
]
var declarations := {}
var _legacy := {}
var _dependencies := {}
var _registered := false

func _init() -> void:
	for spec: Array in BUILTINS:
		_add({"id":"@quest:"+spec[0],"provider":"@quest","version":1,"role":spec[1],"types":spec[2],"legacy":spec[3]})

func _add(command: Dictionary) -> void:
	declarations[command.id] = command
	for prefix: String in command.legacy:
		var parts := prefix.split(" ")
		if not _legacy.has(parts[0]): _legacy[parts[0]] = []
		_legacy[parts[0]].append({"parts":parts,"command":command})

## Controlled host boundary for IMP-050/051. Invalid plans are atomic.
func register_plan(order: Array, dependencies: Dictionary, permitted: Dictionary) -> Dictionary:
	if _registered: return {"ok":false,"kind":"closed"}
	var seen := {}
	var staged := {}
	for provider in order:
		if not Paths.valid_id(provider) or seen.has(provider) or not dependencies.get(provider,[]) is Array:
			return {"ok":false,"kind":"invalid_plan","provider":provider}
		var required := {}
		for dependency in dependencies.get(provider,[]):
			if required.has(dependency): return {"ok":false,"kind":"duplicate_dependency","provider":provider,"target":dependency}
			required[dependency] = true
			if not seen.has(dependency): return {"ok":false,"kind":"dependency_order","provider":provider,"target":dependency}
		seen[provider] = true
	for provider in permitted:
		if not seen.has(provider) or not permitted[provider] is Array:
			return {"ok":false,"kind":"unavailable","provider":provider}
		for command in permitted[provider]:
			var problem := {"ok":false,"kind":"invalid_command","provider":provider}
			if not command is Dictionary or command.size() != 6 or command.get("provider") != provider or not command.get("id") is String: return problem
			problem.command = command.id
			if not command.id.begins_with(provider+":") or not Paths.valid_id(command.id.get_slice(":",1)) or command.id.count(":") != 1: return problem
			if declarations.has(command.id) or staged.has(command.id):
				problem.kind = "duplicate"
				return problem
			if not command.get("version") is int or command.version < 1 or command.get("role") not in ["condition","operation"]: return problem
			if not command.get("types") is Array or not command.get("legacy") is Array: return problem
			for kind in command.types:
				if kind not in TYPES or (kind == "predicate" and command.types.size() != 1): return problem
			var prefixes := {}
			for prefix in command.legacy:
				if not prefix is String or prefix.is_empty() or prefixes.has(prefix): return problem
				for word in prefix.split(" "):
					if not Paths.valid_id(word): return problem
				prefixes[prefix] = true
			staged[command.id] = command.duplicate(true)
	for dependent in dependencies:
		if not seen.has(dependent): return {"ok":false,"kind":"unavailable","provider":dependent}
	_dependencies = dependencies.duplicate(true)
	_registered = true
	for command: Dictionary in staged.values(): _add(command)
	return {"ok":true}

func resolve(words: PackedStringArray, native: bool, consumer: String) -> Dictionary:
	var command: Dictionary
	var skip := 0
	var optional := false
	if native:
		optional = words[0] == "optional"
		var offset := int(optional)
		if words.size() < offset+2 or words[offset] not in ["condition","operation"]:
			return {"ok":false,"kind":"malformed","expected":"role provider:id@version"}
		var token := words[offset+1]
		var id := token.rsplit("@",true,1)[0]
		command = declarations.get(id,{})
		if command.is_empty(): return {"ok":false,"kind":"unsupported","expected":"registered command","command":token}
		if token != id+"@"+str(command.version) or words[offset] != command.role or (optional and command.role != "operation"):
			return {"ok":false,"kind":"incompatible","expected":command.role+" "+id+"@"+str(command.version),"command":token}
		skip = offset+2
	else:
		var matches := {}
		for form: Dictionary in _legacy.get(words[0],[]):
			var length: int = form.parts.size()
			if words.slice(0,length) != form.parts: continue
			var types: Array = form.command.types
			if words.size()-length != types.size() and types != ["predicate"] and types != ["message","answers"]: continue
			matches[form.command.id] = length
		if matches.is_empty():
			return {"ok":false,"kind":"malformed" if _legacy.has(words[0]) else "unsupported","expected":"complete registered command"}
		if matches.size() > 1:
			var ids := matches.keys()
			ids.sort()
			return {"ok":false,"kind":"ambiguous","expected":"one command","candidates":ids}
		command = declarations[matches.keys()[0]]
		skip = matches[command.id]
	if command.provider != "@quest" and command.provider != consumer and command.provider not in _dependencies.get(consumer,[]):
		return {"ok":false,"kind":"undeclared","expected":"dependency "+command.provider,"command":command.id}
	var args := words.slice(skip)
	if args.size() != command.types.size() and command.types != ["predicate"] and command.types != ["message","answers"]:
		return {"ok":false,"kind":"malformed","expected":str(command.types),"command":command.id}
	return {"ok":true,"declaration":command,"args":args,"optional":optional}

extends RefCounted
## Ticket-scoped QUEST reads. DATA owns publication, detachment and retirement.
const Parser = preload("res://scripts/quest/definition_parser.gd")
const Commands = preload("res://scripts/quest/command_registry.gd")
const Edits = preload("res://scripts/quest/list_edits.gd")
const Common = preload("res://scripts/data/actor_input_formats.gd")
const DOMAIN := "faction-quest.inputs"
var _definitions := {}
var _inspection := {}
var _lists := {}
var _social := {}
var _stories := {}
var _commands := Commands.new()

static func read(registry: RefCounted, ticket: int, kind: String, id: String) -> Dictionary:
	return registry.point_query(DOMAIN,{"ticket":ticket,"quest_read":kind,"id":id})

## Author-only inspection of the locked definition. Never instantiate a quest.
static func preview(registry: RefCounted, ticket: int, quest: String, message: String, variant: int, locale: String, facts: Dictionary) -> Dictionary:
	var source := read(registry,ticket,"definition",quest)
	if not source.ok: return source
	return preload("res://scripts/quest/message_text.gd").preview(registry,source.value,message,variant,locale,facts)

static func pool(registry: RefCounted, ticket: int, eligible: Array) -> Dictionary:
	return registry.point_query(DOMAIN,{"ticket":ticket,"eligible":eligible})

# Only a validated, self-contained scheduled entry can be an initiation.
# Dynamic resource availability remains under runtime admission.
func initiation_compatible(id: String, retry: bool) -> bool:
	var model: Dictionary = _definitions.get(id,{}).get("model",{})
	if model.is_empty() or model.policy.giver!="giverless" or "scheduled" not in model.starts or (retry and model.policy.once): return false
	if model.resources.values().any(func(v):return v.get("selector")=="giver"): return false
	var terminal := false
	for task: Dictionary in model.tasks:
		if task.mode=="event" and not task.has("interaction") and not task.has("crossing") and not task.has("item_event"): return false
		for cmd: Dictionary in task.commands:
			if cmd.provider!="@quest" or cmd.version!=1 or cmd.id in ["@quest:standing","@quest:reaction"]: return false
			if cmd.id in ["@quest:end","@quest:fail"]: terminal = true
	return terminal

func query(request: Dictionary) -> Dictionary:
	if request.has("eligible") and request.eligible is Array and request.size() == 2:
		return _pool(request.eligible)
	if not request.get("id") is String or request.size() != 3: return {"ok":false,"kind":"invalid_request"}
	var id: String = request.id
	var index: Dictionary
	match request.get("quest_read"):
		"journal":
			if not _definitions.has(id): return {"ok":false}
			var d: Dictionary = _definitions[id]
			return {"ok":true,"value":{"id":id,"source":d.source,"model":{"templates":d.model.templates}}}
		"definition": index = _definitions
		"inspect": index = _inspection
		"list": index = _lists
		"social": return {"ok":true,"value":_social.get(id,[]),"ticket":request.ticket,"runtime_available":false}
		"story": index = _stories
		"command": index = _commands.declarations
		_: return {"ok":false,"kind":"invalid_request"}
	if not index.has(id):
		return {"ok":false,"kind":"unavailable" if request.quest_read == "definition" and _inspection.has(id) else "missing","target":id}
	return {"ok":true,"value":index[id],"ticket":request.ticket,"runtime_available":false}

func _pool(eligible: Array) -> Dictionary:
	var candidates := {}
	var seen := {}
	for row in eligible:
		if not row is Dictionary or row.size() != 2 or not row.get("list") is String or not row.get("entry") is String:
			return {"ok":false,"kind":"invalid_entry"}
		var entry: Dictionary = _lists.get(row.list,{}).get("entries",{}).get(row.entry,{})
		if entry.is_empty() or not entry.validated:
			return {"ok":false,"kind":"missing" if entry.is_empty() else "unavailable","target":row}
		if not seen.has(row.list): seen[row.list] = {}
		if seen[row.list].has(row.entry): continue
		seen[row.list][row.entry] = true
		if not candidates.has(entry.quest): candidates[entry.quest] = {"quest":entry.quest,"sources":[]}
		candidates[entry.quest].sources.append(row)
	return {"ok":true,"slots":candidates.values(),"runtime_available":false}

static func source(provider: Dictionary) -> Dictionary:
	return {"provider":provider.provider,"file":provider.file,"version":provider.get("version","builtin")}

static func context(key: String, provider: Dictionary, field := "data") -> Dictionary:
	return {"source":key,"quest":key,"referring":key,"record":key.get_slice("#",1),"provider":source(provider),"field":field,"phase":"validation"}

static func _indexes(records: Dictionary, resources: Dictionary) -> Dictionary:
	var indexes := {"tables":{},"names":{},"quests":{},"items":{},"categories":{},"factions":{}}
	for key: String in records:
		var value: Dictionary = records[key].value
		if value.kind == "quest":
			indexes.quests[key] = true
			for mapping: String in value.mappings: indexes.names[mapping.trim_prefix("quest:")] = key
		elif value.kind=="faction":
			indexes.factions[key] = true
			for mapping: String in value.mappings: indexes.factions[mapping.trim_prefix("faction:")] = true
		elif value.kind == "table":
			for mapping: String in value.mappings: indexes.tables[mapping.trim_prefix("table:")] = value.data
	var items: Dictionary = resources.get("item-spell.inputs:catalog",{}).get("records",{})
	for id: String in items:
		if items[id].value.kind == "item": indexes.items[id] = true
	var policy: Dictionary = resources.get("item.construction:profiles",{}).get("records",{}).get("policy",{}).get("value",{})
	# ITEM validates weapon and neutral directly on template styles.
	# The selector policy contains only configurable categories.
	indexes.categories = policy.get("categories",{}).duplicate()
	if not policy.is_empty(): indexes.categories.merge({"weapon":true,"neutral":true})
	return indexes

func prepare(records: Dictionary, resources: Dictionary, shipped_lists: Dictionary, participants := {}, areas := {}) -> Array:
	var indexes := _indexes(records,resources)
	indexes.participants = participants
	indexes.areas = areas
	var issues := []
	var rejected := {}
	for key: String in indexes.quests:
		var record: Dictionary = records[key]
		var value: Dictionary = record.value
		var origin := context(key,record.fields.data)
		origin.identity = record.identity
		# Dependency authority follows the originating manifest. A patch
		# cannot lend its own grants or erase the original package's.
		if not record.get("contributors",[]).is_empty():
			origin.dependencies = record.contributors[0].get("quest_dependencies",[])
		if value.has("input"):
			origin.mapping = value.mappings[0].trim_prefix("quest:")
			origin.original = value.input.source
		var pinned: bool = value.has("input") and (record.fields.data.provider.begins_with("@shipped/") or Common.sha256(value.data.text.to_utf8_buffer()) == value.input.sha256)
		var parsed := Parser.new().parse(value.data.text,origin,indexes,_commands,pinned)
		_inspection[key] = {"metadata":parsed.metadata,"issues":parsed.issues,"warnings":parsed.warnings,"source":origin,"validated":parsed.ok,"runtime_available":false}
		if parsed.ok:
			_definitions[key] = parsed.definition
		elif not pinned:
			rejected[key] = true
			issues.append_array(parsed.issues)
	_check_stories(issues)
	_check_starts(issues)
	var listed := {}
	for key: String in records:
		var record: Dictionary = records[key]
		if record.value.kind != "list": continue
		var entries := {}
		var data: Dictionary = record.value.data
		for row: Dictionary in data.rows:
			var target: Dictionary = data.targets[row.key]
			var quest: String = target.path+"#"+target.id
			var field := Edits.prefix(row.key)+"target"
			var winner: Dictionary = record.fields.get(field,record.fields.data)
			var ready := _definitions.has(quest)
			if ready:
				var definition: Dictionary = _definitions[quest]
				var once := str(row.values.flag).begins_with("1")
				if not definition.spans.has("policy") and not listed.has(quest):
					definition.model.policy.once = once
				elif definition.model.policy.once != once:
					var flag := Edits.prefix(row.key)+"flag"
					var conflict := context(key,record.fields.get(flag,record.fields.data),flag)
					conflict.merge({"code":"conflict","expected":"consistent one-time policy","target":quest,"line":row.line,"column":1,"reason":"Conflicting one-time policy for "+quest})
					issues.append(conflict)
				listed[quest] = true
			var rule: Dictionary = record.value.get("social_v1",{}).get(row.key,{})
			var group: String = row.values.group
			if group in Edits.GROUPS or not rule.is_empty():
				var bad := "group" if group not in Edits.GROUPS else ("membership" if row.values.membership not in ["N","M","F"] else "")
				if ready and bad=="":
					var model: Dictionary = _definitions[quest].model
					if model.policy.giver!="required" or "immediate" not in model.starts or not model.templates.has_all(["1000","1001"]):
						bad = "target"
					elif model.resources.values().any(func(v): return v.kind=="person" and v.has("bound") and (v.bound.has("name") or v.bound.has("successor"))):
						bad = "target"
					else:
						if not _social.has(group): _social[group] = []
						_social[group].append({"quest":quest,"list":key,"entry":row.key,"rule":rule,"values":row.values,"once":model.policy.once})
				if bad!="":
					var path := Edits.prefix(row.key)+bad
					var problem := context(key,record.fields.get(path,record.fields.data),path)
					problem.merge({"code":"invalid","expected":{"membership":"N, M or F","group":"social group","target":"social giver with offer and refusal"}[bad],"line":row.line,"column":1,"target":quest,"reason":"Invalid social "+bad+" for "+row.key})
					issues.append(problem)
			entries[row.key] = {"quest":quest,"values":row.values,"line":row.line,"validated":ready,"provider":source(winner),"social":rule}
			# The original inventory is structural. New memberships must bind.
			var original: Dictionary = shipped_lists.get(key,{}).get(row.key,{})
			# A broken authored script already blocks the entire candidate at
			# its actual source. Do not blame every dependent list too.
			if not ready and not rejected.has(quest) and _inspection.has(quest) and (record.fields.has(field) or original != target):
				var problem := context(key,winner,field)
				problem.quest = quest
				problem.merge({"code":"unavailable","line":row.line,"column":1,"target":quest,"expected":"validated quest","reason":"Unavailable list target "+quest+" · "+_inspection[quest].issues[0].reason})
				issues.append(problem)
		var fields := {}
		for name: String in record.fields:
			if name in ["data","social_v1"] or name.begins_with("entry/"): fields[name] = source(record.fields[name])
		_lists[key] = {"id":key,"identity":record.identity,"entries":entries,"fields":fields}
	# Mirror only actionable validation failures. Inspection-only legacy
	# records remain in DATA and cannot flood the application trace.
	var trace := preload("res://scripts/quest/recovery.gd").application
	if trace!=null:
		for issue: Dictionary in issues:
			trace.record("validation",issue.get("code","invalid"),issue.get("quest",""),0,issue,
				{"command":issue.get("command",""),"operation":issue.get("field",""),"span":issue},
				{"requester":"DATA","owner":"QUEST","version":issue.get("compatibility","unavailable")})
	return issues

func _issue(issues: Array, d: Dictionary, span: Dictionary, key: String, reason: String) -> void:
	issues.append(d.source.merged(span).merged({"code":"invalid_link","target":key,"expected":reason,"reason":reason+" · "+key}))

func validate_places(read: RefCounted, layouts: RefCounted) -> Array:
	var site_inputs := preload("res://scripts/data/quest_site_inputs.gd").new(read,layouts)
	var issues := []
	for d: Dictionary in _definitions.values():
		for id in d.model.resources:
			var resource: Dictionary = d.model.resources[id]
			if resource.has("bound"):
				var b: Dictionary = resource.bound
				var winners := {"slots":read.slots,"profiles":{}}
				if b.has("profile"):
					winners.profiles[b.profile] = read.query("item.construction","profiles",b.profile).get("record",{})
				if resource.kind=="foe":
					var enemy: Dictionary = read.query("npc.archetypes","catalog",b.archetype)
					if enemy.get("record",{}).get("value",{}).get("kind")!="archetype":
						_issue(issues,d,d.spans["resource:"+id],id,"Missing NPC archetype "+b.archetype)
				if b.has("slot") or b.has("profile"):
					var reason := preload("res://scripts/quest/resource_spec.gd").validate(resource.kind,b,winners)
					if not reason.is_empty(): _issue(issues,d,d.spans["resource:"+id],id,reason)
			if resource.has("destination") and not read.routes.has("host/"+resource.host):
				_issue(issues,d,d.spans["resource:"+id],id,"Missing travel host "+resource.host)
			var spec: Dictionary = resource.get("site",{})
			if spec.is_empty(): continue
			var span: Dictionary = d.spans["resource:"+id]
			var layout := {}
			if spec.has("layout"):
				layout = site_inputs.lookup("layout.inputs",spec.layout)
				if layout.get("kind")!="layout":
					_issue(issues,d,span,id,"Missing layout "+spec.layout)
					continue
			for t in spec.tiers:
				# An explicit layout already fixes a location, even on a
				# relative tier. Check its named slots during publication.
				if not layout.is_empty() and not t.has("sites"):
					t.sites = [layout.data.location]
				for region in t.get("regions",[]):
					if site_inputs.lookup("geography.inputs",region).get("kind")!="region":
						_issue(issues,d,span,id,"Missing region "+region)
				for key in t.get("sites",[]):
					var site := site_inputs.geography(key)
					if site.is_empty():
						_issue(issues,d,span,id,"Missing location "+key)
						continue
					var tier: Dictionary = t.duplicate()
					tier.erase("issuer")
					var rows := site_inputs.expand(site,spec,tier,{})
					# Freeze only pure, compact winning options. No claim or draw.
					if spec.kind!="building":
						if not t.has("resolved"): t.resolved = {}
						t.resolved[key] = rows
					if rows.is_empty() or (t.has("regions") and site.region not in t.regions):
						_issue(issues,d,span,id,"Incompatible type, scope, layout or required slots "+key+" "+str(spec.get("links",{}).keys()))
						continue
					if not rows.any(func(row):return preload("res://scripts/quest/site_bindings.gd").reserve(row,[]).has("links")):
						_issue(issues,d,span,id,"Insufficient or unresolved placement capacity "+key)
					for name in spec.get("links",{}):
						if not rows.any(func(row):return row.options[name].size()==spec.links[name].slots.size()):
							_issue(issues,d,span,id,"Missing or wrong-purpose slot "+key+"/"+name)
	return issues

func _check_stories(issues: Array) -> void:
	for d: Dictionary in _definitions.values():
		for id: String in d.model.resources:
			var v: Dictionary = d.model.resources[id]
			if not v.has("story") or not v.has("initial"): continue
			if _stories.has(v.story):
				_issue(issues,d,d.spans["resource:"+id],v.story,"Duplicate story declaration")
			else: _stories[v.story] = v.merged({"definition":d.id})
	for d: Dictionary in _definitions.values():
		for id: String in d.model.resources:
			var v: Dictionary = d.model.resources[id]
			if not v.has("story"): continue
			var schema: Dictionary = _stories.get(v.story,{})
			var consumer: String = d.source.identity.package
			var target: String = v.story.get_slice(":",0)
			if schema.is_empty() or consumer not in schema.readers or (v.access=="write" and consumer not in schema.writers) or (consumer!=target and target not in d.source.get("dependencies",[])):
				_issue(issues,d,d.spans["resource:"+id],v.story,"Missing or unauthorized story reference")
			else: v.initial = schema.initial

## Remove leaves first. A fresh player event breaks automatic starts, but
## cannot make a circular parent wait safe.
## Any remaining link reaches an unavailable target or an automatic cycle.
func _check_starts(issues: Array) -> void:
	var pending := {}
	var parents := {}
	for id: String in _definitions:
		var definition: Dictionary = _definitions[id]
		for task: Dictionary in definition.model.tasks:
			for i in task.commands.size():
				var call: Dictionary = task.commands[i]
				for arg: Dictionary in call.args:
					if arg.type != "quest": continue
					if call.id=="@quest:latest" or (task.mode=="event" and call.id in ["@quest:follow","@quest:schedule"]):
						if not _definitions.has(arg.value): _issue(issues,definition,definition.spans["command:%s:%d"%[task.id,i]],arg.value,"Unavailable quest reference")
						continue
					if not pending.has(id): pending[id] = {}
					pending[id][arg.value] = definition.spans["command:%s:%d" % [task.id,i]]
					if not parents.has(arg.value): parents[arg.value] = []
					parents[arg.value].append(id)
	var leaves := []
	for id: String in parents:
		if _definitions.has(id) and not pending.has(id): leaves.append(id)
	while not leaves.is_empty():
		var child: String = leaves.pop_back()
		for id: String in parents[child]:
			if not pending.has(id): continue
			pending[id].erase(child)
			if pending[id].is_empty():
				pending.erase(id)
				if parents.has(id): leaves.append(id)
	# Propagate unavailable leaves before diagnosing cycles. A parent of a
	# rejected child is not necessarily recursive.
	var unavailable := {}
	for id: String in parents:
		if not _definitions.has(id): leaves.append(id)
	while not leaves.is_empty():
		var child: String = leaves.pop_back()
		if unavailable.has(child): continue
		unavailable[child] = true
		leaves.append_array(parents.get(child,[]))
	for id: String in pending:
		for target: String in pending[id]:
			var issue: Dictionary = _definitions[id].source.merged(pending[id][target])
			var code := "unavailable" if unavailable.has(target) else "cycle"
			issue.merge({"code":code,"target":target,"expected":"acyclic validated start","reason":code+" · start quest "+target})
			issues.append(issue)

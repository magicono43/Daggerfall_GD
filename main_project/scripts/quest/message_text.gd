extends RefCounted
## QUEST owns selection and authorized facts. The UI gets a detached
## message and stable response identities, never task names or selectors.
const Text = preload("res://scripts/data/structured_text.gd")
const Tokens = preload("res://scripts/data/text_tokens.gd")
const Templates = preload("res://scripts/quest/message_templates.gd")
const Places = preload("res://scripts/world/talk_places.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const COLLECTION := "quest-text"

static func locale(r: RefCounted) -> String:
	if r.ports.shell==null or r.ports.shell.get_ref()==null: return "en"
	return r.ports.shell.get_ref().host.controller.providers.presentation.locale

static func literal(registry: RefCounted, scope: Dictionary, quest: String, id: String, source: String, answer := "") -> Dictionary:
	return Text.prepare(registry,scope,COLLECTION,Templates.key(quest,id,answer),0,[{"kind":"text","text":source}],{},quest)

static func title(r: RefCounted, quest: String, fallback: String) -> String:
	var scope := {"session":r.scope,"character":r._character,"quest":quest}
	var label := literal(r._registry,scope,quest,"title",fallback)
	return Text.resolve(r._registry,scope,label,locale(r),false).text

static func preview(registry: RefCounted, definition: Dictionary, msg: String, variant: int, lang: String, facts: Dictionary) -> Dictionary:
	var tokens: Array = definition.model.templates.get(msg,{}).get(str(variant),[])
	if tokens.is_empty(): return {"ok":false,"kind":"missing_variant","message":msg,"variant":variant,"quest":definition.id}
	var scope := {"preview":definition.id}
	var value := Text.prepare(registry,scope,COLLECTION,Templates.key(definition.id,msg),variant,tokens,facts,definition.source)
	var output := Text.resolve(registry,scope,value,lang)
	output.clue = definition.model.get("clues",{}).get(msg,{}).duplicate()
	output.answers = {}
	output.links = {}
	output.quest = definition.id
	output.message = msg
	output.requested_locale = lang
	output.policy = "information"
	for task in definition.model.tasks:
		for cmd in task.commands:
			if cmd.id in ["@quest:prompt","@quest:promptmulti"] and str(cmd.args[0].value)==msg:
				var branches: Dictionary = cmd.args[1].value.branches
				output.policy = cmd.args[1].value.policy
				for id in branches:
					output.links[id] = branches[id].task
					var label := literal(registry,scope,definition.id,msg,branches[id].label,id)
					output.answers[id] = Text.resolve(registry,scope,label,lang)
	return output

static func resource(r: RefCounted, q: RefCounted, role: String) -> Dictionary:
	var c: RefCounted = r.core()
	var s: Dictionary = q.state
	var kind: String = q.definition.model.resources[role].kind
	var value := ""
	var identity: Variant
	match kind:
		"person":
			identity = s.actors.get(role,"")
			value = c.placed_people.quest_name(r.scope,identity)
		"place":
			var site: Dictionary = s.sites.get(role,{})
			if site.is_empty(): return {}
			identity = site.room.slice(0,4) if site.kind=="building" else [site.site,site.layout]
			if site.kind=="building":
				value = c.world.discovery.assigned_name(r.scope,identity)
			else: value = Places.geography(r._registry,site.site).get("name","")
		"item":
			identity = s.objects.get(role,{}).duplicate(true)
			value = c.items.quest.message_name(s.instance,role,identity)
	if value.is_empty(): return {}
	return {"kind":kind,"id":identity,"name":value}

static func prepare(r: RefCounted, q: RefCounted, msg: String, operation: String, actor := "", extra := {}) -> Dictionary:
	var s: Dictionary = q.state
	var variants: Dictionary = q.definition.model.templates[msg]
	var variant := int(variants.keys()[posmod((s.definition+"/"+operation).hash(),variants.size())])
	if msg in q.definition.model.get("exterior",[]): variant = int(s.locals.StartOutside)
	var tokens: Array = variants[str(variant)]
	var scope := {"quest":s.definition,"instance":s.instance,"session":r.scope,"character":r._character,
		"actor":actor if actor!="" else s.giver,"operation":operation,"message":msg,"variant":variant}
	var values := extra.duplicate()
	var entities := {}
	for symbol: String in Tokens.references(tokens):
		if symbol in ["player","first"]:
			var name: String = r.core().actors.dialogue_name(r.scope)
			values[symbol] = name if symbol=="player" else name.get_slice(" ",0)
		elif symbol=="speaker":
			var person: String = r.core().placed_people.quest_name(r.scope,scope.actor)
			values[symbol] = person if person!="" else null
		elif symbol in ["town","region"]:
			var room: Array = r.ports.issuer(s.giver).get("room",[]) if s.giver!="" else []
			var town: String = room[0] if not room.is_empty() else s.origin.get("id","")
			var site := Places.geography(r._registry,town) if town!="" else {}
			if symbol=="region" and site.has("region"): site = Places.geography(r._registry,site.region)
			values[symbol] = site.get("name")
		elif symbol.begins_with("key."):
			values[symbol] = binding_label(r,symbol)
		elif symbol.begins_with("destination."):
			var role := symbol.trim_prefix("destination.")
			var site: Dictionary = s.sites.get(role,{})
			values[symbol] = Places.geography(r._registry,site.get("site","")).get("name")
		elif symbol=="date":
			values.date = r.core().status_info.journal_date(r._registry,locale(r),r.core().calendar.query().calendar)
		elif symbol=="time":
			var date := Calendar.decode(r.now())
			values.time = "%02d:%02d"%[date.hour,date.minute]
		elif symbol.begins_with("resource."):
			var role := symbol.substr(9)
			var fact := resource(r,q,role)
			entities[role] = fact
			values[symbol] = fact.get("name")
	var instance := Text.prepare(r._registry,scope,COLLECTION,Templates.key(s.definition,msg),variant,tokens,values,q.definition.source)
	instance.entities = entities
	return instance

static func binding_label(r: RefCounted, symbol: String) -> String:
	var config: Dictionary = r.ports.shell.get_ref().host.controller.controls.effective()
	var action: Dictionary = config.actions[symbol.trim_prefix("key.")]
	var labels := PackedStringArray()
	for family in ["keyboard","controller"]:
		for value in action[family]:
			if not value.is_empty(): labels.append(preload("res://scripts/input/binding_configuration.gd").label(value))
	return " / ".join(labels) if not labels.is_empty() else preload("res://scripts/input/binding_configuration.gd").label({})

static func render(r: RefCounted, instance: Dictionary, lang: String, presentation: RefCounted = null, caption := false) -> Dictionary:
	var scope: Dictionary = instance.scope
	if not r.current() or scope.session!=r.scope or scope.character!=r._character: return {"ok":false,"kind":"stale_context"}
	return Text.resolve(r._registry,scope,instance,lang,true,presentation,caption)

static func earn(r: RefCounted, q: RefCounted, msg: String, op: String) -> Dictionary:
	var instance := prepare(r,q,msg,op)
	var result := render(r,instance,locale(r))
	if not result.ok: return {}
	return {"message":msg,"variant":instance.variant,"timestamp":r.now(),"values":instance.values,
		"entities":instance.entities,"fallback":result.text,"locale":locale(r)}

static func retain(r: RefCounted, definition: Dictionary, entry: Dictionary) -> Dictionary:
	var tokens: Array = definition.model.templates.get(entry.message,{}).get(str(entry.variant),[])
	if tokens.is_empty(): return {}
	var scope := {"session":r.scope,"quest":definition.id,"earned":entry.timestamp}
	# A public topic must never lend out a mutable definition or earned values.
	return Text.prepare(r._registry,scope,COLLECTION,Templates.key(definition.id,entry.message),entry.variant,tokens,entry.values,definition.source).duplicate(true)

static func historical(r: RefCounted, definition: Dictionary, entry: Dictionary, lang: String) -> String:
	if definition.is_empty(): return entry.fallback
	var instance := retain(r,definition,entry)
	if instance.is_empty(): return entry.fallback
	var output := Text.resolve(r._registry,instance.scope,instance,lang)
	return output.text if output.ok else entry.fallback

static func objective(model: Dictionary, slots: Dictionary, msg: String) -> void:
	var spec: Dictionary = model.get("objectives",{}).get(msg,{})
	if spec.is_empty(): return
	if spec.remove: slots.erase(spec.slot)
	else: slots[spec.slot] = msg

static func place_link(spec: Dictionary, site: Dictionary) -> Dictionary:
	return {"role":spec.role,"precision":spec.precision,"site":site.site,"layout":site.layout,
		"region":site.region,"pixel":site.pixel.duplicate(),"building":site.room.slice(0,4) if site.kind=="building" else []}

static func valid_entry(r: RefCounted, definition: Dictionary, entry: Variant, msg: String, start: int, stop: int, historical_text := false) -> bool:
	if not entry is Dictionary or entry.size()!=7+int(entry.has("link")) or entry.get("message")!=msg or not entry.get("variant") is int: return false
	if not entry.get("timestamp") is int or entry.timestamp<start or entry.timestamp>stop: return false
	if not entry.get("values") is Dictionary or not entry.get("entities") is Dictionary or not entry.get("locale") is String or not entry.get("fallback") is String: return false
	var tokens: Array = definition.model.templates.get(msg,{}).get(str(entry.variant),[])
	if tokens.is_empty() or Tokens.references(tokens).size()!=entry.values.size(): return false
	var count := 0
	for name in entry.values:
		if not entry.values[name] is String: return false
		if not name.begins_with("resource."): continue
		var role: String = name.substr(9)
		var entity: Variant = entry.entities.get(role)
		if not entity is Dictionary or entity.get("name")!=entry.values[name] or not entity.has("id") or entity.get("kind")!=definition.model.resources.get(role,{}).get("kind"): return false
		count += 1
	if count!=entry.entities.size(): return false
	var result := preview(r._registry,definition,msg,entry.variant,entry.locale,entry.values)
	# The original fallback remains an earned fact across translation edits.
	return result.ok and (entry.fallback==result.text or (historical_text and not entry.fallback.is_empty()))

static func pages(tokens: Array) -> Array:
	var pages := []
	var lines := []
	var line := ""
	for token in tokens:
		match token.kind:
			"text": line += token.text
			"line_break","justify_center","justify_left","page_break":
				if line!="" or token.kind!="page_break": lines.append([line,token.kind=="justify_center"])
				line = ""
				if lines.size()==23 or token.kind=="page_break":
					if not lines.is_empty(): pages.append(lines)
					lines = []
			"record_end": pass
			_: return []
	if line!="": lines.append([line,false])
	if not lines.is_empty(): pages.append(lines)
	if pages.is_empty(): return []
	return pages

extends RefCounted
## QUEST-008/009. One owner per CORE lifetime. The session provider holds
## admission authority. Neither a published pack nor UI holds that capability.
const Catalog = preload("res://scripts/quest/definition_catalog.gd")
const Pass = preload("res://scripts/quest/task_pass.gd")
const Ports = preload("res://scripts/quest/execution_ports.gd")
const Reconstruction = preload("res://scripts/quest/reconstruction.gd")
const Commands = preload("res://scripts/quest/command_registry.gd")
var persistence := preload("res://scripts/quest/native.gd").new(self)
var transport := preload("res://scripts/quest/transport.gd").new(self)
const PERIOD_NS := 100000000
const Sites = preload("res://scripts/quest/site_bindings.gd")
var sites := Sites.new(self)
var casts := preload("res://scripts/quest/cast_watches.gd").new(self)
var episodes := preload("res://scripts/quest/recovery.gd").new(self)
const Words = preload("res://scripts/quest/message_text.gd")
var guild := preload("res://scripts/quest/guild_offers.gd").new(self)
var social := preload("res://scripts/quest/social_offers.gd").new(self)
var messages := preload("res://scripts/quest/message_delivery.gd").new(self)
var opening := preload("res://scripts/quest/opening.gd").new(self)
var rewards := preload("res://scripts/quest/rewards.gd").new(self)
var journal := preload("res://scripts/quest/journal.gd").new(self)
var _core: WeakRef
var ports: RefCounted
var scope := ""
var _character := ""
var _registry: RefCounted
var _ticket := -1
var _sequence := 0
var _order := 0
var _serial := 0
var _interval := -1
var _elapsed := 0
var _busy := false
var _observer: WeakRef
var _talk := {} # Explicit, active quest actor permissions only.
var _pending := {}
var _deliveries := {}
var _instances := {}
var _political := {}
var _history := {}
var _awake: Array[int] = []
var _routes := {}
var deaths := preload("res://scripts/quest/foe_deaths.gd").new(self)
var _choice := {}
var _confirm := {}
var _probe := {}
var book: RefCounted
var _outcomes := {}
var _latest := {}
var _flags := {}
var _cleanup := {}
var _operation := {}
var _parents := {} # Child instance -> waiting parent and action
var _links := {} # Scheduled order -> parent and action

func _init(owner: RefCounted, services: RefCounted = null) -> void:
	_core = weakref(owner)
	book = preload("res://scripts/quest/clock_book.gd").new(self)
	ports = Ports.new(owner) if services==null else services

func core() -> RefCounted:
	return _core.get_ref()

func retire(_session: String) -> void:
	casts.waiting.clear()
	sites = Sites.new(self)
	episodes.reset()
	messages.reset()
	opening = preload("res://scripts/quest/opening.gd").new(self)
	guild = preload("res://scripts/quest/guild_offers.gd").new(self)
	social = preload("res://scripts/quest/social_offers.gd").new(self)
	journal.reset()
	rewards = preload("res://scripts/quest/rewards.gd").new(self)
	_observer = null
	_talk = {}
	book.reset("")
	_outcomes = {}
	_latest = {}
	_flags = {}
	_cleanup = {}
	_operation = {}
	_parents = {}
	_links = {}
	_pending = {}
	_deliveries = {}
	_instances = {}
	_givers.clear()
	_political.clear()
	_routes = {}
	_history = {}
	_awake = []
	_choice = {}
	_confirm = {}
	_probe = {}
	_registry = null
	_character = ""
	scope = ""
	_ticket = -1
	_interval = -1
	_elapsed = 0
	_order = 0
	_serial = 0
	_sequence = 0
	_busy = false

func current() -> bool:
	var c := core()
	return not scope.is_empty() and c.session_matches(scope) and (c.gates.ready or opening.current()) and c.actors.definitions==_registry and _registry.content_ticket()==_ticket

func _eligible() -> bool:
	var c := core()
	if not current() or not c.gates.simulation() or not c.gates.gameplay_input(): return false
	if c.busy() or c._save_capture or c.world.crossing.busy() or c.rest.active() or c.travel.active(): return false
	return not c.calendar.pending() and not c.calendar.committing() and c.snapshot().status=="alive"

func _bind(owner: Object, session: String, permit: RefCounted = null) -> bool:
	var c := core()
	if owner==null or owner!=c.provider or session.is_empty() or session!=c.gates.session: return false
	if not c.gates.ready and not (permit==opening and opening.producing and opening.current()): return false
	if scope.is_empty():
		var defs: RefCounted = c.actors.definitions
		if defs==null or defs.content_ticket()<0: return false
		_character = c.saves.current_character()
		if _character.is_empty(): return false
		episodes.begin_scope()
		scope = session
		_registry = defs
		_ticket = defs.content_ticket()
		if self==c.quests and c.quest_members!=null:
			if not sites.bind_placement(owner,session,c.quest_members):
				scope = ""
				return false
	return current()

func observe(owner: Object, session: String, listener: RefCounted) -> bool:
	if listener==null or not _bind(owner,session) or not listener.has_method("quest_started") or _observer!=null: return false
	_observer = weakref(listener)
	return true

func snapshot() -> Dictionary:
	return Reconstruction.capture(self)

func restore(owner: Object, session: String, data: Dictionary) -> bool:
	var unbound := scope.is_empty()
	var accepted := Reconstruction.restore(self,owner,session,data)
	if not accepted and current() and owner==core().provider and session==scope:
		_diagnose("restoration","invalid_projection","",0,{})
	if not accepted and unbound and not scope.is_empty(): retire(session)
	return accepted

func rebind(instances: Dictionary, live: bool) -> bool:
	if live: return true # Existing NPC reservations and scope have not changed.
	var npc: RefCounted = core().placed_people
	var needed := {}
	for q: RefCounted in instances.values():
		for action: String in q.routes:
			if q.routes[action].all(func(i): return q.state.tasks[q.definition.model.tasks[i].id].dropped): continue
			var key: String = action
			if npc.reservations.has(key) or not npc.people.has(key.get_slice("/",0)): return false
			if not needed.has(key): needed[key] = []
			needed[key].append(q.state.instance)
	if not needed.is_empty():
		if self!=core().quests: return false
		# All keys and actors were checked before the first synchronous write.
		for key: String in needed:
			if not npc.quest_reserve(self,key.get_slice("/",0),{key.get_slice("/",1):"observe"}): return false
	_routes = needed
	return true

func _select_people(q: RefCounted) -> bool:
	for name: String in q.definition.model.resources:
		var person: Dictionary = q.definition.model.resources[name]
		if person.kind!="person": continue
		if not person.has("bound"):
			q.state.actors[name] = q.state.giver
			continue
		if person.bound.has("name"):
			q.state.actors[name] = core().placed_people.generated_id(q.state.instance,name)
			continue
		var eligible: Array = core().placed_people.quest_people(person.bound)
		if eligible.is_empty(): return false
		var index := 0
		if eligible.size()>1:
			var lease: Dictionary = core().randomness.source(scope,self,"quest")
			if not lease.ok: return false
			var draw: Dictionary = lease.source.bounded(eligible.size())
			if not draw.ok: return false
			index = draw.value
		if person.bound.has("successor"):
			var replacement: String = core().placed_people.plan_successor(self,q,name,eligible[index])
			if replacement.is_empty(): return false
			q.state.actors[name] = replacement
		else: q.state.actors[name] = eligible[index]
	q.index_roles()
	return true

func _attach(q: RefCounted) -> bool:
	var npc: RefCounted = core().placed_people
	var staged := []
	for key: String in q.routes:
		if _routes.has(key): continue
		if not npc.quest_reserve(self,key.get_slice("/",0),{key.get_slice("/",1):"observe"}):
			for old: String in staged: npc.release_quest(self,old.get_slice("/",0),old.get_slice("/",1))
			return false
		staged.append(key)
	for key: String in q.routes:
		if not _routes.has(key): _routes[key] = []
		_routes[key].append(q.state.instance)
	return true

func _detach(q: RefCounted, all := false) -> void:
	for action: String in q.routes:
		var key: String = action
		if not _routes.has(key): continue
		if not all and q.routes[action].any(func(i): return not q.state.tasks[q.definition.model.tasks[i].id].dropped): continue
		_routes[key].erase(q.state.instance)
		if _routes[key].is_empty():
			_routes.erase(key)
			core().placed_people.release_quest(self,key.get_slice("/",0),key.get_slice("/",1))

func candidates(actor: String, action: String) -> Dictionary:
	var rows := {}
	for id: int in _routes.get(actor+"/"+action,[]):
		var q: RefCounted = _instances[id]
		var result: Dictionary = q.candidates(self,actor+"/"+action)
		if result.consumer>=0 or not result.observers.is_empty(): rows[str(id)] = result
	return rows

func placed_observe(_offer: Dictionary) -> Dictionary:
	return {"effect_free":true}

func placed_request(offer: Dictionary) -> String:
	return offer.route if not offer.get("candidates",{}).is_empty() else ""

func present(offer: Dictionary) -> bool:
	if not _eligible() or not _choice.is_empty() or _busy or not core().placed_people.quest_offer(self,offer): return false
	var options := []
	var labels := []
	var counts := {}
	for key: String in offer.candidates:
		if offer.candidates[key].consumer<0: continue
		options.append(key)
		var meta: Dictionary = _instances[int(key)].definition.metadata
		var label := Words.title(self,_instances[int(key)].state.definition,meta.name if meta.title.is_empty() else meta.title)
		labels.append(label)
		counts[label] = counts.get(label,0)+1
	if options.size()<=1:
		return _review(offer,options[0] if options.size()==1 else "")
	for i in labels.size():
		if counts[labels[i]]>1: labels[i] += " #"+options[i]
	var view: RefCounted = ports.shell.get_ref()
	_choice = {"offer":offer,"options":options}
	var prompt: String = view.show_prompt({"dungeon":true,"kind":"quest-choice","hide_hud":true,"labels":labels,
		"responses":options+["cancel"]},_choose)
	if prompt.is_empty() or not current():
		_choice = {}
		return false
	_choice.prompt = prompt
	return true

func _choose(reply: Dictionary) -> Dictionary:
	if not current() or _choice.is_empty() or _choice.prompt!=reply.prompt or ports.shell.get_ref().windows.top().get("id")!=reply.prompt:
		return refused("stale")
	var choice := _choice
	_choice = {}
	if reply.response=="cancel" or reply.response not in choice.options:
		core().placed_people.cancel(self,choice.offer)
		return {"ok":true}
	# MOVE needs the gameplay ray again. Wait for the prompt's exact
	# input hold to retire before revalidating the target.
	_choice = choice
	_choice.selected = reply.response
	call_deferred("_confirmed",reply.prompt,scope)
	return {"ok":true}

func _confirmed(prompt: String, session: String) -> void:
	if scope!=session or _choice.get("prompt")!=prompt: return
	var choice := _choice
	_choice = {}
	var ok := false
	if _eligible():
		if choice.has("recipient"):
			var picks: Array = choice.picks
			if choice.selected=="accept":
				ok = _dispatch(choice.offer,choice.recipient,picks)
			else:
				picks.append(choice.available[choice.selected])
				ok = _review(choice.offer,choice.recipient,picks)
		else: ok = _review(choice.offer,choice.selected)
	if not ok:
		core().placed_people.cancel(self,choice.offer)
		core().diagnostic.emit("QUEST interaction is no longer current")

func _review(offer: Dictionary, selected: String, picks := []) -> bool:
	if selected.is_empty() or not offer.candidates[selected].has("units"): return _dispatch(offer,selected)
	if not core().placed_people.quest_offer(self,offer) or candidates(offer.actor,offer.action)!=offer.candidates: return false
	var row: Dictionary = offer.candidates[selected]
	var q: RefCounted = _instances[int(selected)]
	var role: String = q.definition.model.tasks[row.consumer].delivery
	var remaining: int = q.definition.model.resources[role].bound.quantity-q.state.delivered.get(role,0)
	var view: RefCounted = ports.shell.get_ref()
	var options := []
	var labels := []
	var b: Dictionary = q.definition.model.resources[role].bound
	var selected_units := {}
	for pick: Dictionary in picks:
		selected_units[pick.index] = true
		remaining -= pick.quantity
	if remaining<=0: return _dispatch(offer,selected,picks)
	var available := {}
	for index in row.units.size():
		if selected_units.has(index): continue
		var unit: Dictionary = row.units[index]
		var read: Dictionary = core().items.inspect(scope,unit.id)
		if not read.ok: return false
		var count := mini(remaining,unit.quantity)
		var option := str(index)
		var prefix := "" if row.units.size()==1 else "#%d  "%(index+1)
		labels.append(prefix+"%d x %s"%[count,view.inventory_view._name(read.record)])
		options.append(option)
		available[option] = {"index":index,"quantity":count}
		if b.get("partial",false) and count>1:
			# A single unit is always selectable without expanding large stacks
			# into one control per unit.
			labels.append(prefix+"1 x "+view.inventory_view._name(read.record))
			options.append(option+"-one")
			available[option+"-one"] = {"index":index,"quantity":1}
	if options.is_empty(): return b.get("partial",false) and _dispatch(offer,selected,picks)
	if not picks.is_empty() and b.get("partial",false):
		var amount: int = b.quantity-q.state.delivered.get(role,0)-remaining
		var locale: String = view.host.controller.providers.presentation.locale
		labels.append(preload("res://scripts/save/presentation.gd").text(_registry,locale,"deliver","Give {count:string:plain}",{"count":str(amount)},"quest-items"))
		options.append("accept")
	_choice = {"offer":offer,"recipient":selected,"options":options,"picks":picks,"available":available}
	var prompt: String = view.show_prompt({"dungeon":true,"kind":"quest-choice","hide_hud":true,"hand_in":true,"labels":labels,
		"responses":options+["cancel"]},_choose)
	if prompt.is_empty():
		_choice = {}
		return false
	_choice.prompt = prompt
	return true

func _dispatch(offer: Dictionary, selected: String, picks := []) -> bool:
	if not _confirm.is_empty(): return false
	_confirm = {"offer":offer,"selected":selected,"picks":picks}
	var outcome: Dictionary = core().placed_people.confirm(self,offer)
	_confirm = {}
	return outcome.ok

func placed_confirm(offer: Dictionary) -> bool:
	if not core().placed_people.dispatching(self) or _confirm.get("offer")!=offer or not current() or _busy or offer.session!=scope or core().interactions.mode!=offer.action: return false
	var selected: String = _confirm.selected
	var picks: Array = _confirm.picks
	_confirm = {}
	if candidates(offer.actor,offer.action)!=offer.candidates: return false
	var event := {"actor":offer.actor,"action":offer.action,"sequence":offer.sequence,"incarnation":offer.incarnation,
		"revision":offer.revision,"activation":offer.activation,"access":offer.access}
	for key: String in offer.candidates:
		var row: Dictionary = offer.candidates[key]
		var q: RefCounted = _instances[int(key)]
		if selected==key:
			var claim := event.duplicate()
			if row.has("units"):
				if picks.is_empty(): return false
				claim.selection = {"picks":picks,"units":row.units}
			q.claim(row.consumer,claim)
		for i: int in row.observers: q.claim(i,event)
		if selected==key or not row.observers.is_empty(): _wake(int(key))
	return true

func measure(owner: Object, session: String, enabled: bool) -> Dictionary:
	if not _bind(owner,session): return {}
	var result := _probe
	_probe = {"ticks":0,"tasks":0,"notifications":0,"effects":0,"us":0,"peak_us":0,"expired":[],"occurrences":[],"lookups":0,"cast_candidates":0,"weather_reads":0} if enabled else {}
	return result

func count(field: String) -> void:
	if not _probe.is_empty(): _probe[field] += 1

# A scripted giver can have multiple active roles. Keep only the live
# count so a referral scan does not traverse all active quests per actor.
var _givers := {}

func index_giver(q: RefCounted, add: bool) -> void:
	var actor: String = q.state.giver
	if actor.is_empty(): return
	var count: int = _givers.get(actor,0)+(1 if add else -1)
	if count>0: _givers[actor] = count
	else: _givers.erase(actor)

func occupied(actor: String) -> bool:
	return _givers.has(actor)

func has_native_state() -> bool:
	# Include spent sequence numbers after the last offer, start or claim retires.
	return _serial>0 or _sequence>0 or _order>0 or social.serial>0 or not social.retained.is_empty() or not social.rumors.is_empty() or not social.policies.is_empty() or capture_blocked()

# Legacy query for activity, including transient guild conversations.
func capture_blocked() -> bool:
	return messages.active<0 or (self==core().quests and core().placed_people.guild.stage in ["getting","jobs","job"]) or social.blocked() or _busy or not _outcomes.is_empty() or not _flags.is_empty() or not _pending.is_empty() or not _instances.is_empty() or not _history.is_empty() or not _deliveries.is_empty()

func view(id: int) -> Dictionary:
	return _instances[id].state.duplicate(true) if _instances.has(id) else {}

func taken(definition: String) -> bool:
	return _history.has(definition)

## Pending story facts only. Neither target has an executable consumer yet.
func campaign_handoffs() -> Array:
	var result := []
	if not current(): return result
	var targets := preload("res://scripts/quest/startup_plan.gd").HANDOFFS
	for key in targets:
		if _flags.get(key,false): result.append(targets[key])
	return result

static func refused(kind: String) -> Dictionary:
	return {"ok":false,"kind":kind,"runtime_available":false}

## One first matching occurrence since activation per declared predicate.
## Only this owner writes task facts. A completed predicate is unsubscribed.
static func regional_key(args: Array) -> String:
	return "regional|"+args[0].value+"|"+args[1].value+"|"+args[2].value+"|"+args[3].value

func index_politics(q: RefCounted, subscribe: bool) -> void:
	for task in q.definition.model.tasks:
		for cmd in task.commands:
			if cmd.id not in ["@quest:political","@quest:transition"]: continue
			var key: String = regional_key(cmd.args) if cmd.id=="@quest:transition" else cmd.args[1].value+"|"+cmd.args[0].value
			if subscribe and not q.state.political.has(key):
				if not _political.has(key): _political[key] = {}
				_political[key][q.state.instance] = true
			elif _political.has(key):
				_political[key].erase(q.state.instance)
				if _political[key].is_empty(): _political.erase(key)

func prepare_politics(owner: Object, packet: Dictionary, events: Array) -> Dictionary:
	if _political.is_empty(): return {"ok":true,"matches":{}}
	if owner!=core().factions or not owner._busy or not current() or not core().timed_effects._due_authorized(packet,false): return {"ok":false}
	var matches := {}
	for event in events:
		var key: String = event.kind+"|"+event.first
		if event.kind=="regional":
			var v: Dictionary = event.detail
			key = "regional|"+v.region+"|"+v.kind+"|"+v.phase+"|"+v.subject
		if not _political.has(key) or matches.has(key): continue
		for id in _political[key]:
			if not _instances.has(id) or _instances[id].state.political.has(key): return {"ok":false}
		matches[key] = {"id":event.id,"at":packet.timestamp}
	return {"ok":true,"matches":matches}

# Synchronous adoption only. Nothing can release a subscriber between
# preparation and publication inside the checked calendar dispatch.
func record_politics(owner: Object, packet: Dictionary, matches: Dictionary) -> void:
	if matches.is_empty() or owner!=core().factions or not owner._busy or not core().timed_effects._due_authorized(packet,false): return
	for key in matches:
		for id in _political[key]:
			_instances[id].state.political[key] = matches[key].duplicate()
		_political.erase(key)

func capability(owner: Object, session: String, id: String) -> Dictionary:
	if not _bind(owner,session): return refused("unauthorized")
	var found := _resolve(id)
	if not found.ok: return found
	return {"ok":true,"runtime_available":true,"policy":found.value.model.policy.duplicate(),"ticket":_ticket}

func _resolve(id: String, request := {}) -> Dictionary:
	var result := Catalog.read(_registry,_ticket,"definition",id)
	if not result.ok: return refused(result.kind)
	# Traverse the validated acyclic chain once per admission. No catalog polling.
	var todo := [result.value]
	var seen := {id:true}
	var needs := {}
	while not todo.is_empty():
		var d: Dictionary = todo.pop_back()
		for step in d.model.get("cleanup",[]):
			if not ports.supports("cleanup-"+step): return refused("unavailable_cleanup").merged({"definition":d.id,"span":d.spans["cleanup:"+step]})
		for t: Dictionary in d.model.tasks:
			if t.mode=="event" and not Commands.event_source(t): return refused("unavailable_event")

			for n in t.commands.size():
				var cmd: Dictionary = t.commands[n]
				if not Commands.executable(cmd) or not ports.handler(cmd.id):
					return refused("unavailable_handler").merged({"definition":d.id,"provider":cmd.provider,"command":cmd.id,"version":cmd.version,"span":d.spans["command:%s:%d"%[t.id,n]]})
				if cmd.id in ["@quest:regional","@quest:transition"]:
					if self!=core().quests or not core().factions.regional(scope,cmd.args[0].value).ok: return refused("unavailable_region")
				if cmd.id in ["@quest:power","@quest:political"]:
					if self!=core().quests or not core().factions.political(scope,cmd.args[0].value).ok: return refused("unavailable_politics")
				if cmd.id in ["@quest:standing","@quest:reaction"] and not needs.has(cmd.id):
					needs[cmd.id] = true
					if not request.is_empty() and not ports.faction_input(request,cmd.id=="@quest:reaction").ok: return refused("unavailable_faction")
				if cmd.id in ["@quest:schedule","@quest:link","@quest:follow"]:
					var child: String = cmd.args[0].value
					if seen.has(child): continue
					var next := Catalog.read(_registry,_ticket,"definition",child)
					if not next.ok: return refused("unavailable_child")
					seen[child] = true
					todo.append(next.value)
		for key: String in d.model.resources:
			if not ports.resource(d.model.resources[key]):
				return refused("unavailable_resource").merged({"definition":d.id,"resource":key,"span":d.spans["resource:"+key]})
	return result

func valid_faction(value: Variant) -> bool:
	if value is int: return value>=0
	if not value is String: return false
	return value=="" or preload("res://scripts/fact/catalog.gd").read(_registry,_ticket,"exists",value).ok

func _shape(r: Dictionary) -> bool:
	if r.has("settlement") and (not r.settlement is String or r.get("giver")!=""): return false
	if r.size()!=12+int(r.has("settlement")) or r.get("session")!=scope or r.get("character")!=_character: return false
	if not r.get("definition") is String or not r.get("origin") is String or r.origin.is_empty(): return false
	if not r.get("giver") is String or not valid_faction(r.get("faction")): return false
	if not r.get("offer") is Dictionary or not r.get("prerequisites") is Array: return false
	if not r.get("wait") is bool or r.get("mode") not in ["immediate","scheduled"]: return false
	if not r.get("sequence") is int or r.sequence<0 or not r.get("after") is int or r.after<0: return false
	return core()._plain_data(r,true)

func initiate(owner: RefCounted, request: Dictionary) -> Dictionary:
	if owner!=core().factions.membership.recruitment or not _shape(request) or request.sequence!=0 or request.mode!="scheduled" or not owner.authorized(self,request,true): return refused("unauthorized")
	return _submit(request)

func start(owner: Object, request: Dictionary) -> Dictionary:
	if request.get("origin") is String and request.origin.begins_with("startup/"): return refused("unauthorized")
	if request.has("guild") or request.get("origin")=="guild": return refused("unauthorized")
	if request.get("offer") is Dictionary and (request.offer.has("invitation") or request.offer.has("social") or request.offer.has("guild_job")): return refused("unauthorized")
	if not request.get("session") is String or not _bind(owner,request.session) or not _shape(request) or request.sequence<1: return refused("unauthorized")
	if _deliveries.has(request.sequence):
		var old: Dictionary = _deliveries[request.sequence]
		return old.result.duplicate(true) if old.input==request else refused("conflict")
	if request.sequence!=_sequence+1: return refused("obsolete")
	if not _eligible(): return refused("ineligible")
	var input := request.duplicate(true)
	if input.faction is int and input.faction>0:
		var person: Dictionary = ports.issuer(input.giver)
		if person.has("affiliation"):
			# Legacy numeric authority must name this actor's explicit faction.
			# Never turn classic unset, a Court fallback or a new affiliation
			# into authority for an existing offer.
			var mapped := preload("res://scripts/fact/catalog.gd").read(_registry,_ticket,"alias",input.faction)
			if not mapped.ok or person.faction!=input.faction or not ports.authorized(person,mapped.id): return refused("invalid_giver")
			input.faction = mapped.id
	var result := _submit(input)
	if _deliveries.has(request.sequence) and typeof(input.faction)!=typeof(request.faction):
		_deliveries[request.sequence].input = request.duplicate(true)
	return result

func acknowledge(owner: Object, session: String, sequence: int) -> bool:
	if not _bind(owner,session) or not _deliveries.has(sequence): return false
	if _pending.has(_deliveries[sequence].result.order): return false
	return _deliveries.erase(sequence)

func chain(parent: Dictionary, id: String, operation: String, call: Dictionary) -> Dictionary:
	if not _busy or not _instances.has(parent.get("instance")) or not is_same(_instances[parent.instance].state,parent): return refused("unauthorized")
	if parent.links.has(operation): return {"ok":true,"kind":"existing"}
	if call.id=="@quest:link":
		var ancestor: int = parent.instance
		while _instances.has(ancestor):
			if _instances[ancestor].state.definition==id: return refused("circular_wait")
			if not _parents.has(ancestor): break
			ancestor = _parents[ancestor].parent
	var result := _submit({"session":scope,"character":_character,"definition":id,"giver":parent.giver,"faction":parent.faction,
		"offer":{},"prerequisites":[],"wait":false,"mode":"scheduled","origin":operation,"sequence":0,"after":0},parent.origin)
	if call.id!="@quest:schedule":
		if result.kind=="consumed":
			parent.locals[call.args.back().value] = true
			return {"ok":true,"kind":"unavailable"}
		if result.ok:
			parent.links[operation] = {"order":result.order,"child":0,"target":id,"mode":call.id,"result":"","args":call.args.duplicate(true)}
			_links[result.order] = {"parent":parent.instance,"operation":operation}
	return result

func _submit(request: Dictionary, inherited := {}) -> Dictionary:
	if request.offer.has("social") or request.offer.has("guild_job"):
		if not is_same(social.decision.get("input"),request): return refused("unauthorized")
		if _eligible():
			var status := social.reason(request)
			if status!="ready": return refused(status)
	if request.giver.is_empty() and inherited.has("id"): request.settlement = inherited.id
	var found := _resolve(request.definition,request)
	if not found.ok:
		var target: String = found.get("definition",request.definition)
		var info := Catalog.read(_registry,_ticket,"inspect",target)
		_diagnose("generation",found.kind,target,0,info.get("value",{}).get("source",{}),found,"QUEST" if request.sequence==0 else "CORE")
		return found
	var model: Dictionary = found.value.model
	if request.mode not in model.starts or (request.wait and model.policy.attachment!="wait"): return refused("invalid_policy")
	if request.after!=0 and not _pending.has(request.after): return refused("missing_dependency")
	if model.policy.once and taken(request.definition): return refused("consumed")
	var geographic := sites.origin(request,model)
	if geographic.has("error"): return refused(geographic.error)
	_order += 1
	var order := _order
	var result := {"ok":true,"kind":"queued","order":order}
	_pending[order] = {"input":request,"depends":request.after,"source":found.value,"origin":geographic,"result":result,"children":[]}
	if request.after: _pending[request.after].children.append(order)
	if request.sequence>0:
		_sequence = request.sequence
		_deliveries[_sequence] = {"input":request,"result":result}
	if request.mode=="immediate" and not _busy:
		_busy = true
		_activate(order,true)
		_busy = false
	return result.duplicate(true)

func _finish(order: int, kind: String, instance := 0) -> void:
	var result: Dictionary = _pending[order].result
	if instance==0 and kind!="withdrawn":
		var p: Dictionary = _pending[order]
		_diagnose("activation",kind,p.input.definition,0,p.source.source,{"operation":"start-"+str(order)},"CORE" if p.input.sequence else "QUEST")
	result.kind = kind
	result.ok = instance>0
	if instance>0: result.instance = instance
	if _links.has(order):
		var ref: Dictionary = _links[order]
		_links.erase(order)
		var parent: RefCounted = _instances[ref.parent]
		var link: Dictionary = parent.state.links[ref.operation]
		if instance>0 and link.mode=="@quest:link":
			link.child = instance
			_parents[instance] = ref
		elif instance>0: parent.state.links.erase(ref.operation)
		else:
			link.result = "unavailable" if kind=="eligibility_lost" else "activation_failed"
			_wake(ref.parent)
		if parent.state.fault.get("operation")==ref.operation and episodes.attempts.has(ref.parent):
			if link.result=="activation_failed":
				episodes.suspend(parent,{"kind":"activation_failed","operation":ref.operation})
			else:
				episodes.resolve(ref.parent)
				_wake(ref.parent)
	if instance>0 and taken(_pending[order].input.definition): social.consumed(_pending[order].input.definition)
	if _pending[order].input.offer.has("social") or _pending[order].input.offer.has("guild_job"): social.finished(kind,instance)
	if _pending[order].input.offer.has("invitation"):
		core().factions.membership.recruitment.activation(self,order,instance,kind)
	var waiting: Array = _pending[order].children
	_pending.erase(order)
	for child: int in waiting: _pending[child].depends = 0 if instance>0 else -1
	if not result.ok: core().diagnostic.emit("QUEST start %d: %s"%[order,kind])

func _activate(order: int, just_checked := false) -> void:
	var p: Dictionary = _pending[order]
	if p.depends<0:
		_finish(order,"dependency_failed")
		return
	if p.depends>0: return
	var r: Dictionary = p.input
	var policy: Dictionary = p.source.model.policy
	var now: Dictionary = core().calendar.query()
	if not now.ok or now.session!=scope or not now.settled: return
	if r.offer.has("invitation") and (self!=core().quests or core().factions.membership.recruitment.queued.get(order)!=r.offer.get("key")):
		_finish(order,"invalid_invitation")
		return
	var settled: bool = r.offer.has("social") or r.offer.has("guild_job")
	if settled and not _eligible(): return
	var status: String = ports.context(r.duplicate(true),policy.duplicate(),now.timestamp)
	if scope!=r.session or not (_eligible() or (opening.producing and opening.current() and r.origin.begins_with("startup/"))): return
	if status=="waiting" and policy.attachment=="wait" and r.wait:
		p.result.kind = "waiting"
		return
	if status=="ready" and r.giver.is_empty() and p.source.model.resources.values().any(func(v): return v.get("selector")=="giver"):
		status = "missing_giver"
	if status!="ready" or core().saves.current_character()!=_character or (policy.once and taken(r.definition)):
		_finish(order,status if status!="ready" else "eligibility_lost")
		return
	# A queued start can outlive a provider, including a scheduled child's.
	if not just_checked:
		var admission := _resolve(r.definition,r)
		if not admission.ok:
			_diagnose("activation",admission.kind,admission.get("definition",r.definition),0,p.source.source,admission)
			_finish(order,admission.kind)
			return
	var q := Pass.new(p.source,r,_serial+1,now.timestamp)
	if p.origin!=sites.origin(r,p.source.model) or (settled and p.origin!=social.decision.origin):
		_finish(order,"origin_changed")
		return
	q.state.origin = p.origin
	var staged := {}
	var generation := "" if settled else sites.generate(q,staged)
	if not generation.is_empty():
		_finish(order,generation)
		return
	if not (social.bind_pass(q) if settled else _select_people(q)) or not core().placed_people.stage_generated(self,q) or not rewards.bind(q) or not _attach(q):
		core().placed_people.release_generated(q)
		_finish(order,"binding_failed")
		return
	if not q.state.sites.is_empty() and (not current() or not sites.validate(q,sites._used(),staged) or not sites.compatible(q)):
		_detach(q,true)
		core().placed_people.release_generated(q)
		_finish(order,"claim_changed")
		return
	if not book.activate(q):
		_detach(q,true)
		core().placed_people.release_generated(q)
		_finish(order,"clock_start_failed")
		return
	for role in q.definition.model.get("letters",{}):
		var msg: String = q.definition.model.letters[role]
		for tokens in q.definition.model.templates[msg].values():
			for symbol: String in Words.Tokens.references(tokens):
				if not symbol.begins_with("resource."): continue
				var place := symbol.substr(9)
				if q.state.sites.get(place,{}).get("kind")!="building": continue
				if not core().world.discovery.address_quest(self,q,place):
					book.index_instance(q,false)
					_detach(q,true)
					core().placed_people.release_generated(q)
					_finish(order,"unavailable_address")
					return
	if not core().placed_people.commit_successor(self,q) or not core().items.quest.bind_items(self,q):
		book.index_instance(q,false)
		_detach(q,true)
		core().placed_people.release_generated(q)
		_finish(order,"item_binding_failed")
		return
	_serial += 1
	journal.revision += 1
	_instances[_serial] = q
	index_giver(q,true)
	index_politics(q,true)
	casts.register(q,true)
	sites.register(q)
	if sites.participant()==core().quest_members: core().quest_members.register(q)
	if not q.wake.is_empty(): _awake.append(_serial)
	if policy.once: _history[r.definition] = true
	_finish(order,"committed",_serial)
	count("notifications")
	if _observer!=null:
		var listener: Object = _observer.get_ref()
		var event := {"session":scope,"character":_character,"instance":_serial,"definition":r.definition,
			"origin":r.origin,"sequence":r.sequence,"order":order,"timestamp":now.timestamp}
		if listener==null or listener.quest_started(event)!=true:
			if scope==r.session and current():
				_diagnose("activation","observer_failed",r.definition,_serial,p.source.source,{"kind":"committed"})
				core().diagnostic.emit("QUEST observer failed after start "+str(order))

func advance(owner: RefCounted, packet: Dictionary) -> void:
	if _busy or (_awake.is_empty() and _pending.is_empty() and _probe.is_empty()): return
	var c := core()
	if c._calendar_owner==null or c._calendar_owner.get_ref()!=owner or packet!=c._calendar_current or packet.session!=scope or packet.interval<=_interval or not _eligible(): return
	_interval = packet.interval
	_elapsed += packet.elapsed_ns
	if _elapsed<PERIOD_NS: return
	_elapsed %= PERIOD_NS
	_tick()

func _tick() -> void:
	if _busy or not _eligible(): return
	var original := scope
	var began := Time.get_ticks_usec() if not _probe.is_empty() else 0
	_busy = true
	count("ticks")
	# keys() freezes the drain. Insertions by observers and tasks wait.
	for order: int in _pending.keys():
		_activate(order)
		if scope!=original: return
		if not _eligible(): break
	if _eligible():
		for id: int in _awake.duplicate():
			if not _instances.has(id): continue
			var q: RefCounted = _instances[id]
			var fault: Dictionary = q.state.fault
			if not fault.is_empty() and not episodes.attempts.has(id):
				_awake.erase(id)
				continue
			if not fault.is_empty() and (episodes.providers.get(id)!=ports or not ports.available(fault.duplicate(true))):
				episodes.attempts.erase(id)
				_awake.erase(id)
				continue
			if fault.get("kind")=="activation_failed":
				# Only the matching child admission may settle this attempt.
				_awake.erase(id)
				continue
			if fault.get("kind")=="cancel_refused":
				_commit_end(q)
				if original!=scope: return
				continue
			q.advance(self)
			if scope!=original: return
			if not q.state.closing.is_empty() and q.state.fault.is_empty() and q.state.resume<0 and q.state.closing.steps.is_empty() and q.state.closing.delay==0:
				_commit_end(q)
				if scope!=original: return
			if (q.wake.is_empty() and q.state.closing.get("delay",0)==0) or q.state.terminal or not q.state.fault.is_empty(): _awake.erase(id)
			if not _eligible(): break
	_busy = false
	if began and not _probe.is_empty():
		var us := Time.get_ticks_usec()-began
		_probe.us += us
		_probe.peak_us = maxi(_probe.peak_us,us)

func _wake(id: int) -> void:
	if rewards.asleep(id): return
	if _instances.has(id) and not _instances[id].state.fault.is_empty() and not episodes.attempts.has(id): return
	var pos := _awake.bsearch(id)
	if pos==_awake.size() or _awake[pos]!=id: _awake.insert(pos,id)

func retry(owner: Object, token: Dictionary, action: String) -> bool:
	var id: int = token.get("instance",0) if token.get("instance") is int else 0
	if token.is_empty() or not _eligible() or _busy or owner!=core().provider or token!=episodes.control(id): return false
	if action not in episodes.actions(id): return false
	var f := episodes.fault(id)
	if action=="abandon":
		return _abandon(_instances[id],"abandon-"+str(f.episode),true)
	if f.phase=="claim": return rewards.retry_claim(id,f.operation)
	f.revision += 1
	episodes.attempts[id] = true
	if _cleanup.has(id):
		_busy = true
		_clean(id)
		_busy = false
		return true
	if f.kind=="activation_failed":
		var state: Dictionary = _instances[id].state
		var link: Dictionary = state.links[f.operation]
		var result := _submit({"session":scope,"character":_character,"definition":link.target,"giver":state.giver,"faction":state.faction,
			"offer":{},"prerequisites":[],"wait":false,"mode":"scheduled","origin":f.operation,"sequence":0,"after":0},state.origin)
		if result.kind=="consumed":
			link.result = "unavailable"
			episodes.resolve(id)
		elif result.ok:
			link.order = result.order
			link.result = ""
			_links[result.order] = {"parent":id,"operation":f.operation}
			return true
		else:
			episodes.suspend(_instances[id],{"kind":"activation_failed","operation":f.operation})
			return false
	_wake(id)
	return true

func _diagnose(phase: String, kind: String, definition: String, id: int, source: Dictionary, work := {}, requester := "CORE") -> void:
	if episodes.trace!=null:
		episodes.trace.record(phase,kind,definition,id,source,work,{"scope":episodes.diagnostic_scope,"requester":requester,
			"owner":"QUEST","version":work.get("version","unavailable")})

func _can_remove(owner: Object, session: String, id: int) -> bool:
	return _bind(owner,session) and not _busy and _instances.has(id) and not core().calendar.pending() and not core().calendar.committing() and not core().rest.active() and not core().travel.active() and not core()._save_capture and not core().world.crossing.busy() and not core().placed_people.dispatching(self)

func drop(owner: Object, session: String, id: int, task: String) -> bool:
	if not _can_remove(owner,session,id): return false
	var q: RefCounted = _instances[id]
	var s: Dictionary = q.state.tasks.get(task,{})
	if q.state.has("transfer") or rewards.active.has(id) or not q.state.closing.is_empty() or q.definition.model.resources.has(task) or q.definition.model.has("endings"): return false
	if s.is_empty() or s.dropped or s.next>0 or not s.claim.is_empty() or not q.state.fault.is_empty(): return false
	s.dropped = true
	s.on = false
	if q.definition.model.tasks[q._index[task]].has("cast_event"): casts.watch(q,q._index[task],false)
	q.rebuild()
	if q.wake.is_empty(): _awake.erase(id)
	_detach(q)
	sites.remove(id)
	sites.register(q)
	return true

## End-of-lifetime handoff only. No completion, rewards or tombstone implied.
func release(owner: Object, session: String, id: int) -> bool:
	if core().factions.membership.recruitment.active.has(id): return false
	if not _can_remove(owner,session,id): return false
	var q: RefCounted = _instances[id]
	if not q.state.fault.is_empty() or q.state.resume>=0 or not q.state.closing.is_empty() or not q.state.links.is_empty() or _parents.has(id): return false
	for clock: Dictionary in q.state.clocks.values():
		if clock.status=="expired": return false
	if q.definition.model.has("rewards") or q.definition.model.has("endings") or q.definition.model.has("cleanup"): return false
	for s: Dictionary in q.state.tasks.values():
		if not s.claim.is_empty() or not s.receipts.is_empty(): return false
	if not sites.release_members(q): return false
	book.index_instance(q,false)
	_detach(q,true)
	core().placed_people.release_generated(q)
	sites.remove(id)
	journal.revision += 1
	index_politics(q,false)
	casts.register(q,false)
	index_giver(q,false)
	_instances.erase(id)
	for actor in _talk.keys():
		if _talk[actor].instance==id:
			_talk.erase(actor)
			core().conversation.quest_changed(actor)
	core().conversation.retire_quest(id)
	_awake.erase(id)
	return true

func now() -> int:
	return core().calendar.committed_ms(scope)

func service_binding() -> Dictionary:
	return {"role":"quest-runtime","owner":"QUEST","lifetime":"session","ready":true,"required":true,"provider":self,
		"random_purposes":["quest"],"rest_participant":{"id":"quest-runtime","version":1,"required":true,"fallback":"block","roles":["guard"]}}

func rest_current(session: String, version: int) -> bool:
	return version==1 and book.session==session and core().gates.session==session

func rest_query(_packet: Dictionary) -> Dictionary:
	return {"kind":"allowed","reason":"complete","revision":book.revision,"cutoff":-1}

func authorize_talk(owner: Object, session: String, instance: int, actor: String, exception: String, greeting: String) -> bool:
	if owner!=core().provider or scope!=session or not current() or not _instances.has(instance): return false
	var q: RefCounted = _instances[instance]
	if not q.state.closing.is_empty() or actor not in q.state.actors.values() or exception not in ["","temporary","hard","both"] or greeting.length()>512: return false
	var data := {"id":"quest/"+str(instance)+"/"+actor,"instance":instance,"except":exception,"greeting":greeting}
	if _talk.get(actor)!=data:
		_talk[actor] = data
		core().conversation.quest_changed(actor)
	return true

func talk_context(session: String, actor: String) -> Dictionary:
	if session!=scope or not current() or not _talk.has(actor): return {}
	var row: Dictionary = _talk[actor]
	if not _instances.has(row.instance) or not _instances[row.instance].state.closing.is_empty(): return {}
	return row.duplicate()

# The journal already authorizes these clocks for display. No task,
# participant, undisclosed resource or offer is projected by dialogue.
func talk_topics(session: String, instance := 0, news := false) -> Dictionary:
	var rows := {}
	if session!=scope or not current(): return rows
	for topic in social.retained.values():
		if instance==0 or instance==topic.instance: rows[topic.id] = topic.duplicate(true)
	for id: int in ([instance] if instance!=0 else _instances.keys()):
		if not _instances.has(id): continue
		var q: RefCounted = _instances[id]
		if not q.state.closing.is_empty(): continue
		var topic_spec: Dictionary = q.definition.model.get("dialogue",{})
		if not topic_spec.is_empty() and q.state.locals[topic_spec.when]:
			var actor: String = q.state.actors[topic_spec.person]
			var name: String = core().placed_people.quest_name(scope,actor)
			var topic := "clue/%d/dialogue.%s"%[id,topic_spec.person]
			var msg: String = topic_spec.rumor if news else topic_spec.info
			var entry := Words.earn(self,q,msg,topic+"/"+msg)
			if name!="" and not entry.is_empty():
				rows[topic] = {"id":topic,"instance":id,"due":0,"label":name,"answer":entry.fallback,"retained":Words.retain(self,q.definition,entry)}
		for role: String in q.state.clues:
			var clue: Dictionary = q.state.clues[role]
			var fact := Words.resource(self,q,role)
			if fact.is_empty() or clue.entity.id!=fact.id: continue
			var topic := "clue/%d/%s"%[id,role]
			rows[topic] = {"id":topic,"instance":id,"due":0,"label":clue.entity.name,
				"answer":Words.historical(self,q.definition,clue.entry,Words.locale(self)),"retained":Words.retain(self,q.definition,clue.entry)}
		for row in deadlines(id):
			if row.status!="running" or row.remaining<=0: continue
			var meta: Dictionary = q.definition.metadata
			var key := "clock/%d/%s"%[id,row.clock]
			rows[key] = {"id":key,"instance":id,"clock":row.clock,"due":row.due,
				"label":Words.title(self,q.state.definition,meta.name if meta.title.is_empty() else meta.title),"answer":row.text,"retained":row.retained}
	return rows

func deadlines(id: int) -> Array:
	if not current() or not _instances.has(id): return []
	return book.visible(_instances[id],now())

func recovery(id: int) -> Dictionary:
	if _cleanup.has(id): return _cleanup[id].duplicate(true)
	if _instances.has(id): return _instances[id].state.fault.duplicate(true)
	return {}

func outcome(id: int) -> Dictionary:
	return _outcomes.get(id,{}).duplicate(true)

func latest(definition: String) -> Dictionary:
	return outcome(_latest.get(definition,0))

func present_journal() -> Dictionary:
	if messages.deferred(): return {"ok":messages.reopen()}
	return journal.open()

func abandon(owner: Object, session: String, id: int, operation: String) -> bool:
	if operation.is_empty() or not _eligible() or not _can_remove(owner,session,id): return false
	return _abandon(_instances[id],operation)

func can_abandon(q: RefCounted) -> bool:
	var s: Dictionary = q.state
	if not q.definition.model.get("endings",{}).has("abandoned") or not s.closing.is_empty(): return false
	if not s.get("transfer",{}).is_empty() or rewards.active.has(s.instance) or episodes.attempts.has(s.instance) or s.fault.get("kind")=="uncertain" or q.pending_expiry() or not s.deferred.is_empty(): return false
	if s.resume>=0 and s.fault.is_empty(): return false
	for task: Dictionary in s.tasks.values():
		if not task.receipts.is_empty() or task.get("retry")=="uncertain": return false
	return ports.disposition(s.instance)

func _abandon(q: RefCounted, operation: String, explicit := false) -> bool:
	var s: Dictionary = q.state
	if not can_abandon(q) or (not s.fault.is_empty() and not explicit): return false
	if not q.begin_end("abandoned",operation,""): return false
	if not s.fault.is_empty():
		episodes.resolve(s.instance)
		messages.pending.erase(s.instance)
		s.resume = -1
		for task: Dictionary in s.tasks.values():
			task.claim = {}
			task.next = 0
			task.erase("retry")
	q.rebuild()
	_wake(s.instance)
	return true

func continuations(q: RefCounted) -> void:
	var s: Dictionary = q.state
	if not s.closing.is_empty() or not s.fault.is_empty(): return
	for op in s.links.keys():
		var link: Dictionary = s.links[op]
		if link.result.is_empty(): continue
		if link.result=="activation_failed":
			episodes.suspend(q,{"kind":"activation_failed","operation":op})
			return
		var branch: int = link.args.size()-1 if link.result=="unavailable" else 2 if link.result=="success" else 3
		s.locals[link.args[branch].value] = true
		_parents.erase(link.child)
		if s.fault.get("operation")==op: episodes.resolve(s.instance)
		s.links.erase(op)

func _release_links(q: RefCounted) -> bool:
	var s: Dictionary = q.state
	for op in s.links.keys():
		var link: Dictionary = s.links[op]
		if link.mode=="@quest:link" and link.args[1].value=="cancel" and link.result.is_empty():
			if link.child==0:
				_links.erase(link.order)
				_finish(link.order,"withdrawn")
			elif not _abandon(_instances[link.child],op):
				episodes.suspend(q,{"kind":"cancel_refused","operation":op})
				return false
		_links.erase(link.order)
		_parents.erase(link.child)
		s.links.erase(op)
	return true

func _commit_end(q: RefCounted) -> void:
	if not q.state.get("transfer",{}).is_empty() or rewards.active.has(q.state.instance) or not deaths.settled(q): return
	var ending: String = q.definition.model.get("endings",{}).get(q.state.closing.status,{}).get("message","")
	var summary := {}
	if ending!="":
		summary = Words.earn(self,q,ending,q.state.closing.operation)
		if summary.is_empty():
			episodes.suspend(q,{"kind":"resource_unavailable"})
			return
	var s: Dictionary = q.state
	var id: int = s.instance
	var model: Dictionary = q.definition.model
	var status: String = s.closing.status
	var contact: RefCounted = core().factions.membership.recruitment
	if not contact.settle(self,q):
		_awake.erase(id)
		return
	if not _release_links(q): return
	if "members" not in q.definition.model.get("cleanup",[]) and not sites.release_members(q): return
	var msg: String = model.get("endings",{}).get(status,{}).get("message","")
	var title: String = q.definition.metadata.title
	if title.is_empty(): title = q.definition.metadata.name
	# Identical definition, same locked ticket. Share only the signature
	# already retained with the previous historical outcome.
	var signature: String = _outcomes[_latest[s.definition]].signature if _latest.has(s.definition) else Reconstruction.fingerprint(q.definition)
	var record := {"instance":id,"definition":s.definition,"status":status,"timestamp":now(),"message":msg,
		"title":title,"entries":s.journal.map(func(key): return s.earned[key].fallback),"earned":s.earned.duplicate(true),"final_entry":summary,
		"summary":title if msg.is_empty() else summary.fallback,"journal":s.journal.duplicate(),
		"giver":s.giver,"faction":s.faction,"activated":s.activated,"signature":signature}
	# Retain the deadline decision as part of the outcome, without the
	# scheduler, notifications or completed task graph.
	if not s.clocks.is_empty(): record.deadlines = s.clocks.duplicate(true)
	if s.has("guild"): record.guild = s.guild.duplicate(true)
	social.outcome(q,status)
	_outcomes[id] = record
	rewards.published(id)
	_latest[s.definition] = id
	if not s.fault.is_empty(): episodes.resolve(id)
	s.terminal = true
	book.index_instance(q,false)
	_detach(q,true)
	core().placed_people.release_generated(q)
	sites.remove(id)
	journal.revision += 1
	index_politics(q,false)
	casts.register(q,false)
	index_giver(q,false)
	_instances.erase(id)
	for actor in _talk.keys():
		if _talk[actor].instance==id:
			_talk.erase(actor)
			core().conversation.quest_changed(actor)
	core().conversation.retire_quest(id)
	contact.acknowledge(self,id,status)
	_awake.erase(id)
	if _parents.has(id):
		var ref: Dictionary = _parents[id]
		_instances[ref.parent].state.links[ref.operation].result = status
		_wake(ref.parent)
	var steps: Array = model.get("cleanup",[])
	if not steps.is_empty(): _cleanup[id] = {}
	var session := scope
	if _observer!=null:
		var observer: Object = _observer.get_ref()
		if observer!=null and observer.has_method("quest_ended") and observer.quest_ended(record.duplicate(true))!=true and session==scope:
			_diagnose("finalization","observer_failed",s.definition,id,q.definition.source,{"kind":"committed"})
			core().diagnostic.emit("QUEST observer failed after ending "+str(id))
	if scope==session and _cleanup.has(id): _clean(id,q.definition)

func deliver(op: Dictionary, reconcile: bool) -> Dictionary:
	if not _operation.is_empty(): return {}
	_operation = op
	var response: Dictionary = ports.effect(op.duplicate(true),reconcile)
	_operation = {}
	return response

func authorizes_disclosure(op: Dictionary) -> bool:
	if not _busy or not current() or self!=core().quests or core().saves.current_character()!=_character: return false
	if op.is_empty() or op!=_operation or op.get("session")!=scope: return false
	if op.get("owner")=="site": return _cleanup.has(op.instance) and _outcomes.has(op.instance)
	if op.get("command")!="@quest:reveal" or not _instances.has(op.instance): return false
	var q: RefCounted = _instances[op.instance]
	if q.state.resume<0 or not q.state.sites.has(op.place): return false
	var task: Dictionary = q.definition.model.tasks[q.state.resume]
	var cursor: Dictionary = q.state.tasks[task.id]
	var command: Dictionary = task.commands[cursor.next]
	return command.id==op.command and command.args[0].value==op.place and op.id==q.operation_id(task.id,cursor.run,cursor.next)

func _clean(id: int, source := {}) -> void:
	var prior: Dictionary = _cleanup[id]
	if source.is_empty():
		# Existing obligations use the locked definition even if a different
		# handler in the original plan is no longer available.
		var read := Catalog.read(_registry,_ticket,"definition",_outcomes[id].definition)
		if not read.ok:
			episodes.attempts.erase(id)
			return
		source = read.value
	var step: int = prior.get("step",0)
	while step<source.model.cleanup.size():
		var owner: String = source.model.cleanup[step]
		var key := "cleanup-%d/%d"%[id,step]
		var op := {"instance":id,"session":scope,"id":key,"owner":owner}
		_operation = op
		var result: Dictionary = ports.cleanup(op.duplicate(),prior.get("kind")=="uncertain")
		_operation = {}
		if not current() or scope!=op.session: return
		var kind := Ports.decision(op,result)
		if kind!="committed":
			episodes.cleanup(id,{"step":step,"operation":key,"kind":kind,"owner":owner,
				"span":source.spans["cleanup:"+owner]},prior,source.source)
			return
		if not prior.is_empty():
			episodes.resolve(id)
			prior = {}
		step += 1
	journal.revision += 1
	_cleanup.erase(id)

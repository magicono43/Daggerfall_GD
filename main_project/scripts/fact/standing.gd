extends RefCounted
## Character-local facts. DATA owns the hierarchy, TIME assigns occurrences.
const Catalog = preload("res://scripts/fact/catalog.gd")
const Clock = preload("res://scripts/time/calendar.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const INTERVAL := 112*Clock.DAY
const GROUPS := ["commoners","merchants","scholars","nobility","underworld"]
const VERSION := "standing-native-v6"
const Native = preload("res://scripts/fact/membership_native.gd")
const RECORD := "base/standing"
signal changed(result: Dictionary)
signal relationship_changed(result: Dictionary)
signal reaction_targets(targets: Dictionary)
const Routes = preload("res://scripts/fact/propagation.gd")
const Links = preload("res://scripts/fact/relationships.gd")
const Politics = preload("res://scripts/fact/politics.gd")
signal political_changed(result: Dictionary)
var politics := Politics.new()
var _press: RefCounted
var _links := Links.new()
var _core: WeakRef
var _scope := ""
var _ticket := -1
var _values := {}
var _social := {}
var _reaction := 0
var _exempt := {}
var _pending := {}
var _serial := 0
var _restoring := {}
var _busy := false
var _magic: WeakRef
var _law: WeakRef
var revision := 0
var boundary := 0
var membership := preload("res://scripts/fact/membership.gd").new(self)
var normalization := Clock.MAX
var next_ms: int:
	get:
		var fact := mini(politics.market.next_ms,mini(normalization,mini(membership.expires,membership.recruitment.next_ms)))
		return mini(mini(fact,politics.drift),mini(politics.diplomacy,_press.next_ms if _press!=null else Clock.MAX))

func _init(core: RefCounted) -> void: _core = weakref(core)

func retire(_session: String) -> void:
	_scope = ""
	_ticket = -1
	_values.clear()
	_social.clear()
	_exempt.clear()
	_pending.clear()
	_serial = 0
	_reaction = 0
	_restoring = {}
	_busy = false
	revision = 0
	boundary = 0
	normalization = Clock.MAX
	membership.retire()
	_magic = null
	_law = null
	_links = Links.new()
	politics = Politics.new()
	_press = null
	for event in [changed,relationship_changed,reaction_targets,political_changed]:
		for link in event.get_connections(): event.disconnect(link.callable)

static func fail(reason := "Current faction context required.") -> Dictionary:
	return {"ok":false,"kind":"unavailable","reason":reason}

func current(scope: String) -> bool:
	var c: RefCounted = _core.get_ref()
	return c!=null and scope!="" and scope==_scope and c.session_matches(scope) and c.actors.definitions.content_ticket()==_ticket

func _read(kind: String, key: Variant = "") -> Dictionary:
	return Catalog.read(_core.get_ref().actors.definitions,_ticket,kind,key)

func _schedule(count: int) -> void:
	boundary = count
	normalization = (count+1)*INTERVAL if count<Clock.MAX/INTERVAL else Clock.MAX

static func creation(choices: Dictionary, aliases: Dictionary) -> Dictionary:
	var origin: Dictionary = choices.get("origin",{})
	var career: Dictionary = choices.get("custom_career",{}).get("reputation",{})
	var groups := {}
	for i in GROUPS.size(): groups[str(i)] = int(career.get(GROUPS[i],0))
	for target: String in origin.get("social",{}):
		var key := target.trim_prefix("classic.social:")
		if not key.is_valid_int() or int(key)<0 or int(key)>10 or target!="classic.social:"+str(int(key)): return fail("Unknown social target "+target)
		groups[key] = groups.get(key,0)+int(origin.social[target])
	# Captured sums are identity checks only. Never replay them on restore.
	for target: String in origin.get("factions",{}):
		if not target.begins_with("classic.faction:") or not aliases.has(target.trim_prefix("classic.faction:")): return fail("Missing biography faction "+target)
	return {"ok":true,"social":groups,"reaction":int(origin.get("modifiers",{}).get("reaction_modifier",0))}

## CORE calls this only on an authenticated fresh baseline before ITEM or MAGIC.
## Stage private values. Bind exposes them only when session readiness succeeds.
func initialize_created(owner: Object, ticket: Dictionary, choices: Dictionary, effects: Array) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner==null or owner!=c.provider or c.ticket()!=ticket or c.snapshot().phase!="baseline" or _scope!="" or not _values.is_empty(): return fail()
	_ticket = c.actors.definitions.content_ticket()
	var data := _read("initial")
	if not data.ok or not _links.prepare(c.actors.definitions,_ticket): return fail()
	var checked := creation(choices,data.aliases)
	if not checked.ok: return checked
	var totals := {}
	for effect in effects:
		var alias: String = effect.target.trim_prefix("classic.faction:")
		var id: String = data.aliases.get(alias,"")
		if id=="" or id!=effect.id or not effect.amount is int: return fail("Invalid biography faction binding.")
		var plan := Routes.plan(_links,data.values,id,effect.amount,effect.policy)
		if not plan.ok: return fail(plan.reason)
		for target in plan.results: data.values[target] = plan.results[target].new
		totals[effect.target] = totals.get(effect.target,0)+effect.amount
	if totals!=choices.origin.factions: return fail("Incomplete biography standing.")
	_values = data.values
	return {"ok":true}

func bind(scope: String, restoring: bool, services: Array) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if c.gates.session!=scope or scope=="" or not _restoring.is_empty(): return fail()
	for service: Dictionary in services:
		if not service.get("ready",false) or service.get("lifetime")!="session": continue
		if service.get("owner")=="MAGIC" and service.get("reaction_groups")==true:
			if _magic!=null or not service.provider.has_method("reaction_group"): return fail()
			_magic = weakref(service.provider)
		if service.get("owner")=="LAW" and service.get("calendar_activity")=="sentence":
			if _law!=null: return fail()
			_law = weakref(service.provider)
	if not membership.bind(services): return fail("Missing or ambiguous membership context.")
	_press = c.conversation.press
	if restoring:
		return {"ok":true} if current(scope) and politics.bind(self,c,scope,true) and boundary==int(c.calendar.query().timestamp)/INTERVAL else fail("Incoherent restored standing.")
	if _scope!="": return fail()
	_ticket = c.actors.definitions.content_ticket()
	var data := _read("initial")
	var actor: Dictionary = c.actors.standing_inputs(scope,c.player_actor)
	if not data.ok or not actor.ok: return fail("Faction definitions or character inputs unavailable.")
	var inputs := creation(actor.choices,data.aliases)
	if not inputs.ok: return inputs
	_social = inputs.social
	_reaction = inputs.reaction
	_scope = scope
	if actor.choices.has("origin"):
		if _values.is_empty() or _links._ticket!=_ticket: return fail("Created standing baseline missing.")
	else:
		if not _links.prepare(c.actors.definitions,_ticket): return fail()
		_values = data.values
	_exempt = data.exempt
	_schedule(int(c.calendar.query().timestamp)/INTERVAL)
	_busy = true
	var initialized := politics.bind(self,c,scope,false)
	_busy = false
	if not initialized: return fail("Political assignments unavailable.")
	revision = 1
	return {"ok":true}

func standing(scope: String, id: String) -> Dictionary:
	if not current(scope): return fail()
	if id=="": return {"ok":true,"kind":"unaffiliated"}
	if not _values.has(id): return fail()
	return {"ok":true,"kind":"standing","target":id,"value":_values[id],"revision":revision}

func _commit(id: String, amount: int, absolute: bool) -> Dictionary:
	var old: int = _values[id]
	# The useful delta never exceeds the width of the standing range.
	var value := clampi(amount if absolute else old+clampi(amount,-200,200),-100,100)
	_values[id] = value
	if old!=value: revision += 1
	return {"ok":true,"target":id,"previous":old,"new":value,"actual":value-old}

func _writable(owner: Object, scope: Variant) -> bool:
	var c: RefCounted = _core.get_ref()
	return owner!=null and owner==c.provider and not _busy and not membership.busy and scope is String and current(scope) and c.gates.ready and not c.busy() and not c._save_capture and not c.calendar.committing() and not c.calendar.pending()

func regional(scope: String, area: String) -> Dictionary:
	if not current(scope) or politics.rules.is_empty(): return fail()
	var clock: RefCounted = _core.get_ref().calendar
	var result := politics.regional(area,clock.committed_ms(scope),not clock.pending())
	result.session = scope
	result.ticket = _ticket
	return result

func political(scope: String,id: String) -> Dictionary:
	return politics.view(id) if current(scope) else fail()

func relationship(scope: String, first: String, second: String) -> Dictionary:
	return _links.inspect(first,second) if current(scope) else fail()

func common(scope: String, first: String, second: String) -> Dictionary:
	return _links.common(first,second) if current(scope) else fail()

func transition(owner: Object, request: Dictionary) -> Dictionary:
	if not _writable(owner,request.get("session")): return fail("Unauthorized or busy relationship transition.")
	if request.get("action")=="declare" and not politics.rulers.has_all([request.get("first"),request.get("second")]): return fail("Active provinces required.")
	_busy = true
	var outcome := _links.transition(request,politics.period)
	if outcome.get("changed",false):
		if request.action in ["declare","peace"]:
			politics.by_region = Politics.Regions.war_index(_links.wars,politics.rules.regional.geography)
			politics.revision += 1
		relationship_changed.emit(outcome.duplicate(true))
	_busy = false
	return outcome

func _notify(results: Dictionary) -> void:
	var affected := {}
	for id in results:
		if results[id].actual!=0: affected[id] = true
	if affected.is_empty(): return
	# A single invalidation pass even for a large subtree.
	reaction_targets.emit(affected.duplicate())
	for id in affected: changed.emit(results[id].duplicate())

# Share the CORE sequence allocator at intake. A saved packet may
# reconcile only its own outstanding change, never a later sequence.
func quest_change(r, op: Dictionary, reconcile: bool) -> Dictionary:
	var c = _core.get_ref()
	if c.quests!=r or not r.rewards.authorized(op) or op.entry.verb!="standing": return {}
	var packet: Dictionary = op.packet
	if packet.session!=_scope or packet.target!=op.target or packet.amount!=op.entry.delta or packet.mode!="delta" or packet.policy!=op.entry.policy: return {}
	if reconcile and _pending.get(packet.sequence,{}).get("request")!=packet: return {"ok":false,"kind":"absent"}
	if not reconcile and packet.sequence!=_serial+1: return {}
	var response := change(c.provider,packet)
	if response.ok: response.committed = true
	return response

func change(owner: Object, request: Dictionary) -> Dictionary:
	if not _writable(owner,request.get("session")): return fail()
	var routed := request.has("policy")
	if request.size()!=(8 if routed else 6) or not request.get("amount") is int or not request.get("revision") is int or not request.get("sequence") is int or not request.get("target") is String or request.get("mode") not in ["delta","set"]: return fail()
	if routed and (not request.policy is String or not request.get("graph_revision") is int): return fail()
	var n: int = request.sequence
	if _pending.has(n):
		return _pending[n].result.duplicate(true) if _pending[n].request==request else fail("Conflicting consequence.")
	if n<=0 or n!=_serial+1 or revision!=request.revision or not _values.has(request.target) or (routed and request.graph_revision!=_links.revision): return fail("Obsolete or unavailable consequence.")
	_busy = true
	var id: String = request.target
	var results := {}
	if not routed or request.policy=="direct":
		results[id] = _commit(id,request.amount,request.mode=="set")
	else:
		var plan := Routes.plan(_links,_values,id,request.amount,request.policy,request.mode=="set")
		if not plan.ok:
			_busy = false
			return fail(plan.reason)
		results = plan.results
		var dirty := false
		for target in results:
			_values[target] = results[target].new
			if results[target].actual!=0: dirty = true
		if dirty: revision += 1
	var result: Dictionary = results.get(id,{"ok":true,"target":id,"previous":_values[id],"new":_values[id],"actual":0}).duplicate()
	result["results"] = results
	_serial = n
	_pending[n] = {"request":request.duplicate(),"result":result}
	_notify(results)
	_busy = false
	return result.duplicate(true)

func acknowledge(owner: Object, scope: String, sequence: Variant) -> bool:
	return owner!=null and owner==_core.get_ref().provider and not _busy and current(scope) and sequence is int and _pending.erase(sequence)

func plan(instant: int) -> Dictionary:
	var phase := "standing"
	if instant!=normalization and instant!=membership.expires and instant!=membership.recruitment.next_ms:
		if _press!=null and instant==_press.next_ms: phase = "expiry"
		elif instant==politics.drift: phase = "power"
		elif instant==politics.diplomacy: phase = "diplomacy"
		else: phase = "market-"+str(politics.market.cursor())
	return {"kind":"due","timestamp":instant,"revision":politics.revision,
		"occurrence":"fact-%s-%d-%d-%d-%d"%[phase,instant,_ticket,_links.revision,boundary]}

func matches(p: Dictionary) -> bool:
	if not current(p.get("session","")) or next_ms==Clock.MAX or p.get("timestamp")!=next_ms: return false
	var due := plan(next_ms)
	return p.get("revision")==due.revision and p.get("occurrence")==due.occurrence

func apply_due(p: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if _busy or not matches(p) or not c.timed_effects._due_authorized(p,false) or c.calendar.query().timestamp!=next_ms: return false
	if not p.occurrence.begins_with("fact-standing-"):
		if p.occurrence.begins_with("fact-expiry-"):
			_press.expire(p.timestamp)
			return true
		_busy = true
		var settled := politics.apply(self,c,p)
		_busy = false
		return settled
	var operation: Dictionary = c.calendar.scheduler.operation
	var skip: bool = _law!=null and _law.get_ref()!=null and operation.owner.get_ref()==_law.get_ref() and operation.request.get("owner")=="sentence" and operation.reason=="sentence"
	_busy = true
	var instant: int = p.timestamp
	membership.expire(instant)
	membership.recruitment.due(instant)
	var normalize := normalization==instant
	if normalize: _schedule(boundary+1)
	if normalize and not skip:
		var changes := {}
		for id in _values:
			if _values[id]==0 or _exempt.has(id): continue
			changes[id] = _commit(id,-signi(_values[id]),false)
		_notify(changes)
	_busy = false
	return true

func reaction(scope: String, speaker: Dictionary) -> Dictionary:
	if not current(scope) or not speaker.get("ok",false): return fail()
	if not speaker.get("id") is String or not N.integer(speaker.get("social",-1),-1,10): return fail()
	var id: String = speaker.id
	if speaker.get("kind")!=("unaffiliated" if id=="" else "affiliated"): return fail()
	var context := _read("reaction",id) if id!="" else {}
	if not context.get("ok",false) and speaker.get("kind")!="unaffiliated": return fail()
	var group: int = context.get("opening_social",speaker.get("social",-1))
	var live := 0
	if group>=0 and _magic!=null:
		if _magic.get_ref()==null: return fail()
		var result: Variant = _magic.get_ref().reaction_group(scope,group)
		if not result is Dictionary or result.get("ok")!=true or not Clock.integer(result.get("amount"),-2147483648,2147483647) or not current(scope): return fail()
		live = result.amount
	var target: String = context.get("opening","")
	var base: int = _values.get(target,0)
	var social: int = _social.get(str(group),0)
	return {"ok":true,"target":target,"organization":context.get("organization",""),"group":group,
		"standing":base,"social":social,"biography":_reaction,"live":live,
		"value":base+_reaction+social+live,"revision":revision}

func qualify(scope: String, provider: String) -> Dictionary:
	return membership.qualify(scope,provider)

func qualification_current(result: Dictionary) -> bool:
	return result.get("kind") in ["member","nonmember"] and result.get("provider") is String and result==qualify(_scope,result.provider)

func restore_quest_work(owner: Object,packet: Dictionary,work: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner!=c.quests.persistence or not c.reconstruction.participant_current(owner,packet) or packet.phase!="early": return false
	if _restoring!=packet.ticket or work.graph!=_links.revision or not _pending.is_empty(): return false
	_serial = work.serial
	revision = work.revision
	for key in work.pending:
		var row: Dictionary = work.pending[key]
		row.request.session = _scope
		_pending[int(key)] = row
	for key in work.active: membership.recruitment.active[int(key)] = work.active[key]
	for key in work.queued: membership.recruitment.queued[int(key)] = work.queued[key]
	return true

func native_quest_work() -> Dictionary:
	var pending := {}
	for id in _pending: pending[str(id)] = _pending[id]
	var recruitment: RefCounted = membership.recruitment
	return {"serial":_serial,"revision":revision,"graph":_links.revision,"pending":pending,
		"active":recruitment.active.duplicate(),"queued":recruitment.queued.duplicate()}

func _unsafe_capture() -> bool:
	# The stock MAGIC reaction is derived solely from saved ITEM and CHAR
	# facts. A different provider still needs its own native contract.
	var external: bool = _magic!=null and _magic.get_ref()!=_core.get_ref().timed_effects
	return _busy or not politics.market.pending.is_empty() or external or membership.busy or membership.orders.unsettled() or membership.recruitment._dispatching

# Settled pending claims have a required QUEST join in format 2.
func native_busy() -> bool:
	return _unsafe_capture()

func capture_blocked() -> bool:
	var r: RefCounted = membership.recruitment
	return _unsafe_capture() or not _pending.is_empty() or not r.queued.is_empty() or not r.active.is_empty()

func save_revision(_session: String) -> String:
	return str([revision,_links.revision,politics.revision,politics.market.revision,boundary,_serial,_pending.size(),_busy,membership.revision,membership.recruitment.version])

func save_capture(request: Dictionary) -> Dictionary:
	if not current(request.session) or not _core.get_ref()._save_capture or _unsafe_capture(): return fail("Unsettled standing or unsupported live reaction provider.")
	return {"ok":true,"payload":{"schema":VERSION,"actor":_core.get_ref().player_actor,"values":_values.duplicate(),"social":_social.duplicate(),"reaction":_reaction,"boundary":boundary,"membership":Native.capture(membership),"politics":_links.capture(),"government":politics.capture(),"press":news_digest(_press.entries)}}

# Cross-owner capture coherence, only for still published facts.
static func news_digest(rows: Array) -> String:
	return JSON.stringify(rows,"",true).sha256_text()

func save_validate(p: Dictionary) -> Dictionary:
	var result := _validate_payload(p)
	if not result.ok: result.kind = "invalid_standing"
	return result

func _validate_payload(p: Dictionary) -> Dictionary:
	if p.size()!=10 or not p.get("press") is String or p.press.length()!=64 or not p.get("actor") is String or p.actor.is_empty() or p.get("schema")!=VERSION or not p.get("values") is Dictionary or not p.get("social") is Dictionary or not N.integer(p.get("reaction"),-1000000,1000000) or not N.integer(p.get("boundary"),0,Clock.MAX/INTERVAL): return fail("Invalid standing payload.")
	var defs: RefCounted = _core.get_ref().actors.definitions
	var data := Catalog.read(defs,defs.content_ticket(),"initial")
	if p.get("membership") is Dictionary and p.membership.get("houses") is Dictionary and p.membership.houses.values().any(func(row):return row is Dictionary and row.get("used")==false): return fail("Pending housing requires an ECON allocation provider.")
	if not Links.new().validate_candidate(defs,p.get("politics")): return fail("Incompatible relationships or war participants.")
	var context: Dictionary = {"ok":true,"rules":politics.rules} if _ticket==defs.content_ticket() and not politics.rules.is_empty() else Catalog.read(defs,defs.content_ticket(),"simulation")
	if not context.ok or not Politics.new().restore(p.get("government"),context.rules,p.politics.wars,_core.get_ref().regional_market): return fail("Incompatible political policy, ruler or power.")
	if not Native.valid(defs,p.get("membership")): return fail("Check guild definitions, ranks, invitations and retained rewards in both sets.")
	if not data.ok or not data.values.has_all(p.values.keys()): return fail("Incompatible faction set. Restore the required faction definitions.")
	for id in data.values:
		if not p.values.has(id) and data.initialize.has(id): continue
		if not N.integer(p.values.get(id),-100,100): return fail("Missing or invalid standing for "+id)
	for i in GROUPS.size():
		if not p.social.has(str(i)): return fail()
	for k: String in p.social:
		if not k.is_valid_int() or str(int(k))!=k or not N.integer(int(k),0,10) or not N.integer(p.social[k],-2000000,2000000): return fail()
	return {"ok":true}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var time: String = payloads.get("base/time",{}).get("timestamp","")
	var saved: Dictionary = payloads[RECORD]
	if not time.is_valid_int() or int(time)/INTERVAL!=saved.boundary: return fail("Inconsistent standing boundary.")
	var actors: Dictionary = payloads.get("base/character",{})
	var player: Dictionary = actors.get("records",{}).get(actors.get("player",""),{}).get("record",{})
	if saved.actor!=actors.get("player") or not player.has("choices"): return fail("Missing character.")
	var defs: RefCounted = _core.get_ref().actors.definitions
	var data := Catalog.read(defs,defs.content_ticket(),"initial")
	if not data.ok: return fail()
	if saved.press!=news_digest(payloads.get("base/placed",{}).get("news",[])): return fail("Inconsistent political news.")
	var sim := Catalog.read(defs,defs.content_ticket(),"political-policy")
	if not sim.ok or int(time)/(Clock.DAY*sim.policy.week)!=saved.government.week or int(time)/(Clock.DAY*sim.policy.period)!=saved.government.period: return fail("Inconsistent political boundary.")
	if saved.government.market.get("day",int(time)/Clock.DAY)!=int(time)/Clock.DAY: return fail("Inconsistent market day.")
	if not Native.valid(defs,saved.membership,int(time)): return fail("Inconsistent membership dates.")
	var inputs := creation(player.choices,data.aliases)
	if not inputs.ok or inputs.reaction!=saved.reaction or not N.equal_input(inputs.social,saved.social): return fail("Incompatible character standing inputs.")
	return {"ok":true}

func consequences(p: Dictionary, locale: String) -> Array:
	var defs: RefCounted = _core.get_ref().actors.definitions
	var notices := []
	for field in ["members","inactive"]:
		for row in p.membership[field].values():
			if not Native.dormant(defs,field,row): continue
			var names := {"guild":row.guild+" ("+row.variant+", "+row.set+")"}
			var line := preload("res://scripts/save/presentation.gd").text(defs,locale,"guild.inactive","{guild:string:plain} cannot be restored with the current guild definitions. Your rank is retained, but membership and benefits will be inactive.",names,"hud")
			notices.append({"owner":RECORD,"policy":"inactive-guild-v1","text":line})
	return notices

func save_restore_dependencies(p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[{"participant":"base/character","scope":"character","kind":"actor","id":p.actor}],"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["early","hydrate","link"]} if checked.ok else checked

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail()
	if packet.phase=="early":
		if _scope!="" or not save_validate(packet.payload).ok: return fail()
		_ticket = c.actors.definitions.content_ticket()
		_scope = packet.ticket.scope
		var data := _read("initial")
		_exempt = data.exempt
		for id in data.values: _values[id] = int(packet.payload.values.get(id,data.values[id]))
		for k in packet.payload.social: _social[k] = int(packet.payload.social[k])
		_reaction = int(packet.payload.reaction)
		_schedule(int(packet.payload.boundary))
		if not _links.prepare(c.actors.definitions,_ticket) or not _links.restore(packet.payload.politics): return fail()
		if not politics.restore(packet.payload.government,_links.rules.simulation,_links.wars,c.regional_market): return fail()
		Native.hydrate(membership,packet.payload.membership)
		revision = 1
		_restoring = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet}
	if packet.phase=="hydrate" and packet.ticket==_restoring:
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase=="link" and packet.ticket==_restoring:
		_restoring = {}
		return {"ok":true,"request":packet,"linked":true}
	return fail()

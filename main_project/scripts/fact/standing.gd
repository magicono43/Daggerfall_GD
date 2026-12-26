extends RefCounted
## Character-local facts. DATA owns the hierarchy, TIME assigns occurrences.
const Catalog = preload("res://scripts/fact/catalog.gd")
const Clock = preload("res://scripts/time/calendar.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const INTERVAL := 112*Clock.DAY
const GROUPS := ["commoners","merchants","scholars","nobility","underworld"]
const VERSION := "standing-native-v3"
const Native = preload("res://scripts/fact/membership_native.gd")
const RECORD := "base/standing"
signal changed(result: Dictionary)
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
	get: return mini(normalization,mini(membership.expires,membership.recruitment.next_ms))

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
	for link in changed.get_connections(): changed.disconnect(link.callable)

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
	# rf is propagated. CHAR retains the original intent, including the
	# initiating change, until IMP-062 can resolve the entire consequence.
	for target: String in origin.get("factions",{}):
		if not target.begins_with("classic.faction:") or not aliases.has(target.trim_prefix("classic.faction:")): return fail("Missing biography faction "+target)
	return {"ok":true,"social":groups,"reaction":int(origin.get("modifiers",{}).get("reaction_modifier",0))}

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
	if restoring:
		return {"ok":true} if current(scope) and boundary==int(c.calendar.query().timestamp)/INTERVAL else fail("Incoherent restored standing.")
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
	_values = data.values
	_exempt = data.exempt
	_schedule(int(c.calendar.query().timestamp)/INTERVAL)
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

## The installed CORE entry provider is the trusted direct writer. Scope
## and serial identify a single consequence until its consumer acknowledges.
func change(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner==null or owner!=c.provider or _busy or membership.busy or not current(request.get("session","") if request.get("session") is String else "") or not c.gates.ready or c.busy() or c._save_capture or c.calendar.committing() or c.calendar.pending(): return fail()
	if request.size()!=6 or not request.get("amount") is int or not request.get("revision") is int or not request.get("sequence") is int or not request.get("target") is String or request.get("mode") not in ["delta","set"]: return fail()
	var n: int = request.sequence
	if _pending.has(n):
		return _pending[n].result.duplicate() if _pending[n].request==request else fail("Conflicting consequence.")
	if n<=0 or n!=_serial+1 or revision!=request.revision or not _values.has(request.target): return fail("Obsolete or unavailable consequence.")
	_busy = true
	var result := _commit(request.target,request.amount,request.mode=="set")
	_serial = n
	_pending[n] = {"request":request.duplicate(),"result":result}
	if result.actual!=0: changed.emit(result.duplicate())
	_busy = false
	return result.duplicate()

func acknowledge(owner: Object, scope: String, sequence: Variant) -> bool:
	return owner!=null and owner==_core.get_ref().provider and not _busy and current(scope) and sequence is int and _pending.erase(sequence)

func matches(p: Dictionary) -> bool:
	return current(p.get("session","")) and next_ms!=Clock.MAX and p.get("timestamp")==next_ms and p.get("revision")==boundary+1 and p.get("occurrence")=="fact-"+str(next_ms)

func apply_due(p: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if _busy or not matches(p) or not c.timed_effects._due_authorized(p,false) or c.calendar.query().timestamp!=next_ms: return false
	var operation: Dictionary = c.calendar.scheduler.operation
	var skip: bool = _law!=null and _law.get_ref()!=null and operation.owner.get_ref()==_law.get_ref() and operation.request.get("owner")=="sentence" and operation.reason=="sentence"
	_busy = true
	var instant: int = p.timestamp
	membership.expire(instant)
	membership.recruitment.due(instant)
	if normalization==instant: _schedule(boundary+1)
	if instant==boundary*INTERVAL and not skip:
		for id in _values:
			if _values[id]==0 or _exempt.has(id): continue
			var change_result := _commit(id,-signi(_values[id]),false)
			changed.emit(change_result)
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

func capture_blocked() -> bool:
	var r: RefCounted = membership.recruitment
	return _busy or not _pending.is_empty() or _magic!=null or membership.busy or membership.orders.unsettled() or r._dispatching or not r.queued.is_empty() or not r.active.is_empty()

func save_revision(_session: String) -> String:
	return str([revision,boundary,_serial,_pending.size(),_busy,membership.revision,membership.recruitment.version])

func save_capture(request: Dictionary) -> Dictionary:
	if not current(request.session) or not _core.get_ref()._save_capture or capture_blocked(): return fail("Unsettled standing or unsupported live reaction provider.")
	return {"ok":true,"payload":{"schema":VERSION,"actor":_core.get_ref().player_actor,"values":_values.duplicate(),"social":_social.duplicate(),"reaction":_reaction,"boundary":boundary,"membership":Native.capture(membership)}}

func save_validate(p: Dictionary) -> Dictionary:
	var result := _validate_payload(p)
	if not result.ok: result.kind = "invalid_standing"
	return result

func _validate_payload(p: Dictionary) -> Dictionary:
	if p.size()!=7 or not p.get("actor") is String or p.actor.is_empty() or p.get("schema")!=VERSION or not p.get("values") is Dictionary or not p.get("social") is Dictionary or not N.integer(p.get("reaction"),-1000000,1000000) or not N.integer(p.get("boundary"),0,Clock.MAX/INTERVAL): return fail("Invalid standing payload.")
	var defs: RefCounted = _core.get_ref().actors.definitions
	var data := Catalog.read(defs,defs.content_ticket(),"initial")
	if p.get("membership") is Dictionary and p.membership.get("houses") is Dictionary and p.membership.houses.values().any(func(row):return row is Dictionary and row.get("used")==false): return fail("Pending housing requires an ECON allocation provider.")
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
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail()
	if packet.phase=="hydrate":
		if _scope!="" or not save_validate(packet.payload).ok: return fail()
		_ticket = c.actors.definitions.content_ticket()
		_scope = packet.ticket.scope
		var data := _read("initial")
		_exempt = data.exempt
		for id in data.values: _values[id] = int(packet.payload.values.get(id,data.values[id]))
		for k in packet.payload.social: _social[k] = int(packet.payload.social[k])
		_reaction = int(packet.payload.reaction)
		_schedule(int(packet.payload.boundary))
		Native.hydrate(membership,packet.payload.membership)
		revision = 1
		_restoring = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase=="link" and packet.ticket==_restoring:
		_restoring = {}
		return {"ok":true,"request":packet,"linked":true}
	return fail()

extends RefCounted
## Detached native facts. No dependency on the same-session reconstruction,
## request authority, live UI, subscriptions or saved implementation types.
const RECORD := "base/quest"
const VERSION := "quest-native-v1"
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Catalog = preload("res://scripts/quest/definition_catalog.gd")
const Commands = preload("res://scripts/quest/command_registry.gd")
const Execution = preload("res://scripts/quest/reconstruction.gd")
const Checks = preload("res://scripts/quest/native_checks.gd")
const Limit := 9007199254740991
var _runtime: WeakRef

func _init(r: RefCounted) -> void:
	_runtime = weakref(r)

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_quest","reason":reason.left(1024)}

# Extend the exact JSON integer range only with canonical signed decimals.
# Keys of integer-indexed owner maps are checked by their consuming domain.
static func encode(value: Variant) -> Variant:
	if value is int and (value>Limit or value< -Limit): return {"$int64":str(value)}
	if value is Array: return value.map(encode)
	if value is Dictionary:
		var copy := {}
		for key in value: copy[str(key)] = encode(value[key])
		return copy
	return value

static func unpack(value: Variant, error: Array) -> Variant:
	if value is Dictionary:
		if value.has("$int64"):
			var n: Variant = value["$int64"]
			if value.size()==1 and n is String and n.length()<=20 and n.is_valid_int() and str(int(n))==n and (int(n)>Limit or int(n)< -Limit): return int(n)
			error.append("Noncanonical int64.")
			return null
		for key in value: value[key] = unpack(value[key],error)
	elif value is Array:
		for i in value.size(): value[i] = unpack(value[i],error)
	return value

static func contract(source: Dictionary) -> Dictionary:
	var commands := {}
	for task in source.model.tasks:
		for call in task.commands:
			if not Commands.executable(call): return {}
			commands[call.id] = {"version":call.version,"provider":call.provider}
	return {"fingerprint":Execution.fingerprint(source),"provider":source.source.provider,
		"source":source.source.identity,"format":source.metadata.format,"commands":commands}

func save_revision(scope: String) -> String:
	var r = _runtime.get_ref()
	var c = r.core()
	var w = r.rewards
	var people = c.placed_people
	# Hash current values directly, including edits that leave counts unchanged.
	# Do not serialize the graph on idle ticks or maintain a second owner store.
	var versions := [r.scope,r._ticket,r._serial,r._sequence,r._order,r._elapsed,r._busy,r.book.revision,
		r.episodes.serial,r.episodes.notices,r.journal.revision,r.messages.pending,r._operation,
		r._deliveries,r._flags,r._history,r._outcomes,r._cleanup,r._talk,r.social.serial,
		r.social.offers,r.social.decision,r.social.picker,r.social.policies,r.social.follow,r.social.rumors,r.social.retained,
		w.active,w.post,w.public_lines,w.faults,w.economy.native_sequence(),w._serial,
		c.items.quest.links,c.items.quest.pending,c.items.quest.rewards.held,c.items.quest.rewards.deliveries,
		c.world.crossing._quest_answers,people.generated,people._scoped,people._replacements,
		c.enemies.quest.members,c.enemies.quest.suppressed,c.enemies.quest.actors,
		c.randomness.quest_continuation(scope),c.factions._pending,c.factions._serial,c.factions.revision,c.factions._links.revision,
		c.factions.membership.recruitment.active,c.factions.membership.recruitment.queued]
	for p in r._pending.values(): versions.append([p.input,p.origin,p.depends,p.result])
	for q in r._instances.values(): versions.append(q.state)
	return str(hash(versions))

static func _safe(r, c) -> bool:
	if c.busy() or c.calendar.pending() or c.calendar.committing() or c.world.crossing.busy() or c.travel.active() or c.rest.active(): return false
	if c.casting==null or r.sites._supplying: return false
	if r._busy or not r._operation.is_empty() or not r._choice.is_empty() or not r._confirm.is_empty(): return false
	if not r.episodes.attempts.is_empty() or not r.journal.pending.is_empty() or not r.social.decision.is_empty() or not r.social.picker.is_empty() or r.social.feedback!="": return false
	if not c.enemies.quest.constructing.is_empty() or not c.enemies.quest.unfinished.is_empty(): return false
	var w = r.rewards
	return w._dispatch.is_empty() and w._reply.is_empty() and w._pricing.is_empty() and w.economy.native_sequence()>=0

func collection_boundary(scope: String) -> Dictionary:
	var r = _runtime.get_ref()
	var c = r.core()
	if scope!=c.gates.session:
		return {"ok":false,"kind":"stale_context","reason":"Quest capture session retired."}
	if not c.enemies.quest.parked.is_empty():
		return {"ok":false,"kind":"unsupported_reconstruction","blocker":"quest_parked","reason":"Parked quest actors require detached visit custody."}
	if c.busy() or c.world.crossing.busy() or c.travel.active() or c.rest.active() or r.sites._supplying:
		return {"ok":false,"kind":"unsettled","reason":"Finish the current activity before saving."}
	if r.messages.active<0 or not r._choice.is_empty() or not r._confirm.is_empty() or not r.social.decision.is_empty() or not r.social.picker.is_empty() or not r.journal.pending.is_empty():
		return {"ok":false,"kind":"unsettled","blocker":"quest_state","reason":"Finish the quest interaction before saving."}
	# Only synchronous delivery is allowed to yield an admitted publication.
	# Persistent unsafe actions and unsupported states still need fresh input.
	if (c.casting!=null and c.casting.announcing_release) or r.casts.receiving or r._busy:
		return {"ok":false,"kind":"unsettled","defer":true,"reason":"Finishing quest delivery."}
	if c.casting!=null and (not c.casting.frame_ready() or r.casts.receiving):
		return {"ok":false,"kind":"unsettled","reason":"Finish MAGIC release or impact delivery."}
	if not _safe(r,c):
		return {"ok":false,"kind":"unsettled","reason":"Finish quest delivery, owner activity or interaction."}
	return {"ok":true}

static func _strip_op(op: Dictionary) -> void:
	op.erase("session")
	op.erase("ticket")
	if op.has("packet"): op.packet.erase("session")

static func _transfer(op: Dictionary) -> void:
	for key in ["session","content","generation"]: op.erase(key)

static func _message(m: Dictionary) -> Dictionary:
	return {"quest":m.scope.quest,"message":m.scope.get("message",m.get("key","")),"variant":m.variant,
		"values":m.values,"entities":m.get("entities",{}),"earned":m.scope.get("earned",0)}

func save_capture(request: Dictionary) -> Dictionary:
	var r = _runtime.get_ref()
	var c = r.core()
	if not c._save_capture or c.gates.simulation(): return fail("Missing quest capture fence.")
	var boundary := collection_boundary(request.session)
	if not boundary.ok: return boundary
	var time: Dictionary = c.calendar.capture_payload()
	if not time.ok: return fail("Unsettled TIME.")
	var p := {"schema":VERSION,"identity":request.identity,"clock":time.payload,"state":{}}
	if not r.has_native_state():
		if not c.items.quest.pending.is_empty() or not c.items.quest.rewards.deliveries.is_empty() or not c.factions._pending.is_empty(): return fail("Orphan ITEM or FACT result.")
		if not c.items.quest.rewards.held.is_empty() or not c.items.quest.links.is_empty() or not c.world.crossing._quest_answers.is_empty(): return fail("Orphan owner work.")
		return {"ok":true,"payload":p}
	if not r.current() or request.identity.character!=r._character: return fail("Character or provider retired.")
	var presentations: Dictionary = r.messages.checkpoint()
	var answers: Dictionary = c.world.crossing.native_answers()
	if presentations.is_empty() or not answers.ok: return fail("Unsettled presentation or crossing.")
	var w = r.rewards
	var s := {"serial":r._serial,"sequence":r._sequence,"order":r._order,"elapsed_ns":r._elapsed,
		"episode":r.episodes.serial,"notices":r.episodes.notices,"flags":r._flags,"history":r._history,
		"pending":[],"starts":r._deliveries,"active":[],"outcomes":r._outcomes.values(),"cleanup":r._cleanup,
		"talk":r._talk,"definitions":{},"presentations":presentations.rows,"rng":c.randomness.quest_continuation(request.session),
		"rewards":{"serial":w._serial,"lines":w.public_lines,"work":[],"faults":w.faults},
		"social":{"serial":r.social.serial,"offers":Execution._offers(r.social.offers),"follow":r.social.follow,
			"policies":r.social.policies,"retained":r.social.retained,"rumors":r.social.rumors},
		"economy":w.economy.native_sequence(),"standing":c.factions.native_quest_work(),"items":c.items.quest.native_work(),
		"people":c.placed_people.persistence.quest_work(),"foes":c.enemies.quest.native_bindings(),"answers":answers.rows}
	var used := {}
	for order in r._pending:
		var row: Dictionary = r._pending[order]
		s.pending.append({"order":order,"input":row.input,"origin":row.origin,"depends":row.depends,"result":row.result})
		used[row.input.definition] = row.source
	for q in r._instances.values():
		s.active.append(q.state)
		used[q.definition.id] = q.definition
	for row in s.starts.values():
		if not used.has(row.input.definition): used[row.input.definition] = {}
	for o in s.outcomes:
		if not used.has(o.definition): used[o.definition] = {}
	for offer in s.social.offers.values():
		used[offer.input.definition] = {}
	for id in used:
		var source: Dictionary = used[id]
		if source.is_empty(): source = Catalog.read(r._registry,r._ticket,"definition",id).get("value",{})
		if source.is_empty(): return fail("Missing definition "+id)
		s.definitions[id] = contract(source)
	for id in w.active:
		var work: Dictionary = w.active[id]
		s.rewards.work.append({"instance":id,"post":false,"key":work.key,"branch":work.branch,"sleep":work.sleep,"rows":work.rows.values()})
	for id in w.post:
		s.rewards.work.append({"instance":id,"post":true,"rows":w.post[id].values()})
	# Detach once before stripping transient authorities, never edit owner values.
	p.state = encode(s)
	_disarm(p.state)
	return {"ok":true,"payload":p}

static func _disarm(s: Dictionary) -> void:
	for row in s.pending+s.starts.values():
		row.input.erase("session")
	for state in s.active:
		for task in state.tasks.values():
			if task.claim.has("action"):
				for k in ["incarnation","revision","activation","access"]: task.claim.erase(k)
		if not state.get("transfer",{}).is_empty():
			state.transfer.erase("ticket")
			_transfer(state.transfer.request)
	for row in s.answers.values(): _transfer(row.request)
	for offer in s.social.offers.values():
		for k in ["ticket","session","visit"]: offer.erase(k)
		offer.input.erase("session")
		for field in ["message","refusal"]: offer[field] = _message(offer[field])
	for row in s.social.follow.values(): row.message = _message(row.message)
	for row in s.social.retained.values()+s.social.rumors.values():
		if row.has("retained"): row.retained = _message(row.retained)
	for work in s.rewards.work:
		for row in work.rows:
			if row.has("op"): _strip_op(row.op)
	for row in s.items.escrow.values()+s.items.answers.values(): _strip_op(row.input)
	for row in s.items.handins.values():
		_strip_op(row.op)
		row.result.erase("session")
	for row in s.standing.pending.values(): row.request.erase("session")

func save_validate(p: Dictionary) -> Dictionary:
	if p.size()!=4 or p.get("schema")!=VERSION or not Bundle.identity(p.get("identity")) or not p.get("state") is Dictionary or not p.get("clock") is Dictionary: return fail("Incomplete quest envelope.")
	if p.state.is_empty(): return {"ok":true}
	var errors := []
	var s: Dictionary = unpack(p.state,errors)
	if not errors.is_empty(): return fail(errors[0])
	var c = _runtime.get_ref().core()
	var assembly = c.world._assembly()
	return Checks.new(c.actors.definitions,assembly.layouts if is_instance_valid(assembly) else null).validate(s,p.identity.character,p.clock,contract)

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads[RECORD]
	if p.clock!=payloads.get("base/time") or p.identity.character!=payloads.get("base/world",{}).get("knowledge",{}).get("discovery",{}).get("character"):
		return fail("TIME or WORLD character does not match.")
	return Checks.links(_runtime.get_ref().core(),payloads,unpack(p.state,[]))

func save_restore_dependencies(p: Dictionary) -> Dictionary:
	return Restore.dependencies(p)

const Restore = preload("res://scripts/quest/native_restore.gd")

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if not c.provider.has_method("quest_course") or not c.provider.quest_course(packet.ticket) or c.quests!=r or packet.payload.state.is_empty(): return fail("Missing QUEST replacement scope.")
	return {"ok":true,"request":packet,"phases":["early","hydrate","link","verify"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	if not r.core().reconstruction.participant_current(self,packet): return fail("Stale QUEST phase.")
	return Restore.apply(r,packet,unpack(packet.payload.state.duplicate(true),[]))

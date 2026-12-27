extends RefCounted
## Guild selection only. Share QUEST's presentation sequence, settled
## resources, decision lock and admission path with ordinary work.
const Rules = preload("res://scripts/quest/list_edits.gd")
const Catalog = preload("res://scripts/quest/definition_catalog.gd")
const Words = preload("res://scripts/quest/message_text.gd")
var _runtime: WeakRef
var probe := {}

func _init(r: RefCounted) -> void: _runtime = weakref(r)

static func meets(rule: Dictionary, b: Dictionary, facts: Dictionary) -> bool:
	if rule.mature and not facts.mature: return false
	if rule.has("actual_rank") and (not b.member or b.earned<rule.actual_rank): return false
	if rule.has("rank"):
		var rank: int = maxi(b.earned,facts.level) if b.substitute else b.earned
		if rank<rule.rank: return false
	if rule.has("standing") and facts.standing<rule.standing: return false
	if rule.has("outcome") and facts.status!=rule.outcome.status: return false
	return true

static func failed(reason: String) -> Dictionary:
	return {"ok":false,"kind":"failed","reason":reason}

func pool(visit: RefCounted, only := "") -> Dictionary:
	var start := Time.get_ticks_usec() if not probe.is_empty() else 0
	var result := _pool(visit,only)
	if start:
		var elapsed := Time.get_ticks_usec()-start
		probe.calls += 1
		probe.last_us = elapsed
		probe.peak_us = maxi(probe.get("peak_us",0),elapsed)
	return result

func _pool(visit: RefCounted, only: String) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if visit!=c.placed_people.guild or not visit.opened() or not r._bind(c.provider,visit.claim.session) or not r._eligible():
		return failed("Session or gate unavailable")
	var auth: Dictionary = visit.benefits().quest_context(visit)
	if not auth.ok: return auth
	var b: Dictionary = auth.binding
	var people: RefCounted = c.placed_people
	if r.occupied(b.actor) or people.reservations.has(b.actor+"/talk") or people.reservations.has(b.actor+"/grab"):
		return {"ok":false,"kind":"occupied"}
	if not c.actors.can_converse(r.scope,c.player_actor) or not r.ports.authorized(r.ports.issuer(b.actor),b.speaker):
		return {"ok":false,"kind":"invalid_giver"}
	var read := Catalog.read(r._registry,r._ticket,"guild",b.group)
	if not read.ok: return failed("Guild index unavailable")
	var settings: Dictionary = visit.shell().host.controller.settings.effective
	var facts := {"mature":settings["quest/mature"]}
	var eligible := []
	var terms := {}
	var outcomes := {}
	for item in read.value:
		if only!="" and item.quest!=only: continue
		if not Rules.audience(item.audience,b.member!=0,b.group,b.variant): continue
		if item.once and r.taken(item.quest): continue
		var rule: Dictionary = item.rule
		if rule.mature and not facts.mature: continue
		if rule.has("rank") and b.substitute and not facts.has("level"):
			var level: Dictionary = c.actors.level_summary(r.scope,c.player_actor)
			if not level.ok: return failed("Missing CHAR level")
			facts.level = level.view.actual
		if rule.has("standing") and not facts.has("standing"):
			var standing: Dictionary = c.factions.standing(r.scope,b.standing)
			if not standing.ok: return failed("Missing FACT standing "+b.standing)
			facts.standing = standing.value
		if rule.has("outcome"):
			var id: String = rule.outcome.quest
			if not outcomes.has(id): outcomes[id] = r.latest(id).get("status","")
			facts.status = outcomes[id]
		if not meets(rule,b,facts): continue
		if not terms.has(item.quest):
			var resolved: Dictionary = r._resolve(item.quest)
			if not resolved.ok: return failed(item.quest+" · "+str(resolved))
			terms[item.quest] = {"rule":rule,"title":item.title}
		eligible.append({"list":item.list,"entry":item.entry})
	var result := Catalog.pool(r._registry,r._ticket,eligible)
	if not result.ok: return failed(str(result))
	for slot in result.slots: terms[slot.quest].sources = slot.sources
	var ids := terms.keys()
	ids.sort()
	if not probe.is_empty():
		probe.last = [read.value.size(),eligible.size(),ids.size(),facts.has("level"),facts.has("standing"),outcomes.size()]
	return {"ok":true,"kind":"eligible" if not ids.is_empty() else "ineligible","ids":ids,
		"slots":terms,"binding":b,"picker":settings["quest/guild_picker"]}

static func same(previous: Dictionary, fresh: Dictionary, id: String) -> bool:
	if not fresh.ok or not fresh.slots.has(id) or not previous.slots.has(id) or previous.binding!=fresh.binding: return false
	var slot: Dictionary = previous.slots[id]
	# First qualifying source in publication order supplied these terms.
	return slot.sources[0]==fresh.slots[id].sources[0] and slot.rule==fresh.slots[id].rule

func reason(o: Dictionary) -> String:
	var r: RefCounted = _runtime.get_ref()
	var visit: RefCounted = r.core().placed_people.guild
	if visit.claim!=o.claim or visit.stage!="job": return "invalid_giver"
	var id: String = o.input.definition
	var fresh := pool(visit,id)
	if not fresh.ok:
		if fresh.has("reason"): r.core().diagnostic.emit("Guild decision · "+fresh.reason)
		return fresh.kind
	return "ready" if same({"slots":{id:o},"binding":o.input.guild},fresh,id) else "eligibility_lost"

func request(visit: RefCounted) -> String:
	var r: RefCounted = _runtime.get_ref()
	var owner: RefCounted = r.social
	if not owner.decision.is_empty() or r.messages.active!=0: return "technical"
	var key: String = "guild/"+visit.claim.actor
	var old: Dictionary = owner.offers.get(key,{})
	var choices := pool(visit,old.get("input",{}).get("definition",""))
	if not choices.ok:
		if not old.is_empty() and choices.kind in ["invalid_giver","occupied"]: owner.offers.erase(key)
		return unavailable(choices)
	if not old.is_empty():
		if (old.until and r.now()>=old.until) or not same({"slots":{old.input.definition:old},"binding":old.input.guild},choices,old.input.definition):
			owner.offers.erase(key)
			return "lost"
		old.claim = visit.claim.duplicate(true)
		return display(visit,old)
	visit.picker = choices
	if choices.picker: return "getting"
	if choices.ids.is_empty(): return "empty"
	var lease: Dictionary = r.core().randomness.source(r.scope,r,"quest")
	if not lease.ok: return unavailable(lease)
	var draw: Dictionary = lease.source.bounded(choices.ids.size())
	if not draw.ok: return unavailable(draw)
	if not probe.is_empty(): probe.draws.append([choices.ids,draw.value])
	return generate(visit,choices.ids[draw.value])

func list_jobs(visit: RefCounted) -> String:
	var r: RefCounted = _runtime.get_ref()
	var choices: Dictionary = visit.picker
	if choices.ids.is_empty(): return "empty"
	var fresh := pool(visit)
	if not fresh.ok: return unavailable(fresh)
	choices.labels = []
	for id in choices.ids:
		if not same(choices,fresh,id): return "lost"
		choices.labels.append(Words.title(r,id,choices.slots[id].title).replace("\n"," ").left(100))
	return "jobs"

func select(visit: RefCounted, id: String) -> String:
	if id not in visit.picker.ids: return "lost"
	var fresh := pool(visit,id)
	if not fresh.ok: return unavailable(fresh)
	if not same(visit.picker,fresh,id): return "lost"
	return generate(visit,id)

func generate(visit: RefCounted, id: String) -> String:
	var r: RefCounted = _runtime.get_ref()
	var choices: Dictionary = visit.picker
	var b: Dictionary = choices.binding
	var session := {"session":r.scope,"claim":visit.claim.duplicate(true),"guild":b,
		"row":{"actor":b.actor,"faction":b.target}}
	var o: Dictionary = r.social._generate(session,id,choices.slots[id])
	if not o.ok: return unavailable(o)
	r.social.offers[o.owner] = o
	return display(visit,o)

func display(visit: RefCounted, o: Dictionary) -> String:
	var r: RefCounted = _runtime.get_ref()
	visit.picker = {}
	visit.stage = "job"
	if not r.social._display(o): return unavailable(failed("Offer display failed "+o.input.definition))
	return "job"

func unavailable(result: Dictionary) -> String:
	var r: RefCounted = _runtime.get_ref()
	if result.get("kind")=="occupied": return "occupied"
	if result.get("kind")=="invalid_giver": return "lost"
	r.core().diagnostic.emit("QUEST guild offer unavailable · "+str(result))
	return "technical"

# A historical issuer is checked against the same locked definition and
# provider. Membership and rank no longer authorize or redirect the job.
func compatible(state: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var b: Dictionary = state.guild
	if b.get("actor")!=state.giver or b.get("target")!=state.faction or not r.valid_faction(state.faction): return false
	if not r.ports.authorized(r.ports.issuer(state.giver),b.get("speaker")): return false
	var q: Dictionary = r.core().factions._read("guild",b.provider)
	if q.get("guild")!=b.guild or q.policy.group!=b.group or q.policy.variant!=b.variant: return false
	var policy: Dictionary = q.policy.get("offers",{})
	if b.group in ["temple","knightly-order"]:
		if r.core().factions._read("guild",b.hall).get("guild")!=b.guild: return false
	elif b.hall!=b.guild: return false
	if b.target!=policy.get("target",b.hall) or b.standing!=policy.get("standing",b.guild): return false
	if b.substitute!=policy.get("variant_level",policy.get("level",b.group in ["mages","knightly-order"])): return false
	var entries := Catalog.read(r._registry,r._ticket,"guild",b.group)
	return entries.ok and entries.value.any(func(item): return item.quest==state.definition and Rules.audience(item.audience,b.member!=0,b.group,b.variant))

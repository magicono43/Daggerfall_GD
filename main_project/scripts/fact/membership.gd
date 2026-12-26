extends RefCounted
## Session FACT. Requests are ephemeral. Only live memberships, deadlines,
## opportunity state and non-reusable branch cursors cross native SAVE.
const Clock = preload("res://scripts/time/calendar.gd")
const SETS := ["ordinary","vampire"]
signal changed(outcome: Dictionary)
var _standing: WeakRef
var _transform: WeakRef
var inactive := {}
var members := {}
var groups := {}
var departures := {}
var serial := 0
var revision := 0
var expires := Clock.MAX
var busy := false
var recruitment: RefCounted
var benefits := preload("res://scripts/fact/benefits.gd").new(self)
var orders := preload("res://scripts/fact/order_claims.gd").new(self)

func _init(owner: RefCounted) -> void:
	_standing = weakref(owner)
	recruitment = preload("res://scripts/fact/recruitment.gd").new(self)

func fact() -> RefCounted: return _standing.get_ref()
func core() -> RefCounted: return fact()._core.get_ref()
func now() -> int: return core().calendar.committed_ms(fact()._scope)
func day() -> int: return now()/Clock.DAY

func bind(services: Array) -> bool:
	for service: Dictionary in services:
		if service.get("lifetime")!="session" or not service.get("ready",false): continue
		if service.get("order_housing")==true and (service.owner!="ECON" or not orders.bind(service.provider)): return false
		if service.has("guild_service") and not benefits.bind(service): return false
		if service.get("recruitment_deeds")==true:
			if recruitment.source_owner!=null or service.owner!="LAW" or service.provider==null: return false
			recruitment.source_owner = weakref(service.provider)
		if service.get("membership_set")==true:
			if _transform!=null or service.owner!="MAGIC" or not service.provider.has_method("membership_context"): return false
			_transform = weakref(service.provider)
			if service.provider.has_signal("membership_context_changed"):
				service.provider.connect("membership_context_changed",recruitment.wake)
	return true

func context() -> Dictionary:
	var c := core()
	var scope: String = fact()._scope
	if not fact().current(scope) or not c.actors._current_actor(scope,c.player_actor): return {}
	if _transform==null: return {"set":"ordinary","revision":0}
	var source: Object = _transform.get_ref()
	if source==null: return {}
	var value: Variant = source.membership_context(scope,c.player_actor)
	if not value is Dictionary or value.get("set") not in SETS or not Clock.integer(value.get("revision"),0,Clock.MAX) or not fact().current(scope): return {}
	return {"set":value.set,"revision":value.revision}

func group(scope: String, id: String) -> Dictionary:
	var active := context()
	if active.is_empty() or scope!=fact()._scope: return fact().fail()
	var ids: Array = groups.get(active.set+"/"+id,{}).keys()
	ids.sort()
	return {"ok":true,"set":active.set,"members":ids.map(func(k):return members[k].duplicate())}

func _meets(prefix: String, rules: Dictionary, key: String) -> bool:
	if not rules.requires.has(key): return true
	var pair: Array = rules.requires[key]
	var requirement: Dictionary = members.get(prefix+pair[0],{})
	if requirement.is_empty(): return false
	return requirement.rank>=fact()._read("organization",pair[0]).policy.rank_ids[pair[1]]

func qualify(scope: String, provider: String) -> Dictionary:
	var f := fact()
	if not f.current(scope): return f.fail()
	var result: Dictionary = f._read("guild",provider)
	if not result.ok or result.kind=="no_provider": return result
	var active := context()
	if active.is_empty() or now()<0: return f.fail()
	var c := core()
	var g: Dictionary = result.policy
	var r: Dictionary = g.rules
	var inputs: Dictionary = c.actors.standing_inputs(scope,c.player_actor,g.skills)
	var standing: Dictionary = f.standing(scope,result.target)
	if not inputs.ok or not standing.ok: return f.fail()
	var skills: Array = inputs.values.values()
	skills.sort()
	var value: int = standing.value
	var prefix: String = active.set+"/"
	var key: String = prefix+result.guild
	var member: Dictionary = members.get(key,{})
	var rank := -1
	for i in g.rows.size():
		var row: Array = g.rows[i]
		if value>=row[0] and skills[-1]>=row[1] and skills[-2]>=row[2] and _meets(prefix,r,r.ranks[i][0]):
			rank = i
		elif r.select=="contiguous": break
	var reason := ""
	if inactive.has(key): return f.fail("Inactive membership requires validated reactivation.")
	if not member.is_empty():
		result.kind = "member"
		reason = "member"
	elif not r.recruit.is_empty(): reason = "secret"
	elif groups.get(prefix+g.group,{}).size()>=r.capacity: reason = "conflict"
	elif departures.has(key): reason = "cooldown"
	elif value<r.admit[0]: reason = "standing"
	elif skills[-1]<r.admit[1] or skills[-2]<r.admit[2]: reason = "skills"
	elif not _meets(prefix,r,"admit"): reason = "prerequisite"
	return result.merged({"session":scope,"ticket":f._ticket,"character":c.saves.current_character(),"set":active.set,
		"transformation":active.revision,"revision":f.revision,"actor_revision":inputs.revision,"version":revision,
		"standing":value,"skills":inputs.values,"qualified":rank,"earned":member.get("rank",-1),"day":day(),
		"admission":reason=="","reason":reason,"member":member.duplicate(),"group":g.group,"variant":g.variant})

# CHAR also advances its revision for unrelated performed movement and
# breathing. Re-read on every choice and compare the entire permanent
# skill projection, including the two distinct minima, across revisions.
func same_terms(current: Dictionary, offered: Dictionary) -> bool:
	if not current.ok or not current.has("actor_revision"): return false
	var live := current.duplicate()
	live.actor_revision = offered.actor_revision
	return live==offered

func available(settling := false) -> bool:
	var c := core()
	return (settling or not busy) and not fact()._busy and c.gates.ready and not c.busy() and not c._save_capture and not c.calendar.pending() and not c.calendar.committing() and not c.world.crossing.busy() and c.snapshot().status=="alive"

func visit(owner: Object, claim: Dictionary) -> Dictionary:
	if owner!=core().placed_people or not available() or not owner.guild_current(self,claim): return fact().fail()
	var q := qualify(claim.session,claim.organization)
	if not q.ok or q.kind=="no_provider" or q.reason=="secret": return fact().fail()
	var review := {}
	if q.earned>=0 and q.day-q.member.changed>=q.policy.rules.review:
		var rank := maxi(q.qualified,q.policy.rules.retain)
		if rank!=q.earned:
			review = _commit(q,rank,"expelled" if rank<0 else ("promoted" if rank>q.earned else "demoted"))
			q = qualify(claim.session,claim.organization)
			if not q.ok: return fact().fail()
	return {"ok":true,"terms":q,"review":review,"claim":claim.duplicate(true)}

func confirm(owner: Object, offer: Dictionary, action: String) -> Dictionary:
	if owner!=core().placed_people or owner.guild.stage!="confirm" or owner.guild.operation!=action or not is_same(owner.guild.offer,offer): return fact().fail()
	if not available() or not owner.guild_current(self,offer.claim): return fact().fail()
	var q := qualify(offer.claim.session,offer.claim.organization)
	if not same_terms(q,offer.terms): return fact().fail()
	if action=="resign" and q.earned>=0 and q.policy.rules.resign: return _commit(q,-1,"resigned")
	if action=="join" and q.admission: return _commit(q,q.policy.rules.entry,"joined")
	return fact().fail()

func index_member(key: String, m: Dictionary) -> void:
	var group_key: String = m.set+"/"+m.group
	if not groups.has(group_key): groups[group_key] = {}
	groups[group_key][key] = true
	members[key] = m
	benefits.track(key,m)

# A bound initiation already satisfied its own admission policy. It needs
# neither a public representative nor a permanent skill / standing review.
func award(source: RefCounted, quest: RefCounted, row: Dictionary) -> bool:
	var runtime: RefCounted = core().quests
	if source!=recruitment or busy or not runtime._busy or quest==null: return false
	var instance: int = quest.state.instance
	var key: String = source.active.get(instance,"")
	if not is_same(quest,runtime._instances.get(instance)) or not is_same(row,source.records.get(key)): return false
	if row.status!="active" or quest.state.closing.get("status")!="success" or members.has(key) or inactive.has(key): return false
	var id: String = row.guild
	var policy: Dictionary = fact()._read("recruit",id)
	if not policy.ok or policy.variant!=row.variant or policy.rule.quest!=row.quest: return false
	if groups.get(row.set+"/"+policy.group,{}).size()>=policy.capacity: return false
	var terms := {"guild":id,"variant":row.variant,"set":row.set,"group":policy.group,"member":{},"earned":-1,
		"character":core().saves.current_character(),"day":day(),"session":fact()._scope,"rank_id":policy.rank_id}
	return _commit(terms,0,"initiated").ok

func _commit(q: Dictionary, rank: int, cause: String) -> Dictionary:
	if q.member.is_empty() and serial>=9007199254740991: return fact().fail()
	var key: String = q.set+"/"+q.guild
	var m: Dictionary = q.member.duplicate()
	if m.is_empty():
		serial += 1
		m = {"instance":serial,"guild":q.guild,"variant":q.variant,"group":q.group,"set":q.set,"joined":q.day}
		var rule: Dictionary = fact()._read("recovery",q.guild).rule
		if not rule.is_empty(): m["origin"] = rule.origin
	if rank<0:
		var group_key: String = q.set+"/"+q.group
		members.erase(key)
		benefits.untrack(key,m)
		groups[group_key].erase(key)
		if groups[group_key].is_empty(): groups.erase(group_key)
		var g: Dictionary = q.policy
		if g.rules.cooldown>0:
			var until: int = q.day+g.rules.cooldown
			departures[key] = {"guild":q.guild,"variant":q.variant,"set":q.set,"day":q.day,"until":until}
			if until<=Clock.MAX/Clock.DAY: expires = mini(expires,until*Clock.DAY)
	else:
		m["rank"] = rank
		m["rank_id"] = q.rank_id if cause=="initiated" else q.policy.rules.ranks[rank][0]
		m["changed"] = q.day
		index_member(key,m)
	revision += 1
	var result := {"ok":true,"cause":cause,"session":q.session,"character":q.character,"set":q.set,"guild":q.guild,"variant":q.variant,
		"instance":m.instance,"previous":q.earned,"rank":rank,"day":q.day,"revision":revision}
	if cause=="expelled":
		var minimum: Array = q.policy.rows[0]
		var skills: Array = q.skills.values()
		skills.sort()
		if q.standing<minimum[0]: result["requirement"] = "standing"
		elif skills[-1]<minimum[1] or skills[-2]<minimum[2]: result["requirement"] = "skills"
		else: result["requirement"] = "prerequisite"
	busy = true
	changed.emit(result.duplicate())
	busy = false
	return result

func expire(at: int) -> void:
	if expires!=at: return
	expires = Clock.MAX
	for key in departures.keys():
		var until: int = departures[key].until
		if until<=at/Clock.DAY:
			departures.erase(key)
			revision += 1
		elif until<=Clock.MAX/Clock.DAY: expires = mini(expires,until*Clock.DAY)

func retire() -> void:
	for link in changed.get_connections(): changed.disconnect(link.callable)
	if _transform!=null:
		var provider: Object = _transform.get_ref()
		if provider!=null and provider.has_signal("membership_context_changed") and provider.is_connected("membership_context_changed",recruitment.wake):
			provider.disconnect("membership_context_changed",recruitment.wake)
	benefits.retire()
	orders.retire()
	recruitment.retire()
	_transform = null
	inactive = {}
	members = {}
	groups = {}
	departures = {}
	expires = Clock.MAX
	busy = false
	revision = 0
	serial = 0

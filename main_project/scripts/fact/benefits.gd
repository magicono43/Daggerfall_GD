extends RefCounted
## Session-scoped FACT projections. Only an exact, current placed visit can
## open an action. No provider callback or effect on a visibility read.
const Roles = preload("res://scripts/data/faction_guild_policy.gd")
const Policy = preload("res://scripts/fact/benefit_policy.gd")
const MAX_AMOUNT := 2147483647
var _membership: WeakRef
var _orders := {"ordinary":{},"vampire":{}}
var _entry := {}
var _handlers := {}
var _commitment := {}

func _init(owner: RefCounted) -> void: _membership = weakref(owner)
func membership() -> RefCounted: return _membership.get_ref()

func retire() -> void:
	_orders = {"ordinary":{},"vampire":{}}
	_entry = {}
	_handlers.clear()
	_commitment = {}

func track(key: String, member: Dictionary) -> void:
	var b: Dictionary = membership().fact()._read("lodging",member.guild)
	if b.ok: _orders[member.set][key] = b

func untrack(key: String, member: Dictionary) -> void:
	_orders[member.set].erase(key)

func hall(scope: String, rule: Dictionary, purpose: String) -> bool:
	var m := membership()
	if rule.get("type") not in [11,14] or rule.get("faction",0) in [0,510] or purpose not in ["entry","rest"] or not m.fact().current(scope): return false
	var data: Dictionary = m.fact()._read("hall",int(rule.faction))
	if not data.ok or data[purpose]<0: return false
	var active: Dictionary = m.context()
	return not active.is_empty() and m.members.get(active.set+"/"+data.guild,{}).get("rank",-1)>=data[purpose]

func travel(scope: String, legs: Array) -> Dictionary:
	var m := membership()
	if not m.fact().current(scope): return {"ok":false}
	var active: Dictionary = m.context()
	if active.is_empty(): return {"ok":false}
	var homes := {}
	var anywhere := false
	var ship := false
	var sources := {}
	for key in _orders[active.set]:
		var b: Dictionary = _orders[active.set][key]
		var rank: int = m.members[key].rank
		sources[key] = [m.members[key].instance,rank]
		if b.region!="": homes[b.region] = true
		anywhere = anywhere or rank>=b.rooms
		ship = ship or rank>=b.ship
	var waived := {}
	for leg: Dictionary in legs:
		if leg.mode=="land" and (anywhere or homes.has(leg.region)): waived[leg.region] = true
	return {"ok":true,"waived":waived,"ship":ship,"sources":sources}

func inspect(q: Dictionary, role: String) -> Dictionary:
	var data: Dictionary = membership().fact()._read("route",[q.guild,role])
	if not data.ok: return {"kind":"unavailable"}
	var row: Array = data.route
	var spec := Roles.label(role)
	var minimum: int = data.gates.get(spec[0],-2)
	if not row.is_empty():
		if q.earned<int(row[4]): return {"kind":"hidden"}
		spec = [row[0],row[1],row[2].unicode_at(0)]
		minimum = int(row[3])
	if spec[0]=="other": return {"kind":"absent"}
	var kind := "unavailable" if minimum< -1 else ("locked" if q.earned<minimum else "authorized")
	return {"kind":kind,"id":spec[0],"caption":spec[1],"shortcut":spec[2],"minimum":minimum,
		"souls":spec[0]=="items" and data.gates.has("souls") and q.earned>=data.gates.souls}

func current(visit: RefCounted, service := "") -> bool:
	var m := membership()
	if visit!=m.core().placed_people.guild or not visit.opened() or (not m.available() and not (m.busy and service in ["armor","house"] and m.available(true))): return false
	if not visit.people().guild_current(m,visit.claim): return false
	var q: Dictionary = visit.offer.terms
	var fresh: Dictionary = m.qualify(visit.claim.session,visit.claim.organization)
	if not fresh.has("earned") or fresh.reason=="secret": return false
	for field in ["ticket","character","set","transformation","guild","provider","variant","member","earned"]:
		if q[field]!=fresh[field]: return false
	if service=="": return true
	var route := inspect(fresh,visit.claim.service.service)
	return route.kind=="authorized" and route.id==service and visit.route==route

# The building alias and the membership organization can differ (temples).
# Keep the representative's affiliation for issuer checks only.
func quest_context(visit: RefCounted) -> Dictionary:
	if not current(visit,"quests"): return {"ok":false,"kind":"invalid_giver"}
	var q: Dictionary = visit.offer.terms
	var claim: Dictionary = visit.claim
	var f: RefCounted = membership().fact()
	var policy: Dictionary = q.policy.get("offers",{})
	var target: String = q.guild
	if q.group in ["temple","knightly-order"]:
		var hall: Dictionary = f._read("alias",int(visit.people().live.rule.faction))
		if not hall.ok or f._read("guild",hall.id).get("guild")!=q.guild: return f.fail("Incompatible guild hall")
		target = hall.id
	var affiliation: Dictionary = claim.get("affiliation",{})
	if not affiliation.get("ok",false) or affiliation.get("id","")=="": return f.fail("Missing representative affiliation")
	return {"ok":true,"binding":{"actor":claim.actor,"establishment":claim.establishment,"speaker":affiliation.id,
		"provider":q.provider,"guild":q.guild,"group":q.group,"variant":q.variant,"set":q.set,
		"member":q.member.get("instance",0),"earned":q.earned,"transformation":q.transformation,
		"standing":policy.get("standing",q.guild),"hall":target,"target":policy.get("target",target),
		"substitute":policy.get("variant_level",policy.get("level",q.group in ["mages","knightly-order"]))}}

func entry_current(scope: String, sequence: int) -> bool:
	return _entry=={"session":scope,"sequence":sequence} and current(membership().core().placed_people.guild)

func enter(visit: RefCounted) -> Dictionary:
	if not _entry.is_empty() or visit.entered or not current(visit): return {"ok":false}
	visit.entered = true
	var q: Dictionary = visit.offer.terms
	var b: Dictionary = membership().fact()._read("route",[q.guild,visit.claim.service.service])
	if not b.ok or b.refill<0 or q.earned<b.refill: return {"ok":true,"amount":0}
	_entry = {"session":q.session,"sequence":visit.claim.sequence}
	var result: Dictionary = membership().core().actors.rest.guild_recharge(self,q.session,visit.claim.sequence)
	_entry = {}
	return result

func training(guild: String, rank: int, skill: String, level: int, permanent: int) -> Dictionary:
	var read: Dictionary = membership().fact()._read("benefits",guild)
	if not read.ok or skill not in read.policy.trainer or level<1 or level>1000000 or permanent<0 or permanent>read.policy.maximum: return {"ok":false}
	var rate: int = read.policy.member if rank>=0 else read.policy.public
	if rate>MAX_AMOUNT/level: return {"ok":false}
	return {"ok":true,"skill":skill,"permanent":permanent,"level":level,"price":rate*level}

# The repair owner supplies its already calculated price and minimum.
# QUEST supplies the immutable original issuer and reward mode.
func adjusted(guild: String, amount: int, mode: String, minimum := 0) -> Dictionary:
	if mode not in ["repair","generated","fixed","ranged"] or amount<0 or amount>MAX_AMOUNT or minimum<0 or minimum>MAX_AMOUNT: return {"ok":false}
	var m := membership()
	var active: Dictionary = m.context()
	var read: Dictionary = m.fact()._read("benefits",guild)
	if active.is_empty() or not read.ok: return {"ok":false}
	var p: Dictionary = read.policy
	var total := amount
	var sources := []
	var repair := mode=="repair"
	if repair or mode=="generated" or p.adjust_authored:
		for id in [guild]+p.partners:
			var member: Dictionary = m.members.get(active.set+"/"+id,{})
			if member.is_empty(): continue
			var b: Dictionary = p if id==guild else m.fact()._read("benefits",id).policy
			var scale: int = b.repair if repair else b.gold
			if scale==0: continue
			var delta: int = member.rank*scale
			if delta>100: return {"ok":false}
			var factor := 256*(100+(-delta if repair else delta))/100
			total = total*factor/256
			if total>MAX_AMOUNT: return {"ok":false}
			sources.append({"guild":id,"rank":member.rank,"instance":member.instance})
			if sources.size()==p.limit: break
	if repair and amount>0: total = maxi(minimum,total)
	if mode=="generated": total = maxi(1,total)
	return {"ok":true,"issuer":guild,"set":active.set,"base":amount,"price":total,"adjustment":total-amount,"sources":sources}

# Only ready session providers composed by CORE. No executable content
# registration from a data pack. Handlers receive detached context.
func bind(service: Dictionary) -> bool:
	var key: Variant = service.guild_service
	var provider: Object = service.provider
	if not Policy.ID.valid_id(key) or _handlers.has(key) or key in ["other","armor","house","quests"] or provider==null or service.owner not in ["ECON","CHAR","MAGIC","ITEM"] or not provider.has_method("guild_open") or not provider.has_method("guild_commit"): return false
	if key in ["mage-spells","spells"] and (service.owner!="ECON" or not provider.has_method("guild_result")): return false
	_handlers[key] = weakref(provider)
	return true

func context(visit: RefCounted) -> Dictionary:
	var q: Dictionary = visit.offer.terms
	return {"session":q.session,"ticket":q.ticket,"character":q.character,"set":q.set,"transformation":q.transformation,"instance":q.member.get("instance",0),
		"provider":q.provider,"guild":q.guild,"variant":q.variant,"rank":q.earned,"actor":visit.claim.actor,
		"establishment":visit.claim.establishment,"request":visit.claim.sequence,"service":visit.route.id,"souls":visit.route.souls}

func quote(visit: RefCounted) -> Dictionary:
	var id: String = visit.route.id
	if not current(visit,id): return {"ok":false}
	var magic: RefCounted = membership().core().magic
	var spells: bool = id in ["mage-spells","spells"]
	if spells:
		var catalog: Dictionary = magic.offers(id)
		if not catalog.ok: return catalog
		if not _handlers.has(id): return {"ok":false,"kind":"unavailable","offers":catalog.offers.keys()}
	if not _handlers.has(id): return {"ok":false}
	var owner: Object = _handlers[id].get_ref()
	if owner==null: return {"ok":false}
	var packet := context(visit)
	var base: Variant = owner.guild_open(packet.duplicate(true))
	if not base is Dictionary or base.get("ok")!=true or not current(visit,id): return {"ok":false}
	var terms: Dictionary = base.duplicate(true)
	if id=="repairs":
		if not base.get("amount") is int or not base.get("minimum") is int: return {"ok":false}
		terms = adjusted(packet.guild,base.amount,"repair",base.minimum)
	elif id=="training":
		if not base.get("skill") is String: return {"ok":false}
		var c: RefCounted = membership().core()
		var actor: Dictionary = c.actors.training_inputs(packet.session,c.player_actor,base.skill)
		if not actor.ok: return actor
		terms = training(packet.guild,packet.rank,base.skill,actor.level,actor.permanent)
	if not terms.ok or not terms.get("price") is int or terms.price<0 or terms.price>MAX_AMOUNT or not base.get("label") is String or base.label.strip_edges().is_empty(): return {"ok":false}
	var proposal := {"ok":true,"packet":packet,"terms":terms,"action":base.duplicate(true)}
	if spells:
		var learning: Dictionary = magic.purchase_terms(packet,base)
		if not learning.ok: return learning
		proposal["learning"] = learning
	return proposal

func commit(visit: RefCounted) -> Dictionary:
	if not _commitment.is_empty() or visit.stage!="service-confirm" or visit.accepted.is_empty(): return {"ok":false}
	var m := membership()
	var before: Dictionary = visit.offer.terms
	var now: Dictionary = m.qualify(before.session,before.provider)
	if not now.has("earned") or now.member.get("instance",0)!=before.member.get("instance",0): return {"ok":false}
	for field in ["ticket","character","set","transformation","guild","provider","variant"]:
		if before[field]!=now[field]: return {"ok":false}
	# Only the same instance may refresh its terms after a rank change.
	visit.offer.terms = now
	visit.route = inspect(now,visit.claim.service.service)
	if visit.route.kind!="authorized" or visit.route.id!=visit.accepted.packet.service: return {"ok":false}
	var fresh := quote(visit)
	if not fresh.ok or not current(visit,fresh.packet.service): return {"ok":false}
	if fresh!=visit.accepted:
		visit.accepted = fresh
		return {"ok":false,"changed":true}
	visit.accepted = {}
	var owner: Object = _handlers[fresh.packet.service].get_ref()
	_commitment = fresh
	var guard := _authorize.bind(visit,fresh)
	var result: Variant
	if fresh.has("learning"): result = m.core().magic.purchase(self,owner,fresh,guard)
	else: result = owner.guild_commit(fresh.duplicate(true),guard)
	var consumed := _commitment.is_empty()
	_commitment = {}
	if not consumed or not result is Dictionary or result.get("ok")!=true: return {"ok":false,"kind":"unavailable"}
	return {"ok":true}

# Synchronous, single use. A saved callable cannot follow the representative
# into another interaction. The provider must also check its own transaction.
func _authorize(visit: RefCounted, offer: Dictionary) -> bool:
	if not is_same(offer,_commitment) or not current(visit,offer.packet.service) or context(visit)!=offer.packet: return false
	if offer.has("learning") and not membership().core().magic.payment_current(self,offer): return false
	if offer.packet.service=="repairs" and adjusted(offer.packet.guild,offer.action.amount,"repair",offer.action.minimum)!=offer.terms: return false
	if offer.packet.service=="training":
		var c: RefCounted = membership().core()
		var inputs: Dictionary = c.actors.training_inputs(offer.packet.session,c.player_actor,offer.terms.skill)
		if not inputs.ok or inputs.level!=offer.terms.level or inputs.permanent!=offer.terms.permanent: return false
	_commitment = {}
	return true

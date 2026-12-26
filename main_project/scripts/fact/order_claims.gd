extends RefCounted
## No possession exists until ITEM admits the selected record. Used claims
## survive disposal, resignation and set changes. The enclosing native
## character owns both maps, never the current membership instance.
const Policy = preload("res://scripts/fact/benefit_policy.gd")
var _owner: WeakRef
var armor := {}
var houses := {}
var _delivery := {}
var _housing: WeakRef
var _allocation := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func retire() -> void:
	armor = {}
	houses = {}
	_delivery = {}
	_housing = null
	_allocation = {}

func bind(provider: Object) -> bool:
	if _housing!=null or provider==null or not provider.has_method("eligible_homes") or not provider.has_method("allocate_home"): return false
	_housing = weakref(provider)
	return true

func _claim(visit: RefCounted, service: String) -> Dictionary:
	var m: RefCounted = _owner.get_ref()
	if not m.benefits.current(visit,service): return {}
	var q: Dictionary = visit.offer.terms
	if q.earned<0: return {}
	var read: Dictionary = m.fact()._read("benefits",q.guild)
	if not read.ok or read.policy.base!="order": return {}
	var rank: String = q.member.rank_id
	return {"key":q.guild+"/"+rank,"guild":q.guild,"variant":q.variant,"rank":rank,"index":q.earned,"policy":read.policy}

func offer(visit: RefCounted) -> Dictionary:
	var info := _claim(visit,"armor")
	if info.is_empty(): return {"ok":false,"kind":"stale"}
	if not armor.has(info.key):
		var m: RefCounted = _owner.get_ref()
		var items: RefCounted = m.core().items
		var result: Dictionary = items.order_choices(self,visit,info)
		if not result.ok: return result
		armor[info.key] = {"guild":info.guild,"variant":info.variant,"rank":info.rank,"material":info.policy.materials[info.index],
			"pieces":result.pieces,"selected":"","used":false}
		m.revision += 1
	var row: Dictionary = armor[info.key]
	if row.used: return {"ok":false,"kind":"used"}
	var choices := {}
	for i in row.pieces.size():
		var id := "choice-"+str(i)
		if row.selected=="" or row.selected==id: choices[id] = row.pieces[i]
	return {"ok":true,"choices":choices,"material":row.material}

func authorized(visit: RefCounted, info: Dictionary) -> bool:
	return not info.is_empty() and _claim(visit,"armor")==info and not armor.has(info.key)

func delivery_current() -> Dictionary:
	if _delivery.is_empty(): return {"ok":false,"kind":"stale"}
	var visit: RefCounted = _delivery.visit.get_ref()
	if visit==null or _claim(visit,"armor")!=_delivery.info: return {"ok":false,"kind":"stale"}
	var row: Dictionary = armor.get(_delivery.info.key,{})
	if row.get("used",true) or row.selected!=_delivery.choice: return {"ok":false,"kind":"stale"}
	return {"ok":true,"profile":row.pieces[int(row.selected.trim_prefix("choice-"))],"material":row.material}

func deliver(visit: RefCounted, choice: String) -> Dictionary:
	if not _delivery.is_empty() or visit.stage!="picker" or visit.selected!=choice: return {"ok":false,"kind":"stale"}
	var info := _claim(visit,"armor")
	if info.is_empty() or not armor.has(info.key): return {"ok":false,"kind":"stale"}
	if not visit.delivered.is_empty(): return visit.delivered.duplicate(true)
	var offered := offer(visit)
	if not offered.ok or not offered.choices.has(choice): return {"ok":false,"kind":offered.get("kind","stale")}
	var m: RefCounted = _owner.get_ref()
	armor[info.key].selected = choice
	m.revision += 1
	_delivery = {"visit":weakref(visit),"choice":choice,"info":info}
	m.busy = true
	var result: Dictionary = m.core().items.deliver_order_armor(self)
	if result.ok:
		armor[info.key] = {"guild":info.guild,"variant":info.variant,"rank":info.rank,"used":true}
		m.revision += 1
		# Only this outstanding picker response may retry. Close releases it.
		visit.delivered = {"ok":true,"id":result.changes[0].id.duplicate()}
		result = visit.delivered.duplicate(true)
	m.busy = false
	_delivery = {}
	return result

func house(visit: RefCounted) -> Dictionary:
	if not _allocation.is_empty() or _owner.get_ref().busy: return {"ok":false,"kind":"stale"}
	var info := _claim(visit,"house")
	if info.is_empty(): return {"ok":false,"kind":"stale"}
	var id: String = info.guild
	if houses.get(id,{}).get("used",false): return {"ok":false,"kind":"used-house"}
	var provider: Object = null if _housing==null else _housing.get_ref()
	if provider==null: return {"ok":false,"kind":"unavailable"}
	var m: RefCounted = _owner.get_ref()
	var c: RefCounted = m.core()
	var packet: Dictionary = m.benefits.context(visit)
	packet.site = c.world._state.location
	_allocation = packet
	var homes: Variant = provider.eligible_homes(packet.duplicate(true))
	_allocation = {}
	if not homes is Dictionary or homes.get("ok")!=true or not homes.get("eligible") is Array or not homes.get("owned") is bool or _claim(visit,"house")!=info: return {"ok":false,"kind":"unavailable"}
	var ids := {}
	for key in homes.eligible:
		if not Policy.ID.valid_id(key) or ids.has(key): return {"ok":false,"kind":"unavailable"}
		ids[key] = true
	if houses.has(id) and houses[id].site!=packet.site: return {"ok":false,"kind":"other-town"}
	if homes.owned or homes.eligible.is_empty() or (houses.has(id) and not ids.has(houses[id].home)):
		if houses.erase(id): m.revision += 1
		return {"ok":false,"kind":"no-house"}
	if not houses.has(id):
		var lease: Dictionary = c.item_random_source(c.items,packet.session)
		if not lease.ok: return {"ok":false,"kind":"unavailable"}
		var choices: Array = ids.keys()
		choices.sort()
		var draw: Dictionary = {"ok":true,"value":0} if choices.size()==1 else lease.source.bounded(choices.size())
		if not draw.ok: return {"ok":false,"kind":"unavailable"}
		houses[id] = {"variant":info.variant,"site":packet.site,"home":choices[draw.value],"used":false}
		m.revision += 1
	packet.home = houses[id].home
	m.busy = true
	_allocation = packet
	var result: Dictionary = provider.allocate_home(packet.duplicate(true),_allocate.bind(visit,packet))
	if result.get("ok")==true and not _allocation.is_empty(): result = {"ok":false,"kind":"technical"}
	_allocation = {}
	if result.ok:
		houses[id] = {"variant":info.variant,"used":true}
		m.revision += 1
	elif result.get("kind")=="ineligible":
		houses.erase(id)
		m.revision += 1
	m.busy = false
	return result

func _allocate(visit: RefCounted, packet: Dictionary) -> bool:
	var m: RefCounted = _owner.get_ref()
	if not is_same(packet,_allocation) or not m.busy or not m.benefits.current(visit,"house"): return false
	if packet.site!=m.core().world._state.location or packet.home!=houses.get(packet.guild,{}).get("home"): return false
	_allocation = {}
	return true

func unsettled() -> bool:
	return not _delivery.is_empty() or not _allocation.is_empty() or houses.values().any(func(row):return not row.used)

static func valid(defs: RefCounted, data: Dictionary) -> bool:
	for field in ["armor","houses"]:
		if not data.get(field) is Dictionary: return false
		for key in data[field]:
			var row: Variant = data[field][key]
			if not row is Dictionary or not row.get("used") is bool: return false
			var id: Variant = key if field=="houses" else row.get("guild")
			if not id is String: return false
			var b: Dictionary = defs.point_query("faction-quest.inputs",{"ticket":defs.content_ticket(),"fact":"order-claim","key":[id,row.get("rank","")]})
			if not b.ok or row.get("variant")!=b.variant: return false
			if field=="houses":
				if row.used:
					if row.size()!=2: return false
				else:
					# IMP-060 has no native ECON participant for a pending allocation.
					return false
				continue
			if b.rank<0 or key!=id+"/"+row.rank: return false
			if row.used:
				if row.size()!=4: return false
				continue
			if row.size()!=7 or not row.get("selected") is String or row.get("material")!=b.material or not row.get("pieces") is Array or row.pieces.size()<3 or row.pieces.size()>6: return false
			var found: bool = row.get("selected")==""
			for i in row.pieces.size():
				if row.selected=="choice-"+str(i): found = true
				if row.pieces[i] not in b.pieces: return false
			if not found: return false
	return true

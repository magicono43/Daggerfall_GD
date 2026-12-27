extends RefCounted
## ITEM-021. One retry slot per interrupted source. Raw decisions and
## prepared units live only until a complete collection publication.
const DAY := 86400000
var _items: WeakRef
var pending := {}
var publishing := {}
# Valid only while ITEM is staging one offer under its operation lock.
var exchange := {}
# Exact result between callback-free publication and ECON consumption.
var _posted := {}

func receive(trade: RefCounted, operation: Dictionary) -> Dictionary:
	if _posted.is_empty() or trade!=items()._core.get_ref().world.trade or not trade.receiving(operation) or operation!=_posted.operation:
		return {"ok":false,"kind":"obsolete"}
	var result: Dictionary = _posted.result
	_posted = {}
	return result

func authorized(owner: Object, request: Dictionary) -> bool:
	if exchange.is_empty() or request.get("action")!="merchant": return false
	var a := items()
	var c: RefCounted = a._core.get_ref()
	return owner==c.provider and a._operation==exchange.lock and exchange.sources.has(request.get("context")) and request.merged({"context":exchange.request.context},true)==exchange.request and c.world.trade.planning()

func admission(request: Dictionary) -> bool:
	var id: String = request.collection.context
	return not exchange.is_empty() and request.operation==exchange.request.request and exchange.sources.get(id)==request.collection.id and items()._operation==exchange.lock

var _policy := {}
var pricing_source := ""

func _init(items: RefCounted) -> void: _items = weakref(items)
func items() -> RefCounted: return _items.get_ref()

func retire() -> void:
	pending.clear()
	_posted = {}
	exchange = {}
	publishing = {}
	_policy = {}
	pricing_source = ""

# Definitions stay locked for this ITEM session. Share only immutable
# inputs and discard the reference on retirement.
static func _freeze(value: Variant) -> void:
	if value is Dictionary:
		for child in value.values(): _freeze(child)
		value.make_read_only()
	elif value is Array:
		for child in value: _freeze(child)
		value.make_read_only()

func policy() -> Dictionary:
	if _policy.is_empty():
		var read: Dictionary = items().loot.definition("stock-sources","merchant")
		if not read.ok: return {}
		pricing_source = read.record.fields.get("pricing",{}).get("provider","@builtin")
		_policy = read.record.value
		_freeze(_policy)
	return _policy

static func chance(modifier: int, rarity: int) -> int:
	return clampi(modifier*5*(21-rarity)/100,0,100)

static func due(last: int, day: int, interval: int) -> bool:
	return day-last>=interval

static func guild_count(quality: int) -> int:
	return quality/2+2

static func books(quality: int) -> int:
	var n := (quality+3)/5
	return n+2-int(n>=4)

static func band(model: int) -> int:
	var texture := model%100
	return int(texture>=2)+int(texture>=4)+int(texture>=11)+int(texture>=15)

static func origin(record: Dictionary) -> Dictionary:
	var p: Dictionary = record.state.provenance
	if p.has_all(["merchant-sold","sold-day","sold-by"]):
		return {"merchant-sold":p["merchant-sold"],"sold-day":p["sold-day"],"sold-by":p["sold-by"]}
	var tag := "household" if p.has("household") else "merchandise"
	if not p.has(tag) or not p.has("stock-day"): return {}
	return {tag:p[tag],"stock-day":p["stock-day"]}

## An admitted resale is an existing unit in this exact shelf's custody.
## ITEM retires sold goods immediately unless this policy permits retention.
func resale(r: Dictionary, row: Dictionary, day: int) -> String:
	var p: Dictionary = r.state.provenance
	if not p.has("merchant-sold"): return "ordinary"
	if row.get("fixture",{}).get("role")!="shop" or not row.has("generation") or r.custody.owner!=r.custody.context or p["merchant-sold"]!=r.custody.context or r.custody.get("container")!=row.container: return "invalid"
	if p.get("sold-by")!=row.character or p.has("merchandise") or p.has("household") or p.has("stock-day") or p.has("stock-soul"): return "invalid"
	if not p.get("sold-day") is String or not p["sold-day"].is_valid_int() or str(int(p["sold-day"]))!=p["sold-day"]: return "invalid"
	var sold := int(p["sold-day"])
	if sold<0 or sold>day or r.state.quest or r.state.summoned or r.state.equipped or not r.state.bindings.is_empty() or r.has("money"): return "invalid"
	var shop: Dictionary = items().loot.definition(policy().get("types",{}).get(str(int(row.type)),""),"merchant")
	if not shop.ok: return "invalid"
	var disposition: Dictionary = shop.record.value.sold
	if disposition.has("fixture") and disposition.fixture!=row.fixture.record: return "invalid"
	if disposition.mode!="buyback" or r.profile not in disposition.goods: return "invalid"
	return "expired" if day-sold>=int(disposition.days) else "buyback"

func cart_in_use(actor: String) -> bool:
	var a := items()
	for binding in a._contexts.values():
		for context in binding.contexts.values():
			var capacity: Dictionary = context.get("capacity",{})
			if capacity.get("kind")!="wagon" or capacity.actor!=actor: continue
			for container in a.collections._containers.values():
				if container.context==context.id and not a.collections._members[a._id_key(container.id)].is_empty(): return true
	return false

func _roll(s: Dictionary, key: String, size: int, rng: RefCounted) -> int:
	var draw: Dictionary = items()._draw(s,key,size,rng)
	if not draw.ok: s.failed = true
	return draw.get("value",0)

func _pick(s: Dictionary, pool: String, rng: RefCounted) -> bool:
	var pick: Dictionary = items().loot._pick(s,"stock-"+str(s.selected.size()),pool,rng)
	if not pick.ok: return false
	s.selected.append(pick.value)
	return true

func _group(s: Dictionary, group: int, rng: RefCounted, row: int, modifier := -1) -> bool:
	var house := modifier<0
	if group in [6,12]: group = 6 if s.appearance.gender=="male" else 12
	var pool: Array = _policy.groups.get(str(group),[])
	if group==4:
		# DFU's MagicItem subtype 0 tests the rarity at template zero.
		if not house:
			var base: Dictionary = items().definitions.query("item-spell.inputs","catalog","dfu-item-000")
			if not base.ok: return false
			var rarity := int(base.record.value.data.rarity)
			if rarity>s.quality or _roll(s,"magic-chance-"+str(row),100,rng)>=chance(modifier,rarity): return true
		return _pick(s,_policy.magic,rng)
	if group==7 or house:
		if pool.is_empty(): return false
		for i in (1 if house else books(s.quality)):
			var index := _roll(s,"choice-%d-%d"%[row,i],pool.size(),rng)
			s.selected.append({"profile":pool[index]})
		return true
	for i in pool.size():
		var id: String = pool[i]
		var base: Dictionary = items()._profile(id)
		if not base.ok: return false
		var rarity := int(base.base.rarity)
		if rarity>s.quality: continue
		if _roll(s,"chance-%d-%d"%[row,i],100,rng)>=chance(modifier,rarity): continue
		var pick := {"profile":id}
		if base.profile.type=="oil":
			var limits: Array = _policy.oil
			pick.quantity = int(limits[0])+_roll(s,"oil-%d-%d"%[row,i],int(limits[1])-int(limits[0])+1,rng)
		s.selected.append(pick)
	if group==23 and modifier==0:
		# Remaining classic vehicles have no supported constructor. Preserve
		# each eligible zero-percent test without issuing an unusable object.
		for id in _policy.unstocked_transport:
			var t: Dictionary = items().definitions.query("item-spell.inputs","catalog",id)
			if not t.ok: return false
			if int(t.record.value.data.rarity)<=s.quality: _roll(s,"excluded-%d-%s"%[row,id],100,rng)
	return true

func _resolve(s: Dictionary, shop: Dictionary, rng: RefCounted) -> bool:
	s.selected = []
	s.failed = false
	match s.role:
		"shop":
			for id in shop.guaranteed: s.selected.append({"profile":id})
			if shop.recipe>0 and _roll(s,"recipe",100,rng)<shop.recipe and not _pick(s,_policy.recipes,rng): return false
			for i in shop.pairs.size():
				var pair: Array = shop.pairs[i]
				if not _group(s,int(pair[0]),rng,i,int(pair[1])): return false
		"guild":
			# Resolve both partitions once, independently of view entitlement.
			var count := guild_count(s.quality)
			for i in count:
				if not _pick(s,_policy.magic,rng): return false
			s.selected.append({"profile":_policy.spellbook,"supply":true})
			var keys: Array = _policy.souls.keys()
			keys.sort()
			for i in count:
				var soul := ""
				if _roll(s,"filled-"+str(i),100,rng)<_policy.filled:
					soul = keys[_roll(s,"soul-"+str(i),keys.size(),rng)]
				s.selected.append({"profile":_policy.trap,"supply":true,"soul":soul})
		"private","storage":
			if s.type>=21: return true
			var choices: Array = _policy.bands[band(s.model)][s.type]
			var group := int(choices[_roll(s,"group",choices.size(),rng)])
			var threshold := 100
			while true:
				if not _group(s,group,rng,s.selected.size()): return false
				threshold >>= 1
				if _roll(s,"continue-"+str(threshold),100,rng)>=threshold: break
		_: return false
	return not s.failed

func _prepare(s: Dictionary, request: Dictionary, container: Dictionary, shop: Dictionary) -> bool:
	var a := items()
	var c: RefCounted = a._core.get_ref()
	var lease: Dictionary = c.item_random_source(a,request.session)
	if not lease.ok: return false
	if not s.resolved:
		if not _resolve(s,shop,lease.source): return false
		s.resolved = true
	if s.selected.size()>a.collections.MAX_PLAN_ENTRIES: return false
	for i in s.selected.size():
		var picked: Dictionary = s.selected[i]
		if s.units.size()==i: s.units.append({"draws":{},"decisions":{"profile":picked.profile}})
		var unit: Dictionary = s.units[i]
		if unit.has("record"): continue
		var prepared: Dictionary
		if picked.has("supply"):
			prepared = a._fresh_spellbook(picked.profile,{"custody":request.context,"id":request.context})
		else:
			if picked.has("quantity"): unit.decisions.quantity = picked.quantity
			var args := request.merged({"body":picked.get("body",s.body),"level":s.level})
			prepared = a.prepare_generated(args,{"pool":[picked.profile],"worn":false},unit)
		if not prepared.ok: return false
		if picked.has("enchantment"):
			prepared = a.enchantments.apply(prepared.record,picked.enchantment)
			if not prepared.ok: return false
			if s.role=="guild": prepared.record.state.knowledge.identity = true
		var r: Dictionary = prepared.record
		r["revision"] = 1
		r["custody"] = {"context":request.context,"owner":request.context,"container":container.duplicate()}
		var tag := "household" if s.role in ["private","storage"] else "merchandise"
		r.state.provenance[tag] = request.context
		r.state.provenance["stock-day"] = str(s.day)
		if picked.has("soul"):
			r.value = int(_policy.trap_value)+int(_policy.souls.get(picked.soul,0))
			r.state.provenance["stock-soul"] = picked.soul
			r.state.knowledge = {"identity":true,"soul":true}
		var check: Dictionary = a.collections._policy(r)
		if not check.ok or (check.cap>0 and r.quantity>check.cap): return false
		if (r.kind in a.Data.SPECIAL_TYPES or r.state.enchanted) and not a.special_record(r): return false
		unit.record = r
	return true

func refresh(owner: RefCounted, id: String, row: Dictionary, day: int, shop: Dictionary, guard: Callable) -> bool:
	var a := items()
	var c: RefCounted = a._core.get_ref()
	if owner!=c.world.fixtures or not is_same(owner.records.get(id),row) or not publishing.is_empty() or c._save_capture: return false
	if c.world.trade.protects(id): return false
	if not guard.is_valid() or not guard.call() or day!=c.world.collection_now()/DAY or policy().is_empty(): return false
	var room: RefCounted = c.placed_people.live
	if room==null or row.fixture.room!=room.room or row.fixture.establishment!=room.establishment: return false
	if row.fixture.role=="shop":
		var source: Dictionary = a.loot.definition(_policy.types.get(str(int(row.type)),""),"merchant")
		if not source.ok or shop!=source.record.value: return false
	elif not shop.is_empty(): return false
	var role: String = row.fixture.role
	var interval := int(shop.days if role=="shop" else (_policy.guild_days if role=="guild" else _policy.house_days))
	if row.has("generation") and not due(int(row.generation.day),day,interval):
		if role!="shop" or shop.sold.mode=="retire": return true
		var expired := {}
		for r in a.collections._records(row.container):
			match resale(r,row,day):
				"invalid": return false
				"expired": expired[a._id_key(r.id)] = {}
		if expired.is_empty(): return true
		var removal := {"session":a._scope,"context":id,"request":"expiry-"+str(day),"action":"restock"}
		if not a._begin(removal): return false
		publishing = removal
		var removed: Dictionary = a.collections._commit(c.world,removal,expired,[],"restock",Callable(),func():return {"ok":guard.call()})
		publishing = {}
		return a._end(removed).ok
	if not a.visit_custody.settled() or c._save_capture: return false
	if not pending.has(id):
		var form: Dictionary = a.loot._player_appearance(a._scope)
		var mapping: Dictionary = a.loot.definition("ph-player-armor","pool")
		var level: Dictionary = c.actors.level_summary(a._scope,c.player_actor)
		if form.is_empty() or not mapping.ok or not level.ok: return false
		var body: Dictionary = a.loot._player_form(mapping.record.value,form)
		if body.is_empty(): return false
		pending[id] = {"day":day,"role":role,"type":int(row.type),"quality":int(row.quality),"model":int(row.model),
			"input":{"session":a._scope},"appearance":form,"body":body.body,"level":level.view.actual,
			"units":[],"selected":[],"resolved":false,"draws":{}}
	var s: Dictionary = pending[id]
	if s.day!=day:
		# Carry the assigned decisions forward to the latest authorized day.
		# No intermediate generation may become visible.
		s.day = day
		for unit in s.units:
			if unit.has("record"): unit.record.state.provenance["stock-day"] = str(day)
	var request := {"session":a._scope,"context":id,"request":"stock-"+str(s.day),"action":"restock"}
	if not a._begin(request): return false
	publishing = request
	var success := _publish(s,request,row,shop,guard)
	publishing = {}
	a._end({"ok":success})
	if success: pending.erase(id)
	return success

func _publish(s: Dictionary, request: Dictionary, row: Dictionary, shop: Dictionary, guard: Callable) -> bool:
	var a := items()
	var w: RefCounted = a._core.get_ref().world
	if not _prepare(s,request,row.container,shop): return false
	var plan := {}
	var categories := []
	var remaining := 0
	for r: Dictionary in a.collections._records(row.container):
		var origin: Dictionary = r.state.provenance
		if r.custody.owner!=request.context or r.custody.context!=request.context: return false
		match resale(r,row,s.day):
			"invalid": return false
			"expired":
				plan[a._id_key(r.id)] = {}
				continue
		if origin.get("merchandise",origin.get("household"))!=request.context or a.visit_custody.property_kind(r)=="protected":
			remaining += 1
			continue
		if origin.get("stock-day")!=str(row.get("generation",{}).get("day",-1)): return false
		plan[a._id_key(r.id)] = {}
	if remaining+s.units.size()>a.collections.MAX_PLAN_ENTRIES: return false
	for unit in s.units:
		var r: Dictionary = unit.record.duplicate(true)
		r["id"] = {"category":r.identity_category,"number":"pending-"+str(categories.size())}
		categories.append(r.identity_category)
		plan[a._id_key(r.id)] = r
	var fence := func(): return {"ok":guard.call() and publishing==request and is_same(w.fixtures.records.get(request.context),row) and w.collection_now()/DAY==s.day}
	if plan.is_empty():
		var target: Dictionary = a.collections._container(w,request,row.container)
		if not target.ok or not w.collection_admit({"session":a._scope,"collection":target.record,"action":"restock"}).ok or not fence.call().ok: return false
	else:
		var result: Dictionary = a.collections._commit(w,request,plan,categories,"restock",Callable(),fence)
		if not result.ok: return false
	row["generation"] = {"version":1,"day":s.day,"empty":s.units.is_empty()}
	return true

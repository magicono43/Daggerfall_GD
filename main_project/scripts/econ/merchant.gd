extends RefCounted
## ECON owns only the open audience and the checked intent. All item
## membership and quantities are read from the current ITEM collections.
const Buildings = preload("res://scripts/world/building_routes.gd")
const Access = preload("res://scripts/econ/provider_access.gd")
const Words = preload("res://scripts/ui/talk_words.gd")
var _world: WeakRef
var _sequence := 0
var _route := {}
var _shop := {}
var _contact := {}
var _sources := {}
var _eligible := {}
var _selection := {}
var _revision := -1
var _empty := ""

func _init(w: RefCounted) -> void: _world = weakref(w)
func world() -> RefCounted: return _world.get_ref()
func core() -> RefCounted: return world()._core.get_ref()
func shell() -> RefCounted: return core().placed_people.shell.get_ref()
func active() -> bool: return not _route.is_empty()
func selling() -> bool: return _route.get("mode") in ["sell","combined"]
func buying() -> bool: return _route.get("mode")!="sell"
func day() -> int: return world().collection_now()/86400000
func sequence() -> int: return _route.get("sequence",-1)
func selection() -> Dictionary: return _selection.duplicate(true)
func phrase(key: String, fallback: String) -> String: return Words.line(shell(),"trade."+key,fallback)
func empty_reason() -> String: return _empty

func close() -> void:
	if not active(): return
	var kind: String = _route.kind
	_route = {}
	_shop = {}
	_contact = {}
	_sources = {}
	_eligible = {}
	_selection = {}
	_empty = ""
	_revision = -1
	if kind=="guild": core().placed_people.guild.close()
	if kind=="merchant": core().conversation.close()

func browse_shelf(offer: Dictionary) -> bool:
	return not active() and offer.access.session==world()._scope and offer.access.allowed

func redeem(offer: Dictionary) -> bool:
	if not world().fixtures.confirm_shelf(self,offer): return false
	return _open("shelf",offer,"buy")

func merchant(owner: RefCounted, claim: Dictionary) -> bool:
	if owner!=core().conversation or owner.menu!=claim or claim.service.capability not in ["sell","sell-repair"]: return false
	return _open("merchant",claim,"sell")

func guild(visit: RefCounted) -> Dictionary:
	if visit!=core().placed_people.guild or visit.route.id not in ["items","souls","sell"] or not visit.benefits().current(visit,visit.route.id): return {"ok":false}
	return {"ok":_open("guild",visit.claim,"sell" if visit.route.id=="sell" else "buy"),"kind":"browse"}

func _staff(room: RefCounted) -> Dictionary:
	var result := {}
	for r in room.rows.values():
		if not r.provider or not core().placed_people.bound(r): continue
		var service := Access.resolve(room,r)
		Access.regional(core(),world()._scope,room,service)
		if service.get("capability") not in ["sell","sell-repair"] or service.reason!="" or service.owner!=room.establishment: continue
		if not result.is_empty(): return {}
		result = {"actor":r.actor,"revision":r.revision,"service":service}
	return result

func contact(claim: Dictionary) -> Dictionary:
	if _contact.is_empty() or _route.get("claim")!=claim: return {}
	return _contact.duplicate(true)

func _current() -> bool:
	var c := core()
	var w := world()
	var room: RefCounted = c.placed_people.live
	if not active() or room==null or _route.session!=w._scope or room.establishment!=_route.establishment or _route.day!=day() or _route.actor!=c.player_actor or c._save_capture or c.calendar.pending() or c.calendar.committing(): return false
	if not w._state.access.permitted or not w.unclaimed_physical_context(w._scope).ok: return false
	var claim: Dictionary = _route.claim
	var hours := Buildings.hours(c,w._scope,room.region,room.rule)
	if not hours.ok or hours.holiday or hours.locked or not hours.permission: return false
	match _route.kind:
		"shelf":
			if _shop.require_staff and _staff(room)!=_route.staff: return false
			return w.fixtures.current(claim.target,claim.access)
		"merchant":
			return c.conversation.menu==claim and c.placed_people.speaking(claim,true) and claim.service.reason=="" and claim.service.provider==claim.actor and (not buying() or hours.allowed)
		"guild":
			var visit: RefCounted = c.placed_people.guild
			return visit.claim==claim and visit.route==_route.entitlement and visit.benefits().current(visit,_route.service) and claim.service.reason in ["","restricted","closed"]
	return false

func _open(kind: String, claim: Dictionary, mode: String) -> bool:
	var c := core()
	var room: RefCounted = c.placed_people.live
	if active() or room==null or not shell().windows.top().is_empty(): return false
	_shop = {}
	_contact = {}
	var policy: Dictionary = c.items.stock.policy()
	if policy.is_empty(): return false
	var profile: String = policy.types.get(str(int(room.rule.type)),"")
	if kind!="guild":
		var read: Dictionary = c.items.loot.definition(profile,"merchant")
		if not read.ok: return false
		_shop = read.record.value
		if kind=="merchant" and _shop.combined and claim.service.ownership=="establishment": mode = "combined"
	else: profile = "stock-sources"
	var staff := {}
	if kind=="shelf" and _shop.require_staff:
		staff = _staff(room)
		if staff.is_empty():
			_shop = {}
			return false
	if kind!="shelf":
		_contact = c.interactions.target().get("target",{})
		if _contact.get("actor")!=claim.actor:
			_contact = {}
			_shop = {}
			return false
	var entitlement: Dictionary = c.placed_people.guild.route.duplicate(true) if kind=="guild" else {}
	_sequence += 1
	_route = {"kind":kind,"mode":mode,"session":world()._scope,"actor":c.player_actor,"day":day(),"sequence":_sequence,
		"claim":claim.duplicate(true),"establishment":room.establishment,"provider":claim.get("actor",staff.get("actor","")),
		"service":entitlement.get("id",claim.get("service",{}).get("service","shelf")),"entitlement":entitlement,"staff":staff,
		"price_inputs":{"region":room.region,"quality":int(room.rule.quality),"type":int(room.rule.type),"policy":profile,
			"market":{"ready":false,"reason":"regional_exchange_pending"}}}
	if not _current() or not _collect(room) or not _current():
		_reset_failed()
		return false
	_revision = c.items.inventory_revision()
	var view: RefCounted = shell().inventory_view
	if not view.open().ok:
		_reset_failed()
		return false
	view.mode = "select"
	view.category = "all"
	view.notice = _empty
	view._focus = "mode-select"
	return true

func _reset_failed() -> void:
	# The caller still owns refusal and releasing the audience.
	_route.kind = "failed"
	close()

static func visible_at_guild(r: Dictionary, entitlement: Dictionary) -> bool:
	if entitlement.get("kind")!="authorized": return false
	if entitlement.id=="souls": return r.kind=="soul-container"
	return entitlement.id=="items" and (r.kind!="soul-container" or entitlement.souls)

func _collect(room: RefCounted) -> bool:
	var c := core()
	var fixtures: RefCounted = world().fixtures
	var rows := []
	if _route.kind=="shelf": rows.append(_route.claim.target.fixture)
	elif _route.mode=="combined":
		for f in room.fixtures.values():
			if f.facts.role=="shop": rows.append(f.facts)
		if rows.is_empty(): return false
	elif _route.kind=="guild" and buying():
		var source: String = room.establishment+"|guild"
		rows.append({"room":room.room,"establishment":room.establishment,"id":source,"role":"guild","record":"guild","stock":source})
	for f: Dictionary in rows:
		var row: Dictionary = fixtures.ensure(f)
		var id: String = fixtures.custody(f.id)
		if row.is_empty() or not c.items.stock.refresh(fixtures,id,row,day(),_shop,_current): return false
		_sources[id] = {"source":f.stock,"inventory":row.container,"context":id,"generation":row.generation.duplicate()}
		for r: Dictionary in c.items.collections._records(row.container):
			if r.state.provenance.has("merchant-sold"):
				if c.items.stock.resale(r,row,day())!="buyback": return false
				_add(r,"buyback",f.stock)
				continue
			if r.state.provenance.get("merchandise")!=id: continue
			if _route.kind=="guild" and not visible_at_guild(r,_route.entitlement): continue
			_add(r,"buy",f.stock)
	if buying() and _eligible.is_empty():
		var empty := _sources.values().all(func(s): return s.generation.empty)
		_empty = phrase("empty","There is nothing here.") if empty else phrase("depleted","There is nothing left.")
	if selling():
		var view: RefCounted = shell().inventory_view
		var local: Dictionary = c.items.collections.projection(view.requester.get_ref(),view.context,view.context.inventory)
		if not local.ok: return false
		for r: Dictionary in local.entries:
			if _can_sell(r): _add(r,"sell",r.custody.context)
		if _shop.get("accept",[1]).is_empty() or _eligible.is_empty():
			_empty = phrase("none","I buy nothing.") if _shop.get("accept",[1]).is_empty() else phrase("refuse","You have nothing I wish to buy.")
	return true

func _can_sell(r: Dictionary) -> bool:
	var c := core()
	var view: RefCounted = shell().inventory_view
	if r.custody.get("container")!=view.context.inventory or view.context.actor!=c.player_actor or r.custody.context!=view.context.context or r.state.equipped or r.state.quest or r.state.summoned or not r.state.bindings.is_empty() or r.has("money"): return false
	var request := {"session":_route.session,"context":view.context.context,"request":"merchant-check"}
	if not c.items.collections.access(view.requester.get_ref(),request,r).ok or not c.items.collections._state_check(view.requester.get_ref(),request,r,"merchant-offer").ok: return false
	if _route.kind=="guild": return r.state.enchanted
	if r.profile=="dfu-item-093" and c.items.stock.cart_in_use(c.player_actor): return false
	# Buyers follow the resolved item classification even for groups
	# absent from generated shelves, e.g. furniture at type 7.
	var definition: Dictionary = c.items.definitions.query("item-spell.inputs","catalog",r.definition.record)
	if not definition.ok: return false
	for mapping: String in definition.record.value.mappings:
		if not mapping.begins_with("group:"): continue
		var group := int(mapping.get_slice(":",1))
		if _shop.accept.any(func(value):return int(value)==group): return true
	return false

func _add(r: Dictionary, direction: String, source: String) -> void:
	_eligible[core().items._id_key(r.id)] = {"direction":direction,"source":source,"id":r.id.duplicate(),"revision":r.revision,
		"available":r.quantity,"custody":r.custody.duplicate(true),"eligible":true,
		"generation":_sources.get(r.custody.context,{}).get("generation",{}).duplicate(),
		"disposition":_shop.sold.duplicate(true) if direction=="buyback" else {}}

func list_items(remote: bool) -> Array:
	var entries := []
	for line in _eligible.values():
		if (line.direction!="sell")!=remote: continue
		var found: Dictionary = core().items.inspect(_route.session,line.id)
		if found.ok and found.record.revision==line.revision and found.record.custody==line.custody: entries.append(found.record)
	return entries

func check(target: Dictionary, amount: int) -> Dictionary:
	var stale := {"ok":false,"kind":"obsolete"}
	if not _current() or core().items.inventory_revision()!=_revision or target.get("merchant")!=sequence(): return stale
	if not target.get("id") is Dictionary or not target.id.get("number") is String or target.id.get("category") not in ["item","stack"]: return stale
	var line: Dictionary = _eligible.get(core().items._id_key(target.id),{})
	if line.is_empty() or line.id!=target.id or target.get("item_revision")!=line.revision or target.get("inventory")!=line.custody.container: return stale
	var read: Dictionary = core().items.inspect(_route.session,target.id)
	if not read.ok or read.record.custody!=line.custody or read.record.revision!=line.revision or read.record.quantity!=line.available: return stale
	if line.direction=="sell":
		if not _can_sell(read.record): return stale
	elif world().fixtures.records.get(line.custody.context,{}).get("generation")!=line.generation: return stale
	if line.direction=="buyback" and core().items.stock.resale(read.record,world().fixtures.records.get(line.custody.context,{}),day())!="buyback": return stale
	if amount<1 or amount>line.available: return {"ok":false,"kind":"quantity"}
	return {"ok":true,"intent":line.duplicate(true).merged({"quantity":amount,"route":_route.duplicate(true),"inventory_revision":_revision})}

func available() -> bool:
	return _current() and core().items.inventory_revision()==_revision

func select(target: Dictionary, amount: int) -> Dictionary:
	var result := check(target,amount)
	if result.ok: _selection = result.intent.duplicate(true)
	return result

func revalidate(intent: Dictionary) -> bool:
	if _selection.is_empty() or intent!=_selection: return false
	var target := {"merchant":intent.route.sequence,"id":intent.id,"item_revision":intent.revision,"inventory":intent.custody.container}
	if check(target,intent.quantity).get("intent")==intent: return true
	# A stale audience cannot become current again if the obstruction
	# clears. Only the exact issued intent can invalidate this audience.
	var view: RefCounted = shell().inventory_view
	if view.trading:
		if not view.quantity_draft.is_empty(): view.cancel_quantity()
		if view.active():
			view.feedback = ""
			view.close()
	if active(): close()
	return false

func clear() -> void: _selection = {}

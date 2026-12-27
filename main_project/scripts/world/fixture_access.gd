extends RefCounted
## WORLD joins the occupied LOC instance to live permissions. The optional
## participant supplies decisions, never a replacement collision or ITEM owner.
const Buildings = preload("res://scripts/world/building_routes.gd")
const Policy = preload("res://scripts/data/placed_policy.gd")
var _world: WeakRef
var _participant: WeakRef
var records := {}
var creating := ""
var changing := false
var _sequence := 0
var _offer := {}

func _init(world: RefCounted) -> void:
	_world = weakref(world)

func retire() -> void:
	_participant = null
	_offer.clear()
	records.clear()
	creating = ""

func bind(owner: Object, scope: String, participant: RefCounted) -> bool:
	var w: RefCounted = _world.get_ref()
	if owner==null or owner!=w._core.get_ref().provider or scope.is_empty() or scope!=w._scope or _participant!=null or participant==null: return false
	for method in ["property_context","property_revision","inspect_private","browse_shelf"]:
		if not participant.has_method(method): return false
	_participant = weakref(participant)
	return true

func participant() -> RefCounted:
	return null if _participant==null else _participant.get_ref()

func revision() -> int:
	var provider := participant()
	return -1 if provider==null else provider.property_revision()

## A deed owner compares and commits its own authority exactly once. No
## blanket change to private furniture. Only retain-in-place plans are
## supported. A sale with outstanding contents needs a different disposition.
func change_property(owner: RefCounted, scope: String, establishment: String, acquire: bool, expected: int) -> bool:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	if owner==null or owner!=participant() or scope!=w._scope or scope.is_empty() or expected!=revision(): return false
	if changing or not creating.is_empty() or c.busy() or c._save_capture or not owner.has_method("property_plan") or not owner.has_method("commit_property"): return false
	var room: RefCounted = c.placed_people.live
	if (room==null or room.establishment!=establishment) and not records.values().any(func(entry):return entry.fixture.establishment==establishment): return false
	var item: RefCounted = c.items.visit_custody
	var before: Dictionary = item.property_contents(self,scope,records,establishment)
	if not before.ok: return false
	var request := {"session":scope,"property":establishment,"actor":c.player_actor,"acquire":acquire,"revision":expected,"fixtures":before.rows}
	var required := {}
	for id: String in before.rows:
		var decisions := []
		for unit: Dictionary in before.rows[id].units:
			if not acquire: return false
			decisions.append({"deposit":"retain","household":"convey","protected":"preserve"}[unit.kind])
		required[id] = decisions
	changing = true
	var plan: Variant = owner.property_plan(request.duplicate(true))
	var committed := false
	if plan is Dictionary and plan==required and scope==w._scope and owner==participant() and expected==revision() and item.property_contents(self,scope,records,establishment)==before:
		committed = owner.commit_property(request)==true and revision()!=expected
	changing = false
	return committed

func context(request: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	var t: Dictionary = request.target
	var room: RefCounted = c.placed_people.live
	if not t.has_all(["ticket","fixture","activation","id","hit","shape","collider","policy"]) or not t.fixture is Dictionary or not t.hit is Array or t.hit.size()!=3: return {"ok":false}
	if not t.hit.all(func(n):return (n is int or n is float) and is_finite(float(n))): return {"ok":false}
	if changing or room==null or t.get("ticket")!=w._ticket or not c.interactions._current(t): return {"ok":false}
	var f: Dictionary = t.fixture
	var facts := {"ok":true,"session":w._scope,"target":t.id,"actor":c.player_actor,"revision":w.interaction_revision(),
		"quest":"none","allowed":w._state.access.permitted,"inspection":"none","required":[],"property":"ordinary",
		"authority":revision(),"role":f.role,"establishment":room.establishment}
	var p := participant()
	var access := {}
	if p!=null:
		var decision: Variant = p.property_context(f.duplicate(true),c.player_actor)
		if not decision is Dictionary or revision()!=facts.authority: return {"ok":false}
		access = decision
	match f.role:
		"shop":
			var hours := Buildings.hours(c,w._scope,room.region,room.rule)
			if not hours.ok: return {"ok":false}
			facts.property = "shop"
			facts.stock = f.stock
			facts.hour = int(c.calendar.query().timestamp)/3600000
			facts.allowed = facts.allowed and hours.allowed and access.get("trade",true)==true
		"reading":
			facts.work = f.work
			facts.allowed = facts.allowed and (not f.members or access.get("member")==true)
		"private","storage":
			if f.role=="storage" and access.get("owner")==c.player_actor and access.get("property")==room.establishment:
				facts.property = "owned"
				facts.owner = c.player_actor
			else:
				facts.property = "private"
	return facts

func browse(t: Dictionary, facts: Dictionary) -> bool:
	var p := participant()
	if not current(t,facts) or facts.property!="shop" or browsing(): return false
	var production := p==null
	if production: p = _world.get_ref().trade
	_sequence += 1
	var offer := {"sequence":_sequence,"target":t.duplicate(true),"access":facts.duplicate(true)}
	if p.browse_shelf(offer.duplicate(true))!=true or not current(t,facts): return false
	_offer = offer
	if production:
		var opened: bool = p.redeem(offer.duplicate(true))
		close_shelf()
		return opened
	return true

func browsing() -> bool:
	return not _offer.is_empty()

func close_shelf() -> void:
	_offer.clear()

## ECON may redeem only the original offer, once, immediately before its
## own admission. No price, item or legal effect is committed here.
func confirm_shelf(owner: RefCounted, offer: Dictionary) -> bool:
	if owner==null or owner!=(participant() if participant()!=null else _world.get_ref().trade) or _offer.is_empty() or _offer!=offer: return false
	close_shelf()
	return current(offer.target,offer.access)

func current(t: Dictionary, facts: Dictionary) -> bool:
	var w: RefCounted = _world.get_ref()
	return t.get("category")=="fixture" and facts.get("allowed")==true and w.interaction_access({"session":t.get("session"),"actor":facts.get("actor"),"target":t})==facts

static func custody(id: String) -> String:
	return "fixture-"+id.sha256_text()

func context_current(value: Dictionary) -> bool:
	var id: String = value.get("id","")
	return (records.has(id) or (not creating.is_empty() and creating==id)) and value==_world.get_ref().custody_context(id)

func open(t: Dictionary, facts: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	if not creating.is_empty() or not current(t,facts): return {}
	if facts.property=="private":
		var p := participant()
		if p==null or p.inspect_private(t.fixture.duplicate(true),facts.actor)!=true or not current(t,facts): return {}
	elif facts.property!="owned": return {}
	var row := ensure(t.fixture)
	if row.is_empty() or not current(t,facts): return {}
	var id := custody(t.id)
	if facts.property=="private":
		if not c.items.stock.refresh(self,id,row,w.collection_now()/86400000,{},func(): return current(t,facts)): return {}
	return {"context":id,"inventory":row.container.duplicate(true)}

func ensure(f: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	var room: RefCounted = c.placed_people.live
	if room==null or not creating.is_empty() or f.get("room")!=room.room or f.get("establishment")!=room.establishment: return {}
	if f.get("role")=="guild":
		var source: String = room.establishment+"|guild"
		if not w.trade.active() or f!={"room":room.room,"establishment":room.establishment,"id":source,"role":"guild","record":"guild","stock":source}: return {}
	elif not f.get("record") is String or room.fixtures.get(room.room[2]+"/"+f.record,{}).get("facts")!=f: return {}
	var id := custody(f.id)
	if not records.has(id):
		creating = id
		var bound: Dictionary = c.items.bind_world_collection(w,w._scope,w.custody_context(id))
		if not bound.ok:
			creating = ""
			return {}
		var create := {"session":w._scope,"context":id,"request":"create-"+id,"action":"create","name":"furniture"}
		var made: Dictionary = c.items.collections.execute(w,create)
		creating = ""
		if not made.ok:
			c.items.release_world_collection(w,w._scope,id,{})
			return {}
		c.items.collections.release_delivery(w,create)
		var model := int(room.fixtures.get(room.room[2]+"/"+f.record,{}).get("model",-1))
		records[id] = {"fixture":f.duplicate(true),"host":room.host,"source":room.source,"container":made.collection.id,
			"type":int(room.rule.type),"quality":int(room.rule.quality),"model":model,
			"character":w.discovery._facts().character,"version":2}
	return records[id] if records[id].fixture==f else {}

## Validate dormant storage against the same resolved occurrence and actual
## RMB record. Share each decoded block only for this validation call.
func validate(rows: Variant) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var loc: Node = w._assembly()
	if not rows is Dictionary: return w.fail("Invalid furniture custody.")
	var rooms := {}
	var blocks := {}
	for id: String in rows:
		var entry: Variant = rows[id]
		if not entry is Dictionary: return w.fail("Missing fixture.")
		var fields := ["fixture","host","source","container","type","quality","model","character","version"]
		if entry.has("generation"):
			fields.append("generation")
			var g: Variant = entry.generation
			if not Policy.Streets.exact(g,["version","day","empty"]) or g.version!=1 or not Policy.N.integer(g.day,0,9007199254740991) or not g.empty is bool: return w.fail("Invalid retained generation.")
		if not Policy.Streets.exact(entry,fields) or entry.version!=2 or not Policy.Geo.valid_ref(entry.host) or not entry.container is Dictionary: return w.fail("Invalid furniture record "+id)
		var f: Variant = entry.fixture
		if not f is Dictionary or not f.has("role"): return w.fail("Missing furniture role.")
		var stock: bool = f.role in ["shop","guild"]
		if stock and not entry.has("generation"): return w.fail("Missing stock marker.")
		if not Policy.Streets.exact(f,["id","room","record","establishment","role","stock" if stock else "container"]) or not Policy.room_key(f.room) or not Policy.ID.stable_id(f.record) or f.role not in ["storage","private","shop","guild"]: return w.fail("Invalid storage binding "+id)
		var room: Array = f.room
		var key := Policy.address(room)
		if not rooms.has(key):
			var town := Buildings.site(loc.registry,entry.host,room[0],room[2])
			if town.get("layout")!=room[1]: return w.fail("Missing furniture site "+key)
			var input: Dictionary = loc.registry.point_query("layout.inputs",{"op":"street-input","site":room[1],"placement":room[2]})
			if input.get("kind")=="not_classic":
				var layout: Dictionary = loc.registry.query("layout.inputs",room[1].get_slice("#",0),room[1].get_slice("#",1))
				if layout.ok: input = {"ok":true,"data":layout.record.value.data}
			if not input.ok: return w.fail("Missing furniture layout "+key)
			var plan: Dictionary = input.data.location_assembly
			if not plan.doorways.interiors.any(func(i):return i.id==room[4] and i.placement==room[2] and i.building==room[3]): return w.fail("Missing storage room "+key)
			var occurrence: Array = plan.streets.blocks.filter(func(b):return b.id==room[2])
			if occurrence.size()!=1: return w.fail("Missing storage placement "+key)
			var block: String = occurrence[0].block
			if not blocks.has(block):
				var decoded: Dictionary = loc.layouts.decode_block(loc.registry,block)
				if not decoded.ok: return w.fail("Missing furniture source "+block)
				var index := {}
				for r: Dictionary in decoded.definition.records:
					if r.type=="model" and r.get("record_context")=="interior" and (r.get("object_type")==3 or decoded.definition.get("mode")=="authored"):
						index[r.id] = r
				blocks[block] = index
			var profile: Dictionary = loc.registry.point_query("world.arrivals",{"op":"placed","host":entry.host,"room":room,"region":town.region})
			var rule: Dictionary = Buildings.Areas.building_policy(town,room[2],room[3]).get("access",{})
			if not profile.ok or rule.is_empty(): return w.fail("Missing property definition "+key)
			rooms[key] = {"index":blocks[block],"host":entry.host,"source":Policy.source(occurrence[0]),"profile":profile,"type":rule.type,"quality":rule.quality,"faction":rule.faction}
		var binding: Dictionary = rooms[key]
		if entry.host!=binding.host or entry.source!=binding.source or entry.type!=binding.type or entry.quality!=binding.quality or f.establishment!=Policy.address(room.slice(0,4)) or not f.id is String or custody(f.id)!=id: return w.fail("Foreign stock binding "+key)
		if f.role=="guild":
			if f.record!="guild" or entry.model!=-1 or f.id!=f.establishment+"|guild" or f.stock!=f.id or binding.type not in [11,14] or binding.faction in [0,510]: return w.fail("Unresolved guild chapter "+key)
			continue
		var model: Dictionary = binding.index.get(f.record,{})
		var spec: Dictionary = binding.profile.fixtures.get(f.record,{})
		if entry.host!=binding.host or entry.source!=binding.source or model.get("building_id")!=room[3]: return w.fail("Storage source changed "+key)
		var role: String = spec.get("role",Policy.classify(binding.profile.furniture,model.get("model_id",-1),binding.type) if model.get("object_type")==3 else "decoration")
		var expected: String = Policy.fixture_id(room,spec.get("id",f.record))
		if spec.get("model",model.get("resource",model.get("model_id")))!=model.get("resource",model.get("model_id")) or expected!=f.id or custody(expected)!=id or role!=f.role or entry.model!=model.get("model_id",-1):
			return w.fail("Furniture source changed "+key)
		if (stock and f.stock!=expected+"|"+spec.get("stock","stock")) or (not stock and f.container!=spec.get("container","household")):
			return w.fail("Furniture disposition required for "+key+"/"+f.record)
	return {"ok":true}

func links(rows: Dictionary, items: Dictionary, day: int) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var found := {}
	for container: Dictionary in items.get("containers",[]):
		if not rows.has(container.context):
			if container.context.begins_with("fixture-") or container.name=="furniture": return w.fail("Orphan furniture container.")
			continue
		if container.owner!=container.context or container.name!="furniture" or found.has(container.context): return w.fail("Ambiguous furniture custody.")
		found[container.context] = container.id
	for context in items.get("contexts",{}).values():
		if context.id.begins_with("fixture-") and not rows.has(context.id): return w.fail("Orphan furniture context.")
	for r in items.get("possessions",[]):
		var p: Dictionary = r.state.provenance
		var id: String = r.custody.context
		var entry: Dictionary = rows.get(id,{})
		var stock: bool = entry.get("fixture",{}).get("role") in ["shop","guild"]
		if p.has("merchant-sold") or p.has("sold-day") or p.has("sold-by"):
			if w._core.get_ref().items.stock.resale(r,entry,day) not in ["expired","buyback"]: return w.fail("Invalid resale binding.")
			continue
		if not stock and not p.has("merchandise") and not p.has("household") and not p.has("stock-day") and not p.has("stock-soul"): continue
		var generation: Dictionary = entry.get("generation",{})
		if generation.is_empty() or generation.empty or p.get("merchandise" if stock else "household")!=id or p.get("stock-day")!=str(int(generation.day)) or r.custody.get("container")!=entry.container or r.custody.owner!=id or p.has("merchandise")==p.has("household"): return w.fail("Incompatible merchandise origin.")
		if stock and (r.state.equipped or r.state.quest or r.state.summoned): return w.fail("Unavailable merchandise.")
		if entry.fixture.role=="guild":
			if r.kind=="soul-container":
				var source: Dictionary = w._core.get_ref().items.stock.policy()
				var soul: String = p.get("stock-soul","missing")
				if source.is_empty() or r.profile!=source.trap or (soul!="" and not source.souls.has(soul)) or r.value!=int(source.trap_value)+int(source.souls.get(soul,0)): return w.fail("Unknown retained soul.")
			elif r.kind!="spellbook" and (not r.state.enchanted or not r.state.knowledge.get("identity",false)): return w.fail("Invalid magic merchandise.")
		elif p.has("stock-soul"): return w.fail("Foreign soul binding.")
	for id: String in rows:
		var key := id+":"+id
		if items.get("contexts",{}).get(key)!=w.custody_context(id) or items.get("native",{}).get("requesters",{}).get(key)!="world" or found.get(id)!=rows[id].container: return w.fail("Unresolved furniture contents "+id)
	return {"ok":true}

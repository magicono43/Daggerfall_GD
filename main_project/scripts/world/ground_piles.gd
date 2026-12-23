extends RefCounted
## WORLD retains placement/visit identity. ITEM retains the only contents.
## _work is one synchronous drop, released after owned commitment/delivery.
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Layout = preload("res://scripts/data/layout_inputs.gd")
var _world: WeakRef
var records := {}
var serial := 0
var _work := {}
func _init(world: RefCounted) -> void: _world = weakref(world)
func core() -> RefCounted: return _world.get_ref()._core.get_ref()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"ground_drop_rejected","reason":reason}
func context(id: String) -> Dictionary:
	return {"id":id,"custody":id,"pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"money":core().items.money.custody_binding(core().items.definitions)}
func contexts() -> Array:
	var result := []
	for id: String in records: result.append(context(id))
	return result
func context_current(v: Dictionary) -> bool:
	return (records.has(v.get("id")) or _work.get("id") == v.get("id")) and v == context(v.id)
func authorization(owner: Object, request: Dictionary) -> Dictionary:
	if _work.is_empty() or owner != _work.owner.get_ref() or request.get("context") != _work.id or request.get("session") != _world.get_ref()._scope: return {"ok":false}
	if request.has("action") and request.merged({"context":_work.request.context},true) != _work.request: return {"ok":false}
	return {"ok":true,"value":context(_work.id)}
func requires_guard(request: Dictionary) -> bool:
	return not _work.is_empty() and request.get("destination") == _work.get("container")
func current(owner: Object) -> bool:
	if _work.is_empty() or owner != _work.owner.get_ref(): return false
	var c: RefCounted = core()
	var read: Dictionary = c.items.inspect(_work.request.session,_work.request.id)
	var placement: Dictionary = c.placement.prepare_ground_pile(_world.get_ref(),_work.request.session)
	var coins_current: bool = not _work.request.has("selection") or c.items.collections.coin_selection(_work.record.custody.container,_work.request.profile) == _work.request.selection
	return read.ok and read.record == _work.record and coins_current and placement == _work.placement and _world.get_ref().unclaimed_physical_context(_work.request.session).ok
func drop(owner: Object, request: Dictionary, revision: int) -> Dictionary:
	var c: RefCounted = core()
	var scope: String = _world.get_ref()._scope
	# Neither the dormant dungeon visit nor exterior expiry owns an
	# interior building deposit. Refuse before selecting art or moving items.
	if _world.get_ref()._state.get("area",{}).get("kind") == "building": return fail("Cannot leave an item here.")
	if _world.get_ref().outdoors() and (c.calendar.committing() or c.calendar.pending()): return fail("Finish pending game time before dropping.")
	if not _work.is_empty() or owner != c.provider or request.get("session") != scope or request.get("context") != c.player_actor or not c.snapshot().ready or c.busy() or not _world.get_ref().unclaimed_physical_context(scope).ok: return fail("A current unclaimed world placement is required.")
	if not N.integer(request.get("quantity"),1,2147483647) or not c.items.Data.Paths.valid_id(request.get("request","")) or serial >= 9007199254740991: return fail("Enter a supported positive whole quantity.")
	var read: Dictionary = c.items.inspect(scope,request.get("id",{}))
	var inventory: Dictionary = c.interactions._context.get("inventory",{})
	if not read.ok or read.record.revision != revision or read.record.custody.get("container") != inventory or (not request.has("selection") and request.quantity > read.record.quantity): return fail("The selected carried item changed.")
	if not c.items.ordinary_encounter_record(read.record) and not c.items.utility.qualified_record(read.record): return fail("This item requires its gameplay drop provider.")
	var placement: Dictionary = c.placement.prepare_ground_pile(_world.get_ref(),scope)
	if not placement.ok: return placement
	var visual: Dictionary = c.items.definitions.query("av.world-presentation","catalog","dropped-loot")
	if not visual.ok or visual.record.value.kind != "dropped-loot": return fail("Dropped-loot presentation unavailable.")
	# Cosmetic entropy only. The selected stable profile is a current pile fact;
	# rebinding/restore never samples again or advances gameplay RNG.
	var variants: Array = visual.record.value.variants
	var entropy: PackedByteArray = OS.get_entropy(4)
	if entropy.size() != 4: return fail("Cosmetic pile selection unavailable.")
	var appearance: String = variants[int(entropy.decode_u32(0))%variants.size()]
	var present: Dictionary = presentation_ready(appearance)
	if not present.ok: return present
	serial += 1
	var id := "pile-"+str(serial)
	_work = {"id":id,"owner":weakref(owner),"record":read.record.duplicate(true),"placement":placement,"request":{},"appearance":appearance}
	var bound: Dictionary = c.items.bind_ground_pile(_world.get_ref(),scope,context(id))
	if not bound.ok: _work.clear(); return bound
	var create := {"session":scope,"context":id,"request":"create-"+id,"action":"create","name":"ground"}
	var made: Dictionary = c.items.collections.execute(_world.get_ref(),create)
	if not made.ok: c.items.release_ground_pile(_world.get_ref(),scope,id,{}); _work.clear(); return made
	var container: Dictionary = made.collection.id
	c.items.collections.release_delivery(_world.get_ref(),create)
	_work.container = container
	var transfer := {"session":scope,"context":request.context,"request":request.request,"action":"transfer","id":request.id,"quantity":request.quantity,"destination":container,"mode":"automatic"}
	if request.has("selection"):
		transfer.action = "transfer_coins"; transfer["selection"] = request.selection.duplicate(true); transfer["profile"] = request.profile
	_work.request = transfer
	var moved: Dictionary = c.items.collections.execute(owner,transfer)
	if moved.get("committed",false):
		c.items.collections.release_delivery(owner,transfer)
		moved.pile = records[id].duplicate(true)
	else: c.items.release_ground_pile(_world.get_ref(),scope,id,container)
	_work.clear()
	return moved

## Called only in ITEM's callback-free final publication, before delivery.
func publish_drop(outdoor: Dictionary) -> void:
	var state: Dictionary = _world.get_ref()._state
	var support: Dictionary = _work.placement.support.duplicate(true)
	support.erase("ticket")
	records[_work.id] = {"id":_work.id,"container":_work.container.duplicate(),"layout":state.layout,
		"visit":state.visit.id,"placement":_work.placement.position.duplicate(),"support":support,"appearance":_work.appearance}
	if outdoor.has("clock"): records[_work.id]["dropped_at_ms"] = outdoor.clock.last_ms

## Outdoor custody outlives the loaded pixel. Never expose an Area or
## target across an unavailable support boundary. Its data stays with ITEM.
func supported(r: Dictionary) -> bool:
	if r.support.get("policy") != "terrain-static-v1": return true
	var w: RefCounted = _world.get_ref()
	var pos: Array = r.placement
	return w.residency.subject_coverage(Vector3(pos[0],pos[1],pos[2])) == "ready"

func target_current(t: Dictionary) -> bool:
	var r: Dictionary = records.get(t.get("id"),{})
	if r.is_empty() or r.layout != _world.get_ref()._state.get("layout") or t.get("ticket",{}).is_empty(): return false
	if r.has("dropped_at_ms") and (not core().items.outdoor.accessible(r.id) or not supported(r)): return false
	return t.get("category") == "ordinary" and t.get("container") == r.container and t.get("context") == r.id and t.get("position") == r.placement and t.ticket == _world.get_ref().native_layout_ticket(r.layout)
func collect_empty() -> void:
	for id: String in records.keys(): collect_one(id)
func collect_one(id: String) -> void:
	var c := core()
	if not records.has(id) or _work.get("id") == id or c.interactions.pile_pending(id) or c.interactions._lease.get("target",{}).get("id") == id: return
	if c.items.release_ground_pile(_world.get_ref(),_world.get_ref()._scope,id,records[id].container).ok:
		records.erase(id)
		c.interactions.remove_pile_target(id)

func snapshot() -> Dictionary:
	var saved := records.duplicate(true)
	for r: Dictionary in saved.values():
		if r.has("dropped_at_ms"): r.dropped_at_ms = str(r.dropped_at_ms)
	return {"serial":serial,"records":saved}
func hydrate(ground: Dictionary) -> void:
	serial = int(ground.serial)
	records = ground.records.duplicate(true)
	for r: Dictionary in records.values():
		if r.has("dropped_at_ms"): r.dropped_at_ms = int(r.dropped_at_ms)
func validate(value: Variant, world: Dictionary) -> Dictionary:
	if not value is Dictionary or value.size() != 2 or not N.integer(value.get("serial"),0,9007199254740991) or not value.get("records") is Dictionary: return fail("Complete ground-pile owner state required.")
	var identity := {}
	var placements := {}
	var blocks := {}
	for id in value.records:
		var r: Variant = value.records[id]
		if not id is String or not r is Dictionary or not r.get("layout") is String: return fail("Ground-pile record required.")
		var traversal: Dictionary = world.get("traversal",{})
		var outside: bool = traversal.has("exterior") and r.get("layout") == traversal.exterior
		if outside and not core().items.outdoor.timestamp(r.get("dropped_at_ms")): return fail("Outdoor drop requires its exact original game timestamp.")
		if not outside and r.has("dropped_at_ms"): return fail("Only exterior drops have an outdoor timestamp.")
		if r.size() != 6+int(r.has("appearance"))+int(outside) or r.get("id") != id or not id.begins_with("pile-") or not IDs.valid(id.trim_prefix("pile-")) or id.trim_prefix("pile-").length() > str(int(value.serial)).length() or (id.trim_prefix("pile-").length() == str(int(value.serial)).length() and id.trim_prefix("pile-") > str(int(value.serial))) or (not outside and r.get("layout") != traversal.get("dungeon",world.get("layout"))) or r.get("visit") != world.get("visit",{}).get("id"): return fail("Stable pile identity and original visit required.")
		var display: Dictionary = core().items.definitions.query("av.world-presentation","catalog",appearance(r))
		if not display.ok or display.record.value.kind != "billboard": return fail("Required saved pile billboard unavailable.")
		var present: Dictionary = presentation_ready(appearance(r))
		if not present.ok: return present
		if not r.get("container") is Dictionary or r.container.get("category") != "container" or not IDs.valid(r.container.get("number")) or not r.get("placement") is Array or r.placement.size() != 3 or not r.placement.all(func(v): return (v is float or v is int) and is_finite(float(v)) and absf(float(v)) < 1000000) or not r.get("support") is Dictionary or not r.support.get("ok",false): return fail("Typed container, bounded placement and LOC support required.")
		if outside:
			var surface: Variant = r.support.get("record")
			if identity.is_empty():
				var host: String = world.get("area",{}).get("parent_site",world.get("location",""))
				if traversal.has("site"):
					var home: Dictionary = _world.get_ref().routes().saved_home(world)
					if not home.ok: return fail("Saved dungeon host is unavailable.")
					host = home.route.site
				var binding := Layout.lookup(core().items.definitions,r.layout)
				if not binding.ok or binding.record.value.kind != "layout" or binding.record.value.data.get("location") != host or not binding.record.value.data.get("placements") is Array:
					return fail("Saved exterior layout is not bound to this site.")
				identity = binding.record.identity
				for placement: Dictionary in binding.record.value.data.placements:
					if placement.context == "exterior": placements[placement.id] = placement.block
			if r.support.get("policy") == "terrain-static-v1":
				var ref: Variant = r.support.get("surface")
				if r.support.size() != 3 or r.support.ok != true or not ref is String or not preload("res://scripts/data/geography_inputs.gd").valid_ref(ref): return fail("Invalid terrain pile support.")
				var entry: Dictionary = core().items.definitions.query("world.terrain",ref.get_slice("#",0),ref.get_slice("#",1))
				if not entry.ok or entry.record.value.kind != "surface": return fail("Missing terrain pile surface.")
				continue
			if r.support.size() != 3 or r.support.get("ok") != true or r.support.get("policy") != "original-static-geometry-v1" or not surface is Dictionary or surface.size() != 3 or not surface.get("layout") is Dictionary or surface.layout != identity or not placements.has(surface.get("placement")) or not surface.get("record") is String:
				return fail("Outdoor support must belong to the saved exterior.")
			if not _surface_exists(placements[surface.placement],surface.record,blocks):
				return fail("Missing original outdoor support record.")
	return {"ok":true}

## Check scoped references even while the exterior is dormant. Ordinary
## ground needs only the block declaration. Decode each model-bearing block
## at most once per validation. MOVE still proves the actual contact on entry.
func _surface_exists(block: String, record: String, blocks: Dictionary) -> bool:
	var registry: RefCounted = core().items.definitions
	if not blocks.has(block):
		var read := Layout.lookup(registry,block)
		if not read.ok or read.record.value.kind != "block": return false
		blocks[block] = {"ground":read.record.value.data.get("format") == "RMB"}
	var facts: Dictionary = blocks[block]
	if record == "@ground": return facts.ground
	if not facts.has("models"):
		var decoded: Dictionary = _world.get_ref()._assembly().layouts.decode_block(registry,block)
		if not decoded.ok: return false
		facts.models = {}
		for entry: Dictionary in decoded.definition.records:
			if entry.type == "model": facts.models[entry.id] = true
	return facts.models.has(record)

func appearance(record: Dictionary) -> String:
	if record.has("appearance"): return str(record.appearance)
	# Existing G1 records had only a procedural mound. A stable fallback renders
	# those unchanged facts without sampling cosmetic or gameplay RNG on load.
	return "dropped-loot-216-0"
func presentation_ready(profile: String) -> Dictionary:
	var resources: RefCounted = core().placement.assembly.presentation
	var definition: Dictionary = resources.definition(profile,"billboard")
	if not definition.ok: return definition
	for frame: Dictionary in definition.value.frames:
		var image: Dictionary = resources.image(frame,0)
		if not image.ok: return fail("Required dropped-loot image unavailable.")
	return {"ok":true}
func validate_links(world: Dictionary, item: Dictionary) -> Dictionary:
	var claims := {}
	var piles: Dictionary = world.get("piles",{}).get("records",{})
	var containers := {}
	if not piles.is_empty():
		for container: Dictionary in item.get("containers",[]):
			if not piles.has(container.context): continue
			if container.owner != container.context or containers.has(container.context): return fail("Conflicting pile custody.")
			containers[container.context] = container.id
	for r: Dictionary in piles.values():
		var key: String = r.id+":"+r.id
		if item.get("contexts",{}).get(key) != context(r.id) or item.get("native",{}).get("requesters",{}).get(key) != "world": return fail("Pile requires its actual WORLD/ITEM context.")
		if containers.get(r.id) != r.container or claims.has(r.container.number): return fail("Missing or conflicting pile container.")
		claims[r.container.number] = true
	for key in item.get("native",{}).get("requesters",{}):
		if item.native.requesters[key] == "world" and not world.get("piles",{}).get("records",{}).has(item.contexts[key].id) and world.get("treasure",{}).get(item.contexts[key].id,{}).get("status") != "assigned": return fail("Orphan WORLD pile custody.")
	return {"ok":true}
func retire() -> void: records.clear(); serial = 0; _work.clear()

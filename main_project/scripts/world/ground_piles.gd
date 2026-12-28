extends RefCounted
## WORLD retains placement/visit identity. ITEM retains the only contents.
## _work is one synchronous drop, released after owned commitment/delivery.
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Layout = preload("res://scripts/data/layout_inputs.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Location = preload("res://scripts/world/location_context.gd")
const Context = preload("res://scripts/save/native_context.gd")
# Host-space pixels select candidates only. No terrain claims or scene handles.
var _pixels := {}
var _pixel_by_id := {}
var _supports := {}
var _checked_serial := -1
var _checked_clock := -1
var _local := {}
var _visible := {}
var _layout := -1
var _activation := -1
var _terrain := -1
var _world: WeakRef
var records := {}
var serial := 0
var _work := {}
func _init(world: RefCounted) -> void: _world = weakref(world)
func core() -> RefCounted: return _world.get_ref()._core.get_ref()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"ground_drop_rejected","reason":reason}
func owns_container(id: String, container: Dictionary) -> bool:
	if container.is_empty(): return false
	if _work.get("id") == id: return _work.get("container") == container
	return records.get(id,{}).get("container") == container

func context(id: String) -> Dictionary:
	return _world.get_ref().custody_context(id)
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
	if not c.items.ordinary_encounter_record(read.record) and not c.items.utility.qualified_record(read.record) and not c.items.quest.movable(read.record,false): return fail("This item requires its gameplay drop provider.")
	if read.record.state.summoned and not c.items.utility.allows_drop(read.record):
		return {"ok":false,"kind":"summoned_restricted"}
	var placement: Dictionary = c.placement.prepare_ground_pile(_world.get_ref(),scope)
	if not placement.ok: return placement
	var address := {}
	var w: RefCounted = _world.get_ref()
	if w.outdoors() and (w._state.has("traversal") or w.spatial.active()):
		if not w.spatial.active(): return fail("Outdoor placement has no active geographic frame.")
		address = _address(w.spatial._route,w._state.layout,placement.position)
		if address.is_empty(): return fail("Outdoor placement has no stable geographic binding.")
		if placement.support.policy == "terrain-static-v1":
			address["bed"] = w.residency._window.coverage.support_key(address.point)
			if address.bed.is_empty(): return fail("Outdoor support is no longer available.")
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
	_work = {"id":id,"owner":weakref(owner),"record":read.record.duplicate(true),"placement":placement,"request":{},"appearance":appearance,"address":address}
	var bound: Dictionary = c.items.bind_world_collection(_world.get_ref(),scope,context(id))
	if not bound.ok: _work.clear(); return bound
	var create := {"session":scope,"context":id,"request":"create-"+id,"action":"create","name":"ground"}
	var made: Dictionary = c.items.collections.execute(_world.get_ref(),create)
	if not made.ok: c.items.release_world_collection(_world.get_ref(),scope,id,{}); _work.clear(); return made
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
	else: c.items.release_world_collection(_world.get_ref(),scope,id,container)
	_work.clear()
	return moved

## Called only in ITEM's callback-free final publication, before delivery.
func publish_drop(outdoor: Dictionary) -> void:
	var state: Dictionary = _world.get_ref()._state
	var support: Dictionary = _work.placement.support.duplicate(true)
	support.erase("ticket")
	records[_work.id] = {"id":_work.id,"container":_work.container.duplicate(),"layout":state.layout,
		"visit":state.visit.id,"placement":_work.placement.position.duplicate(),"support":support,"appearance":_work.appearance}
	if outdoor.has("clock"):
		records[_work.id]["dropped_at_ms"] = outdoor.clock.last_ms
		records[_work.id]["exterior"] = _work.address
	_index(records[_work.id])

# Resolve under the original terrain host even when a different dungeon
# or building is occupied. No live town, scene offset or current visit here.
func _address(route: Dictionary, layout: String, position: Array, batch := {}) -> Dictionary:
	var p := Context.unpack(position)
	var point := Routes.exterior_point(route,p)
	if not point.ok: return {}
	var registry: RefCounted = core().items.definitions
	var street := Location.saved_street(registry,layout,point.pixel,p,Vector3.ZERO,batch)
	if not street.ok: return {}
	var version := ""
	if not street.town.is_empty():
		var area: Dictionary = registry.point_query(Routes.DOMAIN,{"op":"area","host":layout,"site":street.town})
		if not area.ok: return {}
		version = area.area.version
	return {"host":route.site,"point":point,"town":street.town,"version":version}

# A mapped standalone floor owns its own host, without a dungeon visit
# route. Older unclocked local-only records retain the local profile.
func _saved_route(state: Dictionary) -> Dictionary:
	var routes: RefCounted = _world.get_ref().routes()
	if state.has("traversal"): return routes.saved_home(state).get("route",{})
	if state.get("area",{}).get("kind") != "exterior": return {}
	var anchors: Array = routes.anchors(state.layout,"exterior")
	if anchors.size() != 1 or not anchors[0].has("coverage") or anchors[0].site != state.get("location") or anchors[0].coverage != state.get("spatial",{}).get("coverage"): return {}
	return anchors[0]

func _index(r: Dictionary) -> void:
	_activation = -1
	if not r.has("dropped_at_ms"):
		_local[r.id] = r
		return
	var point: Dictionary = r.get("exterior",{}).get("point",{})
	if point.is_empty():
		var w: RefCounted = _world.get_ref()
		point = Routes.exterior_point(w.routes().saved_home(w._state).route,Context.unpack(r.placement))
	var pixel := Vector2i(point.pixel[0],point.pixel[1])
	if not _pixels.has(pixel): _pixels[pixel] = {}
	_pixels[pixel][r.id] = r
	_pixel_by_id[r.id] = pixel

func forget(id: String) -> void:
	var r: Dictionary = records[id]
	if r.has("dropped_at_ms"):
		var pixel: Vector2i = _pixel_by_id[id]
		_pixels[pixel].erase(id)
		if _pixels[pixel].is_empty(): _pixels.erase(pixel)
		_pixel_by_id.erase(id)
		_supports.erase(id)
	_local.erase(id)
	_visible.erase(id)
	records.erase(id)

func _candidates(areas: RefCounted) -> Array:
	if not _world.get_ref().outdoors(): return _local.values()
	var found := [] if _world.get_ref()._state.has("traversal") else _local.values()
	if _pixels.is_empty() or areas._window == null or areas._window.coverage == null: return found
	for pixel: Vector2i in areas._window.coverage.active:
		if _pixels.has(pixel): found.append_array(_pixels[pixel].values())
	return found

func _contact(areas: RefCounted, r: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if r.get("exterior",{}).has("bed") and areas._window.coverage.support_key(r.exterior.point) != r.exterior.bed:
		return fail("Saved outdoor terrain changed.")
	return core().placement.validate_ground_pile(w,w._scope,w._ticket,r)

# Covered destination check. A dormant pile has already passed the durable
# reference and custody checks. It never expands the player's landing window.
func verify_destination(areas: RefCounted) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	for r: Dictionary in _candidates(areas):
		if r.layout != w._state.layout: continue
		if r.has("dropped_at_ms") and not areas.ready(Context.unpack(r.placement),0.0): continue
		var checked := _contact(areas,r)
		if not checked.ok: return checked
	return {"ok":true}

# Crossings recheck the departing bindings. While streaming, only a
# membership change, ITEM mutation or rescheduled deposit needs new proof.
func can_retire(streaming := false) -> bool:
	if not _work.is_empty(): return false
	if _visible.is_empty(): return true
	var items: RefCounted = core().items
	if streaming and _checked_serial == items._serial and _checked_clock == items.outdoor.revision: return true
	for id: String in _visible:
		if _visible[id].has("dropped_at_ms") and not items.outdoor.check_binding(id).ok: return false
	_checked_serial = items._serial
	_checked_clock = items.outdoor.revision
	return true

# Borrowed synchronously by MOVE and detection. Invalidate on actual
# registration changes, never on a presentation tick or an origin shift.
func resident() -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if records.is_empty() or w._ticket.is_empty() or not w._source.is_empty(): return {}
	if not w.outdoors() or not w.spatial.active():
		_visible.clear()
		_supports.clear()
		_layout = -1
		return _local
	var areas: RefCounted = w.residency
	if not areas._live or areas._window == null or areas._window.coverage == null: return {}
	var terrain: int = areas._window.coverage.revision
	if _layout == w._ticket.serial and _activation == areas.revision and _terrain == terrain: return _visible
	var next := {}
	var supports := {}
	for r: Dictionary in _candidates(areas):
		if r.layout != w._state.layout or areas.subject_coverage(Context.unpack(r.placement)) != "ready": continue
		if not r.has("dropped_at_ms"):
			next[r.id] = r
			continue
		var bed: RefCounted = areas._window.coverage.active[_pixel_by_id[r.id]]
		supports[r.id] = bed.get_instance_id()
		if _supports.get(r.id) != supports[r.id] or _layout != w._ticket.serial:
			var contact := _contact(areas,r)
			if not contact.ok:
				if core().snapshot().ready and not w.crossing.busy() and not areas.failed: areas._recover(contact.reason)
				return {}
		next[r.id] = r
	_checked_serial = -1
	_supports = supports
	_visible = next
	_layout = w._ticket.serial
	_activation = areas.revision
	_terrain = terrain
	return _visible

func supported(r: Dictionary) -> bool:
	return resident().has(r.id)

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
	if c.items.release_world_collection(_world.get_ref(),_world.get_ref()._scope,id,records[id].container).ok:
		forget(id)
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
		_index(r)
func validate(value: Variant, world: Dictionary) -> Dictionary:
	if not value is Dictionary or value.size() != 2 or not N.integer(value.get("serial"),0,9007199254740991) or not value.get("records") is Dictionary: return fail("Complete ground-pile owner state required.")
	var identity := {}
	var route := {}
	var placements := {}
	var blocks := {}
	var checked_visuals := {}
	var streets := {}
	for id in value.records:
		var r: Variant = value.records[id]
		if not id is String or not r is Dictionary or not r.get("layout") is String: return fail("Ground-pile record required.")
		var traversal: Dictionary = world.get("traversal",{})
		var outside: bool = traversal.has("exterior") and r.get("layout") == traversal.exterior
		if not world.has("traversal") and r.has("dropped_at_ms"):
			if not r.has("exterior") or r.layout != world.get("layout"): return fail("Standalone outdoor placement required.")
			outside = true
		if not outside and preload("res://scripts/world/dungeon_visit.gd").unvisited(world): return fail("Unvisited dungeon cannot own ground drops.")
		if outside and not core().items.outdoor.timestamp(r.get("dropped_at_ms")): return fail("Outdoor drop requires its exact original game timestamp.")
		if not outside and r.has("dropped_at_ms"): return fail("Only exterior drops have an outdoor timestamp.")
		if r.size() != 6+int(r.has("appearance"))+int(outside)+int(outside and r.has("exterior")) or r.get("id") != id or not id.begins_with("pile-") or not IDs.valid(id.trim_prefix("pile-")) or id.trim_prefix("pile-").length() > str(int(value.serial)).length() or (id.trim_prefix("pile-").length() == str(int(value.serial)).length() and id.trim_prefix("pile-") > str(int(value.serial))) or (not outside and r.get("layout") != traversal.get("dungeon",world.get("layout"))) or r.get("visit") != world.get("visit",{}).get("id"): return fail("Stable pile identity and original visit required.")
		if r.has("appearance") and not r.appearance is String: return fail("Invalid pile appearance.")
		var visual := appearance(r)
		if not checked_visuals.has(visual):
			var display: Dictionary = core().items.definitions.query("av.world-presentation","catalog",visual)
			if not display.ok or display.record.value.kind != "billboard": return fail("Required saved pile billboard unavailable.")
			var present := presentation_ready(visual)
			if not present.ok: return present
			checked_visuals[visual] = true
		if not r.get("container") is Dictionary or r.container.get("category") != "container" or not IDs.valid(r.container.get("number")) or not r.get("placement") is Array or r.placement.size() != 3 or not r.placement.all(func(v): return (v is float or v is int) and is_finite(float(v)) and absf(float(v)) < 1000000) or not r.get("support") is Dictionary or not r.support.get("ok",false): return fail("Typed container, bounded placement and LOC support required.")
		if outside:
			var surface: Variant = r.support.get("record")
			if identity.is_empty():
				route = _saved_route(world)
				if route.is_empty(): return fail("Saved terrain host is unavailable.")
				var host: String = route.site
				var binding := Layout.lookup(core().items.definitions,r.layout)
				if not binding.ok or binding.record.value.kind != "layout" or binding.record.value.data.get("location") != host or not binding.record.value.data.get("placements") is Array:
					return fail("Saved exterior layout is not bound to this site.")
				identity = binding.record.identity
				for placement: Dictionary in binding.record.value.data.placements:
					if placement.context == "exterior": placements[placement.id] = placement.block
			var address := _address(route,r.layout,r.placement,streets)
			if address.is_empty(): return fail("Outdoor position is outside the saved frame.")
			if r.has("exterior"):
				if not r.exterior is Dictionary: return fail("Invalid outdoor placement.")
				if r.support.get("policy") == "terrain-static-v1":
					var bed: Variant = r.exterior.get("bed")
					if not bed is String or bed.length()!=64 or not bed.is_valid_hex_number(false): return fail("Missing outdoor support identity.")
					address["bed"] = bed
				if not N.equal_input(address,r.exterior): return fail("Changed outdoor scope or placement.")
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
		if item.native.requesters[key] == "world" and not world.get("fixtures",{}).has(item.contexts[key].id) and not world.get("piles",{}).get("records",{}).has(item.contexts[key].id) and world.get("treasure",{}).get(item.contexts[key].id,{}).get("status") != "assigned": return fail("Orphan WORLD pile custody.")
	return {"ok":true}
func retire() -> void:
	_pixels.clear()
	_pixel_by_id.clear()
	_supports.clear()
	_local.clear()
	_visible.clear()
	_layout = -1
	records.clear()
	serial = 0
	_work.clear()

extends RefCounted
## WORLD keeps installed bindings apart from the scheduler's provisional
## samples. Only simulation-boundary callers change this table. Queries
## borrow synchronously, no caller owns a node or an asynchronous reader.
const Surface = preload("res://scripts/world/terrain_surface.gd")
const Cell = Surface.Cell
const Routes = Surface.Routes
const Display = preload("res://scripts/av/terrain_display.gd")
const SIDES := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
var root: Node3D
var anchor: Dictionary
var fit: Dictionary
var display := Display.new()
var active := {}
var revision := 0 # Installed physical bindings only. Decoration retains support.
var links := {}
var _window: WeakRef
var _home: Vector2i
var _decorations := {}
var _views := {}
var art_error := ""

func register_view(view: Node3D) -> bool:
	if not view.has_meta("exterior_art"): return true
	var art: RefCounted = view.get_meta("exterior_art")
	if not art.preview(display._season).ok: return false
	art.publish()
	var id := view.get_instance_id()
	_remember(id,weakref(art))
	# The provisional host leaves its viewport before joining live space.
	# Rollback also detaches and restores the source. Keep neither alive.
	if view != root and not view.tree_exiting.is_connected(_unregister):
		view.tree_exiting.connect(_unregister.bind(id))
		view.tree_entered.connect(_remember.bind(id,weakref(art)))
	return true

func _remember(id: int, art: WeakRef) -> void:
	_views[id] = art

func _unregister(id: int) -> void:
	_views.erase(id)

func season(value: String) -> void:
	var views := []
	for ref_: WeakRef in _views.values():
		var view: RefCounted = ref_.get_ref()
		if view != null: views.append(view)
	var result := display.season(value,views)
	art_error = "" if result.ok else result.get("reason","Required seasonal art unavailable.")
	if not result.ok: return
	# Ordinary season changes only swap the sheet. A replacement can
	# change facing or alpha policy and therefore require separate draws.
	for binding: RefCounted in active.values():
		if not is_instance_valid(binding.scenery) or binding.cell.detail==null or binding.cell.detail.groups.is_empty(): continue
		if binding.scenery.has_meta("combined") != (binding.art.combined.material!=null):
			binding.decorate()
var _dry: Rect2
var _northwest: Vector2

func _init(window: RefCounted, host: Node3D, route: Dictionary, floor_fit: Dictionary, av: RefCounted, options: Dictionary) -> void:
	_window = weakref(window)
	root = host
	anchor = route
	fit = floor_fit
	_home = Vector2i(anchor.pixel[0],anchor.pixel[1])
	_northwest = Vector2(-anchor.tile_origin[0],anchor.tile_origin[1]-128)*Routes.TILE_METRES
	var extent: Dictionary = route.get("extent",{})
	if not extent.is_empty():
		var low := Routes.Frame.vector(extent.minimum)
		var high := Routes.Frame.vector(extent.maximum)
		_dry = Rect2(low.x,low.z,high.x-low.x,high.z-low.z)
	display.configure(av,options,window._clock.query().calendar.season)
	root.set_meta("terrain_owner",weakref(self))
	if not register_view(root): art_error = "Required host art unavailable."

func close() -> void:
	for p: Vector2i in active.keys(): remove(p)
	_views.clear()
	if is_instance_valid(root): root.remove_meta("terrain_owner")
	root = null
	display = null

func _unlink(p: Vector2i) -> void:
	for direction: Vector2i in SIDES:
		var q := p+direction
		if links.has(q): links[q].erase(p)
	links.erase(p)

func remove(p: Vector2i) -> void:
	_unlink(p)
	_decorations.erase(p)
	if active.has(p):
		active[p].close()
		active.erase(p)
		revision += 1

func usable(p: Vector2i) -> bool:
	return active.has(p) and active[p].usable(root)

func installed(p: Vector2i) -> RefCounted:
	var w: RefCounted = _window.get_ref()
	if w == null or not w._current() or not usable(p): return null
	return active[p].cell

func recheck() -> bool:
	# A private destination has changed Jolt spaces, or LOC has rolled back.
	var w: RefCounted = _window.get_ref()
	if w == null: return false
	for p: Vector2i in active.keys():
		if active[p].attach(root): continue
		if w._required.has(p) or w._batch.has(p): return false
		# A broken speculative neighbor cannot invalidate the committed
		# player pose. Isolate it and rebind on the next demand.
		remove(p)
		w._unstage(w._slots[p])
		if not w._queue.has(p): w._queue.append(p)
	return true

func decorate() -> void:
	var pixel: Vector2i = _decorations.keys()[0]
	_decorations.erase(pixel)
	if usable(pixel): active[pixel].decorate()

func stage(slot: Dictionary, lease: Dictionary, region: String) -> RefCounted:
	return Surface.new(slot.cell,lease,anchor,fit,display,region)

## Compare shared values exactly, including the four neighboring values
## that determine slopes, transition rules and displayed vertex normals.
static func _matches(a: RefCounted, b: RefCounted, direction: Vector2i) -> bool:
	var step := direction.x+direction.y*Cell.STRIDE
	var first := Cell.index(maxi(direction.x,0)*Cell.SIDE,maxi(direction.y,0)*Cell.SIDE)
	for n in Cell.SIDE+1:
		var i := first+n*(1 if direction.x == 0 else Cell.STRIDE)
		var j := i-step*Cell.SIDE
		if a._excluded[i] != b._excluded[j] or a._surface[i] != b._surface[j]: return false
		for offset: int in [0,1,-1,Cell.STRIDE,-Cell.STRIDE]:
			if a._heights[i+offset] != b._heights[j+offset] or a._water[i+offset] != b._water[j+offset] or a._visual[i+offset] != b._visual[j+offset]: return false
	return true

## A pair of vertical queries just inside each bank proves the actual
## transforms, scale, collider and surface orientation in this Jolt space.
func _bank(binding: RefCounted, side: Vector2i) -> bool:
	var space := root.get_world_3d().direct_space_state
	for along: float in [0.125,Routes.PIXEL_METRES*0.5+0.125,Routes.PIXEL_METRES-0.125]:
		var edge := 0.0625 if side.x+side.y < 0 else Routes.PIXEL_METRES-0.0625
		var x := along if side.x == 0 else edge
		var z := along if side.y == 0 else edge
		if binding.pixel == _home and binding._hole.has_point(Vector2(x,z)/Cell.STEP): continue
		var sample: Dictionary = binding.cell.ground([x,z])
		# TerrainSurface vertices are body-local. Distant bodies carry a
		# horizontal base in addition to the floating origin on their parent.
		var position: Vector3 = binding.body.global_transform*binding._position(x/Cell.STEP,z/Cell.STEP,sample.height_m)
		var ray := PhysicsRayQueryParameters3D.create(position+Vector3.UP,position-Vector3.UP,Surface.PROBE_LAYER)
		var hit := space.intersect_ray(ray)
		if hit.get("collider") != binding.body or hit.position.distance_to(position) > Surface.TOLERANCE or hit.normal.dot(sample.normal) < 0.9999: return false
	return true

func _conflict(a: RefCounted, b: RefCounted, reason: String) -> Dictionary:
	return {"ok":false,"pair":[a.pixel,b.pixel],"reason":"Terrain %s %s [%s] / %s [%s]" % [reason,a.pixel,a.lease.revision,b.pixel,b.lease.revision]}

func _check(group: Dictionary, physical: bool) -> Dictionary:
	for p: Vector2i in group:
		var a: RefCounted = group[p]
		for side: Vector2i in SIDES:
			var q := p+side
			if group.has(q) and side.x+side.y < 0: continue
			var b: RefCounted = group.get(q,active.get(q))
			if b == null: continue
			if physical:
				if not b.usable(root) or not _bank(a,side) or not _bank(b,-side): return _conflict(a,b,"collision mismatch")
			elif not _matches(a.cell,b.cell,side): return _conflict(a,b,"sample mismatch")
	return {"ok":true}

## The only exchange. No awaits, physics steps, observer callbacks or
## rendered frames between detachment and either commitment or rollback.
func exchange(group: Dictionary) -> Dictionary:
	var result := _check(group,false)
	if not result.ok: return result
	for p: Vector2i in group:
		if active.has(p): active[p].detach()
	for p: Vector2i in group:
		if not group[p].attach(root):
			result = Cell.fail("Terrain registration failed at %s [%s]" % [p,group[p].lease.revision])
			break
	if result.ok: result = _check(group,true)
	if not result.ok:
		for candidate: RefCounted in group.values(): candidate.detach()
		for p: Vector2i in group:
			if active.has(p) and not active[p].attach(root): remove(p)
		return result
	for p: Vector2i in group:
		remove(p)
		active[p] = group[p]
		revision += 1
		links[p] = {}
		_decorations[p] = true
	for p: Vector2i in group:
		for direction: Vector2i in SIDES:
			var q := p+direction
			if not active.has(q): continue
			links[p][q] = active[q].lease.assignment
			links[q][p] = active[p].lease.assignment
	return result

## Each caller supplies ONE closed footprint. Two disjoint consumers do
## not require a link merely because they stand in adjacent interiors.
func path(pixels: Dictionary) -> bool:
	for p: Vector2i in pixels:
		if not usable(p): return false
		if pixels.size() == 1: continue
		for dir: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
			var q := p+dir
			if pixels.has(q) and (not active.has(q) or links[p].get(q) != active[q].lease.assignment or links[q].get(p) != active[p].lease.assignment):
				return false
	return true

func point(projected: Dictionary) -> Dictionary:
	if not projected.ok: return {"available":false}
	var p := Vector2i(projected.pixel[0],projected.pixel[1])
	var data := installed(p)
	if data == null: return {"available":false}
	var result: Dictionary = data.ground(projected.offset)
	if not result.ok: return {"available":false}
	result.available = true
	var binding: RefCounted = active[p]
	result.authored = p == _home and binding._hole.has_point(Vector2(projected.offset[0],projected.offset[1])/Cell.STEP)
	result.local_y = result.height_m-binding._datum+root.global_position.y
	result.revision = binding.lease.revision
	return result

func at(position: Vector3) -> Dictionary:
	if not is_instance_valid(root): return {"available":false}
	return point(Routes.project(anchor,position,root.global_position))

func incline_contact(hit: Dictionary, center: Vector3, radius: float, walk_y: float) -> Dictionary:
	var body: Object = hit.collider
	var p: Vector2i = body.get_meta("terrain_pixel")
	if hit.shape != 0 or installed(p) == null or active[p].body != body: return {}
	return active[p].incline_contact(center,radius,walk_y)

func contact(hit: Dictionary) -> Dictionary:
	var body: Object = hit.get("collider")
	if not is_instance_valid(body) or not body.has_meta("terrain_pixel"): return {}
	var p: Vector2i = body.get_meta("terrain_pixel")
	if not usable(p) or active[p].body != body or hit.get("shape") != 0: return {}
	var position: Variant = hit.get("position",hit.get("point"))
	if not position is Vector3: return {}
	var result := at(position)
	if not result.available or absf(position.y-result.local_y) > Surface.TOLERANCE: return {}
	return result

## Only the original fitted RMB can use the host classification. An
## arbitrary higher tread, bridge or overhang has its own LOC contact.
func floor_contact(hit: Dictionary) -> Dictionary:
	if not hit.collider.has_meta("rmb_floor"): return contact(hit)
	if not root.is_ancestor_of(hit.collider): return {}
	var p: Vector3 = hit.position-root.global_position
	var data := installed(_home)
	if data == null or absf(p.y+Routes.Frame.CLASSIC_METRES) > Surface.TOLERANCE: return {}
	# The whole authored floor is flat. A support ray only needs the
	# gameplay identity, not another political, normal or AV projection.
	var sample := (Vector2(p.x,p.z)-_northwest)/Cell.STEP
	var x := roundi(sample.x)
	var z := roundi(sample.y)
	if x < 0 or x > Cell.SIDE or z < 0 or z > Cell.SIDE: return {}
	return {"surface":data._surface[Cell.index(x,z)]}

func water(position: Vector3, current_layout := false) -> Dictionary:
	# The fitted stencil proves the whole RMB dry. Keep repeated foot,
	# breath and movement checks there independent of the size of the grid.
	if not is_instance_valid(root): return Cell.fail("Missing exterior water coverage.")
	var local := position-root.global_position
	if _dry.has_point(Vector2(local.x,local.z)) and (usable(_home) if current_layout else installed(_home) != null):
		return {"ok":true,"water":{}}
	var result := at(position)
	if not result.available: return Cell.fail("Missing exterior water coverage.")
	var wet: Dictionary = result.water
	if wet.is_empty() or position.y < result.local_y-Surface.TOLERANCE: return {"ok":true,"water":{}}
	var y: float = result.local_y+wet.level_m-result.height_m
	if position.y > y: return {"ok":true,"water":{}}
	return {"ok":true,"water":{"pool":wet.reference,"surface":y,"mode":wet.mode,"bed":result.local_y}}

## Fingerprint only the contact's gameplay inputs. Location versions
## already guard authored support. Never hash AV, slot or seasonal state.
func support_key(point_: Dictionary) -> String:
	var sample := point(point_)
	if not sample.available: return ""
	var p := Vector2i(point_.pixel[0],point_.pixel[1])
	var c: RefCounted = active[p].cell
	var k := Cell.index(mini(Cell.SIDE-1,floori(point_.offset[0]/Cell.STEP)),mini(Cell.SIDE-1,floori(point_.offset[1]/Cell.STEP)))
	var inputs := [Cell.VERSION,fit.floor_m,c._heights[k],c._heights[k+1],c._heights[k+Cell.STRIDE],
		c._heights[k+Cell.STRIDE+1],sample.surface,sample.water]
	if sample.has("street_bed"):
		var tile := Vector2i(floori(point_.offset[0]/Routes.TILE_METRES),floori(point_.offset[1]/Routes.TILE_METRES))
		inputs.append(Array(c._street_depths[tile]))
	return Cell.Hash.digest_plain(inputs)

func covers(position: Vector3, radius: float) -> bool:
	var w: RefCounted = _window.get_ref()
	if w == null or not w._current() or not is_instance_valid(root): return false
	var cells := {}
	return Routes.add_sweep(anchor,position-root.global_position,radius,cells,w.policy.capacity) and path(cells)

extends RefCounted
## MOVE owns feet in exterior layout metres. Only physics queries and presentation
## use scene coordinates. Reservations cover the entire short segment, including
## both endpoints. The 4 m bucket plus eight neighbours cover a 1.6 m stride.
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const STEP := Streets.SIDE/64.0
const DIRECTIONS := [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
const CLEARANCE := 0.84
const HEIGHT := 0.93
var poses := {}
var _buckets := {}
var _blocks := {}
var _revision := -1
var _origin := Vector3.ZERO
var _town := {}
var _world: WeakRef
var _shape := CapsuleShape3D.new()
var _test := PhysicsShapeQueryParameters3D.new()
var space: PhysicsDirectSpaceState3D
var player := Vector3.ZERO
var probe: Dictionary

func _init(world: RefCounted) -> void:
	_world = weakref(world)
	_shape.radius = 0.32
	_shape.height = 1.76
	_test.shape = _shape
	_test.margin = 0.01

func clear() -> void:
	poses.clear()
	_buckets.clear()
	_blocks.clear()
	_revision = -1
	_town = {}
	space = null

func refresh(site: Dictionary, position: Vector3) -> bool:
	var w: RefCounted = _world.get_ref()
	space = w._assembly().placement_space(w._ticket)
	if space==null: return false
	player = position-w.spatial.translation
	_test.exclude = [w._core.get_ref().placement._actor.get_rid()]
	if _revision==w.residency.revision and _origin==w.spatial.translation: return true
	_origin = w.spatial.translation
	_revision = w.residency.revision
	_town = site
	_blocks.clear()
	var units: Dictionary = w.residency.civilian_blocks(site.site)
	for id: String in units:
		var block: Dictionary = units[id]
		_blocks[_index(block.box.get_center())] = block
	for id: String in poses: abandon(id)
	return true

func _index(xz: Vector2) -> Vector2i:
	return Vector2i(((xz-Vector2(_town.center[0],_town.center[2]))/Streets.SIDE).floor())

func block(p: Vector3) -> Dictionary:
	return _blocks.get(_index(Vector2(p.x,p.z)),{})

func surface(p: Vector3) -> int:
	var unit := block(p)
	if unit.is_empty(): return 0
	var uv: Vector2 = Vector2(p.x,p.z)-unit.box.position
	var col := floori(uv.x/Streets.TILE)
	var row := floori(uv.y/Streets.TILE)
	if col<0 or col>15 or row<0 or row>15: return 0
	var tile: int = unit.tiles[row*16+col]&63
	if tile in [0,5,6,20,21,30,31]: return 0
	return 2 if tile in [46,47,55] else 1

func _bucket(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/4.0),floori(p.z/4.0))

## The bucket holds the reservation midpoint, up to half a stride from
## the actual foot. Large bounds visit occupied cells only.
func contact_poses(start: Vector3, end: Vector3, radius: float) -> Dictionary:
	var shift: Vector3 = _world.get_ref().spatial.translation
	var pad := Vector3.ONE*(radius+_shape.radius+STEP*0.5)
	var low := _bucket(start.min(end)-shift-pad)
	var high := _bucket(start.max(end)-shift+pad)
	var cells := []
	if (high.x-low.x+1)*(high.y-low.y+1)>_buckets.size():
		for cell: Vector2i in _buckets:
			if cell.x>=low.x and cell.x<=high.x and cell.y>=low.y and cell.y<=high.y: cells.append(cell)
	else:
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				if _buckets.has(Vector2i(x,z)): cells.append(Vector2i(x,z))
	var result := {}
	for cell: Vector2i in cells:
		for actor: String in _buckets[cell]:
			result[actor] = {"position":poses[actor].foot+shift+Vector3.UP*HEIGHT,"shape":{"height":_shape.height,"radius":_shape.radius},"rid":RID()}
	return result

func _unindex(id: String, key: Vector2i) -> void:
	_buckets[key].erase(id)
	if _buckets[key].is_empty(): _buckets.erase(key)

func _index_actor(id: String, key: Vector2i) -> void:
	if not _buckets.has(key): _buckets[key] = {}
	_buckets[key][id] = true

func available(id: String, a: Vector3, b: Vector3) -> bool:
	# Index the midpoint. Even two opposed maximum strides plus clearance
	# cannot conflict across non-neighbouring buckets.
	var key := _bucket((a+b)*0.5)
	for x in range(key.x-1,key.x+2):
		for z in range(key.y-1,key.y+2):
			var cell := Vector2i(x,z)
			if not _buckets.has(cell): continue
			for other: String in _buckets[cell]:
				if other==id: continue
				if not probe.is_empty(): probe.pairs += 1
				var p: Dictionary = poses[other]
				var nearest := Geometry3D.get_closest_points_between_segments(a,b,p.foot,p.goal)
				if nearest[0].distance_squared_to(nearest[1])<CLEARANCE*CLEARANCE: return false
	return true

func _protected(foot: Vector3, unit: Dictionary) -> bool:
	for point: Vector3 in unit.doors:
		if Vector2(point.x-foot.x,point.z-foot.z).length_squared()<5.76: return true
	for marker: Dictionary in _town.markers:
		if Vector2(marker.position[0]-foot.x,marker.position[2]-foot.z).length_squared()<4.0: return true
	return false

func support(point: Vector3, restore := false) -> Vector3:
	var unit := block(point)
	if unit.is_empty() or surface(point)==0: return Vector3.INF
	var w: RefCounted = _world.get_ref()
	if not w.residency.ready(point,0.4): return Vector3.INF
	var middle := Vector3(point.x,unit.height,point.z)+_origin
	var down := PhysicsRayQueryParameters3D.create(middle+Vector3.UP*0.45,middle-Vector3.UP*0.45)
	down.exclude = _test.exclude
	var hit := space.intersect_ray(down)
	if hit.is_empty() or hit.normal.y<0.9 or not w.residency.civilian_support(hit): return Vector3.INF
	# A fitted bed also extends under houses. Reject a roof over the point
	# even when the capsule would fit inside an empty exterior shell.
	var up := PhysicsRayQueryParameters3D.create(middle+Vector3.UP*0.5,middle+Vector3.UP*16.0)
	up.hit_back_faces = true
	up.exclude = _test.exclude
	if not space.intersect_ray(up).is_empty(): return Vector3.INF
	var foot: Vector3 = hit.position-_origin
	foot.x = point.x
	foot.z = point.z
	if _protected(foot,unit): return Vector3.INF
	if restore and absf(point.y-foot.y)>0.015: return Vector3.INF
	return point if restore else foot

func clear_segment(id: String, a: Vector3, b: Vector3, restoring := false) -> bool:
	if not available(id,a,b): return false
	if not restoring and player.distance_squared_to(b+Vector3.UP*HEIGHT)<0.85: return false
	_test.transform = Transform3D(Basis.IDENTITY,a+_origin+Vector3.UP*HEIGHT)
	_test.motion = Vector3.ZERO
	if not space.intersect_shape(_test,1).is_empty(): return false
	if a==b: return true
	_test.motion = b-a
	var fraction := space.cast_motion(_test)
	_test.motion = Vector3.ZERO
	return fraction.size()==2 and fraction[0]>=1.0

func put(id: String, foot: Vector3, facing: Vector3) -> void:
	var cell := _bucket(foot)
	poses[id] = {"foot":foot,"goal":foot,"facing":facing,"cell":cell,"walking":false}
	_index_actor(id,cell)

func remove(id: String) -> void:
	_unindex(id,poses[id].cell)
	poses.erase(id)

func _claim(id: String, p: Dictionary, goal: Vector3) -> void:
	p.goal = goal
	var key := _bucket((p.foot+goal)*0.5)
	if p.cell!=key:
		_unindex(id,p.cell)
		_index_actor(id,key)
		p.cell = key

func abandon(id: String) -> void:
	var p: Dictionary = poses[id]
	if p.goal!=p.foot: _claim(id,p,p.foot)
	p.walking = false

func reserve(id: String, direction: Vector3) -> bool:
	if not probe.is_empty(): probe.steps += 1
	var p: Dictionary = poses[id]
	var goal := support(p.foot+direction*STEP)
	if not goal.is_finite() or absf(goal.y-p.foot.y)>0.15: return false
	if not clear_segment(id,p.foot,goal): return false
	_claim(id,p,goal)
	p.facing = direction
	return true

func advance(id: String, metres: float) -> bool:
	var p: Dictionary = poses[id]
	var next: Vector3 = p.foot.move_toward(p.goal,metres)
	# Actors can enter an already reserved path, including the player.
	if player.distance_squared_to(next+Vector3.UP*HEIGHT)<0.65 and player.distance_squared_to(next+Vector3.UP*HEIGHT)<=player.distance_squared_to(p.foot+Vector3.UP*HEIGHT):
		abandon(id)
		return false
	_test.transform = Transform3D(Basis.IDENTITY,next+_origin+Vector3.UP*HEIGHT)
	if not space.intersect_shape(_test,1).is_empty():
		abandon(id)
		return false
	p.walking = next!=p.foot
	p.foot = next
	if next==p.goal: _claim(id,p,next)
	return true

## 1 clear, 0 wall, -1 unknown. Only a registered solid can prove occlusion.
func sight(eye: Vector3, foot: Vector3, height := 1.57) -> int:
	if not probe.is_empty(): probe.sight += 1
	var w: RefCounted = _world.get_ref()
	var end := foot+_origin+Vector3.UP*height
	if space==null or not w.residency.sight_ready(w._ticket,eye,end): return -1
	var ray := PhysicsRayQueryParameters3D.create(eye,end)
	ray.exclude = [w._core.get_ref().placement._actor.get_rid()]
	var hit := space.intersect_ray(ray)
	if hit.is_empty(): return 1
	if not hit.collider is StaticBody3D: return -1
	return 0 if w.residency.civilian_occluder(hit) else -1

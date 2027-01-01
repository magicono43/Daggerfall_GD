extends RefCounted
## One WORLD binding. All vertices use the same layout-local integer tile
## addresses, including the two representations of a shared pixel edge.
## The LOC parent applies the entire floating-origin translation once.
const Cell = preload("res://scripts/world/terrain_cell.gd")
const Routes = Cell.Inputs.Routes
const SIDE := Cell.SIDE
const WIDTH := SIDE+1
const STEP := Cell.STEP
const PROBE_LAYER := 1 << 26
const GROUND_LAYER := PROBE_LAYER | 1
const TOLERANCE := 0.002
# Godot 4.7.2 TriangleMesh snaps the mesh.get_faces() output to this
# metre grid. Preserve those coordinates for contact and slope queries.
const FACE_STEP := Vector3.ONE * 0.0001
const QUAD := [0,1,2,0,2,3]
var pixel: Vector2i
var cell: RefCounted
var lease: Dictionary
var corner: Vector3
var body: StaticBody3D
var visual: MeshInstance3D
var shape: CollisionShape3D
var scenery: Node3D
var mesh: ArrayMesh
var bed: ConcavePolygonShape3D
var _display: RefCounted
var art := {}
var art_error := ""
var _tiles: Vector2i
var _base := Vector3.ZERO
var _hole: Rect2
var _row := 0
var _cuts: Array[Vector2i] = []
var _street_tiles := {}
var _partial := {} # Custom 1x1 grids can start between terrain vertices.
var _street_faces := {}
var _wet_quads := {}
# Shared half-tile corners only during the final row emission.
var _street_vertices := {}
const STREET_QUAD := [0,1,3,0,3,2]
const STREET_SUBDIVIDED := [0,1,4,0,4,3,1,2,5,1,5,4,3,4,7,3,7,6,4,5,8,4,8,7]
var street_floors := {}
var districts := []
var _palette := {}
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _uv := PackedVector2Array()
var _turns := PackedVector2Array()
var _tints := PackedColorArray()
var _weights := PackedFloat32Array()
var _triangles := PackedInt32Array()
var _water := PackedVector3Array()
var _datum: float
var _pristine := true
var _space: RID
var _probe: Vector3
var _expected_normal: Vector3
var _proof := false

func _init(data: RefCounted, request: Dictionary, anchor: Dictionary, fit: Dictionary, display: RefCounted, region := "") -> void:
	cell = data
	pixel = data._pixel
	lease = request
	_display = display
	var selected: Dictionary = display.acquire(data._climate,region)
	if not selected.ok:
		art_error = selected.get("reason","Exterior art unavailable.")
		return
	art = selected.bank
	_datum = float(fit.floor_m)+Routes.Frame.CLASSIC_METRES
	var distance := pixel-Vector2i(anchor.pixel[0],anchor.pixel[1])
	_tiles = distance*128-Vector2i(anchor.tile_origin[0],128-anchor.tile_origin[1])
	corner = _position(0,0,0)
	# Keep the shared integer tile address exact. At distant cities, putting
	# an atlas-sized vertex into a PackedVector3Array loses centimetres.
	_base = Routes.Frame.horizontal_base(_tiles.x*Routes.TILE_METRES,_tiles.y*Routes.TILE_METRES)
	_tiles -= Vector2i(roundi(_base.x/Routes.TILE_METRES),roundi(_base.z/Routes.TILE_METRES))
	if distance == Vector2i.ZERO:
		var b: Array = fit.footprint_m
		_hole = Rect2(Vector2(b[0],b[1])/STEP,Vector2(b[2]-b[0],b[3]-b[1])/STEP)
	# One continuous physics bed. Split only the fallback visual, so a
	# loaded RMB can exchange the matching patch without double surfaces.
	for host: Dictionary in cell._hosts.values():
		if not host.has("streets") or host.host != anchor.get("exterior"): continue
		for i in host.streets.size():
			var start := Vector2i(roundi(host.rect_m[0]/STEP)+4*(i%host.width),roundi(host.rect_m[3]/STEP)-4*(1+i/host.width))
			var id: String = host.id+"/"+host.streets[i]
			_street_faces[id] = PackedInt32Array()
			var exact := Vector2(host.rect_m[0]/STEP+4*(i%host.width),host.rect_m[3]/STEP-4*(1+i/host.width))
			if not exact.is_equal_approx(Vector2(start)):
				var patch := Rect2(exact,Vector2(4,4))
				for x in range(floori(exact.x),ceili(patch.end.x)):
					for z in range(floori(exact.y),ceili(patch.end.y)):
						_partial[Vector2i(x,z)] = {"id":id,"rect":patch}
				continue
			for u in 4:
				for v in 4: _street_tiles[start.x+u+(start.y+v)*SIDE] = id
	for tile: Vector2i in cell._street_depths:
		_wet_quads[Vector2i(tile.x/4,tile.y/4)] = true
	for id: String in cell._art: _palette[id] = display.palette(id,cell._art[id])

func _position(x: float, z: float, h: float) -> Vector3:
	return Vector3((_tiles.x+x*4.0)*Routes.TILE_METRES,h-_datum,(_tiles.y+z*4.0)*Routes.TILE_METRES)

func _vertex(x: float, z: float, h: float, sample: int) -> void:
	_vertices.append(_position(x,z,h))
	var heights: PackedFloat64Array = cell._heights
	_normals.append(Vector3(heights[sample-1]-heights[sample+1],2.0*STEP,
		heights[sample-Cell.STRIDE]-heights[sample+Cell.STRIDE]).normalized())
	var art: Dictionary = _palette[cell._visual[sample]]
	_uv.append(Vector2(x,z)*4.0)
	_turns.append(art.turn)
	_tints.append(art.color)
	var w: Vector4 = art.weights
	_weights.append(w.x)
	_weights.append(w.y)
	_weights.append(w.z)
	_weights.append(w.w)

## Refine only a street quad with reviewed water. The fallback mesh and
## collider share these indices. The loaded LOC art remains at pad level,
## just above the fallback water surface.
func _street_quad(id: String, x0: float, z0: float, x1: float, z1: float, height: float) -> void:
	var indices := PackedInt32Array()
	var end := roundi(x1*4)
	for z in range(roundi(z0*4),roundi(z1*4)):
		var x := roundi(x0*4)
		while x<end:
			var nodes: PackedFloat32Array = cell._street_depths.get(Vector2i(x,z),PackedFloat32Array())
			var next := x+1
			var divisions := 1 if nodes.is_empty() else 2
			if nodes.is_empty():
				# The entire run is still at the exact fitted datum.
				while next<end and not cell._street_depths.has(Vector2i(next,z)): next += 1
			else: _plane(x*0.25,z*0.25,0.25,height-0.005)
			var corners := PackedInt32Array()
			for j in divisions+1:
				for i in divisions+1:
					var key := Vector2i(x*2+i*2*(next-x)/divisions,z*2+j*2/divisions)
					if not _street_vertices.has(key):
						var depth := 0.0 if nodes.is_empty() else nodes[i+3*j]
						var u := key.x*0.125
						var v := key.y*0.125
						_street_vertices[key] = _vertices.size()
						_vertex(u,v,height-depth,Cell.index(roundi(u),roundi(v)))
					corners.append(_street_vertices[key])
			var order := STREET_QUAD if nodes.is_empty() else STREET_SUBDIVIDED
			for n: int in order: indices.append(corners[n])
			x = next
	_street_faces[id].append_array(indices)

## Only quads in the verified flat, dry support stencil need cutting. Split
## at the real RMB boundaries even when a tile origin is off the lattice.
func _cut(x: int, z: int) -> void:
	var patch: Dictionary = _partial.get(Vector2i(x,z),{})
	var rect: Rect2 = patch.get("rect",_hole)
	var height: float = _datum-Routes.Frame.CLASSIC_METRES if patch.is_empty() else cell._heights[Cell.index(x,z)]
	var xs := [float(x),float(x+1)]
	var zs := [float(z),float(z+1)]
	for p: Vector2 in [rect.position,rect.end]:
		if p.x > x and p.x < x+1: xs.insert(1,p.x)
		if p.y > z and p.y < z+1: zs.insert(1,p.y)
	for i in xs.size()-1:
		for j in zs.size()-1:
			var inside := rect.has_point(Vector2(xs[i]+xs[i+1],zs[j]+zs[j+1])*0.5)
			if inside and patch.is_empty(): continue
			if inside and _wet_quads.has(Vector2i(x,z)):
				_street_quad(patch.id,xs[i],zs[j],xs[i+1],zs[j+1],height)
				continue
			var next := _vertices.size()
			for d: Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
				var u: float = xs[i+d.x]
				var v: float = zs[j+d.y]
				_vertex(u,v,height,Cell.index(roundi(u),roundi(v)))
			for k: int in QUAD:
				if inside: _street_faces[patch.id].append(next+k)
				else: _triangles.append(next+k)

func _plane(x: float, z: float, width: float, h: float) -> void:
	var a := _position(x,z,h)
	var b := _position(x+width,z+width,h)
	_water.append(a)
	_water.append(Vector3(b.x,a.y,a.z))
	_water.append(b)
	_water.append(a)
	_water.append(b)
	_water.append(Vector3(a.x,a.y,b.z))

func _liquid(x: int, z: int, k: int) -> void:
	var wet: Array = cell._water
	var a: Dictionary = wet[k]
	var b: Dictionary = wet[k+1]
	var c: Dictionary = wet[k+Cell.STRIDE]
	var d: Dictionary = wet[k+Cell.STRIDE+1]
	if a.is_empty() and b.is_empty() and c.is_empty() and d.is_empty(): return
	# The opaque bed masks the submerged part of a sloping shore.
	if a == b and a == c and a == d:
		_plane(x,z,1.0,a.level_m)
		return
	for j in 2:
		for i in 2:
			var column: Dictionary = wet[k+i+Cell.STRIDE*j]
			_plane(x+i*0.5,z+j*0.5,0.5,column.get("level_m",cell._sea_m))

func rows(count: int) -> bool:
	var last := mini(_row+count,WIDTH)
	for z in range(_row,last):
		for x in WIDTH:
			var k := Cell.index(x,z)
			_vertex(x,z,cell._heights[k],k)
		if z == SIDE: continue
		for x in SIDE:
			if (not _partial.is_empty() and _partial.has(Vector2i(x,z))) or (x < _hole.end.x and z < _hole.end.y and x+1 > _hole.position.x and z+1 > _hole.position.y):
				_cuts.append(Vector2i(x,z))
				continue
			var n := z*WIDTH+x
			if not _street_tiles.is_empty() and _street_tiles.has(x+z*SIDE):
				if _wet_quads.has(Vector2i(x,z)):
					_cuts.append(Vector2i(x,z))
					continue
				_street_faces[_street_tiles[x+z*SIDE]].append_array(PackedInt32Array([n,n+1,n+WIDTH+1,n,n+WIDTH+1,n+WIDTH]))
				continue
			_triangles.append(n)
			_triangles.append(n+1)
			_triangles.append(n+WIDTH+1)
			_triangles.append(n)
			_triangles.append(n+WIDTH+1)
			_triangles.append(n+WIDTH)
			_liquid(x,z,Cell.index(x,z))
	# Extra boundary vertices follow the regular lattice so the standard
	# east and south indices need no remapping, even during staged work.
	_row = last
	if last < WIDTH: return false
	for point: Vector2i in _cuts:
		var tile := point.x+point.y*SIDE
		if _street_tiles.has(tile) and _wet_quads.has(point):
			_street_quad(_street_tiles[tile],point.x,point.y,point.x+1,point.y+1,cell._heights[Cell.index(point.x,point.y)])
		else: _cut(point.x,point.y)
	_wet_quads.clear()
	_street_vertices.clear()
	_cuts.clear()
	return true

func build() -> bool:
	if (_triangles.is_empty() and _street_faces.is_empty()) or _row != WIDTH: return false
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _turns
	arrays[Mesh.ARRAY_COLOR] = _tints
	arrays[Mesh.ARRAY_CUSTOM0] = _weights
	arrays[Mesh.ARRAY_INDEX] = _triangles
	mesh = ArrayMesh.new()
	# An 8x8 city occupies the entire pixel. No residual wilderness surface
	# is required. The bed still includes every street exactly once.
	var faces := PackedVector3Array()
	if not _triangles.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(0,art.material)
		if mesh.get_surface_count()!=1 or mesh.surface_get_array_index_len(0)!=_triangles.size(): return false
		# Reading back the uploaded mesh can stall on the render thread.
		# Use the identical indexed triangles, before appending street patches.
		var snapped := PackedVector3Array()
		snapped.resize(_vertices.size())
		for index in _vertices.size(): snapped[index] = _vertices[index].snapped(FACE_STEP)
		faces.resize(_triangles.size())
		for index in _triangles.size(): faces[index] = snapped[_triangles[index]]
	bed = ConcavePolygonShape3D.new()
	bed.backface_collision = true
	body = StaticBody3D.new()
	body.position = _base
	for id: String in _street_faces:
		var patch := MeshInstance3D.new()
		var indices: PackedInt32Array = _street_faces[id]
		if indices.is_empty():
			patch.free()
			return false
		var tiles := ArrayMesh.new()
		var local := {}
		var corners := PackedInt32Array()
		for index: int in indices:
			faces.append(_vertices[index])
			if not local.has(index): local[index] = local.size()
			corners.append(local[index])
		var part := []
		part.resize(Mesh.ARRAY_MAX)
		for channel: int in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_CUSTOM0]:
			var packed: Variant = arrays[channel].slice(0,0)
			var width := 4 if channel == Mesh.ARRAY_CUSTOM0 else 1
			for index: int in local:
				for j in width: packed.append(arrays[channel][index*width+j])
			part[channel] = packed
		part[Mesh.ARRAY_INDEX] = corners
		tiles.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,part,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		tiles.surface_set_material(0,art.material)
		patch.mesh = tiles
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(patch)
		street_floors[id] = patch
	_street_tiles.clear()
	_street_faces.clear()
	_probe = (faces[0]+faces[1]+faces[2])/3.0
	_expected_normal = (faces[2]-faces[0]).cross(faces[1]-faces[0]).normalized()
	bed.set_faces(faces)
	body.collision_layer = GROUND_LAYER
	body.set_meta("terrain_pixel",pixel)
	shape = CollisionShape3D.new()
	shape.shape = bed
	body.add_child(shape)
	visual = MeshInstance3D.new()
	visual.mesh = mesh
	if not _triangles.is_empty(): visual.material_override = _display.bind_tiles(art,cell.detail)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(visual)
	bed.changed.connect(_modified)
	mesh.changed.connect(_modified)
	if not _water.is_empty():
		var water_arrays := []
		water_arrays.resize(Mesh.ARRAY_MAX)
		water_arrays[Mesh.ARRAY_VERTEX] = _water
		var normals := PackedVector3Array()
		normals.resize(_water.size())
		normals.fill(Vector3.UP)
		water_arrays[Mesh.ARRAY_NORMAL] = normals
		var water_mesh := ArrayMesh.new()
		water_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,water_arrays)
		water_mesh.surface_set_material(0,_display.water)
		var water := MeshInstance3D.new()
		water.mesh = water_mesh
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(water)
	_release_buffers()
	return true

func _release_buffers() -> void:
	_vertices.clear()
	_normals.clear()
	_triangles.clear()
	_uv.clear()
	_tints.clear()
	_turns.clear()
	_weights.clear()
	_water.clear()
	_palette.clear()

func _modified() -> void:
	_pristine = false

func decorate() -> void:
	var replacement: Node3D = _display.decorate(cell,_position(0,0,0),art)
	if is_instance_valid(scenery): scenery.free()
	scenery = replacement
	body.add_child(scenery)

func detach() -> void:
	_proof = false
	if is_instance_valid(body) and body.get_parent() != null: body.get_parent().remove_child(body)

func close() -> void:
	if _display != null:
		if is_instance_valid(visual) and visual.material_override!=null: art.mapped.erase(visual.material_override)
		_display.release(art)
	art = {}
	if is_instance_valid(body): body.free()
	# A cancelled partial build or an obsolete query handle must not pin art or physics.
	_release_buffers()
	body = null
	visual = null
	shape = null
	scenery = null
	mesh = null
	bed = null
	cell = null
	lease = {}
	_space = RID()
	_display = null
	street_floors.clear()
	_proof = false

## The live sphere overlap selects the bed. Inspect only regular triangles
## under the sphere (at most four quads), using the same diagonal as rows().
## A cut or fitted street cannot borrow the uncut lattice as a grip.
func incline_contact(center: Vector3, radius: float, walk_y: float) -> Dictionary:
	var origin := body.global_position
	var local := center-origin
	var nw := _position(0,0,0)
	var u := local.x-nw.x
	var v := local.z-nw.z
	var best := {}
	var distance := radius*radius
	var edges: Array[Dictionary] = []
	for z in range(maxi(0,floori((v-radius)/STEP)),mini(SIDE,1+floori((v+radius)/STEP))):
		for x in range(maxi(0,floori((u-radius)/STEP)),mini(SIDE,1+floori((u+radius)/STEP))):
			if _street_tiles.has(x+z*SIDE) or _partial.has(Vector2i(x,z)) or _hole.intersects(Rect2(x,z,1,1)): continue
			var k := Cell.index(x,z)
			var a := _position(x,z,cell._heights[k])
			var d := _position(x+1,z+1,cell._heights[k+Cell.STRIDE+1])
			for half in 2:
				var other := k+1 if half == 0 else k+Cell.STRIDE
				var b := _position(x+1-half,z+half,cell._heights[other])
				var normal := (d-a).cross(b-a).normalized()
				if half == 1: normal = -normal
				if normal.y <= 0 or normal.y+0.000001 >= walk_y: continue
				var point := preload("res://scripts/loc/climb_mesh.gd").closest(local,a,b,d)
				var separation := local-point
				var squared := separation.length_squared()
				if squared >= distance or squared < 0.000001: continue
				var radial := separation.normalized()
				var adjacent := Vector2i(-1,-1)
				if radial.dot(normal) < 0.999:
					# A lone lip belongs to the ledge solver. Around a convex
					# crease the capsule follows the arc between TWO steep
					# faces whose closest points coincide inside their edge.
					if radial.y<=0 or radial.y+0.000001>=walk_y or radial.dot(normal)<=0: continue
					if minf(point.distance_squared_to(a),minf(point.distance_squared_to(b),point.distance_squared_to(d)))<0.000001: continue
					for edge: Dictionary in edges:
						if point.distance_squared_to(edge.point)>0.00000004: continue
						var other_normal: Vector3 = edge.normal
						var cosine := normal.dot(other_normal)
						if radial.dot(normal)>cosine and radial.dot(other_normal)>cosine:
							adjacent = edge.index
							normal = radial
							break
					if adjacent.x<0:
						edges.append({"point":point,"normal":normal,"index":Vector2i(k,other)})
						continue
				var offset := [clampf(point.x-nw.x,0,SIDE*STEP),clampf(point.z-nw.z,0,SIDE*STEP)]
				var sample: Dictionary = cell.ground(offset)
				if not sample.ok or not sample.water.is_empty() or absf(point.y+_datum-sample.height_m)>TOLERANCE: continue
				distance = squared
				var record := {"kind":"terrain-face","pixel":[pixel.x,pixel.y],"quad":[x,z],"half":half}
				var inputs := [Cell.VERSION,_datum,cell._heights[k],cell._heights[k+Cell.STRIDE+1],cell._heights[other],sample.surface]
				if adjacent.x>=0:
					inputs.append([adjacent.x,adjacent.y,cell._heights[adjacent.x],cell._heights[adjacent.x+Cell.STRIDE+1],cell._heights[adjacent.y]])
				var definition := Cell.Hash.digest_plain(inputs)
				best = {"record":record,"definition":definition,"normal":normal,"point":point+origin}
	return best

func registered(root: Node3D) -> bool:
	if not _pristine or not is_instance_valid(root) or not root.is_inside_tree() or not is_instance_valid(body) or body.get_parent() != root or body.collision_layer != GROUND_LAYER: return false
	if not is_instance_valid(visual) or visual.mesh != mesh or not visual.visible or visual.transform != Transform3D.IDENTITY or body.transform != Transform3D(Basis.IDENTITY,_base): return false
	if not is_instance_valid(shape) or shape.disabled or shape.shape != bed or shape.transform != Transform3D.IDENTITY: return false
	var rid := body.get_rid()
	return PhysicsServer3D.body_get_space(rid) == root.get_world_3d().space and PhysicsServer3D.body_get_shape_count(rid) == 1 and PhysicsServer3D.body_get_shape(rid,0) == bed.get_rid() and PhysicsServer3D.body_get_state(rid,PhysicsServer3D.BODY_STATE_TRANSFORM) == body.global_transform

func usable(root: Node3D) -> bool:
	return _proof and registered(root) and _space == root.get_world_3d().space

## Check the actual query space, also after private viewport promotion.
func attach(root: Node3D) -> bool:
	if not is_instance_valid(root) or not root.is_inside_tree() or not is_instance_valid(body): return false
	if body.get_parent() == null: root.add_child(body)
	body.force_update_transform()
	if not registered(root): return false
	_space = root.get_world_3d().space
	var point := body.global_transform*_probe
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP,point-Vector3.UP,PROBE_LAYER)
	var hit := root.get_world_3d().direct_space_state.intersect_ray(ray)
	_proof = hit.get("collider") == body and hit.position.distance_to(point) <= TOLERANCE and hit.normal.dot(_expected_normal) > 0.9999
	return _proof

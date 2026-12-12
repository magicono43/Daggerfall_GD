extends RefCounted
## Immutable three-metre triangle subdivision in model-local metres. Local
## vertex identities, placed record IDs and original poses survive catalog order.
const VERSION = "automap-triangles-3m-v1"
const EDGE_M = 3.0
const CELL_M = 2.0 # Local metres. A padded 3 m subdivision spans at most 3 cells per axis.
const MAX_RESOURCE_PARTS = 32768
const MAX_LAYOUT_PARTS = 65536 # Matches the current bounded native collection envelope.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const C = preload("res://scripts/save/native_context.gd")
var segments = {}
var sources = {}
var faces = {}
var face_trees = {} # Immutable per-prototype leaf lookup; current index lifetime.
var hit_grids = {} # Local subdivision offsets shared by immutable prototypes.
var source_segments = {}
var measure_queries := false # Opt-in DEV latest query only; never SAVE.
var query_costs := {}
var build_usec = 0
var lookup_build_usec = 0 # Current index preparation diagnostic, never SAVE.
static func canonical(points: PackedVector3Array) -> Array:
	var keys: Array[String] = []
	for p: Vector3 in points: keys.append("%.5f,%.5f,%.5f" % [p.x,p.y,p.z])
	keys.sort(); return keys
static func split(points: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, output: Array, limit: int = MAX_RESOURCE_PARTS) -> bool:
	if limit <= 0 or output.size() >= limit: return false
	var edge = 0; var longest = 0.0; var tie = ""
	for i in 3:
		var length_: float = points[i].distance_squared_to(points[(i+1)%3])
		if length_ > longest+0.000001: edge = i; longest = length_; tie = ""
		elif is_equal_approx(length_,longest):
			if tie.is_empty(): tie = str(canonical(PackedVector3Array([points[edge],points[(edge+1)%3]])))
			var edge_key: String = str(canonical(PackedVector3Array([points[i],points[(i+1)%3]])))
			if edge_key < tie: edge = i; longest = length_; tie = edge_key
	if longest <= EDGE_M*EDGE_M:
		output.append({"points":points,"uv":uv,"uv2":uv2}); return true
	var a = edge; var b = (edge+1)%3; var c = (edge+2)%3
	var midpoint = (points[a]+points[b])*0.5; var u = (uv[a]+uv[b])*0.5; var u2 = (uv2[a]+uv2[b])*0.5
	if not split(PackedVector3Array([points[a],midpoint,points[c]]),PackedVector2Array([uv[a],u,uv[c]]),PackedVector2Array([uv2[a],u2,uv2[c]]),output,limit): return false
	return split(PackedVector3Array([midpoint,points[b],points[c]]),PackedVector2Array([u,uv[b],uv[c]]),PackedVector2Array([u2,uv2[b],uv2[c]]),output,limit)
func prepare(input: Dictionary) -> Dictionary:
	if not input.get("ok",false): return input
	var started = Time.get_ticks_usec(); var cache = {}; var tree_cache = {}; var hit_cache = {}
	lookup_build_usec = 0
	for key: String in input.sources:
		var s: Dictionary = input.sources[key]; var p: Dictionary = s.prototype
		var cache_key: int = p.shape.get_instance_id()
		if not cache.has(cache_key):
			var data = []; var uv = PackedVector2Array(); var uv2 = PackedVector2Array(); var resource_parts = 0
			if p.kind == "classic":
				var arrays: Array = p.mesh.surface_get_arrays(0); uv = arrays[Mesh.ARRAY_TEX_UV]; uv2 = arrays[Mesh.ARRAY_TEX_UV2]
			else: uv.resize(p.points.size()); uv2.resize(p.points.size())
			for at in range(0,p.points.size(),3):
				var leaves = []
				if not split(p.points.slice(at,at+3),uv.slice(at,at+3),uv2.slice(at,at+3),leaves,MAX_RESOURCE_PARTS-resource_parts): return {"ok":false,"kind":"unsupported_automap_geometry","reason":"Model exceeds the supported three-metre map subdivision envelope."}
				resource_parts += leaves.size()
				data.append(leaves)
			cache[cache_key] = data
			var trees := []
			for leaves: Array in data: trees.append(leaf_tree(leaves))
			tree_cache[cache_key] = trees
		sources[key] = {"transform":s.transform,"material":s.get("material"),"collision_index":p.get("climb_mesh"),"part":"map-part-"+Hash.digest(key)}
		faces[key] = []
		face_trees[key] = tree_cache[cache_key]
		var collision: RefCounted = p.get("climb_mesh")
		var hit_key := str(cache_key)+":"+str(collision.get_instance_id() if collision != null else 0)
		if not hit_cache.has(hit_key):
			var lookup_started := Time.get_ticks_usec()
			var offsets := []; var offset := 0
			for leaves: Array in cache[cache_key]: offsets.append(offset); offset += leaves.size()
			var collision_script: Script = collision.get_script() if collision != null else null
			var immutable_stock: bool = collision_script != null and collision_script.resource_path == "res://scripts/loc/climb_mesh.gd"
			var grid := {}
			if immutable_stock:
				grid = {"cells":{},"low":[],"high":[]}
				grid.low.resize(offset)
				grid.high.resize(offset)
				_index_collision(grid,collision.tree,tree_cache[cache_key],cache[cache_key],offsets,Vector3(-INF,-INF,-INF),Vector3(INF,INF,INF))
				grid.low = PackedVector3Array(grid.low)
				grid.high = PackedVector3Array(grid.high)
			hit_cache[hit_key] = grid
			lookup_build_usec += Time.get_ticks_usec()-lookup_started
		hit_grids[key] = hit_cache[hit_key]
		source_segments[key] = []
		for leaves: Array in cache[cache_key]:
			var ids = []
			for leaf: Dictionary in leaves:
				if segments.size() >= MAX_LAYOUT_PARTS: return {"ok":false,"kind":"unsupported_automap_geometry","reason":"Layout exceeds the supported native map collection envelope."}
				var identity = canonical(leaf.points)
				var id = "segment-"+Hash.digest([key,identity])
				var pose: Transform3D = s.transform
				var signature = Hash.digest([VERSION,Frame.FRAME,key,C.vector(pose.origin),C.vector(pose.basis.x),C.vector(pose.basis.y),C.vector(pose.basis.z),identity])
				segments[id] = leaf.merged({"source":key,"compatibility":signature,"center":(leaf.points[0]+leaf.points[1]+leaf.points[2])/3})
				source_segments[key].append(id)
				ids.append(id)
			faces[key].append(ids)
	build_usec = Time.get_ticks_usec()-started
	return {"ok":true,"segments":segments.size(),"sources":sources.size(),"build_usec":build_usec,"lookup_build_usec":lookup_build_usec}
static func leaf_tree(leaves: Array) -> Dictionary:
	var bounds := []; var ids := []
	for i in leaves.size():
		var p: PackedVector3Array = leaves[i].points
		var box := AABB(p[0],Vector3.ZERO).expand(p[1]).expand(p[2])
		# A BVH leaf can hold eight triangles. Cull the other triangles before
		# running the exact 2 mm test, with the same padding as a leaf node.
		leaves[i].hit_bounds = box.grow(0.0021)
		bounds.append(box); ids.append(i)
	return leaf_branch(bounds,ids)
static func leaf_branch(bounds: Array, ids: Array) -> Dictionary:
	var box: AABB = bounds[ids[0]]
	for id: int in ids: box = box.merge(bounds[id])
	if ids.size() <= 8: return {"bounds":box,"query_bounds":box.grow(0.0021),"ids":ids}
	var axis := box.size.max_axis_index()
	ids.sort_custom(func(a: int,b: int): return bounds[a].get_center()[axis] < bounds[b].get_center()[axis])
	var half: int = ids.size()/2
	return {"bounds":box,"query_bounds":box.grow(0.0021),"left":leaf_branch(bounds,ids.slice(0,half)),"right":leaf_branch(bounds,ids.slice(half))}

## Compile the bounds along each immutable collision and subdivision path.
## Keep minimum and exclusive maximum separately to avoid another round of
## AABB size/endpoint rounding at a seam. A cell only proposes candidates.
static func _index_collision(grid: Dictionary, tree: Dictionary, trees: Array, parts: Array, offsets: Array, low: Vector3, high: Vector3) -> void:
	var bounds: AABB = tree.bounds.grow(0.002)
	low = low.max(bounds.position)
	high = high.min(bounds.end)
	if tree.has("ids"):
		for at: int in tree.ids:
			var face: int = at/3
			_index_face(grid,trees[face],parts[face],offsets[face],low,high)
	else:
		_index_collision(grid,tree.left,trees,parts,offsets,low,high)
		_index_collision(grid,tree.right,trees,parts,offsets,low,high)

static func _index_face(grid: Dictionary, tree: Dictionary, parts: Array, offset: int, low: Vector3, high: Vector3) -> void:
	low = low.max(tree.query_bounds.position)
	high = high.min(tree.query_bounds.end)
	if not tree.has("ids"):
		_index_face(grid,tree.left,parts,offset,low,high)
		_index_face(grid,tree.right,parts,offset,low,high)
		return
	var cells: Dictionary = grid.cells
	for leaf: int in tree.ids:
		var box: AABB = parts[leaf].hit_bounds
		var minimum := low.max(box.position)
		var maximum := high.min(box.end)
		var first := Vector3i((minimum/CELL_M).floor())
		var last := Vector3i((maximum/CELL_M).floor())
		var index := offset+leaf
		grid.low[index] = minimum
		grid.high[index] = maximum
		for x in range(first.x,last.x+1):
			for y in range(first.y,last.y+1):
				for z in range(first.z,last.z+1):
					var cell := Vector3i(x,y,z)
					if not cells.has(cell): cells[cell] = []
					cells[cell].append(index)

static func leaf_candidates(tree: Dictionary, local: Vector3) -> Array:
	var result := []; var pending := [tree]
	while not pending.is_empty():
		var branch: Dictionary = pending.pop_back()
		# Broad-phase padding is deliberately wider than the exact 2mm distance
		# test, including floating point/bounds-end rounding at subdivision seams.
		var bounds: AABB = branch.query_bounds if branch.has("query_bounds") else branch.bounds.grow(0.0021)
		if not bounds.has_point(local): continue
		if branch.has("ids"): result.append_array(branch.ids)
		else: pending.append(branch.left); pending.append(branch.right)
	return result
func survey_candidates(hit_sources: Dictionary, poses: Dictionary, eye: Vector3, forward: Vector3, range_m: float, highlights: Dictionary) -> Array:
	var candidates := []
	# Native order by squared distance. The second component indexes the
	# bounded candidate array (at most 65,536 entries), never a segment ID.
	var ranked: Array[Vector2] = []
	for key: String in hit_sources:
		if not source_segments.has(key) or not poses.get(key,{}).get("ok",false): continue
		var pose: Transform3D = poses[key].transform
		for id: String in source_segments[key]:
			if highlights.has(id): continue
			var center: Vector3 = pose*segments[id].center
			var delta: Vector3 = center-eye; var length_: float = delta.length_squared()
			if length_ > range_m*range_m or (length_ > 4.0 and delta.normalized().dot(forward) < 0.45): continue
			ranked.append(Vector2(length_,candidates.size()))
			candidates.append(id)
	ranked.sort()
	var result := []
	var i := 0
	while i < ranked.size() and result.size() < 256:
		var end := i+1
		while end < ranked.size() and is_equal_approx(ranked[i].x,ranked[end].x): end += 1
		if end == i+1:
			result.append(candidates[int(ranked[i].y)])
		else:
			# Include ties beyond the cutoff before choosing the smallest IDs.
			var tied := []
			for j in range(i,end): tied.append(candidates[int(ranked[j].y)])
			tied.sort()
			result.append_array(tied.slice(0,256-result.size()))
		i = end
	return result
func hit_segment(hit: Dictionary) -> String:
	if measure_queries: query_costs = {"triangles":0}
	if not hit.get("ok",false) or not hit.get("found",false): return ""
	var key: String = hit.record.placement+"/"+hit.record.record
	if not faces.has(key): return ""
	var face: int = hit.get("face",-1)
	var local: Vector3 = hit.local_position
	var candidates: Array[String] = []
	if face >= 0 and face < faces[key].size():
		for leaf: int in leaf_candidates(face_trees[key][face],local): candidates.append(faces[key][face][leaf])
	else:
		# Without a face hint, test the original path bounds within one cell.
		var grid: Dictionary = hit_grids[key]
		if not grid.is_empty():
			var ids: Array = source_segments[key]
			var lows: PackedVector3Array = grid.low
			var highs: PackedVector3Array = grid.high
			for leaf: int in grid.cells.get(Vector3i((local/CELL_M).floor()),[]):
				var lo := lows[leaf]
				if local.x < lo.x or local.y < lo.y or local.z < lo.z: continue
				var hi := highs[leaf]
				if local.x >= hi.x or local.y >= hi.y or local.z >= hi.z: continue
				candidates.append(ids[leaf])
		else:
			# Custom collision indexes retain the original live tree read. Their
			# getter or replacement cannot be assumed pure/immutable at prepare.
			var collision: RefCounted = sources[key].collision_index
			if collision == null: return ""
			var branches: Array = [collision.tree]
			while not branches.is_empty():
				var branch: Dictionary = branches.pop_back()
				if not branch.bounds.grow(0.002).has_point(local): continue
				if branch.has("ids"):
					for at: int in branch.ids:
						for leaf: int in leaf_candidates(face_trees[key][at/3],local): candidates.append(faces[key][at/3][leaf])
				else: branches.append(branch.left); branches.append(branch.right)
	var match_id := ""
	for id: String in candidates:
		# Once a smaller exact match exists, a later ID cannot win the same tie.
		if not match_id.is_empty() and id >= match_id: continue
		var segment: Dictionary = segments[id]
		if not segment.hit_bounds.has_point(local): continue
		var p: PackedVector3Array = segment.points
		if measure_queries: query_costs.triangles += 1
		if preload("res://scripts/loc/climb_mesh.gd").closest(local,p[0],p[1],p[2]).distance_squared_to(local) <= 0.000004: match_id = id
	return match_id


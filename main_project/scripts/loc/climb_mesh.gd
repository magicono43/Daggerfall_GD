extends RefCounted
## Immutable per-resource BVH, built with LOC collision preparation. Queries
## borrow a few local triangles, never copy the assembled dungeon or rebuild it.
var points: PackedVector3Array
var tree := {}
func _init(vertices: PackedVector3Array) -> void:
	points = vertices
	var ids: Array[int] = []
	for i in range(0,points.size(),3): ids.append(i)
	tree = build(ids)
func build(ids: Array[int]) -> Dictionary:
	var bounds := AABB(points[ids[0]],Vector3.ZERO)
	for id in ids:
		for j in 3: bounds = bounds.expand(points[id+j])
	if ids.size() <= 8: return {"bounds":bounds,"ids":ids}
	var axis := bounds.size.max_axis_index()
	ids.sort_custom(func(x: int, y: int): return points[x][axis]+points[x+1][axis]+points[x+2][axis] < points[y][axis]+points[y+1][axis]+points[y+2][axis])
	var half := ids.size()/2
	return {"bounds":bounds,"left":build(ids.slice(0,half)),"right":build(ids.slice(half))}
static func closest(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b-a; var ac := c-a; var ap := p-a
	var d1 := ab.dot(ap); var d2 := ac.dot(ap)
	if d1 <= 0 and d2 <= 0: return a
	var bp := p-b; var d3 := ab.dot(bp); var d4 := ac.dot(bp)
	if d3 >= 0 and d4 <= d3: return b
	var vc := d1*d4-d3*d2
	if vc <= 0 and d1 >= 0 and d3 <= 0: return a+ab*(d1/(d1-d3))
	var cp := p-c; var d5 := ab.dot(cp); var d6 := ac.dot(cp)
	if d6 >= 0 and d5 <= d6: return c
	var vb := d5*d2-d1*d6
	if vb <= 0 and d2 >= 0 and d6 <= 0: return a+ac*(d2/(d2-d6))
	var va := d3*d6-d5*d4
	if va <= 0 and d4-d3 >= 0 and d5-d6 >= 0: return b+(c-b)*((d4-d3)/((d4-d3)+(d5-d6)))
	var denominator := va+vb+vc
	if absf(denominator) < 1e-20: return a
	return a+ab*(vb/denominator)+ac*(vc/denominator)
func nearest(center: Vector3, radius: float, pose: Transform3D, wall_y: float, connector: CollisionShape3D = null) -> Dictionary:
	var minimum_scale := minf(pose.basis.x.length(),minf(pose.basis.y.length(),pose.basis.z.length()))
	if minimum_scale < 0.000001: return {}
	var local := pose.affine_inverse()*center
	var extent := Vector3.ONE*(radius/minimum_scale)
	var query := AABB(local-extent,extent*2)
	var queue: Array[Dictionary] = [tree]
	var best := {}; var distance := radius*radius
	while not queue.is_empty():
		var branch: Dictionary = queue.pop_back()
		if not branch.bounds.grow(0.00001).intersects(query): continue
		if not branch.has("ids"): queue.append(branch.left); queue.append(branch.right); continue
		for id: int in branch.ids:
			var a: Vector3 = pose*points[id]; var b: Vector3 = pose*points[id+1]; var c: Vector3 = pose*points[id+2]
			var geometric := (c-a).cross(b-a).normalized()
			if geometric.length_squared() < 0.99 or absf(geometric.y) > wall_y: continue
			var point := closest(center,a,b,c)
			var squared := center.distance_squared_to(point)
			if squared < distance and squared > 0.000001:
				var normal := (center-point).normalized()
				if absf(normal.y) > wall_y: continue
				# Check the source triangle before choosing the nearest wall. A cap's
				# radial normal at a lip can differ from the actual floor normal.
				# The BVH and plane map share dungeon_geometry's triangle order.
				if connector != null and preload("res://scripts/data/steep_connector_policy.gd").permits(connector,id/3,geometric,point): continue
				distance = squared; best = {"point":point,"normal":normal}
	return best

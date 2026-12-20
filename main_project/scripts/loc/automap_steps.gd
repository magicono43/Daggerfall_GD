extends RefCounted
## Pure prototype geometry query. All distances are model-local metres.
## Return original ARCH3D plane IDs ordered uphill, from riser to riser.
## This helper makes no visibility, collision or discovery decisions.

static func runs(points: PackedVector3Array, planes: PackedInt32Array) -> Array:
	if planes.size() < 10 or points.size() != planes.size()*3: return []
	var boundaries := {}
	var upward := {}
	for i in planes.size():
		var id := planes[i]
		var at := i*3
		var a := points[at]
		var b := points[at+1]
		var c := points[at+2]
		# Godot's clockwise winding distinguishes a tread from a soffit.
		if (c-a).cross(b-a).y > 0.0: upward[id] = true
		for j in 3:
			var p := points[at+j]
			var q := points[at+(j+1)%3]
			if p.y != q.y or p.distance_squared_to(q) < 1.0: continue
			if not boundaries.has(id): boundaries[id] = {}
			var edges: Dictionary = boundaries[id]
			# Shared points come from a single classic vertex table. Match
			# both ends exactly and cancel each plane's internal diagonals.
			var edge := [p,q] if p < q else [q,p]
			if not edges.erase(edge): edges[edge] = true

	var tops := {}
	var bottoms := {}
	var treads := {}
	var incidence := {}
	for id: int in boundaries:
		if boundaries[id].size() != 2: continue
		var pair: Array = boundaries[id].keys()
		var a: Array = pair[0]
		var b: Array = pair[1]
		var span: Vector3 = a[1]-a[0]
		var across: Vector3 = b[1]-b[0]
		if absf(span.length()-across.length()) > 0.2: continue
		if absf(span.normalized().dot(across.normalized())) < 0.995: continue
		var delta: Vector3 = (b[0]+b[1]-a[0]-a[1])*0.5
		var horizontal := Vector2(delta.x,delta.z).length()
		var height := absf(delta.y)
		# PH includes slightly tapered steps and treads climbing about 10 cm.
		if height >= 0.18 and height <= 0.55 and horizontal <= 0.15:
			tops[b if delta.y > 0 else a] = id
			bottoms[a if delta.y > 0 else b] = id
		elif upward.has(id) and height <= 0.15 and horizontal >= 0.18 and horizontal <= 0.6:
			treads[id] = pair
		else: continue
		incidence[a] = incidence.get(a,0)+1
		incidence[b] = incidence.get(b,0)+1

	# Only join a tread flanked by two distinct risers on unambiguous
	# edges. This excludes the adjoining floor and terminal thresholds.
	var links := {}
	var incoming := {}
	for tread: int in treads:
		var pair: Array = treads[tread]
		for i in 2:
			var near: Array = pair[i]
			var far: Array = pair[1-i]
			if incidence[near] != 2 or incidence[far] != 2: continue
			if not tops.has(near) or not bottoms.has(far) or far[0].y < near[0].y: continue
			var lower: int = tops[near]
			var upper: int = bottoms[far]
			links[lower] = [tread,upper]
			incoming[upper] = true
	var starts := links.keys()
	starts.sort()
	var groups := []
	for first: int in starts:
		if incoming.has(first): continue
		var group := [first]
		var current := first
		# Each link gains at least the rise of its upper plane.
		while links.has(current):
			group.append_array(links[current])
			current = links[current][1]
		if group.size() >= 5: groups.append(group)
	return groups

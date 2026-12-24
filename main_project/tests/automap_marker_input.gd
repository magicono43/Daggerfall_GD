extends RefCounted
# Locate a visible fragment, including where a beacon covers the centre.
static func pixel(view: Control, key: String) -> Vector2:
	var row: Dictionary = view._markers._instances.get(key,{})
	if row.is_empty(): return Vector2.INF
	var at: Vector2 = view.screen_point(row.node.position)
	var transform: Transform2D = view._map.get_global_transform_with_canvas()
	for x in [0,1,-1,2,-2,3,-3,4,-4]:
		for y in [-4,4,0,-1,1,-2,2,-3,3,-5,5,-6,6,-7,7]:
			var p := transform.affine_inverse()*(transform*(at+Vector2(x,y)*0.5)).round()
			var hit: Dictionary = view.pick(p)
			if hit.get("note") == key or (hit.has("portal") and hit.portal+":"+str(hit.end)==key): return p
	return Vector2.INF

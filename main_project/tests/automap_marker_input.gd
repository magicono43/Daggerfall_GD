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

# Record what actually reached the disclosed mesh and the normal nearest-hit
# test. A miss at a centroid can be occlusion, clipping or a back face.
static func surface(h, view: Control, suffix: String, label: String) -> void:
	var key := "placement-00001/record-"+suffix
	var loc: Node = h.shell.dungeon_assembly
	var binding: Dictionary = loc._committed.bindings[key]
	var index: RefCounted = h.core.automap._index
	var live: Dictionary = loc.automap_transform(h.core.automap._ticket,key)
	var row := {"model":binding.record.model_id,"tags":binding.record.get("door_metadata",{}),
		"source":index.sources.has(key),"shown":0,"picked":0,"matched":true,"pose":live.get("transform")}
	for entry: Dictionary in view.model.entries:
		if index.segments[entry.id].source!=key: continue
		row.shown += 1
		var node: MeshInstance3D = view._nodes[view._entry_groups[entry.id]]
		if not live.ok or not node.transform.is_equal_approx(live.transform) or not node.material_override is ShaderMaterial or not entry.material is Material:
			row.matched = false
		var at: Vector3 = entry.transform*((entry.points[0]+entry.points[1]+entry.points[2])/3)
		var hit: Dictionary = view.pick(view.screen_point(at))
		if hit.has("segment") and index.segments[hit.segment].source==key: row.picked += 1
	h.observations[label+"-"+suffix] = row
	h.check("displayed faces use actual transform and map material "+label+suffix,true,row.matched)

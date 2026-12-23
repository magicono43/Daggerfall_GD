extends RefCounted
## LOC supplies static, north-up RMB geometry in metres from the settlement's
## southwest origin. X is east and Godot Z is south, including on a rebase.
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const Frame = Streets.Frame
const SIDE := Streets.SIDE

static func _placements(loc: Node, area: Dictionary) -> Array:
	var registry: RefCounted = loc.registry
	var grid: Dictionary = registry.point_query("layout.inputs",{"op":"classic-grid","site":area.layout})
	if not grid.ok:
		var read: Dictionary = loc.layouts.lookup(registry,area.layout)
		if not read.ok or read.record.value.data.get("mode")!="authored": return []
		var rows := []
		for item: Dictionary in read.record.value.data.placements:
			if item.context == "exterior":
				rows.append({"id":item.id,"block":item.block,"pose":Frame.pose(item.transform)})
		return rows
	var result := []
	for i in grid.blocks.size():
		var p: Dictionary = grid.blocks[i]
		var origin := Vector3((i%int(grid.width))*SIDE,0,-(i/int(grid.width))*SIDE)
		result.append({"id":p.id,"block":p.block,"pose":Transform3D(Basis.IDENTITY,origin)})
	return result

static func project(loc: Node, area: Dictionary, marks: Dictionary, restricted: Dictionary) -> Dictionary:
	var placements := _placements(loc,area)
	if placements.is_empty(): return {"ok":false,"kind":"layout"}
	var wanted := {}
	for p: Dictionary in placements:
		if not wanted.has(p.block): wanted[p.block] = []
		wanted[p.block].append_array(marks.get(p.id,{}).keys())
	var blocks := {}
	var positions := []
	var visible := []
	var bounds := Rect2()
	var tiles := []
	var copies := {}
	for p: Dictionary in placements:
		if not blocks.has(p.block):
			var read: Dictionary = loc.layouts.map_block(loc.registry,p.block,wanted[p.block])
			if not read.ok: return {"ok":false,"kind":"layout"}
			blocks[p.block] = read
		var block: Dictionary = blocks[p.block]
		var pose: Transform3D = p.pose
		var east := pose.basis.x
		var south := pose.basis.z
		var origin := pose * Vector3(0,0,-SIDE)
		var transform := Transform2D(Vector2(east.x,east.z),Vector2(south.x,south.z),Vector2(origin.x,origin.z))
		if not transform.is_conformal() or not is_equal_approx(transform.determinant(),1.0): return {"ok":false,"kind":"layout"}
		var rect := transform * Rect2(0,0,SIDE,SIDE)
		bounds = rect if positions.is_empty() else bounds.merge(rect)
		# A classic raster has no per-building ownership for every pixel.
		# Withhold its structure layer as a unit if any required shape is secret.
		var masked := restricted.has(p.id)
		var shape := [p.block,masked]
		if not copies.has(shape):
			copies[shape] = tiles.size()
			tiles.append({"ground":block.tiles,"pixels":PackedByteArray() if masked else block.pixels})
		positions.append({"transform":transform,"tile":copies[shape]})
		for id: String in marks.get(p.id,{}):
			if not block.points.has(id): return {"ok":false,"kind":"layout"}
			var point: Vector3 = pose * block.points[id]
			visible.append(marks[p.id][id].merged({"point":Vector2(point.x,point.z)}))
	return {"ok":true,"tiles":tiles,"placements":positions,"bounds":bounds,"marks":visible}

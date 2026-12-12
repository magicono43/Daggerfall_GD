extends SceneTree
## Escaped hot lookup: compare indexed hits with exhaustive exact triangles.
const Index = preload("res://scripts/loc/automap_index.gd")
const MeshQuery = preload("res://scripts/loc/climb_mesh.gd")
class CustomCollision extends RefCounted:
	var reads := 0
	var current := {}
	var tree: Dictionary:
		get: reads += 1; return current
var checks := 0
var failures := []
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func reference(index: RefCounted, hit: Dictionary) -> String:
	if not hit.get("ok",false) or not hit.get("found",false): return ""
	var key: String = hit.record.placement+"/"+hit.record.record
	if not index.faces.has(key): return ""
	var face: int = hit.get("face",-1)
	var faces: Array = [index.faces[key][face]] if face >= 0 and face < index.faces[key].size() else index.faces[key]
	var matches := []
	for ids: Array in faces:
		for id: String in ids:
			var p: PackedVector3Array = index.segments[id].points
			if MeshQuery.closest(hit.local_position,p[0],p[1],p[2]).distance_squared_to(hit.local_position) <= 0.000004: matches.append(id)
	if matches.is_empty(): return ""
	matches.sort(); return matches[0]
func layered_reference(index: RefCounted, hit: Dictionary) -> String:
	# Prior two-stage hot path, independent of the local grid.
	var key: String = hit.record.placement+"/"+hit.record.record
	var candidates := []; var branches: Array = [index.sources[key].collision_index.tree]
	while not branches.is_empty():
		var branch: Dictionary = branches.pop_back()
		if not branch.bounds.grow(0.002).has_point(hit.local_position): continue
		if branch.has("ids"):
			for at: int in branch.ids: candidates.append(at/3)
		else: branches.append(branch.left); branches.append(branch.right)
	var matches := []
	for face: int in candidates:
		for leaf: int in Index.leaf_candidates(index.face_trees[key][face],hit.local_position):
			var id: String = index.faces[key][face][leaf]; var p: PackedVector3Array = index.segments[id].points
			if MeshQuery.closest(hit.local_position,p[0],p[1],p[2]).distance_squared_to(hit.local_position) <= 0.000004: matches.append(id)
	if matches.is_empty(): return ""
	matches.sort(); return matches[0]
func _init() -> void: call_deferred("run")
func grid_checks() -> void:
	var points := PackedVector3Array([Vector3(-9,0,-9),Vector3(3,0,-9),Vector3(-9,0,3)])
	var shape := ConcavePolygonShape3D.new(); shape.set_faces(points)
	var index := Index.new()
	var prototype := {"shape":shape,"points":points,"kind":"replacement","climb_mesh":MeshQuery.new(points)}
	check("negative local geometry prepares",true,index.prepare({"ok":true,"sources":{"placed/negative":{"prototype":prototype,"transform":Transform3D.IDENTITY}}}).ok)
	if not failures.is_empty(): return
	var cells: Dictionary = index.hit_grids["placed/negative"].cells
	var count := 0
	for offsets: Array in cells.values(): count += offsets.size()
	check("grid membership is bounded per triangle",true,count > 0 and count <= 27*index.segments.size())
	for x: float in [-8.001,-8,-7.999,-4,-2.001,-2,-1.999,-0.001,0,0.001,2]:
		for y: float in [-0.0021,-0.002,-0.0019,0,0.0019,0.002,0.0021]:
			var hit := {"ok":true,"found":true,"record":{"placement":"placed","record":"negative"},"face":-1,"local_position":Vector3(x,y,-8)}
			check("cell seam "+str([x,y]),layered_reference(index,hit),index.hit_segment(hit))

func survey_checks() -> void:
	var index := Index.new()
	var ids := []
	for i in 260:
		var id := "part-%03d" % (259-i)
		ids.append(id)
		index.segments[id] = {"center":Vector3(0,0,-3.000001 if i%2 else -3.0)}
	for id: String in ["behind","distant","near"]:
		ids.append(id)
		index.segments[id] = {"center":Vector3(0,0,{"behind":4,"distant":-20,"near":1}[id])}
	index.source_segments["placed"] = ids
	var expected := ["near"]
	for i in range(1,256): expected.append("part-%03d" % i)
	var poses := {"placed":{"ok":true,"transform":Transform3D.IDENTITY}}
	var actual: Array = index.survey_candidates({"placed":true},poses,Vector3.ZERO,Vector3.FORWARD,18,{"part-000":true})
	check("range, near radius, highlights and stable ties spanning the 256 limit",expected,actual)

func run() -> void:
	grid_checks()
	survey_checks()
	var points := PackedVector3Array([Vector3.ZERO,Vector3(48,0,0),Vector3(0,0,48),Vector3(48,0,48),Vector3(0,0,48),Vector3(48,0,0)])
	var shape := ConcavePolygonShape3D.new(); shape.set_faces(points)
	var prototype := {"shape":shape,"points":points,"kind":"replacement","climb_mesh":MeshQuery.new(points)}
	var input := {"ok":true,"sources":{"placement-a/record-a":{"prototype":prototype,"transform":Transform3D.IDENTITY},"placement-b/record-a":{"prototype":prototype,"transform":Transform3D(Basis.IDENTITY,Vector3(100,0,0))}}}
	var index := Index.new()
	check("large subdivided model prepares",true,index.prepare(input).ok)
	check("realistic large face has many subdivision leaves",true,index.faces["placement-a/record-a"][0].size() >= 256)
	check("placed occurrences share immutable prototype lookup",true,is_same(index.face_trees["placement-a/record-a"],index.face_trees["placement-b/record-a"]))
	check("placed occurrences share the prepared lookup",true,is_same(index.hit_grids["placement-a/record-a"],index.hit_grids["placement-b/record-a"]))
	var tests := []
	for position: Vector3 in [Vector3.ZERO,Vector3(1,0,1),Vector3(12,0,12),Vector3(24,0,24),Vector3(47,0,47),Vector3(48,0,48),Vector3(-0.001,0,0),Vector3(49,0,1),Vector3(24,0.0019,24),Vector3(24,0.0021,24)]:
		for face: int in [-1,0,1,999]:
			for placement: String in ["placement-a","placement-b"]:
				tests.append({"ok":true,"found":true,"record":{"placement":placement,"record":"record-a"},"face":face,"local_position":position})
	index.measure_queries = true
	var largest := 0
	for i in tests.size():
		check("exact hit and stable seam tie "+str(i),reference(index,tests[i]),index.hit_segment(tests[i]))
		largest = maxi(largest,int(index.query_costs.triangles))
	check("point lookup does not test the full subdivided face",true,largest < index.faces["placement-a/record-a"][0].size()/4)
	check("unrecognized source fails closed","",index.hit_segment({"ok":true,"found":true,"record":{"placement":"absent","record":"record-a"},"local_position":Vector3.ZERO}))
	check("unavailable hit fails closed","",index.hit_segment({"ok":false}))
	var grid := PackedVector3Array()
	for x in 3:
		for z in 3:
			var a := Vector3(x*8,0,z*8); var b := a+Vector3(8,0,0); var c := a+Vector3(0,0,8); var d := a+Vector3(8,0,8)
			grid.append_array(PackedVector3Array([a,b,c,b,d,c]))
	# Different overlapping subdivisions and a vertical triangle exercise exact
	# winner ordering and all levels of the original collision BVH.
	grid.append_array(PackedVector3Array([Vector3.ZERO,Vector3(24,0,0),Vector3(0,0,24),Vector3(12,-4,0),Vector3(12,4,0),Vector3(12,0,24)]))
	var grid_shape := ConcavePolygonShape3D.new(); grid_shape.set_faces(grid)
	var grid_index := Index.new()
	check("multi-branch overlapping geometry prepares",true,grid_index.prepare({"ok":true,"sources":{"grid/record":{"prototype":{"shape":grid_shape,"points":grid,"kind":"replacement","climb_mesh":MeshQuery.new(grid)},"transform":Transform3D.IDENTITY}}}).ok)
	var grid_hits := []
	for x: float in [0,4,8,12,16,20,24,25]:
		for z: float in [0,4,8,12,16,20,24,25]:
			for y: float in [-0.0021,-0.002,-0.0019,0,0.0019,0.002,0.0021]:
				var hit := {"ok":true,"found":true,"record":{"placement":"grid","record":"record"},"face":-1,"local_position":Vector3(x,y,z)}
				grid_hits.append(hit)
				check("local grid keeps prior boundary/tie result "+str(grid_hits.size()),layered_reference(grid_index,hit),grid_index.hit_segment(hit))
	var lookup_usec := {"layered":0,"grid":0}
	for path: String in ["layered","grid","grid","layered"]:
		var clock := Time.get_ticks_usec()
		for hit: Dictionary in grid_hits:
			if path == "layered": layered_reference(grid_index,hit)
			else: grid_index.hit_segment(hit)
		lookup_usec[path] += Time.get_ticks_usec()-clock
	var custom := CustomCollision.new(); custom.current = prototype.climb_mesh.tree
	var custom_index := Index.new()
	check("custom collision index prepares",true,custom_index.prepare({"ok":true,"sources":{"custom/record":{"prototype":prototype.merged({"climb_mesh":custom},true),"transform":Transform3D.IDENTITY}}}).ok)
	check("custom collision getter is not called during preparation",0,custom.reads)
	check("custom collision index keeps ordinary lookup",true,custom_index.hit_grids["custom/record"].is_empty())
	var custom_hit := {"ok":true,"found":true,"record":{"placement":"custom","record":"record"},"face":-1,"local_position":Vector3(1,0,1)}
	check("custom tree yields the same exact segment",reference(custom_index,custom_hit),custom_index.hit_segment(custom_hit))
	check("custom getter dispatches for the current query",1,custom.reads)
	custom.current = {"bounds":AABB(Vector3(100,100,100),Vector3.ONE),"ids":[0]}
	check("next query observes a custom tree replacement","",custom_index.hit_segment(custom_hit))
	check("custom getter is read afresh",2,custom.reads)
	custom_hit.face = 0
	check("explicit face hint still uses the exact face",reference(custom_index,custom_hit),custom_index.hit_segment(custom_hit))
	check("face hint retains the original no-tree-read behavior",2,custom.reads)
	var started := Time.get_ticks_usec()
	for i in 100: reference(index,tests[i%tests.size()])
	var reference_usec := Time.get_ticks_usec()-started
	started = Time.get_ticks_usec()
	for i in 100: index.hit_segment(tests[i%tests.size()])
	var indexed_usec := Time.get_ticks_usec()-started
	print(JSON.stringify({"suite":"automap-hit-query","ok":failures.is_empty(),"checks":checks,"failures":failures,"leaf_count":index.faces["placement-a/record-a"][0].size(),"largest_exact_tests":largest,"reference_100_usec":reference_usec,"indexed_100_usec":indexed_usec,"lookup_microseconds":lookup_usec,"queries_per_path":grid_hits.size()*2}))
	quit(0 if failures.is_empty() else 1)

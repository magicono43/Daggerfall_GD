extends SceneTree
## Escaped hot lookup: compare indexed hits with exhaustive exact triangles.
const Index = preload("res://scripts/loc/automap_index.gd")
const MeshQuery = preload("res://scripts/loc/climb_mesh.gd")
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
func _init() -> void: call_deferred("run")
func run() -> void:
	var points := PackedVector3Array([Vector3.ZERO,Vector3(48,0,0),Vector3(0,0,48),Vector3(48,0,48),Vector3(0,0,48),Vector3(48,0,0)])
	var shape := ConcavePolygonShape3D.new(); shape.set_faces(points)
	var prototype := {"shape":shape,"points":points,"kind":"replacement","climb_mesh":MeshQuery.new(points)}
	var input := {"ok":true,"sources":{"placement-a/record-a":{"prototype":prototype,"transform":Transform3D.IDENTITY},"placement-b/record-a":{"prototype":prototype,"transform":Transform3D(Basis.IDENTITY,Vector3(100,0,0))}}}
	var index := Index.new()
	check("large subdivided model prepares",true,index.prepare(input).ok)
	check("realistic large face has many subdivision leaves",true,index.faces["placement-a/record-a"][0].size() >= 256)
	check("placed occurrences share immutable prototype lookup",true,is_same(index.face_trees["placement-a/record-a"],index.face_trees["placement-b/record-a"]))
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
	var started := Time.get_ticks_usec()
	for i in 100: reference(index,tests[i%tests.size()])
	var reference_usec := Time.get_ticks_usec()-started
	started = Time.get_ticks_usec()
	for i in 100: index.hit_segment(tests[i%tests.size()])
	var indexed_usec := Time.get_ticks_usec()-started
	print(JSON.stringify({"suite":"automap-hit-query","ok":failures.is_empty(),"checks":checks,"failures":failures,"leaf_count":index.faces["placement-a/record-a"][0].size(),"largest_exact_tests":largest,"reference_100_usec":reference_usec,"indexed_100_usec":indexed_usec}))
	quit(0 if failures.is_empty() else 1)

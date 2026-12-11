extends SceneTree
## Actual native ray equivalence plus controlled-layout scan equivalence. Full
## PH data volume and ordinary entry are measured by the separate route course.
const Fixture = preload("res://tests/automap_disclosure_cases.gd")
var checks := 0
var failures := []
class Assembly extends "res://scripts/loc/dungeon_assembly.gd":
	var reads := 0
	var retire_after_first := false
	var view := {"bindings":{},"layout":{},"geometry_version":"course","context_version":"course"}
	func prepared_actor_queries() -> bool: return true
	func prepared_automap_queries() -> bool: return true
	func _view(_ticket: Dictionary) -> Dictionary:
		reads += 1
		return {} if retire_after_first and reads > 1 else view
	func add_source(key: String, size_: Vector3, position_: Vector3) -> StaticBody3D:
		var instance := Node3D.new(); _live.add_child(instance); instance.position = position_
		var body := StaticBody3D.new(); instance.add_child(body)
		var collider := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = size_; collider.shape = box; collider.set_meta("scoped_record",key); body.add_child(collider)
		view.bindings[key] = {"identity":{"placement":key.get_slice("/",0),"record":key.get_slice("/",1)}}
		_map_runtime[key] = {"node":weakref(instance)}
		return body
class CustomAssembly extends "res://scripts/loc/dungeon_assembly.gd":
	var calls := 0
	func geometry_ray(_ticket: Dictionary, _from: Vector3, _to: Vector3, _excluded: Array[RID] = []) -> Dictionary:
		calls += 1
		var result := {"ok":false,"kind":"custom-rejection"}; result.make_read_only()
		return result
class ScanAssembly extends Fixture.Assembly:
	var prepared := false
	var batches := 0
	var reject_batch := -1
	var after_batch: Callable
	func prepared_automap_queries() -> bool: return prepared
	func automap_query_batch(ticket: Dictionary, requests: Array, excluded: Array[RID]) -> Dictionary:
		batches += 1
		if batches == reject_batch: return {"ok":false}
		var hits := []
		for request: Dictionary in requests:
			hits.append(automap_ray(ticket,request.from,request.to,excluded) if request.map else geometry_ray(ticket,request.from,request.to,excluded))
		if after_batch.is_valid():
			var callback := after_batch; after_batch = Callable(); callback.call()
		return {"ok":true,"hits":hits}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func run() -> void:
	await ray_checks()
	if failures.is_empty(): await scan_checks()
	print(JSON.stringify({"suite":"automap-prepared-queries","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
func ray_checks() -> void:
	var empty: Array[RID] = []
	var assembly := Assembly.new(); root.add_child(assembly)
	assembly._live = Node3D.new(); assembly.add_child(assembly._live)
	assembly.add_source("placed/floor",Vector3(8,0.2,20),Vector3(0,-0.1,-3))
	var wall := assembly.add_source("placed/wall",Vector3(8,3,0.2),Vector3(0,1.5,-3))
	await physics_frame; await physics_frame
	var requests := [{"from":Vector3(0,1,0),"to":Vector3(0,-1,0),"map":true},{"from":Vector3(0,1,0),"to":Vector3(0,1,-6),"map":false},{"from":Vector3(0,5,0),"to":Vector3(0,5,-6),"map":true}]
	for skip: bool in [false,true]:
		var excluded: Array[RID] = []
		if skip: excluded.append(wall.get_rid())
		var ordinary := []
		for request: Dictionary in requests:
			var hit: Dictionary = assembly.automap_ray({},request.from,request.to,excluded) if request.map else assembly.geometry_ray({},request.from,request.to,excluded)
			hit.erase("ticket"); ordinary.append(hit)
		assembly.reads = 0
		var batch := assembly.automap_query_batch({},requests,excluded)
		check("native batch admits "+str(skip),true,batch.ok)
		check("native map/geometry/miss/shape/exclusions stay exact "+str(skip),ordinary,batch.hits)
		check("one batch checks the live view at admission and completion "+str(skip),2,assembly.reads)
	assembly._map_runtime.erase("placed/floor")
	check("a missing current source pose fails closed",false,assembly.automap_query_batch({},[requests[0]],empty).hits[0].ok)
	check("invalid endpoint is rejected before native query",false,assembly.automap_query_batch({},[{"from":Vector3.ZERO,"to":"bad","map":true}],empty).ok)
	check("out-of-frame endpoint cannot disclose geometry",false,assembly.automap_query_batch({},[{"from":Vector3.ZERO,"to":Vector3.INF,"map":false}],empty).ok)
	assembly.reads = 0; assembly.retire_after_first = true
	check("retirement before batch publication rejects every hit",false,assembly.automap_query_batch({},requests,empty).ok)
	assembly.retire_after_first = false
	var custom := CustomAssembly.new(); root.add_child(custom)
	check("derived provider is not implicitly opted in",false,custom.prepared_automap_queries())
	var declined := custom.automap_query_batch({},requests,empty)
	check("custom geometry rejection is still dispatched",3,custom.calls)
	check("custom point rejection cannot become a batch hit",true,declined.hits.all(func(hit: Dictionary): return not hit.ok and hit.kind == "custom-rejection"))
	custom.free(); assembly.free()
func scan_owner(core: RefCounted, view_source: RefCounted) -> RefCounted:
	var owner := Fixture.Owner.new(core); owner._scope = "unit-scope"; owner._content = 1
	owner._ticket = {"id":"unit-ticket"}; owner._policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json")).entries[0].value
	owner.memory.visit("unit-player",core.world.context,owner._policy.retention)
	check("controlled scan index prepares",true,owner.prepare_index(owner._ticket).ok)
	owner.bind_view(view_source)
	return owner
func scan_checks() -> void:
	var empty: Array[RID] = []
	var assembly := ScanAssembly.new(); root.add_child(assembly)
	assembly.add_source("placed/near-floor",Vector3(8,0.2,6),Vector3(0,-0.1,0))
	assembly.add_source("placed/closed-door",Vector3(12,3,0.15),Vector3(0,1.5,-3))
	assembly.add_source("placed/hidden-floor",Vector3(8,0.2,7),Vector3(0,-0.1,-6.6))
	assembly.add_source("placed/solid-ceiling",Vector3(14,0.2,20),Vector3(0,3.1,-4))
	assembly.add_source("placed/upper-floor",Vector3(8,0.2,7),Vector3(0,5,-6.6))
	await physics_frame; await physics_frame
	var core := Fixture.Core.new(); core.placement.assembly = assembly
	var view_source := Fixture.View.new()
	var ordinary := scan_owner(core,view_source); var prepared := scan_owner(core,view_source)
	for opened: bool in [false,true]:
		if opened:
			assembly.bodies["placed/closed-door"].collision_layer = 0; assembly.bodies["placed/closed-door"].position.y += 5; assembly.revision += 1
			await physics_frame; await physics_frame
		assembly.prepared = false; var old: Dictionary = ordinary.scan(view_source.value,empty)
		assembly.prepared = true; var current: Dictionary = prepared.scan(view_source.value,empty)
		check("ordinary/prepared scan commits exact result "+str(opened),old,current)
		check("earned IDs, highlights and order stay exact "+str(opened),ordinary.memory.state,prepared.memory.state)
		check("same first hit and local source point "+str(opened),ordinary.measurements.last_down,prepared.measurements.last_down)
		check("same required witness ray count "+str(opened),ordinary.measurements.scan_rays,prepared.measurements.scan_rays)
		check("same unfinished bounded sweep "+str(opened),ordinary._survey,prepared._survey)
		for index in 34:
			assembly.prepared = false
			if not ordinary._survey.is_empty(): ordinary.advance_survey(view_source.value,empty)
			assembly.prepared = true
			if not prepared._survey.is_empty(): prepared.advance_survey(view_source.value,empty)
			check("same earned order after each survey batch "+str([opened,index]),ordinary.memory.state,prepared.memory.state)
			check("same remaining survey after each batch "+str([opened,index]),ordinary._survey,prepared._survey)
		check("subsequent surface sweep remains exact "+str(opened),ordinary.memory.state,prepared.memory.state)
	for failure: String in ["query","mechanism","visit"]:
		var stale := scan_owner(core,view_source); assembly.prepared = true
		stale.scan(view_source.value,empty)
		check("survey failure setup has undisclosed candidates "+failure,false,stale._survey.is_empty())
		if stale._survey.is_empty(): break
		var before: Dictionary = stale.memory.state.duplicate(true)
		if failure == "query": assembly.reject_batch = assembly.batches+2
		elif failure == "mechanism": assembly.after_batch = func(): assembly.revision += 1
		else: assembly.after_batch = func(): core.world.context.visit = "replacement-visit"
		stale.advance_survey(view_source.value,empty)
		check("failed/stale batch grants no knowledge "+failure,before,stale.memory.state)
		check("failed/stale batch releases unfinished sweep "+failure,true,stale._survey.is_empty())
		assembly.reject_batch = -1; core.world.context.visit = "unit-visit"
	assembly.free()

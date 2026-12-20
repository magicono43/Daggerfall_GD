extends SceneTree
## Actual native ray equivalence plus controlled-layout scan equivalence. Full
## PH data volume and ordinary entry are measured by the separate route course.
const Fixture = preload("res://tests/automap_disclosure_cases.gd")
var checks := 0
var failures := []
class ScheduledWorld extends Fixture.World:
	func native_layout_ticket(_layout: String) -> Dictionary: return {"id":"unit-ticket"}
class ScheduledCore extends Fixture.Core:
	var player_actor := "unit-player"
	func _init() -> void: world = ScheduledWorld.new()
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
		if _map_runtime.is_empty(): _map_runtime = {"sources":{},"cells":{}}
		_map_runtime.sources[key] = {"node":weakref(instance)}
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
	var requests_per_step := 0
	var batches_per_step := []
	var first_direction := Vector3.ZERO
	var reject_batch := -1
	var after_batch: Callable
	func prepared_automap_queries() -> bool: return prepared
	func automap_query_batch(ticket: Dictionary, requests: Array, excluded: Array[RID]) -> Dictionary:
		batches += 1
		if requests_per_step == 0 and not requests.is_empty():
			first_direction = (requests[0].to-requests[0].from).normalized()
		requests_per_step += requests.size()
		batches_per_step.append(requests.duplicate())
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
	assembly._map_runtime.sources.erase("placed/floor")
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
	var core := ScheduledCore.new(); core.placement.assembly = assembly
	var view_source := Fixture.View.new()
	var ordinary := scan_owner(core,view_source); var prepared := scan_owner(core,view_source)
	var staged := scan_owner(core,view_source)
	var crossing := scan_owner(core,view_source)
	assembly.prepared = true
	fan_boundaries(core,view_source,assembly)
	crossing.advance(0.25)
	check("first bearing starts against closed geometry",true,crossing._fan.sources.has("placed/closed-door"))
	for opened: bool in [false,true]:
		if opened:
			assembly.bodies["placed/closed-door"].collision_layer = 0; assembly.bodies["placed/closed-door"].position.y += 5; assembly.revision += 1
			await physics_frame; await physics_frame
			crossing.advance(1.0/60)
			check("an opening door drops previous source hints",false,crossing._fan.sources.has("placed/closed-door"))
			check("fresh side bearing can see past the changed door",true,crossing._fan.sources.has("placed/hidden-floor"))
		assembly.prepared = false; var old: Dictionary = ordinary.scan(view_source.value,empty)
		assembly.prepared = true; var current: Dictionary = prepared.scan(view_source.value,empty)
		check("ordinary/prepared scan commits exact result "+str(opened),old,current)
		check("earned IDs, highlights and order stay exact "+str(opened),ordinary.memory.state,prepared.memory.state)
		check("same first hit and local source point "+str(opened),ordinary.measurements.last_down,prepared.measurements.last_down)
		check("same required witness ray count "+str(opened),ordinary.measurements.scan_rays,prepared.measurements.scan_rays)
		check("same unfinished bounded sweep "+str(opened),ordinary._survey,prepared._survey)
		var ray_count := 0
		for bearing in 5:
			assembly.requests_per_step = 0
			assembly.batches_per_step.clear()
			var previous: Dictionary = staged.memory.current().highlights.duplicate()
			var hints: Dictionary = staged._fan.get("sources",{}).duplicate()
			staged.advance(0.25 if bearing == 0 else 1.0/60)
			check_witnesses(staged,assembly,previous,hints)
			check("one bearing per update "+str([opened,bearing]),bearing+1,staged._fan.get("next"))
			check("bounded wall, floors, selected rays and witnesses "+str([opened,bearing]),true,assembly.requests_per_step <= 25)
			ray_count += assembly.requests_per_step
			if bearing == 0:
				check("downward hit is earned on the first eligible update "+str(opened),ordinary.measurements.last_down,staged.measurements.last_down)
				check("first bearing earns closed-map discovery "+str(opened),true,staged.memory.current().discovery.size() > 0)
		if not opened: check("repeated highlights actually save witness queries",true,ray_count < ordinary.measurements.scan_rays+20)
		else: check("newly visible geometry retains all witnesses",ordinary.measurements.scan_rays+20,ray_count)
		check("held view earns identical geometry and highlights "+str(opened),ordinary.memory.state,staged.memory.state)
		assembly.requests_per_step = 0
		staged.advance(1.0/60)
		check("selection has no rays or outstanding fan "+str(opened),true,assembly.requests_per_step == 0 and staged._fan.is_empty())
		check("held view retains candidate order "+str(opened),ordinary._survey,staged._survey)
		for index in 34:
			assembly.prepared = false
			if not ordinary._survey.is_empty(): ordinary.advance_survey(view_source.value,empty)
			assembly.prepared = true
			if not prepared._survey.is_empty(): prepared.advance_survey(view_source.value,empty)
			if not staged._survey.is_empty(): staged.advance(1.0/60)
			check("scheduled survey earns same knowledge "+str([opened,index]),ordinary.memory.state,staged.memory.state)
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

func check_witnesses(owner: RefCounted, assembly: ScanAssembly, previous: Dictionary, hints: Dictionary) -> void:
	# Independently replay all selected rays on unchanged test geometry.
	# Omit only redundant witnesses that cannot earn an ID or a source hint.
	var batches: Array = assembly.batches_per_step
	check("five batches per bearing",5,batches.size())
	if batches.size() != 5: return
	var first := []; var second := []
	var empty: Array[RID] = []
	for ray: Dictionary in batches[2]:
		var hit: Dictionary = assembly.automap_ray({},ray.from,ray.to,empty)
		var id: String = owner._index.hit_segment(hit)
		if id.is_empty() or (previous.has(id) and hints.has(owner._index.segments[id].source)): continue
		var dir: Vector3 = (ray.to-ray.from).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.5: side = Vector3.RIGHT
		var offset: Vector3 = side*float(owner._policy.scan.protection_m)
		first.append(ray.from+offset)
		var witness := assembly.geometry_ray({},ray.from+offset,ray.to+offset,empty)
		if owner._same_scan_surface(witness,hit):
			second.append(ray.from+dir.cross(side).normalized()*float(owner._policy.scan.protection_m))
	for index in 2:
		var expected: Array = [first,second][index]
		var actual: Array = batches[3+index]
		check("exact required witness count "+str(index),expected.size(),actual.size())
		for i in mini(expected.size(),actual.size()):
			check("required witness starts at correct offset",true,expected[i].is_equal_approx(actual[i].from))

func fan_boundaries(core: ScheduledCore, view: Fixture.View, assembly: ScanAssembly) -> void:
	var owner := scan_owner(core,view)
	owner._policy.scan.interval_s = 0.5
	owner.advance(0.25)
	check("respects modified interval before starting a fan",true,owner._fan.is_empty())
	owner.advance(0.25)
	check("first bearing faces forward",1,owner._fan.get("next"))
	view.value.forward = Vector3.RIGHT
	view.value.right = Vector3.BACK
	assembly.requests_per_step = 0
	owner.advance(1.0/60)
	check("brief turn uses current aim for the scheduled side bearing",true,assembly.first_direction.is_equal_approx(Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(-20))))
	view.value.forward = Vector3.FORWARD
	view.value.right = Vector3.RIGHT
	for reason: String in ["pause","save","failure","mechanism","visit","view"]:
		var partial := scan_owner(core,view)
		partial.advance(0.25)
		var before: Dictionary = partial.memory.state.duplicate(true)
		match reason:
			"pause": core.gates.allowed = false
			"save": core._save_capture = true
			"failure": assembly.reject_batch = assembly.batches+4
			"mechanism": assembly.after_batch = func(): assembly.revision += 1
			"visit": assembly.after_batch = func(): core.world.context.visit = "other"
			"view": assembly.after_batch = func(): view.value = view.value.merged({"eye":Vector3.ONE},true)
		partial.advance(1.0/60)
		check("interrupted fan grants nothing "+reason,before,partial.memory.state)
		check("interrupted fan releases work "+reason,true,partial._fan.is_empty() and partial._survey.is_empty())
		core.gates.allowed = true; core._save_capture = false; assembly.reject_batch = -1
		core.world.context.visit = "unit-visit"; view.value.eye = Vector3(0,1.6,0)
		partial.advance(1.0/60)
		check("released work cannot resume "+reason,true,partial._fan.is_empty())
	owner.retire("unit-scope")
	check("retirement releases fan and index",true,owner._fan.is_empty() and owner._index == null)

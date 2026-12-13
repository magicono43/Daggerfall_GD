extends SceneTree
## Short controlled-layout course using actual Jolt collision and production LOC
## scan/index/memory. This is not the ordinary PH or a real visit-provider claim.
const Owner = preload("res://scripts/loc/automap.gd")
const Index = preload("res://scripts/loc/automap_index.gd")
const Memory = preload("res://scripts/loc/automap_memory.gd")
var checks = []
class Gate:
	extends RefCounted
	var allowed = true
	func simulation() -> bool: return allowed
class View:
	extends RefCounted
	var value = {"ok":true,"eye":Vector3(0,1.6,0),"forward":Vector3.FORWARD,"right":Vector3.RIGHT}
	func automap_context(_scope: String) -> Dictionary: return value
class Placement:
	extends RefCounted
	var assembly: Node3D
	func automap_context(_scope: String,_ticket: Dictionary) -> Dictionary:
		var excluded: Array[RID] = []
		return {"ok":true,"position":Vector3.ZERO,"excluded":excluded}
class Definitions:
	extends RefCounted
	func content_ticket() -> int: return 1
class World:
	extends RefCounted
	var context = {"site":"unit-site","layout":"unit-layout","visit":"unit-visit"}
	func automap_context(_scope: String) -> Dictionary: return {"ok":true,"context":context.duplicate()}
	func layout_ticket_matches(layout: String, ticket: Dictionary) -> bool: return layout == "unit-layout" and ticket == {"id":"unit-ticket"}
	func geometry(_scope: String) -> Dictionary: return {"layout":"unit-layout","visit":"unit-visit","geometry_version":"unit-geometry","context_version":"unit-context"}
class Core:
	extends RefCounted
	var gates = Gate.new()
	var world = World.new()
	var actors = {"definitions":Definitions.new()}
	var placement = Placement.new()
	var _save_capture = false
	func busy() -> bool: return false
	func snapshot() -> Dictionary: return {"session":"unit-scope","ready":true}
class Assembly:
	extends Node3D
	var sources = {}
	var bodies = {}
	var ids = {}
	var revision = 0
	func add_source(key: String, size_: Vector3, position_: Vector3) -> void:
		var body = StaticBody3D.new(); body.position = position_
		var box = BoxMesh.new(); box.size = size_; var points = box.get_faces()
		var shape = ConcavePolygonShape3D.new(); shape.backface_collision = true; shape.set_faces(points)
		var collision = CollisionShape3D.new(); collision.shape = shape; body.add_child(collision); add_child(body)
		bodies[key] = body; ids[body.get_instance_id()] = key
		sources[key] = {"prototype":{"shape":shape,"points":points,"kind":"replacement","climb_mesh":preload("res://scripts/loc/climb_mesh.gd").new(points)},"transform":body.transform}
	func automap_sources(_ticket: Dictionary) -> Dictionary: return {"ok":true,"sources":sources}
	func geometry_context(_ticket: Dictionary) -> Dictionary: return {"ok":true}
	func automap_revision(_ticket: Dictionary) -> int: return revision
	func automap_transform(_ticket: Dictionary, key: String) -> Dictionary:
		return {"ok":true,"transform":bodies[key].global_transform} if bodies.has(key) else {"ok":false}
	func geometry_ray(_ticket: Dictionary, from: Vector3, to: Vector3, excluded: Array[RID]) -> Dictionary:
		var query = PhysicsRayQueryParameters3D.create(from,to); query.exclude = excluded
		var hit = get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty(): return {"ok":true,"found":false}
		var key: String = ids.get(hit.collider.get_instance_id(),"")
		if key.is_empty(): return {"ok":false}
		return {"ok":true,"found":true,"position":hit.position,"normal":hit.normal,"face":int(hit.get("face_index",-1)),"record":{"placement":key.get_slice("/",0),"record":key.get_slice("/",1)}}
	func automap_ray(ticket: Dictionary, from: Vector3, to: Vector3, excluded: Array[RID]) -> Dictionary:
		var hit = geometry_ray(ticket,from,to,excluded)
		if hit.get("found",false): hit.local_position = bodies[hit.record.placement+"/"+hit.record.record].to_local(hit.position)
		return hit
func check(label: String, value: bool) -> void: checks.append({"scenario":label,"ok":value})
func _initialize() -> void: call_deferred("run")
func has_source(owner: RefCounted, source: String) -> bool:
	for id: String in owner.memory.current().discovery:
		if owner._index.segments[id].source == source: return true
	return false
func sweep(owner: RefCounted, view: Dictionary) -> void:
	var excluded: Array[RID] = []
	var scan: Dictionary = owner.scan(view,excluded); check("eligible bounded scan completes",scan.ok)
	for i in 34:
		if owner._survey.is_empty(): return
		owner.advance_survey(view,excluded)
func run() -> void:
	var assembly = Assembly.new(); root.add_child(assembly)
	assembly.add_source("placed/near-floor",Vector3(8,0.2,6),Vector3(0,-0.1,0))
	assembly.add_source("placed/closed-door",Vector3(12,3,0.15),Vector3(0,1.5,-3))
	assembly.add_source("placed/hidden-floor",Vector3(8,0.2,7),Vector3(0,-0.1,-6.6))
	assembly.add_source("placed/solid-ceiling",Vector3(14,0.2,20),Vector3(0,3.1,-4))
	assembly.add_source("placed/upper-floor",Vector3(8,0.2,7),Vector3(0,5,-6.6))
	await physics_frame; await physics_frame
	var core = Core.new(); core.placement.assembly = assembly
	var owner = Owner.new(core); owner._scope = "unit-scope"; owner._content = 1
	owner._ticket = {"id":"unit-ticket"}; owner._policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json")).entries[0].value
	owner.memory.visit("unit-player",{"site":"unit-site","layout":"unit-layout","visit":"unit-visit"},owner._policy.retention)
	# Exercise discard, including retirement before the first eligible update.
	var pending = Owner.new(core)
	for cancel in [true,false]:
		var candidate := Index.new()
		var thread := Thread.new()
		var operation := {"scope":"unit-scope","id":"start","generation":2}
		var started := thread.start(candidate.build.bind(Index.capture(assembly.automap_sources(owner._ticket))))
		check("candidate starts",started == OK)
		if started != OK: continue
		pending._fresh = {"thread":thread,"candidate":candidate,"operation":operation,"scope":"unit-scope"}
		if cancel: pending.finish_fresh_index(core,operation,false)
		else: pending.retire("unit-scope")
		check("failed or retired entry joins and drops work",not thread.is_started() and pending._fresh.is_empty() and pending._index == null)
	owner._fresh = {"scope":"unit-scope","ticket":{"id":"superseded"},"version":1,"candidate":Index.new(),"result":{"ok":false}}
	check("controlled effective geometry index prepares",owner.prepare_index(owner._ticket).ok)
	check("stale candidate falls back without carrying a failure",owner._fresh.is_empty() and owner._failed_ticket.is_empty() and not owner.measurements.has("join_usec"))
	var view_source = View.new(); owner.bind_view(view_source); var view: Dictionary = view_source.value
	sweep(owner,view)
	check("occupied floor earns discovery",has_source(owner,"placed/near-floor"))
	check("closed actual collision hides the rear floor",not has_source(owner,"placed/hidden-floor"))
	check("solid ceiling hides another storey",not has_source(owner,"placed/upper-floor"))
	var fabricated: Dictionary = view.duplicate(); fabricated.eye += Vector3(0,0,-8)
	check("UI cannot submit a fabricated scan viewpoint",not owner.scan(fabricated,[]).ok)
	var wrong_exclusion: Array[RID] = [assembly.bodies["placed/closed-door"].get_rid()]
	check("UI cannot exclude a closed door from discovery",not owner.scan(view,wrong_exclusion).ok)
	core.world.context.visit = "next-committed-visit"
	check("stale visit cannot project or commit against current WORLD",not owner.current("unit-scope") and not owner.scan(view,[]).ok)
	core.world.context.visit = "unit-visit"
	var first_id: String = owner.memory.current().discovery.keys()[0]
	var segment: Dictionary = owner._index.segments[first_id]
	var hit = {"segment":first_id,"compatibility":segment.compatibility,"anchor":segment.points[0],"layout":"unit-layout","visit":"expired-visit"}
	check("old child note callback cannot edit a later visit",not owner.edit_note("unit-scope",hit,"stale").ok)
	var before: Dictionary = owner.memory.state.duplicate(true)
	check("no completed scan history",owner._survey.is_empty())
	assembly.bodies["placed/closed-door"].collision_layer = 0; assembly.bodies["placed/closed-door"].position.y += 5; assembly.revision += 1
	await physics_frame; await physics_frame
	sweep(owner,view)
	check("opened current door exposes actual rear geometry",has_source(owner,"placed/hidden-floor"))
	check("opening never exposes geometry through solid ceiling",not has_source(owner,"placed/upper-floor"))
	check("actual opened pose point projection follows moving source",assembly.automap_transform(owner._ticket,"placed/closed-door").transform.origin.y > 6)
	var changed_view: Dictionary = view.duplicate(); changed_view.forward = Vector3.RIGHT
	owner._survey = {"eye":view.eye,"forward":view.forward,"visit":"unit-visit","mechanisms":assembly.revision,"candidates":[],"cursor":0}
	owner.advance_survey(changed_view,[])
	check("changed view releases stale unfinished sweep",owner._survey.is_empty())
	owner._survey = {"eye":view.eye,"forward":view.forward,"visit":"unit-visit","mechanisms":assembly.revision,"candidates":[],"cursor":0}; assembly.revision += 1
	owner.advance_survey(view,[])
	check("moving geometry invalidates stale unfinished sweep",owner._survey.is_empty())
	core.gates.allowed = false
	owner._survey = {"eye":view.eye,"forward":view.forward,"visit":"unit-visit","mechanisms":assembly.revision,"candidates":[],"cursor":0}
	owner.advance_survey(view,[]); check("paused map cannot finish a pending discovery sweep",owner._survey.is_empty())
	core.gates.allowed = true
	check("discovery is useful knowledge rather than a scan receipt",owner.memory.current().discovery.size() > before.maps["unit-site"].discovery.size())
	owner.retire("unit-scope"); check("retirement releases source index and knowledge scope",owner._index == null and owner.memory.state.maps.is_empty())
	assembly.free()
	var ok: bool = checks.all(func(c): return c.ok)
	print(JSON.stringify({"ok":ok,"count":checks.size(),"checks":checks}))
	quit(0 if ok else 1)

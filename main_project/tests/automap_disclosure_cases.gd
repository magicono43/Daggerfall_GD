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
	var spatial := {"translation":Vector3.ZERO}
	var context = {"site":"unit-site","layout":"unit-layout","visit":"unit-visit"}
	func automap_context(_scope: String) -> Dictionary: return {"ok":true,"context":context.duplicate()}
	func layout_ticket_matches(layout: String, ticket: Dictionary) -> bool: return layout == context.layout and ticket == {"id":"unit-ticket"}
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
	var route_bindings := {}
	var route_frames := {}
	func live() -> bool: return true
	func mechanism_owner() -> Node: return self
	func add_source(key: String, size_: Vector3, position_: Vector3) -> void:
		var box = BoxMesh.new(); box.size = size_; var points = box.get_faces()
		var shape = ConcavePolygonShape3D.new(); shape.backface_collision = true; shape.set_faces(points)
		add_prototype(key,{"shape":shape,"points":points,"kind":"replacement","climb_mesh":preload("res://scripts/loc/climb_mesh.gd").new(points)},position_)
	func add_prototype(key: String, prototype: Dictionary, position_: Vector3) -> void:
		var body = StaticBody3D.new(); body.position = position_
		var collision = CollisionShape3D.new(); collision.shape = prototype.shape; body.add_child(collision); add_child(body)
		bodies[key] = body; ids[body.get_instance_id()] = key
		sources[key] = {"prototype":prototype,"transform":body.transform}
		if prototype.kind == "classic": sources[key].discovery_unit = "planes"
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

# Two coplanar floors separated by a wall and one stacked floor share the same
# classic record. Each source plane spans two faces and several v1 leaves.
func floor_prototype() -> Dictionary:
	var points := PackedVector3Array()
	for floor_origin: Vector3 in [Vector3.ZERO,Vector3(0,0,-5.25),Vector3(0,5,0)]:
		for corner: Vector3 in [Vector3(-3,0,2),Vector3(-3,0,-3),Vector3(3,0,-3),
				Vector3(-3,0,2),Vector3(3,0,-3),Vector3(3,0,2)]:
			points.append(floor_origin+corner)
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
	var uv := PackedVector2Array(); uv.resize(points.size())
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var shape := ConcavePolygonShape3D.new(); shape.backface_collision = true; shape.set_faces(points)
	return {"shape":shape,"points":points,"kind":"classic","mesh":mesh,
		"triangle_planes":PackedInt32Array([0,0,1,1,2,2]),"climb_mesh":preload("res://scripts/loc/climb_mesh.gd").new(points)}

func plane_checks() -> void:
	var assembly := Assembly.new(); root.add_child(assembly)
	var floors := floor_prototype()
	assembly.add_prototype("placed/floors",floors,Vector3.ZERO)
	assembly.add_prototype("copy/floors",floors,Vector3(0,9,0))
	assembly.add_source("placed/wall",Vector3(12,3,0.15),Vector3(0,1.5,-3.125))
	assembly.add_source("placed/ceiling",Vector3(14,0.2,20),Vector3(0,3.1,-4))
	await physics_frame; await physics_frame
	var core := Core.new(); core.placement.assembly = assembly
	var view := View.new()
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json")).entries[0].value
	check("stock selects classic pieces",stock.get("discovery") == "classic-pieces")
	var saved := {}
	for triangles: bool in [true,false]:
		var owner := Owner.new(core); owner._scope = "unit-scope"; owner._content = 1
		owner.bind_view(view); owner._ticket = {"id":"unit-ticket"}; owner._policy = stock.duplicate(true)
		if triangles:
			owner._policy.discovery = "triangles"
			owner.memory.visit("unit-player",core.world.context,stock.retention)
		else:
			owner.memory.state = saved.duplicate(true)
		var ready: Dictionary = owner.prepare_index(owner._ticket)
		check("shared classic floor index prepares",ready.ok)
		if not ready.ok: break
		var faces: Array = owner._index.faces["placed/floors"]
		var near_floor: Array = faces[0]+faces[1]
		var rear_floor: Array = faces[2]+faces[3]
		var upper_floor: Array = faces[4]+faces[5]
		var known: Dictionary = owner.memory.current().discovery
		if not triangles:
			var projected: Dictionary = owner.projection("unit-scope")
			check("reindexing and opening preserve partial v1 knowledge",projected.ok and projected.entries.size() == known.size() and owner.memory.state == saved)
			check("private piece membership stays out of UI and picking",projected.entries.all(func(row): return not row.has("piece") and not row.has("members")))
			owner._policy.scan.range_m = 2.0
			sweep(owner,view.value)
			check("a short mod range cannot earn a surface beyond its bounds",not known.has_all(near_floor))
			owner._policy.scan.range_m = stock.scan.range_m
		sweep(owner,view.value)
		if triangles:
			check("triangle opt-out earns a partial visible floor",has_source(owner,"placed/floors") and not known.has_all(near_floor))
			saved = owner.memory.state.duplicate(true)
			check("partial discovery validates as native v1",owner.memory.validate(saved).ok)
		else:
			check("fresh sight earns and highlights the entire visible source plane",near_floor.size() > 2 and known.has_all(near_floor) and owner.memory.current().highlights.has_all(near_floor))
			check("a wall and ceiling hide other planes in the same record",(rear_floor+upper_floor).all(func(id): return not known.has(id)))
			check("a shared prototype grants nothing to another placement",not has_source(owner,"copy/floors"))
			assembly.bodies["placed/wall"].collision_layer = 0; assembly.revision += 1
			await physics_frame; await physics_frame
			sweep(owner,view.value)
			check("new sight earns the rear plane while the stacked floor stays hidden",known.has_all(rear_floor) and upper_floor.all(func(id): return not known.has(id)))
		owner.retire("unit-scope")
	assembly.free()

func distant_floor_checks() -> void:
	# A 10 cm parallel offset hits the very same floor almost a metre
	# earlier at this grazing angle. All three rays must still reach it.
	var assembly := Assembly.new(); root.add_child(assembly)
	assembly.add_prototype("placed/distant",floor_prototype(),Vector3(0,0,-15))
	await physics_frame; await physics_frame
	var core := Core.new(); core.placement.assembly = assembly
	var view := View.new()
	var owner := Owner.new(core); owner._scope = "unit-scope"; owner._content = 1
	owner.bind_view(view); owner._ticket = {"id":"unit-ticket"}
	owner._policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json")).entries[0].value
	owner.memory.visit("unit-player",core.world.context,owner._policy.retention)
	var ready: Dictionary = owner.prepare_index(owner._ticket)
	check("distant floor index ready",ready.ok)
	if ready.ok:
		var hit := {"found":true,"record":"floor","normal":Vector3.UP,"position":Vector3(0,0,-15)}
		var witness := hit.duplicate()
		witness.position = Vector3(0,0.5,-14)
		check("another level of the same model cannot protect a grazing hit",not owner._same_scan_surface(witness,hit))
		witness.position = Vector3(0,0,-14)
		witness.record = "obstruction"
		check("another model cannot protect a grazing hit",not owner._same_scan_surface(witness,hit))
		sweep(owner,view.value)
		check("grazing view discovers the visible distant floor",has_source(owner,"placed/distant"))
	owner.retire("unit-scope")
	assembly.free()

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
		var interrupt := Semaphore.new()
		var started := thread.start(candidate.build.bind(Index.capture(assembly.automap_sources(owner._ticket)),interrupt))
		check("candidate starts",started == OK)
		if started != OK: continue
		pending._fresh = {"thread":thread,"interrupt":interrupt,"candidate":candidate,"operation":operation,"scope":"unit-scope"}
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
	var saved: Dictionary = owner.memory.state.duplicate(true)
	var original: Dictionary = core.world.context
	core.world.context = {"site":"unit-site","layout":"other-layout","interior":"left","visit":"unit-visit"}
	owner.memory.visit("unit-player",core.world.context,owner._policy.retention)
	check("second layout with identical local IDs begins undisclosed",owner.memory.current().discovery.is_empty())
	sweep(owner,view)
	check("controlled interior uses closed-map scan and occlusion",has_source(owner,"placed/near-floor") and not has_source(owner,"placed/hidden-floor") and not has_source(owner,"placed/upper-floor"))
	core.world.context = original
	owner.memory.visit("unit-player",original,owner._policy.retention)
	check("first layout has its own remembered geometry",owner.memory.current().discovery == saved.maps[Memory.address(original)].discovery and owner.memory.current().highlights.is_empty())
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
	hit.merge(owner.selection_context(),true)
	var original_text := "  Épée\n東  "
	var saved_note: Dictionary = owner.edit_note("unit-scope",hit,original_text)
	check("commit exact whitespace and Unicode",saved_note.ok and owner.notes_archive("unit-scope",hit.visit).notes == [original_text])
	check("repeated create rejected",not owner.edit_note("unit-scope",hit,original_text).ok)
	hit.merge(owner.selection_context(),true)
	hit.note = saved_note.id
	hit.text = original_text
	for changed in [{"character":"foreign"},{"address":"other"},{"compatibility":"1".repeat(64)},{"text":"newer"},{"anchor":segment.points[1]},{"anchor":Vector3.INF}]:
		var forged: Dictionary = hit.merged(changed,true)
		check("edit and delete reject "+str(changed.keys()),not owner.edit_note("unit-scope",forged,"modified",hit.note).ok and not owner.remove_note("unit-scope",hit.note,hit.visit,forged).ok)
	var old_pose: Vector3 = owner.projection("unit-scope").notes[0].position
	var support: StaticBody3D = assembly.bodies[segment.source]
	support.position += Vector3.UP
	check("compatible motion carries pin",owner.projection("unit-scope").notes[0].position.is_equal_approx(old_pose+Vector3.UP))
	support.position -= Vector3.UP
	var note: Dictionary = owner.memory.current().notes[hit.note]
	note.compatibility = "1".repeat(64)
	check("incompatible pins absent, archive only text",owner.projection("unit-scope").notes.is_empty() and owner.notes_archive("unit-scope",hit.visit).notes==[original_text])
	note.compatibility = segment.compatibility
	note.anchor = [100,100,100]
	check("unresolved anchor outside segment stays hidden",owner.projection("unit-scope").notes.is_empty())
	note.anchor = Owner.C.vector(hit.anchor)
	check("valid deletion, no repeated processing",owner.remove_note("unit-scope",hit.note,hit.visit,hit).ok and not owner.remove_note("unit-scope",hit.note,hit.visit,hit).ok)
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
	check("discovery is useful knowledge rather than a scan receipt",owner.memory.current().discovery.size() > before.maps[Memory.address(before.active)].discovery.size())
	_route_projection(owner,assembly)
	owner.retire("unit-scope"); check("retirement releases source index and knowledge scope",owner._index == null and owner.memory.state.maps.is_empty())
	assembly.free()
	await plane_checks()
	await distant_floor_checks()
	await marker_depth()
	var ok: bool = checks.all(func(c): return c.ok)
	print(JSON.stringify({"ok":ok,"count":checks.size(),"checks":checks}))
	quit(0 if ok else 1)

func _support(owner: RefCounted, assembly: Assembly, key: String) -> Dictionary:
	for id: String in owner.memory.current().discovery:
		var segment: Dictionary = owner._index.segments[id]
		if segment.source != key: continue
		var p: PackedVector3Array = segment.points
		var point: Vector3 = assembly.bodies[key].to_global((p[0]+p[1]+p[2])/3)+Vector3.UP
		if not owner._supports(point,segment,assembly.bodies[key].global_transform): continue
		return {"segment":id,"compatibility":segment.compatibility,"anchor":Owner.C.vector(point)}
	return {}

func _route_projection(owner: RefCounted, assembly: Assembly) -> void:
	var source := _support(owner,assembly,"placed/near-floor")
	var target := _support(owner,assembly,"placed/hidden-floor")
	check("two independent actual support leaves after opening",not source.is_empty() and not target.is_empty())
	if source.is_empty() or target.is_empty(): return
	var fact := {"authored_route":"test-gate","route_compatibility":"d".repeat(64),"status":"committed",
		"visit":owner.memory.state.active.visit,"source":source,"destination":target}
	assembly.route_bindings["test-gate"] = fact.route_compatibility
	assembly.route_frames["test-gate"] = Basis.IDENTITY
	check("support test binding",owner.memory.learned_route(fact).ok)
	var row: Dictionary = owner.memory.current()
	var previous: Dictionary = owner.projection("unit-scope")
	check("both supports project together",previous.routes.size()==1)
	row.discovery.erase(target.segment)
	var partial: Dictionary = owner.projection("unit-scope")
	check("single hidden end leaves no marker metadata",partial.routes.is_empty() and partial.entries.all(func(e): return e.id!=target.segment))
	row.discovery[target.segment] = target.compatibility
	assembly.bodies["placed/hidden-floor"].position += Vector3.RIGHT*10
	check("moved support suppresses both markers",owner.projection("unit-scope").routes.is_empty())
	assembly.bodies["placed/hidden-floor"].position -= Vector3.RIGHT*10
	check("compatible return restores visibility",owner.projection("unit-scope").routes.size()==1)
	assembly.route_bindings["test-gate"] = "e".repeat(64)
	check("changed effective program suppresses pair",owner.projection("unit-scope").routes.is_empty())

# Controlled depth and seam probe using the stock camera, marker meshes
# and picker. Real controls and ordinary disclosure run separately.
func marker_depth() -> void:
	var v := preload("res://scripts/ui/automap_view.gd").new()
	var vp := SubViewport.new()
	vp.size = Vector2i(954,608)
	vp.own_world_3d = true
	root.add_child(vp)
	v._viewport = vp
	v.camera = Camera3D.new()
	vp.add_child(v.camera)
	v._map = TextureRect.new()
	v._map.size = Vector2(318,169)
	v._markers = preload("res://scripts/ui/automap_markers.gd").new()
	v._beacons = preload("res://scripts/ui/automap_beacons.gd").new()
	vp.add_child(v._markers)
	vp.add_child(v._beacons)
	var colors := {"note":"ff8c00","teleporter_in":"8366ff","teleporter_out":"5b47b3","connection":"6e57d9"}
	var triangle := PackedVector3Array([Vector3(-5,0,-5),Vector3(5,0,-5),Vector3(0,0,5)])
	for i in 2:
		v._entries[str(i)] = {"points":triangle,"transform":Transform3D(Basis.IDENTITY,Vector3.UP*i*3),"compatibility":"test"}
	var model := {"routes":[],"notes":[]}
	for key in ["b","a"]:
		model.notes.append({"segment":"0","id":key,"anchor":[0,0,0],"compatibility":"test","position":Vector3.ZERO,"text":key})
	v._markers.sync(model,v._entries,colors,4)
	for top in [false,true]:
		v.camera.position = Vector3(0,150,0) if top else Vector3(1,12,3)
		v.camera.near = 100 if top else 0.3
		v.camera.fov = 15 if top else 45
		v.camera.look_at(Vector3.ZERO,Vector3.FORWARD if top else Vector3.UP)
		await process_frame
		var pixel: Vector2 = v.screen_point(Vector3.UP*0.7)
		v.slice_y = 4
		v._markers.clip(v.slice_y)
		check("upper surface occludes both pins "+str(top),v.pick(pixel).get("segment")=="1" and v._target(pixel,true).is_empty())
		v.slice_y = 1
		v._markers.clip(v.slice_y)
		check("deterministic coincident diamonds "+str(top),v.pick(pixel).get("note")=="a" and v._target(pixel,true).get("note")=="a")
		v.slice_y = -1
		v._markers.clip(v.slice_y)
		check("clipped pin cannot steal hit "+str(top),v.pick(pixel).is_empty())
	v._map.free()
	vp.free()
	v.free()

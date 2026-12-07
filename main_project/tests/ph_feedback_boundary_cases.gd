extends SceneTree
## Focused current-state query and same-frame physical occupancy boundaries.
const Placement = preload("res://scripts/move/actor_placement.gd")
const Collections = preload("res://scripts/item/collections.gd")
var checks := 0
var failures := []
class Authority extends RefCounted:
	var _scope := "course"
class Motor extends RefCounted:
	var _shape: CollisionShape3D
class Locations extends Node3D:
	var ticket := {}
	var reads := 0
	func placement_space(request: Dictionary) -> PhysicsDirectSpaceState3D:
		reads += 1
		return get_world_3d().direct_space_state if request == ticket else null
class CustomContacts extends "res://scripts/combat/player_contact_world.gd":
	var seen := {}
	func contact_roster(request: Dictionary) -> Dictionary:
		seen = request.duplicate(true)
		return {"ok":true,"actors":["custom-components"]}
class VisualNPCs extends RefCounted:
	var binding := {"ok":true,"actor":"enemy","profile":"test"}
	func visual_roster(_scope: String) -> Dictionary: return {}
	func visual_actor(_scope: String, _actor: String) -> Dictionary: return binding.duplicate(true)
class Remains extends RefCounted:
	var ready := false
	func current(_scope: String, _actor: String) -> bool: return ready
class VisualCore extends RefCounted:
	var enemies := VisualNPCs.new()
	var corpses := Remains.new()
	func snapshot() -> Dictionary: return {"ready":true,"session":"course"}
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var core := preload("res://scripts/session/session_lifecycle.gd").new()
	var notices := []
	core.diagnostic.connect(func(reason: String): notices.append(reason))
	core._operation = {"intent":{"id":"entry","mode":"new"},"generation":1,"scope":"course"}
	core._state.phase = "baseline"
	var ticket: Dictionary = core.ticket()
	for i in 20: check("ordinary out-of-phase boundary query denies",false,core.preferences_boundary_current(ticket))
	check("ordinary queries do not emit stale-completion warnings",[],notices)
	core._state.phase = "initializing"
	check("exact current initialization boundary permits",true,core.preferences_boundary_current(ticket))
	check("wrong generation query denies",false,core.preferences_boundary_current(ticket.merged({"generation":2},true)))
	check("wrong generation query is still side-effect free",[],notices)
	check("actual stale baseline completion rejects",false,core.complete_baseline(ticket,{"ok":true,"services":[]}))
	check("actual stale completion still diagnoses",1,notices.size())
	core._operation.clear()
	core.actors.dispose(); core.items.dispose(); core.randomness.dispose()
	for event: Signal in [core.retiring,core.gates.changed]:
		for connection: Dictionary in event.get_connections(): event.disconnect(connection.callable)
	core.provider = null; core.formulas = null; core = null

	var authority := Authority.new(); var collections := Collections.new(authority)
	var container := {"category":"container","number":"1"}
	collections._containers["container:1"] = {"id":container,"owner":"source","context":"source","revision":1}
	collections._ordered["container:1"] = []
	check("summary reports current empty collection",0,collections.contents_summary("course",container).count)
	collections._ordered["container:1"] = ["item:1","stack:2"]
	collections._containers["container:1"].revision = 2
	var summary: Dictionary = collections.contents_summary("course",container)
	check("summary reports identities rather than quantities",2,summary.count)
	check("summary carries actual custody and revision",["source","source",2],[summary.owner,summary.context,summary.revision])
	summary.count = 99
	check("summary is detached",2,collections.contents_summary("course",container).count)
	check("summary rejects another session",false,collections.contents_summary("other",container).ok)
	check("summary rejects missing collection",false,collections.contents_summary("course",{"category":"container","number":"2"}).ok)
	check("summary creates no processing records",[{},0],[collections._receipts,collections._serial])

	var scene := Node3D.new(); root.add_child(scene)
	var owner := Placement.new(); scene.add_child(owner)
	var locations := Locations.new(); locations.ticket = ticket; scene.add_child(locations); owner.assembly = locations
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new()
	shape.height = 1.8; shape.radius = 0.32; collider.shape = shape; body.add_child(collider); scene.add_child(body)
	body.global_position = Vector3(3,1,0)
	var motor := Motor.new(); motor._shape = collider
	owner._bodies.enemy = {"session":"course","layout_ticket":ticket,"node":body,"motor":motor}
	await physics_frame; await physics_frame
	var query := PhysicsShapeQueryParameters3D.new(); query.shape = shape; query.transform.origin = Vector3(0,1,0)
	body.global_position = Vector3(0,1,0)
	check("engine query snapshot can lag a same-frame pose",0,scene.get_world_3d().direct_space_state.intersect_shape(query).size())
	check("MOVE registry rejects that newly occupied endpoint",false,owner.ground_route_clear("course",ticket,Vector3(-1,1,0),Vector3(0,1,0),1.84,0.3,0.001))
	check("MOVE registry prevents crossing a current capsule",false,owner.ground_route_clear("course",ticket,Vector3(-2,1,0),Vector3(2,1,0),1.84,0.3,0.001))
	check("MOVE registry allows a clear parallel route",true,owner.ground_route_clear("course",ticket,Vector3(-2,1,1),Vector3(2,1,1),1.84,0.3,0.001))
	check("caps are rounded rather than infinite cylinders",false,Placement.capsule_route_overlaps(Vector3(0.6,2.79,0),Vector3(0.6,2.79,0),1.8,0.3,Vector3(0,1,0),1.8,0.3,0))
	check("vertical capped contact still blocks",true,Placement.capsule_route_overlaps(Vector3(0,2.79,0),Vector3(0,2.79,0),1.8,0.3,Vector3(0,1,0),1.8,0.3,0))
	check("another session body does not block",true,owner.ground_route_clear("other",ticket,Vector3(-1,1,0),Vector3(0,1,0),1.84,0.3,0.001))
	var point: Dictionary = owner.sensory_pose("course","enemy",ticket)
	locations.reads = 0
	var batch: Dictionary = owner.sensory_poses("course",{"enemy":ticket,"missing":ticket})
	check("batch preserves complete current point pose",point,batch.enemy)
	check("batch shares one current LOC space",1,locations.reads)
	check("batch retains per-actor rejection",false,batch.missing.ok)
	batch.enemy.position = Vector3.ONE*99
	check("batch projection cannot mutate physical pose",Vector3(0,1,0),owner.sensory_pose("course","enemy",ticket).position)
	body.global_position = Vector3(3,1,0)
	check("next batch reads a newly committed pose",Vector3(3,1,0),owner.sensory_poses("course",{"enemy":ticket}).enemy.position)
	check("contact bounds exclude an actual distant capsule",[],owner.contact_candidates("course",ticket,["enemy"],Vector3(0,1,0),1).actors)
	check("contact bounds honor a larger effective reach",["enemy"],owner.contact_candidates("course",ticket,["enemy"],Vector3(0,1,0),4).actors)
	check("contact bounds keep enclosing-sphere edge conservatively",["enemy"],owner.contact_candidates("course",ticket,["enemy"],Vector3(0,1,0),3-float(shape.height)*0.5).actors)
	check("contact bounds reject a stale actor",false,owner.contact_candidates("course",ticket,["missing"],Vector3(0,1,0),4).ok)
	check("contact bounds reject a stale geometry ticket",false,owner.contact_candidates("course",{},["enemy"],Vector3(0,1,0),4).ok)
	check("contact bounds reject nonfinite input",false,owner.contact_candidates("course",ticket,["enemy"],Vector3(0,1,0),INF).ok)
	check("batch rejects a stale geometry ticket",false,owner.sensory_poses("course",{"enemy":{}}).enemy.ok)
	var custom := CustomContacts.new(authority,authority,owner,locations)
	check("custom component provider keeps its own roster",["custom-components"],custom.contact_candidates({"session":"course","context":{"serial":1},"origin":Vector3.ZERO,"reach":2}).actors)
	check("legacy roster receives its original request shape",["session","context"],custom.seen.keys())
	body.global_position = Vector3(0,1,0)
	body.collision_layer = 0
	check("retired living collision does not block",true,owner.ground_route_clear("course",ticket,Vector3(-1,1,0),Vector3(0,1,0),1.84,0.3,0.001))
	owner._bodies.clear(); scene.free()
	var visual_core := VisualCore.new()
	var visuals := preload("res://scripts/av/enemy_visuals.gd").new()
	visuals.core = visual_core; visuals._scope = "course"
	var pending := Node3D.new(); visuals.add_child(pending)
	visuals.instances.enemy = {"binding":visual_core.enemies.binding.duplicate(true),"root":pending}
	visuals.synchronize()
	check("pending corpse retains existing defeated presentation",true,visuals.instances.has("enemy") and is_instance_valid(pending))
	visual_core.corpses.ready = true; visuals.synchronize()
	check("ready corpse retires existing defeated presentation",false,visuals.instances.has("enemy"))
	visuals.free()
	print(JSON.stringify({"suite":"ph-feedback-boundaries","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

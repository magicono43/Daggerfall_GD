extends "res://tests/ground_course.gd"
## This controlled contact course has no LOC mechanism provider.
func mechanism_owner(_ticket := {}) -> Node: return null
func _hit_record(body: Object, _shape: int) -> String:
	return surfaces.get(body.get_instance_id(),{}).get("id","course obstacle")
func layout_offset(_ticket: Dictionary) -> Vector3: return Vector3.ZERO
## Controlled LOC/NPC observations, measured native Jolt colliders. Real MOVE
## placement and resolved view, CORE/DATA/TIME/ITEM lifecycle remain in use.
var actors := {}
var surfaces := {}
var reverse_roster := false
var overflow := false
var generation := 1
var query_count := 0
var actor_queries := 0
var content_root: Node3D
func readiness(ticket: Dictionary) -> Dictionary: return {"ok":collision_ready and ticket == candidate.get("ticket"),"activated":ticket == candidate.get("ticket"),"collision_ready":collision_ready and ticket == candidate.get("ticket")}
func binding(_ticket: Dictionary, placement: String, record: String) -> Dictionary: return {"ok":placement == "course" and record == "@ground"}
func actor_environment(_ticket: Dictionary) -> Dictionary: return {"ok":true,"water":"dry","bounds":AABB(Vector3(-40,-1,-40),Vector3(80,20,80)),"provenance":{"source":"controlled contact course"}}
func attack_surface(_ticket: Dictionary, hit: Dictionary) -> Dictionary: return classify(hit)
func sensory_path(ticket: Dictionary, start: Vector3, end: Vector3, excluded: Array[RID], acoustic: bool, opportunity := true) -> Dictionary:
	if ticket != candidate.get("ticket") or not collision_ready or not start.is_finite() or not end.is_finite(): return {"ok":false,"kind":"geometry_unavailable"}
	var space := placement_space(ticket)
	if space == null: return {"ok":false,"kind":"geometry_unavailable"}
	if not opportunity: return {"ok":true,"clear":false,"source":"controlled-LOC-no-sensory-opportunity","acoustic":acoustic}
	var query := PhysicsRayQueryParameters3D.create(start,end,0xffffffff,excluded)
	return {"ok":true,"clear":space.intersect_ray(query).is_empty(),"source":"controlled-LOC-native-physics-ray","acoustic":acoustic}
func reset() -> void:
	if is_instance_valid(content_root): content_root.free()
	for child in get_children():
		if child is Label3D: child.free()
	actors.clear(); surfaces.clear(); reverse_roster = false; overflow = false
	content_root = Node3D.new(); add_child(content_root)
func add_target(id: String, at: Vector3, radius := 0.3, height := 1.8, category := "enemy", component := "body") -> StaticBody3D:
	var body := StaticBody3D.new(); var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new(); shape.radius = radius; shape.height = height
	collision.shape = shape; body.add_child(collision); content_root.add_child(body); body.position = at
	var mesh := MeshInstance3D.new(); var visual := CapsuleMesh.new(); visual.radius = radius; visual.height = height; mesh.mesh = visual
	var material := StandardMaterial3D.new(); material.albedo_color = Color.CORAL if category == "enemy" else Color.MEDIUM_SEA_GREEN
	mesh.material_override = material; body.add_child(mesh)
	if not actors.has(id): actors[id] = {"living":true,"eligible":true,"category":category,"bodies":[]}
	actors[id].bodies.append({"id":component,"body":body,"shape":shape})
	surfaces[body.get_instance_id()] = {"id":id,"kind":"actor","targetable":true}
	return body
func add_surface(id: String, at: Vector3, size: Vector3, kind := "solid", state := "closed", targetable := true) -> StaticBody3D:
	var body := box(at,size,Color.SLATE_GRAY if kind == "solid" else Color.GOLDENROD)
	remove_child(body); content_root.add_child(body)
	surfaces[body.get_instance_id()] = {"id":id,"kind":kind,"state":state,"targetable":targetable}
	if kind == "door" and state in ["open","moving"]:
		for child in body.get_children():
			if child is MeshInstance3D:
				var material: StandardMaterial3D = child.material_override
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.albedo_color.a = 0.15 if state == "open" else 0.3
	return body
func primitive_target(id: String, at: Vector3, shape: Shape3D) -> void:
	var body := add_target(id,at)
	actors[id].bodies[0].shape = shape
	for child in body.get_children():
		if child is CollisionShape3D: child.shape = shape
		if child is MeshInstance3D:
			if shape is SphereShape3D:
				var visual := SphereMesh.new(); visual.radius = shape.radius; visual.height = shape.radius*2
				child.mesh = visual
			elif shape is BoxShape3D:
				var visual := BoxMesh.new(); visual.size = shape.size; child.mesh = visual
func classify(hit: Dictionary) -> Dictionary:
	query_count += 1
	var c: Dictionary = surfaces.get(hit.collider.get_instance_id(),{})
	# Only the measured floor is outside the explicit controlled content registry.
	return {"ok":true,"id":"course-floor","kind":"solid","targetable":false} if c.is_empty() else c.merged({"ok":true},true)

class World:
	extends "res://scripts/combat/player_contact_world.gd"
	var scene: Node3D
	func contact_capture(r: Dictionary) -> Dictionary:
		var value := super.contact_capture(r)
		if value.ok: value.context.generation = scene.generation
		return value
	func contact_context(r: Dictionary) -> Dictionary:
		if r.context.get("generation") != scene.generation: return failure()
		return super.contact_context(r)
	func contact_roster(r: Dictionary) -> Dictionary:
		if not contact_context(r).ok: return failure()
		if scene.overflow:
			var list: Array = []; list.resize(65537); list.fill("technical-overflow")
			return {"ok":true,"actors":list}
		var ids: Array = scene.actors.keys(); ids.sort()
		if scene.reverse_roster: ids.reverse()
		ids.append_array(ids) # Intentional duplicate owner enumeration.
		return {"ok":true,"actors":ids}
	func contact_actor(r: Dictionary) -> Dictionary:
		scene.actor_queries += 1
		if core.snapshot().session != r.session: return failure()
		if not scene.actors.has(r.actor): return {"ok":true,"actor":r.actor,"exists":false}
		var a: Dictionary = scene.actors[r.actor]; var components: Array = []
		if not a.living or not a.eligible: return {"ok":true,"actor":r.actor,"exists":true,"living":a.living,"eligible":a.eligible,"category":a.category,"components":[]}
		for c: Dictionary in a.bodies:
			if is_instance_valid(c.body): components.append({"id":c.id,"shape":c.shape,"transform":c.body.global_transform,"rid":c.body.get_rid()})
		if components.is_empty(): return {"ok":true,"actor":r.actor,"exists":false}
		return {"ok":true,"actor":r.actor,"exists":true,"living":a.living,"eligible":a.eligible,"category":a.category,"components":components}
	func contact_classify(r: Dictionary) -> Dictionary:
		if not contact_context(r).ok: return failure()
		return scene.classify(r.hit)

## Explicit controlled static support provider; real LOC is separately exercised.
func corpse_support(ticket: Dictionary, contact: Dictionary) -> Dictionary:
	var body: Object = instance_from_id(int(contact.get("collider_id",0)))
	if not body is StaticBody3D or not is_ancestor_of(body) or ticket != candidate.ticket: return {"ok":false,"kind":"corpse_foreign_support"}
	return {"ok":true,"record":{"controlled":"contact-course-ground"},"policy":"controlled-static-support-v1"}

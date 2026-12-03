extends Node3D
## MOVE-only query Areas: never movement/projectile bodies or AV dependencies.
var _core: WeakRef
var instances := {}
var _mechanisms: WeakRef
func bind(core: RefCounted) -> void:
	_core = weakref(core); core.retiring.connect(retire_scope)
func _physics_process(_delta: float) -> void: synchronize()
func synchronize() -> void:
	if _core == null or _core.get_ref() == null: return
	var core: RefCounted = _core.get_ref()
	if is_instance_valid(core.placement):
		var owner: Node = core.placement.assembly.mechanism_owner()
		if owner != null and owner.live() and (_mechanisms == null or _mechanisms.get_ref() != owner):
			var registered := true
			for key: String in owner.registration_keys(): registered = core.interactions.register_mechanism(owner,key) and registered
			if registered: _mechanisms = weakref(owner)
	var seen := {}
	for s: Dictionary in core.corpses.presentation_roster(core.snapshot().session):
		if s.placement.is_empty() or not core.enemies.placement.assembly.readiness(s.source.layout_ticket).get("activated",false): continue
		seen[s.corpse] = true
		if instances.has(s.corpse): continue
		var area := Area3D.new(); area.collision_layer = core.interactions.TARGET_LAYER; area.collision_mask = 0
		area.monitoring = false; area.monitorable = false
		var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
		var radius: float = s.policy.get("target_radius",s.policy.radius)
		box.size = Vector3(radius*2,maxf(float(s.policy.height),0.08),radius*2)
		shape.shape = box; area.add_child(shape); add_child(area)
		area.global_position = Vector3(s.placement.position[0],s.placement.position[1]+box.size.y/2,s.placement.position[2])
		if core.interactions.register_corpse(area,s): instances[s.corpse] = area
		else: area.free()
	for id in instances.keys():
		if seen.has(id): continue
		core.interactions.unregister(instances[id]); instances[id].queue_free(); instances.erase(id)
func retire_scope(_scope: String) -> void:
	_mechanisms = null
	for area: Area3D in instances.values(): area.queue_free()
	instances.clear()

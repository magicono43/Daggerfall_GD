extends Node3D
## MOVE query Areas, with read-only authored pile visuals as child nodes.
## These targets are never movement or projectile collision bodies.
var _core: WeakRef
var instances := {}
var _mechanisms: WeakRef
func bind(core: RefCounted) -> void:
	_core = weakref(core); core.retiring.connect(retire_scope)
	core.corpses.repositioned.connect(_reposition)

func _reposition(actor: String, corpse: String, point: Vector3) -> void:
	if not instances.has(corpse): return
	var area: Area3D = instances[corpse]
	_core.get_ref().interactions.move_corpse(area,actor,corpse,point)

func _physics_process(_delta: float) -> void: synchronize()
func _activated(assembly: Node, ticket: Dictionary) -> bool:
	return assembly.activation_current(ticket) if assembly.has_method("activation_current") else assembly.readiness(ticket).get("activated",false)
func synchronize() -> void:
	if _core == null or _core.get_ref() == null: return
	var core: RefCounted = _core.get_ref()
	# Provisional collision is present for construction. It cannot own a
	# target until the visit has been admitted in full.
	if core.world.crossing.phase() == "constructing": return
	if is_instance_valid(core.placement):
		var owner: Node = core.placement.assembly.mechanism_owner()
		if owner != null and owner.live() and (_mechanisms == null or _mechanisms.get_ref() != owner):
			var registered := true
			for key: String in owner.registration_keys(): registered = core.interactions.register_mechanism(owner,key) and registered
			if registered: _mechanisms = weakref(owner)
	var seen := {}
	for pile_owner: RefCounted in [core.world.piles,core.world.treasure]:
		if pile_owner == core.world.treasure and core.world.outdoors(): continue
		var eligible: Dictionary = pile_owner.resident() if pile_owner == core.world.piles else pile_owner.records
		for r: Dictionary in eligible.values():
			if r.get("status","assigned") != "assigned": continue
			if pile_owner == core.world.treasure and not core.world.treasure.visible(r.id): continue
			var ticket: Dictionary = core.world.native_layout_ticket(r.layout)
			if ticket.is_empty() or not _activated(core.placement.assembly,ticket): continue
			seen[r.id] = true
			if instances.has(r.id): continue
			var display: Dictionary = core.placement.assembly.presentation.definition(pile_owner.appearance(r),"billboard")
			if not display.ok: push_error("Required pile presentation unavailable"); continue
			var height: float = maxf(0.16,display.value.size[1]); var width: float = maxf(0.4,display.value.size[0])
			var area := Area3D.new(); area.collision_layer = core.interactions.TARGET_LAYER; area.collision_mask = 0
			area.monitoring = false; area.monitorable = false
			var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(width,height,width)
			collision.shape = box; area.add_child(collision); add_child(area)
			area.global_position = core.world.spatial.translation+Vector3(r.placement[0],r.placement[1]-0.04+height*0.5,r.placement[2])
			var target := {"session":core.snapshot().session,"id":r.id,"category":"ordinary","container":r.container.duplicate(true),"ticket":ticket,"position":r.placement.duplicate(),"context":r.id,"policy":"ordinary"}
			if core.interactions.register_container(core.world,area,target).ok:
				instances[r.id] = area
				var visuals := preload("res://scripts/av/world_billboards.gd").new()
				visuals.resources = core.placement.assembly.presentation; visuals.gates = core.gates
				visuals.begin(core.snapshot().session)
				var prepared: Dictionary = visuals.prepare([{"id":r.id,"profile":pile_owner.appearance(r),"anchor":Vector3.ZERO}],visuals.token())
				var committed: Dictionary = visuals.commit(prepared.token,true) if prepared.ok else prepared
				if committed.ok:
					visuals.position.y = -height*0.5; area.add_child(visuals)
				else:
					push_error("Required dropped-loot billboard unavailable: "+str(committed)); visuals.free()
			else: area.free()
	for s: Dictionary in core.corpses.presentation_roster(core.snapshot().session):
		if s.placement.is_empty() or not _activated(core.enemies.placement.assembly,s.source.layout_ticket): continue
		seen[s.corpse] = true
		if instances.has(s.corpse): continue
		var area := Area3D.new(); area.collision_layer = core.interactions.TARGET_LAYER; area.collision_mask = 0
		area.monitoring = false; area.monitorable = false
		var shape := CollisionShape3D.new()
		var radius: float = s.policy.get("target_radius",s.policy.radius)
		# Query geometry is independent of both MOVE's support sweep and AV
		# availability. Old box policies keep their original footprint.
		var height: float = maxf(float(s.policy.height),0.08)
		var centre := height*0.5
		if s.policy.has("target_center_height"):
			var sphere := SphereShape3D.new()
			sphere.radius = radius
			centre = s.policy.target_center_height
			shape.shape = sphere
		else:
			var box := BoxShape3D.new()
			box.size = Vector3(radius*2,height,radius*2)
			shape.shape = box
		area.add_child(shape); add_child(area)
		area.set_meta("centre_height",centre)
		area.global_position = core.world.spatial.translation+Vector3(s.placement.position[0],s.placement.position[1]+centre,s.placement.position[2])
		if core.interactions.register_corpse(area,s): instances[s.corpse] = area
		else: area.free()
	for id in instances.keys():
		if seen.has(id): continue
		remove_target(id)

## Retire this exact query area immediately, including between physics ticks.
func remove_target(id: String) -> void:
	if not instances.has(id): return
	var area: Area3D = instances[id]
	_core.get_ref().interactions.unregister(area)
	instances.erase(id)
	area.collision_layer = 0
	area.hide()
	area.queue_free()
func retire_scope(_scope: String) -> void:
	_mechanisms = null
	for area: Area3D in instances.values():
		if not is_instance_valid(area): continue
		if _core != null and _core.get_ref() != null: _core.get_ref().interactions.unregister(area)
		area.queue_free()
	instances.clear()
func _exit_tree() -> void: retire_scope("")

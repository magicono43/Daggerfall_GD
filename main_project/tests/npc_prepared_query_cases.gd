extends "res://tests/npc_direct_motion_cases.gd"
## Real MOVE admission/native queries; controlled CORE grants and LOC generation.
class Gates extends RefCounted:
	var enabled := true
	func simulation() -> bool: return enabled
class CurrentOwners extends Owners:
	var gates := Gates.new()
	var authorized := true
	func _init() -> void: movement = RefCounted.new()
	func snapshot() -> Dictionary: return {"session":"course"}
	func enemy_operation_current(scope: String, operation: String, actor: String) -> bool:
		return authorized and scope == "course" and operation == "resident" and actor == "enemy"
class CurrentGeometry extends "res://scripts/loc/dungeon_assembly.gd":
	var combined := true # Controlled A/B only, never a game preference.
	var views := 0
	var valid := true
	var active := true
	var extent := AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	func prepared_actor_queries() -> bool: return combined
	func _view(ticket: Dictionary) -> Dictionary:
		views += 1
		if not valid or ticket != {"request":{"content_ticket":1}}: return {}
		var view := {"actor_environment":{"water":"dry","bounds":{"minimum":[extent.position.x,extent.position.y,extent.position.z],"maximum":[extent.end.x,extent.end.y,extent.end.z]}}}
		if active: view.activation_session = "course"
		return view
class LegacyGeometry extends "res://scripts/loc/dungeon_assembly.gd":
	var called := false
	func actor_environment_facts(_ticket: Dictionary) -> Dictionary:
		called = true
		return {"ok":false}
class OldActorSpace extends CurrentGeometry:
	func actor_space(ticket: Dictionary) -> Dictionary:
		# An old provider's extra field is not the new prepared-read contract.
		return super.actor_space(ticket).merged({"environment":{"ok":false}},true)
class CustomPlayer extends "res://scripts/move/placement_authority.gd":
	var reads := 0
	func sensory_pose(scope: String, ticket: Dictionary) -> Dictionary:
		reads += 1
		return super.sensory_pose(scope,ticket)
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene)
	box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	var core := CurrentOwners.new(); core.player_actor = "player"
	var geometry := CurrentGeometry.new(); scene.add_child(geometry)
	var owner := preload("res://scripts/move/actor_placement.gd").new(); scene.add_child(owner); owner.bind(core,geometry)
	var ticket := {"request":{"content_ticket":1}}
	var body := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var shape := CapsuleShape3D.new(); shape.radius = 0.3; shape.height = 0.85
	collider.shape = shape; body.add_child(collider); scene.add_child(body)
	var motor := preload("res://scripts/move/actor_motor.gd").new(); scene.add_child(motor); motor.configure(body,collider,geometry,ticket)
	var state := {"node":body,"motor":motor,"body":{"radius":0.3,"height":0.85},"session":"course","layout_ticket":ticket,"sequence":0,"last":{},"request":{"session":"course","operation":"resident","actor":"enemy","layout_ticket":ticket,"content":1}}
	owner._bodies.enemy = state; reset(state)
	var player := preload("res://scripts/move/placement_authority.gd").new(); scene.add_child(player); core.placement = player
	var player_body := CharacterBody3D.new(); var player_shape := CollisionShape3D.new(); player_shape.shape = shape.duplicate(); player_body.add_child(player_shape); scene.add_child(player_body); player_body.position = Vector3(8,0.44,0)
	player._actor_scope = "course"; player._state = {"ticket":ticket}; player._actor = player_body; player._shape = player_shape; player.assembly = geometry
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	var request := {"session":"course","actor":"enemy","layout_ticket":ticket,"sequence":1,"from":body.position,"motion":Vector3.RIGHT*0.1,"forward":Vector3.RIGHT,"mode":"ground"}
	await physics_frame; await physics_frame
	geometry.combined = false; geometry.views = 0
	var ordinary := owner.try_advance_actor(core.movement,request,tuning,geometry.extent)
	check("ordinary admission/media/player resolve three views",3,geometry.views)
	reset(state); geometry.combined = true; geometry.views = 0
	var prepared := owner.try_advance_actor(core.movement,request,tuning,geometry.extent)
	check("prepared admission/media/player resolve one live view",1,geometry.views)
	check("complete movement plan/result remains exact",ordinary,prepared)
	check("combined query commits actual motion",true,prepared.ok and prepared.committed)
	geometry.views = 0
	check("exact retry remains exactly once",prepared,owner.try_advance_actor(core.movement,request,tuning,geometry.extent).merged({"checked":prepared.checked},true))
	check("retry validates the live LOC generation again",1,geometry.views)
	geometry.valid = false
	check("retired geometry rejects an otherwise exact retry","stale",owner.try_advance_actor(core.movement,request,tuning,geometry.extent).kind)
	geometry.valid = true; core.authorized = false
	check("retired NPC grant rejects an exact retry","stale",owner.try_advance_actor(core.movement,request,tuning,geometry.extent).kind)
	core.authorized = true; geometry.active = false
	check("unactivated LOC rejects","stale",owner.try_advance_actor(core.movement,request,tuning,geometry.extent).kind)
	geometry.active = true; core.gates.enabled = false
	check("current simulation gate still rejects","stale",owner.try_advance_actor(core.movement,request,tuning,geometry.extent).kind)
	core.gates.enabled = true; reset(state)
	geometry.extent = AABB(Vector3(-0.1,0,-0.1),Vector3(0.2,1,0.2))
	check("next request uses changed loaded bounds","outside_loaded_geometry",owner.try_advance_actor(core.movement,request,tuning,AABB(Vector3(-20,-2,-20),Vector3(40,8,40))).checked.kind)
	geometry.extent = AABB(Vector3(-20,-2,-20),Vector3(40,8,40))
	var custom := CustomPlayer.new(); scene.add_child(custom)
	custom._actor_scope = player._actor_scope; custom._state = player._state; custom._actor = player_body; custom._shape = player_shape; custom.assembly = geometry; core.placement = custom
	owner.try_advance_actor(core.movement,request,tuning,geometry.extent)
	check("inherited helper never bypasses custom player projection",1,custom.reads)
	var legacy := LegacyGeometry.new()
	check("old LOC subclass is not implicitly opted in",false,legacy.prepared_actor_queries())
	check("old LOC override still owns its query",false,legacy.actor_environment_facts(ticket).ok)
	check("old LOC override was dispatched",true,legacy.called)
	legacy.free(); core.placement = player
	var old_space := OldActorSpace.new(); old_space.combined = false; scene.add_child(old_space)
	owner.assembly = old_space; player.assembly = old_space; reset(state)
	check("legacy actor-space extra fields cannot replace environment authority",ordinary,owner.try_advance_actor(core.movement,request,tuning,old_space.extent))
	owner.assembly = geometry; player.assembly = geometry; old_space.free()
	var door := box(scene,Vector3(2.5,1,0),Vector3(0.2,2,2))
	geometry._live = scene
	check("ordinary LOC acoustic registration remains available",true,geometry.register_acoustic_door(ticket,door))
	await physics_frame; await physics_frame
	var skip: Array[RID] = []
	for occluded in [false,true]:
		var start := Vector3(0,1,0) if occluded else Vector3(-10,1,-10)
		var end := start+Vector3.RIGHT*5
		for visual_needed in [false,true]:
			for hearing_in_range in [false,true]:
				for sight_in_cone in [false,true]:
					var visual := geometry.sensory_path(ticket,start,end,skip,false,visual_needed)
					var acoustic := geometry.sensory_path(ticket,start,end,skip,true) if hearing_in_range and not (sight_in_cone and visual.clear) else {"ok":true,"clear":false}
					geometry.views = 0
					var channels := geometry.sensory_paths(ticket,start,end,skip,visual_needed,hearing_in_range,sight_in_cone)
					check("combined channels preserve actual rays "+str([occluded,visual_needed,hearing_in_range,sight_in_cone]),{"ok":true,"visual":visual,"acoustic":acoustic},channels)
					check("both channels share one live LOC validation",1,geometry.views)
	var channels := geometry.sensory_paths(ticket,Vector3(0,1,0),Vector3(5,1,0),skip,true,true,true)
	check("registered closed door blocks sight but passes hearing",[false,true],[channels.visual.clear,channels.acoustic.clear])
	geometry.valid = false
	check("next combined ray rejects stale geometry",false,geometry.sensory_paths(ticket,Vector3.ZERO,Vector3.RIGHT,skip,true,true,false).ok)
	geometry.valid = true
	check("out-of-bounds endpoints remain rejected",false,geometry.sensory_paths(ticket,Vector3(100000,0,0),Vector3.ZERO,skip,false,false,false).ok)
	door.free(); await physics_frame; await physics_frame
	var totals := {"ordinary":0,"prepared":0}; var equal := true
	# Interleaved ABBA batches, same real geometry/body/input, no other workload.
	for combined in [false,true,true,false,false,true,true,false]:
		geometry.combined = combined
		var started := Time.get_ticks_usec()
		for iteration in 250:
			reset(state)
			var result := owner.try_advance_actor(core.movement,request,tuning,geometry.extent)
			equal = equal and result == ordinary
		totals["prepared" if combined else "ordinary"] += Time.get_ticks_usec()-started
	check("all 2000 interleaved native movement results remain exact",true,equal)
	owner._bodies.clear(); scene.free(); core.placement = null
	print(JSON.stringify({"suite":"npc-prepared-queries","ok":failures.is_empty(),"checks":checks,"failures":failures,"microseconds":totals,"operations_per_path":1000}))
	quit(0 if failures.is_empty() else 1)

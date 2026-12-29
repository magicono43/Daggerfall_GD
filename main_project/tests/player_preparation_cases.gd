extends "res://tests/npc_direct_motion_cases.gd"
## Production player queries and movement; controlled read-only LOC/CORE grants.
class Gates extends RefCounted:
	func simulation() -> bool: return true
class GroundOwner extends RefCounted:
	var mechanisms: Dictionary
class CurrentCore extends RefCounted:
	var gates := Gates.new()
	var enemies: RefCounted
	func snapshot() -> Dictionary: return {"session":"course"}
class Locations extends Node3D:
	var valid := true
	var reads := 0
	func geometry_context(_ticket: Dictionary) -> Dictionary: reads += 1; return {"ok":valid}
	func ground_surface(_ticket: Dictionary, _hit: Dictionary) -> bool: return false
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return get_world_3d().direct_space_state
class Player extends "res://scripts/move/placement_authority.gd":
	var optimized := true # Controlled comparison, never a production preference.
	var volumes := 0
	var sweeps := 0
	var occupants := 0
	func prepared_player_queries() -> bool: return optimized
	func _volume(space: PhysicsDirectSpaceState3D, shape: Shape3D, position: Vector3, p: Dictionary) -> bool:
		volumes += 1
		return super._volume(space,shape,position,p)
	func _current_actor_volume(shape: CapsuleShape3D, position: Vector3, margin: float) -> bool:
		occupants += 1
		return super._current_actor_volume(shape,position,margin)
	func _route_from_clear_start(space: PhysicsDirectSpaceState3D, shape: Shape3D, start: Vector3, target: Vector3, p: Dictionary) -> bool:
		sweeps += 1
		return super._route_from_clear_start(space,shape,start,target,p)
func reset_player(a: Player, position: Vector3) -> void:
	a._shape.shape.height = 1.8; a._actor.position = position; a._actor.velocity = Vector3.ZERO; a._actor.basis = Basis.IDENTITY
	a._state.position = position; a._state.serial = a._serial
	a._state.physical = {"mode":"standing","transport":"foot","fall_history":{},"posture":"standing","velocity":Vector3.ZERO}
	a._ground_sequence = 0; a._ground_last.clear(); a._committing = false; a.air.airborne = false
	a._actor.force_update_transform()
func run() -> void:
	var scene := Node3D.new(); root.add_child(scene); var floor := box(scene,Vector3(0,-0.5,0),Vector3(40,1,40))
	var locations := Locations.new(); scene.add_child(locations)
	var a := Player.new(); scene.add_child(a); a.core = CurrentCore.new(); a.assembly = locations
	var actor := CharacterBody3D.new(); var collider := CollisionShape3D.new(); var capsule := CapsuleShape3D.new(); capsule.radius = 0.3; capsule.height = 1.8
	collider.shape = capsule; actor.add_child(collider); scene.add_child(actor); a._actor = actor; a._shape = collider
	var owner := GroundOwner.new()
	var provider := preload("res://scripts/move/source_mechanisms.gd").new(locations)
	owner.mechanisms = {"provider":weakref(provider)}
	a.bind_ground(owner); a._actor_scope = "course"
	a._state = {"session":"course","ticket":{"id":1},"handoff_id":"entry","physical":{},"shape":{"radius":0.3,"height":1.8}}
	var policy: Dictionary = preload("res://scripts/data/placement_policy.gd").resolved(preload("res://scripts/data/placement_policy.gd").baseline())
	a._receipts.entry = {"policy":policy}
	var tuning: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/ground.json")).entries[0].value.surface
	reset_player(a,Vector3(0,1,0)); await physics_frame; await physics_frame
	a.optimized = false; a.volumes = 0; a.occupants = 0
	var ordinary := a.prepare_ground_posture(owner,"course","standing",tuning)
	check("ordinary posture checks both complete volumes",[true,2,2],[ordinary.ok,a.volumes,a.occupants])
	a.optimized = true; a.volumes = 0; a.occupants = 0
	var prepared := a.prepare_ground_posture(owner,"course","standing",tuning)
	check("same native capsule/centre checked once",[1,1],[a.volumes,a.occupants])
	check("posture projection remains exact",ordinary,prepared)
	var packet := {"sample":{"family":"source-mesh-group","members":[{"body":floor,"from":floor.global_transform,"to":floor.global_transform,"support":"floor","group":"source-group"}],"delta":0.02},"policy":{"compression_metres":tuning.motion_margin,"carry":true}}
	a.optimized = false; a.volumes = 0; a.occupants = 0
	var stationary := a.prepare_ground_posture(owner,"course","standing",tuning,packet)
	check("legacy stationary source posture is available",true,stationary.ok)
	a.optimized = true; a.volumes = 0; a.occupants = 0
	var joined_posture := a.prepare_ground_posture(owner,"course","standing",tuning,packet)
	check("stationary source keeps exact complete posture/attachment",stationary,joined_posture)
	check("stationary source checks its native volume once",[1,1],[a.volumes,a.occupants])
	locations.reads = 0
	var body := a.ground_context("course"); var air := a.air_context(owner,"course",tuning)
	check("ordinary context pair reads current LOC twice",2,locations.reads)
	locations.reads = 0
	var joined := a.ground_air_context(owner,"course",tuning)
	check("joined body/air shares one live LOC read",1,locations.reads)
	check("joined projections remain exact",[body,air],[joined.body,joined.air])
	var step := a.ground_step_context(owner,"course",tuning)
	check("step exports only serial and velocity",{"serial":body.serial,"velocity":body.velocity},step.body)
	for field in ["base","airborne","supported","support_collider"]:
		check("narrow support "+field,air[field],step.air[field])
	check("step omits detached pose subtrees",false,step.air.has("ticket") or step.air.has("physical"))
	joined.body.ticket.changed = true
	check("joined child projections remain detached",false,joined.air.ticket.has("changed") or a._state.ticket.has("changed"))
	locations.valid = false
	check("next context rejects retired geometry",false,a.ground_air_context(owner,"course",tuning).ok)
	check("step repeats geometry admission",false,a.ground_step_context(owner,"course",tuning).ok)
	check("base repeats geometry admission",false,a.ground_base("course").ok)
	locations.valid = true
	check("foreign owner cannot get combined context",false,a.ground_air_context(RefCounted.new(),"course",tuning).ok)
	check("old scope cannot get combined context",false,a.ground_air_context(owner,"old",tuning).ok)
	var space := actor.get_world_3d().direct_space_state
	a.optimized = false; a.volumes = 0; a.sweeps = 0
	var route := a._clear_route(space,Vector3(0,1,0),Vector3(1,1,0),policy)
	check("ordinary route repeats its start volume",[true,3,1],[route,a.volumes,a.sweeps])
	a.optimized = true; a.volumes = 0; a.sweeps = 0
	check("prepared route preserves full sweep with two endpoint volumes",[route,2,1],[a._clear_route(space,Vector3(0,1,0),Vector3(1,1,0),policy),a.volumes,a.sweeps])
	for optimized in [false,true]:
		a.optimized = optimized; a.volumes = 0; a.sweeps = 0
		var still := a._clear_route(space,actor.position,actor.position,policy)
		check("stationary capsule "+str(optimized),[true,1,0] if optimized else [true,3,1],[still,a.volumes,a.sweeps])
		a.volumes = 0; a.sweeps = 0
		var clear := a.ground_view_fraction(owner,actor.position,actor.position+Vector3.RIGHT,0.06)
		check("clear camera endpoint and repeat sweeps "+str(optimized),[1.0,2,0] if optimized else [1.0,3,1],[clear,a.volumes,a.sweeps])
	a.volumes = 0
	check("independent route still admits its start volume",[true,1],[a._route(space,capsule,Vector3(0,1,0),Vector3(1,1,0),policy),a.volumes])
	var wall := box(scene,Vector3(0.5,1,0),Vector3(0.1,2,2)); await physics_frame; await physics_frame
	check("a thin mid-route wall remains solid",false,a._clear_route(space,Vector3(-1,1,0),Vector3(2,1,0),policy))
	a.optimized = false
	var clipped := a.ground_view_fraction(owner,actor.position,actor.position+Vector3.RIGHT,0.06)
	a.optimized = true
	check("camera clips against thin wall",true,clipped > 0.0 and clipped < 1.0)
	check("clipped camera still sweeps the shortened route",clipped,a.ground_view_fraction(owner,actor.position,actor.position+Vector3.RIGHT,0.06))
	var overlap := box(scene,actor.position,Vector3(0.2,0.2,0.2)); await physics_frame; await physics_frame
	check("zero-length follow rejects an occupied capsule",false,a._clear_route(space,actor.position,actor.position,policy))
	check("an embedded initial capsule cannot shrink free",false,a.prepare_ground_posture(owner,"course","crouched",tuning).ok)
	overlap.free(); wall.free(); await physics_frame; await physics_frame
	var roof := box(scene,Vector3(0,1.5,0),Vector3(2,0.2,2)); capsule.height = 0.9; actor.position = Vector3(0,0.55,0); a._state.physical.posture = "crouched"
	await physics_frame; await physics_frame
	a.optimized = false; ordinary = a.prepare_ground_posture(owner,"course","standing",tuning)
	a.optimized = true; prepared = a.prepare_ground_posture(owner,"course","standing",tuning)
	check("blocked standing keeps exact crouched/pending projection",ordinary,prepared)
	check("blocked expansion remains pending",["crouched",true],[prepared.actual,prepared.pending_stand])
	roof.free(); await physics_frame; await physics_frame
	check("next preparation sees newly available headroom","standing",a.prepare_ground_posture(owner,"course","standing",tuning).actual)
	reset_player(a,Vector3(0,0.91,0)); await physics_frame; await physics_frame
	var proposal := a.prepare_ground_posture(owner,"course","standing",tuning)
	wall = box(scene,actor.position,Vector3(0.2,0.2,0.2)); await physics_frame; await physics_frame
	var request := {"session":"course","sequence":1,"delta":0.02,"velocity":Vector3.RIGHT*3,"forward":Vector3.RIGHT,"placement_serial":a._serial,"posture":proposal}
	check("geometry change after proposal rejects before travel",false,a.advance_ground(owner,request).ok)
	check("rejected preparation commits no sequence",0,a._ground_sequence)
	wall.free(); await physics_frame; await physics_frame
	box(scene,Vector3(3,0.1,0),Vector3(2,0.2,4)); await physics_frame; await physics_frame
	var traces := []
	for optimized in [false,true]:
		a.optimized = optimized; reset_player(a,Vector3(0,0.91,0)); await physics_frame; await physics_frame
		var trace := []
		for tick in 100:
			proposal = a.prepare_ground_posture(owner,"course","standing",tuning)
			request = {"session":"course","sequence":tick+1,"delta":0.02,"velocity":Vector3.RIGHT*3,"forward":Vector3.RIGHT,"placement_serial":a._serial,"posture":proposal}
			var moved := a.advance_ground(owner,request); trace.append(moved)
			if not moved.ok: break
		traces.append(trace)
	check("flat and step movement results remain exact",traces[0],traces[1])
	check("both routes complete every requested tick",[100,100],[traces[0].size(),traces[1].size()])
	check("route actually crosses the step",true,actor.position.x > 5.5)
	box(scene,Vector3(0.6,1,0),Vector3(0.2,3,2))
	var contacts := []
	var support_counts := []
	for optimized in [false,true]:
		a.optimized = optimized; reset_player(a,Vector3(0,0.91,0)); await physics_frame; await physics_frame
		a.ground_sample = {"support":0,"routes":0,"volumes":0}
		var trace := []
		for tick in 12:
			proposal = a.prepare_ground_posture(owner,"course","standing",tuning)
			if not proposal.ok: break
			var velocity := Vector3.ZERO if tick == 0 else Vector3.RIGHT*3
			request = {"session":"course","sequence":tick+1,"delta":0.02,"velocity":velocity,"forward":Vector3.RIGHT,"placement_serial":a._serial,"posture":proposal}
			var moved := a.advance_ground(owner,request)
			if not moved.ok: break
			trace.append(moved)
		contacts.append(trace)
		support_counts.append(a.ground_sample.support)
		a.ground_sample = null
	check("blocked prefixes skip discarded support casts",true,support_counts[1] < support_counts[0])
	check("stopped, advancing and wall-blocked results match",contacts[0],contacts[1])
	check("both wall approaches complete",[12,12],[contacts[0].size(),contacts[1].size()])
	if contacts[1].size() == 12:
		check("stopped input",Vector3.ZERO,contacts[1][0].voluntary_displacement)
		check("advances before reaching wall",true,contacts[1][1].surface_distance > 0)
		check("blocked intent earns no travel",true,contacts[1][-1].requested_displacement.x > 0 and contacts[1][-1].surface_distance == 0.0)
	var legacy := preload("res://scripts/move/placement_authority.gd").new(); legacy.assembly = locations
	check("legacy LOC does not implicitly opt into prepared player queries",false,legacy.prepared_player_queries()); legacy.free()
	var times := {"ordinary":0,"prepared":0}
	reset_player(a,Vector3(0,1,0)); var equivalent := true
	for optimized in [false,true,true,false,false,true,true,false]:
		a.optimized = optimized
		var started := Time.get_ticks_usec()
		for iteration in 250:
			var read := a.prepare_ground_posture(owner,"course","standing",tuning)
			equivalent = equivalent and read.ok
		times["prepared" if optimized else "ordinary"] += Time.get_ticks_usec()-started
	check("all interleaved independent posture requests remain available",true,equivalent)
	scene.free()
	print(JSON.stringify({"suite":"player-preparation","ok":failures.is_empty(),"checks":checks,"failures":failures,"microseconds":times,"operations_per_path":1000}))
	quit(0 if failures.is_empty() else 1)

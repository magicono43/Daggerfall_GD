extends "res://tests/source_mechanism_idle_cases.gd"
## Run as a Godot script with -- followed by one or more stages listed in
## run(). "throne" uses the read-only classic install, "scale" times isolated
## calls. Other stages use controlled scope and real native collision.
const Checks = preload("res://scripts/move/source_mechanism_collision.gd")
class Local extends "res://scripts/loc/mechanisms.gd":
	func scope() -> String: return "fixture"
	func visit() -> String: return "visit"
class Room extends Assembly:
	func mechanism_native_owner() -> Object: return self
	func _hit_record(_body,_shape) -> String: return "static"
const MapFixture = preload("res://tests/automap_prepared_queries_cases.gd")
class ScanRoom extends MapFixture.ScanAssembly:
	var loc: Node
	func automap_revision(_ticket: Dictionary) -> int: return loc.map_revision()

class Gates extends RefCounted:
	var intended_rate := 1.0
	var allowed := true
	func simulation() -> bool: return allowed
class Reconstruction extends RefCounted:
	func participant_current(participant: Object, packet: Dictionary) -> bool:
		return participant is Room and packet.phase == "hydrate"
class Requests extends RefCounted:
	var selected := {}
	func mechanism_request_current(target,mode) -> bool: return target == selected and mode == "grab"
class TestCore extends Core:
	var interactions := Requests.new()
	var reconstruction := Reconstruction.new()
	var gates := Gates.new()
class Occupants extends Node:
	var poses := []
	var owned: Array[RID] = []
	func source_occupants(_scope,_ticket,_bounds) -> Array: return poses
	func exclude_enemies(scope, ticket, excluded) -> bool:
		if scope != "fixture" or ticket.request.layout != "fixture-layout" or owned.is_empty(): return false
		excluded.append_array(owned)
		return true
	func current_box_occupied(_scope,_ticket,_transform,_size) -> bool: return not poses.is_empty()
	func player_box_occupied(_scope,_ticket,_transform,_size) -> bool: return false
class ActorView extends Node3D:
	var _actor: CharacterBody3D
	var _ground_owner: WeakRef
	var _receipts := {"current":{"policy":{"height":1.8}}}
	var air := {"airborne":false}
	var carrier: int
	func snapshot() -> Dictionary: return {"session":"fixture","serial":1,"handoff_id":"current","position":_actor.global_position,"shape":{"height":1.8,"radius":0.4},"physical":{"mode":"standing","posture":"standing"}}
	func _ground_support(_space,_center,_shape,_tuning,_gap) -> Dictionary: return {"collider":carrier}
	func prepare_ground_posture(_owner,_scope,_desired,_tuning) -> Dictionary: return {"ok":true,"position":_actor.global_position}

var room: Room
var control: Core
var place: Placement
var ground: Ground
var motion: RefCounted
var local: Local
var bridge: RefCounted
var view: ActorView
var triangles: ConcavePolygonShape3D
var out := {}
const DT = 1.0/60.0

func setup() -> void:
	room = Room.new(); root.add_child(room)
	control = TestCore.new(); room.core = control
	place = Placement.new(); room.add_child(place); control.placement = place
	ground = Ground.new(); place._ground_owner = weakref(ground)
	motion = Motion.new(); ground.mechanisms = motion
	motion.core = control; motion.scope = "fixture"; motion.source = "fixture-motion"; motion.policy = {"shape":"source-mesh-group","compression_metres":0.001,"carry":true}
	local = Local.new(); room.add_child(local); local.set_physics_process(false); local.assembly = room
	local.ticket = {"request":{"layout":"fixture-layout"}}; local.definition = "fixture"
	var actor := CharacterBody3D.new(); room.add_child(actor); actor.collision_layer = 0; actor.position = Vector3(10,2,10)
	var capsule := CollisionShape3D.new(); actor.add_child(capsule); capsule.shape = CapsuleShape3D.new(); capsule.shape.radius = 0.4; capsule.shape.height = 1.8
	place._actor = actor; place._shape = capsule
	view = ActorView.new(); room.add_child(view); view._actor = actor; view._ground_owner = weakref(ground)
	var box_mesh := BoxMesh.new(); box_mesh.size = Vector3.ONE*2
	triangles = ConcavePolygonShape3D.new(); triangles.set_faces(box_mesh.get_faces()); triangles.set_meta("climb_pristine",true)
	bridge = Source.new(local); local.motion_provider = bridge; motion.provider = weakref(bridge)
func finish() -> void:
	motion.provider = null; motion.core = null; control.placement = null
	room.free()
func cube(at: Vector3) -> StaticBody3D:
	var node := Node3D.new(); room.add_child(node); node.position = at
	var body := StaticBody3D.new(); node.add_child(body)
	var collider := CollisionShape3D.new(); body.add_child(collider); collider.shape = triangles
	return body
func member(key: String, at: Vector3, amount := 4.0, next := "") -> void:
	var body := cube(at)
	var box := BoxShape3D.new(); box.size = Vector3.ONE*2
	var area := Area3D.new(); body.get_parent().add_child(area)
	local._states[key] = {"key":key,"node":body.get_parent(),"body":body,"collision":body.get_child(0),"base":body.get_parent().transform,"area":area,"box":box,"centre":Vector3.ZERO,"motion":{},"open":false,"ordinary":false,"pending":false,"blocked":false,"definition":"fixture-motion","link":next,"sweep_contacts":[],"action":{"kind":1},"revision":0,"motion_definition":{"family":"translation","axis":[0,1,0],"policy":"fixture-policy","amount":amount,"duration":absf(amount),"label":"lift","link_timing":"activation"}}
	local.paths[key] = [key]
func bind_sources() -> Dictionary:
	var nodes := []
	for s: Dictionary in local._states.values():
		nodes.append({"key":s.key,"link":s.link,"trigger":s.get("trigger",0),"motion":s.motion_definition})
	local.plan = local.Plan.build(nodes,local.ticket.request.layout)
	if not local.plan.ok: return local.plan
	local.paths = local.plan.paths
	return bridge.prepare_geometry()

func saturation() -> void:
	setup()
	var cubes := []
	for i in 65: cubes.append(cube(Vector3(float(i)*0.0001,0,0)))
	await physics_frame; await physics_frame
	var center := Vector3(0,1.1,0)
	var q := Checks.shape_query(view,center,1.8,0.4,0.001)
	var space := room.get_world_3d().direct_space_state
	var all_hits := space.intersect_shape(q,300)
	var subset := space.intersect_shape(q,128)
	var detected := {}
	for hit: Dictionary in subset: detected[hit.collider] = true
	var unique := {}
	var missed: StaticBody3D
	for hit: Dictionary in all_hits:
		unique[hit.collider] = true
		if not detected.has(hit.collider): missed = hit.collider
	check("wider query proves one or more omitted bodies",true,unique.size() == 65 and missed != null and subset.size() == 128)
	if missed == null: finish(); return
	var m := {"body":missed,"from":missed.global_transform,"to":missed.global_transform}
	check("omitted touching member recovered",Checks.Contact.TOUCHING,Checks.member_overlap(view,m,center,1.8,0.4,0.001))
	var clear := cube(Vector3(6,0,0))
	m = {"body":clear,"from":clear.global_transform,"to":clear.global_transform}
	check("saturation alone never pushes",Checks.Contact.CLEAR,Checks.member_overlap(view,m,center,1.8,0.4,0.001))
	for i in 195: cubes.append(cube(Vector3.ZERO))
	await physics_frame
	var stats := {}
	check("unresolved after bounded retries",Checks.Contact.UNKNOWN,Checks.member_overlap(view,m,center,1.8,0.4,0.001,0.5,stats))
	check("bounded queries",3,stats.player_queries)
	for c in cubes: c.free()
	await physics_frame
	check("clearance after removal",Checks.Contact.CLEAR,Checks.member_overlap(view,m,center,1.8,0.4,0.001))
	finish()

func blocked_info() -> void:
	setup()
	member("drive",Vector3(5,0,0),4.0,"lift"); member("lift",Vector3.ZERO,0.25)
	member("other",Vector3(-6,0,0))
	var notices := []
	local.status.connect(func(_key,msg): notices.append(msg))
	local.paths.drive = ["drive","lift"]
	var drive: Dictionary = local._states.drive
	drive.motion_definition.family = "rotation"; drive.motion_definition.amount = 0.05; drive.motion_definition.duration = 0.05; drive.motion_definition.label = "Test lever"
	drive.action.kind = 8
	var obstacle := cube(Vector3(0,2.12,0))
	check("info geometry",true,bind_sources().ok)
	await physics_frame; await physics_frame
	bridge.measure_motion = true
	check("start lever",true,local._activate_chain("drive").ok)
	for i in 11:
		var sample: Dictionary = motion.prepare(i+1,i+1,DT)
		if not sample.ok: failures.append(str(sample)); break
		if not motion.commit(sample.sample).ok: failures.append("commit info"); break
		await physics_frame
	check("lever settled while lift waits",true,drive.motion.is_empty() and local._states.lift.blocked)
	check("lever retains label and projects obstruction","Test lever — blocked; waiting for clearance.",local.inspect(drive).reason)
	check("blocked slab","lift — blocked; waiting for clearance.",local.inspect(local._states.lift).reason)
	check("unrelated group idle","lift.",local.inspect(local._states.other).reason)
	check("one stop",1,notices.size())
	obstacle.free()
	await physics_frame
	for i in range(12,26):
		if local.chains.is_empty(): break
		if not step(i): break
		if i == 12: check("released","Test lever — moving.",local.inspect(drive).reason)
		await physics_frame
	check("endpoint","Test lever.",local.inspect(drive).reason)
	check("one resume",2,notices.size())
	check("aggregate proposal, exact, blocked and commit counts",true,bridge.costs.calls == bridge.costs.commit_calls and bridge.costs.solid_cast_calls > 0 and bridge.costs.blocked_ticks > 1)
	out.metrics = bridge.costs
	finish()

func step(sequence: int) -> bool:
	var packet: Dictionary = motion.prepare(sequence,sequence,DT)
	if not packet.ok or packet.sample.is_empty() or not motion.commit(packet.sample).ok:
		failures.append(str(packet))
		return false
	return true

func controller(key: String, x: float, timing := "activation") -> void:
	member(key,Vector3(x,0,0),4.0,"drive")
	var s: Dictionary = local._states[key]
	s.motion_definition.merge({"family":"rotation","amount":0.05,"duration":0.05,"label":key,"link_timing":timing},true)
	s.action.kind = 8
	s.trigger = 2

func linked_contact() -> void:
	setup()
	member("drive",Vector3.ZERO,0.25,"seat")
	member("seat",Vector3(3,0,0),0.25)
	controller("left",-5)
	controller("right",0)
	var other: Dictionary = local._states.right
	other.node.position = Vector3(0,2.008,0)
	other.base = other.node.transform
	var bound := bind_sources()
	check("independent right control admitted",true,bound.ok)
	if not bound.ok: finish(); return
	await physics_frame
	await physics_frame
	var notices := []
	local.status.connect(func(key,_message): notices.append(key))
	local._activate_chain("left")
	for i in 5:
		if not step(i+1): finish(); return
	check("linked stationary control stays solid",true,other.motion.is_empty() and local._states.drive.blocked and local._states.seat.blocked)
	check("one wait per dispatch",1,notices.size())
	finish()
	setup()
	member("drive",Vector3.ZERO,0.25,"seat")
	member("seat",Vector3(3,0,0),0.25)
	controller("left",-5)
	var obstacle := cube(Vector3(0,2.12,0))
	check("wait after control settles",true,bind_sources().ok)
	await physics_frame
	await physics_frame
	notices.clear()
	local.status.connect(func(key,_message): notices.append(key))
	local._activate_chain("left")
	for i in 10:
		if not step(i+1): finish(); return
		await physics_frame
	check("short control is done",true,local._states.left.motion.is_empty())
	obstacle.free()
	await physics_frame
	if step(11): check("one drive notice per actual transition",["drive","drive"],notices)
	finish()

func selected_link() -> Dictionary:
	var s: Dictionary = local._states.drive
	s.merge({"id":"fixture","identity":{},"trigger":0,"lock":0,"failed_skill":null})
	var request: Dictionary = local.target_binding(control.interactions,"drive")
	var target := {"id":"fixture","key":"drive","session":"fixture","ticket":local.ticket,"visit":"visit","definition":s.definition,"owner_revision":s.revision,"category":request.category,"capabilities":request.capabilities}
	control.interactions.selected = target
	return local.activate(control.interactions,target,"grab")

func shared() -> void:
	setup()
	member("drive",Vector3.ZERO,0.1,"seat")
	member("seat",Vector3.UP*2,0.1)
	controller("left",-5)
	controller("right",5,"completion")
	var cues := []
	local.cue.connect(func(key,_kind,_point): cues.append(key))
	var bound := bind_sources()
	check("shared geometry",true,bound.ok)
	if not bound.ok: finish(); return
	check("only rigid follower excluded",["seat"],local.plan.contacts.drive)
	check("distinct physical controls",3,bridge.groups.size())
	check("shared support identity",local.plan.supports.drive,bridge.supports.drive)
	await physics_frame
	await physics_frame
	check("stationary linked surface cannot trigger",false,selected_link().ok)
	check("left accepted","moving",local._activate_chain("left").kind)
	check("direct ray against moving linked slab still reports busy","busy",selected_link().kind)
	check("successor first",["seat","drive","left"],cues)
	check("right busy","busy",local._activate_chain("right").kind)
	for i in 9:
		if local.chains.is_empty() or not step(i+1): break
		await physics_frame
	check("settled",true,local.chains.is_empty() and local._states.drive.open and local._states.right.motion.is_empty())
	check("right accepted","moving",local._activate_chain("right").kind)
	check("completion gated",["seat","drive","left","right"],cues)
	for i in 2:
		if not step(10+i): finish(); return
		await physics_frame
	check("no early dispatch",true,local._states.drive.motion.is_empty())
	bridge.faults.lost_ack_once = true
	if not step(12): finish(); return
	check("pending acknowledgement",false,motion.pending_commit.is_empty())
	var before: Dictionary = local._states.drive.motion.duplicate(true)
	check("completion delivered",["seat","drive","left","right","seat","drive"],cues)
	check("retry once",true,motion.retry_commit().ok and motion.pending_commit.is_empty())
	check("no motion replay",before,local._states.drive.motion)
	check("no cue replay",6,cues.size())
	for i in 9:
		if local.chains.is_empty() or not step(13+i): break
		await physics_frame
	check("other control returns platform",true,local.chains.is_empty() and not local._states.drive.open and local._states.right.open)
	finish()

func collision_probe(gap: float, high_moves: bool, reverse: bool) -> void:
	setup()
	if not reverse: member("low",Vector3.ZERO)
	member("high",Vector3(0,2.0+gap,0),-4.0)
	if reverse: member("low",Vector3.ZERO)
	member("remote",Vector3(10,0,0))
	check("two geometry",true,bind_sources().ok)
	await physics_frame; await physics_frame
	for key in local._states:
		if key == "high" and not high_moves: continue
		check("two "+key,true,local._activate_chain(key).ok)
	var sample: Dictionary = motion.prepare(1,1,DT)
	check("two prepare",true,sample.ok)
	if sample.ok:
		check("two commit",true,motion.commit(sample.sample).ok)
		var lo: Dictionary = local._states.low; var hi: Dictionary = local._states.high
		out["opposite"+str(gap)+str(high_moves)+str(reverse)] = {"groups":bridge.groups.size(),"initial_gap_mm":gap*1000,"low_y":lo.body.global_position.y,"high_y":hi.body.global_position.y,"after_gap_mm":(hi.body.global_position.y-lo.body.global_position.y-2.0)*1000,"blocked":sample.sample.blocked}
		var should_stop := gap < 0.03
		check("no interpenetration",true,hi.body.global_position.y-lo.body.global_position.y >= 2.0)
		check("both opposing held when necessary",should_stop,lo.blocked and (hi.blocked or not high_moves))
		check("independent travel",true,local._states.remote.body.global_position.y > 0.016)
		check("gap",true,absf(hi.body.global_position.y-lo.body.global_position.y-2.0-(gap if should_stop else gap-DT*2)) < 0.00001)
	finish()

func opposing() -> void:
	for reverse in [false,true]:
		await collision_probe(0.025,true,reverse)
		await collision_probe(0.045,true,reverse)
		await collision_probe(0.008,false,reverse)

func clamp() -> void:
	setup()
	member("follower",Vector3.ZERO)
	member("leader",Vector3(0,2.008,0))
	check("geometry",true,bind_sources().ok)
	await physics_frame
	await physics_frame
	for key in local._states: local._activate_chain(key)
	var packet: Dictionary = motion.prepare(1,1,DT)
	check("same speed and gap can travel",true,packet.ok and not packet.sample.blocked)
	if not packet.ok: finish(); return
	check("player stops leading group",true,motion.wait_for_player(packet,"leader"))
	check("new stationary peer stops follower",true,packet.sample.members.all(func(m): return m.blocked))
	check("held commit",true,motion.commit(packet.sample).ok)
	await physics_frame
	check("next clear sample recovers",true,step(2) and not local._states.follower.blocked)
	finish()
	setup()
	member("low",Vector3.ZERO)
	member("high",Vector3(0,3.822,0),-4.0)
	check("rider geometry",true,bind_sources().ok)
	place._actor.position = Vector3(0,1.905,0)
	view.carrier = local._states.low.body.get_instance_id()
	await physics_frame
	await physics_frame
	for key in local._states: local._activate_chain(key)
	packet = motion.prepare(1,1,DT)
	if not packet.ok: check("rider preparation",true,false); finish(); return
	var plan := Checks.prepare(view,packet,"standing",{"motion_margin":0.001,"contact_gap":0.005})
	out.rider = [plan.get("position"),packet.sample.blocked,plan.get("reason"),packet.sample.members.map(func(m): return [m.key,m.blocked])]
	check("rider between converging groups",true,plan.ok and packet.sample.blocked and plan.position == place._actor.position)
	check("safe commit",true,motion.commit(packet.sample).ok)
	finish()
	setup()
	member("npc",Vector3.ZERO)
	check("npc geometry",true,bind_sources().ok)
	var occupants := Occupants.new()
	room.add_child(occupants)
	control.enemies.placement = occupants
	occupants.poses = [{"actor":"actor","height":1.8,"radius":0.4,"position":Vector3(0,1.905,0)}]
	await physics_frame
	await physics_frame
	local._activate_chain("npc")
	check("current NPC pose blocks",true,step(1) and local._states.npc.blocked)
	occupants.poses.clear()
	check("NPC clears",true,step(2) and not local._states.npc.blocked)
	finish()

func enemy_policy() -> void:
	setup()
	member("slide",Vector3.ZERO)
	check("source policy geometry",true,bind_sources().ok)
	var occupants := Occupants.new()
	room.add_child(occupants)
	control.enemies.placement = occupants
	var enemy := CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.height = 1.8
	shape.shape.radius = 0.4
	enemy.add_child(shape)
	room.add_child(enemy)
	enemy.position = Vector3(0,1.905,0)
	occupants.owned.append(enemy.get_rid())
	var s: Dictionary = local._states.slide
	var m: Dictionary = bridge._members(DT)[0]
	m.to.origin.y += 0.1
	await physics_frame
	await physics_frame
	local.source_passes_enemies = false
	check("lagging native proxy blocks under previous policy",true,bridge._obstructed([m]))
	local.source_passes_enemies = true
	check("lagging proxy alone cannot veto cast",false,bridge._obstructed([m]))
	var wall := cube(Vector3(0,2.06,0))
	await physics_frame
	await physics_frame
	check("later wall behind ignored first hit still blocks",true,bridge._obstructed([m]))
	wall.free()
	occupants.poses = [{"actor":"registered","height":1.8,"radius":0.4,"position":enemy.position}]
	var panel: Transform3D = s.base.translated(Vector3.UP*0.1).rotated_local(Vector3.UP,0.04)
	check("rotating panel clears both projections",false,local._occupied(s,panel))
	local.panel_passes_enemies = false
	check("panel obstruction override",true,local._occupied(s,panel))
	local.panel_passes_enemies = true
	s.ordinary = true
	check("occupied ordinary closure waits",true,local._occupied(s,panel))
	occupants.poses.clear()
	check("ordinary closure also sees lagging proxy",true,local._occupied(s,panel))
	s.ordinary = false
	occupants.owned.clear()
	check("unbound character stays solid",true,bridge._obstructed([m]) and local._occupied(s,panel))
	enemy.free()
	await physics_frame
	check("separation releases clearance",false,bridge._obstructed([m]))
	finish()

func refine() -> void:
	setup()
	member("one",Vector3(20,0,0))
	var obstacle := cube(Vector3(20,2.008,0))
	check("map fixture geometry",true,bind_sources().ok)
	var assembly := ScanRoom.new()
	room.add_child(assembly)
	assembly.loc = local
	assembly.prepared = true
	assembly.add_source("placed/near-floor",Vector3(8,0.2,6),Vector3(0,-0.1,0))
	assembly.add_source("placed/closed-door",Vector3(12,3,0.15),Vector3(0,1.5,-3))
	assembly.add_source("placed/solid-ceiling",Vector3(14,0.2,20),Vector3(0,3.1,-4))
	await physics_frame
	await physics_frame
	var core := MapFixture.ScheduledCore.new()
	core.placement.assembly = assembly
	var source := MapFixture.Fixture.View.new()
	var map := MapFixture.Fixture.Owner.new(core)
	map._scope = "unit-scope"
	map._content = 1
	map._ticket = {"id":"unit-ticket"}
	map._policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/automap.json")).entries[0].value
	map.memory.visit("unit-player",core.world.context,map._policy.retention)
	map.bind_view(source)
	check("map index",true,map.prepare_index(map._ticket).ok)
	local._activate_chain("one")
	var version := local.map_revision()
	for i in 6:
		if not step(i+1): finish(); return
		map.advance(0.25 if i == 0 else DT)
	check("blocked fan reaches survey",true,not map._survey.is_empty() and local.map_revision() == version)
	var door := {"lock":0,"revision":0}
	door.lock = 1
	local._changed(door)
	var cursor: int = map._survey.get("cursor",-1)
	map.advance(DT)
	check("lock-only edit allows actual refinement",true,cursor >= 0 and map._survey.get("cursor",-1) > cursor and local.map_revision() == version)
	obstacle.free()
	await physics_frame
	if not step(7): finish(); return
	map.advance(DT)
	check("pose invalidates stale survey",true,local.map_revision() != version and map._survey.is_empty())
	version = local.map_revision()
	local._states.one.collision.shape = triangles.duplicate()
	check("replacement shape invalidates map",true,local.map_revision() != version)
	var next := Local.new()
	check("incarnation invalidates map",true,local.map_revision() != next.map_revision())
	next.free()
	finish()

func closure() -> void:
	setup()
	member("door",Vector3.ZERO)
	var door: Dictionary = local._states.door
	door.ordinary = true
	door.motion_definition = {}
	local.plan = {"indices":{}}
	local.profile = {"angle_degrees":90.0,"duration":0.05,"collision":{"target_open":true,"target_moving":true}}
	var r := {"definition":door.definition,"open":false,"lock":0,"failed_skill":null,"pending":true}
	var payload := {"visit":"visit","definition":local.definition,"records":{"door":r},"motion":{"chains":{},"sequence":0}}
	var cues := []
	local.cue.connect(func(k,_kind,_position): cues.append(k))
	var version := local.map_revision()
	check("hydrate occupied closure",true,local.hydrate(room,{"phase":"hydrate","payload":payload}).ok)
	check("restore starts a fresh geometry revision",true,version != local.map_revision())
	version = local.map_revision()
	place._actor.collision_layer = 1
	place._actor.position = Vector3.ZERO
	await physics_frame
	await physics_frame
	local._physics_process(DT)
	check("restored occupant holds nonblocking door",[true,0,version],[door.pending,door.body.collision_layer,local.map_revision()])
	place._actor.position = Vector3(6,0,0)
	await physics_frame
	await physics_frame
	control.gates.allowed = false
	local._physics_process(DT)
	check("pause keeps pending closure",true,door.pending)
	control.gates.allowed = true
	local._physics_process(DT)
	check("reblocking invalidates map and releases schedule",true,not door.pending and door.body.collision_layer == 1 and version != local.map_revision() and local._local_motion.is_empty())
	check("hydration and clearance are silent",[],cues)
	version = local.map_revision()
	local._begin(door)
	check("opening immediately invalidates blocking",true,door.body.collision_layer == 0 and version != local.map_revision())
	for i in 4: local._physics_process(DT)
	check("door endpoint releases schedule",true,door.open and local._local_motion.is_empty())
	finish()

func wait_revision() -> void:
	setup()
	member("one",Vector3.ZERO)
	var obstacle := cube(Vector3(0,2.008,0))
	check("blocked geometry",true,bind_sources().ok)
	await physics_frame
	await physics_frame
	local._activate_chain("one")
	var revisions := []
	for i in 5:
		if not step(i+1): break
		revisions.append(local.revision)
	out.wait_revision = revisions
	check("stable wait",true,revisions.size() == 5 and revisions[0] == revisions[-1])
	check("sequence stays current",5,bridge.revision)
	obstacle.free()
	await physics_frame
	check("clears",true,step(6) and not local._states.one.blocked and local.revision > revisions[-1])
	finish()

func throne() -> void:
	var access := preload("res://scripts/data/classic_access.gd").new()
	var source: Dictionary = access.prepare("C:/Games/Daggerfall/arena2")
	if not source.ok or not access.activate(source).ok: check("classic source",true,false); return
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_layouts.json"))
	var spec: Dictionary = layout.entries[0].value.secrets.filter(func(s): return s.key.ends_with("00303"))[0]
	var data := preload("res://scripts/loc/dungeon_geometry.gd").prepare(access.decode_model(int(spec.model)))
	check("guarded throne",true,data.ok and data.provenance.sha256 == spec.motion.resource_sha256)
	access.dispose()
	if not failures.is_empty(): return
	setup()
	triangles = data.shape
	triangles.set_meta("climb_pristine",true)
	member("throne",Vector3.ZERO)
	var state: Dictionary = local._states.throne
	state.motion_definition = spec.motion
	state.box.size = data.bounds.size
	state.centre = data.bounds.get_center()
	check("actual mesh",true,bind_sources().ok and bridge.query_shapes.throne.size() == 36)
	if not failures.is_empty(): finish(); return
	await physics_frame
	await physics_frame
	local._activate_chain("throne")
	var members: Array = bridge._members(DT)
	var times := []
	for i in 220:
		var start := Time.get_ticks_usec()
		if bridge._obstructed(members): check("empty space",true,false); finish(); return
		if i >= 20: times.append(Time.get_ticks_usec()-start)
	times.sort()
	out.throne = {"median":times[100],"p95":times[189],"n":times.size()}
	var solid := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.025
	collision.shape = shape
	solid.add_child(collision)
	room.add_child(solid)
	bridge.measure_motion = true
	var touches := [Vector3(0,-0.22,0),Vector3(0.44,0.08,0)]
	for point: Vector3 in [Vector3(0,-0.1,0),Vector3(0.44,0.3,0)]+touches:
		solid.position = point
		await physics_frame
		await physics_frame
		check("exact seat and arm "+str(point),point in touches,bridge._obstructed(members))
	check("occupied envelope always uses exact primitives",true,bridge.costs.envelope_calls == 4 and not bridge.costs.has("prism_skips") and bridge.costs.solid_cast_calls >= 72)
	finish()

func push() -> void:
	setup()
	member("low",Vector3.ZERO)
	member("remote",Vector3(10,0,0))
	member("far",Vector3(-10,0,0))
	check("push geometry",true,bind_sources().ok)
	place._actor.position = Vector3(0,1.905,0)
	view.air.airborne = true
	await physics_frame
	await physics_frame
	local._activate_chain("low")
	local._activate_chain("remote")
	local._activate_chain("far")
	var packet: Dictionary = motion.prepare(1,1,DT)
	if not packet.ok: check("push prepare",true,false); finish(); return
	bridge.measure_motion = true
	var durations := []
	for i in 110:
		if i == 10: bridge.costs.clear()
		var started := Time.get_ticks_usec()
		var plan := Checks.prepare(view,packet,"standing",{"motion_margin":0.001,"contact_gap":0.005})
		if i >= 10: durations.append(Time.get_ticks_usec()-started)
		if not plan.ok or plan.position.y <= 1.916 or plan.position.y >= 1.923:
			failures.append("Expected only the actual upward surface push")
			break
	if durations.size() == 100:
		durations.sort()
		out.push = {"median":durations[50],"p95":durations[94],"stats":bridge.costs.duplicate()}
		check("100 confirmed pushes",100,bridge.costs.pushes)
	finish()

func scale() -> void:
	await benchmark(3)
	if failures.is_empty(): await benchmark(12)

func prepare_window(mode: String) -> Dictionary:
	place._actor.position = Vector3(0,1.8999,0) if mode == "near" else Vector3(10,2,10)
	if mode == "active":
		var activated: bool = local._activate_chain("0").ok
		check("start one",true,activated)
		if not activated: return {"ok":false}
	bridge.measure_motion = true
	return {"ok":motion.provider != null and motion.provider.get_ref() == bridge,"population":bridge.states.size()}

func scale_step(index: int, mode: String) -> Dictionary:
	bridge.costs.clear()
	var started := Time.get_ticks_usec()
	var prepared: Dictionary = motion.prepare(index+1,index+1,DT)
	var sampled := Time.get_ticks_usec()
	if not prepared.ok or prepared.sample.is_empty() != (mode == "remote"):
		return {"ok":false,"reason":prepared.get("reason","sample")}
	var members: Array = prepared.sample.get("members",[])
	if mode == "active":
		var hit := Checks.overlap(view,members,place._actor.global_position,1.8,0.4,0.001,bridge.costs)
		if not hit.is_empty(): return {"ok":false,"reason":"unexpected player overlap"}
	var queried := Time.get_ticks_usec()
	if not prepared.sample.is_empty() and not motion.commit(prepared.sample).ok:
		return {"ok":false,"reason":"commit"}
	var ended := Time.get_ticks_usec()
	var costs: Dictionary = bridge.costs
	var exact: int = costs.get("solid_cast_calls",0)+costs.get("solid_overlap_calls",0)+costs.get("player_queries",0)
	# A successful remote idle proof visits every state. Proposed members
	# count only the actual sample, not the wider residency/selection scan.
	var work := {"proposal_members":members.size(),"moving":members.filter(func(m): return m.moving).size(),
		"idle_validated":bridge.states.size() if mode == "remote" else 0,
		"envelopes":costs.get("envelope_calls",0),"exact":exact,"commits":costs.get("commit_calls",0)}
	return {"ok":true,"work":work,"elapsed":ended-started,"parts":{"prepare":sampled-started,"query":queried-sampled,"commit":ended-queried}}

func verify_window(mode: String) -> bool:
	for key: String in bridge.states:
		var y: float = local._states[key].node.position.y
		if mode == "active" and key in ["0","1","2"]:
			if not is_equal_approx(y,110.0*DT): return false
		elif y != 0.0: return false
	return motion.provider != null and motion.provider.get_ref() == bridge and bridge.proposal.is_empty() and bridge.acknowledged == bridge.revision

func release_window() -> void:
	bridge.measure_motion = false
	bridge.costs.clear()

func benchmark(count: int) -> void:
	setup()
	for i in count:
		var key := str(i)
		member(key,Vector3(i*4.0,0,0),4.0,str(i+1) if i%3!=2 else "")
		for j in range(i+1,i-i%3+3): local.paths[key].append(str(j))
	check("timing geometry",true,bind_sources().ok)
	if not failures.is_empty():
		finish()
		return
	await physics_frame; await physics_frame
	var rows := {}
	for i in 58: local._states["door"+str(i)] = {"motion_definition":{},"motion":{},"pending":false}
	var scan := Time.get_ticks_usec()
	for i in 1000: local._physics_process(DT)
	rows.loc_idle_mean = (Time.get_ticks_usec()-scan)*0.001
	var code := ""
	for path: String in ["tests/source_mechanism_cases.gd","tests/performance_workload.gd","scripts/performance/collector.gd",
		"scripts/move/source_mechanisms.gd","scripts/move/source_mechanism_collision.gd","scripts/move/mechanism_motion.gd","scripts/loc/mechanisms.gd"]:
		code += FileAccess.get_sha256("res://"+path)
	for mode: String in ["remote","near","active"]:
		var expected := 0 if mode == "remote" else 3
		var level := {"scenario":mode,"fixture":"lift-v2","population":count,"input":"60Hz,58 doors,one player",
			"code":code.sha256_text(),"data":"triangle cubes,linked trios","warmup":10,"operations":100,
			"required":{"proposal_members":expected,"moving":3 if mode == "active" else 0,"commits":0 if mode == "remote" else 1},
			"useful":"trio translation and untouched peers" if mode == "active" else "all stationary"}
		var result := preload("res://tests/performance_workload.gd").run(level,prepare_window.bind(mode),scale_step.bind(mode),verify_window.bind(mode),release_window)
		check("verified window "+mode,"ok",result.get("reason","ok"))
		if not result.ok:
			finish()
			return
		var metrics: Dictionary = result.report.metrics
		var total: Dictionary = metrics["fixture/operation/stage/total/elapsed"]
		var parts := []
		for part: String in ["prepare","query","commit"]: parts.append(metrics["fixture/operation/stage/"+part+"/elapsed"].mean)
		rows[mode] = {"n":total.n,"mean":total.mean,"median":total.median,"p95":total.p95,"avg_parts":parts}
		print("LEVEL ",JSON.stringify(result.report))
	var begin := Time.get_ticks_usec()
	for j in 100: bridge._members(DT)
	rows.members_only_mean = (Time.get_ticks_usec()-begin)/100.0
	begin = Time.get_ticks_usec()
	for j in 100:
		for key: String in bridge.states: var _id := "support-"+preload("res://scripts/data/variant_resolution.gd").digest([local.ticket.request.layout,key])
	rows.id_only_mean = (Time.get_ticks_usec()-begin)/100.0
	check("one moving trio",true,local._states["0"].node.position.y > 1.8 and local._states["2"].node.position.y > 1.8 and (count==3 or local._states["3"].node.position.y==0.0))
	out[str(count)] = rows
	finish()

func keyed() -> void:
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	var adapter := preload("res://scripts/data/mechanisms.gd").new()
	registry.register_adapter(adapter,"res://content/loc",[])
	var stock := registry.apply_contribution({},FileAccess.get_file_as_bytes("res://content/loc/mechanism_layouts.json"),{"provider":"stock"})
	check("legacy array",true,stock.ok)
	if not stock.ok: return
	var lever := "placement-00001/record-00301"
	var shelf := "placement-00001/record-00231"
	var records := "loc.mechanisms:layouts"
	var installed := patch(registry,stock.resources,{"secret_edits":{lever:{"motion":{"label":"Installed"}}}},"lever")
	if not installed.ok: check("lever published",true,installed); return
	var second := patch(registry,installed.resources,{"secret_edits":{shelf:{"label":"Shelf"}}},"shelf")
	if not second.ok: check("shelf published",true,second); return
	var loose := patch(registry,second.resources,{"secret_edits":{lever:{"motion":{"label":"Final"}}}},"loose")
	if not loose.ok: check("later conflict published",true,loose); return
	var row: Dictionary = loose.resources[records].records["privateers-hold"]
	check("separate edits and conflict winner",["Final","Shelf"],[row.value.secrets[2].motion.label,row.value.secrets[0].label])
	check("resolved leaf provenance",["loose","shelf"],[row.fields["secrets/"+lever+"/motion/label"].provider,row.fields["secrets/"+shelf+"/label"].provider])
	check("identity and original order",stock.resources[records].records["privateers-hold"].identity,row.identity)
	check("legacy replacement clears prior leaf winners",false,patch(registry,loose.resources,{"secrets":row.value.secrets},"legacy").resources[records].records["privateers-hold"].fields.has("secrets/"+shelf+"/label"))
	var before := row.duplicate(true)
	for fields in [{"secret_edits":{"missing":{"label":"bad"},shelf:{"label":"changed"}}},{"secret_edits":{lever:{"key":"other"}}},{"secret_edits":{lever:{"motion":{"duration":0}}}},{"secret_edits":{},"secrets":[]},{"secret_edits":{shelf:{"label":""}}}]:
		check("atomic rejection "+str(fields),false,patch(registry,loose.resources,fields,"bad").ok)
		check("candidate stays detached",before,row)
	var invalid := patch(registry,loose.resources,{"secret_edits":{lever:{"link":"missing"}}},"broken")
	check("missing link rejected at resolution",false,local_plan(invalid.resources[records].records["privateers-hold"].value).ok)
	registry.dispose()

func local_plan(layout: Dictionary) -> Dictionary:
	return preload("res://scripts/data/mechanism_plan.gd").build(layout.secrets,layout.layout)

func patch(registry: RefCounted, base: Dictionary, fields: Dictionary, provider: String) -> Dictionary:
	var doc := {"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":fields}]}
	return registry.apply_contribution(base,JSON.stringify(doc).to_utf8_buffer(),{"provider":provider})

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var stages := ["saturation","blocked_info","shared","opposing","clamp","scale","wait_revision","refine","push","throne","keyed","closure","linked_contact","enemy_policy"]
	if args.is_empty(): args = PackedStringArray(stages.filter(func(stage): return stage not in ["scale","throne"]))
	for stage in args:
		if stage not in stages: failures.append("Unknown stage "+stage); break
		if not failures.is_empty(): break
		await call(stage)
	print("MECHANISMS ",JSON.stringify({"out":out,"failures":failures,"checks":checks}))
	quit(0 if failures.is_empty() and checks > 0 else 1)

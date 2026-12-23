extends RefCounted
## Controlled solids and read-only proposals supplement the production source
## course. No player/NPC transform is assigned by this fixture.
func source_guards(t: RefCounted) -> void:
	var a: Node = t.shell.dungeon_assembly
	await continuous_thin_sweep(t)
	# Exact invalid endpoint captured by the long ordinary approach before the
	# flying-kernel repair. Query only; no actor is placed at this position.
	var legacy := Vector3(46.7982177734375,7.350543022155762,-18.55430793762207)
	var shape := CapsuleShape3D.new(); shape.radius = 0.4; shape.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new(); query.shape = shape; query.transform.origin = legacy; query.margin = 0.0; query.exclude = [t.shell.placement._actor.get_rid()]
	for body: Dictionary in t.core.enemies.placement._bodies.values(): query.exclude = query.exclude+[body.node.get_rid()]
	var points: PackedVector3Array = a.placement_space(a._committed.ticket).collide_shape(query,32)
	var depth := 0.0
	for index in range(0,points.size()-1,2): depth = maxf(depth,points[index].distance_to(points[index+1]))
	t.observations.flying_endpoint_before = {"position":legacy,"depth_metres":depth,"admitted_precision_metres":0.001}
	t.check("legacy flying endpoint reproduces the rejected native volume",true,depth > 0.001)
	var before: Dictionary = a._committed.ticket.duplicate(true)
	for fault in ["missing-link","changed-source-axis","changed-collision-resource"]:
		var build: Dictionary = a.begin({"id":"lift-"+fault,"requester":"lift-source-guard","session":t.core.snapshot().session,"core_ticket":{},"content_ticket":a.registry.content_ticket(),"preparation":"lift-boundary","layout":"packs/ph#privateers-hold"})
		var ticket: Dictionary = build.get("ticket",{})
		while build.get("kind") == "staging": build = a.step(ticket)
		t.check("real composition stages source guard "+fault,"staged",build.get("kind"))
		if build.get("kind") != "staged": continue
		var binding: Dictionary = a._stage.bindings["placement-00001/record-00304"]
		if fault == "missing-link": binding.action_target = ""
		elif fault == "changed-source-axis": binding.record.action.axis = 9
		else: binding.geometry_provenance.sha256 = "f".repeat(64)
		var rejected: Dictionary = await a.finish(ticket)
		t.check("actual LOC preparation rejects source guard "+fault,"invalid_mechanisms",rejected.get("kind"))
		t.check("source guard rejection preserves outgoing layout "+fault,before,a._committed.ticket)
		t.check("source guard rejection releases unused preparation "+fault,true,a._stage.is_empty() and a._prepared.is_empty())

func continuous_thin_sweep(t: RefCounted) -> void:
	# Controlled query-prism supplier: actual source bodies and all actor poses
	# stay untouched. A 1 mm solid lies between the old 9 mm discrete samples.
	var a: Node = t.shell.dungeon_assembly; var provider: RefCounted = a.mechanism_owner().motion_provider
	var key := "placement-00001/record-00304"
	var actual: Dictionary = provider._members(1.0/60.0).filter(func(m: Dictionary): return m.key == key)[0]
	# Current-pose supplier independent of any physics NPC proxy: read-only
	# proposed capsule at the actual plate's front face, with no actor placement.
	var occupant := {"actor":"controlled-current-capsule","position":actual.from*(actual.centre+Vector3(0,0,-1.8)),"height":1.6,"radius":0.4}
	actual.to.origin.y += 0.01
	t.check("current NPC capsule projection blocks original source mesh independently of proxy",true,provider._npc_at(actual,[occupant],a.placement_space(a._committed.ticket),1))
	var original: Array = provider.query_shapes[key]
	var checkpoint: Dictionary = provider.mechanism_checkpoint()
	var prism := ConvexPolygonShape3D.new(); var points := PackedVector3Array()
	for vertex: Vector3 in [Vector3(-0.5,0,-0.5),Vector3(0.5,0,-0.5),Vector3(0,0,0.5)]: points.append(vertex+Vector3.UP*0.0001); points.append(vertex-Vector3.UP*0.0001)
	prism.points = points
	var obstacle := StaticBody3D.new(); obstacle.collision_layer = 1
	var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(1,0.001,1); collision.shape = box; obstacle.add_child(collision)
	a._live.add_child(obstacle); obstacle.global_position = Vector3(90,100.004,0)
	await t.frames(2)
	var candidate: Dictionary = provider._members(1.0/60.0).filter(func(m: Dictionary): return m.key == key)[0]
	candidate.from = Transform3D(Basis.IDENTITY,Vector3(90,100,0)); candidate.to = candidate.from; candidate.to.origin.y += 0.018
	provider.query_shapes[key] = [{"shape":prism,"transform":Transform3D.IDENTITY}]
	var blocked: bool = provider._obstructed([candidate])
	provider.query_shapes[key] = original
	t.check("continuous source translation catches a solid between discrete samples",true,blocked)
	t.check("controlled sweep query preserves the exact source checkpoint",true,provider.mechanism_checkpoint_current(checkpoint))
	t.observations.thin_sweep = {"travel_metres":0.018,"obstacle_offset_metres":0.004,"obstacle_thickness_metres":0.001,"blocked":blocked,"kind":"controlled query primitive against actual engine solid; original source collision unchanged"}
	obstacle.queue_free(); await t.frames(2)

func query_boundaries(t: RefCounted) -> void:
	var a: Node = t.shell.dungeon_assembly; var ticket: Dictionary = a._committed.ticket
	var source: Dictionary = a.mechanism_owner()._states["placement-00001/record-00304"]
	var current: Vector3 = source.node.global_transform*Vector3(-0.8,0.4,-0.6)
	var removed := Vector3(current.x,26.5,current.z)
	var ignored: Array[RID] = [t.shell.placement._actor.get_rid()]
	var former: Dictionary = a.geometry_ray(ticket,removed+Vector3.UP*0.2,removed-Vector3.UP*0.2,ignored)
	var actual: Dictionary = a.geometry_ray(ticket,current+Vector3.UP*0.2,current-Vector3.UP*0.2,ignored)
	t.check("source motion leaves no phantom lower deck",true,former.ok and not former.found)
	t.check("real current source blocks current sight query",true,actual.ok and actual.found and actual.record.record == "record-00304")
	var world: RefCounted = t.core.casting.world
	var context: Dictionary = world.context()
	t.check("actual current projectile context includes complete population",true,context.ok and context.poses.size() == 43)
	if context.ok:
		var old: Dictionary = world.sweep(context,t.core.player_actor,removed+Vector3.UP*0.2,removed-Vector3.UP*0.2,0.02)
		var now: Dictionary = world.sweep(context,t.core.player_actor,current+Vector3.UP*0.2,current-Vector3.UP*0.2,0.02)
		t.check("shared physical-arrow and magic sweep sees moved collision",true,not old.hit and now.hit and now.actor.is_empty())
	t.check("active moving source refuses a stationary climb grip",false,a.climb_surface(ticket,{"collider":source.body,"shape":0}).ok)

func eligible_rate(t: RefCounted) -> void:
	# Drive the existing host calendar/coordinator entry points explicitly; the
	# host's automatic loop is suspended only for these three controlled slices.
	t.host.set_physics_process(false)
	await t.resume_play()
	var loc: Node = t.shell.dungeon_assembly.mechanism_owner()
	var source: Dictionary = loc._states["placement-00001/record-00304"]
	var before: float = source.motion.elapsed
	t.core.gates.intended_rate = 0.0
	var held: Dictionary = t.shell.ground.physics_step(1.0/60.0)
	t.check("zero intended rate advances no source interval",true,held.get("rate_held",false) and source.motion.elapsed == before)
	t.core.gates.intended_rate = 0.5
	t.check("half-rate calendar interval admitted",true,t.shell.advance_calendar(1.0/60.0))
	var half: Dictionary = t.shell.ground.physics_step(1.0/60.0)
	t.check("half-rate source consumes exactly its eligible interval",true,half.ok and absf(source.motion.elapsed-before-1.0/120.0) < 0.000001)
	before = source.motion.elapsed
	t.core.gates.intended_rate = 1.0
	t.check("ordinary calendar interval admitted",true,t.shell.advance_calendar(1.0/60.0))
	var ordinary: Dictionary = t.shell.ground.physics_step(1.0/60.0)
	t.check("ordinary interval advances source once",true,ordinary.ok and absf(source.motion.elapsed-before-1.0/60.0) < 0.000001)
	t.shell.pause(); t.host.set_physics_process(true); await t.frames(2)

func occupancy(t: RefCounted) -> void:
	var loc: Node = t.shell.dungeon_assembly.mechanism_owner()
	var provider: RefCounted = loc.motion_provider
	var template: Dictionary = provider._members(1.0/60.0).filter(func(m: Dictionary): return m.key.ends_with("00304"))[0]
	var found := false
	var placement: Node = t.core.enemies.placement
	# Keep the earlier blocking regression on an explicit, synchronous
	# blocking proposal. The installed-policy course tests real publication.
	var passes: bool = loc.source_passes_enemies
	loc.source_passes_enemies = false
	for entry: Dictionary in placement._bodies.values():
		if not is_instance_valid(entry.node) or entry.node.collision_layer == 0: continue
		var m: Dictionary = template.duplicate(true)
		var shape: CapsuleShape3D = entry.node.get_child(0).shape
		m.from.origin = entry.node.global_position+Vector3.UP*(0.41-shape.height*0.5)-m.centre
		m.to = m.from; m.to.origin.y += 0.01
		if provider._obstructed([m]) and provider.obstruction.get("class") == "CharacterBody3D":
			found = true; t.observations.actual_npc_occupancy = {"actor":entry.get("actor","registered source NPC"),"probe":provider.obstruction.duplicate(true),"kind":"read-only translated source-mesh proposal against actual current NPC body"}; break
	loc.source_passes_enemies = passes
	t.check("actual registered NPC solid occupancy blocks blocking-policy query",true,found)
	var state: Dictionary = loc._states[template.key]
	var solid := RigidBody3D.new(); solid.freeze = true; solid.collision_layer = 1; solid.collision_mask = 1
	var collision := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3.ONE*0.2; collision.shape = box; solid.add_child(collision)
	t.shell.dungeon_assembly._live.add_child(solid)
	solid.global_position = state.node.global_transform*Vector3(-0.3,0.55,0.9)
	await t.resume_play(); await t.frames(35)
	t.check("actual rigid occupancy stops linked source motion",true,state.blocked and not state.motion.is_empty())
	var elapsed: float = state.motion.get("elapsed",-1.0)
	await t.frames(10)
	t.check("rigid wait does not accumulate deferred travel",elapsed,state.motion.get("elapsed",-2.0))
	solid.queue_free(); await t.frames(4)
	t.check("rigid clearance resumes the ordinary source",true,not state.blocked and state.motion.elapsed > elapsed)
	t.shell.pause(); await t.frames(2)

func cast(t: RefCounted, spell: String, sequence: int) -> bool:
	var settled: Dictionary = t.shell.ground.retry_activity()
	t.check("performed movement settles before ordinary cast "+spell,true,settled.ok)
	if not settled.ok: t.observations[spell] = settled; return false
	var listed: Dictionary = t.core.magic.browse(t.core.snapshot().session,t.core.player_actor)
	var selected := {}
	for entry: Dictionary in listed.get("entries",[]):
		if entry.spell == spell: selected = t.core.magic.capture(t.core.snapshot().session,t.core.player_actor,entry.id).intent; break
	var ready: Dictionary = t.core.casting.ready(t.core.magic,selected)
	t.check("actual source-mode spell readies "+spell,true,ready.ok)
	if not ready.ok: t.observations[spell] = ready; return false
	var request := {"session":t.core.snapshot().session,"actor":t.core.player_actor,"ready":t.core.casting.ready_context(t.core.snapshot().session,t.core.player_actor),"origin":"coordinator","sequence":sequence}
	var begun: Dictionary = t.core.casting.attempt(t.core.provider,request)
	t.check("actual source-mode cast starts "+spell,true,begun.ok)
	if not begun.ok: t.observations[spell] = begun; return false
	await t.frames(22)
	return true

func remove(t: RefCounted, effect: String, operation: String) -> void:
	var rows: Dictionary = t.core.timed_effects._states.get(t.core.player_actor,{})
	var ids: Array = rows.keys().filter(func(id: String): return rows[id].model.action == effect)
	if ids.is_empty(): return
	var request := {"session":t.core.snapshot().session,"actor":t.core.player_actor,"operation":operation,"ids":ids}
	t.check("mode source removal "+effect,true,t.core.timed_effects.remove_contributions(t.core.provider,request).ok)
	t.check("fulfilled mode removal releases "+effect,true,t.core.timed_effects.release_removal(t.core.provider,request).ok)

func modes(t: RefCounted, identity: Dictionary) -> void:
	await t.load_slot(identity)
	if t.shell.windows.top().get("window") == "pause": await t.resume_play()
	var loc: Node = t.shell.dungeon_assembly.mechanism_owner()
	var source: Dictionary = loc._states["placement-00001/record-00304"]
	var before: float = source.motion.elapsed
	if await cast(t,"starter-levitation",1):
		t.check("real levitation replaces grounded carriage","levitation",t.shell.placement.snapshot().physical.mode)
		t.check("levitation releases old relative support",true,t.shell.ground.mechanisms.attachment.is_empty())
		t.check("source continues during actual specialist flight",true,source.motion.elapsed > before)
		t.check("rising source physically pushes neutral hover without attachment",true,t.shell.ground.last.get("passive_displacement",Vector3.ZERO).y > 0.0 and t.shell.ground.mechanisms.attachment.is_empty())
		await remove(t,"levitation","lift-flight-end")
		await t.frames(12)
		t.check("flight loss revalidates current physical mode",true,t.shell.placement.snapshot().physical.mode != "levitation")
	await t.load_slot(identity)
	if t.shell.windows.top().get("window") == "pause": await t.resume_play()
	if await cast(t,"starter-slow-fall",1):
		var caps: Dictionary = preload("res://scripts/magic/traversal.gd").capabilities(t.core.timed_effects,t.core.player_actor)
		t.check("actual Slow Fall supplied to lift movement",true,caps.slow_fall)
		var practice: int = t.core.actors.projection(t.core.snapshot().session,t.core.player_actor).record.progression.practice.jumping
		t.key(KEY_SPACE,true); await t.frames(2); t.key(KEY_SPACE,false)
		t.check("Slow Fall retains its ordinary jump rejection",true,not t.shell.placement.air.airborne and t.core.actors.projection(t.core.snapshot().session,t.core.player_actor).record.progression.practice.jumping == practice)
		var origin: Vector3 = t.shell.placement.snapshot().position
		t.aim_at(origin+Vector3(-4,0.64,0)); await t.frames(1); t.key(KEY_W,true)
		for tick in 45:
			await t.host.get_tree().physics_frame
			if t.shell.placement.air.airborne: break
		t.key(KEY_W,false); await t.frames(20)
		t.check("Slow Fall walk-off uses real detached protected air",true,t.shell.placement.air.airborne and t.shell.placement.air.protections.has("@effect/slow-fall") and t.shell.ground.mechanisms.attachment.is_empty())
		t.check("Slow Fall retains its resolved descent cap beside moving source",true,t.shell.placement.air.velocity.y >= -float(caps.slow_fall_speed)-0.001)
		await remove(t,"slow-fall","lift-slow-fall-end")
		t.check("real dry PH does not invent a swimming context",false,t.shell.placement.traversal_water_context().swimming)

## Separate from the read-only proposals above. The visit fixture stages
## exact enemy starts, then uses the production motor and current capsules.
func separation(t, course: RefCounted, bat: String, thief: String, loc: Node) -> void:
	var c: RefCounted = t.core
	var move: Node = c.enemies.placement
	var slab: Dictionary = loc._states[course.SLAB]
	var door: Dictionary = loc._states[course.changed]
	var scope: String = c.gates.session
	var hold: int = c.gates.acquire("placement-check",scope,["simulation"])
	var saved: Dictionary = c.sensing._language.duplicate()
	c.sensing._language[thief] = "peace"
	var older: Vector3 = move._bodies[thief].node.global_position
	t.check("pacified population member retained",true,c.sensing.protects(thief,c.player_actor))
	t.check("ordinary door and wrong ticket never allow separation",true,not loc.permits_enemy_overlap(loc.ticket,door.body) and not loc.permits_enemy_overlap({},slab.body))
	var witness: Array[RID] = []
	t.check("no foreign exclusion",true,not move.exclude_enemies(scope,{},witness) and not move.exclude_enemies("previous",loc.ticket,witness) and witness.is_empty())
	var template: Dictionary = loc.motion_provider._members(1.0/60.0).filter(func(m): return m.key == course.SLAB)[0]
	template.to.origin.y += 0.018
	var peers: Array[RID] = [loc._states[course.SEAT].body.get_rid(),loc._states[course.LEVER].body.get_rid()]
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.05,2.0,1.1)
	collision.shape = box
	wall.add_child(collision)
	loc.assembly._live.add_child(wall)
	wall.global_position = Vector3(40.45,26.55,-25.16)
	await t.frames(2)
	t.observations.separation = {}
	for actor: String in [thief,bat]:
		var entry: Dictionary = move._bodies[actor]
		var motor: Node = entry.motor
		var old: Vector3 = entry.node.global_position
		var start := Vector3(41.68,25.61+float(motor._shape.shape.height)*0.5,-25.16)
		var surface: Dictionary = c.movement.profile(actor).value.surface
		var ground := actor == thief
		if not ground: start.y = 26.78
		course.position_enemy(t,actor,start)
		await t.frames(2)
		var q: PhysicsShapeQueryParameters3D = motor._query(motor._shape.shape,start,0.0)
		var space: PhysicsDirectSpaceState3D = entry.node.get_world_3d().direct_space_state
		var contacts: Array = space.intersect_shape(q,16)
		t.check("actual deck overlap "+actor,true,contacts.any(func(hit): return hit.collider == slab.body))
		t.check("current and Jolt enemy do not hold source "+actor,false,loc.motion_provider._obstructed([template],peers))
		var travel: Dictionary = motor.segment(start,Vector3.LEFT*0.68,surface,ground)
		var wall_test: Dictionary = motor.segment(start,Vector3.LEFT*1.9,surface,ground)
		t.observations.separation[actor] = {"start":start,"travel":travel,"wall":wall_test,"contacts":contacts.size()}
		t.check("unrelated wall stops escape "+actor,true,not wall_test.ok or wall_test.position.x > 40.75)
		t.check("separate through actual motor "+actor,true,travel.ok and travel.position.x < 41.11)
		if travel.ok:
			motor.perform(travel,surface)
			move._index_body(actor)
			var back: Dictionary = motor.segment(entry.node.global_position,Vector3.RIGHT*0.9,surface,ground)
			t.observations.separation[actor].back = back
			t.check("stationary deck solid on re-entry "+actor,true,not back.ok or back.position.x < 41.53)
		t.check("no retained exceptions "+actor,true,motor._separating.is_empty())
		course.position_enemy(t,actor,old)
	wall.free()
	# An older physics proxy and a newly published MOVE pose disagree.
	var p: Vector3 = c.placement.frame_position()
	var target := p+Vector3.UP*0.02
	var group := preload("res://scripts/move/source_mechanism_collision.gd")
	var upright := preload("res://scripts/move/mechanism_collision.gd")
	var members: Array = loc.motion_provider._members(1.0/60.0)
	course.position_enemy(t,thief,p+Vector3.DOWN*0.1)
	t.check("real rider constraint both providers",true,not group.route(c.placement,members,p,target,1.8,0.4,0.001) and not upright.route(c.placement,p,target,1.8,0.4,0.001,slab.body).ok)
	await t.frames(2)
	course.position_enemy(t,thief,Vector3(42.0,p.y,-25.12))
	t.check("old proxy cannot veto cleared rider",true,group.route(c.placement,members,p,target,1.8,0.4,0.001) and upright.route(c.placement,p,target,1.8,0.4,0.001,slab.body).ok)
	var panel_checked := false
	for panel: Dictionary in loc._states.values():
		if panel.ordinary or not panel.motion_definition.is_empty() or panel.action.kind != 8: continue
		var pose: Transform3D = loc._pose(panel,0.1)
		if loc._occupied(panel,pose): continue
		course.position_enemy(t,thief,panel.node.get_parent().global_transform*pose*panel.centre)
		await t.frames(2)
		t.check("secret rotation passes enemy",false,loc._occupied(panel,pose))
		loc.panel_passes_enemies = false
		t.check("blocking profile protects same panel",true,loc._occupied(panel,pose))
		loc.panel_passes_enemies = true
		panel_checked = true
		break
	t.check("actual qualified non-door panel",true,panel_checked)
	course.position_enemy(t,thief,door.node.get_parent().global_transform*door.base*door.centre)
	t.check("current occupant blocks ordinary door",true,loc._occupied(door,door.base))
	c.gates.release(hold,"placement-check")
	loc._begin(door)
	loc._physics_process(float(loc.profile.duration))
	t.observations.closure = {"pending":door.pending,"layer":door.body.collision_layer,"current":loc.registered_body(loc.ticket,door.body),"open":door.open,"elapsed":door.motion.get("elapsed"),"occupied":loc._occupied(door,door.base)}
	t.check("ordinary closure waits nonblocking",true,door.pending and door.body.collision_layer == 0 and loc.assembly.registered(loc.ticket))
	course.position_enemy(t,thief,older)
	c.sensing._language = saved
	await t.frames(4)
	t.check("cleared door becomes solid",true,not door.pending and not door.open and door.body.collision_layer == 1 and loc.assembly.registered(loc.ticket))

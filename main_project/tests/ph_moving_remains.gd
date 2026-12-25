extends "res://tests/ph_visit_checks.gd"
## Short controlled approach and death prerequisites. Keep the real visit,
## motion, settlement, arch, recovery and native owners throughout.
const SLAB := "placement-00001/record-00304"
const SEAT := "placement-00001/record-00303"
const LEVER := "placement-00001/record-00301"
var start_pose: Vector3
var start_serial: int
var start_doors := {}
var start_inventory := []
var start_actors := []

func observe_failure(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var p: Node = c.placement
	var scope: String = c.gates.session
	h.observations.rollback = {"geometry":not w.geometry(scope).is_empty(),"ground":p.ground_context(scope).ok,
		"frame":w.spatial.current(p),"pose":p.frame_position() == start_pose,"serial":p.placement_serial() == start_serial,
		"registered":p.assembly.registered(w._ticket),"residency":w.residency.ready(p.frame_position()-w.spatial.translation),
		"playable":w.playable(scope),"visit":w._state.visit.id,"area":w._state.area.kind,
		"provider_started":h.current_sample.has("prepare"),"joined":h.current_sample.has("reset"),
		"staged":not p.assembly._prepared.is_empty(),"phase":w.crossing.phase()}

func member(h, archetype: String) -> String:
	for source: Dictionary in h.core.world.population.state.sources.values():
		if source.archetype == archetype and source.status == "assigned": return source.actor
	return ""

func position_enemy(h, id: String, centre: Vector3) -> void:
	var p: Node = h.core.enemies.placement
	var entry: Dictionary = p._bodies[id]
	entry.node.global_position = centre
	entry.node.force_update_transform()
	entry.position = centre
	p._index_body(id)
	p._invalidate_pose(id)

func play(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var scope: String = c.gates.session
	var a: Node = c.placement.assembly
	var loc: Node = a.mechanism_owner()
	var bat := member(h,"dungeon-bat")
	var setup_ok: bool = loc != null and loc._states.has_all([SLAB,SEAT,LEVER]) and c.enemies.placement._bodies.has(bat) and h._door().ok
	h.check("live chain, bat and arch",true,setup_ok)
	if not setup_ok: return
	if h.stage not in ["remains-closed","remains-control"] and not await open_door(h): return
	if h.stage == "remains-settled": registration(h,loc)
	if h.stage in ["remains-ride","remains-block","remains-loose","remains-motion"]:
		await ride(h,bat)
		return
	var near: bool = await h._approach() and await h._aim_door()
	h.check("targetable exit arch",true,near)
	if not near: return
	if h.stage == "remains-loss":
		await h._lost_source()
		h.check("rollback stopped at original geometry",true,not h.outcomes.is_empty() and h.outcomes.back().get("rollback") == "geometry" and h.outcomes.back().reason == "cancelled")
		return
	if h.stage == "remains-unsafe":
		await h.activate_door()
		for frame in 1200:
			if not h.outcomes.is_empty(): break
			await h.host.get_tree().process_frame
		h.check("one committed boundary then lost destination",true,h.boundaries.size() == 1 and h.outcomes.size() == 1 and h.outcomes[0].get("recovery",false) and h.outcomes[0].reason == "Lost destination before control release.")
		await h.confirm_lost_source(false)
		return
	var pending: bool = h.stage not in ["remains-settled","remains-control"]
	if h.stage == "remains-control":
		var entry: Dictionary = c.enemies.placement._bodies[bat]
		var old: Vector3 = entry.node.global_position
		var height: float = entry.motor._shape.shape.height
		position_enemy(h,bat,Vector3(42.04,26.505+height*0.5,-25.2))
		var bridge: RefCounted = loc.motion_provider
		var proposal: Dictionary = bridge._members(1.0/60.0).filter(func(s): return s.key == SLAB)[0]
		proposal.to.origin.y += 0.018
		var peers: Array[RID] = [loc._states[SEAT].body.get_rid(),loc._states[LEVER].body.get_rid()]
		h.observations.bat_blocks = bridge._obstructed([proposal],peers)
		h.observations.bat_witness = bridge.obstruction.duplicate(true)
		h.check("stock current bat clears source",false,h.observations.bat_blocks)
		position_enemy(h,bat,old)
	subject = bat if h.stage == "remains-open" else member(h,"dungeon-thief")
	if subject == bat:
		var point := Vector3(42.04,27.08,-25.2)
		position_enemy(h,bat,point)
		var space: PhysicsDirectSpaceState3D = a.placement_space(w._ticket)
		var ray := PhysicsRayQueryParameters3D.create(point,point+Vector3.DOWN*1.4)
		ray.exclude = [c.enemies.placement._bodies[bat].node.get_rid()]
		var hit := space.intersect_ray(ray)
		var surface: Dictionary = a.attack_surface(w._ticket,hit)
		h.observations.support = {"actor":bat,"body":hit.collider.get_class(),"surface":surface,"position":hit.position,
			"branch":a.corpse_support(w._ticket,hit).get("kind","allowed")}
		h.check("actual slab under bat",true,hit.collider == loc._states[SLAB].body)
		if hit.collider != loc._states[SLAB].body: return
	c.corpses.faults.before_ready = pending
	if not lethal(h,subject): return
	await h.frames(5)
	remains = c.corpses.projection(scope,subject)
	h.observations.remains = {"reason":remains.reason,"pose":remains.source.pose,"ready":remains.ready}
	h.check("selected pending or ready remains",not pending,remains.ready)
	h.check("prepared on expected kind of support","source-lift-v1" if subject == bat else "original-static-geometry-v1",remains.placement.get("support",{}).get("policy"))
	if not h.result().ok: return
	# Keep both an ordinary floor death and a high lift death in one visit.
	# A retained dungeon sprite at the deck's Y is in the exterior sky.
	if h.stage == "remains-settled":
		position_enemy(h,bat,Vector3(42.04,27.08,-25.2))
		if not lethal(h,bat): return
		await h.frames(5)
		var deck: Dictionary = c.corpses.projection(scope,bat)
		h.check("second death settled on deck",true,deck.get("ready",false) and Lift.attached(deck.placement))
		if not h.result().ok: return
	var art: Node3D = h.shell.corpse_visuals
	var markers := {}
	for death: Dictionary in c.corpses.presentation_roster(scope):
		var root: Node3D = art.instances.get(death.actor,{}).get("root")
		h.check("visible visit marker "+death.actor,true,is_instance_valid(root) and root.is_visible_in_tree() and art.instances[death.actor].corpse == death.corpse)
		if not h.result().ok: return
		markers[death.actor] = weakref(root)
	h.check("expected active markers",2 if h.stage == "remains-settled" else 1,markers.size())
	if not h.result().ok: return
	var old_point: Vector3 = art.instances[bat if markers.has(bat) else subject].root.global_position
	h.observations.departing_art = {"nodes":art.get_child_count(),"point":old_point}
	start_pose = c.placement.frame_position()
	start_serial = c.placement.placement_serial()
	start_doors = loc.snapshot()
	start_inventory = c.items.collections._records(c.interactions._context.inventory).duplicate(true)
	start_actors = c.enemies._residents.keys()
	if not pending: w.visit.faults.exit = true
	var resumed: bool = await h._cross("exit",false)
	h.check("recoverable source resumes",true,resumed)
	if not resumed: return
	w.visit.faults.clear()
	for actor: String in markers:
		var original: Node3D = markers[actor].get_ref()
		h.check("refusal keeps original marker "+actor,true,is_instance_valid(original) and art.instances.get(actor,{}).get("root") == original and original.is_visible_in_tree())
	h.check("provider starts only past preflight",not pending,h.observations.rollback.provider_started)
	h.check("placement only after preflight",not pending,h.observations.rollback.joined)
	h.check("covered source and time unchanged",true,h.observations.rollback.playable and h.observations.rollback.pose and h.observations.rollback.serial and h.outcomes.back().time == h.samples.back().time)
	h.check("unchanged doors, inventory and actors",true,start_doors == loc.snapshot() and start_inventory == c.items.collections._records(c.interactions._context.inventory) and start_actors == c.enemies._residents.keys())
	h.check("play and input released",true,c.gates.gameplay_input() and w.visit._pending.is_empty() and not w.crossing.busy())
	if pending:
		h.check("correct refusal","Finish actor and corpse work before crossing.",h.outcomes.back().reason)
		c.corpses.faults.clear()
		h.shell.pause()
		h.shell.render()
		if h.rendered: await h.capture(h.host,"retry-remains")
		if not h.select_control("Retry remains preparation"): return
		await h.frames(3)
		h.check("same death settled by pause retry",true,c.corpses.projection(scope,subject).ready and c.corpses.projection(scope,subject).corpse == remains.corpse)
		if not h.select_control("Resume"): return
		await h.frames(4)
	if not h.result().ok or not await h._cross("exit"): return
	h.check("released visit deaths",true,c.corpses._deaths.is_empty())
	h.observations.exterior_art = {"nodes":art.get_child_count(),"instances":art.instances.size(),"notices":art.notices.size(),"roster":c.corpses.presentation_roster(scope).size()}
	if not await h._walk_outside(): return
	if h.rendered and markers.has(bat):
		# Step clear of the tree between the arch and the old lift position.
		var start: Vector3 = c.placement.frame_position()+Vector3.UP*0.1
		var step := Vector3(1.25,0,1.25)
		var clear: bool = await h.walk_path([start+step,start+step*2,start+step*3])
		h.check("clear deck sightline from the meadow",true,clear)
		if not clear: return
		h.observations.meadow_view = c.placement.frame_position()
		h.aim(old_point-Vector3.UP*5.0)
		await h.frames(3)
		await h.capture(h.host,"exterior-deck-sightline")
		h.check("back to the arch",true,await h.walk_path([start+step*2,start+step,start]))
	h.check("departed sprites freed",true,markers.values().all(func(ref): return ref.get_ref() == null) and art.get_child_count() == 0 and art.instances.is_empty() and art.notices.is_empty())
	if not h.result().ok: return
	if not await h._cross("enter"): return
	h.check("one fresh visit, retired remains",true,h.boundaries.size() == 2 and c.corpses._deaths.is_empty())
	h.check("fresh visit has no earlier markers",true,art.get_child_count() == 0 and art.instances.is_empty() and art.notices.is_empty())

const C = preload("res://scripts/save/native_context.gd")
const Equal = preload("res://scripts/data/actor_input_formats.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Lift = preload("res://scripts/move/moving_remains.gd")
var notes := []

func patch(h, path: String, domain: String, resource: String, id: String, value: Dictionary) -> void:
	h.write(h.host.controller.mods.root.path_join(path),JSON.stringify({"domain":domain,"path":resource,"operation":"patch","entries":[{"id":id,"value":value}]}))

func install(h, _fixture: Dictionary) -> bool:
	if h.stage in ["remains-ride","remains-loose"]:
		var weapon := {"id":"weapon","mode":"fixed","profile":"dfu-item-118","parameters":{"category":"weapon","material":"iron","body":"male-human","style":"0","quantity":1},"equipped":false,"required":true}
		patch(h,"Overrides/bat-possession.json","npc.archetypes","catalog","dungeon-bat-loadout",{"entries":[weapon]})
	if h.stage in ["remains-loose","remains-block","remains-review"]:
		var package: Dictionary = h.manifest("lift.block")
		package.content = ["policy.json","travel.json"]
		package.capabilities = ["data.mechanism-motion-v1","data.nonmagical-mechanisms-v1"]
		h.write(h.host.controller.mods.root.path_join("Mods/Block/mod.json"),JSON.stringify(package))
		patch(h,"Mods/Block/policy.json","move.mechanism","policy","source-lift",{"enemy_obstruction":"block"})
		patch(h,"Mods/Block/travel.json","loc.mechanisms","layouts","privateers-hold",{"secret_edits":{
			SLAB:{"motion":{"duration":6.5}},SEAT:{"motion":{"duration":6.5}},LEVER:{"motion":{"label":"Clockwork control"}}}})
		h.host.controller.mods.rescan()
		if not h.host.controller.mods.rows().any(func(r): return r.id == "lift.block" and r.enabled): h.host.controller.mods.edit("lift.block","toggle")
	if h.stage == "remains-loose":
		patch(h,"Overrides/passage.json","move.mechanism","policy","source-lift",{"enemy_obstruction":"pass"})
		patch(h,"Overrides/remains.json","combat.corpses","profiles","dungeon-bat",{"height":0.12,"target_center_height":0.33,"drop":2.0})
	h.host.controller.mods.rescan()
	if h.stage == "remains-review": return review(h,_fixture)
	return true

func bats(h) -> Array:
	var result := []
	for source: Dictionary in h.core.world.population.state.sources.values():
		if source.archetype == "dungeon-bat" and source.status == "assigned": result.append(source.actor)
	return result

func ride(h, bat: String) -> void:
	var c: RefCounted = h.core
	var a: Node = c.placement.assembly
	var loc: Node = a.mechanism_owner()
	var slab: Dictionary = loc._states[SLAB]
	var lever: Dictionary = loc._states[LEVER]
	var passes: bool = h.stage != "remains-block"
	var scope: String = c.gates.session
	var roster := bats(h)
	h.observations.bats = roster
	var policy: Dictionary = a.registry.query("move.mechanism","policy","source-lift").record
	h.observations.policy = policy.fields.enemy_obstruction
	h.check("live policy contributor",{"remains-loose":"@loose","remains-block":"lift.block"}.get(h.stage,"@shipped/mechanism-motion-v1"),policy.fields.enemy_obstruction.provider)
	h.check("session lock refuses edits",true,h.host.controller.mods.locked and not h.host.controller.mods.edit("lift.block","toggle").ok)
	h.check("actual motion and inherited panel policy",[passes,passes],[loc.source_passes_enemies,loc.panel_passes_enemies])
	h.check("original or composed duration",6.5 if h.stage in ["remains-block","remains-loose"] else 5.2,slab.motion_definition.duration)
	var static_actor := ""
	if h.stage == "remains-ride":
		static_actor = member(h,"dungeon-thief")
		if not lethal(h,static_actor): return
		await h.frames(5)
		var ground: Dictionary = c.corpses.projection(scope,static_actor)
		h.check("ordinary static control ready",true,ground.ready and ground.placement.support.policy == "original-static-geometry-v1")
		if not h.result().ok: return
	var approached: bool = await h._approach(false,Vector3(42.2,27.41,-26.59))
	h.check("checked lower lift placement",true,approached)
	if not approached: return
	if h.stage == "remains-motion":
		await preload("res://tests/ph_lift_physics_cases.gd").new().separation(h,self,bat,member(h,"dungeon-thief"),loc)
		if not h.result().ok: return
	h.aim(lever.node.global_transform*lever.centre)
	await h.frames(3)
	var target: Dictionary = c.interactions.target().get("target",{})
	h.observations.lever = {"target":target.get("id"),"pos":c.placement.snapshot().position,"expected":lever.id,"attachment":h.shell.ground.mechanisms.attachment}
	var contact: Dictionary = preload("res://scripts/move/source_support_native.gd").capture(c.placement,h.shell.ground)
	h.observations.lever.contact = contact
	h.check("lever sight and real rider",true,target.get("id") == lever.id and contact.get("state",{}).get("attachment",{}).get("key") == SLAB)
	if not h.result().ok: return
	var idle: float = slab.body.global_position.y
	var old: Vector3 = c.enemies.placement._bodies[bat].node.global_position
	var start := Vector3(42.08,idle+1.38,-25.16)
	position_enemy(h,bat,start)
	var health: int = c.actors.vital_projection(scope,bat).current.health
	loc.status.connect(func(_key,msg): notes.append(msg))
	await h.activate_door(KEY_3)
	h.check("real lever control starts chain",true,loc.chains.size() == 1 and not slab.motion.is_empty())
	if slab.motion.is_empty(): return
	h.begin_cost_sample()
	for step in 24:
		await h.host.get_tree().physics_frame
		if slab.blocked: break
	h.finish_cost_sample("one_bat")
	h.observations.first = {"advance":slab.body.global_position.y-idle,"bat":c.enemies.placement._bodies[bat].node.global_position,
		"probe":loc.motion_provider.obstruction,"blocked":slab.blocked,"rider":c.placement.frame_position(),"cues":notes.duplicate()}
	h.check("bat obstruction matches winner",not passes,slab.blocked)
	h.check("no automatic damage",health,c.actors.vital_projection(scope,bat).current.health)
	if not passes:
		h.check("blocked cue emitted",true,not notes.is_empty())
		position_enemy(h,bat,old)
		await h.frames(6)
		h.check("blocking policy resumes on clearance",true,not slab.blocked and slab.motion.elapsed > 0)
		return
	h.check("rider and source advance without blocked cue",true,notes.is_empty() and slab.body.global_position.y-idle > 0.2 and c.placement.frame_position().y > 27.6)
	if not h.result().ok: return
	if h.stage == "remains-motion":
		await motion(h,loc,slab,lever,roster)
		return
	# Actual capsule/deck overlap, with the bat centre already inside the slab.
	position_enemy(h,bat,Vector3(42.08,slab.body.global_position.y+0.22,-25.16))
	subject = bat
	if not lethal(h,bat): return
	await h.frames(5)
	remains = c.corpses.projection(scope,bat)
	h.observations.bat_death = {"ready":remains.ready,"reason":remains.reason,"placement":remains.placement,"pose":remains.source.pose}
	h.check("intersecting bat on same moving member",true,remains.ready and Lift.attached(remains.placement) and remains.placement.correction_metres < 0)
	if not h.result().ok: return
	var rows: Array = c.items.collections._records(remains.container)
	h.check("controlled single real weapon",true,rows.size() == 1 and rows[0].kind == "weapon")
	if rows.size() != 1: return
	if h.stage == "remains-loose":
		# Real travel must exceed this winning profile's original drop bound.
		await h.frames(150)
		var advanced: Dictionary = c.corpses.projection(scope,bat)
		h.check("changed corpse and independent travel",true,advanced.policy.height == 0.12 and advanced.policy.target_center_height == 0.33 and advanced.policy.drop == 2.0 and advanced.placement.position[1]-remains.placement.position[1] > advanced.policy.drop)
		if not h.result().ok: return
	var live := ""
	if roster.size() > 1:
		live = roster[1]
		if h.stage == "remains-loose": position_enemy(h,live,Vector3(42.12,slab.body.global_position.y+0.47,-24.33))
	var before: Dictionary = c.corpses.projection(scope,bat)
	h.aim(C.unpack(before.placement.position)+Vector3.UP*0.28)
	await h.frames(2)
	var stale: Dictionary = c.interactions.target().get("target",{})
	h.check("moving corpse ray",true,stale.get("id") == before.corpse and c.interactions._current(stale))
	if h.rendered: await h.capture(h.host,"moving-body")
	await h.frames(4)
	h.check("old ray already stale",false,c.interactions._current(stale))
	if not h.result().ok: return
	h.check("second live enemy",true,not live.is_empty())
	if h.stage == "remains-ride":
		var at: Vector3 = C.unpack(c.corpses.projection(scope,bat).placement.position)
		at.y = c.placement.frame_position().y
		var walked: bool = await h.walk_path([at],0.06)
		await h.frames(3)
		if walked and not stands_on_body(h,bat):
			at.y = c.placement.frame_position().y
			walked = await h.walk_path([at],0.04)
			await h.frames(2)
		var standing := stands_on_body(h,bat)
		h.observations.footing = {"walked":walked,"overlap":standing,"centre":c.placement.frame_position(),"marker":c.corpses.projection(scope,bat).placement.position,"player":c.placement.snapshot().shape}
		h.check("walk onto nonblocking remains",true,walked and standing)
		if not h.result().ok: return
	if live.is_empty() or not await h.wait_for_attack("moving_save"): return
	position_enemy(h,live,Vector3(42.12,slab.body.global_position.y+0.47,-24.33))
	var identity: Dictionary = await h.save_named("Lift remains")
	h.check("committed generation selected",true,not identity.is_empty())
	if identity.is_empty(): return
	var movement: Dictionary = c.placement.persistence.capture_records(c.provider,scope)
	var native: Dictionary = c.corpses.persistence.capture_records(c.provider,scope)
	h.check("native payloads settled",true,movement.ok and native.ok)
	if not movement.ok or not native.ok: return
	h.check("static door open and motion unfinished",true,loc._states[changed].open and not slab.motion.is_empty())
	var fact: Dictionary = native.payload.deaths[bat]
	check_support(h,loc,native.payload)
	if not h.result().ok: return
	h.expected = {"mode":h.stage,"identity":identity,"subject":bat,"live":live,"door":changed,"item":rows[0].id,
		"placement":fact.placement,"corpse":fact.corpse,"container":fact.container,"loc":loc.snapshot(),"player":movement.payload.player.position}
	h.expected.live_pose = movement.payload.npcs[live].position
	if not static_actor.is_empty():
		h.expected.fixed = {"actor":static_actor,"placement":native.payload.deaths[static_actor].placement}
	overlap_witness(h,loc,live)
	h.write(h.sandbox.path_join("crossing.json"),JSON.stringify(Plain.normalize(h.expected.duplicate(true)),"",true,true))
	await h.resume_play()

func read_back(h) -> void:
	var c: RefCounted = h.core
	var expected: Dictionary = h.expected
	var hold := [0]
	var fence := func(_old: Dictionary, state: Dictionary, _reason: String):
		if state.ready and hold[0] == 0: hold[0] = c.gates.acquire("remains-observe",state.session,["simulation","input"])
	c.state_changed.connect(fence)
	await h.load_slot(expected.identity)
	c.state_changed.disconnect(fence)
	h.check("stock Load Game revealed",true,c.snapshot().ready)
	if not c.snapshot().ready:
		h.observations.refusal = c._receipts.get(c.last_intent.id,{})
		return
	h.player = c.saves.current_character()
	var scope: String = c.gates.session
	var loc: Node = c.placement.assembly.mechanism_owner()
	var slab: Dictionary = loc._states[SLAB]
	subject = expected.subject
	remains = c.corpses.projection(scope,subject)
	h.check("identical member, motion and open door",true,Equal.equal_input(expected.loc,loc.snapshot()) and loc._states[expected.door].open)
	h.check("exact attachment",true,remains.corpse == expected.corpse and remains.container == expected.container and Equal.equal_input(expected.placement,C.geometry_records(remains.placement,scope,c.items.definitions.content_ticket())))
	if expected.mode=="remains-ride":
		var parked: Dictionary = remains.duplicate(true)
		parked.placement.support.visit = "expired"
		parked.placement.support.ticket = {}
		parked.placement.position[1] += 1.0
		var rebound: Dictionary = c.corpses.return_placement(parked,loc.ticket)
		h.check("same lift reprojects with fresh ticket",true,Equal.equal_input(rebound,remains.placement))
		parked.placement.support.definition += "-changed"
		h.check("changed lift rejected",true,c.corpses.return_placement(parked,loc.ticket).is_empty())
	h.check("same rider position",true,c.placement.frame_position().distance_to(C.unpack(expected.player)) < 0.0001)
	if expected.has("fixed"):
		var fixed: Dictionary = c.corpses.projection(scope,expected.fixed.actor)
		h.check("same static support and position",true,fixed.ready and Equal.equal_input(expected.fixed.placement,C.geometry_records(fixed.placement,scope,c.items.definitions.content_ticket())))
	if expected.live != "":
		overlap_witness(h,loc,expected.live)
		h.check("same overlapping live capsule",true,c.enemies.placement._bodies[expected.live].node.global_position.distance_to(C.unpack(expected.live_pose)) < 0.0001)
	c.gates.release(hold[0],"remains-observe")
	if not h.result().ok: return
	var start_y: float = slab.body.global_position.y
	if expected.mode == "remains-ride":
		h.check("still standing over remains",true,stands_on_body(h,subject))
		var backed: bool = await h.walk_path([Vector3(42.2,c.placement.frame_position().y,-26.59)],0.07)
		h.check("step away to aim after load",true,backed)
		if not h.result().ok: return
	await h.frames(35)
	var current: Dictionary = c.corpses.projection(scope,subject)
	var point := C.unpack(current.placement.position)
	var distance: float = slab.body.global_position.y-start_y
	h.observations.advance = distance
	h.check("body follows second position",true,distance > 0.25 and absf(point.y-C.unpack(remains.placement.position).y-distance) < 0.0001)
	h.aim(point+Vector3.UP*0.28)
	await h.frames(3)
	var hit: Dictionary = c.interactions.target().get("target",{})
	var area: Area3D = h.shell.interaction_targets.instances.get(remains.corpse)
	var actual: Dictionary = c.corpses.projection(scope,subject)
	var eye: Vector3 = h.shell.view.combat_aim(scope).origin
	var seen: Dictionary = c.interactions._bindings.get(remains.corpse,{})
	h.observations.restored_target = {"hit":hit,"eye":eye,"point":actual.placement.position,"area":area.global_position if area else null,"binding":seen.get("position"),"art":h.shell.corpse_visuals.instances.get(subject,{}).get("root").global_position if h.shell.corpse_visuals.instances.has(subject) else null,"distance":eye.distance_to(C.unpack(actual.placement.position)),"status":c.corpses.target_status(scope,subject),"bat":c.enemies.placement._bodies[expected.live].node.global_position if expected.live != "" else null}
	if not hit.is_empty() and not c.interactions._current(hit):
		var physics: Dictionary = c.interactions._physics()
		var sight := PhysicsRayQueryParameters3D.create(eye,area.global_position,0xFFFFFFFF & ~c.interactions.TARGET_LAYER,physics.exclude)
		var obstruction: Dictionary = physics.space.intersect_ray(sight)
		h.observations.los = {"position":obstruction.get("position"),"bat":expected.live != "" and obstruction.get("collider") == c.enemies.placement._bodies[expected.live].node}
	var utility: Dictionary = c.corpses.utility_subjects(scope,loc.ticket)
	var roots: Dictionary = h.shell.corpse_visuals.instances
	var visual: Node3D = roots[subject].root if roots.has(subject) else null
	var base := C.unpack(actual.placement.position)
	h.check("body art, area, registered target and detector agree",true,area != null and visual != null and visual.global_position.is_equal_approx(base) and area.global_position.is_equal_approx(seen.position) and utility.ok and utility.subjects.any(func(s): return s.id == remains.corpse and s.position == base))
	if not h.result().ok: return
	# A restored, living bat can be in front of the centre of the body.
	# Use the real ray after the lift moves clear, never exclude the bat.
	for i in 145:
		if hit.get("id") == remains.corpse and c.interactions._current(hit): break
		await h.host.get_tree().physics_frame
		h.aim(area.global_position)
		hit = c.interactions.target().get("target",{})
	h.check("live body at current ray",true,hit.get("id") == remains.corpse and c.interactions._current(hit))
	if h.rendered and h.result().ok:
		var frozen: int = c.gates.acquire("target-capture",scope,["simulation"])
		await h.capture(h.host,"restored-body")
		c.gates.release(frozen,"target-capture")
	if not h.result().ok: return
	await h.activate_door()
	var ui: RefCounted = h.shell.inventory_view
	h.check("ordinary Grab opens carried loot",true,ui.active())
	if not ui.active(): return
	if h.rendered: await h.capture(h.host,"moving-loot")
	var rows: Array = c.items.collections._records(remains.container)
	h.check("same weapon identity",true,rows.size() == 1 and Equal.equal_input(rows[0].id,expected.item))
	if rows.size() != 1: return
	var captured: Dictionary = ui._capture(rows[0],ui.context.remote)
	var taken: Dictionary = ui.activate(captured,int(rows[0].quantity))
	h.check("Take exactly once",true,taken.ok and not ui.activate(captured,int(rows[0].quantity)).ok and c.items.collections._records(remains.container).is_empty())
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	ui.close()
	await h.frames(2)
	var empty: Dictionary = c.corpses.utility_subjects(scope,loc.ticket)
	h.check("empty marker retained, no treasure",true,c.corpses.target_status(scope,subject).ready and h.shell.interaction_targets.instances.has(remains.corpse) and empty.ok and not empty.subjects.any(func(s): return s.id == remains.corpse))
	for i in 500:
		if slab.motion.is_empty(): break
		await h.host.get_tree().physics_frame
	h.check("actual top stop reached",true,slab.open and slab.motion.is_empty())
	if not h.result().ok: return
	var landed: bool = await h.walk_path([Vector3(42.2,33.01,-26.7),Vector3(43.2,33.01,-26.7),Vector3(44.1,33.01,-26.7),Vector3(45,32.92,-26.7),Vector3(46,32.92,-26.7)],0.08)
	await h.frames(5)
	h.check("walk off the raised lift",true,landed and h.shell.ground.mechanisms.attachment.is_empty())
	if not h.result().ok: return
	var arch: bool = await h._approach()
	h.check("restored player can approach arch",true,arch)
	if not arch or not await h._cross("exit"): return
	h.check("one boundary and no active attached body",true,h.boundaries.size() == 1 and c.corpses._attached.is_empty() and not h.shell.interaction_targets.instances.has(remains.corpse))
	if h.rendered: await h.capture(h.host,"exterior-control")
	if not await h._walk_outside() or not await h._cross("enter"): return
	var items: Array = c.items.collections._records(c.interactions._context.inventory)
	h.check("one item on fresh visit",true,h.boundaries.size() == 2 and c.corpses._deaths.is_empty() and items.filter(func(r): return Equal.equal_input(expected.item,r.id)).size() == 1)


func review(h, fixture: Dictionary) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var reader := preload("res://tests/ph_lift_mod_cases.gd").new()
	reader.validation_classic = preload("res://scripts/data/classic_access.gd").new()
	var source: Dictionary = reader.validation_classic.prepare(fixture.classic_source)
	var active: bool = source.ok and reader.validation_classic.activate(source).ok
	h.check("real classic reader",true,active)
	if not active: return false
	var registry := reader.feature_registry()
	var first: Dictionary = registry.prepare(mods,false)
	h.check("installed policy admitted",true,first.ok)
	if not first.ok:
		h.observations.rejection = first
		return false
	var domains := ["move.mechanism","loc.mechanisms"]
	var resource := "move.mechanism:policy"
	var initial: Dictionary = registry.candidate_domains(first.ticket,domains).resources[resource].records["source-lift"]
	h.check("installed provenance and inherited carry",["block","lift.block","@shipped/mechanism-motion-v1"],[initial.value.enemy_obstruction,initial.fields.enemy_obstruction.provider,initial.fields.carry.provider])
	var legacy: Dictionary = initial.value.duplicate(true)
	legacy.erase("enemy_obstruction")
	var rules := preload("res://scripts/data/mechanism_policy.gd")
	h.check("v1 omission equals default fingerprint",true,rules.reason(legacy).is_empty() and rules.compatibility(legacy.merged({"enemy_obstruction":"pass"})) == legacy and rules.compatibility(initial.value) != legacy)
	var loose := "Overrides/passage.json"
	patch(h,loose,"move.mechanism","policy","source-lift",{"enemy_obstruction":"pass"})
	mods.rescan()
	var again: Dictionary = registry.prepare(mods,false)
	h.check("stale candidate ticket rejected",false,registry.candidate_domains(first.ticket,domains).ok)
	h.check("disk edit requires restart",true,again.ok and registry.candidate_domains(again.ticket,domains).resources[resource].records["source-lift"].value.enemy_obstruction == "block")
	registry.dispose()
	for invalid in [{"enemy_obstruction":true},{"enemy_obstruction":"skip"},{"enemy_obstruction":null},{"unknown":1},{"enemy_obstruction":"inherit"}]:
		patch(h,loose,"move.mechanism","policy","source-lift",invalid)
		reject_bad(h,reader,str(invalid))
	patch(h,loose,"move.mechanism","policy","source-lift",{"enemy_obstruction":"pass"})
	patch(h,"Overrides/panels.json","loc.mechanisms","profiles","ordinary",{"panel_enemy_obstruction":"maybe"})
	reject_bad(h,reader,"panel")
	patch(h,"Overrides/panels.json","loc.mechanisms","profiles","ordinary",{"panel_enemy_obstruction":"block"})
	patch(h,"Overrides/tolerance.json","move.mechanism","policy","source-lift",{"compression_metres":0.002})
	mods.rescan()
	var restarted := reader.feature_registry()
	var final: Dictionary = restarted.prepare(mods,false)
	h.check("restart after correction",true,final.ok)
	if final.ok:
		var data: Dictionary = restarted.candidate_domains(final.ticket,domains).resources
		var row: Dictionary = data[resource].records["source-lift"]
		h.check("independent loose winners",["pass","@loose","passage.json",0.002,"tolerance.json","block"],[row.value.enemy_obstruction,row.fields.enemy_obstruction.provider,row.fields.enemy_obstruction.file,row.value.compression_metres,row.fields.compression_metres.file,data["loc.mechanisms:profiles"].records.ordinary.value.panel_enemy_obstruction])
		h.check("other package edits survive",6.5,reader.motion(data["loc.mechanisms:layouts"].records["privateers-hold"].value,"00304").duration)
	else: h.observations.rejection = final
	restarted.dispose()
	# A bad installed edit cannot be laundered by a later loose winner.
	patch(h,"Mods/Block/policy.json","move.mechanism","policy","source-lift",{"enemy_obstruction":"invalid"})
	reject_bad(h,reader,"package")
	h.write(mods.root.path_join("Mods/Block/policy.json"),JSON.stringify({"domain":"move.mechanism","path":"policy","operation":"replace","entries":[{"id":"source-lift","value":legacy}]}))
	mods.rescan()
	var compatible := reader.feature_registry()
	var published: Dictionary = compatible.prepare(mods,false)
	h.check("nine-field installed v1 replacement still composes",true,published.ok)
	if published.ok:
		var effective: Dictionary = compatible.candidate_domains(published.ticket,domains).resources[resource].records["source-lift"]
		h.check("earlier legacy contributor and later fields",["lift.block","@loose","@loose"],[effective.fields.carry.provider,effective.fields.enemy_obstruction.provider,effective.fields.compression_metres.provider])
	compatible.dispose()
	reader.validation_classic.dispose()
	return h.result().ok

func reject_bad(h, reader: RefCounted, label: String) -> void:
	h.host.controller.mods.rescan()
	var isolated: RefCounted = reader.feature_registry()
	var candidate: Dictionary = isolated.prepare(h.host.controller.mods,false)
	h.check("malformed cannot publish "+label,true,not candidate.ok and isolated.active(false).is_empty() and not isolated.candidate_domains(candidate.get("ticket",-1),["move.mechanism"]).ok)
	var issue: Dictionary = candidate.get("issues",[{}])[0] if not candidate.get("issues",[]).is_empty() else {}
	var provider: Dictionary = issue.get("provider",{})
	h.check("invalid contribution attributed "+label,["lift.block" if label == "package" else "@loose",{"package":"policy.json","panel":"panels.json"}.get(label,"passage.json")],[provider.get("provider"),provider.get("file")])
	if label in ["panel","package"]: h.observations["bad_"+label] = {"file":provider.get("file"),"provider":provider.get("provider"),"reason":issue.get("reason")}
	isolated.dispose()

func check_support(h, loc: Node, payload: Dictionary) -> void:
	var c: RefCounted = h.core
	var save: RefCounted = c.corpses.persistence
	var native: RefCounted = loc.assembly.mechanism_native_owner()
	var layout: Dictionary = loc.snapshot()
	var prepared: Dictionary = native.source_geometry(layout)
	var valid: Dictionary = payload.deaths[subject]
	h.check("prepared LOC and corpse match",true,prepared.ok and save.save_validate(payload).ok and save._support_link(valid,layout,prepared.geometry))
	if not h.result().ok: return
	for field in ["member","visit","definition","record","local_point"]:
		var bad := valid.duplicate(true)
		bad.placement.support[field] = {"member":LEVER,"visit":"expired","definition":"old","record":{},"local_point":[0,0,0]}[field]
		h.check("refuse detached "+field,false,save._support_link(bad,layout,prepared.geometry))
	var wrong := payload.duplicate(true)
	wrong.deaths[subject].placement.support.ticket = {"layout":"retired"}
	h.check("stale support ticket rejected",false,save.save_validate(wrong).ok)
	wrong = payload.duplicate(true)
	wrong.deaths[subject].placement.correction_metres = -20.0
	h.check("forged correction rejected",false,save.save_validate(wrong).ok)
	var actual: Dictionary = c.corpses.projection(c.gates.session,subject)
	var forged: Dictionary = actual.placement.duplicate(true)
	forged.support.member = LEVER
	h.check("non-supporting action rejected in live physics",false,Lift.qualify(c.enemies.placement,actual,forged,false).ok)
	h.check("current loot survived rejection",true,c.items.collections._records(actual.container).size() == 1 and c.corpses.support_current(actual))

func registration(h, loc: Node) -> void:
	var a: Node = loc.assembly
	var door: Dictionary = loc._states[changed]
	var slab: Dictionary = loc._states[SLAB]
	h.check("exact open leaf allowed",true,door.open and door.body.collision_layer == 0 and a.registered(loc.ticket))
	var wrong: Dictionary = loc.ticket.duplicate(true)
	wrong["other"] = true
	h.check("wrong layout denied",false,a.registered(wrong))
	for part: Dictionary in [door,slab]:
		var layer: int = part.body.collision_layer
		part.body.collision_layer = 1-layer
		h.check("unexpected layer "+part.key,false,a.registered(loc.ticket))
		part.body.collision_layer = layer
		part.collision.disabled = true
		h.check("missing required collision "+part.key,false,a.registered(loc.ticket))
		part.collision.disabled = false
	h.check("all solids restored",true,a.registered(loc.ticket))

func sample(h, slab: Dictionary, label: String) -> void:
	var start: float = slab.body.global_position.y
	h.begin_cost_sample()
	for step in 24: await h.host.get_tree().physics_frame
	h.finish_cost_sample(label)
	var distance: float = slab.body.global_position.y-start
	h.observations[label].advance = distance
	h.check("uniform carriage "+label,true,absf(distance-5.6*24.0/312.0) < 0.0001 and h.observations[label].provider.calls == 24 and not slab.blocked and notes.is_empty())

func motion(h, loc: Node, slab: Dictionary, lever: Dictionary, roster: Array) -> void:
	var c: RefCounted = h.core
	var scope: String = c.gates.session
	h.check("three motion subjects and a recovery subject",true,roster.size() >= 4)
	if roster.size() < 4: return
	var points := [Vector3(41.98,0.89,-25.42),Vector3(42.12,0.89,-24.56),Vector3(43.86,0.89,-24.58)]
	for i in 3: position_enemy(h,roster[i],points[i]+Vector3.UP*slab.body.global_position.y)
	await sample(h,slab,"three_live")
	if not h.result().ok: return
	# Positive drop above the deck. Hold the real work at its last boundary
	# while the member moves, then settle on the original destination.
	var actor: String = roster[0]
	position_enemy(h,actor,Vector3(42.08,slab.body.global_position.y+1.32,-25.16))
	c.corpses.faults.before_ready = true
	if not lethal(h,actor): return
	await h.frames(4)
	var before: Dictionary = c.corpses.projection(scope,actor)
	h.observations.above = {"reason":before.reason,"placement":before.placement}
	h.check("bounded drop retained on hold",true,before.reason == "controlled-before-ready" and Lift.attached(before.placement) and before.placement.correction_metres > 0)
	if not h.result().ok: return
	await sample(h,slab,"one_pending")
	c.corpses.faults.clear()
	var settled: Dictionary = c.corpses.retry_preparations(scope)
	var after: Dictionary = c.corpses.projection(scope,actor)
	h.check("moved before retry without reassignment",true,settled.ok and after.ready and after.container == before.container and after.corpse == before.corpse and after.placement.support == before.placement.support and after.placement.position[1] > before.placement.position[1]+0.35)
	await sample(h,slab,"one_attached")
	for i in [1,2]:
		position_enemy(h,roster[i],points[i]+Vector3.UP*slab.body.global_position.y)
		if not lethal(h,roster[i]): return
		await h.frames(3)
		var other: Dictionary = c.corpses.projection(scope,roster[i])
		h.observations[roster[i]] = {"reason":other.reason,"placement":other.placement}
		h.check("additional attachment "+roster[i],true,other.ready and Lift.attached(other.placement))
	if not h.result().ok: return
	await sample(h,slab,"three_attached")
	for step in 360:
		if slab.motion.is_empty(): break
		await h.host.get_tree().physics_frame
	h.check("all reach upper stop",true,slab.open and slab.motion.is_empty() and c.corpses._attached[SLAB].size() == 3)
	if not h.result().ok: return
	await h.frames(4)
	# Off-centre obstruction. The ray reaches the deck, but the full box
	# cannot pass this ledge. Descending must not silently skip that test.
	var ledge := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.02,0.05,0.18)
	collision.shape = shape
	ledge.add_child(collision)
	loc.assembly._live.add_child(ledge)
	var top := Vector3(42.02,slab.body.global_position.y+0.4,-24.68)
	ledge.global_position = top+Vector3(0.04,0.36,0)
	await h.frames(2)
	var delayed: String = roster[3]
	position_enemy(h,delayed,top+Vector3.UP*1.42)
	if not lethal(h,delayed): return
	await h.frames(4)
	var pending: Dictionary = c.corpses.projection(scope,delayed)
	h.observations.initial_obstruction = pending.reason
	h.check("ledge across initial full box leaves pending work",true,pending.reason == "corpse_route_obstructed" and pending.has("landing") and not pending.ready)
	if not h.result().ok: return
	var triggered := _activate(h,lever.id,lever.node.global_transform*lever.centre)
	h.check("real linked descent activated",true,triggered and not slab.motion.is_empty())
	if not triggered: return
	var peak: float = slab.body.global_position.y
	var opposed := false
	for step in 420:
		if slab.motion.is_empty(): break
		await h.host.get_tree().physics_frame
		if step == 100:
			var rejected: Dictionary = c.corpses.retry_preparations(scope)
			h.check("travel cannot bypass original obstruction",true,not rejected.ok and not c.corpses.projection(scope,delayed).ready)
			ledge.free()
			var recovered: Dictionary = c.corpses.retry_preparations(scope)
			var final_body: Dictionary = c.corpses.projection(scope,delayed)
			h.observations.obstructed_retry = {"first":rejected.get("reason"),"cleared":recovered.ok,"reason":final_body.reason}
			h.check("same pending work follows once clear",true,recovered.ok and final_body.ready and not final_body.has("landing") and final_body.corpse == pending.corpse and final_body.placement.support == pending.landing.support and c.corpses.support_current(final_body))
		if slab.blocked and not h.observations.has("wait"):
			var player: Vector3 = c.placement.frame_position()
			var move: Node = c.enemies.placement
			var nearby: Array = move.source_occupants(scope,loc.ticket,AABB(player-Vector3.ONE*2,Vector3.ONE*4))
			opposed = not move.ground_route_clear(scope,loc.ticket,player,player+Vector3.DOWN*0.018,1.8,0.4,0.002)
			h.observations.wait = {"point":player,"occupied":opposed,"nearby":str(nearby),"source":loc.motion_provider.obstruction.duplicate(true)}
			h.check("only an occupied rider path can cause this wait",true,opposed)
			if opposed: await h.walk_path([Vector3(43.1,player.y,-26.7)],0.07)
	h.observations.descent = {"from":peak,"to":slab.body.global_position.y,"blocked":slab.blocked,"notes":notes}
	h.check("riders reverse and return",true,not slab.open and slab.motion.is_empty() and absf(peak-slab.body.global_position.y-5.6) < 0.0001 and (notes.is_empty() or opposed))
	if not h.result().ok: return
	for id: String in roster.slice(0,4):
		var state: Dictionary = c.corpses.projection(scope,id)
		h.check("one projected body "+id,true,c.corpses.support_current(state) and h.shell.corpse_visuals.instances[id].root.global_position.is_equal_approx(C.unpack(state.placement.position)) and h.shell.interaction_targets.instances.has(state.corpse))

	# As in the origin fixture, change only the trigger for one real rebase.
	var spatial: RefCounted = c.world.spatial
	var previous: Dictionary = spatial._policy
	var support: Dictionary = c.corpses.projection(scope,actor).placement
	spatial._policy = previous.merged({"horizontal_m":3.0,"vertical_m":0.75},true)
	spatial.synchronize(c.placement,{"position":c.placement.frame_position()})
	spatial._policy = previous
	var moved: Dictionary = c.corpses.projection(scope,actor)
	var shifted := C.unpack(support.position)+Vector3(spatial.translation)
	h.check("real origin shift preserves attachment",true,spatial.translation != Vector3.ZERO and moved.placement == support and c.corpses.support_current(moved) and h.shell.corpse_visuals.instances[actor].root.global_position.is_equal_approx(shifted))
	var area: Area3D = h.shell.interaction_targets.instances[moved.corpse]
	h.check("origin shift preserves area and reach centre",true,area.global_position.is_equal_approx(shifted+Vector3.UP*moved.policy.target_center_height) and c.interactions._bindings[moved.corpse].position == area.global_position)

func overlap_witness(h, loc: Node, live: String) -> void:
	var p: Node = h.core.enemies.placement
	var body: Dictionary = p._bodies[live]
	var q: PhysicsShapeQueryParameters3D = body.motor._query(body.motor._shape.shape,body.node.global_position,0.0)
	var space: PhysicsDirectSpaceState3D = body.node.get_world_3d().direct_space_state
	var hits := space.intersect_shape(q,16)
	h.check("certified actual live overlap",true,hits.any(func(hit): return hit.collider == loc._states[SLAB].body) and loc.permits_enemy_overlap(loc.ticket,loc._states[SLAB].body))

func stands_on_body(h, actor_id: String) -> bool:
	var c: RefCounted = h.core
	var place: Dictionary = c.corpses.projection(c.gates.session,actor_id).placement
	var shape := BoxShape3D.new()
	shape.size = Vector3(place.shape.radius*2,place.shape.height,place.shape.radius*2)
	var q: PhysicsShapeQueryParameters3D = c.enemies.placement._query(shape,C.unpack(place.position))
	var space: PhysicsDirectSpaceState3D = c.placement._actor.get_world_3d().direct_space_state
	return space.intersect_shape(q,16).any(func(hit): return hit.collider == c.placement._actor)

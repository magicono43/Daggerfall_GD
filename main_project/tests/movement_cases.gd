extends "res://tests/sensing_cases.gd"
const MovementData = preload("res://scripts/data/npc_movement.gd")
var movement: RefCounted
var motion_provider: RefCounted
var review_fixture := {}

class MotionFacts:
	extends "res://tests/sensing_cases.gd".Capabilities
	var forced := {}
	var medium := {"bounds":AABB(Vector3(0,-1,-102.4),Vector3(102.4,11,102.4)),"water":[],"hazards":[]}
	var door := {"ok":true,"found":false}
	var opens: Array = []
	var bashes: Array = []
	var contacts := {}
	var contact_calls := 0
	var fail_contact := false
	var fail_contact_classification := false
	var reject_open := false
	var route_points: Array = []
	var route_requests: Array = []
	var physical_core: WeakRef
	func movement_context(r: Dictionary) -> Dictionary:
		var seen: Dictionary = r.observation
		var observed := {}
		var core: RefCounted = physical_core.get_ref()
		if seen.get("sense") == "sight" and seen.simulation_ns == core.sensing._elapsed:
			var target: Dictionary = core.sensing._pose(r.target,seen.layout_ticket)
			var observer: Dictionary = core.sensing._pose(r.actor,seen.layout_ticket)
			var level: Dictionary = core.actors.enemy_generation_context(r.session,r.target)
			if target.ok and observer.ok and level.ok:
				observed = {"sample_ns":seen.simulation_ns,"level":level.level,"paralyzed":false,"facing_away":target.forward.dot((observer.position-target.position).normalized()) < 0,"bow":false,"weapon_sheathed":false}
		return {"ok":true,"paralyzed":false,"knockback":false,"mode":"profile","attack_movement":"free","attack_multiplier":1.0,"observed":observed,"provenance":"controlled MAGIC/COMBAT restrictions and observed target state"}.merged(forced.get(r.actor,{}),true)
	func movement_media(r: Dictionary) -> Dictionary:
		if fail_contact_classification and not r.planning: return {"ok":false,"kind":"controlled_contact_query_failure"}
		return {"ok":true,"revision":1,"provenance":"controlled LOC water/hazard volume; real physics mandatory"}.merged(medium,true)
	func movement_door(_r: Dictionary) -> Dictionary: return door.duplicate(true)
	func movement_route(r: Dictionary) -> Dictionary:
		route_requests.append(r.duplicate(true))
		return {"ok":true,"points":route_points.duplicate()}
	func movement_open(r: Dictionary) -> Dictionary:
		if reject_open: return {"ok":false,"kind":"changed_door_revision"}
		if not opens.has(r): opens.append(r.duplicate(true))
		return {"ok":true,"kind":"controlled_open_request","mutated":false}
	func movement_bash(r: Dictionary) -> Dictionary:
		if not bashes.has(r): bashes.append(r.duplicate(true))
		return {"ok":true,"kind":"controlled_bash_intent","admitted":false}
	func movement_contact(r: Dictionary) -> Dictionary:
		contact_calls += 1
		contacts[r.id] = r.duplicate(true)
		return {"ok":not fail_contact,"kind":"contact_ack"}

func create_capabilities() -> RefCounted:
	var value := MotionFacts.new()
	value.physical_core = weakref(core)
	return value
func publish_course(mods: RefCounted) -> void:
	super.publish_course(mods)
	var path: String = mods.root.path_join("Mods/NPC/mod.json")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	package.capabilities.append("data."+MovementData.VERSION)
	package.content.append("movement.json")
	write(path,JSON.stringify(package))
	write(mods.root.path_join("Mods/NPC/movement.json"),JSON.stringify({"domain":MovementData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"speed":3.0}},{"id":"door-capable","value":{"enhanced_positioning":false,"level_retreat":false,"strafe_chance":{"numerator":0,"denominator":4}}}]}))
	write(mods.root.path_join("Overrides/movement.json"),JSON.stringify({"domain":MovementData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"speed":4.0}}]}))
	var slots_path: String = mods.root.path_join("Mods/NPC/slots.json")
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(slots_path))
	var template: Dictionary = slots.entries[0].value
	for index in 32:
		var slot: Dictionary = template.duplicate(true)
		slot.poses = [{"sole":[10+(index%4)*2,0,-20-int(index/4)*2],"forward":[0,0,1]}]
		slots.entries.append({"id":"crowd-"+str(index),"value":slot})
	var baseline: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries
	var tall_body: Dictionary = baseline.filter(func(e: Dictionary): return e.id == "ground-humanoid")[0].value.duplicate(true)
	tall_body.height = 3.0
	var tall_actor: Dictionary = baseline.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	tall_actor.body = "course-tall-body"
	var tall_slot: Dictionary = template.duplicate(true)
	tall_slot.archetypes = ["course-tall"]; tall_slot.poses = [npc_pose(40)]
	slots.entries.append_array([{"id":"course-tall-body","value":tall_body},{"id":"course-tall","value":tall_actor},{"id":"tall","value":tall_slot}])
	write(slots_path,JSON.stringify(slots))

func configure_services() -> void:
	for index in 32: provider.services[-1].enemy_contexts.authored.append("crowd-"+str(index))
	provider.services[-1].enemy_contexts.authored.append("tall")

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	review_fixture = fixture
	return await super.run(shell,fixture)
func cadence_checks(_shell: Control) -> void: pass
func eligibility_checks(_shell: Control) -> void: pass
func memory_checks(_shell: Control) -> void: pass
func settings_checks(shell: Control) -> void:
	check("movement enhanced default on",true,shell.controller.settings.effective["npc/enhanced_combat_ai"])
	shell.show_npc_settings()
	var toggle: CheckBox = shell.panel.find_child("enhanced_combat_ai",true,false)
	check("movement stock enhanced handler present",true,toggle != null)
	if toggle != null: toggle.button_pressed = false
	check("movement stock enhanced handler off",false,sensing.enhanced)
	var reload := preload("res://scripts/startup/settings_owner.gd").new(shell.controller.settings.adapter,shell.controller.settings.path.get_base_dir())
	reload.declare("npc/enhanced_combat_ai",true,TYPE_BOOL,"live")
	check("movement explicit saved off survives new default",true,reload.initialize().ok and not reload.effective["npc/enhanced_combat_ai"])
	if toggle != null: toggle.button_pressed = true
	check("movement stock enhanced handler on",true,sensing.enhanced)
	# Leave a deliberate Off for the independent fresh-process continuation.
	if toggle != null: toggle.button_pressed = false
	sensing.apply_settings({"npc/enhanced_combat_ai":true})

func position() -> Vector3: return core.enemies.placement._bodies[observer].node.global_position
func update(ns := 50000000) -> Dictionary:
	core.gates.release(frame_hold,"sensing-fixture")
	var packet: Dictionary = core.calendar_interval(shell_owner,ns)
	var clock: Dictionary = core.calendar.ordinary(shell_owner,packet)
	var sensed: Dictionary = sensing.advance(packet) if clock.ok else clock
	var moved: Dictionary = movement.advance(packet) if sensed.ok else sensed
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	return moved
func probe(motion: Vector3, mode := "ground") -> Dictionary:
	core.gates.release(frame_hold,"sensing-fixture")
	var p: Dictionary = movement.profile(observer).value
	var result: Dictionary = core.enemies.placement.probe_motion(movement,scope,observer,layout_ticket,motion,p.surface,mode)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	return result

func geometry_checks(shell: Control) -> void:
	movement = core.movement
	motion_provider = provider
	# Keep the second registered actor stationary with an explicit COMBAT hold.
	motion_provider.forced[other] = {"attack_movement":"hold"}
	var read: Dictionary = shell.controller.providers.definitions.query(MovementData.DOMAIN,"profiles","stock")
	check("movement loose profile wins",[4.0,"@loose"],[read.record.value.speed,read.record.fields.speed.provider])
	var published_tactics: Dictionary = shell.controller.providers.definitions.query(MovementData.DOMAIN,"profiles","door-capable").record
	check("movement package tactics override reaches registered archetype",true,not movement.profile(other).value.enhanced_positioning and not published_tactics.value.level_retreat and published_tactics.value.strafe_chance.numerator == 0 and published_tactics.fields.enhanced_positioning.provider == "npc.course")
	var invalid: Dictionary = read.record.value.duplicate(true)
	invalid.mode = "climbing"
	check("movement unsupported traversal rejects",false,MovementData.new().validate_record("invalid",invalid).is_empty())
	invalid = read.record.value.duplicate(true); invalid.detour_probes = 17
	check("movement unbounded detour rejects",false,MovementData.new().validate_record("invalid",invalid).is_empty())
	invalid = read.record.value.duplicate(true); invalid.decision_ns = 4294967295
	check("movement unrepresentable tactical interval rejects",false,MovementData.new().validate_record("invalid",invalid).is_empty())
	invalid = read.record.value.duplicate(true); invalid.strafe_chance = {"numerator":5,"denominator":4}
	check("movement invalid tactical probability rejects",false,MovementData.new().validate_record("invalid",invalid).is_empty())
	check("movement missing profile field rejects",false,MovementData.new().validate_record("invalid",{}).is_empty())
	check("movement owned tactics source",false,core.randomness.source(scope,provider,"npc-tactics").ok)
	var material := PackedByteArray(); material.resize(32)
	var derived: Dictionary = preload("res://scripts/rule/seed_derivation.gd").derive(material,"npc-tactics")
	var vector: Array = []
	for index in 6: vector.append("%08x" % derived.source.raw().value)
	check("movement independent tactics purpose vector",["d0657120","687a400c","a1e8d901","6067ae73","629c2246","40a2656d"],vector)
	sensing.apply_settings({"npc/enhanced_combat_ai":false})
	var before := position()
	var first := update()
	evidence.first_movement = first
	evidence.first_probe = probe(Vector3(0,0,-0.1))
	check("movement committed interval succeeds",true,first.ok)
	check("movement real capsule approaches",true,position().distance_to(before) > 0.1 and position().distance_to(player_body.position) < before.distance_to(player_body.position))
	var physical := position()
	core.gates.release(frame_hold,"sensing-fixture")
	var duplicate_packet: Dictionary = core.calendar_interval(shell_owner,50000000)
	core.calendar.ordinary(shell_owner,duplicate_packet)
	sensing.advance(duplicate_packet)
	var duplicate_first: Dictionary = movement.advance(duplicate_packet)
	physical = position()
	check("movement duplicate interval returns retained",duplicate_first,movement.advance(duplicate_packet))
	check("movement duplicate cannot travel",physical,position())
	var retained: Dictionary = core.enemies.placement._bodies[observer].last.duplicate(true)
	var replay: Dictionary = core.enemies.placement.advance_actor(movement,retained.request,movement.profile(observer).value.surface)
	var changed: Dictionary = retained.request.duplicate(true); changed.motion += Vector3.RIGHT*0.1
	check("movement physical receipt deduplicates and rejects changed retry",true,replay == retained.result and not core.enemies.placement.advance_actor(movement,changed,movement.profile(observer).value.surface).ok and position() == physical)
	check("movement motor rejects unbound requester",false,core.enemies.placement.probe_motion(self,scope,observer,layout_ticket,Vector3.ZERO,movement.profile(observer).value.surface,"ground").ok)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("movement paused update rejects",false,movement.advance(core._calendar_current).ok)
	check("movement paused pose retained",physical,position())
	motion_provider.forced[observer] = {"paralyzed":true}
	check("movement paralysis settles",true,update().ok)
	check("movement paralysis discards choice",true,movement._states[observer].choice.is_empty() and position() == physical)
	motion_provider.forced[observer] = {"knockback":true}
	check("movement knockback blocks voluntary motion",true,update().ok and position() == physical)
	motion_provider.forced[observer] = {"attack_movement":"hold"}
	check("movement attack hold",true,update().ok and position() == physical)
	motion_provider.forced[observer] = {"attack_movement":"reduced","attack_multiplier":0.5}
	update()
	check("movement reduced attack physically travels",true,position().distance_to(physical) > 0.01 and position().distance_to(physical) < 0.1)
	motion_provider.forced.erase(observer)
	var wall := blocker(position()+Vector3(0,1,-1),Vector3(3,3,0.2))
	await mutation(func(): pass)
	check("movement wall full capsule rejects",false,probe(Vector3(0,0,-2)).ok)
	core.gates.release(frame_hold,"sensing-fixture")
	var clearance_before: Dictionary = core.enemies.placement.sensory_pose(scope,observer,layout_ticket)
	var blocked_short: Dictionary = movement._probe(observer,layout_ticket,Vector3(0,0,-2),movement.profile(observer).value,"ground",1.65)
	var clearance_after: Dictionary = core.enemies.placement.sensory_pose(scope,observer,layout_ticket)
	check("movement failed clearance plan cannot resize or move body",true,not blocked_short.ok and clearance_before == clearance_after)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	before = position()
	var detour_safe := true
	for index in 20:
		var start := position()
		var detoured := update()
		var delta := position()-start
		detour_safe = detour_safe and detoured.ok and Vector2(delta.x,delta.z).length() <= 0.201
	check("movement bounded detour remains physical",true,detour_safe and absf(position().x-before.x) > 0.01)
	check("movement mod route queries retain exact scope",true,not motion_provider.route_requests.is_empty() and motion_provider.route_requests.all(func(r: Dictionary): return r.session == scope and r.layout_ticket == layout_ticket and r.content == core.actors.definitions.content_ticket()))
	wall.free()
	await mutation(func(): pass)
	await move_target(Vector3(5,player_body.position.y,-18))
	before = position()
	for index in 10: update()
	check("movement bounded retry resumes after blocker removal",true,position().distance_to(before) > 0.1)
	var low_sole: float = position().y-float(core.enemies.placement._bodies[observer].motor._shape.shape.height)*0.5
	var doorway_roof := blocker(Vector3(position().x,low_sole+1.8,position().z-1.5),Vector3(6,0.2,2))
	await mutation(func(): pass)
	var short_seen := false
	var short_travel := 0.0
	for index in 24:
		var prior := position()
		update()
		if core.enemies.placement._bodies[observer].motor._shape.shape.height < 1.7:
			short_seen = true
			short_travel += Vector2(position().x-prior.x,position().z-prior.z).length()
	check("movement automatic clearance physically passes low opening",true,short_seen and short_travel > 0.1)
	check("movement automatic clearance restores after opening",true,is_equal_approx(core.enemies.placement._bodies[observer].motor._shape.shape.height,1.8))
	doorway_roof.free()
	await mutation(func(): pass)
	# A tall step cannot be passed by the ground kernel, nor by direct motion.
	var current_sole: float = position().y-float(core.enemies.placement._bodies[observer].motor._shape.shape.height)*0.5
	var high := blocker(Vector3(position().x,current_sole+0.6,position().z-1),Vector3(3,1.2,0.4))
	await mutation(func(): pass)
	check("movement excessive step rejects",false,probe(Vector3(0,0,-2)).ok)
	high.free()
	await mutation(func(): pass)
	var low := blocker(Vector3(position().x,current_sole+0.12,position().z-1),Vector3(3,0.24,0.6))
	await mutation(func(): pass)
	var step_probe := probe(Vector3(0,0,-1.2))
	evidence.step_probe = step_probe
	check("movement supported step route",true,step_probe.ok)
	low.free()
	await mutation(func(): pass)
	var ramp := blocker(Vector3(position().x,current_sole+0.4,position().z-1.5),Vector3(3,0.2,2))
	ramp.rotation.x = deg_to_rad(20)
	await mutation(func(): pass)
	var incline := probe(Vector3(0,0,-1.3))
	evidence.incline_probe = incline
	check("movement walkable slope route gains elevation",true,incline.ok and incline.get("position",position()).y > position().y+0.2)
	ramp.free()
	await mutation(func(): pass)
	check("movement shoreline floor physical support",true,probe(Vector3(0,0,-0.2)).ok)
	check("movement unsafe course edge rejects",false,probe(Vector3.LEFT*6).ok)
	var motor: Node = core.enemies.placement._bodies[observer].motor
	core.gates.release(frame_hold,"sensing-fixture")
	var sole_before: float = position().y-float(motor._shape.shape.height)*0.5
	var resized: Dictionary = core.enemies.placement.clearance(movement,scope,observer,layout_ticket,1.65,movement.profile(observer).value.surface)
	check("movement clearance reduction preserves sole",true,resized.ok and absf(position().y-float(motor._shape.shape.height)*0.5-sole_before) < 0.000001)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	var low_roof := blocker(Vector3(position().x,sole_before+1.8,position().z),Vector3(3,0.2,3))
	await mutation(func(): pass)
	core.gates.release(frame_hold,"sensing-fixture")
	check("movement blocked expansion retains small capsule",false,core.enemies.placement.clearance(movement,scope,observer,layout_ticket,1.8,movement.profile(observer).value.surface).ok)
	check("movement blocked expansion changes no height",true,is_equal_approx(1.65,float(motor._shape.shape.height)))
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	low_roof.free()
	await mutation(func(): pass)
	core.gates.release(frame_hold,"sensing-fixture")
	check("movement clear expansion restores capsule",true,core.enemies.placement.clearance(movement,scope,observer,layout_ticket,1.8,movement.profile(observer).value.surface).ok)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	var tall: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"tall-course","context":"authored","slot":"tall","archetype":"course-tall","layout_ticket":layout_ticket})
	await mutation(func(): pass)
	core.gates.release(frame_hold,"sensing-fixture")
	var short_tall: Dictionary = core.enemies.placement.clearance(movement,scope,tall.get("actor",""),layout_ticket,1.65,movement.profile(observer).value.surface)
	var tall_pose: Dictionary = core.enemies.placement.sensory_pose(scope,tall.get("actor",""),layout_ticket)
	check("movement tall clearance eye follows actual capsule",true,tall.ok and short_tall.ok and tall_pose.ok and tall_pose.eye.y < tall_pose.position.y+float(tall_pose.shape.height)*0.5)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	core.enemies.cancel(provider,scope,"tall-course")
	await tactical_checks()
	var p: Dictionary = movement.profile(observer).value
	core.gates.release(frame_hold,"sensing-fixture")
	var water := AABB(Vector3(0,-1,-102.4),Vector3(102.4,8,102.4))
	motion_provider.medium.water = [water]
	var submerged_before := position()
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	update()
	check("movement actual ground walk on submerged floor",true,Vector2(position().x-submerged_before.x,position().z-submerged_before.z).length() > 0.01 and absf(position().y-submerged_before.y) < 0.1)
	core.gates.release(frame_hold,"sensing-fixture")
	check("movement aquatic vertical water permits",true,movement._probe(observer,layout_ticket,Vector3.UP,p,"aquatic").ok)
	check("movement aquatic cannot leave water",false,movement._probe(observer,layout_ticket,Vector3.UP*7,p,"aquatic").ok)
	check("movement ground cannot swim upward",true,probe_ground_vertical())
	check("movement flight clear vertical route",true,movement._probe(observer,layout_ticket,Vector3.UP,p,"air").ok)
	var loaded_bounds: AABB = motion_provider.medium.bounds
	motion_provider.medium.bounds = AABB(Vector3(-20,-10,-120),Vector3(160,40,160))
	check("movement media cannot authorize travel outside loaded LOC bounds",false,movement._probe(observer,layout_ticket,Vector3.LEFT*6,p,"air").ok)
	motion_provider.medium.bounds = loaded_bounds
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	var ceiling := blocker(position()+Vector3.UP*2,Vector3(4,0.2,4))
	await mutation(func(): pass)

	check("movement air collision blocks",false,probe(Vector3.UP*2,"air").ok)
	ceiling.free()
	await mutation(func(): pass)
	motion_provider.medium.hazards = ["course-fire"]
	var contacts_before: int = motion_provider.contacts.size()
	core.gates.release(frame_hold,"sensing-fixture")
	check("movement hazard planning permits stock",true,movement._probe(observer,layout_ticket,Vector3(0,0,-0.1),p,"ground").ok)
	var avoid := p.duplicate(true); avoid.hazard_policy = "avoid"
	check("movement mod hazard avoidance rejects recognized hazard",false,movement._probe(observer,layout_ticket,Vector3(0,0,-0.1),avoid,"ground").ok)
	check("movement planning causes no hazard effects",contacts_before,motion_provider.contacts.size())
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	update()
	check("movement actual contact requests hazard owner",true,motion_provider.contacts.size() > contacts_before)
	motion_provider.fail_contact_classification = true
	check("movement failed actual contact query retains travelled segment",false,update().ok)
	check("movement travelled segment remains pending",false,movement._states[observer].pending_media.is_empty())
	var classify_pose := position()
	var classify_contacts: int = motion_provider.contacts.size()
	motion_provider.fail_contact_classification = false
	motion_provider.forced[observer] = {"attack_movement":"hold"}
	check("movement actual contact query recovers before further travel",true,update().ok and movement._states[observer].pending_media.is_empty() and motion_provider.contacts.size() == classify_contacts+1 and position() == classify_pose)
	motion_provider.forced.erase(observer)
	motion_provider.fail_contact = true
	check("movement failed hazard acknowledgement retained",false,update().ok)
	var retained_contacts: int = motion_provider.contacts.size()
	var contact_request: Dictionary = movement._states[observer].pending.duplicate(true)
	var retained_pose := position()
	motion_provider.fail_contact = false
	motion_provider.forced[observer] = {"attack_movement":"hold"}
	check("movement hazard retry acknowledges before hold",true,update().ok and movement._states[observer].pending.is_empty())
	check("movement hazard retry cannot duplicate effect or travel",[retained_contacts,retained_pose],[motion_provider.contacts.size(),position()])
	check("movement hazard retry retains original contact clock",true,motion_provider.contacts[contact_request.id] == contact_request and contact_request.clock.interval.session == scope and contact_request.clock.offset_ns > 0 and contact_request.clock.offset_ns <= contact_request.clock.interval.elapsed_ns and contact_request.clock.interval.interval < core._calendar_current.interval)
	motion_provider.forced.erase(observer)
	motion_provider.medium.hazards = []
	await door_checks()
	# Expire awareness behind a real blocker; route work cannot refresh it.
	var cover := blocker(Vector3(5,1.5,-8),Vector3(30,4,0.2))
	await mutation(func(): pass)
	motion_provider.contexts[observer+":player"] = {"invisibility":true}
	for index in 260: update()
	check("movement expires without new contact",true,view().destination.is_empty() and view().track.remaining == 0)
	before = position()
	update()
	check("movement expiry stops real capsule",before,position())
	cover.free()
	motion_provider.contexts.clear()
	await mutation(func(): pass)
	await move_target(Vector3(5,player_body.position.y,-18))
	face(observer,Vector3.FORWARD)
	update()
	evidence.movement = {"position":str(position()),"state":movement.projection(scope,observer)}
	# Actual vertical locomotion for a second registered body, through CORE's
	# composed owner, with explicitly controlled levitation/water capabilities.
	await move_target(Vector3(5,4,-15))
	face(other,Vector3(-1,0,-1).normalized())
	motion_provider.forced[other] = {"mode":"air"}
	var other_start: Vector3 = core.enemies.placement._bodies[other].node.global_position
	for index in 4: update()
	var other_air: Vector3 = core.enemies.placement._bodies[other].node.global_position
	check("movement real flying capsule gains altitude",true,other_air.y > other_start.y+0.01)
	motion_provider.forced[other] = {"mode":"aquatic"}
	for index in 4: update()
	var other_water: Vector3 = core.enemies.placement._bodies[other].node.global_position
	check("movement real aquatic capsule gains altitude in water",true,other_water.y > other_air.y+0.01)
	motion_provider.forced[other] = {"attack_movement":"hold"}
	await move_target(Vector3(5,player_body.position.y-3.09,-18))
	var prep_started := Time.get_ticks_usec()
	var crowd: Array = []
	for index in 32:
		var spawned: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"crowd-"+str(index),"context":"authored","slot":"crowd-"+str(index),"archetype":"course-monster","layout_ticket":layout_ticket})
		if spawned.ok: crowd.append(spawned.actor)
	check("movement realistic registered actor roster",32,crowd.size())
	await mutation(func(): pass)
	var start_update := Time.get_ticks_usec()
	var work_ok := true
	for index in 10: work_ok = update().ok and work_ok
	var update_usec := Time.get_ticks_usec()-start_update
	check("movement realistic full composition updates",true,work_ok)
	evidence.performance = {"registered_actors":crowd.size()+2,"construction_usec":start_update-prep_started,"ten_sensing_and_movement_updates_usec":update_usec}
	for index in 32: core.enemies.cancel(provider,scope,"crowd-"+str(index))
	check("movement actor removal retires maneuver state",true,movement._states.size() <= 2)
	# Settings starts from the approved fresh default despite classic tests above.
	sensing.apply_settings({"npc/enhanced_combat_ai":true})

func tactical_checks() -> void:
	core.gates.release(frame_hold,"sensing-fixture")
	var p: Dictionary = movement.profile(observer).value
	var a: Dictionary = core.enemies.movement_actor(scope,observer)
	var intent: Dictionary = view()
	var c: Dictionary = motion_provider.movement_context({"session":scope,"actor":observer,"target":intent.target,"observation":intent.track.observation})
	sensing.apply_settings({"npc/enhanced_combat_ai":true})
	var state := {"forward":Vector3.FORWARD,"choice":{},"draws":{},"until":0}
	var count_before: int = core.randomness.snapshot().sources["npc-tactics"].logical_count
	var perception_before := count_draws()
	var selected: Dictionary = movement._tactic(state,intent,c,p,a,position(),position()+Vector3.FORWARD*2)
	var assigned: int = core.randomness.snapshot().sources["npc-tactics"].logical_count
	var repeated: Dictionary = movement._tactic(state,intent,c,p,a,position(),position()+Vector3.FORWARD*2)
	check("movement tactical choice settles once",true,selected.ok and assigned > count_before and selected == repeated)
	check("movement tactical retry draws nothing",assigned,core.randomness.snapshot().sources["npc-tactics"].logical_count)
	check("movement tactics cannot perturb perception purpose",perception_before,count_draws())
	c.observed.facing_away = false
	c.observed.level = 100
	intent.track.observation.sense = "sight"
	intent.track.observation.simulation_ns = sensing._elapsed
	var low := {"forward":Vector3.FORWARD,"choice":{},"draws":{"strafe":1,"interval":0,"side":0,"level":5},"until":0}
	check("movement low relative level retreats","retreat",movement._tactic(low,intent,c,p,a,position(),position()+Vector3.FORWARD*2).kind)
	check("movement retained retreat honors its distance beyond approach band","retreat",movement._tactic(low,intent,c,p,a,position(),position()+Vector3.FORWARD*6.2).kind)
	var old_observation: Dictionary = intent.duplicate(true)
	old_observation.track.observation.simulation_ns = sensing._elapsed-1
	var before_forced: int = core.randomness.snapshot().sources["npc-tactics"].logical_count
	check("movement unseen target forces advance without reroll",true,movement._tactic(low,old_observation,c,p,a,position(),position()+Vector3.FORWARD*3).kind == "approach" and core.randomness.snapshot().sources["npc-tactics"].logical_count == before_forced)
	c.observed.level = 1
	a.level = 30
	var high := {"forward":Vector3.FORWARD,"choice":{},"draws":{"strafe":1,"interval":0,"side":0,"level":5},"until":0}
	check("movement high relative level advances","approach",movement._tactic(high,intent,c,p,a,position(),position()+Vector3.FORWARD*3).kind)
	var side := {"forward":Vector3.FORWARD,"choice":{},"draws":{"strafe":0,"interval":0,"side":0,"level":5},"until":0}
	var strafing: Dictionary = movement._tactic(side,intent,c,p,a,position(),position()+Vector3.FORWARD*2)
	check("movement strafe approved speed fraction",0.25,strafing.multiplier)
	var forced_count: int = core.randomness.snapshot().sources["npc-tactics"].logical_count
	check("movement forced advance overrides retained strafe until spacing",true,movement._tactic(side,old_observation,c,p,a,position(),position()+Vector3.FORWARD*3).kind == "approach" and core.randomness.snapshot().sources["npc-tactics"].logical_count == forced_count)
	check("movement crowded backstep approved speed fraction",0.5,movement._tactic(side,intent,c,p,a,position(),position()+Vector3.FORWARD*0.5).multiplier)
	var classic_profile := p.duplicate(true); classic_profile.enhanced_positioning = false
	var classic_choice := {"forward":Vector3.FORWARD,"choice":{},"draws":{},"until":0}
	var before_classic: int = core.randomness.snapshot().sources["npc-tactics"].logical_count
	check("movement archetype can choose classic under global enhanced",true,movement._tactic(classic_choice,intent,c,classic_profile,a,position(),position()+Vector3.FORWARD*3).kind == "approach" and before_classic == core.randomness.snapshot().sources["npc-tactics"].logical_count)
	var aggressive := p.duplicate(true); aggressive.level_retreat = false; aggressive.strafe_chance.numerator = 0
	var aggressive_choice := {"forward":Vector3.FORWARD,"choice":{},"draws":{"strafe":0,"interval":0,"side":0},"until":0}
	c.observed.level = 100
	check("movement mod can disable retreat and strafe independently",true,movement._tactic(aggressive_choice,intent,c,aggressive,a,position(),position()+Vector3.FORWARD*3).kind == "approach" and not aggressive_choice.draws.has("level"))
	sensing.apply_settings({"npc/enhanced_combat_ai":false})
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	var side_wall := blocker(position()+Vector3.LEFT*0.7,Vector3(0.2,3,3))
	var back_wall := blocker(position()+Vector3.BACK*0.7,Vector3(3,3,0.2))
	await mutation(func(): pass)
	check("movement blocked strafe cannot cross wall",false,probe(strafing.motion*0.7).ok)
	check("movement blocked backstep cannot cross wall",false,probe(Vector3.BACK*0.7).ok)
	side_wall.free(); back_wall.free()
	await mutation(func(): pass)

func door_checks() -> void:
	var body: CharacterBody3D = core.enemies.placement._bodies[other].node
	var barriers: Array = []
	for offset in [Vector3(0,1,-0.8),Vector3(0,1,0.8),Vector3(0.8,1,0),Vector3(-0.8,1,0)]:
		barriers.append(blocker(body.position+offset,Vector3(2,4,0.15) if offset.x == 0 else Vector3(0.15,4,2)))
	await mutation(func(): pass)
	motion_provider.forced.erase(other)
	motion_provider.route_points = [Vector3(INF,0,0)]
	var invalid_route := false
	for index in 6:
		if not update().ok: invalid_route = true
	check("movement invalid mod route fails explicitly",true,invalid_route)
	motion_provider.route_points.clear()
	motion_provider.door = {"ok":true,"found":true,"id":"course-door","revision":1,"position":body.position+Vector3(0,0,-0.5),"closed":true,"moving":false,"locked":false,"held":false,"bash_eligible":true,"useful":true,"provenance":"controlled stable door owner; real mutation IMP-042"}
	for index in 6: update()
	check("movement blocked useful unlocked door requests opening",true,not motion_provider.opens.is_empty())
	check("movement enclosed actor waits safely",true,movement.projection(scope,other).result.kind in ["blocked_wait","wait"])
	motion_provider.reject_open = true
	motion_provider.door.revision = 2
	var rejected := false
	for index in 6:
		if not update().ok: rejected = true
	check("movement changed door owner rejection is technical failure",true,rejected)
	motion_provider.reject_open = false
	check("movement rejected door request can recover",true,update().ok)
	var before: int = motion_provider.opens.size()
	motion_provider.door.moving = true; motion_provider.door.revision = 2
	for index in 6: update()
	check("movement moving door never toggles",before,motion_provider.opens.size())
	motion_provider.door.moving = false; motion_provider.door.locked = true; motion_provider.door.revision = 3
	motion_provider.contexts[other+":player"] = {"invisibility":true}
	sensing.apply_settings({"npc/enhanced_combat_ai":false})
	for index in 6: update()
	check("movement deliberate bash independent of prediction setting",true,not motion_provider.bashes.is_empty())
	check("movement bash remains uncommitted owner intent",true,motion_provider.bashes.all(func(r: Dictionary): return r.purpose == "bash" and r.door == "course-door"))
	before = motion_provider.bashes.size()
	motion_provider.door.bash_eligible = false; motion_provider.door.revision = 4
	for index in 6: update()
	check("movement ineligible door stops bash intents",before,motion_provider.bashes.size())
	motion_provider.door = {"ok":true,"found":false}
	motion_provider.contexts.erase(other+":player")
	motion_provider.forced[other] = {"attack_movement":"hold"}
	for barrier in barriers: barrier.free()
	await mutation(func(): pass)

func probe_ground_vertical() -> bool:
	# Ground direction never permits a vertical request from NPC.
	return not core.enemies.placement.probe_motion(movement,scope,observer,layout_ticket,Vector3.UP,movement.profile(observer).value.surface,"ground").ok

func render_sensing(shell: Control) -> void:
	var interactive: bool = shell.fixture.get("interactive_review",false)
	var focus_hold: int = shell_owner._focus_hold
	shell.fixture.interactive_review = true
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check("movement explicit review focus cannot interrupt controlled intervals",focus_hold,shell_owner._focus_hold)
	shell.fixture.interactive_review = false
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var normal_focus_hold: bool = shell_owner._focus_hold != 0
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check("movement ordinary focus hold and return remain intact",true,normal_focus_hold and shell_owner._focus_hold == 0)
	shell.fixture.interactive_review = interactive
	var hud: int = core.gates.acquire("movement-review",scope,["hud","input"])
	var hidden: Array[CanvasItem] = []
	for child in shell.get_children():
		if child is CanvasItem and child.visible: hidden.append(child); child.hide()
	var camera := Camera3D.new()
	core.enemies.placement.add_child(camera)
	camera.position = Vector3(22,24,12)
	camera.look_at(Vector3(11,0,-12))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 18
	camera.h_offset = -6.5
	camera.current = true
	for mesh in loc.find_children("*","MeshInstance3D",true,false):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.2,0.25,0.3)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = material
	for body in [core.enemies.placement._bodies[observer].node,core.enemies.placement._bodies[other].node,player_body]:
		var mesh := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.3; capsule.height = 1.8
		mesh.mesh = capsule
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.SKY_BLUE if body == player_body else Color.SEA_GREEN
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = material
		body.add_child(mesh)
		var facing := MeshInstance3D.new()
		var nose := BoxMesh.new(); nose.size = Vector3(0.12,0.12,0.45)
		facing.mesh = nose
		facing.position = Vector3(0,0.35,-0.4)
		var direction_material := StandardMaterial3D.new()
		direction_material.albedo_color = Color.WHITE
		direction_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		facing.material_override = direction_material
		body.add_child(facing)
		var nameplate := Label3D.new()
		nameplate.text = "Target" if body == player_body else ("Enemy" if body == core.enemies.placement._bodies[observer].node else "Held NPC")
		nameplate.position.y = 2.0 if body == player_body else 1.4
		nameplate.font_size = 40
		nameplate.pixel_size = 0.015
		nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		body.add_child(nameplate)
	var panel := PanelContainer.new()
	panel.position = Vector2(20,20)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.025,0.035,0.05,0.95)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: background.set_content_margin(side,12)
	panel.add_theme_stylebox_override("panel",background)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var label := Label.new()
	label.add_theme_font_size_override("font_size",16)
	column.add_child(label)
	var controls := {"paused":false,"paralyzed":false}
	if review_fixture.get("interactive_review",false):
		# The automated continuation deliberately saved Off above. An interactive
		# course starts On through the real handler, keeping effective/live/UI equal.
		shell.apply_npc_setting("npc/enhanced_combat_ai",true)
		for id in ["paused","paralyzed","enhanced"]:
			var toggle := CheckBox.new()
			toggle.text = {"paused":"Pause course","paralyzed":"Controlled paralysis","enhanced":"Enhanced Combat AI"}[id]
			toggle.button_pressed = sensing.enhanced if id == "enhanced" else false
			toggle.toggled.connect(func(value: bool):
				if id == "enhanced": shell.apply_npc_setting("npc/enhanced_combat_ai",value)
				else: controls[id] = value)
			column.add_child(toggle)
		var quit := Button.new()
		quit.text = "Close movement review"
		quit.pressed.connect(func():
			provider.services.clear() # Break the controlled provider's service self-reference.
			shell.get_tree().quit())
		column.add_child(quit)
	shell.add_child(panel)
	var review_time := 0.0
	var last_marker := -1
	var first_pose := position()
	var measured_travel := 0.0
	var wall := blocker(Vector3(9,1,-12),Vector3(0.5,3,5))
	var wall_mesh := MeshInstance3D.new()
	var box := BoxMesh.new(); box.size = Vector3(0.5,3,5)
	wall_mesh.mesh = box
	var wall_material := StandardMaterial3D.new(); wall_material.albedo_color = Color.ORANGE; wall_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall_mesh.material_override = wall_material
	wall.add_child(wall_mesh)
	var frames := 0
	while is_instance_valid(shell) and core.snapshot().session == scope:
		if not controls.paused:
			var marker := int(review_time/8.0)%2
			if marker != last_marker:
				player_body.position = Vector3(15 if marker == 0 else 5,0.91,-18 if marker == 0 else -8)
				last_marker = marker
			motion_provider.forced[observer] = {"paralyzed":controls.paralyzed}
			var prior := position()
			var advanced := update(50000000)
			measured_travel += prior.distance_to(position())
			if not advanced.ok: evidence.review_failure = advanced
			review_time += 0.05
		label.text = "IMP-020 · Movement and positioning\nGreen capsules: real registered MOVE bodies\nBlue target marker relocates every 8 active seconds\nOrange wall: real collision · bounded local routing\n\nElapsed %.1f s · travelled %.2f m\nTactic: %s · Enhanced: %s\n\nControlled effects / water / door responses\nNo attacks, damage, native SAVE or full game entry" % [review_time,measured_travel,movement.projection(scope,observer).get("result",{}).get("tactic",movement.projection(scope,observer).get("result",{}).get("kind","waiting")),str(sensing.enhanced)]
		frames += 1
		if (not review_fixture.get("interactive_review",false) and frames >= 50) or (review_fixture.get("review_smoke",false) and frames >= 100): break
		await shell.get_tree().create_timer(0.05).timeout
	for index in 3: await shell.get_tree().process_frame
	RenderingServer.force_draw(false)
	var capture := shell.get_viewport().get_texture().get_image()
	check("movement rendered diagnostic available",false,capture.is_empty())
	check("movement rendered diagnostic saved",OK,capture.save_png(sandbox.path_join("movement-course.png")))
	check("movement rendered bodies actually travel",true,measured_travel > 0.2 and position().distance_to(first_pose) > 0.1)
	check("movement rendered review cursor is visible",Input.MOUSE_MODE_VISIBLE,Input.mouse_mode)
	evidence.visible_motion = {"frames":frames,"travel_metres":measured_travel,"window_id":DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)}
	wall.free(); panel.free(); camera.free()
	core.gates.release(hud,"movement-review")
	for child in hidden:
		if is_instance_valid(child): child.show()

func result(fixture: Dictionary) -> Dictionary:
	if movement != null and core.snapshot().session != scope:
		check("movement session retirement clears maneuvers",true,movement._states.is_empty())
		check("movement retired interval cannot execute",false,movement.advance(core._calendar_current).ok)
	var value := super.result(fixture)
	value.fixture = "npc-movement-v1"
	return value

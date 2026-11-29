extends "res://tests/movement_cases.gd"
const AttackData = preload("res://scripts/data/enemy_attacks.gd")
const Contact = preload("res://scripts/combat/melee_contact.gd")
const Policy = preload("res://scripts/rule/enemy_melee_policy.gd")
var attacks: RefCounted
var resolver: RefCounted
var attack_trace: Array = []

class MissingSpace:
	extends Node
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return null

class Resolution:
	extends RefCounted
	var restrictions := {}
	var receipts := {}
	var calls := 0
	var fail_ack := false
	var outcome := "hit"
	var door := {"ok":true,"id":"course-door","revision":1,"closed":true,"moving":false,"eligible":true,"position":Vector3(5,0.9,-7),"provenance":"controlled IMP-042 door surface/state"}
	func attack_restrictions(r: Dictionary) -> Dictionary:
		return {"ok":true,"paralyzed":false,"disabled":false,"knockback":false,"block_start":false,"interrupt":false,"provenance":"controlled MAGIC/COMBAT restrictions; cosmetic hurt is absent"}.merged(restrictions.get(r.actor,{}),true)
	func attack_door(_r: Dictionary) -> Dictionary: return door.duplicate(true)
	func attack_resolve(r: Dictionary) -> Dictionary:
		calls += 1
		if not receipts.has(r.operation): receipts[r.operation] = {"ok":true,"operation":r.operation,"kind":"door-request" if r.intent.purpose == "door-bash" else outcome,"controlled":true,"completed":["controlled-contact-ack"],"provenance":"Controlled IMP-019/042 receipt; no health/door mutation"}
		if fail_ack: return {"ok":false,"kind":"controlled_lost_ack"}
		return receipts[r.operation].duplicate(true)
class AttackFacts:
	extends "res://tests/movement_cases.gd".MotionFacts
	var source_index := 0
	func movement_attack_source(r: Dictionary) -> Dictionary:
		return {"ok":true,"source":r.sources[mini(source_index,r.sources.size()-1)].duplicate(true),"provenance":"Controlled RULE-012 source selector; actual ITEM identities"}
func create_capabilities() -> RefCounted:
	var value := AttackFacts.new(); value.physical_core = weakref(core); return value
func validate_course_publication(controller: RefCounted) -> void:
	var path: String = controller.mods.root.path_join("Mods/NPC/attacks.json")
	var original := FileAccess.get_file_as_string(path)
	var bad: Dictionary = JSON.parse_string(original); bad.entries[0].value.interval_min = 4000
	write(path,JSON.stringify(bad)); controller.mods.rescan(); controller.check_content()
	check("attack invalid mod policy blocks atomic publication",[false,-1],[controller.prepared_content.get("ok",false),controller.providers.definitions.content_ticket()])
	bad = JSON.parse_string(original); bad.entries[0].value.interval_divisor = {}
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	write(path,JSON.stringify(bad)); controller.mods.rescan(); controller.check_content()
	OS.remove_logger(monitor)
	check("attack malformed divisor blocks publication without script error",[false,-1,0],[controller.prepared_content.get("ok",false),controller.providers.definitions.content_ticket(),monitor.errors.size()])
	write(path,original); controller.mods.rescan(); controller.check_content()
	check("attack repaired mod policy prepares",true,controller.prepared_content.get("ok",false))
	var mappings_path: String = controller.mods.root.path_join("Mods/NPC/attack-mappings.json")
	var mappings_original := FileAccess.get_file_as_string(mappings_path)
	var mappings: Dictionary = JSON.parse_string(mappings_original)
	var attributes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.attributes.duplicate(true)
	attributes.speed = 0
	mappings.entries[0].value.attributes = attributes
	write(mappings_path,JSON.stringify(mappings)); controller.mods.rescan(); controller.check_content()
	check("attack zero permanent Speed blocks publication",[false,-1],[controller.prepared_content.get("ok",false),controller.providers.definitions.content_ticket()])
	write(mappings_path,mappings_original); controller.mods.rescan(); controller.check_content()
	check("attack positive permanent Speed repairs publication",true,controller.prepared_content.get("ok",false))
func configure_services() -> void:
	super.configure_services()
	provider.services[-1].enemy_contexts.authored.append("minimum-speed")
	resolver = Resolution.new()
	provider.services.append({"role":"controlled-attack-resolution","owner":"COMBAT","provider":resolver,"lifetime":"session","ready":true,"required":true,"enemy_attack_resolution":true})
func publish_course(mods: RefCounted) -> void:
	super.publish_course(mods)
	var path: String = mods.root.path_join("Mods/NPC/mod.json")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	package.capabilities.append("data."+AttackData.VERSION); package.content.append_array(["attacks.json","attack-mappings.json"])
	write(path,JSON.stringify(package))
	write(mods.root.path_join("Mods/NPC/attack-mappings.json"),JSON.stringify({"domain":EnemyData.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"course-monster","value":{"movement":"door-capable","attack":"stock"}}]}))
	write(mods.root.path_join("Mods/NPC/attacks.json"),JSON.stringify({"domain":AttackData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"windup_ns":250000000}}]}))
	write(mods.root.path_join("Overrides/attacks.json"),JSON.stringify({"domain":AttackData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"windup_ns":375000000}}]}))
	var slots_path: String = mods.root.path_join("Mods/NPC/slots.json")
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(slots_path))
	var minimum: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	minimum.attributes.speed = 1
	var slot: Dictionary = slots.entries[0].value.duplicate(true)
	slot.archetypes = ["course-minimum-speed"]; slot.poses = [npc_pose(45)]
	slots.entries.append_array([{"id":"course-minimum-speed","value":minimum},{"id":"minimum-speed","value":slot}])
	write(slots_path,JSON.stringify(slots))
func update_attack(ns := 62500000, move := false) -> Dictionary:
	core.gates.release(frame_hold,"sensing-fixture")
	var packet: Dictionary = core.calendar_interval(shell_owner,ns)
	var result: Dictionary = core.calendar.ordinary(shell_owner,packet)
	if result.ok: result = sensing.advance(packet)
	if result.ok: result = attacks.advance(packet)
	if result.ok and move: result = core.movement.advance(packet)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	return result
func state() -> Dictionary: return attacks.projection(scope,observer).get("state",{})
func active() -> Dictionary: return state().get("attack",{})
func combat_draws() -> int: return int(core.randomness.snapshot().sources.combat.logical_count)
func reset_attack() -> void:
	attacks._states.erase(observer)
	resolver.restrictions[observer] = {}
func admit() -> Dictionary:
	for index in 128:
		var value := update_attack()
		if not value.ok: return value
		if not active().is_empty() and active().phase == "windup": return {"ok":true}
	return {"ok":false,"kind":"not_admitted"}
func finish_attack() -> Dictionary:
	for index in 32:
		var value := update_attack(100000000)
		if not value.ok: return value
		if not active().is_empty() and active().phase in ["finished","cancelled"]: return {"ok":true}
	return {"ok":false}
func geometry_checks(shell: Control) -> void:
	attacks = core.combat; movement = core.movement; motion_provider = provider
	resolver.restrictions[other] = {"disabled":true}
	var registry: RefCounted = shell.controller.providers.definitions
	var published: Dictionary = registry.query(AttackData.DOMAIN,"profiles","stock").record
	check("attack loose precedence",[375000000.0,"@loose"],[float(published.value.windup_ns),published.fields.windup_ns.provider])
	check("attack package provenance",true,published.contributors.any(func(c: Dictionary): return c.provider == "npc.course"))
	var malformed_rejected := true
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	for operand in ["interval_min","interval_max","level_factor","level_anchor","gate_offset","interval_divisor","gate_divisor","speed_floor"]:
		for malformed in [{},[],null,true,"980",-1,1.5]:
			var value: Dictionary = published.value.duplicate(true); value[operand] = malformed
			if AttackData.new().validate_record("bad",value).is_empty(): malformed_rejected = false
	OS.remove_logger(monitor)
	check("attack malformed arithmetic operands reject without errors",true,malformed_rejected and monitor.errors.is_empty())
	check("attack zero live Speed retains positive timing",true,Policy.timing(published.value,1,0).windup_ns > 0 and Policy.timing(published.value,1,0).recovery_ns > 0)
	var minimum: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"minimum-speed","context":"authored","slot":"minimum-speed","archetype":"course-minimum-speed","layout_ticket":layout_ticket})
	check("attack minimum permanent Speed constructs real actor",true,minimum.ok)
	if minimum.ok:
		var capabilities: Dictionary = core.actors.attack_capabilities(scope,minimum.actor)
		check("attack minimum permanent Speed reaches CHAR",true,capabilities.ok and capabilities.permanent_speed == 1)
		var updated := update_attack()
		check("attack minimum Speed without intent updates COMBAT",true,updated.ok and updated.get("actors",{}).get(minimum.actor,{}).get("kind") == "no_intent")
		core.enemies.cancel(provider,scope,"minimum-speed")
	var bad: Dictionary = published.value.duplicate(true); bad.windup_ns = 0
	check("attack zero animation rejects",false,AttackData.new().validate_record("bad",bad).is_empty())
	bad = published.value.duplicate(true); bad.interval_min = bad.interval_max+1
	check("attack unordered interval rejects",false,AttackData.new().validate_record("bad",bad).is_empty())
	bad = published.value.duplicate(true); bad.prediction_metres = 2
	check("attack unbounded prediction rejects",false,AttackData.new().validate_record("bad",bad).is_empty())
	check("attack wrong random consumer rejects",false,core.randomness.source(scope,provider,"combat").ok)
	await move_target(Vector3(5,0.91,-7))
	face(observer,Vector3.FORWARD)
	check("attack metre scale contact",true,contact(true).kind == "contact")
	var missing_space := MissingSpace.new()
	core.enemies.placement.assembly = missing_space
	check("attack missing required geometry is technical",false,contact(true).ok)
	core.enemies.placement.assembly = loc; missing_space.free()
	check("attack admits real source and target",true,admit().ok)
	if active().is_empty(): evidence.attack_failure = state(); return
	var captured: Dictionary = active().duplicate(true)
	check("attack captured player identity","player",captured.intent.target)
	check("attack captured positive timing",true,captured.windup_ns > 0 and captured.recovery_ns > 0)
	var remaining: int = state().remaining_ns
	var count := combat_draws()
	core.gates.release(frame_hold,"sensing-fixture")
	var duplicate: Dictionary = attacks.advance(core._calendar_current)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("attack duplicate packet no draws",count,combat_draws())
	check("attack duplicate packet no progression",remaining,state().remaining_ns)
	check("attack duplicate packet retained",true,duplicate.ok)
	check("attack actual movement permission",{"mode":"reduced","multiplier":0.5},attacks.movement_permission(observer))
	check("attack skipped marker settles",true,update_attack(1000000000).ok and active().marker and active().phase == "finished")
	check("attack controlled hit retained",["hit",true],[active().outcome.kind,active().outcome.controlled])
	check("attack retained result uses stable ID",true,preload("res://scripts/mod/package_library.gd").valid_id(captured.id) and attacks.result(scope,captured.id).receipt.marker)
	check("attack interval progresses beside animation",true,state().remaining_ns == maxi(0,remaining-1000000000))
	var receipts: int = resolver.receipts.size()
	check("attack completed outcome not replayed",true,update_attack().ok and resolver.receipts.size() == receipts)
	attack_trace.append(active().duplicate(true))
	await geometry_boundaries()
	await attack_lifecycle_checks()
	await door_attack_checks()
	await pacing_and_movement_checks()
	await retarget_and_scaling_checks()
	await source_owner_checks()
	await retirement_checks()
	evidence.attack_trace = attack_trace
	evidence.controlled_resolution_receipts = resolver.receipts.size()
func contact(start: bool) -> Dictionary:
	return Contact.query(core,scope,observer,"player",layout_ticket,attacks.profile(observer).value,start)
func geometry_boundaries() -> void:
	reset_attack()
	var origin := position()
	var p: Dictionary = attacks.profile(observer).value
	check("attack strict start angle",[true,false,false],[Contact.within_cone(Vector3.FORWARD,Vector3(sin(deg_to_rad(22.499)),0,-cos(deg_to_rad(22.499))),22.5),Contact.within_cone(Vector3.FORWARD,Vector3(sin(deg_to_rad(22.5)),0,-cos(deg_to_rad(22.5))),22.5),Contact.within_cone(Vector3.FORWARD,Vector3(sin(deg_to_rad(22.501)),0,-cos(deg_to_rad(22.501))),22.5)])
	check("attack strict commitment angle",[true,false],[Contact.within_cone(Vector3.FORWARD,Vector3(sin(deg_to_rad(35.155)),0,-cos(deg_to_rad(35.155))),35.156),Contact.within_cone(Vector3.FORWARD,Vector3(sin(deg_to_rad(35.157)),0,-cos(deg_to_rad(35.157))),35.156)])
	await move_target(origin+Vector3(0,0,-2.56))
	check("attack outside capsule reach misses","miss",contact(false).kind)
	await move_target(origin+Vector3(0,0,-2.54))
	check("attack surface within reach qualifies","contact",contact(false).kind)
	await move_target(origin+Vector3(0,0,0.2))
	check("attack close rear has no bypass",false,Contact.within_cone(Vector3.FORWARD,Vector3(0,0,0.2),p.commit_degrees))
	check("attack actual rear overlap misses","miss",contact(false).kind)
	var omni: Dictionary = p.duplicate(true); omni.commit_degrees = 180
	check("attack explicit mod omnidirectional contact","contact",Contact.query(core,scope,observer,"player",layout_ticket,omni,false).kind)
	await move_target(origin+Vector3(0,0,-0.2))
	check("attack front overlap contact","contact",contact(false).kind)
	await move_target(origin+Vector3(0,0,-2))
	var wall := blocker(origin+Vector3(0,0,-1),Vector3(4,5,0.1))
	await mutation(func(): pass)
	check("attack solid wall blocks","blocked",contact(false).kind)
	wall.free(); await mutation(func(): pass)
	var low := blocker(origin+Vector3(0,-0.5,-1),Vector3(4,1,0.1))
	await mutation(func(): pass)
	check("attack exposed upper contact","contact",contact(false).kind)
	low.free(); await mutation(func(): pass)
	var other_body: CharacterBody3D = core.enemies.placement._bodies[other].node
	var old := other_body.position
	await mutation(func(): other_body.position = origin+Vector3(0,0,-1))
	check("attack interposing body blocks","blocked",contact(false).kind)
	await mutation(func(): other_body.position = old)
	await move_target(origin+Vector3(0,4,-1))
	check("attack vertical separation misses","miss",contact(false).kind)
	await move_target(origin+Vector3(0,1.7,-1))
	var floor_block := blocker(origin+Vector3(0,0.6,-0.5),Vector3(8,0.1,8))
	await mutation(func(): pass)
	check("attack solid floor blocks elevated target","blocked",contact(false).kind)
	floor_block.free(); await mutation(func(): pass)
	await move_target(origin+Vector3(0,0,-2.7))
	p.prediction_metres = 0.5
	check("attack prediction start only",["contact","miss"],[Contact.query(core,scope,observer,"player",layout_ticket,p,true).kind,Contact.query(core,scope,observer,"player",layout_ticket,p,false).kind])
	await move_target(Vector3(5,0.91,-7))
func attack_lifecycle_checks() -> void:
	reset_attack(); check("attack retry setup",true,admit().ok)
	var draws := combat_draws()
	resolver.fail_ack = true
	check("attack partial technical failure explicit",false,update_attack(500000000).ok)
	var count: int = resolver.receipts.size()
	var frozen: Dictionary = active().duplicate(true)
	resolver.fail_ack = false
	core.gates.release(frame_hold,"sensing-fixture")
	var retry: Dictionary = attacks.advance(core._calendar_current)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("attack same packet resumes obligation",true,retry.ok and active().pending.is_empty())
	check("attack technical retry no new settlement",count,resolver.receipts.size())
	check("attack technical retry no random replay",draws,combat_draws())
	check("attack technical retry retains marker and time",[true,frozen.elapsed_ns],[active().marker,active().elapsed_ns])
	reset_attack(); check("attack production recovery setup",true,admit().ok)
	resolver.fail_ack = true
	core.gates.release(frame_hold,"sensing-fixture")
	var production: bool = shell_owner.advance_calendar(0.5)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("attack production failure freezes new time without retiring owners",true,not production and not shell_owner._attack_recovery_packet.is_empty() and core.snapshot().ready and core.gates.safe)
	var packet: Dictionary = core._calendar_current.duplicate(true)
	check("attack production recovery blocks later frame",true,not shell_owner.advance_calendar(0.5) and core._calendar_current == packet)
	resolver.fail_ack = false
	core.gates.release(frame_hold,"sensing-fixture")
	var resumed: Dictionary = shell_owner.retry_enemy_attacks()
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("attack production recovery retries retained packet",true,resumed.ok and shell_owner._attack_recovery_packet.is_empty() and active().pending.is_empty() and core._calendar_current == packet)
	reset_attack(); check("attack paralysis setup",true,admit().ok)
	var remaining: int = state().remaining_ns
	resolver.restrictions[observer] = {"paralyzed":true}
	check("attack paralysis cancels and freezes",true,update_attack(500000000).ok and active().phase == "cancelled" and state().remaining_ns == remaining)
	resolver.restrictions[observer] = {}
	check("attack paralysis cannot resume old swing",true,update_attack().ok and active().phase == "cancelled")
	reset_attack(); check("attack knockback setup",true,admit().ok)
	remaining = state().remaining_ns
	resolver.restrictions[observer] = {"knockback":true}
	check("attack knockback progresses active swing",true,update_attack(500000000).ok and active().marker and not active().cancelled and state().remaining_ns < remaining)
	reset_attack(); check("attack pause setup",true,admit().ok)
	var before: Dictionary = state().duplicate(true)
	check("attack pause freezes owner",false,attacks.advance(core._calendar_current).ok)
	check("attack pause retains timeline",before,state())
	remaining = state().remaining_ns
	check("attack controlled restore cancels windup",true,attacks.cancel_unreleased_for_restore(scope).ok and active().phase == "cancelled" and state().remaining_ns == remaining)
	reset_attack(); check("attack target loss setup",true,admit().ok)
	var id: String = active().intent.target
	await move_target(Vector3(15,0.91,-15))
	check("attack lost target is retained miss",true,update_attack(500000000).ok and active().intent.target == id and active().outcome.kind == "miss")
	await move_target(Vector3(5,0.91,-7))
	reset_attack(); check("attack disabled setup",true,admit().ok)
	resolver.restrictions[observer] = {"disabled":true}
	remaining = state().remaining_ns
	check("attack disabled cancels freezes",true,update_attack().ok and active().phase == "cancelled" and state().remaining_ns == remaining)
	resolver.restrictions[observer] = {}
func door_attack_checks() -> void:
	# NPC's explicit prior checked route observation; contact/state are re-queried.
	reset_attack()
	await move_target(Vector3(5,0.91,-9))
	provider.contexts[observer+":player"] = {"invisibility":true}
	resolver.door.position = position()+Vector3.FORWARD*1.8
	provider.door = {"ok":true,"found":true,"id":"course-door","revision":1,"position":resolver.door.position,"closed":true,"moving":false,"locked":true,"held":false,"bash_eligible":true,"useful":true,"provenance":"controlled LOC useful blocked route; IMP-042 pending"}
	update_attack()
	core.gates.release(frame_hold,"sensing-fixture")
	var offered: Dictionary = movement._doors(observer,{"doors":{}},sensing.projection(scope,observer),movement.profile(observer).value,core.enemies.movement_actor(scope,observer),Vector3(5,0.91,-9))
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("attack movement offers explicit bash",true,offered.ok and offered.kind == "combat_bash_intent")
	check("attack explicit bash admits shared cadence",true,admit().ok and active().intent.purpose == "door-bash")
	var remaining: int = state().remaining_ns
	resolver.door.moving = true
	check("attack moving door skips without reset",true,update_attack(500000000).ok and active().outcome.kind == "door_skipped" and state().remaining_ns == maxi(0,remaining-500000000))
	check("attack changed door invalidates future bash intent",false,movement._bash_intents.has(observer))
	resolver.door.moving = false
	core.movement._bash_intents.clear()
	provider.door = {"ok":true,"found":false}
	provider.contexts.erase(observer+":player")
	await move_target(Vector3(5,0.91,-7))
	reset_attack(); check("attack ordinary miss cannot bash setup",true,admit().ok)
	await move_target(Vector3(15,0.91,-15))
	check("attack ordinary miss never substitutes door",true,update_attack(500000000).ok and active().intent.purpose == "actor-melee" and active().outcome.kind == "miss")
	await move_target(Vector3(5,0.91,-7))
func pacing_and_movement_checks() -> void:
	var p: Dictionary = attacks.profile(observer).value
	check("attack inclusive interval endpoints",[1530612245,3061224490],[Policy.interval_ns(p,1500,10,0),Policy.interval_ns(p,3000,10,0)])
	check("attack reflex signs",[612244898,2448979592],[Policy.interval_ns(p,1500,10,-900),Policy.interval_ns(p,1500,10,900)])
	check("attack level adjustment and zero floor",[1020408163,0],[Policy.interval_ns(p,1500,20,0),Policy.interval_ns(p,1500,1000000,0)])
	var opportunities := 0
	for draw in 100:
		if Policy.opportunity_passes(p,100,draw): opportunities += 1
	check("attack unbiased speed gate relationship",82,opportunities)
	opportunities = 0
	for draw in 8:
		if Policy.opportunity_passes(p,0,draw): opportunities += 1
	check("attack speed floor opportunity",1,opportunities)
	check("attack extreme positive timing clamp",[46875000,3000000000],[Policy.timing(p,1,1000000).windup_ns,Policy.timing(p,1000000,0).windup_ns])
	reset_attack()
	var count := combat_draws()
	check("attack half opportunity tick consumes no draw",true,update_attack(31250000).ok and combat_draws() == count)
	check("attack complete opportunity tick uses independent gate",true,update_attack(31250000).ok and combat_draws() > count)
	reset_attack(); count = combat_draws()
	await move_target(Vector3(30,0.91,-30))
	check("attack rejected geometry no random draw",true,update_attack(1000000000).ok and combat_draws() == count and active().is_empty())
	await move_target(Vector3(5,0.91,-7))
	reset_attack(); check("attack captured timeline setup",true,admit().ok)
	var captured: Dictionary = active().duplicate(true)
	var profile_id: String = core.enemies.movement_actor(scope,observer).attack
	# Controlled timing change after publication tests owner capture, not live MOD.
	attacks._profiles[profile_id].windup_ns = 1000000
	check("attack later timing cannot alter active swing",true,update_attack(62500000).ok and active().windup_ns == captured.windup_ns and active().intent == captured.intent)
	attacks._profiles[profile_id] = p.duplicate(true)
	reset_attack()
	var zero: Dictionary = p.duplicate(true); zero.interval_min = 0; zero.interval_max = 0; zero.level_factor = 0
	# Average player's published reflex is zero. The fixture validates this input.
	check("attack actual CHAR cadence context",0,core.actors.enemy_cadence_context(scope).adjustment)
	attacks._profiles[profile_id] = zero
	check("attack zero interval admission",true,admit().ok and state().remaining_ns == 0)
	var id: String = active().id
	check("attack zero interval unfinished recovery blocks restart",true,update_attack(500000000).ok and active().id == id and active().phase == "recovery")
	check("attack slow frame no queued burst",true,update_attack(1000000000).ok and active().id == id and active().phase == "finished")
	reset_attack()
	var always: Dictionary = zero.duplicate(true); always.gate_offset = 0; always.gate_divisor = 1000000
	attacks._profiles[profile_id] = always
	var serial: int = attacks._serial
	count = combat_draws()
	check("attack slow frame crosses newly admitted marker once",true,update_attack(1000000000).ok and attacks._serial == serial+1 and active().phase == "finished" and active().start_offset_ns == 62500000 and combat_draws() == count+2)
	reset_attack()
	var never: Dictionary = zero.duplicate(true); never.gate_offset = 1000000
	attacks._profiles[profile_id] = never
	count = combat_draws()
	check("attack slow frame schedules sixteen independent failed gates",true,update_attack(1000000000).ok and active().is_empty() and combat_draws() == count+16)
	attacks._profiles[profile_id] = p.duplicate(true)
	reset_attack()
	var held: Dictionary = p.duplicate(true); held.movement = "hold"
	attacks._profiles[profile_id] = held
	check("attack movement hold admits",true,admit().ok)
	var before := position()
	check("attack real movement consumes COMBAT hold",true,update_attack(62500000,true).ok and position() == before and movement.projection(scope,observer).result.kind == "attack_hold")
	attacks._profiles[profile_id] = p.duplicate(true)
	reset_attack()
	# Reduced movement is checked with a reachable early-initiation extension.
	var moving: Dictionary = p.duplicate(true); moving.prediction_metres = 0.5
	attacks._profiles[profile_id] = moving
	await move_target(position()+Vector3(0,0,-2.7))
	check("attack moving profile admits prediction",true,admit().ok)
	before = position(); id = active().id
	var moved := update_attack(50000000,true)
	check("attack real reduced movement preserves captured swing",true,moved.ok and position().distance_to(before) > 0 and position().distance_to(before) <= 0.1 and active().id == id)
	attacks._profiles[profile_id] = p.duplicate(true)
	# MOVE alone remains pose writer; return through its real motor, not teleport.
	await move_target(position()+Vector3(0,0,-2))
	reset_attack()
func retarget_and_scaling_checks() -> void:
	reset_attack()
	check("attack retarget setup",true,admit().ok)
	var captured: Dictionary = active().intent.duplicate(true)
	provider.relations[observer+":player"] = {"allowed":false}
	sensing.apply_settings({"npc/infighting":true})
	check("attack AI target change does not redirect",true,update_attack(500000000).ok and active().intent == captured and active().marker)
	check("attack AI selection changed independently",true,sensing.projection(scope,observer).target != captured.target)
	provider.relations.clear(); sensing.apply_settings({"npc/infighting":false})
	reset_attack()
	var good := true
	for index in 32:
		var made: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"attack-crowd-"+str(index),"context":"authored","slot":"crowd-"+str(index),"archetype":"course-monster","layout_ticket":layout_ticket})
		if not made.ok: good = false; evidence.crowd_failure = made; break
		resolver.restrictions[made.actor] = {"disabled":true}
	check("attack full composition bounded roster constructed",true,good and core.enemies.sensory_roster(scope).size() == 34)
	var started := Time.get_ticks_usec()
	for index in 10:
		if not update_attack(50000000).ok: good = false
	evidence.attack_scaling = {"actors":core.enemies.sensory_roster(scope).size(),"updates":10,"usec":Time.get_ticks_usec()-started,"scope":"Complete current adapter composition; 32 attack-disabled real actors plus two encounter actors, not full population/game entry"}
	check("attack complete composition ten updates",true,good)
	reset_attack()
func source_owner_checks() -> void:
	var participant := preload("res://tests/item_equipment_cases.gd").Participant.new()
	participant.items = core.items; participant.actors = core.actors
	var binding := {"role":"attack-source-fixture","owner":"DEV","provider":participant,"ready":true,"required":true,"lifetime":"session","item_contexts":[{"id":observer,"custody":observer,"pool":["dfu-item-113"],"worn":true,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"equipment":{"contract":"equipment-transition-v1","actor":observer,"layout":"stock","provider":"controlled.equipment-v1","condition_providers":{"wear":"controlled.combat-v1"},"condition_participants":["controlled.breaks-v1","controlled.protected-v1"]}}]}
	check("attack ITEM controlled mutation participant binds",true,core.items.bind_services(scope,[core.items.service_binding(),binding]).ok)
	var base := {"session":scope,"context":observer}
	var inventory: Dictionary = core.items.collections.execute(participant,base.merged({"request":"attack-inventory","action":"create","name":"inventory"}))
	check("attack real ITEM inventory created",true,inventory.ok)
	if not inventory.ok: evidence.source_owner_failure = inventory; return
	var made: Dictionary = core.items.construct(participant,base.merged({"request":"attack-weapon","profile":"dfu-item-113","body":"male-human","category":"weapon","quantity":1,"style":"default","material":"steel","condition":5}))
	check("attack real ITEM weapon created",true,made.ok)
	if not made.ok: evidence.source_owner_failure = made; return
	var inserted: Dictionary = core.items.collections.execute(participant,base.merged({"request":"attack-insert","action":"insert","id":made.record.id,"quantity":1,"destination":inventory.collection.id,"mode":"no_stack"}))
	check("attack real ITEM weapon inserted",true,inserted.ok)
	var context := base.merged({"actor":observer,"layout":"stock","inventory":inventory.collection.id})
	var item: Dictionary = core.items.inspect(scope,made.record.id).record
	var equipment: Dictionary = core.items.equipment.projection(participant,context)
	check("attack natural before source replacement",true,admit().ok and active().intent.source.kind == "natural")
	var equipped: Dictionary = core.items.equipment.execute(participant,context.merged({"request":"attack-equip","action":"equip","id":item.id,"item_revision":item.revision,"equipment_revision":equipment.revision,"slot":"","displace":true}))
	check("attack real ITEM equipment changes source",true,equipped.ok)
	if not equipped.ok: evidence.source_owner_failure = equipped; return
	check("attack source replacement cancels unfinished",true,update_attack().ok and active().phase == "cancelled" and active().cancellation == "source_changed")
	provider.source_index = 1; reset_attack()
	check("attack real equipped weapon captured",true,admit().ok and active().intent.source.kind == "weapon")
	var source: Dictionary = active().intent.source.duplicate(true)
	item = core.items.inspect(scope,item.id).record
	equipment = core.items.equipment.projection(participant,context)
	var wear := context.merged({"request":"attack-break","action":"wear","id":item.id,"item_revision":item.revision,"equipment_revision":equipment.revision,"amount":2147483647,"profile":"","provider":"controlled.combat-v1","outcome":"attack-break-outcome"})
	participant.condition_outcomes[wear.outcome] = wear.duplicate(true)
	var broken: Dictionary = core.items.condition.execute(participant,wear)
	check("attack real ITEM weapon breaks",true,broken.ok)
	if not broken.ok: evidence.source_owner_failure = broken; return
	check("attack broken source cancels without unarmed fallback",true,update_attack().ok and active().phase == "cancelled" and active().intent.source == source)
	provider.source_index = 0; reset_attack()
	for kind in ["ineffective","zero"]:
		resolver.outcome = kind
		check("attack controlled "+kind+" setup",true,admit().ok)
		check("attack controlled "+kind+" stays distinct",true,finish_attack().ok and active().outcome.kind == kind)
		reset_attack()
	resolver.outcome = "hit"
func retirement_checks() -> void:
	var original: String = observer
	resolver.restrictions[original] = {"disabled":true}
	observer = other; reset_attack(); face(observer,Vector3.FORWARD)
	await move_target(position()+Vector3.FORWARD*2)
	check("attack retired actor setup",true,admit().ok)
	var id: String = active().id
	resolver.fail_ack = true
	check("attack retirement retains committed obligation setup",false,update_attack(500000000).ok)
	var completed: int = resolver.receipts.size()
	core.enemies.cancel(provider,scope,"sense-two")
	check("attack actor removal immediately cancels unfinished",true,active().cancelled and not active().pending.is_empty())
	resolver.fail_ack = false
	core.gates.release(frame_hold,"sensing-fixture")
	var recovered: Dictionary = attacks.advance(core._calendar_current)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("attack retired actor obligation recovers once",true,recovered.ok and resolver.receipts.size() == completed and not attacks._states.has(observer))
	check("attack completed result survives actor retirement",true,attacks.result(scope,id).receipt.cancelled and attacks.result(scope,id).receipt.outcome.controlled)
	observer = original; resolver.restrictions[original] = {}
	await move_target(Vector3(5,0.91,-7)); reset_attack()
func settings_checks(_shell: Control) -> void: pass
func result(fixture: Dictionary) -> Dictionary:
	if attacks != null and core.snapshot().session != scope:
		check("attack session retirement clears state",true,attacks._states.is_empty() and attacks._outcomes.is_empty())
		check("attack stale session callback cannot resolve",false,attacks.result(scope,"enemy-melee-1").ok)
		check("attack retired stock recovery cannot resume",true,not shell_owner.retry_enemy_attacks().ok and shell_owner._attack_recovery_hold == 0)
	var value: Dictionary = super.result(fixture)
	value.fixture = "enemy-attacks-v1"
	return value
func render_sensing(shell: Control) -> void:
	var interactive: bool = review_fixture.get("interactive_review",false)
	var focus_hold: int = shell_owner._focus_hold
	shell.fixture.interactive_review = true
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("attack explicit review focus isolation",focus_hold,shell_owner._focus_hold)
	shell.fixture.interactive_review = false
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var ordinary_hold: bool = shell_owner._focus_hold != 0
	shell._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	check("attack ordinary focus preserved",true,ordinary_hold and shell_owner._focus_hold == 0)
	shell.fixture.interactive_review = true # Only this disposable timed course.
	var hidden: Array[CanvasItem] = []
	for child in shell.get_children():
		if child is CanvasItem and child.visible: hidden.append(child); child.hide()
	var hud: int = core.gates.acquire("attack-review",scope,["hud","input"])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var camera := Camera3D.new()
	core.enemies.placement.add_child(camera)
	camera.position = Vector3(11,7,2); camera.look_at(Vector3(5,0,-6))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL; camera.size = 9; camera.h_offset = -2.0; camera.current = true
	for mesh in loc.find_children("*","MeshInstance3D",true,false):
		var material := StandardMaterial3D.new(); material.albedo_color = Color(0.12,0.16,0.22); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = material
	var visible: Array = []
	for body in [core.enemies.placement._bodies[observer].node,player_body]:
		var mesh := MeshInstance3D.new(); var capsule := CapsuleMesh.new(); capsule.radius = 0.3; capsule.height = 1.8; mesh.mesh = capsule
		var material := StandardMaterial3D.new(); material.albedo_color = Color.SKY_BLUE if body == player_body else Color.SEA_GREEN; material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mesh.material_override = material
		body.add_child(mesh); visible.append(mesh)
		var facing := MeshInstance3D.new(); var nose := BoxMesh.new(); nose.size = Vector3(0.12,0.12,0.6); facing.mesh = nose; facing.position = Vector3(0,0.3,-0.5); facing.material_override = material; body.add_child(facing)
		var tag := Label3D.new(); tag.text = "PLAYER · intended target" if body == player_body else "ENEMY · COMBAT timeline"; tag.position.y = 1.5; tag.font_size = 30; tag.pixel_size = 0.008; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; body.add_child(tag)
	var blade := MeshInstance3D.new(); var blade_shape := BoxMesh.new(); blade_shape.size = Vector3(0.08,0.08,1.1); blade.mesh = blade_shape; blade.position = Vector3(0.42,0.2,-0.5)
	var blade_material := StandardMaterial3D.new(); blade_material.albedo_color = Color.WHITE; blade_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; blade.material_override = blade_material
	core.enemies.placement._bodies[observer].node.add_child(blade)
	var panel := PanelContainer.new(); panel.position = Vector2(20,20); panel.custom_minimum_size.x = 420
	var style := StyleBoxFlat.new(); style.bg_color = Color(0.025,0.04,0.065,0.96)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,18)
	panel.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation",10); panel.add_child(column)
	var title := Label.new(); title.text = "ATTACK COMMITMENT"; title.add_theme_font_size_override("font_size",24); column.add_child(title)
	var subtitle := Label.new(); subtitle.text = "IMP-020 / Increment 4 · bounded encounter\nReal CHAR / ITEM / MOVE / LOC bodies"; column.add_child(subtitle)
	var label := Label.new(); label.add_theme_font_size_override("font_size",17); column.add_child(label)
	var bar := ProgressBar.new(); bar.custom_minimum_size = Vector2(380,22); bar.show_percentage = false; column.add_child(bar)
	var controls := {"paused":false,"paralyzed":false,"knockback":false,"far":false}
	if interactive:
		for key in controls:
			var button := CheckBox.new(); button.text = {"paused":"Pause eligible simulation","paralyzed":"Paralysis (cancel + freeze interval)","knockback":"Knockback (block starts, keep swing)","far":"Move target outside reach"}[key]
			button.toggled.connect(func(value: bool): controls[key] = value)
			column.add_child(button)
	var note := Label.new(); note.text = "Gold: wind-up · Red: committed marker\nGreen: recovery / ready\n\nCONTROLLED hit-resolution acknowledgements\nNo damage, door mutation, native SAVE or full entry.\nInput and elapsed steps are simulated."; note.add_theme_color_override("font_color",Color(0.72,0.78,0.85)); column.add_child(note)
	if interactive: note.text = "CONTROLLED acknowledgements · no damage / SAVE.\nSimulated input. Close this window when finished."
	shell.add_child(panel)
	reset_attack(); face(observer,Vector3.FORWARD)
	await move_target(Vector3(5,0.91,-7))
	write(sandbox.path_join("review-ready.json"),JSON.stringify({"session":scope,"actor":observer,"target":"player","controlled_resolution":true,"window_id":DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)}))
	var frames := 0; var markers := {}; var windups := {}; var recoveries := {}; var elapsed := 0.0
	var first_receipts: int = resolver.receipts.size()
	while is_instance_valid(shell) and core.snapshot().session == scope:
		if not controls.paused:
			resolver.restrictions[observer] = {"paralyzed":controls.paralyzed,"knockback":controls.knockback}
			player_body.position = Vector3(5,0.91,-9 if controls.far else -7)
			var value := update_attack(50000000)
			if not value.ok: evidence.review_failure = value
			elapsed += 0.05
		var a := active()
		var phase: String = a.get("phase","waiting")
		if phase == "windup": windups[a.id] = true
		if phase == "recovery": recoveries[a.id] = true
		if a.get("marker",false): markers[a.id] = true
		var marker_flash: bool = not a.is_empty() and a.get("marker",false) and a.elapsed_ns < a.windup_ns+100000000
		visible[0].material_override.albedo_color = Color.GOLD if phase == "windup" else (Color.TOMATO if marker_flash else Color.SEA_GREEN)
		blade.rotation.y = 0 if a.is_empty() else lerpf(-1.2,0.8,minf(1,float(a.elapsed_ns)/float(a.windup_ns)))
		bar.value = 0 if a.is_empty() else minf(100,100.0*float(a.elapsed_ns)/float(a.windup_ns+a.recovery_ns))
		label.text = "Actor: %s\nAttack: %s\nIntended: %s · source: %s\n\nPhase: %s · marker crossed: %s\nInterval remaining: %.3f eligible s\nWind-up / recovery: %.3f / %.3f s\nOutcome: %s\n\nCommitted receipts: %d · elapsed %.2f s" % [observer,a.get("id","waiting"),a.get("intent",{}).get("target","none"),a.get("intent",{}).get("source",{}).get("kind","none"),phase,str(a.get("marker",false)),float(state().get("remaining_ns",0))/1e9,float(a.get("windup_ns",0))/1e9,float(a.get("recovery_ns",0))/1e9,a.get("outcome",{}).get("kind","pending"),resolver.receipts.size()-first_receipts,elapsed]
		frames += 1
		if interactive and frames == 3:
			RenderingServer.force_draw(false)
			shell.get_viewport().get_texture().get_image().save_png(sandbox.path_join("interactive-review.png"))
		if interactive and frames%20 == 0:
			write(sandbox.path_join("review-state.json"),JSON.stringify({"frames":frames,"elapsed":elapsed,"phase":phase,"marker":a.get("marker",false),"interval_ns":state().get("remaining_ns",0),"receipts":resolver.receipts.size()-first_receipts,"controls":controls.duplicate(),"controlled":true}))
		if (not interactive and frames >= 160) or (review_fixture.get("review_smoke",false) and frames >= 160): break
		await shell.get_tree().create_timer(0.05).timeout
	for index in 3: await shell.get_tree().process_frame
	RenderingServer.force_draw(false)
	var capture := shell.get_viewport().get_texture().get_image()
	check("attack rendered diagnostic saved",OK,capture.save_png(sandbox.path_join("attack-course.png")))
	check("attack rendered actual lifecycle",true,not windups.is_empty() and not markers.is_empty() and not recoveries.is_empty())
	check("attack rendered controlled receipts",true,resolver.receipts.size() > first_receipts)
	check("attack rendered cursor visible",Input.MOUSE_MODE_VISIBLE,Input.mouse_mode)
	evidence.visible_attacks = {"frames":frames,"windups":windups.size(),"markers":markers.size(),"recoveries":recoveries.size(),"receipts":resolver.receipts.size()-first_receipts,"window_id":DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)}
	panel.free(); camera.free(); core.gates.release(hud,"attack-review")
	for child in hidden:
		if is_instance_valid(child): child.show()
	shell.fixture.interactive_review = interactive

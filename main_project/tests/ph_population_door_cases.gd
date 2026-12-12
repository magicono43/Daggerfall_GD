extends "res://tests/ph_population_cases.gd"
## Controlled remembered destination, with real source bodies, collision,
## occlusion/acoustics, movement, melee cadence and LOC door mutation.
var doors: Node
func before_population_prepare(_fixture: Dictionary) -> bool:
	core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
		var material := PackedByteArray(); material.resize(32); material[0] = 20
		return preload("res://scripts/rule/seed_derivation.gd").validate_material(material)
	observations.initialization_material_hex = "14"+"00".repeat(31)
	# Seed 0x14 now places the orc on the block-0920 door route. Leave the
	# block-0911 route unlocked and guard the test lock against source changes.
	write(host.controller.mods.root.path_join("Overrides/population-door-lock.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"overrides":{"placement-00005/record-00052":{"model":55000,"raw_lock":0,"lock":2}}}}]}))
	return true
func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		await super.tick(1,delta)
		if doors != null: doors._physics_process(delta)
func population_gameplay() -> void:
	doors = shell.dungeon_assembly.mechanism_owner(); doors.set_physics_process(false)
	var pairs := []; var scope: String = core.snapshot().session
	for actor: String in core.enemies.sensory_roster(scope):
		var policy: Dictionary = core.movement.profile(actor)
		if not policy.ok or not policy.value.open_doors: continue
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,core.world._ticket)
		var excluded: Array[RID] = [pose.rid]
		for s: Dictionary in doors._states.values():
			if not s.ordinary: continue
			var centre: Vector3 = s.node.global_transform*s.centre
			if absf(centre.y-pose.position.y) > 1.2 or centre.distance_to(pose.position) > 4.5: continue
			var direction: Vector3 = centre-pose.position; direction.y = 0
			if direction.length_squared() < 0.01: continue
			var destination: Vector3 = pose.position+direction+direction.normalized()*2.5
			var r := {"session":scope,"actor":actor,"layout_ticket":core.world._ticket,"position":pose.position,"destination":destination}
			var actual: Dictionary = doors.npc_route_door(r)
			if not actual.ok or not actual.get("found",false) or actual.id != s.id: continue
			var visual: Dictionary = shell.dungeon_assembly.sensory_path(core.world._ticket,pose.position,destination,excluded,false)
			var acoustic: Dictionary = shell.dungeon_assembly.sensory_path(core.world._ticket,pose.position,destination,excluded,true)
			if not visual.ok or not acoustic.ok or visual.clear or not acoustic.clear: continue
			var combined: Dictionary = shell.dungeon_assembly.sensory_paths(core.world._ticket,pose.position,destination,excluded,true,true,true)
			check("combined channels match independent PH rays "+actor+" "+s.key,{"ok":true,"visual":visual,"acoustic":acoustic},combined)
			pairs.append({"actor":actor,"key":s.key,"id":s.id,"locked":s.lock > 0,"distance":centre.distance_to(pose.position),"destination":destination})
	pairs.sort_custom(func(a: Dictionary,b: Dictionary): return a.distance < b.distance)
	observations.actual_door_pairs = pairs.duplicate(true)
	for locked in [false,true]:
		var selected: Array = pairs.filter(func(p: Dictionary): return p.locked == locked)
		check("real source has eligible "+("locked" if locked else "unlocked")+" door route",true,not selected.is_empty())
		if selected.is_empty(): continue
		var p: Dictionary = selected[0]; var s: Dictionary = doors._states[p.key]
		# Explicit historical-memory test input. No live sight/hearing result is
		# fabricated: all current rays and door facts still come from real LOC.
		var sensing: RefCounted = core.sensing
		sensing._policy = sensing._profiles[p.actor]
		var observation: Dictionary = sensing._observation("sight","exact",p.destination,int(core.calendar.query().timestamp)/60000)
		observation.simulation_ns = sensing._elapsed-1
		observation.observer = p.actor; observation.target = core.player_actor; observation.layout_ticket = core.world._ticket.duplicate(true)
		sensing._accept(sensing._track(p.actor,core.player_actor),observation)
		sensing._targets[p.actor] = core.player_actor
		var initial_revision: int = s.revision
		var seen_bash := [false]; var stale_seen := [false]
		var opened := func(key: String, kind: String, _point: Vector3):
			if key == p.key and kind == "open" and not core.movement._door_request.is_empty():
				stale_seen[0] = doors.npc_open(core.movement,core.movement._door_request).get("kind") == "stale-door"
		var struck := func(event: Dictionary):
			if event.target == p.id:
				seen_bash[0] = true
				if not observations.has("bash_outcomes"): observations.bash_outcomes = []
				observations.bash_outcomes.append(event.outcome.duplicate(true))
				check("only explicit NPC bash produces mechanism contact",p.actor,event.actor)
		doors.cue.connect(opened); core.physical.environment_struck.connect(struck)
		if locked: core.physical.faults.after_mechanism = true
		for attempt in 225:
			await tick()
			if not shell._attack_recovery_packet.is_empty():
				var random_before: Dictionary = core.randomness.snapshot()
				var revision_before: int = s.revision
				check("lost door acknowledgment keeps simulation held",false,core.gates.simulation())
				shell.retry_enemy_attacks()
				check("exact bash retry consumes no new RNG",random_before,core.randomness.snapshot())
				check("exact bash retry does not mutate LOC again",revision_before,s.revision)
				check("exact bash delivery recovers real cadence",true,shell._attack_recovery_packet.is_empty())
			if not s.motion.is_empty() or s.open or not core.gates.simulation(): break
		doors.cue.disconnect(opened); core.physical.environment_struck.disconnect(struck)
		check("actual NPC initiates "+("bash" if locked else "opening"),true,s.revision > initial_revision and (s.open or not s.motion.is_empty()))
		if locked: check("bash went through real COMBAT cadence",true,seen_bash[0])
		else: check("same admitted opening rejects stale revision",true,stale_seen[0])
		if s.motion.is_empty() and not s.open:
			observations["door-failure-"+str(locked)] = {"sensing":sensing.projection(scope,p.actor),"movement":str(core.movement._states[p.actor]),"combat":str(core.combat._states[p.actor]),"message":shell.message}; continue
		var hold: int = core.gates.acquire("door-pause-proof",scope,["simulation"])
		var motion: Dictionary = s.motion.duplicate(true); await tick(3)
		check("real pause freezes NPC door motion",motion,s.motion)
		core.gates.release(hold,"door-pause-proof")
		await tick(30)
		check("real door reaches open state",true,s.open and s.motion.is_empty())
		check("fulfilled NPC environment delivery released",{},core.physical._environment_pending)
		check("completed intent cannot reopen door",false,doors.npc_open(core.movement,{"session":scope,"door":p.id}).ok)

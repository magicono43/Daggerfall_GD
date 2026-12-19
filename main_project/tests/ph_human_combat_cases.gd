extends "res://tests/ph_population_play_cases.gd"
## Fixed poses in a real clear upper corridor. All stock actors, decisions,
## animation, contact, ammunition, effects and playback remain live.
const PLAYER := Vector3(16,38.4,-19.2)
const LANE := Vector3(1,0,1)
var frame := 0
var shots := []
var contacts := []
var markers := []
var samples := []
var release_motion := []
var last_position := Vector3.ZERO
var arrow_view: Node
var arrow_shapes := []
var supply := []
var aims := []

func ammunition() -> int:
	var access: Dictionary = core.items.utility._access(shooter)
	if not access.get("available",false): return 0
	var count := 0
	for r: Dictionary in core.items._possessions.values():
		if r.kind == "ammo" and r.custody.get("container") == access.inventory: count += int(r.quantity)
	return count
var monitors := {}
var shooter := ""
var opponent := ""
var moves := {}
var voice_events := []

func population_entry_label() -> String: return "Explore Privateer's Hold"
func before_population_entry() -> void: pass
func population_previews() -> void: pass

func place_enemy(actor: String, floor_point: Vector3) -> void:
	var owner: Node = core.enemies.placement
	var b: Dictionary = owner._bodies[actor]
	var center := floor_point+Vector3.UP*(float(b.body.height)*0.5+0.01)
	b.node.global_position = center; b.position = center
	b.node.look_at(Vector3(PLAYER.x,center.y,PLAYER.z))
	owner._index_body(actor); owner._invalidate_pose(actor)
	core.sensing.relevance.wake(actor)

func _arrow(e: Dictionary) -> void:
	if e.actor == shooter:
		shots.append([frame,e.id,e.kind,e.target,e.point])
		if e.kind == "release":
			if stage == "strafe":
				var ctx: Dictionary = core.casting.world.context()
				var own: Vector3 = ctx.poses[shooter].eye
				var offset: Vector3 = ctx.poses[core.player_actor].position-own
				var raw: Array = core.archery._flights[e.id].direction
				var heading := Vector3(raw[0],raw[1],raw[2])
				var sight: Dictionary = core.sensing.spell_observation(core.snapshot().session,shooter,core.player_actor)
				var v: Vector3 = sight.velocity
				var lead: Vector3 = v*core.sensing.intercept_seconds(offset,v,core.archery.policy().value.speed)
				var radius: float = core.archery.policy().value.radius
				var full: Dictionary = core.casting.world.sweep(ctx,shooter,own,own+offset+lead,radius)
				var half: Dictionary = core.casting.world.sweep(ctx,shooter,own,own+offset+lead*0.5,radius)
				aims.append({"tick":frame,"speed":v.length(),"ahead":heading.dot(v.normalized())-offset.normalized().dot(v.normalized()),
					"blocked":full.hit and full.actor.is_empty(),"half_clear":not half.hit or half.actor == core.player_actor,
					"full_error":heading.angle_to((offset+lead).normalized()),"half_error":heading.angle_to((offset+lead*0.5).normalized())})
			var sound: String = "arrow:"+e.id+":release"
			voice_events.append([frame,sound,shell.combat_feedback.playback.voices.has(sound)])

func _contact(e: Dictionary) -> void:
	var key := JSON.stringify([e.operation,e.component.id,e.target])
	var decision: Dictionary = shell.combat_feedback.decisions.get(key,{})
	contacts.append([frame,e.actor,e.target,e.attack,e.component.kind,e.component.actual_loss,int(decision.get("sound",-1)),e.source.get("profile"),decision.get("profile"),shell.combat_feedback.playback.voices.get(key+":impact",{}).get("started",false),e.operation])

func compilation() -> int:
	var total := 0
	for id: int in monitors.values(): total += int(Performance.get_monitor(id))
	return total

func sample_step(distance: float) -> void:
	frame += 1
	if stage != "archer-pursuit": place_enemy(opponent,PLAYER+LANE*distance)
	if stage == "moving-shots":
		var forward := (frame+25)%90 < 45
		key(KEY_W,forward)
		key(KEY_S,not forward)
	var start := Time.get_ticks_usec()
	var before := compilation()
	host._physics_process(1.0/60.0)
	var elapsed := Time.get_ticks_usec()-start
	var size: int = core.archery._flights.size()
	var row := [frame,elapsed,shell.update_costs.get("enemy_spells_usec",0),shell.update_costs.get("arrows_usec",0),size]
	var state: Dictionary = core.combat.presentation(core.snapshot().session,opponent)
	if state.get("active",false):
		if not moves.has(state.id):
			var voice: Dictionary = shell.combat_feedback.playback.voices.get("creature:"+opponent+":attack",{})
			if voice.get("started",false): voice_events.append([frame,opponent,state.id])
			moves[state.id] = {"actor":opponent,"start":frame,"windup":state.windup_ns,"recovery":state.recovery_ns,"frames":[],"sequence":state.get("sequence",""),"count":state.get("marker_count",1),"times":[]}
		var a: Dictionary = moves[state.id]
		if state.get("markers_committed",int(state.marker)) > a.times.size():
			a.times.append(frame)
			markers.append([frame,state.id,core.combat._states[opponent].attack.outcome.get("kind")])
	if DisplayServer.get_name() == "headless":
		await host.get_tree().physics_frame
	else:
		await RenderingServer.frame_post_draw
	row.append_array([Time.get_ticks_usec()-start,compilation()-before])
	# The combat callback precedes ground.physics_step in this interval.
	var position: Vector3 = shell.placement.snapshot().position
	if not shots.is_empty() and shots.back()[0] == frame and shots.back()[2] == "release":
		release_motion.append(last_position.distance_to(position))
		supply.append(ammunition())
		var id: String = shots.back()[1]
		if arrow_view != null and arrow_view.flights.has(id):
			var root: Node3D = arrow_view.flights[id]
			var parts := []
			for part: MeshInstance3D in root.get_children():
				parts.append([part.mesh.get_aabb().size * part.scale, part.rotation.z, part.position, part.material_override.albedo_color])
			arrow_shapes.append(parts)
	last_position = position
	row.append([last_position.x,last_position.y,last_position.z])
	samples.append(row)
	if state.get("active",false):
		var image: String = shell.enemy_visuals.instances[opponent].image
		var images: Array = moves[state.id].frames
		if images.is_empty() or images.back() != image: images.append(image)

func population_gameplay() -> void:
	for name: String in ClassDB.class_get_integer_constant_list("Performance"):
		if name.begins_with("PIPELINE_COMPILATIONS_"):
			monitors[name] = ClassDB.class_get_integer_constant("Performance",name)
	var sources: Array = core.world.population.state.sources.values()
	shooter = sources.filter(func(s: Dictionary): return s.get("archetype") == "dungeon-archer")[0].actor
	opponent = shooter
	var thief: String = sources.filter(func(s: Dictionary): return s.get("archetype") == "dungeon-thief")[0].actor
	var placement: Node = shell.placement
	placement._actor.position = PLAYER+Vector3.UP*(placement._shape.shape.height*0.5+0.01)
	placement._state.position = placement._actor.position
	var original: Vector3 = core.enemies.placement._bodies[shooter].node.global_position
	place_enemy(shooter,PLAYER+LANE*6.4)
	face_enemy(shooter)
	var scope: String = core.snapshot().session
	var owner: Node = core.enemies.placement
	var b: Dictionary = owner._bodies[shooter]
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	var exclude: Array[RID] = [b.node.get_rid()]
	check("stock archer capsule clear",true,space.intersect_shape(owner._query(b.motor._shape.shape,b.node.global_position,exclude),1).is_empty())
	if not checks.back().actual: return
	if stage == "shots":
		var bow_clip: Variant = shell.combat_feedback._policy.swing_sources["dfu-item-130"][0]
		check("published bow sound ready before first release",true,shell.local_audio._clips.has(JSON.stringify(bow_clip)))
		check("resident spell art ready before combat",true,not shell.spell_presentation._resources.is_empty())
		check("preparation creates no projectile",{},core.archery.visible_flights())
	core.archery.presentation_cue.connect(_arrow)
	core.physical.component_settled.connect(_contact)
	if stage == "strafe":
		# Draw starts on a clear stationary target. Sprint across the lane
		# late in the wind-up with a wall just beyond the intercept point.
		var stamps := []
		var policy: Dictionary = core.archery.policy().value
		for i in 80:
			var bow: Dictionary = core.enemy_spells.bow_presentation(scope,shooter)
			if frame == 41:
				key(KEY_SHIFT,true); key(KEY_D,true)
			if frame == 55:
				key(KEY_SHIFT,false); key(KEY_D,false)
			if bow.active and not bow.get("released",false) and frame in [41,49,51,52,53,54]:
				var world: RefCounted = core.casting.world
				var ctx: Dictionary = world.context()
				var origin: Vector3 = ctx.poses[shooter].eye
				var victim: Dictionary = ctx.poses[core.player_actor]
				var sight: Dictionary = core.sensing.spell_observation(scope,shooter,core.player_actor)
				var v: Vector3 = sight.get("velocity",Vector3.ZERO)
				var aim: Vector3 = victim.position + v*core.sensing.intercept_seconds(victim.position-origin,v,policy.speed)
				var hit: Dictionary = world.sweep(ctx,shooter,origin,aim,policy.radius)
				var beyond: Dictionary = world.sweep(ctx,shooter,origin,aim+(aim-origin).normalized()*(float(victim.shape.height)+policy.radius),policy.radius)
				stamps.append([frame,bow.elapsed_ns,sight.get("eligible"),str(victim.position),str(v),str(aim),hit.hit,hit.actor,beyond.hit,beyond.actor,str(beyond.point)])
			await sample_step(6.4)
		key(KEY_SHIFT,false); key(KEY_D,false)
		# After the wall-side sprint, sprint in the opposite direction
		# during the next draw. Measure the released projectile itself.
		for i in 480:
			var next: Dictionary = core.enemy_spells.bow_presentation(scope,shooter)
			if next.active and next.elapsed_ns > 210000000 and next.elapsed_ns < next.windup_ns:
				key(KEY_SHIFT,true); key(KEY_A,true)
			await sample_step(6.4)
			if aims.size() == 2 or not core.gates.simulation(): break
		# Complete the crossing before reversing so the next intercept is clear.
		for i in 7: await sample_step(6.4)
		key(KEY_A,false); key(KEY_SHIFT,false)
		# At walking speed, the projected intercept fits the corridor.
		for i in 480:
			var bow: Dictionary = core.enemy_spells.bow_presentation(scope,shooter)
			if bow.active and bow.elapsed_ns > 268000000 and bow.elapsed_ns < bow.windup_ns:
				key(KEY_D,true)
			await sample_step(6.4)
			if aims.size() == 3 or not core.gates.simulation(): break
		key(KEY_D,false)
		observations.aims = aims
		observations.strafe = stamps
		check("strafe during wind-up",true,stamps.size() >= 4)
		check("all three draws release on moving targets",true,aims.size() == 3 and aims.all(func(a): return a.speed > 1 and a.ahead > 0.01))
		check("sprint aims halfway when the intercept is inside a wall",true,aims.size() >= 2 and aims[1].speed > 6 and aims[1].blocked and aims[1].half_clear and aims[1].half_error < 0.001)
		check("full lead into clear lane",true,aims.size() == 3 and not aims[2].blocked and aims[2].full_error < 0.001)
		check("only released arrows consumed",[11,10,9],supply)
		check("arrow releases across player sprint",true,not shots.is_empty() and shots[0][2] == "release")
	elif stage == "archer-pursuit":
		supply.append(ammunition())
		var distances := []
		for i in 450:
			if i == 40: key(KEY_S,true)
			if i == 60: key(KEY_S,false)
			await sample_step(0)
			if frame%15 == 0 or (not shots.is_empty() and shots.back()[0] == frame):
				distances.append([frame,owner.projection(scope,shooter).position.distance_to(placement.snapshot().position)])
			if not core.gates.simulation() or not markers.is_empty(): break
		key(KEY_S,false)
		observations.distances = distances
		observations.supply = supply
		check("real pursuit releases a shot then closes into melee",true,shots.size() == 2 and markers.size() == 1)
		check("ammunition remains after transition",[12,11],supply)
	elif stage in ["shots","moving-shots"]:
		arrow_view = host.get_children().filter(func(n): return n.get_script() == preload("res://scripts/av/arrow_visuals.gd"))[0]
		supply.append(ammunition())
		for i in 1100:
			await sample_step(6.4)
			if not core.gates.simulation() or shots.size() >= 6: break
		for i in 6: await sample_step(6.4)
		check("three real releases and impacts",["release","impact","release","impact","release","impact"],shots.map(func(e): return e[2]))
		check("three actual player contacts",3,contacts.filter(func(e): return e[1] == shooter and e[2] == core.player_actor).size())
		check("each release admitted its audio cue",true,voice_events.size() == 3 and voice_events.all(func(e): return e[2]))
		if stage == "moving-shots":
			key(KEY_W,false); key(KEY_S,false)
			check("player moving on every release",true,release_motion.size() == 3 and release_motion.all(func(d): return d > 0.001))
		observations.release_motion = release_motion
		observations.supply = supply
		observations.shapes = arrow_shapes
		check("one real owned arrow per release",[12,11,10,9],supply)
		if DisplayServer.get_name() != "headless":
			check("each visible flight has shaft and fletching",true,arrow_shapes.size() == 3 and arrow_shapes.all(func(a): return a.size() == 3 and a == arrow_shapes.front()))
	else:
		await human_melee(thief,original)
	core.archery.presentation_cue.disconnect(_arrow)
	core.physical.component_settled.disconnect(_contact)
	observations.encounter = {"shots":shots,"contacts":contacts,"markers":markers,"moves":moves,"actor":shooter,"thief":thief,"message":shell.message,"pose":str(placement.snapshot().position),"target":core.sensing._targets.get(opponent),"voices":voice_events}
	write(sandbox.path_join("shot-samples.json"),JSON.stringify(samples))
	check("encounter never enters recovery",true,core.gates.simulation() and core.archery._step.is_empty())

var pinned := ""
var misses := []

func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		if not pinned.is_empty() and not core.enemies._defeated.has(pinned):
			place_enemy(pinned,PLAYER+LANE*0.94)
		await super.tick(1,delta)

func _missed(scope: String, actor: String, attack: String, profile: String) -> void:
	var voice: Dictionary = shell.combat_feedback.playback.voices.get("enemy-swing:"+attack,{})
	var origin: Vector3 = core.enemies.placement.projection(scope,actor).position
	misses.append([attack,actor,profile,voice.get("started",false),origin == voice.get("point"),voice.get("menu_playback",false)])

func human_melee(thief: String, original: Vector3) -> void:
	var scope: String = core.snapshot().session
	var feedback: Node = shell.combat_feedback
	const schedule = preload("res://scripts/av/enemy_audio_schedule.gd")
	core.combat.melee_missed.connect(_missed)
	for actor: String in [shooter,thief]:
		opponent = actor
		# The class outfit now rolls its own melee weapon. Check each cue
		# against the first usable ITEM weapon before the attack starts.
		var equipped: Dictionary = core.items.equipment.attack_sources(scope,actor)
		var weapons: Array = equipped.get("sources",[]).filter(func(s): return s.kind == "weapon")
		check("equipped class weapon "+actor,true,equipped.ok and not weapons.is_empty())
		if weapons.is_empty(): return
		var weapon: String = core.items.inspect(scope,weapons.front().id).record.profile
		var profile: Dictionary = shell.enemy_visuals.instances[actor].profile.value
		var policy: Dictionary = profile.get("audio",{})
		check("male attack voice "+actor,390,int(policy.get("attack",-1)))
		if policy.is_empty(): return
		check("occasional combat voice decodes "+actor,true,feedback.playback.prepare_sound(policy.attack).ok)
		check("one chance in five "+actor,[1,5],[int(policy.attack_chance.numerator),int(policy.attack_chance.denominator)])
		var rng := RandomNumberGenerator.new()
		rng.seed = 234
		var cursor: Dictionary = schedule.initial(policy,rng,"","")
		var grunts := 0
		for n in 40:
			grunts += schedule.advance(policy,cursor,16666667,true,false,"player",str(n),rng).size()
			if not schedule.advance(policy,cursor,16666667,true,false,"player",str(n),rng).is_empty(): grunts += 100
		check("distinct melee edge can grunt or stay quiet "+actor,true,grunts > 0 and grunts < 40)
		# Seed only AV for an audible first edge. Gameplay draws remain live.
		for seed_value in 64:
			rng.seed = seed_value
			if schedule.chance(policy.attack_chance,rng):
				shell.enemy_visuals._audio_rng.seed = seed_value
				break
		var ids := []
		for i in 900:
			var attack: Dictionary = core.combat.presentation(scope,actor)
			if attack.get("active",false) and attack.id not in ids: ids.append(attack.id)
			if ids.size() == 3 and not attack.get("active",false): break
			# Leave reach on the third wind-up and stay out through its last marker.
			var evade: bool = ids.size() == 3 and attack.elapsed_ns > attack.windup_ns/2
			await sample_step(3.1 if evade else 1.05)
			if not core.gates.simulation(): break
		check("two attacks and a dodge "+actor,3,ids.size())
		check("actual attack grunt plays "+actor,true,voice_events.any(func(e): return e[1] == actor))
		if ids.size() != 3: break
		for i in ids.size():
			var id: String = ids[i]
			var move: Dictionary = moves[id]
			var resolved := contacts.filter(func(e): return e[3] == id)
			var sequence: Dictionary = core.combat.profile(actor).value.sequences.filter(func(q): return q.id == move.sequence).front()
			var expected: Array = sequence.markers.map(func(m): return int(m)*6)
			check("all authored markers "+id,expected.size(),move.times.size())
			check("one settlement per reached contact "+id,move.count if i < 2 else 0,resolved.size())
			check("real windup and sprite progress "+id,true,move.frames.size() >= 3 and absf(move.windup/1e9-expected.front()/60.0) < 0.001)
			for j in move.times.size():
				check("marker on authored tick "+id+"/"+str(j),true,abs(move.times[j]-move.start-expected[j]) <= 1)
				var op := id if j == 0 else id+"-m"+str(j+1)
				if i == 2:
					check("evaded marker only swings "+op,[[op,actor,weapon,true,true,true]],misses.filter(func(e): return e[0] == op))
				elif j < resolved.size():
					var hit: Array = resolved[j]
					check("distinct contact "+op,op,hit[10])
					check("equipped source "+op,weapon,hit[7])
					check("injury or source miss cue "+op,true,hit[6] in [108,109,110,111,112] if hit[5] > 0 else hit[6] == 106)
					check("settled cue reaches playback "+op,true,hit[9])
		# Each opponent and the final parry are separate exercises.
		# Recover between them, leaving actual contact damage intact.
		var settled: Dictionary = shell.ground.prepare_save_capture(scope)
		check("previous player activity settled "+actor,true,settled.ok)
		if not settled.ok: break
		var hp: Dictionary = core.actors.vital_projection(scope,core.player_actor)
		if hp.current.health < hp.maximum.health:
			var restored := set_population_pool(core.player_actor,"health",hp.maximum.health)
			check("player recovers between opponents "+actor,true,restored.ok)
			if not restored.ok:
				observations.recovery_error = restored
				break
		# Return the ranged opponent to the original floor before the
		# Thief and parry cases. A nearby Archer can now keep shooting.
		if actor == shooter:
			var height: float = core.enemies.placement._bodies[actor].body.height
			place_enemy(actor,original-Vector3.UP*(height*0.5+0.01))
		else:
			place_enemy(actor,PLAYER+LANE*5.0)
	core.combat.melee_missed.disconnect(_missed)
	observations.evaded = misses
	if not core.gates.simulation() or checks.back().actual != checks.back().expected: return
	await equip_population_weapon("dfu-item-122")
	var before := contacts.size()
	var swing: String = feedback._swing_id
	# Both opponents are out of reach.
	await punch()
	check("empty air has own swing without defender contact",true,swing != feedback._swing_id and contacts.slice(before).all(func(e): return e[1] != core.player_actor))
	pinned = thief
	for i in 6:
		await tick()
		face_enemy(thief)
		await punch()
		if contacts.any(func(e): return e[1] == core.player_actor and e[4] == "miss") or core.enemies._defeated.has(thief) or not core.gates.simulation(): break
	pinned = ""
	var parries := contacts.filter(func(e): return e[1] == core.player_actor and e[2] == thief and e[4] == "miss")
	check("armed player miss has human parry",true,not parries.is_empty() and parries.all(func(e): return e[9] and e[6] in range(428,437)))

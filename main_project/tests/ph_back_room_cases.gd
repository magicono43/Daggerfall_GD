extends "res://tests/ph_population_play_cases.gd"
## Real PH bodies and doors with a checked arrival and controlled test subjects.
const STEP := 1.0/60.0
const START := Vector3(60.8,12.875,-24.8)
const BLOCK := "placement-00004/record-"
const PAIR := {"00000":"00007","00001":"00006"}
var stopped := false
var movement_focus := "back-rooms" # Read by ph_border_slopes.install_markers().
var actors := []
var samples := []
var scope := ""

func install_overrides(mods: RefCounted) -> void:
	if stage in ["back-rooms-stealth","back-rooms-lure","back-rooms-writer"]:
		# The level-one Human Stronghold table no longer rolls the two orcs
		# required by this course. Bind only their markers. Exclude the
		# independent language peace roll so both remain hostile observers.
		var path: String = mods.root.path_join("Overrides/border-layout.json")
		var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for source: Dictionary in layout.entries[0].value.data.population.sources:
			if source.placement == "placement-00004" and source.record.trim_prefix("record-") in PAIR:
				source.selection.id = "junction-orcs"
		write(path,JSON.stringify(layout))
		var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json"))
		var profile: Dictionary = catalog.entries.filter(func(e: Dictionary): return e.id == "ground-melee-baseline")[0].value
		profile.correlation = "source"
		profile.candidates = [{"archetype":"dungeon-orc","weight":1}]
		profile.provenance = {"source":"Fixed orc pair for the PH junction Stealth course"}
		write(mods.root.path_join("Overrides/junction-orcs.json"),JSON.stringify({
			"domain":"npc.archetypes","path":"catalog","operation":"add",
			"entries":[{"id":"junction-orcs","value":profile}]}))
		write(mods.root.path_join("Overrides/junction-hostility.json"),JSON.stringify({
			"domain":"npc.archetypes","path":"catalog","operation":"patch",
			"entries":[{"id":"dungeon-orc-body","value":{"language":"none"}}]}))
		if stage == "back-rooms-writer": return # Save before either orc can attack.
		# Let the player survive the full observation after the south orc
		# crosses. Keep the stock attack timings, reach and movement.
		var physical: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json"))
		var modifiers: Dictionary = physical.entries.filter(func(e: Dictionary): return e.id == "dungeon-orc")[0].value.modifiers
		modifiers.accuracy = -200
		write(mods.root.path_join("Overrides/junction-accuracy.json"),JSON.stringify({
			"domain":"combat.physical","path":"profiles","operation":"patch",
			"entries":[{"id":"dungeon-orc","value":{"modifiers":modifiers}}]}))
	if stage in ["back-rooms","back-rooms-close","back-rooms-south"]:
		# Isolate the established player-opened routes and loss of sight.
		# The two Stealth courses use stock sensing thresholds.
		write(mods.root.path_join("Overrides/sight-first.json"),JSON.stringify({
			"domain":"npc.sensing","path":"policies","operation":"patch",
			"entries":[{"id":"stock","value":{"stealth_requires_clear_path":true}}]}))
func expected_actor(_marker: String) -> String: return "dungeon-orc"
func invalid() -> void: pass
func arrival_marker() -> Array: return [START,Vector3.BACK]

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	var mods: RefCounted = host.controller.mods
	var reading := stage in ["back-rooms-reader","stealth-reader","stealth-mod-reader"]
	if not reading:
		preload("res://tests/ph_border_slopes.gd").install_markers(self,mods,{"junction":arrival_marker()})
		install_overrides(mods)
		mods.rescan()
		check("isolated marker profile saved",true,mods.save_profile().ok)
	if stage in ["back-rooms-writer","back-rooms-reader","stealth-managed"]:
		core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	host.controller.select_folder(fixture.classic_source)
	if stage in ["back-rooms-invalid","stealth-invalid"]:
		invalid()
		return finish_population()
	check("publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	host.set_physics_process(false)
	if reading:
		await load_stealth()
		return finish_population()
	start_scenario("border-0"); await wait_entry(); await frames(3)
	check("checked local arrival",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.failure = {"core":core._receipts.get(core.last_intent.id,{}),"provider":core.provider.timings,"message":shell.message}
		return result()
	scope = core.snapshot().session
	play_doors = shell.dungeon_assembly.mechanism_owner()
	play_doors.set_physics_process(false)
	if ready_pair():
		if stage == "back-rooms-writer": await save_stealth()
		else: await encounter()
	await return_title()
	check("retired",0,core.enemies._residents.size())
	return finish_population()

func stealth_state() -> Dictionary:
	var memory: Dictionary = core.sensing.native_capture()
	if not memory.ok: return {}
	return {"sensing":memory.payload,"practice":core.actors.activity_projection(scope,core.player_actor).practice.stealth,
		"draws":core.randomness.snapshot().sources["npc-perception"].logical_count}

func save_stealth() -> void:
	await tick(1,STEP)
	var state := stealth_state()
	check("active Stealth memory supports capture",true,not state.is_empty())
	if state.is_empty(): return
	for actor: String in actors:
		var track: Dictionary = state.sensing.tracks[actor][core.player_actor]
		check("covered positional contact "+actor,true,track.detected and track.observation.sense == "stealth-clue" and track.stealth.roll.failure)
	var identity := await save_named("Closed door Stealth")
	check("Stealth save committed",true,not identity.is_empty())
	if not identity.is_empty():
		write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"identity":identity,"state":state}).get_string_from_utf8())
	close_picker()

func load_stealth() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
	check("Stealth writer input",true,decoded.ok)
	if not decoded.ok: return
	await load_slot(decoded.value.identity)
	check("cold Stealth load ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	scope = core.snapshot().session
	var feedback: Node = shell.combat_feedback
	check("restore prepares impact textures without replay",true,not feedback._blood_frames.is_empty() and feedback._blood.is_empty() and feedback.decisions.is_empty())
	play_doors = shell.dungeon_assembly.mechanism_owner()
	play_doors.set_physics_process(false)
	var actual := stealth_state()
	if actual.is_empty():
		check("capture after load",true,false)
		return
	for key in ["sensing","practice"]:
		var matches := Equal.equal_input(decoded.value.state[key],actual[key])
		check("restored "+key,true,matches)
		if not matches: observations[key] = first_difference(decoded.value.state[key],actual[key])
	# RNG counters belong to the new session. Compare its own before/after.
	close_picker()
	await tick(1,STEP)
	var continued := stealth_state()
	check("continued same minute after load",true,core.gates.simulation() and not continued.is_empty())
	if continued.is_empty(): return
	check("no reroll or second award after restore",[actual.draws,actual.practice],[continued.draws,continued.practice])
	if stage == "stealth-mod-reader":
		check("restored managed credit and current minute",[2,actual.sensing.practice_cursor,{},{}],
			[continued.practice,core.actors._actors[core.player_actor].record.stealth_practice_cursor,core.sensing._practice_pending,core.actors._perception_pending])
		await return_title()
		return
	# Jump to the next even window without moving the covered observers.
	# The east wall blocks hearing. Only the following ordinary tick rolls.
	var packet: Dictionary = core.calendar_interval(shell,10000000000)
	var jump: Dictionary = core.calendar.ordinary(shell,packet)
	check("calendar jump alone grants nothing",[true,actual.practice],[jump.ok,stealth_state().practice])
	await tick(1,STEP)
	var next := stealth_state()
	var minute := int(core.calendar.query().timestamp/60000.0)
	var east := ""
	for source: Dictionary in core.world.population.state.sources.values():
		if source.identity.placement == "placement-00004" and source.identity.record == "record-00001": east = source.actor
	check("east observer restored",true,next.get("sensing",{}).get("tracks",{}).has(east))
	if not next.get("sensing",{}).get("tracks",{}).has(east): return
	check("next covered window earns one use after load",[minute,actual.practice+1,minute+1,minute+1],
		[next.sensing.tracks[east][core.player_actor].stealth.minute,next.practice,next.sensing.practice_cursor,core.actors._actors[core.player_actor].record.stealth_practice_cursor])
	await return_title()

func ready_pair() -> bool:
	var receipt: Dictionary = shell.placement._receipts[shell.placement._state.handoff_id]
	observations.arrival = [receipt.kind,receipt.anchor,receipt.position,shell.view.facing]
	var valid: bool = receipt.kind == "exact" and receipt.anchor.distance_to(START) < 0.001 and Engine.physics_ticks_per_second == 60
	check("exact 60 Hz arrival",true,valid)
	if not valid: return false
	check("complete PH population",enabled_population_count(),core.enemies.placement._bodies.size())
	if enabled_population_count() != core.enemies.placement._bodies.size(): return false
	observations.pair = []
	for marker: String in PAIR:
		var sources: Array = core.world.population.state.sources.values().filter(func(s): return s.identity.placement == "placement-00004" and s.identity.record == "record-"+marker)
		var door: Dictionary = play_doors._states.get(BLOCK+PAIR[marker],{})
		var found: bool = sources.size() == 1 and sources[0].status == "assigned" and sources[0].archetype == expected_actor(marker) and not door.is_empty() and door.ordinary and not door.open and door.lock == 0
		check("assigned actor and door "+marker,true,found)
		if not found: return false
		var actor: String = sources[0].actor
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,core.world._ticket)
		var live: bool = pose.ok and core.actors.projection(scope,actor).record.current.health > 0
		check("live body "+marker,true,live)
		if not live: return false
		actors.append(actor)
		observations.pair.append([actor,marker,pose.position,pose.forward,door.key,door.id,door.revision,door.node.global_transform*door.centre,core.movement.profile(actor).value])
	return valid

func encounter() -> void:
	core.enemies.placement.measure_motion = true
	observations.cues = []
	observations.practice_before = core.actors.activity_projection(scope,core.player_actor).practice.stealth
	var cue := func(id: String, kind: String, _point: Vector3):
		observations.cues.append([samples.size(),id,kind,core.movement._door_request.duplicate(true)])
	play_doors.cue.connect(cue)
	await course()
	if not stopped and checks.all(func(c): return c.expected == c.actual): verify_course()
	play_doors.cue.disconnect(cue)
	core.enemies.placement.measure_motion = false
	core.enemies.placement.motion_costs.clear()
	write(sandbox.path_join("junction.json"),JSON.stringify(samples))

func verify_stealth() -> void:
	var lure := stage == "back-rooms-lure"
	check("ordinary player motion without activation",true,samples.size() > 200 and samples.all(func(r): return r.phase not in ["aim","click"]))
	if samples.is_empty(): return
	if lure:
		check("odd minute stationary setup stays quiet",true,samples.slice(0,6).all(func(r): return r.pair.all(func(b): return not b.prior and b.stealth.is_empty())))
	var practice: int = core.actors.activity_projection(scope,core.player_actor).practice.stealth
	check("one Stealth practice credit for this minute",1,practice-observations.practice_before)
	# The two named doors are not the whole sensing roster. Include the bat
	# beyond the junction, even when the camera never sees that room.
	var attempts := {}
	for id: String in core.sensing._tracks:
		var assigned: Dictionary = core.sensing._tracks[id].get(core.player_actor,{}).get("stealth",{})
		if assigned.has("roll"): attempts[id] = assigned
	observations.player_rolls = attempts
	check("three covered attempts, one player minute",true,attempts.size() == 3 and attempts.has_all(actors) and attempts.values().all(func(r): return r.minute == samples.front().pair[0].minute))
	check("no outstanding practice",true,core.sensing._practice_pending.is_empty() and core.actors._perception_pending.is_empty())
	for i in 2:
		var actor: String = actors[i]
		var first := samples.find_custom(func(r): return r.pair[i].prior)
		check("first contact during expected phase "+actor,true,first >= 0 and samples[first].phase == ("run" if lure else "settle"))
		if first < 0: continue
		var b: Dictionary = samples[first].pair[i]
		check("covered detection without vision "+actor,true,b.scheduled and b.near and b.target == core.player_actor and not b.visible and b.door[0] == 0 and b.sense == "stealth-clue" and b.precision == "exact" and b.age == 0)
		check("assigned Stealth roll "+actor,true,b.stealth.has("roll") and b.stealth.roll.failure and b.stealth.roll.roll > b.stealth.roll.effective_chance and b.stealth.minute == b.minute)
		check("same roll throughout the minute "+actor,true,samples.slice(first).all(func(r): return r.pair[i].stealth == b.stealth))
		check("checked physical volume "+actor,true,samples.all(func(r): return r.pair[i].clear))
		var key_id: String = BLOCK+PAIR.values()[i]
		var door: Dictionary = play_doors._states[key_id]
		var opens: Array = observations.cues.filter(func(c): return c[1] == key_id)
		if not lure and i == 1:
			check("early turn ends inside the last heard area",true,samples.back().pair[i].kind == "search_area" and samples.back().pair[i].sense == "hearing" and door.revision == 0 and opens.is_empty())
			continue
		check("one opening through the owner "+actor,true,opens.size() == 1 and opens[0][3].get("actor") == actor and opens[0][3].get("door") == door.id and opens[0][3].get("revision") == 1)
		check("pursuit crosses the aperture "+actor,true,samples.any(func(r): return r.pair[i].crossed and r.pair[i].remaining > 0))
		check("opening completes "+actor,true,door.open and door.motion.is_empty() and not door.pending)
		var final: Vector3 = samples.back().pair[i].position
		check("follows into the passage "+actor,true,final.z < -22.0 and (i == 0 or final.x < 62.8))

func verify_course() -> void:
	if stage in ["back-rooms-stealth","back-rooms-lure"]:
		verify_stealth()
		return
	var close_east := stage == "back-rooms-close"
	var closing_south := stage == "back-rooms-south"
	var npc_cues: Array = observations.cues.filter(func(row): return not row[3].is_empty())
	check("one re-opening only for a solid door",int(close_east),npc_cues.size())
	if close_east and npc_cues.size() == 1:
		var cue: Array = npc_cues[0]
		var request: Dictionary = cue[3]
		var east: Dictionary = play_doors._states[BLOCK+"00006"]
		check("actual opening actor, stable identity and observed revision",
			[actors[1],east.id,"open",int(samples[cue[0]-1].pair[1].door[0])+1],
			[request.actor,request.door,request.purpose,request.revision])
		var accepted: Dictionary = samples[cue[0]].pair[1]
		check("heard area still ages through the opening",true,accepted.sense == "hearing" and accepted.age > 0 and accepted.action == "moving")
		check("frame first, then a physical detour",true,samples.any(func(row): return row.rays > 0 and row.pair[1].first == BLOCK+"00008") and samples.any(func(row): return row.pair[1].kind == "detour"))
	for i in 2:
		var actor: String = actors[i]
		var rows := samples.map(func(row): return row.pair[i])
		var door: Dictionary = play_doors._states[BLOCK+PAIR.values()[i]]
		var active := not ((i == 0 and close_east) or (i == 1 and closing_south))
		if not active:
			check("other orc stays unaware "+actor,true,door.revision == 0 and rows.all(func(b): return b.remaining == 0))
			continue
		check("acquires real sight "+actor,true,rows.any(func(b): return b.sense == "sight" and b.age == 0 and b.target == core.player_actor and b.scheduled))
		check("valid crossing at the aperture "+actor,true,rows.any(func(b): return b.crossed and b.remaining > 0 and b.target == core.player_actor))
		check("continues beyond threshold "+actor,true,rows.back().position.z < -22 if i == 0 else rows.back().position.x < 62.8)
		check("motion completes "+actor,true,door.open == (not closing_south) and door.motion.is_empty() and not door.pending)
		check("full capsule remains clear "+actor,true,rows.all(func(b): return b.clear and is_equal_approx(b.shape,1.85)))
		if closing_south: check("closing waits for occupancy",true,rows.any(func(b): return b.door[3]))
	check("settled simulation",true,core.gates.simulation() and shell._attack_recovery_packet.is_empty() and shell._player_recovery_packet.is_empty())

func view_pair() -> void:
	if DisplayServer.get_name() == "headless": return
	var saved: Vector2 = shell.view.facing
	look(141,7)
	observations.view = [shell.placement.snapshot().position,shell.view.facing]
	await frames(3)
	var panel := PanelContainer.new()
	panel.position = Vector2(18,15)
	var label := Label.new()
	label.text = "Block 0911   /   East junction   /   Placement 00004\nEast  00006  /  orc 00001                   South  00007  /  orc 00000"
	panel.add_child(label)
	host.add_child(panel)
	await capture(host,"east-junction")
	panel.free()
	look(saved.x,saved.y)

func course() -> void:
	if stage in ["back-rooms-stealth","back-rooms-lure"]:
		var lure := stage == "back-rooms-lure"
		if lure:
			# Start the run in an odd game minute. A still player cannot
			# trigger the first roll in the six setup ticks.
			var now: int = core.calendar.query().timestamp
			if int(now/60000.0)%2 == 0:
				var packet: Dictionary = core.calendar_interval(shell,int(ceil(float(60000-now%60000)*1000000.0/12.0)))
				var time: Dictionary = core.calendar.ordinary(shell,packet)
				check("odd minute ready",true,time.ok and int(core.calendar.query().timestamp/60000.0)%2 == 1)
				if not time.ok: return
		await step("settle",6)
		await walk_to(Vector3(60.8 if lure else 61.5,0,-22.28),"run")
		await step("junction",148 if lure else 85)
		look(180,0)
		key(KEY_SHIFT,true); key(KEY_S,true)
		await step("withdraw",60)
		key(KEY_SHIFT,false); key(KEY_S,false)
		await step("wait",50)
		return
	await step("idle",60)
	await walk_to(Vector3(60.8,0,-20.95),"approach")
	await walk_to(Vector3(61.6,0,-22.65),"approach")
	await step("closed",60)
	if stopped: return
	var unaware := samples.all(func(row): return row.pursuing == 0 and row.rays == 0 and row.pair.all(func(b): return b.remaining == 0 and b.dest == null and b.door[0] == 0))
	check("clear-path override prevents covered acquisition",true,unaware)
	if not unaware: return
	if stage == "back-rooms-south":
		await walk_to(Vector3(60.8,0,-20.88),"near")
		if not await activate("00007"): return
		await step("near",89)
		if not await activate("00007"): return
		await step("closing",72)
		look(180,0)
		key(KEY_S,true); key(KEY_SHIFT,true)
		await step("retreat",80)
		key(KEY_S,false); key(KEY_SHIFT,false)
		await step("wait",65)
		return
	if not await activate("00006"): return
	await step("east",14)
	if stage == "back-rooms-close":
		await walk_to(Vector3(62.58,0,-22.89),"east")
		await step("east",93)
		if not await activate("00006"): return
		await step("closing",95)
		await walk_to(Vector3(60.8,0,-23.18),"withdraw")
		await step("withdraw",70)
		look(180,0)
		key(KEY_S,true); key(KEY_SHIFT,true)
		await step("clear",50)
		key(KEY_S,false); key(KEY_SHIFT,false)
		await step("clear",22)
		return
	await walk_to(Vector3(61.77,0,-21.85),"east")
	if not await activate("00007"): return
	await step("south",8)
	look(180,0)
	key(KEY_S,true); key(KEY_SHIFT,true)
	await step("retreat",80)
	key(KEY_S,false); key(KEY_SHIFT,false)
	await step("wait",145)

func look(yaw: float, pitch: float) -> void:
	var event := InputEventMouseMotion.new()
	event.position = host.get_viewport_rect().get_center()
	event.relative = Vector2(wrapf(yaw-shell.view.facing.x,-180,180)/shell.view._response.mouse_x,(pitch-shell.view.facing.y)/shell.view._response.mouse_y)
	host.get_viewport().push_input(event,true)
	shell.view.advance(STEP)

func walk_to(point: Vector3, phase: String) -> void:
	key(KEY_W,true); key(KEY_SHIFT,true)
	for i in 100:
		if stopped: break
		var delta: Vector3 = (point-shell.placement.snapshot().position).slide(Vector3.UP)
		if delta.length() < 0.065: break
		look(rad_to_deg(atan2(delta.x,-delta.z)),0)
		await step(phase,1)
	key(KEY_W,false); key(KEY_SHIFT,false)
	await step(phase,3)

func activate(id: String) -> bool:
	if stopped: return false
	var door: Dictionary = play_doors._states[BLOCK+id]
	var delta: Vector3 = door.node.global_transform*door.centre-shell.view.combat_aim(scope).origin
	look(rad_to_deg(atan2(delta.x,-delta.z)),-rad_to_deg(asin(delta.normalized().y)))
	key(KEY_2,true); await step("aim",1); key(KEY_2,false); await step("aim",1)
	var revision: int = door.revision
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed; event.position = host.get_viewport_rect().get_center()
		host.get_viewport().push_input(event,true); await step("click",1)
	var started: bool = door.revision > revision and not door.motion.is_empty()
	check("ordinary player activates "+id,true,started)
	if not started: observations.click_failure = [delta,shell.view.facing,shell.message,door.open,door.motion]
	return started

func step(phase: String, count: int) -> void:
	if stopped: return
	for i in count:
		if stage in ["back-rooms-lure","back-rooms-stealth","back-rooms","back-rooms-close","back-rooms-south"] and samples.size() == 74: await view_pair()
		var before: int = observations.get("update_compute",{}).get("total_usec",0)
		core.enemies.placement.motion_costs.clear()
		await tick(1,STEP)
		if not core.snapshot().ready or not core.gates.simulation() or core.snapshot().status == "dead":
			stopped = true
			observations.stopped = [core.snapshot(),shell.message]
			check("eligible "+phase,true,false)
			return
		var poses := []
		for actor: String in actors: poses.append(actor_sample(actor))
		var counters: Dictionary = core.enemies.placement.motion_costs
		var segments := 0
		var rays := 0
		for cost: Dictionary in counters.values():
			segments += cost.segments
			rays += cost.get("route_rays",0)
		var pursuing := 0
		for id: String in core.movement._result.actors:
			if not core.sensing.movement_intent(scope,id).destination.is_empty(): pursuing += 1
		samples.append({"i":samples.size(),"phase":phase,"player":shell.placement.snapshot().position,"pair":poses,
			"pursuing":pursuing,"segments":segments,"rays":rays,"usec":observations.update_compute.total_usec-before,
			"sensing":shell.update_costs.sensing_usec,"movement":shell.update_costs.movement_usec})

# Post-step diagnostics only. The clue ray can already see past a door
# made non-solid this step. The cue records the live pre-motion request.
func actor_sample(actor: String) -> Dictionary:
	var projection: Dictionary = core.sensing.projection(scope,actor)
	var intent: Dictionary = core.sensing.movement_intent(scope,actor)
	var seen: Dictionary = intent.track.observation
	var dest: Dictionary = intent.destination
	var state: Dictionary = core.movement._states.get(actor,{})
	var result: Dictionary = core.movement._result.actors.get(actor,{})
	var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,core.world._ticket)
	var door: Dictionary = play_doors._states[BLOCK+PAIR.values()[actors.find(actor)]]
	var geo: Dictionary = core.sensing._geometry(actor,core.player_actor)
	var contact := ""
	var point: Vector3 = dest.get("position",dest.get("centre",geo.position))
	var ray := PhysicsRayQueryParameters3D.create(pose.position,point,1,[pose.rid]); ray.hit_from_inside = true
	var hit: Dictionary = shell.dungeon_assembly.placement_space(core.world._ticket).intersect_ray(ray)
	if not hit.is_empty():
		contact = play_doors.key_for(hit.collider)
		if contact.is_empty(): contact = shell.dungeon_assembly._hit_record(hit.collider,hit.shape) if hit.collider is StaticBody3D else "body"
	var context: Dictionary = core.movement._provider.get_ref().movement_context(core.movement._decision_request(actor,intent))
	context = core.movement._permissions(context,actor)
	var body: Dictionary = core.enemies.placement._bodies[actor]
	var clear: bool = body.motor.contact_volume_clear(body.node.get_world_3d().direct_space_state,body.motor._shape.shape,pose.position,core.movement.profile(actor).value.surface)
	var centre: Vector3 = observations.pair[actors.find(actor)][7]
	var local: Vector3 = door.base.basis.inverse()*(pose.position-centre)
	var crossed: bool = local.z < -0.45 and local.z > -0.65 and absf(local.x) < door.box.size.x*0.5
	return {"actor":actor,"position":pose.position,"clear":clear,"crossed":crossed,"near":core.sensing.relevance._near.has(actor),"scheduled":not result.is_empty(),
		"stealth":projection.track.get("stealth",{}),"minute":int(core.calendar.query().timestamp/60000.0),
		"target":projection.target,"reason":projection.track.get("reason"),"sense":seen.get("sense"),"age":core.sensing._elapsed-int(seen.get("simulation_ns",core.sensing._elapsed)),
		"visible":geo.visible,"acoustic":geo.acoustic,"prior":projection.track.get("prior",false),"remaining":intent.track.remaining,
		"dest":point if not dest.is_empty() else null,"precision":dest.get("precision"),"source":dest.get("sense"),
		"restrictions":[context.paralyzed,context.knockback,context.attack_movement],"travel":result.get("travel"),
		"kind":result.get("tactic",result.get("kind")),"blocked":result.get("reason"),"route":state.route if state.get("has_route",false) else null,
		"door":[door.revision,door.open,not door.motion.is_empty(),door.pending],"first":contact,"action":result.get("door",{}).get("kind"),
		"shape":pose.shape.height,"probes":core.enemies.placement.motion_costs.get(actor,{}).get("results",{})}

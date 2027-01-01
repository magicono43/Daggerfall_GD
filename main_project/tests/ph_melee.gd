extends "res://tests/ph_prop_impact.gd"
## Reports 1/3. Only setup relocates residents or adjusts health. The rendered
## course uses the ordinary shell's real physics loop and observes post-draw.
const CLEAR := Vector3(17.60570,12.8,-7.297575)
var second := ""
const Visuals = preload("res://scripts/av/first_person_visuals.gd")
var trial := ""
var data := {}
var start_camera := Vector3.ZERO
var capture_frame: Image
var counter: CountedContacts

class CountedContacts extends "res://scripts/combat/player_contacts.gd":
	var counts := {"rays":0,"classifications":0,"actors":[],"candidates":[]}
	func _ray(a: Dictionary, profile: Dictionary, point: Vector3, central := false) -> Dictionary:
		counts.rays += 1
		return super._ray(a,profile,point,central)
	func _call(method: String, request: Dictionary) -> Dictionary:
		var result := super._call(method,request)
		if method == "contact_candidates": counts.candidates = result.get("actors",[])
		if method == "contact_actor": counts.actors.append(request.actor)
		if method == "contact_classify": counts.classifications += 1
		return result

func install_overrides(mods: RefCounted) -> void:
	if stage == "prop-stock":
		details = host.fixture.ai_details
		scheduler = core.sensing.relevance
		return
	super.install_overrides(mods)
	if stage == "prop-miss":
		var path: String = mods.root.path_join("Overrides/strike.json")
		var patch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		patch.entries[0].value.material_accuracy.steel = 0
		write(path,JSON.stringify(patch))

func encounter() -> void:
	var trials: Array = {
		"prop-melee":["idle","survive","kill","pair","cleave"],
		"prop-lethal":["survive","kill","survive-up","kill-up","empty","empty-up"],
		"prop-cleave":["pair","cleave","pair-up","cleave-up","wide"],
		"prop-miss":["miss","miss-up"],
		"prop-stock":["stock"]
	}[stage]
	observations.trials = {}
	for test: String in trials:
		if test != trials.front():
			await return_title()
			if not start_scenario("border-0"): return
			await wait_entry()
			await frames(3)
			check("next session ready",true,core.snapshot().ready)
			if not core.snapshot().ready: return
			scope = core.snapshot().session
			play_doors = shell.dungeon_assembly.mechanism_owner()
			play_doors.set_physics_process(false)
			if not ready_pair(): return
		trial = test
		await fight()
		if trial != "idle" and not data.get("verified",false): return
	observations.melee_complete = observations.trials.size() == trials.size()

func reset_counters() -> void:
	# This fixture samples contact work only. No NPC profiling is enabled.
	pass

func multiple() -> bool: return trial.trim_suffix("-up") in ["pair","cleave","stock","wide"]
func lethal() -> bool: return trial.begins_with("kill") or trial.begins_with("cleave")
func health(id: String) -> int: return core.actors.vital_projection(scope,id).current.health

func position_rat(id: String, at: Vector3) -> bool:
	if observations.residents.get(id,[""])[0] != "dungeon-rat":
		check("live rat "+id,true,false)
		return false
	surfaces[id] = core.movement.profile(id).value.surface
	place(id,at)
	var b: Dictionary = core.enemies.placement._bodies[id]
	var step: Dictionary = b.motor.segment(b.node.global_position,Vector3.ZERO,surfaces[id],true)
	check("supported "+id,true,step.ok)
	return step.ok

func weapon_profile() -> String: return "dfu-item-122"

func fight() -> void:
	if not confirm_solids(): return
	var parked: Dictionary = core.enemies.placement._bodies[archer]
	place(archer,Vector3(27.5,0,-12.775))
	var safe: bool = parked.motor.segment(parked.node.global_position,Vector3.ZERO,surfaces[archer],true).ok
	check("supported archer",true,safe)
	if not safe: return
	# Equip sends B before the first tick can restore fixture focus.
	if shell._focus_hold != 0:
		observations.focus_before_equip = trial
		shell.focus_changed(true)
	await equip_population_weapon(weapon_profile())
	var source: Dictionary = core.player_combat.source().source
	var equipped := [source.get("profile"),source.get("material"),core.player_combat._drawn]
	check("ready steel",[weapon_profile(),"steel",true],equipped)
	if equipped != [weapon_profile(),"steel",true]: return
	if not position_rat(rat,CLEAR): return
	subjects = [rat]
	if multiple():
		second = observations.markers[PREFIX+"00113"]
		if not position_rat(second,Vector3(17.72,12.8,-6.57)): return
		subjects.append(second)
		shell.view.place_facing(scope,{"version":1,"yaw":64.0 if trial == "wide" else 82.0,"pitch":44.0})
	else:
		face_enemy(rat)
		if trial.begins_with("empty") and not position_rat(rat,Vector3(21,12.8,-5.675)): return
	if lethal(): check("lower rat HP before observation",true,set_population_pool(rat,"health",4).ok)
	check("HP control",4 if lethal() else 9,health(rat))
	if trial != "stock": shell.combat_feedback._rng.seed = 7
	start_camera = shell.view_camera.rotation
	data = {"charges":[],"edges":[],"resets":[],"gates":[],"hits":[],"draws":[],"deaths":[],"source":source,"facing":start_camera,
		"initial":facts(),"poses":{},"serial":core.player_combat._serial}
	observations.trials[trial] = data
	ticks = []
	window = trial+"-"
	capture_frame = null
	if details:
		counter = CountedContacts.new()
		counter.bind(scope,core.player_combat._contacts.world)
		core.player_combat._contacts = counter
	shell.action_input.invalidated.connect(reset_seen)
	core.gates.changed.connect(gate_seen)
	core.physical.component_settled.connect(observe_contact)
	core.physical.attack_settled.connect(settled)
	core.enemies.actor_defeated.connect(defeated)
	if stage == "prop-lethal":
		data.falls = []
		core.corpses.remains_ready.connect(body_fall)
	if DisplayServer.get_name() == "headless": await controlled_steps()
	else: await natural_frames()
	if stage == "prop-lethal": core.corpses.remains_ready.disconnect(body_fall)
	core.enemies.actor_defeated.disconnect(defeated)
	core.physical.component_settled.disconnect(observe_contact)
	core.physical.attack_settled.disconnect(settled)
	core.gates.changed.disconnect(gate_seen)
	shell.action_input.invalidated.disconnect(reset_seen)
	if capture_frame != null: capture_frame.save_png(sandbox.path_join(window+"impact.png"))
	if details: data.queries = counter.counts.duplicate(true)
	data.ticks = ticks
	data.end = facts()
	data.remains = core.corpses.projection(scope,rat).get("ready",false)
	write(sandbox.path_join(window+"fight.json"),JSON.stringify(data))
	verify_fight()

func facts() -> Dictionary:
	var p: Dictionary = core.actors.activity_projection(scope,core.player_actor).practice
	var hp := {}
	for id: String in subjects: hp[id] = health(id)
	return {"practice":[p["long-blade"],p["critical-strike"]],"hp":hp,
		"fatigue":core.actors.vital_projection(scope,core.player_actor).current.fatigue,
		"condition":core.player_combat.source().source.condition,"draws":core.randomness.snapshot().sources.combat.logical_count}

func reset_seen(reason: String) -> void:
	data.resets.append([ticks.size(),reason,shell.action_input._epoch,core.gates._holds.duplicate(true)])
func gate_seen() -> void:
	data.gates.append([ticks.size(),core.gates._holds.duplicate(true),shell.action_input._epoch])
func defeated(fact: Dictionary) -> void: data.deaths.append([ticks.size(),fact])
func body_fall(fact: Dictionary) -> void:
	var voice: Dictionary = shell.local_audio.voices.get("remains:"+fact.corpse,{})
	data.falls.append([ticks.size(),fact.actor,voice.get("started",false),voice.get("effective_gain",0)])
func settled(e: Dictionary) -> void:
	data.charges.append([ticks.size(),e.attack,core.physical._attacks[e.attack].cost.applied])
func observe_contact(e: Dictionary) -> void:
	if e.actor != core.player_actor: return
	var a: Dictionary = core.player_combat._active
	var key := JSON.stringify([e.operation,e.component.id,e.target])
	var av: Node = shell.combat_feedback
	var v: Dictionary = shell.local_audio.voices.get(key+":impact",{})
	data.hits.append({"tick":ticks.size(),"id":e.operation,"target":e.target,"component":e.component.duplicate(true),
		"point":e.point,"decision":av.decisions.get(key,{}).duplicate(true),"blood":av._blood.size(),
		"started":v.get("started",false),"gain":v.get("effective_gain",0),"aim":a.aim.duplicate(true),
		"order":a.contacts.initial.duplicate(true),"cost":core.physical._attacks[a.id].cost.duplicate(true),
		"stop":core.physical._targets[e.operation].stop_attack,"after":facts()})

func button_edge(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = down
	host.get_viewport().push_input(event)
	data.edges.append([ticks.size(),down])
func drag(delta: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = delta
	host.get_viewport().push_input(event)
	data.edges.append([ticks.size(),delta,shell.player_combat_input._net])

func turn(_next: int) -> void:
	if trial != "idle": button_edge(true)

func next_leg() -> bool:
	var n := ticks.size()
	if trial != "idle":
		match n:
			3: drag(Vector2(0,160))
			30:
				if trial.ends_with("-up"): button_edge(false)
			32:
				if trial.ends_with("-up"): button_edge(true)
			36: drag(Vector2(96,20))
			72:
				if stage != "prop-loose": drag(Vector2(-120,0))
			76: button_edge(false)
			80: drag(Vector2(32,0))
	return n < 88 and core.gates.simulation()

func record_step(elapsed: int) -> void:
	var pc: RefCounted = core.player_combat
	var state: Dictionary = pc.presentation()
	var a: Dictionary = state.get("attack",{})
	var input: RefCounted = shell.action_input
	var row := {"us":elapsed,"combat_us":shell.update_costs.get("player_combat_usec",-1),"epoch":input._epoch,
		"held":input.held("attack"),"physical":input._physical.size(),"mouse":not shell.view._gestures.is_empty(),
		"samples":shell.player_combat_input._samples.size(),"camera":(shell.view_camera.rotation-start_camera).length(),
		"serial":pc._serial,"attack":a,"visible":state.get("visible",false),"frame":Visuals.sample(a,5,2)}
	if ticks.size() == 4:
		data.admission = pc._active.get("contact_profile",{}).duplicate(true)
		data.save = pc.native_capture().get("kind","")
		if stage in ["prop-cap","prop-loose"]:
			data.origin = pc._active.profile_origin.duplicate(true)
	if ticks.size() == 75 and stage == "prop-cap":
		data.wildcard = pc._active.get("contact_profile",{}).duplicate(true)
	if ticks.size() == 26:
		for id: String in subjects:
			data.poses[id] = core.enemies.placement._bodies[id].node.global_position
	if ticks.size() == 70: data.released = pc.native_capture().ok and pc._receipts.is_empty() and core.physical._targets.is_empty() and core.physical._attacks.is_empty() and shell.combat_feedback.decisions.is_empty()
	ticks.append(row)

func drawn() -> void:
	if not timing.collecting: return
	super.drawn()
	var vis: Control = shell.first_person_visuals
	var key: Variant = JSON.parse_string(vis.diagnostic.key) if vis.diagnostic.has("key") else []
	var blood := []
	for b: Dictionary in shell.combat_feedback._blood:
		if b.node.is_visible_in_tree(): blood.append(b.node.global_position)
	data.draws.append([ticks.size(),key.slice(0,4),blood])
	if not details and capture_frame == null and ticks.size() >= 30:
		capture_frame = host.get_viewport().get_texture().get_image()

func verify_fight() -> void:
	check(trial+" duration",88,ticks.size())
	if ticks.size() != 88 or trial == "idle": return
	check(trial+" SAVE refusal and release",["unfinished_native_player_attack",true],[data.save,data.released])
	var expected := 0 if trial.begins_with("empty") else 2 if multiple() and stage != "prop-cap" else 1
	check(trial+" one charge",[[27,"player-melee-1",11]],data.charges)
	check(trial+" settled contacts",subjects.slice(0,expected),data.hits.map(func(e): return e.target))
	var horizontal := 0.25 if stage == "prop-cap" else 0.45 if stage == "prop-loose" else 0.5
	var vertical := 0.25 if stage == "prop-cap" else 0.30 if stage == "prop-loose" else 0.375
	for e: Dictionary in data.hits:
		var offset: Vector3 = e.point-e.aim.origin
		var axial: float = offset.dot(e.aim.forward)
		var right: Vector3 = e.aim.forward.cross(Vector3.UP).normalized()
		var x := offset.dot(right)
		var y := offset.dot(right.cross(e.aim.forward))
		var ellipse := Vector2(x/horizontal,y/vertical)
		check(trial+" forward witness "+e.target,true,axial > 0 and offset.length() <= 2.25001 and ellipse.length() <= 1.00001)
		if trial == "wide" and e.target == second:
			# Upright capsule. Even the closest lateral edge must miss the old circle.
			var centre: Vector3 = data.poses[second]-e.aim.origin
			check("second rat beyond old width",true,absf(centre.dot(right))-0.30 > 0.25 and absf(x)>0.25)
		if DisplayServer.get_name() != "headless":
			check(trial+" audible impact "+e.target,true,e.started and e.gain > 0)
	if trial != "stock":
		check(trial+" death and remains",[1 if lethal() else 0,lethal()],[data.deaths.size(),data.remains])
		check(trial+" practice",[expected,expected],[data.end.practice[0]-data.initial.practice[0],data.end.practice[1]-data.initial.practice[1]])
		check(trial+" wear",0 if trial.begins_with("miss") else expected,data.initial.condition-data.end.condition)
		for i: int in data.hits.size():
			var hit: Dictionary = data.hits[i]
			var killed := i == 0 and lethal()
			var missed := trial.begins_with("miss")
			var c: Dictionary = hit.component
			check(trial+" contact "+str(i),[27,false,54 if i == 0 else 64,"miss" if missed else "positive",0 if missed else 4 if killed else 5],
				[hit.tick,hit.stop,c.draws.hit,c.kind,c.actual_loss])
			check(trial+" cue "+str(i),true,hit.decision.blood == (not missed) and hit.decision.sound != null)
			if killed: check(trial+" cause and attribution",["physical-melee","player","actor-dead"],[c.physical.attribution.cause,c.physical.attribution.source,c.termination])
	if stage == "prop-lethal":
		check(trial+" body fall only on confirmed death",1 if lethal() else 0,data.falls.size())
		if lethal() and not data.falls.is_empty():
			check(trial+" body fall voice",true,data.falls[0][1] == rat and data.falls[0][2] and data.falls[0][3] > 0)
	check(trial+" epoch",[],data.resets)
	var uninterrupted := true
	for n in range(3,63):
		var a: Dictionary = ticks[n].attack
		if a.get("id") != "player-melee-1" or a.cancelled or a.elapsed_ns != (n-3)*16666667 or a.marker != (n>=27) or ticks[n].frame != floori((n-3)/12.0):
			uninterrupted = false
	check(trial+" complete animation",true,uninterrupted and ticks[63].attack.is_empty())
	if trial.ends_with("-up"):
		check(trial+" real release and repress",[false,false,true,true],[ticks[31].held,ticks[31].mouse,ticks[33].held,ticks[33].mouse])
	check(trial+" early gesture discarded",0,ticks[36].samples)
	if DisplayServer.get_name() != "headless":
		var frames_seen := {}
		var blood_count := 0
		var matched := true
		for draw: Array in data.draws:
			var n: int = draw[0]-1
			if n < 3 or n >= 63: continue
			if draw[1] != ["WEAPON04.CIF",1.0,float(ticks[n].frame),"steel"]: matched = false
			frames_seen[ticks[n].frame] = true
			blood_count = maxi(blood_count,draw[2].size())
		check(trial+" drawn frames match",true,matched and frames_seen.size() == 5)
		if trial != "stock": check(trial+" simultaneous blood",0 if trial.begins_with("miss") else expected,blood_count)
	check(trial+" holds through impact",true,ticks[28].held and ticks[28].mouse)
	check(trial+" keeps camera until release",true,ticks.slice(3,80).all(func(row): return row.camera < 0.00001))
	check(trial+" no stale hold after release",false,ticks[79].held or ticks[79].mouse)
	check(trial+" no buffered swing",data.serial+1,ticks[71].serial)
	check(trial+" fresh gesture",data.serial+1 if stage == "prop-loose" else data.serial+2,ticks[75].serial)
	check(trial+" released look",true,not ticks.back().mouse and ticks.back().camera > 0.001)
	data.verified = true

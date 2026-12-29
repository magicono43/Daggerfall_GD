extends "res://tests/ph_prop_pursuit.gd"
## A real package, later loose field and supported cold continuation at
## the opening wall. Keep the active user profile outside the fixture.
const PACKAGE := "prop.review"
const PROFILE := "ground-vermin"

func tables() -> bool: return stage == "prop-table-mod"

func patch(path: String, fields: Dictionary) -> void:
	write(path,JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"patch",
		"entries":[{"id":PROFILE,"value":fields}]}))

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	var mods: RefCounted = host.controller.mods
	var defs: RefCounted = host.controller.providers.definitions
	var writer := stage != "prop-reader"
	var folder: String = mods.root.path_join("Mods/PropReview")
	if writer:
		preload("res://tests/ph_border_slopes.gd").install_markers(self,mods,{"junction":arrival_marker()})
		var package: Dictionary = manifest(PACKAGE)
		package.capabilities = ["data.npc-movement-v1"]
		package.content = ["motion.json"]
		write(folder+"/mod.json",JSON.stringify(package))
		patch(folder+"/motion.json",{"detour_metres":1.25,"detour_probes":17,"retry_ns":350000000})
		patch(mods.root.path_join("Overrides/retry.json"),{"retry_ns":300000000})
		mods.rescan()
		mods.edit(PACKAGE,"toggle")
		check("isolated profile",true,mods.save_profile().ok)
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	host.controller.select_folder(fixture.classic_source)
	if writer:
		var bad: Dictionary = host.controller.prepared_content
		observations.issues = bad.get("issues",[])
		var rejected: bool = not bad.ok and defs._active.is_empty() and core.enemies._actors.is_empty()
		check("failed publication leaves no partial catalog or actors",true,rejected)
		if not rejected: return result()
		var attributed := false
		for issue: Dictionary in observations.issues:
			if issue.kind != "invalid" or not issue.omittable: continue
			var provider: Variant = JSON.parse_string(issue.source)
			if provider is Dictionary and provider.file == "motion.json" and "Bounded detour count" in issue.reason:
				attributed = true
		check("bad budget still attributed to managed file",true,attributed)
		patch(folder+"/motion.json",{"detour_metres":1.25,"detour_probes":3,"retry_ns":350000000})
		mods.rescan()
		host.controller.check_content()
	check("valid publication",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("run")
	host.render()
	shell.synchronize_startup()
	host.set_physics_process(false)
	var expected := {}
	if writer:
		start_scenario("border-0")
		await wait_entry()
		await frames(3)
	else:
		var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
		check("saved evidence",true,decoded.ok)
		if not decoded.ok: return result()
		expected = decoded.value
		await load_slot(expected.identity)
		close_picker()
	check("ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	scope = core.snapshot().session
	play_doors = shell.dungeon_assembly.mechanism_owner()
	play_doors.set_physics_process(false)
	if writer:
		if not ready_pair(): return result()
	else:
		rat = expected.actor
	var record: Dictionary = defs.query("npc.movement","profiles",PROFILE).record
	var p: Dictionary = core.movement.profile(rat).value
	check("locked package geometry, loose cadence",[PACKAGE,"@loose",1.25,3,300000000,"locked"],
		[record.fields.detour_probes.provider,record.fields.retry_ns.provider,p.detour_metres,int(p.detour_probes),int(p.retry_ns),defs.preparation_gate().get("kind")])
	if tables():
		if not geometry(): return result()
		place(rat,TABLE_START)
		await frames(3)
	if writer: await write_wait()
	else: await read_wait(expected)
	await return_title()
	check("movement released",{},core.movement._states)
	return finish_population()

func current_wait() -> Dictionary:
	var s: Dictionary = core.movement._states[rat]
	var b: Dictionary = core.enemies.placement._bodies[rat]
	return {"sequence":s.sequence,"deadline":s.retry,"elapsed":core.movement._elapsed,
		"position":str(b.node.global_position),"attack":core.combat._states.get(rat,{}).get("attack",{}).get("id",""),
		"has_route":s.has_route,"target":s.target}

func write_wait() -> void:
	var b: Dictionary = core.enemies.placement._bodies[rat]
	core.enemies.placement.measure_motion = true
	var retries := []
	for i in 150:
		core.enemies.placement.motion_costs.clear()
		b.motor.sweep_sample = []
		await tick(1,STEP)
		if core.movement._result.actors.get(rat,{}).get("kind") != "blocked_wait": continue
		var costs: Dictionary = core.enemies.placement.motion_costs[rat]
		check("authored bound at "+str(i),[1,3],[costs.searches,costs.candidates])
		check("managed length",true,b.motor.sweep_sample.any(func(v): return is_equal_approx(v[1].length(),1.25)))
		retries.append(i)
		if retries.size() == 3: break
	b.motor.sweep_sample = null
	core.enemies.placement.measure_motion = false
	observations.retries = retries
	check("three waits",3,retries.size())
	if retries.size() != 3: return
	check("300 ms cadence",[18,18],[retries[1]-retries[0],retries[2]-retries[1]])
	var state := current_wait()
	check("settled wait",true,state.attack == "" and not state.has_route and state.deadline-state.elapsed == 300000000)
	if tables(): return
	var identity := await save_named("Prop wait")
	if not identity.is_empty():
		write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"identity":identity,"actor":rat,"state":state}).get_string_from_utf8())
	close_picker()

func read_wait(expected: Dictionary) -> void:
	var state := current_wait()
	check("restored wait and pose",true,Equal.equal_input(expected.state,state))
	var b: Dictionary = core.enemies.placement._bodies[rat]
	var surface: Dictionary = core.movement.profile(rat).value.surface
	check("current supported capsule",true,b.motor.segment(b.node.global_position,Vector3.ZERO,surface,true).ok)
	var draws: Dictionary = core.randomness.snapshot().sources
	core.enemies.placement.measure_motion = true
	core.enemies.placement.motion_costs.clear()
	await tick(17,STEP)
	check("no early search",false,core.enemies.placement.motion_costs.has(rat))
	await tick(1,STEP)
	var costs: Dictionary = core.enemies.placement.motion_costs.get(rat,{})
	check("first due search",[1,3],[costs.get("searches"),costs.get("candidates")])
	core.enemies.placement.measure_motion = false
	var after := current_wait()
	check("no replay",[state.position,state.sequence,"",state.deadline+300000006],[after.position,after.sequence,after.attack,after.deadline])
	for purpose in ["npc-tactics","combat"]:
		check("no repeated draws "+purpose,draws[purpose],core.randomness.snapshot().sources[purpose])

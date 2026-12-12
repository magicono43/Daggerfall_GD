extends RefCounted
## Two terminal failures need independent sessions. PH uses a controlled
## formula callback, speed source and (for validation) malformed TIME proposal.
const Formula = preload("res://scripts/rule/ground_formulas.gd")
const Publication = preload("res://tests/publication_cases.gd")
const Source = preload("res://tests/controlled_ground_provider.gd")
const STEP := 1.0/60.0
const PACKAGE := "ground.validation"
var calls := []
var fail_formula := false
var detached := true

func calculate(value: Dictionary) -> float:
	calls.append(value.gait)
	detached = detached and value.profile.divisor == 40 and value.profile.run_base == 1.5 and value.profile.surface.has("step_up")
	var speed := Formula.new().calculate(value)
	value.profile.surface.clear()
	value.profile.divisor = 0
	return NAN if fail_formula else speed

class BadClock extends RefCounted:
	var original: RefCounted
	func ground_interval(context: Dictionary, delta: float) -> Dictionary:
		var proposal: Dictionary = original.ground_interval(context,delta)
		if proposal.ok: proposal.clock.simulation_unit = &"simulated-microsecond"
		return proposal

func publish(t: RefCounted, classic: String) -> bool:
	var controller: RefCounted = t.host.controller
	var mods: RefCounted = controller.mods
	var data: RefCounted = controller.providers.definitions
	var folder: String = mods.root.path_join("Mods/Ground")
	var package: Dictionary = t.manifest(PACKAGE)
	package.content = ["ground.json"]
	package.capabilities = ["data.ground-motor-v1"]
	var files := Publication.new()
	files.put(folder.path_join("mod.json"),package)
	var patch := {"domain":"move.ground","path":"policy","operation":"patch","entries":[{"id":"player","value":{"divisor":41,"run_base":0}}]}
	files.put(folder.path_join("ground.json"),patch)
	var loose := patch.duplicate(true)
	loose.entries[0].value = {"divisor":40}
	files.put(mods.root.path_join("Overrides/ground.json"),loose)
	mods.rescan()
	mods.edit(PACKAGE,"toggle")
	var staged: Dictionary = controller.providers.formulas.stage(PACKAGE,"1.0.0",[{"hook":Formula.HOOK,"contract":Formula.CONTRACT,"callback":calculate}])
	t.check("selected ground registration staged",true,staged.ok)
	if not staged.ok: return false
	controller.select_folder(classic)
	var candidate: Dictionary = controller.prepared_content
	t.check("invalid package rejected",false,candidate.ok)
	t.check("specific schema rejection",true,candidate.get("issues",[]).any(func(issue: Dictionary): return str(issue.get("reason","")).contains("Unsupported finite ground profile field: run_base")))
	t.check("no invalid DATA publication",-1,data.content_ticket())
	t.check("no partial MOD lock",false,mods.locked)
	if candidate.ok: return false
	patch.entries[0].value.run_base = 1.5
	files.put(folder.path_join("ground.json"),patch)
	mods.rescan()
	controller.check_content()
	t.check("corrected installed contribution recovers",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok:
		t.observations.failure = controller.prepared_content
		return false
	var entered: Dictionary = controller.continue_to_menu("run")
	t.check("commit and lock",true,entered.ok and mods.locked)
	if not entered.ok: return false
	t.host.render()
	t.shell.synchronize_startup()
	t.host.set_physics_process(false)
	var read: Dictionary = data.query("move.ground","policy","player")
	t.check("published ground readable",true,read.ok)
	if not read.ok: return false
	t.check("installed field",[PACKAGE,1.5],[read.record.fields.run_base.provider,read.record.value.run_base])
	t.check("loose wins",["@loose",40.0],[read.record.fields.divisor.provider,read.record.value.divisor])
	t.check("selected replacement locked",PACKAGE,t.core.formulas.active().winners[Formula.HOOK])
	return true

func retry_release(t: RefCounted, ground: RefCounted, clock: RefCounted, scope: String) -> bool:
	var request: Dictionary = ground._pending.duplicate(true)
	var ready: bool = not request.is_empty() and clock.activity_current(request) and ground.activity_current(request)
	t.check("performed proof ready for release fault",true,ready)
	if not ready: return false
	var prior: Dictionary = clock._proofs[request.operation].duplicate(true)
	var position: Vector3 = t.shell.placement.snapshot().position
	var serial: int = clock.serial
	# Perturb only TIME's copy after CHAR commits, before acknowledgement.
	# The original MOVE evidence and request must survive an exact retry.
	var interrupt := func(_event: Dictionary):
		clock._proofs[request.operation].clock.end_sim += 1
	t.core.actors.activity_committed.connect(interrupt,CONNECT_ONE_SHOT)
	var rejected: Dictionary = ground.prepare_save_capture(scope)
	t.check("failed proof release blocks save",true,not rejected.ok and ground.reason.contains("acknowledgement"))
	t.check("independent MOVE evidence survives",true,ground._pending == request and ground.activity_current(request))
	if rejected.ok or not t.core.actors.activity.pending.has(request.actor): return false
	var paid: Dictionary = t.core.actors.activity_projection(scope,request.actor)
	var rng: Dictionary = t.core.randomness.snapshot()
	clock._proofs[request.operation] = prior
	var retried: Dictionary = ground.retry_activity()
	t.check("exact release retry succeeds",true,retried.ok)
	t.check("no second travel or interval",[position,serial],[t.shell.placement.snapshot().position,clock.serial])
	t.check("no second spend, practice or RNG",[paid,rng],[t.core.actors.activity_projection(scope,request.actor),t.core.randomness.snapshot()])
	t.check("acknowledged proof released",true,ground._proof.is_empty() and not ground.activity_current(request) and clock._proofs.is_empty())
	return retried.ok

func run(t: RefCounted, fixture: Dictionary) -> bool:
	# Use the same qualified source floor, posture and sided keys as kiting-two.
	var route := preload("res://tests/ph_rat_kiting_cases.gd").new()
	route.host = t.host
	route.shell = t.shell
	route.core = t.core
	if not route.before_population_prepare(fixture): return false
	if not publish(t,fixture.classic_source): return false
	if t.stage == "validation":
		t.observations.owner = await preload("res://tests/ordinary_activity_cases.gd").new().run(t,t.host)
		if t.observations.owner.has("failed") or not t.core.snapshot().session.is_empty(): return false
	if not t.select_control(route.population_entry_label()): return false
	await t.wait_entry()
	await t.frames(3)
	t.check("PH ready",true,t.core.snapshot().ready)
	if not t.core.snapshot().ready: return false
	var ground: RefCounted = t.shell.ground
	var body: Node3D = t.shell.placement
	var scope: String = t.core.snapshot().session
	var clock: RefCounted = ground.time_owner
	var profile: Dictionary = ground._gait_profile.duplicate(true)
	t.check("patched projection",[40.0,1.5,false],[profile.divisor,profile.run_base,profile.has("connectors")])
	var incompatible: Dictionary = profile.surface.duplicate()
	incompatible.standing_eye = 1.79
	t.check("schema accepts eye height","",preload("res://scripts/data/ground_policy.gd").surface_reason(incompatible))
	t.check("current capsule rejects eye height","Posture tuning incompatible with placement dimensions.",body.prepare_ground_posture(ground,scope,"standing",incompatible).get("reason",""))
	if t.shell._focus_hold != 0: t.shell.focus_changed(true)
	# The source landing starts above support. Air retains its takeoff gait.
	# Observe the actual landing before testing any ground inputs.
	for i in 60:
		await t.tick(1,STEP)
		if not body.air.airborne or not t.core.gates.simulation(): break
	var grounded: bool = not body.air.airborne and t.core.gates.simulation()
	t.check("source landing settles before gait checks",true,grounded)
	if not grounded: return false
	route.key(KEY_CTRL,true)
	await t.tick(1,STEP)
	route.key(KEY_CTRL,false)
	await t.tick(2,STEP)
	if not ground.prepare_save_capture(scope).ok: return false
	route.key(KEY_SHIFT,true)
	route.key(KEY_D,true)
	var input: RefCounted = t.shell.action_input
	var ready: bool = input.continuous_held("run") and input.movement().length() > 0
	t.check("stock left Shift and strafe held",true,ready)
	if not ready: return false
	calls.clear()
	await t.tick(1,STEP)
	var running: bool = ground._pending.get("context",{}).get("motion",{}).get("running",false)
	t.observations.run_start = {"gait":str(ground.last.get("gait")),"performed":str(ground.last.get("performed_velocity")),"airborne":body.air.airborne,"reason":ground.reason}
	t.check("running pending",true,running)
	if not running: return false
	var first: Dictionary = ground._pending.duplicate(true)
	await t.tick(1,STEP)
	t.check("fresh selected and standing calls",["run","walk","run","walk"],calls)
	t.check("detached even after callback mutation",true,detached and ground._gait_profile == profile and ground.profile.surface == profile.surface)
	var merged: Dictionary = ground._pending.duplicate(true)
	t.check("performed work remains pending",false,merged.is_empty())
	if merged.is_empty(): return false
	t.check("compatible interval grows",true,merged.operation == first.operation and merged.clock.start_sim == first.clock.start_sim and merged.clock.end_sim > first.clock.end_sim)
	t.check("current TIME proof",true,clock.activity_current(merged))
	var broken := merged.duplicate(true)
	broken.context.motion.running = 1
	t.check("changed performed motion rejected",false,t.core.actors.preview_ground_activity(ground,broken).ok)
	t.check("original still previews",true,t.core.actors.preview_ground_activity(ground,merged).ok)
	var source := Source.new("validation-source","CHAR",[])
	source.source_request = {"source":"validation-source","session":scope,"revision":1,"lifetime":"session","factors":{"run":0.5}}
	var speed: float = ground.last.gait.target_metres_per_second
	t.check("factor added",true,ground.gait.source(source,source.source_request).ok)
	await t.tick(1,STEP)
	t.check("live factor",true,is_equal_approx(ground.last.gait.target_metres_per_second,speed*0.5))
	t.check("changed source split and released old proof",true,not ground._pending.is_empty() and ground._pending.operation != merged.operation and not clock.activity_current(merged))
	source.source_request.factors.run = 0.75
	t.check("changed same revision rejects",false,ground.gait.source(source,source.source_request).ok)
	source.source_request.revision = 2
	t.check("new revision accepted",true,ground.gait.source(source,source.source_request).ok)
	await t.tick(1,STEP)
	t.check("new factor observed",true,is_equal_approx(ground.last.gait.target_metres_per_second,speed*0.75))
	if t.stage == "validation" and not retry_release(t,ground,clock,scope): return false
	t.check("save flush",true,ground.prepare_save_capture(scope).ok)
	t.check("no remaining activity or proof",true,clock._proofs.is_empty() and ground._pending.is_empty() and t.core.actors.activity.pending.is_empty())
	if not ground._pending.is_empty(): return false
	var before: Vector3 = body.snapshot().position
	var serial: int = clock.serial
	calls.clear()
	if t.stage == "validation-rule":
		fail_formula = true
	else:
		var bad := BadClock.new()
		bad.original = clock
		ground.time_owner = bad
	await t.tick(1,STEP)
	ground.time_owner = clock
	if fail_formula:
		t.check("invalid override stops before reference or fallback",["run"],calls)
		var failure: Dictionary = t.core.formulas.active().last_failure
		t.check("selected provider rejected",[PACKAGE,"invalid_result"],[failure.get("provider"),failure.get("kind")])
	else:
		t.check("bad clock rejects before travel","Malformed TIME/activity envelope; no physical travel performed.",ground.reason)
	t.check("no displacement on failure",before,body.snapshot().position)
	t.check("no chargeable work on failure",true,clock.serial == serial and clock._proofs.is_empty() and ground._pending.is_empty())
	return true

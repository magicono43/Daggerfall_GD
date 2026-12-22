extends RefCounted
## Adapt already-collected evidence after the measured course. The launcher
## owns final publication after process, trace and source identity validation.
const Collector = preload("res://scripts/performance/collector.gd")
const Report = preload("res://scripts/performance/report.gd")

static func _draft(fixture: Dictionary, result: Dictionary, workload: Dictionary, captures: Array, useful: String) -> Dictionary:
	workload.scenario = fixture.stage
	workload.fixture = fixture.fixture
	workload.seed = fixture.inputs.seed
	workload.clock = fixture.inputs.clock
	workload.mods = "isolated-stock"
	workload.warmup = 0
	var path: String = fixture.sandbox.path_join("source-identity.json")
	var r := Report.build(FileAccess.get_sha256(path),workload,captures,"passed",result.count,useful)
	if r.outcome == "passed": r.outcome = "pending"
	return r

static func combat(fixture: Dictionary, result: Dictionary) -> Dictionary:
	var o: Dictionary = result.observations
	var fighting: Dictionary = o.fighting
	var trace := FileAccess.get_sha256(fixture.sandbox.path_join("combat-behavior-trace.json"))
	var data := FileAccess.get_sha256(fixture.sandbox.path_join("effective-sources.json"))
	var classic := FileAccess.get_sha256(fixture.sandbox.path_join("classic-sources.json"))
	var host: Dictionary = o.profile.metrics.get("main/physics/host/update/elapsed",{})
	var work: Dictionary = o.profile.metrics.get("main/physics/sensing/scheduled/work",{})
	if trace.is_empty() or data.is_empty() or classic.is_empty() or fighting.samples.size() != 256 or host.get("n") != 256 or work.get("n") != 256: return {}
	var reference := Collector.new()
	reference.start("fixture","tick",["host"])
	var scheduled := 0
	for row: Dictionary in fighting.samples:
		reference.elapsed_us("host","including_probe",row.usec)
		scheduled += int(row.scheduled)
	if scheduled != work.total: return {}
	var captures := [o.profile,reference.stop()]
	if result.display != "headless":
		var frames: Array = fighting.rendered_intervals_usec
		if frames.is_empty() or frames.size() >= Collector.MAX_SAMPLES: return {}
		var draws := Collector.new()
		draws.start("main","draw",["frame"])
		for frame: int in frames: draws.elapsed_us("frame","interval",frame)
		captures.append(draws.stop())
	var workload := {"input":"fixed-combat-look-v2","data":classic+"-"+data,"population":o.live.roster,
		"cache":"fresh-root-after-entry","pacing":"post-draw" if fixture.render_paced else "physics",
		"capture":"host-phases-scheduled-v1","operations":fighting.samples.size(),"scheduled":scheduled}
	var useful := JSON.stringify([trace,fighting.contacts]).sha256_text()
	return _draft(fixture,result,workload,captures,useful)

static func launch(fixture: Dictionary, result: Dictionary) -> Dictionary:
	var o: Dictionary = result.observations
	var cache: Dictionary = o.menu_preparation.get("cache",{})
	var stamps := Collector.new()
	stamps.start("engine","launch",["offset","duration"])
	stamps.elapsed_us("offset","draw",o.launch.first_draw_usec)
	stamps.elapsed_us("offset","menu",o.menu_frame_tick_usec)
	stamps.elapsed_us("duration","worst_gap",o.launch.worst_frame_gap_usec)
	if fixture.stage == "controls":
		stamps.elapsed_us("offset","response",o.response_tick_usec)
		stamps.elapsed_us("duration","input_response",o.response_tick_usec-o.action_tick_usec)
	else:
		stamps.elapsed_us("offset","ph",o.ph_frame_tick_usec)
		stamps.elapsed_us("duration","scenario_to_draw",o.scenario_to_draw_usec)
	var workload := {"input":"ordinary-controls" if fixture.stage == "controls" else "title-scenario-fixture-"+fixture.stage,"data":fixture.profile_data,"population":o.records,
		"cache":"geography=%s layout=%s" % [cache.get("geography.inputs",{}).get("hit","unknown"),cache.get("layout.inputs",{}).get("hit","unknown")],
		"pacing":"project-capped","capture":"launch-markers-50ms","operations":1}
	var useful := JSON.stringify([o.domains,o.resources,o.records,o.has("ph_frame_tick_usec"),o.has("response_tick_usec")])
	return _draft(fixture,result,workload,[stamps.stop()],useful)

extends SceneTree
const Collector = preload("res://scripts/performance/collector.gd")
const Probe = preload("res://scripts/performance/physics_probe.gd")
var now := 0
var checks := 0
var failures := []

func check(label: String, expected, actual) -> void:
	checks += 1
	if expected != actual: failures.append({"check":label,"expected":expected,"actual":actual})

func collector() -> void:
	var c := Collector.new()
	c.count_work("a","disabled")
	check("off",0,c.begin("a","disabled"))
	check("off stores nothing",{},c.stop().metrics)
	check("start",true,c.start("game","physics",["a"],3,func(): return now))
	check("excluded",0,c.begin("b","never"))
	var parent := c.begin("a","same")
	now = 1
	var child := c.begin("a","same")
	now = 4
	c.end(child)
	now = 10
	c.end(parent)
	c.elapsed_us("a","zero",0)
	c.count_work("a","visits",7)
	c.count_work("a","visits",0)
	for i in 4: c.gauge("a","active",i,"actors")
	var report := c.stop()
	var m: Dictionary = report.metrics
	check("inclusive",13.0,m["game/physics/a/same/inclusive"].total)
	check("exclusive",10.0,m["game/physics/a/same/exclusive"].total)
	check("calls",2,m["game/physics/a/same/exclusive"].n)
	check("work",7.0,m["game/physics/a/visits/work"].total)
	check("zero",1,m["game/physics/a/zero/elapsed"].n)
	var g: Dictionary = m["game/physics/a/active/gauge"]
	check("ring",[3,4,2.0,3.0,false,1],[g.n,g.seen,g.mean,g.maximum,g.has("total"),report.evicted])
	check("stopped",false,c.enabled("a"))
	check("empty",false,Collector.stats([],"us","elapsed").has("mean"))
	var s := Collector.stats(range(1,101),"us","elapsed")
	check("distribution",[50.5,95,99,100],[s.median,s.p95,s.p99,s.maximum])
	c.start("game","draw",["a"])
	var bad := c.begin("a","one")
	c.begin("a","two")
	c.end(bad)
	check("out of order",1,c.stop().errors)
	c.start("game","draw",["a"])
	c.begin("a","unfinished")
	check("interrupted",1,c.stop().errors)
	c.start("game","draw",["a"])
	c.count_work("a","previous")
	c.reset()
	for i in Collector.MAX_NAMES + 1: c.count_work("a","work%d" % i)
	c.gauge("a","bad / input",INF,"actors")
	report = c.stop()
	check("reset, cardinality and invalid input",[Collector.MAX_NAMES,2,true],[report.metrics.size(),report.errors,report.metrics.has("game/draw/a/work0/work")])
	var probe := Probe.new()
	check("observer enabled",true,probe.samples.enabled("phase"))
	probe.samples.retire()
	check("window bound",false,c.start("main","physics",["a"],Collector.MAX_SAMPLES+1))
	c.start("main","physics",["a"])
	for i in Collector.MAX_DEPTH + 1: c.begin("a","recursion")
	check("depth rejected",1,c.stop().errors)
	c.start("main","physics",["a"])
	var stale := c.begin("a","old")
	c.reset()
	c.begin("a","current")
	c.end(stale)
	check("old token cannot close current span",1,c.stop().errors)
	c.start("main","physics",["a"],4,func(): return now)
	var first := c.begin("a","step")
	var other := Collector.new()
	other.start("worker","job",["a"],4,func(): return now)
	var second := other.begin("a","step")
	now += 8
	c.end(first)
	now += 1
	other.end(second)
	check("independent producers",[8.0,9.0],[c.stop().metrics["main/physics/a/step/exclusive"].total,other.stop().metrics["worker/job/a/step/exclusive"].total])
	c.start("main","physics",["a"])
	c.gauge("a","size",0,"actors")
	c.gauge("a","size",1,"bytes")
	c.count_work("a","negative",-1)
	check("wrong units and negative work",2,c.stop().errors)

func report_case() -> void:
	var report_type := preload("res://scripts/performance/report.gd")
	var c := Collector.new()
	c.start("test","iteration",["stats"])
	var input := range(100,0,-1)
	var correct := 0
	for i in 101:
		var timer := c.begin("stats","distribution")
		var row := Collector.stats(input,"count","work")
		c.end(timer)
		if i == 0:
			c.reset()
			continue
		if row.median == 50.5 and row.total == 5050: correct += 1
	check("all distributions computed",100,correct)
	c.count_work("stats","zero",0)
	var workload := {"scenario":"collector","fixture":"stats-v1","input":"descending","seed":"none","data":"1..100",
		"mods":"none","population":100,"cache":"warm","pacing":"sync","capture":"spans-2048","warmup":1,"operations":100}
	var report := report_type.build(FileAccess.get_sha256("res://scripts/performance/collector.gd"),workload,
		[c.stop()],"passed" if failures.is_empty() else "failed",checks,str(correct))
	print(report_type.summary(report))
	print("REPORT ",JSON.stringify(report))

func capture() -> void:
	var play := preload("res://scripts/performance/play_capture.gd")
	var w := preload("res://scripts/performance/frame_window.gd").new()
	w.draw(0)
	for i in 150: w.draw(i+1)
	w.tick("a",10,{"sensing_usec":2,"private":"secret"},0)
	w.tick("a",7,{"sensing_usec":1},2)
	w.draw(500)
	for i in 10: w.mark(501+i)
	for i in 5: w.draw(511+i)
	w.tick("b",15,{},-1)
	w.draw(516)
	w.tick("b",12,{},0)
	w.mark(517)
	var result := w.finish()
	check("bounded ring",[120,38,157,4,8,3],[result.recent.size(),result.recent[0].frame,result.recent[-1].frame,result.slow.size(),result.markers.size(),result.discarded_markers])
	var spike: Dictionary = result.slow[0].rows[4]
	check("ticks and allowlist",[350,2,17,{"sensing_usec":3},2,2],[spike.interval_us,spike.ticks,spike.host_us,spike.phases,spike.scheduled,spike.selections])
	check("after hitch",[true,spike,0],[result.markers[0].complete,result.markers[0].rows[4],result.markers[0].rows[5].ticks])
	check("interrupt and transition",[false,1,2,true],[result.markers[-1].complete,result.unfinished_ticks,result.segments,result.recent[-1].transition])
	check("released",[0,0,0],[w.serial,w.recent.size(),w.markers.size()])
	var bindings := preload("res://scripts/input/action_bindings.gd")
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_F6
	check("stock mark","mark",play.command(key,bindings.new()))
	check("rebinding wins","",play.command(key,bindings.new([{"kind":"key","code":KEY_F6,"modifier":"shift"}])))
	key.echo = true
	check("ignore echo","",play.command(key,bindings.new()))
	key.echo = false
	key.ctrl_pressed = true
	check("ignore shortcut","",play.command(key,bindings.new()))
	var storage := preload("res://scripts/startup/storage_owner.gd").new()
	storage.context = {"logs":OS.get_user_data_dir()}
	storage.adapter.faults.profile_stage = true
	check("write failure","",play.publish(storage,{"summary":"test"}))
	storage.adapter.faults.clear()
	var first := play.publish(storage,{"summary":"first"})
	var second := play.publish(storage,{"summary":"second"})
	check("unique files",true,not first.is_empty() and not second.is_empty() and first != second)
	w.mark(1)
	check("no preceding draw",false,w.finish().markers[0].complete)

func adapters() -> void:
	var profiles := preload("res://tests/performance_profiles.gd")
	var root_path := OS.get_user_data_dir()
	var file := FileAccess.open(root_path.path_join("source-identity.json"),FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var fixture := {"sandbox":root_path,"stage":"fresh","fixture":"stub","inputs":{"seed":"fixed","clock":"opening"},"profile_data":"test"}
	var result := {"count":1,"observations":{"menu_preparation":{},"launch":{"first_draw_usec":0,"worst_frame_gap_usec":11},
		"menu_frame_tick_usec":100,"ph_frame_tick_usec":200,"scenario_to_draw_usec":50,"records":1,"domains":1,"resources":1}}
	var report := profiles.launch(fixture,result)
	check("awaits launcher validation","pending",report.outcome)
	check("offset vs duration",[200.0,50.0],[report.metrics["engine/launch/offset/ph/elapsed"].mean,report.metrics["engine/launch/duration/scenario_to_draw/elapsed"].mean])
	fixture.stage = "controls"
	result.observations.merge({"response_tick_usec":50,"action_tick_usec":25})
	report = profiles.launch(fixture,result)
	check("input response",25.0,report.metrics["engine/launch/duration/input_response/elapsed"].mean)
	result.observations = {"profile":{"metrics":{}},"fighting":{"samples":[]}}
	check("missing combat preparation",{},profiles.combat(fixture,result))

func workload() -> void:
	var harness := preload("res://tests/performance_workload.gd")
	var level := {"scenario":"sum","fixture":"array-v1","input":"ones","data":"integer","operations":6,"warmup":2,
		"code":FileAccess.get_sha256("res://tests/performance_cases.gd"),"useful":"all ones summed","population":3,"required":{"visited":3}}
	var items := []
	var setup := func():
		items.append_array([1,1,1])
		return {"ok":true,"population":items.size()}
	var totals := []
	var step := func(_index):
		var sum := 0
		var visited := 0
		for item: int in items:
			sum += item
			visited += 1
		totals.append(sum)
		return {"ok":true,"work":{"visited":visited}}
	var validate := func(): return totals.size() == 8 and totals.all(func(v): return v == 3)
	var release := func(): items.clear(); totals.clear()
	var result := harness.run(level,setup,step,validate,release)
	check("second fixture",true,result.ok)
	if not result.ok: return
	check("warmups excluded",18.0,result.report.metrics["fixture/operation/observed/visited/work"].total)
	check("successful teardown",true,items.is_empty() and totals.is_empty())
	var absent := func(): return {"ok":false}
	check("no setup",false,harness.run(level,absent,step,validate,release).ok)
	check("missing preparation callback",false,harness.run(level,Callable(),step,validate,release).ok)
	level.population = 4
	check("wrong population",false,harness.run(level,setup,step,validate,release).ok)
	level.population = 3
	level.required.visited = 4
	check("short work",false,harness.run(level,setup,step,validate,release).ok)
	level.required.visited = 3
	check("wrong outcome",false,harness.run(level,setup,step,func(): return false,release).ok)
	check("failure teardown",true,items.is_empty() and totals.is_empty())

func breath(broken := false) -> void:
	# Exercise the actual declaration and validator against a tiny catalog.
	# The negative control drops only this throwaway registry's scope.
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	var adapter := preload("res://scripts/data/breath_policy.gd").new()
	var admitted := registry.register_adapter(adapter,"",[])
	check("register real breath adapter",true,admitted.ok)
	if not admitted.ok:
		registry.dispose()
		return
	var declaration: Dictionary = registry._adapters["actor.breath"].declaration
	check("registered reference domains",["actor.breath"],declaration.get("reference_domains",[]))
	if broken: declaration.erase("reference_domains")
	var fixture: RefCounted = load("res://tests/catalog_projection_cases.gd").new()
	fixture.check_breath(registry,{"actor.breath:policy":{"records":{"player":{}}},"unrelated:large":{"records":{"other":{}}}})
	for row: Dictionary in fixture.checks: check(row.scenario,row.expected,row.actual)
	registry.dispose()

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or args[0] not in ["collector","report","capture","adapters","workload","breath","breath_failure"]:
		print("INCOMPLETE missing performance check")
		quit(2)
		return
	if args[0] == "breath_failure": breath(true)
	else: call("report_case" if args[0] == "report" else args[0])
	print("PERFORMANCE ",JSON.stringify({"case":args[0],"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() and checks > 0 else 1)

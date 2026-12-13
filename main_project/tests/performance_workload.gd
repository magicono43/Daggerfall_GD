extends RefCounted
## Synchronous measured window. A fixture owns setup/verification, may time
## its existing tighter operation, and always tears down before publication.
const Collector = preload("res://scripts/performance/collector.gd")
const Report = preload("res://scripts/performance/report.gd")

static func run(level: Dictionary, prepare: Callable, operation: Callable, verify: Callable, teardown: Callable) -> Dictionary:
	for field: String in ["scenario","fixture","input","code","data","useful"]:
		if not level.get(field) is String or level[field].is_empty(): return {"ok":false,"reason":"missing "+field}
	if not prepare.is_valid() or not operation.is_valid() or not verify.is_valid() or not teardown.is_valid():
		return {"ok":false,"reason":"missing callback"}
	var n: int = level.get("operations",0)
	var warm: int = level.get("warmup",-1)
	if n <= 0 or n > Collector.MAX_SAMPLES or warm < 0 or warm > Collector.MAX_SAMPLES or level.get("population",0) <= 0 or level.get("required",{}).is_empty():
		return {"ok":false,"reason":"invalid level"}
	var ready: Dictionary = prepare.call()
	var c := Collector.new()
	c.start("fixture","operation",["stage","observed"])
	var failure := ""
	if not ready.get("ok",false) or ready.get("population") != level.population:
		failure = "preparation or observed population"
	var measured := 0
	for i in warm+n:
		if not failure.is_empty(): break
		var started := Time.get_ticks_usec()
		var row: Dictionary = operation.call(i)
		var elapsed := Time.get_ticks_usec()-started
		if not row.get("ok",false):
			failure = "operation "+str(row.get("reason","failed"))
			break
		for name: String in level.required:
			if row.get("work",{}).get(name) != level.required[name]:
				failure = "unexpected work "+name
				break
		if not failure.is_empty(): break
		if i < warm: continue
		measured += 1
		c.elapsed_us("stage","total",row.get("elapsed",elapsed))
		for name: String in row.get("parts",{}): c.elapsed_us("stage",name,row.parts[name])
		for name: String in row.work: c.count_work("observed",name,row.work[name])
	var summary := c.stop()
	if failure.is_empty() and (measured != n or summary.errors or summary.evicted): failure = "incomplete window"
	for metric: Dictionary in summary.metrics.values():
		if failure.is_empty() and metric.n != n: failure = "missing observations"
	if failure.is_empty() and not verify.call(): failure = "incorrect result"
	teardown.call()
	if not failure.is_empty(): return {"ok":false,"reason":failure,"measured":measured}
	var workload := {"scenario":level.scenario,"fixture":level.fixture,"input":level.input,"seed":"none",
		"data":level.data,"mods":"none","population":ready.population,"cache":"prepared","pacing":"sync",
		"capture":"work-v1","warmup":warm,"operations":measured}
	var report := Report.build(level.code,workload,[summary],"passed",measured+2,level.useful)
	return {"ok":true,"report":report}

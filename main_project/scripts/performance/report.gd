extends RefCounted
## Only pass public, fixture-defined labels and counts. Paths and raw owner
## results belong to the isolated runner's private reproduction files.
const SCHEMA := "performance-v1"

static func environment() -> Dictionary:
	var headless := DisplayServer.get_name() == "headless"
	var version := Engine.get_version_info()
	return {
		"engine":str(version.string)+"-"+str(version.hash),
		"mode":"headless" if headless else "rendered",
		"renderer":"none" if headless else RenderingServer.get_current_rendering_method(),
		"driver":"none" if headless else RenderingServer.get_current_rendering_driver_name(),
		"size":"none" if headless else str(DisplayServer.window_get_size()),
		"vsync":-1 if headless else int(DisplayServer.window_get_vsync_mode()),
		"fps_cap":Engine.max_fps,"tick_hz":Engine.physics_ticks_per_second
	}

static func build(code: String, workload: Dictionary, captures: Array, outcome: String, checks: int, useful: String) -> Dictionary:
	var report := {"schema":SCHEMA,"code":code,"environment":environment(),"workload":workload,
		"outcome":outcome,"checks":checks,"useful":useful,"metrics":{},"errors":0,"evicted":0}
	for capture: Dictionary in captures:
		report.errors += capture.errors
		report.evicted += capture.evicted
		for key: String in capture.metrics:
			if report.metrics.has(key): report.errors += 1
			else: report.metrics[key] = capture.metrics[key]
	if outcome == "passed" and (checks <= 0 or report.metrics.is_empty() or report.errors or report.evicted):
		report.outcome = "incomplete"
	return report

static func summary(report: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("%s  %s  %s  %s  checks=%d  dropped=%d  errors=%d" % [
		report.schema,report.workload.scenario,report.environment.mode,report.outcome,report.checks,report.evicted,report.errors])
	lines.append("Elapsed wall time. Last retained observations per metric. Short tails may equal max.")
	for key: String in report.metrics:
		var row: Dictionary = report.metrics[key]
		lines.append("%s  n=%d/%d %s  mean=%.2f median=%.2f p95=%.2f p99=%.2f max=%.2f" % [
			key,row.n,row.seen,row.unit,row.mean,row.median,row.p95,row.p99,row.maximum])
	return "\n".join(lines)

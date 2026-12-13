extends RefCounted
## Read existing small, last-tick diagnostics once, without another owner query.
var samples := preload("res://scripts/performance/collector.gd").new()

func _init() -> void:
	samples.start("main","physics",["host","phase","sensing"])

func observe(started: int, shell: RefCounted) -> void:
	var elapsed := Time.get_ticks_usec() - started
	samples.elapsed_us("host","update",elapsed)
	var phases: Dictionary = shell.update_costs
	if samples.enabled("phase"):
		for key: String in phases:
			samples.elapsed_us("phase",key.trim_suffix("_usec"),phases[key])
	if samples.enabled("sensing") and phases.has("sensing_usec"):
		var counts: Dictionary = shell.core.sensing.relevance.diagnostics
		if counts.has("scheduled"): samples.count_work("sensing","scheduled",counts.scheduled)

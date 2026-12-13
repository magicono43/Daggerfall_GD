extends RefCounted
## Scope reads and copies independently of frame timings and ordinary startup.
class Samples:
	extends RefCounted
	var classic: RefCounted
	var reads := {}
	var files := {}
	func read_record(file: String, address: Dictionary) -> Dictionary:
		var started := Time.get_ticks_usec()
		var value: Dictionary = classic.read_record(file,address)
		var elapsed := Time.get_ticks_usec()-started
		reads[file+":"+str(address.record)] = elapsed
		files[file] = int(files.get(file,0))+1
		return value

func measure(c: RefCounted, audit: RefCounted) -> void:
	var registry: RefCounted = c.providers.definitions
	var resources: Dictionary = registry._candidate.resources
	var previous: Dictionary = resources["av.enemy-visuals:catalog"]
	var started := Time.get_ticks_usec()
	var copy := previous.duplicate(true)
	var copied := Time.get_ticks_usec()
	copy = {}
	var released := Time.get_ticks_usec()
	audit.observations.visual_copy = {"records":previous.records.size(),"copy_usec":copied-started,"release_usec":released-copied}
	var source := {"provider":"test.mod","version":"1","file":"input.json","token":"probe","root":"fixture"}
	var message: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/flying_visuals.json"))
	var base := {"av.enemy-visuals:catalog":previous}
	var before := preload("res://tests/launch_baseline_cases.gd").new().digest(base)
	message.entries[0].value.audio.move = 125
	var good: Dictionary = registry.apply_contribution(base,JSON.stringify(message).to_utf8_buffer(),source)
	audit.check("valid first row applied",true,good.ok and good.resources["av.enemy-visuals:catalog"].records["classic-3-male"].winner.provider == "test.mod")
	if not good.ok: return
	var detached: Dictionary = good.resources["av.enemy-visuals:catalog"]
	detached.records["classic-3-male"].value.audio.clear()
	detached.records[detached.records.keys()[0]].winner.clear()
	detached.contributors.clear()
	message.entries.append({"id":"not-in-catalog","value":{}})
	# Exercise private candidate staging directly. Public apply first deep-copies
	# its argument and would mask writes to the input of this transaction.
	registry._validation_monitor = preload("res://scripts/rule/formula_error_monitor.gd").new()
	var rejected: Dictionary = registry._apply_owned_contribution(base,JSON.stringify(message).to_utf8_buffer(),source)
	registry._validation_monitor = null
	audit.check("late row rejects entire patch",true,not rejected.ok and "not-in-catalog" in rejected.reason)
	audit.check("returned records and late failure isolated",before,preload("res://tests/launch_baseline_cases.gd").new().digest(base))
	var sample := Samples.new()
	sample.classic = c.providers.classic
	var adapter := preload("res://scripts/data/item_construction.gd").new()
	adapter.classic = sample
	var projection: Dictionary = registry.reference_projection(resources,adapter.declaration())
	audit.check("real appearances still decode",[],adapter.validate_references(projection))
	audit.check("distinct appearance tuples",adapter.visual_checks,sample.reads.size())
	var total := 0
	var io := 0
	var slowest := 0
	for elapsed: int in sample.reads.values():
		total += elapsed
		slowest = maxi(slowest,elapsed)
	# Separate warm open/read estimate. Keep production decoding and checks intact.
	for file: String in sample.files:
		var reader: RefCounted = sample.classic._active[file]
		started = Time.get_ticks_usec()
		for i in sample.files[file]:
			if not reader._load().ok:
				audit.check("warm read remains available",true,false)
				return
		io += Time.get_ticks_usec()-started
	audit.observations.art = {"tuples":sample.reads.size(),"archives":sample.files.size(),"total_usec":total,"max_usec":slowest,"warm_io_usec":io,"individual_usec":sample.reads}
	var original := -1
	for record: Dictionary in projection["item.construction:profiles"].records.values():
		if record.value.kind == "template":
			original = int(record.value.visual.record)
			record.value.visual.record = 999
			break
	var invalid := adapter.validate_references(projection)
	audit.check("malformed record still rejects",true,invalid.any(func(issue: Dictionary): return "Required classic appearance unavailable" in issue.reason))
	for record: Dictionary in projection["item.construction:profiles"].records.values():
		if record.value.kind == "template":
			record.value.visual.record = original
			for key in record.value.visual.archives: record.value.visual.archives[key] = 999
			break
	var errors := adapter.validate_references(projection)
	audit.check("absent appearance still rejects",true,errors.any(func(issue: Dictionary): return "Required classic appearance unavailable" in issue.reason))

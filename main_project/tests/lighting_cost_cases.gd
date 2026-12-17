extends RefCounted
## Isolated, synchronous AV operations with actual PH sources and one larger
## controlled input. No counters, history or timers in the live rig.
const Rig = preload("res://scripts/av/dungeon_lighting.gd")
const Lighting = preload("res://scripts/data/dungeon_lighting.gd")
const Stats = preload("res://scripts/performance/collector.gd")

# Force every emitter into a single bucket. This prices a full scan with
# identical sort and pool handling, including the same 27 dictionary probes.
class FullScan extends Rig:
	func _cell_at(_position: Vector3) -> Vector3i:
		return Vector3i.ZERO

static func _expanded(original: Dictionary) -> Dictionary:
	var input := original.duplicate(true)
	for index in range(1,5):
		for group in ["lights","fixtures"]:
			for row: Dictionary in original[group]:
				var copy := row.duplicate()
				copy.placement = str(index)+"/"+row.placement
				copy.id = str(index)+"/"+row.id
				copy.position += Vector3.RIGHT*(index*256.0)
				input[group].append(copy)
	return input

static func _activation(profile: Dictionary, input: Dictionary) -> Dictionary:
	var pairs := 0
	var eligible := 0
	var occurrences := {}
	for light: Dictionary in input.lights:
		if light.radius_metres > 0: occurrences[light.placement] = occurrences.get(light.placement,0)+1
	for flat: Dictionary in input.fixtures:
		if profile.fixtures.has(Lighting.flat_id(flat.archive,flat.record)):
			eligible += 1
			pairs += occurrences.get(flat.placement,0)
	var prepare := []
	var association := []
	var inventory := {}
	for index in 23:
		var rig := Rig.new()
		var start := Time.get_ticks_usec()
		rig.prepare(profile,input)
		var elapsed := Time.get_ticks_usec()-start
		inventory = rig.inventory
		rig.free()
		# Independent invocation of the same substep. Do not add the timers.
		var isolated := Rig.new()
		start = Time.get_ticks_usec()
		var sources := isolated._resolve_sources(profile,input)
		var resolved := Time.get_ticks_usec()-start
		isolated.free()
		if sources.size() != inventory.sources: return {}
		if index >= 3:
			prepare.append(elapsed)
			association.append(resolved)
	return {"inventory":inventory,"flat_count":input.fixtures.size(),"eligible_fixtures":eligible,"pairs":pairs,
		"prepare":Stats.stats(prepare,"us","elapsed"),"association":Stats.stats(association,"us","elapsed")}

# Count the candidate set outside the measured call, using the actual buckets.
static func _work(rig: Node3D, eye: Vector3) -> Array:
	var visited := 0
	var eligible := 0
	var cell: Vector3i = rig._cell_at(eye)
	for key: Vector3i in rig._cells:
		var offset := (key-cell).abs()
		if maxi(offset.x,maxi(offset.y,offset.z)) > 1: continue
		for source: Dictionary in rig._cells[key]:
			visited += 1
			eligible += int(eye.distance_squared_to(source.position) < rig._view_distance**2)
	return [visited,eligible]

static func _sweep(t: RefCounted, profile: Dictionary, input: Dictionary, path: Array, linear: bool) -> Dictionary:
	var rig := FullScan.new() if linear else Rig.new()
	rig.prepare(profile,input)
	var first: Vector3 = path.front()
	var first_start := Time.get_ticks_usec()
	rig.update_anchor(first)
	var first_us := Time.get_ticks_usec()-first_start
	var original := rig._active.duplicate()
	var started := Time.get_ticks_usec()
	for index in 1000: rig.update_anchor(first)
	var stationary := Time.get_ticks_usec()-started
	rig.update_anchor(first+Vector3.RIGHT*0.74)
	t.check("stationary and subthreshold retain slots",true,rig._active == original and rig._last_sample == first and not rig.is_processing())
	var moved := first+Vector3.RIGHT*0.76
	rig.update_anchor(moved)
	t.check("past threshold wakes selection",moved,rig._last_sample)
	var visits := []
	var eligible := []
	var active := []
	var above := 0
	var trace := []
	var admitted := 0
	var replaced := 0
	var timings := []
	var updates := []
	var valid := true
	# Untimed accounting, then identical replays from an empty pool.
	for pass_index in 12:
		rig.update_anchor(Vector3(-2000,0,0))
		var pass_start := Time.get_ticks_usec()
		for eye: Vector3 in path:
			if pass_index == 0:
				var counts := _work(rig,eye)
				visits.append(counts[0])
				eligible.append(counts[1])
				above += int(rig._light_limit > 0 and counts[1] > rig._light_limit)
				var old := rig._active.keys()
				rig.update_anchor(eye)
				var selected := rig._active.keys()
				selected.sort()
				active.append(selected.size())
				trace.append(selected)
				var incoming := 0
				for id: String in selected: incoming += int(not old.has(id))
				admitted += incoming
				replaced += mini(incoming,old.size()+incoming-selected.size())
				var expected: Array = t.References.expected_ids(rig,eye,rig._light_limit)
				valid = valid and rig._last_sample == eye and selected.size() == expected.size() and rig._active.has_all(expected)
			else:
				var call_start := Time.get_ticks_usec()
				rig.update_anchor(eye)
				if pass_index > 1: updates.append(Time.get_ticks_usec()-call_start)
		if pass_index > 1: timings.append(Time.get_ticks_usec()-pass_start)
	t.check("all path points resampled to eligible budget",true,valid)
	var report := {"sources":rig.inventory.sources,"cells":rig._cells.size(),"slots":rig._pool.size(),"first_us":first_us,
		"visits":Stats.stats(visits,"count","work"),"eligible":Stats.stats(eligible,"count","work"),
		"above_budget":above,"active":Stats.stats(active,"count","work"),"admitted":admitted,"replaced":replaced,"stationary_1000_us":stationary,
		"updates":Stats.stats(updates,"us","elapsed"),"sweep":Stats.stats(timings,"us","elapsed"),
		"selection_digest":JSON.stringify(trace).sha256_text()}
	rig.free()
	return report

static func run(t: RefCounted, ticket: Dictionary) -> void:
	var start := Time.get_ticks_usec()
	var input: Dictionary = t.shell.dungeon_assembly.dungeon_light_sources(ticket)
	t.observations.loc_us = Time.get_ticks_usec()-start
	var profile: Dictionary = t.host.controller.providers.definitions.query(Lighting.DOMAIN,Lighting.PATH,Lighting.STOCK).record.value
	var wide := profile.merged({"view_distance":64},true)
	t.check("valid wider profile","",Lighting.new().validate_record(Lighting.STOCK,wide))
	t.check("stock occurrence inputs",true,input.ok and input.lights.size() == 71 and input.fixtures.size() == 186)
	if not t.result().ok: return
	var radii := {}
	for light: Dictionary in input.lights:
		var metres: float = light.radius_metres*3.0
		radii[metres] = radii.get(metres,0)+1
	t.observations.dfu_radii_metres = radii
	var expanded := _expanded(input)
	var probe := Rig.new()
	var path := []
	for emitter: Dictionary in probe._resolve_sources(profile,input): path.append(emitter.position)
	probe.free()
	t.check("same 78 stock source positions",78,path.size())
	if not t.result().ok: return
	var horizontal := []
	for eye: Vector3 in path:
		var count := 0
		for point: Vector3 in path:
			count += int(Vector2(eye.x-point.x,eye.z-point.z).length_squared() < profile.view_distance**2)
		horizontal.append(count)
	t.observations.horizontal = Stats.stats(horizontal,"count","work")
	var blocks := {}
	t.observations.costs = blocks
	for label: String in ["stock","wide","distant","capped","large_cap"]:
		var sources: Dictionary = expanded if label == "distant" else input
		var tuning: Dictionary = wide if label == "wide" else profile
		if label == "capped": tuning = profile.merged({"light_limit":24},true)
		if label == "large_cap": tuning = profile.merged({"light_limit":48,"shadow_limit":2},true)
		var activation := _activation(tuning,sources)
		t.check("fixture association "+label,true,activation.get("eligible_fixtures") == (500 if label == "distant" else 100))
		if not t.result().ok: return
		var grid := _sweep(t,tuning,sources,path,false)
		var scan := _sweep(t,tuning,sources,path,true)
		blocks[label] = {"activation":activation,"grid":grid,"scan":scan}
		t.check("identical full-scan selection "+label,grid.selection_digest,scan.selection_digest)
		t.check("full scan visits entire layout "+label,scan.sources*path.size(),int(scan.visits.total))
		if not t.result().ok: return
	t.check("wide stresses eligibility",true,blocks.wide.grid.eligible.total > blocks.stock.grid.eligible.total)
	t.check("3D excludes vertically distant sources",true,t.observations.horizontal.total > blocks.stock.grid.eligible.total)
	t.check("all eligible lights active without a cap",true,blocks.stock.grid.active == blocks.stock.grid.eligible and blocks.stock.grid.slots == 60)
	t.check("remote placements preserve local work and slots",true,blocks.stock.grid.visits == blocks.distant.grid.visits and blocks.stock.grid.selection_digest == blocks.distant.grid.selection_digest and blocks.distant.grid.slots == blocks.stock.grid.slots)
	t.check("explicit cap limits nodes under identical pressure",true,blocks.capped.grid.eligible == blocks.stock.grid.eligible and blocks.capped.grid.slots == 24 and blocks.capped.grid.above_budget == 63)
	t.check("larger cap can both overflow and fit",true,blocks.large_cap.grid.slots == 48 and blocks.large_cap.grid.above_budget > 0 and blocks.large_cap.grid.above_budget < path.size())

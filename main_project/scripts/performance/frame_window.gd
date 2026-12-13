extends RefCounted
## One completed post-draw interval per row. Rows become immutable on insertion.
## Windows hold references to at most 4 preceding, the target and 4 following rows.
const RECENT := 120
const SIDE := 4
const MARKERS := 8
const SLOW := 4
var recent := []
var markers := []
var slow := []
var serial := 0
var marker_count := 0
var segment := 0
var previous := -1
var pending := {}
var _scope := ""
var _head := 0

func reset() -> void:
	recent.clear()
	markers.clear()
	slow.clear()
	serial = 0
	marker_count = 0
	segment = 0
	previous = -1
	pending = {}
	_scope = ""
	_head = 0

func _fresh() -> Dictionary:
	return {"ticks":0,"host_us":0,"phases":{},"scheduled":0,"selections":0}

func tick(scope: String, elapsed: int, phases: Dictionary, scheduled: int) -> void:
	if pending.is_empty(): pending = _fresh()
	if _scope != scope:
		_scope = scope
		segment += 1
		pending.transition = true
	pending.ticks += 1
	pending.host_us += elapsed
	if scheduled >= 0:
		pending.scheduled += scheduled
		pending.selections += 1
	for name: String in phases:
		# Only the shell's fixed numeric phase diagnostics. Never accept owner text.
		if name in ["calendar_usec","sensing_usec","enemy_spells_usec","enemy_combat_usec",
			"player_combat_usec","arrows_usec","magic_usec","movement_usec",
			"presentation_usec","player_motion_usec","automap_usec"]:
			pending.phases[name] = pending.phases.get(name,0) + int(phases[name])

func _tail(count: int) -> Array:
	var rows := []
	for offset in range(mini(count,recent.size()),0,-1):
		rows.append(recent[(_head+recent.size()-offset)%recent.size()])
	return rows

func _window(now: int) -> Dictionary:
	# Include the last completed frame as well as the in-flight one. A marker
	# just after a stall must retain the stall even if no tick follows it.
	return {"time_us":now,"frame":serial,"rows":_tail(SIDE+1),"after":0}

func mark(now: int) -> void:
	marker_count += 1
	if markers.size() == MARKERS: markers.pop_front()
	markers.append(_window(now))

func draw(now: int) -> int:
	if previous < 0:
		previous = now
		pending = {}
		return -1
	var elapsed := now-previous
	previous = now
	serial += 1
	var row := _fresh() if pending.is_empty() else pending
	pending = {}
	row.frame = serial
	row.segment = segment
	row.end_us = now
	row.interval_us = elapsed
	if recent.size() < RECENT: recent.append(row)
	else: recent[_head] = row
	_head = (_head+1)%RECENT
	for list: Array in [markers,slow]:
		for window: Dictionary in list:
			if window.after == SIDE: continue
			window.rows.append(row)
			window.after += 1
	if slow.size() < SLOW or elapsed > slow.back().interval_us:
		var spike := _window(now)
		spike.interval_us = elapsed
		if slow.size() == SLOW: slow.pop_back()
		slow.append(spike)
		slow.sort_custom(func(a,b): return a.interval_us > b.interval_us)
	return elapsed

func finish() -> Dictionary:
	var incomplete := 0
	for list: Array in [markers,slow]:
		for window: Dictionary in list:
			window.complete = window.rows.size() == SIDE*2+1 and window.after == SIDE
			if not window.complete: incomplete += 1
	var result := {"frames":serial,"marker_count":marker_count,"discarded_markers":marker_count-markers.size(),
		"incomplete_windows":incomplete,"markers":markers,"slow":slow,"recent":_tail(RECENT),
		"segments":segment,"unfinished_ticks":pending.get("ticks",0)}
	markers = []
	slow = []
	reset()
	return result

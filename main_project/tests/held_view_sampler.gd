extends RefCounted
## Test-only. A single owner borrows a newly prepared, normally unmeasured
## viewport for one block. The caller controls the scene and holds the pose.
const Stats = preload("res://scripts/performance/collector.gd")
const WARM := 16
const SAMPLES := 48
var _stamps := {}
var _listening := false
var _delay := -1

func _timestamp(serial: int) -> void:
	# The device is render-thread only. Its completed frame trails the draw.
	var device := RenderingServer.get_rendering_device()
	var frame := device.get_captured_timestamps_frame() if device != null else -1
	var delay := device.get_frame_delay() if device != null else -1
	_accept.call_deferred(serial,frame,delay)

func _accept(serial: int, frame: int, delay: int) -> void:
	if _listening:
		_delay = delay
		_stamps[serial] = frame

static func _reason(values: Array, stamps: Array, expected: int) -> String:
	if values.size() != expected or stamps.size() != expected: return "incomplete samples"
	var changed := false
	for index in expected:
		if stamps[index] < 0: return "render device or completed frame unavailable"
		if index and stamps[index] <= stamps[index-1]: return "stale completed frame"
		if index and stamps[index] != stamps[index-1]+1: return "incomplete frame sequence"
		if not is_finite(values[index]) or values[index] <= 0: return "viewport timing unavailable"
		if values[index] != values[0]: changed = true
	return "" if changed else "unchanged timing across block"

static func smoke(t: RefCounted) -> void:
	t.check("fresh results","",_reason([1.0,1.1],[9,10],2))
	t.check("missing device","render device or completed frame unavailable",_reason([1.0,1.1],[-1,-1],2))
	t.check("no zero timing","viewport timing unavailable",_reason([0.0,1.1],[9,10],2))
	t.check("stale stamp","stale completed frame",_reason([1.0,1.1],[9,9],2))
	t.check("frame gap","incomplete frame sequence",_reason([1.0,1.1],[9,11],2))
	t.check("incomplete block","incomplete samples",_reason([1.0],[9],2))
	t.check("stale timings","unchanged timing across block",_reason([1.0,1.0],[9,10],2))
	t.check("wrapped GPU timer","viewport timing exceeds entire block",_metric([1.0,1.84467e13],[9,10],40,2).get("unavailable"))
	var skipped: Dictionary = await measure(null)
	t.check("unavailable viewport never reports a timing",true,not skipped.ok and not skipped.has("gpu"))

static func _metric(values: Array, stamps: Array, elapsed_ms: float, expected := SAMPLES) -> Dictionary:
	var reason := _reason(values,stamps,expected)
	if not reason.is_empty(): return {"unavailable":reason}
	if values.max() > elapsed_ms: return {"unavailable":"viewport timing exceeds entire block"}
	return Stats.stats(values,"ms","gauge")

static func measure(view: SubViewport, enabled := true) -> Dictionary:
	return await new()._block(view,enabled)

func _block(view: SubViewport, enabled: bool) -> Dictionary:
	if not is_instance_valid(view) or DisplayServer.get_name() == "headless" or view.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		return {"ok":false,"reason":"active rendered viewport required"}
	var rid := view.get_viewport_rid()
	var draws := []
	var stamps := []
	var intervals := []
	var cpu := []
	var gpu := []
	var shadows := []
	var geometry := []
	var reads := []
	var initial_shadows := []
	var previous := 0
	var failure := ""
	# One sampler per block. Ignore late deferred replies after teardown.
	_listening = enabled
	var start := Time.get_ticks_usec()
	if enabled: RenderingServer.viewport_set_measure_render_time(rid,true)
	for serial in WARM+SAMPLES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if not is_instance_valid(view) or view.get_viewport_rid() != rid or view.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			failure = "world target retired or disabled"
			break
		if enabled:
			var shadow := RenderingServer.viewport_get_render_info(rid,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
			if serial < WARM:
				initial_shadows.append(shadow)
			else:
				shadows.append(shadow)
				geometry.append(RenderingServer.viewport_get_render_info(rid,RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
				RenderingServer.call_on_render_thread(_timestamp.bind(serial))
		if serial >= WARM:
			intervals.append(now-previous)
			draws.append(Engine.get_frames_drawn())
			reads.append(Time.get_ticks_usec()-now)
		previous = now
	if enabled:
		if is_instance_valid(view): RenderingServer.viewport_set_measure_render_time(rid,false)
		for attempt in 4:
			if _stamps.size() == SAMPLES or not failure.is_empty(): break
			await RenderingServer.frame_post_draw
		for serial in range(WARM,WARM+SAMPLES):
			if _stamps.has(serial): stamps.append(_stamps[serial])
		_listening = false
		_stamps.clear()
	if not failure.is_empty(): return {"ok":false,"reason":failure}
	var result := {"ok":true,"warmup":WARM,"draws":draws,
		"interval":Stats.stats(intervals,"us","elapsed"),"observer":Stats.stats(reads,"us","elapsed")}
	for index in draws.size():
		if draws[index] != draws.front()+index:
			result.ok = false
			result.reason = "stale or incomplete post-draw sequence"
	if not enabled: return result
	result.completed_frames = stamps
	result.device_delay_frames = _delay
	var elapsed_ms := (Time.get_ticks_usec()-start)/1000.0
	result.gpu = _metric(gpu,stamps,elapsed_ms)
	if _delay >= WARM: result.gpu = {"unavailable":"device delay exceeds warmup"}
	result.cpu = _metric(cpu,draws,elapsed_ms)
	result.warmup_shadow_calls = initial_shadows
	result.shadow_calls = Stats.stats(shadows,"count","work")
	result.visible_calls = Stats.stats(geometry,"count","work")
	result.ok = result.ok and not result.gpu.has("unavailable") and not result.cpu.has("unavailable") and geometry.min() > 0
	return result

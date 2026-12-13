extends "res://scripts/performance/physics_probe.gd"
## Opt-in development observer. No reference from a session, owner or SAVE.
const Report = preload("res://scripts/performance/report.gd")
var draws := preload("res://scripts/performance/collector.gd").new()
var window := preload("res://scripts/performance/frame_window.gd").new()
var badge: Label
var _peak := 0

func attach(host: Control) -> void:
	draws.start("main","draw",["frame"])
	RenderingServer.frame_post_draw.connect(_draw)
	badge = Label.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.focus_mode = Control.FOCUS_NONE
	badge.z_index = 101
	badge.position = Vector2(12,8)
	badge.add_theme_font_size_override("font_size",15)
	badge.add_theme_color_override("font_outline_color",Color.BLACK)
	badge.add_theme_constant_override("outline_size",4)
	badge.text = "Profiling  •  In play, F6 marks and F5 finishes (unbound keys only)"
	host.add_child(badge)

func _draw() -> void:
	var interval := window.draw(Time.get_ticks_usec())
	if interval >= 0: draws.elapsed_us("frame","interval",interval)

func observe(started: int, shell: RefCounted) -> void:
	var elapsed := Time.get_ticks_usec()-started
	super.observe(started,shell)
	var counts: Dictionary = shell.core.sensing.relevance.diagnostics
	_peak = maxi(_peak,counts.get("residents",0))
	var scheduled: int = counts.get("scheduled",-1) if shell.update_costs.has("sensing_usec") else -1
	window.tick(shell.core.gates.session,elapsed,shell.update_costs,scheduled)

static func command(event: InputEvent, bindings: RefCounted) -> String:
	if not event is InputEventKey or not event.pressed or event.echo: return ""
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed: return ""
	if event.physical_keycode not in [KEY_F5,KEY_F6] or bindings.uses_key(event.physical_keycode): return ""
	return "mark" if event.physical_keycode == KEY_F6 else "stop"

func handle(event: InputEvent, host: Control) -> bool:
	var shell: RefCounted = host.session_shell
	if not event is InputEventKey or not shell.core.gates.gameplay_input() or not shell.windows.top().is_empty(): return false
	if host.get_viewport().gui_get_focus_owner() != null or is_instance_valid(host.preference_view) or is_instance_valid(host.authoring_view): return false
	match command(event,shell.action_input.bindings):
		"mark":
			window.mark(Time.get_ticks_usec())
			badge.text = "Marked %d  •  F6 mark   F5 finish" % window.marker_count
		"stop": host.finish_play_capture("stopped")
		_: return false
	return true

static func publish(storage: RefCounted, report: Dictionary) -> String:
	if storage.context.is_empty(): return ""
	var adapter: RefCounted = storage.adapter
	var folder: String = storage.context.logs.path_join("profiles")
	if not adapter.directory(folder).ok: return ""
	# One process owns the checked root. Use OS randomness, never gameplay RNG.
	var name := "play-"+Crypto.new().generate_random_bytes(16).hex_encode()+".json"
	var path := folder.path_join(name)
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".staged"): return ""
	var bytes := JSON.stringify(report,"\t").to_utf8_buffer()
	return name if adapter.publish_bytes(path,bytes,"profile").ok else ""

func finish(controller: RefCounted, reason: String) -> void:
	if RenderingServer.frame_post_draw.is_connected(_draw): RenderingServer.frame_post_draw.disconnect(_draw)
	var rows := window.finish()
	var workload := {"scenario":"play","fixture":"free-v1","input":"interactive","seed":"unrecorded",
		"data":"unverified interactive content","mods":JSON.stringify(controller.published.get("mods",[])).sha256_text(),
		"population":_peak,"cache":"uncontrolled","pacing":"project","capture":"physics and post-draw",
		"warmup":0,"operations":rows.frames}
	var report := Report.build(FileAccess.get_sha256("res://scripts/startup/startup_shell.gd"),workload,
		[samples.stop(),draws.stop()],"observed",0,reason)
	report.windows = rows
	report.summary = Report.summary(report)
	report.scope = "Host phases can overlap. Draw intervals include waits and unattributed work. No GPU, native or CPU attribution."
	var file := publish(controller.storage,report)
	var message := "Could not write local profile" if file.is_empty() else "Profile saved in logs/profiles/"+file
	if is_instance_valid(badge): badge.text = message
	print(message)

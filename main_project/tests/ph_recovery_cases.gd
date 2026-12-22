extends "res://tests/ph_corner_cases.gd"
## Ordinary PH shell and custody. Control only the extra consequence, its
## acknowledgement and the final delivery release, as in custody_delivery_cases.
const Delivery = preload("res://tests/custody_delivery_cases.gd")
class FailedPlan extends RefCounted:
	func capture_ready() -> bool: return true
	func next_due(_packet: Dictionary) -> Dictionary: return {"kind":"unavailable"}

class Participant extends Delivery.Followup:
	var world: RefCounted
	func interaction_revision() -> int: return world.interaction_revision()
	func interaction_access(request: Dictionary) -> Dictionary:
		var facts: Dictionary = world.interaction_access(request)
		if facts.ok: facts.required = ["QUEST"]
		return facts

func before_population_prepare(fixture: Dictionary) -> bool:
	core.items.collections = Delivery.Collections.new(core.items)
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/first_person.json")).entries[0].value
	policy.profiles.blade.required = true
	write(host.controller.mods.root.path_join("Overrides/required.json"),JSON.stringify({"domain":"av.first-person","path":"profiles","operation":"replace","entries":[{"id":"stock","value":policy}]}))
	return super.before_population_prepare(fixture)

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if not before_population_prepare(fixture): return finish_population()
	host.controller.select_folder(fixture.classic_source)
	check("production composition publishes",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: return finish_population()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	host.set_physics_process(false)
	if not start_scenario(population_route(),population_outfit): return finish_population()
	await wait_entry(); await frames(3)
	check("ordinary PH entry readiness",true,core.snapshot().ready)
	if not core.snapshot().ready: return finish_population()
	await tick(8); await paint()
	var scope: String = core.gates.session
	await stock_routes(scope)
	await safe_failure()
	await population_gameplay()
	if shell.windows.top().get("window") == "pause": await escape()
	await art_failure()
	await ground_failure()
	await calendar_failure()
	shell.combat_feedback.ensure_scope(core.snapshot().session)
	shell.combat_feedback.resource_failure("fixture",{"required":true},{"kind":"controlled-cue"})
	await paint()
	observations.cue = [core.gates.simulation(),core.gates.gameplay_input(),shell.native_gameplay_view(),host.panel.is_visible_in_tree(),button("Return to Title") != null]
	check("cue failure exposes safe exit",[false,false,false,true,true],observations.cue)
	if button("Return to Title") != null:
		check("safe exit focused",true,button("Return to Title").has_focus())
		select_control("Return to Title"); confirm_discard(); await wait_entry(); await paint()
		check("retired cue and window",[0,true,""],[shell.combat_feedback._required_hold,shell.windows.top().is_empty(),core.gates.session])
		check("late notice rejected","stale",shell.gameplay_hud.notify(scope,{"key":"session.quick_blocked","context":"late","text":"late"}))
		check("retired notices gone",true,shell.gameplay_hud.notices.announcement.is_empty() and shell.gameplay_hud.notices.current.is_empty())
	return finish_population()

func paint(count := 3) -> void:
	for i in count: await host.get_tree().process_frame

func escape() -> void:
	key(KEY_ESCAPE,true); await paint(); key(KEY_ESCAPE,false); await paint()

func pad(code: int) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.device = 1; event.button_index = code; event.pressed = down
		host.get_viewport().push_input(event)
		await paint()

func live_view(tag: String) -> void:
	check(tag+" live window, gates, pointer and focus",[true,true,true,true,false,true,Input.MOUSE_MODE_CAPTURED],[shell.windows.top().is_empty(),core.gates.simulation(),core.gates.gameplay_input(),shell.native_gameplay_view(),host.panel.is_visible_in_tree(),host.get_viewport().gui_get_focus_owner() == null,shell.view.requested_mouse_mode])
	if DisplayServer.get_name() != "headless": check(tag+" actual capture",Input.MOUSE_MODE_CAPTURED,Input.mouse_mode)

func announcement(tag: String, expected: String) -> void:
	var hud: Control = shell.gameplay_hud
	var node: Label = hud.canvas._announcement
	check(tag+" stock route",expected,hud.notices.announcement.get("key"))
	check(tag+" readable announcement",true,node.is_visible_in_tree() and not node.text.is_empty() and node.text == hud.notices.announcement.get("text") and node.get_line_count() <= node.max_lines_visible)
	observations[tag] = [node.text,node.get_line_count(),node.max_lines_visible]
	if DisplayServer.get_name() != "headless": await capture(host,tag)

func stock_routes(scope: String) -> void:
	var hud: Control = shell.gameplay_hud
	for route in ["session.unavailable","session.quick_blocked","session.input_cancelled",
		"interaction.handoff_pending","interaction.blocked","interaction.mode_unavailable",
		"interaction.provider_unavailable","interaction.mechanism.busy","mechanism.status",
		"combat.blocked","combat.ineffective","combat.visual_pending","interaction.remains_ready"]:
		# Expire the preceding sample so each channel must actually draw.
		hud.notices.advance(Time.get_ticks_msec()/1000.0+60.0)
		var outcome: String = hud.notify(scope,{"key":route,"context":"route","text":"Sample"})
		await paint(2)
		var label: Label = hud.canvas._announcement if outcome == "announcement" else hud.canvas._routine
		check("stock draws "+route,true,outcome in ["announcement","displayed"] and label.is_visible_in_tree() and label.text == "Sample")
	hud.notices.advance(Time.get_ticks_msec()/1000.0+60.0)
	await paint()

func safe_failure() -> void:
	var hud: Control = shell.gameplay_hud
	var count: int = host.render_generation
	key(KEY_F11,true); await tick(); key(KEY_F11,false); await paint()
	observations.quick = [shell.windows.top().get("window",""),core.gates.simulation(),host.render_generation-count]
	check("missing quickload leaves controls live without rebuilding",["",true,0],observations.quick)
	live_view("missing quickload")
	await announcement("quickload","session.quick_blocked")
	var submissions: int = hud.submitted
	for i in 3:
		key(KEY_F11,true); await tick(2); key(KEY_F11,false); await tick()
	check("one announcement, no hidden stack or held repeat",[3,0,0],[hud.submitted-submissions,hud.notices.queued.size(),host.render_generation-count])
	var start: Vector3 = shell.placement.snapshot().position
	key(KEY_W,true); await tick(4); key(KEY_W,false); await tick()
	check("actual movement after refusal",true,shell.placement.snapshot().position.distance_to(start) > 0.01)
	key(KEY_Q,true); await tick(); key(KEY_Q,false); await paint()
	check("real failed recast uses existing HUD","magic.blocked",hud.notices.announcement.get("key"))
	live_view("no last spell")
	await pad(JOY_BUTTON_START)
	check("controller Start opens real Pause","pause",shell.windows.top().get("window"))
	var before: Dictionary = shell.windows.top()
	var focused: Control = host.get_viewport().gui_get_focus_owner()
	shell.required_save_feedback({"kind":"busy"})
	await paint()
	check("feedback cannot displace pause or its focus",[before.id,true,false],[shell.windows.top().get("id"),host.get_viewport().gui_get_focus_owner() == focused,core.gates.simulation()])
	await pad(JOY_BUTTON_B)
	live_view("controller Back")

func art_failure() -> void:
	var art: Control = shell.first_person_visuals
	var hud: Control = shell.gameplay_hud
	check("visible required profile before failure",true,art.diagnostic.get("ok",false) and art._profile.profiles.blade.required)
	if not art.diagnostic.get("ok",false): return
	art.faults.art_unavailable = true
	await paint(5)
	var held: Dictionary = shell.windows.top()
	check("required art suspends input simulation and SAVE",["gameplay-recovery",false,false,true,true],[held.get("window"),core.gates.simulation(),core.gates.gameplay_input(),core.gates.blocked("save"),host.panel.is_visible_in_tree()])
	check("Retry focused with cursor",true,button("Retry") != null and button("Retry").has_focus() and shell.view.requested_mouse_mode == Input.MOUSE_MODE_VISIBLE)
	if button("Retry") == null: return
	if DisplayServer.get_name() != "headless":
		check("actual released pointer",Input.MOUSE_MODE_VISIBLE,Input.mouse_mode)
		await capture(host,"recovery")
	var count: int = host.render_generation
	var token: int = art._required_hold
	var sent: int = hud.submitted
	var packet: Dictionary = core._calendar_current.duplicate(true)
	await tick(6); await paint()
	check("held idle does not rebuild or resubmit",[0,0,packet],[host.render_generation-count,hud.submitted-sent,core._calendar_current])
	await escape()
	check("Escape cannot dismiss required owner",held.id,shell.windows.top().get("id"))
	await pad(JOY_BUTTON_A)
	check("failed Confirm retry retains token and focus",[held.id,true,token,false,true],[shell.windows.top().get("id"),shell.windows.top().get("data",{}).get("failed",false),art._required_hold,core.gates.simulation(),button("Retry") != null and button("Retry").has_focus()])
	shell.focus_changed(false); await paint()
	art.faults.clear()
	select_control("Retry"); await paint()
	check("unfocused input cannot bypass either hold",[token,false,false],[art._required_hold,core.gates.simulation(),core.gates.gameplay_input()])
	shell.focus_changed(true); await paint()
	var delivered: int = shell.action_input.delivered_edges
	key(KEY_ENTER,true); await paint(); key(KEY_ENTER,false); await paint()
	check("keyboard Retry only finishes presentation",[0,true,delivered],[art._required_hold,art.diagnostic.get("ok",false),shell.action_input.delivered_edges])
	live_view("repaired art")
	await tick()
	check("resumed new time without catchup",int(packet.interval)+1,core._calendar_current.interval)

func ground_failure() -> void:
	var ground: RefCounted = shell.ground
	check("ground starts settled",true,ground.retry_activity().ok)
	await tick(1,0.01)
	check("one performed interval",false,ground._pending.is_empty())
	if ground._pending.is_empty(): return
	var pose: Vector3 = shell.placement.snapshot().position
	var proof: Dictionary = ground._pending.duplicate(true)
	var owner: RefCounted = ground.time_owner
	ground.time_owner = RefCounted.new() # Wrong participant cannot attest the performed interval.
	check("wrong participant refuses settlement",false,ground.retry_activity().ok)
	await paint()
	check("ground hold exposes Retry",["activity",false,true],[shell.windows.top().get("data",{}).get("reason"),core.gates.simulation(),core.gates.blocked("save")])
	if button("Retry") != null:
		select_control("Retry"); await paint()
		check("same ground proof after failed retry",[proof,pose],[ground._pending,shell.placement.snapshot().position])
	ground.time_owner = owner
	if not select_control("Retry"): return
	await paint()
	check("only performed work retired",[true,pose],[ground._pending.is_empty(),shell.placement.snapshot().position])
	live_view("ground settled")

func calendar_failure() -> void:
	var clock: RefCounted = core.calendar
	var original: RefCounted = core.timed_effects.calendar_facade
	core.timed_effects.calendar_facade = FailedPlan.new()
	var start: int = clock._timestamp
	await tick(); await paint()
	check("failed plan suspends one ordinary frame",["calendar",true,false,true,start],[shell.windows.top().get("data",{}).get("reason"),clock.pending(),core.gates.simulation(),core.gates.blocked("save"),clock._timestamp])
	if not clock.pending() or button("Retry") == null:
		core.timed_effects.calendar_facade = original
		return
	var packet: Dictionary = core._calendar_current.duplicate(true)
	var target: int = clock.scheduler.operation.target
	select_control("Retry"); await paint()
	check("failed plan retry keeps time and request",[start,packet,true],[clock._timestamp,core._calendar_current,button("Retry") != null])
	core.timed_effects.calendar_facade = original
	if not select_control("Retry"): return
	await paint()
	check("time commits only the retained endpoint",[target,packet.interval,false],[clock._timestamp,core._calendar_current.interval,clock.pending()])
	live_view("calendar settled")

func take_once(scope: String, actor: String) -> void:
	var entries: Array = corpse_contents(actor).entries
	check("one possession for lost acknowledgement",1,entries.size())
	if entries.size() != 1: return
	var provider := Participant.new()
	provider.world = core.world
	var move: RefCounted = core.interactions
	move._provider = weakref(provider)
	if not await open_remains(actor): return
	var ui: RefCounted = shell.inventory_view
	var inventory: Dictionary = ui.context.inventory
	var moved: Dictionary = ui.activate(ui._capture(entries[0],ui.context.remote))
	check("real transfer committed before lost acknowledgement",[true,"required_followup_pending",1],[moved.get("committed"),moved.get("kind"),provider.applications])
	if not moved.get("committed",false): return
	await paint()
	observations.modal_feedback = not ui.feedback.is_empty()
	await escape()
	var live := [shell.windows.top().is_empty(),core.gates.simulation(),core.gates.gameplay_input(),shell.native_gameplay_view(),host.panel.is_visible_in_tree(),shell.view.requested_mouse_mode]
	observations.after_close = live
	check("no spurious modal feedback",false,observations.modal_feedback)
	check("handoff does not cover live play",[true,true,true,true,false,Input.MOUSE_MODE_CAPTURED],live)
	check("pending work survives closure",[true,1,1],[move._lease.is_empty(),move.pending_followups().size(),core.items.collections._receipts.size()])
	if not move._lease.is_empty(): return
	live_view("committed handoff")
	await announcement("handoff","interaction.handoff_pending")
	var renders: int = host.render_generation
	var submitted: int = shell.gameplay_hud.submitted
	await tick(6); await frames(3)
	observations.idle = [host.render_generation-renders,shell.gameplay_hud.submitted-submitted]
	check("six idle ticks do not submit or rebuild",[0,0],observations.idle)
	await host.get_tree().create_timer(1.65).timeout
	await paint()
	check("automatic expiry does not acknowledge handoff",[false,1,1],[shell.gameplay_hud.canvas._announcement.visible,move.pending_followups().size(),provider.applications])
	var routes: Dictionary = shell.gameplay_hud.profile.notices.routes
	var prior: String = routes["interaction.handoff_pending"]
	routes["interaction.handoff_pending"] = "off"
	move.handoff_pending.emit(scope)
	await paint()
	check("filtered notice cannot finish custody",[false,1,1],[shell.gameplay_hud.canvas._announcement.visible,move.pending_followups().size(),provider.applications])
	routes["interaction.handoff_pending"] = prior
	var message: String = shell.message
	await shell.quicksave(); await paint()
	check("shortcut does not leave a second notice on Pause",message,shell.message)
	check("save refusal is transient while handoff is owed","session.quick_blocked",shell.gameplay_hud.notices.announcement.get("key"))
	live_view("handoff save refusal")
	key(KEY_3,true); await tick(); key(KEY_3,false); await tick()
	aim_remains(actor); activate_edge(true); activate_edge(false)
	check("real Info still works","body",move.last_result.get("notice_key"))
	key(KEY_2,true); await tick(); key(KEY_2,false); await tick()
	await escape()
	check("real Pause owns Retry",true,shell.windows.top().get("window") == "pause" and button("Retry item handoff") != null)
	if shell.windows.top().get("window") != "pause" or button("Retry item handoff") == null: return
	if DisplayServer.get_name() != "headless": await capture(host,"handoff-pause")
	await escape(); live_view("Resume with outstanding work"); await escape()
	select_control("Retry item handoff"); await paint()
	check("lost acknowledgement repeated once",[1,1],[provider.applications,move.pending_followups().size()])
	provider.lose = false
	core.items.collections.fail_release = true
	select_control("Retry item handoff"); await paint()
	check("failed release still reachable",[1,1,true],[provider.applications,move.pending_followups().size(),button("Retry item handoff") != null])
	core.items.collections.fail_release = false
	move._provider = weakref(core.world)
	check("SAVE refuses unfinished release",false,move.persistence.capture_records(core.provider,scope).ok)
	select_control("Retry item handoff"); await paint()
	check("handoff gone and SAVE eligible",[true,true,true,true],[move.pending_followups().is_empty(),core.items.collections._receipts.is_empty(),button("Retry item handoff") == null,move.persistence.capture_records(core.provider,scope).ok])
	check("one committed result, no duplicate",[1,0,1],[provider.applications,corpse_contents(actor).entries.size(),core.items.collections._records(inventory).filter(func(e: Dictionary): return e.id == entries[0].id).size()])
	await escape()

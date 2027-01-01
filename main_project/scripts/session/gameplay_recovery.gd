extends RefCounted
## UI for a live session. Owners retain their actual work and simulation
## holds. Only a failed owner with an explicit recovery path gets a window.
const WINDOW := "gameplay-recovery"
const Text = preload("res://scripts/save/presentation.gd")
var _shell: WeakRef
var shell: RefCounted:
	get: return _shell.get_ref()
var _handoff_scope := ""
var _collapse_failure := ""

func _init(owner: RefCounted) -> void:
	_shell = weakref(owner)
	owner.core.retiring.connect(_retire)
	owner.core.interactions.handoff_pending.connect(_handoff)

func _retire(scope: String) -> void:
	if _handoff_scope == scope: _handoff_scope = ""
	if _collapse_failure == scope: _collapse_failure = ""

func label(key: String, fallback: String, values: Dictionary = {}) -> String:
	var providers: RefCounted = shell.host.controller.providers
	var presentation: RefCounted = providers.get("presentation")
	return Text.text(providers.get("definitions"),presentation.locale if presentation != null else "en","play."+key,fallback,values,"recovery")

## AV already confirmed visibility. The actor key separates adjacent kills
## in the HUD queue, and only the authored public name enters the text.
func enemy_death(actor: String) -> void:
	var scope: String = shell.core.gates.session
	var subject: Dictionary = shell.core.enemies.interaction_subject(scope,actor,true)
	var public_name: String = subject.get("name","")
	var text := label("enemy_unknown","An enemy just died.") if public_name.is_empty() else label("enemy_death","{name:string:plain} just died.",{"name":public_name})
	notify(scope,"interaction.remains_ready",actor,text)

func notify(scope: String, key: String, context: String, text: String) -> void:
	if scope.is_empty() or scope != shell.core.snapshot().session or not shell.core.snapshot().ready: return
	shell.gameplay_hud.notify(scope,{"key":key,"context":context,"text":text})

func _handoff(scope: String) -> void:
	if scope != shell.core.snapshot().session: return
	# The inventory hides the HUD. Deliver one reminder after ownership
	# returns to play, even for several transfers during one opening.
	_handoff_scope = scope
	if shell.windows.top().is_empty(): _show_handoff()

func _show_handoff() -> void:
	var scope := _handoff_scope
	_handoff_scope = ""
	if shell.core.interactions.has_pending_followups():
		notify(scope,"interaction.handoff_pending","handoff",label("handoff","Items moved. Retry the handoff in Pause before saving."))

func enemy_art(scope: String, actor: String, result: Dictionary) -> void:
	if scope.is_empty() or scope != shell.core.snapshot().session: return
	shell.core.diagnostic.emit("Enemy visual unavailable for %s: %s" % [actor,result.get("kind",result.get("reason","unavailable"))])
	if shell.windows.top().is_empty():
		notify(scope,"combat.visual_pending",actor,label("enemy_art","Enemy art unavailable. Retry in Pause."))
	elif shell.windows.top().get("window") == "pause": shell.schedule_render()

func render_pause(top: Dictionary) -> void:
	var host: Control = shell.host
	var drinks: RefCounted = shell.core.health_effects.potions
	if drinks.remote_pending(top.scope):
		host.button(label("retry_drink","Finish drinking"),func():
			if not _current(top): return
			var result: Dictionary = drinks.resume_remote(shell.core,top.scope)
			if result.ok: shell._finish_item_use({"session":top.scope,"request":top.id},result,false)
			shell.schedule_render())
	if shell.core.interactions.has_pending_followups():
		host.label(label("handoff_pause","Items moved. Finish the handoff before saving."))
		host.button(label("retry_handoff","Retry item handoff"),func():
			if not _current(top): return
			var result: Dictionary = shell.core.interactions.retry_followups()
			if not _current(top): return
			shell.windows.update_data(top.id,{"feedback":label("settled","Item handoff complete.") if result.ok else label("unfinished","The handoff is still pending. You can keep playing.")})
			shell.schedule_render())
	var save: Dictionary = shell.core.saves.publication_state()
	if save.get("session") == top.scope and save.get("recovery_required",false):
		host.label(shell.save_text("result.recovery_required","Storage recovery is required. Retry before continuing."))
		host.essential_button("retry",func():
			if not _current(top) or shell.core.saves.publication_state() != save: return
			var result: Dictionary = shell.core.saves.retry_recovery()
			if _current(top):
				shell.windows.update_data(top.id,{"feedback":shell.save_outcome(result)})
				shell.schedule_render())
	if is_instance_valid(shell.enemy_visuals) and not shell.enemy_visuals.failures.is_empty():
		host.label(label("enemy_pause","Some enemies are missing artwork. If retry fails, repair the selected content and restart."))
		host.button(label("retry_enemy_art","Retry enemy presentation"),func():
			if not _current(top): return
			shell.enemy_visuals.retry()
			shell.enemy_visuals.synchronize()
			shell.schedule_render())
	if top.data.has("feedback"): host.label(top.data.feedback)

func _current(top: Dictionary) -> bool:
	return not shell.core.busy() and shell.quit_phase.is_empty() and top.scope == shell.core.snapshot().session and shell.windows.top().get("id") == top.id

func collapse_failed(scope: String, result: Dictionary) -> void:
	if scope != shell.core.snapshot().session: return
	_collapse_failure = scope
	shell.core.diagnostic.emit(result.get("reason","Exhaustion recovery failed."))
	shell.schedule_render()

func collapse_stopped() -> bool: return not _collapse_failure.is_empty()

func kind() -> String:
	var c: RefCounted = shell.core
	if c.travel.active(): return "travel" if c.travel.failed() else ""
	if shell.combat_feedback._required_hold != 0: return "cue"
	if shell.first_person_visuals._required_hold != 0: return "art"
	if shell.ground != null:
		var movement: String = shell.ground.recovery_kind()
		if not movement.is_empty(): return movement
	if not shell._enemy_spell_recovery_packet.is_empty(): return "decision"
	if not shell._attack_recovery_packet.is_empty(): return "enemy"
	if not shell._player_recovery_packet.is_empty(): return "player"
	if c.archery._hold != 0: return "arrows"
	if c.casting._hold != 0: return "magic"
	if not shell._interval_recovery.is_empty(): return shell._interval_recovery.stage
	if c.resource_consequences.active():
		if collapse_stopped(): return "collapse"
		if c.resource_consequences.projection().get("phase") == "incapacitated": return "incapacitated"
	if c.calendar.pending() and c.calendar.scheduler.operation.failed and not c.rest.active() and not c.resource_consequences.owns_calendar():
		return "calendar"
	return ""

func synchronize() -> void:
	var state: Dictionary = shell.core.snapshot()
	if shell.core.busy() or not shell.quit_phase.is_empty() or not state.ready or state.status != "alive": return
	var top: Dictionary = shell.windows.top()
	if not top.is_empty() and top.window != WINDOW: return
	var reason := kind()
	if top.get("window") == WINDOW and top.data.reason != reason:
		shell.windows.close(top.id,true)
		top = shell.windows.top()
	if not top.is_empty(): return
	if not reason.is_empty():
		# Input and HUD only. The owner already suspends simulation. A second
		# simulation hold would veto the owner's exact interval continuation.
		var data := {"reason":reason,"required_choice":true,"hide_hud":true}
		if reason=="travel": data.trip = shell.core.travel.projection().id
		shell.windows.open(WINDOW,state.session,data,false)
	elif not _handoff_scope.is_empty():
		_show_handoff()

func render(top: Dictionary) -> void:
	var host: Control = shell.host
	var reason: String = top.data.reason
	host.label(label("heading","Play suspended"),24)
	match reason:
		"travel": host.label(shell.core.travel.failure_text())
		"cue": host.label(label("cue","A required combat effect couldn't load. Return to the title screen and repair the selected content before restarting."))
		"art": host.label(label("art","Required first-person artwork couldn't load. Retry or return to the title screen to repair the selected content."))
		"clearance": host.label(label("clearance","There isn't enough room to move safely. Return to the title screen and load an earlier save."))
		"stopped": host.label(label("stopped","Movement can't safely continue here. Return to the title screen and load an earlier save."))
		"activity","landing","crush","mechanism": host.label(label("movement","Your last movement hasn't finished. Retry to settle its effects."))
		"decision","enemy","player": host.label(label("combat","An attack is unfinished. Retry to resolve it before play continues."))
		"arrows","before_arrows": host.label(label("arrows","An arrow's flight or impact couldn't finish. Retry to resolve it."))
		"magic","effects","before_magic": host.label(label("magic","A spell or its effects couldn't finish. Retry to resolve them."))
		"calendar": host.label(label("calendar","An event couldn't finish. Time has stopped until it is resolved."))
		"collapse": host.label(label("collapse","Your recovery from exhaustion couldn't finish."))
		"incapacitated": host.label(label("incapacitated","You are still exhausted and can't move. Return to the title screen and load an earlier save."))
	if top.data.get("failed",false): host.label(label("again","Still suspended. Try again or return to the title screen."))
	if reason not in ["cue","clearance","stopped","incapacitated"]:
		host.essential_button("retry",_retry.bind(top,false))
		if reason == "player":
			host.button(label("cancel_attack","Cancel remaining attack work"),_retry.bind(top,true))
	host.button(label("title","Return to Title"),func():
		if _current(top): shell.request("return"))
	host.essential_button("quit",shell.request_quit)

func _retry(top: Dictionary, cancel: bool) -> void:
	if not _current(top) or top.data.reason != kind() or shell._focus_hold != 0 or shell.action_input.disconnect_pending(): return
	match top.data.reason:
		"travel": shell.core.travel.retry(self,top.data.trip)
		"art": shell.first_person_visuals.retry()
		"activity","landing","crush","mechanism":
			var settled: Dictionary = shell.ground.retry_recovery(top.scope)
			if settled.ok and _current(top) and shell.ground.recovery_kind().is_empty() and not shell._interval_recovery.is_empty():
				shell.retry_interval()
		"decision": shell.retry_enemy_spell_decisions()
		"enemy": shell.retry_enemy_attacks()
		"player":
			if cancel: shell.core.player_combat.cancel("recovery_cancelled")
			shell.retry_player_attacks()
		"arrows": shell.retry_physical_arrows()
		"magic": shell.retry_magic_timing()
		"effects","before_arrows","before_magic": shell.retry_interval()
		"calendar": shell.retry_calendar_settlement()
		"collapse":
			_collapse_failure = ""
			shell.progress_exhaustion()
	if not _current(top): return
	if top.data.reason == kind(): shell.windows.update_data(top.id,{"failed":true})
	shell.schedule_render()

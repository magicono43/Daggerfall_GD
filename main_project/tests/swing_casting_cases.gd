extends RefCounted
## Ordinary PH equipment, spellbook, COMBAT and MAGIC, with explicit clock steps.
## Physics is stopped by the caller. Rendering and stock input remain live.

static func key(t: RefCounted, code: Key) -> void:
	t.key(code,true)
	t.shell.deliver_input()
	await t.frames(2)
	t.key(code,false)
	t.shell.deliver_input()
	await t.frames(2)

static func step(t: RefCounted, ms: int) -> bool:
	var last: int = t.core._calendar_current.get("interval",-1)
	var ok: bool = t.shell.advance_calendar(float(ms)/1000.0)
	var current: Dictionary = t.core._calendar_current
	ok = ok and current.get("interval",-1) > last and t.core.gates.simulation()
	t.check("ordinary combat and casting step "+str(ms),true,ok)
	if not ok: t.observations.failed_step = [t.core.snapshot(),t.shell.update_costs,t.shell.message]
	return ok

static func inventory(t: RefCounted, buttons: Array) -> bool:
	await key(t,KEY_B)
	t.shell.render()
	var view: RefCounted = t.shell.inventory_view
	for id in buttons:
		var button: Button = view.buttons.get(id)
		t.check("stock Inventory offers "+id,true,is_instance_valid(button))
		if not is_instance_valid(button): return false
		if id.begins_with("item-"): button.grab_focus()
		else: button.pressed.emit()
		t.shell.render()
		await t.frames(2)
	return true

static func equip(t: RefCounted) -> bool:
	var c: RefCounted = t.core
	var carried: Dictionary = c.items.utility._access(c.player_actor).inventory
	var daggers: Array = c.items._possessions.values().filter(func(r): return r.profile == "dfu-item-113" and r.custody.get("container") == carried)
	t.check("ordinary carried dagger",true,not daggers.is_empty())
	if daggers.is_empty(): return false
	var item: String = "item-carried-"+daggers[0].id.category+"-"+daggers[0].id.number
	if not await inventory(t,["mode-equip",item,"slot-right-hand","exit"]): return false
	if not step(t,550): return false
	if not c.player_combat.drawn_intent(): await key(t,KEY_X)
	var ready: Dictionary = c.player_combat.readiness()
	t.check("draw equipped dagger",["dfu-item-113",true],[ready.get("source",{}).get("profile"),ready.get("available")])
	return ready.get("available",false) and ready.source.profile == "dfu-item-113"

static func select_spell(t: RefCounted, spell: String) -> bool:
	await key(t,KEY_F)
	var view: Control = t.shell.spellbook_view
	var entry: Dictionary = t.selection(t.core.player_actor,spell)
	t.check("learned spell available through F "+spell,true,view.active() and not entry.is_empty())
	if not view.active() or entry.is_empty(): return false
	view.highlight(entry.entry)
	await t.double_click_selected(view)
	await t.frames(2)
	t.check("spell selected through stock book "+spell,false,view.active())
	return not view.active()

static func run(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var combat: RefCounted = c.player_combat
	var actor: String = c.player_actor
	t.shell.focus_changed(true)
	if not await equip(t): return
	var warnings := []
	c.casting.routine_notice.connect(func(_scope, message):
		if message.key == "magic.blocked": warnings.append(message))
	var settled := []
	c.physical.attack_settled.connect(func(event): settled.append(event.attack))
	var swing: Dictionary = combat.admit("left")
	t.check("directional swing admitted",true,swing.ok)
	if not swing.ok: return
	var frame_ms := ceili(float(combat.presentation().attack.frame_ns)/1000000.0)
	if not step(t,frame_ms+8): return
	await t.render_frames()
	var held: Dictionary = combat.presentation().attack
	t.observations.before = held
	t.check("mid-frame windup before contact",["windup",false],[held.get("phase"),held.get("marker")])
	if held.is_empty(): return
	var av: Control = t.shell.first_person_visuals
	var image_key: String = av._last_key
	var initial: Dictionary = t.facts().vitals
	var due := {"session":c.snapshot().session,"elapsed_ns":1000000000}
	t.check("advancing through marker needs MOVE settlement",true,combat.requires_actor_boundary(due))
	await t.shot("swing-before")
	if not await select_spell(t,"starter-lesser-healing"): return
	t.observations.selection = {"casting":c.casting.casting(actor),"ready":c.casting.readied(actor),"warnings":warnings,"busy":combat.spell_transition_busy(c.snapshot().session,actor)}
	t.check("no blocked spell feedback",[],warnings)
	t.check("self spell starts immediately during swing",true,c.casting.casting(actor))
	if not c.casting.casting(actor): return
	t.check("held swing keeps normal SAVE and Rest guards",[false,false],[combat.native_capture().ok,combat.rest_quiet()])
	t.check("no second attack, draw or hand change",[false,false,false],[combat.admit("down").ok,combat.request_ready().ok,combat.request_hand().ok])
	for sample in [[120,3],[80,5],[60,0],[20,-1]]:
		t.check("no speculative movement flush during hand animation",false,combat.requires_actor_boundary(due))
		if not step(t,sample[0]): return
		await t.render_frames()
		var state: Dictionary = combat.presentation()
		t.check("frozen swing through hand frame "+str(sample[1]),held,state.attack)
		t.check("weapon visibility follows hand lifetime",sample[1] == -1,state.visible)
		t.check("no premature fatigue or contact",[initial.fatigue,0],[t.facts().vitals.fatigue,settled.size()])
		if DisplayServer.get_name() != "headless":
			t.check("hand frame and dagger never overlap",[sample[1],sample[1] == -1],[av.casting_hands.sampled_frame,av._texture != null])
		if sample[1] == 3: await t.shot("swing-casting")
		if sample[1] == 5: await t.shot("swing-release")
	t.check("original dagger frame restored",[true,image_key],[not image_key.is_empty(),av._last_key])
	t.check("one spell payment and release",[initial.magicka-5,1],[t.mana(),t.cues.filter(func(e): return e.kind == "release").size()])
	await t.shot("swing-return")
	if not step(t,ceili(float(held.marker_ns-held.elapsed_ns)/1000000.0)-1): return
	t.check("remaining fractional frame survives the entire cast",false,combat.presentation().attack.get("marker"))
	if not step(t,1): return
	await t.render_frames()
	var recovery: Dictionary = combat.presentation().attack
	t.observations.contact = recovery
	t.check("original swing commits exactly once",[[held.id],initial.fatigue-11,"recovery"],[settled,t.facts().vitals.fatigue,recovery.get("phase")])
	if recovery.is_empty(): return
	var voice: String = t.shell.combat_feedback._swing_id
	t.check("single swing audio identity","swing:"+held.id,voice)
	await t.shot("swing-contact")

	# Recast after commitment. Time hidden in the hands must not replay
	# contact, finish the swing or change its captured Speed and direction.
	await key(t,KEY_Q)
	t.check("Recast accepted in recovery",true,c.casting.casting(actor))
	if not c.casting.casting(actor) or not step(t,280): return
	t.check("recast preserves committed frame",recovery,combat.presentation().attack)
	t.check("second spell paid once",initial.magicka-10,t.mana())
	if not await select_spell(t,"starter-fire-dart"): return
	t.check("targeting hides dagger before firing",[true,false,false],[c.casting.readied(actor),c.casting.casting(actor),combat.presentation().visible])
	for i in 4:
		t.check("targeting requires no melee flush",false,combat.requires_actor_boundary(due))
		if not step(t,200): return
	t.check("aiming longer than remaining swing preserves it",recovery,combat.presentation().attack)
	await key(t,KEY_C)
	t.check("aborting uncast spell immediately restores the weapon",[true,false,initial.magicka-10],[combat.presentation().visible,c.casting.readied(actor),t.mana()])
	if not step(t,20): return
	t.check("abort resumes without catching up",recovery.elapsed_ns+20000000,combat.presentation().attack.get("elapsed_ns"))
	if not await select_spell(t,"starter-fire-dart"): return
	var aimed: Dictionary = combat.presentation().attack
	var interactions: int = c.interactions._serial
	await t.pointer(t.host.get_viewport_rect().get_center())
	t.shell.deliver_input()
	t.check("activation casts instead of interacting",[true,interactions],[c.casting.casting(actor),c.interactions._serial])
	if not c.casting.casting(actor) or not step(t,280): return
	t.check("ranged release restores the same swing",aimed,combat.presentation().attack)
	t.check("three releases, no busy feedback",[3,initial.magicka-15,[]],[t.cues.filter(func(e): return e.kind == "release").size(),t.mana(),warnings])
	if not step(t,600): return
	await t.render_frames()
	t.check("end without replay of cost, audio or contact",[[held.id],initial.fatigue-11,voice],[settled,t.facts().vitals.fatigue,t.shell.combat_feedback._swing_id])
	t.check("swing releases work and SAVE guard",[{},true,true],[combat.presentation().attack,combat.native_capture().ok,combat.rest_quiet()])
	if not step(t,40): return
	t.check("no queued attack",{},combat.presentation().attack)
	await remove_during_aim(t)

static func remove_during_aim(t: RefCounted) -> void:
	# A real held mouse gesture plus Q should release look ownership.
	# Removing the active item must still cancel the hidden windup.
	var combat: RefCounted = t.core.player_combat
	var before: Dictionary = t.facts().vitals
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.position = t.host.get_viewport_rect().get_center()
	button.pressed = true
	t.host.get_viewport().push_input(button,true)
	t.shell.deliver_input()
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(80,0)
	motion.position = button.position + motion.relative
	t.host.get_viewport().push_input(motion,true)
	if not step(t,10): return
	var swing: Dictionary = combat.presentation().attack
	t.check("fresh right drag starts a swing","right",swing.get("direction"))
	await key(t,KEY_Q)
	if not step(t,50): return
	t.check("spell takes over from the held gesture",false,t.shell.player_combat_input._held)
	button.pressed = false
	t.host.get_viewport().push_input(button,true)
	t.shell.deliver_input()
	if swing.is_empty(): return
	t.check("Fire Dart recast holds the new attack",[true,swing],[t.core.casting.readied(t.core.player_actor),combat.presentation().attack])
	if not await inventory(t,["mode-equip","slot-right-hand","exit"]): return
	t.check("source removal cancels hidden swing",{},combat.presentation().attack)
	await key(t,KEY_C)
	if not step(t,600): return
	t.check("cancelled attack never returns or charges fatigue",[{},before.fatigue,before.magicka],[combat.presentation().attack,t.facts().vitals.fatigue,t.mana()])
	if combat.readiness().get("available",false): retry_cost(t)
	else: t.check("unarmed attack ready for payment retry",true,false)

static func retry_cost(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var combat: RefCounted = c.player_combat
	var scope: String = c.snapshot().session
	var fatigue: int = t.facts().vitals.fatigue
	var swing: Dictionary = combat.admit("down")
	t.check("unarmed swing starts",true,swing.ok)
	if not swing.ok: return
	var marker: int = combat.presentation().attack.marker_ns
	c.physical.faults.after_cost = true
	var complete: bool = t.shell.advance_calendar(float(marker+1000000)/1e9)
	t.check("lost acknowledgement holds the interval",[false,false,fatigue-11],[complete,c.gates.simulation(),t.facts().vitals.fatigue])
	if complete: return
	t.check("pending payment still blocks spell handoff",true,combat.spell_transition_busy(scope,c.player_actor))
	t.check("pending payment still settles movement",true,combat.requires_actor_boundary(c._calendar_current))
	var retried: Dictionary = t.shell.retry_player_attacks()
	t.check("same interval recovers without another debit",[true,fatigue-11,false],[retried.ok,t.facts().vitals.fatigue,combat.spell_transition_busy(scope,c.player_actor)])
	if retried.ok and step(t,700): t.check("recovered swing ends",{},combat.presentation().attack)

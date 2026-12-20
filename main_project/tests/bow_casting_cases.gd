extends RefCounted
## Actual PH bow, spellbook, Recast, ammunition and shared eligible intervals.
const Book = preload("res://tests/swing_casting_cases.gd")

static func costs(t: RefCounted) -> Array:
	return [t.ammunition(),t.facts().vitals.fatigue,t.practice("archery"),t.practice("critical-strike"),
		t.arrow_cues.filter(func(event): return event.kind == "release").size()]

static func run(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var combat: RefCounted = c.player_combat
	var actor: String = c.player_actor
	var warnings := []
	c.casting.routine_notice.connect(func(_session, notice):
		if notice.key == "magic.blocked": warnings.append(notice.text))
	t.shell.focus_changed(true)
	var ready: Dictionary = combat.readiness()
	t.check("equipped and ready bow",["bow",true],[ready.get("source",{}).get("role"),ready.get("available")])
	if not ready.get("available",false) or ready.source.role != "bow": return
	var start := costs(t)
	var mana: int = t.mana()
	await t.attack_edge(true)
	await t.attack_edge(false)
	if not t.advance_ms(125): return
	var bow: Dictionary = combat.presentation().attack
	t.check("frame two before arrow release",[true,125000000,false],[bow.get("bow"),bow.get("elapsed_ns"),bow.get("marker")])
	if bow.is_empty(): return
	await t.render_frames()
	var av: Control = t.shell.first_person_visuals
	var key: String = av._last_key
	await t.shot("bow-draw")
	if not await Book.select_spell(t,"starter-lesser-healing"): return
	t.observations.draw = {"bow":bow,"cast":c.casting.casting(actor),"busy":combat.spell_transition_busy(c.snapshot().session,actor),"warnings":warnings}
	t.check("ordinary self spell starts while drawing",true,c.casting.casting(actor))
	if not c.casting.casting(actor): return
	var due := {"session":c.snapshot().session,"elapsed_ns":400000000}
	var cooldown: int = combat.projection().bow_recovery.captured_ns
	t.check("paused release needs no movement flush",false,combat.requires_actor_boundary(due))
	for sample in [[120,3],[80,5],[80,-1]]:
		if not t.advance_ms(sample[0]): return
		await t.render_frames()
		var p: Dictionary = combat.presentation()
		t.check("same bow time through hand frame "+str(sample[1]),bow,p.attack)
		t.check("no arrow costs under spell",start,costs(t))
		t.check("show weapon after final hand frame",sample[1] == -1,p.visible)
		if DisplayServer.get_name() != "headless":
			t.check("only one first-person layer visible",[sample[1],sample[1] == -1],[av.casting_hands.sampled_frame,av._texture != null])
		if sample[1] == 3: await t.shot("bow-casting")
	t.check("same visible bow frame restored",[true,key],[not key.is_empty(),av._last_key])
	t.check("real self spell paid once",mana-5,t.mana())
	await t.shot("bow-return")
	t.check("resumed release requires movement settlement",true,combat.requires_actor_boundary(due))
	if not t.advance_ms(187): return
	t.check("no release at 312 ms",start,costs(t))
	if not t.advance_ms(1): return
	var fired := [start[0]-1,start[1]-11,start[2]+1,start[3]+1,1]
	t.check("one release after crossing 312.5 ms",fired,costs(t))
	var recovery: Dictionary = combat.presentation().attack
	t.check("post-release animation active",true,recovery.get("marker"))
	t.check("airborne shot",1,c.archery._flights.size())
	if c.archery._flights.is_empty(): return
	var arrow: Dictionary = c.archery._flights.values()[0]
	var life: int = arrow.remaining_ns
	await t.press(KEY_Q)
	t.check("recast during bow follow-through",true,c.casting.casting(actor))
	if not c.casting.casting(actor) or not t.advance_ms(280): return
	t.check("post-release frame held without replay",[recovery,fired,mana-10],[combat.presentation().attack,costs(t),t.mana()])
	t.check("released arrow travels or hits during cast",true,not c.archery._flights.has(arrow.id) or arrow.remaining_ns < life)
	if not t.advance_ms(124): return
	t.check("no cooldown at 437 ms",false,combat._cooling())
	if not t.advance_ms(1): return
	t.check("full captured cooldown starts at animation end",[true,cooldown],[combat._cooling(),combat.projection().bow_recovery.remaining_ns])
	if not combat._cooling(): return
	# Casting can straddle the end of the cooldown. The bow stays hidden
	# until both gates clear, and no replacement shot is queued.
	if not t.advance_ms(900) or not t.advance_ms(int(cooldown/1000000)-1040): return
	var left: int = combat.projection().bow_recovery.remaining_ns
	await t.press(KEY_Q)
	t.check("ordinary Recast accepted during cooldown",true,c.casting.casting(actor))
	if not c.casting.casting(actor) or not t.advance_ms(100): return
	var rest: int = combat.projection().bow_recovery.get("remaining_ns",0)
	t.observations.cooldown = {"captured_ns":cooldown,"before_ns":left,"after_ns":rest}
	t.check("cooldown ticks during casting",left-100000000,rest)
	t.check("cooldown blocks weapon controls",[false,false,false],[combat.admit().ok,combat.request_hand().ok,combat.request_ready().ok])
	if not t.advance_ms(60): return
	t.check("cooldown elapsed but hands still active",[false,true,false],[combat._cooling(),c.casting.casting(actor),combat.presentation().visible])
	if not t.advance_ms(120): return
	t.check("cooldown and cast finish independently",[true,{},fired,mana-15,[]],[combat.readiness().available,combat.presentation().attack,costs(t),t.mana(),warnings])
	await held_draw(t)

static func held_draw(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var combat: RefCounted = c.player_combat
	var controls: RefCounted = t.host.controller.controls
	controls.begin()
	controls.set_response({"bow_mode":"hold"})
	var applied: Dictionary = controls.apply()
	t.check("hold mode enabled",[true,"hold"],[applied.get("applied"),combat.bow_mode])
	if combat.bow_mode != "hold": return
	var start := costs(t)
	await t.attack_edge(true)
	if not t.advance_ms(250): return
	var hold_ns: int = combat._active.get("hold_ns",-1)
	t.check("fully drawn bow waiting for release",[true,62500000],[combat.held_bow(),hold_ns])
	if not combat.held_bow(): return
	await t.press(KEY_Q)
	t.check("recast self spell while holding bow",true,c.casting.casting(c.player_actor))
	if not c.casting.casting(c.player_actor) or not t.advance_ms(120): return
	t.check("full draw timeout paused",hold_ns,combat._active.get("hold_ns"))
	await t.attack_edge(false)
	if not t.advance_ms(160): return
	t.check("deliberate release retained until hands finish",[false,187500000,start],[combat.held_bow(),combat._active.get("elapsed_ns"),costs(t)])
	if not t.advance_ms(124): return
	t.check("release still requires remaining draw time",start,costs(t))
	c.archery.faults.after_projectile = true
	var lost: Dictionary = t.tick(1)
	t.check("lost projectile acknowledgement blocks cast", [false,true],[lost.ok,combat.spell_transition_busy(c.snapshot().session,c.player_actor)])
	if lost.ok: return
	var retry: Dictionary = t.shell.retry_player_attacks()
	t.check("retry restores spell eligibility and accounts for just one arrow",[true,false,[start[0]-1,start[1]-11,start[2]+1,start[3]+1,start[4]+1]],
		[retry.ok,combat.spell_transition_busy(c.snapshot().session,c.player_actor),costs(t)])
	if not retry.ok: return
	await t.settle_bow()
	await aimed(t)

static func aimed(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var combat: RefCounted = c.player_combat
	var actor: String = c.player_actor
	t.refill()
	var mana: int = t.mana()
	var before := costs(t)
	# A quick tap starts a deliberate shot intent. Aimed spells may
	# suspend it for much longer than the entire firing animation.
	await t.attack_edge(true)
	if not t.advance_ms(50): return
	await t.attack_edge(false)
	var bow: Dictionary = combat.presentation().attack
	t.check("quick release remains in the draw",[false,50000000],[combat.held_bow(),bow.get("elapsed_ns")])
	if bow.is_empty() or not await Book.select_spell(t,"starter-fire-dart"): return
	if not t.advance_ms(600): return
	t.check("aiming pauses the released draw",[true,bow,before,mana],[c.casting.readied(actor),combat.presentation().attack,costs(t),t.mana()])
	var interactions: int = c.interactions._serial
	await t.pointer(t.host.get_viewport_rect().get_center())
	t.shell.deliver_input()
	t.check("aimed spell owns one activation",[true,interactions],[c.casting.casting(actor),c.interactions._serial])
	if not c.casting.casting(actor) or not t.advance_ms(280): return
	t.check("one spell and same bow draw",[mana-5,bow,before],[t.mana(),combat.presentation().attack,costs(t)])
	if not t.advance_ms(263): return
	t.check("resumed early release fires once",before[0]-1,t.ammunition())
	await t.settle_bow()
	before = costs(t)
	await t.attack_edge(true)
	if not t.advance_ms(200): return
	await t.press(KEY_Q)
	if not t.advance_ms(300): return
	t.check("aimed Recast keeps full draw",[true,true,12500000],[combat.held_bow(),c.casting.readied(actor),combat._active.get("hold_ns")])
	bow = combat.presentation().attack
	mana = t.mana()
	interactions = c.interactions._serial
	await t.pointer(t.host.get_viewport_rect().get_center())
	t.shell.deliver_input()
	t.check("held bow yields Activate to the aimed spell",[true,true,false,interactions],
		[c.casting.casting(actor),combat.held_bow(),combat._cooling(),c.interactions._serial])
	if not c.casting.casting(actor) or not t.advance_ms(120): return
	await t.pointer(t.host.get_viewport_rect().get_center())
	t.shell.deliver_input()
	if not t.advance_ms(160): return
	t.check("extra click during casting cannot cancel the bow or interact",[true,bow,12500000,before,mana-5,interactions],
		[combat.held_bow(),combat.presentation().attack,combat._active.get("hold_ns"),costs(t),t.mana(),c.interactions._serial])
	await t.pointer(t.host.get_viewport_rect().get_center())
	t.shell.deliver_input()
	t.check("normal Activate still cancels a held draw",[false,true,before,interactions],
		[combat.held_bow(),combat._cooling(),costs(t),c.interactions._serial])
	await t.attack_edge(false)
	await t.settle_bow()
	await t.attack_edge(true)
	if not t.advance_ms(200): return
	await t.press(KEY_Q)
	t.check("aimed spell ready to abort",true,c.casting.readied(actor))
	await t.press(KEY_C)
	if not t.advance_ms(100): return
	t.check("aborting targeting resumes the hold immediately",[true,false,112500000,before],[combat.held_bow(),c.casting.readied(actor),combat._active.get("hold_ns"),costs(t)])
	await t.press(KEY_Q)
	t.shell.focus_changed(false)
	t.shell.focus_changed(true)
	await t.attack_edge(false)
	t.check("focus loss still cancels the hidden held draw",[false,true,before],[combat.held_bow(),combat._cooling(),costs(t)])
	await t.press(KEY_C)

static func spellbook(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var combat: RefCounted = c.player_combat
	var actions: RefCounted = t.shell.action_input
	t.shell.focus_changed(true)
	var controls: RefCounted = t.host.controller.controls
	controls.begin()
	controls.set_response({"bow_mode":"hold"})
	var applied: Dictionary = controls.apply()
	t.check("hold mode enabled for spellbook",[true,"hold"],[applied.get("applied"),combat.bow_mode])
	if combat.bow_mode != "hold": return
	var start := costs(t)
	await t.attack_edge(true)
	if not t.advance_ms(125): return
	var draw: Dictionary = combat.presentation().attack
	t.check("actual early hold before F",[true,125000000],[combat.held_bow(),draw.get("elapsed_ns")])
	if not combat.held_bow(): return
	await t.render_frames()
	var visuals: Control = t.shell.first_person_visuals
	var original_frame: String = visuals._last_key
	t.check("weapon visible before opening",true,visuals._texture != null and not original_frame.is_empty())
	await t.shot("book-before")
	await t.press(KEY_F)
	var book: Control = t.shell.spellbook_view
	t.check("stock book owns input",[true,false,false],[book.active(),c.gates.gameplay_input(),actions.held("attack")])
	if not book.active(): return
	await t.render_frames()
	t.check("book hides paused weapon art without discarding it",[true,true,original_frame],
		[visuals.spellbook_open,visuals._texture == null,visuals._last_key])
	await t.shot("book-open")
	t.observations.book = {"draw":draw,"during":combat.presentation().attack,"cooldown":combat._cooling(),"pending":actions.pending_count()}
	t.check("opening F pauses the same draw",[true,false,draw,start,0],[combat.held_bow(),combat._cooling(),combat.presentation().attack,costs(t),actions.pending_count()])
	await t.press(KEY_ESCAPE)
	t.check("Escape restores the same held attack",[false,true,true,false,draw,start],
		[book.active(),combat.held_bow(),actions.held("attack"),combat._cooling(),combat.presentation().attack,costs(t)])
	if book.active() or not combat.held_bow(): return
	await t.render_frames()
	t.check("dismissing restores the same visible frame",[false,true,original_frame],
		[visuals.spellbook_open,visuals._texture != null,visuals._last_key])
	await t.shot("book-resume")
	# Reopen at full draw, holding through both selection and recovery.
	if not t.advance_ms(125): return
	var full: Dictionary = combat.presentation().attack
	var mana: int = t.mana()
	t.check("same hold reaches full draw",[draw.id,"held",62500000],[full.get("id"),full.get("phase"),combat._active.get("hold_ns")])
	if not combat.held_bow(): return
	if not await Book.select_spell(t,"starter-lesser-healing"):
		t.observations.blocked_book = {"notice":book.notice,"hovered":str(t.host.get_viewport().gui_get_hovered_control()),"suspended":actions.book_attack_suspended()}
		if book.active(): book.back()
		return
	t.shell.deliver_input()
	t.check("Ready returns through the same hold",[true,true,true,false],
		[c.casting.casting(c.player_actor),combat.held_bow(),actions.held("attack"),actions.book_attack_suspended()])
	if not c.casting.casting(c.player_actor) or not t.advance_ms(120): return
	await t.render_frames()
	await t.shot("book-cast")
	if not t.advance_ms(160): return
	t.check("self cast returns to full draw",[full,62500000,start,mana-5],
		[combat.presentation().attack,combat._active.get("hold_ns"),costs(t),t.mana()])
	if not t.advance_ms(500): return
	t.check("keeping Attack down never fires",[true,562500000,start],[combat.held_bow(),combat._active.get("hold_ns"),costs(t)])
	await t.render_frames()
	await t.shot("book-held")
	await t.attack_edge(false)
	if not t.advance_ms(125): return
	t.check("first real release fires once after recovery",start[0]-1,t.ammunition())
	await t.settle_bow()

	# Release inside the book, then select an aimed spell. Pressing again
	# over the UI must neither reclaim the old hold nor queue another shot.
	start = costs(t)
	await t.attack_edge(true)
	if not t.advance_ms(250): return
	await t.press(KEY_F)
	if not book.active():
		t.check("open for a real release",true,book.active())
		return
	await t.attack_edge(false)
	t.check("release in book waits for gameplay",[true,true,0,start],
		[combat.held_bow(),actions.book_attack_suspended(),actions.pending_count(),costs(t)])
	await t.attack_edge(true)
	var entry: Dictionary = t.selection(c.player_actor,"starter-fire-dart")
	t.check("aimed spell in book",true,not entry.is_empty())
	if entry.is_empty(): return
	book.highlight(entry.entry)
	await t.double_click_selected(book)
	t.shell.deliver_input()
	t.check("release becomes intent while targeting",[true,false,false,false,187500000,start],
		[c.casting.readied(c.player_actor),combat.held_bow(),actions.held("attack"),actions.book_attack_suspended(),combat._active.get("elapsed_ns"),costs(t)])
	if not c.casting.readied(c.player_actor) or not t.advance_ms(300): return
	await t.pointer(t.host.get_viewport_rect().get_center())
	t.shell.deliver_input()
	t.check("aimed activation accepted",true,c.casting.casting(c.player_actor))
	if not c.casting.casting(c.player_actor) or not t.advance_ms(280): return
	if not t.advance_ms(124): return
	t.check("no shot through targeting or at 311.5 ms",start,costs(t))
	if not t.advance_ms(1): return
	t.check("book release crosses the marker once",[start[0]-1,start[1]-11,start[2]+1,start[3]+1,start[4]+1],costs(t))
	await t.settle_bow()
	await t.attack_edge(false)
	t.check("book press cannot start another shot",[{},start[0]-1],[combat.presentation().attack,t.ammunition()])
	await interrupted_book(t)

static func interrupted_book(t: RefCounted) -> void:
	var combat: RefCounted = t.core.player_combat
	var actions: RefCounted = t.shell.action_input
	var start := costs(t)
	await t.attack_edge(true)
	if not t.advance_ms(80): return
	await t.press(KEY_F)
	t.check("focus fixture opens with a hold",true,actions.book_attack_suspended())
	if not actions.book_attack_suspended(): return
	await t.attack_edge(false)
	t.shell.focus_changed(false)
	t.check("focus loss discards even a release observed in the book",[false,false,true,start],
		[actions.book_attack_suspended(),combat.held_bow(),combat._cooling(),costs(t)])
	t.shell.focus_changed(true)
	await t.press(KEY_ESCAPE)
	await t.settle_bow()
	t.check("focus return cannot release a shot",[{},start],[combat.presentation().attack,costs(t)])
	await t.attack_edge(true)
	if not t.advance_ms(80): return
	await t.press(KEY_B)
	t.check("ordinary inventory still cancels a held draw",["inventory",false,false,true,start],
		[t.shell.windows.top().get("window"),actions.book_attack_suspended(),combat.held_bow(),combat._cooling(),costs(t)])
	await t.attack_edge(false)
	if t.shell.windows.top().get("window") == "inventory": await t.inventory_button("exit")
	await t.settle_bow()
	await shared_hold(t)

static func shared_hold(t: RefCounted) -> void:
	var combat: RefCounted = t.core.player_combat
	var actions: RefCounted = t.shell.action_input
	var before := costs(t)
	actions.connection_changed(7,true)
	t.check("select controlled second contributor",true,actions.select_controller(7))
	var press := InputEventJoypadButton.new()
	press.device = 7
	press.button_index = JOY_BUTTON_Y
	press.pressed = true
	actions.observe(press)
	actions.accept(press)
	t.shell.deliver_input()
	t.check("controller starts a held bow",true,combat.held_bow())
	if not combat.held_bow(): return
	await t.attack_edge(true)
	if not t.advance_ms(100): return
	await t.press(KEY_F)
	await t.attack_edge(false)
	await t.press(KEY_F)
	t.check("one remaining contributor through F toggle",[true,true,false,before],
		[actions.held("attack"),combat.held_bow(),actions.book_attack_suspended(),costs(t)])
	if not t.advance_ms(500): return
	t.check("partial release cannot fire",before,costs(t))
	await t.press(KEY_F)
	t.check("controller hold paused again",true,actions.book_attack_suspended())
	actions.connection_changed(7,false)
	t.check("disconnect cannot become deliberate release",[false,false,true,before],
		[actions.book_attack_suspended(),combat.held_bow(),combat._cooling(),costs(t)])
	actions.continue_keyboard()
	await t.press(KEY_ESCAPE)
	await t.settle_bow()
	t.check("no residual input after keyboard continuation",[false,0,before],[actions.held("attack"),actions.pending_count(),costs(t)])

# A native load cancels the unfinished bow with its captured cooldown.
# Paid spell recovery, unlike physical input, must survive the process.
static func write_save(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var visit: Dictionary = c.automap.ensure()
	t.check("visit ready for native save",true,visit.ok)
	if not visit.ok: return
	var before := costs(t)
	var mana: int = t.mana()
	await t.attack_edge(true)
	await t.attack_edge(false)
	if not t.advance_ms(100): return
	if not await Book.select_spell(t,"starter-lesser-healing"): return
	if not t.advance_ms(220): return
	var combat: Dictionary = c.player_combat.projection()
	var cast: Dictionary = c.casting.presentation(c.player_actor).cast
	t.check("paid hand recovery during paused draw",["recovery",100000000,mana-5,before],
		[cast.get("phase"),combat.attack.get("elapsed_ns"),t.mana(),costs(t)])
	if combat.attack.is_empty() or cast.get("phase") != "recovery": return
	if not c.saves.terminal.is_connected(t._record_save_terminal): c.saves.terminal.connect(t._record_save_terminal)
	var slot: Dictionary = await t.save_named("Casting while drawing a bow")
	t.check("ordinary Save commits simultaneous owner states",false,slot.is_empty())
	if slot.is_empty(): return
	var expected := {"identity":slot,"costs":before,"mana":t.mana(),"cast":cast,"cooldown":combat.bow_recovery.captured_ns}
	t.write(t.sandbox.path_join("bow-cast.json"),preload("res://scripts/save/generation_bundle.gd").json_bytes(expected).get_string_from_utf8())

static func read_save(t: RefCounted) -> void:
	var decoded := preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(t.sandbox.path_join("bow-cast.json")))
	t.check("writer evidence decodes",true,decoded.ok)
	if not decoded.ok: return
	var c: RefCounted = t.core
	var expected: Dictionary = decoded.value
	t._pause_native = true
	await t.load_slot(expected.identity)
	t.check("fresh-process reconstruction ready",true,c.snapshot().ready)
	if not c.snapshot().ready: return
	var combat: RefCounted = c.player_combat
	t.check("uncommitted shot becomes cooldown without firing",[{},true,expected.cooldown,expected.costs],
		[combat.presentation().attack,combat._cooling(),combat.projection().bow_recovery.get("remaining_ns"),costs(t)])
	t.check("paid spell recovery restored without replay",true,c.casting.presentation(c.player_actor).cast == expected.cast and t.mana() == expected.mana)
	if not t.advance_ms(60): return
	t.check("restored cast finishes while cooldown ticks",[false,expected.cooldown-60000000,expected.mana],
		[c.casting.casting(c.player_actor),combat.projection().bow_recovery.get("remaining_ns"),t.mana()])
	await t.press(KEY_Q)
	t.check("recast works during restored cooldown",true,c.casting.casting(c.player_actor))
	if not t.advance_ms(280): return
	t.check("fresh spell charge only, no late shot",[expected.mana-5,expected.costs,expected.cooldown-340000000],
		[t.mana(),costs(t),combat.projection().bow_recovery.get("remaining_ns")])

extends RefCounted
## Focused presentation evolution: real stock handlers plus labeled boundary data.
var h: RefCounted
func check(label: String, expected: Variant, actual: Variant) -> void: h.check(label,expected,actual)
func run(owner: RefCounted) -> void:
	h = owner
	var hud: Control = h.shell.gameplay_hud
	notice_cases(hud.profile.notices)
	animation_cases(hud.profile.vitals_animation)
	var submitted: int = hud.submitted
	var drawn: bool = h.core.player_combat.projection().drawn
	await h.press(KEY_X)
	check("real draw/sheath owner changes",not drawn,h.core.player_combat.projection().drawn)
	await h.press(KEY_X)
	check("draw/sheath never adds DFU popup text",submitted,hud.submitted)
	await h.press(KEY_3)
	check("mode feedback uses native mid-screen channel","interaction.mode",hud.notices.announcement.get("key"))
	check("exact Info wording","Interaction is now in info mode.",hud.canvas._announcement.text)
	var changed: int = hud.submitted
	await h.press(KEY_3)
	check("same mode does not refresh or repeat",changed,hud.submitted)
	check("mode feedback never enters top popup",{},hud.notices.current)
	await h.press(KEY_Z)
	check("hand switching remains native top popup","combat.hand",hud.notices.current.get("key"))
	await h.press(KEY_Z)
	check("distinct hand changes accumulate together",2,hud.notices.rows().size())
	check("exact hand labels in switch order",["Using weapon in left hand.","Using weapon in right hand."],hud.notices.rows())
	check("FONT0003, stock ink and shadow",["Daggerfall FONT0003","f3ef2c","5d4d0c"],[hud.canvas._routine.get_theme_font("font").get_font_name(),hud.canvas._routine.get_theme_color("font_color").to_html(false),hud.canvas._routine.get_theme_color("font_shadow_color").to_html(false)])
	if DisplayServer.get_name() != "headless": await h.capture(h.host,"dfu-native-hand-stack")
	var scope: String = h.core.snapshot().session
	check("generic Info diagnostic is not native named feedback","filtered",hud.notify(scope,{"key":"interaction.description","context":"controlled-info","text":"A person or creature."}))
	check("unlocked-door diagnostic is not a native popup","filtered",hud.notify(scope,{"key":"interaction.mechanism.described","context":"unlocked","text":"An unlocked door."}))
	check("locked-door description keeps native mid-screen route","announcement",hud.notify(scope,{"key":"interaction.mechanism.lock_info","context":"controlled-locked","text":"Controlled lock inspection channel"}))
	# Real clicks cover the quiet NPC refusal. Exercise the other classified
	# reasons at the delivery boundary with the published ordinary profile.
	var interactions: RefCounted = h.core.interactions
	var feedback: Dictionary = interactions.policy("ordinary").record.value.feedback
	interactions._feedback(interactions.result("blocked",feedback.unavailable,"mode_unavailable"))
	check("other unavailable modes still announce",["interaction.mode_unavailable",feedback.unavailable],[hud.notices.announcement.get("key"),hud.notices.announcement.get("text")])
	interactions._feedback(interactions.result("blocked",feedback.far,"too_far"))
	check("too-far warning stays mid-screen",["interaction.too_far","You are too far away..."],[hud.notices.announcement.get("key"),hud.notices.announcement.get("text")])
	hud.notices.current.clear(); hud.notices.queued.clear(); hud.notices.announcement.clear()
	var now := Time.get_ticks_msec()/1000.0
	for i in 12: hud.notices.submit(scope,{"key":"controlled.scroll","context":str(i),"text":"Controlled scrolling row %02d" % (i+1)},now)
	if DisplayServer.get_name() != "headless":
		await h.capture(h.host,"dfu-burst-start")
		await h.host.get_tree().create_timer(0.3,true,false,true).timeout
		await h.capture(h.host,"dfu-burst-scroll")
		check("actual popup labels clip at frame top",true,hud.canvas._popup_clip.clip_contents)
		check("multiple actual rows are visible",true,hud.canvas._popup_labels[1].is_visible_in_tree())
		check("actual rows move above their initial offset",true,hud.canvas._popup_labels[0].position.y < hud.canvas.geometry.routine.position.y)
	# Both UI systems expire/settle while simulation is held and HUD hidden.
	var hold: int = h.core.gates.acquire("dfu-ui-check",scope,["simulation","hud"])
	var calendar: Dictionary = h.core.calendar.capture_payload()
	hud.notices.advance(now+60)
	check("hidden backlog has finite lifetime",true,hud.notices.current.is_empty() and hud.notices.queued.is_empty())
	check("presentation never advances TIME",calendar,h.core.calendar.capture_payload())
	h.core.gates.release(hold,"dfu-ui-check")
	await h.present_frames()
	await reserve_captures()
	# Current schema additions are compatible with an older complete HUD record.
	var data := preload("res://scripts/data/hud_profiles.gd").new()
	var value: Dictionary = h.host.controller.providers.definitions.query("ui.hud","profiles","minimal").record.value
	value.erase("vitals_animation")
	for key in data.NOTICE_DEFAULTS: value.notices.erase(key)
	check("legacy complete HUD profile still validates","",data.validate_record("minimal",value))
	value.notices.scroll_seconds = 0
	check("invalid scroll speed rejects",false,data.validate_record("minimal",value).is_empty())
	material_cases(hud)

func material_cases(hud: Control) -> void:
	# Controlled settled components at the AV boundary. R35/R42 cover real
	# steel and silver contact. Keep the presentation cursor isolated here.
	var av: Node = h.shell.combat_feedback
	var start: int = av._after_cue
	var submitted: int = hud.submitted
	var event := {"session":hud.scope,"attack":"material-test","operation":"material-test","target":"controlled","actor":h.core.player_actor,"model":"monster","point":Vector3.ZERO,"source":{"kind":"weapon"},"component":{"kind":"ineffective","actual_loss":0,"id":"one"},"cue_sequence":start+1}
	av.present(event.merged({"session":"stale"},true))
	av.present(event.merged({"actor":"controlled","target":h.core.player_actor},true))
	event.cue_sequence += 1
	av.present(event.merged({"component":{"kind":"miss","actual_loss":0,"id":"miss"}},true))
	check("stale, NPC and miss do not report player immunity",submitted,hud.submitted)
	event.cue_sequence += 1
	av.present(event); av.present(event)
	event.cue_sequence += 1; event.component.id = "two"; av.present(event)
	check("one player attack, one immunity line",[submitted+1,["The material of the weapon you are using is ineffective."]],[hud.submitted,hud.notices.rows()])
	av.release_operation(event.operation)
	av.present(event)
	check("late cue after release stays quiet",submitted+1,hud.submitted)
	av._after_cue = start

func notice_cases(policy: Dictionary) -> void:
	var n := preload("res://scripts/ui/hud_notices.gd").new()
	n.bind("s",policy)
	var d := {"key":"controlled","context":"one","text":"One"}
	check("first row starts hold","displayed",n.submit("s",d,0))
	n.submit("s",d.merged({"context":"two","text":"Two"},true),0)
	check("rows accumulate immediately",["One","Two"],n.rows())
	n.advance(1.5); check("row is halfway off screen",true,is_equal_approx(n.scroll_fraction(),0.5))
	n.advance(2.1); check("first row is released","two",n.current.context)
	n.advance(3.1); check("last row is released",{},n.current)
	n.retire("s"); n.bind("s",policy)
	for i in 8: n.submit("s",d.merged({"context":str(i)},true),0)
	n.advance(0.75)
	check("backlog accelerates beyond seven rows",true,n.scroll_fraction() > 0.3)
	var split := preload("res://scripts/ui/hud_notices.gd").new(); split.bind("s",policy)
	for i in 8: split.submit("s",d.merged({"context":str(i)},true),0)
	for step in range(1,76): split.advance(step/100.0)
	check("scrolling is frame-rate independent",true,is_equal_approx(n.timer,split.timer))
	n.retire("s"); var bounded := policy.duplicate(true); bounded.capacity = 2; n.bind("s",bounded)
	for i in 4: n.submit("s",d.merged({"context":str(i)},true),0)
	check("saturation discards oldest waiting row",["2","3"],n.queued.map(func(v: Dictionary): return v.context))
	check("same semantic outcome merges","merged",n.submit("s",d.merged({"context":"3"},true),0.1))
	check("merge does not extend relevance",30.0,n.queued[-1].queue_until)
	n.submit("s",{"key":"mid","context":"a","text":"A","channel":"announcement","group":"g","supersedes":"g"},0.2)
	n.submit("s",{"key":"mid","context":"b","text":"B","channel":"announcement","group":"g","supersedes":"g"},0.3)
	check("explicit current mid-screen replacement","B",n.announcement.text)
	n.advance(60); check("all hidden UI work expires",true,n.current.is_empty() and n.queued.is_empty() and n.announcement.is_empty())
	n.retire("s"); check("retirement releases timing",-1.0,n._last_time)
	check("stale callbacks cannot add rows","stale",n.submit("s",d,61))
	var speech := {"key":"encounter.pacified","context":"language-1","text":"Pacified Thief using Streetwise skill.","hold_scale":5.0}
	n.bind("s",policy)
	n.submit("s",d,0); n.submit("s",speech,0.5)
	n.advance(5.5)
	check("arrival during hold resets to five seconds",[0.0,["One",speech.text]],[n.timer,n.rows()])
	n.advance(6.5)
	check("one second scroll then next row",[[speech.text],0.0],[n.rows(),n.timer])
	n.retire("s"); n.bind("s",policy)
	n.submit("s",d,0); n.submit("s",speech,1.5)
	check("arrival during scroll preserves outgoing row",0.5,n.scroll_fraction())
	n.advance(2)
	check("remaining four seconds of the deferred delay",[[speech.text],4.0],[n.rows(),n.timer])
	n.advance(7); check("deferred row released",[],n.rows())
	n.submit("s",speech,8)
	check("one outcome merges","merged",n.submit("s",speech,8.1))
	check("distinct identical success queues","queued",n.submit("s",speech.merged({"context":"language-2"},true),8.1))
	check("no new relevance on merge",[speech.text+" x2",speech.text],n.rows())
	n.retire("s"); n.bind("s",policy)
	n.submit("s",{"key":"magic.ready","context":"ready","text":"Aim","aim":true,"hold_scale":0.4},0)
	n.submit("s",speech,0.9)
	n.clear_aim(0.9)
	check("cancel scrolling aim retains the new result",[[speech.text],4.5],[n.rows(),n.timer])
	n.advance(6.4)
	check("promoted result scrolls away once",[],n.rows())
	n.retire("s"); n.bind("s",policy)
	n.submit("s",d,0); n.submit("s",speech,0)
	var queue: Array = n.queued
	var shorter := policy.duplicate(true)
	shorter.queued_seconds = 0.2
	n.bind("s",shorter)
	n.submit("s",d.merged({"context":"late","text":"Late"},true),0.1)
	n.advance(0.4)
	check("only the shorter waiting deadline expired",["One",speech.text],n.rows())
	check("preserve queue storage through expiry",true,is_same(queue,n.queued))

func facts(health: int, maximum := 100) -> Dictionary:
	return {"current":{"health":health,"fatigue":100,"magicka":100},"maximum":{"health":maximum,"fatigue":100,"magicka":100}}
func animation_cases(policy: Dictionary) -> void:
	var a := preload("res://scripts/ui/vital_animation.gd").new()
	a.observe(facts(100),policy)
	var full: Dictionary = a.projection()
	a.observe(facts(40),policy)
	var loss: Dictionary = a.projection()
	check("prior packet stays immutable during loss",true,full.is_read_only() and full.health.is_read_only() and full.health.fill==1.0 and not is_same(full,loss))
	check("loss changes main reserve immediately",true,is_equal_approx(a.states.health.fill,0.4))
	check("loss keeps only a temporary previous-level trail",1.0,a.states.health.loss)
	a.advance(0.5,policy)
	check("loss hold keeps its layers",true,is_same(loss,a.projection()))
	a.advance(0.2,policy)
	check("active interpolation replaces the visible snapshot",true,is_equal_approx(a.projection().health.loss,0.7) and loss.health.loss==1.0)
	check("loss interpolation has the DFU midpoint",true,is_equal_approx(a.states.health.loss,0.7))
	a.advance(0.2,policy)
	check("loss trail ends at current reserve",true,is_equal_approx(a.states.health.loss,0.4) and not a.states.health.active)
	a.observe(facts(80),policy)
	check("gain highlights current target immediately",true,is_equal_approx(a.states.health.gain,0.8))
	check("gain leaves main fill briefly at old value",true,is_equal_approx(a.states.health.fill,0.4))
	a.advance(0.6,policy); a.observe(facts(60),policy)
	check("interrupted interpolation uses short hold",-0.25,a.states.health.elapsed)
	a.advance(10,policy)
	check("unfinished animation metadata is released",false,a.states.health.has("elapsed"))
	a.observe(facts(0,0),policy); check("zero maximum clears every layer",{"fill":0.0,"loss":0.0,"gain":0.0},a.projection().health)
	a.observe(facts(100),policy); a.observe(facts(50),policy)
	var disabled := policy.merged({"enabled":false},true)
	a.observe(facts(50),disabled)
	var fixed: Dictionary = a.projection()
	check("disable snaps an active trail",{"fill":0.5,"loss":0.5,"gain":0.5},fixed.health)
	a.observe(facts(50),disabled); a.advance(1,disabled)
	check("disabled animation also reuses settled layers",true,is_same(fixed,a.projection()))
	a.clear(); check("animation retirement retains no actor facts",{},a.states)
	check("retirement leaves no cached projection",{},a.projection())

func reserve_captures() -> void:
	var hud: Control = h.shell.gameplay_hud
	var scope: String = h.core.snapshot().session
	var hold: int = h.core.gates.acquire("dfu-reserve-capture",scope,["simulation"])
	# Settle already-performed owner work before comparing a presentation-only interval.
	await h.present_frames()
	var pools: Dictionary = h.core.actors.vital_projection(scope,h.core.player_actor).current
	hud.set_process(false)
	var packet: Dictionary = hud.canvas.model.duplicate(true)
	packet.routine_rows = ["Controlled reserve animation — no CHAR mutation"]
	packet.announcement = ""
	var a := preload("res://scripts/ui/vital_animation.gd").new()
	a.observe(facts(100),hud.profile.vitals_animation); a.observe(facts(45),hud.profile.vitals_animation)
	packet.vitals.current.health = 45; packet.vitals.maximum.health = 100
	packet.vital_layers = a.projection(); hud.canvas.present(packet)
	if DisplayServer.get_name() != "headless": await h.capture(h.host,"dfu-reserve-loss")
	a.advance(1,hud.profile.vitals_animation); packet.vital_layers = a.projection(); hud.canvas.present(packet)
	if DisplayServer.get_name() != "headless":
		await h.capture(h.host,"dfu-reserve-settled")
		var target := SubViewport.new(); target.size = Vector2i(h.host.get_viewport_rect().size); target.disable_3d = true; target.transparent_bg = true
		target.render_target_update_mode = SubViewport.UPDATE_ALWAYS; target.use_hdr_2d = false
		h.host.add_child(target)
		var canvas := preload("res://scripts/ui/minimal_hud_canvas.gd").new(); target.add_child(canvas); canvas.present(packet)
		await h.present_frames(); RenderingServer.force_draw(false)
		var image := target.get_texture().get_image()
		var rect: Rect2 = canvas.geometry.vitals
		check("missing reserve pixels are transparent",0.0,image.get_pixelv(Vector2i(rect.position+Vector2(1,2))).a)
		check("current reserve still draws",true,image.get_pixelv(Vector2i(rect.end-Vector2(2,2))).a > 0.9)
		target.free()
	a.observe(facts(85),hud.profile.vitals_animation); packet.vital_layers = a.projection(); packet.vitals.current.health = 85; hud.canvas.present(packet)
	if DisplayServer.get_name() != "headless": await h.capture(h.host,"dfu-reserve-gain")
	check("controlled animation never changes owner pools",pools,h.core.actors.vital_projection(scope,h.core.player_actor).current)
	hud.set_process(true); hud._last_packet.clear(); h.core.gates.release(hold,"dfu-reserve-capture")
	await h.present_frames()

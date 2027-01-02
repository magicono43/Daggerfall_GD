extends "res://tests/map_cases.gd"
## Short created-player route. Keep readbacks off the timed path.
var marks := {}
var started := 0
var last_draw := 0
var worst := 0
var debits := []
var finishes := []
var progress := []
var frames := {}
var phases := {}
var visual := false
var show_progress := false
var original_size := Vector2i.ZERO

func _record(h, tag: String, replace := false) -> void:
	if not visual or (not replace and frames.has(tag)): return
	var shell: RefCounted = h.shell
	var cover: ColorRect = shell._arrival_cover
	var frame: Image = h.host.get_viewport().get_texture().get_image()
	frames[tag] = frame
	phases[tag] = [h.core.travel.phase(),cover.color.a if is_instance_valid(cover) else 0.0,
		h.core.gates.gameplay_input(),h.core.gates.blocked("save"),is_instance_valid(shell._travel_label),
		frame.get_size(),Input.mouse_mode,Engine.get_process_frames()]

func _verify_draws(h, skipped: bool) -> void:
	h.observations.draws = phases
	for tag in frames:
		var frame: Image = frames[tag]
		h.check(tag+" draw saved",true,not frame.is_empty() and frame.save_png(h.sandbox.path_join(tag+".png"))==OK)
		if tag in ["opaque","preparing","last","exposed"]:
			h.check(tag+" hidden pointer",Input.MOUSE_MODE_HIDDEN,phases[tag][6])
		if tag in ["opaque","preparing","last"] and not show_progress:
			var black := Image.create(frame.get_width(),frame.get_height(),false,frame.get_format())
			black.fill(Color.BLACK)
			h.check(tag+" completely black",true,frame.get_data()==black.get_data() and not phases[tag][4])
	for tag in ["opaque","preparing","last","exposed","control"]:
		h.check(tag+" observed",true,phases.has(tag))
		if phases.has(tag):
			h.check(tag+" gates",true,phases[tag][2]==(tag=="control") and phases[tag][3]==(tag!="control"))
	h.check("zero drawn only for countdown",not skipped,frames.has("zero"))
	if h.travel_review=="play":
		h.check("covered resize",true,phases.has("opaque") and phases.has("last") and phases.opaque[5]!=phases.last[5])
	if show_progress: h.check("loose presentation wins",true,"Entering Burgley..." in progress and phases.get("preparing",[]).size()>4 and phases.preparing[4])
	else: h.check("no hidden progress",true,progress.is_empty())
	frames.clear()

func stamp(tag: String) -> void:
	if not marks.has(tag): marks[tag] = Time.get_ticks_usec()-started

func _drawn(h) -> void:
	var now := Time.get_ticks_usec()
	worst = maxi(worst,now-last_draw)
	last_draw = now
	var t: RefCounted = h.core.travel
	if not t.active():
		if not finishes.is_empty() and h.core.gates.gameplay_input():
			stamp("control")
			_record(h,"control")
		elif h.shell.place_map.active() and h.shell.place_map.dialog.trip.labels[2].text=="0":
			stamp("zero")
			_record(h,"zero")
		return
	var label: Label = h.shell._travel_label
	if is_instance_valid(label) and (progress.is_empty() or progress.back()!=label.text): progress.append(label.text)
	var opaque: bool = h.shell._arrival_cover.color.a==1.0
	stamp("opaque" if opaque else "exposed")
	if not visual: return
	if not opaque:
		_record(h,"exposed")
		return
	_record(h,"opaque")
	if t.phase()=="placement": _record(h,"preparing")
	_record(h,"last",true)

func _find_burgley(h,v: Control) -> bool:
	await press(h,KEY_F)
	if not is_instance_valid(v.dialog.editor): return false
	for letter in "Burgley":
		for down in [true,false]:
			var key := InputEventKey.new()
			key.keycode = letter.to_upper().unicode_at(0)
			key.physical_keycode = key.keycode
			key.unicode = letter.unicode_at(0)
			key.pressed = down
			h.host.get_viewport().push_input(key)
	await h.frames(2)
	h.check("typed destination","Burgley",v.dialog.editor.text)
	await press(h,KEY_ENTER)
	if v.dialog.kind=="choices": await press(h,KEY_ENTER)
	if not await accept_target(h): return false
	h.check("exact street quote",BURG,v.dialog.token.get("site"))
	return h.result().ok

func run(h,course) -> void:
	var c: RefCounted = h.core
	var t: RefCounted = c.travel
	var v: Control = h.shell.place_map
	var funds: int = course.funds(c)
	visual = h.rendered and h.travel_review!="cost"
	show_progress = h.travel_review=="loose"
	var installed: bool = h.travel_review=="installed"
	var modified := installed or show_progress
	var minutes := 1010 if modified else 208
	var price := 9 if modified else 5
	var begin := KEY_G if installed else (KEY_H if show_progress else KEY_B)
	original_size = h.host.get_window().size
	h.observations.review = {"mode":h.travel_review,"marks_us":marks,"progress":progress,"funds":funds,
		"weather":c.climate.view.duplicate(true),"size":h.host.size,"adapter":RenderingServer.get_video_adapter_name()}
	var report: Dictionary = h.observations.review
	if not await _open(h,KEY_M,"world"): return
	if not await _find_burgley(h,v): return
	report.open_us = h.observations.first_quote_us
	report.toggles = []
	var q: Dictionary = v.dialog.token
	h.check("paid quote",true,q.minutes==minutes and q.gold==price and q.funds==funds)
	h.check("resolved presentation",true,v.settings.trip_details==installed and v.settings.trip_progress==show_progress and v.settings.trip_sun_warning==installed and int(v.settings.trip_tick_ms)==(80 if installed else (0 if show_progress else 50)) and int(v.settings.trip_keys.begin)==begin)
	h.check("initial focus and visible controls",true,v.dialog.trip.controls.exit.has_focus() and v.dialog.entries.size()==(9 if installed else 8))
	if modified:
		var registry: RefCounted = v.providers.definitions
		var ticket: int = registry.content_ticket()
		var row: Dictionary = registry.query("loc.automap","profiles","default").record
		h.check("winning presentation source","roads" if installed else "@loose",row.fields.places.provider)
		h.check("locked publication",true,registry.prepare(h.host.controller.mods,false).get("kind")=="locked" and ticket==registry.content_ticket())
		h.check("moved Begin or whole-field reset",221 if installed else 222,int(v.dialog.trip.controls.begin.position.x))
		h.check("same authorized wait and tender",true,q.wait==850 and q.tender=="carried" and q.slots==1 and q.rate==9)
		h.key(KEY_B,true)
		h.key(KEY_B,false)
		h.check("old shortcut inert",true,v.active() and not t.active() and not v.dialog.trip.counting())
		if not h.result().ok: return
		if installed:
			var panel: Control = v.dialog.trip
			h.check("package card",true,panel.details.is_visible_in_tree() and panel.details.text.contains("1010 minutes") and panel.details.text.contains("850 minutes"))
			await capture(h,"details")
			var effect: Dictionary = course._poison(h,c)
			if effect.is_empty(): return
			effect.knowledge = "identified"
			c.conditions._publish(c.player_actor)
			var traits: Dictionary = c.timed_effects.career._traits
			var saved := traits.duplicate()
			traits.sun = true
			await press(h,KEY_S)
			panel.scroll.grab_focus()
			await press(h,KEY_DOWN)
			h.check("details scroll",true,panel.scroll.scroll_vertical>0)
			await capture(h,"risks")
			await click(h,panel.controls.begin,Vector2(0.5,0.5))
			h.check("both risks require consent",true,panel.modal=="warning" and v.dialog.token.sun and v.dialog.token.ill and v.dialog.entries[0].has_focus())
			if not h.result().ok: return
			var label: Label = panel.pane.get_child(0).get_child(0).get_child(0)
			h.check("both risks visible",true,label.text.contains(v.text.sun) and label.text.contains(course.LOCAL_WARNING))
			await capture(h,"both")
			await press(h,KEY_N)
			traits.clear()
			traits.merge(saved)
			c.conditions._states.erase(c.player_actor)
			c.conditions._publish(c.player_actor)
			await press(h,KEY_S)
			h.check("decline restores setup",true,panel.modal.is_empty() and course.funds(c)==funds and not t.active())
		else: h.check("card omitted by loose winner",true,v.dialog.trip.details==null)
	if not h.result().ok: return
	var rev: int = t._serial
	var then := Time.get_ticks_usec()
	var peak := 0
	for i in 30:
		var at := Time.get_ticks_usec()
		await h.host.get_tree().process_frame
		peak = maxi(peak,Time.get_ticks_usec()-at)
	report.idle = [Time.get_ticks_usec()-then,peak,t._serial-rev]
	h.check("no idle quotes",rev,t._serial)
	for key in [KEY_S,KEY_N,KEY_N,KEY_S]:
		then = Time.get_ticks_usec()
		h.key(key,true)
		report.toggles.append([Time.get_ticks_usec()-then,v.dialog.token.minutes,v.dialog.token.gold])
		h.key(key,false)
		await h.frames(2)
	h.check("free choice", [943 if modified else 121,0],report.toggles[1].slice(1))
	await press(h,KEY_E)
	h.check("clean return",true,v.active() and v.dialog.layer.is_empty() and t._draft.is_empty() and course.funds(c)==funds)
	if not h.result().ok or not await _find_burgley(h,v): return
	report.reopen_us = h.observations.first_quote_us
	if visual:
		await capture(h,"quote-focus")
		await click(h,v.dialog.trip.controls.foot)
		await capture(h,"quote")
		h.check("foot stays selected",true,v.dialog.token.minutes==minutes and v.dialog.trip.modal.is_empty())
	var clock: int = c.calendar.committed_ms(v.scope)
	t.departed.connect(func(event): stamp("paid"); debits.append(event))
	t.finished.connect(func(event): stamp("finished"); finishes.append(event))
	started = Time.get_ticks_usec()
	last_draw = started
	if h.rendered: RenderingServer.frame_post_draw.connect(_drawn.bind(h))
	h.key(begin,true)
	h.shell.deliver_input()
	stamp("handler")
	h.key(begin,false)
	h.check("optional immediate transition",show_progress,t.active())
	var resized := false
	for i in 540:
		if t.failed() or not finishes.is_empty(): break
		if t.active(): stamp(t.phase())
		if visual and h.travel_review=="play" and not resized and marks.has("opaque"):
			resized = true
			h.host.get_window().size = original_size-Vector2i(96,54)
		await h.frames(1)
	stamp("release")
	h.check("one paid arrival",true,debits.size()==1 and finishes.size()==1 and finishes[0].get("site")==BURG and course.funds(c)==funds-price and c.gates.gameplay_input())
	if h.result().ok:
		h.check("travel time",minutes*60000,finishes[0].elapsed)
		h.check("no other advance",clock+minutes*60000,c.calendar.committed_ms(c.gates.session))
		var start: Vector3 = course.towns._position(h)
		h.key(KEY_W,true)
		for step in 60:
			await h.frames(1)
			var offset: Vector3 = course.towns._position(h)-start
			if Vector2(offset.x,offset.z).length()>0.01:
				stamp("movement")
				break
		h.key(KEY_W,false)
		await h.frames(3)
		h.check("walk at arrival",true,marks.has("movement"))
	if h.rendered: RenderingServer.frame_post_draw.disconnect(_drawn.bind(h))
	if visual: _verify_draws(h,show_progress)
	if resized: h.host.get_window().size = original_size
	h.check("presentation released",true,not is_instance_valid(h.shell._travel_label) and not is_instance_valid(h.shell._arrival_cover) and not v.active() and v.settings.is_empty())
	report.worst_us = worst
	report.events = [debits,finishes]

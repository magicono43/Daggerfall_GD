extends RefCounted
## The sheet keeps navigation and art. CHAR owns the prepared roll and edits.
var _sheet: WeakRef
var controls := {}
var allocation := {}
var _status: Label

func _init(sheet: Control) -> void: _sheet = weakref(sheet)

func opening(safety: Dictionary) -> void:
	var v: Control = _sheet.get_ref()
	if v.model.facts.pending == 0: return
	if not safety.ok:
		progress(safety.reason)
		return
	var read: Dictionary = v.shell.core.actors.level_projection(v.scope,v.model.actor)
	if read.ok and read.view.automatic: claim(read.view.actual+1)
	else: progress()

func _button(parent: Control, id: String, label: String, width: float, callback: Callable) -> Button:
	var v: Control = _sheet.get_ref()
	var b := Button.new()
	b.custom_minimum_size = Vector2(width,12)
	b.clip_text = true; b.text = label; b.tooltip_text = label
	b.add_theme_font_override("font",v.shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font))
	b.add_theme_font_size_override("font_size",7)
	b.add_theme_color_override("font_color",Color("fff28a"))
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("432e22") if state == "normal" else Color("785134") if state == "hover" else Color("35261d") if state == "pressed" else Color.TRANSPARENT
		box.border_color = Color("ffe478") if state == "focus" else Color("ae8b58")
		box.set_border_width_all(0 if state == "focus" and not v._navigation else 1)
		b.add_theme_stylebox_override(state,box)
	parent.add_child(b); v._popup_buttons.append(b); controls[id] = b
	var generation: int = v._popup_generation
	b.pressed.connect(func():
		if v.active() and generation == v._popup_generation and not b.disabled and not v.shell.core.busy() and v.shell.quit_phase.is_empty():
			v.click()
			callback.call())
	return b

func _finish(width: float, focus := "") -> void:
	var v: Control = _sheet.get_ref()
	v.fit_popup(width)
	var enabled: Array = v._popup_buttons.filter(func(b): return not b.disabled)
	if enabled.is_empty(): return
	for i in enabled.size():
		var b: Button = enabled[i]
		b.focus_next = enabled[(i+1)%enabled.size()].get_path()
		b.focus_previous = enabled[(i+enabled.size()-1)%enabled.size()].get_path()
		b.focus_neighbor_top = b.focus_previous; b.focus_neighbor_bottom = b.focus_next
		b.focus_neighbor_left = b.focus_previous; b.focus_neighbor_right = b.focus_next
	var first: Button = controls.get(focus,enabled[0])
	if first.disabled: first = enabled[0]
	first.call_deferred("grab_focus")

func progress(reason := "") -> void:
	var v: Control = _sheet.get_ref()
	var read: Dictionary = v.shell.core.actors.level_projection(v.scope,v.model.actor)
	if not read.ok: v.popup(read.reason); return
	var p: Dictionary = read.view
	var lines := PackedStringArray(["%s %d    |    %s %d" % [v.text("level"),p.actual,v.message_text("pending"),p.pending],
		"Toward level %d     %.1f%%     %d points left" % [p.next_level,100.0*p.progress/p.step,p.remaining],
		"Starting sum %d    Current %d    Target %d" % [p.baseline,p.sum,p.target],
		"Offset %d    Step %d" % [p.offset,p.step]])
	for tier: String in p.selected:
		var names := PackedStringArray()
		for id in p.selected[tier]: names.append(v.model.skill_labels.get(id,{}).get("label",id.capitalize()))
		if not names.is_empty(): lines.append(tier.capitalize()+"   "+", ".join(names))
	lines.append("Live skill gains" if p.mode == "live-ranked-v1" else "Check after more than %d minutes on rest" % p.interval)
	if not reason.is_empty(): lines.append(reason)
	v.popup("\n".join(lines),"progress")
	controls = {}
	var list: Control = v._scroll.get_child(0)
	if p.pending > 0: _button(list,"claim",v.phrase("reward.claim","Claim Reward"),160,claim.bind(p.actual+1))
	_button(list,"requirements",v.message_text("level"),160,requirements)
	_button(list,"close",v.phrase("reward.back","Back"),160,v.dismiss)
	_finish(250)

func requirements() -> void:
	var v: Control = _sheet.get_ref()
	var read: Dictionary = v.shell.core.actors.level_projection(v.scope,v.model.actor)
	if not read.ok: v.popup(read.reason); return
	var p: Dictionary = read.view
	var lines := PackedStringArray(["Skill requirements at level %d" % p.actual,
		"Career %s    Reflex %s" % [String.num(p.career/65536.0,8),String.num(p.reflex/65536.0,8)],
		"Growth %s    Scale %s    Mastery %d" % [String.num(p.growth/1000.0,3),String.num(p.scale/1000.0,3),p.mastery]])
	if p.restricted_at >= 0: lines.append("After Primary mastery, gains stop at %d" % p.restricted_at)
	lines.append("Carryover, up to %d per check" % p.max_gains if p.carryover else "Reset on qualification, one gain per check")
	lines.append("Blocked gains consume practice" if p.consume_blocked else "Blocked gains keep practice")
	lines.append("Permanent / cap, factor, threshold, raw uses needed")
	for id: String in p.requirements:
		var cost: Dictionary = p.requirements[id]
		var name: String = v.model.skill_labels.get(id,{}).get("label",id.capitalize())
		lines.append("%s   %d/%d   x%d   %d   %d%s" % [name,cost.permanent,cost.cap,cost.factor,cost.threshold,cost.raw," (over practice cap)" if not cost.reachable else ""])
	v.popup("\n".join(lines),"requirements")
	controls = {}
	_button(v._scroll.get_child(0),"back",v.phrase("reward.back","Back"),160,progress)
	v.fit_popup(254)
	v._scroll.call_deferred("grab_focus")

func claim(level: int) -> void:
	var v: Control = _sheet.get_ref()
	if v.shell.ground != null: v.shell.ground.retry_activity()
	var result: Dictionary = v.shell.core.actors.rewards.begin(v.scope,v.layer,level)
	if not result.ok: progress(result.reason); return
	allocation = result
	draw()

func _row(list: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_child(row)
	return row

func _cell(row: Control, value: String, width: int, highlight := false) -> Label:
	var v: Control = _sheet.get_ref()
	var label: Label = v.ink(row,value,Rect2(0,0,width,10))
	label.custom_minimum_size = Vector2(width,10)
	label.tooltip_text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if highlight: label.add_theme_color_override("font_color",Color("91ff88"))
	return label

func draw(focus := "") -> void:
	var v: Control = _sheet.get_ref()
	var d := allocation
	var title := "Level %d reward     +%d maximum health" % [d.claim.level,d.gain]
	var detail := "%d of %d points left" % [d.remaining,d.pool]
	if d.capped and d.remaining > 0: detail = "All attributes capped. %d points unusable." % d.remaining
	if d.conflict: detail = "Attributes changed. Restart edits with the same rolls."
	v.popup(title+"\n"+detail,"allocation")
	controls = {}
	var list: Control = v._scroll.get_child(0)
	var width := mini(244,int(v.model.details.layout.maximum_width-2*v.model.details.layout.padding)-10)
	var header := _row(list)
	_cell(header,"Attribute",width-136); _cell(header,"Start",40); _cell(header,"Working",50); _cell(header,"Edit",36)
	for id: String in v.model.profile.attributes:
		var row := _row(list)
		var name: String = v.phrase("detail."+id+".title",v.model.details.attributes[id].title)
		_cell(row,name,width-136)
		_cell(row,str(d.start[id]),40)
		_cell(row,str(d.working[id]),50,d.start[id] != d.working[id])
		var minus := _button(row,"refund/"+id,"-",17,change.bind("refund",id))
		var plus := _button(row,"spend/"+id,"+",17,change.bind("spend",id))
		minus.disabled = d.conflict or d.working[id] <= d.start[id]
		plus.disabled = d.conflict or d.remaining == 0 or d.working[id] >= d.caps[id]
		plus.tooltip_text = "Raise "+name+" (max %d)" % d.caps[id]
		minus.tooltip_text = "Refund one point of "+name
	_status = v.ink(list,"",Rect2(0,0,width,8),true)
	_status.visible = false
	var footer := _row(list)
	if d.conflict:
		_button(footer,"reconcile","Restart edits",120,change.bind("reconcile"))
	elif d.remaining > 0 and d.capped:
		_button(footer,"discard","Discard %d and confirm" % d.remaining,135,change.bind("discard"))
	else:
		var confirm := _button(footer,"confirm",v.phrase("reward.confirm","Confirm"),96,change.bind("confirm"))
		confirm.disabled = d.remaining > 0
	if d.defer: _button(footer,"defer",v.phrase("reward.defer","Later"),45,change.bind("defer"))
	_finish(width,focus)

func change(action: String, attribute := "") -> void:
	var v: Control = _sheet.get_ref()
	var result: Dictionary = v.shell.core.actors.rewards.request(allocation.ticket,action,attribute)
	if not result.ok:
		_status.text = result.get("reason","Unable to allocate. Try again.")
		_status.visible = true
		v.fit_popup(244)
		return
	if result.has("ticket"):
		allocation = result
		draw(action+"/"+attribute)
		return
	allocation = {}
	v.dismiss()
	var read: Dictionary = preload("res://scripts/ui/character_sheet_model.gd").read(v.shell)
	if read.ok:
		v.model = read
		v._focus = "level"
		v.rebuild()
	if result.get("confirmed",false):
		progress("Level %d earned. Maximum health increased by %d." % [result.level,result.gain])

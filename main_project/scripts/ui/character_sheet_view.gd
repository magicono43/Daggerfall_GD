extends Control
## Full-screen inspection. Owner projections are the only source of actor facts.
const Sheet = preload("res://scripts/ui/character_sheet_model.gd")
const SkillOrder = preload("res://scripts/data/actor_baseline.gd")
const TARGETS = preload("res://scripts/ui/character_sheet_views.gd").TARGETS

# Ink ignores the mouse. Check for overflow on the actual hit target, using
# the current value even when vitals or the player's name have changed.
class SheetButton:
	extends Button
	var value_label: Label
	func clipped(label: Label) -> bool:
		if label.get_line_count() * label.get_line_height() > label.size.y: return true
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF: return false
		return label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x > label.size.x
	func _get_tooltip(_at: Vector2) -> String:
		if is_instance_valid(value_label) and clipped(value_label): return value_label.text
		if not tooltip_text.is_empty(): return tooltip_text
		for child in get_children():
			if child is Label and clipped(child): return get_meta("accessible_label")
		return ""

var progression := preload("res://scripts/ui/character_progression.gd").new(self)
var shell: RefCounted
var layer := ""
var scope := ""
var model := {}
var buttons := {}
var _canvas: Control
var _popup: Control
var _edit: LineEdit
var _scroll: ScrollContainer
var _texture: Texture2D
var _values := {}
var _attributes := {}
var _down := {}
var _history_key := ""
var _size := Vector2.ZERO
var _scale := -1.0
var _foreground := false
var _navigation := false
var _focus := "name"
var _popup_kind := ""
var _popup_generation := 0
var _popup_buttons: Array[Button] = []
var _generation := 0
var _name_revision := 0
var _poll := 0.0
func bind(game_shell: RefCounted) -> void: shell = game_shell
func capabilities() -> Dictionary: return {"contract":"character-sheet-view-v1","targets":TARGETS}
func _ready() -> void:
	name = "CharacterSheet"; z_index = 20; mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hide()
	shell.core.retiring.connect(retire)
func active() -> bool: return not layer.is_empty() and shell.windows.top().get("id") == layer
func text(key: String) -> String:
	return phrase("label."+key,model.profile.labels.get(key,model.profile.messages.get(key,key)))
func message_text(key: String) -> String: return phrase("message."+key,model.profile.messages.get(key,key))
func phrase(key: String, fallback: String, values := {}) -> String:
	var read: Dictionary = preload("res://scripts/data/text_catalog.gd").lookup(shell.core.actors.definitions,"character",key,shell.host.controller.providers.presentation.locale)
	var literal: String = fallback if values.is_empty() else preload("res://scripts/session/status_info.gd").interpolate(fallback,values)
	if not read.ok or (read.get("resolved_locale") == "en" and str(read.get("winner",{}).get("provider","")).begins_with("@shipped/")): return literal
	var translated: String = preload("res://scripts/save/presentation.gd").literal(read.tokens,values)
	return literal if translated.is_empty() else translated
func detail_text(key: String, values := {}) -> String:
	return phrase("detail."+key,model.details.templates[key],values)
func open() -> Dictionary:
	if not layer.is_empty() or not shell.windows.top().is_empty() or not shell.core.gates.gameplay_input(): return {"ok":false,"kind":"busy"}
	if shell.host.controller.providers.character_art == null or shell.host.controller.providers.creation_art == null: return {"ok":false,"reason":"Character Sheet art is unavailable."}
	var read: Dictionary = Sheet.read(shell)
	if not read.ok: return read
	var art: Dictionary = shell.host.controller.providers.character_art.resolve("character.frame")
	if not art.ok: return {"ok":false,"reason":"Required character artwork is unavailable."}
	var safety := {"ok":true}
	if read.facts.pending > 0:
		if shell.ground != null: shell.ground.retry_activity()
		safety = shell.core.actors.rewards.safety(read.session)
	var opened: Dictionary = shell.windows.open("character-sheet",read.session,{"hide_hud":true})
	if opened.kind != "applied": return {"ok":false,"kind":opened.kind}
	layer = opened.id; scope = read.session; model = read; _texture = art.texture
	_down.clear(); _navigation = false; _foreground = false; show(); rebuild()
	progression.opening(safety)
	return {"ok":true}
func close() -> void:
	_close_sheet(true)
func _close_sheet(acknowledge_gains: bool) -> void:
	if not active() or shell.core.actors.rewards.owns(layer): return
	if shell.windows.close(layer,true).kind != "applied": return
	if acknowledge_gains and not model.facts.recent_skills.is_empty():
		shell.core.actors.acknowledge_skill_gains(scope,model.actor,model.content)
	clear(); shell.action_input.native_handoff(); shell.schedule_render()
func clear() -> void:
	progression.clear()
	layer = ""; scope = ""; model.clear(); buttons.clear(); _values.clear(); _attributes.clear(); _down.clear(); _history_key = ""; _texture = null; hide()
	if is_instance_valid(_canvas): _canvas.hide(); _canvas.queue_free()
	_canvas = null; _popup = null; _edit = null; _scroll = null; _popup_kind = ""
	_popup_generation += 1; _popup_buttons.clear()
func retire(session: String) -> void:
	if session == scope: clear()
func back() -> void:
	if _popup_kind == "reward-notice": dismiss(); return
	if shell.core.actors.rewards.owns(layer): return
	if _popup_kind == "requirements": progression.progress(); return
	if is_instance_valid(_popup): dismiss()
	else: close()
func click() -> void: shell.host.controller.providers.creation_art.play_dialog_click(shell.host)
func ink(parent: Control, value: String, rect: Rect2, wrapped := false) -> Label:
	var node := Label.new()
	if wrapped: node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.clip_text = true
	var rendered := value
	var font: Font = shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font)
	for i in value.length():
		if value.unicode_at(i) not in [10,13,32] and not font.has_char(value.unicode_at(i)):
			var localized: Dictionary = shell.host.controller.providers.presentation.literal(value,"small-ui")
			rendered = localized.text; font = localized.font; break
	node.add_theme_font_override("font",font); node.add_theme_font_size_override("font_size",7)
	node.add_theme_color_override("font_color",Color("f3ef2c")); node.add_theme_color_override("font_shadow_color",Color("5d4d0c"))
	node.add_theme_constant_override("shadow_offset_x",1); node.add_theme_constant_override("shadow_offset_y",1); node.add_theme_constant_override("line_spacing",0)
	# Resolve font metrics before assigning text and geometry: otherwise the
	# default 16px font can permanently enlarge a classic 8px caption surface.
	node.text = rendered; node.position = rect.position; node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node); node.size = rect.size; return node
func control(id: String, rect: Rect2, callback: Callable) -> Button:
	var node := SheetButton.new(); node.position = rect.position; node.size = rect.size
	node.add_theme_font_size_override("font_size",7)
	node.clip_contents = true
	if id.begins_with("attribute/"):
		var attribute := id.trim_prefix("attribute/")
		var title := phrase("detail."+attribute+".title",model.details.attributes[attribute].title)
		node.set_meta("accessible_label",title)
		node.tooltip_text = title # Expand the abbreviated heading.
	else:
		node.set_meta("accessible_label",text(id))
		node.tooltip_text = phrase("hint."+id,"")
		node.value_label = _values.get(id)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new(); style.bg_color = Color.TRANSPARENT
		if state == "focus": style.border_color = Color("c4b751"); style.set_border_width_all(1 if _navigation else 0)
		node.add_theme_stylebox_override(state,style)
	_canvas.add_child(node); buttons[id] = node
	var generation := _generation
	node.pressed.connect(func():
		if active() and generation == _generation and buttons.get(id) == node and not node.disabled and not is_instance_valid(_popup) and not shell.core.busy() and shell.quit_phase.is_empty():
			click(); callback.call())
	node.focus_entered.connect(func(): _focus = id)
	# Reapply after replacing native theme minimums; the original default
	# button font/style can otherwise leave an 8px classic hit region enlarged.
	node.size = rect.size
	return node
func rebuild() -> void:
	_generation += 1; buttons.clear(); _values.clear(); _attributes.clear(); _size = Vector2.ZERO; _scale = -1.0
	if is_instance_valid(_canvas): _canvas.hide(); _canvas.queue_free()
	_canvas = Control.new(); _canvas.size = Vector2(320,200); _canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(_canvas)
	var shade := ColorRect.new(); shade.color = Color.BLACK; shade.position = Vector2(-5000,-5000); shade.size = Vector2(10000,10000); _canvas.add_child(shade)
	var image := TextureRect.new(); image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; image.texture = _texture; image.size = Vector2(320,200); image.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(image)
	if model.pose.get("ok",false):
		var doll := TextureRect.new(); doll.name = "PaperDoll"; doll.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; doll.texture = model.pose.texture
		var r: Array = model.profile.doll; doll.position = Vector2(r[0],r[1]); doll.size = Vector2(r[2],r[3]); doll.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(doll)
	else: ink(_canvas,message_text("unknown"),Rect2(201,75,110,45),true)
	for id in model.profile.values:
		var r: Array = model.profile.values[id]
		# Font fallback metrics may exceed a classic row. Keep its glyphs in the
		# authored field even when the native Label minimum grows.
		var field := Control.new(); field.position = Vector2(r[0],r[1]); field.size = Vector2(r[2],r[3]); field.clip_contents = true; field.mouse_filter = Control.MOUSE_FILTER_IGNORE; _canvas.add_child(field)
		_values[id] = ink(field,model.values[id],Rect2(0,0,r[2],r[3]))
	for index in model.profile.attributes.size():
		var id: String = model.profile.attributes[index]; var r: Array = model.profile.attribute_rect
		var button := control("attribute/"+id,Rect2(r[0],r[1]+index*model.profile.attribute_step,r[2],r[3]),stat.bind("attributes",id))
		if id != preload("res://scripts/data/actor_baseline.gd").ATTRIBUTES[index] or not str(model.profile_fields.labels.provider).begins_with("@shipped/") or text("attribute."+id) != model.profile.labels["attribute."+id]:
			var cover := ColorRect.new(); cover.color = Color("56565b"); cover.size = Vector2(r[2],9); cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; button.add_child(cover)
			var heading := ink(button,text("attribute."+id),Rect2(0,0,r[2],8)); heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; heading.clip_text = true
		var value: Dictionary = model.facts.attributes[id]
		var label := ink(_canvas,str(value.live),Rect2(r[0],r[1]+11+index*model.profile.attribute_step,r[2],8)); label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.clip_text = true
		_attributes[id] = label
		if value.live != value.permanent: label.add_theme_color_override("font_color",Color("e34b45") if value.live < value.permanent else Color("71d467"))
	for id in model.profile.controls:
		var r: Array = model.profile.controls[id]; var button := control(id,Rect2(r[0],r[1],r[2],r[3]),activate.bind(id))
		# Custom captions must not leave the old baked caption beneath them.
		var caption: String = button.get_meta("accessible_label")
		if str(model.profile_fields.labels.provider).begins_with("@shipped/") and caption == model.profile.labels[id]: continue
		if id not in ["name","level","gold","health"]:
			var cover := ColorRect.new(); cover.color = Color("56565b"); cover.position = Vector2.ONE; cover.size = button.size-Vector2(2,2); cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; button.add_child(cover)
			var label := ink(button,caption,Rect2(1,0,button.size.x-2,button.size.y),true); label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; label.clip_text = true
		else:
			var value: Array = model.profile.values[id]
			var value_rect := Rect2(value[0],value[1],value[2],value[3])
			var width: float = button.size.x
			# Reserve inline space only for a value actually inside this row.
			# A separately positioned value cannot make the caption negative or
			# extend its backing beyond this control's own geometry.
			if value_rect.intersects(Rect2(button.position,button.size)) and value[0] > r[0]: width = clampf(value[0]-r[0]-1,0,button.size.x)
			var cover := ColorRect.new(); cover.color = Color("56565b"); cover.size = Vector2(width,r[3]); cover.mouse_filter = Control.MOUSE_FILTER_IGNORE; button.add_child(cover)
			var label := ink(button,caption+":",Rect2(0,0,width,r[3])); label.clip_text = true
	refresh()
	_focus_main.call_deferred(_generation)

func _focus_main(generation: int) -> void:
	# A reward can take focus in the same opening that builds the sheet.
	if generation != _generation or not active() or is_instance_valid(_popup) or progression.inline_active(): return
	if buttons.has(_focus): buttons[_focus].grab_focus()

func refresh() -> void:
	if layer.is_empty(): return
	var area := get_viewport_rect().size
	var scale_: float = shell.host.controller.providers.view_composition.effective_ui_scale()
	if area == _size and scale_ == _scale: return
	_size = area; _scale = scale_
	var fit := minf(area.x/320.0,area.y/240.0); var factor := minf(fit*scale_,fit)
	_canvas.scale = Vector2(factor,factor*1.2); _canvas.position = (area-Vector2(320,240)*factor)/2
func _process(delta: float) -> void:
	if layer.is_empty(): return
	var state: Dictionary = shell.core.snapshot()
	if state.session != scope or not state.ready or model.content != shell.core.actors.definitions.content_ticket():
		if active(): _close_sheet(false)
		else: retire(scope)
		return
	visible = active() and shell.quit_phase.is_empty() and not shell.core.busy()
	if visible and not _foreground:
		# A child can receive the key-up which belongs to our opener.
		_down.clear()
		_history_key = ""
		for v in shell.action_input.physical_down(): _down["%s:%d"%[v.kind,v.code]] = true
		if is_instance_valid(_popup):
			if _popup_kind == "rename": _edit.grab_focus()
			elif not _popup_buttons.is_empty():
				for b in _popup_buttons:
					if not b.disabled: b.grab_focus(); break
			else: _scroll.grab_focus()
		elif progression.inline_active():
			progression.restore_focus()
		else:
			var read: Dictionary = Sheet.read(shell)
			if read.ok: model = read; rebuild()
	_foreground = visible
	if not visible: return
	refresh()
	# The mandatory hold freezes simulation. Keep the proposed values in
	# place until an edit, confirmation, or teardown.
	if progression.inline_active(): return
	_poll += delta
	if _poll >= 0.25:
		_poll = 0
		var vitals: Dictionary = shell.core.actors.vital_projection(scope,model.actor)
		if vitals.ok:
			if vitals.revision != model.revision:
				var changed: Dictionary = shell.core.actors.sheet_projection(scope,model.actor)
				if changed.ok:
					model.facts = changed; model.revision = changed.revision; model.values.name = changed.identity.name; _values.name.text = changed.identity.name
					for id in _attributes:
						var stat: Dictionary = changed.attributes[id]
						_attributes[id].text = str(stat.live)
						_attributes[id].add_theme_color_override("font_color",Color("f3ef2c") if stat.live == stat.permanent else Color("e34b45") if stat.live < stat.permanent else Color("71d467"))
			for pool in ["health","fatigue"]:
				var divisor: int = model.facts.fatigue_scale if pool == "fatigue" else 1
				_values[pool].text = "%d/%d" % [vitals.current[pool]/divisor,vitals.maximum[pool]/divisor]
func activate(id: String) -> void:
	if id == "exit" and progression.inline_active():
		progression.confirm_exit()
		return
	if shell.core.actors.rewards.owns(layer): return
	match id:
		"exit": close()
		"name": rename_prompt()
		"health":
			var read: Dictionary = shell.core.status_info.query(shell.host.controller.providers.presentation.locale)
			popup(read.health if read.ok else message_text("unknown"))
		"log":
			_focus = "log"
			if not shell.core.quests.journal.open("active",self).ok and active(): popup(message_text("unknown"))
		"level": progression.progress()
		"gold": banking()
		"inventory":
			var opened: Dictionary = shell.open_inventory()
			if not opened.ok: popup(opened.get("reason",message_text("unknown")))
		"spellbook":
			var opened: Dictionary = shell.open_spellbook()
			if not opened.ok and active(): popup(opened.get("reason",message_text("unknown")))
		"primary","major","minor","miscellaneous": skills(id)
		"history":
			var read: Dictionary = shell.core.actors.history_specials(scope,model.actor)
			if not read.ok: popup(message_text("history")); return
			var ids: Array = read.traits.keys()
			ids.erase(read.racial)
			ids.sort_custom(func(a: String,b: String): return Sheet.special_order(read.traits[a]) < Sheet.special_order(read.traits[b]))
			if not read.racial.is_empty(): ids.append(read.racial)
			var lines := PackedStringArray()
			for key: String in ids:
				lines.append(phrase("trait."+key.replace("/","."),Sheet.special_label(read.traits[key])))
			if lines.is_empty(): open_history()
			else: popup("\n".join(lines),"history-specials")
		_: popup(message_text(id))
func stat(group: String, id: String) -> void:
	if group == "attributes" and progression.inline_active(): progression.select_attribute(id); return
	if group == "attributes": attribute_detail(id); return
	var value: Dictionary = model.facts[group][id]
	var title: String = model.skill_labels.get(id,{}).get("label",id.capitalize())
	popup(title+"\n"+message_text("permanent")+": "+str(value.permanent)+"\n"+message_text("effective")+": "+str(value.live)+("\n"+message_text("details") if value.live != value.permanent else ""))
func attribute_detail(id: String) -> void:
	var facts: Dictionary = shell.core.actors.sheet_projection(scope,model.actor)
	if not facts.ok: popup(message_text("unknown")); return
	model.facts = facts
	var value: Dictionary = facts.attributes[id]
	var data: Dictionary = model.details.attributes[id]
	var rating_index := clampi(int(value.live/10),0,9)
	var title := phrase("detail."+id+".title",data.title)
	var rating := phrase("detail."+id+".rating."+str(rating_index),data.ratings[rating_index])
	var lines: Array[String] = [phrase("detail."+id+".description",data.description),detail_text("rating",{"attribute":title.to_lower(),"value":str(value.live),"rating":rating})]
	var keys: Array = {"strength":["damage","capacity"],"intelligence":["magicka"],"willpower":["resistance"],"agility":["agility"],"endurance":["growth","healing"]}.get(id,[])
	for key: String in keys:
		if key == "magicka": lines.append(detail_text(key,{"current":str(facts.current.magicka),"maximum":str(facts.maximum.magicka)}))
		else:
			var number: int = facts.modifiers[key]
			lines.append(detail_text(key,{"value":("+" if number > 0 and key != "capacity" else "")+str(number)}))
	if value.live != value.permanent: lines.append(message_text("permanent")+": "+str(value.permanent)+"; "+message_text("effective")+": "+str(value.live))
	popup(title)
	var body := ink(_scroll.get_child(0),"\n".join(lines),Rect2(0,0,_scroll.size.x,8),true)
	fit_popup()
func banking() -> void:
	var core: RefCounted = shell.core
	var locale: String = shell.host.controller.providers.presentation.locale
	var status: Dictionary = core.economy.status(scope,core.saves.current_character(),locale)
	popup("","banking")
	var list := _scroll.get_child(0)
	var table := GridContainer.new()
	table.columns = 4
	table.add_theme_constant_override("h_separation",0)
	table.add_theme_constant_override("v_separation",0)
	list.add_child(table)
	# DFU's native tab stops are 0, 60, 120 and 180. Leave room for
	# the vertical scrollbar with tall translations and narrower layouts.
	var width := minf(248,model.details.layout.maximum_width-2*model.details.layout.padding-16)
	var step := floorf(width/4.1)
	_bank_line(table,[detail_text("region"),detail_text("account"),detail_text("loan"),detail_text("due")],width,step,8)
	if not status.ok or status.rows.is_empty():
		var value := phrase("detail.empty",model.details.templates.get("empty","None")) if status.ok else message_text("bank")
		ink(list,value,Rect2(0,0,width,8),true)
	else:
		for row: Dictionary in status.rows:
			var region: String = row.label if row.label.length() <= 12 else row.label.left(11)+"..."
			_bank_line(table,[region,str(row.deposit),str(row.debt),""],width,step,0)
	fit_popup(width)

func _bank_line(table: GridContainer, cells: Array, width: float, step: float, gap: float) -> void:
	for i in cells.size():
		var w := step if i < 3 else width-3*step
		var cell := ink(table,cells[i],Rect2(0,0,w,8),true)
		cell.custom_minimum_size = Vector2(w,gap+maxi(1,cell.get_line_count())*maxf(8,cell.get_line_height()))
func skills(tier: String) -> void:
	var facts: Dictionary = shell.core.actors.sheet_projection(scope,model.actor)
	if not facts.ok: popup(message_text("unknown")); return
	model.facts = facts
	var selected: Array = model.facts.groups.get(tier,[]).duplicate()
	if tier == "miscellaneous":
		# Native restore can change dictionary insertion order. Use DFU skill
		# indices just like the HUD, preserving any additional identities.
		var remaining: Dictionary = facts.skills.duplicate()
		for group: Array in facts.groups.values():
			for id in group: remaining.erase(id)
		for id in SkillOrder.SKILLS:
			if remaining.erase(id): selected.append(id)
		var extra := remaining.keys()
		extra.sort()
		selected.append_array(extra)
	popup("","skills")
	var table := GridContainer.new(); table.columns = 2 if tier == "miscellaneous" else 1
	table.add_theme_constant_override("h_separation",8); table.add_theme_constant_override("v_separation",0)
	_scroll.get_child(0).add_child(table)
	var recent_color := Color.html(model.profile.get("recent_skill_color","#b2cfff"))
	var name_width := 85.0
	var stat_width := 16.0
	for id: String in selected:
		var title: String = model.skill_labels.get(id,{}).get("label",id.capitalize())
		var amount := str(model.facts.skills[id].live)+"%"
		var attribute: String = text("attribute."+model.details.skill_attributes[id]) if model.details.skill_attributes.has(id) else "-"
		var caption: String = title+" "+amount+" "+attribute
		var button := SheetButton.new()
		button.add_theme_font_size_override("font_size",5); button.set_meta("accessible_label",caption)
		for state in ["normal","hover","pressed","focus"]:
			var style := StyleBoxFlat.new(); style.bg_color = Color.TRANSPARENT
			if state == "focus": style.border_color = Color("c4b751"); style.set_border_width_all(1 if _navigation else 0)
			button.add_theme_stylebox_override(state,style)
		table.add_child(button)
		_popup_buttons.append(button)
		# Measure the actual localized labels once. DFU's tab stops are
		# 0/85/112 with an eight-pixel gutter after the 128px column.
		var name_label := ink(button,title,Rect2(),true)
		var percent_label := ink(button,amount,Rect2(),true)
		var stat_label := ink(button,attribute,Rect2(),true)
		name_width = maxf(name_width,_skill_width(name_label)+2)
		stat_width = maxf(stat_width,_skill_width(stat_label))
		if facts.recent_skills.has(id):
			for label: Label in [name_label,percent_label,stat_label]:
				label.add_theme_color_override("font_color",recent_color)
		var generation := _popup_generation
		var modified: bool = model.facts.skills[id].live != model.facts.skills[id].permanent
		button.pressed.connect(func():
			if active() and generation == _popup_generation and _popup_kind == "skills":
				dismiss()
				if modified: click(); stat("skills",id))
	var layout: Dictionary = model.details.layout
	var available: float = layout.maximum_width-2*_skill_margin()-_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	var limit := floorf((available-8*(table.columns-1))/table.columns)
	stat_width = minf(stat_width,floorf(limit/3))
	name_width = minf(name_width,limit-27-stat_width)
	var cell_width := name_width+27+stat_width
	for i in selected.size():
		var button: Button = _popup_buttons[i]
		# The seven-pixel FONT0003 cell includes the percent sign's shadow.
		# Longer translations wrap inside the same tabs and enlarge the target.
		var row_height: float = layout.line_height-1
		row_height = maxf(row_height,_fit_skill_cell(button.get_child(0),0,name_width-2))
		row_height = maxf(row_height,_fit_skill_cell(button.get_child(1),name_width,25))
		row_height = maxf(row_height,_fit_skill_cell(button.get_child(2),name_width+27,stat_width))
		button.custom_minimum_size = Vector2(cell_width,row_height)
		button.focus_next = _popup_buttons[(i+1)%selected.size()].get_path()
		button.focus_previous = _popup_buttons[(i+selected.size()-1)%selected.size()].get_path()
		button.focus_neighbor_top = button.focus_previous; button.focus_neighbor_bottom = button.focus_next
	if "hand-to-hand" in selected:
		var damage: Dictionary = shell.core.physical.hand_damage_projection(scope,model.actor)
		if damage.ok:
			var title: String = model.skill_labels["hand-to-hand"].label
			ink(_scroll.get_child(0),detail_text("hand",{"skill":title,"minimum":str(damage.range[0]),"maximum":str(damage.range[1])}),Rect2(0,0,cell_width,8),true)
	fit_popup(cell_width*table.columns+8*(table.columns-1))
	if not selected.is_empty(): _popup_buttons[0].call_deferred("grab_focus")
func _skill_margin() -> float:
	return maxf(8,model.details.layout.padding-4)

func _skill_width(label: Label) -> float:
	return ceilf(label.get_theme_font("font").get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)

func _fit_skill_cell(label: Label, x: float, width: float) -> float:
	label.position.x = x
	label.size.x = width
	var height := maxi(1,label.get_line_count())*label.get_line_height()
	label.size.y = height
	return height

func popup(value: String, kind := "info") -> void:
	if shell.core.actors.rewards.owns(layer) and kind not in ["allocation","reward-notice"]: return
	if is_instance_valid(_popup): _remove_popup()
	_popup_kind = kind; _popup_generation += 1
	_popup = Panel.new()
	var style: StyleBox = shell.host.controller.providers.creation_art.parchment_style()
	if style != null: _popup.add_theme_stylebox_override("panel",style)
	_canvas.add_child(_popup)
	_scroll = ScrollContainer.new(); _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; _scroll.follow_focus = true; _popup.add_child(_scroll)
	_scroll.focus_mode = Control.FOCUS_ALL; _scroll.focus_next = _scroll.get_path(); _scroll.focus_previous = _scroll.get_path()
	_scroll.add_theme_stylebox_override("focus",StyleBoxEmpty.new()); _scroll.call_deferred("grab_focus")
	var list := VBoxContainer.new(); list.add_theme_constant_override("separation",0); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _scroll.add_child(list)
	var label := ink(list,value,Rect2(0,0,256,8),true); label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; label.visible = not value.is_empty()
	fit_popup()
func fit_popup(content_width := 0.0) -> void:
	var layout: Dictionary = model.details.layout
	var list: Control = _scroll.get_child(0)
	for child: Control in list.get_children():
		if not child.visible: continue
		if child is Label:
			content_width = maxf(content_width,child.get_theme_font("font").get_multiline_string_size(child.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x)
		else: content_width = maxf(content_width,child.get_combined_minimum_size().x)
	var skills_open := _popup_kind == "skills"
	var margin: float = _skill_margin() if skills_open else layout.padding
	var bar_width := _scroll.get_v_scroll_bar().get_combined_minimum_size().x if skills_open else 0.0
	var width := clampf(content_width,84,layout.maximum_width-2*margin-bar_width)
	var height := 0.0
	for child: Control in list.get_children():
		if not child.visible: continue
		if child is Label:
			child.custom_minimum_size.x = 0; child.size.x = width
			child.custom_minimum_size.y = maxi(1,child.get_line_count())*maxf(child.get_line_height(),layout.line_height)
		height += child.get_combined_minimum_size().y
	var extent := Vector2(width,height)
	var maximum := Vector2(layout.maximum_width,layout.maximum_height)
	var panel_size := extent+Vector2.ONE*2*margin
	if skills_open:
		if panel_size.y > maximum.y:
			extent.x += bar_width
			panel_size.x += bar_width
		# Center the complete table inside whole SPOP tiles, subject to the
		# profile bounds. Only overflowing tables need a scrollbar lane.
		panel_size = (panel_size/22).ceil()*22
	_popup.size = panel_size.min(maximum)
	_popup.position = (Vector2(320,200)-_popup.size)/2
	_scroll.size = _popup.size-Vector2.ONE*2*margin
	_scroll.position = Vector2.ONE*margin
	if skills_open:
		_scroll.size = extent.min(_scroll.size)
		_scroll.position = ((_popup.size-_scroll.size)/2).floor()
	list.size = Vector2(width,height)
func rename_prompt() -> void:
	popup("","rename"); _name_revision = model.revision
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation",4); _scroll.get_child(0).add_child(row)
	var prompt := ink(row,message_text("rename"),Rect2(0,0,1,8),true)
	prompt.custom_minimum_size.x = minf(prompt.get_theme_font("font").get_string_size(prompt.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x,model.details.layout.maximum_width-2*model.details.layout.padding-144)
	prompt.size.x = prompt.custom_minimum_size.x
	prompt.custom_minimum_size.y = maxi(1,prompt.get_line_count())*prompt.get_line_height()
	_edit = preload("res://scripts/ui/character_name_field.gd").new(); _edit.text = model.values.name; row.add_child(_edit)
	_edit.custom_minimum_size = Vector2(140,8); _edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal","focus","read_only"]: _edit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	name_font()
	fit_popup(model.details.layout.maximum_width-2*model.details.layout.padding)
	var generation := _popup_generation
	_edit.rejected.connect(func(reason):
		if generation == _popup_generation: name_error(reason))
	_edit.focus_next = _edit.get_path(); _edit.focus_previous = _edit.get_path()
	_edit.text_submitted.connect(func(_value):
		if generation == _popup_generation: submit_name())
	_edit.text_changed.connect(func(_value):
		if generation == _popup_generation: name_font())
	_edit.call_deferred("grab_focus"); _edit.call_deferred("select_all")
func name_font() -> void:
	var font: Font = shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font)
	for i in _edit.text.length():
		if not font.has_char(_edit.text.unicode_at(i)):
			font = shell.host.controller.providers.presentation.literal(_edit.text,"small-ui").font; break
	preload("res://scripts/ui/creation_custom_sheet.gd").ink(_edit,font)
func submit_name() -> void:
	if not active() or _popup_kind != "rename" or not is_instance_valid(_edit): return
	var result: Dictionary = shell.core.actors.rename(scope,model.actor,_name_revision,model.content,_edit.text)
	if not result.ok:
		name_error(result.get("reason",message_text("unknown"))); return
	dismiss(); var read: Dictionary = Sheet.read(shell)
	if read.ok: model = read; rebuild()
func name_error(reason: String) -> void:
	if not active() or _popup_kind != "rename" or not is_instance_valid(_edit): return
	_edit.tooltip_text = reason
	var list: Control = _scroll.get_child(0)
	if list.has_node("NameError"):
		var old: Control = list.get_node("NameError"); list.remove_child(old); old.queue_free()
	var label := ink(list,reason,Rect2(0,0,256,24),true)
	label.name = "NameError"; fit_popup(_scroll.size.x)
func open_history() -> void:
	if not active(): return
	if shell.core.world.readables.history(shell).ok:
		_history_key = ""
		_down.clear() # The child receives releases for the dismissal input.
	else: popup(message_text("history"))

func dismiss() -> void:
	if _popup_kind == "history-specials":
		_remove_popup()
		open_history()
		return
	if _popup_kind == "reward-notice":
		_remove_popup()
		progression.restore_focus()
		return
	if shell.core.actors.rewards.owns(layer): return
	_remove_popup()

func _remove_popup() -> void:
	if _popup_kind != "reward-notice": progression.controls = {}
	if is_instance_valid(_popup): _popup.hide(); _popup.queue_free()
	_popup = null; _edit = null; _scroll = null; _popup_kind = ""
	_popup_generation += 1; _popup_buttons.clear()

func _popup_handles_click(event: InputEventMouseButton) -> bool:
	# Allocation requires an explicit choice. On dismissible pages, only
	# controls inside the scroll clip need the press for native GUI dispatch.
	if _popup_kind == "allocation": return _popup.get_global_rect().has_point(event.position)
	if event.button_index != MOUSE_BUTTON_LEFT or not _scroll.get_global_rect().has_point(event.position): return false
	var bar := _scroll.get_v_scroll_bar()
	if bar.is_visible_in_tree() and bar.get_global_rect().has_point(event.position): return true
	for button in _popup_buttons:
		if button.is_visible_in_tree() and button.get_global_rect().has_point(event.position): return true
	return false

func route(event: InputEvent) -> bool:
	if not active() or shell.core.busy() or not shell.quit_phase.is_empty(): return false
	if event is InputEventMouseMotion or event is InputEventMouseButton: _navigation = false
	elif event is InputEventKey and event.pressed and event.physical_keycode in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]: _navigation = true
	elif event is InputEventJoypadButton and event.pressed: _navigation = true
	for button: Button in buttons.values(): button.get_theme_stylebox("focus").set_border_width_all(1 if _navigation else 0)
	for button in _popup_buttons: button.get_theme_stylebox("focus").set_border_width_all(1 if _navigation else 0)
	if _popup_kind == "rename" and is_instance_valid(_edit) and _edit.composition_owned(): return false
	var value: Dictionary = shell.action_input.physical_binding(event)
	if value.is_empty(): return false
	var identity := "%s:%d" % [value.kind,value.code]
	if not value.pressed:
		_down.erase(identity)
		if identity != _history_key: return false
		_history_key = ""
		if not is_instance_valid(_popup): activate("history")
		return true
	if value.echo or _down.has(identity): return true
	var wheel: bool = value.kind == "mouse" and value.code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]
	if not wheel: _down[identity] = true
	var action: String = value.action
	if value.kind in ["button","trigger"]:
		var ui_action: String = shell.host.controller.controls.resolve_ui(value.kind,value.code)
		if not ui_action.is_empty(): action = ui_action
	if action == "ui_back" or (value.kind == "key" and value.code == KEY_ESCAPE): back(); return true
	if _popup_kind == "rename":
		if (action == "ui_confirm" and value.kind != "mouse") or (value.kind == "key" and value.code in [KEY_ENTER,KEY_KP_ENTER]): submit_name(); return true
		return false
	if value.kind == "key" and value.code == KEY_T and not is_instance_valid(_popup) and not progression.inline_active() and action not in ["character","inventory","spellbook","journal","ui_confirm"]:
		click()
		_history_key = identity
		return true
	if action == "character": back(); return true
	if not is_instance_valid(_popup) and action in ["inventory","spellbook","journal"]:
		click(); activate("log" if action == "journal" else action); return true
	var confirm: bool = action == "ui_confirm" or (value.kind == "key" and value.code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE])
	var focused: Control = get_viewport().gui_get_focus_owner()
	if confirm and value.kind != "mouse" and focused is Button and not focused.disabled and ((not is_instance_valid(_popup) and focused in buttons.values()) or (_popup_kind in ["skills","progress","allocation","requirements"] and _scroll.is_ancestor_of(focused))):
		focused.pressed.emit(); return true
	if is_instance_valid(_popup):
		if wheel and is_instance_valid(_scroll):
			_scroll.scroll_vertical += (1 if value.code == MOUSE_BUTTON_WHEEL_DOWN else -1)*maxi(1,int(_scroll.size.y/4)); return true
		if event is InputEventMouseButton and _popup_handles_click(event): return false
		var typing: bool = value.kind == "key" and value.code not in [KEY_SHIFT,KEY_CTRL,KEY_ALT,KEY_META,KEY_CAPSLOCK,KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END]
		if typing or action in ["ui_confirm","ui_back"] or (value.kind == "mouse" and value.code in [1,2,3]): dismiss(); return true
	return false

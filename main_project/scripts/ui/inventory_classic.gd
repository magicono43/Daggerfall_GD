extends RefCounted
## Stock-only presentation. Coordinates are original 320x200 UI pixels;
## a 1.2 vertical correction displays the classic screen at 4:3.
const MODE_Y := {"info":36,"equip":58,"remove":80,"use":103}
const CUTOUTS = [Rect2(23,72,23,22),Rect2(23,10,23,22),Rect2(0,41,23,22),Rect2(23,41,23,22),Rect2(0,72,23,22),Rect2(23,72,23,22),Rect2(0,103,23,22),Rect2(23,103,23,22),Rect2(0,134,23,22),Rect2(23,134,23,22),Rect2(0,165,23,22),Rect2(23,165,23,22),Rect2(23,72,23,22),Rect2(0,41,23,22),Rect2(23,41,23,22),Rect2(0,103,23,22)]
var view: RefCounted
var art: RefCounted
var root: Control
var details: Label
var mode_context := []
var _clear := StyleBoxFlat.new()
var _focus := StyleBoxFlat.new()

class GridCell extends Control:
	var frame: TextureRect
	var control: Button
	var artwork: TextureRect
	var reusable := false
	var _links := []

	func listen(event: Signal, handler: Callable) -> void:
		event.connect(handler)
		if reusable: _links.append([event,handler])

	func recycle() -> bool:
		# Never redirect a gesture or focus that belongs to a departing item.
		if control == null or control.has_focus() or control.is_pressed() or control.is_hovered(): return false
		for link in _links: link[0].disconnect(link[1])
		_links.clear()
		for child in control.get_children():
			if child == artwork: continue
			control.remove_child(child)
			child.queue_free()
		return true

func image(parent: Control, target: String, rect: Rect2, crop := Rect2()) -> TextureRect:
	var read: Dictionary = art.resolve("inventory."+target)
	if not read.ok: return null
	var texture: Texture2D = read.texture
	if crop.has_area():
		var atlas := AtlasTexture.new(); atlas.atlas = texture; atlas.region = crop; texture = atlas
	var node := TextureRect.new()
	node.texture = texture; node.position = rect.position; node.size = rect.size
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

## Each crop owns its AtlasTexture. Switch the source sheets in place as
## DFU SelectActionMode does. Leave the resolved shared textures untouched.
static func update_mode(stock: RefCounted) -> bool:
	if not MODE_Y.has(stock.mode): return false
	var provider: RefCounted = stock.shell.host.controller.providers.inventory_art
	var normal: Dictionary = provider.resolve("inventory.frame")
	var selected: Dictionary = provider.resolve("inventory.selected")
	if not normal.ok or not selected.ok: return false
	for action: String in MODE_Y:
		var sprite: TextureRect = stock._pane_nodes.get("mode-"+action)
		if not is_instance_valid(sprite) or not sprite.is_inside_tree(): return false
		var sheet: Texture2D = selected.texture if stock.mode == action else normal.texture
		var crop: AtlasTexture = sprite.texture
		if crop.atlas != sheet: crop.atlas = sheet
	return true

func text(parent: Control, value: String, rect: Rect2, small := false) -> Label:
	var node := Label.new()
	node.position = rect.position; node.size = rect.size; node.text = value
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_override("font",art.small_font(ThemeDB.fallback_font) if small else art.popup_font(ThemeDB.fallback_font))
	node.add_theme_font_size_override("font_size",4 if small else 7)
	var font: Font = node.get_theme_font("font")
	if not value.is_empty():
		var unsupported := false
		for index in value.length():
			if value.unicode_at(index) not in [9,10,13,32] and not font.has_char(value.unicode_at(index)): unsupported = true; break
		if unsupported:
			var projected: Dictionary = view.shell.host.controller.providers.presentation.literal(value,"small-ui")
			node.text = projected.text; node.add_theme_font_override("font",projected.font); node.set_meta("text_diagnostics",projected.diagnostics)
	node.add_theme_color_override("font_color",Color("eee8cd") if small else Color("dede25"))
	node.add_theme_color_override("font_shadow_color",Color("343526"))
	node.add_theme_constant_override("shadow_offset_x",1); node.add_theme_constant_override("shadow_offset_y",1)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func button(parent: Control, key: String, label: String, rect: Rect2, callback: Callable, sprite := true, selected := false) -> Button:
	if sprite:
		var artwork := image(parent,"selected" if selected else "frame",rect,rect)
		if key.begins_with("mode-"): view._pane_nodes[key] = artwork
	# The frame labels its actions and tabs. Icon and slot controls need
	# their names, and the wagon tooltip explains unavailable access.
	var node := _hit_target(parent,rect,label,not sprite or key == "wagon")
	view._bind_button(node,key,callback)
	return node

func _hit_target(parent: Control, rect: Rect2, label: String, tooltip: bool) -> Button:
	var node := Button.new()
	node.clip_text = true
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tooltip: node.tooltip_text = label
	node.set_meta("accessible_label",label)
	# These hit targets have no native caption. Apply the complete skin once,
	# before joining the live tree and measuring source-space geometry.
	node.begin_bulk_theme_override()
	for state in ["normal","hover","pressed","disabled"]:
		node.add_theme_stylebox_override(state,_clear)
	view.register_focus(node,_focus)
	node.add_theme_font_size_override("font_size",7)
	node.end_bulk_theme_override()
	parent.add_child(node)
	node.position = rect.position; node.size = rect.size
	return node

func render(stock: RefCounted) -> void:
	view = stock; art = view.shell.host.controller.providers.inventory_art
	_clear.bg_color = Color.TRANSPARENT
	_focus.bg_color = Color(0.75,0.75,0.3,0.14)
	_focus.border_color = Color("c4b751")
	_focus.set_border_width_all(1)
	var holder := Control.new()
	var viewport: Vector2 = view.shell.host.get_viewport_rect().size
	holder.custom_minimum_size = Vector2(0,viewport.y)
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.shell.host.panel.add_child(holder)
	var shade := ColorRect.new(); shade.color = Color.BLACK
	shade.size = viewport; shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; holder.add_child(shade)
	root = Control.new(); root.size = Vector2(320,200)
	var scale_factor := minf(viewport.x/320.0,viewport.y/240.0)
	root.scale = Vector2(scale_factor,scale_factor*1.2)
	root.position = (viewport-Vector2(320,240)*scale_factor)/2
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(root)
	image(root,"frame",Rect2(0,0,320,200))
	view._equipment = view.shell.core.items.equipment.projection(view.requester.get_ref(),view.context)
	if not view._equipment.ok: text(root,"Inventory unavailable",Rect2(49,20,110,15)); return
	var tab_specs := [["equipment",Rect2(0,0,92,10)],["magic",Rect2(93,0,69,10)],["misc",Rect2(163,0,91,10)],["ingredients",Rect2(255,0,65,10)]]
	for spec in tab_specs:
		var category: String = spec[0]
		button(root,"filter-"+category,str(view._presentation.categories.get(category,category)),spec[1],func(): view.category = category; view._scroll.clear(); view.refresh(),true,view.category == category)
	# The stock backpack is a context icon, not an extra category tab.
	image(root,"backpack",Rect2(165,12,55,34))
	if view.show_all():
		button(root,"filter-all","Show all carried items",Rect2(165,12,55,34),func(): view.category = "all"; view._scroll.clear(); view.refresh(),false)
	if not view.context.get("remote",{}).is_empty(): image(root,"remote",Rect2(263,12,55,34))
	if not view.trading: button(root,"wagon","Wagon access unavailable",Rect2(226,14,31,14),func(): view.feedback_message("Wagon access requires its gameplay owner."))
	for action: String in ([] if view.trading else MODE_Y.keys()):
		button(root,"mode-"+action,action.capitalize(),Rect2(226,MODE_Y[action],31,14),view.set_mode.bind(action),true,view.mode == action)
	if view.trading: _trade_buttons()
	else:
		var gold := button(root,"gold","Gold",Rect2(226,126,31,14),view.gold,true,view.currency_policy().get("mode") == "stacks" and view.category == "gold")
		gold.mouse_entered.connect(show_gold); gold.focus_entered.connect(show_gold)
	button(root,"exit","Exit",Rect2(222,178,39,22),view.close)
	# DFU uses the default FONT0003 at 0.43 scale, not the narrow FONT0002.
	details = text(root,"",Rect2(225,145,35/0.43,32/0.43))
	if view.trading:
		details.position = Vector2(223,76 if view.shell.core.world.trade.buying() else 87)
		details.size.x = 37/0.43
	details.scale = Vector2(0.43,0.43)
	details.add_theme_font_override("font",art.popup_font(ThemeDB.fallback_font))
	details.add_theme_font_size_override("font_size",7)
	details.add_theme_color_override("font_color",Color("eee8cd"))
	details.add_theme_constant_override("line_spacing",7)
	details.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	details.clip_text = true
	view._pane_nodes["hover-details"] = details
	if view.hovered.get("gold",false): show_gold()
	elif not view.hovered.is_empty():
		var inspected: Dictionary = view.shell.core.items.inspect(view.context.session,view.hovered.id)
		if inspected.ok and (view.shell.core.world.trade.check(view.hovered,1).ok if view.trading else view.shell.core.items.collections.access(view.requester.get_ref(),{"session":view.context.session,"context":view.hovered.context},inspected.record).ok): show_item(inspected.record)
		else: view.hovered.clear()
	accessories()
	if not paperdoll(): placeholder_body()
	if view.trading: _trade_caption()
	grid(view.context,"carried",163)
	if view.trading: grid(view.context,"remote",261)
	elif not view.context.get("remote",{}).is_empty(): grid(view.context.remote,"remote",261)
	else: grid({},"remote",261)
	var focused: Button = view.buttons.get(view._focus,view.buttons.get("filter-equipment"))
	if not view.world_transfer_notice.is_empty(): show_notice()
	if not view.trade_panel.is_empty(): focused = view.Review.show(view,root,true)
	elif not view.feedback.is_empty():
		for control: Button in view.buttons.values(): control.disabled = true
		preload("res://scripts/ui/inventory_feedback.gd").new(view,root).show()
		focused = view.buttons["notice/dismiss"]
	if focused != null: view.call_deferred("_focus_if_current",view._generation,weakref(focused),view.layer)

func _trade_buttons() -> void:
	var trade: RefCounted = view.shell.core.world.trade
	var sheet := "trade-buy" if trade.direction()=="buy" else "trade-sell"
	image(root,sheet,Rect2(222,10,39,190))
	if trade.buying(): image(root,"remote",Rect2(263,12,55,34))
	for spec in [["info",36,"Info"],["select",58,"Select"],["clear",156,"Clear"]]:
		var key: String = spec[0]
		var rect := Rect2(226,spec[1],31,14)
		if view.mode==key: image(root,"trade-sell-gold",rect,Rect2(4,spec[1]-10,31,14))
		var callback: Callable = view.trade_clear if key=="clear" else view.set_mode.bind(key)
		button(root,"clear" if key=="clear" else "mode-"+key,trade.phrase(key,spec[2]),rect,callback,false)
	button(root,"trade-action",trade.phrase(trade.direction(),trade.direction().capitalize()),Rect2(226,134,31,14),view.trade_review,false)
	for y in [14,112]:
		var cover := ColorRect.new()
		cover.color = Color(0,0,0,0.62)
		cover.position = Vector2(226,y)
		cover.size = Vector2(31,14)
		root.add_child(cover)

func _trade_caption() -> void:
	image(root,"trade-cost",Rect2(49,13,111,9))
	var t: RefCounted = view.shell.core.world.trade
	var wallet: Dictionary = view.shell.core.items.money.wallet(view.requester.get_ref(),view.context,view.context.inventory)
	var cost: String = t.display_cost()
	var money: Dictionary = view.shell.core.items.capacity.policy("baseline-money","money")
	var gold := str(wallet.get("totals",{}).get(money.value.unit,0)) if wallet.ok and money.ok else "--"
	for spec in [[cost,77,37],[gold,117,42]]:
		var label := text(root,spec[0],Rect2(spec[1],15,spec[2],8))
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		var width := label.get_theme_font("font").get_string_size(spec[0],HORIZONTAL_ALIGNMENT_LEFT,-1,7).x
		var fit := minf(1.0,float(spec[2])/maxf(width,1.0))
		label.scale = Vector2.ONE*fit
		label.size = Vector2(spec[2]/fit,8/fit)
		label.clip_text = true

func show_notice() -> void:
	if is_instance_valid(details): detail_text(view.world_transfer_notice)

func detail_text(value: String) -> void:
	var classic: Font = art.popup_font(ThemeDB.fallback_font)
	var unsupported := false
	for index in value.length():
		if value.unicode_at(index) not in [9,10,13,32] and not classic.has_char(value.unicode_at(index)): unsupported = true; break
	var owner: RefCounted = view.shell.host.controller.providers.presentation
	if unsupported and owner != null:
		var projected: Dictionary = owner.literal(value,"small-ui")
		details.text = projected.text
		details.add_theme_font_override("font",projected.font)
		details.set_meta("text_diagnostics",projected.diagnostics)
	else:
		details.text = value
		details.add_theme_font_override("font",classic)
		details.set_meta("text_diagnostics",[])
	# Let a wrapped name or condition use the space between lines. Keep
	# the stock font, panel and spacing on ordinary four-line descriptions.
	var rows := maxi(1,details.get_line_count())
	var spacing := clampi(floori(details.size.y/rows)-details.get_line_height(),0,7)
	if details.get_theme_constant("line_spacing") != spacing:
		details.add_theme_constant_override("line_spacing",spacing)

func show_item(record: Dictionary, fresh_pointer := false) -> void:
	if not is_instance_valid(details): return
	if fresh_pointer: view.world_transfer_notice = ""
	view.hovered = {"id":record.id.duplicate(true),"context":record.custody.context}
	if view.trading:
		view.hovered.merge({"inventory":record.custody.container.duplicate(),"item_revision":record.revision,"merchant":view.shell.core.world.trade.sequence()})
	detail_text(view.world_transfer_notice if not view.world_transfer_notice.is_empty() else preload("res://scripts/ui/inventory_info.gd").describe(view,record,true))
func show_gold() -> void:
	view.hovered = {"gold":true}; view.world_transfer_notice = ""
	if is_instance_valid(details): detail_text(view.gold_hover_text())

func slot_button(parent: Control, slot: String, rect: Rect2, compact := true) -> void:
	var occupant := {}
	for entry: Dictionary in view._equipment.items.values():
		if slot in entry.reserves: occupant = entry
	var label: String = view._equipment.slots[slot].label
	var control: Button
	if occupant.is_empty():
		var action: Callable = func(): pass
		if view._equipment.slots[slot].region != "accessory": action = view.equip_to_slot.bind(slot)
		control = button(parent,"slot-"+slot,label,rect,action,false)
	else:
		var record: Dictionary = view.shell.core.items.inspect(view.context.session,occupant.id).record
		var target: Dictionary = view._capture(record,view.context,slot)
		label += ": "+view._name(record)
		control = button(parent,"slot-"+slot,label,rect,func(): view.select(target); view.activate(target),false)
		control.focus_entered.connect(view.select.bind(target))
		control.mouse_entered.connect(show_item.bind(record,true))
		if compact and view._equipment.slots[slot].region == "accessory":
			icon(control,record,rect.size)
	if not compact:
		var ink := text(control,label,Rect2(1,1,rect.size.x-2,rect.size.y-1))
		ink.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func accessories() -> void:
	var slots: Array = view._equipment.slots.keys().filter(func(key): return view._equipment.slots[key].region == "accessory")
	# Stock pairs match the art. Additional/custom slots retain scrolling targets.
	var scroll := ScrollContainer.new(); scroll.position = Vector2(0,10); scroll.size = Vector2(46,190)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root.add_child(scroll)
	var content := Control.new(); content.custom_minimum_size = Vector2(46,maxf(190,ceilf(slots.size()/2.0)*31))
	scroll.add_child(content); view._scrollers.accessories = scroll; scroll.scroll_vertical = view._scroll.get("accessories",0)
	for index in slots.size(): slot_button(content,slots[index],Rect2(1+23*(index%2),1+31*(index/2),21,20))

func paperdoll() -> bool:
	var pose: Dictionary = art.paperdoll(view.shell.core,view.context,view._equipment)
	if not pose.ok: return false
	var doll := preload("res://scripts/ui/inventory_paperdoll.gd").new()
	doll.position = Vector2(49,13)
	doll.configure(pose)
	var fit := Vector2(110.0/doll.size.x,184.0/doll.size.y)
	doll.scale = fit
	root.add_child(doll)
	view._pane_nodes["paperdoll"] = doll
	var generation: int = view._generation
	var target := func(index: int) -> Dictionary:
		if view.shell == null or generation != view._generation or not view.active() or index < 0 or index >= pose.entries.size(): return {}
		var entry: Dictionary = pose.entries[index]
		var read: Dictionary = view.shell.core.items.inspect(view.context.session,entry.id)
		return view._capture(read.record,view.context,entry.slot) if read.ok else {}
	var activate := func(index: int, alternate: bool):
		var captured: Dictionary = target.call(index)
		if captured.is_empty(): return
		view.click(); view.select(captured); view.activate(captured,-1,false,alternate)
	doll.item_activated.connect(activate.bind(false))
	if view._presentation.get("doll_right_click",false): doll.item_right_clicked.connect(activate.bind(true))
	doll.item_hovered.connect(func(index):
		var captured: Dictionary = target.call(index)
		if captured.is_empty(): doll.tooltip_text = ""; return
		var record: Dictionary = view.shell.core.items.inspect(view.context.session,captured.id).record
		doll.tooltip_text = view._name(record); show_item(record,true))
	# Keyboard/controller targets remain real slot requests, even when artwork
	# overlaps or an item is completely hidden behind a later layer. Mouse input
	# passes through these focus-only targets to the pixel hit surface.
	for slot in view._equipment.slots:
		if view._equipment.slots[slot].region == "accessory": continue
		var r: Array = pose.policy.focus_regions.get(slot,[0,0,pose.policy["size"][0],pose.policy["size"][1]])
		slot_button(root,slot,Rect2(Vector2(49,13)+Vector2(r[0],r[1])*fit,Vector2(r[2],r[3])*fit))
		var control: Button = view.buttons["slot-"+slot]
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var protection: Dictionary = view.shell.core.actors.protection.projection(view.context.session,view.context.actor)
	if protection.ok:
		for part in pose.policy.get("protection_labels",{}):
			var coordinates: Array = pose.policy.protection_labels[part]
			var label := text(root,str(int((int(protection.policy.base)-int(protection.values[part]))/float(protection.policy.display_divisor))),Rect2(Vector2(49,13)+Vector2(coordinates[0],coordinates[1])*fit,Vector2(20,9)))
			label.set_meta("body_part",part)
			view._pane_nodes["protection-"+part] = label
	return true

func placeholder_body() -> void:
	var backing := ColorRect.new(); backing.position = Vector2(49,13); backing.size = Vector2(112,184)
	backing.color = Color("244847"); backing.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(backing)
	var doll := preload("res://scripts/ui/inventory_doll.gd").new()
	doll.position = Vector2(81,18); doll.size = Vector2(170,290); doll.scale = Vector2(0.28,0.28); root.add_child(doll)
	text(root,"PAPER DOLL\nArt unavailable",Rect2(68,101,80,14),true)
	var scroll := ScrollContainer.new(); scroll.position = Vector2(51,119); scroll.size = Vector2(108,76)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; root.add_child(scroll)
	var content := Control.new()
	var slots: Array = view._equipment.slots.keys().filter(func(key): return view._equipment.slots[key].region != "accessory")
	content.custom_minimum_size = Vector2(100,slots.size()*10); scroll.add_child(content)
	view._scrollers.equipment = scroll; scroll.scroll_vertical = view._scroll.get("equipment",0)
	for index in slots.size(): slot_button(content,slots[index],Rect2(0,index*10,99,9),false)

func icon(parent: Control, record: Dictionary, available: Vector2, margin := 1.5, node: TextureRect = null) -> TextureRect:
	var result: Dictionary = art.item_icon(record)
	if not result.ok:
		if node != null: node.free()
		text(parent,view._name(record),Rect2(Vector2(1,1),available-Vector2(2,2)),true)
		return null
	var texture: Texture2D = result.texture
	if node == null:
		node = TextureRect.new()
		node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(node)
	elif parent.get_child_count() > 1:
		parent.move_child(node,-1) # Glow belongs underneath the item.
	node.texture = texture
	var factor := minf(1.0,minf((available.x-2*margin)/texture.get_width(),(available.y-2*margin)/texture.get_height()))
	node.size = texture.get_size()*factor; node.position = (available-node.size)/2
	return node

func grid_key(key: String, record: Dictionary) -> String:
	return "item-"+key+"-"+str(record.id.category)+"-"+record.id.number

func grid_cell(rows: Control, pane: Dictionary, key: String, entries: Array, index: int, cell: GridCell = null) -> GridCell:
	if cell == null:
		cell = GridCell.new()
		cell.reusable = not rows is GridContainer
		cell.custom_minimum_size = Vector2(25,19)
		rows.add_child(cell)
		cell.frame = image(cell,"frame",Rect2(0,0,25,19),CUTOUTS[index%16])
	else:
		cell.frame.texture.region = CUTOUTS[index%16]
	if index >= entries.size(): return cell
	var record: Dictionary = entries[index]
	var target: Dictionary = view._capture(record,pane)
	if view.selection.get("id") == record.id and view.selection.get("inventory") == target.inventory: view.selection = target.duplicate(true)
	var label: String = view._name(record)
	if cell.control == null:
		cell.control = _hit_target(cell,Rect2(0,0,25,19),label,true)
	else:
		cell.control.tooltip_text = label
		cell.control.set_meta("accessible_label",label)
	var control := cell.control
	if cell.reusable: control.set_meta("inventory_binding",target.request)
	var current: Callable = view._bind_button(control,grid_key(key,record),func():
		view.select(target)
		if view.mode in ["remove","transfer"] and Input.is_key_pressed(KEY_CTRL): view.open_quantity(target)
		else: view.activate(target),cell if cell.reusable else null,target.has("portable") and not target.remote,record.kind == "map")
	if record.kind in ["light","religious"] and record.state.resources.get("lit",0) == 1:
		var glow := ColorRect.new()
		glow.color = Color(0.6,0.5,0,0.5)
		glow.size = Vector2(25,19)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.add_child(glow)
	# Preserve the original inset for older complete view replacements.
	var equipment_margin := float(view._presentation.get("equipment_icon_margin",1.5))
	var equipment: bool = record.kind in ["weapon","ammo","armor","clothing","accessory"]
	cell.artwork = icon(control,record,Vector2(25,19),equipment_margin if equipment else 1.5,cell.artwork)
	# A queued signal can outlive the old connection, even when the same
	# item and control have already been mounted again on another page.
	cell.listen(control.focus_entered,func():
		if current.call():
			view.select(target)
			show_item(record))
	cell.listen(control.mouse_entered,func():
		if current.call(): show_item(record,true))
	cell.listen(control.gui_input,func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and current.call():
			view.click(); view.select(target)
			if view.mode == "use" and not target.remote and record.state.enchanted and record.state.resources.has("fuel"):
				view.activate(target.merged({"use_action":"enchantment"}))
			elif not event.ctrl_pressed and view.alternate_loot_action(target,record.kind): view.activate(target,-1,false,true)
			else: view.open_quantity(target)
			control.accept_event())
	if record.quantity > 1:
		var font: Font = art.popup_font(ThemeDB.fallback_font)
		var count_scale: float = minf(0.75,23.0/maxf(1,font.get_string_size(str(record.quantity),HORIZONTAL_ALIGNMENT_LEFT,-1,7).x))
		var count := text(control,str(record.quantity),Rect2(1,11,23/count_scale,7/count_scale))
		count.scale = Vector2.ONE*count_scale; count.autowrap_mode = TextServer.AUTOWRAP_OFF
		count.size = Vector2(23/count_scale,7/count_scale)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		count.add_theme_color_override("font_color",Color("eee8cd"))
		count.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
		count.add_theme_constant_override("shadow_offset_x",0); count.add_theme_constant_override("shadow_offset_y",0)
		count.set_meta("stack_count",true)
	if view.trading:
		var picked: int = view.shell.core.world.trade.quantity(record.id)
		if picked>0:
			var mark := text(control,"+"+str(picked),Rect2(1,0,46,8))
			mark.scale = Vector2.ONE*0.52
			mark.autowrap_mode = TextServer.AUTOWRAP_OFF
	if record.state.equipped: text(control,"E",Rect2(19,12,5,6),true)
	return cell

func _carry_text(capacity: Dictionary) -> String:
	if not capacity.ok: return "-- / --"
	var per_kg: int = 1000000000 / int(capacity.accounting.quantum_nanokg)
	var limit: int = int(capacity.capacity) / per_kg
	var current := "%.2f" % (float(capacity.load) / per_kg)
	# Keep the classic width unless rounding would disguise a real load
	# or make the player look exactly at capacity when they are not.
	if (capacity.load > 0 and current == "0.00") or (capacity.load != capacity.capacity and current == str(limit)+".00"):
		var exact: Dictionary = view.shell.core.items.capacity.display_weight(capacity.load,capacity.accounting)
		if not exact.ok: return "-- / --"
		current = exact.text.trim_suffix(" kg")
	return current+" / "+str(limit)

func grid(pane: Dictionary, key: String, x: int) -> void:
	var scroll := ScrollContainer.new(); scroll.position = Vector2(x+9,48); scroll.size = Vector2(50,152)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	root.add_child(scroll); view._scrollers[key] = scroll
	var entries: Array = []
	if not pane.is_empty():
		var projection: Dictionary = {"ok":true,"entries":view.shell.core.world.trade.list_items(key=="remote")} if view.trading else view.shell.core.items.collections.projection(view.requester.get_ref(),{"session":view.context.session,"context":pane.context},pane.inventory)
		if projection.ok:
			entries = view.grid_entries(projection.entries,key == "carried")
			if key == "carried":
				var capacity: Dictionary = view.shell.core.items.capacity.projection(view.requester.get_ref(),{"session":view.context.session,"context":pane.context},pane.inventory)
				mode_context = view._mode_basis(capacity)
				var wording := _carry_text(capacity)
				var readout := text(root,wording,Rect2(166,14,54,7))
				readout.add_theme_color_override("font_color",Color("eee8cd"))
				readout.autowrap_mode = TextServer.AUTOWRAP_OFF
				var width := readout.get_theme_font("font").get_string_size(wording,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x
				var fit := minf(1.0,54.0/maxf(1,width))
				readout.scale = Vector2.ONE*fit; readout.size = Vector2(54/fit,7/fit)
				view._pane_nodes["carry-readout"] = readout
				if view.currency_policy().get("mode") == "stacks":
					var balance := text(root,view.coin_balance_text(),Rect2(165,36,56,10),true)
					view._pane_nodes["coin-balance"] = balance
	var top: int = view._scroll.get(key,0)
	if entries.size() > 64:
		var window := preload("res://scripts/ui/inventory_grid_window.gd").new()
		scroll.add_child(window)
		window.bind(self,scroll,pane,key,entries,top)
	else:
		var rows := GridContainer.new(); rows.columns = 2
		rows.add_theme_constant_override("h_separation",0); rows.add_theme_constant_override("v_separation",0)
		scroll.add_child(rows)
		for index in maxi(16,ceili(entries.size()/2.0)*2):
			grid_cell(rows,pane,key,entries,index)
	# Let the container measure its new content before clamping the offset.
	# Covered panes cannot rely on following focus to get back to their page.
	if top > 0: scroll.set_deferred("scroll_vertical",top)
	var rail := VScrollBar.new(); rail.position = Vector2(x+2,64)
	var empty_icon := ImageTexture.create_from_image(Image.create(1,1,false,Image.FORMAT_RGBA8))
	for name in ["increment","increment_highlight","increment_pressed","decrement","decrement_highlight","decrement_pressed"]: rail.add_theme_icon_override(name,empty_icon)
	for state in ["scroll","scroll_focus"]: rail.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var thumb: Dictionary = view.shell.host.controller.providers.creation_art.resolve("creation.scrollbar-thumb")
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		var style := StyleBoxTexture.new()
		if thumb.ok: style.texture = thumb.texture
		style.texture_margin_top = 1; style.texture_margin_bottom = 1
		rail.add_theme_stylebox_override(state,style)
	rail.size = Vector2(5,120); root.add_child(rail)
	# Texture/theme minimums may widen the native bar beyond the requested five
	# pixels. Center its actual width in the nine-pixel classic arrow channel.
	# User-reviewed optical offset: initial half-native correction plus one
	# further display pixel at the normal review scale.
	rail.position.x = x+(9-rail.size.x)/2.0-0.875
	view._pane_nodes["rail-"+key] = rail
	var synchronize := func():
		if not is_instance_valid(rail): return
		rail.max_value = maxf(152,scroll.get_v_scroll_bar().max_value); rail.page = 152
		rail.set_value_no_signal(scroll.scroll_vertical)
		rail.visible = rail.max_value > 152
	rail.value_changed.connect(func(value): scroll.scroll_vertical = int(value); view._scroll[key] = scroll.scroll_vertical)
	scroll.get_v_scroll_bar().value_changed.connect(func(_value): synchronize.call())
	synchronize.call_deferred()
	for direction in [-1,1]:
		var y := 48 if direction < 0 else 184
		var arrow := button(root,"scroll-"+key+str(direction),"Scroll up" if direction < 0 else "Scroll down",Rect2(x,y,9,16),func():
			scroll.scroll_vertical += direction*19; view._scroll[key] = scroll.scroll_vertical,false)
		# Actual scroll range updates the arrow art after layout and scrolling.
		var update := func():
			if not is_instance_valid(arrow): return
			var available: bool = scroll.scroll_vertical > 0 if direction < 0 else scroll.scroll_vertical < scroll.get_v_scroll_bar().max_value-scroll.size.y
			if arrow.has_meta("available") and arrow.get_meta("available") == available: return
			arrow.set_meta("available",available)
			for child in arrow.get_children(): child.queue_free()
			image(arrow,"arrows-green" if available else "arrows-red",Rect2(0,0,9,16),Rect2(0,0 if direction < 0 else 136,9,16))
		scroll.get_v_scroll_bar().value_changed.connect(func(_value): update.call())
		update.call_deferred()

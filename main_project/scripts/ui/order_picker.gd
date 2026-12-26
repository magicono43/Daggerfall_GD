extends Control
## A read-only inventory. Only the remote choices and Exit accept input.
## No remote collection, transfer lease or artificial item identity.
signal chosen(id: String)
var selected := 0
var buttons: Array[Button] = []
var details: Label

func display(shell: RefCounted,data: Dictionary) -> bool:
	var view: RefCounted = shell.inventory_view
	var art: RefCounted = shell.host.controller.providers.inventory_art
	if view==null or art==null or not art.resolve("inventory.frame").ok or view.context.get("layout")!="stock": return false
	var c: RefCounted = shell.core
	var player: Object = view.requester.get_ref()
	var equipment: Dictionary = c.items.equipment.projection(player,view.context)
	if not equipment.ok: return false
	var skin := preload("res://scripts/ui/inventory_classic.gd").new()
	skin.view = view
	skin.art = art
	size = Vector2(320,200)
	var shade := ColorRect.new()
	shade.color = Color.BLACK
	shade.position = Vector2(-4096,-4096)
	shade.size = Vector2(8192,8192)
	add_child(shade)
	skin.image(self,"frame",Rect2(0,0,320,200))
	skin.image(self,"backpack",Rect2(165,12,55,34))
	skin.image(self,"remote",Rect2(263,12,55,34))
	var pose: Dictionary = art.paperdoll(c,view.context,equipment)
	if pose.ok:
		var doll := preload("res://scripts/ui/inventory_paperdoll.gd").new()
		doll.configure(pose)
		doll.position = Vector2(49,13)
		doll.scale = Vector2(110,184)/doll.size
		add_child(doll)
	var entries: Dictionary = c.items.collections.projection(player,{"session":view.context.session,"context":view.context.context},view.context.inventory)
	var carried: Array = entries.entries.filter(func(r):return r.kind in ["weapon","armor","ammo"] and not r.state.equipped) if entries.ok else []
	details = skin.text(self,"",Rect2(225,145,80,74))
	details.scale = Vector2.ONE*0.43
	details.clip_text = true
	details.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for side in 2:
		var records: Array = carried if side==0 else data.previews
		for i in 16:
			var point := Vector2(172+98*side+25*(i%2),48+19*(i/2))
			var rect := Rect2(point,Vector2(25,19))
			var cell := skin.image(self,"frame",rect,skin.CUTOUTS[i])
			if i>=records.size() or cell==null: continue
			skin.icon(cell,records[i],rect.size)
			if side==1: _button(rect,data.labels[i],data.responses[i],i)
	_button(Rect2(222,178,39,22),"","cancel",-1)
	return buttons.size()==data.labels.size()+1

func _button(rect: Rect2, title: String, id: String, index: int) -> void:
	var button := Button.new()
	button.flat = true
	button.position = rect.position
	button.size = rect.size
	button.tooltip_text = title
	button.set_meta("accessible_label",title)
	for style in ["normal","pressed","hover","disabled"]: button.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	var outline := StyleBoxFlat.new()
	outline.bg_color = Color.TRANSPARENT
	outline.border_color = Color("c4b751")
	outline.set_border_width_all(1)
	button.add_theme_stylebox_override("focus",outline)
	button.focus_entered.connect(func():
		selected = index
		details.text = title)
	button.mouse_entered.connect(func(): details.text = title)
	button.pressed.connect(func(): chosen.emit(id))
	buttons.append(button)
	add_child(button)

func navigate(code: int) -> void:
	var target := selected+int({KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-2,KEY_DOWN:2}[code])
	buttons[clampi(target,0,buttons.size()-2)].grab_focus()

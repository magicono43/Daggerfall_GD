extends "res://tests/creation_fit_cases.gd"
## Human review follow-up. Use the real creator, inventory and J window.
const Info = preload("res://scripts/ui/inventory_info.gd")

func exercise(audit: RefCounted) -> void:
	if not await prepare_title(audit): return
	if not await popups(): return
	if stage == "created-popup":
		observations.created_complete = true
		return
	if not await build("list") or not await submit_game(): return
	if not await inventory_check(): return
	await tap(KEY_J)
	var reader: Control = core.world.readables._view
	check("J enters notebook",true,is_instance_valid(reader) and reader.active())
	if not is_instance_valid(reader) or not reader.active(): return
	await capture_page("notes")
	var img: Image = reader._art.get_image()
	observations.notes = [reader._stock_journal,img.get_pixel(14,137).a,img.get_pixel(315,113).a,img.get_pixel(130,97).a]
	check("stock page and both torn edges", [true,0.0,0.0,1.0],observations.notes)
	await tap(KEY_ESCAPE)
	check("notes close",true,shell.windows.top().is_empty())
	observations.created_complete = true

func popups() -> bool:
	view = await enter_creator()
	if view == null: return false
	var point := Vector2(-1,-1)
	for y in range(48,110):
		for x in range(50,140):
			if view.inputs.race_at(Vector2(x,y)) == "breton" and view.inputs.race_at(Vector2(x+2,y+2)) == "breton":
				point = Vector2(x+1,y+1)
				break
		if point.x >= 0: break
	if point.x < 0: return false
	for attempt in 2:
		await point_click(view._page.get_global_transform_with_canvas()*(point*2+Vector2.ONE))
		if not view._buttons.has("confirm/no"): return false
		if attempt == 0:
			if not await hit("confirm/no"): return false
		else:
			var no: Button = view._buttons["confirm/no"]
			observations.no = [no.has_focus(),no.get_theme_stylebox("focus").get_class(),no.tooltip_text]
			check("mouse reopened without stale No focus or tooltip",true,not no.has_focus() and no.tooltip_text.is_empty() and not view.navigation_focus)
			var panel: Panel = no.get_parent()
			var body: ScrollContainer = panel.get_child(0)
			check("race response fits above buttons",true,not body.get_v_scroll_bar().visible and body.position.y+body.get_child(0).get_minimum_size().y <= no.position.y)
			await capture_page("reopened")
			await tap(KEY_TAB)
			var focused: Control = host.get_viewport().gui_get_focus_owner()
			check("Tab restores visible keyboard focus",true,focused is Button and not focused.get_theme_stylebox("focus") is StyleBoxEmpty)
			var move := InputEventMouseMotion.new()
			move.position = no.get_global_rect().get_center()
			move.relative = Vector2.ONE
			host.get_viewport().push_input(move,true)
			await settle()
			check("motion hides ring without losing navigation",true,is_instance_valid(focused) and focused.has_focus() and focused.get_theme_stylebox("focus") is StyleBoxEmpty)
	if not await hit("confirm/yes"): return false
	observations.gender = view._buttons["gender/male"].tooltip_text
	for id in ["gender/male","gender/female"]:
		check("no repeated caption "+id,"",view._buttons[id].tooltip_text)
	await capture_page("gender")
	if stage == "created-popup": return true
	if not await hit("gender/female"): return false
	for id in ["choice/list","choice/questionnaire"]:
		check("class method "+id,"",view._buttons[id].tooltip_text)
	if not await hit("choice/list") or not await hit("preset/class-00"): return false
	check("readable class row has no duplicate caption","",view._buttons["preset/class-00"].tooltip_text)
	await tap(KEY_END)
	var last: Button = view._buttons["preset/custom"]
	if not last.has_focus(): return false
	await point_click(last.get_global_rect().get_center(),0,true)
	if not view._buttons.has("skill/primary/0"): return false
	check("blank skill and HP actions keep help",true,not view._buttons["skill/primary/0"].tooltip_text.is_empty() and not view._buttons["hp/up"].tooltip_text.is_empty())
	check("named panel has no duplicate caption","",view._buttons["custom/panel/1"].tooltip_text)
	if not await hit("skill/primary/0"): return false
	await tap(KEY_ESCAPE)
	var skill: Button = view._buttons["skill/primary/0"]
	skill.grab_focus()
	await settle()
	check("mouse focus stays quiet after picker dismissal",true,not view.navigation_focus and skill.get_theme_stylebox("focus") is StyleBoxEmpty)
	await capture_page("custom")
	joy(JOY_BUTTON_DPAD_DOWN,true)
	joy(JOY_BUTTON_DPAD_DOWN,false)
	await settle()
	var active: Control = host.get_viewport().gui_get_focus_owner()
	check("controller restores focus on the custom sheet",true,view.navigation_focus and active is Button and not active.get_theme_stylebox("focus") is StyleBoxEmpty)
	await mouse_click(view._page_frame.menu_button)
	check("mouse menu suppresses ring",true,not view.navigation_focus and view._page_frame._close.get_theme_stylebox("focus") is StyleBoxEmpty)
	if not await hit("exit"): return false
	return title("after exit","new_game")

func inventory_check() -> bool:
	await tap(KEY_B)
	var inv: RefCounted = shell.inventory_view
	if not inv.active(): return false
	if not inv.buttons.has("filter-misc"): return false
	await mouse_click(inv.buttons["filter-misc"])
	await mouse_click(inv.buttons["mode-info"])
	var rows := possessions()
	var art: RefCounted = host.controller.providers.inventory_art
	observations.items = []
	for row in rows:
		var icon: Dictionary = art.item_icon(row)
		observations.items.append([row.profile,row.kind,row.material,row.category,icon.ok,Info.describe(inv,row,true),Info.describe(inv,row)])
	var book: Dictionary = rows.filter(func(r): return r.kind == "spellbook")[0]
	var cell: Button = inv.buttons.get("item-carried-"+book.id.category+"-"+book.id.number)
	var icon: Dictionary = art.item_icon(book)
	check("Spellbook template supplies TEXTURE.209 record 4",4,icon.get("record",-1))
	check("stock carried Spellbook displays cached texture",true,icon.ok and is_instance_valid(cell) and cell.get_children().any(func(n): return n is TextureRect and n.texture == icon.texture))
	var counts := [art._icons.size(),art._book_visuals.size()]
	var same := true
	for i in 16:
		if art.item_icon(book).get("texture") != icon.get("texture"): same = false
	check("Spellbook reuses the same image",true,same and counts == [art._icons.size(),art._book_visuals.size()])
	var replaced := book.duplicate(true)
	replaced.visual = rows.filter(func(r): return r.profile == expected_weapon)[0].visual
	check("explicit art wins over derived Spellbook",true,art.item_icon(replaced).get("texture") != icon.get("texture"))
	await capture_page("bag")
	await mouse_click(inv.buttons["filter-equipment"])
	var weapon: Dictionary = rows.filter(func(r): return r.profile == expected_weapon)[0]
	description_cases(inv,weapon,book)
	await hover_layout(inv,weapon)
	var control: Button = inv.buttons.get("item-carried-"+weapon.id.category+"-"+weapon.id.number)
	if not is_instance_valid(control): return false
	control.grab_focus()
	await settle()
	var details: Label = inv._pane_nodes["hover-details"]
	check("steel shortsword hover shows damage and wear",true,"1 - 8 damage" in details.text and "Condition: New" in details.text)
	var hover := details.text
	check("short hover restores stock spacing",7,details.get_theme_constant("line_spacing"))
	check("all weapon hover lines fit",details.get_line_count(),details.get_visible_line_count())
	await capture_page("weapon-hover")
	await mouse_click(control)
	observations.weapon = [hover,inv.feedback]
	check("weapon Info includes damage and exact wear",true,"1 - 8 points of damage" in inv.feedback and "450 / 450" in inv.feedback)
	await capture_page("weapon")
	if not inv.buttons.has("notice/dismiss"): return false
	await mouse_click(inv.buttons["notice/dismiss"])
	inv.close()
	await settle()
	return true

func hover_layout(inv: RefCounted, weapon: Dictionary) -> void:
	var skin := preload("res://scripts/ui/inventory_classic.gd").new()
	skin.details = inv._pane_nodes["hover-details"]
	skin.view = inv
	skin.art = host.controller.providers.inventory_art
	var sample := weapon.duplicate(true)
	sample.profile = "dfu-item-112"
	sample.definition.record = sample.profile
	sample.kind = "armor"
	sample.category = "plate"
	sample.material = "daedric"
	sample.condition = 300
	sample.weight_kg = 10.5
	skin.detail_text(Info.describe(inv,sample,true))
	await settle()
	var label := skin.details
	observations.hover_layout = [label.text,label.get_line_count(),label.get_visible_line_count(),str(label.size),label.get_line_height(),label.get_theme_constant("line_spacing")]
	await capture_page("armor-text")
	check("long worn shield description fits",label.get_line_count(),label.get_visible_line_count())

# Detached inspection projections use the stock DATA and UI. No grants
# or mutations to the created character are needed for these combinations.
func description_cases(inv: RefCounted, weapon: Dictionary, spellbook: Dictionary) -> void:
	var record := weapon.duplicate(true)
	var samples := []
	observations.descriptions = samples
	for row in [[113,"iron","0 - 5"],[118,"daedric","7 - 18"],[129,"steel","4 - 16"],[130,"steel","4 - 18"]]:
		record.profile = "dfu-item-"+str(row[0])
		record.definition.record = record.profile
		record.material = row[1]
		var text := Info.describe(inv,record)
		samples.append(text)
		check("material damage "+record.profile,true,(row[2]+" points of damage") in text)
	for row in [[102,"leather","",3],[102,"chain","",6],[102,"plate","steel",9],[102,"plate","daedric",21],[109,"plate","iron",1],[112,"plate","daedric",4]]:
		record.kind = "armor"
		record.profile = "dfu-item-"+str(row[0])
		record.definition.record = record.profile
		record.category = row[1]
		record.material = row[2]
		var text := Info.describe(inv,record)
		samples.append(text)
		var rating := "+%d to armor" % row[3]
		check(record.profile+" "+row[1]+" "+row[2]+" rating",true,(rating+" rating") in text and rating in Info.describe(inv,record,true))
	record = weapon.duplicate(true)
	record.condition = 0
	check("broken physical item",true,"Broken (0 / 450)" in Info.describe(inv,record))
	record.state.enchanted = true
	record.state.knowledge = {"identity":false}
	record.material = "daedric"
	var hidden := Info.describe(inv,record)
	check("hidden item omits revealing amounts",true,not "Daedric" in hidden and not "damage" in hidden and not "Worth" in hidden)
	record = weapon.duplicate(true)
	record.profile = "dfu-item-131"
	record.definition.record = record.profile
	record.kind = "ammo"
	record.quantity = 12
	record.weight_kg = 0.125
	var arrows := Info.describe(inv,record,true)
	samples.append(arrows)
	check("arrow stack total without condition",true,"Weight: 1.50 kg" in arrows and not "Condition:" in arrows)
	record = spellbook.duplicate(true)
	record.quantity = 4
	record.weight_kg = 0.5
	var stack := Info.describe(inv,record)
	check("stack worth and whole kilograms",true,"Worth: 200 gold" in stack and "Weight: 2 kilograms" in stack)
	record.kind = "book"
	record.category = "neutral"
	record.profile = "book-0"
	record.definition.record = "dfu-item-277"
	record.quantity = 1
	var book := Info.describe(inv,record)
	samples.append(book)
	var header: Dictionary = core.items.utility.disclosure(record,"en")
	check("localized title and author",true,header.has("author") and book.begins_with(header.name+" by "+header.author) and "Worth:" in book and "Weight:" in book)
	var rules := preload("res://scripts/data/item_equipment.gd").new()
	var policy: Dictionary = core.items.definitions.query("item.equipment","profiles","item-info").record.value.duplicate(true)
	policy.records.book = 1009
	check("optional book description binding","",rules.validate_record("item-info",policy))
	policy.records.book = -1
	check("invalid book description rejected",false,rules.validate_record("item-info",policy).is_empty())
	var literal := "%wdm points of damage"
	check("inserted text stays literal",literal,Info.expand_line("%it",{"%it":literal},true).text)

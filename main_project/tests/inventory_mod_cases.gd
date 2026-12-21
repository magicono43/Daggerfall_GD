extends RefCounted
## Extra package contributions for the same stress harness and entry points.
const Media = preload("res://tests/replacement_fixture.gd")
const Native = preload("res://scripts/session/native_local_provider.gd")
const M2 = preload("res://scripts/session/m2_entry_provider.gd")
const TINT := Color("6046a6")
var old_hover: Callable
var old_focus: Callable
var old_input: Callable
var invalid_policy := false
var unit_nanokg := 2500000000

class CustomAdmission extends "res://scripts/session/native_local_provider.gd":
	func collection_admit(plan: Dictionary) -> Dictionary:
		return {"ok":plan.has("before") and plan.has("after")}

class ArtContext:
	var media := preload("res://scripts/data/media_replacements.gd").new()
	var definitions := preload("res://scripts/data/definition_registry.gd").new()
	var classic: RefCounted

## Small media-only candidate. An export may be a valid PNG but too small
## to supply Inventory's fixed atlas regions. Repair the package in place.
func _art_candidates(h, controller: RefCounted) -> bool:
	var root: String = h.sandbox.path_join("inventory-sheets")
	var folder := root.path_join("Mods/Sheets")
	var package: Dictionary = h.manifest("inventory.sheets")
	package.content = ["export.json","target.json"]
	package.capabilities = ["data.media-v1"]
	h.write(folder.path_join("mod.json"),JSON.stringify(package))
	h.write(folder.path_join("export.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("texture","sheet.png")])))
	h.write(folder.path_join("target.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("inventory.selected","inventory.sheets","texture")])))
	DirAccess.make_dir_recursive_absolute(root.path_join("settings"))
	var mods := preload("res://scripts/mod/mod_configuration.gd").new(controller.storage.adapter,root)
	var providers := ArtContext.new()
	providers.classic = controller.providers.classic
	var registry := providers.definitions
	var art := preload("res://scripts/av/inventory_art.gd").new()
	if not art.declare(providers).ok or not registry.register_adapter(providers.media,"",[]).ok or not mods.initialize().ok: return false
	var file := folder.path_join("sheet.png")
	if Image.create(320,100,false,Image.FORMAT_RGBA8).save_png(file) != OK: return false
	mods.rescan()
	if not mods.edit("inventory.sheets","toggle").ok: return false
	var bad := registry.prepare(mods)
	var correct: bool = not bad.ok and bad.get("issues",[]).any(func(issue): return issue.source == "inventory.selected" and issue.reason.contains("320x140"))
	h.check("short selection sheet cannot publish",true,correct and not registry.check_commit(bad.ticket,mods).ok and registry.content_ticket() == -1)
	if not correct: h.observations.sheet_issues = bad.get("issues",[])
	if Image.create(320,200,false,Image.FORMAT_RGBA8).save_png(file) != OK: return false
	mods.rescan()
	var valid := registry.prepare(mods)
	var fresh: bool = valid.ok and not registry.check_commit(bad.ticket,mods).ok and registry.check_commit(valid.ticket,mods).ok
	h.check("repaired atlas gets a new usable candidate",true,fresh)
	if not fresh: h.observations.repaired_issues = valid.get("issues",[])
	registry.dispose()
	art.dispose()
	return correct and fresh

func install(h, controller: RefCounted, package: Dictionary, root: String, view: Dictionary, count: int) -> bool:
	if not _art_candidates(h,controller): return false
	var provenance := {"source":"Controlled Inventory review"}
	package.capabilities.append_array(["data.item-capacity-tender-v1","data.media-v1"])
	package.content.append_array(["weights.json","policy.json","art.json","targets.json"])
	var weights := [{"id":"weight-dfu-item-113","value":{"schema":"item-capacity-tender-v1","kind":"weight","profile":"dfu-item-113","exempt":false,"nanokg":2000000000,"provenance":provenance}},
		{"id":"weight-dfu-item-115","value":{"schema":"item-capacity-tender-v1","kind":"weight","profile":"dfu-item-115","exempt":true,"nanokg":null,"provenance":provenance}}]
	h.write(root.path_join("weights.json"),JSON.stringify({"domain":"item.capacity-tender","path":"profiles","operation":"add","entries":weights}))
	var policy := {"schema":"item-collections-v1","kind":"template","template":"dfu-item-115","type":"weapon","eligible":true,"cap":4,"provenance":provenance}
	h.write(root.path_join("policy.json"),JSON.stringify({"domain":"item.collections","path":"policies","operation":"add","entries":[{"id":"template-dfu-item-115","value":policy}]}))
	var loose: String = controller.mods.root.path_join("Overrides")
	invalid_policy = count == 32
	if invalid_policy:
		package.content.append("z-bad-type.json")
		h.write(root.path_join("z-bad-type.json"),JSON.stringify({"domain":"item.collections","path":"policies","operation":"patch","entries":[{"id":"template-dfu-item-115","value":{"type":"missing-weapon"}}]}))
	h.write(loose.path_join("cap.json"),JSON.stringify({"domain":"item.collections","path":"policies","operation":"patch","entries":[{"id":"template-dfu-item-115","value":{"cap":2}}]}))
	if count > 64:
		# A one-milligram carry cost remains below 0.005 kg for the whole
		# stress population. The physical item weight is unchanged.
		unit_nanokg = 1000
		h.write(loose.path_join("accounting.json"),JSON.stringify({"domain":"item.capacity-tender","path":"profiles","operation":"patch","entries":[{"id":"baseline-accounting","value":{"quantum_nanokg":1000,"display_places":6}}]}))
	h.write(loose.path_join("weights.json"),JSON.stringify({"domain":"item.capacity-tender","path":"profiles","operation":"patch","entries":[{"id":"weight-dfu-item-113","value":{"nanokg":unit_nanokg}}]}))
	view.equipment_icon_margin = 6
	view.carried_mode = "use"
	view.inventory.show_all = true
	h.write(loose.path_join("inventory-view.json"),JSON.stringify({"domain":"item.equipment","path":"profiles","operation":"patch","entries":[{"id":"stock-view","value":view}]}))
	h.write(root.path_join("art.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("highlight","chosen.png")])))
	h.write(root.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("inventory.selected","equipment.test","highlight")])))
	var image := Image.create(320,200,false,Image.FORMAT_RGBA8)
	image.fill(TINT)
	return image.save_png(root.path_join("chosen.png")) == OK

func recover(h,controller: RefCounted) -> bool:
	if not invalid_policy: return true
	var failed: Dictionary = controller.prepared_content
	var registry: RefCounted = controller.providers.definitions
	var issues: Array = failed.get("issues",[]).filter(func(issue): return issue.get("target") == "missing-weapon")
	h.check("broken template blocks publication",true,not failed.ok and registry.content_ticket() == -1)
	var precise: bool = issues.size() == 1 and issues[0].omittable and issues[0].get("provider",{}).get("provider") == "equipment.test"
	h.check("bad type attributed to the package despite the later loose cap",true,precise)
	if not precise:
		h.observations.policy_issues = failed.get("issues",[])
		return false
	if not registry.omit(issues[0].token,failed.ticket,controller.mods).ok: return false
	controller.check_content()
	h.check("rebuild invalidates old ticket and restores valid policy",true,controller.prepared_content.ok and not registry.check_commit(failed.ticket,controller.mods).ok)
	return controller.prepared_content.ok

func population(h,host: Control,rows: Dictionary,load_view: Dictionary) -> bool:
	var registry: RefCounted = h.item_owner.definitions
	var weight: Dictionary = registry.query("item.capacity-tender","profiles","weight-dfu-item-113")
	var display: Dictionary = registry.query("item.equipment","profiles","stock-view")
	if not weight.ok or not display.ok: return false
	h.check("loose mass wins over package, leaves package exemption field",["@loose","equipment.test",unit_nanokg],[weight.record.fields.nanokg.provider,weight.record.fields.exempt.provider,int(weight.record.value.nanokg)])
	var units: int = unit_nanokg / int(load_view.accounting.quantum_nanokg)
	var expected: int = rows.entries.filter(func(r): return r.profile == "dfu-item-113").size()*units
	h.check("carried load applies both explicit and exempt weights",expected,load_view.load)
	var policy: Dictionary = h.item_owner.collections.eligibility(h.controlled,h.view_context(),rows.entries[1].id)
	if not policy.ok: return false
	h.check("resolved eligibility and cap credit the template", [true,2,"Controlled Inventory review"], [policy.eligible,policy.cap,policy.provenance.source])
	h.check("type default remains visible",false,policy.contract.eligible)
	h.check("opt-in is not inherited by custom admission",[true,true,false],[Native.new(host.session_shell).collection_admission_context_only({}),M2.new(host.session_shell).collection_admission_context_only({}),CustomAdmission.new(host.session_shell).collection_admission_context_only({})])
	h.check("locked inventory publication",true,registry.content_ticket() >= 0 and display.record.value.provider == "equipment.test")
	return expected == load_view.load

func _icon(h, button: Button, where: String) -> void:
	var art: TextureRect = button.get_parent().artwork
	h.check(where+" icon respects the six pixel margin",true,is_instance_valid(art) and art.size.x <= 13.001 and art.size.y <= 7.001 and (art.position+art.size/2).is_equal_approx(Vector2(12.5,9.5)))

func opened(h,host: Control,stress: RefCounted,ids: Array) -> void:
	var inv: RefCounted = stress.inv
	if ids.size() > 64:
		var carry: Label = inv._pane_nodes["carry-readout"]
		h.check("positive milligram load is visible at configured precision","0."+str(stress.report.load_units).pad_zeros(6),carry.text.get_slice(" / ",0))
		h.check("precise load fits backpack",true,carry.get_theme_font("font").get_string_size(carry.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x*carry.scale.x <= 54.01)
		# Exercise the two sides of the rounding boundary on a detached
		# projection. No change to the actor, collection or cached total.
		var capacity: Dictionary = h.item_owner.capacity.projection(h.controlled,inv.context,inv.context.inventory)
		var skin := preload("res://scripts/ui/inventory_classic.gd").new()
		skin.view = inv
		var limit: int = capacity.capacity / 1000000
		capacity.load = capacity.capacity-1
		h.check("one milligram below capacity",str(limit-1)+".999999 / "+str(limit),skin._carry_text(capacity))
		capacity.load = capacity.capacity+1
		h.check("one milligram above capacity",str(limit)+".000001 / "+str(limit),skin._carry_text(capacity))
	h.check("published carried mode and extra tab",true,inv.mode == "use" and inv.buttons.has("filter-all") and h.view_factory.calls > 0)
	var chosen: Dictionary = host.controller.providers.inventory_art.resolve("inventory.selected")
	h.check("selected sheet is the package image",true,chosen.ok and chosen.provenance.provider == "equipment.test" and chosen.texture.get_image().get_pixel(226,103).is_equal_approx(TINT))
	var first: Button = inv.buttons[stress.key(ids[0])]
	_icon(h,first,"initial")

func before_scroll(first: Button) -> void:
	old_hover = first.mouse_entered.get_connections()[-1].callable
	old_focus = first.focus_entered.get_connections()[-1].callable
	old_input = first.gui_input.get_connections()[-1].callable

func mode(h,host: Control,inv: RefCounted,action: String) -> void:
	var art: RefCounted = host.controller.providers.inventory_art
	var correct := true
	for name in ["info","equip","remove","use"]:
		var target := "inventory.selected" if name == action else "inventory.frame"
		var sprite: TextureRect = inv._pane_nodes.get("mode-"+name)
		correct = correct and is_instance_valid(sprite) and sprite.texture.atlas == art.resolve(target).texture
	h.check("published highlight on "+action,true,correct)

func at_end(h,stress: RefCounted,ids: Array) -> void:
	if ids.size() <= 64: return
	var inv: RefCounted = stress.inv
	var last: Button = inv.buttons[stress.key(ids.back())]
	_icon(h,last,"recycled")
	last.grab_focus()
	var previous: Dictionary = inv.hovered.duplicate(true)
	old_hover.call()
	h.check("recycled hover cannot show a previous item",previous,inv.hovered.duplicate(true))
	old_focus.call()
	h.check("recycled focus cannot select a previous item",ids.back(),inv.selection.get("id"))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	var submissions: int = inv.shell.host.controller.providers.creation_art.click_submissions
	old_input.call(click)
	h.check("recycled right click cannot open a quantity dialog",true,inv.active() and inv.quantity_draft.is_empty() and inv.shell.host.controller.providers.creation_art.click_submissions == submissions)

func capacity(h,host: Control,stress: RefCounted) -> void:
	var inv: RefCounted = stress.inv
	var before: String = inv._pane_nodes["carry-readout"].text
	var generation: int = inv._generation
	h.controlled.capacity_bonus += 7
	h.controlled.revision += 1
	inv.buttons["mode-use"].pressed.emit()
	await stress.settle(host)
	var after: String = inv._pane_nodes["carry-readout"].text
	h.check("changed provider refreshes live carry readout",true,inv._generation > generation and int(after.get_slice("/",1)) == int(before.get_slice("/",1))+7)
	generation = inv._generation
	inv.buttons["mode-equip"].pressed.emit()
	await stress.settle(host)
	h.check("unchanged provider resumes switching in place",generation,inv._generation)
	h.controlled.capacity_bonus -= 7
	h.controlled.revision += 1

func stack(h,ctx: Dictionary,ids: Array) -> bool:
	var items: RefCounted = h.item_owner
	var request: Dictionary = h.grant_request("dfu-item-115","player",1)
	var made: Dictionary = items.construct(h.controlled,request)
	if not made.ok: return false
	var insertion: Dictionary = h.request().merged({"action":"insert","id":made.record.id,"quantity":1,"destination":ctx.inventory,"mode":"automatic"})
	var result: Dictionary = items.collections.execute(h.controlled,insertion)
	if not result.ok or not items.accept_inventory_grant(h.controlled,request,insertion).ok: return false
	var first: Dictionary = items.inspect(h.scope,ids[1])
	h.check("template override stacks into the first eligible weapon",true,first.ok and first.record.quantity == 2 and not items.inspect(h.scope,made.record.id).ok)
	return true

## The same published factory also serves layouts without classic artwork.
func custom_layout(h,host: Control,stress: RefCounted) -> bool:
	var shell: RefCounted = host.session_shell
	var context: Dictionary = h.view_context("companion")
	if not shell.bind_inventory(h.controlled,context).ok or not shell.open_inventory().ok: return false
	await stress.settle(host)
	var view: RefCounted = shell.inventory_view
	if not view.active() or view._classic: return false
	var first: Button = view.buttons.get("slot-rune-first")
	var second: Button = view.buttons.get("slot-rune-second")
	h.check("published custom slots retain their own labels",true,is_instance_valid(first) and is_instance_valid(second) and first.text.begins_with("First rune") and second.text.begins_with("Second rune"))
	var generation: int = view._generation
	view.buttons["mode-info"].pressed.emit()
	await stress.settle(host)
	h.check("native layout refreshes its selected label",true,view._generation > generation and view.buttons["mode-info"].text == "> Info" and view.buttons["mode-use"].text == "Use")
	view.close()
	await stress.settle(host)
	return not view.active()

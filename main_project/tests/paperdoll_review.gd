extends RefCounted
## Use the independently named classic file or the authored export for pixel
## expectations. Never generate expected colors from the selected composite.
const Doll = preload("res://scripts/av/paperdoll_compositor.gd")
const Layout = preload("res://scripts/data/item_paperdoll.gd")
const Media = preload("res://tests/replacement_fixture.gd")
const Equip = preload("res://tests/ph_inventory_equip.gd")
const Pixels = preload("res://tests/pointer_focus_cases.gd")
const PACKAGE = "doll.review"
const TARGET = "inventory.doll.scbg07i0.img.0"
const POINTS = [Vector2i.ZERO,Vector2i(109,0),Vector2i(0,183),Vector2i(109,183),Vector2i(103,104),Vector2i(6,24)]

static func stock(h: RefCounted, pose: Dictionary) -> void:
	var art: RefCounted = h.host.controller.providers.inventory_art
	var actor: Dictionary = h.core.actors.appearance_projection(h.core.gates.session,h.core.player_actor)
	h.check("Breton control","breton",actor.race)
	h.check("PH dungeon file","SCBG07I0.IMG",pose.background_file)
	var image: Image = art.classic.paperdoll_image("SCBG07I0.IMG").image
	for p in POINTS:
		h.check("exposed stairs "+str(p),image.get_pixelv(p+Vector2i(8,7)),pose.image.get_pixelv(p))
		h.check("exposed non-target "+str(p),-1,pose.hits[p.y*110+p.x])
	if h.stage!="logic": return
	var policy: Dictionary = pose.policy.duplicate(true)
	var place := {"region":17,"area":"dungeon","location_type":-1}
	for data in [[-1,0,"dungeon",""],[62,12,"dungeon",""],[17,0,"dungeon","04"],[17,12,"dungeon","07"],
			[17,12,"exterior","08"],[17,-1,"exterior","00"],[61,-1,"exterior","03"],[33,-1,"exterior","06"]]:
		var input := {"region":data[0],"location_type":data[1],"area":data[2]}
		h.check("political precedence "+str(data),"" if data[3]=="" else "SCBG"+data[3]+"I0.IMG",Doll.geographic_file(policy,input))
	for type in [0,1,2,3,5,6,8]:
		h.check("town type "+str(type),"SCBG04I0.IMG",Doll.geographic_file(policy,place.merged({"location_type":type},true)))
	policy.geographic_backgrounds = false
	h.check("race mode","",Doll.geographic_file(policy,place))
	h.check("race mode resolves Breton","SCBG00I0.IMG",art.appearance_sources(actor).background_file)
	policy.erase("backgrounds")
	policy.erase("geographic_backgrounds")
	h.check("legacy profile","",Layout.validate("paperdoll-stock",policy))
	h.check("unmapped race fails",false,art.appearance_sources(actor.merged({"race":"missing"},true),"SCBG07I0.IMG").ok)
	h.check("unmapped portrait fails",false,art.appearance_sources(actor.merged({"portrait":"missing"},true),"SCBG07I0.IMG").ok)
	var rule: Dictionary = pose.policy.backgrounds.duplicate(true)
	rule.regions[17] = 9
	h.check("unsupported region art rejected",false,Layout.validate("paperdoll-stock",policy.merged({"backgrounds":rule})).is_empty())
	for files in [["SCBG08I0.IMG","VAMP00I0.CIF"],["WOLF00I0.IMG","WERE01I0.IMG"],["BOAR00I0.IMG","WERE00I0.IMG"]]:
		var transformed := actor.merged({"form":{"background":files[0],"head":files[1],"face":0}})
		var selected: Dictionary = art.appearance_sources(transformed,"SCBG07I0.IMG")
		h.check("form wins "+files[0],files[0],selected.get("background_file",""))
		if selected.ok:
			h.check("actual form image "+files[0],true,selected.background.image.get_data()==art.classic.paperdoll_image(files[0]).image.get_data())
	# Two selected pixels under a transparent and an erasing texel.
	var test := Doll.new(art)
	test._surface = Image.create(2,1,false,Image.FORMAT_RGBA8)
	test._surface.fill(Color.RED)
	test._hits = PackedInt32Array([3,3])
	var clear := Image.create(2,1,false,Image.FORMAT_RGBA8)
	clear.fill(Color.TRANSPARENT)
	test.blit({"image":clear,"mask":PackedByteArray([0,1]),"offset":Vector2i.ZERO},4)
	h.check("transparent retains, erase releases",[3,-1],Array(test._hits))
	h.check("transparent preserves foreground",Color.RED,test._surface.get_pixel(0,0))
	h.check("erase exposes background",0.0,test._surface.get_pixel(1,0).a)
	test.dispose()

var sample: Image
var offset := Vector2i(8,7)
var winner := PACKAGE

func export_image(h: RefCounted, folder: String, loose: bool) -> void:
	sample = Image.create(125,198,false,Image.FORMAT_RGBA8)
	sample.fill(Color("733949") if loose else Color("254b67"))
	for i in POINTS.size():
		var color := Color.from_hsv((i+int(loose))/7.0,0.85,1)
		sample.fill_rect(Rect2i(POINTS[i]+offset,Vector2i(5+i,4+i)),color)
	var file := "media/marker.png" if loose else "marker.png"
	DirAccess.make_dir_recursive_absolute(folder.path_join(file).get_base_dir())
	h.check("write native replacement",OK,sample.save_png(folder.path_join(file)))
	h.write(folder.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("marker",file)])))
	h.write(folder.path_join("targets.json"),JSON.stringify(Media.envelope("targets","patch" if loose else "add",[Media.target(TARGET,winner,"marker")])))

func layout(h: RefCounted, folder: String, crop: Array) -> void:
	h.write(folder.path_join("layout.json"),JSON.stringify({"domain":"item.equipment","path":"profiles","operation":"patch",
		"entries":[{"id":"paperdoll-stock","value":{"background_crop":crop}}]}))

func review(h: RefCounted, fixture: Dictionary) -> Dictionary:
	var c: RefCounted = h.host.controller
	var folder: String = c.mods.root.path_join("Mods/Backdrop")
	var loose: String = c.mods.root.path_join("Overrides")
	var package: Dictionary = h.manifest(PACKAGE)
	package.content = ["exports.json","targets.json"]
	package.capabilities = ["data.media-v1"]
	if h.stage=="doll-invalid":
		package.content.append("layout.json")
		package.capabilities.append("data.item-equipment-v1")
		layout(h,folder,[8,7,110,184])
	h.write(folder.path_join("mod.json"),JSON.stringify(package))
	export_image(h,folder,false)
	if h.stage=="doll-loose":
		offset = Vector2i(9,8)
		winner = "@loose"
		layout(h,loose,[9,8,110,184])
		export_image(h,loose,true)
	if h.stage=="doll-invalid":
		h.write(folder.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target(TARGET,PACKAGE,"absent")])))
		h.write(loose.path_join("unrelated.json"),JSON.stringify(Media.envelope("targets","patch",[{"id":TARGET,"value":{"type":"image"}}])))
		# Loose input is frozen at first intake. Only the package changes on retry.
		var short := Image.create(124,198,false,Image.FORMAT_RGBA8)
		DirAccess.make_dir_recursive_absolute(loose.path_join("media"))
		short.save_png(loose.path_join("media/short.png"))
		h.write(loose.path_join("exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("short","media/short.png")])))
		h.write(loose.path_join("targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("inventory.doll.scbg02i0.img.0","@loose","short")])))
	c.mods.rescan()
	c.mods.edit(PACKAGE,"toggle")
	c.select_folder(fixture.classic_source)
	var registry: RefCounted = c.providers.definitions
	if h.stage=="doll-invalid":
		var issues: Array = c.prepared_content.get("issues",[])
		h.observations.missing = issues
		h.check("missing export attributed to mod",true,not c.prepared_content.ok and registry.content_ticket()<0 and issues.any(func(i): return i.reason.contains("Missing exact provider/export") and i.get("provider",{}).get("provider")==PACKAGE))
		export_image(h,folder,false)
		layout(h,folder,[8,7,109,184])
		c.mods.rescan()
		c.check_content()
		issues = c.prepared_content.get("issues",[])
		h.observations.invalid_crop = issues
		h.check("mismatched crop rejects before publication",true,not c.prepared_content.ok and registry.content_ticket()<0 and issues.any(func(i): return i.reason.contains("Matching bounded background crop")))
		layout(h,folder,[16,7,110,184])
		c.mods.rescan()
		c.check_content()
	h.check("valid media and structural layout publish",true,c.prepared_content.ok)
	if not c.prepared_content.ok:
		h.observations.failure = c.prepared_content
		return h.result()
	c.continue_to_menu("run")
	h.host.render()
	h.shell.synchronize_startup()
	var art: RefCounted = c.providers.inventory_art
	var selected: Dictionary = c.providers.media.resolve(TARGET,"image")
	h.check("locked",true,c.mods.locked and registry.preparation_gate().kind=="locked")
	h.check("export source",winner,selected.provenance.provider)
	h.check("target winner",winner,selected.target_record.fields.asset.provider)
	if h.stage=="doll-invalid": h.check("later independent edit survives","@loose",selected.target_record.fields.type.provider)
	h.check("resolved source",winner,art.doll_source("SCBG07I0.IMG").provenance.provider)
	h.check("other image untouched","classic",art.doll_source("SCBG00I0.IMG").provenance.provider)
	h.observations.winner = selected.provenance
	h.start_scenario()
	await h.wait_entry()
	await h.frames(5)
	h.check("real PH entry",true,h.core.snapshot().ready)
	if not h.core.snapshot().ready: return h.result()
	var scope: String = h.core.snapshot().session
	var hold: int = h.core.gates.acquire("doll-review",scope,["simulation"])
	h.shell.focus_changed(true)
	if h.stage=="doll-invalid":
		var bad: Dictionary = art.doll_source("SCBG02I0.IMG")
		h.check("late size refusal",true,not bad.ok and bad.reason.contains("native image dimensions"))
		var model: Dictionary = preload("res://scripts/ui/character_sheet_model.gd").read(h.shell)
		h.check("late out-of-image refusal",true,model.ok and not model.pose.ok and model.pose.reason.contains("crop"))
		await h.press(KEY_B)
		h.check("inventory keeps slot fallback",true,h.shell.inventory_view.active() and not h.shell.inventory_view._pane_nodes.has("paperdoll") and h.shell.inventory_view.buttons.has("slot-right-hand"))
		h.shell.inventory_view.close()
		await h.frames(3)
	else:
		await windows(h,art)
	h.core.gates.release(hold,"doll-review")
	h.check("review returns to gameplay",true,h.shell.windows.top().is_empty())
	if not h.shell.windows.top().is_empty():
		h.observations.unclosed = h.shell.windows.top()
		return h.result()
	await h.return_title()
	await h.frames(3)
	h.check("no retired geography",{},h.core.world.spatial.location_classification(scope))
	h.check("session releases pose only",true,art.doll_compositor==null and not art._doll_sources.is_empty())
	# End of this isolated provider's useful lifetime. Shutdown is idempotent.
	art.dispose()
	h.check("provider releases art",true,art.doll_compositor==null and art._textures.is_empty() and art._doll_sources.is_empty() and art._baselines.is_empty())
	return h.result()

func windows(h: RefCounted, art: RefCounted) -> void:
	await h.press(KEY_N)
	await settle(h)
	var sheet: Control = h.shell.character_view
	h.check("sheet opens",true,sheet.active() and sheet.model.pose.get("ok",false))
	if not sheet.active() or not sheet.model.pose.get("ok",false): return
	var builds: int = art.doll_compositor.builds
	await h.press(KEY_B)
	await settle(h)
	var inv: RefCounted = h.shell.inventory_view
	h.check("sheet to inventory",true,inv.active() and inv._pane_nodes.has("paperdoll"))
	if not inv.active() or not inv._pane_nodes.has("paperdoll"): return
	var gear: Array = h.core.items.collections._records(inv.context.inventory).filter(func(i): return i.profile=="dfu-item-113" and i.material=="steel")
	h.check("dagger present",true,not gear.is_empty())
	if gear.is_empty(): return
	var button: Button = inv.buttons[Equip.cell(gear[0])]
	# Activate the stock cell. Exercise the physical hit surface separately
	# below using the equipped dagger's actual visible coordinates.
	button.pressed.emit()
	await settle(h)
	var doll: Control = inv._pane_nodes.paperdoll
	h.check("one gear change",builds+1,art.doll_compositor.builds)
	var index: int = doll.pose.hits.find(0)
	h.check("dagger pixel hit",true,index>=0 and doll.pose.entries[doll.hit(Vector2(index%110,index/110))].id==gear[0].id)
	if index<0: return
	await markers(h,doll,"inventory")
	var texture: Texture2D = doll.pose.texture
	inv.close()
	await settle(h)
	h.check("back to sheet",true,sheet.active() and sheet.model.pose.texture==texture)
	if not sheet.active(): return
	await markers(h,sheet._canvas.get_node("PaperDoll"),"sheet")
	await h.press(KEY_B)
	await settle(h)
	inv.buttons["mode-remove"].pressed.emit()
	await settle(h)
	if DisplayServer.get_name()=="headless":
		inv._pane_nodes.paperdoll.item_right_clicked.emit(0)
		await h.frames(3)
	else: await Equip.right_click(h)
	await settle(h)
	h.check("alternate activation removes weapon",true,inv._equipment.items.is_empty())
	inv.close()
	await settle(h)
	sheet.back()
	await settle(h)

func settle(h: RefCounted) -> void:
	# A slow draw can cover multiple physics ticks. Allow the foreground
	# transition and deferred layout to run before borrowing a view node.
	for i in 3: await h.host.get_tree().process_frame

func markers(h: RefCounted, node: Control, label: String) -> void:
	var screen: Image = await Pixels.frame(h,label)
	var image: Image = node.pose.image if node.has_method("hit") else node.texture.get_image()
	for p in POINTS:
		var expected: Color = sample.get_pixelv(offset+p)
		h.check(label+" marker "+str(p),expected,image.get_pixelv(p))
		if node.has_method("hit"): h.check("marker ignores pointer "+str(p),-1,node.hit(p))
		if screen!=null:
			var at: Vector2 = node.get_global_transform_with_canvas()*(Vector2(p)+Vector2(0.5,0.5))
			h.check(label+" rendered marker "+str(p),expected.to_html(false),screen.get_pixelv(Vector2i(at)).to_html(false))

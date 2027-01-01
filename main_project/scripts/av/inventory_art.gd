extends "res://scripts/av/creation_art.gd"
## Optional stock stone frame through the established replacement/lifetime path.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic
	media = providers.media
	definitions = providers.definitions
	if media == null: return {"ok":false,"reason":"Inventory art requires the media resolver."}
	for entry in [["book","BOOK00I0.IMG"],["notebook","LGBK00I0.IMG"]]:
		var target: String = "reading."+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not checked.ok: return checked
	for entry in [["open",384],["turn",362],["exit",360]]:
		var checked: Dictionary = media.register_target("reading."+entry[0],"audio",[],_sound_baseline.bind({"ordinal":entry[1]}))
		if not checked.ok: return checked
	for entry in [["gold",361],["paper",363]]:
		var cue: Dictionary = media.register_target("inventory.trade."+entry[0],"audio",[],_sound_baseline.bind({"ordinal":entry[1]}))
		if not cue.ok: return cue
	var letter: Dictionary = media.register_target("inventory.letter","image",[],_money_icon.bind(209,7))
	if not letter.ok: return letter
	var coin: Dictionary = media.register_target("inventory.coin.gold","image",[],_money_icon.bind(216,1))
	if not coin.ok: return coin
	var pickup: Dictionary = media.register_target("inventory.coin.pickup","audio",[],_sound_baseline.bind({"ordinal":361}))
	if not pickup.ok: return pickup
	for key in preload("res://scripts/data/equipment_sounds.gd").KEYS:
		var checked: Dictionary = media.register_target("inventory.equip."+key,"audio",[],_equip_baseline.bind(key))
		if not checked.ok: return checked
	# Native pixel extents used by the frame, selected tabs and Gold button,
	# and the bottom arrow at y=136. Larger replacement sheets are valid.
	for entry in [["frame","INVE00I0.IMG",Vector2i(320,200)],["selected","INVE01I0.IMG",Vector2i(320,140)],["arrows-green","INVE06I0.IMG",Vector2i(9,152)],["arrows-red","INVE07I0.IMG",Vector2i(9,152)]]:
		var target: String = "inventory."+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])),false,entry[2])
		if not checked.ok: return checked
	for entry in [["buy","INVE08I0.IMG"],["sell","INVE10I0.IMG"],["sell-gold","INVE11I0.IMG"],["cost","SHOP00I0.IMG"]]:
		var target: String = "inventory.trade-"+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not checked.ok: return checked
	for entry in [["backpack",9],["remote",2]]:
		var target: String = "inventory."+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind("INVE16I0.CIF",entry[1])))
		if not checked.ok: return checked
	for race in 8:
		var sources: Array = [["SCBG%02dI0.IMG" % race,0]]
		if race==0:
			for file in ["SCBG08I0.IMG","WOLF00I0.IMG","BOAR00I0.IMG","WERE00I0.IMG","WERE01I0.IMG"]: sources.append([file,0])
			for index in 16: sources.append(["VAMP00I0.CIF",index])
		for gender in 2:
			for dressed in 2: sources.append(["BODY%d%dI%d.IMG" % [gender,race,dressed],0])
			for face in 10: sources.append(["FACE%d%dI0.CIF" % [gender,race],face])
		for source in sources:
			var target := "inventory.doll."+str(source[0]).to_lower()+"."+str(source[1])
			var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.paperdoll_image.bind(source[0],source[1])))
			if not checked.ok: return checked
	return {"ok":true}

var _icons := {}
var _icon_ticket := -1
var _inventory_records := {}
var _book_visuals := {}
func _money_icon(archive: int, index: int) -> Dictionary:
	var source: Dictionary = classic.inventory_icon_source(archive,index)
	if not source.ok: return source
	source.pixels["ok"] = true
	var rgba: Dictionary = preload("res://scripts/data/classic_image.gd").new().rgba(source.pixels,source.colors,0)
	if not rgba.ok: return rgba
	var image := Image.create_from_data(rgba.width,rgba.height,false,Image.FORMAT_RGBA8,rgba.rgba)
	return {"ok":true,"image":image,"texture":ImageTexture.create_from_image(image)}
var _equip_clips := {}
var _equip_voices: Array[WeakRef] = []
var equip_submissions := 0
var last_equip_sound := ""
var pickup_submissions := 0
var last_pickup_target := ""
func play_coin_pickup(host: Node, target: String, playback: Node3D = null, session := "") -> void:
	if is_instance_valid(playback):
		var point: Vector3 = playback.listener.global_position if is_instance_valid(playback.listener) else Vector3.ZERO
		var result: Dictionary = playback.play(session,"inventory-coins-"+str(pickup_submissions+1),{"target":target},"interface",point,Callable(),false,1.0,true)
		if result.ok: pickup_submissions += 1; last_pickup_target = target
		return
	var instance: Dictionary = preload("res://scripts/av/replacement_instances.gd").audio(media.resolve(target,"audio"))
	if not instance.ok: return
	var player: AudioStreamPlayer = instance.player
	host.add_child(player); player.finished.connect(player.queue_free)
	_equip_voices = _equip_voices.filter(func(reference): return reference.get_ref() != null)
	_equip_voices.append(weakref(player)); player.play()
	pickup_submissions += 1; last_pickup_target = target
func _equip_baseline(key: String) -> Dictionary:
	var read: Dictionary = definitions.query("item.equipment","profiles","equip-sounds")
	if not read.ok: return read
	return _sound_baseline({"ordinal":int(read.record.value.clips[key])})
func equip_sound(record: Dictionary, layout: String) -> String:
	var read: Dictionary = definitions.query("item.equipment","profiles","equip-sounds")
	if not read.ok: return ""
	var policy: Dictionary = read.record.value
	if record.kind == "weapon": return policy.weapons.get(record.profile,"")
	if record.kind == "armor":
		var mapping: Dictionary = definitions.query("item.equipment","profiles",layout+"-"+record.profile)
		if record.profile in policy.plate_profiles or (mapping.ok and mapping.record.value.get("hand_role") == "shield"): return "plate"
		return policy.armor.get(record.category,"")
	return policy.types.get(record.kind,"")
func play_equip(host: Node, record: Dictionary, layout: String, playback: Node3D = null, session := "") -> void:
	var key := equip_sound(record,layout)
	if key.is_empty(): return
	if is_instance_valid(playback):
		var point: Vector3 = playback.listener.global_position if is_instance_valid(playback.listener) else Vector3.ZERO
		var submitted: Dictionary = playback.play(session,"inventory-equip-"+str(equip_submissions+1),{"target":"inventory.equip."+key},"interface",point,Callable(),false,1.0,true)
		if submitted.ok: equip_submissions += 1; last_equip_sound = key
		return
	# Standalone art inspections retain their existing host-owned interface cue.
	if not _equip_clips.has(key): _equip_clips[key] = media.resolve("inventory.equip."+key,"audio")
	var instance: Dictionary = preload("res://scripts/av/replacement_instances.gd").audio(_equip_clips[key])
	if not instance.ok: return
	var player: AudioStreamPlayer = instance.player
	host.add_child(player); player.finished.connect(player.queue_free)
	_equip_voices = _equip_voices.filter(func(reference): return reference.get_ref() != null)
	_equip_voices.append(weakref(player)); player.play(); equip_submissions += 1; last_equip_sound = key
var _doll_sources := {}
var doll_compositor: RefCounted
func doll_source(file: String, record := 0) -> Dictionary:
	var key := file.to_lower()+"."+str(record)
	if _doll_sources.has(key): return _doll_sources[key]
	var original: Dictionary = _decode_once("inventory.doll."+key,classic.paperdoll_image.bind(file,record))
	if not original.ok: _doll_sources[key] = original; return original
	var selected: Dictionary = resolve("inventory.doll."+key)
	if not selected.ok: return selected
	var image: Image = selected.texture.get_image()
	if image.get_size() != original.image.get_size(): return {"ok":false,"reason":"Paper-doll replacement requires matching native image dimensions."}
	_doll_sources[key] = {"ok":true,"image":image,"offset":original.offset,"provenance":selected.provenance}
	return _doll_sources[key]

## The compositor and CHAR preflight use the same media winners and
## native dimensions. Resolving sources does not build a paper doll.
func appearance_sources(actor: Dictionary, geographic_file := "") -> Dictionary:
	var read: Dictionary = definitions.query("char.career","policy","stock")
	if not read.ok: return {"ok":false,"reason":"Character appearance definitions unavailable."}
	var appearance: Dictionary = read.record.value.races.get(actor.race,{}).get("appearance",{}).get(actor.gender,{})
	if appearance.is_empty(): return {"ok":false,"reason":"Character morphology is not mapped."}
	read = definitions.query("char.identity","policy","stock")
	if not read.ok: return {"ok":false,"reason":"Character portrait definitions unavailable."}
	var identity: Dictionary = read.record.value
	var set_id: String = identity.mappings.get(actor.race+"/"+actor.gender,{}).get("portraits","")
	var face := -1
	for entry in identity.portraits.get(set_id,[]):
		if entry.id == actor.portrait: face = int(entry.get("classic",-1))
	if face < 0: return {"ok":false,"reason":"The selected portrait has no paper-doll head mapping."}
	if actor.has("form"):
		appearance = appearance.duplicate()
		appearance.background = actor.form.background
		appearance.heads = actor.form.head
		face = int(actor.form.face)
	var file: String = appearance.background if geographic_file.is_empty() or actor.has("form") else geographic_file
	var background: Dictionary = doll_source(file)
	var body: Dictionary = doll_source(appearance.body)
	var clothed: Dictionary = doll_source(appearance.clothed)
	var head: Dictionary = doll_source(appearance.heads,face)
	for source in [background,body,clothed,head]:
		if not source.ok: return {"ok":false,"reason":str(source.get("reason","Paper-doll source unavailable."))}
	return {"ok":true,"background":background,"background_file":file,"body":body,"clothed":clothed,"head":head,"face":face}

func paperdoll(core: RefCounted, context: Dictionary, equipment: Dictionary) -> Dictionary:
	if doll_compositor == null:
		doll_compositor = preload("res://scripts/av/paperdoll_compositor.gd").new(self)
		core.retiring.connect(_retire_doll,CONNECT_ONE_SHOT)
	return doll_compositor.compose(core,context,equipment)

## The composition and item hits belong to one session. Decoded media
## belong to the locked publication and are reusable until provider disposal.
func _retire_doll(_scope: String) -> void:
	if doll_compositor != null: doll_compositor.dispose()
	doll_compositor = null

func item_icon(record: Dictionary) -> Dictionary:
	if record.get("money",{}).get("form")=="letter": return resolve("inventory.letter")
	if record.get("money",{}).get("form") == "coin":
		var display: Dictionary = definitions.query("item.capacity-tender","profiles","display-"+record.profile)
		return resolve(display.record.value.icon) if display.ok else {"ok":false}
	if record.kind == "potion" and not record.state.knowledge.get("identity",false):
		# Contents are private until Identify succeeds, including the bottle art.
		return _classic_icon({"kind":"potion","profile":"","dye":record.get("dye"),"visual":record.visual.merged({"archive":205,"record":11},true)},{})
	var overrides := _inventory_images()
	if record.kind == "spellbook" and not record.has("visual"):
		# A semantic item carries its resolved base identity, not a wearable
		# paper-doll appearance. DFU MiscItems use the template's world art.
		var template: String = record.get("definition",{}).get("record","")
		if template.is_empty() or definitions == null: return {"ok":false}
		if not _book_visuals.has(template):
			var read: Dictionary = definitions.query("item-spell.inputs","catalog",template)
			if not read.ok: return read
			var data: Dictionary = read.record.value.data
			_book_visuals[template] = {"provider":"classic-item-appearance-v1",
				"archive":data.worldTextureArchive,"record":data.worldTextureRecord,
				"dye_adapter":{"provider":"classic-dye-v1","code":16}}
		return _classic_icon({"profile":record.profile,"kind":"spellbook","visual":_book_visuals[template]},overrides)
	return _classic_icon(record,overrides)

# The compositor has already selected the wearer's archive and hand or
# cloak interior. Only its layout's overrides apply to that exact source.
func paperdoll_icon(record: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	return _classic_icon(record,overrides)

func _inventory_images() -> Dictionary:
	if definitions == null: return {}
	var ticket: int = definitions.content_ticket()
	if ticket != _icon_ticket:
		_book_visuals.clear()
		var display: Dictionary = definitions.query("item.equipment","profiles","weapon-display")
		_inventory_records = display.record.value.get("inventory_records",{}) if display.ok else {}
		_icon_ticket = ticket
	return _inventory_records

func _classic_icon(record: Dictionary, overrides: Dictionary) -> Dictionary:
	var visual: Dictionary = record.get("visual",{})
	if visual.get("provider") != "classic-item-appearance-v1": return {"ok":false}
	var archive := int(visual.archive)
	var texture_record := int(visual.record)
	var adapter: Dictionary = visual.get("dye_adapter",{})
	if record.get("kind") in ["weapon","armor"] and record.get("state",{}).get("enchanted",false) and not record.state.knowledge.get("identity",false):
		# Do not disclose a hidden metal through its palette or the icon cache.
		adapter = {"provider":"classic-dye-v1","code":16}
	elif record.get("kind") == "potion" and record.get("dye") == "unchanged" and adapter.get("provider") == "classic-dye-v1" and adapter.get("code") == 18:
		# DFU ItemHelper.GetItemImage leaves bottle glass undyed. The stock
		# Unchanged code shares silver's metal ramp. Cache the identity ramp
		# instead, keeping explicit dyes and replacement adapters distinct.
		adapter = {"provider":"classic-dye-v1","code":16}
	var code := int(adapter.get("code",-1))
	var clothing: bool = record.get("kind") == "clothing"
	var mapping: Dictionary = overrides.get(record.get("profile",""),{})
	if not mapping.is_empty() and texture_record == int(mapping.expected):
		# JSON numbers may be integral floats. Array membership is type-sensitive.
		for candidate in mapping.archives:
			if archive != int(candidate): continue
			texture_record = int(mapping.record)
			if mapping.has("dye_target"): clothing = mapping.dye_target == "clothing"
			break
	# Cache the actual source and dye. Identical base visuals may resolve to
	# different records, and the same record can be shared across views.
	var key := str([archive,texture_record,clothing,adapter])
	if _icons.has(key): return _icons[key]
	var source: Dictionary = classic.inventory_icon_source(archive,texture_record)
	if not source.ok: _icons[key] = source; return source
	var pixels: Dictionary = source.pixels
	var mask: PackedByteArray = pixels.indices.duplicate()
	for index in mask.size(): mask[index] = 1 if mask[index] == 255 else 0
	# DFU ImageProcessing.ChangeDye: palette-index swaps, never RGB tinting.
	var swaps: Array = preload("res://scripts/data/classic_dye.gd").weapon_remap(code)
	if adapter.get("provider") != "classic-dye-v1" or swaps.is_empty(): return {"ok":false,"kind":"unsupported_inventory_dye"}
	var start := 112
	if clothing:
		# DFU defaults an unrecognized clothing color to the original 96–111
		# ramp. In particular, Unchanged (18) must not recolor metal trim.
		start = 96
		var first: int = [96,80,239,32,48,64,112,128,144,160][code] if code < 10 else 96
		swaps = range(first,first+16)
	var indices: PackedByteArray = pixels.indices.duplicate()
	for index in indices.size():
		# Inventory thumbnails remove the paper-doll occlusion mask (DFU 0xff).
		if indices[index] == 255: indices[index] = 0
		elif not swaps.is_empty() and indices[index] >= start and indices[index] < start+16: indices[index] = swaps[indices[index]-start]
	pixels.indices = indices
	pixels.ok = true
	var rgba: Dictionary = preload("res://scripts/data/classic_image.gd").new().rgba(pixels,source.colors,0)
	if not rgba.ok: _icons[key] = rgba; return rgba
	var image := Image.create_from_data(rgba.width,rgba.height,false,Image.FORMAT_RGBA8,rgba.rgba)
	_icons[key] = {"ok":true,"record":texture_record,"texture":ImageTexture.create_from_image(image),"image":image,"mask":mask,"offset":Vector2i(pixels.offset_x,pixels.offset_y)}
	return _icons[key]

func dispose() -> void:
	for reference in _equip_voices:
		var player: Object = reference.get_ref()
		if is_instance_valid(player): player.stop(); player.queue_free()
	_equip_voices.clear(); _equip_clips.clear(); equip_submissions = 0; last_equip_sound = ""
	pickup_submissions = 0; last_pickup_target = ""
	_retire_doll("")
	_doll_sources.clear()
	_icons.clear()
	_inventory_records.clear()
	_book_visuals.clear()
	_icon_ticket = -1
	super.dispose()

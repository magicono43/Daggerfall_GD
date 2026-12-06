extends "res://scripts/av/creation_art.gd"
## Optional stock stone frame through the established replacement/lifetime path.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic
	media = providers.media
	definitions = providers.definitions
	if media == null: return {"ok":false,"reason":"Inventory art requires the media resolver."}
	var coin: Dictionary = media.register_target("inventory.coin.gold","image",[],_coin_baseline)
	if not coin.ok: return coin
	var pickup: Dictionary = media.register_target("inventory.coin.pickup","audio",[],_sound_baseline.bind({"ordinal":361}))
	if not pickup.ok: return pickup
	for key in preload("res://scripts/data/equipment_sounds.gd").KEYS:
		var checked: Dictionary = media.register_target("inventory.equip."+key,"audio",[],_equip_baseline.bind(key))
		if not checked.ok: return checked
	for entry in [["frame","INVE00I0.IMG"],["selected","INVE01I0.IMG"],["arrows-green","INVE06I0.IMG"],["arrows-red","INVE07I0.IMG"]]:
		var target: String = "inventory."+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not checked.ok: return checked
	for entry in [["backpack",9],["remote",2]]:
		var target: String = "inventory."+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind("INVE16I0.CIF",entry[1])))
		if not checked.ok: return checked
	for race in 8:
		var sources: Array = [["SCBG%02dI0.IMG" % race,0]]
		for gender in 2:
			for dressed in 2: sources.append(["BODY%d%dI%d.IMG" % [gender,race,dressed],0])
			for face in 10: sources.append(["FACE%d%dI0.CIF" % [gender,race],face])
		for source in sources:
			var target := "inventory.doll."+str(source[0]).to_lower()+"."+str(source[1])
			var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.paperdoll_image.bind(source[0],source[1])))
			if not checked.ok: return checked
	return {"ok":true}

var _icons := {}
func _coin_baseline() -> Dictionary:
	var source: Dictionary = classic.inventory_icon_source(216,1)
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

func paperdoll(core: RefCounted, context: Dictionary, equipment: Dictionary) -> Dictionary:
	if doll_compositor == null: doll_compositor = preload("res://scripts/av/paperdoll_compositor.gd").new(self)
	return doll_compositor.compose(core,context,equipment)

func item_icon(record: Dictionary) -> Dictionary:
	if record.get("money",{}).get("form") == "coin":
		var display: Dictionary = definitions.query("item.capacity-tender","profiles","display-"+record.profile)
		return resolve(display.record.value.icon) if display.ok else {"ok":false}
	var visual: Dictionary = record.get("visual",{})
	if visual.get("provider") != "classic-item-appearance-v1": return {"ok":false}
	var key := str(visual)+str(record.get("kind"))
	if _icons.has(key): return _icons[key]
	var source: Dictionary = classic.inventory_icon_source(int(visual.archive),int(visual.record))
	if not source.ok: _icons[key] = source; return source
	var pixels: Dictionary = source.pixels
	var mask: PackedByteArray = pixels.indices.duplicate()
	for index in mask.size(): mask[index] = 1 if mask[index] == 255 else 0
	# DFU ImageProcessing.ChangeDye: palette-index swaps, never RGB tinting.
	var adapter: Dictionary = visual.get("dye_adapter",{})
	var code := int(adapter.get("code",-1))
	if adapter.get("provider") != "classic-dye-v1" or preload("res://scripts/data/classic_dye.gd").weapon_remap(code).is_empty(): return {"ok":false,"kind":"unsupported_inventory_dye"}
	var swaps: Array = []
	var start := 112
	if record.get("kind") == "clothing" and code in range(10):
		start = 96
		var first: int = [96,80,239,32,48,64,112,128,144,160][code]
		for index in 16: swaps.append(first+index)
	else: swaps = preload("res://scripts/data/classic_dye.gd").weapon_remap(code)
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
	_icons[key] = {"ok":true,"texture":ImageTexture.create_from_image(image),"image":image,"mask":mask,"offset":Vector2i(pixels.offset_x,pixels.offset_y)}
	return _icons[key]

func dispose() -> void:
	for reference in _equip_voices:
		var player: Object = reference.get_ref()
		if is_instance_valid(player): player.stop(); player.queue_free()
	_equip_voices.clear(); _equip_clips.clear(); equip_submissions = 0; last_equip_sound = ""
	pickup_submissions = 0; last_pickup_target = ""
	if doll_compositor != null: doll_compositor.dispose()
	doll_compositor = null
	_doll_sources.clear()
	_icons.clear()
	super.dispose()

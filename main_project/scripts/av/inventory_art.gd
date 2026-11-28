extends "res://scripts/av/creation_art.gd"
## Optional stock stone frame through the established replacement/lifetime path.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic
	media = providers.media
	definitions = providers.definitions
	if media == null: return {"ok":false,"reason":"Inventory art requires the media resolver."}
	for entry in [["frame","INVE00I0.IMG"],["selected","INVE01I0.IMG"],["arrows-green","INVE06I0.IMG"],["arrows-red","INVE07I0.IMG"]]:
		var target: String = "inventory."+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not checked.ok: return checked
	for entry in [["backpack",9],["remote",2]]:
		var target: String = "inventory."+entry[0]
		var checked: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind("INVE16I0.CIF",entry[1])))
		if not checked.ok: return checked
	return {"ok":true}

var _icons := {}
func item_icon(record: Dictionary) -> Dictionary:
	var visual: Dictionary = record.get("visual",{})
	if visual.get("provider") != "classic-item-appearance-v1": return {"ok":false}
	var key := str(visual)+str(record.get("kind"))
	if _icons.has(key): return _icons[key]
	var source: Dictionary = classic.inventory_icon_source(int(visual.archive),int(visual.record))
	if not source.ok: _icons[key] = source; return source
	var pixels: Dictionary = source.pixels
	# DFU ImageProcessing.ChangeDye: palette-index swaps, never RGB tinting.
	var code := int(visual.get("dye_adapter",{}).get("code",18))
	var swaps: Array = []
	var start := 112
	if record.get("kind") == "clothing" and code in range(10):
		start = 96
		var first: int = [96,80,239,32,48,64,112,128,144,160][code]
		for index in 16: swaps.append(first+index)
	elif code == 15: swaps = [119,120,87,121,88,89,122,90,123,91,124,92,125,93,94,95]
	elif code == 16: swaps = range(112,128)
	elif code == 18 and record.get("kind") in ["weapon","armor"]: swaps = [224,112,80,113,81,114,115,82,116,83,117,84,85,86,87,88]
	elif code == 19: swaps = [224,112,80,113,81,114,115,82,116,83,117,84,118,86,119,120]
	elif code == 20: swaps = range(144,160)
	elif code == 21: swaps = [103,104,105,106,107,108,109,110,111,216,217,218,219,220,221,222]
	elif code == 22: swaps = [90,91,124,92,125,93,126,94,127,216,217,218,219,220,221,222]
	elif code == 23: swaps = [119,120,121,122,123,124,125,126,127,216,217,218,219,220,221,222]
	elif code == 24: swaps = [198,199,200,201,202,203,204,205,206,207,216,217,218,219,220,221]
	elif code == 25: swaps = range(239,255)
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
	_icons[key] = {"ok":true,"texture":ImageTexture.create_from_image(image)}
	return _icons[key]

func dispose() -> void:
	_icons.clear()
	super.dispose()

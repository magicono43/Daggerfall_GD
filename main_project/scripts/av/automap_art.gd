extends "res://scripts/av/creation_art.gd"
## DFU 1.1.1 AMAP selectors, through the existing IMG/media adapter.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic; media = providers.media; definitions = providers.definitions
	for entry in [["frame","AMAP00I0.IMG"],["grid","AMAP01I0.IMG"]]:
		var target: String = "automap."+entry[0]
		var r: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not r.ok: return r
	var sheets := preload("res://scripts/data/map_sheets.gd").files()
	for id: String in sheets:
		var result: Dictionary = media.register_target("maps."+id,"image",[],classic.creation_image.bind(sheets[id]))
		if not result.ok: return result
	return {"ok":true}

## Keep the current sheet with its open view. Do not accumulate every
## browsed region in the session's persistent interface texture cache.
func sheet(id: String) -> Dictionary:
	var selected: Dictionary = media.resolve("maps."+id,"image")
	if not selected.ok: return selected
	var bitmap: Image = selected.get("image")
	if bitmap==null and selected.get("resource",{}).has("rgba"):
		var resource: Dictionary = selected.resource
		bitmap = Image.create_from_data(resource.width,resource.height,false,Image.FORMAT_RGBA8,resource.rgba)
	if bitmap==null or bitmap.is_empty(): return {"ok":false}
	return {"ok":true,"texture":ImageTexture.create_from_image(bitmap)}


extends "res://scripts/av/creation_art.gd"
## DFU 1.1.1 AMAP selectors, through the existing IMG/media adapter.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic; media = providers.media; definitions = providers.definitions
	for entry in [["frame","AMAP00I0.IMG"],["grid","AMAP01I0.IMG"]]:
		var target: String = "automap."+entry[0]
		var r: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not r.ok: return r
	return {"ok":true}


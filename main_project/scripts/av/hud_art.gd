extends "res://scripts/av/creation_art.gd"
## Optional classic pixels remain external; DFU MIT icons are shipped separately.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic; media = providers.media; definitions = providers.definitions
	for entry in [["health","MAIN03I0.IMG"],["fatigue","MAIN04I0.IMG"],["magicka","MAIN05I0.IMG"],["compass","COMPBOX.IMG"],["compass-strip","COMPASS.IMG"]]:
		var id: String = "hud."+entry[0]
		var checked: Dictionary = media.register_target(id,"image",[],_decode_once.bind(id,classic.creation_image.bind(entry[1])))
		if not checked.ok: return checked
	for mode in ["steal","grab","info","talk"]:
		var checked: Dictionary = media.register_target("hud.mode."+mode,"image",[],_mode_baseline.bind(mode))
		if not checked.ok: return checked
	return {"ok":true}
func _mode_baseline(mode: String) -> Dictionary:
	var path := "res://content/ui/hud/icon-"+mode+".png"
	var bitmap := Image.new()
	if bitmap.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK: return {"ok":false,"reason":"Optional HUD mode icon unavailable."}
	return {"ok":true,"image":bitmap,"provenance":{"source":"DFU 1.1.1 Assets/Resources/Icons/icon-"+mode+".png","license":"MIT","sampling":"nearest"}}

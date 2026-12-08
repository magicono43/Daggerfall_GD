extends "res://scripts/av/creation_art.gd"
## External classic image pixels through the installed/captured-loose resolver.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic; media = providers.media; definitions = providers.definitions
	for entry in [["selection","REST00I0.IMG"],["past","REST01I0.IMG"],["remaining","REST02I0.IMG"]]:
		var target: String = "rest."+entry[0]
		var result: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not result.ok: return result
	return {"ok":true}

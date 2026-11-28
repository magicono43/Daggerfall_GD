extends "res://scripts/av/creation_art.gd"
## Optional stock stone frame through the established replacement/lifetime path.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic
	media = providers.media
	definitions = providers.definitions
	if media == null: return {"ok":false,"reason":"Inventory art requires the media resolver."}
	return media.register_target("inventory.frame","image",[],_decode_once.bind("inventory.frame",classic.creation_image.bind("INVE00I0.IMG")))

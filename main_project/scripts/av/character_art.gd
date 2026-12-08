extends "res://scripts/av/creation_art.gd"
## Original pixels remain external; replacements use the existing media target.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic; media = providers.media; definitions = providers.definitions
	return media.register_target("character.frame","image",[],_decode_once.bind("character.frame",classic.creation_image.bind("INFO00I0.IMG")))

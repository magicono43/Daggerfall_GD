extends "res://scripts/av/creation_art.gd"
## Original pixels remain external; replacements use the existing media target.
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic; media = providers.media; definitions = providers.definitions
	var frame: Dictionary = media.register_target("character.frame","image",[],_decode_once.bind("character.frame",classic.creation_image.bind("INFO00I0.IMG")))
	if not frame.ok: return frame
	# DFU SoundClips.LevelUp is a DAGGER.SND archive index.
	return media.register_target("character.level-up","audio",[],_sound_baseline.bind({"ordinal":96}))

extends RefCounted
## The normal application owns one set of preference consumers from settings
## declaration through shutdown. The full provider takes them over after load.
var local_audio_preferences := preload("res://scripts/av/local_audio_preferences.gd").new()
var combat_preferences := preload("res://scripts/av/combat_preferences.gd").new()
var world_materials := preload("res://scripts/av/world_materials.gd").new()
var view_composition := preload("res://scripts/av/view_composition.gd").new()
var presentation := preload("res://scripts/session/text_presentation.gd").new()
var media_preferences := preload("res://scripts/av/media_preferences.gd").new()

func dispose() -> void:
	local_audio_preferences.dispose()
	world_materials.dispose()
	view_composition.free()
	presentation.dispose()
	media_preferences.dispose()

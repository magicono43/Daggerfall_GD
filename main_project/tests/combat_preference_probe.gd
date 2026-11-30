extends SceneTree
## Independent process persistence probe using real stock settings storage.
func _initialize() -> void:
	var path := ""
	var phase := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--root="): path = argument.trim_prefix("--root=")
		if argument.begins_with("--phase="): phase = argument.trim_prefix("--phase=")
	if path.is_empty() or phase not in ["failed-write","relaunch","final"]: quit(2); return
	var storage := preload("res://scripts/startup/storage_adapter.gd").new()
	var settings := preload("res://scripts/startup/settings_owner.gd").new(storage,path)
	var preferences := preload("res://scripts/av/combat_preferences.gd").new()
	preferences.declare_settings(settings)
	var ok: bool = storage.directory(path).ok and settings.initialize().ok
	var checks := {}
	if ok and phase == "failed-write":
		checks.defaults = preferences.value(preferences.BLOOD) and preferences.value(preferences.FLASH) == "normal" and not preferences.value(preferences.PLAYER_VOICES)
		checks.saved_blood = preferences.select(preferences.BLOOD,false).ok
		var disk := FileAccess.get_file_as_string(settings.path)
		storage.faults.settings_stage = true
		var applied := preferences.select(preferences.FLASH,"reduced")
		checks.applied_unsaved = not applied.ok and applied.application == "accepted" and preferences.value(preferences.FLASH) == "reduced"
		checks.disk_unchanged = disk == FileAccess.get_file_as_string(settings.path)
		checks.rejection = not preferences.select(preferences.FLASH,"unbounded").ok and preferences.value(preferences.FLASH) == "reduced"
	elif ok and phase == "relaunch":
		checks.persisted_blood = not preferences.value(preferences.BLOOD)
		checks.unsaved_not_restored = preferences.value(preferences.FLASH) == "normal"
		checks.new_save = preferences.select(preferences.FLASH,"reduced").ok
	elif ok:
		checks.fresh_effective = not preferences.value(preferences.BLOOD) and preferences.value(preferences.FLASH) == "reduced"
	for value in checks.values(): ok = ok and value
	print(JSON.stringify({"schema":"combat-preference-probe-v1","phase":phase,"ok":ok,"checks":checks}))
	quit(0 if ok else 1)

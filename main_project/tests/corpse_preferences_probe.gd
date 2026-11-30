extends SceneTree
## Fresh OS process reads the actual settings file after stock control delivery.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2: quit(2); return
	var result := read_saved(args[0])
	var file := FileAccess.open(args[1],FileAccess.WRITE)
	file.store_string(JSON.stringify(result)); file.close()
	quit(0 if result.ok else 1)
static func read_saved(settings_root: String) -> Dictionary:
	var adapter := preload("res://scripts/startup/storage_adapter.gd").new()
	var settings := preload("res://scripts/startup/settings_owner.gd").new(adapter,settings_root)
	var preferences := preload("res://scripts/av/combat_preferences.gd").new()
	preferences.declare_settings(settings)
	var initialized: Dictionary = settings.initialize()
	var result := {"ok":initialized.ok and preferences.value(preferences.DEATH_TEXT) == false,"death_text":preferences.value(preferences.DEATH_TEXT),"fresh_process":true}
	adapter.release()
	return result

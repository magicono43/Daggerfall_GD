extends RefCounted
## DEV-014 disposable runs outside the startup course use the real setting.
static func configure(controller: RefCounted, fixture: Dictionary) -> void:
	if str(fixture.get("stage","")).begins_with("startup-") or controller.settings==null: return
	var preferences: RefCounted = controller.providers.get("media_preferences")
	if preferences!=null and controller.settings.effective.get("media/startup_video",false):
		preferences.select_startup_video(false)

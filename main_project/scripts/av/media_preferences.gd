extends RefCounted
## Application preference; each admission captures its own validated bank bytes.
signal music_mix_changed
const Native = preload("res://scripts/data/native_media.gd")
const SETTING = "media/midi_bank"
const SKIP_SETTING = "media/video_skip"
const MUSIC_VOLUME := "audio/music_percent"
const MUSIC_MUTE := "audio/music_mute"
var settings: RefCounted
var media: RefCounted
var _default: Dictionary = {}
var last_issue := ""

func declare_settings(owner: RefCounted) -> void:
	settings = owner
	owner.declare(SETTING,"",TYPE_STRING,"live",valid_reference)
	owner.declare(SKIP_SETTING,"authored",TYPE_STRING,"live",func(value: String): return value in ["authored","any","skip","back"])
	owner.declare("media/creation_videos",true,TYPE_BOOL,"live")
	owner.declare("media/startup_video",true,TYPE_BOOL,"live")
	owner.declare(MUSIC_VOLUME,70.0,TYPE_FLOAT,"live",valid_music_volume)
	owner.declare(MUSIC_MUTE,false,TYPE_BOOL,"live")

static func valid_music_volume(value: Variant) -> bool:
	return value is float and is_finite(value) and value >= 0.0 and value <= 100.0

func music_percent() -> float:
	return settings.effective.get(MUSIC_VOLUME,70.0) if settings != null else 70.0

func music_muted() -> bool:
	return settings != null and settings.effective.get(MUSIC_MUTE,false)

func music_gain() -> float:
	return 0.0 if music_muted() else music_percent()/100.0

func select_music_mix(key: String, value: Variant) -> Dictionary:
	if settings == null or not ((key == MUSIC_MUTE and value is bool) or (key == MUSIC_VOLUME and valid_music_volume(value))):
		return {"ok":false,"application":"rejected"}
	var checked: Dictionary = settings.apply({key:value},func(values: Dictionary): return values.size() == 1 and values.has(key))
	if checked.get("application") == "accepted": music_mix_changed.emit()
	return checked

func valid_reference(value: String) -> bool:
	if value.is_empty(): return true
	var reference: Variant = JSON.parse_string(value)
	return reference is Dictionary and reference.size()==2 and reference.get("provider") is String and reference.get("key") is String and not str(reference.provider).is_empty() and not str(reference.key).is_empty()

func capture(ticket := -1, load_default := true) -> Dictionary:
	last_issue = ""
	var selected := str(settings.effective.get(SETTING,"")) if settings != null else ""
	if not selected.is_empty():
		var reference: Dictionary = JSON.parse_string(selected)
		var resolved: Dictionary = media.export_resource(reference.provider,reference.key,"bank",ticket)
		if resolved.ok:
			return {"ok":true,"bytes":resolved.resource.bytes,"presets":resolved.resource.presets,"identity":resolved.provenance.duplicate(true)}
		if resolved.kind not in ["missing_provider","missing_export"]: return resolved
		last_issue = "Optional saved MIDI bank is missing; using validated GeneralUser GS 2.0.3. "+resolved.reason
	if not load_default and not _default.get("ok",false):
		return {"ok":true,"load_default":true,"preference_issue":last_issue}
	if _default.is_empty() or not _default.get("ok",false): _default = Native.default_bank()
	var result := _default.duplicate(true)
	result.preference_issue = last_issue
	return result

func remember_default(result: Dictionary) -> void:
	if result.get("ok",false) and not _default.get("ok",false): _default = result

func select_bank(provider: String, key: String) -> Dictionary:
	var value := ""
	if not provider.is_empty() or not key.is_empty():
		var resolved: Dictionary = media.export_resource(provider,key,"bank")
		if not resolved.ok: return resolved
		value = JSON.stringify({"provider":provider,"key":key})
	return settings.apply({SETTING:value},func(_values: Dictionary): return true)

func choices() -> Array:
	var result: Array = [{"label":"GeneralUser GS 2.0.3 (default)","provider":"","key":""}]
	if media != null:
		for row: Dictionary in media.bank_exports(): result.append(row)
	return result

func select_skip(value: String) -> Dictionary:
	# Playback captures the effective policy at admission; existing requests keep
	# their captured input contract. No active playback needs to be reconfigured.
	return settings.apply({SKIP_SETTING:value},func(values: Dictionary):
		return values.size() == 1 and values.get(SKIP_SETTING) in ["authored","any","skip","back"])

func skip_message(result: Dictionary) -> String:
	if result.get("application", "") != "accepted" or not result.get("rejected", []).is_empty():
		return "Cinematic skip preference rejected; previous policy retained."
	return "Cinematic skip preference saved." if result.ok else "Cinematic skip preference applied, not saved; Retry Save."

func select_startup_video(enabled: Variant) -> Dictionary:
	if settings==null or not enabled is bool: return {"ok":false,"application":"rejected"}
	return settings.apply({"media/startup_video":enabled},func(values: Dictionary): return values.size()==1 and values.get("media/startup_video") is bool)

func select_creation_videos(enabled: bool) -> Dictionary:
	return settings.apply({"media/creation_videos":enabled},func(values: Dictionary): return values.size() == 1 and values.get("media/creation_videos") is bool)

func creation_videos_message(result: Dictionary) -> String:
	if result.get("application","") != "accepted" or not result.get("rejected",[]).is_empty(): return "Introductory video preference rejected; previous choice retained."
	return "Introductory video preference saved." if result.ok else "Introductory video preference applied, not saved. Retry saving in Settings."

func dispose() -> void:
	_default.clear()
	settings = null
	media = null

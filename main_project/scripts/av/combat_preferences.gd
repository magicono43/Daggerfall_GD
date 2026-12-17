extends RefCounted
const DEATH_TEXT := "combat/death_text"
const BLOOD := "combat/blood"
const FLASH := "combat/flashing"
const VOICES := "combat/pain_voices"
const PLAYER_VOICES := "combat/player_pain_voices"
const DEFAULTS := {BLOOD:true,FLASH:"normal",VOICES:true,PLAYER_VOICES:false,DEATH_TEXT:false}
var settings: RefCounted
func declare_settings(owner: RefCounted) -> void:
	settings = owner
	owner.declare(DEATH_TEXT,DEFAULTS[DEATH_TEXT],TYPE_BOOL,"live")
	owner.declare(BLOOD,true,TYPE_BOOL,"live")
	owner.declare(FLASH,"normal",TYPE_STRING,"live",func(v: String): return v in ["normal","reduced","off"])
	owner.declare(VOICES,true,TYPE_BOOL,"live")
	owner.declare(PLAYER_VOICES,false,TYPE_BOOL,"live")
func value(key: String) -> Variant:
	return settings.effective.get(key,DEFAULTS[key]) if settings != null else DEFAULTS[key]
func select(key: String, candidate: Variant) -> Dictionary:
	if settings == null or key not in [BLOOD,FLASH,VOICES,PLAYER_VOICES,DEATH_TEXT]: return {"ok":false,"application":"rejected"}
	return settings.apply({key:candidate},func(values: Dictionary):
		if values.size() != 1: return false
		return values[key] in ["normal","reduced","off"] if key == FLASH else typeof(values[key]) == TYPE_BOOL)
func message(result: Dictionary) -> String:
	if result.get("application") != "accepted" or not result.get("rejected",[]).is_empty(): return "Combat presentation preference rejected."
	return "Combat presentation preference saved." if result.ok else "Combat presentation preference applied, not saved. Retry Save."

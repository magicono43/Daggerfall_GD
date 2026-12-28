extends RefCounted
## Literal save UI templates only. Values are detached owner projections; inserted
## names/IDs never become markup, commands or another round of substitutions.
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Tokens = preload("res://scripts/data/text_tokens.gd")
const FALLBACKS := {
	"quest_state":"Finish the quest interaction before saving.",
	"quest_deferred":"Waiting for quest delivery to finish. Saving will continue automatically.",
	"cancelled_save":"Save cancelled.",
	"quest_parked":"Return to the dungeon where your quest foes remain before saving.",
	"unsettled":"Finish the current action before saving.",
	"committed":"Game saved.", "rename":"Save renamed.", "delete":"Save permanently deleted.",
	"unchanged":"The name is unchanged.", "Cancelled":"Load cancelled.", "Failed":"Load unavailable.",
	"Succeeded":"Session operation complete.", "pending":"Preparing the selected save…",
	"loaded":"Game loaded.",
	"stale_target":"The selected generation changed. Refresh and select again.",
	"stale_selection":"The selected generation changed or disappeared. Select a save again.",
	"stale_confirmation":"The catalog changed. Select again before confirming.",
	"invalid_label":"Enter a nonblank save name of at most 256 characters.",
	"invalid_target":"The save target is invalid. Refresh and select again.",
	"busy":"A session/save operation is active.", "missing_quicksave":"There is no designated quicksave for the current character.",
	"recovery_required":"Storage recovery is required. Retry before continuing.",
	"cleanup_complete":"Save file cleanup complete.", "cleanup_pending":"File cleanup is pending. Retry file cleanup.",
	"missing_required_owner":"Native owner support is unavailable for this save operation.",
	"reconstruction_unavailable":"This save was validated, but room restoration is unavailable in this build. Your current session is unchanged.",
	"missing_reconstruction_owner":"Required native reconstruction support is unavailable. Your current session is unchanged.",
	"unsupported_reconstruction":"Required saved state cannot be reconstructed by this build. Your current session is unchanged.",
	"geometry_failed":"Required geometry could not be prepared. Gameplay remains unavailable. Follow the recovery controls.",
	"registration_failed":"A required saved identity could not be registered. Gameplay remains unavailable. Follow the recovery controls.",
	"required_link_failed":"A required saved reference could not be linked. Gameplay remains unavailable. Follow the recovery controls.",
	"placement_failed":"Saved placement could not be committed safely. Gameplay remains unavailable. Follow the recovery controls.",
	"completion_unavailable":"Required native runtime or presentation is unavailable. Follow the available recovery controls.",
	"completion_failed":"Required restored readiness failed. Follow the recovery controls; Retry validates the save again.",
	"cleanup_failed":"Cleanup incomplete. Use Retry Cleanup or Quit. New entry remains blocked.",
	"generation_mismatch":"The committed save file changed. Restore the exact file or choose another save.",
	"unsupported_version":"This save needs a supported native format version. Update the game or choose another save.",
	"unsupported_participant_version":"A saved owner record needs a supported version. Use compatible content or choose another save.",
	"unavailable_content":"Required saved content is unavailable. Restore compatible content or choose another save.",
	"missing_required":"Required save data is missing. Restore the exact file or choose another save.",
	"corrupt_required":"Required save data failed integrity checks. Restore the exact file or choose another save.",
	"duplicate_identity":"This save contains conflicting stable identities. Choose another save or repair its owner data.",
	"unresolved_reference":"A required saved reference cannot resolve. Restore compatible content or choose another save.",
	"invalid_quest":"Saved quest data is incompatible. Restore the required quests and commands or choose another save.",
	"invalid_timed_native":"Active effects could not be restored. Restore the original effect and timing settings, restart and retry this save.",
	"invalid_save":"This save contains invalid or unsupported owner data. Inspect its diagnostic and choose another save or compatible content.",
	"malformed_archive":"The save archive is malformed or incomplete. Restore the exact file or choose another save.",
	"stale_candidate":"Prepared save input changed or retired. Retry with a fresh selection.",
	"stale_context":"The request or its content changed. Retry with a fresh selection.",
	"publication_failed":"The requested save change was not committed.",
	"unavailable_slot":"This save is unavailable. Inspect its diagnostic for details.",
	"storage_unavailable":"Save storage is unavailable. Retry or go back.",
	"finished":"Save operation finished.", "unavailable":"The save operation could not complete."
}

static func literal(tokens: Array, values: Dictionary) -> String:
	var result := ""
	for token: Dictionary in tokens:
		match token.kind:
			"text": result += token.text
			"line_break": result += "\n"
			"record_end": pass
			"reference":
				if not values.has(token.name) or token.type != "string" or token.format != "plain" or not values[token.name] is String: return ""
				result += values[token.name]
			_: return ""
	return result if not result.strip_edges().is_empty() else ""

static func text(definitions: RefCounted, locale: String, key: String, fallback: String, values: Dictionary = {}, collection := "save-slots") -> String:
	var required: Array = []
	for name: String in values: required.append(name+":string:plain")
	var parsed := Tokens.parse(fallback,required)
	var recovery := literal(parsed.get("tokens",[]),values)
	var read := Catalog.lookup(definitions,collection,key,locale)
	if not read.ok: return recovery
	# Required signatures must match the consumer even if a foreign key was added
	# before shipped text was available. Never drop an identity from a confirmation.
	var seen := {}
	for token: Dictionary in read.tokens:
		if token.kind == "reference": seen[token.name+":"+token.type+":"+token.format] = true
	if seen.size() != required.size() or required.any(func(signature): return not seen.has(signature)): return recovery
	var rendered := literal(read.tokens,values)
	return rendered if not rendered.is_empty() else recovery

static func outcome(value: Dictionary, definitions: RefCounted, locale: String, action := "") -> String:
	var kind: String = str(value.get("kind","unavailable" if value.get("ok") == false else "finished"))
	if kind=="unsettled" and value.get("blocker")=="quest_state": kind = "quest_state"
	if kind=="unsupported_reconstruction" and value.get("blocker")=="quest_parked": kind = "quest_parked"
	if value.get("kind") == "Succeeded" and value.get("loaded") == true: kind = "loaded"
	if kind == "Failed" and value.get("failure_kind") is String: kind = value.failure_kind
	if value.get("kind") == "Failed" and not FALLBACKS.has(kind): kind = "invalid_save"
	if value.get("pending",false): kind = "recovery_required" if kind != "pending" else kind
	elif value.get("committed",false): kind = action if action in ["rename","delete"] else "committed"
	return text(definitions,locale,"result."+kind,FALLBACKS.get(kind,FALLBACKS.unavailable))

static func date(metadata: Dictionary, definitions: RefCounted = null, locale := "en") -> String:
	var value: Variant = metadata.get("utc_unix_ms")
	if not preload("res://scripts/save/generation_bundle.gd").real_instant(value) or int(value) > 253402300799999:
		return text(definitions,locale,"unknown.real_time","Unknown real time")
	var bias: int = Time.get_time_zone_from_system().bias
	var instant := int(value)/1000+bias*60
	return text(definitions,locale,"details.real_time","{date:string:plain} (local UTC{offset:string:plain})",{"date":Time.get_datetime_string_from_unix_time(instant,true),"offset":"%s%02d:%02d" % ["+" if bias >= 0 else "−",absi(bias)/60,absi(bias)%60]})

static func field(metadata: Dictionary, key: String, fallback: String, definitions: RefCounted, locale: String, unknown: Array) -> String:
	var value: Variant = metadata.get(key)
	return value if key not in unknown and value is String and not value.strip_edges().is_empty() and value.length() <= 256 else text(definitions,locale,"unknown."+key,fallback)

static func details(metadata: Dictionary, identity: Dictionary = {}, definitions: RefCounted = null, locale := "en", unknown: Array = []) -> String:
	var game := text(definitions,locale,"unknown.game_time","Unknown game time")
	var clock: Variant = metadata.get("game_clock")
	if clock is Dictionary and preload("res://scripts/item/identity_allocator.gd").valid(clock.get("timestamp"),true) and (clock.timestamp.length() < 19 or clock.timestamp.length() == 19 and clock.timestamp <= "9223372036854775807"):
		var decoded: Dictionary = preload("res://scripts/time/calendar.gd").decode(int(clock.timestamp))
		if decoded.get("ok",false): game = "%04d-%02d-%02d %02d:%02d" % [decoded.year,decoded.month,decoded.day,decoded.hour,decoded.minute]
	var rendered := text(definitions,locale,"details.metadata","{character:string:plain} · {slot:string:plain}\n{location:string:plain}\nSaved {real:string:plain}\nGame {game:string:plain}",{
		"character":field(metadata,"character_name","Unknown character",definitions,locale,unknown),
		"slot":field(metadata,"slot_name","Unnamed save",definitions,locale,unknown),
		"location":field(metadata,"known_location","Unknown location",definitions,locale,unknown),
		"real":date(metadata,definitions,locale),"game":game})
	if not identity.is_empty(): rendered += "\n"+text(definitions,locale,"details.identity","Character {character:string:plain} · Slot {slot:string:plain} · Generation {generation:string:plain}",identity)
	return rendered

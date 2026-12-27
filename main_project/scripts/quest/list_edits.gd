extends RefCounted
## Adapter patch directive only. Resolve all edits against the preceding
## winners, then recheck the complete v1 source and its typed projection.
const Formats = preload("res://scripts/data/faction_quest_formats.gd")
const Common = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")

static func reject(id: String, reason: String) -> Dictionary:
	return {"ok":false,"reason":"List entry %s · %s" % [id,reason]}

static func prefix(id: String) -> String:
	return "entry/"+id.uri_encode()+"/"

const GROUPS := ["Commoners","Merchants","Scholars","Nobility","Underworld","SGroup5","SupernaturalBeings","GuildMembers","SGroup8","SGroup9","SGroup10"]
const SOCIAL := ["minimum","maximum","level","either","mature","defer_ms","owner","repeat","expiry_ms","retain","reveal"]

# Guild membership is opt-in. A structural list with a guild group alone
# must never turn a demo or a legacy script into an offer.
const GUILDS := {"MagesGuild":"mages","FightersGuild":"fighters","GeneralPopulace":"thieves",
	"DarkBrotherHood":"dark-brotherhood","KnightlyOrder":"knightly-order","HolyOrder":"temple",
	"Witches":"witches","Vampires":"vampires"}
const DEITIES := {"T":"akatosh","A":"arkay","D":"dibella","J":"julianos","K":"kynareth","R":"mara","S":"stendarr","Z":"zenithar"}

static func validate_guild(record: Dictionary) -> String:
	if not record.get("data") is Dictionary or not record.data.get("targets") is Dictionary or not record.guild_v1 is Dictionary or not record.get("social_v1",{}) is Dictionary: return "Expected guild rules by entry."
	for key in record.guild_v1:
		var rule: Variant = record.guild_v1[key]
		if not rule is Dictionary or not record.data.targets.has(key) or record.get("social_v1",{}).has(key): return "Invalid guild entry "+key
		for field in rule:
			var v: Variant = rule[field]
			match field:
				"rank","actual_rank":
					if not Common.integer(v,0,2147483647): return "Invalid guild rank "+key
				"standing":
					if not Common.integer(v,-100,100): return "Invalid guild standing "+key
				"mature":
					if not v is bool: return "Expected mature boolean "+key
				"defer_ms":
					if not Common.integer(v,1,31536000000): return "Invalid guild expiry "+key
				"outcome":
					if not v is Dictionary or v.size()!=3 or not v.get("quest") is String or v.get("selector")!="latest" or v.get("status") not in ["success","failure","abandoned"]: return "Expected explicit latest outcome "+key
				_: return "Unknown guild field "+field
	return ""

static func requirements(values: Dictionary, rule: Dictionary) -> Dictionary:
	var result := rule.duplicate(true)
	if not rule.has("rank") and not rule.has("actual_rank") and not rule.has("standing"):
		if values.minReq>=10: result.standing = values.minReq
		elif values.minReq!=0 or values.membership!="N": result.rank = values.minReq
	result.mature = values.flag=="X" or rule.get("mature",false)
	return result

static func audience(code: String, member: bool, group: String, variant: String) -> bool:
	if not member: return code=="N"
	return code=="M" or (group=="temple" and DEITIES.get(code)==variant)

static func validate_social(record: Dictionary) -> String:
	if not record.get("data") is Dictionary or not record.data.get("targets") is Dictionary: return "Missing social targets."
	if not record.social_v1 is Dictionary: return "Expected social rules by entry."
	for key in record.social_v1:
		var rule: Variant = record.social_v1[key]
		if not rule is Dictionary or not record.get("data",{}).get("targets",{}).has(key): return "Missing social entry "+key
		for field in rule:
			var v: Variant = rule[field]
			match field:
				"minimum","maximum":
					if not Common.integer(v,-100,100): return "Invalid signed reputation "+key
				"level","repeat","defer_ms","expiry_ms":
					if not Common.integer(v,1,31536000000 if field.ends_with("_ms") else 2147483647): return "Invalid "+field
				"either","mature","retain","reveal":
					if not v is bool: return "Expected boolean "+field
				"owner":
					if v not in ["actor","organization","establishment"]: return "Invalid offer owner."
				_: return "Unknown social field "+field
		if rule.get("minimum",-100)>rule.get("maximum",100): return "Inverted reputation range "+key
		if rule.get("either",false) and (not rule.has("level") or not (rule.has("minimum") or rule.has("maximum"))): return "Incomplete alternative "+key
	return ""

static func qualifies(values: Dictionary, rule: Dictionary, facts: Dictionary) -> bool:
	if values.membership not in ["N",facts.gender] or (rule.get("mature",values.flag=="X") and not facts.mature): return false
	var rep: int = facts.reputation
	var level: int = facts.level
	if not (rule.has("minimum") or rule.has("maximum") or rule.has("level")):
		return rep>=values.minReq or (values.minReq<10 and level>=values.minReq)
	var standing: bool = rep>=rule.get("minimum",-100) and rep<=rule.get("maximum",100)
	var enough: bool = level>=rule.get("level",0)
	return (standing or enough) if rule.get("either",false) else (standing and enough)

static func apply(previous: Dictionary, edits: Variant) -> Dictionary:
	if previous.kind != "list" or not edits is Array or edits.is_empty():
		return reject("","Expected nonempty list_edit_v1 on a selection list.")
	var data: Dictionary = previous.data
	var guild: Dictionary = previous.get("guild_v1",{}).duplicate(true)
	var social: Dictionary = previous.get("social_v1",{}).duplicate(true)
	var rows := {}
	for row: Dictionary in data.rows:
		rows[row.key] = row.values.duplicate()
		rows[row.key].target = data.targets[row.key]
	var changed := {}
	var cleared := {}
	for edit in edits:
		if not edit is Dictionary or not edit.get("id") is String or edit.id.is_empty() or edit.get("op") not in ["add","patch","remove"]:
			return reject("","Expected add, patch or remove with entry ID.")
		var id: String = edit.id
		if rows.has(id) == (edit.op == "add"):
			return reject(id,"Duplicate addition or missing edit target.")
		var key := prefix(id)
		if edit.op == "remove":
			if edit.size() != 2: return reject(id,"Removal takes only an entry ID.")
			rows.erase(id)
			social.erase(id)
			guild.erase(id)
			cleared[key] = true
			changed.erase(key)
			continue
		if edit.size() != 3 or not edit.get("fields") is Dictionary or edit.fields.is_empty():
			return reject(id,"Fields required.")
		if edit.op == "add": rows[id] = {"name":id}
		for field: String in edit.fields:
			var value: Variant = edit.fields[field]
			if field=="guild_v1":
				if value==null: guild.erase(id)
				else: guild[id] = value
				if not changed.has(key): changed[key] = {}
				changed[key][field] = true
				continue
			if field in SOCIAL:
				if not social.has(id): social[id] = {}
				if value==null: social[id].erase(field)
				else: social[id][field] = value
				if social[id].is_empty(): social.erase(id)
				if not changed.has(key): changed[key] = {}
				changed[key][field] = true
				continue
			match field:
				"target":
					if not value is Dictionary or value.size() != 2 or not Paths.valid_id(value.get("id")) or not value.get("path") is String:
						return reject(id,"Invalid path/id quest reference.")
				"minReq":
					if not Common.integer(value,-2147483648,2147483647): return reject(id,"Expected i32 minReq.")
					value = int(value)
				"group","membership","flag","notes":
					if not value is String: return reject(id,"Expected text for "+field)
				_: return reject(id,"Unknown field "+field)
			rows[id][field] = value
			if not changed.has(key): changed[key] = {}
			changed[key][field] = true
		if rows[id].size() != 7: return reject(id,"Addition requires all six fields.")
	var lines := PackedStringArray(["schema: "+Formats.LIST_SCHEMA])
	var targets := {}
	for id: String in rows:
		var cells := PackedStringArray()
		for field: String in data.columns:
			var cell := str(int(rows[id][field])) if field == "minReq" else str(rows[id][field])
			if cell != cell.strip_edges() or cell.contains(",") or cell.contains("\n") or cell.contains("\r") or cell.contains("--"):
				return reject(id,"Invalid v1 cell "+field)
			cells.append(cell)
		if id.begins_with("-") or id.begins_with("schema:"): return reject(id,"Reserved v1 syntax.")
		lines.append(",".join(cells))
		targets[id] = rows[id].target
	var parsed := Formats.decode("list","\n".join(lines).to_utf8_buffer())
	if not parsed.ok: return parsed
	parsed.data.text = parsed.text
	parsed.data.targets = targets
	previous.data = parsed.data
	if guild.is_empty(): previous.erase("guild_v1")
	else: previous.guild_v1 = guild
	if social.is_empty(): previous.erase("social_v1")
	else: previous.social_v1 = social
	var paths := {}
	for key: String in changed:
		for field: String in changed[key]: paths[key+field] = true
	return {"ok":true,"value":previous,"field_paths":paths,"clear_field_groups":cleared}

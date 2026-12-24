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

static func apply(previous: Dictionary, edits: Variant) -> Dictionary:
	if previous.kind != "list" or not edits is Array or edits.is_empty():
		return reject("","Expected nonempty list_edit_v1 on a selection list.")
	var data: Dictionary = previous.data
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
			cleared[key] = true
			changed.erase(key)
			continue
		if edit.size() != 3 or not edit.get("fields") is Dictionary or edit.fields.is_empty():
			return reject(id,"Fields required.")
		if edit.op == "add": rows[id] = {"name":id}
		for field: String in edit.fields:
			var value: Variant = edit.fields[field]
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
	var paths := {}
	for key: String in changed:
		for field: String in changed[key]: paths[key+field] = true
	return {"ok":true,"value":previous,"field_paths":paths,"clear_field_groups":cleared}

extends RefCounted
## One application budget. Rows contain identifiers, never owner payloads,
## free-form failure text, request contents or filesystem paths.
const MAX_ROWS := 1000
const MAX_BYTES := 4194304
var _rows := {}
var _bytes := 0
var _lost := false
var _limit: int
var _capacity: int

func _init(limit := MAX_ROWS, capacity := MAX_BYTES) -> void:
	_limit = clampi(limit,0,MAX_ROWS)
	_capacity = clampi(capacity,0,MAX_BYTES)

static func identifier(value: Variant) -> String:
	if not value is String or value.is_empty() or value.length()>512: return "unavailable"
	if value.begins_with("/") or value.contains("..") or value.contains("\\") or value.contains(":/"): return "unavailable"
	for i in value.length():
		var code: int = value.unicode_at(i)
		if not (code>=48 and code<=57 or code>=65 and code<=90 or code>=97 and code<=122 or value[i] in "_-@#.:/$"): return "unavailable"
	return value

func record(phase: String, reason: String, definition: String, instance: int, source: Dictionary, work := {}, context := {}) -> void:
	var provider: Dictionary = source.get("provider",{})
	var span: Dictionary = work.get("span",{})
	var row := {"phase":phase,"reason":identifier(reason),"definition":identifier(definition),
		"instance":instance,"scope":context.get("scope",0),"operation":identifier(work.get("operation")),
		"command":identifier(work.get("command")),"command_provider":identifier(str(work.get("command","")).get_slice(":",0)),"version":context.get("version","unavailable"),
		"owner":identifier(context.get("owner")),"package":identifier(source.get("identity",{}).get("package")),
		"provider":identifier(provider.get("provider")),"provider_version":identifier(provider.get("version")),
		"file":identifier(provider.get("file")),"original":identifier(source.get("original")),
		"line":span.get("line","unavailable"),"column":span.get("column","unavailable"),
		"task":identifier(context.get("task")),"run":context.get("run","unavailable"),
		"ordinal":work.get("ordinal","unavailable"),"requester":identifier(context.get("requester")),
		"status":identifier(context.get("status")),"receipts":context.get("receipts",0),
		"decision":identifier(work.get("kind")),"episode":work.get("episode",0)}
	var key := JSON.stringify([row.scope,instance,row.definition,phase,row.operation,row.command,row.reason]).sha256_text()
	row.count = 1
	if _rows.has(key):
		row.count += _rows[key].row.count
		_remove(key)
	var size := var_to_bytes(row).size()+key.length()
	if _limit==0 or size>_capacity:
		_lost = true
		return
	while _rows.size()>=_limit or _bytes+size>_capacity:
		_remove(_rows.keys()[0])
		_lost = true
	_rows[key] = {"row":row,"bytes":size}
	_bytes += size

func _remove(key: String) -> void:
	_bytes -= _rows[key].bytes
	_rows.erase(key)

func report() -> Dictionary:
	var rows := []
	for entry: Dictionary in _rows.values(): rows.append(entry.row.duplicate(true))
	return {"lost":_lost,"bytes":_bytes,"rows":rows}

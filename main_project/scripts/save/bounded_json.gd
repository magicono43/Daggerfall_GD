extends RefCounted
## A bounded grammar pass precedes Godot's allocating decoder. Duplicate keys,
## invalid UTF-8, oversized tokens/containers and excessive depth fail first.
const MAX_BYTES := 16777216
const MAX_VALUES := 4000000
const MAX_DEPTH := 32
var source := ""
var at := 0
var values := 0
var error := ""
var limit := MAX_VALUES
var number_pattern := RegEx.new()

func _init() -> void:
	number_pattern.compile("^-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?$")

static func plain(value: Variant, depth := 0, ancestors: Array = [], budget: Array = [0]) -> bool:
	budget[0] += 1
	if depth > MAX_DEPTH or budget[0] > MAX_VALUES: return false
	if value is Dictionary or value is Array:
		if value.size() > 65536: return false
		for parent in ancestors:
			if is_same(parent,value): return false
		var parents := ancestors.duplicate()
		parents.append(value)
		if value is Dictionary:
			for key in value:
				if not key is String or key.length() > 1024 or not plain(value[key],depth+1,parents,budget): return false
		else:
			for entry in value:
				if not plain(entry,depth+1,parents,budget): return false
		return true
	match typeof(value):
		TYPE_NIL, TYPE_BOOL: return true
		TYPE_STRING: return value.length() <= 65536
		TYPE_INT: return value >= -9007199254740991 and value <= 9007199254740991
		TYPE_FLOAT: return is_finite(value) and absf(value) <= 9007199254740991.0
	return false

func decode(bytes: PackedByteArray, remaining := MAX_VALUES) -> Dictionary:
	if bytes.size() > MAX_BYTES: return fail("json_limit")
	source = bytes.get_string_from_utf8()
	if source.to_utf8_buffer() != bytes: return fail("malformed_json")
	at = 0; values = 0; error = ""
	limit = mini(remaining,MAX_VALUES)
	if not scan(0): return fail(error if not error.is_empty() else "malformed_json")
	space()
	if at != source.length(): return fail("malformed_json")
	var parser := JSON.new()
	if parser.parse(source) != OK: return fail("malformed_json")
	var value: Variant = normalize(parser.data)
	if not plain(value): return fail("json_limit")
	return {"ok":true,"value":value,"values":values}

static func fail(kind: String) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":"Invalid or unsupported bounded JSON: "+kind}

static func normalize(value: Variant) -> Variant:
	# Godot JSON numbers decode as doubles. Exact integral domains are explicitly
	# normalized; persistent uint64 identities remain strings throughout.
	if value is float and is_finite(value) and absf(value) <= 9007199254740991.0 and value == floor(value): return int(value)
	if value is Dictionary:
		for key in value: value[key] = normalize(value[key])
	elif value is Array:
		for i in value.size(): value[i] = normalize(value[i])
	return value

func space() -> void:
	while at < source.length() and source[at] in [" ","\t","\r","\n"]: at += 1

func take(token: String) -> bool:
	space()
	if source.substr(at,token.length()) != token: return false
	at += token.length()
	return true

func string_token(key: bool) -> Dictionary:
	space()
	if at >= source.length() or source[at] != "\"": return {"ok":false}
	var start := at
	at += 1
	while at < source.length():
		if at-start > (6146 if key else 393218): error = "json_limit"; return {"ok":false}
		var character := source.unicode_at(at)
		at += 1
		if character == 34:
			var parser := JSON.new()
			if parser.parse(source.substr(start,at-start)) != OK or not parser.data is String: return {"ok":false}
			if parser.data.length() > (1024 if key else 65536): error = "json_limit"; return {"ok":false}
			return {"ok":true,"value":parser.data}
		if character < 32: return {"ok":false}
		if character == 92:
			if at >= source.length(): return {"ok":false}
			var escape := source[at]
			at += 1
			if escape == "u":
				if at+4 > source.length(): return {"ok":false}
				for i in 4:
					if not source[at+i] in "0123456789abcdefABCDEF": return {"ok":false}
				at += 4
			elif escape not in ["\"","\\","/","b","f","n","r","t"]: return {"ok":false}
	return {"ok":false}

func scan(depth: int) -> bool:
	values += 1
	if depth > MAX_DEPTH or values > limit: error = "json_limit"; return false
	space()
	if at >= source.length(): return false
	var c := source[at]
	if c == "\"": return string_token(false).ok
	if c in ["{","["]:
		at += 1
		var closing := "}" if c == "{" else "]"
		if take(closing): return true
		var keys := {}
		var count := 0
		while true:
			count += 1
			if count > 65536: error = "json_limit"; return false
			if c == "{":
				var key := string_token(true)
				if not key.ok: return false
				if keys.has(key.value): error = "duplicate_json_key"; return false
				keys[key.value] = true
				if not take(":"): return false
			if not scan(depth+1): return false
			if take(closing): return true
			if not take(","): return false
	for token in ["true","false","null"]:
		if take(token): return true
	var start := at
	while at < source.length() and source[at] in "0123456789eE+.-":
		at += 1
		if at-start > 64: error = "json_limit"; return false
	if at == start: return false
	var number := source.substr(start,at-start)
	if number_pattern.search(number) == null: return false
	var value := number.to_float()
	if not is_finite(value) or absf(value) > 9007199254740991.0: return false
	# The writer's canonical lexical form also prevents an out-of-domain decimal
	# fraction from rounding into an apparently valid exact integer on decode.
	var canonical := str(int(value)) if value == floor(value) else JSON.stringify(value,"",true,true)
	return number == canonical

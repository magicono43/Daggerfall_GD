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
var _numbers: Array = []

func _init() -> void:
	number_pattern.compile("^-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?$")

static func plain(value: Variant, depth := 0, ancestors: Array = [], budget: Array = [0], owner_keys := false) -> bool:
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
				if not (key is String or (owner_keys and key is StringName)) or str(key).length() > 1024 or not plain(value[key],depth+1,parents,budget,owner_keys): return false
		else:
			for entry in value:
				if not plain(entry,depth+1,parents,budget,owner_keys): return false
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
	at = 0; values = 0; error = ""; _numbers.clear()
	limit = mini(remaining,MAX_VALUES)
	if not scan(0): return fail(error if not error.is_empty() else "malformed_json")
	space()
	if at != source.length(): return fail("malformed_json")
	var parser := JSON.new()
	if parser.parse(source) != OK: return fail("malformed_json")
	# Godot's decimal conversion can truncate writer-produced finite fractions.
	# Install the exact writer inverse established by the bounded scan.
	# Integer tokens remain exactly representable inside the declared domain.
	for correction: Dictionary in _numbers:
		if correction.path.is_empty(): parser.data = correction.value; continue
		var parent: Variant = parser.data
		for index in correction.path.size()-1: parent = parent[correction.path[index]]
		parent[correction.path.back()] = correction.value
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

func scan(depth: int, path: Array = []) -> bool:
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
			var child: Variant = count-1
			if c == "{":
				var key := string_token(true)
				if not key.ok: return false
				if keys.has(key.value): error = "duplicate_json_key"; return false
				keys[key.value] = true
				child = key.value
				if not take(":"): return false
			path.append(child)
			var scanned := scan(depth+1,path)
			path.pop_back()
			if not scanned: return false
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
	var decoded := canonical_number(number)
	if not decoded.ok: return false
	var value: float = decoded.value
	# The writer's canonical lexical form also prevents an out-of-domain decimal
	# fraction from rounding into an apparently valid exact integer on decode.
	if value != floor(value): _numbers.append({"path":path.duplicate(),"value":value})
	return true

static func canonical_number(number: String) -> Dictionary:
	var approximate := number.to_float()
	if not is_finite(approximate): return {"ok":false}
	if absf(approximate) <= 9007199254740991.0:
		var direct := str(int(approximate)) if approximate == floor(approximate) else JSON.stringify(approximate,"",true,true)
		if direct == number: return {"ok":true,"value":approximate}
	# The engine's decimal reader also loses significant digits after leading
	# fractional zeroes. Build a second approximation from the integer mantissa,
	# whose conversion does not have that truncation, before exact inversion.
	var unsigned := number.trim_prefix("-").to_lower()
	var parts := unsigned.split("e")
	var exponent := int(parts[1]) if parts.size() == 2 else 0
	var decimal: String = parts[0]
	var point := decimal.find(".")
	if point >= 0: exponent -= decimal.length()-point-1
	var digits := decimal.replace(".","")
	while digits.begins_with("0") and digits.length() > 1: digits = digits.substr(1)
	while digits.ends_with("0") and digits.length() > 1:
		digits = digits.left(-1)
		exponent += 1
	if digits.length() > 17 or abs(exponent) > 400: return {"ok":false}
	var scaled := float(int(digits))
	if exponent < -300: scaled = scaled*1e-300*pow(10.0,exponent+300)
	else: scaled *= pow(10.0,exponent)
	if number.begins_with("-"): scaled = -scaled
	# Search is only an inverse of this writer's spelling, never a tolerance or
	# a permissive number comparison. Every admitted candidate must serialize
	# byte-for-byte to the original token and remain inside the numeric domain.
	for seed in [scaled,approximate]:
		if not is_finite(seed): continue
		var bytes := PackedFloat64Array([seed]).to_byte_array()
		var bits := bytes.decode_s64(0)
		for offset in [0,-1,1,-2,2,-3,3,-4,4,-5,5,-6,6,-7,7,-8,8]:
			bytes.encode_s64(0,bits+offset)
			var candidate := bytes.decode_double(0)
			if not is_finite(candidate) or absf(candidate) > 9007199254740991.0: continue
			var spelling := str(int(candidate)) if candidate == floor(candidate) else JSON.stringify(candidate,"",true,true)
			if spelling == number: return {"ok":true,"value":candidate}
	return {"ok":false}

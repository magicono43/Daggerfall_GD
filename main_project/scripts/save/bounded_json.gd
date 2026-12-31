extends RefCounted
## A bounded grammar pass precedes Godot's allocating decoder. Duplicate keys,
## invalid UTF-8, oversized tokens/containers and excessive depth fail first.
const MAX_BYTES := 16777216
const MAX_VALUES := 4000000
const MAX_DEPTH := 32
# Godot rounds the decimal source literal for 2^53-1 down by one.
const MAX_EXACT := 9007199254740991
const MAX_EXACT_FLOAT := float(MAX_EXACT)
var source := ""
var at := 0
var values := 0
var error := ""
var limit := MAX_VALUES
var number_pattern := RegEx.new()
var _numbers: Array = []
# A simple string can be sliced directly. Escaped strings still need the
# bounded escape walk and JSON decoding before comparing duplicate keys.
var _special := RegEx.create_from_string(r'[\\\x00-\x1f]')
var _next_special := -1

func _init() -> void:
	number_pattern.compile("^-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?$")

static func plain(value: Variant, depth := 0, ancestors: Array = [], budget: Array = [0], owner_keys := false) -> bool:
	# Use one loop for the root and nested values. The wrapper is private
	# and contributes neither a level nor an extra value to the budget.
	return _children([value],depth,ancestors.duplicate(),budget,owner_keys)

static func _children(value: Variant, depth: int, ancestors: Array, budget: Array, owner_keys: bool) -> bool:
	var count: int = value.size()
	if count == 0: return true
	budget[0] += count
	if depth > MAX_DEPTH or count > 65536 or budget[0] > MAX_VALUES: return false
	var dictionary := value is Dictionary
	for entry: Variant in value:
		var child: Variant = entry
		if dictionary:
			if entry is String:
				if entry.length() > 1024: return false
			elif not owner_keys or not entry is StringName or str(entry).length() > 1024: return false
			child = value[entry]
		if child is String:
			if child.length() > 65536: return false
		elif child is int:
			if child < -MAX_EXACT or child > MAX_EXACT: return false
		elif child is float:
			if not is_finite(child) or absf(child) > MAX_EXACT_FLOAT: return false
		elif child is Dictionary or child is Array:
			for parent in ancestors:
				if is_same(parent,child): return false
			ancestors.append(child)
			if not _children(child,depth+1,ancestors,budget,owner_keys): return false
			ancestors.pop_back()
		elif not (child is bool or typeof(child) == TYPE_NIL): return false
	return true

func decode(bytes: PackedByteArray, remaining := MAX_VALUES) -> Dictionary:
	if bytes.size() > MAX_BYTES: return fail("json_limit")
	source = bytes.get_string_from_utf8()
	if source.to_utf8_buffer() != bytes: return fail("malformed_json")
	at = 0; values = 0; error = ""; _numbers.clear()
	limit = mini(remaining,MAX_VALUES)
	_next_special = -1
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
	if value is float and is_finite(value) and absf(value) <= MAX_EXACT_FLOAT and value == floorf(value): return int(value)
	if value is Dictionary or value is Array:
		# Only numbers can change type. Nested containers are already updated
		# in place, so avoid writing every unchanged child back to its parent.
		for key: Variant in (value if value is Dictionary else value.size()):
			var child: Variant = value[key]
			if child is float:
				if is_finite(child) and absf(child) <= MAX_EXACT_FLOAT and child == floorf(child): value[key] = int(child)
			elif child is Dictionary or child is Array: normalize(child)
	return value

func space() -> void:
	while at < source.length():
		var ch := source.unicode_at(at)
		if ch != 32 and ch != 9 and ch != 10 and ch != 13: break
		at += 1

func take(token: int) -> bool:
	space()
	if at >= source.length() or source.unicode_at(at) != token: return false
	at += 1
	return true

func string_token(key: bool) -> Variant:
	if at >= source.length() or source.unicode_at(at) != 34: return null
	var start := at
	# The cursor only advances. A string with escapes must not force every
	# later key (or all the earlier keys) onto the escape path.
	if _next_special < start:
		var special := _special.search(source,start)
		_next_special = special.get_start() if special != null else source.length()
	var end := source.find('"',start+1)
	if end >= 0 and end < _next_special and end-start-1 <= (1024 if key else 65536):
		at = end+1
		return source.substr(start+1,end-start-1) if key else ""
	at += 1
	while at < source.length():
		if at-start > (6146 if key else 393218): error = "json_limit"; return null
		var character := source.unicode_at(at)
		at += 1
		if character == 34:
			var parser := JSON.new()
			if parser.parse(source.substr(start,at-start)) != OK or not parser.data is String: return null
			if parser.data.length() > (1024 if key else 65536): error = "json_limit"; return null
			return parser.data
		if character < 32: return null
		if character == 92:
			if at >= source.length(): return null
			var escape := source[at]
			at += 1
			if escape == "u":
				if at+4 > source.length(): return null
				for i in 4:
					if not source[at+i] in "0123456789abcdefABCDEF": return null
				at += 4
			elif escape not in ["\"","\\","/","b","f","n","r","t"]: return null
	return null

func scan(depth: int, path: Array = []) -> bool:
	values += 1
	if depth > MAX_DEPTH or values > limit: error = "json_limit"; return false
	space()
	if at >= source.length(): return false
	var c := source.unicode_at(at)
	if c == 34: return string_token(false) != null
	if c == 123 or c == 91: # Object or array.
		at += 1
		var closing := 125 if c == 123 else 93
		if take(closing): return true
		var keys := {}
		var count := 0
		while true:
			count += 1
			if count > 65536: error = "json_limit"; return false
			var child: Variant = count-1
			if c == 123:
				space()
				var key: Variant = string_token(true)
				if key == null: return false
				if keys.has(key): error = "duplicate_json_key"; return false
				keys[key] = true
				child = key
				if not take(58): # colon
					return false
			path.append(child)
			var scanned := scan(depth+1,path)
			path.pop_back()
			if not scanned: return false
			if take(closing): return true
			if not take(44): return false # comma
	if c == 116 or c == 102 or c == 110:
		var literal := "true" if c == 116 else ("false" if c == 102 else "null")
		if source.substr(at,literal.length()) != literal: return false
		at += literal.length()
		return true
	var start := at
	var integer := true
	while at < source.length():
		var ch := source.unicode_at(at)
		if ch < 48 or ch > 57:
			if ch != 45 and ch != 43 and ch != 46 and ch != 69 and ch != 101: break
			if ch != 45 or at != start: integer = false
		at += 1
		if at-start > 64: error = "json_limit"; return false
	if at == start: return false
	# At most 15 decimal digits fit exactly. The only canonical zero is 0.
	# Longer tokens and fractions require the full writer-inverse check.
	var first := start+1 if c == 45 else start
	if integer and at-first <= 15:
		return at > first and (source.unicode_at(first) != 48 or at-start == 1)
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
	if absf(approximate) <= MAX_EXACT_FLOAT:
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
			if not is_finite(candidate) or absf(candidate) > MAX_EXACT_FLOAT: continue
			var spelling := str(int(candidate)) if candidate == floor(candidate) else JSON.stringify(candidate,"",true,true)
			if spelling == number: return {"ok":true,"value":candidate}
	return {"ok":false}

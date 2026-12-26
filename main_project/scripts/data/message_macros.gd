extends RefCounted
## DATA-016. Only the declared adapters interpret source syntax. Expansion
## accepts detached data. A string is always literal, including newlines.
const Tokens = preload("res://scripts/data/text_tokens.gd")
const TALK := {"pcn":"player","pcf":"first","cn":"town","reg":"region","key":"subject",
	"loc":"subject","di":"compass","pqn":"provider","pqp":"location","1com":"opening","n":"speaker"}
const QUEST := {"pcn":"player","pcf":"first","cn":"town","reg":"region"}
const LIMIT := 65536
const WORK := 8192

static func problem(kind: String, symbol: String) -> Dictionary:
	return {"ok":false,"kind":kind,"symbol":symbol,"reason":kind+" "+symbol}

## Host-controlled aliases only. A language file cannot register a handler.
static func aliases(base: Dictionary, registrations: Array) -> Dictionary:
	var names := base.duplicate()
	for row in registrations:
		if not row is Array or row.size()!=2 or not row[0] is String or not Tokens.identifier(row[0]) or not row[1] in base.values():
			return problem("invalid_registration",str(row))
		if names.has(row[0]): return problem("duplicate_registration",row[0])
		names[row[0]] = row[1]
	return {"ok":true,"names":names}

static func reference_token(symbol: String) -> Dictionary:
	return {"kind":"reference","name":symbol,"type":"string","format":"plain"}

static func imported(text: String, names: Dictionary, resources: Dictionary, talk := false) -> Dictionary:
	var pattern := RegEx.create_from_string("%%|%(\\w+)\\|?|(_{1,4}|==|=#|=)([a-zA-Z0-9.]+)_")
	var tokens := []
	var last := 0
	for match_: RegExMatch in pattern.search_all(text):
		var at := match_.get_start()
		if at>last: tokens.append({"kind":"text","text":text.substr(last,at-last)})
		last = match_.get_end()
		var word := match_.get_string()
		if word=="%%":
			tokens.append({"kind":"text","text":"%"})
			continue
		# %2com is an unused second subject in the single-topic adapter.
		if talk and word=="%2com":
			if not tokens.is_empty() and tokens.back().kind=="text" and tokens.back().text.ends_with(" "):
				tokens.back().text = tokens.back().text.left(-1)
				if tokens.back().text=="": tokens.pop_back()
			continue
		var symbol: String = names.get(match_.get_string(1),"")
		if match_.get_string(2)=="_" and not talk:
			var role := match_.get_string(3)
			if resources.get(role,{}).get("kind") in ["person","place","item"]: symbol = "resource."+role
		if symbol.is_empty(): return problem("unknown_symbol",word)
		tokens.append(reference_token(symbol))
	if last<text.length(): tokens.append({"kind":"text","text":text.substr(last)})
	return {"ok":true,"tokens":tokens}

static func expand(tokens: Array, facts: Dictionary) -> Dictionary:
	var out := {"tokens":[],"work":0,"size":0,"text":""}
	var result := _emit(tokens,facts,{},out)
	if not result.ok: return result
	if out.text.strip_edges().is_empty() and not out.tokens.any(func(t): return t.kind=="input_cursor"):
		return problem("empty_variant","")
	out.ok = true
	return out

static func _emit(tokens: Array, facts: Dictionary, stack: Dictionary, out: Dictionary) -> Dictionary:
	for t in tokens:
		out.work += 1
		if out.work>WORK: return problem("work_limit","")
		if not t is Dictionary: return problem("invalid_output","")
		match t.get("kind"):
			"reference":
				var symbol: Variant = t.get("name")
				if not symbol is String or not Tokens.identifier(symbol): return problem("unknown_symbol",str(symbol))
				if not facts.has(symbol): return problem("missing_input",symbol)
				var value: Variant = facts[symbol]
				if value==null: return problem("missing_entity",symbol)
				if t.get("type")=="int" and t.get("format")=="d" and value is int:
					value = str(value)
				elif t.get("type")!="string" or t.get("format")!="plain": return problem("invalid_output",symbol)
				if stack.has(symbol): return problem("cycle",symbol)
				if stack.size()>=8: return problem("depth_limit",symbol)
				var parts := []
				if value is String:
					if value.length()+out.size>LIMIT: return problem("size_limit",symbol)
					if value.strip_edges()=="": return problem("missing_input",symbol)
					var first := true
					for line in value.split("\n"):
						if not first:
							parts.append({"kind":"line_break"})
						first = false
						if line!="": parts.append({"kind":"text","text":line})
				elif value is Dictionary and value.size()==1 and value.get("nested") is Array and not value.nested.is_empty():
					parts = value.nested
				else: return problem("invalid_output",symbol)
				stack[symbol] = true
				var emitted := _emit(parts,facts,stack,out)
				stack.erase(symbol)
				if not emitted.ok: return emitted
				continue
			"text":
				if not t.get("text") is String or t.text.is_empty(): return problem("invalid_output","text")
				out.size += t.text.length()
				if out.size>LIMIT: return problem("size_limit","")
				for i in t.text.length():
					if t.text.unicode_at(i)<32 and t.text[i] not in ["\t","\n"]: return problem("invalid_output","literal")
				out.text += t.text
			"line_break","page_break","justify_left","justify_center":
				out.text += "\n"
			"font","position":
				if not t.get("operand") is int or t.operand<0 or t.operand>255: return problem("invalid_output",t.kind)
			"record_end","input_cursor":
				if not stack.is_empty(): return problem("invalid_output",t.kind)
			_: return problem("invalid_output","control")
		out.tokens.append(t.duplicate(true))
	return {"ok":true}

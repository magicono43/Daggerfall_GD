extends RefCounted
## DATA-017. Values are borrowed from a validated publication. Only the
## caller owns entropy, retries and assignment. No cached simulation state.
const Random = preload("res://scripts/rule/classic_random.gd")
const REDGUARD := [0,1,7,8,10,11,14,20,22,25,28,29,43,44,45,46,47,48,49,50,51,52,53,54,55,56,61]
const PREFIX := "packs/classic#region-"

static func region_bank(region: String, mappings: Dictionary, fallback := "") -> String:
	if mappings.has(region): return mappings[region]
	if region.begins_with(PREFIX):
		var index := region.trim_prefix(PREFIX)
		if index.is_valid_int() and int(index)>=0 and int(index)<62:
			return "Redguard" if int(index) in REDGUARD else "Breton"
	return fallback

static func mapped(banks: Dictionary, mapping: Dictionary, context: String, gender: String) -> Dictionary:
	var id: String = mapping.get(context,{}).get("bank","")
	var bank: Dictionary = banks.get(id,{})
	var patterns: Array = bank.get("patterns",{}).get(gender,[])
	var kind := "missing_mapping" if id.is_empty() else "missing_bank" if bank.is_empty() else "missing_pattern" if patterns.is_empty() else "available"
	return {"ok":not patterns.is_empty(),"kind":kind,"id":id,"bank":bank,"patterns":patterns,"context":context}

static func weighted(source: RefCounted, bank: Dictionary, patterns: Array) -> Dictionary:
	var total := 0
	for pattern in patterns: total += pattern.weight
	var draw: Dictionary = source.bounded(total)
	if not draw.ok: return draw
	var chosen: Dictionary = patterns[0]
	var offset: int = draw.value
	for pattern in patterns:
		if offset < pattern.weight: chosen = pattern; break
		offset -= pattern.weight
	var text := ""
	for part in chosen.parts:
		if part is String: text += part
		else:
			draw = source.bounded(bank.sets[part].size())
			if not draw.ok: return draw
			text += bank.sets[part][draw.value]
	return {"ok":true,"text":text,"pattern":chosen.id}

static func _parts(parts: Variant, optional := false) -> bool:
	if not parts is Array or parts.size()>8 or (not optional and parts.is_empty()): return false
	for bank: Variant in parts:
		if not bank is Array or bank.is_empty(): return false
		for word: Variant in bank:
			if not word is String or word.strip_edges().is_empty() or word.length()>64 or word.contains("\n") or word.contains("\r"): return false
	return true

static func custom_error(v: Variant, limit := 1032) -> String:
	if not v is Dictionary: return "expected multipart bank"
	var pattern: Variant = v.get("pattern","multipart")
	if not preload("res://scripts/mod/package_library.gd").valid_id(pattern): return "invalid pattern ID"
	var prefix: String = "pattern "+pattern+" field "
	for field in v:
		if field not in ["male","female","surname","join","pattern"]: return prefix+str(field)
	if not v.get("join") is String or v.join.length()>8 or v.join.contains("\n") or v.join.contains("\r"): return prefix+"join"
	var lengths := {}
	for field: String in ["male","female","surname"]:
		if not _parts(v.get(field),field=="surname"): return prefix+field
		var length := 0
		for parts: Array in v[field]:
			var longest := 0
			for word: String in parts: longest = maxi(longest,word.length())
			length += longest
		lengths[field] = length
	var tail: int = 0 if v.surname.is_empty() else v.join.length()+lengths.surname
	if maxi(lengths.male,lengths.female)+tail>limit: return prefix+"maximum length"
	return ""

static func custom(v: Variant) -> bool:
	return custom_error(v).is_empty()

static func draw(source: RefCounted, size: int, classic: bool) -> int:
	if classic: return source.raw().value % size
	var read: Dictionary = source.bounded(size)
	return int(read.value) if read.ok else -1

## Street rolls its optional tail before the first part. Placed and
## biography roll afterwards. Proprietors consume only the given name.
static func compose(source: RefCounted, id: String, bank: Variant, gender: int, purpose: String) -> String:
	if gender not in [0,1] or purpose not in ["street","placed","biography","proprietor","ruler"]: return ""
	var classic := purpose in ["placed","proprietor"]
	var first: Array
	var last := []
	var join := " "
	var suffix := ""
	if bank is Array:
		if id=="Redguard":
			first = bank.slice(0,3)
			if purpose=="street":
				var roll := 0 if gender==1 else draw(source,100,false)
				if roll<0: return ""
				if roll<75: first.append(bank[3+gender])
		else:
			first = bank.slice(2*gender,2*gender+2)
			if purpose!="proprietor":
				last = bank.slice(0,2) if id=="Nord" else bank.slice(4,6)
				if id=="Nord": suffix = "sen"
	else:
		first = bank[["male","female"][gender]]
		last = bank.surname
		join = bank.join
	var text := ""
	for group: Array in [first,last]:
		if is_same(group,last) and not last.is_empty(): text += join
		for words: Array in group:
			var index := draw(source,words.size(),classic)
			if index<0: return ""
			text += words[index]
		if is_same(group,first) and id=="Redguard" and purpose!="street":
			var roll := 0 if gender==1 else draw(source,100,classic)
			if roll<0: return ""
			if roll<75:
				var words: Array = bank[3+gender]
				var index := draw(source,words.size(),classic)
				if index<0: return ""
				text += words[index]
	return text+suffix

static func preview(id: String, bank: Variant, seed: int, gender: int) -> Dictionary:
	var source := Random.create(seed)
	var pattern: String = str(bank.get("pattern","multipart")) if bank is Dictionary else id
	var report := {"ok":false,"bank":id,"pattern":pattern,"context":"placed","kind":"malformed","name":""}
	if bank==null:
		report.kind = "missing"
		return report
	if source==null or gender not in [0,1] or id.strip_edges().is_empty(): return report
	if id in ["Redguard","Breton","Nord"]:
		if not _parts(bank) or bank.size()!={"Redguard":5,"Nord":4,"Breton":6}[id]: return report
	else:
		var problem := custom_error(bank,256)
		if not problem.is_empty():
			report["field"] = problem
			return report
	report.name = compose(source,id,bank,gender,"placed")
	report.ok = true
	report.kind = "generated"
	return report

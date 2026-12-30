extends RefCounted
## DATA publishes works independently of their copies. Only explicit ITEM pool
## membership grants an item. No localized presentation field can set its price.
const DOMAIN := "readables.works"
const VERSION := "readable-v1"
const Geo = preload("res://scripts/data/geography_inputs.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const Text = preload("res://scripts/data/text_catalog.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const MESSAGES := ["notebook","empty","restart","unavailable","map","discovery","note","exhausted","weight","previous","next","exit"]
var classic: RefCounted
var media: RefCounted
var _ticket := -1
var _published := false
var _works := {}
var _messages := {}
var _layout := {}
var _mode := "scroll"
var _step := 24
var _journal := {}
var _journal_provider := ""
const JOURNAL_TABS := ["active","history","notebook","messages"]
const JOURNAL_KEYS := {"category":"N","exit":"E","search":"F","add":"A","map":"M"}

static func candidates(sites: Array, rule: Dictionary, known: Dictionary) -> Array:
	var allowed := {}
	var excluded := {}
	for id in rule.include: allowed[id] = true
	for id in rule.hidden: excluded[id] = true
	var pool := []
	for site in sites:
		if known.has(site) or excluded.has(site) or (not allowed.is_empty() and not allowed.has(site)): continue
		if rule.fixed == "" or rule.fixed == site: pool.append(site)
	return pool

static func keys(value: Variant, fields: Array) -> bool:
	return value is Dictionary and value.size() == fields.size() and value.has_all(fields)

static func reason(v: Dictionary) -> String:
	var special: Variant = v.get("special")
	if v.type == "map":
		return "" if keys(special,["rule"]) and IDs.valid_id(special.rule) else "Explicit map rule required."
	return "" if v.type == "book" and keys(special,["work","price"]) and IDs.valid_id(special.work) and N.integer(special.price,0,1000000000) else "Book work and independent price required."

static func apply(record: Dictionary, v: Dictionary) -> void:
	record.state.contents = v.special.duplicate(true)
	if v.type == "book":
		record.value = int(v.special.price)
		record.state.contents.price = record.value
		record.state.contents.cover = record.visual.variant

static func disclosure(record: Dictionary, v: Dictionary, definitions: RefCounted, locale := "en") -> Dictionary:
	var title: String
	var author := ""
	if v.type == "book":
		var header: Dictionary = definitions.point_query(DOMAIN,{"op":"title","id":v.special.work,"locale":locale})
		title = header.title if header.ok else message(definitions,locale,"unavailable")
		if header.ok: author = header.author
	else: title = message(definitions,locale,"map")
	var weight := message(definitions,locale,"weight").replace("%kg","%.2f" % (record.weight_kg*record.quantity))
	var result := {"ok":true,"applicable":true,"name":title,"info":title+"\n"+weight}
	if not author.strip_edges().is_empty(): result.author = author
	return result

static func message(definitions: RefCounted, locale: String, key: String) -> String:
	var translated := Text.lookup(definitions,"reading",key,locale)
	if translated.ok and not translated.text.strip_edges().is_empty() and (key not in ["discovery","note"] or translated.text.count("%map") == 1): return translated.text
	var read: Dictionary = definitions.point_query(DOMAIN,{"op":"message","id":key})
	return read.get("text","")

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"item.construction","geography.inputs","media.assets"],
		"reference_projection":{"geography.inputs":"selected_values"},"operations":["add","replace","patch"],
		"required_resources":["catalog"],"capabilities":["data."+VERSION]}

func validate_resource_path(path: String) -> String:
	return "" if path == "catalog" else "Reading definitions use catalog."

func bundled_contributions() -> Array:
	return [{"root":"res://content/items","file":"works.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/items/works.json")}]

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var value := previous.merged(fields,true).duplicate(true)
	var paths := fields.keys()
	if previous.kind=="reader" and fields.has("journal_edit"):
		var edits: Variant = fields.journal_edit
		if fields.size()!=1 or not edits is Dictionary or edits.is_empty(): return {"ok":false,"reason":"Expected named Journal edits alone."}
		value.journal_edit = previous.get("journal_edit",{}).merged(edits,true)
		paths = []
		for target in edits: paths.append("journal_edit."+str(target))
	# Each locale is one indivisible target. A French translation cannot
	# erase an English base, or inherit an earlier French chapter by accident.
	if previous.kind == "work" and fields.get("editions") is Dictionary:
		value.editions = previous.editions.merged(fields.editions,true)
		paths.erase("editions")
		for locale: String in fields.editions: paths.append("editions."+locale)
	return {"ok":true,"value":value,"field_paths":paths}

func validate_record(id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Reading schema and provenance required."
	match v.get("kind"):
		"reader":
			if id != "reader" or v.size() != 4 + int(v.has("mode")) + int(v.has("scroll_step")) + int(v.has("layout")) + int(v.has("journal")) + int(v.has("journal_edit")) or not keys(v.get("messages"),MESSAGES): return "Reader vocabulary required."
			if v.get("mode","scroll") not in ["scroll","paged"]: return "Book mode must be scroll or paged."
			# Even the smallest valid body must not skip content.
			if not N.integer(v.get("scroll_step",24),1,64): return "Book scroll_step must be an integer from 1 to 64."
			if v.has("journal") and not valid_journal(v.journal): return "Invalid Journal target, key, layout or color."
			if v.has("journal_edit"):
				if not v.journal_edit is Dictionary or v.journal_edit.is_empty() or v.journal_edit.has("view"): return "Expected named Journal targets."
				for key in v.journal_edit:
					if not valid_journal({key:v.journal_edit[key]},false): return "Invalid Journal target "+str(key)
			if v.has("layout") and not valid_layout(v.layout): return "Complete, non-overlapping book controls, text fields and RGB colors required."
			for msg: Variant in v.messages.values():
				if not msg is String or msg.is_empty() or msg.length() > 2000: return "Invalid reader message."
			for key in ["discovery","note"]:
				if v.messages[key].count("%map") != 1: return "Map text needs exactly one location reference."
		"map":
			if not keys(v,["schema","kind","provenance","region","fixed","hidden","include","consume"]+(["weights"] if v.has("weights") else [])) or not v.consume is bool or (v.region != "current" and not Geo.valid_ref(v.region)) or (v.fixed != "" and not Geo.valid_ref(v.fixed)): return "Map area, target, permissions and consumption rule required."
			var seen := {}
			for entries: Variant in [v.hidden,v.include]:
				if not entries is Array or entries.size() > 32768: return "Bounded site list required."
				for site: Variant in entries:
					if not Geo.valid_ref(site) or seen.has(site): return "Unique explicit site references required."
					seen[site] = true
			if v.fixed != "" and (v.fixed in v.hidden or (not v.include.is_empty() and v.fixed not in v.include)): return "Fixed site excluded by this map."
			if v.has("weights"):
				if not v.weights is Dictionary or v.fixed != "" or v.include.is_empty(): return "Weights require an explicit random include pool."
				var total: int = v.include.size()
				for site: String in v.weights:
					if not seen.has(site) or site in v.hidden or not N.integer(v.weights[site],1,0xffffffff): return "Expected a positive integer map weight for included site "+site
					total += int(v.weights[site])-1
				if total > 0xffffffff: return "Combined map weight exceeds the bounded draw range."
		"work":
			if not keys(v,["schema","kind","provenance","classic","base","editions"]) or not N.integer(v.classic,-1,255) or (v.classic != -1 and id != "book-"+str(int(v.classic))) or not v.base is String or not Text.locale_id(v.base) or not v.editions is Dictionary: return "Stable work, classic mapping and edition table required."
			for locale: String in v.editions:
				var ed: Variant = v.editions[locale]
				if not Text.locale_id(locale) or not keys(ed,["title","author","sections"]) or not ed.title is String or ed.title.length() > 1024 or not ed.author is String or ed.author.length() > 1024 or not ed.sections is Array or ed.sections.size() > 4096: return "Invalid edition structure."
				var seen := {}
				var count := 0
				for section: Variant in ed.sections:
					if not section is Dictionary or not keys(section,["anchor","text"]+(["image"] if section.has("image") else [])) or not IDs.valid_id(section.anchor) or seen.has(section.anchor) or not section.text is String: return "Distinct passage anchors and plain body text required."
					seen[section.anchor] = true
					count += section.text.length()
					if count > 262144: return "Edition exceeds the reader text limit."
					if not section.has("image"): continue
					var image: Variant = section.image
					if not keys(image,["provider","key","required","standalone","alt","caption"]) or (image.provider != "@loose" and not IDs.valid_id(image.provider)) or not IDs.valid_id(image.key) or not image.required is bool or not image.standalone is bool or not image.alt is String or image.alt.length() > 2048 or not image.caption is String or image.caption.length() > 2048: return "Image export, requirement, layout and literal description required."
					count += image.caption.length() + image.alt.length()
					if count > 262144: return "Edition exceeds the reader text limit."
		_: return "Unknown readable definition."
	return ""

# A whole journal replaces the previous presentation. Named edits merge
# into the resolved profile without granting any new verbs or callbacks.
static func valid_journal(v: Variant, composed := true) -> bool:
	if not v is Dictionary or v.get("view","book") not in ["book","paper"]: return false
	var keys_used := []
	for key in JOURNAL_KEYS:
		var code: Variant = v.get(key,JOURNAL_KEYS[key])
		if not code is String or code.length()!=1 or code<"A" or code>"Z" or (composed and code in keys_used) or code in ["J","K"]: return false
		keys_used.append(code)
	for key in v:
		match key:
			"view","category","exit","search","add","map": pass
			"search_enabled","add_button":
				if not v[key] is bool: return false
			"categories":
				var tabs: Variant = v[key]
				if not tabs is Array or tabs.size()!=JOURNAL_TABS.size(): return false
				for tab in JOURNAL_TABS:
					if not tabs.has(tab): return false
			"shortcut":
				if v[key] not in ["search","category","exit","add"]: return false
			"ink","shadow","paper","highlight":
				if not v[key] is String or v[key].length()!=6 or not Color.html_is_valid(v[key]): return false
			"body":
				var b: Variant = v[key]
				if not b is Array or b.size()!=4 or not b.all(func(n):return N.integer(n,0,320)): return false
				if b[0]<10 or b[1]<38 or b[2]<150 or b[3]<70 or b[0]+b[2]>310 or b[1]+b[3]>176: return false
			_: return false
	if composed and v.get("shortcut")=="search" and not search_enabled(v): return false
	if composed and v.get("shortcut")=="add" and not v.get("add_button",false): return false
	if composed and v.has("highlight") and v.highlight.to_lower()==v.get("paper","443834").to_lower(): return false
	return not composed or v.get("ink","f3ef2c").to_lower()!=v.get("paper","443834").to_lower()

# Existing search bindings and shortcuts are explicit requests for Search.
static func search_enabled(profile: Dictionary) -> bool:
	return profile.get("search_enabled",profile.has("search") or profile.get("shortcut")=="search")

static func journal_profile(v: Dictionary) -> Dictionary:
	return v.get("journal",{}).merged(v.get("journal_edit",{}),true).duplicate(true)

static func valid_layout(layout: Variant) -> bool:
	if not keys(layout,["controls","fields","ink","shadow","paper"]): return false
	for key in ["ink","shadow","paper"]:
		var color: Variant = layout[key]
		if not color is String or color.length() != 6: return false
		for digit in color.to_lower():
			if digit not in "0123456789abcdef": return false
	if layout.ink.to_lower() == layout.paper.to_lower(): return false
	var occupied := []
	var minimum := {"title":[120,10],"body":[120,64],"page":[68,10],"previous":[48,12],"next":[48,12],"exit":[48,12]}
	for pair in [["controls",["previous","next","exit"]],["fields",["title","body","page"]]]:
		if not keys(layout[pair[0]],pair[1]): return false
		for id: String in pair[1]:
			var rect: Variant = layout[pair[0]][id]
			if not rect is Array or rect.size() != 4: return false
			for n: Variant in rect:
				if not N.integer(n,0,320): return false
			if rect[2] < minimum[id][0] or rect[3] < minimum[id][1] or rect[0]+rect[2] > 320 or rect[1]+rect[3] > 200: return false
			var bounds := Rect2(rect[0],rect[1],rect[2],rect[3])
			for other: Rect2 in occupied:
				if bounds.intersects(other): return false
			occupied.append(bounds)
	return true

func reference_targets(_domain: String, resources: Dictionary) -> Array:
	var refs := {}
	for row: Dictionary in resources.get(DOMAIN+":catalog",{}).get("records",{}).values():
		var v: Dictionary = row.value
		if v.kind != "map": continue
		for site in v.hidden + v.include + [v.region,v.fixed]:
			if site not in ["","current"]: refs[site] = true
	return refs.keys()

static func _issue(row: Dictionary, key: String, id: String, reason_text: String, target: Dictionary) -> Dictionary:
	var origin: Dictionary = row.get("fields",{}).get(key,row.get("winner",{}))
	# A whole replacement can remove a shipped dependency. Recovery should
	# offer that replacement, even after unrelated adds or patches.
	if origin.is_empty() or str(origin.provider).begins_with("@shipped/"):
		var missing: Dictionary = target.get("replacement_source",{})
		var mismatch: Dictionary = target.get("records",{}).get(id,{}).get("fields",{}).get("kind",{})
		if not mismatch.is_empty(): origin = mismatch
		elif not missing.is_empty(): origin = missing
	var token: String = origin.get("token","")
	return {"source":row.get("identity",{}).get("record",DOMAIN),"target":id,"reason":reason_text,"provider":origin,"referring":row.get("identity",{}),"token":token,"omittable":not token.is_empty() and not str(origin.provider).begins_with("@shipped/")}

static func issues(resources: Dictionary) -> Array:
	var catalog: Dictionary = resources.get(DOMAIN+":catalog",{})
	var rows: Dictionary = catalog.get("records",{})
	var errors := []
	if rows.get("reader",{}).get("value",{}).get("kind") != "reader": errors.append(_issue({},"kind","reader","Reader vocabulary missing.",catalog))
	elif not valid_journal(journal_profile(rows.reader.value)):
		var row: Dictionary = rows.reader
		var merged := journal_profile(row.value)
		var targets := []
		var used := {}
		for key in JOURNAL_KEYS:
			var code: String = merged.get(key,JOURNAL_KEYS[key])
			if used.has(code): targets.append_array([key,used[code]])
			used[code] = key
		if merged.get("ink","f3ef2c").to_lower()==merged.get("paper","443834").to_lower():
			targets.append_array(["ink","paper"])
		if merged.has("highlight") and merged.highlight.to_lower()==merged.get("paper","443834").to_lower():
			targets.append_array(["highlight","paper"])
		if merged.get("shortcut")=="search" and not search_enabled(merged):
			targets.append_array(["shortcut","search_enabled"])
		if merged.get("shortcut")=="add" and not merged.get("add_button",false):
			targets.append_array(["shortcut","add_button"])
		var contributors := []
		for key in targets:
			var field: String = "journal_edit."+key if row.value.get("journal_edit",{}).has(key) else "journal"
			if field not in contributors and row.fields.has(field): contributors.append(field)
		for key in contributors:
			errors.append(_issue(row,key,key,"Conflicting Journal targets "+", ".join(targets),catalog))
		if errors.is_empty(): errors.append(_issue(row,"journal","reader","Conflicting Journal edits.",catalog))
	for row: Dictionary in resources.get("item.construction:profiles",{}).get("records",{}).values():
		var v: Dictionary = row.value
		if v.get("type") not in ["book","map"]: continue
		var key: String = v.special.work if v.type == "book" else v.special.rule
		if rows.get(key,{}).get("value",{}).get("kind") != ("work" if v.type == "book" else "map"):
			errors.append(_issue(row,"special",key,"Required readable definition is unavailable.",catalog))
	for row: Dictionary in rows.values():
		var v: Dictionary = row.value
		if v.kind != "map": continue
		for key in ["region","fixed","hidden","include"]:
			for target: String in (v[key] if v[key] is Array else [v[key]]):
				if target in ["current",""]: continue
				var ref := target.split("#")
				var resource: Dictionary = resources.get(Geo.DOMAIN+":"+ref[0],{})
				var dest: Dictionary = resource.get("records",{}).get(ref[1],{}).get("value",{})
				if dest.get("kind") != ("region" if key == "region" else "location") or (key in ["fixed","include"] and v.region != "current" and dest.data.region != v.region):
					errors.append(_issue(row,key,target,"Required geographic target or region is unavailable.",resource))
				elif key in ["fixed","include"] and not Geo.map_eligible(dest):
					errors.append(_issue(row,key,target,"Map disclosure denied by location map_reveal for "+target,resource))
	return errors

func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket
	_published = false
	_works.clear()
	_messages.clear()
	_layout.clear()
	_journal.clear()
	_journal_provider = ""

func validate_references(resources: Dictionary) -> Array:
	var errors := issues(resources)
	if not errors.is_empty(): return errors
	for row: Dictionary in resources[DOMAIN+":catalog"].records.values():
		var v: Dictionary = row.value
		if v.kind == "reader":
			_messages = v.messages.duplicate()
			_journal = journal_profile(v)
			_journal_provider = row.fields.get("journal",row.winner).provider
			_layout = v.get("layout",{}).duplicate(true)
			_mode = v.get("mode","scroll")
			_step = int(v.get("scroll_step",24))
			continue
		if v.kind != "work": continue
		var work := {"base":v.base,"editions":{},"identity":row.identity,"problems":[]}
		for locale: String in v.editions:
			var ed := _edition(resources,v.editions[locale])
			if ed.ok: work.editions[locale] = ed
			else: work.problems.append({"locale":locale,"reason":ed.reason})
		if v.classic >= 0:
			var source: Dictionary = classic.readable_book(int(v.classic)) if classic != null else {"ok":false}
			var header := classic_edition(source)
			if header.ok: work.editions["@source"] = header
			else: work.problems.append({"locale":"@source","reason":header.reason})
		_works[row.identity.record] = work
	return []

func _edition(resources: Dictionary, ed: Dictionary) -> Dictionary:
	if ed.title.strip_edges().is_empty() or ed.sections.is_empty(): return {"ok":false,"reason":"Edition lacks title or passages."}
	var result := {"ok":true,"title":ed.title,"author":ed.author,"sections":[],"edition":Hash.digest_plain(ed)}
	for entry: Dictionary in ed.sections:
		if not entry.has("image") and entry.text.strip_edges().is_empty(): return {"ok":false,"reason":"Empty passage."}
		var part := entry.duplicate(true)
		if entry.has("image"):
			var img: Dictionary = entry.image
			var row: Dictionary = resources.get("media.assets:exports/"+img.provider,{}).get("records",{}).get(img.key,{})
			var extent: Dictionary = media.candidate_image_extent(_ticket,img.key,row) if media != null and not row.is_empty() else {"ok":false}
			if not extent.ok:
				if img.required: return {"ok":false,"reason":"Missing required illustration."}
				part.erase("image")
				part.text = "\n".join([img.alt if not img.alt.is_empty() else "[ ]",img.caption,part.text]).strip_edges()
		result.sections.append(part)
	return result

func finish_candidate(_resources: Dictionary, valid: bool) -> void:
	_published = valid
	if not valid: dispose()

func dispose() -> void:
	_works.clear()
	_messages.clear()
	_layout.clear()
	_journal.clear()
	_journal_provider = ""
	_published = false

func point_query(ticket: int, context: Dictionary) -> Dictionary:
	if ticket != _ticket or not _published: return {"ok":false,"kind":"before_readiness"}
	var id: Variant = context.get("id")
	match context.get("op"):
		"journal": return {"ok":true,"profile":_journal.duplicate(true),"provider":_journal_provider}
		"layout": return {"ok":true,"layout":_layout.duplicate(true),"mode":_mode,"scroll_step":_step}
		"message": return {"ok":_messages.has(id),"text":_messages.get(id,"")}
		"work": return {"ok":_works.has(id),"identity":_works.get(id,{}).get("identity",{})}
		"title","edition": pass
		_: return {"ok":false,"kind":"invalid_reading_query"}
	if not _works.has(id): return {"ok":false,"kind":"unavailable"}
	var work: Dictionary = _works[id]
	for locale: String in [str(context.get("locale","")),work.base,"@source"]:
		if not work.editions.has(locale): continue
		var ed: Dictionary = work.editions[locale]
		var result := {"ok":true,"work":work.identity,"locale":locale,"edition":ed.edition,"title":ed.title,"author":ed.author,"problems":work.problems}
		if context.op == "edition":
			result.sections = decode(ed) if ed.has("bytes") else ed.sections
			if result.sections.is_empty(): return {"ok":false,"kind":"unavailable","reason":"Unreadable passages."}
		return result
	return {"ok":false,"kind":"unavailable","problems":work.problems}

static func classic_edition(source: Dictionary) -> Dictionary:
	if not source.get("ok",false): return {"ok":false,"reason":source.get("reason","Missing original book.")}
	var data: PackedByteArray = source.bytes
	var title := data.slice(0,64).get_string_from_ascii().strip_edges()
	var author := data.slice(64,128).get_string_from_ascii().strip_edges()
	var first := data.decode_u32(236)
	if title.is_empty() or data[-1] != 246: return {"ok":false,"reason":"Invalid classic title or end marker."}
	# The external bytes are the locked edition. Qualify supported formatting
	# once at publication. Keep the common ASCII path free of temporary arrays.
	var text := false
	var operand := false
	for i in range(first,data.size()-1):
		var code := data[i]
		if operand:
			operand = false
			continue
		if code >= 32 and code <= 126:
			if code > 32: text = true
			continue
		if code == 249 or code == 251: operand = true
		elif code > 1 and code != 246 and code != 252 and code != 253: return {"ok":false,"reason":"Unsupported book control."}
	if operand: return {"ok":false,"reason":"Missing book control operand."}
	if not text: return {"ok":false,"reason":"Empty original book."}
	return {"ok":true,"title":title,"author":author,"edition":source.sha256,"bytes":data,"start":first}

static func decode(ed: Dictionary) -> Array:
	# Some directory offsets land inside a paragraph. Traverse bytes once,
	# respecting actual EndOfPage markers and never duplicating a suffix.
	var data: PackedByteArray = ed.bytes
	var sections := []
	var lines := PackedStringArray()
	var i: int = ed.start
	var start := i
	var centered := false
	var centers := []
	# Keep the original line indices for existing marks. In DFU only a
	# genuinely empty line adds a spacer and resets paragraph alignment.
	# A formatting-only line sets the style without taking up a row.
	var gaps := {}
	var blanks := 0
	var formatted := false
	var printed := false
	var font := 4
	var fonts := []
	while i < data.size():
		var code := data[i]
		i += 1
		if code in [249,251]:
			if code == 249:
				font = data[i]
				formatted = true
			i += 1
		elif code in [252,253]:
			centered = code == 253
			formatted = true
		elif code in [0,1,246]:
			if code == 0:
				if not printed and not formatted:
					blanks += 1
					centered = false
				printed = false
				formatted = false
			if code != 1: lines.append("")
			if code == 246:
				var body := "\n".join(lines).strip_edges()
				if not body.is_empty():
					sections.append({"anchor":"classic-"+str(start),"text":body,"lines":lines,"centers":centers,"fonts":fonts,"gaps":gaps})
				start = i
				lines = PackedStringArray()
				gaps = {}
				centers = []
				fonts = []
		else:
			var j := i - 1
			while i < data.size() and data[i] >= 32 and data[i] <= 126: i += 1
			if lines.is_empty(): lines.append("")
			if blanks > 0:
				gaps[lines.size()-1] = blanks
				blanks = 0
			printed = true
			if centered: centers.append(lines.size()-1)
			if font == 2: fonts.append(lines.size()-1)
			lines[-1] += data.slice(j,i).get_string_from_ascii()
	return sections

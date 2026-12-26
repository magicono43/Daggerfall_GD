extends RefCounted
## Application DATA projection. Pure template expansion. Owners select and retain variants.
const Tokens = preload("res://scripts/data/text_tokens.gd")
const Catalog = preload("res://scripts/data/text_catalog.gd")
const VERSION := "structured-text-v1"

static func read(classic: RefCounted, record: int) -> Dictionary:
	var raw: Dictionary = classic.read_record("TEXT.RSC",record)
	if not raw.ok:
		return raw
	return Tokens.decode_classic(raw.bytes,raw.source,record,raw.offset)

## Mapping is an explicit caller-owned declaration, never inferred from key wording.
## Normal catalog fallback completes first; mapped classic source is tried only
## for exhausted ordinary text. Independent essential recovery always wins.
static func lookup(registry: RefCounted, classic: RefCounted, collection: String, key: String, locale: String, mappings: Dictionary, required_controls: Variant = null) -> Dictionary:
	var result := Catalog.lookup(registry,collection,key,locale,"",required_controls)
	if result.ok:
		return result
	var target := collection + "/" + key
	if mappings.has(target):
		if not mappings[target] is int or mappings[target] < 0 or mappings[target] >= 65535:
			result.diagnostics.append({"kind":"invalid_mapping","source":target,"reason":"Explicit TEXT.RSC ID must be an unsigned 16-bit integer."})
		else:
			var decoded := read(classic,mappings[target])
			if decoded.ok and required_controls is Array:
				var structure := Tokens.require_structure(decoded.tokens,required_controls)
				if not structure.ok:
					structure.source = decoded.source
					structure.record = decoded.record
					decoded = structure
			if decoded.ok:
				decoded.kind = "source"
				decoded.collection = collection
				decoded.key = key
				decoded.locale = locale
				decoded.diagnostics.append_array(result.diagnostics)
				return decoded
			result.diagnostics.append(decoded)
	return result

const Macros = preload("res://scripts/data/message_macros.gd")

static func prepare(registry: RefCounted, scope: Dictionary, collection: String, key: String, variant: Variant, tokens: Array, values: Dictionary, source: Variant) -> Dictionary:
	var facts := {}
	var needed := Tokens.references(tokens).keys()
	var visited := {}
	while not needed.is_empty():
		var symbol: String = needed.pop_back()
		if visited.has(symbol) or not values.has(symbol): continue
		visited[symbol] = true
		var value: Variant = values[symbol]
		if value is Dictionary and value.get("nested") is Array:
			for token in value.nested:
				if token is Dictionary and token.get("kind")=="reference" and token.get("name") is String:
					needed.append(token.name)
			value = value.duplicate(true)
		facts[symbol] = value
	return {"registry":registry.get_instance_id(),"ticket":registry.content_ticket(),"scope":scope.duplicate(true),
		"collection":collection,"key":key,"variant":variant,"source":source,"tokens":tokens,"values":facts}

static func resolve(registry: RefCounted, scope: Dictionary, instance: Dictionary, locale: String, essential := true, presentation: RefCounted = null, caption := false) -> Dictionary:
	if registry==null or instance.get("registry")!=registry.get_instance_id() or registry.content_ticket()<0 or instance.get("ticket")!=registry.content_ticket() or scope.is_empty() or instance.get("scope")!=scope:
		return {"ok":false,"kind":"stale_context","diagnostics":[]}
	var key: String = instance.key
	var row: Dictionary = registry.message_translation(instance.collection,key,locale,instance.variant)
	var reports := []
	var tiers := [locale]
	if row.has("base") and row.base!=locale: tiers.append(row.base)
	tiers.append("")
	for lang: String in tiers:
		var entry: Dictionary = row.get("entries",{}).get(lang,{})
		var candidate := {"ok":true,"tokens":instance.tokens} if lang=="" else Catalog.candidate(entry,instance.variant,instance.tokens)
		var origin: Variant = instance.source if lang=="" else entry.get("winner",{})
		var details := {"collection":instance.collection,"key":key,"variant":instance.variant,"locale":lang,"source":origin}
		var expanded := Macros.expand(candidate.tokens,instance.values) if candidate.ok else candidate
		if expanded.ok and presentation!=null:
			if not presentation.literal(expanded.text,"small-ui",locale).diagnostics.is_empty():
				expanded = Macros.problem("missing_glyph",key)
			elif caption and (expanded.text.length()>64 or expanded.text.contains("\n")):
				expanded = Macros.problem("invalid_caption",key)
		if expanded.ok:
			expanded.merge(details)
			expanded.kind = "source" if lang=="" else "selected" if lang==locale else "base"
			expanded.diagnostics = reports
			return expanded
		reports.append(details.merged(expanded))
	return {"ok":false,"kind":"essential_failure" if essential else "missing","diagnostics":reports,
		"text":"Message unavailable." if essential else "<Missing text %s/%s variant=%s locale=%s>"%[instance.collection,key,instance.variant,locale]}

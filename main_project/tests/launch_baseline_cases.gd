extends RefCounted
## Compare the same pinned inputs under the generated and byte-only transports.
## Binary Variant digests preserve numeric types, record/field order and metadata.
const KEYS := ["geography.inputs:packs/classic","layout.inputs:packs/classic","faction-quest.inputs:packs/dfu"]

func digest(value: Variant) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(var_to_bytes(value))
	return hash.finish().hex_encode()

func snapshot(registry: RefCounted, audit: RefCounted) -> Dictionary:
	var candidate: Dictionary = registry._candidate
	var signatures := {}
	for key: String in KEYS:
		var domain := key.get_slice(":",0)
		var index: Dictionary = registry._adapters[domain].adapter.read_only_index(candidate.ticket)
		audit.check(key+" index built",true,index.ok)
		var resource: Dictionary = candidate.resources[key]
		var durable := HashingContext.new()
		durable.start(HashingContext.HASH_SHA256)
		for record: Dictionary in resource.records.values():
			durable.update(var_to_bytes(registry.persistence_record(record)))
		signatures[key] = {"catalog":digest(resource),"save":durable.finish().hex_encode(),"index":digest(index),"token":resource.winner.token}
	return signatures

func overrides(registry: RefCounted, audit: RefCounted) -> Dictionary:
	var key: String = KEYS[0]
	var resource: Dictionary = registry._candidate.resources[key].duplicate()
	var id := "climate-223"
	resource.records = {id:resource.records[id].duplicate(true)}
	var base := {key:resource}
	var row := {"id":id,"value":resource.records[id].value.duplicate(true)}
	var message := {"domain":"geography.inputs","path":"packs/classic","operation":"replace","entries":[row]}
	var source := {"provider":"example.mod","version":"1.0.0","file":"climate.json","root":"fixture","token":"example"}
	row.value.data.name = "Replacement"
	var applied: Dictionary = registry.apply_contribution(base,JSON.stringify(message).to_utf8_buffer(),source)
	audit.check("installed replacement accepted",true,applied.ok)
	if not applied.ok: return applied
	var replaced: Dictionary = applied.resources
	audit.check("record origin survives replacement",resource.records[id].identity,replaced[key].records[id].identity)
	message.operation = "patch"
	row.value = {"data":row.value.data}
	row.value.data.name = "Patched"
	applied = registry.apply_contribution(replaced,JSON.stringify(message).to_utf8_buffer(),source)
	audit.check("installed patch accepted",true,applied.ok)
	if not applied.ok: return applied
	source.provider = "@loose"
	row.value.data.name = "Loose"
	applied = registry.apply_contribution(applied.resources,JSON.stringify(message).to_utf8_buffer(),source)
	audit.check("loose winner",true,applied.ok and applied.resources[key].records[id].value.data.name == "Loose" and applied.resources[key].records[id].fields.data.provider == "@loose")
	if not applied.ok: return applied
	var current: Dictionary = applied.resources
	var before := digest(current)
	row.value.data.name = "Must roll back"
	message.entries.append({"id":"absent","value":{}})
	var missing: Dictionary = registry.apply_contribution(current,JSON.stringify(message).to_utf8_buffer(),source)
	message.entries[1] = {"id":id,"value":{"data":{}}}
	var invalid: Dictionary = registry.apply_contribution(current,JSON.stringify(message).to_utf8_buffer(),source)
	audit.check("missing target and invalid late row both reject",true,not missing.ok and not invalid.ok)
	audit.check("late errors preserve previous values and provenance",before,digest(current))
	return {"missing":missing,"invalid":invalid,"winner":before}

func estimate_cache(registry: RefCounted) -> Dictionary:
	# In-memory floor only. No deserialization of files. Use exact checked values
	# plus the large layout profile needed to rebuild physical mapping indexes.
	var result := {}
	for key: String in KEYS:
		var resource: Dictionary = registry._candidate.resources[key]
		var rows := {}
		for id: String in resource.records: rows[id] = resource.records[id].value
		var payload := {"rows":rows}
		if resource.domain == "layout.inputs": payload.profile = registry._adapters[resource.domain].adapter._profile
		var start := Time.get_ticks_usec()
		var encoded := var_to_bytes(payload)
		var built := Time.get_ticks_usec()
		var hash := HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(encoded)
		var identity := hash.finish().hex_encode()
		var verified := Time.get_ticks_usec()
		var decoded: Dictionary = bytes_to_var(encoded)
		var end := Time.get_ticks_usec()
		result[key] = {"bytes":encoded.size(),"sha256":identity,"encode":built-start,"hash":verified-built,"decode":end-verified,"equal":decoded == payload}
	return result

func compare(c: RefCounted, audit: RefCounted) -> void:
	var registry: RefCounted = c.providers.definitions
	var direct: Array = registry.timings.contributions.filter(func(item: Dictionary): return item.direct)
	audit.check("only three typed shipped inputs",3,direct.size())
	audit.check("both scenario contributions retained",2,registry.timings.contributions.filter(func(item: Dictionary): return item.file in ["m2_layout.json","ph_geometry_layout.json"] and not item.direct).size())
	audit.observations.cache_probe = estimate_cache(registry)
	var first := snapshot(registry,audit)
	var edits := overrides(registry,audit)
	var original: int = registry._candidate.ticket
	registry.faults.canonical_baseline = true
	var checked: Dictionary = c.providers.prepare_content(c.mods,-1,false,false)
	registry.faults.erase("canonical_baseline")
	audit.check("fresh byte-only candidate validates",true,checked.ok and checked.ticket != original)
	if not checked.ok: return
	audit.check("canonical replay uses only byte readers",true,registry.timings.contributions.all(func(item: Dictionary): return not item.direct))
	var canonical := snapshot(registry,audit)
	for key in KEYS:
		audit.check(key+" exact values, types, order, provenance, SAVE and index",canonical[key],first[key])
	audit.check("identical override diagnostics and precedence",edits,overrides(registry,audit))
	audit.check("comparison does not publish",-1,registry.content_ticket())
	audit.observations.baselines = first
	audit.observations.canonical = registry.timings.duplicate(true)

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

func estimate_cache(registry: RefCounted, audit: RefCounted) -> Dictionary:
	# Compare the fresh encoder input before subsequent shipped patches.
	# The final catalog (compared separately) is not the packet on disk.
	const Cache = preload("res://scripts/data/shipped_cache.gd")
	var result := {}
	for key: String in KEYS:
		var resource: Dictionary = registry._candidate.resources[key]
		var rows := {}
		var original := ""
		if Cache.PINS.has(resource.domain):
			var source: PackedByteArray = registry._adapters[resource.domain].adapter._baseline
			original = source.hex_encode().sha256_text()
			var body: Dictionary = JSON.parse_string(source.get_string_from_utf8())
			for entry: Dictionary in body.entries: rows[entry.id] = entry.value
		else:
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
		if Cache.PINS.has(resource.domain):
			var pin: Dictionary = Cache.PINS[resource.domain]
			result[key].original = original
			result[key].rows = rows.size()
			audit.check(key+" fresh encoder identity",pin.original,original)
			audit.check(key+" packet matches pin",[pin.bytes,pin.hash,true],[encoded.size(),identity,decoded == payload])
	return result

func selected_references(registry: RefCounted, audit: RefCounted) -> void:
	# Stock selector callbacks with a small cross-package dependency graph.
	var layouts := "layout.inputs:packs/a"
	var blocks := "layout.inputs:packs/b"
	var geo := "geography.inputs:packs/c"
	var resources := {
		layouts:{"records":{
			"site":{"value":{"kind":"layout","data":{"location":"packs/c#city","placements":[{"id":"door","block":"packs/b#hall"}]}}},
			"other":{"value":{"kind":"layout","data":{"location":"packs/c#city"}}},
			"unused":{"value":{"kind":"layout","data":{}}}}},
		blocks:{"records":{"hall":{"value":{"kind":"block","data":{"mode":"classic-source","format":"RDB"}}},"unrelated":{"value":{}}}},
		geo:{"records":{"city":{"value":{"kind":"location"}},"distant":{"value":{"kind":"location"}}}},
		"npc.archetypes:catalog":{"records":{"npc":{"identity":{"domain":"npc.archetypes","record":"npc"},"winner":{"provider":"probe.npcs"},"value":{"kind":"slot","layout":"packs/a#site","archetypes":[],"record":"one","placement":"door"}}}},
		"session.scenarios:catalog":{"records":{"scene":{"value":{"layout":"packs/a#site"}}}},
		"world.variants:packs/a":{"records":{"change":{"value":{"kind":"variant","target":{"scope":"location-layout","layout":"packs/a#site","location":"packs/c#city"},"alternate":"packs/a#other"},"winner":{"provider":"example"}}}}
	}
	var npc: Dictionary = registry._adapters["npc.archetypes"]
	var projected: Dictionary = registry.reference_projection(resources,npc.declaration)
	audit.check("nested block resolves across packages",["hall"],projected.get(blocks,{}).get("records",{}).keys())
	if not projected.has(blocks): return
	audit.check("nested placement and slot accepted",[],npc.adapter.validate_references(projected))
	projected[blocks].records.hall.value.data.clear()
	audit.check("mutable selected result isolated","RDB",resources[blocks].records.hall.value.data.format)
	resources[blocks].records.erase("hall")
	var missing: Array = npc.adapter.validate_references(registry.reference_projection(resources,npc.declaration))
	audit.check("removed block still rejects",true,not missing.is_empty())
	if missing.is_empty(): return
	audit.check("slot failure retains origin","probe.npcs",missing[0].provider.provider)
	audit.check("missing block reports identical issue",npc.adapter.validate_references(resources),missing)
	var scenes: Dictionary = registry.reference_projection(resources,registry._adapters["session.scenarios"].declaration)
	audit.check("only selected scenario layout",["site"],scenes.get(layouts,{}).get("records",{}).keys())
	var variants: Dictionary = registry._adapters["world.variants"]
	var selected: Dictionary = registry.reference_projection(resources,variants.declaration)
	audit.check("alternate and target selected",["site","other"],selected.get(layouts,{}).get("records",{}).keys())
	audit.check("only referenced geography",["city"],selected.get(geo,{}).get("records",{}).keys())
	audit.check("variant target references intact",[],variants.adapter.validate_references(selected))
	resources[layouts].records.erase("other")
	missing = variants.adapter.validate_references(registry.reference_projection(resources,variants.declaration))
	audit.check("removed alternate still rejects",true,not missing.is_empty())
	audit.check("alternate diagnostic and provider intact",variants.adapter.validate_references(resources),missing)

func publication_signature(registry: RefCounted) -> String:
	# Hash one resource at a time, preserving full ordered intake without
	# making an extra copy of the complete catalog.
	var signatures := {}
	for key: String in registry._candidate.resources:
		signatures[key] = digest(registry._candidate.resources[key])
	return digest(signatures)

func compare(c: RefCounted, audit: RefCounted) -> void:
	var registry: RefCounted = c.providers.definitions
	var direct: Array = registry.timings.contributions.filter(func(item: Dictionary): return item.direct)
	audit.check("only three typed shipped inputs",3,direct.size())
	audit.check("both scenario contributions retained",2,registry.timings.contributions.filter(func(item: Dictionary): return item.file in ["m2_layout.json","ph_geometry_layout.json"] and not item.direct).size())
	audit.observations.cache_probe = estimate_cache(registry,audit)
	var signature := publication_signature(registry)
	if OS.get_processor_count() >= 4:
		for local in ["faction-quest.inputs","item.construction"]:
			audit.check(local+" overlaps the two independent adapters",2,registry.timings.groups.get(local,{}).get("workers",0))
	var first := snapshot(registry,audit)
	var edits := overrides(registry,audit)
	var original: int = registry._candidate.ticket
	registry.faults.canonical_baseline = true
	var checked: Dictionary = c.providers.prepare_content(c.mods,-1,false,false)
	registry.faults.erase("canonical_baseline")
	audit.check("fresh byte-only candidate validates",true,checked.ok and checked.ticket != original)
	if not checked.ok: return
	audit.check("canonical replay uses only byte readers",true,registry.timings.contributions.all(func(item: Dictionary): return not item.direct))
	audit.check("byte-only pass stays sequential",true,registry.timings.groups.is_empty())
	audit.check("complete ordered publication including attachments",signature,publication_signature(registry))
	var canonical := snapshot(registry,audit)
	for key in KEYS:
		audit.check(key+" exact values, types, order, provenance, SAVE and index",canonical[key],first[key])
	audit.check("identical override diagnostics and precedence",edits,overrides(registry,audit))
	audit.check("comparison does not publish",-1,registry.content_ticket())
	audit.observations.baselines = first
	audit.observations.canonical = registry.timings.duplicate(true)

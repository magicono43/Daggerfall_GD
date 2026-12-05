extends "res://tests/m2_entry_cases.gd"
## Actual complete composition, full-vs-narrow validator parity and ownership.
class BadProjection:
	extends "res://tests/fixture_definition_adapter.gd"
	func declaration() -> Dictionary:
		return super.declaration().merged({"reference_domains":["fixture.records"],"reference_projection":{"fixture.records":"unknown"}},true)
func digest(value: Variant) -> String: return JSON.stringify(value,"",true).sha256_text()
func validate(adapter: RefCounted, resources: Dictionary, registry: RefCounted, ticket: int) -> Dictionary:
	if adapter.has_method("begin_candidate"): adapter.begin_candidate(host.controller.mods,ticket,registry)
	var issues: Array = adapter.validate_references(resources)
	if adapter.has_method("finish_candidate"): adapter.finish_candidate(resources,issues.is_empty())
	var result := {"count":issues.size(),"issues":digest(issues)}
	if issues.is_empty() and adapter.has_method("read_only_index"): result.index = digest(adapter.read_only_index(ticket))
	return result
func fault(resources: Dictionary, domain: String) -> Dictionary:
	var changed := resources.duplicate(true)
	if domain in ["layout.inputs","geography.inputs"]:
		for key: String in changed.keys():
			if key.begins_with("geography.inputs:"): changed.erase(key)
	elif domain == "world.variants":
		changed["world.variants:packs/probe"] = {"domain":domain,"path":"packs/probe","records":{"broken":{"identity":{"domain":domain,"record":"broken"},"winner":{"provider":"probe.mod","file":"broken.json"},"value":{"kind":"variant","target":{"scope":"location-layout","location":"packs/classic#missing","layout":"packs/classic#missing"},"alternate":"packs/classic#missing"}}}}
	elif domain == "rule.holidays":
		var records: Dictionary = changed["rule.holidays:annual"].records
		records[records.keys()[0]].value.regions = ["packs/classic#missing"]
	elif domain == "npc.archetypes":
		for record: Dictionary in changed["npc.archetypes:catalog"].records.values():
			if record.value.kind == "slot": record.value.layout = "packs/classic#missing"; break
	elif domain == "session.scenarios":
		var records: Dictionary = changed["session.scenarios:catalog"].records
		records[records.keys()[0]].value.layout = "packs/classic#missing"
	return changed
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox
	var c: RefCounted = host.controller
	c.settings.effective["startup/show_setup"] = true
	c.select_folder(fixture.classic_source)
	check("complete real composition prepares",true,c.prepared_content.ok)
	if not c.prepared_content.ok: return result()
	var registry: RefCounted = c.providers.definitions
	var base: Dictionary = registry.projection()
	var original := digest(base.resources)
	check("startup keeps compact candidate",false,c.prepared_content.has("resources"))
	check("route keeps compact candidate",false,c.result.has("resources"))
	check("default public projection retains full catalog",true,base.has("resources"))
	var staging: Dictionary = registry.candidate_domains(base.ticket,["text.fonts","mod.preferences"])
	check("staging requests exact domains",true,staging.ok and staging.resources.keys().all(func(key: String): return key.get_slice(":",0) in ["text.fonts","mod.preferences"]))
	check("stale staging ticket rejects",false,registry.candidate_domains(base.ticket+1,["text.fonts"]).ok)
	staging.resources[staging.resources.keys()[0]].records.clear()
	check("staging domain result remains detached",original,digest(registry.projection().resources))
	var opted := 0
	for domain: String in registry._adapters:
		var registration: Dictionary = registry._adapters[domain]
		var declaration: Dictionary = registration.declaration
		if not declaration.has("reference_projection"): continue
		opted += 1
		var legacy: Dictionary = declaration.duplicate(true); legacy.erase("reference_projection")
		var full: Dictionary = validate(registration.adapter,registry.reference_projection(base.resources,legacy),registry,base.ticket)
		var narrow: Dictionary = validate(registration.adapter,registry.reference_projection(base.resources,declaration),registry,base.ticket)
		check(domain+" valid input and derived index parity",full,narrow)
		check(domain+" valid references stay accepted",0,narrow.count)
		var broken := fault(base.resources,domain)
		full = validate(registration.adapter,registry.reference_projection(broken,legacy),registry,base.ticket)
		narrow = validate(registration.adapter,registry.reference_projection(broken,declaration),registry,base.ticket)
		check(domain+" missing-reference diagnostics/provenance parity",full,narrow)
		check(domain+" missing reference still rejects",true,narrow.count > 0)
		validate(registration.adapter,registry.reference_projection(base.resources,declaration),registry,base.ticket)
	check("all six opted-in adapters exercised",6,opted)
	check("validators never mutate authoritative definitions",original,digest(registry.projection().resources))
	var resource := {"sample:catalog":{"domain":"sample","path":"catalog","records":{"a":{"value":{"kind":"sample","data":{"list":[1,2]}},"identity":{"record":"a"},"winner":{"provider":"mod.a"}}}}}
	var untouched := digest(resource)
	var values: Dictionary = registry.reference_projection(resource,{"reference_domains":["sample"],"reference_projection":{"sample":"values"}})
	values["sample:catalog"].records.a.value.data.list.append(3)
	check("value-only input is detached",untouched,digest(resource))
	var kinds: Dictionary = registry.reference_projection(resource,{"reference_domains":["sample"],"reference_projection":{"sample":"kinds"}})
	check("kind-only input has exact intended facts",{"value":{"kind":"sample"}},kinds["sample:catalog"].records.a)
	kinds["sample:catalog"].records.a.value.kind = "changed"
	check("kind-only input is detached",untouched,digest(resource))
	var nested := resource.duplicate(true); nested["sample:catalog"].records.a.value.kind = {"list":[1]}
	var selected: Dictionary = registry.reference_projection(nested,{"reference_domains":["sample"],"reference_projection":{"sample":"kinds"}})
	selected["sample:catalog"].records.a.value.kind.list.append(2)
	check("structured kind facts also remain detached",[1],nested["sample:catalog"].records.a.value.kind.list)
	var legacy_input: Dictionary = registry.reference_projection(resource,{})
	check("legacy adapter keeps complete record metadata",resource,legacy_input)
	legacy_input["sample:catalog"].records.a.winner.provider = "changed"
	check("legacy input remains detached",untouched,digest(resource))
	var fresh := preload("res://scripts/data/definition_registry.gd").new()
	check("unsupported projection declaration rejects",false,fresh.validate_adapter(BadProjection.new()).ok)
	fresh.dispose()
	var diagnosed: Dictionary = preload("res://scripts/mod/content_diagnostics.gd").inspect(c)
	check("on-demand diagnostics remain available",true,diagnosed.ok)
	check("diagnostics preserve full values and provenance",original,digest(diagnosed.resources))
	check("diagnostics leave controller candidate compact",false,c.prepared_content.has("resources"))
	diagnosed.resources.clear()
	check("diagnostic result remains detached",original,digest(registry.projection().resources))
	c.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	check("normal reserved menu publication succeeds",true,c.menu_entered)
	check("controller keeps compact published metadata",false,c.published.has("resources"))
	check("public active definitions preserve all content",original,digest(registry.active().resources))
	var copy: Dictionary = registry.active()
	copy.resources.clear()
	check("public active projection is still fully detached",original,digest(registry.active().resources))
	var inspected: Dictionary = preload("res://scripts/mod/content_diagnostics.gd").inspect(c)
	check("post-entry diagnostics preserve locked boundary",false,inspected.ok)
	return {"ok":checks.all(func(item: Dictionary): return item.expected == item.actual),"fixture":"catalog-projections-v1","count":checks.size(),"checks":checks,"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}

extends "res://tests/m2_entry_cases.gd"
## Actual complete composition, full-vs-narrow validator parity and ownership.
const Faults = preload("res://tests/catalog_projection_faults.gd")
class BadProjection:
	extends "res://tests/fixture_definition_adapter.gd"
	func declaration() -> Dictionary:
		return super.declaration().merged({"reference_domains":["fixture.records"],"reference_projection":{"fixture.records":"unknown"}},true)
func digest(value: Variant) -> String: return JSON.stringify(value,"",true).sha256_text()
func validate(adapter: RefCounted, resources: Dictionary, registry: RefCounted, ticket: int, declaration: Dictionary) -> Dictionary:
	if adapter.has_method("begin_candidate"): adapter.begin_candidate(host.controller.mods,ticket,registry)
	# Only reference validation takes a projection. Index finalization also uses identity.
	var issues: Array = adapter.validate_references(registry.reference_projection(resources,declaration))
	if adapter.has_method("finish_candidate"): adapter.finish_candidate(resources,issues.is_empty())
	var result := {"count":issues.size(),"issues":digest(issues)}
	if issues.is_empty() and adapter.has_method("read_only_index"): result.index = digest(adapter.read_only_index(ticket))
	if declaration.domain == Faults.MUSIC:
		result.diagnostics = issues
		result.index = adapter.point_query(ticket,{}).duplicate(true)
	return result

func check_domain(registry: RefCounted, base: Dictionary, domain: String) -> void:
	var registration: Dictionary = registry._adapters[domain]
	var declaration: Dictionary = registration.declaration
	var legacy: Dictionary = declaration.duplicate(true); legacy.erase("reference_projection")
	var full: Dictionary = validate(registration.adapter,base.resources,registry,base.ticket,legacy)
	var narrow: Dictionary = validate(registration.adapter,base.resources,registry,base.ticket,declaration)
	check(domain+" valid input and derived index parity",full,narrow)
	check(domain+" valid references stay accepted",0,narrow.count)
	var valid := narrow
	var music := domain == Faults.MUSIC
	var before := digest(base.resources[Faults.PLAYLISTS]) if music else ""
	var broken := Faults.fault(base.resources,domain)
	full = validate(registration.adapter,broken,registry,base.ticket,legacy)
	narrow = validate(registration.adapter,broken,registry,base.ticket,declaration)
	check(domain+" missing-reference diagnostics/provenance parity",full,narrow)
	check(domain+" missing reference still rejects",true,narrow.count > 0)
	var recovered := validate(registration.adapter,base.resources,registry,base.ticket,declaration)
	if music:
		var row: Dictionary = broken[Faults.PLAYLISTS].records.dungeon
		check("valid default lookup",true,valid.index.ok and valid.index.playlist == "dungeon" and valid.index.profile == base.resources[Faults.PLAYLISTS].records.dungeon.value)
		check("missing target is well formed","",registration.adapter.validate_record("dungeon",row.value))
		check("unresolved track attributed to field",[{ "source":"dungeon","referring":row.identity,
			"reason":"Track must resolve to a declared MIDI or recorded music target: song.missing",
			"provider":Faults.TRACK_SOURCE,"token":Faults.TRACK_SOURCE.token,"omittable":true}],narrow.diagnostics)
		check("invalid candidate cannot serve playlist",false,narrow.index.ok)
		check("music index recovers on valid input",valid,recovered)
		var authoritative: Dictionary = registry.candidate_domains(base.ticket,[domain])
		check("track fault detached from both inputs",[before,before],[digest(base.resources[Faults.PLAYLISTS]),digest(authoritative.resources[Faults.PLAYLISTS])])

func check_breath(registry: RefCounted, resources: Dictionary) -> void:
	var registration: Dictionary = registry._adapters["actor.breath"]
	var adapter: RefCounted = registration.adapter
	var key := "actor.breath:policy"
	for declaration: Dictionary in [{}, registration.declaration]:
		var started := Time.get_ticks_usec()
		var input: Dictionary = registry.reference_projection(resources, declaration)
		var copied := Time.get_ticks_usec()
		var valid: Array = adapter.validate_references(input)
		if not declaration.is_empty():
			check("breath excludes unrelated resources", [key], input.keys())
		input[key].records.erase("player")
		var missing: Array = adapter.validate_references(input)
		var releasing := Time.get_ticks_usec()
		input = {}
		print("Breath projection full=", declaration.is_empty(), " construction_us=", copied-started, " release_us=", Time.get_ticks_usec()-releasing)
		var label := "Full" if declaration.is_empty() else "Scoped"
		check(label+" breath accepts player", [], valid)
		check(label+" breath reports missing player", [{"source":"actor.breath","reason":"Player breath policy required."}], missing)
		check(label+" breath mutation stays local", true, resources[key].records.has("player"))

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox
	var c: RefCounted = host.controller
	c.settings.effective["startup/show_setup"] = true
	c.select_folder(fixture.classic_source)
	check("complete real composition prepares",true,c.prepared_content.ok)
	if not c.prepared_content.ok: return result()
	var registry: RefCounted = c.providers.definitions
	if fixture.get("stage") == "rest-projection":
		var ticket: int = c.prepared_content.ticket
		var rest: Dictionary = registry.candidate_domains(ticket,["time.rest","npc.archetypes"])
		if rest.ok: check_domain(registry,{"resources":rest.resources,"ticket":ticket},"time.rest")
		return projection_result()
	if fixture.get("stage") == "music-projection":
		var ticket: int = c.prepared_content.ticket
		var music: Dictionary = registry.candidate_domains(ticket,["av.dungeon-music","media.assets"])
		if music.ok: check_domain(registry,{"resources":music.resources,"ticket":ticket},"av.dungeon-music")
		return projection_result()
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
	check_breath(registry, base.resources)
	# Restore the same reference-phase dependency as sorted DATA validation.
	var magic: Dictionary = registry._adapters["magic.definitions"]
	magic.adapter.begin_candidate(c.mods,base.ticket,registry)
	var issues: Array = magic.adapter.validate_references(registry.reference_projection(base.resources,magic.declaration))
	check("current MAGIC spell references available",[],issues)
	if not issues.is_empty(): return result()
	for domain: String in registry._adapters:
		var registration: Dictionary = registry._adapters[domain]
		var declaration: Dictionary = registration.declaration
		if not declaration.has("reference_projection"): continue
		opted += 1
		check_domain(registry,base,domain)
	magic.adapter.finish_candidate(base.resources,true)
	check("all opted-in reference projections exercised",16,opted)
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
	return projection_result()

func projection_result() -> Dictionary:
	return {"ok":checks.all(func(item: Dictionary): return item.expected == item.actual),"fixture":"catalog-projections-v1","count":checks.size(),"checks":checks,"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}

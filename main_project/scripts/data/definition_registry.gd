extends RefCounted
## DATA owns clean candidate definitions and committed read-only projections.
const Baseline = preload("res://scripts/data/shipped_baseline.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
var _adapters: Dictionary = {}
var _candidate: Dictionary = {}
var _active: Dictionary = {}
# Only the locked publication owns these resource digests. No payloads,
# candidate records, mutable ITEM policy or process tickets are retained.
var _item_content := {}
var _serial := 0
var _started := false
var _loose: Dictionary = {}
var _omissions: Dictionary = {}
var _commit_ticket := -1
var _omission_revision := -1
var timings: Dictionary = {} # Diagnostic microseconds; no latency acceptance budget.
var profile_launch := OS.get_cmdline_user_args().has("--profile-launch")
var measure_reference_inputs := false # Opt-in fixture diagnostic, set before prepare.
var faults: Dictionary = {} # Isolated verification seams, not player settings.
var _validation_monitor: Logger
var launch_cache := false # Normal launch only, and never on a rebuild.
var interrupt: Semaphore # Only set while an unpublished launch job owns this registry.

func discard_candidate() -> void:
	if _commit_ticket >= 0 or not _active.is_empty(): return
	for registered: Dictionary in _adapters.values():
		if registered.adapter.has_method("finish_candidate"):
			registered.adapter.finish_candidate({},false)
	_candidate = {}

func interrupted() -> bool:
	if interrupt == null or not interrupt.try_wait(): return false
	# The request owns this semaphore until every helper has joined.
	interrupt.post()
	return true

func registration_open() -> bool:
	return not _started and _active.is_empty()

func validate_adapter(adapter: RefCounted) -> Dictionary:
	if _started or not _active.is_empty():
		return failure("registration_closed", "adapters", "Register content adapters before source preparation.")
	for method: String in ["declaration", "validate_record", "patch_record", "validate_references"]:
		if not adapter.has_method(method):
			return failure("adapter_invalid", "adapters", "Adapter lacks " + method)
	var declaration: Dictionary = adapter.declaration()
	if not Paths.valid_id(declaration.get("id")) or not Paths.valid_id(declaration.get("domain")) or _adapters.has(declaration.domain):
		return failure("adapter_invalid", "adapters", "Adapter ID/domain must be stable and domain ownership unique.")
	if not declaration.get("operations") is Array or not declaration.get("required_resources", []) is Array:
		return failure("adapter_invalid", "adapters", "Declare supported operations and required resources.")
	if declaration.has("reference_domains"):
		if not declaration.reference_domains is Array:
			return failure("adapter_invalid", "adapters", "Reference domains must be an array.")
		for domain in declaration.reference_domains:
			if not Paths.valid_id(domain):
				return failure("adapter_invalid", "adapters", "Reference domains must be stable domain IDs.")
	if declaration.has("reference_projection"):
		if not declaration.reference_projection is Dictionary or not declaration.has("reference_domains"):
			return failure("adapter_invalid","adapters","Reference projection needs declared reference domains.")
		for domain: Variant in declaration.reference_projection:
			var mode: Variant = declaration.reference_projection[domain]
			if domain not in declaration.reference_domains or mode not in ["full","values","kinds","selected_values"]:
				return failure("adapter_invalid","adapters","Unknown projection or undeclared reference domain.")
			if mode == "selected_values" and (domain == declaration.domain or not adapter.has_method("reference_targets")):
				return failure("adapter_invalid","adapters","Selected dependencies require a reference target selector.")
	for operation in declaration.operations:
		if operation not in ["add", "patch", "replace"]:
			return failure("adapter_invalid", "adapters", "Unsupported operation declaration.")
	for path in declaration.get("required_resources", []):
		if not path is String or not Paths.relative_path(path).ok:
			return failure("adapter_invalid", "adapters", "Required resources need normalized relative paths.")
	return {"ok": true, "declaration": declaration}

func register_adapter(adapter: RefCounted, root: String, files: Array) -> Dictionary:
	var checked := validate_adapter(adapter)
	if not checked.ok:
		return checked
	var declaration: Dictionary = checked.declaration
	_adapters[declaration.domain] = {"adapter": adapter, "declaration": declaration.duplicate(true), "root": root, "files": files.duplicate(true)}
	return {"ok": true}

func failure(kind: String, source: String, reason: String, token := "", omittable := false) -> Dictionary:
	return {"ok": false, "kind": kind, "source": source, "reason": reason, "token": token, "omittable": omittable}

func read_file(storage: StartupStorageAdapter, root: String, relative: String) -> Dictionary:
	var normalized := Paths.relative_path(relative)
	if not normalized.ok:
		return failure("invalid_path", root, "Unsupported or escaping contribution path: " + relative)
	var path := root
	var components := relative.replace("\\", "/").split("/")
	components.insert(0, "")
	for component in components:
		if not component.is_empty():
			path = path.path_join(component)
		var state := storage.platform("inspect", path)
		if not state.ok:
			return failure("unreadable", path, state.detail)
		if state.detail == "missing":
			return failure("missing", path, "Declared contribution is missing.")
		if state.detail == "link":
			return failure("invalid_path", path, "Filesystem links are not valid contribution sources.")
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return failure("unreadable", path, "Contribution cannot be read.")
	if file.get_length() > 16777216:
		return failure("invalid", path, "Contribution exceeds the 16 MiB intake limit.")
	var bytes := file.get_buffer(file.get_length())
	var error := file.get_error()
	file.close()
	return {"ok": true, "bytes": bytes} if error == OK else failure("unreadable", path, "Incomplete contribution read.")

func collect_loose(storage: StartupStorageAdapter, root: String, relative := "") -> Dictionary:
	var path := root.path_join(relative)
	var state := storage.platform("inspect", path)
	if state.ok and state.detail == "missing" and relative.is_empty():
		return {"ok": true, "files": []}
	if not state.ok or state.detail != "directory":
		return failure("unreadable", path, "Loose override root/subdirectory is unreadable or a link; descendants were not inspected.")
	var directory := DirAccess.open(path)
	if directory == null or directory.list_dir_begin() != OK:
		return failure("unreadable", path, "Loose override directory cannot be enumerated.")
	var names: Array[String] = []
	var name := directory.get_next()
	while not name.is_empty():
		names.append(name)
		name = directory.get_next()
	directory.list_dir_end()
	names.sort()
	var files: Array = []
	for child in names:
		var child_relative := relative.path_join(child)
		state = storage.platform("inspect", root.path_join(child_relative))
		if not state.ok or state.detail in ["link", "missing"]:
			return failure("invalid_path", root.path_join(child_relative), "Loose override contains a link or inaccessible entry.")
		if state.detail == "directory":
			var nested := collect_loose(storage, root, child_relative)
			if not nested.ok:
				return nested
			files.append_array(nested.files)
		else:
			files.append(child_relative)
	return {"ok": true, "files": files}

func source_entries(storage: StartupStorageAdapter, provider: String, root: String, files: Array, mods: RefCounted = null, plan: Dictionary = {}) -> Array:
	var result: Array = []
	var seen := {}
	for item in files:
		var relative: String = item if item is String else str(item.get("file", "")) if item is Dictionary else ""
		var normalized := Paths.relative_path(relative)
		var source := {"provider": provider, "root": root, "file": relative, "version": str(mods.available()[provider].version) if mods != null else "builtin"}
		if not normalized.ok or relative.get_extension().to_lower() not in ["json", "csv"]:
			result.append({"source": source, "read": failure("invalid_path", root, "Contributions must be package-relative JSON or versioned CSV files.")})
			continue
		if seen.has(normalized.path):
			result.append({"source": source, "read": failure("ambiguous_path", root, "Ambiguous normalized contribution path: " + normalized.path)})
			# Mark the earlier entry invalid too: enumeration cannot select a winner.
			result[seen[normalized.path]].read = failure("ambiguous_path", root, "Ambiguous normalized contribution path: " + normalized.path)
			continue
		seen[normalized.path] = result.size()
		source.file = normalized.path
		if item is Dictionary and item.has("integration"):
			var key: String = str(item.integration)
			var declared := false
			var active := false
			for integration: Dictionary in plan.get("integrations", []):
				if integration.key == key and integration.dependent == provider:
					declared = true
					active = integration.active
			if not declared:
				result.append({"source": source, "read": failure("invalid", root, "Contribution integration must name this package's declared relationship.")})
				continue
			if not active:
				result.append({"source": source, "inactive": true})
				continue
		if mods != null and relative.get_extension().to_lower()=="json" and "data.faction-quest-inputs-v1" in mods.available()[provider].capabilities:
			source.quest_dependencies = mods.available()[provider].dependencies.map(func(d): return d.id)
			source.quest_order = plan.get("order",[]).find(provider)
		var read: Dictionary = mods.read_package_file(provider, relative) if mods != null else read_file(storage, root, relative)
		result.append({"source": source, "read": read})
	result.sort_custom(func(a: Dictionary, b: Dictionary): return str(a.source.file) < str(b.source.file))
	return result

func preparation_gate() -> Dictionary:
	# Read-only owner gate: callers must reject before staging adjacent owners.
	if _commit_ticket >= 0:
		return failure("busy", "definitions", "Menu commit owns the candidate.")
	if not _active.is_empty():
		return failure("locked", "definitions", "Published definitions are locked until restart.")
	return {"ok":true}

func prepare(mods: RefCounted, include_resources := true) -> Dictionary:
	if _validation_monitor != null: return failure("busy","definitions","Validation is already in progress.")
	_validation_monitor = preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(_validation_monitor)
	var cache: RefCounted
	if launch_cache and _serial == 0 and not faults.has("canonical_baseline") and preparation_gate().ok:
		cache = preload("res://scripts/data/shipped_cache.gd").new(mods.adapter)
	var result := _prepare(mods,include_resources,cache)
	# Also drain on cancellation and early rejection before releasing storage.
	if cache != null: cache.finish_write()
	var raised: bool = _validation_monitor.error_count() != 0
	OS.remove_logger(_validation_monitor); _validation_monitor = null
	if not result.has("ok") or (raised and result.get("ok",false)):
		_candidate.clear()
		return failure("validator_failure","definitions","Validation raised an error; content was not published.")
	return result

# Only the ordinary launch worker may split these independent, shipped tasks.
# Never run an unknown adapter on a helper by matching its domain name alone.
const LAUNCH_OWNERS := {
	"geography.inputs":"geography_inputs.gd",
	"layout.inputs":"m2_layout_inputs.gd",
	"faction-quest.inputs":"faction_quest_inputs.gd",
	"item.construction":"item_construction.gd",
}

func _parallel_launch() -> bool:
	if interrupt == null or OS.get_processor_count() < 4 or faults.has("canonical_baseline"): return false
	for domain: String in LAUNCH_OWNERS:
		if not _adapters.has(domain): return false
		var script: Script = _adapters[domain].adapter.get_script()
		if script == null or script.resource_path != "res://scripts/data/"+LAUNCH_OWNERS[domain]: return false
	return true

# Two background owners and one local owner. Each returns a private result.
# No early exit before both joins, even after cancellation or adapter failure.
func _launch_group(local: String, task: Callable, input: Variant) -> Dictionary:
	var started := Time.get_ticks_usec()
	var results := {}
	var workers := {}
	for domain in ["geography.inputs","layout.inputs"]:
		var thread := Thread.new()
		if thread.start(task.bind(input,domain)) == OK:
			workers[domain] = thread
		else:
			results[domain] = task.call(input,domain)
	# A disposable interaction check can request cancellation after dispatch.
	if local == "faction-quest.inputs" and faults.get("helpers_started") is Semaphore:
		faults.helpers_started.post()
	results[local] = task.call(input,local)
	for domain: String in workers:
		results[domain] = workers[domain].wait_to_finish()
	if profile_launch:
		timings.groups[local] = {"workers":workers.size(),"elapsed_usec":Time.get_ticks_usec()-started}
	for domain: String in results:
		if not results[domain] is Dictionary or not results[domain].has("ok"):
			return failure("validator_failure",domain,"Incomplete launch preparation.")
		if not results[domain].ok: return results[domain]
	return {"ok":true,"results":results}

func _bundles(registered: Dictionary, cache: RefCounted) -> Array:
	var direct: bool = registered.adapter.has_method("_generate_baseline") and not faults.has("canonical_baseline")
	var bundles: Array = registered.adapter._generate_baseline(true,cache) if direct else registered.adapter.bundled_contributions()
	var entries := []
	for bundled: Dictionary in bundles:
		var source := {"provider":"@shipped/"+str(registered.declaration.id),"root":bundled.get("root","res://content/text"),"file":bundled.file,"version":bundled.get("version","text-catalog-v1")}
		var read: Dictionary = bundled.get("read",{"ok":true,"bytes":bundled.get("bytes",PackedByteArray())})
		entries.append({"source":source,"read":read,"baseline":bundled.get("baseline") if direct else null})
	return entries

func _entry_token(entry: Dictionary) -> String:
	var baseline: Baseline = entry.get("baseline")
	var digest: String = baseline.original_digest if baseline != null else ""
	if digest.is_empty():
		digest = entry.read.bytes.hex_encode().sha256_text() if entry.read.ok else JSON.stringify(entry.read).sha256_text()
	entry.digest = digest
	return (JSON.stringify(entry.source) + digest).sha256_text()

func _stage_shipped(cache: RefCounted, domain: String) -> Dictionary:
	if interrupted(): return failure("canceled","definitions","Preparation canceled.")
	var started := Time.get_ticks_usec()
	var entries := _bundles(_adapters[domain],cache)
	var built := Time.get_ticks_usec()
	# Only the first generated add is independent. Attachments, previous bytes
	# and all authored inputs still enter the ordinary ordered transaction.
	if entries.is_empty(): return failure("missing",domain,"Shipped baseline unavailable.")
	var entry: Dictionary = entries[0]
	var baseline: Baseline = entry.baseline
	if baseline != null and entry.read.ok:
		entry.source.token = _entry_token(entry)
		entry.body = baseline.consume()
		entry.row_costs = {}
		entry.staged = _apply_envelope({},entry.body,entry.source,true,entry.row_costs)
		entry.stage_usec = Time.get_ticks_usec()-built
	return {"ok":true,"entries":entries,"bundle_usec":built-started}

# Keep the iterator in its own frame. A live iterator would retain the
# projection past input = {} and move destruction outside the release timer.
static func _count_input(input: Dictionary, declaration: Dictionary, supplied: Dictionary) -> void:
	supplied.declared_domains = declaration.reference_domains.size() if declaration.has("reference_domains") else null
	supplied.resources = input.size()
	supplied.records = 0
	for key: String in input:
		supplied.records += input[key].records.size()

func _references(resources: Dictionary, domain: String) -> Dictionary:
	if interrupted(): return failure("canceled","definitions","Preparation canceled.")
	var registered: Dictionary = _adapters[domain]
	var supplied: Variant = {"requested_targets":0} if measure_reference_inputs else null
	var started := Time.get_ticks_usec()
	var input := reference_projection(resources,registered.declaration,supplied)
	var copied := Time.get_ticks_usec()
	var validation_start := copied
	if supplied != null:
		_count_input(input,registered.declaration,supplied)
		validation_start = Time.get_ticks_usec()
	var error_count: int = _validation_monitor.error_count()
	var references: Variant = registered.adapter.validate_references(input)
	var validated := Time.get_ticks_usec()
	input = {}
	var costs := {"copy_usec":copied-started,"validate_usec":validated-validation_start,"release_usec":Time.get_ticks_usec()-validated}
	if supplied != null:
		costs.supplied = supplied
		costs.count_usec = validation_start-copied
	return {"ok":true,"timings":costs,"issues":references if _validation_monitor.error_count() == error_count else null}

func _prepare(mods: RefCounted, include_resources: bool, cache: RefCounted) -> Dictionary:
	var started := Time.get_ticks_usec()
	var gate := preparation_gate()
	if not gate.ok: return gate
	timings = {"validators":{},"prepare_serial":_serial+1}
	if profile_launch: timings.merge({"begin":{},"bundled":{},"sources":{},"contributions":[],"groups":{}})
	_started = true
	_serial += 1
	_candidate.clear()
	for registered: Dictionary in _adapters.values():
		var adapter_started := Time.get_ticks_usec()
		if registered.adapter.has_method("begin_candidate"):
			registered.adapter.begin_candidate(mods, _serial, self)
		if profile_launch: timings.begin[registered.declaration.domain] = Time.get_ticks_usec()-adapter_started
	var plan: Dictionary = mods.validate_dependencies()
	if not plan.ok:
		return failure("dependencies", "packages", "A validated MOD plan is required.")
	if _omission_revision != mods.revision:
		_omissions.clear()
		_omission_revision = mods.revision
	if _adapters.is_empty():
		return failure("adapters_unavailable", "packages", "Required domain definition adapters are unavailable in this build.")
	if cache != null:
		timings.cache = cache.metrics
		if profile_launch: timings.cache_generator = cache.generator_digest
	var overlap := _parallel_launch()
	var shipped := {}
	if overlap:
		var batch := _launch_group("faction-quest.inputs",_stage_shipped,cache)
		if not batch.ok: return batch
		shipped = batch.results
	var entries: Array = []
	var domains := _adapters.keys()
	domains.sort()
	for domain: String in domains:
		if interrupted(): return failure("canceled","definitions","Preparation canceled.")
		var registered: Dictionary = _adapters[domain]
		var domain_started := Time.get_ticks_usec()
		if shipped.has(domain):
			entries.append_array(shipped[domain].entries)
			if profile_launch: timings.bundled[domain] = shipped[domain].bundle_usec
			shipped.erase(domain)
		else:
			if registered.adapter.has_method("bundled_contributions"):
				entries.append_array(_bundles(registered,cache))
			if profile_launch: timings.bundled[domain] = Time.get_ticks_usec()-domain_started
		domain_started = Time.get_ticks_usec()
		entries.append_array(source_entries(mods.adapter, "@shipped/" + str(registered.declaration.id), registered.root, registered.files))
		if profile_launch: timings.sources[domain] = Time.get_ticks_usec()-domain_started
	var capabilities: Array = []
	for domain: String in domains:
		capabilities.append_array(_adapters[domain].declaration.get("capabilities", []))
	var eligible: Dictionary = mods.available()
	for id: String in plan.order:
		var package: Dictionary = eligible[id]
		for capability: String in package.capabilities:
			if not capabilities.has(capability):
				return failure("capability_unavailable", package.path, "Required package capability is unavailable (executable activation is not implemented): " + capability)
		var files: Variant = package.manifest.get("content", [])
		if not files is Array:
			return failure("invalid", package.path, "Manifest content must be an array of contribution files.")
		entries.append_array(source_entries(mods.adapter, id, package.path, files, mods, plan))
	if _loose.is_empty():
		var loose_root: String = mods.root.path_join("Overrides")
		var catalog := collect_loose(mods.adapter, loose_root)
		if not catalog.ok:
			catalog.reason += " Repair loose overrides and restart; live adoption is unsupported."
		var declarations: Array = []
		var media := {}
		if catalog.ok:
			for file: String in catalog.files:
				var normalized := Paths.relative_path(file)
				if _adapters.has("media.assets") and normalized.ok and normalized.path.begins_with("media/") and normalized.path.get_extension() in ["png","wav","ogg","glb","mid","sf2","webm","mp4"]:
					if media.has(normalized.path):
						catalog = failure("ambiguous_path",loose_root,"Ambiguous normalized loose media path; repair and restart: " + normalized.path)
						break
					media[normalized.path] = read_file(mods.adapter,loose_root,file)
				else:
					declarations.append(file)
		_loose = {"ok": catalog.ok, "entries": source_entries(mods.adapter, "@loose", loose_root, declarations) if catalog.ok else [], "media":media, "failure": catalog}
	if not _loose.ok:
		return _loose.failure.duplicate(true)
	entries.append_array(_loose.entries.duplicate(true))
	var resources := {}
	var issues: Array = []
	var omitted: Array = []
	var inactive: Array = []
	for entry: Dictionary in entries:
		if interrupted(): return failure("canceled","definitions","Preparation canceled.")
		var contribution_started := Time.get_ticks_usec()
		if entry.get("inactive", false):
			inactive.append(entry.source.duplicate(true))
			continue
		var read: Dictionary = entry.read
		var baseline: Baseline = entry.get("baseline")
		var cached := baseline != null and not baseline.original_digest.is_empty()
		var token: String = entry.source.token if entry.has("staged") else _entry_token(entry)
		var omittable: bool = not str(entry.source.provider).begins_with("@shipped/") and read.get("kind", "") not in ["ambiguous_path", "invalid_path"]
		if _omissions.has(token):
			omitted.append(entry.source.duplicate(true))
			continue
		entry.source.token = token
		var applied: Dictionary = read
		if read.ok:
			if baseline != null:
				var key: String = baseline.domain+":"+baseline.path
				if entry.has("staged") and not resources.has(key):
					applied = entry.staged
					if applied.ok:
						# Transfer only this resource, in sorted order. No helper sees
						# the live map or the results of another contribution.
						resources[key] = applied.resources[key]
						applied.resources = resources
				else:
					# A prior file might already target this key. Preserve collision
					# checks and existing identities in that case.
					var body: Dictionary = entry.body if entry.has("staged") else baseline.consume()
					applied = _apply_envelope(resources,body,entry.source,true)
				entry.erase("body")
				entry.erase("staged")
				if applied.ok and cache != null and not cached: cache.store(baseline,applied.resources,entry.digest)
			else:
				applied = _apply_owned_contribution(resources,read.bytes,entry.source)
		if applied.get("kind") == "canceled": return applied
		if not applied.ok:
			var issue := failure(applied.get("kind", "invalid"), JSON.stringify(entry.source), applied.reason, token, omittable)
			if applied.has_all(["quest","source","column","field","code","expected","phase"]):
				issue.source = applied.source
				for field in ["quest","column","field","code","expected","phase"]: issue[field] = applied[field]
			if applied.has("schema"): issue.input_failure = applied.duplicate(true)
			for context: String in ["record","referring","line","target","provider"]:
				if applied.has(context): issue[context] = applied[context]
			issues.append(issue)
		else:
			resources = applied.resources
		if profile_launch: timings.contributions.append({"direct":baseline != null,"cached":cached,"row_costs":entry.get("row_costs",{}),"provider":entry.source.provider,"file":entry.source.file,"bytes":read.bytes.size() if read.ok else 0,"usec":Time.get_ticks_usec()-contribution_started+int(entry.get("stage_usec",0))})
	timings.intake_usec = Time.get_ticks_usec()-started
	entries.clear()
	var checked := {}
	if overlap:
		# Intake is closed. These owners need only their detached projections,
		# classic ITEM reads and their own indexes. No peer index dependency.
		var batch := _launch_group("item.construction",_references,resources)
		if not batch.ok: return batch
		checked = batch.results
	for domain: String in domains:
		if interrupted(): return failure("canceled","definitions","Preparation canceled.")
		var registered: Dictionary = _adapters[domain]
		for required: String in registered.declaration.get("required_resources", []):
			var normalized := Paths.relative_path(required)
			if not normalized.ok or not resources.has(domain + ":" + str(normalized.get("path", ""))):
				issues.append(failure("missing", domain + ":" + required, "Required logical resource is missing; omission cannot bypass it."))
		var validation: Dictionary = checked[domain] if checked.has(domain) else _references(resources,domain)
		checked.erase(domain)
		if not validation.ok: return validation
		timings.validators[domain] = validation.timings
		var references: Variant = validation.issues
		if not references is Array:
			issues.append(failure("validator_failure",domain,"Reference validation raised an error or returned an invalid result."))
			continue
		for reference: Dictionary in references:
			var issue := failure("references", str(reference.get("source", domain)), str(reference.reason), str(reference.get("token", "")), bool(reference.get("omittable", false)))
			for context: String in ["target","provider","referring","line","record","cycle","candidates","code","expected","phase","quest","column","end_line","end_column","field","argument","command","command_provider","compatibility","target_provider"]:
				if reference.has(context): issue[context] = reference[context].duplicate(true) if reference[context] is Dictionary else reference[context]
			issues.append(issue)
	# Fixed QUEST references can span classic placed records. Resolve only
	# after the layout index and every winner have passed their own checks.
	if issues.is_empty() and _adapters.has("faction-quest.inputs"):
		var quests: RefCounted = _adapters["faction-quest.inputs"].adapter
		if quests.has_method("validate_places"):
			var read := preload("res://scripts/data/quest_site_inputs.gd").Candidate.new()
			read.ticket = _serial
			var magic: RefCounted = _adapters.get("magic.definitions",{}).get("adapter")
			if magic!=null and magic.has_method("validate_candidate_spell"): read.spell = magic.validate_candidate_spell
			read.geography = _adapters.has("geography.inputs")
			if read.geography:
				var geo: RefCounted = _adapters["geography.inputs"].adapter
				if geo.has_method("candidate_settlements"): read.settlements = geo.candidate_settlements(_serial)
			for path in resources:
				if not path.begins_with("world.arrivals:"): continue
				for record in resources[path].records.values():
					var route: Dictionary = record.value
					for key: String in route.get("placed",{}).get("slots",{}):
						read.slots[key] = route.placed.slots[key].duplicate(true)
						read.slot_sources[key] = {}
						for field in ["affiliation","faction","successors"]:
							read.slot_sources[key][field] = record.fields.get("placed.slots."+key+"."+field,record.fields.get("placed",record.winner))
					if not route.has("dungeon"): continue
					read.routes["host/"+route.exterior] = true
					read.routes[route.site+"/"+route.doorway] = route.dungeon
					if route.get("classic_locations",false) and route.has("dungeon_rules"): read.routes.automatic = true
			read.read = _site_record.bind(resources)
			var started_sites := Time.get_ticks_usec()
			var errors: int = _validation_monitor.error_count()
			var sites: Variant = quests.validate_places(read,_adapters.get("layout.inputs",{}).get("adapter"))
			if sites is Array and quests.has_method("validate_biographies"):
				sites.append_array(quests.validate_biographies(resources.get("actor.inputs:catalog",{}).get("records",{})))
			read.read = Callable()
			if sites is Array and errors==_validation_monitor.error_count():
				for reference: Dictionary in sites:
					var issue := failure("references",reference.source,reference.reason)
					issue.merge(reference,true)
					issues.append(issue)
			else: issues.append(failure("validator_failure","faction-quest.inputs","Site validation unavailable."))
			timings.validators["faction-quest.inputs"].sites_usec = Time.get_ticks_usec()-started_sites
	_candidate = {"ok": issues.is_empty(), "ticket": _serial, "revision": mods.revision, "profile": mods.selected,
		"input": JSON.stringify(mods.planning_input()), "plan": plan.duplicate(true), "packages": {}, "resources": resources,
		"issues": issues, "omitted": omitted, "inactive": inactive, "source": "packages", "stage": "candidate", "ready": false,
		"reason": "Definition validation failed; fix/remove or explicitly omit a listed contribution." if not issues.is_empty() else "Definitions validated; actual menu entry is still required."}
	for id: String in plan.order:
		_candidate.packages[id] = eligible[id].duplicate(true)
	for registered: Dictionary in _adapters.values():
		if registered.adapter.has_method("finish_candidate"):
			registered.adapter.finish_candidate(resources, issues.is_empty())
	timings.prepare_usec = Time.get_ticks_usec()-started
	var projected := projection(include_resources)
	timings.projection_usec = Time.get_ticks_usec()-started-int(timings.prepare_usec)
	return projected

func _site_record(domain: String, path: String, id: String, resources: Dictionary) -> Dictionary:
	if domain not in ["geography.inputs","layout.inputs","item.construction","npc.archetypes","magic.definitions"] and not (domain=="item.collections" and path=="policies"): return {"ok":false}
	var row: Dictionary = resources.get(domain+":"+path,{}).get("records",{}).get(id,{})
	return {"ok":true,"record":row.duplicate(true)} if not row.is_empty() else {"ok":false}

func reference_projection(resources: Dictionary, declaration: Dictionary, supplied: Variant = null) -> Dictionary:
	# Detached mutable inputs. Legacy declarations retain the full record contract.
	if not declaration.has("reference_domains"): return resources.duplicate(true)
	var result := {}
	var selected := {}
	for key: String in resources:
		var domain := key.get_slice(":",0)
		if domain not in declaration.reference_domains: continue
		var mode: String = declaration.get("reference_projection",{}).get(domain,"full")
		if mode == "selected_values":
			selected[domain] = true
			continue
		if mode == "full": result[key] = resources[key].duplicate(true); continue
		var resource: Dictionary = resources[key]
		var projected := {"domain":resource.domain,"path":resource.path,"records":{}}
		for id: String in resource.records:
			var value: Dictionary = resource.records[id].value
			if mode == "values": projected.records[id] = {"value":value.duplicate(true)}
			else:
				var kind: Variant = value.get("kind")
				projected.records[id] = {"value":{"kind":kind.duplicate(true) if kind is Dictionary or kind is Array else kind}}
		result[key] = projected
	# Select from detached winning records only. A second, bounded step lets
	# slots resolve their layout's placed blocks without a full layout copy.
	for domain: String in selected:
		var adapter: RefCounted = _adapters[declaration.domain].adapter
		_project_targets(resources,result,domain,adapter.reference_targets(domain,result),supplied)
		if adapter.has_method("nested_reference_targets"):
			_project_targets(resources,result,domain,adapter.nested_reference_targets(domain,result),supplied)
	return result

func _project_targets(resources: Dictionary, result: Dictionary, domain: String, targets: Array, supplied: Variant) -> void:
	if supplied != null: supplied.requested_targets += targets.size()
	for target: String in targets:
		var parts := target.split("#")
		if parts.size() != 2: continue
		var key := domain+":"+parts[0]
		var id := parts[1]
		if not resources.has(key): continue
		if not resources[key].records.has(id):
			# A missing selected row can be caused by whole-resource replacement.
			# Expose just that provenance, even after a later unrelated add.
			if resources[key].has("replacement_source"):
				if not result.has(key): result[key] = {"domain":domain,"path":parts[0],"records":{}}
				result[key].replacement_source = resources[key].replacement_source.duplicate(true)
			continue
		if not result.has(key):
			result[key] = {"domain":domain,"path":parts[0],"records":{}}
		if not result[key].records.has(id):
			result[key].records[id] = {"value":resources[key].records[id].value.duplicate(true)}

func apply_contribution(base: Dictionary, bytes: PackedByteArray, source: Dictionary) -> Dictionary:
	# Public authoring/fixture callers receive an independent candidate. During
	# prepare the owner already owns all resources, and copies only the resource
	# being changed; untouched resources are never mutated or exposed directly.
	if _validation_monitor != null: return failure("busy","definitions","Validation is already in progress.")
	_validation_monitor = preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(_validation_monitor)
	var result := _apply_owned_contribution(base.duplicate(true),bytes,source)
	var raised: bool = _validation_monitor.error_count() != 0
	OS.remove_logger(_validation_monitor); _validation_monitor = null
	if not result.has("ok") or (raised and result.get("ok",false)): return failure("validator_failure",str(source.get("provider","definitions")),"Validation raised an error; contribution was not applied.")
	return result

func _apply_owned_contribution(base: Dictionary, bytes: PackedByteArray, source: Dictionary) -> Dictionary:
	if str(source.get("file", "")).get_extension().to_lower() == "csv":
		for registered: Dictionary in _adapters.values():
			if registered.declaration.get("formats", []).has("text-csv-v1") and registered.adapter.has_method("apply_csv"):
				if registered.adapter.has_method("_apply_owned_csv"):
					return registered.adapter._apply_owned_csv(base, bytes, source.duplicate(true))
				return registered.adapter.apply_csv(base, bytes, source.duplicate(true))
		return failure("reader_unavailable", JSON.stringify(source), "No registered text-csv-v1 reader.")
	var text := bytes.get_string_from_utf8()
	var json := JSON.new()
	if text.to_utf8_buffer() != bytes or (not text.is_empty() and text.unicode_at(0) == 0xfeff) or json.parse(text) != OK or not json.data is Dictionary:
		return failure("invalid", JSON.stringify(source), "Contribution must be a UTF-8 JSON object without BOM.")
	return _apply_envelope(base,json.data,source,false)

func _apply_envelope(base: Dictionary, contribution: Dictionary, source: Dictionary, generated: bool, costs: Dictionary = {}) -> Dictionary:
	var domain: String = str(contribution.get("domain", ""))
	var path := Paths.relative_path(str(contribution.get("path", "")))
	if not _adapters.has(domain) or not path.ok or not contribution.get("entries") is Array:
		return failure("invalid", JSON.stringify(source), "Contribution needs a registered domain, normalized path and entries array.")
	var registered: Dictionary = _adapters[domain]
	if registered.adapter.has_method("validate_resource_path"):
		var reason: String = registered.adapter.validate_resource_path(path.path)
		if not reason.is_empty():
			return failure("invalid", JSON.stringify(source), reason)
	if not registered.declaration.get("json_envelopes", true):
		return failure("invalid", JSON.stringify(source), "This domain requires its versioned reader; JSON envelopes are unsupported.")
	var operation: String = str(contribution.get("operation", ""))
	if not registered.declaration.operations.has(operation):
		return failure("invalid", JSON.stringify(source), "Operation is not supported by this adapter: " + operation)
	var logical_path: String = path.path
	if registered.adapter.has_method("resource_path"):
		logical_path = registered.adapter.resource_path(logical_path,source.duplicate(true))
	var key := domain + ":" + logical_path
	var working := base.duplicate(false)
	var previous: Dictionary = working.get(key, {"domain": domain, "path": logical_path, "records": {}, "contributors": [], "winner": {}})
	# Entries replace whole record objects. Keep unchanged objects private and
	# share them until commit. Only these two containers are modified in place.
	var target: Dictionary = previous.duplicate()
	target.contributors = previous.contributors.duplicate()
	target.records = {} if operation == "replace" else previous.records.duplicate()
	if operation == "replace":
		if registered.adapter.has_method("validate_replace"):
			var replacement: Dictionary = registered.adapter.validate_replace(previous.duplicate(true),contribution.entries.duplicate(true))
			if not replacement.get("ok",false): return replacement
	# The generator transfers detached values. Its three trusted validators
	# borrow read-only arguments synchronously and never retain them. One private
	# source is sufficient for all its fields. Public projections still deep-copy.
	var measure := profile_launch and generated
	var provenance := source.duplicate(true)
	var validation_usec := 0
	var source_usec := 0
	var identity_usec := 0
	var seen := {}
	for entry in contribution.entries:
		if seen.size() % 256 == 0 and interrupted(): return failure("canceled",key,"Preparation canceled.")
		entry = entry.duplicate(true) if not generated and entry is Dictionary else entry
		if entry is Dictionary and entry.get("id") is String and entry.get("value") is Dictionary and registered.adapter.has_method("record_id"):
			entry.id = registered.adapter.record_id(entry.id,entry.value,logical_path)
		if not entry is Dictionary or not entry.get("id") is String or not Paths.valid_id(entry.id) or not entry.get("value") is Dictionary:
			return failure("invalid", key, "Entries require stable IDs/object values; add/replace IDs must be unique; deletion is unsupported.")
		if operation != "patch" and seen.has(entry.id):
			return _entry_problem(domain,key,entry.id,source,"Entries require stable IDs/object values; add/replace IDs must be unique; deletion is unsupported.","duplicate",entry.value.get("kind"))
		seen[entry.id] = true
		var exists: bool = target.records.has(entry.id) if operation == "patch" else previous.records.has(entry.id)
		var prior: Dictionary = target.records.get(entry.id, {}) if operation == "patch" else previous.records.get(entry.id, {})
		if (operation == "add" and target.records.has(entry.id)) or (operation == "patch" and not exists):
			return _entry_problem(domain,key,entry.id,source,"Add collision or missing patch target: " + entry.id,"duplicate" if exists else "missing",entry.value.get("kind"))
		var value: Dictionary = entry.value if generated else entry.value.duplicate(true)
		var field_paths: Variant = entry.value
		var clear_prefix := ""
		var clear_groups := {}
		if operation == "patch":
			var patched: Dictionary = registered.adapter.patch_record(prior.value.duplicate(true), value)
			if not patched.get("ok", false):
				return _entry_problem(domain,key,entry.id,source,str(patched.get("reason", "Adapter rejected patch.")),"malformed",prior.value.get("kind"))
			value = patched.value.duplicate(true)
			# A keyed patch may report the resolved leaf paths instead of the
			# input directive. A later whole-field patch retires those winners.
			field_paths = patched.get("field_paths",entry.value)
			clear_prefix = patched.get("clear_field_prefix","")
			clear_groups = patched.get("clear_field_groups",{})
		var error_count: int = _validation_monitor.error_count()
		var row_started := Time.get_ticks_usec() if measure else 0
		var reason: Variant = registered.adapter.validate_record(entry.id, value)
		if _validation_monitor.error_count() != error_count or not reason is String:
			return failure("validator_failure",key,"Record validation raised an error or returned an invalid result.").merged({"record":entry.id,"provider":source.duplicate(true)})
		if not reason.is_empty():
			if domain == "faction-quest.inputs" and value.get("kind") in ["quest","list"]:
				return _entry_problem(domain,key,entry.id,source,reason,"empty" if reason.begins_with("empty:") else "malformed",value.kind)
			return failure("invalid", key, reason).merged({"record":entry.id,"referring":key+"#"+entry.id,"provider":source.duplicate(true),"line":value.get("data",{}).get("line",0) if value.get("data") is Dictionary else 0})
		var validated := Time.get_ticks_usec() if measure else 0
		var identity: Dictionary = prior.identity.duplicate(true) if exists else {"domain": domain, "package": source.provider, "local": str(path.path) + "#" + entry.id, "record": entry.id}
		var fields: Dictionary = prior.fields.duplicate(true) if operation == "patch" else {}
		if not clear_groups.is_empty():
			for field: String in fields.keys():
				if clear_groups.has(field.get_base_dir()+"/"): fields.erase(field)
		if not clear_prefix.is_empty():
			for field: String in fields.keys():
				if field.begins_with(clear_prefix): fields.erase(field)
		for field: String in field_paths:
			fields[field] = provenance if generated else source.duplicate(true)
		var identified := Time.get_ticks_usec() if measure else 0
		if registered.adapter.has_method("validate_source_record"):
			var prepared: Dictionary
			if generated:
				prepared = registered.adapter.validate_source_record(entry.id,value,fields,logical_path,provenance,identity)
			else:
				prepared = registered.adapter.validate_source_record(entry.id,value.duplicate(true),fields.duplicate(true),logical_path,source.duplicate(true),identity.duplicate(true))
			if not prepared.ok:
				return prepared
		var verified := Time.get_ticks_usec() if measure else 0
		var contributors: Array = prior.contributors.duplicate(true) if exists else []
		contributors.append(provenance if generated else source.duplicate(true))
		target.records[entry.id] = {"identity": identity, "value": value, "fields": fields, "contributors": contributors, "winner": provenance if generated else source.duplicate(true)}
		if measure:
			validation_usec += validated-row_started
			source_usec += verified-identified
			identity_usec += identified-validated + Time.get_ticks_usec()-verified
	if measure: costs.merge({"records":seen.size(),"schema_usec":validation_usec,"source_usec":source_usec,"metadata_usec":identity_usec})
	target.contributors.append(source.duplicate(true))
	# Only replacement can remove a required row. Later adds and patches
	# change the winner but cannot be responsible for that absence.
	if operation == "replace": target.replacement_source = target.contributors.back()
	target.winner = source.duplicate(true)
	working[key] = target
	return {"ok": true, "resources": working}

func _entry_problem(domain: String, key: String, id: String, source: Dictionary, reason: String, code: String, kind: Variant) -> Dictionary:
	var result := failure("invalid",key,reason)
	if domain == "faction-quest.inputs" and kind in ["quest","list",null]:
		var logical := key.get_slice(":",1)+"#"+id
		result.source = logical
		result.merge({"record":id,"quest":logical,"field":"declaration","target":id,"expected":reason,"line":0,"column":0,
			"code":code,"phase":"validation","provider":{"provider":source.provider,"file":source.file,"version":source.get("version","builtin")}})
	return result

func omit(token: String, ticket: int, mods: RefCounted) -> Dictionary:
	if _commit_ticket >= 0 or not _active.is_empty() or _candidate.get("ticket", -1) != ticket or _candidate.get("revision", -1) != mods.revision or _candidate.get("input", "") != JSON.stringify(mods.planning_input()):
		return failure("stale", "definitions", "Omission request is stale or definitions are locked.")
	for issue: Dictionary in _candidate.get("issues", []):
		if issue.token == token and issue.omittable:
			_omissions[token] = true
			_candidate.clear()
			return {"ok": true}
	return failure("rejected", "definitions", "This failure cannot be omitted; repair its required source or references.")

func candidate_current(ticket: int, mods: RefCounted) -> bool:
	return _active.is_empty() and _candidate.get("ok",false) and _candidate.get("ticket",-1) == ticket and _candidate.revision == mods.revision and _candidate.profile == mods.selected and _candidate.input == JSON.stringify(mods.planning_input())

func preparation_sources() -> Array:
	# Only explicit filesystem declarations; never expose adapters or definitions.
	var sources: Array = []
	for registered: Dictionary in _adapters.values():
		sources.append({"root":registered.root,"files":registered.files.duplicate(true)})
	return sources

func check_commit(ticket: int, mods: RefCounted) -> Dictionary:
	if not candidate_current(ticket,mods):
		return failure("stale", "definitions", "Candidate is invalid, obsolete or already committed. Rebuild before entry.")
	if faults.has("publish"):
		return failure("publication_failed", "definitions", "Controlled definition publication rejection.")
	return {"ok": true}

func reserve_commit(ticket: int, mods: RefCounted) -> Dictionary:
	var checked := check_commit(ticket, mods)
	if not checked.ok:
		return checked
	_commit_ticket = ticket
	return {"ok": true}

func release_commit() -> void:
	_commit_ticket = -1

func commit(ticket: int, include_resources := true) -> Dictionary:
	# CORE already checked readiness, reserved MOD mutations, opened the menu and
	# committed profile/history. No callbacks or fallible I/O remain in this step.
	if _commit_ticket != ticket or _candidate.get("ticket", -1) != ticket or not _active.is_empty():
		return failure("stale", "definitions", "A current reserved menu commit is required.")
	# Transfer private ownership; all public projections remain detached.
	_item_content.clear()
	_active = _candidate
	_active.stage = "published"
	_active.ready = true
	_candidate = {}
	_commit_ticket = -1
	return active(include_resources)

func _projection(catalog: Dictionary, include_resources: bool) -> Dictionary:
	if include_resources: return catalog.duplicate(true)
	var result := {}
	for key: String in catalog:
		if key == "resources": continue
		var value: Variant = catalog[key]
		result[key] = value.duplicate(true) if value is Dictionary or value is Array else value
	return result

func projection(include_resources := true) -> Dictionary:
	return _projection(_candidate,include_resources)

## Pre-menu recovery may show a literal label from this failed candidate.
## Never expose its records, font resources, controls or executable markup.
func recovery_literal(ticket: int, key: String, locale: String, fallback: String) -> String:
	if _candidate.get("ok",true) or ticket != _candidate.get("ticket",-1): return fallback
	var record: Dictionary = _candidate.resources.get("text.catalogs:recovery",{}).get("records",{}).get(key,{})
	if record.is_empty(): return fallback
	var catalog := preload("res://scripts/data/text_catalog.gd")
	var result := catalog.resolve_entry({"ok":true,"record":record},"recovery",key,locale,fallback,[])
	if not result.ok or result.tokens.any(func(token: Dictionary): return token.kind not in ["text","record_end"]): return fallback
	return result.text

func candidate_domains(ticket: int, domains: Array) -> Dictionary:
	if not _candidate.get("ok",false) or _candidate.get("ticket",-1) != ticket:
		return failure("stale","definitions","Current valid candidate required for staging.")
	var resources := {}
	for key: String in _candidate.resources:
		if key.get_slice(":",0) in domains: resources[key] = _candidate.resources[key].duplicate(true)
	return {"ok":true,"resources":resources}

func catalog_counts() -> Dictionary:
	var resources: Dictionary = (_active if not _active.is_empty() else _candidate).get("resources",{})
	var records := 0
	for resource: Dictionary in resources.values(): records += resource.records.size()
	return {"resources":resources.size(),"records":records}

func read_loose_media(file: String) -> Dictionary:
	var normalized := Paths.relative_path(file)
	if not normalized.ok: return failure("invalid_path",file,"Unsupported loose media path.")
	return _loose.get("media",{}).get(normalized.path,failure("missing",file,"Loose media was absent at initial intake; restart required.")).duplicate(true)

func active(include_resources := true) -> Dictionary:
	return _projection(_active,include_resources)

func content_ticket() -> int:
	# Constant-cost freshness check; never copy the complete published catalog.
	return int(_active.get("ticket",-1))

## Durable compatibility, computed only at snapshot/preflight boundaries. Tickets
## remain process-local freshness guards and must not identify saved content.
func item_persistence_compatibility() -> Dictionary:
	if _active.is_empty(): return {"ok":false,"kind":"before_readiness"}
	var published: bool = _active.get("stage") == "published" and content_ticket() >= 0
	if published and not _item_content.is_empty():
		return _item_content.duplicate(true)
	# ITEM adds rules and tender to its copy. Build lazily so starting a
	# game without a snapshot does not pay for compatibility.
	var projection := {"ok":true,"schema":"item-content-v1","resources":_item_content_signatures()}
	if published:
		_item_content = projection.duplicate(true)
	return projection

func _item_content_signatures() -> Dictionary:
	var signatures := {}
	for key: String in _active.resources:
		if key.get_slice(":",0) not in ["item.construction","item.collections","item.capacity-tender","item.loot","item-spell.inputs","actor.baseline","readables.works"]: continue
		var resource: Dictionary = _active.resources[key]
		var records := {}
		for id: String in resource.records:
			var record: Dictionary = resource.records[id]
			if key == "item.capacity-tender:profiles" and record.value.get("kind") in ["coin-display","currency-view"]: continue
			# Map policy affects item use. Translations and reading positions
			# are resolved independently on reopen against the stable work.
			if key == "readables.works:catalog" and record.value.get("kind") != "map": continue
			var fields := {}
			for field: String in record.fields: fields[field] = _durable_item_source(record.fields[field])
			var contributors: Array = []
			for source: Dictionary in record.contributors: contributors.append(_durable_item_source(source))
			records[id] = {"identity":record.identity,"value":record.value,"winner":_durable_item_source(record.winner),"fields":fields,"contributors":contributors}
		signatures[key] = JSON.stringify(records,"",true,true).sha256_text()
	return signatures

static func persistence_record(record: Dictionary) -> Dictionary:
	# Shared durable compatibility projection for one already resolved record.
	# Preserve provider/file/version, values and field precedence. Absolute package
	# roots and per-publication omission tokens are diagnostic freshness only.
	var fields := {}
	for field: String in record.fields: fields[field] = _durable_item_source(record.fields[field])
	var contributors: Array = []
	for source: Dictionary in record.contributors: contributors.append(_durable_item_source(source))
	return {"identity":record.identity.duplicate(true),"value":record.value.duplicate(true),"winner":_durable_item_source(record.winner),"fields":fields,"contributors":contributors}

static func _durable_item_source(source: Dictionary) -> Dictionary:
	# Absolute staging roots and omission tokens identify this publication attempt,
	# not a package's durable provider identity or the resolved definition bytes.
	return {"provider":source.get("provider",""),"file":source.get("file",""),"version":source.get("version","")}

func domain_index(domain: String) -> Dictionary:
	# Optional detached domain projection. A prepared index is never readable via
	# this boundary before the exact candidate's actual CORE publication.
	if _active.is_empty(): return failure("before_readiness",domain,"Actual menu publication required.")
	if not _adapters.has(domain) or not _adapters[domain].adapter.has_method("read_only_index"): return failure("source_unavailable",domain,"Domain index provider unavailable.")
	return _adapters[domain].adapter.read_only_index(int(_active.ticket)).duplicate(true)

## Owner optimizations may rely on a known pure point reader only for its
## exact published adapter. No registry or adapter state escapes this check.
func uses_point_adapter(domain: String, script: Script) -> bool:
	return not _active.is_empty() and _adapters.has(domain) and _adapters[domain].adapter.get_script() == script

func point_query(domain: String, context: Dictionary) -> Dictionary:
	# Bound published adapter index, never a whole-catalog detached copy.
	if _active.is_empty(): return failure("before_readiness",domain,"Actual menu publication required.")
	if not _adapters.has(domain) or not _adapters[domain].adapter.has_method("point_query"): return failure("source_unavailable",domain,"Point-query provider unavailable.")
	return _adapters[domain].adapter.point_query(int(_active.ticket),context.duplicate(true)).duplicate(true)

func dispose() -> void:
	_candidate.clear()
	_item_content.clear()
	_active.clear()
	_loose.clear()
	_omissions.clear()
	_adapters.clear()
	_commit_ticket = -1

func message_translation(path: String, id: String, locale: String, variant: Variant) -> Dictionary:
	const Catalog = preload("res://scripts/data/text_catalog.gd")
	var normalized := Paths.relative_path(path)
	if _active.is_empty() or not normalized.ok: return {}
	var resource: Dictionary = _active.resources.get(Catalog.DOMAIN+":"+normalized.path,{})
	return Catalog.narrow(resource.get("records",{}).get(id,{}).get("value",{}),locale,variant)

func query(domain: String, path: String, id: String) -> Dictionary:
	if _active.is_empty():
		return failure("before_readiness", domain, "Definitions have not entered the actual menu commit.")
	var normalized := Paths.relative_path(path)
	var resource: Dictionary = _active.resources.get(domain + ":" + str(normalized.get("path", "")), {})
	if not normalized.ok or not resource.get("records", {}).has(id):
		return failure("missing", domain + ":" + path, "Definition record is absent: " + id)
	return {"ok": true, "record": resource.records[id].duplicate(true)}

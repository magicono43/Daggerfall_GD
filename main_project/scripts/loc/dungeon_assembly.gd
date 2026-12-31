extends Node
signal geometry_committed(ticket: Dictionary)
## LOC owns staged/committed geometry. CORE alone owns entry eligibility.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Geometry = preload("res://scripts/loc/dungeon_geometry.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const BODY_LIMIT_SETTING = "physics/jolt_physics_3d/limits/max_bodies"
var _boot_body_limit := int(ProjectSettings.get_setting(BODY_LIMIT_SETTING,0))
var layouts: RefCounted
var registry: RefCounted
var core: RefCounted
var geography: RefCounted
var variants: RefCounted
var presentation: RefCounted
var _environment: RefCounted
var _prepared_environment: RefCounted
var _markers: RefCounted
var _prepared_markers: RefCounted
var _serial := 0
var _enemy_slot_catalog := {} # One content/layout declaration index for native preflight.
var _stage := {}
var _committed := {}
var _receipts := {}
var _live: Node3D
var _prepared := {}
var _prepared_viewport: SubViewport
var _prepared_root: Node3D
var measurements := {}
var _acoustic_doors := {} # Scope/ticket-qualified explicit LOC classification.
var mechanism_persistence: RefCounted
var _map_runtime := {} # Private immutable resources + weak current-node poses.
var _prepared_map_runtime := {}
## Held only for the synchronous, CORE-gated placement/visit commit. The
## detached source has no active Jolt bodies or processing while suspended.
var _suspended := {}

## Implementation capability, not a gameplay setting. Existing subclasses may
## override individual query methods; keep their dispatch unless they explicitly
## implement this pure combined-read contract themselves. DATA mods are unaffected.
func prepared_actor_queries() -> bool:
	return get_script().resource_path in ["res://scripts/loc/dungeon_assembly.gd","res://scripts/loc/location_assembly.gd"]

func mechanism_owner(ticket: Dictionary = {}) -> Node:
	var root: Node3D = _prepared_root if not ticket.is_empty() and _prepared.get("ticket") == ticket else _live
	return root.get_node_or_null("Mechanisms") if is_instance_valid(root) else null
func mechanism_native_owner() -> RefCounted:
	if mechanism_persistence == null: mechanism_persistence = preload("res://scripts/loc/mechanism_persistence.gd").new(self)
	return mechanism_persistence

## Bounded authored geometry seam, not an IMP-042 open/close mutation provider.
func register_acoustic_door(ticket: Dictionary, body: StaticBody3D) -> bool:
	if placement_space(ticket) == null or not is_instance_valid(body) or not is_instance_valid(_live) or not _live.is_ancestor_of(body): return false
	_acoustic_doors[body.get_rid()] = {"ticket":ticket.duplicate(true),"body":weakref(body)}
	return true

func sensory_path(ticket: Dictionary, start: Vector3, end: Vector3, excluded: Array[RID], acoustic: bool, opportunity := true) -> Dictionary:
	var space := placement_space(ticket)
	if space == null or not Frame.bounded(start) or not Frame.bounded(end): return {"ok":false,"kind":"geometry_unavailable"}
	return _sensory_path(space,ticket,start,end,excluded,acoustic,opportunity)

## Within this call hearing only removes ordinary doors from the same ray.
## Neither the space nor the first hit is returned to the observer.
func sensory_paths(ticket: Dictionary, start: Vector3, end: Vector3, excluded: Array[RID], visual_needed: bool, hearing_in_range: bool, sight_in_cone: bool) -> Dictionary:
	var space := placement_space(ticket)
	if space == null or not Frame.bounded(start) or not Frame.bounded(end): return {"ok":false,"kind":"geometry_unavailable"}
	var hit := _sensory_ray(space,start,end,excluded,false) if visual_needed else {}
	var visual := _ray_result(hit.is_empty(),false) if visual_needed else _skipped_path(false)
	var acoustic := {"ok":true,"clear":false}
	if hearing_in_range and not (sight_in_cone and visual.clear):
		if visual.clear:
			acoustic = _ray_result(true,true)
		elif visual_needed and _blocks_hearing(hit,ticket):
			acoustic = _ray_result(false,true)
		else:
			# A skipped ray proves nothing. A door may hide a second blocker.
			if _stock_hearing():
				acoustic = _hearing_path(space,ticket,start,end,excluded,hit.get("rid",RID()))
			else:
				acoustic = _sensory_path(space,ticket,start,end,excluded,true)
	return {"ok":true,"visual":visual,"acoustic":acoustic}

func _blocks_hearing(hit: Dictionary, ticket: Dictionary) -> bool:
	var rid: RID = hit.get("rid",RID())
	if not rid.is_valid(): return false
	return not _acoustic_doors.has(rid) or not _current_acoustic_door(rid,ticket)

func _current_acoustic_door(rid: RID, ticket: Dictionary) -> bool:
	if sensory_counts != null: sensory_counts.door_checks = sensory_counts.get("door_checks",0)+1
	var entry: Dictionary = _acoustic_doors[rid]
	var body: StaticBody3D = entry.body.get_ref()
	if not is_instance_valid(body) or body.get_rid() != rid:
		_acoustic_doors.erase(rid)
		return false
	return entry.ticket == ticket

func _ray_result(clear: bool, acoustic: bool) -> Dictionary:
	return {"ok":true,"clear":clear,"source":"LOC-ready-physics-ray","acoustic":acoustic}

func _skipped_path(acoustic: bool) -> Dictionary:
	return {"ok":true,"clear":false,"source":"LOC-ready-no-sensory-opportunity","acoustic":acoustic}

func _sensory_path(space: PhysicsDirectSpaceState3D, ticket: Dictionary, start: Vector3, end: Vector3, excluded: Array[RID], acoustic: bool, opportunity := true) -> Dictionary:
	# Sensing can prove a channel irrelevant from its current published ranges.
	# Still validate geometry/endpoints; skipped work supplies no positive clue.
	if not opportunity: return _skipped_path(acoustic)
	if acoustic: return _hearing_path(space,ticket,start,end,excluded)
	return _ray_result(_sensory_ray(space,start,end,excluded,false).is_empty(),false)

func _stock_hearing() -> bool:
	return get_script().resource_path in ["res://scripts/loc/dungeon_assembly.gd","res://scripts/loc/location_assembly.gd"]

func _hearing_path(space: PhysicsDirectSpaceState3D, ticket: Dictionary, start: Vector3, end: Vector3, excluded: Array[RID], visual_door := RID()) -> Dictionary:
	var started := Time.get_ticks_usec() if sensory_counts != null else 0
	var clear := _hearing_clear(space,ticket,start,end,excluded,visual_door)
	if started: sensory_counts.hearing_us = sensory_counts.get("hearing_us",0)+Time.get_ticks_usec()-started
	return _ray_result(clear,true)

func _hearing_clear(space: PhysicsDirectSpaceState3D, ticket: Dictionary, start: Vector3, end: Vector3, excluded: Array[RID], visual_door: RID) -> bool:
	# Only stock LOC owns both the cast and the hit classification. A visual
	# door has just passed _blocks_hearing on this exact ray. Excluding that
	# one body is sufficient unless another door intervenes. Without a visual
	# hit, a clear path or an ordinary solid also settles the query directly.
	if _stock_hearing():
		var first := excluded
		if visual_door.is_valid():
			first = excluded.duplicate()
			first.append(visual_door)
		var hit := _sensory_ray(space,start,end,first,true)
		if hit.is_empty(): return true
		if _blocks_hearing(hit,ticket): return false
	# Inconclusive, another registered door, or custom ray provider. Bound
	# the retry to one original full exclusion pass, even in stacked doors.
	var skip := excluded.duplicate()
	for rid: RID in _acoustic_doors.keys():
		if _current_acoustic_door(rid,ticket): skip.append(rid)
	return _sensory_ray(space,start,end,skip,true).is_empty()

# Optional development counter, reset by the short encounter observer.
var sensory_counts: Variant = null
func _sensory_ray(space: PhysicsDirectSpaceState3D, start: Vector3, end: Vector3, excluded: Array[RID], _acoustic: bool) -> Dictionary:
	if sensory_counts != null:
		var channel := "hearing" if _acoustic else "sight"
		sensory_counts[channel] = sensory_counts.get(channel,0)+1
	var query := PhysicsRayQueryParameters3D.create(start,end,0xffffffff,excluded)
	var hit := space.intersect_ray(query)
	return hit

## AV-only obstruction projection. Never used by NPC hearing. Static imported
## geometry is supported; door/action candidates require their real state owner.
func audio_path(ticket: Dictionary, start: Vector3, end: Vector3, excluded: Array[RID]) -> Dictionary:
	var space := placement_space(ticket)
	if space == null or not Frame.bounded(start) or not Frame.bounded(end): return {"supported":false,"kind":"geometry-unavailable"}
	var direction := end-start
	var endpoint := end-direction.normalized()*minf(0.03,direction.length()*0.1)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start,endpoint,0xffffffff,excluded))
	if hit.is_empty(): return {"supported":true,"blocked":false,"provider":"LOC-static-audio-ray"}
	var view := _view(ticket)
	var root: Node3D = _prepared_root if _prepared.get("ticket") == ticket else _live
	var key := _hit_record(hit.collider,int(hit.shape))
	if hit.collider.has_meta("exterior_area") and self == core.world._assembly():
		var area: Dictionary = core.world.residency.contact(ticket,hit)
		if not area.is_empty():
			return {"supported":true,"blocked":true,"provider":"LOC-static-audio-ray","record":area.record}
	if root == null or not root.is_ancestor_of(hit.collider) or not view.get("bindings",{}).has(key): return {"supported":false,"kind":"foreign-obstruction"}
	var binding: Dictionary = view.bindings[key]
	var mechanisms := mechanism_owner(ticket)
	if mechanisms != null:
		var dynamic: Dictionary = mechanisms.classification(hit)
		if not dynamic.is_empty(): return {"supported":true,"blocked":true,"provider":"LOC-current-mechanism-audio-ray","record":dynamic.record}
	if binding.record.get("door_metadata",{}).get("candidate",false) or binding.get("attack_handling") != "static-impact": return {"supported":false,"kind":"door-or-action-owner-unavailable"}
	return {"supported":true,"blocked":true,"provider":"LOC-static-audio-ray","record":binding.identity.duplicate(true)}

## Source-specific assembly hooks share the same lifetime and publication owner.
func _request_extra(_request: Dictionary) -> int:
	return 0

func _has_arrivals(input: Dictionary, _request: Dictionary) -> bool:
	return input.data.has("arrivals")

func _select_placements(input: Dictionary, _request: Dictionary) -> Dictionary:
	var selected: Array = input.data.placements.filter(func(p: Dictionary): return p.context == "dungeon")
	if selected.is_empty(): return _result("missing","No dungeon placements; never substitute a destination.")
	if not input.data.has("assembly"): return _result("unsupported","Required assembly connection declarations unavailable for this layout.")
	return {"ok":true,"placements":selected,"assembly":input.data.assembly.duplicate(true)}

func _stage_block(block: Dictionary, _p: Dictionary) -> Dictionary:
	return {"ok":true} if block.definition.format == "RDB" else _result("unsupported","Dungeon requires RDB geometry.")

func _placement_pose(p: Dictionary) -> Transform3D:
	return Frame.placement(p)

func _records(block: Dictionary, _p: Dictionary) -> Array:
	return block.definition.records

func _record_pose(record: Dictionary, _block: Dictionary, _p: Dictionary, _resource: Dictionary = {}) -> Transform3D:
	return Frame.pose(record.transform)

func _geometry_record(record: Dictionary) -> bool:
	return record.type == "model"

func _binding_identity(p: Dictionary, record: Dictionary) -> Dictionary:
	return {"layout":_stage.input.identity.duplicate(true),"placement":p.id,"record":record.id}

func _after_record(_binding: Dictionary, _resource: Dictionary, _p: Dictionary) -> Dictionary:
	return {"ok":true}

func _after_block(_block: Dictionary, _p: Dictionary, _placed: Node3D) -> Dictionary:
	return {"ok":true}

func _candidate_extension(candidate: Dictionary) -> void:
	var declarations: Dictionary = _stage.input.data.get("location_assembly",{})
	candidate.actor_environment = declarations.get("actor_environment",{}).duplicate(true)
	if _stage.input.data.has("classic_dungeon"): candidate.classic_grid = true
	if _stage.input.data.has("classic_dungeon") and candidate.actor_environment.is_empty():
		# The loaded signed RDB footprint bounds actor placement independently
		# of the RMB exterior. Dry actors cannot occupy declared water.
		var minimum := Vector3.INF
		var maximum := -Vector3.INF
		var width := Frame.CLASSIC_METRES*Frame.GRID_SIDE
		for p: Dictionary in _stage.placements:
			var origin := Frame.placement(p).origin
			minimum = minimum.min(origin+Vector3(0,-128,-width))
			maximum = maximum.max(origin+Vector3(width,128,0))
		var wet := []
		for volume: Dictionary in _stage.input.data.context.water:
			wet.append(preload("res://scripts/loc/dungeon_environment.gd").box(volume.bounds))
		candidate.actor_environment = {"water":"dry","volumes":wet,"bounds":{"minimum":[minimum.x,minimum.y,minimum.z],
			"maximum":[maximum.x,maximum.y,maximum.z]},"provenance":{"source":"Registered RDB grid and water extents"}}
	candidate.placement_policy = preload("res://scripts/data/placement_policy.gd").resolved(declarations.get("placement_policy",preload("res://scripts/data/placement_policy.gd").baseline()))

func _current(request: Dictionary) -> bool:
	return _content_current(request) and core != null and core.layout_request_current(request.get("session",""),request.get("core_ticket",{}))

func _content_current(request: Dictionary) -> bool:
	return registry != null and registry.content_ticket() == request.get("content_ticket",-2) and layouts != null and layouts.classic != null and layouts.classic.ready()

func _purge_obsolete_preparation() -> void:
	if not _stage.is_empty() and not _content_current(_stage.ticket.request): _discard("stale")
	if not _prepared.is_empty() and (not _content_current(_prepared.ticket.request) or not core.layout_operation_owns(_prepared.ticket.request.core_ticket)): _drop_prepared()

func _result(kind: String, reason := "") -> Dictionary:
	return {"ok":kind == "assembled","kind":kind,"reason":reason,"assembly_ready":false,"geometry_ready":false,"collision_ready":false,"destination_ready":false,"owner_state_ready":false,"placement_committed":false,"save_compatible":false}

func _layout_input(request: Dictionary) -> Dictionary:
	return layouts.location_inputs(registry,request.layout)

func begin(request: Dictionary) -> Dictionary:
	if not _suspended.is_empty(): return _result("busy","Destination commitment is in progress.")
	_purge_obsolete_preparation()
	if not _stage.is_empty(): return _result("busy")
	if request.size() != 7+int(request.has("presentation"))+int(request.has("variants"))+int(request.has("arrival"))+_request_extra(request) or not request.get("id") is String or request.id.is_empty() or not request.get("requester") is String or request.requester.is_empty() or not request.get("layout") is String or not request.get("preparation") is String or request.preparation.is_empty() or not request.get("session") is String or not request.get("core_ticket") is Dictionary or not request.get("content_ticket") is int: return _result("invalid","Complete original requester/session/content/preparation identity required.")
	if request.has("arrival"):
		var arrival: Variant = request.arrival
		if not arrival is Dictionary or arrival.size() != 3 or not preload("res://scripts/mod/package_library.gd").valid_id(arrival.get("route")) or arrival.get("kind") not in ["general","doorway","opening"] or not arrival.get("doorway") is String or (arrival.kind == "doorway" and not preload("res://scripts/mod/package_library.gd").valid_id(arrival.doorway)) or (arrival.kind != "doorway" and not arrival.doorway.is_empty()): return _result("invalid_route_intent","Explicit original route/kind/doorway intent required.")
	if not _current(request): return _result("stale")
	if _boot_body_limit < 1: return _result("physics_unavailable","The qualified Jolt body-capacity setting is unavailable.")
	var key := Hash.digest([request.requester,request.id])
	if _receipts.has(key):
		if _receipts[key].request != request: return _result("invalid","Request identity reused with different input.")
		if _committed.get("ticket") == _receipts[key].result.ticket: return projection(_committed.ticket)
		if _prepared.get("ticket") == _receipts[key].result.ticket: return projection(_prepared.ticket)
		return {"ok":true,"kind":"retained","assembly_ready":false,"geometry_ready":false,"destination_ready":false,"reason":"Completed request was superseded; retained outcome is not current geometry."}
	if not _prepared.is_empty(): return _result("busy","A checked CORE preparation awaits activation or cancellation.")
	var started := Time.get_ticks_usec()
	var input: Dictionary = _layout_input(request)
	if not input.ok: return input
	var variant: Dictionary = _variant_input(request,input)
	if not variant.ok: return variant
	if variant.has("layout_inputs"): input = variant.layout_inputs
	if request.has("arrival") and not _has_arrivals(input,request): return _result("missing_route","Selected layout has no arrival declarations.")
	var selection := _select_placements(input,request)
	if not selection.ok: return selection
	var placements: Array = selection.placements
	var palette := {}
	var environment: RefCounted
	if input.data.has("context"):
		if geography == null: return _result("provider_unavailable","Destination climate provider unavailable.")
		var location_parts: PackedStringArray = input.data.location.split("#")
		var site: Dictionary = geography.lookup(registry,location_parts[0],location_parts[1])
		if not site.ok: return site
		var position: Array = site.record.value.data.position
		var climate: Dictionary = geography.sample(registry,position[0],position[1])
		if not climate.ok: return climate
		var configuration: Variant = request.get("presentation",{"variation":false,"version":"dungeon-presentation-v1"})
		if not configuration is Dictionary: return _result("invalid_configuration","Explicit presentation configuration required.")
		palette = preload("res://scripts/loc/dungeon_palette.gd").resolve(input.data.context,site.record.identity,climate.climate,configuration)
		if not palette.ok: return palette
		environment = preload("res://scripts/loc/dungeon_environment.gd").new()
		var prepared: Dictionary = environment.prepare(input.data.context)
		if not prepared.ok: return prepared
		if input.data.context.has("classic_environment"):
			var expected: Dictionary = input.data.context.classic_environment
			if expected.size() != placements.size() or not placements.all(func(p: Dictionary): return expected.has(p.id)): return _result("incompatible_environment","Classic environmental annotations must match the complete effective placement scope.")
	elif request.has("presentation"):
		return _result("unsupported_context","Selected layout has no qualified palette/environment declarations.")
	_serial += 1
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.size = Vector2i(16,16)
	add_child(viewport)
	var root := Node3D.new()
	root.name = "DungeonAssembly"
	viewport.add_child(root)
	var ticket := {"serial":_serial,"request":request.duplicate(true)}
	_stage = {"ticket":ticket,"input":input,"placements":placements,"next":0,"viewport":viewport,"root":root,"cache":{},"blocks":{},"bindings":{},"occurrences":[],"doors":{},"suppressed":{},"triangles":0,"started":started,"resource_decodes":0,"assembly":selection.assembly,"finishing":false}
	var ground: Dictionary = registry.query("move.ground","policy","player")
	_stage.connector_index = preload("res://scripts/data/steep_connector_policy.gd").index(ground.record.value.connectors) if ground.get("ok",false) else {}
	_stage.connector_version = Hash.digest(_stage.connector_index)
	var solidity: Dictionary = registry.query("loc.solidity","policy","decorations")
	if not solidity.get("ok",false): return _discard("required_policy","Published geometry solidity policy unavailable.")
	_stage.solidity = solidity.record.value
	_stage.solidity_version = Hash.digest(solidity.record)
	_stage.support = preload("res://scripts/loc/dungeon_support.gd").new()
	_stage.block_versions = {}
	_stage.resource_versions = {}
	_stage.pending_action_bindings = []
	_stage.pending_unknown_action_bindings = []
	_stage.pending_action_axis_bindings = []
	_stage.geometry_instances = 0
	_stage.geometry_cache = {}
	_stage.body_nodes = {}
	_stage.map_runtime = {"sources":{},"cells":{},"required_shapes":[]}
	_stage.reused_models = 0
	_stage.previous_models = {}
	# Only the actual paired dungeon can seed or consume this single set.
	# Keep custom assemblers, source adapters and all RMB reads on their
	# ordinary path. The live and prepared runtimes already follow rollback.
	if not request.has("area") and input.data.has("arrivals") and _supports_model_reuse():
		_stage.map_runtime.models = {"layout":request.layout,"content":request.content_ticket,"buffers":{}}
		var prior: Dictionary = _map_runtime.get("models",{})
		if request.preparation == "world-arrival-v1" and _committed.get("activation_session") == request.session and prior.get("layout") == request.layout and prior.get("content") == request.content_ticket:
			_stage.previous_models = prior.buffers
	_stage.body_limit = mini(_boot_body_limit,int(ProjectSettings.get_setting(BODY_LIMIT_SETTING,0)))
	_stage.palette = palette
	_stage.environment = environment
	_stage.materials = preload("res://scripts/loc/dungeon_materials.gd").new()
	_stage.materials.automatic = input.data.has("classic_dungeon")
	_stage.materials.classic = layouts.classic
	_stage.materials.media = layouts.media
	_stage.materials.ticket = registry.content_ticket()
	_stage.material_bindings = {}
	_stage.variant = variant
	_stage.markers = null
	return {"ok":true,"kind":"staging","ticket":ticket.duplicate(true),"destination_ready":false}

func _variant_input(request: Dictionary, baseline: Dictionary) -> Dictionary:
	if variants == null: return _result("provider_unavailable","Variant DATA provider unavailable.") if request.has("variants") else {"ok":true}
	var choices: Dictionary = variants.assembly_choices(registry,baseline)
	if not choices.ok: return choices
	if not choices.needed and not request.has("variants"): return {"ok":true}
	var selections: Variant = request.get("variants",{"layout_selection":choices.root,"selections":[],"required":[],"compatibility":[]})
	if not selections is Dictionary or selections.size() != 4 or not selections.get("layout_selection") is Dictionary or not selections.get("selections") is Array or not selections.get("required") is Array or not selections.get("compatibility") is Array: return _result("invalid","Complete explicit variant selection intent required.")
	var query: Dictionary = selections.duplicate(true)
	query.schema = "variant-query-v1"
	query.owner = request.requester
	query.content_context = choices.context
	query.layout = baseline.identity
	var proposal: Dictionary = variants.assembly_inputs(registry,query)
	if not proposal.ok: return proposal
	var effective: Dictionary = proposal.layout_inputs
	var old_placements := {}
	var new_placements := {}
	for p: Dictionary in baseline.data.placements: old_placements[p.id] = p
	for p: Dictionary in effective.data.placements: new_placements[p.id] = p
	if Hash.digest(old_placements) != Hash.digest(new_placements) or Hash.digest(baseline.data.get("assembly")) != Hash.digest(effective.data.get("assembly")) or Hash.digest(baseline.data.get("arrivals")) != Hash.digest(effective.data.get("arrivals")) or Hash.digest(baseline.data.get("location_assembly")) != Hash.digest(effective.data.get("location_assembly")): return _variant_pending(proposal,"Changed structural layout/arrival meaning needs its real geometry/owner compatibility gates; LOC-010 grants no migration.")
	for receipt: Dictionary in proposal.compatibility:
		if receipt.scope.scope != "location-layout" or not receipt.changed_payloads.is_empty(): return _variant_pending(proposal,"Changed block/record meaning requires the named IMP-055 and gameplay owner integrations.")
	return proposal

func _variant_pending(proposal: Dictionary, reason: String) -> Dictionary:
	var result := _result("provider_pending",reason)
	result.compatibility_receipts = proposal.compatibility.duplicate(true)
	result.variant_proposals = proposal.proposals.duplicate(true)
	return result

func _valid(ticket: Dictionary) -> bool:
	return not _stage.is_empty() and ticket == _stage.ticket and _current(ticket.request)

func cancel(ticket: Dictionary) -> Dictionary:
	if not _prepared.is_empty() and ticket == _prepared.ticket:
		_drop_prepared()
		return _result("cancelled")
	if _stage.is_empty() or ticket != _stage.ticket: return _result("stale")
	return _discard("cancelled")

func _discard(kind: String, reason := "", referring: Variant = null, provider_failure: Dictionary = {}) -> Dictionary:
	var result := _result(kind,reason)
	result.referring = referring
	if not _stage.is_empty():
		result.ticket = _stage.ticket.duplicate(true)
		result.staged_blocks = _stage.next
		result.physics_bodies = _stage.get("body_nodes",{}).size()
		result.physics_body_limit = _stage.get("body_limit",0)
		result.provider_failure = provider_failure.duplicate(true)
		Geometry.release(_stage.viewport)
		_stage.clear()
	return result

static func record_key(placement: String, record: String) -> String:
	return placement+"/"+record

static func environment_radius(context: Dictionary, placement: String, origin: Vector3) -> float:
	var radius := Frame.MAX_SUPPORT_DEPTH*sqrt(3.0)
	for volume: Dictionary in context.water+context.areas:
		if volume.source.get("placement") != placement: continue
		for x in 2:
			for y in 2:
				for z in 2: radius = maxf(radius,origin.distance_to(Vector3(volume.bounds[x][0],volume.bounds[y][1],volume.bounds[z][2])))
	return radius

static func environment_pose_matches(actual: Transform3D, expected: Transform3D, radius: float) -> bool:
	if actual.origin.distance_to(expected.origin) > Frame.POSITION_TOLERANCE: return false
	var tolerance := Frame.POSITION_TOLERANCE/(4.0*radius)
	return actual.basis.x.distance_to(expected.basis.x) <= tolerance and actual.basis.y.distance_to(expected.basis.y) <= tolerance and actual.basis.z.distance_to(expected.basis.z) <= tolerance

func _supports_model_reuse() -> bool:
	return (get_script().resource_path == "res://scripts/loc/location_assembly.gd"
		and layouts.get_script() in [preload("res://scripts/data/layout_inputs.gd"),preload("res://scripts/data/m2_layout_inputs.gd")]
		and layouts.classic != null and layouts.classic.get_script() == preload("res://scripts/data/classic_access.gd"))

static func _model_key(record: Dictionary) -> String:
	return Hash.digest(record.get("resource",{"model_id":record.get("model_id"),"door_model_index":record.get("door_model_index")}))

func _prepare_model(key: String, request: Dictionary) -> Dictionary:
	var compiled := {}
	var resource: Dictionary = _stage.cache.get(key,{})
	var previous: Dictionary = _stage.previous_models.get(key,{})
	var ready: Dictionary = _stage.get("street_models",{}).get(request.get("model_id"),{})
	if not ready.is_empty() and ready.has("compiled"):
		resource = ready.resource
		compiled = ready.compiled
		_stage.resource_decodes += 1
	elif resource.is_empty() and not previous.is_empty() and _supports_model_reuse() and layouts.classic_model_matches(request,previous.provenance):
		compiled = previous
		_stage.reused_models += 1
	elif resource.is_empty():
		resource = layouts.street_model(request,_stage.model_guards[request.id]) if _stage.get("model_guards",{}).has(request.id) else layouts.classic_resource(request)
		if not resource.ok: return resource
		_stage.resource_decodes += 1
		if _stage.map_runtime.has("models") and resource.has("value") and not request.has("resource") and request.type == "model":
			compiled = Geometry.compile_classic(resource.value)
			if not compiled.ok: return compiled
	var prototype := Geometry.prepare(resource,compiled,_stage.has("street"))
	if not prototype.ok: return prototype
	if not compiled.is_empty() and _stage.map_runtime.has("models"): _stage.map_runtime.models.buffers[key] = compiled
	if not resource.is_empty(): _stage.cache[key] = resource
	if _stage.input.data.has("classic_dungeon"):
		prototype.exit_surface = prototype.surface_keys.any(func(k: String): return int(k.get_slice("/",0))%100 == 95)
	_stage.geometry_cache[key] = prototype
	return {"ok":true}

func _block_version(_ref: String, definition: Dictionary) -> String:
	return Hash.digest_plain(definition) if definition.format == "RDB" else Hash.digest(definition)

func step(ticket: Dictionary) -> Dictionary:
	if not _valid(ticket):
		if not _stage.is_empty() and ticket == _stage.ticket: return _discard("stale")
		return _result("stale")
	if _stage.next >= _stage.placements.size(): return {"ok":true,"kind":"staged"}
	var p: Dictionary = _stage.placements[_stage.next]
	if not _stage.blocks.has(p.block):
		if _stage.variant.get("blocks",{}).has(p.id):
			_stage.blocks[p.block] = _stage.variant.blocks[p.id]
		elif _stage.ticket.request.requester=="world-area" and _supports_model_reuse():
			_stage.blocks[p.block] = layouts.decode_block(registry,p.block,true)
		else:
			_stage.blocks[p.block] = layouts.decode_block(registry,p.block)
		if _stage.blocks[p.block].ok:
			# RDB declarations are string-keyed JSON data. The serializer
			# sorts the same keys without allocating a second record tree.
			var definition: Dictionary = _stage.blocks[p.block].definition
			_stage.block_versions[p.block] = _block_version(p.block,definition)
	var block: Dictionary = _stage.blocks[p.block]
	if not block.ok: return _discard(block.get("kind","failed"),block.get("reason","Required block failed."),p.id,block)
	if _stage.has("slice"): return _records_step(p,block,_stage.slice)
	if _stage.has("finishing_block"): return _finish_block(p,block,_stage.finishing_block)
	var checked_block := _stage_block(block,p)
	if not checked_block.ok: return _discard(checked_block.get("kind","unsupported"),checked_block.get("reason","Required block failed."),p.id,checked_block)
	var expected_environment: Dictionary = _stage.input.data.get("context",{}).get("classic_environment",{})
	if expected_environment.has(p.id):
		var observed: Dictionary = block.definition.get("environment_observation",{})
		var expected: Dictionary = expected_environment[p.id]
		var context: Dictionary = _stage.input.data.context
		var placement_transform := Frame.placement(p)
		var radius := environment_radius(context,p.id,placement_transform.origin)
		if not observed.get("ok",false) or p.block != expected.block or not environment_pose_matches(placement_transform,Frame.pose(expected.transform),radius) or observed.get("source_input",{}).get("payload_sha256") != expected.sha256 or observed.native_height != expected.native_height or observed.castle != expected.castle: return _discard("incompatible_environment","Classic environmental annotation no longer matches the effective block/placement input.",p.id,observed)
		if observed.water_present:
			if (placement_transform.basis*Vector3.UP).distance_to(Vector3.UP) > Frame.POSITION_TOLERANCE/(4.0*radius): return _discard("unsupported_environment","Tilted classic water needs an explicit native volume interpretation.",p.id,observed)
			var surface := (placement_transform*Vector3(0,-float(observed.native_height)*Frame.CLASSIC_METRES,0)).y
			if not context.water.any(func(volume: Dictionary): return volume.source.get("placement") == p.id and volume.source.get("block") == block.identity.record and volume.source.get("sha256") == expected.sha256 and observed.markers.any(func(marker: Dictionary): return marker.record == volume.source.get("marker")) and absf(float(volume.surface)-surface) <= Frame.POSITION_TOLERANCE): return _discard("missing_environment","Required classic water has no source-matched checked extent.",p.id,observed)
		for role: String in observed.get("special_roles",[]):
			if not context.areas.any(func(area: Dictionary): return area.source.get("placement") == p.id and area.source.get("block") == block.identity.record and area.source.get("sha256") == expected.sha256 and area.source.get("classic_role") == role): return _discard("missing_environment","Required classic special area has no source-matched explicit scope.",p.id,observed)
	var placed := Node3D.new()
	placed.transform = _placement_pose(p)
	_stage.root.add_child(placed)
	if p.context == "dungeon":
		var source: Dictionary = block.definition.get("environment_observation",{}).get("source_input",{})
		preload("res://scripts/loc/automap_index.gd").add_block(_stage.map_runtime.cells,placed.transform,source.get("name",""))
	var protected_targets := {}
	var records := _records(block,p)
	for record: Dictionary in records:
		if record.get("action",{}).get("kind",0) != 0 and not record.action.target.is_empty(): protected_targets[record.action.target] = true
	var progress := {"placed":placed,"body":null,"protected":protected_targets,"records":records,"scoped":[],"next":0}
	if _stage.has("street") and not _stage.has("street_deadline"):
		_stage.slice = progress
		return {"ok":true,"kind":"staging","destination_ready":false}
	return _records_step(p,block,progress)

func _records_step(p: Dictionary, block: Dictionary, progress: Dictionary) -> Dictionary:
	var placed: Node3D = progress.placed
	var fixed_body: StaticBody3D = progress.body
	var protected_targets: Dictionary = progress.protected
	var scoped: Array = progress.scoped
	var sliced: bool = _stage.has("street")
	var start := Time.get_ticks_usec()
	for i: int in range(progress.next,progress.records.size()):
		if sliced and i > progress.next and Time.get_ticks_usec() >= _stage.get("street_deadline",start+3500):
			progress.next = i
			progress.body = fixed_body
			_stage.slice = progress
			return {"ok":true,"kind":"staging","destination_ready":false}
		var record: Dictionary = progress.records[i]
		var key := record_key(p.id,record.id)
		var binding := {"identity":_binding_identity(p,record),"definition":block.identity.duplicate(true),"record":record.duplicate(true),"transform":placed.transform * _record_pose(record,block,p),"instance":"loc-transient:%d:%d:%s" % [get_instance_id(),_serial,key]}
		binding.attack_handling = "owner-required" if protected_targets.has(record.id) or record.get("door_metadata",{}).get("candidate",false) or record.get("action",{}).get("kind",0) != 0 or record.has("unused_action") else "static-impact"
		if record.has("unused_action"):
			_stage.pending_unknown_action_bindings.append({"identity":binding.identity.duplicate(true),"metadata":record.unused_action.duplicate(true)})
		if record.has("action_axis_metadata"):
			_stage.pending_action_axis_bindings.append({"identity":binding.identity.duplicate(true),"metadata":record.action_axis_metadata.duplicate(true)})
		binding.state_slot = {"identity":binding.identity.duplicate(true),"owner_state_ready":false}
		if not Frame.bounded(binding.transform.origin): return _discard("unsupported_geometry","Local geometry precision extent exceeded.",binding.identity)
		if record.has("action") and not record.action.target.is_empty(): binding.action_target = record_key(p.id,record.action.target)
		if record.get("action",{}).get("kind",0) != 0: _stage.pending_action_bindings.append(binding.identity.duplicate(true))
		# DFU RDBLayout only instantiates 70300 in the starting block.
		# Keep the source binding in diagnostics. Authored geometry and
		# action targets still require their own explicit model.
		if record.get("model_id") == 70300 and _stage.input.data.has("classic_dungeon") and not p.starting_block and binding.attack_handling == "static-impact" and block.definition.get("mode","") != "authored" and not record.has("resource"):
			binding.omitted = "non-start-exit"
		elif _geometry_record(record):
			var resource_key := _model_key(record)
			if not _stage.geometry_cache.has(resource_key):
				var resource_request := record.duplicate(true)
				resource_request.definition_identity = block.identity.duplicate(true)
				resource_request.content_context = block.content_context.duplicate(true)
				var resource := _prepare_model(resource_key,resource_request)
				if not resource.ok: return _discard(resource.get("kind","failed"),resource.get("reason","Required geometry unavailable."),binding.identity,resource)
			if not _stage.palette.is_empty() and not _stage.material_bindings.has(resource_key):
				var selected: Dictionary = _stage.materials.bindings(_stage.geometry_cache[resource_key],_stage.palette.material_slots)
				if not selected.ok: return _discard(selected.get("kind","required_asset_failed"),selected.get("reason","Required material failed."),binding.identity,selected)
				_stage.material_bindings[resource_key] = selected
			var source_model: Dictionary = _stage.cache.get(resource_key,{})
			var geometry := Geometry.model(source_model,_stage.geometry_cache[resource_key],_stage.material_bindings.get(resource_key,{}),presentation,_presentation_context())
			if not geometry.ok: return _discard(geometry.kind,geometry.reason,binding.identity)
			_stage.resource_versions[resource_key] = {"sha256":geometry.provenance.sha256,"converter":geometry.provenance.get("converter",""),"profile":geometry.provenance.get("profile","")}
			if _stage.has("exterior_art"):
				for child in geometry.node.get_children():
					if child.has_meta("world_palette"): _stage.exterior_art.models.append(child)
			binding.geometry_provenance = geometry.provenance.duplicate(true)
			geometry.node.transform = _record_pose(record,block,p,source_model)
			binding.transform = placed.transform * geometry.node.transform
			var decoration := preload("res://scripts/data/geometry_solidity.gd").decoration(_stage.solidity,record,geometry.prototype,protected_targets.has(record.id))
			binding.solidity = "decoration" if decoration else "solid"
			geometry.collision.disabled = decoration
			if geometry.prototype.get("exit_surface",false) and not decoration and binding.attack_handling == "static-impact":
				if not _stage.has("exit_models"): _stage.exit_models = {}
				_stage.exit_models[key] = p.block
			if not decoration and _stage.ticket.request.get("area",{}).get("kind","dungeon") in ["dungeon","interior"]:
				_stage.map_runtime.required_shapes.append(geometry.collision)
			geometry.collision.set_meta("scoped_record",key)
			if _stage.has("fixture_shapes") and record.type=="model":
				_stage.fixture_shapes[key] = geometry.collision
			geometry.collision.set_meta("climb_mesh",geometry.prototype.climb_mesh)
			if not geometry.collision.shape.has_meta("climb_bound"):
				geometry.collision.shape.set_meta("climb_bound",true)
				geometry.collision.shape.set_meta("climb_pristine",true)
				var weak_shape: WeakRef = weakref(geometry.collision.shape)
				geometry.collision.shape.changed.connect(func():
					var resource: Object = weak_shape.get_ref()
					if resource != null: resource.set_meta("climb_pristine",false)
				)
			var connector := preload("res://scripts/data/steep_connector_policy.gd").match_source(_stage.connector_index,block,record,geometry.prototype)
			preload("res://scripts/data/steep_connector_policy.gd").attach(geometry.collision,geometry.prototype,connector,binding.transform)
			var separate_body: bool = record.get("door_metadata",{}).get("candidate",false) or record.has("action") or record.has("unused_action") or protected_targets.has(record.id)
			if separate_body or fixed_body == null:
				if _stage.body_nodes.size() >= _stage.body_limit:
					Geometry.release(geometry.node)
					return _discard("physics_capacity","Required collision exceeds the configured Jolt body capacity.",binding.identity)
			if separate_body:
				_stage.body_nodes[geometry.body.get_instance_id()] = geometry.body
			else:
				if fixed_body == null:
					fixed_body = StaticBody3D.new()
					_stage.body_nodes[fixed_body.get_instance_id()] = fixed_body
					placed.add_child(fixed_body)
				# One fixed compound body per occurrence, with independently scoped
				# shape owners. Doors/action targets keep their own physical bodies.
				geometry.body.remove_child(geometry.collision)
				geometry.node.remove_child(geometry.body)
				geometry.body.free()
				geometry.collision.transform = geometry.node.transform
				fixed_body.add_child(geometry.collision)
				geometry.body = fixed_body
			placed.add_child(geometry.node)
			binding.node = geometry.node
			binding.body = geometry.body
			_stage.map_runtime.sources[key] = {"node":weakref(geometry.node),"prototype":geometry.prototype}
			var world_bounds := AABB(binding.transform * geometry.points[0],Vector3.ZERO)
			var points := PackedVector3Array()
			for point: Vector3 in geometry.points:
				var world_point: Vector3 = binding.transform * point
				points.append(world_point)
				world_bounds = world_bounds.expand(world_point)
			if (not sliced or not _stage.assembly.connections.is_empty()) and not decoration and not record.get("door_metadata",{}).get("candidate",false):
				for at in range(0,points.size(),3): _stage.support.add(points[at],points[at+1],points[at+2])
			binding.bounds = world_bounds
			binding.geometry_probe = {"normal":(binding.transform.basis * geometry.normal_probe).normalized(),"triangle":points.slice(0,3),"material_instances":geometry.material_instances}
			binding.geometry_probe.immutable_shape = geometry.prototype.shape.get_instance_id()
			if not Frame.bounded(binding.bounds.position) or not Frame.bounded(binding.bounds.end): return _discard("unsupported_geometry","Transformed model exceeds local precision extent.",binding.identity)
			_stage.triangles += geometry.triangles
			_stage.geometry_instances += 1
			if record.get("door_metadata",{}).get("candidate",false): _stage.doors[key] = true
			var extra := _after_record(binding,source_model,p)
			if not extra.ok: return _discard(extra.get("kind","failed"),extra.get("reason","Required record metadata failed."),binding.identity,extra)
		_stage.bindings[key] = binding
		scoped.append(key)
	_stage.erase("slice")
	_stage.occurrences.append({"placement":p.duplicate(true),"definition":block.identity.duplicate(true),"transform":placed.transform,"records":scoped})
	if sliced:
		_stage.finishing_block = placed
		return {"ok":true,"kind":"staging","destination_ready":false}
	return _finish_block(p,block,placed)

func _finish_block(p: Dictionary, block: Dictionary, placed: Node3D) -> Dictionary:
	_stage.erase("finishing_block")
	if not _stage.has("street_scenery"):
		var scenery := _prepare_scenery(block,p,placed)
		if not scenery.ok: return _discard(scenery.get("kind","required_asset_failed"),"Declared scenery preparation failed.",p.id,scenery)
		if _stage.has("street"):
			_stage.street_scenery = true
			if Time.get_ticks_usec() >= _stage.get("street_deadline",0):
				_stage.finishing_block = placed
				return {"ok":true,"kind":"staging","destination_ready":false}
	var extra_block := _after_block(block,p,placed)
	if not extra_block.ok: return _discard(extra_block.get("kind","failed"),extra_block.get("reason","Required block geometry failed."),p.id,extra_block)
	if extra_block.get("pending",false):
		_stage.finishing_block = placed
		return {"ok":true,"kind":"staging","destination_ready":false}
	_stage.next += 1
	return {"ok":true,"kind":"staged" if _stage.next == _stage.placements.size() else "staging","blocks":_stage.next,"destination_ready":false}

static func _hit_record(body: CollisionObject3D, shape_index: int) -> String:
	if body.has_meta("exterior_area"): return ""
	var owner_id := body.shape_find_owner(shape_index)
	var shape_owner: Object = body.shape_owner_get_owner(owner_id)
	return str(shape_owner.get_meta("scoped_record","")) if shape_owner != null else ""

func _doors() -> Dictionary:
	var relations := {}
	var incoming := {}
	if not _stage.assembly.door_relationships.is_empty():
		for binding: Dictionary in _stage.bindings.values():
			if binding.record.get("action",{}).get("kind",0) != 0:
				incoming[binding.get("action_target","")] = true
	for relation: Dictionary in _stage.assembly.door_relationships:
		var a: String = relation.a
		var b: String = relation.b
		if not _stage.doors.has(a) or not _stage.doors.has(b) or a == b: return _result("invalid","Door relationship names absent or identical doors.")
		var pair := [a,b]
		pair.sort()
		var key: String = JSON.stringify(pair)
		if relations.has(key): return _result("invalid","Conflicting door relationship.")
		relations[key] = true
		if relation.kind == "duplicate":
			var retained: String = relation.retained
			if retained not in pair: return _result("invalid","Explicit retained door required.")
			var removed: String = b if retained == a else a
			if _stage.suppressed.has(retained) or _stage.suppressed.has(removed): return _result("invalid","Chained duplicate relations unsupported.")
			if removed in _stage.suppressed.values(): return _result("invalid","Previously retained door cannot be suppressed.")
			if _stage.bindings[removed].record.has("action") and _stage.bindings[removed].record.action.kind != 0: return _result("provider_pending","Suppressed action-bearing door needs its real owner compatibility check.")
			if _stage.bindings[removed].record.has("unused_action"): return _result("provider_pending","Suppressed unknown-action door retains a pending owner compatibility gate.")
			if incoming.has(removed): return _result("provider_pending","Suppressed door is a required action target; real owner compatibility required.")
			for required: Dictionary in _stage.assembly.required_bindings:
				if required.record == removed: return _result("provider_pending","Suppressed door has required owner references; no automatic remapping.")
			_stage.suppressed[removed] = retained
			_stage.bindings[removed].body.collision_layer = 0
			_stage.bindings[removed].node.visible = false
			if _stage.input.data.has("classic_dungeon"):
				_stage.body_nodes.erase(_stage.bindings[removed].body.get_instance_id())
				_stage.map_runtime.sources.erase(removed)
	# Sorted lower bounds exclude distant records before exact AABB checks.
	var doors: Array = _stage.doors.keys().filter(func(k: String): return not _stage.suppressed.has(k))
	doors.sort_custom(func(a: String,b: String): return _stage.bindings[a].bounds.position.x < _stage.bindings[b].bounds.position.x)
	for i in doors.size():
		var a: String = doors[i]
		var box: AABB = _stage.bindings[a].bounds
		for j in range(i+1,doors.size()):
			var b: String = doors[j]
			var peer: AABB = _stage.bindings[b].bounds
			if peer.position.x >= box.end.x: break
			if box.intersects(peer) and not relations.has(JSON.stringify([a,b] if a < b else [b,a])):
				return _result("door_conflict","Overlapping candidate doors require an explicit relationship.")
	return {"ok":true}

func _prepare_scenery(block: Dictionary, p: Dictionary, placed: Node3D) -> Dictionary:
	if presentation == null: return {"ok":true}
	var placements: Array = []
	var movable := {}
	var nature := []
	var records := _records(block,p)
	for record: Dictionary in records:
		if record.type != "flat" or not record.has("texture"): continue
		if _stage.has("exterior_art") and record.texture.archive >= 500 and record.texture.archive <= 511:
			nature.append({"id":"loc-"+Hash.digest([_stage.input.identity,p.id,record.id]),"original":record.texture.archive,
				"record":record.texture.record,"anchor":_record_pose(record,block,p).origin})
			continue
		var selector: Dictionary = registry.point_query("av.world-presentation",{"archive":record.texture.archive,"record":record.texture.record})
		if not selector.ok: return selector
		# Undeclared source families retain their existing owner-pending status;
		# AV never guesses dimensions, timing, gameplay meaning or optionality.
		if selector.profile.is_empty():
			if _stage.input.data.has("classic_dungeon") and record.texture.archive != 199:
				var image: Dictionary = _stage.materials.image(record.texture.archive,record.texture.record,0)
				if not image.ok: return image
				var sprite := preload("res://scripts/loc/dungeon_traversal.gd").static_flat(placed,image,_record_pose(record,block,p).origin)
				if record.has("action"):
					_stage.bindings[record_key(p.id,record.id)].action_sprite = sprite
			continue
		var id := ("loc-"+Hash.digest([_stage.input.identity,p.id,record.id])).to_lower()
		var anchor := _record_pose(record,block,p).origin
		placements.append({"id":id,"profile":selector.profile,"anchor":anchor})
		if _stage.input.data.has("classic_dungeon") and record.get("action",{}).get("kind") in range(2,8):
			movable[record_key(p.id,record.id)] = {"id":id,"anchor":anchor}
	if not nature.is_empty():
		var placed_nature: Dictionary = _stage.exterior_art.nature(placed,nature)
		if not placed_nature.ok: return placed_nature
	if placements.is_empty(): return {"ok":true}
	var visuals := preload("res://scripts/av/world_billboards.gd").new()
	visuals.resources = presentation
	visuals.gates = core.gates if core != null else null
	visuals.begin("loc-"+str(_serial))
	var prepared: Dictionary = visuals.prepare(placements,visuals.token())
	if not prepared.ok: visuals.free(); return prepared
	var committed: Dictionary = visuals.commit(prepared.token)
	if not committed.ok: visuals.free(); return committed
	placed.add_child(visuals)
	for key: String in movable:
		_stage.bindings[key].action_billboard = movable[key].merged({"view":visuals})
	return {"ok":true}

func _presentation_context() -> Dictionary:
	if _stage.has("exterior_art"): return _stage.exterior_art.context()
	var context := {"space":_stage.ticket.request.get("area",{}).get("kind","dungeon")}
	if _stage.palette.has("climate"): context.climate = _stage.palette.climate
	return context

func _endpoint(value: Dictionary, native: bool) -> Dictionary:
	for occurrence: Dictionary in _stage.occurrences:
		if occurrence.placement.id != value.placement: continue
		var path := PackedVector3Array()
		for position: Array in value.path:
			var converted: Vector3 = occurrence.transform * (Frame.vector(position) if native else Frame.point(position))
			if not Frame.bounded(converted): return _result("unsupported_connection","Connector exceeds local precision extent.")
			path.append(converted)
		return {"ok":true,"path":path,"normal":(occurrence.transform.basis * (Frame.vector(value.normal).normalized() if native else Frame.normal(value.normal))).normalized()}
	return _result("missing","Required connector placement absent.")

func _connection(connection: Dictionary) -> Dictionary:
	var native: bool = connection.get("frame","") == Frame.FRAME
	var a := _endpoint(connection.a,native)
	var b := _endpoint(connection.b,native)
	if not a.ok: return a
	if not b.ok: return b
	if a.path[-1].distance_to(b.path[-1]) > Frame.POSITION_TOLERANCE or a.normal.dot(b.normal) > -0.9999: return _result("broken_connection","Connector seam pose/normal mismatch.")
	var exclude: Array[RID] = []
	for key: String in connection.conditions:
		if not _stage.bindings.has(key) or _stage.suppressed.has(key): return _result("missing","Traversal condition must name a retained record.")
		if not _stage.doors.has(key): return _result("unsupported_connection","The v1 traversal-condition profile supports retained doors only; mechanism execution is unavailable.")
		exclude.append(_stage.bindings[key].body.get_rid())
	var path: PackedVector3Array = a.path.duplicate()
	var tail: PackedVector3Array = b.path.duplicate()
	tail.reverse()
	path.append_array(tail.slice(1))
	var space: PhysicsDirectSpaceState3D = _stage.viewport.find_world_3d().direct_space_state
	var support_depth: float = float(connection.support_depth) * (1.0 if native else Frame.CLASSIC_METRES)
	for i in range(path.size()-1):
		if not _stage.support.covers(path[i],path[i+1],support_depth): return _result("unsupported_connection","Required segment lacks continuous triangle support at %s." % path[i])
	var size := Frame.vector(connection.clearance) * (1.0 if native else Frame.CLASSIC_METRES)
	# Subdivide support probes as well as sweeping clearance. Endpoint-only floor
	# rays would accept a hole between supported ends.
	var sampled := PackedVector3Array()
	for i in range(path.size()-1):
		var count := maxi(1,ceili(path[i].distance_to(path[i+1]) / minf(0.1,minf(size.x,size.z)/2.0)))
		if sampled.size()+count > 4096: return _result("unsupported_connection","Connection exceeds the v1 4096 support-probe profile.")
		for part in count: sampled.append(path[i].lerp(path[i+1],float(part)/count))
	sampled.append(path[-1])
	path = sampled
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.margin = 0.0001
	query.exclude = exclude
	for i in path.size():
		# Explicit authored geometric envelope, not an actor/capsule/motor test.
		query.transform = Transform3D(Basis.IDENTITY,path[i]+Vector3.UP*(size.y/2.0+Frame.POSITION_TOLERANCE))
		if not Frame.bounded(query.transform.origin-size/2.0) or not Frame.bounded(query.transform.origin+size/2.0): return _result("unsupported_connection","Clearance envelope exceeds local precision extent.")
		query.motion = Vector3.ZERO
		var overlap := space.intersect_shape(query,1)
		if not overlap.is_empty(): return _result("blocked_connection","Authored clearance at %s intersects %s." % [path[i],_hit_record(overlap[0].collider,overlap[0].shape)])
		var ray := PhysicsRayQueryParameters3D.create(path[i]+Vector3.UP*Frame.POSITION_TOLERANCE,path[i]+Vector3.DOWN*support_depth)
		ray.exclude = exclude
		if space.intersect_ray(ray).is_empty():
			# Physics rays can miss a shared triangle edge. Only the pinned 1 mm
			# numerical seam tolerance is permitted, independently of support depth.
			var edge_supported := false
			for offset in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
				var edge := PhysicsRayQueryParameters3D.create(ray.from+offset*Frame.POSITION_TOLERANCE,ray.to+offset*Frame.POSITION_TOLERANCE)
				edge.exclude = exclude
				if not space.intersect_ray(edge).is_empty(): edge_supported = true
			if not edge_supported: return _result("unsupported_connection","Declared path has no collision support at %s." % path[i])
		if i+1 < path.size():
			query.motion = path[i+1]-path[i]
			var fraction := space.cast_motion(query)
			if fraction[0] < 1.0:
				query.transform.origin += query.motion * fraction[1]
				query.motion = Vector3.ZERO
				var hit := space.get_rest_info(query)
				return _result("blocked_connection","Swept clearance at %s crosses collision (%s)." % [path[i],hit])
	return {"ok":true,"id":connection.id,"conditions":connection.conditions.duplicate()}

func finish(ticket: Dictionary) -> Dictionary:
	var prepared := _prepare_registration(ticket)
	if prepared.kind != "registering": return prepared
	# Physics must consume staged changes before querying its isolated world.
	await get_tree().physics_frame
	await get_tree().physics_frame
	return _finish_registration(ticket)

# A disposable exterior worker may be destroyed between physics ticks.
# Its occurrence owns the wait and uses the same checks on either side.
func _prepare_registration(ticket: Dictionary) -> Dictionary:
	if not _valid(ticket):
		if not _stage.is_empty() and ticket == _stage.ticket: return _discard("stale")
		var completed := _view(ticket)
		if not completed.is_empty(): return completed.duplicate(true)
		return _result("stale")
	if _stage.next != _stage.placements.size(): return _result("pending","All required blocks must stage first.")
	if _stage.finishing: return _result("busy","Assembly validation already running.")
	_stage.finishing = true
	var doors := _doors()
	if not doors.ok: return _discard(doors.kind,doors.reason)
	if _stage.map_runtime.has("models"):
		if not _stage.has("traversal"):
			_stage.map_runtime.erase("models")
		else:
			# Traversal needs original source planes to requalify every exit.
			# Leave those models on the full decode path on the next visit.
			for key: String in _stage.traversal.surfaces:
				_stage.map_runtime.models.buffers.erase(_model_key(_stage.bindings[key].record))
	return {"kind":"registering"}

func _layout_digest(inputs: Dictionary) -> String:
	# The published settlement layout and block/resource keys are JSON strings.
	return Hash.digest_plain(inputs) if _stage.has("street") else Hash.digest(inputs)

func _finish_registration(ticket: Dictionary) -> Dictionary:
	if not _valid(ticket) or not _stage.finishing:
		if not _stage.is_empty() and ticket == _stage.ticket: return _discard("stale")
		return _result("stale")
	var physics_space: RID = _stage.viewport.find_world_3d().space
	for body: StaticBody3D in _stage.body_nodes.values():
		if PhysicsServer3D.body_get_space(body.get_rid()) != physics_space or PhysicsServer3D.body_get_shape_count(body.get_rid()) < 1: return _discard("physics_unavailable","A required body/shape failed physics-space registration.")
	if _stage.environment != null:
		var checked_environment: Dictionary = _stage.environment.qualify(func(from: Vector3,to: Vector3):
			var query := PhysicsRayQueryParameters3D.create(from,to)
			return {"ok":true,"found":not _stage.viewport.find_world_3d().direct_space_state.intersect_ray(query).is_empty()})
		if not checked_environment.ok: return _discard(checked_environment.get("kind","invalid_environment"),checked_environment.get("reason","Required environment failed."),null,checked_environment)
	var connections: Array = []
	for connection: Dictionary in _stage.assembly.connections:
		var checked := _connection(connection)
		if not checked.ok: return _discard(checked.kind,checked.reason,connection.id)
		connections.append(checked)
	for required: Dictionary in _stage.assembly.required_bindings:
		if not _stage.bindings.has(required.record): return _discard("missing","Required structural binding absent.",required)
		if required.owner != "LOC-structure": return _discard("provider_pending","Required gameplay binding/state needs its real owner.",required)
	if _stage.input.data.has("arrivals"):
		_stage.markers = preload("res://scripts/loc/dungeon_markers.gd").new()
		var checked_markers: Dictionary = _stage.markers.prepare(_stage.input.data.arrivals,_stage.input,_stage.bindings,_stage.blocks,func(ref_: String): return _stage.input if ref_ == ticket.request.layout else layouts.location_inputs(registry,ref_),func(ref_: String): return layouts.decode_block(registry,ref_))
		if not checked_markers.ok: return _discard(checked_markers.kind,checked_markers.reason,checked_markers.get("referring"))
		if ticket.request.has("arrival"):
			var intended: Dictionary = ticket.request.arrival
			var route: Dictionary = _stage.markers.routes.get(intended.route,{})
			if route.is_empty() or route.kind != intended.kind or route.doorway != intended.doorway: return _discard("invalid_route_intent","Original route kind/doorway does not match its effective binding.",intended)
	var bindings := {}
	var treasure: Dictionary = preload("res://scripts/loc/dungeon_treasure.gd").prepare(_stage.input,_stage.bindings,_stage.blocks)
	if not treasure.ok: return _discard(treasure.kind,treasure.reason,treasure.get("referring"))
	var population: Dictionary = preload("res://scripts/loc/dungeon_population.gd").prepare(_stage.input,_stage.bindings,_stage.blocks,registry)
	if not population.ok: return _discard(population.kind,population.get("reason","Required enemy population bindings unavailable."),population.get("referring"))
	var mechanisms := preload("res://scripts/loc/mechanisms.gd").new()
	mechanisms.name = "Mechanisms"
	_stage.root.add_child(mechanisms)
	var room: Dictionary = _stage.input.identity if _stage.input.get("automatic",false) and ticket.request.area.kind == "interior" else {}
	var mechanism_result: Dictionary = mechanisms.prepare(self,_stage.bindings,ticket.request.layout,ticket,room,_stage.input)
	if not mechanism_result.ok: return _discard("invalid_mechanisms",mechanism_result.reason)
	if _stage.map_runtime.has("people"):
		var placed: Dictionary = _stage.map_runtime.people.qualify(_stage,mechanisms)
		if not placed.ok: return _discard(placed.kind,placed.reason)
	# A private automatic street has no persistent layout projection. Keep
	# all checks above, including the real owner admissions and bindings.
	if _stage.has("street_models") and not _stage.has("traversal") and _stage.pending_action_bindings.is_empty() and mechanisms.program.is_empty() and mechanisms.ordinary_keys().is_empty():
		var private_view := {"ok":true,"kind":"assembled","ticket":ticket.duplicate(true),
			"bindings":_stage.bindings,"area":ticket.request.area,"population":population.sources,
			"treasure":treasure.sources,"operating_door_bindings":[],"pending_action_bindings":[]}
		_candidate_extension(private_view)
		private_view.erase("bindings")
		return _publish_registration(ticket,private_view,mechanisms)
	for key: String in _stage.bindings:
		# The one-block worker transfers only doors, root and collision.
		# Keep the private record fields shared until this preparation ends.
		var binding: Dictionary = _stage.bindings[key].duplicate(not _stage.has("street"))
		binding.erase("node")
		binding.erase("body")
		bindings[key] = binding
	var candidate := {"ok":true,"kind":"assembled","schema":"dungeon-assembly-v1","ticket":ticket.duplicate(true),"layout":_stage.input.identity.duplicate(true),"layout_version":_layout_digest({"layout":_stage.input.data,"blocks":_stage.block_versions,"resources":_stage.resource_versions,"frame":Frame.FRAME}),"block_versions":_stage.block_versions.duplicate(true),"frame":Frame.FRAME,"assembly_ready":true,"geometry_ready":true,"collision_ready":true,"destination_ready":false,"owner_state_ready":false,"placement_committed":false,"save_compatible":false,"occurrences":_stage.occurrences.duplicate(true),"bindings":bindings,"connections":connections,"suppressed":_stage.suppressed.duplicate(true)}
	candidate.required_bindings = _stage.assembly.required_bindings.duplicate(true)
	candidate.treasure = treasure.sources
	candidate.population = population.sources
	candidate.pending_action_bindings = _stage.pending_action_bindings.duplicate(true)
	candidate.pending_unknown_action_bindings = _stage.pending_unknown_action_bindings.duplicate(true)
	candidate.unknown_action_owner_ready = _stage.pending_unknown_action_bindings.is_empty()
	candidate.pending_action_axis_bindings = _stage.pending_action_axis_bindings.duplicate(true)
	candidate.action_axis_owner_ready = _stage.pending_action_axis_bindings.is_empty()
	candidate.marker_ready = _stage.markers != null
	candidate.marker_version = _stage.markers.version if _stage.markers != null else ""
	candidate.operating_door_bindings = mechanisms.ordinary_keys()
	var closed_edges: Dictionary = _stage.input.data.get("classic_dungeon",{}).get("sealed",{})
	candidate.sealed_borders = closed_edges.keys().filter(func(key: String): return key not in candidate.operating_door_bindings)
	candidate.door_bindings = _stage.doors.keys().filter(func(key: String):
		return not _stage.suppressed.has(key) and key not in candidate.sealed_borders)
	candidate.pending_door_bindings = candidate.door_bindings.filter(func(key: String): return key not in candidate.operating_door_bindings)
	# A registered leaf owns its lock and swing. Registration alone
	# cannot discharge a separate attached source action.
	var registered_mechanisms := mechanisms.registration_keys()
	candidate.reference_actions = {}
	for key: String in mechanisms.program:
		var op: Dictionary = mechanisms.program[key]
		if op.has("reference"): candidate.reference_actions[key] = op.reference
	candidate.pending_action_bindings = candidate.pending_action_bindings.filter(func(identity: Dictionary):
		var key := record_key(identity.placement,identity.record)
		return not mechanisms.program.has(key) and (key not in registered_mechanisms or (key in candidate.operating_door_bindings and not mechanisms.plan.nodes.get(key,{}).get("door_action",false))))
	candidate.door_state_owner_ready = candidate.pending_door_bindings.is_empty()
	candidate.mechanism_definition = mechanisms.definition
	var geometry_input: Dictionary = _stage.input.data.duplicate()
	geometry_input.erase("context")
	geometry_input.erase("arrivals")
	candidate.ground_surface_version = _stage.connector_version
	candidate.geometry_version = _layout_digest({"layout":geometry_input,"blocks":_stage.block_versions,"resources":_stage.resource_versions,"ground_surfaces":_stage.connector_version,"solidity":_stage.solidity_version,"frame":Frame.FRAME})
	candidate.context_ready = _stage.environment != null
	candidate.palette = _stage.palette.duplicate(true)
	candidate.material_assets = _stage.materials.receipts()
	candidate.variant_proposals = _stage.variant.get("proposals",[]).duplicate(true)
	candidate.compatibility_receipts = _stage.variant.get("compatibility",[]).duplicate(true)
	candidate.variant_version = Hash.digest(candidate.compatibility_receipts.map(func(receipt: Dictionary): return {"variant":receipt.variant,"scope":receipt.scope,"source":receipt.source_sha256,"target":receipt.target_sha256,"mapping":receipt.mapping}))
	candidate.variant_geometry_applied = not candidate.variant_proposals.is_empty()
	candidate.structural_migration_accepted = false
	if candidate.context_ready and _stage.input.data.has("context"):
		var definition: Dictionary = _stage.input.data.context
		candidate.environment_version = Hash.digest({"geometry":candidate.geometry_version,"profile":preload("res://scripts/loc/dungeon_environment.gd").PROFILE,"water":definition.water,"areas":definition.areas,"classic_environment":definition.get("classic_environment",{})})
		candidate.context_version = Hash.digest({"layout":candidate.layout_version,"definition":definition,"palette":_stage.palette.version,"assets":_stage.materials.asset_version(),"material_profile":preload("res://scripts/av/replacement_instances.gd").DUNGEON_SURFACE_PROFILE,"variant":candidate.variant_version,"environment":candidate.environment_version})
	candidate.layout_provenance = {"winner":_stage.input.winner.duplicate(true),"contributors":_stage.input.contributors.duplicate(true),"content_context":_stage.input.content_context.duplicate(true)}
	_candidate_extension(candidate)
	return _publish_registration(ticket,candidate,mechanisms)

func _publish_registration(ticket: Dictionary, candidate: Dictionary, mechanisms: Node) -> Dictionary:
	# Current physics witnesses stay private to the incarnation.
	_stage.map_runtime.collision = _stage.body_nodes.values()
	_stage.map_runtime.mechanisms = mechanisms
	measurements = {"assembly_usec":Time.get_ticks_usec()-_stage.started,"blocks":_stage.next,"unique_block_decodes":_stage.blocks.size(),"unique_resource_decodes":_stage.resource_decodes,"unique_geometry_builds":_stage.geometry_cache.size(),"geometry_instances":_stage.geometry_instances,"physics_bodies":_stage.body_nodes.size(),"physics_body_limit":_stage.body_limit,"triangles":_stage.triangles}
	measurements.unique_image_resources = _stage.materials.reads
	measurements.reused_models = _stage.reused_models
	# Move coherent geometry out of the isolated staging world in one synchronous
	# publication. No entry/simulation eligibility or gameplay event is emitted.
	if not ticket.request.core_ticket.is_empty():
		# Original preflight work survives outgoing-session retirement, but stays
		# isolated until the same CORE operation reaches destination initialization.
		_prepared = candidate
		_prepared_viewport = _stage.viewport
		_prepared_root = _stage.root
		_prepared_environment = _stage.environment
		_prepared_markers = _stage.markers
		_prepared_map_runtime = _stage.map_runtime
	else:
		var prior := _live
		_release_receipt(_committed.get("ticket",{}))
		if prior != null: remove_child(prior)
		_live = _stage.root
		_stage.viewport.remove_child(_live)
		add_child(_live)
		_stage.viewport.free()
		candidate.activation_session = ticket.request.session
		if candidate.has("layout_version"): candidate.activation_version = Hash.digest([candidate.layout_version,candidate.activation_session,ticket.serial])
		_committed = candidate
		_map_runtime = _stage.map_runtime
		_environment = _stage.environment
		_markers = _stage.markers
		if prior != null: Geometry.release(prior)
	var street_unit := _stage.has("street")
	_stage.clear()
	var request: Dictionary = ticket.request
	_receipts[Hash.digest([request.requester,request.id])] = {"request":request.duplicate(true),"result":{"ok":true,"kind":"assembled","ticket":ticket.duplicate(true)}}
	if ticket.request.core_ticket.is_empty(): geometry_committed.emit(ticket.duplicate(true))
	if street_unit:
		var view := _view(ticket)
		if view.is_empty(): return _result("stale")
		var transfer := {}
		for field in ["ok","kind","binding_ready","pending_action_bindings","pending_door_bindings","unavailable_doors","population","treasure","doors","dungeon_portals","doorway_links"]: transfer[field] = view[field]
		return transfer.duplicate(true)
	return projection(ticket)

func projection(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	return _result("stale") if view.is_empty() else view.duplicate(true)

func _view(ticket: Dictionary) -> Dictionary:
	_purge_obsolete_preparation()
	if not _prepared.is_empty() and ticket == _prepared.ticket and _content_current(ticket.request) and core.layout_operation_owns(ticket.request.core_ticket): return _prepared
	if _committed.is_empty() or ticket != _committed.ticket or registry.content_ticket() != ticket.request.content_ticket or not layouts.classic.ready(): return {}
	var scope: String = _committed.activation_session
	if core.layout_request_current(scope,{}) or (not ticket.request.core_ticket.is_empty() and core.layout_activation_session(ticket.request.core_ticket) == scope): return _committed
	return {}

func readiness(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	return {"ok":true,"ticket":ticket.duplicate(true),"layout":view.layout.duplicate(true),"layout_version":view.layout_version,"geometry_version":view.geometry_version,"environment_version":view.get("environment_version",""),"frame":Frame.FRAME,"assembly_ready":true,"geometry_ready":true,"collision_ready":true,"context_ready":view.get("context_ready",false),"context_version":view.get("context_version",""),"destination_ready":false,"owner_state_ready":false,"placement_committed":false,"activation_version":view.get("activation_version",""),"activated":view.has("activation_session")}

## Narrow current-generation fence for AV's detached MOVE pose snapshots.
## Prepared/native views deliberately cannot establish cross-callback reuse.
func presentation_stamp(scope: String) -> Dictionary:
	if _committed.is_empty(): return {}
	var view := _view(_committed.ticket)
	if view.is_empty() or view.get("activation_session","") != scope: return {}
	return {"owner":get_instance_id(),"serial":view.ticket.serial,"content":view.ticket.request.content_ticket,"geometry":view.geometry_version,"activation":view.activation_version}

## WORLD's hot point read needs versions, not detached entry/readiness records.
## Resolve the same live view on every call; no cross-callback readiness cache.
func geometry_context(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	return {"ok":true,"collision_ready":true,"geometry_version":view.geometry_version,"context_version":view.get("context_version","")}

func binding(ticket: Dictionary, placement: String, record: String) -> Dictionary:
	var current := readiness(ticket)
	if not current.ok: return current
	var key := record_key(placement,record)
	var view := _view(ticket)
	if not view.bindings.has(key): return _result("missing","Scoped binding absent.")
	return {"ok":true,"binding":view.bindings[key].duplicate(true)}

func enemy_sources(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	return {"ok":true,"sources":view.get("population",{}).duplicate(true)} if not view.is_empty() else _result("stale")

func enemy_distance_index(ticket: Dictionary, id: String) -> Dictionary:
	var view := _view(ticket)
	var source: Dictionary = view.get("population",{}).get(id,{})
	if source.is_empty(): return _result("missing_enemy_source")
	return {"ok":true,"index":int(source.declaration.guard.parameters.sound_index)}

func enemy_slot(layout: String, id: String) -> Dictionary:
	# Point reads use the current prepared/live source index when available.
	for view: Dictionary in [_prepared,_committed]:
		if view.get("ticket",{}).get("request",{}).get("layout") == layout and registry.content_ticket() == view.ticket.request.content_ticket and view.get("population",{}).has(id): return {"ok":true,"record":{"value":view.population[id].slot.duplicate(true)}}
	# Preflight SAVE before scene replacement validates the declaration only; actual
	# source/payload/transform checks repeat when LOC reconstructs the geometry.
	if _enemy_slot_catalog.get("content") != registry.content_ticket() or _enemy_slot_catalog.get("layout") != layout:
		_enemy_slot_catalog.clear()
		var input: Dictionary = layouts.location_inputs(registry,layout)
		if not input.ok: return input
		var declared: Dictionary = preload("res://scripts/loc/dungeon_population.gd").declarations(input,registry)
		if not declared.ok: return declared
		_enemy_slot_catalog = {"content":registry.content_ticket(),"layout":layout,"sources":declared.sources}
	if not _enemy_slot_catalog.sources.has(id): return _result("missing_enemy_slot")
	return {"ok":true,"record":{"value":_enemy_slot_catalog.sources[id].slot.duplicate(true)}}

func treasure_sources(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	return {"ok":true,"sources":view.get("treasure",{}).duplicate(true)} if not view.is_empty() else _result("stale")

## Detached flat selectors and anchors from committed RDB placements. AV reads
## this once per activation. Staged destinations cannot create emitters.
func dungeon_scenery_sources(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	if not view.has("activation_session"): return _result("stale")
	var sources: Array[Dictionary] = []
	if not ticket.request.has("area"):
		for key: String in view.bindings:
			var binding: Dictionary = view.bindings[key]
			var record: Dictionary = binding.record
			if record.type != "flat" or not record.has("texture"): continue
			sources.append({"id":key,"archive":int(record.texture.archive),"record":int(record.texture.record),"position":binding.transform.origin})
	return {"ok":true,"session":view.activation_session,"sources":sources}

## A one-time AV read at covered entry. These are original placed RDB anchors
## and radii, independent of surface materials, audio and gameplay visibility.
func dungeon_light_sources(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	if not view.has("activation_session") or ticket.request.has("area"): return _result("stale")
	var lights: Array[Dictionary] = []
	var fixtures: Array[Dictionary] = []
	# The actor envelope alone need not enclose every modded model or flat.
	# Keep both the envelope and fixtures in authored metres under the light root.
	var environment := _environment_facts(view)
	var extent: AABB = environment.get("bounds",AABB())
	extent.position -= layout_offset(ticket)
	for id: String in view.bindings:
		var binding: Dictionary = view.bindings[id]
		var record: Dictionary = binding.record
		var anchor: Vector3 = binding.transform.origin
		extent = extent.expand(anchor)
		if binding.has("bounds"): extent = extent.merge(binding.bounds)
		if record.type == "light":
			lights.append({"id":id,"placement":binding.identity.placement,"position":anchor,"radius_metres":float(record.radius)*Frame.CLASSIC_METRES})
		elif record.type == "flat" and record.has("texture"):
			fixtures.append({"id":id,"placement":binding.identity.placement,"position":anchor,"archive":int(record.texture.archive),"record":int(record.texture.record)})
	return {"ok":true,"session":view.activation_session,"lights":lights,"fixtures":fixtures,
		"extent":extent if environment.ok else AABB()}

func treasure_source(ticket: Dictionary, id: String) -> Dictionary:
	var view := _view(ticket)
	return {"ok":true,"source":view.treasure[id].duplicate(true)} if view.get("treasure",{}).has(id) else _result("missing_treasure_source")

func marker_candidate(ticket: Dictionary, route: String, index := 0) -> Dictionary:
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	if ticket.request.has("arrival") and route != ticket.request.arrival.route: return _result("route_mismatch","Original named/opening/general route intent cannot be retargeted.")
	var markers: RefCounted = _prepared_markers if _prepared.get("ticket") == ticket else _markers
	if markers == null: return preload("res://scripts/loc/dungeon_markers.gd").failed("missing_route","No qualified arrival declarations for this effective layout.",route)
	var selected: Dictionary = markers.candidate(route,index)
	selected.ticket = ticket.duplicate(true)
	selected.activation_session = view.get("activation_session","")
	selected.layout_version = view.layout_version
	selected.geometry_version = view.geometry_version
	selected.context_version = view.get("context_version","")
	selected.geometry_ready = view.geometry_ready
	selected.context_ready = view.get("context_ready",false)
	selected.owner_state_ready = false
	selected.unknown_action_owner_ready = view.get("unknown_action_owner_ready",false)
	selected.pending_unknown_action_count = view.get("pending_unknown_action_bindings",[]).size()
	selected.action_axis_owner_ready = view.get("action_axis_owner_ready",false)
	selected.pending_action_axis_count = view.get("pending_action_axis_bindings",[]).size()
	selected.native_restore_ready = false
	selected.route_intent_bound = ticket.request.has("arrival")
	selected.events = []
	if selected.ok:
		selected.desired_context = {"space":{"kind":"dungeon","layout":view.layout.duplicate(true)},"doorway_side":"marker"}
		selected.placement_policy = selected.get("placement_policy",view.get("placement_policy",{})).duplicate(true)
		selected.marker.layout_version = view.layout_version
		selected.marker.marker_version = view.marker_version
	selected.handoff_id = Hash.digest({"ticket":ticket,"activation_session":selected.activation_session,"route":route,"index":index,"marker":selected.get("marker",{}),"return":selected.get("return",{})})
	return selected

func _marker_handoff_current(ticket: Dictionary, route: String, index: int, handoff_id: String) -> bool:
	return marker_candidate(ticket,route,index).get("handoff_id","") == handoff_id

## WORLD chooses the ordered index; LOC never advances to a backup itself.
## Controlled providers qualify this boundary until real WORLD/MOVE arrive.
func check_marker_candidate(ticket: Dictionary, route: String, index: int, access: Callable, placement: Callable) -> Dictionary:
	var selected := marker_candidate(ticket,route,index)
	if selected.get("kind") in ["stale","route_mismatch"]: return selected
	if not selected.get("route_intent_bound",false): return _result("route_intent_pending","Inspection preparation has no original WORLD/CORE arrival intent; placement handoff is unavailable.")
	if not access.is_valid(): return _result("access_provider_unavailable","Access must be rechecked for each authored candidate.")
	var access_result: Variant = access.call(selected.duplicate(true))
	if not _marker_handoff_current(ticket,route,index,selected.handoff_id): return _result("stale")
	if not access_result is Dictionary or not access_result.get("ok",false) or access_result.get("handoff_id") != selected.handoff_id: return _result("access_rejected","Route authorization failed, changed scope or was revoked.")
	if not selected.get("ok",false): return selected
	if not selected.context_ready:
		selected.kind = "context_pending"
		return selected
	if not placement.is_valid():
		selected.kind = "placement_provider_unavailable"
		selected.placement_validated = false
		return selected
	var checked: Variant = placement.call(selected.duplicate(true))
	if not _marker_handoff_current(ticket,route,index,selected.handoff_id): return _result("stale")
	if not checked is Dictionary or checked.get("handoff_id") != selected.handoff_id or checked.get("marker") != selected.marker or checked.get("frame") != Frame.FRAME: return _result("invalid_placement_result","MOVE result must retain exact operation/route/candidate identity and frame.")
	if checked.get("kind") not in ["exact","corrected","rejected","pending"]: return _result("invalid_placement_result","Explicit MOVE outcome required.")
	if checked.kind in ["exact","corrected"]:
		if not checked.get("position") is Vector3 or not Frame.bounded(checked.position) or not checked.get("forward") is Vector3 or not checked.forward.is_finite() or absf(checked.forward.length()-1.0) > 0.000001: return _result("invalid_placement_result","Finite MOVE actor pose and unit facing required.")
		if checked.kind == "corrected" and (not checked.get("provenance") is Dictionary or checked.provenance.is_empty()): return _result("invalid_placement_result","MOVE-owned correction provenance required.")
	var rechecked: Variant = access.call(selected.duplicate(true))
	if not _marker_handoff_current(ticket,route,index,selected.handoff_id): return _result("stale")
	if not rechecked is Dictionary or not rechecked.get("ok",false) or rechecked.get("handoff_id") != selected.handoff_id: return _result("access_rejected","Route authorization revoked or changed scope during placement.")
	selected.placement = checked.duplicate(true)
	selected.placement_validated = checked.kind in ["exact","corrected"]
	selected.kind = "placement_"+checked.kind
	# The provider alone owns active shape/support/correction validation. No actor
	# pose, WORLD state, entry effect or SAVE readiness is committed by this API.
	return selected

## Borrowed physics query surface, valid only for the current synchronous query.
## MOVE must recheck the marker handoff after every external callback.
func placement_space(ticket: Dictionary) -> PhysicsDirectSpaceState3D:
	if _view(ticket).is_empty(): return null
	var viewport: Viewport = _prepared_viewport if _prepared.get("ticket") == ticket else get_viewport()
	return viewport.find_world_3d().direct_space_state

## MOVE's hot actor check needs activation and the same borrowed query space,
## without cloning the complete entry/readiness record or resolving LOC twice.
func actor_space(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	var viewport: Viewport = _prepared_viewport if _prepared.get("ticket") == ticket else get_viewport()
	return {"ok":true,"activated":view.has("activation_session"),"collision_ready":true,"space":viewport.find_world_3d().direct_space_state}

## Pure MOVE admission preparation. Borrowed space and dry-media facts share
## exactly this live view; consumers release them before any external handoff.
func actor_motion_context(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	var viewport: Viewport = _prepared_viewport if _prepared.get("ticket") == ticket else get_viewport()
	return {"ok":true,"activated":view.has("activation_session"),"collision_ready":true,"space":viewport.find_world_3d().direct_space_state,"environment":_environment_facts(view)}

## Current activation only; passive targets do not need the detached layout or
## a physics-space handle. Resolve the same fences on every invocation.
func activation_current(ticket: Dictionary) -> bool:
	return _view(ticket).has("activation_session")

## Mechanism liveness needs the current activation scope, not an entry packet.
## This is a point read; no scope proof survives an external callback.
func activation_scope(ticket: Dictionary) -> String:
	return _view(ticket).get("activation_session","")

## The staged viewport and the parked rollback root retain independent
## transforms. Authored declarations, indices and shape IDs never move.
func layout_offset(ticket: Dictionary) -> Vector3:
	if is_instance_valid(_prepared_root) and _prepared.get("ticket") == ticket: return _prepared_root.position
	if is_instance_valid(_live) and _committed.get("ticket") == ticket: return _live.position
	return Vector3.ZERO

func area_root(ticket: Dictionary) -> Node3D:
	if _prepared.get("ticket") == ticket: return _prepared_root
	if _committed.get("ticket") == ticket: return _live
	return null

func terrain_options(ticket: Dictionary) -> Dictionary:
	var root := area_root(ticket)
	if not is_instance_valid(root): return {}
	var runtime := _prepared_map_runtime if root == _prepared_root else _map_runtime
	return runtime.get("terrain_art",{})

func terrain_owner(ticket: Dictionary) -> RefCounted:
	var root := area_root(ticket)
	if not is_instance_valid(root) or not root.has_meta("terrain_owner"): return null
	return root.get_meta("terrain_owner").get_ref()

## Retire precisely the temporary retaining walls, only in the prepared
## destination with the qualified matching landscape. Never relax registered().
func open_perimeter(ticket: Dictionary, coverage: RefCounted, home: Vector2i) -> bool:
	if terrain_owner(ticket) != coverage or not coverage.usable(home) or not registered(ticket): return false
	var runtime := _prepared_map_runtime if area_root(ticket) == _prepared_root else _map_runtime
	var body: StaticBody3D = runtime.get("perimeter")
	if not is_instance_valid(body) or body.get_parent() != area_root(ticket) or body not in runtime.collision: return false
	runtime.collision.erase(body)
	runtime.erase("perimeter")
	body.free()
	return registered(ticket)

func _terrain_contact(ticket: Dictionary, hit: Dictionary) -> Dictionary:
	var owner := terrain_owner(ticket)
	return owner.contact(hit) if owner != null else {}

func registration_failure(ticket: Dictionary) -> String:
	var root := area_root(ticket)
	if is_instance_valid(root) and root.is_inside_tree():
		var runtime := _prepared_map_runtime if root == _prepared_root else _map_runtime
		if runtime.has("people"):
			var status: Dictionary = runtime.people.fixture_status(root,root.get_world_3d().space)
			if not status.ok: return status.reason
	return "Host collision unavailable."

func registered(ticket: Dictionary) -> bool:
	var root := area_root(ticket)
	if not is_instance_valid(root) or not root.is_inside_tree(): return false
	var space := root.get_world_3d().space
	var runtime := _prepared_map_runtime if root == _prepared_root else _map_runtime
	if not runtime.has("collision") or runtime.collision.is_empty(): return false
	var mechanisms: Node = runtime.mechanisms
	if not is_instance_valid(mechanisms) or mechanisms.get_parent() != root or mechanisms.ticket != ticket: return false
	var checked := 0
	if runtime.has("people") and not runtime.people.registered(root,space): return false
	for body: StaticBody3D in runtime.collision:
		if not is_instance_valid(body) or not root.is_ancestor_of(body) or PhysicsServer3D.body_get_space(body.get_rid()) != space or PhysicsServer3D.body_get_shape_count(body.get_rid()) < 1: return false
		if mechanisms.colliders.has(body.get_instance_id()):
			if not mechanisms.registered_body(ticket,body): return false
			checked += 1
		elif body.collision_layer == 0: return false
	if checked != mechanisms._states.size(): return false
	# Only dungeon placements retain this list. Exterior before_step must
	# never traverse the entire compound shape inventory each physics tick.
	for shape: CollisionShape3D in runtime.required_shapes:
		if not is_instance_valid(shape) or shape.disabled or shape.shape == null or not root.is_ancestor_of(shape): return false
	return true

func frame_current(ticket: Dictionary, expected: Vector3) -> bool:
	return is_instance_valid(_live) and _live.is_inside_tree() and _live.transform == Transform3D(Basis.IDENTITY,expected) and _committed.get("ticket") == ticket and _suspended.is_empty() and geometry_context(ticket).get("collision_ready",false)

func prepare_offset(ticket: Dictionary, offset: Vector3) -> bool:
	if core == null or not core.world.crossing.owns_layout(ticket) or not Frame.origin_bounded(offset) or _prepared.get("ticket") != ticket: return false
	_translate_root(_prepared_root,offset)
	return registered(ticket)

func set_layout_offset(offset: Vector3) -> void:
	_translate_root(_live,offset)

func _translate_root(root: Node3D, offset: Vector3) -> void:
	root.position = offset
	root.force_update_transform()
	# Static bodies can otherwise reach the physics server one frame late.
	# Flush existing nodes, never reparent or reconstruct collision resources.
	for body: CollisionObject3D in root.find_children("*","CollisionObject3D",true,false):
		body.force_update_transform()
	root.reset_physics_interpolation()

## Static authored environmental qualification, separate from collision. The
## general WORLD/water providers are not inferred from a ready floor or texture.
func actor_environment(ticket: Dictionary) -> Dictionary:
	var view := _view(ticket)
	var environment: Dictionary = view.get("actor_environment",{})
	if environment.is_empty(): return _result("actor_environment_unavailable")
	var low: Array = environment.bounds.minimum
	var high: Array = environment.bounds.maximum
	var minimum := Vector3(low[0],low[1],low[2])
	var maximum := Vector3(high[0],high[1],high[2])
	var result := {"ok":true,"ticket":ticket.duplicate(true),"water":environment.water,"bounds":AABB(minimum+layout_offset(view.ticket),maximum-minimum),"provenance":environment.provenance.duplicate(true)}
	if environment.has("volumes"): result.volumes = environment.volumes.duplicate()
	return result

## Narrow current facts for movement. No copied ticket/provenance on a hot point
## read; the exact same LOC view fences still apply to every invocation.
func actor_environment_facts(ticket: Dictionary) -> Dictionary:
	return _environment_facts(_view(ticket))

func _environment_facts(view: Dictionary) -> Dictionary:
	var environment: Dictionary = view.get("actor_environment",{})
	if environment.is_empty(): return _result("actor_environment_unavailable")
	var low: Array = environment.bounds.minimum; var high: Array = environment.bounds.maximum
	var minimum := Vector3(low[0],low[1],low[2]); var maximum := Vector3(high[0],high[1],high[2])
	var result := {"ok":true,"water":environment.water,"bounds":AABB(minimum+layout_offset(view.ticket),maximum-minimum)}
	if environment.has("volumes"): result.volumes = environment.volumes.duplicate()
	return result

func geometry_ray(ticket: Dictionary, from: Vector3, to: Vector3, excluded: Array[RID] = []) -> Dictionary:
	# The stock pure composition needs the collision fence, not a detached full
	# layout/readiness packet for every ray. Custom readiness dispatch remains.
	var current := geometry_context(ticket) if prepared_actor_queries() else readiness(ticket)
	if not current.ok: return current
	if not Frame.bounded(from) or not Frame.bounded(to): return _result("unsupported_geometry","Query outside qualified local precision extent.")
	var query := PhysicsRayQueryParameters3D.create(from,to)
	query.exclude = excluded
	var viewport: Viewport = _prepared_viewport if _prepared.get("ticket") == ticket else get_viewport()
	var hit := viewport.find_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return {"ok":true,"found":false,"ticket":ticket.duplicate(true)}
	if hit.collider.has_meta("terrain_pixel"):
		var ground := _terrain_contact(ticket,hit)
		if ground.is_empty(): return _result("foreign_geometry")
		return {"ok":true,"found":true,"position":hit.position,"normal":hit.normal,"terrain":ground,
			"distance":from.distance_to(hit.position),"ticket":ticket.duplicate(true)}
	var key := _hit_record(hit.collider,hit.shape)
	var view := _view(ticket)
	var root: Node3D = _prepared_root if _prepared.get("ticket") == ticket else _live
	if hit.collider.has_meta("exterior_area") and self == core.world._assembly():
		var area: Dictionary = core.world.residency.contact(ticket,hit)
		if not area.is_empty():
			return area.merged({"ok":true,"found":true,"position":hit.position,"normal":hit.normal,
				"face":int(hit.get("face_index",-1)),"ticket":ticket.duplicate(true),"distance":from.distance_to(hit.position)})
	if not root.is_ancestor_of(hit.collider) or not view.bindings.has(key): return _result("foreign_geometry","Query hit geometry outside this assembly.")
	var result := {"ok":true,"found":true,"position":hit.position,"normal":hit.normal,"record":view.bindings[key].identity.duplicate(true),"face":int(hit.get("face_index",-1)),"ticket":ticket.duplicate(true)}
	if hit.collider.has_meta("rmb_floor"):
		var landscape := terrain_owner(ticket)
		if landscape != null:
			var ground: Dictionary = landscape.floor_contact(hit)
			if ground.is_empty(): return _result("foreign_geometry")
			result.surface = ground.surface
	return result

func automap_ray(ticket: Dictionary, from: Vector3, to: Vector3, excluded: Array[RID]) -> Dictionary:
	var hit := geometry_ray(ticket,from,to,excluded)
	if not hit.get("found",false): return hit
	if hit.has("exterior_area") or hit.has("terrain"): return {"ok":false}
	var pose := automap_transform(ticket,record_key(hit.record.placement,hit.record.record))
	if not pose.ok: return {"ok":false}
	hit.local_position = pose.transform.affine_inverse()*hit.position
	return hit

## Pure same-call map rays. Custom/derived point providers keep ordinary order
## and dispatch unless they explicitly implement this complete batch contract.
func prepared_automap_queries() -> bool:
	return prepared_actor_queries() and get_script().resource_path in ["res://scripts/loc/dungeon_assembly.gd","res://scripts/loc/location_assembly.gd"]
func automap_query_batch(ticket: Dictionary, requests: Array, excluded: Array[RID]) -> Dictionary:
	if requests.size() > 128: return _result("unsupported_geometry","Bounded map ray packet required.")
	for request: Variant in requests:
		if not request is Dictionary or not request.get("from") is Vector3 or not request.get("to") is Vector3 or typeof(request.get("map")) != TYPE_BOOL or not Frame.bounded(request.from) or not Frame.bounded(request.to): return _result("unsupported_geometry","Finite map ray endpoints required.")
	if not prepared_automap_queries():
		var ordinary := []
		for request: Dictionary in requests:
			var hit: Dictionary = (automap_ray(ticket,request.from,request.to,excluded) if request.map else geometry_ray(ticket,request.from,request.to,excluded)).duplicate(true)
			hit.erase("ticket"); ordinary.append(hit)
		return {"ok":true,"hits":ordinary}
	var view := _view(ticket)
	if view.is_empty(): return _result("stale")
	var prepared: bool = _prepared.get("ticket") == ticket
	var viewport: Viewport = _prepared_viewport if prepared else get_viewport()
	var root: Node3D = _prepared_root if prepared else _live
	if not is_instance_valid(root): return _result("stale")
	var runtime: Dictionary = _prepared_map_runtime if prepared else _map_runtime
	var space := viewport.find_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new(); query.exclude = excluded
	var hits := []
	for request: Dictionary in requests:
		query.from = request.from; query.to = request.to
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty(): hits.append({"ok":true,"found":false}); continue
		var key := _hit_record(hit.collider,hit.shape)
		if not root.is_ancestor_of(hit.collider) or not view.bindings.has(key):
			hits.append(_result("foreign_geometry","Query hit geometry outside this assembly.")); continue
		var result := {"ok":true,"found":true,"position":hit.position,"normal":hit.normal,"record":view.bindings[key].identity.duplicate(true),"face":int(hit.get("face_index",-1))}
		if request.map:
			var reference: WeakRef = runtime.sources.get(key,{}).get("node")
			var node: Node3D = reference.get_ref() if reference != null else null
			if not is_instance_valid(node): hits.append({"ok":false}); continue
			result.local_position = node.global_transform.affine_inverse()*hit.position
		hits.append(result)
	# No native ray or transform read above dispatches a provider callback.
	if _view(ticket).is_empty(): return _result("stale")
	return {"ok":true,"hits":hits}

## LOC owner-to-owner preparation, once per layout incarnation. Never a UI query.
## Prototypes are shared immutable resources; no actors/actions are instantiated.
func automap_sources(ticket: Dictionary) -> Dictionary:
	var current := _view(ticket)
	if current.is_empty(): return {"ok":false,"kind":"stale"}
	var sources := {}
	var runtime: Dictionary = _prepared_map_runtime if _prepared.get("ticket") == ticket else _map_runtime
	for key: String in current.bindings:
		var b: Dictionary = current.bindings[key]
		if not runtime.sources.has(key): continue
		var node: Node3D = runtime.sources[key].node.get_ref()
		if not is_instance_valid(node): return {"ok":false,"kind":"stale"}
		var visuals: Array[Node] = node.find_children("*","MeshInstance3D",true,false)
		var material: Material = visuals[0].get_active_material(0) if not visuals.is_empty() else null
		var prototype: Dictionary = runtime.sources[key].prototype
		sources[key] = {"identity":b.identity.duplicate(true),"transform":b.transform,"prototype":prototype,"material":material,
			"discovery_unit":_discovery_unit(b,prototype)}
	var markers: RefCounted = _prepared_markers if _prepared.get("ticket") == ticket else _markers
	return {"ok":true,"sources":sources,"cells":runtime.cells,"start_cell":markers.automap_start() if markers != null else null,
		"version":current.layout_version,"classic_grid":current.get("classic_grid",false)}

# DFU builds separate renderers for uncombined dungeon models. A classic
# room kit can span multiple storeys, so its original planes stay distinct.
static func _discovery_unit(binding: Dictionary, prototype: Dictionary) -> String:
	var tags: Dictionary = binding.record.get("door_metadata",{})
	if prototype.kind != "classic" or tags.get("classification") != "dfu-rdb-door-tags-v1" or binding.attack_handling != "static-impact" or binding.solidity != "solid":
		return "triangles"
	var size: Vector3 = prototype.bounds.size
	var edge := preload("res://scripts/loc/automap_index.gd").EDGE_M
	if maxf(size.x,size.z) <= edge and (size.y <= edge or tags.description == "CLM"):
		return "model"
	return "planes"

## A point read follows the actual moving node; no full projection per frame.
func automap_transform(ticket: Dictionary, key: String) -> Dictionary:
	var current := _view(ticket)
	if current.is_empty() or not current.bindings.has(key): return {"ok":false}
	var runtime: Dictionary = _prepared_map_runtime if _prepared.get("ticket") == ticket else _map_runtime
	if not runtime.sources.has(key): return {"ok":false}
	var node: Node3D = runtime.sources[key].node.get_ref()
	return {"ok":true,"transform":node.global_transform} if is_instance_valid(node) else {"ok":false}

func automap_revision(ticket: Dictionary) -> int:
	var owner := mechanism_owner(ticket)
	return owner.map_revision() if owner != null else 0

## Display reads only committed motion. Discovery's map_revision() also tests
## collision replacement and may advance the geometry cursor during the check.
func automap_pose_revision(ticket: Dictionary) -> int:
	if get_script().resource_path not in ["res://scripts/loc/dungeon_assembly.gd","res://scripts/loc/location_assembly.gd"]: return -1
	var owner := mechanism_owner(ticket)
	return owner.geometry_revision if owner != null else 0

## Current imported collision is explicitly solid LOC geometry. Door candidates
## are not guessed to be an operating MOVE-021 door. A qualified dynamic owner
## must supply its separate door/interaction classification when integrated.
func attack_surface(ticket: Dictionary, hit: Dictionary) -> Dictionary:
	var mechanisms := mechanism_owner(ticket)
	if mechanisms != null:
		var dynamic: Dictionary = mechanisms.classification(hit)
		if not dynamic.is_empty(): return dynamic
	var view := _view(ticket)
	if view.is_empty() or not is_instance_valid(hit.get("collider")) or not hit.get("collider") is StaticBody3D: return _result("foreign_attack_geometry")
	if hit.collider.has_meta("terrain_pixel"):
		var terrain := _terrain_contact(ticket,hit)
		if terrain.is_empty(): return _result("foreign_attack_geometry")
		return {"ok":true,"kind":"solid","handling":"static-impact","targetable":true,
			"id":"surface-"+Hash.digest([view.layout_version,hit.collider.get_meta("terrain_pixel"),terrain.surface]),"terrain":terrain}
	var key := _hit_record(hit.collider,int(hit.get("shape",-1)))
	var root: Node3D = _prepared_root if _prepared.get("ticket") == ticket else _live
	if hit.collider.has_meta("exterior_area") and self == core.world._assembly():
		var area: Dictionary = core.world.residency.contact(ticket,hit)
		if not area.is_empty():
			return {"ok":true,"id":"surface-"+Hash.digest(area.record),"kind":"solid","targetable":true,"handling":"static-impact","record":area.record}
	if root == null or not root.is_ancestor_of(hit.collider) or not view.bindings.has(key): return _result("foreign_attack_geometry")
	return {"ok":true,"id":"surface-"+Hash.digest([view.layout_version,key]),"kind":"solid","targetable":true,"handling":view.bindings[key].get("attack_handling","owner-required"),"record":view.bindings[key].identity.duplicate(true)}

## Narrow synchronous physical-surface projection. No catalog copies or actor writes.
## Narrow current collision identity for MOVE. No full geometry projection/copy.
## Stationary mechanisms qualify only at their actual current pose; starting
## motion immediately invalidates a grip. NPC/foreign/non-solid hits fail closed.
func climb_surface(ticket: Dictionary, hit: Dictionary) -> Dictionary:
	var prepared := _climb_surface_binding(ticket,hit)
	return _climb_surface_identity(prepared) if prepared.ok else {"ok":false}

## Current source/body/shape admission, without preparing a fingerprint for a
## contact that may not exist. Only the pure stock mesh query can defer that work.
func _climb_surface_binding(ticket: Dictionary, hit: Dictionary) -> Dictionary:
	var current := _view(ticket)
	var body: Variant = hit.get("collider")
	if current.is_empty() or not is_instance_valid(body) or not body is StaticBody3D or body.collision_layer == 0: return {"ok":false}
	if typeof(hit.get("shape")) != TYPE_INT or hit.shape < 0 or hit.shape >= PhysicsServer3D.body_get_shape_count(body.get_rid()): return {"ok":false}
	var key := _hit_record(body,int(hit.get("shape",-1)))
	var root: Node3D = _prepared_root if _prepared.get("ticket") == ticket else _live
	if root == null or not root.is_ancestor_of(body) or not current.bindings.has(key): return {"ok":false}
	var mechanisms := mechanism_owner(ticket)
	if mechanisms != null and mechanisms.colliders.has(body.get_instance_id()):
		var state: Dictionary = mechanisms._states[mechanisms.colliders[body.get_instance_id()]]
		if not state.motion.is_empty(): return {"ok":false}
	var binding: Dictionary = current.bindings[key]
	var collision: Object = body.shape_owner_get_owner(body.shape_find_owner(int(hit.get("shape",-1))))
	if not collision is CollisionShape3D or collision.disabled or collision.shape == null or collision.shape.get_instance_id() != binding.get("geometry_probe",{}).get("immutable_shape") or not collision.shape.get_meta("climb_pristine",false): return {"ok":false}
	return {"ok":true,"binding":binding,"collision":collision,"root":root}

func _climb_surface_identity(prepared: Dictionary) -> Dictionary:
	var binding: Dictionary = prepared.binding
	# Recompose from child transforms to avoid roundoff in a durable hash.
	var node: Node3D = prepared.collision
	var pose := node.transform
	node = node.get_parent_node_3d()
	while node != null and node != prepared.root:
		pose = node.transform*pose
		node = node.get_parent_node_3d()
	return {"ok":true,"record":binding.identity.duplicate(true),"definition":Hash.digest([binding.identity,preload("res://scripts/loc/mechanisms.gd").resource_identity(binding.get("geometry_provenance",{})),pose])}

func climb_contact(ticket: Dictionary, hit: Dictionary, center: Vector3, radius: float, wall_y: float) -> Dictionary:
	if prepared_actor_queries():
		var prepared := _climb_surface_binding(ticket,hit)
		if not prepared.ok: return {}
		var index: RefCounted = prepared.collision.get_meta("climb_mesh",null)
		if index == null: return {}
		var script: Script = index.get_script()
		if script != null and script.resource_path == "res://scripts/loc/climb_mesh.gd":
			# A grant belongs to this placed collision, never the shared mesh.
			var connector: CollisionShape3D = null
			if hit.get("climb_entry",false) and prepared.collision.has_meta("ground_connector"):
				connector = prepared.collision
			var contact: Dictionary = index.nearest(center,radius,prepared.collision.global_transform,wall_y,connector)
			if not contact.is_empty():
				var identity := _climb_surface_identity(prepared)
				contact.record = identity.record; contact.definition = identity.definition
			return contact
		# An alternate mesh provider may perform callbacks. Preserve its original
		# public surface dispatch and identity-before-query ordering below.
	var identity := climb_surface(ticket,hit)
	if not identity.ok: return {}
	var body: StaticBody3D = hit.collider
	var collision: CollisionShape3D = body.shape_owner_get_owner(body.shape_find_owner(int(hit.shape)))
	var index: RefCounted = collision.get_meta("climb_mesh",null)
	if index == null: return {}
	var contact: Dictionary = index.nearest(center,radius,collision.global_transform,wall_y)
	if not contact.is_empty(): contact.record = identity.record; contact.definition = identity.definition
	return contact

func ground_surface(ticket: Dictionary, hit: Dictionary) -> bool:
	if not is_instance_valid(hit.get("collider")) or not hit.get("collider") is StaticBody3D: return false
	if typeof(hit.get("shape")) != TYPE_INT or typeof(hit.get("face_index",-1)) != TYPE_INT or not hit.get("position") is Vector3 or not hit.get("normal") is Vector3: return false
	var body: StaticBody3D = hit.collider
	if hit.get("rid") != body.get_rid(): return false
	var shape_index: int = hit.get("shape",-1)
	if shape_index < 0 or shape_index >= PhysicsServer3D.body_get_shape_count(body.get_rid()): return false
	var shape_owner: Object = body.shape_owner_get_owner(body.shape_find_owner(shape_index))
	# Most floors have no connector grant. Reject those before resolving the
	# complete current layout; positive grants still check every existing fence.
	if not shape_owner is CollisionShape3D or not shape_owner.has_meta("ground_connector"): return false
	var current := _view(ticket)
	if current.is_empty() or not current.bindings.has(str(shape_owner.get_meta("scoped_record",""))): return false
	var root: Node3D = _prepared_root if _prepared.get("ticket") == ticket else _live
	if root == null or not root.is_ancestor_of(body): return false
	return preload("res://scripts/data/steep_connector_policy.gd").permits(shape_owner,int(hit.get("face_index",-1)),hit.get("normal",Vector3.ZERO),hit.get("position",Vector3.INF),root.position)

## Both support types require the original collision owner. A StaticBody3D
## alone is insufficient evidence for either type.
func corpse_support(ticket: Dictionary, contact: Dictionary) -> Dictionary:
	var body: Object = instance_from_id(int(contact.get("collider_id",0)))
	if not body is StaticBody3D: return _result("corpse_moving_support_unavailable")
	if _view(ticket).is_empty() or contact.get("rid") != body.get_rid() or not area_root(ticket).is_ancestor_of(body): return _result("corpse_foreign_support")
	if body.has_meta("terrain_pixel"): return _result("corpse_terrain_owner_required")
	var surface := attack_surface(ticket,{"collider":body,"shape":int(contact.get("shape",-1))})
	if not surface.ok: return _result("corpse_foreign_support")
	if surface.get("handling") == "mechanism" and contact.get("shape") == 0 and contact.get("normal",Vector3.ZERO).y > 0.0:
		var owner := mechanism_owner(ticket)
		var key: String = owner.key_for(body)
		var support := {"ok":true,"record":surface.record,"ticket":ticket.duplicate(true),"policy":"source-lift-v1",
			"member":key,"definition":owner._states[key].definition,"visit":owner.visit()}
		if owner.corpse_frame(ticket,support).get("body") == body: return support
	if surface.get("handling") != "static-impact": return _result("corpse_moving_support_unavailable")
	return {"ok":true,"record":surface.record.duplicate(true),"ticket":ticket.duplicate(true),"policy":"original-static-geometry-v1"}

## MOVE consumes only water at this point. An empty qualified column set
## proves absence without preparing area, ticket and event projections.
## Use the full query for any authored water or unproved environment.
func movement_water(ticket: Dictionary, frame: String, position: Vector3, excluded: Array[RID]) -> Dictionary:
	if prepared_actor_queries() and frame == Frame.FRAME and Frame.bounded(position):
		if _view(ticket).is_empty(): return _result("stale")
		var owner := terrain_owner(ticket)
		if owner != null:
			# _view validated the exact layout and the dry floor stencil is
			# invariant throughout this assignment. Physical admission still
			# checks the registered ground every step, including while held.
			return owner.water(position,true)
		var environment := _prepared_environment if _prepared.get("ticket") == ticket else _environment
		if environment != null and environment.get_script() == preload("res://scripts/loc/dungeon_environment.gd") and environment._qualified and environment._water.is_empty():
			return {"ok":true,"water":{}}
	return spatial_context(ticket,frame,position,excluded)

func spatial_context(ticket: Dictionary, frame: String, position: Vector3, excluded: Array[RID] = []) -> Dictionary:
	var current: Dictionary
	if prepared_actor_queries():
		var view := _view(ticket)
		if view.is_empty(): return _result("stale")
		current = {"ok":true,"environment_version":view.get("environment_version","")}
	else: current = readiness(ticket)
	if not current.ok: return current
	if frame != Frame.FRAME: return _result("invalid_frame","Checked local dungeon frame required.")
	var owner := terrain_owner(ticket)
	if owner != null:
		var column: Dictionary = owner.water(position)
		if not column.ok: return column
		return column.merged({"ticket":ticket.duplicate(true),"context_version":_view(ticket).context_version,
			"environment_version":current.environment_version,"pose_authoritative":false,"contact_committed":false,"events":[]})
	var environment: RefCounted = _prepared_environment if _prepared.get("ticket") == ticket else _environment
	if environment == null: return _result("unsupported_context","No qualified environmental extents for this layout.")
	var offset := layout_offset(ticket)
	var result: Dictionary = environment.query(position-offset,func(from: Vector3,to: Vector3): return geometry_ray(ticket,from+offset,to+offset,excluded))
	if result.ok and not result.water.is_empty():
		result.water.surface += offset.y
		for corner: Array in result.water.bounds:
			for axis in 3: corner[axis] += offset[axis]
	var latest := _view(ticket)
	if latest.is_empty(): return _result("stale")
	result.ticket = ticket.duplicate(true)
	result.context_version = latest.context_version
	result.environment_version = current.environment_version
	result.pose_authoritative = false
	result.contact_committed = false
	result.events = []
	return result

func castle_at(ticket: Dictionary, point: Vector3) -> bool:
	if _environment==null or _environment._areas.is_empty() or _committed.get("ticket")!=ticket: return false
	return _environment.area_use(point-layout_offset(ticket),"castle")

func environment_projection(ticket: Dictionary) -> Dictionary:
	var current := readiness(ticket)
	if not current.ok: return current
	var environment: RefCounted = _prepared_environment if _prepared.get("ticket") == ticket else _environment
	if environment == null: return _result("unsupported_context","No qualified environmental geometry for this layout.")
	var result: Dictionary = environment.projection()
	result.ticket = ticket.duplicate(true)
	result.frame = Frame.FRAME
	result.context_version = current.context_version
	result.environment_version = current.environment_version
	return result

func activate(ticket: Dictionary) -> Dictionary:
	if not _suspended.is_empty(): return _result("busy")
	return _activate(ticket,false)

func activate_provisional(ticket: Dictionary) -> Dictionary:
	if not _suspended.is_empty(): return _result("busy")
	if _live == null or _prepared.get("ticket") != ticket or ticket.request.core_ticket.is_empty() or _committed.activation_session != ticket.request.session:
		return _result("stale","Live same-session source and prepared destination required.")
	return _activate(ticket,true)

func _activate(ticket: Dictionary, provisional: bool) -> Dictionary:
	if not _committed.is_empty() and ticket == _committed.ticket and not _view(ticket).is_empty(): return readiness(ticket)
	if _prepared.is_empty() or ticket != _prepared.ticket or not _current(ticket.request): return _result("stale")
	var scope: String = core.layout_activation_session(ticket.request.core_ticket)
	if scope.is_empty(): return _result("pending","CORE destination initialization has not begun.")
	var prior := _live
	if provisional:
		if scope != _committed.activation_session: return _result("stale")
		_suspended = {"root":prior,"view":_committed,"map":_map_runtime,"environment":_environment,"markers":_markers,"doors":_acoustic_doors}
		_acoustic_doors = {}
	else:
		_release_receipt(_committed.get("ticket",{}))
	if prior != null: remove_child(prior)
	_live = _prepared_root
	_prepared_viewport.remove_child(_live)
	add_child(_live)
	_prepared_viewport.free()
	_prepared_viewport = null
	_prepared_root = null
	_prepared.activation_session = scope
	_prepared.activation_version = Hash.digest([_prepared.layout_version,scope,ticket.serial])
	_committed = _prepared
	_map_runtime = _prepared_map_runtime; _prepared_map_runtime = {}
	_environment = _prepared_environment
	_markers = _prepared_markers
	_prepared_markers = null
	_prepared_map_runtime.clear()
	_prepared_environment = null
	_prepared = {}
	_acoustic_doors.clear()
	var mechanisms := mechanism_owner()
	if mechanisms != null:
		for body: StaticBody3D in mechanisms.acoustic_bodies(): register_acoustic_door(ticket,body)
	if not provisional:
		if prior != null: Geometry.release(prior)
		geometry_committed.emit(ticket.duplicate(true))
	return readiness(ticket)

func finish_provisional(ticket: Dictionary, success: bool) -> Dictionary:
	if _suspended.is_empty() or _committed.get("ticket") != ticket: return _result("stale")
	if success:
		if not _current(ticket.request) or core.layout_activation_session(ticket.request.core_ticket) != _committed.activation_session: return _result("stale")
		if ticket.request.get("area",{}).get("kind") == "exterior" and _suspended.map.has("models"):
			_map_runtime.models = _suspended.map.models
		_release_receipt(_suspended.view.ticket)
		Geometry.release(_suspended.root)
		_suspended.clear()
		geometry_committed.emit(ticket.duplicate(true))
	else:
		_release_receipt(ticket)
		Geometry.release(_live)
		_live = _suspended.root
		_committed = _suspended.view
		_environment = _suspended.environment
		_markers = _suspended.markers
		_map_runtime = _suspended.map
		_acoustic_doors = _suspended.doors
		_suspended.clear()
		add_child(_live)
		var landscape := terrain_owner(_committed.ticket)
		if landscape != null and not landscape.recheck(): return _result("lost_terrain")
	return {"ok":true}

func _release_receipt(ticket: Dictionary) -> void:
	if ticket.is_empty(): return
	var request: Dictionary = ticket.request
	_receipts.erase(Hash.digest([request.requester,request.id]))

func _drop_prepared() -> void:
	_release_receipt(_prepared.get("ticket",{}))
	if _prepared_viewport != null: Geometry.release(_prepared_viewport)
	_prepared_viewport = null
	_prepared_root = null
	_prepared.clear()
	_prepared_environment = null
	_prepared_markers = null
	_prepared_map_runtime.clear()

func operation_terminal(result: Dictionary) -> void:
	if not _suspended.is_empty() and _committed.ticket.request.core_ticket.get("id","") == result.id: finish_provisional(_committed.ticket,false)
	if not _stage.is_empty() and _stage.ticket.request.core_ticket.get("id","") == result.id: _discard("cancelled")
	if not _prepared.is_empty() and _prepared.ticket.request.core_ticket.get("id","") == result.id: _drop_prepared()

func retire_scope(scope: String) -> void:
	if not _suspended.is_empty() and _committed.activation_session == scope: finish_provisional(_committed.ticket,false)
	_enemy_slot_catalog.clear()
	if not _stage.is_empty() and _stage.ticket.request.session == scope and not core.layout_operation_owns(_stage.ticket.request.core_ticket): _discard("cancelled")
	if not _prepared.is_empty() and _prepared.ticket.request.session == scope and not core.layout_operation_owns(_prepared.ticket.request.core_ticket): _drop_prepared()
	if not _committed.is_empty() and _committed.activation_session == scope:
		_acoustic_doors.clear()
		_release_receipt(_committed.ticket)
		if _live != null: Geometry.release(_live)
		_live = null
		_committed.clear()
		_map_runtime.clear()
		_environment = null
		_markers = null

func dispose() -> void:
	if not _suspended.is_empty(): finish_provisional(_committed.ticket,false)
	if not _stage.is_empty(): _discard("cancelled")
	_drop_prepared()
	if _live != null: Geometry.release(_live)
	_live = null
	_committed.clear()
	_map_runtime.clear(); _prepared_map_runtime.clear()
	_environment = null
	_markers = null
	_receipts.clear()

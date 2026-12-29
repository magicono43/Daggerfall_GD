extends RefCounted
## NPC scheduling only. Residents/bodies and actual gameplay facts keep their owners.
const Data = preload("res://scripts/data/npc_relevance.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const CharacterRead = preload("res://scripts/char/runtime_actor_read.gd")
const ActorState = preload("res://scripts/char/actor_state.gd")

## Rebuilt by prepare on membership or owner changes. Keep the hot fields
## typed for both resident scans. Only the next band boundary is mutable.
class Binding:
	var info: Dictionary
	var sensory: Dictionary
	var character: Object
	var band: Dictionary
	var distance_limit: float
	var probe_ns: int
	var full_senses: bool
	var full := true
	var full_updates := false # Always schedule, but still maintain the source band.
	var cadence := 0
	var band_offset := 0
	var probe_offset := 0
	var next_band := 0

var _core: WeakRef
var _sensing: WeakRef
var _scope := ""
var _enabled := false
var _content := -1
var _bindings := {} # Current immutable setup/profile reads, released with residency.
var _prepared := [] # Exact ordered inputs of the last successful preparation.
var _owners := []
var _next_check := 0 # Earliest possible pose work, in eligible ns. Zero forces a scan.
var _ordered := true
var _base := {} # Membership of the immutable interval choice, except removals.
var preparation_passes := 0
var _policies := {}
var _origins := {} # Origin identity is distinct from winner/override values.
var _actors := {} # Actor -> selected policy. Also validates native associations.
var _near := {} # Current hysteresis membership; exit/retirement releases it.
var _probes := {} # Next eligible probe deadline, overwritten; no past samples.
var _wake := {} # One pending observation request per actor, released on settlement.
var _phase_origins := {} # Cadence reference until COMBAT assigns its first phase.
var _packet := {}
var _residents := []
var _scheduled := []
var sample: Variant = null # Opt-in, one interval, supplied and released by the course.
var diagnostics := {} # Latest interval only; never saved.

func _init(core: RefCounted, sensing: RefCounted) -> void:
	_core = weakref(core); _sensing = weakref(sensing)
func fail(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func bind(scope: String, enabled: bool) -> void:
	if scope != _scope: retire()
	_scope = scope; _enabled = enabled
	geometry_changed()
func retire() -> void:
	_scope = ""; _content = -1; _enabled = false
	for d in [_bindings,_policies,_origins,_actors,_near,_probes,_wake,_phase_origins,_packet,diagnostics]: d.clear()
	geometry_changed()
func geometry_changed() -> void:
	_bindings.clear(); _packet.clear(); _residents.clear(); _scheduled.clear()
	_prepared.clear(); _owners.clear(); _base = {}; _next_check = 0
func remove(actor: String) -> void:
	var id: String = str(_actors.get(actor,""))
	for d in [_bindings,_actors,_near,_probes,_wake,_phase_origins]: d.erase(actor)
	if not id.is_empty() and id not in _actors.values(): _policies.erase(id); _origins.erase(id)
	_residents.erase(actor); _scheduled.erase(actor)
	if _base.has(actor):
		_base = _base.duplicate()
		_base.erase(actor)
		_base.make_read_only()
	_prepared.clear(); _next_check = 0
func wake(actor: String) -> void:
	if _enabled: _wake[actor] = true
func observed(actors: Array) -> void:
	for actor: String in actors: _wake.erase(actor)

# Persistent actor IDs survive native reconstruction. Mix even consecutive IDs
# once per binding, using 60 bits so all arithmetic stays in signed int64.
func _phase_key(actor: String) -> int:
	return actor.sha256_text().left(15).hex_to_int()

static func _next_window(elapsed: int, period: int, offset: int) -> int:
	# Strictly after the sampled instant, even across many skipped windows.
	return elapsed+period-(elapsed+offset)%period

## Resolve the same indexed band for scheduling and a read before the first
## ordinary tick (including a cold load). Never advance the latch from a query.
func _source_band(info: Dictionary, policy: Dictionary) -> Dictionary:
	var index := int(policy.fallback_band)
	if policy.source_index and info.context == "dungeon-population":
		var source: Dictionary = _core.get_ref().enemies.placement.assembly.enemy_distance_index(info.layout_ticket,info.slot)
		if not source.ok: return source
		if int(source.index) >= 0 and int(source.index) < policy.bands.size(): index = int(source.index)
	return {"ok":true,"band":policy.bands[index]}

## Full updates for a flight, attack or distant sight do not put the
## observer inside its classic activation band. Only the band owner can.
func stealth_active(actor: String) -> bool:
	if not _enabled: return true
	var binding: Binding = _bindings.get(actor)
	return binding != null and (binding.full or _near.has(actor))

func rest_proximity(scope: String, actor: String, delta: Vector3) -> Dictionary:
	if scope != _scope: return fail("stale_relevance_scope")
	if not _enabled: return {"ok":true,"near":true}
	var binding: Binding = _bindings.get(actor)
	if binding != null:
		return {"ok":true,"near":binding.full or within_band(delta,binding.band,_near.has(actor),binding.distance_limit)}
	var core: RefCounted = _core.get_ref()
	var info: Dictionary = core.enemies.scheduling_actor(scope,actor)
	if not info.ok: return info
	var selected: Dictionary = core.actors.definitions.point_query(Data.DOMAIN,{"archetype":info.archetype})
	if not selected.ok: return selected
	if not selected.bound or selected.value.mode == "always": return {"ok":true,"near":true}
	var source := _source_band(info,selected.value)
	if not source.ok: return source
	return {"ok":true,"near":within_band(delta,source.band,_near.has(actor),float(selected.value.distance_limit))}

func prepare(roster: Array) -> Dictionary:
	var sense: RefCounted = _sensing.get_ref()
	if not _enabled:
		for actor: String in roster:
			var checked: Dictionary = sense._prepare(actor)
			if not checked.ok: return checked
		return {"ok":true}
	var core: RefCounted = _core.get_ref()
	var content: int = core.actors.definitions.content_ticket()
	# Stock request/layout headers are immutable for one incarnation. Removal,
	# geometry, bind and hydration invalidate this order. Admission itself was
	# just checked by sensory_roster, even on the unchanged path.
	var owners := [core.enemies.get_instance_id(),core.actors.get_instance_id(),
		core.actors.definitions.get_instance_id(),core.enemies.placement.get_instance_id() if is_instance_valid(core.enemies.placement) else 0]
	if _content != content or owners != _owners:
		_bindings.clear(); _prepared.clear(); _content = content; _owners = owners
	elif not _prepared.is_empty() and roster == _prepared:
		return {"ok":true}
	_prepared.clear(); _next_check = 0
	preparation_passes += 1
	# A stock point read depends only on the published ticket and archetype.
	# Share its detached result only within this preparation. Per-slot bands,
	# phases, character and sensing admission still belong to each resident.
	var definitions: RefCounted = core.actors.definitions
	var share: bool = core.get_script() == SessionLifecycle and core.actors.get_script() == ActorState \
		and definitions.get_script() == preload("res://scripts/data/definition_registry.gd") \
		and definitions.uses_point_adapter(Data.DOMAIN,Data)
	var selections := {}
	var present := {}
	for actor: String in roster: present[actor] = true
	for actor: String in _bindings.keys():
		if not present.has(actor): remove(actor)
	for actor: String in _actors.keys():
		if not present.has(actor): remove(actor)
	for actor: String in roster:
		if _bindings.has(actor): continue
		var info: Dictionary = core.enemies.scheduling_actor(_scope,actor)
		if not info.ok: return info
		var prepared: Dictionary = sense._prepare(actor)
		if not prepared.ok: return prepared
		var selected: Dictionary = selections.get(info.archetype,{})
		if selected.is_empty():
			selected = core.actors.definitions.point_query(Data.DOMAIN,{"archetype":info.archetype})
			if sample != null: sample.policy_reads += 1
			if not selected.ok: return selected
			if share: selections[info.archetype] = selected
		var binding := Binding.new()
		binding.info = info
		binding.sensory = sense._profiles[actor]
		var stock_character: bool = core.get_script() == SessionLifecycle and core.actors.get_script() == ActorState
		if not stock_character and core.actors.has_method("runtime_read"):
			binding.character = core.actors.runtime_read(_scope,actor)
		if selected.bound:
			var policy: Dictionary = selected.value
			var source := _source_band(info,policy)
			if not source.ok: return source
			binding.cadence = Data.band_interval(policy)
			binding.full = policy.mode == "always"
			if not binding.full:
				binding.band = source.band
				binding.full_updates = info.archetype in policy.get("full_updates",[])
				binding.distance_limit = float(policy.distance_limit)
				binding.probe_ns = int(policy.probe_ns)
				binding.full_senses = binding.sensory.alternate != "none" or binding.sensory.noise_acquisition
				var key := _phase_key(actor)
				binding.band_offset = key % binding.cadence if binding.cadence > 0 else 0
				binding.probe_offset = key % binding.probe_ns
				# Rebuild the derived band date from pre-packet time. A saved
				# probe (including an older aligned date) is already authoritative.
				if binding.cadence > 0 and (_near.has(actor) or _probes.has(actor)):
					binding.next_band = _next_window(sense._elapsed,binding.cadence,binding.band_offset)
			_actors[actor] = selected.profile; _policies[selected.profile] = policy
			_origins[selected.profile] = selected.identity.duplicate(true)
			if not core.combat._states.has(actor) and not _phase_origins.has(actor): _phase_origins[actor] = sense._elapsed
		else:
			_actors.erase(actor); _near.erase(actor); _probes.erase(actor); _phase_origins.erase(actor)
		_bindings[actor] = binding
	for id: String in _policies.keys():
		if id not in _actors.values(): _policies.erase(id); _origins.erase(id)
	_prepared = roster.duplicate()
	_ordered = true
	for i in range(1,roster.size()):
		if roster[i-1] > roster[i]: _ordered = false; break
	return {"ok":true}

func _forced(reconcile := false) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var sense: RefCounted = _sensing.get_ref()
	var result: Dictionary = _wake.duplicate()
	if not reconcile or not _base.has_all(sense._tracks.keys()):
		for actor: String in sense._tracks:
			if reconcile and _base.has(actor): continue
			for track: Dictionary in sense._tracks[actor].values():
				if int(track.remaining) > 0 and not track.destination.is_empty(): result[actor] = true; break
	_collect(result,core.movement,reconcile)
	_collect(result,core.combat,reconcile)
	_collect(result,core.enemy_spells,reconcile)
	if sample != null: sample.forced.append(result.keys())
	return result

func _collect(result: Dictionary, owner: RefCounted, reconcile: bool) -> void:
	if reconcile and owner.has_method("updates_covered_by") and owner.updates_covered_by(_base): return
	for actor: String in owner.required_updates(): result[actor] = true

static func within_band(delta: Vector3, band: Dictionary, retained: bool, limit: float) -> bool:
	var prefix := "retain_" if retained else "enter_"
	# MOVE vectors use engine precision. Match bounds at that precision so an
	# exactly authored boundary is inclusive without adding a gameplay epsilon.
	var radius_squared := Vector2(float(band[prefix+"radius"]),0).length_squared()
	var vertical := Vector2(float(band[prefix+"lower"]),float(band[prefix+"upper"]))
	return delta.length_squared() < Vector3(limit,0,0).length_squared() and Vector2(delta.x,delta.z).length_squared() <= radius_squared and delta.y >= vertical.x and delta.y <= vertical.y

func advance(packet: Dictionary, roster: Array, elapsed: int) -> Dictionary:
	_packet = packet.duplicate(true); _residents = roster.duplicate(); _scheduled.clear()
	_base = {}
	diagnostics = {"residents":roster.size(),"scheduled":0,"near":0,"probes":0,"band_checks":0,
		"due_scans":0,"selection_sorts":0,"preparation_passes":preparation_passes}
	if not _enabled:
		_scheduled = roster.duplicate(); diagnostics.scheduled = roster.size(); return {"ok":true}
	var sense: RefCounted = _sensing.get_ref()
	var context: Dictionary = sense._call("perception_relevance",{"session":_scope})
	if not context.ok: return context
	if not current(_scope,packet) or roster != _residents: return fail("stale_relevance_context")
	if not E.keys(context,["ok","always","provenance"]) or not E.ids(context.always) or not context.provenance is String or context.provenance.is_empty(): return fail("invalid_relevance_context")
	var forced := _forced()
	for actor: String in context.always:
		if actor not in roster: return fail("stale_relevance_actor")
		forced[actor] = true
	var core: RefCounted = _core.get_ref()
	var player := {}; var player_ticket := {}
	# Current MOVE snapshots share a LOC-space read inside this scheduling call.
	# No callbacks can commit actor motion in the pure band/ray loop below.
	var requested := {}
	var due := elapsed >= _next_check
	var next_check := 9223372036854775807
	if due:
		_next_check = 0 # A partial/failed classification cannot certify quiet time.
		diagnostics.due_scans = 1
		for actor: String in roster:
			var binding: Binding = _bindings[actor]
			if binding.full: continue
			if elapsed >= binding.next_band:
				requested[actor] = binding.info.layout_ticket
				continue
			next_check = mini(next_check,binding.next_band)
			if binding.full_updates or _near.has(actor): continue
			var deadline := int(_probes.get(actor,0))
			if elapsed >= deadline and not forced.has(actor):
				requested[actor] = binding.info.layout_ticket
			else:
				next_check = mini(next_check,deadline)
	diagnostics.pose_requests = requested.size()
	var batch: bool = core.enemies.placement.has_method("sensory_poses")
	var poses: Dictionary = core.enemies.placement.sensory_poses(_scope,requested) if batch else {}
	var broad: bool = sense.infighting or not sense._bounded_candidates or sense._candidate_targets != [core.player_actor]
	# Only the stock composition has the narrow CHAR contract. Check the
	# current owner after intervening pose/ray calls and sample at each turn.
	var stock: ActorState = core.actors if core.get_script() == SessionLifecycle and core.actors.get_script() == ActorState else null
	for actor: String in roster:
		var b: Binding = _bindings[actor]
		# Unbound/legacy actors and broader relationships/senses stay conservative.
		if b.full:
			_scheduled.append(actor); continue
		var required := forced.has(actor)
		var conservative := required or broad or b.full_senses or b.full_updates
		# Observe current CHAR restrictions even before the first tactical record.
		# Otherwise a sleeping actor's first cooldown phase could skip a frozen
		# period. Unknown capability extensions take the normal owner path.
		if not required and not b.full_updates:
			if stock != null and stock == core.actors and stock.get_script() == ActorState:
				if not stock.scheduling_voluntary(_scope,actor): conservative = true
			else:
				var flags: int = b.character.encounter_status() if b.character != null else CharacterRead.STALE
				if flags >= 0:
					if (flags&CharacterRead.VOLUNTARY) == 0: conservative = true
				else:
					var status: Dictionary = core.actors.encounter_capabilities(_scope,actor)
					if not status.ok or not status.voluntary: conservative = true
		if not requested.has(actor):
			if conservative or _near.has(actor): _scheduled.append(actor)
			continue
		var ticket: Dictionary = b.info.layout_ticket
		var pose := {}
		var near: bool = _near.has(actor)
		if elapsed >= b.next_band:
			if ticket != player_ticket:
				player = core.placement.sensory_pose(_scope,ticket); player_ticket = ticket
				if not player.ok: return player
			pose = poses[actor] if batch else core.enemies.placement.sensory_pose(_scope,actor,ticket)
			if not pose.ok: return pose
			near = within_band(pose.position-player.position,b.band,near,b.distance_limit)
			if near: _near[actor] = true
			else: _near.erase(actor)
			if b.cadence > 0: b.next_band = _next_window(elapsed,b.cadence,b.band_offset)
			next_check = mini(next_check,b.next_band)
			diagnostics.band_checks += 1
		if near or b.full_updates: _scheduled.append(actor); continue
		var deadline := int(_probes.get(actor,0))
		if conservative or elapsed < deadline:
			# Suppression doesn't pay a probe. A missing/overdue deadline
			# must be reconsidered immediately if the obligation clears.
			# Until the first far probe there is no native band fact either.
			if deadline == 0: b.next_band = 0
			next_check = mini(next_check,deadline)
			if conservative: _scheduled.append(actor)
			continue
		if ticket != player_ticket:
			player = core.placement.sensory_pose(_scope,ticket); player_ticket = ticket
			if not player.ok: return player
		if pose.is_empty(): pose = poses[actor] if batch else core.enemies.placement.sensory_pose(_scope,actor,ticket)
		if not pose.ok: return pose
		var probe := _probe(actor,b.sensory,ticket,pose,player)
		if not probe.ok: return probe
		_probes[actor] = _next_window(elapsed,b.probe_ns,b.probe_offset)
		next_check = mini(next_check,int(_probes[actor]))
		diagnostics.probes += 1
		if sample != null: sample.probes.append(actor)
		if probe.opportunity: _scheduled.append(actor)
	if due: _next_check = next_check
	if not _ordered:
		_scheduled.sort()
		diagnostics.selection_sorts += 1
	for actor: String in _scheduled: _base[actor] = true
	_base.make_read_only()
	diagnostics.near = _near.size(); diagnostics.scheduled = _scheduled.size()
	return {"ok":true}

func _probe(actor: String, sensory: Dictionary, ticket: Dictionary, pose: Dictionary, player: Dictionary) -> Dictionary:
	var distance: float = pose.position.distance_to(player.position)
	# Either visual opportunity needs the same clear path. Only the outer
	# sight-only region needs an angle. Full observation still decides sense.
	var visual_range: bool = distance < float(sensory.stealth_range)
	if not visual_range and distance < float(sensory.sight_range):
		var delta: Vector3 = player.eye-pose.eye
		var angle := rad_to_deg(pose.forward.angle_to(delta)) if delta.length_squared() > 0.000000000001 else 0.0
		visual_range = angle < float(sensory.full_cone_degrees)*0.5
		if sample != null: sample.cones += 1
	if visual_range:
		var skip: Array[RID] = [pose.rid,player.rid]
		var visual: Dictionary = _core.get_ref().enemies.placement.assembly.sensory_path(ticket,pose.eye,player.eye,skip,false)
		if not visual.ok: return visual
		if visual.clear: return {"ok":true,"opportunity":true}
	if distance >= float(sensory.hearing_range): return {"ok":true,"opportunity":false}
	var track: Dictionary = _sensing.get_ref()._tracks.get(actor,{}).get(_core.get_ref().player_actor,{})
	if track.get("prior",false):
		var skip: Array[RID] = [pose.rid,player.rid]
		var hearing: Dictionary = _core.get_ref().enemies.placement.assembly.sensory_path(ticket,pose.eye,player.eye,skip,true)
		if not hearing.ok: return hearing
		if hearing.clear: return {"ok":true,"opportunity":true}
	return {"ok":true,"opportunity":false}

func current(scope: String, packet: Dictionary) -> bool:
	return scope == _scope and packet == _packet and packet == _sensing.get_ref()._last_packet
func residents(scope: String, packet: Dictionary) -> Array:
	return _residents.duplicate() if _enabled and current(scope,packet) else _core.get_ref().enemies.sensory_roster(scope)
func scheduled(scope: String, packet: Dictionary) -> Array:
	if not _enabled or not current(scope,packet): return _core.get_ref().enemies.sensory_roster(scope)
	var result: Array = _scheduled.duplicate()
	# Only the base is sticky. Rebuild additions from live owner facts, so a
	# settled delivery disappears unless another reason still needs the actor.
	for actor: String in _forced(true):
		if not _base.has(actor) and actor in _residents:
			result.insert(result.bsearch(actor),actor)
	if sample != null: sample.choices.append(result.duplicate())
	return result
func attack_profile(actor: String) -> String:
	var binding: Binding = _bindings.get(actor)
	return str(binding.info.get("attack","")) if binding != null else ""

func initial_phase(actor: String, opportunity_ns: int, elapsed_ns: int) -> int:
	if not _phase_origins.has(actor): return 0 # Legacy/unbound first-update behavior.
	return maxi(0,int(_sensing.get_ref()._elapsed)-elapsed_ns-int(_phase_origins[actor])) % opportunity_ns
func phase_assigned(actor: String) -> void:
	_phase_origins.erase(actor) # COMBAT's actual phase now owns this timing fact.

func native_capture() -> Dictionary:
	if not _enabled or _actors.is_empty(): return {}
	var wake := {}
	for actor: String in _wake:
		if _actors.has(actor): wake[actor] = true
	return {"schema":"npc-relevance-state-v1","actors":_actors.duplicate(),"policies":_policies.duplicate(true),"origins":_origins.duplicate(true),"near":_near.duplicate(),"probes":_probes.duplicate(),"wake":wake,"phase_origins":_phase_origins.duplicate()}
func hydrate(scope: String, payload: Dictionary) -> void:
	retire(); _scope = scope
	# Hydration already owns these facts. Capture must expose them before the
	# live provider binds, so CORE can verify binding leaves native state intact.
	_enabled = not payload.is_empty()
	_actors = payload.get("actors",{}).duplicate(); _policies = payload.get("policies",{}).duplicate(true)
	_origins = payload.get("origins",{}).duplicate(true)
	_near = payload.get("near",{}).duplicate(); _probes = payload.get("probes",{}).duplicate(); _wake = payload.get("wake",{}).duplicate()
	_phase_origins = payload.get("phase_origins",{}).duplicate()
static func validate(payload: Dictionary, definitions: RefCounted, elapsed: int) -> Dictionary:
	if not E.keys(payload,["schema","actors","policies","origins","near","probes","wake","phase_origins"]) or payload.schema != "npc-relevance-state-v1": return {"ok":false,"kind":"invalid_native_relevance"}
	for field: String in ["actors","policies","origins","near","probes","wake","phase_origins"]:
		if not payload[field] is Dictionary: return {"ok":false,"kind":"invalid_native_relevance"}
	if payload.origins.size() != payload.policies.size(): return {"ok":false,"kind":"invalid_native_relevance_origins"}
	for id: String in payload.policies:
		var read: Dictionary = definitions.query(Data.DOMAIN,"profiles",id)
		if not read.ok or not N.equal_input(read.record.value,payload.policies[id]) or not N.equal_input(read.record.identity,payload.origins.get(id,{})): return {"ok":false,"kind":"incompatible_native_relevance_policy"}
	for actor: String in payload.actors:
		if not E.IDs.valid_id(actor) or not payload.actors[actor] is String or not payload.policies.has(payload.actors[actor]): return {"ok":false,"kind":"invalid_native_relevance_actor"}
	for field: String in ["near","probes","wake","phase_origins"]:
		for actor: String in payload[field]:
			if not payload.actors.has(actor): return {"ok":false,"kind":"orphan_native_relevance_state"}
			if field == "probes":
				if not E.N.integer(payload.probes[actor],0,elapsed+int(payload.policies[payload.actors[actor]].probe_ns)): return {"ok":false,"kind":"invalid_native_relevance_deadline"}
			elif field == "phase_origins":
				if not E.N.integer(payload.phase_origins[actor],0,elapsed): return {"ok":false,"kind":"invalid_native_relevance_phase"}
			elif typeof(payload[field][actor]) != TYPE_BOOL or payload[field][actor] != true: return {"ok":false,"kind":"invalid_native_relevance_membership"}
	return {"ok":true}

extends RefCounted
## NPC scheduling only. Residents/bodies and actual gameplay facts keep their owners.
const Data = preload("res://scripts/data/npc_relevance.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const CharacterRead = preload("res://scripts/char/runtime_actor_read.gd")
var _core: WeakRef
var _sensing: WeakRef
var _scope := ""
var _enabled := false
var _content := -1
var _bindings := {} # Current immutable setup/profile reads, released with residency.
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
var diagnostics := {} # Latest interval only; never saved.

func _init(core: RefCounted, sensing: RefCounted) -> void:
	_core = weakref(core); _sensing = weakref(sensing)
func fail(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func bind(scope: String, enabled: bool) -> void:
	if scope != _scope: retire()
	_scope = scope; _enabled = enabled
	_bindings.clear(); _packet.clear(); _residents.clear(); _scheduled.clear()
func retire() -> void:
	_scope = ""; _content = -1; _enabled = false
	for d in [_bindings,_policies,_origins,_actors,_near,_probes,_wake,_phase_origins,_packet,diagnostics]: d.clear()
	_residents.clear(); _scheduled.clear()
func geometry_changed() -> void:
	_bindings.clear(); _packet.clear(); _residents.clear(); _scheduled.clear()
func remove(actor: String) -> void:
	var id: String = str(_actors.get(actor,""))
	for d in [_bindings,_actors,_near,_probes,_wake,_phase_origins]: d.erase(actor)
	if not id.is_empty() and id not in _actors.values(): _policies.erase(id); _origins.erase(id)
	_residents.erase(actor); _scheduled.erase(actor)
func wake(actor: String) -> void:
	if _enabled: _wake[actor] = true
func observed(actors: Array) -> void:
	for actor: String in actors: _wake.erase(actor)

func prepare(roster: Array) -> Dictionary:
	var sense: RefCounted = _sensing.get_ref()
	if not _enabled:
		for actor: String in roster:
			var checked: Dictionary = sense._prepare(actor)
			if not checked.ok: return checked
		return {"ok":true}
	var core: RefCounted = _core.get_ref()
	var content: int = core.actors.definitions.content_ticket()
	if _content != content: _bindings.clear(); _content = content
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
		var selected: Dictionary = core.actors.definitions.point_query(Data.DOMAIN,{"archetype":info.archetype})
		if not selected.ok: return selected
		var binding := {"info":info,"sensory":sense._profiles[actor],"policy":{},"band":0}
		binding.character = core.actors.runtime_read(_scope,actor) if core.actors.has_method("runtime_read") else null
		if selected.bound:
			var policy: Dictionary = selected.value
			var index: int = int(policy.fallback_band)
			if policy.source_index and info.context == "dungeon-population":
				var source: Dictionary = core.enemies.placement.assembly.enemy_distance_index(info.layout_ticket,info.slot)
				if not source.ok: return source
				if int(source.index) >= 0 and int(source.index) < policy.bands.size(): index = int(source.index)
			binding.policy = policy; binding.band = index
			_actors[actor] = selected.profile; _policies[selected.profile] = policy
			_origins[selected.profile] = selected.identity.duplicate(true)
			if not core.combat._states.has(actor) and not _phase_origins.has(actor): _phase_origins[actor] = sense._elapsed
		else:
			_actors.erase(actor); _near.erase(actor); _probes.erase(actor); _phase_origins.erase(actor)
		_bindings[actor] = binding
	for id: String in _policies.keys():
		if id not in _actors.values(): _policies.erase(id); _origins.erase(id)
	return {"ok":true}

func _forced() -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var sense: RefCounted = _sensing.get_ref()
	var result: Dictionary = _wake.duplicate()
	for actor: String in sense._tracks:
		for track: Dictionary in sense._tracks[actor].values():
			if int(track.remaining) > 0 and not track.destination.is_empty(): result[actor] = true; break
	for actor: String in core.movement.required_updates(): result[actor] = true
	for actor: String in core.combat.required_updates(): result[actor] = true
	for actor: String in core.enemy_spells.required_updates(): result[actor] = true
	return result

static func within_band(delta: Vector3, band: Dictionary, retained: bool, limit: float) -> bool:
	var prefix := "retain_" if retained else "enter_"
	# MOVE vectors use engine precision. Match bounds at that precision so an
	# exactly authored boundary is inclusive without adding a gameplay epsilon.
	var radius_squared := Vector2(float(band[prefix+"radius"]),0).length_squared()
	var vertical := Vector2(float(band[prefix+"lower"]),float(band[prefix+"upper"]))
	return delta.length_squared() < Vector3(limit,0,0).length_squared() and Vector2(delta.x,delta.z).length_squared() <= radius_squared and delta.y >= vertical.x and delta.y <= vertical.y

func _band_due(actor: String, policy: Dictionary, elapsed: int, duration: int) -> bool:
	var cadence := Data.band_interval(policy)
	if cadence == 0 or (not _near.has(actor) and not _probes.has(actor)): return true
	@warning_ignore("integer_division")
	return elapsed/cadence != maxi(0,elapsed-duration)/cadence

func advance(packet: Dictionary, roster: Array, elapsed: int) -> Dictionary:
	_packet = packet.duplicate(true); _residents = roster.duplicate(); _scheduled.clear()
	diagnostics = {"residents":roster.size(),"scheduled":0,"near":0,"probes":0,"band_checks":0}
	if not _enabled:
		_scheduled = roster.duplicate(); diagnostics.scheduled = roster.size(); return {"ok":true}
	var sense: RefCounted = _sensing.get_ref()
	var context: Dictionary = sense._call("perception_relevance",{"session":_scope})
	if not context.ok: return context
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
	var bands := {}
	for actor: String in roster:
		var policy: Dictionary = _bindings[actor].policy
		if policy.is_empty() or policy.mode == "always": continue
		bands[actor] = _band_due(actor,policy,elapsed,int(packet.elapsed_ns))
		# An ongoing pursuit/owner obligation still runs every eligible update.
		# Sleeping bodies only need poses for a due band or visibility check.
		if bands[actor] or (not _near.has(actor) and not forced.has(actor) and elapsed >= int(_probes.get(actor,0))): requested[actor] = _bindings[actor].info.layout_ticket
	var batch: bool = core.enemies.placement.has_method("sensory_poses")
	var poses: Dictionary = core.enemies.placement.sensory_poses(_scope,requested) if batch else {}
	for actor: String in roster:
		var b: Dictionary = _bindings[actor]
		var policy: Dictionary = b.policy
		# Unbound/legacy actors and broader relationships/senses stay conservative.
		if policy.is_empty() or policy.mode == "always":
			_scheduled.append(actor); continue
		var conservative: bool = sense.infighting or not sense._bounded_candidates or sense._candidate_targets != [core.player_actor] or b.sensory.alternate != "none" or b.sensory.noise_acquisition
		# Observe current CHAR restrictions even before the first tactical record.
		# Otherwise a sleeping actor's first cooldown phase could skip a frozen
		# period. Unknown capability extensions take the normal owner path.
		if not forced.has(actor):
			var flags: int = b.character.encounter_status() if b.get("character") != null else CharacterRead.STALE
			if flags >= 0:
				if (flags&CharacterRead.VOLUNTARY) == 0: conservative = true
			else:
				var status: Dictionary = core.actors.encounter_capabilities(_scope,actor)
				if not status.ok or not status.voluntary: conservative = true
		var ticket: Dictionary = b.info.layout_ticket
		var pose := {}
		var near: bool = _near.has(actor)
		if bands[actor]:
			if ticket != player_ticket:
				player = core.placement.sensory_pose(_scope,ticket); player_ticket = ticket
				if not player.ok: return player
			pose = poses[actor] if batch else core.enemies.placement.sensory_pose(_scope,actor,ticket)
			if not pose.ok: return pose
			near = within_band(pose.position-player.position,policy.bands[b.band],near,float(policy.distance_limit))
			if near: _near[actor] = true
			else: _near.erase(actor)
			diagnostics.band_checks += 1
		if conservative or near or forced.has(actor): _scheduled.append(actor); continue
		if elapsed < int(_probes.get(actor,0)): continue
		if ticket != player_ticket:
			player = core.placement.sensory_pose(_scope,ticket); player_ticket = ticket
			if not player.ok: return player
		if pose.is_empty(): pose = poses[actor] if batch else core.enemies.placement.sensory_pose(_scope,actor,ticket)
		if not pose.ok: return pose
		var probe := _probe(actor,b.sensory,ticket,pose,player)
		if not probe.ok: return probe
		# Absolute eligible windows retain cadence without accumulating drift/debt.
		@warning_ignore("integer_division")
		_probes[actor] = (elapsed/int(policy.probe_ns)+1)*int(policy.probe_ns)
		diagnostics.probes += 1
		if probe.opportunity: _scheduled.append(actor)
	diagnostics.near = _near.size(); diagnostics.scheduled = _scheduled.size()
	return {"ok":true}

func _probe(actor: String, sensory: Dictionary, ticket: Dictionary, pose: Dictionary, player: Dictionary) -> Dictionary:
	var delta: Vector3 = player.eye-pose.eye
	var distance: float = pose.position.distance_to(player.position)
	var angle := rad_to_deg(pose.forward.angle_to(delta)) if delta.length_squared() > 0.000000000001 else 0.0
	var sight: bool = distance < float(sensory.sight_range) and angle < float(sensory.full_cone_degrees)*0.5
	var skip: Array[RID] = [pose.rid,player.rid]
	var loc: Node = _core.get_ref().enemies.placement.assembly
	var clue := false
	if sight or distance < float(sensory.stealth_range):
		var visual: Dictionary = loc.sensory_path(ticket,pose.eye,player.eye,skip,false)
		if not visual.ok: return visual
		clue = visual.clear
		if sight and clue: return {"ok":true,"opportunity":true}
	# A broadphase may admit false positives, never invent an observation/roll.
	if clue and distance < float(sensory.stealth_range): return {"ok":true,"opportunity":true}
	var track: Dictionary = _sensing.get_ref()._tracks.get(actor,{}).get(_core.get_ref().player_actor,{})
	if track.get("prior",false) and distance < float(sensory.hearing_range):
		var hearing: Dictionary = loc.sensory_path(ticket,pose.eye,player.eye,skip,true)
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
	for actor: String in _forced():
		if actor in _residents and actor not in result: result.append(actor)
	result.sort()
	return result
func attack_profile(actor: String) -> String:
	return str(_bindings.get(actor,{}).get("info",{}).get("attack",""))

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

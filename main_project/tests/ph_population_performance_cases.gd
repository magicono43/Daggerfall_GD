extends "res://tests/ph_population_cases.gd"
## Fixed-input whole-composition timing plus a portable gameplay trace. No FPS gate.
const Vectors = preload("res://scripts/save/native_vectors.gd")
var _trace_enabled := false
var _trace := []
var _gear: RefCounted
var scheduling_only := false
var aligned_checks := false
var projection_only := false

# Observe real selections in the fixed course only. No extra scheduled() read
# or instrumentation in the production frame course.
class TraceScheduler extends "res://scripts/npc/relevance.gd":
	var aligned := false
	var capture := false
	var selections := []
	var opening := []
	var transitions := []
	var first_contacts := {}
	func _phase_key(actor: String) -> int:
		return 0 if aligned else super._phase_key(actor)
	func scheduled(scope: String, packet: Dictionary) -> Array:
		var ids := super.scheduled(scope,packet)
		var c: RefCounted = _core.get_ref()
		# The walk precedes the 32 strict snapshots. Keep its first deadlines,
		# changes of selection and first actual contacts as separate evidence.
		if c.movement._busy and current(scope,packet):
			if opening.size() < 3:
				opening.append({"elapsed":c.sensing._elapsed,"counts":diagnostics.duplicate(),"probes":_probes.duplicate()})
			if transitions.is_empty() or transitions.back().actors != ids:
				transitions.append({"elapsed":c.sensing._elapsed,"actors":ids.duplicate(),"near":_near.keys()})
			for actor: String in ids:
				if first_contacts.has(actor): continue
				var observation: Dictionary = c.sensing._tracks.get(actor,{}).get(c.player_actor,{}).get("observation",{})
				if not observation.is_empty(): first_contacts[actor] = [observation.simulation_ns,observation.sense]
		if capture:
			var consumer := "spells"
			if c.sensing._busy: consumer = "sensing"
			elif c.combat._busy: consumer = "melee"
			elif c.movement._busy: consumer = "movement"
			elif c.enemy_spells._packet == packet and not selections.is_empty() and selections[-1].consumer == "spells": consumer = "activity"
			selections.append({"consumer":consumer,"actors":ids.duplicate(),"wake":_wake.duplicate(),"claims":c.enemy_spells._claims.duplicate(true)})
		return ids
func active_profile() -> bool: return stage == "performance-active"

func before_population_prepare(_fixture: Dictionary) -> bool:
	aligned_checks = _fixture.get("aligned_checks",false)
	scheduling_only = _fixture.get("scheduling_only",false)
	projection_only = _fixture.get("projection_only",false)
	if stage == "performance-mod":
		write(host.controller.mods.root.path_join("Overrides/performance-ranges.json"),JSON.stringify({"domain":"npc.sensing","path":"policies","operation":"patch","entries":[{"id":"stock","value":{"sight_range":6.5,"hearing_range":70,"stealth_range":2.25,"full_cone_degrees":60}}]}))
	return true

func population_route() -> String:
	return "survey-1" if active_profile() else super.population_route()

func before_population_entry() -> void:
	if stage in ["performance-active","relevance-mod"]:
		core.sensing.relevance = TraceScheduler.new(core,core.sensing)
		core.sensing.relevance.aligned = aligned_checks
	if not active_profile(): return
	_gear = preload("res://tests/ph_population_play_cases.gd").new()
	_gear.host = host; _gear.shell = shell; _gear.core = core; _gear.sandbox = sandbox
	_gear.before_population_entry()
	population_outfit = _gear.population_outfit

func finish_population() -> Dictionary:
	_gear = null
	return super.finish_population()

func population_gameplay() -> void:
	if _gear != null:
		await _gear.equip_population_armor()
		_gear.play_doors = shell.dungeon_assembly.mechanism_owner()
		_gear.play_doors.set_physics_process(false)
		_gear.routes = preload("res://tests/ph_population_play_cases.gd").PopulationRoutes.new()
		_gear.routes.host = host; _gear.routes.shell = shell; _gear.routes.core = core; _gear.routes.sandbox = sandbox
		_gear.key(KEY_CTRL,true); await _gear.tick(); _gear.key(KEY_CTRL,false); await _gear.tick(8)
		var origin: Vector3 = shell.placement.snapshot().position
		var targets: Array = core.enemies.sensory_roster(core.snapshot().session)
		targets.sort_custom(func(a: String,b: String): return origin.distance_squared_to(core.enemies.placement.projection(core.snapshot().session,a).position) < origin.distance_squared_to(core.enemies.placement.projection(core.snapshot().session,b).position))
		var reached := false
		for target: String in targets:
			if not _gear.population_target_supported(core.enemies._residents[core.enemies._actors[target]].request.archetype): continue
			var path: Array = _gear.routes.plan(core.enemies.placement.projection(core.snapshot().session,target).position,0.95)
			if path.is_empty(): continue
			reached = await _gear.walk_population_path(path,target)
			observations.active_target = target
			break
		check("active profile walks to an actual source enemy",true,reached)
		if projection_only and not reached: return
	var scope: String = core.snapshot().session
	if projection_only:
		var target: String = observations.active_target
		check("reproduce the original active observer","enemy-2",target)
		var raw: Dictionary = core.sensing._geometry(target,core.player_actor)
		var observed: Dictionary = core.sensing._geometry(target,core.player_actor,true)
		check("both current projections available",true,raw.ok and observed.ok)
		if not raw.ok or not observed.ok: return
		var hearing_range: float = core.sensing._profiles[target].hearing_range
		observations.projection = {"observer":target,"distance":raw.distance,"hearing_range":hearing_range,"visible":raw.visible,"raw":raw.acoustic,"observed":observed.acoustic}
		check("active observer has clear in-cone sight inside hearing range",true,raw.visible and observed.visible and raw.distance < hearing_range)
		check("raw requests both channels and successful sight suppresses observation hearing",[true,false],[raw.acoustic,observed.acoustic])
		return
	var actor: String = core.enemies.sensory_roster(scope)[0]
	var ticket: Dictionary = core.enemies.sensory_actor(scope,actor).layout_ticket
	var pair := {"session":scope,"observer":actor,"target":core.player_actor}
	if not scheduling_only: check_projection_boundaries(scope,ticket)
	var before: Dictionary = core.randomness.snapshot()
	var probes := {
		"core_snapshot":func(): return core.snapshot(),
		"npc_current":func(): return core.sensing._current(),
		"npc_actor":func(): return core.sensing._actor(actor),
		"char_capabilities":func(): return core.actors.encounter_capabilities(scope,actor),
		"relation_call":func(): return core.sensing._relation(actor,core.player_actor),
		"context_call":func(): return core.sensing._context(actor,core.player_actor),
		"relation_provider":func(): return core.provider.encounter.perception_relation(pair),
		"context_provider":func(): return core.provider.encounter.perception_context(pair),
		"world_context":func(): return core.world.encounter_context(scope),
		"loc_readiness":func(): return shell.dungeon_assembly.readiness(ticket),
		"npc_geometry":func(): return core.sensing._geometry(actor,core.player_actor)
	}
	observations.point_costs = {}
	for label: String in probes:
		var started := Time.get_ticks_usec()
		for i in 128: probes[label].call()
		observations.point_costs[label] = {"calls":128,"usec":Time.get_ticks_usec()-started}
	check("read-only profiling consumes no randomness",before,core.randomness.snapshot())
	var previous: Dictionary = observations.update_compute.duplicate()
	var phases: Dictionary = observations.update_phase_totals.duplicate()
	_trace_enabled = true
	if core.sensing.relevance is TraceScheduler: core.sensing.relevance.capture = true
	var profile_delta := 1.0/float(Engine.physics_ticks_per_second)
	await tick(32,profile_delta)
	_trace_enabled = false
	if core.sensing.relevance is TraceScheduler: core.sensing.relevance.capture = false
	observations.profile_updates = {"count":32,"delta_seconds":profile_delta,"physics_hz":Engine.physics_ticks_per_second,"usec":observations.update_compute.total_usec-previous.total_usec,"phases":{}}
	observations.profile_updates.relevance = core.sensing.relevance.diagnostics.duplicate()
	for phase: String in observations.update_phase_totals:
		observations.profile_updates.phases[phase] = observations.update_phase_totals[phase]-int(phases.get(phase,0))
	write(sandbox.path_join("behavior-trace.json"),Bundle.json_bytes(_trace).get_string_from_utf8())
	var schedule: RefCounted = core.sensing.relevance
	if schedule is TraceScheduler:
		observations.sampling = {"aligned":schedule.aligned,"opening":schedule.opening,"transitions":schedule.transitions,"contacts":schedule.first_contacts}
	check("all profiled intervals remain eligible",true,core.snapshot().ready and core.gates.simulation())
	if active_profile():
		check("active profile actually observes targets",true,core.sensing._tracks.values().any(func(tracks: Dictionary): return tracks.values().any(func(t: Dictionary): return not t.visual.is_empty())))
		check("active profile actually moves NPCs",true,core.movement._states.values().any(func(s: Dictionary): return s.sequence > 0))

func check_projection_boundaries(scope: String, ticket: Dictionary) -> void:
	if stage == "performance-mod":
		var id: String = core.enemies.sensory_roster(scope)[0]
		var profile: Dictionary = core.sensing._profiles[id]
		for field: String in ["sight_range","hearing_range","stealth_range","full_cone_degrees"]:
			check("published mod reaches sensing "+field,{"sight_range":6.5,"hearing_range":70,"stealth_range":2.25,"full_cone_degrees":60}[field],profile[field])
	var ready: Dictionary = shell.dungeon_assembly.readiness(ticket)
	var context: Dictionary = shell.dungeon_assembly.geometry_context(ticket)
	for field: String in ["ok","collision_ready","geometry_version","context_version"]:
		check("narrow LOC preserves "+field,ready[field],context[field])
	context.geometry_version = "detached-test"
	check("narrow LOC projection is detached",ready.geometry_version,shell.dungeon_assembly.geometry_context(ticket).geometry_version)
	check("narrow LOC rejects retired ticket",false,shell.dungeon_assembly.geometry_context({}).ok)
	var skip: Array[RID] = []
	check("omitted sensory ray still rejects stale geometry",false,shell.dungeon_assembly.sensory_path({},Vector3.ZERO,Vector3.ONE,skip,false,false).ok)
	check("omitted sensory ray still rejects invalid endpoints",false,shell.dungeon_assembly.sensory_path(ticket,Vector3(INF,0,0),Vector3.ONE,skip,false,false).ok)
	for id: String in core.enemies.sensory_roster(scope)+[core.player_actor]:
		var vital: Dictionary = core.actors.vital_projection(scope,id)
		var caps: Dictionary = core.actors.perception_capabilities(scope,id)
		check("narrow CHAR preserves living "+id,not vital.zero_health,caps.living)
		check("narrow CHAR preserves revision "+id,vital.revision,caps.revision)
		check("narrow CHAR preserves content "+id,vital.content,caps.content)
		check("narrow CHAR rejects stale scope "+id,false,core.actors.perception_capabilities("retired",id).ok)
		check("narrow encounter rejects stale scope "+id,false,core.actors.encounter_capabilities("retired",id).ok)
		if id == core.player_actor: continue
		var raw: Dictionary = core.sensing._geometry(id,core.player_actor)
		var observed: Dictionary = core.sensing._geometry(id,core.player_actor,true)
		for field: String in ["ok","distance","visible","acoustic","position","ticket"]:
			if stage in ["performance-combat","performance-combat-hidden"] and field == "acoustic" and raw.visible:
				# A clear sight line is also acoustically clear in range. Only
				# the raw query requests hearing after sight succeeds.
				var in_range: bool = raw.distance < float(core.sensing._profiles[id].hearing_range)
				check("combat sight and hearing channels "+id,[in_range,false],[raw.acoustic,observed.acoustic])
				continue
			check("range pruning preserves "+field+" "+id,raw[field],observed[field])
		if raw.distance < float(core.sensing._profiles[id].stealth_range): check("range pruning preserves eligible Stealth clue "+id,raw.clue_clear,observed.clue_clear)
	check("narrow CHAR rejects missing actor",false,core.actors.perception_capabilities(scope,"missing").ok)
	check("narrow encounter rejects missing actor",false,core.actors.encounter_capabilities(scope,"missing").ok)

func tick(count := 1, delta := 0.05) -> void:
	for i in count:
		await super.tick(1,delta)
		if _gear != null and _gear.play_doors != null: _gear.play_doors._physics_process(delta)
		if not _trace_enabled: continue
		var scope: String = core.snapshot().session
		var poses := {}
		var vitals := {core.player_actor:core.actors.vital_projection(scope,core.player_actor)}
		for actor: String in core.enemies.sensory_roster(scope):
			var a: Dictionary = core.enemies.sensory_actor(scope,actor)
			var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,a.layout_ticket)
			pose.erase("rid")
			poses[actor] = pose
			vitals[actor] = core.actors.vital_projection(scope,actor)
		var state := {"tracks":core.sensing._tracks,"targets":core.sensing._targets,"motion":core.movement._states,"combat":core.combat._states,"random":core.randomness.snapshot(),"poses":poses,"vitals":vitals}
		var scheduler: RefCounted = core.sensing.relevance
		if scheduler is TraceScheduler:
			check("ordinary consumer order",["sensing","spells","melee","movement"],scheduler.selections.map(func(s): return s.consumer))
			state.selections = scheduler.selections
			scheduler.selections = []
			state.relevance = scheduler.native_capture()
			state.base = scheduler._scheduled
			state.elapsed = core.sensing._elapsed
			state.spells = core.enemy_spells._states
			state.decision = core.enemy_spells._decision
			state.spell_result = core.enemy_spells.last_result
			state.player_position = shell.placement.snapshot().position
		_trace.append(Vectors.portable(state,scope,core.actors.definitions.content_ticket()))

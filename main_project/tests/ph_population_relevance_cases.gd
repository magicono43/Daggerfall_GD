extends "res://tests/ph_population_performance_cases.gd"
## Real population, stock review walking and native publication/continuation.
var branches := []
var independent_cadence := false
func active_profile() -> bool: return stage == "relevance-writer"
func before_population_prepare(fixture: Dictionary) -> bool:
	scheduling_only = fixture.get("scheduling_only",false)
	independent_cadence = fixture.get("independent_cadence",false)
	aligned_checks = fixture.get("aligned_checks",false)
	if stage == "relevance-definitions":
		await_definition_checks(fixture.classic_source)
		return false
	if stage != "relevance-mod": return true
	var package := manifest("relevance.review")
	package.capabilities = ["data.npc-relevance-v1"]; package.content = ["policy.json"]
	var folder: String = host.controller.mods.root.path_join("Mods/RelevanceReview")
	write(folder.path_join("mod.json"),JSON.stringify(package))
	write(folder.path_join("policy.json"),JSON.stringify({"domain":"npc.relevance","path":"profiles","operation":"patch","entries":[{"id":"dungeon-ground","value":{"probe_ns":125000000,"mode":"distance-or-sight","band_ns":63000000}}]}))
	var override := {"band_ns":37000000} if independent_cadence else {"mode":"always"}
	write(host.controller.mods.root.path_join("Overrides/relevance.json"),JSON.stringify({"domain":"npc.relevance","path":"profiles","operation":"patch","entries":[{"id":"dungeon-ground","value":override}]}))
	host.controller.mods.rescan(); host.controller.mods.edit("relevance.review","toggle")
	return true

func await_definition_checks(classic: String) -> void:
	# Installed packages can be rescanned before publication. Loose inputs remain
	# captured for the application run and must not be used as a live-edit fixture.
	var folder: String = host.controller.mods.root.path_join("Mods/RelevanceValidation")
	var package := manifest("relevance.validation")
	package.capabilities = ["data.npc-relevance-v1"]; package.content = ["policy.json"]
	write(folder.path_join("mod.json"),JSON.stringify(package))
	var file: String = folder.path_join("policy.json")
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/relevance.json")).entries[0].value
	var inverted: Array = original.bands.duplicate(true); inverted[1].retain_radius = 1
	var cases := {"interval":{"probe_ns":0},"inverted-hysteresis":{"bands":inverted},"missing-archetype":{"archetypes":["missing-enemy"]}}
	var reasons := {"interval":"Bounded relevance","inverted-hysteresis":"Retention must contain","missing-archetype":"resolved NPC archetype"}
	observations.relevance_rejections = {}
	for label: String in cases:
		write(file,JSON.stringify({"domain":"npc.relevance","path":"profiles","operation":"patch","entries":[{"id":"dungeon-ground","value":cases[label]}]}))
		host.controller.mods.rescan()
		if label == "interval": host.controller.mods.edit("relevance.validation","toggle"); host.controller.select_folder(classic)
		else: host.controller.check_content()
		check("atomic DATA rejects relevance "+label,false,host.controller.prepared_content.ok)
		observations.relevance_rejections[label] = host.controller.prepared_content.get("issues",[])
		check("specific rejection reaches publication "+label,true,host.controller.prepared_content.get("issues",[]).any(func(issue: Dictionary): return str(issue.get("reason","")).contains(reasons[label]) and issue.get("record") == "dungeon-ground" and issue.get("provider",{}).get("provider") == "relevance.validation" and str(issue.get("provider",{}).get("file","")).ends_with("policy.json")))
		check("invalid relevance has no published index "+label,false,host.controller.providers.definitions.point_query("npc.relevance",{"archetype":"dungeon-rat"}).ok)
	write(file,JSON.stringify({"domain":"npc.relevance","path":"profiles","operation":"add","entries":[{"id":"duplicate","value":original}]}))
	host.controller.mods.rescan(); host.controller.check_content()
	check("atomic DATA rejects ambiguous relevance binding",false,host.controller.prepared_content.ok)
	write(file,JSON.stringify({"domain":"npc.relevance","path":"profiles","operation":"patch","entries":[]}))
	host.controller.mods.rescan(); host.controller.check_content()
	check("valid relevance publication recovers",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content
	if host.controller.prepared_content.ok:
		host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
		var read: Dictionary = host.controller.providers.definitions.point_query("npc.relevance",{"archetype":"dungeon-rat"})
		check("only committed relevance point index is readable",true,read.ok and read.bound)
	observations.relevance_validation = host.controller.providers.definitions.timings

func population_gameplay() -> void:
	if stage == "relevance-mod":
		var registry: RefCounted = core.actors.definitions
		var record: Dictionary = registry.query("npc.relevance","profiles","dungeon-ground").record
		var value: Dictionary = record.value
		check("locked winner provenance",true,host.controller.mods.locked and registry.preparation_gate().kind == "locked" and record.fields.probe_ns.provider == "relevance.review" and record.fields["band_ns" if independent_cadence else "mode"].provider == "@loose")
		var scheduler: RefCounted = core.sensing.relevance
		check("published winner reached live bindings",true,not scheduler._bindings.is_empty() and scheduler._policies.get("dungeon-ground",{}) == value)
		var detached: Dictionary = registry.point_query("npc.relevance",{"archetype":"dungeon-rat"})
		detached.value.bands.clear()
		check("detached point mutation cannot change publication or bindings",true,registry.point_query("npc.relevance",{"archetype":"dungeon-rat"}).value == value and scheduler._policies["dungeon-ground"] == value)
		check("installed relevance interval reaches DATA",125000000,value.probe_ns)
		if independent_cadence:
			check("loose activation period reaches DATA",37000000,value.band_ns)
			check("loose band retains installed probe mode","distance-or-sight",value.mode)
			await super.population_gameplay()
			var seen := {}
			for sample: Dictionary in _trace:
				for deadline in sample.relevance.probes.values(): seen[deadline] = true
			check("modded sleepers actually probe across windows",true,seen.size() >= 4)
			if host.fixture.ai_details: await approach_rat()
			return
		check("loose relevance mode wins over installed package","always",value.mode)
		check("modded always mode schedules every resident",enabled_population_count(),core.sensing.relevance.scheduled(core.snapshot().session,core._calendar_current).size())
		check("modded always mode creates real cadence for every resident",enabled_population_count(),core.combat._states.size())
		await super.population_gameplay()
		if host.fixture.ai_details: await approach_rat()
		return
	if stage != "relevance-writer": return
	check("dormant opening retains all body identities",enabled_population_count(),core.enemies.placement._bodies.size())
	if not scheduling_only:
		check("dormant landing schedules no unrelated brains",0,core.sensing.relevance.scheduled(core.snapshot().session,core._calendar_current).size())
		check("never-awake actors need no combat phase record",0,core.combat._states.size())
		await save_relevance_branch("sleeping")
	await super.population_gameplay()
	var actor: String = observations.get("active_target","")
	check("active source actor recorded",true,not actor.is_empty())
	if actor.is_empty(): return
	var settled := false
	for i in 180:
		var state: Dictionary = core.combat._states.get(actor,{})
		if state.get("attack",{}).is_empty() and int(state.get("remaining_ns",0)) > 200000000 and core.combat.native_capture().ok and core.movement.native_capture().ok:
			settled = true; break
		await tick(1,1.0/60.0)
	check("actual combat reaches a positive settled cooldown",true,settled)
	if not settled: return
	check("near membership is a current gameplay fact",true,core.sensing.relevance.native_capture().near.has(actor))
	check("pursuit/contact remains useful",true,core.sensing._tracks.get(actor,{}).get(core.player_actor,{}).get("remaining",0) > 0)
	if scheduling_only:
		# One real generation contains an engaged actor, a sleeper and a
		# different sleeper with a controlled, still undelivered wake.
		var current: Dictionary = core.sensing.relevance.native_capture()
		var sleeping: Array = current.phase_origins.keys().filter(func(id): return current.probes.has(id) and not current.near.has(id))
		check("two untouched sleepers available",true,sleeping.size() >= 2)
		if sleeping.size() < 2: return
		core.sensing.relevance.wake(sleeping[0])
		await save_relevance_branch("mixed",actor)
		branches.back().woken = sleeping[0]
		branches.back().sleeping = sleeping[1]
		check("pending wake captured",true,branches.back().state.rules.payload.owners.sensing.relevance.wake.has(sleeping[0]))
		verify_phase_links(branches.back())
		var origin: Dictionary = core.randomness.snapshot().sources
		var windows := []
		for i in 16:
			await tick(1,1.0/60.0)
			windows.append(window_sample(origin))
		check("uninterrupted save continues through four probe periods",true,windows.back().elapsed - branches.back().state.rules.payload.owners.sensing.elapsed >= 250000000)
		branches.back().windows = windows
	else:
		await save_relevance_branch("engaged",actor)
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"branches":branches}).get_string_from_utf8())

## Preserve the original 32-step trace. The optional continuation uses
## the same cave input until the rat actually pursues, through the live policy.
func approach_rat() -> void:
	var route: RefCounted = load("res://tests/ph_first_aggro.gd").new()
	route.host = host
	route.core = core
	route.shell = shell
	route.scope = core.snapshot().session
	var rat := ""
	for source: Dictionary in core.world.population.state.sources.values():
		if source.identity.placement == "placement-00001" and source.identity.record == "record-00117":
			rat = source.actor
	check("stock rat for modded approach",true,not rat.is_empty())
	if rat.is_empty(): return
	var start: int = observations.update_compute.total_usec
	var first := -1
	route.turn(0)
	for i in 420:
		await tick(1,1.0/60.0)
		route.ticks.append({"player":shell.placement._actor.global_position})
		if first < 0 and core.sensing.pursuing_player(route.scope,rat): first = i
		if first >= 0 and i-first >= 12: break
		if not route.next_leg(): break
	route.key(KEY_W,false)
	route.key(KEY_SHIFT,false)
	route.key(KEY_2,false)
	route.grab_edge(false)
	observations.modded_approach = {"first":first,"ticks":route.ticks.size(),"actor":rat,"player":str(shell.placement._actor.global_position),
		"us":observations.update_compute.total_usec-start,"cadence":core.sensing.relevance._bindings[rat].cadence,
		"counts":core.sensing.relevance.diagnostics.duplicate()}
	check("winning cadence and actual pursuit",true,first >= 0 and core.movement._states.get(rat,{}).get("sequence",0) > 0 and observations.modded_approach.cadence == (37000000 if independent_cadence else 63000000))

func save_relevance_branch(label: String, actor := "") -> void:
	check("relevance branch is settled "+label,true,await settle_play_boundary())
	var identity: Dictionary = await save_named("NPC relevance "+label)
	check("stock native relevance branch commits "+label,true,not identity.is_empty())
	var state := population_snapshot()
	check("new native relevance state is explicit "+label,true,str(state.rules.payload.owners.sensing.schema).ends_with("-v3"))
	native_boundaries(state)
	branches.append({"label":label,"identity":identity,"state":state,"actor":actor})
	close_picker()

# Compare the same eligible windows across the live save boundary and a cold
# reader. Exclude session tickets and reconstructed runtime caches.
func window_sample(origin: Dictionary) -> Dictionary:
	var scheduler: RefCounted = core.sensing.relevance
	# CORE issues fresh RNG streams on load. Compare work from the boundary,
	# including the first packet, across all raw and logical counters.
	var draws: Dictionary = core.randomness.snapshot().sources
	for purpose: String in draws:
		for counter: String in draws[purpose]: draws[purpose][counter] -= origin[purpose][counter]
	var clocks := {}
	var memory := {}
	var motion := {}
	for id: String in core.combat._states:
		var state: Dictionary = core.combat._states[id]
		clocks[id] = [state.phase_ns,state.remaining_ns]
	for id: String in core.sensing._tracks:
		var track: Dictionary = core.sensing._tracks[id].get(core.player_actor,{})
		var observation: Dictionary = track.get("observation",{})
		memory[id] = [track.get("remaining",0),observation.get("sense",""),observation.get("simulation_ns",0)]
	for id: String in core.movement._states: motion[id] = core.movement._states[id].sequence
	return {"elapsed":core.sensing._elapsed,"relevance":scheduler.native_capture(),"base":scheduler._scheduled.duplicate(),
		"targets":core.sensing._targets.duplicate(),"memory":memory,"combat":clocks,"motion":motion,
		"bands":scheduler.diagnostics.band_checks,"probes":scheduler.diagnostics.probes,"draws":draws}

func next_probe(actor: String, deadline: int, cadence: int) -> int:
	var elapsed := int(core.sensing._elapsed)
	if elapsed < deadline: return deadline
	var offset := 0 if aligned_checks else actor.sha256_text().left(15).hex_to_int() % cadence
	@warning_ignore("integer_division")
	return ((elapsed+offset)/cadence+1)*cadence-offset

func verify_phase_links(branch: Dictionary) -> void:
	var payloads := {}
	for name: String in ["character","world","movement","rules","npc"]:
		payloads["base/"+name] = branch.state["actor" if name == "character" else name].payload.duplicate(true)
	var links := preload("res://scripts/combat/npc_native_links.gd")
	var definitions: RefCounted = core.actors.definitions
	var origins: Dictionary = payloads["base/rules"].owners.sensing.relevance.phase_origins
	check("mixed native NPC links",true,links.validate(payloads,definitions).ok)
	origins[branch.actor] = 0
	check("assigned plus unassigned phase rejects",false,links.validate(payloads,definitions).ok)
	origins.erase(branch.actor); origins.erase(branch.sleeping)
	check("missing unassigned phase rejects",false,links.validate(payloads,definitions).ok)

func restored_movement(branch: Dictionary) -> bool:
	var expected: Dictionary = branch.state.rules.payload.owners.motion
	var capture: Dictionary = core.movement.native_capture()
	check("settled cold NPC movement",true,capture.ok)
	if not capture.ok: return false
	# Compare every current state and clock. The independent full reader also
	# compares the profile cache, which can expand on physical placement.
	for key in ["schema","states","elapsed","bash","impulses","impulse_receipts"]:
		check("cold exact movement "+key,true,Equal.equal_input(expected[key],capture.payload[key]))
	var scope: String = core.snapshot().session
	for id: String in expected.states:
		var saved: Dictionary = branch.state.movement.payload.npcs[id]
		var body: Dictionary = core.enemies.placement._bodies[id]
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,id,body.layout_ticket)
		check("cold physical binding "+id,true,pose.ok and body.layout_ticket == core.movement._states[id].ticket and body.last.is_empty())
		if not pose.ok: return false
		check("cold position and heading "+id,[Vectors.Context.unpack(saved.position),Vectors.Context.unpack(saved.forward)],[pose.position,pose.forward])
		check("cold sequence "+id,[int(saved.get("motion",{}).get("sequence",0)),int(expected.states[id].sequence)],[body.sequence,body.sequence])
	return true

func population_reader() -> void:
	var replay := [0,0,0]
	if scheduling_only:
		core.enemies.actor_available.connect(func(_f): replay[0] += 1)
		core.enemies.encounter_activated.connect(func(_f): replay[1] += 1)
		core.enemies.actor_defeated.connect(func(_f): replay[2] += 1)
	else:
		await super.population_reader()
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
	var saved: Array = decoded.get("value",{}).get("branches",[])
	var matches: bool = not saved.is_empty() and saved.back().has("woken") == scheduling_only
	check("matching continuation input",true,matches)
	if not matches: return
	var branch: Dictionary = saved.back()
	if aligned_checks:
		core.sensing.relevance = TraceScheduler.new(core,core.sensing)
		core.sensing.relevance.aligned = true
	await load_slot(branch.identity)
	check("engaged continuation ready for actual update",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	var actor: String = branch.actor
	var origin: Dictionary = core.randomness.snapshot().sources
	if scheduling_only:
		check("fresh load has drawn nothing",true,not origin.is_empty() and origin.values().all(func(v): return v.raw_count == 0 and v.logical_count == 0))
		var expected: Dictionary = branch.state.rules.payload.owners
		var actual := {"sensing":core.sensing.native_capture(),"enemy":core.combat.native_capture()}
		check("no availability, activation or defeat replay",[0,0,0],replay)
		for key in ["sensing","enemy"]:
			check("cold exact "+key,true,actual[key].ok and Equal.equal_input(expected[key],actual[key].payload))
			if not actual[key].ok: return
		if not restored_movement(branch): return
		# Before any eligible tick, presentation is rebuilt from the loaded
		# bodies, placements and the current decorative epoch.
		var av: Dictionary = preload("res://tests/enemy_visual_reference.gd").new().verify(shell.enemy_visuals)
		observations.cold_sprites = av
		check("cold current native sprites",true,av.ok and av.samples > 0 and av.samples == core.enemies.placement._bodies.size())
		var bindings := 0
		var matched := true
		for view in host.find_children("*","Node3D",true,false):
			if view.get_script() != preload("res://scripts/av/world_billboards.gd"): continue
			for id in view._instances:
				var projected: Dictionary = view.projection(id)
				var profile: Dictionary = view._profiles[projected.profile].value
				var index := preload("res://scripts/av/world_billboards.gd").frame(profile,view.elapsed,id,projected.profile)
				matched = matched and projected.frame == index
				bindings += 1
		observations.cold_billboards = bindings
		check("restored placement frames at the current clock",true,matched and bindings > 0)
		var paused: int = core.gates.acquire("scheduler-observation",core.snapshot().session,["simulation","input"])
		var elapsed: int = core.sensing._elapsed
		await tick(1,1.0/60.0)
		check("paused tick keeps clocks and wake",[elapsed,actual.sensing.payload.relevance],[core.sensing._elapsed,core.sensing.relevance.native_capture()])
		check("pause preserves movement clock and cursor",[int(expected.motion.elapsed),int(expected.motion.states[actor].sequence)],[core.movement._elapsed,core.enemies.placement._bodies[actor].sequence])
		core.gates.release(paused,"scheduler-observation")
		check("no borrowed bindings survive load",{},core.sensing.relevance._bindings)
		check("restored sleeper has no phase",false,core.combat._states.has(branch.sleeping))
	var before: int = int(core.combat._states.get(actor,{}).get("remaining_ns",0))
	check("positive cooldown restored before advancing",true,before > 200000000)
	check("restored near membership retained",true,core.sensing.relevance.native_capture().near.has(actor))
	close_picker()
	var interval: int = core._calendar_interval
	await tick(1,1.0/60.0)
	var elapsed_ns: int = int(core._calendar_current.elapsed_ns)
	check("continuation admits exactly one TIME interval",interval+1,core._calendar_interval)
	check("continuation uses one normal physics step",true,elapsed_ns >= 16666666 and elapsed_ns <= 16666667)
	check("restored cooldown advances exactly once",before-elapsed_ns,int(core.combat._states.get(actor,{}).get("remaining_ns",-1)))
	check("restored pursuit resumes through ordinary sensing",true,core.sensing.projection(core.snapshot().session,actor).ok)
	if scheduling_only:
		var scheduler: RefCounted = core.sensing.relevance
		var prior: Dictionary = branch.state.rules.payload.owners.sensing.relevance
		var now: Dictionary = scheduler.native_capture()
		var scope: String = core.snapshot().session
		var roster: Array = core.enemies.sensory_roster(scope)
		check("first packet rebuilds current membership",roster,scheduler.residents(scope,core._calendar_current))
		check("all residents rebound",true,scheduler._bindings.size() == roster.size() and scheduler._bindings.has_all(roster))
		check("ordinary wake delivered once",true,now.wake.is_empty() and core.combat._states.has(branch.woken) and not now.phase_origins.has(branch.woken))
		check("sleeping origin retained",prior.phase_origins[branch.sleeping],now.phase_origins.get(branch.sleeping))
		var deadline := int(prior.probes[branch.sleeping])
		var cadence := int(prior.policies[prior.actors[branch.sleeping]].probe_ns)
		deadline = next_probe(branch.sleeping,deadline,cadence)
		check("restored sleeper keeps its eligible window",deadline,now.probes[branch.sleeping])
		var phase := int(core.combat._states[actor].phase_ns)
		check("same packet settles again",true,core.sensing.advance(core._calendar_current).ok and core.combat.advance(core._calendar_current).ok)
		check("no repeated phase or wake",[phase,now],[core.combat._states[actor].phase_ns,scheduler.native_capture()])
		var movement: RefCounted = core.movement
		var body: Dictionary = core.enemies.placement._bodies[actor]
		var prior_motion: Dictionary = branch.state.rules.payload.owners.motion
		var next := int(prior_motion.states[actor].sequence)+1
		var state: Dictionary = movement._states[actor]
		var read: RefCounted = core.enemies._runtime_reads.get(actor)
		check("movement uses current rebuilt NPC and MOVE bindings",true,read != null and read.current() and read.movement.layout_ticket == body.layout_ticket and state.ticket == body.layout_ticket)
		check("one first eligible movement",[int(prior_motion.elapsed)+elapsed_ns,next,next,true,true],[movement._elapsed,state.sequence,body.sequence,state.complete,body.last.is_empty()])
		var pose := [body.node.global_transform,body.sequence,movement._elapsed]
		var result: Dictionary = movement._result.duplicate(true)
		check("first packet includes restored actor",true,result.get("actors",{}).has(actor))
		check("same movement packet returns same result",result,movement.advance(core._calendar_current))
		check("no duplicate travel, turn or time",pose,[body.node.global_transform,body.sequence,movement._elapsed])
		var windows: Array = branch.get("windows",[])
		if windows.is_empty():
			check("legacy mixed input has aligned deadlines",true,prior.probes.values().all(func(d): return int(d)%cadence == 0))
		else:
			check("uninterrupted comparison available",16,windows.size())
		var sample_count := 0
		for i in 16:
			if i > 0: await tick(1,1.0/60.0)
			var sample := window_sample(origin)
			var due := next_probe(branch.sleeping,deadline,cadence)
			if due != deadline: sample_count += 1
			deadline = due
			check("eligible sleeper deadline "+str(i),deadline,sample.relevance.probes[branch.sleeping])
			check("wake stays settled "+str(i),true,sample.relevance.wake.is_empty() and not sample.relevance.phase_origins.has(branch.woken))
			if not windows.is_empty():
				for key: String in sample:
					var same := Equal.equal_input(windows[i][key],sample[key])
					if not same and not observations.has("first_difference"):
						observations.first_difference = {"step":i,"field":key,"expected":windows[i][key],"actual":sample[key]}
					check("uninterrupted window %d %s" % [i,key],true,same)
		check("reader crosses multiple deadlines",true,sample_count >= 3)
		check("no replay through continuation",[0,0,0],replay)
	await return_title()
	if scheduling_only:
		check("session releases scheduler",[{},{}],[core.sensing.relevance._bindings,core.sensing.relevance.native_capture()])
		check("session releases movement and actor bindings",[{},{},{},{}],[core.movement._states,core.movement._profiles,core.enemies._runtime_reads,core.enemies.placement._bodies])

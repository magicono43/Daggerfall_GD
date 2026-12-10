extends "res://tests/magic_periodic_cases.gd"
## Focused package -> dependent package -> captured loose publication/consumers.
const ALIAS := "review-regrowth"
const WOUND := "review-wound"
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-periodic-mod-v1"; return r
func install_timed() -> void:
	var requested_stage := stage
	if stage == "invalid": stage = "basic" # Isolate this review's invalid interval.
	super.install_timed()
	stage = requested_stage
	var root: String = host.controller.mods.root.path_join("Mods/PeriodicReview")
	var package := manifest("periodic.review")
	package.dependencies = [{"id":"periodic.fixture","version":"1.0.0"}]
	package.capabilities = ["data.magic-timed-v1","data.magic-definitions-v1","data.magic-casting-v1","data.npc-archetypes-v1","data.npc-spellcasting-v1","data.m2-scenario-v1","data.layout-inputs-v1"]
	package.content = ["models.json","spells.json","costs.json","scenario.json","layout.json","purposes.json","reach.json"]
	var models := []; var definitions := []; var costs := []
	for pair in [[ALIAS,"regenerate-health"],[WOUND,"damage-health-over-time"]]:
		var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries.filter(func(e: Dictionary): return e.id == pair[1])[0].value
		var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries.filter(func(e: Dictionary): return e.id == pair[1])[0].value
		var cost: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_costs.json")).entries.filter(func(e: Dictionary): return e.id == pair[1])[0].value
		model.value.timing = "review-clock"
		definition.label = "Renewing Growth" if pair[0] == ALIAS else "Lingering Wound"; definition.variants = [pair[0]+".default"]
		models.append({"id":pair[0],"value":model}); definitions.append({"id":pair[0],"value":definition}); costs.append({"id":pair[0],"value":cost})
	models.append({"id":"review-clock","value":{"schema":"magic-timed-v1","kind":"timing","value":{"clock":"calendar","alignment":"relative","unit_ms":10000,"simulated":"advance"},"provenance":{"fixture":"Package timing, overridden by captured loose clock"}}})
	definitions.reverse(); models.reverse(); costs.reverse()
	var spells := [authored("review-double-growth","self","magic",[periodic_component(ALIAS,2,5),periodic_component(ALIAS,5,7)]),authored("review-touch-wound","touch","magic",[periodic_component(WOUND,1,8)])]
	definitions.append_array(spells)
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Periodic/scenario.json"))).entries[0].value.magic.grants
	for spell: Dictionary in spells: grants.append({"spell":spell.id,"source":"periodic-review","protected":false})
	var requirements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/scenario.json"))).entries[0].value.requirements
	requirements.opponents = []; requirements["population"] = true
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	for source: Dictionary in layout.population.sources:
		source.enabled = source.placement == "placement-00001" and source.record in ["record-00108","record-00109"]
		if source.enabled: source.selection = {"kind":"fixed","id":"dungeon-orc-shaman","pending":[]}
	var shaman: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/casters.json")).entries.filter(func(e: Dictionary): return e.id == "dungeon-orc-shaman")[0].value
	var assigned: Dictionary = shaman.spells.duplicate(true); assigned.entries.append("review-touch-wound")
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":models}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":definitions}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	write(root.path_join("layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout}}]}))
	write(root.path_join("purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[{"id":"review-touch-wound","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"harm","provenance":{"fixture":"Mod-added NPC periodic purpose"}}}]}))
	# Complete existing loadout remains assigned through its actual data owner.
	package.content.append("assignment.json")
	write(root.path_join("assignment.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":assigned}}]}))
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"requirements":requirements,"magic":{"grants":grants}}}]}))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries[0].value.value
	policy.flight.touch_reach = 10
	write(root.path_join("reach.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":policy}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	var loose := [{"id":"review-clock","value":{"value":{"clock":"calendar","alignment":"relative","unit_ms":7000,"simulated":"advance"}}},{"id":ALIAS,"value":{"value":models.filter(func(e: Dictionary): return e.id == ALIAS)[0].value.value.duplicate(true)}}]
	loose[1].value.value.pulse = {"interval_units":0 if stage == "invalid" else 2,"magnitude":"fixed","defense":"retained"}
	write(host.controller.mods.root.path_join("Overrides/periodic-review.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":loose}))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "periodic.review" and e.enabled): host.controller.mods.edit("periodic.review","toggle")
func basic_checks() -> void: await review_checks()
func review_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var read: Dictionary = core.magic.definitions.query("magic.timed","profiles",ALIAS)
	check("captured loose model wins dependent package","@loose",read.record.winner.provider)
	check("resolved alias uses loose interval",2,core.timed_effects.model(ALIAS).value.pulse.interval_units)
	check("resolved alias uses loose fixed magnitude","fixed",core.timed_effects.model(ALIAS).value.pulse.magnitude)
	check("resolved timing uses loose clock",7000,core.timed_effects.model(ALIAS).value.timing_profile.unit_ms)
	await cast_checked("review-double-growth")
	var rows := effect_rows(ALIAS)
	check("reordered mod definitions retain both authored components",2,rows.size())
	if rows.size() != 2: return
	check("component power remains independent",[2,5],rows.map(func(r: Dictionary): return r.power))
	check("component source identity remains independent",true,rows[0].source != rows[1].source)
	var old: Array = rows.duplicate(true); var count: int = outcomes.size()
	await cast_checked("review-double-growth")
	check("mod alias recast emits no initial payload",count,outcomes.size())
	for r: Dictionary in old:
		var current: Dictionary = core.timed_effects._states[actor][r.id]
		check("mod component extends its own lifetime "+r.id,int(r.expires_ms)+(35000 if r.component == 0 else 49000),int(current.expires_ms))
		check("mod component retains its own next phase "+r.id,r.periodic,current.periodic)
	var rng: Dictionary = core.randomness.snapshot(); var builds: int = host.controller.providers.magic_data.builds
	var current: Dictionary = core.timed_effects.persistence.capture_state(); var start := Time.get_ticks_usec()
	for i in 1000:
		core.health_effects.model(ALIAS); core.timed_effects.calendar_next_due({"endpoint":int(core.calendar.query().timestamp)+1000,"reason":"eligible-simulation"})
	observations.point_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-start,"composition":"Complete current adapters/classic catalog; repeated mod sources and two actual NPCs"}
	check("periodic point queries rebuild no whole catalog",builds,host.controller.providers.magic_data.builds)
	check("periodic point queries draw no RNG",rng,core.randomness.snapshot())
	check("periodic point queries change no source",current,core.timed_effects.persistence.capture_state())
	var forged := {"session":scope,"actor":actor,"operation":"forged","record":rows[0],"initial":{}}
	check("foreign owner cannot submit a pulse",false,core.health_effects.periodic.run(RefCounted.new(),forged).ok)
	check("actual owner cannot replay an unassigned pulse",false,core.health_effects.periodic.run(core.timed_effects,forged).ok)
	var invalid: Dictionary = current.duplicate(true)
	invalid.states[actor].values()[0].periodic.fixed_raw += 1
	check("native rejects incoherent accepted comparison power",false,core.timed_effects.persistence.save_validate(invalid).ok)
	selected_remove([rows[0].id],"review-one-component")
	check("selected removal preserves sibling component",1,effect_rows(ALIAS).size())
	var sibling: Dictionary = effect_rows(ALIAS)[0].duplicate(true); count = outcomes.size(); rng = core.randomness.snapshot()
	check("loose interval reaches actual scheduled payload",true,advance_to(int(sibling.periodic.next_ms)))
	check("only surviving mod component pulses",count+1,outcomes.size())
	check("loose fixed mode reaches actual RNG consumer",rng.sources.magic.logical_count,core.randomness.snapshot().sources.magic.logical_count)
	if stage != "native": clear_periodic()
	await removed_caster_check()
func removed_caster_check() -> void:
	var scope: String = core.snapshot().session
	var actors: Array = core.enemies.sensory_roster(scope); actors.sort()
	check("review has two actual resident NPCs",2,actors.size())
	if actors.size() != 2: return
	var caster: String = actors[0]; var target: String = actors[1]
	check("dormant caster initializes through its actual AI binding",true,core.enemy_spells._binding(caster).ok)
	check("dormant recipient initializes through its actual AI binding",true,core.enemy_spells._binding(target).ok)
	var ctx: Dictionary = core.casting.world.context()
	var aim := {"origin":ctx.poses[caster].eye,"direction":(ctx.poses[target].position-ctx.poses[caster].eye).normalized()}
	# The retained classic markers can sit on opposite sides of a wall. This
	# lifetime test controls occlusion only; actors, poses, casting, CHAR, reaction
	# and retirement remain actual owners. Real delivery has separate evidence.
	var original_world: RefCounted = core.casting.world
	var empty_world := World3D.new()
	var controlled := GeometryWorld.new(shell); controlled.fixed = ctx.duplicate(); controlled.fixed.space = empty_world.direct_space_state
	core.casting.world = controlled
	var prepared: Dictionary = npc_selection(caster,"review-touch-wound",aim)
	observations.touch_prepared = prepared
	check("mod-assigned shared NPC touch spell prepares",true,prepared.ok)
	if not prepared.ok: core.casting.world = original_world; return
	check("shared NPC touch spell deliberately starts",true,attempt_cast(caster).ok)
	check("actual touch damage admission settles",true,tick(200).ok)
	check("actual touch recovery settles",true,tick(100).ok)
	core.casting.world = original_world
	var rows := periodic_rows(target)
	check("mod damage is attached to the actual NPC recipient",1,rows.size())
	if rows.is_empty(): return
	if stage == "native":
		# Native population retains its real death/source/corpse facts. Coordinator
		# cancellation alone is not a qualified WORLD population save boundary.
		check("native caster defeat uses actual CHAR",true,set_pool(caster,"health",0).ok)
		check("defeated caster's own timed state retires",true,core.timed_effects.drain_retirements().ok)
		await frames(3) # Real remains preparation is deliberately deferred from CHAR.
		check("native writer waits for actual remains preparation",[],core.corpses.pending_preparations(scope))
	else:
		for op: String in core.enemies._residents.keys():
			var resident: Dictionary = core.enemies._residents[op]
			if resident.actor == caster: check("original caster removal uses actual owner","cancelled",core.enemies.cancel(resident.owner.get_ref(),scope,op).get("kind"))
	var before: int = core.actors.vital_projection(scope,target).current.health
	var settled := advance_to(int(rows[0].periodic.next_ms))
	check("accepted NPC damage settles after original caster disappears",true,settled)
	check("removed caster cannot strand applied NPC health",before-1,int(core.actors.vital_projection(scope,target).current.health))
	check("removed caster attribution survives",caster,outcomes.back().caster)
	check("removed caster creates no fresh reaction receipt",{},core.sensing._outcomes)
	observations.removed_caster = {"caster":caster,"target":target,"settled":settled,"outcome":outcomes.back()}
func native_checks() -> void:
	await review_checks()
	await super.native_checks()
func current_timed_facts() -> Dictionary:
	var r := super.current_timed_facts(); var npcs := {}
	for actor: String in core.enemies.sensory_roster(core.snapshot().session): npcs[actor] = core.actors.vital_projection(core.snapshot().session,actor).current
	r["npc_pools"] = npcs
	return r
func run(h: Control, input: Dictionary) -> Dictionary:
	if input.stage != "invalid": return await super.run(h,input)
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("invalid periodic override rejects complete candidate",false,host.controller.prepared_content.ok)
	check("invalid interval reports its actual validator",true,str(host.controller.prepared_content.get("issues",[])).contains("Periodic health requires"))
	check("invalid candidate never enters a session","",core.snapshot().session)
	observations.issues = host.controller.prepared_content.get("issues",[])
	return result()

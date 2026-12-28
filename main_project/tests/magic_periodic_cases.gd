extends "res://tests/magic_timed_cases.gd"
## Actual paid casts, typed health and chronological work; controlled data/pools only.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-periodic-v1"; return r
func install_timed() -> void:
	super.install_timed()
	var root: String = host.controller.mods.root.path_join("Mods/Periodic")
	var package := manifest("periodic.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["spells.json","scenario.json"]
	package.capabilities = ["data.magic-definitions-v1","data.m2-scenario-v1"]
	var extra := [authored("periodic-self-damage","self","fire",[periodic_component("damage-health-over-time",2,3)])]
	if stage not in ["basic","rest"]: install_periodic_models(root,package,extra)
	if stage == "npc":
		package.content.append("actor.json"); package.capabilities.append("data.npc-archetypes-v1")
		write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":["enemy-regeneration","enemy-lingering-flame"]}}}]}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":extra}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for spell: Dictionary in extra:
		if spell.value.kind == "spell": grants.append({"spell":spell.id,"source":"periodic-fixture","protected":false})
	if stage == "rest": grants.append({"spell":"timed-self-paralysis","source":"timed-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "periodic.fixture" and e.enabled): host.controller.mods.edit("periodic.fixture","toggle")
func install_periodic_models(root: String, package: Dictionary, extra: Array) -> void:
	package.capabilities.append_array(["data.magic-timed-v1","data.magic-casting-v1"])
	package.content.append_array(["models.json","costs.json"])
	var models := []; var costs := []; var definitions := []
	var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries.filter(func(e: Dictionary): return e.id == "regenerate-health")[0].value
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries.filter(func(e: Dictionary): return e.id == "regenerate-health")[0].value
	var cost: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_costs.json")).entries.filter(func(e: Dictionary): return e.id == "regenerate-health")[0].value
	for timing in [["pulse-seconds","calendar",10000,"advance"],["pulse-frozen-clock","calendar",10000,"freeze"],["pulse-gameplay-clock","gameplay",1000,"advance"]]:
		models.append({"id":timing[0],"value":{"schema":"magic-timed-v1","kind":"timing","value":{"clock":timing[1],"alignment":"relative","unit_ms":timing[2],"simulated":timing[3]},"provenance":{"fixture":"Explicit supported pulse clock"}}})
	for spec in [["extend","extend","pulse-seconds","per-tick",1],["refresh","refresh","pulse-seconds","per-tick",1],["independent","independent","pulse-seconds","per-tick",1],["replace","replace","pulse-seconds","per-tick",1],["strong","strongest","pulse-seconds","per-tick",1],["fixed","extend","pulse-seconds","fixed",2],["gameplay","extend","pulse-gameplay-clock","per-tick",1],["frozen","extend","pulse-frozen-clock","per-tick",1],["damage","extend","pulse-seconds","per-tick",1],["long","extend","calendar-seconds","per-tick",1]]:
		var id: String = "pulse-"+spec[0]
		var p: Dictionary = template.duplicate(true); p.value.timing = spec[2]; p.value.stacking = spec[1]; p.value.pulse.magnitude = spec[3]; p.value.pulse.interval_units = spec[4]
		var d: Dictionary = definition.duplicate(true); d.variants = [id+".default"]
		var price: Dictionary = cost.duplicate(true)
		if spec[0] == "long": price.value.components.duration.a = 0 # Explicit affordable test cost, normal minimum/payment still applies.
		if spec[0] == "damage": p.value.action = "damage-over-time"; p.value.school = "destruction"; d.provider = "magic.timed-damage-over-time"; price.value.school = "destruction"
		models.append({"id":id,"value":p}); definitions.append({"id":id,"value":d}); costs.append({"id":id,"value":price})
		for suffix in (["weak","strong"] if spec[0] == "strong" else [""]):
			var amount := 7 if suffix == "strong" else 2
			var units := 2 if suffix == "strong" else 6
			if spec[0] == "long": units = 3001
			var component_ := periodic_component(id,amount,units)
			if spec[0] == "fixed": component_.settings.magnitude.base_max = 9
			extra.append(authored("periodic-"+spec[0]+("-"+suffix if not suffix.is_empty() else ""),"self","fire" if spec[0] == "damage" else "magic",[component_]))
	extra.append(authored("periodic-zero","self","magic",[periodic_component("pulse-extend",2,0)]))
	extra.append(authored("periodic-cohort","self","magic",[periodic_component("pulse-independent",2,6),periodic_component("pulse-independent",2,6)]))
	extra.append(authored("periodic-lethal","self","fire",[periodic_component("pulse-damage",12,6)]))
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":models}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	# Definitions and authored spells share one atomic candidate.
	extra.append_array(definitions)
func periodic_component(effect: String, amount: int, units: int) -> Dictionary:
	return {"effect":effect,"variant":effect+".default","settings":{"duration":{"base":units,"plus":0,"per_level":1},"magnitude":{"base_min":amount,"base_max":amount,"plus_min":0,"plus_max":0,"per_level":1}}}
func advance_to(timestamp: int) -> bool:
	for i in 600:
		var clock: Dictionary = core.calendar.query()
		if int(clock.timestamp) >= timestamp: return true
		var ms: int = clampi(ceili(float(timestamp-int(clock.timestamp))*1000000.0/float(clock.rate_units)),1,1000)
		var step := tick(ms)
		if not step.ok: observations.time_failure = step; return false
	return false
func periodic_rows(actor := "") -> Array:
	if actor.is_empty(): actor = core.player_actor
	return core.timed_effects._states.get(actor,{}).values().filter(func(r: Dictionary): return r.has("periodic"))
func clear_periodic() -> void:
	var ids: Array = core.timed_effects._states.get(core.player_actor,{}).keys()
	if not ids.is_empty(): selected_remove(ids,"clear-periodic-"+str(core.timed_effects._serial))
func native_checks() -> void:
	check("visit prepared before snapshot",true,core.automap.ensure().ok)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var actor: String = core.player_actor
	check("native initial health setup",true,set_pool(actor,"health",20).ok)
	await cast_checked("periodic-extend"); await cast_checked("periodic-extend"); await cast_checked("periodic-damage")
	var next: int = periodic_rows().map(func(r: Dictionary): return int(r.periodic.next_ms)).min()
	check("native writer settles a real pulse",true,advance_to(next))
	refill()
	var expected := current_timed_facts()
	check("captured periodic payload stays inside native JSON domain",true,preload("res://scripts/save/bounded_json.gd").plain(expected.effects))
	check("settled periodic native state validates",true,core.timed_effects.persistence.save_validate(expected.effects).ok)
	check("periodic format is explicit v5","magic-timed-native-v5",expected.effects.schema)
	var invalid: Dictionary = expected.effects.duplicate(true)
	invalid.states[actor].values()[0].periodic.magnitude = {}
	check("malformed captured magnitude rejects safely",false,core.timed_effects.persistence.save_validate(invalid).ok)
	invalid = expected.effects.duplicate(true); invalid.states[actor].values()[0].periodic.next_ms = "-1"
	check("invalid next phase rejects safely",false,core.timed_effects.persistence.save_validate(invalid).ok)
	invalid = expected.effects.duplicate(true); invalid.states[actor].values()[0].periodic.level = 0
	check("missing captured power rejects safely",false,core.timed_effects.persistence.save_validate(invalid).ok)
	var slot := await save_named("Periodic health effects")
	check("actual periodic native snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot()}; return
	expected.identity = slot
	write(sandbox.path_join("periodic-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	var reference := elapsed_reference(false)
	write(sandbox.path_join("pulse-reference.json"),JSON.stringify(reference,"",true,true))
	_native_origin = core.snapshot().session; _pause_native = true
	var count: int = outcomes.size(); var starts: int = ai_starts.size()
	await load_slot(slot)
	check("periodic native restore is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	expected.erase("identity")
	check("native restores captured power, health and exact next phases",expected,current_timed_facts())
	check("native replays no initial or completed pulse",count,outcomes.size())
	check("native starts no synthetic cast",starts,ai_starts.size())
	await restored_pulse_check()
func restored_pulse_check() -> void:
	var rows := []
	for records: Dictionary in core.timed_effects._states.values():
		for r: Dictionary in records.values():
			if r.has("periodic"): rows.append(r)
	var next: int = rows.map(func(r: Dictionary): return core.timed_effects._pulse_due(r)).min()
	var due: int = rows.filter(func(r: Dictionary): return core.timed_effects._pulse_due(r) == next and next < core.timed_effects._due(r)).size()
	var count: int = outcomes.size()
	check("restored next pulse settles",true,advance_to(next))
	check("restore resumes only genuinely due pulses",count+due,outcomes.size())
	clear_periodic()
	check("restored explicit removal releases current work",true,core.timed_effects.capture_ready())
func native_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("periodic-native-expected.json")))
	check("fresh reader receives periodic save facts",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	_native_origin = ""; _pause_native = true
	await load_slot(expected.identity)
	check("fresh process periodic restore is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	expected.erase("identity")
	check("fresh process restores exact current periodic facts",expected,current_timed_facts())
	check("fresh process replays no health operation",[],outcomes)
	check("fresh process replays no cast",[],ai_starts)
	var reference: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("pulse-reference.json")))
	check("sequential reference available",true,reference.ok)
	if reference.ok: check("budgeted cold run matches uninterrupted play",reference.value,elapsed_reference(true))

func elapsed_reference(budgeted: bool) -> Dictionary:
	var t: RefCounted = core.timed_effects
	# GAD-06 starts a new stream on load. Count only the compared interval.
	var initial: int = core.randomness.snapshot().sources.magic.logical_count
	check("fresh load starts without resampling" if budgeted else "two startups and one genuine pulse",0 if budgeted else 6,initial)
	var count := outcomes.size()
	var due: int = periodic_rows().map(func(r): return t._pulse_due(r)).min()
	check("first post-save pulse",true,advance_to(due))
	check("no replay or lost phase",count+1,outcomes.size())
	# Begin another real effect after the first boundary. Compare the
	# same loiter interval one dispatch at a time and at ordinary budget.
	selected_remove([effect_rows("pulse-damage")[0].id],"release-damage")
	check("staggered cast",true,begin_spell("periodic-independent").ok and tick(200).ok and tick(100).ok)
	retire_fixture_enemy()
	var scheduler: RefCounted = core.calendar.scheduler
	var normal: int = scheduler.budget
	if budgeted: scheduler.budget = 1
	var result := drive_rest()
	scheduler.budget = normal
	var trace := []
	for event: Dictionary in outcomes.slice(count):
		trace.append([event.effect,event.tick,event.cast,event.actual,event.requested])
	check("all merged and staggered lifetimes settle",true,periodic_rows().is_empty() and t.capture_ready() and not core.calendar.pending())
	var clock: Dictionary = core.calendar.query()
	check("two draws for each genuine payload",34,int(core.randomness.snapshot().sources.magic.logical_count)-initial)
	return {"facts":current_timed_facts(),"terminal":result.terminal,"trace":trace,
		"timestamp":str(clock.timestamp),"fraction":clock.fraction,"draws":int(core.randomness.snapshot().sources.magic.logical_count)-initial}

func retry_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	check("retry health setup",true,set_pool(actor,"health",20).ok)
	refill(); check("initial recovery cast starts",true,begin_spell("periodic-extend").ok)
	core.health_effects.periodic.faults.after_intake = true
	check("initial committed intake can lose acknowledgement",false,tick(200).ok)
	var before: int = health(); var draws: int = core.randomness.snapshot().sources.magic.logical_count
	check("unfinished initial pulse blocks native capture",false,core.health_effects.capture_ready())
	core.gates.release(hold,"casting-test"); hold = 0
	shell.retry_magic_timing()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("initial retry cannot repeat healing",before,health())
	check("initial retry cannot redraw magnitude",draws,int(core.randomness.snapshot().sources.magic.logical_count))
	check("initial result releases to the casting consumer",true,core.timed_effects.capture_ready() and core.health_effects.periodic.work.is_empty())
	check("initial retry recovery settles",true,tick(100).ok)
	for fault in ["intake","reaction","dispatch"]:
		var row: Dictionary = periodic_rows()[0].duplicate(true)
		if fault == "intake": core.health_effects.periodic.faults.after_intake = true
		elif fault == "reaction": core.provider.lose_notice = true
		else: core.timed_effects.faults.after_expiry = true
		check("scheduled "+fault+" loss enters TIME recovery",false,advance_to(int(row.periodic.next_ms)))
		check("scheduled recovery retains actual TIME work",true,core.calendar.pending())
		before = health(); draws = core.randomness.snapshot().sources.magic.logical_count
		var count: int = outcomes.size(); var interval: int = core._calendar_current.interval
		core.gates.release(hold,"casting-test"); hold = 0
		var recovered: Dictionary = shell.retry_calendar_settlement()
		hold = core.gates.acquire("casting-test",scope,["simulation"])
		check("scheduled "+fault+" exact recovery settles",true,recovered.ok)
		check("scheduled retry cannot repeat healing "+fault,before,health())
		check("scheduled retry cannot reroll "+fault,draws,int(core.randomness.snapshot().sources.magic.logical_count))
		check("scheduled retry retains original interval "+fault,interval,core._calendar_current.interval)
		check("scheduled notice delivers once "+fault,count+(0 if fault == "dispatch" else 1),outcomes.size())
		check("scheduled phase advances once "+fault,int(row.periodic.sequence)+1,int(periodic_rows()[0].periodic.sequence))
		check("scheduled result releases "+fault,true,core.timed_effects.capture_ready() and core.health_effects.periodic.work.is_empty())
	clear_periodic()
func death_checks() -> void:
	retire_fixture_enemy()
	check("lethal periodic setup uses actual CHAR",true,set_pool(core.player_actor,"health",14).ok)
	await cast_checked("periodic-lethal")
	check("initial damage leaves the actual player alive",2,health())
	var row: Dictionary = periodic_rows()[0].duplicate(true)
	core.gates.release(hold,"casting-test"); hold = 0
	check("lethal loiter opens",true,core.rest.open_menu().ok)
	check("lethal loiter starts","started",core.rest.start("loiter","1").get("kind"))
	for i in 2000:
		if not core.rest.active() or core.rest.projection().phase == "failed": break
		core.rest.advance(0.05,true)
	var outcome: Dictionary = core.rest.projection(); observations.lethal_rest = outcome
	check("real periodic damage confirms player death","dead",core.snapshot().status)
	check("periodic death stops at the real due timestamp",int(row.periodic.next_ms),int(core.calendar.query().timestamp))
	check("death reports truthful actual rest duration","death",outcome.terminal)
	check("death stops future regeneration/damage state",[],periodic_rows())
	check("lethal processing releases its actual CHAR receipt",0,core.actors._actors[core.player_actor].record.vitals.receipt_count)
	check("lethal periodic work releases after TIME acceptance",true,core.timed_effects.capture_ready() and core.health_effects.periodic.work.is_empty())
func elapsed_checks() -> void:
	retire_fixture_enemy()
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	var practice: Dictionary = core.actors.activity_projection(core.snapshot().session,core.player_actor).practice.duplicate(true)
	var started_usec := Time.get_ticks_usec()
	if not await cast_checked("periodic-long"): return
	var rest := drive_rest()
	observations.elapsed = {"outcome":rest,"elapsed_usec":Time.get_ticks_usec()-started_usec,"payloads":outcomes.size(),"input":"One authorized hour of actual loiter; 3001-second relative regeneration, no enemies"}
	check("long elapsed operation actually completes","completed",rest.get("terminal","missing"))
	check("long duration has no 2880-round truncation",3001,outcomes.size())
	check("every genuine long-interval pulse draws its assigned magnitude",draws+6002,int(core.randomness.snapshot().sources.magic.logical_count))
	check("long interval has only one paid-cast practice",int(practice.restoration)+1,int(core.actors.activity_projection(core.snapshot().session,core.player_actor).practice.restoration))
	check("long interval expires without a receipt history",true,core.timed_effects._states.is_empty() and core.health_effects.periodic.work.is_empty() and core.actors._actors[core.player_actor].record.vitals.receipt_count == 0)
func npc_checks() -> void:
	var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	if DisplayServer.get_name() != "headless": face_npc(npc)
	check("NPC regeneration wound uses actual CHAR",true,set_pool(npc,"health",1).ok)
	var mana_before: int = core.actors.vital_projection(scope,npc).current.magicka
	var saw_flight := false; var captured := false
	for i in 270:
		var step := tick(50)
		if not step.ok: observations.ai_failure = step; break
		if DisplayServer.get_name() != "headless" and not shell.spell_presentation.pending_audio.is_empty(): await present_frames()
		if not core.casting._flights.is_empty():
			saw_flight = true
			if DisplayServer.get_name() != "headless" and not captured:
				face_npc(npc)
				await frames(2); await shot("periodic-enemy-projectile"); captured = true
		if outcomes.any(func(e: Dictionary): return e.caster == npc and e.action == "heal" and int(e.get("tick",0)) > 0) and outcomes.any(func(e: Dictionary): return e.caster == npc and e.action == "damage" and int(e.get("tick",0)) > 0): break
	check("real AI periodic intervals settle",false,observations.has("ai_failure"))
	check("real AI chooses useful regeneration first","enemy-regeneration",ai_starts[0].spell if not ai_starts.is_empty() else "")
	check("AI regeneration initial payload reaches its own health",true,outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == npc and e.action == "heal" and e.get("tick") == 0 and e.actual > 0))
	check("AI regeneration continues through actual TIME",true,outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == npc and e.action == "heal" and int(e.get("tick",0)) > 0))
	check("AI offensive spell releases an actual projectile",true,saw_flight)
	check("AI projectile admits damage over time on the real player",true,outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == core.player_actor and e.action == "damage" and e.get("tick") == 0))
	check("AI accepted damage continues through shared timed hooks",true,outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == core.player_actor and e.action == "damage" and int(e.get("tick",0)) > 0))
	check("AI pays normal casting magicka",true,core.actors.vital_projection(scope,npc).current.magicka < mana_before)
	check("periodic casts publish actual casting AV cues",true,shell.spell_presentation._after_sequence > 0)
	if DisplayServer.get_name() != "headless":
		check("periodic casts submit actual AV release/impact audio",true,shell.spell_presentation.submissions.release > 0 and shell.spell_presentation.submissions.impact > 0)
		observations.presentation = {"submissions":shell.spell_presentation.submissions.duplicate(),"diagnostics":shell.spell_presentation.diagnostics.duplicate(true)}
	var player_rows: Array = periodic_rows().duplicate(true)
	retire_fixture_enemy()
	check("caster removal preserves independently accepted periodic effects",player_rows,periodic_rows())
	var count: int = outcomes.size()
	if not player_rows.is_empty(): check("removed caster's next accepted tick settles",true,advance_to(int(player_rows[0].periodic.next_ms)))
	check("removed caster remains the attributed source",true,outcomes.size() > count and outcomes.back().caster == npc)
	clear_periodic()
	observations.ai_starts = ai_starts.duplicate(true); observations.outcomes = outcomes.duplicate(true)
func present_frames() -> void:
	var clock: Dictionary = core.calendar.query(); var random: Dictionary = core.randomness.snapshot()
	core.gates.release(hold,"casting-test"); hold = 0
	await frames(2)
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("presentation frames add no owner time",clock,core.calendar.query())
	check("presentation frames draw no gameplay RNG",random,core.randomness.snapshot())
func face_npc(actor: String) -> void:
	var ctx: Dictionary = core.casting.world.context()
	if not ctx.ok or not ctx.poses.has(actor): return
	var camera: Camera3D = shell.view.camera
	var direction: Vector3 = (ctx.poses[actor].eye-camera.global_position).normalized()
	if camera.get_parent() is Node3D: direction = camera.get_parent().global_basis.inverse()*direction
	check("review facing goes through actual view owner",true,shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(clampf(direction.y,-1,1)))}))
func timing_checks() -> void:
	var actor: String = core.player_actor
	var count: int = outcomes.size()
	await cast_checked("periodic-zero")
	check("zero duration creates no payload",count,outcomes.size())
	check("zero duration creates no timer",[],periodic_rows())
	for policy in ["extend","refresh","independent","replace"]:
		await cast_checked("periodic-"+policy)
		var old: Dictionary = periodic_rows()[0].duplicate(true)
		count = outcomes.size(); var draws: int = core.randomness.snapshot().sources.magic.logical_count
		await cast_checked("periodic-"+policy)
		var rows := periodic_rows()
		if policy in ["extend","refresh"]:
			check(policy+" has no new initial payload",count,outcomes.size())
			check(policy+" has no magnitude reroll",draws,int(core.randomness.snapshot().sources.magic.logical_count))
			check(policy+" preserves source identity",old.id,rows[0].id)
			check(policy+" preserves next phase",old.periodic,rows[0].periodic)
			check(policy+" lifetime uses its declared rule",true,int(rows[0].expires_ms) == int(old.expires_ms)+60000 if policy == "extend" else int(rows[0].expires_ms) > int(old.expires_ms))
			var timed: RefCounted = core.timed_effects
			check(policy+" preserves both owners",2,rows[0].portions.size())
			var view: Dictionary = timed.disclosed_effects(core.snapshot().session,actor)
			check(policy+" owners have inspectable deadlines",true,view.groups.any(func(g): return not g.compact and g.components.size()==2 and g.components[1].id == rows[0].portions[1].id and g.components[1].lifetime.contains("queued") == (policy == "extend")))
			var captured: Dictionary = timed.persistence.capture_state()
			check(policy+" merged state validates",true,timed.persistence.save_validate(captured).ok)
			captured.states[actor][old.id].portions[1].id = rows[0].portions[0].id
			check(policy+" forged ownership fails",false,timed.persistence.save_validate(captured).ok)
			selected_remove([rows[0].portions[1].id],"drop-"+policy)
			var surviving: Dictionary = periodic_rows()[0]
			check(policy+" leaves exact original deadline and phase",[old.expires_ms,old.expires_fraction,old.periodic],[surviving.expires_ms,surviving.expires_fraction,surviving.periodic])
			check(policy+" releases consumed portion",1,surviving.portions.size())
		elif policy == "independent":
			check("independent has two live contributions",2,rows.size())
			check("independent grants its own initial payload",count+1,outcomes.size())
		else:
			check("replacement leaves one contribution",1,rows.size())
			check("replacement changes source identity",true,old.id != rows[0].id)
			check("replacement grants its own initial payload",count+1,outcomes.size())
		clear_periodic()
	await cast_checked("periodic-strong-strong")
	var strong: Dictionary = periodic_rows()[0].duplicate(true)
	count = outcomes.size(); var rng: int = core.randomness.snapshot().sources.magic.logical_count
	await cast_checked("periodic-strong-weak")
	var weak: Dictionary = periodic_rows().filter(func(r: Dictionary): return r.id != strong.id)[0].duplicate(true)
	check("suppressed source grants no initial payload",count,outcomes.size())
	check("accepted suppressed source rolls comparison power once",rng+2,int(core.randomness.snapshot().sources.magic.logical_count))
	check("weak source is disclosed as suppressed",true,core.timed_effects.disclosed_effects(core.snapshot().session,actor).groups.any(func(g: Dictionary): return g.components.any(func(r: Dictionary): return r.id == weak.id and r.suppressed)))
	check("suppressed phase advances without payload",true,advance_to(int(weak.periodic.next_ms)))
	check("only the stronger source pulsed",count+1,outcomes.size())
	check("suppressed source advances its phase",1,int(core.timed_effects._states[actor][weak.id].periodic.sequence))
	check("stronger source expires normally",true,advance_to(int(strong.expires_ms)))
	count = outcomes.size(); rng = core.randomness.snapshot().sources.magic.logical_count
	check("resuming weak source gets no fresh initial payload",true,not core.timed_effects._states[actor].has(strong.id))
	check("resumed source waits for its next real phase",true,advance_to(int(core.timed_effects._states[actor][weak.id].periodic.next_ms)))
	check("resumed source has one real pulse",count+1,outcomes.size())
	check("resumed source rerolls only its actual pulse",rng+2,int(core.randomness.snapshot().sources.magic.logical_count))
	clear_periodic()
	await cast_checked("periodic-fixed")
	var fixed: Dictionary = periodic_rows()[0].duplicate(true)
	var raw: int = outcomes.back().requested; rng = core.randomness.snapshot().sources.magic.logical_count
	check("custom independent interval is two units",20000,int(fixed.periodic.next_ms)-int(fixed.expires_ms)+60000)
	check("fixed-mode real pulse settles",true,advance_to(int(fixed.periodic.next_ms)))
	check("fixed mode retains actual initial magnitude",raw,outcomes.back().requested)
	check("fixed mode uses no new magnitude RNG",rng,int(core.randomness.snapshot().sources.magic.logical_count))
	clear_periodic()
	await cast_checked("periodic-gameplay")
	var gameplay: Dictionary = periodic_rows()[0].duplicate(true)
	check("gameplay seconds use captured normal conversion",12000,int(gameplay.periodic.next_ms)-int(gameplay.expires_ms)+72000)
	check("gameplay pulse settles",true,advance_to(int(gameplay.periodic.next_ms)))
	clear_periodic()
	retire_fixture_enemy()
	await cast_checked("periodic-frozen")
	var frozen: Dictionary = periodic_rows()[0].duplicate(true)
	count = outcomes.size(); var now: int = core.calendar.query().timestamp
	var rest := drive_rest(); observations.frozen_rest = rest
	check("frozen effect executes no simulated payload",count,outcomes.size())
	check("frozen lifetime shifts by actual elapsed",int(frozen.expires_ms)+int(core.calendar.query().timestamp)-now,int(periodic_rows()[0].expires_ms))
	check("frozen next phase shifts by actual elapsed",int(frozen.periodic.next_ms)+int(core.calendar.query().timestamp)-now,int(periodic_rows()[0].periodic.next_ms))
	clear_periodic()
	await cast_checked("periodic-damage")
	var hit: Dictionary = periodic_rows()[0].duplicate(true)
	count = outcomes.size(); rest = drive_rest(); observations.damage_rest = rest
	check("real damage interrupts explicit loiter","interrupted",rest.terminal)
	check("damage stops loiter at its actual pulse",int(hit.periodic.next_ms),int(core.calendar.query().timestamp))
	check("interrupted loiter has one health pulse",count+1,outcomes.size())
	clear_periodic()
	await cast_checked("periodic-cohort")
	var due_sample := cost_start()
	count = outcomes.size()
	check("coincident pulses settle",true,advance_to(int(periodic_rows()[0].periodic.next_ms)))
	cost_end("pair",due_sample)
	check("two genuine pulses",count+2,outcomes.size())
	clear_periodic()
	for i in 12:
		if not await cast_checked("periodic-independent"): return
		if i in [0,11]: effect_costs("sources-"+str(i+1))
	var sample := cost_start()
	clear_periodic()
	cost_end("retire",sample)
func open_rest_checked(label_: String) -> bool:
	var clock: Dictionary = core.calendar.query(); var pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current
	var random: Dictionary = core.randomness.snapshot()
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	await press(KEY_R); shell.deliver_input(); await frames(2)
	observations["rest-"+label_] = {"window":shell.windows.top().get("window",""),"feedback":shell.rest_view.feedback,"eligibility":shell.rest_view._eligibility.duplicate(true),"timed_revision":core.timed_effects._revision,"pending_health":core.health_effects._pending.size(),"casting_quiet":core.casting.rest_quiet()}
	check("stock R opens normal rest selection "+label_,"rest",shell.windows.top().get("window"))
	check("rest inspection advances no calendar "+label_,clock,core.calendar.query())
	check("rest inspection changes no pools "+label_,pools,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
	check("rest inspection draws no RNG "+label_,random,core.randomness.snapshot())
	await shot("rest-"+label_)
	var allowed: bool = shell.windows.top().get("window") == "rest"
	if not allowed and shell.rest_view.active(): shell.rest_view.close()
	return allowed
func rest_admission_checks() -> void:
	retire_fixture_enemy() # Isolate eligibility from a legitimate nearby threat.
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	check("fresh session has no timed contributions",{},core.timed_effects._states)
	check("fresh timed owner has performed no publication",0,core.timed_effects._revision)
	var packet := {"session":scope,"actor":actor,"activity":"admission","mode":"loiter","timestamp":core.calendar.query().timestamp,"phase":"start","content":core.rest._content}
	var guard: Dictionary = core.rest.participants.call_checked("magic-timed","rest_query",packet)
	observations.initial_timed_guard = guard
	check("actual required empty MAGIC guard is current",true,guard.ok)
	check("actual empty MAGIC guard uses a valid positive revision",true,guard.get("value",{}).get("revision",0) > 0)
	var initial_guard_revision: int = guard.get("value",{}).get("revision",0)
	if await open_rest_checked("fresh-empty-effects"): shell.rest_view.close()
	var maximum: int = core.actors.vital_projection(scope,actor).maximum.health
	check("healing deficit setup uses actual CHAR",true,set_pool(actor,"health",maximum-10).ok)
	refill(); var before: int = health()
	await press(KEY_F); shell.deliver_input(); await frames(2)
	check("stock Cast Spell opens actual spellbook",true,shell.spellbook_view.active())
	if not shell.spellbook_view.active(): return
	shell.spellbook_view.highlight(selection(actor,"starter-lesser-healing").entry)
	shell.spellbook_view.activate("ready"); await frames(2)
	check("stock Ready begins actual instant healing",true,core.casting.casting(actor))
	check("unfinished casting remains an ordinary rest restriction","restricted",core.rest.query("loiter").get("reason"))
	check("instant healing releases through actual casting",true,tick(200).ok)
	check("actual casting recovery completes",true,tick(100).ok)
	check("instant healing reaches the real health pool",true,health() > before)
	check("instant healing has no outstanding delivery",true,core.health_effects._pending.is_empty() and core.casting.rest_quiet())
	check("instant healing has not created a timed contribution",{},core.timed_effects._states)
	check("instant healing has not fabricated a source publication",0,core.timed_effects._revision)
	if not await open_rest_checked("after-instant-healing"): return
	for mode_: String in ["timed","healed","loiter"]: check("settled healing allows actual rest mode "+mode_,"allowed",core.rest.query(mode_).get("kind"))
	var count: int = outcomes.size(); var now: int = core.calendar.query().timestamp
	var mana_before: int = mana()
	core.gates.release(hold,"casting-test"); hold = 0
	shell.rest_view.choose("timed")
	check("stock sleep choice opens actual duration prompt",true,shell.rest_view.prompt)
	shell.rest_view._edit.text = "1"; shell.rest_view.submit()
	check("stock duration confirmation starts real sleep",true,core.rest.active())
	for i in 2000:
		if not core.rest.active() or core.rest.projection().phase == "failed": break
		core.rest.advance(0.05,true)
	var outcome: Dictionary = core.rest.projection(); observations.sleep_after_healing = outcome
	check("sleep after instant healing completes","completed",outcome.get("terminal","missing"))
	check("sleep commits its actual hour",3600000,int(core.calendar.query().timestamp)-now)
	check("sleep restores spent magicka through actual CHAR recovery",true,mana() > mana_before)
	check("rest never replays the healing spell",count,outcomes.size())
	shell.rest_view.close()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	if not await cast_checked("timed-self-paralysis"): return
	check("real paralysis still blocks rest","restricted",core.rest.query("loiter").get("reason"))
	check("published conditions advance the guard revision",true,core.timed_effects.rest_query({}).revision > initial_guard_revision)
	await until_expiry()
	check("actual condition expiry restores rest","allowed",core.rest.query("loiter").get("kind"))
	core.gates.release(hold,"casting-test"); hold = 0
	await return_title()
	start_scenario(); await wait_entry(); await frames(3)
	check("another ordinary fresh session is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	retire_fixture_enemy()
	check("fresh-scope timed publication cursor resets",0,core.timed_effects._revision)
	if await open_rest_checked("fresh-scope-again"): shell.rest_view.close()
func basic_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var maximum: int = core.actors.vital_projection(scope,actor).maximum.health
	check("actual initial pool setup",true,set_pool(actor,"health",maxi(1,maximum-15)).ok)
	var before: int = health()
	if DisplayServer.get_name() != "headless":
		refill(); shell.focus_changed(true)
		await press(KEY_F); shell.deliver_input()
		check("stock Cast Spell action opens the book",true,shell.spellbook_view.active())
		shell.spellbook_view.highlight(selection(actor,"starter-regeneration").entry)
		shell.spellbook_view.activate("ready")
		await frames(2) # Stock automatic self-cast is a deferred owner handoff.
		check("stock Ready starts actual regeneration casting",true,core.casting.casting(actor))
		check("regeneration hand windup advances",true,tick(120).ok)
		await frames(2); await shot("periodic-regeneration-hands")
		check("actual regeneration uses HUD casting hands",3,shell.first_person_visuals.casting_hands.sampled_frame)
		check("regeneration initial release settles",true,tick(80).ok)
		check("regeneration recovery settles",true,tick(100).ok)
		await frames(2); await shot("periodic-regeneration-active")
		shell.vitals_view.open_details(); await frames(2); await shot("periodic-regeneration-details"); shell.vitals_view.close_details()
	else: await cast_checked("starter-regeneration")
	check("regeneration has exactly one initial payload",1,outcomes.size())
	if outcomes.size() != 1 or periodic_rows().is_empty(): return
	check("initial healing reaches CHAR",before+int(outcomes[0].actual),health())
	check("initial regeneration is attributed and periodic",true,outcomes[0].get("periodic",false) and outcomes[0].action == "heal")
	var r: Dictionary = periodic_rows()[0].duplicate(true)
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	var state: Dictionary = core.timed_effects.persistence.capture_state()
	for i in 20:
		core.timed_effects.disclosed_effects(scope,actor)
		core.health_effects.ai_useful(scope,actor,actor,core.magic.definition("starter-regeneration").spell,{"purpose":"heal-self","missing_health":1,"below_percent":100},selection(actor,"starter-regeneration"))
	check("inspection consumes no pulse RNG",draws,int(core.randomness.snapshot().sources.magic.logical_count))
	check("inspection preserves current periodic state",state,core.timed_effects.persistence.capture_state())
	shell.advance_calendar(1.0)
	check("ordinary pause advances no pulse",1,outcomes.size())
	check("first real shared pulse settles",true,advance_to(int(r.periodic.next_ms)))
	check("first real shared pulse occurs once",2,outcomes.size())
	check("scheduled pulse rolls fresh magnitude",draws+2,int(core.randomness.snapshot().sources.magic.logical_count))
	check("scheduled pulse uses captured attribution",r.caster,outcomes.back().caster)
	check("scheduled pulse uses a distinct operation",true,outcomes[0].operation != outcomes.back().operation)
	check("scheduled pulse advances scalar phase",1,int(periodic_rows()[0].periodic.sequence))
	check("second real shared pulse settles",true,advance_to(int(periodic_rows()[0].periodic.next_ms)))
	check("three rounds include initial plus two pulses",3,outcomes.size())
	check("cleanup boundary settles",true,advance_to(int(r.expires_ms)))
	check("cleanup applies no extra payload",3,outcomes.size())
	check("expired periodic state is released",[],periodic_rows())
	check("expired processing state is released",true,core.timed_effects.capture_ready() and core.health_effects.periodic.work.is_empty())
	check("full-health setup uses CHAR",true,set_pool(actor,"health",maximum).ok)
	await cast_checked("starter-regeneration")
	r = periodic_rows()[0].duplicate(true)
	check("full-health initial payload discards excess",0,outcomes.back().actual)
	check("full-health real tick still ages and settles",true,advance_to(int(r.periodic.next_ms)))
	check("full-health tick discards excess",0,outcomes.back().actual)
	check("ordinary damage does not end regeneration",true,set_pool(actor,"health",maximum-2).ok and not periodic_rows().is_empty())
	check("later genuine tick heals only actual missing health",true,advance_to(int(periodic_rows()[0].periodic.next_ms)))
	check("excess was not banked into overhealing",maximum,health())
	clear_periodic()
	check("damage setup uses actual CHAR",true,set_pool(actor,"health",maximum).ok)
	before = health(); var count: int = outcomes.size()
	await cast_checked("periodic-self-damage")
	check("damage over time applies initial damage",before-2,health())
	r = periodic_rows()[0].duplicate(true)
	check("all damage ticks and expiry settle",true,advance_to(int(r.expires_ms)))
	check("damage over time has three distinct payloads",count+3,outcomes.size())
	check("damage reaches actual health for every tick",before-6,health())
	check("pulse processing releases all CHAR receipts",0,core.actors._actors[actor].record.vitals.receipt_count)
	check("pulse processing releases all hostile reactions",{},core.sensing._outcomes)
	observations.outcomes = outcomes.duplicate(true)
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete periodic content validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.publication_failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(started); core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await native_reader()
		core.gates.release(hold,"casting-test"); hold = 0
		if core.snapshot().ready: await return_title()
		return result()
	start_scenario(); await wait_entry(); await frames(3)
	check("ordinary entry with periodic providers",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if stage == "timing": await timing_checks()
	elif stage == "native": await native_checks()
	elif stage == "retry": await retry_checks()
	elif stage == "death": await death_checks()
	elif stage == "npc": await npc_checks()
	elif stage == "elapsed": await elapsed_checks()
	elif stage == "rest": await rest_admission_checks()
	else: await basic_checks()
	core.gates.release(hold,"casting-test"); hold = 0
	# Exercise production scope retirement before the fixture's process quit,
	# including death. A forced SceneTree quit bypasses that owner contract.
	await return_title()
	check("production teardown retires the completed scope","",core.snapshot().session)
	return result()

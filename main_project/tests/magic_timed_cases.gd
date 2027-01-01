extends "res://tests/magic_health_cases.gd"
## Full ordinary adapters/geometry and real casting; only the encounter data is isolated.
var ai_starts := [] # Verification observations, not gameplay history.
func cost_start() -> Array:
	return [int(core.randomness.snapshot().sources.get("magic",{}).get("logical_count",0)),OS.get_static_memory_usage(),Time.get_ticks_usec()]

func cost_end(label: String, sample: Array) -> void:
	var elapsed := Time.get_ticks_usec()-int(sample[2])
	var delta := OS.get_static_memory_usage()-int(sample[1])
	if not observations.has("effect_cost"): observations.effect_cost = {}
	observations.effect_cost[label] = {"us":elapsed,"net_bytes":delta,"draws":int(core.randomness.snapshot().sources.get("magic",{}).get("logical_count",0))-int(sample[0]),"live":core.timed_effects._states.get(core.player_actor,{}).size(),"pending":core.health_effects._pending.size()}

func effect_costs(label: String) -> void:
	var a: RefCounted = core.timed_effects
	var scope: String = core.snapshot().session
	var actor: String = core.player_actor
	var packet := {"reason":"eligible-simulation","endpoint":core.calendar.query().timestamp}
	var peak := 0
	var sample := cost_start()
	for i in 128:
		var t := Time.get_ticks_usec()
		a.calendar_facade.next_due(packet)
		a.disclosed_effects_revision(scope,actor)
		peak = maxi(peak,Time.get_ticks_usec()-t)
	cost_end(label+"-idle128",sample)
	observations.effect_cost[label+"-idle128"].peak_us = peak
	sample = cost_start()
	var groups := 0
	for i in 16: groups = a.disclosed_effects(scope,actor).groups.size()
	cost_end(label+"-hud16",sample)
	observations.effect_cost[label+"-hud16"].groups = groups
func started(event: Dictionary) -> void:
	ai_starts.append({"actor":event.actor,"cast":event.cast,"spell":core.casting._casts.get(event.actor,{}).get("selection",{}).get("spell","")})
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-timed-v1"; r.stage = stage; return r
func configure(h: Control) -> void:
	super.configure(h)
	# The writer committed a classic path. Install before automatic startup
	# publication, while the registry is still unlocked.
	if h.fixture.fixture == "magic-timed-v1" and stage in ["native-reader","native-changed"]:
		var patch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries.filter(func(e): return e.id == "fortify-strength")[0].value.value
		patch.timing = "calendar-seconds"
		if stage == "native-reader": patch["continue_from"] = ["rounds"]
		write(sandbox.path_join("user/Overrides/continuation.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"fortify-strength","value":{"value":patch}}]}))
func install_timed() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/Timed")
	var package := manifest("timed.fixture")
	package.content = ["layout.json","scenario.json","spells.json","slot.json","tactics.json","melee.json","actor.json"]
	package.capabilities = ["data.layout-inputs-v1","data.m2-scenario-v1","data.magic-definitions-v1","data.npc-archetypes-v1","data.npc-spellcasting-v1","data.enemy-attacks-v1"]
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	layout.erase("population")
	write(root.path_join("layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout}}]}))
	var requirements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.requirements
	requirements.erase("population"); requirements.opponents = [{"slot":"timed-review","archetype":"dungeon-orc-shaman"}]
	var slot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/m2_encounter.json")).entries[0].value
	slot.layout = "packs/ph#privateers-hold"; slot.archetypes = ["dungeon-orc-shaman"]
	write(root.path_join("slot.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":[{"id":"timed-review","value":slot}]}))
	var tactics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
	for category in ["ranged","close","self"]: tactics[category].odds = {"numerator":1 if stage == "npc" else 0,"denominator":1}
	if stage == "npc": tactics.order = ["self","close","ranged","melee","bow"]; tactics.ranged.minimum = 0
	write(root.path_join("tactics.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":tactics}]}))
	var melee: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
	melee.reach = 0.01
	write(root.path_join("melee.json"),JSON.stringify({"domain":"combat.enemy-attacks","path":"profiles","operation":"add","entries":[{"id":"timed-review","value":melee}]}))
	var actor_patch := {"attack":"timed-review"}
	if stage == "npc": actor_patch["spells"] = {"mode":"explicit","tiers":[],"entries":["enemy-fortify-strength","enemy-paralysis","enemy-silence"]}
	write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":actor_patch}]}))
	var extra := []
	for pair in [["timed-self-paralysis","paralysis"],["timed-self-silence","silence"]]:
		var spell: Dictionary = authored(pair[0],"self","magic",[{"effect":pair[1],"variant":pair[1]+".default","settings":{"duration":{"base":3 if pair[1] == "paralysis" else 1,"plus":0,"per_level":1},"chance":{"base":100,"plus":0,"per_level":1}}}])
		extra.append(spell)
	var aid: Dictionary = authored("timed-aid","touch","magic",[{"effect":"free-action","variant":"free-action.default","settings":{"duration":{"base":1,"plus":0,"per_level":1}}}])
	extra.append(aid)
	if stage in ["native","native-reader","native-changed"]:
		package.capabilities.append("data.magic-casting-v1"); package.content.append("native-costs.json")
		var costs := []
		for id in ["paralysis","free-action"]:
			var parts := {"duration":{"offset":0,"a":1,"b":1}}
			if id == "paralysis": parts.chance = {"offset":0,"a":0,"b":1}
			costs.append({"id":id,"value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"thaumaturgy" if id == "paralysis" else "restoration","components":parts,"fixed":0},"provenance":{"fixture":"Explicit affordable mixed-source native case; real cost/payment still required"}}})
		write(root.path_join("native-costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":costs}))
		extra.append(authored("timed-native-suppressed","self","magic",[
			{"effect":"paralysis","variant":"paralysis.default","settings":{"duration":{"base":3,"plus":0,"per_level":1},"chance":{"base":100,"plus":0,"per_level":1}}},
			{"effect":"free-action","variant":"free-action.default","settings":{"duration":{"base":1,"plus":0,"per_level":1}}}]))
	# Traversal isolates a bad speed. Do not also break the Strength clock.
	if stage in ["boundaries","mod","invalid"] and host.fixture.fixture != "magic-traversal-v1":
		install_boundary_models(root,package,extra)
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for spell: Dictionary in extra: grants.append({"spell":spell.id,"source":"timed-fixture","protected":false})
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":extra}))
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"requirements":requirements,"magic":{"grants":grants}}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "timed.fixture" and e.enabled): host.controller.mods.edit("timed.fixture","toggle")
func tick(ms: int) -> Dictionary:
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	core.gates.release(hold,"casting-test"); hold = 0
	var settled: Dictionary = shell.ground.retry_activity()
	var ok: bool = shell.advance_calendar(float(ms)/1000.0) if settled.ok else false
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return {"ok":ok,"message":shell.message,"clock":core.calendar.query(),"casts":str(core.casting._casts),"effect_change":str(core.timed_effects._change)}
func timed_component(effect: String, power: int, units: int) -> Dictionary:
	var c := component(effect,power)
	c.settings.duration = {"base":units,"plus":0,"per_level":1}
	return c
func install_boundary_models(root: String, package: Dictionary, extra: Array) -> void:
	package.capabilities.append("data.magic-timed-v1")
	package.content.append_array(["timing.json","frozen.json"])
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries
	var patches := []
	for assignment in [["strength","independent","calendar-seconds"],["intelligence","replace","calendar-seconds"],["willpower","strongest","calendar-seconds"],["agility","refresh","calendar-seconds"],["speed","extend","gameplay-seconds"],["personality","extend","frozen-seconds"],["luck","extend","calendar-seconds"]]:
		var id: String = "fortify-"+assignment[0]
		var row: Dictionary = entries.filter(func(e: Dictionary): return e.id == id)[0].value.duplicate(true)
		row.value.stacking = assignment[1]; row.value.timing = assignment[2]
		if assignment[0] == "strength": row.value.cap_bonus = 20
		if stage == "invalid" and assignment[0] == "strength": row.value.timing = "absent-timing"
		patches.append({"id":id,"value":row})
	write(root.path_join("timing.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":patches}))
	if stage == "mod":
		var loose: Dictionary = patches[0].duplicate(true)
		loose.value.value.warning_units = 3
		write(host.controller.mods.root.path_join("Overrides/timed-policy.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[loose]}))
	write(root.path_join("frozen.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":[{"id":"frozen-seconds","value":{"schema":"magic-timed-v1","kind":"timing","value":{"clock":"calendar","alignment":"relative","unit_ms":1000,"simulated":"freeze"},"provenance":{"fixture":"Declared alternative timing"}}}]}))
	for spec in [["independent-a","strength",8,60],["independent-b","strength",6,30],["replacement","intelligence",25,30],["weak","willpower",6,60],["strong","willpower",14,15],["refresh","agility",7,40],["gameplay","speed",9,3],["frozen","personality",5,30],["calendar","luck",4,30],["zero","luck",4,0]]:
		extra.append(authored("timed-"+spec[0],"self","magic",[timed_component("fortify-"+spec[1],spec[2],spec[3])]))
	var unsafe := timed_component("fortify-luck",4,1000000); unsafe.settings.duration.plus = 1000000
	extra.append(authored("timed-unsafe","self","magic",[unsafe]))
func cast_checked(spell: String) -> bool:
	refill()
	var begun := begin_spell(spell)
	check("actual timed cast begins "+spell,true,begun.ok)
	if not begun.ok: observations[spell] = begun; return false
	var step := tick(200)
	check("actual timed payload releases "+spell,true,step.ok)
	if not step.ok: observations[spell] = step; return false
	check("actual cast recovery settles "+spell,true,tick(100).ok)
	return true
func selected_remove(ids: Array, operation: String) -> Dictionary:
	var request := {"session":core.snapshot().session,"actor":core.player_actor,"operation":operation,"ids":ids}
	var result_: Dictionary = core.timed_effects.remove_contributions(core.provider,request)
	check("coordinator source removal "+operation,true,result_.ok)
	check("exact pending removal retry "+operation,result_,core.timed_effects.remove_contributions(core.provider,request))
	check("fulfilled removal release "+operation,true,core.timed_effects.release_removal(core.provider,request).ok)
	return result_
func effect_rows(effect: String) -> Array:
	return core.timed_effects._states.get(core.player_actor,{}).values().filter(func(r: Dictionary): return r.effect == effect)
func live(attribute: String) -> int: return int(core.actors.attribute_projection(core.snapshot().session,core.player_actor,attribute).live)
func boundary_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	if stage == "mod":
		check("captured loose timing policy wins package",3,core.timed_effects.model("fortify-strength").value.warning_units)
		check("winning timed policy keeps provenance","@loose",core.magic.definitions.query("magic.timed","profiles","fortify-strength").record.winner.provider)
	var base: int = live("strength")
	var cap: int = core.actors.attribute_projection(scope,actor,"strength").cap
	await cast_checked("timed-independent-a"); await cast_checked("timed-independent-b")
	check("different sources stack independently",base+14,live("strength"))
	check("explicit cap contributions stack through CHAR",cap+40,core.actors.attribute_projection(scope,actor,"strength").cap)
	var started_usec := Time.get_ticks_usec(); var builds: int = host.controller.providers.magic_data.builds
	var draws: Dictionary = core.randomness.snapshot(); var current: Dictionary = core.timed_effects._states.duplicate(true)
	for i in 1000:
		core.timed_effects.model("fortify-strength")
		core.provider.magic_restrictions({"session":scope,"actor":actor})
		core.actors.attribute_projection(scope,actor,"strength")
	observations.point_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started_usec,"index_builds":host.controller.providers.magic_data.builds,"composition":"Complete current adapters and classic catalog; two actual live sources on the queried actor"}
	check("point reads do not rebuild the DATA catalog",builds,host.controller.providers.magic_data.builds)
	check("point reads consume no RNG",draws,core.randomness.snapshot())
	check("point reads mutate no active source",current,core.timed_effects._states)
	var rows := effect_rows("fortify-strength")
	check("independent contributions retain identities",2,rows.size())
	if rows.size() != 2: return
	selected_remove([rows[0].id],"select-first-source")
	check("removal preserves the surviving contribution",base+6,live("strength"))
	check("removal retires only its explicit cap contribution",cap+20,core.actors.attribute_projection(scope,actor,"strength").cap)
	check("removal frees its result immediately",true,core.timed_effects.capture_ready())
	var forged := {"session":scope,"owner":"magic-timed","timestamp":core.calendar.query().timestamp,"operation":"forged","revision":core.timed_effects._revision,"reason":"eligible-simulation"}
	check("forged TIME dispatch cannot expire a source",false,core.timed_effects.calendar_apply_due(forged).ok)
	var state: Dictionary = core.timed_effects._states.duplicate(true)
	core.timed_effects.time_committed({"session":scope,"reason":"loiter","actual_ms":1000000})
	check("forged clock notification changes no lifetime",state,core.timed_effects._states)
	await until_expiry(); check("independent expiry removes only surviving power",base,live("strength"))
	var original_mana: int = core.actors.vital_projection(scope,actor).maximum.magicka
	await cast_checked("timed-replacement")
	var old_id: String = effect_rows("fortify-intelligence")[0].id
	check("Intelligence fortification raises real capacity",true,core.actors.vital_projection(scope,actor).maximum.magicka > original_mana)
	var paid: int = mana()
	check("increased capacity was not refilled",true,paid <= original_mana)
	await cast_checked("timed-replacement")
	check("replacement retains one contribution",1,effect_rows("fortify-intelligence").size())
	check("replacement uses its new identity",false,effect_rows("fortify-intelligence")[0].id == old_id)
	check("replacement never doubles live Intelligence",75,live("intelligence"))
	refill(); selected_remove([effect_rows("fortify-intelligence")[0].id],"remove-capacity")
	check("capacity loss clamps only excess magicka",original_mana,mana())
	var will: int = live("willpower")
	await cast_checked("timed-weak"); await cast_checked("timed-strong")
	check("strongest policy selects one winner",will+14,live("willpower"))
	check("weaker contribution remains aging",2,effect_rows("fortify-willpower").size())
	for i in 5:
		if effect_rows("fortify-willpower").size() == 1: break
		check("strongest expiry settles",true,tick(1000).ok)
	check("surviving weaker power resumes",will+6,live("willpower"))
	await until_expiry(); check("weaker lifetime ages while suppressed",will,live("willpower"))
	var agility: int = live("agility")
	await cast_checked("timed-refresh")
	var first: Dictionary = effect_rows("fortify-agility")[0].duplicate(true)
	check("refresh gap settles",true,tick(1000).ok)
	await cast_checked("timed-refresh")
	var refreshed: Dictionary = effect_rows("fortify-agility")[0]
	check("refresh preserves identity",first.id,refreshed.id)
	check("refresh preserves resolved power",agility+7,live("agility"))
	check("refresh chooses current duration rather than extending",true,int(refreshed.expires_ms) > int(first.expires_ms) and int(refreshed.expires_ms) < int(first.expires_ms)+40000)
	await until_expiry()
	var speed: int = live("speed")
	await cast_checked("timed-gameplay")
	var gameplay: Dictionary = effect_rows("fortify-speed")[0]
	var saved_gameplay: Dictionary = core.timed_effects.persistence.capture_state()
	check("current gameplay timing has supported native state",true,core.timed_effects.persistence.save_validate(saved_gameplay).ok)
	saved_gameplay.rate_units += 1
	check("changed gameplay conversion requires explicit configuration recovery",false,core.timed_effects.persistence.save_validate(saved_gameplay).ok)
	var remaining: int = int(gameplay.expires_ms)-int(core.calendar.query().timestamp)
	check("gameplay seconds scale through actual calendar rate",34800,remaining)
	check("gameplay utility avoids early refresh",false,core.timed_effects.ai_useful(scope,actor,actor,timed_component("fortify-speed",9,3),{"purpose":"buff-self"}).useful)
	check("one gameplay second advances",true,tick(1000).ok)
	check("gameplay effect survives the first second",speed+9,live("speed"))
	check("second gameplay interval advances",true,tick(600).ok and tick(600).ok)
	check("gameplay utility uses gameplay warning units",true,core.timed_effects.ai_useful(scope,actor,actor,timed_component("fortify-speed",9,3),{"purpose":"buff-self"}).useful)
	await until_expiry(); check("gameplay effect expires normally",speed,live("speed"))
	var count: int = core.timed_effects._serial
	await cast_checked("timed-zero")
	check("zero duration retains no contribution",{},core.timed_effects._states)
	check("zero duration allocates no contribution identity",count,core.timed_effects._serial)
	var previous_mana := mana(); var rng: Dictionary = core.randomness.snapshot()
	check("unsafe resolved duration refuses real casting",false,begin_spell("timed-unsafe").ok)
	check("unsafe duration takes no payment",previous_mana,mana())
	check("unsafe duration consumes no RNG",rng,core.randomness.snapshot())
	await simulated_checks()
func retire_fixture_enemy() -> void:
	var scope: String = core.snapshot().session
	for op: String in core.enemies._residents.keys():
		var resident: Dictionary = core.enemies._residents[op]
		var cancelled: Dictionary = core.enemies.cancel(resident.owner.get_ref(),scope,op)
		check("actual coordinator removes the fixture recipient","cancelled",cancelled.get("kind"))
		check("removed recipient leaves the actual roster",false,core.enemies.sensory_roster(scope).has(resident.actor))
func drive_rest() -> Dictionary:
	core.gates.release(hold,"casting-test"); hold = 0
	check("actual rest menu opens",true,core.rest.open_menu().ok)
	var begun: Dictionary = core.rest.start("loiter","1")
	check("actual simulated interval starts",true,begun.ok and begun.get("kind") == "started")
	for i in 2000:
		if not core.rest.active() or core.rest.projection().phase == "failed": break
		core.rest.advance(0.05,true)
	var outcome: Dictionary = core.rest.projection()
	check("simulated interval reaches terminal state",false,core.rest.active())
	check("actual rest outcome releases",true,core.rest.close_menu().ok)
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return outcome
func simulated_checks() -> void:
	retire_fixture_enemy()
	if not await cast_checked("timed-frozen") or not await cast_checked("timed-calendar"): return
	var frozen: Dictionary = effect_rows("fortify-personality")[0].duplicate(true)
	var now: int = core.calendar.query().timestamp
	var result_: Dictionary = drive_rest()
	observations.simulated_result = result_
	check("calendar-relative effect expires during explicit loiter",[],effect_rows("fortify-luck"))
	check("frozen effect survives explicit simulated time",1,effect_rows("fortify-personality").size())
	if effect_rows("fortify-personality").is_empty(): return
	check("frozen relative lifetime shifts by actual simulated duration",int(frozen.expires_ms)+int(core.calendar.query().timestamp)-now,int(effect_rows("fortify-personality")[0].expires_ms))
	await until_expiry()
	check("frozen effect still expires under ordinary eligible time",[],effect_rows("fortify-personality"))
func until_expiry() -> void:
	for i in 240:
		if core.timed_effects._states.is_empty(): return
		var r := tick(1000)
		if not r.ok: observations.expiry_failure = r; return
	check("bounded fixture reaches its expiry",true,core.timed_effects._states.is_empty())
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete current timed content validates",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		observations.publication_failure = host.controller.prepared_content
		check("missing required clock rejects the complete candidate",true,str(host.controller.prepared_content).contains("Required timed clock profile absent"))
		return result()
	if not host.controller.prepared_content.ok: observations.publication_failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader","native-changed"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(started)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await timed_cold_reader()
		core.gates.release(hold,"casting-test"); hold = 0
		if core.snapshot().ready: await return_title()
		return result()
	start_scenario(); await wait_entry(); await frames(3)
	check("normal PH geometry enters with isolated encounter",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"timings":core.provider.timings,"message":shell.message,"reason":observations.get("entry_reason","")}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if stage == "native-changed":
		var previous: String = core.snapshot().session
		var before := current_timed_facts()
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("timed-native-expected.json")))
		check("different unlocked configuration","calendar-seconds",core.timed_effects.model("fortify-strength").value.timing)
		await load_slot(saved.identity)
		observations.refusal = core._receipts.get(core.last_intent.get("id",""),{})
		check("refused before replacing live session",true,core.snapshot().ready and core.snapshot().session == previous and before == current_timed_facts())
		check("restoration guidance",true,preload("res://scripts/save/presentation.gd").outcome(observations.refusal.result,core.magic.definitions,"en").contains("original"))
		check("clock mismatch identifies active effects",true,str(observations.refusal).contains("base/active-effects"))
		return result()
	if stage == "npc":
		await timed_npc_checks()
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	if stage in ["boundaries","mod"]:
		await boundary_checks()
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var before: Dictionary = core.actors.attribute_projection(scope,actor,"strength")
	var pools: Dictionary = core.actors.vital_projection(scope,actor).current
	var r := {}
	if DisplayServer.get_name() != "headless":
		shell.focus_changed(true)
		await press(KEY_F)
		shell.deliver_input() # The controlled clock disables the host physics loop.
		check("stock Cast Spell action opens the real book",true,shell.spellbook_view.active())
		if not shell.spellbook_view.active(): observations.book_failure = {"gates":core.gates.snapshot(),"message":shell.message}; return result()
		shell.spellbook_view.highlight(selection(actor,"starter-fortify-strength").entry)
		shell.spellbook_view.activate("ready"); await frames(2)
		check("stock Ready starts real buff windup",true,core.casting.casting(actor))
		check("timed windup advances",true,tick(120).ok)
		await frames(2); await shot("timed-hands-windup")
		check("actual HUD hands show the casting frame",3,shell.first_person_visuals.casting_hands.sampled_frame)
		r = tick(80)
	else:
		check("fortification starts through actual casting",true,begin_spell("starter-fortify-strength").ok)
		r = tick(200)
	check("real timed release settles",true,r.ok)
	if not r.ok: observations.cast_failure = r; return result()
	var after: Dictionary = core.actors.attribute_projection(scope,actor,"strength")
	check("permanent Strength unchanged",before.permanent,after.permanent)
	check("real live Strength contribution",mini(int(before.cap),int(before.live)+10),int(after.live))
	check("capacity gain never refills fatigue",pools.fatigue,core.actors.vital_projection(scope,actor).current.fatigue)
	check("current source remains qualified for physical consumers",true,core.actors.encounter_capabilities(scope,actor).ok)
	await frames(2); await shot("timed-buff-active")
	var active: Dictionary = core.timed_effects._states[actor].duplicate(true)
	var random: Dictionary = core.randomness.snapshot()
	shell.advance_calendar(1.0)
	check("pause preserves exact active lifetime",active,core.timed_effects._states[actor])
	check("pause consumes no RNG",random,core.randomness.snapshot())
	check("first recovery settles",true,tick(80).ok)
	refill(); check("compatible recast starts",true,begin_spell("starter-fortify-strength").ok)
	check("compatible recast release",true,tick(200).ok)
	check("compatible recast keeps one source",1,core.timed_effects._states[actor].size())
	check("compatible recast does not double its bonus",after.live,core.actors.attribute_projection(scope,actor,"strength").live)
	var old: Dictionary = active.values()[0]; var current: Dictionary = core.timed_effects._states[actor].values()[0]
	check("round extension preserves boundary phase",int(old.expires_ms)+120000,int(current.expires_ms))
	await until_expiry()
	check("expiry has no technical recovery",false,observations.has("expiry_failure"))
	check("expiry restores live Strength",before.live,core.actors.attribute_projection(scope,actor,"strength").live)
	check("expired source leaves no CHAR modifier",false,core.actors._actors[actor].record.has("magic_modifiers"))
	check("expiry leaves no processing state",true,core.timed_effects.capture_ready())
	if stage == "conditions": await condition_checks()
	if stage == "retry": await timed_retry_checks()
	if stage == "native": await timed_native_checks()
	observations.outcomes = outcomes.duplicate(true)
	core.gates.release(hold,"casting-test"); hold = 0; await return_title()
	return result()
func paralyzed_casting(actor: String, npc: String) -> bool:
	var scope: String = core.snapshot().session
	for spell: String in ["starter-fortify-strength","timed-aid"]:
		refill()
		var before: int = mana()
		var intent := selection(actor,spell)
		var quote: Dictionary = core.casting.selection_quote(intent)
		check("affordable normal quote "+spell,true,quote.ok and quote.cost > 0 and quote.cost <= before)
		if not quote.ok or quote.cost > before: return false
		# The live recipient can resist. Each further try is a new paid input.
		for attempt in (6 if spell == "timed-aid" else 1):
			refill()
			before = mana()
			var resolved_before := resolutions.size()
			await press(KEY_F); shell.deliver_input()
			check("book opens during paralysis "+spell,true,shell.spellbook_view.active())
			if not shell.spellbook_view.active(): return false
			shell.spellbook_view.highlight(intent.entry)
			shell.spellbook_view.activate("ready"); await frames(2)
			if spell == "timed-aid":
				check("aimed selection awaits deliberate activation",true,core.casting.readied(actor) and not core.casting.casting(actor))
				if attempt == 0:
					await press(KEY_C); shell.deliver_input()
					check("cancel clears selection without payment",[false,before],[core.casting.readied(actor),mana()])
					continue
				var ctx: Dictionary = core.casting.world.context()
				var d: Vector3 = (ctx.poses[npc].position-shell.view.camera.global_position).normalized()
				shell.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))})
				await pointer(host.get_viewport().get_visible_rect().get_center())
				shell.deliver_input()
			check("starts unpaid windup "+spell,[true,before],[core.casting.casting(actor),mana()])
			if not core.casting.casting(actor):
				observations.cast_input = shell.player_magic_input.last_result
				return false
			check("ordinary paid release "+spell,true,tick(200).ok)
			check("single quoted debit "+spell,before-int(quote.cost),mana())
			check("paralysis still effective "+spell,true,core.casting.conditions(actor).paralyzed)
			check("ordinary recovery "+spell,true,tick(100).ok and not core.casting.casting(actor))
			if spell == "timed-aid":
				check("aimed actor receives exactly one resolution",true,resolutions.size() == resolved_before+1 and resolutions.back().target == npc)
				if core.timed_effects.statuses(npc).free_action: break
				observations.touch_resolution = resolutions.back()
				check("unapplied touch must be a normal resistance","resisted",resolutions.back().kind)
			else: check("self buff applied",true,core.actors.attribute_projection(scope,actor,"strength").live > core.actors.attribute_projection(scope,actor,"strength").permanent)
	check("touch applies to the aimed other actor",true,core.timed_effects.statuses(npc).free_action)
	return true

func condition_checks() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	refill(); check("paralysis spell enters the actual pipeline",true,begin_spell("timed-self-paralysis").ok)
	check("paralysis release settles",true,tick(200).ok)
	check("actual casting conditions report paralysis",true,core.casting.conditions(actor).paralyzed)
	var context := {"session":scope,"actor":actor}
	check("real MOVE provider blocks voluntary movement",false,core.provider.motion.ground_restrictions(context).voluntary)
	check("real player COMBAT provider sees paralysis",true,core.provider.encounter.player_attack_restrictions(context).paralyzed)
	check("paralysis does not suspend the world",true,core.timed_effects._states.has(actor))
	await frames(2); await shot("timed-paralysis")
	await physical_restriction_check()
	check("paralyzed recovery can finish",true,tick(100).ok)
	var npc: String = core.enemies.sensory_roster(scope)[0]
	if not await paralyzed_casting(actor,npc): return
	# Retire the AI grant through the actual coordinator before the manual API
	# course. It remains disabled by the explicit zero-odds policy in this fixture.
	check("coordinator retires its actual NPC knowledge",true,core.magic.release_npc(core.provider,scope,npc).ok)
	var grants := [{"spell":"timed-aid","source":"coordinator-review","protected":false}]
	for spell: String in core.enemies.spell_assignment(scope,npc).spells: grants.append({"spell":spell,"source":"coordinator-review","protected":false})
	check("manual shared hook grants actual aid and assigned knowledge",true,core.magic.initialize_npc(core.provider,scope,npc,grants).ok)
	var ctx: Dictionary = core.casting.world.context()
	var aim := {"origin":ctx.poses[npc].eye,"direction":(ctx.poses[actor].position-ctx.poses[npc].eye).normalized()}
	var protected := false
	for attempt in 8:
		if protected: break
		ctx = core.casting.world.context()
		aim = {"origin":ctx.poses[npc].eye,"direction":(ctx.poses[actor].position-ctx.poses[npc].eye).normalized()}
		check("shared NPC aid preparation "+str(attempt),true,npc_selection(npc,"timed-aid",aim).ok)
		check("shared NPC deliberate aid request "+str(attempt),true,attempt_cast(npc).ok)
		var step := tick(300)
		check("shared NPC aid release "+str(attempt),true,step.ok)
		if not step.ok: observations.control_cast_failure = step; break
		protected = core.timed_effects.statuses(actor).free_action
	check("real NPC delivery supplies Free Action",true,protected)
	if not protected: return
	check("Free Action suppresses accepted paralysis",false,core.casting.conditions(actor).paralyzed)
	check("MOVE eligibility resumes through its real provider",true,core.provider.motion.ground_restrictions(context).voluntary)
	check("paralysis was suppressed rather than deleted",true,core.timed_effects._states[actor].values().any(func(r: Dictionary): return r.model.action == "paralysis"))
	var disclosed: Dictionary = core.disclosed_effects(scope,actor)
	check("actual HUD model accepts timed contributions",true,preload("res://scripts/char/vitals_view.gd").groups_valid(disclosed))
	if not disclosed.has("groups"): observations.disclosure_failure = disclosed; return
	check("HUD exposes suppressed paralysis",true,disclosed.groups.any(func(g: Dictionary): return g.components.any(func(c: Dictionary): return c.suppressed)))
	await frames(2); await shot("timed-free-action-suppression")
	if DisplayServer.get_name() != "headless":
		shell.vitals_view.open_details(); await frames(2); await shot("timed-effect-details")
		check("stock effect details opens",false,shell.vitals_view._details_window.is_empty())
		shell.vitals_view.close_details()
	ctx = core.casting.world.context()
	aim = {"origin":ctx.poses[npc].eye,"direction":(ctx.poses[actor].position-ctx.poses[npc].eye).normalized()}
	var protected_count: int = core.timed_effects._states[actor].size()
	var protected_draws: int = core.randomness.snapshot().sources.magic.logical_count
	check("shared hostile control prepares while protected",true,npc_selection(npc,"enemy-paralysis",aim).ok)
	check("shared hostile control deliberately starts",true,attempt_cast(npc).ok)
	check("protected actual payload settles",true,tick(300).ok)
	check("Free Action prevents another ordinary paralysis",protected_count,core.timed_effects._states[actor].size())
	check("hard protection precedes ordinary chance and saves",protected_draws,int(core.randomness.snapshot().sources.magic.logical_count))
	var source_state: Dictionary = core.timed_effects._states[actor].duplicate(true)
	retire_fixture_enemy()
	check("accepted payload survives original caster removal",source_state,core.timed_effects._states[actor])
	var free_expiry: int = core.timed_effects._due(source_state.values().filter(func(e: Dictionary): return e.model.action == "free-action")[0])
	var advanced: Dictionary = drive_rest()
	observations.condition_rest = advanced
	check("reactivated paralysis stops explicit rest","interrupted",advanced.get("terminal"))
	check("rest stops at the actual Free Action expiry",free_expiry,core.calendar.query().timestamp)
	check("Free Action expires independently",false,core.timed_effects.statuses(actor).free_action)
	check("surviving paralysis becomes effective again",true,core.casting.conditions(actor).paralyzed)
	await frames(2); await shot("timed-paralysis-reactivated")
	await until_expiry()
	check("paralysis finally expires without Free Action replay",false,core.casting.conditions(actor).paralyzed)
	refill(); check("silence spell starts",true,begin_spell("timed-self-silence").ok)
	check("silence release",true,tick(200).ok)
	check("casting restriction reads real silence",true,core.casting.conditions(actor).silenced)
	await frames(2); await shot("timed-silence")
	check("silenced recovery finishes",true,tick(100).ok)
	check("silence blocks new readiness",false,begin_spell("starter-fortify-strength").ok)
	await until_expiry()
	check("silence expiry restores eligibility",false,core.casting.conditions(actor).silenced)
func timed_npc_checks() -> void:
	var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var strength: Dictionary = core.actors.attribute_projection(scope,npc,"strength")
	var before: int = core.actors.vital_projection(scope,npc).current.magicka
	for i in 160:
		var step := tick(50)
		if not step.ok: observations.ai_failure = step; break
		var actions: Array = outcomes.map(func(e: Dictionary): return e.action)
		if "fortify" in actions and "paralysis" in actions and "silence" in actions: break
	check("real AI intervals settle",false,observations.has("ai_failure"))
	check("AI chooses its useful assigned self buff first","enemy-fortify-strength",ai_starts[0].spell if not ai_starts.is_empty() else "")
	check("AI fortification reaches NPC CHAR",true,outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == npc and e.action == "fortify" and e.actual > 0))
	check("NPC live Strength uses the same stat owner",mini(int(strength.cap),int(strength.live)+8),int(core.actors.attribute_projection(scope,npc,"strength").live))
	check("AI paralysis reaches the actual player",true,outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == core.player_actor and e.action == "paralysis" and e.actual > 0))
	check("AI projectile silence reaches the actual player",true,outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == core.player_actor and e.action == "silence" and e.actual > 0))
	check("NPC pays actual full-cost magicka",true,core.actors.vital_projection(scope,npc).current.magicka < before)
	check("actual NPC source is qualified for physical combat",true,core.actors.encounter_capabilities(scope,npc).ok)
	check("timed AI never overlaps physical melee",false,core.casting.casting(npc) and core.combat.presentation(scope,npc).get("active",false))
	check("NPC defeat uses real CHAR vital intake",true,set_pool(npc,"health",0).ok)
	check("defeated recipient modifier removal settles",true,core.timed_effects.drain_retirements().ok)
	check("defeated recipient retains no active timer",false,core.timed_effects._states.has(npc))
	check("defeated recipient retains no numeric source",false,core.actors._actors.get(npc,{}).get("record",{}).has("magic_modifiers"))
	observations.ai_starts = ai_starts.duplicate(true); observations.outcomes = outcomes.duplicate(true)
func physical_restriction_check() -> void:
	# Logical keyboard input through the actual input/motor boundary. No physical
	# device or full movement qualification is claimed by this focused assertion.
	var position: Vector3 = shell.ground.placement._actor.global_position
	key(KEY_W,true)
	core.gates.release(hold,"casting-test"); hold = 0
	shell.deliver_input()
	check("paralyzed movement interval advances",true,shell.advance_calendar(1.0/60.0))
	var step: Dictionary = shell.ground.physics_step(1.0/60.0)
	key(KEY_W,false)
	check("actual paralyzed motor step settles",true,step.ok)
	var after: Vector3 = shell.ground.placement._actor.global_position
	check("paralysis prevents horizontal voluntary travel",true,Vector2(after.x-position.x,after.z-position.z).length() < 0.00001)
	check("performed physical boundary reconciles",true,shell.ground.retry_activity().ok)
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
func current_timed_facts() -> Dictionary:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	return {"effects":core.timed_effects.persistence.capture_state(),"vitals":core.actors.vital_projection(scope,actor).current,"strength":core.actors.attribute_projection(scope,actor,"strength"),"practice":core.actors.activity_projection(scope,actor).practice}
func timed_retry_checks() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	refill(); check("timed recovery cast starts",true,begin_spell("starter-fortify-strength").ok)
	core.health_effects.faults.after_timed_intake = true
	check("lost timed intake acknowledgement suspends settlement",false,tick(200).ok)
	var facts_before := current_timed_facts()
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	check("one real source committed before retry",1,core.timed_effects._states[actor].size())
	check("unfinished application blocks saving",true,core.gates.blocked("save"))
	core.gates.release(hold,"casting-test"); hold = 0
	shell.retry_magic_timing()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	var after_retry := current_timed_facts()
	var practice: Dictionary = facts_before.practice.duplicate(true)
	practice.restoration += 1 # The failed attempt had not yet delivered paid-cast practice.
	check("timed retry delivers practice once through normal completion",practice,after_retry.practice)
	facts_before.erase("practice"); after_retry.erase("practice")
	check("timed intake retry preserves actual facts",facts_before,after_retry)
	check("timed intake retry does not reroll",draws,int(core.randomness.snapshot().sources.magic.logical_count))
	check("timed intake retry releases its assigned result",true,core.timed_effects.capture_ready())
	check("timed release and recovery settle after retry",true,tick(100).ok)
	core.timed_effects.faults.after_expiry = true
	var failed := false
	for i in 240:
		var step := tick(1000)
		if not step.ok: failed = true; observations.expiry_retry_boundary = step; break
		if core.timed_effects._states.is_empty(): break
	check("lost expiry acknowledgement enters actual TIME recovery",true,failed and core.calendar.pending())
	if not core.calendar.pending(): return
	var endpoint: int = core.calendar.scheduler.operation.target
	var interval: int = core._calendar_current.interval
	var revision: int = core.timed_effects._revision
	draws = core.randomness.snapshot().sources.magic.logical_count
	check("expiry committed before acknowledgement loss",false,core.actors._actors[actor].record.has("magic_modifiers"))
	core.gates.release(hold,"casting-test"); hold = 0
	var recovered: Dictionary = shell.retry_calendar_settlement()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("stock TIME recovery finishes the original interval",true,recovered.ok)
	check("TIME recovery retains actual requested endpoint",endpoint,core.calendar.query().timestamp)
	check("TIME recovery mints no new eligible interval",interval,core._calendar_current.interval)
	check("TIME recovery does not repeat expiry publication",revision,core.timed_effects._revision)
	check("TIME recovery does not reroll MAGIC",draws,int(core.randomness.snapshot().sources.magic.logical_count))
	check("later sensing consumes the original interval",core._calendar_current,core.sensing._last_packet)
	check("later MAGIC consumes the original interval",interval,core.casting._packet)
	check("expiry outcome released after TIME acceptance",true,core.timed_effects.capture_ready())
	check("TIME recovery leaves no unresolved due operation",false,core.calendar.pending())
func timed_native_checks() -> void:
	# The fixture suspends the host physics loop that normally prepares the visit.
	var map_ready: Dictionary = core.automap.ensure()
	check("current automap visit prepared for native capture",true,map_ready.ok)
	if not map_ready.ok: return
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	for spell in ["starter-fortify-strength","timed-native-suppressed","timed-self-silence"]:
		refill(); check("native timed cast starts "+spell,true,begin_spell(spell).ok)
		check("native timed cast releases "+spell,true,tick(200).ok)
		check("native timed recovery settles "+spell,true,tick(80).ok)
	refill() # Fund the post-load cast before saving. No restored pool setup.
	var expected: Dictionary = current_timed_facts()
	native_rejection_checks(expected.effects)
	observations.native_validation = core.timed_effects.persistence.save_validate(expected.effects)
	observations.native_canonical_validation = core.timed_effects.persistence.save_validate(preload("res://scripts/save/bounded_json.gd").normalize(expected.effects))
	observations.native_effect_input = expected.effects
	check("four actual timed contributions exist before capture",4,core.timed_effects._states[core.player_actor].size())
	check("native fixture retains genuinely suppressed paralysis",false,core.casting.conditions(core.player_actor).paralyzed)
	check("native fixture retains accepted paralysis",1,effect_rows("paralysis").size())
	var slot := await save_named("Timed buffs and debuffs")
	check("active timed snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot(),"intent":core.last_intent}; return
	expected["identity"] = slot
	write(sandbox.path_join("timed-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	var count := outcomes.size(); var starts := ai_starts.size()
	await load_slot(slot)
	check("active timed native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.restore_failure = {"state":core.snapshot(),"message":shell.message,"timings":core.provider.timings,"receipt":core._receipts.get(core.last_intent.get("id",""),{})}; return
	var facts_only := expected.duplicate(true); facts_only.erase("identity")
	check("restore preserves exact current effects/pools/stats/practice",facts_only,current_timed_facts())
	check("restore emits no effect application",count,outcomes.size())
	check("restore starts no new cast",starts,ai_starts.size())
	check("restored condition is real",true,core.casting.conditions(core.player_actor).silenced)
	check("restored suppression is real",false,core.casting.conditions(core.player_actor).paralyzed)
	check("restored suppressed contribution survives",1,effect_rows("paralysis").size())
	await until_expiry()
	check("restored timers expire normally",{},core.timed_effects._states)
	check("restored timer processing releases state",true,core.timed_effects.capture_ready())
func native_rejection_checks(p: Dictionary) -> void:
	var persistence: RefCounted = core.timed_effects.persistence
	var actor: String = core.player_actor
	check("actual current timed state validates",true,persistence.save_validate(p).ok)
	var invalid: Dictionary = p.duplicate(true)
	var status: Dictionary = invalid.states[actor].values().filter(func(r: Dictionary): return r.model.action == "silence")[0]
	status.power = 2
	check("native rejects nonbinary accepted control",false,persistence.save_validate(invalid).ok)
	invalid = p.duplicate(true); invalid.states[actor].values()[0].signature = "changed"
	check("native rejects changed required model identity",false,persistence.save_validate(invalid).ok)
	var char_state := {"player":actor,"records":{actor:{"record":core.actors._actors[actor].record.duplicate(true)}}}
	var payloads := {"base/active-effects":p.duplicate(true),"base/character":char_state,"base/time":{"timestamp":str(core.calendar.query().timestamp)}}
	check("actual MAGIC/CHAR/time current links validate",true,persistence.save_validate_links(payloads).ok)
	payloads["base/character"].records[actor].record.magic_modifiers.revision += 1
	check("native rejects mismatched applied CHAR source",false,persistence.save_validate_links(payloads).ok)
	check("CHAR rejects unsafe future cap resumption",false,core.actors.magic_modifiers.validate_native_domain(char_state.records[actor].record,[{"kind":"cap","target":"strength","value":core.actors.MAXIMUM}]))
	check("native rejects missing control-only owner",false,core.magic.persistence.save_validate_links({"base/magic":{"active_effects":true}}).ok)
	check("native rejects unmarked orphan control state",false,core.magic.persistence.save_validate_links({"base/magic":{"active_effects":false},"base/active-effects":p}).ok)
	check("rejected validation changes no live effects",p,persistence.capture_state())
func timed_cold_reader() -> void:
	var clock_start := Time.get_ticks_usec()
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("timed-native-expected.json")))
	check("fresh-process native evidence decodes",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	_native_origin = ""; _pause_native = true
	var identity: Dictionary = expected.identity
	await load_slot(identity)
	check("fresh-process timed native restore ready",true,core.snapshot().ready)
	observations.cold_us = Time.get_ticks_usec()-clock_start
	if not core.snapshot().ready:
		observations.cold_failure = {"state":core.snapshot(),"message":shell.message,"receipt":core._receipts.get(core.last_intent.get("id",""),{})}; return
	expected.erase("identity")
	check("fresh process preserves captured timed facts",expected,current_timed_facts())
	check("fresh process has no synthetic effect startup",[],outcomes)
	check("fresh process has no synthetic cast startup",[],ai_starts)
	check("fresh process preserves active suppression",false,core.casting.conditions(core.player_actor).paralyzed)
	check("fresh process preserves suppressed paralysis",1,effect_rows("paralysis").size())
	var timed: RefCounted = core.timed_effects
	observations.clock_model = core.magic.definitions.query("magic.timed","profiles","fortify-strength")
	check("current timing wins new applications","calendar-seconds",timed.model("fortify-strength").value.timing)
	check("saved timing retained","rounds",effect_rows("fortify-strength")[0].model.timing)
	var view: Dictionary = timed.disclosed_effects(core.snapshot().session,core.player_actor)
	check("continued timing disclosed",true,str(view.groups).contains("saved timing"))
	# Deliberately lose optional art through a detached projection. A missing
	# texture must keep the slot and cannot mutate the resumed payload.
	var ui: Control = shell.vitals_view
	ui.refresh()
	var missing: Array = view.groups.duplicate(true)
	missing[0].icon = "res://tests/absent-optional-effect.png"
	check("missing art projection ready",true,ui._prepare_compact(missing,ui._binding))
	check("generic icon retains active slot",true,ui.passive_effects.any(func(row): return row.id == missing[0].id and row.texture == null))
	check("fallback cannot alter active facts",expected,current_timed_facts())
	ui._prepare_compact(view.groups,ui._binding)
	await replacement_failure(identity,expected)
	if not core.snapshot().ready: return
	await until_expiry()
	check("fresh-process timers finish",{},core.timed_effects._states)
	check("renew after saved expiry with actual funds",true,begin_spell("starter-fortify-strength").ok and tick(200).ok)
	var current := effect_rows("fortify-strength")
	check("new application follows the new clock",true,current.size()==1 and current[0].model.timing=="calendar-seconds")

func replacement_failure(identity: Dictionary, expected: Dictionary) -> void:
	var original: String = core.snapshot().session
	var point: Vector3 = shell.placement.frame_position()
	var injected := [false]
	var obstruct := func(_ticket: Dictionary):
		if injected[0]: return
		injected[0] = true
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4,4,4)
		collider.shape = box
		body.add_child(collider)
		shell.dungeon_assembly._live.add_child(body)
		body.global_position = point
	shell.dungeon_assembly.geometry_committed.connect(obstruct)
	await load_slot(identity)
	shell.dungeon_assembly.geometry_committed.disconnect(obstruct)
	check("replacement collision is real",true,injected[0])
	check("failed replacement cannot release play",true,not core.snapshot().ready and not core.gates.simulation())
	if core.snapshot().ready: return
	check("failed replacement retires active effects",true,core.timed_effects._states.is_empty() and core.health_effects._pending.is_empty())
	check("explicit CORE menu recovery",true,core.recover_menu())
	shell.render()
	_native_origin = original; _pause_native = true
	await load_slot(identity)
	check("preserved generation retries after obstruction removal",true,core.snapshot().ready)
	if core.snapshot().ready:
		check("repair restores same active facts",expected,current_timed_facts())
		check("recovery causes no new effect or cast",true,outcomes.is_empty() and ai_starts.is_empty())

extends "res://tests/magic_casting_cases.gd"
## Real effect owners. Only explicit pool setup, grants/decisions and data are controlled.
var outcomes := [] # Verification evidence only; never production/SAVE state.
var case_spells := []
var resolutions := []
class HealthEntry:
	extends "res://scripts/session/m2_entry_provider.gd"
	var laboratory: RefCounted
	var lose_notice := false
	func magic_effect_outcome(event: Dictionary) -> Dictionary:
		var accepted := super.magic_effect_outcome(event)
		if accepted.ok and lose_notice: lose_notice = false; return {"ok":false,"reason":"Controlled lost consequence acknowledgement"}
		return accepted
	func _prepare_lighting(policy: Dictionary) -> void:
		super._prepare_lighting(policy)
		_inventory_services.append({"role":"controlled-health-setup","owner":"CHAR","lifetime":"session","ready":true,"required":true,"provider":laboratory,"vital_intake":"casting-laboratory"})
func configure(h: Control) -> void:
	host = h; shell = h.session_shell; core = shell.core; sandbox = h.fixture.sandbox; stage = h.fixture.stage
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-health-v1"; return r
func observe(event: Dictionary) -> void: outcomes.append(event.duplicate(true))
func resolved(event: Dictionary) -> void: resolutions.append(event.duplicate(true))
func entry_state(_previous: Dictionary, current: Dictionary, reason: String) -> void:
	if current.phase == "replacement" and reason != "scope safely ended": observations.entry_reason = reason
func health() -> int: return int(core.actors.vital_projection(core.snapshot().session,core.player_actor).current.health)
func mana() -> int: return int(core.actors.vital_projection(core.snapshot().session,core.player_actor).current.magicka)
func set_pool(actor: String, pool: String, amount: int) -> Dictionary:
	var settled: Dictionary = shell.ground.retry_activity()
	return lab.set_pool(actor,pool,amount) if settled.ok else settled
func refill() -> void:
	var v: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor)
	check("pool setup uses actual CHAR",true,set_pool(core.player_actor,"magicka",int(v.maximum.magicka)).ok)
func component(effect: String, amount: int) -> Dictionary:
	return {"effect":effect,"variant":effect+".default","settings":{"magnitude":{"base_min":amount,"base_max":amount,"plus_min":0,"plus_max":0,"per_level":1}}}
func authored(id: String, target: String, element: String, components: Array) -> Dictionary:
	return {"id":id,"value":{"schema":Magic.VERSION,"kind":"spell","name":id,"variant":"fixture","target":target,"element":element,"icon":0,"effects":components,"provenance":{"fixture":"Explicit qualification settings; actual native effect executors"}}}
func install_cases() -> void:
	var root: String = host.controller.mods.root
	var package := manifest("health.fixture")
	package.content = ["spells.json","models.json","costs.json","scenario.json","policy.json","targets.json"]
	if stage == "mod": package.content.append("defenders.json")
	package.capabilities = ["data.magic-definitions-v1","data.magic-health-v1","data.magic-casting-v1","data.m2-scenario-v1"]
	if stage == "absorption": package.content.append("career.json"); package.capabilities.append("data.actor-inputs-v1")
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json"))
	var template: Dictionary = definitions.entries.filter(func(e: Dictionary): return e.id == "lesser-heal-health")[0].value
	var records := []; var models := []; var costs := []
	for choice in [["health-test-hit","damage","destruction",false],["health-test-flat","heal","restoration",false],["health-test-chance","heal","restoration",true]]:
		var effect: Dictionary = template.duplicate(true)
		effect.provider = "magic.damage-health" if choice[1] == "damage" else "magic.heal-health"
		effect.targets = Magic.TARGETS; effect.elements = Magic.ELEMENTS if choice[1] == "damage" else ["magic"]
		effect.variants = [choice[0]+".default"]; effect.components = ["magnitude","chance"] if choice[3] else ["magnitude"]
		records.append({"id":choice[0],"value":effect})
		models.append({"id":choice[0],"value":{"schema":"magic-health-v1","kind":"effect","value":{"action":choice[1],"school":choice[2],"recipients":"living-any","save_modifier":0 if choice[3] else -10000},"provenance":{"fixture":"Actual family; explicit supported caller modifier for positive retained amounts"}}})
		var coefficients := {"magnitude":{"offset":0,"a":0,"b":0}}
		if choice[3]: coefficients["chance"] = {"offset":0,"a":0,"b":0}
		costs.append({"id":choice[0],"value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":choice[2],"components":coefficients,"fixed":0},"provenance":{"fixture":"Controlled safe cost model; no payment bypass"}}})
	var chance := component("health-test-chance",99); chance.settings["chance"] = {"base":0,"plus":0,"per_level":1}
	var unsafe := component("health-test-flat",1000000000); unsafe.settings.magnitude.plus_min = 1000000000; unsafe.settings.magnitude.plus_max = 1000000000
	case_spells = [
		authored("health-test-touch","touch","magic",[component("health-test-flat",8)]),
		authored("health-test-area","area-self","magic",[component("health-test-flat",8)]),
		authored("health-test-ordered","self","magic",[component("health-test-hit",7),component("health-test-flat",3)]),
		authored("health-test-chance-fail","self","magic",[chance]),
		authored("health-test-bolt","projectile","fire",[component("health-test-hit",5)]),
        authored("health-test-kill-bolt","projectile","fire",[component("health-test-hit",10000)]),
		authored("health-test-kill","self","magic",[component("health-test-hit",1000),component("health-test-flat",1000)]),
		authored("health-test-unsafe","self","magic",[unsafe])]
	if stage == "absorption": case_spells.append(authored("health-test-refund","self","magic",[component("health-test-hit",7),component("health-test-hit",7)]))
	records.append_array(case_spells)
	write(root.path_join("Mods/Health/mod.json"),JSON.stringify(package))
	write(root.path_join("Mods/Health/spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":records}))
	write(root.path_join("Mods/Health/models.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"add","entries":models}))
	write(root.path_join("Mods/Health/costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for spell: Dictionary in case_spells: grants.append({"spell":spell.id,"source":"health-qualification","protected":false})
	write(root.path_join("Mods/Health/scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries[0].value.value
	# Explicit mod reach/radius qualifies real multi-actor delivery without moving
	# actors or replacing the production geometry. Ordinary PH remains 3m / 4m.
	policy.flight.touch_reach = 10; policy.flight.area_radius = 10
	for id in ["starter-lesser-healing","starter-fire-dart","health-test-bolt","health-test-touch","health-test-area","health-test-kill-bolt"]: policy.spells[id] = {"automatic":id == "starter-lesser-healing","npc_mode":"free"}
	write(root.path_join("Mods/Health/policy.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":policy}}]}))
	write(root.path_join("Mods/Health/targets.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"lesser-damage-health","value":{"targets":Magic.TARGETS}}]}))
	if stage == "mod":
		var defenders: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/health.json")).entries[0].value.value
		defenders.npc_default.immunity = 8
		write(root.path_join("Mods/Health/defenders.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":defenders}}]}))
	if stage == "absorption":
		# Ordinary content is unchanged. This explicit data-only fixture replaces
		# the actual published career flags to qualify self-refund admission.
		var source: String = host.fixture.classic_source.path_join("CLASS16.CFG")
		var career: Dictionary = preload("res://scripts/data/actor_input_formats.gd").decode("career-cfg-v1",FileAccess.get_file_as_bytes(source),source).records.career
		career.erase("kind"); career.flags.spell_absorption = 4
		write(root.path_join("Mods/Health/career.json"),JSON.stringify({"domain":"actor.inputs","path":"catalog","operation":"patch","entries":[{"id":"class-16","value":{"data":career}}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "health.fixture" and e.enabled): host.controller.mods.edit("health.fixture","toggle")
func selection(actor: String, spell: String) -> Dictionary:
	var listed: Dictionary = core.magic.browse(core.snapshot().session,actor)
	if not listed.ok: return {}
	for entry: Dictionary in listed.entries:
		if entry.spell == spell: return core.magic.capture(core.snapshot().session,actor,entry.id).intent
	return {}
func begin_spell(spell: String) -> Dictionary:
	var ready: Dictionary = core.casting.ready(core.magic,selection(core.player_actor,spell))
	return attempt_cast(core.player_actor) if ready.ok else ready
func absorption_checks() -> void:
	refill(); check("self-absorption health setup",true,set_pool(core.player_actor,"health",40).ok)
	var maximum: int = core.actors.vital_projection(core.snapshot().session,core.player_actor).maximum.magicka
	check("self-absorption unused capacity setup",true,set_pool(core.player_actor,"magicka",maximum-20).ok)
	var before: int = mana(); var count: int = outcomes.size()
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	check("self-absorption spell starts",true,begin_spell("health-test-refund").ok)
	check("self-absorption actual release",true,tick(200).ok)
	check("self-refund cannot exceed actual cast debit",before,mana())
	check("only the budgeted first entry is absorbed",33,health())
	check("two distinct intake outcomes",count+2,outcomes.size())
	check("first intake is actual absorption",true,outcomes[count].absorbed and outcomes[count].pool == "magicka" and outcomes[count].actual == 5)
	check("second intake is actual health damage",true,not outcomes[count+1].absorbed and outcomes[count+1].actual == 7)
	check("absorbed entry draws no magnitude or save",draws+2,core.randomness.snapshot().sources.magic.logical_count)
	check("absorption recovery",true,tick(80).ok)
	check("absorption processing state is released",{},core.health_effects._pending)
	check("absorption intake receipts released",0,core.actors.projection(core.snapshot().session,core.player_actor).record.vitals.receipt_count)
func owner_checks() -> void:
	var actor: String = core.player_actor
	refill(); check("ordered setup",true,set_pool(actor,"health",40).ok)
	check("ordered spell starts",true,begin_spell("health-test-ordered").ok)
	var count: int = outcomes.size()
	check("ordered release completes",true,tick(200).ok)
	check("damage then healing use current CHAR state",36,health())
	check("authored entries apply independently",2,outcomes.size()-count)
	check("ordered first entry is actual damage","damage",outcomes[count].action)
	check("ordered second entry is actual healing","heal",outcomes[count+1].action)
	check("ordered recovery",true,tick(80).ok)
	refill(); var before := facts(); count = outcomes.size()
	check("zero-chance spell starts",true,begin_spell("health-test-chance-fail").ok)
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	check("zero-chance release is a paid ordinary outcome",true,tick(200).ok)
	check("chance zero still draws once",draws+1,core.randomness.snapshot().sources.magic.logical_count)
	check("rejected chance has no mutation",before.vitals.health,health())
	check("rejected chance has no effect callback",count,outcomes.size())
	check("chance failure remains paid",int(before.vitals.magicka)-5,mana())
	check("chance recovery",true,tick(80).ok)
	refill(); before = facts(); draws = core.randomness.snapshot().sources.magic.logical_count
	check("unsafe magnitude can be inspected/readied",true,begin_spell("health-test-unsafe").ok)
	check("unsafe release fails before payment",true,tick(200).ok)
	check("unsafe payload changes no pool",before.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("unsafe payload consumes no checks",draws,core.randomness.snapshot().sources.magic.logical_count)
	check("unsafe attempt is not queued",false,core.casting.casting(actor))
	refill(); check("technical recovery setup",true,set_pool(actor,"health",25).ok)
	check("technical recovery starts",true,begin_spell("starter-lesser-healing").ok)
	core.health_effects.faults.after_intake = true
	check("lost intake acknowledgement requires recovery",false,tick(200).ok)
	var committed := facts(); var random_state: Dictionary = core.randomness.snapshot()
	check("actual heal committed before technical retry",true,health() > 25)
	check("unfinished effect gates SAVE",true,core.gates.blocked("save"))
	check("same-cast retry finishes",true,core.casting.retry_timing().ok)
	check("retry cannot heal twice",committed.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("retry cannot reroll",random_state,core.randomness.snapshot())
	check("fulfilled effect state released",{},core.health_effects._pending)
	check("fulfilled vital requests released",0,core.actors.projection(core.snapshot().session,actor).record.vitals.receipt_count)
	check("recovered phase ends",true,tick(80).ok)
	var math = preload("res://scripts/rule/effect_health_math.gd")
	for pair in [[60,100],[59,95],[41,5],[40,0],[61,100]]: check("RULE-017 exact margin "+str(pair[0]),pair[1],math.retained(60,pair[0],5))
	check("small retained amount has no forced minimum",0,math.scaled(3,5))
	var selected := selection(actor,"starter-lesser-healing")
	var started := Time.get_ticks_usec(); var builds: int = host.controller.providers.magic_data.builds
	for i in 1000: core.health_effects.compatibility(selected.settings)
	observations.compatibility_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started,"index_builds":host.controller.providers.magic_data.builds}
	check("point compatibility never rebuilds the catalog",builds,host.controller.providers.magic_data.builds)
func npc_selection(actor: String, spell: String, aim: Dictionary) -> Dictionary:
	var context: Dictionary = core.actors.magic_context(core.snapshot().session,actor,["restoration","destruction"])
	return core.casting.ready(core.provider,selection(actor,spell),context.template,aim) if context.ok else context
func npc_real_checks() -> void:
	var magic: RefCounted = core.casting; var scope: String = core.snapshot().session
	var ctx: Dictionary = magic.world.context()
	check("real NPC delivery geometry ready",true,ctx.ok)
	if not ctx.ok: return
	var roster: Array = core.enemies.sensory_roster(scope)
	check("real resident caster available",true,not roster.is_empty())
	if roster.is_empty(): return
	var caster: String = roster[0]
	for actor: String in roster:
		if core.actors.magic_context(scope,actor,[]).level > core.actors.magic_context(scope,caster,[]).level: caster = actor
	var grants := []
	for spell in ["starter-lesser-healing","starter-fire-dart","health-test-bolt","health-test-touch","health-test-area"]: grants.append({"spell":spell,"source":"explicit-health-coordinator","protected":false})
	check("coordinator grants real supported effects",true,core.magic.initialize_npc(core.provider,scope,caster,grants).ok)
	var power: Dictionary = core.actors.magic_context(scope,caster,[])
	check("NPC wound setup",true,set_pool(caster,"health",1).ok)
	var aim := {"origin":ctx.poses[caster].eye,"direction":Vector3.FORWARD}
	check("NPC prepares actual self healing",true,npc_selection(caster,"starter-lesser-healing",aim).ok)
	var count: int = outcomes.size()
	check("NPC readiness does not cast automatically",false,magic.casting(caster))
	check("NPC deliberate cast starts",true,attempt_cast(caster).ok)
	check("NPC real self heal releases",true,tick(200).ok)
	check("NPC heals its own actual CHAR pool",true,core.actors.vital_projection(scope,caster).current.health > 1)
	check("NPC healing used its captured level",true,outcomes.back().requested >= 5+int(power.level) and outcomes.back().requested <= 10+2*int(power.level))
	check("NPC real healing is one application",count+1,outcomes.size())
	check("NPC self-heal recovery",true,tick(80).ok)
	check("NPC healer grants released",true,core.magic.release_npc(core.provider,scope,caster).ok)
	var pairs := []
	for a: String in roster:
		for b: String in roster:
			if a == b: continue
			var distance: float = ctx.poses[a].eye.distance_squared_to(ctx.poses[b].position)
			if distance < 400: pairs.append({"caster":a,"target":b,"distance":distance})
	pairs.sort_custom(func(a: Dictionary,b: Dictionary): return a.distance < b.distance)
	var selected := {}
	for pair: Dictionary in pairs.slice(0,32):
		var origin: Vector3 = ctx.poses[pair.caster].eye; var end: Vector3 = ctx.poses[pair.target].position
		var contact: Dictionary = magic.world.sweep(ctx,pair.caster,origin,end,0.45)
		if contact.actor == pair.target: selected = pair; break
	check("native clear resident-to-resident projectile route exists",true,not selected.is_empty())
	if selected.is_empty(): return
	caster = selected.caster; var target: String = selected.target
	check("damage caster grants",true,core.magic.initialize_npc(core.provider,scope,caster,grants).ok)
	aim = {"origin":ctx.poses[caster].eye,"direction":(ctx.poses[target].position-ctx.poses[caster].eye).normalized()}
	var vital: Dictionary = core.actors.vital_projection(scope,target)
	check("target setup remains living",true,vital.current.health >= 6)
	var before: int = vital.current.health; count = outcomes.size()
	check("NPC damage prepared",true,npc_selection(caster,"health-test-bolt",aim).ok)
	check("NPC damage deliberate request",true,attempt_cast(caster).ok)
	check("NPC projectile released",true,tick(200).ok)
	check("real effect still waits for physical impact",count,outcomes.size())
	core.provider.lose_notice = true
	check("lost hostile-outcome acknowledgement requires recovery",false,tick(1000).ok)
	var committed: Dictionary = core.actors.vital_projection(scope,target).current
	var random_state: Dictionary = core.randomness.snapshot()
	check("actual projectile damage already committed",true,before-int(committed.health) >= 4 and before-int(committed.health) <= 5)
	check("same-impact consequence recovery",true,magic.retry_timing().ok)
	check("impact retry preserves actual target health",committed,core.actors.vital_projection(scope,target).current)
	check("impact retry preserves defense and magnitude draws",random_state,core.randomness.snapshot())
	check("hostile processing result released",{},core.sensing._outcomes)
	check("NPC actual damage outcome delivered once",count+1,outcomes.size())
	if DisplayServer.get_name() != "headless":
		check("actual magic damage drives existing hurt presentation","hurt",shell.enemy_visuals.instances[target].cue)
	check("impact receiver records released",{},core.health_effects._pending)
	before = core.actors.vital_projection(scope,target).current.health
	check("real touch heal prepares",true,npc_selection(caster,"health-test-touch",aim).ok)
	check("real touch heal starts",true,attempt_cast(caster).ok)
	check("real touch heal releases",true,tick(200).ok)
	check("real touch heal restores actual recipient",true,core.actors.vital_projection(scope,target).current.health > before)
	check("touch recovery",true,tick(80).ok)
	var maximum: int = core.actors.vital_projection(scope,target).maximum.health
	check("area target setup",true,set_pool(target,"health",maxi(1,maximum-5)).ok)
	var prepared: Dictionary = magic.world.prepare(caster,selection(caster,"health-test-area").settings,aim,magic._policy.flight)
	check("actual native area has exposed recipients",true,prepared.ok and not prepared.targets.is_empty())
	check("caster area excludes caster",false,caster in prepared.targets)
	count = outcomes.size()
	check("real area heal prepares",true,npc_selection(caster,"health-test-area",aim).ok)
	check("real area heal starts",true,attempt_cast(caster).ok)
	check("real area heal releases",true,tick(200).ok)
	var area_targets: Array = outcomes.slice(count).map(func(e: Dictionary): return e.target)
	check("one actual effect per frozen area recipient",prepared.targets,area_targets)
	check("area healing restores current recipient",true,core.actors.vital_projection(scope,target).current.health > maxi(1,maximum-5))
	check("area recovery",true,tick(80).ok)
	if stage == "mod":
		before = core.actors.vital_projection(scope,target).current.health; count = outcomes.size()
		var draw_count: int = core.randomness.snapshot().sources.magic.logical_count
		check("immune-target ordinary fire prepares",true,npc_selection(caster,"starter-fire-dart",aim).ok)
		check("immune-target ordinary fire starts",true,attempt_cast(caster).ok)
		check("immune-target ordinary fire releases",true,tick(200).ok)
		check("immune-target ordinary fire impacts",true,tick(1000).ok)
		check("published innate immunity prevents damage",before,core.actors.vital_projection(scope,target).current.health)
		check("early immunity does not draw a main save or magnitude",draw_count,core.randomness.snapshot().sources.magic.logical_count)
		check("resisted effect produces no applied mutation event",count,outcomes.size())
		check("resisted effect reports its ordinary outcome","resisted",resolutions.back().kind)
	check("damage caster grants released",true,core.magic.release_npc(core.provider,scope,caster).ok)
	observations.npc_route = selected
func real_native_checks(release_ms := 200) -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	refill()
	check("real projectile starts for native continuation",true,begin_spell("starter-fire-dart").ok)
	check("real projectile releases for native continuation",true,tick(release_ms).ok)
	var magic: RefCounted = core.casting
	check("real prepared flight exists",1,magic._flights.size())
	if magic._flights.is_empty(): return
	var id: String = magic._flights.keys()[0]
	var expected := {"serial":magic._serial,"flight":magic._flights[id].duplicate(true),"cast":magic._casts[core.player_actor].duplicate(true),"facts":facts()}
	var payload := {"schema":"magic-knowledge-native-v3","serial":core.magic._serial,"actors":core.magic._actors.duplicate(true),"casting":magic.native_state()}
	expected["magic"] = payload.duplicate(true)
	check("production native magic validates",true,core.magic.persistence.save_validate(payload).ok)
	var invalid := payload.duplicate(true); invalid.casting.flights[id].payload.effect_rules = "missing-rules"
	check("missing required effect rules reject",false,core.magic.persistence.save_validate(invalid).ok)
	var slot := await save_named("Real healing and released damage")
	check("real-effect native snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	var count: int = outcomes.size()
	await load_slot(slot)
	check("real-effect native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = core._receipts.get(core.last_intent.id,{}); return
	check("native restore does not heal or pay",expected.facts.vitals,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
	check("native restore does not repeat practice",expected.facts.practice,core.actors.activity_projection(core.snapshot().session,core.player_actor).practice)
	check("native restore has no effect callbacks",count,outcomes.size())
	check("restored real flight remains exact",expected.flight.remaining_ns,magic._flights[id].remaining_ns)
	check("restored real recovery remains exact",expected.cast.elapsed_ns,magic._casts[core.player_actor].elapsed_ns)
	check("old-scope effect ticket cannot cancel restored work",false,core.health_effects.delivery_cancel(expected.flight.prepared.ticket).ok)
	check("real restored flight can resolve",true,tick(8000).ok)
	check("real released work completes",{},core.health_effects._pending)
	expected["identity"] = slot
	write(sandbox.path_join("health-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
func real_cold_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("health-native-expected.json")))
	check("native health recovery input decodes",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	var validation: Dictionary = core.magic.persistence.save_validate(expected.magic)
	observations.cold_validation = validation
	check("cold definitions validate the saved knowledge",true,validation.ok)
	if not validation.ok:
		var differences := []
		for entry: Dictionary in expected.magic.actors.player.entries.values():
			var live: Dictionary = core.magic.definition(entry.spell)
			if not live.ok or live.get("fingerprint") != entry.fingerprint or live.get("spell") != entry.settings: differences.append({"spell":entry.spell,"live":live,"expected":entry})
		observations.cold_differences = differences
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(expected.identity)
	check("fresh real-effect restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = core._receipts.get(core.last_intent.id,{}); return
	var id: String = expected.cast.id
	check("fresh current health/magicka exact",expected.facts.vitals,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
	check("fresh current practice exact",expected.facts.practice,core.actors.activity_projection(core.snapshot().session,core.player_actor).practice)
	check("fresh restore has no synthetic effect",[],outcomes)
	check("fresh restore has no admission draws",0,core.randomness.snapshot().sources.magic.logical_count)
	check("fresh receiver is production",false,core.casting._controlled)
	check("fresh flight remaining time exact",expected.flight.remaining_ns,core.casting._flights[id].remaining_ns)
	check("fresh recovery phase exact",expected.cast.elapsed_ns,core.casting._casts[core.player_actor].elapsed_ns)
	check("carried spellbook restored through ITEM",true,core.magic.access(core.snapshot().session,core.player_actor).allowed)
	await frames(2); await shot("real-health-cold-recovery")
	check("fresh real delivery resumes",true,tick(8000).ok)
	check("fresh receiver work released",{},core.health_effects._pending)
func death_checks() -> void:
	if observations.has("npc_route"):
		var scope: String = core.snapshot().session
		var route: Dictionary = observations.npc_route
		var target: String = route.target
		var caster: String = route.caster
		var ctx: Dictionary = core.casting.world.context()
		var grants := [{"spell":"health-test-kill-bolt","source":"explicit-lethal-health-fixture","protected":false}]
		check("lethal caster gets actual grant",true,core.magic.initialize_npc(core.provider,scope,caster,grants).ok)
		var aim := {"origin":ctx.poses[caster].eye,"direction":(ctx.poses[target].position-ctx.poses[caster].eye).normalized()}
		check("actual lethal projectile prepares",true,npc_selection(caster,"health-test-kill-bolt",aim).ok)
		check("actual lethal projectile starts",true,attempt_cast(caster).ok)
		check("actual lethal projectile releases",true,tick(200).ok)
		check("actual lethal projectile impacts",true,tick(1000).ok)
		check("NPC death is CHAR-confirmed",true,core.actors.terminal_projection(scope,target).dead)
		check("NPC defeat is published once",true,core.enemies._defeated.has(target))
		check("NPC lethal processing released",0,core.actors.projection(scope,target).record.lethal.count)
		check("NPC death keeps current fact",true,not core.actors.projection(scope,target).record.lethal.dead.is_empty())
		check("lethal caster grant released",true,core.magic.release_npc(core.provider,scope,caster).ok)
	var count: int = outcomes.size()
	check("terminal ordered bundle starts",true,begin_spell("health-test-kill").ok)
	check("terminal bundle completes current delivery",true,tick(200).ok)
	check("real player death is confirmed","dead",core.snapshot().status)
	check("post-death heal cannot resurrect",0,health())
	check("later entry produces no heal callback",count+1,outcomes.size())
	check("current terminal effect work released",{},core.health_effects._pending)
	check("current terminal cast payment released",{},core.casting._work)
	check("only actual player death fact remains","lethal-state-v2",core.actors.projection(core.snapshot().session,core.player_actor).record.lethal.schema)
func invalid_candidates() -> void:
	var path: String = host.controller.mods.root.path_join("Mods/Health/models.json")
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var variants := []
	var operation := original.duplicate(true); operation.entries[0].value.value.action = "revive"; variants.append(operation)
	var school := original.duplicate(true); school.entries[0].value.value.school = "restoration"; variants.append(school)
	var missing := original.duplicate(true); missing.entries.remove_at(0); variants.append(missing)
	for i in variants.size():
		write(path,JSON.stringify(variants[i])); host.controller.mods.rescan(); host.controller.check_content()
		check("unsupported required family model rejects "+str(i),false,host.controller.prepared_content.ok)
		check("no partial MAGIC publication "+str(i),"before_readiness",host.controller.providers.definitions.point_query(Magic.DOMAIN,{"op":"effect","id":"health-test-hit"}).kind)
	write(path,JSON.stringify(original)); host.controller.mods.rescan(); host.controller.check_content()
	check("repaired family candidate validates",true,host.controller.prepared_content.ok)
func run(h: Control, input: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = input.sandbox; stage = input.stage
	if stage in ["native","native-reader","mod","invalid","absorption"]: install_cases()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(input.classic_source)
	observations.preparation_usec = Time.get_ticks_usec()-started
	observations.preparation = host.controller.providers.definitions.timings.duplicate(true)
	check("ordinary complete adapter composition validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	if stage == "invalid": invalid_candidates(); return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe)
	core.health_effects.resolved.connect(resolved)
	core.state_changed.connect(entry_state)
	core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await real_cold_reader(); core.gates.release(hold,"casting-test")
		if core.snapshot().ready: await return_title()
		return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
	check("ordinary PH with starter kit enters",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.failure = {"state":core.snapshot(),"timings":core.provider.timings,"intent":core.last_intent,"receipt":core._receipts.get(core.last_intent.get("id",""),{}),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	check("actual carried spellbook admits access",true,core.magic.access(core.snapshot().session,core.player_actor).allowed)
	var grants: Array = core.magic.definitions.query("session.scenarios","catalog","privateers-hold-geometry").record.value.magic.grants
	check("only published authored spells are learned",grants.map(func(g: Dictionary): return g.spell),core.magic.browse(core.snapshot().session,core.player_actor).entries.map(func(e: Dictionary): return e.spell))
	check("production receiver is active",false,core.casting._controlled)
	await press(KEY_B)
	check("stock inventory opens with actual spellbook",true,shell.inventory_view.active())
	if shell.inventory_view.active():
		check("stock Misc control is available",true,shell.inventory_view.buttons.has("filter-misc"))
		if shell.inventory_view.buttons.has("filter-misc"): shell.inventory_view.buttons["filter-misc"].pressed.emit(); await frames(2)
		check("stock Misc handler applies the filter","misc",shell.inventory_view.category)
	var books := []
	for record: Dictionary in core.items._possessions.values():
		if record.kind == "spellbook": books.append(record)
	check("one actual starter spellbook",1,books.size())
	if books.size() == 1: check("stock item name comes from the source template",true,shell.inventory_view._name(books[0]).to_lower().contains("spellbook"))
	await shot("starter-spellbook")
	if shell.inventory_view.active(): shell.inventory_view.close()
	var setup := set_pool(core.player_actor,"health",25); observations.setup = setup
	check("wound setup uses CHAR",true,setup.ok)
	var before := health(); var before_mana := mana()
	await press(KEY_F); shell.spellbook_view.highlight("learned-1"); shell.spellbook_view.activate("ready"); await frames(2)
	check("ordinary selector starts real healing windup",true,core.casting.casting(core.player_actor))
	check("healing windup changes no health",before,health())
	check("real healing releases",true,tick(200).ok)
	check("accepted healing changes actual health",true,health() >= before+6 and health() <= before+12)
	check("real healing spends current cost",before_mana-5,mana())
	check("one actual healing outcome",1,outcomes.size())
	if not outcomes.is_empty(): check("reported gain matches CHAR",health()-before,outcomes[0].actual)
	await frames(2); await shot("real-healing")
	check("real healing recovery finishes",true,tick(80).ok)
	check("effect work released",{},core.health_effects._pending)
	check("CHAR intake receipt released",0,core.actors.projection(core.snapshot().session,core.player_actor).record.vitals.receipt_count)
	refill(); var maximum: int = core.actors.vital_projection(core.snapshot().session,core.player_actor).maximum.health
	check("full-pool setup uses CHAR",true,set_pool(core.player_actor,"health",maximum).ok)
	check("full-health heal starts",true,begin_spell("starter-lesser-healing").ok)
	before_mana = mana(); before = health()
	check("full-health heal releases",true,tick(200).ok)
	check("full-health actual gain remains zero",0,outcomes.back().actual)
	check("full-health value stays clamped",before,health())
	check("full-health cast remains paid",before_mana-5,mana())
	check("full-health recovery",true,tick(80).ok)
	if stage == "absorption": absorption_checks()
	elif not case_spells.is_empty():
		owner_checks()
		npc_real_checks()
	if stage == "native": await real_native_checks()
	if not case_spells.is_empty() and stage != "absorption" and core.snapshot().ready: death_checks()
	observations.effects = outcomes.duplicate(true)
	if input.get("interactive",false):
		core.gates.release(hold,"casting-test"); await return_title(); select_control("Explore Privateer's Hold"); await wait_entry(); await frames(3); await press(KEY_F)
		while is_instance_valid(host): await host.get_tree().process_frame
	core.gates.release(hold,"casting-test"); await return_title()
	return result()

extends "res://tests/magic_timed_cases.gd"
## Paid production casts; isolated package models make boundary draws predictable.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-counter-v1"; return r
func counter_component(effect: String, chance := 100, duration := 6) -> Dictionary:
	return {"effect":effect,"variant":effect+".default","settings":{"duration":{"base":duration,"plus":0,"per_level":1},"chance":{"base":chance,"plus":0,"per_level":1}}}
func install_timed() -> void:
	var requested_stage := stage
	if stage == "invalid": stage = "counter-invalid"
	super.install_timed()
	stage = requested_stage
	var root: String = host.controller.mods.root.path_join("Mods/Counter")
	var package := manifest("counter.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["spells.json","models.json","health.json","costs.json","actor.json","scenario.json","policy.json","purposes.json","cheap.json","save-policy.json"]
	package.capabilities = ["data.magic-definitions-v1","data.magic-timed-v1","data.magic-health-v1","data.magic-casting-v1","data.npc-archetypes-v1","data.m2-scenario-v1","data.magic-counter-v1","data.npc-spellcasting-v1"]
	var extra := [authored("counter-dispel-certain","self","magic",[{"effect":"dispel-magic","variant":"dispel-magic.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]),authored("counter-dispel-fail","self","magic",[{"effect":"dispel-magic","variant":"dispel-magic.default","settings":{"chance":{"base":0,"plus":0,"per_level":1}}}]),authored("counter-external-bolt","projectile","magic",[component("counter-hit",0),timed_component("counter-external-fortify",4,6)]),authored("counter-unsuppressed","self","magic",[counter_component("paralysis")]),authored("counter-npc-reflect","self","magic",[counter_component("spell-reflection")]),authored("counter-self-absorb","self","magic",[counter_component("spell-absorption")]),authored("counter-self-reflect","self","magic",[counter_component("spell-reflection")]),authored("counter-budget","self","fire",[component("counter-hit",7),component("counter-hit",7)]),authored("counter-bolt","projectile","fire",[component("counter-hit",7)]),authored("counter-suppressed","self","magic",[counter_component("paralysis"),{"effect":"free-action","variant":"free-action.default","settings":{"duration":{"base":6,"plus":0,"per_level":1}}}]),authored("counter-mixed","self","magic",[timed_component("fortify-strength",4,6),{"effect":"counter-protected","variant":"counter-protected.default","settings":{"duration":{"base":6,"plus":0,"per_level":1}}}])]
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries.filter(func(e: Dictionary): return e.id == "lesser-damage-health")[0].value
	definition.classic = []; definition.variants = ["counter-hit.default"]; definition.targets = Magic.TARGETS
	extra.append({"id":"counter-hit","value":definition})
	var status: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries.filter(func(e: Dictionary): return e.id == "free-action")[0].value
	status.classic = []; status.provider = "magic.timed-free-action"; status.variants = ["counter-protected.default"]; status.label = "Protected fixture source"
	extra.append({"id":"counter-protected","value":status})
	var protected: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries.filter(func(e: Dictionary): return e.id == "free-action")[0].value
	protected.value.dispellable = false
	var models := [{"id":"counter-protected","value":protected}]
	var external: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries.filter(func(e: Dictionary): return e.id == "fortify-strength")[0].value
	external.value.save_modifier = -10000
	models.append({"id":"counter-external-fortify","value":external})
	var external_def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries.filter(func(e: Dictionary): return e.id == "fortify-strength")[0].value
	external_def.variants = ["counter-external-fortify.default"]; external_def.classic = []
	extra.append({"id":"counter-external-fortify","value":external_def})
	var absorbs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/counter_models.json")).entries[0].value
	absorbs.value.counter.self = true
	models.append({"id":"review-absorption","value":absorbs})
	var absorption_def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/counter_spells.json")).entries[0].value
	absorption_def.classic = []; absorption_def.variants = ["review-absorption.default"]; absorption_def.label = "Renamed custom interception"
	extra.append({"id":"review-absorption","value":absorption_def})
	extra.append(authored("counter-custom-absorb","self","magic",[counter_component("review-absorption")]))
	if stage == "composition":
		for spec in [["composition-illusion",["illusion"],false,100],["composition-destruction",["destruction"],true,99]]:
			var custom: Dictionary = absorbs.duplicate(true)
			custom.value.stacking = "strongest"; custom.value.counter.schools = spec[1]; custom.value.counter.self = spec[2]
			models.append({"id":spec[0],"value":custom})
			var custom_definition: Dictionary = absorption_def.duplicate(true)
			custom_definition.variants = [spec[0]+".default"]
			extra.append({"id":spec[0],"value":custom_definition})
			extra.append(authored(spec[0]+"-spell","self","magic",[counter_component(spec[0],spec[3],10000)]))
	if stage == "composition":
		var filler: Dictionary = protected.duplicate(true); filler.value.stacking = "independent"
		models.append({"id":"composition-fill","value":filler})
		var fill_definition: Dictionary = status.duplicate(true); fill_definition.variants = ["composition-fill.default"]
		extra.append({"id":"composition-fill","value":fill_definition})
		var fill_entry := {"effect":"composition-fill","variant":"composition-fill.default","settings":{"duration":{"base":10000,"plus":0,"per_level":1}}}
		extra.append(authored("composition-fill-spell","self","magic",[fill_entry.duplicate(true),fill_entry.duplicate(true),fill_entry.duplicate(true)]))
	if stage == "invalid-model":
		var missing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/counter_spells.json")).entries.filter(func(e: Dictionary): return e.id == "cure-paralysis")[0].value
		missing.variants = ["missing-counter-model.default"]
		extra.append({"id":"missing-counter-model","value":missing})
	if stage == "invalid": models[2].value.value.counter.schools = ["invented-school"]
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":models}))
	write(root.path_join("health.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"add","entries":[{"id":"counter-hit","value":{"schema":"magic-health-v1","kind":"effect","value":{"action":"damage","school":"destruction","recipients":"living-any","save_modifier":-10000},"provenance":{"fixture":"Deterministic positive retained incoming health"}}}]}))
	var save_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/health.json")).entries[0].value.value
	save_policy.save.minimum = 0
	if stage == "zero-value":
		save_policy.absorption_minimum = 0
		package.content.append("zero-quote.json")
		var casting: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries[0].value.value
		casting.minimum = 0
		write(root.path_join("zero-quote.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":casting}}]}))
	write(root.path_join("save-policy.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":save_policy,"provenance":{"fixture":"Declared zero lower save bound isolates exact interceptor accounting; ordinary save still draws; shipped baseline remains five"}}}]}))
	var costs := []
	for pair in [["counter-external-fortify","restoration",["duration","magnitude"]],["counter-hit","destruction",["magnitude"]],["counter-protected","restoration",["duration"]],["review-absorption","restoration",["duration","chance"]]]:
		var parts := {}
		for part: String in pair[2]: parts[part] = {"offset":0,"a":0,"b":1}
		costs.append({"id":pair[0],"value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":pair[1],"components":parts,"fixed":0},"provenance":{"fixture":"Affordable real minimum payment"}}})
	if stage == "composition":
		for id in ["composition-illusion","composition-destruction"]:
			costs.append({"id":id,"value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"restoration","components":{"duration":{"offset":0,"a":0,"b":1},"chance":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Actual affordable strongest counter source with independent permissions"}}})
	if stage == "composition": costs.append({"id":"composition-fill","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"restoration","components":{"duration":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Actual independent source-cap boundary"}}})
	if stage == "invalid-model": costs.append({"id":"missing-counter-model","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"restoration","components":{},"fixed":5},"provenance":{"fixture":"Complete cost/definition deliberately lacks required counter model"}}})
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	var cheap := []
	for pair in [["paralysis","thaumaturgy",["duration","chance"]],["free-action","restoration",["duration"]],["spell-absorption","restoration",["duration","chance"]],["spell-reflection","thaumaturgy",["duration","chance"]],["dispel-magic","mysticism",["chance"]]]:
		var parts := {}
		for part: String in pair[2]: parts[part] = {"offset":0,"a":0,"b":1}
		cheap.append({"id":pair[0],"value":{"value":{"school":pair[1],"components":parts,"fixed":0}}})
	write(root.path_join("cheap.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":cheap}))
	# A loose policy changes a meaningful supported choice and wins the package.
	write(root.path_join("policy.json"),JSON.stringify({"domain":"magic.counter","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":{"reflection_limit":2,"order":["reflection","absorption"],"permissions":{}}}}]}))
	if stage == "review": write(host.controller.mods.root.path_join("Overrides/counter-policy.json"),JSON.stringify({"domain":"magic.counter","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":{"reflection_limit":1,"order":["absorption","reflection"],"permissions":{"counter-hit":{"absorption":false,"reflection":true}}}}}]}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":extra}))
	write(root.path_join("purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[{"id":"counter-external-bolt","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"harm","provenance":{"fixture":"Zero-loss hostile plus external buff provenance fixture"}}},{"id":"counter-bolt","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"harm","provenance":{"fixture":"Real enemy bolt through production executor"}}},{"id":"counter-npc-reflect","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"buff-self","provenance":{"fixture":"Real full reflector for finite bounce test"}}}]}))
	var assigned := ["enemy-spell-absorption","enemy-spell-reflection","enemy-cure-paralysis"] if stage == "npc" else ["counter-bolt","counter-external-bolt","counter-npc-reflect","enemy-spell-absorption","enemy-spell-reflection","enemy-cure-paralysis"]
	write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":assigned}}}]}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for id in ["starter-spell-absorption","starter-spell-reflection","starter-cure-paralysis","starter-dispel-magic"]:
		if not grants.any(func(g: Dictionary): return g.spell == id): grants.append({"spell":id,"source":"counter-fixture","protected":false})
	for spell: Dictionary in extra:
		if spell.value.kind == "spell": grants.append({"spell":spell.id,"source":"counter-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "counter.fixture" and e.enabled): host.controller.mods.edit("counter.fixture","toggle")
func clear_sources() -> void:
	var ids: Array = core.timed_effects._states.get(core.player_actor,{}).keys()
	if not ids.is_empty(): selected_remove(ids,"counter-clear-"+str(core.timed_effects._revision))
func retry_stock_timing() -> bool:
	core.gates.release(hold,"casting-test"); hold = 0
	shell.retry_magic_timing()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return core.casting._step.is_empty() and core.casting._work.is_empty() and shell.message.is_empty()
func respond_choice(selected: String) -> Dictionary:
	shell.sync_magic_choices()
	var top: Dictionary = shell.windows.top()
	check("stock paid Dispel picker is current","magic-choice",top.get("window",""))
	return shell.respond_magic_choice(top,selected)
func basic_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	await cast_checked("starter-spell-absorption"); await cast_checked("starter-spell-reflection")
	check("real castable absorption source",1,effect_rows("spell-absorption").size())
	check("real castable reflection source",1,effect_rows("spell-reflection").size())
	var captured: Dictionary = core.timed_effects.persistence.capture_state()
	check("captured interception power and provenance validate",true,core.timed_effects.persistence.save_validate(captured).ok)
	if not captured.states.has(actor): observations.missing_sources = captured; return
	var invalid: Dictionary = captured.duplicate(true); invalid.states[actor].values()[0].origin.bundle = ""
	check("missing source bundle rejects atomically",false,core.timed_effects.persistence.save_validate(invalid).ok)
	check("invalid reconstruction mutates no live state",captured,core.timed_effects.persistence.capture_state())
	clear_sources()
	if DisplayServer.get_name() != "headless":
		await cast_checked("counter-mixed"); await cast_checked("starter-dispel-magic")
		shell.schedule_render(); await frames(3); await shot("paid-dispel-picker")
		check("clean paid picker cancels through stock control",true,respond_choice("").ok)
		check("clean picker resumes retained recovery",true,tick(100).ok)
		clear_sources()
	await cast_checked("counter-unsuppressed")
	check("Cure starts with unsuppressed paralysis",true,core.casting.conditions(actor).paralyzed)
	refill()
	var before_cure: int = mana()
	if not await cast_checked("starter-cure-paralysis"): return
	check("unsuppressed Cure pays and removes active paralysis",true,mana() < before_cure and effect_rows("paralysis").is_empty())
	clear_sources()
	await cast_checked("counter-suppressed")
	check("eligible cure route retains suppressed paralysis",1,effect_rows("paralysis").size())
	check("Free Action suppresses casting restriction",false,core.casting.conditions(actor).paralyzed)
	refill(); check("eligible suppressed Cure starts",true,begin_spell("starter-cure-paralysis").ok)
	core.health_effects.faults.after_utility_intake = true
	check("committed Cure can lose acknowledgement",false,tick(200).ok)
	var cured_sources: Dictionary = core.timed_effects._states.duplicate(true)
	var cure_draws: Dictionary = core.randomness.snapshot()
	check("exact Cure recovery completes",true,retry_stock_timing())
	check("Cure recovery repeats no source mutation",cured_sources,core.timed_effects._states)
	check("Cure recovery repeats no MAGIC checks",cure_draws.sources.magic,core.randomness.snapshot().sources.magic)
	check("Cure recovery clock settles",true,tick(100).ok)
	check("Cure removes suppressed paralysis",[],effect_rows("paralysis"))
	check("Cure preserves independent Free Action",1,effect_rows("free-action").size())
	clear_sources(); await cast_checked("counter-mixed")
	var bundles: Dictionary = core.health_effects.counter.bundles(scope,actor)
	check("dispellability selects only eligible surviving entries",1,bundles.choices.size())
	check("protected entry is not selectable",1,bundles.choices[0].components.size())
	await cast_checked("starter-dispel-magic")
	var picker: Dictionary = core.health_effects.counter.choice_projection(scope,actor)
	check("committed Dispel creates paid choice",true,not picker.operation.is_empty())
	check("unresolved choice blocks native capture",false,core.health_effects.capture_ready())
	var before: int = mana()
	check("Dispel picker cancellation releases",true,respond_choice("").ok)
	check("paid cancellation refunds nothing",before,mana())
	check("cancel resumes retained recovery",true,tick(100).ok)
	check("cancellation removes no source",1,effect_rows("fortify-strength").size())
	await cast_checked("starter-dispel-magic"); picker = core.health_effects.counter.choice_projection(scope,actor)
	var draws: Dictionary = core.randomness.snapshot()
	check("own spell selected bundle dispels automatically",true,respond_choice(picker.choices[0].id).ok)
	check("own Dispel draws no generic or external chance",draws,core.randomness.snapshot())
	check("selected choice resumes retained recovery",true,tick(100).ok)
	check("only selected eligible contributions removed",[],effect_rows("fortify-strength"))
	check("protected mixed contribution survives",1,effect_rows("counter-protected").size())
	check("completed picker releases processing state",true,core.health_effects.counter.capture_ready())
	check("stale callback cannot remove surviving source",false,core.health_effects.counter.choose(scope,actor,picker.operation,picker.choices[0].id).ok)
	clear_sources(); await cast_checked("counter-mixed"); await cast_checked("starter-dispel-magic")
	picker = core.health_effects.counter.choice_projection(scope,actor)
	selected_remove([effect_rows("fortify-strength")[0].id],"counter-stale-selection")
	check("changed stable selection rejects without substitution",false,respond_choice(picker.choices[0].id).ok)
	check("stale picker remains explicitly cancelable",true,respond_choice("").ok)
	check("stale cancel resumes recovery",true,tick(100).ok)
	clear_sources()
	actor_adapter_checks()
func actor_adapter_checks() -> void:
	# Explicit coordinator grants isolate the shared cast boundary. This is not
	# an AI policy assignment or permission to expose player choices to NPCs.
	var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	check("coordinator releases prior NPC knowledge",true,core.magic.release_npc(core.provider,scope,npc).ok)
	check("controlled choice grants use real book owner",true,core.magic.initialize_npc(core.provider,scope,npc,[{"spell":"starter-dispel-magic","source":"actor-adapter-fixture","protected":false},{"spell":"starter-recall","source":"actor-adapter-fixture","protected":false}]).ok)
	var ctx: Dictionary = core.casting.world.context(); var origin: Vector3 = ctx.poses[npc].eye
	var aim := {"origin":origin,"direction":Vector3.FORWARD}
	var mana_before: int = core.actors.vital_projection(scope,npc).current.magicka
	var draws: Dictionary = core.randomness.snapshot()
	for spell in ["starter-dispel-magic","starter-recall"]:
		var admitted := npc_selection(npc,spell,aim)
		check("NPC player-choice adapter rejects before payment "+spell,"unsupported_effect_actor",admitted.get("kind"))
		check("rejected NPC choice has no active cast "+spell,false,core.casting.casting(npc))
	check("unsupported NPC choices debit no magicka",mana_before,int(core.actors.vital_projection(scope,npc).current.magicka))
	check("unsupported NPC choices draw no RNG",draws,core.randomness.snapshot())
	check("controlled choice knowledge releases",true,core.magic.release_npc(core.provider,scope,npc).ok)
func interception_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	await cast_checked("counter-custom-absorb")
	set_pool(actor,"health",40); set_pool(actor,"magicka",20)
	var before: int = mana()
	check("budgeted paid spell starts",true,begin_spell("counter-budget").ok)
	core.health_effects.faults.after_intake = true
	check("committed absorption can lose acknowledgement",false,tick(200).ok)
	check("unfinished absorption has no popup",false,"Spell was absorbed." in shell.gameplay_hud.notices.rows())
	var after_refund: int = mana(); var retained: Dictionary = core.randomness.snapshot()
	check("same incoming entry retry settles",true,retry_stock_timing())
	check("one committed absorption popup",["Spell was absorbed."],shell.gameplay_hud.notices.rows().filter(func(row): return row.begins_with("Spell was absorbed.")))
	check("retry cannot refund twice",after_refund,mana())
	check("retry continues remaining magnitude exactly once",int(retained.sources.magic.logical_count)+2,int(core.randomness.snapshot().sources.magic.logical_count))
	check("original caster shares actual debit refund cap",before,mana())
	check("unbudgeted second entry proceeds to damage",33,health())
	check("budget recovery settles",true,tick(100).ok)
	clear_sources(); await cast_checked("counter-self-absorb")
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var ctx: Dictionary = core.casting.world.context(); var origin: Vector3 = ctx.poses[npc].eye
	var aim := {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	before = health(); refill()
	var full_mana: int = mana()
	check("full-capacity incoming spell readies",true,npc_selection(npc,"counter-bolt",aim).ok)
	check("full-capacity incoming spell starts",true,attempt_cast(npc).ok)
	check("full-capacity incoming spell releases",true,tick(200).ok)
	check("full-capacity incoming spell resolves",true,tick(1000).ok)
	check("full capacity cannot absorb eligible destruction",before-7,health())
	check("failed full-capacity absorption grants no partial refund",full_mana,mana())
	clear_sources(); await cast_checked("counter-self-reflect")
	ctx = core.casting.world.context(); origin = ctx.poses[npc].eye
	aim = {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	var npc_before: int = core.actors.vital_projection(scope,npc).current.health
	before = health()
	check("real enemy bolt readies",true,npc_selection(npc,"counter-bolt",aim).ok)
	check("real enemy bolt starts",true,attempt_cast(npc).ok)
	check("real projectile releases once",true,tick(200).ok)
	check("intercepted entry returns directly",true,tick(1000).ok)
	check("real return is announced after routing",true,"Spell was reflected." in shell.gameplay_hud.notices.rows())
	check("reflection protects recipient",before,health())
	check("reflection uses actual original caster recipient",npc_before-7,int(core.actors.vital_projection(scope,npc).current.health))
	check("direct return creates no second projectile",{},core.casting._flights)
	check("fulfilled defense work releases",{},core.health_effects._pending)
	check("attribution retains original caster",npc,outcomes[-1].caster)
	check("reflector retained separately",actor,outcomes[-1].reflector)
	ctx = core.casting.world.context(); origin = ctx.poses[npc].eye
	aim = {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	check("real enemy reflector readies",true,npc_selection(npc,"counter-npc-reflect",aim).ok)
	check("real enemy reflector starts",true,attempt_cast(npc).ok)
	check("real enemy reflector applies",true,tick(200).ok)
	check("real enemy reflector recovery",true,tick(100).ok)
	check("real NPC defense source materializes",true,core.timed_effects._states.get(npc,{}).values().any(func(r: Dictionary): return r.model.action == "spell-reflection"))
	observations.npc_defense = {"last_result":core.casting.last_result,"states":core.timed_effects._states.get(npc,{})}
	ctx = core.casting.world.context(); origin = ctx.poses[npc].eye
	aim = {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	before = health()
	check("two-reflector bolt readies",true,npc_selection(npc,"counter-bolt",aim).ok)
	check("two-reflector bolt starts",true,attempt_cast(npc).ok)
	check("two-reflector bolt releases",true,tick(200).ok)
	check("finite chain completes",true,tick(1000).ok)
	check("two bounces terminate at configured limit",before-7,health())
	check("finite return chain retains count",2,outcomes[-1].return_count)
	check("finite chain leaves no processing tree",{},core.health_effects._pending)
	clear_sources()
func composition_checks() -> void:
	var actor: String = core.player_actor
	await cast_checked("composition-illusion-spell"); await cast_checked("composition-destruction-spell")
	var records: Dictionary = core.timed_effects._states.get(actor,{})
	check("both actual strongest sources survive",2,records.size())
	var eligible: Dictionary = core.health_effects.counter.chance(actor,"spell-absorption",{"school":"destruction"},true)
	check("ineligible stronger source cannot suppress eligible self ward",99,eligible.get("percent"))
	check("selected ward preserves its independent permission identity","composition-destruction",records.get(eligible.get("source",""),{}).get("effect",""))
	var own: Dictionary = core.health_effects.counter.chance(actor,"spell-absorption",{"school":"illusion"},true)
	check("no-self illusion ward remains ineligible for own spell","",own.get("source",""))
	var foreign: Dictionary = core.health_effects.counter.chance(actor,"spell-absorption",{"school":"illusion"},false)
	check("foreign illusion entry selects its own distinct source",100,foreign.get("percent"))
	set_pool(actor,"health",40); set_pool(actor,"magicka",20)
	check("mixed-permission strongest actual cast begins",true,begin_spell("counter-budget").ok)
	check("mixed-permission strongest actual entries settle",true,tick(200).ok)
	check("eligible strongest source absorbs only budgeted entry",33,health())
	check("eligible strongest refund retains actual-debit cap",20,mana())
	check("mixed-permission cast recovery settles",true,tick(100).ok)
	check("mixed-permission cast releases processing",{},core.health_effects._pending)
	check("strongest source permissions remain native-valid",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)
	var scope: String = core.snapshot().session
	var intent := selection(actor,"starter-spell-absorption")
	check("new counter source is useful below known capacity",true,core.health_effects.ai_useful(scope,actor,actor,intent.settings,{"purpose":"buff-self"},intent).useful)
	for i in 42:
		if not await cast_checked("composition-fill-spell"): return
	check("actual independent casts reach current source cap",128,core.timed_effects._states.get(actor,{}).size())
	check("AI rejects a new counter source at known capacity",false,core.health_effects.ai_useful(scope,actor,actor,intent.settings,{"purpose":"buff-self"},intent).useful)
	check("capacity query changes no source count",128,core.timed_effects._states.get(actor,{}).size())
	clear_sources()
func counter_npc_checks() -> void:
	var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var mana_before: int = core.actors.vital_projection(scope,npc).current.magicka
	for i in 120:
		var advanced := tick(50)
		if not advanced.ok: observations.npc_failure = advanced; break
		if core.timed_effects._states.get(npc,{}).size() >= 2: break
	check("autonomous caster chooses castable absorption",true,ai_starts.any(func(r: Dictionary): return r.spell == "enemy-spell-absorption"))
	check("autonomous caster chooses castable reflection",true,ai_starts.any(func(r: Dictionary): return r.spell == "enemy-spell-reflection"))
	check("autonomous defense choices create actual NPC sources",2,core.timed_effects._states.get(npc,{}).size())
	check("autonomous counter defenses pay real CHAR magicka",true,int(core.actors.vital_projection(scope,npc).current.magicka) < mana_before)
	var starts: int = ai_starts.size()
	for i in 6: check("covered NPC interval settles",true,tick(50).ok)
	check("AI avoids early same-source defense refresh",starts,ai_starts.size())
	check("AI avoids cure when no paralysis exists",false,ai_starts.any(func(r: Dictionary): return r.spell == "enemy-cure-paralysis"))
	observations.ai_starts = ai_starts.duplicate(true)
func removal_checks() -> void:
	check("ordinary NPC scheduler initializes its assigned book",true,tick(1).ok)
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var ctx: Dictionary = core.casting.world.context(); var origin: Vector3 = ctx.poses[npc].eye
	var aim := {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	var readied := npc_selection(npc,"counter-external-bolt",aim)
	observations.external_ready = readied
	check("external-source fixture readies real enemy payload",true,readied.ok)
	check("external-source payload starts",true,attempt_cast(npc).ok)
	check("external-source projectile releases",true,tick(200).ok)
	check("external-source projectile impacts",true,tick(1000).ok)
	check("external active source exists",1,effect_rows("counter-external-fortify").size())
	if effect_rows("counter-external-fortify").is_empty(): return
	check("source retains original external caster",npc,effect_rows("counter-external-fortify")[0].caster)
	await cast_checked("counter-dispel-fail")
	var picker: Dictionary = core.health_effects.counter.choice_projection(scope,actor)
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	var failed := respond_choice(picker.choices[0].id)
	check("external selected Dispel has one failed chance","chance-failed",failed.get("kind"))
	check("failed Dispel appears on HUD","Dispel magic failed...",shell.gameplay_hud.notices.announcement.get("text"))
	check("external chance consumes exactly one draw",draws+1,int(core.randomness.snapshot().sources.magic.logical_count))
	check("failed Dispel preserves external contribution",1,effect_rows("counter-external-fortify").size())
	check("failed choice resumes recovery",true,tick(100).ok)
	await cast_checked("counter-dispel-certain")
	picker = core.health_effects.counter.choice_projection(scope,actor)
	draws = core.randomness.snapshot().sources.magic.logical_count
	check("external selected Dispel succeeds",true,respond_choice(picker.choices[0].id).ok)
	var hud = shell.gameplay_hud.notices
	check("second paid result reaches HUD without replacing a busy message",true,"Dispel magic was a success..." in hud.rows() or hud.announcement.get("text") == "Dispel magic was a success...")
	check("guaranteed external chance still draws once",draws+1,int(core.randomness.snapshot().sources.magic.logical_count))
	check("successful Dispel removes external source",[],effect_rows("counter-external-fortify"))
	check("successful external choice resumes recovery",true,tick(100).ok)
	check("external choice and removal records released",true,core.health_effects.counter.capture_ready())
func zero_value_checks() -> void:
	var actor: String = core.player_actor
	await cast_checked("counter-custom-absorb")
	set_pool(actor,"health",40); set_pool(actor,"magicka",20)
	var before: int = mana(); var draws: int = core.randomness.snapshot().sources.magic.logical_count
	check("zero-value paid-mode cast starts",true,begin_spell("counter-budget").ok)
	check("zero-value entries complete",true,tick(200).ok)
	check("zero-value cannot counterfeit absorption protection",26,health())
	check("zero-value creates no magicka",before,mana())
	check("zero-value eligibility skips interception rolls",draws+4,int(core.randomness.snapshot().sources.magic.logical_count))
	check("zero-value recovery completes",true,tick(100).ok)
	check("zero-value deliveries release processing",{},core.health_effects._pending)
	clear_sources()
func review_checks() -> void:
	var actor: String = core.player_actor
	check("loose counter policy wins package",1,core.health_effects.counter.policy().value.reflection_limit)
	check("counter policy reports loose provenance","@loose",core.magic.definitions.query("magic.counter","profiles","default").record.winner.provider)
	await cast_checked("counter-custom-absorb")
	var receiver: RefCounted = core.health_effects
	check("new packaged effect prepares its own rules",true,receiver._fingerprints.has("review-absorption"))
	var exposed: Dictionary = receiver.counter.policy()
	exposed.value.permissions["counter-hit"].absorption = true
	exposed.value.order.clear()
	check("prepared policy keeps winning loose order and legacy resistance",["absorption","reflection","resistance"],receiver._counter_rules.value.order)
	check("prepared policy retains detached loose denial",false,receiver._counter_rules.value.permissions["counter-hit"].absorption)
	var detached: Dictionary = core.timed_effects.model("review-absorption"); detached.value.counter.schools.clear()
	check("resolved nested source policy is detached",["destruction"],core.timed_effects.model("review-absorption").value.counter.schools)
	set_pool(actor,"health",40); set_pool(actor,"magicka",20)
	check("custom source effect with permission override starts",true,begin_spell("counter-budget").ok)
	check("custom permission reaches actual owner",true,tick(200).ok)
	check("independent absorption bypass is honored",26,health())
	check("two-component hit cannot publish a single-effect fingerprint",false,receiver._fingerprints.has("counter-hit"))
	check("review recovery settles",true,tick(100).ok)
	var current: Dictionary = core.timed_effects.persistence.capture_state()
	check("custom identity reconstructs with current model",true,core.timed_effects.persistence.save_validate(current).ok)
	current.states[actor].values()[0].model.counter.self = false
	check("required changed model rejects without mutation",false,core.timed_effects.persistence.save_validate(current).ok)
	clear_sources()
func counter_native_checks(reader := false) -> void:
	if not reader:
		await cast_checked("starter-spell-absorption"); await cast_checked("starter-spell-reflection")
		var expected := current_timed_facts()
		check("current counter native state validates",true,core.timed_effects.persistence.save_validate(expected.effects).ok)
		if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
		var slot := await save_named("Countermagic sources")
		check("actual native counter snapshot commits",true,not slot.is_empty())
		if slot.is_empty(): observations.save_failure = {"state":core.snapshot(),"message":shell.message}; return
		expected["identity"] = slot
		write(sandbox.path_join("counter-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
		if shell.save_picker.active(): shell.save_picker.back()
		if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	var expected: Dictionary = preload("res://scripts/save/bounded_json.gd").normalize(JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("counter-native-expected.json"))))
	_native_origin = core.snapshot().session; _pause_native = true
	var count: int = outcomes.size()
	await load_slot(expected.identity); expected.erase("identity")
	check("native counter reconstruction reaches ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("native counter restores exact sources/pools/practice",expected,current_timed_facts())
	check("native reconstruction replays no cast/refund",count,outcomes.size())
	check("native source remaining lifetime expires normally",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)
	await until_expiry()
	check("native counter expiration releases current sources",{},core.timed_effects._states)
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete current counter content validates",stage not in ["invalid","invalid-model"],host.controller.prepared_content.ok)
	if stage in ["invalid","invalid-model"]:
		observations.publication_failure = host.controller.prepared_content
		check("invalid source/model rejects whole candidate",true,str(host.controller.prepared_content).contains("interception source permissions" if stage == "invalid" else "Reserved counter provider requires"))
		check("invalid counter candidate publishes no partial catalog",true,host.controller.providers.magic_data._index.is_empty())
		return result()
	if not host.controller.prepared_content.ok: observations.publication_failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved); core.casting.started.connect(started)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await counter_native_checks(true)
		return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(3)
	check("normal PH enters for counter checks",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	match stage:
		"basic": await basic_checks()
		"interception": await interception_checks()
		"review": await review_checks()
		"zero-value": await zero_value_checks()
		"removal": await removal_checks()
		"npc": await counter_npc_checks()
		"composition": await composition_checks()
		"native": await counter_native_checks()
	observations.outcomes = outcomes.duplicate(true); observations.resolutions = resolutions.duplicate(true)
	if hold != 0: core.gates.release(hold,"casting-test"); hold = 0
	if core.snapshot().ready: await return_title()
	check("retirement releases picker and source-removal work",true,core.health_effects.counter.capture_ready())
	return result()

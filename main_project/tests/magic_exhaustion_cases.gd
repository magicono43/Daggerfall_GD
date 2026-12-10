extends "res://tests/magic_timed_cases.gd"
## Production fatigue delivery, real MOVE/NPC context and protected TIME hour.
## Only published policy/content and ordinary setup pools are controlled.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-exhaustion-v1"; return r
func install_timed() -> void:
	var requested := stage
	stage = "exhaustion-"+stage
	super.install_timed(); stage = requested
	var root: String = host.controller.mods.root.path_join("Mods/Exhaustion")
	var package := manifest("exhaustion.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["spells.json","scenario.json","policy.json"]
	package.capabilities = ["data.magic-definitions-v1","data.m2-scenario-v1","data.resource-consequences-v1"]
	var drain: Dictionary = timed_component("damage-fatigue-over-time",1,5) if stage in ["periodic","oscillation"] else component("damage-fatigue",1)
	var spell: Dictionary = authored("exhaustion-ordered","self","magic",[drain,component("lesser-heal-health",3)])
	if stage in ["capacity","capacity-danger"]:
		spell = authored("exhaustion-ordered","self","magic",[component("drain-strength",200),component("drain-endurance",200),component("lesser-heal-health",3)])
		package.content.append_array(["attribute-models.json","attribute-costs.json"])
		package.capabilities.append_array(["data.magic-attribute-v1","data.magic-casting-v1"])
		var penalties := []; var prices := []
		for effect in ["drain-strength","drain-endurance"]:
			var penalty: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_models.json")).entries.filter(func(r: Dictionary): return r.id == effect)[0].value
			penalty.value.ordinary_limit = false; penalties.append({"id":effect,"value":penalty})
			var price: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_costs.json")).entries.filter(func(r: Dictionary): return r.id == effect)[0].value
			for part: Dictionary in price.value.components.values(): part.a = 0; part.b = 1; part.offset = 0
			price.value.fixed = 0; prices.append({"id":effect,"value":price})
		write(root.path_join("attribute-models.json"),JSON.stringify({"domain":"magic.attribute","path":"profiles","operation":"patch","entries":penalties}))
		write(root.path_join("attribute-costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":prices}))
	var spells := [spell]
	if stage == "oscillation":
		spells.append(authored("exhaustion-regen","self","magic",[timed_component("regenerate-fatigue",1,5)]))
		package.content.append("oscillation.json"); package.capabilities.append("data.magic-timed-v1")
		var regen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/resource_timed_models.json")).entries.filter(func(r: Dictionary): return r.id == "regenerate-fatigue")[0].value
		regen.value.unit = "internal-64"
		write(root.path_join("oscillation.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"regenerate-fatigue","value":regen}]}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":spells}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for row: Dictionary in spells: grants.append({"spell":row.id,"source":"exhaustion-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/resource_consequences.json")).entries[0].value
	var danger: bool = stage in ["danger","capacity-danger"]
	policy.threat = {"near_metres":1000 if danger else 0,"aware_metres":1000 if danger else 0,"pursuit":danger}
	if stage == "mod-review":
		package.content.append("recovery.json"); package.capabilities.append("data.actor-baseline-v1")
		var recovery: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/recovery.json")).entries[0].value
		recovery.pool_divisor = 2
		write(root.path_join("recovery.json"),JSON.stringify({"domain":"actor.baseline","path":"recovery","operation":"patch","entries":[{"id":"player","value":recovery}]}))
		write(host.controller.mods.root.path_join("Overrides/exhaustion-recovery.json"),JSON.stringify({"domain":"actor.baseline","path":"recovery","operation":"patch","entries":[{"id":"player","value":{"pool_divisor":4}}]}))
	if stage == "invalid": policy.npc_depletion = "invented-behavior"
	write(root.path_join("policy.json"),JSON.stringify({"domain":"actor.resource-consequences","path":"profiles","operation":"replace","entries":[{"id":"default","value":policy}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "exhaustion.fixture" and e.enabled): host.controller.mods.edit("exhaustion.fixture","toggle")
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete exhaustion composition validates",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		observations.publication = host.controller.prepared_content
		check("content cannot claim absent NPC exhaustion behavior",true,str(host.controller.prepared_content).contains("NPC depletion requires"))
		return result()
	if not host.controller.prepared_content.ok: observations.publication = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved); core.casting.started.connect(started)
	core.state_changed.connect(entry_state)
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(3)
	check("PH enters with actual consequence adapters",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	check("fatigue setup uses typed CHAR intake",true,set_pool(actor,"fatigue",100 if stage in ["periodic","oscillation"] else 1).ok)
	check("health setup uses typed CHAR intake",true,set_pool(actor,"health",20).ok)
	refill()
	var medical: int = core.actors.activity_projection(scope,actor).practice.medical
	var now: int = core.calendar.query().timestamp
	check("actual paid exhaustion spell begins",true,begin_spell("exhaustion-ordered").ok)
	var released := tick(200); observations.release = released
	check("fatigue source completes actual delivery",true,released.ok)
	if not released.ok: observations.pending = str(core.health_effects._pending); return result()
	if stage in ["periodic","oscillation"]:
		check("initial periodic tick converts fatigue once",36,core.actors.vital_projection(scope,actor).current.fatigue)
		if stage == "oscillation":
			check("first cast recovery settles before second source",true,tick(100).ok)
			refill()
			check("independent recovery source begins",true,begin_spell("exhaustion-regen").ok)
			check("independent recovery source releases",true,tick(200).ok)
			check("modded internal fatigue recovery uses one unit",37,core.actors.vital_projection(scope,actor).current.fatigue)
		var rows: Array = core.timed_effects._states.get(actor,{}).values()
		check("actual periodic fatigue sources are active",2 if stage == "oscillation" else 1,rows.size())
		if rows.is_empty(): return result()
		var due: int = core.timed_effects._pulse_due(rows[0])
		for i in 12:
			if core.resource_consequences.active(): break
			tick(1000)
		check("depletion stops ordinary advance at actual due instant",due,core.calendar.query().timestamp)
		check("periodic fatigue source hands off current collapse",true,core.resource_consequences.active())
	if stage in ["danger","capacity-danger"]:
		check("real exhaustion-purpose threat requests confirmed player death","dead",core.snapshot().status)
		check("later healing cannot revive exhaustion death",0,health())
		check("exhaustion death advances no forced hour",true,core.calendar.query().timestamp-now < 3600000)
		check("terminal death releases original fatigue intake",0,core.actors._actors[actor].record.vitals.receipt_count)
		if stage == "capacity-danger":
			check("source-clamp death preserves original causal attribution",{"source":actor,"cause":"spell-attribute","component":"drain-endurance"},core.actors._actors[actor].record.lethal.fact.attribution)
			check("source-clamp death releases modifier publication",{},core.actors.magic_modifiers._pending)
	else:
		check("same-instant recovery preserves the admitted collapse",1 if stage == "oscillation" else 0,core.actors.vital_projection(scope,actor).current.fatigue)
		check("same-instant paid bundle retains its ordered healing",23,health())
		check("CHAR owns the current collapse episode",true,core.resource_consequences.active())
		check("original source request is released after handoff",false,core.resource_consequences._episode.has("source_request"))
		check("original fatigue receipt is released",0,core.actors._actors[actor].record.vitals.receipt_count)
		check("current collapse blocks native capture",false,core.actors.persistence.capture_records(core.provider,scope).ok)
		check("current collapse keeps simulation gated",false,core.gates.simulation())
		var rng: Dictionary = core.randomness.snapshot(); var current: Dictionary = core.resource_consequences.projection()
		for i in 10: core.resource_consequences.projection()
		check("collapse projection is pure",current,core.resource_consequences.projection())
		check("collapse query consumes no random draws",rng,core.randomness.snapshot())
		core.gates.release(hold,"casting-test"); hold = 0
		var before_hour: int = core.calendar.query().timestamp
		var pause: int = core.gates.acquire("exhaustion-test-pause",scope,["simulation"])
		check("independent pause suspends collapse without technical failure",true,core.resource_consequences.progress().ok)
		check("paused collapse consumes no calendar time",before_hour,core.calendar.query().timestamp)
		core.gates.release(pause,"exhaustion-test-pause")
		var budget: int = core.calendar.scheduler.budget
		if stage == "oscillation":
			core.calendar.scheduler.budget = 1
			check("protected hour can yield an exact budgeted continuation",true,core.resource_consequences.progress().ok and core.calendar.pending())
			var pending: Dictionary = core.calendar.scheduler.ticket()
			var paused_endpoint: int = core.calendar.query().timestamp
			pause = core.gates.acquire("exhaustion-test-pause",scope,["simulation"])
			for i in 3: check("focus/pause retains admitted continuation "+str(i),true,core.resource_consequences.progress().ok)
			check("pause preserves exact pending TIME ticket",pending,core.calendar.scheduler.ticket())
			check("pause preserves actual elapsed endpoint",paused_endpoint,core.calendar.query().timestamp)
			core.gates.release(pause,"exhaustion-test-pause")
		for i in 128:
			if not core.resource_consequences.active(): break
			shell.advance_calendar(0.0)
		core.calendar.scheduler.budget = budget
		hold = core.gates.acquire("casting-test",scope,["simulation"])
		observations.collapse = {"state":core.resource_consequences.projection(),"message":shell.message,"simulation":core.gates.simulation()}
		check("safe collapse reaches its correct owner endpoint",stage == "capacity",core.resource_consequences.active())
		check("safe collapse advances exactly one required hour",3600000,core.calendar.query().timestamp-before_hour)
		check("safe collapse uses ordinary capped fatigue recovery",stage != "capacity",core.actors.vital_projection(scope,actor).current.fatigue > 0)
		check("safe collapse awards one raw Medical practice",medical+1,core.actors.activity_projection(scope,actor).practice.medical)
		if stage == "mod-review":
			check("loose recovery policy wins the package","@loose",core.magic.definitions.query("actor.baseline","recovery","player").record.winner.provider)
			check("modded recovery divisor reaches actual exhaustion hour",int(core.actors.vital_projection(scope,actor).maximum.fatigue)/4,int(core.actors.vital_projection(scope,actor).current.fatigue))
		if stage in ["periodic","oscillation"]: check("protected hour propagates and expires original fatigue sources",{},core.timed_effects._states.get(actor,{}))
		if stage == "oscillation":
			var depletions: int = outcomes.filter(func(e: Dictionary): return e.pool == "fatigue" and e.action == "damage" and int(e.actual) > 0).size()
			check("recovery and subsequent depletion remain one protected collapse",true,depletions >= 3)
		var endpoint: int = core.calendar.query().timestamp
		if stage == "capacity":
			check("zero-capacity collapse retains real incapacitation","incapacitated",core.resource_consequences.projection().phase)
			check("attribute clamp retains its actual original attribution",{"source":actor,"cause":"spell-attribute","component":"drain-endurance"},core.resource_consequences._episode.source)
			check("completed hour request is released while incapacity remains",false,core.resource_consequences._episode.has("hour"))
			check("attribute clamp retains no source processing replacement",{},core.actors.magic_modifiers._pending)
			check("attribute clamp releases depleted-pool transition",0,core.actors._actors[actor].record.vitals.pending_count)
			check("attribute clamp event reports its actual exhaustion handoff",true,outcomes.any(func(e: Dictionary): return e.action == "drain-attribute" and e.pool == "endurance" and e.get("settlement",{}).get("interrupted",false)))
		else: check("completed episode has no retained processing tree",{},core.resource_consequences._episode)
		check("obsolete progression cannot repeat the hour",true,core.resource_consequences.progress().ok)
		check("obsolete progression preserves endpoint",endpoint,core.calendar.query().timestamp)
		if stage != "capacity": check("post-collapse paid recovery resumes",true,tick(100).ok)
		if DisplayServer.get_name() != "headless": await shot("resource-safe-collapse")
	observations.outcomes = outcomes.duplicate(true)
	if hold != 0: core.gates.release(hold,"casting-test"); hold = 0
	if not core.snapshot().session.is_empty(): await return_title()
	return result()

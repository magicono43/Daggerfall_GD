extends "res://tests/magic_timed_cases.gd"
var physical_events := []
var released_casts := []
## Real content publication/PH casting and NPC consumers. Pool setup and the
## isolated encounter/mod parameters are controlled; no alternate effect engine.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-utility-v1"; return r
func install_timed() -> void:
	# The superclass's invalid case deliberately removes the Strength
	# clock. Keep that separate so omission tests the detector alone.
	var requested := stage
	if requested == "invalid": stage = "basic"
	super.install_timed()
	stage = requested
	if stage == "crowd":
		# The full current PH population/treasure inputs exercise the new query;
		# this is one focused path measurement, not a broad performance sweep.
		var timed_root: String = host.controller.mods.root.path_join("Mods/Timed")
		var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
		write(timed_root.path_join("layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout}}]}))
		var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value
		write(timed_root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"requirements":scenario.requirements,"magic":scenario.magic}}]}))
	var root: String = host.controller.mods.root.path_join("Mods/Utility")
	var package := manifest("utility.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["spells.json","health.json","costs.json","scenario.json","models.json"]
	package.capabilities = ["data.magic-definitions-v1","data.magic-health-v1","data.magic-casting-v1","data.m2-scenario-v1","data.magic-timed-v1"]
	if stage == "dot":
		var silence: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries.filter(func(e): return e.id == "starter-silence")[0].value
		silence.effects[0].settings.duration.base = 0
		package.content.append("zero.json")
		write(root.path_join("zero.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"starter-silence","value":{"target":"self","effects":silence.effects}}]}))
		var flags: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_models.json")).entries.filter(func(e): return e.id == "chameleon-true")[0].value.value
		flags.concealment.break_magic = true
		write(host.controller.mods.root.path_join("Overrides/break.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"chameleon-true","value":{"value":flags}}]}))
	var requirements := {}
	if stage == "class":
		package.content.append("class-slot.json"); package.capabilities.append("data.npc-archetypes-v1")
		var slot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/m2_encounter.json")).entries[0].value
		slot.layout = "packs/ph#privateers-hold"; slot.archetypes = ["course-class"]
		write(root.path_join("class-slot.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":[{"id":"utility-class","value":slot}]}))
		requirements = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/scenario.json"))).entries[0].value.requirements
		requirements.opponents = [{"slot":"utility-class","archetype":"course-class"}]
	if stage == "npc":
		package.content.append_array(["actor.json","purposes.json"])
		package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-spellcasting-v1"])
		var shadow := {"id":"starter-shadow-true","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"buff-self","provenance":{"fixture":"Autonomous Shadow alongside other concealment"}}}
		write(root.path_join("purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[shadow]}))
		write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":["starter-invisibility-normal","starter-chameleon-normal","starter-shadow-true"]}}}]}))
	if stage == "physical":
		package.content.append_array(["actor.json","tactics.json","melee.json","casting-policy.json","physical.json","purposes.json","motion.json","physical-slot.json"])
		package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-spellcasting-v1","data.enemy-attacks-v1","data.physical-combat-v1","data.npc-movement-v1"])
		write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"movement":"utility-physical","spells":{"mode":"explicit","tiers":[],"entries":["utility-npc-shield","utility-npc-bolt"]}}}]}))
		var slot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/slot.json"))).entries[0].value
		slot.poses = [{"sole":[12.75,0,-43.0],"forward":[0,0,1]}]
		write(root.path_join("physical-slot.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"timed-review","value":slot}]}))
		var motion: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries.filter(func(e: Dictionary): return e.id == "door-capable")[0].value
		motion.speed = 0.05; motion.enhanced_positioning = false; motion.knockback.enabled = false
		write(root.path_join("motion.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"add","entries":[{"id":"utility-physical","value":motion}]}))
		var tactics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
		tactics.order = ["ranged","melee","close","self","bow"]; tactics.ranged.minimum = 0; tactics.ranged.yaw = 180; tactics.ranged.odds = {"numerator":1,"denominator":1}
		write(root.path_join("tactics.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":tactics}]}))
		var melee: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
		melee.windup_ns = 3000000000; melee.recovery_ns = 1000000000; melee.reach = 3; melee.start_degrees = 180; melee.commit_degrees = 180; melee.gate_divisor = 1000000; melee.gate_offset = 0
		write(root.path_join("melee.json"),JSON.stringify({"domain":"combat.enemy-attacks","path":"profiles","operation":"patch","entries":[{"id":"timed-review","value":melee}]}))
		var casting: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries.filter(func(e: Dictionary): return e.id == "default")[0].value.value
		casting.timing.npc.windup_ms = 1500; casting.timing.npc.recovery_ms = 500; casting.flight.speed = 1.0
		write(root.path_join("casting-policy.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":casting}}]}))
		var physical: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e: Dictionary): return e.id == "stock")[0].value
		physical.numeric.hit_min = 100; physical.numeric.hit_max = 100; physical.numeric.minimum = 1
		write(root.path_join("physical.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"stock","value":physical}]}))
		var purposes := []
		for spec in [["utility-npc-shield","buff-self"],["utility-npc-bolt","harm"]]: purposes.append({"id":spec[0],"value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":spec[1],"provenance":{"fixture":"Actual shared NPC windup/release qualification"}}})
		write(root.path_join("purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":purposes}))
	var extra := [authored("utility-pacify-area","area-self","magic",[{"effect":"pacify-humanoid","variant":"pacify-humanoid.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]),authored("utility-hostile-area","area-self","magic",[component("utility-hit",1)]),authored("utility-second-light","self","magic",[{"effect":"light","variant":"light.default","settings":{"duration":{"base":5,"plus":0,"per_level":1}}}])]
	extra.append(authored("utility-charm-area","area-self","magic",[{"effect":"charm","variant":"charm.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]))
	extra.append(authored("utility-dot-area","area-self","fire",[timed_component("utility-dot",1,8)]))
	extra.append(authored("utility-npc-shield","self","magic",[timed_component("shield",1000,100)]))
	extra.append(authored("utility-npc-bolt","projectile","fire",[component("utility-hit",1)]))
	var dot_model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries.filter(func(e: Dictionary): return e.id == "damage-health-over-time")[0].value
	dot_model.value.timing = "gameplay-seconds"; dot_model.value.save_modifier = -10000; dot_model.value.pulse.interval_units = 2
	var dot_definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries.filter(func(e: Dictionary): return e.id == "damage-health-over-time")[0].value
	# This fixture has its own variant and no classic record. The shipped
	# damage model retains the sole mapping to its original variant.
	dot_definition.classic = []
	dot_definition.variants = ["utility-dot.default"]; dot_definition.targets = Magic.TARGETS
	extra.append({"id":"utility-dot","value":dot_definition})
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries.filter(func(e: Dictionary): return e.id == "lesser-damage-health")[0].value
	d.variants = ["utility-hit.default"]; d.targets = Magic.TARGETS; d.elements = Magic.ELEMENTS
	extra.append({"id":"utility-hit","value":d})
	if stage == "dot":
		var control: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries.filter(func(e): return e.id == "starter-silence")[0].value
		extra.append(authored("utility-real-silence","self","magic",control.effects))
	var profiles := [{"id":"utility-hit","value":{"schema":"magic-health-v1","kind":"effect","value":{"action":"damage","school":"destruction","recipients":"living-any","save_modifier":-10000},"provenance":{"fixture":"Guaranteed observable low-damage accepted hostility"}}}]
	var costs := [{"id":"utility-hit","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"destruction","components":{"magnitude":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Affordable real cost"}}}]
	var social: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_social_models.json")).entries.filter(func(e: Dictionary): return e.id == "pacify-humanoid")[0].value
	social.value.save_modifier = -10000
	var charm: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_social_models.json")).entries.filter(func(e: Dictionary): return e.id == "charm")[0].value
	charm.value.save_modifier = -10000
	write(root.path_join("health.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"add","entries":profiles}))
	package.content.append("social.json")
	write(root.path_join("social.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"pacify-humanoid","value":social},{"id":"charm","value":charm}]}))
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_models.json")).entries.filter(func(e: Dictionary): return e.id == "detect-enemy")[0].value
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_spells.json")).entries.filter(func(e: Dictionary): return e.id == "detect-enemy")[0].value
	model.value.detector.category = "custom-life"; model.value.detector.filter = "tags"; model.value.detector.tags = ["life"]; model.value.detector.range = 30; model.value.detector.presentations = ["compass","aura"]; model.value.detector.refresh_ms = 60
	if stage == "crowd": model.value.detector.scope = "interior"
	model.value.timing = "calendar-seconds"
	definition.variants = ["review-life.default"]; definition.label = "Renamed life detector"
	extra.append({"id":"review-life","value":definition})
	extra.append(authored("review-life-spell","self","magic",[{"effect":"review-life","variant":"review-life.default","settings":{"duration":{"base":60,"plus":0,"per_level":1}}}]))
	costs.append({"id":"review-life","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"thaumaturgy","components":{"duration":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Custom detector identity cost"}}})
	var models := [{"id":"review-life","value":model}]
	if stage == "crowd":
		var sight: Dictionary = model.duplicate(true)
		sight.value.detector.merge({"category":"enemy","filter":"enemy","tags":[],"range":5,"line_of_sight":true,"presentations":["aura"]},true)
		models.append({"id":"review-sight","value":sight})
		var spell: Dictionary = definition.duplicate(true)
		spell.variants = ["review-sight.default"]
		extra.append({"id":"review-sight","value":spell})
		extra.append(authored("review-sight-spell","self","magic",[{"effect":"review-sight","variant":"review-sight.default","settings":{"duration":{"base":60,"plus":0,"per_level":1}}}]))
		costs.append({"id":"review-sight","value":costs.back().value.duplicate(true)})
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":models}))
	if stage == "invalid":
		var unsafe: Dictionary = model.value.duplicate(true)
		unsafe.detector.presentations = ["wallhack-attack"]
		write(root.path_join("unsafe.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"review-life","value":{"value":unsafe}}]}))
		package.content.append("unsafe.json")
	costs.append({"id":"utility-dot","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"destruction","components":{"duration":{"offset":0,"a":0,"b":1},"magnitude":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Affordable real hostile source admission"}}})
	write(root.path_join("dot-model.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":[{"id":"utility-dot","value":dot_model}]})); package.content.append("dot-model.json")
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	if stage == "physical":
		package.content.append("shield-cost.json")
		write(root.path_join("shield-cost.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"shield","value":{"value":{"school":"alteration","components":{"duration":{"offset":0,"a":0,"b":0},"magnitude":{"offset":0,"a":0,"b":0}},"fixed":5}}}]}))
	if stage == "refusal":
		extra.append(authored("limit-drain","self","magic",[component("drain-strength",1000)]))
		extra.append(authored("incoming","self","magic",[component("utility-hit",1)]))
		var absorb: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/counter_spells.json")).entries.filter(func(e): return e.id == "starter-spell-absorption")[0].value
		absorb.effects[0].settings.chance.base = 100
		extra.append(authored("admit-self-absorption","self","magic",absorb.effects))
		var counter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/counter_models.json")).entries.filter(func(e): return e.id == "spell-absorption")[0].value.value
		counter.counter.self = true
		write(host.controller.mods.root.path_join("Overrides/self-counter.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"spell-absorption","value":{"value":counter}}]}))
		var prices := []
		for source in [["attribute_costs","drain-strength"],["counter_costs","spell-absorption"]]:
			var price: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/"+source[0]+".json")).entries.filter(func(e): return e.id == source[1])[0].value.value
			for part: Dictionary in price.components.values(): part.a = 0
			prices.append({"id":source[1],"value":{"value":price}})
		write(host.controller.mods.root.path_join("Overrides/affordable.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":prices}))
		profiles[0].value.value.save_modifier = 10000
		write(host.controller.mods.root.path_join("Overrides/resisted.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"utility-hit","value":{"value":profiles[0].value.value}}]}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":extra}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for spell: Dictionary in extra:
		if spell.value.kind == "spell": grants.append({"spell":spell.id,"source":"utility-fixture","protected":false})
	var scenario_patch := {"magic":{"grants":grants}}
	if not requirements.is_empty(): scenario_patch.requirements = requirements
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":scenario_patch}]}))
	# Loose precedence changes actual range/presentation, not merely a schema test.
	var loose: Dictionary = model.value.duplicate(true); loose.detector.range = 40
	write(host.controller.mods.root.path_join("Overrides/utility-life.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"review-life","value":{"value":loose}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "utility.fixture" and e.enabled): host.controller.mods.edit("utility.fixture","toggle")
func run(h: Control, input: Dictionary) -> Dictionary:
	if str(input.stage).begins_with("encounter-"): return await preload("res://tests/encounter_feedback_cases.gd").new().run(h,input)
	if str(input.stage).begins_with("seven-"): return await preload("res://tests/magic_seven_cases.gd").new().run(h,input)
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete utility candidate publication",stage != "invalid",host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		var failed: Dictionary = host.controller.prepared_content
		observations.publication = failed
		if stage != "invalid" or failed.get("issues",[]).is_empty(): return result()
		var issue: Dictionary = failed.issues[0]
		var registry: RefCounted = host.controller.providers.definitions
		check("unsafe detector attributed and withheld",true,issue.omittable and issue.provider.file == "unsafe.json" and issue.record == "review-life" and "detector" in issue.reason and registry.content_ticket() < 0)
		if not result().ok: return result()
		check("omit only unsafe representation",true,registry.omit(issue.token,failed.ticket,host.controller.mods).ok)
		host.controller.check_content()
		check("remaining profiles prepare",true,host.controller.prepared_content.ok)
		if not result().ok: return result()
	elif stage == "invalid": return result()
	host.controller.continue_to_menu("save" if stage == "native" else "run"); host.render(); shell.synchronize_startup()
	if stage == "invalid":
		var retained: Dictionary = host.controller.providers.definitions.query("magic.timed","profiles","review-life")
		check("valid later override still published",true,retained.ok and retained.record.value.value.detector.range == 40 and retained.record.value.value.detector.presentations == ["compass","aura"])
		return result()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(started); core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	start_scenario(); await wait_entry(); await frames(3)
	check("ordinary real PH entry",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry = {"state":core.snapshot(),"message":shell.message}; return result()
	if stage == "native":
		# Host physics is intentionally disabled here. Ordinary startup initializes
		# the current map visit on its first physics update; supply that same owner
		# preparation before asking the complete native composition to capture.
		var map_ready: Dictionary = core.automap.ensure()
		check("native fixture prepares current map visit",true,map_ready.ok)
		if not map_ready.ok: observations.map_setup = map_ready; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if stage == "physical":
		await utility_physical_checks()
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	if stage in ["dot","refusal"]:
		if stage == "dot": await utility_dot_checks()
		else: await refusal_checks()
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	if stage == "class":
		await utility_class_checks()
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	if stage == "npc":
		await utility_npc_checks()
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	if stage == "crowd":
		await query_scaling()
		core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
	await utility_checks()
	if stage == "native": await utility_native()
	core.gates.release(hold,"casting-test"); hold = 0; await return_title()
	return result()
func query_scaling() -> void:
	var scope: String = core.snapshot().session
	var u: RefCounted = core.timed_effects.utility
	var idle := Time.get_ticks_usec()
	var inactive := {}
	for i in 100: inactive = u.presentation(scope,core.player_actor)
	observations.inactive_100_usec = Time.get_ticks_usec()-idle
	check("no active detector requests no observation",true,inactive.ok and not inactive.has("binding") and inactive.subjects.is_empty())
	if not await cast_checked("starter-detect-enemy"): return
	var roster: Array = core.enemies.sensory_roster(scope)
	check("focused scaling uses full current real population",true,roster.size() > 10)
	var builds: int = host.controller.providers.magic_data.builds
	var start := Time.get_ticks_usec(); var last := {}
	for i in 100:
		last = core.timed_effects.utility.presentation(scope,core.player_actor)
		if not last.ok: break
	observations.query_scaling = {"queries":100,"residents":roster.size(),"elapsed_usec":Time.get_ticks_usec()-start,"subjects":last.get("subjects",[]).size(),"index_builds_before":builds,"index_builds_after":host.controller.providers.magic_data.builds}
	check("full composition point queries succeed",true,last.ok)
	if not last.ok or roster.size() < 11:
		observations.failure = last
		return
	check("utility query does not rebuild DATA graph",builds,host.controller.providers.magic_data.builds)
	if not last.get("subjects",[]).is_empty():
		last.subjects[0].id = "mutated-view"
		var fresh: Dictionary = core.timed_effects.utility.presentation(scope,core.player_actor)
		check("detector projections are detached",false,fresh.subjects.any(func(s: Dictionary): return s.id == "mutated-view"))
	await _nearby(scope,roster)

func _nearby(scope: String, roster: Array) -> void:
	var u: RefCounted = core.timed_effects.utility
	var av: Node3D = shell.utility_presentation
	var w: RefCounted = core.world
	var p: Vector3 = shell.placement.frame_position()
	var bodies: Dictionary = core.enemies.placement._bodies
	var positions := {}
	for actor: String in roster: positions[actor] = bodies[actor].node.global_position
	var stock: Dictionary = core.timed_effects.model("detect-enemy").value.detector
	var first: String = roster.front()
	var body: CharacterBody3D = bodies[first].node
	var results := []
	for distance: float in [13.999,14.0,14.001]:
		body.global_position = p+Vector3.RIGHT*distance
		var read: Dictionary = u.presentation(scope,core.player_actor)
		results.append(read.ok and read.subjects.any(func(s): return s.id == first))
	check("stock strict 3D metres",[true,false,false],results)
	body.global_position = p+Vector3(2,14,0)
	var high: Dictionary = u.presentation(scope,core.player_actor)
	check("stacked floor excluded",true,high.ok and high.subjects.is_empty())
	var wall := StaticBody3D.new()
	var obstacle := CollisionShape3D.new()
	obstacle.shape = BoxShape3D.new()
	obstacle.shape.size = Vector3(2,3,0.2)
	wall.add_child(obstacle)
	shell.dungeon_assembly._live.add_child(wall)
	wall.global_position = p+Vector3.FORWARD
	body.global_position = p+Vector3.FORWARD*2
	await frames(2)
	var blocked := stock.duplicate(true)
	blocked.line_of_sight = true
	var other := stock.duplicate(true)
	other.scope = "exterior"
	var paths: Dictionary = w.nearby.detect(u,scope,core.player_actor,[stock,blocked,other])
	check("ordinary detector through wall, sight and exterior scopes excluded",true,paths.ok and paths.matches[0].size() == 1 and paths.matches[1].is_empty() and paths.matches[2].is_empty())
	var eye: Vector3 = core.sensing._pose(core.player_actor,w._ticket).eye
	var combat: RefCounted = core.casting.world
	var ctx: Dictionary = combat.target_context(core.player_actor,first)
	var ray: Dictionary = combat.sweep(ctx,core.player_actor,eye,body.global_position,0.05)
	check("physical sweep stops before marked actor",true,ray.hit and ray.actor.is_empty())
	observations.obstruction = str(ray)
	if not await cast_checked("review-sight-spell"): return
	av.refresh()
	check("cast sight aura blocked, stock pointer survives",true,av.auras.is_empty() and av.markers.size() == 1)
	wall.free()
	await frames(2)
	paths = w.nearby.detect(u,scope,core.player_actor,[blocked])
	check("unobstructed sight excludes caster and target capsules",true,paths.ok and paths.matches[0].size() == 1)
	check("unobstructed sweep reaches target",first,combat.sweep(ctx,core.player_actor,eye,body.global_position,0.05).actor)
	check("mod cadence advances",true,tick(60).ok)
	av.refresh()
	check("two real sources share one category, both representations",true,av._subjects.size() == 1 and av.auras.size() == 1 and av.markers.size() == 1)
	selected_remove([effect_rows("review-sight")[0].id],"remove-sight")
	av.refresh()
	check("only the independent compass contribution survives",true,av.auras.is_empty() and av.markers.size() == 1)
	av._stamp = -1
	av.refresh()
	var witness: Dictionary = av._binding
	body.global_position = positions[first]
	av.refresh()
	check("cached sample between eligible ticks",true,av.markers.size() == 1 and is_same(witness,av._binding))
	var then: int = core.sensing._elapsed
	check("eligible clock reaches 99 ms",true,tick(99).ok)
	av.refresh()
	check("100 ms policy retains at 99",true,is_same(witness,av._binding))
	check("eligible clock reaches refresh",true,tick(1).ok)
	av.refresh()
	observations.refresh_ns = core.sensing._elapsed-then
	check("removed at 100 ms",true,av.markers.is_empty() and not is_same(witness,av._binding) and not w.nearby.current(witness))
	for i in roster.size(): bodies[roster[i]].node.global_position = p+Vector3(sin(i),0,cos(i))*4
	var dense_start := Time.get_ticks_usec()
	var dense := {}
	for i in 100: dense = u.presentation(scope,core.player_actor)
	observations.dense_100_usec = Time.get_ticks_usec()-dense_start
	check("one stock detector returns every current actor",roster.size(),dense.get("subjects",[]).size())
	if not dense.ok or dense.subjects.is_empty(): return
	dense.subjects[0].id = "modified"
	check("fresh read unaffected by caller",first,u.presentation(scope,core.player_actor).subjects[0].id)
	for id: String in roster: bodies[id].node.global_position = positions[id]
	if not await cast_checked("starter-detect-magic"): return
	if not await cast_checked("review-life-spell"): return
	var live := []
	for id: String in roster:
		if "life" in core.enemies.utility_actor(scope,id).tags: live.append(id)
	check("real life profiles available",true,not live.is_empty())
	if live.is_empty(): return
	var tagged: String = live.front()
	bodies[tagged].node.global_position = p+Vector3(35,0,0)
	var modded: Dictionary = u.presentation(scope,core.player_actor)
	check("loose range 40 admits real 35 m tag, excludes stock",true,modded.ok and modded.subjects.any(func(s): return s.id == tagged and s.category == "custom-life") and not modded.subjects.any(func(s): return s.id == tagged and s.category == "enemy"))
	check("custom cadence wins",60,modded.refresh_ms)
	check("real cast carries validated interior scope",true,modded.binding.filters.any(func(f): return f.scope == "interior" and f.filter == "tags"))
	for i in roster.size(): bodies[roster[i]].node.global_position = p+Vector3(sin(i),0,cos(i))*4
	var started_at := Time.get_ticks_usec()
	var all := {}
	for i in 100: all = u.presentation(scope,core.player_actor)
	observations.active_100_usec = Time.get_ticks_usec()-started_at
	observations.active_count = all.get("subjects",[]).size()
	var ids: Array = all.get("subjects",[]).filter(func(s): return s.category == "enemy").map(func(s): return s.id)
	check("every admitted actor once in stable order",roster,ids)
	check("independent tag category persists",live.size(),all.subjects.filter(func(s): return s.category == "custom-life").size())
	av._stamp = -1
	av.refresh()
	check("composed indicators",true,av.auras.size() == live.size() and av.markers.size() == all.subjects.size())
	if DisplayServer.get_name() != "headless":
		await frames(2)
		await shot("crowd-detectors")
	for id: String in roster: bodies[id].node.global_position = positions[id]
	var remove := []
	for effect: String in ["review-life","detect-magic","detect-enemy"]:
		for row: Dictionary in effect_rows(effect): remove.append(row.id)
	selected_remove(remove,"clear-observers")
	av.refresh()
	check("last contribution releases bindings and nodes",true,av.markers.is_empty() and av.auras.is_empty() and av._binding.is_empty())
	check("invalid scope rejected",false,w.nearby.detect(u,scope,core.player_actor,[stock.merged({"scope":"unloaded"},true)]).ok)
	check("foreign observer rejected","expired",w.nearby.detect(u,"retired",core.player_actor,[stock]).kind)
func utility_npc_checks() -> void:
	var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var mana_before: int = core.actors.vital_projection(scope,npc).current.magicka
	for i in 160:
		var step := tick(50)
		if not step.ok: observations.ai_failure = step; break
		var hidden: Dictionary = core.timed_effects.utility.concealment(npc)
		if hidden.invisibility and hidden.chameleon and hidden.shadow: break
	var hidden: Dictionary = core.timed_effects.utility.concealment(npc)
	check("real autonomous NPC applies Invisibility",true,hidden.invisibility)
	check("real autonomous NPC applies Chameleon",true,hidden.chameleon)
	check("real autonomous NPC applies True Shadow",true,hidden.shadow)
	check("NPC source uses actual paid cost",true,core.actors.vital_projection(scope,npc).current.magicka < mana_before)
	check("NPC utility intervals settle",false,observations.has("ai_failure"))
	var starts: int = ai_starts.size()
	for i in 4: check("short current NPC interval",true,tick(50).ok)
	check("AI does not immediately wastefully recast current utility",starts,ai_starts.size())
	check("NPC uses one source for each family",3,core.timed_effects._states.get(npc,{}).size())
	check("player receives no NPC-only concealment",{"invisibility":false,"chameleon":false,"shadow":false},core.timed_effects.utility.concealment(core.player_actor))
	observations.ai_starts = ai_starts.duplicate(true)
func utility_class_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	check("class categorization excludes humanoid-monster profile",false,core.timed_effects.utility.social_eligible(npc,core.health_effects.model("pacify-humanoid").value).eligible)
	await cast_checked("utility-pacify-area")
	check("wrong-category real cast leaves enemy class hostile",false,core.sensing.protects(npc,actor))
	var before: Dictionary = core.sensing._language.duplicate()
	await cast_checked("utility-charm-area")
	check("actual Charm establishes enemy-class nonhostility",true,core.sensing.protects(npc,actor))
	check_spell_peace("Charm",before)
	await cast_checked("utility-hostile-area")
	check("accepted hostile effect breaks actual Charm protection",false,core.sensing.protects(npc,actor))
func check_spell_peace(spell: String, before: Dictionary) -> void:
	var notices: RefCounted = shell.gameplay_hud.notices
	var rows: Array = [notices.current,notices.announcement]+notices.queued
	# A previous interval can have a failed or excluded first encounter.
	check(spell+" leaves encounter memory unchanged",before,core.sensing._language.duplicate())
	check(spell+" alone issues no language notice",[0,false],[core.sensing._notice_sequence,rows.any(func(row): return row.get("key")=="encounter.pacified")])

func utility_dot_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	await cast_checked("starter-invisibility-normal")
	var before: Dictionary = core.sensing._language.duplicate()
	await cast_checked("utility-pacify-area")
	check("initial DOT starts with an actual protected target",true,core.sensing.protects(npc,actor))
	check_spell_peace("Pacify",before)
	refill(); check("hostile DOT begins through paid production casting",true,begin_spell("utility-dot-area").ok)
	core.health_effects.faults.after_timed_intake = true
	check("lost initial source acknowledgement suspends exact delivery",false,tick(200).ok)
	var player_health: int = health()
	check("unfinished hostile admission blocks capture",false,core.timed_effects.capture_ready())
	core.gates.release(hold,"casting-test"); hold = 0; shell.retry_magic_timing(); hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("retry does not replay already committed initial health",player_health,health())
	check("recovered initial hostile source breaks Normal concealment",0,effect_rows("invisibility-normal").size())
	check("recovered initial hostile source breaks matching peace",false,core.sensing.protects(npc,actor))
	check("DOT recovery finishes",true,tick(100).ok)
	var dot: Dictionary = core.timed_effects._states[npc].values().filter(func(r: Dictionary): return r.effect == "utility-dot")[0].duplicate(true)
	observations.dot = [dot.power,dot.percentage,dot.expires_ms,core.calendar.query().timestamp]
	var first_count: int = outcomes.filter(func(e: Dictionary): return e.effect == "utility-dot" and e.get("tick",-1) == 0).size()
	await cast_checked("starter-invisibility-normal"); await cast_checked("utility-pacify-area")
	var before_health: int = core.actors.vital_projection(scope,npc).current.health
	check("ongoing DOT time advances",true,tick(1000).ok and tick(1000).ok)
	check("ongoing payload still damages actual target",true,core.actors.vital_projection(scope,npc).current.health < before_health)
	check("later periodic payload is not another offensive break",1,effect_rows("invisibility-normal").size())
	check("later periodic payload preserves renewed peace",true,core.sensing.protects(npc,actor))
	await cast_checked("utility-dot-area")
	var after: Dictionary = core.timed_effects._states[npc].values().filter(func(r: Dictionary): return r.effect == "utility-dot")[0]
	check("accepted recast extends same hostile source",dot.id,after.id)
	check("accepted duration extension adds harmful future lifetime",true,int(after.expires_ms) > int(dot.expires_ms))
	check("accepted hostile extension breaks renewed concealment",0,effect_rows("invisibility-normal").size())
	check("accepted hostile extension breaks renewed peace",false,core.sensing.protects(npc,actor))
	check("extension creates no extra initial payload or public health cue",first_count,outcomes.filter(func(e: Dictionary): return e.effect == "utility-dot" and e.get("tick",-1) == 0).size())
	check("hostile source consequence releases processing state",true,core.timed_effects.capture_ready() and core.health_effects.capture_ready())
	if not await cast_checked("starter-invisibility-normal") or not await cast_checked("starter-silence"): return
	check("paid zero-duration Silence is refused","zero-duration",resolutions.back().kind)
	check("MA-04 survives refused control",[false,1],[core.casting.conditions(actor).silenced,effect_rows("invisibility-normal").size()])
	for spell in ["starter-chameleon-normal","starter-chameleon-true","starter-invisibility-true","starter-lesser-healing","starter-light"]:
		if not await cast_checked(spell): return
	check("healing and buffs preserve all sources",[1,1,1,1],cover_counts())
	var utility: RefCounted = core.timed_effects.utility
	for rejected in [{"accepted":false,"action":"drain"},{"accepted":false,"action":"silence"},{"accepted":true,"absorbed":true},{"accepted":true,"modified":0},{"accepted":false,"action":"damage-over-time"},{"accepted":true,"periodic":true},{"accepted":true,"action":"heal"}]:
		check("non-hostile result "+str(rejected),false,utility.hostile_application({"action":"damage","modified":12}.merged(rejected,true)))
	if not await cast_checked("starter-invisibility-normal") or not await cast_checked("utility-real-silence"): return
	check("True Invisibility remains while the loose Chameleon break flag wins",[0,0,0,1],cover_counts())
	check("actual control breaks Normal concealment",[true,0],[core.casting.conditions(actor).silenced,effect_rows("invisibility-normal").size()])

func refusal_checks() -> void:
	var scope: String = core.snapshot().session
	var actor: String = core.player_actor
	var npc: String = core.enemies.sensory_roster(scope)[0]
	if not await cast_checked("limit-drain"): return
	check("actual first drain consumes available ordinary strength",true,outcomes.back().actual > 0 and outcomes.back().accepted)
	if not await cast_checked("starter-invisibility-normal") or not await cast_checked("limit-drain"): return
	check("positive requested drain admits zero at the ordinary limit",[1000,0,false,1],[outcomes.back().modified,outcomes.back().actual,outcomes.back().accepted,effect_rows("invisibility-normal").size()])
	if not await cast_checked("utility-pacify-area") or not await cast_checked("utility-hostile-area"): return
	check("fully resisted real area effect preserves matching peace and concealment",["resisted",true,1],[resolutions.back().kind,core.sensing.protects(npc,actor),effect_rows("invisibility-normal").size()])
	var count: int = outcomes.size()
	check("miss aim accepted",true,shell.view.place_facing(scope,{"version":1,"yaw":0.0,"pitch":75.0}))
	if not await cast_checked("utility-npc-bolt"): return
	check("real missile misses without application",true,tick(500).ok and core.casting._flights.is_empty() and outcomes.size() == count and effect_rows("invisibility-normal").size() == 1)
	if not await cast_checked("admit-self-absorption") or not await cast_checked("incoming"): return
	check("actual absorption leaves concealment intact",[true,"absorbed",1],[outcomes.back().absorbed,resolutions.back().kind,effect_rows("invisibility-normal").size()])
	check("all released work consumed",true,core.timed_effects.capture_ready() and core.health_effects.capture_ready())

func cover_counts() -> Array:
	return [effect_rows("invisibility-normal").size(),effect_rows("chameleon-normal").size(),effect_rows("chameleon-true").size(),effect_rows("invisibility-true").size()]
func record_physical(event: Dictionary) -> void: physical_events.append(event.duplicate(true))
func record_release(event: Dictionary) -> void: released_casts.append(event.duplicate(true))
func physical_swing(npc: String) -> bool:
	var scope: String = core.snapshot().session
	var target: Vector3 = core.casting.world.context().poses[npc].position
	var direction: Vector3 = (target-shell.view.camera.global_position).normalized()
	check("physical facing uses actual view authority",true,shell.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(clampf(direction.y,-1,1)))}))
	core.gates.release(hold,"casting-test"); hold = 0
	var drawn := {"ok":true}
	if not core.player_combat.drawn_intent() or core.casting.readied(core.player_actor): drawn = core.player_combat.request_ready()
	var admitted: Dictionary = core.player_combat.admit("left") if drawn.ok else drawn
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("ordinary production physical swing admits",true,admitted.ok)
	if not admitted.ok: observations.physical_admit = admitted; return false
	for i in 40:
		var step := tick(50)
		if not step.ok: observations.physical_step = step; return false
		if core.player_combat.projection().attack.is_empty(): return true
	return false
func wait_melee_windup(npc: String) -> Dictionary:
	for i in 400:
		var current: Dictionary = core.combat._states.get(npc,{}).get("attack",{})
		if not current.is_empty() and current.phase == "windup" and not current.marker and not current.cancelled: return current.duplicate(true)
		if not tick(20).ok: observations.melee_wait = shell.message; break
	return {}
func wait_spell_windup(npc: String) -> Dictionary:
	for i in 400:
		var current: Dictionary = core.casting._casts.get(npc,{})
		if current.get("phase") == "windup" and current.selection.spell == "utility-npc-bolt": return current.duplicate(true)
		if not tick(20).ok: observations.spell_wait = shell.message; break
	return {}
func utility_physical_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	core.physical.component_settled.connect(record_physical); core.casting.released.connect(record_release)
	check("current production physical owner composed",true,core.physical.available() and core.combat.real_settlement() and core.player_combat.available())
	check("initial actual NPC resource setup",true,set_pool(npc,"magicka",0).ok)
	check("first real NPC decision binds its assigned book",true,tick(1).ok)
	check("restore NPC resource before deliberate shielding",true,set_pool(npc,"magicka",int(core.actors.vital_projection(scope,npc).maximum.magicka)).ok)
	var context: Dictionary = core.casting.world.context()
	var shield_ready := npc_selection(npc,"utility-npc-shield",{"origin":context.poses[npc].eye,"direction":Vector3.FORWARD})
	check("real NPC Shield selection",true,shield_ready.ok)
	if not shield_ready.ok: observations.shield_ready = shield_ready; observations.npc_book = core.magic.browse(scope,npc); observations.gates = core.gates._holds.duplicate(true); return
	var shield_cast := attempt_cast(npc)
	check("real NPC Shield deliberately casts",true,shield_cast.ok)
	if not shield_cast.ok: observations.shield_cast = shield_cast; return
	for i in 4: check("real NPC Shield windup/recovery",true,tick(500).ok)
	check("production NPC Shield source active",true,core.timed_effects._states.get(npc,{}).values().any(func(r: Dictionary): return r.model.action == "shield" and r.shield.remaining == 1000))
	check("actual mana setup leaves melee as useful action",true,set_pool(npc,"magicka",0).ok)
	await cast_checked("starter-invisibility-normal"); await cast_checked("starter-invisibility-true")
	await cast_checked("classic-spell-042"); await cast_checked("starter-shadow-true"); await cast_checked("utility-pacify-area")
	check("both Shadow tiers before contact",true,effect_rows("shadow-normal").size()==1 and effect_rows("shadow-true").size()==1)
	check("actual pacification protects player before physical hit",true,core.sensing.protects(npc,actor))
	var hp_before: int = core.actors.vital_projection(scope,npc).current.health
	check("real physical swing finishes",true,physical_swing(npc))
	var hits: Array = physical_events.filter(func(e: Dictionary): return e.actor == actor and e.target == npc and int(e.component.D0) > 0)
	check("production COMBAT emitted positive initial D0",true,not hits.is_empty())
	if hits.is_empty(): observations.physical_events = physical_events; observations.pose = core.casting.world.context(); return
	check("actual Shield absorbs full physical health consequence",hp_before,core.actors.vital_projection(scope,npc).current.health)
	check("physical event preserves D0 despite zero health loss",0,hits.back().component.actual_loss)
	check("positive D0 breaks actual Normal concealment",0,effect_rows("invisibility-normal").size())
	check("positive D0 preserves True concealment",1,effect_rows("invisibility-true").size())
	check("Shield-zero-loss hostile hit breaks matching peace",false,core.sensing.protects(npc,actor))
	check("arbitrary replayed physical event cannot break sources",false,core.timed_effects.utility.physical_outcome(hits.back()).ok)
	check("positive D0 breaks only Normal Shadow",true,effect_rows("shadow-normal").is_empty() and effect_rows("shadow-true").size()==1)
	selected_remove((effect_rows("invisibility-true")+effect_rows("shadow-true")).map(func(r: Dictionary): return r.id),"physical-reveal-for-next-actor-choice")
	var melee := wait_melee_windup(npc)
	check("real autonomous melee reaches unpaid windup",false,melee.is_empty())
	if melee.is_empty(): observations.melee_state = core.combat._states.duplicate(true); observations.sensing = core.sensing._tracks.duplicate(true); observations.sensing_last = core.sensing._last_result.duplicate(true); observations.relevance = core.sensing.relevance.diagnostics.duplicate(true); observations.gates = core.gates._holds.duplicate(true); observations.core = core.snapshot(); observations.health = health(); observations.player = core.placement.snapshot(); observations.npc = core.enemies.placement.projection(scope,npc); return
	var player_hp: int = health(); var npc_hits: int = physical_events.filter(func(e: Dictionary): return e.actor == npc).size()
	await cast_checked("utility-pacify-area")
	check("paid pacification cancels actual protected-target melee windup",false,core.combat.presentation(scope,npc).get("active",false))
	check("cancellation retains captured remaining attack interval",true,core.combat._states.get(npc,{}).get("remaining_ns",0) > 0)
	for i in 6: check("past canceled physical marker remains usable",true,tick(1000).ok)
	check("canceled melee cannot deliver a later hit",npc_hits,physical_events.filter(func(e: Dictionary): return e.actor == npc).size())
	check("canceled windup leaves player health unchanged",player_hp,health())
	check("NPC spell refill uses actual CHAR",true,set_pool(npc,"magicka",int(core.actors.vital_projection(scope,npc).maximum.magicka)).ok)
	var shield: Dictionary = core.timed_effects._states[npc].values().filter(func(r): return r.model.action == "shield")[0]
	var prior_capacity: int = shield.shield.remaining
	if not await cast_checked("utility-hostile-area"): return
	observations.after_hostility = {"last":outcomes.back(),"resolution":resolutions.back(),"protected":core.sensing.protects(npc,actor)}
	check("real Shield debit is accepted despite zero health loss",[true,0,false,prior_capacity-1],[outcomes.back().accepted,outcomes.back().actual,outcomes.back().absorbed,core.timed_effects._states[npc][shield.id].shield.remaining])
	check("actual hostile application releases matching peace before ranged choice",false,core.sensing.protects(npc,actor))
	if core.sensing.protects(npc,actor): return
	var cast := wait_spell_windup(npc)
	check("real autonomous enemy bolt reaches unpaid windup",false,cast.is_empty())
	if cast.is_empty():
		observations.spell_state = core.enemy_spells._states.duplicate(true)
		observations.casting = core.casting._casts.duplicate(true)
		observations.autonomy = [ai_starts,core.combat._states.duplicate(true),core.sensing.movement_intent(scope,npc),core.casting.conditions(npc),core.actors.vital_projection(scope,npc).current,core.casting.world.context().poses[npc].position]
		return
	var mana_before: int = core.actors.vital_projection(scope,npc).current.magicka
	await cast_checked("utility-pacify-area")
	check("pacification cancels actual NPC spell windup",false,core.casting._casts.has(npc))
	check("unreleased canceled spell pays no magicka",mana_before,core.actors.vital_projection(scope,npc).current.magicka)
	check("canceled cast has no released payload",false,released_casts.any(func(e: Dictionary): return e.cast == cast.id))
	for i in 2: check("stale canceled spell timeline settles",true,tick(1000).ok)
	check("old spell marker cannot release later",false,released_casts.any(func(e: Dictionary): return e.cast == cast.id))
	await cast_checked("utility-hostile-area")
	cast = wait_spell_windup(npc)
	check("new authorized hostile choice starts another cast",false,cast.is_empty())
	if cast.is_empty(): return
	for i in 120:
		if core.casting._flights.has(cast.id): break
		if not tick(20).ok: observations.release_failure = shell.message; break
	check("real released NPC projectile exists",true,core.casting._flights.has(cast.id))
	if not core.casting._flights.has(cast.id): return
	var paid: Array = released_casts.filter(func(e: Dictionary): return e.cast == cast.id)
	check("released original cast paid once",true,paid.size() == 1 and int(paid[0].spent) > 0)
	await cast_checked("utility-pacify-area")
	check("later peace is established while real flight remains",true,core.sensing.protects(npc,actor) and core.casting._flights.has(cast.id))
	var after_peace_hp: int = health()
	for i in 80:
		if not core.casting._flights.has(cast.id): break
		if not tick(50).ok: observations.flight_failure = shell.message; break
	check("released projectile reaches normal real impact",false,core.casting._flights.has(cast.id))
	check("pacification does not delete prior released damage",true,health() < after_peace_hp)
	check("released payload preserves current peaceful NPC relationship",true,core.sensing.protects(npc,actor))
	check("new physical/social boundary releases processing",true,core.timed_effects.capture_ready() and core.health_effects.capture_ready())
	observations.physical_events = physical_events; observations.released_casts = released_casts
func utility_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	for spell in ["starter-light","starter-invisibility-normal","starter-invisibility-true","starter-chameleon-normal","starter-chameleon-true","starter-detect-enemy","starter-detect-magic","starter-detect-treasure"]:
		if not await cast_checked(spell): return
	check("eight real source capabilities",8,core.timed_effects._states[actor].size())
	check("actual NPC context sees invisibility",true,core.provider.encounter.perception_context({"session":scope,"observer":core.enemies.sensory_roster(scope)[0],"target":actor}).invisibility)
	var old: Dictionary = effect_rows("light")[0].duplicate(true)
	await cast_checked("starter-light")
	check("Light refresh extends one source",1,effect_rows("light").size())
	check("Light expiry extends rather than resets",true,int(effect_rows("light")[0].expires_ms) > int(old.expires_ms))
	await cast_checked("utility-second-light")
	check("different current Light sources remain independently owned",2,effect_rows("light").size())
	selected_remove([old.id],"utility-remove-one-light")
	check("removing one Light preserves survivor",1,effect_rows("light").size())
	var shown: Dictionary = core.timed_effects.utility.presentation(scope,actor)
	check("real current-location detector query",true,shown.ok)
	check("one candle projection",1,shown.get("lights",[]).size())
	check("enemy category is independent of concealment",true,shown.get("subjects",[]).any(func(s: Dictionary): return s.category == "enemy"))
	if shell.utility_presentation != null:
		shell.utility_presentation.refresh(); shell.utility_presentation.refresh()
		check("render rebuild creates one following candle",1,shell.utility_presentation.lights.size())
	await cast_checked("review-life-spell")
	shown = core.timed_effects.utility.presentation(scope,actor)
	check("custom detector ID reaches actual membership",true,shown.subjects.any(func(s: Dictionary): return s.category == "custom-life" and "aura" in s.presentations))
	check("loose range override wins package",40,core.timed_effects.model("review-life").value.detector.range)
	check("custom source has explicit eligible-gameplay cadence",60,core.timed_effects.model("review-life").value.detector.refresh_ms)
	if shell.utility_presentation != null:
		shell.utility_presentation.refresh(); await frames(2); await shot("utility-light-detectors")
		check("mod noncompass representation has actual nodes",true,not shell.utility_presentation.auras.is_empty())
		var before: Dictionary = core.timed_effects.persistence.capture_state()
		core.timed_effects.utility.faults.projection = true; shell.utility_presentation._stamp = -1; shell.utility_presentation.refresh()
		check("required query failure is visibly distinct from zero results",true,shell.utility_presentation._status.visible and shell.utility_presentation.diagnostics.has("detector"))
		check("query failure leaves actual sources unchanged",before,core.timed_effects.persistence.capture_state())
		core.timed_effects.utility.faults.erase("projection"); shell.utility_presentation.refresh()
		check("actual query recovery clears unavailable status",false,shell.utility_presentation._status.visible)
	await cast_checked("utility-pacify-area")
	var npc: String = core.enemies.sensory_roster(scope)[0]
	check("actual accepted pacification establishes per-caster peace",true,core.sensing.protects(npc,actor))
	check("pacification does not break itself",true,core.sensing.protects(npc,actor))
	check("peace makes ordinary NPC target ineligible",false,core.sensing._eligibility(npc,actor).eligible)
	check("Charm keeps enemy-class distinction",false,core.timed_effects.utility.social_eligible(npc,core.health_effects.model("charm").value).eligible)
	check("default peace has no duration",false,core.sensing._peace.get(npc,{}).get(actor,{}).has("expires_ms"))
	await cast_checked("utility-hostile-area")
	check("accepted hostile magic breaks Normal Invisibility",0,effect_rows("invisibility-normal").size())
	check("accepted hostile magic breaks Normal Chameleon",0,effect_rows("chameleon-normal").size())
	check("True Invisibility survives offense",1,effect_rows("invisibility-true").size())
	check("True Chameleon survives offense",1,effect_rows("chameleon-true").size())
	check("accepted hostile action ends only applicable peace",false,core.sensing.protects(npc,actor))
	check("all processing records released",true,core.timed_effects.capture_ready() and core.health_effects.capture_ready())
	await cast_checked("utility-pacify-area")
	if stage != "native":
		await until_expiry()
		check("expiry ends all current capabilities",{},core.timed_effects._states)
		check("lasting NPC peace does not acquire magic expiry",true,core.sensing.protects(npc,actor))
		if shell.utility_presentation != null:
			shell.utility_presentation.refresh()
			check("last sources remove candle and detector handles",0,shell.utility_presentation.lights.size()+shell.utility_presentation.auras.size()+shell.utility_presentation.markers.size())
func utility_native() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var npc: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	var expected: Dictionary = current_timed_facts()
	var peace: Dictionary = core.sensing._peace.duplicate(true)
	var av: Node3D = shell.utility_presentation
	av.refresh()
	var prior: Dictionary = av._binding
	var indicators: Array = av.markers.keys()
	var auras: Array = av.auras.keys()
	var saved: Dictionary = core.timed_effects.persistence.capture_state()
	var altered: Dictionary = saved.duplicate(true)
	var effect: String = effect_rows("review-life")[0].id
	var record: Dictionary = altered.states[core.player_actor][effect]
	record.model.detector.scope = "exterior"
	record.signature = preload("res://scripts/data/variant_resolution.gd").digest(record.model)
	check("current detector mapping validates",true,core.timed_effects.persistence.save_validate(saved).ok)
	check("changed detector scope rejects even with matching signature",false,core.timed_effects.persistence.save_validate(altered).ok)
	check("refusal leaves current detector untouched",saved,core.timed_effects.persistence.capture_state())
	if not result().ok: return
	var slot := await save_named("Utility capabilities and peace")
	check("native utility snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot()}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	var applied_count: int = outcomes.size()
	await load_slot(slot)
	check("utility native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore = {"message":shell.message,"state":core.snapshot()}; return
	check("native current source/pool/practice state preserved",expected,current_timed_facts())
	check("native lasting peace restored without transient social effect",peace,core.sensing._peace)
	check("native restoration replays no applications",applied_count,outcomes.size())
	check("old binding expired after session replacement",true,prior.session != core.snapshot().session and not core.world.nearby.current(prior))
	check("same actor IDs, only new scoped indicators",true,not indicators.is_empty() and av.markers.keys() == indicators and av.auras.keys() == auras and av._binding.session == core.snapshot().session)
	check("restored peace consumer remains authoritative",true,core.sensing.protects(npc,core.player_actor))
	var changed: Dictionary = core.sensing.native_capture().payload.duplicate(true)
	changed.peace[npc][core.player_actor].policy.break_on_hostile = false
	check("changed relationship policy rejects before mutation",false,core.sensing.native_validate(changed).ok)
	check("rejected relationship candidate leaves state intact",peace,core.sensing._peace)

extends "res://tests/magic_timed_cases.gd"
## DATA supplies short deterministic profiles; production casting, RULE17,
## conditions, TIME, attribute sources, CHAR and native SAVE remain authoritative.
const Disease = preload("res://tests/condition_disease_cases.gd")
var symptoms := []
var physical_events := []
var course_clock := CourseClock.new()
class CourseClock:
	extends RefCounted
	var request := {}
	func calendar_activity_current(value: Dictionary) -> bool: return request == value
	func calendar_release_current(value: Dictionary) -> bool: return request == value
class ConditionEntry:
	extends "res://tests/magic_health_cases.gd".HealthEntry
	var initialization := {}
	var course_clock: RefCounted
	func _install_laboratory() -> void:
		super._install_laboratory()
		_inventory_services.append({"role":"condition-course-clock","owner":"CORE","lifetime":"session","ready":true,"required":true,"provider":course_clock,"calendar_activity":"condition-course"})
	func initialize(ticket: Dictionary, prepared: Dictionary) -> Dictionary:
		var outcome: Dictionary = super.initialize(ticket,prepared)
		initialization = {"ok":outcome.get("ok",false),"reason":outcome.get("reason",""),"timings":timings.duplicate(true)}
		return outcome
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-conditions-v1"; return r
func condition_component(effect: String) -> Dictionary: return {"effect":effect,"variant":effect+".default","settings":{}}
func install_conditions() -> void:
	var requested := stage
	stage = "conditions-"+stage
	super.install_timed()
	stage = requested
	var root: String = host.controller.mods.root.path_join("Mods/Conditions")
	var package := manifest("conditions.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["profiles.json","models.json","spells.json","costs.json","scenario.json"]
	package.capabilities = ["data.magic-conditions-v1","data.magic-definitions-v1","data.magic-casting-v1","data.m2-scenario-v1"]
	if stage == "actors":
		package.content.append_array(["actor-assignment.json","actor-purposes.json"]); package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-spellcasting-v1"])
		var entries := ["course-npc-poison-bolt","course-cure-poison","course-cure-disease"]
		write(root.path_join("actor-assignment.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":entries}}}]}))
		var purposes := []
		for id: String in entries: purposes.append({"id":id,"value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"buff-self" if id.begins_with("course-cure-") else "harm","provenance":{"fixture":"Actual published NPC condition assignment"}}})
		write(root.path_join("actor-purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":purposes}))
	if stage == "benign":
		package.content.append("benign-social.json"); package.capabilities.append("data.magic-health-v1")
		var social: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_social_models.json")).entries.filter(func(e): return e.id == "pacify-humanoid")[0].value
		social.value.save_modifier = -10000
		write(root.path_join("benign-social.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"pacify-humanoid","value":social}]}))
	if stage in ["contact","contact-native","contact-fatigue","contact-fatigue-capacity","contact-drain","contact-touch","contact-ward","contact-ward-poison"]:
		package.content.append_array(["rat-slot.json","rat.json","rat-motion.json","rat-attack.json","rat-physical.json","reflex.json","pacification.json"])
		package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-movement-v1","data.enemy-attacks-v1","data.physical-combat-v1","data.creation-identity-v1","data.magic-health-v1"])
		var identity: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/char/identity.json")).entries[0].value
		identity.reflexes.average.component_percent = 100
		write(root.path_join("reflex.json"),JSON.stringify({"domain":"char.identity","path":"policy","operation":"patch","entries":[{"id":"stock","value":identity}]}))
		var pacification: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_social_models.json")).entries.filter(func(e): return e.id == "pacify-animal")[0].value
		pacification.value.save_modifier = -10000
		write(root.path_join("pacification.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"pacify-animal","value":pacification}]}))
		var slot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/slot.json"))).entries[0].value
		slot.archetypes = ["dungeon-rat"]; slot.poses = [{"sole":[12.75,0,-43.0],"forward":[0,0,1]}]
		write(root.path_join("rat-slot.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"timed-review","value":slot}]}))
		var rat_patch := {"attack":"course-contact","movement":"course-contact"}
		if stage == "contact-touch": rat_patch.level = {"mode":"authored","minimum":20,"maximum":20}
		write(root.path_join("rat.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-rat","value":rat_patch}]}))
		var motion: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value
		motion.speed = 0.05; motion.knockback.enabled = false; motion.enhanced_positioning = false
		write(root.path_join("rat-motion.json"),JSON.stringify({"domain":"npc.movement","path":"profiles","operation":"add","entries":[{"id":"course-contact","value":motion}]}))
		var attack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
		attack.windup_ns = 1000000000 if stage in ["contact-ward","contact-ward-poison"] else 50000000; attack.recovery_ns = 3000000000; attack.reach = 3; attack.start_degrees = 180; attack.commit_degrees = 180; attack.gate_divisor = 1000000; attack.gate_offset = 0
		write(root.path_join("rat-attack.json"),JSON.stringify({"domain":"combat.enemy-attacks","path":"profiles","operation":"add","entries":[{"id":"course-contact","value":attack}]}))
		var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e): return e.id == "stock")[0].value
		policy.numeric.hit_min = 100; policy.numeric.hit_max = 100; policy.numeric.minimum = 1
		var phase: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e): return e.id == "disease-rat-hit")[0].value
		phase.frequency.chance = 100
		var rat_model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e): return e.id == "dungeon-rat")[0].value
		if stage == "contact-drain": rat_model.strike = "fatigue-leech-hit"
		if stage == "contact-touch": rat_model.strike = "spider-touch-hit"
		rat_model.components[0].range = [1,1]; rat_model.components[1].active = stage not in ["contact-fatigue","contact-fatigue-capacity","contact-drain","contact-touch"]; rat_model.components[1].range = [1,1]
		write(root.path_join("rat-physical.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"disease-rat-hit","value":phase},{"id":"stock","value":policy},{"id":"dungeon-rat","value":rat_model}]}))
	var profiles := []; var models := []; var spells := []; var costs := []
	var life: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_profiles.json")).entries[0].value
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_spells.json")).entries[0].value
	var model_template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_models.json")).entries[0].value
	var payloads := [{"kind":"attribute","target":"strength","action":"penalty","unit":"points","roll":[2,2],"scale":1,"healable":true},{"kind":"attribute","target":"luck","action":"bonus","unit":"points","roll":[3,3],"scale":1,"healable":false},{"kind":"pool","target":"health","action":"damage","unit":"points","roll":[1,1],"scale":1,"healable":true}]
	for spec in [["course-waiting","poison",1,2],["course-immediate","poison",0,1],["course-disease","disease",0,2],["course-until","disease",0,-1],["course-resisted","poison",0,1],["course-random","poison",0,2],["course-frozen","poison",2,1],["course-scale","disease",0,-1],["course-lethal","disease",0,2],["course-benign","poison",0,2],["course-contact-fatigue","poison",0,1],["course-contact-capacity","poison",0,1]]:
		var id: String = spec[0]; var profile: Dictionary = life.duplicate(true)
		profile.value.family = spec[1]; profile.value.label = id; profile.value.minimum_level = 1
		profile.value.clock = "calendar" if spec[1] == "disease" or id == "course-frozen" else "gameplay"; profile.value.simulated = "freeze" if id == "course-frozen" else "advance"; profile.value.unit_ms = 86400000 if spec[1] == "disease" else 1000
		profile.value.alignment = "next-boundary" if spec[1] == "disease" else "relative"; profile.value.onset = [spec[2],spec[2]]; profile.value.cadence = 1
		profile.value.ticks = [maxi(1,spec[3]),maxi(1,spec[3])]; profile.value.until_cured = spec[3] < 0
		profile.value.reexposure = "independent" if id == "course-scale" else "redundant"
		if stage=="calendar" and id in ["course-immediate","course-waiting"]:
			profile.value.reexposure = "refresh" if id=="course-immediate" else "accumulate"
			profile.value.ticks = [2,2]
			profile.value.unit_ms = 10000
		profile.value.completion = "clear" if spec[1] == "disease" else "residual"; profile.value.payloads = payloads.duplicate(true); profile.value.tick_roll = [1,1]
		if id == "course-lethal": profile.value.payloads = [{"kind":"pool","target":"health","action":"damage","unit":"points","roll":[2,2],"scale":1,"healable":true},{"kind":"attribute","target":"intelligence","action":"penalty","unit":"points","roll":[10,10],"scale":1,"healable":true}]
		if id == "course-contact-capacity": profile.value.payloads = [{"kind":"attribute","target":"strength","action":"bonus","unit":"points","roll":[200,200],"scale":1,"healable":false},{"kind":"attribute","target":"strength","action":"penalty","unit":"points","roll":[200,200],"scale":1,"healable":true},{"kind":"attribute","target":"endurance","action":"penalty","unit":"points","roll":[200,200],"scale":1,"healable":true}]
		if id == "course-contact-fatigue": profile.value.payloads = [{"kind":"pool","target":"fatigue","action":"damage","unit":"internal-sixty-fourths","roll":[2,2],"scale":1,"healable":true}]
		if id == "course-benign": profile.value.payloads = [{"kind":"attribute","target":"luck","action":"bonus","unit":"points","roll":[3,3],"scale":1,"healable":false}]
		if id == "course-scale": profile.value.onset = [1,2]
		if id == "course-random": profile.value.onset = [1,2]; profile.value.ticks = [2,3]; profile.value.payloads[2].roll = [1,3]
		if stage == "mod-review" and id == "course-disease": profile.value.actors = ["npc"]
		if stage == "mod-review" and id == "course-benign":
			profile.value.knowledge.initial = "symptomatic"; profile.value.knowledge.identify_on_tick = true; profile.value.label = "Named silver tonic"
		if stage == "mod-review" and id == "course-waiting":
			profile.value.clock = "calendar"; profile.value.onset = [20,20]; profile.value.cadence = 20
			var loose: Dictionary = profile.value.duplicate(true)
			loose.label = "The hidden silver illness"
			loose.knowledge.symptoms = "Silver antidote requested by the authored symptom policy."
			write(host.controller.mods.root.path_join("Overrides/condition-review.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"patch","entries":[{"id":id,"value":{"value":loose}}]}))
		if stage == "invalid" and id == "course-waiting": profile.value.payloads[2].unit = "unknown-unit"
		profiles.append({"id":id,"value":profile})
		var effect := "inflict-"+id; var model: Dictionary = model_template.duplicate(true)
		model.value.action = spec[1]; model.value.save_type = spec[1]; model.value.candidates = [{"profile":id,"weight":1}]; model.value.save_modifier = 10000 if id == "course-resisted" else -10000
		if id == "course-benign" or (stage == "actors" and id in ["course-waiting","course-disease"]): model.value.recipients = "living-others"
		if stage == "mod-review" and id == "course-benign": model.value.recipients = "living-any"
		models.append({"id":effect,"value":model})
		var def: Dictionary = definition.duplicate(true); def.provider = "magic.condition-"+spec[1]; def.variants = [effect+".default"]
		spells.append({"id":effect,"value":def}); spells.append(authored(id+"-spell","self","poison",[condition_component(effect)]))
		costs.append({"id":effect,"value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"destruction","components":{},"fixed":1},"provenance":{"fixture":"Real affordable paid exposure"}}})
	if stage == "mod-review":
		var mixed: Dictionary = models.filter(func(r): return r.id == "inflict-course-waiting")[0].duplicate(true)
		mixed.id = "review-mixed-exposure"; mixed.value.value.candidates.append({"profile":"course-disease","weight":9})
		models.append(mixed)
		var mixed_definition: Dictionary = definition.duplicate(true); mixed_definition.variants = ["review-mixed-exposure.default"]
		spells.append({"id":"review-mixed-exposure","value":mixed_definition})
		var mixed_cost: Dictionary = costs[0].duplicate(true); mixed_cost.id = "review-mixed-exposure"; costs.append(mixed_cost)
		# Match the new model's ordinary family while varying actor eligibility.
		profiles.filter(func(r): return r.id == "course-disease")[0].value.value.family = "poison"
		models.filter(func(r): return r.id == "inflict-course-disease")[0].value.value.action = "poison"
		spells.filter(func(r): return r.id == "inflict-course-disease")[0].value.provider = "magic.condition-poison"
		var cure: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_models.json")).entries.filter(func(r): return r.id == "cure-poison")[0].value
		cure.value.cure_profiles = ["course-waiting"]
		models.append({"id":"review-selective-cure","value":cure})
		var cure_definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_spells.json")).entries.filter(func(r): return r.id == "cure-poison")[0].value
		cure_definition.variants = ["review-selective-cure.default"]
		spells.append({"id":"review-selective-cure","value":cure_definition})
		spells.append(authored("review-selective-cure-spell","self","magic",[{"effect":"review-selective-cure","variant":"review-selective-cure.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]))
		costs.append({"id":"review-selective-cure","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":cure.value.school,"components":{"chance":{"offset":0,"a":0,"b":1}},"fixed":1},"provenance":{"fixture":"Selective custom remedy"}}})
	if stage in ["replacement","completion"]:
		for id: String in ["review-mask","review-burden"]:
			var profile: Dictionary = life.duplicate(true)
			profile.value.minimum_level = 1; profile.value.clock = "calendar"; profile.value.unit_ms = 1000; profile.value.alignment = "relative"
			profile.value.onset = [1,2] if id == "review-mask" else [0,0]; profile.value.cadence = 1000; profile.value.ticks = [1,1]; profile.value.until_cured = true
			if stage == "completion" and id == "review-mask": profile.value.ticks = [2,2]; profile.value.until_cured = false
			profile.value.tick_roll = [1,1]; profile.value.reexposure = "replace"
			profile.value.payloads = [{"kind":"attribute","target":"strength","action":"bonus","unit":"points","roll":[200,200],"scale":1,"healable":false}] if id == "review-mask" else [{"kind":"attribute","target":"strength","action":"penalty","unit":"points","roll":[200,200],"scale":1,"healable":true},{"kind":"attribute","target":"endurance","action":"penalty","unit":"points","roll":[200,200],"scale":1,"healable":true}]
			profiles.append({"id":id,"value":profile})
			var model: Dictionary = model_template.duplicate(true); model.value.candidates = [{"profile":id,"weight":1}]; model.value.save_modifier = -10000
			models.append({"id":"inflict-"+id,"value":model})
			var def: Dictionary = definition.duplicate(true); def.variants = ["inflict-"+id+".default"]
			spells.append({"id":"inflict-"+id,"value":def}); spells.append(authored(id+"-spell","self","poison",[condition_component("inflict-"+id)]))
			var cost: Dictionary = costs[0].duplicate(true); cost.id = "inflict-"+id; costs.append(cost)
		package.content.append("replacement-exhaustion.json"); package.capabilities.append("data.resource-consequences-v1")
		var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/resource_consequences.json")).entries[0].value
		policy.threat = {"near_metres":1000,"aware_metres":1000,"pursuit":true}
		write(root.path_join("replacement-exhaustion.json"),JSON.stringify({"domain":"actor.resource-consequences","path":"profiles","operation":"replace","entries":[{"id":"default","value":policy}]}))
	for family in ["poison","disease"]:
		var effect: String = "cure-"+family
		spells.append(authored("course-cure-"+family,"self","magic",[{"effect":effect,"variant":effect+".default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]))
	spells.append(authored("course-repair-strength","self","magic",[component("heal-strength",2)]))
	spells.append(authored("course-repair-all-strength","self","magic",[component("heal-strength",100)]))
	spells.append(authored("course-poison-ward","self","magic",[{"effect":"resist-poison","variant":"resist-poison.default","settings":{"duration":{"base":60,"plus":0,"per_level":1},"chance":{"base":100,"plus":0,"per_level":1}}}]))
	spells.append(authored("course-visual-poison","self","magic",[condition_component("inflict-course-immediate")]))
	spells.append(authored("course-visual-disease","self","magic",[condition_component("inflict-course-disease")]))
	spells.append(authored("course-npc-poison-bolt","projectile","poison",[condition_component("inflict-course-waiting")]))
	spells.append(authored("course-baseline-disease-area","area-self","poison",[condition_component("inflict-disease-witches-pox")]))
	spells.append(authored("course-disease-area","area-self","poison",[condition_component("inflict-course-disease")]))
	spells.append(authored("course-benign-area","area-self","magic",[condition_component("inflict-course-benign")]))
	spells.append(authored("course-harm-area","area-self","magic",[condition_component("inflict-course-waiting")]))
	spells.append(authored("course-pacify-humanoid","area-self","magic",[{"effect":"pacify-humanoid","variant":"pacify-humanoid.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]))
	spells.append(authored("course-baseline-disease-self","self","poison",[condition_component("inflict-disease-witches-pox")]))
	spells.append(authored("course-pacify-animal","area-self","magic",[{"effect":"pacify-animal","variant":"pacify-animal.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]))
	if stage in ["contact-fatigue","contact-fatigue-capacity","contact-drain"]:
		package.content.append("contact-fatigue-policy.json"); package.capabilities.append("data.resource-consequences-v1")
		var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/actors/resource_consequences.json")).entries[0].value
		policy.threat = {"near_metres":0,"aware_metres":0,"pursuit":false}
		write(root.path_join("contact-fatigue-policy.json"),JSON.stringify({"domain":"actor.resource-consequences","path":"profiles","operation":"replace","entries":[{"id":"default","value":policy}]}))
	if stage in ["contact-fatigue","contact-fatigue-capacity"]:
		package.content.append("fatigue-contact.json")
		var contact: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_contacts.json")).entries[0].value
		contact.value.model = "inflict-course-contact-capacity" if stage == "contact-fatigue-capacity" else "inflict-course-contact-fatigue"
		write(root.path_join("fatigue-contact.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"patch","entries":[{"id":"disease-rat-hit","value":contact}]}))
	if stage in ["contact-ward","contact-ward-poison"]:
		package.content.append_array(["ward-contact.json","ward-price.json"])
		write(root.path_join("ward-price.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"resist-poison","value":{"value":{"school":"alteration","components":{"duration":{"offset":0,"a":0,"b":1},"chance":{"offset":0,"a":0,"b":1}},"fixed":1}}}]}))
		var contact: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_contacts.json")).entries[0].value
		contact.value.model = "inflict-course-disease" if stage == "contact-ward" else "inflict-course-immediate"
		write(root.path_join("ward-contact.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"patch","entries":[{"id":"disease-rat-hit","value":contact}]}))
	if stage == "contact-native":
		package.content.append("contact-model.json")
		var contact_model: Dictionary = model_template.duplicate(true)
		contact_model.value.action = "disease"; contact_model.value.save_type = "disease"; contact_model.value.candidates = [{"profile":"course-disease","weight":1}]; contact_model.value.save_modifier = -10000
		write(root.path_join("contact-model.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"patch","entries":[{"id":"exposure-disease-rat-hit","value":contact_model}]}))
	if stage.begins_with("disease"): Disease.install(self,root,package,models)
	if stage == "mod-review": profiles.reverse(); models.reverse(); spells.reverse(); costs.reverse()
	write(root.path_join("profiles.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"add","entries":profiles}))
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"add","entries":models}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":spells}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/scenario.json"))).entries[0].value.magic.grants
	for spell: Dictionary in spells:
		if spell.value.kind == "spell": grants.append({"spell":spell.id,"source":"conditions-fixture","protected":false})
	var scenario := {"magic":{"grants":grants}}
	if stage in ["contact","contact-native","contact-fatigue","contact-fatigue-capacity","contact-drain","contact-touch","contact-ward","contact-ward-poison"]:
		var requirements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/scenario.json"))).entries[0].value.requirements
		requirements.opponents = [{"slot":"timed-review","archetype":"dungeon-rat"}]; scenario.requirements = requirements
	if stage.begins_with("wings-"):
		package.content.append("seducer-slot.json")
		package.capabilities.append("data.npc-archetypes-v1")
		var slot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/slot.json"))).entries[0].value
		slot.archetypes = ["dungeon-daedra-seducer"]; slot.poses = [{"sole":[12.75,0,-43.0],"forward":[0,0,1]}]
		write(root.path_join("seducer-slot.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"timed-review","value":slot}]}))
		var requirements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/scenario.json"))).entries[0].value.requirements
		requirements.opponents = [{"slot":"timed-review","archetype":"dungeon-daedra-seducer"}]; scenario.requirements = requirements
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":scenario}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "conditions.fixture" and e.enabled): host.controller.mods.edit("conditions.fixture","toggle")
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_conditions(); host.controller.select_folder(input.classic_source)
	check("full composition publishes typed condition definitions",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		observations.publication = host.controller.prepared_content; invalid_condition_fields(input.classic_source); return result()
	if not host.controller.prepared_content.ok: observations.publication = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","contact-native","actors","mod-review","wings-writer","wings-reader","wings-remains","disease-writer","disease-reader"] else "run"); host.render(); shell.synchronize_startup()
	var provider := ConditionEntry.new(shell); provider.course_clock = course_clock; core.provider = provider; core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved); core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	core.conditions.symptom.connect(symptom)
	if stage in ["disease-reader","wings-reader","wings-remains"]:
		if stage.begins_with("wings-"): await wing_restore()
		else: await Disease.read_save(self)
		if hold: core.gates.release(hold,"casting-test"); hold = 0
		if core.snapshot().ready: await return_title()
		return result()
	start_scenario(); await wait_entry(); await frames(3)
	check("ordinary PH session enters",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry = {"state":core.snapshot(),"message":shell.message,"initialization":provider.initialization}; return result()
	if stage in ["native","contact-native","actors","mod-review","wings-writer","wings-reader","wings-remains","disease-writer"]:
		# This clock-controlled course disables physics processing, including
		# the normal completion of the map owner's required visit index.
		var map_ready: Dictionary = core.automap.ensure()
		check("current automap visit prepared for native capture",true,map_ready.ok)
		if not map_ready.ok: observations.map_failure = map_ready; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if stage == "native": await native_conditions()
	elif stage == "mod-review": await mod_review_conditions()
	elif stage in ["replacement","completion"]: await replacement_conditions()
	elif stage == "calendar": await calendar_conditions()
	elif stage == "disease": await Disease.run(self)
	elif stage == "disease-writer": await Disease.write_save(self)
	elif stage == "scaling": await scaling_conditions()
	elif stage == "actors": await actor_conditions()
	elif stage == "benign": await benign_conditions()
	elif stage == "wings-writer": await wing_course()
	elif stage == "contact-touch": await contact_touch()
	elif stage in ["contact-fatigue","contact-fatigue-capacity","contact-drain"]: await contact_fatigue_conditions()
	elif stage in ["contact-ward","contact-ward-poison"]: await contact_ward_conditions()
	elif stage in ["contact","contact-native"]: await contact_conditions()
	else: await basic_conditions()
	core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
func rows() -> Dictionary: return core.conditions._states.get(core.player_actor,{}).duplicate(true)
func condition_row(profile: String) -> Dictionary:
	for record: Dictionary in rows().values():
		if record.profile == profile: return record
	return {}
func attribute(name: String) -> int: return int(core.actors.attribute_projection(core.snapshot().session,core.player_actor,name).raw)
func symptom(event: Dictionary) -> void: symptoms.append(event.duplicate(true))
func tick(ms: int) -> Dictionary:
	var left := ms; var value := {}
	while left > 0:
		value = super.tick(mini(left,1000)); left -= mini(left,1000)
		if not value.ok: observations["failed-step-"+str(observations.size())] = value; return value
	return value
func record_contact(event: Dictionary) -> void: physical_events.append(event.duplicate(true))
func contact_conditions() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	var npc: String = core.enemies.sensory_roster(scope)[0]
	core.physical.component_settled.connect(record_contact)
	check("real delivered rat construction", "dungeon-rat",core.enemies.scheduling_actor(scope,npc).archetype)
	check("unassigned direct phase is rejected",false,core.conditions.physical_phase({}).ok)
	if stage == "contact-native": core.physical.faults.after_strike_commit = true
	for i in 250:
		var stepped := tick(50)
		if not stepped.ok:
			if stage == "contact-native" and not core.conditions.contacts.pending.is_empty():
				var committed := rows(); var rng: Dictionary = core.randomness.snapshot()
				check("real COMBAT admitted condition before lost acknowledgement",1,committed.size())
				core.gates.release(hold,"casting-test"); hold = 0
				var recovered: Dictionary = shell.retry_enemy_attacks()
				hold = core.gates.acquire("casting-test",scope,["simulation"])
				check("actual COMBAT retry settles",true,recovered.ok)
				if not recovered.ok: observations.contact_recovery = recovered
				check("physical retry preserves admitted condition",committed,rows())
				check("second genuine component adds exactly one exposure save",int(rng.sources["magic-conditions"].logical_count)+1,core.randomness.snapshot().sources["magic-conditions"].logical_count)
			else: observations.contact_failure = stepped
			break
		if not physical_events.is_empty(): break
	var hits: Array = physical_events.filter(func(e): return e.actor == npc and e.target == actor and int(e.component.D0) > 0)
	check("production COMBAT delivers positive creature hit",true,not hits.is_empty())
	if hits.is_empty(): observations.contact = {"events":physical_events,"combat":core.combat._states.duplicate(true),"contacts":core.conditions.contacts.work.duplicate(true)}; return
	check("physical phase receipts released after all components",true,core.conditions.contacts.work.is_empty() and core.conditions.contacts.pending.is_empty())
	observations.physical_events = physical_events.duplicate(true)
	check("both active creature components settle",2,hits.size())
	if stage == "contact":
		check("level-one real contact admits no ordinary disease",0,rows().size())
		check("ineligible real contact consumes no disease RNG",0,core.randomness.snapshot().sources["magic-conditions"].logical_count)
		return
	check("custom eligible real contact creates one illness",1,rows().size())
	var illness: Dictionary = rows().values()[0]
	check("physical source remains explicitly typed","physical",illness.source.kind)
	check("original creature source remains recorded",npc,illness.source.caster)
	check("contact infection waits for shared next day","waiting",illness.state)
	if not await cast_checked("course-pacify-animal"): return
	check("actual peace prevents another creature attack",true,core.sensing.protects(npc,actor))
	for i in 4: check("paid physical recovery settles before native capture",true,tick(1000).ok)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var expected: Dictionary = core.conditions.persistence.capture_state()
	var slot := await save_named("Creature infection")
	check("actual contact condition native capture commits",true,not slot.is_empty())
	if slot.is_empty(): observations.contact_save = {"message":shell.message,"state":core.snapshot()}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("contact phase-qualified native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.contact_restore = {"message":shell.message,"state":core.snapshot()}; return
	check("contact source and illness restore without exposure replay",expected,core.conditions.persistence.capture_state())
	var wounded := health()
	if not review_cast_restored("course-cure-disease"): return
	check("ordinary cure clears restored contact illness",true,rows().is_empty() and core.conditions.capture_ready())
	check("cure does not undo creature hit",wounded,health())
func elapsed(ms: int) -> Dictionary:
	core.gates.release(hold,"casting-test"); hold = 0
	course_clock.request = {"session":core.snapshot().session,"owner":"condition-course","operation":"course-"+str(core.calendar.query().timestamp),"reason":"condition-course","duration_ms":ms}
	var outcome: Dictionary = core.calendar.activity(course_clock,course_clock.request)
	for i in 100:
		if not outcome.ok or not core.calendar.pending(): break
		outcome = core.calendar.continue_pending(course_clock,core.calendar.scheduler.ticket())
	if outcome.ok and core.calendar.pending(): outcome = {"ok":false,"kind":"unsettled"}
	if outcome.ok and not core.calendar.pending():
		var released: Dictionary = core.calendar.release_activity(course_clock,course_clock.request)
		if not released.ok: outcome = released
	if not outcome.ok:
		observations["failed-elapsed-"+str(observations.size())] = outcome
		observations.uncertain = [core.calendar.scheduler.operation.get("uncertain",{}).duplicate(true),core.timed_effects.calendar_facade._route.duplicate(true),core.conditions._due.duplicate(true)]
	course_clock.request.clear(); hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return outcome
func basic_conditions() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	var base_strength := attribute("strength"); var base_luck := attribute("luck"); var base_health := health()
	check("level-one player is poison susceptible",true,core.conditions.eligible({"session":scope},{"effect":"inflict-poison-nux-vomica"},actor).eligible)
	check("ordinary baseline disease excludes level-one player",false,core.conditions.eligible({"session":scope},{"effect":"inflict-disease-witches-pox"},actor).eligible)
	var npc: String = core.enemies.sensory_roster(scope)[0]
	check("ordinary baseline disease excludes NPC",false,core.conditions.eligible({"session":scope},{"effect":"inflict-disease-witches-pox"},npc).eligible)
	if not await cast_checked("course-resisted-spell"): return
	check("zero retained exposure admits no illness",0,rows().size())
	if not await cast_checked("course-waiting-spell"): return
	var waiting := condition_row("course-waiting")
	check("positive onset enters waiting", "waiting",waiting.get("state"))
	check("waiting applies no initial damage",base_health,health())
	check("waiting hides illness HUD",0,core.conditions.disclosed_effects(scope,actor).groups.size())
	var status_before: Dictionary = core.randomness.snapshot()
	var unchanged := rows()
	check("stock Status opens during hidden incubation",true,shell.open_status().ok)
	check("stock Status reveals nothing during incubation","You are healthy.",shell.status_view.model.get("health"))
	shell.status_view.proceed(); await frames(2); await shot("condition-incubating-status"); shell.status_view.close()
	check("Status preserves hidden condition and timing",unchanged,rows())
	check("Status inspection consumes no condition RNG",status_before,core.randomness.snapshot())
	var random_before: Dictionary = core.randomness.snapshot()
	if not await cast_checked("course-waiting-spell"): return
	check("same-type waiting exposure is redundant",unchanged,rows())
	check("waiting interval before due succeeds",true,tick(300).ok)
	check("no early poison payload",base_health,health())
	check("first delayed poison deadline settles",true,tick(500).ok)
	check("first application debits health once",base_health-1,health())
	check("first application owns attribute penalty",base_strength-2,attribute("strength"))
	check("first application owns positive bonus",base_luck+3,attribute("luck"))
	check("active count includes first payload",1,condition_row("course-waiting").get("remaining"))
	check("symptom projection reveals no profile name",false,str(core.conditions.disclosed_effects(scope,actor)).contains("course-waiting"))
	check("stock Status opens after actual symptom",true,shell.open_status().ok)
	check("stock Status reports actual known symptoms",true,shell.status_view.model.get("health","").contains("Poison symptoms"))
	shell.status_view.proceed(); await frames(2); await shot("condition-symptomatic-status"); shell.status_view.close()
	check("second and final tick settles",true,tick(1000).ok)
	check("final count yields residual", "residual",condition_row("course-waiting").get("state"))
	check("completion removes positive bonus",base_luck,attribute("luck"))
	check("completion retains repairable penalty",base_strength-4,attribute("strength"))
	var residual := rows(); if not await cast_checked("course-waiting-spell"): return
	check("same-type residual remains redundant",residual,rows())
	check("residual has no future payloads",true,tick(3000).ok)
	check("no extra final poison tick",base_health-2,health())
	if not await cast_checked("course-repair-strength"): return
	check("attribute repair repairs actual poison symptom",base_strength-2,attribute("strength"))
	check("partial symptom repair does not cure residual poison","residual",condition_row("course-waiting").get("state"))
	if not await cast_checked("course-cure-poison"): return
	check("cure removes residual illness",0,rows().size())
	check("cure removes only own penalties",base_strength,attribute("strength"))
	check("cure never refills lost health",base_health-2,health())
	if not await cast_checked("course-waiting-spell"): return
	if not await cast_checked("course-cure-poison"): return
	check("cure includes waiting poison",0,rows().size())
	refill(); check("zero-onset recovery cast starts",true,begin_spell("course-immediate-spell").ok)
	core.conditions.faults.after_intake = true
	check("committed condition payload awaits recovery",false,tick(200).ok)
	var committed_health := health(); var committed_strength := attribute("strength"); var committed_rng: Dictionary = core.randomness.snapshot()
	check("unfinished condition prevents native capture",false,core.conditions.capture_ready())
	check("exact actual cast resumes condition",true,core.casting.retry_timing().ok)
	check("retry never reapplies committed pool loss",committed_health,health())
	check("retry never reapplies source penalties",committed_strength,attribute("strength"))
	check("retry never rerolls payload",committed_rng,core.randomness.snapshot())
	check("condition recovery cast finishes",true,tick(100).ok)
	check("zero onset payload occurs on admission",base_health-3,health())
	check("single immediate tick ends as residue","residual",condition_row("course-immediate").get("state"))
	var disclosed: String = core.status_info.query("en").health
	check("residual poison is disclosed",true,disclosed.contains("Poison symptoms"))
	if not await cast_checked("course-disease-spell"): return
	check("coexisting disease is still hidden","hidden",condition_row("course-disease").get("knowledge"))
	check("only disclosed poison remains visible with hidden disease",disclosed,core.status_info.query("en").health)
	if not await cast_checked("course-cure-disease"): return
	if not await cast_checked("course-repair-all-strength"): return
	check("fully repaired poison residue has no remaining purpose",0,rows().size())
	if not await cast_checked("course-cure-poison"): return
	check("all finished work released",true,core.conditions.capture_ready())
	check("no completed illness receipts remain",true,core.conditions._application.is_empty() and core.conditions._event.is_empty() and core.conditions._due.is_empty())
	observations.symptoms = symptoms.duplicate(true); observations.random_before = random_before
func calendar_conditions() -> void:
	var actor: String = core.player_actor; var base_strength := attribute("strength"); var base_health := health()
	if not await cast_checked("course-disease-spell"): return
	var first := condition_row("course-disease"); var next_day: int = (int(core.calendar.query().timestamp)/86400000+1)*86400000
	check("disease first phase is next shared day",next_day,int(first.next_ms))
	check("disease no immediate payload",base_health,health())
	var delta: int = int(first.next_ms)-int(core.calendar.query().timestamp)
	check("advance to one ms before day",true,elapsed(delta-1).ok)
	check("day boundary has no early payload",base_health,health())
	check("first day boundary settles",true,elapsed(1).ok)
	check("first day has one loss",base_health-1,health())
	if not await cast_checked("course-repair-all-strength"): return
	check("symptom repair leaves disease cause active",1,rows().size())
	check("symptom repair heals current source penalty",base_strength,attribute("strength"))
	check("disease still active after repairing eligibility",1,condition_row("course-disease").remaining)
	check("second day and finite recovery settle",true,elapsed(86400000).ok)
	check("finite disease removes own penalties",base_strength,attribute("strength"))
	check("finite disease stops before a third payload",0,rows().size())
	check("future day settles with no disease",true,elapsed(86400000).ok)
	check("no post-recovery damage",base_health-2,health())
	observations.after_days = {"holds":core.gates._holds.duplicate(true),"pending":core.calendar.pending(),"clock":core.calendar.query(),"casting":core.casting._casts.keys(),"step":core.casting._step.keys(),"work":core.casting._work.keys(),"window":shell.windows.top(),"state":core.snapshot()}
	if not await cast_checked("course-until-spell"): return
	check("until-cured count remains explicit",-1,condition_row("course-until").remaining)
	if not await cast_checked("course-cure-disease"): return
	check("cure disease includes incubation",0,rows().size())
	if not await cast_checked("course-frozen-spell"): return
	var frozen := condition_row("course-frozen"); check("frozen source captured",true,not frozen.is_empty())
	check("explicit elapsed activity settles frozen clock",true,elapsed(5000).ok)
	check("frozen condition shifts remaining phase",int(frozen.next_ms)+5000,int(condition_row("course-frozen").next_ms))
	observations.calendar = core.calendar.query()
	if not await cast_checked("course-cure-poison"): return
	for id in ["course-immediate","course-waiting"]:
		if not await cast_checked(id+"-spell"): return
		var state := condition_row(id)
		if state.is_empty(): check("first finite application",true,false); return
		if not await cast_checked(id+"-spell"): return
		state.remaining = 2 if id=="course-immediate" else 4
		check("same phase and attribution on second dose "+id,state,condition_row(id))
		var persistence: RefCounted = core.conditions.persistence
		var retained: Dictionary = persistence.capture_state()
		check("updated course validates",true,persistence.save_validate(retained).ok)
		retained.states[actor][state.id].remaining += 1
		check("unsupported remaining count",false,persistence.save_validate(retained).ok)
		if not await cast_checked("course-cure-poison"): return
		check("each extended course released",true,rows().is_empty())
	if not await cast_checked("course-lethal-spell"): return
	check("real lethal condition health setup",true,set_pool(actor,"health",1).ok)
	var intelligence: int = core.actors._actors[actor].derived.attributes.intelligence.raw
	var lethal: Dictionary = condition_row("course-lethal")
	var settled := elapsed(int(lethal.next_ms)-int(core.calendar.query().timestamp))
	check("lethal condition event reports interruption","interrupted",settled.get("kind"))
	check("actual condition health loss confirms player death","dead",core.snapshot().status)
	check("terminal event stops later attribute payload",intelligence,core.actors._actors[actor].derived.attributes.intelligence.raw)
	check("terminal condition owner retires current sources",true,rows().is_empty() and core.timed_effects.attribute_damage._states.is_empty())
	check("terminal condition event releases its actual work",true,core.conditions.capture_ready())
	var market: RefCounted = core.factions.politics.market
	check("same midnight market closes after death",true,market.pending.is_empty() and market.next_ms>int(lethal.next_ms) and not core.calendar.pending())
	check("death still closes ordinary draws","random_session_not_ready",core.randomness.source(core.snapshot().session,core.conditions,"magic").get("error"))
func native_conditions() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	if not await cast_checked("course-random-spell"): return
	if not await cast_checked("course-immediate-spell"): return
	if not await cast_checked("course-disease-spell"): return
	var expected: Dictionary = core.conditions.persistence.capture_state(); var pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current.duplicate()
	var penalties: Dictionary = core.timed_effects.attribute_damage._states.duplicate(true)
	var invalid: Dictionary = expected.duplicate(true); invalid.states[core.player_actor].values()[0].profile = "missing-profile"
	check("missing required condition rejects",false,core.conditions.persistence.save_validate(invalid).ok)
	check("invalid native candidate does not mutate",expected,core.conditions.persistence.capture_state())
	var slot := await save_named("Current poison and disease")
	check("current conditions native slot commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot()}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true; var symptom_count := symptoms.size()
	await load_slot(slot)
	check("native condition restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore = {"message":shell.message,"state":core.snapshot()}; return
	check("waiting active residual phases restore exactly",expected,core.conditions.persistence.capture_state())
	check("source-owned actual attribute amounts restore exactly",penalties,core.timed_effects.attribute_damage._states)
	check("native restoration replays no symptoms",symptom_count,symptoms.size())
	check("native restoration replays no pool loss",pools,core.actors.vital_projection(core.snapshot().session,core.player_actor).current)
	check("restored next genuine poison phase settles",true,tick(2500).ok)
	check("restored poison continues rather than resetting",true,condition_row("course-random").get("sequence",0) > expected.states[core.player_actor].values().filter(func(r): return r.profile == "course-random")[0].sequence)

func mod_review_conditions() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	var definition: Dictionary = core.magic.definitions.query("magic.conditions","profiles","course-waiting")
	check("loose lifecycle patch has actual final provenance","@loose",definition.record.winner.provider)
	var detached: Dictionary = core.conditions.profile("course-waiting"); detached.value.knowledge.symptoms = "Detached mutation"
	var symptom_text := "Silver antidote requested by the authored symptom policy."
	check("condition policy point read is detached",symptom_text,core.conditions.profile("course-waiting").value.knowledge.symptoms)
	if not await cast_checked("course-waiting-spell"): return
	var waiting := condition_row("course-waiting")
	check("custom lifecycle waits without initial source penalties",0,core.timed_effects.attribute_damage._states.get(actor,{}).size())
	check("stock Status opens for hidden custom lifecycle",true,shell.open_status().ok)
	check("hidden custom symptom stays undisclosed",false,shell.status_view.model.get("health","").contains(symptom_text))
	check("hidden custom name stays undisclosed",false,shell.status_view.model.get("health","").contains("hidden silver"))
	shell.status_view.close()
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var before_rng: Dictionary = core.randomness.snapshot()
	var before_state: Dictionary = core.conditions.persistence.capture_state()
	check("AI ignores ineligible alternative to redundant eligible illness",false,core.conditions.ai_useful(npc,actor,{"effect":"review-mixed-exposure"},{"purpose":"harm"}).useful)
	var builds: int = host.controller.providers.magic_data.builds; var started_usec := Time.get_ticks_usec()
	for i in 1000: core.conditions.ai_useful(npc,actor,{"effect":"review-mixed-exposure"},{"purpose":"harm"})
	observations.condition_utility_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started_usec,"index_builds":host.controller.providers.magic_data.builds,"composition":"Complete current adapters/classic catalog; weighted custom candidates with distinct real actor eligibility"}
	check("condition utility point queries preserve DATA indexes",builds,host.controller.providers.magic_data.builds)
	check("condition AI query consumes no hidden defense or RNG work",before_rng,core.randomness.snapshot())
	check("condition utility queries preserve current owner state",before_state,core.conditions.persistence.capture_state())
	if not await cast_checked("course-immediate-spell"): return
	var payloads := {"base/conditions":core.conditions.persistence.capture_state(),"base/active-effects":core.timed_effects.persistence.capture_state(),"base/character":{"records":{actor:{"record":core.actors._actors[actor].record.duplicate(true)}}},"base/time":core.calendar.query()}
	check("actual current custom source links validate",true,core.conditions.persistence.save_validate_links(payloads).ok)
	var source_id: String = payloads["base/active-effects"].damage[actor].keys()[0]
	for mutation: String in ["target","permission","bonus","waiting","duplicate","amount"]:
		var invalid: Dictionary = payloads.duplicate(true)
		var source: Dictionary = invalid["base/active-effects"].damage[actor][source_id]
		if mutation == "target": source.attribute = "intelligence"
		elif mutation == "permission": source.healable = false
		elif mutation == "bonus": source.kind = "bonus"; source.healable = false
		elif mutation == "waiting":
			var extra: Dictionary = source.duplicate(true); extra.id = "attribute-999"; extra.order = 999
			extra.source.id = waiting.id; extra.source.profile = waiting.profile; extra.source.signature = waiting.signature
			invalid["base/active-effects"].damage[actor][extra.id] = extra
		elif mutation == "duplicate":
			var duplicate: Dictionary = source.duplicate(true); duplicate.id = "attribute-999"; duplicate.order = 999
			invalid["base/active-effects"].damage[actor][duplicate.id] = duplicate
		else: source.remaining = 3
		check("native rejects impossible condition source "+mutation,false,core.conditions.persistence.save_validate_links(invalid).ok)
	check("invalid source candidates preserve live condition state",payloads["base/conditions"],core.conditions.persistence.capture_state())
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var slot := await save_named("Mod review custom conditions")
	check("custom condition/native current sources commit",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot()}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	await review_rejected_generation(slot,"attribute")
	await review_rejected_generation(slot,"profile")
	_native_origin = scope; _pause_native = true
	var pools: Dictionary = core.actors.vital_projection(scope,actor).current.duplicate()
	var symptom_count := symptoms.size()
	await load_slot(slot)
	check("custom package and loose native restore is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore = {"message":shell.message,"state":core.snapshot()}; return
	scope = core.snapshot().session; actor = core.player_actor
	check("custom condition phases restore without replay",payloads["base/conditions"],core.conditions.persistence.capture_state())
	check("custom source amounts restore without replay",payloads["base/active-effects"].damage,core.timed_effects.attribute_damage._states)
	check("custom restore emits no symptom replay",symptom_count,symptoms.size())
	check("custom restore emits no initial pool mutation",pools,core.actors.vital_projection(scope,actor).current)
	var clock: Dictionary = core.calendar.query()
	var step_ms: int = ceili(float(int(waiting.next_ms)-int(clock.timestamp))*1000000.0/float(clock.rate_units))
	check("custom delayed onset progresses through real TIME",true,tick(step_ms).ok)
	var active_links := {"base/conditions":core.conditions.persistence.capture_state(),"base/active-effects":core.timed_effects.persistence.capture_state(),"base/character":{"records":{actor:{"record":core.actors._actors[actor].record.duplicate(true)}}},"base/time":core.calendar.query()}
	check("current mixed active bonuses and repairable penalties validate",true,core.conditions.persistence.save_validate_links(active_links).ok)
	check("custom symptom appears in actual notice",symptom_text,symptoms.back().text)
	before_rng = core.randomness.snapshot()
	check("stock Status opens after custom onset",true,shell.open_status().ok)
	check("authored symptom text reaches stock Status",true,shell.status_view.model.get("health","").contains(symptom_text))
	check("custom Status still hides unidentified name",false,shell.status_view.model.get("health","").contains("hidden silver"))
	shell.status_view.proceed(); await frames(2); await shot("condition-mod-review-status"); shell.status_view.close()
	check("custom Status is read-only",before_rng,core.randomness.snapshot())
	var hp := health()
	if not review_cast_restored("review-selective-cure-spell"): return
	check("selective custom cure removes only its selected lifecycle",true,condition_row("course-waiting").is_empty() and not condition_row("course-immediate").is_empty())
	check("selective cure does not refund previous health loss",hp,health())
	if not review_cast_restored("course-cure-poison"): return
	check("all-family cure releases remaining custom residue",{},rows())
	if not review_cast_restored("course-benign-spell"): return
	check("real tick identifies an initially symptomatic custom profile","identified",condition_row("course-benign").get("knowledge"))
	check("stock Status opens after explicit tick identification",true,shell.open_status().ok)
	check("identified profile label reaches stock Status",true,shell.status_view.model.get("health","").contains("Named silver tonic"))
	shell.status_view.close()
	check("review work releases every processing record",true,core.conditions.capture_ready() and core.timed_effects.capture_ready())

func review_cast_restored(spell: String) -> bool:
	# Native reconstruction deliberately does not rebind the fixture's refill
	# provider. Use actual remaining magicka and ordinary casting after restore.
	var began := begin_spell(spell)
	check("restored real cast begins "+spell,true,began.ok)
	if not began.ok: observations[spell] = began; return false
	var released := tick(200)
	check("restored real cast releases "+spell,true,released.ok)
	if not released.ok: observations[spell] = released; return false
	var recovered := tick(100)
	check("restored real cast recovery settles "+spell,true,recovered.ok)
	return recovered.ok

func review_rejected_generation(identity: Dictionary, mutation: String) -> void:
	# Controlled adversarial input, committed as a separate disposable generation.
	# Keep transport and CHAR/timed projection coherent so real preflight reaches
	# the condition boundary whose semantic validation is under review.
	var bundle = preload("res://scripts/save/generation_bundle.gd")
	var zip = preload("res://scripts/save/stored_zip.gd")
	var plain = preload("res://scripts/save/bounded_json.gd")
	var catalog: RefCounted = core.saves.publication_catalog()
	var original: Dictionary = catalog.selected(identity).reference
	var entries: Dictionary = zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(original.file))).entries
	var manifest: Dictionary = plain.new().decode(entries["manifest.json"]).value
	var target: Dictionary = catalog.allocate(identity.character,"Invalid condition "+mutation).target
	manifest.identity = target.identity.duplicate(true); manifest.metadata.slot_name = target.slot_name
	var touched := {}
	if mutation == "attribute":
		var timed: Dictionary = plain.new().decode(entries[manifest.records["base/active-effects"].path]).value
		var chars: Dictionary = plain.new().decode(entries[manifest.records["base/character"].path]).value
		var actor: String = chars.player
		timed.damage[actor].values()[0].attribute = "intelligence"
		chars.records[actor].record.magic_modifiers.contributions = preload("res://scripts/magic/timed_effects.gd").numeric_rows(timed.states.get(actor,{}),timed.damage[actor])
		chars.records[actor].record.required_sources = core.actors._source_receipts(core.actors.magic_modifiers.include(chars.records[actor].record,{}))
		touched = {"base/active-effects":timed,"base/character":chars}
	else:
		var conditions: Dictionary = plain.new().decode(entries[manifest.records["base/conditions"].path]).value
		conditions.states.values()[0].values()[0].profile = "review-absent-profile"
		touched = {"base/conditions":conditions}
	for id: String in touched:
		var path: String = manifest.records[id].path
		entries[path] = bundle.json_bytes(touched[id]); manifest.records[id].bytes = str(entries[path].size()); manifest.records[id].sha256 = bundle.digest(entries[path])
	entries["manifest.json"] = bundle.json_bytes(manifest)
	var bytes: PackedByteArray = zip.encode(entries).bytes
	var prepared: Dictionary = catalog.prepare(target,{"ok":true,"manifest":manifest,"bytes":bytes},{})
	check("adversarial condition source stages "+mutation,true,prepared.ok)
	if not prepared.ok: return
	var file := FileAccess.open(prepared.path,FileAccess.WRITE); file.store_buffer(bytes); file.close()
	var committed: Dictionary = catalog.commit(target); catalog.settle()
	check("adversarial condition source commits exact transport "+mutation,true,committed.get("committed",false))
	if not committed.get("committed",false): return
	var scope: String = core.snapshot().session; var before: Dictionary = core.conditions.persistence.capture_state(); var sources: Dictionary = core.timed_effects.persistence.capture_state()
	var actor_before: Dictionary = core.actors.projection(scope,core.player_actor).record
	await load_slot(target.identity)
	var result: Dictionary = core._receipts[core.last_intent.id].result
	check("actual preflight rejects incompatible condition "+mutation,"Failed",result.kind)
	check("actual preflight reaches condition semantic boundary "+mutation,"invalid_owner_links" if mutation == "attribute" else "invalid_conditions_native",result.get("failure_kind"))
	check("failed condition load preserves live session "+mutation,true,core.snapshot().ready and core.snapshot().session == scope)
	check("failed condition load preserves live condition/source facts "+mutation,[before,sources,actor_before],[core.conditions.persistence.capture_state(),core.timed_effects.persistence.capture_state(),core.actors.projection(scope,core.player_actor).record])
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)

func replacement_conditions() -> void:
	if not await cast_checked("review-mask-spell"): return
	var mask := condition_row("review-mask")
	check("replacement mask onset settles through TIME",true,elapsed(int(mask.next_ms)-int(core.calendar.query().timestamp)).ok)
	if not await cast_checked("review-burden-spell"): return
	check("other penalties remain supported while masked",true,core.actors.vital_projection(core.snapshot().session,core.player_actor).current.fatigue > 0)
	var serial: int = core.conditions._serial; var random: Dictionary = core.randomness.snapshot().sources["magic-conditions"]
	if stage == "completion":
		var symptom_count := symptoms.size()
		mask = condition_row("review-mask")
		var completed := elapsed(int(mask.next_ms)-int(core.calendar.query().timestamp))
		check("terminal natural cleanup settles through TIME","interrupted",completed.get("kind"))
		check("natural bonus removal uses normal lethal handling","dead",core.snapshot().status)
		check("terminal cleanup retains original condition attribution",{"source":core.player_actor,"cause":"poison","component":"review-mask"},core.actors._actors[core.player_actor].record.lethal.fact.attribution)
		check("terminal cleanup cannot republish prepared residue",{},rows())
		check("terminal cleanup emits no post-death symptom",symptom_count,symptoms.size())
		check("terminal cleanup releases TIME and condition work",true,core.conditions.capture_ready() and core.timed_effects.capture_ready())
		check("terminal cleanup retires current numeric sources",{},core.timed_effects.attribute_damage._states)
		return
	refill(); check("actual delayed replacement begins",true,begin_spell("review-mask-spell").ok)
	check("terminal replacement settles its actual paid delivery",true,tick(200).ok)
	check("bonus removal uses normal player lethal consequence","dead",core.snapshot().status)
	check("replacement death keeps original condition attribution",{"source":core.player_actor,"cause":"poison","component":"review-mask"},core.actors._actors[core.player_actor].record.lethal.fact.attribution)
	check("terminal replacement admits no new waiting condition",serial,core.conditions._serial)
	check("terminal replacement draws no new onset or count",random,core.randomness.snapshot().sources["magic-conditions"])
	check("terminal replacement releases lifecycle work",true,core.conditions.capture_ready() and rows().is_empty())
	check("terminal replacement releases numeric sources",true,core.timed_effects.attribute_damage._states.is_empty() and core.timed_effects.attribute_damage._work.is_empty() and core.actors.magic_modifiers._pending.is_empty())

func scaling_conditions() -> void:
	var baseline_start := Time.get_ticks_usec()
	for i in 10000: core.conditions.next_due({"endpoint":9223372036854775807,"reason":"eligible-simulation"})
	var empty_elapsed := Time.get_ticks_usec()-baseline_start
	for i in 128:
		if not await cast_checked("course-scale-spell"): return
	# Let the normal AV preparation/tails finish before measuring the owner query.
	# Physics is disabled by the fixture; this does not advance lifecycle time.
	await frames(120)
	check("real independent sources reach bounded current population",128,rows().size())
	var current := rows(); var rng: Dictionary = core.randomness.snapshot(); var builds: int = host.controller.providers.magic_data.builds
	var expected: int = 9223372036854775807
	for r: Dictionary in current.values(): expected = mini(expected,int(r.next_ms))
	var due := -1; var started := Time.get_ticks_usec()
	for i in 10000: due = core.conditions.next_due({"endpoint":9223372036854775807,"reason":"eligible-simulation"})
	var elapsed_us := Time.get_ticks_usec()-started
	check("indexed query returns actual earliest phase",expected,due)
	check("condition point query performs no random work",rng,core.randomness.snapshot())
	check("condition point query never rebuilds DATA",builds,host.controller.providers.magic_data.builds)
	check("condition point query mutates no current state",current,rows())
	if not await cast_checked("course-scale-spell"): return
	check("129th independent source is an ordinary no-effect",current,rows())
	check("capacity admits no new randomized onset",rng.sources["magic-conditions"],core.randomness.snapshot().sources["magic-conditions"])
	check("capacity outcome releases actual paid delivery",true,core.conditions.capture_ready() and core.health_effects.capture_ready())
	observations.scaling = {"current_instances":128,"normal_paid_casts":129,"queries":10000,"empty_elapsed_usec":empty_elapsed,"elapsed_usec":elapsed_us,"catalog_builds":builds,"due":str(due),"composition":"Complete current adapters and actual PH; isolated ordinary NPC; exclusive engine measurement"}

func npc_cast_condition(npc: String, spell: String, setup_pool := true) -> bool:
	var scope: String = core.snapshot().session
	if setup_pool: check("NPC actual pool setup "+spell,true,set_pool(npc,"magicka",int(core.actors.vital_projection(scope,npc).maximum.magicka)).ok)
	var context: Dictionary = core.casting.world.context()
	var direction: Vector3 = (context.poses[core.player_actor].position-context.poses[npc].eye).normalized() if spell == "course-npc-poison-bolt" else Vector3.FORWARD
	var readied := npc_selection(npc,spell,{"origin":context.poses[npc].eye,"direction":direction})
	check("NPC actual condition selection "+spell,true,readied.ok)
	if not readied.ok: observations.npc_selection = readied; return false
	var cast := attempt_cast(npc)
	check("NPC actual condition cast admits "+spell,true,cast.ok)
	if not cast.ok: observations.npc_cast = cast; return false
	check("NPC paid condition release "+spell,true,tick(200).ok)
	check("NPC condition cast recovery "+spell,true,tick(100).ok)
	if spell == "course-npc-poison-bolt":
		for i in 20:
			if core.casting._flights.is_empty(): break
			if not tick(50).ok: return false
		check("actual NPC poison projectile reaches real impact",true,core.casting._flights.is_empty())
	return true
func actor_conditions() -> void:
	var scope: String = core.snapshot().session; var npc: String = core.enemies.sensory_roster(scope)[0]
	check("real autonomous initialization precedes manual book grant",true,tick(1).ok)
	check("published NPC assignment supplies actual condition book",3,core.magic.browse(scope,npc).entries.size())
	var before: Dictionary = core.actors.vital_projection(scope,npc).current.duplicate(); var strength: int = core.actors.attribute_projection(scope,npc,"strength").raw
	if not await cast_checked("course-baseline-disease-area"): return
	check("actual default NPC disease exposure is ineligible",0,core.conditions._states.get(npc,{}).size())
	var player_health := health()
	if not await npc_cast_condition(npc,"course-npc-poison-bolt"): return
	check("real NPC poison impact preserves original caster",npc,rows().values()[0].source.caster)
	if not await cast_checked("course-harm-area"): return
	check("actual NPC poison enters waiting","waiting",core.conditions._states[npc].values()[0].state)
	check("NPC waiting poison makes no early health loss",before.health,core.actors.vital_projection(scope,npc).current.health)
	check("NPC first and final poison events advance",true,tick(2200).ok)
	check("NPC poison applies each declared payload once",int(before.health)-2,core.actors.vital_projection(scope,npc).current.health)
	check("actual NPC poison caster affects player through same lifecycle",player_health-2,health())
	check("NPC actual source penalty persists",strength-4,core.actors.attribute_projection(scope,npc,"strength").raw)
	check("NPC poison ends as repairable residue","residual",core.conditions._states[npc].values()[0].state)
	if not await npc_cast_condition(npc,"course-cure-poison"): return
	check("actual NPC cure removes own residue",0,core.conditions._states.get(npc,{}).size())
	check("NPC cure restores own attribute sources",strength,core.actors.attribute_projection(scope,npc,"strength").raw)
	check("NPC cure never refills health",int(before.health)-2,core.actors.vital_projection(scope,npc).current.health)
	if not await cast_checked("course-disease-area"): return
	var illness: Dictionary = core.conditions._states[npc].values()[0]
	check("qualified custom NPC disease advances on next day",true,elapsed(int(illness.next_ms)-int(core.calendar.query().timestamp)).ok)
	check("custom NPC disease uses real source penalties",strength-2,core.actors.attribute_projection(scope,npc,"strength").raw)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var expected: Dictionary = core.conditions.persistence.capture_state(); var source_expected: Dictionary = core.timed_effects.attribute_damage._states.duplicate(true)
	var slot := await save_named("Current NPC condition")
	check("NPC current condition native capture commits",true,not slot.is_empty())
	if slot.is_empty(): observations.npc_save = {"message":shell.message,"state":core.snapshot()}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("NPC condition native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.npc_restore = {"message":shell.message,"state":core.snapshot()}; return
	check("NPC lifecycle restores without replay",expected,core.conditions.persistence.capture_state())
	check("NPC actual penalty amounts restore without duplication",source_expected,core.timed_effects.attribute_damage._states)
	if not await npc_cast_condition(npc,"course-cure-disease",false): return
	check("restored custom NPC disease cures through real casting",0,core.conditions._states.get(npc,{}).size())
	check("NPC sources fully released after cure",true,core.conditions.capture_ready() and not core.timed_effects.attribute_damage._states.has(npc))
	# An unrelated defeat carries no condition work and cannot block a save.
	core.conditions.actor_defeated({"session":core.snapshot().session,"actor":"no-condition-recipient"})
	check("unrelated defeated actor creates no pending condition record",true,core.conditions.capture_ready())

func benign_conditions() -> void:
	var scope: String = core.snapshot().session; var npc: String = core.enemies.sensory_roster(scope)[0]
	if not await cast_checked("course-pacify-humanoid"): return
	check("actual peace precedes beneficial application",true,core.sensing.protects(npc,core.player_actor))
	if not await cast_checked("starter-invisibility-normal"): return
	check("actual Normal concealment precedes benign condition",true,core.timed_effects.utility.concealment(core.player_actor).invisibility)
	var luck: int = core.actors.attribute_projection(scope,npc,"luck").raw
	if not await cast_checked("course-benign-area"): return
	check("benefit-only custom profile really admits to NPC",true,core.conditions._states.get(npc,{}).values().any(func(r): return r.profile == "course-benign"))
	check("benefit-only source publishes actual bonus",luck+3,core.actors.attribute_projection(scope,npc,"luck").raw)
	check("benefit-only application preserves Normal concealment",true,core.timed_effects.utility.concealment(core.player_actor).invisibility)
	check("benefit-only application preserves matching peace",true,core.sensing.protects(npc,core.player_actor))
	var benign: Array = outcomes.filter(func(e): return e.effect == "inflict-course-benign")
	check("actual accepted outcome is explicitly benign",true,not benign.is_empty() and benign.back().get("hostile") == false)
	if not await cast_checked("course-harm-area"): return
	check("harmful admission breaks Normal concealment",false,core.timed_effects.utility.concealment(core.player_actor).invisibility)
	check("harmful admission breaks matching peace",false,core.sensing.protects(npc,core.player_actor))
	var harmful: Array = outcomes.filter(func(e): return e.effect == "inflict-course-waiting")
	check("harmful profile outcome is explicitly hostile",true,not harmful.is_empty() and harmful.back().get("hostile") == true)

func invalid_condition_fields(classic_source: String) -> void:
	var root: String = host.controller.mods.root.path_join("Mods/Conditions")
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("profiles.json")))
	profiles.entries[0].value.value.payloads[2].unit = "points"; profiles.entries[0].value.value.payloads[2].healable = false
	write(root.path_join("profiles.json"),JSON.stringify(profiles)); write(sandbox.path_join("invalid-pool-input.json"),JSON.stringify(profiles))
	host.controller.mods.rescan(); host.controller.select_folder(classic_source)
	check("unsupported protected pool loss rejects publication",false,host.controller.prepared_content.ok)
	observations.invalid_pool = host.controller.prepared_content
	profiles.entries[0].value.value.payloads[2].healable = true; write(root.path_join("profiles.json"),JSON.stringify(profiles))
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	package.content.append("invalid-contact.json"); write(root.path_join("mod.json"),JSON.stringify(package))
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_models.json")).entries.filter(func(e): return e.id == "exposure-disease-rat-hit")[0].value
	model.value.save_type = "spell"
	var bad := {"domain":"magic.conditions","path":"profiles","operation":"patch","entries":[{"id":"exposure-disease-rat-hit","value":model}]}
	write(root.path_join("invalid-contact.json"),JSON.stringify(bad)); write(sandbox.path_join("invalid-contact-input.json"),JSON.stringify(bad))
	host.controller.mods.rescan(); host.controller.select_folder(classic_source)
	check("physical contact cannot guess a spell-only resistance mask",false,host.controller.prepared_content.ok)
	observations.invalid_contact = host.controller.prepared_content
	bad.entries[0].value.value.save_type = "disease"; write(root.path_join("invalid-contact.json"),JSON.stringify(bad))
	host.controller.mods.rescan(); host.controller.select_folder(classic_source)
	check("corrected condition candidates publish atomically",true,host.controller.prepared_content.ok)

func contact_touch() -> void:
	var scope: String = core.snapshot().session
	var actor: String = core.enemies.sensory_roster(scope)[0]
	core.physical.component_settled.connect(record_contact)
	check("touch physical health setup",true,set_pool(core.player_actor,"health",20).ok)
	var before: Dictionary = core.actors.magic_context(scope,actor,[])
	var serial: int = core.casting._serial
	core.physical.faults.after_strike_commit = true
	var current := {}
	for i in 250:
		current = tick(50)
		if not current.ok or not physical_events.is_empty(): break
	check("touch commit reached before physical damage",false,current.get("ok",false))
	check("one free cast committed",serial+1,core.casting._serial)
	check("physical damage still owed",20,health())
	check("touch strike awaits exact parent",1,core.conditions.contacts.pending.size())
	if core.conditions.contacts.pending.size() != 1:
		observations.touch_error = {"step":current,"contact":core.conditions.contacts.work.duplicate(true)}
		return
	var result: Dictionary = core.conditions.contacts.pending.values()[0].result
	var paralyzed: bool = core.timed_effects.statuses(core.player_actor).paralyzed
	check("touch result agrees with timed status","applied" if paralyzed else "resisted",result.kind)
	observations.touch = result.kind
	check("high-level touch caused real paralysis",true,paralyzed)
	core.gates.release(hold,"casting-test"); hold = 0
	current = shell.retry_enemy_attacks()
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("strike retry succeeds",true,current.ok)
	check("no second cast",serial+1,core.casting._serial)
	check("no MP debit",before.magicka,core.actors.magic_context(scope,actor,[]).magicka)
	check("physical damage delivered once",19,health())
	check("touch assignment released",true,core.conditions.contacts.pending.is_empty() and core.conditions.contacts.work.is_empty())
	var snapshot: Dictionary = core.timed_effects.persistence.capture_state()
	check("applied paralysis native state",true,core.timed_effects.persistence.save_validate(snapshot).ok)
	if not paralyzed: return
	var ui: Control = shell.vitals_view
	var art: Dictionary = ui.spellbook_art.measurements
	var initial_art := [art.requests,art.textures,art.baseline_decodes]
	for style in ["minimal","labeled"]:
		host.controller.providers.view_composition.select("hud_style",style)
		for i in 4: await host.get_tree().process_frame
		check("one Spider Touch slot "+style,1,ui.passive_effects.size())
		if ui.passive_effects.size()!=1: return
		var slot: Dictionary = ui.passive_effects[0]
		var b: Button = ui._effects.get_child(0)
		check("generic Spider Touch art "+style,true,slot.texture is AtlasTexture and slot.texture.region==Rect2(16,0,16,16) and b.icon==slot.texture and not b.text.contains("◆"))
		check("no hostile spell identification "+style,true,slot.label==ui.effect_text.get("unknown","Magical effect") and b.tooltip_text==slot.label)
		await shot("touch-"+style)
	observations.touch_art = [art.requests-initial_art[0],art.textures-initial_art[1],art.baseline_decodes-initial_art[2]]
	var settled := [art.requests,art.textures,art.baseline_decodes,ui.effect_rebuilds]
	for i in 32: ui.refresh()
	check("steady touch refresh reuses art and controls",settled,[art.requests,art.textures,art.baseline_decodes,ui.effect_rebuilds])

func contact_fatigue_conditions() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	core.physical.component_settled.connect(record_contact)
	if stage == "contact-drain":
		# First observe a non-saturating drain. A subsequent strike covers
		# collapse, interrupted parent delivery and the exact retry below.
		check("non-saturating fatigue setup",true,set_pool(actor,"fatigue",4096).ok)
		var previous := 0
		for i in 250:
			previous = int(core.actors.vital_projection(scope,actor).current.fatigue)
			if not tick(50).ok: check("initial drain settles",true,false); return
			if not physical_events.is_empty(): break
		check("initial monster contact",1,physical_events.size())
		if physical_events.size() != 1: return
		var loss := previous-int(core.actors.vital_projection(scope,actor).current.fatigue)
		check("two displayed points per damage in internal units",128*int(physical_events[0].component.D0),loss)
		check("remaining fatigue avoids collapse",false,core.resource_consequences.active())
		physical_events.clear()
	check("contact fatigue setup uses actual CHAR",true,set_pool(actor,"fatigue",1).ok)
	check("contact physical health setup uses actual CHAR",true,set_pool(actor,"health",20).ok)
	core.physical.faults.after_strike_commit = true
	var current := {}; var depleted_at := 0
	for i in 250:
		current = tick(50)
		if core.resource_consequences.active(): depleted_at = int(core.calendar.query().timestamp)
		if not current.ok or not physical_events.is_empty(): break
	if not current.get("ok",false) and not core.conditions.contacts.pending.is_empty():
		check("condition consequence retains exact current physical parent",true,core.resource_consequences.active())
		check("contact collapse retains original creature attribution",core.enemies.sensory_roster(scope)[0],core.resource_consequences._episode.get("source",{}).get("source"))
		check("lost strike acknowledgement leaves physical health pending",20,health())
		core.gates.release(hold,"casting-test"); hold = 0
		var pause: int = core.gates.acquire("condition-contact-pause",scope,["simulation"])
		var rng: Dictionary = core.randomness.snapshot()
		check("exact collapse continuation honors independent pause",false,shell.retry_enemy_attacks().ok)
		check("independent pause applies no pending physical health",20,health())
		check("independent pause rerolls no exposure or component",rng,core.randomness.snapshot())
		check("paused physical target still owes contact release",true,not core.conditions.contacts.pending.is_empty())
		core.gates.release(pause,"condition-contact-pause")
		current = shell.retry_enemy_attacks()
		hold = core.gates.acquire("casting-test",scope,["simulation"])
	observations.contact_fatigue_events = physical_events.duplicate(true)
	check("already-committed contact physical delivery can finish",true,current.get("ok",false))
	if not current.get("ok",false):
		observations.contact_fatigue = {"step":current,"collapse":core.resource_consequences.projection(),"contacts":core.conditions.contacts.pending.duplicate(true),"physical":core.physical._targets.duplicate(true),"gates":core.gates._holds.duplicate(true)}
		return
	check("safe physical contact causes actual collapse",true,core.resource_consequences.active())
	check("physical health consequence is not discarded",19,health())
	check("actual physical consumer releases contact phase",true,core.conditions.contacts.pending.is_empty() and core.conditions._application.is_empty())
	check("actual enemy interval caller acknowledges its recovery packet",true,shell._attack_recovery_packet.is_empty())
	check("actual physical release ends helper parent purpose",false,core.resource_consequences._episode.has("physical"))
	core.gates.release(hold,"casting-test"); hold = 0
	for i in 128:
		if not core.resource_consequences.active() or core.resource_consequences.projection().get("phase") == "incapacitated": break
		shell.advance_calendar(0.0)
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("safe contact collapse reaches its supported endpoint",stage == "contact-fatigue-capacity",core.resource_consequences.active())
	if stage == "contact-fatigue-capacity":
		check("zero-capacity contact retains actual incapacity","incapacitated",core.resource_consequences.projection().get("phase"))
		check("zero-capacity contact releases completed hour request",false,core.resource_consequences._episode.has("hour"))
	check("contact collapse advances exactly its required hour",3600000,int(core.calendar.query().timestamp)-depleted_at)
	check("contact collapse releases completed source work",true,core.conditions.capture_ready())
	var losses := 0
	for event: Dictionary in physical_events: losses += int(event.component.actual_loss)
	check("contact physical health is applied exactly once",1,losses)

func contact_ward_conditions() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	core.physical.component_settled.connect(record_contact)
	if not await cast_checked("course-poison-ward"): return
	check("actual poison compound ward is100percent",100,core.timed_effects.elemental_chance(actor,"poison"))
	var condition_draws: int = core.randomness.snapshot().sources["magic-conditions"].logical_count
	for i in 50:
		if not tick(50).ok: break
		if not physical_events.is_empty(): break
	var hits: Array = physical_events.filter(func(e): return e.target == actor and int(e.component.D0) > 0)
	check("actual creature positive physical components still settle",2,hits.size())
	check("compound ward cancels actual contact illness",0,rows().size())
	check("contact cancellation checks once per actual component",condition_draws+2,core.randomness.snapshot().sources["magic-conditions"].logical_count)
	check("compound ward does not cancel physical health loss",true,not hits.is_empty() and int(hits[0].component.actual_loss) > 0)
	var hp := health(); var draws: int = core.randomness.snapshot().sources.magic.logical_count
	if not await cast_checked("course-visual-poison"): return
	if not await cast_checked("course-visual-disease"): return
	check("visualmagic poison and disease use compound ward",0,rows().size())
	check("both spell cancellations resolve one initialcheckeach",draws+2,core.randomness.snapshot().sources.magic.logical_count)
	check("canceled exposure applies no poison payload",hp,health())
	check("warded contacts leave no phase receipts",true,core.conditions.contacts.pending.is_empty() and core.conditions.capture_ready())
	observations.ward = {"physical":physical_events.duplicate(true),"kind":stage,"source_chance":100}

func probe_flight(actor: String, expected: bool) -> void:
	var scope: String = core.snapshot().session
	var ticket: Dictionary = core.enemies.movement_actor(scope,actor,true).layout_ticket
	var surface: Dictionary = core.movement.placement_surface(actor).surface
	core.gates.release(hold,"casting-test"); hold = 0
	var probe: Dictionary = core.enemies.placement.probe_motion(core.movement,scope,actor,ticket,Vector3.UP*0.05,surface,"air")
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("MOVE checks current form",expected,probe.ok)
	if not expected: check("ground form cannot fly","locomotion_mismatch",probe.get("kind"))
	if probe.ok != expected: observations.probe = probe

func wing_course() -> void:
	var scope: String = core.snapshot().session
	var actor: String = core.enemies.sensory_roster(scope)[0]
	check("Seducer starts on the ground",-1.0,core.movement.wing_phase(actor))
	probe_flight(actor,false)
	var v: Dictionary = core.actors.vital_projection(scope,actor)
	check("real hurt creature",true,set_pool(actor,"health",int(v.maximum.health)-1).ok)
	for i in 100:
		var step := tick(50)
		if not step.ok: check("transform simulation",true,step.ok); return
		if core.movement.transforming(actor): break
	check("hurt while targeting player starts transformation",true,core.movement.transforming(actor))
	if not core.movement.transforming(actor):
		observations.intent = core.movement.projection(scope,actor)
		return
	var w: Dictionary = core.movement.profile(actor).value.wings
	var clock := {"elapsed":0}
	core.movement.advance_wings(clock,w,8000000000,false,true)
	check("target required",0,clock.elapsed)
	core.movement.advance_wings(clock,w,7999999999,true,false)
	check("unhurt still waiting",7999999999,clock.elapsed)
	core.movement.advance_wings(clock,w,1,true,false)
	check("unhurt timer reaches transformation",int(w.target_ns),clock.elapsed)
	var sampled := []
	for record in ["23","22","20","21"]:
		shell.enemy_visuals.render()
		var image: String = shell.enemy_visuals.instances.get(actor,{}).get("image","")
		sampled.append(image)
		check("Seducer archive record "+record,true,image.begins_with("mobile-284-"+record+"-"))
		if record == "21": break
		if record == "20":
			# The stock actor attacks immediately on completing the transition.
			# Await the actual end of recovery before requesting a settled save.
			for i in 100:
				if not tick(50).ok: check("winged attack recovery",true,false); return
				if not core.combat.presentation(scope,actor).get("active",false) and core.combat.native_capture().ok: break
		else:
			for i in 30:
				if not tick(50).ok: check("continuous wing transition",true,false); return
	observations.frames = sampled
	check("transformation completes",true,core.movement.winged(actor))
	probe_flight(actor,true)
	var snapshot: Dictionary = core.movement.native_capture()
	check("winged locomotion snapshot",true,snapshot.ok)
	if not snapshot.ok: observations.motion = snapshot; return
	var broken: Dictionary = snapshot.payload.duplicate(true)
	broken.states[actor].wings.elapsed += 1
	check("impossible transformation clock rejected",false,core.movement.native_validate(broken).ok)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var slot := await save_named("Winged encounter")
	check("transformed creature save",false,slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot()}; return
	var sequences: Dictionary = shell.enemy_visuals.instances[actor].profile.value.states
	var casting_frames: Dictionary = sequences["winged-cast"].directions[0]
	var released := {"elapsed_ns":199,"windup_ns":100,"recovery_ns":100}
	var frame := preload("res://scripts/av/enemy_visuals.gd").frame_index(casting_frames,"winged-cast",0.0,released)
	check("winged cast plays its last frame","mobile-284-20-3",casting_frames.images[frame])
	# The separate reader uses the living generation saved above.
	var lethal := set_pool(actor,"health",0)
	check("winged defeat through CHAR",true,lethal.ok and lethal.get("phase") == "dead")
	if not lethal.ok or lethal.get("phase") != "dead": observations.lethal = lethal; return
	await frames(3)
	shell.corpse_visuals.synchronize()
	var remains: Dictionary = shell.corpse_visuals.instances.get(actor,{})
	check("retired actor no longer flies",false,core.movement.winged(actor))
	check("winged corpse variant","corpse-daedra-seducer-winged",remains.get("art"))
	check("real winged corpse image loaded",false,remains.get("fallback",true))
	if not result().ok: return
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	var corpse := await save_named("Winged remains")
	check("winged remains saved",false,corpse.is_empty())
	if corpse.is_empty(): return
	var expected := {"identity":slot,"corpse":corpse,"actor":actor}
	write(sandbox.path_join("wings-expected.json"),preload("res://scripts/save/generation_bundle.gd").json_bytes(expected).get_string_from_utf8())

func wing_restore() -> void:
	var decoded := preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("wings-expected.json")))
	check("saved Seducer available",true,decoded.ok)
	if not decoded.ok: return
	_pause_native = true
	await load_slot(decoded.value.corpse if stage == "wings-remains" else decoded.value.identity)
	check("independent winged restore",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_error = shell.message; return
	var actor: String = decoded.value.actor
	if stage == "wings-remains":
		shell.corpse_visuals.synchronize()
		var remains: Dictionary = shell.corpse_visuals.instances.get(actor,{})
		check("restored winged corpse","corpse-daedra-seducer-winged",remains.get("art"))
		check("restored typed art",false,remains.get("fallback",true))
		check("defeated creature has no wing clock",-1.0,core.movement.wing_phase(actor))
		return
	check("winged form without replay",true,core.movement.winged(actor))
	probe_flight(actor,true)
	check("resumes pursuit",true,tick(100).ok)
	check("stays transformed",true,core.movement.winged(actor))

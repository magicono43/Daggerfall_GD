extends "res://tests/magic_timed_cases.gd"
## Production paid casts and CHAR source publication. Permanent mutation uses a
## declared controlled CHAR producer because no progression producer is delivered.
class AttributeEntry extends HealthEntry:
	var permanent_request := {}
	var permanent_serial := 0
	func permanent_attribute_request_current(r: Dictionary) -> bool: return r == permanent_request and not r.is_empty()
	func change_permanent(actor: String, attribute: String, value: int) -> Dictionary:
		var core: RefCounted = lifecycle()
		permanent_serial += 1
		permanent_request = {"session":core.snapshot().session,"actor":actor,"operation":"attribute-change-"+str(permanent_serial),"attribute":attribute,"value":value,"revision":core.actors._actors[actor].record.revision}
		var result: Dictionary = core.actors.magic_modifiers.permanent_intake(self,permanent_request)
		if result.ok or core.actors.magic_modifiers._permanent.is_empty(): permanent_request.clear()
		return result
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-attribute-v1"; return r
func install_timed() -> void:
	var requested_stage := stage
	if stage == "invalid": stage = "attribute-invalid"
	super.install_timed(); stage = requested_stage
	var root: String = host.controller.mods.root.path_join("Mods/Attribute")
	var package := manifest("attribute.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["spells.json","models.json","costs.json","scenario.json"]
	package.content.append("cheap.json")
	package.capabilities = ["data.magic-definitions-v1","data.magic-attribute-v1","data.magic-casting-v1","data.m2-scenario-v1"]
	var spells := []
	var cheap := []
	for id: String in ["drain-strength","heal-strength","drain-intelligence","heal-intelligence","transfer-strength","heal-speed"]:
		var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_costs.json")).entries.filter(func(r: Dictionary): return r.id == id)[0].value
		template.value.components.magnitude = {"offset":0,"a":0,"b":1}
		cheap.append({"id":id,"value":template})
	write(root.path_join("cheap.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":cheap}))
	for s in [["attribute-drain-a","drain-strength",7],["attribute-drain-b","drain-strength",9],["attribute-repair","heal-strength",8],["attribute-full-repair","heal-strength",1000],["attribute-cap","drain-strength",100000],["attribute-intelligence","drain-intelligence",6],["attribute-repair-intelligence","heal-intelligence",100],["attribute-transfer-self","transfer-strength",6],["attribute-review","review-wasting",3],["attribute-review-heal","heal-speed",99]]:
		spells.append(authored(s[0],"self","magic",[component(s[1],s[2])]))
	spells.append(authored("attribute-int-cap","self","magic",[component("drain-intelligence",100000)]))
	spells.append(authored("attribute-pair-drain","self","magic",[component("drain-strength",7)]))
	spells.append(authored("attribute-pair-bolt","projectile","magic",[component("transfer-strength",100000)]))
	spells.append(authored("attribute-mixed","self","magic",[component("drain-strength",7),timed_component("fortify-strength",4,60)]))
	spells.append(authored("attribute-repeat","self","magic",[component("drain-strength",7),timed_component("fortify-strength",4,60),component("drain-strength",9)]))
	var packet := []
	for i in 8: packet.append(component("review-wasting",3))
	spells.append(authored("attribute-source-packet","self","magic",packet))
	spells.append(authored("attribute-numeric","self","magic",[component("review-wasting",1000000000)]))
	if stage == "mod-review":
		spells.append(authored("attribute-nonordinary","self","magic",[component("review-wasting",200)]))
		var repair_model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_models.json")).entries.filter(func(r: Dictionary): return r.id == "heal-strength")[0].value.value
		repair_model.repair_order = "newest"
		write(host.controller.mods.root.path_join("Overrides/attribute-repair.json"),JSON.stringify({"domain":"magic.attribute","path":"profiles","operation":"patch","entries":[{"id":"heal-strength","value":{"value":repair_model}}]}))
	spells.append(authored("attribute-masked-bonus","self","magic",[timed_component("fortify-speed",1000000000,60)]))
	spells.append(authored("attribute-dispel","self","magic",[{"effect":"dispel-magic","variant":"dispel-magic.default","settings":{"chance":{"base":100,"plus":0,"per_level":1}}}]))
	for id in ["fortify-strength","fortify-endurance","fortify-speed"]:
		var timed_cost: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_costs.json")).entries.filter(func(r: Dictionary): return r.id == id)[0].value
		for part: String in timed_cost.value.components: timed_cost.value.components[part] = {"offset":0,"a":0,"b":1}
		cheap.append({"id":id,"value":timed_cost})
	write(root.path_join("cheap.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":cheap}))
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_models.json")).entries[0].value
	model.value.healable = false; model.value.ordinary_limit = false; model.value.dispellable = false
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_spells.json")).entries[0].value
	definition.variants = ["review-wasting.default"]; definition.label = "Custom unhealable loss"
	spells.append({"id":"review-wasting","value":definition})
	if stage == "invalid-model":
		var orphan: Dictionary = definition.duplicate(true); orphan.variants = ["review-orphan.default"]
		spells.append({"id":"review-orphan","value":orphan})
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.attribute","path":"profiles","operation":"add","entries":[{"id":"review-wasting","value":model}]}))
	# A loose profile replaces the custom package's attribute without identity loss.
	model.value.attribute = "unknown" if stage == "invalid" else "speed"
	if stage == "capacity": model.value.healable = true
	write(host.controller.mods.root.path_join("Overrides/attribute.json"),JSON.stringify({"domain":"magic.attribute","path":"profiles","operation":"patch","entries":[{"id":"review-wasting","value":{"value":model.value}}]}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":[{"id":"review-wasting","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"destruction","components":{"magnitude":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Affordable custom attribute loss; normal payment applies"}}}]}))
	if stage == "invalid-model":
		var costs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("costs.json")))
		var orphan_cost: Dictionary = costs.entries[0].duplicate(true); orphan_cost.id = "review-orphan"; costs.entries.append(orphan_cost)
		write(root.path_join("costs.json"),JSON.stringify(costs))
	if stage == "mod-review": spells.reverse()
	write(root.path_join("spells.json"),JSON.stringify({"domain":"magic.definitions","path":"catalog","operation":"add","entries":spells}))
	if stage == "npc": install_attribute_npc(root,package,spells)
	if stage == "transfer":
		package.content.append_array(["transfer.json","transfer-npc.json","transfer-purpose.json"])
		package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-spellcasting-v1"])
		var transfer: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_models.json")).entries.filter(func(r: Dictionary): return r.id == "transfer-strength")[0].value
		transfer.value.save_modifier = -10000
		write(root.path_join("transfer.json"),JSON.stringify({"domain":"magic.attribute","path":"profiles","operation":"patch","entries":[{"id":"transfer-strength","value":transfer}]}))
		write(root.path_join("transfer-npc.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":["attribute-pair-bolt"]}}}]}))
		write(root.path_join("transfer-purpose.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[{"id":"attribute-pair-bolt","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"harm","provenance":{"fixture":"Real distinct-receiver attribute transfer"}}}]}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for s: Dictionary in spells:
		if s.value.kind == "spell": grants.append({"spell":s.id,"source":"attribute-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(r: Dictionary): return r.id == "attribute.fixture" and r.enabled): host.controller.mods.edit("attribute.fixture","toggle")
func current_attribute(attribute: String) -> Dictionary: return core.actors.attribute_projection(core.snapshot().session,core.player_actor,attribute)
func penalties(attribute := "strength") -> Array:
	var result: Array = core.timed_effects.attribute_damage._states.get(core.player_actor,{}).values().filter(func(r: Dictionary): return r.attribute == attribute)
	result.sort_custom(func(a,b): return int(a.order) < int(b.order)); return result
func loss(attribute := "strength") -> int:
	var total := 0
	for r: Dictionary in penalties(attribute): total += int(r.remaining)
	return total
func retry_attribute_timing() -> bool:
	core.gates.release(hold,"casting-test"); hold = 0
	shell.retry_magic_timing()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return core.casting._step.is_empty() and core.casting._work.is_empty() and shell.message.is_empty()
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete attribute candidate validates",stage not in ["invalid","invalid-model"],host.controller.prepared_content.ok)
	if stage in ["invalid","invalid-model"] or not host.controller.prepared_content.ok:
		observations.publication = host.controller.prepared_content
		if stage in ["invalid","invalid-model"]:
			check("invalid attribute input gives the actual family reason",true,str(host.controller.prepared_content).contains("Reserved executable attribute provider requires" if stage == "invalid-model" else "Explicit supported attribute action"))
			check("invalid attribute input publishes no partial catalog",true,host.controller.providers.magic_data._index.is_empty())
		return result()
	host.controller.continue_to_menu("save" if stage in ["native","mod-review"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = AttributeEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved); core.casting.started.connect(started)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(3)
	check("actual PH attribute scenario enters",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry = {"state":core.snapshot(),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	if stage == "npc": await npc_attributes()
	elif stage == "mod-review": await mod_review_attributes()
	elif stage == "transfer": await paired_attributes()
	elif stage == "capacity": await attribute_limits()
	else: await basic_attributes()
	if stage == "native": await native_attributes()
	core.gates.release(hold,"casting-test"); hold = 0; await return_title(); return result()
func basic_attributes() -> void:
	var original := current_attribute("strength")
	await cast_checked("attribute-drain-a")
	check("drain leaves permanent Strength unchanged",original.permanent,current_attribute("strength").permanent)
	check("real live Strength penalty",int(original.live)-7,int(current_attribute("strength").live))
	check("persistent damage is an active source",true,core.timed_effects.has_effects())
	check("persistent damage has no invented timer",{},core.timed_effects._states)
	check("ordinary sources persist through real calendar bookkeeping",true,tick(1000).ok)
	check("bookkeeping does not reapply damage",7,loss())
	await cast_checked("attribute-drain-b")
	check("independent sources retain actual losses",[7,9],penalties().map(func(r: Dictionary): return int(r.remaining)))
	await cast_checked("attribute-repair")
	check("oldest-first repair removes only repaired damage",[8],penalties().map(func(r: Dictionary): return int(r.remaining)))
	check("healing never raises permanent Strength",original.permanent,current_attribute("strength").permanent)
	await cast_checked("attribute-cap")
	check("ordinary drain has no debt beyond permanent minus one",maxi(0,int(original.permanent)-1),loss())
	var actual: int = outcomes.back().actual
	check("outcome reports permitted addition",maxi(0,int(original.permanent)-1-8),actual)
	await cast_checked("attribute-cap")
	check("drain at floor commits no new damage",0,int(outcomes.back().actual))
	var fatigue: int = core.actors.vital_projection(core.snapshot().session,core.player_actor).current.fatigue
	var changed: Dictionary = core.provider.change_permanent(core.player_actor,"strength",12)
	check("explicit CHAR permanent decrease publishes atomically",true,changed.ok)
	check("decrease reconciles only excess ordinary penalty",11,loss())
	check("decrease preserves oldest remaining source",8,int(penalties()[0].remaining))
	check("permanent change leaves valid live Strength",1,int(current_attribute("strength").live))
	check("permanent increase is explicit owner mutation",true,core.provider.change_permanent(core.player_actor,"strength",int(original.permanent)).ok)
	check("permanent increase does not restore reconciled damage",11,loss())
	check("capacity increase grants no free fatigue",fatigue,core.actors.vital_projection(core.snapshot().session,core.player_actor).current.fatigue)
	await cast_checked("attribute-full-repair")
	check("complete repair releases zero damage records",[],penalties())
	check("complete repair restores current baseline only",original.live,current_attribute("strength").live)
	var before_intelligence := current_attribute("intelligence")
	var before_magicka: int = core.actors.vital_projection(core.snapshot().session,core.player_actor).maximum.magicka
	await cast_checked("attribute-intelligence")
	check("Intelligence penalty changes actual attribute",int(before_intelligence.live)-6,int(current_attribute("intelligence").live))
	check("derived magicka limit is CHAR-owned",true,core.actors.vital_projection(core.snapshot().session,core.player_actor).maximum.magicka <= before_magicka)
	await cast_checked("attribute-repair-intelligence")
	check("repair Intelligence restores derived cap",before_magicka,core.actors.vital_projection(core.snapshot().session,core.player_actor).maximum.magicka)
	await cast_checked("attribute-int-cap")
	check("capacity decrease clamps actual current magicka",0,mana())
	check("capacity notifications release after synchronous delivery",false,core.actors._actors[core.player_actor].record.vitals.transitions.values().any(func(r: Dictionary): return r.context.get("kind") == "magic-source-reconciliation" and r.pool == "magicka"))
	selected_remove(penalties("intelligence").map(func(r: Dictionary): return r.id),"attribute-cap-release")
	check("capacity recovery grants no free magicka",0,mana())
	check("capacity recovery restores the real maximum",before_magicka,core.actors.vital_projection(core.snapshot().session,core.player_actor).maximum.magicka)
	refill(); check("retry test starts paid drain",true,begin_spell("attribute-drain-a").ok)
	core.provider.lose_notice = true
	check("lost consequence retains an exact attribute outcome",false,tick(200).ok)
	var state: Dictionary = core.timed_effects.attribute_damage._states.duplicate(true)
	var random: Dictionary = core.randomness.snapshot()
	check("unfinished attribute result blocks capture",false,core.timed_effects.capture_ready())
	check("exact attributed consequence recovers through stock handler",true,retry_attribute_timing())
	check("retry does not apply damage again",state,core.timed_effects.attribute_damage._states)
	check("retry does not reroll magnitude or defenses",random,core.randomness.snapshot())
	check("fulfilled attribute result is released",true,core.timed_effects.attribute_damage._work.is_empty())
	check("recovered casting settles",true,tick(100).ok)
	await cast_checked("attribute-full-repair")
	await cast_checked("attribute-transfer-self")
	check("attribute transfer repairs only newly permitted actual damage",0,loss())
	check("attribute transfer never fortifies healthy caster",original.live,current_attribute("strength").live)
	await cast_checked("attribute-repeat")
	check("repeated authored entries preserve separate application order",[7,9],penalties().map(func(r: Dictionary): return int(r.remaining)))
	check("separate attribute entries retain one shared cast bundle",1,core.health_effects.counter.bundles(core.snapshot().session,core.player_actor).choices.size())
	check("one bundle exposes three surviving authored entries",3,core.health_effects.counter.bundles(core.snapshot().session,core.player_actor).choices[0].components.size())
	await cast_checked("attribute-repair")
	check("oldest-first repair respects order within an authored cast",[8],penalties().map(func(r: Dictionary): return int(r.remaining)))
	selected_remove(penalties().map(func(r: Dictionary): return r.id)+effect_rows("fortify-strength").map(func(r: Dictionary): return r.id),"attribute-repeat-cleanup")
	var speed := current_attribute("speed")
	check("loose attribute policy wins package","@loose",core.magic.definitions.query("magic.attribute","profiles","review-wasting").record.winner.provider)
	var detached: Dictionary = core.health_effects.model("review-wasting"); detached.value.attribute = "luck"
	check("attribute point model is detached","speed",core.health_effects.model("review-wasting").value.attribute)
	await cast_checked("attribute-review")
	check("loose custom identity reaches the actual attribute",int(speed.live)-3,int(current_attribute("speed").live))
	await cast_checked("attribute-review-heal")
	check("explicit protected source is not healable",3,loss("speed"))
	check("protected source retains own provenance","review-wasting",penalties("speed")[0].source.profile)
	check("signed CHAR record validates",true,core.actors.magic_modifiers.valid(core.actors._actors[core.player_actor].record.magic_modifiers))
	await attribute_dispel()
	if DisplayServer.get_name() != "headless":
		shell.vitals_view.refresh(); shell.vitals_view.open_details(); await frames(2); await shot("attribute-current-sources"); shell.vitals_view.close_details()
func mod_review_attributes() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	var original := current_attribute("strength")
	if not await cast_checked("attribute-drain-a"): return
	if not await cast_checked("attribute-drain-b"): return
	var zero: Dictionary = selection(actor,"attribute-drain-a").settings.duplicate(true)
	zero.effects[0].settings.magnitude = {"base_min":0,"base_max":0,"plus_min":0,"plus_max":0,"per_level":1}
	var draws: Dictionary = core.randomness.snapshot()
	var before_sources: Dictionary = core.timed_effects.persistence.capture_state()
	check("attribute harm AI rejects zero supported magnitude",false,core.health_effects.ai_useful(scope,actor,actor,zero,{"purpose":"harm"}).useful)
	zero.effects[0].effect = "heal-strength"; zero.effects[0].variant = "heal-strength.default"
	check("attribute repair AI rejects zero supported magnitude",false,core.health_effects.ai_useful(scope,actor,actor,zero,{"purpose":"buff-self"}).useful)
	var builds: int = host.controller.providers.magic_data.builds; var started_usec := Time.get_ticks_usec()
	for i in 1000: core.health_effects.ai_useful(scope,actor,actor,zero,{"purpose":"buff-self"})
	observations.attribute_utility_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started_usec,"index_builds":host.controller.providers.magic_data.builds,"composition":"Complete current adapters/classic catalog; real current sources and resolved loose repair policy"}
	check("attribute utility point queries preserve DATA indexes",builds,host.controller.providers.magic_data.builds)
	check("zero-magnitude utility queries use no RNG",draws,core.randomness.snapshot())
	check("attribute utility queries preserve current owner sources",before_sources,core.timed_effects.persistence.capture_state())
	if not await cast_checked("attribute-repair"): return
	check("loose newest repair consumes newest source first",[7,1],penalties().map(func(r: Dictionary): return int(r.remaining)))
	check("repair order preserves permanent value",original.permanent,current_attribute("strength").permanent)
	check("repair policy provenance is final loose input","@loose",core.magic.definitions.query("magic.attribute","profiles","heal-strength").record.winner.provider)
	if not await cast_checked("attribute-full-repair"): return
	if not await cast_checked("attribute-nonordinary"): return
	check("nonordinary custom source exceeds permanent-minus-one budget",200,loss("speed"))
	check("signed custom source floors live attribute only",0,current_attribute("speed").live)
	if not await cast_checked("attribute-review-heal"): return
	check("protected custom source rejects ordinary repair",200,loss("speed"))
	if not await cast_checked("attribute-repeat"): return
	var bundles: Dictionary = core.health_effects.counter.bundles(scope,actor)
	check("mixed repeated spell groups three eligible entries",3,bundles.choices[0].components.size())
	if not await cast_checked("attribute-dispel"): return
	var picker: Dictionary = core.health_effects.counter.choice_projection(scope,actor)
	draws = core.randomness.snapshot()
	check("stock selected Dispel removes mixed repeated bundle",true,respond_attribute_choice(picker.choices[0].id).ok)
	check("own mixed source removal has no extra chance",draws,core.randomness.snapshot())
	check("Dispel removes ordinary penalties only",0,loss())
	check("Dispel preserves protected custom source",200,loss("speed"))
	check("Dispel removes matching fortification coherently",[],effect_rows("fortify-strength"))
	check("mixed choice releases cast recovery",true,tick(100).ok)
	if DisplayServer.get_name() != "headless":
		shell.vitals_view.refresh(); shell.vitals_view.open_details(); await frames(2); await shot("attribute-mod-review-sources"); shell.vitals_view.close_details()
	await native_attributes()

func native_attributes() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	await cast_checked("attribute-drain-a")
	var expected: Dictionary = core.timed_effects.persistence.capture_state()
	check("current persistent source payload validates",true,core.timed_effects.persistence.save_validate(expected).ok)
	var invalid: Dictionary = expected.duplicate(true); invalid.damage[core.player_actor].values()[0].remaining = 0
	check("zero retained damage is rejected",false,core.timed_effects.persistence.save_validate(invalid).ok)
	invalid = expected.duplicate(true); invalid.damage[core.player_actor].values()[0].source.level = 0
	check("ordinary spell requires captured original level",false,core.timed_effects.persistence.save_validate(invalid).ok)
	invalid = expected.duplicate(true); invalid.damage[core.player_actor].values()[0].kind = "bonus"
	check("a drain model cannot restore a fabricated bonus",false,core.timed_effects.persistence.save_validate(invalid).ok)
	check("invalid native source changes no current state",expected,core.timed_effects.persistence.capture_state())
	var attribute := current_attribute("strength")
	var slot := await save_named("Persistent attribute sources")
	check("persistent source snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(slot)
	check("persistent source native restore ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("native restores exact current source facts",expected,core.timed_effects.persistence.capture_state())
	check("native restores derived attribute without replay",attribute,current_attribute("strength"))
	check("native restore has no retained attribute processing work",true,core.timed_effects.attribute_damage._work.is_empty())
func respond_attribute_choice(selected: String) -> Dictionary:
	shell.sync_magic_choices()
	var top: Dictionary = shell.windows.top()
	check("actual paid attribute Dispel picker is current","magic-choice",top.get("window",""))
	return shell.respond_magic_choice(top,selected)
func attribute_dispel() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	await cast_checked("attribute-mixed")
	var bundles: Dictionary = core.health_effects.counter.bundles(scope,actor)
	check("mixed timed and persistent cast offers one source bundle",1,bundles.choices.size())
	if bundles.choices.size() != 1: observations.attribute_bundles = bundles; return
	check("same cast includes both eligible components",2,bundles.choices[0].components.size())
	check("bundle retains original captured casting level",int(core.actors.magic_context(scope,actor,[]).level),bundles.choices[0].level)
	check("explicitly protected persistent damage is not offered",false,bundles.choices[0].components.has(penalties("speed")[0].id))
	await cast_checked("attribute-dispel")
	var picker: Dictionary = core.health_effects.counter.choice_projection(scope,actor)
	if DisplayServer.get_name() != "headless":
		shell.schedule_render(); await frames(3); await shot("attribute-paid-dispel-picker")
	var draws: Dictionary = core.randomness.snapshot()
	check("own mixed source dispels through the stock handler",true,respond_attribute_choice(picker.choices[0].id).ok)
	check("own mixed Dispel draws no chance",draws,core.randomness.snapshot())
	check("mixed removal updates persistent damage",0,loss())
	check("mixed removal updates timed bonus",[],effect_rows("fortify-strength"))
	check("mixed removal preserves protected damage",3,loss("speed"))
	check("selected mixed choice resumes retained recovery",true,tick(100).ok)
	check("mixed removal processing releases",true,core.timed_effects.capture_ready())
	check("fulfilled mixed picker cannot be reused",false,core.health_effects.counter.choose(scope,actor,picker.operation,picker.choices[0].id).ok)
func install_attribute_npc(root: String, package: Dictionary, spells: Array) -> void:
	package.content.append_array(["npc.json","purposes.json","npc-tactics.json","npc-model.json"])
	package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-spellcasting-v1"])
	spells.append(authored("attribute-npc-heal","self","magic",[component("heal-strength",99)]))
	spells.append(authored("attribute-npc-drain","self","magic",[component("drain-strength",7)]))
	spells.append(authored("attribute-npc-bolt","projectile","magic",[component("drain-strength",7)]))
	spells.append(authored("attribute-npc-mask","self","magic",[timed_component("fortify-strength",1000,60),timed_component("fortify-endurance",1000,60)]))
	spells.append(authored("attribute-npc-masked-loss","self","magic",[component("review-npc-strength",1000),component("review-npc-endurance",1000)]))
	var models: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("models.json")))
	var costs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("costs.json")))
	for attribute in ["strength","endurance"]:
		var id: String = "review-npc-"+attribute
		var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_models.json")).entries.filter(func(r: Dictionary): return r.id == "drain-"+attribute)[0].value
		model.value.ordinary_limit = false
		models.entries.append({"id":id,"value":model})
		var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_spells.json")).entries.filter(func(r: Dictionary): return r.id == "drain-"+attribute)[0].value
		definition.variants = [id+".default"]; spells.append({"id":id,"value":definition})
		var cost: Dictionary = costs.entries[0].value.duplicate(true); costs.entries.append({"id":id,"value":cost})
	write(root.path_join("models.json"),JSON.stringify(models)); write(root.path_join("costs.json"),JSON.stringify(costs))
	write(root.path_join("spells.json"),JSON.stringify({"domain":"magic.definitions","path":"catalog","operation":"add","entries":spells}))
	write(root.path_join("npc.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":["attribute-npc-heal","attribute-npc-bolt"]}}}]}))
	var purposes := []
	for pair in [["attribute-npc-heal","buff-self"],["attribute-npc-drain","harm"],["attribute-npc-bolt","harm"]]: purposes.append({"id":pair[0],"value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":pair[1],"provenance":{"fixture":"Real source-aware NPC attribute executor"}}})
	write(root.path_join("purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":purposes}))
	var tactics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
	for category in ["ranged","close","self"]: tactics[category].odds = {"numerator":1 if category == "self" else 0,"denominator":1}
	tactics.order = ["self","close","ranged","melee","bow"]
	write(root.path_join("npc-tactics.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":tactics}]}))
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_models.json")).entries.filter(func(r: Dictionary): return r.id == "drain-strength")[0].value
	model.value.save_modifier = -10000
	write(root.path_join("npc-model.json"),JSON.stringify({"domain":"magic.attribute","path":"profiles","operation":"patch","entries":[{"id":"drain-strength","value":model}]}))
func npc_attributes() -> void:
	var scope: String = core.snapshot().session
	check("real NPC scheduler publishes its authored spellbook",true,tick(1).ok)
	var npc: String = core.enemies.sensory_roster(scope)[0]
	check("coordinator releases book for explicit NPC setup",true,core.magic.release_npc(core.provider,scope,npc).ok)
	var grants := []
	for spell in ["attribute-npc-heal","attribute-npc-drain","attribute-npc-bolt","attribute-npc-mask","attribute-npc-masked-loss"]: grants.append({"spell":spell,"source":"attribute-npc-fixture","protected":false})
	check("explicit coordinator grants actual NPC setup spells",true,core.magic.initialize_npc(core.provider,scope,npc,grants).ok)
	var original: Dictionary = core.actors.attribute_projection(scope,npc,"strength")
	check("unsupported NPC permanent mutation rejects before publication",false,core.provider.change_permanent(npc,"strength",maxi(1,int(original.permanent)-1)).ok)
	check("rejected NPC permanent request changes no attribute",original,core.actors.attribute_projection(scope,npc,"strength"))
	var mana_before: int = core.actors.vital_projection(scope,npc).current.magicka
	var context: Dictionary = core.casting.world.context()
	var aim := {"origin":context.poses[npc].eye,"direction":Vector3.FORWARD}
	check("NPC positive masking sources ready",true,npc_selection(npc,"attribute-npc-mask",aim).ok)
	check("NPC positive masking cast starts",true,attempt_cast(npc).ok)
	check("NPC positive masking sources publish",true,tick(200).ok)
	check("NPC masking cast recovery settles",true,tick(100).ok)
	context = core.casting.world.context(); aim = {"origin":context.poses[npc].eye,"direction":Vector3.FORWARD}
	check("masked NPC penalties ready",true,npc_selection(npc,"attribute-npc-masked-loss",aim).ok)
	check("masked NPC penalties start",true,attempt_cast(npc).ok)
	check("masked NPC penalties settle without technical failure",true,tick(200).ok)
	observations.npc_mask = {"last":core.casting.last_result.duplicate(true),"casts":core.casting._casts.duplicate(true),"outcomes":outcomes.duplicate(true),"damage":core.timed_effects.attribute_damage._states.get(npc,{}).duplicate(true),"timed":core.timed_effects._states.get(npc,{}).duplicate(true),"vitals":core.actors.vital_projection(scope,npc)}
	check("future unsupported NPC depletion adds zero second penalty",0,int(outcomes.back().actual))
	check("unmasked future rule retains only supported first penalty",["strength"],core.timed_effects.attribute_damage._states.get(npc,{}).values().map(func(r: Dictionary): return r.attribute))
	check("rejected candidate would still have positive current Endurance",true,int(core.actors.attribute_projection(scope,npc,"endurance").raw)-1000 > 0)
	var cleanup := {"session":scope,"actor":npc,"operation":"npc-mask-cleanup","ids":core.timed_effects._states.get(npc,{}).keys()+core.timed_effects.attribute_damage._states.get(npc,{}).keys()}
	check("supported cleanup removes only test masking sources",true,core.timed_effects.remove_contributions(core.provider,cleanup).ok)
	check("mask cleanup releases current assigned result",true,core.timed_effects.release_removal(core.provider,cleanup).ok)
	check("NPC source cleanup leaves no unsupported pending work",true,core.timed_effects.capture_ready())
	check("NPC masked-loss recovery settles",true,tick(100).ok)
	context = core.casting.world.context(); aim = {"origin":context.poses[npc].eye,"direction":Vector3.FORWARD}
	check("real NPC attribute self-drain readies",true,npc_selection(npc,"attribute-npc-drain",aim).ok)
	check("real NPC attribute self-drain starts",true,attempt_cast(npc).ok)
	check("real NPC attribute drain releases",true,tick(200).ok)
	check("real NPC has actual attributed penalty",int(original.live)-7,int(core.actors.attribute_projection(scope,npc,"strength").live))
	for i in 80:
		var advanced := tick(50)
		if not advanced.ok: observations.npc_failure = advanced; break
		if ai_starts.any(func(r: Dictionary): return r.spell == "attribute-npc-heal") and core.timed_effects.attribute_damage._states.get(npc,{}).is_empty() and not core.casting.casting(npc): break
	check("ordinary NPC chooses healable source repair",true,ai_starts.any(func(r: Dictionary): return r.spell == "attribute-npc-heal"))
	check("NPC repair restores its actual live attribute",original.live,core.actors.attribute_projection(scope,npc,"strength").live)
	check("NPC repair releases completed damage sources",{},core.timed_effects.attribute_damage._states.get(npc,{}))
	check("NPC real attribute actions pay magicka",true,int(core.actors.vital_projection(scope,npc).current.magicka) < mana_before)
	var count: int = ai_starts.size()
	for i in 6: check("repaired NPC interval settles",true,tick(50).ok)
	check("NPC does not recast repair without damage",count,ai_starts.size())
	var original_player: int = current_attribute("strength").live
	context = core.casting.world.context(); aim = {"origin":context.poses[npc].eye,"direction":(context.poses[core.player_actor].position-context.poses[npc].eye).normalized()}
	check("real NPC attribute projectile readies",true,npc_selection(npc,"attribute-npc-bolt",aim).ok)
	check("real NPC attribute projectile starts",true,attempt_cast(npc).ok)
	check("real NPC attribute projectile releases",true,tick(200).ok)
	check("real NPC attribute projectile impacts",true,tick(1000).ok)
	check("real impact lowers player attribute",original_player-7,int(current_attribute("strength").live))
	if penalties().is_empty(): observations.npc_outcomes = outcomes; return
	check("external persistent source retains original caster",npc,penalties()[0].source.caster)
	check("external persistent source retains original level",int(core.actors.magic_context(scope,npc,[]).level),int(penalties()[0].source.level))
	await cast_checked("attribute-dispel")
	var picker: Dictionary = core.health_effects.counter.choice_projection(scope,core.player_actor)
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	check("external persistent source dispels through stock picker",true,respond_attribute_choice(picker.choices[0].id).ok)
	check("external bundle consumes exactly one Dispel roll",draws+1,int(core.randomness.snapshot().sources.magic.logical_count))
	check("external Dispel removes actual penalty",0,loss())
	check("external Dispel recovery settles",true,tick(100).ok)
	observations.ai_starts = ai_starts.duplicate(true)
func paired_attributes() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	var npc: String = core.enemies.sensory_roster(scope)[0]
	var grants := []
	for spell in ["attribute-pair-drain","attribute-pair-bolt"]: grants.append({"spell":spell,"source":"attribute-transfer-fixture","protected":false})
	check("transfer fixture grants through real NPC book",true,core.magic.initialize_npc(core.provider,scope,npc,grants).ok)
	var baseline: Dictionary = core.actors.attribute_projection(scope,npc,"strength")
	var context: Dictionary = core.casting.world.context()
	var aim := {"origin":context.poses[npc].eye,"direction":Vector3.FORWARD}
	check("transfer receiver penalty readies",true,npc_selection(npc,"attribute-pair-drain",aim).ok)
	check("transfer receiver penalty starts",true,attempt_cast(npc).ok)
	check("transfer receiver penalty applies",true,tick(200).ok)
	check("transfer receiver has real repairable damage",int(baseline.live)-7,int(core.actors.attribute_projection(scope,npc,"strength").live))
	check("receiver setup recovery settles",true,tick(100).ok)
	await cast_checked("attribute-drain-a")
	var room: int = maxi(0,int(current_attribute("strength").permanent)-1-loss())
	context = core.casting.world.context(); aim = {"origin":context.poses[npc].eye,"direction":(context.poses[actor].position-context.poses[npc].eye).normalized()}
	check("distinct receiver transfer readies",true,npc_selection(npc,"attribute-pair-bolt",aim).ok)
	check("distinct receiver transfer starts",true,attempt_cast(npc).ok)
	check("distinct receiver transfer releases projectile",true,tick(200).ok)
	core.provider.lose_notice = true
	check("assigned pair consequence can lose acknowledgement",false,tick(1000).ok)
	var expected: Dictionary = core.timed_effects.attribute_damage._states.duplicate(true)
	var draws: Dictionary = core.randomness.snapshot()
	check("paired current consequence retries through stock handler",true,retry_attribute_timing())
	check("pair retry repeats neither loss nor repair",expected,core.timed_effects.attribute_damage._states)
	check("pair retry consumes no new magnitude/save",draws,core.randomness.snapshot())
	check("target reports only permitted new drain",room,int(outcomes.back().actual))
	check("matching caster repair stops at actual missing damage",7,int(outcomes.back().get("gain",-1)))
	check("distinct caster repair restores current attribute",baseline.live,core.actors.attribute_projection(scope,npc,"strength").live)
	check("distinct caster gets no healthy bonus",{},core.timed_effects.attribute_damage._states.get(npc,{}))
	check("target ordinary damage stops at its permanent floor",maxi(0,int(current_attribute("strength").permanent)-1),loss())
	check("paired completion releases assigned source work",true,core.timed_effects.attribute_damage._work.is_empty())
	check("paired cast recovery settles",true,tick(100).ok)
	context = core.casting.world.context(); aim = {"origin":context.poses[npc].eye,"direction":(context.poses[actor].position-context.poses[npc].eye).normalized()}
	check("floor transfer readies",true,npc_selection(npc,"attribute-pair-bolt",aim).ok)
	check("floor transfer starts",true,attempt_cast(npc).ok)
	check("floor transfer releases",true,tick(200).ok)
	check("floor transfer impacts",true,tick(1000).ok)
	check("no new target drain means no receiver repair",[0,0],[int(outcomes.back().actual),int(outcomes.back().get("gain",-1))])
	check("floor transfer recovery settles",true,tick(100).ok)
func attribute_limits() -> void:
	await cast_checked("attribute-numeric")
	check("large safe source records actual permitted damage",1000000000,loss("speed"))
	await cast_checked("attribute-masked-bonus")
	check("damage cannot hide an unsupported future positive total",[],effect_rows("fortify-speed"))
	check("rejected masked bonus preserves its independent penalty",1000000000,loss("speed"))
	var before: Dictionary = core.timed_effects.persistence.capture_state()
	await cast_checked("attribute-numeric")
	check("unsafe cumulative domain is ordinary zero addition",0,int(outcomes.back().actual))
	check("numeric limit preserves every current source and cursor",before,core.timed_effects.persistence.capture_state())
	check("numeric limit retains no invisible damage debt",1000000000,loss("speed"))
	check("numeric limit delivery settles and releases",true,core.timed_effects.capture_ready())
	selected_remove(penalties("speed").map(func(r: Dictionary): return r.id),"attribute-numeric-cleanup")
	for i in 16:
		if not await cast_checked("attribute-source-packet"): return
		check("current attribute packet count "+str(i+1),(i+1)*8,penalties("speed").size())
	check("actual current source set reaches declared bound",128,penalties("speed").size())
	before = core.timed_effects.persistence.capture_state()
	await cast_checked("attribute-review")
	check("paid source129 returns ordinary zero effect",0,int(outcomes.back().actual))
	check("source limit preserves bounded current facts and cursor",before,core.timed_effects.persistence.capture_state())
	check("source limit keeps exactly128 current sources",128,penalties("speed").size())
	check("source129 releases all fulfilled processing work",true,core.timed_effects.capture_ready() and core.health_effects._pending.is_empty())
	await cast_checked("attribute-review-heal")
	check("actual paid repair remains available at source capacity",95,penalties("speed").size())
	check("repair at capacity removes exactly its eligible budget",285,loss("speed"))
	await cast_checked("attribute-review")
	check("released source space accepts a genuine new contribution",96,penalties("speed").size())
	check("new source after repair adds only actual damage",288,loss("speed"))
	check("bounded current source state remains native-valid",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)

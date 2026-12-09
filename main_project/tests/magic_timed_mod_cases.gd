extends "res://tests/magic_timed_cases.gd"
## Package/loose authoring review through the complete current startup and real owners.
const ALIAS := "review-mind"
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-timed-mod-v1"; return r
func install_timed() -> void:
	super.install_timed()
	var root: String = host.controller.mods.root.path_join("Mods/TimedReview")
	var package := manifest("timed-review.fixture")
	package.dependencies = [{"id":"timed.fixture","min":"1.0.0"}]
	package.capabilities = ["data.magic-definitions-v1","data.magic-timed-v1","data.magic-health-v1","data.magic-casting-v1","data.m2-scenario-v1","data.npc-archetypes-v1","data.npc-spellcasting-v1"]
	package.content = ["definitions.json","models.json","health.json","costs.json","scenario.json","actor.json","purposes.json"]
	var definitions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed_spells.json")).entries
	var models: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/timed.json")).entries
	var template: Dictionary = definitions.filter(func(e: Dictionary): return e.id == "fortify-intelligence")[0].value
	var model_template: Dictionary = models.filter(func(e: Dictionary): return e.id == "fortify-intelligence")[0].value
	var rows := []; var model_rows := []; var costs := []; var spells := []
	var aliases := [ALIAS,"review-others","review-chance","review-independent","review-long"]
	if stage == "domain": aliases.append("review-domain")
	for id: String in aliases:
		var definition := template.duplicate(true)
		definition.label = "Renamed mod fortification "+id; definition.variants = [id+".different-variant"]
		if id == "review-long": definition.label = "Long effect "+"caption ".repeat(45)
		if id == "review-chance": definition.components.append("chance")
		rows.append({"id":id,"value":definition})
		var model := model_template.duplicate(true)
		model.provenance = {"fixture":"Mod-added family alias, distinct identity/label/variant"}
		model.value.timing = "review-time"
		if id == "review-independent": model.value.stacking = "independent"
		if id == "review-long": model.value.attribute = "personality"
		if id == "review-domain": model.value.attribute = "strength"; model.value.cap_bonus = 1000000; model.value.stacking = "independent"
		if id == "review-others": model.value.recipients = "living-others"
		model_rows.append({"id":id,"value":model})
		var parts := {"magnitude":{"offset":0,"a":0,"b":0},"duration":{"offset":0,"a":0,"b":0}}
		if id == "review-chance": parts.chance = {"offset":0,"a":0,"b":0}
		costs.append({"id":id,"value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"restoration","components":parts,"fixed":0},"provenance":{"fixture":"Explicit low-cost authoring, real minimum payment"}}})
	model_rows.append({"id":"review-time","value":{"schema":"magic-timed-v1","kind":"timing","value":{"clock":"calendar","alignment":"relative","unit_ms":10000,"simulated":"advance"},"provenance":{"fixture":"Distinct mod-defined timing identity"}}})
	spells.append(authored("review-double","self","magic",[review_component(ALIAS,5,3),review_component(ALIAS,11,4)]))
	for spec in [["review-good-buff",ALIAS,4,3],["review-other-buff",ALIAS,2,3],["review-independent-buff","review-independent",1,3],["review-zero-chance","review-chance",9,3],["review-other-only","review-others",9,3],["review-zero-duration",ALIAS,9,0],["review-zero-power",ALIAS,0,3]]:
		var c := review_component(spec[1],spec[2],spec[3])
		if spec[1] == "review-chance": c.settings.chance = {"base":0,"plus":0,"per_level":1}
		spells.append(authored(spec[0],"self","magic",[c]))
	var damage_defs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries
	var damage: Dictionary = damage_defs.filter(func(e: Dictionary): return e.id == "lesser-damage-health")[0].value.duplicate(true)
	damage.targets = ["self"]; damage.variants = ["review-price.default"]; damage.classic = []
	rows.append({"id":"review-price","value":damage})
	costs.append({"id":"review-price","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"destruction","components":{"magnitude":{"offset":0,"a":0,"b":0}},"fixed":0},"provenance":{"fixture":"Explicit mod damage price"}}})
	write(root.path_join("health.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"add","entries":[{"id":"review-price","value":{"schema":"magic-health-v1","kind":"effect","value":{"action":"damage","school":"destruction","recipients":"living-self","save_modifier":0},"provenance":{"fixture":"Mixed spell with no useful buff and a harmful price"}}}]}))
	spells.append(authored("review-priced-buff","self","magic",[review_component(ALIAS,0,3),component("review-price",1)]))
	var long_spell := authored("review-long-labels","self","magic",[review_component("review-long",1,12)])
	long_spell.value.name = "Long mod spell "+"caption ".repeat(45)
	spells.append(long_spell)
	if stage == "domain":
		var effects := []
		for i in 16: effects.append(review_component("review-domain",1000000,12))
		spells.append(authored("review-domain-spell","self","magic",effects))
	rows.append_array(spells)
	# Reversed definitions/order and non-stock labels/variants must not select identities.
	rows.reverse()
	write(root.path_join("definitions.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":rows}))
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":model_rows}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Mods/Timed/scenario.json"))).entries[0].value.magic.grants
	for spell: Dictionary in spells: grants.append({"spell":spell.id,"source":"timed-mod-review","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	var assigned := ["review-good-buff","review-other-buff","review-independent-buff","review-zero-chance","review-other-only","review-zero-duration","review-zero-power","review-priced-buff"]
	write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":assigned}}}]}))
	var purposes := []
	for id: String in assigned: purposes.append({"id":id,"value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"buff-self","provenance":{"fixture":"Assigned mod spell utility"}}})
	write(root.path_join("purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":purposes}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	var loose: Dictionary = model_rows[0].duplicate(true)
	loose.value.value.warning_units = 2
	if stage == "invalid": loose.value.value.timing = "missing-review-time"
	write(host.controller.mods.root.path_join("Overrides/timed-review.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[loose]}))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "timed-review.fixture" and e.enabled): host.controller.mods.edit("timed-review.fixture","toggle")
func review_component(effect: String, power: int, units: int) -> Dictionary:
	var c := timed_component(effect,power,units); c.variant = effect+".different-variant"; return c
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("actual mod-added timed definitions publish",stage != "invalid",host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.publication_failure = host.controller.prepared_content
		if stage == "invalid": check("invalid loose reference rejects complete candidate",true,str(host.controller.prepared_content).contains("Required timed clock profile absent"))
		return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved)
	core.casting.started.connect(started)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await review_reader()
	else:
		select_control("Explore Privateer's Hold"); await wait_entry(); await frames(3)
		check("ordinary modded PH enters",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message}; return result()
		hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
		if stage == "domain": await domain_checks()
		else: await review_checks()
	core.gates.release(hold,"casting-test"); hold = 0
	if core.snapshot().ready: await return_title()
	return result()
func review_checks() -> void:
	var scope: String = core.snapshot().session; var actor: String = core.player_actor
	var npc: String = core.enemies.sensory_roster(scope)[0]
	check("loose model overrides package",2,core.timed_effects.model(ALIAS).value.warning_units)
	check("loose provenance reaches actual owner","@loose",core.magic.definitions.query("magic.timed","profiles",ALIAS).record.winner.provider)
	var before: int = live("intelligence")
	if DisplayServer.get_name() != "headless":
		refill(); shell.focus_changed(true)
		await press(KEY_F); shell.deliver_input()
		check("stock selector opens for mod-added spells",true,shell.spellbook_view.active())
		if not shell.spellbook_view.active(): return
		var intent: Dictionary = selection(actor,"review-double")
		shell.spellbook_view.highlight(intent.entry)
		shell.spellbook_view.activate("sort"); shell.spellbook_view.activate("sort")
		check("sorting keeps the captured mod spell identity",intent.entry,shell.spellbook_view.intent.entry)
		await frames(2); await shot("timed-mod-spellbook")
		shell.spellbook_view.activate("ready"); await frames(2)
		check("stock Ready starts the real mod spell",true,core.casting.casting(actor))
		check("stock mod payload releases",true,tick(200).ok)
		check("stock mod cast recovers",true,tick(100).ok)
	else:
		if not await cast_checked("review-double"): return
	check("two authored entries retain independent accepted bonuses",before+16,live("intelligence"))
	check("two repeated effect entries retain distinct contributions",2,effect_rows(ALIAS).size())
	observations.repeated_sources = effect_rows(ALIAS).duplicate(true)
	var first: Array = effect_rows(ALIAS).duplicate(true)
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	if not await cast_checked("review-double"): return
	check("compatible recast preserves each component bonus",before+16,live("intelligence"))
	check("compatible recast does not reroll either component",draws,int(core.randomness.snapshot().sources.magic.logical_count))
	var repeated := effect_rows(ALIAS)
	check("compatible recast keeps exactly its two contributions",2,repeated.size())
	for old: Dictionary in first:
		var current: Dictionary = core.timed_effects._states[actor].get(old.id,{})
		check("component keeps its power "+old.id,old.power,current.get("power"))
		check("component keeps its index "+old.id,old.component,current.get("component"))
		check("component extends its own units "+old.id,int(old.expires_ms)+(30000 if int(old.component) == 0 else 40000),int(current.get("expires_ms",0)))
	await frames(2); await shot("timed-mod-two-components")
	if DisplayServer.get_name() != "headless":
		shell.vitals_view.open_details(); await frames(2); await shot("timed-mod-component-details"); shell.vitals_view.close_details()
	if not await cast_checked("review-long-labels"): return
	var disclosed: Dictionary = core.disclosed_effects(scope,actor)
	check("long mod labels preserve a valid whole HUD projection",true,preload("res://scripts/char/vitals_view.gd").groups_valid(disclosed))
	check("long names do not hide other timed components",3,disclosed.get("groups",[]).size())
	check("full authored spell name remains intact",true,core.magic.definition("review-long-labels").spell.name.length() > 256)
	check("full authored effect label remains intact",true,core.magic.definitions.query(Magic.DOMAIN,"catalog","review-long").record.value.label.length() > 256)
	check("compact labels stay in the published HUD domain",true,disclosed.get("groups",[]).all(func(g: Dictionary): return g.label.length() <= 256 and g.components.all(func(c: Dictionary): return c.label.length() <= 256)))
	if DisplayServer.get_name() != "headless":
		shell.vitals_view.open_details(); await frames(2)
		var bar: VScrollBar = shell.vitals_view._details_scroll.get_v_scroll_bar()
		check("long-caption details remain scrollable",true,bar.max_value > bar.page)
		shell.vitals_view._details_scroll.scroll_vertical = int(bar.max_value)
		await frames(2); await shot("timed-mod-long-label-details"); shell.vitals_view.close_details()
	var ticket: int = core.magic.definitions.content_ticket()
	check("active content rejects profile edits",false,host.controller.mods.edit("timed-review.fixture","toggle").ok)
	check("locked edit preserves current publication",ticket,core.magic.definitions.content_ticket())
	for spell in ["review-zero-chance","review-other-only","review-zero-duration","review-zero-power","review-priced-buff"]:
		var settings: Dictionary = core.magic.definition(spell).spell
		var random: Dictionary = core.randomness.snapshot()
		check("actual enemy utility excludes impossible "+spell,false,core.health_effects.ai_useful(scope,npc,npc,settings,{"purpose":"buff-self"}).useful)
		check("utility remains pure "+spell,random,core.randomness.snapshot())
	var context: Dictionary = core.casting.world.context()
	var aim := {"origin":context.poses[npc].eye,"direction":context.poses[npc].forward}
	var selected: Dictionary = npc_selection(npc,"review-good-buff",aim)
	observations.npc_ready = selected
	check("shared NPC hook accepts the mod alias",true,selected.ok)
	check("shared NPC cast is deliberately requested",true,attempt_cast(npc).ok)
	check("shared mod payload settles",true,tick(300).ok)
	check("mod alias reaches NPC CHAR",true,core.timed_effects._states.get(npc,{}).values().any(func(r: Dictionary): return r.effect == ALIAS))
	var binding: Dictionary = core.enemy_spells._bindings[npc]
	var candidates: Dictionary = core.enemy_spells._candidates(npc,binding,core.enemy_spells._policy(binding.policy).value)
	observations.candidates = candidates
	var ids: Array = candidates.get("candidates",[]).map(func(c: Dictionary): return c.selection.spell)
	check("compatible source refresh waits while another authored source is useful",false,ids.has("review-good-buff"))
	check("actual AI preserves usefulness of another learned source",true,ids.has("review-other-buff"))
	check("actual AI filters impossible timed spells",false,ids.any(func(id: String): return id in ["review-zero-chance","review-other-only","review-zero-duration","review-zero-power","review-priced-buff"]))
	check("independent policy readiness",true,npc_selection(npc,"review-independent-buff",aim).ok)
	check("independent policy deliberate request",true,attempt_cast(npc).ok)
	check("independent policy actual release",true,tick(300).ok)
	candidates = core.enemy_spells._candidates(npc,binding,core.enemy_spells._policy(binding.policy).value)
	check("independent stacking remains useful below the live cap",true,candidates.get("candidates",[]).any(func(c: Dictionary): return c.selection.spell == "review-independent-buff"))
	if stage == "basic":
		var query_started := Time.get_ticks_usec(); var builds: int = host.controller.providers.magic_data.builds
		var random: Dictionary = core.randomness.snapshot(); var current := review_facts()
		for i in 100: core.enemy_spells._candidates(npc,binding,core.enemy_spells._policy(binding.policy).value)
		observations.point_queries = {"count":100,"elapsed_usec":Time.get_ticks_usec()-query_started,"index_builds":host.controller.providers.magic_data.builds,"composition":"Complete adapters/classic catalog; actual caster with eight mod-assigned spells and two active sources"}
		check("source-aware candidate queries reuse DATA indexes",builds,host.controller.providers.magic_data.builds)
		check("source-aware candidate queries consume no RNG",random,core.randomness.snapshot())
		check("source-aware candidate queries change no actor/effect facts",current,review_facts())
	if stage == "native": await review_writer()
	else:
		selected_remove([effect_rows(ALIAS)[0].id],"review-one-component")
		check("selective removal preserves the other authored component",before+11,live("intelligence"))
		await until_expiry()
		check("mod source expiry restores actual Intelligence",before,live("intelligence"))
func domain_checks() -> void:
	refill()
	check("bounded high-value mod spell admits",true,begin_spell("review-domain-spell").ok)
	var step := tick(200)
	observations.domain_release = step
	check("unsupported derived capacity is an ordinary component outcome",true,step.ok)
	check("safe source contributions remain applied",15,effect_rows("review-domain").size())
	check("unsupported source creates no pending publication",true,core.timed_effects.capture_ready())
	check("unsupported source creates no paid recovery dead end",false,core.gates.blocked("save"))
	check("native resumption domain also protects derived fatigue",false,core.actors.magic_modifiers.validate_native_domain(core.actors._actors[core.player_actor].record,[{"kind":"attribute","target":"strength","value":16000000},{"kind":"cap","target":"strength","value":16000000}]))
	if not step.ok: return
	check("high-value cast recovery finishes",true,tick(100).ok)
	check("domain rejection is explicit",true,resolutions.any(func(r: Dictionary): return r.kind == "modifier-domain"))
	selected_remove(effect_rows("review-domain").map(func(r: Dictionary): return r.id),"remove-domain-sources")
	check("large source removal restores Strength",50,live("strength"))
func review_facts() -> Dictionary:
	var facts := current_timed_facts()
	facts.intelligence = core.actors.attribute_projection(core.snapshot().session,core.player_actor,"intelligence")
	var npc: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	facts.npc = {"intelligence":core.actors.attribute_projection(core.snapshot().session,npc,"intelligence"),"vitals":core.actors.vital_projection(core.snapshot().session,npc).current}
	return facts
func review_writer() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var expected := review_facts()
	var invalid: Dictionary = expected.effects.duplicate(true); invalid.schema = "magic-timed-native-v1"
	check("ambiguous old source format is explicitly rejected",false,core.timed_effects.persistence.save_validate(invalid).ok)
	invalid = expected.effects.duplicate(true); invalid.states[core.player_actor].values()[0].erase("component")
	check("native requires captured component identity",false,core.timed_effects.persistence.save_validate(invalid).ok)
	check("rejected native checks mutate no current state",expected,review_facts())
	var slot := await save_named("Timed mod component sources")
	check("mod-added repeated component snapshot commits",true,not slot.is_empty())
	if slot.is_empty(): observations.save_failure = {"message":shell.message,"terminal":observations.get("save-Timed mod component sources",{})}; return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	var starts := ai_starts.size(); var applied := outcomes.size()
	_native_origin = core.snapshot().session; _pause_native = true
	await load_slot(slot)
	check("mod-added sources restore through actual native entry",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("native restores exact mod sources/values/pools/practice",expected,review_facts())
	check("native restore starts no new cast",starts,ai_starts.size())
	check("native restore reapplies no component",applied,outcomes.size())
	expected.identity = slot
	write(sandbox.path_join("timed-mod-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
	await until_expiry()
	check("restored mod sources all expire",{},core.timed_effects._states)
func review_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("timed-mod-native-expected.json")))
	check("fresh reader receives native review facts",true,decoded.ok)
	if not decoded.ok: return
	var expected: Dictionary = decoded.value
	_native_origin = ""; _pause_native = true
	await load_slot(expected.identity)
	check("fresh process loads the mod source configuration",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	expected.erase("identity")
	check("fresh process restores exact sources and actual actor values",expected,review_facts())
	check("fresh process creates no synthetic cast",[],ai_starts)
	check("fresh process creates no synthetic application",[],outcomes)
	var rows := effect_rows(ALIAS)
	check("both captured repeated components survive",2,rows.size())
	var old: Array = rows.duplicate(true)
	# The debug pool supplier is deliberately absent from native composition.
	# Captured real magicka already covers this ordinary paid recast.
	var begun: Dictionary = begin_spell("review-double")
	check("loaded spell uses real captured affordability",true,begun.ok)
	if begun.ok:
		check("loaded component recast releases",true,tick(200).ok)
		check("loaded component recast recovers",true,tick(100).ok)
		check("loaded matching components remain two",2,effect_rows(ALIAS).size())
		for row: Dictionary in old:
			var current: Dictionary = core.timed_effects._states[core.player_actor].get(row.id,{})
			check("loaded component extends its original source "+row.id,int(row.expires_ms)+(30000 if int(row.component) == 0 else 40000),int(current.get("expires_ms",0)))
	selected_remove([old[0].id],"review-loaded-component")
	check("native source removal leaves its sibling",1,effect_rows(ALIAS).size())
	await until_expiry()
	check("fresh-process mod sources finish normally",{},core.timed_effects._states)

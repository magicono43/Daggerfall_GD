extends "res://tests/magic_health_cases.gd"
## Installed DATA/media package and captured loose override; real spell owners.
const ReviewMedia = preload("res://tests/replacement_fixture.gd")
var _review_root := ""
var _catalog := {}
var _scenario := {}
var _loose := {}
func configure(h: Control) -> void:
	super.configure(h)
	var isolated := preload("res://scripts/ui/spellbook_views.gd").new()
	check("reserved stock view ID cannot silently ignore a factory","reserved_provider",isolated.stage("stock.spellbook-v1","1.0.0",book_factory.create).get("kind",""))
	check("explicit package-attested view stages",true,host.controller.providers.spellbook_views.stage("magic.review","1.0.0",book_factory.create).ok)
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-mod-support-v1"; return r
func envelope(domain: String, path: String, operation: String, entries: Array) -> Dictionary:
	return {"domain":domain,"path":path,"operation":operation,"entries":entries}
func set_grants(ids: Array) -> void:
	var grants := []
	for id: String in ids: grants.append({"spell":id,"source":"explicit-mod-review","protected":false})
	_scenario = envelope("session.scenarios","catalog","patch",[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}])
	write(_review_root.path_join("scenario.json"),JSON.stringify(_scenario))
func classic_record(id: String, effect_type: int) -> Dictionary:
	var bytes := PackedByteArray(); bytes.resize(89)
	bytes[0] = effect_type; bytes[1] = 1; bytes[2] = 255; bytes[3] = 255; bytes[4] = 255; bytes[5] = 255
	if effect_type == 91: bytes[0] = 89; bytes[4] = 91 # Valid prefix cannot become a reduced usable spell.
	bytes[6] = 4; bytes[7] = 0; bytes[23] = 100; bytes[25] = 1
	bytes[32] = 9; bytes[33] = 9; bytes[36] = 1
	var text := id.to_ascii_buffer()
	for i in mini(24,text.size()): bytes[47+i] = text[i]
	var read: Dictionary = preload("res://scripts/data/item_spell_formats.gd").decode("spells-std-v1",bytes,"controlled://magic-mod-review")
	var data: Dictionary = read.records["0"]; data.erase("kind")
	return {"id":id,"value":Magic.Inputs.value("spell_source",data,["spell:0"])}
func install() -> void:
	_review_root = host.controller.mods.root.path_join("Mods/MagicReview")
	var package := manifest("magic.review")
	package.content = ["catalog.json","sources.json","costs.json","health.json","casting.json","scenario.json","profile.json","exports.json"]
	package.capabilities = ["data.magic-definitions-v1","data.item-spell-inputs-v1","data.magic-casting-v1","data.magic-health-v1","data.m2-scenario-v1","data.spellbook-profile-v1","data.media-v1"]
	write(_review_root.path_join("mod.json"),JSON.stringify(package))
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries.filter(func(e: Dictionary): return e.id == "lesser-heal-health")[0].value
	base.label = "A deliberately long modded restoration effect label that must wrap inside the authored Details panel"
	base.components = ["magnitude","chance"]; base.variants = ["mod-mend.default"]; base.classic = [{"type":89,"subtype":1,"variant":"mod-mend.default"}]
	var effect := component("mod-mend",8); effect.settings["chance"] = {"base":100,"plus":0,"per_level":1}
	var spell := authored("mod-native-mend","self","magic",[effect]); spell.value.name = "Package Mend"
	_catalog = envelope(Magic.DOMAIN,"catalog","add",[{"id":"mod-mend","value":base},spell])
	write(_review_root.path_join("catalog.json"),JSON.stringify(_catalog))
	write(_review_root.path_join("sources.json"),JSON.stringify(envelope(Magic.Inputs.DOMAIN,"catalog","add",[classic_record("mod-classic-mend",89),classic_record("mod-unsupported",91)])))
	var coefficients := {"offset":0,"a":0,"b":0}
	write(_review_root.path_join("costs.json"),JSON.stringify(envelope("magic.casting","profiles","add",[{"id":"mod-mend","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"restoration","components":{"magnitude":coefficients,"chance":coefficients},"fixed":0},"provenance":{"fixture":"Explicit mod cost model"}}}])))
	write(_review_root.path_join("health.json"),JSON.stringify(envelope("magic.health","profiles","add",[{"id":"mod-mend","value":{"schema":"magic-health-v1","kind":"effect","value":{"action":"heal","school":"restoration","recipients":"living-self","save_modifier":0},"provenance":{"fixture":"Explicit mod family alias"}}}])))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries[0].value.value
	policy.minimum = 7; policy.timing.player = {"windup_ms":70,"recovery_ms":30}
	policy.spells["mod-native-mend"] = {"automatic":true,"npc_mode":"positive"}
	policy.enemies["dungeon-rat"] = {"mode":"full","spells":{"mod-native-mend":"free"}}
	var image := Image.create(640,400,false,Image.FORMAT_RGBA8); image.fill(Color("773fb0")); image.save_png(_review_root.path_join("hand.png"))
	policy.hands.magic.images = []
	for i in 6: policy.hands.magic.images.append({"provider":"magic.review","key":"hand"})
	write(_review_root.path_join("exports.json"),JSON.stringify(ReviewMedia.envelope("exports","add",[ReviewMedia.export_entry("hand","hand.png")])))
	write(_review_root.path_join("casting.json"),JSON.stringify(envelope("magic.casting","profiles","patch",[{"id":"default","value":{"value":policy}}])))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/spellbook.json")).entries[0].value
	profile.view = "magic.review"; profile.fields.details[2] = 70; profile.labels.ready = "Invoke"; profile.sorts = ["name","manual","cost"]
	write(_review_root.path_join("profile.json"),JSON.stringify(envelope("ui.spellbook","profiles","patch",[{"id":"default","value":profile}])))
	set_grants(["mod-native-mend","starter-fire-dart"] if stage == "repro" else ["mod-classic-mend","mod-native-mend","starter-fire-dart"])
	var loose_effect := effect.duplicate(true); loose_effect.settings.magnitude.base_min = 17; loose_effect.settings.magnitude.base_max = 17
	_loose = envelope(Magic.DOMAIN,"catalog","patch",[{"id":"mod-native-mend","value":{"name":"Loose Mend","effects":[loose_effect]}}])
	write(host.controller.mods.root.path_join("Overrides/mend.json"),JSON.stringify(_loose))
	write(sandbox.path_join("captured-loose-input.json"),JSON.stringify(_loose))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "magic.review" and e.enabled): host.controller.mods.edit("magic.review","toggle")
func candidates() -> void:
	var collision := _catalog.duplicate(true); var duplicate: Dictionary = collision.entries[1].duplicate(true); duplicate.id = "mod-classic-mend"; collision.entries.append(duplicate)
	write(_review_root.path_join("catalog.json"),JSON.stringify(collision)); host.controller.mods.rescan(); host.controller.check_content()
	check("native/classic source ID collision rejects atomically",false,host.controller.prepared_content.ok)
	check("collision installs no MAGIC index",true,host.controller.providers.magic_data._index.is_empty())
	observations.collision_issues = host.controller.prepared_content.get("issues",[])
	write(_review_root.path_join("catalog.json"),JSON.stringify(_catalog))
	set_grants(["mod-unsupported"]); host.controller.mods.rescan(); host.controller.check_content()
	check("required unsupported conversion rejects before menu",false,host.controller.prepared_content.ok)
	check("unsupported required grant installs no MAGIC index",true,host.controller.providers.magic_data._index.is_empty())
	observations.unsupported_issues = host.controller.prepared_content.get("issues",[])
	set_grants(["mod-classic-mend","mod-native-mend","starter-fire-dart"]); host.controller.mods.rescan(); host.controller.check_content()
	check("supported classic and native grants publish together",true,host.controller.prepared_content.ok)
	observations.classic_grant_issues = host.controller.prepared_content.get("issues",[])
	if stage == "repro":
		set_grants(["mod-native-mend","starter-fire-dart"]); host.controller.mods.rescan(); host.controller.check_content()
func run(h: Control, input: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = input.sandbox; stage = input.stage
	install(); host.controller.select_folder(input.classic_source)
	check("complete composition with installed review package validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	if stage != "native-reader": candidates()
	if not host.controller.prepared_content.ok: return result()
	observations.preparation = host.controller.providers.definitions.timings.duplicate(true)
	check("reference-only candidate query is unavailable after finish",false,host.controller.providers.magic_data.validate_candidate_spell(host.controller.providers.magic_data._ticket,"mod-native-mend").ok)
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await real_cold_reader(); core.gates.release(hold,"casting-test"); await return_title(); return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
	check("actual modded PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	var actor: String = core.player_actor
	var read: Dictionary = core.magic.definition("mod-native-mend")
	check("captured loose spell name wins","Loose Mend",read.spell.name)
	check("captured loose magnitude wins",17,read.spell.effects[0].settings.magnitude.base_min)
	check("new alias uses the real family",false,read.controlled)
	check("new alias cost reaches current quote",7,core.magic.current_quote(selection(actor,"mod-native-mend")).cost)
	var builds: int = host.controller.providers.magic_data.builds; var started := Time.get_ticks_usec()
	for i in 1000: core.magic.definition("mod-native-mend")
	observations.point_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started,"index_builds":host.controller.providers.magic_data.builds}
	check("point reads do not rebuild the candidate index",builds,host.controller.providers.magic_data.builds)
	var changed := _loose.duplicate(true); changed.entries[0].value.name = "Uncaptured edit"
	write(host.controller.mods.root.path_join("Overrides/mend.json"),JSON.stringify(changed))
	check("locked content does not adopt edited loose bytes","Loose Mend",core.magic.definition("mod-native-mend").spell.name)
	write(host.controller.mods.root.path_join("Overrides/mend.json"),JSON.stringify(_loose))
	check("wounded state setup",true,set_pool(actor,"health",20).ok)
	await press(KEY_F)
	var view: Control = shell.spellbook_view
	check("stock selector opens",true,view.active())
	check("registered whole-view replacement is selected","magic.review",view.get_meta("provider"))
	var selected := selection(actor,"mod-native-mend"); view.highlight(selected.entry)
	await frames(3)
	check("legacy readiness caption remains metadata","Invoke",view.phrase("labels","ready"))
	check("stock view has no tacked-on Ready button",false,view.buttons.has("ready"))
	check("targeted Details geometry reaches stock control",70,int(view._details.size.x))
	check("Details content fits authored width",true,view._details.get_child(0).size.x <= view._details.size.x)
	var caption: Label = view._effect_buttons[0].get_child(0)
	check("compact effect caption is bounded to its panel",true,caption.max_lines_visible == 2 and caption.size.x <= view._details.size.x)
	view.inspect_effect(0); await frames(2)
	var description: ScrollContainer = view._popup.get_meta("scroll")
	check("full mod effect label remains in details",true,view._popup.get_meta("text").contains(view._effect_buttons[0].tooltip_text))
	check("long mod description has real vertical scrolling",true,description.get_v_scroll_bar().max_value > description.get_v_scroll_bar().page)
	view.back()
	check("available spell has no stale unavailable-readiness hint",false,view.notice_text().contains("unavailable"))
	observations.details = {"viewport":view._details.size,"content":view._details.get_child(0).size,"minimum":view._details.get_child(0).get_combined_minimum_size()}
	view.activate("sort"); check("custom sort sequence is consumed","cost",view.sort_mode)
	check("sorting preserves exact selected identity",selected.entry,view.selected)
	view.activate("down"); check("manual reorder preserves captured identity",true,core.magic.validate(selected).ok)
	await shot("modded-spellbook")
	view._details.scroll_vertical = int(view._details.get_v_scroll_bar().max_value)
	await frames(2); await shot("modded-details-end")
	var before: int = mana(); view.activate("ready"); await frames(2)
	check("actual Ready closes selector",false,view.active())
	check("authored windup reaches MAGIC",70000000,core.casting._casts.get(actor,{}).get("windup_ns",-1))
	check("partial modded windup advances",true,tick(35).ok)
	if DisplayServer.get_name() != "headless":
		await frames(2)
		check("package hand texture reaches actual AV",640,shell.first_person_visuals.casting_hands._texture.get_width())
		check("hand diagnostics identify the actual mod artwork","magic.review",shell.first_person_visuals.casting_hands.diagnostic.provenance.provider)
		await shot("modded-hands")
	check("windup is unpaid",before,mana())
	check("modded release completes",true,tick(35).ok)
	check("actual heal uses loose magnitude",37,health())
	check("actual payment uses modded quote",before-7,mana())
	check("modded recovery completes",true,tick(30).ok)
	if stage != "repro":
		refill(); check("converted source wound setup",true,set_pool(actor,"health",20).ok)
		check("converted source starts through real casting",true,begin_spell("mod-classic-mend").ok)
		check("converted source releases",true,tick(70).ok)
		check("converted source applies complete actual settings",29,health())
		check("converted recovery",true,tick(30).ok)
		var rats: Array = core.enemies.sensory_roster(core.snapshot().session).filter(func(id: String): return core.actors.magic_context(core.snapshot().session,id,[]).template == "dungeon-rat")
		check("real matching NPC template is present",true,not rats.is_empty())
		if not rats.is_empty():
			var npc: String = rats[0]; var scope: String = core.snapshot().session
			check("explicit NPC mod grant",true,core.magic.initialize_npc(core.provider,scope,npc,[{"spell":"mod-native-mend","source":"explicit-mod-npc","protected":false}]).ok)
			check("NPC wound setup",true,set_pool(npc,"health",1).ok)
			var context: Dictionary = core.casting.world.context()
			check("actual NPC modded readiness",true,npc_selection(npc,"mod-native-mend",{"origin":context.poses[npc].eye,"direction":Vector3.FORWARD}).ok)
			check("actual NPC modded cast starts",true,attempt_cast(npc).ok)
			check("actual NPC modded release completes",true,tick(200).ok)
			check("NPC uses actual modded effect",true,core.actors.vital_projection(scope,npc).current.health > 1)
			check("NPC configured free release has no debit",0,core.actors.vital_projection(scope,npc).current.magicka)
			check("explicit NPC grant released",true,core.magic.release_npc(core.provider,scope,npc).ok)
	if stage == "native": await real_native_checks(70)
	observations.effects = outcomes.duplicate(true)
	core.gates.release(hold,"casting-test"); await return_title(); return result()

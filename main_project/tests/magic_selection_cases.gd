extends "res://tests/ph_character_sheet_cases.gd"
## Real publication and ordinary PH entry. Populated stages explicitly install
## controlled definitions/providers; none executes an effect or changes stock grants.
const Magic = preload("res://scripts/magic/definitions.gd")
var controlled_provider := RefCounted.new()
var book_factory := BookFactory.new()
var fixture_records := []
var _magic_path := ""
func configure(h: Control) -> void:
	host = h; shell = h.session_shell; core = shell.core; sandbox = h.fixture.sandbox; stage = h.fixture.stage
	if stage == "preview": return
	# Stage before startup can auto-prepare from a saved classic-path preference.
	check("controlled provider explicitly staged",true,host.controller.providers.magic_data.stage_provider("magic.fixture","1.0.0",controlled_provider,true).ok)
	check("package-attested whole view staged",true,host.controller.providers.spellbook_views.stage("magic.fixture","1.0.0",book_factory.create).ok)
func pointer(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	# Control global rects are viewport-local; do not inverse-transform them a
	# second time through the physical window/stretch coordinates.
	var motion := InputEventMouseMotion.new(); motion.position = point; host.get_viewport().push_input(motion,true)
	await frames(2)
	var event := InputEventMouseButton.new(); event.button_index = button; event.position = point; event.pressed = true
	host.get_viewport().push_input(event,true); await frames(2)
	event.pressed = false; host.get_viewport().push_input(event,true); await frames(2)
func double_click_selected(view: Control) -> void:
	await frames(2) # ItemList resolves item rectangles and scroll after rebuilding.
	var indexes: PackedInt32Array = view._list.get_selected_items()
	if indexes.is_empty(): return
	var local_point: Vector2 = view._list.get_item_rect(indexes[0]).get_center()
	local_point.y -= view._list.get_v_scroll_bar().value # get_item_rect is in content coordinates.
	var point: Vector2 = view._list.get_global_transform()*local_point
	observations.double_click_geometry = {"index":indexes[0],"local":local_point,"point":point,"native_item":view._list.get_item_at_position(local_point,true),"intent":view.intent.spell}
	var motion := InputEventMouseMotion.new(); motion.position = point; host.get_viewport().push_input(motion,true); await frames(2)
	var event := InputEventMouseButton.new(); event.position = point; event.button_index = MOUSE_BUTTON_LEFT; event.double_click = true; event.pressed = true
	host.get_viewport().push_input(event,true); await frames(2)
	event.pressed = false; host.get_viewport().push_input(event,true); await frames(2)
class BookFactory:
	extends RefCounted
	var fail_next := false
	func create() -> Control:
		if fail_next: return null
		var book := preload("res://scripts/ui/spellbook_view.gd").new(); book.set_meta("controlled_factory",true); return book
class ReviewEntry:
	extends "res://scripts/session/m2_entry_provider.gd"
	func initialize(ticket: Dictionary, prepared: Dictionary) -> Dictionary:
		var grants := []
		for i in 24: grants.append({"spell":"review-%02d" % i,"source":"disposable-review","protected":i == 0})
		var checked: Dictionary = lifecycle().magic.initialize(self,ticket,prepared.scenario.actor.actor,grants)
		return super.initialize(ticket,prepared) if checked.ok else checked
class IntentConsumer:
	extends RefCounted
	var intent := {} # Last observation only; controlled diagnostic, never SAVE.
	func selection_intent(value: Dictionary) -> Dictionary:
		intent = value.duplicate(true); return {"captured":true}
func install_review() -> void:
	var root: String = host.controller.mods.root
	var package := manifest("magic.fixture"); package.content = ["magic.json","profile.json","sources.json"]; package.capabilities = ["data.magic-definitions-v1","data.spellbook-profile-v1","data.item-spell-inputs-v1"]
	write(root.path_join("Mods/Magic/mod.json"),JSON.stringify(package))
	if stage == "mod":
		package.content.append_array(["exports.json","targets.json","book-text.csv"])
		package.capabilities.append_array(["data.media-v1","text-catalog-v1"])
		write(root.path_join("Mods/Magic/mod.json"),JSON.stringify(package)); install_media(root)
	var effect := {"schema":Magic.VERSION,"kind":"effect","label":"Controlled component","provider":"magic.fixture","provider_version":"1.0.0","components":["duration","chance","magnitude"],"targets":Magic.TARGETS,"elements":Magic.ELEMENTS,"variants":["review.default"],"classic":[{"type":90,"subtype":-1,"variant":"review.default"}],"services":{"spellmaking":false,"enchanting":false,"potions":false},"recipes":[],"provenance":{"fixture":"controlled conversion only; no effect execution"}}
	fixture_records = [{"id":"review-effect","value":effect}]
	for i in 24:
		var components := []
		for j in (4 if i == 0 else 1): components.append({"effect":"review-effect","variant":"review.default","settings":{"duration":{"base":0,"plus":2,"per_level":3},"chance":{"base":4,"plus":5,"per_level":6},"magnitude":{"base_min":7,"base_max":8,"plus_min":9,"plus_max":10,"per_level":11}}})
		fixture_records.append({"id":"review-%02d" % i,"value":{"schema":Magic.VERSION,"kind":"spell","name":"Review %02d — long localized spell name for scrolling" % (23-i),"variant":"review","target":Magic.TARGETS[i%5],"element":Magic.ELEMENTS[i%5],"icon":i,"effects":components,"provenance":{"fixture":"controlled, disposable, non-casting"}}})
	var fixed := effect.duplicate(true); fixed.components = []; fixed.variants = ["review.fixed"]; fixed.classic = [{"type":92,"subtype":-1,"variant":"review.fixed"}]
	fixture_records.append({"id":"review-fixed","value":fixed})
	_magic_path = root.path_join("Mods/Magic/magic.json")
	write(_magic_path,JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":fixture_records}))
	install_classic_vectors(root.path_join("Mods/Magic/sources.json"))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/spellbook.json")).entries[0].value
	profile.view = "magic.fixture"; profile.labels.ready = "Prepare"
	write(root.path_join("Mods/Magic/profile.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":profile}]}))
	write(root.path_join("Overrides/magic-access.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"access","value":{"require_spellbook":false}}]}))
	write(root.path_join("Overrides/book-label.json"),JSON.stringify({"domain":"ui.spellbook","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"labels":profile.labels.merged({"ready":"Ready intent"},true)}}]}))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(entry: Dictionary): return entry.id == "magic.fixture" and entry.enabled): host.controller.mods.edit("magic.fixture","toggle")
func install_media(root: String) -> void:
	var Media = preload("res://tests/replacement_fixture.gd")
	DirAccess.make_dir_recursive_absolute(root.path_join("Overrides/media"))
	var image := Image.create(518,328,false,Image.FORMAT_RGBA8); image.fill(Color("31465e")); image.save_png(root.path_join("Mods/Magic/frame.png"))
	image = Image.create(640,128,false,Image.FORMAT_RGBA8); image.fill(Color("37aa72")); image.save_png(root.path_join("Mods/Magic/icons.png"))
	var tone := FileAccess.get_file_as_bytes("res://content/media/verification/pcm-8-1-44100.wav.bytes")
	var f := FileAccess.open(root.path_join("Mods/Magic/tone.wav"),FileAccess.WRITE); f.store_buffer(tone); f.close()
	f = FileAccess.open(root.path_join("Overrides/media/tone.wav"),FileAccess.WRITE); f.store_buffer(tone); f.close()
	write(root.path_join("Mods/Magic/exports.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("frame","frame.png"),Media.export_entry("icons","icons.png"),Media.export_entry("edit","tone.wav","pcm-wav-v1","audio")])))
	write(root.path_join("Mods/Magic/targets.json"),JSON.stringify(Media.envelope("targets","add",[Media.target("spellbook.frame","magic.fixture","frame"),Media.target("spellbook.icons","magic.fixture","icons"),Media.target("spellbook.edit","magic.fixture","edit","audio")])))
	write(root.path_join("Overrides/edit-export.json"),JSON.stringify(Media.envelope("exports","add",[Media.export_entry("edit","media/tone.wav","pcm-wav-v1","audio")])))
	write(root.path_join("Overrides/edit-target.json"),JSON.stringify(Media.envelope("targets","patch",[Media.target("spellbook.edit","@loose","edit","audio")])))
	write(root.path_join("Mods/Magic/book-text.csv"),csv([row("labels.exit","en","Return to origin","replace","en","",false,false,false,"spellbook")]))
func install_classic_vectors(path: String) -> void:
	var entries := []
	for i in 16:
		var bytes := PackedByteArray(); bytes.resize(89)
		bytes[0] = 90; bytes[1] = 255; bytes[2] = 255; bytes[3] = 255; bytes[4] = 90; bytes[5] = 255
		bytes[6] = i%5; bytes[7] = i%5; bytes[72] = 7; bytes[73] = 250
		for slot in [0,2]:
			for j in 3: bytes[14+slot*3+j] = j+1+slot; bytes[23+slot*3+j] = j+4+slot
			for j in 5: bytes[32+slot*5+j] = j+7+slot
		var name_bytes := "Fixture source".to_ascii_buffer()
		for j in name_bytes.size(): bytes[47+j] = name_bytes[j]
		match i:
			5: bytes[16] = 0 # Supported duration divisor: no clamp.
			6: bytes[4] = 91 # Unknown second active component: no partial output.
			7: bytes[7] = 255 # Unknown target: no fallback.
			8: bytes[0] = 255; bytes[4] = 255 # Empty record: no usable spell.
			9: bytes[32] = 20 # Reversed magnitude endpoints: no repair.
			10: bytes[1] = 254 # Only -1 is the mapped sentinel.
			11: bytes[6] = 255 # Unknown element.
			12: bytes[0] = 92; bytes[4] = 92 # Valid fixed/no-component effect.
			13:
				bytes[0] = 10; bytes[1] = 8; bytes[4] = 255; bytes[6] = 4; bytes[7] = 0
				bytes[16] = 0; bytes[25] = 0 # Unused components must not become active.
			14: bytes[25] = 0
			15: bytes[36] = 0
		var read: Dictionary = preload("res://scripts/data/item_spell_formats.gd").decode("spells-std-v1",bytes,"controlled://spell-vectors")
		var data: Dictionary = read.records["0"]; data.erase("kind")
		entries.append({"id":"review-source-%02d" % i,"value":Magic.Inputs.value("spell_source",data,["spell:250"])})
	write(path,JSON.stringify({"domain":Magic.Inputs.DOMAIN,"path":"catalog","operation":"add","entries":entries}))
func conversion_checks() -> void:
	var registry: RefCounted = core.magic.definitions
	check("duplicate legacy indices require source context","ambiguous_mapping",registry.point_query(Magic.DOMAIN,{"op":"classic","legacy":250}).kind)
	for i in 5:
		var read: Dictionary = registry.point_query(Magic.DOMAIN,{"op":"classic","legacy":250,"context":"review-source-%02d" % i})
		check("complete controlled conversion target "+str(i),true,read.ok)
		if not read.ok: continue
		check("target mapping "+str(i),Magic.TARGETS[i],read.spell.target)
		check("element mapping "+str(i),Magic.ELEMENTS[i],read.spell.element)
		check("unused slot skipped without merging repeats "+str(i),["review-effect","review-effect"],read.spell.effects.map(func(e): return e.effect))
		check("scaling settings preserved "+str(i),{"duration":{"base":1,"plus":2,"per_level":3},"chance":{"base":4,"plus":5,"per_level":6},"magnitude":{"base_min":7,"base_max":8,"plus_min":9,"plus_max":10,"per_level":11}},read.spell.effects[0].settings)
		check("component order preserved "+str(i),3,read.spell.effects[1].settings.duration.base)
		check("stored cost stays provenance only "+str(i),true,read.spell.provenance.raw.has("cost") and not read.spell.has("cost"))
	for i in range(5,12):
		var expected: String = {5:"invalid_parameters",6:"unsupported_effect",7:"unsupported_mapping",8:"empty_spell",9:"invalid_parameters",10:"unsupported_mapping",11:"unsupported_mapping"}[i]
		var read: Dictionary = registry.point_query(Magic.DOMAIN,{"op":"spell","id":"review-source-%02d" % i})
		check("whole conversion rejects vector "+str(i),expected,read.kind)
		check("invalid conversion has no reduced spell "+str(i),false,read.has("spell"))
	var fixed: Dictionary = registry.point_query(Magic.DOMAIN,{"op":"spell","id":"review-source-12"})
	check("no-component effects remain active",true,fixed.ok and fixed.spell.effects.size() == 2 and fixed.spell.effects[0].settings.is_empty())
	var metadata: Dictionary = registry.point_query(Magic.DOMAIN,{"op":"spell","id":"review-source-13","require_provider":false})
	check("definition conversion reports support without granting cast permission",true,metadata.ok and metadata.provider_available and not metadata.runtime_usable)
	check("unused zero divisors stay nonoperative",["magnitude"],metadata.spell.effects[0].settings.keys())
	var runtime_health: Dictionary = registry.point_query(Magic.DOMAIN,{"op":"spell","id":"review-source-13"})
	check("required health conversion uses its qualified first-party provider",true,runtime_health.ok and runtime_health.provider_available and runtime_health.semantic_ready and not runtime_health.controlled)
	for i in [14,15]: check("invalid supported chance/magnitude divisor "+str(i),"invalid_parameters",registry.point_query(Magic.DOMAIN,{"op":"spell","id":"review-source-%02d" % i}).kind)
	check("effect definition query does not authorize casting",false,registry.point_query(Magic.DOMAIN,{"op":"effect","id":"heal-health"}).runtime_usable)
	var content: int = registry.content_ticket(); var builds: int = host.controller.providers.magic_data.builds
	var start := Time.get_ticks_usec(); var okay := true
	for i in 1000: okay = registry.point_query(Magic.DOMAIN,{"op":"spell","id":"review-source-00"}).ok and okay
	observations.point_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-start,"content":content,"index_builds":builds,"adapter_composition":"ordinary PH"}
	check("indexed point queries remain valid",true,okay)
	check("point queries never rebuild candidate indexes",builds,host.controller.providers.magic_data.builds)
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-selection-v1"; return r
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage != "preview": install_review()
	var prepared_started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.content_preparation = {"source_selection_usec":Time.get_ticks_usec()-prepared_started,"startup_usec":host.startup_elapsed_usec,"magic":host.controller.providers.magic_data.measurements.duplicate(true),"total_definition_prepare_usec":host.controller.providers.definitions.timings.get("prepare_usec",0),"magic_validator":host.controller.providers.definitions.timings.get("validators",{}).get(Magic.DOMAIN,{})}
	check("real complete composition validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	if stage == "invalid": await invalid_candidates(); return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	if stage != "preview": core.provider = ReviewEntry.new(shell)
	if stage == "native-reader": await cold_knowledge_reader(); return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
	check("ordinary PH ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	var registry: RefCounted = core.magic.definitions
	check("malformed classic index cannot alias zero","invalid_query",registry.point_query(Magic.DOMAIN,{"op":"classic","legacy":"invalid"}).kind)
	check("malformed stable ID rejects explicitly","invalid_query",registry.point_query(Magic.DOMAIN,{"op":"spell","id":7}).kind)
	check("provider requirement cannot be a truthy string","invalid_query",registry.point_query(Magic.DOMAIN,{"op":"spell","id":"classic-spell-000","require_provider":"false"}).kind)
	check("late effect provider staging is closed","registration_closed",host.controller.providers.magic_data.stage_provider("late.provider","1.0.0",controlled_provider,true).kind)
	if stage != "preview": conversion_checks()
	var hold: int = core.gates.acquire("magic-review",core.snapshot().session,["simulation"])
	var before := facts()
	var random_before: Dictionary = core.randomness.snapshot()
	await press(KEY_F)
	check("actual remappable F opens spell selector","spellbook",shell.windows.top().get("window"))
	var view: Control = shell.spellbook_view
	if not view.active(): observations.failure = shell.message; return result()
	await frames(2)
	check("dedicated book hides generic session panel",false,host.panel.get_parent().get_parent().visible)
	check("only authored learned grants are listed",7 if stage == "preview" else 24,view.model.entries.size())
	check("book source gate reflects actual carried book",true,view.model.access.get("allowed",false))
	var access_context: Dictionary = core.interactions.player_inventory_context(core.snapshot().session,core.player_actor)
	var carried_template := ""
	for possession: Dictionary in core.items._possessions.values():
		if possession.custody.get("container") == access_context.context.inventory: carried_template = possession.definition.record; break
	if not carried_template.is_empty():
		check("ITEM stable-template capability sees actual carried custody",true,core.items.spellbook_access(core.snapshot().session,core.player_actor,[carried_template]).allowed)
	check("ITEM cannot infer possession from source catalog",false,core.items.spellbook_access(core.snapshot().session,core.player_actor,["dfu-item-133"]).allowed)
	check("opening the selector leaves the healthy Status projection intact","You are healthy.",core.status_info.query(host.controller.providers.presentation.locale).health)
	check("inspection changes no gameplay facts",before,facts())
	await shot("spellbook-starter" if stage == "preview" else "spellbook-populated")
	if stage != "preview": await populated(view,before)
	check("selector inspection/handoffs draw no RNG",random_before,core.randomness.snapshot())
	if stage == "mod": media_checks(view)
	await input_checks(view)
	view.close(); await frames(2)
	await press(KEY_N); shell.character_view.activate("spellbook"); await frames(2)
	check("Character Sheet opens the same book",true,view.active())
	view.close(); await frames(2); check("closing returns to Character Sheet",true,shell.character_view.active())
	shell.character_view.close(); core.gates.release(hold,"magic-review")
	if stage != "preview": await factory_failure()
	if stage == "native": await knowledge_native()
	observations.preparation = host.controller.providers.preparation_timings.duplicate(true)
	if fixture.get("interactive",false):
		await press(KEY_F)
		while is_instance_valid(host): await host.get_tree().process_frame
	await return_title()
	check("retirement releases all knowledge",{},core.magic._actors)
	check("return to title preserves publication lock","locked",host.controller.providers.definitions.preparation_gate().kind)
	return result()
func invalid_candidates() -> void:
	var cases := []
	var duplicate := fixture_records.duplicate(true); duplicate.append(duplicate[0]); cases.append({"id":"duplicate add","records":duplicate})
	var mapping := fixture_records.duplicate(true); var extra: Dictionary = mapping[0].duplicate(true); extra.id = "collision"; extra.value.variants = ["collision.default"]; extra.value.classic[0].variant = "collision.default"; mapping.append(extra); cases.append({"id":"mapping collision","records":mapping})
	var variant := fixture_records.duplicate(true); extra = variant[0].duplicate(true); extra.id = "collision"; extra.value.classic = []; variant.append(extra); cases.append({"id":"variant collision","records":variant})
	var provider := fixture_records.duplicate(true); provider[0].value.provider = "missing.provider"; cases.append({"id":"required provider absent","records":provider})
	var divisor := fixture_records.duplicate(true); divisor[1].value.effects[0].settings.duration.per_level = 0; cases.append({"id":"invalid complete native spell","records":divisor})
	var recipe := fixture_records.duplicate(true); recipe[0].value.recipes = ["missing-recipe"]; cases.append({"id":"required recipe absent","records":recipe})
	for item: Dictionary in cases:
		write(_magic_path,JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":item.records}))
		host.controller.mods.rescan(); host.controller.check_content()
		check("candidate rejects "+item.id,false,host.controller.prepared_content.ok)
		check("no partial indexes publish "+item.id,"before_readiness",host.controller.providers.definitions.point_query(Magic.DOMAIN,{"op":"effect","id":"review-effect"}).kind)
	var baseline: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries
	write(_magic_path,JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"replace","entries":baseline+fixture_records}))
	host.controller.mods.rescan(); host.controller.check_content()
	check("explicit whole-resource replacement validates atomically",true,host.controller.prepared_content.ok)
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	var read: Dictionary = host.controller.providers.definitions.point_query(Magic.DOMAIN,{"op":"effect","id":"review-effect"})
	check("replacement publishes real winning provenance","magic.fixture",read.record.winner.provider)
func knowledge_native() -> void:
	var expected: Dictionary = core.magic._actors.duplicate(true)
	var serial: String = core.magic._serial
	var payload := {"schema":"magic-knowledge-native-v3","serial":serial,"actors":expected.duplicate(true),"casting":core.casting.native_state()}
	check("actual current knowledge validates for canonical native transport",true,core.magic.persistence.save_validate(payload).ok)
	var damaged := payload.duplicate(true); damaged.erase("actors")
	check("missing required knowledge cannot silently become empty",false,core.magic.persistence.save_validate(damaged).ok)
	damaged = payload.duplicate(true); damaged.actors[core.player_actor].entries["learned-1"].variant = "foreign"
	check("native variant/settings incompatibility rejects",false,core.magic.persistence.save_validate(damaged).ok)
	damaged = payload.duplicate(true); damaged.actors[core.player_actor].order.erase("learned-1")
	check("native missing manual entry/order rejects",false,core.magic.persistence.save_validate(damaged).ok)
	damaged = payload.duplicate(true); damaged.serial = "0"
	check("native identity high-water mismatch rejects",false,core.magic.persistence.save_validate(damaged).ok)
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var slot: Dictionary = await save_named("Magic learned order continuation")
	check("settled native knowledge generation committed",false,slot.is_empty())
	if slot.is_empty(): return
	write(sandbox.path_join("magic-native-expected.json"),JSON.stringify({"identity":slot,"actors":expected,"serial":serial}))
	var scope: String = core.snapshot().session
	var adapter: RefCounted = host.controller.providers.magic_data
	var providers: Dictionary = adapter._providers.duplicate()
	adapter._providers.erase("magic.fixture") # Failure-only loss of a required controlled provider.
	await load_slot(slot)
	check("missing required provider preflight preserves live session",scope,core.snapshot().session)
	check("missing provider preserves knowledge",expected,core.magic._actors)
	check("missing provider load reports failure","Failed",core._receipts.get(core.last_intent.id,{}).get("result",{}).get("kind"))
	adapter._providers = providers
	await load_slot(slot)
	check("real native session restored",true,core.snapshot().ready)
	check("knowledge order/protection/settings round trip",expected,core.magic._actors)
	check("learned identity high-water survives",serial,core.magic._serial)
	check("no restored ready/intent or consumer",true,core.magic._handoff.is_empty() and core.magic._consumer == null)
	check("post-restore selector opens normally",true,shell.open_spellbook().ok)
	shell.spellbook_view.close()
	if DisplayServer.get_name() == "headless":
		core.magic.persistence.faults["link"] = true
		await load_slot(slot)
		core.magic.persistence.faults.clear()
		var failure: Dictionary = core._receipts.get(core.last_intent.id,{}).get("result",{})
		check("controlled abort reached actual hydrated knowledge",true,failure.get("reconstruction_failure",{}).get("reason","").contains("Controlled MAGIC link failure after actual hydration"))
		check("aborted restore cannot reveal gameplay",false,core.snapshot().ready)
		check("aborted scope releases learned state",{},core.magic._actors)
		check("aborted scope releases the unfinished link ticket",{},core.magic.persistence._published)
		core.recover_menu(); shell.render()
		await load_slot(slot)
		check("same settled generation recovers after technical abort",true,core.snapshot().ready)
		check("recovered knowledge remains exact",expected,core.magic._actors)
func cold_knowledge_reader() -> void:
	var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("magic-native-expected.json")) ).value
	await load_slot(expected.identity)
	check("fresh-process native knowledge load ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	check("cold knowledge/settings/protection/manual order exact",expected.actors,core.magic._actors)
	check("cold learned high-water exact",expected.serial,core.magic._serial)
	check("cold load has no replayed handoff or bindings",true,core.magic._handoff.is_empty() and core.magic._consumer == null and core.magic._quote == null)
	check("cold book opens",true,shell.open_spellbook().ok)
	check("cold book selects first current row without restoring UI focus",shell.spellbook_view.model.entries[0].id,shell.spellbook_view.selected)
	await shot("spellbook-cold-restored"); shell.spellbook_view.close(); await return_title()
func populated(view: Control, before: Dictionary) -> void:
	check("installed whole-view provider consumed",true,view.get_meta("controlled_factory",false))
	check("legacy Ready caption stays available as metadata","Ready intent",view.phrase("labels","ready"))
	view.highlight("learned-1")
	check("native spells can contain more than three effects",4,view.intent.settings.effects.size())
	var exact: Dictionary = view.intent.duplicate(true)
	check("current quote honestly unavailable","quote_unavailable",core.magic.current_quote(exact).kind)
	view.activate("ready")
	check("unavailable Ready keeps selector and exact selection",true,view.active() and view.intent == exact)
	check("no unfinished/completed selection history",{},core.magic._handoff)
	var consumer := IntentConsumer.new()
	check("controlled consumer bound through current entry owner",true,core.magic.bind_selection_consumers(core.provider,view.scope,consumer).ok)
	view.activate("ready")
	check("explicit captured intent reaches controlled consumer",true,consumer.intent.get("entry") == exact.entry and consumer.intent.get("settings") == exact.settings and consumer.intent.get("source") == exact.source)
	view.activate("sort")
	check("sorting preserves captured entry",exact,view.intent)
	view.activate("sort"); check("unavailable current-cost sort explains refusal",true,view.notice.contains("unavailable"))
	view.activate("sort"); check("manual view remains reachable after unavailable cost sort","manual",view.sort_mode)
	view.activate("down")
	check("reorder preserves exact stable intent",true,core.magic.validate(exact).ok)
	check("reordered intent cannot select another entry",exact.entry,core.magic.capture(exact.session,exact.actor,exact.entry).intent.entry)
	check("protected grant refuses forgetting","protected_entry",core.magic.forget(exact,true).kind)
	view.highlight("learned-2"); var removed: Dictionary = view.intent.duplicate(true)
	view.activate("forget"); check("forget requires an exact confirmation",removed,view._confirm)
	view.back(); check("Back cancels forget without losing knowledge",true,core.magic.validate(removed).ok)
	view.activate("forget"); var confirm: Button = view._popup_buttons.yes
	confirm.pressed.emit(); check("confirmed ordinary forgetting",false,core.magic.validate(removed).ok)
	confirm.pressed.emit(); check("stale confirmation cannot forget another entry",true,core.magic.validate(exact).ok)
	check("removed selection cannot retarget","missing_entry",core.magic.submit(removed).kind)
	view.reload(); check("removed highlight is cleared","",view.selected)
	var foreign := exact.duplicate(true); foreign.actor = "foreign"
	check("foreign selected actor rejects",false,core.magic.submit(foreign).ok)
	foreign = exact.duplicate(true); foreign.content += 1
	check("stale content rejects","stale_selection",core.magic.submit(foreign).kind)
	view.highlight(exact.entry)
	var sequence: int = core.magic._sequence
	await double_click_selected(view)
	check("native Ready hit area submits checked intent once",sequence+1,core.magic._sequence)
	check("native rejected Ready keeps selector",true,view.active())
	await press(KEY_TAB)
	check("keyboard focus border enabled",1,view._list.get_theme_stylebox("focus").border_width_left)
	var mouse := InputEventMouseMotion.new(); view.route(mouse)
	check("mouse hides keyboard focus border",0,view._list.get_theme_stylebox("focus").border_width_left)
	var bounds := true
	for id: String in view.buttons:
		var r: Array = view.profile.controls[id]
		bounds = bounds and view.buttons[id].size == Vector2(r[2],r[3])
	check("native hit regions match authored geometry",true,bounds)
	await shot("spellbook-selected")
	check("inspection and rejected handoffs preserve pools/practice/time",before,facts())
func input_checks(view: Control) -> void:
	var old_activation: Callable = view._list.item_activated.get_connections()[0].callable
	view.close(); check("fresh opening after close",true,shell.open_spellbook().ok)
	if stage != "preview": view.highlight("learned-1")
	var sequence: int = core.magic._sequence; old_activation.call(0)
	check("retired control callback cannot act on a new opening",sequence,core.magic._sequence)
	var mapping: Dictionary = host.controller.controls.effective(); var remapped := mapping.duplicate(true)
	remapped.actions.spellbook.keyboard[0] = {"kind":"key","code":KEY_P}; shell.action_input.configure(remapped)
	await press(KEY_F); check("old spellbook key inactive after remap",true,view.active())
	key(KEY_P,true); await frames(2); check("remapped held key closes book",false,view.active())
	key(KEY_P,true); await frames(2); check("held selection key cannot reopen book",false,view.active())
	key(KEY_P,false); await frames(2); key(KEY_P,true); await frames(2); check("fresh remapped press opens book",true,view.active())
	key(KEY_P,true); await frames(2); check("duplicate held opening press cannot immediately close book",true,view.active())
	key(KEY_P,false); await frames(2)
	shell.action_input.configure(mapping)
	var selected_controller: int = shell.action_input.selected_controller
	shell.action_input._connected[77] = true; shell.action_input.selected_controller = 77
	view._list.grab_focus()
	var joy := InputEventJoypadButton.new(); joy.device = 77; joy.button_index = JOY_BUTTON_DPAD_DOWN; joy.pressed = true
	view.route(joy); joy.pressed = false; view.route(joy)
	check("simulated controller can navigate learned list",true,not view.selected.is_empty())
	if stage == "preview": view.highlight("learned-2") # Real ranged starter: Ready waits for fresh gameplay input.
	joy.button_index = JOY_BUTTON_A; joy.pressed = true; view.route(joy); joy.pressed = false; view.route(joy)
	if stage == "preview":
		check("controller confirms actual starter readiness",true,not view.active() and core.casting.readied(core.player_actor) and not core.casting.casting(core.player_actor))
		check("uncast real selection cancels",true,core.casting.cancel(core.snapshot().session,core.player_actor,core.casting.ready_context(core.snapshot().session,core.player_actor)).ok)
		check("reopen after actual controller readiness",true,shell.open_spellbook().ok)
	else: check("controller confirm cannot close as fake readiness",true,view.active())
	joy.button_index = JOY_BUTTON_B; joy.pressed = true; view.route(joy); joy.pressed = false; view.route(joy)
	check("controller Back closes",false,view.active())
	shell.action_input._connected.erase(77); shell.action_input.selected_controller = selected_controller
	check("reopen after controller Back",true,shell.open_spellbook().ok)
	var composition: Node = host.controller.providers.view_composition
	var original: float = composition.configuration.ui_scale
	composition.configuration.ui_scale = 0.75; view.refresh()
	var small: Vector2 = view._canvas.scale
	composition.configuration.ui_scale = 2.0; view.refresh()
	check("scale keeps book/exit within viewport",true,get_rect_inside(view._canvas.get_global_rect(),host.get_viewport_rect()))
	check("smaller UI scale is reflected",true,small.x <= view._canvas.scale.x)
	composition.configuration.ui_scale = original; view.refresh()
	if stage != "preview":
		var bar: VScrollBar = view._list.get_v_scroll_bar()
		bar.value = bar.max_value; await frames(2)
		check("native list scroll reaches later learned entries",true,bar.value > 0)
		view.highlight("learned-1"); await frames(2); view._details.scroll_vertical = 10000; await frames(2)
		check("details scroll exposes components beyond classic three",true,view._details.scroll_vertical > 0)
func get_rect_inside(inner: Rect2, outer: Rect2) -> bool: return outer.grow(1).encloses(inner)
func media_checks(view: Control) -> void:
	var providers: RefCounted = host.controller.providers
	check("higher resolution frame reaches real consumer",Vector2i(518,328),providers.spellbook_art.resolve("spellbook.frame").pixel_size)
	check("higher resolution icon atlas preserves logical cells",Vector2(32,32),providers.spellbook_art.icon("icon",0).get_size())
	check("literal catalog reaches actual Exit control","Return to origin",view.buttons.exit.get_meta("accessible_label"))
	check("clipped Exit caption retains the full text","Return to origin",view.buttons.exit.get_tooltip())
	var sound: Dictionary = providers.media.resolve("spellbook.edit","audio")
	check("captured loose audio overrides package", "@loose",sound.target_record.winner.provider)
	check("existing audio preference owner accepts volume",true,providers.local_audio_preferences.select("audio/effects_percent",25.0).get("application") == "accepted")
	providers.spellbook_art.play(host,"edit")
	check("book audio uses effects volume",0.25,providers.spellbook_art._voices.edit.volume_linear)
	providers.local_audio_preferences.select("audio/mute",true); providers.spellbook_art.play(host,"edit")
	check("book audio honors mute",0.0,providers.spellbook_art._voices.edit.volume_linear)
	providers.local_audio_preferences.select("audio/mute",false); providers.local_audio_preferences.select("audio/effects_percent",100.0)
func factory_failure() -> void:
	var old: Control = shell.spellbook_view
	# Force a new opening to instantiate the configured provider after its probe.
	old.set_meta("provider","force-recreation"); book_factory.fail_next = true
	check("runtime factory failure returns refusal",false,shell.open_spellbook().ok)
	check("runtime failure exposes explicit recovery","spellbook-view-recovery",shell.windows.top().get("window"))
	shell.render(); select_control("Use built-in Spellbook for this opening"); await frames(2)
	check("fallback opens same current owner flow",true,shell.spellbook_view.active())
	check("fallback is explicitly built-in","stock.spellbook-v1",shell.spellbook_view.get_meta("provider"))
	shell.spellbook_view.close(); book_factory.fail_next = false

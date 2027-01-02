extends "res://tests/ph_lift_cases.gd"
## Isolated current-workload stages. Only journey walks the entire route.
## Short cases use a controlled same-layout Recall checkpoint for approach.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Context = preload("res://scripts/save/native_context.gd")
const Discovery = preload("res://tests/discovery_cases.gd")
var map_factory: RefCounted
var indoor_map := ""
var doorway := "main-entrance"
var outcomes := []
var boundaries := []
var samples := []
var current_sample := {}
var disposition: RefCounted
var elevated: RefCounted
const Poison = preload("res://tests/ph_weapon_poison.gd")
const MarkerMods = preload("res://tests/ph_return_mods.gd")
var expected := {}
var player := ""
var start_time := 0
var travel_review := ""
var map_review := ""
var case_mode := ""
var seasonal := ""
var seasonal_before := {}
var diagnostics := []
var rendered := false
var last_frame := 0
var measure_next := false
var fade_read := false
var lightweight_sample := false
var origin_cases: RefCounted
var terrain_candidate: WeakRef
var terrain_window: WeakRef
var edge_delay_ms := 0

# Controlled callable for the trade failure course. No package code runs.
func rejected_trade_unit(_input: Dictionary) -> int:
	return -1

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h
	shell = h.session_shell
	core = shell.core
	sandbox = fixture.sandbox
	stage = fixture.stage
	if FileAccess.file_exists(sandbox.path_join("travel-review")):
		travel_review = FileAccess.get_file_as_string(sandbox.path_join("travel-review")).strip_edges()
	if FileAccess.file_exists(sandbox.path_join("map-review")):
		map_review = FileAccess.get_file_as_string(sandbox.path_join("map-review")).strip_edges()
	if FileAccess.file_exists(sandbox.path_join("seasonal")): seasonal = FileAccess.get_file_as_string(sandbox.path_join("seasonal")).strip_edges()
	edge_delay_ms = int(fixture.get("edge_delay_ms",0))
	rendered = DisplayServer.get_name() != "headless"
	case_mode = stage
	if stage.begins_with("remains-"):
		disposition = load("res://tests/ph_moving_remains.gd").new()
		if stage == "remains-read":
			expected = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("crossing.json"))).value
			case_mode = expected.mode
		elif not disposition.install(self,fixture): return result()
		if stage == "remains-review": return result()
	var terrain: RefCounted
	if stage.begins_with("terrain-"):
		terrain = load("res://tests/terrain_cases.gd").new()
		if not terrain.install(self): return result()
	if stage=="town-placed-quest-read" or stage.begins_with("area-") or stage in ["rdb-markers","rdb-markers-read","rdb-markers-mod","rdb-markers-repair","town-world-read","town-world-grab","town-world-guard","town-world-many","town-world-away","town-world-picked","town-world-expire","town-notes-read","rdb-read","rdb-actions","rdb-strike","rdb-continue","rdb-outside","rdb-changed","town-auto-read","town-map-read","town-map-mod-read","town-night","town-fast-reader","town-fast-mod-read","town-crowd-reader","town-crowd-inside","town-placed-recovery","town-placed-drain","town-placed-empty","town-placed-book-read","town-placed-read","town-crowd-mod-read","town-street","town-room","town-changed","town-failure","town-effect","town-loss","reader","outside","returned","origin-view","origin-reload","incompatible","missing-items","high-changed","poison-changed","quick-changed","lights-changed","expiry-changed","origin-changed"]:
		expected = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("crossing.json"))).value
		case_mode = "installed" if stage == "incompatible" else ("stock" if stage in ["missing-items","high-changed","poison-changed"] else expected.mode)
	if stage=="rdb-gate" and FileAccess.file_exists(sandbox.path_join("quest-sites")):
		check("gate quest installed",true,load("res://tests/quest_play_cases.gd").install(self))
		if not result().ok: return result()
	if stage == "rdb-markers-mod":
		var package = load("res://tests/ph_automap_cases.gd").new()
		package.host = host
		package.stage = stage
		package.install_automap_mod(false)
		map_factory = package._map_factory
		check("trusted profile staged",true,package.result().ok)
		if not result().ok: return result()
	if case_mode in ["rdb-mod","rdb-mod-play"] or stage == "rdb-changed":
		check("installed gates and loose offset",true,load("res://tests/classic_dungeon_cases.gd").install(self))
		if not result().ok: return result()
	if stage.begins_with("town-"):
		if FileAccess.file_exists(sandbox.path_join("membership")):
			check("membership setup",true,load("res://tests/membership_cases.gd").install_membership(self))
		elif stage=="town-keeper-mod":
			check("keeper package setup",true,load("res://tests/keeper_cases.gd").install(self))
		elif stage.begins_with("town-placed") and stage!="town-placed-inputs":
			check("placed package setup",true,load("res://tests/placed_cases.gd").setup(self))
			if stage.begins_with("town-placed-quest"):
				check("quest setup",true,load("res://tests/quest_play_cases.gd").install(self))
		elif stage in ["town-crowd-mod","town-crowd-mod-read","town-crowd-invalid"]:
			check("street content setup",true,load("res://tests/civilian_mod_cases.gd").install(self))
		elif seasonal!="":
			check("seasonal content setup",true,load("res://tests/seasonal_cases.gd").install(self))
		elif stage=="town-pace":
			check("schedule fixture",true,load("res://tests/town_night_cases.gd").install_schedule(self))
		elif stage=="town-night":
			var snapshot: bool = load("res://tests/town_night_cases.gd").variant(self).begins_with("snapshot")
			check("compatible street source","town-night-snapshot" if snapshot else "town-night-writer",case_mode)
			if result().ok: check("schedule fixture",true,load("res://tests/town_night_cases.gd").install_schedule(self))
		elif stage.begins_with("town-fast"):
			check("travel content setup",true,load("res://tests/fast_travel_cases.gd").install(self))
		else:
			check("ordinary town content setup",true,load("res://tests/settlement_cases.gd").install(self))
		if FileAccess.file_exists(sandbox.path_join("commerce")) and FileAccess.get_file_as_string(sandbox.path_join("commerce")).strip_edges() in ["mod","invalid","empty","many","fault","seller","potion"]:
			check("merchant overlays",true,load("res://tests/merchant_cases.gd").install_shop(self))
		if FileAccess.file_exists(sandbox.path_join("talk-mod")):
			check("disposable Talk overlays",true,load("res://tests/talk_mod_cases.gd").install(self))
		if not result().ok: return result()
	if stage.begins_with("origin-slopes-"): case_mode = "origin-ground"
	if stage.begins_with("area-ground-slopes"):
		check("slope reader uses generated terrain writer","origin-ground",case_mode)
		if not result().ok: return result()
	if case_mode.begins_with("origin"):
		var course := "exterior_area_cases" if case_mode.begins_with("origin-areas") else "world_origin_cases"
		if case_mode == "origin-ground": course = "terrain_play_cases"
		origin_cases = load("res://tests/"+course+".gd").new()
		if not origin_cases.install(self): return result()
	if case_mode.begins_with("expiry-"):
		disposition = load("res://tests/outdoor_drop_cases.gd").new()
		if not disposition.install(self,fixture): return result()
	if case_mode.begins_with("lights-"):
		disposition = load("res://tests/portable_light_cases.gd").new()
		if not disposition.install(self,fixture): return result()
	if case_mode.begins_with("quick-"):
		disposition = load("res://tests/quick_use_cases.gd").new()
		if not disposition.install_course(self): return result()
		if stage == "quick-potion-review":
			disposition.mods.review_potions(self,fixture.classic_source)
			return result()
		if stage == "quick-review":
			disposition.mods.review(self,fixture.classic_source)
			return result()
	if case_mode.begins_with("book-") or case_mode in ["special","special-mod","special-items","special-powers"]:
		disposition = load("res://tests/special_loot_visit.gd").new()
		var installed: bool = disposition.install(host.controller.mods,case_mode)
		check("installed special source assignments",true,installed)
		if not installed: return result()
	if case_mode in ["installed","loose"]:
		doorway = "woodland-gate"
		check("installed crossing plus selected overrides",true,Mods.install(host.controller.mods,case_mode))
	if stage in ["growth","delay"]:
		check("same-pixel neighbor definitions installed",true,Mods.install_neighbors(host.controller.mods,16 if stage == "growth" else 1))
	if stage == "poison-changed":
		MarkerMods.patch(self,"Overrides/incompatible.json",[{"id":Poison.POLICY,"value":{"pool":[Poison.EXTRA]}}])
		host.controller.mods.rescan()
	if stage == "poison-review":
		preload("res://tests/ph_weapon_review.gd").review(self,fixture.classic_source)
		return result()
	if stage == "poison-inputs":
		Poison.inputs(self)
		return result()
	if case_mode in Poison.MODES and not Poison.install(self): return result()
	if stage == "high-inputs":
		var inputs := load("res://tests/ph_return_inputs.gd")
		inputs.check_inputs(self)
		if result().ok: await inputs.check_delayed_placement(self)
		if result().ok: inputs.check_frames(self,fixture.classic_source)
		return result()
	if stage == "high-validation":
		MarkerMods.validation(self,fixture.classic_source)
		return result()
	if case_mode.begins_with("high-"):
		elevated = load("res://tests/ph_return_cases.gd").new()
		if case_mode == "high-blocked": elevated.blocked_sources(self)
		if case_mode in MarkerMods.MODES and not MarkerMods.install(self,elevated): return result()
	if FileAccess.file_exists(sandbox.path_join("indoor-map")):
		indoor_map = FileAccess.get_file_as_string(sandbox.path_join("indoor-map")).strip_edges()
		map_factory = load("res://tests/map_mod_cases.gd").new()
		check("indoor map package",true,map_factory.install_indoor(self))
		if not result().ok: return result()
	core.diagnostic.connect(_diagnostic)
	var publication := Time.get_ticks_usec()
	var selected: Dictionary = host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-publication
	if not payload_layers.is_empty():
		if not load("res://tests/quest_payload_mod.gd").review(self): return result()
	if not host.controller.prepared_content.has("ok"):
		check("classic sources and setup ready",true,false)
		observations.failure = selected
		return result()
	if stage in ["origin-review","origin-areas-review","origin-areas-invalid"] and not origin_cases.recover(self): return result()
	if stage == "book-info-mod" and not preload("res://tests/reading_inventory_cases.gd").repair_info(self): return result()
	if stage in ["town-night","town-pace"] and not load("res://tests/town_night_cases.gd").recover_schedule(self): return result()
	if stage == "area-water-repair" and not load("res://tests/outdoor_water_cases.gd").recover(self): return result()
	if stage == "terrain-review" and not terrain.recover(self): return result()
	if stage == "origin-slopes-mod" and not load("res://tests/terrain_slope_cases.gd").repair(self): return result()
	if seasonal=="invalid":
		load("res://tests/seasonal_cases.gd").repair(self)
		if not result().ok: return result()
	if stage in ["town-invalid","town-auto-mod","town-map-invalid","town-fast-invalid","town-placed-invalid","town-crowd-invalid"] and not load("res://tests/settlement_cases.gd").recover(self): return result()
	if stage == "expiry-review" and not disposition.recover(): return result()
	if stage == "lights-review" and not disposition.mods.recover(self): return result()
	var invalid_store := FileAccess.file_exists(sandbox.path_join("commerce")) and FileAccess.get_file_as_string(sandbox.path_join("commerce")).strip_edges()=="invalid"
	if invalid_store and not load("res://tests/merchant_cases.gd").retry(self): return result()
	check("complete publication",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content.get("issues",[host.controller.prepared_content.get("kind","unavailable")])
		return result()
	var menu_result: Dictionary = host.controller.continue_to_menu("save" if FileAccess.file_exists(sandbox.path_join("quest-deaths")) or stage == "rdb-markers-mod" or stage.begins_with("town-") or case_mode == "discovery-stock" or stage.begins_with("remains-") or origin_cases != null or elevated != null or case_mode.begins_with("expiry-") or stage in ["writer","lights-writer","lights-mod","lights-changed","quick-writer","quick-changed","special","special-mod","journey","installed","loose","reader","outside","returned","incompatible","missing-items","high-changed","poison-changed"] else "run")
	if stage.begins_with("town-map") and not host.controller.menu_entered:
		observations.failure = menu_result
		check("committed map content",true,false)
		return result()
	host.render()
	shell.synchronize_startup()
	# These non-interactive courses send viewport input. A background launch
	# can start unfocused. Simulate one focus return before the session starts.
	if rendered and (stage.begins_with("area-water-") or stage.begins_with("book-") or stage in ["discovery-stock","area-map","town-map","town-map-read","town-crowd-walk","town-night","town-pace"] or FileAccess.file_exists(sandbox.path_join("quest-knowledge")) or FileAccess.file_exists(sandbox.path_join("work"))):
		observations.focus_return = shell._focus_hold!=0
		if shell._focus_hold!=0: shell.focus_changed(true)
	if stage.begins_with("town-"):
		var definitions: RefCounted = host.controller.providers.definitions
		observations.town_validators = {}
		for domain: String in ["world.arrivals","geography.inputs","layout.inputs"]:
			observations.town_validators[domain] = definitions.timings.validators.get(domain,{}).duplicate(true)
	if seasonal=="invalid":
		var active: RefCounted = host.controller.providers.definitions
		var prior: int = active.content_ticket()
		var profile := {"op":"nature","archive":505,"original":504,"record":1}
		check("repaired custom frame remains selected","classic-scenery-504-1",active.point_query("av.world-presentation",profile).get("profile",""))
		check("rejected reload retains active ticket",true,prior>0 and not active.prepare(host.controller.mods,false).ok and active.content_ticket()==prior)
		return result()
	if stage in ["town-night","town-pace"] and not load("res://tests/town_night_cases.gd").published_schedule(self): return result()
	if stage=="town-map-invalid":
		load("res://tests/map_mod_cases.gd").new().providers(self)
		return result()
	if stage == "town-invalid":
		load("res://tests/settlement_cases.gd").recovered(self)
		return result()
	if stage in ["rdb-inputs","rdb-mod"]:
		load("res://tests/classic_dungeon_cases.gd").new().inputs(self)
		return result()
	if stage=="town-crowd-invalid":
		load("res://tests/civilian_mod_cases.gd").recovered(self)
		return result()
	if stage=="town-fast-invalid":
		var policy: Dictionary = host.controller.providers.definitions.point_query("world.arrivals",{"op":"travel","host":"packs/ph#exterior"})
		check("valid winners preserved",true,policy.ok and policy.policy.inn==9 and policy.policy.foot==200)
		check("only broken weather art omitted",true,policy.ok and policy.policy.atmosphere=={"Sunny":{"stars":false}})
		var locked: RefCounted = host.controller.providers.definitions
		var published: int = locked.content_ticket()
		check("active publication refuses staging","locked",locked.prepare(host.controller.mods,false).get("kind"))
		check("valid policy still readable",true,published==locked.content_ticket() and policy==locked.point_query("world.arrivals",{"op":"travel","host":"packs/ph#exterior"}))
		return result()
	if stage=="town-placed-invalid":
		load("res://tests/placed_cases.gd").published(self)
		return result()
	if stage=="town-placed-inputs":
		if invalid_store: load("res://tests/merchant_cases.gd").vectors(self)
		load("res://tests/placed_cases.gd").new().inputs(self)
		return result()
	if stage=="town-crowd-inputs":
		load("res://tests/civilian_cases.gd").new().inputs(self)
		return result()
	if stage=="town-fast-route":
		load("res://tests/seasonal_cases.gd").vectors(self)
		load("res://tests/fast_travel_cases.gd").new().routes(self)
		return result()
	if stage == "town-map-inputs":
		load("res://tests/map_name_cases.gd").run(self,host.controller.providers.definitions)
		return result()
	if stage=="water-inputs":
		load("res://tests/outdoor_water_cases.gd").new().inputs(self)
		return result()
	if stage in ["town-inputs","town-auto-inputs"]:
		await load("res://tests/settlement_cases.gd").new().inputs(self)
		return result()
	if terrain != null:
		terrain.published(self)
		return result()
	if case_mode in Poison.MODES and not Poison.published(self): return result()
	if elevated != null and not await elevated.configure(self): return result()
	if origin_cases != null: origin_cases.observe_session(self)
	if case_mode.begins_with("origin-areas") and not origin_cases.publication(self): return result()
	core.saves.terminal.connect(_record_save_terminal)
	core.world.boundary_changed.connect(_boundary)
	core.world.crossing.finished.connect(_finished)
	core.world.crossing.observer = _mark
	host.get_tree().process_frame.connect(_sample_frame)
	if stage=="town-pace":
		expected = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("crossing.json"))).value
		check("Arkhope source","town-pace-writer",expected.mode)
		if result().ok:
			if load("res://tests/town_night_cases.gd").variant(self).begins_with("inn"):
				await load("res://tests/inn_exit_cases.gd").new().inn(self)
			else: await load("res://tests/town_pace_cases.gd").new().run(self,expected.slot)
	elif FileAccess.file_exists(sandbox.path_join("resume-quest.json")):
		await load("res://tests/quest_entry_cases.gd").new().read_player(self)
	elif DirAccess.dir_exists_absolute(sandbox.path_join("payloads")):
		if start_scenario():
			await wait_entry()
			await frames(6)
			check("unrelated outgoing game",true,core.snapshot().ready and not core.quests.capture_blocked())
			if result().ok: await load("res://tests/quest_payload_cases.gd").read(self)
	elif FileAccess.file_exists(sandbox.path_join("quest-generation.json")):
		var generation: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("quest-generation.json")))
		await load_slot(generation)
		await frames(8)
		player = core.saves.current_character()
		check("cold load before quest, no automatic binding",true,core.snapshot().ready and player==generation.character and core.quests._instances.is_empty())
		if result().ok: await _play()
	elif stage.begins_with("area-water-"):
		await load("res://tests/outdoor_water_cases.gd").new().run(self)
	elif stage.begins_with("area-ground-climb") or stage=="area-ground-texture":
		await load("res://tests/terrain_climb_cases.gd").new().run(self)
	elif stage == "remains-read":
		await disposition.read_back(self)
	elif FileAccess.file_exists(sandbox.path_join("standing-mismatch")) or (FileAccess.file_exists(sandbox.path_join("membership")) and FileAccess.get_file_as_string(sandbox.path_join("membership")).strip_edges()=="mismatch"):
		if start_scenario():
			await wait_entry()
			await frames(6)
			player = core.saves.current_character()
			check("live session for rejection",true,core.snapshot().ready)
			if result().ok: await _incompatible()
	elif stage in ["book-reader-load","book-reader-switch"]:
		expected = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("crossing.json"))).value
		await load_slot(expected.slot)
		await frames(6)
		check("book Load",true,core.snapshot().ready)
		if core.snapshot().ready: check("restored reader",true,await load("res://tests/book_reader_cases.gd").new().books(self))
	elif stage=="town-placed-quest-read" or (stage.begins_with("area-") and stage != "area-policy") or stage in ["rdb-markers","rdb-markers-read","rdb-markers-mod","rdb-markers-repair","town-world-read","town-world-grab","town-world-guard","town-world-many","town-world-away","town-world-picked","town-world-expire","town-notes-read","rdb-read","rdb-actions","rdb-strike","rdb-continue","rdb-outside","town-auto-read","town-map-read","town-map-mod-read","town-night","town-fast-reader","town-fast-mod-read","town-crowd-reader","town-crowd-inside","town-placed-recovery","town-placed-drain","town-placed-empty","town-placed-book-read","town-placed-read","town-crowd-mod-read","town-street","town-room","town-failure","town-effect","town-loss","reader","outside","returned","origin-view","origin-reload"]:
		var restore_started := Time.get_ticks_usec()
		await _reader()
		observations.reader_usec = Time.get_ticks_usec()-restore_started
	else:
		var lights := case_mode.begins_with("lights-") or case_mode.begins_with("expiry-")
		var opened: bool
		if FileAccess.file_exists(sandbox.path_join("work-issuer")) or FileAccess.file_exists(sandbox.path_join("guide-prompt")):
			# Same disposable arrival as Clue, without a new campaign.
			opened = start_scenario()
		elif travel_review in ["play","cost","installed","loose"] or map_review!="" or stage in ["book-info-entry","book-reader-stock"] or seasonal=="room" or FileAccess.file_exists(sandbox.path_join("commerce")) or stage=="town-placed-quest" and (FileAccess.file_exists(sandbox.path_join("standing")) or FileAccess.file_exists(sandbox.path_join("membership")) and FileAccess.get_file_as_string(sandbox.path_join("membership")).strip_edges() in ["write","sorcerer","applicant"]):
			var course = load("res://tests/created_entry_cases.gd").new()
			course.host = host
			course.core = core
			course.shell = shell
			course.sandbox = sandbox
			course.stage = stage
			course.checks = checks
			course.observations = observations
			if seasonal=="room":
				course.expected_opening = preload("res://scripts/time/calendar.gd").encode({"year":405,"month":2,"day":30,"hour":13,"minute":30,"second":0,"millisecond":0}).timestamp
			core.terminal.connect(func(_result):
				course.ready_at = Time.get_ticks_usec()
				course.outcomes.append(_result.duplicate(true))
				if core.snapshot().ready: course.observations.ready_clock = core.calendar.query()
			,CONNECT_ONE_SHOT)
			course.creator.sandbox = sandbox
			host.controller.settings.effective["media/creation_videos"] = false
			await course.settle()
			if stage in ["book-info-entry","book-reader-stock"]:
				opened = await course.build("list","class-00") and await course.submit_game()
			else:
				opened = await course.build("list",("class-03" if FileAccess.get_file_as_string(sandbox.path_join("membership")).strip_edges() in ["sorcerer","applicant"] else "class-00") if FileAccess.file_exists(sandbox.path_join("membership")) else "class-16") and await course.submit_game()
			check("created applicant",true,opened)
		else: opened = start_scenario("","ph-portable-lights" if lights else "")
		if opened:
			await wait_entry()
			await frames(6)
			check("ordinary usable entry",true,core.snapshot().ready and core.gates.simulation())
			if core.snapshot().ready:
				player = core.saves.current_character()
				check("opening cave",true,(shell.placement.snapshot().position-core.world.spatial.translation).distance_to(Vector3(12.75,0.91,-41.8)) < 0.08)
				check("north",true,shell.placement.snapshot().forward.distance_to(Vector3.FORWARD) < 0.001)
				if FileAccess.file_exists(sandbox.path_join("quest-deaths")):
					var generation := await save_named("Before Tower")
					check("protected generation",true,not generation.is_empty())
					if generation.is_empty(): return result()
					write(sandbox.path_join("quest-generation.json"),JSON.stringify(generation))
					if shell.save_picker.active(): shell.save_picker.back()
					shell.render()
					select_control("Resume")
					await frames(10)
				if stage == "rdb-geometry":
					await load("res://tests/classic_dungeon_cases.gd").new().geometry(self)
				elif stage == "town-auto-geometry":
					await load("res://tests/settlement_cases.gd").new().geometry(self)
				elif stage in ["area-policy","rdb-changed","town-changed","incompatible","missing-items","high-changed","poison-changed","quick-changed","lights-changed","expiry-changed","origin-changed"]: await _incompatible()
				else: await _play()
				if stage in ["trip","growth","installed","loose"]: Mods.review_publication(self,stage)
			else: observations.start_failure = core._receipts.get(core.last_intent.id,{})
	if origin_cases != null: origin_cases.finish(self)
	core.world.crossing.observer = Callable()
	host.get_tree().process_frame.disconnect(_sample_frame)
	if (stage.begins_with("town-map") or stage.begins_with("town-fast") or stage.begins_with("rdb-markers") or stage.begins_with("town-notes")) and not result().ok:
		if shell.place_map.active(): shell.place_map.close()
		if shell.automap_view.active(): shell.automap_view.close()
	if core.snapshot().ready and not core.world.crossing.busy(): await return_title()
	if stage.begins_with("town-fast") and not observations.get("finished",[]).is_empty():
		var old: Dictionary = observations.finished[0][0]
		var travel: RefCounted = core.travel
		check("retirement clears travel and climate",true,not travel.active() and travel._draft.is_empty() and travel.fare._pending.is_empty() and core.climate.view.is_empty())
		check("retired work cannot move or pay",true,not travel.paying(old.session,old.id) and not travel.placing(old.session,old.id) and not travel.retry(shell.recovery,old.id))
	return result()

func result() -> Dictionary:
	var report := {"ok":not checks.is_empty() and checks.all(func(c: Dictionary): return c.expected == c.actual),"count":checks.size(),"checks":checks,"observations":observations,"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}
	report.fixture = "ph-crossing-v1"
	report.stage = stage
	observations.diagnostics = diagnostics
	observations.boundaries = boundaries
	observations.samples = samples
	observations.outcomes = outcomes
	return report

func _diagnostic(message: String) -> void:
	if diagnostics.size() < 16: diagnostics.append(message)

func _boundary(previous: Dictionary, current: Dictionary) -> void:
	boundaries.append({"from":previous,"to":current,"pose":shell.placement.snapshot().position,"time":core.calendar.query().timestamp})

func _finished(value: Dictionary) -> void:
	if stage.begins_with("remains-") and not value.ok:
		disposition.observe_failure(self)
	outcomes.append(value.merged({"time":core.calendar.query().timestamp}))
	measure_next = value.ok and not current_sample.is_empty()
	if not lightweight_sample: _progress("terminal "+str(value))
	if not current_sample.is_empty(): samples.append(current_sample)
	current_sample = {}

func _mark(name: String, usec: int) -> void:
	if name == "accepted":
		start_time = usec
		last_frame = usec
		fade_read = false
		current_sample = {"time":core.calendar.query().timestamp,"before":_counts()}
	current_sample[name] = usec-start_time
	if name == "owners" and stage in ["remains-open","remains-settled","remains-read"]:
		var layout: Dictionary = core.world.crossing._work.layout
		check("staged collision current before owner preflight",true,shell.dungeon_assembly.registered(layout))
	if name == "released" and stage in ["remains-open","remains-settled","remains-read"] and core.world.outdoors():
		var art: Node3D = shell.corpse_visuals
		observations.before_reveal = {"nodes":art.get_child_count(),"instances":art.instances.size(),"notices":art.notices.size()}
		check("retire dungeon remains before exterior reveal",true,art.get_child_count() == 0 and art.instances.is_empty() and art.notices.is_empty())
	if name == "reveal" and stage in ["remains-unsafe","town-loss"]:
		# The visit and arrival have committed. Lose the destination before reveal.
		core.world._ticket = {}
	if name == "placement" and stage == "origin-areas-terrain":
		terrain_candidate = weakref(core.world.crossing.destination_residency()._terrain)
		terrain_window = weakref(core.world.crossing.destination_residency()._window)
	if name == "placement" and stage == "area-terrain":
		check("source terrain survives pending return",true,core.world.residency.terrain(core.gates.session,core.world.spatial.generation()).ok)
	if name == "population":
		current_sample.slices = {"pauses":0,"frames":0,"max_sources":0,"sources":0,"work_usec":0,"max_usec":0,"max_frame_usec":0,"isolated":true}
	if name == "population_step_done":
		var stats: Dictionary = current_sample.slices
		var duration: int = current_sample.population_step_done-current_sample.population_step
		stats.work_usec += duration
		stats.max_usec = maxi(stats.max_usec,duration)
		if elevated != null and not elevated.pause_action.is_empty(): elevated.remember_requester(core)
	if name == "population_paused":
		var stats: Dictionary = current_sample.slices
		var next: int = core.world.population._batch.next
		stats.pauses += 1
		stats.max_sources = maxi(stats.max_sources,next-stats.sources)
		stats.sources = next
		if next >= 8 and elevated != null and not elevated.pause_action.is_empty():
			elevated.interrupt_return.call_deferred(self,core.world.visit.ticket())
	if name == "treasure" and elevated != null:
		current_sample.coating_decisions = core.world.visit._pending.reset.coatings.duplicate(true)
		var inputs: Dictionary = core.items.visit_custody._staged.get("inputs",{})
		if not inputs.is_empty():
			current_sample.construction = {"templates":inputs.templates.size(),"profiles":inputs.profiles.size(),"modifiers":inputs.modifiers.size()}
	if name == "collision": current_sample.peak = _counts()
	if name == "qualified":
		var art: RefCounted = core.world.visit._pending.get("appearance")
		if art != null:
			current_sample.art = {"decoded":art.decodes,"reused":art.reused,"live":shell.enemy_visuals.resources._textures.size()}
			if cancel_qualified_return:
				cancel_qualified_return = false
				if observations.entry_map.has("join_usec"):
					check("map worker belongs to this return",core.world.visit.ticket(),core.automap._fresh.get("operation"))
				_cancel_return.call_deferred(core.world.visit.ticket())
	if name == "playable":
		current_sample.after = _counts()
		current_sample.map = core.automap.measurements.duplicate()
	if stage in ["room","trip"] and rendered and name == "prepare" and samples.is_empty(): _read_frame("black")

func _read_frame(label: String) -> void:
	var shown: Image = host.get_viewport().get_texture().get_image()
	check(label+" frame",true,not shown.is_empty() and shown.save_png(sandbox.path_join(label+".png")) == OK)
	if label == "black": check("covered before geometry",true,shown.get_pixel(shown.get_width()/2,shown.get_height()/2).v < 0.01)

func _sample_frame() -> void:
	if current_sample.is_empty() and not measure_next: return
	var now := Time.get_ticks_usec()
	var sample: Dictionary = samples.back() if measure_next else current_sample
	if core.world.crossing.phase() == "constructing" and sample.has("slices"):
		var stats: Dictionary = sample.slices
		stats.frames += 1
		stats.max_frame_usec = maxi(stats.max_frame_usec,now-last_frame)
		stats.isolated = stats.isolated and core.gates.blocked("save") and not core.gates.simulation() and not core.gates.gameplay_input() and core.world.outdoors() and core.items.visit_custody.paused() and core.enemies._actors.is_empty() and core.enemies._residents.is_empty() and core.enemy_spells._states.is_empty() and core.calendar.query().timestamp == sample.time and shell._arrival_cover.color.a == 1.0
	if sample.has("slices") and sample.has("released") and not sample.slices.has("publication_frame_usec"):
		sample.slices.publication_frame_usec = now-last_frame
	sample.worst_frame = maxi(sample.get("worst_frame",0),now-last_frame)
	last_frame = now
	if measure_next:
		measure_next = false
		sample.first_playable = now-start_time
		sample.gates_released = core.gates.gameplay_input() and core.gates.simulation()
		if rendered and stage in ["origin-areas","origin-areas-terrain","origin-stock","outside"]:
			check("uncovered first playable frame",true,sample.gates_released and not is_instance_valid(shell._arrival_cover) and shell.windows.top().is_empty())
			_read_frame("first-"+stage)
		return
	if not sample.has("released") or not is_instance_valid(shell._arrival_cover): return
	var alpha: float = shell._arrival_cover.color.a
	if alpha < 1.0 and not sample.has("fading"): sample.fading = now-start_time
	if alpha > 0.0 and alpha < 0.55 and not fade_read:
		fade_read = true
		if stage in ["room","trip"] and rendered and samples.size() < 2: _read_frame("fade-"+str(samples.size()))

func _observe_frames(label: String) -> void:
	var first := Time.get_ticks_usec()
	var last := first
	var worst := 0
	for tick in 30:
		await host.get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst,now-last)
		last = now
	observations[label] = {"frames":30,"elapsed":last-first,"worst":worst,"settled":_counts()}

func _counts() -> Dictionary:
	if lightweight_sample: return {"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
	var loc: Node = shell.dungeon_assembly
	var roots := 0
	var bodies := 0
	for root: Node in [loc._live,loc._prepared_root]:
		if is_instance_valid(root):
			roots += 1
			bodies += root.find_children("*","PhysicsBody3D",true,false).size()
	return {"roots":roots,"bodies":bodies,"actors":core.enemies.placement._bodies.size(),"targets":core.interactions._targets.size(),"move":shell.placement._receipts.size(),"loc":loc._receipts.size(),"callbacks":loc.geometry_committed.get_connections().size(),"visit_slots":core.world.population.state.get("sources",{}).size(),"piles":core.world.treasure.records.size()}

func _progress(label: String) -> void:
	write(sandbox.path_join("progress.json"),JSON.stringify({"stage":stage,"phase":label,"diagnostics":diagnostics,"position":shell.placement.snapshot().get("position"),"checks":checks.slice(-4)}))

func _door() -> Dictionary:
	return shell.dungeon_assembly.traversal_binding(core.world._ticket,doorway)

func _approach(opening := false, checkpoint := Vector3.INF) -> bool:
	if stage == "journey": return await _journey()
	var loc: Node = shell.dungeon_assembly
	var scope: String = core.snapshot().session
	var point := checkpoint
	if not point.is_finite():
		var door := _door()
		if not door.ok: return false
		point = door.position-core.world.spatial.translation+door.normal*1.45
		point.y = 39.32
	if stage == "origin-physical": point = Vector3(42.25,26.52,-27.86)
	if opening: point = Vector3(12.75,0.91,-41.8)
	if checkpoint.is_finite(): point = checkpoint
	if stage == "room": point = Vector3(26.17,39.32,-21.62)
	if stage == "bend": point = Vector3(33.14,39.32,-3.42)
	if stage == "upper": point = Vector3(46,32.92,-26.7)
	if stage == "corridor": point = Vector3(47.76,7.32,-41.3)
	# Controlled source pose for a short refusal, load or timing probe. MOVE
	# still verifies the whole capsule. Never used for either destination.
	if not shell.ground.retry_activity().ok: return false
	var hold: int = core.gates.acquire("fixture-approach",scope,["simulation","input"])
	var anchor := {"id":"anchor-1","actor":core.player_actor,"layout":core.world._state.layout,"frame":Frame.FRAME,"position":Context.vector(point),"facing":{"version":1,"yaw":0.0,"pitch":0.0},"effect":"recall","signature":"a".repeat(64)}
	core.recall._anchor = anchor
	core.recall._pending = {"phase":"arriving","token":{"session":scope}}
	var arrived: Dictionary = shell.placement.recall_arrival(core.recall,anchor)
	core.recall._pending = {}
	core.recall._anchor = {}
	core.gates.release(hold,"fixture-approach")
	observations.controlled_approach = arrived
	await frames(10)
	if stage == "upper" and arrived.ok: return await _upper_path()
	if stage == "room" and arrived.ok: return await _exit_room()
	if stage == "bend" and arrived.ok: return await _bend()
	if stage == "corridor" and arrived.ok: return await _journey(5)
	return arrived.ok and is_instance_valid(loc)

func _aim_door() -> bool:
	var door := _door()
	if not door.ok: return false
	aim(door.position)
	await frames(3)
	var t: Dictionary = core.interactions.target()
	# A randomly selected tall pile can intercept the centre ray from
	# the normal 0.8 m landing. Aim at the upper door without moving the
	# player, choosing the sprite or suppressing the real pile collider.
	if core.world.outdoors() and t.ok and core.world.piles.records.has(t.target.id):
		observations.pile_in_front = core.world.piles.records[t.target.id].appearance
		aim(door.position+Vector3.UP*0.60)
		await frames(3)
		t = core.interactions.target()
	observations.last_aim = {"target":t.get("target",{}).get("id"),"position":shell.placement.snapshot().position,"door":door.position,"mode":core.interactions.mode,"gates":core.gates._holds.duplicate(true),"ground":shell.ground.reason,"hit":t.get("target",{}).get("hit"),"current":t.ok and core.interactions.passage_current(t.target)}
	return t.ok and t.target.id == doorway and core.interactions.passage_current(t.target)

func _cross(intent: String, success := true) -> bool:
	_progress("aim "+intent)
	var ready := await _aim_door()
	check("actual plane within reach "+intent,true,ready)
	if not ready: return false
	var count := outcomes.size()
	var events := boundaries.size()
	var original: Dictionary = core.world._state.visit.duplicate(true)
	var when: int = core.calendar.query().timestamp
	await activate_door()
	for tick in 1200:
		if outcomes.size() > count or core.world.crossing.phase() == "recovery": break
		await host.get_tree().process_frame
		if tick == 15 and not core.world.crossing.busy(): break
		if tick == 2 and core.world.crossing.busy(): check("exclusive save and input suspension",true,core.gates.blocked("save") and not core.gates.gameplay_input() and not core.gates.simulation())
	observations.last_interaction = core.interactions.last_result
	observations.phase = core.world.crossing.phase()
	check("one terminal result "+intent,count+1,outcomes.size())
	if outcomes.size() != count+1: return false
	check("expected crossing result "+intent,success,outcomes.back().ok)
	check("one boundary on success only",events+int(success),boundaries.size())
	if outcomes.back().ok != success: return false
	check("no unfinished map preparation "+intent,true,core.automap._fresh.is_empty())
	if not success: check("failed transition retained visit",original,core.world._state.visit)
	if success:
		check("no calendar debt during preparation and fade",samples.back().time,outcomes.back().time)
		var milliseconds := 500 if intent == "enter" else (1500 if events == 0 else 700)
		var elapsed: int = samples.back().playable-samples.back().reveal
		check("complete fade after covered join",true,elapsed >= milliseconds*1000 and samples.back().has("fading"))
		check("current handoff only",1,shell.placement._receipts.size())
		check("one assignment",1,shell.dungeon_assembly._receipts.size())
		check("timestamp advances only on ordinary frames",true,when <= outcomes.back().time)
		check("same character",player,core.saves.current_character())
		check("reset only due outside",intent == "exit",core.world._state.visit.reset_due_after_departure)
		check("geography valid",true,core.world.geography(core.gates.session).ok)
		var door := _door()
		check("destination plane available",true,door.ok)
		if not door.ok: return false
		check("faces away",true,shell.placement.snapshot().forward.dot(door.normal) > 0.999)
		if intent == "exit":
			check("retired hostile attacks released",true,core.combat._states.is_empty() and core.combat._outcomes.is_empty())
			var expected_distance := 1.2 if case_mode == "loose" else (0.8 if case_mode == "installed" else 0.4)
			check("actual offset from published entrance",true,absf((shell.placement.snapshot().position-door.position).dot(door.normal)-expected_distance) < 0.002)
			check("departed actor bodies gone",0,core.enemies.placement._bodies.size())
		else:
			check("new visit",true,original.id != core.world._state.visit.id)
			check("ordinary Start","record-00118",shell.placement.snapshot().marker.record)
			check("full composition returned",[42,8],[core.world.population.state.sources.size(),core.world.treasure.records.size()])
			var stats: Dictionary = samples.back().slices
			check("covered source batches on separate frames",true,stats.pauses > 1 and stats.frames == stats.pauses and stats.max_sources <= core.world.population.SLICE_SOURCES and stats.sources == 42)
			check("no partial delivery or calendar while paused",true,stats.isolated)
			check("return cursor and candidate released",true,core.world.population._batch.is_empty() and core.world.visit._pending.is_empty() and core.items.visit_custody._staged.is_empty())
			check("current automap and entrance on return",true,core.automap.current(core.gates.session) and not core.automap.memory.current().entrance.is_empty())
			if stage == "room":
				var sample: Dictionary = samples.back()
				check("same map coverage",observations.entry_map.segments,sample.map.get("segments"))
				if observations.entry_map.has("join_usec"):
					check("returned map adopted from worker",true,sample.map.has("join_usec"))
				check("warm classic images reused",true,sample.art.reused > 0 and sample.art.reused <= sample.art.live)
				check("all stock opening images qualified",760,sample.art.reused+sample.art.decoded)
	await frames(8)
	check("play resumed",true,core.gates.simulation() and shell.ground.reason.is_empty())
	if success and stage in ["trip","growth","disposition"]:
		var outside := intent == "exit"
		var audio: Node = shell.local_audio
		check("current music site","" if outside else core.world._state.location,core.world.music_site(core.gates.session))
		if is_instance_valid(shell.dungeon_music):
			check("actual music context",core.world.music_context(core.gates.session),shell.dungeon_music._context)
		check("no indoor ambience outdoors",not outside,audio.get_node("DungeonAmbience").is_processing())
		check("scenery audio belongs to current layout",{} if outside else core.world._ticket,audio.get_node("DungeonSceneryAudio")._ticket)
		if outside:
			check("outdoor rest has an honest reason","site",core.rest.query("timed").get("reason"))
			check("no dormant map layer",true,not core.automap.ensure().ok and not shell.automap_view.active() and shell.windows.top().is_empty())
		check("first playable frame after hold",true,samples.back().gates_released)
	return core.gates.simulation()

func _play() -> void:
	if seasonal=="shift":
		# Register before mounting the exterior, to bracket only presentation.
		core.calendar.settled.connect(load("res://tests/seasonal_cases.gd").before_display.bind(self))
	if stage.begins_with("remains-"):
		await disposition.play(self)
		return
	observations.initial = _counts()
	observations.entry_map = core.automap.measurements.duplicate()
	observations.entry_usec = core.provider.timings.get("entry_usec")
	if stage == "discovery-stock":
		await Discovery.new().stock(self)
		check("stock discovery generation ready",true,expected.has("reader"))
		return
	if case_mode.begins_with("expiry-"):
		check("outdoor course settled",true,await disposition.play(self))
		disposition = null
		return
	if case_mode.begins_with("lights-"):
		check("portable lights stage settled",true,await disposition.play(self))
		disposition = null
		if shell.lantern_picker.active(): shell.lantern_picker.close()
		if shell.inventory_view.active():
			if not shell.inventory_view.feedback.is_empty(): shell.inventory_view.dismiss_feedback()
			shell.inventory_view.close()
		return
	if stage == "inventory":
		check("stock Inventory refresh",true,await load("res://tests/inventory_refresh_cases.gd").new().run(self))
		return
	if case_mode.begins_with("quick-"):
		check("quick-use stage settled",true,await disposition.play(self))
		return
	if stage in ["poison-play","poison-immediate"]:
		Poison.quick(self)
		return
	if stage == "room":
		observations.initial_bindings = shell.dungeon_assembly.presentation.resource_counts().bindings
		check("no model reuse before first visit",0,shell.dungeon_assembly.measurements.reused_models)
	if stage in ["trip","growth"]: await _observe_frames("idle")
	check("qualified doorway",true,_door().ok)
	if not _door().ok: return
	if elevated != null:
		await elevated.play(self)
		return
	if stage.begins_with("book-"):
		check("carried book course",true,await disposition.setup(self))
		return
	if stage == "special-stock":
		var stock := preload("res://tests/special_loot_visit.gd").new()
		check("actual ordinary entry stock course",true,await stock.stock(self))
		return
	if stage in ["special","special-mod","special-items","special-powers"]:
		var settled: bool = await disposition.setup(self)
		check("settled rare action course",true,settled)
		if not settled or not checks.all(func(row): return row.expected == row.actual) or stage in ["special-items","special-powers"]: return
	if stage in ["disposition","loose","installed"]:
		disposition = load("res://tests/ph_visit_checks.gd").new()
		if not await disposition.setup(self): return
		if not checks.all(func(row): return row.expected == row.actual): return
	if origin_cases != null and not await origin_cases.indoor(self): return
	if map_review=="play" and not await load("res://tests/map_cases.gd").new().dungeon(self): return
	if map_review=="installed" and not await map_factory.browse_inside(self): return
	var approached := await _approach()
	check("controlled or walked arch approach",true,approached)
	if not approached:
		observations.approach_stop = {"state":core.snapshot(),"holds":core.gates._holds.duplicate(true),"window":shell.windows.top().get("window",""),"pose":shell.placement.snapshot().get("position"),"nearby":_nearby()}
		if core.snapshot().ready: observations.approach_stop.pools = core.actors.vital_projection(core.snapshot().session,core.player_actor).get("current",{})
		return
	if stage == "delay": await _delay(); return
	if not await _aim_door(): check("actual arch at approach",true,false); return
	if stage in ["trip","growth"]: await _observe_frames("approach")
	if rendered and travel_review!="cost": await capture(host,"approach")
	if stage=="smoke" and FileAccess.file_exists(sandbox.path_join("automap-arch")):
		await load("res://tests/automap_crossing.gd").new().arch(self)
		return
	if stage in ["smoke","bend","upper","corridor"]: return
	if origin_cases != null:
		await origin_cases.play(self)
		return
	if stage in ["writer","special","special-mod"]:
		if not await _save("reader"): return
	if stage == "disposition":
		core.world.visit.faults.exit = true
		if not await _cross("exit",false): return
		core.world.visit.faults.clear()
	if not await _cross("exit"): return
	if stage.begins_with("rdb-"):
		await load("res://tests/classic_dungeon_cases.gd").new().outside(self)
		return
	if stage.begins_with("town-"):
		if seasonal!="":
			await load("res://tests/seasonal_cases.gd").new().outside(self,false)
			return
		if stage == "town-pace-writer":
			await load("res://tests/town_pace_cases.gd").new().writer(self)
			return
		if stage == "town-night-writer":
			await load("res://tests/town_night_cases.gd").new().writer(self)
			return
		if stage.begins_with("town-fast"):
			await load("res://tests/fast_travel_cases.gd").new().outside(self,false)
			return
		if stage.begins_with("town-crowd"):
			await load("res://tests/civilian_cases.gd").new().outside(self)
			return
		if FileAccess.file_exists(sandbox.path_join("membership")):
			await load("res://tests/membership_cases.gd").new().hall(self)
			return
		if FileAccess.file_exists(sandbox.path_join("commerce")):
			await load("res://tests/merchant_cases.gd").new().shop(self,false)
			return
		if stage.begins_with("town-keeper"):
			await load("res://tests/keeper_cases.gd").new().outside(self)
			return
		if stage.begins_with("town-placed"):
			await load("res://tests/placed_cases.gd").new().outside(self)
			return
		await load("res://tests/settlement_cases.gd").new().outside(self)
		return
	if disposition != null: await disposition.check_outside(self)
	if stage == "room":
		var models: Dictionary = shell.dungeon_assembly._map_runtime.get("models",{}).get("buffers",{})
		observations.outdoor_models = {"count":models.size(),"serialized_bytes":var_to_bytes(models).size()}
		check("non-door model inputs outdoors",136,models.size())
	if rendered: await capture(host,"outside")
	if rendered and stage == "room": await _check_daylight()
	if not await _walk_outside(): return
	if stage in ["writer","special","special-mod","installed","loose"]:
		if not await _save("outside"): return
	if not await _aim_door(): check("return doorway",true,false); return
	if rendered: await capture(host,"entrance")
	if stage in ["disposition","special","special-mod"]:
		disposition.before_retry(self)
		core.world.visit.faults.after_assignment = true
		if not await _cross("enter",false): return
		core.world.visit.faults.clear()
		if not disposition.check_retry(self): return
	if not await _cross("enter"): return
	if disposition != null: await disposition.check_return(self)
	if stage == "room":
		geometry_checks()
		check("verified classic model inputs reused",136,shell.dungeon_assembly.measurements.reused_models)
		check("arch topology decoded from source",1,shell.dungeon_assembly.measurements.unique_resource_decodes)
		check("no staged item validation left",true,core.items.visit_custody._staged.is_empty())
		var loc: Node = shell.dungeon_assembly
		check("only current material bindings",observations.initial_bindings,loc.presentation.resource_counts().bindings)
		var placed: Node = loc._map_runtime.sources.values()[0].node.get_ref()
		check("duplicate binding rejected","already_bound",loc.presentation.bind_root(placed).get("kind"))
		# Compare the actual assignments offline, after the measured frame.
		var treasure: Dictionary = core.world.treasure.records.duplicate(true)
		# Pile artwork uses independent cosmetic entropy on a new visit.
		for record: Dictionary in treasure.values(): record.erase("appearance")
		var segments := PackedStringArray()
		for id: String in core.automap._index.segments:
			segments.append(id)
			segments.append(core.automap._index.segments[id].compatibility)
		var digest := preload("res://scripts/data/variant_resolution.gd")
		observations.visit_results = {
			"population":digest.digest(core.world.population.state.sources),
			"treasure":digest.digest(treasure),
			"items":digest.digest(core.items._possessions),
			"segments":",".join(segments).sha256_text(),
			"geometry":shell.dungeon_assembly._committed.geometry_version,
		}
		preload("res://tests/ph_stronghold_cases.gd").check_classic_return(self)
	if rendered:
		await capture(host,"returned")
		if stage == "room":
			check("indoor view released the outdoor sky",true,host.controller.providers.view_composition.world.transparent_bg)
		if await _aim_door(): await capture(host,"returned-arch")
	if stage in ["writer","special","special-mod","installed","loose"]:
		if not await _save("returned"): return
	if stage in ["trip","disposition","growth"]:
		if not await _cross("exit"): return
		if not await _walk_outside(): return
		if not await _cross("enter"): return
		check("bounded repeated handoff",samples[-3].after,samples.back().after)
		if stage == "disposition": await _lost_source()

func _check_daylight() -> void:
	# A clear patch above the treeline in the fixed stock landing view.
	# The isolated physical probe cannot catch gameplay viewport alpha.
	var view: Node = host.controller.providers.view_composition
	var frame: Image = host.get_viewport().get_texture().get_image()
	var point := Vector2i(frame.get_width()/8,frame.get_height()/12)
	var sky := frame.get_pixelv(point)
	observations.daylight = {"stock":sky}
	check("stock gameplay sky visible",true,sky.b > 0.4 and sky.b > sky.r)
	check("stock sky uses one world pass",SubViewport.UPDATE_DISABLED,view.sky.render_target_update_mode)
	var stock: Dictionary = view.configuration.duplicate(true)
	var filtered: Dictionary = stock.duplicate(true)
	filtered.color = "posterization"
	filtered.sky = false
	check("geometry-only filter applied",true,view.apply_configuration(filtered).ok)
	await frames(6)
	var excluded: Color = host.get_viewport().get_texture().get_image().get_pixelv(point)
	observations.daylight.excluded = excluded
	check("unfiltered sky visible with geometry-only reduction",true,excluded.b > 0.4 and absf(excluded.b-sky.b) < 0.03)
	check("stock view restored",true,view.apply_configuration(stock).ok)
	await frames(3)

func _walk_outside() -> bool:
	var origin: Vector3 = shell.placement.snapshot().position
	key(KEY_W,true)
	await frames(21)
	key(KEY_W,false)
	await frames(3)
	if stage in ["trip","growth","journey"]:
		key(KEY_D,true)
		await frames(11)
		key(KEY_D,false)
		await frames(3)
		check("approach from off axis",true,absf((shell.placement.snapshot().position-origin).dot(_door().normal.cross(Vector3.UP))) > 0.4)
	var moved: Vector3 = shell.placement.snapshot().position
	observations.walked_metres = moved.distance_to(origin)
	check("outdoor movement under normal input",true,moved.distance_to(origin) > 0.5 and shell.ground.reason.is_empty())
	return moved.distance_to(origin) > 0.5

func _journey(start_leg := 0) -> bool:
	# Delivered ordinary cave and central stair legs, then the actual source
	# lever and lift. This stage never installs a special spawn or Recall.
	var leg := start_leg
	var steps := [
		Vector3(23.4,0.92,-19.2),Vector3(18.5,7.32,-16),Vector3(47.8,7.32,-10),
		Vector3(47.9,7.32,-26.4),Vector3(47.9,7.32,-41.4),Vector3(35,7.32,-41.6),Vector3(23.5,7.32,-41.6),
		Vector3(22,7.32,-22.7),Vector3(3.2,7.32,-21.0),Vector3(3.2,13.72,-11.7),
		Vector3(25,13.72,-25.6),Vector3(38.8,26.52,-25.6),Vector3(43,26.52,-27.9)]
	for point: Vector3 in steps.slice(start_leg):
		_progress("ordinary stair approach "+str(point))
		if leg in [2,7,10] and not await physical_course.cast(self,"starter-invisibility-true",160+leg): return false
		# Cover the two exposed halls while concealment lasts. Run and
		# casting use the same fatigue, spell points and timing as play.
		var run_hall := leg in [7,8,10,11]
		if run_hall: key(KEY_SHIFT,true)
		var reached := await _straight_stair(point) if leg == 9 else await ordinary_approach(point)
		if run_hall: key(KEY_SHIFT,false)
		observations[str(point)] = {"plan":observations.get("route_plan",{}),"actual":shell.placement.snapshot().get("position"),"nearby":_nearby()}
		check("walking "+str(point),true,reached)
		if not reached: return false
		observations[str(point)].pools = core.actors.vital_projection(core.snapshot().session,core.player_actor).current.duplicate()
		if leg >= 10 and not await _heal_on_route(170+leg): return false
		leg += 1
	var boarded := await _board_lift()
	check("walk onto current throne platform",true,boarded)
	if not boarded: return false
	var mechanisms: Node = shell.dungeon_assembly.mechanism_owner()
	var lever: Dictionary = mechanisms._states["placement-00001/record-00301"]
	var plate: Dictionary = mechanisms._states["placement-00001/record-00304"]
	await frames(33)
	for attempt in 3:
		if not core.snapshot().ready: return false
		aim(lever.node.global_transform*lever.centre)
		await frames(2)
		await activate_door()
		observations["lever-"+str(attempt)] = {"position":shell.placement.snapshot().position,"response":core.interactions.last_result,"nearby":_nearby()}
		if not plate.motion.is_empty() or plate.open: break
		await frames(20)
	check("lever engages the actual platform",true,not plate.motion.is_empty() or plate.open)
	if plate.motion.is_empty() and not plate.open: return false
	_progress("on the throne lift")
	# The platform waits for genuine clearance. If a flyer obstructs the
	# west lip, sidestep on the deck as in the lift course. Continue to
	# the actual endpoint even when a temporary stop extended the trip.
	var blocked_frames := 0
	for tick in 1200:
		await host.get_tree().physics_frame
		if not core.snapshot().ready or (plate.open and plate.motion.is_empty()): break
		if plate.blocked:
			blocked_frames += 1
			if blocked_frames == 24:
				var point: Vector3 = shell.placement.snapshot().position
				await walk_path([Vector3(42.42,point.y,-26.77)],0.06)
	await frames(6)
	observations.lift = {"position":shell.placement.snapshot().get("position"),"blocked":plate.get("blocked"),"session":core.snapshot().phase,"blocked_frames":blocked_frames}
	var raised: bool = core.snapshot().ready and plate.open and plate.motion.is_empty() and shell.placement.snapshot().position.y > 32.5
	check("rider reached upper endpoint",true,raised)
	if not raised: return false
	var upper := [Vector3(42.2,33.01,-26.7),Vector3(43.2,33.01,-26.7),Vector3(44.1,33.01,-26.7),Vector3(45,32.92,-26.7),Vector3(46,32.92,-26.7)]
	if not await walk_path(upper,0.08): return false
	if not await _heal_on_route(210): return false
	_progress("upper landing")
	return await _upper_path()

func _board_lift() -> bool:
	# A bat can occupy the left side of the step. Approach from farther
	# back, then steer toward the centre instead of walking into its flank.
	for attempt in 3:
		if not core.snapshot().ready or not core.gates.simulation(): return false
		if attempt > 0: await walk_path([Vector3(42.85,26.52,-28.4)],0.09)
		await walk_path([Vector3(42.25,26.52,-27.86)],0.06)
		var pose: Vector3 = shell.placement.snapshot().position
		aim(Vector3(42.18,pose.y+0.64,-26.5))
		await frames(2)
		key(KEY_W,true)
		for tick in 150:
			await host.get_tree().physics_frame
			if not core.snapshot().ready: break
			pose = shell.placement.snapshot().position
			if pose.y > 27.3 and not shell.placement.air.airborne: break
			if attempt == 2 and tick == 2: key(KEY_SPACE,true)
			if attempt == 2 and tick == 4: key(KEY_SPACE,false)
			if pose.z >= -26.65: key(KEY_W,false)
		key(KEY_W,false)
		key(KEY_SPACE,false)
		await frames(4)
		observations["board-"+str(attempt)] = {"position":shell.placement.snapshot().get("position"),"nearby":_nearby(),"phase":core.snapshot().phase}
		if core.snapshot().ready and shell.placement.snapshot().position.y > 27.3 and not shell.placement.air.airborne: return true
	return false

func _heal_on_route(sequence: int) -> bool:
	# Leave the last five points of the stock 25 for the exit chamber.
	if not core.snapshot().ready: return false
	var pools: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor).current
	if pools.health >= 35 or pools.magicka < 10: return true
	return await physical_course.cast(self,"starter-lesser-healing",sequence)

func _straight_stair(point: Vector3) -> bool:
	# Walk the actual steep flight continuously. A sparse path grid can
	# sample both sides of one riser while skipping its intermediate support.
	var start: Vector3 = shell.placement.snapshot().position
	var heading := Vector3(point.x-start.x,0,point.z-start.z).normalized()
	aim(start+heading*10+Vector3.UP*0.7)
	await frames(2)
	key(KEY_W,true)
	for tick in 300:
		await host.get_tree().physics_frame
		if not core.snapshot().ready or not shell.ground.reason.is_empty(): break
		if (shell.placement.snapshot().position-point).dot(heading) >= 0: break
	key(KEY_W,false)
	await frames(2)
	return core.snapshot().ready and shell.placement.snapshot().position.distance_to(point) < 0.35

func _nearby() -> Array:
	var result := []
	if not core.snapshot().ready: return result
	for id: String in core.enemies.placement._bodies:
		var node: Node3D = core.enemies.placement._bodies[id].node
		if node.global_position.distance_to(shell.placement.snapshot().position) < 3.0: result.append([id,node.global_position])
	return result

func _upper_path() -> bool:
	# Anchor the two stair flights, the westward turn, then follow the
	# corridor into the exit chamber. Never push bodies or waive blockers.
	var route := preload("res://tests/automap_ph_route.gd").new()
	route.h = self
	route.walking = self
	for mark: Vector3 in [Vector3(48,32.92,-13.8),Vector3(48,36.12,-3.2),Vector3(33.2,39.32,-3.2)]:
		_progress("upper approach "+str(mark))
		var path: Array = route.focused_path(mark)
		observations[str(mark)] = {"plan":observations.focused_route,"from":shell.placement.snapshot().position,"path":path,"nearby":_nearby()}
		if path.is_empty():
			path = plan(mark,0.23,0.15)
			observations[str(mark)].backup = observations.route_plan
			if path.is_empty():
				var nearest: Array = route_nodes.values()
				nearest.sort_custom(func(a: Vector3,b: Vector3): return a.distance_squared_to(mark) < b.distance_squared_to(mark))
				observations.closest = nearest.slice(0,3)
				return false
		if not await walk_path(path,0.08):
			observations.top = {"position":shell.placement.snapshot().get("position"),"nearby":_nearby()}
			if not await ordinary_approach(mark): return false
	return await _bend()

func _bend() -> bool:
	_progress("upper bend")
	if not await physical_course.cast(self,"starter-invisibility-true",220): return false
	# Approach the chamber along the upper hall. The moving creatures in
	# the doorway can invalidate the route while the character walks it.
	var route := preload("res://tests/automap_ph_route.gd").new()
	route.h = self
	route.walking = self
	var end := Vector3(26.17,39.32,-21.62)
	if not await _level_walk([Vector3(17.57,39.32,-19.02),Vector3(17.57,39.32,-19.42),Vector3(24.57,39.32,-26.42),Vector3(25.17,39.32,-26.42),Vector3(26.17,39.32,-25.22),end]):
		observations.bend_attempts = []
		for attempt in 4:
			if not core.snapshot().ready or not core.gates.simulation(): return false
			var detour: Array = route.focused_path(end)
			observations.bend_attempts.append({"plan":observations.focused_route,"nearby":_nearby()})
			if not detour.is_empty() and await walk_path(detour,0.08): break
			if attempt == 3: return false
			if detour.is_empty():
				# Back away and let a pursuing enemy clear the door.
				key(KEY_S,true)
				await frames(19)
				key(KEY_S,false)
				await frames(4)
	return await _exit_room()

func _level_walk(corners: Array) -> bool:
	var path := []
	var origin: Vector3 = shell.placement.snapshot().position
	for corner: Vector3 in corners:
		var count := maxi(1,ceili(origin.distance_to(corner)/1.5))
		for step in range(1,count+1): path.append(origin.lerp(corner,float(step)/count))
		origin = corner
	if await walk_path(path,0.1): return true
	observations.room_block = {"position":shell.placement.snapshot().get("position"),"state":core.snapshot().phase,"nearby":_nearby()}
	return false

func _exit_room() -> bool:
	_progress("exit chamber")
	observations.room_entry = core.actors.vital_projection(core.snapshot().session,core.player_actor).current.duplicate()
	var door := _door()
	var target: Vector3 = door.position+door.normal*1.6
	target.y = 39.32
	var walked := await _level_walk([Vector3(26.17,39.32,-15.4),target])
	if not walked and core.snapshot().ready and core.gates.simulation(): walked = await ordinary_approach(target)
	return walked

func _facts() -> Dictionary:
	var scope: String = core.snapshot().session
	var w: RefCounted = core.world
	var map: Dictionary = core.automap.memory.dungeon(w._state.get("traversal",{}).get("site",w._state.area.get("parent_site",w._state.location)),w._state.get("traversal",{}).get("dungeon",w._state.layout))
	var actor: Dictionary = core.actors.projection(scope,core.player_actor).record
	var special := {}
	if case_mode in ["special","special-mod"]:
		for r: Dictionary in core.items._possessions.values():
			if r.state.enchanted or r.kind in core.items.Data.SPECIAL_TYPES:
				special[core.items._id_key(r.id)] = [r.profile,r.quantity,r.condition,r.state.duplicate(true),r.custody.duplicate(true)]
	if case_mode in Poison.MODES: special = Poison.facts(core)
	if case_mode in ["quick-writer","lights-writer","lights-mod","lights-changed"]: special = disposition.facts(core)
	if case_mode.begins_with("expiry-"): special = disposition.facts(core)
	var facts := {"markers":elevated.facts(self) if elevated != null else {},"special":special,"character":core.saves.current_character(),"point":Context.vector(shell.placement.snapshot().position),
		"visit":w._state.visit.duplicate(true),"area":w._state.area.kind,"layout":w._state.layout,
		"route":w._state.get("traversal",{}).duplicate(true),"dormant":w.visit.dormant.size(),
		"geography":w.geography(scope),"residents":core.enemies.placement._bodies.size(),
		"population":[] if w.visit.unvisited(w._state) else w.population.state.sources.keys(),"loot":w.treasure.records.keys(),
		"piles":w.piles.records.keys(),"current":actor.current.duplicate(true),"notes":map.get("notes",{}).size(),
		"highlights":map.get("highlights",{}).size(),"equipment":core.interactions._context.inventory.duplicate(true)}
	if seasonal!="": facts["time_saved"] = core.calendar.query().timestamp
	if case_mode == "town-world":
		facts["ground"] = w.piles.snapshot()
		facts["deposits"] = core.items.outdoor.snapshot()
		facts["assignments"] = w._state.knowledge.discovery.assignments.duplicate(true)
		facts["labels"] = w._state.knowledge.discovery.labels.duplicate(true)
	if case_mode in ["town-notes","rdb-gate","town-world"]:
		facts.map_state = core.automap.memory.state.duplicate(true)
	if stage.begins_with("town-"):
		if stage.begins_with("town-fast"): facts.merge(load("res://tests/fast_travel_cases.gd").facts(self))
		if stage.begins_with("town-crowd") or stage.begins_with("town-fast"):
			facts["pedestrians"] = core.civilians.persistence.snapshot()
		facts["effect_sources"] = core.timed_effects._states.get(core.player_actor,{}).duplicate(true)
		if case_mode.begins_with("town-map"):
			facts["assignments"] = w._state.knowledge.discovery.assignments.duplicate(true)
			facts["labels"] = w._state.knowledge.discovery.labels.duplicate(true)
		facts["entry_knowledge"] = w._state.knowledge.get("discovery",{}).get("buildings",{}).duplicate(true)
		facts["game_time"] = core.calendar.query().timestamp
		if w._state.area.kind == "building":
			facts["room_disclosure"] = core.automap.memory.current().discovery.duplicate(true)
			facts["room_notes"] = core.automap.memory.current().notes.duplicate(true)
			facts["room_highlights"] = core.automap.memory.current().highlights.duplicate(true)
	return facts

var payload_layers := {}

func _measure_native_cost(enabled: bool) -> Callable:
	if not enabled: return func(): pass
	var tree := host.get_tree() as SceneTree
	var sample := {"gap_us":0,"last":Time.get_ticks_usec(),"phases":{},"start_bytes":OS.get_static_memory_usage()}
	var tick := func():
		var now := Time.get_ticks_usec()
		sample.gap_us = maxi(sample.gap_us,now-sample.last)
		sample.last = now
	var progress := func(event: Dictionary):
		sample.phases[event.kind] = Time.get_ticks_usec()
	tree.process_frame.connect(tick)
	core.saves.progress.connect(progress)
	return func():
		tick.call()
		tree.process_frame.disconnect(tick)
		core.saves.progress.disconnect(progress)
		sample.erase("last")
		sample.end_bytes = OS.get_static_memory_usage()
		observations.native_cost = sample

func _save(label: String) -> bool:
	_progress("save "+label)
	if stage == "origin-areas-terrain" and label == "outside":
		var window: RefCounted = core.world.residency._window
		observations.prefetch_save = origin_cases._window_state(window)
		check("settled save begins with only optional work pending",true,window.pending() and not window.required_status.pending and not core.world.residency.waiting() and not core.gates.blocked("save"))
		if not result().ok: return false
	terminals.clear()
	var finish_sample := _measure_native_cost(label=="occupied" and stage=="town-placed-quest")
	var save_started := Time.get_ticks_usec()
	var identity: Dictionary = await save_named("Crossing "+label)
	observations["save_"+label+"_us"] = Time.get_ticks_usec()-save_started
	finish_sample.call()
	check("settled save "+label,true,not identity.is_empty())
	if identity.is_empty():
		observations.world_failure = core.world.capture_records(core.provider,core.snapshot().session).get("reason","")
		return false
	expected.mode = case_mode
	expected[label] = {"identity":identity,"state":_facts()}
	var captured: Dictionary = core.world.capture_records(core.provider,core.snapshot().session)
	check("captured current presence "+label,true,captured.ok)
	if captured.ok:
		if stage.begins_with("rdb-"):
			for field in ["doorway","site","dungeon","serial"]:
				var invalid: Dictionary = captured.payload.duplicate(true)
				invalid.traversal[field] = 2 if field == "serial" else "wrong"
				check("reject forged traversal "+field,false,core.world.save_validate(invalid).ok)
		if stage.begins_with("town-"):
			var town := "Crossroads" if case_mode in ["town-mod","town-loose"] else ("Burgley" if case_mode in ["town-auto","town-map-mod","town-fast-writer","town-fast-mod","town-night-writer"] else "Gothway Garden")
			if stage in ["town-world-read","town-world-many"] and label=="outside": town = "Privateer's Hold"
			if seasonal!="": town = "Gothway Garden"
			check("public save label "+label,town,captured.labels.known_location)
			if case_mode.begins_with("town-map"): load("res://tests/map_cases.gd").preflight(self,captured.payload)
			if case_mode.begins_with("town-fast"):
				var broken: Dictionary = captured.payload.duplicate(true)
				broken.weather.groups["Woodlands"] = "NotAClimate"
				if label == "occupied":
					check("invalid retained outdoor weather row",false,core.climate.links(broken,core.calendar.query()))
				else:
					check("invalid weather row",false,core.world.save_validate(broken).ok)
				broken.weather = {"schema":"local-static-weather-v1","id":"dry","revision":1,"provenance":{"source":"test"}}
				check("static weather cannot replace a daily result",false,core.world.save_validate(broken).ok)
				broken.weather = captured.payload.weather.duplicate(true)
				broken.weather.id = "Sunny" if broken.weather.id!="Sunny" else "Rain"
				if label == "occupied":
					check("indoor ID cannot be an outdoor sky",false,core.world.save_validate(broken).ok)
				else:
					check("wrong local sky",false,core.climate.links(broken,core.calendar.query()))
				broken.weather = captured.payload.weather.duplicate(true)
				broken.weather.day += 1
				check("wrong date",false,core.climate.links(broken,core.calendar.query()))
			if label == "occupied":
				for field: String in ["placement","entrance","return_id","instance","host","visit"]:
					var bad_child: Dictionary = captured.payload.duplicate(true)
					bad_child.area[field] = "changed"
					check("reject forged "+field,false,core.world.save_validate(bad_child).ok)
		if expected.has("discovered"):
			var wrong: Dictionary = captured.payload.duplicate(true)
			wrong.knowledge.discovery.character = "not-a-character"
			check("invalid discovery character refused",false,core.world.save_validate(wrong).ok)
			var local: Dictionary = core.automap.memory.state.duplicate(true)
			local.owner = "99" if captured.payload.knowledge.discovery.character != "99" else "98"
			check("valid but foreign LOC profile refused before hydration",true,core.automap.save_validate(local).ok and not core.automap.save_validate_links({"base/world":captured.payload,"base/automap":local,"base/character":{"player":core.player_actor}}).ok)
		if stage == "origin-areas-terrain" and label == "outside":
			check("optional jobs survive pause outside SAVE",true,core.world.residency._window.pending() and not captured.payload.has("terrain") and not captured.payload.spatial.has("window") and not captured.payload.geography.has("terrain"))
		if elevated != null: elevated.validate(self,captured.payload)
		var bad: Dictionary = captured.payload.duplicate(true)
		bad.visit.reset_due_after_departure = not captured.payload.visit.reset_due_after_departure
		check("inconsistent reset refused "+label,false,core.world.save_validate(bad).ok)
		bad = captured.payload.duplicate(true)
		bad.routes.clear()
		check("missing route versions refused "+label,false,core.world.save_validate(bad).ok)
		if label == "outside":
			bad = captured.payload.duplicate(true)
			bad.geography.offset[0] += 1.0
			var movement: Dictionary = shell.placement.persistence.capture_records(core.provider,core.snapshot().session)
			check("changed subpixel position cannot replace actual MOVE",true,movement.ok and not core.world.save_validate_links({"base/world":bad,"base/movement":movement.payload}).ok)
			bad = captured.payload.duplicate(true)
			bad.dormant.actors.clear()
			check("lost departed roster refused",false,core.world.visit.validate_population(bad,{"actors":{},"records":{},"banished":{},"defeated":{},"serial":100}).ok)
	write(sandbox.path_join("crossing.json"),JSON.stringify(Plain.normalize(expected.duplicate(true)),"",true,true))
	await resume_play()
	return true

# Expected trim derived independently from the writer, before the first scan.
func history_trim(state: Dictionary) -> void:
	check("writer retained PH and Castle",2,state.recency.size())
	if state.recency.size()==2:
		var oldest: String = state.recency.pop_front()
		check("first visit was PH with no notes",true,state.maps[oldest].notes.is_empty() and state.maps[oldest].layout=="packs/ph#privateers-hold")
		state.maps.erase(oldest)

func _reader() -> void:
	if stage=="town-night" and case_mode=="town-night-snapshot":
		await load("res://tests/town_night_cases.gd").new().snapshot(self,expected.outside.identity)
		return
	if stage in ["rdb-actions","rdb-strike"] and expected.has("rdb-read"): expected[stage] = expected["rdb-read"]
	if stage == "rdb-markers": expected[stage] = expected["rdb-read"]
	if stage in ["rdb-markers-mod","rdb-markers-repair"]: expected[stage] = expected["rdb-markers-read"]
	if stage.begins_with("town-"): expected[stage] = expected["occupied" if seasonal=="room" or stage in ["town-placed-quest-read","town-world-read","town-world-grab","town-world-guard","town-world-many","town-notes-read","town-room","town-auto-read","town-map-read","town-placed-recovery","town-placed-drain","town-placed-empty","town-placed-book-read","town-placed-read","town-crowd-inside"] else "outside"]
	elif stage == "area-map":
		if case_mode == "discovery-stock" and expected.has("reader"): expected[stage] = expected.reader
	elif stage.begins_with("area-") or stage in ["origin-view","origin-reload"]:
		check("origin exterior generation required",true,expected.mode in ["origin","origin-areas","origin-areas-presence","origin-areas-discovery","origin-areas-world","origin-areas-terrain","origin-ground"] and expected.has("outside"))
		if not result().ok: return
		expected[stage] = expected.outside
	if FileAccess.file_exists(sandbox.path_join("updates")) and FileAccess.get_file_as_string(sandbox.path_join("updates")).strip_edges().ends_with("ongoing"):
		expected[stage] = expected.ongoing
	check("writer generation present",true,expected.has(stage))
	if not expected.has(stage): return
	var before: Dictionary = expected[stage].state.duplicate(true)
	if stage == "rdb-markers-mod":
		history_trim(before.map_state)
	var observed := []
	var restored := func(_previous: Dictionary, state: Dictionary, _reason: String):
		if state.ready and state.phase == "ready" and observed.is_empty():
			observed.append(_facts())
			if seasonal!="" and core.world.outdoors(): load("res://tests/seasonal_cases.gd").inspect(self,"restore-ready")
			if stage=="rdb-markers-repair":
				var world: RefCounted = core.world
				var facts: Dictionary = world._state.knowledge.discovery
				var site: String = world._state.location
				var known: bool = facts.sites.has(site)
				for pages: Array in facts.defaults.values():
					for page: String in pages:
						if site in page.split("\n"): known = true
				check("Castle occupancy does not move PH opening knowledge",true,site=="packs/classic#place-04311" and world.discovery.exact(state.session,"packs/classic#place-04310") and world.discovery.exact(state.session,site)==known)
			if stage in ["town-world-away","town-world-picked","town-world-expire"]:
				var areas: RefCounted = core.world.residency
				var window: RefCounted = areas._window
				observations.ready_terrain = {"required":window._required.keys(),"jobs":areas._jobs.keys(),"slots":window._slots.size(),"piles":core.world.piles.records.size()}
				if stage != "town-world-picked":
					var point := Context.unpack(core.world.piles.records[expected.drop.id].placement)
					check("cold reader leaves remote shop dormant",false,areas.ready(point,0.0))
			if stage in ["area-removed","area-timer"]:
				check("absent mark hidden at ready",false,core.world.discovery.exact(state.session,"packs/hamlets#archive"))
			elif expected.has("discovered"): Discovery.first_ready(self)
			if case_mode == "origin-ground":
				var actual: Dictionary = observed[0].geography
				check("off-site support before first ready",true,actual.terrain.available and not actual.terrain.authored and actual.terrain.surface == before.geography.terrain.surface and core.world.playable(state.session))
			if stage in ["area-terrain","area-recolor"]:
				var terrain: Dictionary = core.world.residency.terrain(state.session,core.world.spatial.generation())
				check("reconstructed installed data at first ready",true,terrain.ok and terrain.fit.floor_m == 318 and terrain.installed and observed[0].geography.terrain.available)
				var live: RefCounted = core.world.residency._window
				observations.prefetch_load = origin_cases._window_state(live)
				check("fresh fitted window before first ordinary step",true,live.pending() and live._request == 1 and not live.required_status.pending and live._slots.size() == 16 and live.handle(Vector2i(109,158)).frame == observed[0].geography.generation)
			if case_mode == "origin-areas-presence":
				observations.ready_indicators = shell.utility_presentation.markers.size()
				check("presence and detector prepared before first ready callback",true,observed[0].geography.ok and observed[0].geography.law == ["packs/hamlets#west"] and observations.ready_indicators == 1)
	core.state_changed.connect(restored)
	var finish_sample := _measure_native_cost(stage=="town-placed-quest-read")
	var started := Time.get_ticks_usec()
	if stage=="town-placed-quest-read" and FileAccess.file_exists(sandbox.path_join("membership")) and FileAccess.get_file_as_string(sandbox.path_join("membership")).strip_edges()=="inactive":
		await load_slot(expected.occupied.identity,false,"Cancel",true)
		check("cancel preserves title",true,not core.busy() and not core.snapshot().ready and observed.is_empty())
		if not result().ok: return
		await load_slot(expected.occupied.identity,false,"Continue loading",true)
	elif stage=="area-timer":
		var tick := Time.get_ticks_msec()
		await load_slot(expected[stage].identity,false,"timer")
		check("cancellable reading interval",true,Time.get_ticks_msec()-tick>=4000)
	elif stage=="area-removed":
		await load_slot(expected[stage].identity,false,"Cancel")
		check("cancel leaves title and releases preparation",true,not core.busy() and not core.snapshot().ready and observed.is_empty())
		if not result().ok: return
		await load_slot(expected[stage].identity,false,"Continue loading")
	else: await load_slot(expected[stage].identity)
	observations.load_usec = Time.get_ticks_usec()-started
	finish_sample.call()
	core.state_changed.disconnect(restored)
	if seasonal in ["incompatible","fault"]:
		observations.refusal = core._receipts.get(core.last_intent.id,{}).get("result",{})
		if seasonal=="incompatible":
			check("exact calendar refusal","invalid_time_payload",observations.refusal.get("failure_kind"))
		else:
			check("required image failure",true,observations.refusal.get("reconstruction_failure",{}).get("reason","").contains("TEXTURE.499"))
		check("incompatible season stopped before reveal",true,not observations.refusal.is_empty() and observed.is_empty() and not core.snapshot().ready and not core.gates.simulation() and outcomes.is_empty())
		return
	if stage=="town-placed-recovery":
		observations.refusal = core._receipts.get(core.last_intent.id,{}).get("result",{})
		check("incompatible drawer stopped before reveal",true,observations.refusal.get("failure_kind")=="invalid_fixture_custody" and observed.is_empty() and not core.snapshot().ready and not core.gates.simulation() and outcomes.is_empty())
		return
	if stage == "area-ground-invalid":
		observations.refusal = core._receipts.get(core.last_intent.id,{}).get("result",{})
		check("incompatible bed cannot reveal or replay",true,observed.is_empty() and not core.snapshot().ready and not core.gates.simulation() and boundaries.is_empty() and outcomes.is_empty() and observations.refusal.get("reconstruction_failure",{}).get("reason") == "Saved terrain support changed.")
		return
	if (FileAccess.file_exists(sandbox.path_join("commerce")) or stage.begins_with("rdb-") or stage.begins_with("town-fast") or stage.begins_with("town-placed") or stage.begins_with("town-crowd")) and observed.is_empty(): observations.refusal = core._receipts.get(core.last_intent.id,{}).get("result",{})
	check("separate process reconstructed",true,core.snapshot().ready and observed.size() == 1)
	if observed.is_empty(): return
	var after: Dictionary = observed[0]
	if case_mode in ["special","special-mod"]: disposition.verify_restored(self)
	if case_mode in ["quick-writer","lights-writer","lights-mod","lights-changed"]:
		disposition.check_reader(self,before.special,after.special)
		disposition = null
		return
	# The ready signal precedes return to normal input and physics queries.
	# Compare owner tables there, then resolve the current frame after handoff.
	after.geography = core.world.geography(core.snapshot().session)
	check("no replay of arrival",[0,0],[boundaries.size(),outcomes.size()])
	for key: String in before:
		if key in ["point","geography"]: continue
		if key == "residents" and stage == "reader" and case_mode in ["special","special-mod"]+Poison.MODES:
			# The controlled death leaves one zero-layer pose in MOVE's live
			# table. Native reconstruction restores its corpse, never a capsule.
			var defeated: Array = core.enemies._defeated.keys()
			check("one settled death in the saved visit",1,defeated.size())
			for actor: String in defeated:
				check("restored remains without a living capsule",true,core.corpses.current(core.gates.session,actor) and not core.enemies.placement._bodies.has(actor))
			check("restored live bodies plus settled death",before.residents,after.residents+1)
			continue
		if key in ["population","loot","piles"]:
			before[key].sort()
			after[key].sort()
		var same: bool = preload("res://scripts/data/actor_input_formats.gd").equal_input(before[key],after[key])
		if not same: observations[key] = {"saved":before[key],"observed":after[key]}
		check("restored "+key,true,same)
	check("saved local capsule",true,Context.unpack(before.point).distance_to(Context.unpack(after.point)) < 0.002)
	observations.geography = after.geography
	check("same geographical pixel and subpixel",true,after.geography.ok and before.geography.pixel == after.geography.pixel and absf(before.geography.offset[0]-after.geography.offset[0]) < 0.002 and absf(before.geography.offset[1]-after.geography.offset[1]) < 0.002)
	if elevated != null:
		elevated.restored(self)
		if not result().ok: return
	if shell.windows.top().get("window") == "pause": await resume_play()
	await frames(5)
	player = core.saves.current_character()
	check("restored current capsule policy",1,shell.placement._receipts.size())
	if stage.begins_with("town-world"):
		if result().ok: await load("res://tests/settlement_cases.gd").new().resume_world(self)
		return
	if stage.begins_with("rdb-markers") or stage == "town-notes-read":
		if result().ok: await load("res://tests/automap_crossing.gd").new().reader(self)
		return
	if stage.begins_with("rdb-"):
		if result().ok: await load("res://tests/classic_dungeon_cases.gd").new().restored(self)
		return
	if stage.begins_with("town-"):
		if FileAccess.file_exists(sandbox.path_join("commerce")):
			if result().ok: await load("res://tests/merchant_cases.gd").new().shop(self,true)
			return
		if seasonal!="":
			if result().ok: await load("res://tests/seasonal_cases.gd").new().outside(self,true)
			return
		if stage == "town-night":
			if result().ok: await load("res://tests/town_night_cases.gd").new().street(self)
			return
		if stage.begins_with("town-fast"):
			if result().ok: await load("res://tests/fast_travel_cases.gd").new().outside(self,true)
			return
		if stage.begins_with("town-crowd"):
			if result().ok: await load("res://tests/civilian_cases.gd").new().restored(self)
			return
		if stage=="town-placed-quest-read":
			if FileAccess.file_exists(sandbox.path_join("membership")):
				if result().ok: await load("res://tests/membership_cases.gd").new().reader(self)
				return
			if FileAccess.file_exists(sandbox.path_join("updates")):
				if result().ok: await load("res://tests/quest_politics_cases.gd").new().reader(self,load("res://tests/placed_cases.gd").new())
				return
			if result().ok: await load("res://tests/quest_play_cases.gd").new().play(self,load("res://tests/placed_cases.gd").new())
			return
		if stage=="town-placed-drain" and result().ok:
			if await load("res://tests/placed_cases.gd").new().property_case(self,true): await _save("occupied")
			return
		if stage=="town-placed-empty" and result().ok:
			await load("res://tests/placed_cases.gd").new().empty_reader(self)
			return
		if stage=="town-placed-book-read":
			if result().ok: await load("res://tests/placed_cases.gd").new().cabinet(self,true)
			return
		if stage=="town-placed-read" and result().ok:
			await load("res://tests/placed_cases.gd").new().restored(self)
			return
		if result().ok: await load("res://tests/settlement_cases.gd").new().restored(self)
		return
	if stage == "area-map":
		if not result().ok: return
		if indoor_map!="" and not await map_factory.indoor(self): return
		if result().ok: check("stock notebook after Load Game",true,await Discovery.new().notebook(self))
		if result().ok and indoor_map=="":
			await load("res://tests/map_cases.gd").new().replace_session(self,expected.reader.identity)
		return
	if case_mode.begins_with("expiry-"):
		if result().ok: check("cold outdoor custody",true,await disposition.read_back())
		disposition = null
		return
	if stage.begins_with("area-") or stage in ["outside","origin-view","origin-reload"]:
		if rendered: await capture(host,"restored-exterior")
		if origin_cases != null and not await origin_cases.reader(self): return
		if stage == "area-terrain":
			terrain_candidate = weakref(core.world.residency._terrain)
			terrain_window = weakref(core.world.residency._window)
			observations.prefetch_return = origin_cases._window_state(core.world.residency._window)
			check("return with optional work pending",true,core.world.residency._window.pending() and not core.world.residency.waiting())
		if case_mode == "high-poison":
			if not await Poison.reenter(self): return
		elif elevated != null:
			if not await elevated.enter(self): return
		elif not await _cross("enter"): return
		if case_mode in ["special","special-mod"]: disposition.check_return(self)
		if origin_cases != null: origin_cases.returned(self)
		if stage == "area-terrain":
			check("retired exterior released, no indoor grid",true,terrain_candidate.get_ref() == null and terrain_window.get_ref() == null and core.world.residency._window == null and not core.world.residency.terrain(core.gates.session,core.world.spatial.generation()).ok)
		check("native exterior loads rebuild model inputs",0,shell.dungeon_assembly.measurements.reused_models)
		if case_mode in ["installed","loose"]:
			var witness: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join(case_mode+"-result.json"))).observations.visit_setup
			var w: RefCounted = core.world
			check("effective retention applied once after load",case_mode == "loose",w.piles.records.has(witness.drop))
			check("outdoor drop remains separate",true,w.piles.records.values().any(func(p): return p.has("dropped_at_ms") and p.layout == before.layout))
			check("carried loot survives cold reset",true,core.items.inspect(core.snapshot().session,witness.carried).ok)
			check("saved door reset after actual return",false,shell.dungeon_assembly.mechanism_owner().snapshot().records[witness.door].open)
			check("saved note survives actual return",true,core.automap.ensure().ok and core.automap.memory.current().notes.has(witness.note))
	else:
		if origin_cases != null:
			check("restored pre-exit anchor, origin and support",true,origin_cases.events.is_empty() and after.geography.doorway.is_empty() and after.geography.origin == Context.unpack(expected.indoor_origin) and not shell.placement.air.airborne)
			if case_mode == "origin-physical":
				if result().ok: await origin_cases.restore_rider(self)
				return
		check("settled indoor presence has a working arch",true,await _aim_door())
		if stage == "reader" and case_mode == "high-poison" and result().ok:
			await preload("res://tests/ph_weapon_duels.gd").new().run(self)
		if stage == "returned" and case_mode == "high-classic" and result().ok: await elevated.battle(self)
		if stage == "returned" and case_mode in ["high-installed","high-loose"] and result().ok: await elevated.after_restore(self)

func _incompatible() -> void:
	shell.pause()
	await frames(3)
	var scope: String = core.snapshot().session
	var pose: Vector3 = shell.placement.snapshot().position
	var root: Node = shell.dungeon_assembly._live
	var before := _facts()
	var random: Dictionary = core.randomness.snapshot().sources
	if stage == "rdb-changed": await load_slot(expected["rdb-read"].identity)
	elif stage in ["town-changed","town-placed-quest-read"]: await load_slot(expected.occupied.identity)
	elif stage in ["quick-changed","lights-changed"]: await load_slot(expected.reader.identity)
	else: await load_slot(expected.returned.identity if stage in ["high-changed","poison-changed"] else expected.outside.identity)
	check("changed return binding refused before replacing live world",true,core.snapshot().ready and core.snapshot().session == scope and root == shell.dungeon_assembly._live)
	check("incompatible recovery preserves source and pause",true,pose == shell.placement.snapshot().position and not core.gates.simulation())
	observations.incompatible = core._receipts.get(core.last_intent.id,{})
	if stage=="town-placed-quest-read":
		check("incompatible standing rejected","invalid_standing",observations.incompatible.get("result",{}).get("failure_kind"))
		check("failure preserves current world and character",true,before==_facts() and random==core.randomness.snapshot().sources)
		if FileAccess.file_exists(sandbox.path_join("membership")):
			check("no imported memberships",true,core.factions.membership.members.is_empty())
		elif FileAccess.file_exists(sandbox.path_join("updates")) and FileAccess.get_file_as_string(sandbox.path_join("updates")).begins_with("mod"):
			check("prior policy, ruler and empty news intact",true,core.factions.politics.rules.policy.minutes==30001 and core.factions.political(scope,"packs/lantern.pack#harbor").ruler.id==1 and core.conversation.press.entries.is_empty())
		else:
			check("prior standing intact",4,core.factions.standing(scope,"packs/lantern.pack#unrelated").get("value"))
		return
	if stage in ["rdb-changed","town-changed"]:
		check("changed required binding refused at preflight",true,observations.incompatible.get("result",{}).get("failure_kind") in ["unavailable_content","invalid_local_world"])
		check("refusal keeps original facts",true,before == _facts() and random == core.randomness.snapshot().sources)
		return
	if stage == "origin-changed":
		check("incompatible anchor rejected by WORLD","invalid_local_world",observations.incompatible.get("result",{}).get("failure_kind"))
		check("incompatible anchor preserves live facts and streams",true,before == _facts() and random == core.randomness.snapshot().sources)
		return
	if stage in ["expiry-changed","area-policy"]:
		check("changed lifetime leaves session, clocks and streams intact",true,before == _facts() and random == core.randomness.snapshot().sources)
		check("changed lifetime rejected at content preflight","unavailable_content",observations.incompatible.get("result",{}).get("failure_kind"))
		disposition = null
		return
	if stage in ["quick-changed","lights-changed"]:
		check("changed policy leaves running session intact",true,before == _facts() and random == core.randomness.snapshot().sources)
		check("changed item policy rejected at content preflight","unavailable_content",observations.incompatible.get("result",{}).get("failure_kind"))
		return
	if stage == "poison-changed":
		check("changed dose leaves session, facts and streams intact",true,before == _facts() and random == core.randomness.snapshot().sources)
		check("binding rejected by ITEM","invalid_state",observations.incompatible.get("result",{}).get("failure_kind"))
		return
	if stage == "high-changed":
		check("unchanged live facts on changed marker content",true,before == _facts())
		check("no stream advances on incompatible load",random,core.randomness.snapshot().sources)
		# Removing the sixteenth type changes NPC's saved slot closure.
		# Check WORLD independently even though NPC already rejects the load.
		check("changed slot rejected at NPC preflight","invalid_npc_native",observations.incompatible.get("result",{}).get("failure_kind"))
		var population: Dictionary = expected.returned.state.markers.population
		var world: Dictionary = core.world._state.duplicate(true)
		world.visit.id = population.visit
		var refused: Dictionary = core.world.population.validate(population,world)
		check("changed profile refused independently by WORLD","Required saved random profile changed.",refused.get("reason",""))
		return
	if stage == "missing-items":
		check("identical live facts despite missing mod",before,_facts())
		check("failed load leaves draws alone",random,core.randomness.snapshot().sources)
		check("required special content incompatible","unavailable_content",observations.incompatible.get("result",{}).get("failure_kind"))
		return
	check("specific WORLD preflight refusal","invalid_local_world",observations.incompatible.get("result",{}).get("failure_kind"))

class Held extends RefCounted:
	var callback: Callable
	var lease: Dictionary
	var releases := 0
	var loc: Node
	var request: Dictionary
	var local := preload("res://scripts/world/local_arrival.gd").new()
	func begin(assembly: Node, assignment: Dictionary, original: Dictionary, complete: Callable) -> void:
		loc = assembly
		request = original
		callback = complete
		lease = assignment
	func release(assignment: Dictionary, committed: bool) -> void:
		releases += 1
		local.release(assignment,committed)
	func resume() -> void: local.begin(loc,lease,request,callback)
	func decline() -> void:
		local.begin(loc,lease,request,func(current: Dictionary, ready: Dictionary):
			ready.ok = false
			ready.reason = "Coverage wasn't ready."
			callback.call(current,ready))

var delayed: Held
var cancel_qualified_return := false

func _cancel_return(operation: Dictionary) -> void:
	var started := Time.get_ticks_usec()
	var cancelled: bool = core.world.crossing.cancel(operation)
	observations.qualified_cancel_usec = Time.get_ticks_usec()-started
	check("cancel current qualified return",true,cancelled)

func _lost_source() -> void:
	var crossing: RefCounted = core.world.crossing
	var ready: bool = crossing.bind(shell,_held) and await _aim_door()
	check("source-loss fixture ready",true,ready)
	if not ready: return
	await activate_door()
	await frames(8)
	check("awaiting destination before source loss","preparing",crossing.phase())
	if crossing.phase() != "preparing": return
	# Controlled loss of the original WORLD assignment. This isolated
	# session must stay covered until the explicit discard handoff.
	core.world._ticket = {}
	crossing.cancel(delayed.lease.ticket)
	await confirm_lost_source(true)

func confirm_lost_source(door: bool) -> void:
	var crossing: RefCounted = core.world.crossing
	check("failed source recovery retains hold",true,crossing.phase() == "recovery" and not core.gates.simulation() and core.gates.blocked("save"))
	if crossing.phase() != "recovery": return
	var choices: Array = shell._arrival_cover.find_children("*","Button",true,false)
	check("only the explicit discard choice",1,choices.size())
	if choices.size() != 1: return
	check("recovery choice receives focus",true,choices[0].has_focus())
	if rendered and stage in ["area-loss","area-local-loss"]: await capture(host,"arrival-recovery")
	choices[0].pressed.emit()
	await frames(8)
	await wait_entry()
	check("explicit recovery closes the failed session",true,core.snapshot().session.is_empty() and not core.busy() and not crossing.busy() and (not door or delayed.releases == 1))

func _held() -> RefCounted:
	delayed = Held.new()
	return delayed

func _delay() -> void:
	var crossing: RefCounted = core.world.crossing
	var scope: String = core.snapshot().session
	var access: Dictionary = core.world._state.access
	var prior: Dictionary = core.world._state.visit.duplicate(true)
	var pose: Vector3 = shell.placement.snapshot().position
	var loc: Node = shell.dungeon_assembly
	var live: Node = loc._live
	var door := _door()
	aim(door.position)
	key(KEY_S,true)
	await frames(33)
	key(KEY_S,false)
	await frames(3)
	aim(door.position)
	await activate_door()
	observations.far = core.interactions.last_result
	check("stock too-far feedback without traversal","too_far",core.interactions.last_result.get("notice_key"))
	key(KEY_W,true)
	for tick in 65:
		await host.get_tree().physics_frame
		if shell.placement.snapshot().position.distance_to(pose) < 0.12: break
	key(KEY_W,false)
	await frames(5)
	pose = shell.placement.snapshot().position
	var obstruction := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.25,0.8,0.25)
	obstruction.add_child(shape)
	obstruction.position = door.position+door.normal*0.68
	host.add_child(obstruction)
	aim(door.position)
	await frames(3)
	await activate_door()
	check("nearer obstruction blocks activation",true,outcomes.is_empty() and not crossing.busy() and shell.ground.reason.is_empty() and core.gates.simulation())
	obstruction.free()
	await frames(2)
	check("alternate readiness provider",true,crossing.bind(shell,_held))
	var previous: Held
	for failure: String in ["reassignment","frame","cancel","timeout","malformed","refusal","access","staged"]:
		if not await _aim_door(): check("passage target "+failure,true,false); return
		var target: Dictionary = core.interactions.target().target
		await activate_door()
		await frames(8)
		check("delayed owner holds "+failure,true,crossing.phase() == "preparing" and delayed != null and delayed.callback.is_valid())
		if delayed == null or not delayed.callback.is_valid(): return
		check("second request refused",false,crossing.request(core.interactions,target).ok)
		check("save fence active",false,core.begin_save_capture(core.saves,scope).ok)
		if previous != null:
			previous.callback.call(previous.lease,{"ok":false})
			check("late completion cannot consume current lease",true,crossing.current(delayed.lease.ticket) and core.gates.blocked("save") and delayed.releases == 0)
		var hold: int = core.gates.acquire("fixture-focus",scope,["input","simulation"])
		match failure:
			"reassignment","frame": check("invalidate "+failure,true,crossing.invalidate(delayed.lease,failure == "frame"))
			"cancel": shell.capture_recovery(true); shell.capture_recovery(false)
			"timeout": crossing._work.deadline.timeout.emit()
			"malformed": delayed.callback.call(delayed.lease,{"ok":true,"collision_ready":true,"ticket":null,"frame":Frame.FRAME,"reason":[]})
			"staged":
				delayed.resume()
				for tick in 200:
					if crossing.phase() != "preparing": break
					await host.get_tree().process_frame
				check("late cancellation releases staged collision",true,crossing.phase() == "checking" and crossing.invalidate(delayed.lease,true))
			"refusal","access":
				if failure == "refusal": delayed.decline()
				else:
					access.permitted = false
					delayed.resume()
				for frame in 300:
					if not crossing.busy(): break
					await host.get_tree().process_frame
				access.permitted = true
		check("only this crossing released "+failure,true,not crossing.busy() and not core.gates.simulation() and delayed.releases == 1)
		core.gates.release(hold,"fixture-focus")
		check("same visit and still active",true,core.world._state.visit == prior and loc._live == live and pose == shell.placement.snapshot().position and core.gates.simulation())
		check("no boundary or stale lease",true,boundaries.is_empty() and loc._prepared.is_empty() and loc._stage.is_empty() and core.world.visit.ticket().is_empty())
		if crossing.busy(): return
		previous = delayed
		await frames(4)
	check("eight terminal refusals",8,outcomes.size())
	observations.hostile_attacks = core.combat._outcomes.size()
	crossing.bind(shell)
	if not await _cross("exit"): return
	check("outside before cancelled return",true,core.world.outdoors())
	if not await _walk_outside() or not await _aim_door(): return
	var departed: Dictionary = core.world.visit.dormant.duplicate(true)
	crossing.bind(shell,_held)
	await activate_door()
	await frames(7)
	check("cancel outside return",true,crossing.cancel(delayed.lease.ticket))
	check("disposition retained after cancelled reentry",true,core.world._state.visit.reset_due_after_departure and core.world.visit.dormant == departed)
	crossing.bind(shell)
	await frames(5)
	cancel_qualified_return = true
	if not await _cross("enter",false): return
	check("qualified return cancelled",true,not cancel_qualified_return and outcomes.back().reason == "cancelled")
	check("no map disclosed on cancelled return",true,core.automap._index == null and core.automap.memory.state.active.is_empty())
	check("unpublished visit released on cancellation",true,core.world.visit.ticket().is_empty() and core.world.visit.dormant == departed)
	# Corrupt just one private reuse guard. DATA must read and decode that
	# source again without losing the other models or modifying the archive.
	var buffers: Dictionary = shell.dungeon_assembly._map_runtime.get("models",{}).get("buffers",{})
	check("cancel preserved original model set",136,buffers.size())
	if buffers.size() != 136: return
	var key: String = buffers.keys()[0]
	var expected_hash: String = buffers[key].provenance.sha256
	buffers[key].provenance.sha256 = "stale"
	if not await _cross("enter"): return
	check("stale model decoded in isolation",135,shell.dungeon_assembly.measurements.reused_models)
	check("actual source restored",expected_hash,shell.dungeon_assembly._map_runtime.models.buffers[key].provenance.sha256)

func dismiss_light_notice() -> bool:
	await frames(2)
	var view: RefCounted = shell.inventory_view
	check("Inventory feedback ready to dismiss",true,view.active() and not view.feedback.is_empty() and view.buttons.has("notice/dismiss"))
	if view.feedback.is_empty() or not view.buttons.has("notice/dismiss"): return false
	key(KEY_ENTER,true)
	key(KEY_ENTER,false)
	await frames(2)
	check("dismissed through Confirm",true,view.active() and view.feedback.is_empty())
	return view.active() and view.feedback.is_empty()

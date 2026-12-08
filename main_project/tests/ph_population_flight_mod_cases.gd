extends "res://tests/ph_population_mod_cases.gd"
## Installed/captured-loose flight customization and repeated original sources.
var flight_root := ""
func before_population_prepare(fixture: Dictionary) -> bool:
	if stage == "flight-mod-reader": return true
	flight_root = host.controller.mods.root.path_join("Mods/FlightReview")
	var package := manifest("flight.review")
	package.capabilities = ["data.layout-inputs-v1","data.npc-archetypes-v1","data.npc-movement-v1","data.m2-scenario-v1","data.nonmagical-mechanisms-v1"]
	package.content = ["layout.json","population.json","body.json","movement.json","scenario.json","doors.json"]
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/population_two_blocks.json").replace("packs/population.review","packs/flight.review"))
	for source: Dictionary in layout.entries[0].value.data.population.sources:
		if source.record == "record-00000":
			source.selection.id = "flight-review-population"
			source.support.flying_centre_y = 0.5
			source.alternatives = []
			source.provenance.flight = "Explicit authored native centre offset above this original random marker; required source, unchanged type on retry."
	write(flight_root.path_join("layout.json"),JSON.stringify(layout))
	var population := stock("npc/dungeon_enemies.json","ground-melee-baseline")
	population.candidates = [{"archetype":"dungeon-bat","weight":1}]
	population.provenance = {"source":"Authored flight review profile; stock ground-melee-baseline remains unchanged"}
	patch(flight_root.path_join("population.json"),"npc.archetypes",[{"id":"flight-review-population","value":population}],"catalog","add")
	patch(flight_root.path_join("body.json"),"npc.archetypes",[{"id":"dungeon-bat-body","value":{"height":1.8,"radius":0.42}}])
	patch(flight_root.path_join("movement.json"),"npc.movement",[{"id":"flying-melee","value":{"speed":2.8,"flight":{"vertical_step":0.3,"vertical_probes":8}}}],"profiles")
	patch(flight_root.path_join("scenario.json"),"session.scenarios",[{"id":preload("res://scripts/data/m2_scenarios.gd").ENTRY_KEY,"value":{"layout":"packs/flight.review#two-blocks","review_routes":[]}}])
	patch(flight_root.path_join("doors.json"),"loc.mechanisms",[{"id":"two-blocks","value":{"schema":"nonmagical-mechanisms-v1","kind":"layout","layout":"packs/flight.review#two-blocks","profile":"ordinary","secrets":[],"overrides":{},"provenance":{"source":"Repeated original border-block flight review; no inter-room connection claim"}}}],"layouts","add")
	patch(host.controller.mods.root.path_join("Overrides/flight-body.json"),"npc.archetypes",[{"id":"dungeon-bat-body","value":{"height":1.7,"radius":0.44}}])
	patch(host.controller.mods.root.path_join("Overrides/flight-movement.json"),"npc.movement",[{"id":"flying-melee","value":{"speed":3.6,"flight":{"vertical_step":0.5,"vertical_probes":4}}}],"profiles")
	write(flight_root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan(); host.controller.mods.edit("flight.review","toggle")
	check("authored flight profile is saved for a real independent cold run",true,host.controller.mods.save_profile().ok)
	if stage == "flight-definitions":
		flight_rejections(fixture.classic_source)
		return false
	return true

func flight_rejections(classic: String) -> void:
	var body_path := flight_root.path_join("body.json")
	var movement_path := flight_root.path_join("movement.json")
	var profile_path := flight_root.path_join("population.json")
	var original_body := FileAccess.get_file_as_string(body_path)
	var original_movement := FileAccess.get_file_as_string(movement_path)
	var original_profile := FileAccess.get_file_as_string(profile_path)
	var loose_path: String = host.controller.mods.root.path_join("Overrides/flight-movement.json")
	var original_loose := FileAccess.get_file_as_string(loose_path)
	host.controller.select_folder(classic)
	check("authored bat random closure publishes before negative probes",true,host.controller.prepared_content.ok)
	var cases := ["swimming","ground-profile","missing-flight","missing-candidate","undrawn-unsupported"]
	for label: String in cases:
		write(body_path,original_body); write(movement_path,original_movement); write(profile_path,original_profile)
		write(loose_path,original_loose)
		match label:
			"swimming": patch(body_path,"npc.archetypes",[{"id":"dungeon-bat-body","value":{"locomotion":"swimming"}}])
			"ground-profile": patch(body_path,"npc.archetypes",[{"id":"dungeon-bat","value":{"movement":"stock"}}])
			"missing-flight":
				patch(loose_path,"npc.movement",[{"id":"flying-melee","value":{"speed":3.6}}],"profiles")
				var policy := stock("npc/movement.json","flying-melee"); policy.erase("flight")
				patch(movement_path,"npc.movement",[{"id":"flying-melee","value":policy}],"profiles","replace")
			"missing-candidate", "undrawn-unsupported":
				if label == "undrawn-unsupported":
					var unsupported := stock("npc/dungeon_enemies.json","dungeon-bat")
					unsupported.visual = "none" # Valid standalone record, unqualified population art closure.
					patch(body_path,"npc.archetypes",[{"id":"flight-review-unsupported","value":unsupported}],"catalog","add")
				var profile := stock("npc/dungeon_enemies.json","ground-melee-baseline")
				profile.candidates = [{"archetype":"dungeon-bat","weight":1000000},{"archetype":"missing-flight-type" if label == "missing-candidate" else "flight-review-unsupported","weight":1}]
				patch(profile_path,"npc.archetypes",[{"id":"flight-review-population","value":profile}],"catalog","add")
		host.controller.mods.rescan(); host.controller.check_content()
		observations[label] = host.controller.prepared_content.duplicate(true)
		check("atomic flight publication rejects "+label,false,host.controller.prepared_content.ok)
		check("rejected flight publishes no active DATA "+label,{},host.controller.providers.definitions._active)
		check("rejected flight constructs no actors "+label,0,core.enemies._actors.size())
	write(body_path,original_body); write(movement_path,original_movement); write(profile_path,original_profile)
	write(loose_path,original_loose)
	host.controller.mods.rescan(); host.controller.check_content()
	check("valid flight recovers atomically",true,host.controller.prepared_content.ok)

func before_population_entry() -> void: pass
func population_reader() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
	var payload: Dictionary = decoded.get("value",{}).get("state",{}).get("world",{}).get("payload",{})
	observations.flight_cold_population = core.world.population.validate(payload.get("population",{}),payload)
	observations.flight_cold_profile = core.items.definitions.query("npc.archetypes","catalog","flight-review-population")
	await super.population_reader()
func check_inventory(inventory: Array) -> void: check("repeated block preserves all six actual random sources",6,inventory.size())
func population_checks() -> void:
	var p: Dictionary = core.world.population.state
	check("five required sources commit and one landing stays disabled",[5,1],[core.enemies._actors.size(),p.sources.values().filter(func(s: Dictionary): return s.status == "disabled").size()])
	check("authored random profile constructs both flying residents",2,p.sources.values().filter(func(s: Dictionary): return s.status == "assigned" and s.archetype == "dungeon-bat").size())
	var ids := {}; var bat_sources := []
	for source: Dictionary in p.sources.values():
		check("repeated block source remains distinct "+source.id,false,ids.has(source.id)); ids[source.id] = true
		if source.status != "assigned" or source.archetype != "dungeon-bat": continue
		bat_sources.append(source)
		check("random source retains authored bat profile "+source.id,"flight-review-population",source.profile)
		var s: Dictionary = core.enemies.placement._bodies[source.actor]
		check("loose height and radius reach actual MOVE "+source.id,[1.7,0.44],[s.body.height,s.body.radius])
		var policy: Dictionary = core.movement.profile(source.actor)
		check("loose speed and flight policy reach actual NPC "+source.id,[3.6,0.5,4],[policy.value.speed,policy.value.flight.vertical_step,int(policy.value.flight.vertical_probes)])
	check("repeated records belong to distinct placed blocks",true,bat_sources.size() == 2 and bat_sources[0].identity.record == bat_sources[1].identity.record and bat_sources[0].identity.placement != bat_sources[1].identity.placement)
	var stock_profile: Dictionary = core.items.definitions.query("npc.archetypes","catalog","ground-melee-baseline")
	check("stock random candidates and weights remain intact",true,Equal.equal_input([{"archetype":"dungeon-rat","weight":4},{"archetype":"dungeon-thief","weight":3},{"archetype":"dungeon-orc","weight":2}],stock_profile.record.value.candidates))
	var body_read: Dictionary = core.items.definitions.query("npc.archetypes","catalog","dungeon-bat-body")
	check("captured loose body precedence is explicit","@loose",body_read.record.fields.height.provider)
	var movement_read: Dictionary = core.items.definitions.query("npc.movement","profiles","flying-melee")
	check("captured loose movement precedence is explicit","@loose",movement_read.record.fields.speed.provider)
	check("fulfilled population construction releases work",[{},{}],[core.enemies._operations,core.enemies.placement._receipts])
	observations.population = {"assignments":p.duplicate(true)}

func population_gameplay() -> void:
	var source: Dictionary = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.status == "assigned" and s.archetype == "dungeon-bat")[0]
	var scope: String = core.snapshot().session
	var before: Vector3 = core.enemies.placement.projection(scope,source.actor).position
	var clues := preload("res://tests/ph_population_flight_cases.gd").new(); clues.core = core
	clues.remember(source.actor,before+Vector3(4,2,0))
	await tick(4)
	var after: Vector3 = core.enemies.placement.projection(scope,source.actor).position
	check("authored random flyer uses real vertical movement",true,after.y > before.y+0.05)
	check("authored random flyer uses air mode","air",core.movement._states[source.actor].mode)
	var ticket: int = core.items.definitions.content_ticket()
	patch(host.controller.mods.root.path_join("Overrides/flight-movement.json"),"npc.movement",[{"id":"flying-melee","value":{"speed":7.0}}],"profiles")
	check("live captured content remains locked",[ticket,3.6],[core.items.definitions.content_ticket(),core.movement.profile(source.actor).value.speed])
	# Restore disk input for the independent reader; active definitions never changed.
	patch(host.controller.mods.root.path_join("Overrides/flight-movement.json"),"npc.movement",[{"id":"flying-melee","value":{"speed":3.6,"flight":{"vertical_step":0.5,"vertical_probes":4}}}],"profiles")
	var hold: int = core.gates.acquire("flight-mod-capture",scope,["simulation","input"])
	check("modded air boundary settles player activity",true,shell.ground.prepare_save_capture(scope).ok)
	var identity: Dictionary = await save_named("Authored random flying population")
	check("modded flying generation publishes",true,not identity.is_empty())
	write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"identity":identity,"state":population_snapshot()}).get_string_from_utf8())
	core.gates.release(hold,"flight-mod-capture")

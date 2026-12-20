extends "res://tests/ph_crossing_cases.gd"
## Live alternate site: original source blocks under separate geography,
## layout, mechanism, doorway, exterior placement and return identities.
## The only substituted runtime collaborator is destination readiness.
const PACKAGE := "ridge.example"
const PATH := "packs/"+PACKAGE
const SITE := PATH+"#ridge"
const DUNGEON := PATH+"#ridge-hold"
const EXTERIOR := PATH+"#ridge-approach"
const GATE := "ridge-gate"
var observed: Array = []

class Delayed extends "res://scripts/world/local_arrival.gd":
	var evidence: Dictionary
	var active := {}

	func _init(report: Dictionary) -> void:
		evidence = report

	func begin(assembly: Node, lease: Dictionary, request: Dictionary, complete: Callable) -> void:
		active = lease.duplicate(true)
		evidence.destination = request.layout
		evidence.doorway = request.arrival.doorway
		evidence.assignment = lease.assignment
		evidence.phase = assembly.core.world.crossing.phase()
		evidence.delayed = 0
		evidence.held = true
		evidence.released = 0
		for step in 6:
			await assembly.get_tree().process_frame
			if active.is_empty(): return
			evidence.delayed += 1
			evidence.held = evidence.held and assembly.core.world.crossing.current(lease.ticket) and not assembly.core.gates.simulation() and assembly.core.gates.blocked("save") and not assembly.core.gates.gameplay_input()
		super.begin(assembly,lease,request,complete)

	func release(lease: Dictionary, committed: bool) -> void:
		if active != lease: return
		active = {}
		evidence.released += 1
		evidence.committed = committed
		super.release(lease,committed)

func _delayed() -> RefCounted:
	var event := {}
	observed.append(event)
	return Delayed.new(event)

func _install(mods: RefCounted) -> bool:
	var root: String = mods.root.path_join("Mods/Ridge")
	var manifest := {"manifest_version":1,"id":PACKAGE,"name":"Ridge site","version":"1.0.0",
		"capabilities":["data.dungeon-crossing-v1","data.layout-inputs-v1","data.geography-inputs-v1","data.nonmagical-mechanisms-v1","data.m2-scenario-v1"],
		"content":["site.json","architecture.json","passage.json","mechanisms.json","start.json"]}
	if not Mods._put(root.path_join("mod.json"),manifest): return false
	var geography := {"schema":"geography-inputs-v1","kind":"location","mappings":[],"data":{
		"name":"Ridge","region":"packs/classic#region-17","position":[109,158],"type":0,"dungeon":2,
		"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false}}}
	if not Mods._put(root.path_join("site.json"),Mods.envelope("geography.inputs",PATH,"add",[{"id":"ridge","value":geography}])): return false
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mods.STOCK+"ph_geometry_layout.json"))
	var indoor: Dictionary = layout.entries[0].value
	var outdoor: Dictionary = layout.entries[1].value
	indoor.data.location = SITE
	outdoor.data.location = SITE
	outdoor.data.placements[0].id = "grove-rmb"
	for route: Dictionary in indoor.data.arrivals.routes:
		route["return"].location = SITE
		route["return"].layout = EXTERIOR
		route["return"].placement = "grove-rmb"
		if route.id == "ordinary-return":
			route.id = "ridge-return"
			route.doorway = GATE
			route["return"].id = GATE
	var entries := [{"id":"ridge-hold","value":indoor},{"id":"ridge-approach","value":outdoor}]
	if not Mods._put(root.path_join("architecture.json"),Mods.envelope("layout.inputs",PATH,"add",entries)): return false
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mods.STOCK+"ph_crossing.json")).entries[0].value
	route.site = SITE
	route.dungeon = DUNGEON
	route.exterior = EXTERIOR
	route.doorway = GATE
	route.entrance.placement = "grove-rmb"
	route.arrival = "ridge-return"
	route.tile_origin = [16,24]
	if not Mods._put(root.path_join("passage.json"),Mods.envelope(Mods.DOMAIN,PATH,"add",[{"id":"ridge-door","value":route}])): return false
	var mechanism: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_layouts.json")).entries[0].value
	mechanism.layout = DUNGEON
	if not Mods._put(root.path_join("mechanisms.json"),Mods.envelope("loc.mechanisms","layouts","add",[{"id":"ridge-hold","value":mechanism}])): return false
	var scenario := [{"id":"privateers-hold-geometry","value":{"layout":DUNGEON,"location":SITE}}]
	if not Mods._put(root.path_join("start.json"),Mods.envelope("session.scenarios","catalog","patch",scenario)): return false
	return Mods._enable(mods,PACKAGE)

func run(h: Control, fixture: Dictionary) -> Dictionary:
	doorway = GATE
	check("installed same-pixel full alternate site",true,_install(h.controller.mods))
	if not checks.back().actual:
		stage = fixture.stage
		return result()
	return await super.run(h,fixture)

func result() -> Dictionary:
	observations.provider = observed
	return super.result().merged({"fixture":"ph-arrival-data-v1"},true)

func _play() -> void:
	var selected: Dictionary = core.world.routes().resolve(SITE,GATE,"exit")
	var stock: Dictionary = core.world.routes().resolve("packs/classic#place-04310","main-entrance","exit")
	check("two live definitions in same pixel",true,selected.ok and stock.ok and selected.route.pixel == stock.route.pixel)
	check("alternate opening location",SITE,core.world._state.location)
	check("distinct target",true,selected.ok and selected.destination == EXTERIOR and selected.destination != stock.get("destination"))
	check("stock identity cannot name alternate gate",false,core.world.routes().resolve(stock.route.site,GATE,"exit").ok)
	if not checks.all(func(row): return row.actual == row.expected): return
	check("delayed provider attached",true,core.world.crossing.bind(shell,_delayed))
	if not checks.back().actual: return
	check("alternate arch approach",true,await _approach())
	if not checks.back().actual or not await _cross("exit"): return
	check("alternate exterior chosen",EXTERIOR,core.world._state.layout)
	check("alternate placement chosen","grove-rmb",_door().placement)
	check("alternate tile origin",true,core.world.geography(core.gates.session).offset[0] < 200)
	if not await _walk_outside() or not await _cross("enter"): return
	check("alternate dungeon chosen",DUNGEON,core.world._state.layout)
	check("two delayed destination providers",2,observed.size())
	if observed.size() != 2: return
	for i in 2:
		var record: Dictionary = observed[i]
		check("delayed target "+str(i),[EXTERIOR,DUNGEON][i],record.destination)
		check("only selected gate "+str(i),GATE,record.doorway)
		check("suspension persists through provider delay "+str(i),true,record.held and record.delayed == 6 and record.phase == "preparing")
		check("single committed release "+str(i),true,record.committed and record.released == 1)
	check("successive assignments",true,observed[1].assignment > observed[0].assignment)

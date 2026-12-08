extends "res://tests/ph_population_flight_cases.gd"
## One installed authored oversized flyer at the unchanged original bat source.
func before_population_prepare(_fixture: Dictionary) -> bool:
	var root: String = host.controller.mods.root.path_join("Mods/LargeFlyer")
	var package := manifest("flight.large")
	package.content = ["npc.json","layout.json"]
	package.capabilities = ["data.npc-archetypes-v1","data.layout-inputs-v1"]
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json"))
	var archetype: Dictionary = catalog.entries.filter(func(e: Dictionary): return e.id == "dungeon-bat")[0].value.duplicate(true)
	var body: Dictionary = catalog.entries.filter(func(e: Dictionary): return e.id == "dungeon-bat-body")[0].value.duplicate(true)
	body.radius = 0.7; archetype.body = "flight-large-body"
	body.provenance = {"source":"Explicit authored oversized mod body; 1.4 m diameter cannot fit a 1.2 m source aperture"}
	write(root.path_join("npc.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":[{"id":"flight-large-body","value":body},{"id":"flight-large-bat","value":archetype}]}))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	for source: Dictionary in data.population.sources:
		if source.placement == "placement-00001" and source.record == "record-00003": source.selection.id = "flight-large-bat"
	write(root.path_join("layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":data}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan(); host.controller.mods.edit("flight.large","toggle")
	return true
func population_gameplay() -> void:
	var source: Dictionary = core.world.population.state.sources.values().filter(func(s: Dictionary): return s.identity.placement == "placement-00001" and s.identity.record == "record-00003")[0]
	flight_actor = source.actor
	var scope: String = core.snapshot().session
	check("installed oversized archetype keeps the original required source","flight-large-bat",source.archetype)
	play_doors = shell.dungeon_assembly.mechanism_owner(); play_doors.set_physics_process(false)
	var door: Dictionary = play_doors._states["placement-00001/record-00094"]
	var centre: Vector3 = door.node.global_transform*door.centre
	var normal: Vector3 = door.node.global_basis.z
	check("normal door owner opens source aperture",true,play_doors._begin(door).ok)
	await tick(30)
	var clue := centre+normal*3.8; clue.y = core.enemies.placement.projection(scope,flight_actor).position.y
	remember(flight_actor,clue)
	await tick(140)
	var body: Dictionary = core.enemies.placement._bodies[flight_actor]
	check("mod body is physically larger than source aperture",true,body.motor._shape.shape.radius*2 > door.box.size.x)
	check("oversized full body correctly remains on its original side",true,(body.node.position-centre).dot(normal) < -0.6)
	check("failed aperture route cannot shrink an authored flyer",[1.6,0.7],[snapped(body.motor._shape.shape.height,0.001),snapped(body.motor._shape.shape.radius,0.001)])
	check("oversized blocked flyer stays in valid free space",true,flight_valid)
	check("oversized failure does not change required population",38,core.enemies._actors.size())
	observations.oversized = {"source":source,"pose":str(body.node.position),"shape":body.body,"door":door.key,"motion":str(core.movement._states[flight_actor])}
	flight_actor = ""

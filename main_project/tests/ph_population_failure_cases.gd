extends "res://tests/ph_population_cases.gd"
## A real static blocker exhausts the source's exact authored alternatives.
class BlockedPopulation extends "res://scripts/world/dungeon_population.gd":
	var review: WeakRef
	var seeded := false
	func initialize(owner: Object, ticket: Dictionary) -> Dictionary:
		if not seeded:
			seeded = true
			if review.get_ref().stage == "cancel":
				core().enemies.faults.before_commit = func():
					var work: Dictionary = core().enemies._operations.values()[0]
					var result: Dictionary = core().enemies.cancel(owner,ticket.scope,work.request.operation)
					review.get_ref().check("cancellation removes unpublished actor","cancelled",result.kind)
		return super.initialize(owner,ticket)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	var population := BlockedPopulation.new(h.session_shell.core.world)
	population.review = weakref(self); h.session_shell.core.world.population = population
	return await super.run(h,fixture)
func before_population_prepare(_fixture: Dictionary) -> bool:
	if stage != "cancel": core.state_changed.connect(block_before_physics)
	if stage != "optional": return true
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value
	layout.data.population.sources[0].required = false
	write(host.controller.mods.root.path_join("Overrides/population-optional.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout.data}}]}))
	return true
func block_before_physics(_old: Dictionary, current: Dictionary, _reason: String) -> void:
	if current.phase != "initializing" or observations.has("blocked_source"): return
	var a: Node = shell.dungeon_assembly
	if a._prepared.is_empty(): return
	var source: Dictionary = a.enemy_sources(a._prepared.ticket).sources.values().filter(func(s: Dictionary): return s.declaration.enabled and s.declaration.selection.kind != "excluded")[0]
	if stage == "flight-required":
		source = a.enemy_sources(a._prepared.ticket).sources.values().filter(func(s: Dictionary): return s.declaration.placement == "placement-00001" and s.declaration.record == "record-00003")[0]
		check("required obstruction targets the preserved original flying source",[true,"dungeon-bat"],[source.declaration.required,source.declaration.selection.id])
	var wall := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(4,6,4); shape.shape = box; wall.add_child(shape); a._prepared_root.add_child(wall)
	wall.position = Vector3(source.slot.poses[0].sole[0],source.slot.poses[0].sole[1],source.slot.poses[0].sole[2])+Vector3.UP*0.5
	observations.blocked_source = source.id
func expected_population_ready() -> bool: return stage == "optional"
func population_failure_checks() -> void:
	check("failed population leaves no published NPC",{},core.enemies._actors)
	check("failed population releases construction",{},core.enemies._operations)
	check("failed population removes actual bodies",{},core.enemies.placement._bodies)
	check("failed population releases staged CHAR",{},core.actors._actors)
	check("failed population releases item grants",{},core.items._possessions)
	check("failed population releases visit state",{},core.world.population.state)
	check("failed population exposes safe menu recovery",true,core.recover_menu()); shell.render()
func population_checks() -> void:
	var p: Dictionary = core.world.population.state
	check("optional source settles only after real exhaustion","absent",p.sources[observations.blocked_source].status)
	check("explicit absent reason","optional-placement-exhausted",p.sources[observations.blocked_source].reason)
	check("other required sources all placed",enabled_population_count()-1,core.enemies._actors.size())
	check("optional construction processing released",{},core.enemies._operations)
	check("optional MOVE processing released",{},core.enemies.placement._receipts)
	for binding: Dictionary in core.items._contexts.values():
		if binding.owner.get_ref() != core.enemies: continue
		for id: String in binding.contexts: check("no absent-source ITEM custody "+id,true,core.enemies._actors.has(id))

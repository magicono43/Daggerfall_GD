extends "res://tests/ph_population_cases.gd"
## Failure-only seams; successful construction still uses all actual owners.
class RetryPopulation extends "res://scripts/world/dungeon_population.gd":
	var review: WeakRef
	func initialize(owner: Object, ticket: Dictionary) -> Dictionary:
		var previous := {}; var kind := ""
		for attempt in 5:
			var r: Dictionary = super.initialize(owner,ticket)
			if r.ok:
				review.get_ref().check("physical and ITEM retries settle",4,attempt)
				return r
			var facts := {"rng":core().randomness.snapshot(),"items":core().items._possessions.duplicate(true),"assignments":core().enemies._operations.duplicate(true),"body_ids":core().enemies.placement._bodies.keys()}
			review.get_ref().check("controlled real construction failure "+str(attempt),"recovery" if attempt < 2 else "equipment_recovery",r.get("kind"))
			if kind == r.get("kind"):
				for field: String in facts: review.get_ref().check("exact retry preserves "+kind+"/"+field,previous[field],facts[field])
			previous = facts; kind = r.get("kind","")
			if attempt == 1: core().enemies.faults.erase("after_physics")
			if attempt == 3: core().enemies.faults.erase("equipment_ack")
		return fail("Controlled retained construction did not settle.")
class RetryWorld extends "res://scripts/world/local_session.gd":
	func _init(c: RefCounted) -> void:
		super(c)
		population = RetryPopulation.new(self)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	var c: RefCounted = h.session_shell.core
	c.retiring.disconnect(c.world.retire_scope)
	var world := RetryWorld.new(c); world.population.review = weakref(self); c.world = world
	c.retiring.connect(world.retire_scope)
	c.enemies.faults = {"after_physics":true,"equipment_ack":true}
	return await super.run(h,fixture)

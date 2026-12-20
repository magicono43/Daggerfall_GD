extends "res://tests/ph_population_cases.gd"
## Failure-only seams; successful construction still uses all actual owners.
class RetryPopulation extends "res://scripts/world/dungeon_population.gd":
	var review: WeakRef
	var fit_checks := 0
	var interrupt_random := true

	func _select(source: Dictionary) -> Dictionary:
		var selected := super._select(source)
		if selected.ok and source.declaration.selection.kind == "profile" and not state.sources.has(source.id):
			if interrupt_random:
				core().enemies.faults.after_physics = true
				interrupt_random = false
			if core().enemies._operations.is_empty():
				core().enemies.faults.before_commit = check_candidate_bodies
		return selected

	# While the selected actor is still awaiting its first physical commit,
	# check every eligible body at the original marker against the live room.
	# Only the assigned body is actually installed.
	func check_candidate_bodies() -> void:
		var enemies: RefCounted = core().enemies
		var pending: Dictionary = enemies._operations.values().front()
		var r: Dictionary = pending.request
		var pose: Array = pending.slot.poses[0].sole
		var marker := Vector3(pose[0],pose[1],pose[2])
		var request := {"session":r.session,"actor":pending.actor,"operation":r.operation,
			"layout_ticket":r.layout_ticket,"content":pending.content,"source_marker":marker}
		for id: String in pending.slot.archetypes:
			var actor: Dictionary = enemies._definition(id,"archetype").record.value
			var body: Dictionary = enemies._definition(actor.body,"body").record.value
			request.surface = core().actors.definitions.query("npc.movement","profiles",actor.movement).record.value.surface
			var fit: Dictionary = enemies.placement.ground_source(request,body,marker,pending.slot.support)
			review.get_ref().check("marker fit "+pending.slot.placement+"/"+pending.slot.record+" "+id,true,fit.ok)
			fit_checks += 1

	func initialize(owner: Object, ticket: Dictionary) -> Dictionary:
		var previous := {}; var kind := ""
		for attempt in 7:
			var r: Dictionary = super.initialize(owner,ticket)
			if r.ok:
				review.get_ref().check("fixed and random physical and ITEM retries settle",6,attempt)
				review.get_ref().check("all six bodies fit all 17 random markers",102,fit_checks)
				return r
			review.get_ref().check("pending population keeps its selection",false,apply_settings({ALTERNATE_SETTING:false}))
			var facts := {"rng":core().randomness.snapshot(),"items":core().items._possessions.duplicate(true),"assignments":core().enemies._operations.duplicate(true),"body_ids":core().enemies.placement._bodies.keys()}
			review.get_ref().check("controlled real construction failure "+str(attempt),"equipment_recovery" if attempt in [2,3] else "recovery",r.get("kind"))
			if kind == r.get("kind"):
				for field: String in facts: review.get_ref().check("exact retry preserves "+kind+"/"+field,previous[field],facts[field])
			previous = facts; kind = r.get("kind","")
			if attempt in [1,5]: core().enemies.faults.erase("after_physics")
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

func population_checks() -> void:
	super.population_checks()
	check("physical retry never rerolls the random occupant",17,core.randomness.snapshot().sources["npc-population"].logical_count)

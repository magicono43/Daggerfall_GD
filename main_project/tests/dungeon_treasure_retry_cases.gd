extends "res://tests/dungeon_treasure_cases.gd"
## Actual WORLD/ITEM source path with failure-only admission/acknowledgement.
class RetrySources extends "res://scripts/world/dungeon_treasure.gd":
	var review: WeakRef
	func initialize(owner: Object, ticket: Dictionary) -> Dictionary:
		var last_rng := {}; var last_items := {}; var phase := ""
		var pinned := {}
		var pools := {"WP":"review-weapons","AM":"ph-ordinary-armor","CL":"ph-ordinary-clothing-female","ammunition":"ph-ordinary-ammo"}
		for attempt in 5:
			var result: Dictionary = super.initialize(owner,ticket)
			if result.ok:
				review.get_ref().check("Treasure retained source eventually settles",4,attempt)
				return result
			var current_phase: String = result.get("kind","")
			review.get_ref().check("Treasure real failure retains assignment",true,result.get("recovery") == "retained-loot-v1" and not core().items.loot._states.is_empty())
			if core().items.loot._states.is_empty(): return result
			var pending: Dictionary = core().items.loot._states.values()[0]
			for category: String in pools:
				var chosen: Array = pending.selected.filter(func(pick): return pick.stage == category)
				var body := "male-elf" if category == "ammunition" else "female-human"
				review.get_ref().check("Retry pins selected body and pool "+category,true,chosen.size() == 1 and chosen[0].get("body") == body and chosen[0].pool == pools[category])
				if chosen.size() != 1: return result
				if not pinned.has(category): pinned[category] = chosen[0].duplicate(true)
				review.get_ref().check("Retry keeps exact "+category+" choice",pinned[category],chosen[0])
			if phase == current_phase:
				review.get_ref().check("Treasure retry preserves assigned RNG "+phase,last_rng,core().randomness.snapshot())
				review.get_ref().check("Treasure retry preserves exact allocated items "+phase,last_items,core().items._possessions)
			if current_phase == "review_admission": review.get_ref().check("Treasure failed publication has no source items",[],core().items.collections._records(_work.record.container))
			last_rng = core().randomness.snapshot(); last_items = core().items._possessions.duplicate(true); phase = current_phase
		return fail("Review retry did not settle.")
class RetryWorld extends "res://scripts/world/local_session.gd":
	var rejects := 2
	var failed_acks := 2
	func _init(c: RefCounted) -> void:
		super(c)
		treasure = RetrySources.new(self)
	func collection_admit(request: Dictionary) -> Dictionary:
		if request.get("action") == "loot-assignment" and rejects > 0:
			rejects -= 1
			return {"ok":false,"kind":"review_admission"}
		return super.collection_admit(request)
	func loot_complete(event: Dictionary) -> Dictionary:
		var actual: Dictionary = super.loot_complete(event)
		if actual.ok and failed_acks > 0:
			failed_acks -= 1
			return {"ok":false,"kind":"review_ack"}
		return actual
func run(h: Control, fixture: Dictionary) -> Dictionary:
	var c: RefCounted = h.session_shell.core
	var world := RetryWorld.new(c)
	world.treasure.review = weakref(self)
	c.world = world
	return await super.run(h,fixture)

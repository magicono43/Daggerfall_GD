extends RefCounted
## Independent of tactical randomness. Only the slot, ability to survive,
## and order of requests are controlled. Use real spells, MAGIC and MOVE.
const IMP := {"006":24,"009":5,"027":50,"041":10}
const SHAMAN := {"005":27,"006":24,"020":99,"023":42,"029":37}

static func exercise(t: RefCounted, resident: Dictionary) -> void:
	var core: RefCounted = t.core
	var scope: String = core.snapshot().session
	var actor: String = resident.actor
	var imp: bool = t.stage == "library-imp"
	var prices := IMP if imp else SHAMAN
	var ids := prices.keys().map(func(k): return "classic-spell-"+k)
	t.check("assigned in source order",ids,resident.assignment.spells)
	var current: Dictionary = core.actors.vital_projection(scope,actor).current
	t.check("starting pool",120 if imp else 230,current.magicka)
	var reserve: Dictionary = core.enemy_spells._reserve_needed(resident.assignment.duplicate(true),{"order":["self","melee"]})
	t.check("no hypothetical heal reserve",{"ok":true,"needed":false},reserve)
	t.observations.library = []
	t.observations.initial_health = t.health()
	t.check("player survives controlled series",true,t.health() > 125)
	if resident.assignment.spells != ids or t.health() <= 125: return
	var initial: Dictionary = t.tick(100)
	t.check("actual opportunity installs learned spells",true,initial.ok and core.magic.initialized(scope,actor))
	if not initial.ok or not core.magic.initialized(scope,actor): return
	var original: Vector3 = core.casting.world.context().poses[actor].position
	var released := []
	core.casting.released.connect(func(e): released.append(e.duplicate(true)))
	for key: String in prices:
		var id := "classic-spell-"+key
		# Let the preceding projectile's visual expire on the real clock
		# before comparing the next close cast to the source strip.
		if key in ["023","027"]:
			for step in 32:
				if t.shell.spell_presentation.impacts.is_empty(): break
				if not t.tick(50).ok:
					t.check("impact expiry interval",true,false)
					return
				# AV releases expired sprites on a process frame.
				await t.render_frames(1)
			t.check("prior impact retired",true,t.shell.spell_presentation.impacts.is_empty())
			# Use the starting slot again for a repeatable camera distance.
			var owner: Node = core.enemies.placement
			var body: Dictionary = owner._bodies[actor]
			body.node.global_position = original
			body.position = original
			owner._index_body(actor)
			owner._invalidate_pose(actor)
			core.sensing.relevance.wake(actor)
		var ctx: Dictionary = core.casting.world.context()
		if not ctx.ok:
			t.check("live pose",true,ctx.ok)
			return
		var own: Dictionary = ctx.poses[actor]
		var distance: float = own.position.distance_to(ctx.poses[core.player_actor].position)
		var direction: Vector3 = (ctx.poses[core.player_actor].position-own.eye).normalized()
		var ready: Dictionary = t.npc_selection(actor,id,{"origin":own.eye,"direction":direction})
		var begin: Dictionary = t.attempt_cast(actor) if ready.ok else ready
		t.check(id+" request",true,begin.ok)
		if not begin.ok:
			t.observations.failure = begin
			return
		var cast: Dictionary = core.casting._casts[actor].duplicate(true)
		var quote: Dictionary = core.casting.quote(actor,cast.selection.settings)
		var paid: int = released.size()
		var before: int = t.health()
		var mana: int = core.actors.vital_projection(scope,actor).current.magicka
		var sample := {"id":id,"distance":distance,"settings":cast.selection.settings,"cost":quote.cost,"power":quote.context.level,"before":before}
		t.observations.library.append(sample)
		t.check(id+" live quote",prices[key],quote.cost)
		t.check(id+" duplicate rejected",false,core.casting.attempt(core.provider,t._last_request).ok)
		if key in ["023","027"]:
			var world: RefCounted = core.casting.world
			var policy: Dictionary = core.casting.delivery_policy()
			var aim := {"origin":own.eye,"direction":direction}
			var contact: Dictionary = world.prepare(actor,cast.selection.settings,aim,policy)
			var full: Dictionary = world.area(ctx,own.position,policy.area_radius,actor,true,"area-self")
			t.check("full and bounded sphere agree, exclude caster",[[core.player_actor],full.targets],[contact.targets,contact.targets])
			t.check("outside sphere excluded",[],world.area(ctx,own.position,0.1,actor,true,"area-self").targets)
			t.face_caster(actor)
			t.check("advance actual wind-up",true,t.tick(100).ok)
			await t.show_frames(2)
			t.shell.enemy_visuals.render()
			sample.image = t.shell.enemy_visuals.instances[actor].image
			await t.shot("library-windup")
		for step in 20:
			var result: Dictionary = t.tick(50)
			if not result.ok:
				t.check(id+" simulation",true,result.ok)
				t.observations.failure = result
				return
			if not core.casting.casting(actor) and core.casting._flights.is_empty(): break
		sample.after = t.health()
		sample.mana = core.actors.vital_projection(scope,actor).current.magicka
		sample.effects = core.timed_effects._states.get(actor,{}).values().filter(func(r): return r.spell == id)
		t.check(id+" exactly one release",paid+1,released.size())
		t.check(id+" paid once",mana-prices[key],sample.mana)
		t.check(id+" recovery and flight settled",true,not core.casting.casting(actor) and core.casting._flights.is_empty())
		if cast.selection.settings.target == "self":
			var effect: String = {"005":"invisibility-normal","009":"free-action","020":"spell-resistance","041":"chameleon-normal"}[key]
			t.check(id+" timed effect",[[effect,76 if key == "020" else 1]],sample.effects.map(func(r): return [r.effect,r.power]))
		else:
			t.check(id+" applies damage",true,sample.after < before)
		t.check(id+" one correct recipient",[actor if cast.selection.settings.target == "self" else core.player_actor],t.outcomes.filter(func(e): return e.cast == cast.id).map(func(e): return e.target))
		t.check(id+" release precedes one impact",["release","impact"],t.cues.filter(func(e): return e.cast == cast.id).map(func(e): return e.kind))
		if key in ["023","027"]:
			await t.show_frames(2)
			await t.shot("library-area")
			t.observations.audio_submissions = t.shell.spell_presentation.submissions.duplicate()
			t.check("release reaches audio submission",true,t.shell.spell_presentation.submissions.release > 0)
	t.observations.applications = t.outcomes
	t.observations.resolutions = t.resolutions
	t.observations.cues = t.cues
	t.check("no parallel AI decisions",prices.size(),t.starts.size())

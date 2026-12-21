extends RefCounted
## Held stock physics. Withdraw only the source's own collider (MOVE also
## excludes its actor ID). All other residents, doors and player stay put.
static func verify(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var move: Node = c.enemies.placement
	var sources: Dictionary = t.shell.dungeon_assembly.enemy_sources(c.world._ticket)
	t.check("geometry has live sources",true,sources.ok and move._bodies.size() == 42)
	if not sources.ok or move._bodies.size() != 42: return
	var flags := {}
	var types := {}
	var poses := {}
	var errors := {}
	var attempts := {}
	var alternatives := []
	var first := 0
	var blocked := 0
	var original: Dictionary = c.randomness.snapshot()
	for s: Dictionary in sources.sources.values():
		if s.identity.role != "random-enemy": continue
		var slot: Dictionary = s.slot
		var key: String = s.identity.placement+"/"+s.identity.record
		var flag := int(s.declaration.guard.parameters.flags)
		flags[flag] = flags.get(flag,0)+1
		t.check("full distinct pool "+key,15,slot.archetypes.size())
		var current: Dictionary = c.world.population.state.sources[s.id]
		var live: Dictionary = move._bodies[current.actor]
		var request: Dictionary = live.request.duplicate(true)
		var layer: int = live.node.collision_layer
		var marker: Vector3 = request.source_marker
		# The same point with the incumbent collider is not free.
		if not move.ground_source(request,live.body,marker,slot.support).ok: blocked += 1
		live.node.collision_layer = 0
		poses[key] = []
		for id: String in slot.archetypes:
			if not types.has(id):
				var actor: Dictionary = c.enemies._definition(id,"archetype").record.value
				var motion: Dictionary = c.actors.definitions.query("npc.movement","profiles",actor.movement).record.value
				types[id] = {"body":c.enemies._definition(actor.body,"body").record.value,"surface":motion.surface}
			var body: Dictionary = types[id].body
			request.surface = types[id].surface
			var tried := []
			for p: Dictionary in slot.poses:
				var point := Vector3(p.sole[0],p.sole[1],p.sole[2])
				var grounded: Dictionary = move.ground_source(request,body,point,slot.support)
				if not grounded.ok:
					tried.append(grounded.kind)
					continue
				var fit: Dictionary = move.validate(request,body,grounded.sole)
				if not fit.ok:
					tried.append(fit.kind)
					continue
				if body.locomotion == "flying":
					t.check("air centre "+key+id,true,fit.position.is_equal_approx(point+Vector3.UP*float(slot.support.flying_centre_y)))
				else:
					t.check("ground support "+key+id,true,fit.sole.y >= point.y+slot.support.lift-slot.support.depth and fit.sole.y <= point.y+slot.support.lift)
				attempts[tried.size()] = attempts.get(tried.size(),0)+1
				if tried.is_empty(): first += 1
				else: alternatives.append([key,id,tried,fit.sole])
				poses[key].append([fit.position,float(body.height),float(body.radius),id])
				break
			if tried.size() == slot.poses.size(): errors[key+":"+id] = tried
		live.node.collision_layer = layer
	t.check("positive dry flags",{1:3,2:3,3:1,4:5,5:3,6:2},flags)
	t.check("occupied source rejected",17,blocked)
	t.check("all 17 x 15 dry body combinations",{},errors)
	# No successful first eligible poses can conflict even if both neighbors
	# change to larger bodies on the same return.
	var conflicts := []
	var pairs := 0
	for key: String in poses:
		for other: String in poses:
			if other >= key: continue
			for a: Array in poses[key]:
				for b: Array in poses[other]:
					pairs += 1
					var d: Vector3 = a[0]-b[0]
					if absf(d.y) < (a[1]+b[1])*0.5 and Vector2(d.x,d.z).length() < a[2]+b[2]+0.01:
						conflicts.append([key,a[3],other,b[3]])
	t.check("no neighboring placement overlap",[],conflicts)
	t.check("independent pair coverage",30600,pairs)
	t.check("placement review consumes no randomness",true,original == c.randomness.snapshot())
	t.observations.marker_geometry = {"first":first,"alternatives":attempts,"details":alternatives,"blocked":blocked,"pairs":pairs,"errors":errors}

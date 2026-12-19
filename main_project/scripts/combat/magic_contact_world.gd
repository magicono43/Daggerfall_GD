extends RefCounted
## Checked MAGIC geometry over the actual MOVE capsules and ready LOC space.
## No effect/defense query occurs here. Controlled payloads address living actors.
const D = preload("res://scripts/magic/definitions.gd")
const Contact = preload("res://scripts/combat/melee_contact.gd")
var _shell: WeakRef
var context_probe := {} # DEV aggregates only for an explicitly observed interval.
var sweep_probe: Dictionary = {} # Optional aggregate counts, no frame history.
func _init(shell: RefCounted) -> void: _shell = weakref(shell)
func fail(reason: String) -> Dictionary: return D.fail("magic_geometry_unavailable",reason)
static func vector(v: Vector3) -> Array: return [v.x,v.y,v.z]
static func point(v: Array) -> Vector3: return Vector3(v[0],v[1],v[2])
func context() -> Dictionary:
	return _read_context(null)
## Only the stock pure owner composition opts into narrowing early aim reads.
## Custom world/player/NPC/LOC providers retain the original full dispatch.
func prepared_tactical_queries() -> bool:
	var shell: RefCounted = _shell.get_ref()
	var placement: Object = shell.core.enemies.placement
	return get_script().resource_path == "res://scripts/combat/magic_contact_world.gd" and shell.placement.has_method("prepared_player_queries") and shell.placement.prepared_player_queries() == true and placement.has_method("prepared_contact_queries") and placement.prepared_contact_queries() == true
func target_context(actor: String, target: String) -> Dictionary:
	return _read_context([actor] if actor == target else [actor,target])
func _read_context(requested: Variant) -> Dictionary:
	return _gather_context(requested,null)

func _gather_context(requested: Variant, touch: Variant) -> Dictionary:
	var began := Time.get_ticks_usec() if not context_probe.is_empty() else 0
	var shell: RefCounted = _shell.get_ref(); var core: RefCounted = shell.core; var scope: String = core.snapshot().session
	var player: Dictionary = shell.placement.ground_context(scope)
	if not player.ok: return fail("Required current MOVE/LOC context unavailable.")
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(player.ticket)
	if space == null: return fail("Collision is not ready; it cannot be treated as empty space.")
	if touch != null:
		var roster: Array = core.enemies.sensory_roster(scope)
		var batch: Dictionary = core.enemies.placement.touch_poses(scope,player.ticket,roster,touch.caster,touch.start,touch.end,touch.radius)
		if not batch.ok: return fail("Required actor contact pose unavailable.")
		var hero: Dictionary = shell.placement.sensory_pose(scope,player.ticket)
		if not hero.ok: return fail("Required actor contact pose unavailable.")
		batch.poses[core.player_actor] = hero
		batch.exclude.push_front(hero.rid)
		if began:
			context_probe.usec += Time.get_ticks_usec()-began
			context_probe.poses += batch.poses.size()
			context_probe["bounded"] = int(context_probe.get("bounded",0))+1
			context_probe["excluded"] = batch.exclude.size()
		return {"ok":true,"space":space,"poses":batch.poses,"exclude":batch.exclude,"scope":scope,"ticket":player.ticket}
	var poses := {}; var excluded: Array[RID] = []
	var actors: Array = [core.player_actor]+core.enemies.sensory_roster(scope) if requested == null else []
	if requested != null:
		for actor: String in requested:
			if actor == core.player_actor or core.enemies.sensory_actor(scope,actor,true).ok: actors.append(actor)
	var placement: Object = core.enemies.placement
	var bulk := {}
	var batched: bool = requested == null and placement.has_method("prepared_contact_queries") and placement.prepared_contact_queries() == true
	if batched:
		var bindings := {}
		for actor: String in actors:
			if actor != core.player_actor: bindings[actor] = player.ticket
		bulk = placement.sensory_poses(scope,bindings)
	for actor: String in actors:
		var pose: Dictionary
		if actor == core.player_actor: pose = shell.placement.sensory_pose(scope,player.ticket)
		elif batched: pose = bulk.get(actor,{"ok":false})
		else: pose = placement.sensory_pose(scope,actor,player.ticket)
		if not pose.ok: return fail("Required actor contact pose unavailable.")
		poses[actor] = pose; excluded.append(pose.rid)
	if began:
		context_probe.usec += Time.get_ticks_usec()-began
		context_probe.poses += poses.size()
		if requested == null: context_probe.full += 1
		else: context_probe.narrow += 1
	return {"ok":true,"space":space,"poses":poses,"exclude":excluded,"scope":scope,"ticket":player.ticket}
## Shared release geometry only. Payload/payment remains with MAGIC or COMBAT.
func resolved_aim(ctx: Dictionary, actor: String, npc_aim: Dictionary) -> Dictionary:
	if not ctx.poses.has(actor): return fail("Current caster pose unavailable.")
	var pose: Dictionary = ctx.poses[actor]; var aim: Dictionary
	if actor == _shell.get_ref().core.player_actor:
		aim = _shell.get_ref().view.ray_context(ctx.scope)
		if not aim.ok: return aim
	else:
		if not preload("res://scripts/magic/casting.gd").valid_aim(npc_aim) or npc_aim.origin.distance_to(pose.get("eye",pose.position)) > 0.0001: return D.fail("invalid_release_aim","NPC release aim must originate at its own current MOVE eye; request again with current aim.")
		aim = {"origin":npc_aim.origin,"direction":npc_aim.direction}
	return aim.merged({"ok":true})
## Only exact stock providers may replace a full roster read. In particular,
## a derived world may implement custom context, membership or collisions.
func stock_release_geometry() -> bool:
	if get_script().resource_path != "res://scripts/combat/magic_contact_world.gd": return false
	var shell: RefCounted = _shell.get_ref()
	# Existing tactical batching opt-ins do not cover impact membership.
	var player: Script = shell.placement.get_script()
	var bodies: Script = shell.core.enemies.placement.get_script()
	var assembly: Node = shell.dungeon_assembly
	if not is_instance_valid(assembly): return false
	var loc: Script = assembly.get_script()
	return (player != null and player.resource_path == "res://scripts/move/placement_authority.gd"
		and bodies != null and bodies.resource_path == "res://scripts/move/actor_placement.gd"
		and loc != null and loc.resource_path in ["res://scripts/loc/dungeon_assembly.gd","res://scripts/loc/location_assembly.gd"]
		and shell.placement == shell.core.placement and shell.placement.assembly == assembly
		and shell.core.enemies.placement.assembly == assembly)

func _direct_npc(caster: String) -> bool:
	if get_script().resource_path != "res://scripts/combat/magic_contact_world.gd": return false
	var casting: RefCounted = _shell.get_ref().core.casting
	return (casting != null and casting.get_script() == preload("res://scripts/magic/casting.gd")
		and casting.world == self and casting.direct_npc_queries(caster))

func prepare(actor: String, spell: Dictionary, npc_aim: Dictionary, policy: Dictionary) -> Dictionary:
	# A point sweep bounds a caster-centred sphere. Keep every body RID
	# excluded from world rays, including bodies outside the volume.
	if spell.target == "area-self" and _direct_npc(actor):
		var own := target_context(actor,actor)
		if not own.ok: return own
		if not own.poses.has(actor): return fail("Current caster pose unavailable.")
		var local := _area_context(actor,own.poses[actor].position,float(policy.area_radius))
		return _prepare(local,actor,spell,npc_aim,policy)
	if spell.target == "touch" and not policy.has("door") and _direct_npc(actor) and preload("res://scripts/magic/casting.gd").valid_aim(npc_aim):
		var end: Vector3 = npc_aim.origin+npc_aim.direction*float(policy.touch_reach)
		var bounds := {"caster":actor,"start":npc_aim.origin,"end":end,"radius":float(policy.touch_radius)}
		return _prepare(_gather_context(null,bounds),actor,spell,npc_aim,policy)
	var ctx := target_context(actor,actor) if spell.target == "self" and _direct_npc(actor) else context()
	return _prepare(ctx,actor,spell,npc_aim,policy)

## Capture after sight, only during a pure NPC scan. The caller may reuse
## the complete poses until this decision ends, never an earlier hit.
func tactical_touch(actor: String, spell: Dictionary, aim: Dictionary, policy: Dictionary, prepared: Dictionary) -> Dictionary:
	var ctx := context()
	var result := _prepare(ctx,actor,spell,aim,policy)
	# A derived provider can opt into pure pose batches while supplying
	# different contact_candidates rules. Only reuse the stock MOVE bounds.
	var placement: Object = _shell.get_ref().core.enemies.placement
	var script: Script = placement.get_script()
	if result.ok and script != null and script.resource_path == "res://scripts/move/actor_placement.gd":
		prepared.touch = ctx
	return result

func _prepare(ctx: Dictionary, actor: String, spell: Dictionary, npc_aim: Dictionary, policy: Dictionary) -> Dictionary:
	if not ctx.ok: return ctx
	var aim := resolved_aim(ctx,actor,npc_aim)
	if not aim.ok: return aim
	var pose: Dictionary = ctx.poses[actor]
	var mode: String = spell.target
	if mode == "self": return {"ok":true,"kind":"contact","targets":[actor],"origin":vector(pose.position),"mode":mode,"source_origin":vector(aim.origin)}
	if mode == "area-self":
		var contact := area(ctx,pose.position,float(policy.area_radius),actor,true,mode)
		contact["source_origin"] = vector(aim.origin); return contact
	if mode == "touch":
		if not context_probe.is_empty(): context_probe.touch += 1
		var end: Vector3 = aim.origin+aim.direction*float(policy.touch_reach)
		var door: String = policy.get("door","")
		var hit := sweep(ctx,actor,aim.origin,end,float(policy.touch_radius),true,not door.is_empty())
		if not door.is_empty():
			# The sphere supplies obstruction and actor priority. Require a
			# forward surface within reach, even for initial overlap.
			var target: Dictionary = hit.get("door",{})
			if not target.is_empty():
				var ray := PhysicsRayQueryParameters3D.create(aim.origin,end,0xffffffff & ~preload("res://scripts/loc/mechanisms.gd").TARGET_LAYER,ctx.exclude)
				ray.collide_with_areas = true; ray.hit_from_inside = true
				var witness: Dictionary = ctx.space.intersect_ray(ray)
				if witness.is_empty() or _shell.get_ref().core.interactions.spell_contact(self,ctx,[witness],witness.position).get("id") != target.id: target = {}
			return {"ok":true,"kind":"contact","door":target,"targets":[],"origin":vector(hit.point),"mode":mode,"source_origin":vector(aim.origin)}
		if not context_probe.is_empty(): context_probe.hit = hit.actor
		if hit.actor.is_empty(): return D.fail("no_touch_target","No potentially eligible unobstructed actor is in touch range.")
		return {"ok":true,"kind":"contact","targets":[hit.actor],"origin":vector(hit.point),"mode":mode,"source_origin":vector(aim.origin)}
	return {"ok":true,"kind":"flight","mode":mode,"position":vector(aim.origin),"direction":vector(aim.direction),"radius":float(policy.radius),"speed":float(policy.speed),"area_radius":float(policy.area_radius)}
## Earliest swept sphere/capsule entry, including initial overlap. Bisection uses
## the convex capsule distance; support width never extends true touch reach.
static func capsule_fraction(start: Vector3, end: Vector3, pose: Dictionary, radius: float) -> float:
	var axis: float = maxf(0,float(pose.shape.height)*0.5-float(pose.shape.radius))
	var low: Vector3 = pose.position-Vector3.UP*axis; var high: Vector3 = pose.position+Vector3.UP*axis
	var total: float = float(pose.shape.radius)+radius
	if Geometry3D.get_closest_point_to_segment(start,low,high).distance_squared_to(start) <= total*total: return 0.0
	var pair := Geometry3D.get_closest_points_between_segments(start,end,low,high)
	if pair[0].distance_squared_to(pair[1]) > total*total: return 2.0
	var length: float = start.distance_squared_to(end)
	if length <= 1e-16: return 2.0
	var left := 0.0; var right: float = clampf((pair[0]-start).dot(end-start)/length,0,1)
	for i in 32:
		var middle: float = (left+right)*0.5; var p: Vector3 = start.lerp(end,middle)
		if Geometry3D.get_closest_point_to_segment(p,low,high).distance_squared_to(p) <= total*total: right = middle
		else: left = middle
	return right
static func _touch_witness(ctx: Dictionary, caster: String, pose: Dictionary, start: Vector3, end: Vector3, point: Vector3) -> bool:
	if point.distance_squared_to(start) > start.distance_squared_to(end) or (point-start).dot(end-start) < 0: return false
	var ray := PhysicsRayQueryParameters3D.create(start,point,0xffffffff,[ctx.poses[caster].rid,pose.rid])
	ray.hit_from_inside = true
	return ctx.space.intersect_ray(ray).is_empty()

func sweep(ctx: Dictionary, caster: String, start: Vector3, end: Vector3, radius: float, touch := false, door := false) -> Dictionary:
	var sphere := SphereShape3D.new(); sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new(); query.shape = sphere; query.transform = Transform3D(Basis(),start); query.motion = end-start; query.exclude = ctx.exclude; query.margin = 0.0
	var fraction := 2.0; var actor := ""
	if door:
		query.collide_with_areas = true
		query.collision_mask = 0xffffffff & ~preload("res://scripts/loc/mechanisms.gd").TARGET_LAYER
	var contacts: Array = ctx.space.intersect_shape(query,8 if door else 1)
	var unsafe := 0.0
	var queries := 1
	if not contacts.is_empty(): fraction = 0.0
	else:
		var motion: PackedFloat32Array = ctx.space.cast_motion(query)
		queries += 1
		if motion.size() == 2 and motion[0] < 1.0:
			fraction = float(motion[0]); unsafe = float(motion[1])
	var ids: Array = ctx.poses.keys(); ids.sort()
	for id: String in ids:
		if id == caster: continue
		var pose: Dictionary = ctx.poses[id]
		if touch and (pose.position-start).dot((end-start).normalized()) < 0: continue
		var at := capsule_fraction(start,end,pose,radius)
		if at > 1.0 or at >= fraction-0.000001: continue # Solid world wins ties.
		if touch:
			var contact: Vector3 = start.lerp(end,at)
			var potential := _touch_witness(ctx,caster,pose,start,end,Contact.nearest_contact(start,pose))
			if not potential:
				for witness: Vector3 in Contact.surface_samples(pose):
					if _touch_witness(ctx,caster,pose,start,end,witness):
						potential = true
						break
			if not potential: continue
		fraction = at; actor = id
	var result := {"hit":fraction <= 1.0,"actor":actor,"point":start.lerp(end,minf(1,fraction)),"fraction":fraction}
	if door and result.hit and actor.is_empty():
		# cast_motion supplies fractions only. Resolve identity at its unsafe
		# boundary, never with a second sweep or a ray from the current view.
		if contacts.is_empty():
			query.motion = Vector3.ZERO
			query.transform.origin = start.lerp(end,unsafe)
			contacts = ctx.space.intersect_shape(query,8)
			queries += 1
		if contacts.size() < 8: result["door"] = _shell.get_ref().core.interactions.spell_contact(self,ctx,contacts,result.point)
	if sweep_probe.get("enabled",false):
		var key := ("door" if door else "ordinary")+("-impact-" if result.hit else "-step-")+str(queries)
		sweep_probe[key] = int(sweep_probe.get(key,0))+1
	return result
func area(ctx: Dictionary, origin: Vector3, radius: float, caster: String, exclude_caster: bool, mode: String) -> Dictionary:
	var candidates := []
	for actor: String in ctx.poses:
		if exclude_caster and actor == caster: continue
		var pose: Dictionary = ctx.poses[actor]; var distance := INF
		for witness: Vector3 in Contact.contacts(origin,pose):
			if witness.distance_squared_to(origin) > radius*radius: continue
			# Areas are shielded by solid WORLD/doors, not by the caster's own
			# capsule or another recipient. Actor blocking remains flight-specific.
			var ray := PhysicsRayQueryParameters3D.create(origin,witness,0xffffffff,ctx.exclude); ray.hit_from_inside = true
			if ctx.space.intersect_ray(ray).is_empty(): distance = minf(distance,origin.distance_squared_to(witness))
		if distance != INF: candidates.append({"actor":actor,"distance":distance})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary): return a.distance < b.distance if a.distance != b.distance else a.actor < b.actor)
	return {"ok":true,"kind":"contact","targets":candidates.map(func(c: Dictionary): return c.actor),"origin":vector(origin),"mode":mode,"area_radius":radius}
func _area_context(actor: String, origin: Vector3, radius: float) -> Dictionary:
	return _gather_context(null,{"caster":actor,"start":origin,"end":origin,"radius":radius})

## Frozen area membership is requalified before that recipient's first entry.
## Later arrivals are never appended to an already released impact.
func recipient_current(caster: String, delivery: Dictionary, actor: String) -> Dictionary:
	# A direct recipient is frozen by the checked release. Re-read that
	# recipient's current membership and pose after payment, never a cached
	# pose or another sweep that could select a new target.
	var ctx: Dictionary
	if delivery.mode in ["self","touch"] and _direct_npc(caster):
		ctx = target_context(actor,actor)
	elif delivery.mode == "area-self" and _direct_npc(caster):
		ctx = _area_context(actor,point(delivery.origin),float(delivery.get("area_radius",-1)))
	else:
		ctx = context()
	if not ctx.ok: return ctx
	if not ctx.poses.has(actor): return {"ok":true,"eligible":false}
	if delivery.mode not in ["area-self","area-range"]: return {"ok":true,"eligible":true}
	var origin := point(delivery.origin)
	var radius: float = delivery.get("area_radius",-1)
	if radius <= 0: return fail("Required released area radius unavailable.")
	for witness: Vector3 in Contact.contacts(origin,ctx.poses[actor]):
		if witness.distance_squared_to(origin) > radius*radius: continue
		var ray := PhysicsRayQueryParameters3D.create(origin,witness,0xffffffff,ctx.exclude); ray.hit_from_inside = true
		if ctx.space.intersect_ray(ray).is_empty(): return {"ok":true,"eligible":true}
	return {"ok":true,"eligible":false}
func flight(caster: String, f: Dictionary, seconds: float) -> Dictionary:
	var ctx := context()
	if not ctx.ok: return ctx
	var start := point(f.position); var end := start+point(f.direction)*float(f.speed)*seconds
	var hit := sweep(ctx,caster,start,end,float(f.radius),false,f.has("door"))
	var next: Dictionary = f.duplicate(true); next.position = vector(hit.point)
	if not hit.hit: return {"ok":true,"impact":false,"flight":next}
	var delivered: Dictionary = area(ctx,hit.point,float(f.area_radius),caster,false,f.mode) if f.mode == "area-range" else {"ok":true,"kind":"contact","targets":[] if hit.actor.is_empty() else [hit.actor],"origin":vector(hit.point),"mode":f.mode}
	if f.has("door"):
		delivered.targets = []
		delivered["door"] = hit.get("door",{})
	return {"ok":true,"impact":true,"flight":next,"delivery":delivered}

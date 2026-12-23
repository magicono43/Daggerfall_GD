extends RefCounted
## Stable native joins for the qualified LOC source-mesh bridge. No Node/RID,
## last-frame trajectory or completed activation is persisted.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const C = preload("res://scripts/save/native_context.gd")
static func fail(reason: String) -> Dictionary: return {"ok":false,"reason":reason}
static func bridge(a: Node, ground: RefCounted) -> RefCounted:
	var loc: Node = a.assembly.mechanism_owner()
	return loc.motion_provider if loc != null and ground.mechanisms.provider != null and ground.mechanisms.provider.get_ref() == loc.motion_provider else null

static func capture(a: Node, ground: RefCounted) -> Dictionary:
	var provider: RefCounted = bridge(a,ground)
	if provider == null or not ground.mechanisms.pending_commit.is_empty() or ground.mechanisms.reconstruction_required: return fail("Current settled source mechanism provider required.")
	if provider.mechanism_checkpoint().is_empty(): return fail("Actual admitted source collision/pose changed; native capture is unavailable.")
	var loc: Node = provider.owner()
	if ground.climbing.active():
		var identity: Dictionary = ground.climbing.state.contact.get("record",{})
		var key := str(identity.get("placement",""))+"/"+str(identity.get("record",""))
		if loc._states.has(key) and not loc._states[key].motion.is_empty(): return fail("Moving climb support must revalidate through MOVE before capture.")
	var value := {"schema":"move-source-support-v1","definition":loc.definition,"source":ground.mechanisms.source,"policy":ground.mechanisms.policy.duplicate(true),"sequence":provider.revision,"attachment":{}}
	var state: Dictionary = a.snapshot()
	var tuning: Dictionary = ground.profile.surface
	var contact: Dictionary = a._ground_support(a._actor.get_world_3d().direct_space_state,state.position,{"margin":tuning.motion_margin},tuning,tuning.contact_gap*3)
	if not a.air.airborne and contact.get("ok",false):
		for key: String in provider.states:
			var s: Dictionary = provider.states[key]
			if contact.get("collider") != s.body.get_instance_id(): continue
			if s.motion_definition.family != "translation": return fail("Native rider attachment to a rotating source control is unqualified.")
			var support: String = provider.supports[key]
			var retained: Dictionary = ground.mechanisms.attachment if ground.mechanisms.attachment.get("support") == support else {}
			var foot: Vector3 = state.position-Vector3.UP*state.shape.height*0.5
			value.attachment = {"key":key,"definition":s.definition,"support":support,"local_point":C.vector(s.body.global_transform.affine_inverse()*foot),"velocity":C.vector(retained.get("velocity",Vector3.ZERO)),"linear":C.vector(retained.get("linear",Vector3.ZERO)),"angular":C.vector(retained.get("angular",Vector3.ZERO)),"center":C.vector(s.body.global_position)}
	if not a.air.airborne and value.attachment.is_empty():
		for s: Dictionary in provider.states.values():
			if _supported({"pose":s.body.global_transform,"points":s.collision.shape.get_faces()},{"position":C.vector(state.position),"shape":state.shape},tuning): return fail("Ambiguous source support must settle before native capture.")
	return {"ok":true,"state":value}

static func validate(value: Variant) -> bool:
	if not value is Dictionary or not E.keys(value,["schema","definition","source","policy","sequence","attachment"]) or value.schema != "move-source-support-v1" or value.source != "source-mechanism-motion" or not value.definition is String or not E.N.integer(value.sequence,0,1000000000) or not value.policy is Dictionary or not preload("res://scripts/data/mechanism_policy.gd").reason(value.policy).is_empty() or value.policy.shape != "source-mesh-group" or not value.attachment is Dictionary: return false
	if value.attachment.is_empty(): return true
	var s: Dictionary = value.attachment
	if not E.keys(s,["key","definition","support","local_point","velocity","linear","angular","center"]) or not s.key is String or not s.definition is String or not s.support is String: return false
	for field in ["local_point","velocity","linear","angular","center"]:
		if not C.finite_vector(s[field],8192): return false
	return C.unpack(s.velocity).length() <= 2.00001 and C.unpack(s.linear).length() <= 2.00001 and C.unpack(s.angular) == Vector3.ZERO

static func validate_links(a: Node, payloads: Dictionary) -> Dictionary:
	var movement: Dictionary = payloads["base/movement"]
	var loc: Dictionary = payloads.get("base/mechanisms",{})
	var value: Dictionary = movement.ground.get("source_mechanism",{})
	# LOC keeps the departed dungeon's lift until disposition. No attachment
	# or motion driver may link it to the outdoor player.
	var world: Dictionary = payloads.get("base/world",{})
	if world.has("dormant"):
		if not value.is_empty() or world.traversal.dungeon != loc.get("layout") or movement.layout != world.get("layout") or world.get("area",{}).get("host",movement.layout) != world.traversal.exterior: return fail("A street or building pose cannot attach to a dormant mechanism.")
		return {"ok":true}
	var has_source: bool = loc.get("records",{}).values().any(func(r: Dictionary): return r.has("motion"))
	if value.is_empty(): return fail("Required source mechanism native state missing.") if has_source else {"ok":true}
	if not has_source or value.definition != loc.definition or value.sequence != loc.motion.sequence: return fail("MOVE/LOC source motion incarnation or sequence differs.")
	var native: RefCounted = a.assembly.mechanism_native_owner()
	var prepared: Dictionary = native.source_geometry(loc)
	if not prepared.ok: return prepared
	for g: Dictionary in prepared.geometry.values():
		if world.has("spatial"): g.pose.origin += C.unpack(world.spatial.translation)
		var policy: Dictionary = a.assembly.registry.query("move.mechanism","policy",g.motion.policy)
		const Policy = preload("res://scripts/data/mechanism_policy.gd")
		if not policy.ok or not E.N.equal_input(Policy.compatibility(policy.record.value),Policy.compatibility(value.policy)): return fail("Effective source motion policy changed.")
	var climb: Dictionary = movement.player.get("climb",{})
	var record: Dictionary = climb.get("contact",{}).get("record",{})
	var climb_key := str(record.get("placement",""))+"/"+str(record.get("record",""))
	if climb.get("mode","") in ["secure","slipping"] and not loc.records.get(climb_key,{}).get("motion",{}).is_empty(): return fail("Saved stationary climb grip belongs to a moving source.")
	var attachment: Dictionary = value.attachment
	var tuning: Dictionary = a.assembly.registry.query("move.ground","policy","player").record.value.surface
	if attachment.is_empty():
		if not movement.player.air.airborne:
			for candidate: Dictionary in prepared.geometry.values():
				if _supported(candidate,movement.player,tuning): return fail("Saved physical source rider lacks its required stable attachment.")
		return {"ok":true}
	var support: Dictionary = prepared.geometry.get(attachment.key,{})
	if support.is_empty() or support.definition != attachment.definition or support.support != attachment.support or movement.player.air.airborne or support.motion.family != "translation": return fail("Required stable source rider support missing or incompatible.")
	var velocity := C.unpack(attachment.velocity); var linear := C.unpack(attachment.linear)
	var motion: Dictionary = loc.records[attachment.key].motion
	if velocity.distance_to(linear) > 0.00001 or Vector2(linear.x,linear.z).length() > 0.0001: return fail("Saved vertical support point velocity is incoherent.")
	if not motion.is_empty() and (loc.records[attachment.key].blocked and linear.length() > 0.00001 or float(motion.elapsed) > 0.0 and linear.y*float(support.motion.amount)*float(motion.to-motion.from) < -0.0001): return fail("Saved point velocity contradicts current source travel.")
	var foot := C.unpack(movement.player.position)-Vector3.UP*float(movement.player.shape.height)*0.5
	if foot.distance_to(support.pose*C.unpack(attachment.local_point)) > 0.002 or C.unpack(attachment.center).distance_to(support.pose.origin) > 0.001: return fail("Saved relative rider attachment and physical pose disagree.")
	if not _supported(support,movement.player,tuning): return fail("Saved attachment has no feasible source-mesh support contact.")
	return {"ok":true}

static func _supported(support: Dictionary, player: Dictionary, tuning: Dictionary) -> bool:
	var foot := C.unpack(player.position)-Vector3.UP*float(player.shape.height)*0.5
	var radius: float = player.shape.radius
	var center := foot+Vector3.UP*radius
	var points: PackedVector3Array = support.points
	for at in range(0,points.size(),3):
		var p: Vector3 = support.pose*points[at]; var q: Vector3 = support.pose*points[at+1]; var r: Vector3 = support.pose*points[at+2]
		if (r-p).cross(q-p).normalized().y < cos(deg_to_rad(tuning.support_degrees)): continue
		var nearest := preload("res://scripts/loc/climb_mesh.gd").closest(center,p,q,r)
		var gap := center.distance_to(nearest)-radius
		if gap >= -float(tuning.motion_margin)*2.0 and gap <= float(tuning.contact_gap)*3.0 and (center-nearest).normalized().y >= cos(deg_to_rad(tuning.support_degrees)): return true
	return false

static func restore(a: Node, ground: RefCounted, value: Dictionary) -> Dictionary:
	var provider: RefCounted = bridge(a,ground)
	if provider == null or provider.owner().definition != value.definition or provider.revision != int(value.sequence): return fail("Required rebuilt source motion provider differs.")
	var saved: Dictionary = value.attachment
	ground.mechanisms.previous.clear(); ground.mechanisms.attachment.clear(); ground._platform.clear()
	if not saved.is_empty():
		if not provider.states.has(saved.key): return fail("Saved source support disappeared.")
		var s: Dictionary = provider.states[saved.key]
		ground.mechanisms.attachment = {"support":saved.support,"revision":int(value.sequence),"local_point":C.unpack(saved.local_point),"velocity":C.unpack(saved.velocity),"linear":C.unpack(saved.linear),"angular":C.unpack(saved.angular),"center":s.body.global_position}
	return {"ok":true}

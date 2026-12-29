extends RefCounted
## MOVE-owned current mode/contact/timer and one unfinished check. No history.
const Surface = preload("res://scripts/move/climb_surface.gd")
const Mapping = preload("res://scripts/rule/random_mapping.gd")
var owner: WeakRef
var work: Surface.Work
var policy := {}
var state := {"schema":"move-climb-state-v1","mode":"","contact":{},"entry":0.0,"phase":0.0,"rappel_gate":false,"gate":false,"velocity":0.0,"check_sequence":0,"rappel_sequence":0}
var pending := {} # Assigned check inputs/result until CHAR and MOVE consume it.
var rappel := {} # Current checked positioning route only; never saved.
var save_hold := 0
var crouch_edge := {}
var completion_pending := false # One actual rappel success awaiting CHAR.
var crouch_consumed := false # Current held release edge, never an input history.
var release_posture := "standing"
func _init(coordinator: RefCounted) -> void: owner = weakref(coordinator)
func active() -> bool: return state.mode in ["secure","slipping","rappel","top-out"]
func translate_frame(delta: Vector3) -> void:
	if not state.contact.is_empty(): state.contact.point += delta
	if rappel.has("target"): rappel.target.point += delta
	if rappel.has("points"):
		for i in rappel.points.size(): rappel.points[i] += delta

func retire() -> void:
	work = null
	var g: RefCounted = owner.get_ref()
	if save_hold != 0: g.core.gates.release(save_hold,"move-rappel"); save_hold = 0
	state = {"schema":"move-climb-state-v1","mode":"","contact":{},"entry":0.0,"phase":0.0,"rappel_gate":false,"gate":false,"velocity":0.0,"check_sequence":0,"rappel_sequence":0}
	pending.clear(); rappel.clear(); crouch_edge.clear(); completion_pending = false; crouch_consumed = false; release_posture = "standing"
func solver(posture: Dictionary, ticket: Dictionary = {}) -> RefCounted:
	var g: RefCounted = owner.get_ref()
	var p: Dictionary = g.placement._receipts[g.placement._state.handoff_id].policy.duplicate()
	p.height = posture.height; p.margin = g.profile.surface.motion_margin
	var result := Surface.new(g.placement); result.prepare(p,policy,ticket,g.profile.surface)
	result.work = work
	return result
func release(impulse := Vector3.ZERO, gate := false) -> void:
	var g: RefCounted = owner.get_ref()
	var a: Node3D = g.placement
	if state.mode == "rappel": state.rappel_gate = true
	state.gate = gate; state.entry = 0.0; state.phase = 0.0
	state.mode = ""; state.contact = {}; state.velocity = 0.0
	rappel.clear()
	var base: float = a._actor.position.y-a._shape.shape.height*0.5
	a.air.protection("@move/climb",false,base)
	if not a.air.airborne: a.air.begin(base,impulse,{"kind":"wall-exit"})
	else: a.air.velocity += impulse
	if impulse.length_squared() > 0.0: a.air.takeoff = {"kind":"wall-exit"}
	a._actor.velocity = a.air.velocity
	a._publish_air()
	var held := save_hold; save_hold = 0
	if held != 0: g.core.gates.release(held,"move-rappel")
func grip(contact: Dictionary) -> void:
	var g: RefCounted = owner.get_ref()
	state.mode = "secure"; state.contact = contact.duplicate(true); state.velocity = 0.0; state.entry = 0.0
	var a: Node3D = g.placement
	var base: float = a._actor.position.y-a._shape.shape.height*0.5
	if not a.air.airborne: a.air.begin(base,Vector3.ZERO,{"kind":"climb"})
	a.air.protection("@move/climb",true,base)
	a.air.takeoff = {"kind":"climb"}
	a.air.velocity = Vector3.ZERO; a._actor.velocity = Vector3.ZERO
	a._publish_air(); a._state.physical.mode = "climbing"

## External geometry may push the same capsule after the climb motor commits.
## Revalidate through this owner without another timer, roll, cost or motor.
func revalidate_external_motion(posture: Dictionary, displacement: Vector3) -> void:
	if not active() or displacement.length_squared() < 1e-12: return
	if state.mode in ["rappel","top-out"]:
		release(Vector3.ZERO,true); return # The old checked positioning route moved.
	var surface := solver(posture)
	var contact: Dictionary = surface.probe(posture.position,-state.contact.normal,state.contact)
	if contact.is_empty() or contact.record != state.contact.record or contact.definition != state.contact.definition: release(Vector3.ZERO,true)
	else: state.contact = contact
func plan(delta: float, posture: Dictionary, selected: Dictionary, forward: Vector3, allowed: bool, context: Dictionary) -> Dictionary:
	var g: RefCounted = owner.get_ref()
	var intent: Vector2 = selected.direction.limit_length()
	if not allowed: intent = Vector2.ZERO
	if -selected.direction.y <= policy.release_intent: state.gate = false
	if selected.direction.y <= policy.release_intent: state.rappel_gate = false
	var result := {"ok":true,"handled":active(),"intent":intent,"check":"","contact":{},"posture":posture,"delta":delta,"phase":state.phase if active() else 0.0,"entry":state.entry,"jump":false}
	if posture.actual != "standing":
		result.handled = false
		result.entry = 0.0
		return result
	var surface := solver(posture)
	var center: Vector3 = posture.position
	if active():
		if not crouch_edge.is_empty() and g.input.context_current(crouch_edge):
			crouch_edge.clear(); release(Vector3.ZERO,true); result.handled = false; result.phase = 0.0; result.entry = 0.0; return result
		if state.mode in ["rappel","top-out"]: return result
		var contact: Dictionary = surface.probe(center,-state.contact.normal,state.contact)
		if contact.is_empty(): release(); result.handled = false; result.phase = 0.0; result.entry = 0.0; return result
		result.contact = contact
		if state.mode == "slipping" or intent.length_squared() > 1e-12:
			result.phase += delta
			var cadence: float = policy.recovery_seconds if state.mode == "slipping" else policy.continue_seconds
			if result.phase+0.0000001 >= cadence:
				if state.mode == "secure":
					var rate := speed(selected,context)
					if not rate.ok: return rate
					var preview: Dictionary = surface.follow(center,contact,intent,rate.value*delta*intent.length(),true)
					if preview.distance < 0.000001:
						result.phase = minf(result.phase,cadence)
						return result # Blocked proposals cannot create checks/practice.
				result.check = "recovery" if state.mode == "slipping" else "continue"
				result.phase -= cadence
		return result
	crouch_edge.clear()
	if not allowed or intent.y > -policy.intent or state.gate:
		result.entry = 0.0; return result
	var toward := forward.normalized()
	var contact: Dictionary = surface.probe(center,toward)
	if contact.is_empty() or not entry_intent(intent,toward,contact.normal,policy.entry_degrees):
		result.entry = 0.0; return result
	result.entry += delta
	var airborne: bool = g.placement.air.airborne
	var cadence: float = policy.grab_seconds if airborne else policy.entry_seconds
	if result.entry+0.0000001 >= cadence:
		result.check = "grab" if airborne else "start"; result.contact = contact
		result.entry -= cadence
	return result
static func entry_intent(intent: Vector2, forward: Vector3, normal: Vector3, degrees: float) -> bool:
	var wall := Vector3(-normal.x,0,-normal.z).normalized()
	var approach := (forward*(-intent.y)+forward.cross(Vector3.UP)*intent.x).normalized()
	var threshold := cos(deg_to_rad(degrees))
	return not wall.is_zero_approx() and forward.dot(wall)+0.000001 >= threshold and approach.dot(wall)+0.000001 >= threshold
func resolve_check(plan: Dictionary, context: Dictionary) -> Dictionary:
	var g: RefCounted = owner.get_ref()
	if plan.check.is_empty(): return {"ok":true}
	if pending.is_empty():
		if not g.traits_owner.has_method("climbing_traits"): return {"ok":false,"reason":"Qualified climbing racial/effect context unavailable."}
		var traits: Variant = g.traits_owner.climbing_traits(context.duplicate(true))
		var cap: Dictionary = g.core.actors.climbing_capabilities(g.scope,g.actor)
		if not cap.ok or not traits is Dictionary or traits.get("ok") != true or traits.get("revision") != cap.revision or typeof(traits.get("khajiit")) != TYPE_BOOL or typeof(traits.get("enhanced")) != TYPE_BOOL or typeof(traits.get("water_exit")) != TYPE_BOOL or traits.water_exit: return {"ok":false,"reason":"Coherent current dry climbing facts required; water exits await their real owner."}
		var values := {"profile":policy.duplicate(true),"base":int(policy[plan.check+"_chance"]),"climbing":cap.climbing,"luck":cap.luck,"khajiit":traits.khajiit,"enhanced":traits.enhanced}
		var formula: Dictionary = g.core.formulas.invoke("move.climbing-chance",values,g.core,g,g.scope,g._formula_operation)
		if not formula.ok: return formula
		if cap.revision != context.revision or g.core.actors.climbing_capabilities(g.scope,g.actor) != cap or not g.core.gates.simulation(): return {"ok":false,"reason":"Climbing inputs changed before resolution."}
		var source: Dictionary = g.core.randomness.source(g.scope,g,"climbing")
		if not source.ok: return source
		var roll := Mapping.percentile(formula.value,source.source)
		if not roll.ok: return roll
		state.check_sequence += 1
		pending = {"kind":plan.check,"values":values,"result":roll,"sequence":state.check_sequence}
	return {"ok":true,"success":pending.result.success,"sequence":pending.sequence}
func apply_check(plan: Dictionary) -> void:
	if pending.is_empty(): return
	var success: bool = pending.result.success
	var g: RefCounted = owner.get_ref()
	var surface := solver(plan.posture)
	var supported: Dictionary = surface.probe(plan.posture.position,-plan.contact.normal,plan.contact)
	success = success and surface.clear(plan.posture.position) and not supported.is_empty() and supported.record == plan.contact.record and supported.definition == plan.contact.definition
	if plan.check in ["start","grab"]:
		if success and g.placement.commit_climb_grip(g,plan.posture): grip(supported)
	elif success:
		if state.mode == "slipping": grip(supported)
	elif state.mode == "secure":
		state.mode = "slipping"; state.velocity = 0.0
		var a: Node3D = owner.get_ref().placement
		a.air.protection("@move/climb",false,a._actor.position.y-a._shape.shape.height*0.5)
	pending.clear()
func speed(selected: Dictionary, context: Dictionary) -> Dictionary:
	var g: RefCounted = owner.get_ref()
	if not g.traits_owner.has_method("climbing_traits"): return {"ok":false,"reason":"Climbing effects unavailable."}
	var facts: Variant = g.traits_owner.climbing_traits(context.duplicate(true))
	if not facts is Dictionary or facts.get("ok") != true or facts.get("revision") != context.get("revision") or typeof(facts.get("enhanced")) != TYPE_BOOL: return {"ok":false,"reason":"Qualified coherent climbing effects required."}
	return {"ok":true,"value":minf(policy.maximum_speed,selected.reference_metres_per_second/policy.speed_divisor*(policy.enhanced_speed if facts.enhanced else 1.0))}

func try_rappel(posture: Dictionary, forward: Vector3, backward: float) -> bool:
	var g: RefCounted = owner.get_ref()
	var a: Node3D = g.placement
	if active() or state.gate or state.rappel_gate or backward < policy.intent or posture.actual != "standing" or a.air.takeoff.get("kind") != "walk-off": return false
	var surface := solver(posture)
	var start: Vector3 = a._actor.position
	var floor_hit: Dictionary = surface.ray(start,start+Vector3.DOWN*(posture.height*0.5+policy.rappel_min_drop))
	if not floor_hit.is_empty(): return false
	# Below-behind is the normal ledge. Above-behind is admitted only with the
	# same complete out/up/in capsule route, without ceiling/underside chains.
	for dy: float in [-float(policy.rappel_drop),float(policy.rappel_drop)]:
		var cast: Vector3 = start+Vector3.UP*dy-forward*(surface.dimensions.radius+policy.rappel_reach)
		var hit: Dictionary = surface.ray(cast,cast+forward*(policy.rappel_reach*2+surface.dimensions.radius*2))
		if hit.is_empty() or absf(hit.normal.y) > policy.wall_y or hit.normal.dot(-forward) < 0.7: continue
		var target: Vector3 = hit.position+hit.normal*(surface.dimensions.radius+policy.gap)
		var contact: Dictionary = surface.probe(target,forward)
		if contact.is_empty(): continue
		var outboard := Vector3(target.x,start.y,target.z)
		if start.distance_to(outboard) > policy.rappel_reach or not surface.route(start,outboard) or not surface.route(outboard,target): continue
		rappel = {"points":[outboard,target],"index":0,"elapsed":0.0,"distance":0.0,"target":contact,"duration":maxf(policy.rappel_seconds,(start.distance_to(outboard)+outboard.distance_to(target))/policy.rappel_speed)}
		state.mode = "rappel"; state.contact = contact; state.entry = 0.0
		save_hold = g.core.gates.acquire("move-rappel",g.scope,["save"])
		return true
	return false
func advance_rappel(surface: RefCounted, delta: float) -> Dictionary:
	var g: RefCounted = owner.get_ref()
	var start: Vector3 = g.placement._actor.position
	var position := start
	var distance := 0.0
	var budget: float = float(rappel.get("speed",policy.rappel_speed))*delta
	rappel.elapsed += delta
	var edge: bool = state.mode == "top-out"
	var wall_edge: bool = edge and rappel.has("target")
	var available: bool = surface.clear(rappel.points[-1]) if edge and not wall_edge else not surface.probe(rappel.points[-1],-rappel.target.normal,rappel.target).is_empty()
	if rappel.elapsed > rappel.duration+0.5 or not available:
		var reason := "target-lost" if not available else "duration"
		return {"position":position,"contact":{},"distance":0.0,"blocked":true,"abort":true,"transition":reason}
	while budget > 0.00001 and rappel.index < rappel.points.size():
		var target: Vector3 = rappel.points[rappel.index]
		var next := position.move_toward(target,budget)
		if not surface.route(position,next):
			return {"position":position,"contact":{},"distance":distance,"blocked":true,"abort":true,"transition":"capsule-route-blocked","target":next}
		var used := position.distance_to(next)
		position = next; budget -= used; distance += used
		if position.distance_to(target) < 0.00001: rappel.index += 1
	g.placement.air.velocity = (position-start)/delta
	return {"position":position,"contact":state.contact,"distance":distance,"blocked":false,"complete":rappel.index >= rappel.points.size() and rappel.elapsed+0.000001 >= rappel.duration}

## Called only after placement commits the checked prefix/endpoint. Handoff and
## save-availability observers therefore see the actual committed physical pose.
func complete_route(surface: RefCounted) -> void:
	var g: RefCounted = owner.get_ref()
	var position: Vector3 = g.placement._actor.position
	var edge: bool = state.mode == "top-out"
	if edge and not rappel.has("target"):
		var supported: Dictionary = g.placement._ground_support(surface.space,position,surface.dimensions,g.profile.surface,g.profile.surface.contact_gap*3)
		if not supported.ok: release(Vector3.ZERO,true); return
		state.mode = ""; state.contact = {}; state.phase = 0.0; state.entry = 0.0
		g.placement.air.airborne = false; g.placement.air.velocity = Vector3.ZERO; g.placement.air.takeoff.clear()
		g.placement.air.protection("@move/climb",false,position.y-surface.dimensions.height*0.5)
	else:
		var contact: Dictionary = surface.probe(position,-rappel.target.normal,rappel.target)
		if contact.is_empty(): release(Vector3.ZERO,true); return
		grip(contact)
		if not edge: state.phase = 0.0; completion_pending = true; state.rappel_sequence += 1
	rappel.clear()
	var held := save_hold; save_hold = 0
	if held != 0: g.core.gates.release(held,"move-rappel")

func top_out(surface: RefCounted, position: Vector3, speed: float) -> Dictionary:
	var g: RefCounted = owner.get_ref()
	var n: Vector3 = state.contact.normal
	n.y = 0.0; n = n.normalized()
	var inset: Vector3 = position-n*(surface.dimensions.radius*2+policy.gap*2)
	# The grip may have moved to a capsule-end sample while rounding the lip.
	# Keep ledge discovery at that sample's height; a body-centred ray can rise
	# above the nearby ceiling and mistake its upper face for the held ledge.
	var sample_inset: Vector3 = inset+Vector3.UP*float(state.contact.offset)
	var hit: Dictionary = surface.ray(sample_inset+Vector3.UP*surface.dimensions.height,sample_inset-Vector3.UP*surface.dimensions.height*0.45)
	if hit.is_empty() or hit.normal.y <= 0.01: return {"ok":false,"reason":"No upward ledge witness.","hit":hit.get("position",Vector3.ZERO),"normal":hit.get("normal",Vector3.ZERO)}
	# The lower spherical cap needs more height on an incline than on a flat
	# tread. Ground's real footprint/connector rules still decide admission.
	var radius: float = surface.dimensions.radius
	var top_y: float = hit.position.y+surface.dimensions.height*0.5-radius+(radius+surface.dimensions.margin)/hit.normal.y+g.profile.surface.contact_gap
	if top_y-position.y < 0 or top_y-position.y > surface.dimensions.height: return {"ok":false,"reason":"Ledge outside vertical reach.","top":top_y,"position":position}
	var raised := Vector3(position.x,top_y,position.z)
	var across := Vector3(inset.x,top_y,inset.z)
	if not surface.route(position,raised): return {"ok":false,"reason":"Standing upward route blocked.","raised":raised}
	var support: Dictionary = g.placement._ground_support(surface.space,across,surface.dimensions,g.profile.surface,g.profile.surface.contact_gap*3)
	var target_contact := {}
	if not support.ok or (hit.normal.y < cos(deg_to_rad(g.profile.surface.walk_degrees)) and not support.get("connector",false)) or not surface.route(raised,across):
		# A narrow plinth may not carry a standing footprint. It can still lead
		# to its connected recessed wall, provided the lip and wall are actual
		# solid witnesses and the entire up/in standing-capsule route fits.
		var wall_hit: Dictionary = surface.ray(raised,raised-n*(policy.rappel_reach+surface.dimensions.radius))
		if wall_hit.is_empty() or wall_hit.normal.dot(n) < 0.8: return {"ok":false,"reason":"No reachable recessed wall.","raised":raised,"across":across}
		var lip: Dictionary = g.placement.assembly.climb_surface(g.placement._state.ticket,hit)
		if not lip.ok: return {"ok":false,"reason":"Ledge identity unavailable."}
		# Follow a real upward-facing strip from the held lip to the upper wall.
		# This also covers bevelled collars assembled from separate records. The
		# bounded vertical witness tolerance is hand reach; open horizontal gaps
		# still fail a sample and never become a corner/ledge bridge.
		var edge_start: Vector3 = state.contact.point-n*policy.join_tolerance
		var edge_end: Vector3 = wall_hit.position+n*policy.join_tolerance
		var horizontal := Vector3(edge_end.x-edge_start.x,0,edge_end.z-edge_start.z)
		if horizontal.length() > policy.rappel_reach: return {"ok":false,"reason":"Recessed ledge exceeds reach."}
		var previous_y: float = state.contact.point.y
		var maximum_y := previous_y
		var last_floor := {}
		var count := maxi(1,ceili(horizontal.length()/float(policy.stride)))
		for sample in count+1:
			var point: Vector3 = edge_start+horizontal*(float(sample)/count)
			var floor_hit: Dictionary = surface.ray(Vector3(point.x,position.y+surface.dimensions.height,point.z),Vector3(point.x,position.y-surface.dimensions.height*0.5,point.z))
			if floor_hit.is_empty() or floor_hit.normal.y <= 0.01 or absf(floor_hit.position.y-previous_y) > policy.reach: return {"ok":false,"reason":"Recessed ledge has a gap or abrupt unsupported boundary.","sample":point,"floor":floor_hit.get("position")}
			var identity: Dictionary = g.placement.assembly.climb_surface(g.placement._state.ticket,floor_hit)
			if not identity.ok or (sample == 0 and identity.record != state.contact.record): return {"ok":false,"reason":"Held lip does not meet the measured ledge."}
			previous_y = floor_hit.position.y; maximum_y = maxf(maximum_y,previous_y); last_floor = floor_hit
		raised.y = maximum_y+surface.dimensions.height*0.5+g.profile.surface.contact_gap
		if raised.y-position.y > surface.dimensions.height: return {"ok":false,"reason":"Recessed ledge exceeds standing reach."}
		wall_hit = surface.ray(raised,raised-n*(policy.rappel_reach+surface.dimensions.radius))
		if wall_hit.is_empty() or wall_hit.normal.dot(n) < 0.8: return {"ok":false,"reason":"Upper wall unavailable above the measured collar."}
		var next_position: Vector3 = wall_hit.position+wall_hit.normal*(surface.dimensions.radius+policy.gap)
		target_contact = surface.probe(next_position,-wall_hit.normal)
		var junction: Vector3 = last_floor.position
		var wall_join: Dictionary = surface.ray(junction+Vector3.UP*policy.reach+n*policy.reach,junction+Vector3.UP*policy.reach-n*policy.reach)
		var upper: Dictionary = g.placement.assembly.climb_surface(g.placement._state.ticket,wall_join) if not wall_join.is_empty() else {"ok":false}
		if target_contact.is_empty() or not upper.ok or upper.record != target_contact.record or not surface.route(position,raised) or not surface.route(raised,next_position): return {"ok":false,"reason":"Upper wall junction or complete capsule route blocked.","target":next_position,"raised":raised}
		across = next_position
	# A cleared lip is a short positioning handoff, with its own published speed.
	speed = policy.top_out_speed
	rappel = {"points":[raised,across],"index":0,"elapsed":0.0,"distance":0.0,"duration":(position.distance_to(raised)+raised.distance_to(across))/speed,"speed":speed}
	if not target_contact.is_empty(): rappel.target = target_contact
	state.mode = "top-out"
	save_hold = g.core.gates.acquire("move-rappel",g.scope,["save"])
	return {"ok":true,"position":position,"distance":0.0,"grounded":false}

static func valid(s: Variant, p: Dictionary) -> bool:
	if not s is Dictionary or s.size() != 10 or s.get("schema") != "move-climb-state-v1" or s.get("mode") not in ["","secure","slipping"] or typeof(s.get("gate")) != TYPE_BOOL or typeof(s.get("rappel_gate")) != TYPE_BOOL or not s.get("contact") is Dictionary: return false
	for key in ["entry","phase","velocity","check_sequence","rappel_sequence"]:
		if not (s.get(key) is int or s.get(key) is float) or not is_finite(float(s[key])) or s[key] < 0 or s[key] > (1000000000 if key.ends_with("sequence") else 128): return false
	if s.entry > maxf(p.entry_seconds,p.grab_seconds) or s.phase > maxf(p.continue_seconds,p.recovery_seconds): return false
	if (s.mode == "slipping" and s.phase > p.recovery_seconds) or (s.mode == "secure" and s.velocity != 0) or (s.mode.is_empty() and (s.phase != 0 or s.velocity != 0)): return false
	for key in ["check_sequence","rappel_sequence"]:
		if s[key] != floor(s[key]): return false
	if s.mode.is_empty(): return s.contact.is_empty()
	if s.entry != 0.0: return false # Entry preparation has finished at actual grip.
	var c: Dictionary = s.contact
	# The authored wall limit does not classify terrain. The exact restore
	# probe checks its live face against the current walking policy.
	if not c.get("normal") is Vector3 or not c.get("record") is Dictionary: return false
	if c.record.get("kind") == "terrain-face":
		if c.normal.y <= 0 or c.normal.y >= 1: return false
	elif absf(c.normal.y) > p.wall_y: return false
	return c.size() == 5 and (c.get("offset") is float or c.get("offset") is int) and is_finite(float(c.offset)) and absf(c.offset) <= 1.5 and not c.record.is_empty() and c.get("definition") is String and c.definition.length() == 64 and c.get("point") is Vector3 and c.point.is_finite() and c.point.length() < 10000 and c.normal.is_finite() and absf(c.normal.length()-1.0) < 0.00001

static func portable(s: Dictionary) -> Dictionary:
	var context = preload("res://scripts/save/native_context.gd")
	var result := s.duplicate(true)
	if not s.contact.is_empty():
		result.contact.point = context.vector(s.contact.point); result.contact.normal = context.vector(s.contact.normal)
	return result
static func runtime(s: Variant) -> Dictionary:
	var context = preload("res://scripts/save/native_context.gd")
	if not s is Dictionary or not s.get("contact") is Dictionary: return {}
	var result: Dictionary = s.duplicate(true)
	if not s.contact.is_empty():
		if not context.finite_vector(s.contact.get("point"),10000.0) or not context.finite_vector(s.contact.get("normal"),1.0): return {}
		result.contact.point = context.unpack(s.contact.point); result.contact.normal = context.unpack(s.contact.normal)
	return result


extends RefCounted
## One outdoor visit. WORLD commits membership, NPC chooses intent and owns
## current identities, MOVE places feet and AV leases a view/activation trigger.
const Policy = preload("res://scripts/data/civilian_policy.gd")
const Motion = preload("res://scripts/move/civilian_motion.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
const Visuals = preload("res://scripts/av/civilian_visuals.gd")
const PERIOD := 0.1
var _core: WeakRef
var _shell: WeakRef
var _scope := ""
var _lease := 0
var _serial := 0
var _transition := 0
var _side := ""
var town := ""
var vacancies := {}
var site := {}
var policy := {}
var actors := {}
var motion: RefCounted
var visuals := Visuals.new()
var _provider: WeakRef
var _walk: RefCounted
var _identities: RefCounted
var _timer := 0.0
var _pending := {}
var _epoch := OS.get_entropy(16).hex_encode()
var _eye := Vector3.ZERO
var _forward := Vector3.FORWARD
var _calm := false
var _suppressed := false
var _day := false
var persistence: RefCounted

func _init(c: RefCounted) -> void:
	_core = weakref(c)
	motion = Motion.new(c.world)
	persistence = preload("res://scripts/npc/civilian_native.gd").new(self)

func bind(shell: RefCounted) -> void:
	_shell = weakref(shell)
	visuals.bind(shell)

func service_binding() -> Dictionary:
	return {"role":"outdoor-civilians","owner":"NPC","lifetime":"session","required":true,"ready":true,
		"provider":self,"random_purposes":["civilian-generation","civilian-navigation"]}

func _close() -> void:
	visuals.clear()
	motion.clear()
	for id in actors: _core.get_ref().conversation.forget(id)
	actors.clear()
	site = {}
	policy = {}
	_timer = 0
	_pending = {}

func retire(_session: String) -> void:
	_close()
	vacancies.clear()
	_side = ""
	town = ""
	_scope = ""
	_transition = 0
	_serial = 0
	_provider = null
	_walk = null
	_identities = null
	persistence.retire()

## Delivered synchronously by WORLD, only for its current committed operation.
func changed(frame: RefCounted, event: Dictionary) -> void:
	var c: RefCounted = _core.get_ref()
	if frame!=c.world.spatial or not frame.delivering_context(event) or event.transition<=_transition: return
	_transition = event.transition
	var before: Dictionary = event.previous
	var after: Dictionary = event.current
	if before.area==after.area and before.town==after.town: return
	if before.town!=after.town: c.conversation.work.depart(c.conversation,after.town)
	_close()
	_scope = event.session
	town = after.town
	_side = after.area
	if _side!="exterior" or town.is_empty(): return
	var release := ""
	if before.area=="building" and before.town==town and event.cause=="door":
		release = "building_return"
	elif before.town!=town:
		release = "town_return"
	# Release is independent of eligibility and cannot be postponed until a
	# later save or another departure. Travel's settled sky comes later.
	if not release.is_empty() and vacancies.has(town):
		var read := _settings()
		if read.ok and read.policy.get("places",{}).get(town,{}).get(release,read.policy.get(release,Policy.DEFAULTS[release])):
			vacancies.erase(town)

func rebase(shift: Dictionary) -> void:
	if shift.get("session")!=_scope or _core.get_ref().world.spatial.translation!=shift.origin: return
	for actor: String in actors:
		motion.abandon(actor)
		visuals.place(actor,motion.poses[actor].foot+shift.origin)

func _settings() -> Dictionary:
	var w: RefCounted = _core.get_ref().world
	return w._assembly().registry.point_query("world.arrivals",{"op":"civilians","host":w._state.layout})

func _open() -> bool:
	if not site.is_empty(): return not policy.is_empty()
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	var registry: RefCounted = w._assembly().registry
	var area := Buildings.site(registry,w._state.layout,town)
	if area.is_empty(): return false
	var raw := _settings()
	var names: Dictionary = registry.point_query("char.biography",{"op":"banks","ids":Policy.PEOPLE})
	# Weather groups are replaceable independently of the town's people.
	var terrain: Dictionary = registry.point_query("geography.inputs",{"op":"travel","pixel":[int(area.pixel[0]),int(area.pixel[1])]})
	if not raw.ok or not names.ok or not terrain.ok: return false
	site = area
	policy = Policy.profile(raw.policy,site,terrain.category,names.banks)
	if policy.is_empty(): c.diagnostic.emit("Outdoor civilian profile unavailable for "+town+" in "+site.region)
	return not policy.is_empty()

func _sources() -> bool:
	if _walk!=null and _identities!=null: return true
	var random: RefCounted = _core.get_ref().randomness
	var movement: Dictionary = random.source(_scope,self,"civilian-navigation")
	var identity: Dictionary = random.source(_scope,self,"civilian-generation")
	if not movement.ok or not identity.ok: return false
	_walk = movement.source
	_identities = identity.source
	return true

func limit() -> int:
	return maxi(0,int(policy.get("limit",0))-int(vacancies.get(town,0)))

func _scheduled() -> bool:
	return policy.day if _day else policy.night

func _player() -> void:
	var c: RefCounted = _core.get_ref()
	var shell: RefCounted = _shell.get_ref()
	var camera: Camera3D = shell.view_camera
	_eye = camera.global_position
	_forward = -camera.global_basis.z
	_forward.y = 0
	_day = c.climate.view.daylight
	var state := {"beast":false,"suppressed":false,"threat":false}
	if _provider!=null and _provider.get_ref()!=null:
		var supplied: Variant = _provider.get_ref().civilian_context(_scope)
		if not Policy.Streets.exact(supplied,state.keys()) or not supplied.values().all(func(x): return x is bool):
			_suppressed = true
			_calm = false
			return
		state = supplied
	_suppressed = state.suppressed
	var velocity: Vector3 = shell.ground.last.get("performed_velocity",Vector3.ZERO)
	_calm = not state.threat and not state.beast and not c.player_combat.drawn_intent() and velocity.length_squared()<0.000001
	if _calm: _calm = not c.timed_effects.utility.concealment(c.player_actor).invisibility

func _approach(foot: Vector3) -> bool:
	if not _calm or motion.player.distance_squared_to(foot+Vector3.UP*Motion.HEIGHT)>policy.approach*policy.approach: return false
	var c: RefCounted = _core.get_ref()
	var check: Dictionary = c.sensing.civilian_threat(_scope,c.player_actor,policy.threat)
	return check.ok and not check.blocked and motion.sight(_eye,foot)==1

func _hidden(foot: Vector3) -> bool:
	var delta: Vector3 = foot+Vector3.UP*Motion.HEIGHT-motion.player
	if delta.length_squared()>policy.visibility*policy.visibility: return true
	if delta.dot(_forward)<-0.45: return true
	if motion.sight(_eye,foot)!=0: return false
	var margin := Vector3(delta.z,0,-delta.x).normalized()*0.38
	for edge: Vector3 in [foot-margin,foot+margin]:
		if motion.sight(_eye,edge,1.90)!=0 or motion.sight(_eye,edge,0.15)!=0: return false
	return true

func _publish(actor: String, person: Dictionary, foot: Vector3, facing: Vector3) -> void:
	_lease += 1
	var token := {"session":_scope,"actor":actor,"lease":_lease,"epoch":_epoch}
	motion.put(actor,foot,facing)
	visuals.admit(token,person,foot+_core.get_ref().world.spatial.translation)
	actors[actor] = {"person":person,"token":token,"hold":false,"idle":false,"failures":0,"wait":0.0}

func _remove(actor: String) -> void:
	_core.get_ref().conversation.forget(actor)
	actors.erase(actor)
	visuals.release(actor)
	motion.remove(actor)

func cancel_admission() -> void:
	_pending = {}
	visuals.cancel()

func _complete(landing: bool, checked_now := false) -> bool:
	if _pending.is_empty(): return false
	if _suppressed or not _scheduled() or actors.size()>=limit():
		cancel_admission()
		return false
	var previous: String = visuals.failure
	# Share the first decode tick with sampling and the portrait read.
	if not visuals.prepare(_pending.person,32 if landing else (2 if checked_now else 4)):
		if previous!=visuals.failure: _core.get_ref().diagnostic.emit("Unavailable outdoor civilian art, "+visuals.failure)
		if not visuals.preparing(): _pending = {}
		return false
	var ready := _pending
	_pending = {}
	var foot: Vector3 = ready.foot
	# Synchronous cache hits share the caller's checks. Crossing even one
	# tick invalidates all placement and visibility evidence.
	if not checked_now:
		foot = motion.support(foot)
		if not foot.is_finite() or motion.player.distance_to(foot)>policy.distance or not motion.clear_segment("",foot,foot) or not _hidden(foot): return false
	_serial += 1
	_publish("civilian-"+str(_serial),ready.person,foot,ready.facing)
	return true

func _admit(landing: bool) -> bool:
	if _suppressed or not _scheduled() or actors.size()>=limit() or _serial>=9007199254740991: return false
	# A bounded sample, independent of layout size. Always re-test occupancy,
	# sight and support. Only this unfinished presentation keeps its assignment.
	for i in (40 if landing else 8):
		var course: Dictionary = _walk.bounded(3600)
		var distance: Dictionary = _walk.bounded(350)
		if not course.ok or not distance.ok: return false
		var direction := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(course.value*0.1))
		var at: Vector3 = motion.player+direction*(2.8+distance.value/350.0*minf(52.0 if landing else 35.0,policy.distance-3.0))
		var weight: int = motion.surface(at)
		if weight==0 or (weight==1 and i<3): continue
		var foot: Vector3 = motion.support(at)
		if not foot.is_finite() or motion.player.distance_to(foot)>policy.distance or not motion.clear_segment("",foot,foot) or not _hidden(foot): continue
		var facing: Dictionary = _walk.bounded(4)
		if not facing.ok: return false
		var person := Policy.generate(policy,_identities)
		if person.is_empty(): return false
		_pending = {"person":person,"foot":foot,"facing":Motion.DIRECTIONS[facing.value]}
		return _complete(landing,true)
	return false

func _plan(actor: String, p: Dictionary) -> bool:
	var roll: Dictionary = _walk.bounded(10000)
	var start: Dictionary = _walk.bounded(4)
	var bias: Dictionary = _walk.bounded(100)
	if not roll.ok or not start.ok or not bias.ok: return false
	var turn: bool = roll.value<policy.turn*100.0
	var prefer: bool = not turn and roll.value<policy.forward*100.0
	var options := []
	for i in 4:
		var dir: Vector3 = Motion.DIRECTIONS[(i+int(start.value))%4]
		var surface: int = motion.surface(p.foot+dir*Motion.STEP)
		if surface==0: continue
		var score := 4 if surface==2 and bias.value<policy.street else 0
		if dir==p.facing: score += -8 if turn else (2 if prefer else 0)
		elif dir==-p.facing: score -= 1
		options.append([score,dir])
	while not options.is_empty():
		var best := 0
		for i in range(1,options.size()):
			if options[i][0]>options[best][0]: best = i
		if motion.reserve(actor,options.pop_at(best)[1]): return true
	return false

func _move(id: String, row: Dictionary, p: Dictionary, dt: float) -> void:
	var c: RefCounted = _core.get_ref()
	var frozen: bool = c.timed_effects.statuses(id).paralyzed
	if _provider!=null and _provider.get_ref()!=null:
		frozen = frozen or _provider.get_ref().civilian_immobilized(row.token.duplicate())!=false
	row.idle = row.hold or frozen or _approach(p.foot)
	if row.idle or row.wait>0:
		motion.abandon(id)
		if not row.idle: row.wait = maxf(0,row.wait-dt)
		return
	if (p.goal==p.foot and not _plan(id,p)) or not motion.advance(id,policy.pace*dt):
		motion.abandon(id)
		row.wait = policy.retry
		row.failures = mini(row.failures+1,policy.failures)
		return
	row.failures = 0
	visuals.place(id,p.foot+c.world.spatial.translation)

func _update(dt: float, landing := false) -> void:
	# Optional DEV observer. Production holds no timing samples.
	var started := Time.get_ticks_usec() if motion.probe.has("owner_us") and motion.probe.owner_us.size()<150 else 0
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if not _open() or not _sources() or not motion.refresh(site,c.placement.frame_position()): return
	_player()
	_timer -= dt
	# Absorb round-off at 60 Hz. Preserve fractional cadence under rate
	# changes without doing catch-up work after a hold or a journey.
	var due := _timer<=0.000001 or landing
	if due: _timer = PERIOD if landing else maxf(0.0,_timer+PERIOD)
	for actor: String in actors.keys():
		var row: Dictionary = actors[actor]
		var pose: Dictionary = motion.poses[actor]
		if motion.block(pose.foot).is_empty():
			motion.abandon(actor)
			if not row.hold: _remove(actor)
			continue
		if due and not row.hold:
			var far: bool = motion.player.distance_squared_to(pose.foot)>policy.distance*policy.distance
			if (far or not _scheduled() or row.failures>=policy.failures or actors.size()>limit()) and _hidden(pose.foot):
				_remove(actor)
				continue
		if dt>0: _move(actor,row,pose,dt)
	if not _pending.is_empty(): _complete(landing)
	elif due:
		for i in 2:
			if not _admit(landing): break
	visuals.render(motion.poses,dt)
	if started>0: motion.probe.owner_us.append([Time.get_ticks_usec()-started,actors.size(),landing,visuals.preparing()])

func step(delta: float) -> void:
	var c: RefCounted = _core.get_ref()
	if town.is_empty() or _side!="exterior" or c.travel.active() or c.world.crossing.busy() or c.busy(): return
	var dt: float = delta*c.gates.effective_rate()
	if dt<=0 or c.gates.session!=_scope or not c.climate.view.has("daylight"): return
	_update(dt)

func arrival(scope: String) -> void:
	if scope==_scope and not town.is_empty() and _side=="exterior": _update(0.0,true)

## Only CORE's bound participant can supply unavailable gameplay owners. A
## contact category, collider, name or copied interaction cannot authenticate it.
func bind_participant(owner: Object, scope: String, participant: RefCounted) -> bool:
	var c: RefCounted = _core.get_ref()
	if participant==null or owner==null or owner!=c.provider or scope!=c.gates.session or scope.is_empty() or _provider!=null: return false
	for method in ["civilian_context","civilian_immobilized","civilian_outcome_current","civilian_dialogue"]:
		if not participant.has_method(method): return false
	_provider = weakref(participant)
	return true

func current(token: Dictionary) -> bool:
	return token.get("session")==_scope and token.get("actor") is String and actors.has(token.actor) and actors[token.actor].token==token

func spell_bodies(ctx: Dictionary, start: Vector3, end: Vector3, radius: float) -> bool:
	if actors.is_empty(): return true
	var world: RefCounted = _core.get_ref().world
	if _scope!=ctx.scope or _side!="exterior" or world._ticket!=ctx.ticket or motion.poses.size()!=actors.size(): return false
	var nearby: Dictionary = motion.contact_poses(start,end,radius)
	for actor: String in nearby:
		if ctx.poses.has(actor) or not actors.has(actor) or not current(actors[actor].token): return false
		nearby[actor]["person"] = actors[actor].token.duplicate()
		ctx.poses[actor] = nearby[actor]
	return true

func subject(token: Dictionary) -> Dictionary:
	if not current(token): return {}
	var defs: RefCounted = _core.get_ref().actors.definitions
	var affiliation := preload("res://scripts/fact/catalog.gd").read(defs,defs.content_ticket(),"affiliation",{"mode":"people","region":site.region})
	if not affiliation.ok: return {}
	return actors[token.actor].person.duplicate(true).merged(token).merged({"town":town,"region":site.region,"affiliation":affiliation})

func can_speak(token: Dictionary) -> bool:
	if not current(token) or _side!="exterior" or motion.poses.get(token.actor,{}).is_empty(): return false
	if _provider==null: return true
	var participant: Object = _provider.get_ref()
	if participant==null: return false
	var state: Variant = participant.civilian_context(_scope)
	return state is Dictionary and state.get("beast")==false and state.get("suppressed")==false and state.get("threat")==false and current(token)

func interact(owner: RefCounted, token: Dictionary, mode: String) -> bool:
	if owner!=_core.get_ref().interactions or mode not in ["info","grab","talk"] or not current(token) or mode=="info" or actors[token.actor].hold: return false
	var c: RefCounted = _core.get_ref()
	var participant: RefCounted = c.conversation if _provider==null else _provider.get_ref()
	if participant==null or not can_speak(token): return false
	actors[token.actor].holder = weakref(participant)
	actors[token.actor].hold = true
	motion.abandon(token.actor)
	var answer: Variant = participant.civilian_dialogue(token.duplicate(),subject(token),mode)
	if answer==true and current(token): return true
	if current(token): release_dialogue(participant,token)
	return false

func release_dialogue(owner: RefCounted, token: Dictionary) -> bool:
	if owner==null or not current(token) or not actors[token.actor].hold or actors[token.actor].holder.get_ref()!=owner: return false
	actors[token.actor].erase("holder")
	actors[token.actor].hold = false
	return true

func committed(owner: RefCounted, token: Dictionary, outcome: String) -> Dictionary:
	if _provider==null or owner==null or owner!=_provider.get_ref() or not current(token) or outcome not in ["attempted","death","conversion"]: return {}
	if owner.civilian_outcome_current(token.duplicate(),outcome)!=true or not current(token): return {}
	var actor: String = token.actor
	if outcome=="attempted":
		if actors[actor].person.attempted: return {}
		actors[actor].person.attempted = true
	else:
		if outcome=="conversion" and actors[actor].person.role!="watch": return {}
		if outcome=="death": vacancies[town] = vacancies.get(town,0)+1
		_remove(actor)
	return {"actor":actor,"outcome":outcome,"session":_scope}

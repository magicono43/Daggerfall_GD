extends RefCounted
## LOC runtime for the current generated visit. This is a linear RDB graph,
## not a script interpreter. All effects require the current owner and ticket.
const Data = preload("res://scripts/data/dungeon_program.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Motion = preload("res://scripts/data/mechanism_actions.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const ACCEPT := {"direct":[2,6,8,9],"attack":[5,8],"on":[1],"into":[3,8,9],"door":[10]}
const CELL := 4.0
const INTERVAL := 0.12
var _owner: WeakRef
var _cells := {}
var _flats := {}
var _moving := {}
var _delay := {}
var _facts := {}
var _dispatch := {}
var _prompt := {}
var _answer := ""
var _contact_ready := false
var _freeze := 0.0
var observer := Callable()

func _init(owner: Node) -> void: _owner = weakref(owner)
func loc() -> Node: return _owner.get_ref()
func current(op: Dictionary) -> bool: return not _dispatch.is_empty() and is_same(_dispatch,op)
func landing_hold() -> bool: return _freeze > 0.0
func active() -> bool: return not _moving.is_empty() or not _delay.is_empty() or _freeze > 0.0 or not _answer.is_empty()
func settled() -> bool: return _dispatch.is_empty() and _prompt.is_empty() and _answer.is_empty() and _moving.is_empty()

func prepare(bindings: Dictionary) -> Dictionary:
	var m := loc()
	for key: String in m.program:
		var op: Dictionary = m.program[key]
		var b: Dictionary = bindings.get(key,{})
		if b.is_empty() or Hash.digest(b.record) != op.source or b.get("action_target","") != op.link:
			return m.fail("Dungeon action occurrence changed: "+key)
		var box: AABB
		if op.flat:
			var sprite: Sprite3D = b.get("action_sprite")
			var size := Vector2(1,1)
			if is_instance_valid(sprite): size = Vector2(sprite.texture.get_size())*sprite.pixel_size
			var width := clampf(size.x,0.2,3.0)
			var shape := BoxShape3D.new()
			shape.size = Vector3(width,clampf(size.y,0.2,4.0),width)
			var area := Area3D.new()
			area.collision_layer = m.TARGET_LAYER if op.trigger in ACCEPT.direct else 0
			if op.trigger in ACCEPT.attack: area.collision_layer |= m.STRIKE_LAYER
			area.collision_mask = 0
			area.monitoring = false
			area.monitorable = false
			var collision := CollisionShape3D.new()
			collision.shape = shape
			area.add_child(collision)
			m.get_parent().add_child(area)
			area.position = op.origin+Vector3.UP*shape.size.y*0.5
			box = AABB(area.position-shape.size*0.5,shape.size)
			m.flat_targets[area.get_instance_id()] = key
			_flats[key] = {"area":area,"box":box,"start":area.position,"sprite":sprite,
				"sprite_start":sprite.position if is_instance_valid(sprite) else Vector3.ZERO}
			if op.kind in range(2,8):
				var local := flat_travel(op)
				var block_basis: Basis = b.transform.basis*Frame.pose(b.record.transform).basis.inverse()
				_flats[key].travel = block_basis*local
				_flats[key].sprite_travel = local
				_flats[key].billboard = b.get("action_billboard",{})
				box = translated_extent(box,_flats[key].travel)
			m._targets[key] = {"id":"mechanism-"+Hash.digest([m.ticket.request.layout,key]),"key":key,
				"ordinary":false,"area":area,"node":area,"body":area,"definition":op.source,
				"trigger":op.trigger,"failed_skill":null,"lock":0,"open":false,"motion":{},"motion_definition":{},"revision":0,
				"blocked":false,"pending":false,"identity":b.identity,"centre":Vector3.ZERO,"sound":0}
		else:
			if not m._states.has(key): return m.fail("Missing physical action: "+key)
			m._states[key].trigger = op.trigger
			if op.trigger in [1,3,8,9]:
				box = model_extent(b.bounds,b.transform,m._states[key])
		if op.kind == 14:
			m.route_bindings[m._targets[key].id] = Hash.digest(op)
			m.route_frames[m._targets[key].id] = b.transform.basis.orthonormalized()
		if op.trigger in [1,3,8,9]:
			if not _index_contact(key,box): return m.fail("Unbounded action extent.")
	return {"ok":true}

## Index the whole sweep once, including the return stroke and restored
## endpoint. MOVE still checks the current pose before executing a trigger.
static func flat_travel(op: Dictionary) -> Vector3:
	var direction: Array = Motion.DISPLACEMENT[Motion.translation_axis(op)-1]
	return Frame.vector(direction)*float(op.axis)*8.0*Frame.CLASSIC_METRES

static func translated_extent(box: AABB, offset: Vector3) -> AABB:
	return box.merge(AABB(box.position+offset,box.size))

static func model_extent(box: AABB, initial: Transform3D, state: Dictionary) -> AABB:
	var motion: Dictionary = state.motion_definition
	if motion.is_empty() and not state.ordinary and not state.special: return box
	if motion.get("family") == "translation":
		# MOVE applies the displacement in the placed block's local frame.
		var block_basis: Basis = initial.basis*state.base.basis.inverse()
		return translated_extent(box,block_basis*Frame.vector(motion.axis)*float(motion.amount))
	# Every corner rotates on a circle around the hinge or axle. Enclose
	# the complete circles so a mid-swing contact is also discoverable.
	var axis := (initial.basis*(Vector3.UP if motion.is_empty() else Frame.vector(motion.axis))).normalized()
	var squared := (Vector3.ONE-axis*axis).max(Vector3.ZERO)
	var scale := Vector3(sqrt(squared.x),sqrt(squared.y),sqrt(squared.z))
	var extent := box
	for i in 8:
		var corner := box.get_endpoint(i)
		var centre := initial.origin+axis*axis.dot(corner-initial.origin)
		var radius := scale*centre.distance_to(corner)
		extent = extent.expand(centre-radius).expand(centre+radius)
	return extent

func _index_contact(key: String, box: AABB) -> bool:
	var reach := box.grow(2.0)
	var lo := Vector3i((reach.position/CELL).floor())
	var hi := Vector3i((reach.end/CELL).floor())
	if (hi.x-lo.x+1)*(hi.y-lo.y+1)*(hi.z-lo.z+1) > 4096: return false
	for x in range(lo.x,hi.x+1):
		for y in range(lo.y,hi.y+1):
			for z in range(lo.z,hi.z+1):
				var bin := Vector3i(x,y,z)
				if not _cells.has(bin): _cells[bin] = []
				_cells[bin].append(key)
	return true

func advance(seconds: float) -> void:
	var m := loc()
	if _freeze > 0:
		_freeze = maxf(0,_freeze-seconds)
		m.revision += 1
	for key: String in _delay.keys():
		_delay[key] -= seconds
		if _delay[key] <= 0: _delay.erase(key)
		m.revision += 1
	for key: String in _moving.keys():
		var state: Dictionary = _moving[key]
		state.elapsed = minf(2.5,state.elapsed+seconds)
		_flat_pose(key,lerpf(state.start,state.end,state.elapsed/2.5))
		if state.elapsed == 2.5:
			_moving.erase(key)
			_set_fact(key,1 if state.end > 0 else 0)
	if not _answer.is_empty():
		var next := _answer
		_answer = ""
		if m.program.has(next): _run(next)

func _flat_pose(key: String, progress: float) -> void:
	var s: Dictionary = _flats[key]
	s.area.position = s.start+s.travel*progress
	if is_instance_valid(s.sprite): s.sprite.position = s.sprite_start+s.sprite_travel*progress
	if not s.billboard.is_empty() and is_instance_valid(s.billboard.view):
		s.billboard.view.move_anchor(s.billboard.id,s.billboard.anchor+s.sprite_travel*progress)
	loc()._changed(loc()._targets[key])

func movement(ground: RefCounted) -> void:
	if _cells.is_empty() or _freeze > 0 or not _prompt.is_empty(): return
	var m := loc()
	if not is_instance_valid(m) or not m.live(): return
	var c: RefCounted = m.assembly.core
	var at: Vector3 = c.placement.frame_position()
	if not at.is_finite(): return
	var nearby: Array = _cells.get(Vector3i((at/CELL).floor()),[])
	if nearby.is_empty(): return
	var contacts: Dictionary = c.placement.dungeon_contacts(ground,m,nearby,_flats)
	if observer.is_valid(): observer.call({"candidates":nearby.size(),"contacts":contacts.keys()})
	for key: String in contacts:
		var kind: String = contacts[key]
		if _delay.has(key) or m.program[key].trigger not in ACCEPT[kind]: continue
		if not ground.retry_activity().ok or not m.live() or not c.gates.simulation(): return
		_contact_ready = true
		var result := trigger(key,kind)
		_contact_ready = false
		if result.ok: _delay[key] = maxf(INTERVAL,_delay.get(key,0.0))
		if _freeze > 0 or not c.gates.simulation(): break

func trigger(key: String, cause: String, request := {}, mode := "") -> Dictionary:
	var m := loc()
	if not m.live() or not _dispatch.is_empty() or not _prompt.is_empty() or not m.program.has(key):
		return m.fail("Stale dungeon trigger.")
	var op: Dictionary = m.program[key]
	if op.trigger not in ACCEPT.get(cause,[]) or (cause in ["on","into"] and not _contact_ready):
		return m.fail("Wrong dungeon trigger.")
	var core: RefCounted = m.assembly.core
	if cause in ["direct","door"]:
		if request.get("key") != key or not core.interactions.mechanism_request_current(request,mode) or not m.target_current(request):
			return m.fail("An admitted interaction is required.")
	elif cause == "attack":
		if request.get("target") != m._targets[key].id or not core.physical.environment_request_current(m,request):
			return m.fail("An admitted weapon strike is required.")
	if _freeze > 0: return {"ok":true,"kind":"busy"}
	return _run(key)

func _run(key: String) -> Dictionary:
	var m := loc()
	var at := key
	var path := []
	var dispatch := []
	var group := []
	while m.program.has(at):
		var op: Dictionary = m.program[at]
		var state: Dictionary = m._targets.get(at,{})
		if state.is_empty() or not is_instance_valid(state.node) or not is_instance_valid(state.body) or at in path or path.size() >= 64:
			return m.fail("Required dungeon action no longer bound.")
		if not state.motion.is_empty() or _moving.has(at): return {"ok":true,"kind":"busy"}
		if op.has("wait") and _delay.has(at): return {"ok":true,"kind":"busy"}
		# Check all predicates up to the next question before any successor
		# commits. On a correct answer the next path reads the new flag state.
		if op.patch.has("when"):
			var gate: Dictionary = op.patch.when
			var flag: Dictionary = m.assembly.core.dungeon_flags.read(m.scope(),int(gate.flag))
			if not flag.ok: return flag
			if flag.value != gate.get("set"): return {"ok":true,"kind":"inactive","reason":""}
		path.append(at)
		# Retain coherent source-mesh groups even when reached through
		# a flat, riddle, damage or teleport action.
		if group.is_empty():
			dispatch.append(at)
			if (op.kind >= 1 and op.kind <= 8 and not op.flat) or (op.kind == 30 and m.plan.paths.get(at,[]).size() > 1):
				group = m.plan.paths[at].duplicate()
		if not group.is_empty() and group.pop_front() != at:
			return m.fail("Dungeon motion group changed.")
		if op.kind == 12: break
		at = op.link
	if not group.is_empty(): return m.fail("Incomplete dungeon motion group.")
	dispatch.reverse()
	var result := {"ok":true,"kind":"handled"}
	for member: String in dispatch:
		_dispatch = m.program[member]
		result = _execute(_dispatch)
		_dispatch = {}
		if not result.ok or not m.live() or m.assembly.core.snapshot().status != "alive": break
	return result

func _set_fact(key: String, value: int) -> void:
	if value == 0: _facts.erase(key)
	else: _facts[key] = value
	loc().revision += 1

func _execute(op: Dictionary) -> Dictionary:
	var m := loc()
	var c: RefCounted = m.assembly.core
	var key: String = op.key
	var count: int = _facts.get(key,0)
	var handled := {"ok":true,"kind":"handled","reason":""}
	if op.has("reference"):
		# The successor already ran. Do not invent dialogue, move geometry
		# along a guessed axis or turn an unrelated object into a lock.
		if op.get("wait",0.0) > 0.0:
			_delay[key] = op.wait
			m._changed(m._targets[key])
			if op.index > 0: m.cue.emit(key,"open",m._targets[key].node.global_position)
		return handled
	match int(op.kind):
		1,2,3,4,5,6,7,8:
			if op.flat:
				_moving[key] = {"start":float(count),"end":float(1-count),"elapsed":0.0}
				return handled
			return m._activate_chain(key)
		9,21,22,23,24,25,28:
			var player: Dictionary = c.actors.enemy_generation_context(m.scope(),c.player_actor)
			if not player.ok: return player
			var level := maxi(1,int(player.level))
			if op.kind == 9:
				# DFU subtracts 45.454546 per received activation from 1000.
				if count > 0: _set_fact(key,count-1); return handled
				var cast: Dictionary = c.casting.dungeon_spell(m,op,level)
				if cast.ok: _set_fact(key,21)
				return handled if cast.ok else cast
			var amount := int(op.patch.get("damage",op.axis))
			if op.kind == 21:
				_set_fact(key,(count+1)%20)
				if count != 19: return handled
				amount = maxi(1,int(op.patch.get("damage",op.amount)))
				var end := maxi(1,op.index)
				if end != amount:
					var rng: Dictionary = c.randomness.source(m.scope(),m,"combat")
					if not rng.ok: return rng
					var roll := preload("res://scripts/rule/random_mapping.gd").bounded(rng.source,absi(end-amount))
					if not roll.ok: return roll
					amount = mini(end,amount)+roll.value
			if op.kind == 28: amount = maxi(1,amount)
			else: amount *= level
			var applied: Dictionary = c.casting.dungeon_drain(m,op,amount) if op.kind == 28 else c.physical.dungeon_trap(m,op,amount)
			return handled if applied.ok else applied
		11,12,29: return _message(op)
		14:
			var arrival: Dictionary = c.world.crossing.dungeon_teleport(m,op)
			if not arrival.ok: return arrival
			var knowledge: Dictionary = c.automap.dungeon_route(m,op,arrival)
			if not knowledge.ok: c.diagnostic.emit(knowledge.reason)
			_freeze = 0.5
			m.revision += 1
			return {"ok":true,"kind":"teleported","reason":""}
		16,17,18,20: return m._door_command(key)
		26: pass # DFU's Poison delegate is an explicit no-op.
		30:
			if op.has("flag"):
				var written: Dictionary = c.dungeon_flags.set_from_action(m,op)
				if not written.ok: return written
			if m.plan.paths.get(key,[]).size() > 1: return m._activate_chain(key)
			m._changed(m._targets[key])
			if not op.flat and op.index > 0: m.cue.emit(key,"open",m._targets[key].node.global_position)
		31: return c.dungeon_flags.set_from_action(m,op)
		99:
			if count == 0 and op.index not in [0,6,11,12,15,17,19]:
				var text := _read(op,7700+(5 if op.index in [1,2,3,4] else int(op.index)))
				if not text.is_empty():
					m.status.emit(key,text)
					_set_fact(key,1)
					return {"ok":true,"kind":"warned","reason":""}
	return handled

func _read(op: Dictionary, index: int) -> String:
	if op.patch.has("text"): return op.patch.text
	var pv: RefCounted = loc().assembly.core.world.crossing.shell().host.controller.providers
	var key := "dungeon.action."+str(index)
	var read := preload("res://scripts/data/structured_text.gd").lookup(pv.definitions,pv.classic,"hud",key,pv.presentation.locale,{"hud/"+key:index})
	if not read.ok: return ""
	var result := ""
	for token: Dictionary in read.get("variants",[read])[0].tokens:
		match token.kind:
			"text": result += token.text
			"line_break","page_break","justify_left","justify_center": result += "\n"
	return result.strip_edges()

func _message(op: Dictionary) -> Dictionary:
	var m := loc()
	var question: bool = op.kind == 12
	var text := _read(op,(5400 if question else 8600)+int(op.index))
	if text.is_empty(): return m.fail("Missing required dungeon text.")
	var data := {"kind":"text" if question else "information","text":text,"dungeon":true,"hide_hud":true,
		"responses":["submit","cancel"] if question else ["ok"],"labels":{"ok":"OK"}}
	var id: String = m.assembly.core.world.crossing.shell().show_prompt(data,_respond)
	if id.is_empty(): return m.fail("Dungeon question unavailable.")
	_prompt = {"id":id,"op":op}
	return {"ok":true,"kind":"prompt","reason":""}

func _respond(reply: Dictionary) -> Dictionary:
	var m := loc()
	if not is_instance_valid(m) or not m.live() or _prompt.is_empty() or _prompt.id != reply.prompt:
		return {"ok":false,"reason":"Expired dungeon question."}
	var op: Dictionary = _prompt.op
	if reply.response == "submit" and op.kind == 12:
		for answer: String in op.answers:
			if answer.strip_edges().nocasecmp_to(reply.text.strip_edges()) == 0:
				if op.has("flag"):
					_dispatch = op
					var written: Dictionary = m.assembly.core.dungeon_flags.set_from_action(m,op)
					_dispatch = {}
					if not written.ok: return written
				_answer = op.link
				break
	_prompt = {}
	return {"ok":true}

func snapshot() -> Dictionary:
	return {"facts":_facts.duplicate(),"delay":_delay.duplicate(),"freeze":_freeze}

static func valid(program: Dictionary, value: Variant) -> bool:
	if not value is Dictionary or value.size() != 3 or not value.get("facts") is Dictionary or not value.get("delay") is Dictionary: return false
	if not preload("res://scripts/data/enemy_archetypes.gd").number(value.get("freeze"),0,0.5): return false
	if value.freeze > 0 and not program.values().any(func(op: Dictionary): return op.kind == 14): return false
	for key: String in value.facts:
		var op: Dictionary = program.get(key,{})
		if op.is_empty(): return false
		var limit := 21 if op.kind == 9 else 19 if op.kind == 21 else 1 if op.kind == 99 or (op.flat and op.kind in range(2,8)) else 0
		if not N.integer(value.facts[key],1,limit): return false
	for key: String in value.delay:
		var op: Dictionary = program.get(key,{})
		var limit := INTERVAL if op.get("trigger") in [1,3,8,9] else 0.0
		limit = maxf(limit,op.get("wait",0.0))
		if limit <= 0.0 or not preload("res://scripts/data/enemy_archetypes.gd").number(value.delay[key],0,limit) or value.delay[key] <= 0.0: return false
	return true

func restore(value: Dictionary) -> void:
	_facts = value.facts.duplicate()
	_delay = value.delay.duplicate()
	_freeze = value.freeze
	for key: String in _facts:
		var op: Dictionary = loc().program[key]
		if op.flat and op.kind in range(2,8): _flat_pose(key,1.0)

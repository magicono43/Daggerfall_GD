extends RefCounted
## MOVE owns unsupported NPC segments. Only actors between support and landing
## have histories. The one in-flight delivery survives synchronous NPC defeat.
const History = preload("res://scripts/move/air_history.gd")
const Traversal = preload("res://scripts/magic/traversal.gd")
const CALLER := "npc-landings"
const SAVE_SCHEMA := "npc-falls-v1"
signal landed(outcome: Dictionary)
var _core: WeakRef
var checks := {} # MAGIC changes wake even a sleeping flyer for one control check.
var active := {}
var pending := {}
var _policy := {}
var _formula := {}
var _intake := {}

func _init(core: RefCounted) -> void:
	_core = weakref(core)

func service_binding() -> Dictionary:
	return {"role":"npc-falls","owner":"MOVE","lifetime":"session","required":true,"ready":true,"provider":self,"formula_hooks":["move.landing-damage"],"vital_intake":CALLER}

func clear() -> void:
	checks.clear()
	active.clear()
	_policy = {}
	pending = {}
	_formula = {}
	_intake = {}

func formula_operation_current(operation: Dictionary) -> bool:
	return not _formula.is_empty() and operation == _formula and _core.get_ref().movement._busy

func vital_operation_current(request: Dictionary) -> bool:
	return not _intake.is_empty() and request == _intake and _core.get_ref().movement._busy

func control(actor: String, flying: bool, paralyzed: bool) -> Dictionary:
	var effects: RefCounted = _core.get_ref().timed_effects
	var caps := Traversal.capabilities(effects,actor)
	# CHAR exhaustion also suppresses voluntary motion. Only an actual loss
	# of flight control removes innate support. Free Action wins over paralysis.
	caps.controlled = flying and (caps.levitation or not (paralyzed and effects.statuses(actor).paralyzed))
	if caps.controlled: active.erase(actor)
	return caps

func _begin(actor: String, base: float) -> Dictionary:
	if _policy.is_empty():
		var read: Dictionary = _core.get_ref().actors.definitions.query("move.air","policy","player")
		if not read.ok: return read
		_policy = read.record.value
	var history := History.new()
	history.origin_y = -_core.get_ref().world.spatial.translation.y
	history.begin(base,Vector3.ZERO,{})
	active[actor] = history
	return {"ok":true}

## Integrate in metres. Split at terminal speed just like player flight.
func descent(actor: String, base: float, seconds: float, caps: Dictionary) -> Dictionary:
	if not active.has(actor):
		var started := _begin(actor,base)
		if not started.ok: return started
	var history: RefCounted = active[actor]
	history.protection("levitation",caps.levitation,base)
	history.protection("slow-fall",caps.slow_fall,base)
	if caps.levitation:
		history.velocity = Vector3.ZERO
		return {"ok":true,"drop":0.0,"speed":0.0}
	var gravity: float = _policy.gravity*_policy.metres_per_reference_unit
	var limit: float = _policy.maximum_downward_speed*_policy.metres_per_reference_unit
	if caps.slow_fall: limit = minf(limit,caps.slow_fall_speed)
	var initial := minf(-history.velocity.y,limit)
	var ramp := minf(seconds,(limit-initial)/gravity)
	var speed := minf(limit,initial+gravity*seconds)
	return {"ok":true,"drop":(initial+speed)*0.5*ramp+limit*(seconds-ramp),"speed":speed}

func performed(request: Dictionary, result: Dictionary, speed: float) -> Dictionary:
	var actor: String = request.actor
	var half_height: float = result.shape.height*0.5
	if result.airborne and not active.has(actor):
		var started := _begin(actor,request.from.y-half_height)
		if not started.ok: return started
	if not active.has(actor): return {"ok":true}
	var history: RefCounted = active[actor]
	history.velocity.y = -speed
	var base: float = result.position.y-half_height
	history.observe(base)
	if result.airborne: return {"ok":true}
	# The support solver touches the floor, then backs the capsule away
	# by its contact gap. Measure the lowest performed foot position before
	# that separation, as for the player's landing, without moving the body.
	var impact_base := base
	for point: Vector3 in result.path:
		impact_base = minf(impact_base,point.y-half_height)
	var outcome: Dictionary = history.land(impact_base,_policy.metres_per_reference_unit)
	active.erase(actor)
	pending = {"session":request.session,"actor":actor,"id":"npc-fall-"+str(request.sequence),
		"position":result.position,"impact_base":impact_base,"distance":outcome.distance,"protected":outcome.protected,
		"hard":not outcome.protected and outcome.distance > _policy.hard_distance}
	return {"ok":true}

## Pose and body sequence already live in MOVE. MAGIC owns active protections,
## and NPC owns residual horizontal force. Protected history tracks the feet,
## so protection expiring before the next step still starts there.
func native_rows() -> Dictionary:
	var rows := {}
	for actor: String in active:
		var history: RefCounted = active[actor]
		rows[actor] = {"peak":history.peak-history.origin_y,"down_speed":-history.velocity.y}
	return rows

func native_capture() -> Dictionary:
	return {"schema":SAVE_SCHEMA,"policy":_policy.duplicate(true),"actors":native_rows()}

## Only a validated, physically placed NPC can resume descent. No time
## passes during reconstruction and no contact or health event is replayed.
func restore_placed(owner: Object, packet: Dictionary, actor: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.placement.persistence or packet.phase != "placement" or not core.reconstruction.participant_current(owner,packet) or active.has(actor):
		return {"ok":false,"kind":"unauthorized_npc_fall_restore"}
	var row: Dictionary = packet.payload.npc_falls.actors[actor]
	var started := _begin(actor,float(row.peak))
	if started.ok:
		active[actor].origin_y = -core.placement.assembly.layout_offset(core.world._ticket).y
		active[actor].peak = float(row.peak)+active[actor].origin_y
	if not started.ok: return started
	active[actor].velocity.y = -float(row.down_speed)
	return {"ok":true}

## Contact classification precedes this handoff. Keep the assigned amount and
## exact CHAR request through acknowledgement, then forget both before AV.
func settle() -> Dictionary:
	if pending.is_empty(): return {"ok":true}
	var core: RefCounted = _core.get_ref()
	var work := pending
	if not work.has("damage"):
		if work.protected: work.damage = 0
		else:
			_formula = {"session":work.session,"actor":work.actor,"landing":work.id}
			var result: Dictionary = core.formulas.invoke("move.landing-damage",{"profile":_policy.duplicate(true),"distance":work.distance},core,self,work.session,_formula)
			_formula = {}
			if not result.ok: return result
			work.damage = int(result.value)
	if not work.has("request"):
		var cap: Dictionary = core.actors.vital_projection(work.session,work.actor)
		if not cap.ok: return cap
		work.request = {"schema":"vital-intake-v1","session":work.session,"actor":work.actor,"caller":CALLER,
			"operation":work.id,"content":cap.content,"revision":cap.revision,"action":"damage","pool":"health",
			"unit":"points","amount":work.damage,"attribution":{"source":"npc-motion","cause":"fall","component":work.id}}
	if not work.has("death"):
		_intake = work.request
		var health: Dictionary = core.actors.vital_intake(self,work.request)
		_intake = {}
		var dead: bool = health.get("schema") == "lethal-outcome-v1" and health.get("phase") == "dead"
		if not health.ok and not dead: return health
		work.death = dead
		work.loss = health.get("applied",0)
	if not work.death and not work.has("acknowledged"):
		var ack: Dictionary = core.actors.acknowledge_vital(self,work.request)
		if not ack.ok: return ack
		work.acknowledged = true
	var released: Dictionary = core.actors.release_vital(self,work.request)
	if not released.ok: return released
	pending = {}
	work.erase("request")
	work.erase("acknowledged")
	landed.emit(work)
	return {"ok":true}

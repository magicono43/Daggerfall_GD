extends RefCounted
## NPC-006/007. One synchronous, bounded placement job per committed rest batch.
## TIME holds the batch until delivery. Only unfinished setup survives a retry.
const Rule = preload("res://scripts/rule/dungeon_encounter.gd")
const CONTEXT := "dungeon-rest"
const SLOT := "rest-encounter"
var _core: WeakRef
var _pending := {}
var _dispatching := false
var summons := preload("res://scripts/npc/summoned_allies.gd").new(self)

func _init(core: RefCounted) -> void: _core = weakref(core)

func service_binding() -> Dictionary:
	return {"role":"dungeon-rest-encounters","owner":"NPC","provider":self,"lifetime":"session","required":true,"ready":true,"enemy_contexts":{CONTEXT:[SLOT]+summons.SLOTS},"random_purposes":["npc-population"]}

func retire() -> void:
	summons.retire()
	_pending.clear()
	_dispatching = false

static func source(actor: String, request: Dictionary, layout: String) -> Dictionary:
	if request.context != CONTEXT: return {"ok":false}
	if request.slot in preload("res://scripts/npc/summoned_allies.gd").SLOTS:
		if request.operation!=request.slot.trim_prefix("summon-")+"-"+actor or (request.slot=="summon-rose" and request.archetype!="dungeon-daedroth"): return {"ok":false}
	elif request.slot != SLOT or request.operation != "rest-"+actor: return {"ok":false}
	return {"ok":true,"record":{"value":{"layout":layout,"required":false,"archetypes":[request.archetype]}}}

func living(ticket: Dictionary) -> int:
	var enemies: RefCounted = _core.get_ref().enemies
	var count := 0
	for state: Dictionary in enemies._residents.values():
		if state.request.context == CONTEXT and state.request.slot==SLOT and state.request.layout_ticket == ticket and not enemies._defeated.has(state.actor):
			count += 1
	return count

func _has_capacity(ticket: Dictionary, policy: Dictionary) -> bool:
	# Zero disables the population cap, including the resident scan. The
	# per-request placement budget is always enforced by enemy construction.
	var limit := int(policy.living_limit)
	return limit == 0 or living(ticket) < limit

func permitted(owner: Object, request: Dictionary) -> bool:
	if request.slot in summons.SLOTS: return owner==self and summons.permitted(request)
	if owner != self or not _dispatching or _pending.is_empty() or request != _pending.request: return false
	var c: RefCounted = _core.get_ref()
	if not c.rest.encounter_current(self,_pending.batch) or c.world._ticket != request.layout_ticket: return false
	var site: Dictionary = c.world.nonmagical_context(request.session)
	if not site.ok or site.visit != _pending.visit: return false
	var policy: Dictionary = c.rest.policy.encounters
	if policy.require_alert and not c.sensing.alert(request.session,site.visit).get("active",false): return false
	var work: Dictionary = c.enemies._operations.get(request.operation,{})
	if work.get("physical",false):
		var player: Dictionary = c.placement.sensory_pose(request.session,request.layout_ticket)
		if not player.ok: return false
		var delta: Vector3 = work.placement.position-player.position
		var distance := Vector2(delta.x,delta.z).length()
		# Allow only the float precision of the two MOVE positions.
		var tolerance := maxf(1.0,player.position.length())*0.00000025
		if distance+tolerance < policy.min_metres or distance-tolerance > policy.max_metres: return false
	return _has_capacity(request.layout_ticket,policy)

func candidate(request: Dictionary, physical: Dictionary, body: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var lease: Dictionary = c.randomness.source(request.session,self,"npc-population")
	if not lease.ok: return lease
	return c.enemies.placement.rest_candidate(physical,body,summons.PLACEMENT if request.slot in summons.SLOTS else c.rest.policy.encounters,lease.source)

func _dispatch() -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var request: Dictionary = _pending.request
	var result := {}
	if not _pending.has("actor"):
		_dispatching = true
		if permitted(self,request):
			result = c.enemies.request(self,request)
		elif c.enemies._operations.has(request.operation):
			result = c.enemies.cancel(self,request.session,request.operation)
		else:
			result = {"ok":false,"kind":"cancelled"}
		_dispatching = false
		if result.get("activated",false): _pending.actor = result.actor
	if _pending.has("actor"):
		# The player can save before the first physics step. Bind the new
		# resident and its unassigned COMBAT phase now, without ticking AI.
		var prepared: Dictionary = c.sensing.relevance.prepare(c.enemies.sensory_roster(request.session))
		if not prepared.ok: return prepared
		var spells: Dictionary = c.enemy_spells.prepare_ambient(self,_pending.actor)
		if not spells.ok: return spells
		_pending.clear()
		return {"ok":true,"kind":"encounter"}
	if result.get("kind") in ["exhausted","rejected","cancelled","retired"]:
		var released: Dictionary = c.enemies.release_construction(self,request.session,request.operation)
		if not released.ok: return released
		_pending.clear()
		# A rejected placement consumes this opportunity too. A retry of TIME
		# must never replay its gate or award a second foe.
		return {"ok":true,"kind":"unplaced" if result.kind != "rejected" else "unverified"}
	return result

func settle(owner: Object, batch: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.rest or _dispatching or not owner.encounter_current(self,batch): return {"ok":false,"kind":"stale"}
	if not _pending.is_empty():
		if _pending.batch != batch: return {"ok":false,"kind":"busy"}
		return _dispatch()
	var p: Dictionary = owner.policy.encounters
	var skipped := {"ok":true,"kind":"quiet"}
	if not p.enabled or batch.mode not in p.modes: return skipped
	@warning_ignore("integer_division")
	var first: int = int(batch.start)/60000+1
	@warning_ignore("integer_division")
	var last: int = int(batch.end)/60000
	var period := int(p.period_minutes)
	var window := int(p.window_minutes)
	var offset := first%period
	if offset >= window: first += period-offset
	if first > last: return skipped
	var site: Dictionary = c.world.nonmagical_context(batch.session)
	if not site.ok: return site
	var population: Dictionary = c.world.population.state
	if population.is_empty(): return skipped
	if population.visit != site.visit: return {"ok":false,"kind":"stale_visit"}
	var table: Array = p.tables.get(str(int(population.context.dungeon_type)),[])
	if table.is_empty(): return skipped
	# The delivered owner is the dry dungeon only. Ship and swimming contexts
	# are outside this environment. Do not run this on ordinary time or skips.
	var ticket: Dictionary = c.world._ticket
	var environment: Dictionary = c.enemies.placement.assembly.actor_environment_facts(ticket)
	if not environment.ok: return environment
	if environment.water != "dry": return skipped
	if p.require_alert and last > c.sensing.alert_deadline(batch.session,site.visit): return skipped
	if not _has_capacity(ticket,p): return skipped
	var player: Dictionary = c.actors.enemy_generation_context(batch.session,c.player_actor)
	if not player.ok: return player
	var lease: Dictionary = c.randomness.source(batch.session,self,"npc-population")
	if not lease.ok: return lease
	for minute in range(first,last+1):
		if minute%period >= window: continue
		var gate := Rule.gate(lease.source,p)
		if not gate.ok: return gate
		if not gate.passed: continue
		var choice := Rule.select(lease.source,table,player.level)
		if not choice.ok: return choice
		if choice.archetype.is_empty(): continue
		# The existing NPC serial is allocated once by construction, also after
		# a native load. No extra identity counter or past opportunity log.
		var request := {"session":batch.session,"operation":"rest-enemy-"+str(c.enemies._serial+1),"context":CONTEXT,"slot":SLOT,"archetype":choice.archetype,"layout_ticket":ticket.duplicate(true)}
		_pending = {"batch":batch.duplicate(),"request":request,"visit":site.visit,"minute":minute,"gate":gate}
		return _dispatch()
	return skipped

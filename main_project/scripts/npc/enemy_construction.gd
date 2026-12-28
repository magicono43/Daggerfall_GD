extends RefCounted
## NPC retains construction/placement progress. CHAR owns vitals, ITEM owns gear,
## MOVE owns each physical body, CORE binds requesters and notification scope.
const Data = preload("res://scripts/data/enemy_archetypes.gd")
const Health = preload("res://scripts/rule/enemy_health.gd")
var _core: WeakRef
var placement: Node3D
var _operations := {} # Genuinely unfinished construction only.
var _residents := {} # Current source/actor/setup facts through the visit.
var _actors := {}
var _instances := {}
var _slots := {}
var _serial := 0
var _visual_revision := 0 # Current visual directory generation, never SAVE/history.
var _busy := false
var faults := {} # Isolated failure-only qualification seam.
var _read_ticket := {} # One detached immutable layout identity; no grants cached.
var _ticket_source := {} # Last immutable resident binding used by that projection.
var _runtime_reads := {} # Current immutable setup/read ports; never SAVE.
var _defeated := {}
var quest := preload("res://scripts/npc/quest_foes.gd").new(self)
var _ordered_actors := [] # Candidate IDs only. Admission is live on every read.
var roster_sorts := 0
var _banished := {} # Current durable absence, never a kill history.
var _banishment := {} # Accepted removal whose owner handoffs are unfinished.
var _banished_slots := {}
var persistence: RefCounted
const Ambient = preload("res://scripts/npc/rest_encounters.gd")
var ambient: RefCounted

static func claim_id(r: Dictionary) -> String:
	# Authored sources are exclusive. Repeated ambient occurrences share a
	# requester grant but each claims only its own persistent actor identity.
	return "ambient:"+r.operation if r.context == Ambient.CONTEXT else r.slot
signal actor_defeated(fact: Dictionary)

func confirm_defeat(authority: Object, scope: String, actor: String, event: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	if authority != core.actors or scope != core.snapshot().session or not _actors.has(actor) or not core.actors.death_fact_current(scope,actor,event): return false
	if _defeated.has(actor): return _defeated[actor].event == event and _defeated[actor].session == scope
	var fact := {"session":scope,"actor":actor,"event":event.duplicate(true)}
	_defeated[actor] = fact
	ambient.summons.living.erase(actor)
	_forget_runtime_actor(actor)
	_visual_revision += 1
	var state: Dictionary = _residents[_actors[actor]]
	var death_pose: Dictionary = placement.capture_death(core.corpses,scope,actor,state.request.layout_ticket)
	# Capture the final form before movement releases its actor clock.
	var form: Dictionary = state.archetype.get("corpse_form",{})
	var variant: String = form.get("variant","default")
	if form.has("winged_variant") and core.movement.winged(actor): variant = form.winged_variant
	core.corpses.capture(self,fact,{"policy":state.archetype.get("corpse",""),"gender":form.get("gender","unspecified"),"variant":variant,"inventory":state.get("inventory",{}),"layout":state.loadout.equipment_layout,"pose":death_pose,"body":state.body.duplicate(true),"layout_ticket":state.request.layout_ticket.duplicate(true),"content":state.content,"archetype":state.definition.duplicate(true)})
	# Death retires this actor's intent, threat and unreleased attack work now,
	# independently of corpse preparation or required owner acknowledgment.
	core.sensing.actor_unavailable(self,scope,actor,"defeated")
	core.movement.actor_unavailable(self,scope,actor)
	core.combat.actor_unavailable(self,scope,actor)
	core.physical.actor_unavailable(self,scope,actor)
	core.corpses.changed.emit(core.corpses.projection(scope,actor))
	actor_defeated.emit(fact.duplicate(true))
	return true
signal actor_available(fact: Dictionary)
signal encounter_activated(fact: Dictionary)

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	if core.has_signal("enemy_requesters_changed"): core.connect("enemy_requesters_changed",_retire_runtime_reads)
	ambient = Ambient.new(core)
	if core.has_signal("milestone"): core.connect("milestone",_ambient_restored)
	persistence = preload("res://scripts/npc/native_persistence.gd").new(self)

func service_binding() -> Dictionary:
	return {"role":"enemy-construction","owner":"NPC","lifetime":"session","required":true,"ready":true,"provider":self,"random_purposes":["npc-generation"]}

func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason,"available":false,"activated":false}

func _work_id(s: Dictionary, phase: String, entry := "") -> String:
	# Full source identity is retained in NPC/ITEM requests. The bounded child key
	# also supports the complete accepted 128-character operation/entry domains.
	return "npc-"+JSON.stringify([s.request.operation,phase,entry]).sha256_text()

func collection_now() -> int:
	var core: RefCounted = _core.get_ref()
	var clock: Dictionary = core.calendar.query()
	return int(clock.timestamp) if clock.get("ok",false) else -1
func loot_complete(r: Dictionary) -> Dictionary:
	return {"ok":construction_current(r.session,r.context)}
func money_revision() -> int: return 1
func money_intake(r: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if faults.get("money_unavailable",false): return failure("required_money_provider")
	return {"ok":true,"authorized":true} if construction_current(r.get("session",""),r.get("context","")) and core.items.loot.coin_request_current(self,r) else failure("unauthorized_money_source")

func collection_revision() -> int: return 1
func collection_state(_request: Dictionary) -> Dictionary: return failure("required_state_provider")
func collection_intake(_request: Dictionary) -> Dictionary: return failure("unsupported_intake")
func collection_admit(r: Dictionary) -> Dictionary:
	if _core.get_ref().corpses.collection_permitted(r): return {"ok":true}
	if _core.get_ref().items.condition.combat_admission_current(r): return {"ok":true}
	return {"ok":construction_current(r.session,r.collection.owner)}
func equipment_prepare(r: Dictionary) -> Dictionary:
	if _core.get_ref().corpses.transition_permitted(r):
		return {"ok":true,"contract":"equipment-transition-v1","timing":{"left":{"outgoing_ms":0,"incoming_ms":0},"right":{"outgoing_ms":0,"incoming_ms":0}},"provenance":"confirmed-dead ordinary source cleanup; no live equip cycle"}
	if not construction_current(r.session,r.actor) or _actors.has(r.actor) or not r.outgoing.is_empty() or not r.get("removal",[]).is_empty() or not r.get("powers",{}).is_empty(): return failure("required_participant")
	# Initial assignment to an unpublished actor has no elapsed live equip cycle.
	# Live re-equipping, attacks, curse removal and powers require their owners.
	return {"ok":true,"contract":"equipment-transition-v1","timing":{"left":{"outgoing_ms":0,"incoming_ms":0},"right":{"outgoing_ms":0,"incoming_ms":0}},"provenance":"unpublished-initial-assignment-v1"}
func equipment_complete(r: Dictionary) -> Dictionary:
	var combat_cleanup: bool = _core.get_ref().items.condition.combat_transition_current(r)
	if not item_actor_current(r.session,r.actor) or (_actors.has(r.actor) and not combat_cleanup and not _core.get_ref().corpses.transition_permitted(r)): return failure("stale_session")
	if faults.get("equipment_ack",false): return failure("provider_failure","Controlled lost initial-equipment acknowledgment.")
	return {"ok":true}

func operation_current(scope: String, operation: String, actor: String) -> bool:
	var state: Dictionary = _operations[operation] if _operations.has(operation) else (_residents[operation] if _residents.has(operation) else {})
	if state.is_empty() or state.actor != actor or state.request.session != scope or state.phase in ["cancelled","retired","rejected","exhausted"]: return false
	var core: RefCounted = _core.get_ref()
	return core != null and core.actors.definitions != null and (core.enemy_requester_current(state.owner.get_ref(),scope,state.request.context,state.request.slot) or persistence.native_actor_current(scope,operation,actor)) and core.actors.definitions.content_ticket() == state.content

func construction_current(scope: String, actor: String) -> bool:
	return _instances.has(actor) and _operations.has(_instances[actor]) and _operations[_instances[actor]].phase != "prepared-return" and operation_current(scope,_instances[actor],actor) and not _operations[_instances[actor]].has("closing")

func live_operation_current(scope: String, operation: String, actor: String) -> bool:
	return operation_current(scope,operation,actor) and not _operations.get(operation,{}).has("closing")

func item_actor_current(scope: String, actor: String) -> bool:
	return _instances.has(actor) and (operation_current(scope,_instances[actor],actor) or persistence.native_actor_current(scope,_instances[actor],actor))

func item_request_current(scope: String, request: Dictionary) -> bool:
	if _core.get_ref().corpses.item_permitted(scope,request): return true
	if not request.has("request") and _core.get_ref().corpses.read_context(scope,str(request.get("context",""))): return true
	var actor: String = str(request.get("context",""))
	if not item_actor_current(scope,actor): return false
	var state: Dictionary = _operations.get(_instances[actor],_residents.get(_instances[actor],{}))
	if state.phase == "prepared-return": return false
	if state.phase == "committed": return not request.has("request") # Read-only inventory/equipment projections.
	if not state.has("closing"): return true
	# Cancellation permits only acknowledgment of captured performed work, never
	# a new grant, collection mutation or equipment request under the old actor.
	for item in state.gear.values():
		if item.get("equipment_request",{}) == request: return true
	return false

func resident_context_current(scope: String, value: Dictionary) -> bool:
	var actor: String = value.get("id","")
	var c: RefCounted = _core.get_ref()
	if c.world != null and c.world._scope == scope and c.world._state.has("traversal") and c.world.visit.dormant_context(value): return true
	var s: Dictionary = _residents.get(_actors.get(actor,""),{})
	if s.is_empty() or s.request.session != scope or not s.has("inventory") or value.get("custody") != actor or value.get("pool") != [] or value.get("copy") != false: return false
	if value.get("loot",[]) != ([s.loadout.loot.profile] if s.loadout.has("loot") else []): return false
	return value.get("worn") == (s.loadout.equipment_layout != "none") and (not value.has("equipment") if s.loadout.equipment_layout == "none" else value.get("equipment",{}).get("actor") == actor and value.equipment.get("layout") == s.loadout.equipment_layout)

func restore(_owner: Object, _record: Dictionary) -> Dictionary:
	return failure("native_enemy_restore_unavailable","IMP-023 must qualify native identity, CHAR/ITEM state and placement restoration.")

func _definition(id: String, kind: String, layout := "") -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or core.actors.definitions == null: return failure("definitions_unavailable")
	var read: Dictionary = core.actors.definitions.query(Data.DOMAIN,"catalog",id)
	if not read.ok and kind == "slot" and is_instance_valid(placement):
		if layout.is_empty(): layout = core.world._state.get("layout","")
		if not layout.is_empty(): return placement.assembly.enemy_slot(layout,id)
	return read if not read.ok or read.record.value.kind == kind else failure("invalid_reference")

func request(owner: Object, raw: Dictionary) -> Dictionary:
	if _busy: return failure("busy")
	var core: RefCounted = _core.get_ref()
	if core == null or not Data.keys(raw,["session","operation","context","slot","archetype","layout_ticket"]) or not core._plain_data(raw,true): return failure("invalid_request")
	for field in ["session","operation","context","slot","archetype"]:
		if not raw[field] is String: return failure("invalid_request")
	if not raw.layout_ticket is Dictionary or not Data.IDs.valid_id(raw.operation) or not core.enemy_requester_current(owner,raw.session,raw.context,raw.slot): return failure("unauthorized_or_stale")
	var scripted: bool = raw.context=="quest-member"
	if scripted and (owner!=core.quests or quest.constructing.get("request")!=raw): return failure("unauthorized_quest")
	var dynamic: bool = raw.context == Ambient.CONTEXT
	if dynamic and not ambient.permitted(owner,raw): return failure("unauthorized_ambient")
	if _banished_slots.has(raw.layout_ticket.get("request",{}).get("layout","")+":"+claim_id(raw)): return failure("banished-source","This source is durably banished and cannot regenerate an actor.")
	if _residents.has(raw.operation):
		var resident: Dictionary = _residents[raw.operation]
		if resident.request != raw or resident.owner.get_ref() != owner or not operation_current(raw.session,raw.operation,resident.actor): return failure("identity_conflict_or_stale")
		return {"ok":true,"kind":"committed","actor":resident.actor,"available":true,"activated":true}
	if _operations.has(raw.operation):
		var old: Dictionary = _operations[raw.operation]
		if old.request != raw or old.owner.get_ref() != owner: return failure("identity_conflict")
		if old.phase == "prepared-return": return failure("awaiting_visit")
		if old.phase == "committed" and not operation_current(raw.session,raw.operation,old.actor): return _close(old,"retired","stale construction scope")
		if old.phase in ["committed","rejected","exhausted","cancelled","retired"]: return old.result.duplicate(true)
	else:
		var archetype := _definition(raw.archetype,"archetype")
		var layout: String = raw.layout_ticket.get("request",{}).get("layout","")
		var slot: Dictionary = quest.constructing.source if scripted else Ambient.source("enemy-"+str(_serial+1),raw,layout) if dynamic else _definition(raw.slot,"slot",layout)
		if not archetype.ok: return archetype
		if not slot.ok: return slot
		if raw.archetype not in slot.record.value.archetypes: return failure("slot_archetype_mismatch")
		var body := _definition(archetype.record.value.body,"body")
		var loadout := _definition(archetype.record.value.loadout,"loadout")
		if not body.ok: return body
		if not loadout.ok: return loadout
		if not is_instance_valid(placement): return failure("move_unavailable")
		var ready: Dictionary = placement.assembly.readiness(raw.layout_ticket)
		if not ready.get("ok",false) or not ready.get("activated",false) or raw.layout_ticket.get("request",{}).get("layout") != slot.record.value.layout or (not dynamic and not scripted and not placement.assembly.binding(raw.layout_ticket,slot.record.value.placement,slot.record.value.record).get("ok",false)): return failure("layout_or_slot_unavailable")
		# Authored enemies share the level captured at the admitted visit.
		var player: Dictionary
		if not scripted and slot.record.value.has("support"):
			player = core.world.population.construction_context(owner,raw)
			if not player.ok: return failure("unauthorized_population")
		else:
			player = core.actors.enemy_generation_context(raw.session,core.player_actor)
		if not player.ok: return failure("progression_context_unavailable")
		var player_level: int = player.level
		var v: Dictionary = archetype.record.value
		if v.level.mode == "player" and (player_level < v.level.minimum or player_level > v.level.maximum): return failure("unsupported_player_level")
		_serial += 1
		var actor := "enemy-"+str(_serial)
		# Runtime identity only. Native branch allocation/restore remains IMP-023.
		var scope_slot: String = raw.session+":"+claim_id(raw)
		if _slots.has(scope_slot): return failure("slot_claimed")
		_slots[scope_slot] = raw.operation
		_instances[actor] = raw.operation
		_operations[raw.operation] = {"request":raw.duplicate(true),"owner":weakref(owner),"actor":actor,"content":core.actors.definitions.content_ticket(),"archetype":v.duplicate(true),"definition":archetype.record.identity.duplicate(true),"body":body.record.value.duplicate(true),"loadout":loadout.record.value.duplicate(true),"slot":slot.record.value.duplicate(true),"player_level":player_level,"progression_context":player.duplicate(true),"assignment":{},"health":{},"gear":{},"candidate":0,"phase":"pending","physical":false,"registered":false,"available":false,"activated":false,"result":{}}
	_busy = true
	var state: Dictionary = _operations[raw.operation]
	var result := _recover_close(state) if state.has("closing") else _advance(state)
	_busy = false
	return result

## No draws before placement. Keep just the chosen variant, unfinished slot
## and resolved requests across retries. _publish drops all three together.
func _outfit(s: Dictionary, source: Object) -> Dictionary:
	var entries: Array = s.loadout.entries
	if entries.is_empty() or entries[0].mode != "outfit": return {"ok":true,"entries":entries}
	if not s.has("outfit"):
		var variants: Array = entries[0].variants
		var index := 0
		if variants.size() > 1:
			var variant: Dictionary = source.bounded(variants.size())
			if not variant.ok: return failure("generation_pending")
			index = variant.value
		s.outfit = {"id":variants[index],"entries":[],"next":0}
	var work: Dictionary = s.outfit
	if work.has("complete"): return {"ok":true,"entries":work.entries}
	var read := _definition(work.id,"outfit")
	if not read.ok: return read
	var outfit: Dictionary = read.record.value
	var core: RefCounted = _core.get_ref()
	var player: Dictionary = core.actors.appearance_projection(s.request.session,core.player_actor)
	if not player.ok: return player
	var body: String = outfit.bodies.get(player.race,{}).get(player.gender,"")
	if body.is_empty(): return failure("unsupported_outfit_body")
	while work.next < outfit.slots.size():
		var slot: Dictionary = outfit.slots[work.next]
		if not work.has("choice"):
			var roll := 0
			if slot.choices[0].percent != 100:
				var chance: Dictionary = source.bounded(100)
				if not chance.ok: return failure("generation_pending")
				roll = chance.value
			for choice in slot.choices:
				roll -= int(choice.percent)
				if roll < 0:
					work.choice = choice.profiles
					break
			if not work.has("choice"):
				work.next += 1
				continue
		if not work.has("profile"):
			var pick: Dictionary = source.bounded(work.choice.size())
			if not pick.ok: return failure("generation_pending")
			work.profile = work.choice[pick.value]
		var equipped := true
		if slot.id == "left-hand":
			var mapping: Dictionary = core.items.equipment.definition(s.loadout.equipment_layout+"-"+work.profile)
			if not mapping.ok: return mapping
			equipped = mapping.value.hand_role != "two-handed"
		work.entries.append({"id":"@"+slot.id,"mode":"generated","profile":work.profile,
			"parameters":{"body":body},"equipped":equipped,"slot":slot.id,"required":true})
		work.next += 1
		work.erase("choice")
		work.erase("profile")
	work.entries.append_array(entries.slice(1))
	work.complete = true
	return {"ok":true,"entries":work.entries}

## Called only at the end of the actual constructor. A later equip cannot
## use this permission, even for the same actor and weapon template.
func coating_current(s: Dictionary) -> bool:
	return _busy and is_same(_operations.get(s.request.operation),s) and s.phase == "recovery" and not s.has("closing") and operation_current(s.request.session,s.request.operation,s.actor)

static func choose_coating(policy: Dictionary, level: int, weapon: Dictionary, source: RefCounted, work: Dictionary) -> bool:
	if weapon.is_empty() or level < policy.minimum_level or policy.chance == 0: return true
	if not work.has("chance"):
		var chance: Dictionary = source.bounded(100)
		if not chance.ok: return false
		work.chance = chance.value
		work.weapon = weapon.duplicate(true)
	if work.weapon != weapon: return false
	if work.chance < policy.chance and not work.has("effect"):
		var choice: Dictionary = source.bounded(policy.pool.size())
		if not choice.ok: return false
		work.effect = policy.pool[choice.value]
	return true

func _coat(s: Dictionary, source: RefCounted) -> Dictionary:
	if not s.has("inventory") or s.loadout.equipment_layout == "none": return {"ok":true}
	var bindings := _definition(Data.COATINGS,"coating-map")
	# A complete legacy catalog or a smaller owner composition may have
	# no map. Failure to read a published definition is still a failure.
	if not bindings.ok: return {"ok":true} if bindings.get("kind") == "missing" else bindings
	var id: String = bindings.record.value.loadouts.get(s.archetype.loadout,"")
	if id.is_empty(): return {"ok":true}
	var policy := _definition(id,"coating")
	if not policy.ok: return policy
	if s.player_level < policy.record.value.minimum_level or policy.record.value.chance == 0: return {"ok":true}
	var coatings: RefCounted = _core.get_ref().items.coatings
	if not s.has("coating"):
		var current: Dictionary = coatings.starting_weapon(self,s)
		if not current.ok: return current
		s.coating = {"policy":id,"weapon":current.weapon}
	var work: Dictionary = s.coating
	if not choose_coating(policy.record.value,s.player_level,work.weapon,source,work): return failure("generation_pending")
	var core: RefCounted = _core.get_ref()
	if work.has("chance") and s.request.context == "dungeon-population" and not core._crossing.is_empty():
		if not core.world.visit.confirm_coating(self,s): return failure("stale_coating")
	if work.has("effect"):
		var attached: Dictionary = coatings.attach(self,s)
		if not attached.ok: return attached
		if faults.erase("coating_ack"): return failure("coating_ack_lost")
	return {"ok":true}

func _assign_stats(s: Dictionary, lease: Dictionary) -> Dictionary:
	var v: Dictionary = s.archetype
	var r: Dictionary = s.request
	if not s.assignment.has("level"):
		var level: int = s.player_level if v.level.mode == "player" else int(v.level.minimum)
		var width: int = int(v.setup.watch_bonus_max)-int(v.setup.watch_bonus_min)+1 if v.policy == "watch" else int(v.level.maximum)-int(v.level.minimum)+1
		if v.policy == "watch" or (v.level.mode == "authored" and width > 1):
			var draw: Dictionary = lease.source.bounded(width)
			if not draw.ok: return failure("generation_pending")
			level += int(draw.value)+(int(v.setup.watch_bonus_min) if v.policy == "watch" else 0)
		s.assignment.level = level
		var profile: Dictionary = v.health.duplicate(true)
		if profile.mode == "class": profile.level = level
		var begun := Health.begin(profile)
		if not begun.ok: return begun
		s.health = begun.state
	while not s.health.settled:
		var step := Health.step(s.health,lease.source)
		if not step.ok: return failure("health_recovery",step.get("kind",""))
		s.health = step.state # Retain before any later work/callback.
		if not operation_current(r.session,r.operation,s.actor): return failure("stale")
	s.assignment.health = {"schema":"enemy-health-assigned-v1","total":s.health.total}
	return {"ok":true}

func _advance(s: Dictionary) -> Dictionary:
	if s.registered: return _publish(s)
	var core: RefCounted = _core.get_ref()
	var r: Dictionary = s.request
	if not operation_current(r.session,r.operation,s.actor): return failure("stale")
	var v: Dictionary = s.archetype
	var lease: Dictionary = core.enemy_random_source(self,r.session)
	if not lease.ok: return failure("generation_source_unavailable")
	var stats := _assign_stats(s,lease)
	if not stats.ok: return stats
	var prepared: Dictionary = core.actors.prepare_enemy(self,r.session,r.operation,s.actor,r.archetype,s.assignment)
	if _terminal(s): return s.result.duplicate(true)
	if not prepared.ok: return prepared
	if s.has("closing"): return _recover_close(s)
	s.phase = "placement-pending"
	# Certify the body before granting possessions: an exhausted optional source
	# never allocates gear/loot custody for an actor that cannot exist.
	var physical_request := {"session":r.session,"operation":r.operation,"actor":s.actor,"content":s.content,"layout_ticket":r.layout_ticket.duplicate(true)}
	var dynamic: bool = r.context == Ambient.CONTEXT
	var summoned: bool = dynamic and r.slot in ambient.summons.SLOTS
	if summoned: s.loadout.erase("loot")
	if r.context=="quest-member" and quest.constructing.report.has("source"): physical_request.replacing = true
	if dynamic or s.slot.has("support"):
		var movement: Dictionary = core.actors.definitions.query("npc.movement","profiles",s.archetype.get("movement","stock"))
		if not movement.ok: return movement
		physical_request.surface = movement.record.value.surface.duplicate(true)
		if not dynamic:
			physical_request.source_marker = Vector3(s.slot.poses[0].sole[0],s.slot.poses[0].sole[1],s.slot.poses[0].sole[2])
	if not s.physical:
		var limit: int = int(core.rest.policy.encounters.attempts) if dynamic else s.slot.poses.size()
		if summoned: limit = ambient.summons.PLACEMENT.attempts
		while s.candidate < limit:
			var sole: Vector3
			var forward: Vector3
			if dynamic:
				var candidate: Dictionary = ambient.candidate(r,physical_request,s.body)
				if not candidate.ok:
					if candidate.get("kind") != "blocked": return candidate
					s.candidate += 1
					continue
				sole = candidate.sole
				forward = candidate.forward
			else:
				var pose: Dictionary = s.slot.poses[s.candidate]
				sole = Vector3(pose.sole[0],pose.sole[1],pose.sole[2])
				forward = Vector3(pose.forward[0],pose.forward[1],pose.forward[2])
			if s.slot.has("support"):
				var grounded: Dictionary = placement.ground_source(physical_request,s.body,sole,s.slot.support)
				if not grounded.ok:
					s.candidate += 1
					if not s.has("attempts"): s.attempts = []
					s.attempts.append({"candidate":s.candidate-1,"kind":grounded.kind,"reason":grounded.get("reason","")})
					continue
				sole = grounded.sole
			var admission := func(_request: Dictionary) -> Dictionary:
				var callback: Callable = faults.get("before_commit",Callable())
				if callback.is_valid():
					faults.erase("before_commit")
					callback.call()
				return {"ok":operation_current(r.session,r.operation,s.actor) and (r.context!="quest-member" or quest.matches(r)) and (not dynamic or ambient.permitted(s.owner.get_ref(),r))}
			var committed: Dictionary = placement.commit(physical_request,s.body,sole,forward,admission)
			if not s.has("attempts"): s.attempts = []
			s.attempts.append({"candidate":s.candidate,"kind":committed.get("kind","invalid_result"),"reason":committed.get("reason","")})
			if not operation_current(r.session,r.operation,s.actor): return s.result.duplicate(true) if not s.result.is_empty() else failure("stale")
			if committed.ok:
				s.physical = true
				s.placement = committed.duplicate(true)
				break
			if committed.kind in ["stale","support_provider_unavailable","unsupported_shape_or_pose","access_provider_unavailable","actor_environment_unavailable","water_context_mismatch"]: return _close(s,"rejected",committed.kind)
			s.candidate += 1
		if not s.physical: return _close(s,"exhausted","required_slot_failed" if s.slot.required else "optional_slot_unfilled")
	s.phase = "recovery"
	if faults.get("after_physics",false): return failure("recovery","Physical commitment retained; registration pending.")
	# Real ITEM collection/custody and equipment transitions retain their own work.
	var equipment_plan := _outfit(s,lease.source)
	if not equipment_plan.ok: return equipment_plan
	if not equipment_plan.entries.is_empty() or s.loadout.has("loot"):
		var pool: Array = []
		for entry in equipment_plan.entries:
			var template: Dictionary = core.items.definition(entry.profile)
			if not template.ok and not entry.required:
				s.gear[entry.id] = {"skipped":"optional_template_unavailable"}
				continue
			if entry.profile not in pool: pool.append(entry.profile)
		var loot_profiles: Array = [s.loadout.loot.profile] if s.loadout.has("loot") else []
		var layout: String = "" if s.loadout.equipment_layout == "none" else s.loadout.equipment_layout
		if not pool.is_empty() or not loot_profiles.is_empty():
			var bound: Dictionary = core.items.bind_enemy_constructor(self,r.session,s.actor,pool,layout,loot_profiles)
			if not bound.ok: return bound
		if (not pool.is_empty() or not loot_profiles.is_empty()) and not s.has("inventory"):
			var created: Dictionary = core.items.collections.execute(self,{"session":r.session,"context":s.actor,"request":_work_id(s,"inventory"),"action":"create","name":"inventory"})
			if not created.ok: return created
			s.inventory = created.collection.id.duplicate(true)
			core.items.collections.release_delivery(self,{"session":r.session,"context":s.actor,"request":_work_id(s,"inventory"),"action":"create","name":"inventory"})
	if s.loadout.has("loot") and not s.has("loot_result"):
		var policy: Dictionary = core.items.loot.definition(s.loadout.loot.profile,"profile")
		if not policy.ok: return policy
		var level_mode: String = policy.record.value.level_mode
		if level_mode == "location": return failure("required_loot_context","NPC construction cannot invent a location level.")
		var quality: int = s.player_level if level_mode == "player" else (s.assignment.level if level_mode == "enemy" else s.loadout.loot.level)
		var assigned: Dictionary = core.items.loot.assign(self,{"session":r.session,"context":s.actor,"request":_work_id(s,"loot"),"source":s.actor,"generation":"spawn","profile":s.loadout.loot.profile,"level_mode":level_mode,"level":quality,"body":s.loadout.loot.body,"destination":s.inventory})
		if not assigned.ok: return assigned
		s.loot_result = assigned.assignment.duplicate(true)

	for entry in equipment_plan.entries:
		if not s.gear.has(entry.id):
			var item_request: Dictionary = entry.parameters.duplicate(true)
			item_request.merge({"session":r.session,"context":s.actor,"request":_work_id(s,"construct",entry.id),"profile":entry.profile},true)
			var gear: Dictionary
			if entry.mode == "generated":
				item_request = {"session":r.session,"context":s.actor,"request":_work_id(s,"construct",entry.id),"level":s.player_level if s.loadout.quality == "player-level" else s.assignment.level,"body":entry.parameters.get("body",""),"profile":entry.profile}
				gear = core.items.generate(self,item_request)
			else: gear = core.items.construct(self,item_request)
			if gear.ok: s.gear[entry.id] = {"id":gear.record.id.duplicate(true),"inserted":false,"equipped":false}
			elif entry.required: return failure("loadout_recovery",gear.get("kind",""))
			else: s.gear[entry.id] = {"skipped":gear.get("kind","unsupported")}
		var item: Dictionary = s.gear[entry.id]
		if item.has("skipped"): continue
		var possessed: Dictionary = core.items.inspect(r.session,item.id)
		if not possessed.ok: return failure("loadout_recovery","Retained possession retired; no regrant.")
		if not item.inserted:
			var inserted: Dictionary = core.items.collections.execute(self,{"session":r.session,"context":s.actor,"request":_work_id(s,"insert",entry.id),"action":"insert","id":item.id,"quantity":possessed.record.quantity,"destination":s.inventory,"mode":"no_stack"})
			if not inserted.ok: return inserted
			item.inserted = true
		if entry.equipped and not item.equipped:
			var context := {"session":r.session,"context":s.actor,"actor":s.actor,"inventory":s.inventory,"layout":s.loadout.equipment_layout}
			if not item.has("equipment_request"):
				var arrangement: Dictionary = core.items.equipment.projection(self,context)
				if not arrangement.ok: return arrangement
				possessed = core.items.inspect(r.session,item.id)
				item.equipment_request = context.merged({"request":_work_id(s,"equip",entry.id),"action":"equip","id":item.id,"item_revision":possessed.record.revision,"equipment_revision":arrangement.revision,"slot":entry.get("slot",""),"displace":false})
			var equipped: Dictionary = core.items.equipment.execute(self,item.equipment_request)
			if _terminal(s): return s.result.duplicate(true)
			if s.has("closing"): return _recover_close(s)
			if not equipped.ok: return failure("equipment_recovery",equipped.get("kind",""))
			item.equipped = true
		if not operation_current(r.session,r.operation,s.actor): return failure("stale")
	if not operation_current(r.session,r.operation,s.actor): return failure("stale")
	if dynamic and not ambient.permitted(s.owner.get_ref(),r): return _close(s,"cancelled","stale_ambient")
	var coated := _coat(s,lease.source)
	if not coated.ok: return coated
	if summoned:
		var checked: Dictionary = placement.recheck(physical_request)
		if not checked.ok: return _close(s,"exhausted","summon_placement_changed")
		s.phase = "prepared-summon"
		s.physical_request = physical_request
		return {"ok":true,"actor":s.actor,"prepared_summon":true}
	if r.context == "dungeon-population" and not core._crossing.is_empty():
		if not core.visit_entry_current(core.provider,core._crossing) or not core.world.population.construction_permitted(s.owner.get_ref(),r): return failure("stale")
		# Finish ITEM deliveries now. The actor remains a private CHAR candidate
		# and its MOVE receipt still needs a final check against the whole room.
		var settled: Dictionary = core.items.settle_enemy_construction(self,r.session,s.actor)
		if not settled.ok: return settled
		s.phase = "prepared-return"
		var pending := _resident_facts(s)
		pending.physical_request = physical_request
		_operations[r.operation] = pending
		return {"ok":true,"actor":s.actor,"prepared_return":true}
	return _register(s,physical_request)

func register_return(owner: Object, ticket: Dictionary, actor: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if _busy or owner != core.world.population or owner._entry != ticket or not core.crossing_current(ticket) or not core.visit_entry_current(core.provider,ticket): return failure("stale")
	var s: Dictionary = _operations.get(_instances.get(actor,""),{})
	if s.get("phase") != "prepared-return" or s.owner.get_ref() != core.provider or s.request.layout_ticket != core.world._ticket or not operation_current(ticket.scope,s.request.operation,actor): return failure("stale")
	_busy = true
	var result := _register(s,s.physical_request)
	_busy = false
	return result

func _register(s: Dictionary, physical_request: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var r: Dictionary = s.request
	var final_check: Dictionary = placement.recheck(physical_request)
	if not final_check.ok: return _close(s,"rejected","physical_state_changed_before_registration")
	if r.context=="quest-member" and not quest.matches(r): return _close(s,"rejected","quest_slot_changed")
	var registered: Dictionary = core.actors.commit_enemy(self,r.session,r.operation,s.actor)
	if not registered.ok: return failure("registration_recovery")
	s.registered = true
	return _publish(s)

func _ambient_restored(event: String, context: Dictionary) -> void:
	if event != "session_restored": return
	for resident: Dictionary in _residents.values():
		var r: Dictionary = resident.request
		if r.context != Ambient.CONTEXT or r.session != context.get("session") or _defeated.has(resident.actor): continue
		actor_available.emit(_availability(resident,"restoration"))

func _availability(s: Dictionary, origin: String) -> Dictionary:
	var r: Dictionary = s.request
	var placed := {"layout":s.slot.layout}
	if r.context != Ambient.CONTEXT: placed.merge({"placement":s.slot.placement,"record":s.slot.record})
	return {"session":r.session,"operation":r.operation,"actor":s.actor,"slot":r.slot,"placed_slot":placed,"layout_ticket":r.layout_ticket.duplicate(true),"origin":origin,"content":s.content,"definition":s.definition.duplicate(true)}

func _publish(s: Dictionary) -> Dictionary:
	var r: Dictionary = s.request
	var core: RefCounted = _core.get_ref()
	var returning: bool = s.phase == "prepared-return"
	if returning:
		if not core.visit_entry_current(core.provider,core._crossing): return failure("stale")
	else:
		var settled: Dictionary = core.items.settle_enemy_construction(self,r.session,s.actor)
		if not settled.ok: return settled
	if not operation_current(r.session,r.operation,s.actor): return failure("stale")
	# Required deliveries ended; publication has no remaining mutable callback.
	s.available = true
	s.activated = true
	s.phase = "committed"
	if r.context=="quest-member": quest.published(s)
	var fact := _availability(s,"ambient-rest" if r.context == Ambient.CONTEXT else "authored-placement")
	s.result = {"ok":true,"kind":"committed","actor":s.actor,"available":true,"activated":true,"fact":fact.duplicate(true)}
	_actors[s.actor] = r.operation
	if r.context==Ambient.CONTEXT and r.slot in ambient.summons.SLOTS: ambient.summons.living[s.actor] = true
	_ordered_actors.clear()
	_visual_revision += 1
	_settle_resident(s)
	# A covered live crossing publishes availability only after WORLD/MOVE
	# have committed the entire visit and released the old incarnation.
	if returning or (not core._crossing.is_empty() and core.visit_entry_current(core.provider,core._crossing)):
		return s.result.duplicate(true)
	actor_available.emit(fact.duplicate(true))
	if operation_current(r.session,r.operation,s.actor): encounter_activated.emit(fact.duplicate(true))
	return s.result.duplicate(true)

func _terminal(s: Dictionary) -> bool:
	return s.phase in ["cancelled","retired","rejected","exhausted"] and not s.result.is_empty()

func _equipment_pending(s: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	var status: Dictionary = core.items.equipment.contribution_status(s.request.session,s.actor)
	return status.get("ok",false) and status.pending

func _recover_close(s: Dictionary) -> Dictionary:
	if _terminal(s): return s.result.duplicate(true)
	var core: RefCounted = _core.get_ref()
	if not s.has("closing") or not operation_current(s.request.session,s.request.operation,s.actor): return failure("cancellation_recovery","Required construction context is unavailable.")
	for item in s.gear.values():
		if not _equipment_pending(s): break
		if not item.has("equipment_request") or item.equipped: continue
		var delivered: Dictionary = core.items.equipment.execute(self,item.equipment_request)
		if _terminal(s): return s.result.duplicate(true)
		if not delivered.ok: return failure("cancellation_recovery","ITEM acknowledgment remains pending.")
		item.equipped = true
	if _equipment_pending(s): return failure("cancellation_recovery","Required ITEM work has no settled acknowledgment.")
	return _close(s,s.closing.phase,s.closing.reason)

func _close(s: Dictionary, phase: String, reason: String) -> Dictionary:
	if _terminal(s): return s.result.duplicate(true)
	var core: RefCounted = _core.get_ref()
	var was_available: bool = s.available
	s.available = false
	s.activated = false
	_forget_runtime_actor(s.actor)
	if _actors.has(s.actor): _visual_revision += 1
	_actors.erase(s.actor)
	ambient.summons.living.erase(s.actor)
	_ordered_actors.clear()
	_read_ticket = {}; _ticket_source = {}
	if is_instance_valid(placement): placement.remove(s.request.session,s.actor)
	if was_available and core.sensing != null: core.sensing.actor_unavailable(self,s.request.session,s.actor,phase)
	if was_available and core.movement != null: core.movement.actor_unavailable(self,s.request.session,s.actor)
	if was_available and core.combat != null: core.combat.actor_unavailable(self,s.request.session,s.actor)
	if was_available and core.enemy_spells != null: core.enemy_spells.actor_unavailable(s.request.session,s.actor)
	if phase=="quest-dormant" and reason=="unloaded":
		_residents.erase(s.request.operation)
		_instances.erase(s.actor)
		placement.release_construction(s.request)
		return {"ok":true}
	var release_effects: bool = was_available or (phase=="retired" and quest.parked.has(s.actor))
	if release_effects and core.timed_effects != null: core.timed_effects.actor_removed(s.request.session,s.actor)
	if release_effects and core.conditions != null: core.conditions.actor_removed(s.request.session,s.actor)
	if release_effects and core.magic != null: core.magic.release_npc(self,s.request.session,s.actor)
	if phase=="quest-dormant":
		# The replaced resident is retired from play immediately. Its original
		# visit custody remains with the visit until ordinary departure.
		_instances.erase(s.actor)
		placement.release_construction(s.request)
		return {"ok":true}
	if was_available and phase != "retired" and core.physical != null: core.physical.actor_unavailable(self,s.request.session,s.actor)
	# ITEM may have committed bindings and acquired a scoped recovery hold before
	# its required acknowledgment. Keep private CHAR preparation until that retained
	# work settles; neither cancellation nor late delivery can publish an enemy.
	if _equipment_pending(s):
		if not s.has("closing"): s.closing = {"phase":phase,"reason":reason}
		s.phase = "cancelling"
		s.result = failure("cancellation_recovery","Required ITEM acknowledgment must settle before final removal.")
		s.result.actor = s.actor
		return s.result.duplicate(true)
	if s.has("closing"):
		phase = s.closing.phase
		reason = s.closing.reason
		s.erase("closing")
	s.phase = phase
	if s.request.context=="quest-member" and phase in ["retired","departed"]: core.quest_enemy_slot(self,s.request.slot,false)
	var scope_slot: String = s.request.session+":"+claim_id(s.request)
	if _slots.get(scope_slot) == s.request.operation: _slots.erase(scope_slot)
	core.actors.remove_enemy(self,s.request.session,s.actor)
	# Custody already committed by ITEM is retained for explicit owner recovery;
	# cancellation never destroys items behind ITEM or generates death/loot credit.
	s.result = failure(phase,reason)
	s.result.actor = s.actor
	s.result.retained_items = s.get("gear",{}).duplicate(true)
	s.result.attempts = s.get("attempts",[]).duplicate(true)
	if _residents.has(s.request.operation):
		_residents.erase(s.request.operation); _instances.erase(s.actor)
		placement.release_construction(s.request)
	return s.result.duplicate(true)

func cancel(owner: Object, scope: String, operation: String) -> Dictionary:
	var s: Dictionary = _operations.get(operation,_residents.get(operation,{}))
	if not is_instance_valid(owner) or s.is_empty() or s.owner.get_ref() != owner or s.request.session != scope: return failure("unauthorized_or_stale")
	if _defeated.has(s.actor):
		placement.remove(scope,s.actor)
		return {"ok":true,"kind":"dead-representation-retired","corpse":_core.get_ref().corpses.projection(scope,s.actor).get("corpse","")}
	if s.has("closing"):
		if _busy: return s.result.duplicate(true)
		_busy = true
		var result := _recover_close(s)
		_busy = false
		return result
	return _close(s,"cancelled","owner removal; no death outcome")

func projection(scope: String, operation: String) -> Dictionary:
	var s: Dictionary = _operations.get(operation,_residents.get(operation,{}))
	if s.is_empty() or s.request.session != scope: return failure("stale")
	return {"ok":true,"actor":s.actor,"phase":s.phase,"available":s.available,"activated":s.activated,"assignment":s.assignment.duplicate(true),"captured_player_level":s.player_level,"team":s.archetype.team,"reaction":s.archetype.reaction,"casting_ready":_core.get_ref().casting.readied(s.actor)}

func _resident_facts(s: Dictionary) -> Dictionary:
	# Definitions and assigned maxima remain current facts. Delivery trees end here.
	var resident := {}
	for field in ["request","owner","actor","content","archetype","definition","body","loadout","slot","player_level","assignment","phase","available","activated","inventory","loot_result"]:
		if s.has(field): resident[field] = s[field]
	return resident

func _settle_resident(s: Dictionary) -> void:
	_residents[s.request.operation] = _resident_facts(s)
	_operations.erase(s.request.operation)
	placement.release_construction(s.request)

func release_construction(owner: Object, scope: String, operation: String) -> Dictionary:
	var s: Dictionary = _operations.get(operation,{})
	if s.is_empty(): return {"ok":true}
	if s.owner.get_ref() != owner or s.request.session != scope or not _terminal(s): return failure("unfinished_construction")
	_core.get_ref().items.settle_enemy_construction(self,scope,s.actor)
	placement.release_construction(s.request)
	_instances.erase(s.actor); _operations.erase(operation)
	return {"ok":true}

func counts(scope: String, layout_ticket: Dictionary, include_pending: bool, team := "", reaction := "") -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or core.snapshot().session != scope or not is_instance_valid(placement) or not placement.assembly.readiness(layout_ticket).get("ok",false): return failure("stale")
	var available := 0
	var pending := 0
	for s in _operations.values()+_residents.values():
		if s.request.session != scope or s.request.layout_ticket != layout_ticket or (not team.is_empty() and s.archetype.team != team) or (not reaction.is_empty() and s.archetype.reaction != reaction): continue
		if _defeated.has(s.actor): continue
		if s.available: available += 1
		elif include_pending and s.phase not in ["cancelled","retired","rejected","exhausted"]: pending += 1
	return {"ok":true,"session":scope,"layout_ticket":layout_ticket.duplicate(true),"available":available,"pending":pending,"pending_included":include_pending}

func visit_actors(owner: RefCounted, scope: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.world.visit or scope != c.snapshot().session or _busy or not _operations.is_empty() or not _banishment.is_empty() or not ambient._pending.is_empty() or c.corpses._busy or not c.corpses.pending_preparations(scope).is_empty():
		return failure("unsettled_visit","Finish actor and corpse work before crossing.")
	var actors := {}
	for resident: Dictionary in _residents.values():
		var id: String = resident.actor
		if quest.bound(id):
			if _defeated.has(id) and not c.corpses.can_park(self,id): return failure("protected_actor","Quest corpse disposition remains outstanding.")
			continue
		var corpse: Dictionary = c.corpses._deaths.get(id,{})
		if resident.request.context not in ["dungeon-population",Ambient.CONTEXT,"quest-member"] or resident.request.session != scope or not c.actors.enemy_construction_present(scope,id) or _defeated.has(id) != (not corpse.is_empty()) or (not corpse.is_empty() and (not corpse.ready or not corpse.late.is_empty())):
			return failure("protected_actor","The required actor or corpse owner must settle before leaving.")
		actors[id] = {"slot":resident.request.slot if resident.request.context == "dungeon-population" else "","inventory":resident.get("inventory",{}).duplicate(),"corpse":corpse.get("corpse",""),"container":corpse.get("container",{}).duplicate(),"banished":false,"loot":resident.get("loot_result",{}).get("profile","")}
	for id: String in _banished:
		var r: Dictionary = _banished[id].request
		actors[id] = {"slot":r.slot if r.context == "dungeon-population" else "","inventory":{},"corpse":"","container":{},"banished":true,"loot":""}
	return {"ok":true,"actors":actors}

func depart_visit(owner: RefCounted, scope: String) -> void:
	var c: RefCounted = _core.get_ref()
	if owner != c.world.visit or not c.crossing_current(owner.ticket()) or scope != c.snapshot().session: return
	for s: Dictionary in _residents.values():
		if quest.bound(s.actor): quest.park(s)
		else: _close(s,"departed","Current visit left active residency.")
	_retire_runtime_reads()
	_banished.clear()
	_banished_slots.clear()
	_defeated.clear()
	c.corpses.depart_visit(self,scope)
	c.sensing.depart_visit(self,scope)

func rollback_visit(owner: RefCounted, scope: String) -> void:
	var c: RefCounted = _core.get_ref()
	if owner != c.world.visit or scope != c.snapshot().session: return
	# No existing resident can coexist with this unpublished return candidate.
	# No actor availability, combat, defeat or activation has been delivered.
	for s: Dictionary in _operations.values()+_residents.values():
		c.enemy_spells.actor_unavailable(scope,s.actor)
		placement.remove(scope,s.actor)
		placement.release_construction(s.request)
		c.actors.remove_enemy(self,scope,s.actor)
	_operations.clear()
	_residents.clear()
	_instances.clear()
	_slots.clear()
	_actors.clear()
	_retire_runtime_reads()
	_visual_revision += 1

func announce_visit(owner: RefCounted, ticket: Dictionary) -> void:
	var c: RefCounted = _core.get_ref()
	if owner != c.world.visit or not c.crossing_current(ticket): return
	for s: Dictionary in _residents.values():
		if not c.crossing_current(ticket) or not operation_current(ticket.scope,s.request.operation,s.actor): return
		var fact := _availability(s,"authored-placement")
		actor_available.emit(fact.duplicate(true))
		if operation_current(ticket.scope,s.request.operation,s.actor): encounter_activated.emit(fact.duplicate(true))

func retire_scope(scope: String) -> void:
	quest.retire()
	ambient.retire()
	_retire_runtime_reads()
	_read_ticket = {}; _ticket_source = {}
	_banished.clear(); _banished_slots.clear(); _banishment.clear()
	for actor in _defeated.keys():
		if _defeated[actor].session == scope: _defeated.erase(actor)
	for operation in _operations.keys():
		var s: Dictionary = _operations[operation]
		if s.request.session != scope: continue
		_close(s,"retired","session retired")
		_instances.erase(s.actor)
		_operations.erase(operation)
	for operation in _residents.keys():
		var s: Dictionary = _residents[operation]
		if s.request.session != scope: continue
		_close(s,"retired","session retired")
		_instances.erase(s.actor); _residents.erase(operation)

func geometry_changed(ticket: Dictionary) -> void:
	_read_ticket = {}; _ticket_source = {}
	var core: RefCounted = _core.get_ref()
	if core == null: return
	for s in _operations.values()+_residents.values():
		if s.request.session == core.snapshot().session and s.request.layout_ticket != ticket:
			if _defeated.has(s.actor): placement.remove(s.request.session,s.actor)
			else: _close(s,"retired","layout geometry replaced; no death outcome")

## Narrow indexed current actor projection; never copies construction/item histories.
func _sensory_current(scope: String, actor: String) -> bool:
	if _defeated.has(actor) or _banished.has(actor) or not _actors.has(actor): return false
	var s: Dictionary = _residents[_actors[actor]]
	return s.request.session == scope and s.available and operation_current(scope,s.request.operation,actor)
func _freeze_ticket(value: Variant) -> void:
	if value is Dictionary:
		for child: Variant in value.values(): _freeze_ticket(child)
		value.make_read_only()
	elif value is Array:
		for child: Variant in value: _freeze_ticket(child)
		value.make_read_only()
func _ticket_view(ticket: Dictionary) -> Dictionary:
	# Resident request bindings are immutable. Avoid recursively comparing the
	# same binding on every current read; replacement bindings still compare value.
	if not is_same(_ticket_source,ticket):
		if _read_ticket != ticket:
			_read_ticket = ticket.duplicate(true); _freeze_ticket(_read_ticket)
		_ticket_source = ticket
	return _read_ticket

## Only the authored public type is disclosed. Never expose actor IDs,
## personal names, possessions or a name inferred from a sprite.
func interaction_subject(scope: String, actor: String, dead: bool) -> Dictionary:
	if not _actors.has(actor) or _defeated.has(actor) != dead: return {}
	var state: Dictionary = _residents.get(_actors[actor],{})
	if state.is_empty() or state.request.session != scope or not state.available: return {}
	if not dead and not state.activated: return {}
	return {"name":state.archetype.get("public_name",""),"person":state.archetype.policy in ["class","watch"]}

func sensory_actor(scope: String, actor: String, readonly_ticket := false) -> Dictionary:
	if _defeated.has(actor): return failure("defeated")
	if not _sensory_current(scope,actor): return failure("stale")
	return _sensory_actor_view(scope,actor,readonly_ticket)
## Optional stock runtime port. Public point queries retain detached results and
## legacy/custom dispatch. Every acquisition checks current owner admission.
func runtime_actor(scope: String, actor: String) -> RefCounted:
	var old: RefCounted = _runtime_reads.get(actor)
	if old != null and old._scope == scope and old.current(): return old
	_forget_runtime_actor(actor)
	var c: RefCounted = _core.get_ref()
	if not _prepared_residency_queries(c) or not _sensory_current(scope,actor): return null
	var resident: Dictionary = _residents[_actors[actor]]
	if resident.request.operation != _actors[actor] or not resident.has("body") or not resident.has("assignment"): return null
	var state: Dictionary = _operations.get(resident.request.operation,resident)
	if state.phase != "committed": return null # Unusual phases retain ordinary point admission.
	var requester: RefCounted = c.enemy_requester_read(state.owner.get_ref(),scope,state.request.context,state.request.slot)
	var read := preload("res://scripts/npc/runtime_actor_read.gd").new(self,scope,actor,resident,state,requester)
	_runtime_reads[actor] = read
	return read
func _forget_runtime_actor(actor: String) -> void:
	if not _runtime_reads.has(actor): return
	_runtime_reads[actor].retire(); _runtime_reads.erase(actor)
func _retire_runtime_reads() -> void:
	_ordered_actors.clear()
	for read: RefCounted in _runtime_reads.values(): read.retire()
	_runtime_reads.clear()
func _sensory_actor_view(scope: String, actor: String, readonly_ticket: bool) -> Dictionary:
	var s: Dictionary = _residents[_actors[actor]]
	return {"ok":true,"session":scope,"actor":actor,"team":s.archetype.team,"reaction":s.archetype.reaction,"sensing":Data.sensing_id(s.archetype),"sensing_binding":"authored" if s.archetype.has("sensing") else "legacy-archetypes-v1-stock-mapping","activated":s.activated,"layout_ticket":_ticket_view(s.request.layout_ticket) if readonly_ticket else s.request.layout_ticket.duplicate(true)}

## Detached views for one pure caller operation. Shared requester/content
## admission ends on return; every later batch or point query validates afresh.
func sensory_actors(scope: String, requested: Array, readonly_ticket := false) -> Dictionary:
	var result := {}
	_sensory_members_current(scope,requested,result,readonly_ticket)
	for actor: String in requested:
		if not result.has(actor): result[actor] = failure("defeated" if _defeated.has(actor) else "stale")
	return result

func sensory_roster(scope: String) -> Array:
	if not _prepared_residency_queries(_core.get_ref()):
		var ordinary := _sensory_roster_current(scope)
		ordinary.sort()
		return ordinary
	# Filtering sorted candidates preserves order. No positive admission,
	# operation, requester or native publication proof crosses this call.
	if _ordered_actors.size() != _actors.size() or not _actors.has_all(_ordered_actors):
		_ordered_actors = _actors.keys()
		_ordered_actors.sort()
		roster_sorts += 1
	return _stock_members(_core.get_ref(),scope,_ordered_actors,null,false)

## Stock immutable bindings share ready CORE/content checks only inside this
## synchronous roster read. Custom owners keep all individual query dispatch.
func _prepared_residency_queries(c: RefCounted) -> bool:
	if get_script().resource_path != "res://scripts/npc/enemy_construction.gd" or c == null or not c.has_method("prepared_enemy_requester_queries") or c.prepared_enemy_requester_queries() != true: return false
	if c.actors == null or c.actors.get_script() == null or c.actors.get_script().resource_path != "res://scripts/char/actor_state.gd" or c.actors.definitions == null: return false
	var definitions: Script = c.actors.definitions.get_script(); var native: Script = persistence.get_script()
	return definitions != null and definitions.resource_path == "res://scripts/data/definition_registry.gd" and native != null and native.resource_path == "res://scripts/npc/native_persistence.gd"
func _sensory_roster_current(scope: String) -> Array:
	return _sensory_members_current(scope,_actors.keys())
func _sensory_members_current(scope: String, requested: Array, views: Variant = null, readonly_ticket := false) -> Array:
	var c: RefCounted = _core.get_ref()
	if not _prepared_residency_queries(c):
		var ordinary := []
		for actor: String in requested:
			if views != null: views[actor] = sensory_actor(scope,actor,readonly_ticket)
			elif _sensory_current(scope,actor): ordinary.append(actor)
		return ordinary
	return _stock_members(c,scope,requested,views,readonly_ticket)

const INACTIVE_PHASES := ["cancelled","retired","rejected","exhausted"]
const ABSENT := {}
func _stock_members(c: RefCounted, scope: String, requested: Array, views: Variant, readonly_ticket: bool) -> Array:
	var content: int = c.actors.definitions.content_ticket()
	var result := []
	var last_owner: Object
	var last_context := ""
	var slots := {}
	var contexts := {}
	# Native admission is an alternative to requester grants, not an additional
	# requirement. Resolve this pure scope fact first to skip empty fresh-entry
	# context projections for every restored resident. Associations stay current.
	var native_current: bool = persistence.native_scope_current(scope)
	for actor: String in requested:
		if _defeated.has(actor) or _banished.has(actor) or not _actors.has(actor): continue
		var key: String = _actors[actor]
		var resident: Dictionary = _residents.get(key,ABSENT)
		if resident.is_empty() or not resident.available: continue
		var request: Dictionary = resident.request
		if request.session != scope: continue
		var operation: String = request.operation
		# A committed resident normally supplies its own operation. An explicit
		# live operation still takes precedence and must qualify independently.
		var state := resident
		if operation != key or _operations.has(operation):
			state = _operations.get(operation,_residents.get(operation,ABSENT))
			if state.is_empty(): continue
			request = state.request
			if request.session != scope: continue
		if state.actor != actor or state.phase in INACTIVE_PHASES or state.content != content: continue
		if not (native_current and operation == key and resident.actor == actor):
			var owner: Object = state.owner.get_ref()
			if not is_instance_valid(owner): continue
			if owner != last_owner or last_context != request.context:
				last_owner = owner
				last_context = request.context
				var id: int = owner.get_instance_id()
				if not contexts.has(id): contexts[id] = {}
				if not contexts[id].has(last_context): contexts[id][last_context] = c.enemy_requester_context_slots(owner,scope,last_context)
				slots = contexts[id][last_context]
			if not slots.has(request.slot): continue
		if views != null: views[actor] = _sensory_actor_view(scope,actor,readonly_ticket)
		else: result.append(actor)
	return result

## Current membership for a caller's small retained binding set. No roster or
## authorization survives this read. Derived providers keep their roster filter.
func sensory_members(scope: String, requested: Array) -> Array:
	if get_script().resource_path != "res://scripts/npc/enemy_construction.gd":
		var roster := sensory_roster(scope)
		return requested.filter(func(actor): return actor in roster)
	return _sensory_members_current(scope,requested)

## Once per first accepted player detection, before new attack or alert.
func encounter_language(scope: String, actor: String) -> Dictionary:
	if not _sensory_current(scope,actor): return failure("stale_language_subject")
	var state: Dictionary = _residents[_actors[actor]]
	# MAGIC-026 requires explicit permission for the automatic language
	# attempt. The bound grammar grants none. Spell eligibility is separate.
	var eligible: bool = not quest.bound(actor) and state.archetype.policy in ["monster","class"] and state.body.language != "none" and _core.get_ref().world.unclaimed_physical_context(scope).ok
	return {"ok":true,"eligible":eligible,"skill":state.body.language}

## Use authoritative DATA classification for species and social eligibility.
func utility_actor(scope: String, actor: String) -> Dictionary:
	var current := sensory_actor(scope,actor,true)
	if not current.ok: return current
	return _utility_view(actor,current)

## The stock roster already checked the requester and current operation for
## each member in this synchronous read. Preserve custom per-actor dispatch.
func utility_candidates(scope: String, ticket: Dictionary, observer: String) -> Dictionary:
	var members := {}
	var prepared := _prepared_residency_queries(_core.get_ref())
	for actor: String in sensory_roster(scope):
		if observer == actor: continue
		if prepared:
			if _residents[_actors[actor]].request.layout_ticket == ticket:
				members[actor] = _utility_view(actor,{})
		else:
			var facts := utility_actor(scope,actor)
			if not facts.ok: return facts
			if facts.layout_ticket == ticket: members[actor] = facts
	return {"ok":true,"members":members}

func _utility_view(actor: String, current: Dictionary) -> Dictionary:
	var s: Dictionary = _residents[_actors[actor]]
	var categories: Array = ["class"] if s.archetype.policy in ["class","watch"] else [s.body.group] if s.body.group != "none" else []
	var tags: Array = s.body.get("detection_tags",["undead"] if s.body.group == "undead" else ["life"]).duplicate()
	return current.merged({"categories":categories,"policy":s.archetype.policy,"body":s.archetype.body,"enemy":s.archetype.policy in ["monster","class","watch"],"tags":tags,"counters":s.body.get("illusion_counters",[]).duplicate()},true)
func utility_inventory(scope: String, actor: String) -> Dictionary:
	if scope != _core.get_ref().snapshot().session or not _actors.has(actor): return {"ok":true,"available":false}
	var s: Dictionary = _residents[_actors[actor]]
	if not s.has("inventory"): return {"ok":true,"available":false}
	return {"ok":true,"available":true,"inventory":s.inventory.duplicate(true)}
func banish_eligibility(owner: Object, scope: String, actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.object_spells or scope != c.snapshot().session: return failure("unauthorized_banishment")
	if not _sensory_current(scope,actor): return {"ok":true,"eligible":false}
	# The actual PH provider proves no quest claims. Claimed actors require a
	# real QUEST banishment outcome; a kill is never substituted for it.
	var context: Dictionary = c.world.unclaimed_physical_context(scope)
	if not context.ok or quest.bound(actor): return failure("required_quest_banishment","Quest-bound banishment is unavailable; the actor is protected.")
	return {"ok":true,"eligible":true}
func banish(owner: Object, scope: String, actor: String, operation: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.object_spells or not owner.banish_current(operation,actor) or scope != c.snapshot().session: return failure("unauthorized_banishment")
	if _banishment.is_empty():
		if _banished.has(actor): return {"ok":true,"changed":false}
		var eligibility := banish_eligibility(owner,scope,actor)
		if not eligibility.ok: return eligibility
		if not eligibility.eligible: return {"ok":true,"changed":false}
		if not c.items.utility.banish_ready(actor) or not c.actors.banish_ready(scope,actor): return failure("banishment_recovery","Finish performed actor/item work before banishment.")
		var resident: Dictionary = _residents[_actors[actor]]
		_banishment = {"actor":actor,"operation":operation,"resident":resident,"phase":"retire"}
		var original := _definition(resident.request.archetype,"archetype")
		if not original.ok: return original
		_banished[actor] = {"actor":actor,"request":resident.request.duplicate(true),"definition":original.record.identity.duplicate(true)}
		_visual_revision += 1 # Ineligible even if a later retirement phase stalls.
		_banished_slots[resident.request.layout_ticket.request.layout+":"+claim_id(resident.request)] = actor
	elif _banishment.actor != actor or _banishment.operation != operation: return failure("banishment_recovery","Finish the accepted banishment first.")
	var resident: Dictionary = _banishment.resident
	if _banishment.phase == "retire":
		c.sensing.actor_unavailable(self,scope,actor,"banished")
		c.movement.actor_unavailable(self,scope,actor)
		c.combat.actor_unavailable(self,scope,actor)
		c.physical.actor_unavailable(self,scope,actor)
		c.enemy_spells.actor_unavailable(scope,actor)
		c.casting.npc_removed(self,scope,actor)
		if not c.actors.remove_banished(self,scope,actor): return failure("banishment_recovery","CHAR retirement requires recovery.")
		c.timed_effects.actor_removed(scope,actor)
		c.conditions.actor_removed(scope,actor)
		c.object_spells.souls.actor_defeated({"session":scope,"actor":actor})
		c.magic.release_npc(self,scope,actor)
		_banishment.phase = "items"
	if _banishment.phase == "items":
		var retired: Dictionary = c.items.utility.banish_inventory(self,scope,actor)
		if not retired.ok: return retired
		_banishment.phase = "placement"
	if _banishment.phase == "placement":
		if is_instance_valid(placement): placement.remove(scope,actor); placement.release_construction(resident.request)
		_forget_runtime_actor(actor)
		_actors.erase(actor); _instances.erase(actor); _residents.erase(resident.request.operation); _slots.erase(scope+":"+claim_id(resident.request))
		ambient.summons.living.erase(actor)
		if resident.request.context=="quest-member": c.quest_enemy_slot(self,resident.request.slot,false)
		_ordered_actors.clear()
		_read_ticket = {}; _ticket_source = {}; _visual_revision += 1
		_banishment.clear()
	return {"ok":true,"changed":true}

## Immutable setup identity for NPC scheduling, detached from construction work.
func scheduling_actor(scope: String, actor: String) -> Dictionary:
	var current := sensory_actor(scope,actor)
	if not current.ok: return current
	var s: Dictionary = _residents[_actors[actor]]
	return current.merged({"archetype":s.get("form",{}).get("id",s.request.archetype),"context":s.request.context,"slot":s.request.slot,"attack":s.archetype.get("attack","stock")},true)

## Assigned spells/tactics only. No duplicate CHAR maxima or learned-book owner.
func spell_assignment(scope: String, actor: String) -> Dictionary:
	var current := sensory_actor(scope,actor,true)
	if not current.ok: return current
	var s: Dictionary = _residents[_actors[actor]]
	return {"ok":true,"archetype":s.get("form",{}).get("id",s.request.archetype),"policy":s.archetype.get("spellcasting","none"),"archery":s.archetype.get("archery","none"),"spells":Data.spells_at(s.archetype,int(s.assignment.level)),"layout_ticket":current.layout_ticket}

func movement_actor(scope: String, actor: String, dimensions_only := false) -> Dictionary:
	var current := sensory_actor(scope,actor,dimensions_only)
	if not current.ok: return current
	var s: Dictionary = _residents[_actors[actor]]
	var body: Dictionary = {"height":s.body.height,"radius":s.body.radius} if dimensions_only else s.body.duplicate(true)
	return current.merged({"movement":s.archetype.get("movement","stock"),"attack":s.archetype.get("attack","stock"),"physical":s.archetype.get("physical",""),"level":int(s.assignment.level),"body":body},true)

## Presentation identity only; missing legacy art means explicit omission, never
## a stock species guess or a change to physical admission.
func visual_stamp(scope: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or core.actors.definitions == null: return {}
	var state: Dictionary = core.snapshot()
	if state.session != scope: return {}
	return {"session":scope,"revision":_visual_revision,"content":core.actors.definitions.content_ticket(),"state":state.version,"safe":core.gates.safe,"busy":core.busy()}
func visual_roster(scope: String) -> Dictionary:
	var result := {}
	for actor: String in _actors:
		if _sensory_current(scope,actor): result[actor] = _visual_binding(scope,actor,_residents[_actors[actor]])
	return result
func visual_actor(scope: String, actor: String) -> Dictionary:
	if not _actors.has(actor): return failure("stale")
	var s: Dictionary = _residents[_actors[actor]]
	if s.request.session != scope or not s.available or not operation_current(scope,s.request.operation,actor): return failure("stale")
	return _visual_binding(scope,actor,s)
func _visual_binding(scope: String, actor: String, s: Dictionary) -> Dictionary:
	return {"ok":true,"session":scope,"actor":actor,"profile":s.archetype.get("visual","none"),"physical":s.archetype.get("physical",""),"content":s.content,"layout_ticket":s.request.layout_ticket.duplicate(true)}

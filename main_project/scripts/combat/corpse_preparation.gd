extends RefCounted
## Retained COMBAT death association, never a possession store. Each bounded
## resume performs outstanding owner work only; inspections are side-effect free.
const Data = preload("res://scripts/data/corpses.gd")
const Lift = preload("res://scripts/move/moving_remains.gd")
var _attached := {} # Member -> actors in this visit only.
var _support_owner: WeakRef
signal repositioned(actor: String, corpse: String, position: Vector3)
signal remains_released(actor: String, corpse: String)
var _core: WeakRef
var _deaths := {} # actor -> current death until visit departure or session retirement
var _permit := {}
var _contexts := {}
var _busy := false
var _visuals: WeakRef
var _work_candidate: WeakRef
var _work_provider: WeakRef
var _work_scope := ""
var _quest: WeakRef
var parked := {}
# One alarm per pending reply, never per-frame polling. Manual recovery
# after timeout gets a synchronous decision, never a renewed wait.
const WAIT_SECONDS := 5.0
const QUEST_PHASES := ["first-injury","killed","original-items"]

static func supports_quest_work(work: Array) -> bool:
	var last := -1
	for phase in work:
		var index := QUEST_PHASES.find(phase)
		if index<=last: return false
		last = index
	return true
var _alarms := {}
var probe := {}
var faults := {} # Failure-only DEV seam; cannot authorize work.
var persistence: RefCounted
signal changed(fact: Dictionary)
var utility_revision := 0
## Live false->ready transition only. Native hydration never emits a death cue.
signal remains_ready(fact: Dictionary)
func _init(core: RefCounted) -> void:
	_core = weakref(core)
	persistence = preload("res://scripts/combat/corpse_persistence.gd").new(self)
func failure(kind: String) -> Dictionary: return {"ok":false,"kind":kind}
func capture(owner: RefCounted, fact: Dictionary, source: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.enemies or fact.session != core.snapshot().session or not core.actors.death_fact_current(fact.session,fact.actor,fact.event): return failure("unconfirmed_or_stale")
	if _deaths.has(fact.actor): return projection(fact.session,fact.actor) if _deaths[fact.actor].event == fact.event else failure("death_conflict")
	var identity := "corpse-"+JSON.stringify([fact.session,fact.actor,fact.event]).sha256_text()
	var s := {"session":fact.session,"actor":fact.actor,"event":fact.event.duplicate(true),"corpse":identity,"source":source.duplicate(true),"state":"death-confirmed","reason":"","container":{},"placement":{},"work":{},"cleanup":{},"transfers":{},"requests":{},"ready":false,"empty":false,"revision":1,"presentation":{},"late":{}}
	_contexts[fact.actor] = fact.actor; _contexts[identity] = fact.actor
	_deaths[fact.actor] = s # Association is retained before any owner/cosmetic work.
	var read: Dictionary = core.items.definitions.query(Data.DOMAIN,"profiles",source.get("policy",""))
	if read.ok:
		s.policy = read.record.value.duplicate(true)
		s.policy_identity = read.record.identity.duplicate(true)
		var move: Object = core.enemies.placement
		if move is Node and move.has_method("capture_death"):
			var landing := Lift.capture(move,s)
			if not landing.is_empty():
				s.landing = landing
				var placed: Dictionary = move.place_corpse(self,s)
				if placed.ok:
					s.placement = placed
					bind_support(s)
	else: s.reason = "required-death-policy"
	if core.enemies.quest.bound(s.actor):
		s.quest = core.quests.deaths.capture(self,s,core.enemies.quest.actors[s.actor])
		s.required = QUEST_PHASES
	call_deferred("resume",fact.session,fact.actor)
	return projection(fact.session,fact.actor)

func bind_support(s: Dictionary) -> void:
	if not Lift.attached(s.placement) or not is_same(_deaths.get(s.actor),s): return
	var loc: Node = _core.get_ref().enemies.placement.assembly.mechanism_owner(s.source.layout_ticket)
	var key: String = s.placement.support.member
	if not _attached.has(key): _attached[key] = {}
	_attached[key][s.actor] = true
	if not loc.support_moved.is_connected(_follow_support):
		_support_owner = weakref(loc)
		loc.support_moved.connect(_follow_support)
	s.erase("landing")

func _follow_support(loc: Node, key: String) -> void:
	if not _attached.has(key) or _support_owner.get_ref() != loc: return
	# Attachment identities are immutable and individually qualified on bind.
	# Attest the member once for this committed transform, even in a pile.
	var live := {}
	for actor: String in _attached[key]:
		var s: Dictionary = _deaths[actor]
		if live.is_empty():
			live = loc.corpse_frame(s.source.layout_ticket,s.placement.support)
			if live.is_empty(): return
		Lift.project(s.placement,live.pose)
		utility_revision += 1
		repositioned.emit(actor,s.corpse,preload("res://scripts/save/native_context.gd").unpack(s.placement.position))

func support_current(s: Dictionary) -> bool:
	if not Lift.attached(s.placement): return true
	var frame := Lift.frame(_core.get_ref().enemies.placement.assembly,s.source.layout_ticket,s.placement.support)
	return not frame.is_empty() and Lift.position(s.placement,frame.pose).distance_to(preload("res://scripts/save/native_context.gd").unpack(s.placement.position)) <= 0.0001

func current(scope: String, actor: String) -> bool:
	var core: RefCounted = _core.get_ref()
	return core != null and scope == core.snapshot().session and _deaths.has(actor) and _deaths[actor].session == scope and core.actors.death_fact_current(scope,actor,_deaths[actor].event)
func projection(scope: String, actor: String) -> Dictionary:
	if not current(scope,actor): return failure("stale_death")
	return {"ok":true}.merged(_deaths[actor].duplicate(true))
func roster(scope: String) -> Array:
	var result: Array = []
	for actor in _deaths:
		if current(scope,actor): result.append(projection(scope,actor))
	return result
func _pending(s: Dictionary, reason: String, failed := true, detail := "") -> Dictionary:
	var reason_changed: bool = s.reason != reason
	s.state = "failed-with-recovery" if failed else "pending-required-work"
	s.reason = reason; s.revision += 1
	var result := projection(s.session,s.actor)
	if reason_changed: _core.get_ref().diagnostic.emit("Remains preparation for "+s.actor+": "+reason+("; "+detail if not detail.is_empty() else ""))
	changed.emit(result)
	return result.merged({"ok":false},true)
func _request(s: Dictionary, stage: String, fields: Dictionary) -> Dictionary:
	if not s.requests.has(stage): s.requests[stage] = {"session":s.session,"context":s.actor,"request":"death-"+JSON.stringify([s.corpse,stage]).sha256_text()}.merged(fields,true)
	return s.requests[stage].duplicate(true)
func item_permitted(scope: String, r: Dictionary) -> bool:
	if _permit.is_empty() or _permit.session != scope or not current(scope,_permit.actor): return false
	var copy := r.duplicate(true)
	if copy.get("context") not in [_permit.actor,_deaths[_permit.actor].corpse]: return false
	copy.context = _permit.request.context
	return copy == _permit.request
func transition_permitted(r: Dictionary) -> bool:
	if _permit.is_empty() or r.get("actor") != _permit.actor or not current(r.get("session",""),r.get("actor","")): return false
	var core: RefCounted = _core.get_ref()
	return r.get("action") == "unequip" and r.get("operation") == core.items.operation_key(core.enemies,_permit.request) and r.get("incoming",{}).is_empty() and r.get("removal",[]).is_empty() and r.get("powers",{}).is_empty()
func collection_permitted(r: Dictionary) -> bool:
	return not _permit.is_empty() and r.get("operation") == _permit.request.request and r.get("action") == _permit.request.action and current(r.get("session",""),_permit.actor) and r.get("collection",{}).get("owner") in [_permit.actor,_deaths[_permit.actor].corpse]
func _item(s: Dictionary, stage: String, fields: Dictionary, equipment := false) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var r := _request(s,stage,fields)
	_permit = {"session":s.session,"actor":s.actor,"request":r}
	var result: Dictionary = core.items.equipment.execute(core.enemies,r) if equipment else core.items.collections.execute(core.enemies,r)
	_permit.clear()
	return result
func resume(scope: String, actor: String) -> Dictionary:
	if _busy: return failure("busy")
	if not current(scope,actor): return failure("stale_death")
	var s: Dictionary = _deaths[actor]
	if s.ready or _alarms.has(actor): return projection(scope,actor)
	_busy = true
	var started := Time.get_ticks_usec() if not probe.is_empty() else 0
	var result := _advance(s)
	if started>0 and probe.get("calls",[]).size()<32:
		probe.calls.append([s.actor,s.state,Time.get_ticks_usec()-started])
	_busy = false
	return result

func pending_preparations(scope: String) -> Array:
	var pending: Array = []
	for actor in _deaths:
		if current(scope,actor) and not _deaths[actor].ready: pending.append(actor)
	return pending

## A freshly confirmed death is scheduled for normal deferred preparation.
## Only an actual failed/blocked attempt belongs in the recovery UI. SAVE still
## uses pending_preparations and rejects every unfinished preparation.
func recovery_preparations(scope: String) -> Array:
	var pending: Array = []
	for actor in _deaths:
		if current(scope,actor) and not _deaths[actor].ready and _deaths[actor].state=="failed-with-recovery": pending.append(actor)
	return pending

func retry_preparations(scope: String, expected := {}) -> Dictionary:
	if scope != _core.get_ref().snapshot().session or _busy: return failure("stale_or_busy")
	if not expected.is_empty():
		var s: Dictionary = _deaths.get(expected.get("actor"),{})
		if s.is_empty() or s.corpse!=expected.get("corpse") or s.revision!=expected.get("revision") or s.state!="failed-with-recovery": return failure("obsolete_retry")
	for actor: String in recovery_preparations(scope):
		if not expected.is_empty() and actor!=expected.actor: continue
		var retried := resume(scope,actor)
		if not retried.get("ready",false): return retried.merged({"ok":false},true)
	return {"ok":true}

func _advance(s: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not s.has("policy"): return _pending(s,"required-death-policy")
	if s.placement.is_empty():
		var placed: Dictionary = core.enemies.placement.place_corpse(self,s)
		if not placed.ok: return _pending(s,placed.kind,true,placed.get("reason",""))
		s.placement = placed.duplicate(true)
		bind_support(s)
	s.state = "prepared"
	var resident: Dictionary = core.enemies._residents.get(core.enemies._actors.get(s.actor,""),{})
	var summoned: bool = not resident.is_empty() and resident.request.context==core.enemies.Ambient.CONTEXT and resident.request.slot in core.enemies.ambient.summons.SLOTS
	for obligation: String in ([] if s.has("quest") or summoned else s.policy.work):
		if s.work.has(obligation): continue
		if _work_provider == null or _work_scope != s.session or _work_provider.get_ref() == null: return _pending(s,"required-death-work-provider")
		var packet := {"session":s.session,"actor":s.actor,"corpse":s.corpse,"event":s.event.duplicate(true),"phase":obligation}
		var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
		OS.add_logger(monitor)
		var ack: Variant = _work_provider.get_ref().corpse_work(packet.duplicate(true))
		var committed: Variant = false
		if ack is Dictionary and ack.get("ok")==true and ack.get("request")==packet and ack.get("receipt") is Dictionary:
			committed = _work_provider.get_ref().corpse_committed(packet.duplicate(true),ack.receipt.duplicate(true))
		OS.remove_logger(monitor)
		if not monitor.errors.is_empty() or not core._plain_data(ack,true): return _pending(s,"malformed-death-work")
		if not current(s.session,s.actor): return failure("stale_death")
		if not committed is bool or not committed or ack.receipt.is_empty(): return _pending(s,"required-work-"+obligation)
		s.work[obligation] = true # Only the outstanding suffix needs this cursor.
	var bound: Dictionary = core.items.bind_corpse_destination(core.enemies,s.session,s.actor,s.corpse)
	if not bound.ok: return _pending(s,bound.kind)
	if s.container.is_empty():
		var created := _item(s,"container",{"context":s.corpse,"action":"create","name":s.corpse})
		if not created.ok: return _pending(s,created.kind)
		s.container = created.collection.id.duplicate(true)
		core.items.collections.release_delivery(core.enemies,s.requests.container)
		s.requests.erase("container")
	if s.has("quest"):
		var answer := _quest_work(s)
		if not answer.is_empty(): return answer
	if not s.source.inventory.is_empty():
		var context := {"session":s.session,"context":s.actor,"actor":s.actor,"layout":s.source.layout,"inventory":s.source.inventory}
		if s.source.layout != "none":
			# Retained requests are retried even after their binding commitment.
			for stage: String in s.requests.keys():
				if stage.begins_with("unequip-") and not s.cleanup.has(stage):
					var retried := _item(s,stage,{},true)
					if not retried.ok: return _pending(s,retried.kind)
					s.cleanup[stage] = retried
			var arrangement: Dictionary = core.items.equipment.projection(core.enemies,context)
			if not arrangement.ok: return _pending(s,arrangement.kind)
			for slot: Dictionary in arrangement.items.values():
				var item: Dictionary = core.items.inspect(s.session,slot.id)
				if not item.ok: return _pending(s,item.kind)
				var stage := "unequip-"+JSON.stringify(slot.id).sha256_text()
				var removed := _item(s,stage,context.merged({"action":"unequip","id":slot.id,"item_revision":item.record.revision,"equipment_revision":arrangement.revision,"slot":"","displace":false}),true)
				if not removed.ok: return _pending(s,removed.kind)
				s.cleanup[stage] = removed.duplicate(true)
				arrangement = core.items.equipment.projection(core.enemies,context)
				if faults.get("after_cleanup",false): return _pending(s,"controlled-after-cleanup")
		if summoned and not core.items.utility.retire_summon_gear(self,s): return _pending(s,"summon-equipment")
		var inventory: Dictionary = core.items.collections.projection(core.enemies,{"session":s.session,"context":s.actor},s.source.inventory)
		if not inventory.ok: return _pending(s,inventory.kind)
		for item: Dictionary in inventory.entries:
			var stage := "transfer-"+JSON.stringify(item.id).sha256_text()
			var moved := _item(s,stage,{"action":"transfer","id":item.id,"quantity":item.quantity,"destination":s.container,"mode":"no_stack"})
			if not moved.ok: return _pending(s,moved.kind)
			s.transfers[stage] = moved.duplicate(true)
			core.items.collections.release_delivery(core.enemies,s.requests[stage])
			s.requests.erase(stage)
			s.transfers.erase(stage)
			if faults.get("after_transfer",false): return _pending(s,"controlled-after-transfer")
	var final_placement: Dictionary = core.enemies.placement.place_corpse(self,s)
	if not final_placement.ok: return _pending(s,final_placement.kind,true,final_placement.get("reason",""))
	s.placement = final_placement.duplicate(true)
	if faults.get("before_ready",false): return _pending(s,"controlled-before-ready")
	var contents: Dictionary = core.items.collections.projection(core.enemies,{"session":s.session,"context":s.corpse},s.container)
	if not contents.ok: return _pending(s,contents.kind)
	s.empty = contents.entries.is_empty()
	s.ready = true; s.state = "ready"; s.reason = ""; s.revision += 1
	utility_revision += 1
	# These were only continuation decisions. Actual current equipment/custody
	# and the ready association now prove the resulting state.
	for stage: String in s.cleanup:
		core.items.equipment.release_delivery(core.enemies,s.requests[stage])
	s.cleanup.clear(); s.transfers.clear(); s.requests.clear(); s.work.clear()
	if s.has("quest"):
		core.quests._wake(s.quest.key[0])
		s.erase("quest")
		s.erase("required")
		s.erase("waited")
	changed.emit(projection(s.session,s.actor))
	if current(s.session,s.actor): remains_ready.emit(projection(s.session,s.actor))
	return projection(s.session,s.actor)
## Only a composed explicitly labelled QUEST participant may submit work. No
## script interpreter or general callback permission is implied by this seam.
func quest_provider(r: RefCounted, scope: String) -> bool:
	return scope==_work_scope and _quest!=null and _quest.get_ref()==r and r==_core.get_ref().quests

func _quest_work(s: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not quest_provider(c.quests,s.session) or s.quest.is_empty(): return _pending(s,"missing-quest-provider")
	# Preserve authored phase order. Unsupported phases fail closed.
	if not supports_quest_work(s.policy.work): return _pending(s,"unsupported-death-work")
	var provider: RefCounted = c.quests.deaths
	for phase: String in s.required:
		if s.work.has(phase): continue
		var p: Dictionary = s.quest.merged({"phase":phase,"revision":s.revision})
		var fault: String = faults.get(s.actor,{}).get(phase,"")
		if fault=="failed": return _pending(s,"quest-refused")
		var ack: Dictionary = {"status":"pending","request":p} if fault=="pending" else provider.submit(self,p.duplicate(true))
		if not current(s.session,s.actor): return failure("stale_death")
		if ack=={"status":"pending","request":p}:
			if s.get("waited",false): return _pending(s,"quest-timeout")
			s.waited = true
			var timer: SceneTreeTimer = Engine.get_main_loop().create_timer(faults.get("wait_seconds",WAIT_SECONDS),true,false,true)
			_alarms[s.actor] = timer
			timer.timeout.connect(_timeout.bind(s.session,s.actor,s.corpse,timer.get_instance_id()),CONNECT_ONE_SHOT)
			if fault!="pending": call_deferred("wake",provider,s.session,s.actor,s.corpse,s.revision+1)
			return _pending(s,"awaiting-quest",false)
		if fault=="lost": return _pending(s,"quest-reply-lost")
		if fault=="stale" and ack.has("request"): ack.request.revision -= 1
		if not provider.acknowledged(self,p,ack): return _pending(s,"invalid-quest-"+phase)
		s.work[phase] = true
	return {}

func wake(provider: RefCounted, scope: String, actor: String, corpse: String, revision: int) -> bool:
	if not current(scope,actor) or provider!=_core.get_ref().quests.deaths or not _alarms.has(actor) or _busy: return false
	var s: Dictionary = _deaths[actor]
	if s.revision!=revision or s.corpse!=corpse or s.ready: return false
	_alarms.erase(actor)
	resume(scope,actor)
	return true

func _timeout(scope: String, actor: String, corpse: String, alarm: int) -> void:
	if not current(scope,actor) or not _alarms.has(actor) or _alarms[actor].get_instance_id()!=alarm: return
	var s: Dictionary = _deaths[actor]
	if s.corpse!=corpse or s.ready: return
	_alarms.erase(actor)
	_pending(s,"quest-timeout")

func association(actor: String) -> Dictionary:
	var s: Dictionary = _deaths.get(actor,parked.get(actor,{}))
	if s.is_empty(): return {}
	return {"session":s.session,"actor":actor,"event":s.event.duplicate(),"corpse":s.corpse,"ready":s.ready,"container":s.container.duplicate(),"work":s.work.duplicate()}

func bind_work(owner: Object, scope: String) -> bool:
	var core: RefCounted = _core.get_ref()
	if _work_candidate == null or owner != _work_candidate.get_ref() or scope != core.snapshot().session or not owner.has_method("corpse_work"): return false
	_work_provider = weakref(owner); _work_scope = scope
	return true
func intake_route(owner: Object, scope: String, actor: String, grant: String, kind: String) -> Dictionary:
	if _work_provider == null or owner != _work_provider.get_ref() or not current(scope,actor) or not Data.E.IDs.valid_id(grant): return failure("unauthorized_grant")
	if kind not in ["original","late"]: return failure("projectile_or_grant_provider_unavailable")
	var s: Dictionary = _deaths[actor]
	if (kind == "original" and s.ready) or (kind == "late" and not s.ready): return failure("grant_phase_conflict")
	# Routing does not manufacture items. QUEST must authorize actual ITEM intake
	# and deliver its receipt before acknowledging original required work.
	var route := {"session":scope,"actor":actor,"corpse":s.corpse,"grant":grant,"kind":kind,"container":s.container.duplicate(true),"intake_available":false,"reason":"required-QUEST-ITEM-intake-provider"}
	return route
func access(scope: String, actor: String) -> Dictionary:
	if not current(scope,actor): return failure("stale_death")
	if not _deaths[actor].ready: return failure("remains-not-ready")
	var s: Dictionary = _deaths[actor]
	if not support_current(s): return failure("corpse_support_changed")
	return {"ok":true,"corpse":s.corpse,"container":s.container.duplicate(true),"revision":s.revision}
func target_status(scope: String, actor: String) -> Dictionary:
	if not current(scope,actor): return failure("stale_death")
	var s: Dictionary = _deaths[actor]
	# Point revalidation never copies item receipts or death-work histories.
	if not support_current(s): return failure("corpse_support_changed")
	return {"ok":true,"corpse":s.corpse,"position":s.placement.get("position",[]).duplicate(),"ready":s.ready,"revision":s.revision}
## Empty feedback retires the click response, not the target or its custody.
## Scoped to the current empty state so a subsequent deposit re-enables it.
func empty_dismissed(scope: String, actor: String) -> bool:
	if not current(scope,actor): return false
	var s: Dictionary = _deaths[actor]
	return s.empty and s.presentation.get("empty_dismissed",false)

func report_empty(owner: Object, scope: String, actor: String) -> bool:
	var core: RefCounted = _core.get_ref()
	if core == null or owner != core.interactions or core._save_capture or not current(scope,actor): return false
	var s: Dictionary = _deaths[actor]
	if not s.ready or not s.empty or s.presentation.get("empty_dismissed",false): return false
	s.presentation.empty_dismissed = true
	return true

func contents_changed(owner: RefCounted, actor: String) -> void:
	var c: RefCounted = _core.get_ref()
	var s: Dictionary = _deaths.get(actor,parked.get(actor,{}))
	if owner!=c.items.quest or s.is_empty() or not s.ready: return
	s.empty = c.items.collections._members[c.items._id_key(s.container)].is_empty()
	s.presentation.erase("empty_dismissed")
	s.revision += 1
	if parked.has(actor): return
	utility_revision += 1
	changed.emit(projection(s.session,actor))

func refresh_empty(scope: String, actor: String) -> void:
	if not current(scope,actor) or not _deaths[actor].ready: return
	var s: Dictionary = _deaths[actor]
	var core: RefCounted = _core.get_ref()
	var count: Dictionary = core.items.collections.entry_count(core.enemies,{"session":scope,"context":s.corpse},s.container)
	if not count.ok: return
	var empty: bool = count.count == 0
	if empty == s.empty: return
	s.presentation.erase("empty_dismissed")
	utility_revision += 1
	s.empty = empty; s.revision += 1; changed.emit(projection(scope,actor))
func attach_visuals(owner: Object) -> bool:
	if _visuals != null and _visuals.get_ref() != null and _visuals.get_ref() != owner: return false
	_visuals = weakref(owner)
	return true
func claim_finalized_text(owner: Object, scope: String, actor: String) -> bool:
	if _core.get_ref()._save_capture or _visuals == null or _visuals.get_ref() != owner or not current(scope,actor) or not _deaths[actor].ready: return false
	var s: Dictionary = _deaths[actor]
	if s.presentation.get("finalized_text_observed",false): return false
	s.presentation.finalized_text_observed = true
	return true
func save_status(scope: String) -> Dictionary:
	for s: Dictionary in _deaths.values():
		if s.session == scope: return failure("unsupported-corpse-NPC-equipment-multi-owner-restore")
	return {"ok":true}
func depart_visit(owner: RefCounted, scope: String) -> void:
	var c: RefCounted = _core.get_ref()
	if owner != c.enemies or scope != c.snapshot().session or not c.crossing_current(c.world.visit.ticket()): return
	_release_deaths(scope,true)

func can_park(owner: RefCounted, actor: String) -> bool:
	var c: RefCounted = _core.get_ref()
	var s: Dictionary = _deaths.get(actor,{})
	if owner!=c.enemies or not s.get("ready",false) or not s.late.is_empty() or not current(s.session,actor) or not support_current(s): return false
	var read: Dictionary = c.items.collections.contents_summary(s.session,s.container)
	return read.ok and read.owner==s.corpse and read.context==s.corpse and not s.has("quest")

## Preserve shape, sole and the original bounded drop. A lift may be at
## a different height this visit. Only the same member, definition and
## source record can carry the old local point. MOVE still checks contact.
func return_placement(s: Dictionary, ticket: Dictionary) -> Dictionary:
	var p: Dictionary = s.placement.duplicate(true)
	p.layout_ticket = ticket.duplicate(true)
	if not Lift.attached(p): return p
	var assembly: Node = _core.get_ref().enemies.placement.assembly
	var loc: Node = assembly.mechanism_owner(ticket)
	if not is_instance_valid(loc): return {}
	p.support.ticket = ticket.duplicate(true)
	p.support.visit = loc.visit()
	var frame := Lift.frame(assembly,ticket,p.support)
	if frame.is_empty(): return {}
	Lift.project(p,frame.pose)
	return p

func reattach(owner: RefCounted, actor: String, ticket: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	var s: Dictionary = parked.get(actor,{})
	if owner!=c.enemies.quest or s.is_empty() or ticket!=c.world._ticket or s.source.layout_ticket.request.layout!=ticket.request.layout or not c.actors.death_fact_current(s.session,actor,s.event): return false
	var previous: Dictionary = s.source.layout_ticket
	var saved: Dictionary = s.placement
	s.source.layout_ticket = ticket.duplicate(true)
	s.placement = return_placement(s,ticket)
	if s.placement.is_empty():
		s.source.layout_ticket = previous
		s.placement = saved
		return false
	_deaths[actor] = s
	var checked: Dictionary = c.enemies.placement.validate_remains(self,s)
	if not checked.ok:
		s.source.layout_ticket = previous
		s.placement = saved
		_deaths.erase(actor)
		return false
	s.placement.merge(checked,true)
	s.revision += 1
	parked.erase(actor)
	_contexts[actor] = actor
	_contexts[s.corpse] = actor
	utility_revision += 1
	return true

func _release_deaths(scope: String, leaving := false) -> void:
	if _support_owner != null:
		var loc: Node = _support_owner.get_ref()
		if is_instance_valid(loc) and loc.support_moved.is_connected(_follow_support): loc.support_moved.disconnect(_follow_support)
		_support_owner = null
	_attached.clear()
	for actor: String in _deaths.keys():
		var death: Dictionary = _deaths[actor]
		if death.session != scope: continue
		if leaving and _core.get_ref().enemies.quest.parked.has(actor):
			parked[actor] = death
		_deaths.erase(actor)
		remains_released.emit(actor,death.corpse)
	_contexts.clear()
	_permit.clear()
func retire_scope(scope: String) -> void:
	_release_deaths(scope)
	_work_candidate = null; _work_provider = null; _work_scope = ""
	_quest = null
	parked.clear()
	_alarms.clear()
	probe.clear()

func read_context(scope: String, context: String) -> bool:
	return _contexts.has(context) and current(scope,_contexts[context])
## Rendering never copies per-unit receipts, work history or inventory records.
func presentation_roster(scope: String) -> Array:
	var result: Array = []
	for s: Dictionary in _deaths.values():
		if not current(scope,s.actor) or not s.has("policy"): continue
		result.append({"session":scope,"actor":s.actor,"corpse":s.corpse,"ready":s.ready,"empty":s.empty,"state":s.state,"revision":s.revision,"placement":s.placement.duplicate(true),"policy":s.policy.duplicate(true),"source":{"layout_ticket":s.source.layout_ticket.duplicate(true),"gender":s.source.get("gender",""),"variant":s.source.get("variant","")}})
	return result

## Minimal current detector metadata, independent of loot access/appearance.
func utility_subjects(scope: String, ticket: Dictionary) -> Dictionary:
	var result := []
	for s: Dictionary in _deaths.values():
		if not current(scope,s.actor) or not s.ready or s.source.layout_ticket != ticket: continue
		if not support_current(s): return failure("corpse_support_changed")
		var read: Dictionary = _core.get_ref().items.collections.contents_summary(scope,s.container)
		if not read.ok: return read
		if int(read.count) == 0: continue
		var p: Array = s.placement.position
		result.append({"id":s.corpse,"kind":"corpse","position":Vector3(p[0],p[1],p[2])+_core.get_ref().world.spatial.translation,"treasure":true})
	# Hydration can enumerate deaths differently from live confirmation.
	# Order only the admitted projection. Never rearrange owner work.
	if result.size() > 1:
		result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id)
	return {"ok":true,"subjects":result}

func bind_services(owner: RefCounted,scope: String,services: Array,runtime: RefCounted) -> Dictionary:
	if owner!=_core.get_ref() or scope.is_empty() or scope!=owner.snapshot().session or runtime!=owner.quests: return failure("foreign-quest-provider")
	_work_candidate = null
	for service: Dictionary in services:
		if not service.has("corpse_work"): continue
		if _work_candidate != null or service.owner != "QUEST" or service.lifetime != "session" or service.get("ready") != true or service.corpse_work != {"contract":"corpse-work-v1","controlled":true} or not service.provider.has_method("corpse_work") or not service.provider.has_method("corpse_committed"): return failure("required-corpse-work-contract")
		_work_candidate = weakref(service.provider)
	_work_scope = scope
	_quest = weakref(runtime)
	return {"ok":true}

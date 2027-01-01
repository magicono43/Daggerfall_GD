extends RefCounted
## One immediate drink. Only the selected unit can resume an interrupted
## application. MAGIC's receiver owns the per-effect cursor until ITEM consumes it.
const Alchemy = preload("res://scripts/data/alchemy.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _work := {}
var _busy := false

func retire(scope: String) -> void:
	if _work.get("unit",{}).get("session") == scope: _finish()

func _finish() -> void:
	var recovery: Dictionary = _work.get("recovery",{})
	_work.clear()
	if not recovery.is_empty() and recovery.gates.get_ref() != null:
		recovery.gates.get_ref().release(recovery.token,"potion-recovery")

func capture_ready() -> bool:
	return not _busy and _work.is_empty()

func payload_current(payload: Dictionary) -> bool:
	return _busy and _work.has("payload") and is_same(_work.payload,payload)

func dose_current(work: Dictionary) -> bool:
	return _busy and _work.has("dose") and is_same(_work.dose,work)

static func _unit(target: Dictionary) -> Dictionary:
	var unit := {}
	for key in ["session","actor","context","inventory","id","item_revision","quantity"]:
		unit[key] = target.get(key)
	return unit

func spending(target: Dictionary) -> bool:
	return _busy and _work.get("delivered",false) and is_same(target,_work.unit)

func reserved(id: Dictionary) -> bool:
	return _work.get("unit",{}).get("id") == id

func pending_pile(id: String) -> bool:
	return _work.get("source",{}).get("id") == id

func remote_pending(scope: String) -> bool:
	return not _busy and _work.get("unit",{}).get("session") == scope and not _work.get("source",{}).is_empty()

## Once committed, recovery finishes this receiver ticket even if Back or a
## property callback revoked the pane. No new selection, lease or dose.
func resume_remote(core: RefCounted, scope: String) -> Dictionary:
	if core.health_effects.potions != self or scope != core.gates.session or not remote_pending(scope) or core.busy() or core._save_capture:
		return fail("No pending remote drink.")
	var unit: Dictionary = _work.unit
	var live: Dictionary = core.items.inspect(scope,unit.id)
	if not live.ok or live.record.revision != unit.item_revision or live.record.custody.container != unit.inventory or live.record.quantity != unit.quantity:
		return fail("The committed dose is unavailable.")
	_busy = true
	var result: Dictionary = _deliver(core)
	_busy = false
	return result

func retry_current(target: Dictionary) -> bool:
	return not _busy and _work.get("unit") == _unit(target)

static func fail(reason: String, kind := "drink_rejected") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

static func drink(core: RefCounted, owner: Object, target: Dictionary, record: Dictionary) -> Dictionary:
	var authority: RefCounted = core.health_effects.potions
	return authority._drink(core,owner,target,record)

func pending_notice() -> Dictionary:
	if not _work.get("source",{}).is_empty(): return fail("Finish drinking in the Pause menu.","remote_pending")
	if _work.has("dose"): return fail("Use the same dose in your inventory to finish.","dose_pending")
	return fail("Use the same potion to finish drinking.","drink_pending")

func _drink(core: RefCounted, owner: Object, target: Dictionary, record: Dictionary) -> Dictionary:
	if _busy or not core.items.use_current(owner,target): return fail("Finish the current item action first.","busy")
	if not _work.is_empty() and not retry_current(target): return pending_notice()
	var actor: String = core.player_actor
	var scope: String = core.snapshot().session
	var access: Dictionary = core.interactions.player_inventory_context(scope,actor)
	if not access.ok or access.requester.get_ref() != owner or target.get("actor") != actor or target.get("session") != scope:
		return fail("Select an available dose.")
	if record.kind == "drug" and (target.get("context") != access.context.context or target.get("inventory") != access.context.inventory):
		return fail("Take this potion before drinking it.","retrieve_before_use")
	var found: Dictionary = core.items.inspect(scope,target.id)
	if not found.ok or found.record != record or record.kind not in ["potion","drug"] or record.quantity < 1 or record.revision != target.item_revision or record.custody.get("container") != target.inventory or record.state.quest or not core.items.special_record(record):
		return fail("Select an available dose.")
	if not core.items.dose_allowed(record): return fail("Identify this item before using it.","unidentified")
	_busy = true
	var result: Variant = _continue(core,owner,target,record)
	# Back can release the menu pause while a receiver still has a pending
	# effect. Keep TIME out of that boundary, leaving both retry paths live.
	_hold(core,scope)
	_busy = false
	if not result is Dictionary or not result.get("ok",false):
		if not _work.is_empty(): return pending_notice()
		return fail("This dose cannot be used right now.")
	return result

func _hold(core: RefCounted, scope: String) -> void:
	if _work.is_empty() or _work.has("recovery"): return
	var token: int = core.gates.acquire("potion-recovery",scope,["simulation","save"])
	if _work.is_empty(): core.gates.release(token,"potion-recovery")
	else: _work.recovery = {"token":token,"gates":weakref(core.gates)}

func _continue(core: RefCounted, owner: Object, target: Dictionary, record: Dictionary) -> Dictionary:
	if record.kind == "drug": return _dose(core,owner,target,record)
	var receiver: RefCounted = core.health_effects
	if _work.is_empty():
		var prepared := _prepare(core,target,record)
		if not prepared.ok: return prepared
		_work = prepared.work
		var checked: Dictionary = receiver.delivery_prepare(_work.payload,_work.delivery)
		if not checked.ok:
			_work.clear()
			return checked
		_work.ticket = checked.ticket
		# A remote pane can disappear inside delivery. Hold through source cleanup.
		if target.get("remote",false):
			_hold(core,target.session)
			if _work.is_empty(): return fail("The session ended.")
		# Last access callbacks precede the pure unit and actor comparison.
		# Cancel a prepared ticket on rejection. Never cancel a running one.
		var access: Dictionary = core.items.potion_access(owner,target,record)
		var actor: Dictionary = core.actors.magic_context(target.session,target.actor,[])
		if not access.ok or not core.items.use_current(owner,target) or not actor.ok or not actor.living or receiver._fault("before_drink"):
			receiver.delivery_cancel(checked.ticket)
			_finish()
			return fail("The selected dose changed.")
		_work.source = access.source
	return _deliver(core)

func _deliver(core: RefCounted) -> Dictionary:
	var receiver: RefCounted = core.health_effects
	if not _work.get("applied",false):
		var result: Dictionary = receiver.delivery_commit(_work.ticket,_work.payload,_work.delivery)
		if not result.ok: return result
		if _work.is_empty(): return fail("The session ended.")
		_work.applied = true
	if not _work.delivered:
		var released: Dictionary = receiver.delivery_finish(_work.ticket)
		if not released.ok: return released
		_work.delivered = true
	if receiver._fault("before_retirement"): return fail("Dose retirement pending.")
	var spent: Dictionary = core.items.consume_use(self,_work.unit)
	if not spent.ok: return spent
	var source: Dictionary = _work.source
	var scope: String = _work.unit.session
	_work.erase("source")
	core.interactions.finish_drink(scope,source)
	_finish()
	return {"ok":true,"kind":"drank","committed":true,"quantity":1,"action":"drink","inventory":"stay","cue":349}

func _dose(core: RefCounted, owner: Object, target: Dictionary, record: Dictionary) -> Dictionary:
	if _work.is_empty():
		var boundary: Dictionary = core.provider.magic_actor_boundary({"session":target.session,"actor":target.actor})
		if not boundary.ok: return boundary
		var prepared: Dictionary = core.conditions.prepare_dose(target,record)
		if not prepared.ok: return prepared
		if not core.items.use_current(owner,target) or core.items.inspect(target.session,target.id).get("record") != record:
			return fail("The selected dose changed.")
		_work = {"unit":_unit(target).duplicate(true),"dose":prepared.dose}
	if not _work.has("outcome"):
		var result: Dictionary = core.conditions.apply_dose(self,_work.dose)
		if not result.ok: return result
		_work.outcome = result.kind
	var spent: Dictionary = core.items.consume_use(owner,target)
	if not spent.ok: return spent
	_finish()
	return {"ok":true,"kind":"consumed","committed":true,"quantity":1,"action":"drug","inventory":"stay"}

func _prepare(core: RefCounted, target: Dictionary, record: Dictionary) -> Dictionary:
	var actor: String = target.actor
	var boundary: Dictionary = core.provider.magic_actor_boundary({"session":target.session,"actor":actor})
	if not boundary.ok: return boundary
	var context: Dictionary = core.actors.magic_context(target.session,actor,[])
	if not context.ok or not context.living: return fail("A living drinker is required.")
	var read: Dictionary = core.items.definition(record.profile)
	if not read.ok: return read
	var spec: Dictionary = read.record.value.special
	var saved: Dictionary = record.state.contents
	if saved.version != spec.version or saved.recipe != spec.recipe or saved.payload != Alchemy._payload(spec):
		return fail("This bottle needs its original supported contents.")
	# The bottle supplies potency and settings. The current catalog can veto
	# an incompatible provider but cannot generate replacement settings.
	var dose: Dictionary = JSON.parse_string(saved.payload)
	var level: int = int(context.level) if dose.potency is String else int(dose.potency)
	var spell := {"target":"self","element":"magic","effects":[]}
	for component: Dictionary in dose.effects:
		var definition: Dictionary = core.magic.definitions.query("magic.definitions","catalog",component.effect)
		if not definition.ok or not Alchemy.incompatible_field(component,definition.record.value).is_empty():
			return fail("Unsupported potion contents.")
		spell.effects.append({"effect":component.effect,"variant":component.variant,"settings":component.settings})
	var terms: Dictionary = core.health_effects.compatibility(spell)
	if not terms.ok: return terms
	var defender: Dictionary = core.actors.magic_defender(target.session,actor,core.health_effects._policy)
	if not defender.ok: return defender
	var selection := {"entry":record.profile,"spell":record.profile,"settings":spell,"fingerprint":Hash.digest_plain(saved)}
	# Each typed ID and revision identifies one consumption boundary, including
	# distinct drinks from the same stack. No completed-use receipts survive.
	var bundle := "dose-"+Hash.digest_plain([record.id,record.revision])
	var payload := {"session":target.session,"cast":bundle,"caster":actor,"power":{"level":level},"controlled":false,
		"receiver":core.health_effects.ID,"selection":selection,"effect_rules":terms.fingerprint,
		"payment":{"cost":0,"debit":0},"potion":dose.defenses}
	var delivery := {"kind":"direct","mode":"self","origin":[],"targets":[actor]}
	return {"ok":true,"work":{"unit":_unit(target).duplicate(true),"payload":payload,"delivery":delivery,"delivered":false}}

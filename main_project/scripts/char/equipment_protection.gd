extends RefCounted
## CHAR projection owner; ITEM supplies checked source facts, never derived totals.
const Data = preload("res://scripts/data/equipment_protection.gd")
var _authority: WeakRef
var _actors := {}

func _init(authority: RefCounted) -> void:
	_authority = weakref(authority)

func commit(scope: String, actor: String, revision: int, sources: Dictionary, policy: Dictionary) -> Dictionary:
	var owner: RefCounted = _authority.get_ref()
	var view: Dictionary = owner.enemy_equipment_projection(owner._core.get_ref().items,scope,actor) if owner.enemy_construction_present(scope,actor) else owner.vital_projection(scope,actor)
	if not view.ok: return view
	# This internal continuation is called by the actual session ITEM coordinator.
	var equipment: RefCounted = owner._core.get_ref().items.equipment
	if not equipment.protection_commit_current(scope,actor,revision,sources,policy): return owner.fail("Current ITEM protection commitment required.","unauthorized")
	var totals := Data.compose(sources,policy)
	_actors[actor] = {"session":scope,"actor":actor,"revision":revision,"sources":sources.duplicate(true),"values":totals,"policy":policy.duplicate(true)}
	return {"ok":true}

func projection(scope: String, actor: String) -> Dictionary:
	var owner: RefCounted = _authority.get_ref()
	if owner.enemy_construction_present(scope,actor): return owner.fail("Enemy base armor is explicit NPC construction data; player protection policy is not an enemy defense mapping.","enemy_combat_mapping_pending")
	var view: Dictionary = owner.vital_projection(scope,actor)
	if not view.ok: return view
	var status: Dictionary = owner._core.get_ref().items.equipment.contribution_status(scope,actor)
	if not status.ok: return status
	if status.pending: return owner.fail("Equipment reconciliation pending.","recovery_required")
	if not _actors.has(actor):
		if status.item_count > 0: return owner.fail("No qualified equipment protection.","required_protection")
		var policy: Dictionary = owner._core.get_ref().items.equipment.definition("protection-policy")
		if not policy.ok: return policy
		return {"ok":true,"session":scope,"actor":actor,"revision":0,"sources":{},"policy":policy.value,"values":Data.compose({},policy.value)}
	if _actors[actor].session != scope: return owner.fail("Retired equipment protection.","stale_session")
	if _actors[actor].revision != status.revision: return owner.fail("Protection must match committed bindings.","required_protection")
	return {"ok":true}.merged(_actors[actor].duplicate(true))

func retire(actor: String) -> void:
	_actors.erase(actor)

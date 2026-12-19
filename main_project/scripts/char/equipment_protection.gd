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
	var mapped := _policy(scope,actor,policy)
	if not mapped.ok: return mapped
	policy = mapped.value
	if mapped.get("pending",false):
		# Equipment can commit before COMBAT joins the opening session.
		# Keep only its inputs until the first qualified defense read.
		_actors[actor] = {"session":scope,"actor":actor,"revision":revision,"sources":sources.duplicate(true),"policy":policy.duplicate(true)}
		return {"ok":true}
	var totals := Data.compose(sources,policy)
	_actors[actor] = {"session":scope,"actor":actor,"revision":revision,"sources":sources.duplicate(true),"values":totals,"policy":policy.duplicate(true)}
	return {"ok":true}

func projection(scope: String, actor: String) -> Dictionary:
	var owner: RefCounted = _authority.get_ref()
	if owner.enemy_construction_present(scope,actor) and not owner._core.get_ref().physical.available(): return owner.fail("Enemy defense mapping requires the qualified physical composition.","enemy_combat_mapping_pending")
	var view: Dictionary = owner.vital_projection(scope,actor)
	if not view.ok: return view
	var status: Dictionary = owner._core.get_ref().items.equipment.contribution_status(scope,actor)
	if not status.ok: return status
	if status.pending: return owner.fail("Equipment reconciliation pending.","recovery_required")
	if not _actors.has(actor):
		if status.item_count > 0: return owner.fail("No qualified equipment protection.","required_protection")
		var policy: Dictionary = owner._core.get_ref().items.equipment.definition("protection-policy")
		if not policy.ok: return policy
		var mapped := _policy(scope,actor,policy.value)
		if not mapped.ok: return mapped
		return {"ok":true,"session":scope,"actor":actor,"revision":0,"sources":{},"policy":mapped.value,"values":Data.compose({},mapped.value)}
	if _actors[actor].session != scope: return owner.fail("Retired equipment protection.","stale_session")
	if _actors[actor].revision != status.revision: return owner.fail("Protection must match committed bindings.","required_protection")
	var entry: Dictionary = _actors[actor]
	if not entry.has("values"):
		var mapped := _policy(scope,actor,entry.policy)
		if not mapped.ok: return mapped
		entry.policy = mapped.value
		entry.values = Data.compose(entry.sources,entry.policy)
	return {"ok":true}.merged(entry.duplicate(true))

func _policy(scope: String, actor: String, policy: Dictionary) -> Dictionary:
	var owner: RefCounted = _authority.get_ref()
	if not owner.enemy_construction_present(scope,actor): return {"ok":true,"value":policy}
	# COMBAT supplies the scale and composition once it is bound.
	if not owner._core.get_ref().physical.available(): return {"ok":true,"value":policy,"pending":true}
	var parameters: Dictionary = owner._core.get_ref().physical.armor_policy()
	var base: int = int(owner._actors.get(actor,owner._enemy_candidates[actor].entry).record.base_armor)*int(parameters.enemy_armor_scale)+int(parameters.enemy_armor_offset)
	if base < -1000000 or base > 1000000: return owner.fail("NPC mapped armor exceeds supported physical input.","unsupported_enemy_armor")
	var mapped := policy.duplicate(true)
	# DFU SetEnemyEquipment builds protection from ordinary armor first,
	# then caps each part at the monster or class unarmored value.
	if parameters.get("enemy_armor_mode") == "ceiling": mapped.enemy_ceiling = base
	else: mapped.base = base
	return {"ok":true,"value":mapped}

func retire(actor: String) -> void:
	_actors.erase(actor)

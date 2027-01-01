extends RefCounted
## Equipped references share ITEM possession/custody and collection commitment.
## The only callback after binding publication is retained participant delivery.
const Data = preload("res://scripts/data/item_equipment.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const TRANSITION := "equipment-transition-v1"
var _authority: WeakRef
var _actors := {} # actor -> committed reference arrangement and revision
var _receipts := {}
var _profiles := {} # Locked per-key DATA cache, never a whole catalog projection.
var _permit := {}
var _pending := {} # actor -> retained receipt key requiring participant recovery
var _protection_permit := {}

func _init(authority: RefCounted) -> void:
	_authority = weakref(authority)
func retire() -> void:
	_actors.clear()
	_receipts.clear()
	_profiles.clear()
	_permit.clear()
	_pending.clear()
	_protection_permit.clear()
func failure(kind: String, reason := "") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

func initialize_empty(owner: Object, ticket: Dictionary, view: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.fresh_entry_current(owner,ticket) or a._fresh_inventory.get("ticket") != ticket or not _actors.is_empty(): return failure("invalid_fresh_inventory")
	var checked := _context(owner,view)
	if not checked.ok: return checked
	_actors[view.actor] = {"revision":1,"items":{},"inventory":view.inventory.duplicate(true),"context":view.context,"layout":view.layout}
	return {"ok":true}

## Starting clothes take the ordinary transition path before COMBAT is bound.
func dress(owner: Object, ticket: Dictionary, view: Dictionary, id: Dictionary, slot: String) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if not a._core.get_ref().fresh_entry_current(owner,ticket) or a._fresh_inventory.get("ticket") != ticket or slot not in ["shirt","pants"]: return failure("invalid_fresh_inventory")
	var found: Dictionary = a.inspect(ticket.scope,id)
	if not found.ok or found.record.kind != "clothing": return failure("invalid_starting_clothing")
	var r := view.merged({"request":"starting-"+slot,"action":"equip","id":id,"slot":slot,
		"item_revision":found.record.revision,"equipment_revision":_actors[view.actor].revision,"displace":false})
	var result := execute(owner,r)
	if not result.ok: return result
	return release_delivery(owner,r)

## Rebuild only the disposable CHAR protection projection. Do not replay equip,
## powers, condition, callbacks, receipts or preparation clocks.
func restore_protection(owner: Object, packet: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.completion.participant_current(owner,packet,"derived") or not a.persistence.restore_ready(packet.ticket): return failure("unauthorized_restore")
	for actor in _actors:
		var state: Dictionary = _actors[actor]
		var r := {"session":packet.ticket.scope,"actor":actor,"layout":state.layout}
		if _has_powers(r,state): return failure("required_native_magic")
		var plan := _protection_plan(r,state,{},{})
		if not plan.ok: return plan
		_protection_permit = {"session":r.session,"actor":actor,"revision":state.revision,"sources":plan.sources,"policy":plan.policy}
		var committed: Dictionary = core.actors.protection.commit(r.session,actor,int(state.revision),plan.sources,plan.policy)
		_protection_permit.clear()
		if not committed.ok: return committed
	return {"ok":core.completion.attest(self,packet)}

func native_view(owner: Object, value: Dictionary, packet: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.completion.participant_current(owner,packet,"ui") or value.get("session") != packet.ticket.scope: return failure("unauthorized_restore_view")
	var binding: Dictionary = a._contexts.get(owner.get_instance_id(),{}).get("contexts",{}).get(value.get("context"),{})
	var state: Dictionary = _actors.get(value.get("actor"),{})
	if binding.get("equipment",{}).get("actor") != value.get("actor") or state.get("inventory") != value.get("inventory") or state.get("layout") != value.get("layout") or state.get("context") != value.get("context"): return failure("invalid_restore_inventory")
	return {"ok":true}
func request_claimed(key: String) -> bool:
	return _receipts.has(key)

## Visual-only ITEM edits need no protection refresh or equipment lifecycle.
## Reject while a transition/condition delivery still owns the source.
func cosmetic_current(record: Dictionary) -> bool:
	var a: RefCounted = _authority.get_ref()
	var key: String = a._id_key(record.id)
	for actor in _actors:
		if _actors[actor].items.has(key):
			return not _pending.has(actor) and not a.condition.pending(actor) and _actors[actor].items[key].id == record.id
	return false

## Explicit natural identity or an equipped weapon identity. Material/route choice
## remains RULE-012; this projection never substitutes after resolution failure.
func attack_sources(scope: String, actor: String) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if a._scope != scope or not a._core.get_ref().actors.vital_projection(scope,actor).ok: return failure("stale_session")
	if _pending.has(actor) or a.condition.pending(actor): return failure("required_recovery")
	var state: Dictionary = _actors.get(actor,{"revision":0,"items":{}})
	var sources: Array = [{"kind":"natural","actor":actor,"equipment_revision":state.revision}]
	var keys: Array = state.items.keys(); keys.sort()
	for key in keys:
		var slot: Dictionary = state.items[key]
		var read: Dictionary = a.inspect(scope,slot.id)
		if not read.ok: return read
		if read.record.kind != "weapon" or (read.record.state.summoned and a.utility.expired(read.record)): continue
		if read.record.condition <= 0: continue
		var weapon := {"kind":"weapon","id":slot.id.duplicate(true),"equipment_revision":state.revision}
		# NPC melee selects the first weapon. Keep natural at zero and use
		# the layout's hand, independent of allocation order or slot names.
		if sources.size() > 1:
			var layout: Dictionary = _profiles.get(state.layout,{})
			if layout.is_empty():
				var resolved := definition(state.layout)
				if not resolved.ok: return resolved
				layout = resolved.value
			if layout.slots[slot.slot].hand == "right":
				sources.insert(1,weapon)
				continue
		sources.append(weapon)
	return {"ok":true,"sources":sources,"revision":state.revision}
## An airborne source can be absent. Never address the newly equipped weapon.
## A still-equipped original uses its current condition revision for mutation.
func arrow_wear_source(scope: String, actor: String, source: Dictionary, captured: Dictionary) -> Dictionary:
	var live := combat_sources(scope,actor,source)
	if live.ok: return live
	if live.get("kind") not in ["stale_combat_equipment","captured_weapon_absent","combat_source_unusable"]: return live
	var a: RefCounted = _authority.get_ref()
	var state: Dictionary = _actors.get(actor,{})
	var original: Dictionary = a.inspect(scope,source.id)
	if original.ok and not state.is_empty() and original.record.condition > 0 and original.record.custody.get("container") == state.inventory and not a.utility.expired(original.record):
		return {"ok":true,"weapon":captured.merged({"revision":original.record.revision,"condition":original.record.condition,"equipment_revision":state.revision},true),"shield":{},"armor":{}}
	# Keep a nonempty weapon for defender RULE-016 eligibility, while marking
	# the original as unavailable for source-specific condition mutation.
	return {"ok":true,"weapon":captured.merged({"absent":true}),"shield":{},"armor":{}}
## NPC's declared bow capability addresses a real own-inventory bow. Its melee
## equipment remains available for a later exclusive tactical opportunity.
func npc_bow(scope: String, actor: String, policy: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var access: Dictionary = a.utility._access(actor)
	if scope != a._scope or actor == a._core.get_ref().player_actor: return failure("stale_npc_bow")
	if not access.ok: return access
	if not access.available: return {"ok":true,"available":false}
	var keys: Array = a.collections._members.get(a.collections._key(access.inventory),{}).keys(); keys.sort()
	for key: String in keys:
		var r: Dictionary = a._possessions[key]
		if r.kind != "weapon" or r.profile not in policy.bows or r.condition <= 0 or a.utility.expired(r): continue
		if r.state.quest or (r.state.enchanted and not a.enchantments.validate(r)): return failure("required_npc_bow_source_provider")
		return {"ok":true,"available":true,"source":{"kind":"weapon","id":r.id.duplicate(true),"actor":actor,"profile":r.profile,"material":r.material,"condition":r.condition,"role":"bow"},"weapon":{"id":r.id.duplicate(true),"revision":r.revision,"actor":actor,"condition":r.condition,"profile":r.profile,"material":r.material,"enchanted":r.state.enchanted,"equipment_revision":_actors.get(actor,{}).get("revision",0)}}
	return {"ok":true,"available":false}

## Actual source and defensive item facts for one combat component. This copies
## neither possessions nor history; ITEM remains the custody/condition authority.
func combat_sources(scope: String, actor: String, source: Dictionary, part := "") -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if scope != a._scope or not a._core.get_ref().physical.available() or not a._core.get_ref().actors.vital_projection(scope,actor).ok: return failure("stale_combat_equipment")
	if _pending.has(actor) or a.condition.pending(actor): return failure("equipment_recovery_required")
	var state: Dictionary = _actors.get(actor,{"revision":0,"items":{}})
	var weapon := {}; var shield := {}; var armor := {}
	# An offensive weapon query names the original possession. Read the
	# current slot and condition on every call, even within one attack.
	# Protection queries still need every item covering the requested part.
	var keys: Array
	if part.is_empty() and source.get("kind") == "weapon" and source.get("id") is Dictionary:
		var selected: String = a.collections._key(source.id)
		if not state.items.has(selected): return failure("captured_weapon_absent")
		keys = [selected]
	else:
		keys = state.items.keys(); keys.sort()
	for key in keys:
		var slot: Dictionary = state.items[key]
		var read: Dictionary = a.inspect(scope,slot.id)
		if not read.ok: return read
		var record: Dictionary = read.record
		if record.state.summoned and a.utility.expired(record): continue
		var facts := {"id":record.id.duplicate(true),"revision":record.revision,"actor":actor,"condition":record.condition,"profile":record.profile,"material":record.material,"enchanted":record.state.enchanted,"equipment_revision":state.revision}
		if source.get("kind") == "weapon" and source.get("id") == record.id:
			if slot.hand_role not in ["weapon","two-handed","bow"] or record.condition <= 0: return failure("combat_source_unusable")
			if record.state.has("coating") and slot.hand_role in ["weapon","two-handed"]:
				facts.coating = record.state.coating.duplicate(true)
				facts.slot = slot.slot
			weapon = facts
		if part.is_empty(): continue
		var mapping := _mapping({"layout":state.layout,"actor":actor},record)
		if not mapping.ok: return mapping
		var protection := definition(mapping.value.protection)
		if not protection.ok: return protection
		if part not in protection.value.coverage or mapping.value.durability != "durable" or record.condition <= 0: continue
		facts["coverage"] = protection.value.coverage.duplicate()
		if slot.hand_role == "shield":
			if not shield.is_empty(): return failure("ambiguous_combat_shield")
			shield = facts
		elif record.kind != "weapon":
			if not armor.is_empty(): return failure("ambiguous_combat_armor")
			armor = facts
	if source.get("kind") == "weapon" and weapon.is_empty(): return failure("captured_weapon_absent")
	return {"ok":true,"weapon":weapon,"shield":shield,"armor":armor,"revision":state.revision}

## Narrow player projection; hand occupancy and actual possession metadata are
## resolved inside ITEM. A shield remains equipped and contributes protection.
func player_hand_source(scope: String, actor: String, hand: String) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if hand not in ["left","right"] or not a._core.get_ref().player_combat.participates(scope,actor): return failure("unauthorized_player_source")
	if a._scope != scope or not a._core.get_ref().actors.vital_projection(scope,actor).ok: return failure("stale_session")
	if _pending.has(actor) or a.condition.pending(actor): return failure("required_recovery")
	var state: Dictionary = _actors.get(actor,{"revision":0,"items":{}})
	var natural := {"kind":"natural","actor":actor,"equipment_revision":state.revision,"hand":hand,"role":"natural","profile":"natural"}
	if state.items.is_empty(): return {"ok":true,"source":natural}
	var layout := definition(state.layout)
	if not layout.ok: return layout
	# Resolve only this hand. Do not sort/project every weapon or inspect unrelated
	# possessions for each high-frequency input/readiness point query.
	for slot: Dictionary in state.items.values():
		if layout.value.slots[slot.slot].hand != hand: continue
		if slot.hand_role not in ["weapon","two-handed","bow"]: return {"ok":true,"source":natural}
		var item: Dictionary = a.inspect(scope,slot.id)
		if not item.ok: return item
		if item.record.state.summoned and a.utility.expired(item.record): return failure("combat_source_unusable")
		if item.record.condition <= 0: return failure("broken_player_source")
		return {"ok":true,"source":{"kind":"weapon","id":slot.id.duplicate(true),"item_revision":item.record.revision,"equipment_revision":state.revision,"hand":hand,"role":slot.hand_role,"profile":item.record.profile,"condition":item.record.condition,"material":item.record.material}}
	return {"ok":true,"source":natural}

## Narrow art-only projection, captured separately from gameplay source facts.
func presentation_source(scope: String, actor: String, source: Dictionary) -> Dictionary:
	var value := source.duplicate(true)
	if source.get("kind") == "natural": return {"ok":true,"source":value}
	var selected := player_hand_source(scope,actor,source.get("hand","right"))
	if not selected.ok or selected.source.get("id") != source.get("id"): return failure("visual_source_changed")
	var inspected: Dictionary = _authority.get_ref().inspect(scope,source.get("id",{}))
	if not inspected.ok or inspected.record.profile != source.get("profile"): return failure("visual_source_changed")
	value["enchanted"] = inspected.record.state.enchanted
	var material: Dictionary = _authority.get_ref().definition(inspected.record.material)
	if not material.ok or material.record.value.kind != "material": return failure("required_visual_material")
	value["appearance"] = {"dye":inspected.record.dye,"default_dye":material.record.value.dye,"dye_adapter":inspected.record.visual.dye_adapter.duplicate(true)}
	return {"ok":true,"source":value}

func player_transition_sources(t: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	if not a._core.get_ref().player_combat.participates(t.get("session",""),t.get("actor","")): return failure("unauthorized_player_transition")
	var layout := definition(t.layout)
	if not layout.ok: return layout
	var result := {"ok":true,"left":{"outgoing":[],"incoming":[]},"right":{"outgoing":[],"incoming":[]}}
	for slot: Dictionary in t.outgoing:
		var hand: String = layout.value.slots[slot.slot].hand
		if hand == "none": continue
		var item: Dictionary = a.inspect(t.session,slot.id)
		if not item.ok: return item
		result[hand].outgoing.append("shield" if slot.hand_role == "shield" else item.record.profile)
	if not t.incoming.is_empty():
		var hand: String = layout.value.slots[t.placement.slot].hand
		if hand != "none": result[hand].incoming.append("shield" if t.hand_role == "shield" else t.incoming.profile)
	return result

func player_transition_source_changed(t: Dictionary, captured: Dictionary) -> Dictionary:
	if not _authority.get_ref()._core.get_ref().player_combat.participates(t.get("session",""),t.get("actor","")): return failure("unauthorized_player_transition")
	var hand: String = captured.hand
	if t.get("initial_hand_selection","unchanged") in ["left","right"] and t.initial_hand_selection != hand: return {"ok":true,"changed":true}
	if t.before.is_empty() and t.after.is_empty(): return {"ok":true,"changed":false}
	var state: Dictionary = _actors.get(t.actor,{})
	var layout := definition(t.get("layout",state.get("layout","")))
	if not layout.ok: return layout
	var tokens: Array = []
	for arrangement: Dictionary in [t.before,t.after]:
		var token := {"kind":"natural"}
		for slot: Dictionary in arrangement.values():
			if layout.value.slots[slot.slot].hand == hand and slot.hand_role in ["weapon","two-handed","bow"]:
				token = {"kind":"weapon","id":slot.id,"role":slot.hand_role}
		tokens.append(token)
	var changed: bool = tokens[0] != tokens[1]
	if captured.kind == "weapon" and t.get("source_changes",{}).has(_authority.get_ref().collections._key(captured.id)): changed = true
	return {"ok":true,"changed":changed}
func binding_valid(owner: Object, v: Variant) -> bool:
	return _binding_valid(owner,v,[])

# Native validation may already have inspected the same requester in this
# synchronous pass. A method list never substitutes for checking a binding.
func _binding_valid(owner: Object, v: Variant, declarations: Array[Dictionary]) -> bool:
	if not v is Dictionary or v.size() != 4+int(v.has("removal_providers"))+int(v.has("power_providers"))+int(v.has("property_provider"))+int(v.has("condition_providers"))+int(v.has("condition_participants")) or v.get("contract") != TRANSITION: return false
	if v.has("condition_participants") and not Data.keys(v.condition_participants,true): return false
	if v.has("condition_providers") and not _authority.get_ref().condition.binding_valid(owner,v.condition_providers): return false
	if v.has("removal_providers") and not Data.keys(v.removal_providers,true): return false
	if v.has("power_providers") and not Data.keys(v.power_providers,true): return false
	if v.has("property_provider") and not Data.Paths.valid_id(v.property_provider): return false
	for field in ["actor","layout","provider"]:
		if not Data.Paths.valid_id(v.get(field,"")): return false
	var methods := ["equipment_prepare","equipment_complete"]
	if not v.get("power_providers",[]).is_empty(): methods.append_array(["equipment_powers_prepare","equipment_powers_complete"])
	if v.has("property_provider"): methods.append("equipment_source_prepare")
	if declarations.is_empty(): declarations = _authority.get_ref().visit_custody._binding_methods(owner)
	for method in methods:
		if not owner.has_method(method): return false
		var valid := false
		for signature: Dictionary in declarations:
			if signature.name == method: valid = signature.args.size() == 1 and signature.args[0].type == TYPE_DICTIONARY and signature["return"].type == TYPE_DICTIONARY and signature.default_args.is_empty() and (int(signature.flags)&METHOD_FLAG_VARARG) == 0
		if not valid: return false
	var layout := definition(v.layout)
	return layout.ok and layout.value.kind == "layout"
func definition(key: String) -> Dictionary:
	if not _profiles.has(key):
		var read: Dictionary = _authority.get_ref().definitions.query(Data.DOMAIN,"profiles",key)
		if not read.ok: return failure("missing_equipment_definition")
		_profiles[key] = read.record.value
	return {"ok":true,"value":_profiles[key].duplicate(true)}
func _context(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth: Dictionary = a.context(owner,r)
	if not auth.ok: return auth
	if not auth.value.has("equipment") or auth.value.equipment.actor != r.get("actor") or auth.value.equipment.layout != r.get("layout"): return failure("unauthorized","Actual actor, inventory context and layout required.")
	var c: Dictionary = a.collections._container(owner,r,r.get("inventory"))
	if not c.ok: return c
	if c.record.context != r.context or c.record.owner != auth.value.custody: return failure("unauthorized")
	var arrangement: Dictionary = _actors.get(r.actor,{})
	if not arrangement.is_empty() and (arrangement.inventory != r.inventory or arrangement.context != r.context or arrangement.layout != r.layout): return failure("layout_recovery_required")
	return auth
func projection(owner: Object, r: Dictionary) -> Dictionary:
	var auth := _context(owner,r)
	if not auth.ok: return auth
	var layout := definition(r.layout)
	if not layout.ok: return layout
	var committed: Dictionary = _actors.get(r.actor,{"revision":0,"items":{}})
	return {"ok":true,"actor":r.actor,"layout":r.layout,"revision":committed.revision,"items":committed.items.duplicate(true),"slots":layout.value.slots,"pending":_pending.has(r.actor) or _authority.get_ref().condition.pending(r.actor)}

## Narrow read-only status for CHAR; no custody or retained receipt disclosure.
func contribution_status(scope: String, actor: String) -> Dictionary:
	if _authority.get_ref()._scope != scope: return failure("stale_session")
	var state: Dictionary = _actors.get(actor,{"revision":0,"items":{}})
	return {"ok":true,"revision":state.revision,"item_count":state.items.size(),"pending":_pending.has(actor) or _authority.get_ref().condition.pending(actor)}
## Internal capability is confined to the current locked equipment plan. Public
## collection requests cannot supply it or use a generic bypass flag.
func authorizes(r: Dictionary, record: Dictionary) -> bool:
	return not _permit.is_empty() and r.get("session") == _permit.session and r.get("request") == _permit.request and r.get("context") == _permit.context and r.get("action") in ["equip","unequip","source-refresh","condition","break","retire-broken"] and _authority.get_ref().collections._key(record.id) in _permit.items
func _traits(r: Dictionary) -> Dictionary:
	var authority: RefCounted = _authority.get_ref()
	var actors: RefCounted = authority._core.get_ref().actors
	return actors.enemy_equipment_projection(authority,r.session,r.actor) if actors.enemy_construction_present(r.session,r.actor) else actors.equipment_projection(r.session,r.actor)
func _mapping(r: Dictionary, item: Dictionary) -> Dictionary:
	var mapped := definition(r.layout+"-"+item.profile)
	if not mapped.ok: return mapped
	var v: Dictionary = mapped.value
	var material: String = item.material if not item.material.is_empty() else "none"
	if v.kind != "item" or not v.categories.has(item.category) or not v.materials.has(material): return failure("unsupported_equipment_mapping")
	# Optional application policy affects bows only. Resolve the declared left
	# hand slot from the validated layout; labels/art never select occupancy.
	if v.hand_role == "bow" and v.get("bow_hand_policy","authored") == "application" and r.actor == _authority.get_ref()._core.get_ref().player_actor and _authority.get_ref()._core.get_ref().player_combat.left_hand_bows:
		var layout := definition(r.layout)
		if not layout.ok: return layout
		for slot in layout.value.slots:
			if layout.value.slots[slot].hand == "left": v.placements = [{"slot":slot,"reserves":[slot],"conflicts":[]}]
	return mapped
func _admission(r: Dictionary, record: Dictionary, mapping: Dictionary, traits: Dictionary) -> Dictionary:
	if mapping.durability == "durable" and (record.maximum_condition <= 0 or record.condition <= 0): return failure("broken","This item cannot be equipped in its current condition.")
	var material: String = record.material if not record.material.is_empty() else "none"
	for restriction in mapping.restrictions+mapping.categories[record.category]+mapping.materials[material]:
		if restriction in traits.restrictions: return failure("career_restriction","Your career does not permit this equipment.")
	return {"ok":true}
func revision_current(actor: String, revision: int) -> bool:
	return _actors.get(actor,{}).get("revision",0) == revision

func validate_request(r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	for field in r:
		if field not in ["session","context","request","action","actor","inventory","layout","id","item_revision","equipment_revision","slot","displace","source"]: return failure("invalid_request")
	if r.has("source") and (r.get("action") != "equip" or not r.source is Dictionary or r.source.size() != 2 or not r.source.get("context") is String or not a.collections._valid_id(r.source.get("inventory"),"container") or r.source.inventory == r.inventory): return failure("invalid_request")
	if not Data.Paths.valid_id(r.get("request","")) or r.get("action") not in ["equip","unequip"] or not a.collections._valid_id(r.get("id")) or not N.integer(r.get("item_revision"),1,9007199254740991) or not N.integer(r.get("equipment_revision"),0,9007199254740991) or typeof(r.get("displace")) != TYPE_BOOL or not r.get("slot") is String: return failure("invalid_request")
	return {"ok":true}

func execute(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth := _context(owner,r)
	if not auth.ok: return auth
	var valid := validate_request(r)
	if not valid.ok: return valid
	var key: String = a.operation_key(owner,r)
	if a.loot.claimed(key) or a._receipts.has(key) or a._generation.has(key) or a.collections._receipts.has(key) or a.money.request_claimed(key) or a.condition.request_claimed(key): return failure("request_conflict")
	if _receipts.has(key):
		if _receipts[key].input != r: return failure("request_conflict")
		if not a._begin(r): return failure("busy")
		return a._end(_deliver(owner,key))
	if _pending.has(r.actor) or _authority.get_ref().condition.pending(r.actor): return failure("recovery_required","The previous equipment transition needs its participant acknowledgment.")
	if not a._begin(r): return failure("busy")
	var result := _execute(owner,r,auth.value,key)
	_permit.clear()
	return a._end(result)

## Checked reconstruction of derived source facts. This is not an equip event,
## property mutation, or native SAVE restore. The actual source owners retain
## suppression/resources and apply their own approved property changes first.
func reconcile(owner: Object, r: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var auth := _context(owner,r)
	if not auth.ok: return auth
	if r.size() != 7+int(r.has("retained"))+int(r.has("source_change")) or (r.has("retained") and r.has("source_change")) or not Data.Paths.valid_id(r.get("request","")) or not N.integer(r.get("equipment_revision"),0,9007199254740991): return failure("invalid_request")
	var key: String = a.operation_key(owner,r)
	if a.loot.claimed(key) or a._receipts.has(key) or a._generation.has(key) or a.collections._receipts.has(key) or a.money.request_claimed(key) or a.condition.request_claimed(key): return failure("request_conflict")
	if _receipts.has(key):
		if _receipts[key].input != r: return failure("request_conflict")
		if not a._begin(r): return failure("busy")
		return a._end(_deliver(owner,key))
	if _pending.has(r.actor) or _authority.get_ref().condition.pending(r.actor): return failure("recovery_required")
	var before: Dictionary = _actors.get(r.actor,{"revision":0,"items":{}})
	if before.revision != r.equipment_revision: return failure("stale_equipment")
	var initial_traits := _traits(r)
	if not initial_traits.ok: return initial_traits
	var initial_participant_revision: Variant = owner.collection_revision()
	if r.has("retained"):
		var retained: Variant = r.retained
		if not retained is Dictionary or not a._core.get_ref()._plain_data(retained,true) or retained.size() != 8 or retained.get("schema") != "equipment-contributions-v1" or retained.get("actor") != r.actor or retained.get("layout") != r.layout or retained.get("items") != before.items or retained.get("revision") != before.revision or retained.get("content") != a.definitions.content_ticket() or not retained.get("provider_state") is Dictionary or not retained.get("pending") is Dictionary: return failure("incompatible_equipment_retention")
		# Restoring outstanding cross-owner work requires the missing native SAVE
		# participants. Never turn an unresolved phase into successful empty load.
		if not retained.pending.is_empty(): return failure("unsupported_equipment_restore")
		if not owner.has_method("equipment_powers_reconstruct_prepare") or not owner.has_method("equipment_powers_reconstruct"): return failure("required_participant")
	if not a._begin(r): return failure("busy")
	var source_changes := _source_changes(owner,r,auth.value,before)
	if not source_changes.ok: return a._end(source_changes)
	var protection := _protection_plan(r,before,source_changes.records,{})
	if not protection.ok: return a._end(protection)
	var powers := _power_plan(r,before,source_changes.records,{},auth.value)
	if not powers.ok: return a._end(powers)
	var transition := {"contract":TRANSITION,"session":r.session,"operation":key,"actor":r.actor,"action":"reconcile","phase":"complete","before":before.items.duplicate(true),"after":before.items.duplicate(true),"outgoing":[],"incoming":{},"protection":protection,"powers":powers.sources}
	transition["source_changes"] = source_changes.records.duplicate(true)
	if r.has("retained"):
		transition["restoration"] = r.retained.provider_state.duplicate(true)
		var checked: Dictionary = a.collections._provider_result(owner.equipment_powers_reconstruct_prepare(transition.duplicate(true)))
		if not checked.ok: return a._end(checked)
	if not powers.sources.is_empty():
		var admitted: Dictionary = a.collections._provider_result(owner.equipment_powers_prepare(transition.duplicate(true)))
		if not admitted.ok: return a._end(failure("admission_rejected"))
	if not a.context_current(owner,r): return a._end(failure("stale_session"))
	if owner.collection_revision() != initial_participant_revision or _traits(r) != initial_traits or _actors.get(r.actor,{"revision":0,"items":{}}) != before: return a._end(failure("stale_admission"))
	var owned_changes: Array = []
	if not source_changes.records.is_empty():
		var guard := func() -> Dictionary:
			return {"ok":true} if owner.collection_revision() == initial_participant_revision and _traits(r) == initial_traits else failure("stale_admission")
		_permit = {"session":r.session,"request":r.request,"context":r.context,"items":source_changes.records.keys()}
		var changed: Dictionary = a.collections._commit(owner,r.merged({"action":"source-refresh"},true),source_changes.records,[],"source-refresh",Callable(),guard)
		_permit.clear()
		if not changed.ok: return a._end(changed)
		owned_changes = changed.changes
		before = before.duplicate(true)
		before.revision += 1
		_actors[r.actor] = before
	var outcome := {"ok":true,"committed":true,"kind":"reconciled","equipment_revision":before.revision,"items":before.items.duplicate(true),"changes":owned_changes}
	var gate_owner: String = "equipment-recovery-"+r.actor
	_receipts[key] = {"input":r.duplicate(true),"outcome":outcome,"transition":transition,"delivered":false,"protection_delivered":false,"powers_delivered":powers.sources.is_empty() and not r.has("retained"),"gate_owner":gate_owner}
	_pending[r.actor] = key
	var gate: int = a._core.get_ref().gates.acquire(gate_owner,r.session,["simulation","input"])
	if not a.context_current(owner,r): return a._end(failure("stale_session"))
	_receipts[key]["gate"] = gate
	return a._end(_deliver(owner,key))

## An explicitly composed owner authorizes a material change. Inventory callers
## cannot submit arbitrary material values. Other transformations remain gated.
func _source_changes(owner: Object, r: Dictionary, auth: Dictionary, before: Dictionary) -> Dictionary:
	if not r.has("source_change"): return {"ok":true,"records":{}}
	var request: Variant = r.source_change
	var a: RefCounted = _authority.get_ref()
	if not request is Dictionary or request.size() != 3 or not a.collections._valid_id(request.get("id")) or not N.integer(request.get("revision"),1,9007199254740991): return failure("invalid_request")
	if not auth.equipment.has("property_provider") or request.get("provider") != auth.equipment.property_provider: return failure("required_property_provider")
	var key: String = a.collections._key(request.id)
	if not before.items.has(key): return failure("not_equipped")
	var read: Dictionary = a.inspect(r.session,request.id)
	if not read.ok: return read
	var record: Dictionary = read.record
	if record.revision != request.revision: return failure("stale_item")
	var access: Dictionary = a.collections.access(owner,r,record)
	if not access.ok: return access
	var participant_revision: Variant = owner.collection_revision()
	var actor_facts := _traits(r)
	if not actor_facts.ok: return actor_facts
	var proposed: Dictionary = a.collections._provider_result(owner.equipment_source_prepare({"session":r.session,"actor":r.actor,"operation":r.request,"provider":request.provider,"record":record.duplicate(true)}))
	if not proposed.ok: return proposed
	if not a.context_current(owner,r): return failure("stale_session")
	if proposed.size() != 2 or not Data.Paths.valid_id(proposed.get("material","")): return failure("unsupported_property_change")
	var input := {"session":r.session,"context":r.context,"request":r.request,"profile":record.profile,"body":record.body,"category":record.category,"style":record.style,"material":proposed.material,"quantity":record.quantity,"condition":0}
	var authorization: Dictionary = auth.duplicate(true)
	authorization.worn = true
	if record.profile not in authorization.pool: authorization.pool.append(record.profile)
	var calculated: Dictionary = a._calculate(input,authorization)
	if not calculated.ok: return calculated
	var candidate: Dictionary = record.duplicate(true)
	for field in ["material","dye","value","weight_nanokg","weight_kg","maximum_condition","visual"]: candidate[field] = calculated.record[field]
	if candidate.maximum_condition <= 0: return failure("required_condition_migration")
	candidate.condition = mini(record.condition,candidate.maximum_condition)
	candidate.revision += 1
	var mapping := _mapping(r,candidate)
	if not mapping.ok: return mapping
	var admitted := _admission(r,candidate,mapping.value,actor_facts)
	if not admitted.ok: return admitted
	return {"ok":true,"records":{key:candidate},"participant_revision":participant_revision,"actor_facts":actor_facts}

## Owner snapshots retain completed phases, but do not enable native binding
## restoration. A pending transition remains explicitly unsupported for restore.
func retention(owner: Object, r: Dictionary) -> Dictionary:
	var auth := _context(owner,r)
	if not auth.ok: return auth
	var a: RefCounted = _authority.get_ref()
	if not a._begin(r): return failure("busy")
	var state: Dictionary = _actors.get(r.actor,{"revision":0,"items":{}})
	var provider_state := {}
	if _has_powers(r,state) or (_pending.has(r.actor) and _has_powers(r,{"items":_receipts[_pending[r.actor]].transition.before})):
		if not owner.has_method("equipment_powers_capture"): return a._end(failure("required_participant"))
		var captured: Dictionary = a.collections._provider_result(owner.equipment_powers_capture(r.duplicate(true)))
		if not captured.ok: return a._end(captured)
		if not captured.get("state") is Dictionary: return a._end(failure("provider_failure"))
		provider_state = captured.state
	if not a.context_current(owner,r): return a._end(failure("stale_session"))
	return a._end({"ok":true,"snapshot":{"schema":"equipment-contributions-v1","actor":r.actor,"layout":r.layout,"revision":state.revision,"items":state.items.duplicate(true),"content":a.definitions.content_ticket(),"provider_state":provider_state.duplicate(true),"pending":_receipts[_pending[r.actor]].duplicate(true) if _pending.has(r.actor) else {}}})
## Both automatic choice and displacement use the complete asymmetric graph.
## An incumbent may exclude a slot without reserving that slot itself.
func _placement_conflicts(incumbent: Dictionary, candidate: Dictionary) -> bool:
	for slot in incumbent.reserves:
		if slot in candidate.reserves or slot in candidate.conflicts: return true
	for slot in candidate.reserves:
		if slot in incumbent.conflicts: return true
	return false

func _execute(owner: Object, r: Dictionary, auth: Dictionary, key: String) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var c: RefCounted = a.collections
	var found: Dictionary = a.inspect(r.session,r.id)
	if not found.ok: return found
	var item: Dictionary = found.record
	var source: Dictionary = r.get("source",{"context":r.context,"inventory":r.inventory})
	var source_request: Dictionary = r.merged({"context":source.context},true)
	var source_collection: Dictionary = c._container(owner,source_request,source.inventory)
	if not source_collection.ok: return source_collection
	if source_collection.record.context != source.context: return failure("unauthorized")
	var access: Dictionary = c.access(owner,source_request,item)
	if not access.ok: return access
	if item.custody.get("container") != source.inventory or item.revision != r.item_revision: return failure("stale_item")
	if r.has("source") and item.state.equipped: return failure("required_equipment_transition")
	var before: Dictionary = _actors.get(r.actor,{"revision":0,"items":{},"inventory":r.inventory,"context":r.context,"layout":r.layout}).duplicate(true)
	if before.revision != r.equipment_revision: return failure("stale_equipment")
	var id_key: String = c._key(item.id)
	var mapping := _mapping(r,item)
	if not mapping.ok: return mapping
	var layout := definition(r.layout)
	if not layout.ok: return layout
	var traits := _traits(r)
	if not traits.ok: return traits
	var after: Dictionary = before.duplicate(true)
	var placement := {}
	if r.action == "equip":
		var admitted := _admission(r,item,mapping.value,traits)
		if not admitted.ok: return admitted
		# A valid automatic request for the current item is a no-op; it must
		# not move a second paired-slot occupant to the first opening.
		if before.items.has(id_key) and (r.slot.is_empty() or before.items[id_key].slot == r.slot):
			_permit = {"session":r.session,"request":r.request,"context":r.context,"items":[id_key]}
			var unchanged_state: Dictionary = c._state_check(owner,r,item,"equip")
			if not unchanged_state.ok: return unchanged_state
			return _noop(key,r,before)
		for option: Dictionary in mapping.value.placements:
			if not r.slot.is_empty():
				if option.slot == r.slot: placement = option; break
			else:
				var free := true
				for occupant in before.items:
					if occupant != id_key and _placement_conflicts(before.items[occupant],option):
						free = false
						break
				if free: placement = option; break
		if placement.is_empty() and r.slot.is_empty(): placement = mapping.value.placements[0]
		if placement.is_empty(): return failure("incompatible_slot","The requested equipment target is incompatible.")
	else:
		if not before.items.has(id_key): return failure("not_equipped")
		if not r.slot.is_empty() and r.slot not in before.items[id_key].reserves: return failure("stale_slot")
	var outgoing: Array = []
	for occupant in before.items:
		var old: Dictionary = before.items[occupant]
		var conflicts: bool = occupant == id_key
		if r.action == "equip": conflicts = conflicts or _placement_conflicts(old,placement)
		if not conflicts: continue
		if occupant != id_key and not r.displace: return failure("displacement_denied","Replacement permission is required for every conflicting item.")
		outgoing.append(old.duplicate(true))
		after.items.erase(occupant)
	var plan := {}
	var categories: Array = []
	var removal: Array = []
	var touched: Array = [id_key]
	for old: Dictionary in outgoing:
		var inspected: Dictionary = a.inspect(r.session,old.id)
		if not inspected.ok: return inspected
		var previous: Dictionary = inspected.record
		if previous.custody.get("container") != r.inventory or previous.custody.context != r.context or previous.custody.owner != auth.custody: return failure("invalid_equipment_custody")
		var old_mapping := _mapping(r,previous)
		if not old_mapping.ok: return old_mapping
		if old_mapping.value.has("removal"):
			var policy: Dictionary = old_mapping.value.removal
			if policy.provider not in auth.equipment.get("removal_providers",[]): return failure("required_removal_provider","A required removal participant is unavailable.")
			removal.append({"id":previous.id.duplicate(true),"policy":policy.duplicate(true)})
		previous.state.equipped = false
		previous.revision += 1
		plan[c._key(previous.id)] = previous
		touched.append(c._key(previous.id))
	_permit = {"session":r.session,"request":r.request,"context":r.context,"items":touched}
	for item_key in touched:
		var original: Dictionary = a._possessions[item_key]
		var checked: Dictionary = c._state_check(owner,r.merged({"context":original.custody.context},true),original,r.action)
		if not checked.ok: return checked
	var incoming := {}
	if r.action == "equip":
		incoming = item.duplicate(true)
		if item.quantity > 1:
			var policy: Dictionary = c._policy(item)
			if not policy.ok: return policy
			if not policy.eligible or policy.contract.representation != "homogeneous-per-unit-v1": return failure("unsupported_split")
			var remainder := item.duplicate(true)
			remainder.quantity -= 1
			remainder.revision += 1
			plan[id_key] = remainder
			incoming.id = {"category":item.id.category,"number":"pending-0"}
			incoming.revision = 0
			categories.append(item.id.category)
		incoming.quantity = 1
		incoming.custody = {"owner":auth.custody,"context":r.context,"container":r.inventory.duplicate(true)}
		incoming.revision += 1
		incoming.state.equipped = true
		plan[c._key(incoming.id)] = incoming
	var held: Dictionary = a.enchantments.held.prepare(r.actor,incoming,plan,placement.get("slot",""))
	if not held.ok: return held
	var transition := {"contract":TRANSITION,"provider":auth.equipment.provider,"session":r.session,"operation":key,"actor":r.actor,"inventory":r.inventory.duplicate(true),"layout":r.layout,"action":r.action,"before":before.items.duplicate(true),"outgoing":outgoing,"incoming":incoming.duplicate(true),"placement":placement.duplicate(true),"hand_role":mapping.value.hand_role,"actor_revision":traits.revision,"phase":"prepare"}
	var protection := _protection_plan(r,before,plan,incoming)
	if not protection.ok: return protection
	transition["protection"] = protection
	var powers := _power_plan(r,before,plan,incoming,auth)
	if not powers.ok: return powers
	transition["powers"] = powers.sources
	if not powers.sources.is_empty() or _has_powers(r,before):
		if not owner.has_method("equipment_powers_prepare"): return failure("required_participant")
		var admitted_powers: Dictionary = a.collections._provider_result(owner.equipment_powers_prepare(transition.duplicate(true)))
		if not admitted_powers.ok: return failure("admission_rejected")
	transition["removal"] = removal
	var initial_hand := "unchanged"
	if r.action == "equip" and mapping.value.hand_role == "shield": initial_hand = "right" if layout.value.slots[placement.slot].hand == "left" else "left"
	transition["initial_hand_selection"] = initial_hand
	var player: RefCounted = a._core.get_ref().player_combat
	if player.participates(r.session,r.actor):
		var player_plan: Dictionary = player.equipment_prepare(transition.duplicate(true))
		if not player_plan.ok: return player_plan
		transition["player_preparation"] = player_plan
	var revision: Variant = owner.collection_revision()
	var prepared: Dictionary = c._provider_result(owner.equipment_prepare(transition.duplicate(true)))
	if not prepared.ok:
		# Participant feedback is deliberately knowledge-safe; arbitrary hidden
		# removal metadata and provider text never enter the stock view.
		var kind: String = prepared.kind if prepared.kind in ["provider_failure","stale_session","busy","required_participant","removal_resisted","admission_rejected","required_recovery"] else "provider_failure"
		return failure(kind,"This item resists removal." if kind == "removal_resisted" else "This equipment change is not currently permitted.")
	if prepared.get("contract") != TRANSITION or not prepared.get("timing") is Dictionary: return failure("provider_failure","Explicit versioned preparation timing required.")
	for hand in ["left","right"]:
		var timing: Variant = prepared.timing.get(hand)
		if not timing is Dictionary or timing.size() != 2 or not N.integer(timing.get("outgoing_ms"),0,9007199254740991) or not N.integer(timing.get("incoming_ms"),0,9007199254740991): return failure("provider_failure","Both hand timing contributions must be explicit.")
	transition["preparation"] = prepared.duplicate(true)
	var guard := func() -> Dictionary:
		if owner.collection_revision() != revision or _traits(r) != traits: return failure("stale_admission")
		if held.has("state") and held.state.revision != a._core.get_ref().timed_effects._revision: return failure("stale_admission")
		var current_access: Dictionary = c.access(owner,source_request,item)
		if not current_access.ok: return current_access
		return {"ok":true}
	var committed: Dictionary = c._commit(owner,r,plan,categories,r.action,Callable(),guard)
	if not committed.ok: return committed
	if r.action == "equip":
		if not categories.is_empty():
			for change: Dictionary in committed.changes:
				if change.status == "new": incoming.id = change.id.duplicate(true)
		after.items[c._key(incoming.id)] = {"id":incoming.id.duplicate(true),"slot":placement.slot,"reserves":placement.reserves.duplicate(),"conflicts":placement.conflicts.duplicate(),"hand_role":mapping.value.hand_role}
	# Callback-free continuation of owned collection commitment. Observers cannot
	# see a staged equipped flag without its complete reference arrangement.
	after.revision += 1
	_actors[r.actor] = after
	transition.incoming = incoming.duplicate(true)
	# Allocation replaces only the pending singleton source key, never its value.
	if not categories.is_empty():
		var pending_source: String = c._key({"category":incoming.id.category,"number":"pending-0"})
		if transition.protection.sources.has(pending_source):
			var contribution: Dictionary = transition.protection.sources[pending_source]
			transition.protection.sources.erase(pending_source)
			contribution.id = incoming.id.duplicate(true)
			transition.protection.sources[c._key(incoming.id)] = contribution
		if transition.powers.has(pending_source):
			transition.powers[c._key(incoming.id)] = transition.powers[pending_source]
			transition.powers.erase(pending_source)
	transition["after"] = after.items.duplicate(true)
	transition.phase = "complete"
	committed["equipment_revision"] = after.revision
	committed["items"] = after.items.duplicate(true)
	_receipts[key] = {"input":r.duplicate(true),"outcome":committed.duplicate(true),"transition":transition.duplicate(true),"delivered":false,"protection_delivered":false,"powers_delivered":powers.sources.is_empty() and not _has_powers(r,before)}
	if held.has("state"): _receipts[key]["held"] = held.state
	var gate_owner: String = "equipment-recovery-"+r.actor
	_receipts[key]["gate_owner"] = gate_owner
	_pending[r.actor] = key
	var gate: int = a._core.get_ref().gates.acquire(gate_owner,r.session,["simulation","input"])
	if not a.context(owner,_delivery_context(r)).ok: return failure("stale_session")
	_receipts[key]["gate"] = gate
	return _deliver(owner,key)
func _noop(key: String, r: Dictionary, state: Dictionary) -> Dictionary:
	var outcome := {"ok":true,"committed":true,"kind":"unchanged","items":state.items.duplicate(true),"equipment_revision":state.revision,"changes":[]}
	_receipts[key] = {"input":r.duplicate(true),"outcome":outcome.duplicate(true),"delivered":true}
	return outcome

## After custody commits the source can disappear. Delivery belongs to the
## actor. Keep the exact original request for matching and never re-equip.
func _delivery_context(request: Dictionary) -> Dictionary:
	if not request.has("source"): return request
	var actor := request.duplicate()
	actor.erase("source")
	return actor

func resume_delivery(owner: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var actor := _delivery_context(request)
	var auth := _context(owner,actor)
	if not auth.ok: return auth
	var key: String = a.operation_key(owner,actor)
	if not _receipts.has(key) or _receipts[key].input != request: return failure("missing_equipment_delivery")
	if not a._begin(actor): return failure("busy")
	return a._end(_deliver(owner,key))

func release_delivery(owner: Object, request: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var key: String = a.operation_key(owner,request)
	if not _receipts.has(key): return {"ok":true}
	var receipt: Dictionary = _receipts[key]
	if receipt.input != request or not receipt.delivered: return failure("pending_equipment_delivery")
	_receipts.erase(key)
	return {"ok":true}

func _deliver(owner: Object, key: String) -> Dictionary:
	var receipt: Dictionary = _receipts[key]
	if receipt.delivered: return receipt.outcome.duplicate(true)
	var a: RefCounted = _authority.get_ref()
	var actor := _delivery_context(receipt.input)
	if receipt.has("held"):
		var active: Dictionary = a.enchantments.held.complete(receipt.input.actor,key,receipt.held)
		if not active.ok: return {"ok":false,"committed":true,"kind":"recovery_required","obligations":["MAGIC-held-powers"],"outcome":receipt.outcome.duplicate(true)}
		receipt.erase("held")
	if not receipt.powers_delivered:
		var powers: Dictionary = a.collections._provider_result(owner.equipment_powers_reconstruct(receipt.transition.duplicate(true)) if receipt.transition.has("restoration") else owner.equipment_powers_complete(receipt.transition.duplicate(true)))
		if not a.context(owner,actor).ok: return failure("stale_session")
		if not powers.ok: return {"ok":false,"committed":true,"kind":"recovery_required","obligations":["MAGIC-source-powers"],"outcome":receipt.outcome.duplicate(true)}
		receipt.powers_delivered = true
	if not receipt.protection_delivered:
		if a._core.get_ref().actors.protection == null: return {"ok":false,"committed":true,"kind":"recovery_required","obligations":["CHAR-protection"],"outcome":receipt.outcome.duplicate(true)}
		_protection_permit = {"session":receipt.input.session,"actor":receipt.input.actor,"revision":receipt.outcome.equipment_revision,"sources":receipt.transition.protection.sources,"policy":receipt.transition.protection.policy}
		var protection: Dictionary = a._core.get_ref().actors.protection.commit(_protection_permit.session,_protection_permit.actor,_protection_permit.revision,_protection_permit.sources,_protection_permit.policy)
		_protection_permit.clear()
		if not a.context(owner,actor).ok: return failure("stale_session")
		if not protection.ok: return {"ok":false,"committed":true,"kind":"recovery_required","obligations":["CHAR-protection"],"outcome":receipt.outcome.duplicate(true)}
		receipt.protection_delivered = true
	var player: RefCounted = a._core.get_ref().player_combat
	if player.participates(receipt.input.session,receipt.input.actor):
		var player_ack: Dictionary = player.equipment_complete(receipt.transition.duplicate(true))
		if not player_ack.ok: return {"ok":false,"committed":true,"kind":"recovery_required","obligations":["COMBAT-player-equipment"],"outcome":receipt.outcome.duplicate(true)}
	var result: Dictionary = {"ok":true} if receipt.transition.action == "reconcile" else a.collections._provider_result(owner.equipment_complete(receipt.transition.duplicate(true)))
	if not a.context(owner,actor).ok: return failure("stale_session")
	if not result.ok: return {"ok":false,"committed":true,"kind":"recovery_required","outcome":receipt.outcome.duplicate(true),"obligations":["equipment-participant-acknowledgment"]}
	receipt.delivered = true
	player.release_equipment_transition(self,key)
	_pending.erase(receipt.input.actor)
	a._core.get_ref().gates.release(receipt.gate,receipt.gate_owner)
	if not a.context(owner,actor).ok: return failure("stale_session")
	return receipt.outcome.duplicate(true)

func protection_commit_current(scope: String, actor: String, revision: int, sources: Dictionary, policy: Dictionary) -> bool:
	return not _protection_permit.is_empty() and _protection_permit == {"session":scope,"actor":actor,"revision":revision,"sources":sources,"policy":policy}

func _has_powers(r: Dictionary, arrangement: Dictionary) -> bool:
	var a: RefCounted = _authority.get_ref()
	for entry: Dictionary in arrangement.items.values():
		var read: Dictionary = a.inspect(r.session,entry.id)
		if not read.ok: return true
		var mapping := _mapping(r,read.record)
		if not mapping.ok or not mapping.value.get("powers",[]).is_empty(): return true
	return false

func _power_plan(r: Dictionary, before: Dictionary, changes: Dictionary, incoming: Dictionary, auth: Dictionary) -> Dictionary:
	var a: RefCounted = _authority.get_ref()
	var records := {}
	for key in before.items:
		var read: Dictionary = a.inspect(r.session,before.items[key].id)
		if not read.ok: return read
		records[key] = read.record
	for key in changes: records[key] = changes[key]
	if not incoming.is_empty(): records[a.collections._key(incoming.id)] = incoming
	var sources := {}
	for key in records:
		var record: Dictionary = records[key]
		if not record.state.equipped: continue
		var mapping := _mapping(r,record)
		if not mapping.ok: return mapping
		for power: Dictionary in mapping.value.get("powers",[]):
			if power.provider not in auth.equipment.get("power_providers",[]): return failure("required_participant")
		if not mapping.value.get("powers",[]).is_empty(): sources[key] = mapping.value.powers.duplicate(true)
	return {"ok":true,"sources":sources}

func _protection_plan(r: Dictionary, before: Dictionary, changes: Dictionary, incoming: Dictionary) -> Dictionary:
	if _authority.get_ref()._core.get_ref().actors.protection == null: return failure("required_participant")
	var policy := definition("protection-policy")
	if not policy.ok: return policy
	var sources := {}
	var records := {}
	var a: RefCounted = _authority.get_ref()
	for key in before.items:
		var read: Dictionary = a.inspect(r.session,before.items[key].id)
		if not read.ok: return read
		records[key] = read.record
	for key in changes: records[key] = changes[key]
	if not incoming.is_empty(): records[a.collections._key(incoming.id)] = incoming
	for key in records:
		var record: Dictionary = records[key]
		if not record.state.equipped: continue
		var mapping := _mapping(r,record)
		if not mapping.ok: return mapping
		if not mapping.value.has("protection"): return failure("required_protection_mapping")
		var profile := definition(mapping.value.protection)
		if not profile.ok: return profile
		var material: String = record.material if not record.material.is_empty() else "none"
		if not profile.value.values.get(record.category,{}).has(material): return failure("required_protection_mapping")
		sources[key] = {"id":record.id.duplicate(true),"profile":mapping.value.protection,"coverage":profile.value.coverage.duplicate(),"value":profile.value.values[record.category][material]}
	return {"ok":true,"sources":sources,"policy":policy.value}

## Forced cleanup remains with Increment 3 and the actual lifecycle owners. Mods declare
## recovery compatibility; this query cannot become an unrestricted veto bypass.
func forced_removal_status(owner: Object, r: Dictionary, id: Dictionary, cause: String) -> Dictionary:
	var auth := _context(owner,r)
	if not auth.ok: return auth
	if cause not in ["break","expiry","form-change","source-loss"]: return failure("unsupported_lifecycle")
	var found: Dictionary = _authority.get_ref().inspect(r.session,id)
	if not found.ok: return found
	if not _authority.get_ref().collections.access(owner,r,found.record).ok: return failure("unauthorized")
	return failure("required_equipment_recovery","Forced removal requires its compatible lifecycle owner; no override is applied.")

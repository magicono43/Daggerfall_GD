extends RefCounted
## Pure preflight plan and covered ITEM publication for COMBAT-002. Possessions
## already remain in the same carried container; this never grants/drops units.
var _owner: WeakRef
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"bow_restore_recovery","reason":reason}
func placements(mapping: Dictionary, layout: Dictionary) -> Array:
	var result: Array = mapping.placements.duplicate(true)
	if mapping.hand_role == "bow" and mapping.get("bow_hand_policy") == "application":
		for id: String in layout.slots:
			if layout.slots[id].hand == "left": result.append({"slot":id,"reserves":[id],"conflicts":[]})
	return result
func plan(item: Dictionary, player: Dictionary, actor: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	var state: Dictionary = item.native.equipment.actors.get(actor,{})
	if state.is_empty(): return {"ok":true,"adjusted":false}
	var layout: Dictionary = a.equipment.definition(state.layout)
	if not layout.ok: return layout
	var records := {}
	for r: Dictionary in item.possessions: records[a._id_key(r.id)] = r
	var selected := ""; var desired := {}; var old := {}
	for key: String in state.items:
		var r: Dictionary = records.get(key,{})
		if r.is_empty(): return fail("Saved bow arrangement lacks its possession.")
		var mapping: Dictionary = a.equipment.definition(state.layout+"-"+r.profile)
		if not mapping.ok: return mapping
		if mapping.value.hand_role != "bow" or mapping.value.get("bow_hand_policy") != "application": continue
		if not selected.is_empty(): return fail("Multiple application bows need a qualified reconciliation policy.")
		selected = key; old = state.items[key]
		if c.player_combat.left_hand_bows:
			for slot: String in layout.value.slots:
				if layout.value.slots[slot].hand == "left": desired = {"slot":slot,"reserves":[slot],"conflicts":[]}
		else:
			if mapping.value.placements.size() != 1: return fail("Ambiguous authored bow placement cannot be guessed during load.")
			desired = mapping.value.placements[0].duplicate(true)
	if selected.is_empty(): return {"ok":true,"adjusted":false}
	if desired.is_empty(): return fail("Required bow hand slot is unavailable.")
	var current := {"slot":old.slot,"reserves":old.reserves,"conflicts":old.conflicts}
	if current == desired: return {"ok":true,"adjusted":false}
	var after: Dictionary = state.items.duplicate(true)
	var moved: Dictionary = old.merged(desired,true); var displaced := []
	for key: String in after.keys():
		if key != selected and a.equipment._placement_conflicts(after[key],moved): displaced.append(key); after.erase(key)
	after[selected] = moved
	var from_hand: String = layout.value.slots[old.slot].hand; var to_hand: String = layout.value.slots[moved.slot].hand
	if from_hand not in ["left","right"] or to_hand not in ["left","right"]: return fail("Bow reconciliation requires qualified hand slots.")
	var delays: Dictionary = player.delay.duplicate(true)
	var waiting: Dictionary = player.get("displaced",{}).duplicate(true)
	var destination_delay: int = int(delays[to_hand])
	delays[to_hand] = int(delays[from_hand]); delays[from_hand] = destination_delay if displaced.is_empty() else 0
	for key: String in displaced:
		if destination_delay > 0: waiting[key] = maxi(int(waiting.get(key,0)),destination_delay)
	return {"ok":true,"adjusted":true,"actor":actor,"before":state.items.duplicate(true),"after":after,"displaced_items":displaced,"from_delay":player.delay.duplicate(true),"delay":delays,"displaced":waiting,"hand":to_hand}
func apply(owner: Object, packet: Dictionary, p: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c.completion.participant_current(owner,packet,"derived"): return fail("Exact covered native bow reconciliation required.")
	if not p.get("adjusted",false): return {"ok":true}
	var state: Dictionary = a.equipment._actors.get(p.actor,{})
	if state.get("items") != p.before or not c.player_combat.native_bow_adjustment_valid(a.equipment,packet,p): return fail("Prepared bow arrangement or recovery changed before publication.")
	for key: String in p.displaced_items:
		if not a._possessions.has(key) or a._possessions[key].custody.get("container") != state.inventory: return fail("Displaced possession cannot be preserved safely.")
	# All required checks precede this callback-free joint publication.
	for key: String in p.displaced_items:
		a._possessions[key].state.equipped = false; a._possessions[key].revision += 1
	state.items = p.after.duplicate(true); state.revision += 1
	c.player_combat.native_bow_adjustment(a.equipment,packet,p)
	a._serial += 1; a._ordinary_proof.clear()
	return {"ok":true}

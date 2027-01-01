extends RefCounted
## Focused checks at the real MOVE / ITEM / inventory boundary. Reuse the
## matched weapon, shield and gown source from the inventory artwork review.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Rules = preload("res://scripts/data/interactions.gd")
const KINDS := ["weapon","armor","clothing"]
const Currency = preload("res://scripts/ui/inventory_currency.gd")

class DeferredEquipment extends "res://scripts/item/equipment.gd":
	var hold := false
	func _deliver(owner: Object, key: String) -> Dictionary:
		if hold and _receipts[key].input.has("source"):
			return {"ok":false,"committed":true,"kind":"recovery_required","outcome":_receipts[key].outcome.duplicate(true)}
		return super._deliver(owner,key)

class Consequence extends "res://tests/custody_delivery_cases.gd".Followup:
	var world: RefCounted
	var restricted := false
	var during_access := Callable()
	func interaction_revision() -> int: return world.interaction_revision()
	func interaction_access(request: Dictionary) -> Dictionary:
		var facts: Dictionary = world.interaction_access(request)
		if facts.ok: facts.required = ["QUEST"]
		if restricted: facts.property = "shop"
		if during_access.is_valid():
			var callback := during_access
			during_access = Callable()
			callback.call()
		return facts

static func install(t: RefCounted) -> void:
	preload("res://tests/dungeon_treasure_mods.gd").install(t,"katana")
	if t.stage == "direct-recovery": t.core.items.equipment = DeferredEquipment.new(t.core.items)
	if t.stage not in ["direct-mod","direct-loose","direct-refusal-mod","direct-refusal-loose"]: return
	var mods: RefCounted = t.host.controller.mods
	var root: String = mods.root.path_join("Mods/Direct")
	var package: Dictionary = t.manifest("direct.loot")
	package.capabilities = ["data.world-interaction-v1"]
	package.content = ["policy.json"]
	var installed := {"equip_from_loot":["armor"],"loot_right_click":false,"take_in_equip":[]}
	var loose := {"equip_from_loot":["weapon","clothing"],"loot_right_click":true,"take_in_equip":["coin"]}
	if t.stage == "direct-loose":
		package.content.append("bad.json")
		t.patch_file(root.path_join("bad.json"),"move.interactions",[{"id":"ordinary","value":{"take_in_equip":["coin","weapon"]}}])
		t.patch_file(mods.root.path_join("Overrides/cue.json"),"item.capacity-tender",[{"id":"inventory-currency","value":{"pickup_sound":"inventory.trade.paper"}}])
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	if t.stage.begins_with("direct-refusal-"):
		installed = {"take_on_equip_refusal":["broken"]}
		loose = {"take_on_equip_refusal":["career_restriction"]}
	t.patch_file(root.path_join("policy.json"),"move.interactions",[{"id":"ordinary","value":installed}])
	if t.stage.ends_with("-loose"):
		t.patch_file(mods.root.path_join("Overrides/direct.json"),"move.interactions",[{"id":"ordinary","value":loose}])
	mods.rescan()
	if not mods.rows().any(func(row): return row.id == package.id and row.enabled): mods.edit(package.id,"toggle")

static func repair(t: RefCounted) -> bool:
	var controller: RefCounted = t.host.controller
	var defs: RefCounted = controller.providers.definitions
	var failed: Dictionary = controller.prepared_content
	var bad: Array = failed.get("issues",[]).filter(func(issue): return issue.reason.contains("non-equipment pickup"))
	t.observations.policy_issues = bad
	t.check("Invalid installed file blocks publication despite valid loose winner",true,not failed.ok and defs._active.is_empty())
	t.check("Offending policy attributed",true,bad.size() == 1 and bad[0].omittable and bad[0].source.contains("direct.loot") and bad[0].source.contains("bad.json"))
	if not t.result().ok:
		t.observations.failure = failed
		return false
	t.check("Omit only the invalid contribution",true,defs.omit(bad[0].token,failed.ticket,controller.mods).ok)
	controller.check_content()
	return t.result().ok

static func button(item: Dictionary) -> String:
	return "item-remote-"+item.id.category+"-"+item.id.number

static func check_policy(t: RefCounted) -> void:
	var published: Dictionary = t.core.interactions.policy().record
	var allowed: Array = {"direct-mod":["armor"],"direct-loose":["weapon","clothing"]}.get(t.stage,KINDS+["accessory"])
	t.check("Direct equipment allowed kinds",allowed,published.value.equip_from_loot)
	if t.stage in ["direct-mod","direct-loose"]:
		t.check("Effective policy origin","direct.loot" if t.stage == "direct-mod" else "@loose",published.fields.equip_from_loot.provider)
		t.check("Independent take policy",[] if t.stage == "direct-mod" else ["coin"],published.value.take_in_equip)
		t.check("Take policy origin","direct.loot" if t.stage == "direct-mod" else "@loose",published.fields.take_in_equip.provider)
		var defs: RefCounted = t.host.controller.providers.definitions
		t.check("Run lock rejects reprepare","locked",defs.prepare(t.host.controller.mods,false).kind)
		t.check("Winner survives lock",published,t.core.interactions.policy().record)
	var adapter := Rules.new()
	var legacy: Dictionary = published.value.duplicate(true)
	legacy.erase("equip_from_loot")
	legacy.erase("loot_right_click")
	legacy.erase("take_on_equip_refusal")
	legacy.erase("take_in_equip")
	t.check("Legacy interaction policy","",adapter.validate_record("ordinary",legacy))
	for invalid in [true,["coin","coin"],["money"],["accessory"],["coin",1]]:
		t.check("Reject invalid contextual policy "+str(invalid),false,adapter.validate_record("ordinary",legacy.merged({"take_in_equip":invalid})).is_empty())
	t.check("All refused pickups disabled","",adapter.validate_record("ordinary",legacy.merged({"take_on_equip_refusal":[]})))
	for invalid in [true,["admission_rejected"],["broken","broken"],["career_restriction",1]]:
		t.check("Reject invalid pickup reasons "+str(invalid),false,adapter.validate_record("ordinary",legacy.merged({"take_on_equip_refusal":invalid})).is_empty())
	t.check("Require boolean right click",false,adapter.validate_record("ordinary",legacy.merged({"loot_right_click":1})).is_empty())
	t.check("Empty policy disables all","",adapter.validate_record("ordinary",legacy.merged({"equip_from_loot":[]})))
	for invalid in [true,["ammo"],["weapon","weapon"],["clothing",1]]:
		t.check("Reject invalid equipment policy "+str(invalid),false,adapter.validate_record("ordinary",legacy.merged({"equip_from_loot":invalid})).is_empty())

static func refusals(t: RefCounted, ui: RefCounted, item: Dictionary) -> void:
	var art: RefCounted = t.host.controller.providers.inventory_art
	var interactions: RefCounted = t.core.interactions
	var serial: int = t.core.items.collections._serial
	var cues: int = art.equip_submissions
	var revision: int = ui._equipment.revision
	var remote: Dictionary = ui.context.remote
	var request: Dictionary = ui.context.duplicate(true)
	request.erase("world_access"); request.erase("remote")
	request.merge({"source":remote,"request":ui._request_id(),"action":"equip","id":item.id,
		"item_revision":item.revision,"equipment_revision":revision,"slot":"","displace":true})
	var owner: Object = ui.requester.get_ref()
	t.check("No direct ITEM bypass","stale_world_access",t.core.items.equipment.execute(owner,request).kind)
	t.check("Mismatched lease","stale_world_access",interactions.equip_loot(owner,"other",request).kind)
	t.check("Stale item","stale_item",interactions.equip_loot(owner,ui.context.world_access,request.merged({"item_revision":item.revision+1},true)).kind)
	t.check("Stale equipment","stale_equipment",interactions.equip_loot(owner,ui.context.world_access,request.merged({"equipment_revision":revision+1},true)).kind)
	# Change only the physical input for each synchronous stock button call.
	var live: Dictionary = t.core.items._possessions[t.core.items._id_key(item.id)]
	for broken in [false,true]:
		var previous: Variant = live.get("weight_nanokg")
		var condition: int = live.condition
		live.weight_nanokg = 1000000000000
		if broken: live.condition = 0
		ui.buttons[button(item)].pressed.emit()
		if previous == null: live.erase("weight_nanokg")
		else: live.weight_nanokg = previous
		live.condition = condition
		t.shell.render(); await t.frames(2)
		t.check("Capacity refusal, broken="+str(broken),"You cannot carry anymore stuff.",ui.feedback)
		if ui.feedback.is_empty(): return
		await t.stock_capture("direct-full-broken" if broken else "direct-weight_nanokg")
		await t.pointer_button("notice/dismiss")
	t.check("Refusals preserve custody, bindings and cues",[item,serial,revision,cues],
		[t.core.items.inspect(ui.context.session,item.id).record,t.core.items.collections._serial,ui._equipment.revision,art.equip_submissions])

static func coin_recovery(t: RefCounted, ui: RefCounted, gear: Dictionary, source: Dictionary, participant: Consequence) -> bool:
	var items: RefCounted = t.core.items
	var moves: RefCounted = t.core.interactions
	var art: RefCounted = t.host.controller.providers.inventory_art
	var owner: Object = ui.requester.get_ref()
	var point := Vector3(source.placement[0],source.placement[1]+0.12,source.placement[2])
	var coin: Dictionary = gear.money
	var original: Dictionary = ui._capture(coin,ui.context.remote)
	var serial: int = items.collections._serial
	var receipts := [items.collections._receipts.keys(),items.collections._delivery_owners.keys()]
	var cues: int = art.pickup_submissions
	var start: int = Currency.snapshot(ui).quantity
	participant.restricted = true
	t.check("Shop facts cannot authorize Equip",false,ui.activate(original).ok)
	participant.restricted = false
	await t.close_inventory_gold()
	t.check("Closed access",false,ui.activate(original).ok)
	if not await t.open_target(point): return false
	await t.pointer_button("mode-equip")
	t.check("Replaced lease rejects old selection",false,moves.loot_selection_current(owner,original))
	var selected: Dictionary = ui._capture(coin,ui.context.remote)
	participant.during_access = moves.close_world.bind(owner,ui.context.world_access)
	t.check("Lease lost in access callback",false,ui.activate(selected).ok)
	await t.close_inventory_gold()
	t.check("No failed acquisitions",[[coin],0,serial,cues],[t.coin_entries(source.container),participant.applications,items.collections._serial,art.pickup_submissions])
	if not t.result().ok or not await t.open_target(point): return false
	await t.pointer_button("mode-equip")
	var stale: Dictionary = ui._capture(coin,ui.context.remote)
	await t.pointer_button(button(coin))
	t.check("Committed with lost acknowledgement",[1,1,serial+1,start+4,cues+1,"stale_ui"],
		[participant.applications,moves.pending_followups().size(),items.collections._serial,Currency.snapshot(ui).quantity,art.pickup_submissions,ui.activate(stale).kind])
	if not t.result().ok: return false
	var fact: Dictionary = participant.accepted.request
	t.check("Full acquisition packet",[coin.id,4,ui.context.inventory,coin.custody],[fact.item,fact.quantity,fact.destination,fact.source])
	await t.close_inventory_gold()
	t.shell.pause(); t.shell.render(); await t.frames(3)
	# Native capture also requires the real WORLD provider and a paused game.
	# Isolate the handoff gate from those independent preconditions.
	moves._provider = weakref(t.core.world)
	t.check("SAVE waits for acquisition",false,moves.persistence.capture_records(t.core.provider,ui.context.session).ok)
	moves._provider = weakref(participant)
	for lose in [true,false]:
		participant.lose = lose
		if not t.select_control("Retry item handoff"): return false
		t.shell.render(); await t.frames(3)
		t.check("Pause retries delivery only",[lose,1,serial+1,start+4,cues+1],[moves.has_pending_followups(),participant.applications,items.collections._serial,Currency.snapshot(ui).quantity,art.pickup_submissions])
	moves._provider = weakref(t.core.world)
	t.check("Release collection receipt and SAVE gate",[receipts,true,"",0],[[items.collections._receipts.keys(),items.collections._delivery_owners.keys()],moves.persistence.capture_records(t.core.provider,ui.context.session).ok,moves._permit_lease,moves._permit_binding])
	moves._provider = weakref(participant)
	t.select_control("Resume"); await t.frames(3)
	if not t.result().ok or not await t.open_target(point): return false
	await t.pointer_button("mode-equip")
	return true

static func recovery(t: RefCounted, ui: RefCounted, item: Dictionary, participant: Consequence) -> void:
	var items: RefCounted = t.core.items
	var moves: RefCounted = t.core.interactions
	var serial: int = items.collections._serial
	var previous: Array = items.equipment._receipts.keys()
	var request: Dictionary = ui.context.duplicate(true)
	request.source = request.remote
	request.merge({"request":1,"action":"equip","id":item.id,"item_revision":item.revision})
	var owner: Object = ui.requester.get_ref()
	t.check("Malformed action ID rejected","invalid_request",moves.equip_loot(owner,ui.context.world_access,request).kind)
	t.check("Participant refusal is distinct from capacity","Equipment unavailable.",moves.transfer_feedback(owner,ui.context.world_access,
		{"kind":"admission_rejected","reason":"Equipment unavailable."},1,true))
	items.equipment.hold = true
	await t.pointer_button(button(item))
	t.check("Committed equipment waits before QUEST",[serial+1,true,true,0],[items.collections._serial,
		items.inspect(ui.context.session,item.id).record.state.equipped,moves.has_pending_followups(),participant.applications])
	if not t.result().ok: return
	await t.close_inventory_gold()
	t.check("Recovery independent of pane",true,moves._lease.is_empty())
	t.check("Still blocked by equipment",false,moves.retry_followups().ok)
	items.equipment.hold = false
	t.check("Missing QUEST acknowledgement retained",false,moves.retry_followups().ok)
	t.check("QUEST was reached",true,participant.accepted.has("request"))
	if not participant.accepted.has("request"): return
	t.check("QUEST receives the acquisition once",[1,item.id,1,ui.context.inventory],
		[participant.applications,participant.accepted.request.item,participant.accepted.request.quantity,participant.accepted.request.destination])
	participant.lose = false
	t.check("Finish exact delivery",true,moves.retry_followups().ok)
	t.check("Retry after release",true,moves.retry_followups().ok)
	t.check("No replay or retained delivery",[serial+1,1,previous,false],
		[items.collections._serial,participant.applications,items.equipment._receipts.keys(),moves.has_pending_followups()])
	if not t.result().ok: return
	# Drop an ordinary carried weapon. The last item commits before closing,
	# but the empty pile must wait until the equipment participant finishes.
	moves._provider = weakref(t.core.world)
	t.key(KEY_B,true); await t.frames(2); t.key(KEY_B,false); t.shell.render(); await t.frames(2)
	var candidates: Array = items.collections._records(ui.context.inventory).filter(func(v): return v.kind == "weapon" and not v.state.equipped)
	t.check("Carried weapon for ground recovery",true,ui.active() and not candidates.is_empty())
	if not t.result().ok: return
	var weapon: Dictionary = candidates[0]
	ui.set_mode("remove")
	var dropped: Dictionary = ui.activate(ui._capture(weapon,ui.context))
	t.check("New ground lease",true,dropped.ok and ui.context.has("world_access"))
	if not t.result().ok: return
	t.shell.render(); await t.frames(2)
	await t.pointer_button("mode-equip")
	t.check("Single ground weapon visible",true,ui.buttons.has(button(weapon)))
	if not ui.buttons.has(button(weapon)): return
	await right_click(t,weapon)
	var carried: Dictionary = items.inspect(ui.context.session,weapon.id).record
	t.check("Alternate in Equip just takes",["equip",ui.context.inventory,false],[ui.mode,carried.custody.container,carried.state.equipped])
	if not t.result().ok: return
	ui.set_mode("remove")
	t.check("Return to ground",true,ui.activate(ui._capture(carried,ui.context)).ok)
	if not t.result().ok: return
	t.shell.render(); await t.frames(2)
	items.equipment.hold = true
	await right_click(t,weapon)
	await t.close_inventory_gold()
	t.check("Empty pile waits for equipment",[true,true,true],[moves.has_pending_followups(),t.core.world.piles.records.has(dropped.pile.id),items.inspect(ui.context.session,weapon.id).record.state.equipped])
	items.equipment.hold = false
	t.check("Delayed release collects empty pile",[true,false],[moves.retry_followups().ok,t.core.world.piles.records.has(dropped.pile.id)])

static func right_click(t: RefCounted, item: Dictionary) -> void:
	var control: Button = t.shell.inventory_view.buttons[button(item)]
	var point := control.get_global_rect().get_center()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = pressed
		event.position = point; event.global_position = point
		t.host.get_viewport().push_input(event,true); await t.frames(2)
	t.shell.render(); await t.frames(2)

static func run(t: RefCounted) -> void:
	check_policy(t)
	if not t.result().ok: return
	var source: Dictionary = t.focus_record()
	t.check("Direct source exists",false,source.is_empty())
	if source.is_empty(): return
	var gear := {}
	for item: Dictionary in t.core.items.collections._records(source.container): gear[item.kind] = item
	t.check("Direct equipment fixture",true,gear.has_all(KINDS) and gear.has("money"))
	if not gear.has_all(KINDS) or not gear.has("money"): return
	var participant := Consequence.new()
	if t.stage in ["direct-recovery","direct-refusal-retry"]:
		participant.world = t.core.world
		t.core.interactions._provider = weakref(participant)
	t.key(KEY_S,true); await t.frames(16); t.key(KEY_S,false); await t.frames(3)
	if not await t.open_target(Vector3(source.placement[0],source.placement[1]+0.12,source.placement[2])): return
	var ui: RefCounted = t.shell.inventory_view
	t.check("Starts in Remove","remove",ui.mode)
	await t.pointer_button("mode-equip")
	for item: Dictionary in gear.values():
		t.check("Available "+item.kind,true,ui.buttons.has(button(item)))
		if not ui.buttons.has(button(item)): return
	if t.stage == "direct-recovery":
		if not await coin_recovery(t,ui,gear,source,participant): return
		participant = Consequence.new()
		participant.world = t.core.world
		t.core.interactions._provider = weakref(participant)
		await recovery(t,ui,gear.weapon,participant)
		return
	if t.stage in ["direct-writer","direct-refusal-writer"]:
		await refusals(t,ui,gear.weapon)
		if not t.result().ok: return
	if t.stage.begins_with("direct-refusal-"):
		await refused_pickups(t,ui,gear,participant)
		return
	if t.stage == "direct-writer":
		var dagger: Array = t.core.items.collections._records(ui.context.inventory).filter(func(v): return v.profile == "dfu-item-113" and v.material == "steel")
		t.check("Slot conflict fixture",1,dagger.size())
		if not t.result().ok: return
		await t.pointer_button("item-carried-item-"+dagger[0].id.number)
		var occupied: Dictionary = ui._equipment.duplicate(true)
		var r: Dictionary = ui.context.duplicate(true)
		r.source = r.remote
		r.erase("world_access"); r.erase("remote")
		r.merge({"request":ui._request_id(),"action":"equip","id":gear.weapon.id,"item_revision":gear.weapon.revision,
			"equipment_revision":occupied.revision,"slot":"right-hand","displace":false})
		var blocked: Dictionary = t.core.interactions.equip_loot(ui.requester.get_ref(),ui.context.world_access,r)
		t.check("Refused displacement never picks up",["displacement_denied",gear.weapon,occupied],[blocked.kind,t.core.items.inspect(ui.context.session,gear.weapon.id).record,ui._equipment])
		if not t.result().ok: return
		# Restore the free main hand. Otherwise automatic placement chooses
		# the off hand for the katana and the shield correctly displaces it.
		var equipped: Dictionary = t.core.items.inspect(ui.context.session,dagger[0].id).record
		t.check("Release conflict fixture",true,ui.activate(ui._capture(equipped,ui.context,"right-hand")).ok)
		t.shell.render(); await t.frames(3)
		if not t.result().ok: return
	await t.pointer_button("mode-remove")
	await right_click(t,gear.money)
	t.check("Stack right-click still opens quantity",gear.money.id,ui.quantity_draft.get("id"))
	if not t.result().ok: return
	ui.cancel_quantity(); t.shell.render(); await t.frames(2)
	if t.stage == "direct-mod":
		await right_click(t,gear.armor)
		t.check("Installed policy preserves Quantity on eligible armor",gear.armor.id,ui.quantity_draft.get("id"))
		if not t.result().ok: return
		ui.cancel_quantity(); t.shell.render(); await t.frames(2)
	var allowed: Array = t.core.interactions.policy().record.value.equip_from_loot
	var art: RefCounted = t.host.controller.providers.inventory_art
	var receipts: Array = t.core.items.equipment._receipts.keys()
	var ids := {}
	var costs := {}
	for kind: String in KINDS:
		var item: Dictionary = gear[kind]
		var alternate: bool = kind == "weapon" and t.stage != "direct-mod"
		if not alternate and ui.mode != "equip": await t.pointer_button("mode-equip")
		var captured: Dictionary = ui._capture(item,ui.context.remote)
		var serial: int = t.core.items.collections._serial
		var revision: int = ui._equipment.revision
		var cues: int = art.equip_submissions
		if alternate: await right_click(t,item)
		else: await t.pointer_button(button(item))
		if kind not in allowed:
			t.check("Disabled "+kind+" stays remote",["Take this item before equipping it.",item,revision,cues,serial],
				[ui.feedback,t.core.items.inspect(ui.context.session,item.id).record,ui._equipment.revision,art.equip_submissions,t.core.items.collections._serial])
			if not t.result().ok: return
			await t.stock_capture("direct-disabled-"+kind)
			await t.pointer_button("notice/dismiss")
			await t.pointer_button("mode-remove")
			await t.pointer_button(button(item))
			if kind == "clothing": await t.pointer_button("filter-misc")
			await t.pointer_button("mode-equip")
			var carried: String = "item-carried-item-"+item.id.number
			t.check("Can still take "+kind,true,ui.buttons.has(carried))
			if not ui.buttons.has(carried): return
			ui.buttons[carried].grab_focus(); await t.frames(3)
			await t.pointer_button(carried)
		var actual: Dictionary = t.core.items.inspect(ui.context.session,item.id).record
		costs[kind] = t.core.items.collections._serial-serial
		t.check(kind+" carried and worn",[true,ui.context.inventory,item.condition,item.visual,revision+1,cues+1],
			[actual.state.equipped,actual.custody.container,actual.condition,actual.visual,ui._equipment.revision,art.equip_submissions])
		t.check(kind+" one commit for direct pickup",1 if kind in allowed else 2,costs[kind])
		t.check(kind+" stable pane, no replay",["remove" if alternate else "equip","",false,"stale_ui"],[ui.mode,ui.feedback,ui.buttons.has(button(item)),ui.activate(captured).kind])
		if not t.result().ok: return
		ids[kind] = item.id
	t.observations.equipment_commits = costs
	t.check("Only coins left",[gear.money],t.core.items.collections._records(source.container))
	t.check("Fresh doll layers",["shirt","right-hand","left-hand"],ui._pane_nodes.paperdoll.pose.draw_order)
	t.check("Released delivery",[false,receipts],[t.core.interactions.has_pending_followups(),t.core.items.equipment._receipts.keys()])
	await t.stock_capture("direct-worn")
	var before: Dictionary = Currency.snapshot(ui)
	var capacity: Dictionary = t.core.items.capacity.projection(ui.requester.get_ref(),ui.context,ui.context.inventory)
	var commits: int = t.core.items.collections._serial
	var worn: Dictionary = ui._equipment.duplicate(true)
	var sounds := [art.pickup_submissions,art.equip_submissions]
	var stale: Dictionary = ui._capture(gear.money,ui.context.remote)
	t.check("Four physical coins",[4,1,2500000],[gear.money.quantity,gear.money.money.value,gear.money.weight_nanokg])
	t.check("No implicit Take into explicit slot",false,ui.activate(stale.merged({"slot":"right-hand"},true)).ok)
	t.shell.render(); await t.frames(3)
	if not ui.feedback.is_empty(): await t.pointer_button("notice/dismiss")
	await t.pointer_button(button(gear.money))
	if t.stage == "direct-mod":
		t.check("Installed restriction keeps coins remote",["Take this item before equipping it.",[gear.money],commits,sounds[0]],[ui.feedback,t.coin_entries(source.container),t.core.items.collections._serial,art.pickup_submissions])
		if not t.result().ok: return
		await t.pointer_button("notice/dismiss")
		await t.pointer_button("mode-remove")
		await t.pointer_button(button(gear.money))
	var after: Dictionary = Currency.snapshot(ui)
	var load_after: Dictionary = t.core.items.capacity.projection(ui.requester.get_ref(),ui.context,ui.context.inventory)
	t.check("Original row retired","stale_ui",ui.activate(stale).kind)
	t.check("Last stack, one checked pickup",["remove" if t.stage == "direct-mod" else "equip","Took 4.","",[],commits+1,worn],
		[ui.mode,ui.notice,ui.feedback,t.core.items.collections._records(source.container),t.core.items.collections._serial,ui._equipment])
	t.check("Four coins add ten grams without mixing origins",[4,10000000,10000000,before.records[0],2,gear.money.origin],
		[after.quantity-before.quantity,after.weight-before.weight,(load_after.load-capacity.load)*int(capacity.accounting.quantum_nanokg),after.records[0],after.records.size(),after.records.back().origin])
	t.check("One resolved clink and no equip sound",[sounds[0]+1,sounds[1],"inventory.trade.paper" if t.stage == "direct-loose" else "inventory.coin.pickup"],[art.pickup_submissions,art.equip_submissions,art.last_pickup_target])
	t.check("Hidden primary and depleted remote",false,ui.buttons.has(button(gear.money)) or ui.buttons.has("item-carried-stack-"+after.records[0].id.number))
	await t.close_inventory_gold()
	if t.stage == "direct-writer" and t.result().ok:
		var branch: Dictionary = await t.treasure_branch("direct")
		if branch.is_empty(): return
		branch.gear = ids
		branch.balance = after.quantity
		branch.container = source.container
		t.write(t.sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":{"direct":branch}}).get_string_from_utf8())

static func refused_pickups(t: RefCounted, ui: RefCounted, gear: Dictionary, participant: Consequence) -> void:
	var moves: RefCounted = t.core.interactions
	var items: RefCounted = t.core.items
	var art: RefCounted = t.host.controller.providers.inventory_art
	var published: Dictionary = moves.policy().record
	var allowed: Array = {"direct-refusal-mod":["broken"],"direct-refusal-loose":["career_restriction"]}.get(t.stage,["broken","career_restriction"])
	t.check("Refused pickup reasons",allowed,published.value.take_on_equip_refusal)
	if t.stage in ["direct-refusal-mod","direct-refusal-loose"]:
		t.check("Refused pickup provider","@loose" if t.stage.ends_with("-loose") else "direct.loot",published.fields.take_on_equip_refusal.provider)
	var dagger: Array = items.collections._records(ui.context.inventory).filter(func(v): return v.profile == "dfu-item-113" and v.material == "steel")
	t.check("Existing weapon available",1,dagger.size())
	if not t.result().ok: return
	await t.pointer_button("item-carried-item-"+dagger[0].id.number)
	t.check("Dagger already equipped",true,items.inspect(ui.context.session,dagger[0].id).record.state.equipped)
	if not t.result().ok: return
	var receipts := [items.collections._receipts.keys(),items.collections._delivery_owners.keys(),items.equipment._receipts.keys()]
	var prior: Dictionary = ui._equipment.duplicate(true)
	var preparation: Dictionary = t.core.player_combat.hand_preparation(ui.context.session,ui.context.actor)
	var cues: int = art.equip_submissions
	# The stock Mage cannot use long blades or tower shields. Keep this
	# controlled input scoped to the inventory actions, never the save.
	var actor: Dictionary = t.core.actors._actors[ui.context.actor].record
	var career: String = actor.career
	actor.career = "class-00"
	var traits: Dictionary = t.core.actors.equipment_projection(ui.context.session,ui.context.actor)
	t.check("Actual Mage restrictions",true,traits.ok and traits.restrictions.has("forbidden_weaponry/long_blade") and traits.restrictions.has("forbidden_shield/tower"))
	var ids := {}
	for kind: String in KINDS:
		if not t.result().ok: break
		var item: Dictionary = gear[kind]
		ids[kind] = item.id
		var broken := kind != "armor"
		if broken: items._possessions[items._id_key(item.id)].condition = 0
		if kind == "weapon": await t.pointer_button("mode-remove")
		elif ui.mode != "equip": await t.pointer_button("mode-equip")
		if kind == "clothing": await t.pointer_button("filter-misc")
		var before: Dictionary = items.inspect(ui.context.session,item.id).record
		var stale: Dictionary = ui._capture(before,ui.context.remote)
		var serial: int = items.collections._serial
		var take: bool = ("broken" if broken else "career_restriction") in allowed
		if kind == "weapon": await right_click(t,item)
		else: await t.pointer_button(button(item))
		var actual: Dictionary = items.inspect(ui.context.session,item.id).record
		var expected := before.duplicate(true)
		if take:
			expected.custody = dagger[0].custody.duplicate(true)
			expected.revision += 1
		t.check(kind+" intact and unequipped",expected,actual)
		t.check(kind+" pickup count",int(take),items.collections._serial-serial)
		t.check(kind+" no displacement, delay or sound",[prior,preparation,cues],[ui._equipment,t.core.player_combat.hand_preparation(ui.context.session,ui.context.actor),art.equip_submissions])
		t.check(kind+" cannot replay old click","stale_ui",ui.activate(stale).kind)
		if t.stage == "direct-refusal-retry":
			t.check("Unfinished pickup takes priority",[true,1,""],[moves.has_pending_followups(),participant.applications,ui.feedback])
			break
		var message: String = "Your class prohibits\nyou from equipping this."
		if broken: message = ("Katana" if kind == "weapon" else "Day Gown")+" is broken."
		t.check(kind+" refusal",message,ui.feedback)
		if not t.result().ok: break
		await t.stock_capture("refused-"+kind)
		await t.pointer_button("notice/dismiss")
		t.check(kind+" current grids after dismissal",[not take,take],[ui.buttons.has(button(item)),ui.buttons.has("item-carried-item-"+item.id.number)])
		t.check(kind+" delivery retired",receipts,[items.collections._receipts.keys(),items.collections._delivery_owners.keys(),items.equipment._receipts.keys()])
	actor.career = career
	if not t.result().ok: return
	await t.close_inventory_gold()
	if t.stage == "direct-refusal-retry":
		var serial: int = items.collections._serial
		t.check("Retry before acknowledgement",false,moves.retry_followups().ok)
		participant.lose = false
		t.check("Pickup settles after close",true,moves.retry_followups().ok)
		t.check("One acquisition only",[1,gear.weapon.id,ui.context.inventory,1,serial,false],
			[participant.applications,participant.accepted.request.item,participant.accepted.request.destination,participant.accepted.request.quantity,items.collections._serial,moves.has_pending_followups()])
		t.check("Collection and equipment delivery cleared",receipts,[items.collections._receipts.keys(),items.collections._delivery_owners.keys(),items.equipment._receipts.keys()])
	if t.stage == "direct-refusal-writer" and t.result().ok:
		var branch: Dictionary = await t.treasure_branch("refused")
		if branch.is_empty(): return
		branch.gear = ids
		t.write(t.sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":{"refused":branch}}).get_string_from_utf8())

static func restored(t: RefCounted, saved: Dictionary) -> void:
	var ui: RefCounted = t.shell.inventory_view
	for kind: String in KINDS:
		var read: Dictionary = t.core.items.inspect(ui.context.session,saved.gear[kind])
		var worn: bool = t.stage == "direct-reader"
		t.check("Restored "+kind+" custody and equipment",true,read.ok and read.record.state.equipped == worn and read.record.custody.container == ui.context.inventory)
		if not worn and kind != "armor" and read.ok: t.check("Restored broken "+kind,0,read.record.condition)
	if t.stage == "direct-reader":
		t.check("Settled balance and depleted treasure",[int(saved.balance),[]],[Currency.snapshot(ui).quantity,t.core.items.collections._records(saved.container)])
	t.check("No replay on load",[0,0,false],[t.host.controller.providers.inventory_art.pickup_submissions,t.host.controller.providers.inventory_art.equip_submissions,t.core.interactions.has_pending_followups()])

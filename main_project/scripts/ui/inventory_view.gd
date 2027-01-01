extends RefCounted
const Currency = preload("res://scripts/ui/inventory_currency.gd")
const Classic = preload("res://scripts/ui/inventory_classic.gd")
## Stock UI-013. Modes and selections are UI state; only ITEM commits mutations.
## Context is an explicit composition binding, never a global player lookup.
var shell: RefCounted
var requester: WeakRef
var _quantity_overlay: Control
var context := {}
var layer := ""
var trading := false
const Review = preload("res://scripts/ui/trade_review.gd")
var trade_panel := {}
var trade_details := false
var trade_index := 0
var trade_key := 0
var mode := "info"
var category := "equipment"
var notice := ""
var world_transfer_notice := "" # Reserved for explicit view notices; transfers keep hover details.
var selection := {}
var hovered := {}
var quantity_draft := {}
var buttons := {}
var _generation := 0
var _serial := 0
var _focus := "filter-equipment"
var _scroll := {}
var _scrollers := {}
var _quantity: LineEdit
var _quantity_surface := {}
var _equipment := {}
var _names := {}
var _name_epoch := ""
var _presentation := {}
var _pane_nodes := {}
var feedback := ""
var _feedback_focus := ""
var _item_message := false
var _recipe_detail := ""
var _classic := false
var _mode_context := []
var navigation_focus := false
var _input: Node
var _sounded := {}
var _condition_notices := {}

func _name(record: Dictionary) -> String:
	return _name_facts(record).name

func _name_facts(record: Dictionary) -> Dictionary:
	var utility: Dictionary = shell.core.items.utility.disclosure(record,shell.host.controller.providers.presentation.locale if shell.host.controller.providers.presentation != null else "en")
	# DFU suppresses material on unidentified items. Once identified, the
	# regular power name occupies the usual localized material format slot.
	var power: String = utility.get("power","") if utility.ok else ""
	if utility.ok and utility.get("applicable",false) and power.is_empty(): return {"ok":true,"base":utility.name,"name":utility.name,"material":""}
	var definitions: RefCounted = shell.core.items.definitions
	var text: RefCounted = shell.host.controller.providers.presentation
	var epoch := JSON.stringify([context.get("session"),definitions.content_ticket(),text.locale if text != null else "en",text.generation if text != null else 0])
	if epoch != _name_epoch: _names.clear(); _name_epoch = epoch
	# Disclosure comes from this locked content generation, never an identified
	# flag or hidden effects. Cache contains current presentation combinations only.
	var key := JSON.stringify([record.profile,record.kind,record.category,record.material,record.quantity == 1,power])
	if not _names.has(key): _names[key] = preload("res://scripts/ui/inventory_names.gd").resolve(definitions,text,record,utility.name if not power.is_empty() else "")
	return _names[key].duplicate()

func _init(session_shell: RefCounted) -> void:
	shell = session_shell
	_input = preload("res://scripts/ui/inventory_input.gd").new()
	_input.bind(self); shell.host.add_child(_input)
	shell.core.retiring.connect(_retire)
	shell.core.items.condition.notice_ready.connect(_condition_notice)
	shell.host.resized.connect(_resized)
	shell.host.get_window().size_changed.connect(_resized)

func _condition_notice(event: Dictionary) -> void:
	if event.session != context.get("session") or event.actor != context.get("actor") or _condition_notices.has(event.operation): return
	_condition_notices[event.operation] = true
	if active():
		feedback_message(event.text)
		refresh()

func _resized() -> void:
	if active(): refresh()
func bind(owner: Object, value: Dictionary) -> Dictionary:
	if not layer.is_empty() and shell.windows.layers().any(func(entry: Dictionary): return entry.id == layer): return {"ok":false,"kind":"inventory_context_busy","reason":"Close the current inventory before binding a different context."}
	var checked: Dictionary = shell.core.items.equipment.projection(owner,value)
	if not checked.ok: return checked
	return _bind_model(owner,value)

func bind_native(owner: Object, value: Dictionary, packet: Dictionary) -> Dictionary:
	var checked: Dictionary = shell.core.items.equipment.native_view(owner,value,packet)
	if not checked.ok: return checked
	return _bind_model(owner,value)

func _bind_model(owner: Object, value: Dictionary) -> Dictionary:
	var presentation: Dictionary = shell.core.items.definitions.query("item.equipment","profiles","stock-view")
	if not presentation.ok: return presentation
	requester = weakref(owner)
	context = value.duplicate(true)
	world_transfer_notice = ""
	_generation += 1
	_presentation = presentation.record.value.duplicate(true)
	_sounded.clear()
	hovered.clear()
	selection.clear()
	quantity_draft.clear()
	feedback = ""
	_recipe_detail = ""
	return {"ok":true}
func _retire(scope: String) -> void:
	if context.get("session") != scope: return
	_mode_context.clear()
	_release_quantity_surface()
	_names.clear(); _name_epoch = ""
	trading = false
	trade_panel = {}
	trade_key = 0
	context.clear()
	world_transfer_notice = ""
	_condition_notices.clear()
	hovered.clear()
	_sounded.clear()
	selection.clear()
	quantity_draft.clear()
	feedback = ""
	_recipe_detail = ""
	layer = ""
	_generation += 1
func active() -> bool:
	return not layer.is_empty() and shell.windows.top().get("id") == layer and context.get("session") == shell.core.snapshot().session
func open() -> Dictionary:
	if requester == null or requester.get_ref() == null or context.is_empty(): return {"ok":false,"kind":"unavailable","reason":"An admitted actor inventory is unavailable."}
	var checked: Dictionary = shell.core.items.equipment.projection(requester.get_ref(),context)
	if not checked.ok: return checked
	if active(): return {"ok":true,"kind":"unchanged"}
	var opened: Dictionary = shell.windows.open("inventory",context.session,{"screen":"inventory.stock-v1"})
	if opened.kind != "applied": return opened.merged({"ok":false})
	layer = opened.id
	trade_panel = {}
	trade_key = 0
	trading = shell.core.world.trade.active()
	mode = _presentation.get("carried_mode","info") if not context.has("remote") else "info"
	category = inventory_options().default_category
	hovered.clear()
	feedback = ""
	_recipe_detail = ""
	selection.clear()
	quantity_draft.clear()
	_scroll.clear()
	_focus = "filter-"+category
	_generation += 1
	notice = "Select an action mode, then an item."
	world_transfer_notice = ""
	shell.schedule_render()
	return {"ok":true,"kind":"opened"}
func close() -> void:
	if not active(): return
	if shell.lantern_picker.active(): shell.lantern_picker.close(); return
	if not trade_panel.is_empty(): trade_reply(trade_panel.token,false); return
	if not feedback.is_empty(): dismiss_feedback(); return
	_mode_context.clear()
	_release_quantity_surface()
	quantity_draft.clear()
	var closed: Dictionary = shell.windows.close(layer)
	if trading:
		trading = false
		shell.core.world.trade.close()
		selection.clear()
		hovered.clear()
	if closed.kind == "applied" and is_instance_valid(shell.gameplay_hud):
		shell.gameplay_hud.inventory_closed(requester.get_ref(),context)
	world_transfer_notice = ""
	layer = ""
	if context.has("world_access"):
		shell.core.interactions.close_world(requester.get_ref(),context.world_access)
		context.erase("world_access"); context.erase("remote")
## MOVE already revoked this exact lease. Keep the backpack and its focus,
## dismiss the old draft and invalidate even queued local deposit controls.
func expire_remote(scope: String, lease: String) -> void:
	if context.get("session") != scope or context.get("world_access") != lease: return
	_generation += 1
	context.erase("world_access")
	context.erase("remote")
	if not quantity_draft.is_empty():
		var prompt: String = quantity_draft.prompt
		quantity_draft.clear()
		_release_quantity_surface()
		shell.windows.retire_layer(prompt,scope)
	selection.clear()
	hovered.clear()
	feedback = ""
	notice = ""
	world_transfer_notice = ""
	_focus = "filter-"+category
	refresh()

func _request_id() -> String:
	_serial += 1
	return "inventory-ui-"+layer+"-"+str(_serial)
func _capture(record: Dictionary, pane: Dictionary, slot := "") -> Dictionary:
	if trading: pane = {"inventory":record.custody.container,"context":record.custody.context}
	var remote: bool = pane.inventory != context.inventory
	var destination: Dictionary = context.inventory if remote else context.get("remote",{}).get("inventory",{})
	var captured := {"session":context.session,"context":pane.context,"inventory":pane.inventory.duplicate(true),"destination":destination.duplicate(true),"id":record.id.duplicate(true),"item_revision":record.revision,"quantity":record.quantity,"equipment_revision":_equipment.revision,"actor":context.actor,"layout":context.layout,"slot":slot,"request":_request_id(),"generation":_generation,"layer":layer,"remote":remote,
		"binding":shell.core.interactions.player_inventory_binding(),"content":shell.core.items.definitions.content_ticket(),
		"world_access":context.get("world_access",""),"render_generation":shell.host.render_generation,"window_generation":shell.windows.context_generation}
	if trading:
		captured["merchant"] = shell.core.world.trade.sequence()
		captured["draft"] = shell.core.world.trade._draft
	if record.kind == "oil" or record.state.resources.has("fuel"):
		captured.portable = "oil" if record.kind == "oil" else "light"
		captured.label = _name(record)
		captured.burn_revision = shell.core.items.quick_revision()
		captured.burn_serial = shell.core.items.inventory_revision()
	return captured

func _current(target: Dictionary) -> bool:
	return active() and target.get("generation") == _generation and target.get("session") == context.get("session") and target.get("layer") == layer
func select(target: Dictionary) -> void:
	if _current(target): selection = target.duplicate(true)
func gold() -> void:
	if trading: return
	if not active() or not feedback.is_empty(): return
	if currency_policy().get("mode") == "balance":
		var coins: Dictionary = Currency.snapshot(self)
		if not coins.ok: feedback_message("Current coins unavailable."); refresh(); return
		var target := {"session":context.session,"context":context.context,"inventory":context.inventory.duplicate(true),"destination":context.get("remote",{}).get("inventory",{}),"id":{},"item_revision":0,"quantity":0,"generation":_generation,"layer":layer,"remote":false}
		if not coins.records.is_empty(): target = _capture(coins.records[0],context)
		target["quantity_action"] = "gold"; target["coin_profile"] = coins.profile; target["selection"] = coins.selection
		target.quantity = mini(coins.quantity,shell.core.items.collections.LIMIT); target["gold_amount"] = coins.quantity
		quantity_draft = target
		var opened: Dictionary = shell.windows.open("inventory-quantity",context.session,{"screen":"inventory.quantity-v1"})
		quantity_draft["prompt"] = opened.get("id",""); quantity_draft["quantity_request"] = _request_id(); quantity_draft["raw_text"] = "0"
		hovered = {"gold":true}; shell.schedule_render(); return
	category = "gold"; mode = "drop"; _scroll.clear()
	notice = "Carried coins: "+coin_balance_text()+". Select carried coins to drop a quantity. Use Remove to deposit into the open container."
	world_transfer_notice = ""
	refresh()
func currency_policy() -> Dictionary: return Currency.policy(self)
func gold_hover_text() -> String: return Currency.carried(self)
func coin_balance_text() -> String:
	var wallet: Dictionary = shell.core.items.money.wallet(requester.get_ref(),context,context.inventory)
	if not wallet.ok: return "Coins unavailable"
	var labels := {}
	for denomination: String in wallet.counts:
		var display: Dictionary = shell.core.items.definitions.query("item.capacity-tender","profiles","display-"+denomination)
		var policy: Dictionary = shell.core.items.capacity.policy(denomination,"denomination")
		if display.ok and policy.ok:
			var label: Dictionary = shell.host.controller.providers.presentation.phrase(display.record.value.unit_label)
			if label.ok: labels[policy.value.unit] = label.text
	var parts := PackedStringArray()
	for unit: String in wallet.totals: parts.append(str(wallet.totals[unit])+" "+str(labels.get(unit,unit)))
	return " · ".join(parts) if not parts.is_empty() else "0 coins"
## Rows and slot callbacks read the current mode at activation. Reuse them
## only while the exact painted window, category and owner data are current.
func _mode_basis(capacity: Dictionary = {}) -> Array:
	var owner: Object = requester.get_ref()
	if not is_instance_valid(owner): return []
	# A provider may change access or a carry modifier without an ITEM
	# operation. Reuse the projection from painting, then ask for current
	# values on a mode press. Keep no provider or actor snapshot in the UI.
	if capacity.is_empty():
		capacity = shell.core.items.capacity.projection(owner,{"session":context.session,"context":context.context},context.inventory)
	if not capacity.ok and capacity.get("kind") != "capacity_unbound": return []
	var text: RefCounted = shell.host.controller.providers.presentation
	return [_generation,shell.host.render_generation,shell.windows.context_generation,category,
		shell.core.items.inventory_revision(),shell.core.items.definitions.content_ticket(),
		owner.collection_revision(),capacity.get("capacity"),capacity.get("snapshot",{}).get("revision"),
		text.generation if text != null else 0,text.locale if text != null else ""]

func set_mode(value: String) -> void:
	if trading:
		if value in ["info","select"]:
			mode = value
			refresh()
		return
	if value not in ["info","equip","remove","transfer","use"]: return
	mode = value
	var clear_notice := not world_transfer_notice.is_empty()
	world_transfer_notice = ""
	notice = "Mode: "+value.capitalize()
	if _classic and active() and not clear_notice and feedback.is_empty() and quantity_draft.is_empty() \
			and not _mode_context.is_empty() and _mode_context == _mode_basis() and Classic.update_mode(self):
		return
	refresh()
func refresh() -> void:
	_mode_context.clear()
	for key in _scrollers:
		if is_instance_valid(_scrollers[key]): _scroll[key] = _scrollers[key].scroll_vertical
	if active(): shell.schedule_render()
func alternate_loot_action(target: Dictionary) -> bool:
	return _current(target) and mode in ["equip","remove"] and target.remote and target.quantity == 1 and context.has("world_access") and shell.core.interactions.loot_action(requester.get_ref(),target,true) == "equip"

func _quantity_moves(target: Dictionary) -> bool:
	if target.destination.is_empty(): return false
	if mode in ["remove","transfer"]: return true
	return mode == "equip" and target.remote and context.has("world_access") and shell.core.interactions.loot_action(requester.get_ref(),target) == "take"

func activate_grid(target: Dictionary) -> void:
	select(target)
	if Input.is_key_pressed(KEY_CTRL) and (_quantity_moves(target) or mode in ["remove","transfer"]):
		open_quantity(target)
	else: activate(target)

func activate(target: Dictionary, quantity := -1, fitting := false, alternate := false) -> Dictionary:
	if not _current(target): return {"ok":false,"kind":"stale_ui"}
	if shell.lantern_picker.active() or not feedback.is_empty(): return {"ok":false,"kind":"busy"}
	if trading: return trade_action(target,quantity)
	if target.remote and context.has("world_access"):
		if not shell.core.interactions.loot_selection_current(requester.get_ref(),target): return {"ok":false,"kind":"stale_world_access"}
		if alternate and not alternate_loot_action(target): return {"ok":false,"kind":"unauthorized_world_request"}
	if target.has("burn_revision"):
		var live: Dictionary = shell.core.items.quick_target(target,target.burn_revision,target.burn_serial)
		if live.is_empty():
			feedback_message(preload("res://scripts/ui/portable_light_text.gd").feedback(shell,{"kind":"stale_item"}))
			return {"ok":false,"kind":"stale_item"}
		target = live
	# The alternate gesture never changes the selected button. Each action
	# still goes through the regular equipment or transfer admission.
	var action := mode
	if alternate and (target.remote or not target.slot.is_empty()):
		if mode == "equip": action = "remove"
		elif mode == "remove": action = "equip"
	if action == "equip" and not target.remote and target.get("portable") == "light": action = "use"
	var owner: Object = requester.get_ref()
	var result := {}
	var equip_record := {}
	if action == "drop":
		if target.remote: return {"ok":false,"kind":"take_before_drop","reason":"Take these coins before dropping them."}
		return open_quantity(target)
	if action == "info":
		var read: Dictionary = shell.core.items.inspect(context.session,target.id)
		if not read.ok or read.record.revision != target.item_revision: result = {"ok":false,"kind":"stale_item"}
		else:
			var access: Dictionary = shell.core.items.collections.access(owner,{"session":target.session,"context":target.context},read.record)
			if not access.ok:
				notice = "This inventory is no longer accessible."
				if _classic: feedback_message(notice)
				refresh()
				return access
			# No semantic bindings, hidden knowledge, enchantment/curse data or
			# undisclosed contents reach inspection or hover presentation.
			notice = preload("res://scripts/ui/inventory_info.gd").describe(self,read.record)
			var instructions := ""
			if read.record.kind == "recipe":
				instructions = preload("res://scripts/data/alchemy.gd").recipe_text(read.record.state.contents,shell.core.items.definitions)
			feedback_message(notice,instructions,target.has("portable") or read.record.kind == "map")
			# The popup already owns this text. Duplicating a long edition in
			# the alternate frame's inline status expands its entire VBox.
			if not _classic: notice = ""
			return {"ok":true,"kind":"inspected"}
	elif action == "equip":
		var world_pickup: bool = context.has("world_access") and target.remote
		var sound_read: Dictionary = shell.core.items.inspect(context.session,target.id)
		if not sound_read.ok: result = sound_read
		elif world_pickup and target.quantity != sound_read.record.quantity: result = {"ok":false,"kind":"stale_item"}
		else:
			var r: Dictionary = context.duplicate(true)
			r.erase("remote")
			r.erase("world_access") # Only MOVE receives the world lease.
			r.merge({"request":target.request,"action":"unequip" if not target.remote and not target.slot.is_empty() and sound_read.record.state.equipped else "equip","id":target.id,"item_revision":target.item_revision,"equipment_revision":target.equipment_revision,"slot":target.slot,"displace":true},true)
			if target.remote: r.source = {"context":target.context,"inventory":target.inventory.duplicate(true)}
			if world_pickup:
				result = shell.core.interactions.equip_loot(owner,context.world_access,r)
				if result.get("loot_take",false):
					action = "remove"
					_pickup_feedback(result,sound_read.record)
				if result.ok and result.has("equip_refusal"):
					# Custody committed, but the item was not worn. Refresh both
					# grids behind the normal refusal dialog without an equip cue.
					var refusal: Dictionary = result.equip_refusal
					notice = preload("res://scripts/ui/inventory_info.gd").equip_refusal(self,sound_read.record,refusal.kind,refusal.reason)
					feedback_message(notice)
					return result
			else:
				result = shell.core.items.equipment.execute(owner,r)
				if result.ok: shell.core.items.equipment.release_delivery(owner,r)
			if not result.ok and action == "equip" and r.action == "equip": equip_record = sound_read.record
			if r.action == "equip" and sound_read.ok and result.ok and result.get("committed",false) and result.get("kind") != "unchanged" and result.get("equipment_revision",-1) > target.equipment_revision:
				var sound_id: String = context.session+"/"+context.actor
				if result.equipment_revision > _sounded.get(sound_id,0):
					_sounded[sound_id] = result.equipment_revision
					shell.host.controller.providers.inventory_art.play_equip(shell.host,sound_read.record,context.layout,shell.local_audio,context.session)
	elif action in ["remove","transfer"]:
		# Paper-doll targets only unequip in Equip mode. Remove acts on grids.
		result = {"ok":true,"kind":"unchanged"} if action == "remove" and not target.slot.is_empty() else _transfer(target,quantity,fitting)
		if result.ok and target.get("portable") == "light": shell.sync_carried_light()
	elif action == "use":
		if not feedback.is_empty(): return {"ok":false,"kind":"busy"}
		# A lantern choice is modal on the existing, unmodified grid.
		if target.get("portable") != "oil": refresh()
		result = shell.use_inventory_item(owner,target)
		if result.get("kind") == "choosing": return result
		if result.ok and not result.get("message","").is_empty(): feedback_message(result.message,"",target.has("portable") or result.kind == "discovered")
		if result.get("kind") == "opening": return result # The outer activation owns feedback.
		# A yielded window owns input and any recovery. Keep the inventory's
		# selection, scroll and focus for Back, but retire old control callbacks.
		if not active():
			_generation += 1
			return result
	if action != "info" or not result.ok:
		notice = result.get("message","") if action == "use" and result.ok else (("Committed: "+str(result.kind)) if result.ok else str(result.get("reason","")))
		if action == "use" and result.get("kind") in ["insufficient_condition","drink_pending","remote_pending","dose_pending","unidentified"]:
			var locale: String = shell.host.controller.providers.presentation.locale
			var text := preload("res://scripts/data/text_catalog.gd").lookup(shell.core.items.definitions,"quick-use",result.kind,locale)
			if text.ok: notice = preload("res://scripts/save/presentation.gd").literal(text.tokens,{})
		if notice.is_empty() and not result.ok: notice = "Cannot complete action: "+str(result.get("kind","unavailable"))
		if not equip_record.is_empty():
			notice = preload("res://scripts/ui/inventory_info.gd").equip_refusal(self,equip_record,result.kind,notice)
			if notice.is_empty(): return result
		if result.has("fitting"): notice += " · moved "+str(result.fitting.quantity)+"; remainder "+str(target.quantity-result.fitting.quantity)
		if context.has("world_access") and action in ["remove","transfer"]: notice = _world_notice(result,target)
		if context.has("world_access") and action == "equip" and target.remote and result.kind in ["admission_rejected","stale_world_access","stale_session","unauthorized","stale_item","required_followup_pending"]:
			notice = shell.core.interactions.transfer_feedback(owner,context.world_access,result,target.quantity,true)
	if result.get("kind") in ["quest_restricted","summoned_restricted"]:
		notice = preload("res://scripts/save/presentation.gd").text(shell.core.items.definitions,shell.host.controller.providers.presentation.locale,"cannotRemoveItem","You cannot remove this item.",{},"inventory")
	if (_classic or action == "use") and not result.ok and result.get("kind") != "required_followup_pending":
		feedback_message(notice,"",action == "use" and (target.has("portable") or result.get("kind") in ["map_exhausted","map_target_unavailable"]))
		if mode == "use": notice = "" # The customized layout also has an inline status line.
	refresh()
	return result
func _world_notice(outcome: Dictionary, target: Dictionary) -> String:
	# Transfer status belongs to the normal notice/error route, never hover Info.
	world_transfer_notice = ""
	if outcome.ok and not target.remote:
		return "Items dropped into a new ground pile." if outcome.has("pile") else "Items moved into the open container."
	return shell.core.interactions.transfer_feedback(requester.get_ref(),context.world_access,outcome,target.quantity)

func _transfer(target: Dictionary, quantity: int, fitting: bool) -> Dictionary:
	if trading: return {"ok":false,"kind":"merchant_selection_only"}
	if not _current(target): return {"ok":false,"kind":"stale_ui"}
	var destination: Dictionary = context.inventory if target.remote else context.get("remote",{}).get("inventory",{})
	if target.destination != destination: return {"ok":false,"kind":"stale_world_access"}
	if target.remote and context.has("world_access") and not shell.core.interactions.loot_selection_current(requester.get_ref(),target): return {"ok":false,"kind":"stale_world_access"}
	var found: Dictionary = shell.core.items.inspect(target.session,target.id)
	if not found.ok or found.record.revision != target.item_revision or found.record.custody.get("container") != target.inventory: return {"ok":false,"kind":"stale_item"}
	if found.record.state.quest and not shell.core.items.quest.movable(found.record,target.remote):
		return {"ok":false,"kind":"quest_restricted"}
	if target.destination.is_empty():
		if target.remote or fitting: return {"ok":false,"kind":"no_destination"}
		return _drop_ground(target,target.quantity if quantity < 0 else quantity)
	var r := {"session":target.session,"context":target.context,"request":target.request,"action":"transfer_fitting" if fitting else "transfer","id":target.id,"quantity":target.quantity if quantity < 0 else quantity,"destination":target.destination,"mode":"automatic"}
	var result: Dictionary = shell.core.interactions.transfer(requester.get_ref(),r,target.item_revision,target.get("contextual_take",false)) if context.has("world_access") else shell.core.items.collections.execute(requester.get_ref(),r)
	if target.remote: _pickup_feedback(result,found.record)
	if not context.has("world_access") and result.ok: shell.core.items.collections.release_delivery(requester.get_ref(),r)
	return result
func _pickup_feedback(result: Dictionary, record: Dictionary) -> void:
	# A missing acquisition acknowledgement leaves custody committed. Pause
	# only delivers outstanding work and must never replay the pickup.
	if result.get("committed",false) and record.get("money",{}).get("form") == "coin":
		shell.host.controller.providers.inventory_art.play_coin_pickup(shell.host,currency_policy().pickup_sound,shell.local_audio,context.session)
func _drop_ground(target: Dictionary, amount: int) -> Dictionary:
	var request := {"session":target.session,"context":target.context,"request":target.request,"id":target.id,"quantity":amount}
	if target.has("coin_profile"):
		request["profile"] = target.coin_profile; request["selection"] = target.selection.duplicate(true)
	var moved: Dictionary = shell.core.world.piles.drop(requester.get_ref(),request,target.item_revision)
	if moved.get("committed",false):
		shell.interaction_targets.synchronize()
		var remote: Dictionary = shell.core.interactions.dropped_inventory(requester.get_ref(),moved.pile.id)
		if remote.ok:
			context["remote"] = remote.remote; context["world_access"] = remote.world_access
			_generation += 1; selection.clear() # Pending old controls cannot create another remote before repaint.
		else:
			return moved.merged({"ok":false,"kind":"drop_remote_unavailable","reason":"Items were dropped. Close inventory and interact with the pile."},true)
	return moved
func _gold_transfer(target: Dictionary, amount: int) -> Dictionary:
	if not _current(target): return {"ok":false,"kind":"stale_ui"}
	if context.get("remote",{}).get("inventory",{}) != target.destination: return {"ok":false,"kind":"stale_world_access"}
	if target.destination.is_empty(): return _drop_ground(target,amount)
	var request := {"session":target.session,"context":target.context,"request":target.request,"id":target.id,"quantity":amount,"destination":target.destination,"action":"transfer_coins","mode":"automatic","profile":target.coin_profile,"selection":target.selection}
	return shell.core.interactions.transfer(requester.get_ref(),request,target.item_revision)

func equip_to_slot(slot: String) -> Dictionary:
	if trading: return {"ok":false,"kind":"merchant_selection_only"}
	if mode != "equip" or not _current(selection):
		notice = "Select a carried item, then choose Equip and an equipment target."
		if _classic: feedback_message(notice)
		refresh()
		return {"ok":false,"kind":"no_selection"}
	var target := selection.duplicate(true)
	target.slot = slot
	target.request = _request_id()
	return activate(target)
func trade_review() -> void:
	if not active() or not trading or not feedback.is_empty() or not trade_panel.is_empty(): return
	var result: Dictionary = shell.core.world.trade.review()
	_trade_show(result)

func _trade_show(result: Dictionary) -> void:
	if result.kind=="obsolete": return
	trade_panel = {}
	trade_details = false
	trade_index = 0
	trade_key = 0
	var t: RefCounted = shell.core.world.trade
	if result.has("token"):
		trade_panel = result
		for i in result.quote.lines.size():
			if not result.quote.lines[i].eligible:
				trade_index = i
				break
		set_navigation(true)
	elif result.kind=="settled":
		selection.clear()
		hovered.clear()
		notice = t.empty_reason()
		_focus = "trade-action"
		var paper: bool = result.event.payment.form in ["letter","split"]
		var art: RefCounted = shell.host.controller.providers.inventory_art
		art.play_coin_pickup(shell.host,"inventory.trade."+("paper" if paper else "gold"),shell.local_audio,context.session)
		if paper: feedback_message(t.phrase("letterOfCredit","You are paid with a letter of credit."))
	elif result.kind=="route":
		shell.gameplay_hud.notify(context.session,{"key":"talk.trade.stale","context":"merchant","text":Review.message(t,"route")})
		return
	elif result.kind not in ["back","obsolete"]:
		feedback_message(Review.message(t,result.kind))
		return
	_focus = "trade-action"
	refresh()

func trade_reply(token: RefCounted, yes: bool) -> void:
	if not active() or token==null or trade_panel.get("token")!=token: return
	for b: Button in buttons.values(): b.disabled = true
	_trade_show(shell.core.world.trade.reply(token,yes))

func trade_remove(token: RefCounted, id: Dictionary, draft: int) -> void:
	if not active() or token==null or trade_panel.get("token")!=token: return
	if shell.core.world.trade.remove_line(id,draft):
		notice = ""
		_trade_show({"kind":"back"})

func trade_payout(token: RefCounted, form: String) -> void:
	if active() and trade_panel.get("token")==token: _trade_show(shell.core.world.trade.choose(token,form))

func trade_toggle() -> void:
	trade_details = not trade_details
	refresh()

func trade_next() -> void:
	trade_index = (trade_index+1)%trade_panel.quote.lines.size()
	refresh()

func trade_action(target: Dictionary, amount := -1) -> Dictionary:
	if not trading or not trade_panel.is_empty() or not _current(target): return {"ok":false}
	trade_key = 0
	var trade: RefCounted = shell.core.world.trade
	if not target.get("slot","").is_empty() and trade.available():
		var equipped: Dictionary = shell.core.items.inspect(context.session,target.id)
		if equipped.ok and equipped.record.state.equipped and equipped.record.revision==target.item_revision:
			if mode=="info":
				feedback_message(preload("res://scripts/ui/inventory_info.gd").describe(self,equipped.record))
				return {"ok":true,"kind":"inspected"}
			feedback_message(trade.phrase("equipped","Remove that item before selling it."))
			return {"ok":false,"kind":"equipped"}
	var checked: Dictionary = trade.check(target,maxi(amount,1))
	if not checked.ok and not trade.available():
		var message: String = trade.phrase("stale","That item is no longer available.")
		close()
		shell.gameplay_hud.notify(context.session,{"key":"talk.trade.stale","context":"merchant","text":message})
		return {"ok":false,"kind":"obsolete"}
	if not checked.ok or amount==0:
		feedback_message(trade.phrase("stale","That item is no longer available."))
		return {"ok":false,"kind":"obsolete"}
	var record: Dictionary = shell.core.items.inspect(context.session,target.id).record
	if mode=="info" and amount<0:
		feedback_message(preload("res://scripts/ui/inventory_info.gd").describe(self,record))
		return checked
	if amount<0 and record.quantity>1: return open_quantity(target)
	var selected: Dictionary = trade.select(target,maxi(amount,1))
	if selected.get("kind")=="mixed": feedback_message(Review.message(trade,"mixed"))
	if selected.ok:
		hovered = target.duplicate(true)
		_focus = "item-"+("remote" if target.remote else "carried")+"-"+str(target.id.category)+"-"+str(target.id.number)
		notice = _name(record)+" x"+str(selected.intent.quantity)
		refresh()
	return selected

func trade_clear() -> void:
	if not trading: return
	trade_key = 0
	shell.core.world.trade.clear()
	selection.clear()
	notice = shell.core.world.trade.empty_reason()
	refresh()

func open_quantity(target: Dictionary) -> Dictionary:
	if trading and (not _current(target) or not shell.core.world.trade.check(target,1).ok): return {"ok":false,"kind":"obsolete"}
	if not _current(target):
		notice = "Select a current item before opening quantity."
		if _classic: feedback_message(notice)
		refresh()
		return {"ok":false,"kind":"unavailable_quantity"}
	refresh() # Preserve the covered parent's actual scroll position.
	quantity_draft = target.duplicate(true)
	quantity_draft["quantity_action"] = "transfer" if _quantity_moves(target) else "split"
	if mode == "equip" and quantity_draft.quantity_action == "transfer": quantity_draft.contextual_take = true
	if mode == "drop" and not target.remote: quantity_draft.quantity_action = "drop"
	if trading: quantity_draft.quantity_action = "merchant"
	var opened: Dictionary = shell.windows.open("inventory-quantity",context.session,{"screen":"inventory.quantity-v1"})
	quantity_draft["prompt"] = opened.get("id","")
	quantity_draft["quantity_request"] = _request_id()
	shell.schedule_render()
	return opened
func cancel_quantity(expected := "") -> void:
	if not expected.is_empty() and expected != quantity_draft.get("prompt"): return
	if shell.windows.top().get("id") != quantity_draft.get("prompt"): return
	shell.windows.close(quantity_draft.prompt)
	_release_quantity_surface()
	quantity_draft.clear()
	shell.schedule_render()
func _release_quantity_surface() -> void:
	# The modal is attached to the display root. Closing the parent before its
	# next repaint must not leave an invisible pointer/input interception layer.
	if is_instance_valid(_quantity_overlay):
		_quantity_overlay.hide(); _quantity_overlay.queue_free(); _quantity_overlay = null
	_quantity_surface.clear(); _quantity = null
func submit_quantity_text(raw: String, expected: String) -> Dictionary:
	if shell == null or expected != quantity_draft.get("prompt") or shell.windows.top().get("id") != expected: return {"ok":false,"kind":"stale_prompt"}
	var parsed := preload("res://scripts/ui/quantity_entry.gd").parse(raw,int(quantity_draft.quantity),0 if quantity_draft.get("quantity_action") == "gold" else 1)
	if not parsed.ok:
		quantity_draft.raw_text = raw
		quantity_draft.error = "Enter a whole number from "+("0" if quantity_draft.get("quantity_action") == "gold" else "1")+" to "+str(quantity_draft.quantity)+"."
		preload("res://scripts/ui/parchment_entry.gd").error(_quantity_surface,quantity_draft.error)
		return {"ok":false,"kind":"invalid_quantity"}
	return submit_quantity(int(parsed.value),false,expected)
func confirm_quantity() -> void:
	if is_instance_valid(_quantity) and _quantity.has_focus():
		click(); submit_quantity_text(_quantity.text,str(_quantity.get_meta("prompt","")))
func submit_quantity(amount: int, fitting := false, expected := "") -> Dictionary:
	if not expected.is_empty() and expected != quantity_draft.get("prompt"): return {"ok":false,"kind":"stale_prompt"}
	if quantity_draft.is_empty() or shell.windows.top().get("id") != quantity_draft.get("prompt"): return {"ok":false,"kind":"stale_prompt"}
	var target := quantity_draft.duplicate(true)
	if target.quantity_action == "gold" and amount == 0:
		cancel_quantity(); return {"ok":true,"kind":"unchanged"}
	shell.windows.close(target.prompt)
	_release_quantity_surface()
	quantity_draft.clear()
	if trading or target.quantity_action=="merchant":
		if amount<1 or amount>target.quantity:
			refresh()
			return {"ok":false,"kind":"invalid_quantity"}
		return trade_action(target,amount)
	target.request = target.quantity_request
	var result: Dictionary
	if target.quantity_action == "gold":
		result = _gold_transfer(target,amount) if not fitting else {"ok":false,"kind":"unsupported_quantity_policy"}
		hovered = {"gold":true}
	elif target.quantity_action == "drop":
		if not _current(target) or fitting: result = {"ok":false,"kind":"stale_ui"}
		else: result = _transfer(target,amount,false)
		notice = "Dropped %d coins in a new pile." % amount if result.ok else result.get("reason","The drop could not be placed.")
	elif target.quantity_action == "split":
		var found: Dictionary = shell.core.items.inspect(target.session,target.id)
		if not _current(target) or not found.ok or found.record.revision != target.item_revision or found.record.custody.get("container") != target.inventory: result = {"ok":false,"kind":"stale_item"}
		elif fitting: result = {"ok":false,"kind":"unsupported_quantity_policy"}
		else:
			var request := {"session":target.session,"context":target.context,"request":target.request,"action":"split","id":target.id,"quantity":amount}
			result = shell.core.items.collections.execute(requester.get_ref(),request)
			if result.ok: shell.core.items.collections.release_delivery(requester.get_ref(),request)
		notice = "Committed: "+str(result.kind) if result.ok else "Cannot split: "+str(result.get("kind","unavailable"))
	else:
		result = _transfer(target,amount,fitting)
		notice = "Committed: "+str(result.kind) if result.ok else "Cannot move: "+str(result.get("kind","unavailable"))
		if result.has("fitting"): notice += " · moved "+str(result.fitting.quantity)+"; remainder "+str(target.quantity-result.fitting.quantity)
		if context.has("world_access"): notice = _world_notice(result,target)
		if _classic and result.ok and result.has("fitting"): feedback_message(notice)
	if not result.ok and not result.get("committed",false) and _current(target):
		# Preserve the original identities and draft on rejection. Reopening has
		# a new prompt token, so an old callback cannot answer its replacement.
		quantity_draft = target.duplicate(true)
		quantity_draft["draft_value"] = amount
		quantity_draft["raw_text"] = str(amount)
		quantity_draft["error"] = "The coins or destination changed. Cancel and choose Gold again." if target.quantity_action == "gold" and result.get("kind") in ["stale_item","stale_coin_selection","stale_world_access","missing_or_retired"] else "That quantity cannot be moved. Choose another amount or Cancel."
		var opened: Dictionary = shell.windows.open("inventory-quantity",context.session,{"screen":"inventory.quantity-v1"})
		quantity_draft.prompt = opened.get("id","")
	shell.schedule_render()
	return result
func _style() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 18
	for state in ["normal","hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("535653") if state in ["normal","hover"] else Color("666343")
		box.border_color = Color("b5aa65") if state == "focus" else Color("83877c")
		box.set_border_width_all(2)
		box.set_content_margin_all(7)
		theme.set_stylebox(state,"Button",box)
	theme.set_color("font_color","Button",Color(_presentation.get("accent","f5df74")))
	return theme
func _button(parent: Node, key: String, text: String, callback: Callable) -> Button:
	var button := Button.new()
	var action_key: String = key.trim_prefix("mode-")
	button.text = str(_presentation.get("actions",{}).get(action_key,text))
	if trading and key=="quantity" and button.text=="Split / Move Quantity": button.text = text
	if key == "quantity" and button.text.length() > 12:
		var last_space := button.text.rfind(" ")
		if last_space > 0: button.text = button.text.substr(0,last_space)+"\n"+button.text.substr(last_space+1)
	if key.begins_with("mode-") and key.trim_prefix("mode-") == mode: button.text = "> "+button.text
	button.custom_minimum_size.y = _presentation.get("minimum_row_height",38)
	if key == "quantity": button.custom_minimum_size.y = maxf(58,button.custom_minimum_size.y)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.tooltip_text = button.text
	var art: RefCounted = shell.host.controller.providers.inventory_art
	if art != null:
		var original: Font = art.popup_font(shell.host.get_theme_default_font())
		var supported := true
		for index in button.text.length():
			if not original.has_char(button.text.unicode_at(index)): supported = false
		if supported: button.add_theme_font_override("font",original)
	parent.add_child(button)
	_bind_button(button,key,callback)
	register_focus(button,button.get_theme_stylebox("focus"))
	return button

func _bind_button(button: Button, key: String, callback: Callable, cell: Classic.GridCell = null, portable := false, map_item := false) -> Callable:
	var generation := _generation
	var binding: String = button.get_meta("inventory_binding") if cell != null else ""
	var window: String = shell.windows.top().get("id","")
	var current := func() -> bool:
		if shell == null or generation != _generation or shell.windows.top().get("id") != window or shell.lantern_picker.active(): return false
		# The same key and button can be mounted again within one render.
		var source: Button = buttons.get(key)
		if not is_instance_valid(source) or not source.is_inside_tree() or source.disabled: return false
		return binding.is_empty() or source.get_meta("inventory_binding","") == binding
	var press := func():
		if not current.call(): return
		# DFU ShowInfoPopup clicks. UseMap and click-anywhere dismissal are silent.
		var quiet: bool = (portable and mode in ["info","use","equip"]) or (map_item and mode == "use")
		if not quiet: click()
		callback.call()
	var focus := func():
		if window == layer and current.call(): _focus = key
	if cell == null:
		button.pressed.connect(press)
		button.focus_entered.connect(focus)
	else:
		cell.listen(button.pressed,press)
		cell.listen(button.focus_entered,focus)
	buttons[key] = button
	return current

func register_focus(control: Control, style: StyleBox) -> void:
	control.set_meta("inventory_focus",style)
	control.add_theme_stylebox_override("focus",style if navigation_focus else StyleBoxEmpty.new())
func set_navigation(value: bool) -> void:
	if navigation_focus == value: return
	navigation_focus = value
	for control in buttons.values():
		if is_instance_valid(control) and control.has_meta("inventory_focus"): control.add_theme_stylebox_override("focus",control.get_meta("inventory_focus") if value else StyleBoxEmpty.new())
func show_all() -> bool:
	return inventory_options().show_all
func inventory_options() -> Dictionary:
	# Existing complete v1 view replacements without this additive field keep
	# their prior display behavior. The shipped stock definition opts in explicitly.
	return _presentation.get("inventory",{"hide_equipped":false,"show_all":true,"default_category":"all"})
func grid_entries(entries: Array, carried: bool) -> Array:
	# DFU's backpack tabs filter local items only. A world lease already
	# selects the complete, accessible remote inventory.
	if trading and not carried: return entries
	if not carried and context.has("world_access"): return entries
	var currency := currency_policy()
	var balance: bool = currency.get("mode") == "balance"
	var hide_equipped: bool = inventory_options().hide_equipped
	var visible := []
	for record: Dictionary in entries:
		if balance and record.get("money",{}).get("form") == "coin" and record.profile == currency.primary:
			if not carried: visible.append(record)
		elif not (hide_equipped and record.state.equipped) and _matches_category(record):
			visible.append(record)
	return visible
func _label(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label
func _panel(parent: Node, title: String, key: String) -> VBoxContainer:
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.custom_minimum_size.x = 130
	outer.size_flags_stretch_ratio = 1.5 if key == "equipment" else (0.8 if key == "accessories" else 1.0)
	_pane_nodes[key] = outer
	parent.add_child(outer)
	_label(outer,title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	scroll.follow_focus = true
	scroll.scroll_vertical = _scroll.get(key,0)
	_scrollers[key] = scroll
	return rows
func click() -> void:
	shell.host.controller.providers.creation_art.play_dialog_click(shell.host)

func portable_feedback(value: String) -> void:
	feedback_message(value,"",true)

func feedback_message(value: String, instructions := "", item_message := false) -> void:
	_item_message = item_message
	feedback = value
	_recipe_detail = instructions
	_feedback_focus = _focus
	refresh()

func dismiss_feedback() -> void:
	if trading and shell.core.world.trade.pending():
		feedback = ""
		_trade_show(shell.core.retry_trade(context.session))
		return
	_item_message = false
	feedback = _recipe_detail
	_recipe_detail = ""
	if feedback.is_empty(): _focus = _feedback_focus
	refresh()

func _matches_category(record: Dictionary) -> bool:
	if category == "gold": return record.get("money",{}).get("form") == "coin"
	if category == "equipment": return record.kind in ["weapon","armor","ammo"]
	if category == "magic": return record.state.knowledge.get("magical",false) or (record.state.enchanted and record.state.knowledge.get("identity",false))
	if category in ["ingredients","misc"]:
		var ingredient: bool = record.kind == "ingredient"
		# An unidentified enchanted gem must appear with plain gems. The
		# Ingredients filter must not disclose a hidden power by omission.
		if record.kind == "accessory" and not (record.state.enchanted and record.state.knowledge.get("identity",false)):
			var base: Dictionary = shell.core.items.definitions.query("item-spell.inputs","catalog",record.definition.record)
			ingredient = base.ok and base.record.value.data.isIngredient
		if category == "ingredients": return ingredient
		return not ingredient and record.kind not in ["weapon","armor","ammo"]
	return true

func render() -> void:
	_mode_context.clear()
	if is_instance_valid(_quantity_overlay): _quantity_overlay.free(); _quantity_overlay = null
	var art: RefCounted = shell.host.controller.providers.inventory_art
	# The fixed classic skin is a stock layout. Customized view definitions and
	# other layouts retain the data-driven, accessible native presentation.
	var stock_labels := {"all":"All","equipment":"Weapons & Armor","magic":"Magic Items","misc":"Clothing & Misc","ingredients":"Ingredients"}
	var stock_actions := {"remove":"Remove","info":"Info","transfer":"Transfer","quantity":"Split / Move Quantity","equip":"Equip","use":"Use","exit":"Exit"}
	var compatible: bool = context.layout == "stock" and _presentation.categories == stock_labels and _presentation.actions == stock_actions and _presentation.get("accent") == "f5df74" and _presentation.get("minimum_row_height") == 38 and _presentation.pane_order == ["accessories","equipment","carried","actions","remote"]
	if not compatible or art == null or not art.resolve("inventory.frame").ok:
		_classic = false
		render_legacy()
		_retire_remote_selection()
		return
	_classic = true
	_generation += 1
	buttons.clear(); _scrollers.clear(); _pane_nodes.clear()
	var skin := Classic.new()
	skin.render(self)
	_retire_remote_selection()
	if active() and trade_panel.is_empty() and feedback.is_empty() and quantity_draft.is_empty(): _mode_context = skin.mode_context

func _retire_remote_selection() -> void:
	# Both grids rebind a surviving selection by item and inventory. A merged
	# or taken row must not remain the target of the keyboard quantity action.
	if context.has("world_access") and selection.get("remote",false) and selection.generation != _generation:
		selection.clear()

func render_legacy() -> void:
	_generation += 1
	buttons.clear()
	_scrollers.clear()
	_pane_nodes.clear()
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.host.panel.add_child(frame)
	var stone := StyleBoxFlat.new()
	stone.bg_color = Color("383d3b")
	stone.border_color = Color("93947c")
	stone.set_border_width_all(3)
	stone.set_content_margin_all(10)
	var art: RefCounted = shell.host.controller.providers.inventory_art
	var texture: Dictionary = art.resolve("inventory.frame") if art != null else {"ok":false}
	if texture.ok:
		var tiled := StyleBoxTexture.new()
		tiled.texture = texture.texture
		# A stone-only source patch avoids baking classic button labels or
		# fixed slot geometry into the accessible, moddable native controls.
		tiled.region_rect = Rect2(0,12,20,18)
		tiled.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		tiled.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		tiled.set_content_margin_all(10)
		frame.add_theme_stylebox_override("panel",tiled)
	else: frame.add_theme_stylebox_override("panel",stone)
	var page := VBoxContainer.new()
	page.theme = _style()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(page)
	page.custom_minimum_size.y = maxf(320,shell.host.size.y-70)
	_equipment = shell.core.items.equipment.projection(requester.get_ref(),context)
	if not _equipment.ok: _label(page,"Inventory unavailable: "+str(_equipment.get("kind"))); return
	var tabs := HBoxContainer.new()
	page.add_child(tabs)
	for filter_key in _presentation.categories:
		var filter: String = filter_key
		if filter == "all" and not show_all(): continue
		_button(tabs,"filter-"+filter,("> " if category == filter else "")+str(_presentation.categories[filter]),func(): category = filter; refresh())
	var panes := HBoxContainer.new()
	panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(panes)
	var accessories := _panel(panes,"Accessories","accessories")
	var body := _panel(panes,"Equipped · "+str(context.actor),"equipment")
	var doll := preload("res://scripts/ui/inventory_doll.gd").new()
	body.add_child(doll)
	body.move_child(doll,0)
	_label(body,"Equipment mannequin")
	# Committed stable targets, including empty/custom slots. A multi-slot
	# reservation always captures the whole item's identity and revision.
	for slot in _equipment.slots:
		var metadata: Dictionary = _equipment.slots[slot]
		var occupant := {}
		for entry: Dictionary in _equipment.items.values():
			if slot in entry.reserves: occupant = entry
		var rows: VBoxContainer = accessories if metadata.region == "accessory" else body
		if occupant.is_empty():
			var action: Callable = func(): pass
			if metadata.region != "accessory": action = equip_to_slot.bind(slot)
			var empty := _button(rows,"slot-"+slot,metadata.label+" · —",action)
			empty.tooltip_text = "Stable equipment slot: "+slot
		else:
			var record: Dictionary = shell.core.items.inspect(context.session,occupant.id).record
			var target := _capture(record,context,slot)
			var button := _button(rows,"slot-"+slot,metadata.label+" · "+_name(record),func(): select(target); activate(target))
			button.focus_entered.connect(select.bind(target))
	_pane(panes,context,"Carried","carried")
	var actions := VBoxContainer.new()
	actions.custom_minimum_size.x = 130
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.size_flags_stretch_ratio = 0.7
	panes.add_child(actions)
	_pane_nodes["actions"] = actions
	_label(actions,"Action mode")
	if trading:
		_button(actions,"mode-select",shell.core.world.trade.phrase("select","Select"),set_mode.bind("select"))
		var t: RefCounted = shell.core.world.trade
		_button(actions,"trade-action",t.phrase(t.direction(),t.direction().capitalize()),trade_review)
		_button(actions,"clear",shell.core.world.trade.phrase("clear","Clear"),trade_clear)
	for value in (["info"] if trading else ["info","equip","remove","transfer","use"]):
		var action: String = value
		_button(actions,"mode-"+action,("• " if mode == action else "")+action.capitalize(),set_mode.bind(action))
	_button(actions,"quantity",shell.core.world.trade.phrase("quantity","Quantity") if trading else "Split / Move\nQuantity",func(): open_quantity(selection))
	var gold_button := _button(actions,"gold","Gold" if currency_policy().mode == "balance" else "Gold · "+coin_balance_text(),gold)
	gold_button.visible = not trading
	if trading: _label(actions,shell.core.world.trade.phrase("coins","Coins")+" · "+coin_balance_text())
	gold_button.tooltip_text = ""
	var gold_details := _label(actions,"")
	_pane_nodes["hover-details"] = gold_details
	gold_button.mouse_entered.connect(func(): gold_details.text = gold_hover_text())
	gold_button.focus_entered.connect(func(): gold_details.text = gold_hover_text())
	if hovered.get("gold",false): gold_details.text = gold_hover_text()
	_button(actions,"exit","Exit",close)
	if trading: _pane(panes,context,shell.core.world.trade.phrase("goods","Merchandise"),"remote")
	elif not context.get("remote",{}).is_empty(): _pane(panes,context.remote,"Accessible remote","remote")
	else:
		var remote := _panel(panes,"Remote","remote")
		_label(remote,"No accessible remote inventory.")
	for index in _presentation.pane_order.size(): panes.move_child(_pane_nodes[_presentation.pane_order[index]],index)
	_label(page,notice)
	_label(page,"Tab / arrows / controller: navigate · Confirm: active mode · Back: close")
	var focused: Button = buttons.get(_focus,buttons.get("filter-equipment"))
	if not trade_panel.is_empty(): focused = Review.show(self,frame,false)
	elif not feedback.is_empty():
		for control: Button in buttons.values(): control.disabled = true
		var popup := preload("res://scripts/ui/inventory_feedback.gd").new(self,frame)
		popup.show()
		focused = buttons["notice/dismiss"]
		popup.fit_inside_frame(focused)
	if focused != null: call_deferred("_focus_if_current",_generation,weakref(focused),layer)

func _focus_if_current(generation: int, reference: WeakRef, window: String) -> void:
	if shell == null or generation != _generation or shell.windows.top().get("id") != window: return
	var control: Control = reference.get_ref()
	if is_instance_valid(control) and control.is_inside_tree(): control.grab_focus()
func _pane(parent: Node, pane: Dictionary, title: String, key: String) -> void:
	var rows := _panel(parent,title,key)
	var projection: Dictionary = {"ok":true,"entries":shell.core.world.trade.list_items(key=="remote")} if trading else shell.core.items.collections.projection(requester.get_ref(),{"session":context.session,"context":pane.context},pane.inventory)
	if not projection.ok: _label(rows,"Unavailable: "+str(projection.get("kind"))); return
	for record: Dictionary in grid_entries(projection.entries,key == "carried"):
		var target := _capture(record,pane)
		if selection.get("id") == record.id and selection.get("inventory") == target.inventory: selection = target.duplicate(true)
		var caption := _name(record)+" ×"+str(record.quantity)+(" [E]" if record.state.equipped else "")
		if trading:
			var chosen: int = shell.core.world.trade.quantity(record.id)
			if chosen>0: caption = "[+"+str(chosen)+"] "+caption
		var button := _button(rows,"item-"+key+"-"+str(record.id.category)+"-"+record.id.number,caption,func():
			activate_grid(target))
		if trading: button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.focus_entered.connect(select.bind(target))
func render_quantity() -> void:
	if quantity_draft.is_empty(): return
	render() # Retain the actual inventory behind the modal input surface.
	# Repainting the covered parent advances only UI generation. The retained
	# prompt keeps its original owner revisions, identities, action and nonce.
	quantity_draft.generation = _generation
	for control: Button in buttons.values(): control.disabled = true
	var overlay := Control.new(); overlay.size = shell.host.get_viewport_rect().size
	overlay.set_as_top_level(true); overlay.position = Vector2.ZERO
	# A VBox still lays out top-level children. Attach the modal to the display
	# root so the full-height stock inventory cannot push it below the viewport.
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP; overlay.z_index = 50
	shell.host.add_child(overlay); _quantity_overlay = overlay
	var page := Control.new(); page.size = Vector2(320,200)
	var fit := minf(overlay.size.x/320.0,overlay.size.y/240.0)
	page.scale = Vector2(fit,fit*1.2); page.position = (overlay.size-Vector2(320,240)*fit)/2
	page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; overlay.add_child(page)
	var gold_prompt: bool = quantity_draft.get("quantity_action") == "gold"
	var caption: String = Currency.phrase(self,"prompt",{"amount":str(quantity_draft.gold_amount),"name":Currency.label(self,quantity_draft.coin_profile,"singular" if quantity_draft.gold_amount == 1 else "plural")}) if gold_prompt else "Pick how many items (max %d)?" % int(quantity_draft.quantity)
	var Entry = preload("res://scripts/ui/parchment_entry.gd")
	_quantity_surface = Entry.create_currency(shell.host.controller.providers.creation_art,page,caption) if gold_prompt else Entry.create(shell.host.controller.providers.creation_art,page,caption,str(quantity_draft.get("raw_text",quantity_draft.get("draft_value",1))))
	_quantity = _quantity_surface.editor
	if gold_prompt:
		_quantity.text = str(quantity_draft.get("raw_text","0")); _quantity.minimum = 0
		var font: Font = _quantity_surface.caption.get_theme_font("font")
		for index in caption.length():
			if caption.unicode_at(index) not in [9,10,13,32] and not font.has_char(caption.unicode_at(index)):
				var projected: Dictionary = shell.host.controller.providers.presentation.literal(caption,"body")
				_quantity_surface.caption.add_theme_font_override("font",projected.font); break
		Entry.layout_currency(_quantity_surface)
	var editor := _quantity
	var prompt: String = quantity_draft.prompt
	var maximum: int = int(quantity_draft.quantity)
	editor.set("maximum",maximum)
	editor.set_meta("prompt",prompt)
	editor.text_changed.connect(func(value):
		if quantity_draft.get("prompt") != prompt: return
		quantity_draft.raw_text = value
		if preload("res://scripts/ui/quantity_entry.gd").parse(value,maximum,0 if gold_prompt else 1).ok:
			quantity_draft.error = ""; preload("res://scripts/ui/parchment_entry.gd").error(_quantity_surface,""))
	editor.connect("rejected",func():
		if quantity_draft.get("prompt") == prompt:
			quantity_draft.error = "Enter a whole number from "+("0" if gold_prompt else "1")+" to "+str(maximum)+"."
			preload("res://scripts/ui/parchment_entry.gd").error(_quantity_surface,quantity_draft.error))
	editor.text_submitted.connect(func(value):
		if shell == null or quantity_draft.get("prompt") != prompt or shell.windows.top().get("id") != prompt: return
		click(); submit_quantity_text(value,prompt))
	var actions := [["exact","OK",func(): submit_quantity_text(editor.text,prompt)],["all","All",func(): submit_quantity(maximum,false,prompt)]]
	if quantity_draft.get("quantity_action") == "transfer": actions.append(["fitting","Fit",func(): submit_quantity(maximum,true,prompt)])
	actions.append(["cancel","Cancel",cancel_quantity.bind(prompt)])
	if gold_prompt and _classic: actions.clear() # Classic input: Enter/Confirm accepts; Back cancels.
	for index in actions.size():
		var spec: Array = actions[index]
		var control := _button(_quantity_surface.panel,spec[0],spec[1],spec[2])
		control.position = Vector2(10+index*48,24); control.custom_minimum_size = Vector2.ZERO
		control.add_theme_font_override("font",shell.host.controller.providers.creation_art.popup_font(ThemeDB.fallback_font))
		control.add_theme_font_size_override("font_size",7)
		for state in ["normal","hover","pressed"]: control.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var focus := StyleBoxFlat.new(); focus.bg_color = Color.TRANSPARENT; focus.border_color = Color("f3ef2c"); focus.set_border_width_all(1)
		register_focus(control,focus)
		for color in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: control.add_theme_color_override(color,Color("f3ef2c"))
		control.size = Vector2(40,9)
	preload("res://scripts/ui/parchment_entry.gd").error(_quantity_surface,str(quantity_draft.get("error","")))
	call_deferred("_focus_if_current",_generation,weakref(editor),prompt)
	editor.call_deferred("select_all")
func dispose() -> void:
	_mode_context.clear()
	if is_instance_valid(_quantity_overlay): _quantity_overlay.free(); _quantity_overlay = null
	if shell != null and shell.core.items.condition.notice_ready.is_connected(_condition_notice): shell.core.items.condition.notice_ready.disconnect(_condition_notice)
	_condition_notices.clear()
	quantity_draft.clear(); _quantity_surface.clear(); _quantity = null
	if is_instance_valid(_input): _input.queue_free()
	_input = null
	if shell != null and shell.core.retiring.is_connected(_retire): shell.core.retiring.disconnect(_retire)
	if shell != null and shell.host.resized.is_connected(_resized): shell.host.resized.disconnect(_resized)
	if shell != null and shell.host.get_window().size_changed.is_connected(_resized): shell.host.get_window().size_changed.disconnect(_resized)
	context.clear()
	requester = null
	buttons.clear()
	_pane_nodes.clear()
	_scrollers.clear()
	_names.clear()
	shell = null

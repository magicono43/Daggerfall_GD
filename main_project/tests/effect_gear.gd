extends RefCounted
## Disposable grant only. Normal Inventory, MAGIC and TIME own every transition.
static func equip(h: RefCounted, profile := "dfu-item-135", enchantment := "regular-035") -> String:
	return await grant(h,profile,enchantment,true)

static func grant(h: RefCounted, profile: String, enchantment: String, wear: bool) -> String:
	var c: RefCounted = h.core
	var inv: RefCounted = h.shell.inventory_view
	var opened: Dictionary = h.shell.open_inventory()
	h.check("open Inventory for "+enchantment,true,opened.ok)
	if not opened.ok: return ""
	await h.frames(2)
	var context: Dictionary = inv.context
	var request := {"session":c.snapshot().session,"context":context.context,"request":"create-"+enchantment,
		"profile":profile,"body":"female-human","category":"neutral","style":"default","quantity":1}
	# Temporary fixture authority ends synchronously, before any action or save.
	var grant: Dictionary = c.items._contexts[c.provider.get_instance_id()].contexts[context.context]
	var previous: Array = grant.pool
	grant.pool = previous+[profile] if profile not in previous else previous
	var made: Dictionary = c.items.construct(c.provider,request)
	grant.pool = previous
	h.check("construct "+profile,true,made.ok)
	if not made.ok:
		h.observations.setup_error = made
		inv.close()
		return ""
	var insert := {"session":request.session,"context":request.context,"request":"insert-"+enchantment,
		"action":"insert","id":made.record.id,"quantity":1,"destination":context.inventory,"mode":"no_stack"}
	var result: Dictionary = c.items.collections.execute(c.provider,insert)
	if result.ok: result = c.items.accept_inventory_grant(c.provider,request,insert)
	var key: String = c.items._id_key(made.record.id)
	if result.ok: result = c.items.enchantments.apply(c.items._possessions[key],enchantment)
	h.check("controlled identified grant "+enchantment,true,result.ok)
	if not result.ok:
		h.observations.setup_error = result
		inv.close()
		return ""
	result.record.state.knowledge.identity = true
	result.record.revision += 1
	c.items._possessions[key] = result.record
	if not wear:
		inv.close()
		await h.frames(2)
		return key
	inv.set_mode("equip")
	await h.frames(2)
	var change: Dictionary = inv.activate(inv._capture(result.record,inv.context))
	h.check("equip "+enchantment,true,change.ok and c.items._possessions[key].state.equipped)
	if not change.ok: h.observations.setup_error = change
	await h.frames(2)
	inv.close()
	await h.frames(2)
	return key if change.ok else ""

static func active(c: RefCounted, key: String) -> Dictionary:
	for r: Dictionary in c.timed_effects._states.get(c.player_actor,{}).values():
		if r.origin.get("item") == key: return r
	return {}

static func remove(h: RefCounted, key: String) -> void:
	var c: RefCounted = h.core
	var source := active(c,key)
	if source.is_empty() or not h.shell.open_inventory().ok:
		h.check("held source available to remove",true,false)
		return
	var inv: RefCounted = h.shell.inventory_view
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	var change: Dictionary = inv.activate(inv._capture(c.items._possessions[key],inv.context,source.origin.slot))
	h.check("ordinary removal freezes surviving power",true,change.ok and active(c,key).is_empty() and c.items._possessions[key].state.resources.get("held-power") == source.power)
	await h.frames(2)
	inv.close()
	await h.frames(2)

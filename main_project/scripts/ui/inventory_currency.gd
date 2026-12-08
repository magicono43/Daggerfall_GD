extends RefCounted
## Read-only presentation of ITEM's physical coins. No mutable balance store.
const A = preload("res://scripts/item/accounting.gd")
static func policy(view: RefCounted) -> Dictionary:
	var read: Dictionary = view.shell.core.items.definitions.query("item.capacity-tender","profiles","inventory-currency")
	return read.record.value if read.ok else {}
static func phrase(view: RefCounted, key: String, values: Dictionary = {}) -> String:
	var p := policy(view)
	var read: Dictionary = view.shell.host.controller.providers.presentation.phrase(p.text[key],values)
	return read.get("text","")
static func snapshot(view: RefCounted) -> Dictionary:
	if view.shell == null or view.context.is_empty() or view.requester == null or view.requester.get_ref() == null: return {"ok":false,"kind":"stale_inventory"}
	return snapshot_context(view.shell.core,view.requester.get_ref(),view.context)
static func snapshot_context(core: RefCounted, owner: Object, context: Dictionary) -> Dictionary:
	if core == null or not is_instance_valid(owner) or not context.get("inventory") is Dictionary: return {"ok":false,"kind":"stale_inventory"}
	var items: RefCounted = core.items
	var found: Dictionary = items.definitions.query("item.capacity-tender","profiles","inventory-currency")
	var p: Dictionary = found.record.value if found.ok else {}
	if p.is_empty(): return {"ok":false}
	var read: Dictionary = items.collections.projection(owner,context,context.inventory)
	if not read.ok: return read
	var records: Array = read.entries.filter(func(r: Dictionary): return r.get("money",{}).get("form") == "coin" and r.profile == p.primary)
	var count := 0; var weight := 0
	for record: Dictionary in records:
		var total := A.add(count,record.quantity); var mass := A.multiply(record.quantity,record.weight_nanokg)
		if not total.ok or not mass.ok: return {"ok":false,"kind":"overflow"}
		var sum := A.add(weight,mass.value)
		if not sum.ok: return sum
		count = total.value; weight = sum.value
	return {"ok":true,"quantity":count,"weight":weight,"records":records,"selection":items.collections.coin_selection(context.inventory,p.primary),"profile":p.primary}
static func label(view: RefCounted, profile: String, field: String) -> String:
	var read: Dictionary = view.shell.core.items.definitions.query("item.capacity-tender","profiles","display-"+profile)
	var text: Dictionary = view.shell.host.controller.providers.presentation.phrase(read.record.value[field]) if read.ok else {}
	return text.get("text",profile)
static func mass(nanokg: int) -> String:
	if nanokg > 0 and nanokg < 10000000:
		var digits := str(nanokg).pad_zeros(9)
		while digits.length() > 4 and digits.ends_with("0"): digits = digits.substr(0,digits.length()-1)
		return "0."+digits
	return "%.2f" % (float(nanokg)/1000000000.0)
static func carried(view: RefCounted) -> String:
	var current := snapshot(view)
	if not current.ok: return "Coins unavailable"
	return phrase(view,"carried",{"amount":str(current.quantity),"name":label(view,current.profile,"singular" if current.quantity == 1 else "plural")})+"\n"+phrase(view,"weight",{"weight":mass(current.weight)})

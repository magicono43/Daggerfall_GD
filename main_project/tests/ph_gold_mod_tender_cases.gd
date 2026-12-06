extends "res://tests/ph_gold_tender_cases.gd"
## Two actual denominations with equal labels and different identities/value/weight.
var host: Control
class ModCoordinator:
	extends Coordinator
	func bindings() -> Array:
		var services: Array = super.bindings()
		for service: Dictionary in services:
			for context: Dictionary in service.get("item_contexts",[]): context.money.coins = items.money.custody_binding(items.definitions).coins
		return services
func stock(file: String, id: String) -> Dictionary:
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/"+file)).entries:
		if entry.id == id: return entry.value.duplicate(true)
	return {}
func patch_file(path: String, domain: String, entries: Array, operation := "patch", resource := "profiles") -> void:
	write(path,JSON.stringify({"domain":domain,"path":resource,"operation":operation,"entries":entries}))
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; sandbox = fixture.sandbox
	var root: String = preload("res://tests/ph_gold_mods.gd").install(self,"mod")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	package.content.append("same-label.json"); write(root.path_join("mod.json"),JSON.stringify(package))
	patch_file(root.path_join("same-label.json"),"item.capacity-tender",[{"id":"display-gold","value":{"singular":{"collection":"currency","key":"silver_single"},"plural":{"collection":"currency","key":"silver_plural"}}}])
	host.controller.mods.rescan()
	host.controller.providers.declare_item_money_provider("controlled.gold-tender",["intake-v1","quote-v1"])
	host.controller.select_folder(fixture.classic_source)
	var prepared: Dictionary = host.controller.continue_to_menu("run")
	check("G1 two-denomination installed/loose composition publishes",true,prepared.ok)
	if not prepared.ok: observations.failure = prepared; return result()
	core = host.session_shell.core; core.formulas = host.controller.providers.formulas; items = core.items
	coordinator = ModCoordinator.new(); coordinator.items = items; coordinator.actors = core.actors
	core.provider = coordinator; core.startup_route_changed("main_menu")
	core.request({"id":"gold-mod-tender-course","mode":"new","origin":""}); scope = core.snapshot().session
	var capture: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("player")
	capture.skills.erase("added-skill"); capture.attributes.strength = 1
	check("G1 mod denominations use actual CHAR",true,core.actors.fresh(scope,core.ticket(),capture,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[{"id":"controlled-source","provider":actor_source}]).ok)
	core.complete_baseline(core.ticket(),{"ok":true,"services":coordinator.bindings()})
	check("G1 two-denomination ITEM coordinator ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	for context: String in ["payer","recipient","source"]:
		var r := request(context).merged({"action":"create","name":"funds"})
		var made: Dictionary = items.collections.execute(coordinator,r)
		storage[context] = made.collection.id; items.collections.release_delivery(coordinator,r)
	var coins := {}
	for profile: String in ["gold","silver"]:
		var intake := money_request("source").merged({"profile":profile,"quantity":2 if profile == "gold" else 3})
		var issued: Dictionary = items.money.intake(coordinator,intake)
		check("G1 actual mod coin issuance "+profile,true,issued.ok)
		if not issued.ok: return result()
		items.money.release_delivery(coordinator,intake)
		var insertion := request("source").merged({"action":"insert","id":issued.record.id,"quantity":issued.record.quantity,"destination":storage.payer if profile == "gold" else storage.recipient,"mode":"automatic"})
		check("G1 actual mod coin custody "+profile,true,items.collections.execute(coordinator,insertion).ok)
		items.collections.release_delivery(coordinator,insertion)
		coins[profile] = items.inspect(scope,issued.record.id).record
	var names = preload("res://scripts/ui/inventory_names.gd")
	check("G1 two denominations intentionally share a display label",names.resolve(items.definitions,host.controller.providers.presentation,coins.gold).name,names.resolve(items.definitions,host.controller.providers.presentation,coins.silver).name)
	var original: Dictionary = items._possessions.duplicate(true)
	var incompatible := request("recipient").merged({"action":"transfer","id":coins.silver.id,"quantity":3,"destination":storage.payer,"mode":"target","target":coins.gold.id})
	check("G1 matching labels never merge denomination identities","incompatible",items.collections.execute(coordinator,incompatible).kind)
	check("G1 incompatible denomination merge preserves records",original,items._possessions)
	var transfer := request("recipient").merged({"action":"transfer","id":coins.silver.id,"quantity":3,"destination":storage.payer,"mode":"automatic"})
	check("G1 automatic transfer keeps distinct denomination rows",true,items.collections.execute(coordinator,transfer).ok)
	items.collections.release_delivery(coordinator,transfer)
	var wallet: Dictionary = items.money.wallet(coordinator,{"session":scope,"context":"payer"},storage.payer)
	check("G1 declared values count in explicit smallest unit",{"gold":2,"silver":3},wallet.counts)
	check("G1 accounting has no implicit 100 ratio",{"minims":23},wallet.totals)
	check("G1 distinct physical weights counted exactly",11,items.capacity.projection(coordinator,{"session":scope,"context":"payer"},storage.payer).load)
	coordinator.quote = terms(1,10); coordinator.quote.unit = "minims"
	var payment := money_request(); var accepted: Dictionary = items.money.prepare(coordinator,payment)
	check("G1 exact multi-denomination tender prepares",true,accepted.ok)
	if not accepted.ok: observations.plan_failure = accepted; return result()
	check("G1 same actual coin records fund payment",true,items.money.commit(coordinator,payment,accepted).ok)
	items.money.release_delivery(coordinator,payment)
	wallet = items.money.wallet(coordinator,{"session":scope,"context":"payer"},storage.payer)
	check("G1 multi-denomination payment preserves exact counts",{"gold":1,"silver":2},wallet.counts)
	check("G1 exact declared-value payment",{"minims":13},wallet.totals)
	check("G1 mod tender delivery is released",true,items.money._receipts.is_empty() and items.money._committed_quotes.is_empty())
	return result()
func result() -> Dictionary:
	var value := super.result(); value.stage = "tender-mod"; return value

extends "res://tests/mod_cases.gd"
## Controlled coordinator, real ITEM store/planner. No playable shop is implied.
var observations := {}
var serial := 0
var items: RefCounted
var core: RefCounted
var coordinator: RefCounted
var scope := ""
var storage := {}
var recovery_course := false
class RestoreLinks:
	extends RefCounted
	func item_restore_links(_input: Dictionary) -> Dictionary:
		return {"ok":true,"clock_ready":true,"references_ready":true,"sources_ready":true}
var actor_source := preload("res://tests/controlled_actor_source.gd").new()
class Coordinator:
	extends "res://tests/controlled_session_provider.gd"
	var items: RefCounted
	var actors: RefCounted
	var quote := {}
	var revision := 1
	var fail_ack := false
	var deliveries := 0
	func bindings() -> Array:
		var contexts := []
		for id in ["payer","recipient","source"]:
			contexts.append({"id":id,"custody":"gold-tender-course","pool":["dfu-item-131"],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"money":{"provider":"controlled.gold-tender","profile":"baseline-money","coins":["gold"],"letters":[],"operations":["custody","intake","tender"]}})
			if id == "payer": contexts[-1].capacity = {"kind":"carried","actor":"player","profile":"baseline-capacity","access":"baseline-access","wagon":"","exit":""}
		return [items.service_binding(),actors.service_binding(actors._actors.player.record.session),{"role":"gold-tender","owner":"DEV","lifetime":"session","required":true,"ready":true,"provider":self,"item_contexts":contexts}]
	func initialize_baseline(_ticket: Dictionary) -> Dictionary: return {"pending":true}
	func item_capacity_context(_request: Dictionary) -> Dictionary: return {"ok":true,"revision":revision,"modifiers":[],"wagon":{}}
	func collection_now() -> int: return 0
	func collection_revision() -> int: return revision
	func collection_state(_request: Dictionary) -> Dictionary: return {"ok":false,"kind":"unsupported"}
	func collection_intake(_request: Dictionary) -> Dictionary: return {"ok":false,"kind":"unsupported"}
	func collection_admit(_request: Dictionary) -> Dictionary: return {"ok":true}
	func money_revision() -> int: return revision
	func money_intake(_request: Dictionary) -> Dictionary: return {"ok":true,"authorized":true}
	func money_quote(_request: Dictionary) -> Dictionary: return {"ok":true,"quote":quote.duplicate(true)}
	func money_complete(_request: Dictionary) -> Dictionary:
		if fail_ack: return {"ok":false,"kind":"controlled_delivery_failure"}
		deliveries += 1
		return {"ok":true,"acknowledged":true}
func request(context := "payer") -> Dictionary:
	serial += 1
	return {"session":scope,"context":context,"request":"gold-tender-"+str(serial)}
func money_request(context := "payer") -> Dictionary: return request(context).merged({"sequence":serial})
func terms(sequence: int, price: int) -> Dictionary:
	return {"id":"quote-"+str(sequence),"sequence":sequence,"revision":1,"price":price,"fees":0,"unit":"gold","region":"controlled","institution":"controlled","provider":"controlled.gold-tender","coin_offer":0,"tender":"exact","wagon":false,"rates":[],"sources":[storage.payer],"recipient":storage.recipient,"destination":storage.payer,"outputs":[],"change":[]}
func count_coins(context: String) -> int:
	return int(items.money.wallet(coordinator,{"session":scope,"context":context},storage[context]).counts.get("gold",0))
func run(host: Control, fixture: Dictionary) -> Dictionary:
	sandbox = fixture.sandbox
	recovery_course = fixture.stage == "tender-recovery"
	var controller: RefCounted = host.controller
	check("G1 tender provider declares only required interfaces",true,controller.providers.declare_item_money_provider("controlled.gold-tender",["intake-v1","quote-v1","recovery-v1"] if recovery_course else ["intake-v1","quote-v1"]).ok)
	controller.select_folder(fixture.classic_source)
	var published: Dictionary = controller.continue_to_menu("run")
	check("G1 tender complete composition publishes",true,published.ok)
	if not published.ok: observations.failure = published; return result()
	core = host.session_shell.core; core.formulas = controller.providers.formulas; items = core.items
	coordinator = Coordinator.new(); coordinator.items = items; coordinator.actors = core.actors
	core.provider = coordinator; core.startup_route_changed("main_menu")
	check("G1 actual CORE gates coordinator baseline","pending",core.request({"id":"gold-tender-course","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	var capture: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("player")
	capture.skills.erase("added-skill"); capture.attributes.strength = 1
	check("G1 real CHAR supplies selected capacity",true,core.actors.fresh(scope,core.ticket(),capture,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[{"id":"controlled-source","provider":actor_source}]).ok)
	core.complete_baseline(core.ticket(),{"ok":true,"services":coordinator.bindings()})
	check("G1 capacity/tender owner composition ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	for context: String in ["payer","recipient","source"]:
		var r := request(context).merged({"action":"create","name":"funds"})
		var made: Dictionary = items.collections.execute(coordinator,r)
		check("G1 tender container "+context,true,made.ok)
		if not made.ok: return result()
		storage[context] = made.collection.id
		items.collections.release_delivery(coordinator,r)
	var intake := money_request("source").merged({"profile":"gold","quantity":400})
	var issued: Dictionary = items.money.intake(coordinator,intake)
	check("G1 authorized physical intake",true,issued.ok)
	if not issued.ok: return result()
	check("G1 in-flight intake retries exact result",issued,items.money.intake(coordinator,intake))
	check("G1 intake delivery releases",true,items.money.release_delivery(coordinator,intake).ok)
	check("G1 obsolete intake cannot mint again","stale_money_sequence",items.money.intake(coordinator,intake).kind)
	var insertion := request("source").merged({"action":"insert","id":issued.record.id,"quantity":400,"destination":storage.payer,"mode":"automatic"})
	check("G1 physical issued coins enter custody",true,items.collections.execute(coordinator,insertion).ok)
	items.collections.release_delivery(coordinator,insertion)
	var load: Dictionary = items.capacity.projection(coordinator,{"session":scope,"context":"payer"},storage.payer)
	check("G1 exact CHAR capacity fill counts coin weight once",[400,400],[load.load,load.capacity])
	var extra := money_request("source").merged({"profile":"gold","quantity":2})
	var more: Dictionary = items.money.intake(coordinator,extra); items.money.release_delivery(coordinator,extra)
	var store := request("source").merged({"action":"insert","id":more.record.id,"quantity":2,"destination":storage.source,"mode":"automatic"})
	items.collections.execute(coordinator,store); items.collections.release_delivery(coordinator,store)
	var full: Dictionary = items._possessions.duplicate(true)
	var transfer := request("source").merged({"action":"transfer","id":more.record.id,"quantity":1,"destination":storage.payer,"mode":"automatic"})
	check("G1 overweight exact admission rejects",false,items.collections.execute(coordinator,transfer).ok)
	check("G1 rejected capacity preserves all funds",full,items._possessions)
	var removal := request().merged({"action":"transfer","id":issued.record.id,"quantity":1,"destination":storage.recipient,"mode":"automatic"})
	items.collections.execute(coordinator,removal); items.collections.release_delivery(coordinator,removal)
	transfer = request("source").merged({"action":"transfer_fitting","id":more.record.id,"quantity":2,"destination":storage.payer,"mode":"automatic"})
	var fit: Dictionary = items.collections.execute(coordinator,transfer)
	check("G1 only explicit Fit moves smaller quantity",[true,1],[fit.ok,fit.get("fitting",{}).get("quantity",0)])
	items.collections.release_delivery(coordinator,transfer)
	# Return the removed coin to the unbound source, retaining 400 carried coins.
	var merchant_coin: Dictionary = items.collections._records(storage.recipient)[0]
	var restore := request("recipient").merged({"action":"transfer","id":merchant_coin.id,"quantity":1,"destination":storage.source,"mode":"automatic"})
	items.collections.execute(coordinator,restore); items.collections.release_delivery(coordinator,restore)
	coordinator.quote = terms(1,1000)
	var before: Dictionary = items._possessions.duplicate(true)
	check("G1 insufficient tender rejects unchanged",false,items.money.prepare(coordinator,money_request()).ok)
	check("G1 insufficient preserves records",before,items._possessions)
	coordinator.quote = terms(2,5)
	var r := money_request()
	var accepted: Dictionary = items.money.prepare(coordinator,r)
	check("G1 quote prepares actual available funds",true,accepted.ok)
	coordinator.quote.revision += 1
	check("G1 stale accepted terms reject",false,items.money.commit(coordinator,r,accepted).ok)
	check("G1 stale terms preserve records",before,items._possessions)
	coordinator.quote = terms(3,5); r = money_request(); accepted = items.money.prepare(coordinator,r)
	coordinator.fail_ack = true
	var committed: Dictionary = items.money.commit(coordinator,r,accepted)
	check("G1 committed tender retains only outstanding delivery",[false,true],[committed.ok,committed.get("committed",false)])
	check("G1 payment transfers actual five coins",[395,5],[count_coins("payer"),count_coins("recipient")])
	check("G1 pending acknowledgment cannot release",false,items.money.release_delivery(coordinator,r).ok)
	var pending: Dictionary = items._possessions.duplicate(true)
	items.money.commit(coordinator,r,accepted)
	check("G1 failed delivery retry never spends twice",pending,items._possessions)
	if recovery_course:
		if not restore_pending(r): return result()
		r.session = scope
	else: check("G1 unsupported pending settlement capture rejects",false,items.persistence.capture(coordinator,scope).ok)
	coordinator.fail_ack = false
	check("G1 retry finishes only outstanding acknowledgment",true,(items.persistence.recover_money(coordinator,r) if recovery_course else items.money.commit(coordinator,r,accepted)).ok)
	check("G1 acknowledgment delivered once",1,coordinator.deliveries)
	check("G1 current result retries before release",true,(items.persistence.recover_money(coordinator,r) if recovery_course else items.money.commit(coordinator,r,accepted)).ok)
	check("G1 completed retry does not acknowledge twice",1,coordinator.deliveries)
	check("G1 tender result releases",true,items.money.release_delivery(coordinator,r).ok)
	check("G1 payment records and indexes disappear",[0,0],[items.money._receipts.size(),items.money._committed_quotes.size()])
	var old: Dictionary = r.duplicate(true)
	check("G1 released request cannot spend again","stale_money_sequence",items.money.commit(coordinator,r,accepted).kind)
	r = money_request(); accepted = items.money.prepare(coordinator,r)
	check("G1 current quote cursor replaces permanent quote index","stale_quote_sequence",items.money.commit(coordinator,r,accepted).kind)
	for sequence in range(4,54):
		coordinator.quote = terms(sequence,1); r = money_request(); accepted = items.money.prepare(coordinator,r)
		var paid: Dictionary = items.money.commit(coordinator,r,accepted)
		if not paid.ok: check("G1 repeated real-coin payment succeeds "+str(sequence),true,false); break
		items.money.release_delivery(coordinator,r)
	check("G1 fifty payments conserve funds",[345,55],[count_coins("payer"),count_coins("recipient")])
	check("G1 repetition has no money bookkeeping history",[0,0,1 if recovery_course else 2,1],[items.money._receipts.size(),items.money._committed_quotes.size(),items.money._cursors.size(),items.money._quote_cursors.size()])
	check("G1 old callback still cannot act","stale_money_sequence",items.money.commit(coordinator,old,{}).kind)
	observations.boundary = "Real ITEM/CORE/DATA/RULE, controlled source/quote/admission/acknowledgment. No live ECON or native unfinished settlement claimed."
	return result()
func restore_pending(request_: Dictionary) -> bool:
	var captured: Dictionary = items.persistence.capture(coordinator,scope)
	check("G1 recovery-v1 captures genuinely unfinished delivery",true,captured.ok)
	if not captured.ok: observations.capture_failure = captured; return false
	var actor: Dictionary = core.actors.projection(scope,"player").record
	var hold: int = core.gates.acquire("g1-controlled-clock-capture",scope,["simulation"])
	var clock_read: Dictionary = core.calendar.capture_snapshot()
	core.gates.release(hold,"g1-controlled-clock-capture")
	check("G1 controlled pending restore captures paused clock",true,clock_read.ok)
	if not clock_read.ok: observations.clock_failure = clock_read; return false
	var clock: Dictionary = clock_read.state
	var records: Dictionary = items._possessions.duplicate(true)
	var counters: Dictionary = items._allocator.projection()
	coordinator.hold_preflight = true; coordinator.hold_readiness = true
	core.startup_route_changed("main_menu")
	core.request({"id":"g1-owner-pending-restore","mode":"load","origin":scope})
	var prepared: Dictionary = items.persistence.prepare(coordinator,core.ticket(),captured.payload)
	check("G1 owner pending restore prepares through CORE",true,prepared.ok)
	if not prepared.ok: observations.restore_failure = prepared; return false
	core.complete_preflight(core.ticket(),{"ok":true,"calendar_state":clock})
	if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	scope = core.snapshot().session; actor.session = scope; actor.content = items.definitions.content_ticket()
	check("G1 pending restore reconstructs real CHAR",true,core.actors.reconstruct(scope,core.ticket(),actor,[{"id":"controlled-source","provider":actor_source}]).ok)
	core.complete_baseline(core.ticket(),{"ok":true,"services":coordinator.bindings()})
	core.bind_item_restore_participants(core.ticket(),coordinator.bindings())
	var hydrated: Dictionary = items.persistence.publish(coordinator,core.ticket(),prepared.candidate,RestoreLinks.new())
	check("G1 owner pending delivery hydrates without payment",true,hydrated.ok)
	if not hydrated.ok: observations.restore_failure = hydrated; return false
	core.complete_readiness(core.ticket(),{"ok":true,"services":coordinator.bindings()})
	check("G1 restored pending coordinator ready",true,core.snapshot().ready)
	check("G1 pending hydration never allocates or spends",true,items._allocator.projection() == counters and items._possessions == records)
	check("G1 pending hydration does not acknowledge",0,coordinator.deliveries)
	check("G1 pending restored cursor rejects old issuance",request_.sequence,items.money._cursors.get("gold-tender-course:payer"))
	check("G1 pending recovery retains only actual quote",1,items.money._committed_quotes.size())
	return core.snapshot().ready
func result() -> Dictionary:
	return {"ok":not checks.is_empty() and checks.all(func(c: Dictionary): return c.expected == c.actual),"fixture":"ph-gold-v1","stage":"tender-recovery" if recovery_course else "tender","count":checks.size(),"checks":checks,"observations":observations,"engine":Engine.get_version_info(),"display":DisplayServer.get_name()}

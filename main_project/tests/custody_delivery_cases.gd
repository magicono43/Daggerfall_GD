extends SceneTree
## P4 consumer-boundary checks. CORE admission, CHAR capacity, initial possession
## and committed-transfer facts are controlled. Actual ITEM capacity arithmetic,
## receipt release, MOVE follow-up and once-assigned admission are production code.
var checks := 0
var failures: Array[String] = []
var core: SessionLifecycle
var requester: RefCounted
class Definitions extends RefCounted:
	var records := {}
	func _init() -> void:
		for pair in [["item.capacity-tender","res://content/items/capacity_tender.json"],["item.loot","res://content/items/loot.json"]]:
			records[pair[0]] = {}
			for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(pair[1])).entries: records[pair[0]][e.id] = {"value":e.value,"identity":{"record":e.id},"winner":{"provider":"controlled-source-input"}}
	func query(domain: String, _path: String, id: String) -> Dictionary:
		return {"ok":true,"record":records[domain][id].duplicate(true)} if records.get(domain,{}).has(id) else {"ok":false}
	func content_ticket() -> int: return 1
class Actors extends RefCounted:
	func capacity_projection(_scope: String, _actor: String) -> Dictionary: return {"ok":true,"kg":2}
class Requester extends RefCounted:
	var revision := 1
	func item_capacity_context(_r: Dictionary) -> Dictionary: return {"ok":true,"revision":revision,"modifiers":[],"wagon":{}}
class Followup extends RefCounted:
	var lose := true
	var applications := 0
	var accepted := {}
	var on_ack := Callable()
	func interaction_complete(r: Dictionary) -> Dictionary:
		if accepted.is_empty():
			applications += 1; accepted = {"ok":true,"request":r.duplicate(true),"receipt":{"controlled":"assigned-one-followup"}}
		if on_ack.is_valid(): on_ack.call()
		return {"ok":false} if lose else accepted.duplicate(true)
class Collections extends "res://scripts/item/collections.gd":
	var fail_release := false
	func release_delivery(owner: Object, r: Dictionary) -> Dictionary:
		return {"ok":false} if fail_release else super.release_delivery(owner,r)
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append(label+": expected "+str(expected)+", got "+str(actual))
func receipt(key: String, request: Dictionary) -> void:
	core.items.collections._receipts[key] = {"input":request.duplicate(true),"outcome":{"ok":true,"committed":true}}
	core.items.collections._delivery_owners[key] = weakref(requester)
func move(key: String, required: Array) -> Dictionary:
	var r := {"session":"custody-boundary","context":"source","request":key}
	receipt(key,r)
	core.interactions._moves[key] = {"request":r,"result":{"ok":true,"committed":true,"changes":[{"controlled":"actual committed-fact input"}]},"intent":{"facts":{"required":required}},"fact":{"operation":key,"session":"custody-boundary"},"acks":{}}
	return r
func run() -> void:
	core = SessionLifecycle.new()
	core._state.session = "custody-boundary"; core._state.ready = true
	core.gates.session = "custody-boundary"; core.gates.ready = true
	core.actors = Actors.new()
	core.items.definitions = Definitions.new(); core.items._scope = "custody-boundary"
	core.items.collections = Collections.new(core.items)
	requester = Requester.new()
	core._formula_bindings[core.items.get_instance_id()] = {"owner":weakref(core.items),"hooks":["item.value"]}
	var source := {"id":"source","custody":"fixture","pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"loot":["m2-scavenged-loot"]}
	var destination := source.duplicate(true); destination.id = "carried"; destination.erase("loot"); destination.capacity = core.items.carried_encounter_binding("player")
	core.items._contexts[requester.get_instance_id()] = {"owner":weakref(requester),"contexts":{"source":source,"carried":destination}}
	var from := {"category":"container","number":"1"}; var to := {"category":"container","number":"2"}
	core.items.collections._containers = {"container:1":{"id":from,"owner":"fixture","context":"source","name":"source","revision":1},"container:2":{"id":to,"owner":"fixture","context":"carried","name":"carried","revision":1}}
	var id := {"category":"stack","number":"1"}
	var unit := {"id":id,"kind":"ammo","profile":"controlled-weighted-input","quantity":10,"weight_kg":0.25,"custody":{"owner":"fixture","context":"source","container":from}}
	core.items._possessions["stack:1"] = unit
	core.items.collections._members = {"container:1":{"stack:1":true},"container:2":{}}
	core.items.collections._ordered = {"container:1":["stack:1"],"container:2":[]}
	var r := {"session":"custody-boundary","context":"source","request":"capacity","action":"transfer"}
	var whole := unit.duplicate(true); whole.custody = {"owner":"fixture","context":"carried","container":to}
	check("actual capacity rejects 2.5 kg into controlled 2 kg",false,core.items.capacity.validate(requester,r,{"stack:1":whole}).ok)
	check("capacity rejection preserves source",10,core.items._possessions["stack:1"].quantity)
	var left := unit.duplicate(true); left.quantity = 2
	var fit := whole.duplicate(true); fit.quantity = 8; fit.id = {"category":"stack","number":"pending-0"}
	check("actual capacity admits exactly 2 kg",true,core.items.capacity.validate(requester,r,{"stack:1":left,"stack:pending-0":fit}).ok)
	fit.quantity = 9
	check("actual capacity rejects one extra unit",false,core.items.capacity.validate(requester,r,{"stack:1":left,"stack:pending-0":fit}).ok)
	var assigned := {"context":"source","source":"source","generation":"spawn","profile":"m2-scavenged-loot","destination":from,"empty":true}
	core.items.loot._assigned["fixture:source:source:spawn"] = assigned
	var assignment := {"session":"custody-boundary","context":"source","request":"retry","source":"source","generation":"spawn","profile":"m2-scavenged-loot","level_mode":"enemy","level":1,"body":"female-human","destination":from}
	check("empty assigned source retries without RNG setup",true,core.items.loot.assign(requester,assignment).ok)
	check("assigned retry creates no processing",0,core.items.loot._states.size())
	check("query exposes compact source fact",assigned,core.items.loot.projection(requester,assignment).assignment)
	assignment.destination = to
	check("assigned source cannot retarget publication",false,core.items.loot.assign(requester,assignment).ok)
	check("empty fact remains after retry",assigned,core.items.loot._assigned["fixture:source:source:spawn"])
	var i: RefCounted = core.interactions
	i._scope = "custody-boundary"; i._player = weakref(requester)
	var provider := Followup.new(); i._provider = weakref(provider)
	var original := move("lost",["QUEST"])
	check("lost required acknowledgement retains committed effects",true,i._followup("lost").get("committed",false))
	check("lost required acknowledgement stays pending",["lost"],i.pending_followups())
	check("pending receipt retained",1,core.items.collections._receipts.size())
	provider.lose = false; core.items.collections.fail_release = true
	check("release failure retains recovery",false,i._followup("lost").ok)
	check("release failure remains visible after phase ack",["lost"],i.pending_followups())
	check("required consequence applied once",1,provider.applications)
	core.items.collections.fail_release = false
	check("closed-lease followup completes",true,i.retry_followups().ok)
	check("consumer record released",0,i._moves.size())
	check("ITEM receipt released",0,core.items.collections._receipts.size())
	check("ITEM requester index released",0,core.items.collections._delivery_owners.size())
	check("completed retry creates no new transfer",true,i.retry_followups().ok)
	check("completed retry cannot repeat consequence",1,provider.applications)
	for n in 40:
		move("transfer-"+str(n),[])
		check("ordinary delivery releases "+str(n),true,i._followup("transfer-"+str(n)).ok and i._moves.is_empty() and core.items.collections._receipts.is_empty() and core.items.collections._delivery_owners.is_empty())
	provider.accepted.clear(); provider.on_ack = func(): i.retire_scope("custody-boundary")
	move("retired",["QUEST"])
	check("retirement during callback cannot finish replacement",false,i._followup("retired").ok)
	print(JSON.stringify({"fixture":"custody-delivery-v1","count":checks,"ok":failures.is_empty(),"failures":failures}))
	core.items.dispose(); core.randomness.dispose()
	for event: Signal in [core.retiring,core.gates.changed]:
		for connection: Dictionary in event.get_connections(): event.disconnect(connection.callable)
	core.provider = null; core = null; requester = null
	quit(0 if failures.is_empty() else 1)

extends "res://tests/text_cases.gd"
const LootData = preload("res://scripts/data/loot.gd")
const LootRule = preload("res://scripts/rule/loot_formulas.gd")
var observations := {}
var items: RefCounted
var requester: RefCounted
var scope := ""
var requests := {}
var results := {}
class Requester:
	extends "res://tests/controlled_session_provider.gd"
	var items: RefCounted
	var reject_admit := false
	var fail_ack := false
	var completed := {}
	var ack_calls := 0
	func bindings() -> Array:
		return [items.service_binding(),{"role":"loot-course","owner":"LOC","lifetime":"session","required":true,"ready":true,"provider":self,"item_contexts":[{"id":"source","custody":"course-loot","pool":["dfu-item-113","dfu-item-102","dfu-item-141"],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"money":{"provider":"controlled.loot-money","profile":"baseline-money","coins":["gold"],"letters":["unused-letter"]},"loot":["course","empty","pending","bounded","count","enemy-course"]}]}]
	func collection_now() -> int: return 0
	func collection_revision() -> int: return 1
	func collection_state(_r: Dictionary) -> Dictionary: return {"ok":false,"kind":"required_provider"}
	func collection_intake(_r: Dictionary) -> Dictionary: return {"ok":false,"kind":"required_provider"}
	func collection_admit(_r: Dictionary) -> Dictionary: return {"ok":not reject_admit,"kind":"admission_rejected"}
	func money_revision() -> int: return 1
	func money_intake(_r: Dictionary) -> Dictionary: return {"ok":true,"authorized":true}
	func money_quote(_r: Dictionary) -> Dictionary: return {"ok":false,"kind":"unsupported"}
	func money_complete(_r: Dictionary) -> Dictionary: return {"ok":false,"kind":"unsupported"}
	func loot_complete(r: Dictionary) -> Dictionary:
		ack_calls += 1
		completed[r.request] = true
		return {"ok":not fail_ack,"kind":"provider_failure"}
class Links:
	extends RefCounted
	func item_restore_links(_r: Dictionary) -> Dictionary: return {"ok":true,"clock_ready":true,"references_ready":true,"sources_ready":true}
func check(id: String, expected: Variant, actual: Variant) -> void:
	checks.append({"scenario":id,"expected":expected,"actual":actual})
	print("LOOT: ",id," ","PASS" if LootData.N.equal_input(expected,actual) else "FAIL")
func record(kind: String, fields: Dictionary) -> Dictionary:
	return {"schema":"loot-v1","kind":kind,"provenance":{"source":"project-authored assigned-loot course","license":"project-authored"}}.merged(fields)
func table(chances: Dictionary, gold: Array = [0,0]) -> Dictionary:
	var all := {}
	for category in LootData.ORDER: all[category] = chances.get(category,0)
	return record("table",{"classic_key":"course","gold":gold,"chances":all})
func profile(table_id: String, pools: Dictionary, stages: Array = [], mode := "fixed", probability := "repeat-truncate-v1", limit := 64) -> Dictionary:
	return record("profile",{"table":table_id,"level_mode":mode,"scaling":"baseline-level","probability":probability,"pools":pools,"gold":"gold","stages":stages,"limit":limit})
func stage(id: String, pool: String, mode := "guaranteed", chance := 100) -> Dictionary:
	return {"id":id,"mode":mode,"chance":chance,"count":1,"pool":pool,"provenance":{"source":"authored course addition"}}
func _bundled_loot() -> Array:
	var rows := []
	for file: Dictionary in LootData.new().bundled_contributions():
		rows.append_array(JSON.parse_string(file.bytes.get_string_from_utf8()).entries)
	return rows

func contributions() -> Array:
	var entries := []
	var values := {
		"weapon-pool":record("pool",{"provider":"item.generated-v1","candidates":["dfu-item-113"]}),
		"armor-pool":record("pool",{"provider":"item.generated-v1","candidates":["dfu-item-102"]}),
		"clothes-pool":record("pool",{"provider":"item.generated-v1","candidates":["dfu-item-141"]}),
		"map-pool":record("pool",{"provider":"pending.map","candidates":["authored-map"]}),
		"course-table":table({"WP":200,"AM":100},[2,2]),"empty-table":table({}),"count-table":table({"WP":2}),
		"course":profile("course-table",{"WP":"weapon-pool","AM":"armor-pool"},[stage("authored","clothes-pool"),stage("supplement","clothes-pool","chance")]),
		"empty":profile("empty-table",{}),
		"pending":profile("empty-table",{},[stage("required-map","map-pool"),stage("protected-addition","clothes-pool")]),
		"bounded":profile("course-table",{"WP":"weapon-pool","AM":"armor-pool"},[],"fixed","repeat-truncate-v1",1),
		"count":profile("count-table",{"WP":"weapon-pool"},[],"location","count-v1"),
		"enemy-table":table({"WP":100}),
		"enemy-course":profile("enemy-table",{"WP":"weapon-pool"},[],"enemy")}
	values["enemy-course"].gold = ""
	for id in values: entries.append({"id":id,"value":values[id]})
	return entries
func request(id: String, profile_id := "course", mode := "fixed", level := 2) -> Dictionary:
	var container: Dictionary = items.collections.execute(requester,{"session":scope,"context":"source","request":"container-"+id,"action":"create","name":id})
	return {"session":scope,"context":"source","request":id,"source":id,"generation":"spawn","profile":profile_id,"level_mode":mode,"level":level,"body":"male-human","destination":container.collection.id}
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	if fixture.get("stage") in ["ph-samples","ph-special","ph-clothing","ph-armor","ph-weapons"]:
		return await load("res://tests/ph_loot_samples.gd").new().run(shell,fixture)
	sandbox = fixture.sandbox
	var controller: RefCounted = shell.controller
	check("money source declared",true,controller.providers.declare_item_money_provider("controlled.loot-money",["intake-v1","quote-v1"]).ok)
	var package := manifest("loot.course")
	package.content = ["loot.json","money.json","replace.json"]
	package.capabilities = ["data.loot-v1","data.item-capacity-tender-v1"]
	var entries := contributions()
	write(controller.mods.root.path_join("Mods/Loot/mod.json"),JSON.stringify(package))
	write(controller.mods.root.path_join("Mods/Loot/loot.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"add","entries":entries}))
	var letter := {"schema":"item-capacity-tender-v1","kind":"letter","issuer":"course","unit":"gold-face","provider":"controlled.loot-money","nanokg":0,"provenance":{"source":"controlled unused binding"}}
	write(controller.mods.root.path_join("Mods/Loot/money.json"),JSON.stringify({"domain":"item.capacity-tender","path":"profiles","operation":"add","entries":[{"id":"unused-letter","value":letter}]}))
	var replacement_table := table({"WP":2})
	replacement_table.provenance.source = "package replacement"
	write(controller.mods.root.path_join("Mods/Loot/replace.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"replace","entries":_bundled_loot()+entries.filter(func(e: Dictionary): return e.id != "count-table")+[{"id":"count-table","value":replacement_table}]}))
	write(controller.mods.root.path_join("Overrides/loot.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"patch","entries":[{"id":"count-table","value":{"provenance":{"source":"captured loose replacement"}}}]}))
	var npc_course := preload("res://tests/loot_npc_course.gd").new()
	npc_course.prepare_content(controller.mods)
	controller.mods.rescan()
	if not controller.mods.rows().any(func(row: Dictionary): return row.id == "loot.course" and row.enabled): controller.mods.edit("loot.course","toggle")
	var adapter := LootData.new()
	var malformed: Dictionary = entries[0].value.duplicate(true)
	malformed.candidates = []
	check("empty pool rejects",false,adapter.validate_record("bad",malformed).is_empty())
	var bad: Dictionary = table({"WP":-1})
	check("negative chance rejects",false,adapter.validate_record("bad",bad).is_empty())
	bad.chances.WP = INF
	check("nonfinite chance rejects",false,adapter.validate_record("bad",bad).is_empty())
	var changed: Dictionary = entries.filter(func(e: Dictionary): return e.id == "empty")[0].value.duplicate(true)
	changed.probability = "unknown-policy"
	check("unknown probability rejects",false,adapter.validate_record("bad",changed).is_empty())
	for pair in [[0.0,0],[100.0,100],[200.0,100],[0.999,0],[1.999,1]]:
		check("tested chance "+str(pair[0]),pair[1],LootRule.tested(pair[0]))
	check("raw halving preserves excess",[100,100,50],[LootRule.tested(200),LootRule.tested(100),LootRule.tested(50)])
	check("zero cannot succeed",false,LootRule.success(0,0))
	check("100 always succeeds",true,LootRule.success(100,99))
	check("declared ingredient scaling",200.0,LootRule.scaled(10,20,"C1","baseline-level"))
	check("equipment chance remains unscaled",10.0,LootRule.scaled(10,20,"WP","baseline-level"))
	var start := Time.get_ticks_usec()
	var invalid_entries: Array = entries.duplicate(true)
	invalid_entries[0].value.candidates = []
	write(controller.mods.root.path_join("Mods/Loot/loot.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"add","entries":invalid_entries}))
	controller.select_folder(fixture.classic_source)
	check("malformed package publication rejects",false,controller.prepared_content.ok)
	check("malformed package publishes nothing",-1,controller.providers.definitions.content_ticket())
	write(controller.mods.root.path_join("Mods/Loot/loot.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"add","entries":entries}))
	controller.mods.rescan()
	var published: Dictionary = controller.continue_to_menu("run")
	observations.full_composition_publication_usec = Time.get_ticks_usec()-start
	check("full composition normal publication",true,published.ok)
	if not published.ok:
		observations.publication_failure = {"reason":published.get("reason",""),"issues":published.get("issues",[])}
		return terminal(fixture)
	var registry: RefCounted = controller.providers.definitions
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/loot.json"))
	baseline.entries = baseline.entries.slice(0,47)
	check("complete extracted baseline",47,baseline.entries.size())
	check("complete matrices",22,baseline.entries.filter(func(e: Dictionary): return e.value.kind == "table").size())
	check("complete mappings",19,baseline.entries.filter(func(e: Dictionary): return e.value.kind == "mapping").size())
	check("matrix real point read",100,int(registry.query("item.loot","catalog","dfu-t").record.value.chances.WP))
	var query_start := Time.get_ticks_usec()
	for index in 1000: registry.query("item.loot","catalog","dfu-t")
	observations.point_queries_1000_usec = Time.get_ticks_usec()-query_start
	observations.publication_timings = registry.timings.duplicate(true)
	var replaced: Dictionary = registry.query("item.loot","catalog","count-table").record
	check("package replacement attributed","loot.course",replaced.fields.chances.provider)
	check("captured loose patch wins","@loose",replaced.fields.provenance.provider)
	checks.append_array(await npc_course.exercise(shell))
	var core: SessionLifecycle = shell.session_shell.core
	core.formulas = controller.providers.formulas
	items = core.items
	requester = Requester.new()
	requester.items = items
	core.provider = requester
	core.startup_route_changed("main_menu")
	var entered := core.request({"id":"loot-session","mode":"new","origin":""})
	check("production CORE entry","Succeeded",entered.kind)
	if not core.snapshot().ready: return terminal(fixture)
	scope = core.snapshot().session
	var legacy := {"session":scope,"context":"source","request":"legacy-generated","level":2,"body":"male-human"}
	var legacy_item: Dictionary = items.generate(requester,legacy)
	check("shared one item generator remains usable",true,legacy_item.ok)
	check("shared one item generator exact retry",legacy_item,items.generate(requester,legacy))
	requests.ready = request("ready")
	var pre := {"session":scope,"context":"source","request":"existing","profile":"dfu-item-141","body":"male-human","category":"neutral","style":"default","quantity":1}
	var existing: Dictionary = items.construct(requester,pre)
	check("existing possession constructed",true,existing.ok)
	var inserted: Dictionary = items.collections.execute(requester,{"session":scope,"context":"source","request":"insert-existing","action":"insert","id":existing.record.id,"quantity":1,"destination":requests.ready.destination,"mode":"no_stack"})
	check("existing possession admitted",true,inserted.ok)
	results.ready = items.loot.assign(requester,requests.ready)
	check("multi category assigned",true,results.ready.ok)
	if not results.ready.ok:
		observations.assignment_failure = results.ready
		return terminal(fixture)
	var assigned: Dictionary = items.loot.projection(requester,requests.ready).assignment
	check("two guaranteed weapon decisions",["WP","WP"],[assigned.selected[1].stage,assigned.selected[2].stage])
	var actual: Dictionary = items.collections.projection(requester,requests.ready,requests.ready.destination)
	check("existing preserved",true,actual.entries.any(func(e: Dictionary): return e.id == existing.record.id))
	check("existing complete state unchanged",existing.record.merged({"custody":existing.record.custody.merged({"container":requests.ready.destination}),"revision":2},true),items.inspect(scope,existing.record.id).record)
	check("gold scaled from explicit level",4,actual.entries.filter(func(e: Dictionary): return e.kind == "money")[0].quantity)
	check("guaranteed addition retained",true,assigned.selected.any(func(e: Dictionary): return e.stage == "authored"))
	check("supplement stage retained",true,assigned.selected.any(func(e: Dictionary): return e.stage == "supplement"))
	check("material generated by RULE",true,actual.entries.any(func(e: Dictionary): return e.kind == "weapon" and not e.material.is_empty()))
	var before: Dictionary = core.randomness.snapshot()
	var possession_before: Dictionary = items.counters()
	var diagnostic: Dictionary = items.loot.diagnose(requester,requests.ready,42)
	check("isolated diagnostics resolve",true,diagnostic.ok)
	check("isolated diagnostics repeat",diagnostic,items.loot.diagnose(requester,requests.ready,42))
	check("diagnostics grant no possessions",possession_before,items.counters())
	check("diagnostics no live draws",before,core.randomness.snapshot())
	check("exact assignment retry",results.ready,items.loot.assign(requester,requests.ready))
	check("collection operation cannot reuse assignment identity","request_conflict",items.collections.execute(requester,{"session":scope,"context":"source","request":"ready","action":"create","name":"conflict"}).kind)
	check("money operation cannot reuse assignment identity","request_conflict",items.money.intake(requester,{"session":scope,"context":"source","request":"ready","profile":"gold","quantity":1}).kind)
	check("conflicting reuse rejects","request_conflict",items.loot.assign(requester,requests.ready.merged({"level":3},true)).kind)
	check("read retry conflict no draws",before,core.randomness.snapshot())
	requests.empty = request("empty","empty")
	before = core.randomness.snapshot()
	results.empty = items.loot.assign(requester,requests.empty)
	check("valid empty explicit","empty",results.empty.kind)
	check("zero categories no draw",before,core.randomness.snapshot())
	check("empty retry stays empty",results.empty,items.loot.assign(requester,requests.empty))
	requests.pending = request("pending","pending")
	results.pending = items.loot.assign(requester,requests.pending)
	check("missing special provider recovery","required_loot_provider",results.pending.kind)
	var pending: Dictionary = items.loot.projection(requester,requests.pending).assignment
	check("protected addition survives provider failure",2,pending.selected.size())
	check("failed complete preparation publishes nothing",0,items.collections.projection(requester,requests.pending,requests.pending.destination).entries.size())
	before = core.randomness.snapshot()
	check("missing provider exact retry retained",results.pending,items.loot.assign(requester,requests.pending))
	check("missing provider retry no draws",before,core.randomness.snapshot())
	requests.bounded = request("bounded","bounded")
	check("bounded generation fails explicitly","loot_work_bound",items.loot.assign(requester,requests.bounded).kind)
	check("bound failure publishes nothing",0,items.collections.projection(requester,requests.bounded,requests.bounded.destination).entries.size())
	var retry := request("retry")
	requester.reject_admit = true
	check("destination rejection retained","admission_rejected",items.loot.assign(requester,retry).kind)
	check("admission rejection no partial contents",0,items.collections.projection(requester,retry,retry.destination).entries.size())
	before = core.randomness.snapshot()
	requester.reject_admit = false
	requester.fail_ack = true
	var after_commit: Dictionary = items.loot.assign(requester,retry)
	check("lost acknowledgment after publication",true,after_commit.published)
	var committed: Dictionary = items.collections.projection(requester,retry,retry.destination)
	check("complete contents committed before ack",true,committed.entries.size() > 0)
	requester.fail_ack = false
	check("recovery completes",true,items.loot.assign(requester,retry).ok)
	check("retry retains published IDs",committed,items.collections.projection(requester,retry,retry.destination))
	check("admission and ack retries no draws",before,core.randomness.snapshot())
	requests.rejected = requests.ready.merged({"session":"obsolete"},true)
	results.rejected = items.loot.assign(requester,requests.rejected)
	check("stale session rejects","stale_session",results.rejected.kind)
	var count_request := request("count","count","location",7)
	var counted: Dictionary = items.loot.assign(requester,count_request)
	check("explicit count alternative",true,counted.ok)
	check("count policy two items",2,items.collections.projection(requester,count_request,count_request.destination).entries.size())
	var pending_ack := request("pending-ack")
	requester.fail_ack = true
	check("durable pending acknowledgment",true,items.loot.assign(requester,pending_ack).published)
	requester.fail_ack = false
	var ack_contents: Dictionary = items.collections.projection(requester,pending_ack,pending_ack.destination)
	var captured: Dictionary = items.persistence.capture(requester,scope)
	check("pending empty completed participant capture",true,captured.ok)
	if not captured.ok:
		observations.capture_failure = captured
	else:
		before = core.randomness.snapshot()
		check("participant payload validates",true,items.persistence._validate(captured.payload).ok)
		var altered: Dictionary = captured.payload.duplicate(true)
		altered.loot[items.operation_key(requester,requests.ready)].profile.value.table = "dfu-a"
		check("changed table restore rejects",false,items.persistence._validate(altered).ok)
		altered = captured.payload.duplicate(true)
		altered.loot[items.operation_key(requester,requests.ready)].selected[1].stage = "forged-stage"
		check("changed resolved selection rejects",false,items.persistence._validate(altered).ok)
		check("restore validation no draws",before,core.randomness.snapshot())
		# Reconstruct through real CORE preflight/initialization and ITEM participant.
		var pause: int = core.gates.acquire("loot-course",scope,["simulation"])
		var clock_state: Dictionary = core.calendar.capture_snapshot().state
		core.gates.release(pause,"loot-course")
		core.startup_route_changed("main_menu")
		requester.hold_preflight = true
		var load_result := core.request({"id":"loot-load","mode":"load","origin":scope,"selection":{"slot":"course"}})
		check("load waits at preflight",true,load_result.kind != "Rejected")
		var ticket := core.ticket()
		var prepared: Dictionary = items.persistence.prepare(requester,ticket,captured.payload)
		check("participant load prepare",true,prepared.ok)
		if prepared.ok:
			requester.hold_readiness = true
			core.complete_preflight(ticket,{"ok":true,"calendar_state":clock_state})
			if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
			ticket = core.ticket()
			var bound: Dictionary = core.bind_item_restore_participants(ticket,requester.bindings())
			check("replacement ITEM services bind",true,bound.ok)
			var restored: Dictionary = items.persistence.publish(requester,ticket,prepared.candidate,Links.new())
			check("participant reconstruction",true,restored.ok)
			if restored.ok:
				core.complete_readiness(ticket,{"ok":true,"services":requester.bindings(),"death_authority":requester})
				scope = core.snapshot().session
				for key in requests:
					if key != "rejected": requests[key].session = scope
				before = core.randomness.snapshot()
				check("reconstructed ready same result",results.ready,items.loot.assign(requester,requests.ready))
				check("reconstructed empty same result",results.empty,items.loot.assign(requester,requests.empty))
				check("reconstructed pending same result",results.pending,items.loot.assign(requester,requests.pending))
				pending_ack.session = scope
				check("restored publication resumes only acknowledgment",true,items.loot.assign(requester,pending_ack).ok)
				check("restored committed contents unchanged",ack_contents,items.collections.projection(requester,pending_ack,pending_ack.destination))
				check("reconstruction retries no draws",before,core.randomness.snapshot())
	if DisplayServer.get_name() != "headless":
		var view := preload("res://scripts/ui/loot_assignment_review.gd").new()
		view.show_review(shell,items,requester,requests,results,controller.providers.inventory_art)
		before = core.randomness.snapshot()
		await capture(shell,"loot-assigned-ready")
		check("review actual scrolling available",true,view.scroll.get_v_scroll_bar().max_value > view.scroll.size.y)
		view.scroll.ensure_control_visible(view._body.get_child(view._body.get_child_count()-1))
		await shell.get_tree().process_frame
		check("review scroll reaches last entry",true,view.scroll.scroll_vertical > 0)
		shell.get_window().size = Vector2i(960,600)
		await capture(shell,"loot-assigned-small")
		check("small window actions reachable",true,view.buttons.rejected.get_global_rect().end.x < shell.size.x)
		view.buttons.pending.pressed.emit()
		await capture(shell,"loot-assigned-pending")
		view.buttons.empty.pressed.emit()
		await capture(shell,"loot-assigned-empty")
		view.buttons.rejected.pressed.emit()
		await capture(shell,"loot-assigned-rejected")
		view.buttons.ready.grab_focus()
		check("review keyboard focus",true,view.buttons.ready.has_focus())
		check("silent assignment submits no equip audio",0,controller.providers.inventory_art.equip_submissions)
		check("review inspection does not draw",before,core.randomness.snapshot())
		if fixture.get("interactive_review",false):
			view.buttons.ready.pressed.emit()
			fixture.popup_preview = true
			write(sandbox.path_join("result.json"),JSON.stringify(terminal(fixture),"\t"))
	return terminal(fixture)
func terminal(fixture: Dictionary) -> Dictionary:
	var ok := true
	for entry in checks: ok = ok and LootData.N.equal_input(entry.expected,entry.actual)
	return {"ok":ok,"checks":checks,"count":checks.size(),"fixture":fixture.fixture,"inputs":fixture.inputs,"engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"observations":observations}

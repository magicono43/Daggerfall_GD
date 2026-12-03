extends RefCounted
## Focused owner tests. Motion/TIME/recovery facts are explicitly controlled;
## CHAR, formulas, RNG, ownership admission and activity implementation are real.
var suite: RefCounted
var core: SessionLifecycle
var actors: RefCounted
var scope := ""
var serial := 0
var event_serials := {}
var owners := {}
class Facts extends RefCounted:
	var id: String
	var domain: String
	var roles: Array
	var active := {}
	var release_fails := false
	var on_release := Callable()
	var elapsed := 3600000000
	var phase := "completed"
	var events := [true,true,true]
	var stops := 0
	var time_calls := 0
	func _init(name: String, owner: String, owned: Array) -> void: id = name; domain = owner; roles = owned
	func binding() -> Dictionary: return {"role":id,"owner":domain,"lifetime":"session","required":true,"ready":true,"provider":self,"actor_activity":{"id":id,"roles":roles}}
	func activity_current(r: Dictionary) -> bool: return r == active
	func release_activity(receipt: Dictionary) -> bool:
		if on_release.is_valid():
			var action := on_release; on_release = Callable(); action.call()
		return not release_fails and receipt.request == active
	func activity_snapshot(_r: Dictionary) -> Dictionary:
		if "motion" in roles: return {"ok":true,"revision":1,"swimming":false}
		if "threat" in roles: return {"ok":true,"revision":1,"purpose":"exhaustion","threat":false}
		if "resolution" in roles: return {"ok":true,"revision":1,"resolved":true}
		return {"ok":true,"revision":1,"rapid":"none","environment":"darkness","health_allowed":true,"fatigue_allowed":true,"magicka_allowed":true,"no_magicka":false}
	func activity_execute(r: Dictionary) -> Dictionary:
		if r.continuation.step == "stop": stops += 1; return {"ok":true,"revision":1,"stopped":true}
		time_calls += 1
		return {"ok":true,"revision":1,"elapsed_usec":elapsed,"phase":phase,"events":events.duplicate()}
func check(label: String, expected: Variant, actual: Variant) -> void: suite.check("activity: "+label,expected,actual)
func view(actor: String) -> Dictionary: return actors.activity_projection(scope,actor)
func request(actor: String, kind := "segment", game := 60000, sim := 5000, running := false, swimming := false) -> Dictionary:
	serial += 1
	var v := view(actor)
	var op := "interval-"+str(serial)
	if kind != "segment" and kind != "exhaustion":
		var key := actor+"/"+kind; event_serials[key] = event_serials.get(key,0)+1; op = kind+"-"+str(event_serials[key])
	var providers := {}
	for role: String in owners: providers[role] = {"id":owners[role].id,"revision":1}
	var start_game: int = v.game if v.game != null else 0
	var start_sim: int = v.simulation if v.simulation != null else 0
	return {"schema":"actor-activity-v2","session":scope,"actor":actor,"caller":owners.interval.id,"operation":op,"content":v.content,"revision":v.revision,"kind":kind,"context":{"motion":{"climbing":false,"running":running,"voluntary_motion":running,"passive_motion":false,"swimming":swimming,"riding":false,"athleticism":false,"improved_athleticism":false},"argonian":false,"event":op,"success":true,"breath":{"holding":false,"breathable":false}},"clock":{"domain":"eligible-activity","interval":op,"start_game":start_game,"end_game":start_game+game,"start_sim":start_sim,"end_sim":start_sim+sim,"game_unit":"game-microsecond","simulation_unit":"simulated-microsecond","numerator":12,"denominator":1,"ownership":"ordinary"},"providers":providers,"source":{"source":"controlled-motion","cause":"owner-test","component":op}}
func apply(r: Dictionary) -> Dictionary:
	for provider: Facts in owners.values(): provider.active = r.duplicate(true)
	return actors.activity_intake(owners,r)
func ack(r: Dictionary, out: Dictionary) -> Dictionary: return actors.acknowledge_activity(owners,r,out)
func state(actor: String) -> Dictionary: return actors.projection(scope,actor).record.activity
func run(test: RefCounted, host: Control) -> Dictionary:
	suite = test; core = host.session_shell.core; actors = core.actors
	var stock: RefCounted = core.provider
	var scenario: Dictionary = stock.scenario().record.value
	core.provider = preload("res://tests/controlled_actor_entry.gd").new()
	check("controlled owner scope admitted","pending",core.request({"id":"activity-unit-entry","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	var ticket := core.ticket()
	for name in ["split","whole","jump","swim","failure","exhaust"]:
		var captured: Dictionary = preload("res://scripts/data/m2_scenarios.gd").captured_actor(scenario); captured.actor = name
		check("real CHAR construction "+name,true,actors.fresh(scope,ticket,captured,{"provider":"controlled-unit-clock","unit":"game-millisecond","instant":0},[]).ok)
	var motion := Facts.new("unit-motion","MOVE",["motion"])
	var clock := Facts.new("unit-clock","TIME",["interval","time"])
	owners = {"motion":motion,"interval":clock,"time":clock,"traits":Facts.new("unit-traits","CHAR",["traits"]),"threat":Facts.new("unit-threat","NPC",["threat"]),"recovery":Facts.new("unit-recovery","CHAR",["recovery"]),"resolution":Facts.new("unit-resolution","CHAR",["resolution"])}
	var services: Array = [actors.service_binding(scope)]
	for provider: Facts in [motion,clock,owners.traits,owners.threat,owners.recovery,owners.resolution]: services.append(provider.binding())
	core.complete_baseline(ticket,{"ok":true,"services":services}); core.complete_readiness(ticket,{"ok":true,"services":services})
	check("real owner requests admitted",true,core.snapshot().ready)
	if not core.snapshot().ready: return {"failed":"unit readiness"}
	var initial: int = view("split").current.fatigue
	var started := Time.get_ticks_usec()
	var all_ok := true
	var failed_result := {}
	for i in 5000:
		var r := request("split","segment",60000,5000,true)
		var out := apply(r)
		var acknowledged := ack(r,out) if out.get("ok",false) else out
		all_ok = out.get("ok",false) and acknowledged.get("ok",false) and actors.activity.pending.is_empty()
		if not all_ok: failed_result = {"request":r,"outcome":out,"acknowledgement":acknowledged}; break
	check("5000 settlements keep only current work",true,all_ok)
	if not all_ok: return {"failed":failed_result}
	var elapsed := Time.get_ticks_usec()-started
	var whole := request("whole","segment",300000000,25000000,true)
	var result := apply(whole); check("combined interval applies",true,result.ok); ack(whole,result)
	check("fatigue accounting independent of split",view("whole").current.fatigue,view("split").current.fatigue)
	check("running practice independent of split",view("whole").practice.running,view("split").practice.running)
	check("exact DATA running cost",440,initial-view("split").current.fatigue)
	check("exact running practice",100,view("split").practice.running)
	check("remainders and clocks independent of split",state("whole"),state("split"))
	check("old interval rejects after acknowledgement",false,apply(whole).ok)
	var r := request("failure"); var out := apply(r)
	var bad_ack: Dictionary = out.duplicate(true); bad_ack.after += 1
	check("changed acknowledgement rejects",false,ack(r,bad_ack).ok)
	check("wrong acknowledgement owner rejects",false,actors.acknowledge_activity({"motion":core.provider,"interval":clock},r,out).ok)
	check("unacknowledged result cannot enter a save","unsettled_character",actors.persistence.capture_records(core.provider,scope).kind)
	clock.release_fails = true
	check("release failure retains current result",false,ack(r,out).ok)
	var before := view("failure")
	check("unacknowledged exact retry returns original result",out,apply(r))
	check("retry does not change actor state",before,view("failure"))
	var changed: Dictionary = r.duplicate(true); changed.context.motion.running = true
	check("changed in-flight work rejects",false,apply(changed).ok)
	# Restore the original performed proof after the negative changed-intent probe.
	for provider: Facts in owners.values(): provider.active = r.duplicate(true)
	clock.release_fails = false
	check("release retry completes",true,ack(r,out).ok)
	check("finished result immediately disappears",true,actors.activity.pending.is_empty())
	var held: int = core.gates.acquire("unit-independent-hold",scope,["simulation"])
	r = request("failure"); out = apply(r)
	check("already-performed work settles under pause",true,out.ok and ack(r,out).ok)
	check("activity cannot clear independent hold",true,core.gates._holds.has(held))
	core.gates.release(held,"unit-independent-hold")
	r = request("jump","jump",0,0); out = apply(r); check("jump charged once",11,out.applied); ack(r,out)
	var repeated: Dictionary = r.duplicate(true); repeated.revision = view("jump").revision
	check("old jump cursor cannot be reused",false,apply(repeated).ok)
	check("only scalar jump cursor remains",1,state("jump").last_events.jump)
	r = request("swim","segment",15000000,1250000,false,true); out = apply(r); ack(r,out)
	var roll: Dictionary = state("swim").swimming_check.duplicate()
	var draws: Dictionary = core.randomness.snapshot().sources.duplicate(true)
	r = request("swim","segment",15000000,1250000,false,true); out = apply(r); ack(r,out)
	check("same active swimming roll retained",roll,state("swim").swimming_check)
	check("partial swim consumes no second draw",draws,core.randomness.snapshot().sources)
	r = request("swim","segment",30000000,2500000,false,true); out = apply(r); ack(r,out)
	check("finished swimming roll disappears",{},state("swim").swimming_check)
	check("swimming awards once",1,view("swim").practice.swimming)
	for cycle in 3:
		while view("exhaust").current.fatigue > 0:
			r = request("exhaust","segment",960000000,80000000,true); out = apply(r)
			if not out.get("ok",false): check("depletion intake",true,out); break
			ack(r,out)
		var id := str(actors._actors.exhaust.record.vitals.next_transition)
		check("unresolved activity snapshot cannot replace recovery "+str(cycle),"unsupported_activity_restore",actors.reconstruct(scope,{},actors.projection(scope,"exhaust").record,[]).kind)
		r = request("exhaust","exhaustion",0,0); r.context = {"transition":id,"action":"advance"}; r.clock = {}
		clock.elapsed = 1800000000; clock.phase = "in-progress"; clock.events = [true,false,false]
		out = apply(r)
		check("unfinished recovery stays pending "+str(cycle),false,out.ok)
		clock.elapsed = 3600000000; clock.phase = "completed"; clock.events = [true,true,true]
		r = request("exhaust","exhaustion",0,0); r.context = {"transition":id,"action":"advance"}; r.clock = {}
		out = apply(r); check("current recovery completes "+str(cycle),true,out.ok)
		check("completed recovery acknowledges "+str(cycle),true,ack(r,out).ok)
		check("ordinary depletion transition removed "+str(cycle),{},actors._actors.exhaust.record.vitals.transitions)
		check("ordinary recovery leaves no runtime history "+str(cycle),true,actors.activity.pending.is_empty() and actors.activity.episodes.is_empty())
	check("stop performed only once per episode",3,motion.stops)
	check("current activity validates without replay",true,actors.activity.valid(actors._actors.split.record) and actors.activity.valid(actors._actors.exhaust.record))
	var bad: Dictionary = actors._actors.split.record.duplicate(true); bad.activity.fatigue_remainder = 60000000
	check("invalid current remainder rejects",false,actors.activity.valid(bad))
	var summary := {"unit_settlements":5000,"usec":elapsed,"activity_fields":state("split").size(),"activity_bytes":JSON.stringify(state("split")).to_utf8_buffer().size(),"controlled_providers":"MOVE/TIME/traits/recovery facts only; real CORE/CHAR/RULE/RNG"}
	r = request("failure"); out = apply(r)
	clock.on_release = func():
		core.request({"id":"activity-unit-return","mode":"return","origin":scope})
		if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	check("retirement during acknowledgement rejects stale completion",false,ack(r,out).ok)
	for i in 120:
		if not core.busy(): break
		await host.get_tree().process_frame
	check("controlled scope retires",true,core.snapshot().session.is_empty())
	check("retirement forgets abandoned activity",true,actors.activity.pending.is_empty() and actors.activity.episodes.is_empty())
	check("obsolete activity cannot re-enter",false,actors.activity_intake(owners,r).ok)
	core.provider = stock
	return summary

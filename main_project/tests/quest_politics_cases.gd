extends RefCounted
const F = preload("res://scripts/fact/standing.gd")
const Reception = preload("res://scripts/fact/talk_reception.gd")
const P = "packs/lantern.pack#"
const A = P+"chapter"
const B = P+"neighbor"
const C = P+"fixed"
const D = "packs/dfu#faction-"
const WEST = D+"201"
const EAST = D+"202"
const FAR = D+"207"
var test
var f
var c
var scope: String
var events := []

static func route(path: Array, weight: int, divisor := 2, rounding := "zero", repeat := true) -> Dictionary:
	return {"path":path,"weight":weight,"divisor":divisor,"round":rounding,"repeat":repeat}

static func setup(rows: Array) -> void:
	var fixed: Dictionary = rows[2].value
	var neighbor := {"path":"packs/lantern.pack","id":"neighbor"}
	var child := {"path":"packs/lantern.pack","id":"chapter"}
	fixed.data.allies = [neighbor,{},child]
	fixed.data.enemies = [neighbor,child,child]
	var positive := route(["allies"],1)
	var negative := route(["enemies"],-1)
	fixed.politics_v1 = {"legacy":true,"policies":{"sum":[positive,negative],"reversed":[negative,positive],
		"distinct":[route(["enemies"],-1,2,"floor",false)],"cycle":[route(["allies","allies","allies"],1,2,"nearest")],
		"overflow":[route([],2147483647)]}}
	rows[1].value.data.allies = [{"path":"packs/lantern.pack","id":"fixed"}]
	rows[1].value.data.enemies = [neighbor]
	rows[0].value.politics_v1 = {"capacity":1}

func transition(action: String, first := WEST, second := EAST, cause := "simulation") -> Dictionary:
	return f.transition(c.provider,{"session":scope,"revision":f._links.revision,"first":first,"second":second,"action":action,"cause":cause})

func routed(id: String, amount: int, policy := "dfu") -> Dictionary:
	return test.request(id,amount,"delta").merged({"policy":policy,"graph_revision":f._links.revision})

func deliver(id: String, amount: int, policy := "dfu") -> Dictionary:
	var packet := routed(id,amount,policy)
	var result: Dictionary = f.change(c.provider,packet)
	if result.ok: f.acknowledge(c.provider,scope,packet.sequence)
	return result

func bind(owner) -> void:
	test = owner
	f = owner.f
	c = owner.c
	scope = owner.scope

func observe(event: Dictionary) -> void:
	events.append([event.action,f.relationship(scope,event.first,event.second).enemy,f.relationship(scope,event.second,event.first).enemy])

func exercise(a,owner) -> void:
	bind(owner)
	_tiny(a,owner)
	if not a.result().ok: return
	var live: RefCounted = f._links
	var profile := {}
	a.observations.politics = profile
	var streams: Dictionary = c.randomness.snapshot()
	var before: Dictionary = f._values.duplicate()
	var t := Time.get_ticks_usec()
	f.relationship_changed.connect(observe)
	var fresh := transition("rival")
	profile.link_us = Time.get_ticks_usec()-t
	a.check("first reciprocal",true,fresh.get("changed",false) and events==[["rival",true,true]])
	if not a.result().ok: return
	var packet := {"session":scope,"revision":live.revision,"first":WEST,"second":EAST,"action":"declare","cause":"simulation"}
	a.check("reject unauthorized",false,f.transition(self,packet).ok)
	for patch in [{"session":"old"},{"revision":0},{"cause":"unknown"},{"second":WEST},{"first":"missing"}]:
		a.check("reject "+str(patch),false,f.transition(c.provider,packet.merged(patch,true)).ok)
	a.check("same rivalry no event",true,not transition("rival").changed and events.size()==1)
	a.check("known borders",true,live.border(WEST,EAST) and live.border(D+"203",WEST) and not live.border(WEST,FAR) and not live.border(WEST,D+"508"))
	a.check("war needs rivalry",false,transition("declare",WEST,D+"203").ok)
	a.check("nonborder rivalry",true,transition("rival",WEST,FAR).ok and not transition("declare",WEST,FAR).ok)
	a.check("province type required",false,transition("declare",A,B).ok)
	a.check("war once",true,transition("declare").changed and not transition("declare",EAST,WEST).changed and live.wars.size()==1)
	a.check("native peace keeps independent",true,transition("peace",EAST,WEST,"native").changed and f.relationship(scope,WEST,EAST).enemy and not transition("peace",WEST,EAST,"native").changed)
	a.check("war-only expiry",true,transition("declare").changed and transition("end_rivalry",WEST,EAST,"expiry").changed and live.inspect(WEST,EAST).enemy)
	t = Time.get_ticks_usec()
	var held: Dictionary = live.capture()
	profile.capture_us = Time.get_ticks_usec()-t
	profile.politics_bytes = JSON.stringify(held).to_utf8_buffer().size()
	t = Time.get_ticks_usec()
	var compatible := F.Links.new().validate_candidate(c.actors.definitions,held)
	profile.preflight_us = Time.get_ticks_usec()-t
	a.check("sparse reciprocal preflight",true,compatible)
	var restored := F.Links.new()
	t = Time.get_ticks_usec()
	var valid := restored.prepare(c.actors.definitions,f._ticket) and restored.restore(held)
	profile.restore_us = Time.get_ticks_usec()-t
	a.check("hydrated war",true,valid and held==restored.capture())
	for field in ["participants","direction","source","policy","count","identity","capacity"]:
		var bad := held.duplicate(true)
		var key: String = bad.wars.keys()[0]
		match field:
			"participants": bad.wars[key].first = FAR
			"direction": bad.rows.erase(EAST)
			"source": bad.rows[EAST].enemies[0][1] = 1
			"policy": bad.policy = "unknown"
			"count": bad.rows[EAST].enemies.pop_back()
			"identity": bad.wars[key].id = 0
			"capacity": bad.rows[EAST].enemies.append([WEST,4])
		var probe := F.Links.new()
		a.check("restore refusal "+field,true,probe.prepare(c.actors.definitions,f._ticket) and not probe.restore(bad) and held==live.capture())
	a.check("war-only peace",true,transition("peace",WEST,EAST,"native").changed and not live.inspect(EAST,WEST).enemy)
	a.check("compatibility cleanup",true,transition("rival").changed and transition("declare").changed and transition("peace",WEST,EAST,"dfu").changed and not live.inspect(WEST,EAST).enemy and not live.inspect(EAST,WEST).enemy and live.inspect(WEST,FAR).enemy)
	a.check("DFU peace without independent rivalry",true,transition("rival").changed and transition("declare").changed and transition("end_rivalry",WEST,EAST,"expiry").changed and transition("peace",WEST,EAST,"dfu").changed and not live.inspect(EAST,WEST).enemy)
	a.check("direction and counts",true,live.inspect(A,B).enemy and not live.inspect(B,A).enemy and f.common(scope,A,C).enemies==1 and f.common(scope,A,C).allies==0)
	var speaker: Dictionary = test.query("identity",B)
	var guild: Dictionary = test.query("identity",WEST)
	a.check("unrelated greeting",8,Reception.category(f,speaker,guild))
	a.check("full reciprocal",true,transition("ally",WEST,B).ok and not transition("ally",EAST,B).ok and not live.inspect(EAST,B).ally and not transition("rival",WEST,B).ok)
	a.check("new live ally greeting",2,Reception.category(f,speaker,guild))
	a.check("expired greeting",true,transition("end_alliance",WEST,B,"expiry").changed and Reception.category(f,speaker,guild)==8 and transition("ally",WEST,B).changed)
	a.check("no political standing",true,before==f._values)
	t = Time.get_ticks_usec()
	for i in 50:
		transition("end_alliance",WEST,B,"expiry")
		transition("ally",WEST,B)
	profile.links_100_us = Time.get_ticks_usec()-t
	f.relationship_changed.disconnect(observe)
	var read: Dictionary = live.inspect(A,B)
	read.slots.enemies.clear()
	a.check("detached slots",true,live.inspect(A,B).enemy)
	a.check("ordered odd negative slots",[[B,-1],[B,1],[A,1],[A,-1],[A,1],[C,-3]],F.Routes.legacy_writes(live,C,-3))
	test.write(B,98)
	var first := deliver(C,10)
	a.check("per-write cap",true,first.ok and first.results[B].new==95)
	test.write(B,98)
	for name in ["sum","reversed"]:
		test.write(A,0)
		test.events.clear()
		var sum := deliver(C,10,name)
		a.check("combined "+name,true,sum.ok and sum.results[B].actual==0 and sum.results[A].actual==-5 and test.events==[[A,-5,-5]])
	a.check("distinct floor",-2,deliver(C,3,"distinct").results[A].actual)
	a.check("finite cycle",true,deliver(C,3,"cycle").results[A].actual==2)
	var stable: int = f.revision
	a.check("overflow, absent policy, set",true,not deliver(C,9223372036854775807,"overflow").ok and not deliver(A,1,"missing").ok and not f.change(c.provider,routed(C,1).merged({"mode":"set"},true)).ok and f.revision==stable)
	var knight := F.Routes.legacy_writes(live,D+"368",6)
	var brother := F.Routes.legacy_writes(live,D+"807",6)
	a.check("knight full then generic order",true,knight.has([D+"368",6]) and knight.has([D+"844",6]) and knight.has([D+"846",6]))
	a.check("Brotherhood stop",true,brother.has([D+"108",3]) and brother.has([D+"807",6]))
	if not a.result().ok: return
	_measure(a,profile)
	a.check("no draws",streams,c.randomness.snapshot())

func _tiny(a,owner) -> void:
	var adapter = owner.Inputs
	var resources := {adapter.DOMAIN+":packs/lantern.pack":{"records":{}}}
	var records: Dictionary = resources.values()[0].records
	var rows: Array = owner.additions()
	setup(rows)
	for entry in rows.slice(0,3):
		records[entry.id] = {"value":entry.value,"winner":{},"fields":{}}
	var typed: Dictionary = records.fixed.value
	for policy in [{"legacy":1},{"capacity":-1},{"policies":{"test":[route(["alias"],1)]}},
			{"policies":{"test":[route([],1,0)]}},{"policies":{"test":[route([],1,1,"ceil")]}}]:
		a.check("invalid route "+str(policy),true,F.Routes.validate(policy)!="")
	var bad: Dictionary = typed.duplicate(true)
	bad.data.enemies = [null]
	a.check("null is not a hole",true,adapter.new().validate_record("fixed",bad)!="")
	var ref: Dictionary = adapter.ref("packs/lantern.pack","fixed")
	typed.data.enemies[1] = ref
	var graph: Dictionary = adapter.graph(resources)
	a.check("reject self",false,owner.Catalog.new().build(adapter.catalog(resources),graph,{}).is_empty())
	typed.data.enemies = [adapter.ref("packs/lantern.pack","neighbor")]
	typed.politics_v1.legacy = false
	a.check("native conflict",false,owner.Catalog.new().build(adapter.catalog(resources),graph,{}).is_empty())
	typed.politics_v1.legacy = true
	typed.data.allies = [{},adapter.ref("packs/lantern.pack","neighbor")]
	var catalog: RefCounted = owner.Catalog.new()
	a.check("reversed legacy order",[],catalog.build(adapter.catalog(resources),graph,{}))
	var candidate := F.Links.new()
	candidate.rules = catalog.politics
	candidate.graph = catalog.politics.graph
	var values := {A:0,B:98,C:0}
	a.check("loss then gain reverses cap",98,F.Routes.plan(candidate,values,C,10,"dfu").results[B].new)
	typed.mappings = ["faction:844"]
	typed.data.metadata.ggroup = 9
	a.check("reject generic recursion",false,owner.Catalog.new().build(adapter.catalog(resources),graph,{}).is_empty())
	typed.data.parent = ref
	a.check("reject ancestry cycle",false,adapter.graph(resources).ok)
	var borders := F.Links.Borders.new()
	a.check("reverse duplicate border",true,borders.build({"pairs":[[A,B],[B,A]]})!="")

func _measure(a,profile: Dictionary) -> void:
	test.write(A,0)
	test.write(B,0)
	test.events.clear()
	var seen := []
	var watch := func(change):
		seen.append([change.target,f.standing(scope,A).value,f.standing(scope,B).value,f.change(c.provider,test.request(B,1)).ok])
	f.changed.connect(watch)
	var clerk: Dictionary = test.query("affiliation",{"mode":"exact","id":A})
	var other: Dictionary = test.query("affiliation",{"mode":"exact","id":WEST})
	var untouched: int = Reception.resolve(f,scope,other).standing
	a.check("speaker before",0,Reception.resolve(f,scope,clerk).standing)
	var pending := routed(A,4)
	var t := Time.get_ticks_usec()
	var original: Dictionary = f.change(c.provider,pending)
	profile.first_us = Time.get_ticks_usec()-t
	f.changed.disconnect(watch)
	# B is a root (+4) and an enemy (-2).
	profile.writes = F.Routes.legacy_writes(f._links,A,4).size()
	profile.notifications = test.events.size()
	profile.edges = profile.writes # Two slots, one ascent and all descendant links.
	profile.pending = f._pending.size()
	a.check("atomic notifications",true,seen.size()==original.results.size() and seen.all(func(r):return r[1]==4 and r[2]==2 and not r[3]))
	a.check("scoped greeting standing",[4,untouched],[Reception.resolve(f,scope,clerk).standing,Reception.resolve(f,scope,other).standing])
	var assigned := original.duplicate(true)
	original.results[B].new = 123
	var stale := routed(A,4)
	a.check("authored expiry",true,transition("end_rivalry",A,B,"authored_expiry").changed and not f.change(c.provider,stale).ok)
	a.check("new graph changes recipient",4,deliver(A,4).results[B].actual)
	a.check("old outcome frozen",true,f.change(c.provider,pending)==assigned and not f.change(c.provider,pending.merged({"amount":1},true)).ok and f.standing(scope,B).value==6)
	t = Time.get_ticks_usec()
	var released: bool = f.acknowledge(c.provider,scope,pending.sequence)
	profile.release_us = Time.get_ticks_usec()-t
	a.check("released",true,released and f._pending.is_empty() and not f.change(c.provider,pending).ok)
	var memory: Dictionary = c.conversation.memory
	var retained := memory.duplicate(true)
	for i in 32: memory[str(i)] = {"refusal":{"target":A if i%2 else WEST}}
	test.events.clear()
	t = Time.get_ticks_usec()
	for i in 100: deliver(A,2 if i%2 else -2)
	profile.repeat_100_us = Time.get_ticks_usec()-t
	profile.memory_rows_per_batch = memory.size()
	profile.repeat_notifications = test.events.size()
	a.check("one scoped refusal pass per batch",true,not memory["1"].has("refusal") and memory["0"].has("refusal") and f._pending.is_empty())
	memory.clear()
	memory.merge(retained)
	test.events.clear()

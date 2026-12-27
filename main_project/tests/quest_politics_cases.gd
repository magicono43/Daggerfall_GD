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

func merchandise(h, course) -> void:
	var core: RefCounted = h.core
	var live: RefCounted = core.placed_people.live
	var suppliers: Array = live.rows.values().filter(func(row):return row.faction in [65,480] and row.provider)
	h.check("magic supplier",true,not suppliers.is_empty())
	if not h.result().ok: return
	var supplier: Dictionary = suppliers[0]
	var reached := false
	for offset in [Vector3(1.6,0.91,0),Vector3(0,0.91,1.6),Vector3(0,0.91,-1.6),Vector3(-1.6,0.91,0)]:
		if await h._approach(false,supplier.point+offset) and (await course._aim(h,supplier)).get("actor")==supplier.actor:
			reached = true
			break
	h.check("reachable supplier",true,reached)
	if not h.result().ok: return
	var scope: String = core.gates.session
	var m: RefCounted = core.factions.membership
	var full := []
	var commerce := preload("res://scripts/econ/merchant.gd")
	var stock := preload("res://scripts/item/merchant_stock.gd")
	h.check("quality ten partitions",7,stock.guild_count(10))
	var purchased := []
	for rank in [6,3,4,5]:
		if rank==3:
			if not course._advance(h,13*3600000,"reopen"): return
			await h.frames(5)
		if rank!=6: m._commit(m.qualify(scope,course.MAGES),rank,"promoted" if rank>=4 else "demoted")
		var q: Dictionary = m.qualify(scope,course.MAGES)
		h.check("independent enchant threshold "+str(rank),rank>=5,m.benefits.inspect(q,"guild-802").kind=="authorized")
		h.check("entry distinct from services "+str(rank),rank>=6,m.benefits.hall(scope,live.rule,"entry"))
		if not await course.open_menu(h,"menu","",supplier.key): return
		await course.use._press(h,KEY_B)
		await h.frames(5)
		var trade: RefCounted = core.world.trade
		var view: RefCounted = h.shell.inventory_view
		h.observations["supplier-"+str(rank)] = [core.placed_people.guild.stage,h.shell.windows.top(),core.items.stock.pending.keys()]
		h.check("guild merchandise "+str(rank),true,trade.active() and view.trading)
		if not h.result().ok: return
		var rows: Array = trade.list_items(true)
		var count := int(live.rule.quality)/2+2
		h.check("identified enchantments "+str(rank),count-int(rank==5),rows.filter(func(r):return r.state.enchanted and r.state.knowledge.identity).size())
		h.check("spellbook "+str(rank),int(rank!=5),rows.filter(func(r):return r.kind=="spellbook").size())
		var traps := rows.filter(func(r):return r.kind=="soul-container")
		h.check("souls "+str(rank),0 if rank==3 else (count-(purchased.size()-2) if rank==5 else count),traps.size())
		h.check("soul-only partition "+str(rank),true,traps==rows.filter(func(r):return commerce.visible_at_guild(r,{"kind":"authorized","id":"souls"})))
		h.check("empty trap value",true,traps.all(func(r):return not r.state.provenance["stock-soul"].is_empty() or r.value==5000))
		if not h.result().ok: return
		if rank==3: full = rows
		if rank==4: h.check("shared day",true,full==rows.filter(func(r):return r.kind!="soul-container"))
		var result: Dictionary = view.activate(view._capture(traps[0] if rank==4 else rows[0],view.context),1)
		h.check("guild checked selection",true,result.ok and trade.revalidate(trade.selection()))
		var offered: Dictionary = trade.review()
		h.check("guild price "+str(rank),true,offered.get("quote",{}).has("price"))
		if not h.result().ok: return
		trade.reply(offered.token,false)
		if h.rendered: await h.capture(h.host,"guild-"+str(rank))
		if rank==4:
			var a: RefCounted = core.items
			# Controlled opening funds for expensive guild goods. No purchase
			# or depletion bypasses the merchant owner.
			var req := {"session":scope,"context":view.context.context,"action":"tender","request":"guild-fixture"}
			var paper: Dictionary = a.capacity.policy("merchant-letter","letter")
			var auth: Dictionary = a.context(core.provider,req).value
			var letter: Dictionary = a.money._instrument_record(req.merged({"profile":"merchant-letter","quantity":1,"face":2000000}),auth,paper,"letter").record
			letter.id = {"category":"item","number":"pending-0"}
			letter.custody.container = view.context.inventory
			if not a._begin(req): return
			var fund: Dictionary = a._end(a.collections._commit(core.provider,req,{a._id_key(letter.id):letter},["item"],"tender"))
			h.check("controlled opening credit",true,fund.ok)
			if not h.result().ok: return
			trade.clear()
			purchased = [rows.filter(func(r):return r.kind=="spellbook")[0],rows.filter(func(r):return r.state.enchanted)[0]]
			for filled in [false,true]:
				var matches := traps.filter(func(r):return (r.state.provenance["stock-soul"]!="")==filled)
				if not matches.is_empty(): purchased.append(matches[0])
			h.observations.guild_goods = purchased.map(func(r):return [r.profile,r.value,r.state.provenance.get("stock-soul")])
			for item in purchased: h.check("selected guild "+item.profile,true,trade.select(view._capture(item,view.context),1).ok)
			var quote: Dictionary = trade.review()
			var completed: Dictionary = trade.reply(quote.token,true) if quote.ok else quote
			h.observations.guild_payment = [quote.kind,completed.kind,quote.get("quote",{}).get("terms",{})]
			h.check("actual guild trade",true,completed.ok and purchased.size()==4 and trade.selection().is_empty())
			if not h.result().ok: return
			for item in purchased:
				var acquired: Dictionary = a.inspect(scope,item.id).record
				h.check("durable guild contents "+item.profile,true,acquired.custody.container==view.context.inventory and acquired.value==item.value and acquired.state.provenance.get("contained-soul")==item.state.provenance.get("stock-soul") and not trade.list_items(true).any(func(r):return r.id==item.id))
		if rank==5:
			m._commit(m.qualify(scope,course.MAGES),2,"demoted")
			h.check("rank lost",false,trade.revalidate(trade.selection()))
		if view.active(): await course.use._press(h,KEY_ESCAPE)
		else: await h.frames(4)
		h.check("visit released",true,not core.placed_people.guild.opened() and not trade.active())
		if not h.result().ok: return
	h.expected.merchandise = load("res://tests/merchant_cases.gd").new().snapshot(h)
	h.expected.exchange = preload("res://tests/trade_cases.gd").current(h)
	await h._save("occupied")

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

const Update = F.Politics.Update
const Clock = F.Clock
const Timers = preload("res://tests/quest_time_cases.gd")
const TIE := 12617337600000
const Market = preload("res://tests/controlled_regional_market.gd")
const R = F.Politics.Regions
const REGION := "packs/classic#region-17"
const OTHER := "packs/classic#region-18"

func regional_vectors(a, info: Dictionary) -> void:
	var rules: Dictionary = f.politics.rules.regional
	var row: Dictionary = rules.areas[REGION]
	a.check("regional joins",true,rules.ids.size()==44 and rules.excluded.size()==18 and row.province==WEST and row.temple==D+"36" and row.coven==D+"423" and rules.areas[OTHER].temple==D+"84" and rules.areas["packs/classic#region-23"].province==FAR)
	a.check("absent not invalid",true,f.regional(scope,"").kind=="unassigned" and f.regional(scope,"packs/classic#region-15").kind=="unassigned" and f.regional(scope,"missing").kind=="invalid" and not f.regional("stale",REGION).ok)
	var first: Dictionary = f.regional(scope,REGION).market
	a.check("real economy initial draws",true,first.ready and first.kind=="published" and rules.ids.all(func(id):return f.politics.market.values[id] in range(750,1251)) and c.randomness.snapshot().sources.economy.logical_count==rules.ids.size())
	var now := Time.get_ticks_usec()
	for i in 1000: f.regional(scope,REGION)
	info.read_1000_us = Time.get_ticks_usec()-now
	var source := Fixed.new([])
	var graph: RefCounted = f._links.stage()
	graph.rules = graph.rules.duplicate(true)
	var spec: Dictionary = graph.rules.simulation.regional
	spec.ids = [REGION,OTHER]
	var batch := Update.new(graph,source,{})
	batch.power = f.politics.power.duplicate()
	batch.rulers = f.politics.rulers
	batch.instant = f.politics.diplomacy
	for area in spec.ids:
		var config: Dictionary = spec.areas[area].rules
		for kind in R.Policy.KINDS:
			if area==OTHER: config[kind].enabled = false
			elif kind in ["plague","famine"]: config[kind].merge({"start":100,"guard":false,"recovery":100},true)
			else: config[kind].chance = 100
	var stages := {}
	var draws := []
	var roles: Dictionary = rules.roles
	for i in 4:
		if i==2:
			for kind in ["crime","persecution","burnings"]: spec.areas[REGION].rules[kind].chance = 0
		var update := R.new()
		batch.events.clear()
		var n: int = [5,3,5,3][i]
		source.values.resize(n)
		source.values.fill(99)
		update.settle(batch,stages,{})
		stages = update.state
		draws.append(source.bounds.size())
		var current: Dictionary = stages.get(REGION,{})
		var phase: String = ["beginning","ongoing","ending","inactive"][i]
		a.check("both long phases "+phase,true,current.get("plague",{}).get("phase","inactive")==phase and current.get("famine",{}).get("phase","inactive")==phase and not stages.has(OTHER))
		a.check("exact subject and clearing "+phase,true,current.get("persecution",{}).get("subject","")==(D+"36" if i<2 else "") and current.has("crime")==(i<2) and current.has("burnings")==(i<2))
		a.check("phase costs "+phase,[[78,23,14],[75,21,12],[73,20,11],[73,20,11]][i],[batch.power[WEST],batch.power[row.temple],batch.power[row.coven]])
		a.check("eligible public changes "+phase,[5,0,3,2][i],c.conversation.press.prepare(batch.events,graph.rules.simulation).size())
		batch.instant += 38*Clock.DAY
	a.check("draws including guarantees",true,draws==[5,8,13,16] and batch.valid and source.values.is_empty())
	a.check("two separate guild bonuses",[62,47],[batch.power[roles.thieves],batch.power[roles.brotherhood]])
	for k in ["high","low","war","famine"]:
		for n in [2,3,4]:
			var update := R.new()
			update.batch = batch
			update.counts[k] = n
			batch.power[roles.merchant] = 40
			update.feedback(roles,rules.feedback)
			a.check(k+" "+str(n),40+(0 if n==2 else rules.feedback[k]),batch.power[roles.merchant])
	var cap := R.new()
	cap.batch = batch
	cap.counts.merge({"high":3,"low":3},true)
	batch.power[roles.merchant] = 100
	cap.feedback(roles,rules.feedback)
	a.check("cap before low",[-1,99],[cap.effects[roles.merchant],batch.power[roles.merchant]])
	var bands := []
	for v in [499,500,2000,2001]: bands.append(F.Politics.Exchange.band(v))
	a.check("exclusive bands",["low","normal","normal","high"],bands)
	# Feed the same market into two and then three distinct, otherwise neutral areas.
	var far_region := "packs/classic#region-23"
	spec.ids.append(far_region)
	for area in spec.ids:
		for rule in spec.areas[area].rules.values(): rule.enabled = false
	var yesterday := {REGION:"high",OTHER:"high",far_region:"normal"}
	for third in ["normal","high"]:
		yesterday[far_region] = third
		batch.power[roles.merchant] = 40
		var counted := R.new()
		counted.settle(batch,{},yesterday)
		a.check("distinct High regions "+third,[2,40] if third=="normal" else [3,41],[counted.counts.high,batch.power[roles.merchant]])

class LostPolitical:
	extends "res://scripts/magic/timed_calendar.gd"
	var lost := false
	var released := false
	var blocked := false
	func apply_due(p: Dictionary) -> Dictionary:
		var outcome := super.apply_due(p)
		if p.occurrence.begins_with("fact-diplomacy-") and not lost:
			lost = true
			var core: RefCounted = _owner.get_ref()._core.get_ref()
			blocked = not core.gates.gameplay_input() and core.calendar.pending() and not capture_ready()
			return {}
		return outcome
	func release_due(p: Dictionary) -> Dictionary:
		var result := super.release_due(p)
		if lost and not released:
			released = true
			return {}
		return result

class Fixed:
	extends "res://scripts/rule/random_source.gd"
	var values: Array
	var bounds := []
	func _init(input: Array) -> void: values = input
	func bounded(limit: Variant) -> Dictionary:
		bounds.append(limit)
		if values.is_empty(): return {"ok":false}
		var value: int = values.pop_front()
		return {"ok":value>=0 and value<limit,"value":value}

func vectors(a) -> void:
	var odds := Update.chance(80,39,25,41,10)
	var rng := Fixed.new([49,50,16,17,0,99])
	var outcomes := []
	for chance in [odds,odds,30-41/3,30-41/3,0,100]: outcomes.append(Update.Map.percentile(chance,rng).success)
	a.check("inclusive threshold, both extremes",true,odds==50 and outcomes==[true,false,true,false,false,true] and rng.bounds.size()==6)
	a.check("caps and equality",[0,100,0,0],[Update.chance(0,0,500,20,10),Update.chance(100,400,0,70,10),Update.winner(0,0,2),Update.winner(2,2,2)])
	a.check("last legal interval",Clock.MAX,F.Politics.next(Clock.MAX/(7*Clock.DAY),7*Clock.DAY))
	var policy = preload("res://scripts/fact/political_policy.gd")
	for bad in [{"week":0},{"after":["standing","power"]},{"after":["power","diplomacy","power"]},{"battle":101},{"minutes":-1},{"margin":0}]:
		a.check("reject unsafe "+str(bad),true,policy.check(bad)!="")
	for input in [[95],[94,1,0],[0,1,1],[0,0,0]]:
		var copy: RefCounted = f._links.stage()
		copy.rows = {WEST:{"allies":[[A,1],[A,1],[]],"enemies":[[EAST,6],[],[]]},EAST:{"allies":[[B,1],[],[]],"enemies":[[WEST,6],[],[]]}}
		var war := {"id":1,"first":WEST,"second":EAST,"phase":"ongoing"}
		copy.wars = {F.Links.pair(WEST,EAST):war}
		copy.serial = 1
		var source := Fixed.new(input.duplicate())
		var batch := Update.new(copy,source,{})
		batch.power = {WEST:60,EAST:32,A:50,B:15}
		if input==[0,0,0]:
			batch.power = {WEST:1,EAST:1,A:0,B:0}
		batch.advance_war(war)
		var actual := [batch.power[WEST],batch.power[EAST],copy.wars.size(),source.bounds]
		match input.size():
			1: a.check("opportunity miss",[60,32,1,[100]],actual)
			_:
				if input[0]==94: a.check("strictly greater, duplicate ally",[58,31,1,[100,3,7]],actual)
				elif input[1]==0: a.check("minimum stored power and loss",[1,1,1,[100,1,1]],actual)
				else:
					a.check("both losses then native peace",[58,30,0,[100,3,7]],actual)
					a.check("outcome leaves rivalry",true,copy.inspect(WEST,EAST).enemy and batch.events[0].first==WEST and Update.winner(33,68,2)==2)
		a.check("check once",true,batch.valid and source.values.is_empty())

func calendar(a,owner,timer) -> void:
	bind(owner)
	vectors(a)
	var s: RefCounted = f.politics
	var opening: Dictionary = f.political(scope,WEST)
	var east: Dictionary = f.political(scope,EAST)
	a.observations.updates = {"west":opening,"east":east,"size":s.rulers.size(),"week":s.drift,"period":s.diplomacy}
	a.check("stock clock zero",true,s.diplomacy==145806*Clock.DAY and s.drift==145810*Clock.DAY)
	a.check("stock fixed and generated",true,opening.power==80 and opening.immune and opening.ruler.individual==D+"364" and opening.ruler.name=="King Gothryd" and east.power==50 and not east.immune)
	if not a.result().ok: return
	var info: Dictionary = a.observations.updates
	regional_vectors(a,info)
	if not a.result().ok: return
	var start: int = c.calendar.query().timestamp
	var detached: Dictionary = f.political(scope,WEST)
	detached.ruler.name = "wrong"
	a.check("inspection is detached",opening,f.political(scope,WEST))
	var stale: Dictionary = f.plan(f.next_ms).merged({"session":scope})
	var early := count_draws()
	a.check("no dispatch by simulation clients",false,f.apply_due(stale))
	for bad_ms in [0,-1]:
		timer.ticket = {"session":scope,"owner":"controlled-jail","operation":"invalid","duration_ms":bad_ms,"reason":"jail"}
		a.check("no zero or reversed update "+str(bad_ms),false,c.calendar.activity(timer,timer.ticket).ok)
	a.check("no time, no check",true,c.calendar.query().timestamp==start and count_draws()==early)
	var original: RefCounted = c.timed_effects.calendar_facade
	var lost := LostPolitical.new(c.timed_effects)
	var qid: int = timer._start(a,"observer")
	var additional := []
	if f._values.size()>400:
		for i in 8: additional.append(timer._start(a,"observer"))
	a.observations.updates.listeners = additional.size()+1
	if not a.result().ok: return
	a.check("politics cannot draw on inspection",false,c.randomness.source(scope,f,"fact-politics").ok)
	a.check("independent rivalry",true,transition("rival").changed)
	var seen := []
	var observe := func(row): seen.append(row)
	f.political_changed.connect(observe)
	var end: int = s.diplomacy
	var before: int = c.randomness.snapshot().sources["fact-politics"].logical_count
	if not timer._jump(a,end-start-1): return
	a.check("one ms early",true,seen.is_empty() and c.randomness.snapshot().sources["fact-politics"].logical_count==before)
	c.timed_effects.calendar_facade = lost
	c.calendar.scheduler.budget = 1
	var began := Time.get_ticks_usec()
	var ok: bool = timer._jump(a,1,true)
	info.diplomacy_us = Time.get_ticks_usec()-began
	c.calendar.scheduler.budget = 64
	c.timed_effects.calendar_facade = original
	if not ok: return
	info.draws = c.randomness.snapshot().sources["fact-politics"].logical_count-before
	info.events = seen[0].events.size()
	info.changes = seen[0].changes.size()
	var war: Dictionary = f.relationship(scope,WEST,EAST).war
	var press: RefCounted = c.conversation.press
	info.news = press.entries.size()
	info.bytes = JSON.stringify(press.entries).to_utf8_buffer().size()
	a.check("lost application and successful release replies",true,lost.blocked and lost.released and lost._route.is_empty() and seen.size()==1 and war.get("phase")=="beginning" and c.gates.gameplay_input())
	a.check("stale occurrence retired",false,f.matches(stale))
	var influence := false
	for result in seen[0].changes:
		if result.action not in ["ally","rival"]: continue
		var first: String = result.first
		var second: String = result.second
		if f._links.graph[first].knight: continue
		var amount := 2 if result.action=="ally" else -2
		var prior_value: int = f.standing(scope,second).value
		var change := deliver(first,4)
		if change.ok and change.results.get(second,{}).get("actual")==amount and f.standing(scope,second).value==prior_value+amount:
			influence = true
			break
	a.check("scheduled link changes the next real consequence",true,influence)
	a.check("only diplomacy",true,seen[0].deltas.is_empty() and s.power[WEST]==80 and s.rulers[WEST]==opening.ruler)
	a.check("one shared posting",true,press.spoken("packs/classic#region-17",end).has("politics/declaration-"+str(war.id)) and press.spoken("packs/classic#region-18",end).has("politics/declaration-"+str(war.id)) and not press.spoken("packs/classic#region-23",end).has("politics/declaration-"+str(war.id)))
	if not a.result().ok: return
	var bad_wars: Dictionary = f._links.wars.duplicate(true)
	bad_wars[F.Links.pair(WEST,EAST)].phase = "ongoing"
	a.check("reject premature ongoing",false,F.Politics.new().restore(s.capture(),s.rules,bad_wars,c.regional_market))
	var started := Time.get_ticks_usec()
	var standing := {"government":s.capture(),"politics":f._links.capture()}
	info.capture_us = Time.get_ticks_usec()-started
	info.live_bytes = JSON.stringify(standing).to_utf8_buffer().size()
	started = Time.get_ticks_usec()
	var hydrated := F.Politics.new()
	a.check("live political preflight",true,hydrated.restore(standing.government,s.rules,standing.politics.wars,c.regional_market))
	info.hydrate_us = Time.get_ticks_usec()-started
	var remote := {}
	for suffix in ["17","18","23"]:
		var area: String = "packs/classic#region-"+suffix
		var read: Dictionary = c.actors.definitions.point_query("layout.inputs",{"op":"regional-banks","region":area})
		if not read.ok or read.records.is_empty():
			a.check("missing settlement in "+area,true,false)
			return
		var notice: Dictionary = c.conversation.notice(scope,read.records.front().site)
		remote[suffix] = notice
		a.check("board eligibility "+area,true,notice.get("ok") and notice.region==area and (notice.id=="declaration-"+str(war.id))==(suffix!="23"))
	info.remote = remote
	var detached_pool: Dictionary = press.spoken("packs/classic#region-17",end)
	detached_pool.values().front().political.id = "wrong"
	a.check("detached news",true,press.entries.front().id!="wrong")
	var notices: Array = press.entries.duplicate(true)
	a.check("posted facts coherent",true,press.valid(notices,s.rules,standing,end))
	var detached_wars := standing.duplicate(true)
	detached_wars.politics.wars.erase(F.Links.pair(WEST,EAST))
	a.check("declaration can outlive manual peace",true,press.valid(notices,s.rules,detached_wars,end))
	detached_wars.politics.wars[F.Links.pair(WEST,FAR)] = war.merged({"second":FAR},true)
	a.check("reject reused live war identity",false,press.valid(notices,s.rules,detached_wars,end))
	for field in ["id","until","regions","second","variant"]:
		var invalid := notices.duplicate(true)
		invalid[0][field] = "wrong"
		a.check("reject altered news "+field,false,press.valid(invalid,s.rules,standing,end))
	var saved: Dictionary = s.capture()
	for field in ["serial","ruler","power","signature"]:
		var bad := saved.duplicate(true)
		match field:
			"serial": bad.serial = 0
			"ruler": bad.rulers[WEST].id = bad.rulers[EAST].id
			"power": bad.powers[WEST] = 0
			"signature": bad.signature = "wrong"
		a.check("reject "+field,false,F.Politics.new().restore(bad,s.rules,f._links.wars,c.regional_market))
	began = Time.get_ticks_usec()
	before = c.randomness.snapshot().sources["fact-politics"].logical_count
	if not timer._jump(a,s.drift-end): return
	info.power_us = Time.get_ticks_usec()-began
	info.edges = seen.back().edges
	info.power_draws = c.randomness.snapshot().sources["fact-politics"].logical_count-before
	a.check("weekly once per winner",true,info.power_draws==s.rulers.size() and seen.back().deltas.size()==info.power_draws and seen.back().events.is_empty())
	var expiry := end+43140*60000
	if not timer._jump(a,expiry-1-c.calendar.query().timestamp): return
	a.check("posted before expiry",info.news,press.entries.size())
	began = Time.get_ticks_usec()
	if not timer._jump(a,1): return
	info.expire_us = Time.get_ticks_usec()-began
	a.check("news expires but war and listener remain",true,press.entries.is_empty() and press.regional.is_empty() and f.relationship(scope,WEST,EAST).war==war and c.quests.view(qid).political.size()==1)
	started = Time.get_ticks_usec()
	c.quests._tick()
	info.listener_tick_us = Time.get_ticks_usec()-started
	a.check("explicit recorded response",true,c.quests.view(qid).locals.informed and c.quests._political.is_empty())
	for id in additional:
		a.check("shared occurrence "+str(id),true,c.quests.view(id).locals.informed and c.quests.view(id).political==c.quests.view(qid).political and c.quests.release(c.provider,scope,id))
	var shot: Dictionary = c.quests.snapshot()
	a.check("political controlled reconstruction",true,not shot.is_empty() and c.quests.restore(c.provider,scope,shot))
	if not a.result().ok: return
	a.check("release recorded consumer",true,c.quests.release(c.provider,scope,qid) and c.quests._political.is_empty())
	if not timer._jump(a,s.diplomacy-c.calendar.query().timestamp): return
	a.check("next pass only ongoing","ongoing",f.relationship(scope,WEST,EAST).war.get("phase"))
	seen.clear()
	c.calendar._timestamp = TIE-1
	f._schedule((TIE-1)/F.INTERVAL)
	s.market.publish((TIE-1)/Clock.DAY,s.market.values)
	s.schedule(TIE-1)
	align_wars(f)
	press.expire(TIE-1)
	began = Time.get_ticks_usec()
	if not timer._jump(a,1): return
	info.tie_us = Time.get_ticks_usec()-began
	a.check("power first at day 146034",true,seen.size()==2 and seen[0].occurrence.begins_with("fact-power-") and seen[1].occurrence.begins_with("fact-diplomacy-") and seen[1].deltas.is_empty())
	f.political_changed.disconnect(observe)
	_compare(a,timer,info)
	if not a.result().ok: return
	info.live = {}
	_compare(a,timer,info.live,true)
	if a.result().ok: _growth(a,info)


static func align_wars(owner) -> void:
	# Test-only rebase of an already settled fixture, keeping its phase.
	for war in owner._links.wars.values():
		if war.phase=="beginning": war.began = owner.politics.period

func _compare(a,timer,info: Dictionary, live := false) -> void:
	# Fork the exact pre-advance fixture. No live game operation resets RNG.
	var sim: RefCounted = f.politics
	var saved: Dictionary = sim.capture()
	var economy: RefCounted = c.randomness._active.sources.economy.branch()
	var start_draws: int = economy.logical_count
	var observed = preload("res://tests/observed_market.gd")
	var graph: RefCounted = f._links.stage()
	var stream: RefCounted = c.randomness._active.sources["fact-politics"].branch()
	var prior: Array = c.conversation.press.entries.duplicate(true)
	var start: int = c.calendar.query().timestamp
	var boundary: int = f.boundary
	var values: Dictionary = f._values.duplicate()
	var results := []
	for split in [false,true]:
		if split:
			c.calendar._timestamp = start
			f._schedule(boundary)
			f._values = values
			f._links = graph
			c.randomness._active.sources["fact-politics"] = stream
			c.conversation.press.entries.clear()
			c.conversation.press.regional.clear()
			c.conversation.press.next_ms = Clock.MAX
			c.conversation.press.publish(prior)
			sim.rulers.clear()
			c.randomness._active.sources.economy = economy.branch()
			a.check("controlled branch",true,sim.restore(saved,graph.rules.simulation,graph.wars,c.regional_market))
		var market := F.Politics.Exchange.new()
		sim.market = market
		var ids: Array = sim.rules.regional.ids
		a.check("ECON participant",true,market.bind(c.regional_market if live else Market,scope,start,ids,saved.market if live else {},live,c))
		if not a.result().ok: return
		if live:
			market.provider = observed.new()
			market.provider.configure(c,market,scope,market.parameters)
		var provider: RefCounted = market.provider
		if not live: provider.core = weakref(c)
		if not split: provider.failure = sim.diplomacy if live else start+38*Clock.DAY
		var seen := []
		var observe := func(row): seen.append(row)
		f.political_changed.connect(observe)
		timer.peak_us = 0
		timer.recovery_us = 0
		var t := Time.get_ticks_usec()
		for days in [7,7,7,7,7,3] if split else [38]:
			if not timer._jump(a,days*Clock.DAY,not split): return
		info["split_us" if split else "long_us"] = Time.get_ticks_usec()-t
		info["split_max_us" if split else "long_max_us"] = timer.peak_us
		if not split: info.market_retry_us = timer.recovery_us
		f.political_changed.disconnect(observe)
		if not split: info.faults = provider.checks
		if not split: a.check("lost market apply and release",true,provider.checks==[true,true] and provider.lost and provider.dropped)
		a.check("day-major settlement",true,provider.trace.size()==38*ids.size() and provider.held.is_empty() and market.pending.is_empty() and market.day==start/Clock.DAY+38)
		var ordered := true
		for index in provider.trace.size():
			var item: Array = provider.trace[index]
			if item[0]!=start+(1+index/ids.size())*Clock.DAY or item[2]!=ids[index%ids.size()]: ordered = false
		a.check("stable region order",true,ordered)
		var view: Dictionary = f.regional(scope,ids.front())
		var last: Array = provider.trace[-ids.size()]
		if live:
			var oracle: RefCounted = economy.branch()
			var previous: Dictionary = saved.market.values.duplicate()
			var valid := true
			var prior_counts := {}
			for event in seen:
				if event.occurrence.begins_with("fact-diplomacy-"): prior_counts[event.at] = event.counts
			for item in provider.trace:
				if item[1]==0 and prior_counts.has(item[0]):
					var counts: Dictionary = prior_counts[item[0]]
					var low := previous.values().filter(func(v):return v<500).size()
					var high := previous.values().filter(func(v):return v>2000).size()
					a.check("real previous bands",true,low==counts.low and high==counts.high)
					prior_counts.erase(item[0])
				var v: int = previous[item[2]]
				var chance: int = (int(item[4])-int(item[3]))/5+50-(v-1000)/25
				var rise: bool = oracle.bounded(100).value<clampi(chance,0,100)
				previous[item[2]] = clampi(v*(51 if rise else 49)/50,250,4000)
				valid = valid and item[6]==v and item[7]==previous[item[2]]
			a.check("daily political inputs",true,provider.powers_match and prior_counts.is_empty())
			info.draws = c.randomness.snapshot().sources.economy.logical_count-start_draws
			a.check("independent live daily decisions",true,valid and previous==market.values and info.draws==38*ids.size() and last[3]==view.power and last[4]==view.merchant_power and last[5]==view.revision and view.market.ready)
		else:
			a.check("yesterday high, today low",true,seen.back().counts.high==3 and seen.back().counts.low==0 and view.market.band=="low" and view.market.ready and last[6]==2001 and last[3]==view.power and last[4]==view.merchant_power and last[5]==view.revision)
		a.check("quiet days use settled inputs",true,provider.trace[0][5]==saved.revision and provider.trace[ids.size()][5]==saved.revision)
		results.append([seen.map(func(event): return [event.events,event.regional_deltas]),provider.trace])
		results.append([sim.capture(),f._links.capture(),c.conversation.press.entries.duplicate(true),c.randomness.snapshot().sources["fact-politics"]])
	a.check("same chronological outcomes including draws",true,results[0]==results[2] and results[1]==results[3])
	var settled: Dictionary = sim.capture()
	for field in ["day","policy","value","coverage"]:
		var altered := settled.duplicate(true)
		match field:
			"day": altered.market.day = -1
			"policy": altered.market.policy = "other"
			"value": altered.market.values[REGION] = 4001
			"coverage": altered.market.values.erase(REGION)
		a.check("invalid market "+field,false,F.Politics.new().restore(altered,sim.rules,f._links.wars,c.regional_market if live else Market))
	var quiet := Time.get_ticks_usec()
	if not timer._jump(a,Clock.DAY): return
	info.quiet_us = Time.get_ticks_usec()-quiet
	a.check("next quiet day",true,sim.revision==settled.revision and sim.market.day==settled.market.day+1)
	if not live:
		sim.market = F.Politics.Exchange.new()
		saved.market.day = c.calendar.query().timestamp/Clock.DAY
		a.check("resume live participant",true,sim.market.bind(c.regional_market,scope,c.calendar.query().timestamp,sim.rules.regional.ids,saved.market,true,c))

func _growth(a,info: Dictionary) -> void:
	var links: RefCounted = f._links.stage()
	links.graph = links.graph.duplicate()
	links.rules = links.rules.duplicate()
	links.rules.simulation = links.rules.simulation.duplicate(true)
	var rules: Dictionary = links.rules.simulation
	var rng: RefCounted = c.randomness._active.sources["fact-politics"].branch()
	var batch := Update.new(links,rng,f.politics.banks)
	batch.power = f.politics.power.duplicate()
	batch.rulers = f.politics.rulers.duplicate()
	batch.serial = f.politics.serial
	batch.instant = f.politics.diplomacy
	var start := Time.get_ticks_usec()
	for i in 128:
		var key := "packs/test#participant-"+str(i)
		links.graph[key] = links.graph[EAST].merged({"parent":"","province":"","capacity":3,"slots":{"allies":[[],[],[]],"enemies":[[],[],[]]}},true)
		rules.ids.append(key)
		rules.actors[key] = rules.actors[EAST].merged({"root":key,"region":""},true)
		batch.rulers[key] = batch.assign(key,true)
		batch.power[key] = 40
	info.add_us = Time.get_ticks_usec()-start
	# A separate branch with two wars sharing the same province.
	links.rows.clear()
	links.wars.clear()
	for target in [EAST,D+"203"]:
		batch.transition(WEST,target,"rival")
		batch.transition(WEST,target,"declare")
		batch.advance_war(links.wars[F.Links.pair(WEST,target)])
	batch.policy.battle = 100
	batch.changes.clear()
	var prior: int = rng.logical_count
	start = Time.get_ticks_usec()
	batch.weekly()
	info.growth_week_us = Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	batch.diplomacy()
	info.growth_period_us = Time.get_ticks_usec()-start
	info.growth_draws = rng.logical_count-prior
	info.growth_edges = batch.edges
	var region: Dictionary = rules.regional
	for i in 64:
		var actor := "packs/test#participant-"+str(i)
		var area := "packs/test#province-%02d"%i
		var config: Dictionary = region.areas[REGION].duplicate(true)
		config.province = actor
		config.rules.plague.merge({"start":100,"guard":false},true)
		config.rules.famine.merge({"start":100,"guard":false},true)
		region.ids.append(area)
		region.areas[area] = config
		region.geography[actor] = area
	var update := R.new()
	start = Time.get_ticks_usec()
	update.settle(batch,{}, {})
	info.growth_regions_us = Time.get_ticks_usec()-start
	info.growth_regions = region.ids.size()
	var press := preload("res://scripts/npc/regional_news.gd").new()
	start = Time.get_ticks_usec()
	press.publish(press.prepare(batch.events,rules))
	info.growth_publish_us = Time.get_ticks_usec()-start
	info.growth_news = press.entries.size()
	a.check("regional growth",true,update.state.size()>=64 and press.entries.size()>=128 and press.spoken("packs/test#province-02",batch.instant).size()>=2)
	start = Time.get_ticks_usec()
	press.expire(batch.instant+rules.policy.minutes*60000)
	info.growth_release_us = Time.get_ticks_usec()-start
	a.check("release all postings",true,press.entries.is_empty() and press.regional.is_empty())
	var battles := batch.changes.filter(func(change):return change.action=="battle")
	a.check("shared province in war ID order",true,batch.valid and battles.size()==2 and battles[0].war.id<battles[1].war.id and battles[1].first==WEST)


const Cases = preload("res://tests/quest_execution_cases.gd")
const Harbor = P+"harbor"
var modded := false
var target := EAST

func route_setup(h) -> String:
	var mode := FileAccess.get_file_as_string(h.sandbox.path_join("updates")).strip_edges()
	modded = mode.begins_with("mod")
	target = Harbor if modded else EAST
	var owner: RefCounted = load("res://tests/quest_fact_cases.gd").new()
	owner.prepare(h,0 if mode.ends_with("ongoing") else -1)
	bind(owner)
	return mode

func state(room) -> Dictionary:
	return {"war":f.relationship(scope,WEST,target).war,"ruler":f.political(scope,target).ruler,
		"power":f.political(scope,target).power,"period":f.politics.period,"news":c.conversation.press.entries.duplicate(true),
		"actor":c.placed_people.live.rows[room.CLERK].actor,"signs":c.world._state.location}

func projected() -> Dictionary:
	var view: Dictionary = c.world.regional(scope)
	view.erase("session")
	view.erase("ticket")
	view.erase("at")
	return view

func region_writer(h,room) -> void:
	if not h.result().ok: return
	for opponent in [EAST,D+"203"]:
		h.check("shared war "+opponent,true,transition("rival",WEST,opponent).ok and transition("declare",WEST,opponent).ok)
	if modded: h.check("Harbor war",true,transition("declare",Harbor,WEST).ok)
	var local := projected()
	var started := Time.get_ticks_usec()
	for i in 100: c.world.regional(scope)
	h.observations.local_100_us = Time.get_ticks_usec()-started
	var detached := projected()
	detached.wars.clear()
	detached.market.clear()
	h.check("detached local projection",local,projected())
	h.observations.mapping = local
	h.check("room assignment",true,local.get("region")==REGION and local.get("wars",{}).size()>=2 and local.market.ready)
	if not h.result().ok: return
	var due: int = f.politics.diplomacy
	if not room._advance(h,due-1-c.calendar.committed_ms(scope),"before-regional"): return
	var before := count_draws()
	for i in 120:
		await h.frames(1)
		if c.calendar.committed_ms(scope)>=due and not c.calendar.pending(): break
	var live := projected()
	h.observations.live = live
	var prices: Array = c.conversation.press.entries.filter(func(event):return event.kind=="price")
	h.check("only authored crossings",true,prices.size()==(2 if modded else 0) and (not modded or prices.back().detail=={"region":"packs/classic#region-00","from":"high","phase":"low"}))
	h.check("ordinary exact regional boundary",true,count_draws()>before and live.market.ready and live.conditions.get("plague",{}).get("phase")=="beginning" and live.wars.size()>=2)
	h.check("shared passive powers",true,live.conditions.get("persecution",{}).get("subject")==D+"36" and live.temple_power<=22+(0 if modded else 1) and live.coven==D+("428" if modded else "423"))
	if not h.result().ok or not room._advance(h,due+43200000-c.calendar.committed_ms(scope),"regional-noon"): return
	var notice := board(h,"posted")
	h.check("plague notice",true,notice.id==live.conditions.plague.id and notice.text==("The plague has reached Daggerfall." if modded else "Daggerfall is beset by the plague."))
	for site in ["packs/classic#place-04135","packs/classic#place-05478","packs/classic#place-07592"]:
		var remote: Dictionary = c.world.regional(scope,site)
		var posting: Dictionary = c.conversation.notice(scope,site)
		h.observations[site] = [remote,posting]
		h.check("site "+site,true,remote.ok and remote.region==posting.region and remote.province=={REGION:WEST,OTHER:EAST,"packs/classic#region-23":FAR}.get(remote.region))
		h.check("audience "+site,remote.region==REGION or modded and remote.region==OTHER,c.conversation.press.spoken(remote.region,due).has("politics/"+notice.id))
	var saved: Dictionary = f.politics.capture()
	for key in ["phase","subject","at","source","id","passive","market"]:
		var bad := saved.duplicate(true)
		match key:
			"passive": bad.powers.erase(D+"36")
			"market": bad.market.values[REGION] = 0
			_: bad.conditions[REGION].persecution[key] = "wrong"
		h.check("preflight rejects "+key,false,F.Politics.new().restore(bad,f.politics.rules,f._links.wars,Market))
	h.expected.live_region = projected()
	h.check("unchanged after preflight",true,f.politics.capture()==saved and h.expected.live_region==live)
	if not h.result().ok or not await h._save("occupied"): return
	if not room._advance(h,int(notice.until)-c.calendar.committed_ms(scope),"expired-region"): return
	h.check("expiry leaves current plague",true,board(h,"expired").id=="" and projected().conditions.plague.id==notice.id)
	h.expected.expired_region = projected()
	if not h.result().ok or not await h._save("ongoing"): return
	if not room._advance(h,f.politics.diplomacy-c.calendar.committed_ms(scope),"next-region"): return
	h.observations.uninterrupted = projected()
	h.check("uninterrupted ongoing","ongoing",projected().conditions.plague.phase)

func region_reader(h,room,expired: bool) -> void:
	var expected: Dictionary = h.expected.expired_region if expired else h.expected.live_region
	var live := projected()
	h.observations.hydrated = live
	var prices: Array = c.conversation.press.entries.filter(func(event):return event.kind=="price")
	# The opening rise expires before the fall. The next day's rise outlasts both.
	h.check("crossings restored once",true,prices.size()==((1 if expired else 2) if modded else 0) and (not modded or prices.back().detail.phase==("high" if expired else "low")))
	h.check("no replay or market work",true,F.N.equal_input(expected,live) and count_draws()==0 and f.politics.market.provider.trace.is_empty())
	if not h.result().ok: return
	var notice := board(h,"restored")
	h.check("retained expiry","" if expired else live.conditions.plague.id,notice.id)
	if not expired:
		h.check("favorable speaker",true,test.write(A,100).ok and test.write(B,100).ok)
		if not h.result().ok: return
		await load("res://tests/talk_cases.gd").new().politics(h,room,notice,modded)
		h.check("zero political draws",0,count_draws())
	if not h.result().ok: return
	var timer := Timers.new()
	timer._bind(c)
	var job := timer._start(h,"observer")
	h.check("no retroactive transition",true,c.quests.view(job).political.is_empty() and not c.quests.view(job).locals.informed)
	h.check("current obligations block native capture","quest_state",c.saves.capture(c.saves.save_request({})).get("blocker"))
	if not h.result().ok or not room._advance(h,f.politics.diplomacy-c.calendar.committed_ms(scope),"next-region"): return
	var next := projected()
	h.observations.following = next
	c.quests._tick()
	h.check("next committed publication and change",true,next.market.ready and next.conditions.plague.phase=="ongoing" and next.market.day==int(next.conditions.plague.at)/Clock.DAY)
	h.check("matching fact while phase private",true,c.quests.view(job).locals.informed and c.quests.view(job).political.size()==1 and c.quests._political.is_empty())
	h.check("listener released",true,c.quests.release(c.provider,scope,job) and c.quests._political.is_empty())
	var late := timer._start(h,"observer")
	c.quests._tick()
	h.check("no backfill from current state",true,not c.quests.view(late).locals.informed and c.quests.view(late).political.is_empty())
	h.check("release unmatched subscription",true,c.quests.release(c.provider,scope,late) and c.quests._political.is_empty())
	if modded and not expired and h.result().ok:
		# Both original wars reached ongoing. Closing just one must leave
		# the other visible without changing the press or rerolling.
		var remaining: Dictionary = f.relationship(scope,WEST,D+"203").war
		var news: int = c.conversation.press.revision
		var draws := count_draws()
		h.check("peace with one neighbor",true,not remaining.is_empty() and transition("peace",WEST,EAST,"native").get("changed",false))
		if not h.result().ok: return
		var after := projected()
		h.check("other war survives peace",true,after.wars.size()==next.wars.size()-1 and after.wars.get(str(remaining.id))==remaining and after.revision==next.revision+1)
		h.check("no duplicate war report",true,news==c.conversation.press.revision and draws==count_draws())

func count_draws() -> int:
	return c.randomness.snapshot().sources["fact-politics"].logical_count

func board(h,label: String) -> Dictionary:
	var place: String = c.world._state.location
	var now: int = c.calendar.committed_ms(scope)
	var prior := count_draws()
	var start := Time.get_ticks_usec()
	var notice: Dictionary = c.conversation.notice(scope,place)
	var first := Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	var repeat: Dictionary = c.conversation.notice(scope,place)
	h.observations[label] = [notice,first,Time.get_ticks_usec()-start]
	h.check("stable posting "+label,true,notice.get("ok") and notice==repeat and prior==count_draws() and c.calendar.committed_ms(scope)==now and not c.quests.capture_blocked())
	return notice

func writer(h,room) -> void:
	route_setup(h)
	if FileAccess.file_exists(h.sandbox.path_join("regional")):
		await region_writer(h,room)
		return
	if not h.result().ok: return
	var prior: Dictionary = state(room)
	if modded:
		h.check("explicit eligible ZIP ruler",true,not f.political(scope,target).immune and prior.ruler.name=="Ulric Ulricsen" and f.politics.rules.ids[0]==target)
	else:
		h.check("independent starting rivalry",true,transition("rival").changed)
	var due: int = f.politics.diplomacy
	if not room._advance(h,due-1-c.calendar.committed_ms(scope),"short-loiter"): return
	var before := count_draws()
	for i in 40:
		await h.frames(1)
		if c.calendar.committed_ms(scope)>=due and not c.calendar.pending(): break
	var settled: Dictionary = state(room)
	h.observations.settled = [prior,settled,count_draws()-before]
	h.check("ordinary wakes diplomacy alone",true,settled.period==prior.period+1 and settled.war.get("phase")=="beginning" and count_draws()>before and settled.actor==prior.actor)
	if modded: h.check("replacement despite original immune flag",true,settled.ruler.id!=prior.ruler.id and settled.ruler.name=="Ulric Ulricsen")
	if not room._advance(h,due+43200000-c.calendar.committed_ms(scope),"shop-noon"): return
	var notice := board(h,"posted")
	h.check("declaration notice",true,notice.get("id")=="declaration-"+str(settled.war.id) and notice.get("variant")==0 and int(notice.until)==due+(30000 if modded else 43140)*60000)
	if modded: h.check("changed phrase",true,notice.get("text","").contains("The fleets of North Harbor"))
	h.expected.live_politics = state(room)
	if not h.result().ok or not await h._save("occupied"): return
	if not room._advance(h,int(notice.until)-c.calendar.committed_ms(scope),"end-rumor"): return
	h.check("news removed before phase",true,board(h,"expired").get("id")=="" and state(room).war==settled.war)
	if not room._advance(h,f.politics.diplomacy+43200000-c.calendar.committed_ms(scope),"ongoing-noon"): return
	h.expected.next_politics = state(room)
	h.check("two views agree on ongoing",true,h.expected.next_politics.war.get("phase")=="ongoing" and f.relationship(scope,target,WEST).war==h.expected.next_politics.war)
	if h.result().ok: await h._save("ongoing")

func reader(h,room) -> void:
	var ongoing := route_setup(h).ends_with("ongoing")
	if FileAccess.file_exists(h.sandbox.path_join("regional")):
		await region_reader(h,room,ongoing)
		return
	var prior: Dictionary = h.expected.next_politics if ongoing else h.expected.live_politics
	var current := state(room)
	h.observations.reloaded = current
	h.check("exact hydration without simulation",true,F.N.equal_input(prior,current) and count_draws()==0 and not c.conversation.busy())
	if not h.result().ok: return
	if not ongoing:
		var notice := board(h,"restored")
		h.check("same live notice","declaration-"+str(int(prior.war.id)),notice.get("id"))
		h.check("favorable clerk setup",true,test.write(A,100).ok and test.write(B,100).ok)
		if not h.result().ok: return
		await load("res://tests/talk_cases.gd").new().politics(h,room,notice,modded)
		h.check("no political draw in Talk",0,count_draws())
		if not h.result().ok: return
		h.check("posting retained after conversation",notice,board(h,"retained"))
	var due: int = f.politics.diplomacy
	if not room._advance(h,due-3600000-c.calendar.committed_ms(scope),"before-next"): return
	var runtime: RefCounted = c.quests
	if modded:
		for key in ["control","observer"]:
			var seq: int = runtime._sequence+1
			var req := Cases.request(c,seq,P+key,current.actor if key=="control" else "",0)
			if key=="control": req.faction = A
			var result: Dictionary = runtime.start(c.provider,req)
			h.observations[key] = result
			h.check("start "+key,true,result.get("kind")=="committed" and runtime.acknowledge(c.provider,scope,seq))
			if not h.result().ok: return
		h.check("no native save with accepted work","quest_state",c.saves.capture(c.saves.save_request({})).get("blocker"))
	var control: Dictionary = runtime.view(h.observations.control.instance) if modded else {}
	var before := count_draws()
	if not room._advance(h,3600000,"one-hour"): return
	var after := state(room)
	h.observations.resolved = [after,count_draws()-before]
	h.check("exactly one subsequent update",true,after.period==current.period+1 and count_draws()>before and f.relationship(scope,target,WEST).war==after.war)
	if not ongoing: h.check("no premature battle","ongoing",after.war.get("phase"))
	if modded:
		if ongoing:
			h.check("terminal and independent rivalry",true,after.war.is_empty() and f.relationship(scope,target,WEST).enemy and after.news.any(func(row):return row.id=="victory-"+str(current.war.id) and row.first==WEST))
		runtime._tick()
		var next: Dictionary = runtime.view(h.observations.control.instance)
		h.check("control obligation unchanged",true,control.giver==current.actor and next.giver==control.giver and next.faction==control.faction and next.clocks==control.clocks and next.tasks==control.tasks)
		h.check("authored response only",true,runtime.view(h.observations.observer.instance).locals.informed and after.ruler.id!=current.ruler.id and after.actor==current.actor)

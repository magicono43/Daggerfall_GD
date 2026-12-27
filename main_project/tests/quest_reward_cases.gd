extends RefCounted
## Isolated installed programs, real runtime, FACT, ITEM and ECON. Only
## the remote issuer, initial membership and faults are controlled.
const Cases = preload("res://tests/quest_execution_cases.gd")
const FIGHTERS := "packs/dfu#faction-41"
const MAGES := "packs/dfu#faction-40"
const BEGIN := "QuestFormat: 1\nQuest: Contract\nStart: required deferred repeat\nQRC:\nMessage: 1004\nSettled.\n\nQBN:\nPerson host giver\n"
const END := "ending success 1004 settle\ntask $entry entry\noperation @quest:end@1\ntask settle closing\noperation @quest:reward@1 finish\n"
const PAY := "reward-v1 finish cost pay issuer 6 tender 1\nreward-v1 finish yes standing issuer 1 when=cost:paid\nreward-v1 finish no standing issuer -1 when=cost:refused\nreward-v1 finish broke standing issuer -2 when=cost:unpaid\n"
var c
var r
var port
var audit
var ended := []

class Simulated extends "res://scripts/quest/execution_ports.gd":
	var fail_at := ""
	var lost := ""
	var ack := ""
	var blocked := {}
	var writes := []
	var packets := []
	var reentry := false
	var lost_ack := ""
	var away := false
	func issuer(_giver: String) -> Dictionary:
		return {} if away else {"loaded":true,"affiliation":{"ok":true,"id":FIGHTERS}}
	func effect(op: Dictionary, check: bool) -> Dictionary:
		if op.command!="@quest:reward": return super.effect(op,check)
		var id: String = op.entry.id
		if not check:
			var r = core.get_ref().quests
			if not reentry:
				var wrong := op.duplicate(true)
				wrong.session = "stale"
				reentry = r.deliver(op,false).is_empty() and r.snapshot().is_empty() and super.effect(wrong,false).is_empty()
			if id==fail_at:
				fail_at = ""
				var rejection := {"session":op.session,"id":op.id,"kind":"rejected"}
				r.rewards.attest(op,rejection)
				return rejection
			if blocked.has(id):
				var wait := {"session":op.session,"id":op.id,"kind":"waiting","reason":"access"}
				r.rewards.attest(op,wait)
				return wait
		var result := super.effect(op,check)
		if not check and result.get("kind")=="committed":
			writes.append(op.id)
			packets.append(op.duplicate(true))
			if id==lost:
				lost = ""
				return {"kind":"committed","session":"wrong","id":"old"}
		return result
	func release_reward(op: Dictionary, receipt: Dictionary) -> bool:
		if ack==op.entry.id:
			ack = ""
			return false
		var ok := super.release_reward(op,receipt)
		if lost_ack==op.entry.id:
			lost_ack = ""
			return false
		return ok

static func install(author, path: String) -> void:
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var programs := {
		"order": "reward-v1 finish prize item player dfu-item-113 1 iron,steel\nreward-v1 finish rep standing person:host 1\nreward-v1 finish tip gold player ranged 2 4 after=prize\n",
		"fault": "reward-v1 finish wages gold player fixed 3\nreward-v1 finish rep standing issuer 2\nreward-v1 finish arrows item player dfu-item-131 2 -\n",
		"terms": "reward-v1 finish bonus gold player generated 100\nreward-v1 finish flat gold player fixed 100\nreward-v1 finish range gold player ranged 100 100\n",
		"scaled":"reward-v1 finish bonus gold player generated auto\n",
		"coins":PAY.replace("6 tender","6 coins"),"charge":PAY,"high":PAY.replace("6 tender","2147483646 coins"),
		"propagate":"reward-v1 finish target standing "+MAGES+" 4 dfu\n",
		"delayed":"reward-v1 finish keepsake item player dfu-item-113 1 steel post\n"}
	for level in [1,8,16]:
		for kind in ["flat","chain","claims"]:
			var text := ""
			for n in level:
				var action := "standing issuer 1" if kind!="claims" else "item player dfu-item-131 1 - post"
				text += "reward-v1 finish e%d %s%s\n"%[n,action," after=e"+str(n-1) if n and kind=="chain" else ""]
			programs[kind+str(level)] = text
	for key in programs:
		body.entries.append({"id":key,"value":author.Inputs.from_text("quest",BEGIN+programs[key]+END).value})
	for status in ["failure","abandoned"]:
		var close := END.replace("success",status).replace("@quest:end@1","@quest:fail@1" if status=="failure" else "@quest:journal@1 1004")
		var program := BEGIN+"reward-v1 finish penalty standing issuer -3\n"+close
		body.entries.append({"id":"end-"+status,"value":author.Inputs.from_text("quest",program).value})
	var late := BEGIN+"Clock due 00:01 activation\nreward-v1 work prize item player dfu-item-131 2 -\nreward-v1 penalty loss standing issuer -2\nending failure 1004 overdue\ntask $entry entry\noperation @quest:reward@1 work\ntask due deadline\noperation @quest:fail@1\ntask overdue closing\noperation @quest:reward@1 penalty\n"
	body.entries.append({"id":"late","value":author.Inputs.from_text("quest",late).value})
	var repeat := BEGIN+"variable ready\nvariable second\nreward-v1 work wages gold player fixed 1\ntask $entry entry\noperation @quest:set@1 ready\ntask reset rising\ncondition @quest:when@1 second\noperation @quest:set@1 ready\noperation @quest:clear@1 second\ntask again rising\ncondition @quest:when@1 not ready\noperation @quest:set@1 second\ntask pulse rising\ncondition @quest:when@1 ready\noperation @quest:reward@1 work\noperation @quest:clear@1 ready\n"
	body.entries.append({"id":"repeat","value":author.Inputs.from_text("quest",repeat).value})
	author.write(path,JSON.stringify(body))

func quest_started(_event: Dictionary) -> bool: return true
func quest_ended(event: Dictionary) -> bool:
	ended.append(event.instance)
	return false

func _start(name: String) -> int:
	var n: int = r._sequence+1
	var req := Cases.request(c,n,Cases.PACK+name)
	req.faction = FIGHTERS
	var response: Dictionary = r.start(c.provider,req)
	audit.check("real activation "+name,"committed",response.get("kind"))
	if not response.get("instance",0): return 0
	r.acknowledge(c.provider,r.scope,n)
	return response.instance

func _gold() -> int:
	var access: Dictionary = c.items.quest.inventory()
	if access.is_empty(): return -1
	return c.items.money.wallet(access.player,access.context,access.container.id).counts.get("gold",0)

func _answer(id: int, action: String) -> bool:
	var options := {}
	r.rewards.present(id,[],options)
	for choice in options.values():
		if choice.action!=action: continue
		var token: Dictionary = choice.token
		if r.rewards.submit(self,token,action) or not r.rewards.submit(c.provider,token,action) or r.rewards.submit(c.provider,token,action): return false
		r._tick()
		return true
	return false

func _standing() -> int: return c.factions.standing(r.scope,FIGHTERS).value

func _order() -> void:
	port.blocked.prize = true
	var gold := _gold()
	var standing := _standing()
	var id := _start("order")
	if not id: return
	port.away = true
	r._tick()
	audit.observations.ordered = [r.view(id),port.writes.duplicate()]
	audit.check("independent settled",true,_standing()==standing+1 and _gold()==gold and r.rewards.asleep(id))
	if not audit.result().ok: return
	var escrow = c.items.quest.rewards
	var unit: Dictionary = escrow.held.values()[0].record.duplicate(true)
	var random: Dictionary = c.randomness.snapshot()
	var snapshot: Dictionary = r.snapshot()
	audit.check("no text needed for active claim",true,not r.journal.keys("active").is_empty())
	audit.check("speaker gone capture",true,not snapshot.is_empty())
	audit.check("speaker gone restore",true,r.restore(c.provider,r.scope,snapshot))
	audit.check("still inaccessible",true,_answer(id,"claim") and escrow.held.values()[0].record==unit and c.randomness.snapshot()==random)
	port.blocked.clear()
	audit.check("dependent resumed",true,_answer(id,"claim") and _gold()>=gold+2 and _gold()<=gold+4 and _standing()==standing+1 and c.items.inspect(r.scope,unit.id).record.material==unit.material)
	port.away = false

func _late() -> void:
	var timer := preload("res://tests/quest_time_cases.gd").new()
	timer._bind(c)
	audit.observations.jumps = []
	c.calendar._activities["controlled-jail"] = weakref(timer)
	port.blocked.prize = true
	var before := _standing()
	var id := _start("late")
	if not id: return
	r._tick()
	var point: Dictionary = r.snapshot()
	audit.check("active milestone before expiry",true,r.rewards.asleep(id) and r.view(id).closing.is_empty() and r.restore(c.provider,r.scope,point))
	if not audit.result().ok or not timer._jump(audit,59999): return
	audit.check("one ms remaining",true,r._awake.is_empty() and _standing()==before and r.view(id).clocks.due.status=="running")
	if not timer._jump(audit,1): return
	c.calendar._activities.erase("controlled-jail")
	audit.check("deadline recorded behind claim",true,r._awake.is_empty() and r.view(id).clocks.due.status=="expired" and _standing()==before)
	port.blocked.clear()
	audit.check("earned milestone then late path",true,_answer(id,"claim") and _standing()==before-2 and r.outcome(id).get("status")=="failure" and r.rewards.public_lines[id].size()==2)

func _faults() -> void:
	var gold := _gold()
	var standing := _standing()
	port.fail_at = "wages"
	port.lost = "rep"
	port.ack = "arrows"
	port.lost_ack = "wages"
	var id := _start("fault")
	if not id: return
	var count: int = port.writes.size()
	r._tick()
	for step in ["retry","check","check"]:
		var token: Dictionary = r.episodes.control(id)
		audit.check("fault without penalty "+step,true,not token.is_empty() and r.outcome(id).is_empty() and r.snapshot().is_empty())
		if not audit.result().ok: return
		audit.check("single retry "+step,true,r.retry(c.provider,token,step) and not r.retry(c.provider,token,step))
		r._tick()
	audit.check("once despite lost replies",true,port.writes.size()==count+3 and _gold()==gold+3 and _standing()==standing+2 and ended.count(id)==1 and r.rewards.public_lines[id].size()==3)
	audit.check("released",true,c.factions._pending.is_empty() and c.items.quest.rewards.deliveries.is_empty() and r.episodes.control(id).is_empty())
	audit.check("reentry refused",true,port.reentry)
	audit.check("obsolete effect",{},port.effect(port.packets.back(),false))
	var post := _start("delayed")
	r._tick()
	port.lost = "keepsake"
	audit.check("terminal check",true,_answer(post,"claim") and r.episodes.actions(post)==["check"])
	if not audit.result().ok: return
	audit.check("terminal recovered",true,r.retry(c.provider,r.episodes.control(post),"check") and not r.rewards.post.has(post) and ended.count(post)==1)

func _prices() -> void:
	var m = c.factions.membership
	m._commit(m.qualify(r.scope,FIGHTERS),5,"joined")
	var gold := _gold()
	port.blocked.bonus = true
	var id := _start("terms")
	if not id: return
	r._instances[id].state.guild = {"guild":FIGHTERS}
	r._tick()
	audit.check("two unadjusted",gold+200,_gold())
	m._commit(m.qualify(r.scope,FIGHTERS),6,"promoted")
	port.blocked.clear()
	audit.check("earned at rank five",true,_answer(id,"claim") and _gold()==gold+350)
	var auto := _start("scaled")
	r._instances[auto].state.guild = {"guild":FIGHTERS}
	var region: Dictionary = c.world.regional(r.scope)
	audit.observations.generated_region = region
	if region.get("kind")=="unassigned": r._instances[auto].state.origin = {"region":"packs/classic#region-17"}
	r._tick()
	audit.check("real indexed market",true,_gold()>gold+350 and ended.has(auto))

func _payments() -> void:
	for action in ["refuse","pay","high"]:
		var gold := _gold()
		var standing := _standing()
		var id := _start("high" if action=="high" else "charge")
		if not id: return
		r._tick()
		if action!="high": audit.check("deliberate "+action,true,r.rewards.asleep(id) and _gold()==gold and _answer(id,action))
		audit.check("only selected path "+action,true,ended.has(id) and _gold()==gold-(7 if action=="pay" else 0) and _standing()==standing+{"pay":1,"high":-2,"refuse":-1}[action])
		if not audit.result().ok: return
	var id := _start("propagate")
	r._tick()
	audit.check("explicit graph",true,ended.has(id) and port.packets.back().packet.policy=="dfu" and port.packets.back().packet.target==MAGES)

# Controlled fixture funding, including a real partial letter and revision
# change between preview and confirmation. All costs use normal intake.
func _fund(coins: int, paper := false) -> bool:
	var a = c.items
	var access: Dictionary = a.quest.inventory()
	var plan := {}
	var categories := []
	var req: Dictionary = access.context.merged({"action":"tender","request":"reward-fixture"},true)
	var remaining := _gold()-coins
	if remaining<0: return false
	for unit in a.collections._records(access.container.id):
		if unit.profile!="gold" or remaining==0: continue
		var count := mini(unit.quantity,remaining)
		a.money._reduce(unit,count,plan)
		remaining -= count
	if paper:
		var auth: Dictionary = a.context(access.player,req).value
		var policy: Dictionary = a.capacity.policy("merchant-letter","letter")
		var record: Dictionary = a.money._instrument_record(req.merged({"profile":"merchant-letter","quantity":1,"face":200}),auth,policy,"letter").record
		record.id = {"category":"item","number":"pending-0"}
		record.custody.container = access.container.id
		plan[a._id_key(record.id)] = record
		categories.append("item")
	if remaining or not a._begin(req): return false
	return a._end(a.collections._commit(access.player,req,plan,categories,"tender")).ok

func _exact() -> void:
	var id := _start("coins")
	r._tick()
	audit.check("controlled exact purse",true,_fund(7,true) and _gold()==7)
	if not audit.result().ok: return
	audit.check("fresh confirmation after stack revision",true,_answer(id,"pay") and r.rewards.asleep(id) and _gold()==7)
	port.lost = "cost"
	audit.check("lost debit",true,_answer(id,"pay") and _gold()==0 and r.episodes.actions(id)==["check"])
	if not audit.result().ok: return
	audit.check("exact paid once",true,r.retry(c.provider,r.episodes.control(id),"check"))
	r._tick()
	audit.check("no second debit",true,ended.has(id) and _gold()==0)
	id = _start("coins")
	r._tick()
	audit.check("gold only excludes paper",true,ended.has(id) and r.rewards.public_lines[id][0].text.contains("cannot afford"))
	id = _start("charge")
	r._instances[id].state.origin = {"region":"packs/classic#region-17"}
	r._tick()
	var quote: Dictionary = r.rewards.active.get(id,{}).get("rows",{}).get("cost",{}).get("quote",{})
	audit.observations.paper = quote
	audit.check("partial letter",true,quote.has("debits") and quote.debits.size()==1 and quote.debits[0].local==7 and _answer(id,"pay"))
	if not audit.result().ok: return
	var debit: Dictionary = quote.debits[0]
	audit.check("exact face",true,ended.has(id) and c.items.inspect(r.scope,debit.id).record.money.remaining==200-debit.face and _gold()==0)

func _ends() -> void:
	for status in ["failure","abandoned"]:
		var before := _standing()
		var id := _start("end-"+status)
		r._tick()
		if status=="abandoned":
			audit.check("deliberate abandon",true,r.abandon(c.provider,r.scope,id,"withdraw"))
			r._tick()
		audit.check("authored "+status,true,r.outcome(id).get("status")==status and _standing()==before-3 and ended.count(id)==1)

# On-demand owner costs only. No generation, slot or independent read here.
func _projection(label: String) -> void:
	var hold: Dictionary = c.begin_save_capture(c.saves,r.scope)
	audit.check("owner hold "+label,true,hold.ok)
	if not hold.ok: return
	var identity := {"character":c.saves.current_character(),"slot":"1","generation":"1"}
	var baseline := OS.get_static_memory_usage()
	var began := Time.get_ticks_usec()
	var value: Dictionary = r.persistence.save_capture({"session":r.scope,"identity":identity})
	var elapsed := Time.get_ticks_usec()-began
	var delta := OS.get_static_memory_usage()-baseline
	c.end_save_capture(c.saves,hold.token)
	audit.check("owner projection "+label,true,value.ok)
	if not value.ok:
		audit.observations.projection_failure = value
		return
	var size := preload("res://scripts/save/generation_bundle.gd").json_bytes(value.payload).size()
	var tasks := 0
	for q in r._instances.values(): tasks += q.state.tasks.size()
	audit.observations.native_growth.append([label,tasks,r._outcomes.size(),c.items.quest.rewards.held.size(),elapsed,delta,size])

func _growth(tree: SceneTree) -> void:
	# Allow concurrent startup work to drain before measuring retained bytes.
	for i in 8: await tree.process_frame
	var samples := []
	var counts := []
	for kind in ["flat","chain","claims"]:
		for n in ([1,8,16,16] if kind=="claims" else [1,8,16]):
			var id := _start(kind+str(n))
			if not id: return
			var bytes := OS.get_static_memory_usage()
			var at := Time.get_ticks_usec()
			r._tick()
			var elapsed := Time.get_ticks_usec()-at
			var net := OS.get_static_memory_usage()-bytes
			at = Time.get_ticks_usec()
			var image: Dictionary = r.snapshot()
			var capture := Time.get_ticks_usec()-at
			var latency := []
			var reads := []
			var memory := []
			if kind=="claims":
				_projection("held"+str(n))
				for i in 2:
					at = Time.get_ticks_usec()
					var page: Dictionary = r.journal.record(["history",id,"title"],{})
					reads.append(Time.get_ticks_usec()-at)
					if page.actions.size()!=n: audit.check("all actions",n,page.actions.size())
				for i in n:
					at = Time.get_ticks_usec()
					if not _answer(id,"claim"): break
					latency.append(Time.get_ticks_usec()-at)
					memory.append(OS.get_static_memory_usage()-bytes)
			_projection(kind+str(n))
			var captured := not image.is_empty()
			image.clear()
			port.packets.clear()
			port.writes.clear()
			counts.append([kind,n,reads,memory,c.items._possessions.size(),r.rewards.public_lines.size(),Performance.get_monitor(Performance.OBJECT_COUNT)])
			samples.append([kind,n,elapsed,net,capture,latency,OS.get_static_memory_usage()-bytes])
			audit.check("no processing retained "+kind+str(n),true,captured and ended.has(id) and r.rewards.post.is_empty() and r.rewards.active.is_empty() and c.items.quest.rewards.held.is_empty() and r.rewards.public_lines[id].size()==n)
			if not audit.result().ok: break
	audit.observations.growth = samples
	audit.observations.allocations = counts

func exercise(a, play) -> void:
	audit = a
	c = play.core
	r = c.quests
	port = Simulated.new(c)
	port.shell = r.ports.shell
	r.ports = port
	r.observe(c.provider,c.gates.session,self)
	a.check("wallet",true,_gold()>=0)
	if not a.result().ok: return
	audit.observations.native_growth = []
	_projection("empty")
	_order()
	if a.result().ok: _late()
	if a.result().ok: _faults()
	if a.result().ok: _prices()
	if a.result().ok: _payments()
	if a.result().ok: _ends()
	if a.result().ok: _exact()
	if a.result().ok: await _growth(play.host.get_tree())
	if not a.result().ok: return
	var gold := _gold()
	var id := _start("repeat")
	_projection("active")
	r._tick()
	r._tick()
	a.check("no sustained repeat",gold+1,_gold())
	r._tick()
	a.check("fresh edge new run",true,r.view(id).tasks.pulse.run==2 and _gold()==gold+2 and port.writes[-1]!=port.writes[-2])
	for n in range(2,17):
		if not _start("repeat"): return
		if n in [8,16]: _projection("live"+str(n))

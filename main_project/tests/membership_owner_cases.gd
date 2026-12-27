extends "res://tests/quest_fact_cases.gd"
const Native = preload("res://scripts/fact/membership_native.gd")
const Path = preload("res://scripts/data/faction_guild_policy.gd")
const DAY := 86400000
const SET := "ordinary/"
const THIEF := DFU+"42"
const DARK := DFU+"108"
var m: RefCounted
var contact: RefCounted
var r: RefCounted
var form := "ordinary"
var started := []
var defer_award := false
var defer_after := -1
var clock := Timers.new()

class LostReply:
	extends "res://scripts/fact/recruitment.gd"
	var lost := false
	func settle(runtime: RefCounted, instance: RefCounted) -> bool:
		var ok := super.settle(runtime,instance)
		if ok and active.has(instance.state.instance) and not lost:
			lost = true
			return false
		return ok

static func install_guilds(author,root: String,path: String,growth: bool) -> void:
	install(author,root,path,false)
	var body: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var script := FileAccess.get_file_as_string("res://tests/fixtures/quest/child.txt").strip_edges()
	for name in ["invite","namesake","failed"]:
		var program := script.replace("@quest:end","@quest:fail") if name=="failed" else script
		body.entries.append({"id":name,"value":Inputs.from_text("quest",program).value})
	for spec in [["low-high","axe","etiquette"],["low-second","archery","giantish"],["both-high","archery","medical"]]:
		var guild := Catalog.Guild.duplicate(true)
		guild.skills = [spec[1],spec[2]]
		guild.variant = spec[0]
		body.entries.append(entry(spec[0],"",0,{"guild":guild}))
	for i in (130 if growth else 2):
		var g := Catalog.Guild.duplicate(true)
		g.group = "circle-"+str(i)
		g.variant = g.group
		g.rules = {"base":"membership-v1","retain":0,"recruit":{"weights":{"exterior-lock":3},"threshold":6,"minutes":1,"context":"anywhere","quest":PACK+("failed" if i==1 else "invite"),"retry":2 if i==1 else -1}}
		g.rules.benefits = {"base":"order","routes":{"clerk-"+str(i):["armor","Uniform","R",0,-1]}}
		body.entries.append(entry(g.group,"",-10,{"guild":g}))
	var options := script.replace("QRC:\nQBN:\ntask $entry entry","QRC:\nMessage: 1\nThe invitation was declined.\n\nQBN:\nending abandoned 1\nClock due 01:00 activation\ntask due deadline")
	body.entries.append({"id":"decline","value":Inputs.from_text("quest",options).value})
	for name: String in ["returning","delay","declined"]:
		var other := Catalog.Guild.duplicate(true)
		other.group = name
		other.variant = name
		other.rules = {"base":"membership-v1","retain":0,"recruit":{"weights":{"pickpocket":1},"threshold":3,"minutes":2,"context":"anywhere","quest":PACK+("decline" if name=="declined" else "invite"),"retry":-1}}
		body.entries.append(entry(name,"",0,{"guild":other}))
	author.write(path,JSON.stringify(body))

func membership_context(_scope: String,_actor: String) -> Dictionary:
	return {"set":form,"revision":1}

func quest_started(event: Dictionary) -> bool:
	started.append(event)
	if defer_award or started.size()==defer_after: form = "vampire"
	return true

func deed(key: String, edit := {}) -> Dictionary:
	return {"session":scope,"character":c.saves.current_character(),"actor":c.player_actor,"committed":true,"outcome":"success","deed":key,"sequence":contact.cursor+1}.merged(edit,true)

func credit(key: String, count := 1) -> bool:
	for i in count:
		var packet := deed(key)
		if not contact.deed(c.provider,packet).ok or contact.deed(c.provider,packet).ok: return false
	return true

func exercise(a,play) -> void:
	c = play.core
	scope = c.gates.session
	f = c.factions
	m = f.membership
	r = c.quests
	var count := 130 if a.fixture.stage.ends_with("-growth") else 2
	var costs := {"invitations":count}
	a.observations.costs = costs
	var begin := Time.get_ticks_usec()
	var first: Dictionary = f.qualify(scope,FIGHTERS)
	costs.first = Time.get_ticks_usec()-begin
	begin = Time.get_ticks_usec()
	for i in 1000: f.qualify(scope,FIGHTERS)
	costs.reads = Time.get_ticks_usec()-begin
	begin = Time.get_ticks_usec()
	for i in 10000: var _deadline: int = f.next_ms
	costs.idle = Time.get_ticks_usec()-begin
	a.check("two distinct skills at equality",true,first.admission and first.qualified==0 and first.earned==-1)
	a.check("below standing",false,f.qualify(scope,ISSUER).admission)
	a.check("above both",true,f.qualify(scope,OTHER).admission)
	a.check("missing high","skills",f.qualify(scope,PACK+"low-high").reason)
	a.check("second below four","skills",f.qualify(scope,PACK+"low-second").reason)
	a.check("two high skills",true,f.qualify(scope,PACK+"both-high").admission)
	f._magic = weakref(self)
	live = 10
	var speaker := query("affiliation",{"mode":"exact","id":ISSUER})
	a.check("reaction cannot admit",true,f.reaction(scope,speaker).value>=0 and f.qualify(scope,ISSUER).reason=="standing")
	live = 0
	f._magic = null
	a.check("two temple providers",true,f.qualify(scope,DFU+"82").guild==DFU+"21" and f.qualify(scope,DFU+"92").guild==DFU+"26")
	a.check("shop and unknown",true,query("guild",DFU+"510").get("kind")=="no_provider" and not query("guild",PACK+"missing").ok)
	a.check("controlled MAGIC",true,m.bind([{"owner":"MAGIC","provider":self,"lifetime":"session","ready":true,"membership_set":true}]))
	a.observations.stock = []
	for id in [THIEF,DARK]:
		var terms: Dictionary = f.qualify(scope,id)
		var definition: String = terms.policy.rules.recruit.quest
		var availability: Dictionary = r.capability(c.provider,scope,definition)
		var info: Dictionary = r.Catalog.read(c.actors.definitions,f._ticket,"inspect",definition)
		a.observations.stock.append([id,definition,availability,info.get("value",{}).get("issues",[]).map(func(issue):return [issue.line,issue.target]).slice(0,25)])
		a.check("secret and unsupported "+id,true,terms.reason=="secret" and terms.policy.rules.retain==0 and not availability.ok)
	if not a.result().ok: return
	_benefits(a,count,costs)
	if not a.result().ok: return
	# Controlled loss happens after the real binding and owner write.
	m.recruitment = LostReply.new(m)
	contact = m.recruitment
	var listener := func(outcome):events.append([outcome,f.qualify(scope,outcome.guild).earned])
	m.changed.connect(listener)
	a.check("observer",true,r.observe(c.provider,scope,self))
	a.observations.jumps = []
	clock._bind(c)
	c.calendar._activities["controlled-jail"] = weakref(clock)
	_delivery(a,count,costs)
	if a.result().ok: _further(a)
	m.changed.disconnect(listener)
	c.calendar._activities.erase("controlled-jail")
	a.observations.result = [contact.records.size(),m.members.size(),events.size(),r._pending.size(),r._awake.size(),started.size()]
	a.observations.deliveries = [started.slice(0,3),events.slice(0,3),contact.records.get(SET+PACK+"circle-0"),contact.records.get(SET+PACK+"circle-1")]

func _further(a) -> void:
	defer_award = false
	var resume := PACK+"returning"
	var seed: Dictionary = m.qualify(scope,resume)
	m._commit(seed,2,"joined")
	var member: Dictionary = m.members[SET+resume].duplicate()
	var before: int = events.size()
	a.check("new policy threshold",true,credit("pickpocket"))
	if not clock._jump(a,120000): return
	contact._dispatch(scope)
	a.check("additional three",3,contact.queued.size())
	if not a.result().ok: return
	# Switch at activation of the final award, after all three activations.
	var count: int = started.size()
	defer_after = count+3
	r._tick()
	a.check("inactive original holds awards",true,events.size()==before and contact.active.size()==3 and r._awake.is_empty() and f.capture_blocked())
	if not a.result().ok: return
	var refused: int = started.filter(func(e):return e.definition==PACK+"decline")[0].instance
	var snapshot: Dictionary = r.snapshot()
	a.check("deferred award reconstruction",true,r.restore(c.provider,scope,snapshot))
	form = "ordinary"
	defer_after = -1
	contact._dispatch(scope)
	r._tick()
	a.check("existing member preserved",true,m.members[SET+resume]==member and events.size()==before+1 and m.members[SET+PACK+"delay"].rank==0)
	a.check("authored refusal",true,r.abandon(c.provider,scope,refused,"decline"))
	r._tick()
	if not a.result().ok: return
	var closed: Dictionary = contact.records[SET+PACK+"declined"]
	a.check("refusal closes",true,closed.status=="closed" and closed.get("outcome")=="refused" and not m.members.has(SET+PACK+"declined"))
	var leave: Dictionary = m.qualify(scope,resume)
	m._commit(leave,-1,"resigned")
	a.check("closed after resignation",true,credit("pickpocket",3) and not m.members.has(SET+resume) and contact.records[SET+resume].status=="closed" and contact.records[SET+PACK+"declined"]==closed)
	var payload := Native.capture(m)
	var copy := F.new(c)
	a.check("closed owner projection",true,Native.valid(c.actors.definitions,payload,m.now()))
	Native.hydrate(copy.membership,payload)
	a.check("closed unchanged",payload,Native.capture(copy.membership))
	copy.retire(scope)
	a.check("retired",true,copy.membership.members.is_empty() and copy.membership.recruitment.records.is_empty())
	a.check("QUEST native boundary",true,r.capture_blocked() and not f.capture_blocked())

func _delivery(a,count: int,costs: Dictionary) -> void:
	for packet in [deed("monster"),deed("dungeon-lock"),deed("theft",{"outcome":"attempt"}),deed("theft",{"committed":false}),deed("theft",{"actor":"other"}),deed("theft",{"sequence":2})]:
		a.check("no unauthorized progress",false,contact.deed(c.provider,packet).ok)
	a.check("source",false,contact.deed(self,deed("theft")).ok)
	a.check("no records",true,contact.records.is_empty() and contact.cursor==0)
	a.check("watch below",true,credit("watch-kill",14) and contact.records[SET+DARK].points==14)
	a.check("theft and pickpocket",true,credit("theft",6) and credit("pickpocket",2))
	var t := Time.get_ticks_usec()
	a.check("two exterior locks",true,credit("exterior-lock",2))
	costs.crossing = Time.get_ticks_usec()-t
	var both: int = m.now()+3*DAY
	a.check("watch crosses",true,credit("watch-kill") and int(contact.records[SET+DARK].due)==both)
	var row: Dictionary = contact.records[SET+THIEF].duplicate()
	a.check("one stock claim",true,int(row.due)==both and credit("theft") and row==contact.records[SET+THIEF])
	form = "vampire"
	a.check("murder route separate",true,credit("civilian-murder",3) and int(contact.records["vampire/"+DARK].due)==both)
	if not a.result().ok or not clock._jump(a,59999): return
	a.check("before custom deadline",true,contact.waiting.is_empty() and f.next_ms==m.now()+1)
	if not clock._jump(a,1): return
	contact._dispatch(scope)
	a.check("inactive set waits",true,contact.waiting.size()==count and r._pending.is_empty() and contact.next_ms==both and f.next_ms==mini(f.politics.market.next_ms,mini(both,f.politics.diplomacy)))
	form = "ordinary"
	t = Time.get_ticks_usec()
	contact._dispatch(scope)
	costs.dispatch = Time.get_ticks_usec()-t
	a.check("queued not committed",true,r._pending.size()==count and contact.queued.size()==count and m.members.is_empty() and f.capture_blocked())
	if not a.result().ok: return
	var snapshot: Dictionary = r.snapshot()
	var spoof: Dictionary = snapshot.pending[0].input.duplicate(true)
	spoof.session = scope
	spoof.sequence = 1
	a.check("outside request cannot claim invitation",false,r.start(c.provider,spoof).ok)
	a.check("same pending work reconstructed",true,r.restore(c.provider,scope,snapshot))
	t = Time.get_ticks_usec()
	r._tick()
	costs.activation = Time.get_ticks_usec()-t
	a.check("lost acknowledgement only",true,contact.lost and contact.active.size()==1 and contact.queued.is_empty() and started.size()==count and m.members.size()==count-1 and events.size()==count-1 and events[0][1]==0)
	if not a.result().ok: return
	a.check("bound identity",true,started[0].origin.begins_with("invitation-") and not r.release(c.provider,scope,started[0].instance))
	snapshot = r.snapshot()
	a.check("unfinished reply reconstructed",true,r.restore(c.provider,scope,snapshot))
	t = Time.get_ticks_usec()
	contact._dispatch(scope)
	r._tick()
	costs.release = Time.get_ticks_usec()-t
	a.check("same grant and no delivery work",true,contact.active.is_empty() and events.size()==count-1 and r._instances.is_empty() and r._awake.is_empty() and not f.capture_blocked())
	a.check("fresh deeds only after failure",true,contact.records[SET+PACK+"circle-1"].status=="retry" and credit("exterior-lock"))
	a.check("candidate",true,Native.valid(c.actors.definitions,Native.capture(m),m.now()))
	if not a.result().ok or not clock._jump(a,120000): return
	a.check("retry expires at equality",false,contact.records.has(SET+PACK+"circle-1"))
	a.check("new opportunity",true,credit("exterior-lock",2) and contact.records[SET+PACK+"circle-1"].status=="scheduled" and contact.records[SET+PACK+"circle-0"].status=="closed")
	if not a.result().ok: return
	var same := Timers.Cases.request(c,1,PACK+"namesake","",0)
	same.mode = "scheduled"
	a.check("namesake admitted",true,r.start(c.provider,same).ok)
	r._tick()
	a.check("namesake gives nothing",true,r.acknowledge(c.provider,scope,1) and events.size()==count-1)
	var opened: Dictionary = c.rest.open_menu()
	var rest: Dictionary = c.rest.start("loiter","1")
	a.check("rest",true,opened.ok and rest.ok)
	if not a.result().ok: return
	for i in 2000:
		if not c.rest.active() or c.rest.projection().phase=="failed": break
		c.rest.advance(0.05,true)
	a.check("one-minute deadline passed during real loiter",true,not c.rest.active() and c.rest.close_menu().ok and contact.waiting.size()==1)
	if not a.result().ok: return
	contact._dispatch(scope)
	defer_award = true
	r._tick()
	a.check("set switched at activation",true,contact.active.size()==1 and r._awake.is_empty())
	form = "ordinary"
	a.check("explicit recovery",true,contact.recover(c.provider,scope))
	contact._dispatch(scope)
	r._tick()
	a.check("failure kept original set",true,contact.active.is_empty() and contact.records[SET+PACK+"circle-1"].status=="retry" and events.size()==count-1)
	var next: int = int(contact.records[SET+THIEF].due)-m.now()
	if not clock._jump(a,next): return
	contact._dispatch(scope)
	a.check("indoor deferral at equality",true,contact.waiting.size()==3 and contact.next_ms==F.Clock.MAX and f.next_ms==mini(f.politics.market.next_ms,mini(f.normalization,mini(f.politics.drift,f.politics.diplomacy))) and r._pending.is_empty())

var reward := {}
func guild_reward_current(packet: Dictionary) -> bool: return packet==reward

func _benefits(a,count: int,costs: Dictionary) -> void:
	var b: RefCounted = m.benefits
	var mage: Dictionary = m.qualify(scope,DFU+"40")
	for row in [[60,-1],[64,0],[65,3],[802,5],[66,6],[62,8]]:
		mage.earned = row[1]
		var role := "guild-"+str(row[0])
		a.check("at "+role,"authorized",b.inspect(mage,role).kind)
		if row[1]>=0:
			mage.earned -= 1
			a.check("below "+role,"locked",b.inspect(mage,role).kind)
	mage.earned = 3
	a.check("rank 3 no souls",false,b.inspect(mage,"guild-65").souls)
	mage.earned = 4
	a.check("rank 4 souls",true,b.inspect(mage,"guild-65").souls)
	a.check("no numeric prefix fallback","absent",b.inspect(mage,"guild-65fake").kind)
	var temple: Dictionary = m.qualify(scope,DFU+"82")
	a.check("other deity",true,b.inspect(temple,"guild-496").kind=="unavailable" and b.inspect(temple,"guild-455").minimum==4)
	a.check("nonmember trainer",2000,b.training(temple.guild,-1,"climbing",5,50).price)
	a.check("member trainer",500,b.training(FIGHTERS,1,"jumping",5,50).price)
	a.check("51 or unoffered",false,b.training(FIGHTERS,1,"jumping",5,51).ok or b.training(FIGHTERS,1,"medical",5,1).ok)
	for gate in [[42,0],[108,0],[40,6],[41,6]]:
		var id := DFU+str(gate[0])
		var rule := {"type":11,"faction":gate[0]}
		a.check("nonmember entrance "+id,false,b.hall(scope,rule,"entry"))
		m._commit(m.qualify(scope,id),gate[1],"joined")
		a.check("member entrance "+id,true,b.hall(scope,rule,"entry"))
		a.check("rest only Fighters "+id,gate[0]==41,b.hall(scope,rule,"rest"))
		form = "vampire"
		a.check("wrong set "+id,false,b.hall(scope,rule,"entry"))
		form = "ordinary"
		m._commit(m.qualify(scope,id),-1,"resigned")
	var order := DFU+"368"
	var qualified: Dictionary = m.qualify(scope,order)
	qualified.earned = 8
	a.check("housing below nine","locked",b.inspect(qualified,"guild-848").kind)
	qualified.earned = 9
	a.check("housing at nine","authorized",b.inspect(qualified,"guild-848").kind)
	var room: String = f._read("benefits",order).policy.region
	a.observations.order_home = room
	a.check("Dragon home","packs/classic#region-17",room)
	var legs := [{"region":room,"minutes":1440,"mode":"land"},{"region":"away","minutes":1440,"mode":"land"}]
	var price := preload("res://scripts/econ/travel_fare.gd")
	for rank in [0,4,6]:
		m._commit(m.qualify(scope,order),rank,"joined")
		var travel: Dictionary = b.travel(scope,legs)
		a.check("rooms and ships "+str(rank),[5 if rank==0 else 0,rank>=6],[price.price(legs,true,5,travel.waived).gold,travel.ship])
		a.check("waiver never pays camp",0,price.price(legs,false,5,travel.waived).waived)
	form = "vampire"
	a.check("other set",{},b.travel(scope,legs).waived)
	form = "ordinary"
	m._commit(m.qualify(scope,order),-1,"resigned")
	m._commit(m.qualify(scope,FIGHTERS),1,"joined")
	a.check("fixed point rank 1",[89,109],[b.adjusted(FIGHTERS,100,"repair").price,b.adjusted(FIGHTERS,100,"generated").price])
	m._commit(m.qualify(scope,FIGHTERS),5,"promoted")
	a.check("rank 5, fixed and ranged",[50,150,100,100,1,12],[b.adjusted(FIGHTERS,100,"repair").price,b.adjusted(FIGHTERS,100,"generated").price,b.adjusted(FIGHTERS,100,"fixed").price,b.adjusted(FIGHTERS,100,"ranged").price,b.adjusted(FIGHTERS,0,"generated").price,b.adjusted(FIGHTERS,1,"repair",12).price])
	a.check("overflow",false,b.adjusted(FIGHTERS,2147483647,"generated").ok)
	reward = {"operation":"quest-1-reward-1","issuer":FIGHTERS,"amount":100,"mode":"generated"}
	var payable := preload("res://scripts/quest/guild_payable.gd").new(self,reward)
	var frozen := payable.settle(self,b)
	var pending := payable.pending(self)
	payable = preload("res://scripts/quest/guild_payable.gd").new(self,reward)
	m._commit(m.qualify(scope,FIGHTERS),6,"promoted")
	a.check("entry, rest",true,b.hall(scope,{"type":11,"faction":41},"entry") and b.hall(scope,{"type":11,"faction":41},"rest"))
	var bad_reward := pending.duplicate(true)
	bad_reward.payable.sources[0].instance = 0
	a.check("invalid frozen source",false,payable.restore(self,bad_reward))
	bad_reward = pending.duplicate(true)
	bad_reward.payable.issuer = DFU+"40"
	a.check("issuer mismatch",false,payable.restore(self,bad_reward))
	a.check("owner restore keeps settlement",true,payable.restore(self,pending) and payable.settle(self,b)==frozen and frozen.price==150 and payable.acknowledge(self,frozen) and not payable.settle(self,b).ok)
	m._commit(m.qualify(scope,FIGHTERS),-1,"resigned")
	for bad in [{"routes":{"one":["id","A","A",0,0],"two":["id","B","B",1,0]}},{"base":"order","routes":{"clerk":["armor","A","R",-1,-1]}},{"entry":10},{"trainer":["axe","axe"]},{"base":"order","pieces":["bad"]},{"limit":2},{"partners":[FIGHTERS]},{"member":2147483647},{"routes":{"clerk":["bad","Label","E",0,0]}}]:
		a.check("invalid benefits "+str(bad.keys()),false,b.Policy.check(bad,9).is_empty())
	var subject := {"guild":PACK+"circle-0","earned":0}
	var start := Time.get_ticks_usec()
	var result: Dictionary = b.inspect(subject,"clerk-0")
	costs.first_service = Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	for i in 1000: result = b.inspect(subject,"clerk-0")
	costs.services = Time.get_ticks_usec()-start
	a.check("alias-free service",true,result.get("id")=="armor" and result.kind=="authorized")
	start = Time.get_ticks_usec()
	for i in 1000: price.price(legs,true,5,b.travel(scope,legs).waived)
	costs.fares = Time.get_ticks_usec()-start
	m._commit(m.qualify(scope,order),0,"joined")
	start = Time.get_ticks_usec()
	var regional: Dictionary = price.price(legs,true,5,b.travel(scope,legs).waived)
	costs.first_regional = Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	for i in 1000: regional = price.price(legs,true,5,b.travel(scope,legs).waived)
	costs.regional = Time.get_ticks_usec()-start
	a.check("one home night of two",[2,1,5],[regional.slots,regional.waived,regional.gold])
	m._commit(m.qualify(scope,order),-1,"resigned")
	var served := 0
	start = Time.get_ticks_usec()
	for i in count:
		if b.inspect({"guild":PACK+"circle-"+str(i),"earned":0},"clerk-"+str(i)).kind=="authorized": served += 1
	costs.all_roles = Time.get_ticks_usec()-start
	a.check("distinct registrations",count,served)
	for i in count:
		var guild := PACK+"circle-"+str(i)
		m.orders.armor[guild+"/rank-0"] = {"guild":guild,"rank":"rank-0","variant":"circle-"+str(i),"used":true}
	start = Time.get_ticks_usec()
	var claims := Native.capture(m)
	costs.capture = Time.get_ticks_usec()-start
	start = Time.get_ticks_usec()
	var valid := Native.valid(c.actors.definitions,claims,m.now())
	costs.validate = Time.get_ticks_usec()-start
	a.check("claims",true,valid and claims.armor.size()==count)
	var copy := claims.duplicate(true)
	var key := PACK+"circle-0"
	var other: Dictionary = m.qualify(scope,key)
	copy.serial += 1
	copy.members["vampire/"+key] = {"instance":copy.serial,"set":"vampire","guild":key,"variant":other.variant,"group":other.group,"rank":0,"rank_id":"rank-0","joined":0,"changed":0}
	a.check("other set required",true,Native.valid(c.actors.definitions,copy,m.now()))
	copy.members["vampire/"+key].variant = "wrong"
	a.check("inactive set mismatch",false,Native.valid(c.actors.definitions,copy,m.now()))
	claims.armor.values()[0].rank = "broken"
	a.check("broken claim",false,Native.valid(c.actors.definitions,claims,m.now()))
	m.orders.armor.clear()

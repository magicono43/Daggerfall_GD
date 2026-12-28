extends RefCounted
## Controlled ECON. Only the placed owner can open a quote and recheck
## the transaction. Do not install tenders, properties or player actions.
const Overlay = preload("res://tests/guild_overlay.gd")
const Room = Overlay.Room
var attempts := []
var homes := []
var owned := false
var lost := true
var paid := []
var base := 100
var reject := false
var observed := {}
var previous := Callable()
var funded := true
var settlement := {}
var tender_count := 0

func eligible_homes(packet: Dictionary) -> Dictionary:
	observed = packet
	return {"ok":true,"owned":owned,"eligible":homes.duplicate()}

func allocate_home(request: Dictionary, current: Callable) -> Dictionary:
	if not current.call() or owned or request.home not in homes: return {"ok":false,"kind":"ineligible"}
	attempts.append(request.home)
	if lost:
		lost = false
		return {"ok":false,"kind":"technical"}
	owned = true
	return {"ok":true}

func guild_open(context: Dictionary) -> Dictionary:
	observed = context
	if context.service=="mage-spells":
		return {"ok":true,"label":"Torchlight Dart","price":base,"offer":"chapter-dart","source":"chapter","version":"1.0.0","available":true,"funded":funded}
	if context.service=="training": return {"ok":true,"skill":"medical","label":"Train Medical"}
	if context.service=="scribe": return {"ok":true,"label":"Copy manuscript","price":2}
	return {"ok":true,"amount":base,"label":"Mend cuirass","minimum":1,"item":"controlled-1"}

func guild_commit(accepted: Dictionary, current: Callable) -> Dictionary:
	if reject or not current.call() or accepted.packet!=observed: return {"ok":false}
	if accepted.packet.service=="repairs" and accepted.action.amount!=base: return {"ok":false}
	previous = current
	if accepted.has("learning"):
		tender_count += 1
		settlement = accepted
		return {"ok":false} # Lost reply after controlled debit.
	paid.append(accepted.terms.price)
	return {"ok":true}

func guild_result(accepted: Dictionary) -> Dictionary:
	if settlement!=accepted: return {"ok":false}
	settlement = {}
	return {"ok":true,"settled":accepted}

func spell_service(h,course) -> bool:
	var c: RefCounted = h.core
	var m: RefCounted = course.m
	var v: RefCounted = c.placed_people.guild
	var book: RefCounted = c.magic
	var id := "record-00230"
	if not await approach(h,course,id): return false
	var geom: RefCounted = c.casting.world
	var ctx: Dictionary = geom.context()
	var row: Dictionary = c.placed_people.live.rows[id]
	var area: Dictionary = geom.blast(ctx,row.point+Vector3.UP,"player","area-range",c.casting.delivery_policy())
	h.check("placed owner bound in room",true,area.ok and area.people.has(row.actor) and geom.qualify(area,"player",{}).ok and not area.targets.has(row.actor))
	if not await course.open_menu(h,"menu","",id): return false
	var absent: Dictionary = m.benefits.quote(v)
	h.observations.spell_service = {"missing":absent,"route":v.route,"offers":book.offers("mage-spells"),"access":book.access(c.gates.session,c.player_actor),"current":m.benefits.current(v,v.route.id)}
	h.check("real visit discovery without tender",true,not absent.ok and book.offers("mage-spells").offers.has("chapter-dart"))
	if not await course.press(h,KEY_B,"technical") or not await course.press(h,KEY_ENTER,""): return false
	h.check("controlled spell owner",true,m.bind([{"owner":"ECON","provider":self,"lifetime":"session","ready":true,"guild_service":"mage-spells"}]))
	var serial: String = book._serial
	for scenario in ["decline","funds","reject","stale","settle","duplicate"]:
		if not await course.open_menu(h,"menu","",id): return false
		if scenario=="duplicate":
			if not await course.press(h,KEY_B,"technical") or not await course.press(h,KEY_ENTER,""): return false
			break
		h.check("nothing charged or learned before "+scenario,true,tender_count==0 and book._serial==serial)
		if not await course.press(h,KEY_B,"service-confirm"): return false
		match scenario:
			"decline":
				if not await course.press(h,KEY_N,"menu") or not await course.press(h,KEY_E,""): return false
			"funds":
				funded = false
				if not await course.press(h,KEY_Y,"stale") or not await course.press(h,KEY_ENTER,""): return false
				funded = true
			"reject":
				reject = true
				if not await course.press(h,KEY_Y,"technical") or not await course.press(h,KEY_ENTER,""): return false
				reject = false
			"stale":
				m._commit(m.qualify(c.gates.session,Room),-1,"resigned")
				m._commit(m.qualify(c.gates.session,Room),2,"joined")
				if not await course.press(h,KEY_Y,"stale") or not await course.press(h,KEY_ENTER,""): return false
			"settle":
				base += 1
				if not await course.press(h,KEY_Y,"service-confirm","spell-sale"): return false
				h.check("gold and cast cost distinct",true,v.accepted.terms.price==base and v.accepted.learning.cost!=base and tender_count==0)
				if not await course.press(h,KEY_Y,""): return false
	h.check("single recovered settlement",true,tender_count==1 and not previous.call() and book._entry_id("player","torch-dart")!="" and book._learning.is_empty() and settlement.is_empty())
	return h.result().ok

func approach(h,course,id: String) -> bool:
	var row: Dictionary = h.core.placed_people.live.rows[id]
	for offset: Vector3 in [Vector3(1.6,0.91,0),Vector3(0,0.91,1.6),Vector3(0,0.91,-1.6),Vector3(-1.6,0.91,0)]:
		if await h._approach(false,row.point+offset) and (await course._aim(h,row)).get("actor")==row.actor: return true
	h.check("reach "+id,true,false)
	return false

func exercise(h,course) -> void:
	var c: RefCounted = h.core
	var m: RefCounted = course.m
	var scope: String = c.gates.session
	var v: RefCounted = c.placed_people.guild
	var declared := {"owner":"ECON","lifetime":"session","ready":true,"provider":self,"order_housing":true,"guild_service":"repairs"}
	h.check("controlled services",true,m.bind([declared]) and not m.bind([declared]))
	for service in ["training","scribe"]:
		h.check("bound "+service,true,m.bind([{"owner":"CHAR","provider":self,"lifetime":"session","ready":true,"guild_service":service}]))
	var fighters := Overlay.Cases.FIGHTERS
	m._commit(m.qualify(scope,fighters),5,"joined")
	h.check("stacking order",47,m.benefits.adjusted(Overlay.Guild,100,"repair").price)
	h.check("mod trainer",375,m.benefits.training(Overlay.Guild,1,"medical",5,50).price)
	h.observations.terms = [m.benefits._orders.duplicate(true),m.benefits.travel(scope,[{"mode":"land","region":"away"}]),m.members.duplicate(true)]
	h.check("waiver override",true,m.benefits.travel(scope,[{"mode":"land","region":"away"}]).waived.has("away"))
	if not h.result().ok: return
	var id := "record-00229"
	if not await approach(h,course,id) or not await course.open_menu(h,"menu","",id) or not await course.press(h,KEY_A,"service-confirm"): return
	var skill: Dictionary = c.actors.training_inputs(scope,c.player_actor,"medical")
	h.check("training owner inputs",true,v.accepted.terms.price==75*skill.level and v.accepted.terms.permanent==skill.permanent)
	if not await course.press(h,KEY_N,"menu") or not await course.press(h,KEY_E,""): return
	id = "record-00231"
	if not await approach(h,course,id) or not await course.open_menu(h,"menu","",id) or not await course.press(h,KEY_P,"service-confirm"): return
	reject = true
	if not await course.press(h,KEY_Y,"technical") or not await course.press(h,KEY_ENTER,""): return
	reject = false
	h.check("custom rejected",true,paid.is_empty())
	if not await course.open_menu(h,"menu","",id) or not await course.press(h,KEY_P,"service-confirm") or not await course.press(h,KEY_Y,""): return
	h.check("registered custom action",[2],paid.duplicate())
	paid.clear()
	id = "record-00228"
	if not await approach(h,course,id) or not await course.open_menu(h,"menu","",id): return
	if not await course.press(h,KEY_S,"service-confirm","repair"): return
	h.check("terms and no charge",true,paid.is_empty() and v.accepted.terms.price==47 and h.shell.windows.top().data.text.contains("53"))
	m._commit(m.qualify(scope,Room),2,"promoted")
	if not await course.press(h,KEY_Y,"service-confirm"): return
	h.check("rank repriced",true,paid.is_empty() and v.accepted.terms.price==44)
	if not await course.press(h,KEY_Y,""): return
	h.check("fresh consent",[44],paid)
	h.check("released authorization",false,previous.call())
	if not await course.open_menu(h,"menu","",id) or not await course.press(h,KEY_S,"service-confirm"): return
	m._commit(m.qualify(scope,Room),-1,"resigned")
	m._commit(m.qualify(scope,Room),2,"joined")
	if not await course.press(h,KEY_Y,"stale") or not await course.press(h,KEY_ENTER,""): return
	h.check("previous instance cannot pay",[44],paid)
	if not await spell_service(h,course): return
	id = "record-00227"
	if not await approach(h,course,id): return
	for stage in ["no-house","technical","no-house","technical","house","used-house"]:
		if not await course.open_menu(h,"menu","",id) or not await course.press(h,KEY_H,stage) or not await course.press(h,KEY_ENTER,""): return
		if attempts.is_empty():
			h.check("empty list open",true,m.orders.houses.is_empty())
			homes = ["first","second"]
		elif stage=="technical":
			h.check("unresolved ECON allocation blocks SAVE",true,c.factions.capture_blocked())
			h.check("technical retains home",attempts.back(),m.orders.houses[Overlay.Guild].home)
			if attempts.size()==1: homes.erase(attempts[0])
		elif stage=="no-house":
			h.check("unavailable selected home releases",true,m.orders.houses.is_empty())
			lost = true
		elif stage=="house": owned = false
	h.check("sale cannot reopen",true,attempts.size()==3 and attempts[1]==attempts[2] and attempts[1]!=attempts[0])
	h.observations.housing = [attempts,observed,m.orders.houses]
	if not h.result().ok: return
	if not h.shell.ground.retry_activity().ok or not c.rest.open_menu().ok:
		h.check("open rest",true,false)
		return
	var before: int = m.now()
	var result: Dictionary = c.rest.start("timed","1")
	for i in 1000:
		if not c.rest.active() or c.rest.projection().phase=="failed": break
		c.rest.advance(0.05,true)
	h.observations.sleep = [result,c.rest.projection(),m.now()-before]
	h.check("one hour hall recovery",true,result.get("kind")=="started" and not c.rest.active() and m.now()-before==3600000)
	c.rest.close_menu()

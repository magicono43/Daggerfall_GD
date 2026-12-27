extends SceneTree
const Price = preload("res://scripts/rule/trade_price.gd")
const Market = preload("res://scripts/econ/market.gd")
const Exchange = preload("res://scripts/econ/regional_exchange.gd")
var failures := []
var count := 0

func check(label: String, value: bool) -> void:
	count += 1
	if not value: failures.append(label)

func _init() -> void:
	for row in [[100,10,112,100,200],[99,9,105,102,198]]:
		for direction in ["buy","sell"]:
			var quote := Price.evaluate([{"quantity":1,"value":row[0]}],direction,1000,row[1],50,50)
			check(direction+str(row),quote.ok and quote.base==row[4] and quote.amount==row[2 if direction=="buy" else 3])
	var unit := {"quantity":1,"value":100,"condition":1,"maximum":2}
	check("quantity",Price.evaluate([unit,unit],"buy",1000,10,50,50).amount==225)
	check("quality rounding",Price.evaluate([{"quantity":1,"value":99}],"buy",1000,9,50,50,{"rounding":"floor-quality-v1"}).base==196)
	check("condition",Price.evaluate([unit],"buy",1000,10,50,50,{"condition":"durable-ratio"}).base==100)
	var high := Price.evaluate([unit],"buy",1000,10,400,50,{"buy_min":3})
	check("negative",high.raw==-85 and high.amount==3)
	var signed := Price.evaluate([unit],"buy",1000,10,202,50)
	check("signed shift",signed.dm==-2 and signed.skill_factor==-2)
	var two := Price.evaluate([unit,unit],"buy",1000,10,50,50)
	var more := unit.merged({"quantity":2},true)
	check("single line edit",Price.edit(two,0,more,50,50)==Price.evaluate([more,unit],"buy",1000,10,50,50) and two.amount==225)
	var failed := Price.evaluate([unit],"buy",1000,10,50,50,{},func(_h,_v):return {"ok":false,"kind":"blocked"})
	check("no fallback",failed=={"ok":false,"kind":"blocked"})
	var rates := {"regions":{"packs/one#region-17":[3,2],"packs/two#region-17":[4,1]},"institution":"chapter","rounding":"exact-lots-v1"}
	var paper := {"provider":"physical","issuer":"merchants","unit":"gold"}
	var plan := preload("res://scripts/item/merchant_plan.gd")
	var rate := plan.rate_for(rates,paper,"packs/one#region-17","gold")
	check("distinct world keys",rate.numerator==3 and plan.rate_for(rates,paper,"packs/two#region-17","gold").numerator==4 and plan.rate_for(rates,paper,"region-17","gold").is_empty())
	check("full value credit",plan.face_for(30,rate).value==20 and not plan.face_for(31,rate).ok)
	check("zero",Price.evaluate([{"quantity":1,"value":0}],"sell",1000,10,0,0).amount==0)
	check("empty",not Price.evaluate([],"buy",1000,10,0,0).ok)
	check("overflow",not Price.evaluate([{"quantity":2147483647,"value":2147483647}],"buy",1000,10,50,50).ok)
	check("invalid",Price.resolve({"quality_scale":0}).is_empty() and Market.resolve({"scale":0}).is_empty() and Market.resolve({"high":300}).is_empty())
	check("negative division",Market.chance(50,49,999,Market.DEFAULT)==50)
	check("rise and fall",Market.step(999,true,Market.DEFAULT)==1018 and Market.step(999,false,Market.DEFAULT)==979)
	check("bands",[Exchange.band(499),Exchange.band(500),Exchange.band(2000),Exchange.band(2001)]==["low","normal","normal","high"])
	check("clamp",Market.step(250,false,Market.DEFAULT)==250 and Market.step(4000,true,Market.DEFAULT)==4000)
	for size in [44,108]:
		var sim := preload("res://scripts/fact/politics.gd").new()
		sim.rules = {"signature":"fixture","regional":{"ids":[],"areas":{},"roles":{"merchant":"m"}}}
		sim.power = {"m":50,"p":49}
		for i in size:
			var area := "packs/test#region-%03d"%i
			sim.rules.regional.ids.append(area)
			sim.rules.regional.areas[area] = {"province":"p"}
		var x: RefCounted = sim.market
		check("growth bind",x.bind(preload("res://tests/controlled_regional_market.gd"),"s",0,sim.rules.regional.ids,{},false))
		var slices := 0
		var peak := 0
		var begin := Time.get_ticks_usec()
		while x.day<10 and slices<100:
			var tick := Time.get_ticks_usec()
			if not x.apply({"session":"s","timestamp":x.next_ms},sim): break
			peak = maxi(peak,Time.get_ticks_usec()-tick)
			slices += 1
		print("Mapped ",size," ten days us ",Time.get_ticks_usec()-begin," peak ",peak," slices ",slices)
		check("bounded growth",slices==10*((size+15)/16) and x.day==10 and x.pending.is_empty() and x.provider.trace.size()==10*size)
	print("Trade vectors ",count," failures ",failures)
	quit(int(not failures.is_empty()))

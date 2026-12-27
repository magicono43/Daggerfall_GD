extends RefCounted
const Update = preload("res://scripts/fact/political_update.gd")
const Clock = Update.Clock
const N = Update.Links.N
const LIMIT := 9007199254740991
var rules := {}
var banks := {}
var power := {}
var rulers := {}
var serial := 0
var week := 0
var period := 0
var drift := Clock.MAX
var diplomacy := Clock.MAX
var revision := 0
const Regions = preload("res://scripts/fact/regional_update.gd")
const Exchange = preload("res://scripts/econ/regional_exchange.gd")
var conditions := {}
var by_region := {}
var market := Exchange.new()
var _restoring_market := {}

static func next(count: int, interval: int) -> int:
	return (count+1)*interval if count<Clock.MAX/interval else Clock.MAX

func schedule(now: int) -> void:
	var weekly: int = rules.policy.week*Clock.DAY
	var political: int = rules.policy.period*Clock.DAY
	week = now/weekly
	period = now/political
	drift = next(week,weekly)
	diplomacy = next(period,political)

func bind(f, c, scope: String, restoring: bool) -> bool:
	rules = f._links.rules.simulation
	var selected: Dictionary = c.actors.definitions.point_query("char.biography",{"op":"banks","ids":rules.banks})
	if not selected.ok: return false
	banks = selected.banks
	var now: int = c.calendar.query().timestamp
	if not market.bind(c.regional_market,scope,now,rules.regional.ids,_restoring_market,restoring,c,rules.regional.prices): return false
	_restoring_market = {}
	if restoring:
		return current_time(now)
	var rng: RefCounted = c.randomness.political_branch(f,scope,{})
	if rng==null: return false
	var batch := Update.new(f._links,rng,banks)
	batch.power = rules.passive.duplicate()
	if not batch.initialize() or not c.randomness.commit_politics(f,scope,{},rng): return false
	schedule(now)
	power = batch.power
	rulers = batch.rulers
	serial = batch.serial
	revision = 1
	return true

func current_time(now: int) -> bool:
	return week==now/(Clock.DAY*rules.policy.week) and period==now/(Clock.DAY*rules.policy.period)

func view(id: String) -> Dictionary:
	if not rulers.has(id): return {"ok":false}
	var spec: Dictionary = rules.actors[id]
	return {"ok":true,"power":power[id],"ruler":rulers[id].duplicate(),"title":spec.title,
		"immune":spec.immune,"region":spec.region,"revision":revision}

func regional(area: String, now: int, settled: bool) -> Dictionary:
	if area=="" or rules.regional.excluded.has(area): return {"ok":false,"kind":"unassigned","region":area}
	if not rules.regional.areas.has(area): return {"ok":false,"kind":"invalid","region":area}
	var row: Dictionary = rules.regional.areas[area]
	var merchant: String = rules.regional.roles.merchant
	return {"ok":true,"region":area,"revision":revision,"at":now,"policy":rules.signature,
		"province":row.province,"power":power[row.province],"merchant":merchant,"merchant_power":power[merchant],
		"temple":row.temple,"temple_power":power[row.temple],"coven":row.coven,"coven_power":power.get(row.coven,0),
		"conditions":conditions.get(area,{}).duplicate(true),"wars":by_region.get(area,{}).duplicate(true),
		"price_source":rules.get("price_source","@builtin"),"market":market.view(area,now,settled)}

func apply(f,c,packet: Dictionary) -> bool:
	if packet.occurrence.begins_with("fact-market-"):
		var prior: Dictionary = market.bands
		if not market.apply(packet,self): return false
		if market.next_ms!=packet.timestamp and rules.regional.has("price_news"):
			c.conversation.press.prices(rules,packet.timestamp,prior,market.bands)
		return true
	if not market.current(packet.timestamp) or revision>=LIMIT: return false
	var rng: RefCounted = c.randomness.political_branch(f,packet.session,packet)
	if rng==null: return false
	var weekly: bool = packet.timestamp==drift
	if not power.has_all(rules.ids) or not rulers.has_all(rules.ids): return false
	if not weekly and not power.has_all(rules.regional.passive): return false
	if not weekly:
		for war in f._links.wars.values():
			if not rulers.has_all([war.first,war.second]) or war.phase not in ["beginning","ongoing"]: return false
			if (war.phase=="beginning")!=(war.began==period) or war.began>period: return false
	var batch := Update.new(f._links if weekly else f._links.stage(),rng,banks)
	batch.instant = packet.timestamp
	batch.serial = serial
	batch.power = power if weekly else power.duplicate()
	batch.rulers = rulers if weekly else rulers.duplicate()
	var regional := Regions.new()
	if weekly: batch.weekly()
	else:
		batch.diplomacy()
		regional.settle(batch,conditions,market.bands)
	if not batch.valid: return false
	var press: RefCounted = c.conversation.press
	var publications: Array = press.prepare(batch.events,rules)
	var delivery: Dictionary = c.quests.prepare_politics(f,packet,batch.events)
	if not delivery.ok: return false
	if not c.randomness.commit_politics(f,packet.session,packet,rng): return false
	power = batch.power
	rulers = batch.rulers
	serial = batch.serial
	revision += 1
	if weekly:
		week += 1
		drift = next(week,rules.policy.week*Clock.DAY)
	else:
		f._links.adopt(batch.links)
		conditions = regional.state
		by_region = regional.wars
		period += 1
		diplomacy = next(period,rules.policy.period*Clock.DAY)
		press.publish(publications)
		c.quests.record_politics(f,packet,delivery.matches)
	# Required consumers are settled. Observers receive detached facts only.
	for change in batch.changes: f.relationship_changed.emit(change.duplicate(true))
	if f.political_changed.has_connections():
		f.political_changed.emit({"occurrence":packet.occurrence,"at":packet.timestamp,"deltas":batch.deltas,
			"regional_deltas":regional.effects,"counts":regional.counts,
			"events":batch.events.duplicate(true),"edges":batch.edges,"changes":batch.changes.duplicate(true)})
	return true

func capture() -> Dictionary:
	var values := {}
	for id in rules.ids+rules.regional.passive: values[id] = power[id]
	return {"signature":rules.signature,"week":week,"period":period,"powers":values,
		"rulers":rulers.duplicate(true),"serial":serial,"revision":revision,
		"conditions":conditions.duplicate(true),"market":market.capture()}

static func valid_ruler(row: Variant, spec: Dictionary, highest: int) -> bool:
	if not row is Dictionary or row.size()!=4 or not N.integer(row.get("id"),1,highest) or not N.integer(row.get("bonus"),20,70): return false
	if not row.get("individual") is String or row.individual!="" and row.individual!=spec.individual: return false
	return row.get("name") is String and row.name.strip_edges()!="" and row.name.length()<=1024 and not row.name.contains("\n") and not row.name.contains("\r")

func restore(data: Variant, context: Dictionary, wars: Dictionary, factory: Script = null) -> bool:
	rules = context
	if not data is Dictionary or data.size()!=9 or data.get("signature")!=rules.signature: return false
	if not data.get("powers") is Dictionary or not data.get("rulers") is Dictionary or data.powers.size()!=rules.ids.size()+rules.regional.passive.size() or data.rulers.size()!=rules.ids.size(): return false
	var weekly: int = Clock.DAY*rules.policy.week
	var political: int = Clock.DAY*rules.policy.period
	if not N.integer(data.get("serial"),rules.ids.size(),LIMIT) or not N.integer(data.get("week"),0,Clock.MAX/weekly) or not N.integer(data.get("period"),0,Clock.MAX/political): return false
	if not N.integer(data.get("revision"),1,LIMIT) or not Exchange.valid(data.get("market"),rules.regional.ids,factory,rules.regional.prices if factory==Exchange.Market else Exchange.Market.DEFAULT): return false
	_restoring_market = data.market.duplicate(true)
	week = int(data.week)
	period = int(data.period)
	drift = next(week,weekly)
	diplomacy = next(period,political)
	serial = int(data.serial)
	for war in wars.values():
		if not rules.actors.has_all([war.first,war.second]) or war.began>period: return false
		if (war.phase=="beginning")!=(war.began==period): return false
	if not Regions.valid(data.get("conditions"),rules.regional,period,political): return false
	conditions = data.conditions.duplicate(true)
	by_region = Regions.war_index(wars,rules.regional.geography)
	var used := {}
	power = rules.passive.duplicate()
	for id in rules.regional.passive:
		if not N.integer(data.powers.get(id),1,100): return false
		power[id] = int(data.powers[id])
	var index := 0
	for id in rules.ids:
		index += 1
		var spec: Dictionary = rules.actors[id]
		var row: Variant = data.rulers.get(id)
		if not N.integer(data.powers.get(id),1,100) or not valid_ruler(row,spec,serial) or used.has(int(row.id)): return false
		var initial: bool = row.id==index
		if not initial and (spec.immune or row.id<=rules.ids.size() or row.individual!=""): return false
		if initial and (row.individual!=spec.individual or spec.bonus!=0 and row.bonus!=spec.bonus): return false
		if not initial or spec.bonus==0:
			if row.bonus<rules.policy.bonus_low or row.bonus>rules.policy.bonus_high: return false
		used[int(row.id)] = true
		power[id] = int(data.powers[id])
		rulers[id] = row.merged({"id":int(row.id),"bonus":int(row.bonus)},true)
	revision = int(data.revision)
	return used.has(serial) or used.is_empty() and serial==0

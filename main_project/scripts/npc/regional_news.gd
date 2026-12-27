extends RefCounted
## Committed public facts only. The posting order is immutable. Later
## additions cannot displace a board's first eligible entry.
const Clock = preload("res://scripts/time/calendar.gd")
const Politics = preload("res://scripts/fact/politics.gd")
const Places = preload("res://scripts/world/talk_places.gd")
const N = Politics.N
const Regions = Politics.Regions
const START := {
	"plague":"{first:string:plain} is beset by the plague.",
	"famine":"Famine has struck {first:string:plain}.",
	"crime":"Lock your doors at night. There is a crime wave in {first:string:plain}.",
	"persecution":"{second:string:plain} has been declared guilty of heresy in {first:string:plain}.",
	"burnings":"Witches are being burned at the stake in {first:string:plain}."}
const END := {
	"plague":"The plague in {first:string:plain} is over.",
	"famine":"The famine in {first:string:plain} has ended.",
	"crime":"The crime wave in {first:string:plain} has ended.",
	"persecution":"The persecution of {second:string:plain} in {first:string:plain} has ended.",
	"burnings":"Witch burnings have ceased in {first:string:plain}."}
const TITLE := ["Lord","King","Queen","Duke","Duchess","Marquis","Marquise","Count","Countess","Baron","Baroness","Lord","Lady"]
var entries := []
var regional := {}
var next_ms := Clock.MAX
var revision := 0

# Called only on a completed daily publication, never on hydration.
func prices(rules: Dictionary, stamp: int, prior: Dictionary, current: Dictionary) -> void:
	var events := []
	for area in rules.regional.ids:
		if not rules.regional.price_news.has(area) or prior[area]==current[area]: continue
		events.append({"id":Regions.occurrence(area,"price",str(stamp)),"at":str(stamp),"kind":"price",
			"first":rules.regional.areas[area].province,"second":"",
			"detail":{"region":area,"from":prior[area],"phase":current[area]}})
	publish(prepare(events,rules))

static func prepare(events: Array, rules: Dictionary) -> Array:
	var result := []
	var life: int = rules.policy.minutes*60000
	for event in events:
		var areas := []
		var flagged := false
		var variant := 0
		if event.kind=="regional":
			var v: Dictionary = event.detail
			var rule: Dictionary = rules.regional.areas[v.region].rules[v.kind]
			if not rule.public or (not rule.phases and v.from!="inactive" and v.phase!="inactive"): continue
			areas = [v.region] if rule.audience.is_empty() else rule.audience.duplicate()
			variant = rule.variant
			flagged = rules.actors[event.first].flagged
		elif event.kind=="price":
			areas = [event.detail.region]
			flagged = rules.actors[event.first].flagged
		else:
			for id in [event.first,event.second]:
				if id=="": continue
				var spec: Dictionary = rules.actors[id]
				if spec.flagged: flagged = true
				if spec.region!="" and not areas.has(spec.region): areas.append(spec.region)
		if areas.is_empty(): continue
		var at := int(event.at)
		var expiry := str(at+life) if Clock.MAX-at>=life else ""
		result.append(event.merged({"regions":areas,"flagged":flagged,"until":expiry,"variant":variant}))
	return result

func publish(rows: Array) -> void:
	if rows.is_empty(): return
	revision += 1
	for row in rows:
		entries.append(row)
		if row.until!="": next_ms = mini(next_ms,int(row.until))
		for area in row.regions:
			if not regional.has(area): regional[area] = []
			regional[area].append(row)

func expire(now: int) -> void:
	if entries.is_empty() or next_ms>now: return
	var keep := entries.filter(func(row): return row.until=="" or int(row.until)>now)
	entries = []
	regional = {}
	next_ms = Clock.MAX
	revision += 1
	publish(keep)

func spoken(area: String, now: int) -> Dictionary:
	var pool := {}
	for row in regional.get(area,[]):
		if row.until!="" and int(row.until)<=now: continue
		pool["politics/"+row.id] = {"political":row.duplicate(true),"answer":"","common":row.flagged}
	return pool

## Resolve the actual DATA location, never the player's current visit.
func notice(defs: RefCounted, site: String, now: int, locale := "en") -> Dictionary:
	if not Places.Geo.valid_ref(site): return {"ok":false}
	var location := Places.geography(defs,site)
	if not location.has("region") or location.get("type",99)>2: return {"ok":false}
	for row in regional.get(location.region,[]):
		if row.until!="" and int(row.until)<=now: continue
		var prepared := wording(defs,row,true,locale)
		var text := preload("res://scripts/save/presentation.gd").text(defs,locale,"talk."+prepared.key,prepared.text,prepared.values,"hud")
		return {"ok":true,"site":site,"region":location.region,"id":row.id,"variant":row.variant,"text":text,"until":row.until}
	return {"ok":true,"site":site,"region":location.region,"id":""}

static func wording(defs: RefCounted, row: Dictionary, board: bool, locale: String) -> Dictionary:
	var data = preload("res://scripts/fact/catalog.gd")
	var first: Dictionary = data.read(defs,defs.content_ticket(),"subject",row.first)
	var values := {"first":first.name}
	var key := "politics."+str(row.kind)+(".notice" if board else ".spoken")
	var line := ""
	if row.kind=="price":
		key = "regional.price."+row.detail.phase+".0"+(".notice" if board else ".spoken")
		line = "Prices in {first:string:plain} have returned to normal." if row.detail.phase=="normal" else "Prices in {first:string:plain} are "+row.detail.phase+"."
	elif row.kind=="regional":
		var v: Dictionary = row.detail
		key = "regional."+v.kind+"."+v.phase+"."+str(int(row.variant))+(".notice" if board else ".spoken")
		if v.kind=="persecution": values.second = data.read(defs,defs.content_ticket(),"identity",v.subject).name
		if v.phase=="inactive": line = END[v.kind]
		elif v.phase=="ongoing": line = "The "+v.kind+" continues in {first:string:plain}."
		elif v.phase=="ending": line = "The "+v.kind+" in {first:string:plain} is abating."
		else: line = START[v.kind]
	elif row.kind=="succession":
		values.successor = row.detail.successor.name
		values.title = preload("res://scripts/save/presentation.gd").text(defs,locale,"talk.title."+str(first.title),TITLE[first.title],{},"hud")
		line = "{successor:string:plain} is the new {title:string:plain} of {first:string:plain}."
	else:
		values.second = data.read(defs,defs.content_ticket(),"subject",row.second).name
		if row.kind=="declaration":
			line = "{first:string:plain} is at war with {second:string:plain}. All visitors may be subject to search." if board else "It's just dreadful. {first:string:plain} and {second:string:plain} are at war!"
		else:
			line = "{first:string:plain} almost wiped out the {second:string:plain} army. {first:string:plain} has won the war!"
	return {"key":key,"text":line,"values":values}

static func valid(rows: Array, rules: Dictionary, standing: Dictionary, now: int) -> bool:
	var used := {}
	var prior := -1
	var high: int = int(standing.government.serial)
	var wars: Dictionary = standing.politics.wars
	# The notice can outlive manual peace. A still-live ID must resolve
	# to this exact declaration, even after it moves to ongoing.
	var by_id := {}
	for active in wars.values(): by_id[int(active.id)] = active
	var interval: int = rules.policy.period*Clock.DAY
	for row in rows:
		if not row is Dictionary or row.size()!=10 or not row.has_all(["kind","first","second","detail","at","id","regions","flagged","until","variant"]) or not row.get("id") is String or used.has(row.id) or not row.get("detail") is Dictionary: return false
		if not rules.actors.has(row.get("first")) or not row.get("at") is String or not row.at.is_valid_int() or str(int(row.at))!=row.at: return false
		var at := int(row.at)
		if at<prior or at<=0 or at>now or at%(Clock.DAY if row.kind=="price" else interval)!=0: return false
		prior = at
		var detail: Dictionary = row.detail
		if row.kind=="price":
			var area: Variant = detail.get("region")
			var bands := ["high","low","normal"]
			if not rules.regional.get("price_news",{}).has(area) or row.first!=rules.regional.areas[area].province or row.second!="": return false
			if detail.size()!=3 or detail.get("from") not in bands or detail.get("phase") not in bands or detail.phase==detail.from: return false
			var market: Dictionary = standing.government.market
			if market.is_empty() or row.id!=Regions.occurrence(area,"price",row.at): return false
			if at/Clock.DAY==market.day and Politics.Exchange.band(int(market.values[area]))!=detail.phase: return false
		elif row.kind=="regional":
			var area: Variant = detail.get("region")
			var kind: Variant = detail.get("kind")
			var region: Dictionary = rules.regional.areas.get(area,{})
			if region.is_empty() or not kind is String or not Regions.Policy.eligible(region,kind): return false
			if not detail.get("from") is String or not detail.get("phase") is String or not Regions.allowed(detail.from,detail.phase,kind): return false
			if row.first!=region.province or row.second!="" or row.id!=Regions.occurrence(area,kind,row.at): return false
			if detail!=Regions.fact(area,region,kind,detail.phase,row.at).merged({"from":detail.from}): return false
			if now/interval==at/interval:
				var live: Dictionary = standing.government.conditions.get(area,{}).get(kind,{})
				if live.get("phase","inactive")!=detail.phase or not live.is_empty() and live.id!=row.id: return false
		elif row.get("kind")=="succession":
			var spec: Dictionary = rules.actors[row.first]
			if row.get("second")!="" or spec.immune or detail.size()!=2 or not Politics.valid_ruler(detail.get("previous"),spec,high) or not Politics.valid_ruler(detail.get("successor"),spec,high): return false
			if detail.previous.id>=detail.successor.id or detail.successor.individual!="" or row.id!="succession-"+str(int(detail.successor.id)): return false
			if not N.equal_input(standing.government.rulers[row.first],detail.successor) and standing.government.rulers[row.first].id<=detail.successor.id: return false
		else:
			if row.get("kind") not in ["declaration","victory"] or not rules.actors.has(row.get("second")) or row.second==row.first or detail.size()!=1 or not N.integer(detail.get("war"),1,int(standing.politics.serial)): return false
			if row.id!=row.kind+"-"+str(int(detail.war)): return false
			var war: Dictionary = by_id.get(int(detail.war),{})
			if not war.is_empty():
				if row.kind!="declaration" or war.first!=row.first or war.second!=row.second or war.began!=at/interval: return false
				if (war.phase=="beginning")!=(now/interval==at/interval): return false
		var event := {"kind":row.kind,"first":row.first,"second":row.second,"at":row.at,"id":row.id,"detail":detail}
		if not N.equal_input(prepare([event],rules),[row]) or row.until!="" and int(row.until)<=now: return false
		used[row.id] = true
	return true

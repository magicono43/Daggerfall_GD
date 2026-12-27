extends RefCounted
## Committed public facts only. The posting order is immutable. Later
## additions cannot displace a board's first eligible entry.
const Clock = preload("res://scripts/time/calendar.gd")
const Politics = preload("res://scripts/fact/politics.gd")
const Places = preload("res://scripts/world/talk_places.gd")
const N = Politics.N
const TITLE := ["Lord","King","Queen","Duke","Duchess","Marquis","Marquise","Count","Countess","Baron","Baroness","Lord","Lady"]
var entries := []
var regional := {}
var next_ms := Clock.MAX
var revision := 0

static func prepare(events: Array, rules: Dictionary) -> Array:
	var result := []
	var life: int = rules.policy.minutes*60000
	for event in events:
		var areas := []
		var flagged := false
		for id in [event.first,event.second]:
			if id=="": continue
			var spec: Dictionary = rules.actors[id]
			if spec.flagged: flagged = true
			if spec.region!="" and not areas.has(spec.region): areas.append(spec.region)
		if areas.is_empty(): continue
		var at := int(event.at)
		var expiry := str(at+life) if Clock.MAX-at>=life else ""
		result.append(event.merged({"regions":areas,"flagged":flagged,"until":expiry,"variant":0}))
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
	if row.kind=="succession":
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
	var interval: int = rules.policy.period*Clock.DAY
	for row in rows:
		if not row is Dictionary or row.size()!=10 or not row.has_all(["kind","first","second","detail","at","id","regions","flagged","until","variant"]) or not row.get("id") is String or used.has(row.id) or not row.get("detail") is Dictionary: return false
		if not rules.actors.has(row.get("first")) or not row.get("at") is String or not row.at.is_valid_int() or str(int(row.at))!=row.at: return false
		var at := int(row.at)
		if at<prior or at<=0 or at>now or at%interval!=0: return false
		prior = at
		var detail: Dictionary = row.detail
		if row.get("kind")=="succession":
			var spec: Dictionary = rules.actors[row.first]
			if row.get("second")!="" or spec.immune or detail.size()!=2 or not Politics.valid_ruler(detail.get("previous"),spec,high) or not Politics.valid_ruler(detail.get("successor"),spec,high): return false
			if detail.previous.id>=detail.successor.id or detail.successor.individual!="" or row.id!="succession-"+str(int(detail.successor.id)): return false
			if not N.equal_input(standing.government.rulers[row.first],detail.successor) and standing.government.rulers[row.first].id<=detail.successor.id: return false
		else:
			if row.get("kind") not in ["declaration","victory"] or not rules.actors.has(row.get("second")) or row.second==row.first or detail.size()!=1 or not N.integer(detail.get("war"),1,int(standing.politics.serial)): return false
			if row.id!=row.kind+"-"+str(int(detail.war)): return false
			var war: Dictionary = wars.get(Politics.Update.Links.pair(row.first,row.second),{})
			if row.kind=="declaration" and now/interval==at/interval:
				if war.get("id")!=detail.war or war.first!=row.first or war.phase!="beginning": return false
			if row.kind=="victory" and war.get("id")==detail.war: return false
		var event := {"kind":row.kind,"first":row.first,"second":row.second,"at":row.at,"id":row.id,"detail":detail}
		if not N.equal_input(prepare([event],rules),[row]) or row.until!="" and int(row.until)<=now: return false
		used[row.id] = true
	return true

extends RefCounted
## Synchronous candidate inside political_update. Each area gets one vote.
const Policy = preload("res://scripts/fact/regional_policy.gd")
var batch: RefCounted
var state := {}
var wars := {}
var effects := {}
var counts := {"crime":0,"high":0,"low":0,"war":0,"famine":0}

static func war_index(active: Dictionary, geography: Dictionary) -> Dictionary:
	var index := {}
	var ordered: Array = active.values()
	ordered.sort_custom(func(a,b): return a.id<b.id)
	for war in ordered:
		for id in [war.first,war.second]:
			var region: String = geography[id]
			if not index.has(region): index[region] = {}
			index[region][str(int(war.id))] = war
	return index

static func occurrence(area: String, kind: String, at: String) -> String:
	return "regional/"+area+"/"+kind+"/"+at

static func allowed(from: String, to: String, kind: String) -> bool:
	if kind in ["plague","famine"]:
		return {"inactive":"beginning","beginning":"ongoing","ongoing":"ending","ending":"inactive"}.get(from)==to
	return (from=="inactive" and to=="active") or (from=="active" and to=="inactive")

static func fact(area: String, row: Dictionary, kind: String, phase: String, at: String) -> Dictionary:
	return {"region":area,"kind":kind,"phase":phase,"subject":Policy.subject(row,kind),
		"source":row.province,"at":at,"id":occurrence(area,kind,at)}

func adjust(id: String, amount: int) -> void:
	var before: int = batch.power[id]
	batch.power[id] = clampi(before+amount,1,100)
	effects[id] = effects.get(id,0)+batch.power[id]-before

func prolonged(kind: String, old: String, row: Dictionary, rule: Dictionary, allies: int) -> String:
	var bonus: int = batch.rulers[row.province].bonus
	if old=="ending": return "inactive"
	if old=="inactive":
		if not batch.roll(rule.start): return old
		if rule.guard and batch.roll(bonus+allies): return old
	if kind=="plague":
		adjust(row.temple,rule.temple)
		adjust(row.province,rule.province)
	if old=="inactive": return "beginning"
	if old=="beginning": return "ongoing"
	var odds: int = bonus/5+allies+batch.power[row.province]/5
	return "ending" if batch.roll(odds if rule.recovery<0 else rule.recovery) else old

func binary(kind: String, old: String, row: Dictionary, rule: Dictionary, roles: Dictionary) -> String:
	var target: String = row.temple
	var step: int = rule.get("temple",0)
	var strength: int = batch.power[target]
	if kind=="crime":
		target = row.province
		step = rule.province
		strength = (batch.power[roles.thieves]+batch.power[roles.brotherhood])/2
	elif kind=="burnings":
		target = row.coven
		step = rule.coven
		strength = batch.power[target]
	# DFU uses the pre-loss coven copy, but the current province.
	if old=="active" and kind!="persecution": adjust(target,step)
	var local: int = batch.power[row.province]
	var odds := (strength-local+5)/5
	if not batch.roll(odds if rule.chance<0 else rule.chance): return "inactive"
	if kind=="persecution" and rule.limit>0 and strength>=local*rule.limit: return "inactive"
	adjust(target,step)
	return "active"

func settle(candidate: RefCounted, previous: Dictionary, bands: Dictionary) -> void:
	batch = candidate
	var policy: Dictionary = batch.rules.regional
	wars = war_index(batch.links.wars,policy.geography)
	for area in policy.ids:
		var row: Dictionary = policy.areas[area]
		var allies: int = batch.total(row.province,"allies")/10
		var active := {}
		for kind in Policy.KINDS:
			if not Policy.eligible(row,kind): continue
			var rule: Dictionary = row.rules[kind]
			var prior: Dictionary = previous.get(area,{}).get(kind,{})
			var old: String = prior.get("phase","inactive")
			var phase := prolonged(kind,old,row,rule,allies) if kind in ["plague","famine"] else binary(kind,old,row,rule,policy.roles)
			if phase==old:
				if not prior.is_empty(): active[kind] = prior
				continue
			var entry := fact(area,row,kind,phase,str(batch.instant))
			if phase!="inactive": active[kind] = entry
			batch.events.append({"kind":"regional","first":row.province,"second":"","at":entry.at,"id":entry.id,
				"detail":entry.merged({"from":old})})
		if not active.is_empty(): state[area] = active
		if active.has("crime"): counts.crime += 1
		if active.has("famine"): counts.famine += 1
		if wars.has(area): counts.war += 1
		if bands.get(area) in ["high","low"]: counts[bands[area]] += 1
	feedback(policy.roles,policy.feedback)

func feedback(roles: Dictionary, policy: Dictionary) -> void:
	for role in ["thieves","brotherhood"]:
		if counts.crime: adjust(roles[role],counts.crime*policy[role])
	for kind in ["high","low","famine","war"]:
		if counts[kind]>=policy.threshold: adjust(roles.merchant,policy[kind])

static func valid(data: Variant, policy: Dictionary, period: int, interval: int) -> bool:
	if not data is Dictionary: return false
	for area in data:
		if not policy.areas.has(area) or not data[area] is Dictionary or data[area].is_empty(): return false
		var row: Dictionary = policy.areas[area]
		for kind in data[area]:
			var v: Variant = data[area][kind]
			if not Policy.eligible(row,kind) or not v is Dictionary or v.get("phase") not in Policy.phases(kind): return false
			if not v.get("at") is String or not v.at.is_valid_int(): return false
			var at := int(v.at)
			if at<=0 or str(at)!=v.at or at%interval!=0 or at/interval>period: return false
			if v.phase in ["beginning","ending"] and at/interval!=period: return false
			if v!=fact(area,row,kind,v.phase,v.at): return false
	return true

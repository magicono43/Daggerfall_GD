extends RefCounted
## Private, synchronous candidate. No observer calls between the first draw
## and adoption. The owner also stages the PCG branch and NPC publication.
const Clock = preload("res://scripts/time/calendar.gd")
const Map = preload("res://scripts/rule/random_mapping.gd")
const Names = preload("res://scripts/data/name_banks.gd")
const Links = preload("res://scripts/fact/relationships.gd")
var links: RefCounted
var rules: Dictionary
var policy: Dictionary
var power := {}
var rulers := {}
var serial := 0
var banks := {}
var random: RefCounted
var valid := true
var events := []
var changes := []
var deltas := {}
var edges := 0
var instant := 0

func _init(graph: RefCounted, source: RefCounted, parts: Dictionary) -> void:
	links = graph
	rules = graph.rules.simulation
	policy = rules.policy
	random = source
	banks = parts

func roll(percent: int) -> bool:
	var draw := Map.percentile(percent,random)
	if not draw.ok: valid = false
	return draw.get("success",false)

func pick(size: int) -> int:
	var result: Dictionary = random.bounded(size)
	if not result.get("ok",false): valid = false
	return result.get("value",0)

func assign(id: String, initial: bool) -> Dictionary:
	var spec: Dictionary = rules.actors[id]
	var bonus: int = spec.bonus if initial else 0
	if bonus==0: bonus = policy.bonus_low+pick(policy.bonus_high-policy.bonus_low+1)
	var person: String = spec.individual if initial else ""
	var name: String = spec.fixed if person!="" else Names.compose(random,spec.bank,banks[spec.bank],(spec.title+1)%2,"ruler")
	if name.strip_edges()=="" or serial>=9007199254740991: valid = false
	serial += 1
	return {"id":serial,"individual":person,"name":name,"bonus":bonus}

func initialize() -> bool:
	for id in rules.ids:
		power[id] = rules.actors[id].power
		rulers[id] = assign(id,true)
	return valid

func total(id: String, side: String) -> int:
	var sum := 0
	var seen := {}
	for slot in links.slots(id)[side]:
		if slot.is_empty() or seen.has(slot[0]): continue
		seen[slot[0]] = true
		edges += 1
		sum += power.get(slot[0],0)
	return sum

static func chance(parent: int, allies: int, enemies: int, bonus: int, divisor: int) -> int:
	return clampi(parent/divisor+allies/divisor+bonus-enemies/divisor,0,100)

func weekly() -> void:
	# All powers, including parents, are from the same pre-pass view.
	var next := power.duplicate()
	for id in rules.ids:
		var parent: int = power.get(links.graph[id].parent,0)
		var odds := chance(parent,total(id,"allies"),total(id,"enemies"),rulers[id].bonus,policy.power_divisor)
		var step: int = policy.power_step if roll(odds) else -policy.power_step
		next[id] = clampi(power[id]+step,1,100)
		deltas[id] = next[id]-power[id]
	power = next

func score(a: String,b: String) -> int:
	var common: Dictionary = links.common(a,b)
	return (power[a]/5+rulers[a].bonus+(common.allies+common.enemies)*policy.common)/5

func transition(a: String,b: String,action: String,cause := "simulation") -> Dictionary:
	var result: Dictionary = links.transition({"first":a,"second":b,"action":action,
		"cause":cause,"revision":links.revision,"session":"calendar"},instant/(policy.period*Clock.DAY))
	if not result.ok: valid = false
	elif result.changed: changes.append(result)
	return result

func expire() -> void:
	# Expire reciprocal simulation sources once. Authored and war bits
	# have their own authority. Adjacent province rivalries are protected.
	for a in rules.ids:
		for side in ["allies","enemies"]:
			for slot in links.slots(a)[side]:
				if slot.is_empty() or not (slot[1]&Links.SIMULATED): continue
				var b: String = slot[0]
				if a>=b or not rulers.has(b): continue
				if side=="enemies" and links.border(a,b): continue
				var odds := score(a,b)
				if roll(30-odds if side=="allies" else odds):
					transition(a,b,"end_alliance" if side=="allies" else "end_rivalry","expiry")

func capacity(id: String,side: String) -> bool:
	var slots: Array = links.slots(id)[side]
	var limit: int = links.graph[id].capacity
	if slots.size()<limit: return true
	for i in limit:
		if slots[i].is_empty(): return true
	return false

func related(a: String,b: String) -> bool:
	while a!="":
		if a==b: return true
		a = links.graph[a].parent
	return false

func propose(a: String,side: String) -> void:
	if not capacity(a,side) or rules.ids.size()<2: return
	# One uniform candidate, no rejection loop or materialized pair matrix.
	var b: String = rules.ids[pick(rules.ids.size())]
	if a==b or not capacity(b,side) or related(a,b) or related(b,a): return
	var shared: bool = rules.actors[a].root==rules.actors[b].root
	if shared and side=="allies": return
	for kind in ["allies","enemies"]:
		if Links.source(links.slots(a)[kind],b,7) or Links.source(links.slots(b)[kind],a,7): return
		var opposite := "allies" if kind=="enemies" else "enemies"
		for slot in links.slots(a)[kind]:
			if not slot.is_empty() and Links.source(links.slots(slot[0])[opposite],b,7): return
	var base := score(a,b)
	if side=="allies":
		if roll(policy.alliance+base): transition(a,b,"ally")
	elif roll(policy.rivalry-base-(10 if shared else 0)): transition(a,b,"rival")

func announce(kind: String,a: String,b: String,detail: Dictionary) -> void:
	var key := kind+"-"+str(detail.get("war",detail.get("successor",{}).get("id",0)))
	events.append({"id":key,"kind":kind,"first":a,"second":b,"at":str(instant),"detail":detail})

func declare() -> void:
	var visited := {}
	for a in rules.ids:
		if links.graph[a].province=="": continue
		for slot in links.slots(a).enemies:
			if slot.is_empty(): continue
			var b: String = slot[0]
			var key := Links.pair(a,b)
			if not rulers.has(b) or links.wars.has(key) or visited.has(key) or not links.border(a,b): continue
			if Links.source(links.slots(b).allies,a,7) or Links.source(links.slots(a).allies,b,7): continue
			if not Links.source(links.slots(b).enemies,a,7) and not capacity(b,"enemies"): continue
			visited[key] = true
			if roll(policy.declare):
				var out := transition(a,b,"declare")
				if out.ok: announce("declaration",a,b,{"war":out.war.id})

static func winner(first: int,second: int,margin: int) -> int:
	if first>second*margin: return 1
	if second>first*margin: return 2
	return 0

func advance_war(war: Dictionary) -> void:
	var a: String = war.first
	var b: String = war.second
	if war.phase=="beginning":
		links.wars[Links.pair(a,b)] = war.merged({"phase":"ongoing"},true)
		links.revision += 1
		changes.append({"action":"ongoing","first":a,"second":b,"war":links.wars[Links.pair(a,b)],"revision":links.revision})
		return
	if not roll(policy.battle): return
	var left: int = power[a]+total(a,"allies")/policy.ally_divisor
	var right: int = power[b]+total(b,"allies")/policy.ally_divisor
	var x := 1+pick(maxi(1,right/policy.loss_divisor))
	var y := 1+pick(maxi(1,left/policy.loss_divisor))
	power[a] = maxi(1,power[a]-x)
	power[b] = maxi(1,power[b]-y)
	var won := winner(maxi(0,left-x),maxi(0,right-y),policy.margin)
	changes.append({"action":"battle","first":a,"second":b,"losses":[x,y],"strengths":[left,right],"war":war})
	if won==0: return
	if transition(a,b,"peace",policy.peace).ok:
		announce("victory",a if won==1 else b,b if won==1 else a,{"war":war.id})

func diplomacy() -> void:
	var existing: Array = links.wars.values()
	existing.sort_custom(func(a,b):return a.id<b.id)
	expire()
	for id in rules.ids:
		propose(id,"allies")
		propose(id,"enemies")
	declare()
	for id in rules.ids:
		if rules.actors[id].immune: continue
		var previous: Dictionary = rulers[id]
		if roll(policy.replacement-previous.bonus/policy.bonus_divisor):
			rulers[id] = assign(id,false)
			announce("succession",id,"",{"previous":previous,"successor":rulers[id]})
	for war in existing: advance_war(war)

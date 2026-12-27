extends RefCounted
## Each occupied slot is [stable target, source bits]. Only changed endpoint
## rows are live overrides. A removed authored link leaves its position empty.
const AUTHORED := 1
const SIMULATED := 2
const WAR := 4
const Routes = preload("res://scripts/fact/propagation.gd")
const Borders = preload("res://scripts/world/province_borders.gd")
const N = Routes.Numbers
var rules := {}
var graph := {}
var rows := {}
var wars := {}
var serial := 0
var revision := 1
var _defs: WeakRef
var _ticket := -1

func prepare(defs: RefCounted, ticket: int, endpoints: Variant = null) -> bool:
	var read: Dictionary = defs.point_query("faction-quest.inputs",{"ticket":ticket,
		"fact":"politics" if endpoints==null else "relationship-defaults","key":endpoints})
	if not read.get("ok",false): return false
	rules = read.rules
	graph = rules.graph
	_defs = weakref(defs)
	_ticket = ticket
	return true

## Transition always detaches the two affected rows. Preserve that property
## for war progression too, so a discarded batch never touches live state.
func stage() -> RefCounted:
	var copy: RefCounted = get_script().new()
	copy.rules = rules
	copy.graph = graph
	copy._defs = _defs
	copy._ticket = _ticket
	copy.rows = rows.duplicate()
	copy.wars = wars.duplicate()
	copy.serial = serial
	copy.revision = revision
	return copy

func adopt(copy: RefCounted) -> void:
	rows = copy.rows
	wars = copy.wars
	revision = copy.revision
	serial = copy.serial

func slots(id: String) -> Dictionary:
	return rows.get(id,graph[id].slots)

func targets(id: String, side: String) -> Array:
	var result := []
	for slot in slots(id)[side]:
		if not slot.is_empty(): result.append(slot[0])
	return result

func common(first: String, second: String) -> Dictionary:
	if not graph.has_all([first,second]): return {"ok":false}
	var result := {"ok":true,"revision":revision}
	for side in Routes.SIDES:
		var shared := {}
		var other := {}
		for key in targets(second,side): other[key] = true
		for key in targets(first,side):
			if other.has(key): shared[key] = true
		result[side] = shared.size()
	return result

static func pair(a: String,b: String) -> String:
	# Stable paths/IDs contain no vertical bars.
	return a+"|"+b if a<b else b+"|"+a

func border(a: String,b: String) -> bool:
	if graph[a].province=="" or graph[b].province=="": return false
	return Borders.adjacent(_defs.get_ref(),_ticket,graph[a].province,graph[b].province).get("adjacent",false)

func inspect(a: String, b: String) -> Dictionary:
	if not graph.has_all([a,b]): return {"ok":false}
	return {"ok":true,"revision":revision,"capacity":graph[a].capacity,"slots":slots(a).duplicate(true),
		"ally":targets(a,"allies").has(b),"enemy":targets(a,"enemies").has(b),
		"war":wars.get(pair(a,b),{}).duplicate()}

static func source(list: Array, target: String, bits: int) -> bool:
	for slot in list:
		if not slot.is_empty() and slot[0]==target and (int(slot[1])&bits)!=0: return true
	return false

static func insert(list: Array, target: String, bit: int, limit: int) -> bool:
	for slot in list:
		if not slot.is_empty() and slot[0]==target:
			slot[1] = int(slot[1])|bit
			return true
	for i in mini(limit,list.size()):
		if list[i].is_empty():
			list[i] = [target,bit]
			return true
	if list.size()>=limit: return false
	list.append([target,bit])
	return true

static func remove(list: Array, target: String, bits: int) -> void:
	for i in list.size():
		var slot: Array = list[i]
		if slot.is_empty() or slot[0]!=target: continue
		slot[1] = int(slot[1]) & ~bits
		if slot[1]==0: list[i] = []
	while list.size()>3 and list.back().is_empty(): list.pop_back()

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

func transition(p: Dictionary, period := 0) -> Dictionary:
	if not p.get("revision") is int or p.revision!=revision: return fail("Stale relationship revision.")
	if p.size()!=6 or not p.get("first") is String or not p.get("second") is String or not p.get("action") is String or not p.get("cause") is String: return fail("Malformed relationship request.")
	var a: String = p.first
	var b: String = p.second
	if a==b or not graph.has_all([a,b]): return fail("Distinct known endpoints required.")
	var key := pair(a,b)
	var old: Dictionary = wars.get(key,{})
	var war := old
	var side := "allies" if p.action in ["ally","end_alliance"] else "enemies"
	var opposite := "allies" if side=="enemies" else "enemies"
	var add := 0
	var clear := 0
	match p.action:
		"ally","rival":
			if p.cause!="simulation": return fail("Simulation authority required.")
			if not (source(slots(a)[side],b,AUTHORED|SIMULATED) and source(slots(b)[side],a,AUTHORED|SIMULATED)): add = SIMULATED
		"end_alliance","end_rivalry":
			if p.cause not in ["expiry","authored_expiry"]: return fail("Expiry source required.")
			clear = SIMULATED if p.cause=="expiry" else AUTHORED
		"declare":
			if p.cause!="simulation": return fail("Simulation authority required.")
			if old.is_empty():
				if not border(a,b) or not source(slots(a).enemies,b,AUTHORED|SIMULATED): return fail("Bordering rival provinces required.")
				if serial>=9007199254740991: return fail("War IDs exhausted.")
				war = {"id":serial+1,"first":a,"second":b,"phase":"beginning","began":period}
				add = WAR
		"peace":
			if p.cause not in ["native","dfu"]: return fail("Peace policy required.")
			if not old.is_empty():
				war = {}
				clear = WAR if p.cause=="native" else WAR|AUTHORED|SIMULATED
		_: return fail("Unknown transition.")
	var staged := {}
	for id in [a,b]:
		var target: String = b if id==a else a
		var row := slots(id).duplicate(true)
		if add!=0:
			if source(row[opposite],target,7): return fail("Contradictory relationship.")
			if not insert(row[side],target,add,graph[id].capacity): return fail("No reciprocal capacity.")
		elif clear!=0 and (clear!=AUTHORED or id==a):
			remove(row[side],target,clear)
		if row!=slots(id): staged[id] = row
	if staged.is_empty() and war==old: return {"ok":true,"changed":false,"revision":revision}
	for id in staged:
		if staged[id]==graph[id].slots: rows.erase(id)
		else: rows[id] = staged[id]
	if war!=old:
		if war.is_empty(): wars.erase(key)
		else:
			wars[key] = war
			serial = war.id
	revision += 1
	return {"ok":true,"changed":true,"revision":revision,"first":a,"second":b,"action":p.action,"cause":p.cause,
		"war":(old if war.is_empty() else war).duplicate()}

func capture() -> Dictionary:
	return {"policy":"directional-v1","baseline":rules.baseline,"rows":rows.duplicate(true),
		"count":rows.size(),"wars":wars.duplicate(true),"serial":serial,"revision":revision}

func validate_candidate(defs: RefCounted, data: Variant) -> bool:
	if not data is Dictionary or not data.get("rows") is Dictionary: return false
	# Preflight runs more than once. Unchanged directional defaults are
	# attested by the publication fingerprint, no catalog copy required.
	return prepare(defs,defs.content_ticket(),data.rows.keys()) and restore(data)

# Used only on a disposable candidate. Verify shapes before any reciprocal reads.
func restore(data: Variant) -> bool:
	if not data is Dictionary or data.size()!=7 or data.get("policy")!="directional-v1" or not data.get("rows") is Dictionary or not data.get("wars") is Dictionary: return false
	if data.get("baseline")!=rules.baseline or data.get("count")!=data.rows.size(): return false
	if not N.integer(data.get("serial"),0,9007199254740991) or not N.integer(data.get("revision"),1,9007199254740991) or data.revision<=data.serial: return false
	serial = int(data.serial)
	revision = int(data.revision)
	var used := {}
	for key in data.wars:
		var war: Variant = data.wars[key]
		if not war is Dictionary or war.size()!=5 or not N.integer(war.get("began"),0,9007199254740991) or not N.integer(war.get("id"),1,serial) or used.has(int(war.id)) or war.get("phase") not in ["beginning","ongoing"]: return false
		if not data.rows.has_all([war.get("first"),war.get("second")]) or not graph.has_all([war.first,war.second]) or key!=pair(war.first,war.second) or not border(war.first,war.second): return false
		used[int(war.id)] = true
		wars[key] = {"id":int(war.id),"first":war.first,"second":war.second,"phase":war.phase,"began":int(war.began)}
	for id in data.rows:
		var row: Variant = data.rows[id]
		if not graph.has(id) or not row is Dictionary or row.size()!=2: return false
		rows[id] = row.duplicate(true)
		for side in Routes.SIDES:
			var list: Variant = rows[id].get(side)
			var limit: int = graph[id].capacity
			if not list is Array or list.size()<3 or list.size()>maxi(3,limit): return false
			var dynamic := {}
			for i in list.size():
				var slot: Variant = list[i]
				if not slot is Array: return false
				if slot.is_empty(): continue
				if i>=limit or slot.size()!=2 or not slot[0] is String or slot[0]==id or not N.integer(slot[1],1,7): return false
				slot[1] = int(slot[1])
				if slot[1]&AUTHORED:
					var baseline: Array = graph[id].slots[side]
					if i>=baseline.size() or baseline[i]!=[slot[0],AUTHORED]: return false
				if slot[1]&(WAR|SIMULATED):
					if dynamic.has(slot[0]) or not data.rows.has(slot[0]): return false
					dynamic[slot[0]] = true
				if slot[1]&WAR and (side!="enemies" or not wars.has(pair(id,slot[0]))): return false
	for id in rows:
		for side in Routes.SIDES:
			for slot in rows[id][side]:
				if slot.is_empty() or slot[1]==AUTHORED: continue
				var target: String = slot[0]
				if source(rows[id]["enemies" if side=="allies" else "allies"],target,7): return false
				if slot[1]&SIMULATED and not source(slots(target)[side],id,SIMULATED): return false
	for war in wars.values():
		if not source(slots(war.first).enemies,war.second,WAR) or not source(slots(war.second).enemies,war.first,WAR): return false
	return true

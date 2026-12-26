extends RefCounted
## One undirected pair per shared political border. See faction_quest/PROVENANCE.md.
const KEY := "packs/dfu#province-borders"
const Geo = preload("res://scripts/data/geography_inputs.gd")
const STOCK := [
	[0,43],[0,44],[0,46],[0,20],[0,55],[0,47],[0,48],[0,1],[0,54],[0,11],[0,56],
	[1,48],[1,54],[1,11],[1,53],[1,52],[1,51],[1,49],[1,22],[1,9],
	[5,21],[5,39],[5,38],[5,16],[5,37],[5,36],[5,9],[9,36],[9,35],[9,34],
	[9,33],[9,23],[9,50],[9,22],[11,54],[15,23],[15,52],[15,57],[15,50],
	[16,38],[16,37],[16,35],[16,34],[16,33],[16,26],[16,23],[16,57],
	[17,19],[17,58],[17,18],[17,42],[17,60],[18,58],[18,59],[18,32],[18,60],
	[19,58],[20,46],[20,55],[20,47],[20,61],[21,42],[21,41],[21,39],
	[22,49],[22,51],[22,50],[23,57],[23,26],[23,33],[23,52],[23,50],
	[26,33],[32,59],[32,60],[32,40],[33,34],[34,35],[35,36],[35,37],
	[36,37],[38,40],[38,39],[39,41],[39,40],[40,60],[40,41],[41,42],
	[41,60],[42,60],[43,44],[44,45],[44,46],[45,46],[47,55],[47,48],
	[47,61],[48,61],[49,51],[50,51],[50,52],[51,52],[52,57],[58,59]]
var neighbors := {}
var regions := {}

static func baseline() -> Dictionary:
	var pairs := []
	for pair in STOCK:
		pairs.append(["packs/classic#region-%02d"%pair[0],"packs/classic#region-%02d"%pair[1]])
	return {"pairs":pairs}

func build(data: Dictionary) -> String:
	if data.size()!=1 or not data.get("pairs") is Array: return "Expected border pairs."
	for pair in data.pairs:
		if not pair is Array or pair.size()!=2: return "Expected two regions."
		for id in pair:
			if not id is String or not Geo.valid_ref(id): return "Expected stable region key."
			if not neighbors.has(id): neighbors[id] = {}
		if pair[0]==pair[1] or neighbors[pair[0]].has(pair[1]): return "Duplicate or self border."
		neighbors[pair[0]][pair[1]] = true
		neighbors[pair[1]][pair[0]] = true
	return ""

func query(pair: Variant) -> Dictionary:
	if not pair is Array or pair.size()!=2 or not regions.has_all(pair): return {"ok":false}
	return {"ok":true,"adjacent":neighbors.get(pair[0],{}).has(pair[1])}

static func adjacent(defs: RefCounted, ticket: int, first: String, second: String) -> Dictionary:
	return defs.point_query("faction-quest.inputs",{"ticket":ticket,"fact":"border","key":[first,second]})

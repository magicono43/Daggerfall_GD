extends RefCounted
## DFU 1.1.1 Game/Guilds, MIT. -1 admits nonmembers. Missing gates
## do not authorize a service even when a numeric role has a label.
const N = preload("res://scripts/data/actor_input_formats.gd")
const ID = preload("res://scripts/mod/package_library.gd")
const Skills = preload("res://scripts/data/actor_baseline.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const TRAIN := {
	"fighters":"archery axe blunt-weapon critical-strike giantish jumping long-blade orcish running short-blade swimming",
	"mages":"alteration daedric destruction dragonish harpy illusion impish mysticism orcish restoration spriggan thaumaturgy",
	"thieves":"backstabbing blunt-weapon climbing dodging jumping lockpicking pickpocket short-blade stealth streetwise swimming",
	"dark-brotherhood":"archery backstabbing climbing critical-strike daedric destruction dodging running short-blade stealth streetwise swimming",
	"akatosh":"alteration archery daedric destruction dragonish long-blade running stealth swimming",
	"arkay":"axe backstabbing climbing critical-strike daedric destruction medical restoration short-blade",
	"dibella":"daedric etiquette harpy illusion lockpicking long-blade nymph orcish restoration streetwise",
	"julianos":"alteration critical-strike daedric impish lockpicking mercantile mysticism short-blade thaumaturgy",
	"kynareth":"archery climbing daedric destruction dodging dragonish harpy illusion jumping running stealth",
	"mara":"archery critical-strike daedric etiquette harpy illusion medical nymph restoration streetwise",
	"stendarr":"axe blunt-weapon critical-strike daedric dodging medical orcish restoration spriggan",
	"zenithar":"blunt-weapon centaurian daedric etiquette giantish harpy mercantile orcish pickpocket spriggan streetwise thaumaturgy"
}
const GATES := {
	"none":{},
	"fighters":{"training":0,"repairs":0,"identify":-1,"mage-spells":-1,"donate":-1,"cure":-1},
	"mages":{"training":0,"identify":-1,"mage-spells":-1,"make":0,"items":3,"souls":4,"enchant":5,"summon":6,"teleport":8},
	"thieves":{"training":0,"sell":2,"spy":4},
	"dark-brotherhood":{"training":0,"potions":1,"mix":3,"souls":5,"spy":7},
	"order":{"armor":0,"house":9},
	"akatosh":{"potions":4,"mix":5,"summon":7},
	"arkay":{"potions":1,"mix":4,"souls":4,"summon":7},
	"dibella":{"potions":1,"mix":5,"summon":7},
	"julianos":{"items":3,"enchant":5,"summon":6},
	"kynareth":{"spells":3,"make":6,"summon":7},
	"mara":{"potions":2,"mix":5,"summon":7},
	"stendarr":{"potions":2,"mix":5,"summon":7},
	"zenithar":{"potions":1,"mix":6,"summon":8}
}
const MATERIALS := ["iron","steel","silver","elven","dwarven","mithril","adamantium","ebony","orcish","daedric"]
const PIECES := ["dfu-item-102","dfu-item-103","dfu-item-104","dfu-item-105","dfu-item-106","dfu-item-107","dfu-item-108"]
const FIELDS := ["base","gates","overrides","routes","trainer","member","public","maximum","entry","rest","refill","repair","gold","partners","limit","pieces","materials","rooms","ship","adjust_authored"]
const SERVICES := ["quests","training","mage-spells","spells","make","teleport","items","enchant","summon","identify","repairs","donate","cure","sell","spy","souls","potions","mix","armor","house"]

static func unique(rows: Variant, allowed: Array) -> bool:
	if not rows is Array: return false
	var seen := {}
	for v in rows:
		if v not in allowed or seen.has(v): return false
		seen[v] = true
	return true

static func check(b: Variant,last: int) -> String:
	if not b is Dictionary or not b.keys().all(func(k):return k in FIELDS) or not GATES.has(b.get("base","none")): return "Unknown benefit policy."
	var base: String = b.get("base","none")
	for field in ["gates","overrides","routes"]:
		if not b.get(field,{}) is Dictionary: return "Expected service table."
	var registrations := {}
	for role in b.get("routes",{}):
		var row: Variant = b.routes[role]
		if not ID.valid_id(role) or not row is Array or row.size()!=5 or not ID.valid_id(row[0]) or not row[1] is String or row[1].strip_edges()=="" or not row[2] is String or row[2].length()!=1 or row[2] not in "ABCDFGHIKLMNOPQRSUVWXYZ" or not N.integer(row[3],-1,last) or not N.integer(row[4],-1,last): return "Expected role, service, caption, shortcut, gate and discovery."
		if row[0] in ["armor","house"] and (base!="order" or row[3]<0): return "Member order policy required."
		if row[0]=="other" or (registrations.has(row[0]) and registrations[row[0]]!=row[3]): return "Conflicting service registration."
		registrations[row[0]] = row[3]
	for field in ["gates","overrides"]:
		for key in b.get(field,{}):
			if (key not in SERVICES and not registrations.has(key)) or not N.integer(b[field][key],0 if key in ["armor","house"] else -1,last) or (key in ["armor","house"] and base!="order"): return "Invalid service rank."
	for key in ["member","public","maximum","entry","rest","refill","repair","gold","rooms","ship"]:
		if not b.has(key): continue
		var high := 1000000 if key in ["member","public"] else (100 if key=="maximum" else (10 if key in ["repair","gold"] else last))
		if not N.integer(b[key],0,high): return "Invalid benefit threshold or price."
	for key in ["repair","gold"]:
		if last*int(b.get(key,10 if base=="fighters" else 0))>100: return "Rank adjustment exceeds 100 percent."
	if base=="order":
		var materials: Variant = b.get("materials",MATERIALS)
		if not materials is Array or materials.size()!=last+1 or not materials.all(func(k):return k in MATERIALS): return "One valid armor material per rank required."
		if not unique(b.get("pieces",PIECES),PIECES) or b.get("pieces",PIECES).is_empty(): return "Invalid armor pool."
	elif b.has("pieces") or b.has("materials") or b.has("rooms") or b.has("ship"): return "Order benefits require order policy."
	if not unique(b.get("trainer",[]),Skills.SKILLS) or not b.get("adjust_authored",false) is bool: return "Invalid training or gold policy."
	var partners: Variant = b.get("partners",[])
	if not partners is Array or not N.integer(b.get("limit",1),1,partners.size()+1) or (not partners.is_empty() and not b.has("limit")): return "Specify ordered sources and stacking limit."
	var seen := {}
	for id in partners:
		if not Geo.valid_ref(id) or seen.has(id): return "Invalid or duplicate partner."
		seen[id] = true
	return ""

static func prepare(b: Dictionary, region: String) -> Dictionary:
	var base: String = b.get("base","none")
	var gates := {"quests":-1}
	if base in TRAIN and base not in ["fighters","mages","thieves","dark-brotherhood"]:
		gates.merge({"training":-1,"donate":-1,"cure":-1})
	gates.merge(GATES[base],true)
	for field in ["gates","overrides"]:
		for key in b.get(field,{}):
			if key in SERVICES: gates[key] = int(b[field][key])
	var routes: Dictionary = b.get("routes",{}).duplicate(true)
	for row: Array in routes.values():
		# Route gates are the declared fallback for an authored role.
		for field in ["gates","overrides"]:
			if b.get(field,{}).has(row[0]): row[3] = int(b[field][row[0]])
	var result := {"base":base,"gates":gates,"routes":routes,"trainer":b.get("trainer",Array(TRAIN[base].split(" ")) if TRAIN.has(base) else []),
		"partners":b.get("partners",[]),"adjust_authored":b.get("adjust_authored",false),"region":region}
	var defaults := {"entry":6 if base in ["fighters","mages"] else (0 if base in ["thieves","dark-brotherhood"] else -1),
		"rest":0 if base=="fighters" else -1,"refill":0 if base=="mages" else -1,"member":100,"public":400,"maximum":50,
		"repair":10 if base=="fighters" else 0,"gold":10 if base=="fighters" else 0,"limit":1,"rooms":4,"ship":6}
	for key in defaults: result[key] = int(b.get(key,defaults[key]))
	if base=="order":
		result.pieces = b.get("pieces",PIECES)
		result.materials = b.get("materials",MATERIALS)
	return result

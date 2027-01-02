extends RefCounted
## NPC-018/019. The first two columns are Commoners, then Merchants.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const TAVERN := ["room","talk","food","goodbye"]
const DEFAULTS := {
	"tavern_order":TAVERN,"tavern_keys":{"room":"R","talk":"T","food":"F","goodbye":"G"},
	"pause":true,"return_menu":false,"allowance":1,"practice":1,"cadence":1,
	"hard":-20,"bands":[0,10,30],"duration":86400000,"mark":35,
	"polite":[-10,5,10,15,-15],"blunt":[10,5,-10,-15,15],
	"groups":[0,0,1,2,3,4,1,1,1,1,1,1],
	"questions":[5,0,0,0,5,0,0,0],
	"knowledge":[5,7,0,0,4, 1,2,-2,3,7, -3,0,7,2,4, 4,3,-2,-4,-3,
		0,3,5,2,0, -4,-3,-6,-3,4, -7,-5,7,0,1, -1,1,6,4,2],
	"local_news":true,"same_building":true,"spymaster":true,"related":true,
	"quest_weight":50,"ambient_weight":1,"suppress":75,
	"topics":{},"regional":"uniform","categories":["general","place","person","work"],
	"work_roles":[0,1,3],"work_odds":25,"castle_odds":25,"work_refresh":"visit",
	"referral":"uniform","work_picker":false,"work_retry":true
}

static func merge(base: Dictionary, delta: Dictionary, fields: Array) -> Dictionary:
	var value := base.merged(delta,true)
	fields.erase("talk")
	for key: String in delta:
		if key=="topics" and delta[key] is Dictionary:
			value.topics = base.get("topics",{}).merged(delta.topics,true)
			for id: String in delta.topics:
				fields.append("talk.topics."+id)
				if delta.topics[id]==null: value.topics.erase(id)
		else: fields.append("talk."+key)
	return value

static func validate(v: Variant) -> String:
	if not v is Dictionary: return "Talk policy expected."
	for key in v:
		if not DEFAULTS.has(key): return "Unsupported Talk policy "+key
		var x: Variant = v[key]
		if DEFAULTS[key] is bool:
			if not x is bool: return "Expected boolean Talk "+key
		elif key=="tavern_order":
			if not x is Array or x.size()!=TAVERN.size(): return "Expected four tavern actions."
			for id in TAVERN:
				if x.count(id)!=1: return "Missing or repeated tavern action "+id
		elif key=="tavern_keys":
			if not x is Dictionary or x.size()!=TAVERN.size(): return "Expected four tavern shortcuts."
			for id in TAVERN:
				var letter: Variant = x.get(id)
				if not letter is String or letter.length()!=1 or letter<"A" or letter>"Z" or x.values().count(letter)!=1:
					return "Invalid or repeated tavern shortcut for "+id
		elif key=="work_roles":
			if not x is Array or not x.all(func(i):return N.integer(i,0,10) and x.count(i)==1): return "Invalid work role."
		elif key in ["work_odds","castle_odds"]:
			if not N.integer(x,0,100): return "Invalid work probability."
		elif key=="referral":
			if x not in ["uniform","first"]: return "Invalid referral policy."
		elif key=="work_refresh":
			if x not in ["visit","daily"]: return "Invalid refresh boundary."
		elif key=="categories":
			if not x is Array or x.is_empty(): return "Missing Talk categories."
			for id in x:
				if id not in DEFAULTS.categories or x.count(id)!=1: return "Unknown or repeated Talk category."
		elif DEFAULTS[key] is Array:
			if not x is Array or x.size()!=DEFAULTS[key].size(): return "Invalid Talk table "+key
			for n in x:
				if not (N.integer(n,0,4) if key=="groups" else N.integer(n,-100,100)): return "Invalid Talk modifier "+key
			if key=="bands" and (x[0]>=x[1] or x[1]>=x[2]): return "Unordered Talk greeting bands."
		elif key=="regional":
			if x not in ["uniform","nearest"]: return "Unsupported regional direction policy."
		elif key=="topics":
			if not x is Dictionary: return "Talk topics must be keyed."
			for id: String in x:
				var row: Variant = x[id]
				if not Geo.valid_ref(id) or not row is Dictionary or row.get("kind") not in ["person","place","item","news","organization"]: return "Invalid Talk topic "+id
				for k in row:
					if k not in ["kind","label","answer","region","faction","common","context","expires"]: return "Unknown Talk topic field "+k
				for field in ["label","answer","context"]:
					var line: Variant = row.get(field,"-" if field=="context" else "")
					if not line is String or line.strip_edges()=="" or line.length()>512 or line.contains("{") or line.contains("}"): return "Invalid Talk text "+id
				for field in ["region","faction"]:
					if row.has(field) and not Geo.valid_ref(row[field]): return "Invalid Talk scope "+id
				if row.kind=="organization" and not row.has("faction"): return "Missing organization "+id
				if not row.get("common",false) is bool or not N.integer(row.get("expires",0),0,9007199254740991): return "Invalid rumor "+id
		else:
			var low := -100 if key=="hard" else (0 if key in ["practice","allowance","mark","suppress"] else 1)
			if not N.integer(x,low,31536000000 if key=="duration" else 100): return "Invalid Talk "+key
	return ""

static func band(score: int, threshold: int) -> int:
	return 0 if score<threshold else (1 if score<threshold+20 else 2)

static func generic(value: int, policy: Dictionary) -> int:
	return 7206+int(value>=policy.bands[0])+int(value>=policy.bands[1])+int(value>=policy.bands[2])

static func score(personality: int, question: int, tone: String, group: int, passed: bool, policy: Dictionary) -> int:
	var bonus := 0 if tone=="normal" else int(policy[tone][group])+(5 if passed else -10)
	return int(personality/5.0)+int(policy.questions[question])+bonus

static func knows(roll: int, question: int, group: int, policy: Dictionary) -> bool:
	return roll<=10+int(policy.knowledge[question*5+group])

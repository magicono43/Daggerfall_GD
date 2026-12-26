extends RefCounted
## Co-captured in base/placed. The same preflight joins unloaded placed
## identities and the current outdoor visit before retiring the old session.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Exact = preload("res://scripts/data/settlement_inputs.gd")
const Discovery = preload("res://scripts/world/discovery.gd")
const Catalog = preload("res://scripts/fact/catalog.gd")

static func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	for actor in data:
		var m: Variant = data[actor]
		if not m is Dictionary or not Exact.exact(m,["threshold","knowledge","hints"]+(["refusal"] if m.has("refusal") else [])): return false
		if not N.integer(m.threshold,0,20) or not m.knowledge is Dictionary or not m.hints is Dictionary: return false
		for key in m.knowledge:
			var row: Variant = m.knowledge[key]
			if not key is String or not Exact.exact(row,["roll","expires"]) or not N.integer(row.roll,1,20) or not N.integer(row.expires,0,9007199254740991): return false
		for key in m.hints:
			if not key is String or not m.hints[key] is bool or not m.knowledge.has(key) or not key.begins_with("building/"): return false
		if m.has("refusal"):
			var r: Variant = m.refusal
			if not Exact.exact(r,["target","until","context"]) or not N.integer(r.until,1,9007199254740991): return false
			var stamp: Variant = r.context
			if not Exact.exact(stamp,["target","organization","standing","social","category","quest"]): return false
			if r.target!=stamp.target or not Geo.valid_ref(r.target) or not Geo.valid_ref(stamp.organization) or stamp.quest!="": return false
			if not N.integer(stamp.category,0,8) or not N.integer(stamp.standing,-100,100) or not N.integer(stamp.social,-100,100): return false
	return true

static func links(defs: RefCounted, payloads: Dictionary, data: Dictionary) -> bool:
	if data.is_empty(): return true
	var time: String = payloads.get("base/time",{}).get("timestamp","")
	if not time.is_valid_int(): return false
	var placed: Dictionary = payloads["base/placed"].people
	var street: Dictionary = payloads.get("base/civilians",{})
	var policies := {}
	var buildings := {}
	for actor in data:
		var mobile: bool = street.get("people",{}).has(actor)
		if mobile==placed.has(actor): return false
		var host: String = payloads["base/world"].layout if mobile else placed[actor].host
		var town: String = street.town if mobile else placed[actor].room[0]
		if not policies.has(host):
			var read: Dictionary = defs.point_query("world.arrivals",{"op":"talk","host":host})
			if not read.ok: return false
			policies[host] = read.policy
		var m: Dictionary = data[actor]
		if not mobile and not m.hints.is_empty(): return false
		if m.has("refusal"):
			if mobile: return false
			var r: Dictionary = m.refusal
			var identity := Catalog.read(defs,defs.content_ticket(),"identity",r.target)
			if not identity.ok or identity.organization!=r.context.organization or r.until<=int(time) or r.until-int(time)>policies[host].duration: return false
			if payloads.get("base/standing",{}).get("values",{}).get(r.target,0)!=r.context.standing: return false
		for id: String in m.knowledge:
			var expiry: int = m.knowledge[id].expires
			if expiry!=0 and expiry<=int(time): return false
			if id.begins_with("topic/"):
				var topic: Dictionary = policies[host].topics.get(id.trim_prefix("topic/"),{})
				if topic.is_empty() or topic.kind=="news" or topic.get("expires",0)!=expiry: return false
			elif expiry!=0: return false
			elif id.begins_with("town/"):
				if id!="town/"+town: return false
			elif id.begins_with("person/"):
				var person: Dictionary = placed.get(id.trim_prefix("person/"),{})
				if mobile or person.is_empty() or person.room!=placed[actor].room: return false
			elif id.begins_with("organization/"):
				if not Catalog.read(defs,defs.content_ticket(),"exists",id.trim_prefix("organization/")).ok: return false
			elif id.begins_with("building/"):
				var raw := id.trim_prefix("building/")
				var key: Variant = JSON.parse_string(raw)
				if not key is Array or key.size()!=4 or JSON.stringify(key)!=raw or key[0]!=town: return false
				if not buildings.has(id):
					var binding := Discovery._binding(defs,host,key)
					if not binding.ok or not binding.policy.inspect: return false
					buildings[id] = host
				if buildings[id]!=host: return false
			else: return false
	return true

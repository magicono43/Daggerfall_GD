extends RefCounted
## Validate a detached generation before replacement. No visit, authorization,
## activation, delivery or character transformation is performed here.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Clock = preload("res://scripts/time/calendar.gd")
const Catalog = preload("res://scripts/fact/catalog.gd")
const EXACT := 9007199254740991

static func capture(m: RefCounted) -> Dictionary:
	var r: RefCounted = m.recruitment
	return {"serial":m.serial,"inactive":m.inactive.duplicate(true),"armor":m.orders.armor.duplicate(true),"houses":m.orders.houses.duplicate(true),"members":m.members.duplicate(true),"departures":m.departures.duplicate(true),
		"cursor":r.cursor,"invitation":r.serial,"contacts":r.records.duplicate(true)}

static func _time(v: Variant) -> bool:
	return v is String and v.is_valid_int() and str(int(v))==v and int(v)>=0 and int(v)<Clock.MAX

static func _scheduled(row: Dictionary, p: Dictionary, at: int, invitations: Dictionary, limit: int) -> bool:
	if not _time(row.get("due")): return false
	var due := int(row.due)
	if row.status=="retry":
		return row.size()==7 and row.get("outcome") in ["failure","abandoned","refused"] and p.retry>0 and _time(row.get("ended")) and int(row.ended)+p.retry*60000==due and (at<0 or (int(row.ended)<=at and due>at))
	if row.size()!=8+int(row.status=="blocked") or row.get("quest")!=p.quest or not _time(row.get("crossed")) or not N.integer(row.get("invitation"),1,limit): return false
	if row.status=="blocked" and (not row.get("failure") is String or row.failure.is_empty()): return false
	var id := int(row.invitation)
	if invitations.has(id) or int(row.crossed)+p.minutes*60000!=due: return false
	invitations[id] = true
	return at<0 or (int(row.crossed)<=at and (row.status=="scheduled")==(due>at))

static func valid(defs: RefCounted, data: Variant, at := -1) -> bool:
	if not data is Dictionary or data.size()!=9 or not preload("res://scripts/fact/order_claims.gd").valid(defs,data): return false
	for name in ["members","inactive","departures","contacts"]:
		if not data.get(name) is Dictionary: return false
	for key in ["serial","cursor","invitation"]:
		if not N.integer(data.get(key),0,EXACT): return false
	var ids := {}
	var counts := {}
	var invitations := {}
	var today := Clock.MAX/Clock.DAY if at<0 else at/Clock.DAY
	for field in ["members","inactive","departures","contacts"]:
		if not data.get(field) is Dictionary: return false
		for key in data[field]:
			var row: Variant = data[field][key]
			if not row is Dictionary or row.get("set") not in ["ordinary","vampire"] or not row.get("guild") is String or key!=row.set+"/"+row.guild: return false
			var policy := Catalog.read(defs,defs.content_ticket(),"recovery",row.guild)
			if not policy.ok: return false
			var rule: Dictionary = policy.rule
			if field in ["members","inactive"]:
				if field=="inactive" and (rule.is_empty() or data.members.has(key)): return false
				if rule.is_empty():
					if row.has("origin"): return false
				else:
					if row.get("origin")!=rule.origin or row.get("variant")!=rule.variant or row.get("group")!=rule.group or not N.integer(row.get("rank"),0,rule.ranks.size()-1) or row.get("rank_id")!=rule.ranks[int(row.rank)]: return false
					if rule.mode=="inactive" or (field=="inactive" and rule.mode!="reactivate"):
						if policy.dependent or data.departures.has(key) or data.contacts.has(key) or data.houses.has(row.guild) or data.armor.values().any(func(a):return a.guild==row.guild): return false
						if row.size()!=10 or not N.integer(row.get("instance"),1,int(data.serial)) or ids.has(int(row.instance)) or not N.integer(row.get("joined"),0,today) or not N.integer(row.get("changed"),int(row.joined),today): return false
						ids[int(row.instance)] = true
						continue
			var read := Catalog.read(defs,defs.content_ticket(),"organization",row.guild)
			if not read.ok or row.get("variant")!=read.policy.variant: return false
			var g: Dictionary = read.policy
			match field:
				"members","inactive":
					if row.size()!=9+int(not rule.is_empty()) or row.get("group")!=g.group or not N.integer(row.get("instance"),1,int(data.serial)) or ids.has(int(row.instance)): return false
					if not N.integer(row.get("joined"),0,today) or not N.integer(row.get("changed"),int(row.joined),today) or not N.integer(row.get("rank"),0,g.rows.size()-1) or g.rank_ids.get(row.get("rank_id"))!=row.rank: return false
					ids[int(row.instance)] = true
					var group: String = row.set+"/"+g.group
					counts[group] = counts.get(group,0)+1
					if counts[group]>g.rules.capacity: return false
				"departures":
					if row.size()!=5 or data.members.has(key) or data.inactive.has(key) or g.rules.cooldown<=0 or not N.integer(row.get("day"),0,today) or row.get("until")!=row.day+g.rules.cooldown or (at>=0 and row.until<=today): return false
				"contacts":
					var p: Dictionary = g.rules.recruit
					if p.is_empty() or data.cursor==0: return false
					match row.get("status"):
						"points":
							if row.size()!=5 or not N.integer(row.get("points"),1,p.threshold-1): return false
						"scheduled","due","blocked","retry","active","queued","settled":
							if not _scheduled(row,p,at,invitations,int(data.invitation)): return false
						"closed":
							if row.size()!=5 or row.get("outcome") not in ["success","failure","abandoned","refused"] or (row.outcome!="success" and p.retry>=0): return false
						_: return false
	return true

static func dormant(defs: RefCounted, field: String, row: Dictionary) -> bool:
	if not row.has("origin"): return false
	var rule: Dictionary = Catalog.read(defs,defs.content_ticket(),"recovery",row.guild).rule
	return rule.mode=="inactive" or (field=="inactive" and rule.mode!="reactivate")

static func hydrate(m: RefCounted, input: Dictionary) -> void:
	var data: Dictionary = preload("res://scripts/char/creation_values.gd").exact_numbers(input)
	m.serial = data.serial
	m.orders.armor = data.armor
	m.orders.houses = data.houses
	var defs: RefCounted = m.core().actors.definitions
	for field in ["members","inactive"]:
		for key in data[field]:
			var row: Dictionary = data[field][key]
			if dormant(defs,field,row): m.inactive[key] = row
			else: m.index_member(key,row)
	m.departures = data.departures
	for row in m.departures.values():
		if row.until<=Clock.MAX/Clock.DAY: m.expires = mini(m.expires,row.until*Clock.DAY)
	var r: RefCounted = m.recruitment
	r.cursor = data.cursor
	r.serial = data.invitation
	r.records = data.contacts
	for key in r.records:
		var row: Dictionary = r.records[key]
		if row.status in ["scheduled","retry"]: r.schedule(key,int(row.due))
		elif row.status=="due": r.waiting[key] = true
		elif row.status=="blocked": r.blocked[key] = true

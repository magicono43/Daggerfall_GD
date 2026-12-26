extends RefCounted
## Validate a detached generation before replacement. No visit, authorization,
## activation, delivery or character transformation is performed here.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Clock = preload("res://scripts/time/calendar.gd")
const Catalog = preload("res://scripts/fact/catalog.gd")
const EXACT := 9007199254740991

static func capture(m: RefCounted) -> Dictionary:
	var r: RefCounted = m.recruitment
	return {"serial":m.serial,"members":m.members.duplicate(true),"departures":m.departures.duplicate(true),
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
	if not data is Dictionary or data.size()!=6: return false
	for key in ["serial","cursor","invitation"]:
		if not N.integer(data.get(key),0,EXACT): return false
	var ids := {}
	var counts := {}
	var invitations := {}
	var today := Clock.MAX/Clock.DAY if at<0 else at/Clock.DAY
	for field in ["members","departures","contacts"]:
		if not data.get(field) is Dictionary: return false
		for key in data[field]:
			var row: Variant = data[field][key]
			if not row is Dictionary or row.get("set") not in ["ordinary","vampire"] or not row.get("guild") is String or key!=row.set+"/"+row.guild: return false
			var read := Catalog.read(defs,defs.content_ticket(),"organization",row.guild)
			if not read.ok or row.get("variant")!=read.policy.variant: return false
			var g: Dictionary = read.policy
			match field:
				"members":
					if row.size()!=9 or row.get("group")!=g.group or not N.integer(row.get("instance"),1,int(data.serial)) or ids.has(int(row.instance)): return false
					if not N.integer(row.get("joined"),0,today) or not N.integer(row.get("changed"),int(row.joined),today) or not N.integer(row.get("rank"),0,g.rows.size()-1) or g.rank_ids.get(row.get("rank_id"))!=row.rank: return false
					ids[int(row.instance)] = true
					var group: String = row.set+"/"+g.group
					counts[group] = counts.get(group,0)+1
					if counts[group]>g.rules.capacity: return false
				"departures":
					if row.size()!=5 or data.members.has(key) or g.rules.cooldown<=0 or not N.integer(row.get("day"),0,today) or row.get("until")!=row.day+g.rules.cooldown or (at>=0 and row.until<=today): return false
				"contacts":
					var p: Dictionary = g.rules.recruit
					if p.is_empty() or data.cursor==0: return false
					match row.get("status"):
						"points":
							if row.size()!=5 or not N.integer(row.get("points"),1,p.threshold-1): return false
						"scheduled","due","blocked","retry":
							if not _scheduled(row,p,at,invitations,int(data.invitation)): return false
						"closed":
							if row.size()!=5 or row.get("outcome") not in ["success","failure","abandoned","refused"] or (row.outcome!="success" and p.retry>=0): return false
						_: return false
	return true

static func hydrate(m: RefCounted, input: Dictionary) -> void:
	var data: Dictionary = preload("res://scripts/char/creation_values.gd").exact_numbers(input)
	m.serial = data.serial
	for key in data.members: m.index_member(key,data.members[key])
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

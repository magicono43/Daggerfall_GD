extends RefCounted
## NPC-023. One check per placed identity. Rebuild the narrow current roster
## from locked placements after load or a change of occupant, never on paint.
const Room = preload("res://scripts/loc/room_population.gd")
const Policy = preload("res://scripts/data/placed_policy.gd")
const CHILDREN := {181:[3],182:[4,5,6,18,36,37,38,42,43,52,53],184:[15],
	186:[4,5,6,7,19,37,38,39,43,44,53,54],197:[3],334:[2,3,6,9,12],
	346:[2,3,12,15,16,18],357:[5,6,7,8]}
var visit := {}
var roster := {}
var prepared := false
var generation := 0

func reset() -> void:
	visit = {}
	roster = {}
	prepared = false
	generation += 1

func depart(talk: RefCounted, town: String) -> void:
	if visit.is_empty() or visit.town==town: return
	reset()
	talk.places = preload("res://scripts/world/talk_places.gd").new()
	talk.revision += 1
	talk.core().quests.social.depart()

static func valid(data: Variant, people: Dictionary) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	if not Policy.Streets.exact(data,["town","day","checks"]) or not Policy.Geo.valid_ref(data.town) or not Policy.N.integer(data.day,0,9007199254740991) or not data.checks is Dictionary: return false
	for actor in data.checks:
		if not people.has(actor) or people[actor].room[0]!=data.town or data.checks[actor] not in ["miss","ready","spent"]: return false
	return true

static func child(row: Dictionary, spec: Dictionary) -> bool:
	if row.faction==514 or spec.get("child",false): return true
	for art in [row.source_art,row.art]:
		if art is Array and int(art[1]) in CHILDREN.get(int(art[0]),[]): return true
	return false

func _index(talk: RefCounted) -> bool:
	var c: RefCounted = talk.core()
	var npc: RefCounted = c.placed_people
	var defs: RefCounted = c.actors.definitions
	var s: Dictionary = talk.speaker
	var geo: Dictionary = defs.query(Policy.Geo.DOMAIN,s.town.get_slice("#",0),s.town.get_slice("#",1))
	if not geo.ok: return false
	var room := Room.new()
	room.host = s.host
	room.region = s.region
	room.location_index = int(geo.record.value.get("input",{}).get("ordinal",-1))
	room.next_serial = npc.serial
	var rows := {}
	for sign in talk.places.staff:
		room.room = sign.room
		room.establishment = Policy.address(room.room.slice(0,4))
		room.rule = sign.rule
		room.source = Policy.source(sign.block)
		room.set_building_key(sign.ordinal,sign.width,room.room[3])
		room.profile = defs.point_query("world.arrivals",{"op":"placed","host":room.host,"room":room.room,"region":room.region})
		if not room.profile.ok: return false
		var keys: Array = sign.records.keys()
		keys.sort()
		var extras := []
		for key in room.profile.slots:
			if room.profile.slots[key].get("extra",false): extras.append(key)
		extras.sort()
		keys.append_array(extras)
		for key in keys:
			var spec: Dictionary = room.profile.slots.get(key,{})
			var source: Dictionary = sign.records.get(spec.get("record",key),{})
			if source.is_empty(): return false
			var result: Dictionary = npc.plan(room,key,spec,source)
			if not result.ok: return false
			var row: Dictionary = result.row
			var fact: Dictionary = room.allocated[row.actor]
			var look: Dictionary = spec.get("successors",{}).get(fact.role,spec)
			if child(row,look) or not row.dialogue: continue
			var group := int(row.affiliation.social)
			var ordinary: bool = talk.policy.work_roles.any(func(value):return int(value)==group)
			if not ordinary and not look.get("castle",false): continue
			rows[row.actor] = {"actor":row.actor,"provider":fact.name,"location":sign.label,"room":room.room,
				"establishment":room.establishment,"group":group,"gender":"F" if fact.gender else "M",
				"faction":row.affiliation.id,"region":s.region,"ordinary":ordinary,"spec":spec,"rule":room.rule,"authorized":row.provider}
	# Publish through the same allocator as a committed room. No body, clock,
	# active quest role, service or discovery is created by this projection.
	for actor in room.allocated: npc._publish(actor,room.allocated[actor])
	npc.serial = room.next_serial
	if npc.live!=null: npc.live.next_serial = npc.serial
	npc.revision += 1
	roster = rows
	prepared = true
	return true

func _check(talk: RefCounted, actor: String, odds: int) -> bool:
	if visit.checks.has(actor): return true
	var draw: Dictionary = talk._rng.bounded(4 if odds==25 else 100)
	if not draw.ok: return false
	visit.checks[actor] = "ready" if draw.value<(1 if odds==25 else odds) else "miss"
	talk.revision += 1
	return true

func prepare(talk: RefCounted) -> bool:
	var s: Dictionary = talk.speaker
	var day: int = talk.now()/86400000
	if not visit.is_empty() and (visit.town!=s.town or (talk.policy.work_refresh=="daily" and day!=visit.day)):
		reset()
		talk.core().quests.social.depart()
	if visit.is_empty():
		visit = {"town":s.town,"day":day,"checks":{}}
		talk.revision += 1
	if prepared: return true
	if not _index(talk): return false
	for actor in roster:
		if roster[actor].ordinary and not _check(talk,actor,int(talk.policy.work_odds)):
			prepared = false
			return false
	return true

func available(c: RefCounted, actor: String) -> bool:
	var npc: RefCounted = c.placed_people
	if c.quests.social.busy_givers.has(actor) or not roster.has(actor) or npc.changes.has(actor) or npc.reservations.has(actor+"/talk") or npc.reservations.has(actor+"/grab"): return false
	var row: Dictionary = roster[actor]
	if npc.people[actor].role!="original" and not row.authorized: return false
	var flags: Dictionary = npc._flags(actor)
	if flags.has("muted") or flags.has("hidden") or flags.has("ownership"): return false
	for flag in row.spec.get("conditions",[]):
		if flags.get(flag,false): return false
	if row.rule.type==18 and row.rule.faction!=0 and not flags.has("member"): return false
	if row.spec.has("presence"):
		var clock := Room.Buildings.hours(c,c.gates.session,row.region,row.rule)
		if not clock.ok or clock.hour<row.spec.presence[0] or clock.hour>=row.spec.presence[1]: return false
	return not npc._by_actor.has(actor) or npc._by_actor[actor].active

func refer(talk: RefCounted, band: int) -> Dictionary:
	if not prepare(talk): return {"kind":"stale"}
	var c: RefCounted = talk.core()
	var choices := []
	var cache := {}
	for actor in roster:
		if not roster[actor].ordinary or not available(c,actor): continue
		if c.quests.social.eligible(roster[actor],visit.checks.get(actor),cache): choices.append(actor)
	if choices.is_empty(): return {"kind":"no_work"}
	if band==0: return {"kind":"work_refused"}
	var index := 0
	if talk.policy.referral=="uniform":
		var draw: Dictionary = talk._rng.bounded(choices.size())
		if not draw.ok: return {"kind":"stale"}
		index = draw.value
	var row: Dictionary = roster[choices[index]]
	return {"kind":"referral","actor":row.actor,"provider":row.provider,"location":row.location}

func _castle(talk: RefCounted, actor: String) -> void:
	# Castle-only placements may have no public sign at all. The loaded
	# room is authoritative and Talk has already qualified this actor.
	var npc: RefCounted = talk.core().placed_people
	var row: Dictionary = npc._by_actor.get(actor,{})
	if row.is_empty(): return
	var fact: Dictionary = npc.people[actor]
	var look: Dictionary = row.spec.get("successors",{}).get(fact.role,row.spec)
	if not look.get("castle",false) or child(row,look): return
	roster[actor] = {"actor":actor,"provider":fact.name,"location":"","room":fact.room,
		"establishment":npc.live.establishment,"group":int(row.affiliation.social),"gender":"F" if fact.gender else "M",
		"faction":row.affiliation.id,"region":npc.live.region,"ordinary":false,"spec":row.spec,"rule":npc.live.rule,"authorized":row.provider}

func approach(talk: RefCounted) -> bool:
	var actor: String = talk.speaker.actor
	if not prepare(talk): return false
	if not roster.has(actor): _castle(talk,actor)
	if not available(talk.core(),actor): return false
	if not roster[actor].ordinary and not _check(talk,actor,int(talk.policy.castle_odds)): return false
	return talk.core().quests.social.approach(talk,roster[actor],visit.checks.get(actor))

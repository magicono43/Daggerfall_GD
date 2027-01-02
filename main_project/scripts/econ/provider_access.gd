extends RefCounted
## ECON-001 provider authorization only. A shelf has a different route.
## Stock and custody are owned externally and are never copied into this read.
# The hall can offer an application without membership. This grants only
# an audience. FACT checks the precise action separately after MOVE recasts.
static func guild_staff(room: RefCounted, row: Dictionary, core: RefCounted = null) -> Dictionary:
	if row.service.get("capability")!="guild": return {}
	var access := _staff(room,row,true)
	if core!=null and access.reason=="closed" and row.service.hours is String and row.service.hours=="guild" and not room.clock.holiday and not room.clock.locked and room.clock.permission and core.factions.membership.benefits.hall(core.gates.session,room.rule,"entry"):
		access.reason = ""
	if core!=null: regional(core,core.gates.session,room,access)
	return access

static func resolve(room: RefCounted, row: Dictionary) -> Dictionary:
	return _staff(room,row,false)

# Only named capabilities opt in. A restriction is never inferred from news.
static func regional(core: RefCounted, scope: String, room: RefCounted, offer: Dictionary) -> void:
	if offer.is_empty() or offer.reason!="" or core.factions.politics.rules.is_empty(): return
	var closures: Dictionary = core.factions.politics.rules.regional.closures
	if closures.is_empty(): return
	if not closures.get(room.region,{}).has(offer.capability): return
	var location: Dictionary = core.factions.regional(scope,room.region)
	if not location.ok:
		if location.get("kind")!="unassigned": offer.reason = "unavailable"
		return
	for rule in closures.get(location.region,{}).get(offer.capability,[]):
		if location.conditions.get(rule.kind,{}).get("phase")==rule.phase:
			offer.reason = "quarantine"
			return

static func _staff(room: RefCounted, row: Dictionary, audience: bool) -> Dictionary:
	var service: Dictionary = row.service
	if service.is_empty(): return {}
	var owner: String = row.original if service.owner=="actor" else room.establishment
	var assignment := {"service":service.id,"capability":service.capability,"owner":owner,"ownership":service.owner,
		"provider":row.actor if row.provider else "","reason":""}
	var schedule: Variant = service.hours
	if not row.active or not row.provider or row.flags.get("hidden",false): assignment.reason = "unstaffed"
	elif room.rule.type==18 and room.rule.faction!=0 and not row.flags.get("member",false): assignment.reason = "restricted"
	elif row.flags.get("permission",false) or row.flags.get("faction",false) or row.flags.get("quest",false) or row.flags.get("ownership",false): assignment.reason = "restricted"
	elif schedule is Array:
		if room.clock.holiday or room.clock.hour<schedule[0] or room.clock.hour>=schedule[1]: assignment.reason = "closed"
	elif schedule=="guild":
		if not room.clock.hours: assignment.reason = "closed"
		elif service.capability!="guild" and not row.flags.get("qualified",false): assignment.reason = "restricted"
	elif schedule=="building" and not room.clock.hours: assignment.reason = "closed"
	if assignment.reason=="" and service.capability=="guild" and not audience: assignment.reason = "restricted"
	return assignment

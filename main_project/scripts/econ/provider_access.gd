extends RefCounted
## ECON-001 provider authorization only. A shelf has a different route.
## Stock and custody are owned externally and are never copied into this read.
# The hall can offer an application without membership. This grants only
# an audience. FACT checks the precise action separately after MOVE recasts.
static func guild_staff(room: RefCounted, row: Dictionary) -> Dictionary:
	if row.service.get("capability")!="guild": return {}
	return _staff(room,row,true)

static func resolve(room: RefCounted, row: Dictionary) -> Dictionary:
	return _staff(room,row,false)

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
	elif schedule=="guild":
		if not room.clock.hours: assignment.reason = "closed"
		elif service.capability!="guild" and not row.flags.get("qualified",false): assignment.reason = "restricted"
	elif schedule=="building" and not room.clock.hours: assignment.reason = "closed"
	elif schedule is Array and (room.clock.holiday or room.clock.hour<schedule[0] or room.clock.hour>=schedule[1]): assignment.reason = "closed"
	if assignment.reason=="" and service.capability=="guild" and not audience: assignment.reason = "restricted"
	return assignment

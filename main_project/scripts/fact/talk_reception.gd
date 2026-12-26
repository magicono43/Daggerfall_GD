extends RefCounted
## FACT resolves the opening target separately from the greeting group.
const OFFSETS := [0,15,10,-20,5,5,-5,-5,0]
const RECORDS := [8550,8551,8552,8553,8554,8555,8556,8557,8558,8559,8560,8561,
	8562,8562,8563,8564,8564,8565,8566,8566,8567,8568,8568,8569,8570,8570,8571]

static func related(a: Dictionary, b: Dictionary) -> bool:
	return a.id==b.id or a.id in b.ancestry or b.id in a.ancestry or (a.parent!="" and a.parent==b.parent)

static func category(f: RefCounted, org: Dictionary, member: Dictionary) -> int:
	if org.id==member.id: return 0
	if related(org,member): return 1
	# Talk explicitly tests both directions for direct relationships. Shared
	# and two-hop checks follow outgoing slots only, including live changes.
	var links: RefCounted = f._links
	var speaker: Dictionary = links.slots(org.id)
	var guild: Dictionary = links.slots(member.id)
	if links.source(guild.allies,org.id,7) or links.source(speaker.allies,member.id,7): return 2
	if links.source(guild.enemies,org.id,7) or links.source(speaker.enemies,member.id,7): return 3
	var shared: Dictionary = links.common(org.id,member.id)
	if shared.enemies>0: return 4
	if shared.allies>0: return 5
	for id in links.targets(org.id,"enemies"):
		if links.source(links.slots(id).allies,member.id,7): return 6
	for id in links.targets(org.id,"allies"):
		if links.source(links.slots(id).enemies,member.id,7): return 7
	return 8

static func resolve(f: RefCounted, scope: String, speaker: Dictionary) -> Dictionary:
	var result: Dictionary = f.reaction(scope,speaker)
	if not result.ok: return result
	result.faction = false
	result.category = 8
	result.reputation = result.standing+result.social
	if result.organization=="": return result
	var org: Dictionary = f._read("identity",result.organization)
	if not org.ok: return f.fail()
	result.org = org
	if org.type==7: return result
	var active: Dictionary = f.membership.context()
	if active.is_empty(): return f.fail()
	result.faction = true
	for m in f.membership.members.values():
		if m.set!=active.set: continue
		var guild: Dictionary = f._read("identity",m.guild)
		if not guild.ok: return f.fail()
		result.category = mini(result.category,category(f,org,guild))
	result.reputation += OFFSETS[result.category]
	return result

static func refused(reputation: int, roll: int) -> bool:
	return reputation<roll

static func record(result: Dictionary, denied: bool) -> int:
	return RECORDS[3*result.category+(2 if denied else (0 if result.standing>=30 and result.category!=8 else 1))]

extends RefCounted
## COMBAT's settled native melee contract. No admission, draw or world callback.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const V = preload("res://scripts/save/native_vectors.gd")
const Limit := 9007199254740991

static func fail() -> Dictionary: return {"ok":false,"kind":"invalid_native_enemy_attack_history"}
static func operation(id: Variant, serial: int) -> bool:
	if not id is String or not id.begins_with("enemy-melee-"): return false
	var suffix: String = id.trim_prefix("enemy-melee-")
	return suffix.is_valid_int() and str(int(suffix)) == suffix and int(suffix) >= 1 and int(suffix) <= serial

static func intent(value: Variant) -> bool:
	return value is Dictionary and E.keys(value,["actor","source","target","purpose","door_revision"]) and E.IDs.valid_id(value.actor) and E.IDs.valid_id(value.target) and value.actor != value.target and value.source is Dictionary and not value.source.is_empty() and value.purpose == "actor-melee" and value.door_revision == 0

static func receipt(r: Variant, id: String, serial: int) -> bool:
	if not r is Dictionary or not E.keys(r,["id","intent","phase","marker","outcome","cancelled","cancellation","windup_ns","recovery_ns","draws"]): return false
	if r.id != id or not operation(id,serial) or not intent(r.intent) or r.phase not in ["finished","cancelled"] or typeof(r.marker) != TYPE_BOOL or typeof(r.cancelled) != TYPE_BOOL or not r.cancellation is String or not r.outcome is Dictionary or not r.draws is Dictionary: return false
	if not N.integer(r.windup_ns,1,80000000000) or not N.integer(r.recovery_ns,1,80000000000): return false
	if (r.phase == "cancelled") != r.cancelled or (r.cancelled and r.cancellation.is_empty()): return false
	if not r.cancelled and (not r.marker or r.outcome.is_empty()): return false
	if not r.outcome.is_empty():
		if not r.marker or r.outcome.get("ok") != true: return false
		if r.outcome.has("operation"):
			if r.outcome.operation != id or r.outcome.get("controlled") != false or r.outcome.get("contract") != "physical-settlement-v1" or not r.outcome.get("completed") is Array or not r.outcome.get("settlement") is Dictionary: return false
			if r.outcome.settlement.get("schema") != "physical-settlement-v1" or r.outcome.settlement.get("operation") != id: return false
		elif r.outcome.get("kind") not in ["miss","blocked"]: return false
	if not r.draws.has("interval"): return false
	for key in r.draws:
		if key != "interval" and not key.begins_with("gate-"): return false
		if not N.integer(r.draws[key],0,1000000): return false
	return true

static func validate(p: Dictionary) -> Dictionary:
	# The owner retains its serial high-water across scopes. Capacity bounds the
	# current receipt ledger, not that high-water or historical gaps between IDs.
	if p.outcomes.size() > 65536 or p.outcomes.size() > p.serial: return fail()
	for id in p.outcomes:
		if not receipt(p.outcomes[id],id,int(p.serial)): return fail()
	for actor in p.states:
		var s: Variant = p.states[actor]
		if not E.IDs.valid_id(actor) or not s is Dictionary or not E.keys(s,["remaining_ns","phase_ns","attack"]) or not N.integer(s.remaining_ns,0,1000000000000000) or not N.integer(s.phase_ns,0,10000000000) or not s.attack is Dictionary: return fail()
		if s.attack.is_empty():
			if s.remaining_ns != 0: return fail()
			continue
		var a: Dictionary = s.attack
		var fields := ["id","intent","ticket","profile","windup_ns","recovery_ns","elapsed_ns","phase","marker","pending","outcome","cancelled","draws","cadence","speed","start_offset_ns"]
		if a.has("cancellation"): fields.append("cancellation")
		if not E.keys(a,fields) or not intent(a.intent): return fail()
		if a.intent.actor != actor or not p.outcomes.has(a.get("id")) or not a.pending is Dictionary or not a.pending.is_empty() or not a.ticket is Dictionary or a.ticket.size() != 1 or not a.ticket.has(V.LAYOUT): return fail()
		if a.profile not in p.profiles.values() or not N.integer(a.elapsed_ns,0,Limit) or not N.integer(a.speed,8,1000000) or not N.integer(a.start_offset_ns,0,1000000000): return fail()
		if not a.cadence is Dictionary or a.cadence.get("ok") != true or not N.integer(a.cadence.get("level"),1,1000000) or not N.integer(a.cadence.get("adjustment"),-1000000,1000000): return fail()
		if s.phase_ns >= a.profile.opportunity_ns or a.draws.get("interval",-1) > int(a.profile.interval_max)-int(a.profile.interval_min): return fail()
		if a.phase == "finished" and a.elapsed_ns < a.windup_ns+a.recovery_ns: return fail()
		var expected := {"id":a.id,"intent":a.intent,"phase":a.phase,"marker":a.marker,"outcome":a.outcome,"cancelled":a.cancelled,"cancellation":a.get("cancellation",""),"windup_ns":a.windup_ns,"recovery_ns":a.recovery_ns,"draws":a.draws}
		if not N.equal_input(p.outcomes[a.id],expected): return fail()
	return {"ok":true}

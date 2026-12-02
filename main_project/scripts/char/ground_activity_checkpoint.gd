extends RefCounted
## CHAR's acknowledged ordinary-ground prefix. Event/depletion receipts remain
## intact. A closed serial range rejects obsolete work instead of applying it twice.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Caller := "native-local-motion"
const Schema := "ground-activity-checkpoint-v1"
const Threshold := 256
const Batch := 256 # Bound one live retirement; large restored ledgers drain in slices.
static func serial(operation: Variant) -> int:
	if not operation is String or not operation.begins_with("native-ground-"): return -1
	var number: String = operation.trim_prefix("native-ground-")
	return int(number) if number.is_valid_int() and str(int(number)) == number and int(number) > 0 and int(number) <= 1000000000 else -1
static func obsolete(state: Dictionary, request: Dictionary) -> bool:
	var prefix: Dictionary = state.get("checkpoint",{})
	return not prefix.is_empty() and request.caller == Caller and serial(request.operation) > 0 and serial(request.operation) <= prefix.through
static func valid(record: Dictionary) -> bool:
	var s: Dictionary = record.activity
	if s.schema == "activity-retention-v1": return not s.has("checkpoint")
	var p: Variant = s.get("checkpoint")
	var fields := ["schema","caller","through","revision","game","simulation","count","digest","fatigue_remainder","running_remainder","swimming_remainder","swimming_tick","practice"]
	if s.schema != "activity-retention-v2" or not p is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(p,fields) or p.schema != Schema or p.caller != Caller or s.interval_owner != Caller: return false
	if not N.integer(p.through,1,1000000000) or not N.integer(p.revision,1,record.revision-1) or not N.integer(p.count,1,p.through) or not N.integer(p.game,0,s.game) or not N.integer(p.simulation,0,s.simulation): return false
	if not p.digest is String or p.digest.length() != 64 or not p.digest.is_valid_hex_number(false): return false
	for field in ["fatigue_remainder","running_remainder","swimming_remainder"]:
		var maximum: int = int(s.policy.activity.running_cadence_usec) if field == "running_remainder" else 60000000
		if not N.integer(p[field],0,maximum-1): return false
	if not N.integer(p.swimming_tick,0,s.swimming_tick) or not p.practice is Dictionary or p.practice.size() != record.progression.practice.size(): return false
	for skill in record.progression.practice:
		if not N.integer(p.practice.get(skill),0,record.progression.practice[skill]): return false
	return true
static func compact(record: Dictionary, request: Dictionary, hashes: Dictionary) -> Dictionary:
	var s: Dictionary = record.activity
	if s.count < Threshold: return {"ok":true,"unchanged":true}
	var ledger: Dictionary = s.receipts.get(Caller,{})
	var remove := []
	var old: Dictionary = s.get("checkpoint",{})
	var p := {"schema":Schema,"caller":Caller,"through":old.get("through",0),"revision":record.revision,"game":old.get("game",0),"simulation":old.get("simulation",0),"count":old.get("count",0),"digest":old.get("digest","")}
	var digest := HashingContext.new(); digest.start(HashingContext.HASH_SHA256)
	if not p.digest.is_empty(): digest.update(p.digest.to_utf8_buffer())
	for operation: String in ledger:
		var receipt: Dictionary = ledger[operation]
		var r: Dictionary = receipt.request; var out: Dictionary = receipt.result
		if operation == request.operation or r.kind != "segment" or r.clock.ownership != "ordinary" or out.after == 0 or serial(operation) < 1: continue
		remove.append(operation)
		p.through = maxi(p.through,serial(operation)); p.game += out.game; p.simulation += out.simulation; p.count += 1
		# Native JSON sorting is sufficient for these strictly plain owner records;
		# do not recursively rebuild every request tree in GDScript at a checkpoint.
		var receipt_hash: String = hashes[operation] if hashes.has(operation) else JSON.stringify(receipt,"",true,true).sha256_text()
		digest.update(PackedByteArray([10])); digest.update(receipt_hash.to_utf8_buffer())
		if remove.size() >= Batch: break
	if remove.is_empty(): return {"ok":true,"unchanged":true}
	p.digest = digest.finish().hex_encode()
	for field in ["fatigue_remainder","running_remainder","swimming_remainder","swimming_tick"]: p[field] = s[field]
	p.practice = record.progression.practice.duplicate(true)
	# Stage separate indexes. No actor clock, cost, event, practice or receipt is
	# rewritten; only acknowledged plain segments enter the durable summary.
	var next := s.duplicate(false); next.receipts = s.receipts.duplicate(false)
	var retained := ledger.duplicate(false)
	for operation: String in remove: retained.erase(operation)
	next.receipts[Caller] = retained; next.count -= remove.size()
	next.schema = "activity-retention-v2"; next.checkpoint = p
	var candidate := record.duplicate(false); candidate.activity = next; candidate.revision += 1
	return {"ok":true,"record":candidate,"retired":remove.size(),"operations":remove}

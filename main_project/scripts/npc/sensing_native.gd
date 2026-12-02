extends RefCounted
## NPC observation memory, eligible clocks and acknowledged practice, without
## executable handles. Cross-owner actor/practice links are checked by aggregate.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const R = preload("res://scripts/save/native_records.gd")
const V = preload("res://scripts/save/native_vectors.gd")
const C = preload("res://scripts/save/native_context.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Limit := 9007199254740991
static func fail() -> Dictionary: return {"ok":false,"kind":"invalid_native_sensing_history"}
static func roll(v: Variant) -> bool:
	return v is Dictionary and E.keys(v,["ok","chance","effective_chance","roll","success","failure"]) and v.ok == true and N.integer(v.chance,-Limit,Limit) and v.effective_chance == clampi(int(v.chance),0,100) and N.integer(v.roll,1,100) and typeof(v.success) == TYPE_BOOL and typeof(v.failure) == TYPE_BOOL and v.success == (v.roll <= v.effective_chance) and v.failure != v.success

static func observation(v: Variant, observer: String, target: String, elapsed: int) -> bool:
	if not v is Dictionary: return false
	if v.is_empty(): return true
	var fields := ["sense","precision","session","simulation_ns","game_minute","observer","target","layout_ticket"]
	match v.get("precision"):
		"exact": fields.append("position")
		"area": fields.append_array(["centre","radius"])
		"presence": pass
		_: return false
	if not E.keys(v,fields) or v.session != C.SCOPE or v.observer != observer or v.target != target or v.sense not in ["sight","hearing","alternate","stealth-clue","settled-impact"] or not N.integer(v.simulation_ns,0,elapsed) or not N.integer(v.game_minute,0,Limit): return false
	if not v.layout_ticket is Dictionary or v.layout_ticket.size() != 1 or not v.layout_ticket.has(V.LAYOUT): return false
	if v.precision == "exact" and (not v.position is Vector3 or not Frame.bounded(v.position)): return false
	if v.precision == "area" and (not v.centre is Vector3 or not Frame.bounded(v.centre) or not E.number(v.radius,0.01,64)): return false
	return true

static func validate(p: Dictionary, definitions: RefCounted) -> Dictionary:
	if not R.shape(p,"sensing-native-live-v1",["tracks","targets","retaliation","outcomes","alerts","practice","reassessment","policies","profiles"],["elapsed","revision","relationship_revision"]): return fail()
	if not R.definitions(definitions,"npc.sensing","policies",p.policies): return fail()
	# Decode only vectors. Layout tokens remain stable identifiers for validation.
	var d: Dictionary = V.decode(p,{})
	# Observation validator needs the portable layout identity, never a live ticket.
	for observer in p.tracks:
		if not E.IDs.valid_id(observer) or not p.profiles.has(observer) or p.profiles[observer] not in p.policies.values() or not p.tracks[observer] is Dictionary: return fail()
		var policy: Dictionary = p.profiles[observer]
		for target in p.tracks[observer]:
			var t: Variant = p.tracks[observer][target]
			if not E.IDs.valid_id(target) or target == observer or not t is Dictionary or not E.keys(t,["prior","observation","visual","previous_visual","visual_sequence","destination","remaining","illusion","stealth","reason"]): return fail()
			if typeof(t.prior) != TYPE_BOOL or typeof(t.visual_sequence) != TYPE_BOOL or not t.reason is String or not N.integer(t.remaining,0,policy.pursuit_ns): return fail()
			for field in ["observation","visual","previous_visual","destination"]:
				var o: Dictionary = d.tracks[observer][target][field] if t[field] is Dictionary else {}
				if not t[field] is Dictionary: return fail()
				if not o.is_empty(): o.layout_ticket = t[field].layout_ticket
				if not observation(o,observer,target,int(p.elapsed)): return fail()
			if t.remaining == 0 and not t.destination.is_empty(): return fail()
			if not t.destination.is_empty() and (t.destination.precision == "presence" or t.remaining != maxi(0,int(policy.pursuit_ns)-(int(p.elapsed)-int(t.destination.simulation_ns)))): return fail()
			if not t.previous_visual.is_empty() and (t.visual.is_empty() or t.previous_visual.sense != "sight" or t.visual.sense != "sight" or t.previous_visual.simulation_ns >= t.visual.simulation_ns): return fail()
			if not t.illusion is Dictionary or not t.stealth is Dictionary: return fail()
			if not t.illusion.is_empty():
				if not E.keys(t.illusion,["window","family","roll","passes"]) or not N.integer(t.illusion.window,0,Limit) or t.illusion.family not in ["chameleon","shadow"] or not roll(t.illusion.roll) or typeof(t.illusion.passes) != TYPE_BOOL: return fail()
			if not t.stealth.is_empty():
				if not E.keys(t.stealth,["meaning","minute","window","roll","inputs"]) or not t.stealth.meaning is String or not N.integer(t.stealth.minute,0,Limit) or not N.integer(t.stealth.window,0,Limit) or not roll(t.stealth.roll) or not t.stealth.inputs is Dictionary: return fail()
	for observer in p.targets:
		if not p.targets[observer] is String or not p.profiles.has(observer) or (not p.tracks.get(observer,{}).has(p.targets[observer]) and not p.retaliation.get(observer,{}).has(p.targets[observer])): return fail()
	for observer in p.reassessment:
		if not p.profiles.has(observer) or not N.integer(p.reassessment[observer],0,Limit): return fail()
	for observer in p.retaliation:
		if not E.IDs.valid_id(observer) or not p.retaliation[observer] is Dictionary: return fail()
		for attacker in p.retaliation[observer]:
			var id: Variant = p.retaliation[observer][attacker]
			var r: Variant = p.outcomes.get(id,{})
			if not r is Dictionary or r.get("victim") != observer or r.get("attacker") != attacker: return fail()
	for id in p.outcomes:
		var r: Variant = p.outcomes[id]
		if not r is Dictionary or not E.keys(r,["ok","kind","session","outcome","provenance","victim","attacker","clue"]) or r.ok != true or r.kind != "local_retaliation" or r.session != C.SCOPE or r.outcome != id or not r.provenance is String or r.provenance.is_empty(): return fail()
		var clue: Variant = d.outcomes[id].clue
		if not clue is Dictionary: return fail()
		if not clue.is_empty(): clue.layout_ticket = r.clue.layout_ticket
		if not observation(clue,r.victim,r.attacker,int(p.elapsed)): return fail()
	for dungeon in p.alerts:
		if not E.IDs.valid_id(dungeon) or not p.alerts[dungeon] is Dictionary: return fail()
		for actor in p.alerts[dungeon]:
			var a: Variant = p.alerts[dungeon][actor]
			if not E.IDs.valid_id(actor) or not a is Dictionary or not E.keys(a,["minute","decay"]) or not N.integer(a.minute,0,Limit) or not N.integer(a.decay,0,Limit): return fail()
	for minute in p.practice:
		var state: Variant = p.practice[minute]
		if not state is Dictionary or not E.keys(state,["request","ack"]) or not state.request is Dictionary or not state.ack is Dictionary: return fail()
		var r: Dictionary = state.request
		if not E.keys(r,["session","actor","minute","amount","source"]) or r.session != C.SCOPE or str(r.minute) != minute or not N.integer(r.minute,0,Limit) or not N.integer(r.amount,0,1000000) or r.source != "npc-stealth-roll-v1" or state.ack.get("ok") != true or state.ack.get("session") != r.session or state.ack.get("actor") != r.actor or state.ack.get("minute") != r.minute: return fail()
	return {"ok":true}

extends RefCounted
## SAVE preserves current illness/knowledge and exact future phase, never past rolls.
const VERSION := "ordinary-conditions-native-v1"
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const TimedNative = preload("res://scripts/magic/timed_native.gd")
var _owner: WeakRef
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_conditions_native","reason":reason}
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return Hash.digest([a._states,a._serial,a._revision,a.capture_ready()])
func capture_state() -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var states: Dictionary = a._states.duplicate(true)
	for records: Dictionary in states.values():
		for r: Dictionary in records.values(): r.next_ms = str(r.next_ms)
	return {"schema":VERSION,"states":states,"serial":a._serial,"revision":a._revision,"rate_units":a._core.get_ref().calendar.query().rate_units}
func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not a._core.get_ref()._save_capture or request.get("session") != a._scope or not a.capture_ready(): return fail("Settled current condition boundary required.")
	return {"ok":true,"payload":capture_state()}
func save_validate(p: Dictionary) -> Dictionary:
	if not D.keys(p,["schema","states","serial","revision","rate_units"]) or p.schema != VERSION or not p.states is Dictionary or p.states.size() > 4096 or not D.N.integer(p.serial,0,9007199254740990) or not D.N.integer(p.revision,0,9007199254740990) or not D.N.integer(p.rate_units,1,1000000000000): return fail("Complete versioned current ordinary conditions required.")
	var a: RefCounted = _owner.get_ref(); var seen := {}
	for actor: Variant in p.states:
		if not D.IDs.valid_id(actor) or not p.states[actor] is Dictionary or p.states[actor].is_empty() or p.states[actor].size() > 128: return fail("Bounded living recipient conditions required.")
		for id: Variant in p.states[actor]:
			var r: Variant = p.states[actor][id]
			if not D.keys(r,["id","order","profile","model","signature","source","state","next_ms","next_fraction","remaining","sequence","knowledge"]) or id != r.id or seen.has(id) or not D.N.integer(r.order,1,p.serial) or id != "condition-"+str(int(r.order)) or not D.IDs.valid_id(r.profile) or not r.signature is String or r.signature.length() != 64 or r.state not in ["waiting","active","residual"] or not TimedNative.timestamp(r.next_ms) or not D.N.integer(r.next_fraction,0,999999999999) or not D.N.integer(r.remaining,-1,1000000) or not D.N.integer(r.sequence,0,9007199254740990) or r.knowledge not in ["hidden","symptomatic","identified"]: return fail("Invalid current illness identity, phase or knowledge.")
			if not r.source is Dictionary or r.source.get("kind") not in ["spell","physical"] or not D.IDs.valid_id(r.source.get("caster")) or not D.IDs.valid_id(r.source.get("effect")): return fail("Stable original exposure attribution required.")
			if r.source.kind == "spell":
				if not D.keys(r.source,["kind","caster","spell","cast","effect"]) or not D.IDs.valid_id(r.source.spell) or not D.IDs.valid_id(r.source.cast): return fail("Stable original spell exposure required.")
			else:
				if not D.keys(r.source,["kind","caster","attack","component","effect","contact","contact_signature"]) or not D.IDs.valid_id(r.source.attack) or not D.IDs.valid_id(r.source.component) or not D.IDs.valid_id(r.source.contact) or not r.source.contact_signature is String: return fail("Stable original physical exposure required.")
				var bound: Dictionary = a.contacts.binding(r.source.contact)
				if not bound.ok or bound.value.model != r.source.effect or bound.signature != r.source.contact_signature: return fail("Required creature exposure mapping changed.")
			var profile: Dictionary = a.profile(r.profile)
			if not profile.ok or profile.value != r.model or profile.signature != r.signature: return fail("Required current condition profile is absent or changed.")
			var model: Dictionary = a.model(r.source.effect)
			if not model.ok or not model.value.profiles.has(r.profile): return fail("Required original exposure provider no longer supports this condition.")
			if bool(r.model.until_cured) != (int(r.remaining) == -1) or (r.state == "waiting" and int(r.sequence) != 0) or (r.state != "waiting" and int(r.sequence) == 0) or (r.state == "residual" and (r.model.completion != "residual" or int(r.remaining) != 0 or int(r.next_ms) != Calendar.MAX or int(r.next_fraction) != 0)) or (r.state != "residual" and int(r.remaining) == 0): return fail("Condition lifetime and phase disagree.")
			if not r.model.until_cured and (int(r.sequence)+int(r.remaining) < int(r.model.ticks[0]) or int(r.sequence)+int(r.remaining) > int(r.model.ticks[1])): return fail("Current finite progression disagrees with its retained lifetime.")
			if r.model.clock == "gameplay":
				var rate: Dictionary = a._core.get_ref().calendar.definitions.query("time.calendar","policy","world")
				if not rate.ok or int(round(float(rate.record.value.rate)*1000000)) != int(p.rate_units): return fail("Gameplay illness timers require their original normal calendar rate.")
			seen[id] = true
	return {"ok":true}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/conditions",{})
	if p.is_empty(): return fail("Required ordinary condition owner state is missing.")
	var checked := save_validate(p)
	if not checked.ok: return checked
	var chars: Dictionary = payloads.get("base/character",{}).get("records",{})
	var damage: Dictionary = payloads.get("base/active-effects",{}).get("damage",{})
	var now: int = int(payloads.get("base/time",{}).get("timestamp","0"))
	for actor: String in p.states:
		if not chars.has(actor) or int(chars[actor].record.current.health) <= 0: return fail("Conditions require their current living recipient.")
		for r: Dictionary in p.states[actor].values():
			if r.state != "residual" and int(r.next_ms)+(1 if int(r.next_fraction) > 0 else 0) <= now: return fail("Settle every due condition event before native capture.")
			var has_residue := false
			for d: Dictionary in damage.get(actor,{}).values():
				if d.source.kind == "condition" and d.source.id == r.id: has_residue = true
			if r.state == "residual" and not has_residue: return fail("Empty poison residue must be released before capture.")
	for actor: String in damage:
		for d: Dictionary in damage[actor].values():
			if d.source.kind != "condition": continue
			var r: Dictionary = p.states.get(actor,{}).get(d.source.id,{})
			if r.is_empty() or d.source.profile != r.profile or d.source.signature != r.signature: return fail("Orphaned or changed condition attribute source.")
	return {"ok":true}
func save_restore_dependencies(p: Dictionary) -> Dictionary:
	var refs := []
	for actor: String in p.states: refs.append({"participant":"base/character","scope":"character","kind":"actor","id":actor})
	return {"ok":true,"identities":[],"references":refs,"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact current condition reconstruction required.")
	if packet.phase == "hydrate":
		if not a._states.is_empty() or not a.capture_ready(): return fail("Retire previous condition scope before hydration.")
		a._scope = packet.ticket.scope; a._states = packet.payload.states.duplicate(true)
		for records: Dictionary in a._states.values():
			for r: Dictionary in records.values():
				for key: String in ["order","next_ms","next_fraction","remaining","sequence"]: r[key] = int(r[key])
		a._serial = int(packet.payload.serial); a._revision = int(packet.payload.revision); a.rebuild_index()
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link": return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported condition reconstruction phase.")

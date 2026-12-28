extends RefCounted
## Current ITEM utility contents only. Knowledge/lifetime remain in ITEM records.
const VERSION := "item-utility-native-v1"
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var _owner: WeakRef
var _published := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func retire() -> void: _published.clear()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_item_utility_native","reason":reason}
func save_revision(_scope: String) -> String: return Hash.digest([_owner.get_ref()._stored,_owner.get_ref()._expiry])
func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a.core()
	if not c._save_capture or request.get("session") != c.snapshot().session or not a.capture_ready(): return fail("Current settled ITEM utility capture required.")
	return {"ok":true,"payload":{"schema":VERSION,"souls":a._stored.duplicate(true)}}
func save_validate(payload: Dictionary) -> Dictionary:
	if not Plain.plain(payload) or not D.keys(payload,["schema","souls"]) or payload.schema != VERSION or not payload.souls is Dictionary: return fail("Current ITEM utility schema required.")
	for key: String in payload.souls:
		var r: Variant = payload.souls[key]
		if not D.keys(r,["item","soul","definition","value"]) or not D.IDs.valid_id(r.soul) or not _owner.get_ref().authority().collections._valid_id(r.item) or key != _owner.get_ref().authority().collections._key(r.item): return fail("Invalid individual soul container identity.")
		var read: Dictionary = _owner.get_ref().core().magic.definitions.query("magic.objects","profiles",r.soul)
		if not read.ok or read.record.value.kind != "soul" or Hash.digest(read.record.value) != r.definition or not D.N.equal_input(read.record.value.value,r.value): return fail("Required stored soul definition changed.")
	return {"ok":true}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var p: Dictionary = payloads.get("base/item-utility",{})
	var checked := save_validate(p)
	if not checked.ok: return checked
	var records := {}
	for r: Dictionary in payloads.get("base/item",{}).get("possessions",[]):
		var key: String = a.authority().collections._key(r.id)
		records[key] = r
		if r.state.summoned:
			if int(r.state.expiry) <= int(payloads.get("base/time",{}).get("timestamp","0")): return fail("An expired temporary possession cannot be restored as current.")
			var valid: Dictionary = a.temporary_valid(r)
			if not valid.ok: return valid
	for key: String in p.souls:
		var r: Dictionary = records.get(key,{})
		if not r.is_empty() and r.condition>0 and not a.authority().enchantments.artifact(r,"star").is_empty(): continue
		if r.is_empty() or r.quantity != 1 or r.kind != "soul-container": return fail("Stored soul lacks its individual ITEM container.")
		if r.state.provenance.get("contained-soul",r.state.provenance.get("stock-soul",""))!="": return fail("A filled trap cannot also hold a live capture.")
		var profile: Dictionary = a.authority()._profile(r.profile)
		if not profile.ok or profile.profile.kind != "utility-supply" or int(p.souls[key].value.strength) > int(profile.profile.supply.capacity): return fail("Stored soul exceeds its actual container policy.")
	return {"ok":true}
func save_restore_dependencies(_p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[],"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a.core()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact ITEM utility reconstruction required.")
	if packet.phase == "hydrate":
		var checked := save_validate(packet.payload)
		if not checked.ok or not a._stored.is_empty(): return fail("Clean compatible ITEM utility owner required.")
		a._stored = packet.payload.souls.duplicate(true); _published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link" and _published == packet.ticket:
		for key in a._stored:
			if not a.authority()._possessions.has(key): return fail("Restored soul container is absent.")
		_published.clear(); return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported ITEM utility reconstruction phase.")

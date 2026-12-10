extends RefCounted
## Persistent SAVE participant; delegates writes to the current LOC incarnation.
const Data = preload("res://scripts/data/mechanisms.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var _assembly: WeakRef
func _init(assembly: Node) -> void: _assembly = weakref(assembly)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_native_mechanisms","reason":reason}
func save_revision(_scope: String) -> String:
	var owner: Node = _assembly.get_ref().mechanism_owner()
	return str(owner.revision) if owner != null else "absent"
func save_capture(request: Dictionary) -> Dictionary:
	var a: Node = _assembly.get_ref(); var owner: Node = a.mechanism_owner()
	if not a.core._save_capture or a.core.gates.simulation() or owner == null or owner.scope() != request.get("session"): return fail("Actual gated current LOC capture required.")
	var status: Dictionary = owner.save_status()
	return {"ok":true,"payload":owner.snapshot(),"labels":{}} if status.ok else fail(status.reason)
func save_validate(payload: Dictionary) -> Dictionary:
	if not preload("res://scripts/save/bounded_json.gd").plain(payload) or payload.size() != 6 or payload.get("schema") != "mechanisms-native-v1" or not payload.get("layout") is String or not payload.get("visit") is String or payload.visit.is_empty() or not payload.get("definition") is String or not payload.get("records") is Dictionary or payload.records.size() > 1024 or payload.get("rules") != _assembly.get_ref().core.formulas.persistence_compatibility(["loc."]): return fail("Complete required LOC visit, current-state and formula policy payload required.")
	for key: String in payload.records:
		var r: Variant = payload.records[key]
		if not r is Dictionary or r.size() != 5 or not r.get("definition") is String or not N.integer(r.get("lock"),0,1000000) or (r.get("failed_skill") != null and not N.integer(r.failed_skill,-1000000,1000000)) or typeof(r.get("open")) != TYPE_BOOL or typeof(r.get("pending")) != TYPE_BOOL or (r.pending and r.open): return fail("Invalid lock/pose/failed-skill/pending state: "+key)
	var a: Node = _assembly.get_ref()
	var layout: Dictionary = a.layouts.location_inputs(a.registry,payload.layout)
	if not layout.ok: return layout
	var admission: Dictionary = a.registry.query(Data.DOMAIN,"layouts",payload.layout.get_slice("#",1))
	var expected := {}
	if admission.ok:
		if admission.record.value.layout != payload.layout: return fail("Layout mechanism identity differs.")
		var read: Dictionary = a.registry.query(Data.DOMAIN,"profiles",admission.record.value.profile)
		if not read.ok: return fail("Required mechanism policy absent.")
		var secrets := {}
		for s: Dictionary in admission.record.value.secrets: secrets[s.key] = s
		var blocks := {}
		var resource_identities := {}
		var source_records := {}
		for p: Dictionary in layout.data.placements:
			if p.context != "dungeon": continue
			if not blocks.has(p.block): blocks[p.block] = a.layouts.decode_block(a.registry,p.block)
			var block: Dictionary = blocks[p.block]
			if not block.ok: return block
			for record: Dictionary in block.definition.records:
				var key: String = p.id+"/"+record.id
				source_records[key] = {"record":record,"context":block.content_context}
				if record.get("door_metadata",{}).get("candidate",false) or secrets.has(key):
					var resource_key := Hash.digest(record.get("resource",{"model_id":record.get("model_id")}))
					if not resource_identities.has(resource_key):
						var request: Dictionary = record.duplicate(true); request.content_context = block.content_context
						var resource: Dictionary = a.layouts.classic_resource(request)
						if not resource.ok: return resource
						var provenance: Dictionary = resource.value.provenance() if resource.has("value") else resource.get("provenance",{})
						resource_identities[resource_key] = preload("res://scripts/loc/mechanisms.gd").resource_identity(provenance)
					var identity := {"layout":layout.identity,"placement":p.id,"record":record.id}
					expected[key] = Hash.digest([identity,record,resource_identities[resource_key],admission.record.value.overrides.get(key,{}),secrets.get(key,{}),read.record.value,admission.record.identity,read.record.identity])
					if secrets.has(key):
						var state: Dictionary = payload.records.get(key,{})
						if state.get("lock",0) != 0 or state.get("failed_skill") != null or state.get("pending",false) or (int(record.get("action",{}).get("kind",0)) == 30 and state.get("open",false)): return fail("Non-door mechanism cannot inherit door/control state: "+key)
		for s: Dictionary in secrets.values():
			for contact: Dictionary in s.sweep_contacts:
				var peer: Dictionary = source_records.get(contact.key,{})
				if peer.is_empty() or Hash.digest(peer.record) != contact.record_sha256: return fail("Required authored sweep contact changed: "+contact.key)
				var request: Dictionary = peer.record.duplicate(true); request.content_context = peer.context
				var resource: Dictionary = a.layouts.classic_resource(request)
				if not resource.ok: return resource
				var provenance: Dictionary = resource.value.provenance() if resource.has("value") else resource.get("provenance",{})
				if provenance.get("sha256") != contact.resource_sha256: return fail("Required authored sweep geometry changed: "+contact.key)
	if expected.size() != payload.records.size(): return fail("Required saved mechanism binding count changed: "+str(expected.size())+" / "+str(payload.records.size()))
	for key: String in expected:
		if not payload.records.has(key) or payload.records[key].definition != expected[key]: return fail("Required saved mechanism definition changed: "+key)
	if (Hash.digest(expected) if not expected.is_empty() else "") != payload.definition: return fail("Required mechanism binding-set fingerprint differs.")
	return {"ok":true}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var world: Dictionary = payloads.get("base/world",{})
	var state: Dictionary = payloads.get("base/mechanisms",{})
	if world.get("layout") != state.get("layout") or world.get("visit",{}).get("id") != state.get("visit"): return fail("Saved WORLD/LOC layout or visit differs.")
	if world.get("scenario",{}).get("capability") == "dungeon-doors-native-v1" and state.get("records",{}).is_empty(): return fail("Door capability requires actual door state.")
	return {"ok":true}
func save_restore_dependencies(_payload: Dictionary) -> Dictionary: return {"ok":true,"identities":[],"references":[],"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary: return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["hydrate","link"]}
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: Node = _assembly.get_ref()
	if not a.core.reconstruction.participant_current(self,packet): return fail("Exact LOC reconstruction phase required.")
	var owner: Node = a.mechanism_owner()
	if owner == null: return fail("Required reconstructed mechanism geometry absent.")
	var result: Dictionary = owner.hydrate(self,packet) if packet.phase == "hydrate" else {"ok":owner.definition == packet.payload.definition,"linked":true}
	if packet.phase == "hydrate": result.identities = []
	return result.merged({"request":packet},true)

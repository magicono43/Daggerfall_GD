extends RefCounted
## Validated effective placed-source bindings, owned by the existing LOC layout.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
static func guard_matches(s: Dictionary, record: Dictionary, block: Dictionary) -> bool:
	var source: Dictionary = block.get("definition",{}).get("environment_observation",{}).get("source_input",{})
	return record.get("type") == "flat" and record.get("marker_purpose") == s.role and N.equal_input(record.get("transform"),s.guard.transform) and (source.is_empty() if not s.guard.has("payload_sha256") else source.get("payload_sha256") == s.guard.payload_sha256)
static func prepare(input: Dictionary, bindings: Dictionary, blocks: Dictionary) -> Dictionary:
	var sources := {}
	for s: Dictionary in input.data.get("treasure",[]):
		if not s.enabled: continue
		var b: Dictionary = bindings.get(s.placement+"/"+s.record,{})
		var block: Dictionary = blocks.get(s.guard.block,{})
		var r: Dictionary = b.get("record",{})
		if b.is_empty() or block.is_empty() or b.definition != block.identity or not guard_matches(s,r,block):
			return {"ok":false,"kind":"incompatible_treasure_source","reason":"Required source definition, role, pose or payload guard changed.","referring":s.placement+"/"+s.record}
		# No byte offset, source coordinate, content digest or container allocation
		# participates in stable identity. Guards remain separately replaceable.
		var identity := {"layout":input.identity.duplicate(true),"placement":s.placement,"record":s.record,"role":s.role}
		var id := "treasure-"+Hash.digest(identity)
		sources[id] = {"id":id,"identity":identity,"definition":Hash.digest(s),"declaration":s.duplicate(true),"position":b.transform.origin,"basis":b.transform.basis}
	return {"ok":true,"sources":sources}

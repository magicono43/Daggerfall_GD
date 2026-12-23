extends RefCounted
## DATA-only connections for classic dungeons. RDB placement is independent of
## dungeon gameplay approval. A discovered gate must never resume another visit.
const Placement = preload("res://scripts/data/layout_placements.gd")
const VERSION := "classic-dungeon-portal-v1"

static func resolve(owner: RefCounted, registry: RefCounted, site: String, doors: RefCounted) -> Dictionary:
	var mapping: Dictionary = owner._locations[site.get_slice("#",1)]
	var stream: Dictionary = owner.classic.read_record("MAPS.BSA",{"ordinal":int(mapping.region)*4+1})
	if not stream.ok: return stream
	var dungeon := Placement.dungeon(stream.bytes,int(mapping.location_id),stream.source)
	if not dungeon.ok: return dungeon
	var result := {"ok":true,"schema":VERSION,"site":site,"present":dungeon.present,"placements":[],
		"starts":[],"entries":[],"exits":[],"connected":false,"playable":false}
	if not dungeon.present: return result
	for p: Dictionary in dungeon.placements:
		var address := "dungeon/"+str(int(p.source_ordinal))
		if not mapping.placements.has(address) or not owner._index.names.has(p.block_name):
			return owner.F.fail("Missing mapped dungeon occurrence.",site,address,p.block_name)
		p.id = mapping.placements[address]
		p.block = owner._index.names[p.block_name]
		result.placements.append(p)
		if not p.starting_block: continue
		var block: Dictionary = owner.decode_block(registry,p.block)
		if not block.ok: return block
		if block.definition.format != "RDB": return owner.F.fail("Required RDB replacement changed format.",site,p.id)
		var read: Dictionary = owner.lookup(registry,p.block)
		var payload: String = read.record.value.get("input",{}).get("payload_sha256","") if read.record.value.data.mode == "classic-source" else ""
		for r: Dictionary in block.definition.records:
			var guard := {"transform":r.transform,"payload_sha256":payload}
			var record := {"placement":p.id,"block":p.block,"record":r.id,"guard":guard}
			match r.get("marker_purpose",""):
				"dungeon-start","dungeon-entrance":
					guard.texture = r.texture
					if r.marker_purpose == "dungeon-start": result.starts.append(record)
					else: result.entries.append(record)
			if r.type != "model" or r.has("resource"): continue
			var model: Dictionary = doors.planes(owner,r,{})
			if not model.ok: return model
			guard.model_sha256 = model.sha
			record.model_id = r.model_id
			for plane: Dictionary in model.planes:
				if plane.role == "exit": result.exits.append(record.merged({"plane":plane.index}))
	# Preserve every alternate. Multiple starts or exits need explicit
	# authoring instead of silently selecting the first from the array.
	result.connected = result.starts.size() == 1 and result.exits.size() == 1
	return result

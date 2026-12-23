extends RefCounted
## DATA-only connections for classic dungeons. RDB placement is independent of
## dungeon gameplay approval. A discovered gate must never resume another visit.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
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
	result.location_id = dungeon.header.location_id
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
				if plane.role != "exit": continue
				var normal: Vector3 = Frame.pose(r.transform).basis*plane.normal
				var center: Vector3 = Frame.pose(r.transform)*plane.center
				result.exits.append(record.merged({"plane":plane.index,"forward":[normal.x,normal.y,normal.z],
					"center":[center.x,center.y,center.z]}))
	# PlayerEnterExit faces the nearest dungeon exit in the starting block.
	# Keep other original doors available as exits, each returning to the
	# same selected exterior. Do not substitute a new-game entrance marker.
	result.connected = result.starts.size() == 1 and not result.exits.is_empty()
	if result.connected:
		var origin := Frame.pose(result.starts[0].guard.transform).origin
		result.exits.sort_custom(func(a: Dictionary,b: Dictionary):
			return origin.distance_squared_to(Frame.vector(a.center)) < origin.distance_squared_to(Frame.vector(b.center)))
	return result

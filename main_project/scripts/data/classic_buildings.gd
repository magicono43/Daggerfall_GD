extends RefCounted
## Derive occurrence-scoped templates and links. No runtime state or mesh cache.
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const PROVENANCE := {"source":"Published MAPS / BLOCKS / ARCH3D, DFU 1.1.1 RMBLayout and PlayerEnterExit"}
var _models := {}

func build(owner: RefCounted, registry: RefCounted, plan: Dictionary, p: Dictionary) -> Dictionary:
	var read: Dictionary = owner.decode_block(registry,p.block,true)
	if not read.ok: return read
	var block: Dictionary = read.definition
	var result := derive(block,plan.input.data.location_assembly,p,plan.header.dungeon,func(r: Dictionary,g: Dictionary): return planes(owner,r,g))
	return assign_metadata(owner,registry,plan,p,block,result)

static func assign_metadata(owner: RefCounted, registry: RefCounted, plan: Dictionary, p: Dictionary, block: Dictionary, result: Dictionary) -> Dictionary:
	if not result.ok: return result
	var indexed := _index_through(owner,registry,plan,p,block)
	if not indexed.ok: return indexed
	for id: String in result.metadata:
		result.metadata[id] = plan.metadata[p.id][id]
	return result

static func derive(block: Dictionary, assembly: Dictionary, p: Dictionary, dungeon: int, read_planes: Callable) -> Dictionary:
	var doors := {"schema":"location-doorways-v1","interiors":[],"links":[]}
	var result := {"ok":true,"doorways":doors,"people":[],"staff":{},"models":[],"issues":[],"metadata":{},"portals":[]}
	var declarations: Dictionary = assembly.get("doorways",{})
	var declared := {}
	for item: Dictionary in declarations.get("interiors",[]):
		if item.placement != p.id: continue
		doors.interiors.append(item)
		declared[item.building] = item.id
		# Preserve the complete declared inventory. Missing people must still
		# fail the selected room's guard, including independent room aliases.
		for person: Dictionary in assembly.streets.people:
			if person.interior == item.id: result.people.append(person)
	for link: Dictionary in declarations.get("links",[]):
		if link.exterior.placement == p.id: doors.links.append(link)
	var guards := {}
	for guard: Dictionary in assembly.streets.models:
		if guard.placement == p.id: guards[guard.record] = guard
	var groups := {}
	for b: Dictionary in block.building_inputs.values():
		groups[b.id] = {"exterior":[],"interior":[],"markers":[],"people":[]}
	for r: Dictionary in block.records:
		var group: Dictionary = groups.get(r.get("building_id",""),{})
		if r.type == "person":
			if r.record_context == "exterior": result.people.append(_person(r,""))
			else:
				group.people.append(r)
				# Keep just the immutable inputs used by NPC.plan, including
				# authored room aliases. No geometry or detached block copies.
				var person := {"id":r.id,"flags":r.flags,"faction_id":r.faction_id,
					"resource":r.resource if r.has("resource") else [r.texture.archive,r.texture.record]}
				if r.has("address"): person.address = r.address
				if not result.staff.has(r.building_id): result.staff[r.building_id] = {}
				result.staff[r.building_id][r.id] = person
		if r.type == "flat" and r.record_context == "interior" and r.texture.archive == 199 and r.texture.record == 8:
			group.markers.append(Frame.pose(r.transform).origin)
		if r.type != "model" or r.has("resource"): continue
		if not guards.has(r.id) and r.model_id == 162: guards[r.id] = ambiguous_model(p.id,r.id)
		var generated := not group.is_empty() and not declared.has(r.building_id)
		if not generated and (r.record_context != "exterior" or dungeon == 255): continue
		var model: Dictionary = read_planes.call(r,guards.get(r.id,{}))
		if not model.ok: return model
		for plane: Dictionary in model.planes:
			var endpoint := {"placement":p.id,"record":r.id,"plane":plane.index,
				"guard":{"transform":r.transform,"payload_sha256":p.payload,"model_sha256":model.sha}}
			if plane.role == "entry" and r.record_context == "exterior":
				endpoint.block = p.block
				result.portals.append(endpoint)
			elif plane.role == "building" and generated:
				group[r.record_context].append({"position":Frame.pose(r.transform)*plane.center,"endpoint":endpoint})
	result.models = guards.values()
	for b: Dictionary in block.building_inputs.values():
		var group: Dictionary = groups[b.id]
		var id: String = declared.get(b.id,"rmb-"+p.id.trim_prefix("placement-")+"-"+b.id.trim_prefix("building-"))
		if not declared.has(b.id):
			if group.exterior.is_empty() or group.interior.is_empty():
				if not group.exterior.is_empty() or not group.interior.is_empty():
					result.issues.append({"building":b.id,"outside":group.exterior.size(),"inside":group.interior.size()})
				continue
			doors.interiors.append({"id":id,"placement":p.id,"building":b.id,"parent":b.transform,"provenance":PROVENANCE})
			_pair(doors,id,group)
			for person: Dictionary in group.people:
				result.people.append(_person(person,id))
		result.metadata[b.id] = true
	return result

# Consume MAPS names in southwest-first order even when streaming starts
# in the northeast. Header-only reads stop at the requested placement.
# Retain the small keyed results, never a decoded block or its resources.
static func _index_through(owner: RefCounted, registry: RefCounted, plan: Dictionary, p: Dictionary, selected: Dictionary) -> Dictionary:
	if not plan.has("metadata"):
		plan.metadata = {}
		plan.pool = {}
		plan.counts = {}
		for row: Dictionary in plan.input.data.exterior.buildings:
			var kind := int(row.building_type)
			if not plan.pool.has(kind): plan.pool[kind] = []
			plan.pool[kind].append(row)
	var order: Array = plan.input.data.location_assembly.streets.blocks
	while not plan.metadata.has(p.id):
		if plan.metadata.size() >= order.size(): return owner.F.fail("Placement outside declared grid.",p.block,p.id)
		var prior: Dictionary = order[plan.metadata.size()]
		if not plan.headers.has(prior.block):
			var definition := selected
			if prior.block != p.block:
				var read: Dictionary = owner.street_headers(registry,prior)
				if not read.ok: return read
				definition = read.definition
			var entries := {}
			for b: Dictionary in definition.building_inputs.values():
				if not b.get("metadata",{}).has_all(["building_type","faction_id","name_seed","quality"]):
					return owner.F.fail("Incomplete building source.",prior.block,b.id)
				entries[b.id] = b.metadata
			plan.headers[prior.block] = {"list":entries,"authored":definition.get("mode") == "authored"}
		var header: Dictionary = plan.headers[prior.block]
		var assignments := {}
		for id: String in header.list:
			var metadata: Dictionary = header.list[id]
			var kind := int(metadata.building_type)
			var rank: int = plan.counts.get(kind,0)
			plan.counts[kind] = rank+1
			var pool: Array = plan.pool.get(kind,[])
			if not header.authored and kind in Streets.NAMED and rank < pool.size():
				metadata = pool[rank]
			assignments[id] = metadata
		plan.metadata[prior.id] = assignments
	return {"ok":true}

static func ambiguous_model(placement: String, record: String) -> Dictionary:
	# Pin DFU's first directory entry only.
	return {"id":162,"ordinal":5610,"placement":placement,"record":record,
		"sha256":"c677ada332a5193bacda3f4b5c9b18172f8e05596f81a7f5bb85778e3addbe16"}

static func _person(r: Dictionary, interior: String) -> Dictionary:
	return {"record":r.id,"interior":interior,"texture":r.resource if r.has("resource") else [r.texture.archive,r.texture.record],"faction":r.faction_id}

static func _nearest(points: Array, target: Vector3) -> Dictionary:
	var best := {}
	var distance := INF
	for point: Dictionary in points:
		var d := target.distance_squared_to(point.position)
		if d < distance:
			best = point
			distance = d
	return best

static func _pair(doors: Dictionary, id: String, group: Dictionary) -> void:
	# Both sets of model poses are building-local. Never compare a translated
	# world position with an interior-local door. Source order breaks exact ties.
	var used := {}
	var markers: Array = group.markers.map(func(v: Vector3): return {"position":v})
	for outside: Dictionary in group.exterior:
		var target: Vector3 = outside.position if markers.is_empty() else _nearest(markers,outside.position).position
		var inside := _nearest(group.interior,target)
		var endpoint: Dictionary = inside.endpoint
		var key := "%s-%d" % [endpoint.record,endpoint.plane]
		var name := "%s-%s-%d" % [id,outside.endpoint.record,outside.endpoint.plane]
		if used.has(key):
			doors.links.append({"id":name,"entry_alias_of":used[key],"exterior":outside.endpoint,"provenance":PROVENANCE})
		else:
			used[key] = name
			doors.links.append(_link(id,name,outside.endpoint,endpoint))
	for inside: Dictionary in group.interior:
		var key := "%s-%d" % [inside.endpoint.record,inside.endpoint.plane]
		if used.has(key): continue
		var link := _link(id,id+"-return-"+key,_nearest(group.exterior,inside.position).endpoint,inside.endpoint)
		link.return_only = true
		doors.links.append(link)

static func _link(id: String, name: String, outside: Dictionary, inside: Dictionary) -> Dictionary:
	return {"id":name,"interior":id,"exterior":outside,"exit":inside,"landing":{"from_plane":true},
		"provenance":PROVENANCE}

func planes(owner: RefCounted, r: Dictionary, guard: Dictionary) -> Dictionary:
	var key := "%d/%d/%s" % [r.model_id,guard.get("ordinal",-1),guard.get("sha256","")]
	if _models.has(key): return _models[key]
	var raw: Dictionary = owner.classic.read_record("ARCH3D.BSA",int(r.model_id) if guard.is_empty() else {"ordinal":int(guard.ordinal)})
	if not raw.ok: return raw
	var result := inspect_planes(raw,r,guard,key)
	if result.ok: _models[key] = result
	return result

static func inspect_planes(raw: Dictionary, r: Dictionary, guard: Dictionary, key: String) -> Dictionary:
	var bytes: PackedByteArray = raw.bytes
	var bad := {"ok":false,"kind":"incompatible_binding","reason":"Malformed door source or model guard mismatch "+key}
	if bytes.size() < 64 or raw.identity != r.model_id: return bad
	var result := {"ok":true,"sha":"","planes":[]}
	var count := bytes.decode_s32(8)
	var at := bytes.decode_s32(60)
	var start := bytes.decode_s32(48)
	var points := bytes.decode_s32(4)
	if count <= 0 or at < 64 or start < 64 or points <= 0 or start+12*points > bytes.size(): return bad
	var stride := 3 if bytes.slice(0,4).get_string_from_ascii() == "v2.5" else 1
	# Inspect only the plane directory and doorway vertices here. LOC validates
	# full model, topology, transform and payload on each required surface.
	for index in count:
		if at+8 > bytes.size(): return bad
		var n := bytes[at]
		var texture := bytes.decode_u16(at+2)
		var archive := texture >> 7
		at += 8
		if n < 3 or at+n*8 > bytes.size(): return bad
		var role := ""
		if archive%100 == 74: role = "building"
		elif archive%100 == 95: role = "exit"
		elif (archive != 156 and archive%100 == 56) or (archive == 331 and (texture&127) > 0): role = "entry"
		if not role.is_empty():
			var center := Vector3.ZERO
			for i in n:
				var offset := bytes.decode_s32(at+i*8)*stride
				if offset < 0 or offset%12 != 0 or offset >= points*12: return bad
				var pos := start+offset
				center += Frame.model_point([bytes.decode_s32(pos),bytes.decode_s32(pos+4),bytes.decode_s32(pos+8)])
			var normal := bytes.decode_s32(52)+index*12
			if normal < 64 or normal+12 > bytes.size(): return bad
			var forward := Frame.normal([bytes.decode_s32(normal),bytes.decode_s32(normal+4),bytes.decode_s32(normal+8)])
			result.planes.append({"index":index,"center":center/n,"role":role,"normal":forward})
		at += n*8
	if not result.planes.is_empty() or not guard.is_empty(): result.sha = preload("res://scripts/data/actor_input_formats.gd").sha256(bytes)
	if not guard.is_empty() and result.sha != guard.sha256: return bad
	return result

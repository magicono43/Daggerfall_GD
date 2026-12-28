extends RefCounted
## One search or validation pass. Never stage a scene or retain decoded blocks.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Spec = preload("res://scripts/quest/place_spec.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var registry: RefCounted
var layouts: RefCounted
var blocks := {}
var plans := {}
var decoded := 0
var incomplete := false
var candidates := 0
var _doors := preload("res://scripts/data/classic_buildings.gd").new()

# Only detached reads from finished winners, before the publication decision.
class Candidate:
	var read: Callable
	var ticket: int
	var routes := {}
	var spell: Callable
	var slots := {}
	var slot_sources := {}
	var geography := false
	var settlements := []
	func content_ticket() -> int: return ticket
	func query(domain: String, path: String, key: String) -> Dictionary:
		return read.call(domain,path,key)

func _init(source: RefCounted, layout_owner: RefCounted) -> void:
	registry = source
	layouts = layout_owner

func lookup(domain: String, id: String) -> Dictionary:
	return registry.query(domain,id.get_slice("#",0),id.get_slice("#",1)).get("record",{}).get("value",{})

func geography(id: String) -> Dictionary:
	var row := lookup(Geo.DOMAIN,id)
	if row.get("kind")!="location": return {}
	var d: Dictionary = row.data
	return {"id":id,"region":d.region,"pixel":[int(d.position[0]),int(d.position[1])],"type":int(d.type),"dungeon":int(d.dungeon)}

func _plan(site: Dictionary, layout: String, dungeon: bool) -> Dictionary:
	var key := layout+("/dungeon" if dungeon else "/street")
	if plans.has(key): return plans[key] if plans[key].site==site.id else {}
	if plans.size()>=128 and not registry is Candidate:
		incomplete = true
		return {}
	var row := lookup("layout.inputs",layout)
	if row.get("kind")!="layout" or row.data.location!=site.id or layouts==null: return {}
	var data: Dictionary = row.data
	var result := {"site":site.id,"placements":{},"doors":data.get("location_assembly",{}).get("doorways",{}),"classic":data.mode=="classic-source"}
	var side := "dungeon" if dungeon else "exterior"
	if not result.classic:
		for p: Dictionary in data.placements:
			if p.context==side: result.placements[p.id] = p
	else:
		var mapping: Dictionary = layouts._locations.get(data.mapping,{})
		if mapping.is_empty() or layouts.classic==null: return {}
		var raw: Dictionary = layouts.classic.read_record("MAPS.BSA",{"ordinal":int(mapping.region)*4+int(dungeon)})
		if not raw.ok:
			incomplete = true
			return {}
		var read: Dictionary = layouts.P.dungeon(raw.bytes,int(mapping.location_id),raw.source) if dungeon else layouts.P.exterior(raw.bytes,int(mapping.pitem_offset),raw.source)
		if not read.ok:
			incomplete = true
			return {}
		if not dungeon:
			var assembly: Dictionary = data.get("location_assembly",{}).duplicate(true)
			var street_blocks := []
			if not assembly.has("streets"): assembly.streets = {"models":[],"people":[],"blocks":street_blocks}
			result.generated = {"input":{"data":{"location_assembly":assembly,"exterior":read}},"headers":{},"header":{"dungeon":site.dungeon}}
			result.blocks = street_blocks
		for p: Dictionary in read.placements:
			var name_: String = p.block_name if dungeon else layouts.rmb_name(layouts._index.names,p.block_name)
			p.id = mapping.placements.get(side+"/"+str(int(p.source_ordinal)),"")
			p.block = layouts._index.names.get(name_,"")
			if p.id.is_empty() or p.block.is_empty():
				incomplete = true
				return {}
			result.placements[p.id] = p
			if not dungeon:
				var winning := lookup("layout.inputs",p.block)
				p.payload = winning.get("input",{}).get("payload_sha256","") if winning.data.mode=="classic-source" else ""
				result.blocks.append(p)
	plans[key] = result
	return result

func _block(id: String) -> Dictionary:
	if blocks.has(id): return blocks[id]
	# Never draw from a truncated population. Authors can narrow a costly tier.
	if decoded>=128 and not registry is Candidate:
		incomplete = true
		return {}
	var read: Dictionary = layouts.decode_block(registry,id)
	if not read.ok:
		incomplete = true
		return {}
	decoded += 1
	var index := {"records":{},"buildings":read.definition.get("building_inputs",{}),"payload":lookup("layout.inputs",id).get("input",{}).get("payload_sha256","")}
	for rec: Dictionary in read.definition.records:
		if rec.get("marker_purpose","") in ["quest","quest-item","fixed-enemy","random-enemy"]:
			index.records[rec.id] = rec
	blocks[id] = index
	return index

func _slot(plan: Dictionary, b: Dictionary, slot: Dictionary, role: String) -> Dictionary:
	if slot.has("point"):
		return {"mode":"point","position":slot.point,"frame":Frame.FRAME}
	# A shared RMB interior can occur at different placements in each
	# settlement. Resolve relative to the actual matched building.
	var pid: String = b.room[2] if b.kind=="building" and slot.placement=="interior-placement" else slot.placement
	var p: Dictionary = plan.placements.get(pid,{})
	if p.is_empty(): return {}
	var block := _block(p.block)
	var r: Dictionary = block.get("records",{}).get(slot.record,{})
	if r.is_empty(): return {}
	var replace: bool = slot.get("replace",false)
	if replace:
		if r.marker_purpose not in ["fixed-enemy","random-enemy"]: return {}
	elif r.marker_purpose!=("quest-item" if role=="item" else "quest"): return {}
	var pose := Frame.pose(r.transform)
	if b.kind=="building":
		if r.record_context!="interior" or r.building_id!=b.room[3] or p.id!=b.room[2]: return {}
	else: pose = Frame.placement(p)*pose
	var at := pose.origin
	if not Frame.bounded(at) or (b.has("bounds") and not Spec.inside(b.bounds,at)): return {}
	return {"mode":"replace" if replace else "marker","placement":p.id,"block":p.block,"record":r.id,
		"purpose":r.marker_purpose,"position":[at.x,at.y,at.z],"frame":Frame.FRAME,
		"source":Hash.digest(r.transform),"guard":Hash.digest([p,block.payload,r.transform,r.marker_purpose])}

func _options(plan: Dictionary, b: Dictionary, spec: Dictionary) -> Dictionary:
	var options := {}
	for name in spec.get("links",{}):
		var link: Dictionary = spec.links[name]
		var choices := []
		for i in link.slots.size():
			var slot := _slot(plan,b,link.slots[i],link.role)
			if slot.is_empty(): continue
			slot.index = i
			slot.role = link.role
			slot.capacity = link.capacity
			choices.append(slot)
		if choices.is_empty(): return {}
		options[name] = choices
	return b.merged({"options":options})

func _entrance(site: Dictionary, b: Dictionary) -> bool:
	if not registry is Candidate:
		var found: Dictionary = registry.point_query("world.arrivals",{"site":site.id,"doorway":b.entrance})
		return found.ok and found.route.dungeon==b.layout
	if registry.routes.get(site.id+"/"+b.entrance)==b.layout: return true
	if not b.entrance.begins_with("rdb-") or site.id!=b.layout or not registry.routes.has("automatic"): return false
	var street := _plan(site,b.layout,false)
	if not street.get("classic",false): return false
	for p in street.placements.values():
		if not b.entrance.begins_with("rdb-"+p.id+"-"): continue
		var read: Dictionary = _doors.build(layouts,registry,street.generated,p)
		if not read.ok: return false
		for gate in read.portals:
			if b.entrance=="rdb-%s-%s-plane-%d"%[p.id,gate.record,gate.plane]:
				var routes := preload("res://scripts/data/classic_dungeon_portals.gd").resolve(layouts,registry,site.id,_doors)
				return routes.get("connected",false)
	return false

# Only ticket-validated, issuer-independent rows are reusable. The caller
# still checks current geography, reservations, marker and member identity.
func options(definition: Dictionary, role: String, index: int, site: Dictionary, origin: Dictionary) -> Array:
	if site.is_empty(): return []
	var frozen: Variant = definition.get("startup_sites",{}).get([role,index,site.id])
	if frozen!=null:
		candidates += 1
		return frozen
	var spec: Dictionary = definition.model.resources[role].site
	return expand(site,spec,spec.tiers[index],origin)

func expand(site: Dictionary, spec: Dictionary, t: Dictionary, origin: Dictionary) -> Array:
	candidates += 1
	if t.has("resolved") and not registry is Candidate: return t.resolved.get(site.id,[])
	var layout: String = spec.get("layout",site.id)
	var b := {"site":site.id,"region":site.region,"pixel":site.pixel,"kind":spec.kind,"layout":layout,
		"exclusive":spec.get("exclusive",false),"entrance":spec.get("entrance",""),"room":[]}
	if spec.has("room"): b.bounds = spec.room
	if spec.kind!="building":
		if spec.kind=="settlement" and site.type>2 and not spec.has("layout"): return []
		if spec.kind=="dungeon" and site.dungeon==255 and not spec.has("layout"): return []
		if t.has("type") and t.type!=(site.dungeon if spec.kind=="dungeon" else site.type): return []
		var plan := {}
		if spec.kind=="dungeon" and not spec.has("layout") and not spec.has("placement") and not spec.has("links") and b.entrance.is_empty() and not b.has("bounds"):
			var data := lookup("layout.inputs",layout)
			if data.get("kind")!="layout" or data.data.location!=site.id: return []
			if data.data.mode=="classic-source":
				var header: Dictionary = layouts._locations.get(data.data.mapping,{})
				if header.get("placements",{}).has("dungeon/0"): return [b.merged({"options":{}})]
				return []
		if spec.kind=="dungeon" or spec.has("layout"):
			plan = _plan(site,layout,spec.kind=="dungeon")
			if plan.is_empty() or plan.placements.is_empty() or (spec.has("placement") and not plan.placements.has(spec.placement)): return []
			if not b.entrance.is_empty() and not _entrance(site,b): return []
		var result := _options(plan,b,spec)
		return [] if result.is_empty() else [result]
	var plan := _plan(site,layout,false)
	if plan.is_empty(): return []
	var rows := []
	for pid in plan.placements:
		if spec.get("placement",pid)!=pid: continue
		if t.get("issuer",false) and (origin.get("room",[]).is_empty() or origin.room[2]!=pid): continue
		var p: Dictionary = plan.placements[pid]
		var doors: Dictionary = plan.doors
		var metadata := {}
		if plan.classic:
			var read: Dictionary
			if registry is Candidate:
				read = _doors.build(layouts,registry,plan.generated,p)
			else:
				if decoded>=128:
					incomplete = true
					return []
				read = registry.point_query("layout.inputs",{"op":"classic-unit","site":layout,"placement":pid})
			decoded += 1
			if not read.ok:
				incomplete = true
				return []
			doors = read.doorways
			metadata = read.metadata
		else:
			for building in _block(p.block).buildings.values(): metadata[building.id] = building.get("metadata",{})
		for door: Dictionary in doors.get("interiors",[]):
			if door.placement!=pid or spec.get("building",door.building)!=door.building or spec.get("interior",door.id)!=door.id: continue
			var room := [site.id,layout,pid,door.building,door.id]
			if t.get("issuer",false) and origin.get("room")!=room: continue
			var building: Dictionary = metadata.get(door.building,{})
			if building.is_empty() or (t.has("type") and building.get("building_type")!=t.type): continue
			if not doors.links.any(func(link): return link.interior==door.id and (b.entrance.is_empty() or link.id==b.entrance)): continue
			var result := _options(plan,b.merged({"room":room},true),spec)
			if not result.is_empty(): rows.append(result)
	return rows

extends RefCounted
## DEV-014. Inspect the selected winning MAPS and RMB records independently
## of live readiness. The route assertions use the actual production session.
const Loc = preload("res://scripts/loc/location_assembly.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const SITE := "packs/classic#place-04328"
const Mods = preload("res://tests/ph_crossing_mods.gd")
const EXTRA := "packs/crossroads#market"
const PATH := "packs/crossroads"
var site := SITE
var models := {}
var archives := {}
var failures := {}
var visible := {}
var details := []

func _diagonal(h: RefCounted) -> void:
	# The two rays from a restored room can differ by a few floating
	# point units along the common diagonal of the two door triangles.
	var a := Vector3(-2.85,0.025,3.05)
	var b := Vector3(-1.6,2.25,3.05)
	var c := Vector3(-1.6,0.025,3.05)
	var d := Vector3(-2.85,2.25,3.05)
	for i in range(-5,6):
		var p := Vector3(-2.225,1.1375+i*0.0000001,3.05)
		h.check("no crack on the exit diagonal "+str(i),true,Loc._on_triangle(p,a,b,c) or Loc._on_triangle(p,b,a,d))
	var beyond := c+Vector3.RIGHT*0.00001
	h.check("no aperture enlargement",false,Loc._on_triangle(beyond,a,b,c) or Loc._on_triangle(beyond,b,a,d))

const AUTO := "packs/classic#place-04329"

func _asymmetric(h) -> void:
	# Two entrances share the first exit. A second exit can return to the
	# street but must never validate as a third point of entry on restore.
	var placement := "placement-00000"
	var doors := {"interiors":[{"id":"room","building":"home","placement":placement}],"links":[]}
	var group := {"markers":[Vector3.ZERO],"interior":[],"exterior":[]}
	for side: String in ["interior","exterior"]:
		for i in 2:
			group[side].append({"position":Vector3.RIGHT*i,"endpoint":{"record":side,"placement":placement,"plane":i}})
	preload("res://scripts/data/classic_buildings.gd")._pair(doors,"room",group)
	var layout := {"location_assembly":{"doorways":doors}}
	var areas := preload("res://scripts/data/exterior_areas.gd")
	h.check("asymmetric doorway count",3,doors.links.size())
	if doors.links.size() != 3: return
	h.check("shared entrance retains independent hit",true,doors.links[1].get("entry_alias_of") == doors.links[0].id and areas.bound(layout,placement,"home",doors.links[1].id,"room"))
	h.check("secondary exit returns to nearest exterior",true,doors.links[2].get("return_only",false) and doors.links[2].exterior.plane == 1)
	h.check("return-only link cannot establish entry",false,areas.bound(layout,placement,"home",doors.links[2].id,"room"))

# Private previews exercise DATA's generation boundary. Streaming now
# supplies only access and the naming selector, not a roll for every door.
static func _preview(registry: RefCounted, b: Dictionary) -> String:
	if not b.get("derive",false): return b.name
	var read: Dictionary = registry.point_query("world.arrivals",{"op":"building-name","host":"packs/ph#exterior","site":AUTO,"access":b.access})
	return read.get("name","")

func _automatic(h, loc: Node) -> void:
	_asymmetric(h)
	if not h.result().ok: return
	var host := "packs/ph#exterior"
	var registry: RefCounted = loc.registry
	var grid: Dictionary = registry.point_query("layout.inputs",{"op":"classic-grid","site":AUTO})
	h.observations.grid = grid
	h.check("unlisted site from MAPS",true,grid.ok)
	if not grid.ok: return
	h.check("source dimensions",[1,2],[grid.width,grid.height])
	var district: Dictionary = registry.point_query("world.arrivals",{"op":"district","host":host,"pixel":Vector2i(grid.pixel[0],grid.pixel[1])})
	h.observations.district = district
	h.check("automatic district",true,district.ok and district.sites.any(func(s: Dictionary): return s.site == AUTO and s.blocks.size() == 2))
	if not h.result().ok: return
	h.observations.units = []
	for p: Dictionary in grid.blocks:
		var read: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":host,"id":AUTO+"/"+p.id})
		h.observations.units.append(read)
		h.check("resolved unit "+p.id,true,read.ok and read.area.get("automatic",false))
		if not read.ok: return
		for b: Dictionary in read.area.buildings:
			h.check("placed building "+p.id+"/"+b.building,true,preload("res://scripts/data/exterior_areas.gd").bound({"location_assembly":{"doorways":read.doorways}},p.id,b.building))
	var bad: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":host,"id":AUTO+"/placement-bogus"})
	h.check("no replacement for invalid occurrence",false,bad.ok)
	h.check("complete generated identities",[12,12],[h.observations.units[0].doorways.interiors.size(),h.observations.units[1].doorways.interiors.size()])
	h.check("distinct seeded store names",["Lady Perane's Market","The Odd Trading Post"],[_preview(registry,h.observations.units[0].area.buildings[10]),_preview(registry,h.observations.units[0].area.buildings[11])])
	var again: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":host,"id":AUTO+"/placement-00000"})
	again.area.buildings[10].name = "mutated"
	again.doorways.links.clear()
	var retained: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":host,"id":AUTO+"/placement-00000"})
	h.check("detached guarded area and doorway read",true,retained.doorways.links.size()==15 and retained.area.buildings[10].name.is_empty() and _preview(registry,retained.area.buildings[10])=="Lady Perane's Market")
	h.observations.source_examples = {}
	for entry in [["city","packs/classic#place-05362",64],["dungeon","packs/classic#place-04131",1]]:
		var key: String = entry[1]
		var start := Time.get_ticks_usec()
		var sample: Dictionary = registry.point_query("layout.inputs",{"op":"classic-grid","site":key})
		var label: String = entry[0]
		var row := {"grid":sample,"us":Time.get_ticks_usec()-start}
		h.observations.source_examples[label] = row
		h.check("grid size "+label,entry[2],sample.get("blocks",[]).size())
		if not sample.ok: return
		if label == "city":
			var last_start := Time.get_ticks_usec()
			var last: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":host,"id":key+"/"+sample.blocks.back().id})
			row.last_us = Time.get_ticks_usec()-last_start
			row.last = last
			h.check("city entered from opposite side",true,last.ok and last.area.placement == "placement-00063")
			if not last.ok: return
		var block: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":host,"id":key+"/"+sample.blocks[0].id})
		row.first = block
		h.check("first placed "+label,true,block.ok)
		if not block.ok: return
		if label == "dungeon":
			h.check("classic gate with a distinct dungeon",true,not block.portals.is_empty() and block.dungeon.get("connected",false) and not block.dungeon.playable)
			if not h.result().ok: return
			h.check("distinct cemetery exit source",[58051,8],[block.portals[0].exit.model_id,block.portals[0].exit.plane])
		if label == "city":
			h.check("one shared interior served by four doors",[1,4],[block.doorways.interiors.size(),block.doorways.links.size()])
		var cell := preload("res://scripts/world/terrain_cell.gd").new()
		var created := cell.generate(registry,sample.pixel,"summer",registry.content_ticket())
		h.check("prepared distant "+label,true,created.ok)
		if not created.ok:
			row.failure = created
			return
		var fit := cell.fit(key,key,{"pixel":sample.pixel,"offset":[409.6,409.6]}, {},registry)
		row.fit = fit
		h.check("dry supported "+label,true,fit.ok)
		var route: Dictionary = Loc.Routes.new(registry).for_layout(host,"exterior")[0]
		var display := preload("res://scripts/av/terrain_display.gd").new()
		display.configure(null,{},"summer")
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		loc.add_child(viewport)
		var root := Node3D.new()
		viewport.add_child(root)
		var center: Array = block.area.center
		root.position = -Vector3(roundf(center[0]),0,roundf(center[2]))
		var surface := preload("res://scripts/world/terrain_surface.gd").new(cell,{},route,fit,display)
		h.check("mesh and collision "+label,true,surface.rows(33) and surface.build() and surface.street_floors.size()==entry[2] and surface.bed.get_faces().size()==6144)
		if h.result().ok:
			h.check("live terrain probe "+label,true,surface.attach(root) and surface.usable(root))
		surface.close()
		if label == "dungeon":
			# Reuse the single-block cell to exercise the separate CUST split.
			# The shifted fixture proves mesh partitioning only.
			var streets := preload("res://scripts/data/settlement_inputs.gd")
			var held: Dictionary = cell._hosts[key]
			var bounds := streets.rect({"tile_origin":[72,55]},{"width":1,"height":1})
			cell._hosts[key] = held.merged({"rect_m":bounds},true)
			var split := preload("res://scripts/world/terrain_surface.gd").new(cell,{},route,fit,display)
			var built := split.rows(33) and split.build() and split.street_floors.size()==1
			h.check("fractional grid floor",true,built)
			if built:
				h.check("live split probe",true,split.attach(root) and split.usable(root))
				var box: AABB = split.street_floors.values()[0].mesh.get_aabb()
				row.split_size = box.size
				h.check("custom patch exactly one block",true,is_equal_approx(box.size.x,streets.SIDE) and is_equal_approx(box.size.z,streets.SIDE))
				h.check("split collision partitions boundary tiles",6192,split.bed.get_faces().size())
			split.close()
			cell._hosts[key] = held
		var feature := preload("res://scripts/loc/exterior_occurrence.gd").new()
		var fixture := {"center":center,"kind":"feature","size":[1,1,1],"id":"origin-probe"}
		var placed: Dictionary = await feature.build(null,loc,{},fixture)
		var goal := Vector3(center[0]+root.position.x,center[1],center[2]+root.position.z)
		h.check("distant registered occurrence "+label,true,placed.ok and feature.activate(root) and feature.root.global_position.distance_to(goal)<Frame.POSITION_TOLERANCE)
		feature.close()
		viewport.free()
		var p: Vector3 = Loc.Frame.vector(block.area.center)+Vector3(5,0,-5)
		var shift := -p.snapped(Vector3.ONE*0.25)
		var point := Loc.Routes.project(route,p+shift,shift)
		var back := Loc.Routes.unproject(route,point,shift)
		var cells := {}
		h.check("world displacement and local inversion "+label,true,point.ok and point.pixel==sample.pixel and back.ok and back.position.distance_to(p+shift)<0.001 and Loc.Routes.add_sweep(route,p,1.0,cells,16) and cells.has(Vector2i(sample.pixel[0],sample.pixel[1])))
		if not h.result().ok: return

# Separate physical LOC probe for distant sites. Keep the active player,
# geography, session and WORLD visit unchanged in their actual PH space.
func geometry(h) -> void:
	var loc: Node = h.core.world._assembly()
	var before: Dictionary = h.core.world.presence(h.core.gates.session)
	h.observations.scenes = {}
	for probe in [["packs/classic#place-04131","gate"],["packs/classic#place-05362","city"],["packs/classic#place-05362","room"]]:
		var key: String = probe[0]
		var label: String = probe[1]
		var area: Dictionary = loc.registry.point_query("world.arrivals",{"op":"area","host":"packs/ph#exterior","id":key+"/placement-00000"})
		h.check("published street "+label,true,area.ok)
		if not area.ok: return
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		loc.add_child(viewport)
		var worker := Loc.new()
		worker.core = h.core
		worker.layouts = loc.layouts
		worker.registry = loc.registry
		worker.geography = loc.geography
		worker.variants = loc.variants
		worker.presentation = loc.presentation
		if label != "room": worker.street = area.area
		viewport.add_child(worker)
		var request := {"id":"remote-block","requester":"world-area","session":h.core.gates.session,
			"core_ticket":{},"content_ticket":loc.registry.content_ticket(),"preparation":area.area.version,
			"layout":key,"area":{"kind":"exterior"}}
		if label == "room":
			# Check the LOC join independently of this structure's access policy.
			var item: Dictionary = area.doorways.interiors[0]
			request.preparation = "world-arrival-v1"
			request.area = {"kind":"interior","placement":item.placement,"building":item.building,"instance":item.id}
		var read: Dictionary = worker.begin(request)
		var ticket: Dictionary = read.get("ticket",{})
		while read.get("kind") == "staging": read = worker.step(ticket)
		if read.get("kind") == "staged": read = await worker.finish(ticket)
		var live: bool = read.ok and worker.registered(ticket)
		h.observations.scenes[label] = {"site":key,"status":read.get("kind"),"reason":read.get("reason"),"cost":worker.measurements.duplicate(true)}
		h.check("registered real block "+label,true,live and read.get("binding_ready",false))
		if live:
			if label == "room":
				var pairs := {}
				var destinations := {}
				for link: Dictionary in read.doorway_links.values():
					if not read.doors[link.exit.id].binding_ready: continue
					pairs[link.exit.id] = link.exterior.id
					destinations[link.exterior.id] = true
				h.observations.scenes[label].pairs = pairs
				h.check("four live returns from one room",true,pairs.size()==4 and destinations.size()==4)
			elif label == "gate":
				h.check("actual cemetery gate stays separate",true,read.dungeon_portals.size()==1 and read.unavailable_doors.has(read.dungeon_portals[0].id) and read.doors[read.dungeon_portals[0].id].provenance.model.sha256==read.dungeon_portals[0].guard.model_sha256)
			else:
				h.check("four live entrances",true,read.doorway_links.size()==4 and read.doorway_links.values().all(func(link: Dictionary): return read.doors[link.exterior.id].binding_ready))
		worker.dispose()
		viewport.free()
		if not h.result().ok: return
	h.check("private scenes leave player in original visit",before,h.core.world.presence(h.core.gates.session))

func inputs(h: RefCounted) -> void:
	if h.stage == "town-auto-inputs":
		await _automatic(h,h.core.world._assembly())
		return
	_diagonal(h)
	if not h.result().ok: return
	var loc: Node = h.core.world._assembly()
	var layout: Dictionary = loc.layouts.location_inputs(loc.registry,SITE)
	h.check("published MAPS layout",true,layout.ok)
	if not layout.ok: return
	var exterior: Dictionary = layout.data.exterior
	h.check("MAPS width, height, buildings, doors",[4,3,117,143],[exterior.width,exterior.height,exterior.buildings.size(),exterior.header.doors.size()])
	var count := 0
	var table := []
	var rows := []
	for p: Dictionary in layout.data.placements:
		if p.context != "exterior": continue
		var block: Dictionary = loc.layouts.decode_block(loc.registry,p.block)
		h.check(p.id+" "+p.block_name,true,block.ok)
		if not block.ok:
			h.observations.failure = block
			return
		var buildings: Dictionary = block.definition.building_inputs
		count += buildings.size()
		var payload: String = loc.layouts.lookup(loc.registry,p.block).record.value.input.payload_sha256
		var row := {"id":p.id,"grid":p.grid,"name":p.block_name,"block":p.block,"sha256":payload,"count":buildings.size(),"outside":{}}
		table.append(row)
		var records := {}
		for r: Dictionary in block.definition.records:
			records[r.id] = r
			if r.record_context == "exterior":
				row.outside[r.type] = row.outside.get(r.type,0)+1
				_record(loc,p,block,r,payload)
		for b: Dictionary in buildings.values():
			var info := {"id":b.id,"parent":b.transform,"placement":p.id,"type":b.metadata.building_type,"exterior":[],"interior":[],"markers":[],"special":{}}
			for context: String in ["exterior","interior"]:
				for key: String in b[context]:
					var r: Dictionary = records[key]
					if context == "interior":
						if r.type not in ["flat","model"]: info.special[r.type] = info.special.get(r.type,0)+1
						if r.type == "flat" and int(r.texture.archive) == 199:
							info.markers.append({"record":key,"guard":{"texture":r.texture,"transform":r.transform,"payload_sha256":payload},"position":str(Frame.pose(r.transform).origin)})
					info[context].append_array(_record(loc,p,block,r,payload))
			rows.append(info)
	h.check("RMB building count",175,count)
	h.observations.survey = {"blocks":table,"buildings":rows,"textures":archives,"failures":failures,"details":details,"visible":visible,"shops":exterior.buildings.filter(func(b: Dictionary): return b.building_type == 9)}

func _record(loc: Node, p: Dictionary, block: Dictionary, r: Dictionary, payload: String) -> Array:
	var chosen: bool = r.record_context == "exterior" or (p.id == "placement-00003" and r.get("building_id") == "building-0014")
	if chosen and r.type in ["flat","person","model"]:
		if r.type != "model": visible[int(r.texture.archive)] = true
		if r.record_context == "interior" or r.get("model_id") == 162: details.append([p.id,r])
	if r.type == "flat": archives[int(r.texture.archive)] = true
	if r.type != "model": return []
	if not models.has(r.model_id):
		var req: Dictionary = r.duplicate(true)
		req.content_context = block.content_context
		req.definition_identity = block.identity
		models[r.model_id] = loc.layouts.classic_resource(req)
	var resource: Dictionary = models[r.model_id]
	if not resource.ok:
		failures[r.model_id] = resource.get("reason","missing")
		return []
	var source: Dictionary = resource.value.projection()
	var doors := []
	for plane: Dictionary in source.planes:
		var archive := int(plane.texture_archive)
		archives[archive] = true
		if chosen: visible[archive] = true
		if archive % 100 not in [74,56,95] and not (archive == 331 and plane.texture_record > 0): continue
		if archive == 156: continue
		var pose := Loc._rmb_record_pose(r,block,{"kind":r.record_context},resource)
		if r.record_context == "exterior": pose = Loc._rmb_placement(p)*pose
		var center := Vector3.ZERO
		for i: int in plane.point_indices: center += pose*Frame.model_point(source.points_source[i])
		center /= plane.point_indices.size()
		var normal := (pose.basis*Frame.normal(plane.normal_source)).normalized()
		doors.append({"endpoint":{"record":r.id,"plane":plane.source_plane,"placement":p.id,"guard":{"transform":r.transform,"payload_sha256":payload,"model_sha256":source.provenance.sha256}},"points":plane.point_indices.map(func(i: int): return str(pose*Frame.model_point(source.points_source[i]))),"position":str(center),"normal":str(normal),"model":r.model_id})
	return doors

func outside(h) -> void:
	var w: RefCounted = h.core.world
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	h.observations.placements = []
	if not await terrain._settle(h): return
	if h.stage in ["town-auto","town-auto-mod","town-map-mod","town-market"]:
		await _auto_street(h,terrain)
		return
	if h.case_mode in ["town-mod","town-loose","town-growth"]: site = EXTRA
	var area: Dictionary = w.residency.site(site)
	h.check("published geographic settlement",true,area.ok)
	if not area.ok: return
	var a: Dictionary = area.area
	h.observations.site = a
	if h.stage == "town-return":
		if not await _leg(h,"out to field",Vector2(65,10)): return
		if await _arch(h): await h._cross("enter")
		return
	if h.stage == "town-walk":
		await _walk_course(h)
		return
	if h.stage == "town-edge":
		await _edge(h,terrain)
		return
	var x: float = a.center[0]+(316.8 if site == SITE else 9.6)
	var z: float = a.center[2]-58.575
	if not await terrain._place(h,x,430,180): return
	if site == EXTRA:
		if not await terrain._place(h,278,810.8,180): return
		h.check("unseen neighbor stays unknown",false,w.discovery.exact(w._scope,site))
		if not await terrain._walk(h,"market approach",Vector3.BACK,4.0,KEY_W,0): return
		h.check("new entry grants independent discovery",true,w.discovery.exact(w._scope,site) and w.presence(w._scope).town == site)
		if not await _settle_streets(h,"market"): return
	if site == SITE and h.stage not in ["town-map","town-notes","town-world"] and (h.rendered or h.stage=="town-door"):
		if not await _street(h,terrain): return
	var at := Time.get_ticks_usec()
	var ready := await terrain._place(h,x+1.8,z,-90)
	h.observations.approach_us = Time.get_ticks_usec()-at
	for id: String in w.residency._jobs:
		var j: Dictionary = w.residency._jobs[id]
		h.observations[id] = [j.phase,j.get("reason",""),j.unit.measured]
	if not ready: return
	h.observations.street = w.spatial.context(w._scope)
	h.observations.pose = h.shell.placement.snapshot().position
	h.observations.target = h.core.interactions.target()
	h.check("street membership",site,h.observations.street.town)
	h.check("actual street door","shop-east",h.observations.target.get("target",{}).get("id",""))
	if not h.result().ok: return
	if h.stage=="town-notes":
		if not await _settle_streets(h,"shop"): return
		await _enter(h)
		return
	if h.get("map_review") and h.stage=="town-map":
		if await _settle_streets(h,"map"):
			h.check("short map course",true,await load("res://tests/map_review.gd").new().run(h))
		return
	if h.stage=="town-map" and not await load("res://tests/map_cases.gd").new().before_info(h): return
	if h.rendered or site == EXTRA or h.stage in ["town-map","town-world"]:
		if h.rendered: await h.capture(h.host,"threshold")
		var move := preload("res://tests/exterior_area_cases.gd").new()
		await move._press(h,KEY_3)
		await h.frames(68)
		var info := await move._click_entrance(h)
		var expected := "First Class Supply Store" if site == SITE else ("Wayside Trading Post" if h.case_mode == "town-loose" else "Crossroads Trading Post")
		h.check("authorized building name",expected,info.get("reason",""))
		h.observations.info = info
		if h.rendered: await h.capture(h.host,"info")
		if not h.result().ok: return
	if h.stage in ["town-map","town-world"] and not await load("res://tests/map_cases.gd").new().street(h,false): return
	if h.stage=="town-world":
		if not await _settle_streets(h,"shop"): return
		var visit := preload("res://tests/ph_visit_checks.gd").new()
		visit.inventory = h.core.interactions._context.inventory
		visit.actor = h.core.player_actor
		h.observations.support = h.core.placement.prepare_ground_pile(w,w._scope)
		h.expected.drop = visit._drop(h,"shop")
		if not h.result().ok: return
		await h.frames(4)
		h.observations.deposit = w.piles.snapshot()
		var ground: Dictionary = h.observations.deposit
		h.check("valid geographic drop before crossing",true,preload("res://scripts/save/bounded_json.gd").plain(ground) and w.piles.validate(ground,w._state).ok)
		for field: String in ["town","host","point","bed","version"]:
			var bad: Dictionary = ground.duplicate(true)
			bad.records[h.expected.drop.id].exterior[field] = "wrong"
			h.check("reject broken ground "+field,false,w.piles.validate(bad,w._state).ok)
		h.check("one live pile outside",true,h.shell.interaction_targets.instances.has(h.expected.drop.id))
		if not h.result().ok: return
	if h.stage == "town-growth":
		var interact := preload("res://tests/exterior_area_cases.gd").new()
		var before: Dictionary = w._state.knowledge.duplicate(true)
		await interact._press(h,KEY_2)
		var blocked := await interact._click_entrance(h)
		h.check("installed physical lock blocks even during open hours",true,blocked.get("notice_key")=="locked" and not w.crossing.busy() and before==w._state.knowledge)
		return
	if h.stage in ["town-writer","town-loose","town-mod"]:
		if not await _settle_streets(h,"shop"): return
		await _idle(h,"shop")
	if h.stage in ["town-writer","town-mod","town-loose"]:
		if not await h._save("outside"): return
	await _enter(h)

const SHOP := "rmb-00000-0010-record-00498-16"

func _map_facts(h) -> Array:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	return [w._state.knowledge.duplicate(true),w.discovery._exact.duplicate(),w.piles.snapshot(),
		c.items.outdoor.snapshot(),c.automap.memory.state.duplicate(true),c.randomness.snapshot().sources,
		c.items.inspect(w._scope,h.expected.drop.item).record.duplicate(true)]

func _guard_save(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var s: RefCounted = h.shell
	h.check("shop drop refusal",false,w.piles.drop(c.provider,{"session":w._scope,"context":c.player_actor},0).ok)
	s.pause()
	var before := _map_facts(h)
	h.terminals.clear()
	var slot: Dictionary = await h.save_named("Indoor guard")
	h.check("published save keeps current map and custody",true,not slot.is_empty() and before==_map_facts(h))
	if not h.result().ok: return
	var catalog: RefCounted = c.saves.publication_catalog()
	var committed: Dictionary = catalog.catalog.duplicate(true)
	h.select_control("Overwrite…")
	s.render()
	h.select_control("Cancel")
	s.render()
	h.check("cancel leaves discovery and generation intact",true,committed==catalog.catalog and before==_map_facts(h))
	if not h.result().ok: return
	h.host.controller.storage.adapter.faults["catalog_stage"] = true
	s.save_picker.begin("overwrite")
	s.render()
	h.select_control("Confirm")
	for i in 18000:
		await h.host.get_tree().process_frame
		if not s.save_picker.pending: break
	h.host.controller.storage.adapter.faults.clear()
	h.check("failed publication keeps discovery and generation intact",true,h.terminals.size()>=2 and not h.terminals[-1].get("committed",true) and committed==catalog.catalog and before==_map_facts(h))
	await h.resume_play()

func resume_world(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var p: Dictionary = h.expected.drop
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	var maps: RefCounted = load("res://tests/map_cases.gd").new()
	h.observations.placements = []
	if h.stage=="town-world-picked":
		h.check("only in pack after cold load",true,c.items.inspect(w._scope,p.item).record.custody.container==c.interactions._context.inventory and not w.piles.records.has(p.id) and not c.items.outdoor.has_clock(p.id) and not h.shell.interaction_targets.instances.has(p.id))
		return
	var row: Dictionary = c.items.inspect(w._scope,p.item).record
	h.check("same unstacked item dormant",true,row.quantity==1 and row.custody.container==p.container and not h.shell.interaction_targets.instances.has(p.id))
	if not h.result().ok: return
	if h.stage=="town-world-guard":
		await _guard_save(h)
		return
	if h.stage=="town-world-expire":
		var expiry := preload("res://tests/outdoor_drop_cases.gd").new()
		expiry.h = h
		expiry._bind()
		expiry.timer = c.items.outdoor
		var at: int = expiry.timer.deadline(p.id)
		h.check("stock 24 game hours",86400000,at-w.piles.records[p.id].dropped_at_ms)
		if not h.result().ok or not expiry._until(at-1): return
		h.check("unloaded and still retained",true,c.items.inspect(w._scope,p.item).ok and not h.shell.interaction_targets.instances.has(p.id))
		if not expiry._until(at): return
		h.check("expired unloaded",true,expiry._absent(p) and not c.items.inspect(w._scope,p.item).ok)
		if not h.result().ok: return
		while not w.piles.records.is_empty():
			if not expiry._until(expiry.timer.next_due()): return
		h.check("all clocks released",true,expiry.timer._clocks.is_empty() and w.piles._pixels.is_empty())
		if not h.result().ok or not await terrain._settle(h): return
		if not await terrain._place(h,62.6,856.625,-90): return
		h.check("no resurrection on approach",true,expiry._absent(p))
		return
	if h.stage in ["town-world-read","town-world-grab","town-world-many"]:
		if not await maps.indoors(h,true): return
		await maps.press(h,KEY_V)
		h.check("pin at saved surface",true,h.shell.automap_view.model.notes.size()==1 and h.shell.automap_view.model.notes[0].text==load("res://tests/automap_crossing.gd").TEXT)
		await maps.capture(h,"restored-pin")
		await maps.press(h,KEY_ESCAPE)
		await _leave(h)
		if not h.result().ok: return
		await h.frames(8)
		h.check("single target after exit",true,h.shell.interaction_targets.instances.has(p.id))
		if not h.result().ok or not await maps.street(h,true): return
		if h.stage=="town-world-grab":
			await _pickup(h,p,row)
			return
		if h.stage=="town-world-many":
			var extra := preload("res://tests/outdoor_drop_cases.gd").new()
			extra.h = h
			extra._bind()
			for i in 3:
				var gold: Array = extra.entries("gold")
				h.check("split loose coin "+str(i),true,gold.size()==1 and gold[0].quantity>1)
				if not h.result().ok or extra._drop_item(gold[0]).is_empty(): return
			await h.frames(4)
		var active: Dictionary = w.piles.resident()
		h.check("unchanged registrations reuse live targets",true,is_same(active,w.piles.resident()) and active.size()==w.piles.records.size())
		if not h.result().ok or not await terrain._place(h,62.4,430,180): return
		await h.frames(16)
		h.check("unloaded pile retained",true,w.piles.records.has(p.id) and not h.shell.interaction_targets.instances.has(p.id) and w.piles.resident().is_empty())
		if h.result().ok: await h._save("outside")
		return
	if not await terrain._settle(h): return
	if not await terrain._place(h,62.4,856.625,-90): return
	await h.frames(12)
	await _pickup(h,p,row)

func _pickup(h, p: Dictionary, row: Dictionary) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var visit := preload("res://tests/ph_visit_checks.gd").new()
	if not await visit._take(h,p.id,row): return
	h.check("pickup released pile and clock",true,not w.piles.records.has(p.id) and not c.items.outdoor.has_clock(p.id) and not h.shell.interaction_targets.instances.has(p.id))
	if h.result().ok: await h._save("outside")

func _auto_street(h, terrain) -> void:
	site = AUTO
	var w: RefCounted = h.core.world
	for marker in [Vector2(270,405),Vector2(686,544),Vector2(1070,744),Vector2(1490,810)]:
		if not await terrain._place(h,marker.x,marker.y,90): return
		if not await terrain._settle(h): return
	if not await _settle_streets(h,"generated"): return
	var id := AUTO+"/placement-00000"
	var job: Dictionary = w.residency._jobs.get(id,{})
	h.check("automatically registered Burgley",true,not job.is_empty() and job.unit.doors.has(SHOP))
	if job.is_empty(): return
	h.observations.doors = job.unit.doors.keys()
	if not h.result().ok: return
	var door: Dictionary = job.unit.doors[SHOP].link.exterior
	var target: Vector3 = job.unit.root.global_position+door.position
	var point: Vector3 = target+door.normal*1.7-w.spatial.translation
	h.observations.shop = [target,point,door.normal]
	if h.rendered:
		h.aim(target)
		await h.frames(5)
		await h.capture(h.host,"street")
	if not await terrain._place(h,point.x,point.z,0): return
	h.aim(target)
	await h.frames(6)
	var interact := preload("res://tests/exterior_area_cases.gd").new()
	h.observations.target = h.core.interactions.target()
	h.check("physical threshold",SHOP,h.observations.target.get("target",{}).get("id",""))
	h.check("street discovery",AUTO,w.presence(w._scope).town)
	if not h.result().ok: return
	await interact._press(h,KEY_3)
	await h.frames(68)
	var info := await interact._click_entrance(h)
	h.observations.shop_info = info
	h.check("building name from published policy",_preview(w._assembly().registry,job.unit.definition.buildings[10]),info.get("reason",""))
	if h.rendered: await h.capture(h.host,"info")
	if not h.result().ok: return
	await interact._press(h,KEY_2)
	if h.stage in ["town-auto-mod","town-map-mod"]:
		h.check("loose name replaces installed name","Burgley Mercantile",info.reason)
		h.check("sibling keeps stock name","The Odd Trading Post",_preview(w._assembly().registry,job.unit.definition.buildings[11]))
		var before: Dictionary = w._state.knowledge.duplicate(true)
		var blocked := await interact._click_entrance(h)
		h.check("installed lock survives later loose name",true,blocked.get("notice_key")=="locked" and not w.crossing.busy() and before==w._state.knowledge)
		if h.stage=="town-map-mod" and h.result().ok:
			var checks = load("res://tests/map_mod_cases.gd").new()
			if not await checks.burgley(h,false): return
			if not await checks.world(h): return
			await h._save("outside")
		return
	if not await _trip(h,interact,"building"): return
	await h.frames(8)
	if h.stage=="town-market":
		if not await load("res://tests/placed_cases.gd").new().visit(h,"record-00602","market"): return
		var exit_link: Dictionary = w._assembly().building_link(w._ticket,SHOP)
		h.aim(exit_link.exit.position)
		await h.frames(5)
		if not await _trip(h,interact,"exterior"): return
		h.check("market fixtures released",true,h.core.placed_people.live==null and w.presence(w._scope).town==AUTO)
		return
	var leaves: Node = w._assembly().mechanism_owner()
	var key := "placement-00000/record-00609"
	var state: Dictionary = leaves.projection(key)
	h.check("ordinary room door starts closed",true,state.ok and not state.open and state.lock == 0)
	if not h.result().ok: return
	h.aim(leaves._states[key].frame.origin)
	await h.frames(5)
	h.observations.leaf = h.core.interactions.target()
	h.check("interior hit is a leaf",key,h.observations.leaf.get("target",{}).get("key",""))
	if not h.result().ok: return
	h.observations.toggle = await interact._click_entrance(h)
	for tick in 160:
		if not leaves.projection(key).moving: break
		await h.frames(1)
	state = leaves.projection(key)
	h.check("ordinary activation opens only one leaf",true,state.open and not state.moving and leaves.snapshot().records.values().filter(func(r): return r.open).size()==1)
	if not h.result().ok: return
	if not await h._save("occupied"): return
	await _auto_exit(h)

func _auto_exit(h) -> void:
	var w: RefCounted = h.core.world
	var link: Dictionary = w._assembly().building_link(w._ticket,SHOP)
	h.check("generated occupied room","rmb-00000-0010",link.get("interior",{}).get("id",""))
	h.check("scoped occupied map",true,h.core.automap.ensure().ok and h.core.automap.memory.state.active.get("interior") == "rmb-00000-0010")
	if not h.result().ok: return
	var occupied := [AUTO,AUTO,"placement-00000","building-0010"]
	var mark: Dictionary = w.discovery.building(w._scope,occupied)
	var projection: Dictionary = w.maps.town(w._scope,AUTO,"en",{})
	h.check("Burgley assigned proprietor and occupied map agree",true,mark.get("name")=="Lady Perane's Market" and projection.ok and projection.marks.size()==1 and projection.marks[0].building==occupied and projection.marks[0].label==mark.name)
	if not h.result().ok: return
	var marker: Dictionary = w.maps.marker(w._scope,AUTO,projection.origin,Vector3.FORWARD)
	h.check("generated entrance uses the occupied link",true,marker.get("kind")=="entrance" and marker.point==Vector2(link.exterior.position.x,link.exterior.position.z))
	if not h.result().ok: return
	var owner: Node = w._assembly().mechanism_owner()
	var keys: Array = owner.ordinary_keys()
	h.check("distinct ordinary doors in room",8,keys.size())
	h.check("same open leaf survives occupation",true,owner.projection("placement-00000/record-00609").get("open",false))
	var poses := {}
	for key: String in keys:
		var state: Dictionary = owner.projection(key)
		h.check("registered leaf "+key,true,state.ok and state.visit == w._state.area.visit and owner.registered_body(w._ticket,owner._states[key].body))
		poses[key] = owner._states[key].frame.origin
	h.observations.leaves = {"pose":_position(h),"doors":poses,"exit":link.exit.position}
	h.check("rooms use actual source occupants",true,w._assembly()._committed.occupants.size()>0)
	if h.rendered: await h.capture(h.host,"room")
	var target: Vector3 = link.outside_position+Vector3(1536,0,864)
	h.aim(link.exit.position)
	await h.frames(5)
	h.observations.exit_target = h.core.interactions.target()
	h.check("physical return surface",SHOP,h.observations.exit_target.get("target",{}).get("id",""))
	if not h.result().ok: return
	if not await _trip(h,preload("res://tests/exterior_area_cases.gd").new(),"exterior"): return
	var actual := _position(h)
	h.check("returned through matching exterior",true,Vector2(target.x,target.z).distance_to(Vector2(actual.x,actual.z))<0.02 and w.presence(w._scope).town == AUTO)
	if h.rendered: await h.capture(h.host,"return")

func _street(h,terrain) -> bool:
	var w: RefCounted = h.core.world
	if not await terrain._place(h,48.5,841.5,138): return false
	if not await _settle_streets(h,"street_view"): return false
	if h.rendered: await h.capture(h.host,"street")
	if not await terrain._place(h,76.6,860.175,90): return false
	var interact := preload("res://tests/exterior_area_cases.gd").new()
	await interact._press(h,KEY_3)
	await h.frames(68)
	var entry: Dictionary = h.core.interactions.target().get("target",{})
	h.check("previously undeclared door now has a scoped link",true,entry.get("site")==SITE and str(entry.get("id","")).begins_with("rmb-"))
	if not h.result().ok: return false
	var info := await interact._click_entrance(h)
	h.observations.additional = info
	h.check("inspecting generated neighbor does not cross",true,info.kind=="handled" and not w.crossing.busy() and not info.get("reason","").is_empty())
	if h.rendered: await h.capture(h.host,"neighbor")
	await _clear_feedback(h)
	return h.result().ok

func _clear_feedback(h) -> void:
	var notices: RefCounted = h.shell.gameplay_hud.notices
	for i in 720:
		if notices.current.is_empty() and notices.queued.is_empty() and notices.announcement.is_empty(): break
		await h.frames(1)
	await h.frames(2)

func restored(h) -> void:
	var w: RefCounted = h.core.world
	if h.case_mode in ["town-mod","town-loose"]: site = EXTRA
	if h.stage in ["town-auto-read","town-map-mod-read"]: site = AUTO
	h.check("town current on load",site,w.presence(w._scope).town)
	h.check("loaded active support",true,w.playable(w._scope))
	if not h.result().ok: return
	if h.stage=="town-map-mod-read":
		await load("res://tests/map_mod_cases.gd").new().burgley(h,true)
		return
	if h.stage == "town-auto-read":
		await _auto_exit(h)
		return
	if h.stage=="town-map-read":
		var checks = load("res://tests/map_cases.gd").new()
		if not await checks.indoors(h,true): return
		await _leave(h)
		if h.result().ok: await checks.street(h,true)
		return
	if h.stage=="town-effect" and not await _cast(h): return
	if h.stage == "town-loss":
		var interact := preload("res://tests/exterior_area_cases.gd").new()
		var count: int = h.outcomes.size()
		var changes: int = h.boundaries.size()
		await interact._press(h,KEY_2)
		await interact._click_entrance(h)
		h.check("before forced loss",true,w.crossing.phase()=="greeting")
		if not h.result().ok: return
		await interact._press(h,KEY_ENTER)
		for frame in 500:
			if h.outcomes.size()>count: break
			if w._ticket.is_empty() and h.shell._arrival_cover.color != Color.BLACK:
				h.check("no reveal after losing the ticket",true,false)
				break
			await h.frames(1)
		h.check("one committed endpoint then mandatory recovery",true,h.outcomes.size()==count+1 and h.boundaries.size()==changes+1 and h.outcomes.back().get("recovery",false) and h.outcomes.back().reason.contains(site+"/placement-00003/shop-east [fade] Lost destination"))
		h.check("lost destination stays covered",true,is_instance_valid(h.shell._arrival_cover) and h.shell._arrival_cover.color==Color.BLACK)
		await h.confirm_lost_source(false)
		return
	if h.stage == "town-failure":
		await _failures(h)
		return
	if h.stage == "town-room":
		await _leave(h)
		return
	await _enter(h)

func _cast(h) -> bool:
	var c: RefCounted = h.core
	var scope: String = c.snapshot().session
	var player: String = c.player_actor
	var book: Dictionary = c.magic.browse(scope,player)
	var selected := {}
	for entry: Dictionary in book.get("entries",[]):
		if entry.spell=="starter-fortify-strength": selected = c.magic.capture(scope,player,entry.id).intent
	var ready: Dictionary = c.casting.ready(c.magic,selected)
	h.check("existing player spell ready",true,ready.ok)
	if not ready.ok: return false
	var request := {"session":scope,"actor":player,"ready":c.casting.ready_context(scope,player),"origin":"coordinator","sequence":1}
	var attempt: Dictionary = c.casting.attempt(c.provider,request)
	h.observations.spell = attempt
	h.check("delivered normal cast",true,attempt.ok)
	if not attempt.ok: return false
	for i in 100:
		await h.frames(1)
		if c.casting.crossing_ready() and c.timed_effects._states.has(player): break
	h.check("actual timed contribution",true,c.casting.crossing_ready() and c.timed_effects._states.get(player,{}).values().any(func(r):return r.effect=="fortify-strength"))
	return h.result().ok

func _obstruct(h) -> void:
	var w: RefCounted = h.core.world
	var work: Dictionary = w.crossing._work
	var body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0,2.4,3.0)
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	body.position = w._assembly().marker_candidate(work.layout,work.marker).position
	w._assembly().area_root(work.layout).add_child(body)
	body.force_update_transform()

func _failures(h) -> void:
	var w: RefCounted = h.core.world
	var c: RefCounted = h.core
	var op: RefCounted = w.crossing
	var interact := preload("res://tests/exterior_area_cases.gd").new()
	var original: Dictionary = w._state.knowledge.duplicate(true)
	var root: Node = w._assembly()._live
	var before: Dictionary = h._facts()
	var history: int = h.boundaries.size()
	var clock: RefCounted = c.calendar
	await interact._press(h,KEY_2)
	var source: Dictionary = c.interactions.target().get("target",{})
	h.check("ready to try entrance",true,source.get("id") == "shop-east" and not original.discovery.buildings.has(JSON.stringify([site,site,"placement-00003","building-0014"])))
	if not h.result().ok: return
	h.observations.attempts = []
	# Inject changing access only while this operation owns TIME suspension.
	for fault: String in ["escape","cancel","closing","obstructed","revoked","late"]:
		h._progress(fault)
		var count: int = h.outcomes.size()
		await interact._click_entrance(h)
		h.check("one greeting "+fault,true,op.phase()=="greeting" and h.outcomes.size()==count and not op.request(c.interactions,source).ok)
		if not h.result().ok: return
		var lease: Dictionary = op._work.lease.duplicate(true)
		var timestamp: int = clock.query().timestamp
		var old: Callable = op.observer
		var triggered := []
		var observe := func(stage: String, usec: int):
			old.call(stage,usec)
			if stage == "placement" and fault == "cancel":
				triggered.append(stage)
				op.invalidate(lease,true)
			elif stage == "collision" and fault == "obstructed":
				triggered.append(stage)
				_obstruct(h)
			elif stage == "join" and fault == "revoked":
				triggered.append(stage)
				w._state.access.permitted = false
			elif stage == "reset" and fault == "late":
				triggered.append(stage)
				w._state.access.permitted = false
		op.observer = observe
		if fault == "closing":
			clock._timestamp += (23-clock.query().calendar.hour)*3600000
			var status := preload("res://scripts/world/building_routes.gd").status(w,source)
			h.check("closing is separate from lock and permission",true,status.ok and not status.allowed and not status.hours and not status.locked and status.permission)
		await interact._press(h,KEY_ESCAPE if fault == "escape" else KEY_ENTER)
		for i in 500:
			if not op.busy() or op.phase()=="recovery": break
			await h.frames(1)
		op.observer = old
		if fault == "closing": clock._timestamp = timestamp
		if fault == "revoked": w._state.access.permitted = true
		op.complete(lease,{"ok":false,"reason":"late callback"})
		await h.frames(4)
		var outcome: Dictionary = h.outcomes.back() if h.outcomes.size()>count else {}
		h.observations.attempts.append([fault,triggered,outcome])
		h.check("one refusal "+fault,true,not op.busy() and h.outcomes.size()==count+1 and not outcome.ok and not outcome.has("recovery") and (fault in ["escape","closing"] or triggered.size()==1))
		if not h.result().ok: return
		if fault == "obstructed": h.check("actual capsule rejection",true,outcome.reason.contains("Arrival clearance"))
		h.check("ready source restored "+fault,true,w._assembly()._live==root and w.playable(w._scope) and c.gates.gameplay_input() and c.gates.simulation() and not c.gates.blocked("save") and h.boundaries.size()==history and not is_instance_valid(h.shell.greeting))
		h.check("no grants or loss "+fault,true,original==w._state.knowledge and before.point==h._facts().point and before.visit==w._state.visit and before.equipment==h._facts().equipment)
		if not h.result().ok: return
	await _enter(h)

func _enter(h) -> void:
	var w: RefCounted = h.core.world
	var interact := preload("res://tests/exterior_area_cases.gd").new()
	h.check("current shop after release","shop-east",h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok: return
	await interact._press(h,KEY_2)
	if not await _trip(h,interact,"building"): return
	await h.frames(8)
	var key := [site,site,"placement-00003","building-0014"]
	if h.stage=="town-door" and not h.rendered:
		var mark: Dictionary = w.discovery.building(w._scope,key)
		h.check("first assignment by entry alone",true,mark.get("name")=="First Class Supply Store" and w._state.knowledge.discovery.buildings[JSON.stringify(key)].grants=={"enter":true})
	h.check("committed uninspected entry",true,w._state.knowledge.discovery.buildings.get(JSON.stringify(key),{}).get("grants",{}).get("enter",false))
	h.check("scoped automap",true,h.core.automap.ensure().ok and h.core.automap.memory.state.active.get("interior") == "general-store")
	if not h.result().ok: return
	if h.stage=="town-map":
		if not await load("res://tests/map_cases.gd").new().indoors(h,false): return
		if not await h._save("occupied"): return
	if h.stage=="town-door":
		if not await interact._status(h,"Gothway Garden","indoors"): return
		if not h.rendered and not await _occupied_cost(h): return
		if not await load("res://tests/placed_cases.gd").new().furniture(h): return
	if h.stage in ["town-walk","town-street","town-notes","town-world"]:
		var start := _position(h)
		h.key(KEY_W,true)
		await h.frames(12)
		h.key(KEY_W,false)
		await h.frames(2)
		var inside := _position(h)
		h.key(KEY_S,true)
		await h.frames(12)
		h.key(KEY_S,false)
		await h.frames(3)
		h.observations.explored = [start,inside,_position(h),h.core.automap.memory.current().discovery.size()]
		h.check("explored interior with map closed",true,start.distance_to(inside)>0.4 and not h.core.automap.memory.current().discovery.is_empty())
		if not h.result().ok: return
		if h.stage == "town-world":
			var notes: RefCounted = load("res://tests/automap_crossing.gd").new()
			var maps: RefCounted = load("res://tests/map_cases.gd").new()
			await maps.press(h,KEY_V)
			await notes.add_pin(h,h.shell.automap_view)
			if not h.result().ok: return
			await maps.press(h,KEY_ESCAPE)
			if not await maps.indoors(h,false): return
			h.check("pile dormant in shop",false,h.shell.interaction_targets.instances.has(h.expected.drop.id))
			if h.result().ok: await h._save("occupied")
			return
		if h.stage == "town-notes":
			await load("res://tests/automap_crossing.gd").new().shop(h,false)
			return
		if h.stage == "town-street":
			# Take the centroid of a genuinely disclosed surface. Exercise
			# the note owner without testing a future map-selection UI.
			var map: RefCounted = h.core.automap
			var segment: String = map.memory.current().discovery.keys()[0]
			var face: Dictionary = map._index.segments[segment]
			var p: PackedVector3Array = face.points
			var hit := {"segment":segment,"compatibility":face.compatibility,"anchor":(p[0]+p[1]+p[2])/3.0,"visit":w._state.area.visit,"layout":w._state.layout}
			var note: Dictionary = map.edit_note(w._scope,hit.merged(map.selection_context()),"By the shop door")
			h.check("placed room note",true,note.ok and not map.memory.current().notes.is_empty())
			if not h.result().ok: return
	if h.stage in ["town-writer","town-mod","town-loose","town-street","town-effect"]:
		if not await h._save("occupied"): return
	await _leave(h)

func _occupied_cost(h) -> bool:
	var scene: Dictionary = h.core.world._assembly()._committed
	var key := "placement-00003/record-00661"
	h.check("measured actual shop",true,scene.occupants.has(key))
	if not h.result().ok: return false
	var binding: Dictionary = scene.bindings[key]
	var room: RefCounted = h.core.placed_people.live
	room.probe = {"lookups":0,"sight":0}
	h.aim(room.rows["record-00661"].point+Vector3.UP*1.2+h.core.world.spatial.translation)
	await h.frames(5)
	await _idle(h,"occupied")
	var times := []
	var hit: Dictionary
	for i in 64:
		var start := Time.get_ticks_usec()
		hit = h.core.interactions.target()
		times.append(Time.get_ticks_usec()-start)
	h.observations.town_staff = [room.probe.duplicate(),h.core.placed_people.people.duplicate(true),room.building_key,room.location_index]
	h.check("actual placed body",true,hit.get("target",{}).has("placed") and room.probe.lookups==64 and room.probe.sight==0)
	room.probe = {}
	h.observations.occupied = {"record":binding.record,"area":scene.area,"count":scene.occupants.size(),
		"target_us":times,"hit":hit,"foot":binding.transform.origin,"position":_position(h),
		"markers":scene.markers.keys(),"doors":scene.action_doors.keys()}
	return h.result().ok

func _leave(h, departure_review := false) -> void:
	var w: RefCounted = h.core.world
	var interact := preload("res://tests/exterior_area_cases.gd").new()
	var door: Dictionary = w._assembly().building_link(w._ticket,"shop-east")
	h.check("occupied return surface",true,not door.is_empty())
	if door.is_empty(): return
	h.observations.inside = w.presence(w._scope)
	var light: OmniLight3D = h.core.provider._light
	h.check("published room lighting",true,is_instance_valid(light) and is_equal_approx(light.light_energy,0.4 if h.case_mode=="town-loose" else 0.5))
	h.observations.map = h.core.automap.ensure()
	if h.rendered:
		await h.capture(h.host,"room")
		var key := "placement-00003/record-00661"
		var scene: Dictionary = w._assembly()._committed
		h.check("placed occupant present",true,scene.get("occupants",{}).has(key) and scene.bindings.has(key))
		if not h.result().ok: return
		h.aim(scene.bindings[key].transform.origin+Vector3.UP*1.2+w.spatial.translation)
		await h.frames(5)
		await h.capture(h.host,"occupant")
		if h.stage=="town-door":
			var placed: RefCounted = load("res://tests/placed_cases.gd").new()
			if not await placed.visit(h,placed.CLERK,"departure" if departure_review else "stock"): return
	h.aim(door.exit.position)
	await h.frames(4)
	h.observations.exit_target = h.core.interactions.target()
	h.check("actual interior exit","shop-east",h.observations.exit_target.get("target",{}).get("id",""))
	if not h.result().ok: return
	var routes := preload("res://scripts/world/building_routes.gd")
	var current: RefCounted = h.core.interactions
	var selected: Dictionary = routes.select(w,h.observations.exit_target.target)
	h.observations.exit_checks = {"selected":selected.get("reason","ok"),"current":current.building_current(h.observations.exit_target.target),
		"settled":routes.settled(w),"ready":current.crossing_ready(),"mode":current.mode,"live_hit":current.target()==h.observations.exit_target}
	h.check("current occupied exit and parent",true,selected.ok and routes.settled(w) and current.crossing_ready())
	if not h.result().ok: return
	if h.stage=="town-map-read" and not await load("res://tests/map_cases.gd").new().interrupted_exit(h): return
	if not await _trip(h,interact,"exterior"): return
	if h.stage=="town-door":
		h.check("room released",true,h.core.placed_people.live==null)
	h.observations.returned = w.presence(w._scope)
	h.check("same town",site,h.observations.returned.town)
	var expected_x := 61.7 if site == SITE else 188.8+(1.45 if h.case_mode == "town-loose" else 1.1)
	h.check("effective matched street offset",true,absf(_position(h).x-expected_x)<0.02 and absf(_position(h).z-856.625)<0.02)
	if h.rendered: await h.capture(h.host,"returned")

func _trip(h, interact, side: String, greeting := true, sample := Callable()) -> bool:
	var w: RefCounted = h.core.world
	var count: int = h.outcomes.size()
	var start: int = h.core.calendar.query().timestamp
	var visit: Dictionary = w._state.visit.duplicate(true)
	var facts: Dictionary = h._facts()
	var effects: Dictionary = h.core.timed_effects._states.get(h.core.player_actor,{}).duplicate(true)
	var audio: Node = h.shell.local_audio
	var submissions: int = audio.submissions
	var serial: int = audio._serial
	if sample.is_valid(): sample.call(h,"click")
	var attempt: Dictionary = await interact._click_entrance(h)
	h.observations[side+"_click"] = attempt
	if side=="building" and greeting:
		h.check("covered greeting with no carried click",true,is_instance_valid(h.shell.greeting) and w.crossing.phase()=="greeting" and not h.core.gates.gameplay_input() and h.core.gates.blocked("save") and not h.core.gates.simulation())
		if not h.result().ok:
			w.crossing.dismiss()
			return false
		h.observations.greeting = h.shell.greeting.body
		if h.case_mode == "town-loose": h.check("localized quality message","The shelves are freshly stocked.",h.observations.greeting)
		await h.frames(6)
		if h.rendered: await h.capture(h.host,"quality")
		if h.stage=="town-door":
			await interact._click_entrance(h)
		else: await interact._press(h,KEY_ENTER)
	for tick in 1000:
		if not w.crossing.busy() or w.crossing.phase() == "recovery": break
		await h.frames(1)
	h.observations[side+"_phase"] = w.crossing.phase()
	if sample.is_valid(): await sample.call(h,"after")
	h.check("single "+side+" activation",count+1,h.outcomes.size())
	if h.outcomes.size() == count+1:
		h.observations[side+"_trip"] = h.outcomes.back()
		h.check("committed "+side,true,h.outcomes.back().ok and w._state.area.kind == side)
	if not h.result().ok: return false
	h.check("PH dormant throughout "+side,visit,w._state.visit)
	var arrived: Dictionary = h._facts()
	for field: String in ["character","piles","loot","population","equipment","notes"]:
		h.check(side+" retains "+field,facts[field],arrived[field])
	h.check(side+" preserves current player effects",effects,h.core.timed_effects._states.get(h.core.player_actor,{}))
	var timing: Dictionary = h.samples.back()
	h.check(side+" fade completed before release",true,timing.has("fading") and timing.playable-timing.reveal >= (500000 if side=="building" else 700000))
	h.check("no fade time "+side,true,h.outcomes.back().time == h.samples.back().time and h.outcomes.back().time-start <= 1000)
	h.check("released "+side,true,w.playable(w._scope) and h.core.gates.gameplay_input())
	if h.rendered:
		h.observations[side+"_audio"] = {"submissions":audio.submissions-submissions,"voices":audio.voices.keys()}
		var ambient := 0
		for source: String in audio.voices:
			if source.begins_with("environment:") and audio.voices[source].serial>serial: ambient += 1
		h.check("static passage has no action-door cue "+side,submissions+ambient,audio.submissions)
		h.check("live audio camera and no old voices "+side,true,audio.listener==h.shell.view_camera and audio.voices.values().all(func(v): return v.serial>serial))
		h.check("no PH music or dungeon ambience "+side,true,w.music_site(w._scope).is_empty() and not audio.get_node("DungeonAmbience").is_processing() and audio.get_node("DungeonSceneryAudio")._ticket.is_empty())
		if is_instance_valid(h.shell.dungeon_music):
			var current: Dictionary = w.music_context(w._scope)
			h.check("committed music context "+side,current,h.shell.dungeon_music._context)
	return h.result().ok


func _position(h) -> Vector3:
	return h.shell.placement.frame_position()-h.core.world.spatial.translation

var _idle_us := []
func observe(start: int, _shell: RefCounted) -> void:
	if _idle_us.size()<32: _idle_us.append(Time.get_ticks_usec()-start)

func _idle(h,label: String) -> void:
	var w: RefCounted = h.core.world
	var start: int = w.residency.revision
	var jobs: int = w.residency._jobs.size()
	_idle_us = []
	h.host.physics_probe = self
	await h.frames(34)
	h.host.physics_probe = null
	h.host.coverage_probe_usec = -1
	h.observations[label+"_idle"] = {"us":_idle_us,"jobs":jobs,"bodies":h._counts().bodies}
	h.check(label+" stable idle",true,_idle_us.size()==32 and w.residency.revision==start and jobs==w.residency._jobs.size() and w.playable(w._scope))

func _settle_streets(h, label: String) -> bool:
	var r: RefCounted = h.core.world.residency
	var start := Time.get_ticks_usec()
	var maximum := 0
	var busy := 0
	var last := start
	var moments := []
	for i in 360:
		await h.frames(1)
		var now := Time.get_ticks_usec()
		maximum = maxi(maximum,now-last)
		last = now
		var running := 0
		var ready := 0
		for job: Dictionary in r._jobs.values():
			if job.phase == "ready": ready += 1
			elif job.phase != "failed": running += 1
		busy = maxi(busy,running)
		if moments.is_empty() or moments.back()[1] != ready: moments.append([i,ready,now-start])
		if not h.core.snapshot().ready or (i >= 12 and running == 0): break
	var rows := {}
	for id: String in r._jobs:
		var j: Dictionary = r._jobs[id]
		rows[id] = [j.phase,j.get("reason",""),j.unit.measured,j.unit.bodies.size(),j.unit._shapes.size()]
	h.observations[label] = {"rows":rows,"max_us":maximum,"us":last-start,"busy":busy,"growth":moments,"bodies":h._counts()}
	h.check("settled registered blocks "+label,true,h.core.snapshot().ready and not rows.is_empty() and rows.keys().all(func(id): return r._usable(id)))
	return h.result().ok

func _edge(h, terrain) -> void:
	var w: RefCounted = h.core.world
	h.observations.arch_position = _position(h)
	await _idle(h,"field")
	if not await terrain._place(h,51.2,430,180): return
	if not await terrain._place(h,51.2,606.0,180): return
	if not await _settle_streets(h,"approach"): return
	h.check("outside town","",w.presence(w._scope).town)
	if not await terrain._place(h,48.5,606.0,180): return
	if not await terrain._walk(h,"town approach",Vector3.BACK,4.0,KEY_W,0): return
	h.check("entered town",SITE,w.presence(w._scope).town)
	if not await terrain._place(h,51.2,710.4,180): return
	if not await _settle_streets(h,"central"): return
	if not await terrain._place(h,-153.6,710.4,180): return
	if not await _settle_streets(h,"western"): return
	var all: Dictionary = h.observations.central.rows.merged(h.observations.western.rows)
	h.check("all twelve placements",12,all.size())
	if not h.result().ok: return
	await _idle(h,"western")
	var request := {"layout":w._state.layout,"generation":w.spatial.generation(),"session":w._scope,"intent":"general","site":site}
	var result: Dictionary = w.crossing.teleport(h.core.provider,request,func(_ticket,s,m): return s==site and m=="east-approach")
	if result.get("kind")=="pending":
		for i in 300:
			if not w.crossing.busy(): break
			await h.frames(1)
		if h.outcomes.back().ticket==result.ticket: result=h.outcomes.back()
	h.observations.general = result
	h.check("ordered approach uses live terrain height",true,result.ok and result.get("marker")=="east-approach" and absf(_position(h).x-159.0)<0.1 and _position(h).y>120.0)

	if h.result().ok: await _replace_bed(h)

func _replace_bed(h) -> void:
	var w: RefCounted = h.core.world
	var r: RefCounted = w.residency
	var target := "packs/classic#gothway/placement-00003"
	var original: Dictionary = r.handle(target)
	var old: Dictionary = r._jobs[target].lease.duplicate(true)
	var former: WeakRef = weakref(r._jobs[target].unit.root)
	var wait := []
	var dispatch := func(lease: Dictionary, admit: Callable):
		if lease.id == target: wait.append(lease)
		else: admit.call(lease,true)
	r._observer = dispatch
	var independent: int = h.core.gates.acquire("another-owner",w._scope,["save"])
	h.check("refresh at active settlement",true,original.ok and r._window.replace([Vector2i(109,159)]))
	if not h.result().ok: return
	for i in 480:
		await h.frames(1)
		if not wait.is_empty() or r.failed: break
	r._observer = Callable()
	r.admit(old,true)
	h.check("old street retired before new contact",true,wait.size()==1 and not r.door(original,"shop-east").ok and r._jobs[target].phase=="requested" and r.waiting() and not h.core.gates.gameplay_input() and not h.core.gates.simulation())
	if not h.result().ok: return
	r.admit(wait.front(),true)
	for i in 360:
		await h.frames(1)
		if not r.waiting(): break
	var token: Dictionary = r.handle(target)
	h.check("new collision, no stale assignment",true,token.ok and token!=original and r.door(token,"shop-east").ok and former.get_ref()==null and w.playable(w._scope) and h.core.gates.gameplay_input() and h.core.gates.blocked("save"))
	h.check("independent hold preserved",true,h.core.gates.release(independent,"another-owner") and not h.core.gates.blocked("save"))

func _walk_course(h) -> void:
	var w: RefCounted = h.core.world
	var initial: Dictionary = h._facts()
	for point: Vector2 in [Vector2(65,10),Vector2(48.5,300),Vector2(48.5,604),Vector2(48.5,610),Vector2(48.5,715),Vector2(48.5,820),Vector2(48.5,848),Vector2(62.6,848),Vector2(62.6,856.625)]:
		if not await _leg(h,"out "+str(point),point): return
	h.check("next pixel and real town",[[109,159],SITE],[w.spatial._view.pixel,w.presence(w._scope).town])
	var shop := Vector3(60.8,129.175,856.625)
	h.aim(shop+w.spatial.translation)
	await h.frames(4)
	var interact := preload("res://tests/exterior_area_cases.gd").new()
	await interact._press(h,KEY_3)
	await h.frames(68)
	var info := await interact._click_entrance(h)
	h.check("door visible at end of walk","First Class Supply Store",info.get("reason",""))
	if not h.result().ok: return
	var hit: Dictionary = h.core.interactions.target().target
	await _enter(h)
	if not h.result().ok: return
	h.aim(shop+w.spatial.translation)
	await h.frames(4)
	await _enter(h)
	if not h.result().ok: return
	for point: Vector2 in [Vector2(62.6,848),Vector2(48.5,848),Vector2(48.5,604),Vector2(48.5,300),Vector2(65,10)]:
		if not await _leg(h,"back "+str(point),point): return
	if not await _arch(h): return
	h.check("home pixel after return",[[109,158],""],[w.spatial._view.pixel,w.presence(w._scope).town])
	h.check("retired street and old hit",true,w.residency._jobs.is_empty() and not w.residency.door(hit.area,hit.id).ok)
	h.observations.at_arch = h._counts()
	var final: Dictionary = h._facts()
	for key: String in ["character","equipment","population","loot","piles","notes","visit"]:
		h.check("same "+key,initial[key],final[key])
	if h.result().ok: await h._cross("enter")

## Approach the arch from the west side of the pile. Keep the last
## few steps independent of any lateral deflection in the long field leg.
func _arch(h) -> bool:
	if not await _leg(h,"arch approach",Vector2(63.5,-67)): return false
	return await _leg(h,"arch threshold",Vector2(64.4,-70.25),false)

## Route points are in the unshifted exterior frame, in metres. The only
## motion during these legs is ordinary player input and MOVE simulation.
func _leg(h, name: String, goal: Vector2, run := true) -> bool:
	var w: RefCounted = h.core.world
	var first := _position(h)
	var start := Vector2(first.x,first.z)
	var length := goal.distance_to(start)
	var direction := start.direction_to(goal)
	var yaw := rad_to_deg(atan2(direction.x,-direction.y))
	h._progress(name+" from "+str(first))
	h.check(name+" facing",true,h.shell.view.place_facing(w._scope,{"version":1,"yaw":yaw,"pitch":0.0}))
	if not h.result().ok: return false
	await h.frames(2)
	var last := first
	var worst := 0
	var peak := 0.0
	var stalled := 0
	var frames := 0
	var pending := 0
	var distance := 0.0
	var holds := 0
	var highest := 0
	var start_us := Time.get_ticks_usec()
	var previous := start_us
	var generation: int = w.spatial.generation()
	var pixels := []
	var gap := 0
	if run: h.key(KEY_SHIFT,true)
	h.key(KEY_W,true)
	for i in ceili(180+length*40):
		await h.frames(1)
		var now := Time.get_ticks_usec()
		worst = maxi(worst,now-previous)
		previous = now
		if not h.core.snapshot().ready or not h.shell.ground.reason.is_empty(): break
		var p := _position(h)
		var point: Array = w.spatial._view.pixel
		if pixels.is_empty() or pixels.back() != point: pixels.append(point.duplicate())
		highest = maxi(highest,w.residency._jobs.size())
		frames += 1
		if i%240 == 239: h._progress(name+" "+str(p))
		if w.residency.waiting():
			pending += 1
			if h.core.gates.simulation() or h.core.gates.gameplay_input() or not h.core.gates.blocked("save"): break
			continue
		if pending > 0:
			h.key(KEY_W,false)
			if run: h.key(KEY_SHIFT,false)
			if run: h.key(KEY_SHIFT,true)
			h.key(KEY_W,true)
			holds += pending
			pending = 0
		if h.shell.placement.air.airborne: gap += 1
		var delta := p-last
		peak = maxf(peak,delta.length())
		stalled = stalled+1 if delta.length() < 0.002 else 0
		last = p
		distance = direction.dot(Vector2(p.x,p.z)-start)
		if distance >= length-0.045 or stalled >= 15: break
	h.key(KEY_W,false)
	if run: h.key(KEY_SHIFT,false)
	await h.frames(3)
	var row := {"from":first,"to":last,"frames":frames,"peak_m":peak,"holds":holds,"max_jobs":highest,"max_us":worst,"us":previous-start_us,"air_frames":gap,"pixels":pixels,"frames_changed":w.spatial.generation()-generation,"delta_m":distance,"reason":h.shell.ground.reason}
	h.observations[name] = row
	h.check(name,true,h.core.snapshot().ready and h.core.gates.simulation() and distance >= length-0.045 and peak < 0.5 and last.distance_to(Vector3(goal.x,last.y,goal.y)) < 0.5 and not h.shell.placement.air.airborne)
	return h.result().ok


static func recover(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var pending := {
		"z-ambiguous.json":["Ambiguous duplicate exterior","market"],
		"z-bed.json":["Overlapping physical street beds","tile_origin"],
		"z-height.json":["Terrain edit conflicts with dry street support","channels"]}
	if h.stage == "town-auto-mod": pending = {"z-unknown.json":["Missing classic site for place-99999/","building_rules"]}
	if h.stage=="town-map-invalid":
		pending = {"z-region.json":["Missing rulers reference","building_rules"],"z-view.json":["Required place map view","default"]}
		pending["z-allow_indoor_browsing.json"] = ["Expected boolean allow_indoor_browsing","default"]
		pending["z-indoor_teleport.json"] = ["Invalid place map field indoor_teleport","default"]
		pending["z-identify_ms.json"] = ["Invalid map identify_ms","default"]
		pending["z-outlines.json"] = ["Expected boolean outlines","default"]
		pending["z-road_records.json"] = ["Expected unique map road_records","default"]
		pending["z-layers.json"] = ["Expected enabled map layers","default"]
		pending["z-colors.json"] = ["Expected six-digit map color road","default"]
	if h.stage=="town-placed-invalid":
		pending = {"z-fiction.json":["Invalid placed reference absent-work","placed.fixtures.packs/inn.staff#case.work"],
			"z-duplicate.json":["Conflicting fixture","placed.fixtures.packs/inn.staff#double.record"],
			"z-part.json":["Invalid placed name bank","entrance"],
			"z-clash.json":["Ambiguous placement","placed.slots.packs/inn.staff#conflict.record"],
			"z-missing.json":["Invalid placed reference","placed.slots.packs/inn.staff#clerk.bank"]}
	if h.stage=="town-crowd-invalid":
		pending = {"z-bad-weights.json":["Invalid civilian roles weights","entrance"],
			"z-empty.json":["Invalid civilian banks","entrance"],
			"z-missing.json":["Missing outdoor civilian reference","civilians.regions.packs/classic#region-17"]}
		if FileAccess.file_exists(h.sandbox.path_join("talk")):
			pending.merge({"z-table.json":["Invalid Talk table","entrance"],"z-order.json":["Unsupported regional direction","entrance"],"z-link.json":["Missing Talk region","talk.topics.packs/night.streets#bad"]})
	if h.stage=="town-fast-invalid":
		pending = {"z-bad-count.json":["Invalid map trip_tick_ms","default"],
			"z-bad-rate.json":["Invalid travel rate foot","entrance"],
			"bad-art.json":["sky panorama is required","travel.atmosphere.Rain"],
			"z-bad-site.json":["Missing travel location","travel.closed"],
			"z-bad-street.json":["Arrival outside the fitted street approach","markers"]}
	h.observations.rejected = []
	for i in pending.size():
		var failed: Dictionary = controller.prepared_content
		if not failed.has("ticket"):
			h.observations.failure = failed
			h.check("candidate prepared before rejection",true,false)
			return false
		h.check("failed candidate is private "+str(i),true,not failed.ok and registry.content_ticket() < 0 and not registry.check_commit(failed.ticket,controller.mods).ok)
		if not h.result().ok or failed.get("issues",[]).is_empty(): return false
		var issue: Dictionary = failed.issues[0]
		h.observations.rejected.append(issue)
		var file: String = issue.get("provider",{}).get("file","")
		if file.is_empty() and issue.get("source","").begins_with("{"): file = JSON.parse_string(issue.source).file
		var expected: bool = file in pending and issue.reason.contains(pending[file][0]) and issue.get("record")==pending[file][1]
		h.check("diagnostic on responsible patch "+str(i),true,issue.omittable and file in pending and expected)
		if not h.result().ok: return false
		pending.erase(file)
		h.check("omit only "+file,true,registry.omit(issue.token,failed.ticket,controller.mods).ok)
		controller.check_content()
		h.check("obsolete correction unusable "+file,false,registry.omit(issue.token,failed.ticket,controller.mods).ok)
	h.check("valid definitions recovered privately",true,pending.is_empty() and controller.prepared_content.ok)
	if not h.result().ok: return false
	var ready: int = controller.prepared_content.ticket
	h.check("clean candidate",true,registry.check_commit(ready,controller.mods).ok)
	if h.stage=="town-placed-invalid": return load("res://tests/placed_cases.gd").repair_package(h,ready)
	if h.stage=="town-crowd-invalid": return load("res://tests/civilian_mod_cases.gd").stale(h,ready)
	if h.stage in ["town-auto-mod","town-map-invalid","town-fast-invalid"]: return h.result().ok
	# Replace the disposable manifest and inputs with the original valid mod.
	h.case_mode = "town-mod"
	if not install(h): return false
	controller.mods.rescan()
	h.check("stale candidate refused",true,registry.check_commit(ready,controller.mods).get("kind") == "stale" and not registry.reserve_commit(ready,controller.mods).ok)
	controller.check_content()
	return h.result().ok

static func recovered(h) -> void:
	var registry: RefCounted = h.host.controller.providers.definitions
	var areas: Dictionary = registry.point_query(Mods.DOMAIN,{"op":"district","host":"packs/ph#exterior","pixel":Vector2i(109,159)})
	h.check("published independent same-pixel candidates",true,areas.ok and areas.sites.size()==2)
	if not h.result().ok: return
	var active: int = registry.content_ticket()
	var denied: Dictionary = registry.prepare(h.host.controller.mods,false)
	h.check("locked publication rejects another candidate",true,denied.get("kind")=="locked" and registry.content_ticket()==active and not registry.commit(active,false).ok)
	areas.sites.clear()
	var retained: Dictionary = registry.point_query(Mods.DOMAIN,{"op":"district","host":"packs/ph#exterior","pixel":Vector2i(109,159)})
	h.check("both placed sites survive a rejected replacement and detached edit",true,retained.ok and retained.sites.size()==2 and h.boundaries.is_empty() and h.outcomes.is_empty() and not h.core.snapshot().ready)
	for key: String in [SITE,EXTRA]:
		var result: Dictionary = registry.point_query(Mods.DOMAIN,{"op":"area","host":"packs/ph#exterior","site":key})
		h.check("surviving policy "+key,true,result.ok and result.area.buildings.size()==1)

## Installed one-block town in the same map cell. Reuse GENRAM00 in an
## independently authored occurrence. No MAPS named-building list applies.
static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/Crossroads")
	var mode: String = h.case_mode
	if mode in ["town-map-mod","town-map-invalid"] or h.get("map_review") in ["installed","loose","legacy","disabled"]: return load("res://tests/map_mod_cases.gd").install(h)
	if mode == "town-auto-mod":
		var resources := ["rules.json"]
		var change := {"place-04329/placement-00000/building-0010":{"name":"Burgley Exchange","locked":true}}
		var patch := Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":{"overrides":change}}}])
		if not Mods._put(root.path_join("rules.json"),patch): return false
		if not Mods._put(root.path_join("mod.json"),{"manifest_version":1,"id":"crossroads","version":"1.0.0","name":"Crossroads","capabilities":["data.dungeon-crossing-v1"],"content":resources}): return false
		change.values()[0].erase("locked")
		change.values()[0].name = "Burgley Mercantile"
		if not Mods._put(mods.root.path_join("Overrides/market.json"),Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":{"overrides":change}}}])): return false
		var unknown := {"place-99999/placement-00000/building-0010":{"locked":false}}
		if not Mods._put(mods.root.path_join("Overrides/z-unknown.json"),Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":{"overrides":unknown}}}])): return false
		return Mods._enable(mods,"crossroads")
	var installed := mode in ["town-mod","town-loose","town-growth","town-invalid"]
	if installed:
		var manifest := {"manifest_version":1,"id":"crossroads","version":"1.0.0","name":"Crossroads",
			"capabilities":["data.dungeon-crossing-v1","data.layout-inputs-v1","data.geography-inputs-v1"],
			"content":["sites.json","layouts.json","areas.json"]}
		var v := {"schema":"geography-inputs-v1","kind":"location","mappings":[],
			"data":{"name":"Crossroads","region":"packs/classic#region-17","position":[109,159],"type":0,"dungeon":2,
			"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false}}}
		var grid: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mods.STOCK+"gothway_layout.json")).entries[0].value.data.location_assembly
		var piece: Dictionary = grid.streets.blocks[3]
		grid.streets.width = 1
		grid.streets.height = 1
		grid.streets.blocks = [piece]
		grid.streets.models.clear()
		grid.doorways.links[0].outside_offset = [1.1,0,0]
		var transform: Dictionary = grid.doorways.links[0].exterior.guard.transform.duplicate(true)
		var layout := preload("res://scripts/data/layout_inputs.gd").value("layout",{"mode":"authored","location":EXTRA,"location_assembly":grid,
			"placements":[{"id":piece.id,"context":"exterior","block":piece.block,"transform":transform}]})
		var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mods.STOCK+"settlements.json")).entries[0].value
		a.site = EXTRA
		a.layout = EXTRA
		a.tile_origin = [100,40]
		a.markers[0].position = [98,0.91,-58.575]
		a.buildings[0].name = "Crossroads Trading Post"
		if mode == "town-growth": a.buildings[0].access.locked = true
		a.buildings[0].access.name_seed = 0
		a.buildings[0].access.faction = 0
		if not Mods._put(root.path_join("sites.json"),Mods.envelope("geography.inputs",PATH,"add",[{"id":"market","value":v}])): return false
		if not Mods._put(root.path_join("layouts.json"),Mods.envelope("layout.inputs",PATH,"add",[{"id":"market","value":layout}])): return false
		if not Mods._put(root.path_join("areas.json"),Mods.envelope(Mods.DOMAIN,PATH,"add",[{"id":"market","value":a}])): return false
		if mode == "town-invalid":
			manifest.capabilities.append("data.terrain-v1")
			manifest.content.append_array(["z-ambiguous.json","z-bed.json","z-height.json"])
			var edit := preload("res://tests/terrain_cases.gd").edit("ridge",[109,159],[658,485,688,530],{"height_m":200})
			var domain := preload("res://scripts/data/terrain_inputs.gd").DOMAIN
			if not Mods._put(root.path_join("z-height.json"),Mods.envelope(domain,PATH,"add",[edit])): return false
			var bad: Dictionary = layout.data.duplicate(true)
			bad.location_assembly.doorways.links.append(bad.location_assembly.doorways.links[0].duplicate(true))
			bad.location_assembly.doorways.links[1].id = "alias"
			if not Mods._put(root.path_join("z-ambiguous.json"),Mods.envelope("layout.inputs",PATH,"patch",[{"id":"market","value":{"data":bad}}])): return false
			if not Mods._put(root.path_join("z-bed.json"),Mods.envelope(Mods.DOMAIN,PATH,"patch",[{"id":"market","value":{"tile_origin":[88,40]}}])): return false
		if not Mods._put(root.path_join("mod.json"),manifest): return false
		if mode == "town-loose":
			if DirAccess.make_dir_recursive_absolute(mods.root.path_join("Overrides")) != OK: return false
			var catalog := FileAccess.open(mods.root.path_join("Overrides/wayside.csv"),FileAccess.WRITE)
			if catalog == null: return false
			catalog.store_line("schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value")
			catalog.store_line("text-catalog-v1,text-token-v1,hud,en,building.quality.270,add,en,false,false,,false,The shelves are freshly stocked.")
			catalog.close()
			a.buildings[0].lighting = {"ambient":0.8,"energy":0.4,"range":5.5}
			a.buildings[0].name = "Wayside Trading Post"
			grid.doorways.links[0].outside_offset = [1.45,0,0]
			if not Mods._put(mods.root.path_join("Overrides/market.json"),Mods.envelope(Mods.DOMAIN,PATH,"patch",[{"id":"market","value":{"buildings":a.buildings}}])): return false
			if not Mods._put(mods.root.path_join("Overrides/room.json"),Mods.envelope("layout.inputs",PATH,"patch",[{"id":"market","value":{"data":layout.data}}])): return false
		if not Mods._enable(mods,"crossroads"): return false
	if h.stage == "town-changed":
		var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Mods.STOCK+"gothway_layout.json"))
		source.entries[0].value.data.location_assembly.doorways.links[0].outside_offset = [1.15,0,0]
		if not Mods._put(mods.root.path_join("Overrides/changed-return.json"),source): return false
		mods.rescan()
	return true


extends RefCounted
## DEV-014. Production startup and locked reads, without a character course.
const Cell = preload("res://scripts/world/terrain_cell.gd")
const TerrainWindow = preload("res://scripts/world/terrain_window.gd")
const Clock = preload("res://scripts/time/calendar_clock.gd")
const HOME := Vector2i(109,158)
const Geo = Cell.Geo
const Inputs = Cell.Inputs
const Mods = preload("res://tests/ph_crossing_mods.gd")
const PH := [109,158]
const STOCK := "packs/stock"
const MARSH := "packs/marsh"

static func edit(id: String, pixel: Array, rect: Array, channels: Dictionary, priority := 1, margin := 0.0, site := "") -> Dictionary:
	return {"id":id,"value":{"schema":"terrain-v1","kind":"edit","priority":priority,"pixel":pixel,"rect_m":rect,
		"channels":channels,"blend_m":margin,"site":site,"provenance":"DEV-014 terrain fixtures"}}

static func plant(id: String, habitat: String, surfaces: Array, seasons: Array) -> Dictionary:
	return {"id":id,"value":{"schema":"terrain-v1","kind":"plant","behavior":"decorative","habitat":habitat,"surfaces":surfaces,
		"seasons":seasons,"weight":100,"density":1,"climates":[],"height_m":[-10,1000],"max_slope_deg":90,
		"variants":3,"provenance":"DEV-014 wetland pool"}}

static func package(mods: RefCounted, id: String, files: Dictionary, dependencies := []) -> bool:
	var root: String = mods.root.path_join("Mods/"+id)
	var manifest := {"manifest_version":1,"id":id,"version":"1.0.0","name":id,"capabilities":["data.terrain-v1","data.geography-inputs-v1"],"content":files.keys(),"dependencies":dependencies}
	for name: String in files:
		if not Mods._put(root.path_join(name),files[name]): return false
	return Mods._put(root.path_join("mod.json"),manifest) and Mods._enable(mods,id)

static func _extension() -> Dictionary:
	var values := {"bounds":[1000,0,1001,500],"unit":"classic-height-u8","layout":"row-major-north-down-v1","heights":[],"climates":[],"detail":[]}
	for i in 500:
		values.heights.append(27)
		values.climates.append(Geo.ref("climate-232"))
		values.detail.append(range(1,26))
	return Geo.value("samples",values)

static func _landscape(mods: RefCounted) -> bool:
	var extent := {"frame":Geo.Formats.FRAME,"unit":"map-pixel","bounds":[0,0,1001,500],"tiles":[Geo.ref("classic-samples"),MARSH+"#extension"]}
	var sites := [{"id":"extension","value":_extension()}]
	for id: String in ["north","south"]:
		sites.append({"id":id,"value":Geo.value("location",{"name":"Landing","region":Geo.ref("region-17"),"position":PH,"type":0,"dungeon":2,
			"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false}})})
	var wet := {"reference":"inlet","level_m":55,"mode":"depth-enabled"}
	var rows := [
		edit("inlet",[108,158],[750,80,819.2,410],{"height_m":5,"water":wet}),
		edit("bank",PH,[0,80,60,225],{"height_m":210,"surface":STOCK+"#grass"}),
		edit("headland",PH,[0,225,60,410],{"height_m":210,"surface":STOCK+"#stone"}),
		edit("hill",[108,158],[725,520,793.6,630],{"height_m":520},1,51.2),
		edit("north",PH,[96,80,195,200],{"height_m":220,"exclude":true,"surface":STOCK+"#stone"},1,25.6,MARSH+"#north"),
		edit("south",PH,[96,230,195,345],{"height_m":260,"exclude":true,"appearance":STOCK+"#beach"},2,25.6,MARSH+"#south"),
		edit("road",PH,[140,125,330,275],{"height_m":242,"exclude":true},3),
		plant("reed","shore",[STOCK+"#grass"],["winter"]),
		plant("lily","aquatic",[],["winter"])]
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/geography/terrain.json"))
	legacy.operation = "replace"
	for entry: Dictionary in legacy.entries:
		if entry.id == "active": entry.value.erase("window")
	return package(mods,"marsh",{
		"legacy.json":legacy,
		"extent.json":Mods.envelope(Geo.DOMAIN,Geo.BASE_PATH,"patch",[{"id":"extent","value":{"data":extent}}]),
		"sites.json":Mods.envelope(Geo.DOMAIN,MARSH,"add",sites),
		"landscape.json":Mods.envelope(Inputs.DOMAIN,MARSH,"add",rows)})

func install(h) -> bool:
	h.check("independent geography pins",true,FileAccess.file_exists("res://tests/geography_source_observation.json"))
	if h.stage == "terrain-seams":
		var rows := []
		for x in 2:
			for z in 2:
				var rect := [755 if x == 0 else 0,755 if z == 0 else 0,819.2 if x == 0 else 70,819.2 if z == 0 else 70]
				rows.append(edit("bank"+str(x)+str(z),[109+x,158+z],rect,{"surface":STOCK+"#stone","height_m":334,"exclude":true},1+2*x+z,25.6))
		var rock := Mods.envelope(Inputs.DOMAIN,"packs/banks","add",rows)
		h.check("four authored corners",true,package(h.host.controller.mods,"banks",{"rock.json":rock}))
	if h.stage == "terrain-cells": h.check("wetland and complete extension",true,_landscape(h.host.controller.mods))
	if h.stage == "terrain-review": h.check("review packages installed",true,garden(h.host.controller.mods,true))
	if h.stage == "terrain-growth":
		var frost := plant("frost","land",[STOCK+"#grass"],["winter"])
		frost.value.climates = [Geo.ref("climate-231")]
		var add := Mods.envelope(Inputs.DOMAIN,GARDEN,"add",[frost])
		h.check("one added seasonal rule",true,package(h.host.controller.mods,"garden",{"plant.json":add}))
	return h.result().ok

func recover(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var expected := {"wrong.json":"surfaces","z-overlap.json":"rect_m","harvest.json":"harvest","gap.json":"gap","limits.json":"active"}
	h.observations.rejections = []
	for k in expected.size():
		var failed: Dictionary = controller.prepared_content
		h.check("no partial publication "+str(k),true,not failed.ok and registry.content_ticket() == -1 and not registry.check_commit(failed.ticket,controller.mods).ok and not registry.point_query(Inputs.DOMAIN,{"op":"window"}).ok)
		if not h.result().ok or failed.issues.is_empty(): return false
		var issue: Dictionary = failed.issues[0]
		h.observations.rejections.append(issue)
		var file: String = issue.get("provider",{}).get("file","")
		h.check("field winner owns failure "+str(k),true,issue.omittable and issue.provider.provider == "garden" and expected.get(file) == issue.record)
		if not h.result().ok: return false
		expected.erase(file)
		h.check("omit only failed contribution "+file,true,registry.omit(issue.token,failed.ticket,controller.mods).ok)
		controller.check_content()
		h.check("spent ticket cannot publish or omit "+str(k),true,not registry.omit(issue.token,failed.ticket,controller.mods).ok and not registry.check_commit(failed.ticket,controller.mods).ok)
	h.check("all rejected, corrected retry",true,expected.is_empty() and controller.prepared_content.ok)
	return h.result().ok

func published(h) -> void:
	var providers: RefCounted = h.host.controller.providers
	var registry: RefCounted = providers.definitions
	var ticket: int = registry.content_ticket()
	h.observations.terrain_validation = registry.timings.validators.get(Inputs.DOMAIN)
	h.check("locked content",true,ticket >= 0 and registry.preparation_gate().kind == "locked")
	if not h.result().ok: return
	var pins: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/geography_source_observation.json"))
	for pin: Dictionary in pins.pins:
		var p := [int(pin.pixel[0]),int(pin.pixel[1])]
		var raw: Dictionary = providers.geography.sample(registry,p[0],p[1])
		var input: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"terrain","pixel":p})
		h.check("source and neighborhood "+str(p),true,raw.ok and input.ok and input.unit == "classic-height-u8")
		if not h.result().ok: return
		var tap: Dictionary = input.taps[4]
		var inner: Array = pin.inner_reversed
		h.check("coarse, raw and reversed classic "+str(p),true,raw.value == pin.coarse and tap.coarse == pin.coarse and Geo.Common.equal_input(raw.detail,pin.detail) and Geo.Common.equal_input(Geo.detail_neighborhood(raw.detail).samples,inner))
		h.check("north-down terrain and shifted climate "+str(p),true,Geo.Common.equal_input(tap.inner,inner.slice(6)+inner.slice(3,6)+inner.slice(0,3)) and raw.climate_source_pixel == [p[0]+1,p[1]] and tap.climate == Geo.ref("climate-"+str(int(pin.climate_aligned))))
		if not h.result().ok: return
	var first := Cell.new()
	var start := Time.get_ticks_usec()
	var built := first.generate(registry,PH,"winter",ticket)
	h.observations.first_usec = Time.get_ticks_usec()-start
	h.check("entrance production build",true,built.ok)
	if not built.ok:
		h.observations.failure = built
		return
	var sample := first.vertex(21,16)
	h.observations.cell = first.summary()
	h.observations.entrance = sample
	h.observations.unedited_m = first.vertex(10,12).height_m
	if h.stage=="terrain-smoke":
		var north := _build(h,registry,[109,157],ticket)
		if north==null: return
		var blocked: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"elevation","pixel":[-1,0]})
		var halo: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"elevation","pixel":PH})
		var corner: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"elevation","pixel":[0,0]})
		h.check("bounded elevation lookup",true,not blocked.ok and halo.ok and halo.reads==25 and halo.coarse[12]==25)
		h.check("outer coarse taps clamp only at world bounds",true,corner.ok and corner.reads==9 and corner.coarse[0]==corner.coarse[12])
		h.check("DFU cubic coefficients",2.453125,Cell.Heights.cubic(1,2,4,8,0.25))
		h.check("inland and coastal support elevations",true,absf(first.vertex(10,12).height_m-282.48358)<0.001 and absf(north.vertex(4,17).height_m-29.60054)<0.001)
		var seam := true
		for j in range(-1,2):
			for x in range(-1,Cell.SIDE+2):
				seam = seam and north._heights[Cell.index(x,Cell.SIDE+j)]==first._heights[Cell.index(x,j)]
		h.check("repeated support rows agree exactly",true,seam)
		h.check("complete north-south halo",true,_edge(north,first,false))
	h.check("PH source or authored elevation",true,sample.height_m == (318.0 if h.stage == "terrain-review" else 312.0) and sample.excluded and sample.water.is_empty() and sample.placement.is_empty())
	h.check("stock support classification stays provisional",true,not first.summary().installed and first.summary().spacing_m == 25.6 and sample.surface == "packs/stock#grass")
	h.check("reject stale request",false,Cell.new().generate(registry,PH,"winter",ticket-1).ok)
	h.check("reject outside and fractional destination",true,not Cell.new().generate(registry,[-2,0],"summer",ticket).ok and not Cell.new().generate(registry,[0.5,1],"summer",ticket).ok)
	if not h.result().ok: return
	var window := _window(h,registry,ticket)
	if window == null: return
	var required := {HOME:true}
	var admitted: Dictionary = window.claim("host",required)
	h.check("scheduled host admission",true,admitted.ok and window.status(required).pending and window.cell(HOME) == null)
	if not h.result().ok: return
	window.advance()
	h.check("acquisition alone grants no data",true,window.pending() and window.cell(HOME) == null)
	var cost := _drain(window)
	h.observations.scheduled_cell = cost
	h.check("one scheduled build matches production sampler",true,not window.pending() and window.cell(HOME) != null and _same(window.cell(HOME),first))
	if h.result().ok and h.stage in ["terrain-physical","terrain-seams","terrain-growth","terrain-cells"]:
		_physical(h,window)
	window.retire()
	if not h.result().ok: return
	if h.stage == "terrain-jobs":
		_jobs(h,registry,ticket,first)
		if h.result().ok: _recycle(h,registry,ticket)
	if h.stage == "terrain-cells": _cells(h,registry,ticket)
	if h.stage == "terrain-review": _winners(h,registry)
	if h.stage in ["terrain-smoke","terrain-growth"]:
		var ocean := _build(h,registry,[0,0],ticket)
		if ocean == null: return
		h.check("unrelated climate has no season work or land plants",true,not ocean.summary().seasonal and ocean.summary().placements == 0)
		var pool: Dictionary = registry.point_query(Inputs.DOMAIN,{"pixel":[0,0],"climate":ocean.summary().climate})
		h.check("point query drops ineligible climate records",true,pool.ok and pool.plants.size() == 1 and pool.plants[0].id == STOCK+"#scrub")
		var start_read := Time.get_ticks_usec()
		for i in 256: first.vertex(21,16)
		h.observations.read_256_usec = Time.get_ticks_usec()-start_read
		h.observations.buffers_bytes = _cell_bytes(first)
		var repeat := []
		for i in 4:
			var begin := Time.get_ticks_usec()
			var copy := _build(h,registry,PH,ticket)
			repeat.append(Time.get_ticks_usec()-begin)
			if copy == null: return
			h.check("same repeated build "+str(i),true,_same(first,copy))
		h.observations.repeat_usec = repeat
		var summer := _build(h,registry,PH,ticket,"summer")
		if summer == null: return
		h.check("season policy and stable samples",true,first._heights == summer._heights and first._surface == summer._surface and first._water == summer._water and (first._nature == summer._nature) == (h.stage == "terrain-smoke"))
		if h.stage == "terrain-growth": h.check("seasonal addition changes population",true,first._nature.size() > summer._nature.size())
		if h.stage == "terrain-growth" and h.result().ok: _season(h,registry,ticket)

static func _window(h, registry: RefCounted, ticket: int) -> RefCounted:
	var clock := Clock.new(h.core)
	clock._scope = "terrain-fixture"
	clock._policy = Clock.Policy.normalized(registry.query(Clock.Policy.DOMAIN,"policy","world").record.value)
	clock._timestamp = (clock._policy.seasons.spring-1)*Clock.Calendar.DAY-1
	var w := TerrainWindow.new()
	var owner := {"session":clock._scope,"host":"dry","layout":10,"content":ticket}
	var opened := w.open(registry,clock,owner,func(): return registry.content_ticket() == ticket)
	h.check("current DATA policy and TIME season",true,opened.ok and clock.query().calendar.season == "winter")
	if not opened.ok: return null
	w.metrics = {"builds":0}
	return w

static func _drain(w: RefCounted) -> Dictionary:
	var cost := {"steps":0,"usec":0,"max_usec":0,"peak_by_stage":{}}
	while w.pending() and cost.steps < 1024:
		var slot: Dictionary = w._slots[w._queue.front()] if not w._queue.is_empty() else {"phase":"decorate"}
		var phase: String = slot.cell._work.stage if slot.phase == "building" else slot.phase
		var start := Time.get_ticks_usec()
		w.advance()
		var elapsed := Time.get_ticks_usec()-start
		if w.coverage != null:
			var staging := 0
			for s: Dictionary in w._slots.values():
				if s.has("candidate"): staging += 1
			cost.peak_staged = maxi(cost.get("peak_staged",0),staging)
			cost.peak_bindings = maxi(cost.get("peak_bindings",0),staging+w.coverage.active.size())
		cost.peak_by_stage[phase] = maxi(cost.peak_by_stage.get(phase,0),elapsed)
		cost.steps += 1
		cost.usec += elapsed
		cost.max_usec = maxi(cost.max_usec,elapsed)
	return cost

const ANCHOR := {"pixel":[109,158],"tile_origin":[72,55]}

static func _physical(h, w: RefCounted) -> void:
	var root := Node3D.new()
	h.host.add_child(root)
	var cell: RefCounted = w.cell(HOME)
	var fit: Dictionary = cell.fit("packs/ph#exterior","packs/classic#place-04310",{"pixel":PH,"offset":[525.8,396.8]}, {})
	var layout := preload("res://scripts/data/layout_inputs.gd").lookup(w._registry,"packs/ph#exterior")
	var av: RefCounted = h.shell.dungeon_assembly.presentation
	h.check("dry floor fits before installation",true,fit.ok and layout.ok and av != null and w.mount(root,ANCHOR,fit,av,layout.record.value.data.location_assembly))
	if not h.result().ok: root.free(); return
	h.check("samples cannot authorize a physics step",true,w.status({HOME:true}).pending and not w.coverage.usable(HOME))
	h.observations.single = _installed_cost(w)
	h.observations.conflict = w.conflict
	h.check("registered body and surface",true,w.coverage.usable(HOME) and w.coverage.active.size() == 1 and not w.pending())
	if h.result().ok:
		var b: RefCounted = w.coverage.active[HOME]
		var sample: Dictionary = w.coverage.at(Vector3(160,0,-40))
		var space := root.get_world_3d().direct_space_state
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(160,100,-40),Vector3(160,-100,-40)))
		h.check("first Jolt ray matches signed triangle",true,sample.available and hit.get("collider") == b.body and absf(hit.position.y-sample.local_y) < 0.002 and hit.normal.dot(sample.normal) > 0.9999)
		b.body.collision_layer = 0
		h.check("unregistered cell cannot report coverage",false,w.coverage.at(Vector3(160,0,-40)).available)
		b.body.collision_layer = b.GROUND_LAYER
		var former: WeakRef = weakref(b.body)
		var old_bed: WeakRef = weakref(b.bed)
		var old_mesh: WeakRef = weakref(b.mesh)
		if h.result().ok:
			match h.stage:
				"terrain-seams": _seams(h,w,root)
				"terrain-physical": _cost(h,w)
				"terrain-growth": _spring(h,w)
				"terrain-cells":
					# Real extension samples exist, but v1 supplies no political map there.
					var outside := Vector2i(1000,158)
					h.check("extension requested alongside home",true,w.claim("motion",{outside:true}).ok)
					if h.result().ok:
						_drain(w)
						var refused: Dictionary = w.paths([{outside:true}])
						h.check("political refusal releases samples and preserves home",true,not refused.ok and refused.reason.begins_with("Political coverage unavailable") and not w.required_status.ok and not w._slots[outside].has("cell") and not w.coverage.usable(outside) and w.coverage.usable(HOME))
		var clock: RefCounted = w._clock
		w.retire()
		h.check("obsolete binding releases physics and render resources",true,old_bed.get_ref() == null and old_mesh.get_ref() == null and b.lease.is_empty())
		h.check("release actual body",true,former.get_ref() == null and root.get_child_count() == 0 and clock.committed.get_connections().is_empty() and space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(160,100,-40),Vector3(160,-100,-40))).is_empty())
	root.free()

static func _installed_cost(w: RefCounted) -> Dictionary:
	var cost := _drain(w)
	cost.merge(_size(w))
	return cost

static func _size(w: RefCounted) -> Dictionary:
	var result := {"bodies":0,"faces":0,"mesh_bytes":0,"shape_bytes":0,"draw_groups":0,"plants":0,
		"samples":_bytes(w),"inactive":w._inactive.size(),"pending":w.pending(),"metrics":w.metrics.duplicate()}
	for b: RefCounted in w.coverage.active.values():
		result.bodies += 1
		result.faces += b.mesh.surface_get_array_index_len(0)/3
		result.mesh_bytes += var_to_bytes(b.mesh.surface_get_arrays(0)).size()
		result.shape_bytes += var_to_bytes(b.bed.get_faces()).size()
		for node: Node in b.body.get_children():
			if node is MeshInstance3D: result.draw_groups += 1
		if is_instance_valid(b.scenery):
			for node: Node in b.scenery.get_children():
				result.draw_groups += 1
				result.plants += node.multimesh.instance_count
	return result

static func _cost(h, w: RefCounted) -> void:
	var east := HOME+Vector2i.RIGHT
	var west := HOME+Vector2i.LEFT
	w.bind_frame(ANCHOR,Vector3.ZERO,1,HOME)
	w.claim("motion",{HOME:true})
	w.claim("host",{})
	h.observations.square = _installed_cost(w)
	h.check("nine installed and decorated",true,w.coverage.active.size() == 9 and not w.pending() and h.observations.square.plants > 0)
	if not h.result().ok: return
	var token: Dictionary = w.handle(west)
	var original: WeakRef = weakref(w.coverage.active[west].body)
	var data: WeakRef = weakref(w.cell(west))
	w.claim("motion",{east:true})
	w.bind_frame(ANCHOR,Vector3.ZERO,2,east)
	h.observations.outbound = _installed_cost(w)
	h.check("eviction removes collision and links first",true,not w.inspect(token).ok and not w.coverage.links[HOME].has(west) and not w.coverage.active.has(west) and original.get_ref() == null and data.get_ref() != null)
	w.claim("motion",{HOME:true})
	w.bind_frame(ANCHOR,Vector3.ZERO,3,HOME)
	h.observations.reversal = _installed_cost(w)
	h.check("reactivate samples with a new lease",true,w.coverage.active.size() == 9 and w.cell(west) == data.get_ref() and w.handle(west).get("assignment") != token.assignment and w.coverage.path({west:true,HOME:true}))
	if not h.result().ok: return
	var prior: WeakRef = weakref(w.coverage.active[HOME].body)
	w.replace([HOME,east])
	h.observations.replacement = _installed_cost(w)
	h.check("complete replacement and release",true,prior.get_ref() == null and w.coverage.path({HOME:true,east:true}) and w._batch.is_empty())
	var metrics: Dictionary = w.metrics.duplicate()
	var start := Time.get_ticks_usec()
	var ready := true
	for i in 1000: ready = ready and not w.paths([{HOME:true}]).pending
	h.observations.idle_usec = Time.get_ticks_usec()-start
	h.check("idle reads do no work on the square",true,ready and metrics == w.metrics and not w.pending())
	# Losing a resident origin, including the original home, is ordinary.
	var far := HOME+Vector2i(3,0)
	w.bind_frame(ANCHOR,Vector3.ZERO,4,far)
	w.claim("motion",{far:true})
	h.check("fit survives unpinned home",true,not w.coverage.active.has(HOME) and w.coverage.fit.floor_m == 312.0)
	# Release pending build at teardown, including the disabled old child.
	for i in 50:
		w.advance()
		if w._slots[far].has("candidate"): break
	h.check("pending at retirement",true,w._slots[far].has("candidate"))

static func _seams(h, w: RefCounted, root: Node3D) -> void:
	var east := HOME+Vector2i.RIGHT
	var south := HOME+Vector2i.DOWN
	var corner := HOME+Vector2i.ONE
	var all_cells := {corner:true,south:true,east:true,HOME:true}
	var c: RefCounted = w.coverage
	var pause := {"hold":true}
	w._admission = func(lease: Dictionary): return lease.pixel != east or not pause.hold
	w.claim("motion",all_cells)
	w.bind_frame(ANCHOR,Vector3.ZERO,1,HOME)
	w.claim("host",{})
	for tick in 180:
		w.advance()
		if w._slots[east].get("built",false): break
	var touched := {}
	var tangent := {}
	h.check("closed tangent and diagonal",true,TerrainWindow.Routes.add_sweep(ANCHOR,Vector3(355.4,0,-43),3,tangent,12) and tangent.size() == 2 and TerrainWindow.Routes.add_sweep(ANCHOR,Vector3(355.4,0,349),3,touched,12) and touched == all_cells)
	h.check("reverse preparation, independent interior",true,c.usable(corner) and c.usable(south) and c.usable(HOME) and not w.paths([{HOME:true}]).pending and w.paths([touched]).pending and w.paths([tangent]).pending and w._slots[east].get("built",false))
	if not h.result().ok: return
	var delta := Vector3(-256,0,128)
	var previous: Dictionary = w.handle(HOME)
	var pending: RefCounted = w._slots[east].candidate
	h.check("pending terrain preserves indexed winding",true,pending.mesh.get_faces()==pending.bed.get_faces())
	root.position = delta
	root.force_update_transform()
	h.check("move ready bindings exactly once",true,c.recheck() and w.bind_frame(ANCHOR,delta,14,HOME) and w._slots[east].candidate == pending and not w.inspect(previous).ok)
	pause.hold = false
	h.observations.edited = _installed_cost(w)
	h.observations.mismatch = w.conflict
	h.check("current signed frame, corner and tangent",true,w._frame == 14 and c.path(touched) and c.path(tangent) and c.active[east] == pending and pending.body.global_position == delta)
	if not h.result().ok: return
	h.check("four exact modified borders",true,_edge(w.cell(HOME),w.cell(east),true) and _edge(w.cell(HOME),w.cell(south),false) and _edge(w.cell(east),w.cell(corner),false) and _edge(w.cell(south),w.cell(corner),true))
	var hits := []
	for dx: float in [-0.125,0.125]:
		for dz: float in [-0.125,0.125]:
			var p := delta+Vector3(358.4+dx,22.0-0.025,352+dz)
			var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP))
			var result: Dictionary = c.contact(hit)
			hits.append({"p":p,"hit":hit.get("position"),"surface":result.get("surface")})
			h.check("four stone banks "+str(p),true,result.get("surface") == STOCK+"#stone" and hit.position.distance_to(p) < 0.002 and hit.normal.y > 0.9999)
	h.observations.banks = hits
	if not h.result().ok: return
	var original: Dictionary = w.handle(HOME)
	var old: WeakRef = weakref(c.active[HOME].body)
	var one := {"remaining":1}
	w._admission = func(lease: Dictionary):
		if lease.pixel == east and one.remaining > 0:
			w._slots[east].cell._heights[Cell.index(0,12)] += 1.0
			one.remaining -= 1
		return true
	w.replace([east])
	for tick in 80:
		w.advance()
		if not w.conflict.is_empty(): break
	h.observations.sample_error = w.conflict
	h.check("one resolved split, compatible prior pair",true,w._retry and w.conflict.get("reason","").contains("sample mismatch") and c.path(touched) and w.inspect(original).ok and c.active[HOME].body == old.get_ref())
	var kept := true
	for tick in 140:
		w.advance()
		kept = kept and c.path(touched)
		if not w.pending(): break
	h.check("two-bank switch, one retry, stale handles",true,kept and old.get_ref() == null and w.conflict.is_empty() and w.metrics.get("rebuilds") == 1 and not w.inspect(original).ok)
	if not h.result().ok: return
	var before: Dictionary = w.handle(east)
	var stable: WeakRef = weakref(c.active[east].body)
	var damaged := []
	w._admission = func(lease: Dictionary):
		if lease.pixel == east:
			var b: RefCounted = w._slots[east].candidate
			b.shape.disabled = true
			damaged.append(weakref(b.body))
		return true
	w.replace([east])
	_drain(w)
	h.observations.collision_error = w.conflict
	h.check("rollback bad candidate twice, stop and keep old",true,w.conflict.get("reason","").contains("registration failed") and w.inspect(before).ok and stable.get_ref() == c.active[east].body and damaged.size() == 2 and damaged.all(func(r): return r.get_ref() == null) and c.path(touched) and not w.pending())
	if not h.result().ok: return
	w._admission = Callable()
	w.replace([east],true)
	h.check("incompatible prior bank conveys no path",true,stable.get_ref() == null and w.paths([touched]).pending and not w.paths([{HOME:true}]).pending and not c.links[HOME].has(east))
	_drain(w)
	h.check("repair both directions",true,c.path(touched) and w.conflict.is_empty())
	if not h.result().ok: return
	var remote := HOME+Vector2i(4,0)
	var ticket := {"generation":7}
	w.arrival({remote:true},ticket)
	for tick in 80:
		w.advance()
		if w._slots[remote].get("built",false): break
	if not w._slots[remote].get("built",false): h.check("staged cancellation",true,false); return
	var discarded: WeakRef = weakref(w._slots[remote].candidate.body)
	var late: Dictionary = w._slots[remote].candidate.lease
	w.finish_arrival(ticket,false)
	h.check("cancel private operation, refuse late success and failure",true,discarded.get_ref() == null and late.operation == ticket and not w.complete(late,{"ok":true}) and not w.complete(late,{"ok":false}) and c.path(touched) and not w.pending())

static func _spring(h, w: RefCounted) -> void:
	var east := HOME+Vector2i.RIGHT
	w.bind_frame(ANCHOR,Vector3.ZERO,1,HOME)
	var current: Dictionary = w.handle(HOME)
	var b: RefCounted = w.coverage.active[HOME]
	var old: WeakRef = weakref(b.scenery)
	var winter: int = b.cell._nature.size()
	var rid: RID = b.body.get_rid()
	w.claim("motion",{HOME:true,east:true})
	var delayed := _advance_to_delivery(w)
	var event: Dictionary = w._clock._commit("fixture",{},1,0,"fixture")
	h.check("winter work rejected, support available",true,event.ok and delayed.get("pixel") == east and not w.complete(delayed,{"ok":true}) and not w.complete(delayed,{"ok":false}) and w.coverage.usable(HOME))
	if not h.result().ok: return
	h.observations.spring = _installed_cost(w)
	h.check("spring changed decoration without support churn",true,b.cell._season == "spring" and b.body.get_rid() == rid and b.cell._nature.size() < winter and old.get_ref() == null and not w.inspect(current).ok and w.coverage.path({HOME:true,east:true}) and w.metrics.get("season_changes") == 1)

static func _advance_to_delivery(w: RefCounted) -> Dictionary:
	for i in 40:
		if not w.pending(): break
		var slot: Dictionary = w._slots[w._queue.front()]
		if slot.phase == "completed": return slot.lease.duplicate(true)
		w.advance()
	return {}

static func _cell_bytes(c: RefCounted) -> int:
	var buffers := [c._heights,c._visual,c._surface,c._water,c._excluded,c._nature]
	if c.detail!=null: buffers.append_array([c.detail.tiles,c.detail.groups,c.detail.aligned])
	return var_to_bytes(buffers).size()

static func _bytes(w: RefCounted) -> int:
	var total := 0
	for slot: Dictionary in w._slots.values():
		if not slot.has("cell"): continue
		var c: RefCounted = slot.cell
		total += _cell_bytes(c)
	return total

static func _season(h, registry: RefCounted, ticket: int) -> void:
	var w := _window(h,registry,ticket)
	if w == null: return
	var clock: RefCounted = w._clock
	var center := HOME+Vector2i.UP # Climate 223, beside seasonal 231.
	var cached := HOME+Vector2i.DOWN
	var pending := HOME+Vector2i.RIGHT
	w.claim("host",{center:true})
	_drain(w)
	var stock: RefCounted = w.cell(center)
	h.check("stock center alone needs no seasonal observer",true,stock != null and not stock._source.seasonal and clock.committed.get_connections().is_empty())
	if not h.result().ok: return
	w.claim("motion",{cached:true,HOME:true})
	_drain(w)
	var winter: RefCounted = w.cell(HOME)
	h.check("winter active and departing cells",true,winter != null and winter._season == "winter" and w.cell(cached) != null and w.cell(cached)._season == "winter")
	if not h.result().ok: return
	var reserved: bool = stock.detail!=null and not stock.detail.groups.is_empty()
	var owned := 0
	for x in Cell.SIDE:
		reserved = reserved and stock.vertex(x,Cell.SIDE).placement.is_empty()
		if not winter.vertex(x,0).placement.is_empty(): owned += 1
	h.check("v1 north edge has exclusive use of shared coarse sites",true,reserved and owned>0)
	var expired: WeakRef = weakref(w.cell(cached))
	w.claim("motion",{HOME:true,pending:true})
	w.bind_frame(ANCHOR,Vector3.ZERO,1,center)
	var delayed := _advance_to_delivery(w)
	h.check("seasonal delivery paused at day boundary",true,delayed.get("pixel") == pending and w._inactive.has(cached) and w._slots[pending].cell._season == "winter" and clock.committed.get_connections().size() == 1)
	if not h.result().ok: return
	var before: Dictionary = w.handle(HOME)
	var original: Dictionary = w.handle(center)
	var old: WeakRef = weakref(w._slots[pending].cell)
	var event: Dictionary = clock._commit("fixture",{},1,0,"fixture")
	h.check("TIME committed winter to spring",true,event.ok and clock.query().calendar.season == "spring" and w._season == "spring")
	h.check("no stale read, callback or cache",true,expired.get_ref() == null and old.get_ref() == null and not w.inspect(before).ok and not w.complete(delayed,{"ok":true}) and not w.complete(delayed,{"ok":false}) and w.cell(HOME) == null and not w._inactive.has(cached))
	h.check("stock unaffected",true,w.cell(center) == stock and w.inspect(original).ok)
	if not h.result().ok: return
	w.claim("motion",{HOME:true,pending:true,cached:true})
	h.observations.season_rebuild = _drain(w)
	h.check("active, pending and re-requested cells current",true,[HOME,pending,cached].all(func(p): return w.cell(p) != null and w.cell(p)._season == "spring") and w.cell(HOME)._nature != winter._nature and w.cell(HOME)._heights == winter._heights)
	w.claim("motion",{})
	w.bind_frame(ANCHOR,Vector3.ZERO,2,Vector2i.ZERO)
	w.claim("motion",{Vector2i(0,2):true,Vector2i(1,2):true,Vector2i(2,0):true,Vector2i(2,1):true,Vector2i(2,2):true,Vector2i(3,0):true,Vector2i(3,1):true})
	h.check("last seasonal eviction drops observer",true,clock.committed.get_connections().is_empty())
	w.retire()
	h.check("seasonal observer released",true,clock.committed.get_connections().is_empty())
	var fit := _window(h,registry,ticket)
	if fit == null: return
	fit.claim("host",{HOME:true})
	fit.advance(true)
	var host: RefCounted = fit.cell(HOME)
	fit._clock._commit("fixture",{},1,0,"fixture")
	h.check("fitted cell refreshes in place",true,host != null and host == fit.cell(HOME) and host._season == "spring" and host._nature != winter._nature and host._heights == winter._heights and host._surface == winter._surface)
	fit.retire()

static func _recycle(h, registry: RefCounted, ticket: int) -> void:
	var w := _window(h,registry,ticket)
	if w == null: return
	var neighbor := HOME+Vector2i.RIGHT
	var leases := []
	var seen := []
	for p: Vector2i in [HOME,neighbor,HOME]:
		h.check("replace outstanding motion "+str(p),true,w.claim("motion",{p:true}).ok)
		var lease := _advance_to_delivery(w)
		h.check("deferred real data still private "+str(p),true,not lease.is_empty() and w.cell(p) == null)
		if not h.result().ok: return
		leases.append(lease)
		seen.append(weakref(w._slots[p].cell))
	var last: Dictionary = leases.back()
	h.check("one slot, three consecutive assignments",true,leases.all(func(l): return l.slot == last.slot) and leases[0].revision == last.revision and leases[0].assignment != last.assignment and leases[1].request != last.request and seen[0].get_ref() == null and seen[1].get_ref() == null)
	var failure := {"ok":false,"reason":"controlled fault"}
	var success := {"ok":true}
	for old: Dictionary in [leases[1],leases[0],leases[1],last.merged({"revision":"stale"},true),last.merged({"content":ticket-1},true),last.merged({"session":"retired"},true)]:
		h.check("old result cannot publish or fail the current occupant",true,not w.complete(old,success) and not w.complete(old,failure) and w.required_status.pending and w.cell(HOME) == null)
	h.check("current completion once",true,w.complete(last,success) and not w.complete(last,success) and not w.complete(last,failure) and not w.required_status.pending)
	if not h.result().ok: return
	h.check("failed required request fenced",true,w.claim("motion",{neighbor:true}).ok)
	var failed := _advance_to_delivery(w)
	h.check("failure cannot be reversed by stale success",true,w.complete(failed,failure) and not w.complete(failed,success) and not w.complete(last,success) and not w.required_status.ok and w.required_status.reason == failure.reason)
	h.check("release and retry failed dependency",true,w.claim("motion",{}).ok and w.claim("motion",{neighbor:true}).ok)
	var retry := _advance_to_delivery(w)
	h.check("new request after failure",true,not retry.is_empty() and failed.request != retry.request and w.complete(retry,success))
	w.claim("motion",{HOME+Vector2i.DOWN:true})
	var late := _advance_to_delivery(w)
	var pending_cell: WeakRef = weakref(w._slots[late.pixel].cell)
	h.observations.recycling = w.metrics.duplicate()
	w.retire()
	h.check("retirement drops scratch, results and callbacks",true,not w.complete(late,failure) and not w.complete(late,success) and not w.pending() and w._slots.is_empty() and seen[2].get_ref() == null and pending_cell.get_ref() == null)

static func _jobs(h, registry: RefCounted, ticket: int, first: RefCounted) -> void:
	var w := _window(h,registry,ticket)
	if w == null: return
	var ground := {HOME:true}
	var rng: Dictionary = h.core.randomness.snapshot()
	h.check("stock policy",true,w.policy == {"radius":1,"capacity":12,"inactive":3,"rows_per_tick":4} and w.claim("motion",ground).ok)
	if not h.result().ok: return
	var one := _drain(w)
	one.bytes = _bytes(w)
	one.metrics = w.metrics.duplicate()
	h.observations.one = one
	h.check("one exact center",true,w.cell(HOME) != null and _same(first,w.cell(HOME)))
	if not h.result().ok: return
	var full := _window(h,registry,ticket)
	if full == null: return
	full.claim("motion",ground)
	full.bind_frame(ANCHOR,Vector3.ZERO,1,HOME)
	var measured := _drain(full)
	measured.bytes = _bytes(full)
	measured.metrics = full.metrics.duplicate()
	h.observations.full = measured
	h.check("nine complete builds on the same path",true,not full.pending() and full.metrics.accepted == 9 and _same(first,full.cell(HOME)))
	full.retire()
	if not h.result().ok: return
	h.check("square demand",true,w.bind_frame(ANCHOR,Vector3.ZERO,1,HOME) and w._slots.size() == 9 and w._queue.size() == 8)
	var early := _advance_to_delivery(w)
	h.check("optional job paused at delivery",true,not early.is_empty() and w.cell(early.pixel) == null)
	if not h.result().ok: return
	var failed := {"ok":false,"reason":"prefetch"}
	h.check("failed optional neighbor cannot stall center",true,w.complete(early,failed) and not w.required_status.pending and w.required_status.ok and w.cell(HOME) != null)
	w.claim("flight",{early.pixel:true})
	var promoted := _advance_to_delivery(w)
	if promoted.is_empty():
		h.check("retry promoted",true,false)
		return
	var delta := Vector3(-65.25,0.0,70.25)
	var handle: Dictionary = w.handle(HOME)
	h.check("valid job after shift",true,w.bind_frame(ANCHOR,delta,2,HOME) and w.complete(promoted,{"ok":true}) and not w.inspect(handle).ok)
	var shift: Vector2i = early.pixel-HOME
	var corner := Vector3(shift.x*819.2-460.8,0,shift.y*819.2-467.2)+delta
	h.check("numeric neighbor placement in current frame",true,w.handle(early.pixel).corner.distance_to(corner) < 0.001 and _same(first,w.cell(HOME)))
	w.claim("flight",{})
	var square := _drain(w)
	square.metrics = w.metrics.duplicate()
	square.bytes = _bytes(w)
	h.observations.square = square
	h.check("nine resident cells, no gameplay draws",true,w._slots.size() == 9 and not w.pending() and h.core.randomness.snapshot() == rng)
	if not h.result().ok: return
	var west := HOME+Vector2i.LEFT
	var old: Dictionary = w.handle(west)
	var cached: WeakRef = weakref(w.cell(west))
	var east := HOME+Vector2i.RIGHT
	w.claim("motion",{east:true})
	w.bind_frame(ANCHOR,delta,2,east)
	h.check("three departures inaccessible while inactive",true,w._inactive.size() == 3 and w.cell(west) == null and not w.inspect(old).ok)
	h.observations.edge = _drain(w)
	h.observations.edge.bytes = _bytes(w)
	var requests: int = w._request
	var start := Time.get_ticks_usec()
	w.bind_frame(ANCHOR,Vector3.ZERO,3,east)
	w.claim("motion",ground)
	w.bind_frame(ANCHOR,Vector3.ZERO,3,HOME)
	h.observations.reverse_usec = Time.get_ticks_usec()-start
	h.check("reversal reactivates at new origin without builds",true,not w.pending() and w._request == requests and w.cell(west) == cached.get_ref() and w.handle(west).corner.distance_to(Vector3(-1280,0,-467.2)) < 0.001 and not w.inspect(old).ok and w.metrics.hits == 3)
	var sweep := {}
	var anchor := {"pixel":[109,158],"tile_origin":[0,0]}
	h.check("closed diagonal flight envelope",true,Inputs.Routes.add_sweep(anchor,Vector3(819.2,0,0),0.25,sweep,12) and sweep.size() == 4 and sweep.has_all([HOME,east,HOME+Vector2i.DOWN,HOME+Vector2i.ONE]))
	var diagonal := HOME+Vector2i.ONE
	w.claim("motion",sweep)
	w.bind_frame(ANCHOR,Vector3.ZERO,3,diagonal)
	h.check("diagonal reprioritizes and bounds inactive set",true,w._slots.size() <= 12 and w._inactive.size() <= 3 and w.metrics.evictions > 0 and not w.required_status.pending)
	var outlying := {}
	for n in 5: outlying[HOME+Vector2i(4+n,0)] = true
	h.check("required outside window evicts cache and sheds distant optionals",true,w.claim("flight",outlying).ok and w._inactive.is_empty() and w.metrics.shed == 2 and w._slots.size() == 12 and w._slots.has_all(outlying.keys()))
	if not h.result().ok: return
	w.advance()
	var shared: Vector2i = w._queue.front()
	var job: Dictionary = w._slots[shared].lease.duplicate(true)
	h.check("shared in-flight request",true,w.claim("arrival",{shared:true}).ok and w.claim("flight",{}).ok and w._slots[shared].lease == job and w._required.has(shared))
	var too_many := {}
	for n in 13: too_many[HOME+Vector2i(n,0)] = true
	h.check("shortage atomic, no lost shared consumer",true,not w.claim("flight",too_many).ok and w._slots[shared].lease == job and not w.claim("flight",{Vector2i(-1,0):true}).ok)
	h.check("retry smaller set",true,w.claim("flight",{shared:true}).ok and w.claim("arrival",{}).ok and w._slots[shared].lease == job)
	h.observations.pressure = _drain(w)
	h.check("protected flight ready",true,w.cell(shared) != null and w.required_status.ok and not w.required_status.pending)
	w.claim("flight",{})
	h.check("optional coverage restored after release",true,w.metrics.shed == 0 and w._slots.size()-w._inactive.size() == 9 and not w._required.has(shared))
	var steady: Dictionary = w.metrics.duplicate()
	for i in 32:
		w.claim("motion",sweep)
		w.advance()
	h.check("no settled rebuilds or repeated selection",true,w.metrics == steady)
	h.observations.window = w.metrics.duplicate()
	h.check("clipped corner and rejected invalid center",true,w.claim("motion",{Vector2i.ZERO:true}).ok and w.bind_frame(ANCHOR,Vector3.ZERO,4,Vector2i.ZERO) and w._slots.size()-w._inactive.size() == 4 and not w.bind_frame(ANCHOR,Vector3.ZERO,5,Vector2i(-1,0)))
	var signed := {}
	h.check("signed projected sweep",true,Inputs.Routes.add_sweep({"pixel":[-3,-5],"tile_origin":[0,0]},Vector3.ZERO,0.1,signed,12) and signed.has_all([Vector2i(-4,-5),Vector2i(-3,-5),Vector2i(-4,-4),Vector2i(-3,-4)]))
	w.retire()
	h.check("retired window frees all buffers",true,not w.pending() and w._slots.is_empty() and cached.get_ref() == null)

static func _build(h, registry: RefCounted, p: Array, ticket: int, season := "winter") -> RefCounted:
	var cell := Cell.new()
	var built := cell.generate(registry,p,season,ticket)
	h.check("build "+str(p)+" "+season,true,built.ok)
	if not built.ok:
		h.observations.failure = built
		return null
	return cell

static func _edge(a: RefCounted, b: RefCounted, horizontal: bool) -> bool:
	for i in Cell.SIDE+1:
		var left: Dictionary = a.vertex(Cell.SIDE,i) if horizontal else a.vertex(i,Cell.SIDE)
		var right: Dictionary = b.vertex(0,i) if horizontal else b.vertex(i,0)
		# Stock SW sites and authored NW sites own opposite horizontal edges.
		if horizontal or a.detail==null or a.detail.groups.is_empty():
			if not left.placement.is_empty(): return false
		elif b.detail==null or b.detail.groups.is_empty():
			if not left.placement.is_empty(): return false
		elif not right.placement.is_empty(): return false
		for key: String in ["placement","revision"]:
			left.erase(key)
			right.erase(key)
		if left != right: return false
	return true

## Fixture-only witnesses. The actual assignment and samples come from WORLD.
static func live(h) -> Dictionary:
	var world: RefCounted = h.core.world
	var areas: RefCounted = world.residency
	var frame: int = world.spatial.generation()
	var scope: String = world._scope
	var info: Dictionary = areas.terrain(scope,frame)
	if not info.ok: return info
	var vertex: Dictionary = areas.terrain(scope,frame,Vector2i(21,16))
	var paving: Dictionary = areas.terrain(scope,frame,Vector2i(19,16))
	var path: Dictionary = areas.terrain(scope,frame,Vector2i(26,16))
	var neighbor: Dictionary = areas.terrain(scope,frame,Vector2i(13,16))
	h.observations.unedited_m = areas.terrain(scope,frame,Vector2i(10,12)).height_m
	var actual: Dictionary = world.geography(scope)
	var door: Dictionary = info.fit.entrances[h.doorway]
	var count := 0
	var one := {}
	for placed: Dictionary in areas._terrain._nature.values():
		if placed.plant == GARDEN+"#frost":
			count += 1
			if one.is_empty(): one = placed.duplicate(true)
	var color := "amber" if h.stage == "area-recolor" else "winter"
	h.check("WORLD used effective approach and floor",true,info.fit.floor_m == 318 and info.fit.landing.height_m == 318 and door.height_m == 318 and vertex.height_m == 318 and info.installed and actual.terrain.available)
	h.check("both towns and standalone area accompany the named door",true,info.effects.has("packs/hamlets#west") and info.effects.has("packs/hamlets#east") and info.effects.has("packs/hamlets#rock") and door.excluded and vertex.placement.is_empty())
	h.check("loose material, package rotation, preserved gameplay surface",true,door.material == color and door.turns == 1 and door.surface == STOCK+"#grass" and door.water.is_empty())
	h.check("independent paving and path",true,paving.surface == STOCK+"#stone" and path.excluded and path.placement.is_empty())
	h.check("changed geographic climate reaches winter rule",true,info.season == "winter" and info.climate == Geo.ref("climate-232") and actual.region == Geo.ref("region-17") and count > 0)
	var random: Dictionary = h.core.randomness.snapshot()
	var rebuilt := Cell.new()
	var ok := rebuilt.generate(h.host.controller.providers.definitions,PH,"winter",areas._content)
	h.check("actual seasonal placements regenerate with no gameplay draws",true,ok.ok and _same(areas._terrain,rebuilt) and h.core.randomness.snapshot() == random)
	var witness := {"revision":info.revision,"height":door.height_m,"surface":door.surface,"material":door.material,"neighbor":neighbor.height_m,
		"appearance":vertex.appearance,"water":vertex.water,"placements":info.placements,"frost":count,"one":one,
		"heights":Cell.Hash.digest_plain(Array(rebuilt._heights)),"plants":Cell.Hash.digest_plain(rebuilt._nature.values())}
	h.observations.witness = witness.duplicate(true)
	return witness

static func _cells(h, registry: RefCounted, ticket: int) -> void:
	var active: Dictionary = registry.query(Inputs.DOMAIN,STOCK,"active").record
	var window: Dictionary = registry.point_query(Inputs.DOMAIN,{"op":"window"})
	var stock: Dictionary = registry.point_query(Inputs.DOMAIN,{"pixel":PH,"climate":Geo.ref("climate-231")})
	h.check("v1 elevation parameters retain their sampler",true,stock.ok and not stock.classic_heights)
	var extension_grid: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"elevation","pixel":[1000,0]})
	h.check("cubic stencil respects authored map extension",true,extension_grid.ok and extension_grid.coarse[12]==27 and extension_grid.coarse[14]==27)
	h.check("complete v1 replacement inherits shipped scheduling only",true,not active.value.has("window") and active.winner.provider == "marsh" and window.ok and window.policy.radius == 1 and window.policy.capacity == 12)
	if not h.result().ok: return
	for p: Array in [[0,0],[999,499],[269,407],[1000,0]]:
		var cell := _build(h,registry,p,ticket,"summer")
		if cell == null: return
		var centre: Dictionary = cell.vertex(16,16)
		h.observations[str(p)] = centre
		match p:
			[0,0]:
				h.check("outer edge clamps only neighbor taps",true,cell.summary().source_reads == 4 and cell.summary().placements == 0 and centre.water.mode == "surface-only" and absf(centre.height_m-12) <= 0.65)
				h.check("winter aquatic cover uses ocean level",true,cell.refresh_season(registry,ticket,"winter") and cell.vertex(16,16).placement.get("elevation_m") == 27.2)
			[999,499]: h.check("inland 82 coarse, 95 inner",true,absf(centre.height_m-1036) <= 0.65 and centre.surface == STOCK+"#stone" and centre.water.is_empty())
			[269,407]: h.check("coastal 2 coarse and inner with no stock diving",true,absf(centre.height_m-24) <= 0.65 and centre.water.mode == "surface-only")
			[1000,0]:
				var grid: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"terrain","pixel":p})
				h.check("extension climate and north-down inner rows",true,grid.ok and grid.taps[4].inner.map(func(n): return int(n)) == [7,8,9,12,13,14,17,18,19] and cell.summary().climate == Geo.ref("climate-232") and absf(centre.height_m-268) <= 0.65)
				h.check("extension grants no politics",false,registry.point_query(Geo.DOMAIN,{"op":"political","pixel":p}).ok)
		if not h.result().ok: return
	var coords := [[108,157],[109,157],[108,158],PH]
	var cells := []
	var timing := []
	for p: Array in coords:
		var start := Time.get_ticks_usec()
		var cell := _build(h,registry,p,ticket)
		timing.append(Time.get_ticks_usec()-start)
		if cell == null: return
		cells.append(cell)
	h.observations.group_usec = timing
	var w := _window(h,registry,ticket)
	if w == null: return
	var square := {}
	for p: Array in coords: square[Vector2i(p[0],p[1])] = true
	var random: Dictionary = h.core.randomness.snapshot()
	w.claim("motion",square)
	h.observations.scheduled_group = _drain(w)
	var prepared := []
	for p: Vector2i in square:
		var current: RefCounted = w.cell(p)
		h.check("scheduled revision and complete buffers "+str(p),true,current != null and _same(current,cells[prepared.size()]))
		if not h.result().ok: return
		prepared.append(current)
	h.check("scheduled four borders, shared corner and RNG",true,_edge(prepared[0],prepared[1],true) and _edge(prepared[2],prepared[3],true) and _edge(prepared[0],prepared[2],false) and _edge(prepared[1],prepared[3],false) and h.core.randomness.snapshot() == random)
	w.retire()
	cells = prepared
	var repeats := []
	for i in range(3,-1,-1):
		var start := Time.get_ticks_usec()
		var again := _build(h,registry,coords[i],ticket)
		repeats.append(Time.get_ticks_usec()-start)
		if again == null: return
		h.check("reverse order exact cell "+str(i),true,_same(cells[i],again))
		if not h.result().ok: return
	h.observations.reverse_usec = repeats
	h.check("all four 33-point borders and central corner",true,_edge(cells[0],cells[1],true) and _edge(cells[2],cells[3],true) and _edge(cells[0],cells[2],false) and _edge(cells[1],cells[3],false))
	var placed := {}
	var wet_ok := true
	var total := 0
	for cell: RefCounted in cells:
		total += int(cell.summary().placements)
		for i: int in cell._nature:
			var item: Dictionary = cell._nature[i]
			placed[item.id] = true
			if cell._water[i].is_empty():
				if item.anchor != "terrain" or item.elevation_m != cell._heights[i]: wet_ok = false
			elif item.plant != MARSH+"#lily" or item.anchor != cell._water[i].reference or item.elevation_m != cell._water[i].level_m: wet_ok = false
			if cell._excluded[i]: wet_ok = false
	h.observations.unique_plants = placed.size()
	h.check("unique, anchored and excluded across four cells",true,placed.size() == total and total > 0 and wet_ok)
	var east: RefCounted = cells[3]
	var west: RefCounted = cells[2]
	var inlet: Dictionary = west.vertex(31,5)
	var bank: Dictionary = east.vertex(0,5)
	var headland: Dictionary = east.vertex(0,11)
	h.check("direct grass and stone transitions",true,bank.transitions[3].get("rule") == "grass-bank" and headland.transitions[3].get("rule") == "rock-bank" and inlet.transitions[1].get("rule") == "grass-bank")
	h.check("shore and deep-water anchors",true,bank.placement.get("plant") == MARSH+"#reed" and inlet.placement.get("plant") == MARSH+"#lily" and inlet.water.get("mode") == "depth-enabled" and inlet.water.level_m == 55)
	h.check("height blend reaches across boundary",true,east.vertex(0,22).height_m > 400 and west.vertex(30,22).height_m == 520 and east.vertex(2,22).height_m < 400)
	var town: Dictionary = east.vertex(4,10)
	h.check("two independent sites, visual-only sand and priority road",true,east.vertex(4,4).height_m == 220 and east.vertex(4,4).surface == STOCK+"#stone" and town.height_m == 260 and town.surface == STOCK+"#grass" and town.appearance == STOCK+"#beach" and east.vertex(6,6).height_m == 242 and east.vertex(12,6).excluded)
	var shifted := _build(h,registry,PH,ticket,"summer")
	if shifted == null: return
	h.check("season changes eligible plants alone",true,east.refresh_season(registry,ticket,"summer") and _same(east,shifted) and east.vertex(0,5).placement.get("plant") != MARSH+"#reed" and east.vertex(0,5).surface == bank.surface)
	h.check("season restores stable identity",true,east.refresh_season(registry,ticket,"winter") and east.vertex(0,5) == bank)
	h.check("stale seasonal request refused",false,east.refresh_season(registry,ticket-1,"fall"))
	h.observations.shore = [inlet,bank,headland]
	var orphan: WeakRef = weakref(cells[0])
	cells.clear()
	h.check("released unowned cell",true,orphan.get_ref() == null)

static func _same(a: RefCounted, b: RefCounted) -> bool:
	if (a.detail==null)!=(b.detail==null): return false
	if a.detail!=null and (a.detail.tiles!=b.detail.tiles or a.detail.groups!=b.detail.groups or a.detail.aligned!=b.detail.aligned): return false
	return a.summary() == b.summary() and a._heights == b._heights and a._water == b._water and a._surface == b._surface and a._visual == b._visual and a._excluded == b._excluded and a._nature == b._nature

static func _winners(h, registry: RefCounted) -> void:
	_policy_checks(h,registry)
	if not h.result().ok: return
	var row: Dictionary = registry.query(Inputs.DOMAIN,GARDEN,"frost").record
	var art: Dictionary = registry.query(Inputs.DOMAIN,STOCK,"meadow").record
	h.check("broken reference removed, later field survives",true,row.value.surfaces == [STOCK+"#grass"] and row.identity.package == "garden" and row.fields.surfaces.provider == "garden" and row.fields.variants.provider == "grower" and row.value.variants == 5)
	h.check("loose winner and retained B field",true,art.fields.material.provider == "@loose" and art.fields.turns.provider == "grower" and art.value.material == "winter" and art.value.turns == 1)
	var mods: RefCounted = h.host.controller.mods
	var changed := Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"restart"}}])
	h.check("external replacement after lock",true,Mods._put(mods.root.path_join("Overrides/hue.json"),changed))
	h.check("external scheduling change",true,Mods._put(mods.root.path_join("Overrides/window.json"),_limits(MOD_WINDOW.merged({"radius":0},true))))
	h.check("restart required",true,not registry.prepare(mods,false).ok and registry.query(Inputs.DOMAIN,STOCK,"meadow").record.value.material == "winter" and Geo.Common.equal_input(registry.point_query(Inputs.DOMAIN,{"op":"window"}).policy,MOD_WINDOW))
	var context := Geo.value("context",{"frame":Geo.Formats.FRAME,"unit":"map-pixel","bounds":[999,0,1001,500],"tiles":[MARSH+"#extension"]})
	var subset := {Geo.DOMAIN+":packs/classic":{"records":{"extent":{"value":context},"climate-232":{"value":Geo.value("climate",{})}}},
		Geo.DOMAIN+":"+MARSH:{"records":{"extension":{"value":_extension()}}}}
	h.check("missing interior coverage is not edge clamping",true,Geo.indexes(subset).issues.any(func(issue): return issue.reason.contains("Missing interior")))
	var malformed := edit("unsafe",PH,[10,10,20,20],{"height_m":INF})
	h.check("nonfinite height rejected",true,not Inputs.Schema.validate(malformed.value).is_empty())
	malformed.value.channels = {"water":{"reference":"inlet","level_m":20,"mode":"tile"}}
	h.check("no invented depth from tiles",true,not Inputs.Schema.validate(malformed.value).is_empty())

const GARDEN := "packs/garden"
const MOD_WINDOW := {"radius":2,"capacity":16,"inactive":2,"rows_per_tick":2}

static func _limits(policy: Dictionary) -> Dictionary:
	return Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"active","value":{"window":policy}}])

static func _policy_checks(h, registry: RefCounted) -> void:
	var active: Dictionary = registry.query(Inputs.DOMAIN,STOCK,"active").record
	var policy: Dictionary = registry.point_query(Inputs.DOMAIN,{"op":"window"})
	h.check("ordered scheduling overrides",true,active.contributors.map(func(p): return p.provider) == ["@shipped/terrain-v1","garden","grower","@loose"] and active.fields.window.provider == "@loose" and Geo.Common.equal_input(policy.policy,MOD_WINDOW))
	var projection: Dictionary = registry.point_query(Inputs.DOMAIN,{"pixel":PH,"climate":Geo.ref("climate-231")})
	h.check("scheduling never enters landscape identity",true,projection.ok and not projection.profile.has("window"))
	for edit_: Dictionary in [{"radius":-1},{"radius":9},{"capacity":0},{"capacity":129},{"inactive":16},{"rows_per_tick":0},{"rows_per_tick":1.5},{"rows_per_tick":33},{"unknown":true}]:
		h.check("invalid policy "+str(edit_),true,not Inputs.Schema.validate(active.value.merged({"window":MOD_WINDOW.merged(edit_,true)},true)).is_empty())
	if not h.result().ok: return
	var w := _window(h,registry,registry.content_ticket())
	if w == null: return
	var corner := Vector2i.ZERO
	w.claim("motion",{corner:true})
	w.bind_frame(ANCHOR,Vector3.ZERO,1,corner)
	_drain(w)
	h.check("modded clipped radius",true,w._slots.size() == 9 and w.policy == MOD_WINDOW and w.cell(corner) != null)
	w.bind_frame(ANCHOR,Vector3.ZERO,1,Vector2i.RIGHT)
	_drain(w)
	w.bind_frame(ANCHOR,Vector3.ZERO,1,corner)
	h.check("modded inactive budget keeps two of three departures",true,w._inactive.size() == 2 and w.metrics.evictions == 1)
	w.bind_frame(ANCHOR,Vector3.ZERO,1,Vector2i.RIGHT)
	h.check("two modded hits, one fresh request",true,w.metrics.hits == 2 and w._queue.size() == 1)
	w.bind_frame(ANCHOR,Vector3.ZERO,1,HOME)
	h.check("distant required cell protected ahead of 25 optional",true,w.metrics.shed == 10 and w._slots.size() == 16 and w.cell(corner) != null)
	h.observations.policy_pressure = w.metrics.duplicate()
	w.retire()

## Installed A and B, followed by captured loose content. A broken reference
## and an unrelated field on the same row exercise actual recovery attribution.
static func garden(mods: RefCounted, invalid: bool, reverse := false, recolor := false, remap := false, obstruct := false) -> bool:
	var frost := plant("frost","land",[STOCK+"#grass"],["winter"])
	frost.value.climates = [Geo.ref("climate-232" if remap else "climate-231")]
	var rows := [
		frost,
		edit("floor",PH,[410 if obstruct else 450,310,615,520],{"height_m":318},1,25.6 if obstruct else 12.8,Geo.ref("place-04310")),
		edit("paving",PH,[475,390,507,421],{"surface":STOCK+"#stone"}),
		edit("path",PH,[590,400,690,425],{"exclude":true}),
		edit("rise",PH,[700,120,810,250],{"height_m":265})]
	if reverse: rows.reverse()
	var files := {
		"window.json":_limits({"radius":0,"capacity":4,"inactive":1,"rows_per_tick":8}),
		"plant.json":Mods.envelope(Inputs.DOMAIN,GARDEN,"add",rows),
		"hue.json":Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"spring"}}])}
	if remap:
		var data := {"bounds":[0,0,1000,500],"profile":"classic-geography-profile-v1","climates":{},"politic":"source-code-only; 64=no-region; 128+region ordinal"}
		for code in range(223,233): data.climates[str(code)] = Geo.ref("climate-"+str(232 if code == 231 else code))
		files["climate.json"] = Mods.envelope(Geo.DOMAIN,Geo.BASE_PATH,"patch",[{"id":"classic-samples","value":{"data":data}}])
	if invalid:
		files["limits.json"] = _limits(MOD_WINDOW.merged({"inactive":16},true))
		var unsupported := plant("harvest","land",[],[])
		unsupported.value.behavior = "harvest"
		files["harvest.json"] = Mods.envelope(Inputs.DOMAIN,GARDEN,"add",[unsupported])
		var gap := _extension()
		gap.data.detail.remove_at(123)
		files["gap.json"] = Mods.envelope(Geo.DOMAIN,GARDEN,"add",[{"id":"gap","value":gap}])
		files["z-overlap.json"] = Mods.envelope(Inputs.DOMAIN,GARDEN,"patch",[{"id":"floor","value":{"rect_m":[410,200,710,520]}}])
		files["wrong.json"] = Mods.envelope(Inputs.DOMAIN,GARDEN,"patch",[{"id":"frost","value":{"surfaces":[STOCK+"#meadow"]}}])
	if not package(mods,"garden",files): return false
	var patch := Mods.envelope(Inputs.DOMAIN,GARDEN,"patch",[{"id":"frost","value":{"variants":5}},{"id":"floor","value":{"provenance":"Reviewed fit"}}])
	var second := {"variants.json":patch,"hue.json":Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"autumn","turns":1}}])}
	second["window.json"] = _limits({"radius":1,"capacity":8,"inactive":2,"rows_per_tick":6})
	if not package(mods,"grower",second,[{"id":"garden","version":"1.0.0"}]): return false
	var loose := Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"amber" if recolor else "winter"}}])
	if not Mods._put(mods.root.path_join("Overrides/hue.json"),loose): return false
	if not Mods._put(mods.root.path_join("Overrides/window.json"),_limits(MOD_WINDOW)): return false
	mods.rescan()
	return true

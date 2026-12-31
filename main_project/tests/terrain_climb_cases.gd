extends RefCounted
## Native exterior save. Reach the bank and turn uphill using stock viewport inputs.
func _turn(h: RefCounted, yaw: float, pitch: float) -> void:
	var event := InputEventMouseMotion.new()
	var view: Variant = h.shell.view
	event.relative = Vector2(wrapf(yaw-view.facing.x,-180,180)/view._response.mouse_x,(pitch-view.facing.y)/view._response.mouse_y)
	event.position = h.host.get_viewport_rect().get_center()
	h.host.get_viewport().push_input(event,true)
	await h.frames(4)

func run(h: RefCounted) -> void:
	var read: bool = h.stage.ends_with("-read")
	var identity: Dictionary = h.expected["grip" if read else "outside"].identity
	await h.load_slot(identity)
	h.player = h.core.saves.current_character()
	h.check("fresh outdoor load",true,h.core.snapshot().ready and h.player==identity.character)
	if not h.result().ok:
		h.observations.load_failure = h.core.operation_details()
		return
	if not await h.origin_cases._settle(h): return
	var w: RefCounted = h.core.world
	var a: Node3D = h.shell.placement
	var g: RefCounted = h.shell.ground
	var c: RefCounted = g.climbing
	var bed: RefCounted = w.residency._window.coverage
	if h.rendered and h.stage=="area-ground-texture":
		await _turn(h,90,0)
		await _distance_control(h,bed,h.shell.view.camera.get_viewport().get_viewport_rid())
	# An ordinary origin-ground writer can reproduce the same shoreline
	# without retaining a player's save. Stay within the floating origin
	# placement bounds and let WORLD settle each setup hop.
	var stock: bool = not read and h.expected.has("arch")
	if stock:
		h.observations.placements = []
		# The former 46.77 degree grip is now beach. Keep its exact
		# viewpoint for art. Walk down the new dry face for climbing.
		var art: bool = h.stage=="area-ground-texture"
		var destination := Vector3(-368.54584,0,-849.97302) if art else Vector3(-54.5,0,-802.5)
		for point in [Vector3(40,0,-43),Vector3(-160,0,-390),Vector3(-160,0,-465.2),Vector3(-257.5,0,-721.25),destination]:
			var ground: Dictionary = bed.at(point+w.spatial.translation)
			var seam: bool = is_equal_approx(point.z,-465.2)
			if not await h.origin_cases._place(h,point.x,point.z,53.7 if art and not seam else 0.0,0.61+0.301/ground.normal.y): return
			if not await h.origin_cases._settle(h): return
			if seam:
				# Cross into the coastal climate on foot so the daily weather
				# is established before the eventual native grip save.
				if not await h.origin_cases._walk(h,"north to shore",Vector3.FORWARD,4,KEY_W,1): return
				if not await h.origin_cases._settle(h): return
				h.check("current coast climate",true,h.core.climate.current_outside(h.core.snapshot().session))
				if not h.result().ok: return
	var start: Vector3 = a.frame_position()
	var forward: Vector3 = a._state.forward
	h.observations.start = [start,forward,w.spatial.translation,bed.at(start),c.state.duplicate(true)]
	if h.stage=="area-ground-texture":
		await _landscape(h,bed)
		return
	if not read:
		if h.rendered: await h.capture(h.host,"shore")
		if h.rendered: await h.frames(2)
		h.key(KEY_W,true)
		var approach := []
		var origin: Vector3 = start-w.spatial.translation
		var checks_before: int = c.state.check_sequence
		for i in (720 if stock else 395):
			await h.frames(1)
			approach.append(h.shell.update_costs.player_motion_usec)
			if stock and (a.frame_position()-w.spatial.translation-origin).dot(forward)>=35.84: break
		h.observations.approach_us = approach
		h.key(KEY_W,false)
		await h.frames(8)
		var slope: Dictionary = bed.at(a.frame_position())
		h.observations.slope = [a.frame_position(),slope,c.state.duplicate(true)]
		h.check("dry steep bank without unintended grip",true,slope.available and slope.water.is_empty() and slope.normal.y<0.707 and not c.active() and c.state.check_sequence==checks_before and not a.air.airborne)
		if not h.result().ok: return
		var uphill_yaw := 175 if stock else 179
		await _turn(h,uphill_yaw,-25)
		h.observations.facing = h.shell.view.facing
		h.check("looking uphill",true,absf(h.shell.view.facing.x-uphill_yaw)<0.1)
		if not h.result().ok: return
	if read:
		if h.expected.has("arch"):
			_check_crease(h,bed.active[Vector2i(109,157)])
		h.check("grip restored without a new roll",true,c.state.mode=="secure" and c.state.check_sequence==h.expected.checks and c.state.phase==h.expected.phase and start==preload("res://scripts/save/native_context.gd").unpack(h.expected.pose))
		if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"approach")
	if h.rendered: await h.frames(2)
	var trace := []
	var costs := []
	h.key(KEY_W,true)
	var count := 240 if not read else 1200
	var before: int = c.state.check_sequence
	var launch := -1
	var exit := -1
	var topped := false
	var last_sequence: int = g._sequence
	var first_gain := 0.0
	var uphill: Vector3 = a.frame_position()
	for i in count:
		await h.frames(1)
		if g._sequence != last_sequence+1 or not g.reason.is_empty():
			h.check("eligible movement each tick",true,false)
			break
		last_sequence = g._sequence
		if not read and i<46: first_gain = maxf(first_gain,a.frame_position().y-uphill.y)
		if c.state.mode=="top-out": topped = true
		costs.append(h.shell.update_costs.player_motion_usec)
		if c.state.mode=="secure" and launch<0: launch=i
		if launch>=0 and not c.active() and exit<0: exit=i
		if i%12==0 or i==239 or exit==i:
			var p: Vector3 = a.frame_position()
			trace.append([i,p,c.state.mode,c.state.entry,c.state.check_sequence,g.last.get("contact_reason",""),bed.at(p).get("normal"),g.last.get("edge_attempt",{})])
		if exit>=0 and i>exit+60: break
	h.key(KEY_W,false)
	h.observations.launch = launch
	h.observations.exit = exit
	h.observations.gain = a.frame_position()-uphill
	h.observations.trace = trace
	h.observations.motion_us = costs
	h.observations.finish = c.state.duplicate(true)
	if h.rendered: await h.capture(h.host,"on-bank")
	if h.rendered: await h.frames(2)
	if read:
		h.check("back to walking above the lip",true,topped and exit>0 and not a.air.airborne and not c.active() and h.observations.gain.y>5 and bed.at(a.frame_position()).normal.y>0.7071 and g.reason=="")
		return
	h.check("deliberate standing grip after entry delay",true,first_gain<0.0001 and launch==46 and c.state.contact.record.get("kind")=="terrain-face" and c.state.mode=="secure" and c.state.check_sequence>before and h.observations.gain.y>3)
	if not h.result().ok: return
	var here: Vector3 = a.frame_position()
	var checks: int = c.state.check_sequence
	await h.frames(62)
	h.check("secure rest without extra checks",true,c.state.mode=="secure" and c.state.check_sequence==checks and a.frame_position()==here)
	if not h.result().ok: return
	h.expected.pose = preload("res://scripts/save/native_context.gd").vector(here)
	h.expected.checks = checks
	h.expected.phase = c.state.phase
	h.shell.pause()
	h.shell.render()
	h.check("settle held activity",true,g.prepare_save_capture(h.core.snapshot().session).ok)
	if not h.result().ok: return
	var saved: Dictionary = a.persistence.capture_records(h.core.provider,h.core.snapshot().session)
	var actual: Dictionary = a.persistence.validate_pose(saved.payload,a._state.ticket) if saved.ok else saved
	h.observations.pose = actual
	h.check("stable exact pose admitted",true,actual.ok)
	if not h.result().ok: return
	saved.payload.player.climb.contact.definition = "0".repeat(64)
	var rejected: Dictionary = a.persistence.validate_pose(saved.payload,a._state.ticket)
	h.check("changed face rejected",true,not rejected.ok and rejected.reason.contains("missing_or_changed_climbing_support"))
	if not h.result().ok or not await h._save("grip"): return
	h.key(KEY_S,true)
	await h.frames(40)
	h.key(KEY_S,false)
	h.check("back down onto supported ground",true,not c.active() and not a.air.airborne and a.frame_position().y<here.y-1 and g.reason.is_empty())

## Mid-arc on the dry diagonal crossed after restoring the stock grip.
## Tighten just the walking threshold to make the second half walkable.
func _check_crease(h: RefCounted, binding: RefCounted) -> void:
	var cell: RefCounted = binding.cell
	var a: Vector3 = binding._position(15,17,cell.vertex(15,17).height_m)
	var b: Vector3 = binding._position(16,17,cell.vertex(16,17).height_m)
	var c: Vector3 = binding._position(15,18,cell.vertex(15,18).height_m)
	var d: Vector3 = binding._position(16,18,cell.vertex(16,18).height_m)
	var n := (d-a).cross(b-a).normalized()
	var m := (c-a).cross(d-a).normalized()
	var radial := (n+m).normalized()
	var point: Vector3 = binding.body.global_position+a.lerp(d,0.9)
	var center := point+radial*0.312
	var grip: Dictionary = binding.incline_contact(center,0.35,cos(deg_to_rad(45)))
	h.check("both steep halves support the shared arc",true,not grip.is_empty() and grip.point.distance_to(point)<0.001 and grip.normal.dot(radial)>0.99999)
	h.check("walkable neighbor remains a lip",true,n.y<radial.y and radial.y<m.y and binding.incline_contact(center,0.35,(m.y+radial.y)*0.5).is_empty())

## Time the first and sixteen subsequent acquisitions with decoded images cached.
func _measure_ground(h: RefCounted, display: RefCounted, archive: int) -> void:
	var warm := []
	for attempt in 17:
		var probe := preload("res://scripts/av/terrain_display.gd").new()
		probe.configure(display._av,{"ground_archive":archive},"winter")
		var start := Time.get_ticks_usec()
		var read := probe.acquire("fixture#coast","")
		warm.append(Time.get_ticks_usec()-start)
		if not read.ok:
			h.check("prepare cached ground bank",true,false)
			return
		probe.release(read.bank)
	h.observations.prepare_us = warm

## A fixed view from the stock shore approach. Avoid mixing readback with
## frame intervals and measure the world viewport, independent of HUD scale.
func _landscape(h: RefCounted, coverage: RefCounted) -> void:
	var display: RefCounted = coverage.display
	var binding: RefCounted = coverage.active[Vector2i(109,157)]
	var bank: Dictionary = binding.art
	var archive := int(bank.selection.ground)
	if not h.rendered: _measure_ground(h,display,archive)
	h.observations.landscape = [display._season,bank.context,bank.selection]
	h.check("stock coastal winter",["winter",403,true],[display._season,archive,bank.material.get_shader_parameter("coastal_snow")])
	if not h.result().ok: return
	h.observations.textures = []
	for i in 4:
		var source: Dictionary = display._av.image({"kind":"classic","archive":archive,"record":i,"frame":0})
		var bound: Texture2D = bank.material.get_shader_parameter(display.NAMES[i])
		h.check("bound terrain record "+str(i),true,source.ok and bound!=null and bound.get_size()==Vector2(source.image.get_size()))
		if not h.result().ok: return
		h.check("unmodified ground source "+str(i),false,source.image.has_mipmaps())
		if i == 2:
			var replacement: Image = source.image.duplicate()
			replacement.set_pixel(0,0,Color.BLACK)
			h.check("repainted meadow keeps native sampling",false,display._stock_snow(replacement))
		var upload := bound.get_image() if h.rendered else null
		if h.rendered:
			h.check("exact mip chain "+str(i),true,preload("res://tests/seasonal_cases.gd").ground_matches(upload,source.image))
		h.observations.textures.append([source.image.get_size(),source.image.has_mipmaps(),upload.get_mipmap_count() if upload else null])
	h.check("installed terrain material",true,binding.mesh.surface_get_material(0)==bank.material and coverage.usable(binding.pixel))
	if not h.result().ok: return
	_season_check(h,display,bank)
	if not h.result().ok: return
	_survey(h,coverage)
	_check_map(h,binding,display)
	if not h.result().ok or not h.rendered: return
	var rid: RID = h.shell.view.camera.get_viewport().get_viewport_rid()
	await _turn(h,110,1)
	var coast := await _measure(rid)
	h.observations.draw_us = coast.times
	h.observations.gpu_ms = coast.gpu
	await h.capture(h.host,"hillside")
	await _turn(h,160,18)
	await h.capture(h.host,"near")
	await _turn(h,68,15)
	await h.capture(h.host,"shore")
	await _turn(h,185,-12)
	await h.capture(h.host,"uphill")
	# Use the same pose and view for the opposite ground bank. This is
	# an isolated AV preview, not a TIME commit or a calendar assertion.
	var original: String = display._season
	var switched: Dictionary = display.season("summer")
	h.check("summer terrain preview",true,switched.ok and bank.selection.ground==402)
	if not h.result().ok: return
	_check_map(h,binding,display)
	await _turn(h,110,1)
	await h.capture(h.host,"summer")
	await _turn(h,160,18)
	await h.capture(h.host,"summer-near")
	h.check("restore winter terrain after preview",true,display.season(original).ok and bank.selection.ground==403)
	_check_map(h,binding,display)
	if h.result().ok: await _edge_view(h,binding)

## Exercise bank reuse and a real season change outside the live WORLD.
func _season_check(h: RefCounted, display: RefCounted, bank: Dictionary) -> void:
	var probe := preload("res://scripts/av/terrain_display.gd").new()
	probe.configure(display._av,{"seasonal":true,"nature_archive":504,"nature_border":[1]},"winter")
	probe.metrics = {"sample":1}
	var read := probe.acquire(bank.context.climate,bank.context.region)
	h.check("isolated winter bank",true,read.ok)
	if not read.ok: return
	while not probe.ready(): pass
	var material: ShaderMaterial = read.bank.material
	for season in ["winter","summer","winter"]:
		var winter: bool = season=="winter"
		var archive := 403 if winter else 402
		var changed := probe.season(season)
		h.check(season+" selects snow by artwork",[true,archive,winter,1],
			[changed.ok,read.bank.selection.ground,material.get_shader_parameter("coastal_snow"),probe._ground_images.size()])
		if not h.result().ok: return
		if h.rendered:
			var tile: Dictionary = display._av.image({"kind":"classic","archive":archive,"record":2,"frame":0})
			var meadow: Texture2D = material.get_shader_parameter("meadow")
			h.check(season+" meadow upload",true,tile.ok and preload("res://tests/seasonal_cases.gd").ground_matches(meadow.get_image(),tile.image))
	h.check("four ground uploads per archive change",12,probe.metrics.ground_uploads)
	probe.release(read.bank)
	h.check("last user releases mip chains",true,probe._ground_images.is_empty())

## Compare the approach and the inland cell on the same installed bed.
func _survey(h: RefCounted, coverage: RefCounted) -> void:
	var registry: RefCounted = coverage.display._av.definitions
	var samples := {}
	for pixel in [Vector2i(109,157),Vector2i(109,158)]:
		var where := [pixel.x,pixel.y]
		var copy := preload("res://scripts/world/terrain_cell.gd").new()
		var costs := []
		var before := Time.get_ticks_usec()
		var begin := copy.begin_build(registry,where,"winter",registry.content_ticket())
		h.check("survey inputs "+str(pixel),true,begin.ok)
		if not begin.ok: return
		var elapsed := Time.get_ticks_usec()-before
		while true:
			before = Time.get_ticks_usec()
			var done := copy.advance(4)
			costs.append(Time.get_ticks_usec()-before)
			elapsed += costs.back()
			if done: break
		var grid: Dictionary = registry.point_query(copy.Geo.DOMAIN,{"op":"terrain","pixel":where})
		var coarse: int = grid.taps[4].coarse
		var sizes := {}
		var decorate := 0
		var batch_count := 0
		var count := 0
		var loaded: bool = coverage.usable(pixel)
		if loaded:
			var active: RefCounted = coverage.active[pixel]
			var bank: Dictionary = active.art
			for record in bank.trees: sizes[record] = bank.trees[record].size
			before = Time.get_ticks_usec()
			var trees: Node3D = coverage.display.decorate(copy,Vector3.ZERO,bank)
			decorate = Time.get_ticks_usec()-before
			batch_count = trees.get_child_count()
			for batch in trees.get_children(): count += batch.multimesh.instance_count
			trees.free()
		var summary := {"coarse":coarse,"chance_scale":clampf(coarse/128.0,0.4,1.0),"info":copy.summary(),"build_us":elapsed,
			"stages":costs,"sizes":sizes,"decorate_us":decorate,"batches":batch_count,"instances":count}
		var detail: RefCounted = copy.detail
		h.check("stock 128² detail "+str(pixel),true,detail!=null and detail.classic_ground and detail.groups.size()==31)
		if not h.result().ok: return
		var histogram := {}
		for code in detail.tiles:
			var tile: int = detail.RECORDS[code&15] if code!=detail.CUSTOM else -1
			histogram[tile] = histogram.get(tile,0)+1
		var current: RefCounted = coverage.active[pixel]
		var near_count := 0
		var check := true
		var aligned := 0
		for slot in detail.groups.size():
			for p: Vector4 in detail.groups[slot]:
				var x := roundi(p.x/6.4)
				var z := roundi(p.z/6.4)
				if ((x|z)&3)==0:
					var vertex := copy.vertex(x>>2,z>>2)
					check = check and not vertex.excluded and vertex.placement.get("record")==slot+1
					aligned += 1
				var offset: Vector3 = h.core.world.spatial.translation+current.corner+Vector3(p.x,0,p.z)-h.observations.start[0]
				if Vector2(offset.x,offset.z).length()<64: near_count += 1
				var support := copy.ground([x*6.4,z*6.4])
				check = check and support.ok and support.water.is_empty() and absf(p.y-support.height_m)<0.001
		h.check("live dry anchors and deterministic tile/record positions "+str(pixel),true,check and aligned>0 and detail.tiles==current.cell.detail.tiles and detail.groups==current.cell.detail.groups)
		h.check("all selected instances "+str(pixel),detail.count,count)
		summary.nearby = near_count
		summary.histogram = histogram
		summary.packed_bytes = detail.tiles.size()+detail.aligned.size()+16*detail.count
		# Independent DFU probability calculation on the exact classified
		# tiles and our bed. Exclude authored margins, water and transitions.
		var eligible := [0,0,0,0]
		var expected := 0.0
		var variance := 0.0
		for z in 128:
			for x in 128:
				var code := int(detail.tiles[z*128+x])
				if code<1 or code>3: continue
				var k := copy.index(x>>2,z>>2)
				if copy._excluded[k] or copy._excluded[k+1] or copy._excluded[k+copy.STRIDE] or copy._excluded[k+copy.STRIDE+1]: continue
				var point := copy.ground([x*6.4,(z+1)*6.4])
				if point.height_m<40.0 or point.normal.y<cos(deg_to_rad(50)): continue
				eligible[code] += 1
				var probability: float = [0,0.2,0.9,0.05][code]*summary.chance_scale
				expected += probability
				variance += probability*(1.0-probability)
		summary.eligible = eligible
		summary.expected = expected
		summary.sigma = sqrt(variance)
		h.check("DFU density on qualifying sites "+str(pixel),true,expected>0 and absf(detail.count-expected)<=4.0*sqrt(variance))
		samples[str(pixel)] = summary
	# Rebuild with a different row budget and season. Neither may change
	# positions, record choices or shared corner classifications.
	var coast: RefCounted = coverage.active[Vector2i(109,157)].cell
	var inland: RefCounted = coverage.active[Vector2i(109,158)].cell
	var summer := preload("res://scripts/world/terrain_cell.gd").new()
	var fresh := summer.generate(registry,[109,157],"summer",registry.content_ticket())
	h.check("season independent detail",true,fresh.ok and summer.detail.tiles==coast.detail.tiles and summer.detail.groups==coast.detail.groups)
	var same := true
	for x in 128:
		var north: int = coast.detail.tiles[127*128+x]
		var south: int = inland.detail.tiles[x]
		same = same and _edge_pair(north,false)==_edge_pair(south,true)
	h.check("all 129 coast and inland edge samples agree",true,same)
	h.observations.survey = samples
	h.observations.options = coverage.display._options
	h.observations.records = coverage.display._records

## Test the selected shader textures, including custom per-cell tile maps.
func _check_map(h: RefCounted, binding: RefCounted, display: RefCounted) -> void:
	var material: ShaderMaterial = binding.visual.get_active_material(0)
	h.check("active map material",true,material!=null and binding.art.mapped.has(material) and material.get_shader_parameter("has_transitions")==true)
	if not h.result().ok: return
	h.check("all nature draws available",range(1,32),display._records)
	var sheet_material: ShaderMaterial = binding.art.combined.material
	h.check("installed sector batches",true,sheet_material!=null and binding.scenery.has_meta("combined"))
	var far_material: ShaderMaterial = binding.art.distant
	h.check("distant trees reuse the current seasonal sheet",true,far_material.get_shader_parameter("sheet")==sheet_material.get_shader_parameter("sheet"))
	var shared := true
	for sector in binding.scenery.get_children():
		var far_batch: MultiMeshInstance3D = sector.get_child(0)
		shared = shared and far_batch.multimesh==sector.multimesh and far_batch.material_override==far_material
	h.check("same transforms at distance",true,shared)
	if not h.rendered or not h.result().ok: return
	var sheet: Image = sheet_material.get_shader_parameter("sheet").get_image()
	var sizes: PackedVector4Array = sheet_material.get_shader_parameter("sizes")
	var regions: PackedVector4Array = sheet_material.get_shader_parameter("regions")
	var exact := true
	for i in 31:
		var tree: QuadMesh = binding.art.trees[i+1]
		if tree.material==null:
			exact = exact and sizes[i]==Vector4.ZERO and binding.art.omissions.has(i+1)
			continue
		var original: Image = tree.material.get_shader_parameter("plant").get_image()
		var at := Vector2i(roundi(regions[i].x*sheet.get_width()),roundi(regions[i].y*sheet.get_height()))
		var pixels := sheet.get_region(Rect2i(at,original.get_size()))
		exact = exact and pixels.get_data()==original.get_data() and Vector2(sizes[i].x,sizes[i].y)==tree.size
	h.check("seasonal cutout pixels and sizes",true,exact)
	var map: Texture2D = material.get_shader_parameter("tile_map")
	var atlas: Image = material.get_shader_parameter("tileset").get_image()
	h.check("exact installed tile map",true,binding.cell.detail.tiles==map.get_image().get_data())
	h.check("tileset mip chain",8,atlas.get_mipmap_count())
	atlas.clear_mipmaps()
	for i in display.TILESET.size():
		var source: Dictionary = display._av.image({"kind":"classic","archive":binding.art.selection.ground,"record":display.TILESET[i],"frame":0})
		var region := atlas.get_region(Rect2i((i%4)*64,(i>>2)*64,64,64))
		h.check("tileset record "+str(display.TILESET[i]),true,source.ok and region.get_data()==source.image.get_data())

## Unrotated classic corners (SW, SE, NW, NE), independent of the
## generation lookup. Decode the rotations the same way as the shader.
static func _edge_pair(code: int, north: bool) -> Vector2i:
	const CORNERS := ["0000","1111","2222","3333","0010","1010","1011","1121","2121","2122","2232","3232","3233","0110","1221","2332"]
	var face: String = CORNERS[code&15]
	for i in (code>>4): face = face[2]+face[0]+face[3]+face[1]
	return Vector2i(int(face[2]),int(face[3])) if north else Vector2i(int(face[0]),int(face[1]))

## Stand just south of an unobstructed dirt/grass edge in this same
## climate. The original viewpoint happens to be on a pure meadow tile.
func _edge_view(h: RefCounted, binding: RefCounted) -> void:
	var detail: RefCounted = binding.cell.detail
	for z in range(70,124):
		for x in range(20,105):
			var i := z*128+x
			if detail.tiles[i]!=24 or detail.tiles[i-128]!=1 or detail.tiles[i+128]!=2: continue
			var at: Vector3 = binding.corner+Vector3((x+0.5)*6.4,0,(z+1.5)*6.4)
			var ground: Dictionary = binding.cell.ground([(x+0.5)*6.4,(z+1.5)*6.4])
			if ground.normal.y<0.89 or not ground.water.is_empty(): continue
			h.observations.edge = [x,z,at]
			if not await h.origin_cases._place(h,at.x,at.z,0,0.61+0.301/ground.normal.y): return
			if not await h.origin_cases._settle(h): return
			await _turn(h,0,18)
			await h.capture(h.host,"transition")
			var display: RefCounted = binding._display
			h.check("summer edge preview",true,display.season("summer").ok)
			await h.frames(6)
			await h.capture(h.host,"transition-summer")
			h.check("edge preview returns to winter",true,display.season("winter").ok)
			return
	h.check("dirt/grass edge in coastal wilderness",true,false)

func _measure(rid: RID) -> Dictionary:
	var gpu := []
	var times := []
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var last := Time.get_ticks_usec()
	for i in 144:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i>=24:
			times.append(now-last)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		last = now
	RenderingServer.viewport_set_measure_render_time(rid,false)
	return {"gpu":gpu,"times":times}

## Compare identical sectors, weather and placement with and without
## submitting the far pass, including its draw overhead.
func _distance_control(h: RefCounted, coverage: RefCounted, rid: RID) -> void:
	var materials := {}
	var far_batches := []
	var sectors := 0
	var far_sites := 0
	var camera: Camera3D = h.shell.view.camera
	for binding: RefCounted in coverage.active.values():
		if not is_instance_valid(binding.scenery) or not binding.scenery.has_meta("combined"): continue
		var material: ShaderMaterial = binding.art.distant
		materials[material] = material.get_shader_parameter("range_m")
		sectors += binding.scenery.get_child_count()
		for sector in binding.scenery.get_children(): far_batches.append(sector.get_child(0))
		for group: PackedVector4Array in binding.cell.detail.groups:
			for p in group:
				var at: Vector3 = binding.corner+coverage.root.global_position+Vector3(p.x,p.y-p.w,p.z)
				var distance := camera.global_position.distance_to(at)
				if distance>200 and distance<=819.2 and camera.is_position_in_frustum(at):
					far_sites += 1
	h.observations.range_test = [sectors,far_sites,camera.far,materials.values()]
	h.check("distant candidates in view and stock range",true,far_sites>0 and not materials.is_empty() and materials.values().all(func(v): return is_equal_approx(v,819.2)))
	var extended := await _measure(rid)
	h.observations.forest_us = extended.times
	h.observations.forest_gpu = extended.gpu
	await h.capture(h.host,"forest")
	for batch in far_batches: batch.visible = false
	var control := await _measure(rid)
	h.observations.control_us = control.times
	h.observations.control_gpu = control.gpu
	await h.capture(h.host,"short-range")
	for batch in far_batches: batch.visible = true
	var a := Image.load_from_file(h.sandbox.path_join("forest.png"))
	var b := Image.load_from_file(h.sandbox.path_join("short-range.png"))
	var changed := 0
	for y in range(80,a.get_height()-100,3):
		for x in range(0,a.get_width(),3):
			if absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())>0.02: changed += 1
	h.observations.far_pixels = changed
	h.check("far vegetation visible in the actual viewport",true,changed>20)

extends RefCounted

const Terrain = preload("res://tests/terrain_cases.gd")
const Mods = Terrain.Mods

static func overrides(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	if h.stage=="area-water-invalid":
		var edit := Terrain.edit("removed",[109,157],[40,390,110,455],{"height_m":35})
		return Mods._put(mods.root.path_join("Overrides/removed.json"),Mods.envelope("world.terrain","packs/loose","add",[edit]))
	var loose: bool = h.stage in ["area-water-loose","area-water-repair"] or h.expected.get("loose",false)
	if loose:
		var paint := Terrain.edit("paint",[109,158],[621,320,735,410],{"appearance":"packs/stock#crag"},2)
		var raised := Terrain.edit("level",[109,158],[621,358,735,410],{"water":{"reference":"lake","level_m":313.5,"mode":"surface-only"}},2)
		if not Mods._put(mods.root.path_join("Overrides/level.json"),Mods.envelope("world.terrain","packs/loose","add",[paint,raised])): return false
	if h.stage=="area-water-repair":
		var bad := Terrain.edit("broken",[109,158],[621,320,735,410],{"water":{"reference":"lake","level_m":313,"mode":"unsupported"}},3)
		if not Mods._put(mods.root.path_join("Overrides/broken.json"),Mods.envelope("world.terrain","packs/loose","add",[bad])): return false
	if h.stage=="area-water-town-mod":
		var street := {"full":[0],"shallow":[5,6,8,20,21,23,30,31,33,34,35,36,49],"mode":"surface-only","full_m":0.46,"shallow_m":0.32}
		return Mods._put(mods.root.path_join("Overrides/town.json"),Mods.envelope("world.terrain","packs/stock","patch",[{"id":"active","value":{"street_water":street}}]))
	return true

static func recover(h) -> bool:
	var c: RefCounted = h.host.controller
	var registry: RefCounted = c.providers.definitions
	var failed: Dictionary = c.prepared_content
	h.observations.rejection = failed.get("issues",[])
	h.check("private failed candidate",true,not failed.ok and registry.content_ticket()==-1 and not failed.issues.is_empty())
	if not h.result().ok: return false
	var issue: Dictionary = failed.issues.front()
	h.check("malformed water attributed",true,issue.omittable and issue.provider.file=="broken.json" and issue.record=="broken")
	if not h.result().ok: return false
	h.check("only broken contribution omitted",true,registry.omit(issue.token,failed.ticket,c.mods).ok)
	c.check_content()
	h.check("stale candidate rejected",true,c.prepared_content.ok and not registry.check_commit(failed.ticket,c.mods).ok and not registry.omit(issue.token,failed.ticket,c.mods).ok)
	return h.result().ok

func inputs(h) -> void:
	var loc: Node = h.core.world._assembly()
	var rows := []
	var count := 0
	for number in [4328,4329,4469,4311,4327,4330]:
		var site := "packs/classic#place-%05d"%number
		var grid: Dictionary = loc.registry.point_query("layout.inputs",{"op":"classic-grid","site":site})
		if number==4328: h.check("Gothway Garden",true,grid.ok and grid.pixel==[109,159])
		if not grid.ok: continue
		for p: Dictionary in grid.blocks:
			var block: Dictionary = loc.layouts.decode_block(loc.registry,p.block,true)
			if not block.ok: continue
			var raw: PackedByteArray = block.definition.ground.tiles
			count += 1
			if number==4328 and p.id=="placement-00009":
				h.check("Gothway RMB","packs/classic#block-0825",p.block)
				h.check("road, shallows and rotated full water",[238,183,87,21,64,64,162],Array(raw.slice(105,112)))
			var full := []
			var shallow := []
			for i in raw.size():
				if (raw[i]&63)==0: full.append(i)
				elif (raw[i]&63) in [5,6,8,20,21,23,30,31,33,34,35,36,49]: shallow.append(i)
			if not full.is_empty() or not shallow.is_empty():
				rows.append([site,grid.pixel,p,full,shallow,raw.hex_encode()])
	h.observations.water_blocks = rows
	h.observations.blocks = count
	h.check("resolved wet RMBs",true,not rows.is_empty())

var draws := []
var previous_draw := 0
func _draw() -> void:
	var now := Time.get_ticks_usec()
	if previous_draw: draws.append(now-previous_draw)
	previous_draw = now

var cues := []
var samples := []
var start: Vector3
var direction: Vector3
var length := 0.0

func run(h) -> void:
	var terrain: RefCounted = h.origin_cases
	var w: RefCounted = h.core.world
	if h.stage in ["area-water-read","area-water-invalid"]:
		await _read(h)
		return
	var identity: Dictionary = h.expected.outside.identity
	await h.load_slot(identity)
	h.player = h.core.saves.current_character()
	h.check("current exterior",true,h.core.snapshot().ready and identity.character==h.player)
	if not h.result().ok or not await terrain._settle(h): return
	h.observations.placements = []
	var bed: RefCounted = w.residency._window.coverage
	if h.stage in ["area-water-lake","area-water-loose","area-water-repair","area-water-contact","area-water-seam"]:
		h.shell.ground.feedback.cue.connect(_cue)
		h.observations.water_samples = samples
		h.observations.cues = cues
		h.observations.costs = {}
		match h.stage:
			"area-water-contact": await _contact(h)
			"area-water-seam": await _seam(h)
			_: await _lake(h)
		h.observations.audio = [h.shell.movement_audio.submitted,h.shell.movement_audio.omitted,h.shell.movement_audio.diagnostics]
		h.shell.ground.feedback.cue.disconnect(_cue)
		return
	var town: bool = h.stage.begins_with("area-water-town")
	if town:
		var site: Dictionary = w.residency.site("packs/classic#place-04328")
		h.observations.site = site
		var corner: Array = site.area.center
		var cell: RefCounted = bed.active[Vector2i(109,159)].cell
		h.observations.hosts = cell._hosts
		h.observations.wet_count = cell._street_depths.size()
		start = Vector3(corner[0]+102.4+10.5*6.4,0,corner[2]-204.8-9.5*6.4)
		direction = Vector3.RIGHT
		length = 22.0
		if not await terrain._place(h,40,-43,0) or not await terrain._settle(h): return
		if not await terrain._place(h,51.2,430,180): return
		if not await terrain._settle(h): return
	else:
		for point in [Vector3(40,0,-43),Vector3(-160,0,-390),Vector3(-160,0,-465.2),Vector3(-257.5,0,-721.25)]:
			var ground: Dictionary = bed.at(point+w.spatial.translation)
			if not await terrain._place(h,point.x,point.z,0,0.61+0.301/ground.normal.y): return
			if not await terrain._settle(h): return
			if point.z < -460 and point.z > -470:
				if not await terrain._walk(h,"north",Vector3.FORWARD,4,KEY_W,1) or not await terrain._settle(h): return
		_find(h,bed)
		if not h.result().ok: return
	var ground: Dictionary = bed.at(start+w.spatial.translation)
	h.observations.route = [start,direction,length,ground]
	if not await terrain._place(h,start.x,start.z,rad_to_deg(atan2(direction.x,-direction.z)),0.61+0.301/ground.normal.y): return
	if not await terrain._settle(h): return
	h.shell.ground.feedback.cue.connect(_cue)
	h.observations.water_samples = samples
	h.observations.cues = cues
	h.observations.costs = {}
	h.observations.jobs = w.residency._jobs.keys()
	h.observations.banks = []
	for b: RefCounted in bed.active.values():
		if not b.street_floors.is_empty(): h.observations.banks.append([b.pixel,b.street_floors.size(),b.bed.get_faces().size(),b.street_floors.values().filter(func(v):return not v.visible).size()])
	if h.rendered: await h.capture(h.host,"approach")
	await _leg(h,"dry",0,20)
	await _leg(h,"enter",KEY_W,1100)
	await _leg(h,"idle",0,24)
	if h.rendered: await h.capture(h.host,"water")
	await _stock(h,town)
	h.observations.audio = [h.shell.movement_audio.submitted,h.shell.movement_audio.omitted,h.shell.movement_audio.diagnostics]
	h.shell.ground.feedback.cue.disconnect(_cue)

func _solid(root: Node, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var deck := CollisionShape3D.new()
	deck.shape = BoxShape3D.new()
	deck.shape.size = size
	body.add_child(deck)
	body.position = center
	root.add_child(body)
	body.force_update_transform()
	return body

func _contact(h) -> void:
	var a: Node = h.shell.placement
	var root: Node = h.core.world.residency._window.coverage.root
	var high := _solid(root,Vector3(190,5.975,-80),Vector3(6,0.2,4))
	var low := _solid(root,Vector3(200,1.175,-80),Vector3(14,0.2,4))
	var wall := _solid(root,Vector3(202,1,-80),Vector3(0.5,6,5))
	h.observations.falls = []
	for solid: bool in [true,false]:
		if not solid: low.free()
		if not await h.origin_cases._place(h,190,-80,90,9.035): break
		var wet: Dictionary = a.traversal_water_context()
		h.check("real dry bridge above liquid",true,not a.air.airborne and wet.water.is_empty() and not wet.safe_landing and not h.origin_cases._context(h).terrain.water.is_empty())
		var count := _splashes()
		var handoff := 0
		var landed := 0
		var departed := false
		h.key(KEY_W,true)
		for i in 200:
			await h.frames(1)
			var move: Dictionary = h.shell.ground.last
			if move.get("water_handoff",false): handoff += 1
			if not move.get("landing",{}).is_empty(): landed += 1
			if a.air.airborne: departed = true
			if departed and (not a.air.airborne or a._state.physical.mode=="swimming"): break
		h.key(KEY_W,false)
		await h.frames(4)
		h.observations.falls.append([solid,departed,h.origin_cases._position(h),handoff,landed,_splashes()-count,a._state.physical.duplicate(true),a.air.protections.keys()])
		if solid:
			h.check("lower deck wins before receiving pool",true,departed and not a.air.airborne and landed==1 and handoff==0 and count==_splashes() and a.air.protections.is_empty())
		else:
			h.check("single genuine water landing",true,departed and landed==0 and handoff==1 and _splashes()==count+1 and a._state.physical.mode=="swimming" and a.air.protections.has("@move/swimming"))
			if not h.result().ok: break
			h.key(KEY_W,true)
			await h.frames(330)
			var against: Vector3 = h.origin_cases._position(h)
			var strokes := cues.size()
			await h.frames(30)
			h.key(KEY_W,false)
			h.observations.blocked = [against,h.origin_cases._position(h),h.shell.ground.last]
			h.check("bank stops swim, no stationary strokes",true,against.x>201 and against.x<201.75 and against.distance_to(h.origin_cases._position(h))<0.001 and strokes==cues.size() and a._state.physical.mode=="swimming")
			h.key(KEY_S,true)
			await h.frames(40)
			h.key(KEY_S,false)
			h.check("retreat after blocked bank",true,h.origin_cases._position(h).x<against.x-0.75 and h.shell.ground.reason.is_empty())
	for body in [low,high,wall]:
		if is_instance_valid(body): body.free()

func _seam(h) -> void:
	var r: RefCounted = h.core.world.residency
	var win: RefCounted = r._window
	var a: Node = h.shell.placement
	var bank := Vector2i(110,158)
	start = Vector3(354.4,0,104)
	direction = Vector3.BACK
	length = 18.0
	if not await h.origin_cases._place(h,start.x,start.z,180): return
	await _leg(h,"inlet",KEY_W,800)
	h.check("inlet reached through motion",true,a._state.physical.mode=="swimming" and _splashes()==1 and samples.back().distance>=length)
	if not h.result().ok: return
	await preload("res://tests/terrain_climb_cases.gd").new()._turn(h,90,0)
	var blocked := {"pending":true}
	win._admission = func(lease: Dictionary): return not blocked.pending or lease.pixel!=bank
	h.check("old coverage retired",true,win.replace([bank],true) and not win.coverage.usable(bank))
	h.key(KEY_W,true)
	for i in 240:
		if r.waiting(): break
		await h.frames(1)
	var safe: Vector3 = h.origin_cases._position(h)
	var clock: int = h.core.calendar.query().timestamp
	await h.frames(24)
	h.observations.held = [safe,r.loading,h.origin_cases._position(h),clock,h.core.calendar.query().timestamp]
	h.check("held wet on current side",true,safe.x>354.4 and safe.x<358.4 and r.waiting() and not h.core.gates.simulation() and h.core.gates.blocked("save") and h.origin_cases._position(h)==safe and clock==h.core.calendar.query().timestamp)
	h.key(KEY_W,false)
	blocked.pending = false
	for i in 200:
		await h.frames(1)
		if not r.waiting(): break
	win._admission = Callable()
	h.check("resumed after coverage",true,not r.waiting() and h.core.gates.simulation() and win.coverage.usable(bank))
	if not h.result().ok: return
	direction = Vector3.RIGHT
	length = 8.0
	await _leg(h,"seam",KEY_W,400)
	h.check("one swim across current revision",true,samples.back().pixel==[110,158] and samples.back().distance>=length and _splashes()==1 and h.observations.costs.seam[4].keys()==["swimming"] and samples.back().wet.pool=="crossing")

func _lake(h) -> void:
	var w: RefCounted = h.core.world
	var bed: RefCounted = w.residency._window.coverage
	var a: Node = h.shell.placement
	var loose: bool = h.stage!="area-water-lake"
	h.expected.lake = true
	h.expected.loose = loose
	direction = Vector3.RIGHT
	var columns := []
	h.observations.columns = columns
	for z: float in [-125.0,-80.0,-32.0]:
		var spring := z==-32
		var raised := loose and z==-80
		start = Vector3(157,0,z)
		if not await h.origin_cases._place(h,start.x,z,90): return
		var control: Dictionary = bed.at(Vector3(168.4,0,z)+w.spatial.translation)
		columns.append(control)
		h.check("same measured bank "+str(z),true,absf(control.height_m-312.53125)<0.002 and control.water.get("level_m")== (313.5 if raised else 313.0))
		if not spring: h.check("independent art",true,control.appearance==("packs/stock#crag" if loose else "packs/stock#sea"))
		if not h.result().ok: return
		length = 23.0 if spring else 11.4
		var count := _splashes()
		await _leg(h,"out"+str(z),KEY_W,750)
		await h.frames(4)
		var wet: Dictionary = a.traversal_water_context()
		columns.append([wet,_facts(h)])
		if spring:
			h.check("spring entry",true,wet.swimming and wet.water.mode=="depth-enabled" and _splashes()==count+1)
			if not h.result().ok: return
			# A downhill entry can already wet the eye. Establish a
			# breathable pose before the deliberate descent.
			await _ascend(h)
			var state := _facts(h)
			_modifier(h,KEY_CTRL,true)
			await h.frames(90)
			_modifier(h,KEY_CTRL,false)
			await h.frames(4)
			var under := _facts(h)
			var max_breath: int = h.core.actors.vital_projection(h.core.snapshot().session,h.core.player_actor).maximum.breath
			h.observations.descent = [state,under,max_breath]
			h.check("actual submerged descent and AV",true,not state.submerged and under.position[1]<state.position[1]-1.0 and under.submerged and _view(h).immersed)
			h.check("CHAR reserve consumed",true,under.breath.reserve!=null and under.breath.reserve<max_breath and under.activity.breath.holding)
			if h.rendered: await h.capture(h.host,"descent")
			if loose and not h.rendered and h.stage=="area-water-loose": await _save_swim(h)
			if not h.result().ok: return
			await _ascend(h)
		elif raised:
			h.check("raised bank becomes swimming",true,wet.swimming and a._state.physical.mode=="swimming" and _splashes()==count+1 and absf(wet.depth-0.7)<0.01)
		else:
			h.check("wade at measured bank",true,not wet.swimming and wet.water.get("pool")=="lake" and absf(wet.depth-0.46)<0.04 and not a.air.airborne and _splashes()==count)
		if not h.result().ok: return
		await _leg(h,"back"+str(z),KEY_S,1000)
		h.check("dry return "+str(z),true,not a.air.airborne and a.traversal_water_context().water.is_empty() and samples.back().distance<=0)
		if not h.result().ok: return
	h.check("actual wet submissions",true,h.shell.movement_audio.submitted>=cues.size() and cues.any(func(row):return row.ordinal==346) and cues.any(func(row):return row.ordinal==334))

func _ascend(h) -> void:
	h.key(KEY_SPACE,true)
	await h.frames(115)
	h.key(KEY_SPACE,false)
	await h.frames(4)
	h.check("actual ascent",true,not _view(h).immersed and not h.shell.placement.traversal_water_context().submerged)

func _splashes() -> int:
	return cues.filter(func(row): return row.kind=="splash").size()

func _view(h) -> Node:
	return h.core.provider._lighting.get_node("Immersion")

## Detached matched cell, same resolved edition and warm display bank.
## Vary only the number of water-bearing blocks, never live collision.
func _preparation(h,bed) -> void:
	var registry: RefCounted = h.core.actors.definitions
	var source := Terrain.Cell.new()
	if not source.begin_build(registry,[109,159],"winter",registry.content_ticket()).ok:
		h.check("cost sample inputs",true,false)
		return
	var data: Dictionary = source._work.data
	while not source.advance(32): pass
	var host: Dictionary = source._hosts["packs/classic#gothway"]
	var wet: Dictionary = host.wet
	var installed: RefCounted = bed.active[Vector2i(109,159)]
	var region: String = installed.art.context.region
	var before: int = installed.art.users
	var measurements := []
	for cycle in 4:
		for count: int in ([0,1,12] if cycle%2==0 else [12,1,0]):
			host.wet = wet.duplicate()
			if count!=12:
				for key: String in ["full","shallow"]:
					host.wet[key] = wet[key].filter(func(i):return count==1 and i/256==9)
			source._street_depths.clear()
			var at := Time.get_ticks_usec()
			source._street_beds(data)
			var shaped := Time.get_ticks_usec()
			var binding: RefCounted = bed.stage({"cell":source},{},region)
			var formed: bool = binding.rows(33)
			var emitted := Time.get_ticks_usec()
			var built: bool = formed and binding.build()
			var end := Time.get_ticks_usec()
			var vertices := 0
			for patch: MeshInstance3D in binding.street_floors.values(): vertices += patch.mesh.surface_get_array_len(0)
			measurements.append([count,source._street_depths.size(),shaped-at,emitted-shaped,end-emitted,vertices,binding.bed.get_faces().size()])
			binding.close()
			if not built:
				h.check("detached fixture built",true,false)
				return
	h.observations.preparation = measurements
	h.check("detached street builds release display references",before,installed.art.users)

func _stock(h,town: bool) -> void:
	var a: Node = h.shell.placement
	var w: RefCounted = h.core.world
	var bed: RefCounted = w.residency._window.coverage
	var label := "packs/classic#gothway/placement-00009"
	var end: Vector3 = start+length*direction
	var body_id := 0
	if town:
		var job: Dictionary = w.residency._jobs[label]
		body_id = job.unit.root.get_instance_id()
		h.observations.live = [job.area.id,job.unit.street_tiles.hex_encode()]
		h.check("resident verified channel, fallback hidden",true,not bed.active[Vector2i(109,159)].street_floors[label].visible and Array(job.unit.street_tiles.slice(105,112))==[238,183,87,21,64,64,162])
	var first: Dictionary = samples.front()
	var idle: Dictionary = samples.back()
	var entering: Array = samples.filter(func(row):return row.leg=="enter")
	h.check("on the dry approach",true,first.mode=="standing" and first.wet.is_empty() and first.protected.is_empty() and first.hit!=null)
	h.check("supported wading",true,entering.any(func(row):return row.mode=="standing" and row.depth>0.1 and row.protected.is_empty() and absf(row.base-row.terrain.local_y)<0.04))
	h.check("one shallow step mapping",true,cues.any(func(row):return row.ordinal==334 and row.category=="shallow-water"))
	if h.stage=="area-water-town-mod":
		h.check("replacement ford stays walkable",true,idle.mode=="standing" and absf(idle.depth-0.46)<0.02 and _splashes()==0)
	else:
		var entry: Array = entering.filter(func(row):return row.mode=="swimming")
		var splash: Array = cues.filter(func(row):return row.kind=="splash")
		h.check("single committed splash",true,not entry.is_empty() and splash.size()==1 and splash[0].sequence==entry.front().seq and splash[0].ordinal==342)
		h.check("no airborne chatter",true,h.observations.costs.enter[4].size()==2 and h.observations.costs.idle[4]=={"swimming":24})
		if not entry.is_empty():
			var opening: Dictionary = entry.front().activity
			var elapsed: int = idle.activity.game-opening.game+opening.swimming_remainder
			h.check("one swim interval and one practice per full game minute",true,elapsed>0 and idle.activity.swimming_remainder==elapsed%60000000 and idle.practice-first.practice==elapsed/60000000 and h.core.actors.activity.pending.is_empty())
		h.check("stroke from actual travel",true,cues.any(func(row):return row.ordinal==346 and row.category=="swimming"))
		h.check("buoyant protected idle without drift or strokes",true,idle.mode=="swimming" and idle.protected==["@move/swimming"] and idle.wet.get("mode")=="surface-only" and idle.position==entering.back().position and idle.cues==entering.back().cues and idle.eye>idle.wet.surface and idle.breath==first.breath and not _view(h).immersed)
		_modifier(h,KEY_CTRL,true)
		await h.frames(24)
		_modifier(h,KEY_CTRL,false)
		h.check("no surface dive",true,idle.position==h.origin_cases._position(h) and not _view(h).immersed and not a.traversal_water_context().submerged and _facts(h).breath.reserve==first.breath)
	if not h.result().ok: return
	if not town:
		await _speed(h,"ordinary",false,0)
		await _speed(h,"run",false,KEY_SHIFT)
		await _speed(h,"sneak",false,KEY_ALT)
		if not h.rendered and await _cast(h):
			await _speed(h,"boost",true,0)
			await _speed(h,"boost_run",true,KEY_SHIFT)
			await _speed(h,"boost_sneak",true,KEY_ALT)
			await _save_swim(h)
			if not h.result().ok: return
			for step in 3600:
				if not _walking(h): break
				await h.frames(1)
			await _speed(h,"expired",false,0)
	await _leg(h,"return",KEY_S,1100)
	h.check("supported desired posture back on the road",true,samples.back().distance<=0 and samples.back().mode=="standing" and samples.back().posture==a._state.desired_posture and not a.air.airborne and samples.back().wet.is_empty() and samples.back().protected.is_empty())
	if h.stage=="area-water-town-mod" or not h.result().ok: return
	h.check("no second impact",true,_splashes()==1 and not cues.any(func(row):return row.kind=="landing") and not h.observations.costs["return"][4].has("airborne"))
	h.check("delivered to AV",true,h.shell.movement_audio.submitted>=cues.size() and h.shell.movement_audio.omitted==0)
	# Repeat with ground probes and diagnostic rays off, using actual mouse turn.
	var camera: RefCounted = preload("res://tests/terrain_climb_cases.gd").new()
	await _forward(h,length)
	h.check("second entry",true,_splashes()==2 and a._state.physical.mode=="swimming")
	await camera._turn(h,-90 if town else 180,0)
	await _forward(h,0.0,true)
	h.check("turned and exited without another splash",true,_splashes()==2 and a._state.physical.mode=="standing" and not a.air.airborne and a.traversal_water_context().water.is_empty())
	if town and h.result().ok:
		if not h.rendered: _preparation(h,bed)
		var before: Dictionary = bed.at(end+w.spatial.translation)
		if not await h.origin_cases._place(h,51.2,430,180): return
		if not await h.origin_cases._place(h,40,-43,0) or not await h.origin_cases._settle(h): return
		var after: Dictionary = bed.at(end+w.spatial.translation)
		h.observations.fallback = [before,after,w.residency._jobs.keys()]
		h.check("retired art restores fallback above same water",true,not is_instance_id_valid(body_id) and bed.active[Vector2i(109,159)].street_floors[label].visible and before.water==after.water and before.height_m==after.height_m)

func _forward(h,limit: float,reverse := false) -> void:
	h.key(KEY_W,true)
	for i in 1000:
		await h.frames(1)
		var pos: Vector3 = h.origin_cases._position(h)
		var distance := (pos-start).dot(direction)
		if (distance<=limit if reverse else distance>=limit): break
	h.key(KEY_W,false)
	await h.frames(3)

const Magic = preload("res://scripts/magic/traversal.gd")

func _cast(h) -> bool:
	var c: RefCounted = h.core
	var scope: String = c.snapshot().session
	var player: String = c.player_actor
	var book: Dictionary = c.magic.browse(scope,player)
	var selected := {}
	for entry: Dictionary in book.get("entries",[]):
		if entry.spell=="starter-water-walking": selected = c.magic.capture(scope,player,entry.id).intent
	var ready: Dictionary = c.casting.ready(c.magic,selected)
	h.observations.ready = ready
	h.check("Water Walking in starting spellbook",true,ready.ok)
	if not ready.ok: return false
	var request := {"session":scope,"actor":player,"ready":c.casting.ready_context(scope,player),"origin":"coordinator","sequence":1}
	var attempt: Dictionary = c.casting.attempt(c.provider,request)
	h.observations.spell = attempt
	h.check("paid self cast",true,attempt.ok)
	if not attempt.ok: return false
	for i in 100:
		await h.frames(1)
		if c.casting.crossing_ready() and _walking(h): break
	h.check("MAGIC published effective Water Walking",true,c.casting.crossing_ready() and _walking(h))
	return h.result().ok

func _walking(h) -> bool:
	return Magic.capabilities(h.core.timed_effects,h.core.player_actor).water_walking

func _modifier(h,key: Key,down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	event.location = KEY_LOCATION_LEFT
	h.host.get_viewport().push_input(event)

func _speed(h,label: String,magic: bool,modifier: int) -> void:
	var g: RefCounted = h.shell.ground
	var a: Node = h.shell.placement
	var cap: Dictionary = h.core.actors.ground_capabilities(g.scope,g.actor)
	var walk: float = g.last.gait.reference_metres_per_second
	var expected: float = walk*(1.0 if magic else cap.swimming/200.0+0.25)
	var before: Vector3 = h.origin_cases._position(h)
	var serial: int = g._sequence
	var phase: float = g.feedback.phase
	if modifier: _modifier(h,modifier,true)
	h.key(KEY_W,true)
	await h.frames(18)
	var held: bool = g.input.continuous_held("run" if modifier==KEY_SHIFT else "sneak") if modifier else true
	h.key(KEY_W,false)
	if modifier: _modifier(h,modifier,false)
	var after: Vector3 = h.origin_cases._position(h)
	var speed := (after-before).dot(direction)*60.0/18
	h.observations[label] = [walk,cap.swimming,expected,speed,held,_walking(h),g._sequence-serial]
	h.check(label,true,held and g._sequence==serial+18 and absf(speed-expected)<0.005 and _walking(h)==magic and a._state.physical.mode=="swimming" and g.last.surface_distance==0.0 and g.feedback.phase==phase)
	await h.frames(3)

func _facts(h) -> Dictionary:
	var a: Node = h.shell.placement
	var actor: Dictionary = h.core.actors._actors[h.core.player_actor].record
	var c: RefCounted = h.core
	var effects := []
	for r: Dictionary in c.timed_effects._states.get(c.player_actor,{}).values():
		effects.append([r.effect,r.expires_ms,r.expires_fraction,r.power])
	# First-ready can run outside a physics step. Use the published terrain
	# column directly here and check live MOVE again after the gate opens.
	var bed: RefCounted = c.world.residency._window.coverage
	var base: Vector3 = a.frame_position()-Vector3.UP*a._shape.shape.height*0.5
	var wet: Dictionary = bed.water(base+Vector3.UP*0.02)
	var policy: Dictionary = c.actors.definitions.query("move.traversal","policy","player").record.value
	var breath: Dictionary = bed.water(base+Vector3.UP*(policy.swim_eye+policy.submerge_margin))
	wet.submerged = breath.water.get("mode")=="depth-enabled"
	return {"position":[base.x,base.y,base.z],"effects":effects,"breath":actor.breath.duplicate(true),"activity":actor.activity.duplicate(true),
		"practice":actor.progression.practice.duplicate(true),"mode":a._state.physical.mode,"pool":wet.water.get("pool",""),
		"water":wet.water.get("mode",""),"height":a._shape.shape.height,"desired":a._state.desired_posture,
		"protected":a.air.protections.has("@move/swimming"),"submerged":wet.submerged,"clock":c.calendar.query().timestamp}

func _save_swim(h) -> void:
	h.shell.pause()
	await h.frames(2)
	var state := _facts(h)
	await h.frames(8)
	h.check("pause freezes position, breath, activity, effects",state,_facts(h))
	h.expected.water_state = state
	h.expected.shore = [start.x,start.z,direction.x,direction.z]
	if h.result().ok: await h._save("swimmer")

func _read(h) -> void:
	var restored := []
	var inspect := func(_previous,state,_reason):
		if state.ready and state.phase=="ready" and restored.is_empty():
			restored.append(_facts(h))
	h.core.state_changed.connect(inspect)
	await h.load_slot(h.expected.swimmer.identity)
	h.core.state_changed.disconnect(inspect)
	h.observations.restored = restored
	if h.stage=="area-water-invalid":
		var failure: Dictionary = h.core._receipts.get(h.core.last_intent.id,{}).get("result",{})
		h.observations.refusal = failure
		h.check("incompatible swimmer refused",true,restored.is_empty() and not h.core.gates.simulation() and failure.get("reconstruction_failure",{}).get("reason")=="Saved terrain support changed.")
		return
	h.check("swimmer reconstructed before control",1,restored.size())
	if restored.is_empty(): return
	h.check("exact current activity, effects and breath",true,preload("res://scripts/data/actor_input_formats.gd").equal_input(h.expected.water_state,restored[0]))
	h.check("no replay",0,h.shell.ground.feedback.cue_sequence)
	var shore: Array = h.expected.shore
	start = Vector3(shore[0],0,shore[1])
	direction = Vector3(shore[2],0,shore[3])
	h.observations.water_samples = samples
	h.observations.costs = {}
	if not await h.origin_cases._settle(h): return
	var wet: Dictionary = h.shell.placement.traversal_water_context()
	h.check("live pool after native reconstruction",true,wet.swimming and wet.water.pool==h.expected.water_state.pool and wet.submerged==h.expected.water_state.submerged)
	if wet.submerged: await _ascend(h)
	await _leg(h,"return",KEY_S,1100)
	h.check("ashore after load",true,samples.back().distance<=0.0 and samples.back().wet.is_empty() and samples.back().mode=="standing")

func _find(h,bed) -> void:
	var cell: RefCounted = bed.active[Vector2i(109,157)].cell
	var best := INF
	for z in range(6,29):
		for x in range(2,25):
			for dir: Vector3 in [Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT,Vector3.BACK]:
				var p := Vector3(x*25.6+2,0,z*25.6+2)
				var now: Dictionary = cell.ground([p.x,p.z])
				if now.height_m<27.3 or now.height_m>34: continue
				for step in 25:
					var s := p+dir*step
					var g: Dictionary = cell.ground([s.x,s.z])
					if g.normal.y<0.91: break
					if g.height_m>=27.35: continue
					var end := s+dir*12
					var wet: Dictionary = cell.ground([end.x,end.z])
					if wet.height_m>25.6: break
					var candidate := s-dir*3+Vector3(-460.8,0,-1286.4)
					var score := candidate.distance_to(Vector3(-368.54584,0,-849.97302))
					if score<best:
						start = candidate
						direction = dir
						length = 15.0
						best = score
					break
	h.check("installed coastal approach",true,best<INF)
	h.observations.range_m = [Array(cell._heights).min(),Array(cell._heights).max()]

func _cue(value: Dictionary) -> void:
	cues.append(value)

func _leg(h,label: String,key: int,limit: int) -> void:
	var a: Node = h.shell.placement
	var g: RefCounted = h.shell.ground
	var w: RefCounted = h.core.world
	var track := []
	var last := ""
	var modes := {}
	draws = []
	previous_draw = 0
	if h.rendered: RenderingServer.frame_post_draw.connect(_draw)
	var at := Time.get_ticks_usec()
	var count: int = g._sequence
	a.ground_sample = {"support":0,"routes":0,"volumes":0}
	if key: h.key(key,true)
	for i in limit:
		await h.frames(1)
		if not h.core.gates.simulation() or not g.reason.is_empty(): break
		var p: Vector3 = a.frame_position()
		var pos: Vector3 = p-w.spatial.translation
		var distance := (pos-start).dot(direction)
		var wet: Dictionary = a.traversal_water_context()
		var mode: String = a._state.physical.mode
		modes[mode] = modes.get(mode,0)+1
		var state := mode+str(wet.water.is_empty())+str(g.last.get("traversal",""))
		var now := Time.get_ticks_usec()
		track.append([h.shell.update_costs.player_motion_usec,now-at])
		at = now
		var done := (key==KEY_W and distance>=length) or (key==KEY_S and distance<=0)
		if (state!=last or i%60==0 or done or i==limit-1) and samples.size()<90:
			var bed: RefCounted = w.residency._window.coverage
			var hit: Dictionary = w._assembly().placement_space(w._ticket).intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*12,0xffffffff,[a._actor.get_rid()]))
			var terrain: Dictionary = bed.at(p)
			var projected: Dictionary = bed.Routes.project(bed.anchor,p,bed.root.global_position)
			var cell: RefCounted = bed.installed(Vector2i(projected.pixel[0],projected.pixel[1]))
			var offset: Array = projected.offset
			if cell.detail!=null: terrain.visual_code = cell.detail.tiles[floori(offset[0]/6.4)+128*floori(offset[1]/6.4)]
			var base: float = p.y-a._shape.shape.height/2
			var actor: Dictionary = h.core.actors._actors[h.core.player_actor].record
			samples.append({"leg":label,"offset":offset,"posture":a._state.physical.posture,"walk":g.last.gait.reference_metres_per_second,"swimming":h.core.actors.ground_capabilities(g.scope,g.actor).swimming,"frame":i,"key":key,"position":pos,"pixel":w.spatial._view.pixel,"shift":w.spatial.translation,"terrain":terrain,"hit":hit.get("position"),"base":base,"eye":base+wet.eye,"wet":wet.water,"depth":wet.depth,"mode":mode,"motor":g.last.get("traversal","ground"),"velocity":a._actor.velocity,"protected":a.air.protections.keys(),"activity":actor.activity.duplicate(true),"practice":actor.progression.practice.swimming,"breath":actor.breath.reserve,"cues":cues.size(),"seq":g._sequence,"distance":distance})
		last = state
		if done: break
	if key: h.key(key,false)
	if h.rendered: RenderingServer.frame_post_draw.disconnect(_draw)
	h.observations.costs[label] = [g._sequence-count,a.ground_sample,track,g.reason,modes,draws]
	a.ground_sample = null

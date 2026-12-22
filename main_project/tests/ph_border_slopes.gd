extends RefCounted
## Test-only local arrival and held-W regression at the assembled PH border floors.
const Format = preload("res://scripts/data/layout_formats.gd")
const LEAD := "placement-00003/record-00055"
const STAIRS := "placement-00002/record-00028"
# Independent world-space sole endpoints, in metres. West 00028 abuts real risers.
const FLOORS := {
	LEAD:[Vector3(30.4,12.8,3.2),Vector3(25.6,25.6,3.2)],
	"placement-00003/record-00002":[Vector3(3.2,19.2,27.2),Vector3(3.2,32,32)],
	"placement-00002/record-00007":[Vector3(-48,19.2,-24),Vector3(-48,32,-19.2)],
	STAIRS:[Vector3(-20.8,12.8,-48),Vector3(-25.6,25.6,-48)],
	"placement-00005/record-00002":[Vector3(17.6,12.8,-67.2),Vector3(6.4,32,-67.2)]
}
var t: RefCounted
var a: Node3D
var ground: RefCounted
var solver: RefCounted
var core: RefCounted

static func install(test: RefCounted, mods: RefCounted) -> void:
	var markers := {}
	for id: String in FLOORS:
		var foot: Vector3 = FLOORS[id][0]
		var crest: Vector3 = FLOORS[id][1]
		var direction := (crest-foot).slide(Vector3.UP).normalized()
		markers[id] = [foot-direction*(2.2 if id == LEAD else 1.2),direction]
	install_markers(test,mods,markers)

## Local movement fixtures share the same isolated marker package and route IDs.
static func install_markers(test: RefCounted, mods: RefCounted, markers: Dictionary) -> void:
	# Separate marker-only block. No collision, source replacement, opening or survey edits.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	var reviews: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.review_routes
	var block := {"mode":"authored","format":"RDB","records":[],"structure":{"width":1,"height":1,"model_references":[],"roots":[[]]}}
	var ref := "packs/border.review#markers"
	data.placements.append({"id":"border-markers","context":"dungeon","block":ref,"transform":Format.transform([0,0,0],[0,0,0])})
	for id: String in markers:
		var point: Vector3 = markers[id][0]
		var direction: Vector3 = markers[id][1]
		var key := "border-"+str(markers.keys().find(id))
		var pose := Format.transform([roundi(point.x*40),roundi(-point.y*40),roundi(-point.z*40)],[0,0,0])
		block.records.append({"id":key,"type":"flat","transform":pose,"texture":{"archive":199,"record":10},"marker_purpose":"dungeon-start","flags":0})
		block.structure.roots[0].append(key)
		data.arrivals.landings.append({"id":key,"placement":"border-markers","record":key,"purpose":"geometry-review","frame":pose.frame,
			"forward":[direction.x,0,-direction.z],"guard":{"block":ref,"transform":pose},"provenance":{"review":id}})
		var route: Dictionary = data.arrivals.routes.filter(func(row): return row.id == "survey-1" and row.kind == "general").front().duplicate(true)
		route.id = key
		route.default = key
		data.arrivals.routes.append(route)
		reviews.append({"id":key,"label":key})
	var package: Dictionary = test.manifest("border.review")
	package.capabilities = ["data.layout-inputs-v1"]
	package.content = ["block.json"]
	test.write(mods.root.path_join("Mods/BorderReview/mod.json"),JSON.stringify(package))
	var value := preload("res://scripts/data/layout_inputs.gd").value("block",block)
	test.write(mods.root.path_join("Mods/BorderReview/block.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/border.review","operation":"add","entries":[{"id":"markers","value":value}]}))
	test.write(mods.root.path_join("Overrides/border-layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":data}}]}))
	test.write(mods.root.path_join("Overrides/border-routes.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"review_routes":reviews}}]}))
	if test.movement_focus == "border-unlisted":
		var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/ground.json")).entries[0].value.connectors
		rows = rows.filter(func(row: Dictionary): return row.block != "block-0914" or row.record != "record-00055")
		test.write(mods.root.path_join("Overrides/border-negative.json"),JSON.stringify({"domain":"move.ground","path":"policy","operation":"patch","entries":[{"id":"player","value":{"connectors":rows}}]}))
	mods.rescan()
	mods.edit("border.review","toggle")

func run(test: RefCounted) -> void:
	t = test
	a = t.shell.placement
	ground = t.shell.ground
	core = t.core
	t.check("fixed physics",60,Engine.physics_ticks_per_second)
	for id: String in FLOORS:
		if t.movement_focus == "border-copies":
			if id == LEAD: continue
		elif id != LEAD: continue
		var foot: Vector3 = FLOORS[id][0]
		var crest: Vector3 = FLOORS[id][1]
		var uphill := (crest-foot).slide(Vector3.UP).normalized()
		var report := {"foot":foot,"crest":crest,"uphill":uphill}
		t.observations[id] = report
		if not await arrive(id,foot-uphill*(2.2 if id == LEAD else 1.2),uphill,report): return
		var mid := (foot+crest)*0.5
		var hit: Dictionary = solver.ray(mid+Vector3.UP,mid-Vector3.UP)
		var valid: bool = (not hit.is_empty() and hit.position.distance_to(mid) < 0.001
			and a.assembly._hit_record(hit.collider,hit.shape) == id
			and a._connector(hit) == (t.movement_focus != "border-unlisted")
			and hit.normal.slide(Vector3.UP).normalized().dot(-uphill) > 0.9999)
		t.check(id+" actual floor permission and approach axis",true,valid)
		if not valid: return
		report.normal = hit.normal
		if t.border_play_seconds > 0:
			report.manual_seconds = t.border_play_seconds
			await t.host.get_tree().create_timer(t.border_play_seconds).timeout
			if core.snapshot().ready: await t.return_title()
			t.check("manual review released the dungeon",true,a.assembly._committed.is_empty())
			return
		if t.movement_focus == "border-unlisted":
			await unlisted(report)
			await t.return_title()
			return
		if id == LEAD:
			cost(mid,hit.normal,uphill)
			if DisplayServer.get_name() != "headless":
				var look := facing(uphill)
				look.pitch = -28.0
				t.shell.view.place_facing(ground.scope,look)
				await t.capture(t.host,"border-foot")
				t.shell.view.place_facing(ground.scope,facing(uphill))
				await t.frames(3)
		var up := await walk(id,uphill,1,report)
		if up:
			t.shell.view.place_facing(ground.scope,facing(-uphill))
			await t.frames(3)
			if id == LEAD and DisplayServer.get_name() != "headless":
				var look := facing(-uphill)
				look.pitch = 45.0
				t.shell.view.place_facing(ground.scope,look)
				await t.capture(t.host,"border-crest")
				t.shell.view.place_facing(ground.scope,facing(-uphill))
				await t.frames(3)
			var down := await walk(id,uphill,-1,report)
			if down and id == LEAD: await controls(report,uphill)
		await t.return_title()

func facing(direction: Vector3) -> Dictionary:
	return {"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":0.0}

func arrive(id: String, sole: Vector3, direction: Vector3, report: Dictionary) -> bool:
	var key := "border-"+str(FLOORS.keys().find(id))
	var entry: Dictionary = t.request_scenario(key)
	t.check("test arrival selected "+id,"pending",entry.get("kind"))
	if entry.get("kind") != "pending": return false
	await t.wait_entry()
	t.check("live PH entry "+id,true,core.snapshot().ready)
	if not core.snapshot().ready:
		report.failure = core._receipts.get(core.last_intent.id,{})
		return false
	await t.frames(5)
	var receipt: Dictionary = a._receipts[a._state.handoff_id]
	report.arrival = [receipt.kind,receipt.anchor,receipt.position]
	t.check("exact marker "+id,true,receipt.kind == "exact" and receipt.anchor.distance_to(sole) < 0.001)
	if receipt.kind != "exact" or receipt.anchor.distance_to(sole) >= 0.001: return false
	t.check("motion ready "+id,true,not ground.last.is_empty() and ground.reason.is_empty())
	if ground.last.is_empty() or not ground.reason.is_empty(): return false
	solver = ground.climbing.solver(ground.last.posture)
	var center: Vector3 = receipt.position
	var support: Dictionary = t.support_observation()
	var ready: bool = (support.ok and support.normal.y > 0.9999 and a._actor.position.distance_to(center) < 0.001
		and a._state.forward.dot(direction) > 0.9999 and not a.air.airborne and not ground.climbing.active())
	t.check("supported flat start facing route "+str(sole),true,ready)
	if not ready: report.failure = [support,a.snapshot(),ground.reason]
	return ready

func unlisted(report: Dictionary) -> void:
	# Unlike the crossing, this control deliberately presses into a wall.
	# Reserve mouse look for the fixed approach so desktop motion cannot
	# turn it into an oblique slide. Walk still comes through normal input.
	var start: Vector3 = a._actor.position
	var view: RefCounted = t.shell.view
	view.place_facing(ground.scope,facing(report.uphill))
	var token: Dictionary = view.reserve_mouse("border-unlisted",ground.scope,true)
	t.check("fixed control heading acquired",true,not token.is_empty())
	if token.is_empty(): return
	var aligned := true
	t.key(KEY_W,true)
	var blocked := 0
	for tick in 110:
		await t.frames(1)
		if a._state.forward.dot(report.uphill) < 0.99999 or absf(a._actor.position.z-start.z) > 0.001:
			aligned = false
			break
		if ground.climbing.active(): break
		if ground.climbing.state.entry > 0 and a._actor.position.distance_to(start) > 1.8 and ground.last.surface_distance < 0.0001: blocked += 1
	t.key(KEY_W,false)
	t.check("fixed control heading released",true,view.release_mouse(token))
	t.check("unlisted approach remains normal to the face",true,aligned)
	report.unlisted = {"forward":a._state.forward,"blocked":blocked,"state":ground.climbing.state.duplicate(true),"position":a._actor.position}
	if not aligned: return
	t.check("removing this grant forbids normal ascent",true,blocked > 30 and a._actor.position.y-start.y < 0.1)
	t.check("unlisted steep face still takes a real climb check",true,ground.climbing.state.mode == "secure" and ground.climbing.state.check_sequence == 1)

func controls(report: Dictionary, uphill: Vector3) -> void:
	t.shell.view.place_facing(ground.scope,facing(uphill))
	await t.frames(3)
	t.key(KEY_W,true)
	for tick in 80:
		await t.frames(1)
		if a._actor.position.y > 17.0: break
	t.key(KEY_W,false)
	var idle: Vector3 = a._actor.position
	var support: Dictionary = t.support_observation()
	var drift := 0.0
	for tick in 60:
		await t.frames(1)
		drift = maxf(drift,idle.distance_to(a._actor.position))
	report.idle = {"at":idle,"drift":drift}
	t.check("no slide at rest on the actual grade",true,support.get("connector",false) and drift < 0.0001 and not ground.climbing.active() and not a.air.airborne)
	var side := Vector3.BACK
	var wall: Dictionary = solver.ray(idle,idle+side*2)
	var valid: bool = not wall.is_empty() and a.assembly._hit_record(wall.collider,wall.shape) == LEAD and wall.normal.dot(-side) > 0.999 and not a._connector(wall)
	t.check("same source has a genuine vertical wall",true,valid)
	if not valid: return
	t.shell.view.place_facing(ground.scope,facing(side))
	await t.frames(3)
	t.key(KEY_W,true)
	for tick in 100:
		await t.frames(1)
		if ground.climbing.active(): break
	t.key(KEY_W,false)
	report.wall = ground.climbing.state.duplicate(true)
	t.check("same-record side wall remains climbable",true,ground.climbing.state.mode == "secure" and ground.climbing.state.contact.normal.dot(-side) > 0.999 and ground.climbing.state.check_sequence == 1)

func cost(mid: Vector3, normal: Vector3, uphill: Vector3) -> void:
	# Same warm read-only contact query on both builds, outside the input loop.
	var p: Dictionary = solver.dimensions
	var center: Vector3 = mid+normal*(p.radius+0.004)+Vector3.UP*(p.height*0.5-p.radius)
	var times := []
	var found := 0
	for i in 129:
		var start := Time.get_ticks_usec()
		var candidate: Dictionary = solver.probe(center,uphill)
		var elapsed := Time.get_ticks_usec()-start
		if i == 0:
			t.observations.probe = {"center":center,"hit":candidate}
			continue
		times.append(elapsed)
		if not candidate.is_empty(): found += 1
	times.sort()
	t.check("mesh and lower ray exclude connector",true,found == 0 and solver.probe(center,uphill,{},[-p.height*0.5+p.radius]).is_empty())
	t.observations.cost = {"samples":times.size(),"hits":found,"median_usec":times[64],"p95_usec":times[121]}

func practice() -> Variant:
	return core.actors.projection(ground.scope,"player").record.progression.practice.climbing

# Include the whole rounded cap in the seam windows on either side of the grade.
func segment(x: float, length: float) -> String:
	if x < -0.5: return "lower-flat"
	if x < 0.4: return "foot"
	if x < length-0.5: return "middle"
	if x < length+0.35: return "lip"
	return "upper-flat"

func walk(id: String, uphill: Vector3, sign: int, report: Dictionary) -> bool:
	var label := "up" if sign > 0 else "down"
	var foot: Vector3 = FLOORS[id][0]
	var length: float = (FLOORS[id][1]-foot).dot(uphill)
	var start: Vector3 = a._actor.position
	var ready: bool = a._state.forward.dot(uphill*sign) > 0.9999 and t.support_observation().ok
	t.check(id+" "+label+" facing and support",true,ready)
	if not ready: return false
	var climb: RefCounted = ground.climbing
	var rng: Dictionary = core.randomness.snapshot().sources.climbing
	var checks: int = climb.state.check_sequence
	var before: Variant = practice()
	var stats := {"segments":{},"unsupported":0,"entry":0,"active":0,"stalls":0,"witnesses":[],"start":start}
	report[label] = stats
	var done := false
	var previous := start
	var walk_speed: float = ground.last.gait.target_metres_per_second
	var correct_gait := true
	var matched := 0
	var consecutive := 0
	t.key(KEY_W,true)
	for tick in 840:
		await t.frames(1)
		var now: Vector3 = a._actor.position
		var delta := now-previous
		var x := (now-foot).dot(uphill)
		var zone := segment(x,length)
		var support: Dictionary = t.support_observation()
		var last: Dictionary = ground.last
		if not ground.reason.is_empty() or last.is_empty():
			stats.error = ground.reason
			break
		var first: bool = not stats.segments.has(zone)
		if first: stats.segments[zone] = {"ticks":0,"distance":0.0,"horizontal":0.0,"min":INF,"max":0.0,"spent":0.0,"steps":0}
		var part: Dictionary = stats.segments[zone]
		part.ticks += 1
		part.distance += delta.length()
		part.horizontal += sign*delta.dot(uphill)
		part.spent += last.surface_distance
		part.steps += last.get("steps",0)
		part.min = minf(part.min,delta.length()*60)
		part.max = maxf(part.max,delta.length()*60)
		stats.target = last.gait.target_metres_per_second
		if last.gait.gait != "walk" or absf(stats.target-walk_speed) > 0.00001: correct_gait = false
		if zone == "middle" and support.get("connector",false): matched += 1
		if not support.ok or a.air.airborne or last.get("handoff_pending",false) or not last.get("landing",{}).is_empty(): stats.unsupported += 1
		if climb.state.entry > 0: stats.entry += 1
		if climb.active() or last.get("climbing",false): stats.active += 1
		consecutive = consecutive+1 if delta.dot(uphill)*sign < 0.00001 else 0
		if consecutive > 0: stats.stalls += 1
		var transition: bool = (stats.entry == 1 and climb.state.entry > 0) or (stats.active == 1 and climb.active())
		if first or transition or (stats.witnesses.size() < 10 and (consecutive == 1 or delta.length()*60 < stats.target*0.95 and stats.active == 0)):
			stats.witnesses.append({"tick":tick,"zone":zone,"now":now,"delta":delta,
				"support":support.get("normal"),"connector":support.get("connector"),
				"raw":support.get("raw_contact",{}).get("normal"),"reason":last.get("contact_reason"),
				"probe":solver.probe(previous,sign*uphill),"mode":climb.state.mode,"entry":climb.state.entry})
		previous = now
		# West 00028 has no upper flat. Stop on the first supported tread,
		# before the next vertical riser comes within the lower probe's reach.
		done = x >= length+(0.0 if id == STAIRS else 1.2) if sign > 0 else x <= -1.1
		if done or consecutive >= 65: break
	t.key(KEY_W,false)
	stats.end = a._actor.position
	await t.frames(4)
	var settled: Dictionary = ground.retry_activity()
	t.check(id+" "+label+" settled activity",true,settled.ok)
	if id == STAIRS and sign > 0:
		var tread: Dictionary = solver.ray(stats.end,stats.end-Vector3.UP*1.2)
		var reached: bool = not tread.is_empty() and a.assembly._hit_record(tread.collider,tread.shape) == "placement-00002/record-00019" and tread.normal.y > 0.95
		t.check("west crest reaches the actual adjacent stair",true,reached)
		done = done and reached
	stats.rolls = climb.state.check_sequence-checks
	stats.rng_unchanged = rng == core.randomness.snapshot().sources.climbing
	stats.practice = [before,practice()]
	stats.drift = a._actor.position.distance_to(stats.end)
	for part: Dictionary in stats.segments.values():
		part.speed = part.distance*60/part.ticks
		part.x_speed = part.horizontal*60/part.ticks
	var middle: Dictionary = stats.segments.get("middle",{})
	stats.ticks = 0
	for part: Dictionary in stats.segments.values(): stats.ticks += part.ticks
	var normal_speed: bool = (correct_gait and matched > 60 and matched == middle.get("ticks",0)
		and absf(middle.speed-walk_speed) < 0.001 and absf(middle.x_speed-walk_speed*report.normal.y) < 0.001)
	# A chord at a seam can be shorter than the swept path. Allow less than
	# one tick of lost travel per seam, while independently checking stalls.
	for zone: String in ["foot","lip"]:
		var seam: Dictionary = stats.segments.get(zone,{})
		if seam.is_empty() or absf(seam.distance-walk_speed*seam.ticks/60) > walk_speed/60: normal_speed = false
	var flat: Dictionary = stats.segments.get("lower-flat",{})
	if flat.is_empty() or absf(flat.speed-walk_speed) > 0.001: normal_speed = false
	t.check(id+" "+label+" sustained Walk on permitted grade",true,normal_speed)
	t.check(id+" "+label+" supported walk",true,done and stats.stalls == 0 and stats.unsupported == 0 and stats.drift < 0.001)
	t.check(id+" "+label+" no attempts, rolls, grip or practice",true,stats.entry == 0 and stats.active == 0 and stats.rolls == 0 and stats.rng_unchanged and before == practice())
	return done

extends RefCounted
const Interact = preload("res://tests/exterior_area_cases.gd")
const GATE := "placement-00003/record-00057"
const SWITCH := "placement-00006/record-00138"
const HURT := "placement-00006/record-00165"
const DRAIN := "placement-00006/record-00357"
const SPELL := "placement-00006/record-00307"
const MOVING_FLAT := "placement-00006/record-00071"

func run(h, course: RefCounted) -> void:
	var c: RefCounted = h.core
	var m: Node = c.world._assembly().mechanism_owner()
	h.doorway = c.world._state.traversal.doorway
	h.check("current source program",true,m.live() and m.program.size() == 16 and m.scripts != null)
	if not h.result().ok: return
	h.observations.program = m.program
	h.observations.enemies = {}
	for rec: Dictionary in c.world.population.state.sources.values():
		var id: String = rec.get("archetype","")
		if not rec.actor.is_empty(): h.observations.enemies[id] = h.observations.enemies.get(id,0)+1
	var doors := []
	for n in range(64,70): doors.append(m._states["placement-00006/record-%05d"%n])
	if h.stage == "rdb-strike":
		await _strike(h,m,course,doors)
		return
	if h.stage == "rdb-continue":
		h.check("one learned connection after load",1,c.automap.memory.current().routes.size())
		h.check("six linked doors remain open",true,doors.all(func(s: Dictionary): return s.open and s.lock == 0 and s.motion.is_empty()))
		h.check("charge retained without redelivery",h.expected.charge,m.scripts.snapshot().facts.get(SPELL))
		h.check("no trap replay",h.expected.vitals,_pools(c))
		h.check("no active dispatch",true,m.scripts.settled())
		h.check("story flag restored once",h.case_mode == "rdb-mod-play",c.dungeon_flags.read(m.scope(),42).value)
		if h.case_mode == "rdb-mod-play":
			var ready: bool = await course._reach(h,m._targets[SWITCH])
			h.check("restored switch reachable",true,ready)
			if not ready: return
			await Interact.new()._click_entrance(h)
			await h.frames(3)
			h.check("saved flag suppresses repeat question",true,h.shell.windows.top().is_empty() and m.scripts.settled())
			h.check("gated chain stays open",true,doors.all(func(s: Dictionary): return s.open and s.motion.is_empty()))
		if h.expected.get("moved_flat",false):
			_check_endpoint(h,m)
		return
	h.check("no initial story progress",false,c.dungeon_flags.read(m.scope(),42).value)
	h.check("no unauthorised flag",false,c.dungeon_flags.set_from_action(m,m.program[SWITCH]).ok)
	h.check("unrequested portal rejected",false,m.scripts.trigger(GATE,"direct").ok)
	h.check("unrequested trap rejected",false,m.scripts.trigger(HURT,"on").ok)
	h.check("unrequested spell rejected",false,c.casting.dungeon_spell(m,m.program[SPELL],1).ok)
	if h.case_mode == "rdb-play":
		await _moving_flat(h,m,course)
		if not h.result().ok: return
	await exercise_gate(h,m,false)
	if not h.result().ok: return
	var control: Dictionary = m._targets[SWITCH]
	h.check("linked control initially closed",true,doors.any(func(s: Dictionary): return not s.open))
	var reached: bool = await course._reach(h,control)
	h.observations.control_reach = h.observations.get("reach",{})
	h.check("flat control in reach",true,reached)
	if reached:
		if h.rendered: await h.capture(h.host,"switch")
		h.observations.switch = await Interact.new()._click_entrance(h)
		if h.case_mode == "rdb-mod-play":
			if not await _answer(h,m,"two"): return
			h.check("wrong answer does not operate locks",true,doors.all(func(s: Dictionary): return not s.open and s.motion.is_empty()))
			h.observations.retry = await Interact.new()._click_entrance(h)
			if not await _answer(h,m,"OnE"): return
		for i in 120:
			if doors.all(func(s: Dictionary): return s.open): break
			await h.frames(1)
		h.check("activated six linked locks and doors",true,doors.all(func(s: Dictionary): return s.open and s.lock == 0 and s.body.collision_layer == 0))
		if h.rendered: await h.capture(h.host,"open")
	if not c.snapshot().ready: return
	h.observations.trigger_samples = []
	m.scripts.observer = func(sample: Dictionary):
		if h.observations.trigger_samples.size() < 16: h.observations.trigger_samples.append(sample)
	for key: String in [HURT,DRAIN,SPELL]:
		if not c.snapshot().ready: break
		await _walk(h,m,key)
	m.scripts.observer = Callable()
	if not h.result().ok: return
	var map: Dictionary = c.automap.memory.state.duplicate(true)
	var route: Dictionary = map.maps.values().filter(func(v: Dictionary): return not v.routes.is_empty()).front().routes.values()[0]
	var checked: Dictionary = c.automap.save_validate(map)
	h.observations.map_route = {"current":checked,"route":route.duplicate(true)}
	h.check("current map route",true,checked.ok)
	route.destination.anchor[0] += 1
	h.check("forged route rejected",false,c.automap.save_validate(map).ok)
	var saved: Dictionary = m.snapshot()
	h.check("no receipts",true,m.scripts.settled() and not saved.actions.has("dispatch"))
	var forged: Dictionary = saved.duplicate(true)
	forged.actions.facts[SPELL] = 22
	h.check("invalid cooldown refused",false,m.assembly.mechanism_native_owner().save_validate(forged).ok)
	h.expected.charge = m.scripts.snapshot().facts[SPELL]
	h.expected.vitals = _pools(c)
	await h._save("rdb-continue")

func _moving_flat(h, m: Node, course: RefCounted) -> void:
	var flat: Dictionary = m._targets[MOVING_FLAT]
	var reached: bool = await course._reach(h,flat)
	h.check("moving flat in reach",true,reached)
	if not reached: return
	if h.rendered: await h.capture(h.host,"chain-start")
	var click := await Interact.new()._click_entrance(h)
	h.check("capture waits for moving flat",false,m.scripts.settled())
	for i in 300:
		if m.scripts.settled() and m.chains.is_empty(): break
		await h.frames(1)
	h.observations.moving_flat = {"click":click,"state":m.scripts.snapshot(),"chains":m.chains.duplicate(true),
		"obstruction":m.motion_provider.obstruction.duplicate(true)}
	_check_endpoint(h,m)
	if h.rendered: await h.capture(h.host,"chain-end")
	h.expected.moved_flat = true

func _check_endpoint(h, m: Node) -> void:
	var flat: Dictionary = m.scripts._flats[MOVING_FLAT]
	var linked: Dictionary = m._states[m.program[MOVING_FLAT].link]
	var displacement: Vector3 = flat.area.position-flat.start
	h.check("source moves 0.8 metres",true,displacement.is_equal_approx(Vector3.UP*0.8))
	var visible_travel := Vector3.ZERO
	if is_instance_valid(flat.sprite):
		visible_travel = flat.sprite.position-flat.sprite_start
	elif not flat.billboard.is_empty():
		var image: Dictionary = flat.billboard.view.projection(flat.billboard.id)
		if image.ok: visible_travel = image.anchor-flat.billboard.anchor
	h.observations.control_art = {"offset":visible_travel,"batched_profile":not flat.billboard.is_empty()}
	h.check("control art follows the target",true,visible_travel.is_equal_approx(displacement))
	h.check("linked rotation completed",true,linked.open and linked.motion.is_empty() and m.chains.is_empty())
	h.check("flat endpoint retained",1,m.scripts.snapshot().facts.get(MOVING_FLAT))

func _strike(h, m: Node, course: RefCounted, doors: Array) -> void:
	var control: Dictionary = m._targets[SWITCH]
	var reached: bool = await course._reach(h,control)
	h.check("strike control in reach",true,reached)
	h.check("no forged weapon strike",false,m.scripts.trigger(SWITCH,"attack",{"target":control.id}).ok)
	if not reached: return
	if not h.core.player_combat._drawn:
		await Interact.new()._press(h,KEY_X)
		await h.frames(120)
	var hits := []
	var receive := func(event: Dictionary):
		if hits.size() < 2: hits.append([event.target,event.outcome.get("kind")])
	h.core.physical.environment_struck.connect(receive)
	h.aim(control.node.global_transform*control.centre)
	await h.frames(3)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_RIGHT
		event.pressed = down
		event.position = h.host.get_viewport().get_visible_rect().get_center()
		h.host.get_viewport().push_input(event)
		await h.frames(2)
		if down:
			var gesture := InputEventMouseMotion.new()
			gesture.relative = Vector2(100,0)
			gesture.position = event.position
			h.host.get_viewport().push_input(gesture)
			await h.frames(2)
	for i in 210:
		await h.frames(1)
		if doors.all(func(s: Dictionary): return s.open) and h.core.player_combat._active.is_empty(): break
	h.core.physical.environment_struck.disconnect(receive)
	h.observations.strike = {"events":hits,"input":h.shell.player_combat_input.last_result,"combat":h.core.player_combat.projection()}
	h.check("single COMBAT activation",[[control.id,"handled"]],hits)
	h.check("strike opened six linked doors",true,doors.all(func(s: Dictionary): return s.open and s.lock == 0))
	h.check("no retained strike receipt",true,h.core.physical._environment_pending.is_empty())
	if h.rendered: await h.capture(h.host,"strike")

func _map(h, m: Node) -> void:
	var owner: RefCounted = h.core.automap
	var routes: Dictionary = owner.memory.current().routes
	if routes.size() != 1: return
	var route: Dictionary = routes.values()[0]
	h.observations.disclosed_on_landing = owner.memory.routes(m.route_bindings).size()
	# Isolate the knowledge boundary from camera visibility in the approach
	# fixture. Reveal both support segments through the map owner.
	owner._discover(route.source.segment,m.program[GATE].origin)
	owner._discover(route.destination.segment,m.program[GATE].destination.origin)
	await Interact.new()._press(h,KEY_V)
	await h.frames(5)
	var view: Control = h.shell.automap_view
	h.check("map on arrival",true,view.active())
	if not view.active(): return
	h.check("visible learned pair",1,view.model.get("routes",[]).size())
	await h.capture(h.host,"learned")
	if not view.model.get("routes",[]).is_empty():
		var points: Array = view.model.routes[0].points
		var start: Vector3 = view.center
		var event := InputEventMouseButton.new()
		event.pressed = true
		event.button_index = MOUSE_BUTTON_LEFT
		event.double_click = true
		event.position = preload("res://tests/automap_marker_input.gd").pixel(view,route.authored_route+":1")
		view.map_input(event,view._map)
		h.check("double click starts portal pan",true,not view._portal_pan.is_empty())
		for i in 165:
			if view._portal_pan.is_empty(): break
			await h.frames(1)
		h.check("camera follows connection",true,view.center.distance_to(start+points[0]-points[1]) < 0.01)
		await h.capture(h.host,"paired")
	await Interact.new()._press(h,KEY_ESCAPE)
	h.check("map dismissed",false,view.active())

func _answer(h, m: Node, answer: String) -> bool:
	await h.frames(3)
	var prompt: Control = h.shell.dungeon_message
	h.check("question pending "+answer,true,is_instance_valid(prompt) and h.shell.windows.top().get("window") == "prompt")
	if not is_instance_valid(prompt): return false
	h.check("blocks simulation and capture "+answer,true,not h.core.gates.simulation() and not m.save_status().ok)
	h.check("HUD hidden behind question "+answer,false,h.shell.gameplay_hud.visible)
	h.check("focused classic text box "+answer,true,prompt.field.has_focus() and prompt.field.max_length == 20)
	for i in answer.length():
		for down: bool in [true,false]:
			var character := InputEventKey.new()
			character.keycode = answer.to_upper().unicode_at(i)
			character.physical_keycode = character.keycode
			character.pressed = down
			character.unicode = answer.unicode_at(i)
			h.host.get_viewport().push_input(character)
			await h.frames(1)
	await h.frames(3)
	h.check("draft updated "+answer,answer,h.shell.windows.top().data.get("draft"))
	if h.rendered: await h.capture(h.host,"riddle-"+answer)
	await Interact.new()._press(h,KEY_ENTER)
	await h.frames(3)
	h.check("question resolved "+answer,true,h.shell.windows.top().is_empty() and h.core.gates.simulation())
	h.check("only correct answer sets flag "+answer,answer == "OnE",h.core.dungeon_flags.read(m.scope(),42).value)
	h.check("stale answer rejected "+answer,false,m.scripts._respond({"prompt":"expired","response":"submit","text":"one"}).ok)
	return h.result().ok

func _portal(h, gate: Dictionary) -> bool:
	var space: PhysicsDirectSpaceState3D = gate.node.get_world_3d().direct_space_state
	var center: Vector3 = gate.node.global_position
	var attempts := []
	h.observations.portal = {"center":center,"attempts":attempts}
	for distance: float in [1.8,1.0,2.2]:
		for d: Vector3 in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
			var p := center+d*distance
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*5.0,1))
			var row := {"probe":p,"ground":floor_hit.get("position")}
			attempts.append(row)
			if floor_hit.is_empty() or floor_hit.normal.y < 0.8: continue
			var point: Vector3 = floor_hit.position+Vector3.UP*0.92
			var reached: bool = await h._approach(false,point)
			row.position = h.shell.placement.snapshot().position
			if not reached: continue
			h.aim(center)
			await h.frames(3)
			var t: Dictionary = h.core.interactions.target()
			row.ray = t.get("target",{}).get("id",t.get("kind"))
			if t.ok and row.ray == gate.id: return true
	return false

func _pools(c: RefCounted) -> Dictionary:
	return c.actors.vital_projection(c.snapshot().session,c.player_actor).get("current",{})

func _walk(h, m: Node, key: String) -> void:
	var c: RefCounted = h.core
	var s: Dictionary = m._targets[key]
	var at: Vector3 = s.node.global_transform*s.centre
	var space: PhysicsDirectSpaceState3D = s.node.get_world_3d().direct_space_state
	var row := {"at":at,"approach":[]}
	h.observations[key] = row
	var found := false
	for offset: Vector3 in [Vector3.ZERO,Vector3.FORWARD*0.4,Vector3.LEFT*0.4,Vector3.RIGHT*0.4,Vector3.BACK*0.4]:
		var from := at+offset+Vector3.UP*0.65
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+Vector3.DOWN*3,1))
		if hit.is_empty(): continue
		var point: Vector3 = hit.position+Vector3.UP*0.92
		row.approach.append({"at":point,"key":m.key_for(hit.collider)})
		if key != SPELL and m.key_for(hit.collider) != key: continue
		if await h._approach(false,point):
			found = true
			break
	h.check("real approach "+key,true,found)
	if not found: return
	var before := _pools(c)
	var cues := []
	var capture := func(cue: Dictionary):
		if cue.caster.begins_with("trap-") and cues.size() < 4:
			cues.append({"event":cue.kind,"mode":cue.mode,"position":cue.point,"pending":c.casting.dungeon_pending()})
	var missile: bool = key == SPELL and h.case_mode == "rdb-mod-play"
	if missile: c.casting.presentation_cue.connect(capture)
	row.before = before
	row.start = c.placement.frame_position()
	var idle := h.observations.trigger_samples.size() as int
	await h.frames(4)
	h.check("idle contact queries "+key,idle,h.observations.trigger_samples.size())
	h.key(KEY_W,true)
	for i in 8:
		await h.frames(1)
		if not m.scripts.snapshot().delay.is_empty() or not c.snapshot().ready: break
	h.key(KEY_W,false)
	await h.frames(2)
	if missile:
		for i in 120:
			if not c.casting.dungeon_pending(): break
			await h.frames(1)
		c.casting.presentation_cue.disconnect(capture)
		row.cues = cues
	var after := _pools(c)
	row.after = after
	row.end = c.placement.frame_position()
	row.runtime = m.scripts.snapshot()
	if missile:
		h.check("one real missile and impact",["release","impact"],cues.map(func(v: Dictionary): return v.event))
		h.check("spell owner settles flight",true,not c.casting.dungeon_pending() and not cues.is_empty() and cues[0].pending and cues[0].mode == "projectile")
		h.check("no player payment",before.magicka,after.magicka)
		h.check("single spell charge",21,row.runtime.facts.get(SPELL))
	elif key == SPELL:
		row.conditions = preload("res://scripts/magic/traversal.gd").capabilities(c.timed_effects,c.player_actor)
		h.check("classic Levitate trigger",true,row.conditions.levitation and row.runtime.facts.has(SPELL))
	elif key == HURT: h.check("health removed once",int(before.health)-(7 if h.case_mode == "rdb-mod-play" else 2),after.get("health"))
	else: h.check("magicka drained once",maxi(0,int(before.magicka)-3),after.get("magicka"))


func exercise_gate(h, m: Node, natural: bool) -> void:
	var c: RefCounted = h.core
	var visit: String = m.visit()
	var gate: Dictionary = m._targets[GATE]
	var reached: bool = await _portal(h,gate)
	h.check("teleporter in reach",true,reached)
	if reached:
		var destination: Vector3 = m.program[GATE].destination.origin
		var before: Vector3 = c.placement.frame_position()
		var space: PhysicsDirectSpaceState3D = gate.node.get_world_3d().direct_space_state
		var probe := []
		for side: Vector3 in [Vector3.DOWN,Vector3.UP,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(destination,destination+side*3.0,1))
			probe.append(hit.get("position"))
		h.observations.destination_rays = probe
		# Block the exact exit. An adjacent clear cell must never be
		# substituted and no route should be learned on failure.
		var obstruction := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1,1,1)
		obstruction.add_child(shape)
		gate.node.get_parent().add_child(obstruction)
		obstruction.global_position = destination+c.world.spatial.translation
		await h.frames(3)
		h.observations.blocked = await Interact.new()._click_entrance(h)
		h.check("occupied exit preserves source",true,before.distance_to(c.placement.frame_position()) < 0.05)
		h.check("blocked exit discloses nothing",0,c.automap.memory.current().routes.size())
		obstruction.free()
		await h.frames(3)
		if not h.result().ok: return
		if h.rendered: await h.capture(h.host,"teleporter")
		var click := await Interact.new()._click_entrance(h)
		var after: Vector3 = c.placement.frame_position()
		h.observations.teleport = {"click":click,"start":before,"end":after,"destination":destination}
		h.check("actual teleport",true,after.distance_to(destination) < 1.0 and before.distance_to(after) > 20.0)
		h.check("teleport retains visit",visit,m.visit())
		h.check("learned one directed connection",1,c.automap.memory.current().routes.size())
		h.key(KEY_W,true)
		await h.frames(3)
		h.key(KEY_W,false)
		h.check("short landing hold",true,m.scripts.landing_hold() and after.distance_to(c.placement.frame_position()) < 0.05)
		for i in 120:
			if not m.scripts.landing_hold(): break
			await h.frames(1)
		h.check("landing hold released",false,m.scripts.landing_hold())
		if h.rendered:
			await h.capture(h.host,"landing")
			if not natural: await _map(h,m)
			if not h.result().ok: return

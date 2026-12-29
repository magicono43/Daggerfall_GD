extends RefCounted
const Contact = preload("res://scripts/combat/player_contacts.gd")
const Profile = preload("res://scripts/data/player_contact_profile.gd")
var h: RefCounted
var scene: Node3D
var selector: RefCounted
var p := {}
var aim := {}
var o := Vector3.ZERO

static func content(baseline: Dictionary) -> void:
	var c: Dictionary = baseline.entries[0].value.contact
	for id in ["cap-two","sweep","prestop","poststop","cursor"]:
		c.profiles[id] = c.profiles.stock.duplicate(true)
	c.profiles["cap-two"].cap = 2
	c.profiles.cursor.aim = "cursor"
	c.profiles.sweep.geometry = "discrete-sweep"
	c.profiles.sweep.samples = [{"frame":0,"yaw":0,"pitch":0},{"frame":2,"yaw":-30,"pitch":0}]
	for id in ["prestop","poststop"]:
		c.profiles[id].geometry = "discrete-sweep"; c.profiles[id].wall_stop = true
	c.profiles.prestop.samples = [{"frame":-1,"yaw":0,"pitch":0},{"frame":0,"yaw":0,"pitch":0}]
	c.profiles.poststop.samples = [{"frame":0,"yaw":0,"pitch":0},{"frame":1,"yaw":-45,"pitch":0}]
	for source in baseline.entries[0].value.practice_policy.source_skills:
		c.mappings[source] = {"right":"cap-two","down-right":"sweep","down-left":"prestop","down":"poststop","left":"cursor"}

static func owner_content(cases: RefCounted, root: String) -> void:
	var layout = preload("res://scripts/data/layout_inputs.gd")
	var ground := {"header":"00".repeat(8),"tiles":"00".repeat(256),"scenery":"ff".repeat(256)}
	var block: Dictionary = layout.value("block",{"mode":"authored","format":"RMB","records":[],"structure":{"ground":ground,"automap":"00".repeat(4096),"buildings":[],"misc":[]}})
	var definition: Dictionary = layout.value("layout",{"mode":"authored","location":"packs/classic#place-00001","placements":[{"id":"course","context":"exterior","block":"packs/player.course#ground","transform":preload("res://scripts/data/layout_formats.gd").transform([0,0,0],[0,0,0])}]})
	cases.write(root.path_join("contact-layout.json"),JSON.stringify({"domain":layout.DOMAIN,"path":"packs/player.course","operation":"add","entries":[{"id":"ground","value":block},{"id":"course","value":definition}]}))
	cases.write(root.path_join("contact-slot.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":[{"id":"contact-slot","value":{"schema":"npc-archetypes-v1","kind":"slot","layout":"packs/player.course#course","placement":"course","record":"@ground","archetypes":["course-monster"],"poses":[{"sole":[0,0,-1.5],"forward":[0,0,1]}],"required":true,"provenance":{"source":"one real owner binding qualification; controlled LOC"}}}]}))

func prepare(cases: RefCounted, shell: Control) -> void:
	h = cases
	scene = preload("res://tests/player_contact_course.gd").new()
	shell.add_child(scene); scene.build(); scene.reset()
	h.contact_course = scene
	var body: Node3D = h.shell_owner.placement
	body.assembly = scene
	var door := {"position":Vector3(0,0,1),"normal":Vector3.FORWARD,"points":[Vector3(-2,0,1),Vector3(2,3,1)]}
	scene.candidate = {"route_intent_bound":true,"ticket":{"request":{"core_ticket":h.core.ticket(),"layout":"packs/player.course#course","content_ticket":h.core.actors.definitions.content_ticket()}},"route":"contact-course","handoff_id":"contact-course-entry","activation_session":h.scope,"frame":"dungeon-geometry-metres-v1","position":Vector3.ZERO,"forward":Vector3.FORWARD,"pose_kind":"controlled-contact-sole","desired_context":{"doorway_side":"interior","space":"contact-course"},"entrance":door,"exit":door,"return":{},"marker":{},"placement_policy":body.baseline_policy()}
	await sync(shell)
	var checked: Dictionary = body.validate(scene.candidate,preload("res://tests/placement_cases.gd").new().physical())
	h.check("contact real MOVE placement validates","exact",checked.kind)
	var placed: Dictionary = body.commit(scene.candidate,checked,func(v: Dictionary): return {"ok":true,"handoff_id":v.handoff_id})
	h.check("contact real MOVE placement commits",true,placed.get("placement_committed",false))
	h.shell_owner.view.place_origin(body.ground_context(h.scope).position+Vector3.UP*0.6)
	h.contact_world = preload("res://tests/player_contact_course.gd").World.new(h.core,h.shell_owner.view,body,scene)
	h.contact_world.scene = scene
	selector = Contact.new(); selector.bind(h.scope,h.contact_world)

func sync(shell: Control) -> void:
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
func refresh_aim() -> void:
	aim = selector.capture("player",p); o = aim.origin
func acquire() -> Dictionary: return selector.acquire(aim,p)
func ids(value: Dictionary) -> Array:
	# A technical query failure must never satisfy an expected empty contact list.
	if value.get("ok") != true: return ["query-failed:"+str(value.get("kind","invalid-result"))]
	return value.get("initial",[]).map(func(c: Dictionary): return c.actor)
func check(name: String, expected: Variant, actual: Variant) -> void: h.check("contact "+name,expected,actual)
func reset(shell: Control) -> void:
	scene.reset(); h.controlled.contact_callback = Callable(); h.controlled.marker_callback = Callable(); h.controlled.contact_failure = false
	h.shell_owner.view.place_facing(h.scope,{"version":1,"yaw":0.0,"pitch":0.0})
	h.shell_owner.view.cosmetic_offset = Vector3.ZERO
	p = h.combat.profile().value.contact.profiles.stock.duplicate(true)
	refresh_aim(); await sync(shell)
func swing(direction := "up", ns := 1000000000) -> Dictionary:
	h.finish_attack(); var admitted: Dictionary = h.combat.admit(direction)
	if not admitted.ok: return admitted
	return h.update(ns)

func run(cases: RefCounted, shell: Control) -> void:
	h = cases
	await boundaries(shell)
	await remaining_contacts(shell)

func boundaries(shell: Control) -> void:
	await reset(shell)
	check("stock native scale",[2.25,0.5,0.375],[p.reach,p.horizontal_radius,p.vertical_radius])
	check("forward exact reach conservative",false,Contact.inside(o+Vector3.FORWARD*2.25,o,Vector3.FORWARD,p))
	check("forward inner reach",true,Contact.inside(o+Vector3.FORWARD*2.24999,o,Vector3.FORWARD,p))
	check("radius cannot extend reach",false,Contact.inside(o+Vector3(0.1,0,-2.251),o,Vector3.FORWARD,p))
	check("exact radius conservative",false,Contact.inside(o+Vector3(0.5,0,-1),o,Vector3.FORWARD,p))
	check("inner radius",true,Contact.inside(o+Vector3(0.49999,0,-1),o,Vector3.FORWARD,p))
	check("rear plane excluded",false,Contact.inside(o+Vector3(0,0,0.001),o,Vector3.FORWARD,p))
	# Independently measured native capsules straddle both exact outer surfaces.
	# Their physics bodies are real; all contacts still take the native thin ray.
	scene.add_target("reach-exact",o+Vector3(0,0,-2.55),0.3)
	scene.add_target("reach-inner",o+Vector3(0,0,-2.54999),0.3)
	scene.add_target("reach-outer",o+Vector3(0,0,-2.55001),0.3)
	scene.add_target("radius-exact",o+Vector3(0.8,0,-1),0.3)
	scene.add_target("radius-inner",o+Vector3(0.79999,0,-1),0.3)
	scene.add_target("radius-outer",o+Vector3(0.80001,0,-1),0.3)
	await sync(shell)
	check("native exact and neighboring boundaries",["radius-inner","reach-inner"],ids(acquire()))

func remaining_contacts(shell: Control) -> void:
	await reset(shell)
	scene.add_target("far",o+Vector3(0,0,-2.3),0.3)
	scene.add_target("near",o+Vector3(0,0,-1),0.3)
	scene.add_target("near",o+Vector3(0.05,0,-1),0.3,1.8,"enemy","extra")
	await sync(shell)
	check("surface reach not centre",["near","far"],ids(acquire()))
	check("component identity detached",true,acquire().initial[0].component in ["body","extra"])
	scene.reverse_roster = true
	check("roster order independent",["near","far"],ids(acquire()))
	scene.actors.near.living = false
	check("living filter",["far"],ids(acquire()))
	scene.actors.near.living = true
	scene.actors.near.eligible = false
	check("ineligible actor needs no retired collider",["far"],ids(acquire()))
	scene.actors.near.eligible = true
	await reset(shell)
	scene.add_target("overlap",o+Vector3(0,0,-0.1)); scene.add_target("rear",o+Vector3(0,0,0.5),0.2)
	await sync(shell)
	check("native close overlap without rear",["overlap"],ids(acquire()))
	await reset(shell)
	scene.add_target("large",o+Vector3(0.6,0,-1.6),0.8,2.0)
	await sync(shell)
	check("large collider edge exposure",["large"],ids(acquire()))
	await reset(shell)
	var sphere := SphereShape3D.new(); sphere.radius = 0.31
	scene.primitive_target("sphere",o+Vector3(0,0,-2.55),sphere)
	var box := BoxShape3D.new(); box.size = Vector3(1.0,1.0,0.6)
	scene.primitive_target("box",o+Vector3(0.5,0,-1.3),box)
	await sync(shell)
	check("native box and sphere surface contacts",["box","sphere"],ids(acquire()))
	var invalid_component: Dictionary = scene.actors.box.bodies[0]
	var cylinder := CylinderShape3D.new()
	invalid_component.shape = cylinder
	check("unsupported native primitive explicit failure","unsupported_combat_collider",acquire().get("kind"))
	await reset(shell)
	scene.add_target("gap",o+Vector3(0,0,-1.8),0.4)
	scene.add_surface("centre-bar",o+Vector3(0,0,-0.8),Vector3(0.07,3,0.1))
	await sync(shell)
	var gap := acquire()
	check("blocked centre real gap qualifies",["gap"],ids(gap))
	check("gap contact is off centre",true,not gap.initial.is_empty() and absf(gap.initial[0].point.x) > 0.07)
	scene.add_surface("wall",o+Vector3(0,0,-0.7),Vector3(3,3,0.08))
	await sync(shell)
	check("thin solid wall rejects all contacts",[],ids(acquire()))
	check("blocked enemy permits deliberate central","wall",acquire().central.get("target"))
	await reset(shell)
	scene.add_target("door-enemy",o+Vector3(0,0,-1.8))
	var door: StaticBody3D = scene.add_surface("door",o+Vector3(0,0,-0.8),Vector3(2,3,0.1),"door")
	await sync(shell)
	check("closed solid door blocks",[],ids(acquire()))
	for state in ["open","moving"]:
		scene.surfaces[door.get_instance_id()].state = state
		check(state+" targetable door nonblocking",["door-enemy"],ids(acquire()))
	var door_profile := p.duplicate(true); door_profile.blocking.open = true
	scene.surfaces[door.get_instance_id()].state = "open"
	check("authored door blocking",false,selector.contact("door-enemy",aim,door_profile).found)
	scene.surfaces[door.get_instance_id()].kind = "decorative"
	check("decorative collision explicitly ignored",["door-enemy"],ids(acquire()))
	scene.surfaces[door.get_instance_id()].kind = "trigger"
	check("trigger collision explicitly ignored",["door-enemy"],ids(acquire()))
	await reset(shell)
	scene.add_target("tie-b",o+Vector3(0,0,-1.5)); scene.add_target("tie-a",o+Vector3(0,0,-1.5))
	await sync(shell)
	check("stable exact tie",["tie-a","tie-b"],ids(acquire()))
	await reset(shell)
	for index in 70: scene.add_target("actor-%03d" % index,o+Vector3(0,0,-1.6))
	await sync(shell)
	check("uncapped exceeds physics default buffer",70,acquire().initial.size())
	var capped := p.duplicate(true); capped.cap = 2
	check("explicit authored cap",2,selector.acquire(aim,capped).initial.size())
	scene.overflow = true
	check("technical overflow explicit failure","contact_roster_overflow",acquire().get("kind"))
	scene.overflow = false
	await reset(shell)
	scene.add_target("civilian",o+Vector3(0,0,-1.2),0.3,1.8,"civilian")
	scene.add_surface("mechanism",o+Vector3(0,0,-2),Vector3(0.2,0.3,0.1),"trigger")
	await sync(shell)
	check("civilian excluded from default cleave","central",acquire().purpose)
	check("nearest central civilian wins","civilian",acquire().central.target)
	var civilian_profile := p.duplicate(true); civilian_profile.eligibility.append("civilian")
	check("authored civilian cleave eligibility",["civilian"],ids(selector.acquire(aim,civilian_profile)))
	scene.add_surface("near-blocker",o+Vector3(0,0,-0.6),Vector3(0.2,2,0.1))
	await sync(shell)
	check("nearest central blocker wins","near-blocker",acquire().central.target)
	await lifecycle(shell)
	await profiles(shell)
	await real_owner(shell)
	await cost(shell)
	await reset(shell)

func real_owner(shell: Control) -> void:
	await reset(shell)
	var physical: Node3D = h.core.enemies.placement
	var original_assembly: Node = physical.assembly
	physical.assembly = scene
	var made: Dictionary = h.core.enemies.request(h.controlled,{"session":h.scope,"operation":"contact-real-enemy","context":"contact","slot":"contact-slot","archetype":"course-monster","layout_ticket":scene.candidate.ticket})
	check("real NPC CHAR MOVE construction",true,made.ok)
	if made.ok:
		await sync(shell)
		var stock := preload("res://scripts/combat/player_contact_world.gd").new(h.core,h.shell_owner.view,h.shell_owner.placement,scene)
		var selected := Contact.new(); selected.bind(h.scope,stock)
		var captured: Dictionary = selected.capture("player",p)
		var before: Dictionary = h.core.actors.projection(h.scope,made.actor)
		var value: Dictionary = selected.acquire(captured,p)
		check("real owner collider stable identity",[made.actor],ids(value))
		check("real native collider component binding","body",value.initial[0].component if not value.get("initial",[]).is_empty() else "missing")
		check("real target acquisition no CHAR effects",before,h.core.actors.projection(h.scope,made.actor))
		h.core.enemies.cancel(h.controlled,h.scope,"contact-real-enemy")
		check("real owner removal updates collider index",[],ids(selected.acquire(captured,p)))
		selected.retire()
	physical.assembly = original_assembly

func dispose() -> void:
	if selector != null: selector.retire()
	h = null

func retirement_checks(cases: RefCounted, capture_data: Dictionary) -> void:
	h = cases
	h.timing_override.invalid = false
	h.controlled.timing_only_contract = true
	h.controlled.marker_callback = Callable(); h.controlled.contact_callback = Callable()
	var scopes: Array = []; var operations: Array = []; var cycles: Array = []
	for index in 2:
		h.core.gates.release(h.clock_hold,"player-course"); h.clock_hold = 0
		var started: Dictionary = h.core.request({"id":"contact-retirement-"+str(index),"mode":"new","origin":""})
		h.scope = h.core.snapshot().session
		var fresh: Dictionary = h.core.actors.fresh(h.scope,h.core.ticket(),capture_data,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[])
		var services: Array = h.controlled.bindings()
		var ready: bool = h.core.complete_baseline(h.core.ticket(),{"ok":true,"services":services}) and h.core.snapshot().ready
		if started.get("kind") != "pending" or not fresh.ok or not ready:
			check("legacy timing service scope cycles",true,false); return
		h.storage.player = h.item_owner.collections.execute(h.controlled,h.request().merged({"action":"create","name":"inventory"})).collection.id
		var ready_request: Dictionary = h.combat.request_ready()
		h.controlled.marker_failure = false
		var first_admission: Dictionary = h.combat.admit("up")
		if not h.observations.has("retirement_setup"): h.observations.retirement_setup = []
		h.observations.retirement_setup.append({"ready":ready_request,"admission":first_admission,"readiness":h.combat.readiness(),"input":h.core.gates.gameplay_input(),"window":h.shell_owner.windows.top()})
		h.update(1000000000); h.finish_attack()
		var legacy_ack: bool = h.attack().get("outcome",{}).get("kind") == "timing-only"
		var admitted: Dictionary = h.combat.admit("up")
		h.controlled.marker_failure = true
		var issued: Dictionary = h.update(1000000000)
		var pending: Dictionary = h.attack().get("pending",{})
		scopes.append(h.scope); operations.append(h.attack().get("id",""))
		h.core.gates.release(h.clock_hold,"player-course"); h.clock_hold = 0
		h.core.request({"id":"return-contact-retirement-"+str(index),"mode":"return","origin":h.scope}); h.core.confirm(h.core.ticket(),true)
		cycles.append([legacy_ack,admitted.ok,not issued.ok,not pending.is_empty(),h.core.snapshot().session.is_empty()])
	check("legacy timing service scope cycles",[[true,true,true,true,true],[true,true,true,true,true]],cycles)
	var retained: Array = []
	for request: Dictionary in h.combat.retired_obligations.values():
		if request.get("session") in scopes: retained.append(request.session)
	retained.sort(); scopes.sort()
	check("retirement preserves scoped pending identities",[true,scopes],[operations[0] == operations[1],retained])
	h.controlled.marker_failure = false
	h.controlled.timing_only_contract = false

func lifecycle(shell: Control) -> void:
	await reset(shell)
	scene.add_target("ahead",o+Vector3(0,0,-1.5)); scene.add_target("turned",o+Vector3(1.5,0,0))
	await sync(shell)
	h.finish_attack(); h.combat.admit("up")
	h.shell_owner.view.place_facing(h.scope,{"version":1,"yaw":90.0,"pitch":0.0})
	check("commitment observes current turn",true,h.update(1000000000).ok)
	check("admission did not lock target",["turned"],ids(h.attack().contacts))
	check("commitment captures physical position",h.shell_owner.placement.ground_context(h.scope).position,h.attack().aim.position)
	await reset(shell)
	h.finish_attack(); h.combat.admit("up")
	var original_origin := o
	var body: Node3D = h.shell_owner.placement
	var moved: Dictionary = body.rebase_air(h.shell_owner.ground,h.scope,Vector3(3,0,0))
	h.shell_owner.view.place_origin(original_origin+Vector3(3,0,0)); refresh_aim()
	scene.add_target("current-position",o+Vector3(0,0,-1.5))
	await sync(shell)
	check("commitment observes current MOVE position",true,moved.ok and h.update(1000000000).ok and ids(h.attack().contacts) == ["current-position"])
	check("commitment carries coordinate serial",body.ground_context(h.scope).serial,h.attack().aim.context.serial)
	h.finish_attack(); body.rebase_air(h.shell_owner.ground,h.scope,Vector3(-3,0,0)); h.shell_owner.view.place_origin(original_origin)
	await reset(shell)
	scene.add_target("ahead",o+Vector3(0,0,-1.5)); scene.add_target("cursor-side",o+Vector3(1.5,0,0))
	h.shell_owner.view.cursor_mode = true; h.shell_owner.view.cursor = Vector2(0,0)
	h.shell_owner.view.place_origin(o,Vector3(0.2,0.1,0.0))
	await sync(shell)
	check("cursor mode swing succeeds",true,swing().ok)
	check("cursor mode remains camera forward",["ahead"],ids(h.attack().contacts))
	check("cosmetic offset excluded",true,h.attack().aim.origin.distance_to(o) < 0.00001)
	h.shell_owner.view.cursor_mode = false; h.shell_owner.view.place_origin(o)
	await reset(shell)
	h.shell_owner.view.place_facing(h.scope,{"version":1,"yaw":0.0,"pitch":-45.0}); refresh_aim()
	scene.add_target("above",o+aim.forward*1.5,0.2,0.4)
	await sync(shell)
	check("vertical resolved aim",true,swing().ok and ids(h.attack().contacts) == ["above"])
	await reset(shell)
	for index in 5: scene.add_target("ordered-"+str(index),o+Vector3(0,0,-0.8-float(index)*0.3),0.15,0.5)
	await sync(shell)
	var initial_draws: int = h.combat_draws()
	h.controlled.contact_callback = func(r: Dictionary):
		if r.index != 0: return
		scene.actors["ordered-1"].living = false
		scene.actors.erase("ordered-2")
		scene.actors["ordered-3"].bodies[0].body.position += Vector3(5,0,0)
		scene.add_target("newcomer",o+Vector3(0,0,-1.1),0.15,0.5)
		h.shell_owner.view.place_facing(h.scope,{"version":1,"yaw":90.0,"pitch":0.0})
	check("ordered lifecycle completes",true,swing().ok)
	var work: Dictionary = h.attack().contacts
	check("initial order retained",["ordered-0","ordered-1","ordered-2","ordered-3","ordered-4"],ids(work))
	check("same-frame actor mutations revalidated",["acknowledged","skipped","skipped","skipped","acknowledged"],work.completed.map(func(c: Dictionary): return c.status))
	check("no newcomer target handoff",false,work.completed.any(func(c: Dictionary): return c.target == "newcomer"))
	check("later turn cannot recapture aim",true,h.attack().aim.forward.dot(Vector3.FORWARD) > 0.9999)
	check("acquisition and handoff draw no RNG",initial_draws,h.combat_draws())
	await reset(shell)
	scene.add_target("first",o+Vector3(0,0,-0.8),0.15,0.5); scene.add_target("second",o+Vector3(0,0,-1.8),0.15,0.5)
	var d: StaticBody3D = scene.add_surface("mutation-door",o+Vector3(0,0,-1.2),Vector3(2,2,0.1),"door","open")
	await sync(shell)
	h.controlled.contact_callback = func(r: Dictionary):
		if r.index == 0: scene.surfaces[d.get_instance_id()].state = "closed"
	check("door mutation lifecycle",true,swing().ok)
	check("same-frame closing door skips later",["acknowledged","skipped"],h.attack().contacts.completed.map(func(c: Dictionary): return c.status))
	check("enemy-first never falls back","enemy",h.attack().contacts.purpose)
	await reset(shell)
	scene.add_target("geometry-first",o+Vector3(0,0,-0.8),0.15,0.5); scene.add_target("geometry-second",o+Vector3(0,0,-1.8),0.15,0.5)
	var wall: StaticBody3D = scene.add_surface("moving-solid",o+Vector3(5,0,-1.2),Vector3(2,2,0.1))
	await sync(shell)
	h.controlled.contact_callback = func(r: Dictionary):
		if r.index == 0:
			wall.position = o+Vector3(0,0,-1.2)
			scene.collision_ready = false # LOC explicitly fences unobserved physics.
	check("unsynchronized geometry pauses outstanding target",false,swing().ok)
	check("geometry failure retains earlier handoff",1,h.attack().contacts.completed.size())
	await sync(shell); scene.collision_ready = true
	check("geometry barrier exact packet retry",true,h.combat.advance(h.last_packet).ok)
	check("synchronized obstruction skips later target",["acknowledged","skipped"],h.attack().contacts.completed.map(func(c: Dictionary): return c.status))
	await reset(shell)
	scene.add_target("all-skipped",o+Vector3(0,0,-1.5))
	scene.add_surface("incidental-trigger",o+Vector3(0,0,-0.7),Vector3(0.1,0.2,0.1),"trigger")
	await sync(shell)
	h.controlled.marker_callback = func(_r: Dictionary): scene.actors["all-skipped"].living = false
	var before_calls: int = h.controlled.contact_calls
	check("all initially qualified enemies later skipped",true,swing().ok and h.attack().contacts.completed[0].status == "skipped")
	check("all-skipped enemy purpose no environment fallback",["enemy",before_calls],[h.attack().contacts.purpose,h.controlled.contact_calls])
	await reset(shell)
	scene.add_target("retry-first",o+Vector3(0,0,-1),0.2); scene.add_target("retry-second",o+Vector3(0,0,-1.8),0.2)
	await sync(shell)
	h.controlled.contact_failure = true
	check("consumer lost ack enters recovery",false,swing().ok)
	var pending: Dictionary = h.attack().contact_pending.duplicate(true)
	var captured_aim: Dictionary = h.attack().aim.duplicate(true)
	var elapsed: int = h.attack().elapsed_ns
	h.shell_owner.view.place_facing(h.scope,{"version":1,"yaw":90.0,"pitch":0.0})
	h.controlled.contact_failure = false
	check("exact contact retry",true,h.combat.advance(h.last_packet).ok)
	check("retry retains aim elapsed and issued identity",[captured_aim,elapsed,pending.operation],[h.attack().aim,h.attack().elapsed_ns,h.attack().contacts.completed[0].request.operation])
	var calls: int = h.controlled.contact_calls
	h.combat.advance(h.last_packet)
	check("duplicate packet never replays targets",calls,h.controlled.contact_calls)
	check("both targets completed once",2,h.attack().contacts.completed.size())
	await reset(shell)
	scene.add_target("cancel-issued-first",o+Vector3(0,0,-1),0.2); scene.add_target("cancel-unissued-second",o+Vector3(0,0,-1.8),0.2)
	await sync(shell)
	h.controlled.contact_failure = true
	check("issued contact failure before cancellation",false,swing().ok)
	var issued: Dictionary = h.attack().contact_pending.duplicate(true)
	h.combat.cancel("cancel-issued-contact")
	check("cancellation preserves issued target request",issued,h.attack().contact_pending)
	h.controlled.contact_failure = false
	check("cancelled issued handoff can acknowledge",true,h.combat.advance(h.last_packet).ok)
	check("cancelled handoff stops only unissued work",["cancelled",1,true],[h.attack().phase,h.attack().contacts.completed.size(),h.combat.readiness().available])
	await reset(shell)
	h.finish_attack()
	if h.combat.projection().hand != "right": h.combat.request_hand()
	var weapon: Dictionary = h.grant("dfu-item-113","player",1,1).record
	check("break-after-first real ITEM equip",true,h.execute(weapon,"equip","right-hand").ok)
	for index in 4: h.update(1000000000)
	scene.add_target("break-first",o+Vector3(0,0,-0.8),0.15,0.5); scene.add_target("break-second",o+Vector3(0,0,-1.8),0.15,0.5)
	await sync(shell)
	var condition := preload("res://tests/item_condition_cases.gd").new(); condition.h = h
	var broke := {"ok":false}
	h.controlled.contact_callback = func(r: Dictionary):
		if r.index == 0: broke.ok = condition.apply(h.inspect(weapon),"wear",1).ok
	check("break-after-first lifecycle",true,swing().ok)
	check("break retains first and stops remaining",[true,true,1],[broke.ok,h.attack().cancelled,h.attack().contacts.completed.size()])
	condition.h = null
	await reset(shell)
	scene.add_target("cancel-target",o+Vector3(0,0,-1))
	await sync(shell)
	h.finish_attack(); h.combat.admit("up"); h.combat.cancel("pre-marker-fixture")
	check("premarker cancel no contact marker",true,h.update(1000000000).ok and not h.attack().marker)
	h.finish_attack(); h.combat.admit("up"); scene.generation += 1
	# Capture uses the new coherent context. Later changes must fail, not recapture.
	h.controlled.marker_failure = true; h.update(1000000000)
	var old_aim: Dictionary = h.attack().aim.duplicate(true); scene.generation += 1
	h.controlled.marker_failure = false
	check("stale layout cannot deliver targets",false,h.combat.advance(h.last_packet).ok)
	check("stale layout retained captured aim",old_aim,h.attack().aim)
	h.combat.cancel("stale-layout-fixture")
	check("cancelled stale contact can retire outstanding",true,h.combat.advance(h.last_packet).ok)
	await reset(shell)
	scene.overflow = true
	check("lifecycle acquisition overflow fails explicitly",false,swing().ok)
	scene.overflow = false; scene.add_target("late-after-failure",o+Vector3(0,0,-1.5))
	check("failed initial query never reacquires newcomers","contact_roster_overflow",h.combat.advance(h.last_packet).get("kind"))
	h.combat.cancel("incomplete-initial-selection")
	check("initial-query failure cancels unissued work",true,h.combat.advance(h.last_packet).ok)

func profiles(shell: Control) -> void:
	await reset(shell)
	var c: Dictionary = h.combat.profile().value.contact
	check("supported profiles published",[true,true,true],[c.profiles.has("sweep"),c.profiles.has("prestop"),c.profiles.has("poststop")])
	var bad := c.duplicate(true); bad.profiles.stock.geometry = "continuous-visual-mesh"
	check("unsupported authored geometry rejected",true,not Profile.validate(bad,h.combat.profile().value.directions,7,2).is_empty())
	bad = c.duplicate(true); bad.profiles.stock.blocking.solid = false
	check("solid bypass rejected",true,not Profile.validate(bad,h.combat.profile().value.directions,7,2).is_empty())
	bad = c.duplicate(true); bad.profiles.sweep.samples[1].frame = 99
	check("unsupported sweep schedule rejected",true,not Profile.validate(bad,h.combat.profile().value.directions,7,2).is_empty())
	for field in ["reach","radius","cap","aim","eligibility","samples","blocking"]:
		bad = c.duplicate(true); bad.profiles.stock[field] = {}
		check("malformed profile "+field,true,not Profile.validate(bad,h.combat.profile().value.directions,7,2).is_empty())
	var mapping := Profile.select(c,h.combat.source().source.profile,"right")
	check("weapon direction mapping resolved","cap-two",mapping.id)
	for index in 4: scene.add_target("capped-"+str(index),o+Vector3(0,0,-1.5))
	await sync(shell)
	check("mapped cap uses real lifecycle",true,swing("right").ok and h.attack().contacts.initial.size() == 2)
	await reset(shell)
	scene.add_target("late-sweep",o+Vector3(0.8,0,-1.4),0.15,0.5)
	await sync(shell)
	h.finish_attack(); h.combat.admit("down-right")
	h.update(int(h.attack().marker_ns))
	check("timed sweep acquired at commitment",["late-sweep"],ids(h.attack().contacts))
	check("timed sweep not handed off early",0,h.attack().contacts.completed.size())
	h.update(int(h.attack().frame_ns)*2)
	check("timed sweep eligible-frame handoff",1,h.attack().contacts.completed.size())
	await reset(shell)
	scene.add_surface("prestop-wall",o+Vector3(0,0,-1),Vector3(3,3,0.1))
	await sync(shell)
	check("precommit wall stop lifecycle",true,swing("down-left").ok)
	check("precommit stop no commitment",[false,"precommit_wall_stop"],[h.attack().marker,h.attack().cancellation])
	await reset(shell)
	scene.add_target("retained-hit",o+Vector3(0,0,-1),0.2)
	scene.add_surface("sweep-wall",o+Vector3(1,0,-1),Vector3(0.2,3,0.2))
	await sync(shell)
	check("postcommit sweep stop lifecycle",true,swing("down").ok)
	check("postcommit stop retains commitment and completed target",[true,1,"contact_wall_stop"],[h.attack().marker,h.attack().contacts.completed.size(),h.attack().cancellation])

func cost(shell: Control) -> void:
	await reset(shell)
	# Current composition plus a representative local roster; far-away actors
	# exercise O(roster) coarse bounds without catalog or construction-history copies.
	for index in 512: scene.add_target("volume-%04d" % index,o+Vector3(20+index%16,0,-20-index/16),0.2,0.5)
	scene.add_target("local",o+Vector3(0,0,-1.5),0.2)
	await sync(shell)
	var before: int = h.combat_draws()
	var actor_before: Dictionary = h.core.actors.projection(h.scope,"player")
	var queries_before: int = scene.query_count
	var actors_before: int = scene.actor_queries
	var started := Time.get_ticks_usec()
	var value := acquire()
	h.observations.contact_current_composition = {"actors":513,"elapsed_usec":Time.get_ticks_usec()-started,"classification_queries":scene.query_count-queries_before,"actor_queries":scene.actor_queries-actors_before,"contacts":value.get("initial",[]).size(),"scope":"one local acquisition; no project performance budget asserted"}
	check("realistic roster complete read only",[["local"],before],[ids(value),h.combat_draws()])
	check("player acquisition no CHAR side effects",actor_before,h.core.actors.projection(h.scope,"player"))
	started = Time.get_ticks_usec()
	var narrow := true
	for index in 1000:
		var read: Dictionary = h.combat.recognition_profile()
		narrow = narrow and read.ok and read.value.size() == 6 and not read.value.has("contact")
	h.observations.contact_recognition_1000_usec = Time.get_ticks_usec()-started
	check("stock recognition excludes contact catalog",[true,before],[narrow,h.combat_draws()])

func review_setup(cases: RefCounted, shell: Control, arrangement := "cleave") -> void:
	h = cases
	h.combat.cancel("controlled-course-change")
	await reset(shell)
	if arrangement == "civilian":
		scene.add_target("deliberate-civilian",o+Vector3(0,0,-1.4),0.3,1.8,"civilian")
	else:
		scene.add_target("near-enemy",o+Vector3(-0.15,0,-1.2),0.3)
		scene.add_target("near-enemy",o+Vector3(-0.1,0.3,-1.2),0.15,0.3,"enemy","extra")
		scene.add_target("far-enemy",o+Vector3(0.2,0,-2.3),0.3)
	if arrangement == "bars":
		scene.reset(); scene.add_target("gap-enemy",o+Vector3(0,0,-1.8),0.4)
		scene.add_surface("centre-bar",o+Vector3(0,0,-0.8),Vector3(0.07,3,0.08))
	if arrangement == "wall": scene.add_surface("solid-wall",o+Vector3(0,0,-0.7),Vector3(3,3,0.08))
	if arrangement in ["closed","open","moving"]:
		scene.add_surface("ordinary-door",o+Vector3(0,0,-0.7),Vector3(2,2,0.08),"door",arrangement)
	if arrangement == "reach":
		scene.reset()
		scene.add_target("inside-surface",o+Vector3(-0.12,0,-2.54),0.3)
		scene.add_target("outside-surface",o+Vector3(0.12,0,-2.56),0.3)
	await sync(shell)

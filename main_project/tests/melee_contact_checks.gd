extends RefCounted
## Focused complements to the PH fight. Native controlled geometry first,
## then independent real NPCs and the current transient physical owner.
const Contact = preload("res://scripts/combat/player_contacts.gd")
const Profile = preload("res://scripts/data/player_contact_profile.gd")
var h: RefCounted

func run(cases: RefCounted, shell: Control) -> void:
	h = cases
	await geometry(shell)
	h.physical.component_settled.connect(h.on_component)
	h.check("ready",true,h.combat.request_ready().ok)
	var blade: Dictionary = h.grant("dfu-item-113").record
	equip(blade)
	for kind: String in ["miss","immune","both-immune","retry","skip","prevent","pending","overlap","unavailable","negated"]:
		await pair(shell,kind)
	var staff: Dictionary = h.grant("dfu-item-115").record
	equip(staff)
	await pair(shell,"zero")
	await h.exhaustion_lifetime(shell,blade)
	var fragile: Dictionary = h.grant("dfu-item-113","player",1,1).record
	equip(fragile)
	await pair(shell,"break")
	h.check("real break and unequip",[0,false],[h.inspect(fragile).condition,h.inspect(fragile).state.equipped])
	h.physical.component_settled.disconnect(h.on_component)
	h.observations.cleave_completed = true

func equip(item: Dictionary) -> void:
	h.check("equip "+item.profile,true,h.execute(item,"equip","right-hand").ok)
	for i in 3: h.update(1000000000)

# Same native bodies, poses and visibility on either side of the balance change.
func measure(c: RefCounted, label: String, expected: Array) -> void:
	var durations := []
	var queries := []
	for i in 8:
		var before: int = c.scene.query_count
		var start := Time.get_ticks_usec()
		var result: Dictionary = c.acquire()
		var elapsed := Time.get_ticks_usec()-start
		if c.ids(result) != expected:
			h.check(label+" measured contacts",expected,c.ids(result))
			return
		if i > 0:
			durations.append(elapsed)
			queries.append(c.scene.query_count-before)
	h.observations[label] = {"microseconds":durations,"classifications":queries}

func dimensions(shell: Control, c: RefCounted) -> void:
	await c.boundaries(shell)
	await c.reset(shell)
	var p: Dictionary = c.p
	var o: Vector3 = c.o
	var f := Vector3.FORWARD
	for point: Vector3 in [Vector3(0,0.375,-1),Vector3(0,-0.376,-1),Vector3(0.4,0.25,-1),Vector3(0.49,0,-2.2)]:
		h.check("outside ellipse or reach "+str(point),false,Contact.inside(o+point,o,f,p))
	for point: Vector3 in [Vector3(0,0.37499,-1),Vector3(0,-0.37499,-1),Vector3(0.4,0.2,-1),Vector3(-0.49,0,-1)]:
		h.check("inside ellipse "+str(point),true,Contact.inside(o+point,o,f,p))
	var tilted := Vector3(0.8,-0.6,0)
	h.check("yaw and pitch keep lateral width",true,Contact.inside(tilted+Vector3.BACK*0.45,Vector3.ZERO,tilted,p))
	h.check("pitch rotates the short axis",false,Contact.inside(tilted+Vector3(0.6,0.8,0)*0.4,Vector3.ZERO,tilted,p))
	h.check("vertical pole uses X for width",true,Contact.inside(Vector3(0.45,1,0),Vector3.ZERO,Vector3.UP,p))
	var attack: Dictionary = h.combat.profile().value
	var catalog: Dictionary = attack.contact.duplicate(true)
	var legacy: Dictionary = p.duplicate(true)
	legacy.erase("horizontal_radius")
	legacy.erase("vertical_radius")
	legacy.radius = 0.25
	catalog.profiles.stock = legacy
	h.check("legacy circular definition","",Profile.validate(catalog,attack.directions,attack.frames,attack.marker))
	for axis in ["horizontal_radius","vertical_radius"]:
		for invalid in [null,0,5.001,NAN,INF,"0.5",true]:
			var bad: Dictionary = p.duplicate(true)
			if invalid == null: bad.erase(axis)
			else: bad[axis] = invalid
			catalog.profiles.stock = bad
			h.check("reject "+axis+" "+str(invalid),true,not Profile.validate(catalog,attack.directions,attack.frames,attack.marker).is_empty())
	catalog.profiles.stock = p.merged({"radius":0.25})
	h.check("reject mixed radius formats",true,not Profile.validate(catalog,attack.directions,attack.frames,attack.marker).is_empty())
	# Nearest surfaces at 0.49 m to the side and 0.36 m above.
	var ball := SphereShape3D.new()
	ball.radius = 0.05
	c.scene.primitive_target("side",o+Vector3(0.54,0,-1),ball)
	c.scene.primitive_target("above",o+Vector3(0,0.41,-1.4),ball)
	c.scene.primitive_target("high",o+Vector3(0,0.43,-1.8),ball)
	c.scene.primitive_target("corner",o+Vector3(0.47,0.35,-1.2),ball)
	await c.sync(shell)
	h.check("new horizontal and vertical contacts only",["side","above"],c.ids(c.acquire()))
	h.check("legacy quarter metre misses both",[],c.ids(c.selector.acquire(c.aim,legacy)))
	legacy.radius = 0.37
	h.check("legacy authored radius honored",["above"],c.ids(c.selector.acquire(c.aim,legacy)))
	var narrow: Dictionary = p.duplicate(true)
	narrow.horizontal_radius = 0.25
	h.check("horizontal edit alone",["above"],c.ids(c.selector.acquire(c.aim,narrow)))
	var low: Dictionary = p.duplicate(true)
	low.vertical_radius = 0.25
	h.check("vertical edit alone",["side"],c.ids(c.selector.acquire(c.aim,low)))
	var sweep: Dictionary = low.duplicate(true)
	sweep.geometry = "discrete-sweep"
	sweep.samples = [{"frame":0,"yaw":80,"pitch":0},{"frame":2,"yaw":0,"pitch":0}]
	h.check("sweep before lateral sample",[],c.ids(c.selector.acquire(c.aim,sweep.merged({"samples":[sweep.samples[0]]},true))))
	h.check("sweep lateral sample",["side"],c.ids(c.selector.acquire(c.aim,sweep)))

func geometry(shell: Control) -> void:
	var c: RefCounted = h.contact_checks
	await dimensions(shell,c)
	await c.reset(shell)
	var view: RefCounted = h.shell_owner.view
	var o: Vector3 = c.o
	view.cursor_mode = true
	view.cursor = Vector2.ZERO
	view.place_origin(o,Vector3(0.2,0.1,0.0))
	c.refresh_aim()
	h.check("cursor and cosmetic offset excluded",true,c.aim.forward.dot(Vector3.FORWARD)>0.9999 and c.aim.origin.distance_to(o)<0.00001)
	h.check("MOVE physical position",h.shell_owner.placement.ground_context(h.scope).position,c.aim.position)
	c.scene.add_target("civilian",o+Vector3.FORWARD*0.7,0.3,1.8,"civilian")
	await c.sync(shell)
	h.check("central civilian only",["central","civilian"],[c.acquire().purpose,c.acquire().central.get("target","")])
	for id in ["b","a"]: c.scene.add_target(id,o+Vector3.FORWARD*1.35)
	c.scene.add_target("a",o+Vector3.FORWARD*1.35,0.3,1.8,"enemy","extra")
	c.scene.add_target("far",o+Vector3.FORWARD*2.4)
	c.scene.add_target("outside",o+Vector3(0.801,0,-1.4))
	c.scene.reverse_roster = true
	await c.sync(shell)
	var value: Dictionary = c.acquire()
	h.check("stable tie, one per actor, far surface, protected civilian",["a","b","far"],c.ids(value))
	h.check("no central fallback",{},value.get("central"))
	measure(c,"clear",["a","b","far"])
	var capped: Dictionary = c.p.duplicate(true)
	capped.cap = 1
	h.check("nearest tie cap",["a"],c.ids(c.selector.acquire(c.aim,capped)))
	var door: Node = c.scene.add_surface("door",o+Vector3.FORWARD*0.32,Vector3(2,2,0.05),"door")
	await c.sync(shell)
	h.check("closed solid door",[],c.ids(c.acquire()))
	h.check("deliberate central door","door",c.acquire().central.get("target",""))
	c.scene.surfaces[door.get_instance_id()].state = "moving"
	h.check("moving door",["a","b","far"],c.ids(c.acquire()))
	c.scene.add_surface("wall",o+Vector3.FORWARD*0.25,Vector3(2,2,0.05))
	await c.sync(shell)
	h.check("wall",[],c.ids(c.acquire()))
	measure(c,"blocked",[])
	var single: Dictionary = c.p.duplicate(true)
	single.samples = [single.samples[0]]
	var start: int = c.scene.query_count
	h.check("one sample sees the same wall",[],c.ids(c.selector.acquire(c.aim,single)))
	h.check("repeated sweep endpoints do not repeat blocked rays",c.scene.query_count-start,h.observations.blocked.classifications[0])
	view.cursor_mode = false
	view.place_origin(o)
	await c.reset(shell)

func pair(shell: Control, kind: String) -> void:
	var first: String = {"both-immune":"immune","immune":"immune","miss":"miss","negated":"negated"}.get(kind,"ordinary")
	var a: Dictionary = h.spawn(first)
	var b: Dictionary = h.spawn("immune" if kind == "both-immune" else "ordinary")
	h.check(kind+" real pair",true,a.ok and b.ok)
	if not a.ok or not b.ok: return
	await h.contact_checks.sync(shell)
	if kind in ["prevent","pending","overlap"]:
		h.check("setup low health",true,h.effects.apply(a.actor,"damage","health",195).ok)
		h.release_effect_requests()
		h.effects.prevention = "pending" if kind == "pending" else "success"
	var skill := "blunt-weapon" if kind == "zero" else "short-blade"
	var trained: int = h.player_practice(skill)
	var critical: int = h.player_practice("critical-strike")
	var fatigue: int = h.fatigue()
	var epoch: int = h.shell_owner.action_input._epoch
	var before: int = h.combat_draws()
	var target_operation: String = h.actors_made.back()
	var notices := []
	var notice := func(text: String): notices.append(text)
	h.shell_owner.combat_feedback.ineffective_material.connect(notice)
	var observed := []
	var decisions := []
	var calls: int = h.effects.consumption_calls
	var overlap := {"entered":false}
	var interrupt := func():
		if overlap.entered or not h.core.gates.melee_prevention_only(): return
		overlap.entered = true
		h.check("intake gates stay closed",true,not h.core.gates.simulation() and not h.core.gates.gameplay_input() and h.core.gates.blocked("save"))
		h.shell_owner.focus_changed(false)
		h.logical("attack",false)
		h.shell_owner.focus_changed(true)
	if kind == "overlap":
		h.logical("attack",true)
		h.check("hold before focus loss",true,h.shell_owner.action_input.held("attack"))
		h.core.gates.changed.connect(interrupt)
	var watch := func(e: Dictionary):
		var id := JSON.stringify([e.operation,e.component.id,e.target])
		decisions.append(h.shell_owner.combat_feedback.decisions.get(id,{}).duplicate(true))
		observed.append([e.target,e.operation,e.component.kind,e.component.draws.duplicate(),h.combat_draws(),h.shell_owner.local_audio.submissions,
			h.shell_owner.combat_feedback.diagnostics.get(id+":impact",{}).get("kind","")])
		if e.target != a.actor: return
		if kind == "retry": h.physical.faults.after_numeric = true
		if kind in ["skip","unavailable"]: h.contact_course.collision_ready = false
	h.physical.component_settled.connect(watch)
	var value: Dictionary = h.strike()
	if kind == "overlap":
		h.core.gates.changed.disconnect(interrupt)
		h.check("focus loss wins and release cannot rearm",true,overlap.entered and h.shell_owner.action_input._epoch > epoch and not h.shell_owner.action_input.held("attack") and h.shell_owner.view._gestures.is_empty())
	if kind in ["retry","pending","skip","unavailable"]:
		h.check(kind+" blocks capture",true,not value.ok and not h.combat.native_capture().ok)
		h.check(kind+" prefix",0 if kind == "pending" else 1,observed.size())
		if kind == "pending":
			h.check("pending prevention interrupts",true,h.shell_owner.action_input._epoch > epoch and not h.core.gates.gameplay_input() and h.core.gates.blocked("save") and h.health(a.actor) == 5)
			h.effects.prevention = "success"
		if kind in ["skip","unavailable"]:
			h.contact_course.collision_ready = true
			h.check(kind+" no second roll before revalidation",4,h.combat_draws()-before)
		if kind == "skip":
			h.core.enemies.cancel(h.controlled,h.scope,target_operation)
			h.actors_made.erase(target_operation)
			var entrant: Dictionary = h.spawn()
			h.check("new entrant",true,entrant.ok and entrant.actor != b.actor)
			await h.contact_checks.sync(shell)
		var draws: int = h.combat_draws()
		var charge: int = h.fatigue()
		h.physical.faults.clear()
		value = h.retry_swing()
		h.check(kind+" no second charge",charge,h.fatigue())
		if kind == "retry": h.check("retained assigned draws",draws,h.combat_draws())
		if value.ok and not h.attack().is_empty(): value = h.update(1000000000)
	h.physical.component_settled.disconnect(watch)
	h.shell_owner.combat_feedback.ineffective_material.disconnect(notice)
	h.check(kind+" one material notice per swing",1 if first == "immune" else 0,notices.size())
	h.check(kind+" settles",true,value.ok)
	var reached := 1 if kind in ["skip","break"] else 2
	h.check(kind+" order",[a.actor] if reached == 1 else [a.actor,b.actor],observed.map(func(e): return e[0]))
	h.check(kind+" one cost and both practice counters",[11,reached,reached],[fatigue-h.fatigue(),h.player_practice(skill)-trained,h.player_practice("critical-strike")-critical])
	if kind == "prevent": h.check("synchronous prevention keeps context",epoch,h.shell_owner.action_input._epoch)
	if kind in ["prevent","pending","overlap"]:
		h.check(kind+" consumed once and released",[calls+1,0],[h.effects.consumption_calls,h.effects.consumptions.size()])
		h.effects.prevention = "none"
	if not observed.is_empty():
		h.check(kind+" outcome",{"both-immune":"ineffective","immune":"ineffective","miss":"miss","zero":"zero","negated":"zero"}.get(kind,"positive"),observed[0][2])
	h.check(kind+" first HP",200 if kind in ["miss","immune","both-immune","zero","negated"] else 20 if kind in ["prevent","pending","overlap"] else 188,h.health(a.actor))
	if kind != "skip": h.check(kind+" second HP",200 if kind in ["break","zero","both-immune"] else 188,h.health(b.actor))
	h.check(kind+" per-target feedback",true,decisions.size() == reached and decisions.all(func(d): return d.get("sound") != null))
	if kind in ["miss","immune","zero","both-immune"]:
		h.check(kind+" first has no blood",false,decisions[0].get("blood"))
	if kind in ["retry","unavailable"]:
		h.check(kind+" draws in order",[4,8],[observed[0][4]-before,observed[1][4]-before])
	if kind == "negated":
		h.check("weapon immunity still rolls, then hits the other enemy",[4,8,"positive"],[observed[0][4]-before,observed[1][4]-before,observed[1][2]])
	if kind == "both-immune": h.check("no material draws",before,h.combat_draws())
	h.observations[kind] = [before,observed,h.combat_draws(),decisions]
	h.drain_finished(kind)
	h.clear_actors()

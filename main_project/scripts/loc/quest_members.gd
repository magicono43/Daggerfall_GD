extends RefCounted
## LOC owns only current physical attachments. The index contains active
## explicit bindings, including detached ones. No tick or search queue.
const Flat = preload("res://scripts/loc/dungeon_traversal.gd")
const Clearance = preload("res://scripts/move/placed_clearance.gd")
const Materials = preload("res://scripts/loc/dungeon_materials.gd")
var _core: WeakRef
var roles := {}
var rows := {}
var _bodies := {}
var _revision := 0
var _unavailable := false
var probe := {}

func _init(c: RefCounted) -> void:
	_core = weakref(c)

func retire(_session: String) -> void:
	for key in rows.keys(): _detach(key)
	roles.clear()
	probe.clear()

func register(q: RefCounted) -> void:
	_register(q,true)

func _register(q: RefCounted, schedule: bool) -> void:
	var c: RefCounted = _core.get_ref()
	for role: String in q.definition.model.resources:
		var b: Dictionary = q.definition.model.resources[role].get("bound",{})
		if not b.has("place"): continue
		var key := [q.state.instance,b.place,b.member]
		roles[key] = role
		if not schedule or not c.quests.current(): continue
		# A restore can invalidate the first deferred callback before its
		# frame. Renew only an unsupplied, unblocked attachment.
		if rows.has(key) or q.state.needed.has(b.place+"/"+b.member): continue
		if b.has("profile") and not c.items.quest.marker(q,role): continue
		var handle: Dictionary = c.quests.sites.handle(key[0],key[1],key[2])
		if not handle.is_empty():
			call_deferred("supply",c.gates.session,c.world._ticket.serial,key,handle)

# MOVE has already installed surviving enemies. Only rebuild missing
# scene objects for current slots without executing gameplay supply.
func restore_members(owner: Object, packet: Dictionary, q: RefCounted) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not _review(c,owner,packet,q): return {"ok":false,"reason":"stale placement"}
	_register(q,false)
	for role in q.definition.model.resources:
		var b: Dictionary = q.definition.model.resources[role].get("bound",{})
		if not b.has("place"): continue
		var key := [q.state.instance,b.place,b.member]
		var handle: Dictionary = c.quests.sites.handle(key[0],key[1],key[2])
		var failure := {"ok":false,"reason":"unresolved member "+str(key)}
		if handle.is_empty():
			if q.state.foes.has(role): return failure
			continue
		if rows.has(key) or handle.activation!=c.world._ticket.serial: return failure
		var request: Dictionary = c.quests.sites._request(q,b.place,b.member,handle.slot)
		if handle.slot.role=="foe":
			var actor: String = q.state.foes.get(role,"")
			if actor=="" or c.enemies.quest.actors.get(actor)!=key: return failure
			if q.state.defeats.has(role):
				if not c.corpses.current(request.session,actor): return failure
			elif not c.enemies.placement._bodies.has(actor) or not c.enemies.placement._bodies[actor].node.is_inside_tree(): return failure
			rows[key] = {"request":request,"enemy":actor}
			continue
		if handle.slot.role=="item" and not c.items.quest.marker(q,role): continue
		var floor := _floor(request,handle.slot.role=="person")
		if not floor.has("foot"): return failure
		var guard := func():return _review(c,owner,packet,q) and c.quests.sites.handle(key[0],key[1],key[2])==handle and not rows.has(key)
		if not _install(request,{"floor":floor},q,role,b,guard): return failure
	return {"ok":true}

func _review(c: RefCounted,owner: Object,packet: Dictionary,q: RefCounted) -> bool:
	return owner==c.quests.persistence and packet.phase=="verify" and c.reconstruction.participant_current(owner,packet) and c.quests._instances.get(q.state.instance)==q and c.world.geometry(packet.ticket.scope)==packet.geometry

func crossed(result: Dictionary) -> void:
	if not result.get("ok",false): return
	var c: RefCounted = _core.get_ref()
	if not c.enemies.quest.released_bodies.is_empty(): c.enemies.quest.restore_released(self)
	if roles.is_empty(): return
	for key in rows.keys():
		if not live(rows[key]): _detach(key)
	for key in roles:
		if not c.quests.sites.handle(key[0],key[1],key[2]).is_empty():
			supply(c.gates.session,c.world._ticket.serial,key)

func supply(scope: String, activation: int, key: Array, handle := {}) -> String:
	var c: RefCounted = _core.get_ref()
	if not roles.has(key) or scope!=c.gates.session or activation!=c.world._ticket.get("serial"): return "stale"
	if not handle.is_empty() and (handle.key!=key or not c.quests.sites.live(handle)): return "stale"
	var at := Time.get_ticks_usec() if not probe.is_empty() else 0
	var result: String = c.quests.sites.supply(self,key[0],key[1],key[2])
	if at:
		probe.calls = probe.get("calls",0)+1
		probe.peak_us = maxi(probe.get("peak_us",0),Time.get_ticks_usec()-at)
		probe[roles[key]] = result
	return result

func _key(request: Dictionary) -> Array:
	return [request.instance,request.place,request.member]

func _current(request: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	var q: RefCounted = c.quests._instances.get(request.instance)
	if q==null or not roles.has(_key(request)) or not c.quests.current() or not c.quests._busy: return false
	var w: RefCounted = c.world
	var place: Dictionary = q.state.sites[request.place]
	return request==c.quests.sites._request(q,request.place,request.member,request.slot) and c.quests.sites.contains(place,w.spatial._view,w.spatial._local_pose,true) and w._assembly().registered(w._ticket)

func live(row: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	var req: Dictionary = row.request
	if not is_same(rows.get(_key(req)),row) or req.activation!=c.world._ticket.get("serial") or req.session!=c.gates.session: return false
	var handle: Dictionary = c.quests.sites.handle(req.instance,req.place,req.member)
	return handle.get("slot")==req.slot and c.quests.sites.live(handle) and (row.has("enemy") or is_instance_valid(row.body))

func _floor(request: Dictionary, person: bool) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	var loc: Node = w._assembly()
	var space: PhysicsDirectSpaceState3D = loc.placement_space(w._ticket)
	var v: Array = request.slot.position
	var at := Vector3(v[0],v[1],v[2])
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.35,at+Vector3.DOWN*2.5,1)
	var support := space.intersect_ray(ray)
	if support.is_empty() or not support.collider is StaticBody3D or support.normal.y<0.71: return {}
	if loc.attack_surface(w._ticket,support).get("handling")!="static-impact": return {}
	var foot: Vector3 = support.position
	var b: Dictionary = c.quests._instances[request.instance].state.sites[request.place]
	if b.has("bounds") and not c.quests.sites.Spec.inside(b.bounds,foot): return {}
	if person:
		var ignore: Array[RID] = []
		var reason := Clearance.new().reason(space,foot,[],ignore)
		if not reason.is_empty(): return {"blocked":reason}
	else:
		var volume := PhysicsShapeQueryParameters3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.15
		volume.shape = sphere
		volume.transform = Transform3D(Basis.IDENTITY,foot+Vector3.UP*0.17)
		if not space.intersect_shape(volume,1).is_empty(): return {"blocked":"occupied"}
	return {"foot":foot}

func inspect_slot(request: Dictionary) -> Dictionary:
	if not _current(request): return {}
	var c: RefCounted = _core.get_ref()
	var key := _key(request)
	var q: RefCounted = c.quests._instances[request.instance]
	var role: String = roles[key]
	var kind: String = request.slot.role
	if (rows.has(key) and rows[key].request==request and live(rows[key])) or (kind=="item" and not c.items.quest.marker(q,role)):
		return {"bound":true,"request":request}
	var report := {"slot":request.slot,"revision":_revision,"free":true}
	if kind=="foe":
		return c.enemies.quest.inspect_slot(self,request,report)
	var floor := _floor(request,kind=="person")
	if not probe.is_empty(): probe["floor-"+role] = floor
	if floor.is_empty(): return {}
	report.free = floor.has("foot")
	report.floor = floor
	return report

func commit_member(request: Dictionary, report: Dictionary) -> bool:
	_unavailable = false
	if not _current(request) or report!=inspect_slot(request) or not report.get("free",false): return false
	var key := _key(request)
	var c: RefCounted = _core.get_ref()
	var q: RefCounted = c.quests._instances[request.instance]
	var role: String = roles[key]
	var spec: Dictionary = q.definition.model.resources[role].bound
	if request.slot.role=="foe":
		var made: Dictionary = c.enemies.quest.place(self,request,report,spec,q.state.foes.get(role,""))
		if not probe.is_empty(): probe["npc-"+role] = made
		if not made.ok:
			_unavailable = made.get("kind","") in ["rejected","recovery","unsupported_shape_or_pose","banished-source","cancellation_recovery","unsupported_player_level","slot_archetype_mismatch","layout_or_slot_unavailable"]
			return false
		if q.state.foes.get(role)!=made.actor: return false
		rows[key] = {"request":request,"enemy":made.actor}
		_revision += 1
		return true
	var guard := func():return _current(request) and report==inspect_slot(request)
	return _install(request,report,q,role,spec,guard)

func _install(request: Dictionary,report: Dictionary,q: RefCounted,role: String,spec: Dictionary,guard: Callable) -> bool:
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	var key := _key(request)
	var person: bool = request.slot.role=="person"
	var loc: Node = w._assembly()
	var root: Node3D = loc.area_root(w._ticket)
	var source := Materials.new()
	source.classic = loc.layouts.classic
	source.media = loc.layouts.media
	source.ticket = loc.registry.content_ticket()
	var art: Array = spec.get("art",[])
	if not person:
		var record: Dictionary = c.items._possessions.get(c.items._id_key(q.state.objects[role]),{})
		if not c.items.quest.marker(q,role): return false
		art = [record.visual.archive,record.visual.record]
	var pixels := source.image(int(art[0]),int(art[1]),0)
	if not pixels.ok:
		_unavailable = true
		return false
	var foot: Vector3 = report.floor.foot
	var body: CollisionObject3D = StaticBody3D.new() if person else Area3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	if person:
		shape.shape = Clearance.new().shape
		shape.position = Vector3.UP*Clearance.HEIGHT*0.5
	else:
		shape.shape = SphereShape3D.new()
		shape.shape.radius = 0.15
		shape.position = Vector3.UP*0.17
	body.add_child(shape)
	body.position = foot
	root.add_child(body)
	var sprite := Flat.static_flat(root,pixels,foot)
	_unavailable = false
	if not guard.call() or not body.is_inside_tree():
		body.free()
		sprite.free()
		return false
	var row := {"request":request,"role":role,"point":foot,"body":body,"collider":body.get_instance_id(),"sprite":sprite,"revision":_revision+1}
	if person:
		row.merge({"actor":q.state.actors[role],"slot":role,"spec":spec,"dialogue":true,"faction":0,"flags":{},"active":true})
		if not c.placed_people.attach_generated(self,row):
			body.free()
			sprite.free()
			return false
	_detach(key)
	body.collision_layer = 1 if person else c.interactions.TARGET_LAYER
	if person and row.flags.has("hidden"):
		row.active = false
		body.collision_layer = 0
		sprite.visible = false
	_revision += 1
	rows[key] = row
	_bodies[body.get_instance_id()] = key
	return true

func retry_needed(q: RefCounted) -> void:
	var c: RefCounted = _core.get_ref()
	for address: String in q.state.needed:
		var key := [q.state.instance,address.get_slice("/",0),address.get_slice("/",1)]
		call_deferred("supply",c.gates.session,c.world._ticket.serial,key,c.quests.sites.handle(key[0],key[1],key[2]))

func relocate(q: RefCounted, place: String, member: String, slot: Dictionary) -> bool:
	var key := [q.state.instance,place,member]
	if not roles.has(key): return true
	if slot.role=="foe" or not rows.has(key): return false
	var c: RefCounted = _core.get_ref()
	var request: Dictionary = c.quests.sites._request(q,place,member,slot)
	var busy: bool = c.quests._busy
	c.quests._busy = true
	var report := inspect_slot(request)
	var result: bool = report.get("free",false) and commit_member(request,report)
	c.quests._busy = busy
	return result

func _detach(key: Array) -> void:
	if not rows.has(key): return
	var row: Dictionary = rows[key]
	rows.erase(key)
	_revision += 1
	if row.has("enemy"): return
	_bodies.erase(row.collider)
	if is_instance_valid(row.body):
		row.body.collision_layer = 0
		row.body.queue_free()
	if is_instance_valid(row.sprite):
		row.sprite.visible = false
		row.sprite.queue_free()

func has_members(id: int) -> bool:
	for key: Array in roles:
		if key[0]==id: return true
	return false

func cleanup(r: RefCounted, op: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if r!=c.quests or not r.current() or not r._busy or r._operation!=op or not r._cleanup.has(op.instance): return false
	if not c.placed_people.restore_original(self,op.instance): return false
	for key: Array in roles.keys():
		if key[0]!=op.instance: continue
		if not c.enemies.quest.release(self,key): return false
		_detach(key)
		roles.erase(key)
	return true

func actor_at(body: Object) -> String:
	var key: Array = _bodies.get(body.get_instance_id(),[])
	return rows.get(key,{}).get("actor","")

func target(body: Object) -> Dictionary:
	var key: Array = _bodies.get(body.get_instance_id(),[])
	var row: Dictionary = rows.get(key,{})
	if row.is_empty() or row.has("actor") or not live(row): return {}
	return {"key":key.duplicate(),"role":row.role,"revision":row.revision,"activation":row.request.activation}

func describe(token: Dictionary) -> String:
	var c: RefCounted = _core.get_ref()
	var q: RefCounted = c.quests._instances[token.key[0]]
	var read: Dictionary = c.items.inspect(c.gates.session,q.state.objects[token.role])
	return c.interactions._shell.get_ref().inventory_view._name(read.record) if read.ok else ""

func pickup(move: RefCounted, token: Dictionary, guard: Callable) -> bool:
	var c: RefCounted = _core.get_ref()
	var row: Dictionary = rows.get(token.key,{})
	if row.is_empty() or not live(row) or target(row.body)!=token or move!=c.interactions: return false
	var q: RefCounted = c.quests._instances[token.key[0]]
	if not c.items.quest.pickup(move,q,token.role,guard): return false
	_detach(token.key)
	return true

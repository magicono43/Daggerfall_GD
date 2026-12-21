extends RefCounted
## Isolated owner checks before a full doorway course. Only the return fixture
## supplies real mod publication, allocation, admission, rollback and restore.
const Registry = preload("res://scripts/data/definition_registry.gd")

class Provider extends Registry:
	var reads := 0
	func query(domain: String, path: String, id: String) -> Dictionary:
		reads += 1
		return super.query(domain,path,id)

class Placement extends "res://scripts/move/actor_placement.gd":
	func _current(_request: Dictionary) -> bool: return true

class Room extends Node3D:
	func actor_environment(_ticket: Dictionary) -> Dictionary:
		return {"ok":true,"water":"dry","bounds":AABB(Vector3.ONE*-10,Vector3.ONE*20)}
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D:
		return get_world_3d().direct_space_state
	func _hit_record(_collider: Object, _shape: int) -> String: return "obstacle"
	func box(at: Vector3) -> StaticBody3D:
		var node := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(4,1,4)
		node.add_child(shape)
		node.position = at
		add_child(node)
		return node

## Real MOVE and physics with a controlled ticket and isolated floor.
## Registration runs after the server has indexed the candidate capsule.
static func check_delayed_placement(h) -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	h.host.add_child(viewport)
	var room := Room.new()
	viewport.add_child(room)
	var move := Placement.new()
	room.add_child(move)
	move.assembly = room
	var floor_body := room.box(Vector3.DOWN*0.5)
	var request := {"actor":"enemy-1","session":"covered","operation":"source-1","layout_ticket":{},
		"surface":{"walk_degrees":45,"motion_margin":0.001,"step_up":0.25}}
	var body := {"locomotion":"ground","water":"dry","radius":0.3,"height":1.8}
	await h.frames(3)
	var made := move.commit(request,body,Vector3.ZERO,Vector3.FORWARD,func(_value): return {"ok":true})
	h.check("single actor on real static floor","committed",made.kind)
	if made.ok:
		await h.frames(3)
		var checked := move.recheck(request)
		h.check("registered collider cannot become its own floor","valid",checked.get("reason",checked.kind))
		if checked.ok:
			var shape: CollisionShape3D = move._bodies[request.actor].node.get_child(0)
			shape.disabled = true
			h.check("disabled candidate rejected","stale",move.recheck(request).kind)
			shape.disabled = false
			var obstacle := room.box(Vector3.UP)
			await h.frames(3)
			h.check("new obstruction still blocks","blocked",move.recheck(request).kind)
			obstacle.free()
			floor_body.free()
			await h.frames(3)
			h.check("missing floor still blocks","unsupported_support",move.recheck(request).kind)
		move.retire_scope(request.session)
	viewport.free()

static func check_inputs(h) -> void:
	var c := SessionLifecycle.new()
	var items: RefCounted = c.items
	var data := Registry.new()
	data._active = {"ticket":7,"resources":{
		"item.construction:profiles":{"records":{
			"blade":{"value":{"kind":"template","template":"iron"}},
			"policy":{"value":{"selector":{"materials":["iron"]}}}}},
		"item-spell.inputs:catalog":{"records":{
			"iron":{"identity":{"id":"iron"},"value":{"data":{"basePrice":42}}}}}}}
	items.definitions = data
	var branch: RefCounted = items.visit_custody
	h.check("no ordinary play cache",null,branch._construction_inputs())
	branch._staged = {"ticket":{"id":"check"}}
	var profile: Dictionary = items._profile("blade")
	var modifier: Dictionary = items._modifier("policy")
	h.check("controlled inputs resolve",true,profile.ok and modifier.ok)
	if profile.ok and modifier.ok:
		profile.key.id = "edited"
		profile.base.basePrice = 0
		modifier.record.value.selector.materials.clear()
		var inputs: Dictionary = branch._construction_inputs()
		h.check("only successful inputs retained",true,not items._profile("absent").ok and inputs.profiles.keys() == ["blade"] and inputs.modifiers.keys() == ["policy"])
		var next: Dictionary = items._profile("blade")
		h.check("identity, inputs and selectors stay detached",["iron",42,["iron"]],[next.key.id,next.base.basePrice,items._modifier("policy").record.value.selector.materials])
		next.base.clear()
		h.check("cache hit also detached",42,items._profile("blade").base.basePrice)
		data._active.ticket += 1
		data._active.resources["item-spell.inputs:catalog"].records.iron.value.data.basePrice = 53
		h.check("changed publication read again",53,items._profile("blade").base.basePrice)
		var replaced := Registry.new()
		replaced._active = data._active.duplicate(true)
		replaced._active.resources["item-spell.inputs:catalog"].records.iron.value.data.basePrice = 60
		items.definitions = replaced
		h.check("same ticket on a different registry",60,items._profile("blade").base.basePrice)
		var custom := Provider.new()
		custom._active = data._active.duplicate(true)
		items.definitions = custom
		items._profile("blade")
		items._profile("blade")
		h.check("derived provider sees every profile and base read",4,custom.reads)
	branch._staged.clear()
	_check_access(h,c)
	_check_order(h,items)
	c.dispose()

static func _check_access(h, c: SessionLifecycle) -> void:
	var a: RefCounted = c.items
	var owner: RefCounted = c.provider
	a._scope = "test"
	c._state.session = "test"
	c._state.ready = true
	c._formula_bindings[a.get_instance_id()] = {"owner":weakref(a),"hooks":["item.value"]}
	a._contexts[owner.get_instance_id()] = {"owner":weakref(owner),"contexts":{"test":{"pool":["blade"]}}}
	var request := {"session":"test","context":"test"}
	var projection: Dictionary = a.context(owner,request)
	h.check("current context and ready hook",true,projection.ok and a.context_current(owner,request))
	if projection.ok:
		projection.value.pool.clear()
		h.check("public context stays detached",["blade"],a.context(owner,request).value.pool)
	h.check("other hooks and scopes rejected",false,c.formula_owner_valid("test",a,"item.weight") or c.formula_owner_valid("old",a,"item.value"))
	h.check("live request validation",false,a.context_current(owner,request.merged({"nested":[owner]})))
	c._formula_bindings.clear()
	h.check("removed binding invalidates both reads",false,a.context_current(owner,request) or a.context(owner,request).ok)

static func _check_order(h, a: RefCounted) -> void:
	var collection := {"category":"container","number":"1"}
	var inventory: RefCounted = a.collections
	var entry := func(category: String, number: String) -> Dictionary:
		return {"id":{"category":category,"number":number},"custody":{"container":collection},"quantity":1}
	inventory._ordered["container:1"] = ["item:2","item:10","stack:1"]
	inventory._members["container:1"] = {"stack:1":true,"item:10":true,"item:2":true}
	a._possessions = {"stack:1":entry.call("stack","1"),"item:2":entry.call("item","2"),"item:10":entry.call("item","10")}
	var before: Array = inventory._records(collection)
	var plan := {"item:2":{},"item:10":entry.call("item","10")}
	plan["item:10"].quantity = 4
	var retained: Array = inventory._records(collection,plan)
	plan["item:pending-10"] = entry.call("item","pending-10")
	plan["item:pending-2"] = entry.call("item","pending-2")
	plan["item:3"] = entry.call("item","3")
	var after: Array = inventory._records(collection,plan)
	var key := func(r): return inventory._key(r.id)
	h.check("detached stable membership",inventory._ordered["container:1"],before.map(key))
	h.check("replacements and removal",["item:10","stack:1"],retained.map(key))
	h.check("incoming and pending categories",["item:3","item:10","item:pending-2","item:pending-10","stack:1"],after.map(key))
	if after.size() == 5 and before.size() == 3:
		after[1].id.clear()
		before[2].id.clear()
		h.check("provider snapshots isolated",["10","1","1"],[plan["item:10"].id.get("number"),after[4].id.get("number"),a._possessions["stack:1"].id.get("number")])

## Six additional classic archives qualified on the stock L16 return.
## Keep hashing, file reads and color conversion outside the decode timing.
static func check_frames(h, source: String) -> void:
	var vectors := preload("res://tests/layout_cases.gd").new()
	vectors.texture_negatives()
	for test: Dictionary in vectors.checks: h.check(test.scenario,test.expected,test.actual)
	if not h.result().ok: return
	var decoder := preload("res://scripts/data/classic_image.gd").new()
	var colors := decoder.palette(FileAccess.get_file_as_bytes(source.path_join("ART_PAL.COL")))
	h.check("return palette",true,colors.ok)
	if not colors.ok: return
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	var elapsed := 0
	var total := 0
	for archive in [263,276,278,279,283,476]:
		var file := "TEXTURE.%d" % archive
		var bytes := FileAccess.get_file_as_bytes(source.path_join(file))
		h.check("return source "+file,true,bytes.size() >= 26)
		if bytes.size() < 26: return
		for record in bytes.decode_s16(0):
			var frame := 0
			while true:
				var start := Time.get_ticks_usec()
				var image := decoder.decode(bytes,file,record,frame)
				elapsed += Time.get_ticks_usec()-start
				if not image.ok:
					h.check("decode "+str([file,record,frame]),true,image)
					return
				var rgba := decoder.rgba(image,colors,0,archive == 278)
				digest.update(image.indices)
				digest.update(rgba.rgba)
				image.erase("indices")
				digest.update(JSON.stringify(image).to_utf8_buffer())
				total += 1
				frame += 1
				if frame >= image.frame_count: break
	h.observations.frames = {"count":total,"decode_usec":elapsed,"digest":digest.finish().hex_encode()}
	h.check("return frames decoded",380,total)
	h.check("stock indices, RGBA and frame metadata","f3ba8ef950d6faf79413259eaa098de3de47a2928085ae00178724a960283abb",h.observations.frames.digest)

extends RefCounted
## Belongs to the staged or active LOC runtime, never its detached projection.
## Aborting the staging viewport drops the draft identities and every body.
const Policy = preload("res://scripts/data/placed_policy.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
const Flat = preload("res://scripts/loc/dungeon_traversal.gd")
const Clearance = preload("res://scripts/move/placed_clearance.gd")
var placement := Clearance.new()
var room := []
var host := ""
var region := ""
var establishment := ""
var rule := {}
var version := ""
var profile := {}
var clock := {}
var fixtures := {}
var rows := {}
var bodies := {}
var allocated := {}
var next_serial := 0
var revision := 0
var location_index := -1
var building_key := 0
var source := ""
var stock_parts := {}
var _images := preload("res://scripts/loc/dungeon_materials.gd").new()
var _pending := {}
var _timer := 0.0
var probe := {}

func failure(slot: String, reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_occupant","reason":"Room "+Policy.address(room)+" slot "+slot+": "+reason}

func set_building_key(ordinal: int, width: int, building: String) -> void:
	building_key = ((ordinal%width)<<16)+((ordinal/width)<<8)+building.trim_prefix("building-").to_int()
	if building_key==0: building_key = 1<<24

func prepare(loc: Node, stage: Dictionary, area: Dictionary, records: Dictionary, props: Dictionary) -> Dictionary:
	host = area.host
	room = [area.site,stage.ticket.request.layout,area.placement,area.building,area.instance]
	establishment = Policy.address(room.slice(0,4))
	var town := Buildings.site(loc.registry,host,area.site,area.placement)
	if town.get("layout")!=room[1]: return failure("room","missing settlement")
	region = town.region
	version = town.version
	rule = Buildings.Areas.building_policy(town,area.placement,area.building).get("access",{})
	if rule.is_empty(): return failure("room","missing establishment")
	var query: Dictionary = loc.registry.point_query("world.arrivals",{"op":"placed","host":host,"room":room,"region":region})
	if not query.ok: return failure("room","missing population policy")
	profile = query
	clock = Buildings.hours(loc.core,loc.core.gates.session,region,rule)
	if not clock.ok: return failure("room","calendar unavailable")
	var geo: Dictionary = loc.registry.query(Policy.Geo.DOMAIN,area.site.get_slice("#",0),area.site.get_slice("#",1))
	if not geo.ok: return failure("room","missing name region")
	location_index = int(geo.record.value.get("input",{}).get("ordinal",-1))
	var grid: Dictionary = stage.input.data.location_assembly.streets
	var ordinal: int = grid.blocks.find_custom(func(b):return b.id==area.placement)
	if ordinal<0: return failure("room","missing block occurrence")
	source = Policy.source(grid.blocks[ordinal])
	var ready := _fixtures(stage,props)
	if not ready.ok: return ready
	set_building_key(ordinal,int(grid.width),area.building)
	_images.classic = loc.layouts.classic
	_images.automatic = stage.materials.automatic
	_images.media = loc.layouts.media
	_images.ticket = loc.registry.content_ticket()
	var owner: RefCounted = loc.core.placed_people
	next_serial = owner.serial
	revision = owner.revision
	var keys := records.keys()
	keys.sort()
	var extras := []
	for key: String in profile.slots:
		var spec: Dictionary = profile.slots[key]
		if not records.has(spec.record): return failure(key,"missing source "+spec.record)
		if spec.get("extra",false): extras.append(key)
	extras.sort()
	keys.append_array(extras)
	for key: String in keys:
		var spec: Dictionary = profile.slots.get(key,{})
		var source: Dictionary = records[spec.get("record",key)]
		var binding: Dictionary = stage.bindings[area.placement+"/"+source.id]
		var result: Dictionary = owner.plan(self,key,spec,source)
		if not result.ok: return result
		var row: Dictionary = result.row
		row.anchor = binding.transform.origin
		row.identity = binding.identity
		row.record = source.id
		row.local = area.placement+"/"+key
		row.active = false
		row.point = row.anchor
		row.poses = []
		for offset: Array in spec.get("poses",[[0,0,0]]):
			row.poses.append(row.anchor+Vector3(offset[0],offset[1],offset[2]))
		var pixels := image(row.art)
		if not pixels.ok: return failure(key,"required image "+str(row.art)+" unavailable")
		if stage.body_nodes.size()>=stage.body_limit: return failure(key,"no physical capacity")
		var sprite := Flat.static_flat(stage.root,pixels,row.anchor)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = placement.shape
		shape.position = Vector3.UP*Clearance.HEIGHT*0.5
		shape.set_meta("scoped_record",row.local)
		body.add_child(shape)
		stage.root.add_child(body)
		body.position = row.anchor
		body.collision_layer = 0
		sprite.visible = false
		row.body = body
		row.sprite = sprite
		rows[key] = row
		bodies[body.get_instance_id()] = key
		stage.body_nodes[body.get_instance_id()] = body
	stock_parts = {}
	return {"ok":true}

func image(art: Variant) -> Dictionary:
	if art is Dictionary: return _images.exported_image(art)
	return _images.image(int(art[0]),int(art[1]),0)

func permitted(row: Dictionary) -> bool:
	var conditions: Array = row.spec.get("conditions",[])
	for flag: String in conditions:
		if row.flags.get(flag,false): return false
	if row.flags.get("hidden",false) or row.flags.get("ownership",false): return false
	if rule.type==18 and rule.faction!=0 and not row.flags.get("member",false): return false
	if row.spec.has("presence"):
		var hours: Array = row.spec.presence
		if clock.hour<hours[0] or clock.hour>=hours[1]: return false
	return true

func allowed(row: Dictionary) -> Array:
	if row.offset.is_empty(): return row.poses
	for i in row.spec.get("poses",[]).size():
		if Policy.N.equal_input(row.spec.poses[i],row.offset): return [row.poses[i]]
	return []

func pose(row: Dictionary, points: Array, landing := {}) -> Dictionary:
	var ignore: Array[RID] = [row.body.get_rid()]
	if not landing.is_empty(): ignore.append(landing.rid)
	var space: PhysicsDirectSpaceState3D = row.body.get_world_3d().direct_space_state
	var cause := "assigned pose unavailable"
	var peers := []
	for other: Dictionary in rows.values():
		if other.key!=row.key and other.active: peers.append(other.point)
	for point: Vector3 in points:
		if not landing.is_empty() and placement.overlaps_player(point,landing):
			cause = "occupied by player"
			continue
		cause = placement.reason(space,point,peers,ignore)
		if cause.is_empty(): return {"ok":true,"point":point}
	return failure(row.key,cause+" at "+str(points))

func fixture_status(root: Node3D = null, space := RID()) -> Dictionary:
	for key: String in fixtures:
		var entry: Dictionary = fixtures[key]
		if not is_instance_valid(entry.shape) or entry.shape.disabled or entry.shape.shape==null or not is_instance_valid(entry.body) or entry.shape.get_parent()!=entry.body or entry.shape.get_meta("scoped_record","")!=key or entry.body.collision_layer==0:
			return failure(key,"required furniture collision unavailable")
		if root!=null and (not root.is_ancestor_of(entry.body) or PhysicsServer3D.body_get_space(entry.body.get_rid())!=space):
			return failure(key,"required furniture collision unavailable")
	return {"ok":true}

func qualify(stage: Dictionary, mechanisms: Node) -> Dictionary:
	var ready := fixture_status()
	if not ready.ok: return ready
	placement.prepare(stage,mechanisms)
	# Required placements take precedence over optional decoration. Stable key
	# order puts the room’s own records before added slots within each tier.
	for required in [true,false]:
		for row: Dictionary in rows.values():
			if row.required!=required: continue
			stage.body_nodes.erase(row.body.get_instance_id())
			if not permitted(row): continue
			var checked := pose(row,allowed(row))
			if not checked.ok:
				if required: return checked
				continue
			apply(row,true,checked.point)
	return {"ok":true}

func apply(row: Dictionary, enabled: bool, point: Vector3) -> void:
	row.point = point
	row.active = enabled
	row.body.position = point
	row.body.force_update_transform()
	row.sprite.position = point+Vector3.UP*row.sprite.pixel_size*row.sprite.texture.get_height()*0.5
	row.body.collision_layer = 1 if enabled else 0
	row.sprite.visible = enabled
	_pending.erase(row.key)

func registered(root: Node3D, space: RID) -> bool:
	if not fixture_status(root,space).ok: return false
	for row: Dictionary in rows.values():
		if not is_instance_valid(row.body) or not is_instance_valid(row.sprite) or not root.is_ancestor_of(row.body) or not root.is_ancestor_of(row.sprite): return false
		if row.body.position!=row.point or row.body.get_child_count()!=1 or not row.body.get_child(0) is CollisionShape3D or row.body.get_child(0).shape!=placement.shape or row.body.get_child(0).disabled: return false
		if row.sprite.visible!=row.active or (row.body.collision_layer!=0)!=row.active or PhysicsServer3D.body_get_space(row.body.get_rid())!=space: return false
	return true

func project(scene: Dictionary) -> void:
	var building: Dictionary = scene.buildings[room[2]+"/"+room[3]]
	building.service_binding_ready = false
	scene.occupants = {}
	for row: Dictionary in rows.values():
		if not row.active: continue
		var service: bool = row.provider and not row.service.is_empty()
		if service: building.service_binding_ready = true
		scene.occupants[row.local] = {"identity":row.identity,"actor":row.actor,"slot":row.slot,"services":service,
			"faction":row.faction,"point":row.point,"service":row.service.get("id","") if service else ""}

func reconcile(row: Dictionary) -> void:
	if permitted(row)==row.active: _pending.erase(row.key)
	else: _pending[row.key] = true

func visible(row: Dictionary, foot: Vector3, camera: Camera3D) -> bool:
	var space: PhysicsDirectSpaceState3D = row.body.get_world_3d().direct_space_state
	var ignore: Array[RID] = [row.body.get_rid()]
	var width: float = row.sprite.texture.get_width()*row.sprite.pixel_size
	var height: float = row.sprite.texture.get_height()*row.sprite.pixel_size
	for y in [0.1,0.5,0.95]:
		for x in [0.0,-0.45,0.45]:
			var at: Vector3 = foot+Vector3.UP*height*y+camera.global_basis.x*width*x
			if not camera.is_position_in_frustum(at): continue
			if not probe.is_empty(): probe.sight += 1
			var ray := PhysicsRayQueryParameters3D.create(camera.global_position,at,1,ignore)
			if space.intersect_ray(ray).is_empty(): return true
	return false

func step(owner: RefCounted, dt: float, camera: Camera3D) -> void:
	_timer -= dt
	if _timer>0: return
	_timer = 0.15
	for key: String in _pending.keys():
		var row: Dictionary = rows[key]
		reconcile(row)
		if not _pending.has(key) or owner.held(row.actor): continue
		var wanted := permitted(row)
		var point: Vector3 = row.point
		if wanted:
			var checked := pose(row,allowed(row))
			if not checked.ok: continue
			point = checked.point
		if visible(row,point,camera) or not owner.bound(row): continue
		apply(row,wanted,point)
		owner.changed(row)

## Each candidate owns its compound shape index. Only detached facts leave LOC.
func _fixtures(stage: Dictionary, props: Dictionary) -> Dictionary:
	var rules: Dictionary = profile.furniture
	for record: String in profile.fixtures:
		if not props.has(record): return failure(record,"required furniture model missing")
	for record: String in props:
		var r: Dictionary = props[record]
		var spec: Dictionary = profile.fixtures.get(record,{})
		var model := int(r.get("model_id",-1))
		if not spec.is_empty() and r.get("resource",model)!=spec.model: return failure(record,"fixture model guard changed")
		var role: String = spec.get("role",Policy.classify(rules,model,rule.type) if r.get("object_type")==3 else "decoration")
		if role=="decoration": continue
		if role=="shop" and int(rule.type) not in rules.shops: return failure(record,"stock requires a shop")
		var key: String = room[2]+"/"+record
		var binding: Dictionary = stage.bindings[key]
		if not stage.fixture_shapes.has(key) or binding.solidity!="solid" or not binding.has("body") or not is_instance_valid(binding.body): return failure(record,"missing fixture collision")
		if spec.has("tint"):
			var visual: Node = binding.node.get_child(0)
			if not visual is MeshInstance3D: return failure(record,"tint requires a mesh surface")
			var overlay := StandardMaterial3D.new()
			overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			overlay.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			overlay.albedo_color = Color(spec.tint)
			visual.material_overlay = overlay
		var id: String = Policy.fixture_id(room,spec.get("id",record))
		var facts := {"id":id,"room":room,"record":record,"establishment":establishment,"role":role}
		match role:
			"reading":
				facts["work"] = spec.get("work",rules.work)
				facts["members"] = spec.get("members",int(rule.type) in rules.members)
			"shop": facts["stock"] = id+"|"+spec.get("stock","stock")
			_: facts["container"] = spec.get("container","household")
		fixtures[key] = {"shape":stage.fixture_shapes[key],"body":binding.body,"bounds":binding.bounds,"model":model,"facts":facts}
	return {"ok":true}

func fixture(hit: Dictionary) -> Dictionary:
	var key := preload("res://scripts/loc/dungeon_assembly.gd")._hit_record(hit.collider,hit.shape)
	var row: Dictionary = fixtures.get(key,{})
	if row.is_empty() or row.body!=hit.collider: return {}
	return row.facts

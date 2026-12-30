extends RefCounted
## One representation per lease. The interaction trigger never impedes player
## movement. Retiring a town releases its entire pool and all decoded images.
const Visuals = preload("res://scripts/av/enemy_visuals.gd")
const Camera = preload("res://scripts/av/view_camera.gd")
var _shell: WeakRef
var _images := {}
var _loading := {}
var _faces := {}
var _spare := []
var live := {}
var _bindings := {}
var _ticket := -1
var failure := ""

func bind(shell: RefCounted) -> void:
	_shell = weakref(shell)

func clear() -> void:
	for id: String in live.keys(): release(id)
	for item: Dictionary in _spare: item.area.free()
	_spare.clear()
	_faces.clear()
	_images.clear()
	_loading = {}
	_ticket = -1
	failure = ""

func preparing() -> bool:
	return not _loading.is_empty()

func cancel() -> void:
	_loading = {}

func prepare(person: Dictionary, budget := 32) -> bool:
	var providers: RefCounted = _shell.get_ref().host.controller.providers
	var ticket: int = providers.definitions.content_ticket()
	if ticket<0 or (_ticket!=-1 and ticket!=_ticket): return false
	_ticket = ticket
	var art: RefCounted = providers.classic
	var portrait := int(person.portrait)
	if not _faces.has(portrait): _faces[portrait] = art.civilian_portrait(portrait)
	if not _faces[portrait].ok:
		failure = "TFAC00I0.RCI record "+str(portrait)
		return false
	var archive := int(person.archive)
	if _images.has(archive): return not _images[archive].is_empty()
	if _loading.get("archive")!=archive: _loading = {"archive":archive,"records":[],"frames":[]}
	var records: Array = _loading.records
	for direction in range(records.size(),6):
		var record := 15 if direction==5 and archive==399 else direction
		var frames: Array = _loading.frames
		var count := 4 if direction<5 else (1 if archive==399 else 2)
		for frame in range(frames.size(),count):
			if budget<=0: return false
			budget -= 1
			var read: Dictionary = art.civilian_frame(archive,record,frame)
			if not read.ok or read.metadata.frames!=count:
				_images[archive] = []
				cancel()
				failure = "TEXTURE.%03d record %d frame %d" % [archive,record,frame]
				return false
			var m: Dictionary = read.metadata
			var size := Vector2(m.width+int(m.width*m.scale_x/256.0),m.height+int(m.height*m.scale_y/256.0))*0.025
			if size.x<=0 or size.y<=0 or size.x>4 or size.y>4:
				failure = "TEXTURE.%03d invalid sprite size" % archive
				_images[archive] = []
				cancel()
				return false
			frames.append({"texture":ImageTexture.create_from_image(read.resource.image),"size":size})
		records.append(frames)
		_loading.frames = []
	_images[archive] = records
	cancel()
	return true

func _instance() -> Dictionary:
	if not _spare.is_empty(): return _spare.pop_back()
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 0
	area.monitoring = false
	var holder := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.84
	holder.shape = shape
	holder.position.y = 0.92
	area.add_child(holder)
	var sprite := Sprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = 1.0
	sprite.shaded = false
	area.add_child(sprite)
	return {"area":area,"sprite":sprite}

func admit(token: Dictionary, person: Dictionary, foot: Vector3) -> void:
	var shell: RefCounted = _shell.get_ref()
	var item := _instance()
	var area: Area3D = item.area
	area.hide()
	# The camera moves between replaceable render targets. Keep the lease
	# in their shared World3D until the population owner releases it.
	shell.host.add_child(area)
	area.top_level = true
	area.global_position = foot
	area.collision_layer = shell.core.interactions.TARGET_LAYER
	item.merge({"token":token,"records":_images[int(person.archive)],"time":0.0,"record":-1,"frame":-1,"walking":false},true)
	_bindings[area.get_instance_id()] = token
	live[token.actor] = item

func release(actor: String) -> void:
	var item: Dictionary = live[actor]
	var area: Area3D = item.area
	live.erase(actor)
	_bindings.erase(area.get_instance_id())
	area.collision_layer = 0
	area.hide()
	area.get_parent().remove_child(area)
	item.sprite.texture = null
	_spare.append({"area":area,"sprite":item.sprite})

func binding(collider: Object) -> Dictionary:
	return _bindings.get(collider.get_instance_id(),{}).duplicate()

func place(actor: String, foot: Vector3) -> void:
	var area: Area3D = live[actor].area
	if area.global_position!=foot:
		area.global_position = foot
		area.force_update_transform()

func render(poses: Dictionary, dt: float) -> void:
	if live.is_empty(): return
	var camera: Camera3D = Camera.resolve(_shell.get_ref().host.get_viewport())
	if camera==null: return
	var eye := camera.global_position
	var back := camera.global_basis.z
	for actor: String in live:
		var item: Dictionary = live[actor]
		var pose: Dictionary = poses[actor]
		var area: Area3D = item.area
		if pose.walking!=item.walking:
			item.time = 0.0
			item.walking = pose.walking
		item.time = fmod(item.time+dt,2.0)
		# Keep animation phase and the trigger current, but skip view
		# submissions for sprites entirely behind the camera.
		var toward := eye-area.global_position
		if item.record>=0 and toward.dot(back)<-4.0: continue
		var direction := Visuals.orientation(pose.facing,toward) if pose.walking else 5
		var record := 8-direction if direction>4 and pose.walking else direction
		var frames: Array = item.records[record]
		var frame := int(item.time*(4 if pose.walking else 1))%frames.size()
		var sprite: Sprite3D = item.sprite
		var flip: bool = pose.walking and direction>4
		if sprite.flip_h!=flip: sprite.flip_h = flip
		if record==item.record and frame==item.frame: continue
		item.record = record
		item.frame = frame
		var image: Dictionary = frames[frame]
		sprite.texture = image.texture
		sprite.scale = Vector3(image.size.x/image.texture.get_width(),image.size.y/image.texture.get_height(),1)
		sprite.position.y = image.size.y/2.0
		area.show()

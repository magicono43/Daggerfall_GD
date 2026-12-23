extends Node3D
## Scene-only remains. No collision/target/pickup, clocks, RNG or inventory work.
var _core: WeakRef
var resources := preload("res://scripts/av/enemy_visual_resources.gd").new()
var instances := {}
var preferences: RefCounted
var notices := {}
var diagnostic_labels := false
signal visible_death(actor: String)
func bind(core: RefCounted, providers: RefCounted) -> void:
	_core = weakref(core)
	core.corpses.attach_visuals(self)
	core.corpses.repositioned.connect(_reposition)
	core.corpses.remains_released.connect(_released)
	resources.definitions = providers.definitions; resources.classic = providers.classic; resources.media = providers.media
	preferences = providers.combat_preferences
	core.retiring.connect(retire_scope)
func _reposition(actor: String, corpse: String, point: Vector3) -> void:
	if instances.has(actor) and instances[actor].corpse == corpse:
		instances[actor].root.global_position = _core.get_ref().world.spatial.translation+point

## The visit can end while the session and camera stay live. The next
## roster no longer includes this death, so release its marker immediately.
func _released(actor: String, corpse: String) -> void:
	notices.erase(corpse)
	if not instances.has(actor) or instances[actor].corpse != corpse: return
	var root: Node3D = instances[actor].root
	instances.erase(actor)
	root.free()

func _process(_seconds: float) -> void: synchronize()
func synchronize() -> void:
	if _core == null: return
	var core: RefCounted = _core.get_ref()
	if core == null: return
	var scope: String = core.snapshot().session
	for s: Dictionary in core.corpses.presentation_roster(scope):
		var geometry: Dictionary = core.enemies.placement.assembly.readiness(s.source.layout_ticket)
		if not geometry.get("activated",false):
			if instances.has(s.actor): instances[s.actor].root.free(); instances.erase(s.actor)
			continue
		if s.placement.is_empty(): continue
		if not instances.has(s.actor): _create(s)
		if not instances.has(s.actor): continue
		var instance: Dictionary = instances[s.actor]
		instance.label.text = "Empty remains" if s.ready and s.empty else "Remains" if s.ready else "Remains · unavailable" if s.state == "failed-with-recovery" else "Remains · preparing"
		instance.label.modulate = Color("e8d6ac") if s.ready else Color("e5be83")
		instance.label.visible = diagnostic_labels
		if s.ready and not core._save_capture and not notices.has(s.corpse):
			# Optional finalized text consumes a retained observation identity even
			# when disabled/offscreen; scene reconstruction cannot replay it.
			notices[s.corpse] = true
			if core.corpses.claim_finalized_text(self,scope,s.actor) and preferences.value(preferences.DEATH_TEXT) and instance.root.is_visible_in_tree():
				var camera := preload("res://scripts/av/view_camera.gd").resolve(get_viewport())
				if camera != null and camera.is_position_in_frustum(instance.root.global_position):
					var space: PhysicsDirectSpaceState3D = core.enemies.placement.assembly.placement_space(s.source.layout_ticket)
					if space != null and space.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position,instance.root.global_position+Vector3.UP*0.05)).is_empty():
						visible_death.emit(s.actor)
func _create(s: Dictionary) -> void:
	var root := Node3D.new(); root.name = "Remains"
	var selected: String = s.policy.variants.get(s.source.get("variant",""),s.policy.art)
	if s.source.get("gender","") == "female" and not s.policy.female.is_empty(): selected = s.policy.female
	resources._ticket = resources.definitions.content_ticket()
	var art: Dictionary = resources.image(selected) if not selected.is_empty() else {"ok":false,"kind":"declared-generic"}
	if art.get("ok",false):
		var sprite := Sprite3D.new()
		sprite.texture = art.texture; sprite.pixel_size = art.size.x/float(art.texture.get_width())
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.scale.y = art.size.y/(float(art.texture.get_height())*sprite.pixel_size)
		sprite.position = Vector3((0.5-art.pivot.x)*art.size.x,(art.pivot.y-0.5)*art.size.y,0)
		root.add_child(sprite)
	else:
		# An intentionally neutral cloth/stone-like mound, no false species art.
		var mesh := MeshInstance3D.new(); var mound := SphereMesh.new()
		mound.radius = float(s.policy.radius); mound.height = float(s.policy.height)
		mesh.mesh = mound
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("807363"); material.roughness = 1.0
		mesh.material_override = material; root.add_child(mesh)
	var label := Label3D.new(); label.font_size = 28; label.pixel_size = 0.004
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; label.position.y = 0.45
	label.outline_size = 8; label.no_depth_test = false; root.add_child(label)
	add_child(root)
	root.global_position = _core.get_ref().world.spatial.translation+Vector3(s.placement.position[0],s.placement.position[1],s.placement.position[2])
	var core: RefCounted = _core.get_ref()
	if not core.corpses.current(s.session,s.actor): root.free(); return
	instances[s.actor] = {"root":root,"label":label,"art":selected,"fallback":not art.get("ok",false),"corpse":s.corpse}
func retire_scope(_scope: String) -> void:
	for instance: Dictionary in instances.values(): instance.root.free()
	instances.clear(); notices.clear(); resources.clear()

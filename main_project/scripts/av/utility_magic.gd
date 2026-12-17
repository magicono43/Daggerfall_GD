extends Node3D
## Derived source-owned lights and authorized detector proxies. No collision,
## targeting authorization, perception draws or saved scene/material handles.
signal light_activity(scope: String, active: bool)
var core: RefCounted
var shell: RefCounted
var lights := {}
var auras := {}
var markers := {}
var diagnostics := {}
var _scope := ""
var _stamp := -1
var _next_query := -1
var _subjects := []
var _canvas: CanvasLayer
var _panel: Control
var _status: Label
func bind(owner: RefCounted, session: RefCounted) -> void:
	core = owner; shell = session
	_canvas = CanvasLayer.new(); _canvas.layer = 2; add_child(_canvas)
	_panel = Control.new(); _panel.mouse_filter = Control.MOUSE_FILTER_IGNORE; _panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _canvas.add_child(_panel)
	_status = Label.new(); _status.text = "Detection unavailable"; _status.position = Vector2(16,42); _status.mouse_filter = Control.MOUSE_FILTER_IGNORE; _status.hide(); _panel.add_child(_status)
	core.retiring.connect(retire)
func retire(scope: String) -> void:
	if scope != _scope: return
	for directory: Dictionary in [lights,auras,markers]:
		for node: Node in directory.values(): node.free()
		directory.clear()
	_scope = ""; _subjects.clear(); diagnostics.clear(); _stamp = -1; _next_query = -1
	if is_instance_valid(_status): _status.hide()
func refresh() -> void:
	if core == null or not core.snapshot().ready or shell.view_camera == null: return
	var scope: String = core.snapshot().session
	if _scope != scope: retire(_scope); _scope = scope
	var utility: RefCounted = core.timed_effects.utility
	var now: int = core.sensing._elapsed
	if _stamp != core.timed_effects._revision or now >= _next_query:
		var projected: Dictionary = utility.presentation(scope,core.player_actor)
		if not projected.ok:
			diagnostics["detector"] = projected; _subjects.clear()
			_status.show()
		else:
			diagnostics.erase("detector"); _subjects = projected.subjects
			_status.hide()
			_next_query = now+int(projected.refresh_ms)*1000000
		_stamp = core.timed_effects._revision
	var had_lights := not lights.is_empty()
	var alive := {}
	for actor: String in core.timed_effects._states:
		var projected: Dictionary = _light_projection(actor)
		if not projected.ok or projected.lights.is_empty(): continue
		var light: Dictionary = projected.lights[0]
		var position: Vector3
		var forward := Vector3.ZERO
		if actor == core.player_actor:
			position = shell.view_camera.global_position-Vector3.UP*0.3
			forward = -shell.view_camera.global_basis.z*float(light.profile.offset)
		else:
			var npc: Dictionary = core.enemies.sensory_actor(scope,actor,true)
			if not npc.ok: continue
			var pose: Dictionary = core.sensing._pose(actor,npc.layout_ticket)
			if not pose.ok: continue
			position = pose.eye
		alive[actor] = true
		if not lights.has(actor): lights[actor] = _light()
		var node: Node3D = lights[actor]
		var desired: Vector3 = position+forward
		if forward.length_squared() > 0:
			var ray := PhysicsRayQueryParameters3D.create(position,desired)
			var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty(): desired = hit.position+hit.normal*0.08
		node.global_position = desired
		var p: Dictionary = light.profile
		var color := Color(p.color[0],p.color[1],p.color[2])
		var emitter: OmniLight3D = node.get_child(0)
		emitter.light_color = color; emitter.light_energy = p.energy; emitter.omni_range = p.range
		node.get_child(1).visible = p.appearance == "candle"
		node.get_child(1).get_child(1).material_override.albedo_color = color
	for actor: String in lights.keys():
		if not alive.has(actor): lights[actor].free(); lights.erase(actor)
	if had_lights != (not lights.is_empty()): light_activity.emit(scope,not lights.is_empty())
	_render_subjects()
func _light_projection(actor: String) -> Dictionary:
	var t: RefCounted = core.timed_effects
	var records: Dictionary = t._states.get(actor,{})
	for id: String in t.effective_ids(records):
		if records[id].model.action == "light": return {"ok":true,"lights":[{"source":id,"profile":records[id].model.light}]}
	return {"ok":true,"lights":[]}
func _light() -> Node3D:
	var root := Node3D.new(); add_child(root)
	var emitter := OmniLight3D.new(); emitter.shadow_enabled = true; root.add_child(emitter)
	var candle := Node3D.new(); root.add_child(candle)
	var wax := MeshInstance3D.new(); var cylinder := CylinderMesh.new(); cylinder.top_radius = 0.018; cylinder.bottom_radius = 0.022; cylinder.height = 0.08; wax.mesh = cylinder
	var wax_material := StandardMaterial3D.new(); wax_material.albedo_color = Color(0.85,0.75,0.5); wax.material_override = wax_material; candle.add_child(wax)
	var flame := MeshInstance3D.new(); var sphere := SphereMesh.new(); sphere.radius = 0.012; sphere.height = 0.04; flame.mesh = sphere; flame.position.y = 0.06
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = material; candle.add_child(flame)
	return root
func _render_subjects() -> void:
	var alive := {}; var compass := {}
	var camera: Camera3D = shell.view_camera
	var viewport_size: Vector2 = shell.host.get_viewport().get_visible_rect().size
	for subject: Dictionary in _subjects:
		var key: String = subject.id+"/"+subject.category
		var color := Color(subject.color[0],subject.color[1],subject.color[2],0.5)
		if "aura" in subject.presentations:
			alive[key] = true
			if not auras.has(key):
				var mesh := MeshInstance3D.new(); var sphere := SphereMesh.new(); sphere.radius = 0.22; sphere.height = 0.44; mesh.mesh = sphere
				var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; material.no_depth_test = true; material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mesh.material_override = material; add_child(mesh); auras[key] = mesh
			auras[key].global_position = subject.position; auras[key].material_override.albedo_color = color
		if "compass" in subject.presentations:
			compass[key] = true
			if not markers.has(key):
				var label := Label.new(); label.text = "◆"; label.mouse_filter = Control.MOUSE_FILTER_IGNORE; _panel.add_child(label); markers[key] = label
			var delta: Vector3 = subject.position-camera.global_position
			var local: Vector3 = camera.global_basis.inverse()*delta
			var angle := atan2(local.x,-local.z)
			markers[key].position = Vector2(viewport_size.x*0.5+angle/PI*viewport_size.x*0.25,18)
			markers[key].modulate = Color(color.r,color.g,color.b,1)
	for directory: Dictionary in [auras,markers]:
		var present: Dictionary = alive if is_same(directory,auras) else compass
		for key: String in directory.keys():
			if not present.has(key): directory[key].free(); directory.erase(key)

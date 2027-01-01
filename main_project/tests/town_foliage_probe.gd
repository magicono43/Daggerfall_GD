extends RefCounted
## Disposable controls. Both draws share one buffer. The far child keeps
## it alive when the near node drops its reference. Leave light masks alone.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const DOMAIN := "av.world-presentation"
const PROFILE := "classic-scenery-504-12"

static func install_boards(mods: RefCounted, invalid: bool, lighting := false) -> bool:
	var folder: String = mods.root.path_join("Mods/Grove")
	var manifest := {"manifest_version":1,"id":"grove","version":"1.0.0","name":"Grove",
		"content":["winter.json","camera.json"],"capabilities":["data.world-presentation-v1"]}
	var selector := {"schema":"world-presentation-v1","kind":"scenery","archive":505,"record":12,
		"profile":PROFILE,"provenance":{"source":"Test winter substitution"}}
	if not Mods._put(folder.path_join("mod.json"),manifest): return false
	if not Mods._put(folder.path_join("winter.json"),Mods.envelope(DOMAIN,"catalog","add",[{"id":"winter-tree","value":selector}])): return false
	var patch := {"facing":"camera","size":[6,7]}
	if not Mods._put(folder.path_join("camera.json"),Mods.envelope(DOMAIN,"catalog","patch",[{"id":PROFILE,"value":patch}])): return false
	var loose := {"size":[0 if invalid else 12,7]}
	if lighting:
		loose.nature_unlit = true
		if not Mods._put(mods.root.path_join("Overrides/palette.json"),_tint([0.3,1,0.3])): return false
	if not Mods._put(mods.root.path_join("Overrides/size.json"),Mods.envelope(DOMAIN,"catalog","patch",[{"id":PROFILE,"value":loose}])): return false
	return Mods._enable(mods,"grove")

## Count bindings once outside the street timing samples. These are resident
## placements, not a claim that every quad survived culling or depth testing.
static func street(h, selected: String) -> void:
	var coverage: RefCounted = h.core.world.residency._window.coverage
	var profiles := {}
	var batches := 0
	var early_batches := 0
	var sizes := {}
	for ref_: WeakRef in coverage._views.values():
		var art: RefCounted = ref_.get_ref()
		if art == null: continue
		for group in art.scenery:
			for id in group.view._batches:
				var batch: MultiMeshInstance3D = group.view._batches[id].node
				batches += 1
				if batch.multimesh.mesh.material.render_priority==Material.RENDER_PRIORITY_MIN:
					early_batches += 1
				profiles[id] = profiles.get(id,0)+batch.multimesh.instance_count
				if id==PROFILE: sizes[batch.multimesh.mesh.size] = true
	var fallback := 0
	var sites := 0
	var trees := 0
	var protected_sites := 0
	var camera_sites := 0
	for binding: RefCounted in coverage.active.values():
		if not is_instance_valid(binding.scenery) or binding.scenery.has_meta("combined"): continue
		for batch: MultiMeshInstance3D in binding.scenery.get_children():
			fallback += 1
			sites += batch.multimesh.instance_count
			var art: Material = batch.multimesh.mesh.material
			if art is ShaderMaterial and art.render_priority==Material.RENDER_PRIORITY_MIN:
				protected_sites += batch.multimesh.instance_count
				if not art.get_shader_parameter("fixed_y"): camera_sites += batch.multimesh.instance_count
			if batch.multimesh.mesh==binding.art.trees.get(12):
				trees += batch.multimesh.instance_count
				sizes[batch.multimesh.mesh.size] = true
	h.observations.street_art = {"town":profiles,"batches":batches,"early_batches":early_batches,"fallback":fallback,"sites":sites}
	if not selected.begins_with("snapshot-boards"): return
	h.check("town cutouts resolve before transparency",true,batches>0 and early_batches==batches)
	var registry: RefCounted = h.host.controller.providers.definitions
	var row: Dictionary = registry.query(DOMAIN,"catalog",PROFILE).record
	var recovered := selected=="snapshot-boards-invalid"
	h.observations.street_art.record12 = [trees,sizes.keys(),row.fields.size.provider]
	h.check("camera profile and size provider",["grove","grove" if recovered else "@loose"],[row.fields.facing.provider,row.fields.size.provider])
	h.check("street and fallback both bound",true,profiles.get(PROFILE,0)>0 and trees>0)
	h.check("same winning size",[Vector2(6 if recovered else 12,7)],sizes.keys())
	h.check("all cutouts resolve first, only substituted plants face camera",[sites,trees],[protected_sites,camera_sites])

static func release_street(h) -> void:
	var window: RefCounted = h.core.world.residency._window
	var material: WeakRef = weakref(window.coverage.active[window._center].art.trees[12].material)
	window = null
	await h.return_title()
	await h.frames(3)
	h.check("street material released",true,material.get_ref()==null)

static func _tint(rgb: Array) -> Dictionary:
	return Mods.envelope(DOMAIN,"catalog","patch",[{"id":"exterior-woodlands","value":{"tint":{"winter":rgb}}}])

static func install(mods: RefCounted, selected: String) -> bool:
	var folder: String = mods.root.path_join("Mods/Grove")
	var manifest := {"manifest_version":1,"id":"grove","version":"1.0.0","name":"Grove",
		"content":["trees.json"],"capabilities":["data.world-presentation-v1"]}
	if not Mods._put(folder.path_join("mod.json"),manifest): return false
	if not Mods._put(folder.path_join("trees.json"),_tint([0,1,0])): return false
	var tint := [3,0,0] if selected=="snapshot-invalid" else [1,0,0]
	if not Mods._put(mods.root.path_join("Overrides/tint.json"),_tint(tint)): return false
	return Mods._enable(mods,"grove")

func _check_tint(h, label: String, bank: Dictionary) -> void:
	var registry: RefCounted = h.host.controller.providers.definitions
	var row: Dictionary = registry.query(DOMAIN,"catalog","exterior-woodlands").record
	var field: String = row.fields.get("tint",{}).get("provider","")
	var expected: String = {"snapshot-invalid":"grove","snapshot-tint":"@loose"}.get(mode,"")
	var color: Color = {"grove":Color.GREEN,"@loose":Color.RED}.get(expected,Color.WHITE)
	var near: ShaderMaterial = bank.combined.material
	var far: ShaderMaterial = bank.distant
	h.observations[label].art = [field,bank.selection.nature,bank.selection.tint,near.get_shader_parameter("tint"),far.get_shader_parameter("tint")]
	h.check(label+" tint winner",true,field==expected and registry.preparation_gate().kind=="locked" and bank.selection.nature==505)
	h.check(label+" live atlas",true,near.get_shader_parameter("sheet")==far.get_shader_parameter("sheet") and near.get_shader_parameter("tint")==color and far.get_shader_parameter("tint")==color)

var mode := ""
var masked := 0

func _mask(node: Node) -> void:
	if not node is MultiMeshInstance3D: return
	if not node.get_parent().has_meta("combined"): return
	if mode=="snapshot-ground": node.hide()
	elif mode=="snapshot-far": node.multimesh = null
	masked += 1

func begin(h, selected: String) -> void:
	mode = selected
	if mode not in ["snapshot-ground","snapshot-far"]:
		# Do not approach the formerly failing view on the old depth path.
		var window: RefCounted = h.core.world.residency._window
		var bank: Dictionary = window.coverage.active[window._center].art
		h.check("binary foliage resolves first",true,bank.combined.material!=null and bank.combined.material.render_priority==Material.RENDER_PRIORITY_MIN)
		return
	h.host.get_tree().node_added.connect(_mask)
	for b: RefCounted in h.core.world.residency._window.coverage.active.values():
		if not is_instance_valid(b.scenery): continue
		for sector in b.scenery.get_children(): _mask(sector)

func finish(h) -> void:
	var tree: SceneTree = h.host.get_tree()
	if tree.node_added.is_connected(_mask): tree.node_added.disconnect(_mask)
	h.observations.masked = masked

func inspect(h, label: String) -> void:
	var window: RefCounted = h.core.world.residency._window
	var camera: Camera3D = h.shell.view_camera
	var near := 0
	var far := 0
	var sectors := 0
	var nearby := []
	for b: RefCounted in window.coverage.active.values():
		if not is_instance_valid(b.scenery) or not b.scenery.has_meta("combined"): continue
		for sector in b.scenery.get_children():
			sectors += 1
			if sector.is_visible_in_tree() and sector.multimesh!=null: near += 1
			var child: MultiMeshInstance3D = sector.get_child(0)
			if child.is_visible_in_tree() and child.multimesh!=null: far += 1
		var origin: Vector3 = b.scenery.global_position+b._position(0,0,0)
		if absf(origin.x-camera.global_position.x)>840 or absf(origin.z-camera.global_position.z)>840: continue
		for index in b.cell.detail.groups.size():
			for p: Vector4 in b.cell.detail.groups[index]:
				var delta := origin+Vector3(p.x,p.y-p.w,p.z)-camera.global_position
				if absf(delta.x)>17 or absf(delta.z)>17: continue
				var mesh: QuadMesh = b.art.trees[index+1]
				nearby.append([index+1,delta,mesh.size,mesh.center_offset])
	h.observations[label] = {"near":near,"far":far,"sectors":sectors,"nearby":nearby,
		"eye":camera.global_position,"basis":camera.global_basis,"fov":camera.fov,"near_clip":camera.near}
	_check_tint(h,label,window.coverage.active[window._center].art)
	h.check(label+" active sector passes",true,sectors>0 and near==(0 if mode in ["snapshot-ground","snapshot-far"] else sectors) and far==(0 if mode=="snapshot-ground" else sectors))

extends RefCounted
## Untimed rendering inventory for the focused ordinary crowd course.
static func snapshot(host: Node, viewports: Array) -> Dictionary:
	var result := {"loaded_meshes":0,"loaded_surfaces":0,"loaded_triangles":0,"unique_meshes":0,"unique_shaders":0,"atlas_opaque":0,"atlas_cutout":0,"atlas_blended":0,"lights":0,"shadow_lights":0,"viewports":{}}
	var meshes := {}; var shaders := {}
	for node: MeshInstance3D in host.find_children("*","MeshInstance3D",true,false):
		if node.mesh == null: continue
		result.loaded_meshes += 1; meshes[node.mesh.get_instance_id()] = true
		result.loaded_surfaces += node.mesh.get_surface_count()
		for surface in node.mesh.get_surface_count():
			if node.mesh is ArrayMesh:
				var indices: int = node.mesh.surface_get_array_index_len(surface)
				result.loaded_triangles += (indices if indices > 0 else node.mesh.surface_get_array_len(surface))/3
			var material: Material = node.get_active_material(surface)
			if material is ShaderMaterial and material.shader != null: shaders[material.shader.get_instance_id()] = true
		if node.has_meta("world_palette"):
			var palette: Dictionary = node.get_meta("world_palette")
			if palette.blended: result.atlas_blended += 1
			elif palette.alpha_modes.has(Image.ALPHA_BIT): result.atlas_cutout += 1
			else: result.atlas_opaque += 1
	for light: Light3D in host.find_children("*","Light3D",true,false):
		result.lights += 1; result.shadow_lights += int(light.shadow_enabled)
	result.unique_meshes = meshes.size(); result.unique_shaders = shaders.size()
	for viewport: Viewport in viewports:
		if viewport == null: continue
		var visible := {}; var shadow := {}
		for info in [["objects",RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME],["primitives",RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME],["draw_calls",RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]]:
			visible[info[0]] = RenderingServer.viewport_get_render_info(viewport.get_viewport_rid(),RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,info[1])
			shadow[info[0]] = RenderingServer.viewport_get_render_info(viewport.get_viewport_rid(),RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW,info[1])
		result.viewports[str(viewport.name)] = {"visible":visible,"shadow":shadow}
	return result

static func compare(host: Node, composition: Node, driver: Node, visuals: Node, folder: String) -> Dictionary:
	var preview_mode: int = composition.world_only.render_target_update_mode
	composition.world_only.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var reference = preload("res://tests/world_atlas_reference.gd")
	var frozen := []
	for node in host.find_children("*","Node",true,false):
		if node.get_script() == preload("res://scripts/av/world_billboards.gd") or node == driver or node == visuals:
			frozen.append([node,node.is_processing()]); node.set_process(false)
	var entries := []; var seen := {}
	var preset: Dictionary = host.controller.providers.world_materials.definition(host.controller.providers.world_materials.selected,"preset").value
	for node: MeshInstance3D in host.find_children("*","MeshInstance3D",true,false):
		if not node.has_meta("world_palette"): continue
		var material: ShaderMaterial = node.get_active_material(0)
		if seen.has(material.get_instance_id()): continue
		seen[material.get_instance_id()] = true
		entries.append({"material":material,"shader":material.shader,"parameters":reference.parameters(material),"reference":reference.shader(node.get_meta("world_palette"),preset,material.shader.code.contains("normal_layers"))})
	for index in 5: await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var actual: Image = composition.world_only.get_texture().get_image()
	for entry in entries: reference.apply(entry.material,entry.reference,entry.parameters)
	for index in 5: await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var old: Image = composition.world_only.get_texture().get_image()
	for entry in entries: reference.apply(entry.material,entry.shader,entry.parameters)
	for index in 5: await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var restored: Image = composition.world_only.get_texture().get_image()
	actual.save_png(folder.path_join("world-optimized.png")); old.save_png(folder.path_join("world-reference.png"))
	for item in frozen:
		if is_instance_valid(item[0]): item[0].set_process(item[1])
	composition.world_only.render_target_update_mode = preview_mode
	return {"ok":not entries.is_empty() and actual.get_data() == old.get_data() and actual.get_data() == restored.get_data(),"materials":entries.size(),"pixels":actual.get_width()*actual.get_height(),"equal":actual.get_data() == old.get_data(),"restored":actual.get_data() == restored.get_data()}

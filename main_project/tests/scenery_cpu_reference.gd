extends RefCounted
## Independent AV-002 raster control. Install on a held view only. New native
## buffers, original CPU vertex program and unconditional per-placement writes.
const Billboards = preload("res://scripts/av/world_billboards.gd")

static func install(node: Node3D, camera: Vector3, camera_basis: Basis) -> Dictionary:
	var originals := {}
	var preset: Dictionary = node.resources.definition(node.resources.selected,"preset").value
	var filtering := "filter_nearest" if preset.filter == "nearest" else "filter_linear_mipmap_anisotropic"
	for id in node._batches:
		var profile: Dictionary = node._profiles[id].value
		var batch: MultiMeshInstance3D = node._batches[id].node
		var original: MultiMesh = batch.multimesh
		originals[batch] = original
		var shader := Shader.new()
		shader.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2DArray frames : source_color, "+filtering+", repeat_disable; varying flat float frame; void vertex() { frame = INSTANCE_CUSTOM.x; } void fragment() { vec4 pixel = texture(frames,vec3(UV,frame)); if (pixel.a < 0.5) { discard; } ALBEDO = pixel.rgb; }"
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("frames",original.mesh.material.get_shader_parameter("frames"))
		var mesh := QuadMesh.new()
		mesh.size = Vector2(profile.size[0],profile.size[1])
		mesh.center_offset = Vector3((0.5-profile.pivot[0])*profile.size[0],(profile.pivot[1]-0.5)*profile.size[1],0)
		mesh.material = material
		var control := MultiMesh.new()
		control.transform_format = MultiMesh.TRANSFORM_3D
		control.use_custom_data = true
		control.mesh = mesh
		control.instance_count = original.instance_count
		batch.multimesh = control
	reference_render(node,camera,camera_basis)
	return originals

static func restore(originals: Dictionary) -> void:
	for batch: MultiMeshInstance3D in originals: batch.multimesh = originals[batch]

static func reference_render(node: Node3D, camera: Vector3, camera_basis: Basis) -> void:
	var camera_facing := camera_basis.orthonormalized()
	var up: Vector3 = (node.global_basis.inverse()*Vector3.UP).normalized()
	for id: String in node._instances:
		var instance: Dictionary = node._instances[id]
		var value: Dictionary = node._profiles[instance.profile].value
		var frame: int = Billboards.frame(value,node.elapsed,id,instance.profile)
		var position: Vector3 = instance.anchor-node._origin
		if instance.path == "independent":
			var sprite: Sprite3D = instance.sprite
			sprite.position = position; sprite.visible = instance.visible
			sprite.texture = instance.textures[frame]
			var pixels := sprite.texture.get_size()
			sprite.pixel_size = value.size[1]/pixels.y
			sprite.scale = Vector3(value.size[0]/pixels.x/sprite.pixel_size,1,1)
			sprite.offset = Vector2((0.5-value.pivot[0])*pixels.x,(value.pivot[1]-0.5)*pixels.y)
		else:
			var basis := camera_facing
			if value.facing == "fixed-y":
				var toward: Vector3 = camera-position; toward -= up*toward.dot(up)
				basis = Basis.looking_at(-toward.normalized(),up) if toward.length_squared() > 0.000001 else Basis.IDENTITY
			if not instance.visible: basis = basis.scaled(Vector3.ZERO)
			instance.batch.multimesh.set_instance_transform(instance.index,Transform3D(basis,position))
			instance.batch.multimesh.set_instance_custom_data(instance.index,Color(frame,0,0,1))

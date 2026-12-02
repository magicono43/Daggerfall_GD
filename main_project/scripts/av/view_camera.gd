extends RefCounted
## Read-only bridge for geometry that remains in the root World3D while its
## actual display camera renders through a child viewport. Never supplies aim.
const KEY := "av_display_camera"
static func bind(viewport: Viewport, owner: Node, camera: Camera3D) -> void:
	viewport.set_meta(KEY,{"owner":weakref(owner),"camera":weakref(camera)})
static func unbind(viewport: Viewport, owner: Node) -> void:
	var binding: Dictionary = viewport.get_meta(KEY,{})
	if binding.get("owner") is WeakRef and binding.owner.get_ref() == owner: viewport.remove_meta(KEY)
static func resolve(viewport: Viewport) -> Camera3D:
	if not viewport.has_meta(KEY): return viewport.get_camera_3d()
	var binding: Dictionary = viewport.get_meta(KEY,{})
	if not binding.get("owner") is WeakRef or not binding.get("camera") is WeakRef or binding.owner.get_ref() == null: return null
	var camera: Camera3D = binding.camera.get_ref()
	return camera if is_instance_valid(camera) and camera.is_inside_tree() and camera.get_world_3d() == viewport.find_world_3d() else null

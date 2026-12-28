extends Node3D
## An opt-in, non-colliding view anchored in the actual room entrance.
## It contributes no light, precipitation, game visibility or shelter.
const Frames = preload("res://scripts/av/classic_sky.gd")
var frames: RefCounted
var diagnostic := {}
var _profile := {}
var _pane: MeshInstance3D

func bind(world: RefCounted, climate: RefCounted, providers: RefCounted, profile: Dictionary) -> void:
	_profile = profile
	var link: Dictionary = world._assembly().building_link(world._ticket,world._state.area.entrance)
	if link.is_empty():
		diagnostic = {"kind":"window_anchor_missing"}
		return
	var forward: Vector3 = link.landing.forward
	var right := forward.cross(Vector3.UP)
	var offset: Array = profile.offset
	position = link.exit.position+right*offset[0]+Vector3.UP*offset[1]+forward*offset[2]
	basis = Basis.looking_at(-forward,Vector3.UP)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(profile.size[0],profile.size[1])
	_pane = MeshInstance3D.new()
	_pane.mesh = mesh
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pane)
	frames = Frames.new(providers.classic,providers.media,true,profile.get("framed",false))
	_pane.material_override = frames.material
	apply(climate.view,true)

func apply(view: Dictionary, covered: bool) -> void:
	if frames==null: return
	var profile: Dictionary = view.atmosphere
	if _profile.has("optional_image"):
		profile = profile.merged({"image":_profile.optional_image,"night_image":_profile.optional_image},true)
	var seconds := 0.0 if covered else float(profile.get("blend",0.5))
	_pane.visible = frames.update(self,view,profile,seconds)
	diagnostic = {} if _pane.visible else frames.failure

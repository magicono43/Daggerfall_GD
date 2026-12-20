extends Control
## HUDCompass.DrawCompass uses the camera's bearing. The 69x17 COMPBOX
## starts at the upper left of a wider 76x17 target. All measures here are
## logical pixels, independent of the replacement images' raster density.
var frame: Texture2D
var strip: Texture2D
var scroll := -1

func set_camera_yaw(yaw: float) -> void:
	# North is -Z. Godot's positive Y rotation points west, DFU's east.
	var column := floori(fposmod(-rad_to_deg(yaw),360.0)*258.0/360.0)
	if column == scroll: return
	scroll = column
	queue_redraw()

func _draw() -> void:
	if frame == null or strip == null: return
	var factor := size/Vector2(76,17)
	var strip_scale := strip.get_width()/322.0
	var region := Rect2(maxi(0,scroll)*strip_scale,0,64*strip_scale,strip.get_height())
	draw_texture_rect_region(strip,Rect2(Vector2(2,2)*factor,Vector2(65,14)*factor),region)
	draw_texture_rect(frame,Rect2(Vector2.ZERO,Vector2(69,17)*factor),false)

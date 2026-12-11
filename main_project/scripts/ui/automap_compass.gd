extends Control
## Same bounded original compass resources as HUD; map bearing is UI-only.
var view: Control
var frame: Texture2D
var strip: Texture2D
func _draw() -> void:
	if frame == null or strip == null: return
	var rect = Rect2(Vector2.ZERO,size)
	var margin = size/Vector2(frame.get_size())*2
	var region = Rect2(floorf(fposmod(rad_to_deg(view.yaw),360)/360*258),0,64,strip.get_height())
	draw_texture_rect_region(strip,Rect2(margin,size-margin*2),region)
	draw_texture_rect(frame,rect,false)

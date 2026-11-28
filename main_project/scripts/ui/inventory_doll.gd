extends Control
## Readable neutral equipment mannequin when a qualified actor-art composition
## is not supplied. This is a presentation target, never an equipment fit rule.
func _ready() -> void:
	custom_minimum_size = Vector2(170,290)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
	var center := size.x/2.0
	draw_rect(Rect2(Vector2.ZERO,size),Color("203b3a"))
	var skin := Color("b5b8a0")
	draw_circle(Vector2(center,39),21,skin)
	draw_colored_polygon(PackedVector2Array([Vector2(center-34,72),Vector2(center+34,72),Vector2(center+24,167),Vector2(center-24,167)]),Color("7a727c"))
	draw_line(Vector2(center-32,82),Vector2(center-57,169),skin,15,true)
	draw_line(Vector2(center+32,82),Vector2(center+57,169),skin,15,true)
	draw_line(Vector2(center-14,162),Vector2(center-23,260),Color("8e866c"),23,true)
	draw_line(Vector2(center+14,162),Vector2(center+23,260),Color("8e866c"),23,true)
	draw_rect(Rect2(center-44,268,88,2),Color("b5aa65"))

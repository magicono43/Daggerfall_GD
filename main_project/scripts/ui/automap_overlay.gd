extends Control
## All points supplied here have already passed LOC disclosure. Screen/picking
## transforms share the same viewport/camera and logical map rectangle.
var view: Control
func _draw() -> void:
	if view == null or view.model.is_empty() or not is_instance_valid(view.camera): return
	var c: Camera3D = view.camera; var model: Dictionary = view.model
	var p: Vector3 = model.position
	if not c.is_position_behind(p):
		var center = view.screen_point(p); var forward: Vector3 = model.forward; forward.y = 0; forward = forward.normalized()
		var tip = view.screen_point(p+forward*1.1); var side = (tip-center).orthogonal().normalized()*2.6
		draw_colored_polygon(PackedVector2Array([tip,center+side,center-side]),Color(view.profile.colors.player))
		draw_circle(center,1.0,Color.WHITE)
	var pivot: Vector3 = view.pivot
	if not c.is_position_behind(pivot):
		var point = view.screen_point(pivot); var ink = Color(view.profile.colors.pivot)
		draw_line(point-Vector2(3,0),point+Vector2(3,0),ink,1); draw_line(point-Vector2(0,3),point+Vector2(0,3),ink,1)
	var entrance: Dictionary = model.get("entrance",{})
	if not entrance.is_empty() and entrance.position.y <= view.slice_y and not c.is_position_behind(entrance.position):
		var point: Vector2 = view.screen_point(entrance.position)
		draw_rect(Rect2(point-Vector2(3,3),Vector2(6,6)),Color(view.profile.colors.note),false,1)
		draw_string(ThemeDB.fallback_font,point+Vector2(5,2),"Entry",HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color(view.profile.colors.ink))
	for n: Dictionary in model.notes:
		if n.position.y > view.slice_y or c.is_position_behind(n.position): continue
		var point = view.screen_point(n.position); var ink = Color(view.profile.colors.note)
		draw_polyline(PackedVector2Array([point+Vector2(0,-3),point+Vector2(3,0),point+Vector2(0,3),point+Vector2(-3,0),point+Vector2(0,-3)]),ink,1)
		if n.id == view.selected.get("note"): draw_circle(point,4,ink,false,1)
	if not view.selected.is_empty() and view.selected.has("position"):
		var point = view.screen_point(view.selected.position); draw_circle(point,2.2,Color.WHITE,false,0.7)
	# Cardinal orientation is independent of map knowledge and never moves MOVE.
	var north = Vector3.FORWARD
	var origin = view.screen_point(view.pivot); var end = view.screen_point(view.pivot+north)
	var d = (end-origin).normalized(); var compass = Vector2(14,75)
	draw_circle(compass,9,Color(0,0,0,0.6)); draw_line(compass,compass+d*7,Color(view.profile.colors.ink),1)
	draw_string(ThemeDB.fallback_font,compass+d*10+Vector2(-2,2),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color(view.profile.colors.ink))


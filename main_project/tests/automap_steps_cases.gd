extends SceneTree
## Small standalone model-space checks. No world, camera or game content.
const Steps = preload("res://scripts/loc/automap_steps.gd")
var points := PackedVector3Array()
var planes := PackedInt32Array()
var failures := []
var checks := 0

func quad(id: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	points.append_array(PackedVector3Array([a,b,c,a,c,d]))
	planes.append_array(PackedInt32Array([id,id]))

func flight(start: Vector3, count: int, base: int, width: float, incline := 0.0) -> Array:
	var order := []
	var p := start
	var across := Vector3.RIGHT*width
	# A short lower threshold could be a tread, but has no preceding riser.
	quad(base+98,p-Vector3.BACK*0.35,p+across-Vector3.BACK*0.35,p+across,p)
	for i in count:
		var top := p+Vector3.UP*(0.3 if incline > 0 else 0.4)
		var next := top+Vector3(0,incline,0.375)
		var riser := base+count-1-i
		quad(riser,p,p+across,top+across,top)
		order.append(riser)
		if i == count-1:
			quad(base+99,top,top+across,top+across+Vector3.BACK*4,top+Vector3.BACK*4)
			break
		var tread := base+count+i
		quad(tread,top,top+across,next+across,next)
		order.append(tread)
		p = next
	return order

func check(label: String, expected: Array) -> void:
	checks += 1
	var actual := Steps.runs(points,planes)
	if expected != actual: failures.append({"case":label,"expected":expected,"actual":actual})

func _init() -> void:
	var wide := flight(Vector3.ZERO,32,100,11.5)
	# Side trim touches the stair edge but has no second full span.
	points.append_array(PackedVector3Array([points[6],points[7],Vector3(0,0,1)]))
	planes.append(800)
	check("whole flight excludes landing, threshold and triangular trim",[wide])
	var steep := flight(Vector3(18,0,0),8,0,2.4,0.1)
	check("sloped treads and deterministic order across flights",[steep,wide])
	var yaw := Basis(Vector3.UP,0.73)
	for i in points.size(): points[i] = yaw*points[i]
	check("yaw preserves exact shared edges",[steep,wide])
	points.clear()
	planes.clear()
	flight(Vector3.ZERO,5,200,3.1)
	for i in range(0,points.size(),3):
		var b := points[i+1]
		points[i+1] = points[i+2]
		points[i+2] = b
	check("down-facing ceiling excluded",[])
	points.clear()
	planes.clear()
	flight(Vector3.ZERO,2,0,3.1)
	flight(Vector3(0,0.8,0.376),2,100,3.1)
	check("adjacent short details do not bridge an open seam",[])
	planes.clear()
	check("missing original plane IDs",[])
	print(JSON.stringify({"suite":"automap-steps","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

extends RefCounted
## MOVE validates the same upright solid capsule used by the active target.
## Coordinates are room metres. Stage and live probes use their own spaces.
const RADIUS := 0.30
const HEIGHT := 1.80
const FLOOR := 0.12
var shape := CapsuleShape3D.new()
var reserved := []
var passages := []
var swings := []

func _init() -> void:
	shape.radius = RADIUS
	shape.height = HEIGHT

func prepare(stage: Dictionary, mechanisms: Node) -> void:
	for marker: Dictionary in stage.location_markers.values():
		if marker.roles.any(func(role):return role in ["entry","rest","rental","guard","guard-spawn"]):
			reserved.append(marker.transform.origin)
	for link: Dictionary in stage.doorway_links.values():
		if link.interior.id!=stage.ticket.request.area.instance: continue
		passages.append([link.landing.position,link.exit.position])
	for state: Dictionary in mechanisms._states.values():
		if not state.ordinary: continue
		# Conservative sub-arcs cover the leaf between samples, including
		# a restored open door. Never rely on the initial closed mesh alone.
		var radius: float = state.centre.length()+state.box.size.length()/2.0
		var margin := radius*absf(deg_to_rad(float(mechanisms.profile.angle_degrees)))/32.0
		for i in 17:
			var frame: Transform3D = state.node.get_parent().global_transform*mechanisms._pose(state,i/16.0)
			swings.append([frame.affine_inverse(),AABB(state.centre-state.box.size/2.0,state.box.size).grow(RADIUS+margin)])

# In the synchronous commit the player node is at its new landing while
# Jolt can still report its previous kinematic transform. Test the live
# MOVE pose directly against the two capsules, excluding only that RID.
static func overlaps_player(foot: Vector3, player: Dictionary) -> bool:
	var extent: float = player.shape.height*0.5-player.shape.radius
	var delta: Vector3 = player.position-foot
	delta.y = maxf(0.0,absf(delta.y-HEIGHT*0.5)-extent-(HEIGHT*0.5-RADIUS))
	var total: float = RADIUS+player.shape.radius
	return delta.length_squared()<total*total

static func near(foot: Vector3, other: Vector3, separation: float) -> bool:
	return absf(foot.y-other.y)<HEIGHT and Vector2(foot.x-other.x,foot.z-other.z).length_squared()<separation*separation

func reason(space: PhysicsDirectSpaceState3D, foot: Vector3, peers: Array, ignore: Array[RID]) -> String:
	for other: Vector3 in peers:
		if near(foot,other,2.0*RADIUS): return "occupied by another person"
	for marker: Vector3 in reserved:
		if near(foot,marker,0.65): return "reserved marker"
	for path: Array in passages:
		if near(foot,Geometry3D.get_closest_point_to_segment(foot,path[0],path[1]),0.65): return "entrance or exit clearance"
	for sweep: Array in swings:
		if sweep[1].intersects_segment(sweep[0]*(foot+Vector3.UP*RADIUS),sweep[0]*(foot+Vector3.UP*(HEIGHT-RADIUS)))!=null: return "moving door clearance"
	var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*FLOOR,foot-Vector3.UP*FLOOR,0xffffffff,ignore)
	var support := space.intersect_ray(ray)
	if support.is_empty() or support.normal.y<0.7 or not support.collider is StaticBody3D: return "unsupported foot"
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,foot+Vector3.UP*(HEIGHT*0.5+0.01))
	query.exclude = ignore
	var obstruction := space.intersect_shape(query,1)
	if not obstruction.is_empty():
		var body: Node = obstruction[0].collider
		return "solid obstruction "+(body.get_class()+" at "+str(body.global_position) if body is Node3D else "")
	return ""

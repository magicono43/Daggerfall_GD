extends RefCounted
## WORLD presentation only. Keep the current pixel's classic approaches in
## host metres. Authored membership already has a validated priority winner.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Streets = preload("res://scripts/data/settlement_inputs.gd")
const Policy = preload("res://scripts/data/dungeon_music_policy.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
var pixel := []
var candidates := []
var winner := ""
var ambiguous := false

func prepare(registry: RefCounted, route: Dictionary, cell: Array) -> void:
	pixel = cell.duplicate()
	candidates = []
	ambiguous = false
	var found: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"sites","pixel":cell})
	if not found.ok: return
	for site: String in found.sites:
		var bounds := []
		if site==route.site:
			# The paired host is deliberately absent from automatic streets.
			# Use its effective anchor, even when it differs from MAPS.
			var grid: Dictionary = registry.point_query("layout.inputs",{"op":"classic-grid","site":site})
			if not grid.ok: continue
			bounds = [0.0,-grid.height*Streets.SIDE,grid.width*Streets.SIDE,0.0]
		else:
			var read: Dictionary = registry.point_query(Routes.DOMAIN,{"op":"area","site":site,"host":route.get("exterior",route.get("host"))})
			# Explicit footprints retain their exact half-open edges. No
			# fallback to MAPS underneath an authored replacement.
			if not read.ok or not read.area.get("automatic",false): continue
			bounds = read.area.footprint.bounds
		var rule: Dictionary = registry.point_query(Policy.DOMAIN,{"op":"approach","site":site})
		var pad: float = rule.get("tiles",16)*Streets.TILE
		candidates.append({"site":site,"priority":rule.get("priority",0),
			"bounds":[bounds[0]-pad,bounds[1]-pad,bounds[2]+pad,bounds[3]+pad]})

## Like arrival_routes._axis, accept both direct and translated rounding
## of the exact edge. DFU closes both ends of its extra RMB rectangle.
static func _inclusive(value: float, edge: float, shift: float) -> bool:
	return value >= minf(Vector2(edge+shift,0).x,Vector2(Vector2(edge,0).x+shift,0).x)

func select(town: String, pose: Vector3, shift: Vector3) -> void:
	winner = town
	ambiguous = false
	if town!="": return
	var priority := -32769
	for candidate: Dictionary in candidates:
		if candidate.priority<priority: continue
		var b: Array = candidate.bounds
		if not _inclusive(pose.x,b[0],shift.x) or not _inclusive(-pose.x,-b[2],-shift.x) or not _inclusive(pose.z,b[1],shift.z) or not _inclusive(-pose.z,-b[3],-shift.z): continue
		ambiguous = priority==candidate.priority
		priority = candidate.priority
		winner = "" if ambiguous else candidate.site

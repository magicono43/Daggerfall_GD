extends RefCounted
## Read-only projections, bound to the committed frame and character.
const Layout = preload("res://scripts/loc/settlement_map.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
var _world: WeakRef

func _init(world: RefCounted) -> void:
	_world = weakref(world)

func context(scope: String) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if w==null or not w.discovery.current(scope) or not w._source.is_empty() or w.crossing.busy(): return {}
	var view: Dictionary = w.presence(scope)
	if not view.ok: return {}
	var host: String = w._state.area.get("host",w._state.get("traversal",{}).get("exterior",view.layout))
	var town: String = view.building[0] if not view.building.is_empty() else view.town
	if not w.discovery.exact(scope,town): town = ""
	return {"session":scope,"area":view.area,"host":host,"town":town,"visit":view.visit,"region":view.region,
		"pixel":view.pixel,"revision":w.discovery.revision,"ticket":w._assembly().registry.content_ticket()}

func marker(scope: String, site: String, origin: Vector2, facing: Vector3) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if not w.discovery.exact(scope,site) or not w._source.is_empty() or w.crossing.busy(): return {}
	var view: Dictionary = w.presence(scope)
	if not view.ok: return {}
	if view.area=="building" and not view.building.is_empty() and view.building[0]==site:
		if w.discovery.building(scope,view.building).get("precision")=="exact":
			var link: Dictionary = w._assembly().building_link(w._ticket,view.doorway)
			if not link.is_empty() and link.interior.placement==view.building[2] and link.interior.building==view.building[3]:
				var entrance: Vector3 = link.exterior.position
				return {"kind":"entrance","point":Vector2(entrance.x,entrance.z)}
		return {"kind":"indoors"}
	if view.area!="exterior" or view.town!=site: return {"kind":"elsewhere"}
	var move: Node3D = w._core.get_ref().placement
	if not w.spatial.current(move): return {}
	var p: Vector3 = move.frame_position()-view.origin
	return {"kind":"player","point":Vector2(p.x,p.z)-origin,"direction":Vector2(facing.x,facing.z).normalized()}

func town(scope: String, site: String, locale: String, words: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var current := context(scope)
	var unavailable := {"ok":false,"kind":"unavailable"}
	if current.is_empty() or not w.discovery.exact(scope,site): return unavailable
	var loc: Node = w._assembly()
	var registry: RefCounted = loc.registry
	var query := {"op":"area","site":site,"host":current.host}
	var resolved: Dictionary = registry.point_query("world.arrivals",query)
	if not resolved.ok or not resolved.area.has("footprint"): return unavailable
	var area: Dictionary = resolved.area
	var marks: Dictionary = w.discovery.map_marks(scope,current.host,site,area.layout,words)
	var restricted := {}
	query.op = "map-restrictions"
	var blocked: Array = registry.point_query("world.arrivals",query).get("blocked",[])
	for policy: Dictionary in area.get("buildings",[]):
		if not policy.inspect and not policy.enter: blocked.append([policy.placement,policy.building])
	for pair: Array in blocked:
		if not marks.get(pair[0],{}).has(pair[1]): restricted[pair[0]] = true
	var result := Layout.project(loc,area,marks,restricted)
	if not result.ok: return unavailable
	var location: Dictionary = registry.query(Geo.DOMAIN,site.get_slice("#",0),site.get_slice("#",1))
	if not location.ok or current!=context(scope): return unavailable
	var data: Dictionary = location.record.value.data
	result.name = localized(data,locale).name
	result.site = site
	result.layout = area.layout
	result.origin = Vector2(area.center[0],area.center[2])
	result.version = area.version
	return result

static func localized(data: Dictionary, locale: String) -> Dictionary:
	var entries: Dictionary = data.get("map_text",data.get("text",{}))
	var entry: Dictionary = entries.get(locale,entries.get(locale.replace("-","_").get_slice("_",0),entries.get("default",{})))
	return {"name":entry.get("name",data.name),"aliases":entry.get("aliases",[])}

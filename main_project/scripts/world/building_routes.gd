extends RefCounted
## Pure joins of a placed occurrence, its DATA policy and its parent frame.
## No door history. WORLD keeps only the occupied child while indoors.
const Areas = preload("res://scripts/data/exterior_areas.gd")
const Location = preload("res://scripts/world/location_context.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")

static func failed(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

static func room(area: Dictionary, location: String) -> Dictionary:
	return {"site":location,"host":area.host,"kind":"interior","placement":area.placement,"building":area.building,"instance":area.instance}

static func site(registry: RefCounted, host: String, key: String, placement := "") -> Dictionary:
	var read: Dictionary = registry.point_query(Routes.DOMAIN,{"op":"area","host":host,"site":key,"placement":placement})
	if not read.ok or read.area.kind != "settlement": return {}
	return read.area

static func status(w: RefCounted, target: Dictionary) -> Dictionary:
	var a := site(w._assembly().registry,w._state.layout,target.site,target.placement)
	if a.is_empty() or target.area.version != a.version: return failed("Unavailable entrance.")
	var p := Areas.building_policy(a,target.placement,target.building)
	if not p.has("access"): return failed("Missing building authority.")
	var c: RefCounted = w._core.get_ref()
	var info := hours(c,w._scope,a.region,p.access)
	if info.ok and not info.hours and not info.holiday and not info.locked and info.permission:
		info.allowed = c.factions.membership.benefits.hall(w._scope,p.access,"entry")
	return info.merged({"area":a,"policy":p})

static func hours(c: RefCounted, scope: String, region: String, rule: Dictionary) -> Dictionary:
	var now: Dictionary = c.calendar.query()
	if not now.ok or now.session != scope: return failed("Current opening time unavailable.")
	var days: Dictionary = c.calendar.regional_holidays(region,now.timestamp)
	if not days.ok: return days
	var hours: bool = now.calendar.hour >= rule.open and now.calendar.hour < rule.close
	for holiday: Dictionary in days.holidays:
		if holiday.id in rule.closures: hours = false
	return {"ok":true,"hour":now.calendar.hour,"holiday":days.holidays.any(func(day):return day.id in rule.closures),"hours":hours,"locked":rule.locked,"permission":rule.permission,
		"allowed":hours and not rule.locked and rule.permission}

static func anchor(a: Dictionary, child: Dictionary) -> Dictionary:
	return {"site":a.site,"pixel":a.pixel,"site_region":a.region,"tile_origin":a.tile_origin,
		"doorway":child.entrance,"arrival":child.entrance,"child":child,"version":a.version,
		"fade":a.fade,"blocked":a.blocked,"exterior":a.host}

static func membership(route: Dictionary) -> Dictionary:
	var child: Dictionary = route.child
	var parent := Location.empty()
	parent.town = route.site
	parent.towns = [route.site]
	parent.town_region = route.site_region
	parent.hidden = child.hidden
	if not parent.hidden: parent.eligible = parent.towns.duplicate()
	return Location.contained(parent,{"ok":true,"site":route.site,"layout":child.layout,
		"placement":child.placement,"building":child.building,"interior":child.instance,"entrance":child.entrance})

static func select(w: RefCounted, t: Dictionary) -> Dictionary:
	var s: Dictionary = w._state
	if not s.has("traversal") or not w._core.get_ref().interactions.building_current(t):
		return failed("Entrance assignment changed.")
	if w.outdoors():
		var info := status(w,t)
		if not info.ok or not info.allowed: return failed("Building access unavailable.")
		var a: Dictionary = info.area
		var child: Dictionary = w.containment(w._scope,t.area,t.id)
		if not child.ok or child.town != t.site or child.building != [a.site,a.layout,t.placement,t.building] or child.interior.back() != t.interior: return failed("Missing placed building.")
		var state := {"kind":"building","host":s.layout,"parent_site":s.location,"layout":a.layout,
			"placement":t.placement,"building":t.building,"instance":t.interior,"entrance":t.id,
			"return_id":t.return_id,"version":a.version,"visit":"building-"+str(int(s.access.revision)+1),
			"faction":int(info.policy.access.faction),"hidden":a.hidden}
		return {"ok":true,"route":anchor(a,state),"destination":a.layout,"source":s.layout,"policy":info.policy}
	if s.area.kind != "building" or t.site != s.location or t.interior != s.area.instance: return failed("Unavailable exit.")
	var a := site(w._assembly().registry,s.area.host,t.site)
	var link: Dictionary = w._assembly().building_link(w._ticket,t.id)
	if a.is_empty() or a.version != s.area.version or link.is_empty() or link.has("entry_alias_of") or link.interior.id != s.area.instance or link.interior.placement != s.area.placement or link.interior.building != s.area.building:
		return failed("The matched street exit changed.")
	var home: Dictionary = w.routes().saved_home(s)
	if not home.ok or home.destination != a.host or home.route.site != s.area.parent_site: return failed("Exterior frame changed.")
	home.route.fade = a.fade
	home.route.blocked = a.blocked
	home.source = s.layout
	home.street = {"id":a.id+"/"+s.area.placement,"link":link,"version":a.version,
		"point":link.outside_position+Vector3(a.center[0],0,a.center[2])}
	return home

static func validate(registry: RefCounted, payload: Dictionary) -> Dictionary:
	var c: Dictionary = payload.area
	if c.size() != 13 or not payload.has_all(["traversal","spatial","scenario"]) or (not payload.has("dormant") and not preload("res://scripts/world/dungeon_visit.gd").unvisited(payload)) or not payload.get("access") is Dictionary or not Routes.N.integer(payload.access.get("revision"),1,9007199254740991): return failed("Incomplete occupied building.")
	for field: String in ["host","parent_site","layout","placement","building","instance","entrance","return_id","version","visit"]:
		if not c.get(field) is String or c[field].is_empty(): return failed("Missing occupied building "+field)
	var read: Dictionary = registry.point_query(Routes.DOMAIN,{"op":"area","host":c.host,"site":payload.location,"placement":c.placement})
	var a: Dictionary = read.get("area",{})
	if a.is_empty() or a.version != c.version or a.layout != payload.layout or a.layout != c.layout or a.hidden != c.get("hidden") or c.visit != "building-"+str(int(payload.access.revision)): return failed("Changed occupied building version, visit or layout.")
	var policy := Areas.building_policy(a,c.placement,c.building)
	if not policy.has("access") or c.get("faction") != policy.access.faction: return failed("Changed occupied building policy.")
	var input: Dictionary = registry.query("layout.inputs",c.layout.get_slice("#",0),c.layout.get_slice("#",1))
	if not input.ok: return failed("Missing layout.")
	var data: Dictionary = {"location_assembly":{"doorways":read.doorways}} if read.has("doorways") else input.record.value.data
	if not Areas.bound(data,c.placement,c.building,c.entrance,c.instance): return failed("Missing placed interior or entry.")
	for link: Dictionary in data.location_assembly.doorways.links:
		if link.id == c.entrance and link.get("entry_alias_of",link.id) == c.return_id:
			return {"ok":true}
	return failed("Changed matched building exit.")

static func settled(w: RefCounted) -> bool:
	return w._core.get_ref().items.visit_custody.settled() and w.piles._work.is_empty() and w.visit.settled_outside(w) and w.population._entry.is_empty() and w.treasure._entry.is_empty()

static func verify_destination(w: RefCounted, scope: String) -> Dictionary:
	if not settled(w): return failed("Finish outstanding possession or visit work.")
	return w.piles.verify_destination(w.crossing.destination_residency())

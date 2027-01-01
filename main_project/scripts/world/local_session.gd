extends RefCounted
## WORLD's bounded local-visit owner. Geography comes from a locked layout
## conversion and MOVE's current position. A live assignment is never saved.
const Buildings = preload("res://scripts/world/building_routes.gd")
const Context = preload("res://scripts/save/native_context.gd")
const Routes = preload("res://scripts/world/arrival_routes.gd")
const VERSION := "world-local-native-v1"
const FRESH_EXTERIOR := "world-fresh-exterior-v1"
const FRESH_DUNGEON := "world-dungeon-visit-v1"
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _core: WeakRef
var _scope := ""
var _state := {}
var _ticket := {}
var _published := {}
var _geometry_work := {}
var trade: RefCounted
var fixtures: RefCounted
var piles: RefCounted
var population: RefCounted
var treasure: RefCounted
var crossing: RefCounted
var visit: RefCounted
var readables: RefCounted
var discovery: RefCounted
var maps: RefCounted
var _source := {} # Retain the source through provisional activation and rollback.
var spatial: RefCounted
var nearby: RefCounted
const Residency = preload("res://scripts/world/exterior_residency.gd")
var residency: RefCounted
var area_scheduler := Callable() # Optional bounded preparation dispatch, never a readiness provider.
signal pixel_changed(previous: Array, current: Array)
signal region_changed(previous: String, current: String)
signal origin_shifted(change: Dictionary)
signal boundary_changed(previous: Dictionary, current: Dictionary)
signal context_changed(change: Dictionary)
signal music_area_changed
signal scope_changed(reaction: Dictionary)
signal discovery_entry(offer: Dictionary)

func _init(core: RefCounted) -> void:
	_core = weakref(core)
	residency = Residency.new(self)
	spatial = preload("res://scripts/world/spatial_frame.gd").new(self)
	nearby = preload("res://scripts/world/nearby_objects.gd").new(self)
	population = preload("res://scripts/world/dungeon_population.gd").new(self)
	trade = preload("res://scripts/econ/merchant.gd").new(self)
	fixtures = preload("res://scripts/world/fixture_access.gd").new(self)
	piles = preload("res://scripts/world/ground_piles.gd").new(self)
	treasure = preload("res://scripts/world/dungeon_treasure.gd").new(self)
	crossing = preload("res://scripts/world/arrival_crossing.gd").new(self)
	visit = preload("res://scripts/world/dungeon_visit.gd").new(core)
	readables = preload("res://scripts/world/readables.gd").new(self)
	discovery = preload("res://scripts/world/discovery.gd").new(self)
	maps = preload("res://scripts/world/place_maps.gd").new(self)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_local_world","reason":reason}
func _assembly() -> Node:
	var core: RefCounted = _core.get_ref()
	return core.placement.assembly if is_instance_valid(core.placement) else null

func initialize_local(owner: Object, scope: String, state: Dictionary, geometry_ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.provider or scope != core.snapshot().session or not _state.is_empty() or not core.snapshot().ready or not is_instance_valid(_assembly()): return fail("Current fresh local WORLD initialization required.")
	var checked := save_validate(state)
	if not checked.ok: return checked
	var ready: Dictionary = _assembly().readiness(geometry_ticket)
	if not ready.get("collision_ready",false) or geometry_ticket.request.layout != state.layout: return fail("Actual matching LOC geometry required.")
	if not routes().anchors(state.layout,state.area.kind).is_empty():
		return fail("A mapped exterior needs gated reconstruction before play.")
	_scope = scope
	_state = state.duplicate(true)
	_ticket = geometry_ticket.duplicate(true)
	return {"ok":true}

## Fresh entry is operation-scoped and remains gated until actual owner readiness.
func initialize_fresh(owner: Object, ticket: Dictionary, state: Dictionary, geometry_ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.fresh_entry_current(owner,ticket) or not _state.is_empty() or not is_instance_valid(_assembly()): return fail("Exact gated fresh-entry boundary required.")
	var checked := validate_fresh(state)
	if not checked.ok: return checked
	var ready: Dictionary = _assembly().readiness(geometry_ticket)
	if not ready.get("collision_ready",false) or geometry_ticket.request.layout != state.layout or not core.layout_operation_owns(geometry_ticket.request.core_ticket): return fail("Matching operation-owned LOC geometry required.")
	_scope = ticket.scope
	_state = state.duplicate(true)
	if _state.schema == FRESH_EXTERIOR: _state.schema = VERSION
	_ticket = geometry_ticket.duplicate(true)
	return residency.configure(_ticket,spatial.generation())

func entry_access(candidate: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var request: Dictionary = candidate.get("ticket",{}).get("request",{})
	var allowed: bool = not _state.is_empty() and _scope == core.snapshot().session and core.layout_operation_owns(request.get("core_ticket",{})) and request.get("layout") == _state.layout and not geometry(_scope).is_empty() and _state.access.permitted
	return {"ok":allowed,"handoff_id":candidate.get("handoff_id","")}

func projection(scope: String) -> Dictionary:
	return {"ok":true,"state":_state.duplicate(true),"geometry":geometry(scope)} if scope == _scope and not _state.is_empty() else fail("Local WORLD context unavailable.")

func outdoors() -> bool:
	return _state.get("area",{}).get("kind") == "exterior"

## Only committed geography can change a passive. A provisional crossing
## retains its source until finish_boundary accepts the destination.
func career_site(scope: String, holy_interiors: Dictionary) -> Dictionary:
	if scope.is_empty() or scope != _scope: return {}
	var current: Dictionary = _source.get("state",_state)
	if current.is_empty(): return {}
	var result := exposure(current.area)
	if result.get("prison",false) and not result.has("exposed"): return {}
	var climate: RefCounted = _core.get_ref().climate
	var zones: Array = climate.policy.get("zones",{}).get(current.layout,[])
	if not zones.is_empty():
		var position: Vector3 = _core.get_ref().placement.frame_position()-spatial.translation
		result.exposed = exposed_at(result.get("exposed",result.outside),position,zones)
	if not result.outside and holy_interiors.has(current.location): result.holy = true
	return result

static func exposed_at(outside: bool, position: Vector3, zones: Array) -> bool:
	for zone: Dictionary in zones:
		var low := Vector3(zone.min[0],zone.min[1],zone.min[2])
		var high := Vector3(zone.max[0],zone.max[1],zone.max[2])
		if position.x>=low.x and position.y>=low.y and position.z>=low.z and position.x<high.x and position.y<high.y and position.z<high.z: return zone.exposed
	return outside

func saved_exposure(payloads: Dictionary, now: int) -> Dictionary:
	var world: Dictionary = payloads.get("base/world",{})
	var site := exposure(world.area)
	var schedule: Dictionary = _core.get_ref().climate.saved_schedule(world,now)
	if schedule.is_empty():
		if world.area.kind!="dungeon" or world.has("traversal") or site.get("prison",false): return {}
		return {"site":site,"hours":[6,18]}
	if not schedule.zones.is_empty():
		var point: Variant = payloads.get("base/movement",{}).get("player",{}).get("position")
		var offset: Variant = world.get("spatial",{}).get("translation",[0,0,0])
		if not Context.finite_vector(point,Routes.Frame.MAX_LOCAL_METRES) or not Context.finite_vector(offset,Routes.Frame.MAX_ORIGIN_METRES): return {}
		site.exposed = exposed_at(site.get("exposed",site.outside),Context.unpack(point)-Context.unpack(offset),schedule.zones)
	return {"site":site,"hours":schedule.hours}

static func exposure(area: Dictionary) -> Dictionary:
	# The local visit provider currently publishes dungeon and exterior only.
	# A temple or the Fighters Trainer faction must come from building facts.
	var kind: String = area.get("kind","")
	var holy: bool = kind == "building" and (area.get("building_type") == "temple" or area.get("faction") == 849)
	var site := {"outside":kind == "exterior","dungeon":kind == "dungeon","holy":holy,"prison":area.get("prison",false)}
	if area.get("sheltered") is bool: site.exposed = not area.sheltered
	return site

func routes() -> RefCounted:
	return Routes.new(_assembly().registry)

func geography(scope: String) -> Dictionary:
	return spatial.context(scope)

func presence(scope: String) -> Dictionary:
	return spatial.context(scope)

## Explicit regional reads leave movement's spatial publication untouched.
## A building's assigned site takes precedence over its anchor pixel.
func regional(scope: String, site := "") -> Dictionary:
	if scope!=_scope or not _source.is_empty(): return fail("Regional assignment unavailable.")
	var c: RefCounted = _core.get_ref()
	var region: String
	if site!="":
		var places = preload("res://scripts/world/talk_places.gd")
		if not places.Geo.valid_ref(site): return fail("Invalid site.")
		var location: Dictionary = places.geography(c.actors.definitions,site)
		if not location.has("region") or location.get("type",99)>2: return fail("Invalid settlement.")
		region = location.region
	else:
		var view := presence(scope)
		if not view.ok: return view
		region = view.region
		if view.area!="exterior": region = view.site_region
		elif view.get("town","")!="":
			var town: Dictionary = preload("res://scripts/world/talk_places.gd").geography(c.actors.definitions,view.town)
			if not town.has("region"): return fail("Invalid settlement.")
			region = town.region
	return c.factions.regional(scope,region)

## Preview the parent/child relationship using a current LOC binding.
## Building traversal is a separate owner operation.
func containment(scope: String, area: Dictionary, entrance: String) -> Dictionary:
	var parent := presence(scope)
	if not parent.ok or not outdoors() or not _source.is_empty(): return {"ok":false,"kind":"unavailable"}
	return preload("res://scripts/world/location_context.gd").contained(parent,residency.door(area,entrance))

## Recheck the actual joint assignment at each final release boundary.
## A legacy unmapped room has only its own registered LOC host.
func playable(scope: String) -> bool:
	return playability_failure(scope).is_empty()

func playability_failure(scope: String) -> String:
	if scope != _scope or _ticket.is_empty(): return "assignment"
	if not _assembly().registered(_ticket): return "registration"
	if not spatial.active(): return "" if not _state.has("traversal") and routes().anchors(_state.layout,_state.area.kind).is_empty() else "frame"
	var placement: Node3D = _core.get_ref().placement
	if not spatial.current(placement): return "frame"
	return "" if residency.ready(placement.frame_position()-spatial.translation) else "residency"

func placed(state: Dictionary) -> void:
	if _source.is_empty() and spatial.active() and state.get("session") == _scope:
		spatial.synchronize(_core.get_ref().placement)

func stage_boundary(owner: Object, ticket: Dictionary, layout: Dictionary, route: Dictionary, definition: String) -> bool:
	if owner != crossing or not crossing.activating(ticket) or not crossing.owns_layout(layout) or not _source.is_empty(): return false
	trade.close()
	fixtures.close_shelf()
	var outside := not outdoors()
	_source = {"state":_state,"layout":_ticket}
	_ticket = layout.duplicate(true)
	_state = _state.duplicate(true)
	_state.layout = layout.request.layout
	_state.area = {"kind":"exterior" if outside else "dungeon"}
	_state.weather.id = "pending" if outside else "m2-interior"
	_state.weather.revision += 1
	_state.definition = definition
	_state.access.revision += 1
	if route.has("child") or _source.state.area.kind == "building":
		_state.location = route.site
		if route.has("child"): _state.area = route.child.duplicate(true)
		return true
	var now: int = _core.get_ref().calendar.query().timestamp
	var serial := int(_state.get("traversal",{}).get("serial",0))+int(not outside)
	_state["traversal"] = {"version":route.version,"doorway":route.doorway,"dungeon":route.dungeon,"exterior":route.exterior,"serial":serial}
	if route.get("automatic_dungeon",false):
		_state.traversal["site"] = route.site
		_state.location = route.home_site if outside else route.site
	_state.visit.reset_due_after_departure = outside
	_state.visit.reset_eligible_ms = now if outside else 0
	if not outside:
		_state.visit.id = "visit-"+str(serial)+"-"+Hash.digest([route.site,route.dungeon]).left(16)
		_state.visit.entered_ms = now
	return true

## Keep the exterior as the observable location between construction slices.
## LOC and MOVE hold provisional collision in the covered destination.
func pause_boundary(owner: Object) -> void:
	if owner != visit or _source.is_empty() or _source.has("destination"): return
	_source.destination = {"state":_state,"layout":_ticket}
	_state = _source.state
	_ticket = _source.layout

func resume_boundary(owner: Object) -> bool:
	if owner != visit or not _source.has("destination"): return false
	var same := is_same(_state,_source.state) and is_same(_ticket,_source.layout)
	_state = _source.destination.state
	_ticket = _source.destination.layout
	_source.erase("destination")
	return same

func finish_boundary(owner: Object, success: bool) -> void:
	if owner != crossing or _source.is_empty(): return
	var previous := _source
	_source = {}
	if not success:
		_state = previous.state
		_ticket = previous.layout
		return
	residency.retire()
	residency = crossing.destination_residency()
	spatial.install(crossing.landing(),_core.get_ref().placement.placement_serial(),true)
	boundary_changed.emit(_membership(previous.state),_membership(_state))

func _membership(state: Dictionary) -> Dictionary:
	return {"site":state.location,"layout":state.layout,"area":state.area.kind,"visit":state.area.get("visit",state.visit.id),"doorway":state.area.get("entrance",state.get("traversal",{}).get("doorway",""))}

func status_context(scope: String, locale := "", for_note := false) -> Dictionary:
	if scope != _scope or _state.is_empty() or scope != _core.get_ref().snapshot().session: return fail("Current WORLD identity unavailable.")
	var state: Dictionary = _source.get("state",_state)
	if state.area.kind == "dungeon":
		var result := {"ok":true,"session":scope,"location":state.location,"layout":state.layout}
		if state.get("traversal",{}).has("site"):
			var known_site: Dictionary = discovery.site(scope,state.location)
			if known_site.get("precision") == "exact": result.name = known_site.name
			elif for_note:
				# Do not substitute an undisclosed dungeon's catalog name.
				var area := presence(scope)
				if area.ok: return _public_place(scope,state.layout,area.site_region,locale)
				return fail("No public region.")
		elif for_note: result.starting_dungeon = true
		return result
	var view := presence(scope)
	if not view.ok: return view
	var known: bool = not view.hidden or discovery.exact(scope,view.town)
	var key: String = view.town if known and not view.town.is_empty() else view.region
	return _public_place(scope,state.layout,key,locale)

func _public_place(scope: String, layout: String, key: String, locale: String) -> Dictionary:
	if key.is_empty(): return fail("No public location.")
	var read: Dictionary = _assembly().registry.query("geography.inputs",key.get_slice("#",0),key.get_slice("#",1))
	if not read.ok: return fail("Public location unavailable.")
	return {"ok":true,"session":scope,"layout":layout,"location":key,"name":preload("res://scripts/world/place_maps.gd").localized(read.record.value.data,locale).name}

func building_lighting(scope: String) -> Dictionary:
	if scope != _scope or _state.get("area",{}).get("kind") != "building" or not _source.is_empty(): return {}
	var child: Dictionary = _state.area
	var a := Buildings.site(_assembly().registry,child.host,_state.location,child.placement)
	if a.get("version") != child.version: return {}
	var policy := Buildings.Areas.building_policy(a,child.placement,child.building)
	if not policy.has("access"): return {}
	return policy.get("lighting",Buildings.Areas.Streets.ROOM_LIGHT).duplicate()

func map_region(scope: String) -> Dictionary:
	if not discovery.current(scope) or not _source.is_empty(): return fail("Map region unavailable.")
	var view := presence(scope)
	if not view.ok or view.region.is_empty(): return fail("No current map region.")
	return {"ok":true,"region":view.region}

## Current dungeon or placed interior, without contents, timestamps or entry replay.
func automap_context(scope: String) -> Dictionary:
	if scope != _scope or _state.get("area",{}).get("kind") not in ["dungeon","building"] or geometry(scope).is_empty(): return fail("Current committed visit unavailable.")
	if _state.area.kind == "building":
		return {"ok":true,"context":{"site":_state.location,"layout":_state.layout,"visit":_state.area.visit,"interior":_state.area.instance}}
	return {"ok":true,"context":{"site":_state.location,"layout":_state.layout,"visit":_state.visit.id}}

## Presentation identity only. The caller also requires CORE playable readiness.
## Separate from the dungeon-only ambience eligibility check below.
func music_context(scope: String, ambience := false) -> Dictionary:
	if scope!=_scope or _state.is_empty() or not _source.is_empty() or geometry(scope).is_empty(): return {}
	var area: Dictionary = _state.area
	var c: RefCounted = _core.get_ref()
	var context := {"kind":area.kind,"site":_state.location,"type":-1}
	if area.kind=="dungeon":
		context.castle = _assembly().castle_at(_ticket,c.placement.frame_position())
	elif area.kind=="building":
		var town := Buildings.site(_assembly().registry,area.host,_state.location,area.placement)
		var room := Buildings.Areas.building_policy(town,area.placement,area.building)
		if not room.has("access"): return {}
		context.type = int(room.access.type)
		context["faction"] = int(area.faction)
	elif area.kind=="exterior":
		var frame := presence(scope)
		if not frame.ok or c.climate.view.is_empty(): return {}
		context.site = spatial.music.winner
		if ambience:
			# AV-010 uses its existing eligibility, independent of AV-011 padding.
			context.site = frame.town
			if context.site.is_empty() and not frame.ambience.is_empty(): context.site = frame.ambience.front()
			if context.site.is_empty() and spatial._route.get("pixel")==frame.pixel: context.site = spatial._route.site
		if not context.site.is_empty():
			var location := preload("res://scripts/world/talk_places.gd").geography(c.actors.definitions,context.site)
			context.type = int(location.get("type",-1))
		else: context.site = _state.layout
		context["daylight"] = c.climate.view.daylight
		context["weather"] = c.climate.view.profile
	return context

func music_site(scope: String) -> String:
	if scope != _scope or _state.get("area",{}).get("kind") != "dungeon": return ""
	return _state.location if not geometry(scope).is_empty() else ""

func encounter_context(scope: String) -> Dictionary:
	if scope != _scope or _state.get("scenario",{}).get("capability") not in ["m2-melee-native-v1","dungeon-doors-native-v1"] or not _state.claims.is_empty() or not _state.ownership.claims.is_empty() or not _state.access.barriers.is_empty() or not _state.access.permitted or geometry(scope).is_empty(): return fail("Explicit unclaimed encounter context unavailable.")
	return {"ok":true,"layout":_state.layout,"visit":_state.visit.id,"location":_state.location,"revision":_state.access.revision}

func nonmagical_context(scope: String) -> Dictionary:
	if scope != _scope or _state.get("scenario",{}).get("capability") != "dungeon-doors-native-v1" or not _state.claims.is_empty() or not _state.ownership.claims.is_empty() or not _state.access.barriers.is_empty() or not _state.access.permitted or geometry(scope).is_empty(): return fail("Required unclaimed nonmagical WORLD context unavailable.")
	return {"ok":true,"layout":_state.layout,"visit":_state.visit.id,"location":_state.location,"revision":_state.access.revision}

## Shared absence proof for physical owners. It does not admit NPC hostility,
## LAW/MAGIC effects or mechanisms to an unrelated scenario.
func unclaimed_physical_context(scope: String) -> Dictionary:
	return nonmagical_context(scope) if _state.get("scenario",{}).get("capability") == "dungeon-doors-native-v1" else encounter_context(scope)

func native_layout_ticket(layout: String) -> Dictionary:
	return _ticket.duplicate(true) if not _state.is_empty() and _state.layout == layout else {}

## Identity-only comparison for a current synchronous owner request. Geometry
## readiness is still proved by the caller's LOC query, not this point read.
func layout_ticket_matches(layout: String, ticket: Dictionary) -> bool:
	return not _state.is_empty() and _state.layout == layout and _ticket == ticket

## Current location membership only; no access lease, contents disclosure or mint.
func utility_loot(scope: String, ticket: Dictionary) -> Dictionary:
	if scope != _scope or ticket != _ticket or geometry(scope).is_empty(): return fail("Current loaded utility location required.")
	var c: RefCounted = _core.get_ref()
	var result := []
	var resident: Dictionary = piles.resident()
	for records: Dictionary in [treasure.records,resident]:
		var ids: Array = records.keys(); ids.sort()
		for id: String in ids:
			var r: Dictionary = records[id]
			if r.layout != _state.layout or r.get("status","assigned") != "assigned": continue
			var summary: Dictionary = c.items.collections.contents_summary(scope,r.container)
			if not summary.ok: return summary
			if int(summary.count) == 0: continue
			var p: Array = r.placement
			result.append({"id":id,"kind":"pile" if is_same(records,resident) else "loot","position":Vector3(p[0],p[1],p[2])+spatial.translation,"treasure":true})
	var remains: Dictionary = c.corpses.utility_subjects(scope,ticket)
	if not remains.ok: return remains
	result.append_array(remains.subjects)
	return {"ok":true,"subjects":result}

func interaction_service() -> Dictionary:
	return {"role":"local-world-access","owner":"WORLD","lifetime":"session","required":true,"ready":true,"provider":self,"random_purposes":["world-discovery"],"world_interaction":{"contract":"world-interaction-v1","spell":"none","controlled":false,"routes":[]}}

## Shared no-grant ITEM custody shape. Lifetime and admission remain separate.
func custody_context(id: String) -> Dictionary:
	var items: RefCounted = _core.get_ref().items
	return {"id":id,"custody":id,"pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"money":items.money.custody_binding(items.definitions)}

func interaction_revision() -> int:
	return int(_state.get("access",{}).get("revision",-1))

func interaction_access(request: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var target: Dictionary = request.get("target",{})
	if target.get("category")=="fixture":
		if request.get("session")!=_scope or request.get("actor")!=core.player_actor or not unclaimed_physical_context(_scope).ok: return fail("Required property or quest permission unavailable.")
		return fixtures.context(request)
	var corpse: Dictionary = core.corpses.target_status(_scope,target.get("actor",""))
	var valid_corpse: bool = target.get("category") == "corpse" and corpse.get("ready",false) and corpse.get("corpse") == target.get("id")
	var mechanisms: Node = _assembly().mechanism_owner() if is_instance_valid(_assembly()) else null
	var valid_mechanism: bool = target.get("category") in ["door","mechanism"] and mechanisms != null and mechanisms.target_current(target)
	var valid_pile: bool = pile_target_current(target)
	var allowed: bool = _state.get("access",{}).get("permitted",false)
	var building: bool = target.get("category") in ["entrance","building_exit"] and target.get("ticket") == _ticket and core.interactions.building_current(target)
	if building and outdoors():
		var info := Buildings.status(self,target)
		if not info.ok: return info
		allowed = allowed and info.allowed
	var placed: bool = target.has("placed") and target.get("ticket")==_ticket and core.placed_people.current(target)
	var passage: bool = target.get("category") == "passage" and target.get("ticket") == _ticket and (target.get("site") == _state.get("location") or (outdoors() and target.has("area"))) and core.interactions.passage_current(target)
	if _scope.is_empty() or request.get("session") != _scope or request.get("actor") != core.player_actor or not (valid_corpse or valid_mechanism or valid_pile or passage or building or placed): return fail("Actual local scoped target access context required.")
	if not _state.claims.is_empty() or not _state.ownership.claims.is_empty() or not _state.access.barriers.is_empty(): return fail("Required property/quest owner unavailable.")
	return {"ok":true,"session":_scope,"actor":core.player_actor,"target":target.id,"revision":interaction_revision(),"quest":"none","property":"ordinary","allowed":allowed,"required":[],"inspection":"none"}

func geometry(scope: String) -> Dictionary:
	if scope != _scope or _ticket.is_empty() or not is_instance_valid(_assembly()): return {}
	var ready: Dictionary = _assembly().geometry_context(_ticket)
	if not ready.get("collision_ready",false): return {}
	return {"layout":_state.layout,"visit":_state.visit.id,"geometry_version":ready.geometry_version,"context_version":ready.context_version}

func collection_now() -> int: return int(_core.get_ref().calendar.query().get("timestamp",-1))
func collection_revision() -> int: return interaction_revision()
func collection_admit(request: Dictionary) -> Dictionary:
	var id: String = request.get("collection",{}).get("context","")
	for records: Dictionary in [treasure.records,piles.records]:
		if records.has(id) and records[id].layout != _state.get("layout"): return fail("Dormant custody has no live collection access.")
	if request.get("action")=="merchant" and request.get("session")==_scope and fixtures.records.has(id) and _core.get_ref().items.stock.admission(request):
		return unclaimed_physical_context(_scope)
	if request.get("action")=="restock" and fixtures.records.has(id) and _core.get_ref().items.stock.publishing.get("context")==id and request.get("session")==_scope: return unclaimed_physical_context(_scope)
	if id==fixtures.creating and not id.is_empty() and request.get("session")==_scope: return unclaimed_physical_context(_scope)
	var source: bool = treasure.records.has(id) or treasure._work.get("record",{}).get("id") == id
	return {"ok":true} if request.get("session") == _scope and (source or piles.context_current(piles.context(id))) and unclaimed_physical_context(_scope).ok else fail("Current ordinary pile custody required.")
func pile_target_current(target: Dictionary) -> bool: return piles.target_current(target) or treasure.target_current(target)
func loot_complete(event: Dictionary) -> Dictionary: return treasure.loot_complete(event)
func money_revision() -> int: return interaction_revision()
func money_intake(request: Dictionary) -> Dictionary:
	return {"ok":true,"authorized":true} if not treasure._work.is_empty() and _core.get_ref().visit_entry_current(_core.get_ref().provider,treasure._entry) and _core.get_ref().items.loot.coin_request_current(self,request) else fail("Only selected unfinished dungeon gold may be issued.")
func collection_intake(_request: Dictionary) -> Dictionary: return fail("Pile contents require a checked transfer.")
func collection_state(_request: Dictionary) -> Dictionary: return fail("Special pile state requires its real owner.")
func save_revision(scope: String) -> String:
	if scope != _scope: return ""
	# A synchronous read of owner data. Sort keys in the writer instead of
	# building a second tree for every capture and preview freshness check.
	return Hash.digest_plain([spatial.generation(),spatial.durable(),spatial.point() if spatial.active() else {},
		_state,fixtures.records,piles.snapshot(),treasure.records,population.state,visit.dormant])

func save_capture(request: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core._save_capture: return fail("Actual SAVE capture fence required.")
	return capture_records(core.provider,request.get("session",""))

func capture_records(owner: Object, scope: String) -> Dictionary:
	return _collect_records(owner,scope,false)

func collect_for_save(owner: Object, scope: String) -> Dictionary:
	if not _core.get_ref()._save_capture: return fail("Actual SAVE capture fence required.")
	return _collect_records(owner,scope,true)

func _collect_records(owner: Object, scope: String, coordinated: bool) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.provider or scope != _scope or not core.snapshot().ready or core.gates.simulation() or geometry(scope).is_empty(): return fail("Settled gated local WORLD context required.")
	if readables.busy(): return fail("Finish reading the map before saving.")
	if not _state.get("knowledge") is Dictionary or not _state.knowledge.get("label") is String: return fail("Explicit discovery label required.")
	if not _state.get("area") is Dictionary or not _state.area.get("kind") is String or not _state.get("traversal",{}) is Dictionary: return fail("Stable visit and site required.")
	if _state.knowledge.has("discovery") and _state.knowledge.discovery.character != core.saves.current_character(): return fail("Discovery character differs from SAVE.")
	var payload := _state.duplicate(true)
	if residency.waiting(): return fail("Wait for the surrounding area to load before saving.")
	if crossing.busy() or not _source.is_empty() or visit.reserving(): return fail("Finish the crossing before saving.")
	if not visit.dormant.is_empty(): payload["dormant"] = visit.dormant.duplicate(true)
	if spatial.active():
		if not spatial.current(core.placement) or not residency.ready(core.placement.frame_position()-spatial.translation): return fail("WORLD and MOVE have no settled joint frame.")
		payload["spatial"] = spatial.durable()
		payload["geography"] = spatial.point()
	elif payload.has("traversal") or not routes().anchors(payload.layout,payload.area.kind).is_empty():
		return fail("Missing current position and origin.")
	if payload.has("scenario"):
		var required := _route_versions(payload.get("traversal",{}).get("dungeon",payload.layout))
		if not required.is_empty(): payload["routes"] = required
	if trade.pending(): return fail("Finish the committed trade with Retry before saving.")
	if trade.active() or not _core.get_ref().items.stock.pending.is_empty(): return fail("Finish browsing or retry the interrupted stock assignment before saving.")
	if fixtures.browsing() or fixtures.changing or not fixtures.creating.is_empty() or (is_instance_valid(readables._view) and readables._view.active()): return fail("Finish the open furniture or reader before saving.")
	if not fixtures.records.is_empty(): payload["fixtures"] = fixtures.records.duplicate(true)
	if not piles._work.is_empty(): return fail("Finish the ground drop before saving.")
	if not treasure._work.is_empty() or not treasure._entry.is_empty(): return fail("Finish dungeon source publication before saving.")
	if not population._entry.is_empty() or not population._work.is_empty(): return fail("Finish dungeon population before saving.")
	if not population.state.is_empty(): payload["population"] = population.state.duplicate(true)
	payload["piles"] = piles.snapshot()
	if not treasure.records.is_empty(): payload["treasure"] = treasure.snapshot()
	if payload.schema == FRESH_DUNGEON: payload.schema = VERSION
	payload = Plain.normalize(payload)
	if not coordinated:
		var checked := save_validate(payload)
		if not checked.ok: return checked
	var label: String = payload.knowledge.label
	if payload.get("traversal",{}).has("site") and payload.area.kind == "dungeon":
		label = status_context(_scope).get("name","").left(256)
	elif spatial.active() and not presence(_scope).get("town","").is_empty():
		var public := status_context(_scope)
		if not public.ok: return public
		label = public.name.left(256)
	return {"ok":true,"payload":payload,"labels":{"known_location":label}}

func validate_presence(scope: String) -> Dictionary:
	if scope != _scope or _state.is_empty() or geometry(scope).is_empty(): return fail("No current presence.")
	var current := _state.duplicate(true)
	if not treasure.records.is_empty(): current["treasure"] = treasure.snapshot()
	if not population.state.is_empty(): current["population"] = population.state.duplicate(true)
	if not visit.dormant.is_empty(): current["dormant"] = visit.dormant.duplicate(true)
	if spatial.active():
		current["spatial"] = spatial.durable()
		current["geography"] = spatial.point()
	current["routes"] = _route_versions(current.get("traversal",{}).get("dungeon",current.layout))
	return save_validate(current)

func save_validate(payload: Dictionary) -> Dictionary:
	return _validate_context(payload,false)

## SAVE holds this reader for the original and normalized payload only.
func capture_validator() -> Callable:
	var assembly := _assembly()
	if (is_instance_valid(assembly) and assembly.layouts != null and assembly.registry != null
			and assembly.layouts.get_script() == preload("res://scripts/data/m2_layout_inputs.gd")
			and assembly.registry.get_script() == preload("res://scripts/data/definition_registry.gd")):
		return _validate_context.bind(false,assembly.layouts.marker_reader())
	return save_validate

func validate_fresh(payload: Dictionary) -> Dictionary:
	return _validate_context(payload,true)

func _route_versions(layout: String) -> Dictionary:
	var required := {}
	for route: Dictionary in routes().for_layout(layout,"dungeon"):
		required[route.id] = route.version
	return required

func _validate_spatial(payload: Dictionary, dungeon: bool) -> Dictionary:
	var saved: Variant = payload.get("spatial")
	if not saved is Dictionary or saved.size() != 5+int(saved.has("coverage"))+int(saved.has("support")) or saved.get("frame") != Routes.FRAME or not Context.finite_vector(saved.get("translation"),Routes.Frame.MAX_ORIGIN_METRES) or not payload.get("geography") is Dictionary:
		return fail("Complete WORLD position, conversion and origin required.")
	# Standalone exterior providers can preflight just the spatial projection.
	# Complete native payloads must first pass _validate_context's area checks.
	var building: bool = payload.get("area") is Dictionary and payload.area.get("kind") == "building"
	var inside: bool = dungeon or building
	if saved.has("support") and (inside or not payload.has("traversal") or not saved.support is String or saved.support.length() != 64 or not saved.support.is_valid_hex_number()):
		return fail("Invalid saved terrain support.")
	var offset := Context.unpack(saved.translation)
	if not Routes.Frame.origin_bounded(offset) or offset.snapped(Vector3.ONE*0.25) != offset or not N.equal_input(saved.translation,Context.vector(offset)): return fail("Invalid local origin.")
	var side := "dungeon" if dungeon else "exterior"
	var candidates: Array = []
	if building:
		var area := Buildings.site(_assembly().registry,payload.area.host,payload.location)
		if area.is_empty(): return fail("No matching settlement.")
		candidates.append(Buildings.anchor(area,payload.area))
	else: candidates = routes().anchors(payload.layout,side)
	if candidates.is_empty(): return fail("Missing WORLD anchor.")
	var point: Dictionary = payload.geography
	if point.size() != 5 or point.get("ok") != true: return fail("Noncanonical saved position.")
	for r: Dictionary in candidates:
		if r.has("coverage") != saved.has("coverage") or r.get("coverage") != saved.get("coverage"):
			return fail("Exterior area dependencies changed.")
		var anchor := Routes.geography(r,Vector3.ZERO,"dungeon")
		if r.site != payload.location or r.site_region != saved.get("site_region") or not N.equal_input(saved.get("anchor"),anchor):
			return fail("Required site, region or anchor changed.")
		if inside and not N.equal_input(point,anchor): return fail("Interior location is not anchored.")
		if not inside and not Routes.restore_position(r,point,offset).ok: return fail("Invalid saved exterior point.")
		if not inside and not saved.has("support") and not Routes.local_position(r,point,offset).ok: return fail("Off-site pose requires terrain compatibility.")
	var coverage: Dictionary = _assembly().registry.point_query("geography.inputs",{"op":"political","pixel":[int(point.pixel[0]),int(point.pixel[1])]})
	if not coverage.ok or saved.get("region") != coverage.region: return fail("Political coverage changed.")
	return {"ok":true}

func _validate_traversal(payload: Dictionary, dungeon: bool, fresh := false) -> Dictionary:
	var t: Variant = payload.get("traversal")
	if not t is Dictionary or t.size() != 5+int(t.has("site")) or not t.get("doorway") is String or not N.integer(t.get("serial"),int(dungeon),9007199254740990) or (not fresh and not payload.get("geography") is Dictionary) or not payload.get("scenario") is Dictionary: return fail("Complete crossing, visit and geographic identity required.")
	var match_route: Dictionary = routes().saved(payload)
	if not match_route.ok or match_route.source != payload.area.get("host",payload.layout) or payload.visit.get("reset_due_after_departure") != (not dungeon and not visit.unvisited(payload)): return fail("Required return route or reset eligibility changed.")
	var r: Dictionary = match_route.route
	var host: Dictionary = routes().home(r)
	if not host.ok or (r.site if dungeon else host.route.site) != payload.area.get("parent_site",payload.location):
		return fail("Required dungeon or terrain anchor changed.")
	var generated: bool = t.has("site") or (payload.scenario.get("start")==preload("res://scripts/data/m2_scenarios.gd").EXTERIOR_START and not visit.unvisited(payload))
	if generated and (t.serial < 1 or payload.visit.id != "visit-"+str(int(t.serial))+"-"+Hash.digest([r.site,r.dungeon]).left(16)):
		return fail("Generated visit belongs to another dungeon.")
	if t.get("dungeon") != r.dungeon or t.get("exterior") != r.exterior or t.get("version") != r.version: return fail("Required door, landing or retention definition changed.")
	if visit.unvisited(payload):
		if dungeon or t.has("site") or r.id != "packs/ph#entrance" or payload.visit.id != "outside-"+r.version or (not fresh and not payload.has("spatial")):
			return fail("Invalid initial exterior presence.")
		if fresh: return visit.validate(payload)
	elif payload.visit.id.begins_with("outside-"):
		return fail("Unbound initial exterior presence.")
	if dungeon:
		if payload.has("dormant") or not N.equal_input(payload.geography,Routes.geography(r,Vector3.ZERO,"dungeon")): return fail("Invalid returned dungeon presence.")
	else:
		if payload.area.kind == "building": return visit.validate(payload)
		var restored := Routes.restore_position(host.route,payload.geography,Context.unpack(payload.spatial.translation) if payload.has("spatial") else Vector3.ZERO)
		if not restored.ok or payload.geography.size() != 5 or payload.geography.get("ok") != true: return fail("Invalid saved exterior position.")
		var dormant: Dictionary = visit.validate(payload)
		if not dormant.ok: return dormant
	return {"ok":true}

func _validate_context(payload: Dictionary, fresh: bool, read_block := Callable()) -> Dictionary:
	var dungeon: bool = payload.get("area") == {"kind":"dungeon"}
	var optional := 0
	for key in ["fixtures","piles","treasure","population","scenario","traversal","dormant","geography","routes","spatial"]:
		optional += int(payload.has(key))
	if not Plain.plain(payload):
		for field in payload:
			if not field is String or not Plain.plain(payload[field]): return fail("Invalid native WORLD field "+str(field))
		return fail("Local WORLD payload exceeds native limits.")
	var doorstep := fresh and not dungeon
	var schema := FRESH_EXTERIOR if doorstep else (FRESH_DUNGEON if fresh else VERSION)
	if payload.size() != 12+optional or payload.get("schema") != schema: return fail("Complete bounded local WORLD profile required.")
	if not payload.get("location") is String or not payload.get("layout") is String or not payload.get("visit") is Dictionary or not payload.get("area") is Dictionary: return fail("Stable visit and site required.")
	if doorstep and (payload.area != {"kind":"exterior"} or not payload.get("scenario") is Dictionary or not payload.get("traversal") is Dictionary or not visit.unvisited(payload) or optional != 2):
		return fail("Expected the new character's unvisited entrance.")
	var building: bool = payload.area.get("kind") == "building"
	if building:
		var child := Buildings.validate(_assembly().registry,payload)
		if not child.ok: return fail(payload.location+"/"+str(payload.area.get("placement",""))+": "+child.reason)
	elif not dungeon and payload.area != {"kind":"exterior"}: return fail("Unsupported local WORLD area.")
	var saved_visit: Dictionary = payload.visit
	if saved_visit.size() != 4 or not saved_visit.get("id") is String or saved_visit.id.is_empty() or not N.integer(saved_visit.get("entered_ms"),0,9007199254740991) or typeof(saved_visit.get("reset_due_after_departure")) != TYPE_BOOL or not N.integer(saved_visit.get("reset_eligible_ms"),0,9007199254740991): return fail("Original visit and reset eligibility required.")
	if dungeon and (saved_visit.reset_due_after_departure or saved_visit.reset_eligible_ms != 0): return fail("An active dungeon cannot retain a pending reset.")
	if payload.has("traversal") and not dungeon and saved_visit.reset_due_after_departure and saved_visit.reset_eligible_ms < saved_visit.entered_ms: return fail("Departure precedes this visit.")
	if payload.has("spatial"):
		var spatial_check := _validate_spatial(payload,dungeon)
		if not spatial_check.ok: return spatial_check
	if payload.has("traversal"):
		var crossing_check := _validate_traversal(payload,dungeon,doorstep)
		if not crossing_check.ok: return crossing_check
	elif payload.has("dormant") or (payload.has("geography") and not payload.has("spatial")) or (not dungeon and payload.has("scenario")): return fail("Unbound exterior continuation.")
	if payload.has("routes") and not payload.has("scenario"): return fail("Unexpected route declaration.")
	if payload.has("fixtures"):
		var verified: Dictionary = fixtures.validate(payload.fixtures)
		if not verified.ok: return verified.merged({"kind":"invalid_fixture_custody"},true)
	if payload.has("piles"):
		var checked: Dictionary = piles.validate(payload.piles,payload)
		if not checked.ok: return checked
	if dungeon or payload.has("scenario"):
		if not payload.get("scenario") is Dictionary: return fail("Required saved scenario missing.")
		var scenarios := preload("res://scripts/data/m2_scenarios.gd")
		var core: RefCounted = _core.get_ref()
		var key: Variant = payload.get("scenario",{}).get("key")
		if key not in [scenarios.KEY,scenarios.MELEE_KEY,scenarios.ENTRY_KEY]: return fail("Unsupported saved scenario capability.")
		if payload.scenario.get("start")==scenarios.EXTERIOR_START and not payload.has("traversal"):
			return fail("The initial exterior requires its entrance identity.")
		var selected: Dictionary = core.actors.definitions.query(scenarios.DOMAIN,"catalog",key)
		var original: String = payload.get("traversal",{}).get("dungeon",payload.layout)
		var opening := original
		var home_site: String = payload.area.get("parent_site",payload.location)
		if payload.get("traversal",{}).has("site"):
			var home: Dictionary = routes().saved_home(payload)
			if not home.ok: return fail("Original scenario host is unavailable.")
			opening = home.route.dungeon
			home_site = home.route.site
		if not selected.ok or not scenarios.matches(selected.record,payload.scenario) or opening != selected.record.value.layout or home_site != selected.record.value.location: return fail("Required saved walking scenario identity/capability, outfit or content changed.")
		if not fresh and payload.get("routes",{}) != _route_versions(original): return fail("Saved route set changed. Restore the original content.")
	for field in ["layout","location","definition"]:
		if not payload.get(field) is String or payload[field].is_empty(): return fail("Stable local WORLD identity required: "+field)
	for field in ["area","visit","weather","access","ownership","knowledge"]:
		if not payload.get(field) is Dictionary: return fail("Missing saved early context: "+field)
	if payload.get("variants") != [] or payload.get("claims") != []: return fail("Variants and quest claims need their qualified native providers.")
	if building and payload.weather.get("id") != "m2-interior": return fail("Occupied building must be indoors.")
	var weather: Dictionary = payload.weather
	if weather.get("schema")=="daily-weather-v1":
		if doorstep:
			if weather != _core.get_ref().climate.initial(saved_visit.entered_ms): return fail("Invalid initial weather clock.")
		elif not _core.get_ref().climate.valid(weather,payload.area.kind): return fail("Invalid daily weather.")
	elif payload.has("scenario"): return fail("A routed session requires current daily weather.")
	elif weather.size() != 4 or weather.get("schema") != "local-static-weather-v1" or not weather.get("id") is String or weather.id.is_empty() or not weather.get("provenance") is Dictionary or weather.provenance.is_empty() or not N.integer(weather.get("revision"),1,9007199254740991): return fail("Explicit saved static authored weather context required.")
	var access: Dictionary = payload.access
	if access.size() != 3 or not N.integer(access.get("revision"),1,9007199254740991) or typeof(access.get("permitted")) != TYPE_BOOL or access.get("barriers") != []: return fail("Explicit settled access; live barriers need their real provider.")
	var ownership: Dictionary = payload.ownership
	if ownership.size() != 2 or not N.integer(ownership.get("revision"),1,9007199254740991) or ownership.get("claims") != []: return fail("Ownership claims need their real native provider.")
	var knowledge: Dictionary = payload.knowledge
	if knowledge.size() != 3 + int(knowledge.has("bookmarks")) + int(knowledge.has("discovery")) or typeof(knowledge.get("discovered")) != TYPE_BOOL or not knowledge.get("label") is String or knowledge.label.length() > 1024 or (not knowledge.discovered and not knowledge.label.is_empty()): return fail("Explicit discovery state required.")
	if fresh and (knowledge.has("discovery") or knowledge.get("map_records") != []): return fail("Fresh discovery requires a newly allocated character.")
	var assembly := _assembly()
	if not is_instance_valid(assembly) or assembly.layouts == null or assembly.registry == null: return fail("Actual LOC/DATA input owners required.")
	var reading := preload("res://scripts/world/readables.gd").validate(assembly.registry,knowledge)
	if not reading.ok: return reading
	var input: Dictionary = assembly.layouts.location_inputs(assembly.registry,payload.layout)
	if not input.ok or input.data.location != payload.location or Hash.digest_plain(input.data) != payload.definition: return fail("Saved layout/location or resolved input definition changed.")
	if not fresh and not visit.unvisited(payload):
		var population_check: Dictionary = population.validate(payload.get("population",{}),payload)
		if not population_check.ok: return population_check
		var source_check: Dictionary
		if read_block.is_valid() and treasure.get_script() == preload("res://scripts/world/dungeon_treasure.gd"):
			source_check = treasure._validate(payload.get("treasure",{}),payload,read_block)
		else:
			source_check = treasure.validate(payload.get("treasure",{}),payload)
		if not source_check.ok: return source_check
	return reading

func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	var identities := [{"scope":"world","kind":"visit","id":payload.visit.id}]
	if payload.area.kind == "building": identities.append({"scope":"world","kind":"visit","id":payload.area.visit})
	return {"ok":true,"identities":identities,"references":[],"later":[]}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var world: Dictionary = payloads.get("base/world",{})
	if payloads.has("base/economy") and world.get("knowledge",{}).get("discovery",{}).get("character") != payloads["base/economy"].get("character"):
		return fail("Discovery and regional accounts disagree.")
	var offset := Vector3.ZERO
	if world.has("spatial"):
		if not world.spatial is Dictionary or not Context.finite_vector(world.spatial.get("translation"),Routes.Frame.MAX_ORIGIN_METRES): return fail("Invalid saved origin.")
		offset = Context.unpack(world.spatial.translation)
		var player: Dictionary = payloads.get("base/movement",{}).get("player",{})
		if not Context.finite_vector(player.get("position"),Routes.Frame.MAX_LOCAL_METRES) or not spatial.safe(Context.unpack(player.position)) or player.get("air",{}).get("origin_y") != -offset.y:
			return fail("Saved movement and origin disagree.")
	elif world.has("routes") and payloads.get("base/movement",{}).get("player",{}).get("air",{}).get("origin_y") != 0:
		return fail("Legacy route saves require an unshifted pose.")
	if world.area.kind == "exterior" and not world.has("traversal") and not world.has("spatial") and not routes().anchors(world.layout,"exterior").is_empty():
		return fail("Mapped exterior requires a saved position and matching area coverage.")
	if world.area.kind == "exterior" and (world.has("spatial") or world.has("traversal")):
		var route := {}
		if world.has("traversal"):
			route = routes().saved_home(world)
		else:
			var frames: Array = routes().anchors(world.layout,"exterior")
			if frames.size() == 1 and frames[0].has("coverage"): route = {"ok":true,"route":frames[0]}
		if not route.get("ok",false): return fail("Missing saved exterior route.")
		var restored := Routes.restore_position(route.route,world.geography,offset)
		var point: Variant = payloads.get("base/movement",{}).get("player",{}).get("position")
		if not restored.ok or not Context.finite_vector(point,Routes.Frame.MAX_LOCAL_METRES) or restored.position.distance_to(Context.unpack(point)) > 0.001 or Routes.travel(route.route,Context.unpack(point),"exterior",offset).get("pixel") != world.geography.pixel: return fail("Saved exterior position and MOVE pose disagree.")
	if world.weather.get("schema")=="daily-weather-v1" and not _core.get_ref().climate.links(world,payloads.get("base/time",{})): return fail("Weather, geography and saved date disagree.")
	var linked: Dictionary = discovery.validate_time(_assembly().registry,world.get("knowledge",{}),payloads.get("base/time",{}))
	if not linked.ok: return linked
	linked = fixtures.links(world.get("fixtures",{}),payloads.get("base/item",{}),int(payloads.get("base/time",{}).get("timestamp",0))/86400000)
	if not linked.ok: return linked
	linked = piles.validate_links(world,payloads.get("base/item",{}))
	if not linked.ok: return linked
	linked = _core.get_ref().items.outdoor.validate_links(world,payloads.get("base/item",{}),payloads.get("base/time",{}))
	if not linked.ok: return linked
	linked = treasure.validate_links(world,payloads.get("base/item",{}))
	if not linked.ok: return linked
	linked = population.validate_links(world,payloads.get("base/npc",{}),payloads.get("base/quest",{}).get("state",{}).get("foes",[]))
	if not linked.ok: return linked
	if not world.has("scenario"): return {"ok":true}
	var rules: Dictionary = payloads.get("base/rules",{}).get("owners",{})
	if world.scenario.get("capability") == "dungeon-doors-native-v1":
		var loc: Dictionary = payloads.get("base/mechanisms",{})
		var first: bool = visit.unvisited(world)
		if first and (world.visit.entered_ms > int(payloads.get("base/time",{}).get("timestamp",-1)) or not loc.get("unvisited",false) or payloads.get("base/item",{}).get("native",{}).get("requesters",{}).values().has("npc")):
			return fail("Initial exterior clock, mechanisms or custody disagree.")
		if rules.get("physical",{}).get("disabled",false) or rules.get("player",{}).get("disabled",false) or (not first and loc.get("records",{}).is_empty()): return fail("Nonmagical player-combat capability requires LOC state and enabled player combat.")
		var protected: Dictionary = payloads.get("base/quest",{}).get("state",{}).get("items",{}).get("links",{})
		for record: Dictionary in payloads.get("base/item",{}).get("possessions",[]):
			# ITEM validates book contents. QUEST validates the exact role
			# and protected custody against this same possession.
			if record.state.quest and record.kind=="book" and protected.has(preload("res://scripts/item/construction_owner.gd")._id_key(record.id)): continue
			if not preload("res://scripts/item/construction_owner.gd").ordinary_encounter_record(record) and (not payloads.has("base/item-utility") or not _core.get_ref().items.utility.qualified_record(record)): return fail("Unsupported dungeon possession requires its real native owner.")
		var selected: Dictionary = _core.get_ref().actors.definitions.query("session.scenarios","catalog",world.scenario.key)
		if not selected.ok: return fail("Required saved door scenario unavailable.")
		var expected: Array = selected.record.value.requirements.opponents
		var operations: Dictionary = payloads.get("base/npc",{}).get("records",{})
		if not world.has("population"):
			var associations := {}
			for operation: Dictionary in operations.values():
				if associations.has(operation.request.slot): return fail("Duplicate saved authored source.")
				associations[operation.request.slot] = operation.request.archetype
			for absence: Dictionary in payloads.get("base/npc",{}).get("banished",{}).values():
				if associations.has(absence.request.slot): return fail("Banished and living actors cannot claim the same source.")
				associations[absence.request.slot] = absence.request.archetype
			var wanted := {}
			for opponent: Dictionary in expected: wanted[opponent.slot] = opponent.archetype
			if associations != wanted: return fail("Saved authored source associations differ from the scenario.")
		var combat: Dictionary = selected.record.value.requirements.combat
		if rules.physical.configuration.player_model != combat.player_model or rules.physical.configuration.origin.identity.record != combat.policy or rules.player.configuration.profile_id != combat.profile: return fail("Saved physical/player configuration differs from the required scenario definitions.")
		return {"ok":true}
	if world.scenario.get("capability") == "m2-melee-native-v1":
		var scenarios := preload("res://scripts/data/m2_scenarios.gd")
		var selected: Dictionary = _core.get_ref().actors.definitions.query(scenarios.DOMAIN,"catalog",scenarios.MELEE_KEY)
		if not selected.ok or rules.get("physical",{}).get("disabled",false) or rules.get("player",{}).get("disabled",false): return fail("Encounter requires enabled physical and player owners.")
		var npc: Dictionary = payloads.get("base/npc",{})
		if npc.get("records",{}).size() != 1: return fail("Encounter requires its original single NPC construction.")
		var operation: Dictionary = npc.records.values()[0]
		var opponent: Dictionary = selected.record.value.requirements.opponents[0]
		if operation.request.slot != opponent.slot or operation.request.archetype != opponent.archetype: return fail("Encounter slot/archetype differs.")
		var protected: Dictionary = payloads.get("base/quest",{}).get("state",{}).get("items",{}).get("links",{})
		for record: Dictionary in payloads.get("base/item",{}).get("possessions",[]):
			# ITEM validates book contents. QUEST validates the exact role
			# and protected custody against this same possession.
			if record.state.quest and record.kind=="book" and protected.has(preload("res://scripts/item/construction_owner.gd")._id_key(record.id)): continue
			if not preload("res://scripts/item/construction_owner.gd").ordinary_encounter_record(record) and (not payloads.has("base/item-utility") or not _core.get_ref().items.utility.qualified_record(record)): return fail("Unsupported encounter possession requires its real native owner.")
		return {"ok":true}
	if rules.get("physical") != {"schema":"physical-native-v2","disabled":true} or rules.get("player") != {"schema":"player-attacks-native-v2","disabled":true}: return fail("Walking-only capability requires current disabled combat owners.")
	if not payloads.get("base/npc",{}).get("records",{}).is_empty() or not payloads.get("base/item",{}).get("possessions",[]).is_empty(): return fail("Walking-only capability has no opponents or grants.")
	return {"ok":true}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["early","geometry","hydrate","link"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return fail("Exact active WORLD phase required.")
	match packet.phase:
		"early":
			if not _state.is_empty(): return fail("WORLD early restoration requires a clean owner scope.")
			var checked := save_validate(packet.payload)
			if not checked.ok: return checked
			_scope = packet.ticket.scope
			_state = packet.payload.duplicate(true)
			visit.dormant = _state.get("dormant",{}).duplicate(true)
			for key in ["dormant","geography","routes","spatial"]: _state.erase(key)
			var ground: Dictionary = _state.get("piles",{"serial":0,"records":{}})
			fixtures.records = _state.get("fixtures",{}).duplicate(true)
			_state.erase("fixtures")
			piles.hydrate(ground)
			_state.erase("piles")
			treasure.records = _state.get("treasure",{}).duplicate(true)
			_state.erase("treasure")
			population.state = _state.get("population",{}).duplicate(true)
			_state.erase("population")
			if _state.knowledge.has("discovery"):
				var restored: Dictionary = discovery.restore(self,packet)
				if not restored.ok: return restored
			return {"ok":true,"request":packet}
		"geometry":
			var expected: Dictionary = packet.payload.duplicate(true); expected.erase("fixtures"); expected.erase("piles"); expected.erase("treasure"); expected.erase("population")
			for key in ["dormant","geography","routes","spatial"]: expected.erase(key)
			if expected.knowledge.has("discovery"): discovery.upgrade_names(expected.knowledge)
			if _scope != packet.ticket.scope or _state != expected or not _geometry_work.is_empty(): return fail("Saved early context must precede the one geometry build.")
			_geometry_work = packet.duplicate(true)
			call_deferred("_build_geometry",packet.duplicate(true))
			return {"pending":true,"request":packet}
		"hydrate":
			if geometry(packet.ticket.scope).is_empty(): return fail("Required actual collision unavailable.")
			_published = packet.ticket.duplicate(true)
			return {"ok":true,"request":packet,"identities":save_restore_dependencies(_state).identities}
		"link":
			for r: Dictionary in treasure.records.values():
				if r.status == "absent" or r.layout != _state.layout: continue
				var source: Dictionary = _assembly().treasure_source(_ticket,r.id)
				if not source.ok: return source
				var supported: Dictionary = core.placement.prepare_dungeon_treasure(self,packet.ticket.scope,_ticket,source.source)
				if not supported.ok: return supported
				supported.support.erase("ticket")
				if supported.support != r.support or Vector3(r.placement[0],r.placement[1],r.placement[2]).distance_to(Vector3(supported.position[0],supported.position[1],supported.position[2])) > 0.002: return fail("Restored source support differs.")
			var verified: Dictionary = piles.verify_destination(residency)
			if not verified.ok: return verified
			return {"ok":true,"request":packet,"linked":_published == packet.ticket and not geometry(packet.ticket.scope).is_empty()}
	return fail("Unsupported WORLD phase.")

func _build_geometry(packet: Dictionary) -> void:
	var core: RefCounted = _core.get_ref()
	if not core.reconstruction.participant_current(self,packet) or _geometry_work != packet: return
	var assembly := _assembly()
	# Borrow only through this covered build. Early returns release the same
	# references. No scene state or readiness depends on shader preparation.
	var surfaces := []
	if outdoors() and packet.payload.has("spatial"):
		surfaces = preload("res://scripts/av/terrain_display.gd").prepare_restore(assembly.presentation)
	var request := {"id":"native-"+packet.ticket.id,"requester":"WORLD-native-local","session":packet.ticket.scope,"core_ticket":packet.ticket.duplicate(true),"content_ticket":packet.content,"preparation":"native-local","layout":_state.layout,"area":_state.area.duplicate(true)}
	# LOC chooses RDB by the absence of area. A dungeon kind is not an RMB area.
	if _state.area.kind == "dungeon":
		request.erase("area")
		if _state.get("traversal",{}).has("site"):
			request.arrival = {"kind":"doorway","route":_state.traversal.doorway,"doorway":_state.traversal.doorway}
	elif _state.area.kind == "building": request.area = Buildings.room(_state.area,_state.location)
	var result: Dictionary = assembly.begin(request)
	var build_ticket: Dictionary = result.get("ticket",{})
	while result.get("kind") == "staging":
		if not core.reconstruction.participant_current(self,packet): return
		result = assembly.step(build_ticket)
		if result.get("kind") == "staging": await assembly.get_tree().process_frame
	if result.get("kind") == "staged": result = await assembly.finish(build_ticket)
	if result.get("ok",false) and _state.area.kind == "building":
		if not result.binding_ready or not result.pending_door_bindings.is_empty() or not result.pending_action_bindings.is_empty() or not result.population.is_empty() or not result.treasure.is_empty() or assembly.building_link(result.ticket,_state.area.return_id).is_empty():
			result = fail("Saved interior or matched exit unavailable.")
	if result.get("ok",false): result = assembly.activate(result.ticket)
	if result.get("collision_ready",false):
		_ticket = result.ticket.duplicate(true)
		if packet.payload.has("spatial"):
			# Physical consumers (including query Areas) can hydrate before
			# final placement. No public view until MOVE has also committed.
			spatial.translation = Context.unpack(packet.payload.spatial.translation)
			assembly.set_layout_offset(spatial.translation)
		# Wait for actual physics-server registration before querying its space.
		await assembly.get_tree().physics_frame
		if not core.reconstruction.participant_current(self,packet) or _geometry_work != packet: return
		result = residency.configure(_ticket,spatial.generation())
		if result.ok and outdoors() and packet.payload.has("spatial"):
			var routes_: Array = routes().anchors(_state.layout,"exterior")
			var point := Routes.restore_position(routes_[0],packet.payload.geography,spatial.translation) if not routes_.is_empty() else fail("Lost saved exterior frame.")
			var demand: Dictionary = core.reconstruction.exterior_demand(self,packet)
			result = demand if point.ok else point
			if result.ok:
				# Check the bounded scene pose in its saved frame first. Residency
				# then takes both the landing and sweeps in authored metres.
				point.position -= spatial.translation
				for sweep: Dictionary in demand.sweeps: sweep.position -= spatial.translation
			var deadline := Time.get_ticks_msec()+Residency.TIMEOUT_MS
			while result.ok:
				if Time.get_ticks_msec() >= deadline:
					result = fail("Restored exterior preparation timed out.")
					break
				result = residency.destination(point.position,3.0,{},demand.sweeps)
				if Time.get_ticks_msec() >= deadline: result = fail("Restored exterior preparation timed out.")
				if not result.get("pending",false): break
				await assembly.get_tree().physics_frame
				if not core.reconstruction.participant_current(self,packet) or _geometry_work != packet: return
			if result.ok and packet.payload.spatial.has("support"):
				var coverage: RefCounted = residency._window.coverage
				if coverage == null or coverage.support_key(packet.payload.geography) != packet.payload.spatial.support:
					result = fail("Saved terrain support changed.")
		if not result.ok: _ticket = {}
	if not core.reconstruction.participant_current(self,packet) or _geometry_work != packet: return
	_geometry_work.clear()
	surfaces.clear()
	var ready := geometry(packet.ticket.scope)
	var response := {"ok":not ready.is_empty(),"request":packet,"geometry":ready,"collision_ready":not ready.is_empty()}
	if ready.is_empty(): response.merge({"kind":"geometry_failed","reason":result.get("reason","Required LOC geometry failed.")})
	core.reconstruction.complete(self,packet,response)

func retire_scope(scope: String) -> void:
	if scope != _scope: return
	crossing.retire(scope)
	residency.retire()
	residency = Residency.new(self)
	spatial.retire()
	readables.retire()
	discovery.retire()
	visit.retire()
	_source.clear()
	_scope = ""; _state.clear(); _ticket.clear(); _published.clear(); _geometry_work.clear()
	piles.retire()
	trade.close()
	fixtures.retire()
	population.retire()
	treasure.retire()

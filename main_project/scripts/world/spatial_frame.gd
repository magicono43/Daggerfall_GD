extends RefCounted
## One current geographic view per live assignment. During a covered
## replacement the candidate is private until the accepted landing commits.
const Routes = preload("res://scripts/world/arrival_routes.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
const Location = preload("res://scripts/world/location_context.gd")
var _transition := 0
var _local_pose := Vector3.ZERO
var _context_delivery := {}

func delivering_context(event: Dictionary) -> bool:
	return not _context_delivery.is_empty() and is_same(event,_context_delivery) and _transition==event.transition and event.session==_world.get_ref()._scope

var _offer := {} # Synchronous delivery only. Observers never receive this handle.
const Policy = preload("res://scripts/data/origin_policy.gd")
const Context = preload("res://scripts/save/native_context.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var _world: WeakRef
var _route := {}
var _policy := {}
var _coverage := {}
const ExteriorMusic = preload("res://scripts/world/exterior_music.gd")
var music := ExteriorMusic.new()
var _ticket := -1
var _generation := 0
var _pose := Vector3.ZERO
var _serial := -1
var _pending := {} # Only during synchronous application, never captured.
var _view := {}
var translation := Vector3.ZERO # Authored layout origin in physics metres.
var _landing_shift := {} # Only across synchronous live MOVE validation.

func _init(owner: RefCounted) -> void:
	_world = weakref(owner)

func active() -> bool: return not _view.is_empty()
func generation() -> int: return _generation

func retire() -> void:
	_offer = {}
	_transition = 0
	_generation += 1
	_route = {}
	_policy = {}
	_view = {}
	_pending = {}
	_coverage = {}
	music = ExteriorMusic.new()
	translation = Vector3.ZERO
	_ticket = -1
	_serial = -1

static func refuse(reason: String) -> Dictionary:
	return {"ok":false,"reason":reason}

func context(scope: String) -> Dictionary:
	if _view.get("session") != scope or scope.is_empty() or _ticket != _world.get_ref()._assembly().registry.content_ticket():
		return refuse("No current geographic assignment.")
	var current := _view.duplicate(true)
	if current.area == "exterior":
		current.terrain = _world.get_ref().residency.classification(current)
	return current

## Current political cell and actual footprint only. No terrain query, map
## scan, discovery side effects or provisional destination during a crossing.
func location_classification(scope: String) -> Dictionary:
	var world: RefCounted = _world.get_ref()
	if scope.is_empty() or _view.get("session") != scope or not world._source.is_empty(): return {}
	var registry: RefCounted = world._assembly().registry
	if _ticket != registry.content_ticket() or _view.region.is_empty(): return {}
	var kind := -1
	if not _view.town.is_empty():
		var site: Dictionary = preload("res://scripts/world/talk_places.gd").geography(registry,_view.town)
		kind = int(site.get("type",-1))
	return {"region":int(_coverage.code)-128,"location_type":kind,"area":_view.area}

## Coverage is bound to a single published ticket and a single current pixel.
static func resolve(registry: RefCounted, route: Dictionary, point: Dictionary, cached := {}, areas: RefCounted = null) -> Dictionary:
	if not point.ok: return point
	var coverage := cached
	if cached.get("pixel") != point.pixel:
		coverage = registry.point_query(Geo.DOMAIN,{"op":"political","pixel":point.pixel})
		if not coverage.ok: return coverage
		coverage.pixel = point.pixel
	return {"ok":true,"coverage":coverage,"point":point,"region":coverage.region,
		"site_region":route.site_region,"terrain":areas.classification(point) if areas != null else {"available":false}}

func prepare(route: Dictionary, side: String, pose: Vector3, offset := Vector3.ZERO, areas: RefCounted = null) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var registry: RefCounted = w._assembly().registry
	var policy: Dictionary = registry.query(Policy.DOMAIN,"policy","active")
	if not policy.ok: return policy
	var resolved := resolve(registry,route,Routes.travel(route,pose,side,offset))
	if not resolved.ok: return resolved
	if not safe(pose): return refuse("Landing outside verified local precision.")
	if areas == null: areas = w.residency
	if side == "exterior" and (not areas._exterior or areas._host != route.get("exterior",route.get("host")) or areas._content != registry.content_ticket()):
		return refuse("Required exterior membership assignment unavailable.")
	resolved.membership = areas.membership(pose,offset,resolved.point) if side == "exterior" else Location.empty()
	if side == "building": resolved.membership = Buildings.membership(route)
	if not resolved.membership.ok: return resolved.membership
	if side == "exterior":
		var fit: Dictionary = areas.prepare_terrain(route,resolved.point,offset)
		if not fit.ok: return fit
		resolved.terrain = areas.classification(resolved.point)
		if route.has("doorway") and not resolved.terrain.available: return refuse("Landing terrain unavailable.")
	if side == "dungeon": resolved.membership.interior = [route.dungeon]
	return {"ok":true,"route":route,"policy":policy.record.value,"ticket":registry.content_ticket(),
		"offset":offset,"resolved":resolved,"pose":pose,"side":side}

func initialize(scope: String) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if scope != w._scope or active(): return refuse("Expected new scoped spatial assignment.")
	var s: Dictionary = w._state
	var candidates: Array = w.routes().anchors(s.layout,s.area.kind) if s.area.kind != "building" else []
	if s.area.kind == "building":
		var area := Buildings.site(w._assembly().registry,s.area.host,s.location)
		if area.is_empty() or area.version != s.area.version or w._assembly().building_link(w._ticket,s.area.entrance).is_empty(): return refuse("Required building assignment changed.")
		candidates.append(Buildings.anchor(area,s.area))
	if candidates.is_empty() and not s.has("traversal"):
		# Older standalone M2 rooms have no exterior mapping.
		var scenarios := preload("res://scripts/data/m2_scenarios.gd")
		return refuse("Missing required dungeon anchor.") if s.get("scenario",{}).get("key") == scenarios.ENTRY_KEY else {"ok":true}
	var route := {}
	var expected: String = s.get("traversal",{}).get("doorway","")
	if s.area.kind == "exterior" and s.get("traversal",{}).has("site"):
		var home: Dictionary = w.routes().saved_home(s)
		if not home.ok: return refuse("Required dungeon terrain host unavailable.")
		expected = home.route.doorway
	for r: Dictionary in candidates:
		if r.site != s.location: continue
		if s.area.kind != "building" and s.has("traversal") and expected != r.doorway: continue
		if not route.is_empty() and (r.pixel != route.pixel or r.tile_origin != route.tile_origin or r.site_region != route.site_region):
			return refuse("Ambiguous WORLD site anchor.")
		route = r
	if route.is_empty(): return refuse("Required geographic site unavailable.")
	var pose: Dictionary = w._core.get_ref().placement.ground_context(scope)
	if not pose.ok or pose.ticket != w._ticket: return refuse("Placement and WORLD layout disagree.")
	var candidate := prepare(route,s.area.kind,pose.position,w._assembly().layout_offset(w._ticket))
	if not candidate.ok: return candidate
	if not w.residency.ready(pose.position-candidate.offset): return refuse("Missing required surrounding collision.")
	install(candidate,pose.serial,false)
	return {"ok":true}

## Same-layout teleports can be refused before MOVE mutates its facing
## or capsule. The subsequent placement signal still checks the actual pose.
func accepts_placement(scope: String, ticket: Dictionary, pose: Vector3) -> bool:
	if not active(): return true
	var w: RefCounted = _world.get_ref()
	if scope != w._scope or ticket != w._ticket or not safe(pose) or not current(w._core.get_ref().placement): return false
	return w.residency.ready(pose-translation) and resolve(w._assembly().registry,_route,Routes.travel(_route,pose,_view.area,translation),_coverage).ok

func install(candidate: Dictionary, serial: int, notify: bool) -> void:
	_generation += 1
	music = ExteriorMusic.new()
	_route = candidate.route
	_policy = candidate.policy
	_ticket = candidate.ticket
	translation = candidate.offset
	_pose = candidate.pose
	_serial = serial
	_world.get_ref().residency.publish(_generation)
	_publish(candidate.resolved,notify,{},"door")

func _publish(resolved: Dictionary, notify: bool, shift: Dictionary, cause: String) -> void:
	var w: RefCounted = _world.get_ref()
	var previous := _view
	var from_pose := _local_pose
	_local_pose = _pose-translation
	_coverage = resolved.coverage
	_view = resolved.point.merged({"session":w._scope,"layout":w._state.layout,"site":_route.site,"visit":w._state.area.get("visit",w._state.visit.id),
		"area":w._state.area.kind,"site_region":resolved.site_region,"region":resolved.region,
		"terrain":resolved.terrain,"origin":translation,"generation":_generation,"doorway":w._state.area.get("entrance",w._state.get("traversal",{}).get("doorway",""))})
	_view.merge(resolved.membership)
	if _view.area == "exterior" and (cause == "door" or not shift.is_empty() or previous.get("pixel") != _view.pixel):
		if not w.residency.commit_frame(_route,_view): return _recover("Terrain frame unavailable.")
	var old_music := music.winner
	if _view.area=="exterior":
		var entered: bool = music.pixel!=_view.pixel
		var tied := music.ambiguous
		if entered: music.prepare(w._assembly().registry,_route,_view.pixel)
		music.select(_view.town,_pose,translation)
		if music.ambiguous and (entered or not tied):
			w._core.get_ref().diagnostic.emit("Ambiguous music approaches at %s in %s. Using ordinary outdoor music." % [str(_view.pixel),w._scope])
	if not notify or previous.is_empty(): return
	var published := _view
	if previous.pixel!=published.pixel:
		w._core.get_ref().climate._crossed(previous.pixel,published.pixel)
		if not is_same(published,_view): return
	# On an unpopulated floor only a pixel/region or layout change can
	# change the geographic context. Keep ordinary pose updates cheap.
	var change := {}
	if cause == "door" or not w.residency._presence.is_empty() or previous.towns != published.towns or previous.pixel != published.pixel or previous.region != published.region:
		change = Location.change(previous,published,cause,_transition+1,published.doorway if cause == "door" else "")
	if not change.is_empty():
		_transition += 1
		_context_delivery = change
		change.from_pose = from_pose
		change.to_pose = _local_pose
		change.quest_entrance = previous.doorway if previous.area in ["dungeon","building"] and cause=="door" else change.entrance
		w._core.get_ref().quests.sites.changed(self,change)
		change.erase("quest_entrance")
		change.erase("from_pose")
		change.erase("to_pose")
		w._core.get_ref().civilians.changed(self,change)
		_context_delivery = {}
		w.context_changed.emit(change.duplicate(true))
		if not is_same(published,_view) or _transition != change.transition: return
		var source := {"session":w._scope,"transition":change.transition,"cause":cause,"entrance":change.entrance}
		for reaction: Dictionary in change.reactions:
			if not is_same(published,_view): return
			w.scope_changed.emit(source.merged(reaction).duplicate(true))
		for site: String in change.offers:
			if not is_same(published,_view): return
			_offer = source.merged({"site":site})
			w.discovery.entered(self,_offer)
			var event := _offer.duplicate()
			_offer = {}
			w.discovery_entry.emit(event)
	if not is_same(published,_view): return
	if published.area=="exterior" and old_music!=music.winner and change.is_empty():
		w.music_area_changed.emit()
		if not is_same(published,_view): return
	if not shift.is_empty(): w.origin_shifted.emit(shift.duplicate(true))
	if is_same(published,_view) and previous.pixel != published.pixel:
		w.pixel_changed.emit(previous.pixel.duplicate(),published.pixel.duplicate())
	if is_same(published,_view) and previous.region != published.region:
		w.region_changed.emit(previous.region,published.region)

func delivering(offer: Dictionary) -> bool:
	var w: RefCounted = _world.get_ref()
	return not _offer.is_empty() and is_same(_offer,offer) and offer.transition == _transition and offer.session == w._scope and offer.cause in ["movement","travel","scripted","general","coordinate","recall","door"] and w._source.is_empty() and current(w._core.get_ref().placement) and _view.area == "exterior" and offer.site in _view.eligible

func current(placement: Node3D) -> bool:
	var w: RefCounted = _world.get_ref()
	return _pending.is_empty() and active() and _view.session == w._scope and _view.layout == w._state.layout and _ticket == w._assembly().registry.content_ticket() and placement.frame_matches(w._scope,w._ticket,_serial,_pose) and w._assembly().layout_offset(w._ticket) == translation

func durable() -> Dictionary:
	if not active(): return {}
	var saved := {"frame":Routes.FRAME,"translation":Context.vector(translation),"site_region":_view.site_region,
		"region":_view.region,"anchor":Routes.geography(_route,Vector3.ZERO,"dungeon")}
	# Paired exteriors carry this evidence in their required door versions.
	if _route.has("coverage"): saved["coverage"] = _route.coverage
	if _view.area == "exterior" and _route.has("doorway"):
		var areas: RefCounted = _world.get_ref().residency
		saved["support"] = areas._window.coverage.support_key(point())
	return saved

func point() -> Dictionary:
	return {"ok":true,"frame":Routes.FRAME,"pixel":_view.pixel.duplicate(),"offset":_view.offset.duplicate(),"height":_view.height}

static func safe(p: Vector3) -> bool:
	return p.is_finite() and p.x*p.x+p.z*p.z <= Policy.LIMIT_XZ*Policy.LIMIT_XZ and absf(p.y) <= Policy.LIMIT_Y

static func delta_for(p: Vector3, policy: Dictionary) -> Vector3:
	# Binary quarter metres keep the accumulated origin exact. Only correct
	# axes that are due, leaving at most 0.177 m horizontal or 0.125 m vertical.
	var delta := Vector3.ZERO
	if p.x*p.x+p.z*p.z >= policy.horizontal_m*policy.horizontal_m:
		delta.x = -snappedf(p.x,0.25)
		delta.z = -snappedf(p.z,0.25)
	if absf(p.y) >= policy.vertical_m: delta.y = -snappedf(p.y,0.25)
	return delta

func _recover(reason: String) -> void:
	var w: RefCounted = _world.get_ref()
	_pending = {}
	w._core.get_ref().required_service_lost(w._scope,"WORLD frame: "+reason)

## Recall and other accepted same-layout placements publish at commitment.
## Only ordinary completed physics steps can perform a translation.
func synchronize(placement: Node3D, movement: Dictionary = {}) -> void:
	var w: RefCounted = _world.get_ref()
	if not active() or not w._source.is_empty() or not _pending.is_empty(): return
	var c: RefCounted = w._core.get_ref()
	var pose: Vector3 = placement.frame_position()
	var serial: int = placement.placement_serial()
	if not placement.frame_matches(w._scope,w._ticket,serial,pose) or not safe(pose) or _ticket != w._assembly().registry.content_ticket() or w._assembly().layout_offset(w._ticket) != translation:
		return _recover("Inconsistent or unsafe committed pose.")
	var changed := pose != _pose or serial != _serial
	var delta := delta_for(pose,_policy) if not movement.is_empty() else Vector3.ZERO
	if not changed and delta == Vector3.ZERO: return
	_pose = pose
	_serial = serial
	if c.climate.policy.get("zones",{}).has(_view.layout) and pose-translation!=_local_pose:
		if not c.timed_effects.career.refresh_environment().ok: return _recover("Exposure unavailable.")
	if _view.area != "exterior" and delta == Vector3.ZERO:
		var previous := _local_pose
		_local_pose = pose-translation
		if _view.area=="dungeon" and previous!=_local_pose:
			var loc: Node = w._assembly()
			if loc.castle_at(w._ticket,pose)!=loc.castle_at(w._ticket,previous+translation):
				w.music_area_changed.emit()
		if not c.quests.sites.rooms.is_empty() and previous!=_local_pose:
			_transition += 1
			_context_delivery = {"session":w._scope,"transition":_transition,"cause":"movement","entrance":"",
				"previous":_view,"current":_view,"from_pose":previous,"to_pose":_local_pose}
			c.quests.sites.changed(self,_context_delivery)
			_context_delivery = {}
		return
	var resolved := resolve(w._assembly().registry,_route,Routes.travel(_route,pose,_view.area,translation),_coverage,w.residency if _view.area == "exterior" else null)
	if not resolved.ok: return _recover(resolved.get("reason","Invalid geographic point."))
	if _view.area == "exterior":
		if _route.has("doorway") and not resolved.terrain.available: return _recover("Missing installed support.")
		resolved.membership = w.residency.membership(pose,translation,resolved.point)
		if not resolved.membership.ok: return _recover("Ambiguous settlement membership.")
	elif _view.area == "building": resolved.membership = Buildings.membership(_route)
	else:
		resolved.membership = Location.empty()
		resolved.membership.interior = _view.interior
	var shift := {}
	if not _landing_shift.is_empty():
		shift = _landing_shift
		_landing_shift = {}
		_generation += 1
		w.residency.rebase(_generation)
		_translate_dependents(c,shift.delta)
		w.crossing.shell().translate_presentation(shift.delta,translation)
	if delta != Vector3.ZERO and c.gates.effective_rate() > 0.0 and not w.crossing.busy() and not c.busy():
		var result := _shift(w,c,delta,movement)
		if not result.ok: return _recover(result.reason)
		shift = result.get("event",{})
		if not shift.is_empty() and resolved.terrain.available:
			resolved.terrain = w.residency.classification(resolved.point)
			if not resolved.terrain.available: return _recover("Lost terrain during origin shift.")
	_publish(resolved,true,shift,"movement" if not movement.is_empty() else w.crossing.placement_cause())

func authorizes(request: Dictionary) -> bool:
	return not _pending.is_empty() and request == _pending and _pending.generation == _generation

func authorized_pose(scope: String, serial: int, pose: Vector3, delta: Vector3) -> bool:
	return not _pending.is_empty() and _pending.session == scope and _pending.generation == _generation and _pending.layout == _view.layout and _pending.placement_serial == serial and _pending.pose == pose and _pending.delta == delta

func _shift(w: RefCounted, c: RefCounted, delta: Vector3, movement: Dictionary) -> Dictionary:
	var shell: RefCounted = w.crossing.shell()
	var loc: Node = w._assembly()
	var actors: Node3D = c.enemies.placement
	var next := translation+delta
	if not Routes.Frame.origin_bounded(next) or not loc.frame_current(w._ticket,translation):
		return refuse("Layout or collision unavailable.")
	var target := Routes.travel(_route,_pose+delta,_view.area,next)
	var source := Routes.travel(_route,_pose,_view.area,translation)
	if not target.ok or not source.ok or target.pixel != source.pixel or absf(target.height-source.height) > 0.001 or absf(target.offset[0]-source.offset[0]) > 0.001 or absf(target.offset[1]-source.offset[1]) > 0.001:
		return refuse("Recenter would alter geography.")
	if not is_instance_valid(actors) or not shell.presentation_frame_ready():
		return refuse("Required spatial participant unavailable.")
	# Retry only settled work on the intact frame. No queued request survives a tick.
	if not shell.ground.frame_ready() or not c.archery.crossing_ready() or not c.casting.frame_ready() or not c.interactions.crossing_ready() or not c.movement.frame_ready() or c.sensing._busy or c._save_capture:
		return {"ok":true}
	if not actors.frame_ready(w._scope,w._ticket,delta):
		if not actors.in_flight(): return refuse("Missing or stale actor collision.")
		return {"ok":true}
	if not current(c.placement): return refuse("Pose changed during preparation.")
	var hold: int = c.gates.begin_origin(w._scope)
	if hold == 0: return {"ok":true}
	_pending = {"session":w._scope,"layout":_view.layout,"generation":_generation,"placement_serial":_serial,"pose":_pose,"delta":delta}
	# No observer, deferred work or yield between the first transform and
	# publication. Roll back collision on refusal before touching live facts.
	loc.set_layout_offset(next)
	if not w.residency.recheck_space():
		loc.set_layout_offset(translation)
		w.residency.recheck_space()
		_pending = {}
		c.gates.end_origin(hold)
		return refuse("Terrain translation failed.")
	actors.translate_bodies(delta)
	var applied: Dictionary = shell.ground.origin_shift(self,_pending)
	if not applied.ok:
		actors.translate_bodies(-delta)
		loc.set_layout_offset(translation)
		w.residency.recheck_space()
		_pending = {}
		c.gates.end_origin(hold)
		return refuse(applied.get("reason","Failed spatial application."))
	_translate_dependents(c,delta)
	for key: String in ["position","base","view_position"]:
		if movement.has(key): movement[key] += delta
	movement.placement_serial = applied.serial
	var event := {"session":w._scope,"layout":_view.layout,"previous":_generation,"current":_generation+1,"delta":delta,"origin":next}
	translation = next
	_pose += delta
	_serial = applied.serial
	_generation += 1
	w.residency.rebase(_generation)
	shell.translate_presentation(delta,next)
	_pending = {}
	c.gates.end_origin(hold)
	return {"ok":true,"event":event}

static func _translate_dependents(c: RefCounted, delta: Vector3) -> void:
	c.automap.translate_frame(delta)
	c.sensing.translate_frame(delta)
	c.movement.translate_frame(delta)
	c.archery.translate_frame(delta)
	c.casting.translate_frame(delta)
	c.interactions.translate_frame(delta)

## Unlike a walking rebase, MOVE places directly into the new frame. The
## source pose is never moved to an out-of-range intermediate position.
## Stage geometry only, restore it on refusal, publish via pose_committed.
func land(owner: Object, ticket: Dictionary, target: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	var refused := refuse("Travel frame unavailable.")
	if owner!=w.crossing or not owner.placing(ticket,target) or owner.placement_cause() not in ["travel","scripted"] or not current(c.placement) or not _landing_shift.is_empty(): return refused
	var p := Routes.Frame.vector(target.position)
	var next := -p.snapped(Vector3.ONE*0.25)
	var delta := next-translation
	var loc: Node = w._assembly()
	var actors: Node = c.enemies.placement
	if not Routes.Frame.origin_bounded(next) or not loc.frame_current(w._ticket,translation) or not actors.frame_ready(w._scope,w._ticket,delta): return refused
	if not owner.shell().presentation_frame_ready() or not owner.shell().ground.frame_ready() or not c.movement.frame_ready() or c.sensing._busy: return refused
	var before := translation
	loc.set_layout_offset(next)
	if not w.residency.recheck_space():
		loc.set_layout_offset(before)
		w.residency.recheck_space()
		return refused
	actors.translate_bodies(delta)
	translation = next
	_landing_shift = {"session":w._scope,"layout":_view.layout,"previous":_generation,"current":_generation+1,"delta":delta,"origin":next}
	var landed: Dictionary = c.placement.local_arrival(owner,ticket,target)
	if not landed.ok:
		_landing_shift = {}
		translation = before
		actors.translate_bodies(-delta)
		loc.set_layout_offset(before)
		if not w.residency.recheck_space(): _recover("Travel frame rollback failed.")
	return landed

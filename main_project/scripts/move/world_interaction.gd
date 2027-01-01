extends RefCounted
## MOVE intent/lease coordinator. ITEM alone owns possessions and commitment.
const Data = preload("res://scripts/data/interactions.gd")
const ORDER := ["steal","grab","info","talk"]
var _entrance := {} # Only the synchronous deliberate activation owns this ray.
const Greeting = preload("res://scripts/ui/shop_greeting.gd")
const Buildings = preload("res://scripts/world/building_routes.gd")
const TARGET_LAYER := 1 << 20
var _core: WeakRef
var _shell: WeakRef
var _provider: WeakRef
var _player: WeakRef
var _context := {}
var _scope := ""
var _declaration := {}
var _hold := -1
var _sequence := -1
var _serial := 0
var _notice_sequence := 0 # Scoped UI context only; never a gameplay request ID.
var _lease := {}
var _permit := {}
var _permit_record := {}
var _permit_lease := ""
var _permit_binding := 0
var _moves := {}
var _busy := false
var _targets := {} # collider instance -> owner-issued target identity
var _containers := {} # registered LOC target -> exact collection/geometry
var _bindings := {} # target identity -> weak collider / incarnation / position
var _incarnation := 0
var _following := false
var _mechanism_request := {}
func mechanism_request_current(target: Dictionary, selected: String) -> bool:
	return not _mechanism_request.is_empty() and target == _mechanism_request.target and selected == _mechanism_request.mode and _current(target,_mechanism_request.inspection)
func _reach_key(target: Dictionary) -> String:
	if target.category=="fixture": return "ordinary"
	# Existing DATA defines the same reach for all placed mechanism targets.
	return "door" if target.category in ["mechanism","passage","entrance","building_exit"] else target.category

func register_mechanism(owner: Node, key: String) -> bool:
	var assembly: Node = _core.get_ref().placement.assembly
	# Native LOC can become live before this owner's hydrate phase. Let the
	# target synchronizer retry after binding; never publish empty/old scope IDs.
	if owner != assembly.mechanism_owner() or not owner.live() or _scope.is_empty() or _scope != owner.scope(): return false
	var s: Dictionary = owner.target_binding(self,key)
	if not s.ok or s.category not in ["door","mechanism"] or not s.capabilities is Array or "inspect" not in s.capabilities: return false
	var target := {"session":_scope,"id":s.id,"key":key,"category":s.category,"capabilities":s.capabilities.duplicate(),"ticket":owner.ticket.duplicate(true),"policy":"ordinary"}
	_targets[s.area.get_instance_id()] = target
	_targets[s.body.get_instance_id()] = target
	_bind_target(s.area,s.id)
	_targets[s.body.get_instance_id()].incarnation = _bindings[s.id].incarnation
	return true
func _mechanism(t: Dictionary, selected: String) -> Dictionary:
	var owner: Node = _core.get_ref().placement.assembly.mechanism_owner()
	if owner == null or not _current(t,selected == "info"): return result("blocked","The mechanism changed.")
	var inspection: bool = selected == "info" and not owner.info_operates(t.key)
	if not inspection:
		var access := _access(t)
		if not access.ok or (selected == "info" and not _public_access(access.facts)): return result("blocked","Required mechanism access is unavailable.")
	_mechanism_request = {"target":t.duplicate(true),"mode":selected,"inspection":inspection}
	var outcome := {"ok":true,"kind":"not-applicable"}
	if ("open" in t.capabilities or "lock" in t.capabilities) and owner.admits_prepared_mode(selected):
		outcome = _core.get_ref().object_spells.door(self,t,selected)
	if outcome.ok and outcome.kind == "not-applicable": outcome = owner.activate(self,t,selected)
	_mechanism_request.clear()
	if not outcome.ok:
		_core.get_ref().diagnostic.emit(outcome.get("reason","Mechanism unavailable."))
		if _scope.is_empty() or t.session != _scope: return result("blocked")
		var profile := policy(t.policy)
		return result("blocked",profile.record.value.feedback.unavailable if profile.ok else "","blocked")
	var semantic := "mechanism."+str(outcome.get("kind","result"))
	var handled := result("handled",outcome.get("reason",""),semantic)
	# A normal locked-door response can share a kind with a prepared Lock.
	if outcome.has("prepared_action"): handled["prepared_action"] = outcome.prepared_action
	return handled
var _routes: Array = []
var diagnostics: Array = []
var mode := "grab"
var last_result := {}
var pending := {}
var persistence: RefCounted
signal changed
signal handoff_pending(session: String)
signal routine_notice(session: String, descriptor: Dictionary)
func _init(core: RefCounted) -> void:
	_core = weakref(core); core.state_changed.connect(on_core_state)
	persistence = preload("res://scripts/move/interaction_persistence.gd").new(self)
func on_core_state(_old: Dictionary, current: Dictionary, _reason: String) -> void:
	if not _core.get_ref().busy() and current.get("ready",false) and current.get("session") == _scope: return
	cancel_hold()
	if not _lease.is_empty(): _lease.invalidated = true
	if not pending.is_empty(): pending.invalidated = true
func result(kind: String, reason := "", semantic := "") -> Dictionary:
	var value := {"ok":kind == "handled","kind":kind,"reason":reason}
	if not semantic.is_empty(): value.notice_key = semantic
	return value
func attach(shell: RefCounted) -> void:
	_shell = weakref(shell)
	shell.action_input.invalidated.connect(cancel_hold)
	shell.action_input.controller_changed.connect(cancel_hold)
func cancel_hold(_reason := "") -> void: _hold = -1
func bind_services(scope: String, services: Array) -> Dictionary:
	var retained_mode := mode
	var native: bool = _core.get_ref()._operation.has("native_runtime_permit")
	var result := _bind_services(scope,services)
	if native: mode = retained_mode
	return result

func _bind_services(scope: String, services: Array) -> Dictionary:
	_provider = null; _declaration.clear(); _scope = scope; mode = "grab"; _routes.clear(); diagnostics.clear()
	_notice_sequence = 0
	for service: Dictionary in services:
		if not service.has("world_interaction"): continue
		var d: Variant = service.world_interaction
		if _provider != null or not d is Dictionary or not _core.get_ref()._plain_data(d,true) or d.get("contract") != Data.VERSION or d.get("spell") not in ["none","participant"] or typeof(d.get("controlled")) != TYPE_BOOL or not service.provider.has_method("interaction_access") or not service.provider.has_method("interaction_revision") or not d.get("routes",[]) is Array or d.get("routes",[]).size() > 64: return {"ok":false,"kind":"invalid_interaction_provider"}
		if d.spell == "participant" and (not service.provider.has_method("interaction_spell") or not service.provider.has_method("interaction_spell_state")): return {"ok":false,"kind":"required_spell_provider"}
		_provider = weakref(service.provider); _declaration = d.duplicate(true)
		var seen := {}
		for route: Variant in d.get("routes",[]):
			if not route is Dictionary or not Data.E.keys(route,["id","role","order"]) or not Data.E.IDs.valid_id(route.id) or seen.has(route.id) or route.role not in ["quest_override","mod_replace","observe_attempt","observe_result"] or typeof(route.order) != TYPE_INT or abs(route.order) > 1000000 or not d.controlled or not service.provider.has_method("interaction_route"): return {"ok":false,"kind":"invalid_interaction_routes"}
			seen[route.id] = true; _routes.append(route.duplicate(true))
	_routes.sort_custom(func(a: Dictionary,b: Dictionary): return a.order < b.order if a.order != b.order else a.id < b.id)
	return {"ok":true}
func bind_player(owner: Object, value: Dictionary) -> void:
	# The shell has already validated the actual player equipment/inventory.
	_player = weakref(owner); _context = value.duplicate(true); _context.erase("remote"); _context.erase("world_access")

## Each accepted binding has its own weak reference even when the same
## requester is reattached. This is a transient UI fence, never a save ID.
func player_inventory_binding() -> int:
	return _player.get_instance_id() if _player != null and _player.get_ref() != null else 0

func player_inventory_context(scope: String, actor: String) -> Dictionary:
	# Read the existing admitted binding, not private fields of a replaceable UI.
	# ITEM still validates the requestor/context for every equipment/custody read.
	var core: RefCounted = _core.get_ref()
	if core == null or scope != _scope or core.snapshot().session != scope or not core.snapshot().ready or core.player_actor != actor or _context.get("session") != scope or _context.get("actor") != actor or _player == null or _player.get_ref() == null: return {"ok":false,"kind":"stale_inventory_context"}
	return {"ok":true,"requester":_player,"context":_context.duplicate(true)}
func policy(id := "ordinary") -> Dictionary:
	return _core.get_ref().items.definitions.query(Data.DOMAIN,"profiles",id)
func select_mode(value: String) -> bool:
	if value not in ORDER or mode == value: return false
	mode = value; changed.emit()
	routine_notice.emit(_scope,{"key":"interaction.mode","context":mode,"text":mode_label(),"group":"interaction.mode","mode":mode})
	return true
func mode_label() -> String:
	var p := policy()
	return str(p.record.value.mode_labels[mode]) if p.ok else mode.capitalize()
func edge(e: Dictionary) -> bool:
	if e.action not in ["activate","steal_mode","grab_mode","info_mode","talk_mode","next_mode","previous_mode"]: return false
	var shell: RefCounted = _shell.get_ref()
	if not shell.action_input.context_current(e) or int(e.sequence) <= _sequence: return true
	_sequence = e.sequence
	if e.action != "activate":
		if e.kind == "started":
			if e.action in ["next_mode","previous_mode"]: select_mode(ORDER[posmod(ORDER.find(mode)+(1 if e.action == "next_mode" else -1),4)])
			else: select_mode(e.action.trim_suffix("_mode"))
		return true
	if e.kind == "started": _hold = e.hold; return true
	if e.kind != "released" or e.hold != _hold: return true
	_hold = -1
	last_result = activate()
	if _scope == e.session: _feedback(last_result)
	return true

func _feedback(outcome: Dictionary) -> void:
	# Deferred prompts and committed transfers have independent owners.
	if outcome.kind not in ["handled","blocked"]: return
	var reason: String = outcome.get("reason","")
	# Occlusion by an ordinary wall is a silent blocked ray.
	if reason.is_empty(): return
	var key: String = outcome.get("notice_key",outcome.kind)
	var notice := {"key":"interaction."+key,"context":outcome.get("notice_context",key)+":"+mode,"text":reason}
	if outcome.has("prepared_action"): notice["prepared_action"] = outcome.prepared_action
	routine_notice.emit(_scope,notice)

func _physics() -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if _shell == null or _shell.get_ref() == null or core.busy() or not core.snapshot().ready or _scope != core.snapshot().session or core.snapshot().status != "alive": return {"ok":false}
	var shell: RefCounted = _shell.get_ref()
	if not is_instance_valid(shell.placement): return {"ok":false}
	var pose: Dictionary = shell.placement.ground_context(_scope)
	if not pose.ok: return pose
	var space: PhysicsDirectSpaceState3D = core.enemies.placement.assembly.placement_space(pose.ticket)
	var physical: Dictionary = shell.placement.sensory_pose(_scope,pose.ticket)
	if space == null or not physical.ok: return {"ok":false}
	return {"ok":true,"space":space,"exclude":[physical.rid],"ticket":pose.ticket.duplicate(true),"serial":pose.serial}
func register_corpse(collider: Area3D, s: Dictionary) -> bool:
	var core: RefCounted = _core.get_ref()
	if not core.corpses.current(s.session,s.actor) or s.session != _scope: return false
	_targets[collider.get_instance_id()] = {"session":s.session,"actor":s.actor,"id":s.corpse,"category":"corpse","ticket":s.source.layout_ticket.duplicate(true),"position":s.placement.position.duplicate(),"policy":s.policy.get("interaction","")}
	_bind_target(collider,s.corpse)
	return true

## Preserve the actual query shape and its policy offset. Invalidate any
## previous ray even if the same member later returns to its original pose.
func move_corpse(area: Area3D, actor: String, corpse: String, point: Vector3) -> void:
	var t: Dictionary = _targets.get(area.get_instance_id(),{})
	if t.get("category") != "corpse" or t.actor != actor or t.id != corpse or t.session != _scope: return
	var binding: Dictionary = _bindings.get(corpse,{})
	if binding.is_empty() or binding.collider.get_ref() != area: return
	var offset: float = area.get_meta("centre_height")
	area.global_position = _core.get_ref().world.spatial.translation+point+Vector3.UP*offset
	area.force_update_transform()
	t.position = [point.x,point.y,point.z]
	_incarnation += 1
	t.incarnation = _incarnation
	binding.incarnation = _incarnation
	binding.position = area.global_position

func _bind_target(collider: CollisionObject3D, id: String) -> void:
	_incarnation += 1
	_bindings[id] = {"collider":weakref(collider),"incarnation":_incarnation,"position":collider.global_position}
	_targets[collider.get_instance_id()].incarnation = _incarnation
func unregister(collider: Object) -> void:
	var t: Dictionary = _targets.get(collider.get_instance_id(),{})
	if not t.is_empty(): _bindings.erase(t.id); _containers.erase(t.id)
	_targets.erase(collider.get_instance_id())
## LOC composition only: registering a container never creates contents/access.
func register_container(owner: Object, collider: CollisionObject3D, target: Dictionary) -> Dictionary:
	if _provider == null or owner != _provider.get_ref() or target.get("session") != _scope or not Data.E.IDs.valid_id(target.get("id","")) or target.get("category") != "ordinary" or not target.get("container") is Dictionary or not target.get("ticket") is Dictionary or not target.get("position") is Array or not target.get("context") is String or not policy(target.get("policy","")).ok: return result("blocked","Container binding unavailable.")
	if _containers.has(target.id) or _targets.has(collider.get_instance_id()): return result("blocked","Target identity already bound.")
	_containers[target.id] = target.duplicate(true); _targets[collider.get_instance_id()] = target.duplicate(true)
	_bind_target(collider,target.id)
	return {"ok":true}
## Interaction areas have no weapon collision. Qualify the exact registered
## body and current WORLD custody before a contact ray may pass through.
func pickup_area(scope: String, ticket: Dictionary, body: Area3D) -> bool:
	if scope!=_scope or body.collision_layer!=TARGET_LAYER: return false
	var c: RefCounted = _core.get_ref()
	if ticket!=c.world._ticket: return false
	if not c.quest_members.target(body).is_empty(): return true
	var t: Dictionary = _targets.get(body.get_instance_id(),{})
	if t.get("category")!="ordinary" or t.ticket!=ticket or t.session!=scope: return false
	var binding: Dictionary = _bindings.get(t.id,{})
	if binding.get("incarnation")!=t.incarnation or binding.collider.get_ref()!=body or binding.position!=body.global_position: return false
	return c.world.treasure.target_current(t) or c.world.piles.target_current(t)

func target() -> Dictionary:
	var physics := _physics()
	if not physics.ok: return result("blocked")
	var shell: RefCounted = _shell.get_ref()
	var ray: Dictionary = shell.view.ray_context(_scope)
	if not ray.ok: return result("blocked")
	var index: Dictionary = _core.get_ref().items.definitions.domain_index(Data.DOMAIN)
	if not index.ok: return result("blocked")
	var query := PhysicsRayQueryParameters3D.create(ray.origin,ray.origin+ray.direction*float(index.ray_metres),0xFFFFFFFF,physics.exclude)
	var hit: Dictionary = physics.space.intersect_ray(query)
	var areas := PhysicsRayQueryParameters3D.create(query.from,query.to,TARGET_LAYER,physics.exclude)
	areas.collide_with_bodies = false; areas.collide_with_areas = true
	var area_hit: Dictionary = physics.space.intersect_ray(areas)
	if not area_hit.is_empty() and (hit.is_empty() or ray.origin.distance_squared_to(area_hit.position) < ray.origin.distance_squared_to(hit.position)): hit = area_hit
	if hit.is_empty(): return result("not_applicable")
	if not _core.get_ref().world.residency.sight_ready(physics.ticket,ray.origin,hit.position): return result("blocked")
	var s: Dictionary = _targets.get(hit.collider.get_instance_id(),{})
	if s.is_empty() and hit.collider is StaticBody3D:
		var people: RefCounted = _core.get_ref().placed_people
		if people.live!=null or not people.generated.is_empty():
			var person: Dictionary = people.target(physics.ticket,hit.collider)
			if not person.is_empty():
				s = {"session":_scope,"id":person.actor,"actor":person.actor,"category":"npc","ticket":physics.ticket,
					"policy":"npc-visible","placed":person,"collider":hit.collider.get_instance_id()}
			elif people.live!=null and not people.live.fixtures.is_empty():
				var f: Dictionary = people.live.fixture(hit)
				if not f.is_empty():
					s = {"session":_scope,"id":f.id,"category":"fixture","ticket":physics.ticket,"policy":"ordinary",
						"fixture":f,"eye":[ray.origin.x,ray.origin.y,ray.origin.z],"activation":people._incarnation,"collider":hit.collider.get_instance_id(),"shape":hit.shape}
	if s.is_empty() and hit.collider is Area3D:
		var member: Dictionary = _core.get_ref().quest_members.target(hit.collider)
		if not member.is_empty() and shell.view.ray_context_current(ray):
			return {"ok":true,"target":{"session":_scope,"ticket":physics.ticket,"id":member.role,"policy":"ordinary",
				"category":"ordinary","member":member,"distance":ray.origin.distance_to(hit.position)}}
		var crowd: RefCounted = _core.get_ref().civilians
		var token: Dictionary = crowd.visuals.binding(hit.collider)
		if not crowd.current(token): return result("blocked")
		s = {"session":_scope,"id":token.actor,"actor":token.actor,"category":"npc","ticket":physics.ticket,
			"policy":"npc-visible","civilian":token,"collider":hit.collider.get_instance_id()}
	if s.is_empty():
		var core: RefCounted = _core.get_ref()
		var actor: Dictionary = core.enemies.placement.combat_actor(_scope,hit.collider)
		if not actor.ok:
			# Never skip the nearest wall, a nearer target area or an NPC.
			if not shell.view.ray_context_current(ray) or not hit.collider is StaticBody3D: return result("blocked")
			if hit.collider.has_meta("exterior_area"):
				if _provider == null or _provider.get_ref() != core.world: return result("blocked")
				var surface: Dictionary = core.world.residency.contact(physics.ticket,hit)
				if surface.has("portal"):
					var portal: Dictionary = surface.portal
					return {"ok":true,"target":{"category":"passage","session":_scope,"geometry_serial":physics.serial,
						"ticket":physics.ticket,"policy":"ordinary","site":portal.site,"area":surface.exterior_area,
						"id":portal.doorway,"version":portal.version,"distance":ray.origin.distance_to(hit.position),
						"hit":[hit.position.x,hit.position.y,hit.position.z]}}
				if surface.has("dungeon_pending"): return result("blocked",surface.dungeon_pending,"mode_unavailable")
				if not surface.get("unavailable","").is_empty(): return result("blocked",Greeting.label(shell,"unavailable","This house has nothing of value."),"mode_unavailable")
				var entry: Dictionary = surface.get("entrance",{})
				if not entry.get("ok",false) or ray.direction.dot(entry.normal) >= 0.0: return result("blocked")
				return {"ok":true,"target":{"category":"entrance","session":_scope,"geometry_serial":physics.serial,
					"ticket":physics.ticket,"policy":"ordinary","site":entry.site,"area":entry.area,"id":entry.entrance,
					"building":entry.building,"placement":entry.placement,"return_id":entry.return_id,"interior":entry.interior,
					"distance":ray.origin.distance_to(hit.position),"hit":[hit.position.x,hit.position.y,hit.position.z]}}
			if core.world._state.get("area",{}).get("kind") == "building":
				return _exit(physics,ray.origin,query.to,hit)
			return _passage(physics,ray.origin,query.to,hit.position,hit)
		var npc: Dictionary = core.enemies.sensory_actor(_scope,actor.actor)
		if not npc.ok or not npc.activated: return result("blocked")
		s = {"session":_scope,"id":actor.actor,"actor":actor.actor,"category":"npc","ticket":npc.layout_ticket,"position":[hit.collider.global_position.x,hit.collider.global_position.y,hit.collider.global_position.z],"policy":"npc-visible","collider":hit.collider.get_instance_id()}
	var resolved := s.duplicate(true)
	if s.category in ["door","mechanism"]:
		var owner: Node = _core.get_ref().placement.assembly.mechanism_owner()
		if owner == null: return result("blocked")
		var current: Dictionary = owner.projection(s.key)
		if not current.ok: return result("blocked")
		resolved.owner_revision = current.revision; resolved.definition = current.definition
		resolved.visit = current.visit
	resolved.geometry_serial = physics.serial
	resolved.distance = ray.origin.distance_to(hit.position)
	resolved.hit = [hit.position.x,hit.position.y,hit.position.z]
	if physics.ticket != s.ticket or not shell.view.ray_context_current(ray): return result("blocked")
	return {"ok":true,"target":resolved}

func _passage(physics: Dictionary, origin: Vector3, end: Vector3, point: Vector3, contact: Dictionary = {}) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var assembly: Node = core.placement.assembly
	if _provider == null or _provider.get_ref() != core.world or not assembly.has_method("traversal_contact"): return result("blocked")
	var binding: Dictionary
	if contact.is_empty():
		var excluded: Array[RID] = []
		excluded.assign(physics.exclude)
		var hit: Dictionary = assembly.geometry_ray(physics.ticket,origin,end,excluded)
		if not hit.get("found",false) or point.distance_to(hit.position) > 0.002: return result("blocked")
		binding = assembly.traversal_hit(physics.ticket,hit)
	else:
		binding = assembly.traversal_contact(physics.ticket,origin,contact)
	if not binding.ok: return result("blocked")
	return {"ok":true,"target":{"category":"passage","session":_scope,"geometry_serial":physics.serial,
		"ticket":physics.ticket,"policy":"ordinary","site":binding.route.site,"id":binding.doorway,
		"version":binding.route.version,"hit":[point.x,point.y,point.z],"distance":origin.distance_to(point)}}

func _exit(physics: Dictionary, origin: Vector3, end: Vector3, hit: Dictionary) -> Dictionary:
	var loc: Node = _core.get_ref().placement.assembly
	var exclude: Array[RID] = []
	exclude.assign(physics.exclude)
	var face: Dictionary = loc.geometry_ray(physics.ticket,origin,end,exclude)
	var door: Dictionary = face.get("entrance",{})
	if not door.get("binding_ready",false) or face.position.distance_to(hit.position) > 0.002 or hit.normal.dot(door.normal) < 0.999: return result("blocked")
	var link: Dictionary = loc.building_link(physics.ticket,door.link)
	if link.is_empty() or link.exit.id != door.id or (hit.position-origin).dot(link.exit.normal) >= 0.0: return result("blocked")
	return {"ok":true,"target":{"category":"building_exit","session":_scope,"geometry_serial":physics.serial,
		"ticket":physics.ticket,"policy":"ordinary","site":link.interior.location,"id":link.id,"interior":link.interior.id,
		"distance":origin.distance_to(hit.position),"hit":[hit.position.x,hit.position.y,hit.position.z]}}

## Recast the exact selected segment even under the crossing input hold.
## Check nearer bodies and target areas before consulting either door index.
func building_current(t: Dictionary) -> bool:
	var physics := _physics()
	if not physics.ok or _provider == null or _provider.get_ref() != _core.get_ref().world or t.get("session") != _scope or t.get("ticket") != physics.ticket or t.get("geometry_serial") != physics.serial or t.get("category") not in ["entrance","building_exit"]: return false
	var point := Vector3(t.hit[0],t.hit[1],t.hit[2])
	var aim: Dictionary = _shell.get_ref().view.combat_aim(_scope)
	var profile := policy(t.policy)
	if not aim.ok or not profile.ok or aim.origin.distance_to(point) > float(profile.record.value.reach.door)+0.00001: return false
	var end: Vector3 = point+aim.origin.direction_to(point)*0.025
	var ray := PhysicsRayQueryParameters3D.create(aim.origin,end,0xFFFFFFFF,physics.exclude)
	var hit: Dictionary = physics.space.intersect_ray(ray)
	if hit.is_empty() or not hit.collider is StaticBody3D or point.distance_to(hit.position)>0.002: return false
	var areas := PhysicsRayQueryParameters3D.create(aim.origin,point,TARGET_LAYER,physics.exclude)
	areas.collide_with_bodies = false
	areas.collide_with_areas = true
	if not physics.space.intersect_ray(areas).is_empty(): return false
	if t.category == "building_exit":
		var exit: Dictionary = _exit(physics,aim.origin,end,hit).get("target",{})
		return exit.get("id") == t.id and exit.site == t.site and exit.interior == t.interior
	var residency: RefCounted = _core.get_ref().world.residency
	if not residency.sight_ready(physics.ticket,aim.origin,point): return false
	var door: Dictionary = residency.contact(physics.ticket,hit).get("entrance",{})
	return door.get("area") == t.area and door.site == t.site and door.entrance == t.id and door.placement == t.placement and door.building == t.building and door.interior == t.interior and door.return_id == t.return_id and (point-aim.origin).dot(door.normal) < 0.0

func passage_current(t: Dictionary) -> bool:
	var physics := _physics()
	if not physics.ok or t.get("session") != _scope or t.get("ticket") != physics.ticket or t.get("geometry_serial") != physics.serial or t.get("category") != "passage": return false
	var point := Vector3(t.hit[0],t.hit[1],t.hit[2])
	var aim: Dictionary = _shell.get_ref().view.combat_aim(_scope)
	var profile := policy(t.policy)
	if not aim.ok or not profile.ok or aim.origin.distance_to(point) > float(profile.record.value.reach.door)+0.00001: return false
	var end: Vector3 = point+aim.origin.direction_to(point)*0.025
	if t.has("area"):
		var residency: RefCounted = _core.get_ref().world.residency
		if not residency.sight_ready(physics.ticket,aim.origin,point): return false
		var ray := PhysicsRayQueryParameters3D.create(aim.origin,end,0xFFFFFFFF,physics.exclude)
		var hit: Dictionary = physics.space.intersect_ray(ray)
		if hit.is_empty() or point.distance_to(hit.position) > 0.002: return false
		var surface: Dictionary = residency.contact(physics.ticket,hit)
		if not surface.has("portal") or surface.exterior_area != t.area: return false
		if [surface.portal.site,surface.portal.doorway,surface.portal.version] != [t.site,t.id,t.version]: return false
	else:
		var checked := _passage(physics,aim.origin,end,point)
		if not checked.ok or checked.target.id != t.id or checked.target.version != t.version or checked.target.site != t.site: return false
	var areas := PhysicsRayQueryParameters3D.create(aim.origin,point,TARGET_LAYER,physics.exclude)
	areas.collide_with_bodies = false
	areas.collide_with_areas = true
	return physics.space.intersect_ray(areas).is_empty()

func translate_frame(delta: Vector3) -> void:
	for binding: Dictionary in _bindings.values(): binding.position += delta

func crossing_ready() -> bool:
	return not _busy and not _following and _lease.is_empty() and pending.is_empty() and _moves.is_empty() and _permit.is_empty()

func retire_geometry(ticket: Dictionary) -> void:
	for id in _targets.keys():
		var target: Dictionary = _targets[id]
		if target.ticket != ticket: continue
		if _bindings.get(target.id,{}).get("incarnation") == target.get("incarnation"):
			_bindings.erase(target.id)
			_containers.erase(target.id)
		_targets.erase(id)
	cancel_hold()
## Only the collision owner supplies this witness. Collapse repeated faces of
## one body, never choose among distinct hits or look through an unknown solid.
func spell_contact(owner: RefCounted, context: Dictionary, contacts: Array, point: Vector3) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.casting.world or context.scope != _scope or contacts.is_empty(): return {}
	var loc: Node = c.placement.assembly.mechanism_owner()
	var target := {}
	for hit: Dictionary in contacts:
		var binding: Dictionary = _targets.get(hit.collider_id,{})
		if binding.get("category") != "door" or binding.ticket != context.ticket or (not target.is_empty() and target.id != binding.id): return {}
		if loc == null or loc.key_for(hit.collider) != binding.key: return {}
		target = binding
	var p: Dictionary = loc.projection(target.key)
	if not p.ok: return {}
	return target.merged({"owner_revision":p.revision,"definition":p.definition,"visit":p.visit,"hit":[point.x,point.y,point.z]})

func _spell_current(t: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	if t.is_empty() or t.get("session") != _scope or c.snapshot().session != _scope or not c.snapshot().ready or c.snapshot().status != "alive": return false
	var binding: Dictionary = _bindings.get(t.id,{})
	if binding.get("incarnation") != t.get("incarnation") or binding.is_empty(): return false
	var collider: Object = binding.collider.get_ref()
	var loc: Node = c.placement.assembly.mechanism_owner()
	return is_instance_valid(collider) and collider.is_inside_tree() and loc != null and loc.owns_target(t.key,collider) and loc.target_current(t)

func spell_admission(t: Dictionary, action: String) -> String:
	if not _spell_current(t): return "miss"
	var access := _access(t,false,true)
	if not access.ok or not _public_access(access.facts): return "protected" if _spell_current(t) else "miss"
	return _core.get_ref().placement.assembly.mechanism_owner().magic_admission(t,action,true)

func _current(t: Dictionary, inspection := false) -> bool:
	if t.has("placed") or t.has("civilian") or t.get("category") == "entrance": return target().get("target") == t
	if t.get("category") == "passage": return passage_current(t)
	var physics := _physics()
	if not physics.ok or t.get("session") != _scope or t.get("ticket") != physics.ticket or t.get("geometry_serial") != physics.serial: return false
	if t.category=="fixture": return _fixture_current(t,physics)
	if t.category != "npc":
		var binding: Dictionary = _bindings.get(t.id,{})
		if binding.is_empty() or binding.incarnation != t.get("incarnation"): return false
		var collider: Object = binding.collider.get_ref()
		if not is_instance_valid(collider) or not collider.is_inside_tree(): return false
		if t.category in ["door","mechanism"]:
			var owner: Node = _core.get_ref().placement.assembly.mechanism_owner()
			if owner == null or not owner.target_current(t) or not owner.owns_target(t.key,collider): return false
		elif collider.global_position != binding.position: return false
	var core: RefCounted = _core.get_ref()
	if t.category == "corpse":
		var s: Dictionary = core.corpses.target_status(_scope,t.actor)
		if not s.ok or s.corpse != t.id or s.position != t.position: return false
	elif t.category == "ordinary":
		if not _containers.has(t.id): return false
		if _provider != null and _provider.get_ref() == core.world and not core.world.pile_target_current(t): return false
	elif t.category in ["door","mechanism"]: pass
	else:
		var body: Object = instance_from_id(t.collider)
		if not is_instance_valid(body) or core.enemies.placement.combat_actor(_scope,body).get("actor") != t.actor: return false
		var npc: Dictionary = core.enemies.sensory_actor(_scope,t.actor)
		if not npc.ok or not npc.activated: return false
	var point := Vector3(t.hit[0],t.hit[1],t.hit[2])
	var aim: Dictionary = _shell.get_ref().view.combat_aim(_scope)
	if not aim.ok: return false
	var p := policy(t.policy)
	if not p.ok or aim.origin.distance_to(point) > float((p.record.value.info_reach if inspection else p.record.value.reach)[_reach_key(t)])+0.00001: return false
	if t.category == "ordinary" and core.world.treasure.target_current(t):
		# A cosmetic billboard/query box can project in front of a barrier. Reach
		# and sight must also reach the actual source, independent of its artwork.
		point = Vector3(t.position[0],t.position[1]+0.08,t.position[2])+core.world.spatial.translation
		if aim.origin.distance_to(point) > float((p.record.value.info_reach if inspection else p.record.value.reach)[_reach_key(t)])+0.00001: return false
	if t.category == "corpse":
		# A nonblocking query sphere can protrude through a wall. The contact
		# determines reach, but solid geometry must not hide the original centre.
		var centre: Vector3 = _bindings[t.id].position
		if not _clear_sight(physics,aim.origin,centre): return false
	return _clear_sight(physics,aim.origin,point)

func _clear_sight(physics: Dictionary, origin: Vector3, point: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(origin,point,0xFFFFFFFF & ~TARGET_LAYER,physics.exclude)
	# Target Areas are ignored for sight checks; physical solids remain blocking.
	var obstruction: Dictionary = physics.space.intersect_ray(q)
	return obstruction.is_empty() or origin.distance_to(obstruction.position)+0.002 >= origin.distance_to(point)
func _access(t: Dictionary, confirmation := false, spell := false) -> Dictionary:
	if not (_spell_current(t) if spell else _current(t)) or _provider == null or _provider.get_ref() == null or _player == null or _player.get_ref() == null: return {"ok":false,"kind":"stale_world_access"}
	var core: RefCounted = _core.get_ref()
	var p := policy(t.policy)
	if not p.ok: return p
	if t.category == "corpse":
		var ready: Dictionary = core.corpses.access(_scope,t.actor)
		if not ready.ok: return ready
	var facts: Variant = _provider.get_ref().interaction_access({"session":_scope,"actor":_context.actor,"target":t.duplicate(true),"confirmation":confirmation})
	if not core._plain_data(facts,true) or not facts is Dictionary or facts.get("ok") != true or not Data.E.N.integer(facts.get("revision"),0,9007199254740991) or facts.get("quest") not in ["none","required"] or facts.get("property") not in ["ordinary","private","owned","shop"] or typeof(facts.get("allowed")) != TYPE_BOOL or not facts.get("required") is Array or facts.required.size() > 2: return {"ok":false,"kind":"required_access_facts"}
	if not (_spell_current(t) if spell else _current(t)) or not facts.allowed: return {"ok":false,"kind":"access_rejected"}
	if _provider.get_ref().interaction_revision() != facts.revision: return {"ok":false,"kind":"stale_access_facts"}
	if facts.get("target") != t.id or facts.get("actor") != _context.actor or facts.get("session") != _scope or facts.get("inspection") not in ["none","required"]: return {"ok":false,"kind":"required_scoped_property_facts"}
	if t.category=="fixture":
		if _provider.get_ref()!=core.world or facts.quest!="none" or not facts.required.is_empty() or facts.inspection!="none" or facts.authority!=core.world.fixtures.revision(): return {"ok":false}
		return {"ok":true,"facts":facts}
	if facts.inspection == "required": return {"ok":false,"kind":"required_LAW_inspection_provider"}
	if facts.property == "owned" and facts.get("owner") != _context.actor: return {"ok":false,"kind":"ownership_mismatch"}
	if facts.property in ["private","shop"] or facts.quest == "required":
		if p.record.value.access != "participant" or not _declaration.get("controlled",false) or not _provider.get_ref().has_method("interaction_complete"): return {"ok":false,"kind":"required_property_quest_provider"}
	if not facts.required.is_empty() and not _provider.get_ref().has_method("interaction_complete"): return {"ok":false,"kind":"required_followup_provider"}
	var phases := {}
	for phase in facts.required:
		if phase not in ["LAW","QUEST"] or phases.has(phase): return {"ok":false,"kind":"invalid_followup"}
		phases[phase] = true
	if (facts.property in ["private","shop"] or facts.quest == "required") and facts.required.is_empty(): return {"ok":false,"kind":"missing_required_obligations"}
	if facts.property in ["private","shop"] and "LAW" not in facts.required: return {"ok":false,"kind":"required_LAW_obligation"}
	if facts.quest == "required" and "QUEST" not in facts.required: return {"ok":false,"kind":"required_QUEST_obligation"}
	return {"ok":true,"facts":facts.duplicate(true)}
func activate() -> Dictionary:
	var found := target()
	var selected := mode
	if selected == "info" and found.get("target",{}).get("category") == "entrance": _entrance = found.target
	var outcome := _activate(found,selected)
	_entrance = {}
	var mergeable: bool = outcome.has("notice_key") and outcome.notice_key not in ["enemy","body","person"]
	if not mergeable: _notice_sequence += 1
	# Only explicitly classified outcomes may merge. Others remain distinct,
	# even if their localized text happens to be identical.
	outcome.notice_context = str(found.get("target",{}).get("id","untargeted"))+":"+str(found.get("target",{}).get("owner_revision",0)) if mergeable else "activation-"+str(_notice_sequence)
	if outcome.get("notice_key") == "building": outcome.notice_context = JSON.stringify(outcome.building).sha256_text()
	return outcome

func inspecting_entrance(t: Dictionary) -> bool:
	if mode != "info" or not is_same(t,_entrance) or _scope != t.get("session") or _provider == null or _provider.get_ref() != _core.get_ref().world: return false
	var p := policy(t.policy)
	# A second nearest-hit ray rechecks obstruction, assignment, door face
	# and reach at the point WORLD takes ownership of the inspection.
	return p.ok and t.distance <= p.record.value.info_reach.door and _current(t,true)

func _public_access(facts: Dictionary) -> bool:
	return facts.property == "ordinary" and facts.quest == "none" and facts.required.is_empty()

func _describe_actor(t: Dictionary, v: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var dead: bool = t.category == "corpse"
	if dead and core.corpses.empty_dismissed(_scope,t.actor): return result("handled")
	var subject: Dictionary = core.enemies.interaction_subject(_scope,t.actor,dead)
	var label: String = subject.get("name","")
	if label.is_empty() or not v.get("sight",{}).has("dead" if dead else "a"): return result("handled",v.description[t.category],"description")
	if dead:
		if subject.person: return result("handled",v.sight.person,"body")
		return result("handled",v.sight.dead.replace("{name}",label),"body")
	var article := "an" if label.left(1).to_lower() in "aeiou" else "a"
	return result("handled",v.sight[article].replace("{name}",label),"enemy")

func _activate(found: Dictionary, selected: String) -> Dictionary:
	var spell_state := "none"
	if _provider != null and _declaration.spell == "participant":
		var state: Variant = _provider.get_ref().interaction_spell_state({"session":_scope,"mode":selected})
		if not state is Dictionary or not _core.get_ref()._plain_data(state,true) or state.get("ok") != true or state.get("state") not in ["none","non-touch","touch"]: return result("blocked","Spell context is unavailable.")
		spell_state = state.state
		if spell_state == "non-touch":
			var cast: Variant = _provider.get_ref().interaction_spell({"session":_scope,"target":found.get("target",{}).duplicate(true),"mode":selected,"eligible":false})
			if not cast is Dictionary or not _core.get_ref()._plain_data(cast,true) or cast.get("kind") not in ["handled","blocked","deferred"]: return result("blocked")
			return cast.duplicate(true).merged({"ok":cast.kind == "handled"},true)
	if not found.ok: return found
	var t: Dictionary = found.target
	var p := policy(t.policy)
	if not p.ok: return result("blocked","This is temporarily unavailable.")
	var v: Dictionary = p.record.value
	var describe_enemy: bool = t.category == "npc" and v.modes[selected] == "describe"
	var inspection: bool = selected == "info" or describe_enemy
	var reach: float = (v.info_reach if inspection else v.reach)[_reach_key(t)]
	var core: RefCounted = _core.get_ref()
	var world_target: bool = _provider != null and _provider.get_ref() == core.world
	if t.has("member"):
		if not world_target or spell_state!="none" or not core.world.unclaimed_physical_context(_scope).ok: return result("blocked")
		if t.distance>reach: return result("blocked",v.feedback.far,"too_far")
		if selected=="info": return result("handled",core.quest_members.describe(t.member),"description")
		if selected!="grab": return result("blocked",v.feedback.unavailable)
		var guard := func(): return {"ok":mode==selected and core.gates.gameplay_input() and target().get("target")==t,"kind":"stale"}
		return result("handled") if core.quest_members.pickup(self,t.member,guard) else result("blocked",v.feedback.unavailable)
	if t.category=="fixture":
		if not world_target or spell_state!="none" or selected=="steal": return result("blocked",v.feedback.unavailable)
		if t.distance>reach: return result("blocked",v.feedback.far,"too_far")
		if selected=="info": return result("handled",_fixture_text(v,t.fixture.role),"description")
		if v.modes[selected]=="unavailable": return result("blocked",v.feedback.unavailable)
		return _fixture(t,selected,v)
	if t.has("placed"):
		if not world_target or not v.has("placed") or not _access(t).ok: return result("blocked",v.feedback.stale,"stale")
		if spell_state!="none" or selected=="steal": return result("blocked","","mode_unavailable")
		if t.distance>(v.placed.info_reach if selected=="info" else v.placed.reach): return result("blocked",v.feedback.far,"too_far")
		return core.placed_people.request(self,t,selected,v.placed[selected])
	if t.has("civilian"):
		if not world_target or not _current(t): return result("blocked",v.feedback.stale)
		if spell_state!="none" or selected=="steal": return result("blocked","","mode_unavailable")
		if t.distance>v.reach.npc: return result("blocked",v.feedback.far,"too_far")
		if selected=="info":
			var subject: Dictionary = core.civilians.subject(t.civilian)
			if not subject.is_empty(): return result("handled",core.placed_people._line("info",{"name":subject.name}),"person")
			return result("blocked",v.feedback.stale,"stale")
		if v.placed[selected]=="unavailable": return result("blocked",v.feedback.unavailable,"mode_unavailable")
		if core.civilians.interact(self,t.civilian,selected): return result("handled")
		return result("blocked",v.feedback.unavailable,"mode_unavailable")
	if t.category in ["entrance","building_exit"]:
		if t.distance > reach: return result("blocked",v.feedback.far,"too_far")
		if selected == "info" and world_target and is_same(t,_entrance):
			var mark: Dictionary = core.world.discovery.inspect(self,t)
			if mark.ok:
				var locale: String = _shell.get_ref().host.controller.providers.presentation.locale
				var profile: Dictionary = core.automap.profile()
				var components: Dictionary = profile.get("value",{}).get("places",{}).get("components",{})
				var words := preload("res://scripts/data/place_map_profile.gd").localized(components,locale)
				var label: String = core.world.discovery.building(t.session,mark.building,words).get("name","")
				if label.is_empty():
					var message := preload("res://scripts/data/text_catalog.gd").lookup(core.items.definitions,"hud","building.unnamed",locale)
					label = message.text if message.ok and not message.text.strip_edges().is_empty() else "Residence"
				var access := Buildings.status(core.world,t)
				if access.ok:
					if not access.hours and not access.allowed: label += "\n"+Greeting.closed(_shell.get_ref(),access)
				return result("handled",label,"building").merged({"building":mark.building})
		if selected in ["grab","talk"] and world_target:
			if t.category == "entrance":
				var access := Buildings.status(core.world,t)
				if access.ok and not access.allowed:
					if not access.hours: return result("blocked",Greeting.closed(_shell.get_ref(),access),"closed")
					if access.locked: return result("blocked",Greeting.label(_shell.get_ref(),"locked","Locked."),"locked")
					return result("blocked",v.feedback.unavailable,"mode_unavailable")
			var crossing: Dictionary = core.world.crossing.request(self,t)
			if crossing.ok: return result("handled")
			if crossing.has("reason"): return result("blocked",crossing.reason)
		return result("blocked",v.feedback.unavailable,"mode_unavailable")
	if t.category == "passage":
		if t.distance > v.reach.door: return result("blocked",v.feedback.far,"too_far")
		if not world_target or not _access(t).ok: return result("blocked",v.feedback.unavailable)
		var crossing: Dictionary = core.world.crossing.request(self,t)
		return result("handled") if crossing.ok else result("blocked",crossing.get("reason",v.feedback.unavailable))
	var info_pile: bool = selected == "info" and t.category == "ordinary" and v.modes.info == "use_pile" and world_target and core.world.pile_target_current(t)
	# A retired ordinary death should not generate a distance warning either.
	# Leave participant spells and quest routes in control of their own hits.
	if world_target and t.category == "corpse" and _routes.is_empty() and spell_state == "none" and core.corpses.empty_dismissed(_scope,t.actor):
		return result("handled")
	if info_pile:
		reach = minf(reach,v.reach.ordinary)
	elif selected == "info" and t.category in ["door","mechanism"]:
		var mechanism: Node = core.placement.assembly.mechanism_owner()
		if mechanism != null and mechanism.info_operates(t.key): reach = minf(reach,v.reach.door)
	if t.distance > reach: return result("blocked",v.feedback.far,"too_far")
	if not _current(t,inspection): return result("blocked",v.feedback.stale,"stale")
	if _provider == null: return result("blocked",v.feedback.unavailable,"provider_unavailable")
	if spell_state == "touch":
		var spell: Variant = _provider.get_ref().interaction_spell({"session":_scope,"target":t.duplicate(true),"mode":selected,"eligible":true})
		if not spell is Dictionary or not _core.get_ref()._plain_data(spell,true) or spell.get("state") not in ["none","non-touch","touch"] or spell.get("kind") not in ["not_applicable","handled","blocked","deferred"]: return result("blocked",v.feedback.unavailable)
		if spell.kind != "not_applicable": return spell.duplicate(true).merged({"ok":spell.kind == "handled"},true)
		if spell.get("effect_free") != true: return result("blocked",v.feedback.unavailable)
		if not _current(t,inspection): return result("blocked",v.feedback.stale,"stale")
	# Info and descriptive clicks never dispatch quest clicks or replacements.
	# A linked-only surface may report busy, but cannot enter activation
	# routes or consume a prepared door operation.
	if t.category in ["door","mechanism"] and (selected == "info" or "activate" not in t.capabilities): return _mechanism(t,selected)
	if describe_enemy or (selected == "info" and t.category == "corpse"): return _describe_actor(t,v)
	if selected == "info" and not info_pile: return result("handled",v.description[t.category],"description")
	if t.category not in ["door","mechanism"] and v.modes[selected] == "unavailable":
		# No pickpocket provider. Keep a terminal refusal, with no popup
		# for the ordinary live enemy. Other refusals still carry feedback.
		if world_target and t.category == "npc" and selected == "steal": return result("blocked","","mode_unavailable")
		return result("blocked",v.feedback.unavailable,"mode_unavailable")
	# Talk/Steal share ordinary loot only for the live WORLD provider. A
	# controlled trade/private/quest participant cannot inherit this shortcut.
	if selected in ["talk","steal"] and t.category in ["ordinary","corpse"] and not world_target: return result("blocked",v.feedback.unavailable,"mode_unavailable")
	_serial += 1
	var packet := {"session":_scope,"operation":"activation-"+str(_serial),"target":t.duplicate(true),"mode":selected}
	if not info_pile:
		var routed := dispatch_routes(packet)
		if routed.kind != "not_applicable": return routed
	if t.category in ["door","mechanism"]:
		var operated := _mechanism(t,selected)
		if operated.kind == "handled": observe_result(packet,operated)
		return operated
	if t.category not in ["ordinary","corpse"]: return result("blocked",v.feedback.unavailable)
	var accessed := _access(t)
	if not accessed.ok or (selected != "grab" and not _public_access(accessed.facts)): return result("blocked",v.feedback.unavailable)
	if accessed.facts.property == "shop":
		# A shop is never converted to free loot. ECON's real trade path is later.
		if not _declaration.controlled or not _provider.get_ref().has_method("interaction_shop"): return result("blocked",v.feedback.unavailable)
		var trade: Variant = _provider.get_ref().interaction_shop(packet.duplicate(true))
		if not trade is Dictionary or not _core.get_ref()._plain_data(trade,true) or trade.get("kind") not in ["handled","blocked","deferred"]: return result("blocked",v.feedback.unavailable)
		return trade.duplicate(true).merged({"ok":trade.kind == "handled"},true)
	_serial += 1
	var intent := {"id":"interaction-"+str(_serial),"target":t.duplicate(true),"mode":selected,"facts":accessed.facts.duplicate(true),"packet":packet}
	if accessed.facts.property == "private":
		pending = intent
		var shell: RefCounted = _shell.get_ref()
		pending.prompt = shell.show_prompt({"text":v.private_prompt,"responses":["yes","no","cancel"],"safe_response":"no","hide_hud":true},func(answer: Dictionary): return confirm(intent.id,answer))
		return result("deferred")
	var opened := _open(intent)
	if opened.kind == "handled" and not info_pile: observe_result(packet,opened)
	return opened
## Trusted, labelled controlled seam only. Quest overrides precede the single
## selected mod replacement, then built-in. Observer roles never supply fallback.
func dispatch_routes(packet: Dictionary) -> Dictionary:
	for role in ["observe_attempt","quest_override","mod_replace"]:
		var candidates: Array = _routes.filter(func(r: Dictionary): return r.role == role)
		if role == "mod_replace" and candidates.size() > 1:
			diagnostics.append({"kind":"replacement_conflict","winner":candidates[0].id,"providers":candidates.map(func(r: Dictionary): return r.id)})
			candidates = candidates.slice(0,1)
		for route: Dictionary in candidates:
			var response: Variant = _provider.get_ref().interaction_route(packet.merged({"route":route.id,"role":role},true))
			if not response is Dictionary or not _core.get_ref()._plain_data(response,true): return result("blocked")
			if role == "observe_attempt":
				if response != {"kind":"not_applicable","effect_free":true}: return result("blocked")
				continue
			if response.get("kind") not in ["not_applicable","handled","blocked","deferred"]: return result("blocked")
			if response.kind == "not_applicable":
				if response.get("effect_free") != true: return result("blocked")
				continue
			if response.kind == "handled": observe_result(packet,response)
			return response.duplicate(true).merged({"ok":response.kind == "handled"},true)
	return result("not_applicable")
func observe_result(packet: Dictionary, outcome: Dictionary) -> void:
	for route: Dictionary in _routes:
		if route.role != "observe_result": continue
		# Optional observation has no completion/primary permission. Failures are
		# diagnostic only. Required gameplay work uses retained acquisition phases.
		var response: Variant = _provider.get_ref().interaction_route(packet.merged({"route":route.id,"role":route.role,"outcome":outcome.duplicate(true)},true))
		if response != {"kind":"not_applicable","effect_free":true}: diagnostics.append({"kind":"optional_observer_failed","provider":route.id})
func confirm(id: String, answer: Dictionary) -> Dictionary:
	if pending.get("id") != id: return result("blocked")
	var intent := pending.duplicate(true); pending.clear()
	if answer.get("response") != "yes": return result("handled")
	var checked := _access(intent.target,true)
	if intent.get("invalidated",false) or not checked.ok or checked.facts != intent.facts:
		_feedback(result("blocked",policy(intent.target.policy).record.value.feedback.stale,"stale"))
		return {"ok":true,"kind":"cancelled_stale"}
	# WindowStack closes the confirmed prompt before the next window is admitted.
	call_deferred("_confirmed_open",intent)
	return {"ok":true,"kind":"confirmed"}
func _confirmed_open(intent: Dictionary) -> void:
	if intent.target.session != _scope or _shell.get_ref() == null: return
	if not _shell.get_ref().windows.top().is_empty() or not _core.get_ref().gates.gameplay_input(): return
	last_result = _open(intent)
	if last_result.kind == "handled": observe_result(intent.packet,last_result)
	if intent.target.session == _scope: _feedback(last_result)
func _open(intent: Dictionary) -> Dictionary:
	# Only container-bearing target categories have the required ITEM binding.
	if intent.get("target",{}).get("category") not in ["ordinary","corpse","fixture"]: return result("blocked","This interaction is not available.")
	var published := policy(intent.target.policy)
	if not published.ok: return result("blocked","This is temporarily unavailable.")
	var v: Dictionary = published.record.value
	var checked := _access(intent.target,true)
	if not checked.ok or checked.facts != intent.facts: return result("blocked",v.feedback.stale)
	var core: RefCounted = _core.get_ref()
	var t: Dictionary = intent.target
	var remote: Dictionary
	if t.category=="fixture":
		remote = core.world.fixtures.open(t,intent.facts)
		if remote.is_empty(): return result("blocked",_fixture_text(v,"unavailable"))
	elif t.category == "corpse":
		var s: Dictionary = core.corpses.access(_scope,t.actor)
		remote = {"context":s.corpse,"inventory":s.container}
	else: remote = {"context":t.context,"inventory":t.container}
	_lease = intent.duplicate(true); _lease.remote = remote.duplicate(true)
	var contents: Dictionary = core.items.collections.projection(_player.get_ref(),{"session":_scope,"context":remote.context},remote.inventory)
	if not contents.ok: _lease.clear(); return result("blocked",v.feedback.unavailable)
	if t.category!="fixture" and contents.entries.is_empty() and not core.world.treasure.target_current(t):
		_lease.clear()
		if t.category == "corpse":
			if not core.corpses.report_empty(self,_scope,t.actor): return result("handled")
			return result("handled",v.feedback.get("empty_body",v.feedback.empty),"empty")
		return result("handled",v.feedback.empty,"empty")
	if t.category == "corpse" and v.arrow_shortcut and contents.entries.all(func(r: Dictionary): return r.stack_type == "arrow" and not r.state.quest and not r.state.enchanted and r.state.bindings.is_empty()):
		var taken := shortcut(contents.entries)
		_lease.clear(); return taken
	var shell: RefCounted = _shell.get_ref()
	if shell.inventory_view == null: _lease.clear(); return result("blocked",v.feedback.unavailable)
	var bound: Dictionary = shell.inventory_view.bind(_player.get_ref(),_context.merged({"remote":remote,"world_access":intent.id},true))
	if not bound.ok: _lease.clear(); return result("blocked",v.feedback.unavailable)
	var opened: Dictionary = shell.open_inventory()
	if not opened.ok: _lease.clear(); return result("blocked",v.feedback.unavailable)
	if shell.inventory_view.has_method("set_mode"): shell.inventory_view.set_mode("remove")
	return result("handled")
## Adopt the just-created, visible ground remote while inventory remains open.
## It receives the same live collider/reach/LOS/access lease as ordinary Grab.
func dropped_inventory(owner: Object, id: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var shell: RefCounted = _shell.get_ref()
	if _player == null or owner != _player.get_ref() or not _lease.is_empty() or not shell.inventory_view.active() or not core.world.piles.records.has(id): return {"ok":false,"kind":"stale_world_access"}
	var binding: Dictionary = _bindings.get(id,{})
	var collider: Object = binding.get("collider").get_ref() if binding.has("collider") else null
	var physics := _physics()
	if not physics.ok or not is_instance_valid(collider): return {"ok":false,"kind":"stale_world_access"}
	var target: Dictionary = _targets.get(collider.get_instance_id(),{}).duplicate(true)
	if target.is_empty(): return {"ok":false,"kind":"stale_world_access"}
	var p: Array = target.position
	target["hit"] = preload("res://scripts/save/native_context.gd").vector(Vector3(p[0],p[1]+0.08,p[2])+core.world.spatial.translation); target["geometry_serial"] = physics.serial
	var accessed := _access(target)
	if not accessed.ok: return accessed
	_serial += 1
	var remote := {"context":target.context,"inventory":target.container.duplicate(true)}
	_lease = {"id":"interaction-"+str(_serial),"target":target,"mode":"grab","facts":accessed.facts,"remote":remote}
	return {"ok":true,"remote":remote.duplicate(true),"world_access":_lease.id}

func close_world(owner: Object, id: String) -> void:
	if not _lease.is_empty() and _lease.id == id and _player != null and owner == _player.get_ref():
		var target: Dictionary = _lease.target
		_lease.clear()
		if target.category=="ordinary": _core.get_ref().world.piles.collect_one(target.id)

func pile_pending(id: String) -> bool:
	if _core.get_ref().health_effects.potions.pending_pile(id): return true
	if _busy and _lease.get("target",{}).get("id") == id: return true
	for move: Dictionary in _moves.values():
		if move.get("target") == id: return true
	return false

func invalidate_pile(id: String) -> void:
	if pending.get("target",{}).get("id") == id: pending.invalidated = true
	if _lease.get("target",{}).get("id") != id: return
	var lease: String = _lease.id
	_lease.clear()
	var shell: RefCounted = _shell.get_ref()
	if shell != null and shell.inventory_view != null:
		var view: RefCounted = shell.inventory_view
		if view.has_method("expire_remote"): view.expire_remote(_scope,lease)
		else:
			# Older replacement views have only the original dismissal contract.
			if shell.windows.top().get("window") == "inventory-quantity": view.cancel_quantity()
			if view.active(): view.close()

func remove_pile_target(id: String) -> void:
	if not _containers.has(id) or _shell == null: return
	var shell: RefCounted = _shell.get_ref()
	if shell != null and is_instance_valid(shell.interaction_targets): shell.interaction_targets.remove_target(id)
## Presentation-only projection of the original world lease's locked policy.
## A failed access check still needs its stale feedback; do not reacquire access.
func transfer_feedback(owner: Object, id: String, outcome: Dictionary, available: int, equip := false) -> String:
	if _lease.is_empty() or _lease.id != id or _player == null or owner != _player.get_ref(): return "The original container is no longer accessible. Interact again."
	if outcome.get("committed",false) and not outcome.get("ok",false): return "Items moved. Required follow-up is pending."
	var published := policy(_lease.target.policy)
	if not published.ok: return "This is temporarily unavailable."
	var feedback: Dictionary = published.record.value.feedback
	if outcome.get("ok",false):
		var quantity: int = outcome.get("actual_quantity",outcome.get("fitting",{}).get("quantity",available))
		var remainder := maxi(0,available-quantity)
		return str(feedback.partial if remainder > 0 else feedback.taken).replace("{quantity}",str(quantity)).replace("{remainder}",str(remainder))
	if outcome.get("kind") == "admission_rejected":
		if equip and not outcome.get("reason","").is_empty(): return outcome.reason
		return feedback.get("equip_full",feedback.full) if equip else feedback.full
	if outcome.get("kind") in ["stale_world_access","stale_session","unauthorized","stale_item","stale_ui"]: return feedback.stale
	return feedback.unavailable
func read_lease_current(owner: Object, target: Dictionary) -> bool:
	return not _lease.is_empty() and target.get("world_access") == _lease.id and target.get("context") == _lease.remote.context and target.get("inventory") == _lease.remote.inventory and lease_current(owner)

## Only classify facts already checked by _access. Controlled containers
## and placed fixtures both support explicit ownership.
static func _drink_permission(t: Dictionary, facts: Dictionary, actor: String) -> String:
	if facts.quest != "none" or facts.inspection != "none" or not facts.required.is_empty(): return ""
	if facts.property == "owned":
		if facts.get("owner") != actor: return ""
		if t.category == "ordinary" or (t.category == "fixture" and t.fixture.role == "storage"):
			return "owned_storage"
	if facts.property == "ordinary" and t.category in ["corpse","ordinary"]: return t.category
	return ""

## A read or equipment lease alone never authorizes drinking. Return just
## the cleanup address. No camera, permit or UI lease survives commitment.
func potion_source(owner: Object, selection: Dictionary) -> Dictionary:
	if _busy or _following or not read_lease_current(owner,selection): return {}
	var t: Dictionary = _lease.target
	var facts: Dictionary = _lease.facts
	var core: RefCounted = _core.get_ref()
	var permission := _drink_permission(t,facts,_context.actor)
	if permission.is_empty(): return {}
	if t.category == "fixture" and facts.authority != core.world.fixtures.revision(): return {}
	var rule := policy(t.policy)
	if not rule.ok or permission not in rule.record.value.get("drink_from",[]): return {}
	if t.category == "corpse":
		var corpse: Dictionary = core.corpses.access(_scope,t.actor)
		if not corpse.ok or corpse.corpse != t.id or corpse.container != selection.inventory: return {}
	if t.category == "ordinary" and core.items.outdoor.has_clock(t.id) and not core.items.outdoor.accessible(t.id): return {}
	if not _current(t) or _provider.get_ref().interaction_revision() != facts.revision: return {}
	return {"kind":t.category,"id":t.id,"actor":t.get("actor","")}

func finish_drink(scope: String, source: Dictionary) -> void:
	if scope != _scope or source.is_empty(): return
	var core: RefCounted = _core.get_ref()
	if source.kind == "corpse":
		core.corpses.refresh_empty(scope,source.actor)
	elif source.kind == "ordinary":
		core.items.outdoor.move_released(source.id)
		core.world.piles.collect_one(source.id)

func lease_current(owner: Object) -> bool:
	if _lease.is_empty() or _lease.get("invalidated",false) or _player == null or owner != _player.get_ref(): return false
	var id: String = _lease.id
	var binding := player_inventory_binding()
	var check := _access(_lease.target,true)
	if _lease.get("id") != id or _lease.get("invalidated",false) or binding != player_inventory_binding() or _player == null or owner != _player.get_ref(): return false
	if not check.ok or check.facts != _lease.facts:
		_lease.invalidated = true
		return false
	return true
func authorization(owner: Object, r: Dictionary) -> Dictionary:
	var drop: Dictionary = _core.get_ref().world.piles.authorization(owner,r)
	if drop.ok: return drop
	if _lease.is_empty() or r.get("context") != _lease.remote.context or not lease_current(owner): return {"ok":false}
	if r.has("action") and not _permitted(r): return {"ok":false}
	return {"ok":true,"value":{"id":_lease.remote.context,"custody":_lease.remote.context,"pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"money":_core.get_ref().items.money.custody_binding(_core.get_ref().items.definitions)}}
func requires_guard(owner: Object, r: Dictionary) -> bool:
	return not _lease.is_empty() and _player != null and owner == _player.get_ref() and (r.get("context") == _lease.remote.context or r.get("destination") == _lease.remote.inventory or r.get("source",{}).get("context") == _lease.remote.context)
func guard(owner: Object, r: Dictionary) -> bool:
	return not requires_guard(owner,r) or (lease_current(owner) and (not r.has("action") or _permitted(r)))
func _permitted(r: Dictionary) -> bool:
	if _permit.is_empty(): return false
	var normalized := r.merged({"context":_permit.context},true)
	if normalized == _permit: return true
	if _permit.action == "transfer_fitting" and normalized.get("action") == "transfer" and Data.E.N.integer(normalized.get("quantity"),1,_permit.quantity):
		return normalized.merged({"action":_permit.action,"quantity":_permit.quantity},true) == _permit
	return false
func final_guard(owner: Object, r: Dictionary) -> bool:
	if _core.get_ref().world.piles.requires_guard(r) and not _core.get_ref().world.piles.current(owner): return false
	# Closing or replacing the pane during admission cannot turn a checked
	# request into one that no longer appears to need a world guard.
	if not _permit_lease.is_empty() and (_lease.get("id") != _permit_lease or player_inventory_binding() != _permit_binding): return false
	if not requires_guard(owner,r): return true
	# Last fence is pure: never call admission/access callbacks after ITEM has
	# compared capacity. Participants must publish every access change in their
	# pure revision, as collection_revision already requires for admission.
	if _permit_record.is_empty() or _lease.get("invalidated",false) or not _permitted(r) or not _current(_lease.target) or _provider == null or _provider.get_ref() == null or _provider.get_ref().interaction_revision() != _lease.facts.revision: return false
	if _lease.target.category=="fixture" and (_lease.facts.property!="owned" or _lease.facts.authority!=_core.get_ref().world.fixtures.revision()): return false
	if _lease.target.category == "corpse" and not _core.get_ref().corpses.access(_scope,_lease.target.actor).ok: return false
	var current: Dictionary = _core.get_ref().items.inspect(_scope,_permit_record.id)
	return current.ok and current.record == _permit_record
## Resolve intent before admission. A missing equipment mapping alone never
## makes an accessory safe to take. A mod supplying a mapping gets gear rules.
func _loot_action(record: Dictionary, rules: Dictionary) -> String:
	var items: RefCounted = _core.get_ref().items
	var kind: String = record.kind
	if kind == "money":
		if not items.money.physical_coin(record): return ""
		kind = "coin"
	elif kind == "accessory":
		var profile: Dictionary = items.definition(record.profile)
		if not profile.ok or profile.record.value.get("type") != kind: return ""
		if profile.record.value.get("special",{}).get("slotless",false) and not items.equipment.definition(_context.layout+"-"+record.profile).ok:
			kind = "slotless_accessory"
	if kind in rules.get("equip_from_loot",[]): return "equip"
	if kind in rules.get("take_in_equip",[]): return "take"
	return ""

## Input hints only. Never invoke access callbacks during selection or hover.
func loot_selection_current(owner: Object, target: Dictionary) -> bool:
	return not _lease.is_empty() and not _lease.get("invalidated",false) and _player != null and owner == _player.get_ref() \
		and target.get("binding") == player_inventory_binding() and target.get("content") == _core.get_ref().items.definitions.content_ticket() \
		and target.get("world_access") == _lease.id and target.get("context") == _lease.remote.context and target.get("inventory") == _lease.remote.inventory \
		and target.get("destination") == _context.inventory and target.get("actor") == _context.actor and target.get("layout") == _context.layout

func loot_action(owner: Object, selection: Dictionary, shortcut := false) -> String:
	if not loot_selection_current(owner,selection): return ""
	if not selection.get("id") is Dictionary or selection.get("slot") != "": return ""
	var published := policy(_lease.target.policy)
	if not published.ok or (shortcut and not published.record.value.get("loot_right_click",false)): return ""
	var read: Dictionary = _core.get_ref().items.inspect(_scope,selection.id)
	if not read.ok or read.record.revision != selection.get("item_revision") or read.record.quantity != selection.get("quantity") or read.record.custody.get("container") != _lease.remote.inventory: return ""
	return _loot_action(read.record,published.record.value)

## Authorize the source here. ITEM plans custody, capacity, one-unit
## separation, displacement and equipment in a single commit.
func equip_loot(owner: Object, lease_id: String, r: Dictionary) -> Dictionary:
	if lease_id.is_empty() or _lease.get("id") != lease_id or _lease.get("remote") != r.get("source"):
		return {"ok":false,"kind":"stale_world_access"}
	if r.get("action") != "equip" or not r.get("id") is Dictionary or not Data.E.N.integer(r.get("item_revision"),1,9007199254740991):
		return {"ok":false,"kind":"unauthorized_world_request"}
	for field in ["context","actor","inventory","layout"]:
		if r.get(field) != _context.get(field): return {"ok":false,"kind":"unauthorized_world_request"}
	return _move(owner,r,r.item_revision,true)

func transfer(owner: Object, r: Dictionary, expected_revision := -1, contextual := false) -> Dictionary:
	return _move(owner,r,expected_revision,false,contextual)

func _move(owner: Object, r: Dictionary, expected_revision: int, equip: bool, contextual := false) -> Dictionary:
	if r.get("session") != _scope or _scope.is_empty() or _following or _player == null or owner != _player.get_ref(): return {"ok":false,"kind":"stale_or_busy"}
	if not r.get("request") is String or not r.get("id") is Dictionary: return {"ok":false,"kind":"invalid_request"}
	var key: String = r.get("request","")
	if _moves.has(key):
		if _moves[key].request != r: return {"ok":false,"kind":"request_conflict"}
		return _followup(key)
	# The UI/shortcut carries the current unit revision. Once delivery closes,
	# stale callbacks fail against current state without retaining action IDs.
	if expected_revision < 0: return {"ok":false,"kind":"required_item_revision"}
	if _busy or not lease_current(owner): return {"ok":false,"kind":"stale_world_access"}
	if _lease.target.category=="fixture" and _lease.facts.property!="owned": return {"ok":false,"kind":"required_LAW_obligation"}
	if not equip and r.get("action") not in ["transfer","transfer_fitting","transfer_coins"]: return {"ok":false,"kind":"unauthorized_world_request"}
	if not requires_guard(owner,r): return {"ok":false,"kind":"unauthorized_world_request"}
	if r.action == "transfer_coins" and not _lease.facts.required.is_empty(): return {"ok":false,"kind":"required_multi_coin_followup"}
	var items: RefCounted = _core.get_ref().items
	var before: Dictionary = items.inspect(_scope,r.id)
	if not before.ok or before.record.revision != expected_revision: return {"ok":false,"kind":"stale_item"}
	if _lease.target.category=="fixture" and (before.record.state.quest or not before.record.state.bindings.is_empty()): return {"ok":false,"kind":"required_quest_owner"}
	if items.outdoor.held(items._id_key(r.id)): return {"ok":false,"kind":"required_provider"}
	var take_on_refusal: Array
	var delivery := r
	if equip or contextual:
		if before.record.custody.get("container") != _lease.remote.inventory: return {"ok":false,"kind":"stale_item"}
		var published := policy(_lease.target.policy)
		if not published.ok: return {"ok":false,"kind":"stale_world_access"}
		var action := _loot_action(before.record,published.record.value)
		if action.is_empty() or (contextual and action != "take"):
			return {"ok":false,"kind":"retrieve_before_equip","reason":published.record.value.feedback.get("take_first","Take this item before equipping it.")}
		if contextual:
			if r.context != _lease.remote.context or r.get("destination") != _context.inventory or r.action not in ["transfer","transfer_fitting"]:
				return {"ok":false,"kind":"unauthorized_world_request"}
		elif action == "take":
			var valid: Dictionary = items.equipment.validate_request(r)
			if not valid.ok: return valid
			if not r.slot.is_empty(): return {"ok":false,"kind":"incompatible_slot"}
			if not items.equipment.revision_current(r.actor,r.equipment_revision): return {"ok":false,"kind":"stale_equipment"}
			delivery = _pickup(r,before.record.quantity)
		else:
			take_on_refusal = published.record.value.get("take_on_equip_refusal",[])
	# Keep only the acquisition facts needed after commitment. An equipment
	# participant can close the original pane during delivery.
	var target: Dictionary = _lease.target
	var required: Array = _lease.facts.required
	_busy = true
	_permit = delivery.duplicate(true)
	_permit_lease = _lease.id
	_permit_binding = player_inventory_binding()
	_permit_record = before.record.duplicate(true)
	var moved: Dictionary = items.equipment.execute(owner,r) if delivery.action == "equip" else items.collections.execute(owner,delivery)
	if equip and delivery.action == "transfer": moved.loot_take = true
	# A broken or forbidden item has failed ITEM admission before any
	# equipment mutation. Try one ordinary Take under the original lease,
	# record and revision. A failed Take (including capacity) takes priority.
	if delivery.action == "equip" and not moved.ok and not moved.get("committed",false) and moved.kind in take_on_refusal:
		var refusal := moved
		delivery = _pickup(r,1)
		_permit = delivery.duplicate(true)
		moved = items.collections.execute(owner,delivery) if _lease.get("id") == _permit_lease else {"ok":false,"kind":"stale_world_access"}
		if moved.ok and moved.get("committed",false): moved.equip_refusal = refusal
	_permit.clear(); _permit_record.clear(); _permit_lease = ""; _permit_binding = 0
	_busy = false
	if not moved.get("committed",false):
		if _scope == r.session and items.outdoor.deferred(target.id): items.outdoor.move_released(target.id)
		return moved
	if _scope != r.session: return {"ok":false,"kind":"stale_followup"}
	var quantity: int = 1 if delivery.action == "equip" else moved.get("fitting",{}).get("quantity",delivery.quantity)
	var destination: Dictionary = delivery.inventory if delivery.action == "equip" else delivery.destination
	var committed: Dictionary = moved.get("outcome",moved)
	committed.actual_quantity = quantity
	var fact := {}
	if not required.is_empty():
		var changes: Array = committed.changes
		if delivery.action == "equip": # Displaced gear stays carried and is not an acquisition.
			changes = changes.filter(func(change): return change.id == r.id or change.status == "new")
		fact = {"session":_scope,"actor":_context.actor,"operation":key,"target":target.id,
			"source":before.record.custody,"destination":destination.duplicate(true),"item":r.id.duplicate(true),
			"quantity":quantity,"state":before.record.state,"changes":changes.duplicate(true)}
	_moves[key] = {"request":r.duplicate(true),"result":committed.duplicate(true),"intent":{"facts":{"required":required}},"fact":fact,"acks":{},"target":target.id}
	# Retry always matches the original click. Release uses the exact ITEM
	# operation that committed, which can be a plain pickup instead.
	if equip and delivery.action == "transfer": _moves[key].pickup = delivery
	if delivery.action == "equip" and not moved.ok: _moves[key].equipment_pending = true
	_core.get_ref().corpses.refresh_empty(_scope,target.get("actor",""))
	if _scope != r.session or not _moves.has(key): return {"ok":false,"kind":"stale_followup"}
	if delivery.action == "equip" and not moved.ok:
		handoff_pending.emit(_scope)
		return committed.merged({"ok":false,"kind":"required_followup_pending"},true)
	var outcome := _followup(key)
	if _scope == r.session and _moves.has(key): handoff_pending.emit(_scope)
	return outcome
func _pickup(r: Dictionary, amount: int) -> Dictionary:
	return {"session":r.session,"context":r.source.context,"request":r.request,"action":"transfer",
		"id":r.id.duplicate(true),"quantity":amount,"destination":r.inventory.duplicate(true),"mode":"automatic"}

func _followup(key: String) -> Dictionary:
	if _following: return {"ok":false,"kind":"followup_busy"}
	var s: Dictionary = _moves[key]
	var c: RefCounted = _core.get_ref()
	if c.items.outdoor.has_clock(s.get("target","")) and (c.calendar.committing() or c.calendar.pending()):
		return s.result.merged({"ok":false,"kind":"required_followup_pending"},true)
	_following = true
	var scope: String = _scope
	var owner: Object = _player.get_ref() if _player != null else null
	if s.get("equipment_pending",false):
		var delivered: Dictionary = _core.get_ref().items.equipment.resume_delivery(owner,s.request) if owner != null else {"ok":false}
		if _scope != scope or not _moves.has(key) or not delivered.ok:
			_following = false; return s.result.merged({"ok":false,"kind":"required_followup_pending"},true)
		s.erase("equipment_pending")
	for phase: String in s.intent.facts.required:
		if s.acks.has(phase): continue
		if _provider == null or _provider.get_ref() == null:
			_following = false; return s.result.merged({"ok":false,"kind":"required_followup_pending","reason":"Items moved. Required follow-up is pending."},true)
		var packet: Dictionary = s.fact.merged({"phase":phase},true)
		var ack: Variant = _provider.get_ref().interaction_complete(packet.duplicate(true))
		if _scope != scope or not _moves.has(key) or not is_same(_moves[key],s):
			_following = false; return {"ok":false,"kind":"stale_followup"}
		if not ack is Dictionary or not _core.get_ref()._plain_data(ack,true) or ack.get("ok") != true or ack.get("request") != packet or not ack.get("receipt") is Dictionary or ack.receipt.is_empty():
			_following = false; return s.result.merged({"ok":false,"kind":"required_followup_pending","reason":"Items moved. Required follow-up is pending."},true)
		s.acks[phase] = ack.duplicate(true)
	if owner == null:
		_following = false; return s.result.merged({"ok":false,"kind":"required_followup_pending"},true)
	var items: RefCounted = _core.get_ref().items
	var delivery: Dictionary = s.get("pickup",s.request)
	var released := {"ok":true}
	if not s.get("released",false):
		released = items.equipment.release_delivery(owner,delivery) if delivery.get("action") == "equip" else items.collections.release_delivery(owner,delivery)
	_following = false
	if not released.ok: return s.result.merged({"ok":false,"kind":"required_followup_pending"},true)
	var completed: Dictionary = s.result.duplicate(true)
	_moves.erase(key)
	# The last empty disposable pile may have outlived its pane because a
	# required delivery was still outstanding when close_world ran.
	if s.has("target"):
		var settled: Dictionary = items.outdoor.move_released(s.target)
		if not settled.ok:
			s.released = true
			_moves[key] = s
			return s.result.merged({"ok":false,"kind":"required_followup_pending","reason":settled.reason},true)
		_core.get_ref().world.piles.collect_one(s.target)
	return completed
func has_pending_followups() -> bool: return not _moves.is_empty()
func pending_followups() -> Array:
	# A failed final delivery release is still unfinished work even when all
	# gameplay acknowledgements have arrived; keep the same Retry entry visible.
	return _moves.keys()
func retry_followups() -> Dictionary:
	if _following or _busy: return {"ok":false,"kind":"busy"}
	for key: String in pending_followups():
		var retried := _followup(key)
		if not retried.ok: return retried
	return {"ok":true,"kind":"settled"}
func save_status(scope: String) -> Dictionary:
	return {"ok":scope == _scope and mode == "grab" and _lease.is_empty() and pending.is_empty() and _moves.is_empty() and _containers.is_empty()}
func shortcut(entries: Array) -> Dictionary:
	var v: Dictionary = policy(_lease.target.policy).record.value
	var count := 0; var remaining := 0
	for r: Dictionary in entries:
		_serial += 1
		var request := {"session":_scope,"context":_lease.remote.context,"request":"arrows-"+str(_serial),"action":"transfer_fitting","id":r.id,"quantity":r.quantity,"destination":_context.inventory,"mode":"automatic"}
		var moved := transfer(_player.get_ref(),request,int(r.revision))
		if moved.get("committed",false): count += int(moved.get("fitting",{}).get("quantity",0))
		remaining += int(r.quantity)-int(moved.get("fitting",{}).get("quantity",0))
		if not moved.ok and moved.get("committed",false): return result("deferred",v.feedback.unavailable)
	var text: String = v.feedback.full if count == 0 else v.feedback.partial if remaining > 0 else v.feedback.get("arrows",v.feedback.taken)
	return result("handled",text.replace("{quantity}",str(count)).replace("{remainder}",str(remaining)),"arrows")
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	_scope = ""; _lease.clear(); pending.clear(); _moves.clear(); _targets.clear(); _containers.clear(); _bindings.clear(); _permit.clear(); _context.clear(); _routes.clear(); _provider = null; _player = null; cancel_hold(); mode = "grab"
	_notice_sequence = 0

## UI capture disables ray_context. Recast to the original surface with
## the current eye, including the actual shape and nearer blocking areas.
## Modal input has no gameplay cursor. Recast the original provider
## contact against the current solids, target areas, reach and incarnation.
func merchant_current(t: Dictionary) -> bool:
	var physics := _physics()
	if not physics.ok or physics.ticket!=t.ticket or physics.serial!=t.geometry_serial: return false
	var aim: Dictionary = _shell.get_ref().view.combat_aim(_scope)
	if not aim.ok: return false
	var point := Vector3(t.hit[0],t.hit[1],t.hit[2])
	var distance: float = aim.origin.distance_to(point)
	if distance<0.00001 or distance>policy("npc-visible").record.value.placed.reach: return false
	var query := PhysicsRayQueryParameters3D.create(aim.origin,point+(point-aim.origin).normalized()*0.01,0xFFFFFFFF,physics.exclude)
	query.collide_with_areas = true
	var hit: Dictionary = physics.space.intersect_ray(query)
	return not hit.is_empty() and hit.collider.get_instance_id()==t.collider and hit.position.distance_to(point)<0.005

func _fixture_current(t: Dictionary, physics: Dictionary) -> bool:
	var people: RefCounted = _core.get_ref().placed_people
	if people.live==null or t.activation!=people._incarnation or t.policy!="ordinary" or t.fixture.get("id")!=t.id: return false
	var aim: Dictionary = _shell.get_ref().view.combat_aim(_scope)
	var p := policy(t.policy)
	if not aim.ok or not p.ok or not t.get("eye") is Array or t.eye.size()!=3: return false
	if not t.eye.all(func(n):return (n is int or n is float) and is_finite(float(n))): return false
	if aim.origin.distance_to(Vector3(t.eye[0],t.eye[1],t.eye[2]))>0.005: return false
	var point := Vector3(t.hit[0],t.hit[1],t.hit[2])
	var distance: float = aim.origin.distance_to(point)
	if distance>p.record.value.reach.ordinary+0.00001 or distance<0.00001: return false
	var query := PhysicsRayQueryParameters3D.create(aim.origin,point+(point-aim.origin).normalized()*0.01,0xFFFFFFFF,physics.exclude)
	var areas := PhysicsRayQueryParameters3D.create(query.from,query.to,TARGET_LAYER,physics.exclude)
	areas.collide_with_areas = true
	areas.collide_with_bodies = false
	var nearer: Dictionary = physics.space.intersect_ray(areas)
	if not nearer.is_empty() and aim.origin.distance_to(nearer.position)<distance-0.002: return false
	var hit: Dictionary = physics.space.intersect_ray(query)
	return not hit.is_empty() and hit.collider.get_instance_id()==t.collider and hit.shape==t.shape and people.live.fixture(hit)==t.fixture and hit.position.distance_to(point)<0.005

func _fixture_text(v: Dictionary, key: String) -> String:
	var original: String = v.private_prompt if key=="prompt" else v.fixtures[key]
	var locale: String = _shell.get_ref().host.controller.providers.presentation.locale
	var text := preload("res://scripts/data/text_catalog.gd").lookup(_core.get_ref().items.definitions,"hud","fixture."+key,locale)
	if not text.ok: return original
	var translated := preload("res://scripts/save/presentation.gd").literal(text.tokens,{})
	return original if translated.strip_edges().is_empty() else translated

func _fixture(t: Dictionary, selected: String, v: Dictionary) -> Dictionary:
	var checked := _access(t)
	var world: RefCounted = _core.get_ref().world
	if not checked.ok:
		var label := "unavailable"
		if checked.get("kind")=="access_rejected":
			if t.fixture.role=="reading": label = "members"
			if t.fixture.role=="shop": label = "closed"
		return result("blocked",_fixture_text(v,label))
	var facts: Dictionary = checked.facts
	var shell: RefCounted = _shell.get_ref()
	if facts.property=="shop":
		if world.fixtures.browse(t,facts): return result("handled")
		return result("blocked",_fixture_text(v,"unavailable"),"mode_unavailable")
	if facts.role=="reading":
		var opened: Dictionary = world.readables.fixture(shell,t,facts)
		return result("handled") if opened.ok else result("blocked",v.feedback.unavailable)
	_serial += 1
	var id := "interaction-"+str(_serial)
	var packet := {"session":_scope,"operation":id,"target":t.duplicate(true),"mode":selected}
	var intent := {"id":id,"target":t,"mode":selected,"facts":facts,"packet":packet}
	if facts.property=="private":
		if not pending.is_empty(): return result("blocked",v.feedback.unavailable)
		pending = intent
		pending.prompt = shell.show_prompt({"dungeon":true,"kind":"private","text":_fixture_text(v,"prompt"),"responses":["yes","no","cancel"],"safe_response":"no","hide_hud":true},func(answer: Dictionary): return confirm(id,answer))
		if pending.prompt.is_empty():
			pending.clear()
			return result("blocked",v.feedback.unavailable)
		return result("deferred")
	return _open(intent)

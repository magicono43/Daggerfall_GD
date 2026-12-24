extends RefCounted
## One synchronous owner read. Only AV may retain its passive projection.
## The result carries no access lease, collider, inventory or effect data.
const Location = preload("res://scripts/world/location_context.gd")
const Rules = preload("res://scripts/data/utility_rules.gd")
const PASSIVE_FIELDS := ["position","observed_ns","expires_ns","session","layout_serial","layout","frame",
	"activation","placement","content","actors","roster","magic","marks","effects","loot","collections",
	"remains","piles","terrain","transition"]
var _world: WeakRef

func _init(world: RefCounted) -> void:
	_world = weakref(world)

static func unavailable(reason: String) -> Dictionary:
	return {"ok":false,"kind":"unavailable","reason":reason}

## Compare the few relevant generation counters even before the next
## eligible-time refresh. Ordinary motion is sampled on that cadence.
func current(binding: Dictionary) -> bool:
	var w: RefCounted = _world.get_ref()
	if w == null or binding.get("use") != "passive" or not binding.has_all(PASSIVE_FIELDS): return false
	var now: int = w._core.get_ref().sensing._elapsed
	return now >= binding.observed_ns and now < binding.expires_ns and _compatible(w,binding)

func _compatible(w: RefCounted, binding: Dictionary) -> bool:
	if w._scope != binding.session or w._ticket.is_empty() or not w._source.is_empty(): return false
	var c: RefCounted = w._core.get_ref()
	if w._ticket.serial != binding.layout_serial or w._state.layout != binding.layout or w.spatial.generation() != binding.frame or w.residency.revision != binding.activation: return false
	if not is_instance_valid(c.placement) or c.placement.placement_serial() != binding.placement or w._assembly().registry.content_ticket() != binding.content: return false
	if binding.actors and c.enemies._visual_revision != binding.roster: return false
	if binding.magic and (c.object_spells.souls._revision != binding.marks or c.timed_effects._revision != binding.effects): return false
	if binding.loot and (w.residency.terrain_revision() != binding.terrain or c.items.collections._serial != binding.collections or c.corpses.utility_revision != binding.remains or w.piles.records.size() != binding.piles): return false
	return not w.residency.waiting() and not w.residency.failed and binding.transition == w.spatial._transition

func _bind(w: RefCounted, c: RefCounted, actor: String, use: String, profiles: Array) -> Dictionary:
	var actors := false
	var loot := false
	var magic := false
	var age := 1000
	var filters := []
	for profile: Dictionary in profiles:
		var filter: String = profile.filter
		actors = actors or filter != "treasure"
		magic = magic or filter == "magic"
		loot = loot or filter == "treasure"
		age = mini(age,int(profile.get("refresh_ms",0)))
		filters.append({"scope":profile.get("scope","loaded"),"filter":filter,"range":profile.range,
			"match":profile.get("tags",[]).duplicate(),"sight":profile.line_of_sight,"age_ms":profile.get("refresh_ms",0)})
	return {"session":w._scope,"layout":w._state.layout,"layout_serial":w._ticket.serial,"content":w._ticket.request.content_ticket,
		"frame":w.spatial.generation(),"activation":w.residency.revision,"terrain":w.residency.terrain_revision(),"placement":c.placement.placement_serial(),
		"transition":w.spatial._transition,"actor":actor,"use":use,"metric":"3d-strict-metres","filters":filters,
		"observed_ns":c.sensing._elapsed,"expires_ns":c.sensing._elapsed+age*1000000,
		"actors":actors,"loot":loot,"magic":magic,"effects":c.timed_effects._revision,
		"roster":c.enemies._visual_revision,"marks":c.object_spells.souls._revision,"collections":c.items.collections._serial,
		"remains":c.corpses.utility_revision,"piles":w.piles.records.size()}

## Profiles come from locked MAGIC models. Group eligibility, chances and
## protection still belong to MAGIC and NPC. Never accept a passive list.
func detect(owner: Object, scope: String, actor: String, profiles: Array) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if w == null or owner != w._core.get_ref().timed_effects.utility or profiles.is_empty(): return {"ok":false,"kind":"invalid"}
	for p: Variant in profiles:
		if not Rules.detector_valid(p): return {"ok":false,"kind":"invalid"}
	return _observe(w,scope,actor,"passive",profiles)

func banish(owner: Object, scope: String, actor: String, options: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if w == null or owner != w._core.get_ref().object_spells or not preload("res://scripts/data/object_spell_rules.gd").banish_valid(options): return {"ok":false,"kind":"invalid"}
	var profile := {"filter":"groups","tags":options.groups,"range":options.radius,"line_of_sight":options.line_of_sight,"scope":options.get("scope","loaded")}
	return _observe(w,scope,actor,"commit",[profile])

func _observe(w: RefCounted, scope: String, actor: String, use: String, profiles: Array) -> Dictionary:
	var c: RefCounted = w._core.get_ref()
	if scope.is_empty() or scope != w._scope or scope != c.snapshot().session or w._ticket.is_empty() or actor.is_empty():
		return {"ok":false,"kind":"expired"}
	if not is_instance_valid(c.placement) or not w._source.is_empty() or w.residency.waiting() or w.residency.failed or w.geometry(scope).is_empty():
		return unavailable("Current registered location required.")
	var ticket: Dictionary = w._ticket
	if actor != c.player_actor:
		var observer: Dictionary = c.enemies.sensory_actor(scope,actor,true)
		if not observer.ok or observer.layout_ticket != ticket: return {"ok":false,"kind":"expired"}
	var binding := _bind(w,c,actor,use,profiles)
	if not _compatible(w,binding): return {"ok":false,"kind":"expired"}
	var origin: Dictionary = c.sensing._pose(actor,ticket)
	if not origin.ok or not origin.position.is_finite(): return unavailable("Missing observer pose.")
	binding.position = origin.position
	if w.spatial.active() and not w.residency.ready(origin.position-w.spatial.translation,0.0):
		return unavailable("Missing origin coverage.")
	var candidates := []
	if binding.actors:
		var roster: Dictionary = c.enemies.utility_candidates(scope,ticket,actor)
		if not roster.ok: return unavailable("Live actor classification unavailable.")
		var poses := {}
		var placement: Node3D = c.enemies.placement
		if is_instance_valid(placement) and placement.has_method("prepared_contact_queries") and placement.prepared_contact_queries():
			var requests := {}
			for id: String in roster.members: requests[id] = ticket
			poses = placement.sensory_poses(scope,requests)
		for id: String in roster.members:
			var npc: Dictionary = roster.members[id]
			var pose: Dictionary = poses[id] if poses.has(id) else c.sensing._pose(id,ticket)
			if not pose.ok: return unavailable("Live actor pose unavailable.")
			candidates.append({"id":id,"kind":"actor","position":pose.position,"rid":pose.rid,"enemy":npc.enemy,"tags":npc.tags,
				"groups":npc.categories,"magic":binding.magic and c.timed_effects.utility.magical(id)})
	if binding.loot:
		var loot: Dictionary = w.utility_loot(scope,ticket)
		if not loot.ok: return unavailable("Current loot coverage unavailable.")
		candidates.append_array(loot.subjects)
	var result := _filter(w,origin,ticket,profiles,candidates)
	if not result.ok: return result
	if not _compatible(w,binding): return {"ok":false,"kind":"expired"}
	result.binding = binding
	return result

static func _matches(p: Dictionary, subject: Dictionary) -> bool:
	if p.filter in ["tags","groups"]:
		for tag: String in subject.get(p.filter,[]):
			if tag in p.tags: return true
		return false
	return subject.get(p.filter,false)

static func _filter(w: RefCounted, origin: Dictionary, ticket: Dictionary, profiles: Array, candidates: Array) -> Dictionary:
	var matches := []
	var seen := {}
	var town := ""
	var outside: bool = w.outdoors()
	var r: RefCounted = w.residency
	var offset: Vector3 = w.spatial.translation
	for i in profiles.size(): matches.append([])
	if outside and profiles.any(func(p): return p.get("scope") == "same-settlement"):
		var local := Location.at(r._presence,origin.position,offset)
		if not local.ok: return unavailable("Missing origin membership.")
		town = local.town
	for subject: Dictionary in candidates:
		var key: String = subject.kind+"/"+subject.id
		if seen.has(key): continue
		seen[key] = true
		var point: Vector3 = subject.position
		if not point.is_finite(): return unavailable("Missing live position.")
		var distance: float = origin.position.distance_squared_to(point)
		var checked := false
		var path := {}
		for i in profiles.size():
			var p: Dictionary = profiles[i]
			if distance >= float(p.range)*float(p.range) or not _matches(p,subject): continue
			match p.get("scope","loaded"):
				"interior":
					if outside: continue
				"exterior":
					if not outside: continue
				"same-settlement":
					if town.is_empty(): continue
					var local := Location.at(r._presence,point,offset)
					if not local.ok: return unavailable("Missing subject membership.")
					if local.town != town: continue
			if outside and not checked:
				var coverage: String = r.subject_coverage(point-offset)
				if coverage == "unloaded": break
				if coverage != "ready": return unavailable("Missing subject coverage.")
				checked = true
			if p.line_of_sight:
				if path.is_empty():
					if not r.sight_ready(ticket,origin.eye,point): return unavailable("Sight coverage unavailable.")
					var exclude: Array[RID] = [origin.rid]
					if subject.has("rid"): exclude.append(subject.rid)
					path = w._assembly().sensory_path(ticket,origin.eye,point,exclude,false)
					if not path.ok: return unavailable("Sight query unavailable.")
				if not path.clear: continue
			matches[i].append({"kind":subject.kind,"id":subject.id,"position":point})
	return {"ok":true,"matches":matches}

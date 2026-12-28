extends RefCounted
## Active instances own logical claims. Search scratch, scene handles and
## interest in future crossings are derived and never enter SAVE.
const Inputs = preload("res://scripts/data/quest_site_inputs.gd")
const Spec = preload("res://scripts/quest/place_spec.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
var _runtime: WeakRef
var observers := {}
var rooms := {} # Only room observers on the occupied floor.
var _type_room := []
var _building_types := {}
var _transition := -1
var _handles := {}
var _generation := 0
var _participant: WeakRef
var _supplying := false

# Only the composed session owner can lend the occupancy participant.
# A logical reservation never asks it to mutate or suppress an occupant.
func bind_placement(owner: Object, session: String, provider: RefCounted) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if r!=r.core().quests or not r._bind(owner,session,r.opening) or _participant!=null or provider==null: return false
	var release := "cleanup" if provider==r.core().quest_members else "release_member"
	for method in ["inspect_slot","commit_member",release]:
		if not provider.has_method(method): return false
	_participant = weakref(provider)
	return true

func restore_placement(owner: Object, packet: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if _participant!=null or owner!=r.persistence or packet.phase!="early" or not c.reconstruction.participant_current(owner,packet) or c.quest_members==null: return false
	_participant = weakref(c.quest_members)
	return true

func participant() -> RefCounted:
	return _participant.get_ref() if _participant!=null else null

# A temporary obstruction can clear. An invalid or defeated occupant
# cannot become a valid replacement merely by reporting free space.
static func status(slot: Dictionary, report: Dictionary) -> String:
	if not report.get("free") is bool or not report.get("slot") is Dictionary or report.slot!=slot: return "invalid"
	if not report.get("revision") is int or report.revision<0: return "invalid"
	if slot.mode=="replace":
		if not report.get("owner") is String or report.owner!="NPC": return "invalid"
		if not report.get("occupant") is String or report.occupant.is_empty(): return "invalid"
		for field in ["defeated","looted","reserved"]:
			if not report.get(field) is bool: return "invalid"
		if report.defeated or report.looted: return "invalid"
		if report.reserved: return "blocked"
	return "free" if report.free else "blocked"

func _request(q: RefCounted, place: String, name: String, slot: Dictionary) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var b: Dictionary = q.state.sites[place]
	return {"session":r.scope,"instance":q.state.instance,"place":place,"member":name,"site":b.site,"layout":b.layout,
		"slot":slot.duplicate(true),"activation":r.core().world._ticket.serial}

# Called explicitly by the placement owner when geometry is occupied or
# obstruction clears. A failed attempt leaves no scheduled search.
func supply(owner: RefCounted, id: int, place: String, name: String) -> String:
	var r: RefCounted = _runtime.get_ref()
	if owner==null or owner!=participant() or _supplying or not r.current() or not r._can_remove(r.core().provider,r.scope,id): return "stale"
	var q: RefCounted = r._instances[id]
	var b: Dictionary = q.state.sites.get(place,{})
	var w: RefCounted = r.core().world
	if not b.get("links",{}).has(name) or not q.state.closing.is_empty() or not q.state.fault.is_empty(): return "stale"
	if not contains(b,w.spatial._view,w.spatial._local_pose,owner==r.core().quest_members) or not w._assembly().registered(w._ticket): return "deferred"
	_supplying = true
	r._busy = true
	var result := _supply(owner,q,place,name)
	r._busy = false
	_supplying = false
	return result

func _supply(owner: RefCounted, q: RefCounted, place: String, name: String) -> String:
	var r: RefCounted = _runtime.get_ref()
	var b: Dictionary = q.state.sites[place]
	var inputs := _inputs()
	var used := _used(q.state.instance)
	for key in q.state.sites:
		if key!=place: used.append(q.state.sites[key])
	var key := place+"/"+name
	for row in inputs.options(q.definition,place,b.tier,inputs.geography(b.site),q.state.origin):
		if row.room!=b.room: continue
		var choices: Array = row.options[name].duplicate()
		if not choices.has(b.links[name]): break
		choices.erase(b.links[name])
		choices.push_front(b.links[name])
		var temporary := false
		for slot in choices:
			if slot.mode!="point" and not _valid_marker(slot):
				if slot==b.links[name]: break
				continue
			var next := reserve(row,used,b.links.merged({name:slot},true))
			if not next.has("links"): continue
			var request := _request(q,place,name,slot)
			var report: Dictionary = owner.inspect_slot(request.duplicate(true))
			if not r.current() or request!=_request(q,place,name,slot): return "stale"
			if report.get("bound") is bool and report.bound and slot==b.links[name] and report.get("request") is Dictionary and report.request==request:
				q.state.needed.erase(key)
				return "bound"
			var availability := status(slot,report)
			if availability!="free":
				if availability=="blocked": temporary = true
				continue
			# NPC is responsible for a single compare-and-commit of the
			# observed occupant, suppression and the quest member.
			if not owner.commit_member(request.duplicate(true),report.duplicate(true)):
				if owner==r.core().quest_members:
					if r.core().enemies.quest.unfinished.has([q.state.instance,place,name]):
						temporary = false
						break
					if owner._unavailable: continue
				temporary = true
				continue
			next.tier = b.tier
			q.state.sites[place] = next
			q.state.needed.erase(key)
			_handles.erase([q.state.instance,place,name])
			_attach(q,r.core().world.spatial._view)
			return "bound"
		if temporary:
			q.state.needed[key] = true
			return "blocked"
		break
	q.state.needed[key] = true
	r.episodes.suspend(q,{"kind":"resource_unavailable","reason":"unavailable-slot/"+b.site+"/"+key})
	return "unavailable"

func release_members(q: RefCounted) -> bool:
	var owner := participant()
	if owner==null: return true
	var r: RefCounted = _runtime.get_ref()
	if owner==r.core().quest_members:
		# Real attachments have explicit, retryable post-ending dispositions.
		return not owner.has_members(q.state.instance)
	var busy: bool = r._busy
	r._busy = true
	var ok := true
	for place in q.state.sites:
		for name in q.state.sites[place].links:
			if not owner.release_member(q.state.instance,place,name): ok = false
	r._busy = busy
	return ok

func _init(r: RefCounted) -> void:
	_runtime = weakref(r)

func _inputs() -> RefCounted:
	var r: RefCounted = _runtime.get_ref()
	return Inputs.new(r._registry,r.core().world._assembly().layouts)

func origin(request: Dictionary, model: Dictionary) -> Dictionary:
	var needed := false
	var has_places := false
	for v: Dictionary in model.resources.values():
		if v.has("destination"): needed = true
		if not v.has("site"): continue
		has_places = true
		if v.site.tiers.any(func(t):return t.scope!="fixed"): needed = true
	if not has_places and not request.has("settlement"): return {}
	var r: RefCounted = _runtime.get_ref()
	var room := []
	var key: String = request.get("settlement","")
	var host := ""
	if not request.giver.is_empty():
		var person: Dictionary = r.ports.issuer(request.giver)
		var speaker: Variant = request.get("guild",{}).get("speaker",request.faction)
		if not r.ports.authorized(person,speaker) or person.get("room",[]).size()!=5: return {"error":"invalid_giver"}
		room = person.room
		key = room[0]
		host = person.host
		var town := preload("res://scripts/world/building_routes.gd").site(r._registry,host,key,room[2])
		if town.get("layout")!=room[1]: return {"error":"invalid_establishment"}
	if key.is_empty() and not needed: return {}
	if not Geo.valid_ref(key): return {"error":"missing_origin"}
	var site: Dictionary = _inputs().geography(key)
	if site.is_empty() or (room.is_empty() and not valid_origin(site,request)): return {"error":"invalid_origin"}
	return site.merged({"room":room,"host":host})

static func valid_origin(site: Dictionary, request: Dictionary) -> bool:
	if site.type<=2: return true
	# The special origin belongs only to the scoped fresh-entry request.
	return request.get("origin","").begins_with("startup/") and request.get("sequence")==0 and site.id==preload("res://scripts/quest/startup_plan.gd").HOLD and site.type==4 and site.dungeon!=255 and site.region=="packs/classic#region-17"

static func accepts(t: Dictionary, site: Dictionary, source: Dictionary) -> bool:
	if t.has("sites") and site.id not in t.sites: return false
	if t.has("regions") and site.region not in t.regions: return false
	if t.scope=="fixed": return true
	if source.is_empty(): return false
	if t.scope=="local": return site.id==source.id
	if site.id==source.id: return false
	if t.scope=="cross": return site.region!=source.region
	return t.scope=="wide" or site.region==source.region

func _ids(t: Dictionary, spec: Dictionary, source: Dictionary) -> Array:
	if t.has("sites"): return t.sites
	if t.scope=="local": return [source.id]
	var r: RefCounted = _runtime.get_ref()
	var regions := []
	if t.scope=="remote": regions = [source.region]
	elif t.has("regions"): regions = t.regions
	else: regions = r._registry.point_query(Geo.DOMAIN,{"op":"map-regions"}).regions.keys()
	if t.scope=="cross": regions = regions.filter(func(id):return id!=source.region)
	var query := {"op":"quest-sites","regions":regions,"settlement":spec.kind in ["building","settlement"]}
	if t.has("type") and spec.kind in ["settlement","exterior"]: query.type = t.type
	return r._registry.point_query(Geo.DOMAIN,query).get("ids",[])

static func _slot_key(b: Dictionary, slot: Dictionary) -> Array:
	return [b.site,b.layout,b.room,slot.get("placement",""),slot.get("record",""),slot.get("position",[]) if slot.mode=="point" else []]

static func reserve(row: Dictionary, used: Array, retained := {}) -> Dictionary:
	var occupied := {}
	for b: Dictionary in used:
		if b.site!=row.site: continue
		if b.exclusive or row.exclusive: return {}
		for slot: Dictionary in b.links.values():
			var key := _slot_key(b,slot)
			if not occupied.has(key): occupied[key] = [0,slot.capacity]
			occupied[key][0] += 1
			occupied[key][1] = mini(occupied[key][1],slot.capacity)
	# Iterative ordered assignment. Earlier members may need an allowed
	# alternative to leave the sole eligible slot for a later member.
	var chosen := {}
	var names: Array = row.options.keys()
	var stack := []
	var cursor := 0
	var index := 0
	var work := 0
	while cursor<names.size():
		var name: String = names[cursor]
		var slots: Array = row.options[name]
		if index>=slots.size():
			if stack.is_empty(): return {}
			var prior: Dictionary = stack.pop_back()
			cursor -= 1
			index = prior.index
			occupied[prior.key] = prior.count
			chosen.erase(names[cursor])
			continue
		var slot: Dictionary = slots[index]
		index += 1
		work += 1
		if work>65536: return {"incomplete":true}
		if retained.has(name) and retained[name]!=slot: continue
		var key := _slot_key(row,slot)
		var count: Array = occupied.get(key,[0,2147483647])
		var limit := mini(slot.capacity,count[1])
		if count[0]>=limit: continue
		stack.append({"key":key,"count":count,"index":index})
		occupied[key] = [count[0]+1,limit]
		chosen[name] = slot
		cursor += 1
		index = 0
	var result := row.duplicate()
	result.erase("options")
	result.links = chosen
	return result

func _used(except := 0) -> Array:
	var r: RefCounted = _runtime.get_ref()
	var bindings := []
	for q: RefCounted in r._instances.values():
		if q.state.instance!=except: bindings.append_array(q.state.sites.values())
	return bindings

func generate(q: RefCounted, staged: Dictionary) -> String:
	var r: RefCounted = _runtime.get_ref()
	var search: RefCounted
	var used := []
	for id in q.definition.model.resources:
		var spec: Dictionary = q.definition.model.resources[id].get("site",{})
		if spec.is_empty(): continue
		if search==null:
			search = _inputs()
			used = _used()
		var blocked := false
		for i in spec.tiers.size():
			var tier: Dictionary = spec.tiers[i]
			var choices := {}
			var rows := {}
			var seen := {}
			for candidate in _ids(tier,spec,q.state.origin):
				var key: String = candidate.id if candidate is Dictionary else candidate
				if seen.has(key): continue
				seen[key] = true
				var site: Dictionary = candidate if candidate is Dictionary else search.geography(key)
				if site.is_empty(): return "unresolved_site"
				if not accepts(tier,site,q.state.origin): continue
				for row in search.options(q.definition,id,i,site,q.state.origin):
					var b := reserve(row,used)
					if b.has("incomplete"): return "unresolved_site"
					if b.is_empty(): blocked = true
					else:
						var identity := JSON.stringify([b.site,b.layout,b.room])
						choices[identity] = b
						rows[identity] = row
				if search.incomplete: return "unresolved_site"
			if choices.is_empty(): continue
			var keys := choices.keys()
			keys.sort()
			var index := 0
			if keys.size()>1:
				var lease: Dictionary = r.core().randomness.source(r.scope,r,"quest")
				if not lease.ok: return "unresolved_site"
				var draw: Dictionary = lease.source.bounded(keys.size())
				if not draw.ok: return "unresolved_site"
				index = draw.value
			var selected: Dictionary = choices[keys[index]]
			staged[id] = rows[keys[index]]
			selected.tier = i
			q.state.sites[id] = selected
			used.append(selected)
			break
		if not r._probe.is_empty():
			r._probe.sites = {"candidates":search.candidates,"decoded":search.decoded}
		if not q.state.sites.has(id): return "site_blocked" if blocked else "site_exhausted"
	return ""

func validate(q: RefCounted, used: Array, staged := {}) -> bool:
	var search: RefCounted
	var count := 0
	for id in q.definition.model.resources:
		var spec: Dictionary = q.definition.model.resources[id].get("site",{})
		if spec.is_empty(): continue
		count += 1
		if search==null: search = _inputs()
		var b: Variant = q.state.sites.get(id)
		if not b is Dictionary or not b.get("tier") is int or b.tier<0 or b.tier>=spec.tiers.size() or not Geo.valid_ref(b.get("site")) or not b.get("links") is Dictionary: return false
		var tier: Dictionary = spec.tiers[b.tier]
		var site: Dictionary = search.geography(b.site)
		if site.is_empty() or not accepts(tier,site,q.state.origin): return false
		var found := false
		for row in ([staged[id]] if staged.has(id) else search.options(q.definition,id,b.tier,site,q.state.origin)):
			if reserve(row,used,b.links).merged({"tier":b.tier})==b:
				found = true
				break
		if not found: return false
		used.append(b)
	for key in q.state.needed:
		if participant()==null or not key is String or key.count("/")!=1 or not q.state.needed[key] is bool or not q.state.needed[key]: return false
		if not q.state.sites.get(key.get_slice("/",0),{}).get("links",{}).has(key.get_slice("/",1)): return false
	return count==q.state.sites.size()

func relocate(owner: Object, session: String, id: int, place: String, name: String, index: int) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if owner==r:
		if not r._busy or not r.current() or session!=r.scope or not r._instances.has(id): return false
	elif not r._can_remove(owner,session,id): return false
	if participant()!=null and participant()!=r.core().quest_members: return false
	var q: RefCounted = r._instances[id]
	var b: Dictionary = q.state.sites.get(place,{})
	if not b.get("links",{}).has(name) or not q.state.closing.is_empty() or not q.state.fault.is_empty(): return false
	var inputs := _inputs()
	var used := _used(id)
	for key in q.state.sites:
		if key!=place: used.append(q.state.sites[key])
	for row in inputs.options(q.definition,place,b.tier,inputs.geography(b.site),q.state.origin):
		if row.room!=b.room: continue
		for slot in row.options[name]:
			if slot.index!=index or slot.mode=="replace" or b.links[name].mode=="replace": continue
			var frame: RefCounted = r.core().world.spatial
			if slot.mode!="point" and contains(b,frame._view,frame._local_pose,true) and not _valid_marker(slot): return false
			if slot==b.links[name]: return true
			var requested: Dictionary = b.links.merged({name:slot},true)
			var next := reserve(row,used,requested)
			if not next.has("links"): return false
			next.tier = b.tier
			if participant()!=null and not participant().relocate(q,place,name,slot): return false
			q.state.sites[place] = next
			_handles.erase([id,place,name])
			_attach(q,r.core().world.spatial._view)
			if participant()!=null: participant().retry_needed(q)
			return true
	return false

static func contains(b: Dictionary, view: Dictionary, position: Vector3, geometry_only := false) -> bool:
	if view.is_empty(): return false
	var match_site := false
	match b.kind:
		"building": match_site = view.area=="building" and view.interior==b.room
		"dungeon": match_site = view.area=="dungeon" and view.site==b.site and view.layout==b.layout
		"settlement": match_site = b.site in view.towns
		"exterior": match_site = view.area=="exterior" and b.site in view.towns
	return match_site and (geometry_only or not b.has("bounds") or Spec.inside(b.bounds,position))

func typed(cmd: Dictionary, view: Dictionary) -> bool:
	if view.is_empty(): return false
	var kind: String = cmd.args[0].value
	var expected: int = cmd.args[1].value
	var inputs := _inputs()
	if kind=="building":
		if view.area!="building": return false
		var room: Array = view.interior
		if room!=_type_room:
			_type_room = room
			_building_types.clear()
		if _building_types.has(expected): return _building_types[expected]
		var spec := {"kind":"building","layout":room[1],"placement":room[2],"building":room[3],"interior":room[4]}
		var matches: bool = not inputs.expand(inputs.geography(room[0]),spec,{"type":expected},{}).is_empty()
		if not inputs.incomplete: _building_types[expected] = matches
		return matches
	if kind=="dungeon": return view.area=="dungeon" and inputs.geography(view.site).get("dungeon")==expected
	if kind=="exterior" and view.area!="exterior": return false
	for id in view.towns:
		if inputs.geography(id).get("type")==expected: return true
	return false

func register(q: RefCounted) -> void:
	var r: RefCounted = _runtime.get_ref()
	var frame: RefCounted = r.core().world.spatial
	var group := []
	for i in q.definition.model.tasks.size():
		var t: Dictionary = q.definition.model.tasks[i]
		if q.state.tasks[t.id].dropped: continue
		for cmd in t.commands:
			if cmd.id in ["@quest:enter-type","@quest:exit-type","@quest:present-type"]:
				group.append({"task":i,"type":cmd,"event":cmd.id,"room":false})
				continue
			if cmd.id not in ["@quest:present","@quest:enter","@quest:exit"]: continue
			var place: String = cmd.args[0].value
			var b: Dictionary = q.state.sites[place]
			group.append({"task":i,"place":place,"event":cmd.id,"room":b.has("bounds")})
	if group.is_empty() and q.state.sites.is_empty(): return
	observers[q.state.instance] = group
	_attach(q,frame._view)

func remove(id: int) -> void:
	rooms.erase(id)
	observers.erase(id)
	if observers.is_empty():
		_type_room = []
		_building_types.clear()
	for key in _handles.keys():
		if key[0]==id: _handles.erase(key)

func _valid_marker(slot: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var w: RefCounted = r.core().world
	var bound: Dictionary = w._assembly().binding(w._ticket,slot.placement,slot.record)
	if not bound.ok or bound.activation!=r.scope or bound.content_ticket!=r._ticket: return false
	var record: Dictionary = bound.binding.record
	return bound.binding.definition.local==slot.block and record.get("marker_purpose")==slot.purpose and Inputs.Hash.digest(record.transform)==slot.source

func retry_ready(q: RefCounted) -> bool:
	if not validate(q,_used(q.state.instance)): return false
	var reason: String = q.state.fault.get("reason","")
	var w: RefCounted = _runtime.get_ref().core().world
	if reason.begins_with("unavailable-slot/"):
		for key: String in q.state.needed:
			var place := key.get_slice("/",0)
			var b: Dictionary = q.state.sites[place]
			if reason!="unavailable-slot/"+b.site+"/"+key: continue
			if not contains(b,w.spatial._view,w.spatial._local_pose,participant()==_runtime.get_ref().core().quest_members) or not w._assembly().registered(w._ticket): return false
			return _supply(participant(),q,place,key.get_slice("/",1))=="bound"
		return false
	if not reason.begins_with("missing-marker/"): return true
	for place in q.state.sites:
		var b: Dictionary = q.state.sites[place]
		if reason.begins_with("missing-marker/"+b.site+"/"+place+"/"):
			return contains(b,w.spatial._view,w.spatial._local_pose,true) and compatible(q)
	return false

func compatible(q: RefCounted) -> bool:
	if q.state.sites.is_empty(): return true
	var w: RefCounted = _runtime.get_ref().core().world
	for b in q.state.sites.values():
		if not contains(b,w.spatial._view,w.spatial._local_pose,true): continue
		for slot in b.links.values():
			if slot.mode!="point" and not _valid_marker(slot): return false
	return true

func _attach(q: RefCounted, view: Dictionary) -> void:
	var r: RefCounted = _runtime.get_ref()
	var w: RefCounted = r.core().world
	for place in q.state.sites:
		var b: Dictionary = q.state.sites[place]
		if not contains(b,view,w.spatial._local_pose,true): continue
		if b.has("bounds"):
			for watch in observers.get(q.state.instance,[]):
				if watch.room and watch.place==place: rooms[q.state.instance] = true
		for name in b.links:
			var key := [q.state.instance,place,name]
			if _handles.has(key): continue
			var slot: Dictionary = b.links[name]
			if slot.mode in ["marker","replace"]:
				if not _valid_marker(slot):
					r.episodes.suspend(q,{"kind":"resource_unavailable","reason":"missing-marker/"+b.site+"/"+place+"/"+name+"/"+slot.placement+"/"+slot.record})
					continue
			_generation += 1
			_handles[key] = {"session":r.scope,"generation":_generation,"activation":w._ticket.serial,"key":key,"slot":slot}

func handle(id: int, place: String, name: String) -> Dictionary:
	return _handles.get([id,place,name],{}).duplicate(true)

func live(token: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	return not token.is_empty() and r.current() and token==_handles.get(token.get("key")) and token.activation==r.core().world._ticket.serial

func changed(frame: RefCounted, change: Dictionary) -> void:
	if observers.is_empty(): return
	var r: RefCounted = _runtime.get_ref()
	if frame!=r.core().world.spatial or not frame.delivering_context(change) or change.transition<=_transition or change.session!=r.scope or not r.current(): return
	_transition = change.transition
	if change.cause=="door":
		_handles.clear()
		rooms.clear()
		_type_room = []
		_building_types.clear()
	var at := Time.get_ticks_usec() if not r._probe.is_empty() else 0
	var pose_only := is_same(change.previous,change.current)
	for id in (rooms if pose_only else observers):
		var q: RefCounted = r._instances[id]
		if not q.state.closing.is_empty(): continue
		if change.cause=="door": _attach(q,change.current)
		for watch in observers[id]:
			if pose_only and not watch.room: continue
			var b: Dictionary = q.state.sites.get(watch.get("place",""),{})
			var before := typed(watch.type,change.previous) if watch.has("type") else contains(b,change.previous,change.from_pose)
			var after := typed(watch.type,change.current) if watch.has("type") else contains(b,change.current,change.to_pose)
			if before==after: continue
			var t: Dictionary = q.definition.model.tasks[watch.task]
			var s: Dictionary = q.state.tasks[t.id]
			if watch.event in ["@quest:present","@quest:present-type"]:
				if t.mode=="event": continue
				q._wake(watch.task)
			else:
				if after!=(watch.event in ["@quest:enter","@quest:enter-type"]) or (not b.get("entrance","").is_empty() and change.quest_entrance!=b.entrance): continue
				s.claim = {"crossing":watch.event,"remaining":s.claim.get("remaining",0)+1}
				q._wake(watch.task)
			r._wake(id)
	if at: r._probe.crossing_us = r._probe.get("crossing_us",0)+Time.get_ticks_usec()-at

extends RefCounted
## WORLD-014/015. One character, bound to a single locked publication.
## Current contributions live in WORLD. Only derived lookups live here.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Areas = preload("res://scripts/data/exterior_areas.gd")
const Catalog = preload("res://scripts/data/readables.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Names = preload("res://scripts/loc/building_names.gd")
const VERSION := "world-discovery-v2"
var revision := 0
signal changed
const MAX_TIME := 9223372036854775807
enum ExactSource { STARTING, EARNED }
var _world: WeakRef
var _registry: RefCounted
var _clock: RefCounted
var _scope := ""
var _ticket := -1
var _exact := {} # Effective site set. A starting mark survives every withdrawal.
var _building_ids := {} # Active building grants by stable site. Rebuilt on bind.
var _inactive := {} # Unavailable map keys in this publication only.
var _due := {} # Only unexpired temporary contributions.
var _next := 0

func _init(world: RefCounted) -> void:
	_world = weakref(world)

static func failure(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_discovery","reason":reason}

static func empty(character: String, defaults: Dictionary) -> Dictionary:
	return {"schema":VERSION,"character":character,"defaults":defaults,"sites":{},"buildings":{},"assignments":{},"labels":{}}

func _facts() -> Dictionary:
	return _world.get_ref()._state.knowledge.discovery

## Reading a prepared name never assigns or discovers a place.
func assigned_name(scope: String, building: Array) -> String:
	if not current(scope): return ""
	return _facts().assignments.get(JSON.stringify(building),{}).get("value",{}).get("name","")

## Resolve the addressed inn through the same naming policy as a visit.
## Naming alone grants no map mark or discovery.
func address_quest(owner: RefCounted, q: RefCounted, role: String) -> bool:
	var c: RefCounted = _world.get_ref()._core.get_ref()
	if owner!=c.quests or not owner.current() or not owner._busy or not current(owner.scope): return false
	var site: Dictionary = q.state.sites.get(role,{})
	if site.get("kind")!="building": return false
	var key: Array = site.room.slice(0,4)
	var binding := _binding(_registry,"packs/ph#exterior",key,"",site.room[4])
	if not binding.ok: return false
	var known: bool = _facts().assignments.has(JSON.stringify(key))
	if not Names.assign(_registry,_facts(),binding,key).ok: return false
	if not known: _changed()
	return assigned_name(owner.scope,key)!=""

func belongs_to(scope: String, character: Variant) -> bool:
	return current(scope) and character==_facts().character

func current(scope: String) -> bool:
	var w: RefCounted = _world.get_ref()
	return not scope.is_empty() and scope == _scope and w != null and w._scope == scope and _registry.content_ticket() == _ticket and w._core.get_ref().snapshot().session == scope

func begin(owner: Object, ticket: Dictionary, character: String) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	if not c.fresh_entry_current(owner,ticket) or w._scope != ticket.scope or not _scope.is_empty() or w._state.knowledge.has("discovery") or not IDs.valid(character):
		return failure("Expected a newly allocated character at fresh entry.")
	var registry: RefCounted = w._assembly().registry
	var initial: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"initial-sites"})
	if not initial.ok: return failure("No published initial discovery set.")
	w._state.knowledge["discovery"] = empty(character,initial.packages)
	_bind(w._scope,registry,c.calendar)
	return {"ok":true}

func restore(owner: Object, packet: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	if owner!=w or packet.phase!="early" or not c.reconstruction.participant_current(w,packet) or w._scope != packet.ticket.scope or not _scope.is_empty(): return failure("Current native WORLD completion required.")
	var character: String = packet.selection.reference.identity.character
	var knowledge: Dictionary = w._state.knowledge
	if not knowledge.has("discovery"):
		# Original WORLD v1 marks were themselves permanent disclosures.
		# Reconstruct only those already validated, never today's defaults.
		knowledge["discovery"] = empty(character,{})
		for mark: Dictionary in knowledge.map_records:
			knowledge.discovery.sites[mark.site.local] = {"identity":mark.site.duplicate(),"grants":{"map":mark.rule.duplicate()}}
	upgrade_names(knowledge)
	if knowledge.discovery.character != character: return failure("The discoveries belong to another character.")
	var checked := validate(w._assembly().registry,knowledge,_inactive)
	if not checked.ok: return checked
	_bind(w._scope,w._assembly().registry,c.calendar)
	return {"ok":true}

static func upgrade_names(knowledge: Dictionary) -> void:
	if knowledge.discovery.schema == "world-discovery-v1":
		# The former record kept one literal, including the explicit empty string.
		var facts: Dictionary = knowledge.discovery
		facts.schema = VERSION
		facts.assignments = {}
		facts.labels = {}
		for id: String in facts.buildings:
			var row: Dictionary = facts.buildings[id]
			facts.assignments[id] = Names.record(row,row.key,Names.literal(row.name))
			row.erase("name")

func _bind(scope: String, registry: RefCounted, clock: RefCounted) -> void:
	_scope = scope
	_registry = registry
	_ticket = registry.content_ticket()
	_clock = clock
	var w: RefCounted = _world.get_ref()
	var facts := _facts()
	if w._state.knowledge.discovered:
		var opening: String = w._state.area.get("parent_site",w._state.location)
		if w._state.get("traversal",{}).has("site"):
			opening = w.routes().saved_home(w._state).route.site
		_exact[opening] = ExactSource.STARTING
	for pages: Array in facts.defaults.values():
		for page: String in pages:
			for site_id: String in page.split("\n"):
				if not _inactive.has(site_id): _exact[site_id] = ExactSource.STARTING
	for group: String in ["sites","buildings"]:
		for key: String in facts[group]:
			var row: Dictionary = facts[group][key]
			if group == "sites": _refresh(key,row.grants)
			elif not _inactive.has(key): _index_building(row.key[0],key)
			for source: String in row.grants:
				if source.begins_with("quest/") and source!="quest/earned":
					var instance := int(source.get_slice("/",1))
					if not _temporary.has(instance): _temporary[instance] = {}
					_temporary[instance][source] = key
				if source.begins_with("source/"): _watch(group,key,source,int(row.grants[source].until))
	if _next > 0: _expire(_clock.committed_ms(_scope))

func _changed() -> void:
	revision += 1
	changed.emit()

var _temporary := {} # Current contributions indexed for terminal withdrawal.

func retire() -> void:
	_temporary.clear()
	revision += 1
	if _clock != null and _clock.committed.is_connected(_time): _clock.committed.disconnect(_time)
	_due.clear()
	_next = 0
	_scope = ""
	_ticket = -1
	_clock = null
	_registry = null
	_inactive.clear()
	_exact.clear()
	_building_ids.clear()

static func _precision(grants: Dictionary) -> String:
	for source: String in grants:
		if source == "entry" or source.begins_with("quest/"):
			if grants[source].precision == "exact": return "exact"
		elif not source.begins_with("source/") or grants[source].precision == "exact": return "exact"
	return "none" if grants.is_empty() else "partial"

func _refresh(key: String, grants: Dictionary) -> void:
	if _inactive.has(key) or _exact.get(key) == ExactSource.STARTING: return
	if _precision(grants) == "exact": _exact[key] = ExactSource.EARNED
	else: _exact.erase(key)

func exact(scope: String, key: String) -> bool:
	return current(scope) and _exact.has(key)

func site(scope: String, key: String) -> Dictionary:
	if not current(scope): return failure("No current discovery context.")
	var precise := _exact.has(key)
	if _inactive.has(key) or (not precise and not _facts().sites.has(key)): return {"ok":true,"precision":"none"}
	var read := _location(_registry,key)
	if not read.ok: return read
	var d: Dictionary = read.record.value.data
	var result := {"ok":true,"site":read.record.identity.duplicate(),"region":d.region,"precision":"partial"}
	if precise:
		result.precision = "exact"
		result["name"] = d.name
		result["pixel"] = d.position.duplicate()
	return result

func building(scope: String, key: Array, words := {}) -> Dictionary:
	if not current(scope): return failure("No current discovery context.")
	var row: Dictionary = _facts().buildings.get(JSON.stringify(key),{})
	if row.is_empty() or _inactive.has(JSON.stringify(key)): return {"ok":true,"precision":"none"}
	if _precision(row.grants) != "exact": return {"ok":true,"precision":"partial"}
	# A local key is not an independent exact grant to its parent site.
	var id := JSON.stringify(key)
	var assignment: Dictionary = _facts().assignments[id].value
	var name := Names.Policy.render(assignment,words)
	var personal: String = _facts().labels.get(id,"")
	var alias := ""
	var quest := false
	var sources: Array = row.grants.keys()
	sources.sort()
	for source: String in sources:
		if not source.begins_with("source/"): continue
		var grant: Dictionary = row.grants[source]
		if grant.precision != "exact": continue
		if alias.is_empty(): alias = grant.get("alias","")
		quest = quest or grant.get("quest",false)
	if alias.is_empty() and assignment.pattern == "sale": alias = words.get("House for Sale","House for Sale")
	return {"ok":true,"precision":"exact","building":row.key.duplicate(),"name":name,"personal":personal,
		"quest":quest,"alias":alias,"label":personal if not personal.is_empty() else (alias if not alias.is_empty() else name)}

static func valid_label(value: Variant) -> bool:
	if not value is String or value.length() > 80 or value.strip_edges()!=value: return false
	var visible := false
	for i in value.length():
		var n: int = value.unicode_at(i)
		if n < 32 or (n >= 127 and n <= 159) or (n >= 0x2028 and n <= 0x202e) or (n >= 0x2066 and n <= 0x2069): return false
		if n > 32 and n not in [160,0x200b,0x200c,0x200d,0xfeff]: visible = true
	return visible

func edit_token(scope: String, key: Array) -> Dictionary:
	if key.size()!=4 or not exact(scope,key[0]) or building(scope,key).get("precision")!="exact": return {}
	return {"session":scope,"character":_facts().character,"content":_ticket,"revision":revision,"key":key.duplicate()}

func edit(token: Dictionary, action: String, text := "") -> Dictionary:
	var key: Variant = token.get("key")
	if not key is Array or key.size()!=4 or not Geo.valid_ref(key[0]) or token!=edit_token(_scope,key):
		return failure("Stale building selection.")
	var id := JSON.stringify(key)
	var facts := _facts()
	var w: RefCounted = _world.get_ref()
	var row: Dictionary = facts.assignments[id]
	var binding := _binding(_registry,row.host,key)
	if not w._source.is_empty() or w.crossing.busy() or not binding.ok or not Names.valid(row,binding): return failure("Building layout changed.")
	if action=="clear" and text.is_empty():
		if not facts.labels.erase(id): return failure("There is no personal label.")
	elif action=="set" and valid_label(text):
		if facts.labels.get(id) == text: return {"ok":true}
		facts.labels[id] = text
	else: return failure("Invalid personal label.")
	_changed()
	return {"ok":true}

## Join only one region to the effective exact set. A partial source currently
## authorizes area (region) only. Never forward a hidden key or its metadata.
func places(scope: String, region: String) -> Array:
	if not current(scope): return []
	var read: Dictionary = _registry.point_query(Geo.DOMAIN,{"op":"region-places","region":region})
	var result := []
	if not read.ok: return []
	var ids: PackedStringArray = read.ids
	var names: PackedStringArray = read.names
	var coords: PackedInt32Array = read.points
	var texts: Dictionary = read.texts
	for i in ids.size():
		var id := ids[i]
		if not _exact.has(id): continue
		var row := {"id":id,"region":region,"name":names[i],"type":coords[i*3+2],"pixel":Vector2i(coords[i*3],coords[i*3+1])}
		if texts.has(id): row.text = texts[id]
		result.append(row)
	return result

func regions(scope: String) -> Dictionary:
	if not current(scope): return {}
	return _registry.point_query(Geo.DOMAIN,{"op":"map-regions"}).get("regions",{})

func area_clue(scope: String, region: String) -> bool:
	if not current(scope): return false
	for id: String in _facts().sites:
		if not _exact.has(id) and site(scope,id).get("region") == region: return true
	return false

static func _location(registry: RefCounted, key: String) -> Dictionary:
	if not Geo.valid_ref(key): return failure("Invalid geographic key.")
	var read: Dictionary = registry.query(Geo.DOMAIN,key.get_slice("#",0),key.get_slice("#",1))
	if not read.ok or read.record.value.kind != "location": return failure("Missing geographic site "+key)
	return read

func _record(identity: Dictionary) -> Dictionary:
	var sites: Dictionary = _facts().sites
	if not sites.has(identity.local): sites[identity.local] = {"identity":identity.duplicate(),"grants":{}}
	return sites[identity.local]

## The active spatial publisher alone can present this one synchronous offer.
## Public signal payloads and detached context reads are never capabilities.
func entered(frame: RefCounted, offer: Dictionary) -> void:
	var w: RefCounted = _world.get_ref()
	if frame != w.spatial or not current(offer.get("session","")) or not frame.delivering(offer): return
	var key: String = offer.site
	if _facts().sites.get(key,{}).get("grants",{}).has("entry"): return
	var read := _location(_registry,key)
	var area: Dictionary = w.residency.site(key)
	if not read.ok or not area.ok or area.area.get("footprint",{}).get("hidden",true): return
	var precision: String = read.record.value.data.get("entry_reveal","exact")
	if precision == "none": return
	var row := _record(read.record.identity)
	row.grants["entry"] = {"precision":precision,"host":area.area.host}
	_refresh(key,row.grants)
	_changed()

func candidates(scope: String, sites: Array, rule: Dictionary) -> Array:
	if not current(scope): return []
	return Catalog.candidates(sites,rule,_exact)

## Called only in the synchronous tail of the selected ITEM operation.
func commit_map(reader: RefCounted, mark: Dictionary) -> void:
	var w: RefCounted = _world.get_ref()
	if reader != w.readables or not reader.committing(mark): return
	_record(mark.site).grants["map"] = mark.rule.duplicate()
	_exact[mark.site.local] = ExactSource.EARNED
	w._state.knowledge.map_records.append(mark)
	_changed()

static func _binding(registry: RefCounted, host: String, key: Array, entrance := "", interior := "") -> Dictionary:
	if key.size() != 4 or not Geo.valid_ref(key[0]) or not Geo.valid_ref(key[1]) or not Areas.Door.stable_id(key[2]) or not Areas.Door.stable_id(key[3]): return failure("Invalid scoped building identity.")
	var read: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":host,"site":key[0],"placement":key[2]})
	if not read.ok or read.area.layout != key[1] or not read.area.has("footprint"): return failure("Missing building host or layout for "+str(key))
	var layout: Dictionary = registry.query("layout.inputs",key[1].get_slice("#",0),key[1].get_slice("#",1))
	if not layout.ok: return failure("Missing building layout.")
	var data: Dictionary = {"location_assembly":{"doorways":read.doorways}} if read.has("doorways") else layout.record.value.data
	if not Areas.bound(data,key[2],key[3],entrance,interior): return failure("Required LOC building binding changed.")
	var site_read := _location(registry,key[0])
	if not site_read.ok: return site_read
	return {"ok":true,"identity":site_read.record.identity,"layout":layout.record.identity,"host":host,"region":site_read.record.value.data.region,
		"policy":Areas.building_policy(read.area,key[2],key[3])}

func _index_building(site_id: String, id: String) -> void:
	if not _building_ids.has(site_id): _building_ids[site_id] = {}
	_building_ids[site_id][id] = true

## Only active rows at this site can affect its map. Do not sort another
## town's discoveries or dormant labels when the player opens this street.
func map_marks(scope: String, host: String, site_id: String, layout: String, words: Dictionary) -> Dictionary:
	if not exact(scope,site_id): return {}
	var ids: Array = _building_ids.get(site_id,{}).keys()
	ids.sort()
	var records: Dictionary = _facts().buildings
	var marks := {}
	for id: String in ids:
		var row: Dictionary = records[id]
		if row.host!=host or row.key[1]!=layout: continue
		var mark := building(scope,row.key,words)
		if mark.get("precision")!="exact": continue
		var placement: String = row.key[2]
		if not marks.has(placement): marks[placement] = {}
		marks[placement][row.key[3]] = mark
	return marks

func _building_record(binding: Dictionary, key: Array) -> Dictionary:
	var buildings: Dictionary = _facts().buildings
	var id := JSON.stringify(key)
	if not buildings.has(id):
		_index_building(key[0],id)
		buildings[id] = {"key":key.duplicate(),"identity":binding.identity,"layout":binding.layout,
			"host":binding.host,"grants":{}}
	return buildings[id]

# A Talk mark has its own durable origin. It never impersonates a
# provider disclosure or borrows a quest issuer.
func talk_mark(owner: RefCounted, grant: Dictionary) -> Dictionary:
	var c: RefCounted = _world.get_ref()._core.get_ref()
	if owner!=c.conversation or not current(grant.get("session","")) or not owner.grant_current(grant):
		return failure("Expired conversation.")
	var key: Array = grant.building
	var binding := _binding(_registry,grant.host,key)
	if not binding.ok or not binding.policy.inspect or not owner.grant_current(grant): return failure("Stale directions.")
	var before := building(_scope,key)
	if before.get("precision")=="exact": return before
	var named := Names.assign(_registry,_facts(),binding,key)
	if not named.ok: return named
	var row := _building_record(binding,key)
	row.grants["talk"] = true
	_changed()
	return building(_scope,key)

func inspect(move: RefCounted, target: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if move != w._core.get_ref().interactions or not current(target.get("session","")) or not move.inspecting_entrance(target): return failure("A current Info activation is required.")
	var child: Dictionary = w.containment(_scope,target.area,target.id)
	if not child.ok or child.building != [target.site,child.layout,target.placement,target.building] or child.interior.back() != target.interior: return failure("Entrance binding changed.")
	return _discover_building(target.area.host,child,"inspect")

## Entry proof exists only during the arrival owner's synchronous release.
func building_arrived(owner: RefCounted, outcome: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if owner != w.crossing or not current(outcome.get("session","")) or outcome.get("status") != "committed" or not owner.has_method("committed_building"): return failure("No committed building arrival.")
	var live: Dictionary = owner.committed_building(outcome.duplicate(true))
	if not current(outcome.session) or owner != w.crossing or not live.get("ok",false) or live.get("area") != "building" or live.get("session") != outcome.session or not Geo.valid_ref(live.get("host")):
		return failure("No verified building endpoint.")
	return _discover_building(live.host,live,"enter")

func _discover_building(host: String, child: Dictionary, trigger: String) -> Dictionary:
	if not child.get("building") is Array or child.building.size() != 4 or not child.get("towns") is Array or child.building[0] not in child.towns:
		return failure("Expected the committed building's town and placement.")
	var key: Array = child.building
	if not child.get("interior") is Array or child.interior.size() != 5 or child.interior.slice(0,4) != key or not Areas.Door.stable_id(child.interior.back()) or not Areas.Door.stable_id(child.get("doorway")):
		return failure("The arrival does not identify this entrance and interior.")
	var binding := _binding(_registry,host,key,child.doorway,child.interior.back())
	if not binding.ok or not binding.policy[trigger]: return failure("Building disclosure unavailable.")
	var named := Names.assign(_registry,_facts(),binding,key)
	if not named.ok: return named
	var row := _building_record(binding,key)
	if not row.grants.has(trigger):
		row.grants[trigger] = true
		_changed()
	return building(_scope,key)

## A detached QUEST image cannot orphan, redirect or adopt an active mark.
## Outstanding cleanup retains its own authority after the instance ends.
func compatible_quests(instances: Dictionary, cleanup: Dictionary) -> bool:
	for id in _temporary:
		if not instances.has(id):
			if cleanup.get(id,{}).get("owner")!="site": return false
			continue
		var q: RefCounted = instances[id]
		for source: String in _temporary[id]:
			var place := source.get_slice("/",2)
			var key: String = _temporary[id][source]
			if q.state.sites.get(place,{}).get("site")!=key: return false
			var policy: Dictionary = q.definition.model.resources[place].site
			if not policy.get("temporary",false): return false
			if _facts().sites.get(key,{}).get("grants",{}).get(source,{}).get("precision")!=policy.reveal: return false
	return true

## QUEST cannot impersonate an ordinary policy source. Read the actual
## command and target from the live owner during the synchronous call only.
func quest_disclosure(owner: RefCounted, op: Dictionary, reconcile: bool) -> Dictionary:
	var c: RefCounted = _world.get_ref()._core.get_ref()
	var response := {"session":op.get("session",""),"id":op.get("id",""),"kind":"uncertain" if reconcile else "rejected"}
	if owner!=c.quests or not current(response.session) or owner._character!=_facts().character or not owner.authorizes_disclosure(op): return response
	var id: int = op.instance
	if op.get("owner")=="site":
		var pending: Dictionary = _temporary.get(id,{})
		if reconcile and not pending.is_empty(): return response.merged({"kind":"rejected"},true)
		for source in pending:
			_remove("sites",pending[source],source)
			if not current(response.session): return {}
		_temporary.erase(id)
	else:
		var q: RefCounted = owner._instances[id]
		var policy: Dictionary = q.definition.model.resources[op.place].site
		var precision: String = policy.get("reveal","none")
		if precision not in ["text","partial","exact"]: return response
		if precision!="text":
			var key: String = q.state.sites[op.place].site
			var read := _location(_registry,key)
			if not read.ok: return response
			var temporary: bool = policy.get("temporary",false)
			var source := "quest/%d/%s"%[id,op.place] if temporary else "quest/earned"
			var grants: Dictionary = _facts().sites.get(key,{}).get("grants",{})
			if grants.get(source,{}).get("precision") not in [precision,"exact"]:
				if reconcile: return response.merged({"kind":"rejected"},true)
				if temporary:
					if not _temporary.has(id): _temporary[id] = {}
					_temporary[id][source] = key
				var row := _record(read.record.identity)
				row.grants[source] = {"precision":precision}
				_refresh(key,row.grants)
				_changed()
	response.kind = "committed"
	return response

func disclosure(owner: Object, request: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var c: RefCounted = w._core.get_ref()
	if not current(request.get("session","")) or not is_instance_valid(owner) or owner != c.provider or not owner.has_method("authorizes_disclosure") or request.get("character") != _facts().character or not Geo.Paths.valid_id(request.get("source")) or request.get("action") not in ["issue","withdraw"]: return failure("A current disclosure source is required.")
	var key: Variant = request.get("target")
	var local := key is Array
	if not local and not Geo.valid_ref(key): return failure("Invalid disclosure target.")
	if local and not Geo.valid_ref(request.get("host")): return failure("Building disclosure requires a host.")
	var binding := _binding(_registry,request.host,key) if local else _location(_registry,key)
	if not binding.ok: return binding
	var policies: Dictionary = (binding.policy if local else binding.record.value.data).get("disclosures",{})
	if not policies.has(request.source): return failure("Unauthorized disclosure source.")
	var policy: Dictionary = policies[request.source]
	var permit: Dictionary = request.duplicate(true)
	if owner.authorizes_disclosure(permit.duplicate(true)) != true or not current(permit.session) or owner != c.provider or request != permit: return failure("The disclosure source changed.")
	var group := "buildings" if local else "sites"
	var id: String = JSON.stringify(key) if local else key
	var source: String = "source/"+request.source
	var row: Dictionary = _facts()[group].get(id,{})
	if request.action == "withdraw":
		if not policy.revocable: return failure("This disclosure is permanent.")
		_remove(group,id,source)
		return {"ok":true}
	if not row.is_empty() and row.grants.has(source): return {"ok":true}
	var now: int = _clock.committed_ms(_scope)
	var duration := int(policy.duration_ms)
	if now < 0 or MAX_TIME-now < duration: return failure("Invalid disclosure deadline.")
	var deadline := now+duration if duration > 0 else 0
	if local and policy.precision=="exact":
		var named := Names.assign(_registry,_facts(),binding,key)
		if not named.ok: return named
	row = _building_record(binding,key) if local else _record(binding.record.identity)
	row.grants[source] = {"precision":policy.precision,"until":str(deadline)}
	if local:
		for field in ["alias","quest"]:
			if policy.has(field): row.grants[source][field] = policy[field]
	else: _refresh(id,row.grants)
	_watch(group,id,source,deadline)
	_changed()
	return {"ok":true}

func _watch(group: String, id: String, source: String, deadline: int) -> void:
	if deadline == 0: return
	_due[[group,id,source]] = deadline
	if _next == 0: _clock.committed.connect(_time)
	if _next == 0 or deadline < _next: _next = deadline

func _time(event: Dictionary) -> void:
	if event.get("session") == _scope and event.get("new",0) >= _next: _expire(_clock.committed_ms(_scope))

func _remove(group: String, id: String, source: String) -> void:
	var records: Dictionary = _facts()[group]
	if not records.has(id) or not records[id].grants.erase(source): return
	if group == "sites": _refresh(id,records[id].grants)
	if records[id].grants.is_empty():
		if group=="buildings" and _building_ids.has(records[id].key[0]):
			var site_id: String = records[id].key[0]
			_building_ids[site_id].erase(id)
			if _building_ids[site_id].is_empty(): _building_ids.erase(site_id)
		records.erase(id)
		if not _facts().assignments.has(id): _inactive.erase(id)
	if _due.erase([group,id,source]): _reschedule()
	_changed()

func _reschedule() -> void:
	_next = 0
	for deadline: int in _due.values():
		if _next == 0 or deadline < _next: _next = deadline
	if _next == 0 and _clock.committed.is_connected(_time): _clock.committed.disconnect(_time)

func _expire(now: int) -> void:
	if now < _next: return
	for address: Array in _due.keys():
		if _due[address] <= now:
			_due.erase(address)
			_remove(address[0],address[1],address[2])
	_reschedule()

# An absent key can only stand for an addition in its original namespace.
# An existing key with a different provider or type is a contradiction.
static func missing(registry: RefCounted, identity: Variant, key: String, domain := Geo.DOMAIN) -> bool:
	if not Catalog.keys(identity,["domain","package","local","record"]) or identity.domain != domain or identity.local != key or not identity.package is String: return false
	var version := Geo.VERSION if domain == Geo.DOMAIN else "layout-inputs-v1"
	if not Geo.origin_matches(key,identity.package,version) or identity.record != key.get_slice("#",1): return false
	return registry.query(domain,key.get_slice("#",0),identity.record).get("kind") == "missing"

static func _saved_binding(registry: RefCounted, row: Dictionary, inactive: Dictionary) -> Dictionary:
	var key: Array = row.key
	if not row.has_all(["identity","layout"]): return failure("Incomplete saved building identity.")
	var binding := _binding(registry,row.host,key)
	if binding.ok: return binding
	if key.size()!=4 or not Geo.valid_ref(key[0]) or not Geo.valid_ref(key[1]) or not Areas.Door.stable_id(key[2]) or not Areas.Door.stable_id(key[3]): return binding
	var absent_site := missing(registry,row.get("identity"),key[0])
	var absent_layout := missing(registry,row.get("layout"),key[1],"layout.inputs")
	if not absent_site and not absent_layout: return binding
	# A live occurrence with a different layout or placement is a conflict.
	if registry.point_query("world.arrivals",{"op":"area","host":row.host,"site":key[0],"placement":key[2]}).ok: return binding
	if not absent_site and _location(registry,key[0]).get("record",{}).get("identity") != row.identity: return binding
	if not absent_layout:
		var layout: Dictionary = registry.query("layout.inputs",key[1].get_slice("#",0),key[1].get_slice("#",1))
		if not layout.ok or layout.record.identity != row.layout or layout.record.value.kind != "layout" or layout.record.value.data.get("location") != key[0]: return binding
	inactive[JSON.stringify(key)] = true
	return {"ok":true,"inactive":true,"identity":row.identity,"layout":row.layout,"host":row.host}

static func _retained_source(source: String, grant: Variant, local: bool) -> bool:
	if not source.begins_with("source/") or not Geo.Paths.valid_id(source.trim_prefix("source/")) or not grant is Dictionary: return false
	var fields := ["precision","until"]
	if local and grant.has("alias"):
		if grant.get("precision")!="exact" or not grant.alias is String or grant.alias.strip_edges().is_empty() or grant.alias.length()>256: return false
		fields.append("alias")
	if local and grant.has("quest"):
		if grant.get("precision")!="exact" or not grant.quest is bool or grant.quest: return false
		fields.append("quest")
	return Catalog.keys(grant,fields) and grant.precision in ["partial","exact"] and IDs.valid(grant.until,true) and str(int(grant.until))==grant.until

static func _valid_source(policy: Dictionary, grant: Variant) -> bool:
	var fields := ["precision","until"]
	for field in ["alias","quest"]:
		if policy.has(field):
			if not grant is Dictionary or grant.get(field) != policy[field]: return false
			fields.append(field)
	if policy.is_empty() or not Catalog.keys(grant,fields) or grant.precision != policy.precision or not IDs.valid(grant.until,true): return false
	var until := int(grant.until)
	return str(until) == grant.until and (until >= int(policy.duration_ms) if policy.duration_ms > 0 else until == 0)

## Validated records only. A future deadline cannot exceed one full
## authorized lifetime from the captured clock. Never borrow live time.
static func validate_time(registry: RefCounted, knowledge: Dictionary, time: Dictionary) -> Dictionary:
	if not knowledge.has("discovery"): return {"ok":true}
	for group: String in ["sites","buildings"]:
		for row: Dictionary in knowledge.discovery[group].values():
			for source: String in row.grants:
				if not source.begins_with("source/"): continue
				var until := int(row.grants[source].until)
				if until == 0: continue
				if not time.has("timestamp"): return failure("Discovery requires the saved game clock.")
				var local := group == "buildings"
				var read := _binding(registry,row.host,row.key) if local else _location(registry,row.identity.local)
				if not read.ok:
					# Structural validation has already proved absence. Keep the
					# absolute deadline running until the policy can be rechecked.
					continue
				var data: Dictionary = read.policy if local else read.record.value.data
				var duration := int(data.disclosures[source.trim_prefix("source/")].duration_ms)
				if until-int(time.timestamp) > duration: return failure("Discovery deadline exceeds its authorized lifetime.")
	return {"ok":true}

## Join only to the locked DATA and saved character, never active scene
## handles or the outgoing player's discovery. Validate marks both ways.
static func validate(registry: RefCounted, knowledge: Dictionary, inactive := {}) -> Dictionary:
	if not knowledge.has("discovery"): return {"ok":true}
	var facts: Variant = knowledge.discovery
	if not facts is Dictionary: return failure("Expected character discovery.")
	var legacy: bool = facts.get("schema") == "world-discovery-v1"
	var fields := ["schema","character","defaults","sites","buildings"]
	if not legacy:
		fields.append_array(["assignments","labels"])
		if facts.get("schema")!=VERSION or not facts.get("assignments") is Dictionary or not facts.get("labels") is Dictionary: return failure("Missing building names or labels.")
	if not Catalog.keys(facts,fields) or not IDs.valid(facts.character) or not facts.sites is Dictionary or not facts.buildings is Dictionary or not facts.defaults is Dictionary: return failure("Invalid discovery profile.")
	var initial: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"restore-initial","packages":facts.defaults})
	if not initial.ok: return failure("Invalid starting location or originating package.")
	for key: String in initial.absent:
		if registry.query(Geo.DOMAIN,key.get_slice("#",0),key.get_slice("#",1)).get("kind") != "missing": return failure("Starting key has been reassigned.")
	inactive.merge(initial.absent)
	var notes := {}
	for mark: Dictionary in knowledge.map_records: notes[mark.site.local] = mark.rule
	for key: String in facts.sites:
		var row: Variant = facts.sites[key]
		if not Catalog.keys(row,["identity","grants"]) or not row.identity is Dictionary or not row.grants is Dictionary or row.grants.is_empty(): return failure("Expected site contributions.")
		var read := _location(registry,key)
		if not read.ok:
			if not missing(registry,row.identity,key) or inactive.get(key,row.identity.package)!=row.identity.package: return failure("Invalid absent discovery identity.")
			inactive[key] = row.identity.package
		elif read.record.identity != row.identity: return failure("Changed discovery identity "+key)
		var d: Dictionary = read.record.value.data if read.ok else {}
		for source: String in row.grants:
			var grant: Variant = row.grants[source]
			if source.begins_with("quest/") and source!="quest/earned":
				if not read.ok or source.get_slice_count("/")!=3 or not Catalog.keys(grant,["precision"]) or grant.precision not in ["partial","exact"]: return failure("Invalid temporary quest site.")
			elif source=="quest/earned":
				if not Catalog.keys(grant,["precision"]) or grant.precision not in ["partial","exact"]: return failure("Invalid earned discovery.")
			elif source == "entry":
				if not Catalog.keys(grant,["host","precision"]) or not Geo.valid_ref(grant.host) or grant.precision not in ["partial","exact"] : return failure("Invalid settlement disclosure "+key)
				if not read.ok: continue
				if d.get("entry_reveal","exact") != grant.precision: return failure("Invalid settlement disclosure "+key)
				var area: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":grant.host,"site":key})
				if not area.ok or area.area.get("footprint",{}).get("hidden",true): return failure("Missing or restricted settlement "+key)
			elif source == "map":
				if not notes.has(key) or notes[key] != grant: return failure("Map disclosure lacks its matching note.")
				notes.erase(key)
			elif not read.ok:
				if not _retained_source(source,grant,false): return failure("Invalid retained disclosure.")
			elif not source.begins_with("source/") or not _valid_source(d.get("disclosures",{}).get(source.trim_prefix("source/"),{}),grant): return failure("Unknown or incompatible location disclosure "+source)
	if not notes.is_empty(): return failure("Notebook entry lacks an authorized grant.")
	var bindings := {}
	if not legacy:
		for id: String in facts.assignments:
			var assignment: Variant = facts.assignments[id]
			if not assignment is Dictionary or not assignment.get("key") is Array or JSON.stringify(assignment.key)!=id or not Geo.valid_ref(assignment.get("host")): return failure("Invalid placed name reference.")
			var resolved := _saved_binding(registry,assignment,inactive)
			if not resolved.ok or not Names.valid(assignment,{} if inactive.has(id) else resolved): return failure("Required placed name binding changed for "+id)
			bindings[id] = resolved
		for id: String in facts.labels:
			if not bindings.has(id) or not valid_label(facts.labels[id]): return failure("Invalid or unbound personal label.")
	for id: String in facts.buildings:
		var row: Variant = facts.buildings[id]
		if not Catalog.keys(row,["key","identity","layout","host","grants"]+(["name"] if legacy else [])) or not row.key is Array or JSON.stringify(row.key) != id or not Geo.valid_ref(row.host) or (legacy and (not row.name is String or row.name.length() > 256)) or not row.grants is Dictionary or row.grants.is_empty(): return failure("Invalid building discovery.")
		var binding: Dictionary = bindings[id] if bindings.has(id) else _saved_binding(registry,row,inactive)
		if not binding.ok or binding.host != row.host or binding.identity != row.identity or binding.layout != row.layout: return failure("Required building binding changed for "+id)
		for source: String in row.grants:
			if source=="talk":
				if (not inactive.has(id) and not binding.policy.inspect) or row.grants[source]!=true: return failure("Invalid Talk mark.")
			elif source in ["inspect","enter"]:
				if (not inactive.has(id) and not binding.policy[source]) or row.grants[source] != true: return failure("Unauthorized building trigger "+source)
			elif inactive.has(id):
				if not _retained_source(source,row.grants[source],true): return failure("Invalid retained building disclosure.")
			elif not source.begins_with("source/") or not _valid_source(binding.policy.get("disclosures",{}).get(source.trim_prefix("source/"),{}),row.grants[source]): return failure("Unknown or incompatible building disclosure "+source)
		if not legacy and _precision(row.grants)=="exact" and not bindings.has(id): return failure("Exact building lacks an assigned name.")
	return {"ok":true} if inactive.is_empty() else {"ok":true,"disclosure":"inactive-map-v1"}

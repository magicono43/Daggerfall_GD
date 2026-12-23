extends RefCounted
## WORLD-014/015. One character, bound to a single locked publication.
## Current contributions live in WORLD. Only derived lookups live here.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Areas = preload("res://scripts/data/exterior_areas.gd")
const Catalog = preload("res://scripts/data/readables.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const VERSION := "world-discovery-v1"
const MAX_TIME := 9223372036854775807
enum ExactSource { STARTING, EARNED }
var _world: WeakRef
var _registry: RefCounted
var _clock: RefCounted
var _scope := ""
var _ticket := -1
var _exact := {} # Effective site set. A starting mark survives every withdrawal.
var _due := {} # Only unexpired temporary contributions.
var _next := 0

func _init(world: RefCounted) -> void:
	_world = weakref(world)

static func failure(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_discovery","reason":reason}

static func empty(character: String, defaults: Dictionary) -> Dictionary:
	return {"schema":VERSION,"character":character,"defaults":defaults,"sites":{},"buildings":{}}

func _facts() -> Dictionary:
	return _world.get_ref()._state.knowledge.discovery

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
	if not c.completion.participant_current(owner,packet,"runtime") or w._scope != packet.ticket.scope or not _scope.is_empty(): return failure("Current native WORLD completion required.")
	var character: String = packet.selection.reference.identity.character
	var knowledge: Dictionary = w._state.knowledge
	if not knowledge.has("discovery"):
		# Original WORLD v1 marks were themselves permanent disclosures.
		# Reconstruct only those already validated, never today's defaults.
		knowledge["discovery"] = empty(character,{})
		for mark: Dictionary in knowledge.map_records:
			knowledge.discovery.sites[mark.site.local] = {"identity":mark.site.duplicate(),"grants":{"map":mark.rule.duplicate()}}
	if knowledge.discovery.character != character: return failure("The discoveries belong to another character.")
	_bind(w._scope,w._assembly().registry,c.calendar)
	return {"ok":true}

func _bind(scope: String, registry: RefCounted, clock: RefCounted) -> void:
	_scope = scope
	_registry = registry
	_ticket = registry.content_ticket()
	_clock = clock
	var w: RefCounted = _world.get_ref()
	var facts := _facts()
	if w._state.knowledge.discovered: _exact[w._state.location] = ExactSource.STARTING
	for pages: Array in facts.defaults.values():
		for page: String in pages:
			for site_id: String in page.split("\n"): _exact[site_id] = ExactSource.STARTING
	for group: String in ["sites","buildings"]:
		for key: String in facts[group]:
			var row: Dictionary = facts[group][key]
			if group == "sites": _refresh(key,row.grants)
			for source: String in row.grants:
				if source.begins_with("source/"): _watch(group,key,source,int(row.grants[source].until))
	if _next > 0: _expire(_clock.committed_ms(_scope))

func retire() -> void:
	if _clock != null and _clock.committed.is_connected(_time): _clock.committed.disconnect(_time)
	_due.clear()
	_next = 0
	_scope = ""
	_ticket = -1
	_clock = null
	_registry = null
	_exact.clear()

static func _precision(grants: Dictionary) -> String:
	for source: String in grants:
		if source == "entry":
			if grants[source].precision == "exact": return "exact"
		elif not source.begins_with("source/") or grants[source].precision == "exact": return "exact"
	return "none" if grants.is_empty() else "partial"

func _refresh(key: String, grants: Dictionary) -> void:
	if _exact.get(key) == ExactSource.STARTING: return
	if _precision(grants) == "exact": _exact[key] = ExactSource.EARNED
	else: _exact.erase(key)

func exact(scope: String, key: String) -> bool:
	return current(scope) and _exact.has(key)

func site(scope: String, key: String) -> Dictionary:
	if not current(scope): return failure("No current discovery context.")
	var precise := _exact.has(key)
	if not precise and not _facts().sites.has(key): return {"ok":true,"precision":"none"}
	var read := _location(_registry,key)
	if not read.ok: return read
	var d: Dictionary = read.record.value.data
	var result := {"ok":true,"site":read.record.identity.duplicate(),"region":d.region,"precision":"partial"}
	if precise:
		result.precision = "exact"
		result["name"] = d.name
		result["pixel"] = d.position.duplicate()
	return result

func building(scope: String, key: Array) -> Dictionary:
	if not current(scope): return failure("No current discovery context.")
	var row: Dictionary = _facts().buildings.get(JSON.stringify(key),{})
	if row.is_empty(): return {"ok":true,"precision":"none"}
	if _precision(row.grants) != "exact": return {"ok":true,"precision":"partial"}
	# A local key is not an independent exact grant to its parent site.
	return {"ok":true,"precision":"exact","building":row.key.duplicate(),"name":row.name}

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
	return {"ok":true,"identity":site_read.record.identity,"layout":layout.record.identity,"host":host,
		"policy":Areas.building_policy(read.area,key[2],key[3])}

func _building_record(binding: Dictionary, key: Array) -> Dictionary:
	var buildings: Dictionary = _facts().buildings
	var id := JSON.stringify(key)
	if not buildings.has(id):
		buildings[id] = {"key":key.duplicate(),"identity":binding.identity,"layout":binding.layout,
			"host":binding.host,"name":binding.policy.name,"grants":{}}
	return buildings[id]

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
	var row := _building_record(binding,key)
	row.grants[trigger] = true
	return building(_scope,key)

## Explicit owner seam. Content defines the maximum authorized disclosure.
## An active source owner must independently attest issuance or withdrawal.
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
	row = _building_record(binding,key) if local else _record(binding.record.identity)
	row.grants[source] = {"precision":policy.precision,"until":str(deadline)}
	if not local: _refresh(id,row.grants)
	_watch(group,id,source,deadline)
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
	if records[id].grants.is_empty(): records.erase(id)
	if _due.erase([group,id,source]): _reschedule()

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

static func _valid_source(policy: Dictionary, grant: Variant) -> bool:
	if policy.is_empty() or not Catalog.keys(grant,["precision","until"]) or grant.precision != policy.precision or not IDs.valid(grant.until,true): return false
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
				if not read.ok: return read
				var data: Dictionary = read.policy if local else read.record.value.data
				var duration := int(data.disclosures[source.trim_prefix("source/")].duration_ms)
				if until-int(time.timestamp) > duration: return failure("Discovery deadline exceeds its authorized lifetime.")
	return {"ok":true}

## Join only to the locked DATA and saved character, never active scene
## handles or the outgoing player's discovery. Validate marks both ways.
static func validate(registry: RefCounted, knowledge: Dictionary) -> Dictionary:
	if not knowledge.has("discovery"): return {"ok":true}
	var facts: Variant = knowledge.discovery
	if not Catalog.keys(facts,["schema","character","defaults","sites","buildings"]) or facts.schema != VERSION or not IDs.valid(facts.character) or not facts.sites is Dictionary or not facts.buildings is Dictionary or not facts.defaults is Dictionary: return failure("Invalid discovery profile.")
	if not registry.point_query(Geo.DOMAIN,{"op":"check-initial","packages":facts.defaults}).ok: return failure("A starting location or originating package is missing.")
	var notes := {}
	for mark: Dictionary in knowledge.map_records: notes[mark.site.local] = mark.rule
	for key: String in facts.sites:
		var row: Variant = facts.sites[key]
		if not Catalog.keys(row,["identity","grants"]) or not row.identity is Dictionary or not row.grants is Dictionary or row.grants.is_empty(): return failure("Expected site contributions.")
		var read := _location(registry,key)
		if not read.ok or read.record.identity != row.identity: return failure("Missing stable discovery identity "+key)
		var d: Dictionary = read.record.value.data
		for source: String in row.grants:
			var grant: Variant = row.grants[source]
			if source == "entry":
				if not Catalog.keys(grant,["host","precision"]) or not Geo.valid_ref(grant.host) or grant.precision not in ["partial","exact"] or d.get("entry_reveal","exact") != grant.precision: return failure("Invalid settlement disclosure "+key)
				var area: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":grant.host,"site":key})
				if not area.ok or area.area.get("footprint",{}).get("hidden",true): return failure("Missing or restricted settlement "+key)
			elif source == "map":
				if not notes.has(key) or notes[key] != grant: return failure("Map disclosure lacks its matching note.")
				notes.erase(key)
			elif not source.begins_with("source/") or not _valid_source(d.get("disclosures",{}).get(source.trim_prefix("source/"),{}),grant): return failure("Unknown or incompatible location disclosure "+source)
	if not notes.is_empty(): return failure("Notebook entry lacks an authorized grant.")
	for id: String in facts.buildings:
		var row: Variant = facts.buildings[id]
		if not Catalog.keys(row,["key","identity","layout","host","name","grants"]) or not row.key is Array or JSON.stringify(row.key) != id or not Geo.valid_ref(row.host) or not row.name is String or row.name.length() > 256 or not row.grants is Dictionary or row.grants.is_empty(): return failure("Invalid building discovery.")
		var binding := _binding(registry,row.host,row.key)
		if not binding.ok or binding.identity != row.identity or binding.layout != row.layout: return failure("Required building binding changed for "+id)
		for source: String in row.grants:
			if source in ["inspect","enter"]:
				if not binding.policy[source] or row.grants[source] != true: return failure("Unauthorized building trigger "+source)
			elif not source.begins_with("source/") or not _valid_source(binding.policy.get("disclosures",{}).get(source.trim_prefix("source/"),{}),row.grants[source]): return failure("Unknown or incompatible building disclosure "+source)
	return {"ok":true}

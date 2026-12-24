extends RefCounted
## Character knowledge, independent of live geometry and UI. Recency is one
## current ordering; each map retains only its latest committed visit identity.
const VERSION = "automap-native-v1"
const D = preload("res://scripts/magic/definitions.gd")
const C = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var _active_key := ""
var state := {"schema":VERSION,"scopes":2,"character":"","active":{},"maps":{},"recency":[],"serial":0}:
	set(value):
		state = value
		_active_key = address(state.active) if not state.active.is_empty() else ""

## A nonempty interior is a stable placed instance, never a generic template.
## The dungeon and every placed interior have independent segment namespaces.
static func address(context: Dictionary) -> String:
	return JSON.stringify([context.site,context.layout,context.get("interior","")])

func dungeon(site: String, layout: String) -> Dictionary:
	return state.maps.get(address({"site":site,"layout":layout}),{})

## Former v1 rows already include their actual layout. Qualify that exact
## pair once on hydration. Never infer mappings to another layout.
static func scoped(p: Dictionary) -> Dictionary:
	if p.has("scopes") or p.get("disabled",false): return p
	if not D.keys(p,["schema","character","active","maps","recency","serial"]) or not p.maps is Dictionary or not p.recency is Array: return {}
	var result := p.duplicate()
	result["scopes"] = 2
	result.maps = {}
	result.recency = []
	var keys := {}
	for site: String in p.maps:
		var m: Variant = p.maps[site]
		if not m is Dictionary or not m.get("layout") is String or m.has("site") or m.has("interior"): return {}
		var key := address({"site":site,"layout":m.layout})
		keys[site] = key
		result.maps[key] = m.merged({"site":site,"interior":""})
	for site: Variant in p.recency:
		if not keys.has(site): return {}
		result.recency.append(keys[site])
	return result

static func valid_context(context: Variant) -> bool:
	return context is Dictionary and context.size() == 3+int(context.has("interior")) and context.has_all(["site","layout","visit"]) and context.values().all(func(v): return v is String and not v.is_empty()) and address(context).length() <= 1024
static func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"automap_unavailable","reason":reason}
static func valid_text(text: String, limit: int) -> bool:
	if text.strip_edges().is_empty() or text.length() > limit: return false
	for i in text.length():
		if text.unicode_at(i) < 32 and text.unicode_at(i) != 10: return false
	return true
func visit(character: String, context: Dictionary, policy: Dictionary) -> Dictionary:
	if character.is_empty() or not valid_context(context): return fail("Committed typed local visit required.")
	if not state.character.is_empty() and state.character != character: return fail("Map knowledge belongs to another character.")
	state.character = character
	if state.active == context: return {"ok":true}
	depart(policy)
	_active_key = address(context)
	if not state.maps.has(_active_key):
		state.maps[_active_key] = {"site":context.site,"layout":context.layout,"interior":context.get("interior",""),"visit":"","discovery":{},"highlights":{},"notes":{},"routes":{},"entrance":{}}
	var m := current()
	if m.visit != context.visit:
		if not policy.discovery_carryover: m.discovery.clear(); m.routes.clear()
		# A remembered highlight cannot outlive the segment it refers to.
		if not policy.discovery_carryover or not policy.highlight_carryover: m.highlights.clear()
		m.visit = context.visit
		m.entrance = {}
	if m.interior.is_empty():
		state.recency.erase(_active_key)
		state.recency.append(_active_key)
	state.active = context.duplicate(true)
	trim(policy)
	return {"ok":true}
func trim(policy: Dictionary) -> void:
	if policy.unlimited: return
	while state.recency.size() > int(policy.cap):
		var site: String = state.recency.pop_front(); var m: Dictionary = state.maps[site]
		m.discovery.clear(); m.highlights.clear(); m.routes.clear(); m.entrance.clear()
		m.visit = ""
		if m.notes.is_empty(): state.maps.erase(site)
func current() -> Dictionary: return state.maps.get(_active_key,{})
func depart(policy: Dictionary) -> void:
	var m := current()
	if not m.is_empty():
		if not policy.highlight_carryover: m.highlights.clear()
		m.entrance.clear()
	state.active = {}
	_active_key = ""
func reconcile(index: RefCounted) -> void:
	var m = current()
	if m.is_empty(): return
	for id: String in m.discovery.keys():
		if not index.segments.has(id) or index.segments[id].compatibility != m.discovery[id]: m.discovery.erase(id); m.highlights.erase(id)
	# Notes intentionally keep unresolved text/anchors. Pins resolve separately.
func discover(id: String, compatibility: String) -> bool:
	var m = current()
	if m.is_empty() or (m.discovery.get(id) == compatibility and m.highlights.has(id)): return false
	m.discovery[id] = compatibility; m.highlights[id] = true; return true
func disclosed(id: String, compatibility: String) -> bool: return current().get("discovery",{}).get(id,"") == compatibility
func note(segment: String, compatibility: String, anchor: Vector3, text: String, limit: int, id = "") -> Dictionary:
	if not disclosed(segment,compatibility) or not anchor.is_finite(): return fail("A currently disclosed compatible note anchor is required.")
	if not valid_text(text,limit): return fail("Enter 1–%d characters without control codes." % limit)
	var m = current()
	if not id.is_empty() and not m.notes.has(id): return fail("The selected note is stale.")
	if id.is_empty():
		if state.serial >= 9007199254740990: return fail("Note identity exhausted.")
		state.serial += 1; id = "map-note-"+str(int(state.serial))
	m.notes[id] = {"id":id,"segment":segment,"compatibility":compatibility,"anchor":C.vector(anchor),"text":text}
	return {"ok":true,"id":id}
func remove(id: String) -> Dictionary:
	var m = current()
	if m.is_empty() or not m.notes.has(id): return fail("The selected note is stale.")
	m.notes.erase(id); return {"ok":true}
## Only committed authored routes qualify. Attempts, Recall and matching
## coordinates alone cannot teach the player a connection.
static func _digest(value: Variant) -> bool:
	return value is String and value.length() == 64 and value.to_lower() == value and value.is_valid_hex_number(false) and value[0] not in ["+","-"]

static func binding(value: Dictionary) -> bool:
	return value.segment is String and value.segment.begins_with("segment-") and _digest(value.segment.substr(8)) and _digest(value.compatibility) and C.finite_vector(value.anchor,8192)

func learned_route(outcome: Dictionary) -> Dictionary:
	if state.active.is_empty() or state.active.has("interior"): return fail("Active dungeon required.")
	if not D.keys(outcome,["status","authored_route","route_compatibility","visit","source","destination"]) or outcome.status != "committed" or not D.IDs.valid_id(outcome.authored_route) or not _digest(outcome.route_compatibility) or outcome.visit != state.active.get("visit"): return fail("Successful compatible authored directed-route outcome required.")
	for endpoint in [outcome.source,outcome.destination]:
		if not D.keys(endpoint,["segment","compatibility","anchor"]) or not binding(endpoint): return fail("Compatible typed route endpoints required.")
	var key: String = outcome.authored_route+":"+outcome.source.segment+":"+outcome.destination.segment
	# A moving support or a different disclosed face can rebind an endpoint.
	# Replace that old projection of this portal, preserving other portals.
	var routes: Dictionary = current().routes
	for previous: String in routes.keys():
		if previous != key and routes[previous].authored_route == outcome.authored_route:
			routes.erase(previous)
	# The traversal envelope is finished. Retain the learned gameplay fact only.
	routes[key] = {"authored_route":outcome.authored_route,"route_compatibility":outcome.route_compatibility,"source":outcome.source.duplicate(true),"destination":outcome.destination.duplicate(true)}; return {"ok":true}
func routes(bindings: Dictionary = {}) -> Array:
	var result = []
	for route: Dictionary in current().get("routes",{}).values():
		if bindings.get(route.authored_route) == route.route_compatibility and disclosed(route.source.segment,route.source.compatibility) and disclosed(route.destination.segment,route.destination.compatibility): result.append(route.duplicate(true))
	return result
func validate(p: Dictionary) -> Dictionary:
	if not Plain.plain(p): return fail("Plain automap state required.")
	p = scoped(p)
	if not D.keys(p,["schema","scopes","character","active","maps","recency","serial"]) or p.schema != VERSION or p.scopes != 2 or not D.IDs.valid_id(p.character) or not D.N.integer(p.serial,0,9007199254740990) or not p.maps is Dictionary or not p.recency is Array or (p.active != {} and not valid_context(p.active)): return fail("Complete current native automap state required.")
	var seen = {}; var note_ids = {}
	for site in p.recency:
		if not site is String or not p.maps.has(site) or seen.has(site): return fail("Unique remembered-map ordering required.")
		seen[site] = true
	for site: String in p.maps:
		var m: Variant = p.maps[site]
		if not D.keys(m,["site","interior","layout","visit","discovery","highlights","notes","routes","entrance"]) or not m.site is String or m.site.is_empty() or not m.interior is String or not m.layout is String or m.layout.is_empty() or not m.visit is String or site.length() > 1024 or site != address(m): return fail("Stable local knowledge scope required.")
		if m.interior.is_empty():
			if seen.has(site) == m.visit.is_empty(): return fail("Invalid dungeon recency.")
		elif seen.has(site) or m.visit.is_empty(): return fail("Interior cannot occupy dungeon recency.")
		if not m.entrance is Dictionary: return fail("Typed arrival cue required.")
		if not m.entrance.is_empty() and (not D.keys(m.entrance,["segment","compatibility","anchor"]) or not binding(m.entrance)): return fail("Invalid compatible actual arrival cue.")
		for field in ["discovery","highlights","notes","routes"]:
			if not m[field] is Dictionary: return fail("Typed map knowledge required.")
		if m.visit.is_empty() and (not m.discovery.is_empty() or not m.highlights.is_empty() or not m.routes.is_empty() or not m.entrance.is_empty() or m.notes.is_empty()): return fail("Evicted map can retain notes only.")
		for id: String in m.discovery:
			if not id.begins_with("segment-") or not _digest(id.substr(8)) or not _digest(m.discovery[id]): return fail("Typed compatible map segment required.")
		for id: String in m.highlights:
			if not m.discovery.has(id) or m.highlights[id] != true: return fail("Visit highlighting must be disclosed.")
		for id: String in m.notes:
			var n: Variant = m.notes[id]
			if not D.keys(n,["id","segment","compatibility","anchor","text"]) or n.id != id or not id.begins_with("map-note-") or not id.trim_prefix("map-note-").is_valid_int() or int(id.trim_prefix("map-note-")) < 1 or int(id.trim_prefix("map-note-")) > p.serial or note_ids.has(id) or not binding(n) or not n.text is String or n.text.is_empty() or n.text.length() > 2000: return fail("Invalid stable native note/anchor/text.")
			note_ids[id] = true
			if id != "map-note-"+str(int(id.trim_prefix("map-note-"))): return fail("Canonical typed note identity required.")
			if not valid_text(n.text,2000): return fail("Invalid native note control text.")
		var directions := {}
		for key: String in m.routes:
			var route: Variant = m.routes[key]
			if not D.keys(route,["authored_route","route_compatibility","source","destination"]) or not D.IDs.valid_id(route.authored_route) or not _digest(route.route_compatibility) or not m.interior.is_empty() or directions.has(route.authored_route): return fail("Invalid compatible directed route knowledge.")
			directions[route.authored_route] = true
			for e in [route.source,route.destination]:
				if not D.keys(e,["segment","compatibility","anchor"]) or not binding(e): return fail("Invalid directed endpoint.")
			if key != route.authored_route+":"+route.source.segment+":"+route.destination.segment: return fail("Directed route identity changed.")
	if p.active.is_empty(): return {"ok":not p.maps.is_empty()}
	var active := address(p.active)
	if not p.maps.has(active) or p.maps[active].visit != p.active.visit: return fail("Active map must match its remembered visit.")
	if not p.active.has("interior") and (p.recency.is_empty() or p.recency.back() != active): return fail("Active dungeon/visit must join current remembered order.")
	return {"ok":true}


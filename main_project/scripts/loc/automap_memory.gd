extends RefCounted
## Character knowledge, independent of live geometry and UI. Recency is one
## current ordering; each map retains only its latest committed visit identity.
const VERSION = "automap-native-v1"
const D = preload("res://scripts/magic/definitions.gd")
const C = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var state = {"schema":VERSION,"character":"","active":{},"maps":{},"recency":[],"serial":0}
static func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"automap_unavailable","reason":reason}
static func valid_text(text: String, limit: int) -> bool:
	if text.strip_edges().is_empty() or text.length() > limit: return false
	for i in text.length():
		if text.unicode_at(i) < 32 and text.unicode_at(i) != 10: return false
	return true
func visit(character: String, context: Dictionary, policy: Dictionary) -> Dictionary:
	if character.is_empty() or not context.has_all(["site","layout","visit"]) or context.values().any(func(v): return not v is String or v.is_empty()): return fail("Committed typed dungeon visit required.")
	if not state.character.is_empty() and state.character != character: return fail("Map knowledge belongs to another character.")
	state.character = character
	var previous: Dictionary = current()
	if not previous.is_empty() and state.active.get("site") != context.site and not policy.highlight_carryover: previous.highlights.clear()
	var site: String = context.site
	if not state.maps.has(site): state.maps[site] = {"layout":context.layout,"visit":"","discovery":{},"highlights":{},"notes":{},"routes":{},"entrance":{}}
	var m: Dictionary = state.maps[site]
	if m.visit != context.visit:
		if not policy.discovery_carryover: m.discovery.clear(); m.routes.clear()
		if not policy.highlight_carryover: m.highlights.clear()
		m.visit = context.visit; m.layout = context.layout
		m.entrance = {}
		state.recency.erase(site); state.recency.append(site)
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
func current() -> Dictionary: return state.maps.get(state.active.get("site",""),{})
func depart(policy: Dictionary) -> void:
	var m := current()
	if not m.is_empty():
		if not policy.highlight_carryover: m.highlights.clear()
		m.entrance.clear()
	state.active = {}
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
	var value = text.strip_edges()
	if not valid_text(text,limit): return fail("Enter 1–%d characters without control codes." % limit)
	var m = current()
	if not id.is_empty() and not m.notes.has(id): return fail("The selected note is stale.")
	if id.is_empty():
		if state.serial >= 9007199254740990: return fail("Note identity exhausted.")
		state.serial += 1; id = "map-note-"+str(int(state.serial))
	m.notes[id] = {"id":id,"segment":segment,"compatibility":compatibility,"anchor":C.vector(anchor),"text":value}
	return {"ok":true,"id":id}
func remove(id: String) -> Dictionary:
	var m = current()
	if m.is_empty() or not m.notes.has(id): return fail("The selected note is stale.")
	m.notes.erase(id); return {"ok":true}
## Controlled suppliers qualify this seam; production awaits an actual committed
## directed authored-route provider. Attempts/Recall/endpoint coincidence do not.
func learned_route(outcome: Dictionary) -> Dictionary:
	if not D.keys(outcome,["status","authored_route","route_compatibility","visit","source","destination"]) or outcome.status != "committed" or not D.IDs.valid_id(outcome.authored_route) or not outcome.route_compatibility is String or outcome.route_compatibility.length() != 64 or outcome.visit != state.active.get("visit"): return fail("Successful compatible authored directed-route outcome required.")
	for endpoint in [outcome.source,outcome.destination]:
		if not D.keys(endpoint,["segment","compatibility","anchor"]) or not C.finite_vector(endpoint.anchor): return fail("Compatible typed route endpoints required.")
	var key: String = outcome.authored_route+":"+outcome.source.segment+":"+outcome.destination.segment
	# The traversal envelope is finished. Retain the learned gameplay fact only.
	current().routes[key] = {"authored_route":outcome.authored_route,"route_compatibility":outcome.route_compatibility,"source":outcome.source.duplicate(true),"destination":outcome.destination.duplicate(true)}; return {"ok":true}
func routes(bindings: Dictionary = {}) -> Array:
	var result = []
	for route: Dictionary in current().get("routes",{}).values():
		if bindings.get(route.authored_route) == route.route_compatibility and disclosed(route.source.segment,route.source.compatibility) and disclosed(route.destination.segment,route.destination.compatibility): result.append(route.duplicate(true))
	return result
func validate(p: Dictionary) -> Dictionary:
	if not Plain.plain(p) or not D.keys(p,["schema","character","active","maps","recency","serial"]) or p.schema != VERSION or not D.IDs.valid_id(p.character) or not D.N.integer(p.serial,0,9007199254740990) or not p.maps is Dictionary or not p.recency is Array or (p.active != {} and not D.keys(p.active,["site","layout","visit"])): return fail("Complete current native automap state required.")
	var seen = {}; var note_ids = {}
	for site in p.recency:
		if not site is String or not p.maps.has(site) or seen.has(site): return fail("Unique remembered-map ordering required.")
		seen[site] = true
	for site: String in p.maps:
		var m: Variant = p.maps[site]
		if site.is_empty() or not D.keys(m,["layout","visit","discovery","highlights","notes","routes","entrance"]) or not m.layout is String or m.layout.is_empty() or not m.visit is String or (seen.has(site) and m.visit.is_empty()) or (not seen.has(site) and not m.visit.is_empty()): return fail("Stable dungeon knowledge scope required.")
		if not m.entrance is Dictionary: return fail("Typed arrival cue required.")
		if not m.entrance.is_empty() and (not D.keys(m.entrance,["segment","compatibility","anchor"]) or not m.entrance.segment is String or not m.entrance.compatibility is String or m.entrance.compatibility.length() != 64 or not C.finite_vector(m.entrance.anchor,8192)): return fail("Invalid compatible actual arrival cue.")
		for field in ["discovery","highlights","notes","routes"]:
			if not m[field] is Dictionary: return fail("Typed map knowledge required.")
		if not seen.has(site) and (not m.discovery.is_empty() or not m.highlights.is_empty() or not m.routes.is_empty()): return fail("Evicted map cannot retain geometry or routes.")
		for id: String in m.discovery:
			if not id.begins_with("segment-") or id.length() != 72 or not m.discovery[id] is String or m.discovery[id].length() != 64: return fail("Typed compatible map segment required.")
		for id: String in m.highlights:
			if not m.discovery.has(id) or m.highlights[id] != true: return fail("Visit highlighting must be disclosed.")
		for id: String in m.notes:
			var n: Variant = m.notes[id]
			if not D.keys(n,["id","segment","compatibility","anchor","text"]) or n.id != id or not id.begins_with("map-note-") or not id.trim_prefix("map-note-").is_valid_int() or int(id.trim_prefix("map-note-")) < 1 or int(id.trim_prefix("map-note-")) > p.serial or note_ids.has(id) or not n.segment is String or not n.segment.begins_with("segment-") or not n.compatibility is String or n.compatibility.length() != 64 or not C.finite_vector(n.anchor,8192) or not n.text is String or n.text.is_empty() or n.text.length() > 2000: return fail("Invalid stable native note/anchor/text.")
			note_ids[id] = true
			if id != "map-note-"+str(int(id.trim_prefix("map-note-"))): return fail("Canonical typed note identity required.")
			if not valid_text(n.text,2000): return fail("Invalid native note control text.")
		for key: String in m.routes:
			var route: Variant = m.routes[key]
			if not D.keys(route,["authored_route","route_compatibility","source","destination"]) or not D.IDs.valid_id(route.authored_route) or not route.route_compatibility is String or route.route_compatibility.length() != 64: return fail("Invalid compatible directed route knowledge.")
			for e in [route.source,route.destination]:
				if not D.keys(e,["segment","compatibility","anchor"]) or not e.segment is String or not e.compatibility is String or e.compatibility.length() != 64 or not C.finite_vector(e.anchor): return fail("Invalid directed endpoint.")
			if key != route.authored_route+":"+route.source.segment+":"+route.destination.segment: return fail("Directed route identity changed.")
	if p.active.is_empty(): return {"ok":not p.recency.is_empty()}
	if not p.maps.has(p.active.site) or p.maps[p.active.site].layout != p.active.layout or p.maps[p.active.site].visit != p.active.visit or p.recency.is_empty() or p.recency.back() != p.active.site: return fail("Active dungeon/visit must join current remembered order.")
	return {"ok":true}


extends RefCounted
## One effective clock and power, with individually removable live owners.
## Extension consumes oldest first. Refresh clocks run in parallel.
const Scale = preload("res://scripts/time/calendar_clock.gd")
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")

# Used powers and learned casts can share a spell (even a language timer).
# Retain the physical source only for the life of each player contribution.
static func mark_source(dest: Dictionary, payload: Dictionary) -> void:
	var source: Dictionary = payload.selection.get("source",{})
	if source.get("kind") == "item": dest["used"] = source.id.number
	elif source.get("kind") in ["learned","condition"]: dest["used"] = ""

static func part(r: Dictionary, bundle: String, level: int, source: String, spell: String, endpoint: int, fraction: int, serial: int) -> Dictionary:
	return {"id":"portion-"+Hash.digest_plain([r.id,bundle,source,serial]),"serial":serial,"bundle":bundle,"level":level,
		"source":source,"spell":spell,"end":endpoint,"fraction":fraction}

static func matching(r: Dictionary, bundle: String, source: String) -> Dictionary:
	for i in range(r.portions.size()-1,-1,-1):
		var p: Dictionary = r.portions[i]
		if p.bundle == bundle and p.source == source: return p
		if r.model.stacking == "extend": break
	return {}

static func add(r: Dictionary, payload: Dictionary, source: String, endpoint: int, fraction: int, serial: int) -> void:
	if not r.has("portions"):
		r["portions"] = [part(r,r.origin.bundle,r.origin.level,r.source,r.spell,r.expires_ms,r.expires_fraction,r.order)]
		# Only the share may retain this item link after a merge. Removing
		# the share must also release the link and its inventory dependency.
		if r.origin.has("used"):
			r.portions[0]["used"] = r.origin.used
			r.origin.erase("used")
	# Later samples of the same field share a Dispel owner. Adjacent
	# extension windows coalesce. Nonadjacent ones must preserve FIFO.
	var tail := matching(r,payload.cast,source)
	if not tail.is_empty():
		if earlier(tail.end,tail.fraction,endpoint,fraction):
			tail.end = endpoint
			tail.fraction = fraction
		return
	r.portions.append(part(r,payload.cast,payload.power.level,source,payload.selection.spell,endpoint,fraction,serial))
	mark_source(r.portions.back(),payload)

static func earlier(ms: int, fraction: int, other: int, sub: int) -> bool:
	return ms < other or (ms == other and fraction < sub)

static func due(r: Dictionary) -> int:
	var first := int(r.expires_ms)+(1 if int(r.expires_fraction) else 0)
	if r.has("portions"):
		for p: Dictionary in r.portions:
			first = mini(first,int(p.end)+(1 if int(p.fraction) else 0))
	return first

static func remove(r: Dictionary, ids: Array, now: int, fraction: int) -> bool:
	var fifo: bool = r.model.stacking == "extend"
	var last := now
	var sub := fraction
	var shift := 0
	var remainder := 0
	var kept := []
	var end := now
	var tail := fraction
	for p: Dictionary in r.portions:
		var old := int(p.end)
		var frac := int(p.fraction)
		if not earlier(now,fraction,old,frac): continue
		if p.id in ids:
			if fifo:
				shift += old-last
				remainder += frac-sub
				if remainder < 0:
					shift -= 1
					remainder += Scale.FRACTION_SCALE
				elif remainder >= Scale.FRACTION_SCALE:
					shift += 1
					remainder -= Scale.FRACTION_SCALE
		else:
			p.end = old-shift-(1 if frac < remainder else 0)
			p.fraction = (frac-remainder+Scale.FRACTION_SCALE)%Scale.FRACTION_SCALE
			if earlier(end,tail,p.end,p.fraction):
				end = p.end
				tail = p.fraction
			kept.append(p)
		last = old
		sub = frac
	if kept.is_empty(): return false
	r.portions = kept
	r.origin.bundle = kept[0].bundle
	r.expires_ms = end
	r.expires_fraction = tail
	if r.has("periodic"): r.periodic.cast = r.origin.bundle
	return true

static func valid(r: Dictionary, ids: Dictionary, time_valid: Callable, serial: int) -> bool:
	if r.origin.kind == "equipment" or r.model.stacking not in ["extend","refresh"] or not r.portions is Array or r.portions.is_empty() or r.portions.size() > 128: return false
	var previous := 0
	var end := 0
	var tail := 0
	for p in r.portions:
		var fields := ["id","bundle","level","source","spell","end","fraction","serial"]
		if p is Dictionary and p.has("used"):
			if r.origin.kind != "spell" or not p.used is String: return false
			fields.append("used")
		if not D.keys(p,fields) or not D.IDs.valid_id(p.bundle) or not D.IDs.valid_id(p.spell) or not D.N.integer(p.level,1,1000000) or not time_valid.call(p.end) or not D.N.integer(p.fraction,0,Scale.FRACTION_SCALE-1): return false
		if not D.N.integer(p.serial,maxi(previous+1,int(r.order)),serial): return false
		previous = int(p.serial)
		if not p.id is String or not p.source is String or p.source.length() != 64 or not p.source.is_valid_hex_number() or ids.has(p.id) or p.id != "portion-"+Hash.digest_plain([r.id,p.bundle,p.source,int(p.serial)]): return false
		if r.model.action != "comprehend-languages" and (p.source != r.source or p.spell != r.spell or p.level != r.origin.level): return false
		if p.bundle.begins_with("dose-") != (r.origin.kind == "potion"): return false
		if r.origin.kind == "potion" and (p.bundle.length() != 69 or not p.bundle.substr(5).is_valid_hex_number()): return false
		ids[p.id] = true
		if earlier(end,tail,int(p.end),p.fraction):
			end = int(p.end)
			tail = int(p.fraction)
		elif r.model.stacking == "extend": return false
	return r.origin.bundle == r.portions[0].bundle and end == int(r.expires_ms) and tail == int(r.expires_fraction)

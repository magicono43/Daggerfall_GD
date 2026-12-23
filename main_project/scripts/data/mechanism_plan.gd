extends RefCounted
## Pure, layout-local derivation. Native preflight supplies independently
## decoded locked records. No scene state or service handles survive here.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Actions = preload("res://scripts/data/mechanism_actions.gd")

const DIRECT := [2,6,7,8,9]

static func invalid(key: String, reason: String) -> Dictionary:
	return {"ok":false,"key":key,"reason":reason+" "+key}

static func build(entries: Array, layout: String) -> Dictionary:
	var nodes := {}
	var incoming := {}
	var policy := ""
	var supports := {}
	var groups := {}
	var membership := {}
	var paths := {}
	var indices := {}
	var direction_sets := {}
	var contacts := {}
	for entry: Dictionary in entries:
		if entry.key.is_empty() or nodes.has(entry.key): return invalid(entry.key,"Distinct mechanism key required.")
		nodes[entry.key] = entry
		if not entry.link.is_empty(): incoming[entry.link] = incoming.get(entry.link,0)+1
		if entry.has("motion"):
			if policy.is_empty(): policy = entry.motion.policy
			if policy != entry.motion.policy: return invalid(entry.key,"Mixed source collision policies.")
			supports[entry.key] = "support-"+Hash.digest([layout,entry.key])
	var keys := nodes.keys()
	keys.sort()
	for key: String in keys:
		var path := []
		var at := key
		var travel := {}
		var delay := 0.0
		var direction_set := key
		while not at.is_empty():
			if not nodes.has(at) or at in path or path.size() >= 64: return invalid(at,"Missing required mechanism link or unsupported cycle.")
			if incoming.get(at,0) > 1 or int(nodes[at].get("trigger",0)) in DIRECT: direction_set = at
			if not direction_sets.has(key): direction_sets[key] = {}
			direction_sets[key][at] = direction_set
			path.append(at)
			var m: Dictionary = nodes[at].get("motion",{})
			if m.get("family") == "translation":
				var phase := {"amount":m.amount,"duration":m.duration,"axis":m.axis,"delay":delay}
				if not travel.is_empty() and travel != phase: return invalid(at,"Incoherent translation or dispatch phase.")
				travel = phase
			if m.get("link_timing") == "completion": delay += float(m.duration)
			at = nodes[at].link
		paths[key] = path
		if not supports.has(key): continue
		indices[key] = indices.size()
		# Only a synchronous, exclusive, linked-only translation can be a
		# rigid follower. A control or independently callable peer stays solid.
		var drive := key
		for peer: String in path.slice(1):
			if nodes[drive].motion.family != "translation" or nodes[drive].motion.link_timing != "activation" or nodes[peer].get("motion",{}).get("family") != "translation" or nodes[peer].trigger != 0 or incoming[peer] != 1: break
			drive = peer
		if not groups.has(drive): groups[drive] = []
		groups[drive].append(key)
		membership[key] = drive
	for component: Array in groups.values():
		for key: String in component:
			contacts[key] = component.duplicate()
			contacts[key].erase(key)
	return {"ok":true,"nodes":nodes,"paths":paths,"directions":direction_sets,"policy":policy,"indices":indices,"supports":supports,"groups":groups,"membership":membership,"contacts":contacts}

static func binding_reason(spec: Dictionary, record: Dictionary, target: String, resource: Dictionary) -> String:
	if spec.has("program_source"):
		if Hash.digest(record) != spec.program_source or target != spec.program_link: return "Required program source changed."
		if spec.has("motion"): return Actions.binding_reason(spec,{"record":record,"geometry_provenance":resource})
		return ""
	if record.get("model_id") != spec.model or record.get("action",{}).get("kind") != spec.action or record.get("trigger_starting_lock") != spec.trigger or target != spec.link: return "Required secret source binding changed."
	if spec.get("door_action",false):
		return "" if record.get("door_metadata",{}).get("candidate",false) and spec.action in [16,17,18,20] else "Expected linked ordinary door."
	if spec.has("motion"): return Actions.binding_reason(spec,{"record":record,"geometry_provenance":resource})
	if int(spec.action) not in [8,30] or (int(spec.action) == 8 and int(record.action.axis) != 4): return "Unsupported selected action."
	return ""

static func fingerprint(registry: RefCounted, identity: Dictionary, record: Dictionary, resource: Dictionary, override: Dictionary, secret: Dictionary, profile: Dictionary, layout_id: Dictionary, profile_id: Dictionary, initial: Transform3D) -> String:
	var effective := profile
	if profile.get("panel_enemy_obstruction") == "inherit":
		effective = profile.duplicate()
		effective.erase("panel_enemy_obstruction")
	var parts := [identity,record,resource,override,secret,effective,layout_id,profile_id]
	if secret.has("motion"): parts.append(Actions.compatibility(registry,secret.motion,initial))
	return Hash.digest(parts)

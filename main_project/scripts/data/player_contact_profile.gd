extends RefCounted
## Nested DATA schema: publication/precedence remain player-attacks-v2's owner.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const VERSION := "player-contact-v1"
const PROFILE_FIELDS := ["reach","geometry","aim","cap","eligibility","blocking","wall_stop","samples","provenance"]
const ROUND_FIELDS := PROFILE_FIELDS + ["radius"]
const ELLIPTICAL_FIELDS := PROFILE_FIELDS + ["horizontal_radius","vertical_radius"]

static func validate(v: Variant, directions: Array, frames: int, marker: int) -> String:
	if not E.keys(v,["schema","default","profiles","mappings"]) or v.schema != VERSION or not E.IDs.valid_id(v.default) or not v.profiles is Dictionary or v.profiles.is_empty() or v.profiles.size() > 256 or not v.profiles.has(v.default) or not v.mappings is Dictionary or v.mappings.size() > 256: return "Complete bounded contact profiles required."
	for id in v.profiles:
		var p: Variant = v.profiles[id]
		if not E.IDs.valid_id(id) or not p is Dictionary: return "Complete contact geometry required."
		# Legacy v1 profiles remain circular. Never silently ignore an authored axis.
		if p.has("radius"):
			if not E.keys(p,ROUND_FIELDS) or not E.number(p.radius,0.001,5): return "Circular contact requires only radius in 0.001..5 m."
		else:
			if not E.keys(p,ELLIPTICAL_FIELDS): return "Contact requires radius or both horizontal_radius and vertical_radius."
			for axis in ["horizontal_radius","vertical_radius"]:
				if not E.number(p[axis],0.001,5): return "Contact %s must be in 0.001..5 m." % axis
		if not E.number(p.reach,0.01,20) or p.geometry not in ["forward-volume","discrete-sweep"] or p.aim not in ["camera-forward","cursor"] or not E.N.integer(p.cap,0,65536) or not p.eligibility is Array or p.eligibility.is_empty() or p.eligibility.size() > 2 or typeof(p.wall_stop) != TYPE_BOOL or not p.provenance is Dictionary or p.provenance.is_empty(): return "Unsupported contact policy."
		var seen := {}
		for category in p.eligibility:
			if category not in ["enemy","civilian"] or seen.has(category): return "Distinct supported cleave eligibility required."
			seen[category] = true
		if not E.keys(p.blocking,["solid","closed","open","moving"]): return "Explicit solid/ordinary-door blocking required."
		for key in p.blocking:
			if typeof(p.blocking[key]) != TYPE_BOOL: return "Boolean blocking required."
		# Solid walls cannot be made transparent by this v1 schema.
		if not p.blocking.solid: return "Solid wall bypass is unsupported."
		if not p.samples is Array or p.samples.is_empty() or p.samples.size() > 64: return "Bounded explicit sweep schedule required."
		var previous := -marker-1
		var has_commit := false
		for s in p.samples:
			if not E.keys(s,["frame","yaw","pitch"]) or not E.N.integer(s.frame,-marker,frames-marker-1) or s.frame < previous or not E.number(s.yaw,-89,89) or not E.number(s.pitch,-89,89): return "Ordered finite captured-frame sweep samples required."
			if s.frame < 0 and not p.wall_stop: return "Precommit samples are wall-stop probes only."
			previous = s.frame
			has_commit = has_commit or s.frame == 0
		if not has_commit: return "One commitment sample required."
		if p.geometry == "forward-volume" and (p.samples.size() != 1 or p.samples[0].frame != 0 or p.samples[0].yaw != 0 or p.samples[0].pitch != 0 or p.wall_stop): return "Forward volume uses one commitment sample; choose discrete-sweep for wall stops."
	for source in v.mappings:
		if not E.IDs.valid_id(source) or not v.mappings[source] is Dictionary or v.mappings[source].is_empty(): return "Explicit weapon/direction contact mapping required."
		for direction in v.mappings[source]:
			if direction != "*" and direction not in directions: return "Unknown mapped direction."
			if not v.mappings[source][direction] is String or not v.profiles.has(v.mappings[source][direction]): return "Unknown mapped contact profile."
	return ""

static func select(v: Dictionary, source: String, direction: String) -> Dictionary:
	var mapping: Dictionary = v.mappings.get(source,{})
	var id: String = mapping.get(direction,mapping.get("*",v.default))
	return {"id":id,"value":v.profiles[id].duplicate(true)}

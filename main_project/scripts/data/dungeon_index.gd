extends RefCounted
## Per-publication lazy join. A site owns the dungeon. Its RMBs live on the
## host's continuous terrain. Never enumerate the atlas to make a door target.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Id = preload("res://scripts/mod/package_library.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Sites = preload("res://scripts/data/classic_locations.gd")
const SETTINGS := ["doors","treasure","outside_distance","profiles","fixed","sites","provenance"]
const CATALOGS := ["npc.archetypes","item.loot","loc.mechanisms"]
var _registry: WeakRef
var _host: Dictionary
var _rules: Dictionary
var _cache := {}

func _init(registry: RefCounted, host: Dictionary, rules: Dictionary) -> void:
	_registry = weakref(registry)
	_host = host
	_rules = rules

static func patch(base: Dictionary, delta: Dictionary) -> Dictionary:
	var rules := base.merged(delta,true)
	if delta.get("rotation_contacts") is Dictionary:
		rules.rotation_contacts = base.get("rotation_contacts",{}).merged(delta.rotation_contacts,true)
	for key in ["profiles","fixed","sites"]:
		if not delta.get(key) is Dictionary: continue
		rules[key] = base[key].merged(delta[key],true)
		if key == "sites":
			for id: String in delta.sites:
				if base.sites.has(id) and delta.sites[id] is Dictionary:
					rules.sites[id] = base.sites[id].merged(delta.sites[id],true)
					if delta.sites[id].get("actions") is Dictionary:
						var existing: Dictionary = base.sites[id].get("actions",{})
						var merged := existing.duplicate()
						for occurrence: String in delta.sites[id].actions:
							var edit: Variant = delta.sites[id].actions[occurrence]
							merged[occurrence] = existing.get(occurrence,{}).merged(edit,true) if edit is Dictionary else edit
						rules.sites[id].actions = merged
	return rules

static func reason(v: Variant) -> String:
	if not v is Dictionary or v.size() != SETTINGS.size()+int(v.has("rotation_contacts")) or not v.has_all(SETTINGS) or not v.provenance is String or v.provenance.is_empty():
		return "Complete dungeon defaults and provenance required."
	var contact_error := _rotation_reason(v.get("rotation_contacts",{}))
	if not contact_error.is_empty(): return contact_error
	for key in ["profiles","fixed"]:
		if not v[key] is Dictionary: return "Expected dungeon actor mappings."
		for id: String in v[key]:
			if not id.is_valid_int() or str(int(id)) != id or int(id) < 0 or int(id) > 255 or not Id.valid_id(v[key][id]):
				return "Original numeric dungeon type or mobile ID and stable definition required."
	for i in 19:
		if not v.profiles.has(str(i)): return "Missing classic encounter table."
	if not v.sites is Dictionary: return "Expected site overrides."
	for site: String in v.sites:
		if not Geo.valid_ref(site) or not site.begins_with("packs/classic#place-") or not v.sites[site] is Dictionary:
			return "Expected classic dungeon site override."
		for field: String in v.sites[site]:
			if field not in ["doors","treasure","outside_distance","profile","actions"]: return "Unsupported site override."
		if v.sites[site].has("actions"):
			var issue := preload("res://scripts/data/dungeon_program.gd").patch_reason(v.sites[site].actions)
			if not issue.is_empty(): return issue
	for settings: Dictionary in [v]+v.sites.values():
		for key in ["doors","treasure","profile"]:
			if settings.has(key) and not Id.valid_id(settings[key]): return "Expected stable dungeon profile."
		var distance: Variant = settings.get("outside_distance",1.5)
		if typeof(distance) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(distance) or distance < 0.5 or distance > 4:
			return "Outside landing needs half to four metres clearance."
	return ""

static func _rotation_reason(blocks: Variant) -> String:
	const Mechanisms = preload("res://scripts/data/mechanisms.gd")
	if not blocks is Dictionary: return "Expected rotation contacts by block."
	for block: String in blocks:
		var groups: Variant = blocks[block]
		if not Geo.valid_ref(block) or not groups is Array or groups.size() > 256: return "Expected a block and bounded rotation contacts."
		var seen := {}
		for g: Variant in groups:
			if not g is Dictionary or g.size() != 2 or not g.has("source") or not g.get("peers") is Array or g.peers.is_empty() or g.peers.size() > 16:
				return "Expected a guarded source and one to sixteen fixed contacts."
			var issue := Mechanisms.contact_reason("",[g.source]+g.peers)
			if not issue.is_empty(): return issue
			for item: Dictionary in [g.source]+g.peers:
				if not Id.valid_id(item.key): return "Expected a block-local record ID."
			if seen.has(g.source.key): return "Repeated source rotation."
			seen[g.source.key] = true
	return ""

static func targets(v: Dictionary, domain: String) -> Dictionary:
	var result := {}
	var path := "profiles#" if domain == "loc.mechanisms" else "catalog#"
	if domain == "npc.archetypes":
		for id: String in v.profiles.values(): result[path+id] = "population"
		for id: String in v.fixed.values(): result[path+id] = "archetype"
	for rule: Dictionary in [v]+v.sites.values():
		if domain == "item.loot" and rule.has("treasure"): result[path+rule.treasure] = "profile"
		if domain == "loc.mechanisms" and rule.has("doors"): result[path+rule.doors] = "profile"
		if domain == "npc.archetypes" and rule.has("profile"): result[path+rule.profile] = "population"
	return result

func resolve(site: String) -> Dictionary:
	var empty := {"ok":true,"routes":[]}
	if not site.begins_with("packs/classic#place-") or site == _host.site: return empty
	if _cache.has(site): return _cache[site]
	var found: Dictionary = _registry.get_ref().point_query("layout.inputs",{"op":"dungeon-gates","site":site})
	if not found.ok: return found
	if found.gates.is_empty(): return empty
	var g: Dictionary = found.header
	var rules := {"doors":_rules.doors,"treasure":_rules.treasure,"outside_distance":_rules.outside_distance,
		"profile":_rules.profiles.get(str(int(g.dungeon)),""),"fixed":_rules.fixed,"underwater":_rules.profiles.get("19","")}
	rules.merge(_rules.sites.get(site,{}),true)
	if _rules.has("rotation_contacts"):
		var contacts := {}
		for p: Dictionary in found.dungeon.placements:
			if _rules.rotation_contacts.has(p.block): contacts[p.block] = _rules.rotation_contacts[p.block]
		if not contacts.is_empty(): rules.rotation_contacts = contacts
	if rules.profile.is_empty(): return {"ok":false,"reason":"Missing encounter profile for "+site}
	var result := {"ok":true,"routes":[],"rules":rules,"type":g.dungeon,"climate":g.climate,"seed":found.dungeon.location_id}
	var version := Hash.digest_plain(["rdb-visit-v1",_host.version,g.version,found.dungeon,rules])
	for gate: Dictionary in found.gates:
		var route := {"id":site+"/"+gate.doorway,"automatic_dungeon":true,"site":site,"dungeon":site,
			"home_site":_host.site,"home_doorway":_host.doorway,"exterior":_host.exterior,"fade":_host.fade,
			"blocked":_host.blocked,"retention":_host.retention,"doorway":gate.doorway,"arrival":gate.doorway,
			"entrance":gate,"exit":gate.exit,"outside_distance":rules.outside_distance,
			"pixel":g.pixel,"tile_origin":g.tile_origin,"site_region":g.region,
			"version":Hash.digest_plain([version,gate]),"provenance":{"source":_rules.provenance}}
		result.routes.append(route)
	return Sites.remember(_cache,site,result,8)

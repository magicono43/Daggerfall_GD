extends RefCounted
## Two-way bindings. DATA checks declared references and overlap before
## publication. LOC still has to qualify the effective plane, model and pose.
const Routes = preload("res://scripts/world/arrival_routes.gd")
const DOMAIN := Routes.DOMAIN
const VERSION := "dungeon-crossing-v1"
const LAYOUT := "layout.inputs"
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Door = preload("res://scripts/data/location_doorway_schema.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Registry = preload("res://scripts/data/definition_registry.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const ROOT := "res://content/scenarios"
var _ticket := -1
var _doors := {}
var _layouts := {}
const Areas = preload("res://scripts/data/exterior_areas.gd")
var _areas := Areas.new()
const Dungeons = preload("res://scripts/data/dungeon_index.gd")
var _dungeons: RefCounted
var _automatic: RefCounted
var _registry: WeakRef
var _bounds := []
const Travel = preload("res://scripts/data/travel_policy.gd")
var _travel := {}
var media: RefCounted
const Civilians = preload("res://scripts/data/civilian_policy.gd")
var _civilians := {}
const Talk = preload("res://scripts/data/talk_policy.gd")
var _talk := {}
const Placed = preload("res://scripts/data/placed_policy.gd")
var _placed := {}
const Names = preload("res://scripts/data/placed_name_compatibility.gd")
const Factions = preload("res://scripts/data/faction_quest_inputs.gd")
var _names := Names.new()

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,LAYOUT,Geo.DOMAIN,Factions.DOMAIN,"media.assets","readables.works"]+Dungeons.CATALOGS,
		"reference_projection":{"readables.works":"selected_values","media.assets":"selected_values",LAYOUT:"selected_values",Factions.DOMAIN:"selected_values",Geo.DOMAIN:"selected_values","npc.archetypes":"selected_values","item.loot":"selected_values","loc.mechanisms":"selected_values"},
		"operations":["add","replace","patch"],"required_resources":["packs/ph"],"capabilities":["data."+VERSION]}

func bundled_contributions() -> Array:
	var files := []
	_names = Names.new()
	for file: String in ["ph_crossing.json","settlements.json"]:
		files.append({"root":ROOT,"file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes(ROOT+"/"+file)})
		_names.remember(files.back().bytes)
	return files

func validate_resource_path(path: String) -> String:
	return "" if path.get_slice_count("/") == 2 and path.begins_with("packs/") and Door.stable_id(path.get_slice("/",1)) else "Use packs/<origin package ID>."

func validate_source_record(_id: String, _value: Dictionary, _fields: Dictionary, path: String, source: Dictionary, identity: Dictionary) -> Dictionary:
	if identity.package == source.provider and not str(source.provider).begins_with("@shipped/") and path != "packs/"+("loose" if source.provider == "@loose" else str(source.provider)):
		return {"ok":false,"reason":"Crossing additions use the originating package namespace."}
	return {"ok":true}

func validate_replace(previous: Dictionary, entries: Array) -> Dictionary:
	var ids := {}
	for entry: Variant in entries:
		if entry is Dictionary and entry.get("id") is String: ids[entry.id] = true
	if not ids.has_all(previous.get("records",{}).keys()): return {"ok":false,"reason":"Replacement must preserve existing crossing IDs."}
	return {"ok":true}

func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var value := previous.merged(fields,true)
	if fields.get("travel") is Dictionary:
		value.travel = Travel.merge(previous.get("travel",{}),fields.travel)
	if previous.has("building_rules") and fields.get("building_rules") is Dictionary:
		var base: Dictionary = previous.building_rules
		var delta: Dictionary = fields.building_rules
		var rules := base.merged(delta,true)
		for key in ["types","overrides"]:
			if delta.get(key) is Dictionary:
				rules[key] = base[key].merged(delta[key],true)
				for id: String in delta[key]:
					if base[key].has(id) and delta[key][id] is Dictionary:
						rules[key][id] = base[key][id].merged(delta[key][id],true)
		value.building_rules = rules
	if previous.has("dungeon_rules") and fields.get("dungeon_rules") is Dictionary:
		value.dungeon_rules = Dungeons.patch(previous.dungeon_rules,fields.dungeon_rules)
	var leaves: Array = fields.keys()
	if fields.get("talk") is Dictionary:
		value.talk = Talk.merge(previous.get("talk",{}),fields.talk,leaves)
	if fields.get("placed") is Dictionary:
		leaves.erase("placed")
		value.placed = Placed.patch(previous.get("placed",{}),fields.placed,leaves)
	if fields.get("civilians") is Dictionary:
		value.civilians = Civilians.merge(previous.get("civilians",{}),fields.civilians)
		leaves.erase("civilians")
		leaves.append_array(Civilians.fields(fields.civilians))
	if fields.get("travel") is Dictionary:
		leaves.erase("travel")
		for key: String in fields.travel:
			var prefix := "travel."+key
			if fields.travel[key] is Dictionary:
				for id: String in fields.travel[key]:
					var nested: Variant = fields.travel[key][id]
					if key=="weather" and nested is Dictionary:
						for season: String in nested: leaves.append(prefix+"."+id+"."+season)
					else: leaves.append(prefix+"."+id)
			else: leaves.append(prefix)
	return {"ok":true,"value":value,"field_paths":leaves}

static func _keys(value: Variant, fields: Array) -> bool:
	return value is Dictionary and value.size() == fields.size() and value.has_all(fields)

func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") == Areas.VERSION: return Areas.validate(v)
	if not v.get("classic_locations",false) is bool: return "Expected a classic location switch."
	if v.has("talk"):
		var invalid := Talk.validate(v.talk)
		if invalid!="": return invalid
	if v.has("civilians"):
		var error := Civilians.validate(v.civilians)
		if not error.is_empty(): return error
	if v.has("placed"):
		var problem := Placed.validate(v.placed)
		if not problem.is_empty(): return problem
	if v.has("travel"):
		var issue := Travel.validate(v.travel)
		if not issue.is_empty(): return issue
	if v.has("dungeon_rules"):
		var issue := Dungeons.reason(v.dungeon_rules)
		if not issue.is_empty(): return issue
	if v.has("building_rules") or v.get("classic_locations",false):
		var issue := preload("res://scripts/data/classic_building_policy.gd").validate(v.get("building_rules"))
		if not issue.is_empty(): return issue
	if not _keys(v,["schema","site","dungeon","exterior","doorway","arrival","tile_origin","exit","entrance","outside_offset","retention","fade","blocked","provenance"]+(["talk"] if v.has("talk") else [])+(["placed"] if v.has("placed") else [])+(["civilians"] if v.has("civilians") else [])+(["travel"] if v.has("travel") else [])+(["classic_locations"] if v.has("classic_locations") else [])+(["building_rules"] if v.has("building_rules") else [])+(["dungeon_rules"] if v.has("dungeon_rules") else [])) or v.schema != VERSION:
		return "Complete versioned crossing required."
	if not Geo.valid_ref(v.site) or not Geo.valid_ref(v.dungeon) or not Geo.valid_ref(v.exterior) or not Door.stable_id(v.doorway) or not Door.stable_id(v.arrival):
		return "Explicit site, layouts, doorway and return route required."
	if not v.tile_origin is Array or v.tile_origin.size() != 2 or not N.integer(v.tile_origin[0],0,127) or not N.integer(v.tile_origin[1],0,127):
		return "Southwest layout origin in classic tile units required."
	for door: Variant in [v.exit,v.entrance]:
		if not _keys(door,["placement","block","occurrence","record","plane","guard"]) or not Door.stable_id(door.placement) or not Geo.valid_ref(door.block) or not Door.stable_id(door.record) or not N.integer(door.plane,0,2147483647):
			return "A named static door requires its placed plane."
		if not door.occurrence is Dictionary or not Door.valid_pose(door.occurrence) or not Door.guard_reason(door.guard).is_empty(): return "Exact occurrence, model and source payload guards required."
		for digest: String in [door.guard.model_sha256,door.guard.payload_sha256]:
			if not digest.is_empty() and (digest != digest.to_lower() or not digest.is_valid_hex_number(false)): return "Expected lowercase SHA-256."
	if not Door.vector(v.outside_offset) or v.outside_offset[1] != 0: return "An explicit horizontal landing offset is required."
	var offset := Routes.Frame.vector(v.outside_offset)
	if not offset.is_finite() or offset.length() <= Routes.Frame.POSITION_TOLERANCE or offset.length() > 2.0: return "Landing must remain within two metres of its own entrance."
	if not _keys(v.retention,["keep_abandoned_drops"]) or not v.retention.keep_abandoned_drops is bool: return "Explicit ordinary dungeon drop retention required."
	if not _keys(v.fade,["first","exit","enter"]): return "Complete fade timing required."
	for duration: Variant in v.fade.values():
		if not (duration is float or duration is int) or not is_finite(float(duration)) or duration < 0 or duration > 10: return "Fade duration must be in 0..10 seconds."
	if not v.blocked is String or v.blocked.strip_edges().is_empty() or v.blocked.length() > 512 or not v.provenance is Dictionary or v.provenance.is_empty(): return "Required blocked text and provenance absent."
	return ""

static func _records(resources: Dictionary) -> Array:
	var result := []
	for key: String in resources:
		if key.begins_with(DOMAIN+":"): result.append_array(resources[key].records.values())
	return result

static func _value(resources: Dictionary, domain: String, ref_: String) -> Dictionary:
	return resources.get(domain+":"+ref_.get_slice("#",0),{}).get("records",{}).get(ref_.get_slice("#",1),{}).get("value",{})

func reference_targets(domain: String, resources: Dictionary) -> Array:
	var targets := {}
	for row: Dictionary in _records(resources):
		var v: Dictionary = row.value
		var recipes: Dictionary = v.get("building_rules",{}).get("recipes",{})
		if v.has("placed"):
			if domain=="readables.works":
				targets["catalog#"+v.placed.furniture.work] = true
			for f: Dictionary in v.placed.fixtures.values():
				if domain==LAYOUT: targets[f.room[1]] = true
				if domain=="readables.works" and f.role=="reading": targets["catalog#"+f.work] = true
			for slot: Dictionary in v.placed.slots.values():
				if domain==LAYOUT:
					targets[slot.room[1]] = true
					for room: Array in slot.get("service",{}).get("contexts",[]): targets[room[1]] = true
				for person: Dictionary in [slot]+slot.get("successors",{}).values():
					if domain=="media.assets" and person.get("art") is Dictionary:
						targets["exports/"+person.art.provider+"#"+person.art.key] = true
		for topic: Dictionary in v.get("talk",{}).get("topics",{}).values():
			if domain==Geo.DOMAIN and topic.has("region"): targets[topic.region] = true
			if domain==Factions.DOMAIN and topic.has("faction"): targets[topic.faction] = true
		if domain=="media.assets":
			for image: Dictionary in Travel.images(v.get("travel",{})).values():
				targets["exports/"+image.provider+"#"+image.key] = true
		if domain in ["media.assets","readables.works"]: continue
		if domain==Factions.DOMAIN:
			for id in recipes.get("temples",{}).values(): targets[Factions.BASE_PATH+"#faction-"+str(int(id))] = true
			continue
		if domain==Geo.DOMAIN:
			if v.has("placed"):
				for key: String in Placed.references(v.placed): targets[key] = true
			for key: String in Civilians.references(v.get("civilians",{})): targets[key] = true
			for key: String in Travel.references(v.get("travel",{})): targets[key] = true
			for group in ["palaces","rulers","cultures"]:
				for key: String in recipes.get(group,{}): targets[key] = true
		if domain==LAYOUT:
			for key: String in Travel.layout_references(v.get("travel",{})).values(): targets[key] = true
		if domain in Dungeons.CATALOGS:
			if v.has("dungeon_rules"):
				targets.merge(Dungeons.targets(v.dungeon_rules,domain))
			continue
		for site: String in v.get("dungeon_rules",{}).get("sites",{}): targets[site] = true
		if v.schema == Areas.VERSION:
			for ref_: String in Areas.references(v,domain): targets[ref_] = true
		elif domain == Geo.DOMAIN:
			targets[v.site] = true
			if v.get("classic_locations",false): targets[Geo.ref("extent")] = true
		else:
			for key: String in [v.dungeon,v.exterior,v.exit.block,v.entrance.block]: targets[key] = true
			for block: String in v.get("dungeon_rules",{}).get("rotation_contacts",{}): targets[block] = true
		if v.get("classic_locations",false):
			for key: String in v.building_rules.overrides:
				targets[Geo.ref(key.get_slice("/",0))] = true
	return targets.keys()

static func _start(layout: Dictionary, arrival: String) -> Dictionary:
	var declarations: Dictionary = layout.get("arrivals",{})
	for route: Dictionary in declarations.get("routes",[]):
		if route.id != arrival: continue
		for marker: Dictionary in declarations.landings:
			if marker.id == route.default and marker.purpose == "dungeon-start": return marker
	return {}

func nested_reference_targets(domain: String, resources: Dictionary) -> Array:
	var targets := {}
	if domain == LAYOUT:
		for row: Dictionary in _records(resources):
			var v: Dictionary = row.value
			if v.schema == Areas.VERSION:
				for block: String in Areas.blocks(resources,v,_value): targets[block] = true
				continue
			var marker := _start(_value(resources,LAYOUT,v.dungeon).get("data",{}),v.arrival)
			if not marker.is_empty(): targets[marker.guard.block] = true
	return targets.keys()

static func _issue(row: Dictionary, field: String, reason: String, target: String) -> Dictionary:
	# A subsequent patch to a different field cannot steal the diagnostic.
	var source: Dictionary = row.fields[field]
	var token: String = source.get("token","")
	return {"source":row.identity.local,"provider":source,"record":field,"reason":reason,"target":target,
		"referring":row.identity,"token":token,"omittable":not token.is_empty() and not str(source.provider).begins_with("@shipped/")}

static func _door_error(resources: Dictionary, layout: Dictionary, context: String, door: Dictionary) -> String:
	var placed := false
	for p: Dictionary in layout.get("placements",[]):
		if p.id == door.placement and p.block == door.block and p.context == context and N.equal_input(p.transform,door.occurrence): placed = true
	if not placed: return "Required placed block, transform or area changed."
	var block := _value(resources,LAYOUT,door.block)
	if block.get("kind") != "block" or block.data.format != ("RDB" if context == "dungeon" else "RMB"): return "Wrong static-door block kind."
	if block.data.mode == "classic-source":
		if block.input.payload_sha256 != door.guard.payload_sha256: return "Required source payload changed."
		# Record and plane identities are decoded only at LOC preparation.
		return ""
	if not door.guard.payload_sha256.is_empty(): return "Authored blocks cannot inherit source payload guards."
	for r: Dictionary in block.data.records:
		if r.id == door.record and r.type == "model" and N.equal_input(r.transform,door.guard.transform): return ""
	return "Required authored static door absent or changed."

static func _declared_start(resources: Dictionary, layout: Dictionary, marker: Dictionary) -> bool:
	if marker.is_empty() or marker.guard.transform.frame != marker.frame: return false
	for p: Dictionary in layout.placements:
		if p.id != marker.placement or p.context != "dungeon" or p.block != marker.guard.block: continue
		var block := _value(resources,LAYOUT,p.block)
		if block.get("kind") != "block" or block.data.format != "RDB": return false
		if block.data.mode == "classic-source": return block.input.payload_sha256 == marker.guard.get("payload_sha256")
		if marker.guard.has("payload_sha256"): return false
		for r: Dictionary in block.data.records:
			if r.id == marker.record and r.type == "flat" and r.get("marker_purpose") == marker.purpose and N.equal_input(r.transform,marker.guard.transform): return true
	return false

static func _link_error(resources: Dictionary, row: Dictionary) -> Dictionary:
	var v: Dictionary = row.value
	if _value(resources,Geo.DOMAIN,v.site).get("kind") != "location": return _issue(row,"site","Required geographic site missing.",v.site)
	if v.get("classic_locations",false):
		if v.has("dungeon_rules"):
			for block: String in v.dungeon_rules.get("rotation_contacts",{}):
				var value := _value(resources,LAYOUT,block)
				if value.get("kind") != "block" or value.data.format != "RDB":
					return _issue(row,"dungeon_rules","Expected an RDB contact block.",block)
			for site: String in v.dungeon_rules.sites:
				if _value(resources,LAYOUT,site).get("data",{}).get("location") != site or _value(resources,Geo.DOMAIN,site).get("data",{}).get("dungeon",255) == 255:
					return _issue(row,"dungeon_rules","Unknown dungeon site.",site)
			for domain: String in Dungeons.CATALOGS:
				var targets := Dungeons.targets(v.dungeon_rules,domain)
				for ref_: String in targets:
					var value := _value(resources,domain,ref_)
					if value.get("kind") != targets[ref_] or (domain == "item.loot" and value.get("level_mode") != "player"):
						return _issue(row,"dungeon_rules","Missing or incompatible "+domain+" definition.",ref_)
		var recipes: Dictionary = v.building_rules.get("recipes",{})
		for group in ["palaces","rulers","cultures"]:
			for key: String in recipes.get(group,{}):
				if _value(resources,Geo.DOMAIN,key).get("kind")!=("location" if group=="palaces" else "region"):
					return _issue(row,"building_rules","Missing "+group+" reference "+key,key)
		for id in recipes.get("temples",{}).values():
			var ref_ := Factions.BASE_PATH+"#faction-"+str(int(id))
			var faction := _value(resources,Factions.DOMAIN,ref_)
			if faction.get("kind")!="faction" or "faction:"+str(int(id)) not in faction.mappings:
				return _issue(row,"building_rules","Missing temple faction "+ref_,ref_)
		# Limit this join to declared exceptions. Block and record guards
		# are checked when a placement is streamed, never by scanning towns.
		for key: String in v.building_rules.overrides:
			var site := Geo.ref(key.get_slice("/",0))
			var data: Dictionary = _value(resources,LAYOUT,site).get("data",{})
			if _value(resources,Geo.DOMAIN,site).get("kind") != "location" or data.get("mode") != "classic-source" or data.get("location") != site:
				return _issue(row,"building_rules","Missing classic site for "+key,site)
	for side: String in ["dungeon","exterior"]:
		var layout := _value(resources,LAYOUT,v[side])
		if layout.get("kind") != "layout" or layout.data.location != v.site: return _issue(row,side,"Required same-site layout absent.",v[side])
		var key := "exit" if side == "dungeon" else "entrance"
		var error := _door_error(resources,layout.data,side,v[key])
		if not error.is_empty(): return _issue(row,key,error,v[side])
	var exterior: Dictionary = _value(resources,LAYOUT,v.exterior).data.get("location_assembly",{})
	if not exterior.has_all(["placement_policy","actor_environment"]): return _issue(row,"exterior","Qualified exterior policy and bounds required.",v.exterior)
	for building: Dictionary in exterior.get("doorways",{}).get("links",[]):
		if building.id == v.arrival or _surface(v.exterior,building.exterior) == _surface(v.exterior,v.entrance):
			return _issue(row,"entrance","Ambiguous building and dungeon doorway.",v.exterior)
	# v1 admits a bounded landing wholly inside one prepared geographic cell.
	var bounds: Dictionary = exterior.actor_environment.bounds
	for corner: Array in [bounds.minimum,bounds.maximum]:
		var east := float(v.tile_origin[0])*Routes.TILE_METRES+float(corner[0])
		var south := Routes.PIXEL_METRES-float(v.tile_origin[1])*Routes.TILE_METRES+float(corner[2])
		if minf(east,south) < 0 or maxf(east,south) >= Routes.PIXEL_METRES: return _issue(row,"tile_origin","Bounded exterior would require unprepared terrain.",v.exterior)
	var dungeon: Dictionary = _value(resources,LAYOUT,v.dungeon).data
	var declarations: Dictionary = dungeon.get("arrivals",{})
	for route: Dictionary in declarations.get("routes",[]):
		if route.id != v.arrival: continue
		if route.kind != "doorway" or route.doorway != v.doorway: return _issue(row,"doorway","Required named route changed.",v.dungeon)
		var link: Dictionary = route["return"]
		if link.location != v.site or link.layout != v.exterior or link.id != v.doorway or link.record != v.entrance.record or link.placement != v.entrance.placement:
			return _issue(row,"entrance","Doorway and exact return record disagree.",v.exterior)
		if _declared_start(resources,dungeon,_start(dungeon,v.arrival)): return {}
	return _issue(row,"arrival","Explicit ordinary Start route required.",v.dungeon)

static func _surface(layout: String, door: Dictionary) -> String:
	return "%s/%s/%s/%d" % [layout,door.placement,door.record,door.plane]

func validate_references(resources: Dictionary) -> Array:
	var issues := []
	var seen := {}
	var origins := {}
	var anchors := {}
	var policies := {}
	var pairs := {}
	var defaults := {}
	var travel_defaults := {}
	var crowd_defaults := {}
	var indoor_defaults := {}
	for row: Dictionary in _records(resources):
		if row.value.schema == Areas.VERSION:
			var area_issue := Areas.check(resources,row,_value,_issue,seen)
			if not area_issue.is_empty(): issues.append(area_issue)
			continue
		var error := _link_error(resources,row)
		if not error.is_empty():
			issues.append(error)
			continue
		var v: Dictionary = row.value
		for id: String in v.get("talk",{}).get("topics",{}):
			var topic: Dictionary = v.talk.topics[id]
			var field := "talk.topics."+id
			for pair in [["region",Geo.DOMAIN],["faction",Factions.DOMAIN]]:
				if topic.has(pair[0]) and _value(resources,pair[1],topic[pair[0]]).get("kind")!=pair[0]:
					issues.append(_issue(row,field if row.fields.has(field) else "talk","Missing Talk "+pair[0],topic[pair[0]]))
		if v.has("civilians"):
			var settings: Dictionary = v.civilians
			var refs := Civilians.references(settings)
			for id: String in refs:
				var field := "civilians.regions."+id
				var missing: bool = _value(resources,Geo.DOMAIN,id).get("kind")!=refs[id]
				var target := id
				if refs[id]=="region":
					var bank: String = settings.regions[id]
					if not missing and bank not in Civilians.PEOPLE and not settings.get("banks",{}).has(bank):
						missing = true
						target = bank
				else:
					field = "civilians.places."+id
					for path: String in row.fields:
						if path.begins_with(field+"."): field = path; break
				if missing: issues.append(_issue(row,field if row.fields.has(field) else "civilians","Missing outdoor civilian reference "+target,target))
			if crowd_defaults.has(v.exterior) and crowd_defaults[v.exterior]!=settings:
				var field := "civilians"
				for key: String in row.fields:
					if key.begins_with("civilians."): field = key
				issues.append(_issue(row,field,"Conflicting civilian profiles on exterior.",v.exterior))
			crowd_defaults[v.exterior] = settings
		if v.has("placed"):
			var resolve := func(id: String): return _value(resources,Geo.DOMAIN,id).get("kind","")
			var lookup := func(domain: String, key: String): return _value(resources,domain,key)
			for pair: Array in Placed.links(v.placed,resolve,lookup):
				var field: String = "placed."+pair[0]
				issues.append(_issue(row,field if row.fields.has(field) else "placed","Invalid placed reference "+pair[1],pair[1]))
			if indoor_defaults.has(v.exterior) and indoor_defaults[v.exterior]!=v.placed:
				issues.append(_issue(row,"placed","Conflicting room policies.",v.exterior))
			indoor_defaults[v.exterior] = v.placed
		var images := Travel.images(v.get("travel",{}))
		var layouts := Travel.layout_references(v.get("travel",{}))
		for path: String in layouts:
			if _value(resources,LAYOUT,layouts[path]).get("kind")!="layout":
				issues.append(_issue(row,path if row.fields.has(path) else "travel","Missing local environment layout "+layouts[path],layouts[path]))
		for path: String in images:
			var art: Dictionary = images[path]
			var resource: Dictionary = resources.get("media.assets:exports/"+art.provider,{}).get("records",{}).get(art.key,{})
			var size: Dictionary = media.candidate_image_extent(_ticket,art.key,resource) if media!=null else {"ok":false}
			if not size.ok or size.width!=1024 or size.height!=220:
				var parent := path.get_basename()
				issues.append(_issue(row,parent if row.fields.has(parent) else "travel","A 1024 by 220 sky panorama is required.",art.provider+"/"+art.key))
		var targets := Travel.references(v.get("travel",{}))
		for key: String in targets:
			if _value(resources,Geo.DOMAIN,key).get("kind")!=targets[key]:
				var path := "travel.closed"
				if targets[key]=="region":
					for slot: String in v.travel.schedules:
						if slot.get_slice("@",0)==key: path = "travel.schedules."+slot; break
				issues.append(_issue(row,path if row.fields.has(path) else "travel","Missing travel "+targets[key]+" "+key,key))
		if v.has("travel"):
			if travel_defaults.has(v.exterior) and travel_defaults[v.exterior]!=v.travel:
				var field := "travel"
				for k: String in row.fields:
					if k.begins_with("travel."): field = k
				issues.append(_issue(row,field,"Conflicting travel policies on exterior.",v.exterior))
			travel_defaults[v.exterior] = v.travel
		if v.get("classic_locations",false):
			if defaults.has(v.exterior) and defaults[v.exterior] != v.building_rules:
				issues.append(_issue(row,"building_rules","Conflicting automatic building rules on the same host.",v.exterior))
			defaults[v.exterior] = v.building_rules
		var keys := {"doorway":v.site+"/"+v.doorway,"arrival":v.exterior+"/"+v.arrival,
			"exit":_surface(v.dungeon,v.exit),"entrance":_surface(v.exterior,v.entrance)}
		for field: String in keys:
			var key: String = field+":"+keys[field]
			if seen.has(key):
				var other: Dictionary = seen[key]
				var culprit := row if not str(row.fields[field].provider).begins_with("@shipped/") else other
				issues.append(_issue(culprit,field,"Ambiguous crossing identity or physical plane.",key))
			seen[key] = row
		if origins.has(v.exterior) and origins[v.exterior] != v.tile_origin: issues.append(_issue(row,"tile_origin","Doors disagree on their shared exterior origin.",v.exterior))
		if policies.has(v.dungeon) and policies[v.dungeon] != v.retention: issues.append(_issue(row,"retention","Doors disagree on their shared visit policy.",v.dungeon))
		# v1 restores a single dormant visit. Multiple doors can connect the
		# same pair, but must never consume another layout's pending reset.
		for field: String in ["dungeon","exterior"]:
			var counterpart: String = v["exterior" if field == "dungeon" else "dungeon"]
			if pairs.has(counterpart) and pairs[counterpart] != v[field]:
				issues.append(_issue(row,field,"Current visit provider requires one pair of layouts.",counterpart))
			pairs[counterpart] = v[field]
		origins[v.exterior] = v.tile_origin
		anchors[v.exterior] = v
		policies[v.dungeon] = v.retention
	for row: Dictionary in _records(resources):
		var v: Dictionary = row.value
		if v.schema != Areas.VERSION: continue
		if v.kind == "frame" and origins.has(v.host):
			issues.append(_issue(row,"host","Door-linked host already declares its frame.",v.host))
		elif v.kind != "frame":
			var anchor: Dictionary = anchors.get(v.host,seen.get("frame/"+v.host,{}).get("value",{}))
			if anchor.is_empty():
				issues.append(_issue(row,"host","Unanchored exterior layout.",v.host))
			elif v.kind == "settlement":
				if not anchors.has(v.host) or anchor.site == v.site:
					issues.append(_issue(row,"host","Streets require a paired terrain frame and separate site.",v.host))
				elif _value(resources,Geo.DOMAIN,anchor.site).data.position == _value(resources,Geo.DOMAIN,v.site).get("data",{}).get("position"):
					var s: Dictionary = _value(resources,LAYOUT,v.layout).get("data",{}).get("location_assembly",{}).get("streets",{})
					if not s.is_empty():
						var x: float = anchor.tile_origin[0]*Routes.TILE_METRES
						var z: float = (128-anchor.tile_origin[1])*Routes.TILE_METRES
						if Areas._overlap([x,z-102.4,x+102.4,z],Areas.Streets.rect(v,s)):
							issues.append(_issue(row,"tile_origin","Street overlaps its original host floor.",v.site))
			elif v.kind == "town":
				var point: Variant = _value(resources,Geo.DOMAIN,anchor.site).get("data",{}).get("position")
				if anchor.site == v.site or point != _value(resources,Geo.DOMAIN,v.site).get("data",{}).get("position"):
					issues.append(_issue(row,"site","A distinct site in the host pixel is required.",v.site))
	return issues

func begin_candidate(_mods: RefCounted, ticket: int, registry: RefCounted) -> void:
	_registry = weakref(registry)
	_ticket = ticket
	_doors.clear()
	_travel.clear()
	_civilians.clear()
	_talk.clear()
	_placed.clear()
	_layouts.clear()

func finish_candidate(resources: Dictionary, valid: bool) -> void:
	_doors.clear()
	_layouts.clear()
	_dungeons = null
	_areas = Areas.new()
	if not valid: return
	_automatic = preload("res://scripts/data/settlement_index.gd").new(_registry.get_ref(),_areas)
	var anchors := {}
	for row: Dictionary in _records(resources):
		var v: Dictionary = row.value
		if v.schema == VERSION: anchors[v.exterior] = {"pixel":_value(resources,Geo.DOMAIN,v.site).data.position,"tile_origin":v.tile_origin}
		if v.get("classic_locations",false):
			_automatic.hosts[v.exterior] = anchors[v.exterior].merged({"site":v.site,"fade":v.fade,"blocked":v.blocked,"rules":Hash.digest_plain(_names.rules(v.building_rules))})
			_automatic.policies[v.exterior] = preload("res://scripts/data/classic_building_policy.gd").new(v.building_rules)
	if not _automatic.hosts.is_empty(): _bounds = _value(resources,Geo.DOMAIN,Geo.ref("extent")).data.bounds
	_areas.publish(resources,_records(resources).filter(func(r: Dictionary): return r.value.schema == Areas.VERSION),_value,anchors,_names)
	# Build only on a validated final candidate. No full catalog reads while
	# aiming, no scene handles or installed paths in the compatibility key.
	var versions := {}
	for row: Dictionary in _records(resources):
		var v: Dictionary = row.value
		if v.schema == Areas.VERSION: continue
		var route := v.duplicate(true)
		route.erase("talk")
		_talk[v.exterior] = Talk.DEFAULTS.merged(v.get("talk",{}),true)
		route.erase("placed")
		if v.has("placed"): _placed[v.exterior] = Placed.new(v.placed)
		route.erase("civilians")
		if v.has("civilians"): _civilians[v.exterior] = v.civilians
		route.erase("travel")
		if v.has("travel"): _travel[v.exterior] = Travel.merge(Travel.STOCK,v.travel)
		route.erase("building_rules")
		route.erase("dungeon_rules")
		route.id = row.identity.local
		route.identity = row.identity.duplicate(true)
		route.extent = _value(resources,LAYOUT,v.exterior).data.location_assembly.actor_environment.bounds.duplicate(true)
		var site: Dictionary = _value(resources,Geo.DOMAIN,v.site).data
		route.pixel = site.position.duplicate()
		route.site_region = site.region
		var bindings := []
		var targets := [v.site,v.dungeon,v.exterior,v.exit.block,v.entrance.block]
		var marker := _start(_value(resources,LAYOUT,v.dungeon).data,v.arrival)
		if marker.guard.block != v.exit.block: targets.append(marker.guard.block)
		for target: String in targets:
			var domain := Geo.DOMAIN if bindings.is_empty() else LAYOUT
			var key := domain+":"+target
			if not versions.has(key):
				var binding: Dictionary = resources[domain+":"+target.get_slice("#",0)].records[target.get_slice("#",1)]
				versions[key] = Hash.digest_plain([binding.identity,Names.geography(binding).value if domain==Geo.DOMAIN else binding.value])
			bindings.append(versions[key])
		var coverage := _areas.version(v.exterior)
		if not coverage.is_empty(): bindings.append(coverage)
		route.version = Hash.digest_plain([_names.crossing(row),bindings,Routes.FRAME])
		if v.get("classic_locations",false) and v.has("dungeon_rules"):
			_dungeons = Dungeons.new(_registry.get_ref(),route,v.dungeon_rules)
		_doors[v.site+"/"+v.doorway] = route
		for side: String in ["dungeon","exterior"]:
			var key: String = side+":"+v[side]
			if not _layouts.has(key): _layouts[key] = []
			_layouts[key].append(route)
	for routes: Array in _layouts.values():
		routes.sort_custom(func(a: Dictionary,b: Dictionary): return a.doorway < b.doorway)

func point_query(ticket: int, context: Dictionary) -> Dictionary:
	# Registry detaches this result. No external callers should retain the index.
	if ticket != _ticket or _areas == null: return {"ok":false,"reason":"Published route index required."}
	if context.get("op") == "beds" and context.get("pixel") is Vector2i and context.get("pad") is float:
		return _automatic.beds(context.pixel,context.pad,_bounds)
	if context.get("op")=="placed" and context.get("host") is String and _placed.has(context.host) and Placed.room_key(context.get("room")) and context.get("region") is String:
		return _placed[context.host].room(context.room,context.region)
	if context.get("op")=="talk" and _talk.has(context.get("host")):
		return {"ok":true,"policy":_talk[context.host]}
	if context.get("op")=="civilians" and context.get("host") is String and _layouts.has("exterior:"+context.host):
		return {"ok":true,"policy":_civilians.get(context.host,{})}
	if context.get("op")=="travel" and context.get("host") is String and _layouts.has("exterior:"+context.host):
		return {"ok":true,"policy":_travel.get(context.host,Travel.STOCK)}
	if context.get("host") is String: return _automatic.query(context)
	if context.has_all(["layout","side"]) and context.side in ["dungeon","exterior"] and context.layout is String:
		if _dungeons != null and context.side == "dungeon" and not _layouts.has("dungeon:"+context.layout):
			return _dungeons.resolve(context.layout)
		return {"ok":true,"routes":_layouts.get(context.side+":"+context.layout,[])}
	if context.get("site") is String and context.get("doorway") is String:
		var key: String = context.site+"/"+context.doorway
		if _doors.has(key) and _doors[key].site == context.site and _doors[key].doorway == context.doorway: return {"ok":true,"route":_doors[key]}
		if _dungeons != null and context.doorway.begins_with("rdb-") and not _layouts.has("dungeon:"+context.site):
			var generated: Dictionary = _dungeons.resolve(context.site)
			if not generated.ok: return generated
			for route: Dictionary in generated.routes:
				if route.doorway == context.doorway: return {"ok":true,"route":route}
	return {"ok":false,"reason":"Required site doorway is unavailable."}

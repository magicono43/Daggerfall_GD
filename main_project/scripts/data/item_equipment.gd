extends RefCounted
## Equipment identities and admission maps use the ordinary locked DATA/MOD path.
const DOMAIN := "item.equipment"
const VERSION := "item-equipment-v1"
const Paths = preload("res://scripts/mod/package_library.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var _sealed := false
var _removal_providers := {}
var _power_providers := {}
var views: RefCounted

func declare_power_provider(id: String) -> Dictionary:
	if _sealed: return {"ok":false,"kind":"registration_closed"}
	if not Paths.valid_id(id) or _power_providers.has(id): return {"ok":false,"kind":"invalid_provider"}
	_power_providers[id] = true
	return {"ok":true}

func declare_removal_provider(id: String) -> Dictionary:
	if _sealed: return {"ok":false,"kind":"registration_closed"}
	if not Paths.valid_id(id) or _removal_providers.has(id): return {"ok":false,"kind":"invalid_provider"}
	_removal_providers[id] = true
	return {"ok":true}

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"item.construction","char.career","text.catalogs"],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION],"classic_sources":[]}
func validate_resource_path(path: String) -> String:
	return "" if path == "profiles" else "Equipment profiles required."
func bundled_contributions() -> Array:
	var result: Array = []
	for file in ["equipment.json","protection.json","accessory_equipment.json","paperdoll.json","equipment_sounds.json","inventory_info.json","weapon_display.json","condition.json"]: result.append({"root":"res://content/items","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/items/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func keys(value: Variant, empty := false) -> bool:
	if not value is Array or (value.is_empty() and not empty) or value.size() > 256: return false
	var seen := {}
	for key in value:
		if not key is String or not Paths.valid_id(key) or seen.has(key): return false
		seen[key] = true
	return true
static func traits(value: Variant) -> bool:
	if not value is Array or value.size() > 256: return false
	var seen := {}
	for key in value:
		if not key is String or seen.has(key): return false
		var parts: PackedStringArray = key.split("/")
		if parts.size() != 2 or not Paths.valid_id(parts[0]) or not Paths.valid_id(parts[1]) or not parts[0].begins_with("forbidden_"): return false
		seen[key] = true
	return true
func validate_record(id: String, v: Dictionary) -> String:
	_sealed = true
	if not Paths.valid_id(id) or v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Schema and provenance required."
	if v.get("kind") == "condition-wear":
		if v.size() != 11 or typeof(v.get("weapon")) != TYPE_BOOL or typeof(v.get("defense")) != TYPE_BOOL or typeof(v.get("shield_replaces_armor")) != TYPE_BOOL or typeof(v.get("require_weapon")) != TYPE_BOOL: return "Explicit wear routing required."
		for field in ["numerator","offset","denominator","fallback_percent"]:
			if not N.integer(v.get(field),1 if field == "denominator" else 0,100 if field == "fallback_percent" else 1000000): return "Bounded wear coefficients required."
		return ""
	if v.get("kind") == "weapon-display": return preload("res://scripts/data/weapon_display.gd").validate(v)
	if v.get("kind") == "condition": return preload("res://scripts/data/item_condition.gd").validate(v)
	if v.get("kind") in ["protection","protection-policy"]: return preload("res://scripts/data/equipment_protection.gd").validate(v)
	if v.get("kind") == "paperdoll": return preload("res://scripts/data/item_paperdoll.gd").validate(id,v)
	if v.get("kind") == "equip-sounds": return preload("res://scripts/data/equipment_sounds.gd").validate(id,v)
	if v.get("kind") == "item-info":
		if id != "item-info" or v.size() != (6 if v.has("condition_labels") else 5) or not v.get("records") is Dictionary or v.records.size() != 5+int(v.records.has("book")) or not v.get("fallback") is String or v.fallback.is_empty() or v.fallback.length() > 4096: return "Complete bounded item information policy required."
		if v.has("condition_labels"):
			if not v.condition_labels is Array or v.condition_labels.is_empty() or v.condition_labels.size() > 32: return "Bounded condition display bands required."
			var previous := -1
			for band in v.condition_labels:
				if not band is Dictionary or band.size() != 2 or not N.integer(band.get("maximum"),0,101) or band.maximum <= previous or not band.get("label") is String or band.label.is_empty() or band.label.length() > 32: return "Ordered condition display bands required."
				previous = band.maximum
			if previous < 100: return "Condition display bands must cover full condition."
		for family in ["armor","weapon","misc","ammo","armor-no-material"]+(["book"] if v.records.has("book") else []):
			if not N.integer(v.records.get(family),0,65534): return "Explicit TEXT.RSC item record required."
		return ""
	if v.get("kind") == "view":
		var field_count := 9+int(v.has("inventory"))+int(v.has("equipment_icon_margin"))
		field_count += int(v.has("carried_mode"))+int(v.has("doll_right_click"))+int(v.has("equip_messages"))
		if v.get("carried_mode","info") not in ["info","equip","remove","use"] or typeof(v.get("doll_right_click",false)) != TYPE_BOOL:
			return "Supported carried action and boolean paper-doll right click required."
		if v.has("equip_messages"):
			var messages: Variant = v.equip_messages
			if not messages is Dictionary or messages.size() != 3 or not messages.has_all(["broken","career_restriction","unmapped_ammo"]):
				return "Complete equipment feedback mapping required."
			for reason in messages:
				var message: Variant = messages[reason]
				if N.integer(message,0,65534): continue
				if not message is String or message.length() > 512 or (message.strip_edges().is_empty() and not (reason == "unmapped_ammo" and message.is_empty())):
					return "Expected a TEXT.RSC record or bounded equipment message. Only unmapped ammo may be silent."
		if id != "stock-view" or v.size() != field_count or not v.get("provider") is String or (v.provider != "stock.inventory-v1" and (views == null or not views.available(v.provider))): return "Declared inventory view contract required; executable replacements require the MOD runtime/trust gate."
		var margin: Variant = v.get("equipment_icon_margin",1.5)
		if not (margin is int or margin is float) or not is_finite(float(margin)) or margin < 0 or margin > 9:
			return "Equipment icon margin must leave at least one pixel inside the 19-pixel cell."
		if v.has("inventory"):
			var options: Variant = v.inventory
			if not options is Dictionary or options.size() != 3 or typeof(options.get("hide_equipped")) != TYPE_BOOL or typeof(options.get("show_all")) != TYPE_BOOL or options.get("default_category") not in ["all","equipment","magic","misc","ingredients"] or (options.default_category == "all" and not options.show_all): return "Complete coherent inventory presentation options required."
		if not v.get("actions") is Dictionary or v.actions.size() != 7 or not v.get("categories") is Dictionary or v.categories.size() != 5: return "Required inventory actions and filters must remain reachable."
		for key in ["info","equip","remove","transfer","use","quantity","exit"]:
			if not v.actions.get(key) is String or v.actions[key].is_empty() or v.actions[key].length() > 64: return "Bounded action labels required."
		for key in ["all","equipment","magic","misc","ingredients"]:
			if not v.categories.get(key) is String or v.categories[key].is_empty() or v.categories[key].length() > 64: return "Bounded category labels required."
		if not keys(v.get("pane_order")) or v.pane_order.size() != 5: return "Complete pane order required."
		for key in ["accessories","equipment","carried","actions","remote"]:
			if key not in v.pane_order: return "Missing required pane."
		if not v.get("accent") is String or not Color.html_is_valid(v.accent) or not N.integer(v.get("minimum_row_height"),32,72): return "Valid accent and reachable row height required."
		return ""
	if v.get("kind") == "layout":
		if v.size() != 4 or not v.get("slots") is Dictionary or v.slots.is_empty() or v.slots.size() > 256: return "Complete bounded layout required."
		var hands := {}
		for slot in v.slots:
			var s: Variant = v.slots[slot]
			if not Paths.valid_id(slot) or not s is Dictionary or s.size() != 3 or not s.get("label") is String or s.label.is_empty() or s.get("region") not in ["body","accessory"] or s.get("hand") not in ["none","left","right"]: return "Typed slot metadata required."
			if s.hand != "none":
				if hands.has(s.hand): return "Additional hands require a future supported combat policy."
				hands[s.hand] = true
		return ""
	if v.get("kind") == "item":
		if v.has("bow_hand_policy"):
			if v.get("hand_role") != "bow" or v.bow_hand_policy not in ["application","authored"]: return "Explicit bow application/authored hand policy required."
			var without_bow_policy: Dictionary = v.duplicate(true)
			without_bow_policy.erase("bow_hand_policy")
			return validate_record(id,without_bow_policy)
		if v.has("condition"):
			if not Paths.valid_id(v.condition): return "Explicit condition profile required."
			var without_condition: Dictionary = v.duplicate(true)
			without_condition.erase("condition")
			return validate_record(id,without_condition)
		if v.has("powers"):
			if not v.powers is Array or v.powers.size() > 64: return "Bounded source powers required."
			var power_ids := {}
			for power in v.powers:
				if not power is Dictionary or power.size() != 4 or not Paths.valid_id(power.get("id","")) or power_ids.has(power.id) or not _power_providers.has(power.get("provider")) or power.get("readiness") not in ["equipped","ready"] or power.get("reactivation") != "genuine-cycle": return "Declared source power provider/readiness/reactivation required."
				power_ids[power.id] = true
			var without_powers: Dictionary = v.duplicate(true)
			without_powers.erase("powers")
			return validate_record(id,without_powers)
		if not Paths.valid_id(v.get("protection","")): return "Explicit protection profile required."
		if id != str(v.get("layout",""))+"-"+str(v.get("profile","")): return "Item mapping key must be layout-profile."
		if v.size() != (13 if v.has("removal") else 12) or not Paths.valid_id(v.get("profile","")) or not Paths.valid_id(v.get("layout","")) or not v.get("placements") is Array or v.placements.is_empty() or v.placements.size() > 256 or v.get("durability") not in ["durable","non-durable"] or v.get("hand_role") not in ["none","weapon","shield","two-handed","bow"] or not traits(v.get("restrictions")): return "Complete explicit item admission profile required."
		if v.has("removal"):
			if not v.removal is Dictionary or v.removal.size() != 3 or not _removal_providers.has(v.removal.get("provider")) or v.removal.get("forced") not in ["recovery-required","compatible-break"] or v.removal.get("feedback") != "resisted": return "Declared removal provider and explicit supported forced-lifecycle recovery required."
		for field in ["categories","materials"]:
			if not v.get(field) is Dictionary or v[field].is_empty(): return "Explicit category/material mapping required."
			for key in v[field]:
				if (key != "none" and not Paths.valid_id(key)) or not traits(v[field][key]): return "Explicit stable restriction mapping required."
		var anchors := {}
		for p in v.placements:
			if not p is Dictionary or p.size() != 3 or not Paths.valid_id(p.get("slot","")) or anchors.has(p.slot) or not keys(p.get("reserves")) or not keys(p.get("conflicts"),true) or p.slot not in p.reserves: return "Unique ordered complete placements required."
			anchors[p.slot] = true
		return ""
	return "Unknown equipment record kind."
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var category_policy: Dictionary = construction.get("policy",{}).get("value",{}).get("categories",{})
	var career_traits: Dictionary = resources.get("char.career:policy",{}).get("records",{}).get("stock",{}).get("value",{}).get("traits",{})
	var races: Dictionary = resources.get("char.career:policy",{}).get("records",{}).get("stock",{}).get("value",{}).get("races",{})
	var issues: Array = []
	# These stable service entry points have unconditional consumers. Check the
	# final composition, even when replace removed every dependent item profile.
	# Layouts, item counts and optional art/audio remain independently replaceable.
	var required_services := {"stock-view":"view","protection-policy":"protection-policy"}
	# Material names are required when this composition can supply weapons. A
	# minimal equipment-only adapter with no construction domain has no such UI
	# consumer and retains its valid reduced-layout contract.
	if construction.values().any(func(record: Dictionary): return record.value.get("kind") == "template" and record.value.get("type") in ["weapon","armor"]):
		required_services["weapon-display"] = "weapon-display"
	if construction.values().any(func(record: Dictionary): return record.value.get("kind") == "template" and record.value.get("type") == "armor") and not records.get("weapon-display",{}).get("value",{}).has("armor"):
		issues.append({"source":"armor-display","reason":"Required armor display service missing."})
	for required in required_services:
		var expected: String = required_services[required]
		if records.get(required,{}).get("value",{}).get("kind") != expected:
			issues.append({"source":DOMAIN+":profiles#"+required,"reason":"Required equipment service record missing or wrong kind: "+required+" ("+expected+")."})
	var claims := {}
	for id in records:
		var v: Dictionary = records[id].value
		if v.kind == "weapon-display": issues.append_array(preload("res://scripts/data/weapon_display.gd").references(resources,v))
		if v.kind == "protection":
			if records.get("protection-policy",{}).get("value",{}).get("kind") != "protection-policy": issues.append({"source":id,"reason":"Protection composition policy required."})
		if v.kind == "item" and v.has("protection"):
			var protection: Dictionary = records.get(v.protection,{}).get("value",{})
			if protection.get("kind") != "protection": issues.append({"source":id,"reason":"Protection profile missing."})
			else:
				for category in v.categories:
					for material in v.materials:
						if not protection.values.get(category,{}).has(material): issues.append({"source":id,"reason":"Explicit protection dependency mapping missing: "+category+"/"+material})
		if v.kind == "equip-sounds":
			for profile in v.weapons:
				if construction.get(profile,{}).get("value",{}).get("type") != "weapon": issues.append({"source":id,"reason":"Equipment sound weapon missing: "+profile})
			for profile in v.plate_profiles:
				if construction.get(profile,{}).get("value",{}).get("type") != "armor": issues.append({"source":id,"reason":"Equipment sound armor missing: "+profile})
		if v.kind == "paperdoll":
			issues.append_array(preload("res://scripts/data/weapon_display.gd").image_references(construction,id,v.get("equipped_records",{})))
			for race in v.morphologies:
				if not races.has(race): issues.append({"source":id,"reason":"Paper-doll race missing: "+race})
			var layout: Dictionary = records.get(v.layout,{}).get("value",{})
			if layout.get("kind") != "layout": issues.append({"source":id,"reason":"Paper-doll layout missing."}); continue
			for slot in v.cloaks+v.upper_cover+v.lower_cover+v.focus_regions.keys()+v.get("hand_order",[]):
				if not layout.slots.has(slot): issues.append({"source":id,"reason":"Paper-doll slot missing: "+slot})
			for slot in v.get("hand_order",[]):
				if layout.slots.get(slot,{}).get("hand","none") == "none": issues.append({"source":id,"reason":"Paper-doll hand order requires a declared hand slot."})
		if v.kind != "item": continue
		if not v.has("condition") or records.get(v.get("condition",""),{}).get("value",{}).get("kind") != "condition": issues.append({"source":id,"reason":"Explicit condition profile missing."})
		elif records[v.condition].value.durability != v.durability: issues.append({"source":id,"reason":"Condition and equipment durability disagree."})
		var layout: Dictionary = records.get(v.layout,{}).get("value",{})
		var profile: Dictionary = construction.get(v.profile,{}).get("value",{})
		var claim: String = v.layout+":"+v.profile
		if claims.has(claim) or layout.get("kind") != "layout" or profile.get("kind") != "template":
			issues.append({"source":id,"reason":"Unique existing layout/template binding required."})
			continue
		claims[claim] = true
		var restriction_keys: Array = v.restrictions.duplicate()
		for field in ["categories","materials"]:
			for mapped: Array in v[field].values(): restriction_keys.append_array(mapped)
		for restriction in restriction_keys:
			if not career_traits.has(restriction): issues.append({"source":id,"reason":"Unresolved career restriction: "+restriction})
		for p in v.placements:
			for slot in p.reserves+p.conflicts:
				if not layout.slots.has(slot): issues.append({"source":id,"reason":"Missing declared slot: "+slot})
			if v.hand_role != "none" and layout.slots.get(p.slot,{}).get("hand","none") == "none": issues.append({"source":id,"reason":"A hand role requires a declared supported hand anchor."})
		for category in v.categories:
			if not profile.styles.has(category): issues.append({"source":id,"reason":"Unsupported construction category."})
			elif category != "weapon" and category_policy.get(category,{}).get("mode","neutral") != "material" and not v.materials.has("none"): issues.append({"source":id,"reason":"Nonmaterial equipment category requires explicit none mapping."})
		for material in v.materials:
			if material != "none" and material not in profile.materials: issues.append({"source":id,"reason":"Unsupported construction material."})
	return issues

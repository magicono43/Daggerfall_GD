extends RefCounted
## Stable DATA rows for the approved PH start. A class row is one patch unit.
const KEY := "privateers-hold-grants"
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const Skills = preload("res://scripts/data/actor_baseline.gd")

static func careers() -> Array:
	var ids := ["custom"]
	for i in 18: ids.append("class-%02d" % i)
	return ids

static func reason(v: Dictionary) -> String:
	var required := careers()+["schema","gold","coin","spellbook","male","female","lights","materials","magic_skills","provenance"]
	if v.size() != required.size() or not v.has_all(required) or v.schema != "ph-created-grants-v1" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete PH grant table required."
	if not N.integer(v.gold,1,2147483647) or not IDs.valid_id(v.coin) or not IDs.valid_id(v.spellbook): return "Starting denomination, amount and book required."
	if not v.materials is Array or v.materials.size() != 10 or not v.magic_skills is Array or v.magic_skills.is_empty(): return "Explicit biography materials and magic eligibility required."
	for id in v.materials:
		if not IDs.valid_id(id): return "Invalid biography material."
	for id in v.magic_skills:
		if id not in Skills.SKILLS or v.magic_skills.count(id) != 1: return "Unknown or duplicate magic skill."
	if not v.lights is Dictionary: return "Explicit item lighting grants required."
	for id in v.lights:
		if not IDs.valid_id(id) or not N.integer(v.lights[id],1,64): return "Invalid portable light or quantity."
	for gender in ["male","female"]:
		var pair: Variant = v[gender]
		if not pair is Dictionary or pair.size() != 2 or not IDs.valid_id(pair.get("shirt")) or not IDs.valid_id(pair.get("pants")): return "Explicit shirt and pants required."
	for key in careers():
		var row: Variant = v[key]
		if not row is Dictionary or row.size() != 2 or not row.get("equipment") is Array or not row.get("spells") is Array: return "Explicit equipment and spells required for "+key
		var seen := {}
		for id in row.spells:
			if not IDs.valid_id(id) or seen.has(id): return "Invalid or duplicate starting spell for "+key
			seen[id] = true
		for item in row.equipment:
			if not item is Dictionary or item.size() != 3 or not IDs.valid_id(item.get("profile")) or not item.get("material") is String or not N.integer(item.get("quantity"),1,2147483647): return "Invalid starting equipment for "+key
	return ""

static func references(v: Dictionary, resources: Dictionary, magic: RefCounted, ticket: int) -> Array:
	var issues := []
	var profiles: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var equip: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{})
	var money: Dictionary = resources.get("item.capacity-tender:profiles",{}).get("records",{})
	if money.get(v.coin,{}).get("value",{}).get("kind") != "denomination" or v.coin not in money.get("baseline-money",{}).get("value",{}).get("order",[]):
		issues.append({"field":"coin","target":v.coin,"reason":"Missing starting coin."})
	if profiles.get(v.spellbook,{}).get("value",{}).get("kind") != "spellbook":
		issues.append({"field":"spellbook","target":v.spellbook,"reason":"Missing starting spellbook."})
	for id in v.materials:
		if profiles.get(id,{}).get("value",{}).get("kind") != "material":
			issues.append({"field":"materials","target":id,"reason":"Missing biography material."})
	for id in v.lights:
		if profiles.get(id,{}).get("value",{}).get("type") != "light":
			issues.append({"field":"lights","target":id,"reason":"Missing portable light."})
	for gender in ["male","female"]:
		for slot in ["shirt","pants"]:
			var id: String = v[gender][slot]
			var p: Dictionary = profiles.get(id,{}).get("value",{})
			var mapping: Dictionary = equip.get("stock-"+id,{}).get("value",{})
			var fits: bool = mapping.get("hand_role") == "none" and mapping.placements.any(func(place: Dictionary): return place.slot == slot)
			var styles: Dictionary = p.get("styles",{}).get("neutral",{})
			if not fits or p.get("type") != "clothing" or not p.bodies.has(gender+"-human") or styles.is_empty() or (slot == "shirt" and not styles.has("0")):
				issues.append({"field":gender,"target":id,"reason":"Missing compatible starting "+slot+"."})
	for key in careers():
		for id in v[key].spells:
			var checked: Dictionary = magic.validate_candidate_spell(ticket,id) if magic != null else {"ok":false}
			if not checked.ok:
				issues.append({"field":key,"target":id,"reason":"Invalid starting spell "+id+" for "+key+". "+str(checked.get("reason",""))})
		for item in v[key].equipment:
			var p: Dictionary = profiles.get(item.profile,{}).get("value",{})
			if p.get("type") not in ["weapon","ammo"] or (p.type == "weapon" and (item.quantity != 1 or not equip.has("stock-"+item.profile))) or (item.material not in p.materials if not p.materials.is_empty() else item.material != ""):
				issues.append({"field":key,"target":item.profile,"reason":"Incompatible starting equipment for "+key+"."})
	return issues

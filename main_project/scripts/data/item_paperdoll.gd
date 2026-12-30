extends RefCounted
## Presentation-only equipment resource; never fit, protection or equip policy.
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
static func vector(value: Variant, count: int, low: int, high: int) -> bool:
	if not value is Array or value.size() != count: return false
	for coordinate in value:
		if not N.integer(coordinate,low,high): return false
	return true
static func validate(id: String, v: Dictionary) -> String:
	if v.has("protection_labels"):
		if not v.protection_labels is Dictionary or v.protection_labels.size() != 7 or not vector(v.get("size"),2,1,256): return "Explicit body-part label positions required."
		for part in preload("res://scripts/data/equipment_protection.gd").PARTS:
			if not vector(v.protection_labels.get(part),2,0,256): return "Bounded body-part label position required."
			if v.protection_labels[part][0] >= v["size"][0] or v.protection_labels[part][1] >= v["size"][1]: return "Protection label outside paper doll."
		var previous: Dictionary = v.duplicate(true)
		previous.erase("protection_labels")
		return validate(id,previous)
	var field_count := 14+int(v.has("hand_order"))+int(v.has("equipped_records"))
	if v.has("geographic_backgrounds"):
		field_count += 1
		if not v.geographic_backgrounds is bool or (v.geographic_backgrounds and not v.has("backgrounds")):
			return "Geographic backgrounds require a boolean and, when enabled, a mapping."
	if v.has("backgrounds"):
		field_count += 1
		var mapping: Variant = v.backgrounds
		if not mapping is Dictionary or mapping.size()!=4 or not vector(mapping.get("regions"),62,0,8):
			return "Expected one SCBG index per classic political region."
		for place in ["town","dungeon","graveyard"]:
			if not N.integer(mapping.get(place),0,8): return "Expected SCBG index 0 through 8 for "+place+"."
	if v.size() != field_count or id != "paperdoll-"+str(v.get("layout")) or not Paths.valid_id(v.get("layout","")): return "Explicit paper-doll layout required."
	var reason := preload("res://scripts/data/weapon_display.gd").validate_images(v.get("equipped_records",{}))
	if not reason.is_empty(): return reason
	if not vector(v.get("origin"),2,-512,512) or not vector(v.get("size"),2,1,256) or not vector(v.get("background_crop"),4,0,512) or not N.integer(v.get("waist"),1,256): return "Bounded paper-doll coordinates required."
	if v["size"][0]*v["size"][1] > 65536 or v.background_crop[2] != v["size"][0] or v.background_crop[3] != v["size"][1]: return "Matching bounded background crop required."
	if not v.get("morphologies") is Dictionary or v.morphologies.is_empty() or v.morphologies.size() > 256: return "Explicit race morphology mapping required."
	for race in v.morphologies:
		if not Paths.valid_id(race) or not Paths.valid_id(v.morphologies[race]): return "Stable morphology identities required."
	for field in ["cloaks","upper_cover","lower_cover","hand_order"]:
		var slots: Variant = v.get(field,[]) if field == "hand_order" else v.get(field)
		if not slots is Array or slots.size() > (2 if field == "hand_order" else 256): return "Explicit coverage slots required."
		var seen := {}
		for slot in slots:
			if not slot is String or not Paths.valid_id(slot) or seen.has(slot): return "Unique coverage slots required."
			seen[slot] = true
	if not v.get("focus_regions") is Dictionary or v.focus_regions.size() > 256: return "Bounded focus regions required."
	for slot in v.focus_regions:
		var r: Variant = v.focus_regions[slot]
		if not Paths.valid_id(slot) or not vector(r,4,0,256) or r[2] < 1 or r[3] < 1 or r[0]+r[2] > v["size"][0] or r[1]+r[3] > v["size"][1]: return "Focus region outside paper doll."
	if not v.get("offset_corrections") is Array or v.offset_corrections.size() > 256: return "Bounded offset corrections required."
	for correction in v.offset_corrections:
		if not correction is Dictionary or correction.size() != 4 or not N.integer(correction.get("archive"),0,511) or not vector(correction.get("position"),2,-512,512) or not vector(correction.get("records"),2,0,127) or not vector(correction.get("expected"),2,-512,512): return "Input-matched source offset correction required."
	return ""

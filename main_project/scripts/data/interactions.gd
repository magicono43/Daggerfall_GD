extends RefCounted
## Run-locked interaction policies. Distances are metres in the LOC frame.
const DOMAIN := "move.interactions"
const VERSION := "world-interaction-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const MAX_ACTION_METRES := 32.0
const MAX_SIGHT_METRES := 1024.0
const PICKUP_TYPES := ["coin","ammo","potion","ingredient","drug","book","recipe","map","light","oil","religious","goods","spellbook","soul-container","slotless_accessory"]

# Size both first-hit rays from the final winners, including added corpse
# policies. The ray can find a target but never grants access to it.
var _ticket := -1
var _ray_metres := 0.0

func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket
	_ray_metres = 0.0

func finish_candidate(resources: Dictionary, valid: bool) -> void:
	_ray_metres = 0.0
	if not valid: return
	_ray_metres = MAX_ACTION_METRES
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	for id: String in records:
		var info: Dictionary = records[id].value.info_reach
		_ray_metres = maxf(_ray_metres,info.corpse)
		if id == "npc-visible":
			_ray_metres = maxf(_ray_metres,info.npc)
			if records[id].value.has("placed"): _ray_metres = maxf(_ray_metres,records[id].value.placed.info_reach)

func read_only_index(ticket: int) -> Dictionary:
	if ticket != _ticket or _ray_metres <= 0.0: return {"ok":false}
	return {"ok":true,"ray_metres":_ray_metres}

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Interaction policies use profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/move","file":"interactions.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/move/interactions.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(id: String, v: Dictionary) -> String:
	var fields := ["schema","kind","reach","info_reach","modes","mode_labels","description","private_prompt","feedback","arrow_shortcut","access","provenance"]
	var npc := id == "npc-visible"
	if v.has("fixtures"):
		fields.append("fixtures")
		if npc or not E.keys(v.fixtures,["shop","private","storage","reading","closed","members","unavailable"]): return "Required furniture labels."
		for label in v.fixtures.values():
			if not label is String or label.strip_edges().is_empty() or label.length()>512: return "Invalid fixture label."
	elif id=="ordinary": return "Required furniture labels."
	if npc and not v.has("placed"): return "Missing placed person controls."
	if v.has("loot_right_click"):
		fields.append("loot_right_click")
		if npc or typeof(v.loot_right_click) != TYPE_BOOL: return "Container right-click policy must be boolean."
	if v.has("drink_from"):
		fields.append("drink_from")
		if npc or not v.drink_from is Array: return "Only container policies can declare drink_from."
		var permissions := {}
		for source: Variant in v.drink_from:
			if not source is String or source not in ["corpse","ordinary","owned_storage"] or permissions.has(source):
				return "Expected unique supported drink_from permissions."
			permissions[source] = true
	if v.has("take_in_equip"):
		fields.append("take_in_equip")
		if npc or not v.take_in_equip is Array: return "Only container policies can list contextual pickups."
		var pickups := {}
		for kind: Variant in v.take_in_equip:
			if kind not in PICKUP_TYPES or pickups.has(kind): return "Expected unique non-equipment pickup types."
			pickups[kind] = true
	if v.has("equip_from_loot"):
		fields.append("equip_from_loot")
		if npc or not v.equip_from_loot is Array: return "Only container policies can list direct equipment kinds."
		var seen := {}
		for item_kind: Variant in v.equip_from_loot:
			if item_kind not in ["weapon","armor","clothing","accessory"] or seen.has(item_kind): return "Expected supported unique equipment kinds."
			seen[item_kind] = true
	if v.has("take_on_equip_refusal"):
		fields.append("take_on_equip_refusal")
		if npc or not v.take_on_equip_refusal is Array: return "Only container policies can list equipment refusals."
		var reasons := {}
		for reason: Variant in v.take_on_equip_refusal:
			if reason not in ["broken","career_restriction"] or reasons.has(reason): return "Expected unique broken or career_restriction reasons."
			reasons[reason] = true
	if v.has("placed"):
		fields.append("placed")
		var p: Variant = v.placed
		if not npc or not E.keys(p,["reach","info_reach","steal","grab","info","talk"]) or not E.number(p.reach,0.05,MAX_ACTION_METRES) or not E.number(p.info_reach,0.05,MAX_SIGHT_METRES): return "Invalid placed person reach."
		if p.info!="describe" or p.steal!="unavailable" or p.grab not in ["interact","dialogue","unavailable"] or p.talk not in ["interact","dialogue","unavailable"]: return "Invalid placed person mode."
	if v.has("sight"):
		fields.append("sight")
		if not E.keys(v.sight,["a","an"] if npc else ["dead","person"]): return "Complete subject descriptions required."
		for key: String in v.sight:
			var line: Variant = v.sight[key]
			if not line is String or line.strip_edges().is_empty() or line.length() > 256 or line.count("{name}") != (0 if key == "person" else 1): return "Subject description requires one {name}, except for anonymous people."
	if not E.keys(v,fields) or v.schema != VERSION or v.kind != "interaction" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Complete interaction policy required."
	for field in ["reach","info_reach"]:
		if not v[field] is Dictionary or not E.keys(v[field],["ordinary","corpse","npc","door"]): return "Explicit category distances required."
		for category: String in v[field]:
			var sight: bool = field == "info_reach" and (category == "corpse" or (npc and category == "npc"))
			var limit := MAX_SIGHT_METRES if sight else MAX_ACTION_METRES
			if not E.number(v[field][category],0.05,limit): return "Finite %s.%s in 0.05..%s metres required." % [field,category,limit]
	if not E.keys(v.modes,["steal","grab","info","talk"]): return "Four explicit mode mappings required."
	if v.modes.info != "describe" and (npc or v.modes.info != "use_pile"): return "Info requires a description or the scoped WORLD pile action."
	for mode in ["steal","grab","talk"]:
		if v.modes[mode] == "unavailable": continue
		if npc and (mode == "steal" or v.modes[mode] != "describe"): return "Visible enemy modes can describe only. Theft is unavailable."
		if not npc and v.modes[mode] != "inspect": return "Unsupported container mapping."
	if typeof(v.arrow_shortcut) != TYPE_BOOL or v.access not in ["ordinary-nonprivate-nonquest","participant"]: return "Explicit access and shortcut policy required."
	var feedback := ["unavailable","far","empty","stale","full","partial","taken"]
	if v.feedback is Dictionary and v.feedback.has("empty_body"): feedback.append("empty_body")
	if v.feedback is Dictionary and v.feedback.has("arrows"): feedback.append("arrows")
	if v.feedback is Dictionary and v.feedback.has("equip_full"): feedback.append("equip_full")
	if v.feedback is Dictionary and v.feedback.has("take_first"): feedback.append("take_first")
	if not E.keys(v.feedback,feedback): return "Complete feedback required."
	if not v.description is Dictionary or not E.keys(v.description,["ordinary","corpse","npc","door"]): return "Explicit permitted category descriptions required."
	if not v.mode_labels is Dictionary or not E.keys(v.mode_labels,["steal","grab","info","talk"]): return "Four mode labels required."
	for text in v.description.values()+v.mode_labels.values()+[v.private_prompt]+v.feedback.values():
		if not text is String or text.is_empty() or text.length() > 512: return "Bounded disclosed presentation text required."
	return ""
func validate_references(_resources: Dictionary) -> Array: return []

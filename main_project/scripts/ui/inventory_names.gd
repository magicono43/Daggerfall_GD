extends RefCounted
## Pure, bounded name projection. No enchantment payload or knowledge mutation.
static func resolve(definitions: RefCounted, text: RefCounted, record: Dictionary) -> Dictionary:
	var base_read: Dictionary = definitions.query("item-spell.inputs","catalog",record.profile)
	if not base_read.ok: return {"ok":false,"base":record.profile,"name":"<Missing item name>","material":""}
	var base: String = base_read.record.value.data.name
	var result := {"ok":true,"base":base,"name":base,"material":"","disclosure":"hidden-material"}
	if record.kind != "weapon": return result
	var policy_read: Dictionary = definitions.query("item.equipment","profiles","weapon-display")
	if not policy_read.ok: result.ok = false; result.name = "<Missing weapon display>"; return result
	var policy: Dictionary = policy_read.record.value
	result.disclosure = policy.profiles.get(record.profile,"hidden-material")
	if result.disclosure != "ordinary-material": return result
	if text == null or not policy.materials.has(record.material): result.ok = false; result.name = "<Missing material name>"; return result
	var material: Dictionary = text.phrase(policy.materials[record.material])
	if not material.ok: result.ok = false; result.name = "<Missing material text>"; return result
	var long_name: Dictionary = text.phrase(policy.format,{"material":material.text,"weapon":base})
	if not long_name.ok: result.ok = false; result.name = "<Missing weapon format>"; return result
	result.material = material.text; result.name = long_name.text
	return result

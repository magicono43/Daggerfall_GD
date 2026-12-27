extends RefCounted
## Pure, bounded name projection. No enchantment payload or knowledge mutation.
static func resolve(definitions: RefCounted, text: RefCounted, record: Dictionary, disclosed_name := "") -> Dictionary:
	if record.get("money",{}).get("form")=="letter":
		var name := preload("res://scripts/save/presentation.gd").text(definitions,text.locale if text!=null else "en","talk.trade.letter","Letter of Credit",{},"hud")
		return {"ok":true,"base":name,"name":name,"material":""}
	if record.get("money",{}).get("form") == "coin":
		var read: Dictionary = definitions.query("item.capacity-tender","profiles","display-"+record.profile)
		if not read.ok or text == null: return {"ok":false,"base":record.profile,"name":"<Missing denomination name>","material":""}
		var label: Dictionary = text.phrase(read.record.value.singular if record.quantity == 1 else read.record.value.plural)
		return {"ok":label.ok,"base":label.get("text","<Missing denomination text>"),"name":label.get("text","<Missing denomination text>"),"material":""}
	# A construction profile can adapt an independently identified base template.
	# ITEM retains that resolved identity; profile spelling is not a base-item key.
	var template: String = record.get("definition",{}).get("record",record.profile)
	var base_read: Dictionary = definitions.query("item-spell.inputs","catalog",template)
	if not base_read.ok: return {"ok":false,"base":record.profile,"name":"<Missing item name>","material":""}
	var base: String = base_read.record.value.data.name
	if record.get("state",{}).get("enchanted",false) and not record.state.knowledge.get("identity",false):
		return {"ok":true,"base":base,"name":base,"material":"","disclosure":"hidden-material"}
	if not disclosed_name.is_empty(): base = disclosed_name
	var result := {"ok":true,"base":base,"name":base,"material":"","disclosure":"hidden-material"}
	if record.kind not in ["weapon","armor"]: return result
	var policy_read: Dictionary = definitions.query("item.equipment","profiles","weapon-display")
	if not policy_read.ok: result.ok = false; result.name = "<Missing weapon display>"; return result
	var policy: Dictionary = policy_read.record.value
	var display: Dictionary = policy if record.kind == "weapon" else policy.get("armor",{})
	result.disclosure = display.get("profiles",{}).get(record.profile,"hidden-material")
	if result.disclosure != "ordinary-material": return result
	var label: Dictionary = policy.materials.get(record.material,{})
	if record.kind == "armor" and record.material.is_empty(): label = display.get("categories",{}).get(record.category,{})
	if text == null or label.is_empty(): result.ok = false; result.name = "<Missing material name>"; return result
	var material: Dictionary = text.phrase(label)
	if not material.ok: result.ok = false; result.name = "<Missing material text>"; return result
	var args := {"material":material.text}
	args["weapon" if record.kind == "weapon" else "armor"] = base
	var long_name: Dictionary = text.phrase(display.format,args)
	if not long_name.ok: result.ok = false; result.name = "<Missing weapon format>"; return result
	result.material = material.text; result.name = long_name.text
	return result

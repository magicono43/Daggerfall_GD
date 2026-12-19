extends RefCounted
## Explicit physical policies; no species or statistics inferred from AV/body art.
const DOMAIN := "combat.physical"
const VERSION := "physical-combat-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const R = preload("res://scripts/rule/physical_hit.gd")
var include_weapons := true # Application composition explicitly supplies ITEM.
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"actor.baseline","item.construction","npc.archetypes"],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Physical combat uses profiles."
func bundled_contributions() -> Array:
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json"))
	var archery: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/archer_physical.json"))
	if not include_weapons: document.entries = document.entries.filter(func(e: Dictionary): return e.value.kind != "weapon")
	if not include_weapons: archery.entries = archery.entries.filter(func(e: Dictionary): return e.value.kind != "weapon")
	return [{"root":"res://content/combat","file":"physical.json","version":VERSION,"bytes":JSON.stringify(document).to_utf8_buffer()},{"root":"res://content/combat","file":"archer_physical.json","version":VERSION,"bytes":JSON.stringify(archery).to_utf8_buffer()},{"root":"res://content/combat","file":"caster_physical.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/caster_physical.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func runtime(v: Variant) -> Variant:
	# Trusted conversion only AFTER validate_record succeeds. This is not an
	# intake validator and is never applied to an unvalidated mod contribution.
	if v is Dictionary:
		var result := {}
		for key in v: result[key] = v[key] if key == "critical_multiplier" else runtime(v[key])
		return result
	if v is Array:
		var result: Array = []
		for element in v: result.append(runtime(element))
		return result
	if typeof(v) == TYPE_FLOAT and is_finite(v) and v == floor(v): return int(v)
	return v
func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Versioned physical definition/provenance required."
	match v.get("kind"):
		"policy":
			var fields := ["schema","kind","numeric","parts","part_policy","unarmed_bypass","ranks","enemy_armor_scale","enemy_armor_offset","phases","offense","provenance"]
			if v.has("enemy_armor_mode"):
				if v.enemy_armor_mode not in ["base","ceiling"]: return "Explicit enemy armor composition required."
				fields.append("enemy_armor_mode")
			if v.has("source_preference"):
				if v.source_preference not in ["stronger-average","weapon","natural"]: return "Unsupported enemy source preference."
				fields.append("source_preference")
			if not E.keys(v,fields): return "Complete physical policy required."
			if not v.numeric is Dictionary or not v.parts is Dictionary or not v.ranks is Dictionary or v.ranks.is_empty() or v.ranks.size() > 256: return "Explicit bounded physical maps required."
			# Reject nonfinite/fractional/oversized values before any int conversion.
			for key in v.numeric:
				if key in ["critical_mode","critical_multiplier"]: continue
				if not E.N.integer(v.numeric[key],-1000000,1000000): return "Bounded integral physical parameters required."
			if not R.validate_policy(runtime(v.numeric)).is_empty(): return "Invalid physical numeric policy."
			if v.parts.size() != R.PARTS.size(): return "Complete supported body table required."
			var total := 0
			for part in R.PARTS:
				if not E.N.integer(v.parts.get(part),0,1000000): return "Bounded integral body weights required."
				total += int(v.parts[part])
			if total == 0 or v.part_policy not in ["shared","component"] or typeof(v.unarmed_bypass) != TYPE_BOOL: return "Explicit part/material policy required."
			for rank in v.ranks:
				if not E.IDs.valid_id(rank) or not E.N.integer(v.ranks[rank],0,1000000): return "Explicit bounded material ranks required."
			if not E.N.integer(v.enemy_armor_scale,-1000000,1000000) or not E.N.integer(v.enemy_armor_offset,-1000000,1000000): return "Explicit enemy native-armor mapping required."
			if v.phases != ["numeric","payload","wear","strike","physical","reaction"]: return "Supported ordered phase contract required."
			if not E.keys(v.offense,["swings","expertise_divisor","expertise_offset","expertise_hit","group_damage","race_divisors","backstab_dot_min"]) or not v.offense.swings is Dictionary or v.offense.swings.size() > 64 or not v.offense.race_divisors is Dictionary or not E.number(v.offense.backstab_dot_min,-1,1): return "Explicit offensive policy required."
			for key in ["expertise_divisor","expertise_offset","expertise_hit","group_damage"]:
				if not E.N.integer(v.offense[key],1 if key == "expertise_divisor" else 0,1000): return "Bounded offensive operand required."
			for direction in v.offense.swings:
				var swing: Variant = v.offense.swings[direction]
				if not E.IDs.valid_id(direction) or not E.keys(swing,["hit","damage"]) or not E.N.integer(swing.hit,-1000,1000) or not E.N.integer(swing.damage,-1000,1000): return "Explicit bounded swing modifiers required."
			for race in v.offense.race_divisors:
				if not E.IDs.valid_id(race) or not E.N.integer(v.offense.race_divisors[race],1,1000): return "Explicit racial level divisor required."
		"model":
			if not E.keys(v,["schema","kind","model","skill","minimum_rank","natural_rank","components","payload","strike","reaction","group","modifiers","weapon_rules","provenance"]): return "Complete physical model required."
			if v.model not in ["humanoid","monster"] or v.skill not in preload("res://scripts/data/actor_baseline.gd").SKILLS or not E.N.integer(v.minimum_rank,0,1000000) or not E.N.integer(v.natural_rank,0,1000000) or not v.components is Array or v.components.size() > 64: return "Explicit bounded model required."
			var ids := {}
			for component in v.components:
				if not E.keys(component,["id","active","range"]) or not E.IDs.valid_id(component.id) or ids.has(component.id) or typeof(component.active) != TYPE_BOOL or not component.range is Array or component.range.size() != 2: return "Unique typed natural slots required."
				if not E.N.integer(component.range[0],1 if component.active else 0,1000000) or not E.N.integer(component.range[1],component.range[0],1000000): return "Ordered natural range required."
				ids[component.id] = true
			if v.model == "monster" and v.components.filter(func(c: Dictionary): return c.active).is_empty(): return "Monster requires an active natural component."
			for phase in ["payload","strike","reaction"]:
				if not (v[phase] == "none" or E.IDs.valid_id(v[phase])): return "Explicit phase reference or none required."
			if v.group not in ["humanoid","animals","undead","daedra","none"] or not E.keys(v.modifiers,["accuracy","biography","improved_adrenaline","enemy_damage"]): return "Explicit combat classification/modifiers required."
			for key in ["accuracy","biography","enemy_damage"]:
				if not E.N.integer(v.modifiers[key],-1000000,1000000): return "Bounded model modifier required."
			if typeof(v.modifiers.improved_adrenaline) != TYPE_BOOL or not v.weapon_rules is Array or v.weapon_rules.size() > 32: return "Explicit bounded creature weapon policies required."
			var rule_ids := {}
			for rule in v.weapon_rules:
				if not E.keys(rule,["id","category","material","numerator","denominator"]) or not E.IDs.valid_id(rule.id) or rule_ids.has(rule.id) or not (rule.category == "any" or E.IDs.valid_id(rule.category)) or not (rule.material == "any" or E.IDs.valid_id(rule.material)) or not E.N.integer(rule.numerator,0,1000) or not E.N.integer(rule.denominator,1,1000): return "Ordered unique creature policy required."
				rule_ids[rule.id] = true
		"phase":
			if not E.keys(v,["schema","kind","phase","provider","routes","frequency","provenance"]) or v.phase not in ["payload","strike","reaction"] or not E.IDs.valid_id(v.provider) or not E.ids(v.routes) or v.routes.is_empty() or v.routes.size() > 3: return "Typed required effect phase required."
			for route in v.routes:
				if route not in ["weapon","humanoid","monster"]: return "Unsupported phase route."
			var f: Variant = v.frequency
			if not E.keys(f,["every","chance","cooldown_ms","policy"]) or f.policy != "positive-component/every-then-cooldown-then-chance/settled-including-resisted/session" or not E.N.integer(f.every,1,1000000) or not E.N.integer(f.chance,0,100) or not E.N.integer(f.cooldown_ms,0,1000000000000): return "Complete supported effect frequency required."
		"weapon":
			if not E.keys(v,["schema","kind","template","skill","range","category","material_accuracy","material_damage","provenance"]) or not E.IDs.valid_id(v.template) or v.skill not in preload("res://scripts/data/actor_baseline.gd").SKILLS or not E.IDs.valid_id(v.category) or not v.range is Array or v.range.size() != 2: return "Complete explicit weapon mapping required."
			if not E.N.integer(v.range[0],0,1000000) or not E.N.integer(v.range[1],v.range[0],1000000): return "Ordered weapon range required."
			for field in ["material_accuracy","material_damage"]:
				if not v[field] is Dictionary or v[field].is_empty() or v[field].size() > 256: return "Explicit material modifier map required."
				for material in v[field]:
					if not E.IDs.valid_id(material) or not E.N.integer(v[field][material],-1000000,1000000): return "Bounded material modifier required."
		_: return "Unknown physical definition kind."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues: Array = []
	if records.get("stock",{}).get("value",{}).get("kind") != "policy": issues.append({"source":"stock","reason":"Required physical policy absent."})
	var templates: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var ranks := {}
	var rank_values: Array = []
	var categories := {}
	for record: Dictionary in records.values():
		if record.value.kind == "policy":
			ranks.merge(record.value.ranks,true)
			for value in record.value.ranks.values():
				if value not in rank_values: rank_values.append(value)
		if record.value.kind == "weapon": categories[record.value.category] = true
	for id in records:
		var v: Dictionary = records[id].value
		if v.kind == "model":
			for field in ["minimum_rank","natural_rank"]:
				if v[field] not in rank_values: issues.append({"source":id,"target":str(v[field]),"reason":"Explicit model rank must exist in a published material map."})
			for phase in ["payload","strike","reaction"]:
				if v[phase] != "none" and records.get(v[phase],{}).get("value",{}).get("phase") != phase: issues.append({"source":id,"target":v[phase],"reason":"Required typed phase definition absent."})
			for rule in v.weapon_rules:
				if rule.category != "any" and not categories.has(rule.category): issues.append({"source":id,"target":rule.category,"reason":"Unknown creature weapon category."})
				if rule.material != "any" and not ranks.has(rule.material): issues.append({"source":id,"target":rule.material,"reason":"Unknown creature material rule."})
		if v.kind != "weapon": continue
		if templates.get(v.template,{}).get("value",{}).get("type") != "weapon": issues.append({"source":id,"target":v.template,"reason":"Required weapon template absent."})
		var materials: Array = templates.get(v.template,{}).get("value",{}).get("materials",[])
		for material in materials:
			if not ranks.has(material) or not v.material_accuracy.has(material) or not v.material_damage.has(material): issues.append({"source":id,"target":material,"reason":"Complete rank/accuracy/damage material mapping required."})
		for material in v.material_accuracy.keys()+v.material_damage.keys():
			if not ranks.has(material) or material not in materials: issues.append({"source":id,"target":material,"reason":"Unknown weapon material mapping."})
	return issues

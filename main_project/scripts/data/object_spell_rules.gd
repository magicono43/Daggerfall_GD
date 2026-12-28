extends RefCounted
## Supported object operations, their owner policies and stable content choices.
## DATA validates the complete candidate before any runtime provider is published.
const D = preload("res://scripts/magic/definitions.gd")
const Casting = preload("res://scripts/data/casting_rules.gd")
const DOMAIN := "magic.objects"
const VERSION := "magic-objects-v1"
const ACTIONS := ["open","lock","identify","create-item","soul-trap","banish"]
const PROVIDERS := ["magic.open","magic.lock","magic.identify","magic.create-item","magic.soul-trap","magic.banish"]
const GROUPS := ["humanoid","animals","undead","daedra","none"]

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"reference_domains":[DOMAIN,D.DOMAIN,"magic.casting","item.construction","npc.archetypes","item.loot"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Object magic uses profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/magic","file":"object_models.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/object_models.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
static func components(action: String) -> Array:
	return ["duration","chance"] if action == "soul-trap" else ["duration"] if action == "create-item" else ["chance"]
static func ids(value: Variant, empty := false) -> bool:
	if not value is Array or value.size() > 1024 or (not empty and value.is_empty()): return false
	var seen := {}
	for id in value:
		if not D.IDs.valid_id(id) or seen.has(id): return false
		seen[id] = true
	return true
static func banish_valid(o: Variant) -> bool:
	return preload("res://scripts/data/utility_rules.gd").scoped(o,["groups","radius","line_of_sight"]) and D.strings(o.groups,GROUPS) and Casting.number(o.radius,0.001,8192) and o.line_of_sight is bool

func validate_record(id: String, record: Dictionary) -> String:
	if not D.keys(record,["schema","kind","value","provenance"]) or record.schema != VERSION or not record.provenance is Dictionary or record.provenance.is_empty(): return "Complete object schema and provenance required."
	var p: Variant = record.value
	if record.kind == "creation-choice":
		if not p is Dictionary or not p.get("allow_drop",false) is bool: return "Optional temporary ground transfer policy must be boolean."
		var choice_fields := ["label","profiles","category","material","style","quantity"]
		if p.has("allow_drop"): choice_fields.append("allow_drop")
		if p.has("enchantment"):
			if not D.IDs.valid_id(p.enchantment): return "A stable temporary weapon enchantment is required."
			choice_fields.append("enchantment")
		if not D.keys(p,choice_fields) or not p.label is String or p.label.is_empty() or p.label.length() > 256 or not p.profiles is Dictionary or p.profiles.is_empty() or not D.IDs.valid_id(p.category) or not p.material is String or (not p.material.is_empty() and not D.IDs.valid_id(p.material)) or not D.IDs.valid_id(p.style) or not D.N.integer(p.quantity,1,1000000): return "Explicit stable creation choice and quantity required."
		for body in p.profiles:
			if not D.IDs.valid_id(body) or not D.IDs.valid_id(p.profiles[body]): return "Stable body-to-construction mapping required."
		return ""
	if record.kind == "soul":
		return "" if D.keys(p,["body","label","strength"]) and D.IDs.valid_id(p.body) and p.label is String and not p.label.is_empty() and p.label.length() <= 256 and D.N.integer(p.strength,0,1000000000) else "Explicit soul body, label and strength required."
	if record.kind != "effect" or not p is Dictionary or p.get("action") not in ACTIONS: return "Supported object effect required."
	var fields := ["action","school","recipients","save_modifier","options"]
	if not D.keys(p,fields) or p.school not in Casting.SCHOOLS or p.recipients not in ["living-self","living-others","living-any"] or not D.N.integer(p.save_modifier,-1000000,1000000): return "Complete object effect context required."
	var o: Variant = p.options
	match p.action:
		"open","lock":
			if not D.keys(o,["charges","power","recast"]) or not D.N.integer(o.charges,1,64) or o.power not in ["captured","current"] or o.recast not in ["replace","strongest"]: return "Supported door charges, power and recast policy required."
		"identify":
			if not D.keys(o,["batch_limit","knowledge","kinds","enchanted_only"]) or not D.N.integer(o.batch_limit,1,256) or not ids(o.knowledge) or not ids(o.kinds) or not o.enchanted_only is bool: return "Explicit identification batch, knowledge and item eligibility required."
		"create-item":
			if not D.keys(o,["choices","bodies","unit_ms","maximum_units"]) or not ids(o.choices) or not o.bodies is Dictionary or o.bodies.is_empty() or not D.N.integer(o.unit_ms,1,86400000) or not D.N.integer(o.maximum_units,1,1000000): return "Explicit creation choices, actor body mapping and calendar lifetime required."
			for race in o.bodies:
				if not D.IDs.valid_id(race) or not o.bodies[race] is Dictionary or o.bodies[race].is_empty(): return "Explicit actor race/gender body mapping required."
				for gender in o.bodies[race]:
					if not D.IDs.valid_id(gender) or not D.IDs.valid_id(o.bodies[race][gender]): return "Stable actor gender/body mapping required."
		"soul-trap":
			if not D.keys(o,["groups","souls","unit_ms","alignment","maximum_units","maximum_marks","ai_refresh_units","no_container","dispellable"]) or not D.strings(o.groups,GROUPS) or not o.souls is Dictionary or not D.N.integer(o.unit_ms,1,86400000) or o.alignment not in ["shared","relative"] or not D.N.integer(o.maximum_units,1,1000000) or not D.N.integer(o.maximum_marks,1,128) or not D.N.integer(o.ai_refresh_units,0,o.maximum_units) or o.no_container not in ["prevent","death"] or not o.dispellable is bool: return "Supported soul eligibility, lifetime, mark bound, AI refresh and no-container policy required."
			for body in o.souls:
				if not D.IDs.valid_id(body) or not D.IDs.valid_id(o.souls[body]): return "Stable soul body mapping required."
		"banish":
			if not banish_valid(o): return "Explicit banishment scope, groups, metre radius and obstruction policy required."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var effects: Dictionary = resources.get(D.DOMAIN+":catalog",{}).get("records",{})
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var issues := []
	for id: String in rows:
		var r: Dictionary = rows[id].value; var p: Dictionary = r.value
		if r.kind == "creation-choice":
			if p.has("enchantment"):
				var power: Dictionary = resources.get("item.loot:catalog",{}).get("records",{}).get(p.enchantment,{}).get("value",{})
				if power.get("kind")!="magic-power" or power.has("artifact"):
					issues.append({"source":id,"target":p.enchantment,"reason":"Temporary weapons require regular magic."})
			for body in p.profiles:
				var item: Dictionary = construction.get(p.profiles[body],{}).get("value",{})
				if p.has("enchantment") and item.get("type")!="weapon": issues.append({"source":id,"reason":"Only an individual summoned weapon can carry regular magic."})
				if item.get("kind") != "template" or body not in item.get("bodies",[]) or not item.get("styles",{}).get(p.category,{}).has(p.style) or (not p.material.is_empty() and p.material not in item.get("materials",[])) or (p.category == "weapon" and p.material.is_empty()): issues.append({"source":id,"reason":"Creation requires an existing compatible ITEM body/profile/style/material."})
				if p.quantity > 1 and item.get("type") != "ammo": issues.append({"source":id,"reason":"Individual equipment creation requires quantity one."})
			continue
		if r.kind == "soul":
			if resources.get("npc.archetypes:catalog",{}).get("records",{}).get(p.body,{}).get("value",{}).get("kind") != "body": issues.append({"source":id,"reason":"Resolved soul body required."})
			continue
		var d: Dictionary = effects.get(id,{}).get("value",{})
		if d.get("kind") != "effect" or d.get("provider") != "magic."+p.action or d.get("provider_version") != "1.0.0" or d.get("components") != components(p.action) or resources.get("magic.casting:profiles",{}).get("records",{}).get(id,{}).get("value",{}).get("value",{}).get("school") != p.school: issues.append({"source":id,"reason":"Matching object effect definition, component order and cost required."})
		if p.action in ["open","lock"]:
			if p.recipients != "living-self" or not D.strings(d.get("targets",[]),["self","touch","projectile"]) or d.get("elements") != ["magic"]: issues.append({"source":id,"reason":"Door powers support self preparation or direct touch/projectile with Magic."})
		elif p.action != "soul-trap" and (d.get("targets") != ["self"] or p.recipients != "living-self"): issues.append({"source":id,"reason":"This object operation requires the qualified self adapter."})
		if p.action == "create-item":
			var supported_bodies: Array = construction.get("policy",{}).get("value",{}).get("bodies",[])
			for race in p.options.bodies:
				for body: String in p.options.bodies[race].values():
					if body not in supported_bodies: issues.append({"source":id,"target":body,"reason":"Creation actor mapping requires a supported ITEM body."})
			for choice in p.options.choices:
				if rows.get(choice,{}).get("value",{}).get("kind") != "creation-choice": issues.append({"source":id,"target":choice,"reason":"Missing stable creation choice."})
		if p.action == "soul-trap":
			for body in p.options.souls:
				if rows.get(p.options.souls[body],{}).get("value",{}).get("value",{}).get("body") != body: issues.append({"source":id,"target":body,"reason":"Soul mapping requires its exact resolved body definition."})
	for id: String in effects:
		var d: Dictionary = effects[id].value
		if d.get("kind") == "effect" and d.get("provider") in PROVIDERS and rows.get(id,{}).get("value",{}).get("kind") != "effect": issues.append({"source":id,"reason":"Reserved object provider needs its validated executable model."})
	return issues

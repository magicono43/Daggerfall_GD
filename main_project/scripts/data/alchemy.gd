extends RefCounted
## ITEM owns the selected physical recipe or bottle. DATA binds the paper's
## ingredient multiset to its exact output and MAGIC's executable recipe index.
const Magic = preload("res://scripts/magic/definitions.gd")
const DEFENSES := ["on_cast_chance","effect_save","absorption","reflection","resistance"]
const PROVIDERS := [
	"magic.heal-health","magic.resource-heal","magic.timed-fortify","magic.timed-free-action",
	"magic.timed-elemental-resistance","magic.condition-cure-poison","magic.condition-cure-disease",
	"magic.timed-water-breathing","magic.timed-water-walking","magic.timed-slow-fall",
	"magic.timed-levitation","magic.timed-chameleon","magic.timed-shadow","magic.timed-invisibility",
	"magic.timed-paralysis","magic.timed-silence"
]

static func _labels(value: Variant) -> bool:
	if not value is Dictionary or not value.has("en"): return false
	for lang: String in value:
		if lang.is_empty() or not value[lang] is String or value[lang].strip_edges().is_empty() or value[lang].length() > 256: return false
	return true

static func _text(labels: Dictionary, locale: String) -> String:
	return labels.get(locale,labels.get(locale.replace("-","_").get_slice("_",0),labels.en))

static func reason(v: Dictionary) -> String:
	if v.type == "ingredient":
		return "Inert ingredients cannot declare powers." if v.has("special") else ""
	var spec: Variant = v.get("special")
	if v.type == "drug":
		if not Magic.keys(spec,["effect","identified","require_identification","label","unknown","elemental","save"]) or not Magic.IDs.valid_id(spec.effect) or not _labels(spec.label) or not _labels(spec.unknown):
			return "Drug requires a named poison exposure and disclosure policy."
		for key in ["identified","require_identification","elemental","save"]:
			if not spec[key] is bool: return "Explicit drug access and exposure flags required."
		return ""
	if not spec is Dictionary or not Magic.N.integer(spec.get("price"),0,1000000000) or not _labels(spec.get("label")):
		return "Explicit alchemy price and translated name required."
	if v.type == "recipe":
		if spec.size() != 5 or not _labels(spec.get("weight")) or not Magic.IDs.valid_id(spec.get("output")) or not spec.get("ingredients") is Dictionary or spec.ingredients.is_empty():
			return "Required recipe output and ingredients missing."
		for id: String in spec.ingredients:
			if not Magic.IDs.valid_id(id) or not Magic.N.integer(spec.ingredients[id],1,2147483647): return "Invalid ingredient identity or quantity."
		return ""
	var fields := ["recipe","version","price","label","unknown","info_record","identified","potency","defenses","effects"]
	if spec.has("require_identification"):
		if not spec.require_identification is bool: return "Bottle identification requires a boolean."
		fields.append("require_identification")
	if not Magic.keys(spec,fields) or not Magic.IDs.valid_id(spec.recipe) or not Magic.N.integer(spec.version,1,1) or not Magic.N.integer(spec.info_record,0,65534):
		return "Versioned bottle contents required."
	if not _labels(spec.unknown) or not spec.identified is bool or (not (spec.potency is String and spec.potency == "drinker-level") and not Magic.N.integer(spec.potency,1,1000000)):
		return "Supported disclosure and potency policies required."
	if not Magic.keys(spec.defenses,DEFENSES) or not spec.defenses.values().all(func(x): return x is bool):
		return "Potion defense policies must be declared separately."
	if not spec.effects is Array or spec.effects.is_empty() or _payload(spec).length() > 16384: return "A complete storable dose is required."
	for e: Variant in spec.effects:
		if not Magic.keys(e,["effect","variant","settings","provider","version"]) or not Magic.IDs.valid_id(e.effect) or not Magic.IDs.valid_id(e.variant) or not e.settings is Dictionary or e.provider not in PROVIDERS or not e.version is String or e.version != "1.0.0":
			return "Unsupported potion component or provider version."
	return ""

static func _issue(row: Dictionary, target: String, why: String, field := "special", related := {}, incompatible := "") -> Dictionary:
	return Magic.recipe_issue(row,target,why,field,related,incompatible)

static func incompatible_field(e: Dictionary, definition: Dictionary) -> String:
	if definition.get("kind") != "effect": return "kind"
	if definition.provider != e.provider: return "provider"
	if definition.provider_version != e.version: return "provider_version"
	if e.variant not in definition.variants: return "variants"
	if "self" not in definition.targets: return "targets"
	if "magic" not in definition.elements: return "elements"
	if not definition.services.potions: return "services"
	if not Magic.settings_reason(e.settings,definition.components).is_empty(): return "components"
	return ""

## Reject a guaranteed overflow before publication. Drinker-level settings
## must fit at level one and are checked again at the actual captured level.
static func _power_issue(row: Dictionary, e: Dictionary, resources: Dictionary) -> Dictionary:
	var potency: Variant = row.value.special.potency
	var level := 1 if potency is String else int(potency)
	var timed: bool = e.provider in Magic.TIMED_PROVIDERS
	var model_id := "magic.timed:profiles" if timed else "magic.health:profiles"
	var model: Dictionary = resources.get(model_id,{}).get("records",{}).get(e.effect,{})
	var profile: Dictionary = model.get("value",{}).get("value",{})
	if timed and e.settings.has("duration") and profile.has("maximum_units"):
		var duration: Dictionary = e.settings.duration
		if int(duration.base)+int(duration.plus)*(level/int(duration.per_level)) > int(profile.maximum_units):
			return _issue(row,e.effect,"Potion duration exceeds the effect's supported domain.","special",model,"value")
	if e.settings.has("magnitude") and not preload("res://scripts/magic/resource_effects.gd").magnitude_bound(e,level,profile):
		return _issue(row,e.effect,"Potion magnitude exceeds the receiver's supported domain.","special",model,"value")
	return {}

static func issues(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var inputs: Dictionary = resources.get("item-spell.inputs:catalog",{}).get("records",{})
	var effects: Dictionary = resources.get("magic.definitions:catalog",{}).get("records",{})
	var errors := []
	var signatures := {}
	for id: String in records:
		var row: Dictionary = records[id]
		var v: Dictionary = row.value
		if v.get("type") == "drug":
			var exposure: String = v.special.effect
			var model: Dictionary = resources.get("magic.conditions:profiles",{}).get("records",{}).get(exposure,{})
			var terms: Dictionary = model.get("value",{}).get("value",{})
			if model.get("value",{}).get("kind") != "model" or terms.get("action") != "poison" or terms.get("save_type") != "poison" or terms.get("recipients") not in ["living-any","living-self"] or terms.candidates.size() != 1:
				var field := "special.effect" if row.get("fields",{}).has("special.effect") else "special"
				errors.append(_issue(row,exposure,"A dose requires one self-eligible poison model.",field,model,"value"))
		elif v.get("type") == "ingredient":
			if not inputs.get(v.template,{}).get("value",{}).get("data",{}).get("isIngredient",false):
				errors.append(_issue(row,v.template,"Ingredient must resolve to an ingredient template.","template",inputs.get(v.template,{}),"data"))
		elif v.get("type") == "recipe":
			var spec: Dictionary = v.special
			var amounts := {}
			for key: String in spec.ingredients:
				var profile: Dictionary = records.get(key,{}).get("value",{})
				var ingredient: Dictionary = inputs.get(profile.get("template",""),{}).get("value",{})
				if profile.get("type") not in ["ingredient","accessory"]:
					errors.append(_issue(row,key,"Recipe ingredient profile unavailable.","special",records.get(key,{}),"type"))
				elif not ingredient.get("data",{}).get("isIngredient",false):
					errors.append(_issue(row,key,"Unsupported recipe input.","special",inputs.get(profile.template,{}),"data"))
				else:
					amounts[profile.template] = int(amounts.get(profile.template,0))+int(spec.ingredients[key])
			var signature := JSON.stringify(amounts,"",true,true)
			if signatures.has(signature):
				errors.append(_issue(row,signatures[signature],"Ambiguous ingredient quantities.","special",records[signatures[signature]],"special"))
			signatures[signature] = id
			var output: Dictionary = records.get(spec.output,{}).get("value",{})
			if output.get("type") != "potion" or output.special.recipe != id:
				errors.append(_issue(row,spec.output,"Recipe requires its declared potion.","special",records.get(spec.output,{}),"type" if output.get("type") != "potion" else "special"))
		elif v.get("type") == "potion":
			var spec: Dictionary = v.special
			var paper: Dictionary = records.get(spec.recipe,{}).get("value",{})
			if paper.get("type") != "recipe" or paper.special.output != id:
				errors.append(_issue(row,spec.recipe,"Required recipe does not produce this potion.","special",records.get(spec.recipe,{}),"type" if paper.get("type") != "recipe" else "special"))
			# Component-only ITEM fixtures do not compose MAGIC. Production
			# requires its registered catalog and validates every ordered entry.
			if not resources.has("magic.definitions:catalog"): continue
			var index: Dictionary = effects.get(spec.recipe,{}).get("value",{})
			var primary: Dictionary = spec.effects[0]
			if index.get("kind") != "recipe" or index.effect != primary.effect or index.variant != primary.variant:
				var field := "kind" if index.get("kind") != "recipe" else ("effect" if index.effect != primary.effect else "variant")
				errors.append(_issue(row,spec.recipe,"MAGIC recipe does not match its primary effect.","special",effects.get(spec.recipe,{}),field))
			for e: Dictionary in spec.effects:
				var definition: Dictionary = effects.get(e.effect,{}).get("value",{})
				var field := incompatible_field(e,definition)
				if not field.is_empty():
					errors.append(_issue(row,e.effect,"Potion requires compatible self effect, settings and version.","special",effects.get(e.effect,{}),field))
				elif e.settings.has("magnitude") or e.settings.has("duration"):
					var unsafe := _power_issue(row,e,resources)
					if not unsafe.is_empty(): errors.append(unsafe)
	return errors

## Canonical bytes fit the existing homogeneous per-unit text field. Only
## gameplay properties belong here. Presentation edits never define potency.
static func _payload(spec: Dictionary) -> String:
	return JSON.stringify({"potency":spec.potency,"defenses":spec.defenses,"effects":spec.effects},"",true,true)

## The v1 shipped field records initial learning. Ordinary DFU bottles also
## have a public label. Preserve the signed definition (and old false learning
## bit at validation). A replacement special owns disclosure outright.
static func public_bottle(row: Dictionary) -> bool:
	var source: Dictionary = row.fields.get("special",{})
	return source.get("provider") == "@shipped/item-construction-v1" and source.get("file") == "alchemy.json" and row.value.template == "dfu-item-083" and row.value.type == "potion"

static func apply(record: Dictionary, v: Dictionary) -> void:
	if v.type == "ingredient":
		record.state.contents = {"substance":v.template}
		return
	var spec: Dictionary = v.special
	if v.type == "drug":
		record.state.contents = {"effect":spec.effect,"policy":JSON.stringify({"elemental":spec.elemental,"save":spec.save,"require_identification":spec.require_identification})}
		record.state.knowledge = {"identity":spec.identified}
		return
	record.value = int(spec.price)
	if v.type == "recipe":
		record.state.contents = {"recipe":record.profile}
	else:
		record.state.contents = {"recipe":spec.recipe,"version":int(spec.version),"payload":_payload(spec)}
		record.state.knowledge = {"identity":spec.identified}

static func recipe_text(payload: Dictionary, registry: RefCounted, _locale := "en") -> String:
	if not registry or not Magic.IDs.valid_id(payload.get("recipe")): return ""
	var read: Dictionary = registry.query("item.construction","profiles",payload.recipe)
	if not read.ok or read.record.value.get("type") != "recipe": return ""
	var required: Dictionary = read.record.value.special.ingredients
	var lines := PackedStringArray()
	for key: String in required:
		var profile: Dictionary = registry.query("item.construction","profiles",key)
		if not profile.ok: return ""
		var source: Dictionary = registry.query("item-spell.inputs","catalog",profile.record.value.template)
		if not source.ok or not source.record.value.data.isIngredient: return ""
		var label: String = source.record.value.data.name
		if int(required[key]) > 1: label += " x%d" % int(required[key])
		lines.append(label)
	return "\n".join(lines)

static func disclosure(record: Dictionary, v: Dictionary, _registry: RefCounted = null, locale := "en") -> Dictionary:
	if record.kind == "ingredient": return {"ok":true,"applicable":false}
	var label := _text(v.special.label,locale)
	if record.kind in ["potion","drug"] and not record.state.knowledge.get("identity",false):
		label = _text(v.special.unknown,locale)
	var info := label
	if record.kind == "recipe":
		var weight: float = record.weight_kg*record.quantity
		var kg := str(int(weight)) if weight == floor(weight) else "%.2f" % weight
		info += "\n"+_text(v.special.weight,locale).replace("%kg",kg)
	return {"ok":true,"applicable":true,"name":label,"info":info,"info_record":v.special.get("info_record")}

## Resolve an exact presently accessible paper. A mixer must revalidate this
## read at each selection. Keeping the result grants no lasting entitlement.
static func possessed_recipe(core: RefCounted, owner: Object, target: Dictionary) -> Dictionary:
	var rejected := {"ok":false,"kind":"inaccessible_recipe","reason":"Select an available recipe."}
	if target.get("session") != core.snapshot().session or target.get("actor") != core.player_actor or not target.get("id") is Dictionary: return rejected
	var source: Dictionary = core.items.inspect(target.session,target.id)
	if not source.ok: return rejected
	var item: Dictionary = source.record
	if item.kind != "recipe" or item.revision != target.get("item_revision") or item.custody.get("container") != target.get("inventory") or item.custody.context != target.get("context"): return rejected
	var resolved: Dictionary = core.items.resolve_use(owner,target,"recipe")
	if not resolved.ok or resolved.get("record") != item: return rejected
	var read: Dictionary = core.items.definition(item.profile)
	if not read.ok or item.state.contents.get("recipe") != item.profile: return rejected
	var spec: Dictionary = read.record.value.special
	return {"ok":true,"recipe":item.profile,"output":spec.output,"ingredients":spec.ingredients.duplicate(true)}

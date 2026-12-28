extends RefCounted
## MAGIC validates DATA candidates. Indexes are installed only for a wholly valid
## candidate; DefinitionRegistry gates every point query on actual publication.
const DOMAIN := "magic.definitions"
const VERSION := "magic-definitions-v1"
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Inputs = preload("res://scripts/data/item_spell_inputs.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const Icons = preload("res://scripts/data/spell_icons.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const TARGETS := ["self","touch","projectile","area-self","area-range"]
const TIMED_PROVIDERS := ["magic.timed-fortify","magic.timed-paralysis","magic.timed-silence","magic.timed-free-action","magic.timed-regeneration","magic.timed-damage-over-time","magic.timed-shield","magic.timed-elemental-resistance","magic.timed-spell-absorption","magic.timed-spell-reflection","magic.timed-light","magic.timed-invisibility","magic.timed-chameleon","magic.timed-detection","magic.timed-slow-fall","magic.timed-levitation","magic.timed-water-walking","magic.timed-water-breathing","magic.timed-climbing","magic.timed-jumping","magic.timed-shadow","magic.timed-comprehend-languages","magic.timed-spell-resistance"]
const IMMEDIATE_PROVIDERS := ["magic.morph-self","magic.heal-health","magic.damage-health","magic.resource-heal","magic.resource-damage","magic.resource-transfer","magic.attribute-drain","magic.attribute-repair","magic.attribute-transfer","magic.condition-poison","magic.condition-disease","magic.condition-cure-poison","magic.condition-cure-disease","magic.charm","magic.pacify","magic.cure-paralysis","magic.dispel-magic","magic.recall","magic.open","magic.lock","magic.identify","magic.create-item","magic.soul-trap","magic.banish","magic.disintegrate"]
const ELEMENTS := ["fire","cold","poison","shock","magic"]
# Supported stock icon-atlas choices. Wider source icon values remain optional
# presentation metadata; this does not reinterpret them as another atlas cell.
const SPELL_ICON_COUNT := Icons.CLASSIC_COUNT
var _ticket := -1
var _index := {}
var _pending := {}
var _providers := {}
var _staged := {}
var _sealed := false
var _health_families := false
var builds := 0
var measurements := {}
func dispose() -> void:
	_index.clear(); _pending.clear(); _providers.clear(); _staged.clear()

## First-party executable families are composed by startup, not package claims.
## Unimplemented providers still remain unavailable; trusted mod execution is separate.
func enable_health_families() -> void: _health_families = true

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["catalog"],"reference_domains":[DOMAIN,Inputs.DOMAIN,"item.loot","magic.casting",Geo.DOMAIN],"reference_projection":{Geo.DOMAIN:"selected_values"},"capabilities":["data."+VERSION]}
## Only mod-designated sites need a geography lookup, never the full atlas.
func reference_targets(_domain: String, resources: Dictionary) -> Array:
	return resources.get(DOMAIN+":catalog",{}).get("records",{}).get("career-passives",{}).get("value",{}).get("holy_interiors",[])

func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "Magic definitions use catalog."
func bundled_contributions() -> Array:
	var result := []
	for file in ["definitions.json","transformations.json","enemy_spells.json","timed_spells.json","timed_free_action.json","defense_spells.json","counter_spells.json","utility_spells.json","movement_spells.json","resource_spells.json","attribute_spells.json","condition_spells.json","object_spells.json","additional_spells.json","potion_recipes.json","potion_providers.json"]: result.append({"root":"res://content/magic","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/magic/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}

## Provider declarations are capabilities, never factories/no-op effect handlers.
## External runtime families require their own qualification. First-party health
## is composed separately; controlled declarations cannot authorize execution.
func stage_provider(id: String, version: String, owner: RefCounted, controlled := false) -> Dictionary:
	if _sealed: return fail("registration_closed","Restart to register effect providers.")
	if not controlled: return fail("runtime_provider_unqualified","External runtime effect providers require qualification. Controlled conversion providers must identify themselves.")
	if id in IMMEDIATE_PROVIDERS+TIMED_PROVIDERS: return fail("reserved_provider","First-party effect providers cannot be replaced by controlled declarations.")
	if not IDs.valid_id(id) or not IDs.valid_version(version) or owner == null or _staged.has(id): return fail("invalid_provider","Unique explicit provider identity/version required.")
	_staged[id] = {"version":version,"owner":weakref(owner),"controlled":controlled}
	return {"ok":true}
func prepare_providers(mods: RefCounted) -> Dictionary:
	_sealed = true; _providers.clear()
	if _health_families:
		for id in IMMEDIATE_PROVIDERS+TIMED_PROVIDERS: _providers[id] = {"version":"1.0.0","owner":weakref(self),"controlled":false}
	for id: String in _staged:
		var p: Dictionary = _staged[id]
		if p.owner.get_ref() == null or not mods.formula_provider(id,p.version).ok: return fail("unavailable_provider","Effect provider is not package-attested: "+id)
		_providers[id] = p
	return {"ok":true}
static func fail(kind: String, reason: String, context := {}) -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}.merged(context)
static func keys(v: Variant, fields: Array) -> bool: return v is Dictionary and v.size() == fields.size() and v.has_all(fields)
static func strings(v: Variant, allowed: Array, empty := false) -> bool:
	if not v is Array or (not empty and v.is_empty()): return false
	var seen := {}
	for s in v:
		if not s is String or s not in allowed or seen.has(s): return false
		seen[s] = true
	return true
static func ids(v: Variant) -> bool:
	if not v is Array: return false
	var seen := {}
	for s in v:
		if not IDs.valid_id(s) or seen.has(s): return false
		seen[s] = true
	return true
func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Explicit magic schema/provenance required."
	match v.get("kind"):
		"transformation":
			return preload("res://scripts/data/transformation_rules.gd").reason(_id,v)
		"career-passives":
			if _id != "career-passives" or not keys(v,["schema","kind","dawn_hour","dusk_hour","interval_minutes","regeneration","sunlight_damage","holy_damage","holy_interiors","reduced_percent","hearing_percent","provenance"]): return "Complete career passive rules required."
			if not N.integer(v.dawn_hour,0,22) or not N.integer(v.dusk_hour,int(v.dawn_hour)+1,23): return "Ordered daylight hours required."
			if not N.integer(v.interval_minutes,1,1440) or not N.integer(v.reduced_percent,0,100) or not N.integer(v.hearing_percent,100,400): return "Invalid career interval, penalty or hearing range."
			if not v.holy_interiors is Array: return "Interior site references required."
			var sites := {}
			for site in v.holy_interiors:
				if not Geo.valid_ref(site) or sites.has(site): return "Distinct qualified holy site references required."
				sites[site] = true
			for key in ["regeneration","sunlight_damage","holy_damage"]:
				if not N.integer(v[key],1,1000000): return "Bounded career health amounts required."
		"effect":
			if not keys(v,["schema","kind","label","provider","provider_version","components","targets","elements","variants","classic","services","recipes","provenance"]): return "Complete effect definition required."
			if not v.label is String or v.label.is_empty() or not IDs.valid_id(v.provider) or not IDs.valid_version(v.provider_version): return "Effect label and provider compatibility required."
			if not strings(v.components,["duration","chance","magnitude"],true) or not strings(v.targets,TARGETS) or not strings(v.elements,ELEMENTS) or not ids(v.variants) or v.variants.is_empty() or not ids(v.recipes): return "Explicit supported components, targets, elements and variant/recipe IDs required."
			if not keys(v.services,["spellmaking","enchanting","potions"]) or not v.services.values().all(func(x): return x is bool): return "Explicit service eligibility required."
			if not v.classic is Array: return "Classic mappings required."
			for m in v.classic:
				if not keys(m,["type","subtype","variant"]) or not N.integer(m.type,0,127) or not N.integer(m.subtype,-1,127) or m.variant not in v.variants: return "Explicit signed classic mapping/variant required."
		"spell":
			if not keys(v,["schema","kind","name","variant","target","element","icon","effects","provenance"]): return "Complete native spell required."
			if not v.name is String or v.name.is_empty() or not IDs.valid_id(v.variant) or v.target not in TARGETS or v.element not in ELEMENTS or not Icons.choice(v.icon,true) or not v.effects is Array or v.effects.is_empty(): return "Nonempty native spell/settings required."
			for e in v.effects:
				if not keys(e,["effect","variant","settings"]) or not IDs.valid_id(e.effect) or not IDs.valid_id(e.variant) or not e.settings is Dictionary: return "Complete ordered native components required."
		"offer":
			if not keys(v,["schema","kind","spell","usage","service","source","version","provenance"]): return "Complete spell offer required."
			if v.usage!="purchase" or v.service not in ["mage-spells","spells"] or not IDs.valid_id(v.spell) or not IDs.valid_id(v.source) or not IDs.valid_version(v.version): return "Invalid offer usage, service, source, spell or version."
		"policy":
			if v.get("duplicates","unique") not in ["unique","paid-copy"]: return "Unsupported duplicate policy."
			if not keys(v,["schema","kind","require_spellbook","book_templates","provenance"]+(["duplicates"] if v.has("duplicates") else [])) or not v.require_spellbook is bool or not ids(v.book_templates) or v.book_templates.is_empty(): return "Explicit spellbook access policy required."
		"recipe":
			if not keys(v,["schema","kind","effect","variant","provenance"]) or not IDs.valid_id(v.effect) or not IDs.valid_id(v.variant): return "Recipe index reference required."
		_: return "Unknown magic definition kind."
	return ""
static func settings_reason(settings: Dictionary, components: Array) -> String:
	if settings.size() != components.size() or not settings.has_all(components): return "Settings must exactly match supported components."
	for c: String in components:
		var fields: Array = ["base_min","base_max","plus_min","plus_max","per_level"] if c == "magnitude" else ["base","plus","per_level"]
		var s: Variant = settings[c]
		if not keys(s,fields): return "Complete "+c+" settings required."
		for field in fields:
			if not N.integer(s[field],1 if field == "per_level" else 0,2147483647): return "Invalid "+c+"."+field
		if c == "magnitude" and (s.base_min > s.base_max or s.plus_min > s.plus_max): return "Reversed magnitude endpoints."
	return ""
func _provider(effect: Dictionary) -> Dictionary:
	var p: Dictionary = _providers.get(effect.provider,{})
	var supported := true
	if effect.provider in ["magic.heal-health","magic.damage-health"]: supported = "magnitude" in effect.components and "duration" not in effect.components
	return {"available":supported and not p.is_empty() and p.version == effect.provider_version and p.owner.get_ref() != null,"controlled":p.get("controlled",false),"provider":effect.provider,"version":effect.provider_version}
func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket; _index.clear(); _pending.clear()
## Attribute broken recipe links to the actual incompatible field. A later
## edit to provenance, labels or another field cannot become a repair choice.
static func recipe_issue(row: Dictionary, target: String, why: String, field: String, related := {}, incompatible := "") -> Dictionary:
	if not incompatible.is_empty() and related.has("fields"):
		var mismatch := recipe_issue(related,target,why,incompatible)
		if mismatch.omittable: return mismatch
	var origin: Dictionary = row.get("fields",{}).get(field,{})
	var identity: Dictionary = row.get("identity",{})
	var token: String = origin.get("token","")
	return {"source":identity.get("record",DOMAIN),"target":target,"reason":why,"referring":identity,
		"provider":origin,"token":token,"omittable":not token.is_empty() and not str(origin.provider).begins_with("@shipped/")}

func _build(resources: Dictionary) -> Dictionary:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var index := {"offers":{},"effects":{},"spells":{},"mappings":{},"variants":{},"recipes":{},"sources":{},"legacy":{},"policy":{}}
	var issues := []
	for id: String in records:
		var record: Dictionary = records[id]; var v: Dictionary = record.value
		match v.kind:
			"effect":
				index.effects[id] = record
				for variant: String in v.variants:
					if index.variants.has(variant): issues.append({"source":id,"target":variant,"reason":"Variant collision."})
					index.variants[variant] = id
				for m: Dictionary in v.classic:
					var key := "%d:%d" % [int(m.type),int(m.subtype)]
					if index.mappings.has(key): issues.append({"source":id,"target":key,"reason":"Classic effect mapping collision."})
					index.mappings[key] = {"effect":id,"variant":m.variant}
			"spell": index.spells[id] = record
			"offer":
				if not index.offers.has(v.service): index.offers[v.service] = {}
				index.offers[v.service][id] = v
			"recipe": index.recipes[id] = record
			"policy":
				if id != "access": issues.append({"source":id,"reason":"Only the access policy is supported."})
				index.policy = v
	for id: String in index.effects:
		var v: Dictionary = index.effects[id].value
		for recipe: String in v.recipes:
			if not index.recipes.has(recipe) or index.recipes[recipe].value.effect != id:
				issues.append(recipe_issue(index.effects[id],recipe,"Required recipe-index reference missing or foreign.","recipes",records.get(recipe,{}),"effect" if index.recipes.has(recipe) else "kind"))
	for id: String in index.recipes:
		var r: Dictionary = index.recipes[id].value
		if not index.effects.has(r.effect):
			issues.append(recipe_issue(index.recipes[id],r.effect,"Recipe effect missing.","effect",records.get(r.effect,{}),"kind"))
		elif r.variant not in index.effects[r.effect].value.variants:
			issues.append(recipe_issue(index.recipes[id],r.effect,"Recipe variant mismatch.","variant",index.effects[r.effect],"variants"))
		elif id not in index.effects[r.effect].value.recipes:
			issues.append(recipe_issue(index.recipes[id],r.effect,"Recipe membership missing.","effect",index.effects[r.effect],"recipes"))
	for id: String in index.spells:
		var checked := _check_spell(index.spells[id].value,index,true)
		if not checked.ok:
			var row: Dictionary = index.spells[id]
			var origin: Dictionary = row.fields[checked.get("field","effects")]
			issues.append({"source":id,"target":checked.get("target",""),"reason":checked.reason,"referring":row.identity,"provider":origin,"token":origin.get("token",""),"omittable":not str(origin.provider).begins_with("@shipped/")})
	for id: String in resources.get(Inputs.DOMAIN+":catalog",{}).get("records",{}):
		var record: Dictionary = resources[Inputs.DOMAIN+":catalog"].records[id]
		if record.value.kind != "spell_source": continue
		if index.spells.has(id): issues.append({"source":DOMAIN+":catalog#"+id,"target":Inputs.DOMAIN+":catalog#"+id,"reason":"Native and converted classic spells must have distinct stable IDs: "+id})
		index.sources[id] = record
		var key: String = str(int(record.value.data.legacy_index))
		if not index.legacy.has(key): index.legacy[key] = []
		index.legacy[key].append(id)
	# Resolve advanced delivery against precisely the same mappings as
	# grants and offers. A later unrelated patch cannot own this diagnostic.
	var rules: Dictionary = resources.get("magic.casting:profiles",{}).get("records",{}).get("default",{})
	var overrides: Dictionary = rules.get("value",{}).get("value",{}).get("spells",{})
	for id: String in overrides:
		if not overrides[id].has("delivery"): continue
		var resolved: Dictionary = index.spells[id].value if index.spells.has(id) else {}
		if index.sources.has(id):
			var converted := _convert(id,index.sources[id],index,true)
			if converted.ok: resolved = converted.spell
		var reason := "Missing or unsupported spell."
		if not resolved.is_empty(): reason = preload("res://scripts/data/spell_delivery.gd").compatible(overrides[id].delivery,resolved,index.effects)
		if not reason.is_empty(): issues.append(recipe_issue(rules,id,id+".delivery: "+reason,"value"))
	for service in index.offers:
		for id in index.offers[service]:
			var ref: String = records[id].value.spell
			var supported := _check_spell(index.spells[ref].value,index,true) if index.spells.has(ref) else (_convert(ref,index.sources[ref],index,true) if index.sources.has(ref) else {})
			if not supported.get("ok",false) or supported.get("controlled",false):
				issues.append(recipe_issue(records[id],ref,"Spell offer requires complete executable support.","spell"))
	if records.get("career-passives",{}).get("value",{}).get("kind") != "career-passives":
		issues.append({"source":DOMAIN,"reason":"Required career passive rules missing."})
	issues.append_array(holy_site_issues(resources))
	if index.policy.is_empty(): issues.append({"source":DOMAIN,"reason":"Required learned access policy missing."})
	else:
		for id: String in index.policy.book_templates:
			if resources.get(Inputs.DOMAIN+":catalog",{}).get("records",{}).get(id,{}).get("value",{}).get("kind") != "item": issues.append({"source":"access","target":id,"reason":"Required explicit spellbook template missing."})
	return {"index":index,"issues":issues}
func holy_site_issues(resources: Dictionary) -> Array:
	var issues := []
	for site: String in reference_targets(Geo.DOMAIN,resources):
		var target: Dictionary = resources.get(Geo.DOMAIN+":"+site.get_slice("#",0),{}).get("records",{}).get(site.get_slice("#",1),{})
		if target.get("value",{}).get("kind") == "location": continue
		var row: Dictionary = resources[DOMAIN+":catalog"].records["career-passives"]
		var origin: Dictionary = row.fields.holy_interiors
		issues.append({"source":"career-passives","target":site,"reason":"Holy interior requires a resolved WORLD location.",
			"referring":row.identity,"provider":origin,"token":origin.get("token",""),"omittable":not str(origin.provider).begins_with("@shipped/")})
	return issues

func _transformation_issues(records: Dictionary, index: Dictionary) -> Array:
	var issues := []
	for id: String in records:
		var rule: Dictionary = records[id].value
		if rule.kind!="transformation": continue
		for other: String in rule.compatible:
			var peer: Dictionary = records.get(other,{}).get("value",{})
			if peer.get("kind")!="transformation" or id not in peer.compatible:
				issues.append(recipe_issue(records[id],other,"Transformations require mutual compatibility and distinct priorities.","compatible",records.get(other,{}),"compatible"))
			elif peer.priority==rule.priority and id<other:
				var conflict := recipe_issue(records[id],other,"Compatible transformations need distinct priorities.","priority",records[other],"priority")
				if not conflict.omittable: conflict = recipe_issue(records[id],other,conflict.reason,"compatible",records[other],"compatible")
				issues.append(conflict)
		for field in ["abilities","form_abilities"]:
			for spell: String in rule[field]:
				var checked := _check_spell(index.spells[spell].value,index,true) if index.spells.has(spell) else (_convert(spell,index.sources[spell],index,true) if index.sources.has(spell) else {})
				if not checked.get("semantic_ready",false):
					issues.append(recipe_issue(records[id],spell,"Transformation requires an executable ability.",field))
	return issues

func validate_references(resources: Dictionary) -> Array:
	var started := Time.get_ticks_usec()
	var built := _build(resources)
	# Consumer errors block the entire publication. Other reference validators
	# can still check valid spells under this same ticket until finish_candidate.
	_pending = built.index if built.issues.is_empty() else {}
	if not _pending.is_empty():
		built.issues.append_array(_transformation_issues(resources[DOMAIN+":catalog"].records,_pending))
		built.issues.append_array(preload("res://scripts/data/magic_loot.gd").spell_issues(resources,self,_pending))
	measurements = {"index_validate_usec":Time.get_ticks_usec()-started}
	return built.issues
## Reference-phase validation against this candidate's one checked index.
## DATA validates magic.definitions before session.scenarios in sorted domain
## order. The exact ticket prevents use across rebuilds; finish releases staging.
## This is not a published query or permission to learn/cast.
func validate_candidate_spell(ticket: int, id: String) -> Dictionary:
	var checked := candidate_spell_settings(ticket,id)
	return {"ok":true} if checked.ok else checked
## Detached complete settings for another DATA validator, only for this candidate.
## Does not publish definitions, teach a spell or authorize a runtime cast.
func candidate_spell_settings(ticket: int, id: String) -> Dictionary:
	if ticket != _ticket or _pending.is_empty(): return fail("unvalidated_magic","Required current MAGIC candidate is unavailable.")
	var checked: Dictionary
	var spell := {}
	if _pending.spells.has(id):
		spell = _pending.spells[id].value
		checked = _check_spell(spell,_pending,true)
	elif _pending.sources.has(id): checked = _convert(id,_pending.sources[id],_pending,true)
	else: return fail("missing_spell","Required stable spell identity absent: "+id)
	if not checked.ok: return checked
	return {"ok":true,"spell":checked.get("spell",spell).duplicate(true)}
func finish_candidate(_resources: Dictionary, valid: bool) -> void:
	_index.clear()
	if valid and not _pending.is_empty():
		var started := Time.get_ticks_usec()
		_index = preload("res://scripts/save/bounded_json.gd").normalize(_pending); builds += 1
		_index.conversions = {}; _index.definition_conversions = {}
		for id: String in _index.sources:
			_index.conversions[id] = _convert(id,_index.sources[id],_index,true)
			_index.definition_conversions[id] = _convert(id,_index.sources[id],_index,false)
		_index.native = {}
		for id: String in _index.spells:
			var spell: Dictionary = _index.spells[id].value
			_index.native[id] = _check_spell(spell,_index,true).merged({"id":id,"spell":spell,"fingerprint":_fingerprint(spell,_index),"runtime_usable":false})
		_index.summaries = {}
		for records: Dictionary in [_index.native,_index.conversions]:
			for id: String in records:
				var read: Dictionary = records[id]
				_index.summaries[id] = {"ok":true,"name":read.spell.name,"fingerprint":read.fingerprint,"controlled":read.controlled,"requirements":read.requirements} if read.ok else read
		measurements.merge({"conversion_usec":Time.get_ticks_usec()-started,"effects":_index.effects.size(),"native_spells":_index.spells.size(),"classic_sources":_index.sources.size(),"builds":builds})
	_pending = {}
## Used by candidate validation and the executable receiver. Structural
## inspection may describe a combination for which no delivery adapter exists.
static func composition(target: String, providers: Array) -> Dictionary:
	var first := -1
	if "magic.morph-self" in providers and (providers.size()!=1 or target!="self"): return fail("invalid_form","Morph Self must be the sole self effect.")
	for slot in providers.size():
		var provider: String = providers[slot]
		if provider in ["magic.open","magic.lock"] and target != "self":
			if providers.size() != 1 or target not in ["touch","projectile"]:
				return fail("direct_door_bundle","Direct %s at slot %d must be the sole component. Conflicting slot %d cannot share its refund." % [provider,slot+1,2 if slot == 0 else 1],{"slot":slot,"provider":provider})
		if provider in ["magic.dispel-magic","magic.recall","magic.identify","magic.create-item"]:
			if first >= 0:
				return fail("conflicting_choices","Only one post-cast interaction is supported. Slot %d (%s) conflicts with slot %d (%s)." % [first+1,providers[first],slot+1,provider],{"slot":slot,"provider":provider})
			first = slot
	return {"ok":true}

func _check_spell(v: Dictionary, index: Dictionary, required: bool) -> Dictionary:
	var controlled := false
	var available := true
	var requirements := {}
	var providers := []
	for slot in v.effects.size():
		var e: Dictionary = v.effects[slot]
		var record: Dictionary = index.effects.get(e.effect,{})
		if record.is_empty(): return fail("missing_effect","Required effect missing: "+e.effect,{"slot":slot,"target":e.effect})
		var effect: Dictionary = record.value
		if e.variant not in effect.variants or v.target not in effect.targets or v.element not in effect.elements:
			var field := "effects" if e.variant not in effect.variants else "target" if v.target not in effect.targets else "element"
			return fail("unsupported_combination","Unsupported effect variant/target/element.",{"slot":slot,"target":e.effect,"field":field})
		var reason := settings_reason(e.settings,effect.components)
		if not reason.is_empty(): return fail("invalid_parameters",reason,{"slot":slot,"target":e.effect})
		var provider := _provider(effect)
		requirements[effect.provider] = effect.provider_version
		providers.append(effect.provider)
		if required and not provider.available: return fail("unavailable_provider","Required effect provider unavailable: "+effect.provider,{"slot":slot,"target":e.effect,"provider":effect.provider})
		controlled = controlled or provider.controlled
		available = available and provider.available
	if required:
		var supported := composition(v.target,providers)
		if not supported.ok: return supported
	return {"ok":true,"semantic_valid":true,"provider_available":available,"controlled":controlled,"semantic_ready":available and not controlled,"requirements":requirements}
func _fingerprint(spell: Dictionary, index: Dictionary) -> String:
	var dependencies := {}
	for e: Dictionary in spell.effects: dependencies[e.effect] = index.effects[e.effect].value
	return Hash.digest({"spell":spell,"effects":dependencies})
func _check_live(result: Dictionary, required: bool) -> Dictionary:
	if required and result.get("ok",false):
		for id: String in result.requirements:
			var p: Dictionary = _providers.get(id,{})
			if p.is_empty() or p.version != result.requirements[id] or p.owner.get_ref() == null: return fail("unavailable_provider","Required effect provider unavailable: "+id,{"provider":id})
	return result

func _live(result: Dictionary, required: bool) -> Dictionary:
	return _check_live(result,required).duplicate(true)

## Validate a bounded assigned book in stable spell order without copying
## published summaries to the caller. Providers can disappear within a ticket.
func _check_book(fingerprints: Variant) -> Dictionary:
	if not fingerprints is Dictionary or fingerprints.is_empty():
		return fail("invalid_query","An enemy spell assignment is required.")
	for id in fingerprints:
		if not IDs.valid_id(id) or not fingerprints[id] is String: return fail("invalid_query","Invalid enemy spell identity.")
		if not _index.summaries.has(id): return fail("missing_spell","Required stable spell absent.")
		var read := _check_live(_index.summaries[id],true)
		if not read.ok: return read.duplicate(true)
		if read.fingerprint != fingerprints[id]: return fail("incompatible_spell","Required learned definition/settings changed.")
	return {"ok":true}

## The pinned Buoyancy has Cold on a Magic-only effect. Interpret that
## exact shipped field here so ITEM's source catalog and existing native
## fingerprints stay intact. An authored data replacement owns its element.
static func pinned_buoyancy(data: Dictionary, provider: String) -> bool:
	if provider != "@shipped/"+Inputs.VERSION or data.get("source_record",{}).get("sha256") != "befd06a393144949169256f8b07fad7cf4d11eb4bf952b6140e1acc6c0b47831": return false
	return data.legacy_index == 2 and data.element == 1 and data.effects[0].type == 31 and data.effects[0].subtype == -1

func _convert(id: String, record: Dictionary, index: Dictionary, required: bool) -> Dictionary:
	var data: Dictionary = record.value.data
	if not N.integer(data.range,0,4) or not N.integer(data.element,0,4): return fail("unsupported_mapping","Unsupported classic target or element.",{"source":id})
	var receipt: Dictionary = record.value.get("input",{}).duplicate(true)
	if receipt.has("source"): receipt.source = "SPELLS.STD"
	var winner: Dictionary = record.winner
	var element := int(data.element)
	if id == "classic-spell-001" and pinned_buoyancy(data,record.fields.data.provider):
		element = 4
		# Learned settings enter strict native JSON. A new dot key is a StringName.
		receipt["correction"] = {"rule":"ph-buoyancy-element-v1","index":2,"original":1,"replacement":element}
	var spell := {"schema":VERSION,"kind":"spell","name":data.name,"variant":"classic","icon":data.icon,"target":TARGETS[int(data.range)],"element":ELEMENTS[element],"effects":[],"provenance":{"source":record.identity,"input":receipt,"raw":data.duplicate(true),"winner":{"provider":winner.provider,"file":winner.file,"version":winner.version}}}
	if data.legacy_index==92 and data.name=="!Lycanthropy" and data.effects[0].type==29: spell.name = "Lycanthropy"
	for slot in data.effects.size():
		var raw: Dictionary = data.effects[slot]
		if int(raw.type) == -1: continue
		if not N.integer(raw.type,0,127) or not N.integer(raw.subtype,-1,127): return fail("unsupported_mapping","Unsupported signed classic type/subtype.",{"source":id,"slot":slot})
		var mapping: Dictionary = index.mappings.get("%d:%d" % [int(raw.type),int(raw.subtype)],{})
		if mapping.is_empty(): return fail("unsupported_effect","Unsupported active classic component.",{"source":id,"slot":slot,"raw":raw.duplicate(true)})
		var effect: Dictionary = index.effects[mapping.effect].value
		var settings := {}
		for component: String in effect.components:
			var p: Array = raw[component]
			settings[component] = {"base_min":p[0],"base_max":p[1],"plus_min":p[2],"plus_max":p[3],"per_level":p[4]} if component == "magnitude" else {"base":p[0],"plus":p[1],"per_level":p[2]}
		spell.effects.append({"effect":mapping.effect,"variant":mapping.variant,"settings":settings})
	if spell.effects.is_empty(): return fail("empty_spell","Classic record has no active effects.",{"source":id})
	var checked := _check_spell(spell,index,required)
	if not checked.ok: return checked.merged({"source":id})
	return checked.merged({"spell":spell,"id":id,"fingerprint":_fingerprint(spell,index),"runtime_usable":false,"provider_checked":required})
func point_query(ticket: int, context: Dictionary) -> Dictionary:
	if ticket != _ticket or _index.is_empty(): return fail("unpublished_magic","Validated publication required.")
	if context.has("require_provider") and not context.require_provider is bool: return fail("invalid_query","Provider requirement must be an explicit boolean.")
	if context.get("op") in ["effect","spell","summary"] and not IDs.valid_id(context.get("id")): return fail("invalid_query","A stable definition ID is required.")
	if context.get("op") == "classic" and (not N.integer(context.get("legacy"),0,255) or not context.get("context","") is String or (not context.get("context","").is_empty() and not IDs.valid_id(context.context))): return fail("invalid_query","A byte-domain legacy index and explicit stable source context are required.")
	match context.get("op"):
		"offers":
			if context.get("service") not in ["mage-spells","spells"]: return fail("invalid_query","Unsupported spell service.")
			return {"ok":true,"offers":_index.offers.get(context.service,{}).duplicate(true)}
		"check-book":
			return _check_book(context.get("fingerprints"))
		"summary":
			return _live(_index.summaries[context.id],true) if _index.summaries.has(context.get("id")) else fail("missing_spell","Required stable spell absent.")
		"policy": return {"ok":true,"value":_index.policy.duplicate(true)}
		"effect":
			var r: Dictionary = _index.effects.get(context.get("id"),{})
			return fail("missing_effect","Required effect absent.") if r.is_empty() else {"ok":true,"record":r.duplicate(true),"availability":_provider(r.value),"runtime_usable":false}
		"spell":
			var id: String = context.get("id","")
			if _index.spells.has(id):
				return _live(_index.native[id],true)
			if not _index.sources.has(id): return fail("missing_spell","Required stable spell identity absent: "+id)
			return _live((_index.conversions if context.get("require_provider",true) else _index.definition_conversions)[id],context.get("require_provider",true))
		"classic":
			var matches: Array = _index.legacy.get(str(int(context.get("legacy",-1))),[])
			var id: String = context.get("context","")
			if not id.is_empty(): matches = [id] if id in matches else []
			if matches.size() != 1: return fail("ambiguous_mapping" if matches.size() > 1 else "missing_spell","Exact classic source context required.",{"candidates":matches.duplicate()})
			return _live((_index.conversions if context.get("require_provider",true) else _index.definition_conversions)[matches[0]],context.get("require_provider",true))
	return fail("invalid_query","Unknown magic query.")

extends RefCounted
## Composition checks for the regular enchantment subset of item.loot.
## Only explicit pool entries are eligible. Magic source rows stay in item-spell.inputs.
const IDs = preload("res://scripts/mod/package_library.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const TRIGGERS := {0:"used",1:"held",2:"strikes",6:"vampiric",9:"absorption",10:"skill"}
const GROUPS := ["0","1","2"]
const BASE_TYPES := ["weapon","armor","clothing","accessory","religious"]
const CASTS := ["used","strikes","held"]
## SpecialArtifactEffect parameter, classic group/index, native material,
## required ITEM base and material identity. Cosmetic dye is not a metal.
const ARTIFACTS := {
	"masque":[0,25,2,0,"dfu-item-135",""],
	"razor":[1,3,0,8,"dfu-item-113","orcish"],
	"molag":[2,3,11,9,"dfu-item-124","daedric"],
	"rose":[4,15,11,0,"dfu-item-019",""],
	"oghma":[5,7,0,0,"dfu-item-277",""],
	"wabbajack":[6,3,2,9,"dfu-item-115","daedric"],
	"namira":[7,25,2,0,"dfu-item-135",""],
	"skull":[8,25,0,0,"dfu-item-133",""],
	"star":[9,25,0,0,"dfu-item-133",""]
}
const DIRECT := ["oghma","star","rose","skull"]

static func artifact_reason(v: Dictionary) -> String:
	var a: Variant = v.artifact
	if v.size() != 7+int(v.has("require_identification")) or not IDs.valid_id(v.get("source")) or not N.integer(v.get("price"),0,1000000000) or not a is Dictionary or a.size()!=2 or not IDs.valid_id(a.get("base")) or not a.get("material") is String: return "Invalid fixed artifact base."
	if not v.get("powers") is Array or v.powers.size()!=1 or not v.powers[0] is Dictionary: return "One dedicated artifact contract required."
	var p: Dictionary = v.powers[0]
	if not ARTIFACTS.has(p.get("trigger")) or a.material != ARTIFACTS[p.trigger][5]: return "Unknown artifact or incompatible material."
	if v.has("require_identification") and p.trigger not in DIRECT: return "Identification applies to deliberate use only."
	match p.trigger:
		"wabbajack":
			if p.size()!=2 or not _ids(p.get("forms")) or p.forms.size()<2: return "Distinct monster forms required."
		"masque":
			if p.size()!=2 or not N.integer(p.get("divisor"),1,1000): return "Positive reaction divisor required."
		"oghma":
			if p.size()!=2 or not N.integer(p.get("points"),1,1000): return "Bounded allocation required."
		"molag":
			if p.size()!=2 or not N.integer(p.get("minutes"),1,1440): return "A bounded calendar lifetime is required."
		"rose","skull":
			if p.size()!=2+int(p.has("range")) or not N.integer(p.get("cost"),1,32767): return "A full summon cost is required."
			if not N.integer(p.get("range",12),1,1000): return "A positive summon range in whole metres is required."
		_:
			if p.size()!=1: return "Unsupported artifact options."
	return ""

static func _ids(v: Variant, weighted := false) -> bool:
	if not v is Array or v.is_empty() or v.size() > 1024: return false
	var seen := {}
	for id in v:
		if not IDs.valid_id(id) or (not weighted and seen.has(id)): return false
		seen[id] = true
	return true

static func reason(v: Dictionary) -> String:
	if v.kind == "pool":
		if v.size() != 6+int(v.has("wearable_groups")) or not _ids(v.get("candidates")): return "Explicit regular magic candidates and three weighted base groups required."
		for field in ["groups","wearable_groups"]:
			if field == "wearable_groups" and not v.has(field): continue
			if not v.get(field) is Dictionary or v[field].size() != 3: return "Three weighted base groups required."
			for group: String in GROUPS:
				if not _ids(v[field].get(group),true): return "A finite base group is required for each regular type."
		return ""
	if not v.get("require_identification",false) is bool: return "require_identification must be a boolean for Cast When Used."
	if v.has("artifact"): return artifact_reason(v)
	if v.has("events") and not preload("res://scripts/magic/item_events.gd").valid(v.events): return "Only bounded self boons can be released on equip, unequip or break."
	if v.size() != 6+int(v.has("require_identification"))+int(v.has("use_schedule"))+int(v.has("events")) or not IDs.valid_id(v.get("source")) or not N.integer(v.get("price"),0,1000000000) or not v.get("powers") is Array or v.powers.is_empty() or v.powers.size() > 10: return "Required regular source, value and ordered powers."
	var continuous := 0
	var used := 0
	for power in v.powers:
		if not power is Dictionary or power.size() != 3+int(power.get("trigger") == "held")+int(power.has("added"))+int(power.has("charges")) or power.get("trigger") not in TRIGGERS.values() or not power.has("spell") or not N.integer(power.get("cost"),0,32767): return "Explicit trigger and condition cost required."
		if power.has("added") and (not power.added is bool or not power.added or power.trigger != "used"): return "Only additional Used members are supported."
		if power.has("charges") and (power.trigger not in ["used","strikes"] or not preload("res://scripts/item/power_resources.gd").validate(power.charges)): return "Used and Strikes charges require a bounded per-power debit, maximum and game-minute cooldown."
		if power.trigger == "used": used += 1
		if power.trigger == "held":
			continuous += 1
			if continuous > 1 or not N.integer(power.get("equip_base"),1,32767): return "One held spell with validated equip cost required."
		if power.trigger in CASTS:
			if not IDs.valid_id(power.spell): return "Stable spell identity required."
		elif power.spell != "": return "Unexpected payload on non-casting power."
		if power.trigger in ["skill","absorption","held"] and int(power.cost) != 0: return "Equipped powers require their own wear policy."
	if used > 1:
		if v.get("use_schedule") != "shared-release": return "Multiple Used members require shared-release timing."
	elif v.has("use_schedule") or v.powers.any(func(p): return p.has("added")):
		return "A group requires multiple Used members."
	if used == 0 and v.has("require_identification"): return "require_identification needs a Cast When Used power."
	return ""

static func bases(v: Dictionary) -> Array:
	var ids := {}
	for group: String in GROUPS:
		for id: String in v.groups[group]: ids[id] = true
		for id: String in v.get("wearable_groups",{}).get(group,[]): ids[id] = true
	return ids.keys()

static func _problem(row: Dictionary, field: String, target: String, detail: String) -> Dictionary:
	var identity: Dictionary = row.get("identity",{})
	var source: Dictionary = row.get("fields",{}).get(field,{})
	var token: String = source.get("token","")
	return {"source":identity.get("record","item.loot"),"referring":identity,"target":target,"reason":detail,"provider":source,"token":token,"omittable":not token.is_empty() and not str(source.get("provider","")).begins_with("@shipped/")}

## Follow the field that supplied this dependency, never an unrelated later
## price/provenance patch. Try the referring link if a shipped target is valid
## in isolation but incompatible with the requested combination.
static func _mismatch(first: Dictionary, field: String, row: Dictionary, link: String, target: String, detail: String) -> Dictionary:
	var problem := _problem(first,field,target,detail)
	return problem if problem.omittable else _problem(row,link,target,detail)

static func condition_issue(v: Dictionary) -> String:
	if v.get("kind") != "condition": return "kind"
	if v.get("classification") != "enchanted": return "classification"
	if v.get("durability") != "durable": return "durability"
	if v.get("breaks") != "": return "breaks"
	if v.get("charge") != "": return "charge"
	return ""

static func _profile_issue(row: Dictionary, inputs: Dictionary, spells: Dictionary = {}) -> Dictionary:
	var v: Dictionary = row.value
	var source: Dictionary = inputs.get(v.source,{})
	var raw: Dictionary = source.get("value",{}).get("data",{})
	if source.get("value",{}).get("kind") != "magic_item_source":
		return _problem(row,"source",v.source,"Missing regular magic source.")
	var invalid := _problem(source,"data",v.source,"Expected a regular source with supported powers and full initial condition.")
	if not invalid.omittable: invalid = _problem(row,"source",v.source,invalid.reason)
	if v.has("artifact"):
		var binding: Array = ARTIFACTS[v.powers[0].trigger]
		if v.powers[0].get("cost",0)>raw.uses: return _mismatch(source,"data",row,"powers",v.source,"Artifact cannot fund one activation.")
		var active: Array = raw.enchantments.filter(func(e): return e.type != -1)
		if raw.type!=1 or raw.uses<=0 or raw.name.strip_edges().is_empty() or raw.group!=binding[1] or raw.group_index!=binding[2] or raw.material!=binding[3] or active.size()!=1 or active[0].type!=26 or active[0].parameter!=binding[0]:
			return _mismatch(source,"data",row,"source",v.source,"Incompatible special artifact slot or base.")
		return {}
	if raw.type != 0 or not N.integer(raw.group,0,2) or raw.uses <= 0 or raw.name.strip_edges().is_empty() or raw.material != 0 or raw.group_index != 0: return invalid
	# Added members are explicit authored spells. Never use them to satisfy
	# or silently replace any of the source's required classic bindings.
	var mapped := []
	for member: Dictionary in v.powers:
		if not member.get("added",false):
			mapped.append(member)
		elif member.cost > raw.uses:
			return _mismatch(source,"data",row,"powers",member.spell,"Added member exceeds initial condition.")
		elif inputs.get(member.spell,{}).get("value",{}).get("kind") != "spell_source" and spells.get(member.spell,{}).get("value",{}).get("kind") != "spell":
			return _problem(row,"powers",member.spell,"Added member requires a bound classic or authored spell.")
	var count := 0
	for slot in raw.enchantments.size():
		var entry: Dictionary = raw.enchantments[slot]
		if entry.type == -1: continue
		if not TRIGGERS.has(int(entry.type)): return invalid
		if count >= mapped.size(): return _mismatch(source,"data",row,"powers",v.source,"Every active source slot requires an ordered power.")
		var power: Dictionary = mapped[count]
		if TRIGGERS[int(entry.type)] != power.trigger: return _mismatch(source,"data",row,"powers",v.source,"The declared power order differs from its source.")
		if power.trigger in CASTS:
			var spell: Dictionary = inputs.get(power.spell,{}).get("value",{})
			if spell.get("kind") != "spell_source" or spell.data.legacy_index != entry.parameter or source.value.get("spell_contexts",{}).get(str(slot),power.spell) != power.spell:
				var field := "spell_contexts" if source.value.get("spell_contexts",{}).get(str(slot),power.spell) != power.spell else "data"
				return _mismatch(source,field,row,"powers",power.spell,"Stable spell does not match the selected source slot.")
		elif {"skill":7,"absorption":-1,"vampiric":1}[power.trigger] != entry.parameter: return invalid
		if power.trigger in ["strikes","vampiric"] and raw.group != 2: return invalid
		if power.cost > raw.uses: return _mismatch(source,"data",row,"powers",v.source,"Power cost exceeds initial condition.")
		count += 1
	if count != mapped.size(): return _mismatch(source,"data",row,"powers",v.source,"Extra power without an active source slot.")
	return {}

static func issues(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get("item.loot:catalog",{}).get("records",{})
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var inputs: Dictionary = resources.get("item-spell.inputs:catalog",{}).get("records",{})
	var equipment: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{})
	var result := []
	var checked_condition := false
	for row: Dictionary in records.values():
		var v: Dictionary = row.value
		if v.kind == "magic-power":
			if not checked_condition:
				var policy: Dictionary = equipment.get("enchanted-condition",{})
				var field := condition_issue(policy.get("value",{}))
				if not field.is_empty():
					result.append(_mismatch(policy,field,row,"powers","enchanted-condition","A supported durable enchantment condition policy is required."))
				checked_condition = true
			var problem := _profile_issue(row,inputs,resources.get("magic.definitions:catalog",{}).get("records",{}))
			if not problem.is_empty(): result.append(problem)
			if v.has("artifact"):
				var base: String = v.artifact.base
				var spec: Dictionary = construction.get(base,{}).get("value",{})
				var expected: Array = ARTIFACTS[v.powers[0].trigger]
				if v.powers[0].trigger=="wabbajack":
					var actors: Dictionary = resources.get("npc.archetypes:catalog",{}).get("records",{})
					for form: String in v.powers[0].forms:
						var monster: Dictionary = actors.get(form,{}).get("value",{})
						if monster.get("kind")!="archetype" or monster.get("policy")!="monster":
							result.append(_mismatch(actors.get(form,{}),"policy",row,"powers",form,"Transformation requires a monster archetype."))
				var kind := "weapon" if expected[1]==3 else "accessory" if expected[1]==25 else "goods"
				if spec.get("template")!=expected[4] or spec.get("type")!=kind or spec.get("identity")!="item" or (kind=="weapon" and v.artifact.material not in spec.materials) or (kind!="goods" and not equipment.has("stock-"+base)):
					result.append(_mismatch(construction.get(base,{}),"template",row,"artifact",base,"Incompatible artifact template or equipment mapping."))
		if v.has("fixed_power"):
			var profile: Dictionary = records.get(v.fixed_power,{}).get("value",{})
			if profile.get("kind")!="magic-power" or profile.get("artifact",{}).get("base")!=v.candidates[0]:
				result.append(_problem(row,"fixed_power",v.fixed_power,"Fixed item and power must agree."))
		if v.get("provider") != "item.magic-v1": continue
		var wearable := {}
		for id: String in v.candidates:
			var spec: Dictionary = records.get(id,{}).get("value",{})
			if spec.get("kind") != "magic-power" or spec.has("artifact"):
				result.append(_problem(row,"candidates",id,"Required regular power absent."))
				continue
			if spec.powers.any(func(power): return power.trigger in ["skill","held","absorption"]):
				var data: Dictionary = inputs.get(spec.source,{}).get("value",{}).get("data",{})
				var group := str(int(data.get("group",-1)))
				for name: String in v.get("wearable_groups",v.groups).get(group,[]): wearable[name] = true
		for id: String in bases(v):
			var base: Dictionary = records.get(id,{}).get("value",{})
			var weapon: bool = id in v.groups["2"] or id in v.get("wearable_groups",{}).get("2",[])
			var link := "groups"
			if v.has("wearable_groups") and (wearable.has(id) or id in v.wearable_groups["2"] or not GROUPS.any(func(g): return id in v.groups[g])): link = "wearable_groups"
			var direct: Array = []
			match base.get("provider"):
				"item.player-clothing-v1","item.player-armor-v1","item.player-weapon-v1":
					var leaves := {}
					for pair: Dictionary in base.forms.values():
						for form: Dictionary in pair.values(): leaves[form.pool] = true
					direct = leaves.keys()
				"item.generated-v1": direct = [id]
				_:
					result.append(_mismatch(records.get(id,{}),"provider",row,link,id,"Required finite nonrecursive base mapping missing."))
			for pool: String in direct:
				if records.get(pool,{}).get("value",{}).has("fixed_power"):
					result.append(_problem(row,link,pool,"Fixed powers cannot enter random magic."))
				for candidate: String in records.get(pool,{}).get("value",{}).get("candidates",[]):
					var template: Dictionary = construction.get(candidate,{}).get("value",{})
					if wearable.has(id) and not equipment.has("stock-"+candidate):
						result.append(_mismatch(records[pool],"candidates",row,link,candidate,"Equipped power requires a wearable base."))
					var restricted: bool = id in v.groups["1"] or id in v.get("wearable_groups",{}).get("1",[])
					if template.get("type") not in BASE_TYPES or (weapon and template.type != "weapon") or (restricted and template.type == "religious") or template.get("identity") != "item":
						var reason := "Magic bases require one compatible item and cannot include ammunition."
						var problem := _problem(construction.get(candidate,{}),"type" if template.get("identity") == "item" else "identity",candidate,reason)
						result.append(problem if problem.omittable else _mismatch(records[pool],"candidates",row,link,candidate,reason))
	return result

## Run against MAGIC's actual prepared definition index before publication.
## A valid structural mapping does not establish a usable effect conversion.
static func spell_issues(resources: Dictionary, definitions: RefCounted, index: Dictionary) -> Array:
	var issues_found := []
	for row: Dictionary in resources.get("item.loot:catalog",{}).get("records",{}).values():
		if row.value.kind != "magic-power": continue
		for power: Dictionary in row.value.powers:
			if power.trigger not in CASTS: continue
			var native: bool = power.get("added",false) and index.spells.has(power.spell)
			if not native and not index.sources.has(power.spell): continue # _profile_issue reports missing links
			var spell: Dictionary = index.spells[power.spell] if native else index.sources[power.spell]
			var field := "effects" if native else "data"
			var read: Dictionary
			if native:
				read = definitions._check_spell(spell.value,index,true)
				read.spell = spell.value
			else:
				read = definitions._convert(power.spell,spell,index,true)
			if not read.get("semantic_ready",false):
				issues_found.append(_mismatch(spell,field,row,"powers",power.spell,"Unsupported magic-item spell: "+str(read.get("reason","No executable provider."))))
			elif power.trigger == "used" and row.value.has("use_schedule"):
				for effect: Dictionary in read.spell.effects:
					if index.effects[effect.effect].value.provider in ["magic.open","magic.lock","magic.recall","magic.identify","magic.create-item","magic.dispel-magic"]:
						issues_found.append(_mismatch(spell,field,row,"powers",power.spell,"Door and post-cast interaction powers require independent use."))
			elif power.trigger == "held":
				var effects: Array = read.spell.effects
				if effects.size() != 1 or index.effects[effects[0].effect].value.provider not in ["magic.timed-fortify","magic.timed-water-walking"] or read.spell.target != "self":
					issues_found.append(_mismatch(index.sources[power.spell],"data",row,"powers",power.spell,"Unsupported equipped effect."))
	return issues_found

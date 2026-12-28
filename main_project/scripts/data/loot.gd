extends RefCounted
## Locked DATA definitions. Extracted baseline does not imply enabled constructors.
const DOMAIN := "item.loot"
const VERSION := "loot-v1"
const PLAYER_WEAPON := "item.player-weapon-v1"
const PLAYER_POOL_TYPES := {"item.player-clothing-v1":"clothing","item.player-armor-v1":"armor",PLAYER_WEAPON:"weapon"}
const N = preload("res://scripts/data/actor_input_formats.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const Magic = preload("res://scripts/data/magic_loot.gd")
const ORDER := ["WP","AM","C1","C2","C3","P1","P2","M1","M2","MI","CL","BK","RL"]
const MAX_ITEMS := 1024
const MAX_CHANCE := 1000000
const ALCHEMY := "item.alchemy-v1"
const FILLED := "item.filled-trap-v1"

## Candidate IDs are construction profiles for alchemy and stable mobile
## keys from stock-sources.souls for generated traps. One entry is explicit.
static func special_reason(v: Dictionary) -> String:
	if not fields(v,["schema","kind","provider","candidates","weights","quantity","provenance"]) or not ids(v.candidates) or not v.weights is Array or v.weights.size()!=v.candidates.size(): return "Each special candidate needs a positive weight."
	for weight in v.weights:
		if not N.integer(weight,1,MAX_CHANCE): return "Invalid special selection weight."
	if not N.integer(v.quantity,1,2147483647) or (v.provider==FILLED and v.quantity!=1): return "A soul requires one individual trap. Alchemy needs a supported quantity."
	return ""

static func special_issues(row: Dictionary, root: Dictionary, construction: Dictionary, policy: Dictionary) -> Array:
	var v: Dictionary = row.value
	var problems := []
	for id: String in v.candidates:
		if v.provider==FILLED:
			var mapping: Dictionary = root.get("value",{})
			var points: int = mapping.get("souls",{}).get(id,-1)
			var trap: Dictionary = construction.get(mapping.get("trap",""),{})
			if points<0 or points>int(trap.get("value",{}).get("supply",{}).get("capacity",-1)):
				var bad := issue(row,"candidates",id,"Missing or incompatible generated soul.")
				if not bad.omittable: bad = issue(root,"souls",id,bad.reason)
				if not bad.omittable: bad = issue(trap,"supply",id,bad.reason)
				problems.append(bad)
			continue
		var template: Dictionary = construction.get(id,{})
		var kind: String = template.get("value",{}).get("type","")
		if kind not in ["potion","ingredient","recipe","drug"]:
			problems.append(issue(row,"candidates",id,"A supported alchemy profile is required."))
		elif kind in ["recipe","drug"] and v.quantity!=1:
			problems.append(issue(row,"quantity",id,"Use separate stage entries for individual papers or doses."))
		elif policy.get("value",{}).get("kind")=="policy":
			var problem := generation_issue(template,policy)
			if not problem.is_empty(): problems.append(problem)
	return problems
static func fields(v: Dictionary, names: Array) -> bool:
	return v.size() == names.size() and names.all(func(key: String): return v.has(key))
static func ids(v: Variant, empty := false) -> bool:
	if not v is Array or v.size() > MAX_ITEMS or (v.is_empty() and not empty): return false
	var seen := {}
	for id in v:
		if not id is String or not Paths.valid_id(id) or seen.has(id): return false
		seen[id] = true
	return true
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"item.construction","item.capacity-tender","item-spell.inputs","item.equipment","npc.archetypes","magic.definitions"],"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "Loot uses catalog."
func bundled_contributions() -> Array:
	var contributions := []
	for file in ["loot.json","alchemy_loot.json","readable_loot.json","magic_loot.json","artifacts.json","merchants.json"]:
		contributions.append({"root":"res://content/items","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/items/"+file)})
	return contributions
func patch_record(previous: Dictionary, patch: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(patch,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Loot version/provenance required."
	if v.get("kind") == "magic-power" or (v.get("kind") == "pool" and v.get("provider") == "item.magic-v1"): return Magic.reason(v)
	if v.get("kind")=="merchant": return preload("res://scripts/data/merchant_policy.gd").reason(_id,v)
	match v.get("kind"):
		"table":
			if not fields(v,["schema","kind","classic_key","gold","chances","provenance"]) or not v.classic_key is String or not v.gold is Array or v.gold.size() != 2 or not N.integer(v.gold[0],0,1000000) or not N.integer(v.gold[1],v.gold[0],1000000) or not v.chances is Dictionary or not fields(v.chances,ORDER): return "Complete bounded matrix required."
			for chance in v.chances.values():
				if not (chance is int or chance is float) or not is_finite(float(chance)) or chance < 0 or chance > MAX_CHANCE: return "Chance outside finite 0..1000000 domain."
		"mapping":
			if not fields(v,["schema","kind","index","name","table","provenance"]) or not N.integer(v.index,0,65535) or not v.name is String or not Paths.valid_id(v.table): return "Typed dungeon mapping required."
		"supplement":
			if not fields(v,["schema","kind","table","stages","provenance"]) or not Paths.valid_id(v.table) or not v.stages is Array or v.stages.size() > 32: return "Bounded supplement metadata required."
			for stage in v.stages:
				if not stage is Dictionary or not fields(stage,["id","chance","provider"]) or not Paths.valid_id(stage.id) or not Paths.valid_id(stage.provider) or not N.integer(stage.chance,0,100): return "Typed supplemental baseline required."
		"pool":
			if v.get("provider") in [ALCHEMY,FILLED]: return special_reason(v)
			if v.get("provider") in PLAYER_POOL_TYPES:
				var pool_fields := ["schema","kind","provider","forms","provenance"]
				if v.provider == PLAYER_WEAPON:
					if not Paths.valid_id(v.get("ammo_body")): return "Player weapon pools require an explicit ammunition body."
					pool_fields.append("ammo_body")
				if not fields(v,pool_fields) or not v.forms is Dictionary or not v.forms.has_all(preload("res://scripts/data/creation_career.gd").PLAYABLE_RACES):
					return "Player equipment requires a mapping for every playable race."
				for race in v.forms:
					var pair: Variant = v.forms[race]
					if not Paths.valid_id(race) or not pair is Dictionary or not fields(pair,["male","female"]):
						return "Player equipment requires both gender mappings per race."
					for form in pair.values():
						if not form is Dictionary or not fields(form,["body","pool"]) or not Paths.valid_id(form.body) or not Paths.valid_id(form.pool):
							return "Player equipment requires a construction body and a finite pool."
				return ""
			if v.has("fixed_power"):
				if not fields(v,["schema","kind","provider","candidates","provenance","fixed_power"]) or v.provider != "item.generated-v1" or not ids(v.candidates) or v.candidates.size() != 1 or not Paths.valid_id(v.fixed_power): return "Fixed power requires exactly one explicit template."
				return ""
			if not fields(v,["schema","kind","provider","candidates","provenance"]) or v.provider not in ["item.generated-v1","pending.magic","pending.map","pending.potion","pending.recipe","pending.ingredients","pending.book","pending.religious"] or not ids(v.candidates): return "Explicit finite supported/pending provider pool required."
		"profile":
			if not fields(v,["schema","kind","table","level_mode","scaling","probability","pools","gold","stages","limit","provenance"]) or not Paths.valid_id(v.table) or v.level_mode not in ["player","enemy","location","fixed"] or v.scaling not in ["baseline-level","fixed"] or v.probability not in ["repeat-truncate-v1","count-v1"] or not v.pools is Dictionary or not N.integer(v.limit,1,MAX_ITEMS) or not v.stages is Array or v.stages.size() > 32: return "Complete bounded declared loot profile required."
			if not v.gold is String or (not v.gold.is_empty() and not Paths.valid_id(v.gold)): return "Explicit denomination or disabled gold required."
			for category in v.pools:
				if category not in ORDER or not Paths.valid_id(v.pools[category]): return "Unknown category/pool."
			var seen := {}
			for stage in v.stages:
				if not stage is Dictionary or not fields(stage,["id","mode","chance","count","pool","provenance"]) or not Paths.valid_id(stage.id) or seen.has(stage.id) or stage.mode not in ["chance","guaranteed"] or not N.integer(stage.chance,0,100) or not N.integer(stage.count,1,MAX_ITEMS) or not Paths.valid_id(stage.pool) or not stage.provenance is Dictionary or stage.provenance.is_empty(): return "Unique ordered finite stage required."
				seen[stage.id] = true
		_: return "Unsupported loot kind."
	return ""
## Attribute a failure to the field that supplied the link or incompatible
## value. A later provenance patch must not become the recovery choice.
static func issue(row: Dictionary, field: String, target: String, reason: String) -> Dictionary:
	var source: Dictionary = row.get("fields",{}).get(field,{})
	var identity: Dictionary = row.get("identity",{})
	var token: String = source.get("token","")
	return {"source":identity.get("record",DOMAIN),"referring":identity,"target":target,"reason":reason,
		"provider":source,"token":token,"omittable":not token.is_empty() and not str(source.get("provider","")).begins_with("@shipped/")}

## WP draws from one mixed pool. Ammunition bypasses DFU's weapon gender
## adjustment, so its stack retains the same body for every player.
static func player_item_body(mapping: Dictionary, body: String, item_type: String) -> String:
	if item_type == PLAYER_POOL_TYPES[mapping.provider]: return body
	if mapping.provider == PLAYER_WEAPON and item_type == "ammo": return mapping.ammo_body
	return ""

## A mapped pool ends at ordinary items of its declared type. Check each distinct
## body/pool pair once, independent of source body, player and roll outcome.
static func player_pool_issue(row: Dictionary, records: Dictionary, construction: Dictionary) -> Dictionary:
	var expected: String = PLAYER_POOL_TYPES[row.value.provider]
	var bodies: Array = construction.get("policy",{}).get("value",{}).get("bodies",[])
	if row.value.provider == PLAYER_WEAPON and row.value.ammo_body not in bodies:
		return issue(row,"ammo_body",row.value.ammo_body,"Weapon pool ammunition body is unavailable.")
	var checked := {}
	for pair: Dictionary in row.value.forms.values():
		for form: Dictionary in pair.values():
			var key: String = form.body+":"+form.pool
			if checked.has(key): continue
			checked[key] = true
			if form.body not in bodies:
				return issue(row,"forms",form.body,"Player "+expected+" body is unavailable.")
			var pool: Dictionary = records.get(form.pool,{})
			if pool.get("value",{}).get("provider") != "item.generated-v1":
				return issue(row,"forms",form.pool,"Player "+expected+" needs a direct generated pool.")
			for id: String in pool.value.candidates:
				var template: Dictionary = construction.get(id,{})
				if template.get("value",{}).get("kind") != "template": continue # Direct pool owns the missing link.
				var body := player_item_body(row.value,form.body,template.value.type)
				if not body.is_empty() and body in template.value.bodies: continue
				var reason: String = "Expected "+expected+" compatible with "+form.body+" in "+form.pool
				var ammo: bool = not body.is_empty() and template.value.type == "ammo"
				if ammo: reason = "Expected ammunition compatible with "+body+" in "+form.pool
				var mismatch := issue(template,"type" if body.is_empty() else "bodies",id,reason)
				if mismatch.omittable: return mismatch
				mismatch = issue(pool,"candidates",id,reason)
				if mismatch.omittable: return mismatch
				if ammo:
					mismatch = issue(row,"ammo_body",id,reason)
					if mismatch.omittable: return mismatch
				return issue(row,"forms",id,reason)
	return {}

## Check the declared context even for zero-chance categories and stages.
## A pending provider has no ITEM templates. Its caller decides whether it
## is forbidden at publication or retained if actually selected.
static func binding_issue(resources: Dictionary, row: Dictionary, field: String, binding: Dictionary, modes: Array) -> Dictionary:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var p: Dictionary = records.get(binding.profile,{})
	var profile: Dictionary = p.get("value",{})
	if profile.get("kind") != "profile": return issue(row,field,binding.profile,"Required loot profile absent or wrong kind.")
	if profile.level_mode not in modes:
		var mode_issue := issue(p,"level_mode",binding.profile,"Incompatible loot level mode.")
		return mode_issue if mode_issue.omittable else issue(row,field,binding.profile,mode_issue.reason)
	if binding.body not in construction.get("policy",{}).get("value",{}).get("bodies",[]):
		return issue(row,field,binding.body,"Required loot body context unavailable.")
	var pools: Array = profile.pools.values()
	var via := {}
	for category: String in pools: via[category] = "pools"
	for stage: Dictionary in profile.stages:
		pools.append(stage.pool)
		via[stage.pool] = "stages"
	for parent: String in pools.duplicate():
		var magic: Dictionary = records.get(parent,{}).get("value",{})
		if magic.get("provider") != "item.magic-v1": continue
		for base: String in Magic.bases(magic):
			if via.has(base): continue
			via[base] = via[parent]
			pools.append(base)
	for pool_id: String in pools:
		var pool: Dictionary = records.get(pool_id,{})
		var value: Dictionary = pool.get("value",{})
		if value.get("provider") != "item.generated-v1": continue
		for candidate: String in value.candidates:
			var template: Dictionary = construction.get(candidate,{})
			if template.get("value",{}).get("kind") != "template": continue # Pool validator owns missing candidates.
			if binding.body in template.value.bodies: continue
			var reason: String = "Loot candidate pool is not closed over "+binding.body+": "+candidate
			var mismatch := issue(template,"bodies",candidate,reason)
			if mismatch.omittable: return mismatch
			mismatch = issue(pool,"candidates",candidate,reason)
			if mismatch.omittable: return mismatch
			mismatch = issue(p,via[pool_id],candidate,reason)
			if mismatch.omittable: return mismatch
			return issue(row,field,candidate,reason)
	return {}

static func constructor_issue(template: Dictionary, field: String, policy: Dictionary, selector: String, target: String, reason: String) -> Dictionary:
	var problem := issue(template,field,target,reason)
	return problem if problem.omittable else issue(policy,selector,target,reason)

## Only templates selected by generated pools need to accept *every*
## outcome of prepare_generated. Explicit-only constructors may be narrower.
static func generation_issue(template: Dictionary, policy: Dictionary) -> Dictionary:
	var v: Dictionary = template.value
	var p: Dictionary = policy.value
	if v.type not in ["weapon","armor"] and p.categories.get("neutral",{}).get("mode") == "material":
		return issue(policy,"categories","neutral","Neutral loot cannot draw a material.")
	if v.type == "clothing":
		for dye: String in p.clothing_dyes:
			if dye not in v.dyes: return constructor_issue(template,"dyes",policy,"clothing_dyes",dye,"Generated clothing dye unavailable.")
	if v.type == "ammo" and not v.materials.is_empty():
		return issue(template,"materials",v.template,"Random ammunition requires a neutral stack.")
	var material: bool = v.type == "weapon"
	if v.type == "armor":
		for category: String in p.selector.categories:
			if not v.styles.has(category): return constructor_issue(template,"styles",policy,"selector",category,"Generated armor category unavailable.")
			if p.categories[category].mode == "material": material = true
	if material:
		for id: String in p.selector.materials:
			if id not in v.materials: return constructor_issue(template,"materials",policy,"selector",id,"Generated material unavailable.")
	return {}

func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var policy: Dictionary = construction.get("policy",{})
	var denominations: Dictionary = resources.get("item.capacity-tender:profiles",{}).get("records",{})
	var money: Dictionary = denominations.get("baseline-money",{})
	var checked := {}
	var issues: Array = Magic.issues(resources)
	issues.append_array(preload("res://scripts/data/merchant_policy.gd").issues(records,construction,resources.get("item-spell.inputs:catalog",{}).get("records",{}),issue,generation_issue))
	for id in records:
		var v: Dictionary = records[id].value
		if v.kind in ["mapping","supplement","profile"] and records.get(v.table,{}).get("value",{}).get("kind") != "table":
			issues.append(issue(records[id],"table",v.table,"Missing typed loot table: "+v.table))
			continue # A profile's gold is a denomination ID, not an interval.
		if v.kind == "profile":
			for pool in v.pools.values():
				if records.get(pool,{}).get("value",{}).get("kind") != "pool": issues.append(issue(records[id],"pools",pool,"Missing typed loot pool: "+pool))
			for stage in v.stages:
				if records.get(stage.pool,{}).get("value",{}).get("kind") != "pool": issues.append(issue(records[id],"stages",stage.pool,"Missing typed stage pool: "+stage.pool))
			var table: Dictionary = records[v.table].value
			for category in table.chances:
				if table.chances[category] > 0 and not v.pools.has(category):
					var missing := issue(records[id],"pools",category,"Nonzero category lacks explicit pool: "+category)
					issues.append(missing if missing.omittable else issue(records[v.table],"chances",category,missing.reason))
				if v.probability == "count-v1" and float(table.chances[category]) != floor(float(table.chances[category])):
					var fraction := issue(records[v.table],"chances",category,"Count policy requires whole category counts.")
					issues.append(fraction if fraction.omittable else issue(records[id],"probability",category,fraction.reason))
			if table.gold[1] > 0 and v.gold.is_empty():
				var disabled := issue(records[id],"gold",v.table,"Nonzero gold lacks denomination.")
				issues.append(disabled if disabled.omittable else issue(records[v.table],"gold",id,disabled.reason))
			if not v.gold.is_empty():
				if denominations.get(v.gold,{}).get("value",{}).get("kind") != "denomination":
					issues.append(issue(records[id],"gold",v.gold,"Missing gold denomination."))
				elif v.gold not in money.get("value",{}).get("order",[]):
					# Tender validates the units of every listed denomination.
					var coin := issue(records[id],"gold",v.gold,"Loot denomination outside supported money order.")
					issues.append(coin if coin.omittable else issue(money,"order",v.gold,coin.reason))
		if v.kind == "pool" and v.provider in PLAYER_POOL_TYPES:
			var problem := player_pool_issue(records[id],records,construction)
			if not problem.is_empty(): issues.append(problem)
		if v.kind=="pool" and v.provider in [ALCHEMY,FILLED]:
			issues.append_array(special_issues(records[id],records.get("stock-sources",{}),construction,policy))
		if v.kind == "pool" and v.provider == "item.generated-v1":
			for candidate in v.candidates:
				var template: Dictionary = construction.get(candidate,{})
				if template.get("value",{}).get("kind") != "template":
					issues.append(issue(records[id],"candidates",candidate,"Missing ITEM template: "+candidate))
				elif not checked.has(candidate) and policy.get("value",{}).get("kind") == "policy":
					checked[candidate] = true
					var reason := generation_issue(template,policy)
					if not reason.is_empty(): issues.append(reason)
	return issues

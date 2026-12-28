extends RefCounted
## Explicit authored sessions. DATA publication owns values and attribution.
const DOMAIN := "session.scenarios"
const VERSION := "m2-scenario-v1"
const KEY := "m2-walking-room"
const MELEE_KEY := "m2-melee-room"
const Grants = preload("res://scripts/data/creation_grants.gd")
const ENTRY_KEY := "privateers-hold-geometry"
const ROOT := "res://content/scenarios/"
var magic_definitions: RefCounted # Explicit composition; semantic references stay with MAGIC.
var _magic_ticket := -1 # Current DATA candidate only, released at finish.
func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void: _magic_ticket = ticket
func finish_candidate(_resources: Dictionary, _valid: bool) -> void: _magic_ticket = -1
const N = preload("res://scripts/data/actor_input_formats.gd")
const Actor = preload("res://scripts/data/actor_baseline.gd")
const Kit = preload("res://scripts/data/slice_item_kit.gd")
const Lighting = preload("res://scripts/data/dungeon_lighting.gd")
static func opponent_valid(value: Variant) -> bool:
	var Enemy = preload("res://scripts/data/enemy_archetypes.gd")
	return value is Dictionary and Enemy.keys(value,["slot","archetype"]) and Enemy.IDs.valid_id(value.get("slot")) and Enemy.IDs.valid_id(value.get("archetype"))
static func possessions(v: Dictionary, outfit: Variant = "") -> Dictionary:
	if not outfit is String: return {}
	if outfit.is_empty(): return v.requirements.possessions if v.requirements.possessions is Dictionary else {}
	for choice: Dictionary in v.get("outfits",[]):
		if choice.id == outfit: return choice.kit.duplicate(true)
	return {}
static func native_identity(record: Dictionary, outfit: Variant = "") -> Dictionary:
	if not outfit is String: return {}
	var values := {}; var sources := {}
	for field in ["schema","layout","location","route","actor","requirements"]:
		values[field] = record.value[field]
		sources[field] = record.get("fields",{}).get(field,{})
	if record.value.has("magic"):
		values["magic"] = record.value.magic; sources["magic"] = record.get("fields",{}).get("magic",{})
	var key: String = record.identity.record
	if not outfit.is_empty():
		var kit := possessions(record.value,outfit)
		if key != ENTRY_KEY or kit.is_empty(): return {}
		values.requirements = values.requirements.duplicate(true)
		values.requirements.possessions = kit
		sources["outfits"] = record.get("fields",{}).get("outfits",{})
	var result := {"capability":"m2-melee-native-v1" if key == MELEE_KEY else "dungeon-doors-native-v1" if key == ENTRY_KEY else "m2-walking-native-v1","key":key,"definition":preload("res://scripts/data/variant_resolution.gd").digest(values),"origin":preload("res://scripts/save/native_vectors.gd").encode({"identity":record.identity,"fields":sources})}
	if not outfit.is_empty(): result["outfit"] = outfit
	return result
## The playable PH origin uses the site's requirements without the fixture's
## actor, outfit or magic. The schema pins the interim, campaign-free boundary.
static func created_site(v: Dictionary) -> Dictionary:
	var site := {}
	for key in ["schema","layout","location","route","requirements","lighting","label","provenance"]:
		site[key] = v[key].duplicate(true) if v[key] is Dictionary else v[key]
	site.requirements.erase("possessions")
	site["actor"] = {"actor":"player","level":1}
	return site

const EXTERIOR_START := "ph-created-exterior-v1"

static func created_identity(record: Dictionary, inside := true) -> Dictionary:
	if record.identity.record != ENTRY_KEY: return {}
	var values := created_site(record.value)
	var sources := {}
	for key in ["schema","layout","location","route","requirements","lighting"]:
		sources[key] = record.fields.get(key,{})
	values.erase("label")
	values.erase("provenance")
	return {"capability":"dungeon-doors-native-v1","key":ENTRY_KEY,"start":"ph-created-interior-v1" if inside else EXTERIOR_START,
		"definition":preload("res://scripts/data/variant_resolution.gd").digest(values),
		"origin":preload("res://scripts/save/native_vectors.gd").encode({"identity":record.identity,"fields":sources})}

static func matches(record: Dictionary, saved: Dictionary) -> bool:
	if saved.has("start"): return saved == created_identity(record,saved.start != EXTERIOR_START)
	return saved == native_identity(record,saved.get("outfit",""))

static func captured_actor(v: Dictionary) -> Dictionary:
	# JSON input numbers are validated integral values; CHAR's runtime request
	# intentionally requires actual integer types. Normalize only these fields.
	var actor: Dictionary = v.actor.duplicate(true)
	actor.level = int(actor.level)
	for group in ["attributes","skills"]:
		for key in actor[group]: actor[group][key] = int(actor[group][key])
	return actor
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"layout.inputs",Lighting.DOMAIN,"actor.inputs","actor.baseline","npc.archetypes","npc.movement","combat.physical","magic.conditions","combat.player-attacks","combat.corpses","loc.mechanisms","item.construction","item.equipment","item.loot","item.capacity-tender"],"reference_projection":{"layout.inputs":"selected_values",Lighting.DOMAIN:"selected_values"},"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "catalog" else "Scenario catalog required."
func bundled_contributions() -> Array:
	var result := []
	for file in ["m2.json","m2_melee.json","ph_geometry.json","ph_grants.json"]: result.append({"root":ROOT,"file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes(ROOT+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(id: String, v: Dictionary) -> String:
	if id == Grants.KEY: return Grants.reason(v)
	if not preload("res://scripts/save/bounded_json.gd").plain(v) or v.size() != 10+int(v.has("review_routes"))+int(v.has("outfits"))+int(v.has("magic")) or v.get("schema") != VERSION: return "Complete versioned authored scenario required."
	if v.has("magic"):
		if id != ENTRY_KEY or not preload("res://scripts/magic/definitions.gd").keys(v.magic,["grants"]) or not v.magic.grants is Array: return "Explicit authored PH learned grants required."
		var known := {}
		for grant: Variant in v.magic.grants:
			if not preload("res://scripts/magic/definitions.gd").keys(grant,["spell","source","protected"]) or not Kit.E.IDs.valid_id(grant.spell) or not Kit.E.IDs.valid_id(grant.source) or not grant.protected is bool or known.has(grant.spell): return "Distinct explicit learned spell/source/protection required."
			known[grant.spell] = true
	if v.has("outfits"):
		if id != ENTRY_KEY or not v.outfits is Array or v.outfits.is_empty() or v.outfits.size() > 16: return "Bounded PH fresh-entry outfits required."
		var choices := {}
		for choice: Variant in v.outfits:
			if not preload("res://scripts/data/enemy_archetypes.gd").keys(choice,["id","label","kit"]) or not Kit.E.IDs.valid_id(choice.id) or choices.has(choice.id) or not choice.label is String or choice.label.is_empty() or choice.label.length() > 128: return "Distinct labelled outfit identity required."
			var error := Kit.reason(choice.kit)
			if not error.is_empty(): return error
			choices[choice.id] = true
	if v.has("review_routes"):
		if not v.review_routes is Array or v.review_routes.size() > 16: return "Bounded explicit review routes required."
		var routes := {}
		for route: Variant in v.review_routes:
			if not route is Dictionary or route.size() != 2 or not preload("res://scripts/mod/package_library.gd").valid_id(route.get("id")) or routes.has(route.id) or not route.get("label") is String or route.label.is_empty() or route.label.length() > 128: return "Distinct labelled review route required."
			routes[route.id] = true
	for field in ["label","description","layout","location","route"]:
		if not v.get(field) is String or v[field].is_empty() or v[field].length() > 1024: return "Explicit bounded scenario field required: "+field
	if id == MELEE_KEY:
		var r: Variant = v.get("requirements")
		if not r is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(r,["effects","possessions","opponents","save","combat"]) or r.effects != [] or r.possessions != [] or r.save != true or not r.opponents is Array or r.opponents.size() != 1: return "Explicit one-opponent no-effects encounter required."
		if not opponent_valid(r.opponents[0]): return "Typed authored opponent required."
		if not r.combat is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(r.combat,["policy","player_model","profile","relationship"]) or r.combat.relationship != "explicit-hostile-no-external-claims-v1": return "Explicit bounded encounter relationship required."
	elif id == ENTRY_KEY:
		var r: Variant = v.get("requirements")
		if not r is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(r,["effects","possessions","opponents","save","combat"]+(["population"] if r.has("population") else [])) or r.effects != [] or not r.opponents is Array or r.opponents.size() > 1 or r.save != true or not r.combat is Dictionary or not preload("res://scripts/data/enemy_archetypes.gd").keys(r.combat,["policy","player_model","profile","relationship"]) or r.combat.relationship != ("unclaimed-nonmagical-no-population-v1" if r.opponents.is_empty() and not r.get("population",false) else "explicit-hostile-no-external-claims-v1"): return "Explicit nonmagical player-combat capability required."
		if r.has("population") and (r.population != true or not r.opponents.is_empty()): return "Population requires its layout and no parallel authored opponents."
		for opponent: Variant in r.opponents:
			if not opponent_valid(opponent): return "Typed authored opponent required."
		if not (r.possessions is Array and r.possessions.is_empty()):
			var kit_error := Kit.reason(r.possessions)
			if not kit_error.is_empty(): return kit_error
		for field in ["policy","player_model","profile"]:
			if not preload("res://scripts/data/enemy_archetypes.gd").IDs.valid_id(r.combat[field]): return "Stable nonmagical combat definition required."
	elif id != KEY or v.get("requirements") != {"effects":[],"possessions":[],"opponents":[],"save":true}: return "Walking/geometry capability has no opponents, effects or grants."
	if not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Scenario provenance required."
	var a: Variant = v.get("actor")
	if not a is Dictionary or a.size() != 10 or a.get("schema") != "captured-actor-v1" or a.get("actor") != "player" or a.get("level") != 1 or a.get("initialization") != {"skills_finalized":true,"grants":"external-owner-pending"} or not preload("res://scripts/rule/progression.gd").valid_mode(a.get("policy")): return "Explicit level-one authored actor required; full creation/grants remain pending."
	if not Actor.P.valid_id(a.get("career")): return "Explicit playable career identity required."
	if not a.get("identity") is Dictionary or a.identity.size() != 7: return "Complete actor identity required."
	for field in ["name","race","gender","portrait","reflexes","biography","creation_receipt"]:
		if not a.identity.get(field) is String or a.identity[field].is_empty(): return "Explicit authored actor identity required."
	if a.identity.reflexes not in preload("res://scripts/char/reflex_parameters.gd").IDS: return "Unknown player reflex identity."
	if not a.get("choices") is Dictionary or a.choices.size() != 4 or not a.choices.get("template") is String or not a.choices.get("answers") is Array or not a.choices.get("outcomes") is Array or a.choices.get("custom_career") != {}: return "Authored actor choices required."
	if not a.get("attributes") is Dictionary or not a.get("skills") is Dictionary: return "Permanent actor assignments required."
	var light: Variant = v.get("lighting")
	if Lighting.E.keys(light,["profile"]) and Lighting.E.IDs.valid_id(light.profile): return ""
	if not light is Dictionary or light.size() != 3 or not preload("res://scripts/data/enemy_archetypes.gd").number(light.get("ambient"),0.05,1.0) or not preload("res://scripts/data/enemy_archetypes.gd").number(light.get("energy"),0,3) or not preload("res://scripts/data/enemy_archetypes.gd").number(light.get("range"),2,20): return "Bounded presentation lighting required."
	return ""
func _combat_reference_error(resources: Dictionary, combat: Dictionary, models: Array) -> String:
	for model in models:
		var definition: Dictionary = resources.get("combat.physical:profiles",{}).get("records",{}).get(model,{}).get("value",{})
		if not preload("res://scripts/data/condition_contact_capabilities.gd").physical_model(resources,definition): return "Required qualified physical model is unavailable."
	if resources.get("combat.physical:profiles",{}).get("records",{}).get(combat.policy,{}).get("value",{}).get("kind") != "policy": return "Required physical policy unavailable."
	if resources.get("combat.player-attacks:profiles",{}).get("records",{}).get(combat.profile,{}).get("value",{}).get("schema") != "player-attacks-v2": return "Required player attack profile unavailable."
	return ""

func reference_targets(domain: String, resources: Dictionary) -> Array:
	var layouts := []
	for record: Dictionary in resources.get(DOMAIN+":catalog",{}).get("records",{}).values():
		if record.identity.record == Grants.KEY: continue
		if domain == Lighting.DOMAIN:
			if record.value.lighting.has("profile"): layouts.append(Lighting.PATH+"#"+record.value.lighting.profile)
		else: layouts.append(record.value.layout)
	return layouts

func _reference_issue(record: Dictionary, provider: Dictionary, target: String, message: String) -> Dictionary:
	var token: String = provider.get("token","")
	return {"source":str(provider.provider)+"/"+str(provider.get("file","")),"target":target,
		"reason":message,"referring":record.identity,"provider":provider,"token":token,
		"omittable":not token.is_empty() and not str(provider.provider).begins_with("@shipped/")}

func validate_references(resources: Dictionary) -> Array:
	var issues := []
	for id in resources.get(DOMAIN+":catalog",{}).get("records",{}):
		var record: Dictionary = resources[DOMAIN+":catalog"].records[id]
		var v: Dictionary = record.value
		if id == Grants.KEY:
			for issue in Grants.references(v,resources,magic_definitions,_magic_ticket):
				var source: Dictionary = record.fields[issue.field]
				issues.append(_reference_issue(record,source,issue.target,issue.reason))
			continue
		var parts: PackedStringArray = v.layout.split("#")
		var layout_record: Dictionary = resources.get("layout.inputs:"+parts[0],{}).get("records",{}).get(parts[1] if parts.size() == 2 else "",{})
		var layout: Dictionary = layout_record.get("value",{})
		var career: Dictionary = resources.get("actor.inputs:catalog",{}).get("records",{}).get(v.actor.get("career",""),{}).get("value",{})
		var policy: Dictionary = resources.get("actor.baseline:policy",{}).get("records",{}).get("player",{}).get("value",{})
		var reason := ""
		if id == MELEE_KEY or (id == ENTRY_KEY and not v.requirements.opponents.is_empty()):
			var opponent: Dictionary = v.requirements.opponents[0]
			var catalog: Dictionary = resources.get("npc.archetypes:catalog",{}).get("records",{})
			var slot: Dictionary = catalog.get(opponent.slot,{}).get("value",{})
			var archetype: Dictionary = catalog.get(opponent.archetype,{}).get("value",{})
			var body: Dictionary = catalog.get(archetype.get("body",""),{}).get("value",{})
			var loadout: Dictionary = catalog.get(archetype.get("loadout",""),{}).get("value",{})
			var motion: Dictionary = resources.get("npc.movement:profiles",{}).get("records",{}).get(archetype.get("movement","stock"),{}).get("value",{})
			var corpse: Dictionary = resources.get("combat.corpses:profiles",{}).get("records",{}).get(archetype.get("corpse",""),{}).get("value",{})
			if motion.get("mode") != "ground" or motion.get("open_doors") != false or motion.get("bash_doors") != false or corpse.get("work") != []: reason = "Encounter requires supported ground movement without door/quest-death collaborators."
			if slot.get("kind") != "slot" or slot.get("layout") != v.layout or opponent.archetype not in slot.get("archetypes",[]) or archetype.get("kind") != "archetype" or archetype.get("reaction") != "hostile" or archetype.get("spells") != {"mode":"explicit","tiers":[],"entries":[]} or body.get("locomotion") != "ground" or body.get("water") != "dry" or loadout.get("entries") != [] or loadout.get("equipment_layout") != "none": reason = "Encounter requires real hostile ground actor, explicit empty spells and ordinary unequipped loadout facts and matching slot."
			if id == ENTRY_KEY:
				reason = preload("res://scripts/data/enemy_archetypes.gd").population_archetype_reason(resources,opponent.archetype)
				if slot.get("kind") != "slot" or slot.get("layout") != v.layout or opponent.archetype not in slot.get("archetypes",[]): reason = "Encounter requires its explicit qualified actor and matching layout/slot."
			var combat_error := _combat_reference_error(resources,v.requirements.combat,[v.requirements.combat.player_model,archetype.get("physical","")])
			if not combat_error.is_empty(): reason = combat_error
		if id == ENTRY_KEY:
			for grant: Dictionary in v.get("magic",{}).get("grants",[]):
				var checked: Dictionary = magic_definitions.validate_candidate_spell(_magic_ticket,grant.spell) if magic_definitions != null else {"ok":false,"reason":"Required MAGIC reference validator unavailable."}
				if not checked.ok: reason = "Required authored starter spell "+grant.spell+": "+str(checked.get("reason","Unavailable spell."))
			if v.requirements.get("population",false) and not layout.get("data",{}).has("population"): reason = "Required layout population unavailable."
			var combat_error := _combat_reference_error(resources,v.requirements.combat,[v.requirements.combat.player_model])
			if not combat_error.is_empty(): reason = combat_error
			if v.requirements.possessions is Dictionary:
				var kit_error := Kit.reference_reason(resources,v.requirements.possessions)
				if kit_error.is_empty(): kit_error = Kit.actor_reason(resources,v.requirements.possessions,career)
				if not kit_error.is_empty(): reason = kit_error
			for choice: Dictionary in v.get("outfits",[]):
				var kit_error := Kit.reference_reason(resources,choice.kit)
				if kit_error.is_empty(): kit_error = Kit.actor_reason(resources,choice.kit,career)
				if not kit_error.is_empty(): reason = choice.id+": "+kit_error
			var mechanism: Dictionary = resources.get("loc.mechanisms:layouts",{}).get("records",{}).get(parts[1] if parts.size() == 2 else "",{}).get("value",{})
			if mechanism.get("kind") != "layout" or mechanism.get("layout") != v.layout: reason = "Required nonmagical LOC admission unavailable."
		if parts.size() != 2 or layout.get("kind") != "layout" or layout.get("data",{}).get("location") != v.location: reason = "Required scenario layout/location absent or changed."
		elif career.get("kind") != "class":
			var catalog: Dictionary = resources.get("actor.inputs:catalog",{})
			var provider: Dictionary = record.fields.actor
			if str(provider.provider).begins_with("@shipped/"):
				provider = catalog.get("records",{}).get(v.actor.career,{}).get("fields",{}).get("kind",catalog.get("replacement_source",provider))
			issues.append(_reference_issue(record,provider,v.actor.career,"Required playable career absent."))
		else:
			if policy.has("progression"):
				var error := preload("res://scripts/data/progression_policy.gd").career_error(policy,career.data)
				if not error.is_empty():
					var source: Dictionary = resources["actor.inputs:catalog"].records[v.actor.career].fields.data
					var tuning: Dictionary = resources["actor.baseline:policy"].records.player.fields.progression
					if error.begins_with("Unsupported") and not str(tuning.provider).begins_with("@shipped/"): source = tuning
					issues.append(_reference_issue(record,source,v.actor.career,error))
			for group in ["attributes","skills"]:
				var bounds: Dictionary = policy.get(group,{})
				if v.actor[group].size() != bounds.size(): reason = "Actor assignment identities differ from CHAR policy."
				for key in bounds:
					if not N.integer(v.actor[group].get(key),bounds[key].min,bounds[key].max): reason = "Actor assignment violates CHAR policy."
			var arrivals: Dictionary = layout.data.get("arrivals",{})
			if arrivals.get("routes",[]).filter(func(r: Dictionary): return r.id == v.route and r.kind == "opening").size() != 1: reason = "Required explicit opening route absent."
			for review: Dictionary in v.get("review_routes",[]):
				if arrivals.get("routes",[]).filter(func(r: Dictionary): return r.id == review.id and r.kind == "general").size() == 1: continue
				# Unrelated later fields (e.g. description) cannot author this link.
				# For an unchanged stock link identify the changed layout instead.
				var source: Dictionary = record.fields.review_routes
				if str(source.provider).begins_with("@shipped/"):
					source = record.fields.layout
					if str(source.provider).begins_with("@shipped/"):
						source = layout_record.get("fields",{}).get("data",source)
				issues.append(_reference_issue(record,source,review.id,"Required explicit survey route absent."))
		if not reason.is_empty(): issues.append({"source":DOMAIN+":catalog","target":id,"reason":reason,"referring":record.identity,"provider":record.winner,"omittable":false})
		var profile: String = v.lighting.get("profile","")
		var profiles: Dictionary = resources.get(Lighting.DOMAIN+":"+Lighting.PATH,{})
		if not profile.is_empty() and not profiles.get("records",{}).has(profile):
			var attribution: Dictionary = record.fields.lighting
			# A shipped selection cannot be repaired by omitting its scenario.
			# An authored bad reference stays attributable to the selecting field.
			if str(attribution.provider).begins_with("@shipped/"):
				attribution = profiles.get("replacement_source",attribution)
			var token: String = attribution.get("token","")
			issues.append({"source":str(attribution.provider)+"/"+str(attribution.get("file","")),"target":profile,
				"reason":"Selected dungeon lighting profile is absent.","referring":record.identity,
				"provider":attribution,"token":token,"omittable":not token.is_empty() and not str(attribution.provider).begins_with("@shipped/")})
	return issues

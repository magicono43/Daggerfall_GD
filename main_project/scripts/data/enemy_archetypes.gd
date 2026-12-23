extends RefCounted
## Explicit bounded NPC construction definitions; no art-derived mechanics.
const DOMAIN := "npc.archetypes"
const VERSION := "npc-archetypes-v1"
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const Actor = preload("res://scripts/data/actor_baseline.gd")
const Health = preload("res://scripts/rule/enemy_health.gd")
const COATINGS := "starting-weapon-coatings"
const Contacts = preload("res://scripts/data/condition_contact_capabilities.gd")
const Marker = preload("res://scripts/rule/dungeon_marker.gd")
var include_m2 := false

func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"combat.archery","combat.physical","magic.conditions","combat.corpses","av.enemy-visuals","npc.sensing","npc.movement","npc.spellcasting","combat.enemy-attacks","layout.inputs","item.construction","item.loot","item.equipment","item-spell.inputs","magic.definitions"],"reference_projection":{"layout.inputs":"selected_values","item-spell.inputs":"kinds","magic.definitions":"kinds"},"operations":["add","replace","patch"],"required_resources":["catalog"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String:
	return "" if path == "catalog" else "Enemy construction uses catalog."
func bundled_contributions() -> Array:
	var result := []
	var files := ["archetypes.json"]
	if include_m2: files.append_array(["m2_encounter.json","dungeon_enemies.json","outfits.json","casters.json","caster_population.json","archers.json","archer_capabilities.json","stronghold.json","classic_dungeons.json"])
	for file in files: result.append({"root":"res://content/npc","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/npc/"+file)})
	return result
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	# Older v1 flag patches inherited classic-flags from the shipped table.
	# Attribute the implied policy to that patch. Explicit policies always
	# go through normal validation, including incompatible source + flag.
	var candidates: Variant = fields.get("candidates")
	if previous.get("kind") == "population" and not fields.has("correlation") and candidates is Array and not candidates.is_empty() and keys(candidates[0],["archetype","flag"]):
		fields = fields.merged({"correlation":"classic-flags"})
	# Existing v1 correlation-only patches change the former opening pool to
	# a level-independent policy. Fold repeated opening positions into weights.
	if previous.get("kind") == "population" and ordered(previous) and fields.has("correlation") and not fields.has("candidates"):
		var weights := {}
		for id: String in previous.candidates.slice(0,6):
			weights[id] = weights.get(id,0)+1
		fields = fields.merged({"candidates":weights.keys().map(func(id): return {"archetype":id,"weight":weights[id]})})
	# A legacy pool replaces both branches. A column edit retains only an
	# existing seed, never a stale flag map. Explicit branch edits always win.
	if previous.has("classic_candidates") and (fields.has("candidates") or fields.has("correlation")) and not fields.has("classic_candidates"):
		if not (ordered(fields) and previous.classic_candidates is Dictionary):
			fields = fields.merged({"classic_candidates":[]})
	return {"ok":true,"value":previous.merged(fields,true).duplicate(true),"field_paths":fields.keys()}
static func keys(value: Variant, fields: Array) -> bool:
	if not value is Dictionary or value.size() != fields.size(): return false
	for field in fields:
		if not value.has(field): return false
	return true
static func number(value: Variant, low: float, high: float) -> bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and value >= low and value <= high
static func ids(values: Variant, limit := 64) -> bool:
	if not values is Array or values.size() > limit: return false
	var seen := {}
	for id in values:
		if not IDs.valid_id(id) or seen.has(id): return false
		seen[id] = true
	return true

static func spells_at(v: Dictionary, level: int) -> Array:
	if v.spells.mode == "explicit": return v.spells.entries.duplicate()
	return v.spells.tiers[mini(v.spells.tiers.size()-1,level/int(v.setup.spell_tier_divisor))].duplicate()

static func ordered(profile: Dictionary) -> bool:
	var pool: Variant = profile.get("candidates")
	return pool is Array and not pool.is_empty() and pool[0] is String

## Conservative preparation across both settings at this level. This path
## never selects a type. Full references and LOC slots stay level-independent.
static func level_visuals(profile: Dictionary, level: int) -> Array:
	var ids_at_level := {}
	var bounds := Marker.alternate_range(level)
	for i in range(bounds.x,bounds.y+1): ids_at_level[profile.candidates[i]] = true
	var classic: Variant = profile.get("classic_candidates",[])
	if classic is Dictionary:
		for percentile in [80,95,100]:
			bounds = Marker.classic_range(level,percentile)
			for i in range(bounds.x,bounds.y+1): ids_at_level[profile.candidates[i]] = true
	else:
		for candidate: Dictionary in classic: ids_at_level[candidate.archetype] = true
	return ids_at_level.keys()

## Compile once per distinct profile in a single assignment or validation.
## Never use the narrowed result to prepare slots, bodies or presentation.
static func population_policy(profile: Dictionary, alternate: bool, level: int) -> Dictionary:
	var classic: Variant = profile.get("classic_candidates",[])
	if not alternate and not classic.is_empty():
		if classic is Dictionary:
			return {"correlation":"classic-flags","candidates":profile.candidates,"columns":Marker.classic_columns(int(classic.location_id),level)}
		return {"correlation":"classic-flags","candidates":classic}
	if ordered(profile):
		var bounds := Marker.alternate_range(level)
		return {"correlation":"source","candidates":profile.candidates.slice(bounds.x,bounds.y+1)}
	return profile

# An unresolved ordered profile exposes all reachable types. A resolved
# policy exposes just its active window or the exact chosen flag.
static func population_choices(profile: Dictionary, flag: int) -> Array:
	if profile.has("columns"):
		if flag < 1 or flag >= Marker.SLOTS: return []
		return [profile.candidates[profile.columns[flag]]]
	if ordered(profile):
		var unique := {}
		for id: String in profile.candidates: unique[id] = true
		return unique.keys()
	var choices := []
	for candidate: Dictionary in profile.candidates:
		if candidate.has("flag"):
			if flag == 0 and candidate.flag > 6: continue
			if flag != 0 and candidate.flag != flag: continue
		if candidate.archetype not in choices: choices.append(candidate.archetype)
	return choices

static func sensing_id(v: Dictionary) -> String:
	# Existing archetypes-v1 additions predate sensing. Their declared compatibility
	# mapping uses the replaceable stock DATA profile; it supplies no owner tuning.
	return str(v.get("sensing","stock"))

func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION: return "Versioned enemy definition required."
	if _id == COATINGS and v.get("kind") != "coating-map": return "Starting weapon loadout bindings required."
	match v.get("kind"):
		"coating-map":
			if _id != COATINGS or not keys(v,["schema","kind","loadouts","provenance"]) or not v.loadouts is Dictionary: return "One explicit loadout coating map required."
			for key in v.loadouts:
				if not IDs.valid_id(key) or not IDs.valid_id(v.loadouts[key]): return "Stable loadout and coating IDs required."
		"coating":
			if not keys(v,["schema","kind","minimum_level","chance","pool","trigger","consume","provenance"]): return "Complete weapon coating policy required."
			if not N.integer(v.minimum_level,1,1000000) or not N.integer(v.chance,0,100): return "Invalid coating level or percentage."
			if v.trigger not in ["positive-melee","critical-melee"] or v.consume not in ["attempt","admission"]: return "Unsupported weapon poison trigger or consumption."
			if not v.pool is Array or v.pool.is_empty() or v.pool.size() > 256: return "One to 256 ordered exposure positions required."
			for effect in v.pool:
				if not IDs.valid_id(effect): return "Stable weapon exposure IDs required."
		"population":
			var fields := ["schema","kind","dungeon_type","correlation","candidates","provenance"]
			if v.has("classic_candidates"): fields.append("classic_candidates")
			if not keys(v,fields) or not N.integer(v.dungeon_type,0,255) or v.correlation not in ["source","classic-flags"] or not v.candidates is Array or v.candidates.is_empty() or v.candidates.size() > 32: return "Explicit bounded population profile required."
			var seen := {}
			var total := 0
			var mapped := keys(v.candidates[0],["archetype","flag"])
			var table := ordered(v)
			if table and (v.candidates.size() != Marker.COLUMNS or v.correlation != "source"): return "Ordered dry tables require 20 positions and source correlation."
			for c: Variant in v.candidates:
				if table:
					if not IDs.valid_id(c): return "Each position requires an archetype ID."
					seen[c] = true
					continue
				if mapped:
					if v.correlation != "classic-flags" or not keys(c,["archetype","flag"]) or not IDs.valid_id(c.archetype) or not N.integer(c.flag,1,255) or seen.has(int(c.flag)): return "Distinct positive marker flags and one archetype per flag required."
					seen[int(c.flag)] = true
					continue
				if not keys(c,["archetype","weight"]) or not IDs.valid_id(c.archetype) or seen.has(c.archetype) or not N.integer(c.weight,1,1000000): return "Unique positively weighted candidate closure required."
				seen[c.archetype] = true; total += int(c.weight)
			if total > 2147483647: return "Population weight sum exceeds the random domain."
			var classic: Variant = v.get("classic_candidates",[])
			if classic is Dictionary:
				if not table or not keys(classic,["location_id"]) or not N.integer(classic.location_id,0,65535): return "Classic dry selection requires an ordered table and a dungeon LocationId."
			elif not classic is Array: return "Expected a dungeon seed or classic bindings."
			elif not classic.is_empty():
				if v.correlation != "source" or classic.size() != 6: return "Classic bindings require a source pool and six dry slots."
				var flags := {}
				for c: Variant in classic:
					if not keys(c,["archetype","flag"]) or not N.integer(c.flag,1,6) or flags.has(int(c.flag)) or not IDs.valid_id(c.archetype) or not seen.has(c.archetype): return "Classic bindings require flags 1 through 6 and archetypes from the candidate pool."
					flags[int(c.flag)] = true
		"slot":
			if not keys(v,["schema","kind","layout","placement","record","archetypes","poses","required","provenance"]) or not ids(v.archetypes) or v.archetypes.is_empty() or not preload("res://scripts/data/geography_inputs.gd").valid_ref(v.layout) or not IDs.valid_id(v.placement) or not (v.record == "@ground" or IDs.valid_id(v.record)) or typeof(v.required) != TYPE_BOOL or not v.poses is Array or v.poses.is_empty() or v.poses.size() > 16: return "Explicit scoped slot and bounded authored alternatives required."
			for pose in v.poses:
				if not keys(pose,["sole","forward"]) or not pose.sole is Array or pose.sole.size() != 3 or not pose.forward is Array or pose.forward.size() != 3: return "Explicit metre sole and unit forward required."
				for component in pose.sole:
					if not number(component,-8192,8192): return "Unsupported local pose extent."
				for component in pose.forward:
					if not number(component,-1,1): return "Finite facing required."
				var forward := Vector3(pose.forward[0],pose.forward[1],pose.forward[2])
				if absf(forward.y) > 0.000001 or absf(forward.length()-1.0) > 0.000001: return "Horizontal unit facing required."
		"body":
			var body_fields := ["schema","kind","radius","height","locomotion","water","group","language","base_weight_classic","provenance"]
			if v.has("detection_tags"):
				body_fields.append("detection_tags")
				if not ids(v.detection_tags): return "Unique authoritative detector tags required."
			if v.has("illusion_counters"):
				body_fields.append("illusion_counters")
				if not preload("res://scripts/magic/definitions.gd").strings(v.illusion_counters,["invisibility","chameleon","shadow"]): return "Declared supported illusion counters required."
			if not keys(v,body_fields): return "Complete body/property mapping required."
			if not number(v.radius,0.05,1.0) or not number(v.height,float(v.radius)*2,3.0) or v.locomotion not in ["ground","flying","swimming"] or v.water not in ["dry","required"]: return "Unsupported capsule/locomotion/water profile."
			if v.group not in ["animals","humanoid","undead","daedra","none"] or not (v.language == "none" or v.language in preload("res://scripts/rule/language_pacification.gd").LANGUAGES) or not N.integer(v.base_weight_classic,0,1000000): return "Explicit group/language/weight required."
		"outfit":
			if not keys(v,["schema","kind","slots","bodies","provenance"]) or not v.slots is Array or v.slots.is_empty() or v.slots.size() > 32 or not v.bodies is Dictionary or v.bodies.is_empty(): return "Complete equipment variant required."
			if not v.bodies.has_all(preload("res://scripts/data/creation_career.gd").PLAYABLE_RACES): return "An outfit must support every playable race."
			for race in v.bodies:
				var forms: Variant = v.bodies[race]
				if not IDs.valid_id(race) or not keys(forms,["male","female"]) or not IDs.valid_id(forms.male) or not IDs.valid_id(forms.female): return "Explicit player body mappings required."
			var seen := {}
			for slot in v.slots:
				if not keys(slot,["id","choices"]) or not IDs.valid_id(slot.id) or seen.has(slot.id) or not slot.choices is Array or slot.choices.is_empty(): return "Unique outfit slot and choices required."
				seen[slot.id] = true
				var total := 0
				for option in slot.choices:
					if not keys(option,["percent","profiles"]) or not N.integer(option.percent,1,100) or not ids(option.profiles) or option.profiles.is_empty(): return "Positive chance and explicit template alternatives required."
					total += int(option.percent)
				if total > 100: return "Outfit slot exceeds 100 percent."
		"loadout":
			var loadout_fields := ["schema","kind","quality","equipment_layout","entries","provenance"]
			if v.has("loot"):
				loadout_fields.append("loot")
				if not v.loot is Dictionary or not keys(v.loot,["profile","body","level"]) or not IDs.valid_id(v.loot.profile) or not v.loot.body is String or not N.integer(v.loot.level,1,1000): return "Explicit loot profile/body/fixed-level context required."
			if not keys(v,loadout_fields) or not (v.equipment_layout == "none" or IDs.valid_id(v.equipment_layout)) or v.quality not in ["player-level","enemy-level","fixed"] or not v.entries is Array or v.entries.size() > 32: return "Explicit bounded loadout required (empty entries valid)."
			var seen := {}
			var outfit := false
			for entry in v.entries:
				if entry is Dictionary and entry.get("mode") == "outfit":
					if outfit or not keys(entry,["mode","variants"]) or not ids(entry.variants) or entry.variants.is_empty() or v.quality == "fixed" or v.equipment_layout == "none": return "One leading generated outfit with explicit quality and layout required."
					if not seen.is_empty(): return "Outfit must precede fixed supplies."
					outfit = true
					continue
				if not keys(entry,["id","mode","profile","parameters","equipped","required"]) or not IDs.valid_id(entry.id) or seen.has(entry.id) or entry.mode not in ["fixed","generated"] or not IDs.valid_id(entry.profile) or not entry.parameters is Dictionary or typeof(entry.equipped) != TYPE_BOOL or typeof(entry.required) != TYPE_BOOL: return "Typed unique ITEM loadout entry required."
				if outfit and (entry.equipped or entry.mode != "fixed"): return "Only carried fixed supplies may follow a generated outfit."
				if not outfit and (v.quality == "fixed") != (entry.mode == "fixed"): return "Fixed quality requires explicit fixed items; generated quality requires generation."
				if entry.equipped and v.equipment_layout == "none": return "Equipped loadout requires an explicit equipment layout."
				if entry.mode == "generated" and v.entries.size() != 1: return "The supported generated loadout uses one explicitly scoped ITEM template pool."
				seen[entry.id] = true
		"archetype":
			var fields := ["schema","kind","policy","level","health","attributes","base_armor","body","loadout","spells","setup","team","reaction","provenance"]
			if v.has("public_name"):
				fields.append("public_name")
				if not v.public_name is String or v.public_name.strip_edges().is_empty() or v.public_name != v.public_name.strip_edges() or v.public_name.length() > 96 or v.public_name.contains("\n") or v.public_name.contains("\r"): return "A single visible enemy name of up to 96 characters is required."
			if v.has("sensing"): fields.append("sensing")
			if v.has("movement"): fields.append("movement")
			if v.has("attack"): fields.append("attack")
			if v.has("visual"): fields.append("visual")
			if v.has("physical"): fields.append("physical")
			if v.has("spellcasting"):
				fields.append("spellcasting")
				if not IDs.valid_id(v.spellcasting): return "Typed spellcasting policy or explicit none required."
			if v.has("archery"):
				fields.append("archery")
				if not IDs.valid_id(v.archery): return "Typed archery profile required."
			if v.has("corpse_form"):
				fields.append("corpse_form")
				var form_fields := ["gender","variant"]
				if v.corpse_form is Dictionary and v.corpse_form.has("winged_variant"):
					if not IDs.valid_id(v.corpse_form.winged_variant): return "Stable winged corpse variant required."
					form_fields.append("winged_variant")
				if not keys(v.corpse_form,form_fields) or v.corpse_form.gender not in ["male","female","unspecified"] or not IDs.valid_id(v.corpse_form.variant): return "Explicit corpse gender/body variant required."
			if v.has("corpse"):
				fields.append("corpse")
				if not IDs.valid_id(v.corpse): return "Typed explicit corpse preparation policy required."
			if v.has("physical") and not IDs.valid_id(v.physical): return "Typed physical model required."
			if v.has("visual") and not (v.visual == "none" or IDs.valid_id(v.visual)): return "Typed visual profile or explicit none required."
			if not IDs.valid_id(v.get("attack","stock")): return "Typed attack profile required."
			if not IDs.valid_id(v.get("movement","stock")): return "Typed movement profile required."
			if v.has("sensing") and not v.sensing is String: return "Typed sensing profile identity required."
			if not keys(v,fields) or not IDs.valid_id(sensing_id(v)): return "Complete archetype and valid sensing reference required; spell/loadout omission is not empty."
			if not keys(v.setup,["skill_per_level","skill_offset","skill_cap","casting_skill","magicka_per_level","magicka_offset","watch_bonus_min","watch_bonus_max","spell_tier_divisor"]): return "Resolved construction parameters required."
			for field in v.setup:
				if not N.integer(v.setup[field],1 if field == "spell_tier_divisor" else 0,1000): return "Unsupported construction parameter domain."
			if v.setup.watch_bonus_min > v.setup.watch_bonus_max or v.setup.watch_bonus_max > 64: return "Bounded ordered watch bonus required."
			if v.policy not in ["monster","class","watch","custom"] or not IDs.valid_id(v.body) or not IDs.valid_id(v.loadout) or not IDs.valid_id(v.team) or v.reaction not in ["hostile","neutral","friendly"] or not N.integer(v.base_armor,-1000,1000): return "Unsupported construction policy or required identity."
			if not keys(v.level,["mode","minimum","maximum"]) or v.level.mode not in ["authored","player"] or not N.integer(v.level.minimum,1,Health.MAX_LEVEL) or not N.integer(v.level.maximum,1,Health.MAX_LEVEL) or v.level.minimum > v.level.maximum: return "Bounded level policy required."
			if v.policy == "monster" and v.level.mode != "authored": return "Stock monsters require authored level."
			if v.policy in ["class","watch"] and v.level.mode != "player": return "Stock classes/watch capture player level."
			if v.policy == "watch" and v.level.maximum > Health.MAX_LEVEL-int(v.setup.watch_bonus_max): return "Watch level envelope must allow all bonus draws."
			if not v.health is Dictionary: return "Explicit health policy required."
			var health: Dictionary = v.health.duplicate(true)
			if health.get("mode") == "class": health.level = int(v.level.maximum)+(int(v.setup.watch_bonus_max) if v.policy == "watch" else 0)
			var invalid := Health.reason(health)
			if not invalid.is_empty(): return invalid
			if (v.policy == "monster" and health.mode != "monster") or (v.policy in ["class","watch"] and health.mode != "class"): return "Health policy conflicts with declared stock construction."
			if not v.attributes is Dictionary or v.attributes.size() != Actor.ATTRIBUTES.size(): return "All authored attributes required."
			for attribute in Actor.ATTRIBUTES:
				# Captured melee timing requires positive permanent Speed. Live Speed
				# may still become zero and uses the attack profile's validated floor.
				if not N.integer(v.attributes.get(attribute),1 if attribute == "speed" else 0,1000000): return "Positive bounded permanent Speed required." if attribute == "speed" else "Invalid authored attribute."
			if not keys(v.spells,["mode","entries","tiers"]) or v.spells.mode not in ["explicit","class-tiers"] or not ids(v.spells.entries) or not v.spells.tiers is Array or v.spells.tiers.size() > 7: return "Explicit bounded spell policy required; empty entries are valid."
			if v.spells.mode == "explicit" and not v.spells.tiers.is_empty(): return "Explicit spell lists do not consume tiers."
			if v.spells.mode == "class-tiers" and (v.spells.tiers.is_empty() or not v.spells.entries.is_empty()): return "Declared complete supported class tiers required."
			for tier in v.spells.tiers:
				if not ids(tier): return "Typed tier spell references required."
		_: return "Unknown required enemy definition kind."
	if not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "Definition provenance required."
	return ""


func reference_targets(_domain: String, resources: Dictionary) -> Array:
	var layouts := []
	for record: Dictionary in resources.get(DOMAIN+":catalog",{}).get("records",{}).values():
		if record.value.kind == "slot": layouts.append(record.value.layout)
	return layouts

func nested_reference_targets(domain: String, resources: Dictionary) -> Array:
	var blocks := []
	for key: String in resources:
		if not key.begins_with(domain+":"): continue
		for layout: Dictionary in resources[key].records.values():
			for placement: Dictionary in layout.value.data.get("placements",[]):
				blocks.append(placement.block)
	return blocks

func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var issues: Array = []
	for id in records:
		var v: Dictionary = records[id].value
		if v.kind == "coating-map":
			for key: String in v.loadouts:
				var loadout: Dictionary = records.get(key,{}).get("value",{})
				if loadout.get("kind") != "loadout" or loadout.equipment_layout == "none":
					var issue := _reference_issue(records[id],"loadouts",key,"Coatings require a loadout with equipment.")
					if not issue.omittable and records.has(key):
						var target := _reference_issue(records[key],"equipment_layout",key,issue.reason)
						if target.omittable: issue = target
					issues.append(issue)
				if records.get(v.loadouts[key],{}).get("value",{}).get("kind") != "coating":
					issues.append(_reference_issue(records[id],"loadouts",v.loadouts[key],"Unknown weapon coating policy."))
		if v.kind == "coating":
			var models: Dictionary = resources.get("magic.conditions:profiles",{}).get("records",{})
			for effect: String in v.pool:
				var row: Dictionary = models.get(effect,{})
				var model: Dictionary = row.get("value",{})
				if model.get("kind") != "model" or not Contacts.weapon_model(model.value):
					var issue := _reference_issue(records[id],"pool",effect,"Weapon requires a single poison exposure for living opponents.")
					if not issue.omittable and not row.is_empty():
						var target := _reference_issue(row,"value",effect,issue.reason)
						if target.omittable: issue = target
					issues.append(issue)
		if v.kind == "population":
			var targets := {}
			for candidate: Variant in v.candidates:
				var target: String = candidate if candidate is String else candidate.archetype
				if targets.has(target): continue
				targets[target] = true
				if records.get(target,{}).get("value",{}).get("kind") != "archetype":
					issues.append(_reference_issue(records[id],"candidates",target,"Required population candidate absent or wrong kind."))
					continue
				var boundary := population_archetype_reason(resources,target)
				if not boundary.is_empty():
					var actor: Dictionary = records[target]
					var body_row: Dictionary = records.get(actor.value.body,{})
					var body: Dictionary = body_row.get("value",{})
					var motion: Dictionary = resources.get("npc.movement:profiles",{}).get("records",{}).get(actor.value.get("movement","stock"),{}).get("value",{})
					# The direct actor join below owns these failures and knows
					# which movement, body or field contribution to omit.
					if body.get("kind") != "body" or motion.is_empty() or _flight_mismatch(body,motion): continue
					var issue := _reference_issue(records[id],"candidates",target,boundary)
					if body.water != "dry" or body.locomotion not in ["ground","flying"]:
						var field := "water" if body.water != "dry" else "locomotion"
						var invalid := _reference_issue(body_row,field,target,boundary)
						if not invalid.omittable: invalid = _reference_issue(actor,"body",target,boundary)
						if invalid.omittable: issue = invalid
					issues.append(issue)
		if v.kind == "slot":
			for archetype in v.archetypes:
				if records.get(archetype,{}).get("value",{}).get("kind") != "archetype": issues.append({"source":id,"target":archetype,"reason":"Required slot archetype absent."})
			var parts: PackedStringArray = v.layout.split("#")
			var layout: Dictionary = resources.get("layout.inputs:"+parts[0],{}).get("records",{}).get(parts[1],{}).get("value",{})
			var placement := {}
			for p in layout.get("data",{}).get("placements",[]):
				if p.id == v.placement: placement = p
			var block := {}
			if placement.has("block"):
				var block_parts: PackedStringArray = placement.block.split("#")
				if block_parts.size() == 2: block = resources.get("layout.inputs:"+block_parts[0],{}).get("records",{}).get(block_parts[1],{}).get("value",{})
			var found: bool = v.record == "@ground" and block.get("data",{}).get("format") == "RMB" and block.get("data",{}).get("structure",{}).has("ground")
			# Imported blocks publish guarded source mappings, not decoded record
			# arrays. Their exact scoped record is checked against prepared LOC
			# bindings during entry preflight and again before construction.
			if block.get("kind") == "block" and block.get("data",{}).get("mode") == "classic-source" and block.data.get("format") in ["RDB","RMB"] and v.record != "@ground": found = true
			for record in block.get("data",{}).get("records",[]):
				found = found or record.id == v.record
			if layout.get("kind") != "layout" or not found: issues.append({"source":id,"target":v.layout+"/"+v.placement+"/"+v.record,"reason":"Required stable layout/placed-slot binding absent."})
		if v.kind == "archetype":
			if v.has("corpse") and resources.get("combat.corpses:profiles",{}).get("records",{}).get(v.corpse,{}).get("value",{}).get("kind") != "preparation": issues.append({"source":id,"target":v.corpse,"reason":"Required corpse preparation policy absent."})
			if v.has("physical") and resources.get("combat.physical:profiles",{}).get("records",{}).get(v.physical,{}).get("value",{}).get("kind") != "model": issues.append({"source":id,"target":v.physical,"reason":"Required physical model absent."})
			if v.get("visual","none") != "none" and resources.get("av.enemy-visuals:catalog",{}).get("records",{}).get(v.visual,{}).get("value",{}).get("kind") != "profile": issues.append({"source":id,"target":v.visual,"reason":"Required enemy visual profile absent."})
			var strike: String = v.get("attack","stock")
			var attack_row: Dictionary = resources.get("combat.enemy-attacks:profiles",{}).get("records",{}).get(strike,{})
			var policy: Dictionary = attack_row.get("value",{})
			if policy.get("schema") != "enemy-attacks-v1":
				issues.append(_reference_issue(records[id],"attack",strike,"Required attack profile absent."))
			elif policy.has("sequences"):
				var art_row: Dictionary = resources.get("av.enemy-visuals:catalog",{}).get("records",{}).get(v.get("visual","none"),{})
				var art: Dictionary = art_row.get("value",{})
				var directions: Array = art.get("states",{}).get("attack",{}).get("directions",[])
				var slots := 0
				for sequence in policy.sequences:
					slots = maxi(slots,1+int(sequence.frames.max()))
				if directions.is_empty() or directions.any(func(d): return d.images.size() < slots):
					var reason := "Melee sequence requires matching attack images in every direction."
					# Follow the actual frame and art fields through unrelated later patches.
					var issue := _reference_issue(attack_row,"sequences",strike,reason)
					if not issue.omittable: issue = _reference_issue(records[id],"attack",strike,reason)
					if not issue.omittable: issue = _reference_issue(records[id],"visual",v.get("visual","none"),reason)
					if not issue.omittable: issue = _reference_issue(art_row,"states",strike,reason)
					issues.append(issue)
			if resources.get("npc.sensing:policies",{}).get("records",{}).get(sensing_id(v),{}).get("value",{}).get("schema") != "npc-sensing-v1": issues.append({"source":id,"target":sensing_id(v),"reason":"Required sensing policy absent."})
			var profile: String = v.get("movement","stock")
			var motion_row: Dictionary = resources.get("npc.movement:profiles",{}).get("records",{}).get(profile,{})
			var selected_motion: Dictionary = motion_row.get("value",{})
			var body_row: Dictionary = records.get(v.body,{})
			var selected_body: Dictionary = body_row.get("value",{})
			var winged_variant: String = v.get("corpse_form",{}).get("winged_variant","")
			if not winged_variant.is_empty():
				var remains: Dictionary = resources.get("combat.corpses:profiles",{}).get("records",{}).get(v.get("corpse",""),{}).get("value",{})
				if not remains.get("variants",{}).has(winged_variant):
					issues.append(_reference_issue(records[id],"corpse_form",winged_variant,"Winged corpse variant missing from the selected policy."))
			if selected_motion.has("wings"):
				var visual: Dictionary = resources.get("av.enemy-visuals:catalog",{}).get("records",{}).get(v.get("visual","none"),{}).get("value",{})
				var states: Dictionary = visual.get("states",{})
				if not states.has("transform") or selected_body.get("locomotion") != "ground" or selected_body.get("water") != "dry":
					issues.append(_reference_issue(records[id],"movement",profile,"Wing transformation requires a dry ground body and transform, winged and winged-attack sequences."))
			if selected_motion.get("schema") != "npc-movement-v1":
				issues.append(_reference_issue(records[id],"movement",profile,"Required movement profile absent."))
			var force: Dictionary = selected_motion.get("knockback",{})
			if force.get("enabled",false) and force.resistance < 1 and selected_body.get("base_weight_classic") == 0:
				var reason := "Positive body weight required for eligible knockback."
				var issue := _reference_issue(body_row,"base_weight_classic",profile,reason)
				if not issue.omittable: issue = _reference_issue(records[id],"movement",profile,reason)
				if not issue.omittable: issue = _reference_issue(records[id],"body",v.body,reason)
				if not issue.omittable: issue = _reference_issue(motion_row,"knockback",v.body,reason)
				issues.append(issue)
			if _flight_mismatch(selected_body,selected_motion):
				var reason := "Flying body, dry medium and qualified air policy must agree."
				var issue := _reference_issue(records[id],"movement",profile,reason)
				if not issue.omittable: issue = _reference_issue(records[id],"body",v.body,reason)
				if not issue.omittable and selected_body.get("water") != "dry": issue = _reference_issue(body_row,"water",profile,reason)
				if not issue.omittable: issue = _reference_issue(body_row,"locomotion",profile,reason)
				if not issue.omittable: issue = _reference_issue(motion_row,"mode",v.body,reason)
				issues.append(issue)
			for field in ["body","loadout"]:
				if records.get(v[field],{}).get("value",{}).get("kind") != field: issues.append({"source":id,"target":v[field],"reason":"Required typed "+field+" reference absent."})
			var spell_refs: Array = v.spells.entries.duplicate()
			for tier in v.spells.tiers: spell_refs.append_array(tier)
			for spell in spell_refs:
				if resources.get("item-spell.inputs:catalog",{}).get("records",{}).get(spell,{}).get("value",{}).get("kind") != "spell_source" and resources.get("magic.definitions:catalog",{}).get("records",{}).get(spell,{}).get("value",{}).get("kind") != "spell": issues.append(_reference_issue(records[id],"spells",spell,"Required native/classic spell identity absent."))
			if v.get("spellcasting","none") != "none" and resources.get("npc.spellcasting:profiles",{}).get("records",{}).get(v.spellcasting,{}).get("value",{}).get("kind") != "tactics": issues.append(_reference_issue(records[id],"spellcasting",v.spellcasting,"Required spellcasting tactics absent."))
			if v.get("archery","none") != "none":
				var bow: Dictionary = resources.get("combat.archery:profiles",{}).get("records",{}).get(v.archery,{}).get("value",{})
				var tactics: Dictionary = resources.get("npc.spellcasting:profiles",{}).get("records",{}).get(v.get("spellcasting","none"),{}).get("value",{})
				if bow.get("kind") != "physical-bow" or "bow" not in tactics.get("order",[]): issues.append({"source":id,"target":v.archery,"reason":"Required qualified physical bow/tactical route absent."})
				var loadout: Dictionary = records.get(v.loadout,{}).get("value",{})
				if not loadout.get("entries",[]).any(func(e): return e.get("required",false) and e.profile in bow.get("bows",[])) or not loadout.get("entries",[]).any(func(e): return e.get("required",false) and bow.get("ammo",{}).has(e.profile)): issues.append({"source":id,"target":v.loadout,"reason":"Finite archery requires compatible own bow and ammunition in the fresh loadout."})
		if v.kind == "loadout":
			if v.has("loot"):
				var binding := preload("res://scripts/data/loot.gd").binding_issue(resources,records[id],"loot",v.loot,["player","enemy","fixed"])
				if not binding.is_empty(): issues.append(binding)
			if v.equipment_layout != "none" and resources.get("item.equipment:profiles",{}).get("records",{}).get(v.equipment_layout,{}).get("value",{}).get("kind") != "layout": issues.append({"source":id,"target":v.equipment_layout,"reason":"Required equipment layout absent."})
			for entry in v.entries:
				if entry.mode == "outfit":
					for variant in entry.variants:
						var row: Dictionary = records.get(variant,{})
						if row.get("value",{}).get("kind") != "outfit":
							issues.append(_reference_issue(records[id],"entries",variant,"Required equipment variant absent."))
							continue
						var issue := _outfit_issue(resources,row,v.equipment_layout)
						if not issue.is_empty():
							if not issue.omittable:
								var input := _reference_issue(records[id],"entries",variant,issue.reason)
								if input.omittable: issue = input
							issues.append(issue)
					continue
				if entry.required and resources.get("item.construction:profiles",{}).get("records",{}).get(entry.profile,{}).get("value",{}).get("kind") != "template": issues.append({"source":id,"target":entry.profile,"reason":"Required ITEM template absent."})
				if entry.required and entry.equipped and resources.get("item.equipment:profiles",{}).get("records",{}).get(v.equipment_layout+"-"+entry.profile,{}).get("value",{}).get("kind") != "item": issues.append({"source":id,"target":entry.profile,"reason":"Required equipment item map absent."})
	for issue in issues:
		if issue.has("provider"): continue
		issue.referring = records[issue.source].identity.duplicate(true)
		issue.provider = records[issue.source].winner.duplicate(true)
	return issues

## Check every possible draw, including mutually exclusive off-hand options.
## A two-handed item in a one-hand off-hand roll remains carried only.
static func _outfit_issue(resources: Dictionary, row: Dictionary, layout: String) -> Dictionary:
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var equipment: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{})
	var occupied := {}
	for slot in row.value.slots:
		var reserves := {}
		for choice in slot.choices:
			for profile in choice.profiles:
				var template: Dictionary = construction.get(profile,{}).get("value",{})
				var item: Dictionary = equipment.get(layout+"-"+profile,{}).get("value",{})
				if template.get("type") not in ["weapon","armor"] or item.get("kind") != "item" or not item.get("powers",[]).is_empty() or item.get("hand_role") == "bow":
					return _reference_issue(row,"slots",profile,"Required ordinary outfit item or layout mapping absent.")
				for forms in row.value.bodies.values():
					if forms.male not in template.bodies or forms.female not in template.bodies: return _reference_issue(row,"bodies",profile,"Outfit template cannot fit a declared body.")
				if slot.id == "left-hand" and item.hand_role == "two-handed": continue
				var found := false
				for placement in item.placements:
					if placement.slot != slot.id: continue
					found = true
					for part in placement.reserves:
						if occupied.has(part): return _reference_issue(row,"slots",profile,"Outfit slot reservations conflict.")
						reserves[part] = true
				if not found: return _reference_issue(row,"slots",profile,"Template cannot occupy this outfit slot.")
		occupied.merge(reserves)
	return {}

## Attribute a broken link to the contributing field. A later cosmetic or
## health patch on the same record must not become the recovery target.
static func _reference_issue(row: Dictionary, field: String, target: String, reason: String) -> Dictionary:
	var source: Dictionary = row.get("fields",{}).get(field,{})
	var identity: Dictionary = row.get("identity",{})
	var token: String = source.get("token","")
	return {"source":identity.get("record",DOMAIN),"referring":identity,"target":target,"reason":reason,
		"provider":source,"token":token,"omittable":not token.is_empty() and not str(source.get("provider","")).begins_with("@shipped/")}

static func _flight_mismatch(body: Dictionary, motion: Dictionary) -> bool:
	if body.get("locomotion") == "swimming" or motion.get("mode") == "aquatic" or body.get("water") == "required":
		return body.get("locomotion") != "swimming" or motion.get("mode") != "aquatic" or body.get("water") != "required"
	var flying: bool = body.get("locomotion") == "flying"
	var air: bool = motion.get("mode") == "air"
	return flying != air or (flying and (body.get("water") != "dry" or not motion.has("flight")))

static func population_archetype_reason(resources: Dictionary, id: String) -> String:
	var records: Dictionary = resources.get(DOMAIN+":catalog",{}).get("records",{})
	var a: Dictionary = records.get(id,{}).get("value",{})
	var body: Dictionary = records.get(a.get("body",""),{}).get("value",{})
	var loadout: Dictionary = records.get(a.get("loadout",""),{}).get("value",{})
	if a.get("kind") != "archetype" or body.get("locomotion") not in ["ground","flying","swimming"] or body.get("water") != ("required" if body.locomotion == "swimming" else "dry") or a.get("reaction") != "hostile": return "Population candidate requires supported ordinary hostile locomotion."
	if a.get("spells") != {"mode":"explicit","entries":[],"tiers":[]} and a.get("spellcasting","none") == "none": return "Assigned population spells require qualified autonomous spellcasting."
	var movement: Dictionary = resources.get("npc.movement:profiles",{}).get("records",{}).get(a.get("movement","stock"),{}).get("value",{})
	var expected_mode: String = "air" if body.locomotion == "flying" else "aquatic" if body.locomotion == "swimming" else "ground"
	if movement.get("mode") != expected_mode or (expected_mode == "air" and not movement.has("flight")): return "Population locomotion and qualified movement policy must agree."
	var model: Dictionary = resources.get("combat.physical:profiles",{}).get("records",{}).get(a.get("physical",""),{}).get("value",{})
	var corpse: Dictionary = resources.get("combat.corpses:profiles",{}).get("records",{}).get(a.get("corpse",""),{}).get("value",{})
	if not preload("res://scripts/data/condition_contact_capabilities.gd").physical_model(resources,model) or corpse.get("interaction") != "ordinary" or corpse.get("work") != [] or a.get("visual","none") == "none": return "Population candidate requires qualified physical, art and corpse capability."
	var construction: Dictionary = resources.get("item.construction:profiles",{}).get("records",{})
	var equipment: Dictionary = resources.get("item.equipment:profiles",{}).get("records",{})
	if loadout.get("kind") != "loadout": return "Population candidate loadout unavailable."
	for entry: Dictionary in loadout.entries:
		if entry.mode == "outfit": continue # Complete ordinary closure checked for every variant.
		var template: Dictionary = construction.get(entry.profile,{}).get("value",{})
		if template.is_empty() and not entry.required: continue
		if template.get("kind") != "template" or template.get("type") not in ["weapon","armor","clothing","ammo"]: return "Population candidate requires ordinary ITEM loadout templates."
		if entry.equipped:
			var mapping: Dictionary = equipment.get(loadout.equipment_layout+"-"+entry.profile,{}).get("value",{})
			if mapping.get("kind") != "item" or not mapping.get("powers",[]).is_empty() or (mapping.get("hand_role") == "bow" and a.get("archery","none") == "none"): return "Population candidate requires qualified nonmagical equipment capability."
	if loadout.has("loot"):
		var loot: Dictionary = resources.get("item.loot:catalog",{}).get("records",{})
		var profile: Dictionary = loot.get(loadout.loot.profile,{}).get("value",{})
		if profile.get("kind") != "profile" or profile.get("level_mode") not in ["player","enemy","fixed"]: return "Population candidate requires supported NPC loot context."
		var pools: Array = profile.pools.values()
		for stage: Dictionary in profile.stages: pools.append(stage.pool)
		for pool_id: String in pools:
			var pool: Dictionary = loot.get(pool_id,{}).get("value",{})
			# Loot DATA checks every mapped form for ordinary items of its declared type.
			if pool.get("provider") == "item.magic-v1" or pool.get("provider") in preload("res://scripts/data/loot.gd").PLAYER_POOL_TYPES: continue
			if pool.get("kind") != "pool" or pool.get("provider") != "item.generated-v1": return "Population candidate requires qualified loot providers throughout its closure."
			for template_id: String in pool.candidates:
				if construction.get(template_id,{}).get("value",{}).get("type") not in ["weapon","armor","clothing","ammo"] + preload("res://scripts/data/item_construction.gd").SPECIAL_TYPES: return "Population loot closure requires qualified ITEM templates."
	return ""

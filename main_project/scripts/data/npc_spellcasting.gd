extends RefCounted
## NPC tactics/purpose declarations; MAGIC still owns complete executable spells.
const E = preload("res://scripts/data/enemy_archetypes.gd")
const DOMAIN := "npc.spellcasting"
const VERSION := "npc-spellcasting-v1"
const CATEGORIES := ["bow","ranged","close","self","melee"]
var magic_definitions: RefCounted
var _ticket := -1
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION],"reference_domains":[DOMAIN,E.DOMAIN,"magic.casting","magic.health","magic.timed","magic.counter","magic.attribute","magic.conditions"],"reference_projection":{"magic.casting":"kinds","magic.health":"values","magic.timed":"values","magic.counter":"values","magic.attribute":"values","magic.conditions":"values"}}
func bundled_contributions() -> Array:
	var result := []
	for file in ["spellcasting.json","defense_spellcasting.json","utility_spellcasting.json"]: result.append({"root":"res://content/npc","file":file,"version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/npc/"+file)})
	return result
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "NPC spellcasting uses profiles."
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary:
	var value := previous.merged(fields,true).duplicate(true)
	# A balance mod can adjust one tactical parameter without resetting
	# another package's weights or mode. Uniform is a complete opt-out.
	if fields.get("selection") is Dictionary and previous.get("selection") is Dictionary:
		var patch: Dictionary = fields.selection
		if patch.get("mode") != "uniform":
			value.selection = previous.selection.merged(patch,true).duplicate(true)
	return {"ok":true,"value":value}
func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void: _ticket = ticket
func finish_candidate(_resources: Dictionary, _valid: bool) -> void: _ticket = -1
static func odds(v: Variant) -> bool:
	return E.keys(v,["numerator","denominator"]) and E.N.integer(v.denominator,1,1000000) and E.N.integer(v.numerator,0,v.denominator)
static func selection(v: Variant) -> bool:
	if not v is Dictionary: return false
	if v.get("mode") == "uniform": return E.keys(v,["mode"])
	return (E.keys(v,["mode","emergency_below","critical_below","critical_multiplier","melee_percent","reserve_magicka","near_metres","defense_multiplier"])
		and v.mode in ["enhanced","weighted"]
		and E.N.integer(v.emergency_below,0,100) and E.N.integer(v.critical_below,0,int(v.emergency_below))
		and E.N.integer(v.critical_multiplier,1,100) and E.N.integer(v.melee_percent,0,100)
		and E.N.integer(v.reserve_magicka,0,1000000000) and E.number(v.near_metres,0,256)
		and E.N.integer(v.defense_multiplier,1,100))

func validate_record(_id: String, v: Dictionary) -> String:
	if v.get("schema") != VERSION or not v.get("provenance") is Dictionary or v.provenance.is_empty(): return "NPC spellcasting schema/provenance required."
	if v.get("kind") == "tactics":
		var fields := ["schema","kind","order","opportunity_ns","ranged","close","self","lead","ally_risk","movement","provenance"]
		if v.has("bow"): fields.append("bow")
		if v.has("selection"):
			fields.append("selection")
			if not selection(v.selection): return "Invalid tactical selection mode, thresholds, multipliers, melee chance or reserve."
		# A full v1 replacement without this field retains independent odds.
		# Patching only odds or priority preserves the published membership.
		if v.has("melee_cooldown"):
			fields.append("melee_cooldown")
			if not E.ids(v.melee_cooldown) or not v.melee_cooldown.all(func(category): return category in ["close","self"]):
				return "Melee cooldown requires a unique list of close and/or self categories."
		if not E.keys(v,fields) or not E.ids(v.order) or v.order.is_empty() or not v.order.all(func(c): return c in CATEGORIES) or not E.N.integer(v.opportunity_ns,1000000,1000000000): return "Explicit bounded tactical order/opportunity required."
		if "bow" in v.order and (not E.keys(v.get("bow"),["minimum","maximum","yaw","odds"]) or not E.number(v.bow.minimum,0,128) or not E.number(v.bow.maximum,v.bow.minimum+0.001,256) or not E.number(v.bow.yaw,0.01,180) or not odds(v.bow.odds)): return "Bounded bow geometry and exact opportunity odds required."
		if not E.keys(v.ranged,["minimum","maximum","yaw","odds"]) or not E.number(v.ranged.minimum,0,128) or not E.number(v.ranged.maximum,v.ranged.minimum+0.001,256) or not E.number(v.ranged.yaw,0.01,180) or not odds(v.ranged.odds): return "Bounded ranged distance/facing/exact odds required."
		if not E.keys(v.close,["yaw","odds"]) or not E.number(v.close.yaw,0.01,180) or not odds(v.close.odds) or not E.keys(v["self"],["odds"]) or not odds(v["self"].odds): return "Explicit close/self opportunity odds required."
		if not E.keys(v.lead,["enabled","seconds","distance","speed"]) or not v.lead.enabled is bool or not E.number(v.lead.seconds,0,5) or not E.number(v.lead.distance,0,32) or not E.number(v.lead.speed,0,64): return "Bounded accepted-observation lead required."
		if v.ally_risk not in ["visible-blocker","ignore"] or not E.keys(v.movement,["mode","multiplier"]) or v.movement.mode not in ["free","stop","slow"] or not E.number(v.movement.multiplier,0,1): return "Explicit ally risk/casting movement policy required."
	elif v.get("kind") == "spell":
		var fields := ["schema","kind","purpose","provenance"]
		if v.has("weight"):
			fields.append("weight")
			if not E.N.integer(v.weight,1,1000): return "Spell weight must be an integer from 1 to 1000."
		if v.has("preference"):
			fields.append("preference")
			var allowed := ["immediate"] if v.get("purpose") == "heal-self" else ["approach","near","physical","spell","fire"] if v.get("purpose") == "buff-self" else []
			if v.preference != "none" and v.preference not in allowed: return "Spell preference must match its AI purpose."
		if v.get("purpose") == "heal-self":
			fields.append_array(["below_percent","missing_health"])
			if not E.N.integer(v.get("below_percent"),1,100) or not E.N.integer(v.get("missing_health"),1,1000000000): return "Bounded self-healing usefulness thresholds required."
		if not E.keys(v,fields) or v.purpose not in ["harm","heal-self","buff-self"]: return "Supported explicit health/control/self-buff purpose required."
	else: return "Unknown NPC spellcasting record kind."
	return ""
func validate_references(resources: Dictionary) -> Array:
	var rows: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var archetypes: Dictionary = resources.get(E.DOMAIN+":catalog",{}).get("records",{})
	var costs: Dictionary = resources.get("magic.casting:profiles",{}).get("records",{})
	var models: Dictionary = resources.get("magic.health:profiles",{}).get("records",{})
	var timed_models: Dictionary = resources.get("magic.timed:profiles",{}).get("records",{})
	var counter_models: Dictionary = resources.get("magic.counter:profiles",{}).get("records",{})
	var attribute_models: Dictionary = resources.get("magic.attribute:profiles",{}).get("records",{})
	var condition_models: Dictionary = resources.get("magic.conditions:profiles",{}).get("records",{})
	var issues := []; var checked := {}
	# This adapter has the complete candidate spell projection, including
	# classic mappings and any later overrides in the same publication.
	for id: String in condition_models:
		var contact: Dictionary = condition_models[id].value
		if contact.kind != "contact" or not contact.value.has("paralysis_spell"): continue
		var spell: String = contact.value.paralysis_spell
		var read: Dictionary = magic_definitions.candidate_spell_settings(_ticket,spell) if magic_definitions != null else {"ok":false}
		var valid: bool = read.ok and read.spell.target == "touch" and read.spell.effects.size() == 1
		if valid:
			var timed: Dictionary = timed_models.get(read.spell.effects[0].effect,{}).get("value",{})
			valid = timed.get("kind") == "effect" and timed.value.action == "paralysis"
		if not valid: issues.append({"source":id,"target":spell,"reason":"Physical touch requires one executable paralysis spell."})
	for id: String in archetypes:
		var a: Dictionary = archetypes[id].value
		if a.get("kind") != "archetype" or a.get("spellcasting","none") == "none": continue
		var policy: String = a.spellcasting
		if rows.get(policy,{}).get("value",{}).get("kind") != "tactics": issues.append({"source":id,"target":policy,"reason":"Required NPC casting tactics absent."})
		var spells: Array = a.spells.entries.duplicate()
		for tier: Array in a.spells.tiers: spells.append_array(tier)
		if spells.is_empty() and a.get("archery","none") == "none": issues.append({"source":id,"reason":"Enabled tactics require an assigned spell or physical bow capability."})
		for spell: String in spells:
			if checked.has(spell): continue
			checked[spell] = true
			var purpose: Dictionary = rows.get(spell,{}).get("value",{})
			var read: Dictionary = magic_definitions.candidate_spell_settings(_ticket,spell) if magic_definitions != null else {"ok":false,"reason":"Required MAGIC candidate unavailable."}
			if purpose.get("kind") != "spell" or not read.ok:
				issues.append(E._reference_issue(archetypes[id],"spells",spell,"Required complete AI spell/purpose unavailable: "+str(read.get("reason","purpose missing")))); continue
			var value: Dictionary = read.spell
			var actions: Array = ["heal","regeneration"] if purpose.purpose == "heal-self" else ["fortify","free-action","shield","elemental-resistance","spell-absorption","spell-reflection","spell-resistance","cure-paralysis","light","invisibility","chameleon","shadow","detection","heal-attribute","cure-poison","cure-disease","heal","regeneration"] if purpose.purpose == "buff-self" else ["damage","disintegrate","damage-over-time","paralysis","silence","charm","pacify","transfer","drain-attribute","transfer-attribute","poison","disease"]
			var meaningful := false
			for entry: Dictionary in value.effects:
				if costs.get(entry.effect,{}).get("value",{}).get("kind") != "effect":
					issues.append(E._reference_issue(archetypes[id],"spells",spell,"Assigned spell requires an effect cost for "+entry.effect+"."))
				var model: Dictionary = models.get(entry.effect,{}).get("value",{})
				if model.is_empty(): model = timed_models.get(entry.effect,{}).get("value",{})
				if model.is_empty(): model = counter_models.get(entry.effect,{}).get("value",{})
				if model.is_empty(): model = attribute_models.get(entry.effect,{}).get("value",{})
				if model.is_empty(): model = condition_models.get(entry.effect,{}).get("value",{})
				if model.get("kind") not in ["effect","model"]: issues.append({"source":id,"target":spell,"reason":"AI utility requires qualified executable effect models."})
				elif model.value.action in actions:
					var recovery: bool = model.value.action in ["heal","regeneration"]
					var health: bool = model.value.get("pool","health") == "health"
					if recovery and ((purpose.purpose == "heal-self" and not health) or (purpose.purpose == "buff-self" and health)): continue
					meaningful = true
			if not meaningful or ((value.target == "self") != (purpose.purpose in ["heal-self","buff-self"])):
				var issue := E._reference_issue(rows[spell],"purpose",spell,"Assigned purpose and complete spell delivery/effect family disagree.")
				if not issue.omittable: issue = E._reference_issue(archetypes[id],"spells",spell,issue.reason)
				issues.append(issue)
	return issues

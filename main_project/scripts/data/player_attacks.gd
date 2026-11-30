extends RefCounted
## Typed, locked player admission profiles. No executable package loading.
const DOMAIN := "combat.player-attacks"
const VERSION := "player-attacks-v2"
const E = preload("res://scripts/data/enemy_archetypes.gd")
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"reference_domains":[DOMAIN,"actor.baseline"],"operations":["add","replace","patch"],"required_resources":["profiles"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "profiles" else "Player attacks use profiles."
func bundled_contributions() -> Array:
	return [{"root":"res://content/combat","file":"player_attacks.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/combat/player_attacks.json")}]
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(_id: String, v: Dictionary) -> String:
	if not E.keys(v,["schema","kind","melee_min","bow_min","melee_factor","melee_anchor","bow_factor","bow_anchor","bow_add","divisor","frames","marker","directions","sectors","window","threshold","neutral","activation","preparation_ticks","switch_ticks","fatigue","practice","practice_policy","contact","provenance"]): return "Complete player profile required."
	if v.schema != VERSION or v.kind != "melee" or not v.provenance is Dictionary or v.provenance.is_empty(): return "Versioned melee profile required."
	for key in ["melee_min","bow_min","divisor"]:
		if not E.number(v[key],0.000001,1000000): return "Positive bounded timing operand required."
	for key in ["melee_factor","melee_anchor","bow_factor","bow_anchor","bow_add"]:
		if not E.number(v[key],0,1000000): return "Bounded timing operand required."
	# Bound arithmetic before any runtime conversion. Max source Speed is 1e6.
	if maxf(float(v.melee_factor)*float(v.melee_anchor),float(v.bow_factor)*float(v.bow_anchor)+float(v.bow_add))/float(v.divisor) > 1000000: return "Timing exceeds one million seconds."
	if not E.N.integer(v.frames,2,256) or not E.N.integer(v.marker,1,255): return "Bounded authored frames required."
	if v.marker >= v.frames: return "Marker must precede timeline end."
	if not E.ids(v.directions) or v.directions.is_empty() or v.directions.size() > 64: return "Distinct supported directions required."
	if not v.sectors is Array or v.sectors.size() != 24: return "24 explicit fifteen-degree sectors required."
	for direction in v.sectors:
		if not direction is String or not E.IDs.valid_id(direction): return "Explicit stable direction mappings required."
	if not E.number(v.window,0.01,10) or not E.number(v.threshold,1,4096) or not E.number(v.neutral,0,0.9) or not E.number(v.activation,0.01,1): return "Bounded recognition values required."
	if v.neutral >= v.activation: return "Neutral must be below activation."
	if not v.preparation_ticks is Dictionary or v.preparation_ticks.is_empty() or v.preparation_ticks.size() > 256: return "Explicit bounded ITEM profile preparation map required."
	for key in v.preparation_ticks:
		if not E.IDs.valid_id(key) or not E.N.integer(v.preparation_ticks[key],0,980000): return "Bounded preparation ticks required."
	if not E.N.integer(v.switch_ticks,0,980000): return "Bounded optional switch ticks required."
	if not E.N.integer(v.fatigue,0,1000000000) or not E.N.integer(v.practice,0,1000000): return "Bounded captured obligation policy required."
	var policy: Variant = v.practice_policy
	if not E.keys(policy,["source_skills","critical_skill","target_policy","fatigue_unit","practice_unit","exhaustion_order"]) or not policy.source_skills is Dictionary or policy.source_skills.is_empty() or policy.source_skills.size() > 256 or not E.IDs.valid_id(policy.critical_skill): return "Explicit bounded captured practice routing required."
	if policy.target_policy != "living-combat-actors" or policy.fatigue_unit != "internal-sixty-fourths" or policy.practice_unit != "raw-counter" or policy.exhaustion_order != "strike-practice-then-exhaustion": return "Supported captured settlement policy required."
	for source in policy.source_skills:
		if not E.IDs.valid_id(source) or not E.IDs.valid_id(policy.source_skills[source]): return "Stable source and practice skill identities required."
	if v.get("contact") is Dictionary and v.contact.get("mappings") is Dictionary:
		for source in v.contact.mappings:
			if not v.preparation_ticks.has(source) or not policy.source_skills.has(source): return "Contact mapping must name a supported ITEM attack source."
	return preload("res://scripts/data/player_contact_profile.gd").validate(v.contact,v.directions,int(v.frames),int(v.marker))
func validate_references(resources: Dictionary) -> Array:
	var records: Dictionary = resources.get(DOMAIN+":profiles",{}).get("records",{})
	var issues: Array = []
	if records.get("stock",{}).get("value",{}).get("schema") != VERSION: issues.append({"source":DOMAIN+":profiles#stock","reason":"Required stock player admission profile absent."})
	var skills: Dictionary = resources.get("actor.baseline:policy",{}).get("records",{}).get("player",{}).get("value",{}).get("skills",{})
	for id in records:
		var policy: Variant = records[id].value.get("practice_policy",{})
		if not policy is Dictionary or not policy.get("source_skills") is Dictionary: continue
		for skill in policy.source_skills.values()+[policy.get("critical_skill")]:
			if not skill is String or not skills.has(skill): issues.append({"source":id,"target":str(skill),"reason":"Required captured practice skill absent."})
	return issues

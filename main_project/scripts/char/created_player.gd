extends RefCounted
## CHAR projection of the active, revalidated creator branch. Nothing here
## publishes a class to DATA or keeps rolls, inactive answers or grant receipts.
const VERSION := "ph-created-player-v1"
const CUSTOM := "custom"
const Policy = preload("res://scripts/data/actor_baseline.gd")
const Custom = preload("res://scripts/char/custom_career.gd")
const Preset = preload("res://scripts/char/preset_career.gd")
const TOLERANCE := {"paralysis":1,"magic":2,"poison":4,"fire":8,"frost":16,"shock":32,"disease":64}
const MODIFIERS := ["poison_modifier","fatigue_modifier","reaction_modifier","disease_modifier","magic_modifier","avoid_hit_modifier"]

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_created_player","reason":reason}

static func faction_effects(submission: Dictionary) -> Array:
	var active := []
	for obligation in submission.draft.selections.biography.intent.obligations:
		var effect: Dictionary = obligation.effect
		if effect.type=="faction_reputation":
			active.append({"id":obligation.definition.identity.local,"target":effect.target,"amount":effect.parameters.amount,"policy":obligation.policy})
	return active

static func capture(submission: Dictionary) -> Dictionary:
	var draft: Dictionary = submission.draft
	var s: Dictionary = draft.selections
	var bio: Dictionary = s.biography.intent
	var history: String = draft.validated.biography.provenance.resolved_history
	var skills: Dictionary = draft.validated.skills.provenance.evaluation.final
	var custom := {}
	var career: String
	if s.class_method == "custom":
		custom = s.custom.duplicate(true)
		# Actor-local. Native identity is independent of the discarded draft serial.
		custom.id = CUSTOM
		career = CUSTOM
	else: career = s["class"]
	var origin := {"schema":VERSION,"portrait_set":s.face.set,"modifiers":bio.modifiers_last_assignment,
		"social":bio.social_additions,"factions":bio.faction_additions,"declarations":bio.nonexecuting_declarations,
		"starting_skills":skills.duplicate(true)}
	var choices := {"template":s.biography.template,"answers":[],"outcomes":[],"custom_career":custom,"origin":origin}
	var actor := {"schema":"captured-actor-v1","actor":"player","level":1,"career":career,"choices":choices,
		"identity":{"name":s.name,"race":s.race,"gender":s.gender,"portrait":s.face.id,"reflexes":s.reflexes,"biography":history,"creation_receipt":VERSION},
		"attributes":draft.validated.attributes.provenance.evaluation.final,"skills":skills,
		"policy":{"schema":"captured-progression-policy-v1","mode":submission.start.mode},
		"initialization":{"skills_finalized":true,"grants":"external-owner-pending"}}
	return preload("res://scripts/save/native_context.gd").strings(actor)

static func custom_career(definitions: RefCounted, numeric: Dictionary, value: Dictionary) -> Dictionary:
	var policy: Dictionary = definitions.query("char.career","policy","stock")
	if not policy.ok: return policy
	var checked := Custom.evaluate(value,policy.record.value,CUSTOM)
	if not checked.ok or not checked.errors.is_empty(): return fail("The custom career is no longer valid under the current rules.")
	var multiplier := Preset.custom_multiplier(value,numeric)
	if not multiplier.ok: return multiplier
	var flags := {"resistance":0,"immunity":0,"low_tolerance":0,"critical_weakness":0,"spell_absorption":0}
	for trait_id: String in value.traits:
		var parts := trait_id.split("/")
		if not flags.has(parts[0]): continue
		var bits: Dictionary = {"light":1,"darkness":2,"general":4} if parts[0] == "spell_absorption" else TOLERANCE
		if parts.size() != 2 or not bits.has(parts[1]): return fail("Unsupported custom defense "+trait_id)
		flags[parts[0]] |= bits[parts[1]]
	var numbers := {}
	var skills := []
	for tier in ["primary","major","minor"]:
		numbers[tier] = []
		for key in value.tiers[tier]:
			if key not in Policy.SKILLS: return fail("Unknown custom skill.")
			numbers[tier].append(Policy.SKILLS.find(key))
			skills.append(key)
	# Same Q16 consumer as CLASS*.CFG. Round only at this conversion.
	var ratio: Dictionary = checked.advancement
	var factor: int = (int(ratio.numerator)*65536+int(ratio.denominator)/2)/int(ratio.denominator)
	var data := {"name":value.name,"skills":numbers,"hit_points_per_level":value.hit_points_per_level,"flags":flags,"advancement_fixed_16_16":factor}
	var error := preload("res://scripts/data/progression_policy.gd").career_error(numeric,data)
	if not error.is_empty(): return fail(error)
	var record := {"identity":{"domain":"char.career","path":"player","record":CUSTOM},"winner":policy.record.winner,
		"value":{"kind":"class","data":data,"custom":value,"advancement":ratio}}
	return {"ok":true,"record":record,"hp":value.hit_points_per_level,"multiplier":{"numerator":multiplier.numerator,"denominator":multiplier.denominator},"progression_skills":skills,"tiers":value.tiers.duplicate(true)}

static func valid_origin(record: Dictionary, identity: Dictionary, numeric: Dictionary) -> bool:
	var o: Variant = record.choices.get("origin")
	var id: Dictionary = record.identity
	if not o is Dictionary or o.size() != 7 or o.get("schema") != VERSION or id.creation_receipt != VERSION or not o.get("declarations") is Array: return false
	if record.choices.answers != [] or record.choices.outcomes != [] or (record.career == CUSTOM) == record.choices.custom_career.is_empty(): return false
	var name := preload("res://scripts/ui/character_name.gd").validate(id.name)
	if not name.ok or name.value != id.name: return false
	var set_id: String = identity.mappings.get(id.race+"/"+id.gender,{}).get("portraits","")
	if set_id.is_empty() or not identity.portraits.has(set_id) or o.get("portrait_set") != set_id or not identity.portraits[set_id].any(func(face: Dictionary): return face.id == id.portrait): return false
	for field in ["modifiers","social","factions"]:
		if not o.get(field) is Dictionary: return false
		for key in o[field]:
			if not key is String or key.is_empty() or (field == "modifiers" and key not in MODIFIERS) or not Custom.F.integer(o[field][key],-1000000,1000000): return false
	for d in o.declarations:
		if not d is Dictionary or not d.get("effect") is Dictionary or d.effect.get("type") not in ["classic_ae_declaration","classic_af_declaration"] or d.get("represented_in_candidate") != false: return false
	if not o.get("starting_skills") is Dictionary or o.starting_skills.size() != numeric.skills.size(): return false
	for key in numeric.skills:
		if not Custom.F.integer(o.starting_skills.get(key),int(numeric.skills[key].min),int(numeric.skills[key].max)): return false
		if not record.skills.has(key) or record.skills[key] < o.starting_skills[key]: return false
	return true

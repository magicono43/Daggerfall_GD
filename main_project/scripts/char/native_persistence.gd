extends RefCounted
## CHAR owns durable actor records and their validation/hydration. SAVE receives
## portable records, never permission to write the actor store or replay creation.
const VERSION := "char-native-v4"
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const CareerTraits = preload("res://scripts/char/career_traits.gd")
const Passives = preload("res://scripts/magic/career_passives.gd")
const BASE := ["schema","actor","session","content","career","identity","choices","attributes","skills","base_health","current","breath","progression","obligations","required_sources","revision"]
const OPTIONAL := ["vitals","lethal","activity","combat","stealth_practice_cursor","magic_modifiers","transformation"]
var _owner: WeakRef
var _validating := false
var _validation := {}
var _validation_ticket := {}
var _definitions: RefCounted
var _published := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func busy() -> bool: return _validating
func fail(reason: String, kind := "invalid_character") -> Dictionary: return {"ok":false,"kind":kind,"reason":reason}

func validation_current(operation: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	return _validating and not _validation.is_empty() and operation == _validation and a.definitions == _definitions and a.definitions.content_ticket() == operation.content and core.ticket() == _validation_ticket and operation.session == core.snapshot().session

func _compatibility(records: Dictionary, inputs: Dictionary = {}) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var policies := {}
	for path in ["policy","activity","recovery","death"]:
		var ids := ["player","npc"] if path == "death" else ["player"]
		for id in ids:
			var read: Dictionary = a.definitions.query("actor.baseline",path,id)
			if not read.ok: return read
			policies[path+"/"+id] = Hash.digest_plain(read.record.value)
	var reflexes: Dictionary = a.definitions.query("char.identity","policy","stock")
	if not reflexes.ok: return reflexes
	policies["reflexes"] = Hash.digest_plain(reflexes.record.value.reflexes)
	# Stock cadence is part of the baseline. Pin custom environmental and
	# interval semantics so an override cannot silently shift a pending phase.
	if a._core.get_ref().magic.definitions != null:
		var config: Dictionary = a.definitions.query("magic.definitions","catalog","career-passives")
		if not config.ok: return config
		if not str(config.record.winner.provider).begins_with("@shipped/"):
			policies["career-passives"] = Hash.digest_plain(config.record.value)
	var careers := {}
	for entry: Dictionary in records.values():
		var record: Dictionary = entry.record
		if entry.kind == "player":
			if not record.get("progression") is Dictionary or not a.Progress.valid_mode(record.progression.get("policy")): return fail("Missing captured advancement mode.")
			policies["mode"] = record.progression.policy.mode
			if record.get("choices") is Dictionary and record.choices.has("origin"):
				var policy: Dictionary = a.definitions.query("char.career","policy","stock")
				if not policy.ok or not record.choices.get("custom_career") is Dictionary: return fail("Missing creation rules.")
				policies["creation"] = Hash.digest_plain({"rules":policy.record.value,"mappings":reflexes.record.value.mappings,"portraits":reflexes.record.value.portraits})
				if record.career == a.Created.CUSTOM:
					careers["player/"+record.career] = Hash.digest(record.choices.custom_career)
					continue
		var key: String = entry.kind+"/"+record.career
		if careers.has(key): continue
		var read: Dictionary = a.definitions.query("npc.archetypes","catalog",record.career) if entry.kind == "enemy" else a.definitions.query("actor.inputs","catalog",record.career)
		if not read.ok: return read
		careers[key] = Hash.digest_plain(read.record.value)
		if entry.kind == "enemy" and not inputs.is_empty():
			inputs.archetypes[record.career] = read
	return {"ok":true,"value":{"policies":policies,"careers":careers,"rules":a._core.get_ref().formulas.persistence_compatibility(["char."])}}

func save_revision(scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	var revisions := {}
	for id in a._actors:
		if a._actors[id].record.session == scope: revisions[id] = a._actors[id].record.revision
	return Hash.digest(revisions)

func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if _validating or not core._save_capture or request.get("session") != core.snapshot().session or core.player_actor.is_empty() or not a._actors.has(core.player_actor) or not a._motion_custody.is_empty() or not a._operation.is_empty(): return fail("A settled actual CHAR capture boundary is required.","unsettled_character")
	return capture_records(core.provider,request.session)

## Owner-local detached current snapshot, not an action-history checkpoint.
## Whole-generation coherence and publication
## still belong to SAVE; a local record export is not a native save operation.
func capture_records(owner: Object, scope: String) -> Dictionary:
	var result := _collect(owner,scope)
	if not result.ok: return result
	var checked := save_validate(result.payload)
	return result if checked.ok else checked

func can_collect_for_save() -> bool:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if core.player_actor.is_empty() or not a._actors.has(core.player_actor): return false
	return _pure_derivation(a,core,a._actors[core.player_actor].record)

func collect_for_save(owner: Object, scope: String) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not core._save_capture or not can_collect_for_save(): return fail("A settled native CHAR capture boundary is required.","unsettled_character")
	return _collect(owner,scope)

func _pure_derivation(a: RefCounted, core: RefCounted, player: Dictionary) -> bool:
	# Preserve the original callback count and ordering for custom formulas,
	# live contribution providers, form artwork and replacement owners.
	if not player.get("required_sources") is Dictionary or not player.required_sources.is_empty() or player.has("transformation"): return false
	return (a.get_script() != null and a.get_script().resource_path == "res://scripts/char/actor_state.gd"
		and a.definitions.get_script() != null and a.definitions.get_script().resource_path == "res://scripts/data/definition_registry.gd"
		and core.formulas.get_script() != null and core.formulas.get_script().resource_path == "res://scripts/rule/formula_registry.gd"
		and core.formulas.stock_actor_formulas())

func _collect(owner: Object, scope: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if a.rewards.active() or not a._lockpick_pending.is_empty() or not a.rest.pending.is_empty() or core.rest.pending() or not a.activity.pending.is_empty() or not a.activity.episodes.is_empty() or not a.resource_consequences.capture_ready() or not a._perception_pending.is_empty(): return fail("Finish and acknowledge current activity before saving.","unsettled_character")
	if owner != core.provider or scope != core.snapshot().session or not core.snapshot().ready or core.gates.simulation() or a._vital_busy or _validating or not a._operation.is_empty() or not a._motion_custody.is_empty() or not a._actors.has(core.player_actor): return fail("Current settled gated CHAR owner boundary required.","unsettled_character")
	var records := {}
	for id: String in a._actors:
		var record: Dictionary = a._actors[id].record
		if record.session != scope: return fail("Foreign actor scope cannot enter a native generation.")
		records[id] = {"kind":"enemy" if record.has("enemy") else "player","record":Plain.normalize(Context.rebind(record,record.session,Context.SCOPE,int(record.content),0))}
	var compatibility := _compatibility(records)
	if not compatibility.ok: return compatibility
	var payload := {"schema":VERSION,"player":core.player_actor,"compatibility":compatibility.value,"records":records}
	var player: Dictionary = records[core.player_actor].record
	if not player.get("identity") is Dictionary or not player.identity.get("name") is String: return fail("Missing character name.")
	return {"ok":true,"payload":payload,"labels":{"character_name":player.identity.name}}

func save_validate(payload: Dictionary) -> Dictionary:
	var staged := _stage(payload)
	return {"ok":true} if staged.ok else staged

func _stage(payload: Dictionary, player_only := false) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if payload.get("schema") != VERSION: return fail("Unsupported character/activity save format. Start a new session.","unsupported_character_format")
	if not Thread.is_main_thread() or _validating or not a._operation.is_empty() or a.definitions == null or core == null: return fail("CHAR validation is unavailable or reentrant.","busy")
	if not Plain.plain(payload) or payload.size() != 4 or payload.get("schema") != VERSION or not a.Paths.valid_id(payload.get("player")) or not payload.get("records") is Dictionary or payload.records.is_empty() or payload.records.size() > 4096 or not payload.records.has(payload.player): return fail("Complete bounded char-native-v4 required.")
	for id in payload.records:
		var entry: Variant = payload.records[id]
		if not a.Paths.valid_id(id) or not entry is Dictionary or entry.size() != 2 or entry.get("kind") not in ["player","enemy"] or not entry.get("record") is Dictionary or entry.record.get("actor") != id or entry.record.get("session") != Context.SCOPE or entry.record.get("content") != 0 or not entry.record.get("career") is String: return fail("Invalid native actor identity/context.")
		if (id == payload.player) != (entry.kind == "player"): return fail("Exactly one saved player is required.")
	# The published registry returns detached records. Keep only the inputs
	# for this validation, never an actor's assignment or formula results.
	var inputs := {}
	if (not player_only and a.definitions.get_script() == preload("res://scripts/data/definition_registry.gd")
			and _pure_derivation(a,core,payload.records[payload.player].record)):
		inputs = {"registry":a.definitions,"ticket":a.definitions.content_ticket(),"archetypes":{},"levels":{}}
	var compatible := _compatibility(payload.records,inputs)
	if not compatible.ok: return compatible
	if payload.compatibility != compatible.value: return fail("Required CHAR definitions or rule providers changed; migration is required.","incompatible_character")
	var policy: Dictionary = a.definitions.query("actor.baseline","policy","player")
	if not policy.ok: return policy
	var old_policy: Dictionary = a._policy
	var old_content: int = a._content
	var content: int = a.definitions.content_ticket()
	var scope: String = core.snapshot().session
	_validation_ticket = core.ticket().duplicate(true)
	_definitions = a.definitions
	_validating = true
	a._policy = policy.record
	a._content = content
	var entries := {}
	var failure := {}
	for id: String in payload.records:
		if player_only and id != payload.player: continue
		var entry: Dictionary = payload.records[id]
		var record: Dictionary = Context.rebind(entry.record,Context.SCOPE,scope if not scope.is_empty() else "native-preflight",0,content)
		a._operation = {"session":scope,"actor":id,"serial":0,"content":content,"core_ticket":_validation_ticket.duplicate(true)}
		_validation = a._operation.duplicate(true)
		var checked := _record(record,entry.kind,inputs)
		if not validation_current(_validation): checked = fail("CHAR validation lost its request/content identity.","stale_character")
		if not checked.ok:
			failure = checked
			break
		entries[id] = checked
	a._operation = {}
	a._policy = old_policy
	a._content = old_content
	_validation = {}
	_validation_ticket = {}
	_definitions = null
	_validating = false
	return {"ok":true,"entries":entries,"policy":policy.record,"content":content} if failure.is_empty() else failure

func _record(record: Dictionary, kind: String, inputs: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var enemy: bool = kind == "enemy"
	var expected: Array = BASE.duplicate()
	if enemy: expected.append_array(["base_armor","enemy"])
	for field in OPTIONAL:
		if record.has(field): expected.append(field)
	if record.size() != expected.size() or not record.has_all(expected) or not record.current is Dictionary or record.current.size() != 3 or not record.current.has_all(["health","fatigue","magicka"]) or not a._number(record.revision,1,a.MAXIMUM) or not a._number(record.base_health,1,a.MAXIMUM) or not record.attributes is Dictionary or not record.skills is Dictionary or not record.obligations is Array or not record.obligations.is_empty(): return fail("Unsupported or incomplete authoritative CHAR record.")
	var schema: String = "actor-state-v5" if record.has("combat") else "actor-state-v4" if record.has("lethal") else "actor-state-v3" if record.has("activity") else "actor-state-v2" if record.has("vitals") else "enemy-actor-state-v1" if enemy else a.SCHEMA
	if record.schema != schema: return fail("CHAR schema does not match retained owner state.")
	if record.has("magic_modifiers") and not preload("res://scripts/char/magic_modifiers.gd").valid(record.magic_modifiers): return fail("Invalid applied MAGIC source projection.")
	var sources := []
	var career := {}
	var npc := {}
	if enemy:
		var checked := _enemy(record,inputs)
		if not checked.ok: return checked
		npc = checked
		career = checked.career
	else:
		if not a._restore_headers(record) or not a._identity(record.identity) or not a._choices(record.choices) or not a._permanent(record.attributes,a._policy.value.attributes) or not a._permanent(record.skills,a._policy.value.skills): return fail("Invalid player identity, choices or permanent stats.")
		if record.choices.has("origin"):
			var identity: Dictionary = a.definitions.query("char.identity","policy","stock")
			if not identity.ok or not a.Created.valid_origin(record,identity.record.value,a._policy.value): return fail("Created character identity, career or skill origin is incompatible.")
		elif record.identity.creation_receipt == a.Created.VERSION or not record.choices.custom_career.is_empty(): return fail("Missing created career origin.")
		career = a._career(record.career,record.choices)
		if not career.ok: return career
		if not a._progression(record.progression,record.skills,career) or record.identity.reflexes not in preload("res://scripts/char/reflex_parameters.gd").IDS: return fail("Invalid progression or pending reward.")
		var bindings := _sources(record)
		if not bindings.ok: return bindings
		sources = bindings.bindings
	if not a.forms.valid(record): return fail("Required transformation definitions or artwork unavailable.")
	var resolved: Dictionary = a._resolve(sources,{})
	if not resolved.ok: return resolved
	resolved.sources = preload("res://scripts/char/magic_modifiers.gd").include(record,resolved.sources)
	if (not enemy or not record.required_sources.is_empty()) and a._source_receipts(resolved.sources) != record.required_sources: return fail("Actual required CHAR sources differ from the saved receipts.","missing_character_sources")
	var derived: Dictionary = a._derive(record,resolved.sources,career,false)
	if not derived.ok: return derived
	if not enemy:
		var initial: Dictionary = a._formula("char.initial-health",career.hp)
		if not initial.ok: return initial
		var rules: Dictionary = a._policy.value.progression
		var claimed: int = record.progression.actual_level-1
		var maximum := preload("res://scripts/rule/progression.gd").health(career.hp,int(a._policy.value.attributes.endurance.max),rules.reward)
		var low := preload("res://scripts/rule/actor_formulas.gd").floor_ratio(career.hp,int(rules.reward.hp_divisor))
		var minimum := preload("res://scripts/rule/progression.gd").health(low,int(a._policy.value.attributes.endurance.min),rules.reward)
		# Trusted growth hooks need not be monotone. Validate the configured
		# minimum and actor limit without inventing past Endurance values.
		if derived.formulas.growth.provider != "@builtin":
			minimum = int(rules.reward.hp_min)
			maximum = a.MAXIMUM
		if record.base_health < initial.value+claimed*minimum or record.base_health > initial.value+claimed*maximum: return fail("Invalid claimed health growth.")
	for pool in ["health","fatigue","magicka"]:
		if not a._number(record.current.get(pool),0,derived.limits[pool]): return fail("Saved pools exceed validated owner maxima.")
	if record.has("vitals") and not a.Vital.valid(record): return fail("Invalid retained vital operations.")
	if record.get("vitals",{}).get("receipt_count",0) != 0: return fail("Vital delivery still needs consumer release.")
	if record.has("activity") and (enemy or not a.activity.valid(record)): return fail("Invalid retained activity operations.")
	if a.Activity.unresolved(record) != 0: return fail("Unresolved physical activity needs its required native participant.","unsupported_character_pending")
	if record.has("combat") and (enemy or not a.combat_activity.valid_native(record)): return fail("Invalid or unfinished combat cost/practice retention.")
	if record.has("lethal"):
		if not a.lethal.valid_native(record,"npc" if enemy else "player") or not record.lethal.active.is_empty(): return fail("Invalid or unfinished lethal history.")
		if not record.lethal.events.is_empty(): return fail("Lethal delivery still needs consumer release.")
	if record.current.health == 0 and (not record.has("lethal") or record.lethal.dead.is_empty()): return fail("Dead pools require a retained confirmed-death fact.")
	if not enemy:
		if record.breath.state == "uninitialized":
			if record.breath != {"state":"uninitialized","reserve":null,"policy":"activity-owner-pending"}: return fail("Invalid initial breath record.")
		elif record.breath.state != "owner-pending" or not a._number(record.breath.reserve,0,derived.limits.breath) or not record.breath.policy is Dictionary: return fail("Unsupported breath record.")
	if record.has("stealth_practice_cursor") and (enemy or not a._number(record.stealth_practice_cursor,1,9000000000000001)): return fail("Invalid current Stealth practice cursor.")
	return {"ok":true,"record":record,"derived":derived,"definition":career.record.identity.duplicate(true),"bindings":sources,"kind":kind}

func _sources(record: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if record.required_sources.is_empty(): return {"ok":true,"bindings":[]}
	if record.has("magic_modifiers") and record.required_sources is Dictionary and record.required_sources.keys() == ["magic-timed"]: return {"ok":true,"bindings":[]}
	if core._save_capture or not core.busy():
		return {"ok":true,"bindings":a._bindings.get(record.actor,[])}
	if not core.provider.has_method("native_actor_sources"): return fail("Real native CHAR source providers are required.","missing_character_sources")
	var result: Variant = core.provider.native_actor_sources({"ticket":core.ticket(),"actor":record.actor,"required":record.required_sources.duplicate(true)})
	return result if result is Dictionary and result.get("ok") == true and result.get("bindings") is Array else fail("Required native CHAR source providers are unavailable.","missing_character_sources")

func save_validate_links(payloads: Dictionary) -> Dictionary:
	for entry: Dictionary in payloads.get("base/character",{}).get("records",{}).values():
		if entry.record.has("magic_modifiers") and not payloads.has("base/active-effects"): return fail("Current CHAR modifiers require their actual MAGIC owner state.")
	# A saved exterior and the live dungeon can have different limits. Join
	# only after SAVE has validated all three owner payloads. No live reads.
	var payload: Dictionary = payloads.get("base/character",{})
	if payload.is_empty(): return {"ok":true}
	var record: Dictionary = payload.records[payload.player].record
	var a: RefCounted = _owner.get_ref()
	if record.has("transformation") and int(record.transformation.next_entry)-int(payloads.get("base/time",{}).get("timestamp","0"))>86400000:
		return fail("Transformation cooldown exceeds a day from the saved time.")
	var books := {}
	for claim: Dictionary in record.progression.pending:
		if claim.kind!="oghma": continue
		if not a._core.get_ref().items.persistence.issued(payloads,claim.item,"item"): return fail("Pending reward requires a previously issued book.")
		books[claim.item.number] = true
	if not books.is_empty():
		for item: Dictionary in payloads["base/item"].possessions:
			if item.id.category=="item" and books.has(item.id.number): return fail("Pending reward still owns its book.")
	var custom: Dictionary = record.choices.custom_career
	var flags := {}
	if custom.is_empty():
		var career: Dictionary = a.definitions.query("actor.inputs","catalog",record.career)
		if not career.ok: return career
		flags = career.record.value.data.flags
	var traits := CareerTraits.passives(custom,flags)
	if not traits.light_powered and not traits.darkness_powered: return {"ok":true}
	var clock: Variant = payloads.get("base/time",{}).get("timestamp")
	var area: Dictionary = payloads.get("base/world",{}).get("area",{})
	if not clock is String or not clock.is_valid_int() or area.is_empty(): return fail("Environmental magery requires the saved time and site.")
	var config: Dictionary = a.definitions.query("magic.definitions","catalog","career-passives")
	if not config.ok: return config
	var context: Dictionary = a._core.get_ref().world.saved_exposure(payloads,int(clock))
	if context.is_empty(): return fail("Saved exposure context unavailable.")
	var env := Passives.exposure(int(clock),context.site,{"dawn_hour":context.hours[0],"dusk_hour":context.hours[1]})
	if not env.get("ok",true): return fail("Unresolved custody exposure.")
	var penalty := Passives.magery(traits,env,config.record.value)
	if penalty == 0: return {"ok":true}
	var staged := _stage(payload,true)
	if not staged.ok: return staged
	var d: Dictionary = staged.entries[payload.player].derived
	var capacity := CareerTraits.capacity(d.formulas.magicka.value,d.career.magicka_bonus,penalty)
	if record.current.magicka > capacity: return fail("Saved magicka exceeds the capacity at the saved time and site.")
	return {"ok":true}

func _enemy(record: Dictionary, inputs: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var reuse: bool = (not inputs.is_empty() and inputs.registry == a.definitions
		and inputs.ticket == a.definitions.content_ticket() and inputs.archetypes.has(record.career))
	var read: Dictionary = inputs.archetypes[record.career] if reuse else a.definitions.query("npc.archetypes","catalog",record.career)
	if not read.ok: return read
	var v: Dictionary = read.record.value
	var e: Variant = record.enemy
	if v.kind != "archetype" or not e is Dictionary or e.size() != 5 or not a.Paths.valid_id(e.get("operation")) or not e.get("assignment") is Dictionary or e.assignment.size() != 2 or not a._number(e.assignment.get("level"),1,4096) or not preload("res://scripts/rule/enemy_health.gd").valid_assignment(e.assignment.get("health"),int(e.assignment.get("level",0)),v.health): return fail("Invalid retained NPC assignment.")
	var level: int = e.assignment.level
	var levels: Dictionary = inputs.levels.get_or_add(record.career,{}) if reuse else {}
	if not levels.has(level):
		var expected := {"spells":Plain.normalize(preload("res://scripts/data/enemy_archetypes.gd").spells_at(v,level)),"attributes":{},"skills":{}}
		for id in a.Policy.ATTRIBUTES: expected.attributes[id] = int(v.attributes[id])
		var skill := mini(int(v.setup.skill_cap),int(v.setup.skill_per_level)*level+int(v.setup.skill_offset))
		for id in a.Policy.SKILLS: expected.skills[id] = skill
		if not expected.spells.is_empty():
			for id in ["destruction","restoration","illusion","alteration","thaumaturgy","mysticism"]: expected.skills[id] = int(v.setup.casting_skill)
		levels[level] = expected
	var spells: Array = levels[level].spells
	var attributes: Dictionary = levels[level].attributes
	var skills: Dictionary = levels[level].skills
	if record.base_health != e.assignment.health.total or record.identity != {"name":record.career,"race":"enemy","gender":"none","portrait":"neutral-capsule"} or record.attributes != attributes or record.skills != skills or record.base_armor != v.base_armor or record.progression != {"actual_level":level,"pending":[]} or record.breath != {"reserve":null,"policy":"unavailable"} or record.choices != {"custom_career":{"traits":[]}} or (not record.required_sources.is_empty() and (not record.has("magic_modifiers") or not record.required_sources is Dictionary or record.required_sources.keys() != ["magic-timed"])) or e.body != v.body or e.spells != spells or e.casting_ready != false: return fail("NPC assignment, definition or retained base facts differ.")
	return {"ok":true,"career":{"record":read.record,"hp":int(v.health.get("hp_per_level",0)),"multiplier":{"numerator":0,"denominator":1}},"magicka":0 if spells.is_empty() else int(v.setup.magicka_per_level)*level+int(v.setup.magicka_offset)}

## Join the already validated actor to this authored start and TIME generation.
func progression_links(record: Dictionary, start: Dictionary, clock: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	if record.career != start.career or record.identity.reflexes != start.identity.reflexes: return false
	var policy: Dictionary = a.definitions.query("actor.baseline","policy","player")
	var calendar: Dictionary = a.definitions.query("time.calendar","policy","world")
	if not policy.ok or not calendar.ok: return false
	var career: Dictionary = a.Created.custom_career(a.definitions,policy.record.value,record.choices.custom_career) if start.career == a.Created.CUSTOM else a.definitions.query("actor.inputs","catalog",start.career)
	if not career.ok: return false
	var tiers := {}
	var maximum := {}
	for group in career.record.value.data.skills:
		tiers[group] = []
		for index in career.record.value.data.skills[group]:
			var skill: String = a.Policy.SKILLS[int(index)]
			tiers[group].append(skill)
			maximum[skill] = maxi(int(start.skills[skill]),mini(int(policy.record.value.skills[skill].max),int(policy.record.value.progression.cap)))
	var rules: Dictionary = policy.record.value.progression
	var p: Dictionary = record.progression
	for id in p.get("recent_skills",{}):
		if not start.skills.has(id) or record.skills[id] <= start.skills[id]: return false
	if p.s0 != a.Progress.rank(start.skills,tiers,rules.counts).sum or p.earned_target > a.Progress.candidate(a.Progress.rank(maximum,tiers,rules.counts).sum,p.s0,rules): return false
	var opening := preload("res://scripts/data/calendar_policy.gd").normalized(calendar.record.value)
	var origin: int = preload("res://scripts/time/calendar.gd").encode(opening.opening).timestamp
	if p.activity_baseline != {"provider":"time-session-elapsed-v1","unit":"game-millisecond","instant":0}: return false
	if p.last_advancement.provider != "time-calendar-v1" or p.last_advancement.instant < origin or p.last_advancement.instant > int(clock.get("timestamp","0")): return false
	return p.last_advancement.instant == origin or (p.policy.mode == "vanilla-ranked-v1" and p.last_advancement.instant-origin > int(rules.interval_minutes)*60000)

func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	var identities := []
	for id in payload.get("records",{}): identities.append({"scope":"character","kind":"actor","id":id})
	return {"ok":true,"identities":identities,"references":[],"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":checked.ok,"request":packet,"phases":["hydrate","link"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return fail("Exact active CHAR reconstruction phase required.","stale_character")
	if packet.phase == "hydrate":
		if not _published.is_empty() and _published == packet.ticket: return fail("CHAR was already hydrated for this replacement.","duplicate_character")
		if not a._actors.is_empty() or not a._enemy_candidates.is_empty(): return fail("CHAR hydration requires an empty clean owner scope.")
		var staged := _stage(packet.payload)
		if not staged.ok: return staged.merged({"request":packet})
		if not core.reconstruction.participant_current(self,packet): return fail("CHAR phase retired during required source queries.","stale_character")
		# All records and actual source receipts validated before callback-free publication.
		a._policy = staged.policy
		a._content = staged.content
		for id: String in staged.entries:
			var entry: Dictionary = staged.entries[id]
			a._forget_runtime_actor(id)
			a._actors[id] = {"record":entry.record,"derived":entry.derived,"definition":entry.definition}
			a._bindings[id] = entry.bindings
			if entry.kind == "enemy": a._enemy_candidates[id] = {"entry":a._actors[id]}
		_published = packet.ticket.duplicate(true)
		for id in staged.entries:
			if core.ticket() != packet.ticket: return fail("CHAR scope retired after publication.","stale_character")
			a._sync_vital_hold(id)
		if not core.bind_restored_character(self,packet,packet.payload.player): return fail("CORE rejected the restored player binding.","character_binding_failed")
		return {"ok":true,"request":packet,"identities":save_restore_dependencies({"records":a._actors}).identities}
	if packet.phase == "link" and _published == packet.ticket:
		return {"ok":true,"request":packet,"linked":packet.payload.records.keys().all(func(id): return a._actors.has(id) and a._actors[id].record.session == packet.ticket.scope)}
	return fail("Unsupported or unhydrated CHAR phase.")

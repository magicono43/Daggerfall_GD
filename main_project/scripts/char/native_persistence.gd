extends RefCounted
## CHAR owns durable actor records and their validation/hydration. SAVE receives
## portable records, never permission to write the actor store or replay creation.
const VERSION := "char-native-v3"
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const BASE := ["schema","actor","session","content","career","identity","choices","attributes","skills","base_health","current","breath","progression","obligations","required_sources","revision"]
const OPTIONAL := ["vitals","lethal","activity","combat","perception_practice"]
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

func _compatibility(records: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var policies := {}
	for path in ["policy","activity","recovery","death"]:
		var ids := ["player","npc"] if path == "death" else ["player"]
		for id in ids:
			var read: Dictionary = a.definitions.query("actor.baseline",path,id)
			if not read.ok: return read
			policies[path+"/"+id] = Hash.digest(read.record.value)
	var careers := {}
	for entry: Dictionary in records.values():
		var record: Dictionary = entry.record
		var key: String = entry.kind+"/"+record.career
		if careers.has(key): continue
		var read: Dictionary = a.definitions.query("npc.archetypes","catalog",record.career) if entry.kind == "enemy" else a.definitions.query("actor.inputs","catalog",record.career)
		if not read.ok: return read
		careers[key] = Hash.digest(read.record.value)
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
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not a.activity.pending.is_empty() or not a.activity.episodes.is_empty(): return fail("Finish and acknowledge current activity before saving.","unsettled_character")
	if owner != core.provider or scope != core.snapshot().session or not core.snapshot().ready or core.gates.simulation() or a._vital_busy or _validating or not a._operation.is_empty() or not a._motion_custody.is_empty() or not a._actors.has(core.player_actor): return fail("Current settled gated CHAR owner boundary required.","unsettled_character")
	var records := {}
	for id: String in a._actors:
		var record: Dictionary = a._actors[id].record
		if record.session != scope: return fail("Foreign actor scope cannot enter a native generation.")
		records[id] = {"kind":"enemy" if record.has("enemy") else "player","record":Plain.normalize(Context.rebind(record,record.session,Context.SCOPE,int(record.content),0))}
	var compatibility := _compatibility(records)
	if not compatibility.ok: return compatibility
	var payload := {"schema":VERSION,"player":core.player_actor,"compatibility":compatibility.value,"records":records}
	var checked := save_validate(payload)
	if not checked.ok: return checked
	return {"ok":true,"payload":payload,"labels":{"character_name":records[core.player_actor].record.identity.name}}

func save_validate(payload: Dictionary) -> Dictionary:
	var staged := _stage(payload)
	return {"ok":true} if staged.ok else staged

func _stage(payload: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if payload.get("schema") != VERSION: return fail("Unsupported character/activity save format. Start a new session.","unsupported_character_format")
	if not Thread.is_main_thread() or _validating or not a._operation.is_empty() or a.definitions == null or core == null: return fail("CHAR validation is unavailable or reentrant.","busy")
	if not Plain.plain(payload) or payload.size() != 4 or payload.get("schema") != VERSION or not a.Paths.valid_id(payload.get("player")) or not payload.get("records") is Dictionary or payload.records.is_empty() or payload.records.size() > 4096 or not payload.records.has(payload.player): return fail("Complete bounded char-native-v3 required.")
	for id in payload.records:
		var entry: Variant = payload.records[id]
		if not a.Paths.valid_id(id) or not entry is Dictionary or entry.size() != 2 or entry.get("kind") not in ["player","enemy"] or not entry.get("record") is Dictionary or entry.record.get("actor") != id or entry.record.get("session") != Context.SCOPE or entry.record.get("content") != 0 or not entry.record.get("career") is String: return fail("Invalid native actor identity/context.")
		if (id == payload.player) != (entry.kind == "player"): return fail("Exactly one saved player is required.")
	var compatible := _compatibility(payload.records)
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
		var entry: Dictionary = payload.records[id]
		var record: Dictionary = Context.rebind(entry.record,Context.SCOPE,scope if not scope.is_empty() else "native-preflight",0,content)
		a._operation = {"session":scope,"actor":id,"serial":0,"content":content,"core_ticket":_validation_ticket.duplicate(true)}
		_validation = a._operation.duplicate(true)
		var checked := _record(record,entry.kind)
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

func _record(record: Dictionary, kind: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var enemy: bool = kind == "enemy"
	var expected: Array = BASE.duplicate()
	if enemy: expected.append_array(["base_armor","enemy"])
	for field in OPTIONAL:
		if record.has(field): expected.append(field)
	if record.size() != expected.size() or not record.has_all(expected) or not record.current is Dictionary or record.current.size() != 3 or not record.current.has_all(["health","fatigue","magicka"]) or not a._number(record.revision,1,a.MAXIMUM) or not a._number(record.base_health,1,a.MAXIMUM) or not record.attributes is Dictionary or not record.skills is Dictionary or not record.obligations is Array or not record.obligations.is_empty(): return fail("Unsupported or incomplete authoritative CHAR record.")
	var schema: String = "actor-state-v5" if record.has("combat") else "actor-state-v4" if record.has("lethal") else "actor-state-v3" if record.has("activity") else "actor-state-v2" if record.has("vitals") else "enemy-actor-state-v1" if enemy else a.SCHEMA
	if record.schema != schema: return fail("CHAR schema does not match retained owner state.")
	var sources := []
	var career := {}
	var npc := {}
	if enemy:
		var checked := _enemy(record)
		if not checked.ok: return checked
		npc = checked
		career = checked.career
	else:
		if not a._restore_headers(record) or not a._identity(record.identity) or not a._choices(record.choices) or not a._permanent(record.attributes,a._policy.value.attributes) or not a._permanent(record.skills,a._policy.value.skills): return fail("Invalid player identity, choices or permanent stats.")
		career = a._career(record.career)
		if not career.ok: return career
		if not a._progression(record.progression,record.skills,career) or not record.progression.pending.is_empty(): return fail("Unsupported progression/pending state.")
		var bindings := _sources(record)
		if not bindings.ok: return bindings
		sources = bindings.bindings
	var resolved: Dictionary = a._resolve(sources,{})
	if not resolved.ok: return resolved
	if not enemy and a._source_receipts(resolved.sources) != record.required_sources: return fail("Actual required CHAR sources differ from the saved receipts.","missing_character_sources")
	var derived: Dictionary = a._derive(record,resolved.sources,career)
	if not derived.ok: return derived
	if enemy: derived.limits.magicka = npc.magicka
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
	if record.has("perception_practice") and not _practice(record): return fail("Invalid retained perception practice.")
	return {"ok":true,"record":record,"derived":derived,"definition":career.record.identity.duplicate(true),"bindings":sources,"kind":kind}

func _sources(record: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if record.required_sources.is_empty(): return {"ok":true,"bindings":[]}
	if core._save_capture or not core.busy():
		return {"ok":true,"bindings":a._bindings.get(record.actor,[])}
	if not core.provider.has_method("native_actor_sources"): return fail("Real native CHAR source providers are required.","missing_character_sources")
	var result: Variant = core.provider.native_actor_sources({"ticket":core.ticket(),"actor":record.actor,"required":record.required_sources.duplicate(true)})
	return result if result is Dictionary and result.get("ok") == true and result.get("bindings") is Array else fail("Required native CHAR source providers are unavailable.","missing_character_sources")

func _enemy(record: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var read: Dictionary = a.definitions.query("npc.archetypes","catalog",record.career)
	if not read.ok: return read
	var v: Dictionary = read.record.value
	var e: Variant = record.enemy
	if v.kind != "archetype" or not e is Dictionary or e.size() != 5 or not a.Paths.valid_id(e.get("operation")) or not e.get("assignment") is Dictionary or e.assignment.size() != 2 or not a._number(e.assignment.get("level"),1,4096) or not preload("res://scripts/rule/enemy_health.gd").valid_state(e.assignment.get("health")) or not e.assignment.health.settled: return fail("Invalid retained NPC assignment.")
	var level: int = e.assignment.level
	var profile: Dictionary = Plain.normalize(v.health.duplicate(true))
	if profile.mode == "class": profile.level = level
	var spells: Array = Plain.normalize(preload("res://scripts/data/enemy_archetypes.gd").spells_at(v,level))
	var attributes := {}; var skills := {}
	for id in a.Policy.ATTRIBUTES: attributes[id] = int(v.attributes[id])
	for id in a.Policy.SKILLS: skills[id] = mini(int(v.setup.skill_cap),int(v.setup.skill_per_level)*level+int(v.setup.skill_offset))
	if not spells.is_empty():
		for id in ["destruction","restoration","illusion","alteration","thaumaturgy","mysticism"]: skills[id] = int(v.setup.casting_skill)
	if e.assignment.health.profile != profile or record.base_health != e.assignment.health.total or record.identity != {"name":record.career,"race":"enemy","gender":"none","portrait":"neutral-capsule"} or record.attributes != attributes or record.skills != skills or record.base_armor != v.base_armor or record.progression != {"actual_level":level,"pending":[]} or record.breath != {"reserve":null,"policy":"unavailable"} or record.choices != {"custom_career":{"traits":[]}} or record.required_sources != [] or e.body != v.body or e.spells != spells or e.casting_ready != false: return fail("NPC assignment, definition or retained base facts differ.")
	return {"ok":true,"career":{"record":read.record,"hp":int(v.health.get("hp_per_level",0)),"multiplier":{"numerator":0,"denominator":1}},"magicka":0 if spells.is_empty() else int(v.setup.magicka_per_level)*level+int(v.setup.magicka_offset)}

func _practice(record: Dictionary) -> bool:
	var a: RefCounted = _owner.get_ref()
	if not record.perception_practice is Dictionary or record.perception_practice.size() > 4096: return false
	for key in record.perception_practice:
		var entry: Variant = record.perception_practice[key]
		if not key is String or not key.is_valid_int() or not entry is Dictionary or entry.size() != 2 or not entry.get("request") is Dictionary or not entry.get("result") is Dictionary: return false
		var r: Dictionary = entry.request; var out: Dictionary = entry.result
		if r.size() != 5 or r.get("source") != "npc-stealth-roll-v1" or r.get("session") != record.session or r.get("actor") != record.actor or str(r.get("minute")) != key or not a._number(r.get("minute"),0,9000000000000000) or not a._number(r.get("amount"),0,1000000000) or out.size() != 5 or out.get("ok") != true or out.get("session") != record.session or out.get("actor") != record.actor or out.get("minute") != r.minute or not out.get("award") is Dictionary: return false
		var award: Dictionary = out.award
		if award.size() != 6 or award.get("ok") != true or not a._number(award.get("before")) or not a._number(award.get("after")) or not a._number(award.get("applied")) or award.get("requested") != r.amount or award.get("after") != award.before+award.applied or award.applied > r.amount or award.get("remainder") != r.amount-award.applied: return false
	return true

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
			a._actors[id] = {"record":entry.record,"derived":entry.derived,"definition":entry.definition}
			a._bindings[id] = entry.bindings
			if entry.kind == "enemy": a._enemy_candidates[id] = {"input":{"operation":entry.record.enemy.operation,"archetype":entry.record.career,"assignment":entry.record.enemy.assignment.duplicate(true),"content":packet.content},"entry":a._actors[id],"committed":true}
		_published = packet.ticket.duplicate(true)
		for id in staged.entries:
			if core.ticket() != packet.ticket: return fail("CHAR scope retired after publication.","stale_character")
			a._sync_vital_hold(id)
		if not core.bind_restored_character(self,packet,packet.payload.player): return fail("CORE rejected the restored player binding.","character_binding_failed")
		return {"ok":true,"request":packet,"identities":save_restore_dependencies(packet.payload).identities}
	if packet.phase == "link" and _published == packet.ticket:
		return {"ok":true,"request":packet,"linked":packet.payload.records.keys().all(func(id): return a._actors.has(id) and a._actors[id].record.session == packet.ticket.scope)}
	return fail("Unsupported or unhydrated CHAR phase.")

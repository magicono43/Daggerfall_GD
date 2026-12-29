extends RefCounted
## Session CHAR authority. All candidates are private until final freshness check.
const Policy = preload("res://scripts/data/actor_baseline.gd")
const Formula = preload("res://scripts/rule/actor_formulas.gd")
const Paths = preload("res://scripts/mod/package_library.gd")
const SCHEMA := "actor-state-v1"
const MAXIMUM := 1000000000
var definitions: RefCounted
var advancement := preload("res://scripts/char/skill_advancement.gd").new(self)
var rewards := preload("res://scripts/char/level_rewards.gd").new(self)
var forms := preload("res://scripts/char/live_form.gd").new(self)
const Progress = preload("res://scripts/rule/progression.gd")
var rest: RefCounted
var resource_consequences: RefCounted
var _core: WeakRef
var magic_modifiers: RefCounted = preload("res://scripts/char/magic_modifiers.gd").new(self)
var _actors: Dictionary = {}
var _runtime_reads := {} # Live read ports only; actor/scope retirement releases.
func runtime_read(scope: String, actor: String) -> RefCounted:
	if get_script().resource_path != "res://scripts/char/actor_state.gd" or not _current_actor(scope,actor): return null
	var c: RefCounted = _core.get_ref()
	if c.actors != self or c.get_script().resource_path != "res://scripts/session/session_lifecycle.gd": return null
	var read: RefCounted = _runtime_reads.get(actor)
	if read != null and read.matches(scope,_actors[actor]): return read
	_forget_runtime_actor(actor)
	read = preload("res://scripts/char/runtime_actor_read.gd").new(self,scope,actor,_actors[actor])
	_runtime_reads[actor] = read
	return read
func _forget_runtime_actor(actor: String) -> void:
	if not _runtime_reads.has(actor): return
	_runtime_reads[actor].retire(); _runtime_reads.erase(actor)
func _retire_runtime_reads() -> void:
	for read: RefCounted in _runtime_reads.values(): read.retire()
	_runtime_reads.clear()
const ENCOUNTER_PREVENTION := "m2-no-effects-prevention-v1"
func qualified_magic_sources(record: Dictionary) -> bool:
	if record.required_sources.is_empty(): return not record.has("magic_modifiers")
	# Values/hashes are checked on typed publication and native linking. Hot
	# consumers need only the actual owner's current scoped source revision.
	if not record.has("magic_modifiers") or not record.required_sources is Dictionary or record.required_sources.keys() != ["magic-timed"]: return false
	return int(record.required_sources["magic-timed"].revision) == int(record.magic_modifiers.revision) and _core.get_ref().timed_effects.numeric_revision(record.session,record.actor) == int(record.magic_modifiers.revision)

## Bounded physical scenarios have an actual checked CHAR prevention directory.
## Missing collaborators never become a permissive default: any required source,
## possession or external claim makes this proof unavailable.
func lethal_sources(context: Dictionary) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	var r: Dictionary = context.get("event",{})
	if core == null or context.get("step") != "catalog" or not core.lethal_resolution_current(r.get("session",""),self) or not _actors.has(r.get("actor")): return fail("Current encounter lethal event required.")
	var record: Dictionary = _actors[r.actor].record
	if record.get("lethal",{}).get("active") != {"caller":r.get("caller"),"operation":r.get("operation")} or record.lethal.events.get(r.get("caller"),{}).get(r.get("operation"),{}).get("request") != r: return fail("Exact retained lethal event required.")
	if not qualified_magic_sources(record) or not record.obligations.is_empty() or not core.items.ordinary_encounter_state(r.session).ok or not core.world.unclaimed_physical_context(r.session).ok: return fail("Required prevention source owner is unavailable for this physical scenario.")
	return {"ok":true,"provider":ENCOUNTER_PREVENTION,"revision":record.revision,"sources":[]}
func physical_prevention_service() -> Dictionary:
	return {"role":"physical-death-directory","owner":"CHAR","lifetime":"session","ready":true,"required":true,"provider":self,"death_prevention":ENCOUNTER_PREVENTION}
func lethal_evaluate(_context: Dictionary) -> Dictionary: return fail("No prevention source was admitted by the bounded encounter directory.")
func lethal_consume(_context: Dictionary) -> Dictionary: return fail("No prevention consumption was admitted.")

## Narrow checked facts for the explicitly no-effects/no-external-obligations
## encounter. Absence is proved from current owner state, not a MAGIC default.
func encounter_capabilities(scope: String, actor: String) -> Dictionary:
	if not _current_actor(scope,actor): return fail("Unknown or retired actor.","stale")
	var record: Dictionary = _actors[actor].record
	if not qualified_magic_sources(record) or not record.get("obligations",[]).is_empty(): return fail("Encounter requires unsupported effect or external owner.")
	var otherwise_ready := _encounter_ready(record)
	return {"ok":true,"living":record.current.health != 0,"voluntary":otherwise_ready and record.current.fatigue != 0,"fatigue_only_disabled":otherwise_ready and record.current.fatigue == 0}

static func _encounter_ready(record: Dictionary) -> bool:
	return record.current.health != 0 and Activity.unresolved(record) == 0 and (not record.has("lethal") or not record.lethal.has("active") or record.lethal.active.is_empty())

## NPC can defer work only for a currently voluntary actor. Missing or
## unsupported state keeps the actor scheduled, just like a failed full read.
## Resolve the live directory entry here instead of recovering a retained port.
func scheduling_voluntary(scope: String, actor: String) -> bool:
	if not _current_actor(scope,actor): return false
	var record: Dictionary = _actors[actor].record
	return qualified_magic_sources(record) and (not record.has("obligations") or record.obligations.is_empty()) and record.current.fatigue != 0 and _encounter_ready(record)

var _bindings: Dictionary = {}
var _operation: Dictionary = {}
var _serial := 0
var _policy: Dictionary = {}
var _content := -1
var _fresh_receipts: Dictionary = {}
var _perception_pending := {} # One unfinished Stealth award, released by NPC acknowledgement.
var _lockpick_pending := {} # Only the current LOC award awaiting consumption.
func lockpick_practice(owner: Object, request: Dictionary, amount: int) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not is_instance_valid(core.placement) or owner != core.placement.assembly.mechanism_owner() or not owner.practice_current(request) or request.get("session") != core.snapshot().session or request.get("actor") != core.player_actor or amount < 0 or amount > 1000000: return fail("Current LOC pick result required.")
	if not _lockpick_pending.is_empty(): return _lockpick_pending.result.duplicate(true) if _lockpick_pending.request == request else fail("Previous lockpick practice still requires delivery.")
	var begun := _begin(request.session,{},request.actor)
	if not begun.ok: return begun
	if _motion_custody.has(request.actor): return _end(fail("Performed MOVE work must settle before lockpicking practice."))
	var record: Dictionary = _actors[request.actor].record
	var award := preload("res://scripts/char/activity_math.gd").practice(record.progression.practice.lockpicking,amount,int(activity._policy.activity.practice_cap))
	if not award.ok: return _end(award)
	var credited := advancement.credit(record,{"lockpicking":award})
	if not credited.ok: return _end(credited)
	record.revision += 1
	_lockpick_pending = {"request":request.duplicate(true),"result":{"ok":true,"amount":amount}}
	return _end(_lockpick_pending.result.duplicate(true))
func release_lockpick_practice(owner: Object, request: Dictionary) -> void:
	var core: RefCounted = _core.get_ref()
	if is_instance_valid(core.placement) and owner == core.placement.assembly.mechanism_owner() and owner.practice_current(request) and _lockpick_pending.get("request") == request: _lockpick_pending.clear()
signal vital_committed(outcome: Dictionary)
signal vital_transition(transition: Dictionary)
var _vital_busy := false
var _protection_request := {}
var _protection_phase := "" # Closed during every foreign eligibility/prevention callback.
var _vital_holds: Dictionary = {}
const Vital = preload("res://scripts/char/vital_records.gd")
const CareerTraits = preload("res://scripts/char/career_traits.gd")
const Activity = preload("res://scripts/char/activity_owner.gd")
var activity: RefCounted
var lethal: RefCounted
signal lethal_committed(outcome: Dictionary)
var _motion_custody: Dictionary = {}
var protection: RefCounted
var _enemy_candidates := {}
var combat_activity: RefCounted
var persistence: RefCounted
var save_characters: RefCounted

func career_passives(scope: String, actor: String) -> Dictionary:
	var record: Dictionary = _actors.get(actor,{}).get("record",{})
	if record.get("session") != scope or record.has("enemy"): return fail("Current player career required.")
	var career := _career(record.career,record.choices)
	if not career.ok: return career
	var facts := CareerTraits.passives(record.choices.custom_career,career.record.value.data.flags)
	for hazard: String in record.get("transformation",{}).get("hazards",[]): facts[hazard] = true
	return {"ok":true,"value":facts}

## Environment is a current input, never a saved modifier or a pool award.
## Called only on session composition, accepted crossing and day/night changes.
func reconcile_magery(owner: Object, scope: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var entry: Dictionary = _actors.get(c.player_actor,{})
	if owner != c.timed_effects.career or entry.get("record",{}).get("session") != scope or scope != owner.scope:
		return fail("Current passive owner and player required.")
	var d: Dictionary = entry.derived
	var maximum := CareerTraits.capacity(d.formulas.magicka.value,d.career.magicka_bonus,owner.penalty)
	if d.limits.magicka == maximum: return {"ok":true}
	var record: Dictionary = entry.record
	if _vital_busy or not _operation.is_empty() or record.revision >= MAXIMUM: return fail("Settle current CHAR work before changing capacity.")
	var events := []
	if record.current.magicka > 0 and maximum == 0 and c.snapshot().ready:
		var before: Dictionary = record.current.duplicate()
		var previous: int = record.get("vitals",{}).get("next_transition",0)
		record.current.magicka = 0
		var result := _record_transitions(record,before,{"kind":"career-magery"})
		if not result.ok:
			record.current.magicka = before.magicka
			return result
		events = _transition_events(record,previous)
	d.limits.magicka = maximum
	record.current.magicka = mini(record.current.magicka,maximum)
	record.revision += 1
	# Use CHAR's ordinary transition identity. Synchronous delivery completes
	# the only magicka consumer, so the notification has no durable lifetime.
	for event: Dictionary in events:
		_vital_busy = true
		vital_transition.emit(event.duplicate(true))
		record.vitals.transitions.erase(event.transition)
		_vital_busy = false
	return {"ok":true}

func physical_projection(scope: String, actor: String) -> Dictionary:
	var vital := vital_projection(scope,actor)
	if not vital.ok: return vital
	var entry: Dictionary = _actors[actor]
	var record: Dictionary = entry.record
	var attributes := {}; var skills := {}; var flags := {}
	for id in entry.derived.attributes: attributes[id] = entry.derived.attributes[id].live
	for id in entry.derived.skills: skills[id] = entry.derived.skills[id].live
	if record.choices.custom_career.is_empty() and not _enemy_candidates.has(actor):
		var career := _career(record.career,record.choices)
		if not career.ok: return career
		flags = career.record.value.data.flags
	var combat := CareerTraits.combat(record.choices.custom_career,flags)
	return {"ok":true,"session":scope,"actor":actor,"content":vital.content,"revision":vital.revision,"current":vital.current,"maximum":vital.maximum,"attributes":attributes,"skills":skills,"strength_damage":entry.derived.formulas.damage.value,"expertise":combat.expertise,"avoid_hit":record.choices.get("origin",{}).get("modifiers",{}).get("avoid_hit_modifier",0),"group_modifiers":combat.group_modifiers,"adrenaline":combat.adrenaline,"race":"" if "weapon" in record.get("transformation",{}).get("suppress",[]) else record.identity.race,"level":record.progression.actual_level}

func combat_continuation_hold(owner: Object, scope: String, actor: String, attack: String, request: Dictionary) -> int:
	if owner != _core.get_ref().physical or not _vital_holds.has(actor): return 0
	if combat_activity.continuation(scope,actor,attack): return _vital_holds[actor]
	if not request.is_empty() and _actors.has(actor) and _actors[actor].record.session == scope:
		var event: Dictionary = _actors[actor].record.get("lethal",{}).get("events",{}).get(request.get("caller"),{}).get(request.get("operation"),{})
		if event.get("request") == request and event.get("phase") not in ["dead","prevented"]: return _vital_holds[actor]
	return 0

func combat_cost(owner: Object, request: Dictionary) -> Dictionary:
	var old: Dictionary = combat_activity.retained(owner,request,false)
	if not old.is_empty(): return old
	var begun := _begin(request.get("session",""),{},request.get("actor",""))
	if not begun.ok: return begun
	return _end(combat_activity.cost(owner,request))
func combat_practice(owner: Object, request: Dictionary) -> Dictionary:
	var old: Dictionary = combat_activity.retained(owner,request,true)
	if not old.is_empty(): return old
	var begun := _begin(request.get("session",""),{},request.get("actor",""))
	if not begun.ok: return begun
	return _end(combat_activity.practice(owner,request))
func combat_finish(owner: Object, scope: String, actor: String, attack: String) -> Dictionary:
	return combat_activity.finish(owner,scope,actor,attack)

## COMBAT reads current actor pacing; no mutable record or resolution authority.
func attack_capabilities(scope: String, actor: String) -> Dictionary:
	var vital := vital_projection(scope,actor)
	if not vital.ok: return vital
	var entry: Dictionary = _actors[actor]
	var speed: Dictionary = entry.derived.attributes.speed
	if not _number(speed.live,0,1000000) or not _number(speed.permanent,1,1000000): return fail("Unsupported attack Speed.")
	return {"ok":true,"living":not vital.zero_health,"speed":int(speed.live),"permanent_speed":int(speed.permanent),"revision":vital.revision}

# Cadence and component gates read different fields of the same published
# reflex table. Keep only that table, never the player's selection or level.
var _reflex_registry: RefCounted
var _reflex_ticket := -1
var _combat_reflexes := {}
func _reflex_parameters(reflex: String) -> Dictionary:
	var stock: bool = definitions.get_script() == preload("res://scripts/data/definition_registry.gd")
	var ticket: int = definitions.content_ticket() if stock else -1
	if ticket < 0 or definitions != _reflex_registry or ticket != _reflex_ticket:
		_reflex_registry = null
		_combat_reflexes = {}
		var read: Dictionary = definitions.query("char.identity","policy","stock")
		if not read.ok: return read
		if ticket < 0: return {"ok":true,"value":read.record.value.reflexes.get(reflex,{})}
		_reflex_registry = definitions
		_reflex_ticket = ticket
		_combat_reflexes = read.record.value.reflexes
	return {"ok":true,"value":_combat_reflexes.get(reflex,{})}

func enemy_cadence_context(scope: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var level := enemy_generation_context(scope,core.player_actor)
	if not level.ok: return level
	var reflex: String = _actors[core.player_actor].record.identity.reflexes
	var policy := _reflex_parameters(reflex)
	if not policy.ok: return policy
	var parameters: Dictionary = policy.value
	if not parameters.has("timer_adjustment"): return fail("Current CHAR reflex definition required.")
	return {"ok":true,"level":level.level,"reflex":reflex,"adjustment":int(parameters.timer_adjustment)}

func combat_reflex(scope: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if scope != core.snapshot().session or not _actors.has(core.player_actor): return fail("Current player reflex identity required.")
	var reflex: String = _actors[core.player_actor].record.identity.reflexes
	var read := _reflex_parameters(reflex)
	if not read.ok: return read
	var percent: Variant = read.value.get("component_percent")
	if not Policy.F.integer(percent,0,100): return fail("Published component reflex chance required.")
	return {"ok":true,"chance":int(percent)}

func perception_capabilities(scope: String, actor: String) -> Dictionary:
	if not _current_actor(scope,actor): return fail("Unknown or retired actor.","stale")
	var entry: Dictionary = _actors[actor]
	if definitions == null or definitions.content_ticket() != entry.record.content: return fail("Current perception definitions required.","stale")
	if not entry.derived.skills.has("stealth"): return fail("Live Stealth unavailable.","unavailable")
	return {"ok":true,"living":entry.record.current.health != 0,"stealth":entry.derived.skills.stealth.live,"revision":entry.record.revision,"content":entry.record.content}

## One synchronous NPC read: the same current perception/definition proof and
## actual progression level, without a second actor/scope traversal.
func movement_capabilities(scope: String, actor: String) -> Dictionary:
	var facts := perception_capabilities(scope,actor)
	if not facts.ok or not facts.living: return facts
	var level: Variant = _actors[actor].record.get("progression",{}).get("actual_level")
	if not _number(level,1,1000000): return fail("Supported actual progression level required.")
	facts.level = int(level)
	facts.speed = _actors[actor].derived.attributes.speed.live
	return facts

func can_converse(scope: String, actor: String) -> bool:
	return _current_actor(scope,actor) and _actors[actor].record.current.health>0

func dialogue_name(scope: String) -> String:
	var actor: String = _core.get_ref().player_actor
	return _actors[actor].record.identity.get("name","") if _current_actor(scope,actor) else ""

func trade_inputs(scope: String, actor: String) -> Dictionary:
	if actor!=_core.get_ref().player_actor or not can_converse(scope,actor): return fail("Current trader required.")
	var derived: Dictionary = _actors[actor].derived
	if not derived.skills.has("mercantile"): return fail("Mercantile unavailable.")
	return {"ok":true,"personality":derived.attributes.personality.live,"skill":derived.skills.mercantile.live}

func talk_inputs(scope: String, skill: String) -> Dictionary:
	var actor: String = _core.get_ref().player_actor
	if skill not in ["","streetwise","etiquette"] or not _current_actor(scope,actor): return fail("Current speaker required.")
	var entry: Dictionary = _actors[actor]
	if entry.record.current.health<=0 or (skill!="" and not entry.derived.skills.has(skill)): return fail("Dialogue skill unavailable.")
	return {"ok":true,"personality":entry.derived.attributes.personality.live,"skill":0 if skill=="" else entry.derived.skills[skill].live}

# CHAR holds only the unacknowledged result of NPC's current option.
var _talk_pending := {}
var _trade_pending := {}

func trade_practice(owner: RefCounted, request: Dictionary, acknowledge := false) -> Dictionary:
	var c: SessionLifecycle = _core.get_ref()
	if owner!=c.world.trade or not owner.practice_current(request) or request.actor!=c.player_actor or request.session!=c.gates.session:
		return fail("Stale exchange.","stale")
	if not _trade_pending.is_empty():
		if _trade_pending.request!=request: return fail("Unsettled exchange.","busy")
		var result: Dictionary = _trade_pending.result.duplicate(true)
		if acknowledge: _trade_pending.clear()
		return result
	if acknowledge or _motion_custody.has(request.actor): return fail("Unavailable exchange.","busy")
	var begun := _begin(request.session,{},request.actor)
	if not begun.ok: return begun
	var record: Dictionary = _actors[request.actor].record
	var prepared: Dictionary = activity.prepare()
	if not prepared.ok: return _end(prepared)
	var award := preload("res://scripts/char/activity_math.gd").practice(record.progression.practice.mercantile,request.amount,int(activity._policy.activity.practice_cap))
	if not award.ok: return _end(award)
	var credited := advancement.credit(record,{"mercantile":award})
	if not credited.ok: return _end(credited)
	if award.applied>0: record.revision += 1
	_trade_pending = {"request":request.duplicate(true),"result":{"ok":true,"award":award}}
	return _end(_trade_pending.result.duplicate(true))

func talk_practice(owner: RefCounted, request: Dictionary, acknowledge := false) -> Dictionary:
	var c: SessionLifecycle = _core.get_ref()
	if owner!=c.conversation or not owner.practice_current(request) or request.actor!=c.player_actor or request.session!=c.gates.session:
		return fail("Stale question.","stale")
	if not _talk_pending.is_empty():
		if _talk_pending.request!=request: return fail("Unsettled question.","busy")
		var result: Dictionary = _talk_pending.result.duplicate(true)
		if acknowledge: _talk_pending.clear()
		return result
	if _motion_custody.has(request.actor): return fail("Finish motion before dialogue practice.","busy")
	if acknowledge or request.skill not in ["etiquette","streetwise"] or not _number(request.amount,1,100): return fail("Invalid dialogue practice.")
	var begun := _begin(request.session,{},request.actor)
	if not begun.ok: return begun
	var record: Dictionary = _actors[request.actor].record
	if record.current.health<=0: return _end(fail("Living player required."))
	var prepared: Dictionary = activity.prepare()
	if not prepared.ok: return _end(prepared)
	var award := preload("res://scripts/char/activity_math.gd").practice(record.progression.practice[request.skill],request.amount,int(activity._policy.activity.practice_cap))
	if not award.ok: return _end(award)
	var credited := advancement.credit(record,{request.skill:award})
	if not credited.ok: return _end(credited)
	record.revision += 1
	_talk_pending = {"request":request.duplicate(),"result":{"ok":true,"award":award}}
	return _end(_talk_pending.result.duplicate(true))

## Read current skill and Personality once, when NPC accepts first detection.
func language_inputs(scope: String, skill: String) -> Dictionary:
	var actor: String = _core.get_ref().player_actor
	if not _current_actor(scope,actor) or skill not in preload("res://scripts/rule/language_pacification.gd").LANGUAGES: return fail("Live language skill required.")
	var entry: Dictionary = _actors[actor]
	if not entry.derived.skills.has(skill) or entry.record.current.health <= 0: return fail("Living player language unavailable.")
	return {"ok":true,"skill":entry.derived.skills[skill].live,"personality":entry.derived.attributes.personality.live}

## NPC owns the encounter lifetime. Stealth also uses the minute cursor.
## Both release the exact CHAR result after the bound consumer acknowledges it.
func perception_practice(owner: RefCounted, request: Dictionary) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or owner != core.sensing or not owner.practice_current(request) or request.get("session") != core.snapshot().session or request.get("actor") != core.player_actor or not _actors.has(core.player_actor): return fail("Current NPC roll required.","stale")
	var begun := _begin(request.session,{},request.actor)
	if not begun.ok: return begun
	return _end(_perception_practice(request))

func _perception_practice(request: Dictionary) -> Dictionary:
	var language: bool = request.get("source") == "npc-language-v1"
	var skill: String = request.get("skill","stealth")
	if language:
		if request.size() != 6 or skill not in preload("res://scripts/rule/language_pacification.gd").LANGUAGES or not _number(request.get("amount"),1,100): return fail("Typed encounter practice required.")
	elif request.size() != 5 or request.get("source") != "npc-stealth-roll-v1" or not _number(request.get("minute"),0,9000000000000000) or not _number(request.get("amount")): return fail("Typed Stealth practice required.")
	if not _perception_pending.is_empty(): return _perception_pending.result.duplicate(true) if _perception_pending.request == request else fail("Previous practice still needs release.","busy")
	var record: Dictionary = _actors[request.actor].record
	if not language and request.minute < record.get("stealth_practice_cursor",0): return fail("Stealth minute already awarded or obsolete.","stale")
	if record.current.health <= 0: return fail("Living actor required.","unavailable")
	var prepared: Dictionary = activity.prepare()
	if not prepared.ok: return prepared
	var award := preload("res://scripts/char/activity_math.gd").practice(record.progression.practice[skill],request.amount,int(activity._policy.activity.practice_cap))
	if not award.ok: return award
	var credited := advancement.credit(record,{skill:award})
	if not credited.ok: return credited
	if not language: record.stealth_practice_cursor = request.minute+1 # Zero means no awarded minute.
	record.revision += 1
	var result := {"ok":true,"session":request.session,"actor":request.actor,"minute":request.get("minute",0),"award":award}
	_perception_pending = {"request":request.duplicate(true),"result":result.duplicate(true)}
	return result

func release_perception_practice(owner: RefCounted, request: Dictionary) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or owner != core.sensing or not owner.practice_current(request) or request.get("session") != core.snapshot().session: return fail("Current NPC practice consumer required.","stale")
	if _perception_pending.is_empty(): return {"ok":true}
	if _perception_pending.request != request: return fail("Changed practice delivery.","identity_conflict")
	_perception_pending.clear()
	return {"ok":true}

## Typed NPC preparation, separate from captured player creation and progression.
## Preparation is private CHAR state. NPC supplies retained RULE results, never
## a forged player creation receipt. Required ITEM work may use the prepared
## actor projection; public availability still belongs to the NPC registry.
func prepare_enemy(owner: RefCounted, scope: String, operation: String, actor: String, archetype: String, assignment: Dictionary) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or owner != core.enemies or not core.enemy_operation_current(scope,operation,actor): return fail("Current NPC construction required.","stale")
	# A checked NPC operation may derive before fresh reveal under the existing
	# exact CORE formula ticket; it does not acquire ready-session mutation rights.
	var baseline: Dictionary = core.ticket() if core.fresh_entry_current(core.provider,core.ticket()) else {}
	var begun := _begin(scope,baseline,actor)
	if not begun.ok: return begun
	var read: Dictionary = definitions.query("npc.archetypes","catalog",archetype)
	if not read.ok: return _end(read)
	var v: Dictionary = read.record.value
	var health: Variant = assignment.get("health")
	if v.kind != "archetype" or not preload("res://scripts/rule/enemy_health.gd").valid_assignment(health,int(assignment.get("level",0)),v.health) or not _number(assignment.get("level"),1,4096): return _end(fail("Settled validated NPC assignment required."))
	var input := {"operation":operation,"archetype":archetype,"assignment":assignment.duplicate(true),"content":_content}
	if _enemy_candidates.has(actor): return _end({"ok":true,"actor":actor,"prepared":true}) if _enemy_candidates[actor].input == input else _end(fail("Changed enemy construction identity.","identity_conflict"))
	if _actors.has(actor): return _end(fail("Actor identity already allocated.","identity_conflict"))
	var record := _enemy_base(scope,operation,actor,archetype,assignment,v)
	var derived := _derive(record,{}, {"record":read.record,"hp":int(v.health.get("hp_per_level",0)),"multiplier":{"numerator":0,"denominator":1}})
	if not derived.ok: return _end(derived)
	for pool in ["health","fatigue","magicka"]: record.current[pool] = derived.limits[pool]
	if not _fresh() or not core.enemy_operation_current(scope,operation,actor): return _end(fail("Retired enemy preparation.","stale"))
	_enemy_candidates[actor] = {"input":input,"entry":{"record":record,"derived":derived,"definition":read.record.identity.duplicate(true)},"committed":false}
	return _end({"ok":true,"actor":actor,"prepared":true})

func _enemy_base(scope: String, operation: String, actor: String, archetype: String, assignment: Dictionary, v: Dictionary) -> Dictionary:
	var health: Dictionary = assignment.health
	var skills := {}
	var attributes := {}
	for id in Policy.ATTRIBUTES: attributes[id] = int(v.attributes[id])
	var spells: Array = preload("res://scripts/data/enemy_archetypes.gd").spells_at(v,int(assignment.level))
	for id in Policy.SKILLS: skills[id] = mini(int(v.setup.skill_cap),int(v.setup.skill_per_level)*int(assignment.level)+int(v.setup.skill_offset))
	if not spells.is_empty():
		for id in ["destruction","restoration","illusion","alteration","thaumaturgy","mysticism"]: skills[id] = int(v.setup.casting_skill)
	var record := {"schema":"enemy-actor-state-v1","actor":actor,"session":scope,"content":_content,"career":archetype,"identity":{"name":archetype,"race":"enemy","gender":"none","portrait":"neutral-capsule"},"choices":{"custom_career":{"traits":[]}},"attributes":attributes,"skills":skills,"base_health":int(health.total),"base_armor":int(v.base_armor),"current":{},"breath":{"reserve":null,"policy":"unavailable"},"progression":{"actual_level":int(assignment.level),"pending":[]},"obligations":[],"required_sources":[],"revision":1,"enemy":{"operation":operation,"assignment":assignment.duplicate(true),"spells":spells,"casting_ready":false,"body":v.body}}
	return record

## Replace innate facts only. Keep outstanding owner links and timed sources,
## including the victim's vital and lethal sequence cursors.
func prepare_form(owner: Object, scope: String, actor: String, id: String, assignment: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner!=c.enemies or not owner._busy or not banish_ready(scope,actor): return fail("Enemy unavailable for transformation.")
	var old: Dictionary = _actors[actor]
	var begun := _begin(scope,{},actor)
	if not begun.ok: return begun
	var read: Dictionary = definitions.query("npc.archetypes","catalog",id)
	if not read.ok: return _end(read)
	var v: Dictionary = read.record.value
	if v.policy!="monster" or not preload("res://scripts/rule/enemy_health.gd").valid_assignment(assignment.health,assignment.level,v.health): return _end(fail("Invalid transformed assignment."))
	var record: Dictionary = old.record.duplicate(true)
	var innate := _enemy_base(scope,record.enemy.operation,actor,id,assignment,v)
	for field in ["career","identity","attributes","skills","base_health","base_armor","progression","enemy"]:
		record[field] = innate[field]
	var sources: Dictionary = old.derived.sources.duplicate(true)
	sources.erase("magic-timed")
	var derived := _derive(record,sources,{"record":read.record,"hp":int(v.health.get("hp_per_level",0)),"multiplier":{"numerator":0,"denominator":1}})
	if not derived.ok: return _end(derived)
	if derived.limits.fatigue==0 or not _fresh() or not is_same(old,_actors.get(actor)): return _end(fail("Unsupported transformed capacity or stale actor."))
	var deficit: int = old.derived.limits.health-record.current.health
	var remaining: int = derived.limits.health-deficit
	# Route the final point through normal lethal prevention and death.
	record.current.health = maxi(1,remaining)
	record.current.fatigue = mini(record.current.fatigue,derived.limits.fatigue)
	record.current.magicka = derived.limits.magicka
	record.revision += 1
	return _end({"ok":true,"entry":{"record":record,"derived":derived,"definition":read.record.identity.duplicate(true)},"deficit":deficit,"lethal":remaining<=0})

func publish_form(owner: Object, actor: String, entry: Dictionary) -> void:
	assert(owner==_core.get_ref().enemies and owner._busy and _enemy_candidates.has(actor))
	_forget_runtime_actor(actor)
	_actors[actor] = entry
	_enemy_candidates[actor].entry = entry

func commit_enemy(owner: RefCounted, scope: String, operation: String, actor: String) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or owner != core.enemies or not core.enemy_operation_current(scope,operation,actor) or not _enemy_candidates.has(actor): return fail("Current prepared NPC required.","stale")
	var candidate: Dictionary = _enemy_candidates[actor]
	if not candidate.has("input"): return {"ok":candidate.entry.record.enemy.operation == operation,"actor":actor,"registered":true}
	if candidate.input.operation != operation or candidate.entry.record.session != scope: return fail("Enemy identity conflict.")
	if not candidate.committed:
		_forget_runtime_actor(actor)
		_actors[actor] = candidate.entry
		_bindings[actor] = []
		candidate.committed = true
	candidate.erase("input"); candidate.erase("committed") # Current entry only; construction processing is delivered.
	return {"ok":true,"actor":actor,"registered":true}

func enemy_equipment_projection(owner: RefCounted, scope: String, actor: String) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or owner != core.items or not _enemy_candidates.has(actor) or not core.enemies.item_actor_current(scope,actor): return fail("Admitted NPC ITEM preparation required.","stale")
	var entry: Dictionary = _enemy_candidates[actor].entry
	return {"ok":true,"session":scope,"actor":actor,"revision":entry.record.revision,"content":entry.record.content,"restrictions":[],"career":entry.record.career,"maximum":entry.derived.limits.duplicate(true),"current":entry.record.current.duplicate(true)}

func enemy_construction_present(scope: String, actor: String) -> bool:
	return _enemy_candidates.has(actor) and _enemy_candidates[actor].entry.record.session == scope

## Capture only the actual progression input needed by fresh NPC construction;
## do not copy player choices, grants, practice or retained outcome histories.
func enemy_generation_context(scope: String, actor: String) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or core.snapshot().session != scope or not _actors.has(actor) or _actors[actor].record.session != scope: return fail("Current progression actor required.","stale")
	var record: Dictionary = _actors[actor].record
	var level: Variant = record.get("progression",{}).get("actual_level")
	if not _number(level,1,1000000): return fail("Supported actual progression level required.")
	return {"ok":true,"actor":actor,"session":scope,"revision":record.revision,"content":record.content,"level":int(level)}

func enemy_properties(scope: String, actor: String) -> Dictionary:
	if not enemy_construction_present(scope,actor): return fail("Enemy actor absent.","stale")
	var record: Dictionary = _enemy_candidates[actor].entry.record
	var body: Dictionary = definitions.query("npc.archetypes","catalog",record.enemy.body)
	if not body.ok: return body
	return {"ok":true,"actor":actor,"session":scope,"content":record.content,"base_armor":record.base_armor,"body":body.record.identity.duplicate(true),"group":body.record.value.group,"language":body.record.value.language,"base_weight_classic":int(body.record.value.base_weight_classic),"combat_mapping_ready":false}

func remove_enemy(owner: RefCounted, scope: String, actor: String) -> bool:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or owner != core.enemies or not _enemy_candidates.has(actor) or _enemy_candidates[actor].entry.record.session != scope: return false
	_forget_runtime_actor(actor)
	magic_modifiers._retire_actor(scope,actor)
	_enemy_candidates.erase(actor)
	_actors.erase(actor)
	_bindings.erase(actor)
	protection.retire(actor)
	activity.retire_actor(actor)
	return true # Removal grants no death, practice, loot or quest outcome.

## Short actor-write custody spanning physical commitment and activity intake.
## MOVE may retain it under a failed delivery; no actor revision may invalidate
## already-performed work. This is runtime coordination, never native SAVE state.
func reserve_motion_activity(owner: RefCounted, capability: Dictionary) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or _vital_busy or not _operation.is_empty() or not core.activity_owner(capability.get("session",""),owner,"ground-motion","motion") or ground_capabilities(capability.get("session",""),capability.get("actor","")) != capability: return fail("Current bound ground capability required.","stale")
	if _motion_custody.has(capability.actor):
		var previous: Dictionary = _motion_custody[capability.actor]
		return {"ok":true,"unchanged":true} if previous.owner.get_ref() == owner and previous.revision == capability.revision and previous.session == capability.session else fail("Actor has unsettled physical work.","busy")
	_motion_custody[capability.actor] = {"owner":weakref(owner),"revision":capability.revision,"session":capability.session}
	return {"ok":true}

func release_motion_activity(owner: RefCounted, scope: String, actor: String) -> bool:
	var custody: Dictionary = _motion_custody.get(actor,{})
	if custody.is_empty() or custody.session != scope or custody.owner.get_ref() != owner: return false
	_motion_custody.erase(actor)
	return true

func advance_motion_activity(owner: RefCounted, scope: String, actor: String) -> Dictionary:
	var custody: Dictionary = _motion_custody.get(actor,{})
	if custody.is_empty() or custody.session != scope or custody.owner.get_ref() != owner or not _actors.has(actor): return fail("Retired performed-work custody.","stale")
	custody.revision = _actors[actor].record.revision
	return {"ok":true,"revision":custody.revision}

## Pure bounded prediction allows batching without delaying exhaustion beyond
## the physical step that first performs its debt. No receipt, RNG or pool write.
func preview_ground_activity(owner: RefCounted, raw: Variant) -> Dictionary:
	if not activity_request_valid(raw) or raw.kind != "segment": return fail("Complete ground segment required.")
	var custody: Dictionary = _motion_custody.get(raw.actor,{})
	if custody.is_empty() or custody.owner.get_ref() != owner or custody.session != raw.session or custody.revision != raw.revision: return fail("Current performed-work custody required.","stale")
	var begun := _begin(raw.session,{},raw.actor)
	if not begun.ok: return begun
	var prepared: Dictionary = activity.prepare()
	return _end(activity.ground_preview(raw) if prepared.ok else prepared)

## Quote uses CHAR's selected jump rate; MOVE must still report the performed
## event through activity_intake. This neither pays nor awards practice.
func quote_jump(owner: RefCounted, capability: Dictionary, traits: Dictionary) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or not core.activity_owner(capability.get("session",""),owner,"ground-motion","motion") or ground_capabilities(capability.get("session",""),capability.get("actor","")) != capability: return fail("Current MOVE jump capability required.")
	for field in ["athleticism","improved_athleticism"]:
		if typeof(traits.get(field)) != TYPE_BOOL: return fail("Checked jump traits required.")
	var begun := _begin(capability.session,{},capability.actor)
	if not begun.ok: return begun
	var prepared: Dictionary = activity.prepare()
	if not prepared.ok: return _end(prepared)
	var quote: Dictionary = activity.rate(int(activity._policy.activity.jump_cost),traits)
	if not quote.ok: return _end(quote)
	return _end({"ok":true,"cost":quote.value,"eligible":capability.voluntary_allowed})
signal activity_committed(outcome: Dictionary)

func activity_receipt(scope: String, actor: String, caller: String, operation: String) -> Dictionary:
	return activity.receipt(scope,actor,caller,operation)

func acknowledge_activity(owners: Dictionary, request: Dictionary, result: Dictionary) -> Dictionary:
	if not activity_request_valid(request): return fail("Typed activity request required.")
	var begun := _begin(request.session,{},request.actor,true)
	if not begun.ok: return begun
	var checked: Dictionary = activity.acknowledge(owners,request,result)
	if _fresh(): _sync_vital_hold(request.actor)
	return _end(checked)

func _init(core: SessionLifecycle) -> void:
	_core = weakref(core)
	rest = preload("res://scripts/char/rest_recovery.gd").new(self)
	resource_consequences = preload("res://scripts/char/resource_consequences.gd").new(self)
	protection = preload("res://scripts/char/equipment_protection.gd").new(self)
	activity = Activity.new(self)
	lethal = preload("res://scripts/char/lethal_events.gd").new(self)
	combat_activity = preload("res://scripts/char/combat_activity.gd").new(self)
	persistence = preload("res://scripts/char/native_persistence.gd").new(self)
	save_characters = preload("res://scripts/char/save_character_identity.gd").new(core)

func fail(reason: String, kind := "invalid_actor") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

func formula_operation_current(operation: Dictionary) -> bool:
	return not _operation.is_empty() and operation == _operation and _fresh()

func _fresh() -> bool:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or definitions == null or definitions.content_ticket() != _content: return false
	var scope := str(_operation.get("session",""))
	return core.actor_formula_valid(scope,self,"char.damage",_operation) or (_operation.get("core_ticket") == {} and core.formula_owner_valid(scope,self,"char.damage"))

func service_binding(scope: String) -> Dictionary:
	var ready := false
	for entry in _actors.values(): ready = ready or entry.record.session == scope
	return {"role":"actor_baseline","owner":"CHAR","lifetime":"session","required":true,"ready":ready,"provider":self,"formula_hooks":Formula.HOOKS+preload("res://scripts/rule/activity_formulas.gd").HOOKS,"random_purposes":["progression"]}

func _begin(scope: String, ticket: Dictionary, actor: Variant, activity_access := false) -> Dictionary:
	if not rest.pending.is_empty(): return fail("Rest hour still needs acknowledgement.","busy")
	if not activity_access and activity.pending.has(actor): return fail("Performed activity still needs acknowledgement.","busy")
	if _vital_busy or not _operation.is_empty(): return fail("Actor operation already active.","busy")
	var core: SessionLifecycle = _core.get_ref()
	if core == null or definitions == null or not Paths.valid_id(actor): return fail("Required CORE/DATA/actor identity absent.")
	var content: int = definitions.content_ticket()
	if content < 0: return fail("Published definitions required.","before_readiness")
	if _content != content:
		var found: Dictionary = definitions.query(Policy.DOMAIN,"policy","player")
		if not found.ok: return found
		_policy = found.record.duplicate(true)
		_content = content
	_serial += 1
	_operation = {"session":scope,"actor":actor,"serial":_serial,"content":content,"core_ticket":ticket.duplicate(true)}
	if not _fresh():
		_operation.clear()
		return fail("Current CORE baseline or ready session required.","stale")
	return {"ok":true}

func _end(result: Dictionary) -> Dictionary:
	_operation.clear()
	return result

func _number(value: Variant, low := 0, high := MAXIMUM) -> bool:
	return Formula.integer(value,low,high)

func _plain(value: Variant, depth := 0) -> bool:
	# CORE's general value boundary permits floats. Owner records additionally
	# require finite metadata and bounded nesting, including opaque obligations.
	if depth > 32: return false
	if value is Dictionary:
		if value.size() > 4096: return false
		for key in value:
			if not key is String or not _plain(value[key],depth+1): return false
		return true
	if value is Array:
		if value.size() > 4096: return false
		for item in value:
			if not _plain(item,depth+1): return false
		return true
	if value is float: return is_finite(value)
	return typeof(value) in [TYPE_NIL,TYPE_BOOL,TYPE_INT,TYPE_STRING]

func _permanent(group: Variant, bounds: Dictionary) -> bool:
	if not group is Dictionary or group.size() != bounds.size(): return false
	for id in bounds:
		if not _number(group.get(id),int(bounds[id].min),int(bounds[id].max)): return false
	return true

func _identity(identity: Variant) -> bool:
	if not identity is Dictionary or identity.size() != 7: return false
	for key in ["name","race","gender","portrait","reflexes","biography","creation_receipt"]:
		if not identity.get(key) is String or identity[key].is_empty(): return false
	return true

func _choices(choices: Variant) -> bool:
	return choices is Dictionary and choices.size() == 4 + int(choices.has("origin")) and choices.get("template") is String and not choices.template.is_empty() and choices.get("answers") is Array and choices.get("outcomes") is Array and choices.get("custom_career") is Dictionary

const Created = preload("res://scripts/char/created_player.gd")

func _career(id: Variant, choices := {}) -> Dictionary:
	if id == Created.CUSTOM:
		if not choices.get("origin") is Dictionary or not choices.get("custom_career") is Dictionary: return fail("Validated actor-local career required.")
		return Created.custom_career(definitions,_policy.value,choices.custom_career)
	if not id is String or not Paths.valid_id(id): return fail("Explicit career definition required.")
	var found: Dictionary = definitions.query("actor.inputs","catalog",id)
	if not found.ok: return found
	var value: Dictionary = found.record.value
	if value.kind != "class": return fail("Only structurally validated playable career subset is supported.","incompatible_definition")
	# This qualifies HP, multiplier and progression skill references only. It does
	# not execute biography, grants, resistances, appearance or other career flags.
	var groups: Dictionary = value.data.skills
	var selected: Array = []
	for group in ["primary","major","minor"]:
		for index in groups[group]:
			if not Policy.F.integer(index,0,34): return fail("Unsupported career skill mapping.")
			var skill: String = Policy.SKILLS[int(index)]
			if skill in selected: return fail("Career progression groups overlap.")
			selected.append(skill)
	var code: int = (int(value.data.flags.ability_spell_points) & 0x1c00) >> 10
	var tiers := {}
	for tier in groups:
		tiers[tier] = []
		for index in groups[tier]: tiers[tier].append(Policy.SKILLS[int(index)])
	var ratio: Dictionary = _policy.value.multipliers[str(code)]
	return {"ok":true,"record":found.record,"hp":int(value.data.hit_points_per_level),"multiplier":{"numerator":int(ratio.numerator),"denominator":int(ratio.denominator)},"progression_skills":selected,"tiers":tiers}

func _skill_sum(skills: Dictionary, career: Dictionary) -> int:
	return Progress.rank(skills,career.tiers,_policy.value.progression.counts).sum

func _clock(clock: Variant) -> bool:
	return clock is Dictionary and _plain(clock) and clock.size() == 3 and clock.get("unit") == "game-millisecond" and clock.get("provider") is String and not clock.provider.is_empty() and _number(clock.get("instant"),0,9000000000000000)

func _progression(p: Variant, skills: Dictionary, career: Dictionary) -> bool:
	if not p is Dictionary or p.size() != (13 if p.has("recent_skills") else 12): return false
	if p.has("recent_skills"):
		if not p.recent_skills is Dictionary or p.recent_skills.is_empty() or p.recent_skills.size() > skills.size(): return false
		for id in p.recent_skills:
			if not skills.has(id) or not p.recent_skills[id] is bool or not p.recent_skills[id]: return false
	for field in ["actual_level","earned_target"]:
		if not _number(p.get(field),1,Progress.MAX_LEVEL): return false
	if p.earned_target < p.actual_level or not _number(p.get("s0"),0,12000000) or not _number(p.get("current_sum"),0,12000000): return false
	if p.current_sum != _skill_sum(skills,career) or p.earned_target < Progress.candidate(p.current_sum,p.s0,_policy.value.progression): return false
	if not activity.prepare().ok: return false
	if not p.get("practice") is Dictionary or p.practice.size() != skills.size(): return false
	for skill in skills:
		if not _number(p.practice.get(skill),0,int(activity._policy.activity.practice_cap)): return false
	if not _clock(p.get("last_advancement")) or not _clock(p.get("activity_baseline")): return false
	if not p.get("training") is Dictionary: return false
	if p.training.get("state") == "never":
		if p.training.size() != 1: return false
	elif p.training.get("state") == "trained":
		if p.training.size() != 2 or not _clock(p.training.get("at")): return false
	else: return false
	if not Progress.valid_mode(p.get("policy")) or p.get("progression_skills") != career.progression_skills: return false
	if not rewards.valid_queue(p): return false
	return rewards.valid_saved(p,career.hp,_policy.value)

func _resolve(bindings: Array, previous: Dictionary) -> Dictionary:
	if bindings.size() > 64: return fail("At most 64 resolved source owners per actor.")
	var sources := {}
	for binding in bindings:
		if not binding is Dictionary or binding.size() != 2 or not Paths.valid_id(binding.get("id")) or sources.has(binding.id) or not is_instance_valid(binding.get("provider")) or not binding.provider.has_method("resolve_actor_contributions"): return fail("Explicit unique required source/provider bindings required.")
		var resolved: Variant = binding.provider.resolve_actor_contributions(_operation.duplicate(true))
		if not _fresh(): return fail("Source callback retired actor context.","stale")
		if not resolved is Dictionary or not _plain(resolved) or typeof(resolved.get("ok")) != TYPE_BOOL or not resolved.ok or resolved.size() != 3 or not _number(resolved.get("revision"),0,MAXIMUM) or not resolved.get("contributions") is Array or resolved.contributions.size() > 256: return fail("Required source is unavailable or malformed.","source_unavailable")
		var old: Dictionary = previous.get(binding.id,{})
		var contributions := {}
		for contribution in resolved.contributions:
			if not contribution is Dictionary or contribution.size() != 4 or not Paths.valid_id(contribution.get("id")) or contributions.has(contribution.id) or not contribution.get("target") is String or contribution.get("kind") not in ["attribute","cap","skill","magicka","health-limiter"] or not _number(contribution.get("value"),-MAXIMUM,MAXIMUM): return fail("Malformed contribution identity/target/value.")
			contributions[contribution.id] = contribution.duplicate(true)
		var ordered_contributions := {}
		var contribution_ids: Array = contributions.keys()
		contribution_ids.sort()
		for id in contribution_ids: ordered_contributions[id] = contributions[id]
		var next := {"revision":resolved.revision,"contributions":ordered_contributions}
		if not old.is_empty() and (next.revision < old.revision or (next.revision == old.revision and next != old)): return fail("Stale source revision or changed same-revision content.","stale")
		sources[binding.id] = next
	var ordered_sources := {}
	var source_ids: Array = sources.keys()
	source_ids.sort()
	for id in source_ids: ordered_sources[id] = sources[id]
	return {"ok":true,"sources":ordered_sources}

func _formula(hook: String, value: int, ratio: Dictionary = {"numerator":1,"denominator":1}) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	var selected: Dictionary = core.formulas.invoke(hook,{"value":value,"numerator":int(ratio.numerator),"denominator":int(ratio.denominator)},core,self,_operation.session,_operation)
	if selected.ok and hook == "char.growth":
		selected.value = Progress.growth_modifier(value,_policy.value.progression.reward,selected)
	return selected

func _source_receipts(sources: Dictionary) -> Dictionary:
	var result := {}
	var names: Array = sources.keys()
	names.sort()
	for source in names:
		var ids: Array = sources[source].contributions.keys()
		ids.sort()
		var canonical: Array = []
		for id in ids:
			var c: Dictionary = sources[source].contributions[id]
			canonical.append([c.id,c.kind,c.target,c.value])
		result[source] = {"revision":sources[source].revision,"sha256":JSON.stringify(canonical).sha256_text()}
	return result

## Narrow pure domain check for prospective/resumable MAGIC attribute sources.
## CHAR owns both live clamping and its coupled internal fatigue-unit maximum.
func timed_attribute_domains(attributes: Dictionary) -> bool:
	if not attributes.has_all(["strength","endurance"]): return false
	for value: Variant in attributes.values():
		if not value is Dictionary or not _number(value.get("raw"),-MAXIMUM,MAXIMUM) or not _number(value.get("cap")): return false
	var strength: int = clampi(int(attributes.strength.raw),0,int(attributes.strength.cap))
	var endurance: int = clampi(int(attributes.endurance.raw),0,int(attributes.endurance.cap))
	return _number((strength+endurance)*64)

func _derive(record: Dictionary, sources: Dictionary, career: Dictionary, live := true) -> Dictionary:
	sources = preload("res://scripts/char/magic_modifiers.gd").include(record,sources)
	var attributes := {}
	var skills := {}
	for id in record.attributes:
		attributes[id] = {"permanent":record.attributes[id],"raw":record.attributes[id],"base_cap":int(_policy.value.attributes[id].cap),"cap":int(_policy.value.attributes[id].cap),"live":0}
	for id in record.skills:
		skills[id] = {"permanent":record.skills[id],"raw":record.skills[id],"live":record.skills[id]}
	if record.has("transformation"):
		for key in record.transformation.attributes: attributes[key].raw += record.transformation.attributes[key]
		for key in record.transformation.skills: skills[key].raw += record.transformation.skills[key]
	var health: int = record.base_health
	var magicka := 0
	# Sorted iteration makes aggregate rejection/order independent of callback order.
	var source_ids: Array = sources.keys()
	source_ids.sort()
	for source in source_ids:
		var ids: Array = sources[source].contributions.keys()
		ids.sort()
		for id in ids:
			var c: Dictionary = sources[source].contributions[id]
			match c.kind:
				"attribute", "cap":
					if not attributes.has(c.target): return fail("Unknown attribute contribution target.")
					attributes[c.target]["raw" if c.kind == "attribute" else "cap"] += c.value
				"skill":
					if not skills.has(c.target): return fail("Unknown skill contribution target.")
					skills[c.target].raw += c.value
				"health-limiter":
					if c.target != "health" or c.value < 1: return fail("Positive health limiter required.")
					health = mini(health,c.value)
				"magicka":
					if c.target != "magicka": return fail("Unknown pool contribution target.")
					magicka += c.value
	# Aggregate sums fit int64 by source/count limits, then fit the consumer domain.
	for a: Dictionary in attributes.values():
		if not _number(a.raw,-MAXIMUM,MAXIMUM) or not _number(a.cap): return fail("Unsupported raw attribute or effective cap.")
		a.live = clampi(a.raw,0,a.cap)
	for s: Dictionary in skills.values():
		if not _number(s.raw,-MAXIMUM,MAXIMUM): return fail("Unsupported signed live skill.")
		s.live = s.raw
	if not _number(magicka,-MAXIMUM,MAXIMUM): return fail("Unsupported magicka sum.")
	var derived := {}
	var contexts := {"damage":attributes.strength.live,"capacity":attributes.strength.live,"magicka":attributes.intelligence.live,"resistance":attributes.willpower.live,"agility":attributes.agility.live,"growth":record.attributes.endurance,"healing":attributes.endurance.live}
	for key in contexts:
		var result := _formula("char."+key,contexts[key],career.multiplier if key == "magicka" else {"numerator":1,"denominator":1})
		if not result.ok: return result
		derived[key] = result
	if derived.capacity.value < 0 or derived.magicka.value < 0: return fail("Negative capacity/base magicka is incompatible.")
	var limits := {"health":health,"fatigue":(int(attributes.strength.live)+int(attributes.endurance.live))*64,"magicka":maxi(0,int(derived.magicka.value)+magicka),"breath":Formula.floor_ratio(attributes.endurance.live,2)}
	if record.has("enemy"):
		var setup: Dictionary = career.record.value.setup
		var base: int = 0 if record.enemy.spells.is_empty() else int(setup.magicka_per_level)*int(record.enemy.assignment.level)+int(setup.magicka_offset)
		limits.magicka = maxi(0,base+magicka)
	for maximum in limits.values():
		if not _number(maximum): return fail("Derived vital maximum exceeds supported domain.")
	# Validate the unrestricted bound first. Native staging can rebind onto a
	# live session and must never borrow the replace target's lighting.
	if live and not record.has("enemy"):
		var passives: RefCounted = _core.get_ref().timed_effects.career
		if passives.scope == record.session:
			limits.magicka = CareerTraits.capacity(derived.magicka.value,magicka,passives.penalty)
	return {"ok":true,"attributes":attributes,"skills":skills,"formulas":derived,"limits":limits,"sources":sources.duplicate(true),"career":{"magicka_bonus":magicka,"identity":career.record.identity.duplicate(true),"winner":career.record.winner.duplicate(true),"hp_per_level":career.hp,"multiplier":career.multiplier.duplicate(true)},"policy":{"identity":_policy.identity.duplicate(true),"winner":_policy.winner.duplicate(true)},"units":{"health":"points","fatigue":"internal-64","magicka":"points","breath":"activity-reserve"}}

func fresh(scope: String, ticket: Dictionary, captured: Dictionary, clock: Dictionary, sources: Array, calendar_ms := -1) -> Dictionary:
	var begun := _begin(scope,ticket,captured.get("actor",""))
	if not begun.ok: return begun
	if ticket.is_empty() or not _plain(captured) or captured.size() != 10 or captured.get("schema") != "captured-actor-v1" or not _number(captured.get("level"),1,1) or not _identity(captured.get("identity")) or not _choices(captured.get("choices")) or not captured.get("initialization") is Dictionary or typeof(captured.initialization.get("skills_finalized")) != TYPE_BOOL or captured.initialization != {"skills_finalized":true,"grants":"external-owner-pending"} or not _clock(clock): return _end(fail("Complete level-1 captured result, finalized initial skills and initialized clock required."))
	if not Progress.valid_mode(captured.get("policy")) or captured.identity.reflexes not in preload("res://scripts/char/reflex_parameters.gd").IDS: return _end(fail("Valid progression mode and reflexes required."))
	if _actors.has(captured.actor):
		var receipt: Dictionary = _fresh_receipts.get(captured.actor,{})
		if receipt.get("captured") == captured and receipt.get("clock") == clock and receipt.get("calendar_ms") == calendar_ms and _bindings[captured.actor] == sources: return _end(receipt.result.duplicate(true))
		return _end(fail("Actor already exists with different construction input."))
	if not _permanent(captured.get("attributes"),_policy.value.attributes) or not _permanent(captured.get("skills"),_policy.value.skills): return _end(fail("Permanent assignment violates required identities/bounds."))
	if captured.choices.has("origin"):
		var identity: Dictionary = definitions.query("char.identity","policy","stock")
		if not identity.ok or not Created.valid_origin(captured,identity.record.value,_policy.value) or captured.choices.origin.starting_skills != captured.skills: return _end(fail("Invalid created character identity or skill origin."))
	elif captured.identity.creation_receipt == Created.VERSION: return _end(fail("Created character needs its validated origin."))
	var career := _career(captured.get("career"),captured.choices)
	if not career.ok: return _end(career)
	var error := preload("res://scripts/data/progression_policy.gd").career_error(_policy.value,career.record.value.data)
	if not error.is_empty(): return _end(fail(error))
	var last := clock.duplicate(true)
	if calendar_ms >= 0: last = {"provider":"time-calendar-v1","unit":"game-millisecond","instant":calendar_ms}
	var sum := _skill_sum(captured.skills,career)
	var practice := {}
	for skill in captured.skills: practice[skill] = 0
	var record := {"schema":SCHEMA,"actor":captured.actor,"session":scope,"content":_content,"career":captured.career,"identity":captured.identity.duplicate(true),"choices":captured.choices.duplicate(true),"attributes":captured.attributes.duplicate(true),"skills":captured.skills.duplicate(true),"base_health":0,"current":{},"breath":{"state":"uninitialized","reserve":null,"policy":"activity-owner-pending"},"progression":{"actual_level":1,"earned_target":1,"s0":sum,"current_sum":sum,"practice":practice,"last_advancement":last,"activity_baseline":clock.duplicate(true),"training":{"state":"never"},"policy":captured.policy.duplicate(true),"pending":[],"draft":{},"progression_skills":career.progression_skills.duplicate()},"obligations":[],"required_sources":[],"revision":1}
	if not _progression(record.progression,record.skills,career): return _end(fail("Complete captured progression policy required."))
	var initial := _formula("char.initial-health",career.hp)
	if not initial.ok: return _end(initial)
	if not _number(initial.value,1,MAXIMUM): return _end(fail("Initial base health must be positive and supported."))
	record.base_health = initial.value
	var resolved := _resolve(sources,{})
	if not resolved.ok: return _end(resolved)
	record.required_sources = _source_receipts(resolved.sources)
	var derived := _derive(record,resolved.sources,career)
	if not derived.ok: return _end(derived)
	for pool in ["health","fatigue","magicka"]: record.current[pool] = derived.limits[pool]
	var published := _publish(record,derived,sources)
	if published.ok and not captured.choices.has("origin"): _fresh_receipts[captured.actor] = {"captured":captured.duplicate(true),"clock":clock.duplicate(true),"calendar_ms":calendar_ms,"result":published.duplicate(true)}
	return published

func _publish(record: Dictionary, derived: Dictionary, sources: Array) -> Dictionary:
	if not _fresh(): return _end(fail("Actor context retired before publication.","stale"))
	_forget_runtime_actor(record.actor)
	_actors[record.actor] = {"record":record,"derived":derived,"definition":_policy.identity.duplicate(true)}
	_bindings[record.actor] = sources.duplicate(true)
	_sync_vital_hold(record.actor)
	if not _fresh(): return _end(fail("Actor scope retired during committed gate notification.","stale"))
	return _end({"ok":true,"actor":record.actor,"revision":record.revision,"baseline_valid":true,"entry_ready":false})

func reconcile(scope: String, ticket: Dictionary, actor: String, revision: int, content: int) -> Dictionary:
	if _enemy_candidates.has(actor): return fail("NPC reconciliation requires its typed construction contract.","unsupported")
	if _motion_custody.has(actor): return fail("Settle performed MOVE activity before changing actor sources.","busy")
	if _vital_busy: return fail("Vital publication in progress.","busy")
	if _actors.has(actor) and not _actors[actor].record.get("lethal",{}).get("active",{}).is_empty(): return fail("Source reconciliation waits for lethal settlement.","busy")
	var begun := _begin(scope,ticket,actor)
	if not begun.ok: return begun
	if not _actors.has(actor) or _actors[actor].record.session != scope or _actors[actor].record.revision != revision or content != _content: return _end(fail("Stale actor/session/content revision.","stale"))
	var previous: Dictionary = _actors[actor]
	var resolved := _resolve(_bindings[actor],previous.derived.sources)
	if not resolved.ok: return _end(resolved)
	resolved.sources = preload("res://scripts/char/magic_modifiers.gd").include(previous.record,resolved.sources)
	if resolved.sources == previous.derived.sources: return _end({"ok":true,"unchanged":true,"revision":revision})
	if revision >= MAXIMUM: return _end(fail("Actor revision space exhausted; no update published.","overflow"))
	var record: Dictionary = previous.record.duplicate(true)
	record.required_sources = _source_receipts(resolved.sources)
	var career := _career(record.career,record.choices)
	if not career.ok: return _end(career)
	var derived := _derive(record,resolved.sources,career)
	if not derived.ok: return _end(derived)
	for pool in record.current: record.current[pool] = mini(record.current[pool],derived.limits[pool])
	if record.breath.reserve != null: record.breath.reserve = mini(record.breath.reserve,derived.limits.breath)
	var transitions := _record_transitions(record,previous.record.current,{"kind":"source-reconciliation","sources":record.required_sources.duplicate(true)})
	if not transitions.ok: return _end(transitions)
	record.revision += 1
	var events := _transition_events(record,previous.record.get("vitals",{}).get("next_transition",0))
	var published := _publish(record,derived,_bindings[actor])
	if published.ok:
		_vital_busy = true
		for event in events: vital_transition.emit(event.duplicate(true))
		_vital_busy = false
	return published

func _restore_headers(record: Dictionary) -> bool:
	if not record.has_all(["schema","actor","session","content","career","identity","choices","attributes","skills","base_health","current","breath","progression","obligations","required_sources","revision"]): return false
	if not record.current is Dictionary or record.current.size() != 3 or not record.current.has_all(["health","fatigue","magicka"]): return false
	for amount: Variant in record.current.values():
		if not _number(amount): return false
	if not record.progression is Dictionary or not record.progression.get("practice") is Dictionary or not _clock(record.progression.get("activity_baseline")): return false
	if not record.breath is Dictionary or record.breath.size() != 3 or not record.breath.has_all(["state","reserve","policy"]) or not record.obligations is Array or not record.required_sources is Dictionary: return false
	if record.has("vitals") and not record.vitals is Dictionary: return false
	if record.has("lethal") and not record.lethal is Dictionary: return false
	if record.has("activity"):
		if not record.has("vitals") or not record.activity is Dictionary: return false
		if record.activity.get("schema") != "activity-state-v1": return false
		for key in ["last_events","swimming_check","breath"]:
			if not record.activity.get(key) is Dictionary: return false
	return true

func reconstruct(scope: String, ticket: Dictionary, input: Dictionary, sources: Array) -> Dictionary:
	if input.has("combat") or input.get("schema") == "actor-state-v5": return fail("Combat cost/practice retention awaits the native SAVE owner contract.","unsupported_combat_restore")
	var begun := _begin(scope,ticket,input.get("actor",""))
	if not begun.ok: return begun
	if not _plain(input) or not _restore_headers(input): return _end(fail("Complete typed authoritative record headers required."))
	# Capture before any external source query can mutate the caller's request.
	input = input.duplicate(true)
	var compatible: bool = (input.size() == 16 and input.get("schema") == SCHEMA) or (input.size() == 17 and input.get("schema") == "actor-state-v2" and Vital.valid(input)) or (input.size() == 18 and input.get("schema") == "actor-state-v3" and Vital.valid(input) and activity.valid(input))
	if input.get("schema") == "actor-state-v4": compatible = input.size() == 17+int(input.has("vitals"))+int(input.has("activity")) and lethal.valid(input) and (not input.has("vitals") or Vital.valid(input)) and (not input.has("activity") or activity.valid(input))
	if not _plain(input) or not compatible or input.get("session") != scope or input.get("content") != _content or not _identity(input.get("identity")) or not _choices(input.get("choices")) or not _number(input.get("revision"),1,MAXIMUM) or not _number(input.get("base_health"),1,MAXIMUM) or not _permanent(input.get("attributes"),_policy.value.attributes) or not _permanent(input.get("skills"),_policy.value.skills): return _end(fail("Complete compatible authoritative record required."))
	if input.has("activity") and Activity.unresolved(input) != 0: return _end(fail("Unresolved activity is runtime work, not a reconstructable actor snapshot.","unsupported_activity_restore"))
	if _actors.has(input.actor) and _actors[input.actor].record.has("lethal") and _actors[input.actor].record.lethal != input.get("lethal"): return _end(fail("Reconstruction cannot erase lethal progress.","busy"))
	if _vital_busy or (_actors.has(input.actor) and _actors[input.actor].record.has("vitals") and _actors[input.actor].record.vitals != input.get("vitals")): return _end(fail("Reconstruction cannot erase retained mutations or replace an active actor.","busy"))
	if _actors.has(input.actor) and _actors[input.actor].record.has("activity") and _actors[input.actor].record.activity != input.get("activity"): return _end(fail("Reconstruction cannot erase activity debt or episodes.","busy"))
	# Quiescent replacement requires a CORE initialization ticket; ready-session
	# callers cannot turn hydration into a gameplay vital mutation API.
	if ticket.is_empty(): return _end(fail("Hydration requires gated CORE initialization."))
	var career := _career(input.get("career"),input.choices)
	if not career.ok: return _end(career)
	if not _progression(input.get("progression"),input.skills,career) or not input.get("obligations") is Array or not input.get("required_sources") is Dictionary: return _end(fail("Missing progression/obligation/source state."))
	var resolved := _resolve(sources,{})
	if not resolved.ok: return _end(resolved)
	if _source_receipts(resolved.sources) != input.required_sources: return _end(fail("Required reconstructed source receipts differ.","source_unavailable"))
	var record := input # Already captured before validation/source callbacks.
	var derived := _derive(record,resolved.sources,career)
	if not derived.ok: return _end(derived)
	if not record.get("current") is Dictionary or record.current.size() != 3: return _end(fail("Saved current vital pools required."))
	for pool in ["health","fatigue","magicka"]:
		if not _number(record.current.get(pool),0,derived.limits[pool]): return _end(fail("Invalid saved current vital; migration required."))
	if not record.get("breath") is Dictionary or record.breath.size() != 3 or not record.breath.has_all(["state","reserve","policy"]): return _end(fail("Explicit breath state/policy required."))
	if record.breath.get("state") == "uninitialized":
		if record.breath.get("reserve") != null or record.breath.get("policy") != "activity-owner-pending": return _end(fail("Invalid uninitialized breath."))
	else:
		# Preserve supported opaque activity record as an unresolved obligation.
		if record.breath.get("state") != "owner-pending" or not _number(record.breath.get("reserve"),0,derived.limits.breath) or not record.breath.get("policy") is Dictionary: return _end(fail("Unsupported breath/activity state; explicit migration required."))
	return _publish(record,derived,sources)

## Narrow selected capacity result; equipment/MAGIC source resolution remains CHAR-owned.
func capacity_projection(scope: String, actor: String) -> Dictionary:
	var view := vital_projection(scope,actor)
	if not view.ok: return view
	var entry: Dictionary = _actors[actor]
	var capacity: Dictionary = entry.derived.formulas.capacity
	if not Formula.integer(capacity.value,0,1000000000000000): return fail("Invalid selected capacity.")
	return {"ok":true,"session":scope,"actor":actor,"revision":view.revision,"content":view.content,"kg":capacity.value,"formula":capacity.duplicate(true)}

## Narrow equipment restriction facts for the actual actor. Appearance and
## unrelated progression/retained outcomes are never equipment admission inputs.
func equipment_projection(scope: String, actor: String) -> Dictionary:
	var view := vital_projection(scope,actor)
	if not view.ok: return view
	var record: Dictionary = _actors[actor].record
	var restrictions: Array = []
	if not record.choices.custom_career.is_empty():
		var custom: Dictionary = record.choices.custom_career
		if not custom.get("traits") is Array: return fail("Required custom career traits unavailable.","incompatible_definition")
		for restriction_id in custom.traits:
			if not restriction_id is String: return fail("Typed career trait required.")
			if restriction_id.begins_with("forbidden_"): restrictions.append(restriction_id)
	else:
		var career := _career(record.career,record.choices)
		if not career.ok: return career
		var decoded: Dictionary = preload("res://scripts/char/preset_career.gd").equipment_restrictions(career.record.value.data.flags)
		if not decoded.ok: return decoded
		restrictions = decoded.restrictions
	return {"ok":true,"session":scope,"actor":actor,"revision":view.revision,"content":view.content,"restrictions":restrictions,"career":record.career}

func _prepare_movement_traits(record: Dictionary) -> Dictionary:
	var athletic := false
	var custom: Dictionary = record.choices.custom_career
	if not custom.is_empty():
		if not custom.get("traits") is Array: return fail("Required custom career traits unavailable.","incompatible_definition")
		athletic = "athleticism" in custom.traits
	else:
		var career := _career(record.career,record.choices)
		if not career.ok: return career
		athletic = (int(career.record.value.data.flags.ability_spell_points)&2) != 0
	return {"ok":true,"athleticism":athletic,"argonian":record.identity.race == "argonian" and "swimming" not in record.get("transformation",{}).get("suppress",[])}

func native_ground_traits(scope: String, actor: String) -> Dictionary:
	var read := runtime_read(scope,actor)
	var view := {}
	if read == null:
		view = vital_projection(scope,actor)
		if not view.ok: return view
	var record: Dictionary = _actors[actor].record
	if not qualified_magic_sources(record): return fail("Qualified effective trait source required.")
	if definitions == null or definitions.content_ticket() != record.content: return fail("Current movement definitions required.","stale")
	# Race and career choices are immutable for a published entry. Custom
	# implementations keep their normal dispatch on every request.
	if definitions.get_script() != preload("res://scripts/data/definition_registry.gd"): read = null
	var facts: Dictionary = read._movement_traits if read != null and read._definitions_id == definitions.get_instance_id() else {}
	if facts.is_empty():
		facts = _prepare_movement_traits(record)
		if not facts.ok: return facts
		if read != null:
			facts.make_read_only()
			read._movement_traits = facts
			read._definitions_id = definitions.get_instance_id()
	return {"ok":true,"revision":view.get("revision",record.revision),"athleticism":facts.athleticism,"improved_athleticism":false,"argonian":facts.argonian}

func projection(scope: String, actor: String) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or core.snapshot().session != scope or not _actors.has(actor) or _actors[actor].record.session != scope: return fail("Unknown or retired actor.","stale")
	var view: Dictionary = _actors[actor].duplicate(true)
	view.ok = true
	view.baseline_valid = true
	view.entry_ready = false
	view.gates = ["creation/grants","TIME","ITEM","MAGIC","activity/breath","progression","SAVE","complete-entry"]
	view.pending_conditions = {"zero_health":view.record.current.health == 0,"zero_fatigue":view.record.current.fatigue == 0,"zero_magicka":view.record.current.magicka == 0,"obligations":not view.record.obligations.is_empty() or not view.record.progression.pending.is_empty() or Activity.unresolved(view.record) > 0}
	return view

## Narrow coherent physics capability snapshot; never copies actor retention.
func ground_capabilities(scope: String, actor: String) -> Dictionary:
	if _enemy_candidates.has(actor): return fail("NPC motor integration belongs to IMP-020 Increment 3.","unsupported")
	# MOVE needs the live gates and cursors, not copies of every vital and unit.
	# Inherited providers still own their projection and its rejection behavior.
	var view: Dictionary
	if get_script().resource_path == "res://scripts/char/actor_state.gd":
		if not _current_actor(scope,actor): return fail("Unknown or retired actor.","stale")
		var record: Dictionary = _actors[actor].record
		view = {"content":record.content,"revision":record.revision,"pending_outcomes":Activity.unresolved(record),
			"zero_health":record.current.health == 0,"zero_fatigue":record.current.fatigue == 0}
	else:
		view = vital_projection(scope,actor)
		if not view.ok: return view
	var entry: Dictionary = _actors[actor]
	var activity: Dictionary = entry.record.get("activity",{})
	return {"ok":true,"session":scope,"actor":actor,"content":view.content,"revision":view.revision,"speed":entry.derived.attributes.speed.live,"running":entry.derived.skills.running.live,"jumping":entry.derived.skills.jumping.live,"swimming":entry.derived.skills.swimming.live,"voluntary_allowed":not view.zero_health and not view.zero_fatigue and view.pending_outcomes == 0 and entry.record.get("lethal",{}).get("active",{}).is_empty(),"activity_game":activity.get("game",entry.record.progression.activity_baseline.instant*1000),"activity_sim":activity.get("simulation",0),"activity_owner":activity.get("interval_owner",""),"activity_pending":self.activity.pending.has(actor)}

## Coherent live RULE-011 inputs. Effective trait/effect owners remain separate.
func climbing_capabilities(scope: String, actor: String) -> Dictionary:
	var view := ground_capabilities(scope,actor)
	if not view.ok: return view
	var entry: Dictionary = _actors[actor]
	return {"ok":true,"revision":view.revision,"climbing":entry.derived.skills.climbing.live,"luck":entry.derived.attributes.luck.live}

func native_climbing_traits(scope: String, actor: String) -> Dictionary:
	var facts := native_ground_traits(scope,actor)
	if not facts.ok: return facts
	return {"ok":true,"revision":facts.revision,"khajiit":_actors[actor].record.identity.race == "khajiit" and "climbing" not in _actors[actor].record.get("transformation",{}).get("suppress",[]),"enhanced":_core.get_ref().timed_effects.traversal_for(actor).climbing,"water_exit":false,"provenance":"Live CHAR race and MAGIC climbing capability"}

func _current_actor(scope: String, actor: String) -> bool:
	var core: SessionLifecycle = _core.get_ref()
	return core != null and core.session_matches(scope) and _actors.has(actor) and _actors[actor].record.session == scope

## Entry may read choices before gameplay starts. Guild review never sees live boosts.
func training_inputs(scope: String,actor: String,skill: String) -> Dictionary:
	var read := standing_inputs(scope,actor,[skill])
	if not read.ok: return read
	return {"ok":true,"level":_actors[actor].record.progression.actual_level,"permanent":read.values[skill]}

func standing_inputs(scope: String, actor: String, skills: Array = []) -> Dictionary:
	if not _current_actor(scope,actor) or actor!=_core.get_ref().player_actor: return {"ok":false}
	var record: Dictionary = _actors[actor].record
	if skills.is_empty(): return {"ok":true,"choices":record.choices.duplicate(true)}
	var values := {}
	for id in skills:
		if not record.skills.has(id) or values.has(id): return {"ok":false}
		values[id] = record.skills[id]
	return {"ok":true,"values":values,"revision":record.revision}

func vital_projection(scope: String, actor: String) -> Dictionary:
	if not _current_actor(scope,actor): return fail("Unknown or retired actor.","stale")
	var entry: Dictionary = _actors[actor]
	return {"ok":true,"actor":actor,"session":scope,"content":entry.record.content,"revision":entry.record.revision,"current":entry.record.current.duplicate(),"maximum":entry.derived.limits.duplicate(),"units":entry.derived.units.duplicate(),"pending_outcomes":Activity.unresolved(entry.record),"zero_health":entry.record.current.health == 0,"zero_fatigue":entry.record.current.fatigue == 0}

## Current caster power/cost inputs, detached without copying processing records.
func attribute_projection(scope: String, actor: String, attribute: String) -> Dictionary:
	if not _current_actor(scope,actor) or not _actors[actor].derived.attributes.has(attribute): return fail("Current actor attribute required.")
	return {"ok":true}.merged(_actors[actor].derived.attributes[attribute].duplicate())
func magic_context(scope: String, actor: String, schools: Array) -> Dictionary:
	var vital := vital_projection(scope,actor)
	if not vital.ok: return vital
	var entry: Dictionary = _actors[actor]; var skills := {}
	for school in schools:
		if not entry.derived.skills.has(school): return fail("Unknown caster school.")
		skills[school] = entry.derived.skills[school].live
	return {"ok":true,"skills":skills,"level":entry.record.progression.actual_level,"revision":vital.revision,"magicka":vital.current.magicka,"living":not vital.zero_health,"template":entry.record.career if _enemy_candidates.has(actor) else ""}

## Narrow live defense projection for the qualified immediate-health profile.
## Required effects, external obligations and unbound biography/custom grants fail.
func magic_defender(scope: String, actor: String, policy: Dictionary) -> Dictionary:
	var proof := encounter_capabilities(scope,actor)
	if not proof.ok: return proof
	var entry: Dictionary = _actors[actor]; var record: Dictionary = entry.record
	var empty := {"resistance":0,"immunity":0,"low_tolerance":0,"critical_weakness":0,"spell_absorption":0}
	var racial: Dictionary = empty; var career: Dictionary
	if _enemy_candidates.has(actor): career = policy.npcs.get(record.career,policy.npc_default).duplicate(true)
	else:
		if not policy.get("races") is Dictionary or not policy.races.has(record.identity.race): return fail("Required current racial defense profile unavailable.")
		if not record.choices.get("outcomes",[]).is_empty(): return fail("Unsupported unresolved biography outcomes.")
		var source := _career(record.career,record.choices)
		if not source.ok: return source
		career = {}
		for key in empty:
			var value: int = int(source.record.value.data.flags[key])
			if value&~(7 if key == "spell_absorption" else 127): return fail("Unknown required career defense flags.")
			career[key] = value
		racial = policy.races[record.identity.race].duplicate(true)
		if record.has("transformation"):
			if "defense" in record.transformation.suppress: racial = empty.duplicate()
			career.immunity = int(career.immunity) | int(record.transformation.immunity)
	return {"ok":true,"revision":record.revision,"willpower":entry.derived.attributes.willpower.live,"level":record.progression.actual_level,"racial":racial,"career":career,"biography":0,"biography_modifiers":record.choices.get("origin",{}).get("modifiers",{}).duplicate(),"provenance":"Current CHAR race, career, biography and Willpower"}

## MAGIC owns the release or deferred use. CHAR publishes validated practice once.
## No separate CHAR receipt survives the synchronous owner handoff.
func magic_practice(owner: Object, request: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner not in [core.casting,core.object_spells] or not owner.practice_current(request): return fail("Exact MAGIC practice request required.")
	if _motion_custody.has(request.actor): return fail("Settle performed movement before awarding spell practice.")
	var begun := _begin(request.session,{},request.actor)
	if not begun.ok: return begun
	var checked: Dictionary = activity.prepare()
	if not checked.ok: return _end(checked)
	var record: Dictionary = _actors[request.actor].record; var awards := {}
	if record.current.health <= 0: return _end(fail("Living caster required."))
	for school in request.awards:
		if not record.progression.practice.has(school) or not Formula.integer(request.awards[school],0,1000000): return _end(fail("Invalid spell practice."))
		var award := preload("res://scripts/char/activity_math.gd").practice(record.progression.practice[school],request.awards[school],int(activity._policy.activity.practice_cap))
		if not award.ok: return _end(award)
		awards[school] = award
	var credited := advancement.credit(record,awards)
	if not credited.ok: return _end(credited)
	record.revision += 1
	return _end({"ok":true,"awards":awards})

func appearance_projection(scope: String, actor: String) -> Dictionary:
	var view := vital_projection(scope,actor)
	if not view.ok: return view
	var identity: Dictionary = _actors[actor].record.identity
	var result := {"ok":true,"session":scope,"actor":actor,"content":view.content,"race":identity.race,"gender":identity.gender,"portrait":identity.portrait}
	var form: Dictionary = _actors[actor].record.get("transformation",{})
	if not form.get("active","").is_empty(): result["form"] = form.art.duplicate(true)
	return result
## Banishment retires a living actor without a lethal event. Performed work must
## already have reached its real settlement/release boundary.
func banish_ready(scope: String, actor: String) -> bool:
	if not _actors.has(actor) or _actors[actor].record.session != scope or _vital_busy or not _operation.is_empty() or _motion_custody.has(actor): return false
	var r: Dictionary = _actors[actor].record
	return r.current.health > 0 and r.get("vitals",{}).get("receipts",{}).is_empty() and r.get("lethal",{}).get("events",{}).is_empty() and not activity.pending.has(actor)
func remove_banished(owner: Object, scope: String, actor: String) -> bool:
	var c: RefCounted = _core.get_ref()
	if owner != c.enemies or not owner._banished.has(actor) or owner._banished[actor].request.session != scope: return false
	if not _actors.has(actor): return true
	if not banish_ready(scope,actor): return false
	magic_modifiers._retire_actor(scope,actor)
	_forget_runtime_actor(actor)
	_enemy_candidates.erase(actor); _actors.erase(actor); _bindings.erase(actor)
	protection.retire(actor); activity.retire_actor(actor)
	return true

## Bounded read-only sheet facts. No practice counters or processing records.
func sheet_projection(scope: String, actor: String) -> Dictionary:
	var view := vital_projection(scope,actor)
	if not view.ok or _enemy_candidates.has(actor): return fail("Current player character required.","stale")
	var entry: Dictionary = _actors[actor]
	var career := _career(entry.record.career,entry.record.choices)
	if not career.ok: return career
	var groups: Dictionary = career.tiers.duplicate(true)
	var custom: Dictionary = entry.record.choices.custom_career
	if custom.has("tiers"):
		for group in ["primary","major","minor"]:
			if custom.tiers.has(group): groups[group] = custom.tiers[group].duplicate()
	var attributes := {}; var skills := {}
	for pair in [["attributes",attributes],["skills",skills]]:
		for id in entry.derived[pair[0]]:
			var stat: Dictionary = entry.derived[pair[0]][id]
			pair[1][id] = {"permanent":stat.permanent,"live":stat.live}
	var modifiers := {}
	for id in ["damage","capacity","resistance","agility","growth","healing"]:
		modifiers[id] = entry.derived.formulas[id].value
	view["modifiers"] = modifiers
	view["recent_skills"] = entry.record.progression.get("recent_skills",{}).duplicate()
	view.merge({"identity":entry.record.identity.duplicate(),"career":entry.record.career,"career_name":custom.get("name",career.record.value.data.name),"attributes":attributes,"skills":skills,"groups":groups,"level":entry.record.progression.actual_level,"pending":entry.record.progression.pending.size(),"fatigue_scale":_policy.value.fatigue_scale})
	return view

## Resolve only on History, using the same trait identities as creation.
func history_specials(scope: String, actor: String) -> Dictionary:
	var view := vital_projection(scope,actor)
	if not view.ok or _enemy_candidates.has(actor): return fail("Current player character required.","stale")
	var record: Dictionary = _actors[actor].record
	if record.identity.creation_receipt != Created.VERSION: return fail("No created history.")
	var policy: Dictionary = definitions.query("char.career","policy","stock")
	if not policy.ok: return policy
	var rules: Dictionary = policy.record.value
	var traits: Array
	if record.career == Created.CUSTOM:
		traits = record.choices.custom_career.traits
	else:
		var career := _career(record.career)
		if not career.ok: return career
		var preset := Created.Preset.resolve(career.record.value.data,rules,_policy.value)
		if not preset.ok: return preset
		traits = preset.traits
	var selected := {}
	for id in traits: selected[id] = rules.traits[id].duplicate()
	var racial: Dictionary = rules.races[record.identity.race].abilities
	var added := ""
	if racial.kind in ["resistance","immunity","critical_weakness","low_tolerance"]:
		var key: String = racial.kind+"/"+racial.effect
		if not selected.has(key) and rules.traits.has(key):
			added = key
			selected[key] = rules.traits[key].duplicate()
	return {"ok":true,"traits":selected,"racial":added}

## An ordinary sheet exit acknowledges all outstanding skill highlights.
## The forced level allocation exit is a separate action in DFU.
func acknowledge_skill_gains(scope: String, actor: String, content: int) -> Dictionary:
	if not _current_actor(scope,actor) or actor != _core.get_ref().player_actor or content != _content: return fail("Current player sheet required.","stale")
	if _core.get_ref().busy(): return fail("Character is busy.","busy")
	var begun := _begin(scope,{},actor)
	if not begun.ok: return begun
	var record: Dictionary = _actors[actor].record
	if record.progression.erase("recent_skills"): record.revision += 1
	return _end({"ok":true})

## The stock sheet and Rest need only current advancement, never the full
## per-skill cost calculation or any private practice counters.
func level_summary(scope: String, actor: String) -> Dictionary:
	if not _current_actor(scope,actor) or actor != _core.get_ref().player_actor: return fail("Current player required.")
	var rules: Dictionary = _policy.value.progression
	var view := preload("res://scripts/rule/progression.gd").progress(_actors[actor].record.progression,rules)
	view.automatic = rules.reward.automatic
	return {"ok":true,"view":view}

func level_projection(scope: String, actor: String) -> Dictionary:
	if not _current_actor(scope,actor) or actor != _core.get_ref().player_actor: return fail("Current player required.")
	return advancement.inspect(_actors[actor].record)

## A display-name edit changes no character/save identity or established history.
## Expected revision/content makes callbacks from an obsolete sheet harmless.
func rename(scope: String, actor: String, revision: int, content: int, value: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if core == null or core.busy() or core.player_actor != actor or _motion_custody.has(actor): return fail("Character is busy.","busy")
	var begun := _begin(scope,{},actor)
	if not begun.ok: return begun
	if not _actors.has(actor) or _actors[actor].record.session != scope or _actors[actor].record.revision != revision or content != _content: return _end(fail("Character changed; reopen the name prompt.","stale"))
	var checked: Dictionary = preload("res://scripts/ui/character_name.gd").validate(value)
	if not checked.ok: return _end(checked)
	var record: Dictionary = _actors[actor].record
	if record.identity.name != checked.value: record.identity.name = checked.value; record.revision += 1
	return _end({"ok":true,"name":record.identity.name,"revision":record.revision})

func presentation_projection(scope: String, actor: String) -> Dictionary:
	if _enemy_candidates.has(actor): return fail("Enemy presentation uses the NPC construction projection.","unsupported")
	var view := vital_projection(scope,actor)
	if not view.ok: return view
	view["fatigue_scale"] = _policy.value.fatigue_scale
	var record: Dictionary = _actors[actor].record
	var holding: bool = record.get("activity",{}).get("breath",{}).get("holding",false)
	var reserve: int = record.breath.reserve if record.breath.reserve != null else 0
	var gradual: bool = record.breath.policy is Dictionary and record.breath.policy.get("mode") == "gradual"
	view["breath"] = {"reserve":reserve,"holding":holding,"visible":holding or (gradual and reserve < view.maximum.breath)}
	return view

func death_fact_current(scope: String, actor: String, event: Dictionary) -> bool:
	if not _actors.has(actor): return false
	var record: Dictionary = _actors[actor].record
	var state: Dictionary = record.get("lethal",{})
	return record.session == scope and record.current.health == 0 and not event.is_empty() and state.get("dead") == event and (state.get("schema") == "lethal-state-v2" or state.get("events",{}).get(event.get("caller"),{}).get(event.get("operation"),{}).get("phase") == "dead")

func death_source(scope: String, actor: String, event: Dictionary) -> Dictionary:
	if not death_fact_current(scope,actor,event): return {}
	var state: Dictionary = _actors[actor].record.lethal
	var fact: Dictionary = state.fact if state.schema=="lethal-state-v2" else state.events[event.caller][event.operation].result
	return {"attribution":fact.attribution.duplicate(true),"revision":fact.revision}

func terminal_projection(scope: String, actor: String) -> Dictionary:
	var view := vital_projection(scope,actor)
	if not view.ok: return view
	var event: Dictionary = _actors[actor].record.get("lethal",{}).get("dead",{})
	return {"ok":true,"session":scope,"actor":actor,"dead":not event.is_empty() and death_fact_current(scope,actor,event),"event":event.duplicate(true)}

func retire_scope(scope: String) -> void:
	_reflex_registry = null
	_combat_reflexes = {}
	rest.retire(scope)
	advancement.retire(scope)
	rewards.retire(scope)
	if _lockpick_pending.get("request",{}).get("session") == scope: _lockpick_pending.clear()
	if _trade_pending.get("request",{}).get("session")==scope: _trade_pending.clear()
	if _talk_pending.get("request",{}).get("session")==scope: _talk_pending.clear()
	if _perception_pending.get("request",{}).get("session") == scope: _perception_pending.clear()
	for actor in _enemy_candidates.keys():
		if _enemy_candidates[actor].entry.record.session == scope: _enemy_candidates.erase(actor)
	for actor in _actors.keys():
		if _actors[actor].record.session == scope:
			_release_vital_hold(actor)
			_forget_runtime_actor(actor)
			_actors.erase(actor)
			_bindings.erase(actor)
			_fresh_receipts.erase(actor)
			_motion_custody.erase(actor)
			protection.retire(actor)
			activity.retire_actor(actor)

func dispose() -> void:
	_reflex_registry = null
	_combat_reflexes = {}
	_retire_runtime_reads()
	_perception_pending.clear()
	_trade_pending.clear()
	_talk_pending.clear()
	activity.pending.clear(); activity.episodes.clear()
	_enemy_candidates.clear()
	protection._actors.clear()
	_motion_custody.clear()
	for actor in _vital_holds.keys(): _release_vital_hold(actor)
	_actors.clear()
	_bindings.clear()
	_fresh_receipts.clear()
	_operation.clear()
	_policy.clear()
	definitions = null
	for connection: Dictionary in vital_committed.get_connections(): vital_committed.disconnect(connection.callable)
	for connection: Dictionary in vital_transition.get_connections(): vital_transition.disconnect(connection.callable)

func _release_vital_hold(actor: String) -> void:
	var core: SessionLifecycle = _core.get_ref()
	if _vital_holds.has(actor):
		var token: int = _vital_holds[actor]
		_vital_holds.erase(actor)
		if core != null: core.gates.release(token,"CHAR:vitals:"+actor)

func _sync_vital_hold(actor: String, melee_prevention := false) -> void:
	if not _actors.has(actor): return
	var record: Dictionary = _actors[actor].record
	# NPC terminal facts are actor-scoped. Pending prevention still gates safely;
	# a settled defeated NPC cannot hold the living player's whole session.
	if _enemy_candidates.has(actor) and not record.get("lethal",{}).get("dead",{}).is_empty():
		_release_vital_hold(actor)
		return
	var pending: bool = record.current.health == 0 or record.current.fatigue == 0
	pending = pending or Activity.unresolved(record) > 0
	pending = pending or activity.pending.get(actor,{}).get("request",{}).get("kind") == "exhaustion"
	pending = pending or not record.get("lethal",{}).get("active",{}).is_empty() or not record.get("lethal",{}).get("dead",{}).is_empty()
	if pending and not _vital_holds.has(actor):
		var core: SessionLifecycle = _core.get_ref()
		# Install sentinel before changed observers can reenter. Mutations stay busy.
		_vital_holds[actor] = 0
		var token := core.gates.acquire_melee_prevention(actor,record.session) if melee_prevention else core.gates.acquire("CHAR:vitals:"+actor,record.session,["simulation","input","save"])
		if _actors.has(actor): _vital_holds[actor] = token
		else:
			_vital_holds.erase(actor)
			core.gates.release(token,"CHAR:vitals:"+actor)
	elif not pending:
		_release_vital_hold(actor)

func _record_transitions(record: Dictionary, before: Dictionary, context: Dictionary) -> Dictionary:
	for pool in ["health","fatigue","magicka"]:
		if before[pool] <= 0 or record.current[pool] != 0: continue
		if not record.has("vitals"):
			record.schema = "actor-state-v5" if record.has("combat") else "actor-state-v4" if record.has("lethal") else "actor-state-v2"
			record["vitals"] = Vital.empty()
		if record.vitals.next_transition >= MAXIMUM or record.vitals.transitions.size() >= 4096: return fail("Transition identity/retention exhausted.","overflow")
		record.vitals.next_transition += 1
		var id := str(record.vitals.next_transition)
		record.vitals.transitions[id] = {"pool":pool,"before":before[pool],"after":0,"context":context.duplicate(true),"pending":pool in ["health","fatigue"],"outcome":"owner-unavailable" if pool in ["health","fatigue"] else "notification"}
		if pool in ["health","fatigue"]: record.vitals.pending_count += 1
	return {"ok":true}

func _transition_events(record: Dictionary, previous: int) -> Array:
	var events: Array = []
	var state: Dictionary = record.get("vitals",{})
	for serial in range(previous+1,state.get("next_transition",0)+1):
		var event: Dictionary = state.transitions[str(serial)].duplicate(true)
		event["schema"] = "vital-transition-v1"
		event["session"] = record.session
		event["actor"] = record.actor
		event["transition"] = str(serial)
		events.append(event)
	return events

func _vital_context(owner: Object, request: Dictionary) -> bool:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or definitions == null or not _actors.has(request.actor) or _actors[request.actor].record.session != request.session or definitions.content_ticket() != request.content: return false
	if core.vital_consumer(request.session,owner,request.caller).is_empty(): return false
	return true

func vital_intake(owner: Object, raw: Variant) -> Dictionary:
	if not Vital.request_valid(raw): return fail("Complete vital-intake-v1 request with strict units, identity, attribution and bounded integer amount required.")
	var request: Dictionary = raw.duplicate(true)
	if _vital_busy or not _operation.is_empty(): return fail("CHAR publication in progress.","busy")
	_vital_busy = true
	_protection_request = request
	var result := _intake(owner,request)
	var event: Dictionary = _actors.get(request.actor,{}).get("record",{}).get("lethal",{}).get("events",{}).get(request.caller,{}).get(request.operation,{})
	_protection_phase = "cancel"
	if event.is_empty() or event.request != request or event.phase in ["prevented","dead"]: _core.get_ref().timed_effects.shields.cancel(self,request)
	_protection_phase = ""
	_protection_request = {}
	_vital_busy = false
	return result

func protection_request_current(request: Dictionary, phase: String) -> bool:
	return _vital_busy and not _protection_request.is_empty() and _protection_request == request and _protection_phase == phase

func _intake(owner: Object, request: Dictionary) -> Dictionary:
	# Technical lethal redelivery is allowed after CORE confirmed this actor dead.
	# Admission still verifies the original bound consumer and current scope.
	if _actors.has(request.actor) and _actors[request.actor].record.get("lethal",{}).get("events",{}).get(request.caller,{}).has(request.operation):
		if not _core.get_ref().lethal_consumer(request.session,owner,request.caller): return fail("Retired lethal consumer.","stale")
		return lethal.resolve(request)
	# Exact committed nonlethal receipts also survive a later player death.
	# This authorizes lookup only, never a new operation in a terminal session.
	if _actors.has(request.actor) and _core.get_ref().lethal_consumer(request.session,owner,request.caller):
		var old: Dictionary = _actors[request.actor].record.get("vitals",{}).get("receipts",{}).get(request.caller,{}).get(request.operation,{})
		if not old.is_empty(): return old.result.duplicate(true) if old.request == request else fail("Changed retained vital intent.","identity_conflict")
	if not _vital_context(owner,request): return fail("Unbound or stale vital consumer/session/content/actor.","stale")
	var entry: Dictionary = _actors[request.actor]
	var record: Dictionary = entry.record
	# Current lifetime admission precedes lookup; actor revision and operation
	# freshness follow lookup so legitimate technical redelivery survives commit.
	var retained: Dictionary = record.get("vitals",{}).get("receipts",{}).get(request.caller,{}).get(request.operation,{})
	if not retained.is_empty():
		return retained.result.duplicate(true) if retained.request == request else fail("Operation identity reused with changed intent.","identity_conflict")
	if not rest.pending.is_empty() or _motion_custody.has(request.actor) or activity.pending.has(request.actor): return fail("Settle performed activity before a new vital operation.","busy")
	if not record.get("lethal",{}).get("active",{}).is_empty(): return fail("Lethal resolution pending.","busy")
	if record.revision != request.revision: return fail("Obsolete actor revision.","stale")
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var admitted: Variant = owner.vital_operation_current(request.duplicate(true))
	OS.remove_logger(monitor)
	if not monitor.errors.is_empty() or typeof(admitted) != TYPE_BOOL: return fail("Vital owner eligibility callback failed; no mutation published.","technical_failure")
	if not admitted or not _vital_context(owner,request): return fail("Obsolete actor or owner operation after eligibility callback.","stale")
	var domain: String = _core.get_ref().vital_consumer(request.session,owner,request.caller).domain
	if not Vital.eligible(domain,request.action,request.pool): return fail("Consumer is not eligible for this pool operation.","ineligible")
	if record.current.health == 0: return fail("Unresolved reconstructed lethal state cannot be healed or filled.","unavailable")
	if record.revision >= MAXIMUM or record.get("vitals",{}).get("receipt_count",0) >= 4096: return fail("Vital revision/retention exhausted.","overflow")
	var before: int = record.current[request.pool]
	var maximum: int = entry.derived.limits[request.pool]
	var after := before
	var sufficient := true
	_protection_phase = "prepare"
	var protected: Dictionary = _core.get_ref().timed_effects.shields.prepare(self,request,domain)
	_protection_phase = ""
	if not protected.ok: return protected
	match request.action:
		"spend":
			sufficient = before >= request.amount
			if sufficient: after = before-request.amount
		"damage", "drain": after = maxi(0,before-int(protected.amount))
		"heal", "recover":
			# Both operands <=1e9: intermediate <=2e9, safely signed int64.
			after = mini(maximum,before+request.amount)
		"fill": after = maximum
	if request.pool == "health" and before > 0 and after == 0:
		var core: SessionLifecycle = _core.get_ref()
		var melee_victim: bool = owner == core.physical and request.caller == "combat-physical" \
			and request.attribution.cause == "physical-melee" and request.attribution.source == core.player_actor \
			and _enemy_candidates.has(request.actor) and not _vital_holds.has(request.actor)
		var outcome: Dictionary = lethal.resolve(request,protected.get("shield",{}),melee_victim)
		if melee_victim and _vital_holds.has(request.actor):
			core.gates.finish_melee_prevention(_vital_holds[request.actor])
		return outcome
	var candidate: Dictionary = record.duplicate(false)
	candidate.current = record.current.duplicate()
	candidate.current[request.pool] = after
	candidate.schema = "actor-state-v5" if record.has("combat") else "actor-state-v4" if record.has("lethal") else ("actor-state-v3" if record.has("activity") else "actor-state-v2")
	# Copy only the small transition set when a new transition is possible.
	# The receipt index is owner-maintained and never cloned for a point write.
	var state: Dictionary = record.get("vitals",Vital.empty())
	candidate["vitals"] = state.duplicate(false)
	if before > 0 and after == 0: candidate.vitals.transitions = state.transitions.duplicate(true)
	var transitioned := _record_transitions(candidate,record.current,{"kind":"vital-intake","caller":request.caller,"operation":request.operation,"attribution":request.attribution})
	if not transitioned.ok: return transitioned
	var events := _transition_events(candidate,state.next_transition)
	candidate.revision += 1
	var result := {"schema":"applied-vital-v1","ok":sufficient,"kind":"applied" if sufficient else "insufficient","phase":"committed" if sufficient else "rejected","session":request.session,"actor":request.actor,"caller":request.caller,"operation":request.operation,"action":request.action,"pool":request.pool,"unit":request.unit,"requested":request.amount,"before":before,"after":after,"maximum":maximum,"applied":absi(after-before),"remainder":maximum-after if request.action == "fill" else request.amount-absi(after-before),"revision":candidate.revision,"attribution":request.attribution.duplicate(true),"transition_pending":before > 0 and after == 0 and request.pool == "fatigue","continuation_allowed":sufficient and not (before > 0 and after == 0 and request.pool == "fatigue")}
	if protected.has("shield"): result["shield"] = protected.shield
	# Last precommit check. No foreign callback occurs between here and publication.
	if not _vital_context(owner,request): return fail("Context retired before vital commit.","stale")
	_protection_phase = "commit"
	var committed: Dictionary = _core.get_ref().timed_effects.shields.commit(self,request)
	_protection_phase = ""
	if not committed.ok: return committed
	if not candidate.vitals.receipts.has(request.caller): candidate.vitals.receipts[request.caller] = {}
	candidate.vitals.receipts[request.caller][request.operation] = {"request":request,"result":result.duplicate(true),"acknowledged":false}
	candidate.vitals.receipt_count += 1
	entry.record = candidate
	if request.pool=="health" and before>after:
		_core.get_ref().quests.deaths.injury(self,result)
	_sync_vital_hold(request.actor)
	_protection_phase = "notify"
	if result.has("shield"): _core.get_ref().timed_effects.shields.notify(self,request)
	_protection_phase = ""
	# Observers see a detached committed outcome. Retirement cannot undo the commit;
	# it does prevent lookup or continuation in the replacement scope.
	vital_committed.emit(result.duplicate(true))
	for event in events: vital_transition.emit(event.duplicate(true))
	return result

func acknowledge_vital(owner: Object, raw: Variant) -> Dictionary:
	if not Vital.request_valid(raw): return fail("Original complete request required.")
	var request: Dictionary = raw.duplicate(true)
	if _motion_custody.has(request.actor): return fail("Settle performed MOVE activity before acknowledgment.","busy")
	if _vital_busy or not _operation.is_empty(): return fail("CHAR publication in progress.","busy")
	if _actors.has(request.actor) and _actors[request.actor].record.get("lethal",{}).get("events",{}).get(request.caller,{}).has(request.operation):
		if not _core.get_ref().lethal_consumer(request.session,owner,request.caller): return fail("Retired lethal consumer.","stale")
		var e: Dictionary = _actors[request.actor].record.lethal.events[request.caller][request.operation]
		if e.request != request: return fail("Changed lethal intent.","identity_conflict")
		if e.phase != "prevented": return fail("Lethal event cannot continue.","unavailable")
		if not e.acknowledged:
			var lethal_record: Dictionary = _actors[request.actor].record
			if not lethal_record.lethal.active.is_empty() and lethal_record.revision >= MAXIMUM-1: return fail("Revision reserved for pending lethal settlement.","overflow")
			if lethal_record.revision >= MAXIMUM: return fail("Actor revision exhausted.","overflow")
			e.acknowledged = true
			lethal_record.revision += 1
		return {"ok":true,"phase":"acknowledged","operation":request.operation,"result":lethal.outcome(e)}
	if not _vital_context(owner,request) and not (_actors.has(request.actor) and _core.get_ref().lethal_consumer(request.session,owner,request.caller)): return fail("Obsolete consumer lifetime.","stale")
	var record: Dictionary = _actors[request.actor].record
	if not record.get("lethal",{}).get("active",{}).is_empty() and record.revision >= MAXIMUM-1: return fail("Revision reserved for pending lethal settlement.","overflow")
	var receipt: Dictionary = record.get("vitals",{}).get("receipts",{}).get(request.caller,{}).get(request.operation,{})
	if receipt.is_empty() or receipt.request != request: return fail("Unknown or changed operation.")
	if not receipt.result.continuation_allowed and not (receipt.result.ok and (Activity.settled(record,request.caller,request.operation) or resource_consequences.handed(request))): return fail("Intake cannot continue; rejected or unresolved outcome.","unavailable")
	if not receipt.acknowledged:
		if record.revision >= MAXIMUM: return fail("Actor revision exhausted.","overflow")
		receipt.acknowledged = true
		record.revision += 1
	return {"ok":true,"phase":"acknowledged","operation":request.operation,"result":receipt.result.duplicate(true)}

func activity_request_valid(raw: Variant) -> bool:
	return Activity.request_valid(raw)

func activity_intake(owners: Dictionary, raw: Variant) -> Dictionary:
	if not activity_request_valid(raw): return fail("Complete typed actor-activity-v1 request required.")
	var r: Dictionary = raw.duplicate(true)
	var custody: Dictionary = _motion_custody.get(r.actor,{})
	if not custody.is_empty() and (owners.get("motion") != custody.owner.get_ref() or r.revision != custody.revision or r.session != custody.session): return fail("Actor retained by its performed MOVE interval.","busy")
	var begun := _begin(r.session,{},r.actor,true)
	if not begun.ok: return begun
	var was_dead: bool = not _actors.get(r.actor,{}).get("record",{}).get("lethal",{}).get("dead",{}).is_empty()
	_vital_busy = true
	var result: Dictionary = activity.intake(owners,r)
	if not was_dead and _actors.has(r.actor) and _actors[r.actor].record.session == r.session and not _actors[r.actor].record.get("lethal",{}).get("dead",{}).is_empty():
		if _core.get_ref().snapshot().status == "alive":
			var dead: Dictionary = _actors[r.actor].record.lethal.dead
			var notice: Dictionary = lethal.outcome(_actors[r.actor].record.lethal.events[dead.caller][dead.operation])
			_core.get_ref().confirm_actor_death(r.session,self,r.actor,dead)
			if _actors.has(r.actor) and _actors[r.actor].record.session == r.session:
				lethal_committed.emit(notice)
				if _actors.has(r.actor) and _actors[r.actor].record.session == r.session:
					activity_committed.emit(result.duplicate(true))
					if _actors.has(r.actor) and _actors[r.actor].record.session == r.session:
						var event: Dictionary = _actors[r.actor].record.lethal.events[dead.caller][dead.operation]
						if lethal.release_completed(event.request,true).ok: activity.retire_actor(r.actor)
	_vital_busy = false
	return _end(result)

func lethal_boundary(_scope: String, _actor: String, _operation_id: String, _attribution: Dictionary) -> Dictionary:
	if not _actors.has(_actor): return fail("Retired exhaustion actor.","stale")
	var record: Dictionary = _actors[_actor].record
	var retained: Dictionary = record.get("lethal",{}).get("events",{}).get("char-exhaustion",{}).get(_operation_id,{})
	var request: Dictionary = retained.request.duplicate(true) if not retained.is_empty() else {"schema":"vital-intake-v1","session":_scope,"actor":_actor,"caller":"char-exhaustion","operation":_operation_id,"content":record.content,"revision":record.revision,"action":"drain","pool":"health","unit":"points","amount":record.current.health,"attribution":_attribution.duplicate(true)}
	if request.attribution != _attribution: return fail("Changed exhaustion attribution.","identity_conflict")
	return lethal.resolve(request)

func activity_projection(scope: String, actor: String, caller := "", operation := "", episode := "") -> Dictionary:
	var view := vital_projection(scope,actor)
	if not view.ok: return view
	var record: Dictionary = _actors[actor].record
	var state: Dictionary = record.get("activity",{})
	return {"ok":true,"actor":actor,"session":scope,"revision":record.revision,"content":record.content,"current":view.current,"unresolved":Activity.unresolved(record),"game":state.get("game",null),"simulation":state.get("simulation",null),"fatigue_remainder":state.get("fatigue_remainder",0),"running_remainder":state.get("running_remainder",0),"swimming_remainder":state.get("swimming_remainder",0),"breath":record.breath.duplicate(true),"practice":record.progression.practice.duplicate(),"receipt":activity.receipt(scope,actor,caller,operation),"episode":activity.episode(scope,actor,episode)}

## Release only after the original consumer has retained the committed outcome.
## Obsolete redelivery then fails ordinary admission/revision checks.
func release_vital(owner: Object, request: Dictionary) -> Dictionary:
	if not Vital.request_valid(request) or not _actors.has(request.get("actor")) or _actors[request.actor].record.session != request.session or _actors[request.actor].record.content != request.content or not _core.get_ref().lethal_consumer(request.session,owner,request.caller): return fail("Current vital consumer required.")
	if _vital_busy or not _operation.is_empty(): return fail("CHAR publication active.","busy")
	var record: Dictionary = _actors[request.actor].record
	var state: Dictionary = record.get("vitals",{})
	var receipt: Dictionary = state.get("receipts",{}).get(request.caller,{}).get(request.operation,{})
	if not receipt.is_empty():
		if receipt.request != request or not receipt.acknowledged: return fail("Acknowledged exact vital result required.")
		for id: String in state.transitions.keys():
			var t: Dictionary = state.transitions[id]
			if t.context.get("caller") != request.caller or t.context.get("operation") != request.operation: continue
			if t.pending:
				if not Activity.settled(record,request.caller,request.operation) and not resource_consequences.handed(request): return fail("Vital consequence remains unresolved.")
				state.pending_count -= 1
				if Activity.settled(record,request.caller,request.operation): record.activity.resolved_count -= 1
			state.transitions.erase(id)
		state.receipts[request.caller].erase(request.operation)
		if state.receipts[request.caller].is_empty(): state.receipts.erase(request.caller)
		state.receipt_count -= 1
		resource_consequences.release_source(request)
		_sync_vital_hold(request.actor)
	return lethal.release_completed(request)

## Recovery belongs to CHAR; the coordinator proves one completed protected hour.
func complete_resource_collapse(owner: Object, actor: String, context: Dictionary) -> Dictionary:
	if owner != resource_consequences or not owner.recovery_current(actor) or not _actors.has(actor): return fail("Exact completed collapse recovery required.")
	var begun := _begin(_actors[actor].record.session,{},actor)
	if not begun.ok: return begun
	var prepared: Dictionary = activity.prepare()
	if not prepared.ok: return _end(prepared)
	var record: Dictionary = _actors[actor].record
	if _motion_custody.has(actor) or not activity.pending.is_empty() or Activity.unresolved(record) > 0: return _end(fail("Performed activity and source intake must settle before collapse recovery."))
	var result: Dictionary = activity.recover(record,context,context.revision)
	if result.ok:
		record.revision += 1
		_sync_vital_hold(actor)
	return _end(result)

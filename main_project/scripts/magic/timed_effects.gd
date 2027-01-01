extends RefCounted
## MAGIC's current timed contributions; no completed cast/event history.
const D = preload("res://scripts/magic/definitions.gd")
const Rules = preload("res://scripts/data/timed_effect_rules.gd")
var career: RefCounted = preload("res://scripts/magic/career_passives.gd").new(self)
var utility: RefCounted
var attribute_damage: RefCounted
var shields: RefCounted
const Shares = preload("res://scripts/magic/lifetime_shares.gd")
const HealthMath = preload("res://scripts/rule/effect_health_math.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Clock = preload("res://scripts/time/calendar_clock.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const HUD_LABEL_LIMIT := 256 # disclosed-effects-v1 presentation domain, not a DATA label limit.
# DFU Spell Maker's default. A generic spell must disclose no source-specific art.
const DEFAULT_SPELL_ICON := "spellbook:1"
var calendar_facade: RefCounted = preload("res://scripts/magic/timed_calendar.gd").new(self)
var _core: WeakRef
var _scope := ""
var _states := {} # actor -> current contribution IDs/records only.
var _mod_revisions := {} # Only actors with current numeric source contributions.
var _serial := 0
var _revision := 0
var _models := {}
var _definition_art := {} # Optional presentation policy, same publication as _models.
var _content := -1
var _registry_id := 0
var _change := {} # One coherent MAGIC/CHAR publication awaiting its consumer.
var _application := {} # Assigned result until the actual delivery releases it.
var _expiry := {} # Exact TIME dispatch/result until calendar_release_due.
var _removal := {} # Explicit coordinator removal until its result is released.
# Read-heavy MOVE and NPC queries use only the current published sources.
# These derived flags have no serialized lifetime and no independent clock.
var _live := {}
var _deadlines := {} # Per-recipient minima, rebuilt only for changed recipients.
var _next_advance := Calendar.MAX
var _next_freeze := Calendar.MAX
var _retire_pending := {} # Defeated recipients awaiting the current vital consumer.
var _unlinks := {} # Only the surviving end of a retired connection.
var _hud_revision := 0
var _hud_stamp := []
var persistence: RefCounted
var faults := {}
var stat_probe := {} # DEV totals for timed source admission in an observed interval.
var _publishing := false
var _pulse_dispatch := {} # Exact synchronous assignment to the shared health executor.
signal changed(actor: String)
func _init(core: RefCounted) -> void:
	shields = preload("res://scripts/magic/shield_absorption.gd").new(self)
	_core = weakref(core)
	utility = preload("res://scripts/magic/utility_effects.gd").new(core,self)
	attribute_damage = preload("res://scripts/magic/attribute_damage.gd").new(self)
	persistence = preload("res://scripts/magic/timed_native.gd").new(self)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"timed_effect_recovery","reason":reason}
func bind(scope: String) -> void:
	if _scope != scope: retire(_scope)
	_scope = scope
func model(id: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var registry: RefCounted = c.magic.definitions
	if registry == null: return fail("Timed definitions unavailable.")
	var ticket: int = registry.content_ticket()
	if ticket != _content or registry.get_instance_id() != _registry_id:
		_models.clear()
		_definition_art.clear()
		_content = ticket
		_registry_id = registry.get_instance_id()
	if not _models.has(id):
		var read: Dictionary = registry.query(Rules.DOMAIN,"profiles",id)
		if not read.ok or read.record.value.kind != "effect": return fail("Qualified timed model absent: "+id)
		var p: Dictionary = preload("res://scripts/save/bounded_json.gd").normalize(read.record.value.value)
		p.erase("continue_from") # Support lists belong to preflight, never saved behavior.
		var timing: Dictionary = registry.query(Rules.DOMAIN,"profiles",p.timing)
		if not timing.ok or timing.record.value.kind != "timing": return fail("Required timing profile absent.")
		p["timing_profile"] = preload("res://scripts/save/bounded_json.gd").normalize(timing.record.value.value)
		p["family"] = "timed"
		_definition_art[id] = p.get("spell_icon",true)
		p.erase("spell_icon")
		_models[id] = p
	return {"ok":true,"value":_models[id].duplicate(true)}
func reaction_group(scope: String, group: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if scope!=_scope or not ready() or group<0 or group>10: return fail("Current social group required.")
	var sources: Array = c.items.enchantments.equipped_artifacts(c.player_actor,"masque")
	if sources.is_empty(): return {"ok":true,"amount":0}
	var actor: Dictionary = c.actors.talk_inputs(scope,"")
	if not actor.ok: return actor
	return {"ok":true,"amount":int(actor.personality)/int(sources[0].power.divisor)}

signal membership_context_changed
var _membership_revision := 0

func identity_changed(owner: RefCounted, record: Dictionary, was_vampire: bool) -> void:
	var c: RefCounted = _core.get_ref()
	if owner!=c.actors.forms or not ready() or not is_same(record,c.actors._actors[c.player_actor].record): return
	var changed: bool = was_vampire!=record.get("transformation",{}).get("vampire",false)
	if changed: _membership_revision += 1
	career.identity_changed(record)
	if changed and ready() and record.session==_scope: membership_context_changed.emit()

func membership_context(scope: String, actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if scope!=_scope or actor!=c.player_actor or not c.actors._current_actor(scope,actor): return {}
	var form: Dictionary = c.actors._actors[actor].record.get("transformation",{})
	return {"set":"vampire" if form.get("vampire",false) else "ordinary","revision":_membership_revision}

func service_binding() -> Dictionary:
	return {"role":"magic-timed","owner":"MAGIC","lifetime":"session","ready":true,"required":true,"provider":self,"reaction_groups":true,"membership_set":true,"disclosed_effects":true,"calendar_due_work":true,"calendar_schedule":{"id":"magic-timed","version":1,"after":[],"interacts":[]},"rest_participant":{"id":"magic-timed","version":1,"required":true,"fallback":"block","roles":["guard"]}}
func ready() -> bool: return _scope == _core.get_ref().snapshot().session and not _scope.is_empty()
func capture_ready() -> bool: return _change.is_empty() and _application.is_empty() and _expiry.is_empty() and _removal.is_empty() and _retire_pending.is_empty() and _unlinks.is_empty() and shields._pending.is_empty() and utility.capture_ready() and attribute_damage._work.is_empty() and calendar_facade.capture_ready()
func has_effects() -> bool: return not _states.is_empty() or not attribute_damage._states.is_empty()
func before_time(endpoint := -1) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var cleanup: Dictionary = utility.finish_pending()
	if not cleanup.ok: return cleanup
	var retired := drain_retirements()
	if not retired.ok: return retired
	var conditions: Dictionary = c.conditions.before_time()
	if not conditions.ok: return conditions
	if not capture_ready(): return fail("Finish the outstanding effect boundary.")
	if _states.is_empty() and c.conditions._states.is_empty() and (career.next_ms == Calendar.MAX or (endpoint >= 0 and career.next_ms > endpoint)): return {"ok":true}
	# An unchanged capability does not create a CHAR write boundary. Preserve
	# MOVE's normal bounded activity batching until this interval can expire or
	# pulse a source. Cleanup/recovery above still runs on every ordinary interval.
	# This is a pure current deadline read, never a grant retained across callbacks.
	# Callers without an ordinary endpoint retain the conservative full barrier.
	if endpoint >= 0 and calendar_next_due({"endpoint":endpoint,"reason":"eligible-simulation"}).get("kind") == "none": return {"ok":true}
	return c.provider.magic_actor_boundary({"session":_scope,"actor":c.player_actor})
func before_activity(elapsed_ms: int) -> Dictionary:
	if not capture_ready(): return fail("Complete the current effect boundary before simulated advancement.")
	var conditions: Dictionary = _core.get_ref().conditions.before_activity(elapsed_ms)
	if not conditions.ok: return conditions
	for records: Dictionary in _states.values():
		for r: Dictionary in records.values():
			if r.model.timing_profile.simulated == "freeze" and int(r.expires_ms) > Calendar.MAX-elapsed_ms-1: return fail("Frozen lifetime exceeds the supported clock endpoint.")
			if r.model.timing_profile.simulated == "freeze" and r.has("periodic") and int(r.periodic.next_ms) > Calendar.MAX-elapsed_ms-1: return fail("Frozen periodic phase exceeds the supported clock endpoint.")
	return {"ok":true}
static func stat_rows(records: Dictionary) -> Array:
	var effective := effective_ids(records)
	var result := []
	var ids: Array = records.keys(); ids.sort()
	for id: String in ids:
		var r: Dictionary = records[id]
		if r.model.action == "skill" and id in effective:
			result.append({"id":id,"kind":"skill","target":r.model.attribute,"value":int(r.power)})
			continue
		if r.model.action != "fortify" or id not in effective: continue
		if r.origin.get("trigger")=="molag" and r.origin.overflow>0:
			result.append({"id":id+"-overflow","kind":"magicka","target":"magicka","value":int(r.origin.overflow)})
		result.append({"id":id,"kind":"attribute","target":r.model.attribute,"value":-int(r.power) if r.get("origin",{}).get("negative",false) else int(r.power)})
		if r.model.cap_bonus > 0: result.append({"id":id+"-cap","kind":"cap","target":r.model.attribute,"value":int(r.model.cap_bonus)})
	return result
static func group_key(r: Dictionary) -> String:
	var key: String = r.model.action+"/"+r.model.attribute
	if r.model.action in Rules.PERIODIC: key += "/"+preload("res://scripts/magic/resource_effects.gd").pool(r.model)
	if r.model.action == "elemental-resistance": key += "/"+r.model.element
	if r.model.action == "shield":
		var coverage: Array = r.model.shield.coverage.duplicate()
		coverage.sort()
		key += "/"+JSON.stringify(coverage)
	return key

# A held reroll can catch a later winner. Keep that incumbent on an equal
# score across publications and restore. Fixed sources already use order.
static func retain_winners(records: Dictionary) -> void:
	var active := []
	for r: Dictionary in records.values():
		if r.model.stacking != "strongest" or r.model.action != "fortify": continue
		if active.is_empty(): active = effective_ids(records)
		if r.id in active: r["winner"] = true
		else: r.erase("winner")

static func effective_ids(records: Dictionary) -> Array:
	var winners := {}; var result := []
	var ids: Array = records.keys(); ids.sort_custom(func(a, b): return int(records[a].order) < int(records[b].order))
	for id: String in ids:
		var r: Dictionary = records[id]
		if r.model.action == "shield" and int(r.shield.remaining) == 0: continue
		# Counter permission and absorption power depend on the current incoming
		# entry/defender. Keep candidates for countermagic.chance to filter first;
		# a global captured-power winner can suppress the only eligible ward.
		if r.model.action in Rules.COUNTERS or r.model.stacking != "strongest": result.append(id); continue
		var key := group_key(r)
		if not winners.has(key):
			winners[key] = id
			continue
		var prior: Dictionary = records[winners[key]]
		var difference := comparison_strength(r)-comparison_strength(prior)
		if difference > 0 or (difference == 0 and r.get("winner",false)): winners[key] = id
	result.append_array(winners.values())
	return result
static func comparison_strength(record: Dictionary) -> float:
	if record.model.action in Rules.PERIODIC: return float(preload("res://scripts/magic/resource_effects.gd").to_intake(int(record.power),record.model).amount)
	if record.model.action == "levitation": return float(record.model.traversal.speed)
	if record.model.action == "slow-fall": return -float(record.model.traversal.speed)
	return float(record.power)
static func has_capability(records: Dictionary, action: String) -> bool:
	for id: String in effective_ids(records):
		if records[id].model.action == action: return true
	return false
func traversal_for(actor: String) -> Dictionary:
	if _live.has(actor): return _live[actor].traversal.duplicate(true)
	return preload("res://scripts/magic/traversal.gd").from_records({})

func statuses(actor: String) -> Dictionary:
	if _live.has(actor): return _live[actor].status.duplicate()
	return {"paralyzed":false,"silenced":false,"free_action":false}

func _refresh_live(actor: String) -> void:
	if not _states.has(actor):
		_live.erase(actor)
		return
	var hidden := {"invisibility":false,"chameleon":false,"shadow":false}
	var flags := {"paralyzed":false,"silenced":false,"free_action":false}
	var records: Dictionary = _states.get(actor,{})
	for id: String in effective_ids(records):
		match records[id].model.action:
			"invisibility","chameleon","shadow": hidden[records[id].model.action] = true
			"paralysis": flags.paralyzed = true
			"silence": flags.silenced = true
			"free-action": flags.free_action = true
	flags.paralyzed = flags.paralyzed and not flags.free_action
	var item_link := records.values().any(func(row):
		return row.origin.kind == "equipment" or row.origin.get("used","") != "" or row.get("portions",[]).any(func(part): return part.get("used","") != ""))
	_live[actor] = {"equipment":item_link,"status":flags,"concealment":hidden,"traversal":preload("res://scripts/magic/traversal.gd").from_records(records)}
## Only current periodic harm on the observer itself. No hit history.
func suffering_element(actor: String, element: String) -> bool:
	var records: Dictionary = _states.get(actor,{})
	for id: String in effective_ids(records):
		var record: Dictionary = records[id]
		if record.model.action == "damage-over-time" and record.periodic.element == element: return true
	return false

func elemental_chance(actor: String, element: String) -> int:
	var total := 0; var records: Dictionary = _states.get(actor,{})
	for id: String in effective_ids(records):
		var r: Dictionary = records[id]
		if r.model.action == "elemental-resistance" and r.model.element == element: total += int(r.power)
	return clampi(total,0,100)
func modifier_projection(actor: String) -> Dictionary:
	return {"schema":"magic-modifiers-v1","revision":int(_mod_revisions.get(actor,1)),"contributions":numeric_rows(_states.get(actor,{}),attribute_damage._states.get(actor,{}))}
static func numeric_rows(timed: Dictionary, damage: Dictionary) -> Array:
	return stat_rows(timed)+preload("res://scripts/magic/attribute_damage.gd").rows(damage)
func numeric_revision(scope: String, actor: String) -> int: return int(_mod_revisions.get(actor,0)) if scope == _scope else 0
func modifier_request_current(request: Dictionary) -> bool:
	return ready() and not _change.is_empty() and _change.get("request") == request
## Read only while CHAR is consuming this exact publication. Existing unfinished
## owner work supplies causality; no completed request or duplicate state is kept.
func modifier_consequence_context(request: Dictionary) -> Dictionary:
	if not modifier_request_current(request): return fail("Exact current modifier consequence projection required.")
	var neutral := {"ok":true,"attribution":{"source":"magic-source","cause":"capacity-reduction","component":"fatigue"},"physical":{}}
	var work: Dictionary = attribute_damage._work.get("request",{})
	if work.get("actor") != _change.actor or work.get("operation") != _change.operation: return neutral
	var conditions: RefCounted = _core.get_ref().conditions
	if attribute_damage._work.owner.get_ref() == conditions:
		if conditions == null or not conditions.has_method("attribute_consequence_context"): return fail("Required condition source consequence projection unavailable.")
		return conditions.attribute_consequence_context(_scope,work.actor,work.operation,work.source)
	var origin: Variant = work.get("origin",{})
	if origin is Dictionary and origin.is_empty(): return neutral
	if not attribute_damage.valid_source(origin): return fail("Current attribute source provenance is unavailable.")
	if origin.kind in ["spell","artifact"]: return {"ok":true,"attribution":{"source":origin.caster,"cause":"spell-attribute","component":origin.profile},"physical":{}}
	return fail("Known condition provenance requires its exact current condition owner.")
func _publish(actor: String, records: Dictionary, operation: String, damage: Variant = null, permanent: Variant = null) -> Dictionary:
	if _publishing or not shields._pending.is_empty(): return fail("Effect publication or protected health settlement is already in progress.")
	_publishing = true
	var result: Variant = _publish_change(actor,records,operation,damage,permanent)
	_publishing = false
	return result if result is Dictionary else fail("Required source publication failed.")
func _publish_change(actor: String, records: Dictionary, operation: String, damage: Variant = null, permanent: Variant = null) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _change.is_empty():
		if not ready() or _revision >= 9007199254740990: return fail("Retired effect scope or exhausted source cursor.")
		_revision += 1
		retain_winners(records)
		var damage_records: Dictionary = attribute_damage._states.get(actor,{}) if damage == null else damage
		var before: Array = numeric_rows(_states.get(actor,{}),attribute_damage._states.get(actor,{})); var after: Array = numeric_rows(records,damage_records)
		_change = {"actor":actor,"operation":operation,"records":records,"damage":damage_records,"numeric":before != after or permanent != null,"published":false,"breathing_before":has_capability(_states.get(actor,{}),"water-breathing"),"breath_end":preload("res://scripts/magic/traversal.gd").from_records(_states.get(actor,{})).breath_end}
		if _change.numeric:
			_change.request = {"session":_scope,"actor":actor,"projection":{"schema":"magic-modifiers-v1","revision":_revision,"contributions":after}}
			if permanent != null: _change.request.permanent = permanent.duplicate(true)
	elif _change.actor != actor or _change.operation != operation: return fail("Another effect publication still needs recovery.")
	if _change.numeric and not _change.has("token"):
		var boundary: Dictionary = c.provider.magic_actor_boundary({"session":_scope,"actor":actor})
		if not boundary.get("ok",false): return boundary
		var prepared: Dictionary = c.actors.magic_modifiers.prepare(self,_change.request)
		if not prepared.ok: return prepared
		if _change.is_empty() or not ready() or not c.actors._actors.has(actor): return fail("Recipient retired during modifier preparation.")
		_change.token = prepared.token
	if not _change.published:
		if records.is_empty(): _states.erase(actor)
		else: _states[actor] = _change.records
		_refresh_live(actor)
		if _change.damage.is_empty(): attribute_damage._states.erase(actor)
		else: attribute_damage._states[actor] = _change.damage
		_change.published = true
		if _change.numeric:
			if _change.request.projection.contributions.is_empty(): _mod_revisions.erase(actor)
			else: _mod_revisions[actor] = _change.request.projection.revision
	if _change.numeric:
		var token: Dictionary = _change.token
		var committed: Dictionary = c.actors.magic_modifiers.commit(self,token)
		if not committed.ok: return committed
		_change.consequence = {"interrupted":committed.get("interrupted",false),"terminal":committed.get("terminal",false)}
		var released: Dictionary = c.actors.magic_modifiers.release(self,token)
		if not released.ok: return released
	if not _change.get("breathing_committed",false):
		var breath: Dictionary = c.actors.activity.magic_breath_transition(self,actor,_change.breathing_before,has_capability(_states.get(actor,{}),"water-breathing"),_change.breath_end)
		if not breath.ok: return breath
		_change.breathing_committed = true
	_reindex(actor)
	var consequence: Dictionary = _change.get("consequence",{})
	_change.clear(); changed.emit(actor)
	return {"ok":true,"interrupted":consequence.get("interrupted",false),"terminal":consequence.get("terminal",false)}
func duration(entry: Dictionary, level: int) -> Dictionary:
	var read := model(entry.effect)
	if not read.ok: return read
	var d: Dictionary = entry.settings.duration
	var units: int = int(d.base)+int(d.plus)*(level/int(d.per_level))
	if units > int(read.value.maximum_units): return fail("Resolved duration exceeds its supported family domain.")
	var span := _span(units,read.value.timing_profile)
	if not span.ok or int(span.whole) > Calendar.MAX-int(_core.get_ref().calendar.query().timestamp)-1: return fail("Resolved lifetime exceeds the supported clock domain.")
	if units > 0 and read.value.action in Rules.PERIODIC:
		var phase := _first_pulse(_core.get_ref().calendar.query(),read.value)
		if not phase.ok: return phase
	return {"ok":true,"units":units}
func ai_useful(scope: String, caster: String, target: String, entry: Dictionary, purpose: Dictionary, source: Dictionary = {}, component := 0) -> Dictionary:
	if scope != _scope: return fail("Current timed utility scope required.")
	var read := model(entry.effect)
	if not read.ok: return read
	var p: Dictionary = read.value
	if p.action in Rules.UTILITY: return {"ok":true,"useful":utility.ai_useful(caster,target,entry,purpose,source,component)}
	var useful := false
	var matching_source := false
	var resource_regen: bool = p.action == "regeneration" and preload("res://scripts/magic/resource_effects.gd").pool(p) != "health"
	if ((p.action in ["fortify","free-action","shield","elemental-resistance","spell-absorption","spell-reflection","spell-resistance"] and purpose.purpose == "buff-self") or (p.action == "regeneration" and purpose.purpose == ("buff-self" if resource_regen else "heal-self"))) and caster == target:
		useful = true
		if resource_regen:
			var vital: Dictionary = _core.get_ref().actors.vital_projection(scope,target)
			if not vital.ok: return vital
			var pool: String = preload("res://scripts/magic/resource_effects.gd").pool(p)
			useful = int(vital.current[pool]) < int(vital.maximum[pool])
		# Keep gameplay-clock overflow validation even without an incumbent.
		var warning := _span(int(p.warning_units),p.timing_profile)
		if not warning.ok: return warning
		var warning_ms: int = int(warning.whole)+(1 if int(warning.fraction) > 0 else 0)
		var source_key := ""
		var now := -1
		for r: Dictionary in _states.get(target,{}).values():
			# The stable effect ID is part of _source. Delay hashing the full
			# learned component until a contribution can actually match it.
			if r.effect != entry.effect or r.model != p: continue
			if now < 0:
				now = _core.get_ref().calendar.query().timestamp
				if not source.is_empty(): source_key = _source(source,entry,100,component)
			# Independent policy adds a genuinely new contribution. Other policies
			# suppress early refresh only for this captured learned component source.
			var matches: bool = r.source == source_key if not source_key.is_empty() else r.effect == entry.effect
			matching_source = matching_source or matches
			if p.stacking != "independent" and matches and _due(r)-now > warning_ms:
				useful = p.action == "shield" and p.shield.refill == "top-up" and int(r.shield.remaining)*100 <= int(r.shield.starting)*int(p.shield.ai_refill_percent)
			if matches and p.action == "shield" and p.stacking in ["extend","refresh"] and r.shield.remaining == 0 and p.shield.refill == "none": useful = false
		if p.action == "fortify":
			var attribute: Dictionary = _core.get_ref().actors.attribute_projection(scope,target,p.attribute)
			if not attribute.ok: return attribute
			if attribute.live >= attribute.cap and p.cap_bonus == 0: useful = false
	elif purpose.purpose == "harm":
		if p.action == "paralysis": useful = not statuses(target).paralyzed
		elif p.action == "silence": useful = not statuses(target).silenced
		elif p.action == "damage-over-time":
			var current: Dictionary = _core.get_ref().actors.vital_projection(scope,target)
			if not current.ok: return current
			useful = int(current.current[preload("res://scripts/magic/resource_effects.gd").pool(p)]) > 0
			if not source.is_empty() and p.stacking != "independent":
				var key := _source(source,entry,100,component)
				for r: Dictionary in _states.get(target,{}).values():
					# Hostile utility never reads hidden retained resistance. Compare the
					# captured component context without guessing its admission result.
					if r.get("periodic",{}).get("utility_source","") == key and _due(r)-int(_core.get_ref().calendar.query().timestamp) > int(_span(int(p.warning_units),p.timing_profile).whole): useful = false
	if p.action in ["shield","elemental-resistance"]+Rules.COUNTERS+Rules.PERIODIC and _states.get(target,{}).size() >= 128 and not (matching_source and p.stacking in ["extend","refresh","replace"]): useful = false
	return {"ok":true,"useful":useful}
func _span(units: int, profile: Dictionary) -> Dictionary:
	var ms: int = units*int(profile.unit_ms)
	if profile.clock == "calendar": return {"ok":true,"whole":ms,"fraction":0}
	# Calendar's checked multiplication preserves fractions and rejects overflow.
	return Clock.product(ms,int(_core.get_ref().calendar.query().rate_units)*1000000,0)
func _source(payload: Dictionary, entry: Dictionary, percentage: int, component: int) -> String:
	# Component ordinal belongs to the immutable, fingerprinted authored spell.
	# Book/UI/catalog display order never selects or merges a contribution.
	return Hash.digest_plain([payload.caster,payload.selection.entry,payload.selection.fingerprint,component,entry.effect,entry.variant,payload.power.level,percentage])
func incumbent(payload: Dictionary, entry: Dictionary, percentage: int, component: int) -> Dictionary:
	var key := _source(payload,entry,percentage,component)
	for r: Dictionary in _states.get(payload.get("target",""),{}).values():
		if r.source == key:
			var current := model(entry.effect)
			if current.ok and r.model == current.value: return r
	return {}
func admit(owner: Object, payload: Dictionary, entry: Dictionary, target: String, power: int, percentage: int, operation: String, component: int, raw: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _publishing or owner != c.health_effects or not owner.timed_component_current(operation,component,target,power,percentage) or component < 0 or component >= payload.selection.settings.effects.size() or payload.selection.settings.effects[component] != entry or not ready(): return fail("Actual admitted MAGIC component delivery required.")
	if not _application.is_empty():
		if _application.operation != operation: return fail("Previous application still needs its consumer.")
		if not _application.get("published",true):
			var vital: Dictionary = c.actors.vital_projection(_scope,target)
			if not vital.ok or vital.zero_health:
				c.actors.magic_modifiers.retire_recipient(self,_scope,target)
				if _change.get("actor") == target: _change.clear()
				_application.clear(); return _ordinary_application(operation,"recipient-retired")
			var continued := _publish(target,_application.records,operation)
			if not continued.ok: return continued
			_application.result.interrupted = continued.get("interrupted",false)
			_application.result.terminal = continued.get("terminal",false)
			_application.published = true; _application.erase("records")
		return _continue_application()
	if not _removal.is_empty(): return fail("Explicit removal still needs its consumer.")
	var read := model(entry.effect)
	if not read.ok: return read
	var p: Dictionary = read.value
	if p.action == "fortify" and power == 0 and p.cap_bonus == 0: return _ordinary_application(operation,"no-effect")
	if p.action == "paralysis" and statuses(target).free_action:
		_application = {"operation":operation,"result":{"ok":true,"kind":"protected","accepted":false,"actual":0}}; return _application.result.duplicate(true)
	var measured := duration(entry,int(payload.power.level))
	if not measured.ok: return measured
	# Numeric duration and magnitude share one retained RULE-017 result.
	# Binary controls retain their full status on any positive save result.
	if p.action in Rules.PERIODIC or p.action in ["fortify","shield","elemental-resistance"] or p.action in Rules.COUNTERS:
		measured.units = HealthMath.scaled(int(measured.units),percentage)
	if measured.units == 0:
		_application = {"operation":operation,"result":{"ok":true,"kind":"zero-duration","accepted":false,"actual":0}}; return _application.result.duplicate(true)
	var span := _span(measured.units,p.timing_profile)
	if not span.ok: return fail("Timed lifetime exceeds the clock domain.")
	var clock: Dictionary = c.calendar.query()
	var start: int = clock.timestamp
	var fraction: int = clock.fraction if p.timing_profile.alignment == "relative" else 0
	if p.timing_profile.alignment == "shared": start -= start%int(p.timing_profile.unit_ms)
	if span.whole > Calendar.MAX-start-1: return _ordinary_application(operation,"lifetime-limit")
	var expires: int = start+int(span.whole)+(fraction+int(span.fraction))/Clock.FRACTION_SCALE
	var expires_fraction: int = (fraction+int(span.fraction))%Clock.FRACTION_SCALE
	var records: Dictionary = _states.get(target,{}).duplicate(true)
	var source := _source(payload,entry,percentage,component)
	var matched := ""
	for id: String in records:
		# A compatible language recast extends the first captured bonus, even
		# after a level change. Other sources retain their own provenance.
		if records[id].model != p or records[id].origin.kind == "equipment": continue
		var same_language: bool = p.action == "comprehend-languages" and records[id].origin.kind == ("potion" if payload.has("potion") else "spell") and records[id].component == component and records[id].effect == entry.effect and records[id].variant == entry.variant and records[id].caster == payload.caster
		if records[id].source == source or same_language: matched = id; break
	var extended := false
	var merge: bool = not matched.is_empty() and p.stacking in ["extend","refresh"]
	if merge:
		var old: Dictionary = records[matched]
		if p.action == "shield" and p.shield.refill == "top-up": old.shield.remaining = mini(int(old.shield.starting),int(old.shield.remaining)+power)
		if p.stacking == "extend":
			if span.whole > Calendar.MAX-int(old.expires_ms)-1: return _ordinary_application(operation,"lifetime-limit")
			expires = int(old.expires_ms)+int(span.whole)+(int(old.expires_fraction)+int(span.fraction))/Clock.FRACTION_SCALE
			expires_fraction = (int(old.expires_fraction)+int(span.fraction))%Clock.FRACTION_SCALE
		if old.get("portions",[]).size() >= 128 and Shares.matching(old,payload.cast,source).is_empty(): return _ordinary_application(operation,"contribution-limit")
		if _serial >= 9007199254740990: return _ordinary_application(operation,"identity-exhausted")
		_serial += 1
		Shares.add(old,payload,source,expires,expires_fraction,_serial)
		if expires > int(old.expires_ms) or (expires == int(old.expires_ms) and expires_fraction > int(old.expires_fraction)):
			extended = true
			old.expires_ms = expires; old.expires_fraction = expires_fraction
	else:
		if p.stacking == "replace" and not matched.is_empty(): records.erase(matched)
		if p.action in ["shield","elemental-resistance"] and power == 0: return _ordinary_application(operation,"no-effect")
		if records.size() >= 128: return _ordinary_application(operation,"contribution-limit")
		if _serial >= 9007199254740990: return _ordinary_application(operation,"identity-exhausted")
		_serial += 1
		var id := "timed-"+str(_serial)
		records[id] = {"id":id,"order":_serial,"caster":payload.caster,"spell":payload.selection.spell,"component":component,"effect":entry.effect,"variant":entry.variant,"source":source,"power":power,"percentage":percentage,"origin":{"kind":"spell","bundle":payload.cast,"level":int(payload.power.level)},"model":p.duplicate(true),"signature":Hash.digest_plain(p),"expires_ms":expires,"expires_fraction":expires_fraction}
		if payload.has("potion"): records[id].origin.kind = "potion"
		else: Shares.mark_source(records[id].origin,payload)
		if p.action == "comprehend-languages": records[id]["bonus"] = entry.settings.chance.duplicate(true)
		if p.action in Rules.COUNTERS: records[id]["counter"] = {"chance":entry.settings.chance.duplicate(true),"level":int(payload.power.level)}
		if p.action == "shield": records[id]["shield"] = {"starting":power,"remaining":power}
		if p.action in Rules.PERIODIC:
			var phase := _first_pulse(clock,p)
			if not phase.ok: return phase
			records[id]["periodic"] = {"level":int(payload.power.level),"magnitude":entry.settings.magnitude.duplicate(true),"element":payload.selection.settings.element,"cast":payload.cast,"fixed_raw":raw,"next_ms":phase.whole,"next_fraction":phase.fraction,"sequence":0,"utility_source":_source(payload,entry,100,component)}
			if p.pulse.defense=="save-each-pulse": records[id].periodic["save_origin"] = preload("res://scripts/magic/countermagic.gd").origin(payload)
	var began := Time.get_ticks_usec() if not stat_probe.is_empty() else 0
	var fits := fits_stats(target,records)
	if began and not stat_probe.is_empty():
		stat_probe.calls += 1
		stat_probe.usec += Time.get_ticks_usec()-began
	if not fits: return _ordinary_application(operation,"modifier-domain")
	_application = {"operation":operation,"actor":target,"published":false,"records":records,"result":{"ok":true,"kind":"merged" if merge else "applied","accepted":not merge or extended,"actual":0 if merge else power,"contribution":matched if merge else "timed-"+str(_serial)}}
	if not merge and p.action in Rules.PERIODIC:
		var id: String = _application.result.contribution
		# A suppressed accepted contribution ages without an initial payload.
		if id in effective_ids(records):
			_application.result["started"] = true
			_application.pulse = _pulse_request(target,records[id],operation+"-initial",{"raw":raw,"amount":power})
	var published := _publish(target,records,operation)
	if not published.ok: return published
	_application.result.interrupted = published.get("interrupted",false)
	_application.result.terminal = published.get("terminal",false)
	_application.published = true; _application.erase("records")
	return _continue_application()
func _continue_application() -> Dictionary:
	if _application.has("pulse"):
		var delivered := _deliver_pulse(_application.pulse)
		if not delivered.ok: return delivered
		_application.result.actual = delivered.actual
		_application.result.interrupted = delivered.get("interrupted",false)
		_application.result.terminal = delivered.get("terminal",false)
		_application.erase("pulse")
	return _application.result.duplicate(true)
func _first_pulse(clock: Dictionary, p: Dictionary) -> Dictionary:
	var interval := _span(int(p.pulse.interval_units),p.timing_profile)
	if not interval.ok: return interval
	var start: int = clock.timestamp; var fraction: int = clock.fraction
	if p.timing_profile.alignment == "shared":
		var period: int = int(interval.whole)
		start -= start%period; fraction = 0
	if int(interval.whole) > Calendar.MAX-start-1: return fail("Periodic phase exceeds the supported clock endpoint.")
	return {"ok":true,"whole":start+int(interval.whole)+(fraction+int(interval.fraction))/Clock.FRACTION_SCALE,"fraction":(fraction+int(interval.fraction))%Clock.FRACTION_SCALE}
func _pulse_request(actor: String, r: Dictionary, operation: String, initial := {}) -> Dictionary:
	return {"session":_scope,"actor":actor,"operation":operation,"record":r.duplicate(true),"initial":initial}
func periodic_request_current(request: Dictionary) -> bool:
	return ready() and not _pulse_dispatch.is_empty() and _pulse_dispatch == request
func _deliver_pulse(request: Dictionary) -> Dictionary:
	if not _pulse_dispatch.is_empty(): return fail("Periodic payload is inside a callback.")
	_pulse_dispatch = request
	var executor: RefCounted = _core.get_ref().health_effects.periodic
	var result: Variant = executor.run(self,request)
	if result is Dictionary and result.get("ok",false):
		var released: Dictionary = executor.release(self,request)
		if not released.ok: result = released
	_pulse_dispatch = {}
	return result if result is Dictionary else fail("Periodic payload callback failed.")
func _ordinary_application(operation: String, kind: String) -> Dictionary:
	_application = {"operation":operation,"published":true,"result":{"ok":true,"kind":kind,"accepted":false,"actual":0}}
	return _application.result.duplicate(true)
static func _has_fortification(records: Dictionary) -> bool:
	# Include suppressed and cap-only sources, not just the current winner.
	for record: Dictionary in records.values():
		if record.model.action == "fortify": return true
	return false

func fits_stats(actor: String, records: Dictionary, damage: Variant = null) -> bool:
	var c: RefCounted = _core.get_ref()
	var damage_records: Dictionary = attribute_damage._states.get(actor,{}) if damage == null else damage
	var modifiers: RefCounted = c.actors.magic_modifiers
	if (damage == null and damage_records.is_empty()
		and get_script().resource_path == "res://scripts/magic/timed_effects.gd"
		and attribute_damage.get_script() == preload("res://scripts/magic/attribute_damage.gd")
		and modifiers.get_script() == preload("res://scripts/char/magic_modifiers.gd")
		and modifiers.prepared_attribute_queries() and not c.actors._actors[actor].record.has("magic_modifiers")
		and not _has_fortification(records) and not _has_fortification(_states.get(actor,{}))):
		if not stat_probe.is_empty(): stat_probe.unchanged += 1
		return modifiers.validate_unchanged_attributes(_scope,actor)
	if not modifiers.validate_source_envelopes(c.actors._actors[actor].record,potential_stat_rows(records),attribute_damage.rows(damage_records)): return false
	var old := {}
	for row: Dictionary in numeric_rows(_states.get(actor,{}),attribute_damage._states.get(actor,{})):
		var key: String = row.kind+"/"+row.target
		old[key] = int(old.get(key,0))+int(row.value)
	var sum := {}
	for row: Dictionary in potential_stat_rows(records)+attribute_damage.rows(attribute_damage._states.get(actor,{}) if damage == null else damage):
		var key: String = row.kind+"/"+row.target
		sum[key] = int(sum.get(key,0))+int(row.value)
	var attributes := {}
	for attribute: String in Rules.ATTRIBUTES:
		var read: Dictionary = c.actors.attribute_projection(_scope,actor,attribute)
		if not read.ok: return false
		attributes[attribute] = {}
		for kind in ["attribute","cap"]:
			var key: String = kind+"/"+attribute
			var value: int = int(read.raw if kind == "attribute" else read.cap)-int(old.get(key,0))+int(sum.get(key,0))
			if value > c.actors.MAXIMUM or value < (0 if kind == "cap" else -c.actors.MAXIMUM): return false
			attributes[attribute]["raw" if kind == "attribute" else "cap"] = value
	return c.actors.timed_attribute_domains(attributes)
## Increases cannot invalidate existing damage limits. Check all potential
## fortify winners before CHAR publishes the new permanent attributes.
func reward_attributes_valid(record: Dictionary) -> bool:
	if not capture_ready() or record.session != _scope: return false
	var timed := potential_stat_rows(_states.get(record.actor,{}))
	var damage := preload("res://scripts/magic/attribute_damage.gd").rows(attribute_damage._states.get(record.actor,{}))
	return _core.get_ref().actors.magic_modifiers.validate_source_envelopes(record,timed,damage)

## Safe envelope includes weaker strongest-only sources that can later resume.
static func potential_stat_rows(records: Dictionary) -> Array:
	var sum := {}; var strongest := {}; var penalties := []
	for r: Dictionary in records.values():
		if r.model.action != "fortify": continue
		if r.get("origin",{}).get("negative",false):
			penalties.append({"kind":"attribute","target":r.model.attribute,"value":-int(r.power)})
			continue
		for pair in [["attribute",int(r.power)],["cap",int(r.model.cap_bonus)]]:
			var key: String = pair[0]+"/"+r.model.attribute
			if r.model.stacking == "strongest": strongest[key] = maxi(int(strongest.get(key,0)),pair[1])
			else: sum[key] = int(sum.get(key,0))+int(pair[1])
	var result := []
	for attribute: String in Rules.ATTRIBUTES:
		for kind in ["attribute","cap"]:
			var key: String = kind+"/"+attribute
			result.append({"kind":kind,"target":attribute,"value":int(sum.get(key,0))+int(strongest.get(key,0))})
	result.append_array(penalties)
	return result
func removal_owner(owner: Object, request: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	return owner == c.provider or (owner in [c.health_effects.counter,utility] and owner.removal_current(request))
## Explicit current coordinator operation; no default Dispel/Cure eligibility is invented.
func remove_contributions(owner: Object, request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _publishing or not removal_owner(owner,request) or not ready() or not c.snapshot().ready or not D.keys(request,["session","actor","operation","ids"]) or request.session != _scope or not D.IDs.valid_id(request.actor) or not D.IDs.valid_id(request.operation) or not D.ids(request.ids) or request.ids.size() > 256: return fail("Current coordinator and explicit current contribution selection required.")
	if _removal.is_empty() and not _change.is_empty(): return fail("A previous source publication still needs recovery.")
	if (not _application.is_empty() and (owner != utility or not _application.get("published",false))) or not _expiry.is_empty(): return fail("Finish current effect delivery before explicit removal.")
	if _removal.is_empty():
		var records: Dictionary = _states.get(request.actor,{}).duplicate(true)
		var damage: Dictionary = attribute_damage._states.get(request.actor,{}).duplicate(true)
		var removed := []
		for id: String in request.ids:
			if records.has(id) and records[id].origin.kind not in ["equipment","link"]: records.erase(id); removed.append(id)
			elif damage.has(id) and (owner == c.provider or (owner == c.health_effects.counter and damage[id].dispellable and damage[id].source.kind == "spell")): damage.erase(id); removed.append(id)
		if owner == c.health_effects.counter or owner == c.provider:
			var clock: Dictionary = c.calendar.query()
			for id: String in records.keys():
				var row: Dictionary = records[id]
				if not row.has("portions"): continue
				var selected := []
				for portion: Dictionary in row.portions:
					if portion.id in request.ids: selected.append(portion.id)
				if selected.is_empty(): continue
				if not Shares.remove(row,selected,int(clock.timestamp),int(clock.fraction)): records.erase(id)
				removed.append_array(selected)
		_removal = {"request":request.duplicate(true),"records":records,"damage":damage,"removed":removed}
	elif _removal.request != request: return fail("Another removal still needs its consumer.")
	if _removal.has("result"): return _removal.result.duplicate(true)
	if not _removal.removed.is_empty():
		var published := _publish(request.actor,_removal.records,request.operation,_removal.damage)
		if not published.ok: return published
	_removal.result = {"ok":true,"removed":_removal.removed.duplicate()}
	_removal.erase("records")
	_removal.erase("damage")
	return _removal.result.duplicate(true)
func release_removal(owner: Object, request: Dictionary) -> Dictionary:
	if not removal_owner(owner,request) or _removal.get("request") != request or not _removal.has("result"): return fail("Exact fulfilled removal required before release.")
	_removal.clear(); return {"ok":true}
func release_application(owner: Object, operation: String) -> Dictionary:
	if owner != _core.get_ref().health_effects or _application.get("operation") != operation: return fail("Exact assigned application result required.")
	var actor: String = _application.get("actor","")
	if not actor.is_empty():
		var vital: Dictionary = _core.get_ref().actors.vital_projection(_scope,actor)
		if not vital.ok or vital.zero_health:
			var retired := _retire_recipient(actor)
			if not retired.ok: return retired
	_application.clear(); return {"ok":true}
func calendar_schedule_current(scope: String, version: int) -> bool: return scope == _scope and version == 1 and ready()
func _due(r: Dictionary) -> int: return int(r.expires_ms)+(1 if int(r.expires_fraction) > 0 else 0)
func _pulse_due(r: Dictionary) -> int:
	return int(r.periodic.next_ms)+(1 if int(r.periodic.next_fraction) > 0 else 0) if r.has("periodic") else Calendar.MAX
func _event_due(r: Dictionary) -> int: return mini(Shares.due(r) if r.has("portions") else _due(r),_pulse_due(r))
func calendar_next_due(packet: Dictionary) -> Dictionary:
	return calendar_facade.next_due(packet)
func calendar_due_current(packet: Dictionary) -> Dictionary:
	return calendar_facade.due_current(packet)
func calendar_apply_due(packet: Dictionary) -> Dictionary:
	return calendar_facade.apply_due(packet)
func condition_dispatch_current(packet: Dictionary, releasing := false) -> bool:
	return calendar_facade.condition_current(packet,releasing)
func condition_time_current(event: Dictionary) -> bool:
	return _core.get_ref().calendar.timed_notification_current(self,event)
func _calendar_apply_timed(packet: Dictionary) -> Dictionary:
	if not _due_authorized(packet,false) or not ready() or packet.session != _scope: return fail("Exact current TIME expiry boundary required.")
	if _expiry.is_empty():
		if packet.revision != _revision: return fail("Expiry projection changed before commitment.")
		var actors := []
		for actor: String in _deadlines:
			if int(_deadlines[actor].advance) <= int(packet.timestamp) or (packet.reason == "eligible-simulation" and int(_deadlines[actor].freeze) <= int(packet.timestamp)): actors.append(actor)
		actors.sort()
		# One recipient and at most one payload per scheduler dispatch. TIME's
		# work budget bounds each pass without dropping any same-instant work.
		if actors.size() > 1: actors.resize(1)
		_expiry = {"packet":packet.duplicate(true),"actors":actors,"index":0,"current":{},"interrupted":false}
	elif _expiry.packet != packet: return fail("Finish the assigned expiry first.")
	if _expiry.has("outcome"): return _expiry.outcome.duplicate(true)
	while _expiry.index < _expiry.actors.size():
		var actor: String = _expiry.actors[_expiry.index]
		if _expiry.current.is_empty(): _expiry.current = {"actor":actor,"phase":"expire","ids":[],"index":0}
		var advanced := _advance_actor(packet,_expiry.current)
		if not advanced.ok: return advanced
		_expiry.current.clear()
		_expiry.index += 1
	var c: RefCounted = _core.get_ref()
	var outcome: Dictionary = packet.duplicate(true)
	outcome.kind = "interrupted" if c.snapshot().status == "dead" or _expiry.interrupted or (packet.reason != "eligible-simulation" and statuses(c.player_actor).paralyzed) else "completed"
	_expiry.outcome = outcome
	if faults.get("after_expiry",false):
		faults.erase("after_expiry"); return fail("Assigned expiry result awaits TIME reconciliation.")
	return outcome.duplicate(true)
func _advance_actor(packet: Dictionary, work: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref(); var actor: String = work.actor
	if work.phase == "expire":
		var checked: Dictionary = c.items.enchantments.held.maintain(self,packet,actor,work)
		if not checked.ok or checked.applied: return checked
		var records: Dictionary = _states.get(actor,{}).duplicate(true)
		var removed := false
		for id: String in records.keys():
			var row: Dictionary = records[id]
			if packet.reason != "eligible-simulation" and row.model.timing_profile.simulated == "freeze": continue
			if _due(row) <= int(packet.timestamp):
				records.erase(id)
				removed = true
			elif row.has("portions") and Shares.due(row) <= int(packet.timestamp):
				if not Shares.remove(row,[],int(packet.timestamp),0): records.erase(id)
				removed = true
		if removed or not _change.is_empty():
			var published := _publish(actor,records,"expiry-"+str(packet.operation)+"-"+actor)
			if not published.ok: return published
			if published.get("interrupted",false): _expiry.interrupted = true; return {"ok":true,"interrupted":true}
		for id: String in records:
			if _pulse_due(records[id]) <= int(packet.timestamp) and (packet.reason == "eligible-simulation" or records[id].model.timing_profile.simulated != "freeze"): work.ids.append(id)
		work.ids.sort_custom(func(a,b): return int(records[a].order) < int(records[b].order))
		if work.ids.size() > 1: work.ids.resize(1)
		work.phase = "pulse"
	while work.index < work.ids.size():
		var id: String = work.ids[work.index]
		if not _states.get(actor,{}).has(id): work.index += 1; continue
		var r: Dictionary = _states[actor][id]
		if work.phase == "pulse":
			var vital: Dictionary = c.actors.vital_projection(_scope,actor)
			if not vital.ok or vital.zero_health:
				var retired := _retire_recipient(actor)
				if not retired.ok: return retired
				return {"ok":true}
			if id in effective_ids(_states[actor]):
				work.pulse = _pulse_request(actor,r,"periodic-"+Hash.digest([id,int(r.periodic.sequence)+1]))
				work.pulse.record.periodic.sequence += 1
			work.phase = "payload"
		if work.phase == "payload":
			if work.has("pulse"):
				var result := _deliver_pulse(work.pulse)
				if not result.ok: return result
				if result.get("interrupted",false): _expiry.interrupted = true; work.interrupted = true
				# Only the qualified actual rest owner selects this nonlethal stop.
				# Other calendar activities retain their own interruption policies.
				if actor == c.player_actor and c.calendar.scheduler.operation.owner.get_ref() == c.rest and packet.reason in ["loiter","sleep"] and r.model.action == "damage-over-time" and result.actual > 0: _expiry.interrupted = true
				work.erase("pulse")
			work.phase = "phase"
		if work.phase == "phase":
			var vital: Dictionary = c.actors.vital_projection(_scope,actor)
			if not vital.ok or vital.zero_health:
				var retired := _retire_recipient(actor)
				if not retired.ok: return retired
				return {"ok":true}
			var records: Dictionary = _states.get(actor,{}).duplicate(true)
			if records.has(id):
				var next: Dictionary = records[id].periodic
				var interval := _span(int(r.model.pulse.interval_units),r.model.timing_profile)
				# Once beyond expiry this phase is never dispatched; saturate the
				# unused cursor to expiry rather than overflowing a valid lifetime.
				if int(interval.whole) > Calendar.MAX-int(next.next_ms)-1:
					next.next_ms = Calendar.MAX; next.next_fraction = 0
				else:
					next.next_ms += int(interval.whole)+(int(next.next_fraction)+int(interval.fraction))/Clock.FRACTION_SCALE
					next.next_fraction = (int(next.next_fraction)+int(interval.fraction))%Clock.FRACTION_SCALE
				next.sequence += 1
				var published := _publish(actor,records,"pulse-phase-"+str(packet.operation)+"-"+id)
				if not published.ok: return published
			work.phase = "pulse"; work.index += 1
			if work.get("interrupted",false): return {"ok":true,"interrupted":true}
	return {"ok":true}
func _retire_recipient(actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if c.snapshot().status == "dead":
		# Terminal session has no living consumers or supported native capture.
		# CHAR's death snapshot owns its final numeric projection until teardown.
		_states.erase(actor); attribute_damage._states.erase(actor); _mod_revisions.erase(actor); _reindex(actor)
	else:
		var published := _publish(actor,{},"periodic-recipient-retirement-"+actor,{})
		if not published.ok: return published
	_retire_pending.erase(actor)
	return {"ok":true}
func calendar_due_outcome(packet: Dictionary) -> Dictionary:
	return calendar_facade.due_outcome(packet)
func _calendar_timed_outcome(packet: Dictionary) -> Dictionary:
	if not _due_authorized(packet,false): return fail("Exact uncertain TIME dispatch required.")
	if _expiry.get("packet") != packet:
		var outcome: Dictionary = packet.duplicate(true); outcome.kind = "not-applied"; outcome["retry_authorized"] = true; return outcome
	return _expiry.outcome.duplicate(true) if _expiry.has("outcome") else calendar_apply_due(packet)
func calendar_release_due(packet: Dictionary) -> Dictionary:
	return calendar_facade.release_due(packet)
func _calendar_release_timed(packet: Dictionary) -> Dictionary:
	if not _due_authorized(packet,true) or _expiry.get("packet") != packet or not _expiry.has("outcome"): return fail("Fulfilled exact expiry required.")
	_expiry.clear(); return {"ok":true}
func _due_authorized(packet: Dictionary, releasing: bool) -> bool:
	var scheduler: RefCounted = _core.get_ref().calendar.scheduler
	return not _publishing and ready() and scheduler._running and scheduler.active() and scheduler.bindings.has("magic-timed") and packet.get("owner") == "magic-timed" and scheduler.bindings["magic-timed"].provider.get_ref() == self and scheduler.operation.get("release" if releasing else "uncertain") == packet
func rest_current(scope: String, version: int) -> bool: return calendar_schedule_current(scope,version)
func rest_query(_packet: Dictionary) -> Dictionary:
	# The current empty source state starts at zero; rest projections require
	# positive revisions. Offset it so the first real publication also advances
	# the projection, without inventing an effect or mutating the owner cursor.
	return {"kind":"blocked" if not capture_ready() or statuses(_core.get_ref().player_actor).paralyzed else "allowed","revision":_revision+1,"reason":"restricted" if not capture_ready() or statuses(_core.get_ref().player_actor).paralyzed else "complete","cutoff":-1}
func _unlink_peer(actor: String) -> void:
	for row: Dictionary in _states.get(actor,{}).values():
		if row.origin.kind!="link": continue
		var peer: String = row.caster if row.origin.negative else row.origin.victim
		var id := "timed-"+str(int(row.order)+(1 if row.origin.negative else -1))
		_unlinks[id] = peer

func actor_removed(scope: String, actor: String) -> void:
	if scope != _scope: return
	_unlink_peer(actor)
	if _change.get("actor") == actor: _change.clear()
	if _removal.get("request",{}).get("actor") == actor:
		_removal.result = {"ok":true,"removed":_removal.removed.duplicate(),"kind":"recipient-retired"}; _removal.erase("records"); _removal.erase("damage")
	_states.erase(actor); attribute_damage._states.erase(actor); _mod_revisions.erase(actor); _retire_pending.erase(actor); _reindex(actor)
	if attribute_damage._work.get("request",{}).get("actor") == actor: attribute_damage._work.clear()
func actor_defeated(event: Dictionary) -> void:
	if event.session==_scope: _unlink_peer(event.actor)
	if event.session == _scope and (_states.has(event.actor) or attribute_damage._states.has(event.actor)): _retire_pending[event.actor] = true
func drain_retirements() -> Dictionary:
	if not _application.is_empty() or not _expiry.is_empty(): return {"ok":true}
	var c: RefCounted = _core.get_ref()
	for id: String in _unlinks.keys():
		var peer: String = _unlinks[id]
		if _states.get(peer,{}).has(id) and not _retire_pending.has(peer):
			var next: Dictionary = _states[peer].duplicate(true)
			next.erase(id)
			var ended := _publish(peer,next,"unlink-"+id)
			if not ended.ok: return ended
		_unlinks.erase(id)
	for actor: String in _retire_pending.keys():
		if c.actors._actors.has(actor):
			var result := _publish(actor,{},"recipient-retirement-"+actor,{})
			if not result.ok: return result
		else: actor_removed(_scope,actor)
		_retire_pending.erase(actor)
	return {"ok":true}
func disclosed_effects_revision(scope: String, actor: String) -> int:
	if scope != _scope or actor != _core.get_ref().player_actor: return -1
	var clock: Dictionary = _core.get_ref().calendar.query()
	var stamp := [_revision,_core.get_ref().items.inventory_revision() if _live.get(actor,{}).get("equipment",false) else 0,_core.get_ref().magic.book_revision(actor),_core.get_ref().conditions.disclosed_effects_revision(scope,actor),_core.get_ref().object_spells.prepared_projection(),int(clock.timestamp)/1000]
	if stamp != _hud_stamp:
		_hud_stamp = stamp; _hud_revision = (_hud_revision+1)%1000000000
	return _hud_revision
static func hud_label(value: String) -> String:
	return value if value.length() <= HUD_LABEL_LIMIT else value.left(HUD_LABEL_LIMIT-3)+"..."
# Walk expiry cohorts from latest to earliest. A simultaneous expiry cannot
# cover its peers. Only active contributions can replace an expiring benefit.
func warning_losses(records: Dictionary, effective: Array, free_action: bool) -> Dictionary:
	var cohorts := {}
	for id: String in effective:
		var r: Dictionary = records[id]
		if r.model.action == "paralysis" and free_action: continue
		var due := Calendar.MAX if r.get("origin",{}).get("kind") == "equipment" and r.origin.trigger!="molag" else _due(r)
		if not cohorts.has(due): cohorts[due] = []
		cohorts[due].append(r)
	# Strongest-only reserves age while suppressed. Count a genuine
	# resumption only if it survives the same expiration cohort.
	var reserves := {}
	for row: Dictionary in records.values():
		if row.model.stacking != "strongest" or row.model.action in Rules.COUNTERS or row.id in effective: continue
		if row.model.action == "shield" and row.shield.remaining == 0: continue
		var group := group_key(row)
		if not reserves.has(group): reserves[group] = []
		reserves[group].append(row)
	var times := cohorts.keys(); times.sort(); times.reverse()
	var later := {}; var losses := {}
	var level := {}
	for due: int in times:
		var cohort := {}
		for r: Dictionary in cohorts[due]:
			var p: Dictionary = r.model
			var action: String = p.action
			if p.stacking == "strongest" and action not in Rules.COUNTERS:
				var next := -INF
				for row: Dictionary in reserves.get(group_key(r),[]):
					if (row.get("origin",{}).get("kind") == "equipment" and row.origin.trigger!="molag") or _due(row) > due:
						next = maxf(next,comparison_strength(row))
				if next < comparison_strength(r): losses[r.id] = "expires" if next == -INF else "weakens"
				continue
			# Independent pulses, stat contributions, light sources and shield
			# pools are additive. Another source cannot supply their lost amount.
			if action in Rules.PERIODIC or action in ["fortify","shield","light"]:
				losses[r.id] = "expires"; continue
			var keys := [action]
			var strength := 1.0
			if action == "elemental-resistance":
				keys = [action+"/"+p.element]; strength = float(r.power)
			elif action in Rules.COUNTERS:
				keys.clear()
				# A ward limited to one origin or effect cannot cover a broader
				# ward. The wildcard also covers a later narrower comparison.
				for school: String in p.counter.schools:
					for origin: String in p.counter.get("sources",preload("res://scripts/data/counter_rules.gd").ORIGINS):
						var category := action+"/"+school+"/"+origin+"/"
						for effect: String in p.counter.get("effects",["*"]):
							keys.append(category+effect)
							if p.counter.self and action != "spell-resistance": keys.append("self/"+category+effect)
				strength = float(r.power)
				if r.has("counter") and preload("res://scripts/magic/countermagic.gd").live_level(p):
					var c: RefCounted = _core.get_ref()
					if level.is_empty(): level = c.actors.magic_context(_scope,c.player_actor,[])
					if not level.ok: losses[r.id] = "expires"; continue
					strength = HealthMath.scaled(HealthMath.chance(r.counter.chance,int(level.level)),int(r.percentage))
			elif action == "detection":
				var d: Dictionary = p.detector
				keys = [action+"/"+JSON.stringify([d.category,d.filter,d.tags,d.line_of_sight,d.presentations])]
				strength = float(d.range)
			elif p.has("concealment"):
				# A True source can outlast both kinds of attack. Normal cannot
				# cover a source that survives either kind.
				if not p.concealment.break_physical: keys.append(action+"/physical")
				if not p.concealment.break_magic: keys.append(action+"/magic")
				if keys.size() == 3: keys.append(action+"/both")
			elif action in ["levitation","slow-fall","comprehend-languages"]:
				strength = comparison_strength(r)
			elif action == "water-breathing":
				keys = [action+"/"+p.traversal.reserve]
			if action in Rules.COUNTERS and strength <= 0: continue
			var other := false
			for key: String in keys:
				var remaining: float = later.get(key,-INF)
				if action in Rules.COUNTERS:
					remaining = maxf(remaining,later.get(key.left(key.rfind("/")+1)+"*",-INF))
				other = other or remaining > -INF
				if action == "elemental-resistance":
					if strength > 0 and later.get(key,0) < 100: losses[r.id] = "expires"
					cohort[key] = float(cohort.get(key,later.get(key,0)))+strength
				else:
					if remaining < strength: losses[r.id] = "expires"
					cohort[key] = maxf(strength,cohort.get(key,later.get(key,-INF)))
			if other and losses.has(r.id): losses[r.id] = "weakens"
		later.merge(cohort,true)
	return losses
func _lifetime(r: Dictionary, left: int, text: Dictionary) -> String:
	var unit: Dictionary = _span(1,r.model.timing_profile)
	var unit_ms: int = maxi(1,int(unit.get("whole",1)))
	var remaining: int = left/unit_ms+(1 if left%unit_ms > 0 else 0)
	var units := "round" if remaining == 1 else "rounds"
	if r.model.timing_profile.alignment != "shared":
		var seconds: int = left/1000+(1 if left%1000 > 0 else 0)
		if r.model.timing_profile.clock == "gameplay":
			var rate: int = _core.get_ref().calendar.query().rate_units
			var remainder: int = (left%rate)*1000
			seconds = (left/rate)*1000+remainder/rate+(1 if remainder%rate > 0 else 0)
		remaining = seconds
		units = ("gameplay-" if r.model.timing_profile.clock == "gameplay" else "")+("second" if seconds == 1 else "seconds")
	return str(remaining)+" "+text.get(units,units.replace("-"," "))

func _entry_matches(entry: String, fingerprint: String, actor: String, r: Dictionary, part: Dictionary) -> bool:
	var source := {"caster":actor,"selection":{"entry":entry,"fingerprint":fingerprint},"power":{"level":part.get("level",r.origin.level)}}
	return part.source == _source(source,r,r.percentage,r.component)

func _known_spell(actor: String, r: Dictionary, part: Dictionary, origin: Dictionary) -> bool:
	if r.caster != actor or r.origin.kind != "spell": return false
	var c: RefCounted = _core.get_ref()
	if not origin.has("used"):
		# Old v5 sources and indirect casts cannot be presumed identified.
		return c.magic.personal_icon(actor,part.spell,_entry_matches.bind(actor,r,part),true) != null
	return origin.used == "" or c.items.enchantments.known_used_spell(origin.used,part.spell)

func _disclose_portions(groups: Dictionary, spells: Dictionary, actor: String, r: Dictionary, text: Dictionary, label: String, now: int, suppressed: bool) -> void:
	# One effective timer, separately addressable casts. Each group here
	# belongs to one merged timer, so a long spell cannot crowd out another.
	var rows := []
	var index := 0
	for part: Dictionary in r.portions:
		var name: String = text.get("unknown","Magical effect")
		if _known_spell(actor,r,part,part):
			if not spells.has(part.spell): spells[part.spell] = _core.get_ref().magic.definition(part.spell)
			if spells[part.spell].ok: name = spells[part.spell].spell.name
		var end: int = int(part.end)+(1 if int(part.fraction) else 0)
		var queued: bool = index > 0 and r.model.stacking == "extend"
		index += 1
		var lifetime := _lifetime(r,maxi(0,end-now),text)
		if queued: lifetime = text.get("queued","queued, ends in")+" "+lifetime
		rows.append({"id":part.id,"label":hud_label(str(index)+" · "+name),"lifetime":lifetime,
			"effective":not suppressed and not queued,"suppressed":suppressed,"warning":false})
	var key: String = "portions/"+r.id
	groups[key] = {"id":key,"label":hud_label(label+" · "+text.get("shares","Contributions")),"icon":"","compact":false,"components":rows}

func disclosed_effects(scope: String, actor: String, text := {}) -> Dictionary:
	var revision := disclosed_effects_revision(scope,actor)
	if revision < 0: return {}
	var c: RefCounted = _core.get_ref()
	var now: int = c.calendar.query().timestamp
	var records: Dictionary = _states.get(actor,{})
	var effective := effective_ids(records)
	var flags := statuses(actor)
	var groups := {}
	var spells := {}
	# Only assigned art has priority. Even a later component can replace
	# the generic spell symbol. A matching personal choice wins outright.
	var assigned := {}
	var labels := {}
	var current_profiles := {}
	var losses := {}
	var checked_loss := false
	var ids: Array = records.keys(); ids.sort_custom(func(a,b): return int(records[a].order) < int(records[b].order))
	for id: String in ids:
		var r: Dictionary = records[id]
		var equipment: bool = r.origin.kind == "equipment"
		var item_label: String = c.items.enchantments.equipped_label(actor,r.origin.item) if equipment else ""
		if equipment and item_label.is_empty(): continue
		var key: String = r.origin.bundle
		# The first surviving share owns display identity. The original power
		# and stacking source stay with the timer even when that share expires.
		var part: Dictionary = r.portions[0] if r.has("portions") else r
		var origin: Dictionary = part if r.has("portions") else r.origin
		var disclosed := _known_spell(actor,r,part,origin)
		if disclosed and not spells.has(part.spell): spells[part.spell] = c.magic.definition(part.spell)
		disclosed = disclosed and spells[part.spell].ok
		if not groups.has(key):
			var label: String = hud_label(item_label) if equipment else text.get("unknown","Magical effect")
			var icon := DEFAULT_SPELL_ICON if r.origin.kind=="spell" else ""
			groups[key] = {"id":key,"label":label,"icon":icon,"compact":not equipment,"components":[]}
		if disclosed and assigned.get(key,"") != "personal":
			var group: Dictionary = groups[key]
			var spell: Dictionary = spells[part.spell].spell
			var choice: Variant = null
			if origin.get("used","") == "":
				choice = c.magic.personal_icon(actor,part.spell,_entry_matches.bind(actor,r,part))
			if choice != null:
				assigned[key] = "personal"
			elif not assigned.has(key) and _definition_art.get(r.effect,true):
				if D.Icons.choice(spell.icon):
					choice = spell.icon
					assigned[key] = "definition"
				else:
					# An out-of-range source is broken art, not an unassigned spell.
					group.icon = ""
			if group.components.is_empty() or choice != null: group.label = hud_label(spell.name)
			if choice != null: group.icon = "spellbook:"+JSON.stringify(choice)
		if not labels.has(r.effect):
			var read: Dictionary = c.magic.definitions.query(D.DOMAIN,"catalog",r.effect)
			labels[r.effect] = hud_label(read.record.value.label) if read.ok else r.effect.capitalize()
		if equipment:
			var active: bool = id in effective
			var duration: String = text.get("equipped","while equipped")
			var label: String = labels[r.effect]
			if r.origin.trigger=="molag":
				duration = _lifetime(r,maxi(0,_due(r)-now),text)
				label = item_label
			groups[key].components.append({"id":id,"label":label,"lifetime":duration,"effective":active,"suppressed":not active,"warning":false})
			continue
		var left: int = maxi(0,_due(r)-now)
		var lifetime := _lifetime(r,left,text)
		var suppressed: bool = id not in effective or (r.model.action == "paralysis" and flags.free_action)
		var threshold := _span(int(r.model.warning_units),r.model.timing_profile)
		var warning: bool = not suppressed and int(r.model.warning_units)>0 and threshold.ok and left <= int(threshold.whole)+(1 if threshold.fraction else 0)
		if warning:
			if not checked_loss:
				losses = warning_losses(records,effective,flags.free_action)
				checked_loss = true
			warning = losses.has(id)
			if warning: lifetime = text.get(losses[id],losses[id]+" in")+" "+lifetime
		if r.model.action == "shield": lifetime = "%d/%d %s, %s" % [r.shield.remaining,r.shield.starting,text.get("absorption","absorption"),lifetime]
		if r.model.action == "elemental-resistance": lifetime = "%d%% %s, %s" % [r.power,text.get("cancellation","cancellation"),lifetime]
		if r.model.has("timing"):
			if not current_profiles.has(r.effect): current_profiles[r.effect] = _models.get(r.effect,{}).get("timing",r.model.timing)
			if current_profiles[r.effect] != r.model.timing: lifetime += " ("+text.get("saved","saved timing")+")"
		groups[key].components.append({"id":id,"label":labels[r.effect],"lifetime":lifetime,"effective":not suppressed,"suppressed":suppressed,"warning":warning})
		if r.get("portions",[]).size() > 1:
			_disclose_portions(groups,spells,actor,r,text,labels[r.effect],now,suppressed)
	for r: Dictionary in attribute_damage._states.get(actor,{}).values():
		# Condition knowledge controls its own symptoms and labels. Numeric
		# ownership must not disclose a hidden infection through this projection.
		if r.source.kind == "condition": continue
		var key: String = r.source.bundle
		if not groups.has(key): groups[key] = {"id":key,"label":hud_label(r.source.label) if r.source.caster == actor else text.get("unknown","Magical effect"),"icon":DEFAULT_SPELL_ICON if r.source.kind=="spell" else "","compact":true,"components":[]}
		groups[key].components.append({"id":r.id,"label":r.attribute.capitalize(),"lifetime":("+" if r.kind == "bonus" else "−")+str(r.remaining)+("; until source ends" if r.kind == "bonus" else "; healable" if r.healable else "; protected"),"effective":true,"suppressed":false,"warning":false})
	var disclosed: Array = groups.values()
	for action: String in c.object_spells._prepared:
		var r: Dictionary = c.object_spells._prepared[action]
		disclosed.append({"id":r.id,"label":action.capitalize()+" prepared","icon":DEFAULT_SPELL_ICON,"compact":true,"components":[{"id":r.id,"label":action.capitalize(),"lifetime":str(r.charges)+" charge(s); activate a door; Abort Spell cancels","effective":true,"suppressed":false,"warning":false}]})
	var condition_view: Dictionary = c.conditions.disclosed_effects(scope,actor)
	disclosed.append_array(condition_view.get("groups",[]))
	return {"schema":"disclosed-effects-v1","revision":revision,"groups":disclosed}
func _reindex(actor: String) -> void:
	if not _states.has(actor): _live.erase(actor)
	var core: RefCounted = _core.get_ref()
	if actor != core.player_actor and _states.has(actor) and statuses(actor).paralyzed:
		core.movement.falls.checks[actor] = true
	var next := {"advance":Calendar.MAX,"freeze":Calendar.MAX}
	for r: Dictionary in _states.get(actor,{}).values():
		var mode: String = r.model.timing_profile.simulated
		next[mode] = mini(int(next[mode]),_event_due(r))
	if _states.has(actor): _deadlines[actor] = next
	else: _deadlines.erase(actor)
	_next_advance = Calendar.MAX; _next_freeze = Calendar.MAX
	for row: Dictionary in _deadlines.values():
		_next_advance = mini(_next_advance,int(row.advance)); _next_freeze = mini(_next_freeze,int(row.freeze))
func rebuild_index() -> void:
	_live.clear(); _deadlines.clear(); _next_advance = Calendar.MAX; _next_freeze = Calendar.MAX
	for actor: String in _states:
		_refresh_live(actor)
		_reindex(actor)
func time_committed(event: Dictionary) -> void:
	if not _core.get_ref().calendar.timed_notification_current(self,event) or event.get("session") != _scope or event.get("reason") == "eligible-simulation": return
	_core.get_ref().conditions.time_committed(self,event)
	var elapsed: int = int(event.new)-int(event.old)
	for actor: String in _states:
		var moved := false
		for r: Dictionary in _states[actor].values():
			if r.model.timing_profile.simulated == "freeze":
				r.expires_ms += elapsed
				for part: Dictionary in r.get("portions",[]): part.end += elapsed
				if r.has("periodic"): r.periodic.next_ms += elapsed
				moved = true
		if moved: _reindex(actor)
func retire(scope: String) -> void:
	if scope==_scope: _unlinks.clear()
	if scope != _scope: return
	stat_probe.clear()
	calendar_facade.retire()
	_membership_revision = 0
	career.retire()
	utility.retire()
	shields.retire()
	attribute_damage.retire()
	_scope = ""; _states.clear(); _mod_revisions.clear(); _change.clear(); _application.clear(); _expiry.clear(); _serial = 0; _revision = 0
	_removal.clear()
	_publishing = false
	_live.clear(); _deadlines.clear(); _next_advance = Calendar.MAX; _next_freeze = Calendar.MAX
	_retire_pending.clear(); _hud_revision = 0; _hud_stamp = []
	_pulse_dispatch.clear()

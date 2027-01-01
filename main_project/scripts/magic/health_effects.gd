extends RefCounted
## MAGIC's immediate-health receiver. Only genuinely unfinished delivery lives here.
const D = preload("res://scripts/magic/definitions.gd")
const Rules = preload("res://scripts/data/health_effect_rules.gd")
const Pools = preload("res://scripts/magic/resource_effects.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const ID := "builtin.health-effects-v1"
var _core: WeakRef
var _content := -1
var _registry_id := 0
var _policy := {}
var _policy_digest := ""
var _models := {}
var _timed_ids := {} # Only routing. The current timed owner supplies the model.
var _counter_rules := {}
var _fingerprints := {} # At most one string per eligible published effect.
var _counter_id := 0
var _casting_id := 0
var _timed_id := 0
var _pending := {} # Prepared flight or current delivery, released by finish/cancel.
var _active := "" # One synchronous callback; never a completed-action history.
var _busy := false
var faults := {} # Maintained failure fixture only, never content or SAVE.
var rules_probe := {} # Optional aggregate for one fixture tick, in microseconds.
var counter: RefCounted
var transfer: RefCounted
var periodic: RefCounted
var potions := preload("res://scripts/magic/potion_use.gd").new()
signal applied(outcome: Dictionary)
signal resolved(outcome: Dictionary)
func _init(core: RefCounted) -> void:
	_core = weakref(core)
	counter = preload("res://scripts/magic/countermagic.gd").new(self)
	transfer = preload("res://scripts/magic/paired_transfer.gd").new(self)
	periodic = preload("res://scripts/magic/periodic_payload.gd").new(self)
func fail(reason: String) -> Dictionary: return D.fail("health_delivery_recovery",reason)
## Every supported write settles its affected actor at the actual intake/source
## boundary. Derived receivers retain the conservative shell-wide barrier.
func owns_actor_boundaries() -> bool:
	return get_script().resource_path == "res://scripts/magic/health_effects.gd"
func service_binding() -> Dictionary:
	return {"role":"magic-health","owner":"MAGIC","lifetime":"session","ready":true,"required":true,"provider":self,"vital_intake":"magic-health","random_purposes":["magic"],"rest_participant":{"id":"magic-health","version":1,"required":true,"fallback":"block","roles":["guard"]}}
func rest_current(scope: String, version: int) -> bool:
	return version == 1 and _core.get_ref().snapshot().session == scope and _core.get_ref().snapshot().ready
func rest_query(_packet: Dictionary) -> Dictionary:
	var settled: bool = _pending.is_empty() and periodic.work.is_empty() and potions.capture_ready()
	return {"kind":"allowed" if settled else "blocked","revision":1,"reason":"complete" if settled else "restricted","cutoff":-1}
func capture_ready() -> bool:
	if _busy or not _active.is_empty() or not periodic.work.is_empty() or not counter.capture_ready() or not potions.capture_ready(): return false
	if not _core.get_ref().object_spells.capture_ready() or not _core.get_ref().items.utility.capture_ready(): return false
	var flights: Dictionary = _core.get_ref().casting._flights
	for id in _pending:
		if _pending[id].phase != "prepared" or not flights.has(id) or _pending[id].hash != _hash(flights[id].payload): return false
	return true
func _load() -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var registry: RefCounted = c.magic.definitions
	if registry == null:
		_clear_rules()
		return fail("Required health definitions unavailable.")
	var ticket: int = registry.content_ticket()
	if ticket == _content and registry.get_instance_id() == _registry_id: return {"ok":true}
	_clear_rules()
	var read: Dictionary = registry.query(Rules.DOMAIN,"profiles","default")
	if not read.ok: return read
	_policy = read.record.value.value; _policy_digest = Hash.digest(_policy)
	_models.clear()
	_timed_ids.clear()
	_content = ticket
	_registry_id = registry.get_instance_id()
	return {"ok":true}
func model(id: String) -> Dictionary:
	var loaded := _load()
	if not loaded.ok: return loaded
	if _timed_ids.has(id): return _timed_model(id)
	if not _models.has(id):
		var definition: Dictionary = _core.get_ref().magic.definitions.query(D.DOMAIN,"catalog",id)
		if definition.ok and definition.record.value.get("provider")=="magic.morph-self":
			_models[id] = {"action":"morph-self","school":"alteration","family":"identity","recipients":"living-self","save_modifier":0}
			return {"ok":true,"value":_models[id].duplicate()}
		if definition.ok and definition.record.value.get("provider","") in preload("res://scripts/data/object_spell_rules.gd").PROVIDERS: return _core.get_ref().object_spells.model(id)
		if definition.ok and definition.record.value.get("provider","") in D.TIMED_PROVIDERS:
			_timed_ids[id] = true
			return _timed_model(id)
		if definition.ok and definition.record.value.get("provider","") in ["magic.cure-paralysis","magic.dispel-magic","magic.recall"]: return counter.model(id)
		if definition.ok and definition.record.value.get("provider","") in ["magic.condition-poison","magic.condition-disease","magic.condition-cure-poison","magic.condition-cure-disease"]: return _core.get_ref().conditions.model(id)
		if definition.ok and definition.record.value.get("provider","") in ["magic.attribute-drain","magic.attribute-repair","magic.attribute-transfer"]:
			var attribute: Dictionary = _core.get_ref().magic.definitions.query("magic.attribute","profiles",id)
			if not attribute.ok: return attribute
			_models[id] = attribute.record.value.value.duplicate(true); _models[id]["family"] = "attribute"
			return {"ok":true,"value":_models[id].duplicate(true)}
		var read: Dictionary = _core.get_ref().magic.definitions.query(Rules.DOMAIN,"profiles",id)
		if not read.ok or read.record.value.kind != "effect": return fail("Required executable health model unavailable: "+id)
		_models[id] = read.record.value.value.duplicate(true)
		if _models[id].action in ["charm","pacify"]: _models[id]["family"] = "social"
		elif _models[id].has("pool"): _models[id]["family"] = "resource"
	return {"ok":true,"value":_models[id].duplicate(true)}
func _timed_model(id: String) -> Dictionary:
	var timed: RefCounted = _core.get_ref().timed_effects
	if timed == null: return fail("Timed definitions unavailable.")
	var read: Dictionary = timed.model(id)
	# Stock timed models are already detached. A custom reader can change
	# between calls or supply a borrowed dictionary.
	return read if timed.get_script() == preload("res://scripts/magic/timed_effects.gd") else read.duplicate(true)

func prepared_npc_queries() -> bool:
	var c: RefCounted = _core.get_ref()
	return (counter.get_script() == preload("res://scripts/magic/countermagic.gd")
		and c.timed_effects.get_script() == preload("res://scripts/magic/timed_effects.gd")
		and c.timed_effects.utility.get_script() == preload("res://scripts/magic/utility_effects.gd")
		and c.timed_effects.attribute_damage.get_script() == preload("res://scripts/magic/attribute_damage.gd")
		and c.object_spells != null and c.object_spells.get_script() == preload("res://scripts/magic/object_spells.gd")
		and c.object_spells.souls != null and c.object_spells.souls.get_script() == preload("res://scripts/magic/soul_trap.gd")
		and c.items.utility != null and c.items.utility.get_script() == preload("res://scripts/item/magic_utility.gd")
		and c.conditions.get_script() == preload("res://scripts/magic/conditions.gd")
		and c.calendar.get_script() == preload("res://scripts/time/calendar_clock.gd"))

func compatibility(spell: Dictionary) -> Dictionary:
	if rules_probe.is_empty(): return _compatibility(spell,true)
	var began := Time.get_ticks_usec()
	var result := _compatibility(spell,true)
	if not rules_probe.is_empty():
		rules_probe.compatibility_usec += Time.get_ticks_usec()-began
		rules_probe.calls += 1
	return result

func _clear_rules() -> void:
	_counter_rules = {}
	_fingerprints.clear()
	_counter_id = 0
	_casting_id = 0
	_timed_id = 0

## Called after model resolution has checked the issuing registry and ticket.
## Custom policies may be dynamic. Never share their results across calls.
func _published_counter() -> bool:
	if counter.get_instance_id() != _counter_id:
		_clear_rules()
		_counter_id = counter.get_instance_id()
	var registry: RefCounted = _core.get_ref().magic.definitions
	return (get_script().resource_path == "res://scripts/magic/health_effects.gd"
		and counter.get_script() == preload("res://scripts/magic/countermagic.gd")
		and counter._owner.get_ref() == self
		and registry != null and registry.get_script() == preload("res://scripts/data/definition_registry.gd")
		and registry.get_instance_id() == _registry_id and registry.content_ticket() == _content)

func _counter_policy() -> Dictionary:
	var published := _published_counter()
	if published and not _counter_rules.is_empty(): return _counter_rules
	if not rules_probe.is_empty(): rules_probe.reads += 1
	var read: Dictionary = counter.policy()
	if published and read.ok: _counter_rules = read
	return read

## Ordinary single effects have no target-dependent door or practice terms.
## Both owners resolve the same locked publication. Keep their model checks
## and all spell-specific validation outside this reusable fingerprint.
func _can_prepare(id: String) -> bool:
	if not _published_counter(): return false
	var c: RefCounted = _core.get_ref()
	var timed_id: int = c.timed_effects.get_instance_id() if c.timed_effects != null else 0
	var casting_id: int = c.casting.get_instance_id()
	if _casting_id != casting_id or _timed_id != timed_id:
		_fingerprints.clear()
		_casting_id = casting_id
		_timed_id = timed_id
	if c.casting.get_script() != preload("res://scripts/magic/casting.gd") or c.casting._core.get_ref() != c: return false
	if _timed_ids.has(id):
		return c.timed_effects.get_script() == preload("res://scripts/magic/timed_effects.gd") and c.timed_effects._core.get_ref() == c
	return _models.has(id)

## A prospective quote validates all cost models itself. No payload, flight
## or restore consumer needs a compatibility fingerprint for this read.
func quote_support(spell: Dictionary) -> Dictionary:
	if counter.get_script() != preload("res://scripts/magic/countermagic.gd"): return compatibility(spell)
	return _compatibility(spell,false)
func _compatibility(spell: Dictionary, fingerprint: bool) -> Dictionary:
	var loaded := _load()
	if not loaded.ok: return loaded
	var models := {}; var providers := []
	for entry: Dictionary in spell.effects:
		var read := model(entry.effect)
		if not read.ok: return read
		if fingerprint: models[entry.effect] = read.value
		providers.append("magic."+read.value.action if read.value.get("family") in ["object","counter"] else "")
	var supported := D.composition(spell.target,providers)
	if not supported.ok or not fingerprint: return supported
	var key := ""
	if providers.size() == 1 and providers[0] == "" and _can_prepare(spell.effects[0].effect):
		key = spell.effects[0].effect
		if _fingerprints.has(key):
			if not rules_probe.is_empty(): rules_probe.hits += 1
			return {"ok":true,"door":"","fingerprint":_fingerprints[key]}
	var costs: Dictionary = _core.get_ref().casting.effect_cost_signature(spell,"magic.open" in providers or "magic.lock" in providers)
	if not costs.ok: return costs
	var door: String = providers[0].trim_prefix("magic.") if spell.target != "self" and providers.size() == 1 and providers[0] in ["magic.open","magic.lock"] else ""
	# A custom counter can supply its own policy representation.
	var stock: bool = counter.get_script() == preload("res://scripts/magic/countermagic.gd")
	var policy := _counter_policy()
	if stock and not policy.ok: return policy
	var terms := {"schema":Rules.VERSION,"policy":_policy_digest,"models":models,"counter":policy,"costs":costs.fingerprint}
	var digest := Hash.digest_plain(terms) if stock else Hash.digest(terms)
	if not key.is_empty(): _fingerprints[key] = digest
	return {"ok":true,"door":door,"fingerprint":digest}
func actor_eligibility(actor: String, spell: Dictionary) -> Dictionary:
	for entry: Dictionary in spell.effects:
		var read := model(entry.effect)
		if not read.ok: return read
		if read.value.action=="morph-self": return _core.get_ref().actors.forms.may_morph(actor)
		if read.value.action in ["dispel-magic","recall"] and actor != _core.get_ref().player_actor: return D.fail("unsupported_effect_actor","This post-cast choice requires the qualified player self adapter; NPC interaction is unsupported.")
		if read.value.get("family") == "object" and read.value.action != "soul-trap" and actor != _core.get_ref().player_actor: return D.fail("unsupported_effect_actor","Object interactions currently require the actual player adapter.")
		if read.value.get("family") == "object" and read.value.action == "create-item":
			var context: Dictionary = _core.get_ref().object_spells.creation_context(actor,read.value)
			if not context.ok: return context
			if context.choices.is_empty(): return D.fail("unsupported_creation_body","No declared creation choice supports this actor's current body.")
	return {"ok":true}
func _hash(payload: Dictionary) -> String: return Hash.digest_plain(payload)
## Pure AI utility: no defense knowledge, assigned rolls, practice or vital writes.
## Only current supported family applicability is exposed, never hidden defender stats.
func ai_useful(scope: String, caster: String, target: String, spell: Dictionary, purpose: Dictionary, selection: Dictionary = {}) -> Dictionary:
	return grouped_ai_useful(scope,caster,target,spell,purpose,selection,{})

## One callback-free decision for one caster and opponent. Keep self and
## opponent vitals separate. Each spell still checks its own active effects.
func grouped_ai_useful(scope: String, caster: String, target: String, spell: Dictionary, purpose: Dictionary, selection: Dictionary, facts: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if scope != c.snapshot().session or not c.snapshot().ready: return fail("Current AI utility scope required.")
	if not facts.has("power"):
		facts.power = c.actors.magic_context(scope,caster,[])
	if target == caster and not facts.has("self_vital"):
		facts.self_vital = c.actors.vital_projection(scope,target)
	elif target != caster and not facts.has("vital"):
		facts.vital = c.actors.vital_projection(scope,target)
	var power: Dictionary = facts.power
	var vital: Dictionary = facts.self_vital if target == caster else facts.vital
	if not power.ok: return power
	if not vital.ok or vital.zero_health: return {"ok":true,"useful":false}
	if purpose.purpose == "heal-self":
		if caster != target: return {"ok":true,"useful":false}
	var useful := false
	for component in spell.effects.size():
		var entry: Dictionary = spell.effects[component]
		var read := model(entry.effect)
		if not read.ok: return read
		var safe := validate_component(entry,int(power.level))
		if not safe.ok: return {"ok":true,"useful":false}
		var p: Dictionary = read.value
		if p.get("family") == "object":
			if p.action == "soul-trap" and purpose.purpose == "harm":
				var applicable: Dictionary = c.object_spells.souls.ai_useful(caster,target,entry,p,int(power.level),selection,component)
				if not applicable.ok: return applicable
				useful = useful or applicable.useful
			continue
		if purpose.purpose == "heal-self" and p.action in ["heal","regeneration"]:
			var pool: String = Pools.pool(p)
			var minimum: int = int(purpose.get("missing_health",1)) if pool == "health" else 1
			if int(vital.maximum[pool])-int(vital.current[pool]) < minimum or int(vital.current[pool])*100 >= int(vital.maximum[pool])*int(purpose.get("below_percent",100)): continue
		if (p.recipients == "living-self" and caster != target) or (p.recipients == "living-others" and caster == target): continue
		if entry.settings.has("chance") and Math.chance(entry.settings.chance,int(power.level)) == 0: continue
		if p.get("family") == "condition":
			var applicable: Dictionary = c.conditions.ai_useful(caster,target,entry,purpose)
			if not applicable.ok: return applicable
			useful = useful or applicable.useful
			continue
		if p.get("family") == "attribute":
			var magnitude: Dictionary = entry.settings.magnitude
			if Math.magnitude(magnitude,int(power.level),int(magnitude.base_max),int(magnitude.plus_max)) == 0: continue
			if p.action in ["drain-attribute","transfer-attribute"] and purpose.purpose == "harm":
				var available: Dictionary = c.timed_effects.attribute_damage.drain_available(target,p)
				if not available.ok: return available
				useful = useful or available.available
			if p.action == "heal-attribute" and caster == target and purpose.purpose == "buff-self":
				for damage: Dictionary in c.timed_effects.attribute_damage._states.get(target,{}).values():
					if damage.kind == "damage" and damage.healable and damage.attribute == p.attribute: useful = true
			continue
		if read.value.get("family") == "timed":
			if int(safe.units) == 0: continue
			if entry.settings.has("magnitude") and p.cap_bonus == 0:
				var maximum: Dictionary = entry.settings.magnitude
				if Math.magnitude(maximum,int(power.level),int(maximum.base_max),int(maximum.plus_max)) == 0: continue
			var source := {} if selection.is_empty() else {"caster":caster,"selection":selection,"power":power}
			var timed: Dictionary = c.timed_effects.ai_useful(scope,caster,target,entry,purpose,source,component)
			if not timed.ok: return timed
			useful = useful or timed.useful
			continue
		if p.get("family") in ["counter","social"]:
			if p.action == "cure-paralysis":
				for r: Dictionary in c.timed_effects._states.get(target,{}).values():
					if r.model.action == "paralysis": useful = true
			elif p.get("family") == "social":
				var eligible: Dictionary = c.timed_effects.utility.social_eligible(target,p)
				if not eligible.ok: return eligible
				useful = useful or (eligible.eligible and not c.sensing.protects(target,caster))
			continue
		if p.action == "disintegrate":
			if purpose.purpose == "harm": useful = true
			continue
		# The whole executable bundle must be safe, even when an earlier component
		# is useful. Do not select a mixed spell that preparation would reject.
		if not entry.settings.has("magnitude") or not Math.magnitude_bound(entry.settings.magnitude,int(power.level)): return {"ok":true,"useful":false}
		if p.action not in (["heal"] if purpose.purpose == "heal-self" or (purpose.purpose == "buff-self" and caster == target and Pools.pool(p) != "health") else ["damage","transfer"] if purpose.purpose == "harm" else []): continue
		if p.action == "heal" and int(vital.current[Pools.pool(p)]) >= int(vital.maximum[Pools.pool(p)]): continue
		if p.action in ["damage","transfer"] and int(vital.current[Pools.pool(p)]) == 0: continue
		var m: Dictionary = entry.settings.magnitude
		if Math.magnitude(m,int(power.level),int(m.base_max),int(m.plus_max)) > 0: useful = true
	return {"ok":true,"useful":useful}
## Structural recipient check. No immunity, saving throw or effect startup.
func potentially_addresses(scope: String, caster: String, target: String, spell: Dictionary, policy: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var relation: Dictionary = c.sensing.spell_relation(scope,caster,target)
	if not relation.ok: return relation
	for entry: Dictionary in spell.effects:
		var read := model(entry.effect)
		if not read.ok: return read
		var profile: Dictionary = read.value
		if not _allowed(caster,target,entry.effect,profile,policy,relation.relation): continue
		if profile.action=="soul-trap" and not c.object_spells.souls.eligible(target,profile).eligible: continue
		if profile.get("family")=="social":
			var social: Dictionary = c.timed_effects.utility.social_eligible(target,profile)
			if not social.ok: return social
			if not social.eligible: continue
		return {"ok":true,"eligible":true}
	return {"ok":true,"eligible":false}

func _allowed(caster: String, target: String, effect: String, profile: Dictionary, policy: Dictionary, relation: String) -> bool:
	if profile.recipients=="living-self" and target!=caster: return false
	if profile.recipients=="living-others" and target==caster: return false
	var c: RefCounted = _core.get_ref()
	if profile.action in c.timed_effects.Rules.TRAVERSAL and target!=c.player_actor: return false
	return preload("res://scripts/data/spell_delivery.gd").accepts(policy,relation,effect)

const CounterPolicy = preload("res://scripts/magic/countermagic.gd")
const Local = preload("res://scripts/magic/local_delivery.gd")
static func delivery_key(ticket: Dictionary) -> String:
	return ticket.get("return_id",ticket.get("cast",""))
func _ticket(payload: Dictionary) -> Dictionary:
	var ticket := {"session":payload.session,"cast":payload.cast,"receiver":ID}
	if payload.has("event"): ticket["event"] = payload.event
	if payload.has("return_path"): ticket["return_id"] = Local.key(payload.return_path)
	return ticket
func delivery_prepare(payload: Dictionary, delivery: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _busy or payload.get("controlled") != false or payload.get("receiver") != ID or not c.casting.effect_request_current(payload): return fail("Exact current production casting payload required.")
	return _prepare(payload,delivery)
func _prepare(payload: Dictionary, delivery: Dictionary) -> Dictionary:
	var compatible := compatibility(payload.selection.settings)
	if not compatible.ok or compatible.fingerprint != payload.get("effect_rules"): return fail("Required effect rules changed or are unavailable.")
	if not D.N.integer(payload.power.get("level"),1,1000000) or not D.keys(payload.get("payment"),["cost","debit"]) or not D.N.integer(payload.payment.cost,0,Math.LIMIT) or not D.N.integer(payload.payment.debit,0,payload.payment.cost): return fail("Captured power and actual payment required.")
	for entry: Dictionary in payload.selection.settings.effects:
		var checked := validate_component(entry,int(payload.power.level))
		if not checked.ok: return checked
	var ticket := _ticket(payload)
	var id := delivery_key(ticket)
	if _pending.has(id):
		return {"ok":true,"ticket":ticket} if _pending[id].ticket == ticket and _pending[id].hash == _hash(payload) else fail("Changed prepared delivery identity.")
	_pending[id] = {"ticket":ticket,"hash":_hash(payload),"door":compatible.door,"budget":int(payload.get("budget",payload.payment.debit)),"phase":"prepared","kind":delivery.kind,"target":0,"entry":0,"current":{},"outcome":{}}
	return {"ok":true,"ticket":ticket}
func delivery_restore(ticket: Dictionary, payload: Dictionary, flight: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _busy or ticket != _ticket(payload) or not c.casting.effect_restore_current(payload): return fail("Exact native released-flight reconstruction required.")
	return _prepare(payload,flight)
func delivery_commit(ticket: Dictionary, payload: Dictionary, delivery: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var state: Dictionary = _pending.get(delivery_key(ticket),{})
	if _busy or state.is_empty() or state.ticket != ticket or state.hash != _hash(payload) or not c.casting.effect_request_current(payload): return fail("Current exact prepared effect delivery required.")
	if state.phase == "done": return {"ok":true,"budget":state.budget}
	if not delivery.get("targets") is Array or not delivery.get("origin") is Array: return fail("Checked frozen recipient delivery required.")
	if state.phase == "prepared":
		state["delivery"] = delivery.duplicate(true); state.phase = "running"
	elif state.delivery != delivery: return fail("An unfinished impact cannot reacquire or change recipients.")
	_busy = true; _active = delivery_key(ticket)
	var result: Variant = _run(state,payload)
	_busy = false; _active = ""
	if result is Dictionary and result.get("ok",false): result["budget"] = state.budget
	return result if result is Dictionary else fail("Effect callback failed; retain the exact current phase.")
func _run(state: Dictionary, payload: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var spell: Dictionary = payload.selection.settings
	if not state.door.is_empty():
		var settled: Dictionary = c.object_spells.direct(self,payload,state.door,state.delivery.get("door",{}),state.current)
		if not settled.ok: return settled
		_finish(state)
		return {"ok":true}
	while state.target < state.delivery.targets.size():
		if payload.session != c.snapshot().session or _pending.get(_active) != state: return fail("The effect delivery's scope retired.")
		var target: String = state.delivery.targets[state.target]
		# Drinking validates the living actor and selected unit through CHAR
		# and ITEM. No spatial sweep or spell contact is involved.
		if payload.has("return_path") and state.current.is_empty():
			var path: Dictionary = payload.return_path
			state.entry = int(path.component)
			state.current = {"phase":"applicability","operation":"effect-"+Hash.digest_plain([_active,target]),"target":target,"sender":path.sender,"reflector":path.sender,"bounces":int(path.bounces)}
		if state.entry == 0 and state.current.is_empty() and not payload.has("potion") and state.delivery.get("kind") != "trap" and not payload.has("contact"):
			var contact: Dictionary = c.casting.world.recipient_current(payload.caster,state.delivery,target)
			if not contact.ok: return contact
			if not contact.eligible or contact.get("person",false): state.target += 1; continue
		while state.entry < spell.effects.size():
			var entry: Dictionary = spell.effects[state.entry]
			if state.current.is_empty():
				state.current = {"phase":"applicability","operation":"effect-"+Hash.digest_plain([payload.cast,payload.get("event",0),state.target,state.entry]),"target":target}
			if not state.has("feedback"):
				# Area membership and concealed recipients are not public hit lists.
				var observed: bool = target == c.player_actor
				if not observed and payload.caster == c.player_actor and spell.target in ["touch","projectile"]:
					observed = not c.timed_effects.utility.concealment(target).values().has(true)
				state["feedback"] = {"observed":observed}
			var result := _entry(state,payload,entry)
			if not result.ok: return result
			if result.get("redirect",false): continue
			var resolution := {"session":payload.session,"cast":payload.cast,"caster":payload.caster,"target":state.current.get("target",target),"effect":entry.effect,"kind":result.get("kind","applied")}
			resolution.merge(state.feedback)
			state.erase("feedback")
			if result.has("reason"): resolution["reason"] = result.reason
			state.current.clear(); state.entry += 1
			resolved.emit(resolution)
			if payload.has("return_path") or result.get("terminal",false): state.entry = spell.effects.size()
			if c.snapshot().status == "dead":
				_finish(state)
				return {"ok":true,"kind":"session-terminal"}
		state.target += 1; state.entry = 0
	_finish(state)
	return {"ok":true}
func _finish(state: Dictionary) -> void:
	state.erase("delivery"); state.erase("current"); state.erase("outcome")
	state.phase = "done"
func _entry(state: Dictionary, payload: Dictionary, entry: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var work: Dictionary = state.current
	var spell: Dictionary = payload.selection.settings
	var read := model(entry.effect)
	if not read.ok: return read
	var profile: Dictionary = read.value
	if work.phase == "applicability":
		state.feedback["recipient"] = work.target
		state.feedback["action"] = profile.action
		var actor: Dictionary = c.actors.vital_projection(payload.session,work.target)
		if not actor.ok:
			var contact: Dictionary = c.casting.world.recipient_current(payload.caster,state.delivery,work.target)
			if contact.ok and not contact.eligible: return {"ok":true,"kind":"recipient-retired"}
			return actor
		if state.delivery.has("profile") and not work.has("reflector") and not actor.zero_health:
			var relation: Dictionary = c.sensing.spell_relation(payload.session,payload.caster,work.target)
			if not relation.ok: return relation
			if not _allowed(payload.caster,work.target,entry.effect,profile,state.delivery.profile,relation.relation): return {"ok":true,"kind":"ineligible"}
		if actor.zero_health or (profile.recipients == "living-self" and work.target != payload.caster) or (profile.recipients == "living-others" and work.target == payload.caster): return {"ok":true,"kind":"ineligible"}
		if profile.action in c.timed_effects.Rules.TRAVERSAL and work.target != c.player_actor: return {"ok":true,"kind":"unsupported-actor-traversal"}
		var defender: Dictionary = c.actors.magic_defender(payload.session,work.target,_policy)
		if not defender.ok: return defender
		var rules := _counter_policy()
		if not rules.ok: return rules
		if Math.hard_immune(defender,profile.action) and CounterPolicy.permits(rules.value,payload,entry.effect,"immunity"): return {"ok":true,"kind":"immune"}
		if profile.action == "paralysis" and c.timed_effects.statuses(work.target).free_action: return {"ok":true,"kind":"protected"}
		if profile.get("family") == "social":
			var eligible: Dictionary = c.timed_effects.utility.social_eligible(work.target,profile)
			if not eligible.ok: return eligible
			if not eligible.eligible: return {"ok":true,"kind":"ineligible"}
		if profile.get("family") == "object" and profile.action == "soul-trap":
			var eligible: Dictionary = c.object_spells.souls.eligible(work.target,profile)
			if not eligible.ok: return eligible
			if not eligible.eligible: return {"ok":true,"kind":"ineligible"}
		if profile.get("family") == "condition":
			var eligible: Dictionary = c.conditions.eligible(payload,entry,work.target)
			if not eligible.ok: return eligible
			if not eligible.eligible: return {"ok":true,"kind":"ineligible"}
		work["defender"] = defender
		# The native poison ward represents DFU's compound DiseaseOrPoison
		# element. Exposure classification is independent of a spell's visuals.
		var ward_element: String = "poison" if profile.get("family") == "condition" and profile.action in ["poison","disease"] and profile.get("save_type") in ["poison","disease"] else spell.element
		work["elemental_chance"] = c.timed_effects.elemental_chance(work.target,ward_element)
		work.phase = "defenses"
	if work.phase == "defenses":
		var began := Time.get_ticks_usec() if not rules_probe.is_empty() else 0
		var policy := _counter_policy()
		if began and not rules_probe.is_empty():
			rules_probe.defense_usec += Time.get_ticks_usec()-began
			rules_probe.defenses += 1
		if not policy.ok: return policy
		if not work.has("defense_index"): work.defense_index = 0
		while int(work.defense_index) < policy.value.order.size():
			if payload.has("potion") and not payload.potion[policy.value.order[work.defense_index]]:
				work.defense_index += 1
				continue
			var intercepted: Dictionary = counter.intercept(state,payload,entry,profile,policy.value.order[work.defense_index],policy.value)
			if not intercepted.ok: return intercepted
			work.defense_index += 1
			if intercepted.kind == "resistance": return {"ok":true,"kind":"resisted"}
			if intercepted.kind == "absorption":
				if intercepted.amount == 0: return {"ok":true,"kind":"absorbed"}
				work["action"] = "recover"; work["pool"] = "magicka"; work["amount"] = intercepted.amount; work["raw"] = intercepted.amount; work["percentage"] = 100; work["absorbed"] = true; work["resolution"] = "absorbed"; work.phase = "intake"
				break
			if intercepted.kind == "reflection":
				work.phase = "reflect"
				break
		if work.phase == "defenses": work.phase = "chance"
	if work.phase == "return-launched": return {"ok":true,"kind":"reflected"}
	if work.phase == "reflect":
		if payload.has("trap"): return {"ok":true,"kind":"reflected"} # No living caster at the trap.
		state.feedback["reflected"] = true
		var destination: String = work.get("sender",payload.caster)
		if _fault("missing_return_provider") or not c.actors._actors.has(destination):
			if destination in c.enemies.sensory_roster(payload.session) or (destination == c.player_actor and c.snapshot().status == "alive"): return fail("A valid reflected recipient lacks its required CHAR effect/resource provider.")
			return {"ok":true,"kind":"reflection-dissipated"}
		var recipient: Dictionary = c.actors.vital_projection(payload.session,destination)
		if not recipient.ok: return recipient
		if recipient.zero_health: return {"ok":true,"kind":"reflection-dissipated"}
		var rules := _counter_policy()
		if not rules.ok: return rules
		if rules.value.has("physical_return") and payload.selection.has("schema") and c.casting.cast_id(payload.cast,c.casting._serial):
			var launched := Local.launch_return(c.casting,state,payload,destination,rules.value.physical_return)
			if not launched.ok or launched.kind != "reflected": return launched
			work.phase = "return-launched"
			if _fault("after_return"): return fail("Return launch awaits acknowledgement.")
			return launched
		var prior: String = work.target; var bounces := int(work.get("bounces",0))+1; var operation: String = work.operation
		work.clear(); work.merge({"phase":"applicability","operation":"effect-"+Hash.digest_plain([operation,bounces]),"target":destination,"sender":prior,"bounces":bounces,"reflector":prior})
		return {"ok":true,"redirect":true}
	if work.phase == "chance":
		# Timed POWERS consume Chance as captured strength at admission.
		# Only ordinary on-cast checks take a roll here.
		if (not payload.has("potion") or payload.potion.on_cast_chance) and entry.settings.has("chance") and CounterPolicy.permits(_counter_policy().value,payload,entry.effect,"chance") and profile.action not in c.timed_effects.Rules.POWERS and profile.action not in ["dispel-magic","identify","soul-trap","banish"]:
			var rolled := _roll(1,100)
			if not rolled.ok: return rolled
			work["chance"] = {"roll":rolled.value,"percent":Math.chance(entry.settings.chance,int(payload.power.level))}
			if rolled.value > work.chance.percent: return {"ok":true,"kind":"chance-failed"}
		work.phase = "save"
	if work.phase == "save":
		var percentage := 100
		var saving: bool = spell.target != "self" or (profile.get("family") == "condition" and profile.action in ["poison","disease"])
		if payload.has("potion"): saving = payload.potion.effect_save
		if saving:
			if int(work.elemental_chance) > 0 and not work.has("elemental_roll"):
				var rolled := _roll(1,100)
				if not rolled.ok: return rolled
				work["elemental_roll"] = rolled.value
			if work.has("elemental_roll") and int(work.elemental_roll) <= int(work.elemental_chance): return {"ok":true,"kind":"resisted"}
		if saving and CounterPolicy.permits(_counter_policy().value,payload,entry.effect,"save"):
			var save_bit := save_flags(profile,spell.element)
			var saved := Math.save_score(work.defender,save_bit,_policy.save,int(profile.save_modifier))
			if saved.early: percentage = 0
			else:
				var rolled := _roll(1,100)
				if not rolled.ok: return rolled
				work["save_roll"] = rolled.value
				percentage = Math.retained(int(saved.score),int(rolled.value),int(_policy.save.margin))
		work["percentage"] = percentage
		if percentage == 0:
			state.feedback["defense"] = "save" if work.has("save_roll") else "immune"
			return {"ok":true,"kind":"resisted"}
		work.phase = "base"
		if profile.action == "disintegrate":
			# Binary RULE-017 admission. CHAR drains exactly current health after
			# settlement, through normal lethal resolution, without a damage pulse.
			work["pool"] = "health"; work["action"] = "drain"; work.phase = "intake"
		if profile.get("family") in ["counter","social","condition","object","identity"]: work.phase = "social-intake"
		if profile.get("family") == "timed":
			if profile.action == "comprehend-languages":
				work["raw"] = Math.language_score(entry.settings.chance,int(payload.power.level))
				work["amount"] = work.raw; work.phase = "timed-intake"
			elif profile.action in c.timed_effects.Rules.POWERS:
				work["raw"] = Math.chance(entry.settings.chance,int(payload.power.level)); work["amount"] = Math.scaled(int(work.raw),percentage); work.phase = "timed-intake"
			var probe: Dictionary = payload.duplicate(); probe["target"] = work.target
			var incumbent: Dictionary = c.timed_effects.incumbent(probe,entry,percentage,int(state.entry))
			if profile.action != "shield" and profile.action not in c.timed_effects.Rules.POWERS and not incumbent.is_empty() and profile.stacking in ["extend","refresh"]:
				work["raw"] = int(incumbent.power); work["amount"] = int(incumbent.power); work.phase = "timed-intake"
			elif profile.action not in c.timed_effects.Rules.POWERS and not entry.settings.has("magnitude"):
				work["raw"] = 1; work["amount"] = 1; work.phase = "timed-intake"
	if work.phase == "base":
		var rolled := _roll(int(entry.settings.magnitude.base_min),int(entry.settings.magnitude.base_max))
		if not rolled.ok: return rolled
		work["base"] = rolled.value; work.phase = "increase"
	if work.phase == "increase":
		var rolled := _roll(int(entry.settings.magnitude.plus_min),int(entry.settings.magnitude.plus_max))
		if not rolled.ok: return rolled
		work["raw"] = Math.magnitude(entry.settings.magnitude,int(payload.power.level),int(work.base),int(rolled.value))
		if state.delivery.has("weights"):
			var recipient: String = state.delivery.targets[state.target]
			work.raw = floori(float(work.raw)*float(state.delivery.weights[recipient]))
		work["amount"] = Math.scaled(int(work.raw),int(work.percentage)); work["action"] = profile.action; work["pool"] = Pools.pool(profile); work.phase = "intake"
		if profile.get("family") == "attribute":
			work["pool"] = profile.attribute; work["unit"] = "attribute-points"; work["requested"] = int(work.raw); work.phase = "transfer-intake" if profile.action == "transfer-attribute" else "attribute-intake"
		elif profile.get("family") != "timed":
			var converted: Dictionary = Pools.to_intake(int(work.amount),profile)
			var requested: Dictionary = Pools.to_intake(int(work.raw),profile)
			if not converted.ok: return converted
			if not requested.ok: return requested
			work.amount = converted.amount; work["requested"] = requested.amount; work["unit"] = converted.unit
			if profile.action == "transfer": work.phase = "transfer-intake"
		if profile.get("family") == "timed": work.phase = "timed-intake"
	if work.phase == "transfer-intake":
		if not work.has("pair"): work["pair"] = {}
		var transferred: Dictionary = transfer.run(payload,entry,profile,work.target,work.operation,int(work.amount),work.pair)
		if not transferred.ok: return transferred
		if transferred.kind != "applied": return transferred
		work["action"] = "drain-attribute" if profile.get("family") == "attribute" else "damage"; work["result"] = {"applied":transferred.actual,"utility":true,"phase":"dead" if transferred.death else "committed"}
		work["settlement"] = transferred.settlement; work["transfer_result"] = transferred; work["resolution"] = "transferred"; work.phase = "consequence"
	if work.phase == "attribute-intake":
		var boundary: Dictionary = c.provider.magic_actor_boundary({"session":payload.session,"actor":work.target})
		if not boundary.ok: return boundary
		var applied: Dictionary = c.timed_effects.attribute_damage.repair_spell(payload,entry,work.operation,work.target,int(work.amount)) if profile.action == "heal-attribute" else c.timed_effects.attribute_damage.apply_spell(payload,entry,work.operation,work.target,int(work.amount))
		if not applied.ok: return applied
		work["settlement"] = {"terminal":applied.get("terminal",false),"interrupted":applied.get("interrupted",false)}
		work["result"] = {"applied":applied.actual,"utility":true}; work["resolution"] = applied.get("kind","applied"); work.phase = "consequence"
	if work.phase == "social-intake":
		var accepted: Dictionary
		if profile.get("family") == "counter": accepted = counter.apply(payload,entry,work.target,work.operation)
		elif profile.get("family") == "identity": accepted = c.actors.forms.morph(payload,work.operation)
		elif profile.get("family") == "object": accepted = c.object_spells.apply(payload,entry,work.target,work.operation,int(state.entry))
		elif profile.get("family") == "condition": accepted = c.conditions.apply(payload,entry,work.target,work.operation)
		else: accepted = c.timed_effects.utility.social_apply(payload,entry,work.target,work.operation)
		if not accepted.ok: return accepted
		if profile.get("family") == "object":
			work["accepted"] = int(accepted.actual) > 0
			work["hostile"] = profile.action in ["soul-trap","banish"]
		if profile.get("family") == "condition":
			work["settlement"] = {"terminal":accepted.get("terminal",false),"interrupted":accepted.get("interrupted",false)}
			work["accepted"] = accepted.get("accepted",accepted.actual > 0)
			work["hostile"] = accepted.get("hostile",true)
		work["action"] = profile.action; work["pool"] = "none"; work["raw"] = 1; work["amount"] = 1
		work["result"] = {"applied":accepted.actual,"utility":true}; work["resolution"] = accepted.kind; work.phase = "consequence"
		if _fault("after_utility_intake"): return fail("Assigned utility result awaits its exact acknowledgement.")
	if work.phase == "timed-intake":
		work["action"] = profile.action; work["pool"] = Pools.pool(profile) if profile.action in c.timed_effects.Rules.PERIODIC else profile.attribute
		var admitted: Dictionary = c.timed_effects.admit(self,payload,entry,work.target,int(work.amount),int(work.percentage),work.operation,int(state.entry),int(work.raw))
		if not admitted.ok: return admitted
		if _fault("after_timed_intake"): return fail("Assigned timed application awaits its exact acknowledgement.")
		work["accepted"] = admitted.get("accepted",false)
		if profile.action in c.timed_effects.Rules.PERIODIC:
			work["settlement"] = {"terminal":admitted.get("terminal",false),"interrupted":admitted.get("interrupted",false)}
			var consumed: Dictionary = c.timed_effects.release_application(self,work.operation)
			if not consumed.ok: return consumed
			if profile.action != "damage-over-time":
				state.feedback["health_start"] = work.pool == "health" and admitted.get("started",false)
				work.clear(); work.phase = "done"; work.resolution = admitted.kind
				return {"ok":true,"kind":admitted.kind}
			# An accepted hostile source application (including duration extension)
			# is distinct from its initial/later health pulses. Retain one consequence
			# until NPC/source consumers release it; it is not another health cue.
			var source_raw: Dictionary = Pools.to_intake(int(work.raw),profile)
			var source_amount: Dictionary = Pools.to_intake(int(work.amount),profile)
			if not source_raw.ok: return source_raw
			if not source_amount.ok: return source_amount
			work["requested"] = source_raw.amount; work.amount = source_amount.amount; work["unit"] = source_amount.unit
			work["source_admission"] = true
			work["result"] = {"applied":admitted.actual,"utility":true,"kind":admitted.kind}
		else: work["result"] = {"applied":admitted.actual,"timed":true,"kind":admitted.kind}
		work["resolution"] = admitted.kind; work.phase = "consequence"
	if work.phase == "intake":
		if not work.has("request"):
			var boundary: Dictionary = c.provider.magic_actor_boundary({"session":payload.session,"actor":work.target})
			if not boundary.get("ok",false): return boundary
			var vital: Dictionary = c.actors.vital_projection(payload.session,work.target)
			if not vital.ok: return vital
			if vital.zero_health: return {"ok":true,"kind":"recipient-died"}
			if profile.action == "disintegrate" and not work.get("absorbed",false):
				work["raw"] = vital.current.health; work["amount"] = vital.current.health
			var cause: String = "potion" if payload.has("potion") else "spell-"+spell.element
			work["request"] = {"schema":"vital-intake-v1","session":payload.session,"actor":work.target,"caller":"magic-health","operation":work.operation,"content":vital.content,"revision":vital.revision,"action":work.action,"pool":work.pool,"unit":work.get("unit","points"),"amount":work.amount,"attribution":{"source":payload.caster,"cause":cause,"component":entry.effect}}
		var admission: Dictionary = resource_admit(work.request)
		if not admission.ok: return admission
		if not admission.allowed: return {"ok":true,"kind":"ineligible","reason":admission.get("reason","Resource operation unsupported for this actor.")}
		var applied_result: Dictionary = c.actors.vital_intake(self,work.request)
		if payload.session != c.snapshot().session or _pending.get(_active) != state: return fail("The committed effect's scope retired.")
		if not applied_result.get("ok",false): return applied_result
		if _fault("after_intake"): return fail("Committed intake awaits exact-result recovery.")
		work["result"] = applied_result; work.phase = "resource-settle"
		if work.get("absorbed",false) and work.target == payload.caster: state.budget = maxi(0,int(state.budget)-int(work.amount))
	if work.phase == "resource-settle":
		var settled: Dictionary = resource_settle(work.request,work.result)
		if not settled.ok: return settled
		work["settlement"] = settled; work.phase = "consequence"
	if work.phase == "consequence":
		var event := {"session":payload.session,"operation":work.operation,"cast":payload.cast,"caster":payload.caster,"target":work.target,"effect":entry.effect,"element":spell.element,"action":work.action,"pool":work.pool,"requested":work.get("requested",work.raw),"modified":work.amount,"actual":work.result.applied,"death":work.result.get("phase") == "dead","absorbed":work.get("absorbed",false),"reflector":work.get("reflector",""),"return_count":work.get("bounces",0)}
		event["unit"] = work.get("unit","internal-64" if work.pool == "fatigue" else "points")
		if work.has("settlement"): event["settlement"] = work.settlement.duplicate(true)
		# A committed Shield debit is real damage to protection even when
		# health loss is zero. Spell Absorption intercepts before this step.
		var shield_loss: int = work.result.get("shield",{}).get("absorbed",0)
		event["accepted"] = work.get("accepted",int(event.actual) > 0 or shield_loss > 0)
		if work.has("hostile"): event["hostile"] = work.hostile
		if work.has("transfer_result"):
			event["transfer"] = true; event["receiver"] = payload.caster; event["gain"] = work.transfer_result.gain; event["receiver_kind"] = work.transfer_result.receiver_kind
		if work.get("source_admission",false): event["source_admission"] = true; event["accepted"] = work.accepted
		state.outcome = event
		if not c.provider.has_method("magic_effect_outcome"): return fail("Required attributed spell outcome consumer unavailable.")
		var notified: Dictionary = c.provider.magic_effect_outcome(event.duplicate(true))
		if not notified.get("ok",false): return notified
		work.phase = "release"
	if work.phase == "release" and work.result.get("utility",false):
		if profile.get("family") == "attribute" and profile.action != "transfer-attribute":
			var released: Dictionary = c.timed_effects.attribute_damage.release(self,work.operation)
			if not released.ok: return released
		if profile.get("family") == "condition":
			var released: Dictionary = c.conditions.release(work.operation)
			if not released.ok: return released
		if profile.get("family") == "object":
			var released: Dictionary = c.object_spells.release(self,work.operation)
			if not released.ok: return released
		var kind: String = work.get("resolution","applied")
		_released(work,kind)
	if work.phase == "release":
		if work.result.get("timed",false):
			var consumed: Dictionary = c.timed_effects.release_application(self,work.operation)
			if not consumed.ok: return consumed
			var kind: String = work.get("resolution","applied")
			_released(work,kind)
	if work.phase == "release":
		if work.result.get("phase") != "dead" and not work.get("acknowledged",false):
			var acknowledged: Dictionary = c.actors.acknowledge_vital(self,work.request)
			if not acknowledged.ok: return acknowledged
			work["acknowledged"] = true
		var released: Dictionary = c.actors.release_vital(self,work.request)
		if not released.ok: return released
		_released(work,work.get("resolution","applied"))
	if work.phase == "reaction-release":
		var released: Dictionary = c.provider.release_magic_effect_outcome(state.outcome.duplicate(true))
		if not released.get("ok",false): return released
		work.phase = "notice"
	if work.phase == "notice":
		if not state.outcome.get("source_admission",false): applied.emit(state.outcome.duplicate(true))
		state.outcome = {}; work.phase = "done"
	return {"ok":true,"kind":work.get("resolution","applied"),"terminal":work.get("flow",{}).get("terminal",false),"interrupted":work.get("flow",{}).get("interrupted",false)}
func _released(work: Dictionary, kind: String) -> void:
	var flow: Dictionary = work.get("settlement",{}).duplicate(true)
	work.clear(); work["phase"] = "reaction-release"; work["resolution"] = kind
	if not flow.is_empty(): work["flow"] = flow
func resource_admit(request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if request.pool != "fatigue" or request.action not in ["damage","drain"]: return {"ok":true,"allowed":true}
	if not c.provider.has_method("magic_resource_admit"): return fail("The real fatigue-depletion eligibility provider is required.")
	return c.provider.magic_resource_admit(request.duplicate(true))
func resource_settle(request: Dictionary, result: Dictionary) -> Dictionary:
	if not result.get("transition_pending",false): return {"ok":true,"terminal":result.get("phase") == "dead","interrupted":false}
	var c: RefCounted = _core.get_ref()
	if not c.provider.has_method("magic_resource_settle"): return fail("Required fatigue consequence settlement provider unavailable.")
	return c.provider.magic_resource_settle(request.duplicate(true),result.duplicate(true))
func resource_request_current(request: Dictionary) -> bool:
	var work: Dictionary = _pending.get(_active,{}).get("current",{})
	return transfer.resource_current(request) or periodic.resource_current(request) or (_busy and work.get("request") == request and work.get("phase") in ["intake","resource-settle"])
func attribute_operation_current(operation: String, target: String, amount: int, action: String) -> bool:
	if transfer.attribute_current(operation,target,amount,action): return true
	var work: Dictionary = _pending.get(_active,{}).get("current",{})
	return _busy and work.get("phase") == "attribute-intake" and work.get("operation") == operation and work.get("target") == target and work.get("amount") == amount and work.get("action") == action
func _roll(low: int, high: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var source: Dictionary = c.randomness.source(c.snapshot().session,self,"magic")
	if not source.ok: return source
	var result: Dictionary = source.source.bounded(high-low+1)
	return {"ok":true,"value":low+int(result.value)} if result.ok else result
func validate_component(entry: Dictionary, level: int) -> Dictionary:
	var read := model(entry.effect)
	if not read.ok: return read
	if entry.settings.has("magnitude") and (not Math.magnitude_bound(entry.settings.magnitude,level) or (read.value.get("family") != "attribute" and not Pools.magnitude_bound(entry,level,read.value))): return fail("Unsafe effect magnitude; no payment authorized.")
	if read.value.action == "disintegrate": return {"ok":true}
	if read.value.action == "comprehend-languages" and Math.language_score(entry.settings.chance,level) > Math.LIMIT: return fail("Encounter bonus exceeds supported power.")
	if read.value.get("family") == "timed":
		return _core.get_ref().timed_effects.duration(entry,level)
	if read.value.get("family") == "condition": return _core.get_ref().conditions.validate_component(entry,level)
	if read.value.get("family") == "object": return _core.get_ref().object_spells.validate_component(entry,level)
	if read.value.get("family") in ["social","counter","identity"]: return {"ok":true}
	return {"ok":true} if entry.settings.has("magnitude") and not entry.settings.has("duration") else fail("Unsupported immediate health components.")
func direct_current(payload: Dictionary, action: String, target: Dictionary, work: Dictionary) -> bool:
	var state: Dictionary = _pending.get(_active,{})
	return _busy and _active == payload.cast and state.get("door") == action and state.hash == _hash(payload) and state.delivery.get("door") == target and is_same(state.current,work)
func utility_operation_current(operation: String, target: String) -> bool:
	var w: Dictionary = _pending.get(_active,{}).get("current",{})
	return _busy and w.get("phase") == "social-intake" and w.get("operation") == operation and w.get("target") == target
func object_release_current(operation: String) -> bool:
	var w: Dictionary = _pending.get(_active,{}).get("current",{})
	return _busy and not operation.is_empty() and w.get("phase") == "release" and w.get("operation") == operation
func timed_operation_current(operation: String) -> bool:
	var work: Dictionary = _pending.get(_active,{}).get("current",{})
	return _busy and not operation.is_empty() and work.get("operation") == operation and work.get("phase") in ["timed-intake","consequence","release"]
func timed_component_current(operation: String, component: int, target: String, power: int, percentage: int) -> bool:
	var state: Dictionary = _pending.get(_active,{})
	var work: Dictionary = state.get("current",{})
	return timed_operation_current(operation) and work.phase == "timed-intake" and int(state.entry) == component and work.target == target and int(work.amount) == power and int(work.percentage) == percentage
func _fault(name: String) -> bool:
	if faults.get(name,false): faults.erase(name); return true
	return false
func vital_operation_current(request: Dictionary) -> bool:
	if _core.get_ref().items.enchantments.vital_current(request): return true
	return transfer.current_vital(request) or periodic.current_vital(request) or (not _active.is_empty() and _pending.has(_active) and _pending[_active].get("current",{}).get("request") == request and _pending[_active].current.phase == "intake")
func random_current(scope: String) -> bool:
	return counter.random_current(scope) or periodic.random_current(scope) or (_busy and not _active.is_empty() and _pending.get(_active,{}).get("ticket",{}).get("session") == scope)
func outcome_current(event: Dictionary) -> bool:
	return periodic.current_outcome(event) or (not _active.is_empty() and _pending.get(_active,{}).get("outcome") == event and not event.is_empty())
func perception_outcome(scope: String, id: String) -> Dictionary:
	var state: Dictionary = _pending.get(_active,{})
	var event: Dictionary = state.get("outcome",{})
	if periodic.running and periodic.work.get("outcome",{}).get("operation") == id: event = periodic.work.outcome
	if event.get("session") != scope or event.get("operation") != id or not preload("res://scripts/magic/utility_effects.gd").hostile_reaction(event): return fail("No current committed hostile spell outcome.")
	# Use only the frozen impact or blast centre for this recipient. A later
	# pulse or reflected effect has no new witness at the original contact.
	var clue := {}
	var delivery: Dictionary = state.get("delivery",{})
	if not event.get("periodic",false) and event.get("return_count",0) == 0 and event.target in delivery.get("targets",[]) and preload("res://scripts/magic/casting.gd").numeric_vector(delivery.get("origin")):
		var point := preload("res://scripts/combat/magic_contact_world.gd").point(delivery.origin)
		clue = _core.get_ref().sensing.impact_area(self,scope,event.target,point)
	return {"ok":true,"session":scope,"id":id,"settled":true,"victim":event.target,"attacker":event.caster,"clue":clue,"provenance":"Committed MAGIC/CHAR outcome and available impact area"}
func delivery_finish(ticket: Dictionary) -> Dictionary:
	var state: Dictionary = _pending.get(delivery_key(ticket),{})
	if _busy or (not state.is_empty() and (state.ticket != ticket or state.phase != "done")): return fail("Exact fulfilled delivery required before release.")
	_pending.erase(delivery_key(ticket)); return {"ok":true}
func delivery_cancel(ticket: Dictionary) -> Dictionary:
	var state: Dictionary = _pending.get(delivery_key(ticket),{})
	if _busy or (not state.is_empty() and (state.ticket != ticket or state.phase == "running")): return fail("Unfinished committed work cannot be canceled.")
	_pending.erase(delivery_key(ticket)); return {"ok":true}
func retire(scope: String) -> void:
	potions.retire(scope)
	for id in _pending.keys():
		if _pending[id].ticket.session == scope: _pending.erase(id)
	_active = ""; _busy = false
	_clear_rules()
	rules_probe.clear()
	periodic.retire()
	counter.retire()

## Explicit condition saves use their declared type, independent of spell
## visuals. DFU GetEffectFlags combines status and element on spell saves.
static func save_flags(profile: Dictionary, element: String) -> int:
	if profile.get("save_type") == "disease": return 64
	if profile.get("save_type") == "poison": return 4
	var flags := int(Rules.ELEMENT_BITS[element])
	if profile.action == "paralysis": flags |= 1
	if profile.action == "disease": flags |= 64
	return flags

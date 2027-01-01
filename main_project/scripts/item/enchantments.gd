extends RefCounted
## ITEM keeps identity, knowledge and resources. The content ticket pins the
## ordered MAGIC settings. Only an unfinished power can authorize payment.
const Resources = preload("res://scripts/item/power_resources.gd")
const Data = preload("res://scripts/data/magic_loot.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Labels := {"used":"Cast When Used","held":"Cast When Held","strikes":"Cast When Strikes","skill":"Enhances Skill (Dragonish)","absorption":"Absorbs Spells","vampiric":"Vampiric Effect (When Strikes)"}
var _authority: WeakRef
var _profiles := {}
var _ticket := -1
var _registry := 0
var _payment := {}
var _payload := {}
var _selecting := {}
var held := preload("res://scripts/magic/equipment_powers.gd").new(self)

func _init(authority: RefCounted) -> void: _authority = weakref(authority)
func items() -> RefCounted: return _authority.get_ref()
func core() -> RefCounted: return items()._core.get_ref()
func fail(message := "The item cannot be used now.") -> Dictionary:
	return {"ok":false,"kind":"item_power_unavailable","reason":message}
func retire() -> void:
	_profiles.clear(); _payment.clear(); _payload.clear(); _selecting.clear(); held.retire()

## Per-publication resolved profiles, materialized on first point access only.
## Immutable dependencies are checked again against a new ticket on reload.
func profile(id: String) -> Dictionary:
	var a := items()
	var definitions: RefCounted = a.definitions
	if definitions == null: return fail()
	if _registry != definitions.get_instance_id() or _ticket != definitions.content_ticket():
		_profiles.clear()
		_registry = definitions.get_instance_id()
		_ticket = definitions.content_ticket()
	if not _profiles.has(id):
		var read: Dictionary = a.loot.definition(id,"magic-power")
		if not read.ok: return fail()
		var v: Dictionary = read.record.value
		var source: Dictionary = definitions.query("item-spell.inputs","catalog",v.source)
		if not source.ok: return fail()
		var raw: Dictionary = source.record.value.data
		var model := {"name":raw.name,"group":int(raw.group),"maximum":int(raw.uses),"price":int(v.price),"powers":[],"source":v.source}
		model["used"] = []
		model["aimed"] = false
		model["artifact"] = v.get("artifact",{})
		model["events"] = v.get("events",{})
		model["id"] = id
		var dependencies := [v,raw]
		model["require_identification"] = v.get("require_identification",false)
		for power: Dictionary in v.powers:
			var entry: Dictionary = Plain.normalize(power)
			if power.trigger in Data.CASTS:
				var spell: Dictionary = core().magic.definition(power.spell)
				if not spell.ok or not spell.get("semantic_ready",false): return fail()
				entry["fingerprint"] = spell.fingerprint
				entry["label"] = spell.spell.name
				if power.trigger == "used":
					model.used.append(model.powers.size())
					if spell.spell.target not in ["self","area-self"]: model.aimed = true
				dependencies.append(spell.fingerprint)
			model.powers.append(entry)
		var policy: Dictionary = a.equipment.definition("enchanted-condition")
		if not policy.ok or not Data.condition_issue(policy.value).is_empty(): return fail()
		dependencies.append(policy.value)
		model["signature"] = Hash.digest(dependencies)
		model["ok"] = true
		_profiles[id] = model
	return _profiles[id].duplicate(true)

func pick(s: Dictionary, key: String, pool: Dictionary, source: RefCounted) -> Dictionary:
	var loot: RefCounted = items().loot
	var mapping: Dictionary = pool.record.value
	var draw: Dictionary = loot._draw(s,"magic-"+key,mapping.candidates.size(),source)
	if not draw.ok: return draw
	var id: String = mapping.candidates[int(draw.value)]
	var power := profile(id)
	if not power.ok: return power
	var equipped: bool = power.powers.any(func(p): return p.trigger in held.CONTINUOUS)
	var groups: Dictionary = mapping.get("wearable_groups",mapping.groups) if equipped else mapping.groups
	var group: Array = groups[str(power.group)]
	var index := 0
	if group.size() > 1:
		draw = loot._draw(s,"magic-group-"+key,group.size(),source)
		if not draw.ok: return draw
		index = int(draw.value)
	var base: Dictionary = loot._pick(s,key+"-base",group[index],source)
	if not base.ok: return base
	base.value["enchantment"] = id
	return base

func apply(record: Dictionary, id: String) -> Dictionary:
	var power := profile(id)
	if not power.ok or record.quantity != 1 or record.state.enchanted: return fail()
	if power.artifact.is_empty() and record.kind not in Data.BASE_TYPES: return fail()
	record = record.duplicate(true)
	record.condition = power.maximum
	record.maximum_condition = power.maximum
	record.value = power.price
	record.state.enchanted = true
	Resources.initialize(power,record.state.resources)
	record.state.knowledge = {"identity":false}
	record.state.provenance = {"enchantment":id,"power":power.signature,"condition-profile":"enchanted-condition"}
	return {"ok":true,"record":record} if validate(record) else fail()

func validate(record: Dictionary) -> bool:
	var s: Dictionary = record.get("state",{})
	if s.get("enchanted") != true or s.get("quest") != false or not s.get("summoned") is bool or s.get("bindings") != {} or s.get("contents") != {}: return false
	if record.get("quantity") != 1 or record.get("identity_category") != "item" or s.get("knowledge",{}).size() != 1+int(s.summoned) or not s.get("knowledge",{}).get("identity") is bool: return false
	var id: Variant = s.get("provenance",{}).get("enchantment")
	if not Data.IDs.valid_id(id): return false
	var p := profile(id)
	if not p.ok: return false
	var expected: Dictionary = items().stock.origin(record).merged({"enchantment":id,"power":p.signature,"condition-profile":"enchanted-condition"})
	if s.summoned:
		if record.kind!="weapon" or not p.artifact.is_empty() or not s.knowledge.get("lifetime") is bool or not Data.N.integer(s.get("expiry"),1,9007199254740991) or not items().utility.temporary_valid(record).ok: return false
		for key in ["created-effect","created-model","created-choice","created-choice-model"]: expected[key] = s.provenance[key]
	elif s.get("expiry") != 0: return false
	if s.provenance != expected: return false
	if p.artifact.is_empty():
		if record.get("kind") not in Data.BASE_TYPES: return false
	elif record.get("profile")!=p.artifact.base or record.get("material")!=p.artifact.material: return false
	if p.group == 2 and record.kind != "weapon": return false
	if p.group == 1 and record.kind == "religious": return false
	if record.get("maximum_condition") != p.maximum or not Data.N.integer(record.get("condition"),0,p.maximum) or record.get("value") != p.price: return false
	if not s.get("resources") is Dictionary: return false
	if not Resources.valid(p,s.resources): return false
	for field: String in s.resources:
		if Resources.is_resource(field): continue
		if field in ["fuel","progress_ms","progress_ns","lit"] and record.kind == "religious": continue
		if not held.valid_field(p,field,s.resources[field]): return false
	if s.resources.keys().any(func(field): return str(field).begins_with("held-")):
		if s.resources.keys().filter(func(k): return k.begins_with("held-")).size() != 5 or not s.resources.has_all(["held-power","held-level","held-until","held-due","held-rest"]): return false
		if s.resources["held-level"] <= 0 or s.resources["held-due"] <= 0 or s.resources["held-until"] <= 0: return false
		if not held.valid_frozen(p,s.resources): return false
	return true

func equipped_label(actor: String, unit: String) -> String:
	if not items().equipment._actors.get(actor,{}).get("items",{}).has(unit): return ""
	var r: Dictionary = items()._possessions.get(unit,{})
	if r.is_empty() or not r.state.knowledge.identity or not r.state.equipped: return ""
	return disclosure(r).get("name","")

func known_used_spell(number: String, spell: String) -> bool:
	var a := items()
	var unit: Dictionary = a._possessions.get(a._id_key({"category":"item","number":number}),{})
	if unit.is_empty() or not unit.state.knowledge.identity or not unit.state.get("enchanted",false): return false
	var p := profile(unit.state.provenance.enchantment)
	return p.ok and p.signature == unit.state.provenance.power and p.used.any(func(i): return p.powers[i].spell == spell)

func disclosure(record: Dictionary) -> Dictionary:
	if not validate(record): return fail()
	return _describe(record)

func used_disclosure(record: Dictionary) -> Dictionary:
	if not can_use(record): return fail()
	return _describe(record,true)

func _describe(record: Dictionary, used_only := false) -> Dictionary:
	var read: Dictionary = items()._profile(record.profile)
	if not read.ok: return fail()
	var base: String = read.base.name
	if not record.state.knowledge.identity: return {"ok":true,"applicable":true,"name":base,"info":base}
	var power := profile(record.state.provenance.enchantment)
	var label: String = power.name.replace("%it",base)
	var lines := [label]
	if not power.artifact.is_empty():
		if power.powers[0].trigger=="star" and not used_only:
			var soul: Dictionary = items().utility._stored.get(items()._id_key(record.id),{})
			if not soul.is_empty(): lines.append(str(soul.value.label))
		return {"ok":true,"applicable":true,"name":label,"info":"\n".join(lines),"details":lines.slice(1),"power":record.state.provenance.enchantment}
	for entry: Dictionary in power.powers:
		if used_only:
			if entry.trigger == "used": lines.append(entry.label)
		else:
			lines.append(Labels[entry.trigger]+(" - "+entry.label if entry.has("label") else ""))
	return {"ok":true,"applicable":true,"name":label,"info":"\n".join(lines),"details":lines.slice(1),"power":record.state.provenance.enchantment}

func can_use(record: Dictionary, at_ms := -1) -> bool:
	if not validate(record) or items().utility.expired(record,at_ms): return false
	var p := profile(record.state.provenance.enchantment)
	if p.require_identification and not record.state.knowledge.identity: return false
	return not p.used.is_empty() or p.powers[0].trigger in Data.DIRECT

func artifact(record: Dictionary, trigger: String) -> Dictionary:
	if not record.get("state",{}).get("enchanted",false) or not validate(record): return {}
	var p := profile(record.state.provenance.enchantment)
	return p.powers[0] if not p.artifact.is_empty() and p.powers[0].trigger==trigger else {}

## Ordered individual identities, independent of dictionary/slot order.
func equipped_artifacts(actor: String, trigger: String) -> Array:
	var a := items()
	var result := []
	for key: String in a.equipment._actors.get(actor,{}).get("items",{}):
		var record: Dictionary = a._possessions.get(key,{})
		if record.is_empty() or record.condition<=0 or not record.state.equipped: continue
		var entry := artifact(record,trigger)
		if not entry.is_empty(): result.append({"id":record.id.duplicate(),"power":entry,"revision":record.revision,"condition":record.condition})
	result.sort_custom(func(x,y): return a._allocator.less(x.id,y.id))
	return result

func _selection(actor: String, record: Dictionary, index: int, power: Dictionary) -> Dictionary:
	var a := items()
	var spell: Dictionary = core().magic.definition(power.spell)
	if not spell.ok or spell.fingerprint != power.fingerprint: return fail()
	var source := {"kind":"item","id":record.id.duplicate(true),"power":record.state.provenance.power,"index":index,"profile":record.state.provenance.enchantment,"cost":power.cost}
	var selected := {"schema":"magic-selection-v1","session":a._scope,"actor":actor,"entry":"item-"+record.id.number+"-"+str(index),"source":source,"spell":power.spell,"variant":spell.spell.variant,"settings":spell.spell,"fingerprint":spell.fingerprint,"entry_revision":int(record.revision),"content":a.definitions.content_ticket()}
	return {"ok":true,"selection":selected}

func use(actor: String, record: Dictionary) -> Dictionary:
	var assignment: Dictionary = items()._using
	if assignment.is_empty() or not items().use_current(assignment.owner.get_ref(),assignment.target) or assignment.target.get("actor") != actor or assignment.target.get("id") != record.id or assignment.target.get("item_revision") != record.revision: return fail()
	if not _selecting.is_empty() or not can_use(record): return fail()
	var p := profile(record.state.provenance.enchantment)
	if not p.artifact.is_empty(): return _direct(actor,record,p.powers[0])
	var first: int = p.used.front()
	if not Resources.available(record,p.powers[first],first,core().calendar.query().timestamp): return fail()
	if record.condition <= 0 or record.condition < p.powers[first].cost:
		return {"ok":false,"kind":"insufficient_condition","reason":"The item is too worn to use."}
	var read := _selection(actor,record,first,p.powers[first])
	if not read.ok: return read
	_selecting = read.selection
	var result: Dictionary = core().casting.ready(self,_selecting)
	_selecting = {}
	if result.ok and not record.state.knowledge.identity: result.erase("door")
	return result

func _direct(actor: String, record: Dictionary, power: Dictionary) -> Dictionary:
	var a := items()
	var c := core()
	var status: Dictionary = c.casting.conditions(actor)
	if not status.ok: return status
	if not status.living or status.silenced or c.casting._restricted(actor,status) or record.condition<=0: return fail()
	var access: Dictionary = a.utility._access(actor)
	var key: String = a._id_key(record.id)
	if not access.ok or not access.available or record.custody.get("container")!=access.inventory or a._possessions.get(key)!=record or a.utility.identification_pending(record.id): return fail()
	match power.trigger:
		"oghma": return c.actors.rewards.consume_book(self,actor,key)
		"rose","skull": return c.enemies.ambient.summons.use(self,actor,record,power)
		"star":
			if not a.utility._stored.erase(key): return {"ok":true,"kind":"star-empty"}
			a._possessions[key].revision += 1
			a._serial += 1
			a._ordinary_proof.clear()
			return {"ok":true,"kind":"star-release"}
	return fail()

## A ready selection always identifies the first member. Its signature
## covers the entire ordered profile, including targeting and all costs.
func use_plan(s: Dictionary) -> Dictionary:
	var p := profile(s.source.profile)
	if not p.ok or p.signature != s.source.power or p.used.is_empty() or p.used.front() != s.source.index: return fail()
	return {"ok":true,"indices":p.used,"aimed":p.aimed}

func next_use(previous: Dictionary, index: int) -> Dictionary:
	var a := items()
	if previous.session != a._scope or previous.content != a.definitions.content_ticket(): return fail()
	var read: Dictionary = a.inspect(previous.session,previous.source.id)
	if not read.ok or not can_use(read.record) or read.record.state.provenance.power != previous.source.power: return fail()
	var p := profile(previous.source.profile)
	if index not in p.used or index <= previous.source.index: return fail()
	if not Resources.available(read.record,p.powers[index],index,core().calendar.query().timestamp): return fail()
	if read.record.condition <= 0 or read.record.condition < p.powers[index].cost:
		return {"ok":false,"kind":"insufficient_condition","reason":"The item is too worn to use."}
	# Rebind the revision after the previous payment, never the unit.
	return _selection(previous.actor,read.record,index,p.powers[index])

func selecting(selection: Dictionary) -> bool:
	return not _selecting.is_empty() and _selecting == selection

func valid_source(s: Dictionary) -> bool:
	var source: Dictionary = s.get("source",{})
	if source.size() != 6 or source.get("kind") != "item" or not items().collections._valid_id(source.get("id")) or source.id.category != "item" or not Data.IDs.valid_id(source.get("profile")): return false
	var p := profile(source.profile)
	if not p.ok or source.get("power") != p.signature or not Data.N.integer(source.get("index"),0,p.powers.size()-1): return false
	var power: Dictionary = p.powers[int(source.index)]
	return power.trigger == "used" and source.get("cost") == power.cost and s.spell == power.spell and s.fingerprint == power.fingerprint and s.entry == "item-"+source.id.number+"-"+str(int(source.index))

func validate_selection(s: Dictionary) -> Dictionary:
	var a := items()
	if s.get("session") != a._scope or s.get("content") != a.definitions.content_ticket() or not valid_source(s): return fail()
	if a.utility.identification_pending(s.source.id): return fail()
	var read: Dictionary = a.inspect(s.session,s.source.id)
	var access: Dictionary = a.utility._access(s.actor)
	if not read.ok or not access.ok or not access.get("available",false) or not selection_matches(s,read.record,access.inventory): return fail()
	if not Resources.available(read.record,profile(s.source.profile).powers[s.source.index],s.source.index,core().calendar.query().timestamp): return fail()
	var spell: Dictionary = core().magic.definition(s.spell)
	if not spell.ok or spell.spell != s.settings or spell.fingerprint != s.fingerprint: return fail()
	return {"ok":true}

func selection_matches(s: Dictionary, record: Dictionary, inventory: Dictionary, at_ms := -1) -> bool:
	return record.get("id") == s.source.id and record.revision == s.entry_revision and record.custody.get("container") == inventory and record.condition > 0 and record.condition >= s.source.cost and can_use(record,at_ms) and s.source.power == record.state.provenance.power

func payload_current(payload: Dictionary) -> bool:
	return not _payload.is_empty() and _payload == payload

func wear_current(intent: Dictionary) -> bool:
	return not _payment.is_empty() and intent == _payment.intent

func condition_prepare(event: Dictionary) -> Dictionary:
	if _payment.is_empty() or not event.requirements.is_empty() or event.profile.classification != "enchanted" or not validate(event.before): return fail()
	var intent: Dictionary = _payment.intent
	if event.request.id != intent.id or event.request.amount != intent.amount or event.request.item_revision != intent.revision or event.before.state.provenance.power != intent.power: return fail()
	return {"ok":true,"contract":"item-condition-v1","phase":"committed-power","participants":[]}

func condition_phase(event: Dictionary) -> Dictionary:
	if _payment.is_empty() or event.request.request != _payment.intent.operation: return fail()
	if event.delivery == "feedback": return {"ok":true}
	if event.delivery != "payload": return fail()
	return _payment.delivery.call()

## Only the exact paid payload can run the condition callback. A failure after
## debit resumes the same request at the first unacknowledged consumer.
func _pay(intent: Dictionary, delivery: Callable) -> Dictionary:
	if not _payment.is_empty(): return fail()
	_payment = {"intent":intent,"delivery":delivery}
	var result: Dictionary = items().condition.combat_execute(self,intent)
	if result.ok:
		var released: Dictionary = items().condition.release_combat(self,intent)
		if not released.ok: result = released
	_payment = {}
	return result

func pay_cast(owner: Object, work: Dictionary) -> Dictionary:
	if owner != core().casting or not is_same(work,owner._work) or work.phase != "payment" or not owner._busy: return fail()
	var s: Dictionary = work.cast.selection
	var intent := {"session":s.session,"actor":s.actor,"id":s.source.id,"power":s.source.power,"operation":"used-"+work.cast.id,"outcome":work.cast.id,"amount":s.source.cost,"revision":s.entry_revision,"member":s.source.index}
	return _pay(intent,owner.deliver_item_release.bind(self,work))

## Physical settlement has already established D0, hit eligibility and wear.
## An arrow keeps the released offense but can only pay from its own bow.
func strike(owner: Object, s: Dictionary, component: Dictionary) -> Dictionary:
	if owner != core().physical or not owner._busy or not is_same(owner._targets.get(s.id),s) or not is_same(s.component,component) or component.phase != "strike" or component.numeric.result.D0 <= 0: return fail()
	var r: Dictionary = s.request
	if r.source.kind != "weapon": return fail()
	if not component.has("enchantment"):
		var inspected: Dictionary = items().inspect(r.session,r.source.id)
		if not inspected.ok and not r.has("captured"): return inspected
		if not inspected.ok or inspected.record.custody.get("container") != items().equipment._actors.get(r.actor,{}).get("inventory") or inspected.record.condition <= 0:
			return {"ok":true,"kind":"original-source-unavailable"}
		if not validate(inspected.record): return fail()
		component["enchantment"] = {"index":0,"current":{},"results":[],"profile":profile(inspected.record.state.provenance.enchantment)}
	var state: Dictionary = component.enchantment
	if state.profile.powers[0].trigger=="wabbajack":
		return preload("res://scripts/npc/monster_form.gd").strike(self,s,component,state)
	if state.profile.powers[0].trigger in ["razor","molag"]:
		if state.current.is_empty():
			var source: Dictionary = items().inspect(r.session,r.source.id)
			if not source.ok: return source
			state.current = {"item":source.record}
		if state.profile.powers[0].trigger=="molag":
			return preload("res://scripts/magic/mace_transfer.gd").run(self,s,component,state.current)
		return preload("res://scripts/magic/artifact_combat.gd").damage(self,s,component,state.current)
	while state.index < state.profile.powers.size():
		var power: Dictionary = state.profile.powers[state.index]
		if power.trigger not in ["strikes","vampiric"]:
			state.index += 1
			continue
		if state.current.is_empty():
			var inspected: Dictionary = items().inspect(r.session,r.source.id)
			if not inspected.ok: return inspected
			var record: Dictionary = inspected.record
			if not validate(record) or record.state.provenance.power != state.profile.signature: return fail()
			if not record.state.equipped and not r.has("captured"): break
			if not Resources.available(record,power,state.index,core().calendar.query().timestamp):
				state.results.append({"index":state.index,"kind":"unavailable-charge"})
				state.index += 1
				continue
			if record.condition < power.cost:
				state.results.append({"index":state.index,"kind":"insufficient-condition"})
				state.index += 1
				continue
			var operation: String = owner.child([s.id,component.id,"power",state.index])
			var intent := {"session":r.session,"actor":r.actor,"id":record.id,"power":state.profile.signature,"operation":operation,"outcome":operation,"amount":power.cost,"revision":record.revision,"member":state.index}
			var prepared := _prepare_strike(intent,r,record,state.index,power,component.numeric.result.D0)
			if not prepared.ok: return prepared
			state.current = prepared
		var paid := _pay(state.current.intent,_deliver_strike.bind(state.current))
		if not paid.ok: return paid
		state.results.append({"index":state.index,"kind":power.trigger,"applied":paid.applied,"broke":paid.new_break})
		state.current = {}
		state.index += 1
		if paid.new_break:
			component.source_broken = true
			s.stop_attack = true
			break
		if state.index < state.profile.powers.size():
			var alive: Dictionary = owner._valid(s)
			if not alive.ok: return alive
			if not alive.eligible: break
	return {"ok":true,"kind":"weapon-power","powers":state.results.duplicate(true)}

func _prepare_strike(intent: Dictionary, r: Dictionary, record: Dictionary, index: int, power: Dictionary, damage: int) -> Dictionary:
	var c := core()
	if power.trigger == "vampiric":
		var vital: Dictionary = c.actors.vital_projection(r.session,r.actor)
		if not vital.ok: return vital
		var request := {"schema":"vital-intake-v1","session":r.session,"actor":r.actor,"caller":"magic-health","operation":intent.operation,"content":vital.content,"revision":vital.revision,"action":"heal","pool":"health","unit":"points","amount":damage,"attribution":{"source":r.actor,"cause":"vampiric","component":"strike"}}
		return {"ok":true,"intent":intent,"request":request}
	var read := _selection(r.actor,record,index,power)
	if not read.ok: return read
	var context: Dictionary = c.actors.magic_context(r.session,r.actor,[])
	if not context.ok: return context
	var checked: Dictionary = c.health_effects.compatibility(read.selection.settings)
	if not checked.ok: return checked
	var payload := {"session":r.session,"cast":intent.operation,"caster":r.actor,"selection":read.selection,"power":context,"controlled":false,"receiver":c.health_effects.ID,"payment":{"cost":0,"debit":0},"effect_rules":checked.fingerprint}
	var point: Vector3 = r.contact.point
	var delivery := {"kind":"direct","mode":"touch","targets":[r.target],"origin":[point.x,point.y,point.z]}
	_payload = payload
	var prepared: Dictionary = c.health_effects.delivery_prepare(payload,delivery)
	_payload = {}
	if not prepared.ok: return prepared
	return {"ok":true,"intent":intent,"ticket":prepared.ticket,"payload":payload,"delivery":delivery}

func vital_current(request: Dictionary) -> bool:
	return not _payment.is_empty() and _payment.get("vampiric") == request

func _deliver_strike(work: Dictionary) -> Dictionary:
	var c := core()
	var magic: RefCounted = c.health_effects
	if work.has("request"):
		_payment["vampiric"] = work.request
		if not work.has("vital"):
			var result: Dictionary = c.actors.vital_intake(magic,work.request)
			if not result.ok: return result
			work.vital = result
		if work.vital.get("phase")!="dead" and not work.get("ack",false):
			var ack: Dictionary = c.actors.acknowledge_vital(magic,work.request)
			if not ack.ok: return ack
			work.ack = true
		return c.actors.release_vital(magic,work.request)
	_payload = work.payload
	var result: Dictionary = magic.delivery_commit(work.ticket,work.payload,work.delivery)
	_payload = {}
	return magic.delivery_finish(work.ticket) if result.ok else result

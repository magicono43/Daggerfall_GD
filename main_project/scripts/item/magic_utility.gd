extends RefCounted
## ITEM owns knowledge, created possessions, exact expiry and actual stored souls.
## MAGIC supplies validated intent; it never writes item state or custody.
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const State = preload("res://scripts/data/item_collections.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
signal possession_expired(session: String, key: String)
var _owner: WeakRef
var _stored := {} # Current soul contents, keyed by individual container identity.
var _expiry := {} # Only an assigned TIME expiry awaiting its required consumers.
var _expiry_cache := {"serial":-1,"timestamp":Calendar.MAX}
var persistence: RefCounted
func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)
	persistence = preload("res://scripts/item/magic_utility_native.gd").new(self)
func authority() -> RefCounted: return _owner.get_ref()
func core() -> RefCounted: return authority()._core.get_ref()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"item_utility_recovery","reason":reason}
func retire() -> void: _stored.clear(); _expiry.clear(); _expiry_cache = {"serial":-1,"timestamp":Calendar.MAX}; persistence.retire()
func _access(actor: String) -> Dictionary:
	var c := core(); var a := authority(); var scope: String = c.snapshot().session
	if scope.is_empty() or scope != a._scope: return fail("Current ITEM custody required.")
	if actor == c.player_actor:
		var binding: Dictionary = c.interactions.player_inventory_context(scope,actor)
		if not binding.ok: return fail("The player's actual carried inventory is unavailable.")
		var carried: Dictionary = a.collections._container(binding.requester.get_ref(),binding.context,binding.context.inventory)
		if not carried.ok: return carried
		return {"ok":true,"available":true,"owner":binding.requester,"context":binding.context.context,"custody":carried.record.owner,"inventory":binding.context.inventory}
	var npc: Dictionary = c.enemies.utility_inventory(scope,actor)
	if not npc.ok: return npc
	if npc.available:
		var container: Dictionary = a.collections._containers.get(a.collections._key(npc.inventory),{})
		if container.get("owner") != actor or container.get("context") != actor: return fail("The NPC carried inventory association is inconsistent.")
	return {"ok":true,"available":npc.available,"owner":weakref(c.enemies),"context":actor,"custody":actor,"inventory":npc.get("inventory",{})}
## Only the unpaid/unfinished part of the batch needs stable revisions.
func identification_pending(id: Dictionary) -> bool:
	var choice: Dictionary = core().object_spells._choice
	if choice.get("kind") != "identify": return false
	return choice.batch.get("items",[]).any(func(row): return row.get("item") == id)

func _eligible(record: Dictionary, options: Dictionary) -> bool:
	if record.kind == "potion" and not core().health_effects.potions.capture_ready(): return false
	if record.kind not in options.kinds or (options.enchanted_only and not record.state.enchanted): return false
	return options.knowledge.any(func(field): return record.state.knowledge.has(field) and not record.state.knowledge[field])
func identifiable(owner: Object, token: Dictionary, options: Dictionary) -> Dictionary:
	if owner != core().object_spells or not owner.choice_current(token,"identify"): return fail("Current Identify interaction required.")
	var access := _access(token.actor)
	if not access.ok or not access.available: return fail("Current carried inventory unavailable.")
	var choices := []; var a := authority()
	for key: String in a.collections._members.get(a.collections._key(access.inventory),{}):
		var r: Dictionary = a._possessions[key]
		if not _eligible(r,options): continue
		var label: Dictionary = disclosure(r)
		if not label.ok: return label
		choices.append({"id":key,"label":label.name if label.get("applicable",false) else "Unidentified "+r.kind.replace("-"," "),"item":r.id.duplicate(true),"revision":int(r.revision)})
	choices.sort_custom(func(x,y): return x.id < y.id)
	return {"ok":true,"choices":choices}
func identify(owner: Object, token: Dictionary, selected: Array, choice: Dictionary) -> Dictionary:
	var c := core(); var a := authority()
	if owner != c.object_spells or not owner.choice_current(token,"identify"): return fail("Exact current Identify batch required.")
	var w: Dictionary = choice.batch
	if w.is_empty():
		if selected.is_empty() or selected.size() > int(choice.model.options.batch_limit): return fail("Choose a nonempty batch within the declared limit.")
		var offered := identifiable(owner,token,choice.model.options)
		if not offered.ok: return offered
		var seen := {}; var items := []
		for key in selected:
			if not key is String or seen.has(key): return fail("Each stable selected item may appear once.")
			var matches: Array = offered.choices.filter(func(row): return row.id == key)
			var captured: Array = choice.get("offered",[]).filter(func(row): return row.id == key)
			if matches.is_empty() or captured.is_empty() or captured[0] != matches[0]: return fail("A selected item is stale, inaccessible or already identified. No batch was charged.")
			seen[key] = true; items.append(matches[0].duplicate(true))
		var quote: Dictionary = owner.deferred_quote(choice.payload)
		if not quote.ok: return quote
		var vital: Dictionary = c.actors.vital_projection(token.session,token.actor)
		if not vital.ok: return vital
		if int(vital.current.magicka) < int(quote.cost): return fail("Insufficient magicka for this Identify batch. No charge or roll occurred.")
		var operation: String = "identify-"+Hash.digest(token)
		w.merge({"selection":selected.duplicate(true),"items":items,"cursor":0,"decisions":{},"successes":0,"phase":"payment","request":{"schema":"vital-intake-v1","session":token.session,"actor":token.actor,"caller":"magic-objects","operation":operation,"content":vital.content,"revision":vital.revision,"pool":"magicka","unit":"points","action":"spend","amount":int(quote.cost),"attribution":{"source":token.actor,"cause":"identify-batch","component":choice.effect}}})
	elif w.selection != selected: return fail("Recover the exact already assigned batch.")
	if w.phase == "payment":
		var paid: Dictionary = c.actors.vital_intake(owner,w.request)
		if not paid.ok: return paid
		w.phase = "items"
		if owner._fault("identify_after_payment"): return fail("Paid Identify batch awaits confirmation.")
	if w.phase == "items":
		while int(w.cursor) < w.items.size():
			var row: Dictionary = w.items[w.cursor]
			var record: Dictionary = a._possessions.get(row.id,{})
			if record.is_empty() or record.revision != row.revision: return fail("A paid Identify item changed. Recover this batch; no reroll or replacement is permitted.")
			if not w.decisions.has(row.id):
				var rolled: Dictionary = owner.roll(preload("res://scripts/rule/effect_health_math.gd").chance(choice.entry.settings.chance,int(choice.level)))
				if not rolled.ok: return rolled
				w.decisions[row.id] = rolled.success
			if w.decisions[row.id]:
				for field: String in choice.model.options.knowledge:
					if record.state.knowledge.has(field): record.state.knowledge[field] = true
				record.revision += 1; a._serial += 1; a._ordinary_proof.clear(); w.successes += 1
			w.decisions.erase(row.id); w.items[w.cursor] = {}; w.cursor += 1
			if owner._fault("identify_after_item"): return fail("Paid Identify outcomes await acknowledgement; retry this exact batch.")
		w.phase = "release"
	if w.phase == "release":
		var acknowledged: Dictionary = c.actors.acknowledge_vital(owner,w.request)
		if not acknowledged.ok: return acknowledged
		var released: Dictionary = c.actors.release_vital(owner,w.request)
		if not released.ok: return released
		w.phase = "done"
	return {"ok":true,"kind":"identified","identified":int(w.successes),"attempted":w.items.size(),"cost":int(w.request.amount)}
func vital_current(request: Dictionary) -> bool:
	var choice: Dictionary = core().object_spells._choice
	return choice.get("kind") == "identify" and choice.get("batch",{}).get("phase") == "payment" and choice.batch.get("request") == request
func create(owner: Object, token: Dictionary, selected: Dictionary, duration_ms: int, work: Dictionary) -> Dictionary:
	var c := core(); var a := authority()
	if owner != c.object_spells or not owner.choice_current(token,"create-item") or duration_ms <= 0: return fail("Exact current creation and positive item lifetime required.")
	if work.has("result"): return work.result.duplicate(true)
	var access := _access(token.actor)
	if not access.ok or not access.available: return fail("Creation requires actual carried inventory access.")
	var identity: Dictionary = c.actors.appearance_projection(token.session,token.actor)
	if not identity.ok: return identity
	var body: String = owner._choice.model.options.bodies.get(identity.race,{}).get(identity.gender,"")
	if not selected.profiles.has(body): return fail("This choice has no qualified construction mapping for the actor's current body.")
	var request := {"session":token.session,"context":access.context,"request":"create-"+Hash.digest(token),"profile":selected.profiles[body],"body":body,"category":selected.category,"style":selected.style,"quantity":int(selected.quantity)}
	if not selected.material.is_empty(): request.material = selected.material
	if not a._begin(request): return fail("ITEM publication is busy.")
	var calculated: Dictionary = a._calculate(request,{"pool":[request.profile],"worn":false})
	if not calculated.ok: return a._end(calculated)
	var record: Dictionary = calculated.record
	var now: int = int(c.calendar.query().timestamp)
	if duration_ms > Calendar.MAX-now: return a._end(fail("Created item expiry exceeds the supported calendar domain."))
	if selected.has("enchantment"):
		var powered: Dictionary = a.enchantments.apply(record,selected.enchantment)
		if not powered.ok: return a._end(powered)
		record = powered.record
	record.state.summoned = true; record.state.expiry = now+duration_ms
	record.state.knowledge["lifetime"] = token.actor == c.player_actor
	record.state.provenance.merge({"created-effect":owner._choice.effect,"created-model":Hash.digest(owner._choice.model),"created-choice":work.selection,"created-choice-model":Hash.digest(selected)})
	record.revision = 1; record.custody = {"owner":access.custody,"context":access.context,"container":access.inventory.duplicate(true)}
	record.id = {"category":record.identity_category,"number":"pending-0"}
	var plan := {"creation-preview":record}
	var destination: Dictionary = a.collections._admit(access.owner.get_ref(),request.merged({"action":"insert"},true),plan)
	if not destination.ok: return a._end(destination)
	var admitted: Dictionary = a.capacity.validate(access.owner.get_ref(),request,plan)
	if not admitted.ok: return a._end(admitted)
	# Re-read actor identity and destination after the required admission callback.
	if c.actors.appearance_projection(token.session,token.actor) != identity or _access(token.actor) != access or not owner.choice_current(token,"create-item"): return a._end(fail("Creation context changed before insertion."))
	var allocated: Dictionary = a._allocator.allocate(record.identity_category)
	if not allocated.ok: return a._end(allocated)
	record.id = allocated.id
	var key: String = a.collections._key(record.id)
	a._possessions[key] = record; a.collections._members[a.collections._key(access.inventory)][key] = true
	a.collections._containers[a.collections._key(access.inventory)].revision += 1
	_reorder(access.inventory)
	work.result = {"ok":true,"kind":"created","item":record.id.duplicate(true),"expiry":int(record.state.expiry)}
	a._end({"ok":true})
	if owner._fault("create_after_insert"): return fail("Created possession awaits its exact acknowledgement; retry does not create another copy.")
	return work.result.duplicate(true)
func _reorder(container: Dictionary) -> void:
	var a := authority(); var key: String = a.collections._key(container)
	var keys: Array = a.collections._members.get(key,{}).keys()
	keys.sort_custom(func(x,y): return a._allocator.less(a._possessions[x].id,a._possessions[y].id))
	a.collections._ordered[key] = keys; a.collections._serial += 1
func soul_access(owner: Object, request: Dictionary, caster: String) -> Dictionary:
	if owner != core().object_spells or not owner.souls.capture_current(request,caster): return fail("Current CHAR soul claim required.")
	return _access(caster)
func soul_candidates(caster: String, soul_id: String) -> Dictionary:
	var access := _access(caster)
	if not access.ok: return access
	if not access.available: return {"ok":true,"available":false,"candidates":[]}
	var soul: Dictionary = core().magic.definitions.query("magic.objects","profiles",soul_id)
	if not soul.ok or soul.record.value.kind != "soul": return fail("Required soul definition unavailable.")
	var a := authority(); var candidates := []
	for key: String in a.collections._members.get(a.collections._key(access.inventory),{}):
		var record: Dictionary = a._possessions[key]
		if record.kind != "soul-container":
			if record.condition>0 and not _stored.has(key) and not a.enchantments.artifact(record,"star").is_empty():
				candidates.append({"key":key,"priority":-1000001,"id":record.id.duplicate(true)})
			continue
		var profile: Dictionary = a._profile(record.profile)
		if not profile.ok: return profile
		if profile.profile.kind != "utility-supply" or profile.profile.supply.type != "soul-container" or _stored.has(key) or record.state.provenance.get("contained-soul",record.state.provenance.get("stock-soul",""))!="": continue
		if int(soul.record.value.value.strength) > int(profile.profile.supply.capacity): continue
		candidates.append({"key":key,"priority":int(profile.profile.supply.priority),"id":record.id.duplicate(true)})
	candidates.sort_custom(func(x,y): return int(x.priority) < int(y.priority) if x.priority != y.priority else a._allocator.less(x.id,y.id))
	return {"ok":true,"available":true,"candidates":candidates,"soul":soul.record.value}
func capture_soul(owner: Object, request: Dictionary, claim: Dictionary, work: Dictionary) -> Dictionary:
	if owner != core().object_spells or not owner.souls.capture_current(request,claim.caster): return fail("Exact current lethal soul claim required.")
	if work.has("result"): return work.result.duplicate(true)
	var offered := soul_candidates(claim.caster,claim.soul)
	if not offered.ok: return offered
	if not offered.available: return {"ok":true,"unavailable":true,"captured":false}
	var candidates: Array = offered.candidates; var a := authority()
	if claim.has("star"):
		candidates = candidates.filter(func(candidate): return candidate.id==claim.star and a._possessions[candidate.key].state.equipped)
		if candidates.is_empty(): return {"ok":true,"unavailable":true,"captured":false}
	if candidates.is_empty(): work.result = {"ok":true,"captured":false}; return work.result
	var chosen: Dictionary = candidates[0]
	_stored[chosen.key] = {"item":chosen.id,"soul":claim.soul,"definition":Hash.digest(offered.soul),"value":offered.soul.value.duplicate(true)}
	a._possessions[chosen.key].revision += 1; a._serial += 1; a._ordinary_proof.clear()
	work.result = {"ok":true,"captured":true,"item":chosen.id.duplicate(true)}
	if owner._fault("soul_after_insert"): return fail("The soul is committed; the same lethal attempt must finish acknowledgement.")
	return work.result.duplicate(true)
func next_due() -> int:
	var a := authority()
	if int(_expiry_cache.serial) == int(a._serial): return int(_expiry_cache.timestamp)
	var due: int = Calendar.MAX
	for r: Dictionary in a._possessions.values():
		if r.state.summoned: due = mini(due,int(r.state.expiry))
	_expiry_cache = {"serial":a._serial,"timestamp":due}
	return due
func capture_ready() -> bool: return _expiry.is_empty()

## Native preflight must use the incoming calendar even if a later
## session is still live. Ordinary callers always use committed TIME.
func expired(record: Dictionary, at_ms := -1) -> bool:
	if not record.state.summoned: return false
	var now: int = at_ms if at_ms>=0 else core().calendar.query().timestamp
	return int(record.state.expiry) <= now

func remaining(record: Dictionary) -> int:
	if not record.state.summoned or not record.state.knowledge.get("lifetime",false): return -1
	return maxi(0,int(record.state.expiry)-int(core().calendar.query().timestamp))

func allows_drop(record: Dictionary) -> bool:
	return not expired(record) and temporary_valid(record).get("allow_drop",false)

## A permission to drop and recover one's summoned item never grants a
## service, merchant, other character or arbitrary container access.
func allows_move(record: Dictionary, destination: Dictionary) -> bool:
	if not allows_drop(record): return false
	var c := core()
	var inventory: Dictionary = authority().equipment._actors.get(c.player_actor,{}).get("inventory",{})
	var piles: RefCounted = c.world.piles
	if record.custody.get("container") == inventory:
		return piles.owns_container(destination.owner,destination.id)
	return destination.id == inventory and piles.owns_container(record.custody.owner,record.custody.get("container",{}))

## Generated trap value is carried with the ordinary unit. A soul claimed
## on death instead has a separate live association in _stored.
func valid_trap_value(record: Dictionary) -> bool:
	var a := authority()
	var provenance: Dictionary = record.state.provenance
	var soul: Variant = provenance.get("contained-soul")
	var source: Dictionary = a.stock.policy()
	if not soul is String or source.is_empty() or record.kind!="soul-container" or record.profile!=source.trap or record.quantity!=1 or provenance.has("stock-soul"): return false
	if soul!="" and not source.souls.has(soul): return false
	var points := int(source.souls.get(soul,0))
	var supply: Dictionary = a._profile(record.profile)
	return supply.ok and points<=int(supply.profile.get("supply",{}).get("capacity",-1)) and record.value==int(source.trap_value)+points

func qualified_record(record: Dictionary) -> bool:
	if authority().special_record(record): return true
	var state: Dictionary = record.state
	if state.quest or state.enchanted or not state.bindings.is_empty() or not state.contents.is_empty() or not state.resources.is_empty(): return false
	if record.kind == "soul-container":
		var profile: Dictionary = authority()._profile(record.profile)
		return profile.ok and profile.profile.kind == "utility-supply" and not state.summoned and state.expiry == 0 and record.quantity == 1
	if not state.summoned: return false
	return record.kind in ["weapon","armor","clothing","ammo"] and int(state.expiry) > 0 and temporary_valid(record).ok
func temporary_valid(record: Dictionary) -> Dictionary:
	var p: Dictionary = record.state.provenance
	if not p.has_all(["created-effect","created-model","created-choice","created-choice-model"]): return fail("Temporary possession lacks its required owner provenance.")
	var model: Dictionary = core().object_spells.model(p["created-effect"])
	var choice: Dictionary = core().magic.definitions.query("magic.objects","profiles",p["created-choice"])
	if not model.ok or model.value.action != "create-item" or Hash.digest(model.value) != p["created-model"] or p["created-choice"] not in model.value.options.choices or not choice.ok or choice.record.value.kind != "creation-choice" or Hash.digest(choice.record.value.value) != p["created-choice-model"]: return fail("Required temporary-item definition or lifetime policy changed.")
	var selected: Dictionary = choice.record.value.value
	if record.state.enchanted != selected.has("enchantment") or p.get("enchantment","") != selected.get("enchantment",""): return fail("Temporary weapon power changed.")
	if selected.profiles.get(record.get("body")) != record.profile or record.category != selected.category or record.material != selected.material or record.style != selected.style or (record.kind != "ammo" and record.quantity != 1): return fail("Temporary possession no longer matches its actual creation choice/body/material.")
	return {"ok":true,"allow_drop":selected.get("allow_drop",false)}
func retire_identity(key: String) -> void: _stored.erase(key)
func disclosure(record: Dictionary, locale := "en") -> Dictionary:
	if record.kind=="book" and record.state.quest:
		var letter: Dictionary = authority().quest.letter(record,locale)
		if not letter.is_empty(): return {"ok":true,"applicable":true,"name":letter.title,"info":letter.title}
	if record.state.enchanted and authority().enchantments.validate(record): return authority().enchantments.disclosure(record)
	if record.get("category") != "semantic" and record.kind in ["book","map","recipe","potion","drug"]:
		var read: Dictionary = authority().definition(record.profile)
		if not read.ok: return read
		if record.kind in ["book","map"]: return preload("res://scripts/data/readables.gd").disclosure(record,read.record.value,authority().definitions,locale)
		return preload("res://scripts/data/alchemy.gd").disclosure(record,read.record.value,authority().definitions,locale)
	if record.kind == "oil" or (record.kind in ["light","religious"] and record.state.resources.has("fuel")):
		var profile: Dictionary = authority()._profile(record.profile)
		if not profile.ok: return profile
		var policy: Dictionary = profile.profile.special
		var bottle: bool = record.kind == "oil"
		var remaining: int = record.state.contents.volume if bottle else record.state.resources.fuel
		return {"ok":true,"applicable":true,"name":profile.base.name,"info":profile.base.name,
			"remaining":remaining,"capacity":int(policy.volume if bottle else policy.fuel),
			"low":not bottle and remaining > 0 and remaining < policy.warning}
	# Resolve only explicitly known fields. Neither names nor Info may leak the
	# contained soul through a source-template label or a presentation cache.
	if record.kind != "soul-container": return {"ok":true,"applicable":false}
	var known: bool = record.state.knowledge.get("identity",false)
	var p: Dictionary = authority()._profile(record.profile)
	if not p.ok: return p
	var label: String = p.profile.supply.label if known else "Unidentified gem"
	var contents := "Contents unknown."
	if record.state.knowledge.get("soul",false):
		var soul: Dictionary = _stored.get(authority().collections._key(record.id),{})
		contents = "Empty." if soul.is_empty() else "Contains: "+str(soul.value.label)+" ("+str(soul.value.strength)+")."
		var mobile: String = record.state.provenance.get("contained-soul",record.state.provenance.get("stock-soul",""))
		if not mobile.is_empty(): contents = "Contains a trapped soul."
	return {"ok":true,"applicable":true,"name":label,"info":label+"\n"+contents}
func banish_ready(actor: String) -> bool:
	var a := authority()
	return a._operation.is_empty() and not a.equipment._pending.has(actor) and not a.condition._pending.has(actor) and _expiry.is_empty()

## Fresh combat gear belongs only to the summon. Retire after normal
## unequip, leaving the actual empty containers for corpse and visit joins.
func retire_summon_gear(owner: Object, state: Dictionary) -> bool:
	var c := core()
	var a := authority()
	if owner!=c.corpses or not owner._busy or not is_same(owner._deaths.get(state.actor),state) or not owner.current(state.session,state.actor) or not banish_ready(state.actor): return false
	var s: Dictionary = c.enemies._residents.get(c.enemies._actors.get(state.actor,""),{})
	if s.is_empty() or s.request.slot not in c.enemies.ambient.summons.SLOTS or s.request.context!=c.enemies.Ambient.CONTEXT or s.get("inventory")!=state.source.inventory: return false
	var container: String = a._id_key(s.inventory)
	var keys: Array = a.collections._members.get(container,{}).keys()
	for key: String in keys:
		var r: Dictionary = a._possessions[key]
		if r.custody.owner!=state.actor or r.state.equipped or r.state.quest or not r.state.bindings.is_empty(): return false
	for key: String in keys:
		a.collections._members[container].erase(key)
		a.collections._ordered[container].erase(key)
		a._possessions.erase(key)
		retire_identity(key)
		a.condition._profiles.erase(key)
		a.condition._episodes.erase(key)
	if not keys.is_empty():
		a.collections._containers[container].revision += 1
		a.collections._serial += 1
		a._serial += 1
		a._ordinary_proof.clear()
	return true
func banish_inventory(owner: Object, scope: String, actor: String) -> Dictionary:
	var a := authority(); var c := core()
	if owner != c.enemies or not owner._banished.has(actor) or owner._banished[actor].request.session != scope or not banish_ready(actor): return fail("Exact settled NPC banishment custody required.")
	return _discard_inventory(owner,actor)

func discard_candidate(owner: Object, state: Dictionary) -> Dictionary:
	var c := core()
	if owner!=c.enemies or state.request.session!=c.gates.session or not is_same(owner._operations.get(state.request.operation),state) or not owner._terminal(state) or state.request.slot not in owner.ambient.summons.SLOTS or state.registered or not banish_ready(state.actor):
		return fail("Private retired summon required.")
	var settled: Dictionary = c.items.settle_enemy_construction(owner,state.request.session,state.actor)
	if not settled.ok or not state.has("inventory"): return settled
	return _discard_inventory(owner,state.actor)

func _discard_inventory(owner: Object, actor: String) -> Dictionary:
	var a := authority()
	# Retire only possessions still carried by the disappearing actor. Previously
	# transferred/dropped property has another custodian and remains untouched.
	for key: String in a._possessions.keys():
		var r: Dictionary = a._possessions[key]
		if r.custody.owner != actor: continue
		if r.custody.has("container"):
			var ck: String = a.collections._key(r.custody.container)
			a.collections._members.get(ck,{}).erase(key)
		a._possessions.erase(key); _stored.erase(key); a.condition._profiles.erase(key); a.condition._episodes.erase(key)
	for key: String in a.collections._containers.keys():
		if a.collections._containers[key].owner != actor: continue
		a.collections._containers.erase(key); a.collections._members.erase(key); a.collections._ordered.erase(key)
	a.equipment._actors.erase(actor)
	var binding: Dictionary = a._contexts.get(owner.get_instance_id(),{})
	if not binding.is_empty(): binding.contexts.erase(actor)
	for key: String in a.loot._assigned.keys():
		if a.loot._assigned[key].get("source") == actor: a.loot._assigned.erase(key)
	a._serial += 1; a._ordinary_proof.clear()
	return {"ok":true}
func expiry_current(packet: Dictionary) -> bool:
	return not _expiry.is_empty() and _expiry.get("packet") == packet and core().timed_effects.calendar_facade.object_current(packet,false)
func expire(packet: Dictionary) -> Dictionary:
	var a := authority(); var c := core()
	if not c.timed_effects.calendar_facade.object_current(packet,false): return fail("Exact TIME object-expiry dispatch required.")
	if _expiry.is_empty():
		var keys := []
		for key: String in a._possessions:
			var record: Dictionary = a._possessions[key]
			if record.state.summoned and int(record.state.expiry) <= int(packet.timestamp): keys.append(key)
		keys.sort()
		if keys.size() > 1: keys.resize(1) # TIME's work budget, without dropping later units.
		_expiry = {"packet":packet.duplicate(true),"keys":keys,"cursor":0,"current":{}}
	elif _expiry.packet != packet: return fail("Finish the assigned item expiry first.")
	while int(_expiry.cursor) < _expiry.keys.size():
		var key: String = _expiry.keys[_expiry.cursor]
		if _expiry.current.is_empty():
			var record: Dictionary = a._possessions.get(key,{})
			if record.is_empty(): _expiry.cursor += 1; continue
			if record.state.quest or not record.state.bindings.is_empty() or a.outdoor.held(key):
				return fail("Protected temporary custody needs its disposition before removal.")
			var checked := temporary_valid(record)
			if not checked.ok: return checked
			var equipment_actor := ""
			for actor: String in a.equipment._actors:
				if a.equipment._actors[actor].items.has(key): equipment_actor = actor; break
			if a.condition._pending.has(equipment_actor) or a.equipment._pending.has(equipment_actor) or not a._operation.is_empty(): return fail("Finish the current ITEM source settlement before expiry.")
			var transition := {}; var after := {}
			if record.state.equipped:
				var actor: String = equipment_actor
				var before: Dictionary = a.equipment._actors.get(actor,{})
				if before.is_empty() or not before.items.has(key): return fail("Temporary equipped source lacks its actual arrangement.")
				after = before.duplicate(true); after.items.erase(key); after.revision += 1
				var request := {"session":packet.session,"actor":actor,"context":before.context,"inventory":before.inventory,"layout":before.layout}
				var departed: Dictionary = record.duplicate(true); departed.state.equipped = false
				var protection: Dictionary = a.equipment._protection_plan(request,before,{key:departed},{})
				if not protection.ok: return protection
				# Surviving slots keep their existing grants. Only the departing
				# mapping could require a separate removal participant.
				var mapping: Dictionary = a.equipment._mapping(request,record)
				if not mapping.ok or not mapping.value.get("powers",[]).is_empty(): return fail("Temporary source requires a removal participant.")
				transition = {"contract":a.equipment.TRANSITION,"session":packet.session,"operation":"expiry-"+key,"actor":actor,"inventory":before.inventory.duplicate(true),"layout":before.layout,"action":"expiry","before":before.items.duplicate(true),"after":after.items.duplicate(true),"outgoing":[before.items[key].duplicate(true)],"incoming":{},"protection":protection,"powers":{},"removal":[],"phase":"complete"}
			var carried: Dictionary = a.equipment._actors.get(c.player_actor,{}).get("inventory",{})
			var notify: bool = equipment_actor == c.player_actor or (not carried.is_empty() and record.custody.get("container") == carried)
			_expiry.current = {"key":key,"record":record.duplicate(true),"transition":transition,"after":after,"phase":"publish","notify":notify}
		var w: Dictionary = _expiry.current
		if w.phase == "publish":
			# Callback-free ITEM publication removes the complete unit count and its
			# equipment references together. The retained transition only finishes
			# required CHAR/COMBAT consumers; SAVE remains blocked until release.
			var record: Dictionary = w.record
			if not w.transition.is_empty(): a.equipment._actors[w.transition.actor] = w.after.duplicate(true)
			if record.custody.has("container"):
				var container: Dictionary = record.custody.container
				var ck: String = a.collections._key(container)
				a.collections._members[ck].erase(key); a.collections._containers[ck].revision += 1; _reorder(container)
			a._possessions.erase(key); retire_identity(key)
			a.condition._profiles.erase(key); a.condition._episodes.erase(key)
			a._serial += 1; a._ordinary_proof.clear(); w.erase("record"); w.phase = "powers"
			if record.state.enchanted: c.casting.item_expired(self,record.id)
			if record.custody.has("container") and c.world.piles.owns_container(record.custody.owner,record.custody.container):
				c.interactions.invalidate_pile(record.custody.owner)
				c.world.piles.collect_one(record.custody.owner)
		if w.phase == "powers":
			if not w.transition.is_empty():
				var released: Dictionary = a.enchantments.held.expire(self,packet,w)
				if not released.ok: return released
			w.phase = "protection"
		if w.phase == "protection":
			if not w.transition.is_empty():
				var t: Dictionary = w.transition
				a.equipment._protection_permit = {"session":packet.session,"actor":t.actor,"revision":w.after.revision,"sources":t.protection.sources,"policy":t.protection.policy}
				var result: Dictionary = c.actors.protection.commit(packet.session,t.actor,int(w.after.revision),t.protection.sources,t.protection.policy)
				a.equipment._protection_permit.clear()
				if not result.ok: return result
			w.phase = "combat"
		if w.phase == "combat":
			if not w.transition.is_empty() and c.player_combat.participates(packet.session,w.transition.actor):
				var result: Dictionary = c.player_combat.equipment_complete(w.transition)
				if not result.ok: return result
				c.player_combat.release_equipment_transition(a.equipment,w.transition.operation)
			w.phase = "done"
		_expiry.cursor += 1; _expiry.current = {}
		if w.notify:
			possession_expired.emit(packet.session,key)
			if _expiry.get("packet") != packet: return fail("Expiry session retired during notification.")
	return {"ok":true}
func release_expiry(packet: Dictionary) -> Dictionary:
	if not core().timed_effects.calendar_facade.object_current(packet,true): return fail("Exact fulfilled TIME expiry consumer required.")
	if _expiry.get("packet") != packet or int(_expiry.get("cursor",0)) != _expiry.get("keys",[]).size() or not _expiry.get("current",{}).is_empty(): return fail("Assigned expiry is unfinished.")
	_expiry.clear(); return {"ok":true}

extends RefCounted
## COMBAT owns activation/frequency. MAGIC owns one binary exposure save and
## lifecycle admission, retaining this assignment only until COMBAT releases it.
const Rules = preload("res://scripts/data/condition_rules.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _owner: WeakRef
var work := {}
var pending := {} # Completed phase results still owed to their live COMBAT target.
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return _owner.get_ref().fail(reason)
func binding(id: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var read: Dictionary = a._core.get_ref().magic.definitions.query(Rules.DOMAIN,"profiles",id)
	if not read.ok or read.record.value.kind != "contact": return fail("Required ordinary creature exposure binding absent.")
	return {"ok":true,"value":read.record.value.value.duplicate(true),"signature":Hash.digest(read.record.value.value)}
func admitted(request: Dictionary, result: Dictionary) -> bool:
	var delivery: Dictionary = pending.get(request.operation,{})
	return delivery.get("request") == request and delivery.result == result

func phase(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if a._busy or not a.ready() or not c.physical.effect_request_current(a,request): return fail("Exact current COMBAT exposure assignment required.")
	if request.has("weapon") and (request.phase != "payload" or request.D0 <= 0 or c.items.coatings.pending.get("request") != request): return fail("Reserved weapon exposure required.")
	if pending.has(request.operation):
		return pending[request.operation].result.duplicate(true) if pending[request.operation].request == request else fail("Physical operation identity changed.")
	if work.is_empty(): work = {"request":request.duplicate(true),"phase":"prepare"}
	elif work.request != request: return fail("The previous physical exposure needs its actual consumer.")
	a._busy = true
	var result: Variant = _advance()
	a._busy = false
	if result is Dictionary and result.get("ok",false):
		if not a._application.is_empty():
			var released: Dictionary = a.release(request.operation)
			if not released.ok: return released
		pending[request.operation] = {"request":request.duplicate(true),"result":result.duplicate(true)}
		work.clear()
	return result if result is Dictionary else fail("Physical exposure callback failed.")
func _result(kind: String) -> Dictionary:
	work.phase = "done"
	work.result = {"ok":true,"session":work.request.session,"operation":work.request.operation,"phase":work.request.phase,"kind":kind,"pending_physical":int(work.request.Dp),"receipt":{"condition":work.request.operation}}
	return work.result.duplicate(true)
func _advance() -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref(); var request: Dictionary = work.request
	if work.phase == "done": return work.result.duplicate(true)
	if work.phase == "prepare":
		var effect: String
		if request.has("weapon"):
			effect = request.weapon.coating.effect
		else:
			var bound := binding(request.definition.record)
			if not bound.ok: return bound
			work.binding = bound
			effect = bound.value.model
		var entry := {"effect":effect,"settings":{}}
		var model: Dictionary = a.model(entry.effect)
		if not model.ok: return model
		if model.value.save_type not in ["poison","disease"]: return fail("Explicit physical poison/disease save type required.")
		if request.has("weapon") and not preload("res://scripts/data/condition_contact_capabilities.gd").weapon_model(model.value): return fail("Specific weapon exposure required.")
		work.model = model.value; work.effect = entry.effect
		var eligible: Dictionary = a.eligible({"session":request.session},entry,request.target)
		if not eligible.ok: return eligible
		if not eligible.eligible: return _result("resisted")
		if (model.value.recipients == "living-self" and request.actor != request.target) or (model.value.recipients == "living-others" and request.actor == request.target): return _result("resisted")
		var checked: Dictionary = a.validate_component(entry,1)
		if not checked.ok: return checked
		var loaded: Dictionary = c.health_effects._load()
		if not loaded.ok: return loaded
		var defender: Dictionary = c.actors.magic_defender(request.session,request.target,c.health_effects._policy)
		if not defender.ok: return defender
		if Math.hard_immune(defender,model.value.action): return _result("resisted")
		work.saved = Math.save_score(defender,4 if model.value.save_type == "poison" else 64,c.health_effects._policy.save,int(model.value.save_modifier))
		# DFU's compound DiseaseOrPoison element maps to the native poison ward.
		# This is RULE17's initial cancellation, never spell interception.
		if request.has("weapon") and work.saved.early: return _result("resisted")
		work.elemental = c.timed_effects.elemental_chance(request.target,"poison"); work.phase = "elemental"
	if work.phase == "elemental":
		if int(work.elemental) > 0:
			var rolled: Dictionary = a._roll([1,100])
			if not rolled.ok: return rolled
			work.elemental_roll = rolled.value
			if int(rolled.value) <= int(work.elemental): return _result("resisted")
		work.phase = "save"
	if work.phase == "save":
		if work.saved.early: return _result("resisted")
		var rolled: Dictionary = a._roll([1,100])
		if not rolled.ok: return rolled
		work.retained = Math.retained(int(work.saved.score),int(rolled.value),int(c.health_effects._policy.save.margin)); work.phase = "admit"
		if int(work.retained) == 0: return _result("resisted")
	if work.phase == "admit":
		if a._application.is_empty():
			var source := {"caster":request.actor,"attack":request.attack,"component":request.component,"effect":work.effect}
			if request.has("weapon"):
				# Native MAGIC records require plain string keys.
				source.merge({"kind":"weapon","item":request.weapon.id.number})
				source["signature"] = weapon_signature(source,work.model)
			else:
				source.merge({"kind":"physical","contact":request.definition.record,"contact_signature":work.binding.signature})
			a._application = {"operation":request.operation,"actor":request.target,"model":work.model.duplicate(true),"source":source,"phase":"select"}
		elif a._application.operation != request.operation: return fail("Previous condition application is not released.")
		var result: Dictionary = a._apply()
		if not result.ok: return result
		return _result("applied" if result.accepted else "resisted")
	return fail("Unsupported physical condition phase.")
## Original identities remain attribution after death, item removal or departure.
static func weapon_signature(source: Dictionary, model: Dictionary) -> String:
	return Hash.digest_plain([source.caster,source.attack,source.component,source.item,source.effect,model])

func release(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if a._busy or not c.physical.effect_request_current(a,request,true) or pending.get(request.operation,{}).get("request") != request: return fail("Exact consumed COMBAT exposure result required.")
	pending.erase(request.operation); return {"ok":true}
func retire() -> void: work.clear(); pending.clear()

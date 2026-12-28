extends RefCounted
## CHAR-019 current contributions. No event history. A transition takes the
## actual CHAR revision and publishes the prepared book and actor together.
const Rules = preload("res://scripts/data/transformation_rules.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var _owner: WeakRef
var media_provider: WeakRef

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func core() -> RefCounted: return _owner.get_ref()._core.get_ref()
func fail(why: String) -> Dictionary: return {"ok":false,"kind":"invalid_form","reason":why}

func current() -> Dictionary:
	var c := core()
	return c.actors._actors.get(c.player_actor,{}).get("record",{}).get("transformation",{}).duplicate(true)

func _resolve(identity: Dictionary, sources: Variant, next_entry: Variant) -> Dictionary:
	if not sources is Dictionary or sources.is_empty() or sources.size()>16 or not Rules.N.integer(next_entry,0,9007199254740991): return fail("Invalid condition links.")
	var c := core()
	var form := {"sources":sources.duplicate(true),"next_entry":next_entry,"active":"","vampire":false,"beast":false,"morph":"","label":"","art":{},"attributes":{},"skills":{},"abilities":{},"immunity":0,"hazards":[],"minimum_rank":0,"suppress":[],"bindings":{}}
	var ids: Array = sources.keys()
	if not ids.all(func(id): return Rules.IDs.valid_id(id)): return fail("Invalid condition identity.")
	ids.sort()
	var priority := -1
	var morph_priority := -1
	var entered := ""
	for id: String in ids:
		var read: Dictionary = c.actors.definitions.query("magic.definitions","catalog",id)
		if not read.ok or read.record.value.kind!="transformation" or not sources[id] is bool: return fail("A required transformation is missing.")
		var rule: Dictionary = read.record.value
		for other: String in ids:
			if other!=id and other not in rule.compatible: return fail("Those conditions cannot coexist.")
		form.bindings[id] = Hash.digest(rule)
		if rule.family=="vampire":
			form.vampire = true
			if not sources[id]: return fail("Vampirism requires its active identity.")
		else:
			if sources[id]:
				if not entered.is_empty(): return fail("Only one beast form can be active.")
				entered = id
			if int(rule.priority)>morph_priority:
				form.morph = id
				morph_priority = int(rule.priority)
		for field in ["attributes","skills"]:
			for key: String in rule[field]:
				form[field][key] = int(form[field].get(key,0))+int(rule[field][key])
		form.immunity |= int(rule.immunity)
		for key: String in rule.hazards:
			if key not in form.hazards: form.hazards.append(key)
		for spell: String in rule.abilities:
			if not form.abilities.has(spell): form.abilities[spell] = []
			form.abilities[spell].append(id)
		if sources[id] and int(rule.priority)>priority:
			priority = int(rule.priority)
			form.active = id
			form.beast = rule.family=="lycanthrope"
			form.label = rule.label
			form.minimum_rank = int(rule.minimum_rank)
			form.suppress = rule.suppress.duplicate()
			form.art = rule.appearance.duplicate()
			var race := Rules.RACES.find(identity.race)
			if race<0 or identity.gender not in ["male","female"]: return fail("Unmapped birth appearance.")
			form.art["face"] = 0 if form.beast else race+(8 if identity.gender=="male" else 0)
	# Priority chooses the next voluntary entry. An already entered beast
	# owns reversion until it actually leaves, even after another grant.
	if not entered.is_empty():
		if next_entry==0: return fail("An entered beast requires its entry deadline.")
		form.morph = entered
	# The shared Morph Self timer survives changes in priority. Release
	# only with the last lycanthrope. Native facts must equal this result.
	if form.morph=="": form.next_entry = 0
	if form.active!="":
		var rule: Dictionary = c.actors.definitions.query("magic.definitions","catalog",form.active).record.value
		for spell: String in rule.form_abilities:
			if not form.abilities.has(spell): form.abilities[spell] = []
			if form.active not in form.abilities[spell]: form.abilities[spell].append(form.active)
	return {"ok":true,"value":form}

func valid(record: Dictionary) -> bool:
	if not record.has("transformation"): return true
	var fact: Variant = record.transformation
	if record.has("enemy") or not fact is Dictionary: return false
	var resolved := _resolve(record.identity,fact.get("sources"),fact.get("next_entry"))
	return resolved.ok and fact==resolved.value and _appearance(record.identity,fact)

func _appearance(identity: Dictionary, form: Dictionary) -> bool:
	var provider: RefCounted = media_provider.get_ref() if media_provider != null else null
	if provider == null or provider.inventory_art == null: return false
	var art: RefCounted = provider.inventory_art
	if not art.appearance_sources(identity).ok: return false
	# A dormant condition must also be able to take its declared form.
	for id: String in form.get("sources",{}):
		var read: Dictionary = core().actors.definitions.query("magic.definitions","catalog",id)
		if not read.ok: return false
		var rule: Dictionary = read.record.value
		var face := Rules.RACES.find(identity.race)+(8 if identity.gender=="male" else 0) if rule.family=="vampire" else 0
		if not art.doll_source(rule.appearance.background).ok or not art.doll_source(rule.appearance.head,face).ok: return false
	return true

func may_morph(actor: String) -> Dictionary:
	var c := core()
	var form := current()
	if actor!=c.player_actor or form.get("morph","")=="": return fail("You cannot change form.")
	var record: Dictionary = c.actors._actors[actor].record
	if not _appearance(record.identity,form): return fail("Required birth or transformation artwork unavailable.")
	if form.sources[form.morph]: return {"ok":true}
	var now: int = c.calendar.committed_ms(c.gates.session)
	if form.next_entry>now or now>9007199254740991-86400000: return fail("You must wait before changing form again.")
	if not form.active.is_empty():
		var rule: Dictionary = c.actors.definitions.query("magic.definitions","catalog",form.morph)
		var current_rule: Dictionary = c.actors.definitions.query("magic.definitions","catalog",form.active)
		if not rule.ok or not current_rule.ok or rule.record.value.priority<=current_rule.record.value.priority:
			return fail("Another condition controls your appearance.")
	for slot: Dictionary in c.items.equipment._actors.get(actor,{}).get("items",{}).values():
		if slot.slot in ["right-hand","left-hand"]: return fail("Empty both hands before changing form.")
	return {"ok":true}

func morph(payload: Dictionary, operation: String) -> Dictionary:
	var c := core()
	var actor: String = payload.caster
	if not c.health_effects.utility_operation_current(operation,actor) or payload.session!=c.gates.session: return fail("Stale shapechange.")
	var form := current()
	if form.get("morph","")=="": return fail("Stale shapechange.")
	var result := change(c.health_effects,{"session":payload.session,"actor":actor,"revision":c.actors._actors[actor].record.revision,"id":form.morph,"action":"revert" if form.sources[form.morph] else "enter"},operation)
	if not result.ok: return result
	return {"ok":true,"kind":"changed-form","actual":1}

## The condition owner submits validated establishment/cure. Infection, clan
## and forced lunar clocks stay outside this transition.
func change(owner: Object, request: Dictionary, operation := "") -> Dictionary:
	var c := core()
	var a: RefCounted = _owner.get_ref()
	var actor: String = c.player_actor
	var scope: String = c.gates.session
	var magic: RefCounted = c.magic
	if not c.snapshot().ready or c.busy() or c._save_capture or not c.gates.safe or request.get("actor")!=actor or request.get("session")!=scope or not magic.initialized(scope,actor): return fail("Stale transformation.")
	if owner==c.conditions:
		if not owner.ready() or not owner.capture_ready() or c.casting.casting(actor) or request.get("action") not in ["establish","cure","enter","revert"]: return fail("Condition transition unavailable.")
	elif owner!=c.health_effects or not owner.utility_operation_current(operation,actor) or request.get("action") not in ["enter","revert"]: return fail("Unqualified transformation request.")
	var prior: Dictionary = a._actors[actor]
	if a._motion_custody.has(actor): return fail("Finish movement before changing form.")
	if request.get("revision")!=prior.record.revision or not Rules.IDs.valid_id(request.get("id")) or prior.record.current.health<=0 or a.rewards.active() or not magic._learning.is_empty(): return fail("Character state changed.")
	var id: String = request.id
	var before: Dictionary = prior.record.get("transformation",{})
	var sources: Dictionary = before.get("sources",{}).duplicate()
	var next: int = before.get("next_entry",0)
	match request.action:
		"establish":
			if sources.has(id): return {"ok":true,"changed":false}
			var read: Dictionary = a.definitions.query("magic.definitions","catalog",id)
			if not read.ok or read.record.value.kind!="transformation": return fail("Missing condition.")
			sources[id] = read.record.value.family=="vampire"
		"cure":
			if not sources.erase(id): return {"ok":true,"changed":false}
		"enter","revert":
			if before.get("morph")!=id: return fail("No matching active condition.")
			var enter: bool = request.action=="enter"
			if sources[id]==enter: return {"ok":true,"changed":false}
			var allowed := may_morph(actor)
			if not allowed.ok: return allowed
			sources[id] = enter
			if enter: next = c.calendar.committed_ms(scope)+86400000
	var resolved := _resolve(prior.record.identity,sources,next) if not sources.is_empty() else {"ok":true,"value":{}}
	if not resolved.ok: return resolved
	var form: Dictionary = resolved.value
	if request.action=="enter" and form.active!=id: return fail("Another condition controls your appearance.")
	if not _appearance(prior.record.identity,form): return fail("Required birth or transformation artwork unavailable.")
	var plan: Dictionary = magic.prepare_entitlements(self,actor,form.get("abilities",{}))
	if not plan.ok: return plan
	var begun: Dictionary = a._begin(scope,{},actor)
	if not begun.ok: return begun
	var record: Dictionary = prior.record.duplicate(true)
	if form.is_empty(): record.erase("transformation")
	else: record["transformation"] = form
	var career: Dictionary = a._career(record.career,record.choices)
	if not career.ok: return a._end(career)
	var derived: Dictionary = a._derive(record,prior.derived.sources,career)
	if not derived.ok: return a._end(derived)
	if not a._fresh() or not is_same(prior,a._actors.get(actor)) or magic.book_revision(actor)!=plan.revision or not c.timed_effects.career.scope==scope: return a._end(fail("Transformation inputs changed."))
	for pool: String in record.current:
		record.current[pool] = mini(record.current[pool],derived.limits[pool])
	if record.current.fatigue<=0: return a._end(fail("Recover before changing form."))
	if record.breath.reserve!=null: record.breath.reserve = mini(record.breath.reserve,derived.limits.breath)
	record.revision += 1
	a._forget_runtime_actor(actor)
	a._actors[actor] = {"record":record,"derived":derived,"definition":prior.definition}
	magic.publish_entitlements(self,actor,plan)
	a._end({})
	c.timed_effects.identity_changed(self,record,before.get("vampire",false))
	for intent: Dictionary in plan.remove: c.casting.invalidate(intent)
	return {"ok":true,"changed":true,"revision":record.revision}

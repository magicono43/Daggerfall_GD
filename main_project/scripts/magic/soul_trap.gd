extends RefCounted
## Current magical claims survive until expiry/removal. Lethal-attempt decisions
## survive only until CHAR's real consumer releases that unfinished operation.
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
var _owner: WeakRef
var _marks := {}
var _serial := 0
var _revision := 0
var _due_cache := {"revision":-1,"timestamp":Calendar.MAX}
var _lethal := {}
signal settled(session: String, outcome: String)
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func core() -> RefCounted: return _owner.get_ref().core()
func fail(reason: String) -> Dictionary: return _owner.get_ref().fail(reason)
func retire() -> void: _marks.clear(); _lethal.clear(); _serial = 0; _revision = 0; _due_cache = {"revision":-1,"timestamp":Calendar.MAX}
func capture_ready() -> bool: return _lethal.is_empty()
func eligible(target: String, profile: Dictionary) -> Dictionary:
	var c := core()
	if c.enemies.ambient.summons.living.has(target): return {"ok":true,"eligible":false}
	var npc: Dictionary = c.enemies.utility_actor(c.snapshot().session,target)
	if not npc.ok: return {"ok":true,"eligible":false}
	return {"ok":true,"eligible":npc.policy == "monster" and npc.categories.any(func(g): return g in profile.options.groups) and profile.options.souls.has(npc.body),"body":npc.body}
func source_key(caster: String, selection: Dictionary, entry: Dictionary, component: int, level: int) -> String:
	return Hash.digest([caster,selection.entry,selection.fingerprint,entry,component,level])
func ai_useful(caster: String, target: String, entry: Dictionary, profile: Dictionary, level: int, selection: Dictionary, component: int) -> Dictionary:
	var allowed := eligible(target,profile)
	if not allowed.ok: return allowed
	var duration: Dictionary = _owner.get_ref().validate_component(entry,level)
	if not allowed.eligible or not duration.ok or int(duration.get("units",0)) == 0 or Math.chance(entry.settings.chance,level) == 0: return {"ok":true,"useful":false}
	var containers: Dictionary = core().items.utility.soul_candidates(caster,profile.options.souls[allowed.body])
	if not containers.ok: return containers
	if not containers.available or containers.candidates.is_empty(): return {"ok":true,"useful":false}
	var source := "" if selection.is_empty() else source_key(caster,selection,entry,component,level)
	var records: Dictionary = _marks.get(target,{})
	var matching := 0
	for r: Dictionary in records.values():
		if r.effect == entry.effect: matching += 1
		if (not source.is_empty() and r.source == source) or (source.is_empty() and r.caster == caster and r.effect == entry.effect and int(r.level) == level):
			return {"ok":true,"useful":int(r.expiry)-int(core().calendar.query().timestamp) <= int(profile.options.ai_refresh_units)*int(profile.options.unit_ms)}
	return {"ok":true,"useful":records.size() < 128 and matching < int(profile.options.maximum_marks)}
func admit(payload: Dictionary, entry: Dictionary, target: String, _operation: String, component: int) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c := core()
	var read: Dictionary = a.model(entry.effect)
	if not read.ok: return read
	var profile: Dictionary = read.value
	var allowed := eligible(target,profile)
	if not allowed.ok: return allowed
	if not allowed.eligible: return {"ok":true,"kind":"ineligible","actual":0}
	var duration: Dictionary = a.validate_component(entry,int(payload.power.level))
	if not duration.ok: return duration
	if int(duration.units) == 0: return {"ok":true,"kind":"no-effect","actual":0}
	var now: int = int(c.calendar.query().timestamp)
	var source: String = source_key(payload.caster,payload.selection,entry,component,int(payload.power.level))
	var records: Dictionary = _marks.get(target,{})
	for r: Dictionary in records.values():
		if r.source != source: continue
		if int(duration.duration_ms) > Calendar.MAX-int(r.expiry): return fail("Extended Soul Trap lifetime exceeds the supported calendar domain.")
		r.expiry += int(duration.duration_ms); _revision += 1
		return {"ok":true,"kind":"merged","actual":1}
	if records.size() >= 128 or records.values().filter(func(r): return r.effect == entry.effect).size() >= int(profile.options.maximum_marks): return {"ok":true,"kind":"source-limit","actual":0}
	if _serial >= 9007199254740990: return fail("Soul claim identity exhausted.")
	var soul_id: String = profile.options.souls[allowed.body]
	var soul: Dictionary = c.magic.definitions.query("magic.objects","profiles",soul_id)
	if not soul.ok or soul.record.value.kind != "soul": return fail("Required captured soul definition unavailable.")
	_serial += 1
	var expiry: int = now+int(duration.duration_ms)
	if profile.options.alignment == "shared": expiry = (now/int(profile.options.unit_ms)+int(duration.units))*int(profile.options.unit_ms)
	var r := {"id":"soul-mark-"+str(_serial),"order":_serial,"target":target,"caster":payload.caster,"spell":payload.selection.spell,"spell_signature":payload.selection.fingerprint,"entry_id":payload.selection.entry,"component":component,"source":source,"effect":entry.effect,"signature":Hash.digest(profile),"level":int(payload.power.level),"chance":Math.chance(entry.settings.chance,int(payload.power.level)),"expiry":expiry,"bundle":payload.cast,"soul":soul_id,"soul_signature":Hash.digest(soul.record.value)}
	records[r.id] = r; _marks[target] = records; _revision += 1
	return {"ok":true,"kind":"applied","actual":1}
## A Wabbajack change preserves each claim's caster, chance and deadline.
## Require a supported replacement soul for every live claim before MOVE
## changes shape. The same slot never becomes a fresh exposure or roll.
func prepare_form(actor: String, archetype: Dictionary, body: Dictionary) -> Dictionary:
	if not _marks.has(actor): return {"ok":true}
	var rows: Dictionary = _marks[actor].duplicate(true)
	for mark: Dictionary in rows.values():
		var read: Dictionary = _owner.get_ref().model(mark.effect)
		if not read.ok or Hash.digest(read.value)!=mark.signature: return {"ok":false}
		var options: Dictionary = read.value.options
		if archetype.policy!="monster" or body.group not in options.groups or not options.souls.has(archetype.body): return {"ok":false}
		mark.soul = options.souls[archetype.body]
		var soul: Dictionary = core().magic.definitions.query("magic.objects","profiles",mark.soul)
		if not soul.ok or soul.record.value.kind!="soul": return {"ok":false}
		mark.soul_signature = Hash.digest(soul.record.value)
	return {"ok":true,"marks":rows}

func publish_form(owner: RefCounted, actor: String, plan: Dictionary) -> void:
	assert(owner==core().enemies and owner._busy)
	if plan.has("marks"):
		_marks[actor] = plan.marks
		_revision += 1

func next_due() -> int:
	if int(_due_cache.revision) == _revision: return int(_due_cache.timestamp)
	var due: int = Calendar.MAX
	for records: Dictionary in _marks.values():
		for r: Dictionary in records.values(): due = mini(due,int(r.expiry))
	_due_cache = {"revision":_revision,"timestamp":due}; return due
func expire(timestamp: int) -> void:
	var actors: Array = _marks.keys(); actors.sort()
	for actor: String in actors:
		var changed := false
		for id: String in _marks[actor].keys():
			if int(_marks[actor][id].expiry) <= timestamp: _marks[actor].erase(id); _revision += 1; changed = true
		if _marks[actor].is_empty(): _marks.erase(actor)
		if changed: break # One recipient per TIME dispatch; later due work is retained.
func dispellable(actor: String) -> Dictionary:
	var result := []
	for r: Dictionary in _marks.get(actor,{}).values():
		var read: Dictionary = _owner.get_ref().model(r.effect)
		if not read.ok or Hash.digest(read.value) != r.signature: return fail("Required current soul policy unavailable.")
		if read.value.options.dispellable: result.append(r.duplicate(true))
	return {"ok":true,"marks":result}
func remove_selected(owner: Object, request: Dictionary) -> Dictionary:
	if owner != core().health_effects.counter or not owner.removal_current(request): return fail("Exact current Dispel removal required.")
	var removed := []
	var records: Dictionary = _marks.get(request.actor,{})
	for id: String in request.ids:
		if records.has(id): records.erase(id); removed.append(id); _revision += 1
	if records.is_empty(): _marks.erase(request.actor)
	return {"ok":true,"removed":removed}
func actor_defeated(fact: Dictionary) -> void:
	if fact.get("session") != _owner.get_ref()._scope: return
	if _marks.has(fact.actor): _marks.erase(fact.actor); _revision += 1
	for actor: String in _marks.keys():
		for id: String in _marks[actor].keys():
			if _marks[actor][id].caster == fact.actor: _marks[actor].erase(id); _revision += 1
		if _marks[actor].is_empty(): _marks.erase(actor)
func lethal_current(request: Dictionary) -> bool:
	var c := core()
	var event: Dictionary = c.actors._actors.get(request.get("actor"),{}).get("record",{}).get("lethal",{}).get("events",{}).get(request.get("caller"),{}).get(request.get("operation"),{})
	return c.actors.lethal.current(request) and event.get("request") == request and event.get("phase") == "evaluation"
func _skip_claim(work: Dictionary) -> void:
	work.decisions.erase(work.claims[work.cursor].id)
	work.claims[work.cursor] = {}; work.cursor += 1; work.capture = {}
## Marks resolve in application order. Only a kill attributed to the
## equipped owner can then offer an automatic claim on that exact Star.
func _automatic(request: Dictionary) -> Dictionary:
	var c := core()
	var actor: String = request.attribution.source
	if actor!=c.player_actor or actor==request.actor: return {"ok":true}
	for source: Dictionary in c.items.enchantments.equipped_artifacts(actor,"star"):
		if c.items.utility._stored.has(c.items._id_key(source.id)): continue
		var read: Dictionary = _owner.get_ref().model("soul-trap")
		if not read.ok: return read
		var allowed := eligible(request.actor,read.value)
		if not allowed.eligible: return {"ok":true}
		var id: String = read.value.options.souls[allowed.body]
		var soul: Dictionary = c.magic.definitions.query("magic.objects","profiles",id)
		if not soul.ok or soul.record.value.kind!="soul": return fail("Required automatic soul definition unavailable.")
		return {"ok":true,"claim":{"id":"star-"+source.id.number,"star":source.id,"caster":actor,"effect":"soul-trap","signature":Hash.digest(read.value),"soul":id,"soul_signature":Hash.digest(soul.record.value)}}
	return {"ok":true}

func resolve_lethal(request: Dictionary) -> Dictionary:
	if not lethal_current(request): return fail("Exact retained CHAR lethal attempt required.")
	var key: String = Hash.digest(request)
	if not _lethal.has(key):
		var records: Array = _marks.get(request.actor,{}).values().duplicate(true)
		records.sort_custom(func(x,y): return int(x.order) < int(y.order))
		var automatic := _automatic(request)
		if not automatic.ok: return automatic
		if automatic.has("claim"): records.append(automatic.claim)
		if records.is_empty(): return {"ok":true,"prevented":false,"captured":false,"reason":"ordinary-death"}
		_lethal[key] = {"request":request.duplicate(true),"claims":records,"cursor":0,"decisions":{},"capture":{},"result":{}}
	var w: Dictionary = _lethal[key]
	if not w.result.is_empty(): return w.result.duplicate(true)
	var c := core(); var a: RefCounted = _owner.get_ref()
	while int(w.cursor) < w.claims.size():
		var r: Dictionary = w.claims[w.cursor]
		var caster: Dictionary = c.actors.vital_projection(request.session,r.caster)
		if not caster.ok or caster.zero_health or (not r.has("star") and int(r.expiry) <= int(c.calendar.query().timestamp)): _skip_claim(w); continue
		var read: Dictionary = a.model(r.effect)
		if not read.ok or Hash.digest(read.value) != r.signature: return fail("The retained soul claim requires its original compatible policy.")
		var soul: Dictionary = c.magic.definitions.query("magic.objects","profiles",r.soul)
		if not soul.ok or Hash.digest(soul.record.value) != r.soul_signature: return fail("The retained soul claim requires its compatible soul definition.")
		if not w.decisions.has(r.id):
			var access: Dictionary = c.items.utility.soul_access(a,request,r.caster)
			if not access.ok: return access
			if not access.available: _skip_claim(w); continue
			var rolled: Dictionary = {"ok":true,"success":true} if r.has("star") else a.roll(int(r.chance))
			if not rolled.ok: return rolled
			w.decisions[r.id] = rolled.success
		if not w.decisions[r.id]:
			if r.caster == c.player_actor: w["feedback"] = "trap-fail"
			_skip_claim(w); continue
		var captured: Dictionary = c.items.utility.capture_soul(a,request,r,w.capture)
		if not captured.ok: return captured
		if captured.get("unavailable",false): _skip_claim(w); continue
		var prevent: bool = not captured.captured and read.value.options.no_container == "prevent"
		# Only the winning claim speaks. A mod can allow ordinary death on
		# an empty inventory, so survival must come from the actual decision.
		w.erase("feedback")
		if r.caster == c.player_actor:
			w["feedback"] = "trap-success" if captured.captured else "trap-survival" if prevent else "trap-empty"
		w.result = {"ok":true,"prevented":prevent,"captured":captured.captured,"reason":"soul-trap-no-container" if prevent else "soul-captured" if captured.captured else "ordinary-death"}
		return w.result.duplicate(true)
	w.result = {"ok":true,"prevented":false,"captured":false,"reason":"ordinary-death"}
	return w.result.duplicate(true)
func capture_current(request: Dictionary, caster: String) -> bool:
	var w: Dictionary = _lethal.get(Hash.digest(request),{})
	return lethal_current(request) and not w.is_empty() and int(w.cursor) < w.claims.size() and w.claims[w.cursor].caster == caster
func release_lethal(owner: Object, request: Dictionary) -> Dictionary:
	var c := core()
	if owner != c.actors.lethal or not owner.current(request,true): return fail("Exact current CHAR lethal-result consumer required.")
	var event: Dictionary = c.actors._actors[request.actor].record.get("lethal",{}).get("events",{}).get(request.caller,{}).get(request.operation,{})
	if event.get("request") != request or event.get("phase") not in ["dead","prevented"]: return fail("Finish the assigned lethal result before releasing soul decisions.")
	var key: String = Hash.digest(request)
	var outcome: String = _lethal.get(key,{}).get("feedback","")
	_lethal.erase(key)
	if not outcome.is_empty(): settled.emit(request.session,outcome)
	return {"ok":true}

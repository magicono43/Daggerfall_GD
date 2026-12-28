extends RefCounted
## Current visit assignments. NPC/CHAR/MOVE/ITEM retain their own current actors.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Sources = preload("res://scripts/loc/dungeon_population.gd")
const Definitions = preload("res://scripts/data/definition_registry.gd")
const Archetypes = preload("res://scripts/data/enemy_archetypes.gd")
const ALTERNATE_SETTING := "npc/alternate_random_enemy_selection"
var alternate_random_enemy_selection := false
var _world: WeakRef
var state := {}
var _entry := {}
var _work := {} # Captured selected type, retained only until NPC delivers it.
var _batch := {} # One covered return. Keep source order and compiled policies across slices.
# Yield between sources, never inside an actor or a mod callback. The time
# target is soft. The count bound also covers cheap and excluded markers.
const SLICE_USEC := 40000
const SLICE_SOURCES := 6
func _init(world: RefCounted) -> void: _world = weakref(world)
func apply_settings(values: Dictionary) -> bool:
	# Hold the same policy across a partial entry and every construction retry.
	if not _entry.is_empty() or values.size() != 1 or typeof(values.get(ALTERNATE_SETTING)) != TYPE_BOOL: return false
	var changed: bool = alternate_random_enemy_selection != values[ALTERNATE_SETTING]
	alternate_random_enemy_selection = values[ALTERNATE_SETTING]
	if changed: _world.get_ref().visit.reserving()
	return true

static func _profile_guard(record: Dictionary, policy: Dictionary, level: int) -> String:
	# Guard the whole locked winner (including seed), original level and
	# effective branch. Never persist the derived table or a stream snapshot.
	return Hash.digest([Definitions.persistence_record(record),level,policy.correlation])

# Local to one assignment or validation. On restore the first source fixes
# the profile's branch. Every subsequent source must agree with its guard.
func _policy(cache: Dictionary, id: String, alternate: bool, level: int, site_seed := -1) -> Dictionary:
	if not cache.has(id):
		var p: Dictionary = core().actors.definitions.query("npc.archetypes","catalog",id)
		if not p.ok or p.record.value.kind != "population": return {}
		var definition: Dictionary = p.record.value
		if site_seed >= 0 and definition.get("classic_candidates") is Dictionary:
			definition = definition.merged({"classic_candidates":{"location_id":site_seed}},true)
		var policy := Archetypes.population_policy(definition,alternate,level).duplicate()
		policy.guard = _profile_guard(p.record,policy,level)
		if site_seed >= 0: policy.guard = Hash.digest([policy.guard,site_seed])
		policy.switchable = not p.record.value.get("classic_candidates",[]).is_empty()
		policy.mapped = policy.has("columns") or (not Archetypes.ordered(policy) and policy.candidates[0].has("flag"))
		cache[id] = policy
	return cache[id]

func core() -> RefCounted: return _world.get_ref()._core.get_ref()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"dungeon_population_unavailable","reason":reason}
func preflight(ticket: Dictionary, level: int) -> Dictionary:
	var sources: Dictionary = core().placement.assembly.enemy_sources(ticket)
	if not sources.ok: return sources
	if not N.integer(level,1,4096): return fail("Unsupported visit generation level.")
	var seen := {}
	var prepared := {}
	var profiles := {}
	for source: Dictionary in sources.sources.values():
		if not source.declaration.enabled or source.declaration.selection.kind == "excluded": continue
		var selection: Dictionary = source.declaration.selection
		if selection.kind == "profile" and not profiles.has(selection.id):
			var p: Dictionary = core().actors.definitions.query("npc.archetypes","catalog",selection.id)
			if not p.ok: return p
			profiles[selection.id] = Archetypes.level_visuals(p.record.value,level) if Archetypes.ordered(p.record.value) else []
		var band: Array = profiles.get(selection.id,[]) if selection.kind == "profile" else []
		for id: String in source.slot.archetypes:
			if not seen.has(id):
				var a: Dictionary = core().enemies._definition(id,"archetype")
				if not a.ok: return a
				var body: Dictionary = core().enemies._definition(a.record.value.body,"body")
				if not body.ok: return body
				seen[id] = a.record.value.visual
			if band.is_empty() or id in band: prepared[seen[id]] = true
	return {"ok":true,"archetypes":seen.keys(),"visuals":prepared.keys()}
func begin(owner: Object, ticket: Dictionary, actor: String) -> Dictionary:
	var c := core(); var w: RefCounted = _world.get_ref()
	if not c.visit_entry_current(owner,ticket) or ticket.scope != w._scope or not w._state.claims.is_empty() or not w._state.ownership.claims.is_empty(): return fail("Exact authorized ordinary visit required; claimed sources require QUEST integration.")
	if not _batch.is_empty() or (not _entry.is_empty() and _entry != ticket): return fail("Another entry owns population work.")
	var sources: Dictionary = c.placement.assembly.enemy_sources(w._ticket)
	if not sources.ok: return sources
	if state.is_empty():
		var level: int
		if c.crossing_current(ticket):
			level = w.visit.prepared_level(ticket)
		else:
			var p: Dictionary = c.actors.enemy_generation_context(ticket.scope,actor)
			if not p.ok: return p
			level = p.level
		if not N.integer(level,1,4096): return fail("Unsupported visit generation level.")
		var input: Dictionary = c.placement.assembly.layouts.location_inputs(c.actors.definitions,w._state.layout)
		if not input.ok: return input
		state = {"schema":"dungeon-population-state-v1","visit":w._state.visit.id,"context":{"level":level,"location":w._state.location,"dungeon_type":input.data.get("population",{}).get("dungeon_type",0),"claims":"ordinary-unclaimed-only-v1"},"sources":{}}
	_entry = ticket.duplicate(true)
	if c.crossing_current(ticket):
		_batch = {"sources":sources.sources.values(),"next":0,"policies":{}}
	var slots := []
	for s: Dictionary in sources.sources.values():
		if s.declaration.enabled and s.declaration.selection.kind != "excluded": slots.append(s.id)
	return {"ok":true,"slots":slots}
func initialize(owner: Object, ticket: Dictionary) -> Dictionary:
	var c := core()
	if not c.visit_entry_current(owner,ticket) or _entry != ticket: return fail("Exact population ticket required; inspection/rebinding cannot start a visit.")
	if _batch.is_empty(): return _populate(owner,ticket,false)
	if _batch.get("running",false): return fail("Population step already active.")
	_batch.running = true
	var result := _populate(owner,ticket,true)
	_batch.erase("running")
	return result

func _populate(owner: Object, ticket: Dictionary, returning: bool) -> Dictionary:
	var c := core()
	var w: RefCounted = _world.get_ref()
	var sources: Array
	var policies := {}
	var first := 0
	if returning:
		sources = _batch.sources
		policies = _batch.policies
		first = _batch.next
	else:
		var read: Dictionary = c.placement.assembly.enemy_sources(w._ticket)
		if not read.ok: return read
		sources = read.sources.values()
	var started := Time.get_ticks_usec() if returning else 0
	for index in range(first,sources.size()):
		if returning:
			if index > first and (index-first >= SLICE_SOURCES or Time.get_ticks_usec()-started >= SLICE_USEC):
				return {"ok":true,"pending":true}
			_batch.next = index+1
		var source: Dictionary = sources[index]
		if state.sources.has(source.id): continue
		if c.enemies.quest.suppressed.has(source.id):
			state.sources[source.id] = c.enemies.quest.suppressed[source.id].duplicate(true)
			continue
		var s: Dictionary = source.declaration
		var record := {"id":source.id,"identity":source.identity.duplicate(true),"definition":source.definition,"status":"disabled" if not s.enabled else "excluded" if s.selection.kind == "excluded" else "assigned","archetype":"","profile":"","profile_guard":"","slot_index":-1,"actor":"","reason":"disabled-source" if not s.enabled else ",".join(s.selection.pending)}
		if record.status in ["disabled","excluded"]:
			state.sources[source.id] = record; continue
		if _work.is_empty(): _work = record
		if _work.id != source.id: return fail("Pending source order changed.")
		var selected := _select(source,policies)
		if not selected.ok: return selected
		var request := {"session":ticket.scope,"operation":"population-"+Hash.digest([w._state.visit.id,source.identity]),"context":"dungeon-population","slot":source.id,"archetype":_work.archetype,"layout_ticket":w._ticket.duplicate(true)}
		var made: Dictionary = c.enemies.request(owner,request)
		if not made.get("prepared_return" if returning else "activated",false):
			if made.get("ok",false): return fail("Unexpected actor registration state.")
			if made.get("kind") != "exhausted" or s.required: return made
			_work.status = "absent"; _work.reason = "optional-placement-exhausted"
		else:
			_work.actor = made.actor
		_work.erase("_selected"); _work.erase("_index_ready")
		state.sources[source.id] = _work.duplicate(true)
		if not made.get("prepared_return",false): c.enemies.release_construction(owner,ticket.scope,request.operation)
		_work.clear()
	if returning:
		# Keep registration, grant delivery and publication in one final
		# non-yielding join. No actor has been made live between frames.
		if first < sources.size(): return {"ok":true,"pending":true}
		for record: Dictionary in state.sources.values():
			if record.status != "assigned" or c.enemies.quest.suppressed.has(record.id): continue
			var registered: Dictionary = c.enemies.register_return(self,ticket,record.actor)
			if not registered.ok: return registered
			_work = {"actor":record.actor}
			var spells: Dictionary = c.enemy_spells.prepare_return(self,ticket,record.actor)
			_work.clear()
			if not spells.ok: return spells
		_batch.clear()
	_entry.clear()
	return {"ok":true}
func _select(source: Dictionary, policies: Dictionary) -> Dictionary:
	var s: Dictionary = source.declaration
	if _work.get("_selected",false): return {"ok":true}
	if s.selection.kind == "fixed":
		_work.archetype = s.selection.id; _work._selected = true
		return {"ok":true}
	var policy := _policy(policies,s.selection.id,alternate_random_enemy_selection,state.context.level,int(source.get("site_seed",-1)))
	if policy.is_empty(): return fail("Required population profile absent.")
	_work.profile = s.selection.id
	_work.profile_guard = policy.guard
	var flag := int(s.guard.parameters.flags) if policy.correlation == "classic-flags" else -1
	var lease := {}
	if not policy.mapped or flag == 0:
		lease = core().population_random_source(self,_entry.scope)
		if not lease.ok: return lease
	if not _work.get("_index_ready",false):
		var index := flag
		if index == 0:
			var roll := Archetypes.Marker.fallback_slot(lease.source)
			if not roll.ok: return roll
			index = roll.value
		_work.slot_index = index; _work._index_ready = true
	if policy.mapped:
		var choices := Archetypes.population_choices(policy,_work.slot_index)
		if choices.size() != 1: return fail("Missing or ambiguous population flag binding.")
		_work.archetype = choices[0]
		_work._selected = true
		return {"ok":true}
	if Archetypes.ordered(policy):
		var roll: Dictionary = lease.source.bounded(policy.candidates.size())
		if not roll.ok: return roll
		_work.archetype = policy.candidates[roll.value]
		_work._selected = true
		return {"ok":true}
	# Independent sources never share a roll, even if their RDB flags match.
	if _work.slot_index >= 0:
		for id: String in state.sources:
			var prior: Dictionary = state.sources[id]
			if prior.profile == _work.profile and prior.slot_index == _work.slot_index and not prior.archetype.is_empty():
				_work.archetype = prior.archetype
				break
	if _work.archetype.is_empty():
		var total := 0
		for candidate: Dictionary in policy.candidates: total += int(candidate.weight)
		var roll: Dictionary = lease.source.bounded(total)
		if not roll.ok: return roll
		var index: int = roll.value
		for candidate: Dictionary in policy.candidates:
			index -= int(candidate.weight)
			if index < 0: _work.archetype = candidate.archetype; break
	_work._selected = true
	return {"ok":true}
func construction_context(owner: Object, request: Dictionary) -> Dictionary:
	if not construction_permitted(owner,request): return {"ok":false}
	return {"ok":true,"level":state.context.level}

func construction_permitted(owner: Object, request: Dictionary) -> bool:
	return core().visit_entry_current(owner,_entry) and request.get("session") == _entry.get("scope") and _work.has("id") and request.get("slot") == _work.id and request.get("archetype") == _work.archetype and request.get("context") == "dungeon-population" and request.get("layout_ticket") == _world.get_ref()._ticket
func validate(value: Variant, world: Dictionary) -> Dictionary:
	var c := core(); var a: Node = c.placement.assembly
	var input: Dictionary = a.layouts.location_inputs(c.actors.definitions,world.get("traversal",{}).get("dungeon",world.layout))
	if not input.ok: return input
	if not input.data.has("population"): return {"ok":value is Dictionary and value.is_empty()}
	if not value is Dictionary or value.size() != 4 or value.get("schema") != "dungeon-population-state-v1" or value.get("visit") != world.visit.id or not value.get("sources") is Dictionary or not value.get("context") is Dictionary or value.context.size() != 4 or not N.integer(value.context.get("level"),1,4096) or value.context.get("location") != input.data.location or value.context.get("dungeon_type") != input.data.population.dungeon_type or value.context.get("claims") != "ordinary-unclaimed-only-v1": return fail("Complete original captured population context required.")
	var expected: Dictionary = Sources.declarations(input,c.actors.definitions)
	if not expected.ok or value.sources.size() != expected.sources.size(): return fail("Population source set differs.")
	var actors := {}
	var correlations := {}
	var visit_policy := ""
	var policies := {}
	for id: String in expected.sources:
		var e: Dictionary = expected.sources[id]; var s: Dictionary = e.declaration
		var r: Variant = value.sources.get(id)
		if not r is Dictionary or r.size() != 10 or r.get("id") != id or r.get("identity") != e.identity or r.get("definition") != e.definition or r.get("status") not in ["assigned","absent","excluded","disabled"] or not r.get("reason") is String or not r.get("actor") is String or not r.get("archetype") is String or not N.integer(r.get("slot_index"),-1,65535): return fail("Required guarded population association differs: "+id)
		var status := "disabled" if not s.enabled else "excluded" if s.selection.kind == "excluded" else "assigned"
		if status in ["excluded","disabled"]:
			if r.status != status or r.actor != "" or r.archetype != "" or r.profile != "" or r.profile_guard != "" or r.slot_index != -1 or r.reason != ("disabled-source" if status == "disabled" else ",".join(s.selection.pending)): return fail("Excluded/disabled source gained an occupant.")
			continue
		if r.status not in ["assigned","absent"] or (r.status == "absent" and ((r.reason!="quest-replacement" and (s.required or r.reason!="optional-placement-exhausted")) or not r.actor.is_empty())) or r.archetype not in e.slot.archetypes: return fail("Required/optional selected source disposition differs.")
		if r.status == "assigned":
			if not r.reason.is_empty() or r.actor.is_empty() or actors.has(r.actor): return fail("Duplicate or missing actor source ownership.")
			actors[r.actor] = id
		if s.selection.kind == "profile":
			var policy := _policy(policies,s.selection.id,r.slot_index == -1,int(value.context.level),int(input.data.get("classic_dungeon",{}).get("seed",-1)))
			if policy.is_empty() or r.profile != s.selection.id or r.profile_guard != policy.guard: return fail("Required saved random profile changed.")
			if policy.switchable:
				if not visit_policy.is_empty() and visit_policy != policy.correlation: return fail("Inconsistent random selection within visit.")
				visit_policy = policy.correlation
			var index := int(s.guard.parameters.flags) if policy.correlation == "classic-flags" else -1
			if (index == 0 and r.slot_index not in [1,2,3,4,5,6]) or (index != 0 and r.slot_index != index): return fail("Original random slot context differs.")
			if r.archetype not in Archetypes.population_choices(policy,r.slot_index): return fail("Saved population differs from resolved marker flag or level window.")
			if r.slot_index >= 0:
				var key: String = r.profile+":"+str(r.slot_index)
				if correlations.get(key,r.archetype) != r.archetype: return fail("Correlated random sources differ.")
				correlations[key] = r.archetype
		elif r.profile != "" or r.profile_guard != "" or r.slot_index != -1: return fail("Fixed source acquired a random context.")
	return {"ok":true}
func validate_links(world: Dictionary, npc: Dictionary, foes := []) -> Dictionary:
	if world.get("area",{}).get("kind") in ["exterior","building"] and world.has("traversal"):
		return _world.get_ref().visit.validate_population(world,npc)
	if not world.has("population"):
		for record: Dictionary in npc.get("records",{}).values()+npc.get("banished",{}).values():
			if record.get("request",{}).get("context") == "dungeon-rest": return fail("Ambient actor requires a dungeon visit.")
		return {"ok":true}
	var linked := {}
	var replacements := {}
	for row in foes:
		if not row is Dictionary or not row.get("source") is String or not row.get("actor") is String: return fail("Invalid QUEST visit source.")
		var record: Dictionary = npc.get("records",{}).get(npc.get("actors",{}).get(row.actor),{})
		if record.is_empty() or record.request.context!="quest-member" or record.request.layout_ticket!={"layout":world.layout} or linked.has(row.actor): return fail("Missing quest resident.")
		linked[row.actor] = true
		if row.source!="":
			if replacements.has(row.source): return fail("Duplicate quest replacement.")
			replacements[row.source] = true
	for r: Dictionary in world.population.sources.values():
		if r.reason=="quest-replacement" and not replacements.erase(r.id): return fail("Unbound visit replacement.")
		if r.status != "assigned": continue
		if npc.get("banished",{}).has(r.actor):
			var absence: Dictionary = npc.banished[r.actor]
			if absence.request.context != "dungeon-population" or absence.request.slot != r.id or absence.request.archetype != r.archetype or absence.request.layout_ticket != {"layout":world.layout}: return fail("Banished visit source association differs: "+r.id)
			continue
		var key: String = npc.get("actors",{}).get(r.actor,"")
		var record: Dictionary = npc.get("records",{}).get(key,{})
		if record.is_empty() or record.actor != r.actor or record.request.context != "dungeon-population" or record.request.slot != r.id or record.request.archetype != r.archetype or record.request.layout_ticket != {"layout":world.layout} or record.player_level != world.population.context.level: return fail("Source-to-NPC association differs: "+r.id)
		linked[r.actor] = true
	# Ambient residents are independent of all authored marker assignments.
	# Check the actual resolved table for this visit, including current corpses.
	var policy := {}
	for record: Dictionary in npc.get("records",{}).values()+npc.get("banished",{}).values():
		var request: Dictionary = record.get("request",{})
		if request.get("context") != "dungeon-rest": continue
		if request.slot in core().enemies.ambient.summons.SLOTS:
			if request.layout_ticket!={"layout":world.layout} or linked.has(record.actor): return fail("Invalid summoned ally visit.")
			if npc.actors.has(record.actor): linked[record.actor] = true
			continue
		if policy.is_empty():
			var read: Dictionary = core().actors.definitions.query("time.rest","policies","dungeon")
			if not read.ok: return fail("Missing rest policy for encounter.")
			policy = read.record.value.get("encounters",{})
		var table: Array = policy.get("tables",{}).get(str(int(world.population.context.dungeon_type)),[])
		if request.layout_ticket != {"layout":world.layout} or request.archetype not in table or linked.has(record.actor):
			return fail("Invalid ambient dungeon association.")
		if npc.actors.has(record.actor): linked[record.actor] = true
	if not replacements.is_empty(): return fail("Missing replaced source.")
	if linked.size() != npc.get("actors",{}).size(): return fail("Extra NPC has no visit source.")
	return {"ok":true}
func retire() -> void: state.clear(); _entry.clear(); _work.clear(); _batch.clear()

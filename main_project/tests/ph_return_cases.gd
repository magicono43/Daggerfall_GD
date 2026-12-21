extends RefCounted
## Short earned visits through the ordinary exit and entrance. Exercise
## independent player settings, a prior rest gate and current native facts.
const Oracle = preload("res://tests/ph_stronghold_cases.gd")
const Review = preload("res://tests/ph_return_mods.gd")
const Roster = preload("res://tests/ph_ambient_roster_cases.gd")
const Settings = preload("res://tests/ph_population_setting_cases.gd")
const Poison = preload("res://tests/ph_weapon_poison.gd")
const Rest = preload("res://tests/ph_rest_cases.gd")
const Gate = preload("res://scripts/rule/dungeon_encounter.gd")
const Equal = preload("res://scripts/data/actor_input_formats.gd")
const PROFILE := "ground-melee-baseline"
const PURPOSES := ["npc-generation","npc-population","loot"]
var level := 16
var alternate := false
var baseline := {}
var announced := []
var table := Oracle.TABLE.duplicate()
var mode := ""
var pause_action := ""
var requester_read: RefCounted
var outside_items: Dictionary
var outside_sources: Dictionary

func configure(h) -> bool:
	mode = h.case_mode
	alternate = mode in ["high-alternate","high-loose","high-mapped"]
	if mode in Review.MODES: Review.publication(h,self)
	if not h.result().ok: return false
	var reader: bool = h.stage in ["reader","outside","returned"]
	# Writers open with the other option. Readers select the opposite of the
	# saved branch even when a previous reader has changed the same user file.
	var initial: bool = h.host.controller.settings.effective[Settings.KEY]
	var enabled := alternate if h.stage in ["reader","outside"] else not alternate
	if not reader: h.check("fresh configuration defaults off",false,initial)
	if reader and initial == enabled:
		if not await Settings._select(h,initial,not initial): return false
		initial = not initial
	if not await Settings._select(h,initial,enabled): return false
	h.observations.preparation = {"alternate":enabled,"level":level,"mode":mode}
	return h.result().ok

func setup(h) -> bool:
	var c: RefCounted = h.core
	var opening: Dictionary = c.world.population.state.duplicate(true)
	h.check("all opening markers before progression",[1,42],[opening.context.level,opening.sources.size()])
	Roster.advance(h,level)
	if not h.result().ok: return false
	await h.frames(3)
	h.check("earned progression leaves the opening in place",true,opening == c.world.population.state)
	await Settings.change_during_visit(h,alternate)
	if not h.result().ok: return false
	await h.resume_play()
	h.check("changed preference leaves old assignments",true,opening == c.world.population.state and c.world.population.alternate_random_enemy_selection == alternate)
	# Use the bound ambient consumer and the actual chance rule. This single
	# controlled opportunity is enough to distinguish resume from reseeding.
	var lease: Dictionary = c.randomness.source(c.snapshot().session,c.enemies.ambient,"npc-population")
	h.check("current ambient stream",true,lease.ok)
	if not lease.ok: return false
	var before: int = c.randomness.snapshot().sources["npc-population"].logical_count
	var draw := Gate.gate(lease.source,c.rest.policy.encounters)
	h.check("one prior ambient gate",true,draw.ok and c.randomness.snapshot().sources["npc-population"].logical_count == before+1)
	h.observations.ambient_gate = draw
	return h.result().ok

func play(h) -> void:
	if not await setup(h) or h.stage == "high-setup": return
	if not await h._approach() or not await h._aim_door():
		h.check("standing at exit arch",true,false)
		return
	var writer: bool = mode in ["high-classic","high-alternate"]
	if writer and not await h._save("reader"): return
	if not await h._cross("exit"): return
	if not await h._walk_outside(): return
	if writer and not await h._save("outside"): return
	if mode in Review.MODES:
		await review(h)
		return
	if mode == "high-blocked":
		await exhausted(h)
		return
	if mode == "high-retry":
		await retry(h)
		return
	if not h.result().ok: return
	if not await enter(h): return
	if h.rendered:
		await h.capture(h.host,"returned")
		await preview(h)
	if writer: await h._save("returned")
	if mode in Poison.MODES: await Poison.play(h)

func enter(h) -> bool:
	var c: RefCounted = h.core
	var old: Dictionary = c.world.population.state.duplicate(true)
	baseline = c.randomness.snapshot()
	announced.clear()
	var witness := func(event: Dictionary):
		var actor: String = event.actor
		var spells: Dictionary = c.enemies.spell_assignment(c.gates.session,actor)
		announced.append(actor)
		if not spells.get("spells",[]).is_empty():
			var book: Dictionary = c.magic._actors.get(actor,{})
			h.check("learned before first update "+actor,spells.spells,book.get("order",[]).map(func(id): return book.entries[id].spell))
			h.check("zero initial cadence "+actor,0,c.enemy_spells._states.get(actor,{}).get("phase_ns",-1))
	c.enemies.encounter_activated.connect(witness)
	var ok: bool = await h._cross("enter")
	c.enemies.encounter_activated.disconnect(witness)
	if not ok: return false
	var actors: Array = c.enemies._actors.keys()
	h.check("exactly one delivery per new resident",true,announced.size() == 42 and actors.size() == 42 and actors.all(func(id): return announced.count(id) == 1))
	h.check("fresh visitor identities",true,old.sources.values().all(func(r): return r.actor not in actors))
	h.check("nothing left to retry",true,not c.world.visit.reserving() and c.enemies._operations.is_empty() and c.world.population._work.is_empty())
	h.check("published ITEM inputs released",true,c.items.visit_custody._staged.is_empty())
	verify(h)
	return h.result().ok

func verify(h) -> void:
	var c: RefCounted = h.core
	var population: Dictionary = c.world.population.state
	var after: Dictionary = c.randomness.snapshot().sources
	var before: Dictionary = baseline.sources
	h.check("captured earned level",level,population.context.level)
	var independent := alternate and mode != "high-mapped"
	var count := 6 if mode == "high-weighted" else 17 if independent else 0
	h.check("new marker draws",count,after["npc-population"].logical_count-before["npc-population"].logical_count)
	for purpose in ["npc-generation","loot"]:
		h.check("new "+purpose,true,after[purpose].logical_count > before[purpose].logical_count)
	var columns := Oracle.columns(50050,level)
	var rng: RefCounted = Oracle.Seeds.derive(baseline.material_hex.hex_decode(),"npc-population").source
	for i in before["npc-population"].raw_count: rng.raw()
	var raw: Dictionary = h.shell.dungeon_assembly._committed.bindings
	var by_key := {}
	for s: Dictionary in population.sources.values(): by_key[s.identity.placement+"/"+s.identity.record] = s
	var keys := by_key.keys()
	keys.sort()
	var outcomes := {}
	var correlated := {}
	var distinct := false
	h.check("complete source set",42,keys.size())
	for key: String in keys:
		var s: Dictionary = by_key[key]
		var r: Dictionary = raw[key].record
		var index := -1
		var id: String
		if r.texture.record == 16:
			id = "dungeon-"+Oracle.Fixed[int(r.magnitude)&255]
		else:
			var flag := int(r.flags)
			index = -1 if independent else flag
			var column := -1
			if mode == "high-mapped": id = Review.MAPPED[flag]
			elif mode == "high-weighted":
				if correlated.has(flag): id = correlated[flag]
				else: id = "dungeon-nightblade" if rng.bounded(4).value < 3 else "dungeon-rogue"
			else:
				var window: Array = Oracle.VECTORS[level]
				column = window[1]+rng.bounded(window[2]-window[1]+1).value if independent else columns[flag]
				id = table[column]
			outcomes[key] = [flag,column,id]
			if correlated.get(flag,id) != id: distinct = true
			correlated[flag] = id
		h.check("actual RDB binding "+key,["assigned",index,id],[s.status,s.slot_index,s.archetype])
		var resident: Dictionary = c.enemies._residents.get(c.enemies._actors.get(s.actor,""),{})
		if resident.is_empty():
			h.check("resident "+key,true,false)
			return
		var a: Dictionary = resident.archetype
		var assigned: int = level if a.level.mode == "player" else int(a.level.minimum)
		h.check("linked construction "+key,[s.id,id,level,assigned],[resident.request.slot,resident.request.archetype,resident.player_level,resident.assignment.level])
		h.check("real health, body and AV "+key,true,resident.assignment.health.total > 0 and c.enemies.placement._bodies.has(s.actor) and c.enemies.visual_actor(c.gates.session,s.actor).profile == a.visual)
		if r.texture.record != 15: continue
		var kind := id.trim_prefix("dungeon-")
		if kind in ["spellsword","vampire","wraith","nightblade"]:
			var grants := Roster.grants("spellsword" if kind == "nightblade" else kind,assigned)
			h.check("DFU tier or monster spells "+key,grants,c.enemies.spell_assignment(c.gates.session,s.actor).spells)
		if a.get("archery","none") != "none":
			var items: Array = c.items.collections._records(resident.inventory)
			var bow := "dfu-item-130" if kind == "archer" else "dfu-item-129"
			var arrows := 12 if kind == "archer" else 8
			h.check("issued bow and supply "+key,true,items.any(func(i): return i.profile == bow) and items.any(func(i): return i.profile == "dfu-item-131" and i.quantity >= arrows))
	Poison.verify(h,mode)
	h.check("17 ordered dry markers",17,outcomes.size())
	h.check("equal flags share only under a correlated policy",independent,distinct)
	h.check("level-aware treasure",true,c.world.treasure.records.values().all(func(r): return r.get("level_mode") != "player" or r.level == level))
	if mode in ["high-installed","high-loose"]:
		h.check("high column has a real marker",true,outcomes.values().any(func(v): return v[1] == 19 and v[2] == table[19]))
	elif not independent and mode not in Review.MODES:
		h.check("high classic monster",true,outcomes.values().any(func(v): return v[2] in ["dungeon-vampire","dungeon-wraith"]))
	h.observations.get_or_add("assignments",[]).append({"mappings":outcomes,"prior":before["npc-population"],"after":after["npc-population"],"alternate":alternate})

func facts(h) -> Dictionary:
	var c: RefCounted = h.core
	var current := {}
	for actor: String in c.enemies._actors:
		var resident: Dictionary = c.enemies._residents[c.enemies._actors[actor]]
		var book: Dictionary = c.magic._actors.get(actor,{})
		var grants := {}
		for id: String in book.get("order",[]): grants[id] = book.entries[id].spell
		current[actor] = [resident.request.archetype,resident.player_level,resident.assignment.duplicate(true),
			resident.get("inventory",{}),resident.get("loot_result",{}),grants]
	return {"level":c.actors.enemy_generation_context(c.gates.session,c.player_actor).level,
		"population":c.world.population.state.duplicate(true),"current":current,
		"dormant":c.world.visit.dormant.duplicate(true),"cadence":c.enemy_spells.native_capture().payload.states}

func validate(h, w: Dictionary) -> void:
	if mode in Review.MODES+Poison.MODES:
		h.check("modded current population validates",true,h.core.world.population.validate(w.population,w).ok)
		return
	var c: RefCounted = h.core
	var pop: RefCounted = c.world.population
	var before: Dictionary = c.randomness.snapshot()
	var random: Array = w.population.sources.values().filter(func(r): return not r.profile.is_empty())
	if random.size() != 17:
		h.check("17 random sources for validation",17,random.size())
		return
	var id: String = random.back().id
	var row: Dictionary = random.back()
	var bad: Dictionary = w.population.duplicate(true)
	bad.context.level += 1
	h.check("forged original level rejected",false,pop.validate(bad,w).ok)
	bad = w.population.duplicate(true)
	bad.sources[id].profile_guard = "0".repeat(64)
	h.check("stale seed/profile guard rejected",false,pop.validate(bad,w).ok)
	bad = w.population.duplicate(true)
	bad.sources[id].archetype = "dungeon-rat" if bad.context.level > 1 else "dungeon-vampire"
	h.check("outside active window rejected",false,pop.validate(bad,w).ok)
	bad = w.population.duplicate(true)
	bad.sources[id].slot_index = 255
	h.check("forged marker flag rejected",false,pop.validate(bad,w).ok)
	bad = w.population.duplicate(true)
	var new_branch: bool = row.slot_index >= 0
	var policy: Dictionary = pop._policy({},row.profile,new_branch,bad.context.level)
	var flag := 1 # last marker in placement 5
	bad.sources[id].slot_index = -1 if new_branch else flag
	bad.sources[id].profile_guard = policy.guard
	bad.sources[id].archetype = Oracle.TABLE[Oracle.VECTORS[int(bad.context.level)][1]] if new_branch else Oracle.TABLE[Oracle.columns(50050,bad.context.level)[flag]]
	h.check("individually valid mixed branch rejected",false,pop.validate(bad,w).ok)
	bad = w.population.duplicate(true)
	bad.sources[id].merge({"actor":"","status":"absent","reason":"optional-placement-exhausted"},true)
	h.check("required absence rejected",false,pop.validate(bad,w).ok)
	var native: Dictionary = c.enemies.persistence.capture_records(c.provider,c.gates.session)
	h.check("settled NPC candidate available",true,native.ok)
	if not native.ok: return
	var npc: Dictionary = native.payload
	h.check("current NPC links valid",true,pop.validate_links(w,npc).ok)
	if w.area.kind == "exterior":
		var outside := w.duplicate(true)
		outside.dormant.actors[row.actor].slot = random[0].id
		h.check("wrong departed slot rejected",false,pop.validate_links(outside,npc).ok)
	else:
		var actor: Dictionary = npc.records[npc.actors[row.actor]]
		actor.player_level += 1
		h.check("mismatched NPC level refused",false,pop.validate_links(w,npc).ok)
		actor.player_level -= 1
		actor.request.archetype = "dungeon-rat" if row.archetype != "dungeon-rat" else "dungeon-rogue"
		h.check("mismatched NPC type refused",false,pop.validate_links(w,npc).ok)
	h.check("negative preflights leave current state and streams untouched",true,Equal.equal_input(w.population,pop.state) and c.randomness.snapshot() == before)

func restored(h) -> void:
	var c: RefCounted = h.core
	var current: Dictionary = c.randomness.snapshot().sources
	for purpose: String in PURPOSES:
		h.check("fresh session without replay "+purpose,0,current[purpose].logical_count)
	h.check("no construction or selection on load",true,c.enemies._operations.is_empty() and c.world.population._work.is_empty() and c.world.population._entry.is_empty())
	h.check("earned player level retained",level,c.actors.enemy_generation_context(c.gates.session,c.player_actor).level)
	h.check("saved visit keeps original level",level if h.stage == "returned" or mode in Poison.MODES else 1,c.world.population.state.context.level)
	if mode in Poison.MODES: Poison.restored(h)
	h.check("preference changed before load",h.observations.preparation.alternate,c.world.population.alternate_random_enemy_selection)

func review(h) -> void:
	var c: RefCounted = h.core
	var before: Dictionary = c.world.visit.dormant.duplicate(true)
	c.world.visit.faults.after_assignment = true
	if not await refusal(h,"modded assignment"): return
	c.world.visit.faults.clear()
	var pending: Dictionary = c.world.visit._reserved.decisions.duplicate(true)
	h.check("failed visit still reserved outside",true,before == c.world.visit.dormant and pending.size() == 50)
	if not await enter(h): return
	h.check("same modded choices delivered",true,c.world.population.state.sources.values().all(func(r): return pending[r.id].slice(0,3) == [r.archetype,r.slot_index,r.status]))
	if mode in ["high-installed","high-loose"]:
		if not await h._save("returned"): return
		if mode == "high-installed": await nightblade(h,false)
	elif mode == "high-mapped":
		await nightblade(h,true)

func after_restore(h) -> void:
	# The other branch was chosen at the title screen. Verify the cold
	# assignments before crossing again with fresh session streams.
	if not await h._approach() or not await h._aim_door():
		h.check("arch after mod restore",true,false)
		return
	if not await h._cross("exit") or not await h._walk_outside(): return
	alternate = not alternate
	if not await enter(h): return

func nightblade(h, spell_first: bool) -> void:
	var c: RefCounted = h.core
	var rows: Array = c.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-nightblade")
	h.check("Nightblade actually placed",true,not rows.is_empty())
	if rows.is_empty(): return
	var actor: String = rows[0].actor
	var course := Rest.new()
	course.host = h.host
	course.core = c
	course.shell = h.shell
	course.sandbox = h.sandbox
	course.player_level = level
	course.stage = "tier-spell" if spell_first else "tier-bow"
	var lane := Vector3(16,38.4,-19.2)
	var movement: Node = h.shell.placement
	h.host.set_physics_process(false)
	movement._actor.position = lane+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
	movement._state.position = movement._actor.position
	var hostile := await Oracle.ranged_attack(course,actor,"nightblade",lane)
	h.host.set_physics_process(true)
	h.check("hostile level 16 Nightblade",true,hostile)
	h.checks.append_array(course.checks)
	h.observations.high_combat = course.observations

func blocked_sources(h) -> void:
	# Two genuine source policies. Short support cannot reach the first
	# floor. Opening Bat and the later Wraith use actual aerial clearance.
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/caster_population.json")).entries[0].value
	for i in 6: profile.candidates[i] = "dungeon-bat"
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry_layout.json")).entries[0].value.data
	for s: Dictionary in layout.population.sources:
		var key: String = s.placement+"/"+s.record
		if key not in ["placement-00002/record-00017","placement-00003/record-00000"]: continue
		s.selection.id = "air-clearance"
		s.required = s.placement == "placement-00003"
		s.support.lift = 0
		s.support.depth = 0.08
		s.alternatives = []
	var mods: RefCounted = h.host.controller.mods
	h.write(mods.root.path_join("Overrides/clearance.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":[{"id":"air-clearance","value":profile}]}))
	h.write(mods.root.path_join("Overrides/support.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/ph","operation":"patch","entries":[{"id":"privateers-hold","value":{"data":layout}}]}))
	mods.rescan()

func exhausted(h) -> void:
	if not await refusal(h,"exhausted"): return
	var c: RefCounted = h.core
	var work: Dictionary = c.world.visit._reserved
	h.check("level 16 remains pending",16,work.level)
	h.check("required exhaustion holds the selected Spellsword",true,work.selected.values() == [["dungeon-spellsword",1]])
	h.check("optional absence holds the original Archer",true,work.decisions.values().any(func(r): return r == ["dungeon-archer",4,"absent"]))
	if not h.result().ok: return
	level = 17
	Roster.advance(h,level)
	await h.frames(3)
	h.check("changed level releases prior attempt",false,c.world.visit.reserving())
	if not h.result().ok: return
	baseline = c.randomness.snapshot()
	if not await h._cross("enter"): return
	var pop: Dictionary = c.world.population.state
	var subjects: Array = pop.sources.values().filter(func(s): return s.profile == "air-clearance")
	h.check("L17 occupied flight and explicit optional absence",true,subjects.size() == 2 and subjects.any(func(s): return s.archetype == "dungeon-wraith" and s.status == "assigned" and c.enemies._actors.has(s.actor)) and subjects.any(func(s): return s.archetype == "dungeon-warrior" and s.status == "absent" and s.actor == "" and s.reason == "optional-placement-exhausted"))
	h.check("no rerolls to fit",baseline.sources["npc-population"],c.randomness.snapshot().sources["npc-population"])
	h.check("41 residents, no pending work",true,c.enemies._actors.size() == 41 and c.enemies._operations.is_empty() and not c.world.visit.reserving())
	h.check("original optional absence valid",true,c.world.population.validate(pop,c.world._state).ok)
	h.check("no new attempt at the same visit",false,c.world.population.begin(c.provider,c.ticket(),c.player_actor).ok)

func remember_requester(c: RefCounted) -> void:
	if c.enemies._operations.is_empty(): return
	var request: Dictionary = c.enemies._operations.values()[0].request
	requester_read = c.enemy_requester_read(c.provider,request.session,request.context,request.slot)

func interrupt_return(h, operation: Dictionary) -> void:
	var action := pause_action
	pause_action = ""
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	h.check("suspended after completed sources "+action,true,w.crossing.phase() == "constructing" and w.visit.ticket() == operation and h.current_sample.slices.frames > 0)
	if w.crossing.phase() != "constructing" or w.visit.ticket() != operation: return
	var pending: Array = c.enemies._operations.values()
	if mode == "high-poison":
		h.observations.parked = []
		h.check("no finished assignment retained",true,pending.all(func(s): return not s.has("coating")))
		var actors := pending.map(func(s): return s.actor)
		for table: Array in c.items.visit_custody._staged.tables:
			if table[0] != c.items or table[1] != "_possessions": continue
			for item: Dictionary in table.back().values():
				if item.custody.get("context") not in actors or not item.state.has("coating"): continue
				h.observations.parked.append(item.id)
				h.check("parked dose invisible "+item.id.number,false,c.items.inspect(c.gates.session,item.id).ok)
		h.check("cancellation includes actual doses",true,not h.observations.parked.is_empty())
	h.check("private CHAR and MOVE candidates "+action,true,not pending.is_empty() and pending.size() == c.actors._enemy_candidates.size() and pending.size() == c.enemies.placement._bodies.size() and pending.all(func(s): return s.phase == "prepared-return" and not s.available and not s.activated))
	h.check("only prior custody and landing visible "+action,true,c.items._possessions == outside_items and c.placement.snapshot().ticket == w._ticket and w.outdoors())
	h.check("parked grant withdrawn "+action,true,requester_read != null and not requester_read.current() and c.enemy_requester_context_slots(c.provider,operation.scope,"dungeon-population").is_empty())
	requester_read = null
	h.check("no policy swap "+action,false,w.population.apply_settings({w.population.ALTERNATE_SETTING:not alternate}))
	h.check("live stream cursors unchanged "+action,outside_sources,c.randomness.snapshot().sources)
	h.check("save refused "+action,"unsettled",c.begin_save_capture(c.saves,operation.scope).get("kind"))
	h.check("no nested entry "+action,false,w.population.initialize(c.provider,operation).ok)
	match action:
		"escape":
			h.shell.capture_recovery(true)
			h.shell.capture_recovery(false)
		"invalidate":
			h.check("invalidate parked lease",true,w.crossing.invalidate(w.crossing._work.lease.duplicate(true),true))
		"moved":
			# Keep the ticket and landing receipt intact but move the real body.
			c.placement._actor.position += Vector3(0.01,0,0)
			return
	h.check("late continuation rejected "+action,false,w.visit.continue_return(w.crossing,operation).ok)

func refusal(h, reason: String) -> bool:
	var c: RefCounted = h.core
	var due: Dictionary = c.world.visit.dormant.duplicate(true)
	var before: Dictionary = c.randomness.snapshot().sources
	var items: Dictionary = c.items._possessions.duplicate(true)
	var books: Dictionary = c.magic._actors.duplicate(true)
	var serial: int = c.enemies._serial
	outside_items = items
	outside_sources = before
	if not await h._cross("enter",false): return false
	h.check("remains outside and usable "+reason,true,c.world._state.area.kind == "exterior" and c.world._state.visit.reset_due_after_departure and c.gates.simulation())
	h.check("dormant obligations retained "+reason,true,c.world.visit.dormant == due and c.items._possessions == items)
	h.check("unpublished ITEM inputs released "+reason,true,c.items.visit_custody._staged.is_empty())
	h.check("unpublished residents and books removed "+reason,true,c.enemies._residents.is_empty() and c.enemy_spells._states.is_empty() and books == c.magic._actors)
	h.check("no construction residue "+reason,true,c.enemies._operations.is_empty() and c.actors._enemy_candidates.is_empty() and c.enemies.placement._bodies.is_empty() and c.enemies.placement._receipts.is_empty())
	h.check("provisional owners released "+reason,true,c.world._source.is_empty() and c.world.population._batch.is_empty() and c.world.visit._pending.is_empty() and c.placement._provisional.is_empty() and c.randomness.snapshot().candidate.is_empty())
	h.check("no allocation rewind "+reason,true,c.enemies._serial >= serial)
	for purpose: String in PURPOSES:
		h.check(reason+" kept "+purpose,before[purpose],c.randomness.snapshot().sources[purpose])
	if reason == "cancelled":
		h.check("qualified cancellation made no reservation",true,not h.cancel_qualified_return and not c.world.visit.reserving() and h.outcomes.back().reason == "cancelled")
	else:
		h.check("unpublished selection is exclusive "+reason,true,c.world.visit.reserving() and not c.randomness.source(c.gates.session,c.enemies.ambient,"npc-population").ok)
		var hold: int = c.gates.acquire("pending-assignment",c.gates.session,["simulation","input"])
		h.check("capture blocked "+reason,"Finish the crossing before saving.",c.world.capture_records(c.provider,c.gates.session).get("reason"))
		c.gates.release(hold,"pending-assignment")
	return h.result().ok

func stop_random(c: RefCounted) -> void:
	var work: Dictionary = c.world.population._work
	if work.profile.is_empty():
		c.enemies.faults.before_commit = stop_random.bind(c)
		return
	c.enemies.faults.after_physics = true

func retry(h) -> bool:
	var c: RefCounted = h.core
	h.cancel_qualified_return = true
	if not await refusal(h,"cancelled"): return false
	var prefix := {}
	for action: String in ["escape","invalidate","moved"]:
		pause_action = action
		if not await refusal(h,action): return false
		h.check("interruption consumed "+action,"",pause_action)
		h.check("refused at correct boundary "+action,"Destination changed." if action == "moved" else "cancelled",h.outcomes.back().reason)
		var reserved: Dictionary = c.world.visit._reserved.decisions
		h.check("prefix reserved "+action,true,not reserved.is_empty() and reserved.size() < 25)
		for id: String in prefix:
			h.check("prior selection retained "+action+" "+id,prefix[id],reserved.get(id))
		prefix = reserved.duplicate(true)
		if not h.result().ok: return false
	c.enemies.faults.before_commit = stop_random.bind(c)
	var stopped := await refusal(h,"partial")
	c.enemies.faults.clear()
	if not stopped: return false
	var held: Dictionary = c.world.visit._reserved.duplicate(true)
	h.check("first random type held with preceding fixed assignments",[25,1],[held.decisions.size(),held.selected.size()])
	if held.selected.size() != 1: return false
	c.world.visit.faults.after_assignment = true
	if not await refusal(h,"complete"): return false
	var extended: Dictionary = c.world.visit._reserved
	for id: String in held.selected:
		h.check("partial assignment completed identically",held.selected[id],extended.decisions[id].slice(0,2))
	h.check("all actual decisions and appearances",[50,8],[extended.decisions.size(),extended.appearances.size()])
	await Settings.change_during_visit(h,true)
	if not h.result().ok: return false
	await h.resume_play()
	h.check("new preference supersedes unfinished work",false,c.world.visit.reserving())
	alternate = true
	if not await refusal(h,"changed preference"): return false
	h.check("replacement branch leased",true,c.world.visit._reserved.alternate)
	c.world.visit.faults.clear()
	var decisions: Dictionary = c.world.visit._reserved.decisions.duplicate(true)
	var coatings: Dictionary = c.world.visit._reserved.coatings.duplicate(true)
	var appearances: Dictionary = c.world.visit._reserved.appearances.duplicate()
	if not await enter(h): return false
	h.check("same eligible rolls and specific outcomes",true,not coatings.is_empty() and h.samples.back().coating_decisions == coatings)
	for s: Dictionary in c.world.population.state.sources.values():
		h.check("retried presence and type "+s.id,decisions[s.id].slice(0,3),[s.archetype,s.slot_index,s.status])
	for r: Dictionary in c.world.treasure.records.values():
		h.check("retried treasure appearance "+r.id,appearances.get(r.id),r.get("appearance"))
	return h.result().ok

func battle(h) -> void:
	# Borrow the bounded combat and custody assertions, never the ambient
	# assignment path. The actor is the exact marker restored by this reader.
	var c: RefCounted = h.core
	var candidates: Array = c.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-spellsword")
	h.check("returned Spellsword",true,not candidates.is_empty())
	if candidates.is_empty(): return
	var actor: String = candidates[0].actor
	var course := Rest.new()
	course.host = h.host
	course.core = c
	course.shell = h.shell
	course.sandbox = h.sandbox
	course.player_level = level
	course.stage = "marker"
	await Roster.fight(course,actor)
	h.checks.append_array(course.checks)
	h.observations.marker_combat = course.observations
	h.check("defeat and actual weapon recovery",true,c.enemies._defeated.has(actor) and course.observations.has("retrieved"))
	if not h.result().ok: return
	var carried: Dictionary = course.observations.retrieved
	var prior: Dictionary = c.world.population.state.duplicate(true)
	await Settings.change_during_visit(h,false)
	if not h.result().ok: return
	await h.resume_play()
	h.check("setting leaves corpse and surviving residents alone",true,c.corpses.current(c.gates.session,actor) and prior == c.world.population.state)
	if not await h._approach() or not await h._aim_door():
		h.check("return to arch after combat",true,false)
		return
	if not await h._cross("exit"): return
	h.check("second departure keeps defeated actor obligation",true,c.world.visit.dormant.actors[actor].corpse != "")
	if not await h._walk_outside(): return
	if not await enter(h): return
	h.check("carried weapon survives second reset",true,c.items.inspect(c.gates.session,carried).ok)
	h.check("retired corpse never respawns as same actor",true,not c.corpses.current(c.gates.session,actor) and not c.enemies._actors.has(actor))
	var fresh: Dictionary = c.world.population.state
	h.check("identical classic inputs repeat only type and flag",true,fresh.sources.values().all(func(s): return prior.sources[s.id].archetype == s.archetype and prior.sources[s.id].slot_index == s.slot_index and prior.sources[s.id].actor != s.actor))

func preview(h) -> void:
	# A read-only inspection camera. No relocation or AI update for this view.
	var c: RefCounted = h.core
	var token: int = c.gates.acquire("marker-camera",c.gates.session,["simulation","input"])
	var camera := Camera3D.new()
	h.shell.view.camera.get_parent().add_child(camera)
	var viewport: Viewport = h.host.get_viewport()
	var binding := preload("res://scripts/av/view_camera.gd")
	var previous: Dictionary = viewport.get_meta(binding.KEY,{}).duplicate()
	binding.bind(viewport,camera,camera)
	var light := OmniLight3D.new()
	light.light_energy = 1.5
	light.omni_range = 8
	camera.add_child(light)
	var space: PhysicsDirectSpaceState3D = h.shell.dungeon_assembly.placement_space(c.world._ticket)
	var captured := {}
	for s: Dictionary in c.world.population.state.sources.values():
		if s.archetype not in ["dungeon-spellsword","dungeon-vampire","dungeon-wraith","dungeon-nightblade"] or captured.has(s.archetype): continue
		var pose: Dictionary = c.enemies.placement.sensory_pose(c.gates.session,s.actor,c.world._ticket)
		for offset: Vector3 in [Vector3(2.3,0.3,0),Vector3(-2.3,0.3,0),Vector3(0,0.3,2.3),Vector3(0,0.3,-2.3)]:
			var ray := PhysicsRayQueryParameters3D.create(pose.position+offset,pose.position,1,[pose.rid])
			if not space.intersect_ray(ray).is_empty(): continue
			camera.global_position = pose.position+offset
			camera.look_at(pose.position)
			camera.make_current()
			await h.frames(3)
			await h.capture(h.host,"marker-"+s.archetype)
			captured[s.archetype] = [s.identity,pose.position]
			break
	h.shell.view.camera.make_current()
	camera.free()
	if previous.is_empty(): viewport.remove_meta(binding.KEY)
	else: viewport.set_meta(binding.KEY,previous)
	c.gates.release(token,"marker-camera")
	h.observations.placed = captured
	h.check("rendered actual higher-level placement",true,not captured.is_empty())

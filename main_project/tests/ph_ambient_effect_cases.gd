extends RefCounted
## Second Spellsword slot. Ordinary selection and highest tier; the partner's
## book, pool setup, coordinator aim and the two positions are controlled.
## This fixture never saves its controlled grants.
const Lane = preload("res://tests/ph_stronghold_cases.gd")
const Lab = preload("res://tests/magic_casting_cases.gd").Laboratory
const PLAYER := Vector3(16,38.4,-19.2)
const POISON := "starter-inflict-poison-nux-vomica"
const REND := "classic-spell-032"
const CURE := "classic-spell-057"
const LEECH := "classic-spell-062"
const SLEEP := "classic-spell-047"
var t: RefCounted
var c: RefCounted
var scope: String
var sword: String
var partner: String
var lab := Lab.new()
var seen := []
var paid := []
var applied := []
var count := 0
var controlled_id := ""

func at(actor: String) -> Dictionary: return c.actors.vital_projection(scope,actor)

func run(test: RefCounted, actor: String) -> void:
	t = test
	c = t.core
	scope = c.snapshot().session
	sword = actor
	t.host.set_physics_process(false)
	var move: Node = t.shell.placement
	move._actor.position = PLAYER+Vector3.UP*(move._shape.shape.height*0.5+0.01)
	move._state.position = move._actor.position
	var available: Array = c.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-imp")
	t.check("caster training partner",true,not available.is_empty())
	if available.is_empty(): t.host.set_physics_process(true); return
	partner = available[0].actor
	var ids: Array = c.enemies.spell_assignment(scope,partner).spells.duplicate()
	ids.append_array([POISON,LEECH,SLEEP])
	if c.magic.initialized(scope,partner): c.magic.release_npc(c.provider,scope,partner)
	check_choices()
	if not t.result().ok: t.host.set_physics_process(true); return
	var grant: Dictionary = c.magic.initialize_npc(c.provider,scope,partner,ids.map(func(id): return {"spell":id,"source":"controlled-course","protected":true}))
	t.check("real partner book",true,grant.ok)
	if not grant.ok: t.observations.failure = grant; t.host.set_physics_process(true); return
	lab.core = weakref(c)
	var bound: Dictionary = c._validate_vital_bindings([{"role":"controlled-effects-setup","owner":"CHAR","lifetime":"session","ready":true,"provider":lab,"vital_intake":"casting-laboratory"}])
	t.check("controlled pool provider",true,bound.ok)
	if not bound.ok: t.host.set_physics_process(true); return
	c._vital_bindings.merge(bound.bindings,true)
	t.observations.effects = {"actor":sword,"partner":partner,"events":seen,"payments":paid,"applied":applied,"partner_pools":at(partner).current}
	c.health_effects.resolved.connect(on_resolved)
	c.health_effects.applied.connect(on_applied)
	c.casting.released.connect(on_paid)
	await exercise()
	c.health_effects.resolved.disconnect(on_resolved)
	c.health_effects.applied.disconnect(on_applied)
	c.casting.released.disconnect(on_paid)
	for id in bound.bindings: c._vital_bindings.erase(id)
	t.host.set_physics_process(true)
	t = null

## The controlled partner can afford all 18 grants at skill 80. Probe
## each recipe before combat, including tiers that cannot roll at entry.
## No action, payment, AI opportunity or clock advance in this interval.
func check_choices() -> void:
	var roster := preload("res://tests/ph_ambient_roster_cases.gd")
	var grants := []
	for row: Array in roster.RECIPES:
		if row[1] not in [25,49,67]: grants.append({"spell":"classic-spell-%03d" % row[1],"source":"controlled-course","protected":true})
	var grant: Dictionary = c.magic.initialize_npc(c.provider,scope,partner,grants)
	t.check("all tier and monster recipes accepted",true,grant.ok)
	if not grant.ok: t.observations.failure = grant; return
	var power: Dictionary = c.actors.magic_context(scope,partner,[])
	var media: Node = t.shell.spell_presentation
	var records := {"fire":[375,84,89],"cold":[376,85,90],"poison":[377,82,87],"shock":[378,83,88],"magic":[379,81,86]}
	t.check("real power and presentation scope",true,power.ok and media.ensure_scope(scope))
	if not t.result().ok: return
	var checks := {}
	t.observations.choices = checks
	var sounds := {}
	for row: Array in roster.RECIPES:
		if row[1] in [25,49,67]: continue
		var id := "classic-spell-%03d" % row[1]
		var selection: Dictionary = c.magic.npc_selection(scope,partner,id)
		t.check(id+" captured from book",true,selection.ok)
		if not selection.ok: return
		var target := partner if row[2] == "self" else sword
		var ok := useful(id,target,partner)
		var admission: Dictionary = c.casting._release_admission(selection.intent,power.template,false)
		t.check(id+" utility before poison",id != CURE,ok)
		t.check(id+" legal release debit",row[5],admission.get("debit",-1))
		if not admission.ok: t.observations.failure = admission; return
		var selected: Dictionary = media.profile(id,row[3])
		t.check(id+" element profile",row[3],selected.get("id"))
		if selected.is_empty(): return
		var p: Dictionary = selected.value
		var expected: Array = records[row[3]]
		var clips := [int(p.cast_audio.clip)]
		if row[2] in ["area-range","projectile"]:
			t.check(id+" flight media",true,p.flight.source.archive == expected[0] and p.flight.source.record == 0 and media.sequence(p.flight).ok)
		if row[2] in p.impact_modes:
			clips.append(int(p.impact_audio.clip))
			t.check(id+" impact media",true,p.impact.source.archive == expected[0] and p.impact.source.record == 1 and media.sequence(p.impact).ok)
		t.check(id+" release and applicable impact clips",expected.slice(1,2 if row[2] == "self" else 3),clips)
		for clip: int in clips:
			if not sounds.has(clip): sounds[clip] = media.providers.classic.decode_sound({"ordinal":clip}).ok
			t.check("clip "+str(clip),true,sounds[clip])
		checks[id] = [ok,admission.debit,row[3],clips]
	t.check("no debit from admission",power.magicka,at(partner).current.magicka)
	t.check("release controlled book",true,c.magic.release_npc(c.provider,scope,partner).ok)

func on_resolved(e: Dictionary) -> void:
	if e.caster in [partner,sword]: seen.append([e.cast,e.target,e.effect,e.kind,e.get("reason","")])

func on_paid(e: Dictionary) -> void:
	if e.actor in [partner,sword]: paid.append([e.cast,e.actor,c.casting._casts[e.actor].selection.spell,e.cost,e.spent])

func on_applied(e: Dictionary) -> void:
	if e.get("caster") in [partner,sword]: applied.append([e.get("pool"),e.get("action"),e.get("actual"),e.get("target")])

static func recover_player(test: RefCounted) -> void:
	# As in the rest fixture, start a separate unsaved duel at full health.
	var player: Dictionary = test.core.actors._actors[test.core.player_actor]
	player.record.current.health = player.derived.limits.health
	player.record.revision += 1

func set_pool(actor: String, pool: String, value: int) -> bool:
	if at(actor).current[pool] == value: return true
	var result: Dictionary = lab.set_pool(actor,pool,value)
	t.check("controlled "+pool,true,result.ok)
	if not result.ok: t.observations.failure = result
	return result.ok

func lane() -> void:
	Lane.place(t,partner,PLAYER,4.1)
	Lane.place(t,sword,PLAYER,5.1)

func useful(spell: String, subject: String, caster: String) -> bool:
	var entry: Dictionary = c.magic.npc_selection(scope,caster,spell)
	if not entry.ok: return false
	var purpose: Dictionary = c.items.definitions.query("npc.spellcasting","profiles",spell).record.value
	var query: Dictionary = c.health_effects.ai_useful(scope,caster,subject,entry.intent.settings,purpose,entry.intent)
	return query.ok and query.useful

func cast(spell: String, caster: String, target: String) -> bool:
	# Both participants keep live AI. Let an overlapping autonomous action
	# finish before submitting a separate deliberate coordinator request.
	for step in 90:
		if not c.casting._casts.has(caster) and not c.combat.presentation(scope,caster).get("active",false): break
		lane()
		await t.tick(1,1.0/60.0)
	lane()
	if not set_pool(caster,"magicka",at(caster).maximum.magicka): return false
	var selection: Dictionary = c.magic.npc_selection(scope,caster,spell)
	var context: Dictionary = c.casting.world.context()
	var power: Dictionary = c.actors.magic_context(scope,caster,[])
	if not context.ok or not selection.ok or not power.ok or not context.poses.has_all([caster,target]):
		t.check("caster source and both poses",true,false); return false
	var origin: Vector3 = context.poses[caster].eye
	var direction: Vector3 = Vector3.FORWARD if caster == target else (context.poses[target].position-origin).normalized()
	var ready: Dictionary = c.casting.ready(c.provider,selection.intent,power.template,{"origin":origin,"direction":direction})
	if not ready.ok: t.observations.failure = ready; t.check("readied "+spell,true,false); return false
	count += 1
	var begun: Dictionary = c.casting.attempt(c.provider,{"session":scope,"actor":caster,"ready":ready.handoff,"origin":"coordinator","sequence":count})
	if not begun.ok: t.observations.failure = begun; t.check("begun "+spell,true,false); return false
	var id: String = c.casting._casts[caster].id
	controlled_id = id
	for i in 45:
		lane()
		await t.tick(1,1.0/60.0)
		if not c.gates.simulation() or (not c.casting._casts.has(caster) and not c.casting._flights.has(id)): break
	var released := paid.filter(func(p): return p[0] == id and p[4] > 0)
	t.check("paid once and settled "+spell,true,released.size() == 1 and not c.casting._casts.has(caster) and c.casting._work.is_empty())
	return t.result().ok

func exercise() -> void:
	lane()
	t.check("clean target skips antidote",false,useful(CURE,sword,sword))
	t.check("mixed spell useful",true,useful(REND,partner,sword))
	if not t.result().ok: return
	for i in 5:
		if not await cast(POISON,partner,sword): return
		if useful(CURE,sword,sword): break
	t.check("real curable poison makes Antidote useful",true,useful(CURE,sword,sword) and not c.conditions._states.get(sword,{}).is_empty())
	if not t.result().ok: return
	if not await cast(CURE,sword,sword): return
	t.check("Antidote cleared the matching condition",true,not useful(CURE,sword,sword) and c.conditions._states.get(sword,{}).is_empty())
	if not set_pool(partner,"fatigue",128): return
	if not set_pool(sword,"fatigue",at(sword).maximum.fatigue): return
	for i in 6:
		var old: int = at(sword).current.fatigue
		if not await cast(LEECH,partner,sword): return
		var loss: int = old-at(sword).current.fatigue
		if loss > 0:
			t.check("Leech transfers actual internal units",true,loss%64 == 0 and at(partner).current.fatigue == mini(128+loss,at(partner).maximum.fatigue))
			t.observations.effects.transferred = loss
			break
	t.check("nonzero transfer",true,t.observations.effects.has("transferred"))
	if not t.result().ok or not set_pool(sword,"fatigue",1): return
	for i in 6:
		if not await cast(LEECH,partner,sword): return
		if seen.any(func(e): return e[0] == controlled_id and e[3] == "ineligible"): break
	t.check("no unsupported NPC depletion or stuck cast",true,at(sword).current.fatigue == 1 and c.casting._work.is_empty() and not c.health_effects.transfer.running)
	if not set_pool(sword,"fatigue",at(sword).maximum.fatigue): return
	var before_sleep := applied.size()
	for i in 6:
		if not await cast(SLEEP,partner,sword): return
		if c.timed_effects._states.get(sword,{}).values().any(func(e): return e.spell == SLEEP): break
	t.check("Sleep schedules fatigue damage",true,c.timed_effects._states.get(sword,{}).values().any(func(e): return e.spell == SLEEP and e.model.pool == "fatigue" and e.has("periodic")))
	if not t.result().ok: return
	# Make the opposing cast finish before the next pair is selected.
	for i in 45:
		if not c.casting._casts.has(sword): break
		lane()
		await t.tick(1,1.0/60.0)
	t.check("infighting and depleted NPC admission settle",true,seen.any(func(e): return e[3] == "ineligible" and e[4] == "unsupported-npc-fatigue-depletion") and c.casting._work.is_empty())
	t.check("Sleep pulse uses fatigue units",true,applied.slice(before_sleep).any(func(e): return e[0] == "fatigue" and e[1] == "damage" and e[2] > 0 and int(e[2])%64 == 0 and e[3] == sword))
	if not t.result().ok: return
	var fresh: Array = c.world.population.state.sources.values().filter(func(s): return s.archetype == "dungeon-imp" and s.actor != partner)
	t.check("separate living Rend recipient",true,not fresh.is_empty())
	if fresh.is_empty(): return
	partner = fresh[0].actor
	t.observations.effects.rend_recipient = partner
	lane()
	if not set_pool(partner,"magicka",at(partner).maximum.magicka): return
	for i in 6:
		if not await cast(REND,sword,partner): return
		var results := seen.filter(func(e): return e[0] == controlled_id)
		t.check("Rend attempts magicka then paralysis",["damage-magicka","paralysis"],results.map(func(e): return e[2]))
		if not t.result().ok: return
		if results[0][3] == "applied": break
	t.check("actual spell points removed",true,applied.any(func(e): return e[0] == "magicka" and e[1] == "damage" and e[2] > 0 and e[3] == partner))

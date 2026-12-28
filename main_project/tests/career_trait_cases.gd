extends "res://tests/created_entry_cases.gd"
## A reproducible PH character, selected via the real creator, and an
## independent native reader that does not open the creator at all.
const Rules = preload("res://tests/career_trait_rules.gd")
const TRAITS := ["acute_hearing","regenerate_health/general","increased_magery/1.5",
	"spell_absorption/darkness","light_powered_magery/lower_darkness","damage/sunlight",
	"damage/holy_places","no_spell_point_regeneration","rapid_healing/darkness",
	"athleticism","forbidden_weaponry/hand_to_hand"]
const HOLY := ["increased_magery/2","darkness_powered_magery/unable_daylight","damage/holy_places",
	"spell_absorption/darkness","regenerate_health/immersed","resistance/paralysis","low_tolerance/magic","immunity/disease"]
var selection := TRAITS
var raw := 0
var reduced := 0
var initial_hp := 0
var notices := []

func configure_custom(local: Dictionary) -> void:
	local.name = "Cave Warden"
	local.hit_points_per_level = 16
	local.traits = selection.duplicate()

func vital() -> Dictionary:
	return core.actors.vital_projection(core.snapshot().session,core.player_actor)

func grants(actor: Dictionary) -> bool:
	check("creator committed test traits",selection,actor.choices.custom_career.traits)
	return actor.choices.custom_career.traits == selection

func exercise(audit: RefCounted) -> void:
	if audit.fixture.stage == "traits-holy":
		# Only this disposable test site is consecrated. This is a real loose
		# DATA override, never a change to saved WORLD or internal actor state.
		selection = HOLY
		var mods: RefCounted = audit.host.controller.mods
		patch(mods.root.path_join("Overrides/holy.json"),{"holy_interiors":["packs/classic#place-04310"]},"magic.definitions","career-passives")
		mods.rescan()
	if not await prepare_title(audit): return
	if stage == "traits-read":
		if not await restored(): return
	elif stage == "traits-holy":
		if not await build("custom") or not await submit_game(): return
		if not await holy_site(): return
	else:
		if not await build("custom") or not await submit_game(): return
		if not indoor(): return
		if not Rules.new().run(self): return
		if not await passage(): return
		var hp: int = vital().current.health
		if not pulse(): return
		check("PH recovers one point after returning",hp+1,vital().current.health)
		check("direct sun then indoor healing",["career-sunlight","career-regeneration"],notices)
		if stage == "traits-write" and not await write_character(): return
	observations.traits_complete = true

func indoor() -> bool:
	var s: String = core.snapshot().session
	var read: Dictionary = core.actors.projection(s,"player")
	if not read.ok: return false
	raw = read.derived.formulas.magicka.value
	reduced = raw-raw*33/100
	initial_hp = read.record.current.health
	var passive: RefCounted = core.timed_effects.career
	observations.opening = {"raw":raw,"live":vital(),"deadline":passive.next_ms,"now":core.calendar.query().timestamp}
	check("real PH dungeon context",true,not core.world.outdoors() and not passive.in_light() and core.rest.environment() == "darkness")
	check("reduced capacity and starting points", [reduced,reduced],[vital().maximum.magicka,vital().current.magicka])
	check("bound career at opening",true,passive.scope == s and passive.hearing == 1.25 and passive.next_ms > core.calendar.query().timestamp)
	core.health_effects.applied.connect(observe_pulse)
	return initial_hp > 12 and reduced > 0 and passive.scope == s and passive.next_ms > core.calendar.query().timestamp

func observe_pulse(event: Dictionary) -> void:
	if event.get("periodic",false): notices.append(event.effect)

func advance_to(timestamp: int) -> bool:
	var clock: Dictionary = core.calendar.query()
	var ms: int = timestamp-clock.timestamp
	if ms < 1 or ms > 21600000: return false
	# Divide first so a multi-hour interval stays within signed int64.
	var ns: int = ms*(clock.fraction_scale/clock.rate_units)
	var remainder: int = ms*(clock.fraction_scale%clock.rate_units)-clock.fraction
	ns += ceili(float(remainder)/clock.rate_units)
	var interval: Dictionary = core.calendar_interval(shell,ns)
	var result: Dictionary = core.calendar.ordinary(shell,interval)
	if result.get("reconciliation_required",false):
		observations.uncertain = result
		check("capture blocked during uncertain passive",true,not core.timed_effects.capture_ready() and not core.health_effects.periodic.work.is_empty())
	for attempt in 12:
		if not core.calendar.pending(): break
		if core.calendar.scheduler.operation.failed and (attempt > 0 or not result.get("reconciliation_required",false)): break
		result = core.calendar.continue_pending(shell,core.calendar.scheduler.ticket())
	var exact: bool = result.get("ok",false) and core.calendar.query().timestamp == timestamp and not core.calendar.pending()
	if not exact: observations.clock_problem = result
	check("settled exact game time "+str(timestamp),true,exact)
	return exact

func pulse() -> bool:
	var boundary: int = core.timed_effects.career.next_ms
	var before: int = vital().current.health
	if not advance_to(boundary-1): return false
	check("no early career pulse",before,vital().current.health)
	if not advance_to(boundary): return false
	check("released payload and next four-minute boundary",true,core.health_effects.periodic.work.is_empty() and core.timed_effects.capture_ready() and core.timed_effects.career.next_ms == boundary+240000)
	return true

func check_crossing(direction: String) -> bool:
	if stage == "traits-holy": return twilight(direction)
	var outdoor := direction == "exit"
	check(direction+" sunlight",outdoor,core.timed_effects.career.in_light())
	check(direction+" rapid healing environment","light" if outdoor else "darkness",core.rest.environment())
	check(direction+" effective maximum",raw if outdoor else reduced,vital().maximum.magicka)
	check(direction+" no free spell points",reduced,vital().current.magicka)
	if outdoor:
		# A committed intake whose return is lost must finish exactly once.
		core.health_effects.periodic.faults.after_intake = true
		if not pulse(): return false
		check("sunlight: twelve health once",initial_hp-12,vital().current.health)
		check("actual interrupted intake recovered",true,observations.has("uncertain") and core.health_effects.periodic.faults.is_empty() and notices == ["career-sunlight"])
	return true

func restored() -> bool:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("created-save.json")))
	if not decoded.ok: return false
	var saved: Dictionary = decoded.value
	var hold: int = core.gates.acquire("observe-traits","",["simulation","input"])
	await load_slot(saved.identity)
	observations.outcomes = outcomes
	if not core.snapshot().ready: return false
	var before: Dictionary = saved.state.actor.payload.records.player.record
	check("fresh process skipped creation",true,core.creation.token().is_empty() and observations.clips.is_empty())
	check("same saved character",saved.identity.character,core.saves.current_character())
	check("same selected traits",TRAITS,before.choices.custom_career.traits)
	check("no pulse or refill on restore",before.current,vital().current)
	var now: int = core.calendar.query().timestamp
	check("clock restored",int(saved.state.time.payload.timestamp),now)
	var native: RefCounted = core.actors.persistence
	var linked := {"base/character":saved.state.actor.payload.duplicate(true),"base/world":saved.state.world.payload.duplicate(true),"base/time":saved.state.time.payload.duplicate(true)}
	check("original saved site accepts the player",true,native.save_validate_links(linked).ok)
	linked["base/character"].records.player.record.current.magicka += 1
	check("indoor capacity overshoot rejected",false,native.save_validate_links(linked).ok)
	# Controlled inputs to the already-decoded, owner-local join only. The
	# actual WORLD and TIME payloads remain untouched.
	linked["base/world"].area.kind = "exterior"
	linked["base/world"].layout = core.climate._host
	linked["base/world"].geography = {"pixel":core.climate._pixel.duplicate()}
	check("daylight maximum independent of live dungeon",true,native.save_validate_links(linked).ok)
	linked["base/time"].timestamp = str(now-now%86400000+18*3600000)
	check("saved dusk restores penalty",false,native.save_validate_links(linked).ok)
	check("phase derived from restored time",now-now%240000+240000,core.timed_effects.career.next_ms)
	core.gates.release(hold,"observe-traits")
	if not indoor() or not pulse(): return false
	check("exactly one post-load recovery",initial_hp+1,vital().current.health)
	check("one post-load notification",["career-regeneration"],notices)
	return Rules.new().run(self)

func holy_site() -> bool:
	var s: String = core.snapshot().session
	var config: Dictionary = core.actors.definitions.query("magic.definitions","catalog","career-passives")
	check("loose holy interior resolved",["packs/classic#place-04310"],config.record.value.holy_interiors)
	initial_hp = vital().current.health
	raw = vital().maximum.magicka
	core.health_effects.applied.connect(observe_pulse)
	check("dry opening, hearing unmodified",true,not core.placement.swimming(s) and core.timed_effects.career.hearing == 1.0)
	var policy: Dictionary = core.actors.definitions.query("magic.health","profiles","default")
	var defender: Dictionary = core.actors.magic_defender(s,"player",policy.record.value.value)
	check("active MAGIC projection",true,defender.ok and defender.career.spell_absorption == 2 and defender.career.resistance == 1 and defender.career.low_tolerance == 2 and defender.career.immunity == 64)
	if not absorption("continue"): return false
	if not pulse(): return false
	check("holy damage on dry ground",initial_hp-12,vital().current.health)
	check("one attributed holy hazard",["career-holy"],notices)
	# Rest at the safe opening. The dungeon entrance can have a nearby
	# resident after the crossing and must retain its normal threat gate.
	var boundary: int = core.timed_effects.career.next_ms
	var menu: Dictionary = shell.rest_view.open()
	if not menu.ok:
		observations.rest_problem = menu
		return false
	var started: Dictionary = core.rest.start("timed","1")
	check("real timed rest started","started",started.get("kind"))
	if started.get("kind") != "started":
		observations.rest_problem = started
		return false
	for tick in 3000:
		if not core.rest.active() or core.rest.projection().phase == "failed": break
		core.rest.advance(0.05,true)
	var state: Dictionary = core.rest.projection()
	observations.holy_rest = state
	check("damage interrupts rest at first pulse",true,state.get("terminal") == "interrupted" and state.get("recovered_hours") == 0 and core.calendar.query().timestamp == boundary and vital().current.health == initial_hp-24)
	check("no rapid healing or swimming benefit on dry land",["career-holy","career-holy"],notices)
	if not state.get("settled",false): return false
	shell.rest_view.close()
	await settle()
	if not await passage(): return false
	# A lethal hazard uses the same player death owner as any other intake.
	for tick in 4:
		if core.snapshot().status == "dead": break
		if not advance_to(core.timed_effects.career.next_ms): return false
	check("holy vulnerability settles real death","dead",core.snapshot().status)
	check("lethal pulse releases delivery",true,core.health_effects.periodic.work.is_empty() and core.timed_effects.capture_ready())
	check("dead player has no future career pulses",Rules.Passives.Calendar.MAX,core.timed_effects.career.next_ms)
	return true

func twilight(direction: String) -> bool:
	if direction == "enter":
		check("returning to PH cannot refill magicka",[raw,0],[vital().maximum.magicka,vital().current.magicka])
		return true
	check("daylight zero overrides increased magery",[0,0],[vital().maximum.magicka,vital().current.magicka])
	var record: Dictionary = core.actors.projection(core.snapshot().session,"player").record
	check("synchronous zero notification released",true,record.vitals.transitions.is_empty())
	var book: Dictionary = core.magic._state("player")
	if book.order.is_empty(): return false
	var captured: Dictionary = core.magic.capture(core.snapshot().session,"player",book.order[0])
	if not captured.ok: return false
	var result: Dictionary = core.casting.ready(core.magic,captured.intent)
	check("zero prevents preparing ordinary paid spell","insufficient_magicka",result.get("kind"))
	if result.ok: return false
	var now: int = core.calendar.query().timestamp
	var dusk := now-now%86400000+18*3600000
	# Exercise a large ordinary interval with genuine TIME continuations.
	if not advance_to(dusk-1): return false
	check("daylight holds until last millisecond",0,vital().maximum.magicka)
	if not advance_to(dusk): return false
	check("capacity returns at dusk without refill",[raw,0],[vital().maximum.magicka,vital().current.magicka])
	check("holy designation excludes the exterior",initial_hp-24,vital().current.health)
	return absorption("absorption")

## Controlled incoming entry, production interception, current defender and
## actual recipient cost quote. No fake cast or refund is committed.
func absorption(expected_kind: String) -> bool:
	var h: RefCounted = core.health_effects
	var s: String = core.snapshot().session
	var spell: Dictionary = core.magic.definitions.point_query("magic.definitions",{"op":"spell","id":"starter-fire-dart"})
	if not spell.ok: return false
	var settings: Dictionary = spell.spell
	var entry: Dictionary = settings.effects[0]
	var model: Dictionary = h.model(entry.effect)
	var policy: Dictionary = h.counter.policy()
	var quote: Dictionary = core.casting.quote("player",settings)
	if not model.ok or not policy.ok or not quote.ok: return false
	var defender: Dictionary = core.actors.magic_defender(s,"player",h._policy)
	if not defender.ok: return false
	var state := {"current":{"target":"player","defender":defender}}
	var payload := {"session":s,"caster":"incoming","selection":{"settings":settings}}
	var result: Dictionary = h.counter.intercept(state,payload,entry,model.value,"absorption",policy.value)
	check("career interception "+expected_kind,expected_kind,result.get("kind"))
	if expected_kind == "absorption": check("full recipient quote",maxi(5,quote.cost),result.get("amount"))
	return result.get("kind") == expected_kind

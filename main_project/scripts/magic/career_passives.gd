extends RefCounted
## MAGIC owns the player's passive schedule. The only durable inputs are
## the career, actual site, MOVE pose and TIME instant. Nothing ticks on wall
## time and restoring a boundary never replays the pulse at that boundary.
const Calendar = preload("res://scripts/time/calendar.gd")
const HOUR := 3600000
var _owner: WeakRef
var scope := ""
var _policy := {}
var _traits := {}
var _site := {}
var _outdoor_hours := []
var _holy_interiors := {}
var _period := 0
var next_ms := Calendar.MAX
var revision := 0
var penalty := 0
var hearing := 1.0

func _init(owner: RefCounted) -> void:
	_owner = weakref(owner)

func bind() -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var config: Dictionary = c.magic.definitions.query("magic.definitions","catalog","career-passives")
	if not config.ok: return config
	var facts: Dictionary = c.actors.career_passives(a._scope,c.player_actor)
	if not facts.ok: return facts
	scope = a._scope
	_policy = config.record.value
	_traits = facts.value
	if _traits.holy:
		for location in _policy.holy_interiors: _holy_interiors[location] = true
	_period = int(_policy.interval_minutes)*60000
	hearing = float(_policy.hearing_percent)/100.0 if _traits.hearing else 1.0
	var result := _enter()
	if result.ok: c.world.boundary_changed.connect(_crossed)
	return result

func retire() -> void:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if c.world.boundary_changed.is_connected(_crossed): c.world.boundary_changed.disconnect(_crossed)
	scope = ""
	_policy = {}
	_traits = {}
	_site = {}
	_outdoor_hours = []
	_holy_interiors.clear()
	_period = 0
	next_ms = Calendar.MAX
	revision = 0
	penalty = 0
	hearing = 1.0

func _crossed(_previous: Dictionary, _current: Dictionary) -> void:
	var changed := _enter()
	if not changed.ok: push_error(changed.get("reason","Unable to update passive environment."))

func _enter() -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	var now: int = c.calendar.committed_ms(scope)
	if now < 0: return _owner.get_ref().fail("Career requires the current clock.")
	_site = c.world.career_site(scope,_holy_interiors)
	if _site.is_empty():
		if not c.world._state.is_empty(): return _owner.get_ref().fail("Required actor shelter is unresolved.")
		# The standalone actor provider has no WORLD membership.
		_site = {"dungeon":true,"outside":false,"prison":false,"holy":false}
	_outdoor_hours = c.climate.view.get("hours",[])
	var changed := _reconcile(now)
	if changed.ok: schedule_after(now)
	return changed

func identity_changed(record: Dictionary) -> void:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if scope!=record.session or not is_same(c.actors._actors[c.player_actor].record,record): return
	_traits = c.actors.career_passives(scope,c.player_actor).value
	_holy_interiors.clear()
	if _traits.holy:
		for location in _policy.holy_interiors: _holy_interiors[location] = true
	_enter()

func travel_risks() -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	return {"sun":_traits.get("sun",false),"vampire":c.actors.forms.current().get("vampire",false)}

func refresh_environment() -> Dictionary:
	return _enter() if not scope.is_empty() else {"ok":true}

func route_context(owner: Object, id: String, hours: Array, sheltered := false) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if owner!=c.travel or not owner.exposing(scope,id): return {"ok":false}
	_site = {"outside":true,"holy":false,"dungeon":false,"prison":false,"exposed":not sheltered}
	_outdoor_hours = hours
	var now: int = c.calendar.committed_ms(scope)
	var result := _reconcile(now)
	if result.ok: schedule_after(now)
	return result

func _environment(now: int) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if c.travel.phase()=="advance" and now%Calendar.DAY==0: _outdoor_hours = c.travel.leg_hours(now)
	elif not c.travel.active() and c.climate.view.has("hours"): _outdoor_hours = c.climate.view.hours
	if _outdoor_hours.is_empty(): return exposure(now,_site,_policy)
	return exposure(now,_site,{"dawn_hour":_outdoor_hours[0],"dusk_hour":_outdoor_hours[1]})

static func exposure(now: int, site: Dictionary, policy: Dictionary) -> Dictionary:
	var hour := (now % Calendar.DAY)/HOUR
	var day := hour >= int(policy.dawn_hour) and hour < int(policy.dusk_hour)
	# DFU treats a daylight building as light for regeneration only.
	if site.get("prison",false) and not site.has("exposed"): return {"ok":false,"reason":"Custody shelter is unresolved."}
	return {"sun":day and site.get("exposed",site.outside),"holy":site.holy,
		"light":day and site.outside,"regen_light":day and not site.dungeon}

func defender_light(actor: String) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if actor == c.player_actor: return {"ok":true,"light":in_light()}
	# The only other qualified defenders are members of the resident
	# dungeon encounter. Never project the travelling player's daylight.
	if c.enemies.sensory_actor(scope,actor,true).ok:
		return {"ok":true,"light":false}
	return _owner.get_ref().fail("The defender requires a committed site.")

func in_light() -> bool:
	if scope.is_empty() or not _site.outside: return false
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	return _environment(c.calendar.committed_ms(scope)).light

static func magery(traits: Dictionary, env: Dictionary, policy: Dictionary) -> int:
	# An authored opening can admit sunlight indoors. Both independent
	# disadvantages can then apply. Use the strongest capacity restriction.
	var indoor: int = traits.light_powered if not env.light else 0
	var sunlight: int = traits.darkness_powered if env.sun else 0
	var mode := 1 if indoor==1 or sunlight==1 else maxi(indoor,sunlight)
	return 100 if mode == 1 else int(policy.reduced_percent) if mode == 2 else 0

func _reconcile(now: int) -> Dictionary:
	if not _traits.light_powered and not _traits.darkness_powered: return {"ok":true}
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	var next := magery(_traits,_environment(now),_policy)
	if next == penalty: return {"ok":true}
	var old := penalty
	penalty = next
	var result: Dictionary = c.actors.reconcile_magery(self,scope)
	if not result.ok: penalty = old
	return result

## The idle check is a single cached deadline comparison. Indoor sun damage
## and outdoor-only magery do not wake TIME every four minutes in a dungeon.
func schedule_after(now: int) -> void:
	revision += 1
	var delay := Calendar.MAX
	if _traits.regeneration or (_traits.sun and _site.get("exposed",_site.outside)) or (_traits.holy and _site.holy):
		delay = _period - now % _period
	if (_site.outside and _traits.light_powered) or (_site.get("exposed",_site.outside) and _traits.darkness_powered):
		delay = mini(delay,Calendar.DAY-now%Calendar.DAY)
		for hour in ([_policy.dawn_hour,_policy.dusk_hour] if _outdoor_hours.is_empty() else _outdoor_hours.slice(0,2)):
			var until := int(hour)*HOUR - now % Calendar.DAY
			delay = mini(delay,until if until > 0 else until+Calendar.DAY)
	next_ms = now+delay if delay < Calendar.MAX-now else Calendar.MAX

static func health(traits: Dictionary, env: Dictionary, swimming: bool, injured: bool, policy: Dictionary) -> Array:
	var pulses := []
	var conditions := 8 | (1 if env.regen_light else 2) | (4 if swimming else 0)
	if injured and (int(traits.regeneration) & conditions):
		pulses.append({"id":"career-regeneration","amount":int(policy.regeneration),"heal":true})
	if traits.sun and env.sun:
		pulses.append({"id":"career-sunlight","amount":int(policy.sunlight_damage),"heal":false})
	if traits.holy and env.holy:
		pulses.append({"id":"career-holy","amount":int(policy.holy_damage),"heal":false})
	return pulses

## The TIME facade owns work until release, including the exact payload across
## an uncertain CHAR intake. Never re-plan from the already changed pools.
func apply_due(packet: Dictionary, work: Dictionary) -> Dictionary:
	if work.has("outcome"): return work.outcome.duplicate(true)
	var a: RefCounted = _owner.get_ref()
	var c: RefCounted = a._core.get_ref()
	var actor: String = c.player_actor
	if not work.has("pulses"):
		if packet.revision != revision or packet.timestamp != next_ms: return a.fail("Stale career deadline.")
		var changed := _reconcile(next_ms)
		if not changed.ok: return changed
		var pulses := []
		if next_ms % _period == 0:
			var vital: Dictionary = c.actors.vital_projection(scope,actor)
			if not vital.ok: return vital
			if not vital.zero_health:
				var swimming: bool = (_traits.regeneration & 4) != 0 and is_instance_valid(c.placement) and c.placement.swimming(scope)
				pulses = health(_traits,_environment(next_ms),swimming,vital.current.health < vital.maximum.health,_policy)
		work.pulses = pulses
		work.interrupted = false
	while not work.pulses.is_empty():
		var pulse: Dictionary = work.pulses[0]
		if not work.has("request"):
			var operation: String = pulse.id+"-"+str(next_ms)
			var record := {"id":pulse.id,"effect":pulse.id,"caster":actor,"cause":pulse.id,
				"model":{"action":"regeneration" if pulse.heal else "damage-over-time"},
				"periodic":{"cast":operation,"element":"magic","sequence":next_ms/_period}}
			work.request = a._pulse_request(actor,record,operation,{"raw":pulse.amount,"amount":pulse.amount})
		var result: Dictionary = a._deliver_pulse(work.request)
		if not result.ok: return result
		work.erase("request")
		work.pulses.pop_front()
		if result.get("interrupted",false) or (not pulse.heal and result.actual > 0 and packet.reason in ["sleep","loiter"]):
			work.interrupted = true
		if result.get("death",false) or result.get("terminal",false):
			work.interrupted = true
			break
	work.outcome = packet.merged({"kind":"interrupted" if work.interrupted or c.snapshot().status == "dead" else "completed"},true)
	return work.outcome.duplicate(true)

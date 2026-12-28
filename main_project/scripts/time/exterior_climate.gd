extends RefCounted
## TIME-005/006/007. WORLD carries the current day's selections. The
## environment is derived again before reveal. Never roll in an AV read.
const Calendar = preload("res://scripts/time/calendar.gd")
const Policy = preload("res://scripts/data/travel_policy.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var _core: WeakRef
var _host := ""
var _ticket := -1
var _sample := {}
var _pixel := []
var policy := {}
var view := {}

func _init(c: RefCounted) -> void:
	_core = weakref(c)
	c.calendar.committed.connect(_tick)
	c.world.pixel_changed.connect(_crossed)

func service_binding() -> Dictionary:
	return {"role":"weather","owner":"TIME","provider":self,"lifetime":"session","ready":true,"required":true,"random_purposes":["weather"]}

func retire(_scope: String) -> void:
	_host = ""
	_ticket = -1
	_sample = {}
	_pixel = []
	policy = {}
	view = {}

static func initial(now: int) -> Dictionary:
	return {"schema":"daily-weather-v1","id":"m2-interior","revision":1,"day":now/Calendar.DAY,"groups":{}}

static func valid(saved: Dictionary, kind: String) -> bool:
	if saved.size()!=5 or not N.integer(saved.get("day"),0,Calendar.MAX/Calendar.DAY) or not N.integer(saved.get("revision"),1,9007199254740991) or not saved.get("groups") is Dictionary: return false
	for group: String in saved.groups:
		if group.is_empty() or saved.groups[group] not in Policy.SKIES: return false
	return saved.get("id") in Policy.SKIES if kind=="exterior" else saved.get("id")=="m2-interior"

func links(world: Dictionary, clock: Dictionary) -> bool:
	var saved: Dictionary = world.weather
	if not clock.has("timestamp") or int(clock.timestamp)/Calendar.DAY!=saved.day: return false
	var c: RefCounted = _core.get_ref()
	var registry: RefCounted = c.actors.definitions
	var outdoors: bool = world.area.kind=="exterior"
	var host: String = world.layout if outdoors else world.area.get("host",world.get("traversal",{}).get("exterior",""))
	if host.is_empty(): return saved.groups.is_empty()
	var settings: Dictionary = registry.point_query("world.arrivals",{"op":"travel","host":host})
	if not settings.ok or not settings.policy.weather.has_all(saved.groups.keys()): return false
	if not outdoors: return true
	var tile: Dictionary = registry.point_query("geography.inputs",{"op":"travel","pixel":world.geography.pixel})
	if not tile.ok: return false
	return saved.groups.get(settings.policy.groups.get(tile.category,""))==saved.id

func _tick(event: Dictionary) -> void:
	if event.new/60000==event.old/60000: return
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if w._scope!=event.session or w._state.get("weather",{}).get("schema")!="daily-weather-v1": return
	var saved: Dictionary = w._state.weather
	if saved.day!=event.new/Calendar.DAY:
		saved.day = event.new/Calendar.DAY
		saved.groups = {}
		saved.revision += 1
	if not w.outdoors() or c.travel.active(): return
	if not _update(event.session,false): c.required_service_lost(event.session,"Outdoor climate unavailable.")

func _crossed(_before: Array, _after: Array) -> void:
	var c: RefCounted = _core.get_ref()
	if not c.world.outdoors() or c.travel.active() or c.world.crossing.busy(): return
	var scope: String = c.world._scope
	if not _update(scope,true): c.required_service_lost(scope,"Outdoor climate unavailable.")

func _update(scope: String, changed: bool) -> bool:
	var c: RefCounted = _core.get_ref()
	if not establish(scope,changed): return false
	if changed and not c.timed_effects.career.refresh_environment().ok: return false
	var lighting: Node = c.provider._lighting
	if not is_instance_valid(lighting) or not lighting.has_method("apply"): return false
	lighting.apply(view,false)
	return true

## Read the already committed selection. A stale daily sample is a missing
## dependency, never authority to draw or to reuse the preceding location.
func outdoor_sky(scope: String, site: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if scope!=w._scope or c.climate!=self or not w.spatial.current(c.placement): return {"ok":false}
	if not w.outdoors() or site not in w.spatial._view.towns: return {"ok":true,"sky":""}
	if _ticket!=c.actors.definitions.content_ticket() or _host!=w._state.layout or _pixel!=w.spatial._view.pixel: return {"ok":false}
	var day: int = c.calendar.committed_ms(scope)/Calendar.DAY
	var saved: Dictionary = w._state.weather
	var group: String = policy.get("groups",{}).get(_sample.get("category",""),"")
	if group=="" or saved.get("day")!=day or view.get("day")!=day or view.get("group")!=group: return {"ok":false}
	var sky: String = saved.groups.get(group,"")
	if sky not in Policy.SKIES or sky!=saved.id or sky!=view.get("weather"): return {"ok":false}
	return {"ok":true,"sky":sky}

static func select(row: Dictionary, source: RefCounted) -> String:
	var total := 0
	for weight in row.values(): total += int(weight)
	var rolled: Dictionary = source.bounded(total)
	if not rolled.ok: return ""
	var n := int(rolled.value)
	for id: String in Policy.SKIES:
		n -= int(row.get(id,0))
		if n<0: return id
	return ""

func current_outside(scope: String) -> bool:
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if w._scope!=scope or not w.outdoors() or _host!=w._state.layout or _ticket!=c.actors.definitions.content_ticket(): return false
	var saved: Dictionary = w._state.weather
	return not view.is_empty() and view.region==_sample.region and view.day==saved.day and view.weather==saved.id and saved.groups.get(view.group)==saved.id and _pixel==w.spatial.point().pixel

# A synchronous initial request can only draw the committed tile's own row.
func initial_row(ticket: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if w._scope!=ticket.scope or not view.is_empty() or _host!=w._state.layout or _ticket!=c.actors.definitions.content_ticket(): return {}
	if not _sample.get("ok",false) or _pixel!=w.spatial.point().pixel or not policy.groups.has(_sample.category): return {}
	return policy.weather[policy.groups[_sample.category]][c.calendar.query().calendar.season]

func establish(scope: String, changed := true, fresh_ticket := {}) -> bool:
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if scope!=w._scope or not w.outdoors(): return false
	var registry: RefCounted = c.actors.definitions
	if _host!=w._state.layout or _ticket!=registry.content_ticket():
		var config: Dictionary = registry.point_query("world.arrivals",{"op":"travel","host":w._state.layout})
		if not config.ok: return false
		policy = config.policy
		_host = w._state.layout
		_ticket = registry.content_ticket()
		changed = true
	if changed:
		_pixel = w.spatial.point().pixel.duplicate()
		_sample = registry.point_query("geography.inputs",{"op":"travel","pixel":_pixel})
	if not _sample.get("ok",false) or not policy.groups.has(_sample.category): return false
	var saved: Dictionary = w._state.weather
	var clock: Dictionary = c.calendar.query()
	if saved.get("day")!=clock.timestamp/Calendar.DAY: return false
	var group: String = policy.groups[_sample.category]
	var season: String = clock.calendar.season
	if not saved.groups.has(group):
		var sky := ""
		if not fresh_ticket.is_empty():
			sky = c.randomness.initial_weather(self,fresh_ticket)
		else:
			var rng: Dictionary = c.randomness.source(scope,self,"weather")
			if not rng.ok: return false
			sky = select(policy.weather[group][season],rng.source)
		if sky.is_empty(): return false
		saved.groups[group] = sky
		saved.revision += 1
	if saved.id!=saved.groups[group]:
		saved.id = saved.groups[group]
		saved.revision += 1
	var hours := Policy.hours(policy,_sample.region,season)
	var h: int = clock.calendar.hour
	view = {"group":group,"weather":saved.id,"day":saved.day,"hours":hours,"region":_sample.region,
		"minute":clock.timestamp%Calendar.DAY/60000,"daylight":h>=hours[0] and h<hours[1],
		"city_lights":(h>=hours[2] or h<hours[3]) if hours[2]>hours[3] else (h>=hours[2] and h<hours[3])}
	return true

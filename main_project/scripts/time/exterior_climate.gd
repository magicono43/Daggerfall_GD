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
signal lamps_changed(enabled: bool)
signal environment_changed
signal schedule_crossed(marker: String, instant: int)
const Crossings = preload("res://scripts/time/calendar_crossings.gd")

func _init(c: RefCounted) -> void:
	_core = weakref(c)
	c.calendar.settled.connect(_settled)

func service_binding() -> Dictionary:
	return {"role":"weather","owner":"TIME","provider":self,"lifetime":"session","ready":true,"required":true,"random_purposes":["weather"]}

func retire(_scope: String) -> void:
	deadline = Calendar.MAX
	_host = ""
	_ticket = -1
	_sample = {}
	_pixel = []
	policy = {}
	view = {}

var deadline := Calendar.MAX

static func initial(now: int) -> Dictionary:
	return {"schema":"daily-weather-v1","id":"m2-interior","revision":1,"day":now/Calendar.DAY,"groups":{},"intervals":{}}

static func valid(saved: Dictionary, kind: String) -> bool:
	if saved.get("schema")!="daily-weather-v1" or not saved.has("id") or saved.size()!=6+int(saved.has("daily_profiles")): return false
	if not N.integer(saved.get("day"),0,Calendar.MAX/Calendar.DAY) or not N.integer(saved.get("revision"),1,9007199254740991): return false
	if not saved.get("groups") is Dictionary or not saved.get("intervals") is Dictionary: return false
	for group: String in saved.groups:
		if not Policy.identifier(group) or not saved.groups[group] is String or not Policy.identifier(saved.groups[group]): return false
	if saved.has("daily_profiles"):
		if not saved.daily_profiles is Dictionary or saved.daily_profiles.is_empty(): return false
		for group: String in saved.daily_profiles:
			if not saved.groups.has(group) or saved.intervals.has(group): return false
			var profile: Variant = saved.daily_profiles[group]
			if profile not in Policy.SKIES or profile==saved.groups[group]: return false
	for group: String in saved.intervals:
		var span: Variant = saved.intervals[group]
		if not saved.groups.has(group) or not span is Array or span.size()!=3 or span[2] not in Policy.SKIES: return false
		if not N.integer(span[0],0,Calendar.MAX) or not N.integer(span[1],1,Calendar.MAX) or span[0]>=span[1]: return false
	return saved.get("id") in saved.groups.values() if kind=="exterior" else saved.get("id")=="m2-interior"

static func compatible(saved: Dictionary, settings: Dictionary, now: int) -> bool:
	if now/Calendar.DAY!=saved.day or saved.intervals.size()!=settings.intervals.size(): return false
	for group: String in saved.groups:
		if not settings.weather.has(group) or not settings.profiles.has(saved.groups[group]): return false
		if not saved.intervals.has(group):
			var id: String = saved.groups[group]
			if settings.profiles[id]!=saved.get("daily_profiles",{}).get(group,id): return false
	for group: String in settings.intervals:
		var span: Array = saved.intervals.get(group,[])
		if span.size()!=3 or now<span[0] or now>=span[1] or settings.profiles.get(saved.groups.get(group))!=span[2]: return false
	return true

func _anchor(world: Dictionary) -> Dictionary:
	if world.area.kind=="exterior": return {"host":world.layout,"pixel":world.geography.pixel}
	if world.area.kind=="building": return {"host":world.area.host,"pixel":world.geography.pixel}
	var w: RefCounted = _core.get_ref().world
	if world.has("traversal"):
		var route: Dictionary = w.routes().saved(world)
		if route.ok: return {"host":route.route.exterior,"pixel":route.route.pixel}
	else:
		var routes: Array = w.routes().anchors(world.layout,"dungeon")
		if not routes.is_empty(): return {"host":routes[0].exterior,"pixel":routes[0].pixel}
	return {}

## SAVE preflight may run over a different active session. Read the
## candidate's host, pixel and season without touching the live view or RNG.
func saved_schedule(world: Dictionary, now: int) -> Dictionary:
	if not world.has("layout") or not world.get("area") is Dictionary: return {}
	if world.area.kind in ["building","exterior"] and not world.get("geography",{}).has("pixel"): return {}
	var anchor := _anchor(world)
	if anchor.is_empty(): return {}
	var registry: RefCounted = _core.get_ref().actors.definitions
	var settings: Dictionary = registry.point_query("world.arrivals",{"op":"travel","host":anchor.host})
	if not settings.ok: return {}
	var tile: Dictionary = registry.point_query("geography.inputs",{"op":"travel","pixel":[int(anchor.pixel[0]),int(anchor.pixel[1])]})
	if not tile.ok: return {}
	const Dates = preload("res://scripts/data/calendar_policy.gd")
	var dates: Dictionary = registry.query(Dates.DOMAIN,"policy","world")
	if not dates.ok: return {}
	var date := Calendar.context(now,Dates.normalized(dates.record.value))
	if not date.ok: return {}
	return {"hours":Policy.hours(settings.policy,tile.region,date.season),"zones":settings.policy.zones.get(world.layout,[])}

func links(world: Dictionary, clock: Dictionary) -> bool:
	var saved: Dictionary = world.weather
	if not clock.has("timestamp") or int(clock.timestamp)/Calendar.DAY!=saved.day: return false
	var anchor := _anchor(world)
	if anchor.is_empty(): return world.area.kind=="dungeon" and not world.has("traversal") and saved.groups.is_empty()
	var registry: RefCounted = _core.get_ref().actors.definitions
	var settings: Dictionary = registry.point_query("world.arrivals",{"op":"travel","host":anchor.host})
	if not settings.ok or not compatible(saved,settings.policy,int(clock.timestamp)): return false
	var tile: Dictionary = registry.point_query("geography.inputs",{"op":"travel","pixel":[int(anchor.pixel[0]),int(anchor.pixel[1])]})
	if not tile.ok or not settings.policy.groups.has(tile.category): return false
	var group: String = settings.policy.groups[tile.category]
	if world.area.kind=="dungeon": return saved.groups.has(group) or not Policy.needs_weather(settings.policy,world.layout)
	return saved.groups.has(group) and (world.area.kind=="building" or saved.groups[group]==saved.id)

func _index(saved: Dictionary) -> void:
	deadline = Calendar.MAX
	for span: Array in saved.intervals.values(): deadline = mini(deadline,int(span[1]))

## Only a new character may initialize the mod schedules. Stock groups
## stay lazy, including the ordinary opening in Privateer's Hold.
func start_intervals(saved: Dictionary, now: int, season: String, source: RefCounted) -> bool:
	var ordered: Array = policy.intervals.keys()
	ordered.sort()
	for group: String in ordered:
		if not renew(saved,policy,group,now,season,source): return false
	_index(saved)
	return true

static func renew(saved: Dictionary, settings: Dictionary, group: String, now: int, season: String, source: RefCounted) -> bool:
	var id := select(settings.weather[group][season],source)
	if id.is_empty(): return false
	var span: Array = settings.intervals[group][id]
	var duration := Policy.milliseconds(span[0])
	var width := Policy.milliseconds(span[1])-duration
	if width>0:
		var draw: Dictionary = source.bounded(width+1)
		if not draw.ok: return false
		duration += int(draw.value)
	# WORLD writes numerical endpoints through bounded native JSON.
	if duration<=0 or duration>9007199254740991-now: return false
	saved.intervals[group] = [now,now+duration,settings.profiles[id]]
	saved.groups[group] = id
	saved.revision += 1
	return true

## Stock IDs name their own profile. Only a different binding needs an
## additional fact, with the same lifetime as the retained daily draw.
static func retain_daily(saved: Dictionary, group: String, id: String, profile: String) -> void:
	saved.groups[group] = id
	if id!=profile:
		if not saved.has("daily_profiles"): saved["daily_profiles"] = {}
		saved.daily_profiles[group] = profile
	saved.revision += 1

func _advance(event: Dictionary, saved: Dictionary) -> bool:
	if event.new/Calendar.DAY!=saved.day:
		saved.day = event.new/Calendar.DAY
		saved.erase("daily_profiles")
		for group: String in saved.groups.keys():
			if not saved.intervals.has(group): saved.groups.erase(group)
		saved.revision += 1
	if event.new<deadline: return true
	if event.new!=deadline: return false
	var c: RefCounted = _core.get_ref()
	var rng: Dictionary = c.randomness.source(event.session,self,"weather")
	if not rng.ok: return false
	var ordered: Array = saved.intervals.keys()
	ordered.sort()
	var season: String = c.calendar.query().calendar.season
	for group: String in ordered:
		if saved.intervals[group][1]==event.new and not renew(saved,policy,group,event.new,season,rng.source): return false
	_index(saved)
	return true

## Only split for requested markers. One day's resolved hours remain
## valid until midnight. Re-evaluate regional policy at the next segment.
func next_change(now: int) -> int:
	if view.is_empty() or not schedule_crossed.has_connections(): return deadline
	var limit := mini(Calendar.DAY-now%Calendar.DAY,Calendar.MAX-now)
	var c: RefCounted = _core.get_ref()
	var hours: Array = c.travel.leg_hours(now) if c.travel.active() else view.hours
	for hour in hours+[12]:
		var offset := int(hour)*3600000-now%Calendar.DAY
		if offset>0: limit = mini(limit,offset)
	return mini(deadline,now+limit)

func _tick(event: Dictionary) -> void:
	if event.new<deadline and event.new/60000==event.old/60000: return
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if w._scope!=event.session or w._state.get("weather",{}).get("schema")!="daily-weather-v1": return
	if not _advance(event,w._state.weather):
		c.required_service_lost(event.session,"Weather interval unavailable.")
		return
	if policy.is_empty(): return
	if not c.travel.active() and not establish(event.session,false):
		c.required_service_lost(event.session,"Current climate unavailable.")
		return
	if schedule_crossed.has_connections():
		var hours: Array = c.travel.leg_hours(event.new) if c.travel.active() else view.hours
		if hours.size()==4:
			for crossing: Dictionary in Crossings.daylight(event.old,event.new,hours):
				schedule_crossed.emit(crossing.marker,crossing.timestamp)
	if not c.travel.active() and not event.scheduler_ready: _present(c)

func _settled(event: Dictionary) -> void:
	var c: RefCounted = _core.get_ref()
	if event.session==c.world._scope and not c.travel.active() and not view.is_empty():
		_present(c)

func _present(c: RefCounted) -> void:
	var lighting: Node = c.provider._lighting
	if not is_instance_valid(lighting): return
	if c.world.outdoors() and lighting.has_method("apply"): lighting.apply(view,false)
	else:
		if lighting.has_node("ExteriorWindow"): lighting.get_node("ExteriorWindow").apply(view,false)
		if lighting.has_node("Openings"):
			for column: Node in lighting.get_node("Openings").get_children():
				column._weather(view.profile,view.atmosphere.get("blend",0.5))

func _crossed(_before: Array, _after: Array) -> void:
	var c: RefCounted = _core.get_ref()
	if not c.world.outdoors() or c.travel.active() or c.world.crossing.busy(): return
	var scope: String = c.world._scope
	if not establish(scope,true) or not c.timed_effects.career.refresh_environment().ok:
		c.required_service_lost(scope,"Outdoor climate unavailable.")
	else: _present(c)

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
	if not policy.profiles.has(sky) or sky!=saved.id or sky!=view.get("weather"): return {"ok":false}
	return {"ok":true,"sky":sky}

static func select(row: Dictionary, source: RefCounted) -> String:
	var total := 0
	for weight in row.values(): total += int(weight)
	var rolled: Dictionary = source.bounded(total)
	if not rolled.ok: return ""
	var n := int(rolled.value)
	var ids := Policy.SKIES.duplicate()
	var extra := row.keys().filter(func(id): return id not in Policy.SKIES)
	extra.sort()
	ids.append_array(extra)
	for id: String in ids:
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
	if w._scope!=ticket.scope or not view.is_empty() or _ticket!=c.actors.definitions.content_ticket(): return {}
	if not _sample.get("ok",false) or not policy.groups.has(_sample.category): return {}
	if w.outdoors():
		if _host!=w._state.layout or _pixel!=w.spatial.point().pixel: return {}
	else:
		var anchor := _anchor(w._state)
		if anchor.is_empty() or _host!=anchor.host or _pixel!=[int(anchor.pixel[0]),int(anchor.pixel[1])]: return {}
		if not Policy.needs_weather(policy,w._state.layout): return {}
	return policy.weather[policy.groups[_sample.category]][c.calendar.query().calendar.season]

func establish(scope: String, changed := true, fresh_ticket := {}) -> bool:
	var c: RefCounted = _core.get_ref()
	var w: RefCounted = c.world
	if scope!=w._scope or w._state.is_empty(): return false
	var registry: RefCounted = c.actors.definitions
	var state: Dictionary = w._state
	var saved: Dictionary = state.weather
	var clock: Dictionary = c.calendar.query()
	if saved.get("day")!=clock.timestamp/Calendar.DAY: return false
	if changed:
		var host: String = state.area.get("host",state.layout)
		if state.area.kind=="dungeon":
			var anchor := _anchor(state)
			if anchor.is_empty():
				view = {}
				policy = {}
				_host = ""
				return saved.groups.is_empty()
			host = anchor.host
			_pixel = [int(anchor.pixel[0]),int(anchor.pixel[1])]
		else:
			if not w.spatial._view.has("pixel"): return false
			_pixel = w.spatial.point().pixel
		if _host!=host or _ticket!=registry.content_ticket():
			var config: Dictionary = registry.point_query("world.arrivals",{"op":"travel","host":host})
			if not config.ok: return false
			policy = config.policy
			_host = host
			_ticket = registry.content_ticket()
		_sample = registry.point_query("geography.inputs",{"op":"travel","pixel":_pixel})
		_index(saved)
	if not _sample.get("ok",false) or not policy.groups.has(_sample.category): return false
	var group: String = policy.groups[_sample.category]
	var season: String = clock.calendar.season
	if not fresh_ticket.is_empty() and not policy.intervals.is_empty():
		if not c.randomness.initial_intervals(self,fresh_ticket): return false
	if not saved.groups.has(group) and (state.area.kind!="dungeon" or Policy.needs_weather(policy,state.layout)):
		if policy.intervals.has(group): return false
		var sky := ""
		if not fresh_ticket.is_empty():
			sky = c.randomness.initial_weather(self,fresh_ticket)
		else:
			var rng: Dictionary = c.randomness.source(scope,self,"weather")
			if not rng.ok: return false
			sky = select(policy.weather[group][season],rng.source)
		if sky.is_empty(): return false
		retain_daily(saved,group,sky,policy.profiles[sky])
	var selected: String = saved.groups.get(group,"")
	if w.outdoors() and saved.id!=selected:
		saved.id = selected
		saved.revision += 1
	var hours := Policy.hours(policy,_sample.region,season)
	var h: int = clock.calendar.hour
	var prior := view
	view = {"group":group,"weather":selected,"day":saved.day,"hours":hours,"region":_sample.region,
		"profile":policy.profiles.get(selected,""),"category":_sample.category,"season":season,
		"atmosphere":policy.atmosphere.get(selected,{}),
		"minute":clock.timestamp%Calendar.DAY/60000,"daylight":h>=hours[0] and h<hours[1],
		"city_lights":(h>=hours[2] or h<hours[3]) if hours[2]>hours[3] else (h>=hours[2] and h<hours[3])}
	if prior.get("city_lights")!=view.city_lights: lamps_changed.emit(view.city_lights)
	if changed or prior.get("weather")!=selected or prior.get("daylight")!=view.daylight or prior.get("day")!=view.day:
		environment_changed.emit()
	return true

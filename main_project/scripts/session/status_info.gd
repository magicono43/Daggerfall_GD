extends RefCounted
## Read-only UI composition. Each future section retains its real domain owner.
const Data = preload("res://scripts/data/status_profile.gd")
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Text = preload("res://scripts/save/presentation.gd")
const OWNERS := {"location":"WORLD","legal":"LAW","conditions":"MAGIC"}
var _core: WeakRef
var scope := ""
var entries := {}
var _calling := false
var _binding_error := false
var _epoch := 0
var _profile := {} # Validated UI configuration only, scoped to DATA identity.
var _profile_ticket := -1
var _definitions_id := 0
func _init(core: RefCounted) -> void: _core = weakref(core)
func bind(session: String, services: Array) -> Dictionary:
	if _calling: return {"ok":false}
	retire(scope)
	var candidate := {}
	for service: Dictionary in services:
		if not service.has("status_section"): continue
		var d: Variant = service.status_section
		if not d is Dictionary or d.size() != 2 or not OWNERS.has(d.get("section")) or service.owner != OWNERS[d.section] or typeof(d.get("version")) != TYPE_INT or d.version < 1 or candidate.has(d.section) or service.lifetime != "session" or not service.ready: _binding_error = true; return {"ok":false}
		var p: Object = service.provider
		if not is_instance_valid(p) or not p.has_method("status_current") or not p.has_method("status_read"): _binding_error = true; return {"ok":false}
		candidate[d.section] = {"provider":weakref(p),"declaration":d.duplicate(true)}
	scope = session; entries = candidate; _epoch += 1
	return {"ok":true}
func retire(session: String) -> void:
	if scope == session:
		entries.clear(); scope = ""; _binding_error = false; _epoch += 1
		_profile.clear(); _profile_ticket = -1; _definitions_id = 0
func remove(owner: Object, session: String, section: String) -> bool:
	if _calling or session != scope or not entries.has(section) or entries[section].provider.get_ref() != owner: return false
	# Removed providers become unavailable, never a fabricated healthy/legal fact.
	entries.erase(section); _epoch += 1; return true
func _section(section: String, packet: Dictionary) -> Dictionary:
	if _calling or _binding_error or not entries.has(section): return {"kind":"unknown"}
	var e: Dictionary = entries[section]
	var p: Object = e.provider.get_ref()
	if not is_instance_valid(p): return {"kind":"unknown"}
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	var epoch := _epoch
	_calling = true; OS.add_logger(monitor)
	var current: Variant = p.call("status_current",scope,e.declaration.version)
	var value: Variant
	if typeof(current) == TYPE_BOOL and current:
		var request := packet.duplicate(true); request.section = section; request.version = e.declaration.version; request.make_read_only()
		value = p.call("status_read",request)
		current = p.call("status_current",scope,e.declaration.version)
	OS.remove_logger(monitor); _calling = false
	var c: RefCounted = _core.get_ref()
	if not monitor.errors.is_empty() or not value is Dictionary or typeof(current) != TYPE_BOOL or not current or scope != packet.session or c.snapshot().session != scope or c.player_actor != packet.actor or c.actors.definitions == null or c.actors.definitions.content_ticket() != packet.content or not entries.has(section) or epoch != _epoch: return {"kind":"unknown"}
	if value.get("kind") != "known" or typeof(value.get("revision")) != TYPE_INT or value.revision < 1: return {"kind":"unknown"}
	var valid := false
	match section:
		"location": valid = Data.words(value.get("name")) and value.get("region") is String and value.region.length() <= 300
		"legal": valid = Data.words(value.get("jurisdiction")) and Data.words(value.get("standing"))
		"conditions":
			valid = typeof(value.get("healthy")) == TYPE_BOOL and value.get("messages") is Array and value.messages.size() <= 16
			if valid:
				valid = value.messages.is_empty() if value.healthy else not value.messages.is_empty()
				for message in value.messages:
					if not Data.words(message,1000): valid = false
	if not valid: return {"kind":"unknown"}
	# Project only bounded fields consumed by this section; extra owner state
	# must not turn a popup query into a deep copy of an arbitrary graph.
	var projection := {"kind":"known","revision":value.revision}
	for key in {"location":["name","region"],"legal":["jurisdiction","standing"],"conditions":["healthy","messages"]}[section]:
		projection[key] = value[key].duplicate() if value[key] is Array else value[key]
	return projection
static func interpolate(template: String, values: Dictionary) -> String:
	# Substitute once; player/mod-supplied values cannot become new placeholders.
	var result := ""; var cursor := 0
	for match_ in RegEx.create_from_string("\\{([^{}]+)\\}").search_all(template):
		result += template.substr(cursor,match_.get_start()-cursor)+str(values.get(match_.get_string(1),"")); cursor = match_.get_end()
	return result+template.substr(cursor)
func text(profile: Dictionary, definitions: RefCounted, locale: String, key: String, values := {}) -> String:
	var fallback: String = profile.templates[key]
	var read: Dictionary = Catalog.lookup(definitions,"status",key,locale)
	if read.ok and not (read.get("resolved_locale") == "en" and str(read.get("winner",{}).get("provider","")).begins_with("@shipped/")):
		var translated := Text.literal(read.tokens,values)
		if not translated.is_empty(): return translated
	return interpolate(fallback,values)
func calendar_label(definitions: RefCounted, locale: String, key: String, fallback: String) -> String:
	var read: Dictionary = Catalog.lookup(definitions,"status",key,locale)
	if read.ok and not (read.get("resolved_locale") == "en" and str(read.get("winner",{}).get("provider","")).begins_with("@shipped/")):
		var translated := Text.literal(read.tokens,{})
		if not translated.is_empty(): return translated
	return fallback
func date_fields(profile: Dictionary, definitions: RefCounted, locale: String, d: Dictionary) -> Dictionary:
	var fields := _month_day(profile,definitions,locale,d)
	fields.weekday = calendar_label(definitions,locale,"weekday."+str(d.weekday),profile.weekdays[d.weekday])
	return fields

func _month_day(profile: Dictionary, definitions: RefCounted, locale: String, d: Dictionary) -> Dictionary:
	var i: int = 3 if d.day in [11,12,13] or d.day%10 not in [1,2,3] else d.day%10-1
	return {"day":str(d.day),"ordinal":calendar_label(definitions,locale,"ordinal."+str(i),profile.ordinals[i]),
		"month":calendar_label(definitions,locale,"month."+str(d.month-1),profile.months[d.month-1])}

# Only capture already-public WORLD text, or the named starting dungeon.
# Never resolve a hidden location ID through the geography catalog.
func public_place(session: String, locale: String) -> String:
	var c: RefCounted = _core.get_ref()
	var world: Dictionary = c.world.status_context(session,locale,true)
	if not world.ok: return ""
	if world.has("name"): return world.name
	if not world.get("starting_dungeon",false): return ""
	var read: Dictionary = c.actors.definitions.query(Data.DOMAIN,"profiles","default")
	return read.record.value.locations.get(world.location,{}).get("name","") if read.ok else ""

func note_fields(definitions: RefCounted, locale: String, entry: Dictionary, page: Dictionary) -> Dictionary:
	var d := preload("res://scripts/time/calendar.gd").decode(entry.created)
	var key := Vector2i(d.month,d.day)
	if not page.has(key):
		var read: Dictionary = definitions.query(Data.DOMAIN,"profiles","default")
		if not read.ok: return {}
		page[key] = _month_day(read.record.value,definitions,locale,d)
	return page[key].merged({"time":"%02d:%02d:%02d"%[d.hour,d.minute,d.second],"year":str(d.year),"place":entry.place})

func journal_date(definitions: RefCounted, locale: String, d: Dictionary) -> String:
	var read: Dictionary = definitions.query(Data.DOMAIN,"profiles","default")
	if not read.ok: return ""
	return Text.text(definitions,locale,"journal_date","{weekday:string:plain} the {day:string:plain}{ordinal:string:plain} of {month:string:plain}",date_fields(read.record.value,definitions,locale,d),"status")

func query(locale: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var state: Dictionary = c.snapshot()
	if _calling or scope.is_empty() or state.session != scope or not state.ready or c.busy() or c.actors.definitions == null: return {"ok":false,"kind":"stale_status"}
	var definitions: RefCounted = c.actors.definitions
	if _profile_ticket != definitions.content_ticket() or _definitions_id != definitions.get_instance_id():
		var read: Dictionary = definitions.query(Data.DOMAIN,"profiles","default")
		if not read.ok: return {"ok":false,"kind":"unavailable_status"}
		_profile = read.record.value; _profile_ticket = definitions.content_ticket(); _definitions_id = definitions.get_instance_id()
	# Keep this small root alive if a checked callback retires the registration;
	# nested immutable configuration is shared, not copied for a point query.
	var profile: Dictionary = _profile.duplicate()
	var packet := {"session":scope,"actor":c.player_actor,"content":definitions.content_ticket(),"locale":locale}
	var location := _section("location",packet)
	if location.kind != "known" and not entries.has("location") and not _binding_error:
		var world: Dictionary = c.world.status_context(scope,locale)
		if world.ok and profile.locations.has(world.location): location = profile.locations[world.location].merged({"kind":"known"})
		elif world.ok and Data.words(world.get("name")): location = {"kind":"known","name":world.name,"region":""}
	var lines: Array[String] = []
	lines.append(text(profile,definitions,locale,"location_region" if location.get("region","") != "" else "location",{"location":location.get("name",""),"region":location.get("region","")} ) if location.kind == "known" else text(profile,definitions,locale,"unknown_location"))
	var clock: Dictionary = c.calendar.query()
	if clock.ok:
		var d: Dictionary = clock.calendar
		var fields := date_fields(profile,definitions,locale,d)
		lines.append(text(profile,definitions,locale,"time",fields.merged({"hour":str(d.hour),"minute":"%02d" % d.minute,"year":str(d.year)})))
	var legal := _section("legal",packet)
	lines.append(text(profile,definitions,locale,"legal",{"jurisdiction":legal.get("jurisdiction",""),"standing":legal.get("standing","")}) if legal.kind == "known" else text(profile,definitions,locale,"unknown_legal"))
	var conditions := _section("conditions",packet)
	var health: String
	if conditions.kind == "known": health = text(profile,definitions,locale,"healthy") if conditions.healthy else "\n".join(conditions.messages)
	else:
		health = text(profile,definitions,locale,"unknown_health")
		var vitals: Dictionary = c.actors.vital_projection(scope,c.player_actor)
		if vitals.ok:
			var values := {}
			for pool in ["health","fatigue","magicka"]: values[pool] = str(vitals.current[pool]); values["max_"+pool] = str(vitals.maximum[pool])
			health += "\n"+text(profile,definitions,locale,"pools",values)
	if c.snapshot().session != scope or not c.snapshot().ready or c.busy() or definitions.content_ticket() != packet.content: return {"ok":false,"kind":"stale_status"}
	return {"ok":true,"session":scope,"actor":c.player_actor,"content":packet.content,"summary":"\n".join(lines),"health":health,"capabilities":{"location":location.kind,"time":"known" if clock.ok else "unknown","legal":legal.kind,"conditions":conditions.kind},"view":profile.view}

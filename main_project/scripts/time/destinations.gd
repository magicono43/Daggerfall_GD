extends RefCounted
## TIME-012. A single short-lived map opening owns this index. No quote,
## payment, clock advance, discovery or target redirection is possible here.
const Profile = preload("res://scripts/data/place_map_profile.gd")
const Maps = preload("res://scripts/world/place_maps.gd")
var _core: WeakRef
var _scope: String
var _revision := -1
var _ticket: int
var _settings: Dictionary
var _locale: String
var _rows := {}
var _ordered := {}
var _regions := {}
var _journal := {}
var _choice := {}
var region := ""
var hidden := {}

func _init(core: RefCounted, scope: String, settings: Dictionary, locale: String, filters: Dictionary) -> void:
	_core = weakref(core)
	_scope = scope
	_settings = settings.duplicate(true)
	_locale = locale
	hidden = filters.duplicate()
	_ticket = core.world.maps.context(scope).get("ticket",-1)
	_regions = core.world.discovery.regions(scope)
	for id: String in _regions:
		var entry: Dictionary = _regions[id]
		entry.name = Maps.localized(entry,locale).name
		entry.erase("text")
	region = core.world.map_region(scope).get("region","")
	if not _regions.has(region): region = ""

func current() -> bool:
	var c: RefCounted = _core.get_ref()
	if c==null or _scope.is_empty() or not c.world.discovery.current(_scope) or c.busy(): return false
	var frame: Dictionary = c.world.maps.context(_scope)
	if frame.get("ticket")!=_ticket: return false
	if _revision!=frame.revision:
		_rows.clear()
		_ordered.clear()
		_revision = frame.revision
	return true

func retire() -> void:
	_scope = ""
	_rows.clear()
	_ordered.clear()
	_regions.clear()
	cancel()

func regions() -> Dictionary:
	return _regions.duplicate(true) if current() else {}

func change_region(id: String) -> bool:
	if not current() or (not id.is_empty() and not _regions.has(id)): return false
	cancel()
	region = id
	if _settings.scope=="region":
		_rows.clear()
		_ordered.clear()
	return true

func toggle(group: String) -> bool:
	if group not in Profile.GROUPS or not current(): return false
	if not hidden.erase(group): hidden[group] = true
	if _journal.is_empty(): _choice.clear()
	return true

static func _before(a: Dictionary, b: Dictionary) -> bool:
	if a.sort_name!=b.sort_name: return a.sort_name < b.sort_name
	if a.name!=b.name: return a.name < b.name
	return a.id < b.id

func _load(id: String, ordered := true) -> Array:
	if not _regions.has(id): return []
	if not _rows.has(id):
		var c: RefCounted = _core.get_ref()
		var list: Array = c.world.discovery.places(_scope,id)
		for item: Dictionary in list:
			var aliases := []
			if item.has("text"):
				var label := Maps.localized(item,_locale)
				item.name = label.name
				aliases = label.aliases
				item.erase("text")
			var term: String = item.name.to_lower()
			var terms: Array = [term]
			for alias: String in aliases: terms.append(alias.to_lower())
			item.area = _regions[id].name
			item.group = Profile.group(_settings,item.type)
			item.sort_name = term
			item.terms = terms
		_rows[id] = list
	if ordered and not _ordered.has(id):
		_rows[id].sort_custom(_before)
		_ordered[id] = true
	return _rows[id]

func _public(row: Dictionary) -> Dictionary:
	var value := row.duplicate()
	value.erase("sort_name")
	value.erase("terms")
	return value

func pins(towns := false) -> Array:
	var result := []
	if not current(): return result
	for row: Dictionary in _load(region):
		if towns:
			if row.type not in [0,1,2,3,5,6,8,9,11]: continue
		elif hidden.has(row.group): continue
		result.append(_public(row))
	return result

func _rank(terms: Array, query: String) -> int:
	var best := 1000
	for term: String in terms:
		if term==query: return 0
		if _settings.matching=="exact": continue
		if term.begins_with(query): best = 1
		elif _settings.matching=="near" and query.length()>=3 and best>1:
			if term.contains(query): best = 2
			else:
				var score := term.left(256).similarity(query)
				if score>=0.45: best = mini(best,3+roundi((1.0-score)*100.0))
	return best

## Search runs on explicit submission, never on every text edit. Scan the
## sorted authorized names once. Keep at most limit+1 per score bucket.
func search(value: String, towns := false) -> Dictionary:
	var query := value.strip_edges().to_lower()
	var answer := {"rows":[],"capped":false,"empty":query.is_empty(),"examined":0}
	if query.is_empty() or query.length()>80 or not current(): return answer
	var limit := int(_settings.limit)
	var buckets := {}
	var global: bool = _settings.scope=="world" and not towns
	for id: String in (_regions.keys() if global else [region]):
		for row: Dictionary in _load(id,not global):
			if towns:
				if row.type not in [0,1,2,3,5,6,8,9,11]: continue
			elif hidden.has(row.group): continue
			answer.examined += 1
			var rank := _rank(row.terms,query)
			if rank==1000: continue
			if _settings.ranking=="prefix" and rank>2: rank = 3
			if not buckets.has(rank): buckets[rank] = []
			var group: Array = buckets[rank]
			if global:
				var index := group.bsearch_custom(row,_before)
				if index<=limit: group.insert(index,row)
				if group.size()>limit+1: group.pop_back()
			elif group.size()<=limit: group.append(row)
	var scores := buckets.keys()
	scores.sort()
	for rank: int in scores:
		for row: Dictionary in buckets[rank]:
			if answer.rows.size()>=limit:
				answer.capped = true
				return answer
			answer.rows.append(_public(row))
	return answer

func _attested(request: Dictionary) -> bool:
	var c: RefCounted = _core.get_ref()
	var owner: Object = c.provider
	if not is_instance_valid(owner) or not owner.has_method("authorizes_map_link") or request.get("session")!=_scope or not c.world.discovery.belongs_to(_scope,request.get("character")) or request.get("precision") not in ["partial","exact"] or not request.get("site") is String: return false
	return owner.authorizes_map_link(request.duplicate(true))==true and current() and c.provider==owner

func journal(owner: Object, request: Dictionary) -> Dictionary:
	if not current() or owner!=_core.get_ref().provider or not _attested(request): return {"ok":false}
	var read: Dictionary = _core.get_ref().world.discovery.site(_scope,request.site)
	if read.get("precision","none")=="none" or not change_region(read.region): return {"ok":false}
	if read.precision!="exact" or request.precision!="exact": return {"ok":true,"precision":"partial","region":region}
	_journal = request.duplicate(true)
	return choose(request.site,"journal")

func choose(id: String, source: String) -> Dictionary:
	if not current() or source not in ["pin","picker","search","journal"]: return {"ok":false}
	_choice.clear()
	if source=="journal":
		if _journal.get("site")!=id or not _attested(_journal): return {"ok":false}
	else: _journal.clear()
	var c: RefCounted = _core.get_ref()
	if not c.world.discovery.exact(_scope,id): return {"ok":false}
	var place: Dictionary = c.world.discovery.site(_scope,id)
	if place.get("precision")!="exact": return {"ok":false}
	if place.region!=region and (source!="search" or _settings.scope!="world"): return {"ok":false}
	for row: Dictionary in _load(place.region):
		if row.id!=id: continue
		if source!="journal" and hidden.has(row.group): return {"ok":false}
		_choice = _public(row)
		region = place.region
		return preview()
	return {"ok":false}

func preview() -> Dictionary:
	if not current() or _choice.is_empty(): return {"ok":false}
	var c: RefCounted = _core.get_ref()
	var journal_ok := not _journal.is_empty() and _attested(_journal)
	if not _journal.is_empty() and not journal_ok:
		cancel()
		return {"ok":false}
	if (not journal_ok and hidden.has(_choice.group)) or not c.world.discovery.exact(_scope,_choice.id):
		cancel()
		return {"ok":false}
	var origin: Dictionary = c.world.maps.context(_scope)
	if origin.is_empty() or region!=_choice.region:
		cancel()
		return {"ok":false}
	return {"ok":true,"precision":"exact","site":_choice.id,"destination":_choice.duplicate(true),
		"origin":origin,"travel_ready":false}

func cancel() -> void:
	var c: RefCounted = _core.get_ref()
	if c!=null: c.travel.cancel(self)
	_journal.clear()
	_choice.clear()

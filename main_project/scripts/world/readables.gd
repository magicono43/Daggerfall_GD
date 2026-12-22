extends RefCounted
## Character knowledge belongs to the session, never to a physical copy or
## dungeon visit. Map availability and the authored notebook entry project
## from the same permanent exact mark. There is no delivery receipt to replay.
const Data = preload("res://scripts/data/readables.gd")
const Geo = preload("res://scripts/data/geography_inputs.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var _world: WeakRef
var _view: Control
var _pending := {}
var _layer_owner: WeakRef

func _init(world: RefCounted) -> void:
	_world = weakref(world)

static func failure(reason: String, kind := "unavailable") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

static func validate(registry: RefCounted, knowledge: Dictionary) -> Dictionary:
	var bookmarks: Variant = knowledge.get("bookmarks",{})
	if not bookmarks is Dictionary or not knowledge.get("map_records") is Array: return failure("Expected character bookmarks and discoveries.")
	for id: String in bookmarks:
		var mark: Variant = bookmarks[id]
		if not Data.keys(mark,["work","edition","anchor","line"]) or not mark.edition is String or mark.edition.length() != 64 or not mark.edition.is_valid_hex_number(false) or not Data.IDs.valid_id(mark.anchor) or not N.integer(mark.line,0,262144): return failure("Invalid saved passage.")
		var work: Dictionary = registry.point_query(Data.DOMAIN,{"op":"work","id":id})
		if not work.ok or mark.work != work.identity: return failure("The saved work is unavailable.")
		# A changed edition can still open from the beginning with notice.
		# No raw page number or translated title substitutes for a passage.
	var seen := {}
	for mark: Variant in knowledge.map_records:
		if not Data.keys(mark,["site","region","name","pixel","rule","note","precision","available"]) or mark.precision != "exact" or mark.available != true or not mark.site is Dictionary or not mark.rule is Dictionary or not Data.IDs.valid_id(mark.rule.get("record")) or not mark.note is String: return failure("Invalid exact map mark.")
		var site := Geo.resolve_identity(registry,mark.site)
		if not site.ok or not Geo.map_eligible(site.record.value) or seen.has(mark.site.local): return failure("The discovered place is missing, restricted or duplicated.")
		var d: Dictionary = site.record.value.data
		if d.region != mark.region or not N.equal_input(d.position,mark.pixel) or d.name != mark.name or not mark.note.contains(d.name): return failure("The discovered place has changed.")
		var rule: Dictionary = registry.query(Data.DOMAIN,"catalog",mark.rule.record)
		if not rule.ok or rule.record.identity != mark.rule or rule.record.value.kind != "map": return failure("Missing discovery source.")
		var policy: Dictionary = rule.record.value
		if policy.region not in ["current",mark.region] or candidates([mark.site.local],policy,{}).is_empty(): return failure("The site does not match its discovery source.")
		seen[mark.site.local] = true
	return {"ok":true}

func busy() -> bool:
	return not _pending.is_empty()

func retire() -> void:
	_release()
	if is_instance_valid(_view): _view.retire()
	_view = null

func _release() -> void:
	_pending.clear()
	var windows: RefCounted = _layer_owner.get_ref() if _layer_owner != null else null
	if windows != null and windows.changed.is_connected(_context_changed): windows.changed.disconnect(_context_changed)
	_layer_owner = null

func _context_changed() -> void:
	# Closing Inventory explicitly abandons an uncommitted selection. Repaint,
	# retry, and child dialogs do not. No item or discovery has been published.
	var windows: RefCounted = _layer_owner.get_ref()
	if windows == null or not windows.layers().any(func(entry: Dictionary): return entry.id == _pending.get("layer")): _release()

func use(shell: RefCounted, owner: Object, target: Dictionary, resolved: Dictionary) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if w == null or shell.core.world != w or not shell.core.items.use_current(owner,target) or w._scope != target.session or shell.windows.top().get("id") != target.layer: return failure("Select a current inventory item.","stale_item")
	var registry: RefCounted = shell.core.items.definitions
	var locale: String = shell.host.controller.providers.presentation.locale
	# Never accept caller-supplied content or a different action from the
	# synchronous ITEM grant. In particular a reusable map still needs access.
	var checked: Dictionary = shell.core.items.resolve_use(owner,target)
	if not checked.ok or checked != resolved: return failure("The selected item changed.","stale_item")
	match checked.window:
		"map": return _map(shell,owner,target,checked.payload.rule,locale)
		"recipe":
			var message := preload("res://scripts/data/alchemy.gd").recipe_text(checked.payload,registry,locale)
			var label: Dictionary = shell.core.items.utility.disclosure(checked.record,locale)
			if message.is_empty() or not label.ok: return failure(Data.message(registry,locale,"unavailable"))
			return {"ok":true,"kind":"read-recipe","message":label.name+"\n"+message}
		"reader":
			var key: String = checked.payload.work
			var edition: Dictionary = registry.point_query(Data.DOMAIN,{"op":"edition","id":key,"locale":locale})
			if not edition.ok: return failure(Data.message(registry,locale,"unavailable"))
			var position: Dictionary = w._state.knowledge.get("bookmarks",{}).get(key,{})
			return _open(shell,owner,target,edition,position)
	return failure("Unsupported reading action.")

static func candidates(sites: Array, rule: Dictionary, known: Dictionary) -> Array:
	var allowed := {}
	var excluded := {}
	for id in rule.include: allowed[id] = true
	for id in rule.hidden: excluded[id] = true
	var pool := []
	for site in sites:
		if known.has(site) or excluded.has(site) or (not allowed.is_empty() and not allowed.has(site)): continue
		if rule.fixed == "" or rule.fixed == site: pool.append(site)
	return pool

func _map(shell: RefCounted, owner: Object, target: Dictionary, rule_id: String, locale: String) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	var registry: RefCounted = shell.core.items.definitions
	var rule: Dictionary = registry.query(Data.DOMAIN,"catalog",rule_id)
	if not rule.ok or rule.record.value.kind != "map": return failure("The map's destination is unavailable.")
	var policy: Dictionary = rule.record.value
	var origin: String = w._state.location
	var location: Dictionary = registry.query(Geo.DOMAIN,origin.get_slice("#",0),origin.get_slice("#",1))
	if not location.ok or location.record.value.kind != "location": return failure("Current region unavailable.")
	var region: String = location.record.value.data.region if policy.region == "current" else policy.region
	var source := {"session":target.session,"actor":target.actor,"id":target.id,"revision":target.item_revision,
		"inventory":target.inventory,"context":target.context,"owner":owner.get_instance_id(),"rule":rule_id,"region":region}
	if busy() and _pending.source != source:
		# A different retained map cannot be replaced by a new request.
		if shell.core.items.resolve_use(owner,_pending.target).ok: return failure("Finish reading the selected map first.","busy")
		_release()
	var available: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"map-sites","region":region})
	if not available.ok: return failure("Current map data unavailable.")
	var known := {}
	var knowledge: Dictionary = w._state.knowledge
	if knowledge.discovered: known[origin] = true
	for mark: Dictionary in knowledge.map_records: known[mark.site.local] = true
	var pool := candidates(available.sites,policy,known)
	if pool.is_empty() or (busy() and _pending.site not in pool):
		_release()
		return failure(Data.message(registry,locale,"exhausted"),"map_exhausted")
	if not busy():
		var selected := 0
		if policy.fixed == "":
			var stream: Dictionary = shell.core.randomness.source(target.session,w,"world-discovery")
			if not stream.ok: return failure("Map selection unavailable.")
			var choice: Dictionary = stream.source.bounded(pool.size())
			if not choice.ok: return failure("Map selection failed.")
			selected = choice.value
		_pending = {"source":source.duplicate(true),"target":target.duplicate(true),"layer":target.layer,"site":pool[selected]}
		_layer_owner = weakref(shell.windows)
		shell.windows.changed.connect(_context_changed)
	var ref: PackedStringArray = _pending.site.split("#")
	var site: Dictionary = registry.query(Geo.DOMAIN,ref[0],ref[1])
	if not site.ok or not Geo.map_eligible(site.record.value) or site.record.value.data.region != region: return failure("Map target unavailable. Try again.")
	var d: Dictionary = site.record.value.data
	var note := Data.message(registry,locale,"note")
	var shown := Data.message(registry,locale,"discovery")
	if not note.contains("%map") or not shown.contains("%map"): return failure("Map text unavailable. Try again.")
	var mark := {"site":site.record.identity,"region":region,"pixel":d.position,"name":d.name,"rule":rule.record.identity,
		"note":note.replace("%map",d.name),"precision":"exact","available":true}
	# No yield or observer between the last fallible commit and publishing
	# this complete fact. Failed ITEM commit retains the exact selection.
	if not shell.core.items.use_current(owner,target): return failure("The item has changed.","stale_item")
	if policy.consume:
		var consumed: Dictionary = shell.core.items.consume_use(owner,target)
		if not consumed.ok: return consumed
	knowledge.map_records.append(mark)
	_release()
	return {"ok":true,"kind":"discovered","committed":true,"message":shown.replace("%map",d.name)}

## The sheet owns the parent window. Read only the completed CHAR text.
## This temporary reader has no item, map note, bookmark or SAVE payload.
func history(shell: RefCounted) -> Dictionary:
	var sheet: Control = shell.character_view
	if not is_instance_valid(sheet) or not sheet.active() or shell.core.busy(): return failure("Character Sheet unavailable.")
	var identity: Dictionary = sheet.model.facts.identity
	if identity.creation_receipt != preload("res://scripts/char/created_player.gd").VERSION: return failure("No completed biography.")
	var edition := {"sheet_layer":sheet.layer,"title":"","author":"","sections":[{"anchor":"history","text":identity.biography}]}
	return _open(shell,sheet,{},edition,{})

func notebook(shell: RefCounted) -> Dictionary:
	var w: RefCounted = _world.get_ref()
	if w == null or w._state.is_empty() or not shell.windows.top().is_empty() or shell.core.world != w or shell.core.busy(): return failure("Notebook unavailable.")
	var registry: RefCounted = shell.core.items.definitions
	var locale: String = shell.host.controller.providers.presentation.locale
	var notes := []
	for entry: Dictionary in w._state.knowledge.map_records:
		notes.append({"anchor":str(notes.size()),"text":entry.note})
	if notes.is_empty(): notes.append({"anchor":"empty","text":Data.message(registry,locale,"empty")})
	return _open(shell,null,{},{"title":Data.message(registry,locale,"notebook"),"author":"","sections":notes},{})

func _open(shell: RefCounted, owner: Object, target: Dictionary, edition: Dictionary, position: Dictionary) -> Dictionary:
	if is_instance_valid(_view) and not _view.is_queued_for_deletion(): return failure("Close the current book first.","busy")
	var view := preload("res://scripts/ui/reading_view.gd").new()
	_view = view
	shell.host.add_child(view)
	var opened := view.open(shell,owner,target,edition,position)
	if not opened.ok: view.retire()
	return opened

func remember(view: Control, index: int) -> bool:
	if not is_instance_valid(_view) or view != _view or not view.current() or not view.edition.has("work"): return false
	if index < 0 or index >= view.pages.size() or absi(index-view.page) != 1: return false
	_set_passage(_world.get_ref()._state.knowledge,view.edition,view.pages[index])
	return true

static func _set_passage(knowledge: Dictionary, ed: Dictionary, page: Dictionary) -> void:
	# Use a String key on first write. Dot assignment creates a StringName
	# and must not leak a runtime-only key into native WORLD state.
	if not knowledge.has("bookmarks"): knowledge["bookmarks"] = {}
	knowledge.bookmarks[ed.work.record] = {"work":ed.work.duplicate(true),"edition":ed.edition,"anchor":page.anchor,"line":page.line}

func back() -> void:
	if is_instance_valid(_view): _view.close()

func route(event: InputEvent) -> bool:
	return is_instance_valid(_view) and not _view.is_queued_for_deletion() and _view.route(event)

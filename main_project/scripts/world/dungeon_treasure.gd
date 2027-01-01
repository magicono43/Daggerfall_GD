extends RefCounted
## WORLD current visit/source links. No contents or completed generation histories.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
var _world: WeakRef
var records := {}
var _work := {} # One admitted source, released after complete ITEM publication.
var _entry := {} # Exact fresh-entry authority, never a caller's generation string.
func _init(world: RefCounted) -> void: _world = weakref(world)
func core() -> RefCounted: return _world.get_ref()._core.get_ref()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"dungeon_treasure_unavailable","reason":reason}
func context(id: String, profile: String, generating := false) -> Dictionary:
	var c: RefCounted = core()
	var value := {"id":id,"custody":id,"pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]},"money":c.items.money.custody_binding(c.items.definitions),"loot":[profile]}
	if generating:
		var required: Dictionary = c.items.loot.required_templates(profile,_world.get_ref()._scope)
		if not required.ok: return {}
		value.pool = required.pool
		value.money.operations.append("loot")
	return value
func context_valid(value: Dictionary) -> bool:
	return value.get("loot") is Array and value.loot.size() == 1 and value == context(value.get("id",""),value.loot[0]) and value.get("id","").begins_with("treasure-")
func context_current(value: Dictionary) -> bool:
	var r: Dictionary = records.get(value.get("id"),{})
	if not r.is_empty(): return r.status == "assigned" and value == context(r.id,r.profile)
	return not _work.is_empty() and value == context(_work.record.id,_work.record.profile,true)
func contexts() -> Array:
	var result := []
	for r: Dictionary in records.values():
		if r.status == "assigned": result.append(context(r.id,r.profile))
	return result
func request_current(request: Dictionary) -> bool:
	if preload("res://scripts/data/loot.gd").fields(request,["session","context"]): return true # Detached owner queries confer no mint operation.
	if request.has("source") or request.has("generation"):
		var exact := request.duplicate(true)
		if exact.get("action") == "loot-assignment": exact.erase("action")
		return not _work.is_empty() and exact == _work.get("request",{}) and core().visit_entry_current(core().provider,_entry)
	# No post-assignment mint, constructor or bare generation requests.
	if request.has("profile") or not request.has("action"):
		# Validate only the request shape here. money_intake independently checks
		# the exact retained coin selection; calling it from context would recurse.
		return not _work.is_empty() and core().visit_entry_current(core().provider,_entry) and preload("res://scripts/data/loot.gd").fields(request,["session","context","request","profile","quantity"]) and request.session == _work.request.get("session") and request.context == _work.record.id and request.request == _work.request.get("request") and N.integer(request.quantity,1,2147483647)
	return request.get("action") != "create" or (not _work.is_empty() and request.get("context") == _work.record.id and core().visit_entry_current(core().provider,_entry))
func preflight(geometry: Dictionary) -> Dictionary:
	var sources: Dictionary = core().placement.assembly.treasure_sources(geometry)
	if not sources.ok: return sources
	var seen := {}
	for source: Dictionary in sources.sources.values():
		var s: Dictionary = source.declaration
		var required: Dictionary = core().items.loot.required_templates(s.profile)
		if not required.ok: return required
		var variants: Dictionary = core().items.definitions.query("av.world-presentation","catalog",s.appearances)
		if not variants.ok or variants.record.value.kind != "dropped-loot": return fail("Required source appearance set unavailable.")
		for appearance_id: String in variants.record.value.variants:
			if seen.has(appearance_id): continue
			var visual: Dictionary = _world.get_ref().piles.presentation_ready(appearance_id)
			if not visual.ok: return visual
			seen[appearance_id] = true
	return {"ok":true}
func initialize(owner: Object, ticket: Dictionary) -> Dictionary:
	var c: RefCounted = core()
	var w: RefCounted = _world.get_ref()
	if not c.visit_entry_current(owner,ticket) or ticket.scope != w._scope: return fail("Exact authorized new visit required.")
	if not _entry.is_empty() and _entry != ticket: return fail("Another visit cannot replace source work.")
	_entry = ticket.duplicate(true)
	var read: Dictionary = c.placement.assembly.treasure_sources(w._ticket)
	if not read.ok: return read
	for source: Dictionary in read.sources.values():
		if records.has(source.id): continue
		var s: Dictionary = source.declaration
		if _work.is_empty():
			var prepared: Dictionary = c.placement.prepare_dungeon_treasure(w,ticket.scope,w._ticket,source)
			if not prepared.ok:
				if s.required: return prepared
				records[source.id] = {"id":source.id,"identity":source.identity.duplicate(true),"definition":source.definition,"layout":w._state.layout,"visit":w._state.visit.id,"status":"absent"}
				continue
			var variants: Dictionary = c.items.definitions.query("av.world-presentation","catalog",s.appearances)
			if not variants.ok or variants.record.value.kind != "dropped-loot": return fail("Required appearance set unavailable.")
			# Separate cosmetic entropy. Choose once before ITEM draws and retain it.
			var appearance: String = w.visit.reserved_appearance(source.id)
			if appearance.is_empty():
				var entropy: PackedByteArray = OS.get_entropy(4)
				if entropy.size() != 4: return fail("Cosmetic entropy unavailable.")
				appearance = variants.record.value.variants[int(entropy.decode_u32(0))%variants.record.value.variants.size()]
			elif appearance not in variants.record.value.variants: return fail("Reserved treasure appearance unavailable.")
			var visual: Dictionary = w.piles.presentation_ready(appearance)
			if not visual.ok: return visual
			var level: int = int(s.level)
			if s.level_mode == "player":
				var actor: Dictionary = c.actors.enemy_generation_context(ticket.scope,c.player_actor)
				if not actor.ok: return actor
				level = int(actor.level)
			var support: Dictionary = prepared.support.duplicate(true); support.erase("ticket")
			var record := {"id":source.id,"identity":source.identity.duplicate(true),"definition":source.definition,"layout":w._state.layout,"visit":w._state.visit.id,"status":"assigned","profile":s.profile,"level_mode":s.level_mode,"level":level,"body":s.body,"appearance":appearance,"placement":prepared.position.duplicate(),"support":support,"container":{}}
			_work = {"record":record,"request":{}}
			var bound: Dictionary = c.items.bind_dungeon_treasure(w,ticket.scope,context(record.id,record.profile,true))
			if not bound.ok: return bound
		var r: Dictionary = _work.record
		if r.id != source.id: return fail("Source preparation order changed.")
		if r.container.is_empty():
			var create := {"session":ticket.scope,"context":r.id,"request":"treasure-container","action":"create","name":"ground"}
			var made: Dictionary = c.items.collections.execute(w,create)
			if not made.ok: return made
			r.container = made.collection.id.duplicate(true)
			var released: Dictionary = c.items.collections.release_delivery(w,create)
			if not released.ok: return released
		_work.request = {"session":ticket.scope,"context":r.id,"request":"treasure-assignment","source":r.id,"generation":"visit-"+Hash.digest(r.visit),"profile":r.profile,"level_mode":r.level_mode,"level":r.level,"body":r.body,"destination":r.container.duplicate(true)}
		var assigned: Dictionary = c.items.loot.assign(w,_work.request)
		if not assigned.ok: return assigned
		var settled: Dictionary = c.items.settle_dungeon_treasure(w,ticket.scope,context(r.id,r.profile))
		if not settled.ok: return settled
		records[r.id] = r.duplicate(true)
		_work.clear()
	_entry.clear()
	return {"ok":true}
func loot_complete(event: Dictionary) -> Dictionary:
	if _work.is_empty() or not core().visit_entry_current(core().provider,_entry): return fail("Source delivery is obsolete.")
	var r: Dictionary = _work.request
	for field in ["session","context","request","source","generation"]:
		if event.get(field) != r.get(field): return fail("Source delivery identity differs.")
	return {"ok":true}
func target_current(t: Dictionary) -> bool:
	var r: Dictionary = records.get(t.get("id"),{})
	if r.get("layout") != _world.get_ref()._state.get("layout") or t.get("ticket",{}).is_empty(): return false
	return r.get("status") == "assigned" and visible(r.id) and t.get("category") == "ordinary" and t.get("container") == r.container and t.get("context") == r.id and t.get("position") == r.placement and t.get("ticket") == _world.get_ref().native_layout_ticket(r.layout)
func visible(id: String) -> bool:
	var r: Dictionary = records.get(id,{})
	if r.get("status") != "assigned" or r.layout != _world.get_ref()._state.get("layout"): return false
	# Keep the active remote intact through its last transfer and possible
	# deposit. Closing it removes an empty target, just like a player drop.
	if core().interactions._lease.get("target",{}).get("id") == id: return true
	var contents: Dictionary = core().items.collections.contents_summary(_world.get_ref()._scope,r.container)
	return contents.ok and contents.owner == id and contents.context == id and contents.count > 0
func appearance(r: Dictionary) -> String: return r.appearance
func snapshot() -> Dictionary: return records.duplicate(true)
func validate(value: Variant, world: Dictionary) -> Dictionary:
	return _validate(value,world,Callable())

func _validate(value: Variant, world: Dictionary, read_block: Callable) -> Dictionary:
	if not value is Dictionary or value.size() > 1024: return fail("Current dungeon source map required.")
	var c: RefCounted = core()
	var a: Node = c.placement.assembly
	var layout: String = world.get("traversal",{}).get("dungeon",world.get("layout",""))
	var input: Dictionary = a.layouts.location_inputs(a.registry,layout)
	if not input.ok: return input
	var expected := {}
	var blocks := {}
	var source_records := {}
	for s: Dictionary in input.data.get("treasure",[]):
		if not s.enabled: continue
		# Source interpretation is knowable before destructive native replacement.
		# Decode each required block once; never build geometry or a catalog graph.
		if not blocks.has(s.guard.block):
			var block: Dictionary
			if read_block.is_valid() and read_block.get_object() == a.layouts:
				block = read_block.call(a.registry,s.guard.block)
			else:
				block = a.layouts.decode_block(a.registry,s.guard.block)
			if not block.ok: return block
			blocks[s.guard.block] = block
			var index := {}
			for record: Dictionary in block.definition.records: index[record.id] = record
			source_records[s.guard.block] = index
		if not preload("res://scripts/loc/dungeon_treasure.gd").guard_matches(s,source_records[s.guard.block].get(s.record,{}),blocks[s.guard.block]): return fail("Required saved source role/pose/payload is incompatible before replacement.")
		var identity := {"layout":input.identity.duplicate(true),"placement":s.placement,"record":s.record,"role":s.role}
		var id := "treasure-"+Hash.digest(identity)
		expected[id] = true
		var r: Variant = value.get(id)
		if not r is Dictionary or r.get("id") != id or r.get("identity") != identity or r.get("definition") != Hash.digest(s) or r.get("layout") != layout or r.get("visit") != world.visit.id or r.get("status") not in ["assigned","absent"]: return fail("Saved source/visit/definition is missing or incompatible.")
		if r.status == "absent":
			if s.required or r.size() != 6: return fail("Required treasure cannot be absent.")
			continue
		if r.size() != 14 or r.get("profile") != s.profile or r.get("level_mode") != s.level_mode or r.get("body") != s.body or not N.integer(r.get("level"),1,1000) or (s.level_mode != "player" and r.level != s.level): return fail("Saved generation context differs.")
		var variants: Dictionary = c.items.definitions.query("av.world-presentation","catalog",s.appearances)
		if not variants.ok or variants.record.value.kind != "dropped-loot" or r.get("appearance") not in variants.record.value.variants: return fail("Saved appearance is incompatible.")
		var visual: Dictionary = _world.get_ref().piles.presentation_ready(r.appearance)
		if not visual.ok: return visual
		if not r.get("container") is Dictionary or r.container.get("category") != "container" or not IDs.valid(r.container.get("number")) or not r.get("placement") is Array or r.placement.size() != 3 or not r.placement.all(func(v): return (v is int or v is float) and is_finite(float(v)) and absf(v) < 1000000) or not r.get("support") is Dictionary or not r.support.get("ok",false): return fail("Saved physical/container source facts required.")
	if value.size() != expected.size(): return fail("Orphan dungeon treasure source.")
	return {"ok":true}
func validate_links(world: Dictionary, item: Dictionary) -> Dictionary:
	const Item = preload("res://scripts/item/native_state.gd")
	if world.has("dormant"):
		var disposition: Dictionary = _world.get_ref().visit.validate_custody(world,item)
		if not disposition.ok: return disposition
	var claims := {}
	var facts := {}
	var containers := Item.link_containers(item) if not world.get("treasure",{}).is_empty() else {}
	for r: Dictionary in world.get("treasure",{}).values():
		if r.status == "absent": continue
		var key: String = r.id+":"+r.id
		if item.get("contexts",{}).get(key) != context(r.id,r.profile) or item.get("native",{}).get("requesters",{}).get(key) != "world": return fail("Actual settled WORLD source requester required.")
		var assignment: String = key+":"+r.id+":visit-"+Hash.digest(r.visit)
		var fact: Dictionary = item.get("loot",{}).get(assignment,{})
		if fact.get("destination") != r.container or fact.get("profile") != r.profile: return fail("Original ITEM assignment including empty sources required.")
		facts[assignment] = true
		if not Item.owns_container(containers,r.container,r.id) or claims.has(r.container.number): return fail("Missing or conflicting source collection.")
		claims[r.container.number] = true
	for key: String in item.get("loot",{}):
		var f: Dictionary = item.loot[key]
		var context_id: String = f.context
		if item.get("native",{}).get("requesters",{}).get(context_id+":"+context_id) == "world" and not facts.has(key): return fail("Orphan or completed-history dungeon assignment is unsupported.")
	return {"ok":true}
func retire() -> void: records.clear(); _work.clear(); _entry.clear()

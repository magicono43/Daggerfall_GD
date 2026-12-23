extends RefCounted
## QUEST-020. The 64 classic package booleans default to false. This
## narrow writer only sets a declared flag, never starts a quest or writes
## task-private state. A committed true value belongs to the character.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const VERSION := "classic-dungeon-flags-v1"
const RECORD := "base/dungeon-flags"
var _core: WeakRef
var _scope := ""
var _values := {}
var _link := {}

func _init(core: RefCounted) -> void: _core = weakref(core)

static func key(index: int) -> String:
	return "packs/classic#global-%02d"%index if index >= 0 and index < 64 else ""

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_dungeon_flag","reason":reason}

func read(scope: String, index: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var id := key(index)
	if id.is_empty() or scope.is_empty() or scope != c.snapshot().session or not c.snapshot().ready:
		return fail("Current session and classic story flag required.")
	return {"ok":true,"id":id,"value":_values.has(id)}

func set_from_action(owner: Node, op: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not is_instance_valid(owner) or owner != c.placement.assembly.mechanism_owner() or not owner.script_current(op) or op.kind not in [12,30,31]:
		return fail("Current declared dungeon action required.")
	var checked := read(owner.scope(),op.get("flag",-1))
	if not checked.ok: return checked
	if _scope not in ["",owner.scope()]: return fail("Stale story flag owner.")
	_scope = owner.scope()
	_values[checked.id] = true
	return {"ok":true,"kind":"handled","reason":""}

func retire(scope: String) -> void:
	if scope != _scope: return
	_values.clear()
	_link.clear()
	_scope = ""

func populated() -> bool: return not _values.is_empty()
func save_revision(_session: String) -> String: return Hash.digest(_values)

func save_capture(request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c._save_capture or request.get("session") != _scope or _scope != c.snapshot().session or not populated():
		return fail("Current story flags and capture fence required.")
	var names := _values.keys()
	names.sort()
	return {"ok":true,"payload":{"schema":VERSION,"actor":c.player_actor,"character":request.identity.character,"flags":names}}

func save_validate(p: Dictionary) -> Dictionary:
	if p.size() != 4 or p.get("schema") != VERSION or not IDs.valid_id(p.get("actor")) or not Bundle.IDs.valid(p.get("character")) or not p.get("flags") is Array or p.flags.is_empty() or p.flags.size() > 64:
		return fail("Expected the character's current classic story flags.")
	var previous := ""
	for id: Variant in p.flags:
		if not id is String or id <= previous or id != key(int(id.right(2))): return fail("Invalid or repeated story flag.")
		previous = id
	return {"ok":true}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	if payloads.get(RECORD,{}).get("actor") != payloads.get("base/character",{}).get("player"):
		return fail("Story flag actor changed.")
	return {"ok":true}

func save_restore_dependencies(p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[{"participant":"base/character","scope":"character","kind":"actor","id":p.actor}],"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Stale story flag restore.")
	if packet.phase == "hydrate":
		if not _scope.is_empty() or not save_validate(packet.payload).ok: return fail("Clean compatible story flag owner required.")
		_scope = packet.ticket.scope
		for id: String in packet.payload.flags: _values[id] = true
		_link = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link" and _link == packet.ticket:
		_link.clear()
		return {"ok":true,"request":packet,"linked":true}
	return fail("Unknown story flag restore phase.")

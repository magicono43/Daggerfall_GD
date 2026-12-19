extends RefCounted
## MAGIC owns current knowledge, manual order and scoped selection validation.
## No cost, readiness, effect, condition or casting capability is advertised.
const Data = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Icons = preload("res://scripts/data/spell_icons.gd")
var _core: WeakRef
var definitions: RefCounted
var persistence: RefCounted
var _scope := ""
var _actors := {}
var _serial := "0" # Branch-local nonreused learned-entry counter.
var _handoff := {} # Only while a synchronous consumer is processing this intent.
var _sequence := 0 # Current scope cursor, not a dedup history.
var _consumer: WeakRef
var _quote: WeakRef
func _init(core: RefCounted) -> void:
	_core = weakref(core)
	persistence = preload("res://scripts/magic/native_persistence.gd").new(self)
func fail(kind: String, reason: String) -> Dictionary: return Data.fail(kind,reason)
func retire(scope: String) -> void:
	if scope != _scope: return
	_scope = ""; _actors.clear(); _by_spell.clear(); _serial = "0"; _sequence = 0; _handoff.clear(); _consumer = null; _quote = null
	persistence.retire()
func _current(scope: String, actor: String) -> bool:
	var c: RefCounted = _core.get_ref()
	return definitions != null and scope == c.snapshot().session and not scope.is_empty() and c.snapshot().ready and not c.busy() and c.gates.safe and not c._save_capture and c.actors.vital_projection(scope,actor).ok
func _state(actor: String) -> Dictionary:
	return _actors.get(actor,{"revision":1,"entries":{},"order":[]})
func initialized(scope: String, actor: String) -> bool: return _scope == scope and _actors.has(actor)
func _start(scope: String) -> void:
	if _scope.is_empty(): _scope = scope
func definition(id: String) -> Dictionary:
	return definitions.point_query(Data.DOMAIN,{"op":"spell","id":id}) if definitions != null else fail("unavailable","Magic content is unavailable.")
func access(scope: String, actor: String) -> Dictionary:
	if not _current(scope,actor): return fail("stale_magic","A current actor/session is required.")
	var p: Dictionary = definitions.point_query(Data.DOMAIN,{"op":"policy"})
	if not p.ok: return p
	if not p.value.require_spellbook: return {"ok":true,"allowed":true,"reason":"","policy":"disabled"}
	return _core.get_ref().items.spellbook_access(scope,actor,p.value.book_templates)

## ITEM supplies the exact validated physical source. Possessing a different
## eligible book must not qualify the selected template by substitution.
func physical_book_access(scope: String, actor: String, template: String) -> Dictionary:
	if not _current(scope,actor): return fail("stale_magic","A current actor/session is required.")
	var policy: Dictionary = definitions.point_query(Data.DOMAIN,{"op":"policy"})
	if not policy.ok: return policy
	if policy.value.require_spellbook and template not in policy.value.book_templates:
		return fail("ineligible_spellbook","This spellbook does not meet the current spellbook requirement.")
	return {"ok":true}

## Only the actual entry owner may initialize authored grants. Normal UI never
## receives this authority. The disposable review provider uses the same seam.
func initialize(owner: Object, ticket: Dictionary, actor: String, grants: Array) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.fresh_entry_current(owner,ticket) or not c.actors.vital_projection(ticket.scope,actor).ok or not _handoff.is_empty() or _actors.has(actor): return fail("unauthorized_grant","Current fresh entry and clean knowledge required.")
	return _initialize(ticket.scope,actor,grants)
## Bounded NPC coordinator hook; no AI selection or guessed classic grants.
func initialize_npc(owner: Object, scope: String, actor: String, grants: Array) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var authorized: bool = owner == c.provider or (owner == c.enemy_spells and owner.authorized(actor,"grant"))
	if not authorized or not _current(scope,actor) or actor == c.player_actor or not c.enemies.sensory_actor(scope,actor).ok or not _handoff.is_empty() or _actors.has(actor): return fail("unauthorized_grant","Current NPC coordinator and actual resident actor required.")
	return _initialize(scope,actor,grants)
## Actual coordinator revocation/retirement, including protected NPC grants.
## Independently paid delivery keeps its own captured source/power facts.
func release_npc(owner: Object, scope: String, actor: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var removed: bool = owner == c.enemies and not c.enemies.sensory_actor(scope,actor).ok
	var authorized: bool = removed or owner == c.provider or (owner == c.enemy_spells and owner.authorized(actor,"retire"))
	if not authorized or scope != _scope or scope != c.snapshot().session or actor == c.player_actor or not _handoff.is_empty(): return fail("unauthorized_grant","Current NPC coordinator scope required.")
	c.casting.retire_caster(scope,actor); _actors.erase(actor); _by_spell.erase(actor)
	if removed: c.casting.npc_removed(owner,scope,actor)
	return {"ok":true}
## Current actor-book lookup, rebuilt only when that knowledge revision changes.
var _by_spell := {}
func npc_selection(scope: String, actor: String, spell: String) -> Dictionary:
	if not _current(scope,actor) or actor == _core.get_ref().player_actor: return fail("stale_npc_selection","Current NPC knowledge required.")
	return capture(scope,actor,_entry_id(actor,spell))

static func npc_category(mode: String) -> String:
	return "self" if mode == "self" else "ranged" if mode in ["projectile","area-range"] else "close"

## One derived index per current book. _book_index replaces it on revision,
## release_npc and retire drop it. No settings, costs, poses or decisions
## survive here. Only the qualified stock reader uses this projection.
func npc_groups(scope: String, actor: String, spells: Array) -> Dictionary:
	if not _current(scope,actor) or actor == _core.get_ref().player_actor or not initialized(scope,actor):
		return fail("stale_npc_selection","Current NPC knowledge required.")
	var index := _book_index(actor)
	var layout: Dictionary = index.get("layout",{})
	var ticket: int = definitions.content_ticket()
	var rebuild: bool = layout.is_empty() or layout.ticket != ticket or layout.assignment != spells
	if rebuild:
		var ids := spells.duplicate()
		ids.sort()
		var groups := {}
		var fingerprints := {}
		var touch_only := true
		for spell: String in ids:
			var entry: Dictionary = _actors[actor].entries.get(index.entries.get(spell,""),{})
			if entry.is_empty(): return fail("missing_entry","The selected learned entry no longer exists.")
			var category := npc_category(entry.settings.target)
			if category == "close" and entry.settings.target != "touch": touch_only = false
			if not groups.has(category): groups[category] = []
			groups[category].append(spell)
			fingerprints[spell] = entry.fingerprint
		layout = {"ticket":ticket,"assignment":spells.duplicate(),"groups":groups,"fingerprints":fingerprints,"touch_only":touch_only}
	var checked: Dictionary = definitions.point_query(Data.DOMAIN,{"op":"check-book","fingerprints":layout.fingerprints})
	if not checked.ok: return checked
	if rebuild: index.layout = layout
	return {"ok":true,"groups":layout.groups.duplicate(true),"rebuilt":rebuild,"touch_only":layout.touch_only}

## Synchronous stock tactical read. The published summary checks the same live
## providers and fingerprint as definition(). Settings come from this book,
## never a second full definition copy. All intents are detached as in capture.
func npc_selections(scope: String, actor: String, spells: Array) -> Dictionary:
	if not _current(scope,actor) or actor == _core.get_ref().player_actor: return fail("stale_npc_selection","Current NPC knowledge required.")
	var selections := []
	for spell: String in spells:
		var read := _capture(scope,actor,_entry_id(actor,spell),true)
		if not read.ok: return read
		selections.append(read.intent)
	return {"ok":true,"selections":selections}

func prepared_npc_queries() -> bool:
	return (get_script().resource_path == "res://scripts/magic/spellbook.gd"
		and definitions != null and definitions.get_script() == preload("res://scripts/data/definition_registry.gd")
		and definitions.uses_point_adapter(Data.DOMAIN,Data))

func _book_index(actor: String) -> Dictionary:
	var s := _state(actor)
	if _by_spell.get(actor,{}).get("revision",-1) != s.revision:
		var entries := {}
		for id: String in s.order: entries[s.entries[id].spell] = id
		_by_spell[actor] = {"revision":s.revision,"entries":entries}
	return _by_spell[actor]

func _entry_id(actor: String, spell: String) -> String:
	return _book_index(actor).entries.get(spell,"")

func book_revision(actor: String) -> int:
	return _actors[actor].revision if _actors.has(actor) else 1

func personal_icon(actor: String, spell: String) -> Variant:
	var e: Dictionary = _state(actor).entries.get(_entry_id(actor,spell),{})
	return Icons.canonical(e.icon) if e.has("icon") else null
func _initialize(scope: String, actor: String, grants: Array) -> Dictionary:
	var entries := {}; var order := []; var serial := _serial
	var known := {}
	for grant in grants:
		if not Data.keys(grant,["spell","source","protected"]) or not Data.IDs.valid_id(grant.spell) or not Data.IDs.valid_id(grant.source) or not grant.protected is bool: return fail("invalid_grant","Explicit learned source/protection required.")
		if known.has(grant.spell): return fail("already_known","Duplicate stable spell grant.")
		var read := definition(grant.spell)
		if not read.ok: return read
		serial = IDs.successor(serial)
		if serial.is_empty(): return fail("sequence_exhausted","Learned entry identity exhausted.")
		var id := "learned-"+serial
		entries[id] = {"id":id,"spell":grant.spell,"variant":read.spell.variant,"settings":read.spell.duplicate(true),"fingerprint":read.fingerprint,"source":{"kind":"learned","grant":grant.source,"protected":grant.protected},"revision":1}
		order.append(id); known[grant.spell] = true
	_start(scope); _serial = serial; _actors[actor] = {"revision":1,"entries":entries,"order":order}
	return {"ok":true,"count":entries.size()}
func browse(scope: String, actor: String) -> Dictionary:
	if not _current(scope,actor): return fail("stale_magic","A current actor/session is required.")
	var p: Dictionary = definitions.point_query(Data.DOMAIN,{"op":"policy"})
	if not p.ok: return p
	_start(scope)
	var s := _state(actor); var rows := []
	for id: String in s.order:
		var entry: Dictionary = s.entries[id]
		var read: Dictionary = definitions.point_query(Data.DOMAIN,{"op":"summary","id":entry.spell})
		if not read.ok: return read # Required knowledge is a recovery failure, never a grey reduced spell.
		if read.fingerprint != entry.fingerprint: return fail("incompatible_spell","Required learned settings changed; content recovery is required.")
		rows.append({"id":id,"spell":entry.spell,"name":read.name,"variant":entry.variant,"source":entry.source.duplicate(true),"revision":entry.revision,"controlled":read.controlled,"icon":Icons.canonical(entry.get("icon",entry.settings.icon))})
	return {"ok":true,"session":scope,"actor":actor,"content":definitions.content_ticket(),"revision":s.revision,"entries":rows,"access":access(scope,actor)}
func revision(scope: String, actor: String) -> Dictionary:
	if not _current(scope,actor): return fail("stale_magic","Current actor/session required.")
	return {"ok":true,"revision":_state(actor).revision,"content":definitions.content_ticket(),"access":access(scope,actor)}
func capture(scope: String, actor: String, entry: String) -> Dictionary:
	if not _current(scope,actor): return fail("stale_magic","A current actor/session is required.")
	return _capture(scope,actor,entry,actor != _core.get_ref().player_actor and prepared_npc_queries())
func _capture(scope: String, actor: String, entry: String, summary: bool) -> Dictionary:
	var e: Dictionary = _state(actor).entries.get(entry,{})
	if e.is_empty(): return fail("missing_entry","The selected learned entry no longer exists.")
	var read: Dictionary = definitions.point_query(Data.DOMAIN,{"op":"summary","id":e.spell}) if summary else definition(e.spell)
	if not read.ok: return read
	if read.fingerprint != e.fingerprint: return fail("incompatible_spell","Required learned definition/settings changed.")
	return {"ok":true,"intent":_intent(scope,actor,entry,e,true)}

## Only compare this view inside MAGIC. Every selection handed out is detached.
func _intent(scope: String, actor: String, entry: String, e: Dictionary, detach: bool) -> Dictionary:
	return {"schema":"magic-selection-v1","session":scope,"actor":actor,"entry":entry,"spell":e.spell,
		"variant":e.variant,"source":e.source.duplicate(true) if detach else e.source,
		"settings":e.settings.duplicate(true) if detach else e.settings,"entry_revision":e.revision,
		"content":definitions.content_ticket(),"fingerprint":e.fingerprint}

## An individual prospect in an already qualified synchronous npc_selections
## batch. Compare all fields, including modded settings, without re-copying the
## learned record. A content ticket alone cannot prove a provider is still live.
func validate_npc_prospect(intent: Dictionary) -> Dictionary:
	var actor: String = str(intent.get("actor",""))
	var entry: String = str(intent.get("entry",""))
	var e: Dictionary = _actors.get(actor,{}).get("entries",{}).get(entry,{})
	if e.is_empty() or not _current(_scope,actor) or intent != _intent(_scope,actor,entry,e,false):
		return validate(intent)
	return definitions.point_query(Data.DOMAIN,{"op":"check-book","fingerprints":{e.spell:e.fingerprint}})


func validate(intent: Dictionary) -> Dictionary:
	var read := capture(str(intent.get("session","")),str(intent.get("actor","")),str(intent.get("entry","")))
	return read if not read.ok else {"ok":true} if intent == read.intent else fail("stale_selection","The selected source/settings/content changed. Select again.")
func current_quote(intent: Dictionary) -> Dictionary:
	var checked := validate(intent)
	if not checked.ok: return checked
	var source: RefCounted = _quote.get_ref() if _quote != null and _quote.get_ref() != null else _core.get_ref().casting
	var result: Variant = source.selection_quote(intent.duplicate(true))
	if not validate(intent).ok or not result is Dictionary or result.get("ok") != true or not Data.N.integer(result.get("cost"),0,2147483647): return fail("quote_unavailable","No qualified current quote.")
	return result.duplicate(true)
func bind_selection_consumers(owner: Object, scope: String, ready: RefCounted, quote: RefCounted = null) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if owner != c.provider or scope != c.snapshot().session or not _handoff.is_empty() or (ready != null and not ready.has_method("selection_intent")) or (quote != null and not quote.has_method("selection_quote")): return fail("unauthorized_consumer","Current entry owner must bind qualified selection consumers.")
	_start(scope); _consumer = weakref(ready) if ready != null else null; _quote = weakref(quote) if quote != null else null
	return {"ok":true}
func submit(intent: Dictionary) -> Dictionary:
	if not _handoff.is_empty(): return fail("busy","A selection handoff is active.")
	var checked := validate(intent)
	if not checked.ok: return checked
	var gate := access(intent.session,intent.actor)
	if not gate.get("allowed",false): return fail("source_blocked",gate.get("reason","Spellbook source access is unavailable."))
	_sequence += 1
	_handoff = intent.duplicate(true); _handoff.sequence = _sequence
	var result := fail("readiness_unavailable","Spell selection captured. Readiness is unavailable (MAGIC-003); no spell was readied or cast.")
	if _consumer != null and _consumer.get_ref() != null:
		var delivered: Variant = _consumer.get_ref().selection_intent(_handoff.duplicate(true))
		# Increment 1 can qualify captured intent, never a ready gameplay flag.
		if delivered is Dictionary and delivered.get("captured") == true: result = result.merged({"captured":true,"controlled":true})
	else: result = _core.get_ref().casting.selection_intent(_handoff.duplicate(true))
	var current := validate(intent)
	_handoff.clear()
	return result if current.ok else current
func move(intent: Dictionary, direction: int) -> Dictionary:
	var checked := validate(intent)
	if not checked.ok: return checked
	if not _handoff.is_empty() or direction not in [-1,1]: return fail("busy","Invalid organization request.")
	var s := _state(intent.actor); var index: int = s.order.find(intent.entry); var next := index+direction
	if next < 0 or next >= s.order.size(): return {"ok":true,"changed":false}
	var other: String = s.order[next]; s.order[next] = intent.entry; s.order[index] = other; s.revision += 1; _actors[intent.actor] = s
	return {"ok":true,"changed":true}
## Current per-entry appearance, not a mutation of the resolved spell/settings.
## The expected icon guards an open picker against another current edit. No
## gameplay entry revision, readiness, paid cast or definition fingerprint changes.
func set_icon(intent: Dictionary, expected: Variant, icon: Variant) -> Dictionary:
	var checked := validate(intent)
	if not checked.ok: return checked
	if not _handoff.is_empty(): return fail("busy","A selection handoff is active.")
	if not Icons.choice(expected,true) or (icon != null and not Icons.choice(icon)): return fail("invalid_spell_icon","A supported spell icon is required.")
	if icon is Dictionary:
		var known: Dictionary = definitions.point_query(Icons.DOMAIN,{"op":"icon","pack":icon.pack,"icon":icon.icon})
		if not known.ok: return known
	var s := _state(intent.actor); var e: Dictionary = s.entries[intent.entry]
	if not Icons.same(e.get("icon",e.settings.icon),expected): return fail("stale_spell_icon","The selected entry's icon changed. Open its picker again.")
	var before: Variant = Icons.canonical(e.get("icon",e.settings.icon))
	if icon == null or Icons.same(icon,e.settings.icon): e.erase("icon")
	else: e["icon"] = Icons.canonical(icon) # Detached JSON string keys, never StringName.
	var changed: bool = not Icons.same(before,e.get("icon",e.settings.icon))
	if changed: s.revision += 1; _actors[intent.actor] = s
	return {"ok":true,"changed":changed}
func forget(intent: Dictionary, confirmed: bool) -> Dictionary:
	var checked := validate(intent)
	if not checked.ok: return checked
	if not confirmed or not _handoff.is_empty(): return fail("confirmation_required","Confirm the exact selected learned entry.")
	var s := _state(intent.actor); var e: Dictionary = s.entries[intent.entry]
	if e.source.kind != "learned" or e.source.protected: return fail("protected_entry","This source cannot be forgotten as ordinary learned knowledge.")
	_core.get_ref().casting.invalidate(intent)
	s.entries.erase(intent.entry); s.order.erase(intent.entry); s.revision += 1; _actors[intent.actor] = s
	return {"ok":true}

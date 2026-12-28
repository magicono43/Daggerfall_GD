extends RefCounted
## Settled learned knowledge only. No UI draft, input, quote or completed intent.
const VERSION := "magic-knowledge-native-v3"
const Data = preload("res://scripts/magic/definitions.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
var _owner: WeakRef
var _published := {}
var faults := {} # Isolated verification-only technical failure; never DATA/SAVE.
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func retire() -> void: _published.clear()
func fail(reason: String) -> Dictionary: return Data.fail("invalid_magic_knowledge",reason)
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return Hash.digest({"actors":a._actors,"serial":a._serial,"handoff":a._handoff,"casting":a._core.get_ref().casting.native_state(),"active_effects":a._core.get_ref().timed_effects.has_effects()})
func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if c.casting.dungeon_pending(): return fail("Wait for the dungeon spell to resolve.")
	if not c._save_capture or request.get("session") != c.snapshot().session or not a._handoff.is_empty() or not a._learning.is_empty() or not c.casting._work.is_empty() or not c.casting._step.is_empty() or not c.casting._immediate.is_empty() or not c.casting._admission_offsets.is_empty() or not c.health_effects.capture_ready(): return fail("Wait for the spell or effect to finish resolving, then save again.")
	var actors: Dictionary = a._actors.duplicate(true)
	if not actors.has(c.player_actor): actors[c.player_actor] = a._state(c.player_actor).duplicate(true)
	var payload := {"schema":VERSION,"serial":a._serial,"actors":actors,"casting":c.casting.native_state(),"active_effects":c.timed_effects.has_effects()}
	var checked := save_validate(payload)
	return {"ok":true,"payload":payload} if checked.ok else checked
func save_validate(p: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	if not Plain.plain(p) or not Data.keys(p,["schema","serial","actors","casting"]+(["active_effects"] if p.has("active_effects") else [])) or (p.has("active_effects") and not p.active_effects is bool) or p.schema != VERSION or not IDs.valid(p.serial,true) or not p.actors is Dictionary or p.actors.is_empty(): return fail("Required current knowledge schema/state missing. Older generations need a separately supported migration.")
	var claimed := {}
	for actor in p.actors:
		if not Data.IDs.valid_id(actor): return fail("Invalid learned actor identity.")
		var s: Variant = p.actors[actor]
		if not Data.keys(s,["revision","entries","order"]) or not Data.N.integer(s.revision,1,9007199254740991) or not s.entries is Dictionary or not Data.ids(s.order) or s.entries.size() != s.order.size(): return fail("Complete knowledge/manual order required.")
		var known := {}
		for id in s.order:
			var e: Variant = s.entries.get(id)
			var number: String = id.trim_prefix("learned-")
			if not id.begins_with("learned-") or not IDs.valid(number) or number.length() > p.serial.length() or (number.length() == p.serial.length() and number > p.serial) or claimed.has(id): return fail("Duplicate/out-of-range learned entry identity.")
			claimed[id] = true
			if not Data.keys(e,["id","spell","variant","settings","fingerprint","source","revision"]+(["icon"] if e is Dictionary and e.has("icon") else [])) or e.id != id or not Data.IDs.valid_id(e.spell) or not Data.N.integer(e.revision,1,9007199254740991) or (known.has(e.spell) and not a.copy_policy_enabled() and (not e.source is Dictionary or e.source.get("kind")!="condition")): return fail("Invalid/duplicate learned spell entry.")
			# Optional cosmetics may outlive an uninstalled pack. Keep their stable
			# identity and show unavailable art; never substitute another icon.
			if e.has("icon") and not preload("res://scripts/data/spell_icons.gd").choice(e.icon): return fail("Invalid learned spell appearance.")
			if not Data.keys(e.source,["kind","grant","protected"]) or e.source.kind not in ["learned","condition"] or not Data.IDs.valid_id(e.source.grant) or not e.source.protected is bool: return fail("Required learned source/protection missing.")
			if e.source.kind=="learned": known[e.spell] = true
			elif e.source.grant!=a.FORM_GRANT or not e.source.protected: return fail("Invalid condition grant.")
			var read: Dictionary = a.definition(e.spell)
			if not read.ok: return read
			if read.fingerprint != e.fingerprint or read.spell != e.settings or read.spell.variant != e.variant: return fail("Required spell/settings/provider compatibility changed; no implicit migration.")
	return a._core.get_ref().casting.validate_native(p.casting,p.actors)
func save_restore_dependencies(p: Dictionary) -> Dictionary:
	var refs := []; var identities := []
	for actor: String in p.actors:
		refs.append({"participant":"base/character","scope":"character","kind":"actor","id":actor})
		for id: String in p.actors[actor].entries: identities.append({"scope":"magic","kind":"learned","id":id})
	return {"ok":true,"identities":identities,"references":refs,"later":[]}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/magic",{})
	var items: RefCounted = _owner.get_ref()._core.get_ref().items
	if not items.enchantments.held.native_links(payloads): return fail("Equipped power does not match the original item and actor.")
	for ready: Dictionary in p.get("casting",{}).get("ready",{}).values():
		var selection: Dictionary = ready.selection
		if selection.source.get("kind") != "item": continue
		var now := int(payloads.get("base/time",{}).get("timestamp","-1"))
		if now<0: return fail("A readied item requires its saved clock.")
		var inventory: Dictionary = payloads.get("base/item",{}).get("native",{}).get("equipment",{}).get("actors",{}).get(selection.actor,{}).get("inventory",{})
		var found := false
		for record: Dictionary in payloads.get("base/item",{}).get("possessions",[]):
			if items.enchantments.selection_matches(selection,record,inventory,now):
				var plan: Dictionary = items.enchantments.use_plan(selection)
				if not plan.ok or selection.actor!=payloads["base/character"].player or not ready.template.is_empty(): return fail("Invalid selected item owner or group.")
				# The automatic handoff is consumed before windup, and can
				# also be suspended. A self group may then need fresh input.
				if ready.automatic and (p.casting.get("casts",{}).get(selection.actor,{}).get("phase")=="windup" or (plan.indices.size()>1 and plan.aimed)): return fail("Invalid automatic item handoff.")
				var i := int(selection.source.index)
				var member: Dictionary = items.enchantments.profile(selection.source.profile).powers[i]
				if not items.enchantments.Resources.available(record,member,i,now): return fail("The selected member has no available charge.")
				found = true
				break
		if not found: return fail("The readied item changed or left the inventory. Cancel the selection before saving.")
	var active: bool = not payloads.get("base/active-effects",{}).get("states",{}).is_empty() or not payloads.get("base/active-effects",{}).get("damage",{}).is_empty()
	if p.get("active_effects",false) != active: return fail("Required current active-effect participant is missing or inconsistent.")
	var chars: Dictionary = payloads.get("base/character",{}).get("records",{})
	if not p.get("actors",{}).has(payloads.get("base/character",{}).get("player","")): return fail("Required player knowledge missing.")
	for actor: String in p.get("actors",{}):
		if not chars.has(actor): return fail("Learned state references a missing CHAR actor.")
		# Preflight runs before a live player is bound. Only the saved player
		# may have copies, even when the locked policy enables them.
		var needed: Array = chars[actor].record.get("transformation",{}).get("abilities",{}).keys()
		for entry: Dictionary in p.actors[actor].entries.values():
			if entry.source.kind!="condition": continue
			if not entry.source.protected or entry.spell not in needed: return fail("Unknown or duplicate transformation ability.")
			needed.erase(entry.spell)
		if not needed.is_empty(): return fail("Missing transformation abilities.")
		if actor==payloads["base/character"].player: continue
		var known := {}
		for entry: Dictionary in p.actors[actor].entries.values():
			if known.has(entry.spell): return fail("Duplicate NPC spell.")
			known[entry.spell] = true
	for f: Dictionary in p.get("casting",{}).get("flights",{}).values():
		if f.flight.has("door") and (f.payload.caster != payloads["base/character"].player or not chars.has(f.payload.caster) or chars[f.payload.caster].record.current.health <= 0): return fail("Pending door settlement requires the same living player.")
	for actor: String in p.get("casting",{}).get("casts",{}):
		if not chars.has(actor): return fail("Paid recovery references a missing CHAR actor.")
	return {"ok":true}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact knowledge reconstruction required.")
	if packet.phase == "hydrate":
		if not a._actors.is_empty() or not a._handoff.is_empty(): return fail("Clean MAGIC owner required.")
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		a._scope = packet.ticket.scope; a._actors = packet.payload.actors.duplicate(true); a._serial = packet.payload.serial
		var restored: Dictionary = c.casting.restore_native(packet.ticket.scope,packet.payload.casting)
		if not restored.ok: return restored
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies(packet.payload).identities}
	if packet.phase == "link" and _published == packet.ticket:
		if faults.get("link",false): return fail("Controlled MAGIC link failure after actual hydration.")
		for actor: String in a._actors:
			if not c.actors.vital_projection(packet.ticket.scope,actor).ok: return fail("Restored learned actor missing.")
		_published.clear()
		return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported knowledge reconstruction phase.")

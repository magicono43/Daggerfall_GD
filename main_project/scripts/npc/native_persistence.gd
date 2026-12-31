extends RefCounted
## Current residents/defeat only. No construction/roll/phase histories on SAVE.
const VERSION := "npc-native-v4"
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Health = preload("res://scripts/rule/enemy_health.gd")
const FIELDS := ["request","actor","archetype","definition","body","loadout","slot","player_level","assignment"]
var _owner: WeakRef
var _published := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_npc_native","reason":reason}
func native_actor_current(scope: String, operation: String, actor: String) -> bool:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	var s: Dictionary = a._residents.get(operation,{})
	var state: Dictionary = c.snapshot()
	# Current immutable CORE projection, used only by this synchronous read. A
	# ready session needs its published scope, not a new reconstruction ticket.
	var admitted: bool = state.ready and _published.get("scope") == scope
	if not admitted and state.phase in ["initializing","reconstruction"]: admitted = _published == c.ticket()
	return admitted and state.session == scope and not s.is_empty() and s.request.session == scope and s.actor == actor and a._actors.get(actor) == operation
## Pure publication-scope fact for the owning NPC's synchronous roster read.
## NPC still checks every current resident/operation/actor association itself.
func native_scope_current(scope: String) -> bool:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	var state: Dictionary = c.snapshot()
	var admitted: bool = state.ready and _published.get("scope") == scope
	if not admitted and state.phase in ["initializing","reconstruction"]: admitted = _published == c.ticket()
	return admitted and state.session == scope
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return str(hash([a._serial,a._residents,a._defeated,a._banished,a._banishment,a._operations]))
func save_capture(request: Dictionary) -> Dictionary:
	var c: RefCounted = _owner.get_ref()._core.get_ref()
	if not c._save_capture or request.get("session") != c.snapshot().session: return fail("Actual capture fence required.")
	return capture_records(c.provider,request.session)
func capture_records(owner: Object, scope: String) -> Dictionary:
	var result := _collect(owner,scope)
	if not result.ok: return result
	var checked := save_validate(result.payload)
	return result if checked.ok else checked

func collect_for_save(owner: Object, scope: String) -> Dictionary:
	if not _owner.get_ref()._core.get_ref()._save_capture: return fail("Actual capture fence required.")
	return _collect(owner,scope)

func _collect(owner: Object, scope: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if owner != c.provider or scope != c.snapshot().session or not c.snapshot().ready or c.gates.simulation() or a._busy or a.ambient.summons.pending() or not a._operations.is_empty() or not a._banishment.is_empty(): return fail("Finish NPC construction/cancellation/banishment before saving.")
	var records := {}
	var content: int = c.actors.definitions.content_ticket()
	for key: String in a._residents:
		var s: Dictionary = a._residents[key]
		var expected: Object = a.ambient if s.request.context == a.Ambient.CONTEXT else owner
		if s.request.context=="quest-member": expected = c.quests
		if not a._actors.has(s.actor) and not a.quest.suppressed.has(s.request.slot): return fail("Unowned retired source.")
		if s.request.session != scope or s.owner.get_ref() != expected: return fail("Current native resident authority required.")
		var r := {}
		for field in FIELDS+["inventory","loot_result","form"]:
			if s.has(field): r[field] = Context.geometry_records(s[field],scope,content)
		records[key] = r
	var payload := {"schema":VERSION,"serial":a._serial,"records":records,"actors":a._actors.duplicate(true),"defeated":Context.geometry_records(a._defeated,scope,content),"banished":Context.geometry_records(a._banished,scope,content)}
	return {"ok":true,"payload":payload,"labels":{}}
func save_validate(p: Dictionary) -> Dictionary:
	if not Plain.plain(p) or p.size() != 6 or p.get("schema") != VERSION or not N.integer(p.get("serial"),0,9007199254740991) or not p.get("records") is Dictionary or not p.get("actors") is Dictionary or not p.get("defeated") is Dictionary or not p.get("banished") is Dictionary: return fail("Complete current NPC native schema required; older formats have no implicit migration.")
	var a: RefCounted = _owner.get_ref()
	var actors := {}; var slots := {}
	for key: String in p.records:
		var s: Variant = p.records[key]
		if not s is Dictionary or s.size() != FIELDS.size()+int(s.has("inventory"))+int(s.has("loot_result"))+int(s.has("form")): return fail("Complete current NPC source/setup record required.")
		for field in FIELDS:
			if not s.has(field): return fail("Missing NPC fact: "+field)
		var r: Variant = s.request
		if not r is Dictionary or r.size() != 6 or r.get("session") != Context.SCOPE or r.get("operation") != key or not a.Data.IDs.valid_id(key) or not r.get("layout_ticket") is Dictionary or r.layout_ticket.size() != 1 or not r.layout_ticket.get("layout") is String: return fail("NPC source request differs.")
		for field in ["context","slot","archetype"]:
			if not a.Data.IDs.valid_id(r.get(field)): return fail("Typed NPC context/source/archetype required.")
		if not s.actor is String or not s.actor.begins_with("enemy-") or not s.actor.substr(6).is_valid_int() or str(int(s.actor.substr(6))) != s.actor.substr(6) or not N.integer(int(s.actor.substr(6)),1,int(p.serial)) or actors.has(s.actor) or slots.has(a.claim_id(r)): return fail("Duplicate/invalid NPC identity or source.")
		actors[s.actor] = key; slots[a.claim_id(r)] = true
		var archetype: Dictionary = a._definition(r.get("archetype",""),"archetype")
		var slot: Dictionary
		if r.context=="quest-member":
			# QUEST checks this exact source against its resolved marker and
			# definition during mandatory link validation, before replacement.
			if r.slot!=key or not s.slot is Dictionary or s.slot.get("layout")!=r.layout_ticket.layout or s.slot.get("archetypes")!=[r.archetype]: return fail("Invalid QUEST member source.")
			slot = {"ok":true,"record":{"value":s.slot}}
		else:
			slot = a.Ambient.source(s.actor,r,r.layout_ticket.layout) if r.context == a.Ambient.CONTEXT else a._definition(r.slot,"slot",r.layout_ticket.layout)
		if not archetype.ok or not slot.ok: return fail("Required NPC archetype/source unavailable.")
		var loadout: Dictionary = a._definition(archetype.record.value.loadout,"loadout")
		if s.has("form"):
			if r.context=="quest-member" or not s.form is Dictionary or s.form.size()!=2 or not a.Data.IDs.valid_id(s.form.get("id")) or not a.Data.IDs.valid_id(s.form.get("power")) or r.archetype==s.form.id: return fail("Invalid live monster form.")
			var power: Dictionary = a._core.get_ref().items.enchantments.profile(s.form.power)
			if not power.ok or power.powers[0].trigger!="wabbajack" or s.form.id not in power.powers[0].forms: return fail("Required transformation pool changed.")
			archetype = a._definition(s.form.id,"archetype")
			if not archetype.ok: return fail("Required transformation missing.")
		var body: Dictionary = a._definition(archetype.record.value.body,"body")
		if loadout.ok and r.context==a.Ambient.CONTEXT and r.slot in a.ambient.summons.SLOTS:
			loadout = loadout.duplicate(true)
			loadout.record.value.erase("loot")
			if s.has("loot_result"): return fail("Summons cannot retain ordinary loot.")
		if not body.ok or not loadout.ok or not N.equal_input(s.archetype,archetype.record.value) or not N.equal_input(s.slot,slot.record.value) or not N.equal_input(s.body,body.record.value) or not N.equal_input(s.loadout,loadout.record.value) or s.definition != archetype.record.identity or r.archetype not in s.slot.archetypes or r.layout_ticket.layout != s.slot.layout: return fail("Selected NPC definitions or binding changed.")
		if not s.assignment is Dictionary or s.assignment.size() != 2 or not N.integer(s.player_level,1,4096) or not N.integer(s.assignment.get("level"),int(s.archetype.level.minimum),int(s.archetype.level.maximum)) or not Health.valid_assignment(s.assignment.get("health"),int(s.assignment.level),s.archetype.health): return fail("Invalid assigned NPC level/maximum health.")
		if s.archetype.level.mode == "player" and s.archetype.policy != "watch" and s.assignment.level != s.player_level: return fail("NPC captured player level differs.")
		if s.has("inventory") and not s.inventory is Dictionary: return fail("Malformed inventory identity.")
	for actor in actors.keys():
		if not p.actors.has(actor) and p.records[actors[actor]].request.context=="dungeon-population": actors.erase(actor)
	if actors != p.actors: return fail("Missing/extra NPC registration.")
	for actor: String in p.defeated:
		var f: Variant = p.defeated[actor]
		if not f is Dictionary or f.size() != 3 or f.get("session") != Context.SCOPE or f.get("actor") != actor or not f.get("event") is Dictionary or not p.actors.has(actor): return fail("Invalid defeat association.")
	for actor: String in p.banished:
		var f: Variant = p.banished[actor]
		if not f is Dictionary or f.size() != 3 or f.get("actor") != actor or not f.get("request") is Dictionary or not f.get("definition") is Dictionary or p.actors.has(actor) or not actor.begins_with("enemy-") or not actor.substr(6).is_valid_int() or actor != "enemy-"+str(int(actor.substr(6))) or not N.integer(int(actor.substr(6)),1,p.serial): return fail("Invalid banished actor/source identity.")
		var r: Dictionary = f.request
		if r.size() != 6 or r.get("session") != Context.SCOPE or not a.Data.IDs.valid_id(r.get("operation","")) or not a.Data.IDs.valid_id(r.get("context","")) or not a.Data.IDs.valid_id(r.get("slot","")) or not a.Data.IDs.valid_id(r.get("archetype","")) or not r.get("layout_ticket") is Dictionary or r.layout_ticket.size() != 1 or not r.layout_ticket.get("layout") is String or slots.has(a.claim_id(r)): return fail("Invalid or conflicting banished source binding.")
		var archetype: Dictionary = a._definition(r.archetype,"archetype")
		var slot: Dictionary = a.Ambient.source(actor,r,r.layout_ticket.layout) if r.context == a.Ambient.CONTEXT else a._definition(r.slot,"slot",r.layout_ticket.layout)
		if not archetype.ok or not slot.ok or r.archetype not in slot.record.value.archetypes or f.definition != archetype.record.identity: return fail("Required banished source definition changed.")
		slots[a.claim_id(r)] = true
	return {"ok":true}
func save_restore_dependencies(p: Dictionary) -> Dictionary:
	var identities := []; var references := []
	for actor: String in p.actors:
		identities.append({"scope":"npc","kind":"actor","id":actor})
		references.append({"participant":"base/character","scope":"character","kind":"actor","id":actor})
	return {"ok":true,"identities":identities,"references":references,"later":[]}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/npc",{}); var chars: Dictionary = payloads.get("base/character",{}).get("records",{})
	if p.get("schema") != VERSION: return fail("Current NPC payload required.")
	for actor: String in p.banished:
		if chars.has(actor) or payloads.get("base/movement",{}).get("npcs",{}).has(actor) or payloads.get("base/corpse",{}).get("records",{}).has(actor): return fail("Banished absence cannot retain a live actor, body or corpse.")
	var containers := {}
	var items: Dictionary = payloads.get("base/item",{})
	var constructed := {}
	var scripted := {}
	var suppressed := {}
	for row in payloads.get("base/quest",{}).get("state",{}).get("foes",[]):
		if not row is Dictionary or not row.get("source") is String or not row.get("actor") is String: return fail("Invalid QUEST source.")
		scripted[row.actor] = true
		if row.source!="": suppressed[row.source] = true
	for s: Dictionary in p.records.values():
		var actor: String = s.actor
		if s.request.context=="quest-member" and not scripted.erase(actor): return fail("Unbound QUEST source.")
		if not p.actors.has(actor):
			var world: Dictionary = payloads.get("base/world",{})
			var original: Dictionary = world.get("population",{}).get("sources",{}).get(s.request.slot,{})
			if not suppressed.erase(s.request.slot) or original.get("reason")!="quest-replacement" or original.get("archetype")!=s.request.archetype or s.request.layout_ticket!={"layout":world.get("layout")} or s.player_level!=world.population.context.level:
				return fail("Missing displaced NPC source.")
		constructed[actor] = true
		var entry: Dictionary = chars.get(actor,{})
		if entry.get("kind") != "enemy": return fail("NPC has no CHAR enemy.")
		var r: Dictionary = entry.record
		if r.get("career") != s.get("form",{}).get("id",s.request.archetype) or r.get("enemy",{}).get("operation") != s.request.operation or not N.equal_input(r.enemy.get("assignment"),s.assignment): return fail("CHAR/NPC assigned facts differ.")
		var dead: Dictionary = r.get("lethal",{}).get("dead",{})
		if p.defeated.has(actor):
			if p.defeated[actor].event != dead or r.current.health != 0: return fail("NPC defeat differs from CHAR.")
		elif not dead.is_empty(): return fail("CHAR death lacks NPC association.")
		if s.has("inventory"):
			var key: String = str(s.inventory.get("category"))+":"+str(s.inventory.get("number"))
			if containers.has(key): return fail("Duplicate NPC inventory custody.")
			containers[key] = actor
			var matches: Array = items.get("containers",[]).filter(func(v: Dictionary): return v.id == s.inventory and v.owner == actor and v.context == actor)
			var context: Dictionary = items.get("contexts",{}).get(actor+":"+actor,{})
			if matches.size() != 1 or context.get("id") != actor or context.get("custody") != actor or context.get("pool") != [] or context.get("copy") != false or items.get("native",{}).get("requesters",{}).get(actor+":"+actor) != "npc": return fail("NPC inventory lacks its exact ITEM container/requester.")
			if s.loadout.equipment_layout != "none":
				var equipment: Dictionary = items.get("native",{}).get("equipment",{}).get("actors",{}).get(actor,{})
				if equipment.get("inventory") != s.inventory or equipment.get("context") != actor or equipment.get("layout") != s.loadout.equipment_layout: return fail("NPC equipment belongs to another inventory/actor/layout.")
		if s.loadout.has("loot"):
			var f: Dictionary = payloads.get("base/item",{}).get("loot",{}).get(actor+":"+actor+":"+actor+":spawn",{})
			if f.is_empty() or not N.equal_input(s.get("loot_result"),f) or f.profile != s.loadout.loot.profile or f.source != actor or f.destination != s.get("inventory"): return fail("NPC lacks exact once-assigned ITEM fact.")
	if not scripted.is_empty() or not suppressed.is_empty(): return fail("Missing quest NPC construction.")
	for actor: String in chars:
		if chars[actor].kind == "enemy" and not constructed.has(actor): return fail("Extra CHAR enemy lacks NPC registration.")
	return {"ok":true}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	return {"ok":save_validate(packet.payload).ok,"request":packet,"phases":["hydrate","link"]}
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact NPC reconstruction required.")
	if packet.phase == "hydrate":
		if not a._residents.is_empty() or not a._operations.is_empty(): return fail("Clean NPC owner required.")
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		var layouts := {}
		for s: Dictionary in packet.payload.records.values()+packet.payload.banished.values():
			var layout: String = s.request.layout_ticket.layout
			if layouts.has(layout): continue
			var ticket: Dictionary = c.provider.native_layout_ticket(layout)
			if not a.placement.assembly.readiness(ticket).get("collision_ready",false): return fail("Actual LOC geometry required.")
			layouts[layout] = ticket
		for key: String in packet.payload.records:
			var s: Dictionary = Context.bind_geometry(packet.payload.records[key],packet.ticket.scope,packet.content,layouts)
			s.owner = weakref(c.quests if s.request.context=="quest-member" else (a.ambient if s.request.context==a.Ambient.CONTEXT else c.provider))
			s.content = packet.content
			s.phase = "committed"
			s.available = packet.payload.actors.has(s.actor)
			s.activated = s.available
			a._residents[key] = s
			if not s.available: continue # Dormant displaced construction retains only visit custody.
			a._instances[s.actor] = key
			a._slots[packet.ticket.scope+":"+a.claim_id(s.request)] = key
		a._actors = packet.payload.actors.duplicate(true); a._serial = int(packet.payload.serial)
		a._defeated = Context.bind_geometry(packet.payload.defeated,packet.ticket.scope,packet.content,layouts)
		for s: Dictionary in a._residents.values():
			if s.request.context==a.Ambient.CONTEXT and s.request.slot in a.ambient.summons.SLOTS and not a._defeated.has(s.actor): a.ambient.summons.living[s.actor] = true
		a._banished = Context.bind_geometry(packet.payload.banished,packet.ticket.scope,packet.content,layouts)
		a._banished_slots.clear()
		for fact: Dictionary in a._banished.values(): a._banished_slots[fact.request.layout_ticket.request.layout+":"+a.claim_id(fact.request)] = fact.actor
		var foes: Variant = c.reconstruction.quest_section(self,packet,"foes")
		if foes!=null and not a.quest.restore_members(foes): return fail("Required quest member or displacement source unavailable.")
		a._visual_revision += 1
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies({"actors":a._actors}).identities}
	if packet.phase == "link" and _published == packet.ticket:
		for actor: String in a._actors:
			if not c.actors.vital_projection(packet.ticket.scope,actor).ok: return fail("Restored NPC lacks CHAR.")
			if a._defeated.has(actor) and not c.actors.death_fact_current(packet.ticket.scope,actor,a._defeated[actor].event): return fail("Restored death association differs.")
		return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported/unhydrated NPC phase.")

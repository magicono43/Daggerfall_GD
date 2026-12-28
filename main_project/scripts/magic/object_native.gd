extends RefCounted
## Prepared powers and current Soul Trap marks; unresolved choices are not saved.
const VERSION := "magic-objects-native-v2"
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var _owner: WeakRef
var _published := {}
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func retire() -> void: _published.clear()
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_object_native","reason":reason}
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return Hash.digest([a._prepared,a.souls._marks,a._serial,a.souls._serial,a._choice])
func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a.core()
	if not c._save_capture or request.get("session") != a._scope or not a.capture_ready(): return fail("Finish current object choices/delivery before capture.")
	return {"ok":true,"payload":{"schema":VERSION,"serial":a._serial,"prepared":a._prepared.duplicate(true),"soul_serial":a.souls._serial,"marks":a.souls._marks.duplicate(true)}}
func save_validate(p: Dictionary) -> Dictionary:
	if not Plain.plain(p) or not D.keys(p,["schema","serial","prepared","soul_serial","marks"]) or p.schema != VERSION or not D.N.integer(p.serial,0,9007199254740990) or not D.N.integer(p.soul_serial,0,9007199254740990) or not p.prepared is Dictionary or not p.marks is Dictionary: return fail("Complete current object native schema required.")
	var a: RefCounted = _owner.get_ref(); var ids := {}
	for action: String in p.prepared:
		var r: Variant = p.prepared[action]
		if action not in ["open","lock"] or not D.keys(r,["id","effect","signature","level","charges","caster","spell","spell_signature","training"]) or not D.IDs.valid_id(r.effect) or not D.IDs.valid_id(r.caster) or not D.IDs.valid_id(r.spell) or not D.N.integer(r.level,1,1000000) or not D.N.integer(r.charges,1,64) or not str(r.id).begins_with("prepared-") or not str(r.id).substr(9).is_valid_int() or str(r.id) != "prepared-"+str(int(str(r.id).substr(9))) or not D.N.integer(int(str(r.id).substr(9)),1,p.serial) or ids.has(r.id): return fail("Invalid prepared source/charge identity.")
		ids[r.id] = true
		var read: Dictionary = a.model(r.effect)
		var spell: Dictionary = a.core().magic.definition(r.spell)
		if not read.ok or read.value.action != action or Hash.digest(read.value) != r.signature or int(r.charges) > int(read.value.options.charges) or not spell.ok or spell.fingerprint != r.spell_signature or spell.spell.target != "self" or not spell.spell.effects.any(func(entry): return entry.effect == r.effect): return fail("Prepared power requires its exact compatible model and containing spell.")
		if not r.training is Dictionary: return fail("Prepared practice terms required.")
		if not r.training.is_empty():
			var t: Dictionary = r.training
			if not D.keys(t,["cast","component","skills","terms"]) or not a.core().casting.cast_id(t.cast,9007199254740990) or not D.N.integer(t.component,0,spell.spell.effects.size()-1) or spell.spell.effects[t.component].effect != r.effect or not t.skills is Dictionary or not a.core().casting.quote_power(spell.spell,t.skills).ok or not t.terms is String or t.terms != a.core().health_effects.compatibility(spell.spell).get("fingerprint","") or t.terms == "": return fail("Incompatible prepared practice terms.")
	ids = {}
	for target: String in p.marks:
		if not D.IDs.valid_id(target) or not p.marks[target] is Dictionary or p.marks[target].is_empty() or p.marks[target].size() > 128: return fail("Invalid current soul-recipient map.")
		for id: String in p.marks[target]:
			var r: Variant = p.marks[target][id]
			if not D.keys(r,["id","order","target","caster","spell","spell_signature","entry_id","component","source","effect","signature","level","chance","expiry","bundle","soul","soul_signature"]) or r.id != id or r.target != target or not D.N.integer(r.order,1,p.soul_serial) or id != "soul-mark-"+str(int(r.order)) or ids.has(id) or not D.IDs.valid_id(r.caster) or not D.IDs.valid_id(r.spell) or not D.IDs.valid_id(r.entry_id) or not D.N.integer(r.component,0,2147483646) or not D.IDs.valid_id(r.effect) or not D.IDs.valid_id(r.bundle) or not D.IDs.valid_id(r.soul) or not r.source is String or r.source.length() != 64 or not D.N.integer(r.level,1,1000000) or not D.N.integer(r.chance,0,100) or not D.N.integer(r.expiry,1,9007199254740991): return fail("Invalid current soul claim provenance/power/clock.")
			ids[id] = true
			var read: Dictionary = a.model(r.effect)
			var spell: Dictionary = a.core().magic.definition(r.spell)
			var soul: Dictionary = a.core().magic.definitions.query("magic.objects","profiles",r.soul)
			if not read.ok or read.value.action != "soul-trap" or Hash.digest(read.value) != r.signature or p.marks[target].values().filter(func(other): return other.effect == r.effect).size() > int(read.value.options.maximum_marks) or not spell.ok or spell.fingerprint != r.spell_signature or not soul.ok or soul.record.value.kind != "soul" or Hash.digest(soul.record.value) != r.soul_signature: return fail("Soul claim requires its compatible model, spell and selected soul definition.")
			if int(r.component) >= spell.spell.effects.size(): return fail("Soul claim component is outside its captured spell.")
			var entry: Dictionary = spell.spell.effects[int(r.component)]
			if entry.effect != r.effect or not entry.settings.has("chance") or int(r.chance) != preload("res://scripts/rule/effect_health_math.gd").chance(entry.settings.chance,int(r.level)) or r.source != a.souls.source_key(r.caster,{"entry":r.entry_id,"fingerprint":r.spell_signature},entry,int(r.component),int(r.level)): return fail("Soul source identity or captured chance differs from its exact authored component.")
	return {"ok":true}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/object-spells",{})
	var checked := save_validate(p)
	if not checked.ok: return checked
	var chars: Dictionary = payloads.get("base/character",{}).get("records",{})
	var player: String = payloads.get("base/character",{}).get("player","")
	for r: Dictionary in p.prepared.values():
		if not r.training.is_empty() and not _owner.get_ref().core().casting.cast_id(r.training.cast,payloads.get("base/magic",{}).get("casting",{}).get("serial",0)): return fail("Prepared cast outside current sequence.")
		if r.caster != player or not chars.has(player) or chars[player].record.current.health == 0: return fail("Prepared door power requires its living player adapter.")
	var npc: Dictionary = payloads.get("base/npc",{})
	for target: String in p.marks:
		if not npc.get("actors",{}).has(target) or npc.get("banished",{}).has(target) or not chars.has(target) or chars[target].record.current.health == 0: return fail("Soul mark requires its living current monster recipient.")
		var resident: Dictionary = npc.records[npc.actors[target]]
		var enemies: RefCounted = _owner.get_ref().core().enemies
		if resident.request.context==enemies.Ambient.CONTEXT and resident.request.slot in enemies.ambient.summons.SLOTS: return fail("Summoned allies cannot have soul claims.")
		for r: Dictionary in p.marks[target].values():
			var read: Dictionary = _owner.get_ref().model(r.effect)
			if int(r.expiry) <= int(payloads.get("base/time",{}).get("timestamp","0")): return fail("An expired soul claim cannot be restored as active.")
			if resident.archetype.policy != "monster" or resident.body.group not in read.value.options.groups or read.value.options.souls.get(resident.archetype.body) != r.soul: return fail("Soul mark/body attribution differs from NPC definitions.")
	return {"ok":true}
func save_restore_dependencies(_p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[],"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a.core()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact current MAGIC object reconstruction required.")
	if packet.phase == "hydrate":
		var checked := save_validate(packet.payload)
		if not checked.ok or not a._prepared.is_empty() or not a.souls._marks.is_empty(): return fail("Clean compatible object owner required.")
		a._scope = packet.ticket.scope; a._serial = int(packet.payload.serial); a._prepared = packet.payload.prepared.duplicate(true)
		a.souls._serial = int(packet.payload.soul_serial); a.souls._marks = packet.payload.marks.duplicate(true); a.souls._revision += 1
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link" and _published == packet.ticket:
		_published.clear(); return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported object reconstruction phase.")

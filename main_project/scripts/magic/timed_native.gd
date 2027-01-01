extends RefCounted
## Current timed state only. Restore links actors and CHAR's applied projection.
const Shares = preload("res://scripts/magic/lifetime_shares.gd")
const VERSION := "magic-timed-native-v5"
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
const Pools = preload("res://scripts/magic/resource_effects.gd")
var _owner: WeakRef
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_timed_native","reason":reason}
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return Hash.digest([a._states,a.attribute_damage._states,a.attribute_damage._serial,a._mod_revisions,a._serial,a._revision,a.capture_ready()])
func capture_state() -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var states: Dictionary = a._states.duplicate(true)
	for records: Dictionary in states.values():
		for r: Dictionary in records.values():
			r.expires_ms = str(r.expires_ms)
			for part: Dictionary in r.get("portions",[]): part.end = str(part.end)
			if r.has("periodic"): r.periodic.next_ms = str(r.periodic.next_ms)
	return {"schema":VERSION,"states":states,"damage":a.attribute_damage._states.duplicate(true),"damage_serial":a.attribute_damage._serial,"mod_revisions":a._mod_revisions.duplicate(),"serial":a._serial,"revision":a._revision,"rate_units":a._core.get_ref().calendar.query().rate_units}
func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c._save_capture or request.get("session") != a._scope or not a.capture_ready(): return fail("Settled effect boundary required.")
	return {"ok":true,"payload":capture_state()}
static func timestamp(v: Variant) -> bool:
	if not v is String or v.is_empty() or v.length() > 19 or (v.length() > 1 and v[0] == "0") or (v.length() == 19 and v > "9223372036854775807"): return false
	for i in v.length():
		if v.unicode_at(i) < 48 or v.unicode_at(i) > 57: return false
	return true
# Compare against a complete provider built from the locked registry. A
# serialized timing body is evidence to compare, never a provider to install.
func compatible_model(a: RefCounted, r: Dictionary, current: Dictionary) -> bool:
	if not r.model is Dictionary or Hash.digest(r.model) != r.signature: return false
	var saved_model: Dictionary = r.model
	# Earlier v5 snapshots included the optional art flag. Verify the entire
	# signed packet first, then compare only the gameplay model.
	if saved_model.has("spell_icon"):
		if not saved_model.spell_icon is bool or not current.has("timing"): return false
		saved_model = saved_model.duplicate()
		saved_model.erase("spell_icon")
	if current == saved_model: return true
	if r.origin.kind == "equipment" or not D.IDs.valid_id(r.model.get("timing")): return false
	var registry: RefCounted = a._core.get_ref().magic.definitions
	var read: Dictionary = registry.query(a.Rules.DOMAIN,"profiles",r.effect)
	if not read.ok or r.model.timing not in read.record.value.value.get("continue_from",[]): return false
	var saved: Dictionary = registry.query(a.Rules.DOMAIN,"profiles",r.model.timing)
	if not saved.ok or saved.record.value.kind != "timing": return false
	var alternate := current.duplicate()
	alternate.timing = r.model.timing
	alternate.timing_profile = preload("res://scripts/save/bounded_json.gd").normalize(saved.record.value.value)
	return alternate == saved_model

func save_validate(p: Dictionary) -> Dictionary:
	if p.get("schema") != VERSION: return fail("Unsupported active-source format: v5 current timed and attribute contributions are required; older formats need their original configuration or a separately supported migration.")
	if not D.keys(p,["schema","states","damage","damage_serial","mod_revisions","serial","revision","rate_units"]) or p.schema != VERSION or not p.states is Dictionary or p.states.size() > 4096 or not p.mod_revisions is Dictionary or not D.N.integer(p.serial,0,9007199254740990) or not D.N.integer(p.revision,0,9007199254740990) or not D.N.integer(p.rate_units,1,1000000000000): return fail("Complete bounded current timed state required.")
	var a: RefCounted = _owner.get_ref()
	var damage_valid: Dictionary = a.attribute_damage.validate_native(p.damage,p.damage_serial)
	if not damage_valid.ok: return damage_valid
	var all_ids := {}
	for actor in p.states:
		if not D.IDs.valid_id(actor) or not p.states[actor] is Dictionary or p.states[actor].is_empty() or p.states[actor].size() > 128: return fail("Typed current recipient/contributions required.")
		for id in p.states[actor]:
			var r: Variant = p.states[actor][id]
			var fields := ["id","order","caster","spell","component","effect","variant","source","origin","power","percentage","model","signature","expires_ms","expires_fraction"]
			if r is Dictionary and r.has("portions"): fields.append("portions")
			if r is Dictionary and r.has("winner"): fields.append("winner")
			if r is Dictionary and r.has("bonus"): fields.append("bonus")
			if r is Dictionary and r.has("counter"): fields.append("counter")
			if r is Dictionary and r.has("periodic"): fields.append("periodic")
			if r is Dictionary and r.has("shield"): fields.append("shield")
			if not D.keys(r,fields) or id != r.id or all_ids.has(id) or not D.N.integer(r.order,1,p.serial) or id != "timed-"+str(int(r.order)) or not D.IDs.valid_id(r.caster) or not D.IDs.valid_id(r.spell) or not D.N.integer(r.component,0,2147483646) or not D.IDs.valid_id(r.effect) or not D.IDs.valid_id(r.variant) or not r.source is String or r.source.length() != 64 or not r.source.is_valid_hex_number() or not D.N.integer(r.power,0,1000000000) or not D.N.integer(r.percentage,1,100) or not timestamp(r.expires_ms) or not D.N.integer(r.expires_fraction,0,999999999999): return fail("Invalid captured contribution identity/power/clock.")
			if not r.origin is Dictionary or not D.IDs.valid_id(r.origin.get("bundle")) or not D.N.integer(r.origin.get("level"),1,1000000): return fail("Current effect bundle provenance required.")
			var equipped: bool = r.origin.get("kind") == "equipment"
			if r.origin.get("kind")=="item-event":
				if not preload("res://scripts/magic/item_events.gd").check(a,actor,r): return fail("Released event and required item power disagree.")
			elif r.origin.get("kind")=="link":
				if not preload("res://scripts/magic/linked_attributes.gd").check(a,p.states,actor,r): return fail("Linked contributions require matching current endpoints.")
			elif equipped:
				var origin_fields := ["kind","bundle","level","item","power","trigger","slot"]
				if not D.IDs.valid_id(r.origin.get("slot")): return fail("Required equipped slot missing.")
				if r.origin.get("trigger") == "held":
					if not timestamp(r.origin.get("reroll")) or not D.N.integer(r.origin.get("rest"),0,14): return fail("Held spell clock is missing.")
					origin_fields.append_array(["reroll","rest"])
				if r.origin.get("trigger")=="molag":
					if not D.N.integer(r.origin.get("overflow"),0,1000000000): return fail("Invalid temporary magicka capacity.")
					origin_fields.append("overflow")
				if not D.keys(r.origin,origin_fields) or r.origin.trigger not in ["held","absorption","skill","molag"] or not r.origin.item is String or not r.origin.power is String: return fail("Current equipment source is missing.")
			elif r.origin.has("used"):
				if r.has("portions") or not D.keys(r.origin,["kind","bundle","level","used"]) or r.origin.kind != "spell" or not r.origin.used is String: return fail("Invalid spell source.")
			elif not D.keys(r.origin,["kind","bundle","level"]) or r.origin.kind not in ["spell","potion"]: return fail("Current effect bundle provenance required.")
			if r.origin.kind == "potion":
				if not _potion_valid(a,r,actor): return fail("A consumed potion requires its supported effect and source identity.")
			elif r.origin.bundle.begins_with("dose-"): return fail("A dose cannot become a spell or an equipment effect.")
			var model: Dictionary
			if r.origin.kind in ["link","item-event"]:
				model = {"ok":true,"value":r.model}
			elif equipped and r.origin.trigger=="molag":
				model = {"ok":true,"value":a._core.get_ref().items.enchantments.held._definition({"trigger":"molag","strength":r.power}).model}
			elif equipped and r.origin.trigger == "skill":
				var skill: Dictionary = a._core.get_ref().items.enchantments.held._definition({"trigger":"skill"})
				model = {"ok":true,"value":skill.model}
			else: model = a.model(r.effect)
			if not model.ok or not compatible_model(a,r,model.value): return fail("Required effect/timing provider changed. Restore the original effect and timing configuration, then retry.")
			if r.has("portions") and not Shares.valid(r,all_ids,timestamp,int(p.serial)): return fail("Invalid constituent ownership or deadline.")
			if r.origin.kind == "spell":
				for source: Dictionary in [r.origin]+r.get("portions",[]):
					if source.get("used","") != "" and not a._core.get_ref().items.collections._valid_id({"category":"item","number":source.used}): return fail("Invalid Used power identity.")
			var periodic: bool = r.model.action in preload("res://scripts/data/timed_effect_rules.gd").PERIODIC
			if periodic != r.has("periodic"): return fail("Periodic captured context required only for periodic models.")
			if (r.model.action == "shield") != r.has("shield"): return fail("Only Shield sources retain finite capacity.")
			if r.has("shield") and (not D.keys(r.shield,["starting","remaining"]) or not D.N.integer(r.shield.starting,1,1000000000) or int(r.shield.starting) != int(r.power) or not D.N.integer(r.shield.remaining,0,int(r.shield.starting)) or (int(r.shield.remaining) == 0 and r.model.shield.depletion == "expire")): return fail("Valid unspent Shield capacity required; restore never refills it.")
			if r.model.action == "elemental-resistance" and not D.N.integer(r.power,1,100): return fail("Elemental cancellation contribution must be a positive percentage.")
			if (not equipped and r.model.action in preload("res://scripts/data/timed_effect_rules.gd").COUNTERS) != r.has("counter"): return fail("Only rolled wards retain captured chance.")
			if (r.model.action == "comprehend-languages") != r.has("bonus"): return fail("Language bonus requires captured settings.")
			if r.has("bonus") and (r.caster != actor or int(r.percentage) != 100 or not D.settings_reason({"chance":r.bonus},["chance"]).is_empty() or int(r.power) != Math.language_score(r.bonus,int(r.origin.level))): return fail("Captured language bonus disagrees with release power.")
			if r.has("counter") and (not D.keys(r.counter,["chance","level"]) or not D.settings_reason({"chance":r.counter.chance},["chance"]).is_empty() or not D.N.integer(r.counter.level,1,1000000) or int(r.counter.level) != int(r.origin.level) or int(r.power) != Math.scaled(Math.chance(r.counter.chance,int(r.counter.level)),int(r.percentage))): return fail("Captured interception power/settings disagree.")
			if periodic:
				var context: Variant = r.periodic
				var required := ["level","magnitude","element","cast","fixed_raw","next_ms","next_fraction","sequence","utility_source"]
				if r.model.pulse.defense=="save-each-pulse":
					required.append("save_origin")
					if not context is Dictionary or context.get("save_origin") not in ["spell","item","contact","trap"] or r.caster==actor or r.origin.kind!="spell": return fail("External recurring save origin required.")
				if not D.keys(context,required) or not D.N.integer(context.level,1,1000000) or not D.settings_reason({"magnitude":context.magnitude},["magnitude"]).is_empty() or not preload("res://scripts/rule/effect_health_math.gd").magnitude_bound(context.magnitude,int(context.level)) or context.element not in D.ELEMENTS or context.cast != r.origin.bundle or int(context.level) != int(r.origin.level) or not D.N.integer(context.fixed_raw,0,1000000000) or not timestamp(context.next_ms) or not D.N.integer(context.next_fraction,0,999999999999) or not D.N.integer(context.sequence,0,9007199254740990) or not context.utility_source is String or context.utility_source.length() != 64: return fail("Safe captured periodic power, attribution and next phase required.")
				var magnitude: Dictionary = context.magnitude
				if not Pools.magnitude_bound({"settings":{"magnitude":magnitude}},int(context.level),r.model) or not Pools.to_intake(int(r.power),r.model).ok: return fail("Captured periodic power exceeds the selected CHAR pool's intake domain.")
				var low := Math.magnitude(magnitude,int(context.level),int(magnitude.base_min),int(magnitude.plus_min))
				var high := Math.magnitude(magnitude,int(context.level),int(magnitude.base_max),int(magnitude.plus_max))
				if int(context.fixed_raw) < low or int(context.fixed_raw) > high or int(r.power) != Math.scaled(int(context.fixed_raw),int(r.percentage)): return fail("Captured periodic magnitude and accepted comparison strength disagree.")
			elif r.model.action not in ["skill","fortify","shield","elemental-resistance","spell-absorption","spell-reflection","spell-resistance","comprehend-languages"] and int(r.power) != 1: return fail("Statuses retain their accepted binary strength.")
			if r.model.timing_profile.clock == "gameplay":
				var rate: Dictionary = a._core.get_ref().calendar.definitions.query("time.calendar","policy","world")
				if not rate.ok or int(round(float(rate.record.value.rate)*1000000)) != int(p.rate_units): return fail("Gameplay timers require their original normal rate; explicit timing conversion is not yet qualified.")
			all_ids[id] = true
		var winners := []
		for row: Dictionary in p.states[actor].values():
			if not row.has("winner"): continue
			if row.model.action != "fortify" or row.model.stacking != "strongest" or not row.winner is bool or not row.winner: return fail("Invalid effective incumbent.")
			if winners.is_empty(): winners = a.effective_ids(p.states[actor])
			if row.id not in winners: return fail("Conflicting effective incumbents.")
	var recipients: Array = p.states.keys()
	for actor: String in p.damage:
		if actor not in recipients: recipients.append(actor)
	for actor: String in recipients:
		if not preload("res://scripts/magic/timed_effects.gd").numeric_rows(p.states.get(actor,{}),p.damage.get(actor,{})).is_empty() and not D.N.integer(p.mod_revisions.get(actor),1,p.revision): return fail("Applied CHAR source revision required.")
		var bundles := {}
		for r: Dictionary in p.states.get(actor,{}).values():
			for part: Dictionary in r.get("portions",[r.origin]):
				var identity := {"caster":r.caster,"level":int(part.level)}
				if bundles.has(part.bundle) and bundles[part.bundle] != identity: return fail("One current spell bundle requires coherent captured provenance.")
				bundles[part.bundle] = identity
		for r: Dictionary in p.damage.get(actor,{}).values():
			if r.source.kind != "spell": continue
			var identity := {"caster":r.source.caster,"level":int(r.source.level)}
			if bundles.has(r.source.bundle) and bundles[r.source.bundle] != identity: return fail("Timed and persistent sources disagree about their shared cast.")
			bundles[r.source.bundle] = identity
	for actor in p.mod_revisions:
		if preload("res://scripts/magic/timed_effects.gd").numeric_rows(p.states.get(actor,{}),p.damage.get(actor,{})).is_empty(): return fail("Orphaned stat source revision.")
	return {"ok":true}
func _potion_valid(a: RefCounted, r: Dictionary, actor: String) -> bool:
	if r.caster != actor or not r.origin.bundle.begins_with("dose-") or r.origin.bundle.length() != 69 or not r.origin.bundle.substr(5).is_valid_hex_number(): return false
	var read: Dictionary = a._core.get_ref().items.definition(r.spell)
	if not read.ok or read.record.value.get("type") != "potion": return false
	var spec: Dictionary = read.record.value.special
	if int(r.component) >= spec.effects.size() or (not spec.potency is String and int(spec.potency) != int(r.origin.level)): return false
	var entry: Dictionary = spec.effects[int(r.component)]
	if entry.effect != r.effect or entry.variant != r.variant or not entry.settings.has("duration"): return false
	var level := int(r.origin.level)
	var percentage := int(r.percentage)
	if not spec.defenses.effect_save and percentage != 100: return false
	if entry.settings.has("magnitude"):
		var m: Dictionary = entry.settings.magnitude
		var low := Math.magnitude(m,level,int(m.base_min),int(m.plus_min))
		var high := Math.magnitude(m,level,int(m.base_max),int(m.plus_max))
		if int(r.power) < Math.scaled(low,percentage) or int(r.power) > Math.scaled(high,percentage): return false
	elif entry.provider == "magic.timed-elemental-resistance":
		if int(r.power) != Math.scaled(Math.chance(entry.settings.chance,level),percentage): return false
	elif int(r.power) != 1: return false
	var saved := {"recipe":spec.recipe,"version":int(spec.version),"payload":preload("res://scripts/data/alchemy.gd")._payload(spec)}
	var source := {"caster":actor,"selection":{"entry":r.spell,"fingerprint":Hash.digest_plain(saved)},"power":{"level":int(r.origin.level)}}
	return a._source(source,entry,int(r.percentage),int(r.component)) == r.source

func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/active-effects",{})
	if p.is_empty(): return {"ok":true}
	var checked := save_validate(p)
	if not checked.ok: return checked
	var chars: Dictionary = payloads.get("base/character",{}).get("records",{})
	var clock: Dictionary = payloads.get("base/time",{})
	var recipients: Array = p.states.keys()
	for actor: String in p.damage:
		if actor not in recipients: recipients.append(actor)
	for actor: String in recipients:
		if not chars.has(actor) or chars[actor].record.current.health <= 0: return fail("Active effects require their current living recipient.")
		for r: Dictionary in p.states.get(actor,{}).values():
			if r.origin.kind=="link" and (r.caster!=payloads["base/character"].get("player") or int(r.expires_ms)>int(clock.get("timestamp","0"))+int(r.model.link.minutes)*60000): return fail("Invalid link source or deadline.")
			if r.origin.kind == "spell":
				for source: Dictionary in [r.origin]+r.get("portions",[]):
					if source.get("used","") != "" and not _owner.get_ref()._core.get_ref().items.persistence.issued(payloads,{"category":"item","number":source.used},"item"): return fail("Used power requires an issued unit.")
			if r.origin.kind=="item-event":
				var items: RefCounted = _owner.get_ref()._core.get_ref().items
				if not items.persistence.issued(payloads,{"category":"item","number":r.origin.number},"item"): return fail("Released event requires an issued unit.")
				var profile: Dictionary = items.enchantments.profile(r.spell)
				if int(r.expires_ms)-int(clock.get("timestamp","0"))>int(profile.events[r.origin.trigger].minutes)*60000: return fail("Invalid released item deadline.")
			if Shares.due(r) <= int(clock.get("timestamp","0")): return fail("Expired contribution cannot be captured as active.")
			if r.has("periodic") and int(r.periodic.next_ms)+(1 if int(r.periodic.next_fraction) > 0 else 0) <= int(clock.get("timestamp","0")): return fail("Settle every due periodic payload before native capture.")
		var rows: Array = preload("res://scripts/magic/timed_effects.gd").numeric_rows(p.states.get(actor,{}),p.damage.get(actor,{}))
		var expected := {} if rows.is_empty() else {"schema":"magic-modifiers-v1","revision":int(p.mod_revisions[actor]),"contributions":rows}
		if chars[actor].record.get("magic_modifiers",{}) != expected: return fail("MAGIC and CHAR source projections differ.")
		var damage_rows: Array = preload("res://scripts/magic/attribute_damage.gd").rows(p.damage.get(actor,{}))
		var modifiers: RefCounted = _owner.get_ref()._core.get_ref().actors.magic_modifiers
		if not modifiers.validate_source_envelopes(chars[actor].record,preload("res://scripts/magic/timed_effects.gd").potential_stat_rows(p.states.get(actor,{})),damage_rows): return fail("Independent positive/negative source envelopes exceed supported numeric or NPC consequence domains.")
		var ordinary := {}
		for r: Dictionary in p.damage.get(actor,{}).values():
			if r.ordinary and r.kind == "damage": ordinary[r.attribute] = int(ordinary.get(r.attribute,0))+int(r.remaining)
		for attribute: String in ordinary:
			if int(ordinary[attribute]) > maxi(0,int(chars[actor].record.attributes[attribute])-1): return fail("Ordinary drain exceeds its current permanent-attribute budget.")
	for actor: String in chars:
		if chars[actor].record.has("magic_modifiers") and not p.mod_revisions.has(actor): return fail("CHAR source has no actual effect owner.")
	return {"ok":true}
func save_restore_dependencies(p: Dictionary) -> Dictionary:
	var refs := []
	for actor: String in p.states: refs.append({"participant":"base/character","scope":"character","kind":"actor","id":actor})
	for actor: String in p.damage:
		if not p.states.has(actor): refs.append({"participant":"base/character","scope":"character","kind":"actor","id":actor})
	return {"ok":true,"identities":[],"references":refs,"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var result := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if result.ok else result
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a._core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact current effect reconstruction required.")
	if packet.phase == "hydrate":
		if a.has_effects() or not a.capture_ready(): return fail("Retire previous effect scope before hydration.")
		a._scope = packet.ticket.scope
		a._states = packet.payload.states.duplicate(true)
		a.attribute_damage._states = packet.payload.damage.duplicate(true); a.attribute_damage._serial = int(packet.payload.damage_serial)
		for records: Dictionary in a.attribute_damage._states.values():
			for r: Dictionary in records.values(): r.order = int(r.order); r.remaining = int(r.remaining)
		for records: Dictionary in a._states.values():
			for r: Dictionary in records.values():
				if r.model.erase("spell_icon"): r.signature = Hash.digest(r.model)
				r.order = int(r.order); r.component = int(r.component); r.power = int(r.power); r.percentage = int(r.percentage); r.expires_ms = int(r.expires_ms); r.expires_fraction = int(r.expires_fraction)
				for part: Dictionary in r.get("portions",[]):
					part.end = int(part.end); part.fraction = int(part.fraction); part.level = int(part.level)
				if r.has("shield"): r.shield.starting = int(r.shield.starting); r.shield.remaining = int(r.shield.remaining)
				if r.has("periodic"):
					for key in ["level","fixed_raw","next_ms","next_fraction","sequence"]: r.periodic[key] = int(r.periodic[key])
		a._mod_revisions = packet.payload.mod_revisions.duplicate(); a._serial = int(packet.payload.serial); a._revision = int(packet.payload.revision)
		a.rebuild_index()
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link": return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported effect reconstruction phase.")

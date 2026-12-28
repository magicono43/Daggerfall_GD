extends RefCounted
## MAGIC equipment participant. These sources share the timed contribution
## owner (including suppression, capacities, native validation and TIME).
## A held spell's deadline is a maintenance event, never a new spell release.
const D = preload("res://scripts/magic/definitions.gd")
const Math = preload("res://scripts/rule/effect_health_math.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const CONTINUOUS := ["held","skill","absorption"]
const INTERVAL := 4 * 60000
const REROLL := 6 * 60 * 60000
var _owner: WeakRef
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func retire() -> void: pass
func core() -> RefCounted: return _owner.get_ref().core()
func fail() -> Dictionary: return {"ok":false,"kind":"required_equipment_power","reason":"This item cannot be equipped now."}

static func valid_field(p: Dictionary, field: String, n: Variant) -> bool:
	if field not in ["held-power","held-level","held-until","held-due","held-rest"]: return false
	if not p.powers.any(func(power): return power.trigger == "held"): return false
	return D.N.integer(n,0,{"held-power":1000000000,"held-level":1000000,"held-until":REROLL,"held-due":INTERVAL,"held-rest":14}[field])

func _definition(power: Dictionary) -> Dictionary:
	if power.trigger=="molag":
		return {"ok":true,"entry":{"effect":"fortify-strength","variant":"equipment"},"model":{"action":"fortify","attribute":"strength","cap_bonus":int(power.get("strength",0)),"stacking":"independent","dispellable":false,"timing_profile":{"clock":"calendar","unit_ms":60000,"alignment":"individual","simulated":"advance"}}}
	if power.trigger == "skill":
		return {"ok":true,"entry":{"effect":"enhances-dragonish","variant":"equipment"},"model":{"action":"skill","attribute":"dragonish","stacking":"independent","dispellable":false,"timing_profile":{"clock":"calendar","unit_ms":60000,"alignment":"shared","simulated":"advance"}}}
	var c := core()
	if power.trigger == "absorption":
		var ward: Dictionary = c.timed_effects.model("spell-absorption")
		if not ward.ok: return ward
		return {"ok":true,"entry":{"effect":"spell-absorption","variant":"equipment"},"model":ward.value}
	var spell: Dictionary = c.magic.definition(power.spell)
	if not spell.ok or spell.fingerprint != power.fingerprint: return fail()
	var entry: Dictionary = spell.spell.effects[0]
	var model: Dictionary = c.timed_effects.model(entry.effect)
	if not model.ok or model.value.action not in ["fortify","water-walking"]: return fail()
	return {"ok":true,"entry":entry,"model":model.value}

func valid_frozen(p: Dictionary, resources: Dictionary) -> bool:
	for power: Dictionary in p.powers:
		if power.trigger != "held": continue
		var model := _definition(power)
		if not model.ok: return false
		var amount := int(resources["held-power"])
		if not model.entry.settings.has("magnitude"): return amount == 1
		var level := int(resources["held-level"])
		var m: Dictionary = model.entry.settings.magnitude
		return Math.magnitude_bound(m,level) and amount >= Math.magnitude(m,level,m.base_min,m.plus_min) and amount <= Math.magnitude(m,level,m.base_max,m.plus_max)
	return false

func _roll(entry: Dictionary, level: int, progress: Dictionary) -> Dictionary:
	if not entry.settings.has("magnitude"): return {"ok":true,"amount":1}
	var m: Dictionary = entry.settings.magnitude
	if not Math.magnitude_bound(m,level): return fail()
	var h: RefCounted = core().health_effects
	if not progress.has("base"):
		var base: Dictionary = h._roll(int(m.base_min),int(m.base_max))
		if not base.ok: return base
		progress["base"] = base.value
	var plus: Dictionary = h._roll(int(m.plus_min),int(m.plus_max))
	if not plus.ok: return plus
	return {"ok":true,"amount":Math.magnitude(m,level,progress.base,plus.value)}

## Only genuine handoffs populate the source. Removing it freezes remaining
## maintenance/reroll time and magnitude on the individual possession.
func prepare(actor: String, incoming: Dictionary, changes: Dictionary, slot := "") -> Dictionary:
	var owner: RefCounted = _owner.get_ref()
	var c := core()
	var timed: RefCounted = c.timed_effects
	var affected: bool = incoming.get("state",{}).get("enchanted",false)
	for candidate: Dictionary in changes.values():
		if candidate.get("state",{}).get("enchanted",false): affected = true
	if not affected: return {"ok":true}
	var records: Dictionary = timed._states.get(actor,{}).duplicate(true)
	var now: int = c.calendar.query().timestamp
	var changed := false
	var already_active := false
	var roll := {}
	for id: String in records.keys():
		var r: Dictionary = records[id]
		if r.origin.kind != "equipment" or not changes.has(r.origin.item): continue
		var next: Dictionary = changes[r.origin.item]
		if next.state.equipped:
			# A slot move can displace another source but is not a new equip.
			if next.id == incoming.get("id"):
				already_active = true
				if r.origin.slot != slot:
					r.origin.slot = slot
					changed = true
			continue
		if r.origin.trigger == "held" and next.condition > 0:
			next.state.resources.merge({"held-power":int(r.power),"held-level":int(r.origin.level),"held-until":maxi(1,int(r.origin.reroll)-now),"held-due":maxi(1,int(r.expires_ms)-now),"held-rest":int(r.origin.rest)},true)
		records.erase(id)
		changed = true
	var order: int = timed._serial
	if not already_active and incoming.get("state",{}).get("enchanted",false):
		if not owner.validate(incoming): return fail()
		var profile: Dictionary = owner.profile(incoming.state.provenance.enchantment)
		for i in profile.powers.size():
			var power: Dictionary = profile.powers[i]
			if power.trigger not in CONTINUOUS: continue
			if order >= 9007199254740990 or records.size() >= 128 or now > Calendar.MAX-REROLL-1: return fail()
			var read := _definition(power)
			if not read.ok: return read
			var context: Dictionary = c.actors.magic_context(owner.items()._scope,actor,[read.model.school] if power.trigger == "held" else [])
			if not context.ok or not context.living: return fail()
			order += 1
			var key: String = owner.items().collections._key(incoming.id)
			var origin := {"kind":"equipment","bundle":"equipped-"+incoming.id.number+"-"+str(i),"level":int(context.level),"item":key,"power":profile.signature,"trigger":power.trigger}
			origin["slot"] = slot
			var id := "timed-"+str(order)
			var record := {"id":id,"order":order,"caster":actor,"spell":power.spell if power.trigger == "held" else incoming.state.provenance.enchantment,"component":i,"effect":read.entry.effect,"variant":read.entry.variant,"source":Hash.digest([key,profile.signature,i]),"power":0,"percentage":100,"origin":origin,"model":read.model,"signature":Hash.digest(read.model),"expires_ms":Calendar.MAX,"expires_fraction":0}
			match power.trigger:
				"skill": record.power = 15
				"absorption":
					record.power = 100
				"held":
					var calculated: int = int(power.equip_base)*(110-int(context.skills[read.model.school]))/100
					var cost := maxi(5,calculated)
					if incoming.condition <= cost: return fail()
					var resources: Dictionary = incoming.state.resources
					if resources.has("held-power"):
						record.power = int(resources["held-power"])
						origin.level = int(resources["held-level"])
					else:
						# Admission stays pure. Check the full magnitude envelope here
						# and assign the actual roll only on committed delivery.
						record.power = 1
						if read.entry.settings.has("magnitude"):
							var m: Dictionary = read.entry.settings.magnitude
							if not Math.magnitude_bound(m,int(context.level)): return fail()
							record.power = Math.magnitude(m,context.level,m.base_max,m.plus_max)
							roll = {"id":id,"entry":read.entry,"level":int(context.level)}
					origin["reroll"] = str(now+int(resources.get("held-until",REROLL)))
					origin["rest"] = int(resources.get("held-rest",0))
					record.expires_ms = now+int(resources.get("held-due",INTERVAL))
					for field in ["held-power","held-level","held-until","held-due","held-rest"]: resources.erase(field)
					incoming.condition -= cost
			records[id] = record
			changed = true
	var events := preload("res://scripts/magic/item_events.gd").apply(owner,actor,changes,records,order,now)
	if not events.ok: return fail()
	if not changed and order==events.serial: return {"ok":true}
	order = events.serial
	if not timed.ready() or not timed._change.is_empty() or not timed.fits_stats(actor,records): return fail()
	return {"ok":true,"state":{"records":records,"serial":order,"revision":timed._revision,"roll":roll}}

func complete(actor: String, operation: String, state: Dictionary) -> Dictionary:
	var timed: RefCounted = core().timed_effects
	# Last-condition payment can release new effects between admission
	# and cleanup. Rebase the removal on that committed projection once.
	if state.has("break_key") and state.revision!=timed._revision and not state.has("rebased"):
		var current: Dictionary = timed._states.get(actor,{}).duplicate(true)
		for id: String in current.keys():
			var o: Dictionary = current[id].origin
			if o.kind=="equipment" and o.item==state.break_key: current.erase(id)
		var serial: int = timed._serial
		for row: Dictionary in state.records.values():
			if row.order<=state.serial and row.origin.kind=="item-event" and row.origin.trigger=="breaks" and row.origin.number==core().items._possessions[state.break_key].id.number:
				for id: String in current.keys():
					if current[id].source==row.source: current.erase(id)
				serial += 1
				row.order = serial
				row.id = "timed-"+str(serial)
				row.origin.bundle = "event-"+str(serial)
				current[row.id] = row
		if current.size()>128 or serial>9007199254740990 or not timed.fits_stats(actor,current): return fail()
		state.records = current
		state.serial = serial
		state.rebased = true
	if not state.roll.is_empty():
		var decision := _roll(state.roll.entry,state.roll.level,state.roll)
		if not decision.ok: return decision
		state.records[state.roll.id].power = decision.amount
		state.roll = {}
	timed._serial = maxi(timed._serial,state.serial)
	return timed._publish(actor,state.records,operation)

## Natural expiry is neither a voluntary unequip nor a break. Keep released
## effects even when they came from this exact unit. Retain the projection
## only through acknowledgement of the CHAR modifier update.
func expire(owner: RefCounted, packet: Dictionary, work: Dictionary) -> Dictionary:
	var c := core()
	if owner!=c.items.utility or not owner.expiry_current(packet) or not is_same(work,owner._expiry.current) or work.phase!="powers": return fail()
	var timed: RefCounted = c.timed_effects
	var actor: String = work.transition.actor
	if not work.has("remaining"):
		var live: Dictionary = timed._states.get(actor,{})
		for id: String in live:
			var origin: Dictionary = live[id].origin
			if origin.kind!="equipment" or origin.item!=work.key: continue
			if not work.has("remaining"): work.remaining = live.duplicate(true)
			work.remaining.erase(id)
	if not work.has("remaining"): return {"ok":true}
	return timed._publish(actor,work.remaining,work.transition.operation)

func maintain(timed: RefCounted, packet: Dictionary, actor: String, work: Dictionary) -> Dictionary:
	var c := core()
	if c.timed_effects != timed or not timed._due_authorized(packet,false): return fail()
	var owner: RefCounted = _owner.get_ref()
	if not work.has("maintenance"):
		for id: String in timed._states.get(actor,{}):
			var r: Dictionary = timed._states[actor][id]
			if r.origin.kind != "equipment" or r.origin.trigger != "held" or int(r.expires_ms) > int(packet.timestamp): continue
			var source: Dictionary = c.items._possessions.get(r.origin.item,{})
			if source.is_empty() or not source.state.equipped or not owner.validate(source) or source.state.provenance.power != r.origin.power: return fail()
			if c.items.utility.expired(source): continue
			var next: Dictionary = r.duplicate(true)
			var now := int(packet.timestamp)
			next.expires_ms = now+INTERVAL
			var debit: bool = packet.reason == "eligible-simulation"
			if not debit:
				next.origin.rest = (int(r.origin.rest)+1)%15
				debit = next.origin.rest == 0
			if int(r.origin.reroll) <= now and (not debit or source.condition > 1):
				var p: Dictionary = owner.profile(source.state.provenance.enchantment)
				var model := _definition(p.powers[r.component])
				var context: Dictionary = c.actors.magic_context(packet.session,actor,[])
				if not model.ok or not context.ok: return fail()
				if not work.has("reroll"): work["reroll"] = {}
				var rolled := _roll(model.entry,context.level,work.reroll)
				if not rolled.ok: return rolled
				work.erase("reroll")
				next.power = rolled.amount
				next.origin.level = int(context.level)
				next.origin.reroll = str(now+REROLL)
			var operation := "held-"+Hash.digest([actor,id,now])
			work.maintenance = {"intent":{"session":packet.session,"operation":operation,"actor":actor,"id":source.id,"power":r.origin.power,"revision":source.revision,"amount":1,"outcome":operation},"next":next,"paid":not debit}
			break
	if not work.has("maintenance"): return {"ok":true,"applied":false}
	var step: Dictionary = work.maintenance
	if not step.paid:
		var paid: Dictionary = owner._pay(step.intent,func(): return {"ok":true})
		if not paid.ok: return paid
		step.paid = true
	if timed._states.get(actor,{}).has(step.next.id):
		var rows: Dictionary = timed._states[actor].duplicate(true)
		rows[step.next.id] = step.next
		var committed: Dictionary = timed._publish(actor,rows,step.intent.operation)
		if not committed.ok: return committed
	return {"ok":true,"applied":true}

func native_links(payloads: Dictionary) -> bool:
	var owner: RefCounted = _owner.get_ref()
	var items: Dictionary = payloads.get("base/item",{})
	var actors: Dictionary = items.get("native",{}).get("equipment",{}).get("actors",{})
	var sources := {}
	for record: Dictionary in items.get("possessions",[]):
		if not record.state.enchanted: continue
		if not record.state.resources.is_empty() and record.state.resources.keys().any(func(k): return k.begins_with("ready-day-")):
			var charged: Dictionary = owner.profile(record.state.provenance.enchantment)
			if not charged.ok or not owner.Resources.valid_at(charged,record.state.resources,int(payloads["base/time"].timestamp)): return false
		if not record.state.equipped: continue
		if not owner.validate(record) or record.state.resources.has("held-power") or record.condition <= 0: return false
		var key: String = owner.items().collections._key(record.id)
		var profile: Dictionary = owner.profile(record.state.provenance.enchantment)
		for i in profile.powers.size():
			var power: Dictionary = profile.powers[i]
			if power.trigger in CONTINUOUS or power.trigger=="molag": sources[Hash.digest([key,profile.signature,i])] = {"key":key,"signature":profile.signature,"index":i,"power":power,"id":record.id,"profile":record.state.provenance.enchantment}
	var states: Dictionary = payloads.get("base/active-effects",{}).get("states",{})
	for actor: String in states:
		for r: Dictionary in states[actor].values():
			if r.origin.kind != "equipment": continue
			var source: Dictionary = sources.get(r.source,{})
			var placement: Dictionary = actors.get(actor,{}).get("items",{}).get(r.origin.get("item",""),{})
			if source.is_empty() or placement.get("id") != source.id or placement.get("slot") != r.origin.get("slot"): return false
			if source.is_empty() or not actors.get(actor,{}).get("items",{}).has(source.key) or r.caster != actor or r.origin.item != source.key or r.origin.power != source.signature or r.component != source.index or r.origin.trigger != source.power.trigger: return false
			if r.origin.bundle != "equipped-"+source.id.number+"-"+str(source.index) or r.percentage != 100 or r.expires_fraction != 0: return false
			if source.power.trigger=="molag":
				if r.spell!=source.profile or r.model!=_definition({"trigger":"molag","strength":r.power}).model or r.effect!="fortify-strength" or r.variant!="equipment" or int(r.expires_ms)>int(payloads["base/time"].timestamp)+int(source.power.minutes)*60000: return false
				sources.erase(r.source)
				continue
			var definition := _definition(source.power)
			if not definition.ok or r.model != definition.model or r.effect != definition.entry.effect or r.variant != definition.entry.variant: return false
			if source.power.trigger == "held":
				if r.spell != source.power.spell or int(r.expires_ms) > int(payloads["base/time"].timestamp)+INTERVAL or int(r.origin.reroll) < int(r.expires_ms)-INTERVAL or int(r.origin.reroll) > int(payloads["base/time"].timestamp)+REROLL: return false
				if definition.entry.settings.has("magnitude"):
					var m: Dictionary = definition.entry.settings.magnitude
					if not Math.magnitude_bound(m,int(r.origin.level)) or int(r.power) < Math.magnitude(m,r.origin.level,m.base_min,m.plus_min) or int(r.power) > Math.magnitude(m,r.origin.level,m.base_max,m.plus_max): return false
			elif r.spell != source.profile or int(r.expires_ms) != Calendar.MAX or r.power != (15 if source.power.trigger == "skill" else 100): return false
			sources.erase(r.source)
	return sources.values().all(func(source): return source.power.trigger=="molag")

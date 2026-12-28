extends RefCounted
## One self-only released boon per physical unit and transition. No spell
## dispatch or condition mutation is reachable from a break callback.
const D = preload("res://scripts/magic/definitions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const TYPES := ["equipped","unequipped","breaks"]
static func valid(events: Variant) -> bool:
	if not events is Dictionary or events.is_empty(): return false
	for event in events:
		var rule: Variant = events[event]
		if event not in TYPES or not D.keys(rule,["attribute","amount","minutes"]) or rule.attribute not in ["agility","luck","personality"] or not D.N.integer(rule.amount,1,100) or not D.N.integer(rule.minutes,1,1440): return false
	return true

static func model(rule: Dictionary) -> Dictionary:
	return {"action":"fortify","attribute":rule.attribute,"cap_bonus":0,"stacking":"independent","dispellable":false,"warning_units":0,"timing_profile":{"clock":"calendar","unit_ms":60000,"alignment":"individual","simulated":"advance"}}

static func apply(owner: RefCounted, actor: String, changes: Dictionary, records: Dictionary, order: int, now: int) -> Dictionary:
	var keys := changes.keys()
	keys.sort()
	for key: String in keys:
		var unit: Dictionary = changes[key]
		if not unit.get("state",{}).get("enchanted",false): continue
		var before: Dictionary = owner.items()._possessions.get(key,{})
		if before.is_empty(): continue
		var event := "breaks" if unit.condition==0 and before.condition>0 else "equipped" if unit.state.equipped else "unequipped"
		if event!="breaks" and unit.state.equipped==before.state.equipped: continue
		var p: Dictionary = owner.profile(unit.state.provenance.enchantment)
		if not p.ok: return {"ok":false}
		if not p.events.has(event): continue
		var rule: Dictionary = p.events[event]
		var source := Hash.digest([actor,unit.id.number,p.signature,event])
		for id: String in records.keys():
			if records[id].origin.kind=="item-event" and records[id].source==source: records.erase(id)
		if records.size()>=128 or order>=9007199254740990 or now>=9223372036854775807-int(rule.minutes)*60000: return {"ok":false}
		order += 1
		var id := "timed-"+str(order)
		var spec := model(rule)
		var origin := {"kind":"item-event","bundle":"event-"+str(order),"trigger":event,"level":1,"number":unit.id.number}
		records[id] = {"id":id,"order":order,"caster":actor,"spell":p.id,"component":TYPES.find(event),"effect":"fortify-"+rule.attribute,"variant":"equipment","source":source,"power":int(rule.amount),"percentage":100,"origin":origin,"model":spec,"signature":Hash.digest(spec),"expires_ms":now+int(rule.minutes)*60000,"expires_fraction":0}
	return {"ok":true,"serial":order}

static func check(a: RefCounted, actor: String, r: Dictionary) -> bool:
	var o: Dictionary = r.origin
	if not D.keys(o,["kind","bundle","trigger","level","number"]) or o.trigger not in TYPES or o.level!=1 or o.bundle!="event-"+str(int(r.order)) or r.has("portions"): return false
	var items: RefCounted = a._core.get_ref().items
	if not items.collections._valid_id({"category":"item","number":o.number}): return false
	var p: Dictionary = items.enchantments.profile(r.spell)
	if not p.ok or not p.events.has(o.trigger) or r.caster!=actor or r.component!=TYPES.find(o.trigger) or r.percentage!=100 or r.expires_fraction!=0: return false
	var rule: Dictionary = p.events[o.trigger]
	return r.model==model(rule) and r.power==rule.amount and r.effect=="fortify-"+rule.attribute and r.variant=="equipment" and r.source==Hash.digest([actor,o.number,p.signature,o.trigger])

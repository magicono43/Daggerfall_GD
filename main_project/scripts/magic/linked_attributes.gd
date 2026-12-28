extends RefCounted
## Optional one-shot link admission. Both live rows use the same calendar
## deadline. No range polling, refreshed damage, or permanent drain ledger.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Clock = preload("res://scripts/time/calendar.gd")
const Data = preload("res://scripts/magic/definitions.gd")

static func model(profile: Dictionary) -> Dictionary:
	return {"action":"fortify","attribute":profile.attribute,"stacking":"independent","cap_bonus":0,"warning_units":0,"dispellable":false,"link":profile.link.duplicate(true),"timing_profile":{"clock":"calendar","unit_ms":60000,"alignment":"individual","simulated":"advance"}}

static func prepare(c: RefCounted, payload: Dictionary, p: Dictionary) -> Dictionary:
	var timed: RefCounted = c.timed_effects
	var rules: Dictionary = p.profile.link
	var now: int = c.calendar.committed_ms(p.session)
	var end: int = now+int(rules.minutes)*60000
	if p.caster!=c.player_actor or p.caster==p.target or not c.enemies.sensory_actor(p.session,p.target).ok or now<0 or end>=Clock.MAX: return {"ok":false}
	var ctx: Dictionary = c.casting.world.target_context(p.caster,p.target)
	if not ctx.ok or not ctx.poses.has(p.caster) or not ctx.poses.has(p.target) or ctx.poses[p.caster].position.distance_to(ctx.poses[p.target].position)>float(rules.metres): return {"ok":false}
	var victim: Dictionary = c.actors.attribute_projection(p.session,p.target,p.profile.attribute)
	var receiver: Dictionary = c.actors.attribute_projection(p.session,p.caster,p.profile.attribute)
	if not victim.ok or not receiver.ok or timed._serial>9007199254740987: return {"ok":false}
	var amount := mini(int(p.amount),mini(int(victim.raw)-1,int(receiver.cap)-int(receiver.raw)))
	if amount<=0 or victim.raw>victim.cap or receiver.raw<0: return {"ok":false}
	var order: int = timed._serial+1
	var rows := {}
	var shared := model(p.profile)
	var bundle := "link-"+str(order)
	var component: int = payload.selection.settings.effects.find(p.entry)
	if component<0: return {"ok":false}
	var source := Hash.digest([p.caster,p.target,p.entry.effect,bundle,amount,end])
	for actor: String in [p.target,p.caster]:
		var id := "timed-"+str(order)
		var origin := {"kind":"link","level":int(payload.power.level),"bundle":bundle,"victim":p.target,"negative":actor==p.target}
		var row := {"id":id,"order":order,"caster":p.caster,"spell":payload.selection.spell,"component":component,"effect":p.entry.effect,"variant":p.entry.variant,"source":source,"origin":origin,"power":amount,"percentage":100,"model":shared,"signature":Hash.digest(shared),"expires_ms":end,"expires_fraction":0}
		var records: Dictionary = timed._states.get(actor,{}).duplicate(true)
		if records.size()>=128: return {"ok":false}
		records[id] = row
		if not timed.fits_stats(actor,records): return {"ok":false}
		rows[actor] = records
		order += 1
	timed._serial = order-1
	return {"ok":true,"rows":rows,"amount":amount}

static func check(a: RefCounted, states: Dictionary, actor: String, row: Dictionary) -> bool:
	var o: Dictionary = row.origin
	if not Data.keys(o,["kind","level","bundle","victim","negative"]) or not Data.IDs.valid_id(o.victim) or not o.negative is bool or not o.bundle.begins_with("link-") or row.caster==o.victim: return false
	if actor!=(o.victim if o.negative else row.caster) or row.power<=0 or row.expires_fraction!=0 or row.percentage!=100: return false
	var first := int(row.order)-(0 if o.negative else 1)
	if o.bundle!="link-"+str(first): return false
	var peer: String = row.caster if o.negative else o.victim
	if not states.get(peer) is Dictionary: return false
	var other: Variant = states.get(peer,{}).get("timed-"+str(first+int(o.negative)))
	if not other is Dictionary or not other.get("origin") is Dictionary: return false
	for field in ["caster","source","component","spell","variant","model","effect","power","expires_ms"]:
		if other.get(field)!=row[field]: return false
	if other.origin!=o.merged({"negative":not o.negative},true): return false
	var c: RefCounted = a._core.get_ref()
	var spell: Dictionary = c.magic.definition(row.spell)
	if not spell.ok or row.component>=spell.spell.effects.size() or spell.spell.effects[row.component].effect!=row.effect or spell.spell.effects[row.component].variant!=row.variant: return false
	var read: Dictionary = c.actors.definitions.query("magic.attribute","profiles",row.effect)
	if not read.ok or not read.record.value.value.has("link") or model(read.record.value.value)!=row.model: return false
	return row.source==Hash.digest([row.caster,o.victim,row.effect,o.bundle,int(row.power),int(row.expires_ms)])

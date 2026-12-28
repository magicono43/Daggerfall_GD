extends RefCounted
## One live bonus per equipped Mace. Victim drain is ordinary repairable
## damage. Only the current paid component retains the two delivery cursors.
const Combat = preload("res://scripts/magic/artifact_combat.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Calendar = preload("res://scripts/time/calendar.gd")

static func run(owner: RefCounted, s: Dictionary, part: Dictionary, work: Dictionary) -> Dictionary:
	var c: RefCounted = owner.core()
	var r: Dictionary = s.request
	if work.has("result"): return work.result
	var item: Dictionary = work.item
	var cost: int = part.numeric.result.D0
	if not work.has("intent"):
		var key: String = c.items._id_key(item.id)
		var worn: Dictionary = c.items.equipment._actors.get(r.actor,{}).get("items",{}).get(key,{})
		if worn.is_empty() or r.actor==r.target or not item.state.equipped: return {"ok":true,"kind":"missing-wielder"}
		var saved := Combat.save(c,r.target,work)
		if not saved.ok: return saved
		if work.resisted: return {"ok":true,"kind":"resisted"}
		if cost>item.condition: return {"ok":true,"kind":"insufficient-condition"}
		for actor: String in [r.actor,r.target]:
			var boundary: Dictionary = c.provider.magic_actor_boundary({"session":r.session,"actor":actor})
			if not boundary.ok: return boundary
		var target: Dictionary = c.actors.vital_projection(r.session,r.target)
		var receiver: Dictionary = c.actors.vital_projection(r.session,r.actor)
		if not receiver.ok or not target.ok or receiver.zero_health or target.zero_health: return owner.fail()
		var operation: String = c.physical.child([s.id,part.id,"molag"])
		var entry: Dictionary = part.enchantment.profile.powers[0]
		var now: int = c.calendar.query().timestamp
		var duration := int(entry.minutes)*60000
		if now>=Calendar.MAX-duration: return owner.fail()
		work.pool = "magicka" if target.current.magicka>0 else "strength"
		if work.pool=="strength" and not work.has("requested"):
			var roll: Dictionary = c.health_effects._roll(1,6)
			if not roll.ok: return roll
			work.requested = roll.value
		elif work.pool=="magicka":
			work.requested = mini(cost,target.current.magicka)
			if receiver.maximum.magicka>1000000000-work.requested: return {"ok":true,"kind":"capacity-limit"}
		var t: RefCounted = c.timed_effects
		var records: Dictionary = t._states.get(r.actor,{}).duplicate(true)
		var bonus := {}
		for row: Dictionary in records.values():
			if row.origin.get("item")==key and row.origin.get("trigger")=="molag": bonus = row
		if bonus.is_empty():
			if records.size()>=128 or t._serial>=9007199254740990: return {"ok":true,"kind":"source-limit"}
			var order: int = t._serial+1
			var origin := {"kind":"equipment","bundle":"equipped-"+item.id.number+"-0","level":1,"item":key,"power":item.state.provenance.power,"trigger":"molag","slot":worn.slot,"overflow":0}
			bonus = {"id":"timed-"+str(order),"order":order,"caster":r.actor,"spell":item.state.provenance.enchantment,"component":0,"effect":"fortify-strength","variant":"equipment","source":Hash.digest([key,origin.power,0]),"power":0,"percentage":100,"origin":origin,"expires_fraction":0}
			records[bonus.id] = bonus
		bonus.expires_ms = now+duration
		work.start = bonus.power
		work.room = receiver.maximum.magicka-receiver.current.magicka
		work.records = records
		work.bonus = bonus
		work.target = r.target
		work.operation = operation
		_set_amount(owner,work,work.requested)
		if not t.fits_stats(r.actor,records): return {"ok":true,"kind":"numeric-limit"}
		work.intent = {"session":r.session,"actor":r.actor,"id":item.id,"power":item.state.provenance.power,"operation":operation,"outcome":operation,"amount":cost,"revision":item.revision}
		if work.pool=="magicka":
			work.drain = _request(target,r.actor,operation,"drain",work.requested)
		else:
			var id: String = "mace-"+item.id.number
			var origin := {"kind":"artifact","id":id,"profile":item.state.provenance.enchantment,"signature":item.state.provenance.power,"caster":r.actor,"label":"","bundle":id,"level":1}
			work.drain = {"session":r.session,"actor":r.target,"operation":operation,"source":id,"attribute":"strength","amount":work.requested,"healable":true,"ordinary":true,"dispellable":false,"origin":origin}
	var paid: Dictionary = owner._pay(work.intent,_deliver.bind(owner,work))
	if not paid.ok: return paid
	if paid.new_break:
		part.source_broken = true
		s.stop_attack = true
	work.result = {"ok":true,"kind":"molag","pool":work.pool,"requested":work.requested,"actual":work.loss,"cost":paid.applied,"broke":paid.new_break}
	return work.result

static func _set_amount(owner: RefCounted, work: Dictionary, amount: int) -> void:
	var b: Dictionary = work.bonus
	b.power = work.start+(amount if work.pool=="strength" else 0)
	b.model = owner.held._definition({"trigger":"molag","strength":b.power}).model
	b.signature = Hash.digest(b.model)

static func _request(v: Dictionary, actor: String, operation: String, action: String, amount: int) -> Dictionary:
	return {"session":v.session,"request":{"schema":"vital-intake-v1","session":v.session,"actor":v.actor,"caller":"magic-health","operation":operation,"content":v.content,"revision":v.revision,"action":action,"pool":"magicka","unit":"points","amount":amount,"attribution":{"source":actor,"cause":"molag","component":"strike"}}}

static func _deliver(owner: RefCounted, work: Dictionary) -> Dictionary:
	var c: RefCounted = owner.core()
	var t: RefCounted = c.timed_effects
	var actor: String = work.intent.actor
	if not work.has("loss"):
		if work.pool=="strength":
			var result: Dictionary = t.attribute_damage._execute(owner,work.drain,"damage")
			if not result.ok: return result
			var released: Dictionary = t.attribute_damage.release(owner,work.operation)
			if not released.ok: return released
			work.loss = result.actual
		else:
			var done: Dictionary = owner._deliver_strike(work.drain)
			if not done.ok: return done
			work.loss = work.drain.vital.applied
		_set_amount(owner,work,work.loss)
		if work.pool=="magicka": work.bonus.origin.overflow += maxi(0,work.loss-work.room)
	if work.loss==0: return {"ok":true}
	# Last-condition cleanup removes all equipment bonuses immediately.
	# The permanent loss and ordinary available magicka gain still settle.
	if not work.has("published") and work.item.condition>work.intent.amount:
		t._serial = maxi(t._serial,work.bonus.order)
		var published: Dictionary = t._publish(actor,work.records,work.operation)
		if not published.ok: return published
		work.published = true
	if work.pool=="magicka":
		if not work.has("gain"):
			var receiver: Dictionary = c.actors.vital_projection(work.intent.session,actor)
			if not receiver.ok: return receiver
			work.gain = _request(receiver,actor,work.operation+"-gain","recover",work.loss)
		return owner._deliver_strike(work.gain)
	return {"ok":true}

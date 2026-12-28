extends RefCounted
## MAGIC-030. COMBAT retains each work packet only in the current component.
## ITEM executes the paid callback even when the debit breaks the source.
const Math = preload("res://scripts/rule/effect_health_math.gd")

static func retaliation(team: String, damage: int) -> int:
	match team:
		"vermin","m2-vermin","spriggans","bears","tigers","spiders","scorpions": return 0
		"daedra": return damage/2
		"undead": return damage*2
	return damage

static func save(c: RefCounted, target: String, work: Dictionary) -> Dictionary:
	if work.has("resisted"): return {"ok":true}
	var loaded: Dictionary = c.health_effects._load()
	if not loaded.ok: return loaded
	var defender: Dictionary = c.actors.magic_defender(c.snapshot().session,target,c.health_effects._policy)
	if not defender.ok: return defender
	var policy: Dictionary = c.health_effects._policy.save
	var score := Math.save_score(defender,2,policy,0)
	if score.early:
		work.resisted = true
	else:
		var draw: Dictionary = c.health_effects._roll(1,100)
		if not draw.ok: return draw
		work.roll = draw.value
		work.resisted = Math.retained(score.score,draw.value,policy.margin)==0
	return {"ok":true}

static func reaction(items: RefCounted, s: Dictionary, part: Dictionary) -> Dictionary:
	var c: RefCounted = items.core()
	var r: Dictionary = s.request
	if not part.has("retaliation"):
		var rings: Array = items.equipped_artifacts(r.target,"namira")
		if rings.is_empty(): return {"ok":true,"kind":"explicit-none"}
		var team: Dictionary = {"ok":true,"team":"player"} if r.actor==c.player_actor else c.enemies.sensory_actor(r.session,r.actor,true)
		if not team.ok or c.enemies.quest.bound(r.actor): return {"ok":true,"kind":"ineligible-attacker"}
		var amount := retaliation(team.team,part.numeric.result.D0)
		if amount==0: return {"ok":true,"kind":"excluded-team"}
		for ring: Dictionary in rings:
			if ring.condition<amount: continue
			var source: Dictionary = items.items().inspect(r.session,ring.id)
			if not source.ok: return source
			part.retaliation = {"item":source.record,"amount":amount}
			break
		if not part.has("retaliation"): return {"ok":true,"kind":"insufficient-condition"}
	return damage(items,s,part,part.retaliation,true)

static func damage(items: RefCounted, s: Dictionary, part: Dictionary, work: Dictionary, reaction_phase := false) -> Dictionary:
	if work.has("result"): return work.result
	var c: RefCounted = items.core()
	var r: Dictionary = s.request
	var target: String = r.actor if reaction_phase else r.target
	var actor: String = r.target if reaction_phase else r.actor
	var kind := "namira" if reaction_phase else "razor"
	if not work.has("intent"):
		var v: Dictionary = c.actors.vital_projection(r.session,target)
		if not v.ok: return v
		if v.zero_health or c.enemies.quest.bound(target): return {"ok":true,"kind":"protected-or-dead"}
		if not reaction_phase:
			var saved := save(c,target,work)
			if not saved.ok: return saved
			if work.resisted: return {"ok":true,"kind":"resisted"}
			work.amount = v.current.health
		var record: Dictionary = work.item
		if record.condition<work.amount: return {"ok":true,"kind":"insufficient-condition"}
		var operation: String = c.physical.child([s.id,part.id,kind])
		work.intent = {"session":r.session,"actor":actor,"id":record.id,"power":record.state.provenance.power,"operation":operation,"outcome":operation,"amount":work.amount,"revision":record.revision}
		work.request = {"schema":"vital-intake-v1","session":r.session,"actor":target,"caller":"magic-health","operation":operation,"content":v.content,"revision":v.revision,"action":"damage","pool":"health","unit":"points","amount":work.amount,"attribution":{"source":actor,"cause":kind,"component":part.id}}
	var paid: Dictionary = items._pay(work.intent,items._deliver_strike.bind(work))
	if not paid.ok: return paid
	if paid.new_break and not reaction_phase:
		part.source_broken = true
		s.stop_attack = true
	work.result = {"ok":true,"kind":kind,"id":work.item.id,"cost":paid.applied,"broke":paid.new_break,"vital":work.vital.duplicate(true)}
	return work.result

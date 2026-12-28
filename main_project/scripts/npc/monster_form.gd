extends RefCounted
## MAGIC-030. Keep the source slot and ITEM loadout. Replace the live form
## under that same encounter only after CHAR and MOVE agree on admission.
## No other spawn, source assignment, loot, outfit or quest registration.

static func strike(items: RefCounted, s: Dictionary, part: Dictionary, state: Dictionary) -> Dictionary:
	var c: RefCounted = items.core()
	var npc: RefCounted = c.enemies
	if not c.physical._busy or not is_same(c.physical._targets.get(s.id),s) or not is_same(s.component,part) or not is_same(part.enchantment,state) or part.phase!="strike": return items.fail()
	var actor: String = s.request.target
	var scope: String = s.request.session
	var work: Dictionary = state.current
	if work.has("result"): return work.result
	if not work.has("applied"):
		var resident: Dictionary = npc._residents.get(npc._actors.get(actor,""),{})
		if resident.is_empty() or npc.quest.bound(actor) or resident.request.context=="quest-member": return {"ok":true,"kind":"protected-target"}
		if resident.has("form"): return {"ok":true,"kind":"already-transformed"}
		if npc._busy or not npc._sensory_current(scope,actor) or c.movement.falls.active.has(actor) or not c.magic._handoff.is_empty(): return {"ok":true,"kind":"incompatible-form-state"}
		npc._busy = true
		var applied := _change(c,resident,state)
		npc._busy = false
		if not applied.get("changed",false): return applied
		work.applied = applied
	if not work.has("rebound"):
		var ready: Dictionary = c.sensing.relevance.prepare(npc.sensory_roster(scope))
		if not ready.ok: return ready
		var grant: Dictionary = c.enemy_spells._prepare_grant(actor)
		if not grant.ok: return grant
		work.rebound = true
	if work.applied.lethal:
		if not work.has("terminal"): work.terminal = {"id":"wabbajack","Dp":1}
		var result: Dictionary = c.physical._health(s,work.terminal)
		if not result.ok: return result
	work.result = work.applied
	return work.result

static func _change(c: RefCounted, resident: Dictionary, state: Dictionary) -> Dictionary:
	var npc: RefCounted = c.enemies
	var actor: String = resident.actor
	var scope: String = resident.request.session
	var work: Dictionary = state.current
	var lease: Dictionary = c.enemy_random_source(npc,scope)
	if not lease.ok: return lease
	if not work.has("form"):
		var forms: Array = state.profile.powers[0].forms.duplicate()
		forms.erase(resident.request.archetype)
		var draw: Dictionary = lease.source.bounded(forms.size())
		if not draw.ok: return draw
		work.form = forms[draw.value]
	var read: Dictionary = npc._definition(work.form,"archetype")
	if not read.ok: return read
	var v: Dictionary = read.record.value
	var shape: Dictionary = npc._definition(v.body,"body")
	if not shape.ok: return shape
	var movement: Dictionary = c.actors.definitions.query("npc.movement","profiles",v.get("movement","stock"))
	if not movement.ok: return movement
	if not work.has("stats"):
		work.stats = {"archetype":v,"request":resident.request,"actor":actor,"assignment":{},"health":{},"player_level":resident.player_level}
	var assigned: Dictionary = npc._assign_stats(work.stats,lease)
	if not assigned.ok: return assigned
	var next: Dictionary = c.actors.prepare_form(npc,scope,actor,work.form,work.stats.assignment)
	if not next.ok: return {"ok":true,"kind":"incompatible-form-state","detail":next}
	var souls: RefCounted = c.object_spells.souls
	var marks: Dictionary = souls.prepare_form(actor,v,shape.record.value)
	if not marks.ok: return {"ok":true,"kind":"incompatible-soul","form":work.form}
	var placed: Dictionary = npc.placement.change_form(npc,actor,shape.record.value,movement.record.value.surface)
	if not placed.ok: return {"ok":true,"kind":"incompatible-placement","form":work.form,"detail":placed}
	# Invalidate old body and template caches. Form-specific windups end.
	# Already released flights stay independent of the changed caster.
	resident.available = false
	npc._forget_runtime_actor(actor)
	c.sensing.actor_unavailable(npc,scope,actor,"transformed")
	c.movement.form_changed(npc,scope,actor)
	c.combat.actor_unavailable(npc,scope,actor)
	c.enemy_spells.actor_unavailable(scope,actor)
	c.casting.npc_removed(npc,scope,actor)
	resident.form = {"id":work.form,"power":state.profile.id}
	resident.archetype = v
	resident.definition = read.record.identity
	resident.assignment = work.stats.assignment
	resident.body = shape.record.value
	c.actors.publish_form(npc,actor,next.entry)
	souls.publish_form(npc,actor,marks)
	npc._visual_revision += 1
	resident.available = true
	return {"ok":true,"kind":"transformed","changed":true,"form":work.form,"deficit":next.deficit,"lethal":next.lethal,"cost":0}

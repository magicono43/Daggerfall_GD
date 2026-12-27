extends RefCounted
## Fixed domain calls. No command can select a method or a script.
var core: WeakRef
var shell: WeakRef

func _init(owner: RefCounted) -> void:
	core = weakref(owner)

func issuer(giver: String) -> Dictionary:
	return core.get_ref().placed_people.quest_person(giver)

## A stable request explicitly names the issuer. Legacy zero remains unset.
func authorized(person: Dictionary, faction: Variant) -> bool:
	if person.is_empty(): return false
	if faction is int:
		if person.get("faction")!=faction: return false
		if not person.has("affiliation"): return true
		if faction==0: return person.affiliation.get("classic_unset",false)
		var defs: RefCounted = core.get_ref().actors.definitions
		var mapped := preload("res://scripts/fact/catalog.gd").read(defs,defs.content_ticket(),"alias",faction)
		return mapped.ok and mapped.id==person.affiliation.id
	var binding: Dictionary = person.get("affiliation",{})
	return binding.get("ok",false) and binding.id==faction

func issuer_matches(request: Dictionary, person: Dictionary) -> bool:
	var guild: Dictionary = request.get("guild",{})
	if guild.is_empty(): return authorized(person,request.faction)
	return guild.actor==request.giver and guild.target==request.faction and authorized(person,guild.speaker)

func faction_input(request: Dictionary, reaction: bool) -> Dictionary:
	var c: RefCounted = core.get_ref()
	var person := issuer(request.giver)
	if not issuer_matches(request,person): return {"ok":false}
	if reaction:
		if not person.get("loaded",false): return {"ok":false}
		return c.factions.reaction(c.gates.session,person.get("affiliation",{}))
	var target: Variant = request.faction
	if target is int:
		var defs: RefCounted = c.actors.definitions
		var mapped := preload("res://scripts/fact/catalog.gd").read(defs,defs.content_ticket(),"alias",target)
		if not mapped.ok: return {"ok":false}
		target = mapped.id
	if target=="": return {"ok":false}
	return c.factions.standing(c.gates.session,target)

func context(request: Dictionary, policy: Dictionary, now: int) -> String:
	if request.offer.has("social") or request.offer.has("guild_job"):
		var runtime: RefCounted = core.get_ref().quests
		return runtime.social.reason(request) if runtime.ports==self else "unauthorized"
	if request.offer.has("invitation") and policy.giver=="giverless" and request.giver=="" and request.faction==0 and request.prerequisites.is_empty():
		var c: RefCounted = core.get_ref()
		return "ready" if c.factions.membership.recruitment.authorized(c.quests,request,false) else "invitation_deferred"
	# Other offers and prerequisites require their own bindings.
	if not request.offer.is_empty() or not request.prerequisites.is_empty(): return "unavailable_context"
	if request.giver.is_empty():
		return "ready" if policy.giver=="giverless" and request.faction is int and request.faction==0 else "missing_giver"
	var person := issuer(request.giver)
	if not authorized(person,request.faction): return "invalid_giver"
	if person.loaded or policy.attachment=="deferred": return "ready"
	return "waiting" if policy.attachment=="wait" and request.wait else "unloaded"

func handler(command: String) -> bool:
	var c: RefCounted = core.get_ref()
	if command.substr(7) in preload("res://scripts/quest/command_registry.gd").LOCAL: return true
	match command:
		"@quest:has-item","@quest:has-category": return c.items!=null
		"@quest:permanent","@quest:forfeit","@quest:used","@quest:recovered","@quest:dropped","@quest:carrying":
			return c.items!=null and c.items.quest!=null
		"@quest:hide","@quest:show","@quest:mute","@quest:unmute","@quest:move-person","@quest:clicked":
			return c.placed_people!=null
		"@quest:present","@quest:enter","@quest:exit","@quest:present-type","@quest:enter-type","@quest:exit-type":
			return c.world!=null and c.world.spatial!=null
	return supports(command)

func supports(command: String) -> bool:
	if command in ["@quest:weather","@quest:cast","@quest:transport"]:
		var c: RefCounted = core.get_ref()
		if c.quests.ports!=self: return false
		if command=="@quest:cast": return c.magic!=null and c.casting!=null and c.casting._core.get_ref()==c
		if c.climate==null or c.climate._core.get_ref()!=c or c.world==null or c.world.spatial==null: return false
		return command=="@quest:weather" or (c.provider.has_method("quest_transfer") and c.world.crossing!=null and c.world.crossing._shell!=null and c.world.crossing.shell()!=null and c.world.discovery!=null and c.placement!=null)
	if command=="@quest:reward":
		var c = core.get_ref()
		return c.items!=null and c.items.quest!=null and c.factions!=null and c.factions.current(c.gates.session) and c.quests.ports==self
	if command in ["@quest:standing","@quest:reaction","@quest:power","@quest:political","@quest:regional","@quest:transition"]:
		var c: RefCounted = core.get_ref()
		return c.factions!=null and c.factions.current(c.gates.session)
	if command=="cleanup-members": return core.get_ref().quest_members!=null and core.get_ref().quests.sites.participant()==core.get_ref().quest_members
	if command in ["@quest:give","@quest:deliver","cleanup-item"]: return core.get_ref().items!=null and core.get_ref().items.quest!=null
	if command in ["cleanup-site","@quest:reveal"]: return core.get_ref().world.discovery!=null
	return command in ["@quest:say","@quest:prompt","@quest:promptmulti","@quest:notice"] and shell!=null and shell.get_ref()!=null

func resource(value: Dictionary) -> bool:
	if value.kind=="foe" and value.has("bound"):
		var c: RefCounted = core.get_ref()
		if c.quest_members==null or c.quests.sites.participant()!=c.quest_members or not c.corpses.quest_provider(c.quests,c.gates.session): return false
		var defs: RefCounted = c.actors.definitions
		var enemy: Dictionary = defs.query("npc.archetypes","catalog",value.bound.archetype)
		if not enemy.ok: return false
		var policy: Dictionary = defs.query("combat.corpses","profiles",enemy.record.value.get("corpse",""))
		return policy.ok and c.corpses.supports_quest_work(policy.record.value.work)
	if value.kind=="item": return value.has("bound") and supports("cleanup-item")
	if value.kind=="person" and value.has("bound"): return core.get_ref().placed_people!=null
	if value.kind=="place":
		if value.get("site",{}).is_empty(): return false
		for link: Dictionary in value.site.get("links",{}).values():
			if link.slots.any(func(s):return s.get("replace",false)) and core.get_ref().quests.sites.participant()==null: return false
		return true
	return value.kind in ["variable","global","clock","every"] or (value.kind=="person" and value.get("selector")=="giver")

func update_resources(state: Dictionary, model: Dictionary) -> bool:
	# Only on an already awake pass. Unload and scoped hide/mute do not
	# invalidate an assignment. Never select a second actor on retry.
	var c: RefCounted = core.get_ref()
	for role: String in state.actors:
		var binding: Dictionary = model.resources[role].get("bound",{})
		if binding.is_empty(): continue
		var id: String = state.actors[role]
		if not c.placed_people.people.has(id) or c.placed_people.changes.has(id): return false
		if binding.has("successor") and c.placed_people._replacements.get(state.instance,{}).get("actor")!=id: return false
	for role: String in state.objects:
		if not c.items.quest.known(state.instance,role,state.objects[role]): return false
	return true

func predicate(scope: String, arg: Dictionary, minimum: int) -> Dictionary:
	return core.get_ref().items.quest_units(scope,arg.type,arg.value,minimum)

## A reply must identify the operation and the session that requested it.
## An unrecognized response never supplies permission to issue another write.
static func decision(op: Dictionary, result: Dictionary) -> String:
	if result.get("id")!=op.id or result.get("session")!=op.session: return "uncertain"
	if op.get("command")=="@quest:transport" and result.get("kind") in ["pending","refused"]: return result.kind
	if op.get("command")=="@quest:reward" and result.get("kind") in ["waiting","unpaid","confirm"] and not result.has("receipt"): return result.kind
	if result.get("kind")=="rejected" and not result.has("receipt"): return "rejected"
	if result.get("kind")!="committed": return "uncertain"
	if op.get("command") in ["@quest:give","@quest:deliver","@quest:reward"] and result.get("receipt")==null: return "uncertain"
	return "committed"

func available(work: Dictionary) -> bool:
	if work.kind=="uncertain" and not can_reconcile(work): return false
	if work.phase=="cleanup": return supports("cleanup-"+work.owner)
	var command: String = work.get("command","")
	if command in ["@quest:transport","@quest:weather","@quest:cast","@quest:reward","@quest:give","@quest:deliver","@quest:say","@quest:prompt","@quest:promptmulti","@quest:notice","@quest:reveal"]: return supports(command)
	return true

func can_reconcile(work: Dictionary) -> bool:
	return work.get("command") in ["@quest:transport","@quest:reward","@quest:give","@quest:deliver","@quest:reveal"] or work.get("owner") in ["site","item","members"]

func disposition(_id: int) -> bool:
	var c: RefCounted = core.get_ref()
	var q: RefCounted = c.quests._instances.get(_id)
	if q==null or q.state.sites.is_empty(): return true
	if c.world.crossing.busy() or not c.quests.deaths.settled(q): return false
	for key: Array in c.enemies.quest.unfinished:
		if key[0]==_id: return false
	return true

func effect(operation: Dictionary, _reconcile: bool) -> Dictionary:
	if operation.command=="@quest:transport":
		var c: RefCounted = core.get_ref()
		if _reconcile: return c.world.crossing.quest_result(c.quests,operation)
		return c.provider.quest_transfer(c.quests,operation)
	if operation.command=="@quest:reward": return _reward(operation,_reconcile)
	if operation.command in ["@quest:give","@quest:deliver"]:
		var c: RefCounted = core.get_ref()
		return c.items.quest.effect(c.quests,operation,_reconcile)
	if operation.command=="@quest:reveal":
		var c: RefCounted = core.get_ref()
		return c.world.discovery.quest_disclosure(c.quests,operation,_reconcile)
	var refusal := {"id":operation.id,"session":operation.session,"kind":"rejected"}
	if _reconcile: return {"kind":"uncertain"}
	if operation.has("delivery"):
		var delivery: RefCounted = operation.delivery.get_ref()
		if delivery==null or not supports(operation.command) or not delivery.enqueue(operation): return refusal
		return {"id":operation.id,"session":operation.session,"kind":"committed"}
	return refusal

func _reward(op: Dictionary, reconcile: bool) -> Dictionary:
	var c = core.get_ref()
	var r = c.quests
	if not r.rewards.authorized(op): return {}
	var reply := {"session":op.session,"id":op.id,"kind":"rejected"}
	var result: Dictionary
	match op.entry.verb:
		"item": result = c.items.quest.rewards.apply(r,op,reconcile)
		"gold","pay": result = r.rewards.economy.post(op,reconcile)
		"standing": result = c.factions.quest_change(r,op,reconcile)
		_: return reply
	if result.get("committed",false):
		reply.kind = "committed"
		reply.receipt = result
	elif reconcile and result.get("kind")!="absent": return {}
	elif result.get("kind") in ["access","admission_rejected","stale_world_access"]:
		reply.kind = "waiting"
		reply.reason = result.kind
	elif result.get("kind")=="insufficient_funds" and op.entry.verb=="pay": reply.kind = "unpaid"
	elif result.get("kind")=="confirm":
		reply.kind = "confirm"
		reply.quote = result.quote
	r.rewards.attest(op,reply)
	return reply

func reward_matches(op: Dictionary, receipt: Dictionary) -> bool:
	var c = core.get_ref()
	if op.entry.verb=="standing":
		var prior: Dictionary = c.factions._pending.get(op.packet.sequence,{})
		return prior.get("request")==op.packet and prior.result.merged({"committed":true})==receipt
	var posted: Dictionary = c.items.quest.rewards.deliveries.get(op.id,{})
	return posted.get("input")==op and posted.result==receipt

func release_reward(op: Dictionary, receipt: Dictionary) -> bool:
	var c = core.get_ref()
	if not c.quests.rewards.consuming(op) or not reward_matches(op,receipt): return false
	if op.entry.verb=="standing": return c.factions.acknowledge(c.provider,op.session,op.packet.sequence)
	return c.items.quest.rewards.acknowledge(op,receipt)

func release(_receipt: Dictionary) -> void:
	core.get_ref().items.quest.release(_receipt)

func compatible_work(work: Dictionary) -> bool:
	# Stock Say is synchronous and never reports an ambiguous commit.
	return work.kind=="rejected" or (work.kind=="uncertain" and can_reconcile(work))

func compatible_cleanup(work: Dictionary) -> bool:
	return work.owner in ["site","item","members"] and supports("cleanup-"+work.owner)

func compatible(_receipt: Dictionary) -> bool:
	return core.get_ref().items.quest.compatible(_receipt)

func cleanup(_op: Dictionary, _reconcile: bool) -> Dictionary:
	if _op.owner=="members":
		var c: RefCounted = core.get_ref()
		var ok: bool = c.quest_members.cleanup(c.quests,_op)
		return {"id":_op.id,"session":_op.session,"kind":"committed" if ok else "rejected"}
	if _op.owner=="item":
		var c: RefCounted = core.get_ref()
		var ok: bool = c.items.quest.cleanup(c.quests,_op)
		return {"id":_op.id,"session":_op.session,"kind":"committed" if ok else "rejected"}
	if _op.owner=="site":
		var c: RefCounted = core.get_ref()
		return c.world.discovery.quest_disclosure(c.quests,_op,_reconcile)
	return {"id":_op.id,"session":_op.session,"kind":"uncertain" if _reconcile else "rejected"}

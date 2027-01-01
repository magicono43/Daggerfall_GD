extends "res://tests/physical_settlement_cases.gd"
## Reuse real owner/geometry/content composition, replace historical-ledger course.
var received := []
var old_contact := {}
var old_vital := {}
var armed: RefCounted

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	if fixture.get("armed_only",false):
		armed = load("res://tests/armed_enemy_cases.gd").new()
	return await super.run(shell,fixture)

func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	if armed != null: armed.configure(self,root)

func complete_player_entry(shell: Control) -> bool:
	# Recovery retires the failed session. Capture the original binding
	# rejection before the generic absent state replaces it.
	var observe := func(_previous: Dictionary, current: Dictionary, reason: String):
		if current.phase == "replacement" and not observations.has("entry_failure"): observations.entry_failure = reason
	core.state_changed.connect(observe)
	var ready := super.complete_player_entry(shell)
	core.state_changed.disconnect(observe)
	return ready

func on_component(event: Dictionary) -> void: received.append(event.duplicate(true))
func strike() -> Dictionary:
	received.clear()
	var admitted: Dictionary = combat.admit("left")
	if not admitted.ok: return admitted
	var value := update(1000000000)
	if value.ok and not attack().is_empty(): value = update(1000000000)
	return value
func drain_finished(label: String) -> void:
	for name in ["_attacks","_targets","_issued","_costs","_practice","_wear_issued","_impulse_issued","_cue_results"]:
		check(label+" released "+name,0,physical.get(name).size())
	check(label+" CHAR costs released",0,core.actors._actors.player.record.get("combat",{}).get("attacks",{}).size())
	check(label+" player timeline released",0,combat._receipts.size())
	check(label+" player current timeline cleared",true,attack().is_empty())
	check(label+" wear receipts released",0,core.items.condition._combat_requests.size())
	check(label+" movement receipts released",0,core.movement._impulse_receipts.size())
	check(label+" AV decisions released",0,shell_owner.combat_feedback.decisions.size())
func release_effect_requests() -> void:
	for r: Dictionary in effects.issued.values().duplicate():
		var out: Dictionary = core.actors.release_vital(effects,r)
		if out.ok: effects.issued.erase(r.operation)

func check_miss_swing() -> void:
	# update() pauses the course between scripted intervals. Present this
	# marker while eligible, just as the ordinary unpaused view would.
	var gameplay_draws := combat_draws()
	var id := "swing:"+str(attack().get("id"))
	var audio: Node = shell_owner.local_audio
	core.gates.release(clock_hold,"player-course")
	var submitted: int = audio.submissions
	shell_owner.combat_feedback._process(0.0)
	check("miss swing reaches existing AV consumer",id,shell_owner.combat_feedback._swing_id)
	var contacted: bool = not received.is_empty() and received.back().attack == attack().id
	var source := id
	if contacted:
		var event: Dictionary = received.back()
		source = JSON.stringify([event.operation,event.component.id,event.target])+":impact"
		check("contact consumed free swing",[submitted,false],[audio.submissions,audio.voices.has(id)])
	else:
		submitted = audio.submissions
	var voice: Dictionary = audio.voices.get(source,{})
	check("miss swing has actual playback node",true,voice.get("started",false) and is_instance_valid(voice.get("node")))
	var av_state: int = shell_owner.combat_feedback._rng.state
	shell_owner.combat_feedback._process(0.0)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	check("duplicate presentation does not choose another cue",av_state,shell_owner.combat_feedback._rng.state)
	check("duplicate presentation does not submit another cue",submitted,audio.submissions)
	check("audio does not draw gameplay randomness",gameplay_draws,combat_draws())

func focused_actor_feedback(shell: Control) -> void:
	# Two current owner outcomes only; no retention/stress series or broad matrix.
	physical.component_settled.connect(on_component)
	check("focused actor ready",true,combat.request_ready().ok)
	var blade: Dictionary = grant("dfu-item-113").record
	check("focused actor weapon",true,execute(blade,"equip","right-hand").ok)
	for tick in 3: update(1000000000)
	for kind: String in ["ordinary","miss"]:
		clear_actors(); received.clear()
		var actor := spawn(kind)
		check("focused real target "+kind,true,actor.ok)
		if not actor.ok: return
		await shell.get_tree().physics_frame
		shell_owner.enemy_visuals.synchronize()
		var health_before := health(actor.actor); var fatigue_before := fatigue()
		var submitted: int = shell_owner.local_audio.submissions
		check("focused admitted "+kind,true,combat.admit("left").ok)
		check("focused reaches commitment "+kind,true,update(600000000).ok)
		check("one real component "+kind,1,received.size())
		if received.size() != 1: return
		check("settled physical loss "+kind,12 if kind == "ordinary" else 0,received[0].component.actual_loss)
		check("real health accounting "+kind,12 if kind == "ordinary" else 0,health_before-health(actor.actor))
		check("committed cue playback "+kind,true,shell_owner.local_audio.submissions > submitted)
		var after: int = shell_owner.local_audio.submissions
		shell_owner.combat_feedback.present(received[0]); shell_owner.combat_feedback.present(received[0])
		check("duplicate actor feedback cannot replay "+kind,after,shell_owner.local_audio.submissions)
		if kind == "miss": check_miss_swing()
		var draws := combat_draws(); var current: Dictionary = attack()
		for frame in 5: combat.presentation()
		check("render observation is side-effect free "+kind,true,combat_draws() == draws and preload("res://scripts/data/actor_input_formats.gd").equal_input(current,attack()))
		check("focused recovery "+kind,true,update(1000000000).ok)
		check("once-only fatigue "+kind,11,fatigue_before-fatigue())
		drain_finished("focused "+kind)
		if DisplayServer.get_name() != "headless": await capture(shell,"ph-actor-"+kind)
	physical.component_settled.disconnect(on_component)
	clear_actors()
func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	physical = core.physical
	core.enemies.placement.assembly = contact_course
	if armed != null:
		await armed.exercise(self,shell)
		return terminal(fixture)
	if fixture.get("cleave_only",false):
		await preload("res://tests/melee_contact_checks.gd").new().run(self,shell)
		return terminal(fixture)
	if fixture.get("combat_feedback_only",false):
		await focused_actor_feedback(shell)
		return terminal(fixture)
	if fixture.get("transient_pools",false):
		await pool_depletion_lifetime()
		return terminal(fixture)
	physical.component_settled.connect(on_component)
	var actor := spawn()
	check("transient real NPC constructed",true,actor.ok)
	if not actor.ok: return terminal(fixture)
	await shell.get_tree().physics_frame
	shell_owner.enemy_visuals.synchronize()
	check("transient ready through owner",true,combat.request_ready().ok)
	var blade: Dictionary = grant("dfu-item-113").record
	check("transient real weapon equipped",true,execute(blade,"equip","right-hand").ok)
	for index in 3: update(1000000000)
	for fault in ["","after_cost","after_practice","after_numeric","after_payload","after_wear","after_strike","after_health_commit","after_wear_commit","after_physical","after_reaction"]:
		var before := health(actor.actor); var fatigue_before := fatigue(); var practice_before := player_practice()
		if not fault.is_empty(): physical.faults[fault] = true
		var value := strike()
		if not fault.is_empty():
			check("transient failure retained "+fault,false,value.ok)
			if fault == "after_health_commit":
				old_contact = physical._targets.values()[0].request.duplicate(true)
				old_vital = physical._issued.values()[0].duplicate(true)
			var draws := combat_draws()
			value = retry_swing()
			check("transient retry succeeds "+fault,true,value.ok)
			if value.ok and not attack().is_empty(): value = update(1000000000)
			physical.faults.erase(fault)
		check("transient strike settled "+fault,true,value.ok)
		if not value.ok: observations.failure = value; return terminal(fixture)
		check("transient exact health/fatigue/practice "+fault,[12,11,1],[before-health(actor.actor),fatigue_before-fatigue(),player_practice()-practice_before])
		check("transient feedback event once "+fault,1,received.size())
		drain_finished("strike "+fault)
		var draws_after := combat_draws(); var health_after := health(actor.actor)
		core.gates.release(clock_hold,"player-course")
		var duplicate: Dictionary = combat.advance(last_packet)
		clock_hold = core.gates.acquire("player-course","",["simulation"])
		check("transient exact packet retry has no effects "+fault,[true,draws_after,health_after],[duplicate.ok,combat_draws(),health(actor.actor)])
	clear_actors()
	var miss := spawn("miss")
	check("transient miss target constructed",true,miss.ok)
	if not miss.ok: return terminal(fixture)
	# Eleven simulated fights ran without a render. Release their one-shots
	# before testing playback in a fresh encounter with a finite voice budget.
	for id: String in shell_owner.local_audio.voices.keys():
		if not shell_owner.local_audio.voices[id].ongoing: shell_owner.local_audio.stop_source(id)
	check("miss audio probe admits",true,combat.admit("left").ok)
	check("miss audio probe reaches marker",true,update(600000000).ok and attack().get("marker",false))
	check_miss_swing()
	if DisplayServer.get_name() != "headless": await capture(shell,"transient-miss-feedback")
	check("miss audio timeline completes",true,update(1000000000).ok)
	shell_owner.combat_feedback.resource_failure("controlled-required-art",{"required":true},{"ok":false,"kind":"controlled-missing-required-art"})
	shell_owner.combat_feedback.release_operation("controlled-completed-operation")
	check("required AV recovery keeps one useful diagnostic",true,shell_owner.combat_feedback.diagnostics.has("required-recovery") and shell_owner.combat_feedback._required_hold != 0)
	shell_owner.combat_feedback.retire(scope)
	check("AV recovery cleanup preserves independent clock hold",true,not core.gates.simulation() and shell_owner.combat_feedback._required_hold == 0)
	var started := Time.get_ticks_usec()
	var failures := []
	var misses := 0
	for index in 4200:
		if index%100 == 0:
			check("miss series owner fatigue refill "+str(index),true,effects.apply("player","recover","fatigue",1000000000).ok); release_effect_requests()
			await shell.get_tree().process_frame
		var value := strike()
		if not value.ok: failures.append({"index":index,"result":value}); break
		if received.size() == 1 and received[0].component.kind == "miss": misses += 1
		if not physical._targets.is_empty() or not physical._attacks.is_empty() or not combat._receipts.is_empty(): failures.append({"index":index,"kind":"history"}); break
	check("4200 real misses settle without retained collections",[],failures)
	check("4200 real misses still publish feedback events",4200,misses)
	check("missed attacks do not damage",200,health(miss.actor))
	drain_finished("miss series")
	observations.miss_series = {"count":misses,"usec":Time.get_ticks_usec()-started,"controlled":"Missing effect/restriction providers, authored deterministic armor; real combat/CHAR/ITEM/CORE/RULE/RNG/geometry"}
	check("released old health request rejects",false,core.actors.vital_intake(physical,old_vital).ok)
	var cancelled_fatigue := fatigue()
	check("pre-marker interruption admits",true,combat.admit("left").ok)
	combat.cancel("controlled-before-marker")
	check("pre-marker interruption costs nothing",cancelled_fatigue,fatigue())
	drain_finished("pre-marker interruption")
	clear_actors()
	var pair_a := spawn(); var pair_b := spawn()
	check("multi-target real actors constructed",true,pair_a.ok and pair_b.ok)
	await shell.get_tree().physics_frame
	var paired := strike()
	check("multi-target strike completes",true,paired.ok)
	check("multi-target each damaged once",[188,188],[health(pair_a.actor),health(pair_b.actor)])
	check("multi-target each receives feedback",2,received.size())
	drain_finished("multi-target")
	clear_actors()
	var reactive := spawn("reaction")
	await shell.get_tree().physics_frame
	effects.lose_ack = true
	var phased := strike()
	check("lost effect acknowledgement retains work",false,phased.ok)
	check("effect delivery receipt remains while needed",1,effects.phase_receipts.size())
	effects.lose_ack = false
	phased = retry_swing()
	if phased.ok and not attack().is_empty(): phased = update(1000000000)
	check("effect retry completes without extra damage",[true,188],[phased.ok,health(reactive.actor)])
	check("completed effect delivery receipt released",0,effects.phase_receipts.size())
	drain_finished("effect")
	effects.lose_release = true
	phased = strike()
	check("failed required release retains completed contact",[false,1,1],[phased.ok,physical._targets.size(),effects.phase_receipts.size()])
	effects.lose_release = false
	phased = retry_swing()
	if phased.ok and not attack().is_empty(): phased = update(1000000000)
	check("release retry does not repeat damage",[true,176],[phased.ok,health(reactive.actor)])
	drain_finished("release retry")
	effects.malformed_release = true
	phased = strike()
	check("malformed release cannot discard work",[false,1],[phased.ok,physical._targets.size()])
	effects.malformed_release = false
	phased = retry_swing()
	if phased.ok and not attack().is_empty(): phased = update(1000000000)
	check("corrected release does not repeat damage",[true,164],[phased.ok,health(reactive.actor)])
	drain_finished("corrected release")
	clear_actors()
	await exhaustion_lifetime(shell,blade)
	check("removed actors leave no effect cadence",0,physical._frequency.size())
	check("cadence retirement has no completed history",0,physical._frequency_retirement.size())
	var break_a := spawn(); var break_b := spawn()
	await shell.get_tree().physics_frame
	var fragile: Dictionary = grant("dfu-item-113","player",1,1).record
	check("fragile real source equips",true,execute(fragile,"equip","right-hand").ok)
	for index in 3: update(1000000000)
	var breaking := strike()
	check("break settles current target and skips later target",[true,188,200],[breaking.ok,health(break_a.actor),health(break_b.actor)])
	check("break leaves actual unusable unequipped item",[0,false],[inspect(fragile).condition,inspect(fragile).state.equipped])
	check("break delivery episode removed",0,core.items.condition._episodes.size())
	check("wear selection index does not retain processed items",0,core.items.condition._profiles.size())
	drain_finished("broken source")
	clear_actors()
	effects.prevention = "success"
	for index in 3:
		var saved: Dictionary = effects.apply("player","damage","health",1000000000)
		check("repeated prevention survives "+str(index),"prevented",saved.get("phase"))
		release_effect_requests()
		check("completed prevention event removed "+str(index),0,core.actors._actors.player.record.lethal.count)
		check("old prevention intake cannot reroll "+str(index),0,core.actors._actors.player.record.lethal.events.size())
	effects.prevention = "none"
	var killed: Dictionary = effects.apply("player","damage","health",1000000000)
	check("real player death commits","dead",killed.get("phase"))
	release_effect_requests()
	check("dead player keeps only compact death fact","lethal-state-v2",core.actors._actors.player.record.lethal.schema)
	check("compact death validates",true,core.actors.lethal.valid(core.actors._actors.player.record))
	check("return retires old combat","Succeeded",core.request({"id":"transient-return","mode":"return","origin":scope}).kind)
	core.request({"id":"transient-replacement","mode":"new","origin":""})
	check("retired contact cannot affect replacement",false,physical.resolve(old_contact).ok)
	check("retired health request cannot affect replacement",false,core.actors.vital_intake(physical,old_vital).ok)
	return terminal(fixture)
func exhaustion_lifetime(shell: Control, blade: Dictionary) -> void:
	var target := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	check("physical final source equips",true,execute(inspect(blade),"equip","right-hand").ok)
	for index in 3: update(1000000000)
	effects.apply("player","drain","fatigue",fatigue()-5)
	var practice := player_practice()
	var notification := {"count":0,"transition":"","health":0,"practice":0}
	var observe := func(event: Dictionary):
		if event.actor == "player" and event.pool == "fatigue":
			notification.count += 1; notification.transition = event.transition
			notification.health = health(target.actor); notification.practice = player_practice()
	core.actors.vital_transition.connect(observe)
	check("physical low fatigue admits final swing",true,combat.admit("left").ok)
	check("physical low fatigue first contact settles",true,update(600000000).ok)
	check("physical low fatigue saturates without overdraft",0,fatigue())
	check("physical own hold preserves final strike and practice",[188,practice+1,0],[health(target.actor),player_practice(),notification.count])
	check("physical ordinary TIME remains gated by depletion",false,core.gates.simulation())
	core.gates.release(clock_hold,"player-course")
	var pause: int = core.gates.acquire("settlement-independent-pause",scope,["simulation","input"])
	check("physical continuation respects independent pause",{},core.combat_continuation_interval(shell_owner,attack().id,600000000))
	core.gates.release(pause,"settlement-independent-pause")
	var final_attack: String = attack().id
	var packet: Dictionary = core.combat_continuation_interval(shell_owner,final_attack,600000000)
	check("physical exact CHAR hold admits only swing time",false,packet.is_empty())
	check("physical final retained contact work completes",true,combat.advance_continuation(packet).ok)
	check("physical exhaustion notified after strike practice",[1,188,practice+1],[notification.count,notification.health,notification.practice])
	check("physical continuation duplicate cannot recharge",true,combat.advance_continuation(packet).ok and fatigue() == 0 and player_practice() == practice+1)
	check("physical exhaustion still gates ordinary TIME",false,core.gates.simulation())
	core.actors.vital_transition.disconnect(observe)
	var v: Dictionary = core.actors.vital_projection(scope,"player")
	var providers := {}
	for role in exhaustion_roles: providers[role] = {"id":"settlement-"+role,"revision":1}
	var request := {"schema":"actor-activity-v2","session":scope,"actor":"player","caller":"settlement-interval","operation":"settlement-final-exhaustion","content":v.content,"revision":v.revision,"kind":"exhaustion","context":{"transition":notification.transition,"action":"advance"},"clock":{},"providers":providers,"source":{"source":"player","cause":"combat-fatigue","component":final_attack}}
	for role in exhaustion_roles: exhaustion_roles[role].request = request.duplicate(true)
	effects.prevention = "success"
	var exhausted: Dictionary = core.actors.activity_intake(exhaustion_roles,request)
	observations.exhaustion = exhausted
	check("physical delivered CHAR exhaustion coordinator handles final swing",["incapacitated","prevented"],[exhausted.get("phase"),exhausted.get("lethal_phase")])
	check("physical exhaustion stops through bound MOVE interface",true,exhaustion_roles.motion.stopped)
	check("physical prevented exhaustion keeps player alive",["alive",0],[core.snapshot().status,fatigue()])
	check("physical fatigue recovery uses authorized MAGIC intake",true,effects.apply("player","recover","fatigue",1000000).ok)
	v = core.actors.vital_projection(scope,"player")
	request.operation = "settlement-exhaustion-resolved"; request.revision = v.revision; request.context.action = "resolve"
	for role in exhaustion_roles: exhaustion_roles[role].request = request.duplicate(true)
	var resolution: Dictionary = core.actors.activity_intake(exhaustion_roles,request)
	check("final exhaustion resolves",true,resolution.ok)
	check("resolved exhaustion acknowledged",true,core.actors.acknowledge_activity(exhaustion_roles,request,resolution).ok)
	check("resolved exhaustion releases its own hold",true,core.gates.simulation())
	check("completed exhausted strike removed",0,core.actors._actors.player.record.combat.attacks.size())
	check("completed combat depletion removed",0,core.actors._actors.player.record.vitals.transitions.size())
	check("completed exhaustion episode removed",true,core.actors.activity.episodes.is_empty() and core.actors.activity.pending.is_empty())
	check("completed exhaustion prevention removed",0,core.actors._actors.player.record.lethal.count)
	release_effect_requests()
	effects.prevention = "none"
	effects.apply("player","heal","health",1000000)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	clear_actors()

func pool_depletion_lifetime() -> void:
	for index in 3:
		effects.prevention = "success"
		var drained: Dictionary = effects.apply("player","drain","fatigue",fatigue())
		check("generic depletion commits "+str(index),true,drained.ok and drained.transition_pending)
		var intake: Dictionary = effects.issued[drained.operation].duplicate(true)
		check("unresolved depletion cannot release "+str(index),false,core.actors.release_vital(effects,intake).ok)
		var record: Dictionary = core.actors._actors.player.record
		var id: String = record.vitals.transitions.keys()[0]
		var providers := {}
		for role in exhaustion_roles: providers[role] = {"id":"settlement-"+role,"revision":1}
		var request := {"schema":"actor-activity-v2","session":scope,"actor":"player","caller":"settlement-interval","operation":"generic-exhaustion-"+str(index),"content":record.content,"revision":record.revision,"kind":"exhaustion","context":{"transition":id,"action":"advance"},"clock":{},"providers":providers,"source":{"source":"controlled-effect","cause":"fatigue","component":"effect"}}
		for role in exhaustion_roles: exhaustion_roles[role].request = request.duplicate(true)
		check("generic exhaustion uses real prevention "+str(index),"incapacitated",core.actors.activity_intake(exhaustion_roles,request).get("phase"))
		check("generic fatigue recovers "+str(index),true,effects.apply("player","recover","fatigue",1000000000).ok)
		request.revision = core.actors._actors.player.record.revision
		request.operation += "-resolve"; request.context.action = "resolve"
		for role in exhaustion_roles: exhaustion_roles[role].request = request.duplicate(true)
		var result: Dictionary = core.actors.activity_intake(exhaustion_roles,request)
		check("generic exhaustion resolves "+str(index),true,result.ok)
		check("generic exhaustion acknowledged "+str(index),true,core.actors.acknowledge_activity(exhaustion_roles,request,result).ok)
		check("generic intake acknowledged "+str(index),true,core.actors.acknowledge_vital(effects,intake).ok)
		release_effect_requests()
		record = core.actors._actors.player.record
		check("generic resolved notification/receipt discarded "+str(index),[0,0,0],[record.vitals.receipt_count,record.vitals.transitions.size(),record.activity.resolved_count])
		check("old generic intake cannot replay "+str(index),false,core.actors.vital_intake(effects,intake).ok)
	var mana: int = core.actors.vital_projection(scope,"player").current.magicka
	check("notification-only magicka drain commits",true,effects.apply("player","drain","magicka",mana).ok)
	release_effect_requests()
	check("notification-only transition discarded",[0,0],[core.actors._actors.player.record.vitals.receipt_count,core.actors._actors.player.record.vitals.transitions.size()])
	check("resulting owner record validates",true,core.actors.Vital.valid(core.actors._actors.player.record) and core.actors.activity.valid(core.actors._actors.player.record))

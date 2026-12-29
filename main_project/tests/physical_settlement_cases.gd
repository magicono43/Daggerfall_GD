## HISTORICAL DEFAULT COURSE / reusable setup: old history/schema assertions here
## are not current acceptance gates. Do not recreate receipts, air.outcomes,
## activity_count or old native formats to make them pass. Current lifetime
## courses: ordinary_activity_cases, combat_transient_cases, impact_transient_cases
## and m2_consequence_cases. Rebuild old course assertions only when assigned.

extends "res://tests/player_attack_cases.gd"
## Actual CHAR/ITEM/CORE/MOVE/NPC mutations. Missing MAGIC restrictions,
## prevention directory and effects are explicitly controlled participants.
const PhysicalData = preload("res://scripts/data/physical_combat.gd")
var actors_made: Array = []
var serial := 0
var preview := false
var effects: RefCounted
var motion_facts: RefCounted
var physical: RefCounted
var last_settlement := {}
var exhaustion_roles := {}
var preview_movement := false

class ExhaustionRole:
	extends RefCounted
	var role := ""
	var request := {}
	var stopped := false
	func activity_current(r: Dictionary) -> bool:
		var base := r.duplicate(true); base.erase("continuation")
		return not request.is_empty() and base == request
	func activity_snapshot(_r: Dictionary) -> Dictionary:
		if role == "resolution": return {"ok":true,"revision":1,"resolved":true}
		return {"ok":true,"revision":1,"purpose":"exhaustion","threat":true} if role == "threat" else {"ok":true,"revision":1,"swimming":false}
	func activity_execute(_r: Dictionary) -> Dictionary:
		stopped = true
		return {"ok":true,"revision":1,"stopped":true}

class Effects:
	extends RefCounted
	var _core: WeakRef
	var core: RefCounted:
		get: return _core.get_ref()
	var issued := {}
	var serial := 0
	var prevention := "none"
	var evaluations := {}
	var consumptions := {}
	var consumption_calls := 0
	var phase_requests := {}
	var phase_receipts := {}
	var phase_mode := "pass"
	var lose_ack := false
	var lose_release := false
	var malformed_release := false
	func service_binding() -> Dictionary:
		# Required MAGIC services must declare their rest behavior. This
		# controlled combat course has no rest simulation or elapsed effects.
		return {"role":"settlement-controlled-effects","owner":"MAGIC","lifetime":"session","ready":true,"required":true,"provider":self,
			"vital_intake":"settlement-effects","death_prevention":"settlement-prevention","physical_phase_provider":"controlled.effects-v1",
			"rest_participant":{"id":"settlement-effects","version":1,"roles":["guard"],"required":true,"fallback":"block"}}
	func rest_current(session: String, version: int) -> bool:
		return version == 1 and not session.is_empty() and core.snapshot().session == session
	func rest_query(_request: Dictionary) -> Dictionary:
		return {"kind":"blocked","revision":1,"reason":"restricted","cutoff":-1}

	func vital_operation_current(r: Dictionary) -> bool: return issued.get(r.get("operation"),{}) == r and r.session == core.snapshot().session
	func apply(actor: String, action: String, pool: String, amount: int) -> Dictionary:
		serial += 1
		var v: Dictionary = core.actors.vital_projection(core.snapshot().session,actor)
		if not v.ok: return v
		var r := {"schema":"vital-intake-v1","session":core.snapshot().session,"actor":actor,"caller":"settlement-effects","operation":"effect-"+str(serial),"content":v.content,"revision":v.revision,"action":action,"pool":pool,"unit":"internal-64" if pool == "fatigue" else "points","amount":amount,"attribution":{"source":"controlled-effect","cause":"fixture-effect","component":"effect"}}
		issued[r.operation] = r
		var result: Dictionary = core.actors.vital_intake(self,r)
		if result.ok and result.get("phase") != "dead" and not result.get("transition_pending",false): core.actors.acknowledge_vital(self,r)
		return result
	func lethal_sources(_r: Dictionary) -> Dictionary:
		if prevention == "pending": return {"ok":false}
		return {"ok":true,"provider":"settlement-prevention","revision":1,"sources":[] if prevention == "none" else [{"id":"controlled-benefit","revision":1,"priority":0}]}
	func lethal_evaluate(r: Dictionary) -> Dictionary:
		var key: String = r.event.operation
		if not evaluations.has(key): evaluations[key] = {"ok":true,"source":"controlled-benefit","revision":1,"success":prevention == "success","receipt":{"event":key}}
		return evaluations[key].duplicate(true)
	func lethal_consume(r: Dictionary) -> Dictionary:
		consumption_calls += 1
		var key: String = r.event.operation
		consumptions[key] = {"ok":true,"source":"controlled-benefit","revision":1,"receipt":{"cost":key}}
		return consumptions[key].duplicate(true)
	func physical_phase(r: Dictionary) -> Dictionary:
		if not phase_receipts.has(r.operation):
			phase_requests[r.operation] = r.duplicate(true)
			var receipt := {"mode":phase_mode}
			if phase_mode == "kill-target": receipt["health"] = apply(r.target,"damage","health",1000000000)
			elif phase_mode == "interrupt": core.provider.restrictions.disabled = true
			phase_receipts[r.operation] = {"ok":true,"session":r.session,"operation":r.operation,"phase":r.phase,"kind":"applied","pending_physical":0 if phase_mode == "zero-physical" and r.phase == "strike" else r.Dp,"receipt":receipt}
		return {"ok":false,"kind":"controlled-effect-ack-lost"} if lose_ack else phase_receipts[r.operation].duplicate(true)
	func release_physical_phase(r: Dictionary) -> Dictionary:
		if lose_release: return {"ok":false,"kind":"controlled-release-pending"}
		if malformed_release: return {"ok":1}
		phase_requests.erase(r.operation); phase_receipts.erase(r.operation)
		return {"ok":true}
	func release_lethal_event(r: Dictionary) -> Dictionary:
		evaluations.erase(r.operation); consumptions.erase(r.operation)
		return {"ok":true}

class Participant:
	extends "res://tests/player_attack_cases.gd".PlayerParticipant
	var effects: RefCounted
	var facts: RefCounted
	var slots: Array = []
	var enemy_enabled := false
	var blocked_starts := {}
	var exhaustion: Dictionary = {}
	func bindings() -> Array:
		var services := super.bindings()
		var core: RefCounted = items._core.get_ref()
		effects._core = weakref(core); facts.physical_core = weakref(core)
		for s: Dictionary in services:
			if s.has("item_contexts"):
				for template in range(114,129):
					var id := "dfu-item-"+str(template)
					if id not in s.item_contexts[0].pool: s.item_contexts[0].pool.append(id)
			if s.get("player_combat",false):
				s.settlement_contract = "physical-settlement-v1"
				s.physical_combat = {"contract":"physical-settlement-v1","policy":"stock","player_model":"course-humanoid"}
				s.contact_world = preload("res://scripts/combat/player_contact_world.gd").new(core,contact_world.view,contact_world.placement,contact_world.assembly)
			if s.get("enemy_attack_resolution",false): s.settlement_contract = "physical-settlement-v1"
			if s.get("npc_perception",false): s.provider = facts
			if s.has("enemy_contexts"): s.enemy_contexts.contact = slots.duplicate()
		services.append({"role":"settlement-npc-motion","owner":"NPC","lifetime":"session","ready":true,"required":true,"provider":facts,"npc_movement":true})
		services.append(effects.service_binding())
		for role in exhaustion:
			services.append({"role":"settlement-exhaustion-"+role,"owner":{"motion":"MOVE","interval":"TIME","threat":"NPC","resolution":"CHAR"}[role],"lifetime":"session","ready":true,"required":true,"provider":exhaustion[role],"actor_activity":{"id":"settlement-"+role,"roles":[role]}})
		return services
	func physical_restrictions(_r: Dictionary) -> Dictionary:
		return {"ok":true,"paralyzed":restrictions.paralyzed,"disabled":restrictions.disabled,"interrupt":false,"provenance":"Controlled absent MAGIC restrictions; physical health is real CHAR"}
	func attack_restrictions(r: Dictionary) -> Dictionary:
		return {"ok":true,"paralyzed":false,"disabled":false,"knockback":false,"block_start":not enemy_enabled or blocked_starts.has(r.actor),"interrupt":false,"provenance":"Controlled absent enemy MAGIC restrictions"}

func create_participant() -> RefCounted:
	var participant := Participant.new()
	effects = Effects.new(); motion_facts = preload("res://tests/attack_cases.gd").AttackFacts.new()
	participant.effects = effects; participant.facts = motion_facts
	for role in ["motion","interval","threat","resolution"]:
		var provider := ExhaustionRole.new(); provider.role = role; exhaustion_roles[role] = provider
	participant.exhaustion = exhaustion_roles
	for index in 40: participant.slots.append("settlement-slot-"+str(index))
	participant.slots.append("settlement-rear-slot")
	return participant
var cleave_only := false

func expected_profile() -> Dictionary: return {"frames":5,"fatigue":11}
func configure_capture(capture: Dictionary) -> void:
	capture.attributes.strength = 50
	capture.skills["short-blade"] = 100; capture.skills["hand-to-hand"] = 100
	capture.skills["blunt-weapon"] = 100
	capture.skills["critical-strike"] = 100; capture.skills.dodging = 0
func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	package.capabilities.append("data."+PhysicalData.VERSION); package.capabilities.append("data.creation-identity-v1")
	package.content.append_array(["physical.json","settlement-archetypes.json","reflex.json"])
	write(root.path_join("mod.json"),JSON.stringify(package))
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json"))
	var policy: Dictionary = stock.entries.filter(func(e: Dictionary): return e.id == "stock")[0].value.duplicate(true)
	policy.numeric.hit_min = 0; policy.numeric.hit_max = 100
	for part in policy.parts: policy.parts[part] = 100 if part == "hands" else 0
	var weapon: Dictionary = stock.entries.filter(func(e: Dictionary): return e.id == "dfu-item-113")[0].value.duplicate(true)
	weapon.range = [12,12]
	var low_weapon: Dictionary = stock.entries.filter(func(e: Dictionary): return e.id == "dfu-item-114")[0].value.duplicate(true)
	low_weapon.range = [4,4]
	var zero_weapon: Dictionary = stock.entries.filter(func(e: Dictionary): return e.id == "dfu-item-115")[0].value.duplicate(true)
	zero_weapon.range = [0,0]
	var natural: Dictionary = stock.entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	natural.components = [{"id":"first","active":true,"range":[3,3]},{"id":"second","active":true,"range":[4,4]},{"id":"third","active":true,"range":[5,5]}]
	var immune: Dictionary = natural.duplicate(true); immune.minimum_rank = 2
	var payload: Dictionary = natural.duplicate(true); payload.payload = "test-payload"
	var strike: Dictionary = natural.duplicate(true); strike.strike = "test-strike"
	var reaction: Dictionary = natural.duplicate(true); reaction.reaction = "test-reaction"
	var missing: Dictionary = natural.duplicate(true); missing.payload = "missing-payload"
	var definitions: Array = [{"id":"stock","value":policy},{"id":"dfu-item-113","value":weapon},{"id":"dfu-item-114","value":low_weapon},{"id":"dfu-item-115","value":zero_weapon},{"id":"course-monster","value":natural}]
	write(root.path_join("physical.json"),JSON.stringify({"domain":PhysicalData.DOMAIN,"path":"profiles","operation":"patch","entries":definitions}))
	var additions: Array = [{"id":"material-immune","value":immune},{"id":"payload-model","value":payload},{"id":"strike-model","value":strike},{"id":"reaction-model","value":reaction},{"id":"missing-model","value":missing}]
	if cleave_only:
		var resistant: Dictionary = natural.duplicate(true)
		resistant.weapon_rules = [{"id":"negate","category":"any","material":"any","numerator":0,"denominator":1}]
		additions.append({"id":"negated-weapon","value":resistant})
	for phase in ["payload","strike","reaction"]:
		additions.append({"id":"test-"+phase,"value":{"schema":PhysicalData.VERSION,"kind":"phase","phase":phase,"provider":"controlled.effects-v1","routes":["weapon","humanoid","monster"],"frequency":{"every":1,"chance":100,"cooldown_ms":0,"policy":"positive-component/every-then-cooldown-then-chance/settled-including-resisted/session"},"provenance":{"source":"Controlled phase contract qualification; no real MAGIC family"}}})
	var missing_phase: Dictionary = additions.back().value.duplicate(true)
	missing_phase.phase = "payload"; missing_phase.provider = "not-present.effects-v1"
	additions.append({"id":"missing-payload","value":missing_phase})
	package.content.append("phase-models.json"); write(root.path_join("mod.json"),JSON.stringify(package))
	write(root.path_join("phase-models.json"),JSON.stringify({"domain":PhysicalData.DOMAIN,"path":"profiles","operation":"add","entries":additions}))
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value
	var archetypes: Array = []
	var opponents := ["ordinary","immune","miss","payload","strike","reaction","duelist","humanoid","shielded","striker","missing"]
	if cleave_only: opponents.append("negated")
	for id in opponents:
		var v: Dictionary = original.duplicate(true)
		v.health = {"mode":"monster","minimum":200,"maximum":200}; v.base_armor = -100 if id == "miss" else 20
		v.setup.skill_offset = 100; v.setup.skill_per_level = 0
		v.physical = {"immune":"material-immune","payload":"payload-model","strike":"strike-model","striker":"strike-model","reaction":"reaction-model","missing":"missing-model"}.get(id,"course-monster")
		v.visual = "knight" if id == "duelist" else "rat"
		if id == "negated": v.physical = "negated-weapon"
		if id == "payload": v.team = "settlement-payload-team"
		if id in ["duelist","striker"]: v.loadout = "settlement-loadout"
		if id == "shielded": v.loadout = "settlement-shield"
		if id == "humanoid": v.physical = "course-humanoid"; v.policy = "custom"; v.visual = "knight"
		archetypes.append({"id":"settlement-"+id,"value":v})
	var loadout := {"schema":"npc-archetypes-v1","kind":"loadout","quality":"fixed","equipment_layout":"stock","entries":[{"id":"blade","mode":"fixed","profile":"dfu-item-113","parameters":{"body":"male-human","category":"weapon","material":"steel","style":"default","quantity":1},"equipped":true,"required":true}],"provenance":{"source":"Real ordinary ITEM loadout for physical qualification"}}
	archetypes.append({"id":"settlement-loadout","value":loadout})
	var shield: Dictionary = loadout.duplicate(true)
	shield.entries = [{"id":"shield","mode":"fixed","profile":"dfu-item-109","parameters":{"body":"male-human","category":"plate","material":"steel","style":"default","quantity":1},"equipped":true,"required":true}]
	archetypes.append({"id":"settlement-shield","value":shield})
	var ids: Array = archetypes.filter(func(e: Dictionary): return e.value.kind == "archetype").map(func(e: Dictionary): return e.id)
	for index in 40:
		archetypes.append({"id":"settlement-slot-"+str(index),"value":{"schema":"npc-archetypes-v1","kind":"slot","layout":"packs/player.course#course","placement":"course","record":"@ground","archetypes":ids,"poses":[{"sole":[0,0,-1.0],"forward":[0,0,1]},{"sole":[0,0,-1.8],"forward":[0,0,1]}],"required":true,"provenance":{"source":"Bounded real encounter fixture slot"}}})
	var rear: Dictionary = archetypes.back().value.duplicate(true)
	rear.poses = [{"sole":[0,0,-1.0],"forward":[0,0,-1]}]
	archetypes.append({"id":"settlement-rear-slot","value":rear})
	write(root.path_join("settlement-archetypes.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"add","entries":archetypes}))
	var identity: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/char/identity.json")).entries[0].value
	identity.reflexes.average.component_percent = 100
	write(root.path_join("reflex.json"),JSON.stringify({"domain":"char.identity","path":"policy","operation":"patch","entries":[{"id":"stock","value":{"reflexes":identity.reflexes}}]}))
	var cost: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("zz-patch.json")))
	cost.entries[0].value.fatigue = 11; write(root.path_join("zz-patch.json"),JSON.stringify(cost))
	var loose_path: String = controller.mods.root.path_join("Overrides/player.json")
	var loose: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(loose_path)); loose.entries[0].value.frames = 5
	loose.entries[0].value.contact.profiles.stock.samples.append({"frame":2,"yaw":0,"pitch":0})
	loose.entries[0].value.contact.profiles.stock.geometry = "discrete-sweep"
	write(loose_path,JSON.stringify(loose))
func run(shell: Control, fixture: Dictionary) -> Dictionary:
	cleave_only = fixture.get("cleave_only",false)
	var selected := fixture.duplicate(true)
	preview = fixture.get("interactive_review",false)
	selected.interactive_review = true # Reuse normal initialization, override review.
	var prior_focus_policy: bool = shell.fixture.get("interactive_review",false)
	shell.fixture.interactive_review = true # This fixture supplies explicit eligible packets.
	shell.session_shell.focus_changed(true)
	var result: Dictionary = await super.run(shell,selected)
	shell.fixture.interactive_review = prior_focus_policy
	return result
func clear_actors() -> void:
	for operation in actors_made: core.enemies.cancel(controlled,scope,operation)
	actors_made.clear()
func spawn(kind := "ordinary", rear := false) -> Dictionary:
	serial += 1
	var operation := "settlement-npc-"+str(serial)
	var r: Dictionary = core.enemies.request(controlled,{"session":scope,"operation":operation,"context":"contact","slot":"settlement-rear-slot" if rear else "settlement-slot-"+str(serial-1),"archetype":"settlement-"+kind,"layout_ticket":contact_course.candidate.ticket})
	if r.ok: actors_made.append(operation)
	return r
func health(actor: String) -> int: return core.actors.vital_projection(scope,actor).current.health
func update(ns := 100000000, recognize := false) -> Dictionary:
	var result: Dictionary = super.update(ns,recognize)
	if result.ok and shell_owner.combat_feedback != null: shell_owner.combat_feedback.advance(last_packet)
	return result
func fatigue() -> int: return core.actors.vital_projection(scope,"player").current.fatigue
func swing(direction := "left") -> Dictionary:
	last_settlement = {}
	var admitted: Dictionary = combat.admit(direction)
	if not admitted.ok: return admitted
	var value := update(1000000000)
	if value.ok and attack().phase not in ["finished","cancelled"]: value = update(1000000000)
	if value.ok:
		for c: Dictionary in attack().get("contacts",{}).get("completed",[]):
			if c.get("outcome",{}).has("settlement"): last_settlement = c.outcome.settlement
	return value
func retry_swing() -> Dictionary:
	core.gates.release(clock_hold,"player-course")
	var result: Dictionary = combat.advance(last_packet)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	return result
func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	physical = core.physical
	core.enemies.placement.assembly = contact_course
	check("physical real capability bound",true,physical.available())
	var actor := spawn()
	check("physical real NPC constructed",true,actor.ok)
	if not actor.ok: observations.spawn = actor; return terminal(fixture)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	shell_owner.enemy_visuals.synchronize()
	check("physical uses classic enemy visual",true,shell_owner.enemy_visuals.instances.has(actor.actor))
	check("physical real NPC armor mapping",100,core.actors.protection.projection(scope,actor.actor).values.chest)
	check("physical ready through owner",true,combat.request_ready().ok)
	var made_blade: Dictionary = grant("dfu-item-113")
	check("physical actual player weapon constructed",true,made_blade.ok)
	if not made_blade.ok: observations.blade = made_blade; return terminal(fixture)
	var blade: Dictionary = made_blade.record
	check("physical actual player source equips",true,execute(blade,"equip","right-hand").ok)
	for index in 3:
		var preparation := update(1000000000)
		if not preparation.ok: observations.preparation = preparation
	var before := health(actor.actor); var cost_before := fatigue()
	var struck := swing()
	check("physical genuine player swing settles",true,struck.ok)
	if not struck.ok:
		observations.swing = struck; observations.attack = attack(); observations.readiness = combat.readiness()
		return terminal(fixture)
	check("physical published weapon replacement changes health",12,before-health(actor.actor))
	check("physical one actual swing cost",11,cost_before-fatigue())
	check("physical source actual ITEM wear",blade.condition-1,inspect(blade).condition)
	check("physical reports actual loss",12,last_settlement.actual_loss)
	check("physical retained phase order",["numeric","payload","wear","strike","physical","reaction"],last_settlement.components[0].trace)
	check("physical actual practice target",1,attack().settlement_finish.practice_targets)
	check("physical real receipt is not controlled",false,attack().contacts.completed[0].outcome.controlled)
	var draws := combat_draws(); var unchanged := health(actor.actor)
	check("physical exact packet duplicate",true,combat.advance(last_packet).ok)
	check("physical duplicate does not damage or draw",[unchanged,draws],[health(actor.actor),combat_draws()])
	if not preview:
		if DisplayServer.get_name() != "headless": await human_preview(shell,fixture.merged({"review_smoke":true},true))
		await owner_checks(shell,blade)
	else:
		await human_preview(shell,fixture)
	return terminal(fixture)
func player_practice(skill := "short-blade") -> int: return core.actors.projection(scope,"player").record.progression.practice[skill]
func latest_receipt() -> Dictionary:
	for c: Dictionary in attack().get("contacts",{}).get("completed",[]):
		if c.get("outcome",{}).has("settlement"): return c.outcome.settlement
	return {}
func update_enemy(ns := 100000000) -> Dictionary:
	core.gates.release(clock_hold,"player-course")
	var packet: Dictionary = core.calendar_interval(shell_owner,ns)
	var result: Dictionary = core.calendar.ordinary(shell_owner,packet)
	if result.ok: result = core.sensing.advance(packet)
	if result.ok: result = core.combat.advance(packet)
	if result.ok and preview_movement: result = core.movement.advance(packet)
	if result.ok: shell_owner.combat_feedback.advance(packet)
	if result.ok and core.gates.simulation(): shell_owner.enemy_visuals.advance(packet)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	return result
func enemy_swing(actor: String) -> Dictionary:
	controlled.enemy_enabled = true
	for index in 128:
		var result := update_enemy()
		if not result.ok: controlled.enemy_enabled = false; return result
		var active: Dictionary = core.combat.projection(scope,actor).get("state",{}).get("attack",{})
		if not active.get("outcome",{}).is_empty():
			controlled.enemy_enabled = false
			return active.outcome
	controlled.enemy_enabled = false
	return {"ok":false,"kind":"bounded_enemy_opportunity_exhausted"}
func retry_enemy() -> Dictionary:
	core.gates.release(clock_hold,"player-course")
	var result: Dictionary = core.combat.advance(core._calendar_current.duplicate(true))
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	return result
func owner_checks(shell: Control, blade: Dictionary) -> void:
	var target: String = latest_receipt().target
	for fault in ["after_cost","after_practice","after_numeric","after_payload","after_wear","after_strike","after_health_commit","after_wear_commit","after_physical","after_reaction"]:
		var before := health(target); var cost := fatigue(); var practice := player_practice()
		physical.faults[fault] = true
		var interrupted := swing()
		check("physical retained failure "+fault,false,interrupted.ok)
		var retry := retry_swing()
		check("physical outstanding recovery "+fault,true,retry.ok)
		if not retry.ok: observations["retry_"+fault] = retry; return
		if attack().phase not in ["finished","cancelled"]: update(1000000000)
		check("physical exactly once health cost practice "+fault,[12,11,1],[before-health(target),cost-fatigue(),player_practice()-practice])
		physical.faults.erase(fault)
	clear_actors()
	var immune := spawn("immune")
	check("physical material target constructs",true,immune.ok)
	if not immune.ok: return
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	var practice_before := player_practice(); var draw_before := combat_draws(); var wear_before: int = inspect(blade).condition
	check("physical material swing commits",true,swing().ok)
	check("physical material failure distinct","ineffective",last_settlement.kind)
	check("physical material no downstream draws or wear",[draw_before,wear_before],[combat_draws(),inspect(blade).condition])
	check("physical material contact still awards practice",practice_before+1,player_practice())
	clear_actors()
	var dodger := spawn("miss")
	check("physical miss target constructs",true,dodger.ok)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	practice_before = player_practice()
	check("physical miss swing commits",true,swing().ok)
	check("physical actual miss receipt","miss",last_settlement.kind)
	check("physical miss practice independent",practice_before+1,player_practice())
	clear_actors()
	var first := spawn(); var second := spawn()
	check("physical real cleave pair constructs",true,first.ok and second.ok)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	var fragile: Dictionary = grant("dfu-item-113","player",1,1).record
	check("physical fragile source equips",true,execute(fragile,"equip","right-hand").ok)
	for index in 3: update(1000000000)
	practice_before = player_practice()
	check("physical break swing settles current target",true,swing().ok)
	check("physical break preserves current primary loss",188,health(first.actor))
	check("physical break skips later cleave",200,health(second.actor))
	check("physical break finishes ITEM lifecycle",[0,false],[inspect(fragile).condition,inspect(fragile).state.equipped])
	check("physical no practice for break skipped target",practice_before+1,player_practice())
	check("physical no replacement source during attack",fragile.id,attack().source.id)
	check("physical broken live strike phase skips","broken-live-source",last_settlement.components[0].outcomes.strike.kind)
	check("physical break cleanup leaves no ITEM recovery",false,item_owner.condition.pending("player"))
	check("physical break finish obligations retained",true,attack().obligations.settled)
	clear_actors()
	var shielded := spawn("shielded")
	check("physical shield NPC construction",true,shielded.ok)
	if not shielded.ok: observations.shielded = shielded; return
	var low: Dictionary = grant("dfu-item-114").record
	check("physical fallback weapon equips",true,execute(low,"equip","right-hand").ok)
	for index in 3: update(1000000000)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	check("physical independent fallback swing",true,swing().ok)
	var component: Dictionary = last_settlement.components[0]
	var fallback: Array = component.draws.keys().filter(func(key: String): return key.begins_with("wear:"))
	check("physical independent weapon and shield draws",2,fallback.size())
	check("physical covering shield replaces armor",2,component.outcomes.wear.results.size())
	check("physical fallback D0 remains four",4,component.D0)
	clear_actors()
	# Qualify real NPC commitment/cadence through accepted enemy owner.
	var enemy := spawn()
	check("physical incoming natural actor constructs",true,enemy.ok)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	var player_before := health("player")
	var incoming := enemy_swing(enemy.actor)
	check("physical real enemy owner resolves",true,incoming.ok)
	if not incoming.ok: observations.incoming = incoming; return
	check("physical enemy natural actual CHAR health",12,player_before-health("player"))
	check("physical natural components settle individually",3,incoming.settlement.components.size())
	check("physical natural components reread current health",[player_before,player_before-3,player_before-7],incoming.settlement.components.map(func(c: Dictionary): return c.physical.before))
	check("physical natural no baseline equipment wear",[0,0,0],incoming.settlement.components.map(func(c: Dictionary): return c.outcomes.wear.get("results",[]).size()))
	effects.apply("player","heal","health",1000000)
	clear_actors()
	motion_facts.source_index = 1
	var duelist := spawn("duelist")
	check("physical armed NPC constructs",true,duelist.ok)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	player_before = health("player")
	incoming = enemy_swing(duelist.actor)
	check("physical armed enemy real intake",true,incoming.ok and player_before-health("player") == 12)
	if incoming.ok:
		check("physical enemy source captured before marker","weapon",incoming.settlement.source.kind)
		check("physical armed enemy single selected component",1,incoming.settlement.components.size())
		check("physical actual NPC weapon wear",true,incoming.settlement.components[0].outcomes.wear.results.size() == 1)
	effects.apply("player","heal","health",1000000)
	clear_actors()
	# Lethal NPC intake is an actor fact; it cannot start player death/menu.
	var lethal := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	shell_owner.enemy_visuals.synchronize()
	effects.apply(lethal.actor,"damage","health",195)
	check("physical usable source can re-equip after break",true,execute(inspect(blade),"equip","right-hand").ok)
	for index in 3: update(1000000000)
	effects.prevention = "failure"
	var failed_consumptions: int = effects.consumptions.size()
	check("physical NPC overkill swing",true,swing().ok)
	check("physical overkill D0 versus actual loss",[12,5],[last_settlement.resolved_total,last_settlement.actual_loss])
	check("physical NPC authoritative defeat",true,core.actors.terminal_projection(scope,lethal.actor).dead)
	check("physical NPC defeat preserves player session",["alive",true,"idle"],[core.snapshot().status,core.snapshot().ready,shell_owner.death_view.phase])
	check("physical NPC terminal hold released",false,core.actors._vital_holds.has(lethal.actor))
	check("physical failed prevention cannot consume success source",failed_consumptions,effects.consumptions.size())
	effects.prevention = "none"
	var death_cue: Dictionary = physical.cue_result(physical.child([last_settlement.operation,"weapon","death"]))
	check("physical actual terminal cue omits corpse honestly",[true,false,true],[death_cue.get("ok"),death_cue.get("controlled"),death_cue.get("omitted")])
	clear_actors()
	var prevented := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	effects.apply(prevented.actor,"damage","health",195); effects.prevention = "pending"
	check("physical pending prevention enters recovery",false,swing().ok)
	check("physical pending prevention has no primary loss",5,health(prevented.actor))
	effects.prevention = "success"
	check("physical prevention resumes retained intake",true,retry_swing().ok)
	if attack().phase not in ["finished","cancelled"]: update(1000000000)
	var survived := latest_receipt()
	check("physical restoration separately reported",[5,20,20],[survived.actual_loss,survived.restored,health(prevented.actor)])
	check("physical prevention consumption once",1,effects.consumptions.size())
	effects.prevention = "none"
	clear_actors()
	var empty_cost := fatigue(); var empty_practice := player_practice()
	check("physical empty swing commits",true,swing().ok)
	check("physical empty swing costs once without practice",[11,empty_practice],[empty_cost-fatigue(),player_practice()])
	var cancelled_cost := fatigue()
	check("physical cancellation before commitment admits",true,combat.admit("left").ok)
	combat.cancel("controlled-precommit-interruption"); update(1000000000)
	check("physical precommit cancellation has no cost",cancelled_cost,fatigue())
	var zero_target := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	var staff: Dictionary = grant("dfu-item-115").record
	check("physical zero source equips",true,execute(staff,"equip","right-hand").ok)
	for index in 3: update(1000000000)
	var zero_practice := player_practice("blunt-weapon")
	check("physical zero resolved hit commits",true,swing().ok)
	check("physical real zero is distinct",["zero",0,0],[last_settlement.kind,last_settlement.resolved_total,last_settlement.actual_loss])
	check("physical zero grants reached practice",zero_practice+1,player_practice("blunt-weapon"))
	check("physical zero causes no equipment wear",staff.condition,inspect(staff).condition)
	check("physical zero leaves target health",200,health(zero_target.actor))
	clear_actors()
	var payload_actor := spawn("payload",true); var payload_target := spawn()
	check("physical early payload pair constructs",true,payload_actor.ok and payload_target.ok)
	if not payload_actor.ok or not payload_target.ok: return
	controlled.blocked_starts[payload_target.actor] = true
	motion_facts.relations[payload_actor.actor+":player"] = {"allowed":false}
	core.sensing.apply_settings({"npc/infighting":true,"npc/enhanced_combat_ai":true})
	motion_facts.source_index = 0; effects.phase_mode = "kill-target"; effects.lose_ack = true
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	var early := enemy_swing(payload_actor.actor)
	observations.early = early
	var early_attack: Dictionary = core.combat.projection(scope,payload_actor.actor).get("state",{}).get("attack",{})
	var early_id: String = early_attack.get("id","")
	check("physical early effect lost acknowledgment retained",false,early.ok)
	check("physical early payload actual NPC death",true,core.actors.terminal_projection(scope,payload_target.actor).dead)
	var effect_calls: int = effects.phase_receipts.size()
	effects.lose_ack = false
	check("physical early payload receipt recovery",true,retry_enemy().ok)
	var early_receipt: Dictionary = core.combat.result(scope,early_id)
	if not early_receipt.ok or not early_receipt.receipt.outcome.has("settlement"):
		observations.early_receipt = early_receipt; return
	var outcome: Dictionary = early_receipt.receipt.outcome.settlement
	check("physical early death stops components and primary",[1,0],[outcome.components.size(),outcome.actual_loss])
	check("physical early death retains resolved numeric amount",3,outcome.resolved_total)
	check("physical early death cannot repeat effect",effect_calls,effects.phase_receipts.size())
	check("physical early death leaves player alive","alive",core.snapshot().status)
	controlled.blocked_starts.clear(); effects.phase_mode = "pass"
	core.sensing.apply_settings({"npc/infighting":false,"npc/enhanced_combat_ai":true})
	clear_actors()
	var strike_actor := spawn("striker")
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	motion_facts.source_index = 1; effects.phase_mode = "zero-physical"
	var strike_health := health("player")
	var strike_outcome := enemy_swing(strike_actor.actor)
	check("physical typed strike modifier settles",true,strike_outcome.ok)
	if strike_outcome.ok:
		var c: Dictionary = strike_outcome.settlement.components[0]
		check("physical strike keeps D0 separate from Dp and health",[12,0,0],[c.D0,c.Dp,c.actual_loss])
		check("physical strike cannot rewrite prior wear",1,c.outcomes.wear.results[0].applied)
		check("physical strike zero keeps actual health",strike_health,health("player"))
	clear_actors(); effects.phase_mode = "pass"
	var required := spawn("missing")
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	motion_facts.source_index = 0
	var unavailable_health := health("player")
	var unavailable := enemy_swing(required.actor)
	check("physical absent required provider is recovery",[false,"required_physical_phase_provider"],[unavailable.ok,unavailable.get("kind")])
	check("physical absent provider is not immunity or damage",unavailable_health,health("player"))
	var unavailable_draws := combat_draws()
	clear_actors()
	check("physical cancelled removed source closes only unissued phases",true,retry_enemy().ok)
	check("physical removed source cannot reroll retained numeric result",unavailable_draws,combat_draws())
	check("physical cancelled source leaves target unchanged",unavailable_health,health("player"))
	var reaction_first := spawn("reaction"); var reaction_second := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	check("physical reaction source equips",true,execute(inspect(blade),"equip","right-hand").ok)
	for index in 3: update(1000000000)
	var reaction_practice := player_practice()
	effects.phase_mode = "interrupt"
	check("physical reaction interrupt retains first target",true,swing().ok)
	check("physical reaction stops later cleave",[188,200],[health(reaction_first.actor),health(reaction_second.actor)])
	check("physical reaction skipped target has no practice",reaction_practice+1,player_practice())
	controlled.restrictions.disabled = false; effects.phase_mode = "pass"
	clear_actors()
	var art_target := spawn("duelist")
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	shell_owner.enemy_visuals.synchronize()
	var visual_count: int = core.enemies.sensory_roster(scope).size()
	var art_draws := combat_draws()
	shell_owner.enemy_visuals.enabled = false; physical.faults.cosmetic_cue_failure = true
	check("physical visuals off and cue failure still settle",true,swing().ok)
	check("physical replacement art cannot alter health or actors",[188,1],[health(art_target.actor),visual_count])
	check("physical replacement art uses same draw sequence length",4,combat_draws()-art_draws)
	check("physical actual replacement is published knight","knight",core.enemies.visual_actor(scope,art_target.actor).profile)
	physical.faults.erase("cosmetic_cue_failure"); shell_owner.enemy_visuals.enabled = true
	clear_actors()
	var humanoid := spawn("humanoid")
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	motion_facts.source_index = 0
	var hand_outcome := enemy_swing(humanoid.actor)
	check("physical explicit humanoid enemy route settles",true,hand_outcome.ok)
	if hand_outcome.ok:
		check("physical humanoid uses skill hand range and one component",[1,"humanoid",0],[hand_outcome.settlement.components.size(),hand_outcome.settlement.components[0].numeric.input.route,hand_outcome.settlement.components[0].numeric.input.strength])
	clear_actors(); effects.apply("player","heal","health",1000000)
	var fenced := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	physical.faults.after_numeric = true
	check("physical pause setup retains number",false,swing().ok)
	var retained_draws := combat_draws(); var retained_cost := fatigue()
	var pause: int = core.gates.acquire("physical-independent-pause",scope,["simulation","input"])
	check("physical paused recovery cannot issue later phases",[false,200],[retry_swing().ok,health(fenced.actor)])
	check("physical paused recovery retains draws and cost",[retained_draws,retained_cost],[combat_draws(),fatigue()])
	core.gates.release(pause,"physical-independent-pause")
	contact_course.collision_ready = false
	var geometry := retry_swing()
	check("physical unsynchronized geometry is technical recovery",[false,"physical_geometry_unavailable"],[geometry.ok,geometry.get("kind")])
	contact_course.collision_ready = true
	check("physical restored geometry resumes exact number",true,retry_swing().ok)
	if attack().phase not in ["finished","cancelled"]: update(1000000000)
	check("physical geometry recovery applies once without reroll",[188,retained_draws],[health(fenced.actor),combat_draws()])
	physical.faults.erase("after_numeric")
	clear_actors()
	await exhaustion_checks(shell,blade)
	await terminal_checks(shell)

func exhaustion_checks(shell: Control, blade: Dictionary) -> void:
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
	var packet: Dictionary = core.combat_continuation_interval(shell_owner,attack().id,600000000)
	check("physical exact CHAR hold admits only swing time",false,packet.is_empty())
	check("physical final retained contact work completes",true,combat.advance_continuation(packet).ok)
	check("physical exhaustion notified after strike practice",[1,188,practice+1],[notification.count,notification.health,notification.practice])
	check("physical continuation duplicate cannot recharge",true,combat.advance_continuation(packet).ok and fatigue() == 0 and player_practice() == practice+1)
	check("physical exhaustion still gates ordinary TIME",false,core.gates.simulation())
	core.actors.vital_transition.disconnect(observe)
	var v: Dictionary = core.actors.vital_projection(scope,"player")
	var providers := {}
	for role in exhaustion_roles: providers[role] = {"id":"settlement-"+role,"revision":1}
	var request := {"schema":"actor-activity-v1","session":scope,"actor":"player","caller":"settlement-interval","operation":"settlement-final-exhaustion","content":v.content,"revision":v.revision,"kind":"exhaustion","context":{"transition":notification.transition,"action":"advance"},"clock":{},"providers":providers,"source":{"source":"player","cause":"combat-fatigue","component":attack().id}}
	for role in exhaustion_roles: exhaustion_roles[role].request = request.duplicate(true)
	effects.prevention = "success"
	var exhausted: Dictionary = core.actors.activity_intake(exhaustion_roles,request)
	observations.exhaustion = exhausted
	check("physical delivered CHAR exhaustion coordinator handles final swing",["incapacitated","prevented"],[exhausted.get("phase"),exhausted.get("lethal_phase")])
	check("physical exhaustion stops through bound MOVE interface",true,exhaustion_roles.motion.stopped)
	check("physical prevented exhaustion keeps player alive",["alive",0],[core.snapshot().status,fatigue()])
	# No native snapshot contract is claimed for the new retention.
	var saved: Dictionary = core.actors.projection(scope,"player").record
	check("physical unsupported native restore is gated","unsupported_combat_restore",core.actors.reconstruct(scope,actor_ticket,saved,[]).get("kind"))
	check("physical fatigue recovery uses authorized MAGIC intake",true,effects.apply("player","recover","fatigue",1000000).ok)
	v = core.actors.vital_projection(scope,"player")
	request.operation = "settlement-exhaustion-resolved"; request.revision = v.revision; request.context.action = "resolve"
	for role in exhaustion_roles: exhaustion_roles[role].request = request.duplicate(true)
	check("physical delivered exhaustion resolution releases its own hold",true,core.actors.activity_intake(exhaustion_roles,request).ok and core.gates.simulation())
	effects.prevention = "none"
	effects.apply("player","heal","health",1000000)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	clear_actors()

func terminal_checks(shell: Control) -> void:
	var attacker := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	motion_facts.source_index = 0
	physical.faults.after_health_commit = true
	var before := health("player")
	check("physical terminal setup retains issued health",false,enemy_swing(attacker.actor).ok)
	check("physical terminal setup committed only first natural",before-3,health("player"))
	var pending: Dictionary = core.combat.projection(scope,attacker.actor).state.attack
	var id: String = pending.id
	var draws := combat_draws()
	effects.apply("player","damage","health",1000000000)
	check("physical unrelated real player death preserves coordinator","dead",core.snapshot().status)
	check("physical terminal outstanding receipt can acknowledge",true,retry_enemy().ok)
	var retained: Dictionary = core.combat.result(scope,id).receipt.outcome.settlement
	check("physical terminal recovery stops unissued components",[1,3],[retained.components.size(),retained.actual_loss])
	check("physical terminal recovery cannot reroll",draws,combat_draws())
	check("physical terminal recovery cannot resurrect or clear death",[0,"dead"],[health("player"),core.snapshot().status])
	check("physical pending NPC defeat does not replace player death",true,core.actors.terminal_projection(scope,"player").dead)
	physical.faults.erase("after_health_commit")
	var old_request: Dictionary = physical._targets[id].request.duplicate(true)
	var old_intake: Dictionary = physical._issued.values().back().duplicate(true)
	check("physical return lifecycle admits retirement","Succeeded",core.request({"id":"physical-retire","mode":"return","origin":scope}).kind)
	check("physical retirement clears scoped operation authority",[false,0,0],[physical.available(),physical._targets.size(),physical._issued.size()])
	check("physical replacement scope admission","pending",core.request({"id":"physical-replacement","mode":"new","origin":""}).kind)
	var replacement: Dictionary = core.snapshot()
	check("physical stale settlement cannot enter replacement",false,physical.resolve(old_request).ok)
	check("physical stale CHAR receipt cannot enter replacement",false,core.actors.vital_intake(physical,old_intake).ok)
	check("physical stale delivery preserves replacement lifetime",replacement,core.snapshot())

func _preview_text() -> String:
	var r: Dictionary = combat.readiness()
	var p: Dictionary = core.actors.vital_projection(scope,"player")
	var a: Dictionary = combat.projection().attack
	var lines := "ORDERED MELEE · REAL OWNER OUTCOMES\n\nX ready · Z hand · Right mouse attack\nEnter cursor · I inventory · Esc menu\nClassic first-person art follows COMBAT timing.\n\nPlayer health: %s / %s\nFatigue: %s internal units\nSource: %s · hand %s\nPhase: %s\n" % [p.get("current",{}).get("health","unavailable"),p.get("maximum",{}).get("health","?"),p.get("current",{}).get("fatigue","?"),r.get("source",{}).get("profile",r.get("source",{}).get("kind","unavailable")),combat.projection().hand,a.get("phase","idle")]
	for actor in core.enemies.sensory_roster(scope): lines += "Enemy health: "+str(health(actor))+"\n"
	var receipt := latest_receipt()
	if not receipt.is_empty(): lines += "\nLast result: %s\nResolved physical: %s\nActual primary loss: %s\nRestored by prevention: %s\n" % [receipt.kind,receipt.resolved_total,receipt.actual_loss,receipt.restored]
	lines += "\nCHAR owns health, fatigue and raw practice.\nITEM owns condition and break cleanup.\nMAGIC restrictions/prevention are controlled.\nClassic art is cosmetic; death omission is no corpse."
	return lines
func human_preview(shell: Control, fixture: Dictionary) -> void:
	preview_movement = true
	var previous_interactive: bool = shell.fixture.get("interactive_review",false)
	shell.fixture.interactive_review = true # Deterministic review focus, like NPC previews.
	shell_owner.focus_changed(true)
	mode("press")
	check("physical preview stock inventory bound",true,shell_owner.bind_inventory(controlled,view_context()).ok)
	var original_facing: Dictionary = shell_owner.view.capture_facing(scope)
	shell_owner.view.place_facing(scope,{"version":1,"yaw":original_facing.yaw,"pitch":25.0})
	var chrome: Control = shell.panel.get_parent().get_parent()
	var tools := Button.new()
	tools.text = "Review tools · stationary scene"
	tools.tooltip_text = "This melee fixture has no player walking provider. Enter toggles cursor; Esc opens the menu."
	tools.add_theme_font_size_override("font_size",13)
	tools.position = Vector2(12,12)
	tools.toggle_mode = true
	shell.add_child(tools)
	motion_facts.medium.bounds = contact_course.actor_environment(contact_course.candidate.ticket).bounds
	var panel := PanelContainer.new()
	panel.anchor_left = 0; panel.anchor_right = 0; panel.anchor_bottom = 0
	panel.offset_left = 12; panel.offset_right = 370; panel.offset_top = 52; panel.offset_bottom = 470
	var style := StyleBoxFlat.new(); style.bg_color = Color(0.025,0.035,0.055,0.96)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,16)
	panel.add_theme_stylebox_override("panel",style)
	var scroll := ScrollContainer.new(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; panel.add_child(scroll)
	var column := VBoxContainer.new(); column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(column)
	var label := Label.new(); label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; label.size_flags_horizontal = Control.SIZE_EXPAND_FILL; label.add_theme_font_size_override("font_size",13); label.text = _preview_text(); column.add_child(label)
	var enemy := CheckButton.new(); enemy.text = "Enemy attacks (real health loss)"; enemy.toggled.connect(func(enabled: bool): controlled.enemy_enabled = enabled); column.add_child(enemy)
	var art := CheckButton.new(); art.text = "Classic enemy visuals"; art.button_pressed = true; art.toggled.connect(func(enabled: bool): shell_owner.enemy_visuals.enabled = enabled); column.add_child(art)
	var armory := OptionButton.new(); armory.name = "ReviewArmory"
	var weapons := {"Choose a review weapon":0,"Dagger":113,"Staff":115,"Longsword":120,"Mace":124,"Flail":125,"Warhammer":126,"Battle axe":127}
	for weapon_name in weapons: armory.add_item(weapon_name)
	armory.item_selected.connect(func(index: int):
		var template: int = weapons.values()[index]
		if template == 0: return
		var made := grant("dfu-item-"+str(template))
		if not made.ok: shell_owner.message = "Review ITEM construction unavailable."; return
		var equipped := execute(made.record,"equip","right-hand")
		if not equipped.ok: shell_owner.message = "Review equip rejected: "+str(equipped.get("kind","unavailable"))
		label.text = _preview_text())
	column.add_child(armory)
	var finished := {"done":false}
	var close := Button.new(); close.text = "Finish encounter"; close.pressed.connect(func(): finished.done = true); column.add_child(close)
	shell.add_child(panel)
	# The shell may redraw after a preference/owner change. Keep this fixture's
	# placeholder chrome hidden during play without claiming native reveal authority.
	var sync_chrome := func():
		var playing: bool = shell_owner.windows.top().is_empty() and not core.busy() and core.gates.gameplay_input() and shell_owner.quit_phase.is_empty()
		tools.visible = playing
		panel.visible = playing and tools.button_pressed
		if playing: chrome.hide()
	tools.toggled.connect(func(_enabled: bool): sync_chrome.call())
	chrome.visibility_changed.connect(sync_chrome)
	shell_owner.windows.changed.connect(sync_chrome)
	core.gates.changed.connect(sync_chrome)
	sync_chrome.call()
	for index in 3: await shell.get_tree().process_frame
	check("physical preview panel stays in viewport",true,shell.get_viewport_rect().encloses(panel.get_global_rect()))
	await capture(shell,"physical-encounter-ready")
	if fixture.get("review_smoke",false):
		check("review tools start collapsed",false,panel.visible)
		check("review fixture declares stationary player",true,shell_owner.ground == null or shell_owner.ground.scope.is_empty())
		shell_owner.render()
		check("review redraw keeps live shell chrome hidden",false,chrome.visible)
		tools.button_pressed = true
		check("review tools toggle opens panel",true,panel.visible)
		tools.button_pressed = false
		shell_owner.pause()
		shell_owner.render()
		check("review pause exposes stock menu",[true,false],[chrome.visible,tools.visible])
		var paused: Dictionary = shell_owner.windows.top()
		var hud: Control = shell_owner.vitals_view
		hud.refresh()
		check("review pause hides vitals",false,hud.is_visible_in_tree())
		var settings: Dictionary = shell_owner.windows.open("settings",scope)
		shell_owner.render()
		hud.refresh()
		check("review settings hide native vitals",false,hud.is_visible_in_tree())
		var composition: Node = shell.controller.providers.view_composition
		var sampled_before: bool = composition.configuration.hud_pixelated
		check("review sampled HUD preference applies",true,composition.select("hud_pixelated",true).ok)
		hud.refresh()
		check("review settings hide sampled vitals",false,hud.is_visible_in_tree())
		await capture(shell,"physical-settings-no-vitals")
		shell_owner.windows.close(settings.id)
		hud.refresh()
		check("review closing settings keeps paused HUD hidden",false,hud.is_visible_in_tree())
		shell_owner.windows.close(paused.id)
		shell_owner.render()
		hud.refresh()
		check("review resume restores sampled vitals",true,hud.is_visible_in_tree())
		check("review HUD preference restores",true,composition.select("hud_pixelated",sampled_before).ok)
		check("review resume clears chrome and restores collapsed tools",[false,true,false],[chrome.visible,tools.visible,panel.visible])
		await capture(shell,"physical-live-view-polish")
		var before := health(core.enemies.sensory_roster(scope)[0]); var cost := fatigue()
		press("attack"); update(1000000000); update(1000000000)
		label.text = _preview_text()
		for index in 3: await shell.get_tree().process_frame
		check("physical preview stock input applies health",true,health(core.enemies.sensory_roster(scope)[0]) < before)
		check("physical preview input charges one swing",11,cost-fatigue())
		await capture(shell,"physical-player-hit")
		var actor: String = core.enemies.sensory_roster(scope)[0]
		before = health("player")
		var incoming := enemy_swing(actor)
		check("physical preview enemy owner applies health",true,incoming.ok and health("player") < before)
		label.text = _preview_text()
		for index in 3: await shell.get_tree().process_frame
		await capture(shell,"physical-enemy-hit")
		if fixture.get("review_defeat",false):
			for attempt in 64:
				if core.snapshot().status == "dead": break
				enemy_swing(actor)
			check("physical preview lethal owner reaches player death","dead",core.snapshot().status)
			# Exercise the same terminal owner and session exit used by human defeat.
			for index in 3: await shell.get_tree().process_frame
			shell_owner.render()
			check("physical preview defeat retains shell recovery controls",true,chrome.visible)
	else:
		core.gates.release(clock_hold,"player-course"); clock_hold = 0
		while is_instance_valid(shell) and shell.is_inside_tree() and core.snapshot().session == scope and not finished.done:
			sync_chrome.call()
			label.text = _preview_text()
			await shell.get_tree().process_frame
	chrome.visibility_changed.disconnect(sync_chrome)
	shell_owner.windows.changed.disconnect(sync_chrome)
	core.gates.changed.disconnect(sync_chrome)
	panel.free()
	tools.free()
	shell.fixture.interactive_review = previous_interactive
	shell_owner.view.place_facing(scope,original_facing)
	shell.panel.get_parent().get_parent().show()
	preview_movement = false
func terminal(fixture: Dictionary) -> Dictionary:
	if contact_checks != null: contact_checks.dispose()
	var result := super.terminal(fixture)
	result.fixture = "physical-settlement-v1"
	result.downstream = "Real bounded melee/health/ITEM paths; controlled absent effect and prevention providers; native SAVE and broader gates remain pending"
	return result

## HISTORICAL DEFAULT COURSE / reusable setup: old history/schema assertions here
## are not current acceptance gates. Do not recreate receipts, air.outcomes,
## activity_count or old native formats to make them pass. Current lifetime
## courses: ordinary_activity_cases, combat_transient_cases, impact_transient_cases
## and m2_consequence_cases. Rebuild old course assertions only when assigned.

extends "res://tests/item_equipment_cases.gd"
## Focused real CORE/DATA/TIME/MOVE/CHAR/ITEM and native contact course.
## WORLD/MAGIC state and effect consumers remain controlled; no damage/costs.
const PlayerData = preload("res://scripts/data/player_attacks.gd")
const PlayerInput = preload("res://scripts/input/player_combat_input.gd")
const PlayerTiming = preload("res://scripts/rule/player_timing.gd")
var combat: RefCounted
var shell_owner: RefCounted
var clock_hold := 0
var last_packet := {}
var readout: Label
var timing_override := TimingOverride.new()
var contact_course: Node3D
var contact_world: RefCounted
var contact_checks: RefCounted

func initial_actor_sources() -> Array:
	return [{"id":"controlled-speed","provider":sources}]
class TimingOverride:
	extends RefCounted
	var invalid := false
	func frame(v: Dictionary) -> float:
		return NAN if invalid else PlayerTiming.new().melee(v)*1.25

class PlayerParticipant:
	extends "res://tests/item_equipment_cases.gd".Participant
	var restrictions := {"paralyzed":false,"climbing":false,"casting":false,"ready_spell":false,"disabled":false}
	var marker_calls := 0
	var markers := {}
	var marker_failure := false
	var player_profile := "stock"
	var timing_only_contract := false
	var contact_world: RefCounted
	var contact_receipts := {}
	var contact_calls := 0
	var contact_failure := false
	var contact_callback: Callable
	var marker_callback: Callable
	func bindings() -> Array:
		var actor_service: Dictionary = actors.service_binding(items._scope if not items._scope.is_empty() else actors._actors.player.record.session)
		actor_service.player_actor = "player"
		var services: Array = [items.service_binding(),actor_service,{"role":"player-course-inventory","owner":"DEV","lifetime":"session","ready":true,"required":true,"provider":self,"item_contexts":[{"id":"player","custody":"equipment-review","pool":["dfu-item-113","dfu-item-115","dfu-item-109","dfu-item-124","dfu-item-129"],"worn":true,"copy":true,"collections":{"provider":"builtin.ordinary-v1","types":[]},"equipment":{"contract":"equipment-transition-v1","actor":"player","layout":"stock","provider":"controlled.equipment-v1","condition_providers":{"wear":"controlled.combat-v1"}}}]},{"role":"player-course-restrictions","owner":"COMBAT","lifetime":"session","ready":true,"required":true,"provider":self,"player_combat":true,"contact_contract":"player-contact-v1","contact_world":contact_world,"controlled_player_bow_lifecycle":true,"actor":"player","profile":player_profile},{"role":"contact-course-requester","owner":"LOC","lifetime":"session","ready":true,"required":true,"provider":self,"enemy_contexts":{"contact":["contact-slot"]}},{"role":"player-course-empty-sensing","owner":"NPC","lifetime":"session","ready":true,"required":true,"provider":self,"npc_perception":true},{"role":"player-course-empty-enemy-resolution","owner":"COMBAT","lifetime":"session","ready":true,"required":true,"provider":self,"enemy_attack_resolution":true}]
		if timing_only_contract:
			for service: Dictionary in services:
				if service.get("player_combat",false): service.erase("contact_contract"); service.erase("contact_world")
		return services
	# The direct NPC binding probe advances no sensing/attack loop. Unavailable
	# sensory/settlement integrations explicitly fail rather than invent facts.
	func perception_context(_r: Dictionary) -> Dictionary: return {"ok":false}
	func perception_relation(_r: Dictionary) -> Dictionary: return {"ok":false}
	func perception_outcome(_r: Dictionary) -> Dictionary: return {"ok":false}
	func attack_restrictions(_r: Dictionary) -> Dictionary: return {"ok":false}
	func attack_door(_r: Dictionary) -> Dictionary: return {"ok":false}
	func attack_resolve(_r: Dictionary) -> Dictionary: return {"ok":false}
	func player_attack_restrictions(_r: Dictionary) -> Dictionary:
		return {"ok":true,"provenance":"Controlled MAGIC/climbing restrictions; no WORLD entry"}.merged(restrictions,true)
	func player_abort_ready_spell(_r: Dictionary) -> Dictionary:
		restrictions.ready_spell = false
		return {"ok":true}
	func player_attack_marker(r: Dictionary) -> Dictionary:
		marker_calls += 1
		var key := JSON.stringify([r.session,r.operation])
		if not markers.has(key):
			markers[key] = {"ok":true,"operation":r.operation,"kind":"timing-only" if r.get("timing_only",false) else "contact-commitment-v1","controlled":true,"provenance":"Controlled contact acknowledgement; no damage, fatigue or practice settlement"}
			if marker_callback.is_valid(): marker_callback.call(r.duplicate(true))
		return {"ok":false} if marker_failure else markers[key].duplicate(true)

	func player_attack_contact(r: Dictionary) -> Dictionary:
		contact_calls += 1
		var key := JSON.stringify([r.session,r.operation])
		if not contact_receipts.has(key):
			contact_receipts[key] = {"ok":true,"operation":r.operation,"target":r.target,"kind":"contact-only-v1","controlled":true,"provenance":"Controlled Increment-3 consumer; no damage/cost/practice/wear"}
			if contact_callback.is_valid(): contact_callback.call(r.duplicate(true))
		return {"ok":false} if contact_failure else contact_receipts[key].duplicate(true)

func update(ns := 100000000, recognize := false) -> Dictionary:
	core.gates.release(clock_hold,"player-course")
	last_packet = core.calendar_interval(shell_owner,ns)
	var value: Dictionary = core.calendar.ordinary(shell_owner,last_packet)
	if value.ok: value = combat.advance(last_packet)
	if value.ok and recognize: shell_owner.player_combat_input.after_interval(last_packet)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	return value
func combat_draws() -> int: return core.randomness.snapshot().sources.combat.logical_count
func attack() -> Dictionary: return combat.projection().attack
func finish_attack() -> void:
	for index in 4:
		if attack().get("phase") in ["finished","cancelled"]: return
		update(1000000000)
func logical(action: String, down: bool) -> void:
	var event: InputEvent
	if action == "attack":
		event = InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT
	else:
		event = InputEventKey.new(); event.physical_keycode = KEY_X if action == "ready_weapon" else KEY_Z
	event.pressed = down
	shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
	shell_owner.deliver_input()
func press(action: String) -> void: logical(action,true); logical(action,false)
func mode(value: String) -> Dictionary:
	var controls: RefCounted = shell_owner.host.controller.controls
	controls.begin(); controls.set_response({"melee_mode":value})
	return controls.apply()
func render_readout() -> void:
	if not is_instance_valid(readout): return
	var p: Dictionary = combat.projection()
	var r: Dictionary = combat.readiness()
	var a: Dictionary = p.attack
	var src: Dictionary = r.get("source",{})
	readout.text = "IMP-019 · REACH / CONTACT\nNative physics · controlled NPC/LOC/effect consumer\nX ready · Z hand · Right mouse attack\nEnter cursor · I inventory · Esc menu\n\nDrawn: %s   Hand: %s   Available: %s\nSource: %s / %s\nPreparation L / R: %.2f / %.2f seconds\n\nAttack: %s   Direction: %s\nPhase: %s   Marker: %s\nElapsed / total: %.2f / %.2f seconds\nCancellation: %s\n\nCONTACT ONLY\nDamage / fatigue / practice / wear are not applied." % [p.drawn,p.hand,r.get("available",false),src.get("kind","unavailable"),src.get("profile","none"),float(p.preparation_ns.left)/1e9,float(p.preparation_ns.right)/1e9,a.get("id","none"),a.get("direction","none"),a.get("phase","idle"),a.get("marker",false),float(a.get("elapsed_ns",0))/1e9,float(a.get("duration_ns",0))/1e9,a.get("cancellation","none")]

	if a.has("contacts"):
		var work: Dictionary = a.contacts
		readout.text += "\n\nPurpose: "+str(work.get("purpose","pending"))+"\nInitial order: "+str(work.get("initial",[]).map(func(c: Dictionary): return c.actor))+"\nHandoffs: "+str(work.get("completed",[]).map(func(c: Dictionary): return str(c.target)+": "+str(c.status)))+"\nCentral: "+str(work.get("central",{}).get("target","none"))

func create_participant() -> RefCounted: return PlayerParticipant.new()
func configure_combat_content(_controller: RefCounted, _root: String, _package: Dictionary) -> void: pass
func extra_publication_checks(_controller: RefCounted, _root: String) -> void: pass
func expected_profile() -> Dictionary: return {"frames":7,"fatigue":12}
func configure_capture(_capture: Dictionary) -> void: pass
func publication_probe_enabled() -> bool: return true

func prepare_player_geometry(shell: Control) -> bool:
	contact_checks = preload("res://tests/player_contact_cases.gd").new()
	await contact_checks.prepare(self,shell)
	return true

func complete_player_entry(_shell: Control) -> bool:
	return core.complete_baseline(core.ticket(),{"ok":true,"services":controlled.bindings()}) and core.snapshot().ready

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	sandbox = fixture.sandbox
	shell_owner = shell.session_shell
	var controller: RefCounted = shell.controller
	# Invalid selected content is rejected atomically before repaired publication.
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/player_attacks.json"))
	preload("res://tests/player_contact_cases.gd").content(baseline)
	# Human review demonstrates stock contact behavior. Automated qualification
	# separately exercises weapon/direction mappings, caps and wall-stop sweeps.
	if fixture.get("interactive_review",false): baseline.entries[0].value.contact.mappings.clear()
	var root: String = controller.mods.root.path_join("Mods/Player")
	var package := manifest("player.course")
	package.capabilities = ["data."+PlayerData.VERSION,"data.npc-archetypes-v1","data.layout-inputs-v1"]; package.content = ["player.json","zz-added.json","zz-patch.json","contact-layout.json","contact-slot.json"]
	preload("res://tests/player_contact_cases.gd").owner_content(self,root)
	write(root.path_join("mod.json"),JSON.stringify(package))
	controller.providers.formulas.stage("player.course","1.0.0",[{"hook":"combat.melee-frame","contract":PlayerTiming.CONTRACT,"callback":timing_override.frame}])
	var contribution := baseline.duplicate(true)
	contribution.operation = "replace"; contribution.entries.reverse()
	contribution.entries[0].value.frames = 7
	contribution.entries[0].value.directions.reverse()
	write(root.path_join("player.json"),JSON.stringify(contribution))
	var alternate: Dictionary = baseline.entries[0].value.duplicate(true); alternate.switch_ticks = 500
	write(root.path_join("zz-added.json"),JSON.stringify({"domain":PlayerData.DOMAIN,"path":"profiles","operation":"add","entries":[{"id":"course-extra","value":alternate}]}))
	write(root.path_join("zz-patch.json"),JSON.stringify({"domain":PlayerData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"frames":8,"fatigue":12}}]}))
	var loose_contact: Dictionary = baseline.entries[0].value.contact.duplicate(true)
	loose_contact.profiles["loose-proof"] = loose_contact.profiles.stock.duplicate(true)
	loose_contact.profiles["loose-proof"].reach = 2.5
	write(controller.mods.root.path_join("Overrides/player.json"),JSON.stringify({"domain":PlayerData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"frames":7,"contact":loose_contact}}]}))
	configure_combat_content(controller,root,package)
	controller.mods.rescan(); controller.mods.edit("player.course","toggle")
	if publication_probe_enabled():
		var invalid := contribution.duplicate(true); invalid.entries[0].value.contact.profiles.stock.cap = -1
		write(root.path_join("player.json"),JSON.stringify(invalid)); controller.mods.rescan()
		controller.select_folder(fixture.classic_source)
		check("player invalid publication atomic",[false,-1],[controller.prepared_content.ok,controller.providers.definitions.content_ticket()])
		write(root.path_join("player.json"),JSON.stringify(contribution)); controller.mods.rescan()
	else: controller.select_folder(fixture.classic_source)
	extra_publication_checks(controller,root)
	# Captured loose frame override wins over the repaired package replace/patch.
	var started := Time.get_ticks_usec()
	var published: Dictionary = controller.continue_to_menu("run")
	observations.complete_composition_usec = Time.get_ticks_usec()-started
	check("player complete composition publication",true,published.ok)
	if not published.ok:
		observations.publication = {"ok":published.get("ok",false),"kind":published.get("kind",""),"issues":published.get("issues",[])}
		return terminal(fixture)
	core = shell_owner.core; item_owner = core.items; combat = core.player_combat
	controlled = create_participant(); controlled.items = item_owner; controlled.actors = core.actors
	core.provider = controlled; core.startup_route_changed("main_menu")
	check("player normal CORE admission pending","pending",core.request({"id":"player-course","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	actor_ticket = core.ticket()
	var capture_data: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("player")
	# Use a published portrait so the stock inventory can compose the real doll.
	capture_data.identity.portrait = "classic-00"
	capture_data.skills.erase("added-skill"); capture_data.choices.custom_career = {"traits":[]}
	configure_capture(capture_data)
	check("player real CHAR initialized",true,core.actors.fresh(scope,core.ticket(),capture_data,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},initial_actor_sources()).ok)
	if not await prepare_player_geometry(shell): return terminal(fixture)
	controlled.contact_world = contact_world
	check("player normal CORE readiness",true,await complete_player_entry(shell))
	if not core.snapshot().ready: observations.state = core.snapshot(); return terminal(fixture)
	storage.player = item_owner.collections.execute(controlled,request().merged({"action":"create","name":"inventory"})).collection.id
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	check("player selected mod profile retained",expected_profile().frames,combat.profile().value.frames)
	var selected_record: Dictionary = controller.providers.definitions.query(PlayerData.DOMAIN,"profiles","stock").record
	check("player loose provenance wins","@loose",selected_record.fields.frames.provider)
	check("contact loose provenance wins","@loose",selected_record.fields.contact.provider)
	check("contact loose profile addition retained",2.5,combat.profile().value.contact.profiles["loose-proof"].reach)
	check("player package patch retained",expected_profile().fatigue,combat.profile().value.fatigue)
	check("player added profile published",true,controller.providers.definitions.query(PlayerData.DOMAIN,"profiles","course-extra").ok)
	shell_owner.render() # Normal stock render attaches current control consumers.
	if fixture.get("interactive_review",false): return await review_player(shell,fixture)
	var p: Dictionary = combat.profile().value
	var timing := PlayerTiming.new()
	for speed in [0,50,100,115,180,1000000]:
		var input := {"speed":speed,"profile":p,"source":{"kind":"natural"},"hand":"right","direction":"up"}
		check("player frame formula "+str(speed),true,absf(maxf(1.0/60.0,3.0*(115.0-speed)/980.0)-timing.melee(input)) < 1e-14)
		check("player bow formula "+str(speed),maxf(0.1,(10.0*(100.0-speed)+800.0)/980.0),timing.bow(input))
	for field in ["divisor","melee_min","bow_min","frames","marker","threshold","neutral","preparation_ticks"]:
		var bad: Dictionary = p.duplicate(true); bad[field] = {}
		check("player malformed "+field,true,not PlayerData.new().validate_record("bad",bad).is_empty())
	var aliases := p.duplicate(true); aliases.directions.append(aliases.directions[0])
	check("player duplicate direction rejected",true,not PlayerData.new().validate_record("bad",aliases).is_empty())
	check("player invalid duration rejected",false,PlayerTiming.valid_output(PlayerTiming.HOOKS[0],{"profile":p},NAN))
	check("player too small override rejected",false,PlayerTiming.valid_output(PlayerTiming.HOOKS[0],{"profile":p},0.001))
	check("player elapsed milliseconds truncation",1234,PlayerTiming.elapsed_milliseconds(1234999999).value)
	check("player elapsed milliseconds invalid rejects",false,PlayerTiming.elapsed_milliseconds(-1).ok)
	for pair in [[Vector2.RIGHT,"right"],[Vector2.LEFT,"left"],[Vector2.UP,"up"],[Vector2.DOWN,"down"],[Vector2(-1,1),"down-left"],[Vector2(1,1),"down-right"],[Vector2(1,-1),"up"],[Vector2(-1,-1),"up"]]:
		check("player direction "+pair[1]+str(pair[0]),pair[1],PlayerInput.direction(pair[0],p))
	check("player zero gesture no direction","",PlayerInput.direction(Vector2.ZERO,p))
	var boundary_expected := ["right","right","up","up","up","up","up","up","up","up","up","up","left","left","down-left","down-left","down-left","down-left","down","down","down-right","down-right","down-right","down-right"]
	for section in 24:
		var angle := deg_to_rad(float(section*15))
		check("player angular boundary "+str(section*15),boundary_expected[section],PlayerInput.direction(Vector2(cos(angle),-sin(angle)),p))
	var draws := combat_draws()
	check("player sheathed rejection",false,combat.admit().ok)
	check("player rejection no draw",draws,combat_draws())
	logical("attack",true)
	press("ready_weapon")
	check("player stock X draws",true,combat.readiness().drawn)
	update(10000000,true)
	check("player held before readiness cannot attack",true,attack().is_empty())
	logical("attack",false)
	check("player unsupported rejects","unsupported_direction",combat.admit("absent").kind)
	check("player unsupported no draw",draws,combat_draws())
	stock_preference_checks(shell)
	check("player stock controls press mode",true,mode("press").applied)
	press("attack")
	observations.first_attack_input = shell_owner.player_combat_input.last_result.duplicate(true)
	if attack().is_empty(): return terminal(fixture)
	check("player brief tap admitted","windup",attack().phase)
	check("player automatic exact one draw",draws+1,combat_draws())
	var first: Dictionary = attack()
	mode("gesture")
	check("player live mode change keeps captured attack",[first.id,first.direction,first.frame_ns],[attack().id,attack().direction,attack().frame_ns])
	mode("press")
	check("player checked timing override provider","player.course",first.providers.frame)
	var live: Dictionary = core.actors.vital_projection(scope,"player")
	sources.revision += 1; sources.contributions = [{"id":"speed-buff","kind":"attribute","target":"speed","value":10}]
	check("player live Speed changes through CHAR",true,core.actors.reconcile(scope,{},"player",live.revision,live.content).ok)
	check("player attack captures Speed and duration",[first.speed,first.frame_ns],[attack().speed,attack().frame_ns])
	check("player later live Speed actually changed",first.speed+10,core.actors.attack_capabilities(scope,"player").speed)
	press("attack"); press("ready_weapon"); press("switch_hand")
	check("player active requests expire",[first.id,true,"right",draws+1],[attack().id,combat.projection().drawn,combat.projection().hand,combat_draws()])
	var pause := core.gates.acquire("course-pause",scope,["simulation","input"])
	check("player pause no new clock",{},core.calendar_interval(shell_owner,1000000000))
	check("player pause timing retained",0,attack().elapsed_ns)
	core.gates.release(pause,"course-pause")
	check("player skipped marker crossed",true,update(1000000000).ok and controlled.markers.size() == 1)
	var calls: int = controlled.marker_calls
	check("player duplicate packet retained",true,combat.advance(last_packet).ok and controlled.marker_calls == calls)
	check("player captured frames immutable",7,attack().profile.frames)
	check("player marker obligations not falsely settled",[false,"hand-to-hand","critical-strike"],[attack().obligations.settled,attack().obligations.practice_skill,attack().obligations.critical_skill])
	finish_attack()
	check("player rejected tap not queued",first.id,attack().id)
	check("player detached projection",true,detached())
	check("player explicit gesture no draw",true,combat.admit("up").ok and combat_draws() == draws+1)
	controlled.restrictions.paralyzed = true
	combat.readiness()
	check("player paralysis cancels premarker",["cancelled",false],[attack().phase,attack().marker])
	controlled.restrictions.paralyzed = false
	check("player cancelled marker never delivered",true,update(1000000000).ok and controlled.markers.size() == 1)
	controlled.restrictions.ready_spell = true
	press("ready_weapon")
	check("player uncast spell abort draws",true,combat.readiness().drawn and not controlled.restrictions.ready_spell)
	controlled.restrictions.casting = true
	press("ready_weapon")
	check("player casting hides preserves intent",[true,false],[combat.projection().drawn,combat.readiness().visible])
	controlled.restrictions.casting = false
	check("player casting end no automatic attack","cancelled",attack().phase)
	await equipment_checks()
	break_checks()
	await input_checks(shell)
	controller_checks()
	bow_checks()
	await retry_checks()
	automatic_checks()
	await contact_checks.run(self,shell)
	if DisplayServer.get_name() != "headless":
		await rendered_course(shell)
	var old_scope := scope
	var query_draws := combat_draws()
	var query_attack: String = attack().id
	var query_started := Time.get_ticks_usec()
	var queries_ok := true
	for index in 1000: queries_ok = combat.readiness().ok and queries_ok
	observations.cached_readiness_1000_usec = Time.get_ticks_usec()-query_started
	check("player cached readiness stays read only",[true,query_draws,query_attack],[queries_ok,combat_draws(),attack().id])
	var before_failure := combat_draws()
	timing_override.invalid = true
	check("player selected timing failure no fallback",false,combat.admit("up").ok)
	check("player timing failure draws nothing",before_failure,combat_draws())
	check("player timing failure enters CORE recovery",true,not core.snapshot().ready and not core.gates.safe)
	core.request({"id":"return-player-course","mode":"return","origin":scope}); core.confirm(core.ticket(),true)
	check("player retirement rejects stale result",false,combat.result(old_scope,first.id).ok)
	check("player retirement clears captured state",true,combat.projection().attack.is_empty() and combat.projection().session.is_empty())
	var controls: RefCounted = controller.controls
	controls.begin(); controls.set_response({"left_hand_bows":true,"melee_mode":"repeat","gesture_sensitivity":1.5})
	var persisted := FileAccess.get_file_as_string(controller.settings.path)
	controller.settings.adapter.faults.settings_stage = true
	var unsaved: Dictionary = controls.apply()
	check("player no session bow application",true,unsaved.applied and combat.left_hand_bows)
	check("player failed save remains applied",true,not unsaved.ok and controls.effective().response.melee_mode == "repeat")
	check("player failed save disk unchanged",persisted,FileAccess.get_file_as_string(controller.settings.path))
	controller.settings.adapter.faults.clear()
	check("player explicit retry saves effective settings",true,controls.retry_save().ok)
	controlled.player_profile = "course-extra"
	check("player bow preference fresh session admitted","pending",core.request({"id":"player-bow-course","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	check("player bow preference real CHAR fresh",true,core.actors.fresh(scope,core.ticket(),capture_data,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[]).ok)
	check("player bow preference real scope ready",true,core.complete_baseline(core.ticket(),{"ok":true,"services":controlled.bindings()}) and core.snapshot().ready)
	storage.player = item_owner.collections.execute(controlled,request().merged({"action":"create","name":"inventory"})).collection.id
	var bow_item: Dictionary = grant("dfu-item-129").record
	check("player optional left bow actual ITEM equip",true,execute(bow_item,"equip","left-hand").ok)
	var other_weapon: Dictionary = grant().record
	check("player optional left bow permits other weapon",true,execute(other_weapon,"equip","right-hand").ok and equipment().items.size() == 2)
	for index in 5: update(1000000000)
	press("ready_weapon"); press("switch_hand")
	check("player optional bow source identity",["left","bow",bow_item.id],[combat.projection().hand,combat.source().source.role,combat.source().source.id])
	check("player added mod profile switch delay",int(ceil(500.0*1e9/980.0)),combat.projection().preparation_ns.left)
	update(1000000000)
	check("player actual bow attack remains disabled","bow_not_delivered",combat.admit("up").kind)
	core.request({"id":"return-player-bow-course","mode":"return","origin":scope}); core.confirm(core.ticket(),true)
	await contact_checks.retirement_checks(self,capture_data)
	contact_checks.dispose()
	var value := terminal(fixture)
	value.fixture = "player-attacks-v1"
	value.downstream = "Native contact selection; controlled NPC/LOC state and effect acknowledgements; real damage/cost/practice/native SAVE/physical devices pending"
	return value
func stock_preference_checks(shell: Control) -> void:
	shell_owner.open_controls(); shell_owner.render()
	var consumed := InputEventMouseButton.new(); consumed.button_index = MOUSE_BUTTON_RIGHT; consumed.pressed = true
	shell_owner.action_input.observe(consumed) # GUI consumes: no unhandled accept.
	shell_owner.deliver_input()
	check("player UI consumed attack cannot reach owner",true,attack().is_empty())
	consumed.pressed = false; shell_owner.action_input.observe(consumed)
	var choice: OptionButton = shell.find_child("melee_mode",true,false)
	check("player stock melee mode control exposes three choices",3,choice.item_count if choice != null else 0)
	if choice != null:
		choice.select(1); choice.item_selected.emit(1)
	var applied := false
	for child in shell.panel.get_children():
		if child is Button and child.text == "Apply Controls": child.pressed.emit(); applied = true; break
	check("player stock preference handler applies mode",true,applied and shell.controller.controls.effective().response.melee_mode == "press" and shell_owner.player_combat_input._settings.melee_mode == "press")
	shell_owner.close_controls(); shell_owner.render()
func break_checks() -> void:
	var item: Dictionary = grant("dfu-item-113","player",1,5).record
	check("player break source equipped",true,execute(item,"equip","right-hand").ok)
	for index in 3: update(1000000000)
	check("player break attack starts",true,combat.admit("up").ok)
	var condition := preload("res://tests/item_condition_cases.gd").new(); condition.h = self
	check("player ordinary wear uses real ITEM",true,condition.apply(inspect(item),"wear",1).ok)
	combat.readiness()
	check("player positive condition wear keeps captured source",["windup",5],[attack().phase,attack().source.condition])
	check("player actual ITEM break",true,condition.apply(inspect(item),"wear",4).ok)
	condition.h = null
	check("player broken source cancels premarker",["cancelled",false],[attack().phase,attack().marker])
	check("player broken source never substituted",true,combat.source().source.kind == "natural" and not attack().source.id.is_empty())
func bow_checks() -> void:
	var recovery := preload("res://scripts/combat/captured_bow_recovery.gd").new()
	check("player controlled bow capture",true,recovery.capture(scope,"controlled-bow",800000000).ok)
	check("player bow invalid duration",false,preload("res://scripts/combat/captured_bow_recovery.gd").new().capture(scope,"invalid",NAN).ok)
	check("player bow cancellation starts captured cooldown",true,recovery.finish_or_cancel(scope,"controlled-bow").ok)
	recovery.advance(scope,1,100000000)
	var saved: Dictionary = recovery.projection()
	var repeated_capture: Dictionary = recovery.capture(scope,"controlled-bow",800000000)
	recovery.finish_or_cancel(scope,"controlled-bow"); recovery.advance(scope,1,100000000)
	check("player duplicate bow cancellation packet no recharge",700000000,recovery.projection().remaining_ns if repeated_capture.ok else -1)
	recovery.advance(scope,2,0)
	check("player suspended bow consumes no time",700000000,recovery.projection().remaining_ns)
	var restored := preload("res://scripts/combat/captured_bow_recovery.gd").new()
	check("player controlled bow restore",true,restored.restore(saved).ok)
	check("player bow restore retains remaining",700000000,restored.projection().remaining_ns)
	var windup := preload("res://scripts/combat/captured_bow_recovery.gd").new()
	windup.capture(scope,"controlled-before-release",800000000)
	var from_windup := preload("res://scripts/combat/captured_bow_recovery.gd").new()
	from_windup.restore(windup.projection())
	check("player load unfinished bow full captured recovery",[true,800000000],[from_windup.projection().recovering,from_windup.projection().remaining_ns])
	finish_attack()
	var owner_snapshot := {"session":scope,"attack":"controlled-owner-bow","captured_ns":800000000,"remaining_ns":600000000,"recovering":true,"last_interval":-1}
	check("player controlled bow owner restore",true,combat.controlled_bow_restore(controlled,"bow-restore",owner_snapshot).ok)
	var before: Dictionary = combat.projection()
	press("ready_weapon"); press("switch_hand")
	check("player bow cooldown rejects ready and hand",[before.drawn,before.hand],[combat.projection().drawn,combat.projection().hand])
	check("player bow cooldown rejects melee",false,combat.admit("up").ok)
	update(100000000)
	check("player bow uses real settled eligible time",500000000,combat.projection().bow_recovery.remaining_ns)
	combat.controlled_bow_restore(controlled,"bow-restore",owner_snapshot)
	combat.cancel_unreleased_for_restore(scope)
	check("player repeated bow restore cancel cannot recharge",500000000,combat.projection().bow_recovery.remaining_ns)
	update(1000000000)
	check("player bow recovery expiry restores availability",true,combat.readiness().available)
func joy(down: bool) -> void:
	var event := InputEventJoypadButton.new(); event.device = 7; event.button_index = 3; event.pressed = down
	shell_owner.action_input.observe(event); shell_owner.action_input.accept(event); shell_owner.deliver_input()
func axis(value: float) -> void:
	var event := InputEventJoypadMotion.new(); event.device = 7; event.axis = JOY_AXIS_RIGHT_X; event.axis_value = value
	shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
func controller_checks() -> void:
	finish_attack(); mode("gesture")
	var actions: RefCounted = shell_owner.action_input
	actions.connection_changed(7,true); actions.select_controller(7)
	axis(1.0); joy(true)
	var before: String = attack().id
	update(10000000,true)
	check("player controller tilted entry requires neutral",before,attack().id)
	axis(0.0); update(10000000,true); axis(1.0); update(10000000,true)
	check("player controller neutral deflection admitted",true,attack().id != before)
	check("player controller reserves applicable stick",true,not shell_owner.player_combat_input._stick_token.is_empty() and shell_owner.player_combat_input._mouse_token.is_empty())
	var facing: Vector2 = shell_owner.view.facing
	shell_owner.view.advance(0.016); shell_owner.view.advance(0.016)
	check("player captured controller cannot rotate actual view",facing,shell_owner.view.facing)
	before = attack().id; finish_attack(); update(10000000,true)
	check("player held controller tilt cannot repeat",before,attack().id)
	axis(0.0); update(10000000,true); axis(1.0); update(10000000,true)
	check("player controller next swing requires new neutral",true,attack().id != before)
	joy(false); actions.connection_changed(7,false); actions.select_controller(-1)
	# Disconnect may own an explicit recovery hold. Clear it through its owner.
	if actions.disconnect_pending(): actions.continue_keyboard()
func detached() -> bool:
	var copy: Dictionary = combat.projection(); copy.attack.profile.frames = 99
	return attack().profile.frames == 7
func equipment_checks() -> void:
	var dagger: Dictionary = grant().record
	var before: int = combat.projection().preparation_ns.right
	check("player actual ITEM equip",true,execute(dagger,"equip","right-hand").ok)
	var expected := int(ceil(500.0*1000000000.0/980.0))
	check("player source real identity",dagger.id,combat.source().source.id)
	check("player source real preparation",before+expected,combat.projection().preparation_ns.right)
	var no_op: Dictionary = execute(inspect(dagger),"equip","right-hand")
	check("player noop cannot recharge",[true,before+expected],[no_op.ok,combat.projection().preparation_ns.right])
	var left: Dictionary = grant("dfu-item-124").record
	check("player unselected hand equip",true,execute(left,"equip","left-hand").ok)
	var old: Dictionary = combat.projection().preparation_ns
	update(100000000)
	check("player both delays progress",[maxi(0,old.left-100000000),maxi(0,old.right-100000000)],[combat.projection().preparation_ns.left,combat.projection().preparation_ns.right])
	check("player preparation hides selected",false,combat.readiness().visible)
	press("ready_weapon"); check("player ready allowed during preparation",false,combat.projection().drawn)
	press("ready_weapon")
	for index in 4: update(1000000000)
	check("player preparation completed",true,combat.readiness().available)
	combat.admit("down")
	var source_attack: String = attack().id
	var unselected: Dictionary = grant("dfu-item-124").record
	check("player unselected source transition",true,execute(unselected,"equip","left-hand").ok)
	check("player unselected source preserves active swing",[source_attack,"windup"],[attack().id,attack().phase])
	var replacement: Dictionary = grant().record
	controlled.fail_delivery = true
	var command_value := command(replacement,"equip","right-hand")
	var committed: Dictionary = item_owner.equipment.execute(controlled,command_value)
	var delay: int = combat.projection().preparation_ns.right
	check("player lost equipment ack retains commitment","recovery_required",committed.kind)
	check("player replacement cancels unfinished",[source_attack,"cancelled",false],[attack().id,attack().phase,attack().marker])
	controlled.fail_delivery = false
	check("player exact equipment retry",true,item_owner.equipment.execute(controlled,command_value).ok)
	check("player equipment retry no recharge",delay,combat.projection().preparation_ns.right)
	check("player outgoing plus incoming ticks",2*expected,delay)
	var shield: Dictionary = grant("dfu-item-109").record
	check("player shield equip",true,execute(shield,"equip","left-hand").ok)
	check("player shield initial opposite","right",combat.projection().hand)
	press("switch_hand")
	check("player manual shield hand unarmed",["left","natural"],[combat.projection().hand,combat.source().source.kind])
	check("player shield defense remains equipped",true,inspect(shield).state.equipped)
	combat.readiness(); combat.readiness()
	check("player refresh no forced opposite","left",combat.projection().hand)
	press("switch_hand")
	for index in 4: update(1000000000)
func input_checks(shell: Control) -> void:
	check("player gesture mode applied",true,mode("gesture").applied)
	var before := combat_draws()
	logical("attack",true)
	var input: RefCounted = shell_owner.player_combat_input
	var event := InputEventMouseMotion.new(); event.relative = Vector2(60,0)
	shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
	event.relative = Vector2(-60,0); shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
	update(10000000,true)
	check("player opposing net gesture no attack",before,combat_draws())
	var id: String = attack().id
	event.relative = Vector2(30,0); shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
	update(1000000000,true); update(100000000,true)
	event.relative = Vector2(30,0); shell_owner.action_input.observe(event); shell_owner.action_input.accept(event); update(10000000,true)
	check("player rolling window expires old motion",id,attack().id)
	event.relative = Vector2(70,0); shell_owner.action_input.observe(event); shell_owner.action_input.accept(event); update(10000000,true)
	check("player mouse gesture chooses right",[true,"right",before],[attack().id != id,attack().direction,combat_draws()])
	check("player gesture reserves corresponding mouse",true,not input._mouse_token.is_empty() and input._stick_token.is_empty())
	var accepted: String = attack().id
	var facing: Vector2 = shell_owner.view.facing
	event.relative = Vector2(100,0); shell_owner.action_input.observe(event); shell_owner.action_input.accept(event)
	shell_owner.view.advance(0.016); shell_owner.view.advance(0.016)
	check("player captured mouse cannot rotate actual view",facing,shell_owner.view.facing)
	finish_attack(); update(10000000,true)
	check("player recovery motion discarded",accepted,attack().id)
	logical("attack",false)
	check("player release clears capture",true,input._mouse_token.is_empty() and input._stick_token.is_empty())
	shell_owner.view.advance(0.016); shell_owner.view.advance(0.016)
	check("player release never replays reserved motion",facing,shell_owner.view.facing)
	mode("repeat"); logical("attack",true)
	var repeated: String = attack().id
	finish_attack(); update(10000000,true)
	check("player held repeat fresh attack",true,attack().id != repeated)
	shell_owner.focus_changed(false)
	check("player stock focus hold preserves progressing attack",true,shell_owner._focus_hold != 0 and attack().phase == "windup")
	shell_owner.focus_changed(true)
	finish_attack(); repeated = attack().id; update(10000000,true)
	check("player invalidated hold disarmed",repeated,attack().id)
	logical("attack",false)
	mode("press")
	# Actual stock Controls handler plus separate application/save outcome.
	var controls: RefCounted = shell.controller.controls
	controls.begin(); controls.set_response({"left_hand_bows":true})
	var rejected: Dictionary = controls.apply()
	check("player bow option active session rejected",false,rejected.applied)
	check("player bow option rejection retains policy",false,combat.left_hand_bows)
func retry_checks() -> void:
	finish_attack()
	combat.admit("down")
	core.gates.release(clock_hold,"player-course"); clock_hold = 0
	core.combat.faults.after_packet_capture = true # Real earlier owner retains its packet.
	check("player earlier enemy failure holds stock frame",false,shell_owner.advance_calendar(0.1))
	core.combat.faults.clear()
	check("player earlier failure has not advanced player",0,attack().elapsed_ns)
	check("player earlier enemy retry delivers later timing",true,shell_owner.retry_enemy_attacks().ok)
	check("player earlier retry preserves eligible interval",100000000,attack().elapsed_ns)
	shell_owner.retry_enemy_attacks()
	check("player duplicate earlier retry cannot progress twice",100000000,attack().elapsed_ns)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	finish_attack()
	check("player retry test admitted",true,combat.admit("up").ok)
	controlled.marker_failure = true
	var failed := update(1000000000)
	var elapsed: int = attack().elapsed_ns
	var request_copy: Dictionary = attack().pending.duplicate(true)
	check("player marker failure explicit",false,failed.ok)
	combat.cancel("controlled_after_issued_marker")
	check("player cancellation retains issued obligation",request_copy,attack().pending)
	check("player newer packet blocked",false,combat.advance(last_packet.merged({"interval":last_packet.interval+1},true)).ok)
	controlled.marker_failure = false
	check("player exact marker retry",true,combat.advance(last_packet).ok)
	check("player retry no time duplication",elapsed,attack().elapsed_ns)
	check("player retry same issued identity",request_copy.operation,attack().outcome.operation)
	var calls: int = controlled.marker_calls
	combat.advance(last_packet)
	check("player duplicate marker no second consumer call",calls,controlled.marker_calls)
	check("player restore cancels unfinished",true,combat.cancel_unreleased_for_restore(scope).ok and attack().phase in ["cancelled","finished"])
	check("player restore retains marker receipt",true,attack().marker and not attack().outcome.is_empty())
	combat.admit("down")
	controlled.marker_failure = true
	core.gates.release(clock_hold,"player-course"); clock_hold = 0
	check("player stock failure holds simulation",false,shell_owner.advance_calendar(1.0))
	check("player stock failure retains session",true,core.snapshot().ready and core.gates.safe and not shell_owner._player_recovery_packet.is_empty())
	var packet_copy: Dictionary = shell_owner._player_recovery_packet.duplicate(true)
	check("player stock recovery blocks new time",false,shell_owner.advance_calendar(1.0))
	controlled.marker_failure = false
	check("player stock exact recovery handler",true,shell_owner.retry_player_attacks().ok)
	check("player stock recovery clears only own hold",true,shell_owner._player_recovery_packet.is_empty() and shell_owner._player_recovery_hold == 0 and last_packet.interval < packet_copy.interval)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
func automatic_checks() -> void:
	finish_attack()
	var before := combat_draws()
	var bytes := PackedByteArray(); bytes.resize(32)
	var independent: Dictionary = preload("res://scripts/rule/seed_derivation.gd").derive(bytes,"combat")
	var directions: Array = combat.profile().value.directions
	for index in before: independent.source.bounded(directions.size())
	var expected: Array = []; var actual: Array = []
	for index in 120:
		expected.append(directions[independent.source.bounded(directions.size()).value])
		var admitted: Dictionary = combat.admit()
		actual.append(admitted.get("direction","rejected"))
		finish_attack()
	check("player distinct uniform selector follows reordered profile",expected,actual)
	check("player one hundred twenty admissions exact draw count",before+120,combat_draws())
	check("player all six authored directions observable",6,actual.reduce(func(keys: Dictionary, direction: String): keys[direction] = true; return keys,{}).size())

func rendered_course(shell: Control) -> void:
	await contact_checks.review_setup(self,shell)
	shell.panel.get_parent().get_parent().hide()
	var panel := PanelContainer.new(); panel.position = Vector2(760,20); panel.custom_minimum_size = Vector2(500,560)
	var style := StyleBoxFlat.new(); style.bg_color = Color(0.025,0.04,0.065,0.96)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,18)
	panel.add_theme_stylebox_override("panel",style)
	readout = Label.new(); readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; readout.custom_minimum_size.x = 450; readout.add_theme_font_size_override("font_size",14)
	panel.add_child(readout); shell.add_child(panel)
	finish_attack(); combat.admit("up"); render_readout()
	await self.capture(shell,"player-windup")
	update(int(attack().marker_ns)); render_readout()
	await self.capture(shell,"player-marker")
	update(int(attack().frame_ns)); render_readout()
	await self.capture(shell,"player-recovery")
	finish_attack(); combat.admit("down"); controlled.restrictions.climbing = true; combat.readiness(); render_readout()
	await self.capture(shell,"player-cancellation")
	controlled.restrictions.climbing = false
	await contact_checks.review_setup(self,shell,"bars")
	combat.admit("up"); update(1000000000); render_readout()
	check("contact rendered gap handoff",true,not attack().contacts.initial.is_empty())
	await self.capture(shell,"player-gap")
	await contact_checks.review_setup(self,shell,"wall")
	combat.admit("up"); update(1000000000); render_readout()
	check("contact rendered central wall","central",attack().contacts.purpose)
	await self.capture(shell,"player-central-wall")
	finish_attack()
	panel.free(); readout = null
	shell.panel.get_parent().get_parent().show()

func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	await contact_checks.review_setup(self,shell)
	# Real stock input/time/Controls/inventory, controlled missing restriction and
	# timing consumers. This course supplies no WORLD New Game or damage provider.
	grant("dfu-item-113"); grant("dfu-item-124"); grant("dfu-item-109")
	check("player review stock inventory bound",true,shell_owner.bind_inventory(controlled,view_context()).ok)
	if fixture.get("review_smoke",false):
		check("player review inventory opens",true,shell_owner.inventory_view.open().ok)
		await shell.get_tree().process_frame
		await shell.get_tree().process_frame
		check("player review uses polished stock inventory",true,shell_owner.inventory_view._classic)
		var art: RefCounted = shell.controller.providers.inventory_art
		check("player review stock paperdoll composes",true,art.paperdoll(core,view_context(),equipment()).ok)
		await self.capture(shell,"player-review-inventory")
		shell_owner.inventory_view.close()
	var panel := PanelContainer.new()
	panel.anchor_left = 1; panel.anchor_right = 1; panel.anchor_bottom = 1
	panel.offset_left = -480; panel.offset_right = -12; panel.offset_top = 12; panel.offset_bottom = -12
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxFlat.new(); style.bg_color = Color(0.025,0.04,0.065,0.96)
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,18)
	panel.add_theme_stylebox_override("panel",style)
	var scroll := ScrollContainer.new(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; panel.add_child(scroll)
	var column := VBoxContainer.new(); column.size_flags_horizontal = Control.SIZE_EXPAND_FILL; column.mouse_filter = Control.MOUSE_FILTER_PASS; scroll.add_child(column)
	readout = Label.new(); readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; readout.size_flags_horizontal = Control.SIZE_EXPAND_FILL; readout.add_theme_font_size_override("font_size",13); readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(readout)
	var restriction_buttons: Array[CheckBox] = []
	for key in ["paralyzed","climbing","casting","ready_spell"]:
		var button := CheckBox.new(); button.text = "Controlled "+key.replace("_"," ")
		button.toggled.connect(func(value: bool): controlled.restrictions[key] = value; combat.readiness())
		column.add_child(button); restriction_buttons.append(button)
	var scenarios := HFlowContainer.new(); column.add_child(scenarios)
	for arrangement in ["cleave","reach","bars","wall","closed","open","moving","civilian"]:
		var button := Button.new(); button.text = arrangement.capitalize()
		button.pressed.connect(func(): await contact_checks.review_setup(self,shell,arrangement))
		scenarios.add_child(button)
	var close := Button.new(); close.text = "Finish course"; column.add_child(close)
	var completed := {"done":false}; close.pressed.connect(func(): completed.done = true)
	shell.add_child(panel)
	core.gates.release(clock_hold,"player-course"); clock_hold = 0
	var frames := 0
	while core.snapshot().session == scope and not completed.done:
		var gameplay_visible: bool = shell_owner.windows.top().is_empty() and core.gates.gameplay_input()
		panel.visible = gameplay_visible
		shell.panel.get_parent().get_parent().visible = not gameplay_visible
		render_readout(); frames += 1
		if fixture.get("review_smoke",false) and frames == 5: press("ready_weapon"); mode("press"); press("attack")
		if fixture.get("review_smoke",false) and frames == 110:
			check("contact review stock volume handoff",true,attack().get("contacts",{}).get("purpose") == "enemy" and attack().get("contacts",{}).get("initial",[]).size() == 2)
			close.grab_focus()
			await shell.get_tree().process_frame
			await shell.get_tree().process_frame
			check("contact review finish visible",true,shell.get_viewport_rect().encloses(close.get_global_rect()) and panel.get_global_rect().encloses(close.get_global_rect()))
			check("contact review scenario controls visible",true,shell.get_viewport_rect().encloses(scenarios.get_global_rect()))
			restriction_buttons[0].button_pressed = true
			check("contact review actual restriction handler",true,controlled.restrictions.paralyzed and not combat.readiness().visible)
			restriction_buttons[0].button_pressed = false
			check("contact review actual restriction clears",false,controlled.restrictions.paralyzed)
			await self.capture(shell,"player-review-contact")
		if fixture.get("review_smoke",false) and frames > 140: break
		await shell.get_tree().process_frame
	observations.player_course = {"frames":frames,"markers":controlled.markers.size(),"physical_device_qualification":false,"contact_only":true}
	panel.free(); readout = null
	contact_checks.dispose()
	return terminal(fixture)


extends "res://tests/physical_settlement_cases.gd"
## Increment-4 focused production-owner course; missing MAGIC/WORLD facts retain
## the base course's explicit controlled provenance. No native SAVE claim.
func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	shell_owner.combat_feedback._rng.seed = 190004
	observations.presentation_seed = 190004
	super.configure_combat_content(controller,root,package)
	package = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	package.capabilities.append_array(["data.first-person-visuals-v1","data.media-v1"])
	package.content.append_array(["view-media.json","view-profiles.json","feedback-profiles.json"])
	write(root.path_join("mod.json"),JSON.stringify(package))
	var model := preload("res://tests/combat_feedback_fixture.gd").animated_fixture()
	var file := FileAccess.open(root.path_join("view.glb.bytes"),FileAccess.WRITE); file.store_buffer(model); file.close()
	var sprite := Image.create(32,64,false,Image.FORMAT_RGBA8); sprite.fill(Color.TRANSPARENT)
	# Authored fixture replacement, deliberately distinct from stock classic art.
	for y in range(4,56):
		for x in range(13,19): sprite.set_pixel(x,y,Color.CORNFLOWER_BLUE)
	for y in range(48,53):
		for x in range(5,27): sprite.set_pixel(x,y,Color.GOLD)
	sprite.save_png(root.path_join("view.png"))
	write(root.path_join("view-media.json"),JSON.stringify({"domain":"media.assets","path":"exports","operation":"add","entries":[{"id":"view-model","value":{"schema":"media-declarations-v1","kind":"export","type":"model","file":"view.glb.bytes","profile":"animated-view-glb-v1"}},{"id":"view-sprite","value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"view.png","profile":"png-v1"}}]}))
	var blood_image := Image.create(8,8,false,Image.FORMAT_RGBA8); blood_image.fill(Color(0.8,0,0,0.6)); blood_image.save_png(root.path_join("blood.png"))
	file = FileAccess.open(root.path_join("impact.wav.bytes"),FileAccess.WRITE); file.store_buffer(FileAccess.get_file_as_bytes("res://content/media/verification/pcm-16-1-22050.wav.bytes")); file.close()
	var exports: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("view-media.json")))
	exports.entries.append_array([{"id":"blood-cue","value":{"schema":"media-declarations-v1","kind":"export","type":"image","file":"blood.png","profile":"png-v1"}},{"id":"impact-cue","value":{"schema":"media-declarations-v1","kind":"export","type":"audio","file":"impact.wav.bytes","profile":"pcm-wav-v1"}}])
	write(root.path_join("view-media.json"),JSON.stringify(exports))
	var feedback_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/feedback.json")).entries[0].value
	for profile in feedback_policy.profiles.values():
		profile.blood.images = [{"provider":"player.course","key":"blood-cue"}]
		profile.blood.flashing = true
		profile.impact = [{"provider":"player.course","key":"impact-cue"}]
	feedback_policy.profiles["specific-monster"] = feedback_policy.profiles.monster.duplicate(true)
	feedback_policy.models["course-monster"] = "specific-monster"
	write(root.path_join("feedback-profiles.json"),JSON.stringify({"domain":"av.combat-feedback","path":"profiles","operation":"replace","entries":[{"id":"stock","value":feedback_policy}]}))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/first_person.json")).entries[0].value
	var clips := {}; var sequences := {}
	for direction in ["idle","up","down","left","right","down-left","down-right"]:
		clips[direction] = "strike"; sequences[direction] = [{"provider":"player.course","key":"view-sprite"}]
	policy.profiles["course-model"] = {"kind":"model","asset":{"provider":"player.course","key":"view-model"},"clips":clips,"fov":70,"strike":0.4,"placements":{"left":{"position":[-0.4,-0.4,-1],"rotation":[0,0,0],"scale":[0.4,0.4,0.4]},"right":{"position":[-0.4,-0.4,-1],"rotation":[0,0,0],"scale":[0.4,0.4,0.4]}},"required":true}
	policy.profiles["course-sprite"] = {"kind":"sprite","sequences":sequences,"strike":0.4,"placements":{"left":{"anchor":[0.25,0.8],"scale":1.0,"mirror":false},"right":{"anchor":[0.75,0.8],"scale":1.0,"mirror":true}},"required":true}
	policy.sources.natural = {"left":"course-sprite","right":"course-model"}
	policy.profiles.dagger.required = true # Required-resource recovery qualification.
	write(root.path_join("view-profiles.json"),JSON.stringify({"domain":"av.first-person","path":"profiles","operation":"replace","entries":[{"id":"stock","value":policy}]}))
func owner_checks(shell: Control, _blade: Dictionary) -> void:
	finish_attack(); clear_actors()
	motion_facts.medium.bounds = contact_course.actor_environment(contact_course.candidate.ticket).bounds
	var setup := spawn()
	check("feedback isolated real actor constructs",true,setup.ok)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	shell_owner.enemy_visuals.synchronize()
	check("feedback isolated actual swing settles",true,swing().ok)
	var actor: String = setup.actor
	var movement: RefCounted = core.movement
	var feedback: Node3D = shell_owner.combat_feedback
	var before_draws := combat_draws()
	check("feedback retained positive intake proposes force",true,movement.knocked_back(actor))
	var r: Dictionary = physical._impulse_issued.values().back().duplicate(true)
	var strength: float = movement._impulses[actor].strength
	check("feedback impulse exact retry retained",true,movement.physical_impulse(physical,r).ok)
	check("feedback retry cannot refresh force",strength,movement._impulses[actor].strength)
	var forged := r.duplicate(true); forged.Dp += 1
	check("feedback changed impulse rejected",false,movement.physical_impulse(physical,forged).ok)
	var accepted_interval: int = movement._impulses[actor].interval
	var equal_swing: Dictionary = combat.admit("left")
	if equal_swing.ok:
		equal_swing = update(int(attack().marker_ns))
		last_settlement = latest_receipt()
	check("feedback equal independent swing settles",true,equal_swing.ok)
	check("feedback equal force does not stack","weaker-or-equal",last_settlement.components[0].knockback.kind)
	check("feedback equal force cannot refresh acceptance",accepted_interval,movement._impulses[actor].interval)
	before_draws = combat_draws()
	var event: Dictionary = {"session":scope,"operation":last_settlement.operation,"attack":last_settlement.attack,"actor":"player","target":actor,"model":"monster","point":Vector3(0,1,-1),"component":last_settlement.components[0].duplicate(true)}
	feedback.present(event)
	var choices: Dictionary = feedback.decisions.duplicate(true)
	feedback.present(event)
	check("feedback settled replay cannot reroll",choices,feedback.decisions.duplicate(true))
	check("feedback published mod blood is active",true,not feedback._blood.is_empty() and feedback._blood.front().profile.has("images"))
	check("feedback published mod audio is realized",true,feedback.playback._clips.has(JSON.stringify({"provider":"player.course","key":"impact-cue"})))
	check("feedback stable physical definition selects anatomy","specific-monster",feedback.decisions[JSON.stringify([last_settlement.operation,last_settlement.components[0].id,actor])].profile)
	var age: float = feedback._blood.back().elapsed
	feedback.advance(core._calendar_current); feedback.advance(core._calendar_current)
	check("feedback duplicate settled AV time cannot age new cues",[0.0,age],[age,feedback._blood.back().elapsed])
	check("feedback art and sound leave gameplay draws",before_draws,combat_draws())
	var p: Dictionary = combat.presentation()
	check("feedback narrow timeline omits histories",false,p.attack.has("contacts") or p.attack.has("outcome") or p.attack.has("profile"))
	var preferences: RefCounted = shell.controller.providers.combat_preferences
	check("feedback blood default on",true,preferences.value(preferences.BLOOD))
	check("feedback flashing default normal","normal",preferences.value(preferences.FLASH))
	check("feedback player pain default off",false,preferences.value(preferences.PLAYER_VOICES))
	shell_owner.windows.open("settings",scope)
	shell_owner.render()
	var settings_window: Dictionary = shell_owner.windows.top()
	var blood: CheckButton = shell.find_child("BloodEffects",true,false)
	check("feedback stock blood control exists",true,blood != null)
	if blood != null: blood.button_pressed = false
	check("feedback stock blood preference applies",false,preferences.value(preferences.BLOOD))
	var flashing: OptionButton = shell.find_child("FlashingEffects",true,false)
	check("feedback stock flashing control exists",true,flashing != null)
	var disk := FileAccess.get_file_as_string(shell.controller.settings.path)
	shell.controller.settings.adapter.faults.settings_stage = true
	if flashing != null: flashing.select(1); flashing.item_selected.emit(1)
	check("feedback stock flash applies despite save failure","reduced",preferences.value(preferences.FLASH))
	check("feedback failed preference save preserves disk",disk,FileAccess.get_file_as_string(shell.controller.settings.path))
	shell.controller.settings.adapter.faults.clear()
	check("feedback preference retry saves accepted state",true,shell.controller.settings.save_accepted().ok)
	check("feedback invalid flash rejected",false,preferences.select(preferences.FLASH,"rapid").ok)
	check("feedback rejected flash retains reduced","reduced",preferences.value(preferences.FLASH))
	shell_owner.windows.close(settings_window.id); shell_owner.render()
	for index in 2: await shell.get_tree().process_frame
	var visible := false
	for cue in feedback._blood: visible = visible or cue.node.visible
	check("feedback active blood suppression",false,visible)
	var enemy_instance: Dictionary = shell_owner.enemy_visuals.instances.get(actor,{})
	var hurt_images: Array = []
	if not enemy_instance.is_empty():
		for direction in enemy_instance.profile.value.states.hurt.directions: hurt_images.append_array(direction.images)
	check("feedback blood off treats baked classic hurt",true,not enemy_instance.is_empty() and not hurt_images.is_empty() and enemy_instance.get("image","") not in hurt_images)
	check("feedback preferences leave force",strength,movement._impulses[actor].strength)
	preferences.select(preferences.BLOOD,true)
	for index in 2: await shell.get_tree().process_frame
	visible = false
	for cue in feedback._blood: visible = visible or cue.node.visible
	check("feedback reduced suppresses active mod flashing",false,visible)
	preferences.select(preferences.FLASH,"off")
	for index in 2: await shell.get_tree().process_frame
	visible = false
	for cue in feedback._blood: visible = visible or cue.node.visible
	check("feedback off suppresses active mod flashing",false,visible)
	preferences.select(preferences.FLASH,"normal")
	for index in 2: await shell.get_tree().process_frame
	visible = false
	for cue in feedback._blood: visible = visible or cue.node.visible
	check("feedback normal restores eligible active mod cue",true,visible)
	check("feedback fraction threshold below",false,feedback.heavy(1,5))
	check("feedback fraction threshold above",true,feedback.heavy(2,5))
	check("feedback exact quarter threshold",true,feedback.heavy(2,8))
	var pose: Dictionary = core.enemies.placement.sensory_pose(scope,actor,r.layout)
	var original: Vector3 = pose.position
	check("feedback paused movement rejects advancement",false,movement.advance(last_packet).ok)
	check("feedback pause freezes force",strength,movement._impulses[actor].strength)
	core.gates.release(clock_hold,"player-course")
	var packet: Dictionary = core.calendar_interval(shell_owner,50000000)
	var result: Dictionary = core.calendar.ordinary(shell_owner,packet)
	if result.ok: result = core.sensing.advance(packet)
	if result.ok: result = core.combat.advance(packet)
	if result.ok: result = movement.advance(packet)
	observations.feedback_movement = result.duplicate(true)
	check("feedback actual MOVE impulse step",true,result.ok)
	pose = core.enemies.placement.sensory_pose(scope,actor,r.layout)
	check("feedback collision checked displacement",true,pose.ok and pose.position.distance_to(original) > 0 and pose.position.y == original.y)
	var remaining: float = movement._impulses.get(actor,{}).get("strength",0)
	check("feedback eligible time decays force",true,remaining < strength)
	check("feedback duplicate MOVE packet retained",true,movement.advance(packet).ok)
	check("feedback duplicate MOVE cannot decay twice",remaining,movement._impulses.get(actor,{}).get("strength",0))
	check("feedback suppression reaches enemy admission",true,core.combat._restrictions(actor).get("knockback",false))
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	check("feedback optional art failure cannot mutate health",176,health(actor))
	finish_attack()
	check("feedback later stronger swing settles",true,swing().ok)
	check("feedback stronger replaces decayed remainder","replaced",last_settlement.components[0].knockback.kind)
	check("feedback stronger replacement restores bounded force",strength,movement._impulses[actor].strength)
	pose = core.enemies.placement.sensory_pose(scope,actor,r.layout)
	var wall: StaticBody3D = contact_course.box(pose.position+Vector3(0,0,-0.5),Vector3(4,4,0.2),Color.SLATE_GRAY)
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	core.gates.release(clock_hold,"player-course")
	packet = core.calendar_interval(shell_owner,50000000)
	result = core.calendar.ordinary(shell_owner,packet)
	if result.ok: result = core.sensing.advance(packet)
	if result.ok: result = core.combat.advance(packet)
	if result.ok: result = movement.advance(packet)
	check("feedback actual wall step settles",true,result.ok)
	var stopped: Dictionary = core.enemies.placement.sensory_pose(scope,actor,r.layout)
	check("feedback wall cannot teleport or shove",true,stopped.position.distance_to(pose.position) < 0.1 and health(actor) == 164)
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	wall.free()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	clear_actors()
	check("feedback retirement clears force",false,movement.knocked_back(actor))
	var draws_before_art := combat_draws()
	finish_attack()
	check("feedback actual hand request selects sprite",true,combat.request_hand().ok)
	for index in 3: await shell.get_tree().process_frame
	check("feedback published dedicated sprite renders","sprite",shell_owner.first_person_visuals.diagnostic.get("kind",""))
	check("feedback actual hand returns right",true,combat.request_hand().ok)
	check("feedback actual ITEM unequip admits natural model",true,execute(inspect(_blade),"unequip").ok)
	for index in 3: update(1000000000)
	for index in 3: await shell.get_tree().process_frame
	check("feedback published animated model renders","animated-model",shell_owner.first_person_visuals.diagnostic.get("kind",""))
	if DisplayServer.get_name() != "headless":
		shell.panel.get_parent().get_parent().hide()
		await capture(shell,"feedback-animated-model")
		shell.panel.get_parent().get_parent().show()
	check("feedback art replacements preserve gameplay draws",draws_before_art,combat_draws())
	check("feedback actual ITEM restores classic weapon",true,execute(inspect(_blade),"equip","right-hand").ok)
	for index in 3: update(1000000000)
	for representative in [{"template":115,"file":"WEAPON01.CIF"},{"template":120,"file":"WEAPON04.CIF"},{"template":124,"file":"WEAPON05.CIF"},{"template":127,"file":"WEAPON08.CIF"}]:
		var made := grant("dfu-item-"+str(representative.template))
		check("feedback representative ITEM constructs "+str(representative.template),true,made.ok)
		if not made.ok: continue
		check("feedback representative ITEM equips "+str(representative.template),true,execute(made.record,"equip","right-hand").ok)
		for index in 8: update(1000000000)
		for index in 3: await shell.get_tree().process_frame
		var diagnostic: Dictionary = shell_owner.first_person_visuals.diagnostic
		var address: Variant = JSON.parse_string(diagnostic.get("key","[]"))
		check("feedback representative classic source "+str(representative.template),representative.file,address[0] if address is Array and not address.is_empty() else "")
		if representative.template == 124:
			shell_owner.first_person_visuals.faults.art_unavailable = true
			for index in 2: await shell.get_tree().process_frame
			check("feedback optional art failure is diagnosed","controlled-art-unavailable",shell_owner.first_person_visuals.diagnostic.get("kind",""))
			var optional_target := spawn()
			await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
			var health_before_art := health(optional_target.actor); var cost_before_art := fatigue()
			check("feedback optional art failure permits actual attack",true,swing().ok)
			check("feedback optional art failure preserves actual intake",true,last_settlement.actual_loss > 0 and health_before_art-health(optional_target.actor) == last_settlement.actual_loss)
			check("feedback optional art failure charges once",11,cost_before_art-fatigue())
			clear_actors(); finish_attack()
			shell_owner.first_person_visuals.faults.clear(); shell_owner.first_person_visuals.retry()
		if DisplayServer.get_name() != "headless" and representative.template in [115,127]:
			shell.panel.get_parent().get_parent().hide()
			await capture(shell,"feedback-weapon-"+str(representative.template))
			shell.panel.get_parent().get_parent().show()
	check("feedback representative checks keep captured source authority",true,execute(inspect(_blade),"equip","right-hand").ok)
	for index in 8: update(1000000000)
	shell_owner.first_person_visuals.faults.art_unavailable = true
	for index in 2: await shell.get_tree().process_frame
	check("feedback required art enters scoped recovery",true,shell_owner.first_person_visuals._required_hold != 0)
	shell_owner.first_person_visuals.faults.clear(); shell_owner.first_person_visuals.retry()
	for index in 3: await shell.get_tree().process_frame
	check("feedback required art retry releases its own hold",0,shell_owner.first_person_visuals._required_hold)
	check("feedback required art retry preserves independent pause",false,core.gates.simulation())
	# A new actor and a real failed acknowledgement exercise the retained required
	# COMBAT->NPC obligation after health has already committed.
	var next := spawn()
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	physical.faults.after_impulse_commit = true
	var health_before := health(next.actor)
	check("feedback lost impulse ack enters recovery",false,swing().ok)
	check("feedback lost ack preserves actual force",true,movement.knocked_back(next.actor))
	var draws := combat_draws()
	check("feedback impulse outstanding retry succeeds",true,retry_swing().ok)
	check("feedback retry preserves health and draws",[health_before-12,draws],[health(next.actor),combat_draws()])
	physical.faults.erase("after_impulse_commit")
	finish_attack()
	clear_actors()
	var started := spawn("duelist")
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	controlled.enemy_enabled = true; motion_facts.source_index = 1
	var started_attack := {}
	for index in 64:
		var ticking := update_enemy(62500000)
		if not ticking.ok: observations.started_attack = ticking; break
		started_attack = core.combat.presentation(scope,started.actor)
		if started_attack.get("active",false): break
	controlled.enemy_enabled = false
	check("feedback real enemy attack starts before force",true,started_attack.get("active",false))
	var enemy_attack_id: String = core.combat.projection(scope,started.actor).get("state",{}).get("attack",{}).get("id","")
	var player_health_before := health("player")
	check("feedback actual hit while enemy winds up",true,swing().ok)
	check("feedback force preserves already started identity",enemy_attack_id,core.combat.projection(scope,started.actor).get("state",{}).get("attack",{}).get("id",""))
	check("feedback already started attack progresses under force",true,update_enemy(1000000000).ok)
	check("feedback already started attack can commit",true,health("player") < player_health_before)
	clear_actors(); motion_facts.source_index = 0
	var lethal := spawn("humanoid")
	await shell.get_tree().physics_frame; await shell.get_tree().physics_frame
	check("feedback lethal setup actual CHAR intake",true,effects.apply(lethal.actor,"damage","health",health(lethal.actor)-5).ok)
	var lethal_result := swing()
	check("feedback lethal actual player hit",true,lethal_result.ok)
	if not lethal_result.ok: observations.lethal_feedback = lethal_result; return
	check("feedback lethal outcome saturates actual loss",[12,5,true],[last_settlement.components[0].Dp,last_settlement.actual_loss,last_settlement.components[0].death])
	check("feedback lethal suppresses ordinary force",false,movement.knocked_back(lethal.actor))
	var cue_id := JSON.stringify([last_settlement.operation,last_settlement.components[0].id,lethal.actor])
	check("feedback lethal suppresses surviving voice",null,feedback.decisions[cue_id].voice)
	check("feedback lethal retains eligible blood",true,feedback.decisions[cue_id].blood)
	clear_actors()
	finish_attack()
	check("feedback read-only projection setup admits",true,combat.admit("left").ok)
	controlled.restrictions.paralyzed = true
	var hidden: Dictionary = combat.presentation()
	check("feedback rendering cannot cancel owner attack",[true,false,false],[hidden.ok,hidden.visible,attack().cancelled])
	controlled.restrictions.paralyzed = false
	combat.cancel("controlled-projection-check-finished")
func terminal(fixture: Dictionary) -> Dictionary:
	var result := super.terminal(fixture)
	result.fixture = "combat-feedback-v1"
	return result

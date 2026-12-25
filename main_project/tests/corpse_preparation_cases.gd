extends "res://tests/physical_settlement_cases.gd"
## Selected real lethal swing course, not the historical combat matrix.
var review_root: Control
var retained_actors: Array = []
class DeathParticipant:
	extends "res://tests/physical_settlement_cases.gd".Participant
	var work_mode := "pending"
	var work_receipts := {}
	var work_calls: Array = []
	# This controlled QUEST participant never advances time.
	func rest_current(session: String, version: int) -> bool:
		return version == 1 and not session.is_empty() and items._scope == session
	func rest_query(_request: Dictionary) -> Dictionary:
		return {"kind":"blocked","revision":1,"reason":"restricted","cutoff":-1}
	func bindings() -> Array:
		var services := super.bindings()
		services.append({"role":"corpse-controlled-quest","rest_participant":{"id":"retrieval-quest","version":1,"roles":["guard"],"required":true,"fallback":"block"},"owner":"QUEST","lifetime":"session","required":true,"ready":true,"provider":self,"corpse_work":{"contract":"corpse-work-v1","controlled":true}})
		return services
	func corpse_committed(r: Dictionary, receipt: Dictionary) -> bool:
		return work_receipts.get(r.corpse+":"+r.phase)=={"ok":true,"request":r,"receipt":receipt}
	func corpse_work(r: Dictionary) -> Dictionary:
		work_calls.append(r.phase)
		if work_mode == "opaque": return {"ok":true,"request":r,"receipt":{"uncommitted":true}}
		if work_mode == "pending": return {"ok":false,"kind":"controlled-QUEST-pending"}
		var key: String = r.corpse+":"+r.phase
		if not work_receipts.has(key): work_receipts[key] = {"ok":true,"request":r.duplicate(true),"receipt":{"controlled-QUEST":key}}
		if work_mode == "lost" and r.phase == "killed": return {"ok":false,"kind":"controlled-lost-QUEST-ack"}
		return work_receipts[key].duplicate(true)

func complete_player_entry(shell: Control) -> bool:
	var observe := func(_previous: Dictionary, current: Dictionary, reason: String):
		if current.phase == "replacement" and not observations.has("entry_failure"): observations.entry_failure = reason
	core.state_changed.connect(observe)
	var ready := super.complete_player_entry(shell)
	core.state_changed.disconnect(observe)
	return ready
func create_participant() -> RefCounted:
	var p := DeathParticipant.new()
	effects = Effects.new(); motion_facts = preload("res://tests/attack_cases.gd").AttackFacts.new()
	p.effects = effects; p.facts = motion_facts
	for index in 40: p.slots.append("settlement-slot-"+str(index))
	p.slots.append("settlement-rear-slot"); p.slots.append("valid")
	return p
func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	preload("res://tests/enemy_construction_cases.gd").new().publish_course(controller.mods)
	# The inherited construction course includes a flying actor even though
	# this fixture spawns only grounded actors. Its body needs a matching policy.
	var slots_path: String = controller.mods.root.path_join("Mods/NPC/slots.json")
	var slots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(slots_path))
	for entry: Dictionary in slots.entries:
		if entry.id == "course-flying": entry.value.movement = "flying-melee"
	write(slots_path,JSON.stringify(slots))
	# This course exercises independent contributors and removal. Stock
	# shared alert is verified by the Privateer's Hold rest course.
	write(controller.mods.root.path_join("Overrides/alert-mode.json"),JSON.stringify({"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":{"encounters":{"alert_mode":"contributors"}}}]}))
	controller.mods.rescan(); controller.mods.edit("npc.course","toggle")
	controller.providers.declare_item_removal_provider("controlled.death-removal")
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	p.capabilities.append_array(["data.corpse-preparation-v1","data.loot-v1","data.enemy-visuals-v1","data.item-equipment-v1"])
	p.content.append_array(["corpses.json","loot.json","corpse-images.json","death-removal.json"])
	write(root.path_join("mod.json"),JSON.stringify(p))
	var ordinary: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/corpses.json")).entries[0].value
	var quest: Dictionary = ordinary.duplicate(true); quest.work = ["first-injury","killed","original-items"]
	var art: Dictionary = ordinary.duplicate(true)
	var image: String = "corpse-rat"
	art.art = image; art.female = "course-missing-art"; art.variants = {"custom-body":image}
	write(root.path_join("corpse-images.json"),JSON.stringify({"domain":"av.enemy-visuals","path":"catalog","operation":"add","entries":[{"id":"course-missing-art","value":{"schema":"enemy-visuals-v1","kind":"image","source":{"kind":"classic","archive":401,"record":4095,"frame":0},"world_size":[1,0.5],"pivot":[0.5,1],"provenance":{"source":"controlled unavailable selected record; tests cosmetic fallback"}}}]}))
	write(root.path_join("death-removal.json"),JSON.stringify({"domain":"item.equipment","path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-114","value":{"removal":{"provider":"controlled.death-removal","forced":"recovery-required","feedback":"resisted"}}}]}))
	write(root.path_join("corpses.json"),JSON.stringify({"domain":"combat.corpses","path":"profiles","operation":"add","entries":[{"id":"course-quest","value":quest},{"id":"course-art","value":art}]}))
	write(controller.mods.root.path_join("Overrides/corpses.json"),JSON.stringify({"domain":"combat.corpses","path":"profiles","operation":"patch","entries":[{"id":"course-art","value":{"provenance":{"source":"captured loose corpse art policy"}}}]}))
	write(root.path_join("loot.json"),JSON.stringify({"domain":"item.loot","path":"catalog","operation":"add","entries":preload("res://tests/loot_assignment_cases.gd").new().contributions()}))
	var npc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("settlement-archetypes.json")))
	for e: Dictionary in npc.entries:
		if e.id == "settlement-loadout": e.value.loot = {"profile":"enemy-course","body":"male-human","level":1}
		if e.value.kind == "archetype":
			e.value.corpse = "course-quest" if e.id == "settlement-striker" else "ordinary"
			if e.id == "settlement-ordinary": e.value.loadout = "settlement-loadout"
			if e.id == "settlement-duelist": e.value.corpse = "course-art"; e.value.corpse_form = {"gender":"female","variant":"custom-body"}
			if e.id == "settlement-humanoid": e.value.corpse = "course-art"; e.value.corpse_form = {"gender":"male","variant":"custom-body"}
			if e.id == "settlement-immune": e.value.loadout = "death-protected"
	var protected_loadout: Dictionary = npc.entries.filter(func(e: Dictionary): return e.id == "settlement-loadout")[0].value.duplicate(true)
	protected_loadout.erase("loot"); protected_loadout.entries[0].profile = "dfu-item-114"
	npc.entries.append({"id":"death-protected","value":protected_loadout})
	write(root.path_join("settlement-archetypes.json"),JSON.stringify(npc))
func corpse(actor: String) -> Dictionary: return core.corpses.projection(scope,actor)
func contents(actor: String) -> Dictionary:
	var s := corpse(actor)
	return core.items.collections.projection(core.enemies,{"session":scope,"context":s.corpse},s.container)
func settle_frames(shell: Control) -> void:
	await shell.get_tree().process_frame
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
func kill_by_swing(shell: Control, actor: String) -> void:
	effects.apply(actor,"damage","health",195)
	var struck := swing()
	observations["swing-"+actor] = struck
	check("corpse real lethal swing "+actor,true,struck.ok)
	await settle_frames(shell)
func retire_representation(actor: String) -> void:
	core.enemies.placement.remove(scope,actor)
	shell_owner.enemy_visuals.synchronize()
func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	core.corpses.probe = {"calls":[]}
	physical = core.physical
	core.enemies.placement.assembly = contact_course
	var made_blade: Dictionary = grant("dfu-item-113")
	check("corpse player ordinary source",true,made_blade.ok)
	if not made_blade.ok: return terminal(fixture)
	check("corpse player drawn through COMBAT",true,combat.request_ready().ok)
	check("corpse player actual equip",true,execute(made_blade.record,"equip","right-hand").ok)
	for index in 3: update(1000000000)
	var source := spawn()
	check("corpse actual NPC with assigned loot and gear",true,source.ok)
	if not source.ok: observations.spawn = source; return terminal(fixture)
	var state: Dictionary = core.enemies._residents[actors_made.back()]
	var before: Dictionary = core.items.collections.projection(core.enemies,{"session":scope,"context":source.actor},state.inventory)
	check("corpse real equipped ordinary item",true,before.entries.any(func(r: Dictionary): return r.state.equipped))
	check("corpse real assigned loot",true,state.loot_result.source==source.actor and state.loot_result.destination==state.inventory and not state.loot_result.empty and before.entries.size() > 1)
	var item_ids: Array = before.entries.map(func(r: Dictionary): return r.id)
	var unrelated := spawn("reaction")
	var unrelated_operation: String = actors_made.back()
	core.enemies.placement._bodies[unrelated.actor].node.position.x = 2.0
	core.enemies.placement._bodies[unrelated.actor].node.look_at(Vector3(0,core.enemies.placement._bodies[unrelated.actor].node.global_position.y,0))
	await settle_frames(shell); update_enemy(100000000)
	check("corpse two actual alert contributors",true,core.sensing.alert(scope,"course-dungeon").contributors.has(source.actor) and core.sensing.alert(scope,"course-dungeon").contributors.has(unrelated.actor))
	var draws: Dictionary = core.randomness.snapshot()
	core.enemies.faults.equipment_ack = true
	await kill_by_swing(shell,source.actor)
	var pending := corpse(source.actor)
	if not pending.get("ok",false): observations.no_death = pending; return terminal(fixture)
	check("corpse confirmed death immediate",true,core.actors.terminal_projection(scope,source.actor).dead)
	check("corpse failed acknowledgment retained",[false,"failed-with-recovery"],[pending.ready,pending.state])
	check("corpse equipped cleanup committed once",0,core.items.equipment.contribution_status(scope,source.actor).item_count)
	check("corpse pending access unavailable","remains-not-ready",core.corpses.access(scope,source.actor).kind)
	check("corpse dead sensing suppressed",false,core.enemies.sensory_actor(scope,source.actor).ok)
	check("corpse removes only dead threat",[false,true],[core.sensing.alert(scope,"course-dungeon").contributors.has(source.actor),core.sensing.alert(scope,"course-dungeon").contributors.has(unrelated.actor)])
	check("corpse cannot resolve dead attack profile",false,core.combat.profile(source.actor).get("ok",false))
	core.enemies.cancel(controlled,scope,unrelated_operation)
	check("corpse death keeps player alive","alive",core.snapshot().status)
	var feedback_count: int = shell_owner.combat_feedback.decisions.size()
	core.enemies.faults.clear(); core.corpses.faults.after_transfer = true
	var partial: Dictionary = core.corpses.resume(scope,source.actor)
	check("corpse committed transfer failure retained",[false,0,"controlled-after-transfer"],[partial.ready,partial.transfers.size(),partial.reason])
	check("corpse one destination after partial",1,contents(source.actor).entries.size())
	core.corpses.faults.clear()
	var ready: Dictionary = core.corpses.resume(scope,source.actor)
	check("corpse retry completes",[true,true,"ready"],[ready.ok,ready.ready,ready.state])
	check("corpse recovery adds no lethal feedback",feedback_count,shell_owner.combat_feedback.decisions.size())
	check("corpse same prepared identity",pending.corpse,ready.corpse)
	var after := contents(source.actor)
	check("corpse exact conserved IDs",item_ids,after.entries.map(func(r: Dictionary): return r.id))
	for original: Dictionary in before.entries:
		var actual: Dictionary = after.entries.filter(func(r: Dictionary): return r.id == original.id)[0]
		var expected: Dictionary = original.duplicate(true)
		expected.state.equipped = false
		for field in ["id","quantity","condition","maximum_condition","state","profile","material"]:
			check("corpse preserves "+str(original.id)+" "+field,expected[field],actual[field])
	check("corpse exclusive destination custody",true,after.entries.all(func(r: Dictionary): return r.custody.owner == ready.corpse))
	check("corpse source empty",0,core.items.collections.projection(core.enemies,{"session":scope,"context":source.actor},state.inventory).entries.size())
	var settled_draws: Dictionary = core.randomness.snapshot()
	check("corpse repeated real notification",true,core.enemies.confirm_defeat(core.actors,scope,source.actor,ready.event))
	check("corpse repeated resume immutable",ready,core.corpses.resume(scope,source.actor))
	for index in 20: corpse(source.actor)
	check("corpse inspect and retry zero draws",settled_draws,core.randomness.snapshot())
	check("corpse rejects conflicting death",false,core.enemies.confirm_defeat(core.actors,scope,source.actor,{}))
	check("corpse stale session rejects",false,core.corpses.resume("obsolete",source.actor).ok)
	check("corpse safe save rejects","unsupported_corpse_restore",core.items.persistence.capture(controlled,scope).kind)
	check("corpse death source true attribution",ready.event,core.actors.terminal_projection(scope,source.actor).event)
	check("corpse original location ticket",contact_course.candidate.ticket,ready.source.layout_ticket)
	check("corpse zero horizontal correction",[ready.source.pose.sole[0],ready.source.pose.sole[2]],[ready.placement.position[0],ready.placement.position[2]])
	check("corpse nonblocking physical actor",0,core.enemies.placement._bodies[source.actor].node.collision_layer)
	retire_representation(source.actor)
	check("corpse scene retirement keeps association",ready,corpse(source.actor))
	# Empty ordinary source, no grant and no implicit cleanup on empty.
	var empty := spawn("humanoid")
	await settle_frames(shell)
	core.corpses.faults.before_ready = true
	core.enemies.placement._bodies[empty.actor].node.position.x = 1.5
	effects.apply(empty.actor,"damage","health",1000000)
	await settle_frames(shell)
	check("corpse before publication retains empty container",[false,0],[corpse(empty.actor).ready,contents(empty.actor).entries.size()])
	core.corpses.faults.clear(); core.corpses.resume(scope,empty.actor)
	check("corpse valid empty ready",[true,true],[corpse(empty.actor).ready,corpse(empty.actor).empty])
	retire_representation(empty.actor)
	# Explicit required QUEST phases, controlled provider with lost response.
	var quest := spawn("striker")
	await settle_frames(shell)
	core.enemies.placement._bodies[quest.actor].node.position.x = -1.5
	effects.apply(quest.actor,"damage","health",1000000)
	await settle_frames(shell)
	check("corpse absent required provider pending",false,corpse(quest.actor).ready)
	if DisplayServer.get_name() != "headless":
		shell_owner.corpse_visuals.synchronize()
		check("corpse rendered pending label","Remains · unavailable",shell_owner.corpse_visuals.instances[quest.actor].label.text)
	check("corpse foreign provider refused",true,not core.corpses.bind_work(self,scope) and not core.corpses.quest_provider(controlled,scope))
	check("corpse controlled QUEST binding",true,core.corpses.bind_work(controlled,scope))
	check("corpse controlled pending remains",false,core.corpses.resume(scope,quest.actor).ready)
	controlled.work_mode = "opaque"
	check("corpse opaque receipt refused",false,core.corpses.resume(scope,quest.actor).ready)
	controlled.work_mode = "lost"
	core.corpses.resume(scope,quest.actor)
	check("corpse first injury before killed",["first-injury","first-injury","first-injury","killed"],controlled.work_calls.duplicate())
	check("corpse lost QUEST ack not ready",false,corpse(quest.actor).ready)
	var work_count: int = controlled.work_receipts.size()
	controlled.work_mode = "complete"
	if DisplayServer.get_name()=="headless":
		check("corpse checked QUEST recovery",true,core.corpses.resume(scope,quest.actor).ready)
	else:
		_visible_recovery(quest.actor)
	check("corpse no repeated QUEST commitments",work_count+1,controlled.work_receipts.size())
	check("corpse original addition after ready rejects",false,core.corpses.intake_route(controlled,scope,quest.actor,"original","original").get("intake_available",false))
	check("corpse late grant provider explicitly gated",false,core.corpses.intake_route(controlled,scope,quest.actor,"later","late").intake_available)
	check("corpse recovered arrow unavailable",false,core.corpses.intake_route(controlled,scope,quest.actor,"arrow","arrow").ok)
	check("unavailable routes leave no history",true,corpse(quest.actor).late.is_empty() and corpse(quest.actor).work.is_empty())
	retire_representation(quest.actor)
	# MOVE failures retain inventory and the captured live death pose.
	var blocked := spawn("duelist")
	await settle_frames(shell)
	var body: CharacterBody3D = core.enemies.placement._bodies[blocked.actor].node
	body.position.x += 0.6 # Controlled physical relocation before actual death.
	var obstruction := StaticBody3D.new(); var collision := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size = Vector3(0.5,0.3,0.5); collision.shape = box
	obstruction.add_child(collision); contact_course.add_child(obstruction)
	obstruction.global_position = Vector3(body.global_position.x,0.15,body.global_position.z)
	await settle_frames(shell)
	effects.apply(blocked.actor,"damage","health",1000000)
	await settle_frames(shell)
	var failed := corpse(blocked.actor)
	check("corpse obstruction recovery",[false,"corpse_obstructed"],[failed.ready,failed.reason])
	check("corpse captures current not spawn pose",true,failed.source.pose.sole[0] > 0.5)
	check("corpse placement failure preserves source inventory",true,core.items.collections.projection(core.enemies,{"session":scope,"context":blocked.actor},core.enemies._residents[actors_made.back()].inventory).entries.size() > 0)
	obstruction.free(); await settle_frames(shell)
	check("corpse bounded placement recovery",true,core.corpses.resume(scope,blocked.actor).ready)
	retire_representation(blocked.actor)
	var locked := spawn("immune")
	await settle_frames(shell)
	core.enemies.placement._bodies[locked.actor].node.position.x = 3.0
	effects.apply(locked.actor,"damage","health",1000000)
	await settle_frames(shell)
	check("corpse required removal participant gates",[false,"required_removal_provider"],[corpse(locked.actor).ready,corpse(locked.actor).reason])
	var locked_before: Dictionary = core.items.collections.projection(core.enemies,{"session":scope,"context":locked.actor},core.enemies._residents[actors_made.back()].inventory)
	core.corpses.resume(scope,locked.actor)
	check("corpse protected retry retains every unit",locked_before,core.items.collections.projection(core.enemies,{"session":scope,"context":locked.actor},core.enemies._residents[actors_made.back()].inventory))
	check("corpse protected item remains equipped",true,locked_before.entries[0].state.equipped)
	retire_representation(locked.actor)
	var unsupported := spawn("miss")
	await settle_frames(shell)
	core.enemies.placement._bodies[unsupported.actor].node.position.y += 4.0
	effects.apply(unsupported.actor,"damage","health",1000000)
	await settle_frames(shell)
	check("corpse unsupported death retained",[false,"corpse_unsupported"],[corpse(unsupported.actor).ready,corpse(unsupported.actor).reason])
	retire_representation(unsupported.actor)
	var started := Time.get_ticks_usec()
	for index in 1000: corpse(source.actor)
	observations.corpse_queries_1000_usec = Time.get_ticks_usec()-started
	observations.pre_death_rng = draws; observations.pre_death_items = before
	observations.ready = ready; observations.pending = pending
	var adapter := preload("res://scripts/data/corpses.gd").new()
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/corpses.json")).entries[0].value
	for field in ["radius","height","drop","slope"]:
		var invalid: Dictionary = policy.duplicate(true); invalid[field] = INF
		check("corpse rejects nonfinite "+field,false,adapter.validate_record("invalid",invalid).is_empty())
	var invalid_work: Dictionary = policy.duplicate(true); invalid_work.work = ["killed","first-injury"]
	check("corpse rejects reversed death work",false,adapter.validate_record("invalid",invalid_work).is_empty())
	check("corpse captured loose policy provenance","@loose",core.items.definitions.query("combat.corpses","profiles","course-art").record.fields.provenance.provider)
	await preference_checks(shell)
	await real_location_course(shell)
	if DisplayServer.get_name() != "headless": await render_review(shell,fixture.merged({"interactive_review":preview},true),[source.actor,empty.actor,quest.actor,blocked.actor,locked.actor])
	core.corpses.faults.clear(); core.enemies.faults.clear()
	observations.preparations = core.corpses.probe.duplicate(true)
	var result := terminal(fixture)
	result.fixture = "corpse-preparation-v1"
	if preview: write(str(fixture.sandbox).path_join("result.json"),JSON.stringify(result,"	"))
	return result
func _visible_recovery(actor: String) -> void:
	var visuals: Node = shell_owner.corpse_visuals
	var prefs: RefCounted = visuals.preferences
	var camera := Camera3D.new()
	contact_course.add_child(camera)
	var target: Vector3 = visuals.instances[actor].root.global_position
	camera.global_position = target+Vector3(0,1,1)
	camera.look_at(target)
	var viewport: Viewport = visuals.get_viewport()
	var view := preload("res://scripts/av/view_camera.gd")
	var prior: Dictionary = viewport.get_meta(view.KEY,{})
	view.bind(viewport,camera,camera)
	var messages := []
	var collect := func(id: String): messages.append([id,corpse(id).ready])
	visuals.visible_death.connect(collect)
	prefs.select(prefs.DEATH_TEXT,true)
	visuals.synchronize()
	check("no premature death text",[],messages.duplicate())
	check("corpse checked QUEST recovery",true,core.corpses.resume(scope,actor).ready)
	visuals.synchronize()
	core.corpses.resume(scope,actor)
	visuals.synchronize()
	check("single visible finalized death",[[actor,true]],messages)
	visuals.visible_death.disconnect(collect)
	prefs.select(prefs.DEATH_TEXT,false)
	view.unbind(viewport,camera)
	if not prior.is_empty(): viewport.set_meta(view.KEY,prior)
	camera.free()

func render_review(shell: Control, fixture: Dictionary, actors: Array) -> void:
	# Actual production representation in the actual checked physics course.
	shell_owner.corpse_visuals.diagnostic_labels = true
	shell_owner.corpse_visuals.synchronize()
	shell_owner.enemy_visuals.synchronize()
	check("corpse rendered five retained markers",5,shell_owner.corpse_visuals.instances.size())
	check("corpse rendered honest fallback",true,shell_owner.corpse_visuals.instances[actors[0]].fallback)
	check("corpse rendered no living duplicate",false,shell_owner.enemy_visuals.instances.has(actors[0]))
	check("corpse rendered female override selected","course-missing-art",shell_owner.corpse_visuals.instances[actors[3]].art)
	check("corpse rendered missing art fallback",true,shell_owner.corpse_visuals.instances[actors[3]].fallback)
	check("corpse rendered selected variant art",false,shell_owner.corpse_visuals.instances[actors[1]].fallback)
	check("corpse rendered recovery label","Remains · unavailable",shell_owner.corpse_visuals.instances[actors[4]].label.text)
	check("corpse rendered empty label","Empty remains",shell_owner.corpse_visuals.instances[actors[1]].label.text)
	var camera := Camera3D.new(); contact_course.add_child(camera)
	camera.global_position = Vector3(2.0,2.2,2.8); camera.look_at(Vector3(0,0,-1.5)); camera.current = true
	shell.panel.get_parent().get_parent().hide()
	shell_owner.vitals_view.hide(); shell_owner.first_person_visuals.hide()
	var panel := PanelContainer.new(); panel.position = Vector2(24,24); panel.custom_minimum_size = Vector2(440,0)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,18)
	panel.add_child(margin)
	var column := VBoxContainer.new(); column.add_theme_constant_override("separation",10); margin.add_child(column)
	var title := Label.new(); title.text = "CORPSE PREPARATION"; title.add_theme_font_size_override("font_size",24); column.add_child(title)
	var body_text := Label.new(); body_text.text = "One death · retained items · checked placement\nReady / empty / unavailable markers\nNonblocking remains; retrieval is the next increment.\nControlled QUEST / MAGIC prerequisites remain gated."; column.add_child(body_text)
	var toggle := CheckButton.new(); toggle.text = "Enemy death messages"; toggle.name = "DeathTextReview"
	var pref: RefCounted = shell.controller.providers.combat_preferences
	toggle.button_pressed = pref.value(pref.DEATH_TEXT)
	toggle.toggled.connect(func(v: bool): pref.select(pref.DEATH_TEXT,v))
	column.add_child(toggle)
	var exit := Button.new(); exit.text = "Close review"; column.add_child(exit)
	exit.pressed.connect(func(): shell.get_tree().quit())
	shell.add_child(panel); review_root = panel; toggle.grab_focus()
	await shell.get_tree().process_frame; await shell.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = shell.get_viewport().get_texture().get_image()
	check("corpse rendered capture",OK,image.save_png(str(fixture.sandbox).path_join("corpse-ready.png")))
	check("corpse review keyboard focus",true,toggle.has_focus())
	var claims: Dictionary = core.corpses.projection(scope,actors[0]).presentation.duplicate(true)
	shell_owner.corpse_visuals.instances[actors[0]].root.free()
	shell_owner.corpse_visuals.instances.erase(actors[0]); shell_owner.corpse_visuals.notices.clear()
	shell_owner.corpse_visuals.synchronize()
	check("corpse scene-only rebuild retains observation",claims,core.corpses.projection(scope,actors[0]).presentation)
	check("corpse duplicate finalized observation rejected",false,core.corpses.claim_finalized_text(shell_owner.corpse_visuals,scope,actors[0]))
	if fixture.get("interactive_review",false):
		shell.fixture.popup_preview = true; shell.fixture.review_smoke = false

func real_location_course(shell: Control) -> void:
	var helper := preload("res://tests/enemy_construction_cases.gd").new()
	var locations: Node = shell_owner.dungeon_assembly
	var old_layers := {}
	for body: CollisionObject3D in contact_course.find_children("*","CollisionObject3D",true,false):
		old_layers[body] = body.collision_layer; body.collision_layer = 0
	var geometry: Dictionary = helper.request(locations,"packs/npc.course#course")
	geometry.area = {"kind":"exterior"}
	var assembled: Dictionary = await helper.assemble(locations,geometry)
	check("corpse real LOC assembled",true,assembled.ok)
	if not assembled.ok: observations.real_LOC = assembled; return
	core.enemies.placement.assembly = locations
	await settle_frames(shell)
	var source: Dictionary = core.enemies.request(controlled,{"session":scope,"operation":"real-loc-death","context":"contact","slot":"valid","archetype":"course-monster","layout_ticket":assembled.ticket})
	check("corpse real LOC NPC source",true,source.ok)
	if source.ok:
		effects.apply(source.actor,"damage","health",1000000)
		await settle_frames(shell)
		var result := corpse(source.actor)
		check("corpse real LOC confirmed death ready",true,result.get("ready",false))
		observations.real_LOC = result
		if result.get("ready",false): check("corpse real LOC stable support",true,result.placement.support.has("record") and result.placement.support.policy == "original-static-geometry-v1")
		retire_representation(source.actor)
	core.enemies.placement.assembly = contact_course
	for body in old_layers:
		if is_instance_valid(body): body.collision_layer = old_layers[body]

func preference_checks(shell: Control) -> void:
	var preferences: RefCounted = shell.controller.providers.combat_preferences
	check("corpse finalized text defaults off",false,preferences.value(preferences.DEATH_TEXT))
	shell_owner.windows.open("settings",scope); shell_owner.render()
	var window: Dictionary = shell_owner.windows.top()
	var toggle: CheckButton = shell.find_child("DeathText",true,false)
	check("corpse stock death text control",true,toggle != null)
	if toggle == null: return
	toggle.button_pressed = true
	toggle.button_pressed = false
	check("corpse stock text preference applies",false,preferences.value(preferences.DEATH_TEXT))
	check("corpse text preference saved",false,shell.controller.settings.load_config(shell.controller.settings.path).get_value("combat","death_text"))
	var disk := FileAccess.get_file_as_string(shell.controller.settings.path)
	shell.controller.settings.adapter.faults.settings_stage = true
	toggle.button_pressed = true
	check("corpse text save failure still applies",true,preferences.value(preferences.DEATH_TEXT))
	check("corpse text failed save preserves disk",disk,FileAccess.get_file_as_string(shell.controller.settings.path))
	shell.controller.settings.adapter.faults.clear()
	check("corpse invalid text preference rejected",false,preferences.select(preferences.DEATH_TEXT,"true").ok)
	check("corpse rejected preference retains application",true,preferences.value(preferences.DEATH_TEXT))
	toggle.button_pressed = false
	check("corpse text restored saved off",false,preferences.value(preferences.DEATH_TEXT))
	shell_owner.windows.close(window.id); shell_owner.render()

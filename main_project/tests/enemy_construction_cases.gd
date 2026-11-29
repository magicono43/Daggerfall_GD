extends "res://tests/dungeon_cases.gd"
const EnemyData = preload("res://scripts/data/enemy_archetypes.gd")
const Health = preload("res://scripts/rule/enemy_health.gd")
var evidence := {}
var signals_seen := {"available":0,"activation":0}
var _entry: RefCounted
var _spell := ""

class Participant:
	extends "res://tests/controlled_session_provider.gd"
	func initialize_baseline(_ticket: Dictionary) -> Dictionary: return {"pending":true}

func npc_pose(x: float, y := 0.0, z := -5.0) -> Dictionary:
	return {"sole":[x,y,z],"forward":[0,0,-1]}

func fixed_material(_ticket: Dictionary, _mode: String) -> Dictionary:
	var bytes := PackedByteArray()
	bytes.resize(32)
	return preload("res://scripts/rule/seed_derivation.gd").validate_material(bytes)

func publish_course(mods: RefCounted) -> void:
	var ground := {"header":"00".repeat(8),"tiles":"00".repeat(256),"scenery":"ff".repeat(256)}
	var b := Layout.value("block",{"mode":"authored","format":"RMB","records":[],"structure":{"ground":ground,"automap":"00".repeat(4096),"buildings":[],"misc":[]}})
	var layout := Layout.value("layout",{"mode":"authored","location":"packs/classic#place-00001","placements":[{"id":"course","context":"exterior","block":"packs/npc.course#ground","transform":source_pose()}],"location_assembly":{"schema":"location-assembly-declarations-v1","ground_archive":2,"required_bindings":[],"hit_rules":[],"actor_environment":{"schema":"authored-actor-environment-v1","water":"dry","bounds":{"minimum":[0,-1,-102.4],"maximum":[102.4,10,0]},"provenance":{"source":"authored dry course; no water gameplay provider inferred"}}}})
	var package := manifest("npc.course")
	package.capabilities = ["data."+EnemyData.VERSION,"data.layout-inputs-v1"]
	package.content = ["layout.json","slots.json","monster.json"]
	write(mods.root.path_join("Mods/NPC/mod.json"),JSON.stringify(package))
	var wet := layout.duplicate(true)
	wet.data.location_assembly.actor_environment.water = "water"
	wet.data.location_assembly.actor_environment.provenance = {"source":"controlled static water context; no fluid gameplay provider"}
	write(mods.root.path_join("Mods/NPC/layout.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/npc.course","operation":"add","entries":[{"id":"ground","value":b},{"id":"course","value":layout},{"id":"wet","value":wet}]}))
	var slots: Array = []
	for id in ["valid","occupied","blocked","unsupported","alternative","exhausted","recovery","class","watch","custom","cancel","late-blocked","flying","equipment-recovery"]:
		var poses: Array = [npc_pose({"valid":5.0,"occupied":5.0,"blocked":8.0,"unsupported":11.0,"alternative":8.0,"exhausted":8.0,"recovery":17.0,"class":20.0,"watch":23.0,"custom":26.0,"cancel":29.0,"late-blocked":32.0,"flying":35.0,"equipment-recovery":38.0}[id],4.0 if id == "unsupported" else 0.0)]
		if id == "alternative": poses.append(npc_pose(14.0))
		if id == "exhausted": poses.append(npc_pose(8.0))
		slots.append({"id":id,"value":{"schema":EnemyData.VERSION,"kind":"slot","layout":"packs/npc.course#course","placement":"course","record":"@ground","archetypes":["course-"+("class" if id == "equipment-recovery" else (id if id in ["class","watch","custom","flying"] else "monster"))],"poses":poses,"required":id != "exhausted","provenance":{"source":"authored bounded qualification course"}}})
	var baseline: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries
	var flying: Dictionary = baseline.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	flying.body = "flying-body"
	var flying_body: Dictionary = baseline.filter(func(e: Dictionary): return e.id == "ground-humanoid")[0].value.duplicate(true)
	flying_body.locomotion = "flying"
	slots.append_array([{"id":"course-flying","value":flying},{"id":"flying-body","value":flying_body}])
	slots.append({"id":"wet-slot","value":{"schema":EnemyData.VERSION,"kind":"slot","layout":"packs/npc.course#wet","placement":"course","record":"@ground","archetypes":["course-monster"],"poses":[npc_pose(5.0)],"required":true,"provenance":{"source":"bounded static water-context qualification"}}})
	slots.append({"id":"course-gear","value":{"schema":EnemyData.VERSION,"kind":"loadout","quality":"fixed","equipment_layout":"stock","entries":[{"id":"weapon","mode":"fixed","profile":"dfu-item-113","parameters":{"body":"male-human","category":"weapon","material":"steel","style":"default","quantity":1},"equipped":true,"required":true}],"provenance":{"source":"bounded production ITEM qualification"}}})
	slots.append({"id":"course-generated","value":{"schema":EnemyData.VERSION,"kind":"loadout","quality":"player-level","equipment_layout":"stock","entries":[{"id":"weapon","mode":"generated","profile":"dfu-item-113","parameters":{"body":"male-human"},"equipped":true,"required":true}],"provenance":{"source":"bounded production ITEM generation qualification"}}})
	var enemy_quality: Dictionary = slots.back().value.duplicate(true)
	enemy_quality.quality = "enemy-level"
	slots.append({"id":"course-enemy-quality","value":enemy_quality})
	write(mods.root.path_join("Mods/NPC/slots.json"),JSON.stringify({"domain":EnemyData.DOMAIN,"path":"catalog","operation":"add","entries":slots}))
	write(mods.root.path_join("Mods/NPC/monster.json"),JSON.stringify({"domain":EnemyData.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"course-monster","value":{"level":{"mode":"authored","minimum":3,"maximum":3},"health":{"mode":"monster","minimum":21,"maximum":21},"team":"course-neutral","reaction":"neutral"}},{"id":"course-class","value":{"loadout":"course-gear"}},{"id":"course-watch","value":{"loadout":"course-generated"}}]}))
	write(mods.root.path_join("Overrides/enemy.json"),JSON.stringify({"domain":EnemyData.DOMAIN,"path":"catalog","operation":"patch","entries":[{"id":"course-monster","value":{"health":{"mode":"monster","minimum":25,"maximum":25}}}]}))

func health_checks() -> void:
	var source := preload("res://scripts/rule/pcg32.gd").create(preload("res://scripts/rule/unsigned64.gd").from_int(42),preload("res://scripts/rule/unsigned64.gd").from_int(54))
	for invalid in [{"mode":"class","level":0,"hp_per_level":8},{"mode":"class","level":4097,"hp_per_level":8},{"mode":"class","level":4096,"hp_per_level":1000000},{"mode":"class","level":3,"hp_per_level":0},{"mode":"monster","minimum":2,"maximum":1}]:
		check("health invalid "+str(checks.size()),false,Health.begin(invalid).ok)
	check("invalid health consumes no draws",0,source.logical_count)
	var state: Dictionary = Health.begin({"mode":"class","level":3,"hp_per_level":1}).state
	for index in 3: state = Health.step(state,source).state
	check("H1 independent logical draws",[13,3,true],[state.total,source.logical_count,state.settled])
	check("settled health retry unchanged",state,Health.step(state,source).state)
	check("settled retry consumes nothing",3,source.logical_count)
	var partial: Dictionary = Health.begin({"mode":"class","level":3,"hp_per_level":8}).state
	partial = Health.step(partial,source).state
	check("failed health preserves partial",false,Health.step(partial,null).ok)
	check("partial has one retained result",1,partial.rolls.size())
	partial = Health.step(partial,source).state
	partial = Health.step(partial,source).state
	check("resumed health has three independent results",true,partial.settled and partial.rolls.size() == 3 and partial.total >= 13 and partial.total <= 34)
	var material := PackedByteArray()
	material.resize(32)
	var generation: Dictionary = preload("res://scripts/rule/seed_derivation.gd").derive(material,"npc-generation")
	var vector: Array = []
	for index in 6: vector.append("%08x" % generation.source.raw().value)
	check("NPC purpose independent reference vector",["c960cd29","597a2d93","beb1e07e","61cb27f9","bbfbd07f","de8311a7"],vector)

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	sandbox = fixture.sandbox
	health_checks()
	var controller: RefCounted = shell.controller
	controller.settings.effective["startup/show_setup"] = true
	publish_course(controller.mods)
	controller.mods.rescan()
	controller.mods.edit("npc.course","toggle")
	var prepared_at := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	evidence.complete_preparation_usec = Time.get_ticks_usec()-prepared_at
	check("NPC complete composition prepares",true,controller.prepared_content.get("ok",false))
	if not controller.prepared_content.get("ok",false):
		evidence.issues = controller.prepared_content
		return result(fixture)
	var candidate: Dictionary = controller.providers.definitions.projection().resources
	var adapter := EnemyData.new()
	var invalid: Dictionary = candidate[EnemyData.DOMAIN+":catalog"].records["course-monster"].value.duplicate(true)
	invalid.health = {"mode":"monster","minimum":0,"maximum":10}
	check("invalid monster bounds reject",false,adapter.validate_record("bad",invalid).is_empty())
	invalid = candidate[EnemyData.DOMAIN+":catalog"].records["course-monster"].value.duplicate(true)
	invalid.erase("spells")
	check("missing spell policy rejects",false,adapter.validate_record("bad",invalid).is_empty())
	invalid = candidate.duplicate(true)
	invalid[EnemyData.DOMAIN+":catalog"].records["course-monster"].value.body = "absent"
	check("required missing body rejects",true,not adapter.validate_references(invalid).is_empty())
	invalid = candidate.duplicate(true)
	invalid[EnemyData.DOMAIN+":catalog"].records["course-monster"].value.spells.entries = ["missing-spell"]
	check("required missing spell metadata rejects",true,not adapter.validate_references(invalid).is_empty())
	for id in candidate["item-spell.inputs:catalog"].records:
		if candidate["item-spell.inputs:catalog"].records[id].value.kind == "spell_source":
			_spell = id
			break
	var package_path: String = controller.mods.root.path_join("Mods/NPC/monster.json")
	var package_bytes := FileAccess.get_file_as_string(package_path)
	var package_patch: Dictionary = JSON.parse_string(package_bytes)
	package_patch.entries.append({"id":"course-custom","value":{"body":"missing-body"}})
	write(package_path,JSON.stringify(package_patch))
	controller.mods.rescan()
	controller.check_content()
	check("invalid required override blocks publication",[false,-1],[controller.prepared_content.get("ok",false),controller.providers.definitions.content_ticket()])
	package_patch = JSON.parse_string(package_bytes)
	package_patch.entries.append({"id":"course-custom","value":{"level":{"mode":"authored","minimum":6,"maximum":6},"loadout":"course-enemy-quality","spells":{"mode":"class-tiers","entries":[],"tiers":[[],[],[_spell],[],[],[],[]]}}})
	write(package_path,JSON.stringify(package_patch))
	controller.mods.rescan()
	controller.check_content()
	check("repaired override prepares atomically",true,controller.prepared_content.get("ok",false))
	evidence.publication_timings = controller.providers.definitions.timings.duplicate(true)
	check("menu publication succeeds",true,controller.continue_to_menu("run").ok)
	var registry: RefCounted = controller.providers.definitions
	var monster: Dictionary = registry.query(EnemyData.DOMAIN,"catalog","course-monster").record
	check("loose override wins after package",[25,"@loose"],[int(monster.value.health.minimum),monster.fields.health.provider])
	check("replace preserves shipped definition identity",true,str(monster.identity.package).begins_with("@shipped/"))
	var core: RefCounted = shell.session_shell.core
	core.randomness._material_provider = fixed_material
	evidence.initialization_material_hex = "00".repeat(32)
	var participant := Participant.new()
	_entry = participant
	core.provider = participant
	core.startup_route_changed("main_menu")
	check("NPC controlled entry awaits CHAR","pending",core.request({"id":"npc-session","mode":"new","origin":""}).kind)
	var scope: String = core.snapshot().session
	var capture: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("player")
	capture.skills.erase("added-skill")
	check("real player CHAR baseline",true,core.actors.fresh(scope,core.ticket(),capture,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[]).ok)
	var actor_service: Dictionary = core.actors.service_binding(scope)
	actor_service.player_actor = "player"
	participant.services = [actor_service,core.items.service_binding(),{"role":"npc-course-requester","owner":"LOC","provider":participant,"lifetime":"session","required":true,"ready":true,"enemy_contexts":{"authored":["valid","occupied","blocked","unsupported","alternative","exhausted","recovery","class","watch","custom","cancel","late-blocked","flying","wet-slot","equipment-recovery"]}}]
	check("real owners ready",true,core.complete_baseline(core.ticket(),{"ok":true,"services":participant.services}) and core.snapshot().ready)
	if not core.snapshot().ready: return result(fixture)
	check("generation purpose bound only to NPC",false,core.randomness.source(scope,participant,"npc-generation").ok)
	var locations: Node = shell.session_shell.dungeon_assembly
	var geometry_request := request(locations,"packs/npc.course#course")
	geometry_request.area = {"kind":"exterior"}
	var assembled: Dictionary = await assemble(locations,geometry_request)
	check("real LOC geometry registered",true,assembled.get("ok",false))
	if not assembled.get("ok",false):
		evidence.assembly = assembled
		return result(fixture)
	check("LOC explicitly qualifies dry environment","dry",locations.actor_environment(assembled.ticket).water)
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	var obstacle := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2,3,2)
	collision.shape = box
	obstacle.add_child(collision)
	locations.add_child(obstacle)
	obstacle.position = Vector3(8,1.0,-5)
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	var enemies: RefCounted = core.enemies
	enemies.actor_available.connect(func(_fact: Dictionary): signals_seen.available += 1)
	enemies.encounter_activated.connect(func(_fact: Dictionary): signals_seen.activation += 1)
	var make := func(id: String, type := "monster") -> Dictionary: return {"session":scope,"operation":"spawn-"+id,"context":"authored","slot":id,"archetype":"course-"+type,"layout_ticket":assembled.ticket.duplicate(true)}
	var data_random: Dictionary = core.randomness.snapshot()
	var data_request: Dictionary = make.call("valid")
	data_request.operation = "missing-data-provider"
	core.actors.definitions = null
	check("missing DATA provider rejects construction","definitions_unavailable",enemies.request(participant,data_request).kind)
	core.actors.definitions = registry
	check("missing provider consumes no generation draws",data_random,core.randomness.snapshot())
	var first: Dictionary = enemies.request(participant,make.call("valid"))
	check("one enemy commits",true,first.get("ok",false))
	if not first.get("ok",false):
		evidence.first = first
		evidence.enemies = enemies.projection(scope,"spawn-valid")
		return result(fixture)
	check("independent team and reaction",["course-neutral","neutral"],[enemies.projection(scope,"spawn-valid").team,enemies.projection(scope,"spawn-valid").reaction])
	check("settled monster override health",[3,25],[enemies.projection(scope,"spawn-valid").assignment.level,core.actors.vital_projection(scope,first.actor).maximum.health])
	check("captured progression context retains source identity",["player",1,registry.content_ticket()],[enemies.projection(scope,"spawn-valid").progression_context.actor,enemies.projection(scope,"spawn-valid").progression_context.level,enemies.projection(scope,"spawn-valid").progression_context.content])
	var before: Dictionary = core.randomness.snapshot()
	check("exact retry returns settled result",first,enemies.request(participant,make.call("valid")))
	check("queries and retry consume nothing",before,core.randomness.snapshot())
	var changed: Dictionary = make.call("valid")
	changed.archetype = "course-class"
	check("changed same identity rejects","identity_conflict",enemies.request(participant,changed).kind)
	check("occupied pose exhausts","exhausted",enemies.request(participant,make.call("occupied")).kind)
	check("blocked pose exhausts","exhausted",enemies.request(participant,make.call("blocked")).kind)
	check("missing support exhausts","exhausted",enemies.request(participant,make.call("unsupported")).kind)
	check("unsupported locomotion rejects","rejected",enemies.request(participant,make.call("flying","flying")).kind)
	check("unsupported locomotion leaves no availability",false,enemies.projection(scope,"spawn-flying").available)
	check("declared alternative commits",true,enemies.request(participant,make.call("alternative")).ok)
	check("alternative index retained",1,enemies.projection(scope,"spawn-alternative").candidate)
	check("optional alternatives exhaust","exhausted",enemies.request(participant,make.call("exhausted")).kind)
	enemies.faults.after_physics = true
	check("technical failure preserves partial physics","recovery",enemies.request(participant,make.call("recovery")).kind)
	check("partial actor unavailable",[true,false,false],[enemies.projection(scope,"spawn-recovery").physical,enemies.projection(scope,"spawn-recovery").registered,enemies.projection(scope,"spawn-recovery").available])
	var partial: Dictionary = enemies.projection(scope,"spawn-recovery")
	enemies.faults.clear()
	check("partial retry completes",true,enemies.request(participant,make.call("recovery")).ok)
	check("partial retry keeps actor and assignment",[partial.actor,partial.assignment],[enemies.projection(scope,"spawn-recovery").actor,enemies.projection(scope,"spawn-recovery").assignment])
	enemies.faults.after_physics = true
	check("late blockage begins with retained placement","recovery",enemies.request(participant,make.call("late-blocked")).kind)
	enemies.faults.clear()
	obstacle.position = Vector3(32,1,-5)
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	check("changed physical clearance rejects registration","rejected",enemies.request(participant,make.call("late-blocked")).kind)
	check("late blocked actor unavailable",false,enemies.projection(scope,"spawn-late-blocked").available)
	obstacle.position = Vector3(8,1,-5)
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	enemies.faults.before_commit = func(): enemies.cancel(participant,scope,"spawn-cancel")
	check("cancel after initial validation remains cancelled","cancelled",enemies.request(participant,make.call("cancel")).kind)
	check("cancel callback leaves no body",false,enemies.placement.projection(scope,enemies.projection(scope,"spawn-cancel").actor).ok)
	for policy in ["class","watch","custom"]:
		check(policy+" construction commits",true,enemies.request(participant,make.call(policy,policy)).ok)
		var assigned: Dictionary = enemies.projection(scope,"spawn-"+policy).assignment
		check(policy+" level policy",true,assigned.level >= 4 and assigned.level <= 7 if policy == "watch" else assigned.level == (6 if policy == "custom" else 1))
		check(policy+" independent health rolls",assigned.level,assigned.health.rolls.size())
		if policy == "custom":
			var actor: Dictionary = core.actors.projection(scope,enemies.projection(scope,"spawn-custom").actor)
			check("spell tier metadata and setup assigned",[[_spell],80,160,false],[actor.record.enemy.spells,actor.derived.skills.destruction.permanent,actor.derived.limits.magicka,actor.record.enemy.casting_ready])
			check("authored stats armor and baseline skills",[50,6,60],[actor.record.attributes.strength,actor.record.base_armor,actor.derived.skills.running.permanent])
		if policy in ["class","watch","custom"]:
			var state: Dictionary = enemies.projection(scope,"spawn-"+policy)
			var item: Dictionary = state.gear.weapon
			var possession: Dictionary = core.items.inspect(scope,item.id)
			check(policy+" actual ITEM equipped custody",true,item.equipped and possession.ok and possession.record.state.equipped and possession.record.custody.owner == state.actor and possession.record.custody.has("container"))
			var counters: Dictionary = core.items.counters()
			check(policy+" gear retry stable",true,enemies.request(participant,make.call(policy,policy)).ok and core.items.counters() == counters)
			if policy == "custom":
				var generations: Array = core.items._generation.values().filter(func(g: Dictionary): return g.input.context == state.actor)
				check("enemy-level quality reaches actual ITEM generation",[6,6],[state.gear_quality_level,int(generations[0].input.level)])
	enemies.faults.equipment_ack = true
	var ack_request: Dictionary = make.call("equipment-recovery","class")
	check("required equipment acknowledgment remains recovery","equipment_recovery",enemies.request(participant,ack_request).kind)
	var ack_state: Dictionary = enemies.projection(scope,"spawn-equipment-recovery")
	check("actual ITEM commitment precedes failed acknowledgment",true,core.items.inspect(scope,ack_state.gear.weapon.id).record.state.equipped and core.items.equipment.contribution_status(scope,ack_state.actor).pending)
	check("cancel retains unresolved required ITEM work","cancellation_recovery",enemies.cancel(participant,scope,"spawn-equipment-recovery").kind)
	check("cancellation recovery has no available actor",false,enemies.projection(scope,"spawn-equipment-recovery").available)
	check("pending count is separate from available actors",[6,1],[enemies.counts(scope,assembled.ticket,true).available,enemies.counts(scope,assembled.ticket,true).pending])
	check("unavailable acknowledgment keeps cancellation pending","cancellation_recovery",enemies.request(participant,ack_request).kind)
	var ack_before: Dictionary = core.randomness.snapshot()
	var ack_counters: Dictionary = core.items.counters()
	check("cancelling actor rejects new ITEM work","stale_session",core.items.generate(enemies,{"session":scope,"context":ack_state.actor,"request":"new-work-during-cancel","level":1,"body":"male-human"}).kind)
	var cancelled_placement := {"session":scope,"operation":ack_request.operation,"actor":ack_state.actor,"content":registry.content_ticket(),"layout_ticket":assembled.ticket.duplicate(true)}
	check("cancelling actor rejects late placement","stale",enemies.placement.commit(cancelled_placement,registry.query(EnemyData.DOMAIN,"catalog","ground-humanoid").record.value,Vector3(38,0,-5),Vector3.FORWARD,func(_r: Dictionary) -> Dictionary: return {"ok":true}).kind)
	enemies.faults.clear()
	check("cancel retry settles required acknowledgment","cancelled",enemies.request(participant,ack_request).kind)
	check("late cancelled ITEM generation is rejected","stale_session",core.items.generate(enemies,{"session":scope,"context":ack_state.actor,"request":"late-cancelled-gear","level":1,"body":"male-human"}).kind)
	check("cancel recovery neither draws nor allocates",[ack_before,ack_counters],[core.randomness.snapshot(),core.items.counters()])
	check("cancel recovery releases ITEM pending work",false,core.items.equipment.contribution_status(scope,ack_state.actor).pending)
	check("availability and activation once each",[6,6],[signals_seen.available,signals_seen.activation])
	check("cancel removes without death credit","cancelled",enemies.cancel(participant,scope,"spawn-valid").kind)
	check("cancelled body absent",false,enemies.placement.projection(scope,first.actor).ok)
	check("cancelled CHAR absent",false,core.actors.vital_projection(scope,first.actor).ok)
	check("cancelled identity cannot respawn","cancelled",enemies.request(participant,make.call("valid")).kind)
	check("player actor preserved",true,core.actors.vital_projection(scope,"player").ok)
	var watch_before: Dictionary = enemies.projection(scope,"spawn-watch")
	var watch_equipment: Dictionary = watch_before.gear.weapon.equipment_request
	check("committed NPC exposes real read-only equipment",true,core.items.equipment.projection(enemies,{"session":scope,"context":watch_before.actor,"actor":watch_before.actor,"inventory":watch_equipment.inventory,"layout":watch_equipment.layout}).ok)
	check("settled construction rejects fresh ITEM grants","stale_session",core.items.generate(enemies,{"session":scope,"context":watch_before.actor,"request":"new-after-activation","level":1,"body":"male-human"}).kind)
	# Controlled change of the upstream progression input, not a player-leveling
	# integration claim. Existing construction must use its captured context.
	core.actors._actors.player.record.progression.actual_level = 10
	check("changed player input cannot refresh enemy",true,enemies.request(participant,make.call("watch","watch")).ok and enemies.projection(scope,"spawn-watch") == watch_before)
	core.actors._actors.player.record.progression.actual_level = 1
	check("stock generated quality captured player level",1,watch_before.gear_quality_level)
	enemies.cancel(participant,scope,"spawn-class")
	var long_request: Dictionary = make.call("class","class")
	long_request.operation = "x".repeat(128)
	var long_result: Dictionary = enemies.request(participant,long_request)
	check("full operation identity supports equipped loadout",true,long_result.ok)
	var long_counters: Dictionary = core.items.counters()
	check("long operation retry retains custody",true,enemies.request(participant,long_request) == long_result and core.items.counters() == long_counters)
	var query_random: Dictionary = core.randomness.snapshot()
	var query_items: Dictionary = core.items.counters()
	var query_started := Time.get_ticks_usec()
	for index in 500:
		registry.query(EnemyData.DOMAIN,"catalog","course-monster")
		enemies.projection(scope,"spawn-watch")
	evidence.point_queries = {"count":1000,"usec":Time.get_ticks_usec()-query_started}
	check("repeated point queries preserve RNG and custody",[query_random,query_items],[core.randomness.snapshot(),core.items.counters()])
	check("scoped counts exclude rejected and cancelled",[5,0],[enemies.counts(scope,assembled.ticket,true).available,enemies.counts(scope,assembled.ticket,true).pending])
	check("native restore explicitly unavailable","native_enemy_restore_unavailable",enemies.restore(participant,{}).kind)
	if DisplayServer.get_name() != "headless":
		await render_course(shell,enemies,scope,obstacle)
	var replacement: Dictionary = geometry_request.duplicate(true)
	replacement.id = "replacement-course"
	replacement.preparation = "replacement-preparation"
	replacement.layout = "packs/npc.course#wet"
	var replaced: Dictionary = await assemble(locations,replacement)
	check("new geometry retires old bindings",true,replaced.ok and enemies.counts(scope,replaced.ticket,true).available == 0 and enemies.placement._bodies.is_empty())
	var wet_request: Dictionary = make.call("wet-slot")
	wet_request.layout_ticket = replaced.ticket.duplicate(true)
	check("water context rejects dry actor","rejected",enemies.request(participant,wet_request).kind)
	check("water rejection leaves no available enemies",0,enemies.counts(scope,replaced.ticket,true).available)
	core.request({"id":"retire-enemies","mode":"return","origin":scope})
	core.confirm(core.ticket(),true)
	check("late request rejects","unauthorized_or_stale",enemies.request(participant,make.call("cancel")).kind)
	check("retirement removes all enemy bodies",true,enemies.placement._bodies.is_empty())
	check("session retirement clears NPC custody and registrations",true,core.items._possessions.is_empty() and core.items.equipment._actors.is_empty() and core.actors._enemy_candidates.is_empty())
	return result(fixture)

func render_course(shell: Control, enemies: RefCounted, scope: String, obstacle: Node3D) -> void:
	var hidden: Array[CanvasItem] = []
	for child in shell.get_children():
		if child is CanvasItem and child.visible:
			hidden.append(child)
			child.hide()
	var neutral := StandardMaterial3D.new()
	neutral.albedo_color = Color(0.27,0.34,0.40)
	neutral.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mesh in shell.session_shell.dungeon_assembly.find_children("*","MeshInstance3D",true,false): mesh.material_override = neutral
	var camera := Camera3D.new()
	enemies.placement.add_child(camera)
	camera.position = Vector3(18,8,7)
	camera.fov = 55
	camera.look_at(Vector3(18,1.3,-5))
	camera.current = true
	for entry in enemies.placement._bodies.values():
		var mesh := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = entry.body.radius
		capsule.height = entry.body.height
		mesh.mesh = capsule
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.SEA_GREEN
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = material
		entry.node.add_child(mesh)
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2,3,2)
	wall.mesh = box
	var blocked := StandardMaterial3D.new()
	blocked.albedo_color = Color.ORANGE_RED
	blocked.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall.material_override = blocked
	obstacle.add_child(wall)
	var backdrop := PanelContainer.new()
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.025,0.035,0.05,0.94)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: background.set_content_margin(side,12)
	backdrop.add_theme_stylebox_override("panel",background)
	backdrop.position = Vector2(16,16)
	var panel := Label.new()
	panel.text = "IMP-020: authored placement course\nGreen: committed NPCs | box: blocked slot\nNeutral art; no pursuit, casting or attack.\n"
	var operations: Array = enemies._operations.keys()
	operations.sort()
	for operation in operations:
		var s: Dictionary = enemies.projection(scope,operation)
		if s.available: panel.text += "%s: Lv %d HP %d gear %d/%s %s/%s\n" % [s.actor,s.assignment.level,s.assignment.health.total,s.gear.size(),"fixed" if s.gear_quality_level == null else str(s.gear_quality_level),s.team,s.reaction]
	panel.text += "Blocked/occupied/exhausted: zero available actors.\nPlayer CHAR retained; physical player entry is a separate gate."
	panel.add_theme_color_override("font_color",Color.WHITE)
	backdrop.add_child(panel)
	shell.add_child(backdrop)
	for index in 3: await shell.get_tree().process_frame
	RenderingServer.force_draw(false)
	var image := shell.get_viewport().get_texture().get_image()
	check("rendered course available",false,image.is_empty())
	check("rendered capture saved",OK,image.save_png(sandbox.path_join("enemy-course.png")))
	backdrop.free()
	camera.free()
	for child in hidden:
		if is_instance_valid(child): child.show()

func result(fixture: Dictionary) -> Dictionary:
	if _entry != null: _entry.services.clear() # No controlled self-binding cycle.
	return {"ok":checks.all(func(c: Dictionary): return c.expected == c.actual),"checks":checks,"count":checks.size(),"fixture":"enemy-construction-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"inputs":fixture.get("inputs",{}),"observations":evidence}

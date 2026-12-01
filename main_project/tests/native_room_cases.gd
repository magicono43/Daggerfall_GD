extends "res://tests/physical_settlement_cases.gd"
## Real native local-room owners; labelled controlled MAGIC absence and initial
## damage stimulus do not establish full gameplay or milestone readiness.
const NativeContext = preload("res://scripts/save/native_context.gd")
const NativeBundle = preload("res://scripts/save/generation_bundle.gd")
var native_assembly: Node
var restored_count := 0
var native_events: Array = []
var native_trace: Array = []
var uncovered_frames := 0
var completion_source := {}

func create_participant() -> RefCounted:
	var original: RefCounted = super.create_participant()
	var participant := preload("res://tests/native_room_entry.gd").new()
	participant.effects = original.effects; participant.facts = original.facts
	participant.slots = original.slots; participant.exhaustion = original.exhaustion
	return participant

func initial_actor_sources() -> Array: return []

func spawn(kind := "ordinary", rear := false) -> Dictionary:
	serial += 1
	var operation := "settlement-npc-"+str(serial)
	var r: Dictionary = core.enemies.request(controlled,{"session":scope,"operation":operation,"context":"contact","slot":"settlement-rear-slot" if rear else "settlement-slot-"+str(serial-1),"archetype":"settlement-"+kind,"layout_ticket":core.world.native_layout_ticket("packs/player.course#course")})
	if r.ok: actors_made.append(operation)
	return r

func configure_combat_content(controller: RefCounted, root: String, package: Dictionary) -> void:
	super.configure_combat_content(controller,root,package)
	var path := root.path_join("settlement-archetypes.json")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for entry: Dictionary in data.entries:
		if entry.value.kind == "archetype": entry.value.corpse = "ordinary"
		if entry.id == "settlement-slot-1": entry.value.poses = [{"sole":[1.2,0,-1.0],"forward":[0,0,1]}]
	write(path,JSON.stringify(data))
	var layout_path := root.path_join("contact-layout.json")
	var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	var layout: Dictionary = layouts.entries.filter(func(e): return e.id == "course")[0].value.data
	layout.placements[0].transform.position = [-2048,-1,-2048]
	layout.location_assembly = {"schema":"location-assembly-declarations-v1","ground_archive":2,"required_bindings":[],"hit_rules":[],"actor_environment":{"schema":"authored-actor-environment-v1","water":"dry","bounds":{"minimum":[-50,-1,-50],"maximum":[50,20,50]},"provenance":{"source":"Native local fixture authored dry-ground bounds"}}}
	write(layout_path,JSON.stringify(layouts))

func prepare_real_geometry(shell: Control) -> Dictionary:
	var assembly: Node = shell_owner.dungeon_assembly
	var begun: Dictionary = assembly.begin({"id":"native-source-room","requester":"native-room-source","session":scope,"core_ticket":{},"content_ticket":core.actors.definitions.content_ticket(),"preparation":"native-source-room","layout":"packs/player.course#course","area":{"kind":"exterior"}})
	if begun.get("kind") != "staging": return begun
	var result := begun
	while result.get("kind") == "staging": result = assembly.step(begun.ticket)
	if result.get("kind") == "staged": result = await assembly.finish(begun.ticket)
	if not result.get("collision_ready",false): return result
	var prior: Node = contact_course
	native_assembly = assembly
	shell_owner.placement.assembly = assembly
	core.enemies.placement.assembly = assembly
	prior.queue_free()
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	var input: Dictionary = assembly.layouts.location_inputs(assembly.registry,"packs/player.course#course")
	var state := {"schema":"world-local-native-v1","layout":"packs/player.course#course","location":input.data.location,"definition":preload("res://scripts/data/variant_resolution.gd").digest(input.data),"area":{"kind":"exterior"},"variants":[],"claims":[],"visit":{"id":"native-source-visit","entered_ms":1234,"reset_due_after_departure":true,"reset_eligible_ms":9999999},"weather":{"schema":"local-static-weather-v1","id":"authored-dry-ground","revision":7,"provenance":{"source":"Native fixture explicit static context; no dynamic weather owner"}},"access":{"revision":3,"permitted":true,"barriers":[]},"ownership":{"revision":2,"claims":[]},"knowledge":{"discovered":true,"label":"Native reconstruction room","map_records":[]}}
	var initialized: Dictionary = core.world.initialize_local(core.provider,scope,state,result.ticket)
	if not initialized.ok: return initialized
	var adopted: Dictionary = shell_owner.placement.persistence.adopt_local_geometry(core.provider,scope,result.ticket)
	if not adopted.ok: return adopted
	var interaction: Dictionary = core.interactions.bind_services(scope,[core.world.interaction_service()])
	if not interaction.ok: return interaction
	var inventory: Dictionary = shell_owner.bind_inventory(core.provider,view_context())
	if not inventory.ok: return inventory
	var world := preload("res://scripts/combat/player_contact_world.gd").new(core,shell_owner.view,shell_owner.placement,assembly)
	core.player_combat._contacts.bind(scope,world)
	controlled.contact_world = world
	contact_world = world
	return {"ok":true}

func terminal(fixture: Dictionary) -> Dictionary:
	var result: Dictionary = super.terminal(fixture)
	result.fixture = "native-room-v1"
	result.downstream = observations.get("native_owner_scope","Real CHAR capture/validation; native whole-room hydration and real LOC remain pending.")
	return result

func review_player(shell: Control, fixture: Dictionary) -> Dictionary:
	preload("res://tests/native_number_cases.gd").new().run(self)
	var real_geometry: Dictionary = await prepare_real_geometry(shell)
	check("native source real LOC assembly and MOVE adoption",true,real_geometry.get("ok",false))
	if not real_geometry.get("ok",false):
		observations.real_geometry = real_geometry
		print("NATIVE GEOMETRY ",JSON.stringify(real_geometry))
		return terminal(fixture)
	physical = core.physical
	core.enemies.placement.assembly = native_assembly
	var enemy := spawn()
	check("native CHAR real NPC source constructed",true,enemy.ok)
	if not enemy.ok: observations.enemy = enemy; return terminal(fixture)
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	check("native CHAR source readies actual hands",true,combat.request_ready().ok)
	var blade := grant("dfu-item-113")
	check("native CHAR actual ITEM source granted",true,blade.ok)
	if not blade.ok: return terminal(fixture)
	check("native CHAR actual weapon equipped",true,execute(blade.record,"equip","right-hand").ok)
	for i in 3:
		var prepared: Dictionary = update(1000000000)
		if not prepared.ok:
			observations.preparation_failure = prepared
			observations.readiness = combat.readiness()
			print("NATIVE PREPARATION ",JSON.stringify(observations))
			return terminal(fixture)
	var before_health := health(enemy.actor)
	var before_fatigue := fatigue()
	var struck := swing("left")
	check("native CHAR committed physical swing",true,struck.ok)
	if not struck.ok:
		observations.swing = struck
		observations.readiness = combat.readiness()
		print("NATIVE SWING ",JSON.stringify(observations))
		return terminal(fixture)
	check("native CHAR source retains actual cost",true,fatigue() < before_fatigue)
	check("native CHAR source retains actual damage",true,health(enemy.actor) < before_health)
	var owner: RefCounted = core.actors.persistence
	var before: Dictionary = core.actors.projection(scope,"player").record
	var captured: Dictionary = owner.capture_records(core.provider,scope)
	check("native CHAR real owner captures settled records",true,captured.ok)
	if not captured.ok: observations.character_failure = captured; return terminal(fixture)
	check("native CHAR source record remains unchanged",before,core.actors.projection(scope,"player").record)
	var payload: Dictionary = captured.payload
	check("native CHAR exact damaged enemy pools",core.actors.projection(scope,enemy.actor).record.current,payload.records[enemy.actor].record.current)
	check("native CHAR retained attack costs",true,payload.records.player.record.has("combat"))
	check("native CHAR strips runtime session",NativeContext.SCOPE,payload.records.player.record.session)
	check("native CHAR strips publication ticket",0,payload.records.player.record.content)
	var decoded := preload("res://scripts/save/bounded_json.gd").new().decode(NativeBundle.json_bytes(payload))
	check("native CHAR canonical native JSON decodes",true,decoded.ok)
	var validated: Dictionary = owner.save_validate(decoded.value)
	check("native CHAR decoded owner validation",true,validated.ok)
	if not validated.ok:
		observations.decode_validation = validated
		print("NATIVE VALIDATION ",JSON.stringify(validated))
		return terminal(fixture)
	check("native CHAR stable identity declarations",2,owner.save_restore_dependencies(payload).identities.size())
	var invalid := payload.duplicate(true)
	invalid.records.player.record.combat.attacks.values()[0].finished = false
	check("native CHAR unfinished cost continuation rejects",false,owner.save_validate(invalid).ok)
	invalid = payload.duplicate(true)
	invalid.records[enemy.actor].record.current.health = 1000000000
	check("native CHAR impossible saved enemy pools reject",false,owner.save_validate(invalid).ok)
	invalid = payload.duplicate(true)
	invalid.records[enemy.actor].record.enemy.assignment.health.total += 1
	check("native CHAR assigned health corruption rejects",false,owner.save_validate(invalid).ok)
	invalid = payload.duplicate(true)
	invalid.records.player.record.combat.attacks.values()[0].cost.applied += 1
	check("native CHAR retained cost corruption rejects",false,owner.save_validate(invalid).ok)
	check("native CHAR rejection preserves actual actor",before,core.actors.projection(scope,"player").record)
	var item_before: Dictionary = core.items.inspect(scope,blade.record.id)
	var item_capture: Dictionary = core.items.persistence.capture_native_checkpoint(core.provider,scope)
	check("native ITEM captures actual equipped source",true,item_capture.ok)
	if not item_capture.ok:
		observations.item_failure = item_capture
		print("NATIVE ITEM ",JSON.stringify(item_capture))
		return terminal(fixture)
	var item_decoded := preload("res://scripts/save/bounded_json.gd").new().decode(NativeBundle.json_bytes(item_capture.payload))
	check("native ITEM canonical JSON decodes",true,item_decoded.ok)
	var item_validated: Dictionary = core.items.persistence.validate_payload(item_decoded.value)
	check("native ITEM decoded owner validation",true,item_validated.ok)
	if not item_validated.ok:
		observations.item_validation = item_validated
		print("NATIVE ITEM VALIDATION ",JSON.stringify(item_validated))
		return terminal(fixture)
	check("native ITEM checkpoint is not generation readiness",false,item_capture.native_generation_ready)
	check("native ITEM real physical wear history captured",true,not item_capture.payload.native.condition.receipts.is_empty())
	if not item_capture.payload.native.condition.receipts.is_empty():
		var wear_invalid: Dictionary = item_decoded.value.duplicate(true)
		wear_invalid.native.condition.receipts.values()[0].event.after.condition += 1
		check("native ITEM corrupted retained wear rejects",false,core.items.persistence.validate_payload(wear_invalid).ok)
		wear_invalid = item_decoded.value.duplicate(true)
		wear_invalid.native.condition.receipts.values()[0].cleanup_done = false
		check("native ITEM unfinished condition cleanup rejects",false,core.items.persistence.validate_payload(wear_invalid).ok)
	var item_invalid: Dictionary = item_decoded.value.duplicate(true)
	item_invalid.native.equipment.actors.player.items.clear()
	check("native ITEM missing slot reference rejects",false,core.items.persistence.validate_payload(item_invalid).ok)
	item_invalid = item_decoded.value.duplicate(true)
	item_invalid.native.equipment.receipts.values()[0].delivered = false
	check("native ITEM unfinished transition rejects",false,core.items.persistence.validate_payload(item_invalid).ok)
	check("native ITEM validation preserves actual source",item_before,core.items.inspect(scope,blade.record.id))
	var npc_owner: RefCounted = core.enemies.persistence
	var npc_capture: Dictionary = npc_owner.capture_records(core.provider,scope)
	check("native NPC captures actual constructed actor",true,npc_capture.ok)
	if not npc_capture.ok:
		observations.npc_capture = npc_capture
		print("NATIVE NPC ",JSON.stringify(npc_capture))
		return terminal(fixture)
	var npc_decoded := preload("res://scripts/save/bounded_json.gd").new().decode(NativeBundle.json_bytes(npc_capture.payload))
	check("native NPC canonical JSON decodes",true,npc_decoded.ok)
	var npc_validated: Dictionary = npc_owner.save_validate(npc_decoded.value)
	check("native NPC decoded owner validation",true,npc_validated.ok)
	if not npc_validated.ok:
		observations.npc_validation = npc_validated
		print("NATIVE NPC VALIDATION ",JSON.stringify(npc_validated))
		return terminal(fixture)
	var npc_invalid: Dictionary = npc_decoded.value.duplicate(true)
	npc_invalid.serial = 0
	check("native NPC identity exceeds high-water rejects",false,npc_owner.save_validate(npc_invalid).ok)
	npc_invalid = npc_decoded.value.duplicate(true)
	npc_invalid.operations.values()[0].health.total += 1
	check("native NPC assigned generation corruption rejects",false,npc_owner.save_validate(npc_invalid).ok)
	check("native NPC no recapture generation",npc_capture.payload,npc_owner.capture_records(core.provider,scope).get("payload",{}))
	var linked_payloads := {"base/npc":npc_decoded.value,"base/character":payload}
	check("native NPC exact CHAR generation link",true,npc_owner.save_validate_links(linked_payloads).ok)
	linked_payloads = linked_payloads.duplicate(true)
	linked_payloads["base/character"].records[enemy.actor].record.enemy.operation = "other-operation"
	check("native NPC rejects cross-owner operation mismatch",false,npc_owner.save_validate_links(linked_payloads).ok)
	var remains_source := spawn("duelist")
	check("native corpse actual equipped NPC constructed",true,remains_source.ok)
	if not remains_source.ok: observations.remains_spawn = remains_source; return terminal(fixture)
	check("native corpse actual CHAR terminal mutation",true,effects.apply(remains_source.actor,"damage","health",1000000000).ok)
	var remains: Dictionary = core.corpses.projection(scope,remains_source.actor)
	for i in 120:
		if remains.get("ready",false): break
		await shell.get_tree().physics_frame
		remains = core.corpses.projection(scope,remains_source.actor)
	check("native corpse real preparation settles",true,remains.get("ready",false))
	if not remains.get("ready",false): observations.remains = remains; return terminal(fixture)
	shell_owner.interaction_targets.synchronize()
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	var target_position := NativeContext.unpack(remains.placement.position)+Vector3.UP*float(remains.policy.height)*0.5
	var delta: Vector3 = target_position-shell_owner.view.camera.global_position
	shell_owner.view.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(delta.x,-delta.z)),"pitch":rad_to_deg(atan2(-delta.y,Vector2(delta.x,delta.z).length()))})
	var selected_target: Dictionary = core.interactions.target()
	check("native loot actual corpse target resolves",remains.corpse,selected_target.get("target",{}).get("id",""))
	var opened: Dictionary = core.interactions.activate()
	check("native loot actual stock inventory opens","handled",opened.kind)
	if opened.kind != "handled" or core.interactions._lease.is_empty(): observations.loot_open = [selected_target,opened]; return terminal(fixture)
	var corpse_contents: Dictionary = core.items.collections.projection(core.enemies,{"session":scope,"context":remains.corpse},remains.container)
	if not corpse_contents.ok or corpse_contents.entries.is_empty(): check("native loot actual generated contents present",true,false); return terminal(fixture)
	var loot_item: Dictionary = corpse_contents.entries[0]
	var taken: Dictionary = core.interactions.transfer(core.provider,{"session":scope,"context":remains.corpse,"request":"native-room-loot","action":"transfer","id":loot_item.id,"quantity":loot_item.quantity,"destination":storage.player,"mode":"no_stack"})
	check("native loot commits actual ITEM custody",true,taken.ok and taken.get("committed",false))
	if not taken.ok: observations.loot_taken = taken; return terminal(fixture)
	shell_owner.inventory_view.close()
	check("native loot closes source interaction lease",true,core.interactions._lease.is_empty())
	var corpse_owner: RefCounted = core.corpses.persistence
	var corpse_capture: Dictionary = corpse_owner.capture_records(core.provider,scope)
	check("native corpse captures actual settled association",true,corpse_capture.ok)
	if not corpse_capture.ok:
		observations.corpse_capture = corpse_capture
		print("NATIVE CORPSE ",JSON.stringify(corpse_capture))
		return terminal(fixture)
	var corpse_bytes := NativeBundle.json_bytes(corpse_capture.payload)
	var corpse_reader := preload("res://scripts/save/bounded_json.gd").new()
	var corpse_decoded := corpse_reader.decode(corpse_bytes)
	var corpse_validated: Dictionary = corpse_owner.save_validate(corpse_decoded.get("value",{})) if corpse_decoded.ok else corpse_decoded
	check("native corpse JSON owner validation",true,corpse_decoded.ok and corpse_validated.ok)
	if corpse_decoded.ok: check("native corpse physics decimals preserve exact binary values",corpse_capture.payload,corpse_decoded.value)
	if not corpse_validated.ok:
		var diagnostic_file := FileAccess.open(str(fixture.sandbox).path_join("corpse-native.json"),FileAccess.WRITE)
		if diagnostic_file != null: diagnostic_file.store_buffer(corpse_bytes); diagnostic_file.close()
		corpse_validated.offset = corpse_reader.at
		corpse_validated.near = corpse_reader.source.substr(maxi(0,corpse_reader.at-50),100)
		observations.corpse_decoded = corpse_validated
		print("NATIVE CORPSE DECODED ",JSON.stringify(corpse_validated))
	var final_char: Dictionary = owner.capture_records(core.provider,scope)
	var final_npc: Dictionary = npc_owner.capture_records(core.provider,scope)
	var final_item: Dictionary = core.items.persistence.capture_native_checkpoint(core.provider,scope)
	check("native corpse real CHAR death capture",true,final_char.ok)
	check("native corpse real NPC defeat capture",true,final_npc.ok)
	check("native corpse real ITEM cleanup capture",true,final_item.ok)
	if not final_char.ok or not final_npc.ok or not final_item.ok:
		observations.corpse_owners = [final_char.get("reason"),final_npc.get("reason"),final_item.get("reason")]
		print("NATIVE CORPSE OWNERS ",JSON.stringify(observations.corpse_owners))
		return terminal(fixture)
	var corpse_links := {"base/corpse":corpse_capture.payload,"base/character":final_char.payload,"base/npc":final_npc.payload,"base/item":final_item.payload}
	check("native corpse exact real CHAR NPC ITEM links",true,corpse_owner.save_validate_links(corpse_links).ok)
	var corpse_invalid: Dictionary = corpse_links.duplicate(true)
	corpse_invalid["base/corpse"].deaths[remains_source.actor].container = {"category":"container","number":"999999"}
	check("native corpse missing container rejects",false,corpse_owner.save_validate_links(corpse_invalid).ok)
	corpse_invalid = corpse_links.duplicate(true)
	corpse_invalid["base/corpse"].deaths[remains_source.actor].source.body.height += 0.1
	check("native corpse mismatched original NPC body rejects",false,corpse_owner.save_validate_links(corpse_invalid).ok)
	var move: Node = shell_owner.placement
	var original_position: Vector3 = move.ground_context(scope).position
	var tuning: Dictionary = core.actors.definitions.query("move.ground","policy","player").record.value.surface
	core.gates.release(clock_hold,"player-course"); clock_hold = 0
	var posture: Dictionary = move.prepare_ground_posture(shell_owner.ground,scope,"standing",tuning)
	var moved: Dictionary = move.advance_ground(shell_owner.ground,{"session":scope,"sequence":move._ground_sequence+1,"placement_serial":move._serial,"velocity":Vector3(2,0,0),"forward":Vector3.FORWARD,"delta":0.05,"posture":posture})
	clock_hold = core.gates.acquire("player-course","",["simulation"])
	check("native source real MOVE changes saved pose",true,moved.ok and move.ground_context(scope).position != original_position)
	check("native source actual MOVE facing set",true,shell_owner.view.place_facing(scope,{"version":1,"yaw":27.0,"pitch":-12.0}))
	var world_capture: Dictionary = core.world.capture_records(core.provider,scope)
	var movement_capture: Dictionary = move.persistence.capture_records(core.provider,scope)
	check("native WORLD captures actual local visit",true,world_capture.ok)
	check("native MOVE captures moved actual body",true,movement_capture.ok)
	if not movement_capture.ok or not world_capture.ok:
		observations.native_pose = [movement_capture,world_capture]
		print("NATIVE POSE ",JSON.stringify(observations.native_pose))
		return terminal(fixture)
	var movement_decoded := preload("res://scripts/save/bounded_json.gd").new().decode(NativeBundle.json_bytes(movement_capture.payload))
	check("native MOVE exact pose JSON round trip",movement_capture.payload,movement_decoded.get("value",{}))
	check("native MOVE JSON owner validation",true,movement_decoded.ok and move.persistence.save_validate(movement_decoded.get("value",{})).ok)
	corpse_links["base/world"] = world_capture.payload
	corpse_links["base/movement"] = movement_capture.payload
	var interaction_capture: Dictionary = core.interactions.persistence.capture_records(core.provider,scope)
	check("native interaction captures actual committed loot",true,interaction_capture.ok)
	if not interaction_capture.ok:
		observations.interaction_capture = interaction_capture
		print("NATIVE INTERACTION ",JSON.stringify(interaction_capture))
		return terminal(fixture)
	corpse_links["base/interaction"] = interaction_capture.payload
	check("native interaction exact real ITEM handoff links",true,core.interactions.persistence.save_validate_links(corpse_links).ok)
	check("native MOVE real WORLD CHAR NPC links",true,move.persistence.save_validate_links(corpse_links).ok)
	check("native MOVE exact real collision validates",true,move.persistence.validate_pose(movement_capture.payload,core.world.native_layout_ticket(world_capture.payload.layout)).ok)
	var unsupported_pose: Dictionary = movement_capture.payload.duplicate(true)
	unsupported_pose.player.position[0] = 10000
	check("native MOVE outside saved area rejects",false,move.persistence.validate_pose(unsupported_pose,core.world.native_layout_ticket(world_capture.payload.layout)).ok)
	var elevated_pose: Dictionary = movement_capture.payload.duplicate(true)
	elevated_pose.player.position[1] += 2
	check("native grounded pose requires real support",false,move.persistence.validate_pose(elevated_pose,core.world.native_layout_ticket(world_capture.payload.layout)).ok)
	var correction_pose: Dictionary = movement_capture.payload.duplicate(true)
	correction_pose.player.position[1] += 0.09
	var correction: Dictionary = move.persistence.validate_pose(correction_pose,core.world.native_layout_ticket(world_capture.payload.layout))
	check("native bounded correction uses declared local policy","corrected",correction.get("kind"))
	var displacement := NativeContext.unpack(correction.get("displacement",[999,999,999]))
	var correction_forward := NativeContext.unpack(movement_capture.payload.player.forward)
	var declared_correction := false
	for offset: Array in movement_capture.payload.policy.offsets:
		var permitted := correction_forward.cross(Vector3.UP)*float(offset[0])+correction_forward*float(offset[1])+Vector3.UP*float(offset[2])
		if displacement.distance_to(permitted) < 0.000001: declared_correction = true
	observations.native_correction = correction
	check("native bounded correction retains attempt provenance",true,correction.get("attempts",[]).size() > 1 and declared_correction and correction.attempts.back().position == correction.position)
	elevated_pose.player.air.airborne = true
	check("native airborne collision does not invent a floor",true,move.persistence.validate_pose(elevated_pose,core.world.native_layout_ticket(world_capture.payload.layout)).ok)
	check("native detached physics probes preserve source body",movement_capture.payload.player.position,NativeContext.vector(move.ground_context(scope).position))
	var combat_capture: Dictionary = core.physical.persistence.capture_records(core.provider,scope)
	check("native COMBAT captures assigned owner outcomes",true,combat_capture.ok)
	if not combat_capture.ok:
		observations.combat_capture = combat_capture
		print("NATIVE COMBAT ",JSON.stringify(combat_capture))
		return terminal(fixture)
	corpse_links["base/rules"] = combat_capture.payload
	check("native COMBAT exact actual CHAR receipt links",true,core.physical.persistence.save_validate_links(corpse_links).ok)
	var target: Dictionary = core.saves.new_target("Native local room")
	check("native SAVE allocates actual catalog target",true,target.ok)
	if not target.ok: observations.native_target = target; return terminal(fixture)
	var capture_started := Time.get_ticks_usec()
	var publication: Dictionary = await core.saves.publish({"session":scope,"operation":"native-room-save","mode":"manual","target":target.target})
	observations.native_publication_usec = Time.get_ticks_usec()-capture_started
	check("native SAVE commits actual coherent generation",true,publication.get("committed",false))
	if not publication.get("committed",false):
		observations.native_publication = publication
		print("NATIVE PUBLICATION ",JSON.stringify(publication))
		return terminal(fixture)
	var catalog: RefCounted = core.saves.publication_catalog()
	var selected: Dictionary = catalog.selected(publication.identity)
	var selection := {"schema":"native-load-selection-v1","root":selected.root,"revision":selected.revision,"reference":selected.reference,"origin":"manual"}
	var original_scope: String = scope
	var original_clock: int = core.calendar.query().timestamp
	var original_bytes := FileAccess.get_file_as_bytes(catalog.root.path_join(selected.reference.file))
	completion_source = {"selection":selection.duplicate(true),"character":final_char.payload.duplicate(true),"item":final_item.payload.duplicate(true),"npc":final_npc.payload.duplicate(true),"world":world_capture.payload.duplicate(true),"movement":movement_capture.payload.duplicate(true),"rules":combat_capture.payload.duplicate(true),"clock":original_clock,"bytes":NativeBundle.digest(original_bytes)}
	var native_evidence := FileAccess.open(str(fixture.sandbox).path_join("native-source.generation.zip"),FileAccess.WRITE)
	if native_evidence != null: native_evidence.store_buffer(original_bytes); native_evidence.close()
	observations.native_generation = {"reference":selected.reference.duplicate(true),"source":"native-source.generation.zip","owners":corpse_links.keys(),"actors":final_char.payload.records.size(),"possessions":final_item.payload.possessions.size(),"containers":final_item.payload.containers.size()}
	var unrelated := core.gates.acquire("native-room-independent","",["simulation","input"])
	core.milestone.connect(func(name, _context):
		if name == "session_restored": restored_count += 1)
	core.terminal.connect(func(value): native_events.append(value.duplicate(true)))
	core.state_changed.connect(func(_old,current,reason): native_trace.append({"phase":current.phase,"reason":reason,"progress":core._operation.get("reconstruction_progress",{}).duplicate(true)}))
	var cover_monitor := func():
		if core.busy() and not core.snapshot().ready and (not shell.get_node("StartupBackdrop").is_visible_in_tree() or shell_owner.vitals_view.is_visible_in_tree()): uncovered_frames += 1
	RenderingServer.frame_pre_draw.connect(cover_monitor)
	core.request({"id":"native-room-stock-guard","mode":"load","origin":scope,"selection":selection})
	for i in 10:
		if core.snapshot().phase == "confirmation" or not core.busy(): break
		await shell.get_tree().process_frame
	if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
	check("native stock load stops before teardown",[original_scope,true,false],[core.snapshot().session,core.snapshot().ready,core.busy()])
	check("native stock guard preserves physical pose",movement_capture.payload.player.position,NativeContext.vector(move.ground_context(scope).position))
	check("native stock guard preserves actor facts",final_char.payload,owner.capture_records(core.provider,scope).get("payload",{}))
	var admitted: Dictionary = core.request({"id":"native-room-load","mode":"load","origin":scope,"selection":selection,"reconstruction_course":"phase-only-v1"})
	check("native real generation load admitted","pending",admitted.kind)
	for i in 10:
		if core.snapshot().phase == "confirmation" or not core.busy(): break
		await shell.get_tree().process_frame
	check("native real owners pass pre-teardown validation","confirmation",core.snapshot().phase)
	if core.snapshot().phase != "confirmation":
		observations.native_preflight = [core.snapshot(),core.operation_details()]
		print("NATIVE PREFLIGHT ",JSON.stringify(observations.native_preflight))
		return terminal(fixture)
	var reconstruction_started := Time.get_ticks_usec()
	core.confirm(core.ticket(),true)
	for i in 240:
		if core.snapshot().phase == "reconstruction" or not core.busy() or core.cleanup_blocked(): break
		await shell.get_tree().physics_frame
	check("native actual room reaches gated reconstruction","reconstruction",core.snapshot().phase)
	if core.snapshot().phase != "reconstruction":
		observations.native_reconstruction = [core.snapshot(),core.operation_details(),native_events,native_trace]
		print("NATIVE RECONSTRUCTION ",JSON.stringify(observations.native_reconstruction))
		return terminal(fixture)
	var replacement: String = core.snapshot().session
	observations.native_reconstruction_usec = Time.get_ticks_usec()-reconstruction_started
	check("native replacement scope is new",true,replacement != original_scope)
	check("native actual room stays nonplayable",[false,false,false,0],[core.snapshot().ready,core.gates.simulation(),core.gates.gameplay_input(),restored_count])
	shell.session_shell.schedule_render()
	for i in 3: await shell.get_tree().process_frame
	check("native gated room keeps stock loading cover",true,shell.panel.is_visible_in_tree())
	check("native loading backdrop covers complete viewport",true,shell.get_node("StartupBackdrop").is_visible_in_tree() and shell.get_node("StartupBackdrop").get_global_rect().encloses(shell.get_viewport_rect()))
	check("native loading hides unready actor HUD",false,shell_owner.vitals_view.is_visible_in_tree())
	if DisplayServer.get_name() != "headless": await capture(shell,"native-reconstruction-gated")
	check("native exact TIME restored",original_clock,core.calendar.query().timestamp)
	check("native early WORLD before baseline builder",world_capture.payload,controlled.baseline_facts.world)
	check("native early TIME before baseline builder",original_clock,controlled.baseline_facts.clock.timestamp)
	check("native early COMBAT clock before baseline builder",combat_capture.payload.owners.physical.elapsed_ns,controlled.baseline_facts.physical_elapsed)
	check("native actual saved visit context",world_capture.payload,core.world.projection(replacement).state)
	for actor in final_char.payload.records:
		var actual_record: Dictionary = core.actors._actors[actor].record
		check("native actual CHAR restored "+actor,final_char.payload.records[actor].record,preload("res://scripts/save/bounded_json.gd").normalize(NativeContext.rebind(actual_record,replacement,NativeContext.SCOPE,core.actors.definitions.content_ticket(),0)))
	check("native actual ITEM identity high water",final_item.payload.counters,core.items.counters().identities)
	var actual_items: Array = core.items._possessions.values()
	actual_items.sort_custom(func(a,b): return core.items._id_key(a.id) < core.items._id_key(b.id))
	var expected_items: Array = final_item.payload.possessions.duplicate(true)
	expected_items.sort_custom(func(a,b): return core.items._id_key(a.id) < core.items._id_key(b.id))
	check("native actual ITEM exact custody and resources",expected_items,actual_items)
	check("native actual equipment and condition restored",final_item.payload.native,core.items.persistence.native.capture(replacement).get("value",{}))
	check("native actual NPC high water retained",final_npc.payload.serial,core.enemies._serial)
	for id in combat_capture.payload.owners:
		var actual_combat_owner: RefCounted = core.physical.persistence._owners()[id]
		var actual_combat: Dictionary = actual_combat_owner.native_capture()
		check("native actual retained combat owner "+id,combat_capture.payload.owners[id],actual_combat.get("payload",{}))
	check("native actual original corpse identity",remains.corpse,core.corpses.projection(replacement,remains_source.actor).corpse)
	check("native actual looted corpse remains empty",true,core.corpses.projection(replacement,remains_source.actor).empty)
	check("native actual moved player centre",movement_capture.payload.player.position,NativeContext.vector(move.ground_context(replacement).position))
	check("native actual saved velocity",movement_capture.payload.player.physical.velocity,NativeContext.vector(move.ground_context(replacement).velocity))
	check("native actual saved facing",movement_capture.payload.player.facing,preload("res://scripts/save/bounded_json.gd").normalize({"version":1,"yaw":shell_owner.view.facing.x,"pitch":shell_owner.view.facing.y}))
	check("native source committed generation unchanged",NativeBundle.digest(original_bytes),NativeBundle.digest(FileAccess.get_file_as_bytes(catalog.root.path_join(selected.reference.file))))
	check("native unrelated suspension remains",true,core.gates._holds.has(unrelated))
	check("native fresh RNG remains dormant",["",{},"load",true],[core.randomness.snapshot().scope,core.randomness.snapshot().sources,core.randomness.snapshot().candidate.get("mode"),core.randomness.snapshot().candidate.get("initialized")])
	var late_outcome: Dictionary = core.reconstruction._work.outcomes.back().result
	check("native actual duplicate phase callback rejects",false,core.reconstruction.complete(move.persistence,late_outcome.request,late_outcome))
	var stale_packet: Dictionary = late_outcome.request.duplicate(true); stale_packet.ticket.scope = original_scope
	check("native actual stale-scope phase callback rejects",false,core.reconstruction.complete(move.persistence,stale_packet,late_outcome))
	check("native ordinary ITEM mutations remain unavailable",false,core.items.construct(core.provider,{"session":replacement,"context":"player","request":"native-no-gameplay","profile":"dfu-item-113","body":"male-human","category":"weapon","material":"steel","style":"default","quantity":1}).ok)
	check("native actual old-scope corpse callback rejects",false,core.corpses.resume(original_scope,remains_source.actor).ok)
	var reviewed_ticket: Dictionary = core.ticket()
	check("native gated review cleans safely",true,core.end_reconstruction_review(reviewed_ticket))
	check("native cleanup expires ITEM publication",false,core.items.persistence.restore_ready(reviewed_ticket))
	# Real owners validate the original generation again from the empty title
	# scope. Omit a required requester only after preflight to exercise the real
	# ITEM registration boundary and CORE's retained cleanup provider/retry.
	controlled.omit_restore_context = true
	controlled.fail_native_cleanup = true
	core.request({"id":"native-room-link-failure","mode":"load","origin":core.snapshot().session,"selection":selection,"reconstruction_course":"phase-only-v1"})
	for i in 240:
		if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
		if core.cleanup_blocked() or not core.busy(): break
		await shell.get_tree().physics_frame
	check("native missing requester triggers safe cleanup",true,core.cleanup_blocked())
	var retained_failure: Dictionary = core._receipts["native-room-link-failure"].result.get("reconstruction_failure",{})
	observations.native_injected_failure = retained_failure
	check("native missing requester fails during real hydration",["hydrate","base/item"],[retained_failure.get("phase"),retained_failure.get("participant")])
	check("native unsafe cleanup prevents new entry","busy",core.request({"id":"native-room-blocked","mode":"load","origin":core.snapshot().session,"selection":selection,"reconstruction_course":"phase-only-v1"}).kind)
	check("native failed load never reveals gameplay",[false,false,0],[core.snapshot().ready,core.gates.gameplay_input(),restored_count])
	var obsolete_cleanup: Dictionary = core._cleanup.get("ticket",{}).duplicate(true)
	controlled.fail_native_cleanup = false
	controlled.omit_restore_context = false
	check("native actual cleanup provider retries",true,core.retry_cleanup())
	check("native retry retires blocked scope",false,core.cleanup_blocked())
	check("native obsolete cleanup completion rejects",false,core.complete_cleanup(obsolete_cleanup,{"ok":true}))
	check("native failed load releases exact storage lease",true,core.saves.restore._lease.is_empty())
	check("native failure retires actual actor registry",true,core.actors._actors.is_empty())
	check("native failure retires actual ITEM custody",0,core.items.counters().possessions)
	check("native failure leaves original generation unchanged",NativeBundle.digest(original_bytes),NativeBundle.digest(FileAccess.get_file_as_bytes(catalog.root.path_join(selected.reference.file))))
	core.request({"id":"native-room-retry","mode":"load","origin":core.snapshot().session,"selection":selection,"reconstruction_course":"phase-only-v1"})
	for i in 240:
		if core.snapshot().phase == "confirmation": core.confirm(core.ticket(),true)
		if core.snapshot().phase == "reconstruction" or not core.busy() or core.cleanup_blocked(): break
		await shell.get_tree().physics_frame
	check("native retry reconstructs same real generation","reconstruction",core.snapshot().phase)
	check("native retry never duplicates possessions",final_item.payload.possessions.size(),core.items.counters().possessions)
	check("native retry retains NPC high water without respawn",final_npc.payload.serial,core.enemies._serial)
	check("native retry ends with safe cleanup",true,core.end_reconstruction_review(core.ticket()))
	core.gates.release(unrelated,"native-room-independent")
	check("native gated review never emits restored",0,restored_count)
	RenderingServer.frame_pre_draw.disconnect(cover_monitor)
	check("native replacement never exposes an uncovered frame",0,uncovered_frames)
	observations.native_owner_scope = "Real CORE/SAVE/DATA/TIME/LOC/WORLD/CHAR/ITEM/NPC/corpse/interaction/COMBAT/MOVE owners; controlled MAGIC absence and initial damage stimulus. Gated reconstruction only; playable completion remains Increment 3."
	return terminal(fixture)

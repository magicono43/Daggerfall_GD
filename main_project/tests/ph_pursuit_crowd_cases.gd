extends "res://tests/ph_rat_frame_cases.gd"
## Controlled crowd in the real rat-room geometry. The disposable authored block
## adds two declared marker identities through DATA; no live actor is teleported.
var crowd_count := 4
var stair_course := false
var stair_target := 0
var stair_enemy_starts := {}
var stair_activity := {}
var stair_trace := []
var crowd_ai_control := "all"
var ai_control_ready := true
## Diagnostic only. Zero preserves the process's original engine setting.
## JSON numbers arrive as floats, but strings/fractions/other rates must reject.
static func diagnostic_physics_rate(fixture: Dictionary, original: int) -> int:
	var rate: Variant = fixture.get("diagnostic_physics_hz",0)
	if typeof(rate) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(rate)): return -1
	var numeric := float(rate)
	if numeric not in [0.0,50.0,60.0]: return -1
	return original if numeric == 0 else int(numeric)
class PursuerControl extends "res://scripts/npc/relevance.gd":
	# Diagnostic only: retain bodies, AV and the full production band/probe pass.
	# Filter downstream idle updates; current pursuits and owner obligations win.
	var focus := {}
	func _init(owner: RefCounted, sensing: RefCounted) -> void: super(owner,sensing)
	func scheduled(scope: String, packet: Dictionary) -> Array:
		var ordinary := super.scheduled(scope,packet)
		if focus.is_empty(): return ordinary
		var required := _forced()
		var selected := ordinary.filter(func(actor: String): return focus.has(actor) or required.has(actor))
		diagnostics.control_excluded = ordinary.size()-selected.size()
		diagnostics.scheduled = selected.size()
		return selected
	func retire() -> void:
		super.retire(); focus.clear()
func before_population_entry() -> void:
	if stage == "frames-crowd":
		# Compare the same cosmetic schedule across performance runs.
		shell.enemy_visuals._audio_rng.seed = 241216
	if crowd_ai_control == "pursuers":
		ai_control_ready = core.sensing.relevance._scope.is_empty()
		check("AI attribution replacement precedes live relevance binding",true,ai_control_ready)
		if ai_control_ready: core.sensing.relevance = PursuerControl.new(core,core.sensing)
	if not stair_course: super.before_population_entry(); return
	# Stock review equipment prevents a successful pursuit from terminating the
	# twenty-second benchmark through player death. Enemy stats remain stock.
	var control := host.panel.find_child("FreshEntryOutfit",true,false) as OptionButton
	var choices: Array = [{"id":""}]+core.provider.scenario().record.value.outfits
	var index := choices.find_custom(func(c: Dictionary): return c.id == "ph-armor-daedric")
	check("stair crowd stock armor outfit exists",true,control != null and index >= 0)
	if control != null and index >= 0: control.select(index); control.item_selected.emit(index)
func end_physics(delta: float) -> void:
	super.end_physics(delta)
	if not stair_course or not collecting: return
	if not is_instance_valid(shell.placement._actor) or not rats.all(func(actor: String): return is_instance_valid(observed_bodies[actor])): return
	for actor: String in rats:
		var position: Vector3 = observed_bodies[actor].global_position
		if not stair_activity.has(actor): stair_activity[actor] = {"previous":position,"moving_ticks":0,"travel":0.0,"maximum_y":position.y}
		var activity: Dictionary = stair_activity[actor]
		var travel: float = position.distance_to(activity.previous)
		if travel > 0.0001: activity.moving_ticks += 1
		activity.travel += travel; activity.previous = position; activity.maximum_y = maxf(activity.maximum_y,position.y)
	if stair_trace.size() < 1200:
		var poses := {"player":shell.placement._actor.global_position}
		for actor: String in rats: poses[actor] = observed_bodies[actor].global_position
		stair_trace.append(poses)
func tracked_records() -> Array:
	var records := super.tracked_records()
	for index in range(3,crowd_count+1): records.append("pursuit-"+str(index))
	return records
func measured_seconds() -> float: return 40.0 if stair_course else 20.0
func warm_seconds() -> float: return 0.25 if stair_course else super.warm_seconds()
func minimum_frames() -> int:
	# Keep a modest sampling floor independent of the performance under test.
	return 30 if stair_course else super.minimum_frames()
func check_course_travel() -> void:
	if not stair_course: super.check_course_travel(); return
	var climbed := {}
	for actor: String in rats:
		climbed[actor] = float(stair_activity[actor].maximum_y)-float(stair_enemy_starts[actor])
	check("every pursuer actually climbs the source staircase",true,climbed.values().all(func(y: float): return y > 3))
	observations.stair_climb = climbed
	observations.stair_activity = stair_activity
	observations.stair_waypoints = stair_target
	check("running course traverses both directions on the stairs",true,stair_target >= 4)
	check("every stair pursuer actually moves for at least five seconds",true,stair_activity.values().all(func(a: Dictionary): return a.moving_ticks >= 300))
	check("every stair rat retains pursuit for ninety percent of updates",true,rats.all(func(actor: String): return physics_samples.filter(func(s: Dictionary): return s.pursuing.has(actor)).size() >= physics_samples.size()*0.9))
	check("every final stair capsule remains valid",true,rats.all(func(actor: String):
		var state: Dictionary = core.enemies.placement._bodies[actor]
		var profile: Dictionary = core.movement.profile(actor)
		return profile.ok and state.motor.contact_volume_clear(state.node.get_world_3d().direct_space_state,state.motor._shape.shape,state.node.global_position,profile.value.surface)))
	write(sandbox.path_join("stair-physical-trace.json"),JSON.stringify(preload("res://scripts/save/native_vectors.gd").encode(stair_trace)))
	observations.stair_final = {}
	for actor: String in rats:
		observations.stair_final[actor] = {"pose":str(observed_bodies[actor].global_position),"movement":str(core.movement._states.get(actor,{}))}
		var direction: Vector3 = shell.placement._actor.global_position-observed_bodies[actor].global_position; direction.y = 0
		var profile: Dictionary = core.movement.profile(actor)
		if not profile.ok: observations.stair_final[actor].profile_error = profile; continue
		observations.stair_final[actor].probe = str(core.enemies.placement.probe_motion(core.movement,core.snapshot().session,actor,core.world._ticket,direction.normalized()*(4.0/60),profile.value.surface,"ground"))
		observations.stair_final[actor].sensing = str(core.sensing.movement_intent(core.snapshot().session,actor))
		if float(climbed[actor]) < 3:
			var state: Dictionary = core.enemies.placement._bodies[actor]
			var space: PhysicsDirectSpaceState3D = state.node.get_world_3d().direct_space_state
			var query: PhysicsShapeQueryParameters3D = state.motor._query(state.motor._shape.shape,state.node.global_position,0.0)
			observations.stair_final[actor].overlaps = []
			for hit: Dictionary in space.intersect_shape(query,8): observations.stair_final[actor].overlaps.append({"record":str(shell.dungeon_assembly._hit_record(hit.collider,hit.shape)),"type":hit.collider.get_class(),"position":str(hit.collider.global_position)})
			var ray := PhysicsRayQueryParameters3D.create(state.node.global_position+Vector3.UP*2,state.node.global_position+Vector3.DOWN*2); ray.exclude = [state.node.get_rid()]
			observations.stair_final[actor].floor = str(space.intersect_ray(ray))
			observations.stair_final[actor].contact_pairs = str(space.collide_shape(query,8))
			var parameters := PhysicsTestMotionParameters3D.new(); parameters.from = state.node.global_transform; parameters.motion = Vector3.ZERO; parameters.margin = float(profile.value.surface.motion_margin)*2; parameters.recovery_as_collision = true; parameters.max_collisions = 8
			var result := PhysicsTestMotionResult3D.new(); PhysicsServer3D.body_test_motion(state.node.get_rid(),parameters,result)
			observations.stair_final[actor].native_recovery = {"travel":str(result.get_travel()),"contacts":[]}
			for index in result.get_collision_count(): observations.stair_final[actor].native_recovery.contacts.append({"depth":result.get_collision_depth(index),"normal":str(result.get_collision_normal(index)),"point":str(result.get_collision_point(index))})
func population_gameplay() -> void:
	if not ai_control_ready: return
	var original_hz := Engine.physics_ticks_per_second
	var physics_hz := diagnostic_physics_rate(_frame_fixture,original_hz)
	check("physics-rate diagnostic configuration is valid",true,physics_hz > 0)
	if physics_hz <= 0: return
	observations.physics_rate_control = {"original_hz":original_hz,"requested_hz":_frame_fixture.get("diagnostic_physics_hz",0),"selected_hz":physics_hz}
	if crowd_ai_control == "pursuers":
		var focused := {}
		for source: Dictionary in core.world.population.state.sources.values():
			if source.identity.placement == "placement-00001" and source.identity.record in tracked_records() and source.status == "assigned": focused[source.actor] = true
		check("AI attribution retains every authored pursuer",crowd_count,focused.size())
		if focused.size() != crowd_count: return
		core.sensing.relevance.focus = focused
		observations.ai_cost_control = {"mode":crowd_ai_control,"focus":focused.keys(),"residents":core.enemies._actors.size(),"bodies":core.enemies.placement._bodies.size(),"visuals":shell.enemy_visuals.instances.size()}
	if _frame_fixture.get("crowd_setup_only",false):
		var visuals: Dictionary = shell.enemy_visuals.instances
		var bodies: Dictionary = core.enemies.placement._bodies
		var ready: bool = not bodies.is_empty() and visuals.size() == bodies.size() and visuals.has_all(bodies.keys())
		check("crowd setup has a sprite for every physical actor",true,ready)
		if not ready: return
		if _frame_fixture.compare_world_rendering and DisplayServer.get_name() != "headless":
			var comparison: Dictionary = await preload("res://tests/ph_billboard_probe.gd").compare(host,shell,sandbox)
			observations.billboard_comparison = comparison
			check("populated PH scenery agrees with CPU control",true,comparison.ok)
		observations.setup_only = {"ready":core.snapshot().ready,"residents":core.enemies._actors.size(),"control":crowd_ai_control,"bodies":bodies.size(),"sprites":visuals.size()}
		return
	if stair_course: await equip_population_armor()
	var stairs := []
	for key: String in ["placement-00001/record-00057","placement-00001/record-00102","placement-00001/record-00335","placement-00001/record-00378"]:
		var b: Dictionary = shell.dungeon_assembly._committed.bindings.get(key,{})
		if not b.is_empty(): stairs.append({"key":key,"bounds":str(b.bounds),"pose":str(b.transform),"model":b.record.model_id})
	var floors := []
	var space: PhysicsDirectSpaceState3D = shell.dungeon_assembly.placement_space(core.world._ticket)
	for x in [26,30,34,38,42,46]:
		for z in [-33,-30,-26]:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,35,z),Vector3(x,10,z)))
			floors.append({"x":x,"z":z,"position":str(hit.get("position")),"normal":str(hit.get("normal"))})
	write(sandbox.path_join("giant-stair-survey.json"),JSON.stringify({"stairs":stairs,"floors":floors}))
	# Change only this disposable engine process after ordinary entry; production
	# settings, providers, clocks, population and rendering remain composed.
	if physics_hz != original_hz: Engine.physics_ticks_per_second = physics_hz
	await super.population_gameplay()
	if physics_hz != original_hz: Engine.physics_ticks_per_second = original_hz
	check("physics-rate diagnostic restores the original process setting",original_hz,Engine.physics_ticks_per_second)
	# The shared kiting course returns a fixed-step behavior trace, not natural
	# frame samples. Only the actual frame course may assert this observation.
	if stage == "frames-crowd": check("natural course measured the selected physics rate",physics_hz,observations.natural_frames.physics_hz)
func drive(delta: float) -> void:
	if not stair_course: super.drive(delta); return
	process_start = Time.get_ticks_usec()
func begin_physics(delta: float) -> void:
	super.begin_physics(delta)
	if not stair_course: return
	stair_input()
	shell.view.advance(delta)
func stair_input() -> void:
	if shell._focus_hold != 0: shell.focus_changed(true)
	if not core.snapshot().ready or not core.gates.simulation(): return
	var position: Vector3 = shell.placement._actor.global_position
	for actor: String in rats:
		if not stair_enemy_starts.has(actor): stair_enemy_starts[actor] = observed_bodies[actor].global_position.y
	# The source stair width is z=-32..-25.6. Leave real capsule clearance
	# beside each edge rather than descending through the pursuing centre crowd.
	var targets := [Vector3(39,0,-26.1),Vector3(39,0,-31.5),Vector3(28,0,-31.5),Vector3(28,0,-26.1)]
	var target: Vector3 = targets[stair_target%targets.size()]
	if Vector2(position.x-target.x,position.z-target.z).length() < 0.7:
		stair_target += 1; target = targets[stair_target%targets.size()]
	var direction := Vector3(target.x-position.x,0,target.z-position.z)
	var yaw := rad_to_deg(atan2(direction.x,-direction.z))
	var look := InputEventMouseMotion.new(); look.position = host.get_viewport_rect().get_center()
	look.relative = Vector2(wrapf(yaw-shell.view.facing.x,-180,180)/float(shell.view._response.mouse_x),0)
	host.get_viewport().push_input(look)
	# Repeated real up/down flights keep a crowd moving rather than parking
	# above the crest while rear pursuers face a last-known clue.
	key(KEY_W,direction.length() > 0.6); key(KEY_D,false); key(KEY_S,false)
func before_population_prepare(fixture: Dictionary) -> bool:
	crowd_count = int(fixture.get("crowd_count",4))
	crowd_ai_control = fixture.get("crowd_ai_control","all")
	stair_course = fixture.get("crowd_terrain","flat") == "stairs"
	if crowd_count not in [4,5]: return false
	if not super.before_population_prepare(fixture): return false
	var checked: Dictionary = host.controller.providers.check_classic(fixture.classic_source)
	if not checked.ok or not host.controller.providers.activate_classic(checked).ok: return false
	var adapter: RefCounted = host.controller.providers.layouts
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/layouts/profile.json"))
	var mapping: Dictionary = profile.blocks.filter(func(b: Dictionary): return b.id == "block-1094")[0]
	var raw: Dictionary = host.controller.providers.classic.read_record("BLOCKS.BSA",{"ordinal":int(mapping.ordinal)})
	check("controlled crowd checks original room payload",mapping.sha256,preload("res://scripts/data/actor_input_formats.gd").sha256(raw.bytes))
	var decoded: Dictionary = preload("res://scripts/data/layout_formats.gd").decode(raw.bytes,mapping.name)
	check("controlled crowd decodes original room block",true,decoded.ok)
	if not decoded.ok: return false
	for record: Dictionary in decoded.records:
		record.id = mapping.records[str(record.address)]
		if record.has("action"): record.action.target = mapping.records.get(str(record.action.target_address),"") if record.action.link_required else ""
	write(sandbox.path_join("crowd-original-block.json"),JSON.stringify(decoded))
	var block := {"mode":"authored","format":"RDB","records":decoded.records.duplicate(true),"structure":{}}
	# Decoded RDB uses source root addresses. Authored structure explicitly assigns
	# every stable record to a root; the original spatial root is immaterial to LOC.
	block.structure = {"width":1,"height":1,"model_references":[],"roots":[[]]}
	var by_id := {}
	for record: Dictionary in block.records:
		if record.type == "model": record.description = record.get("model",{}).get("description","")
		if record.has("unused_action"): record.unused = {"source_nonexecuting_action":record.unused_action.duplicate(true)}
		var allowed := ["id","type","transform","marker_purpose","model_id","texture","flags","radius","action","trigger_starting_lock","sound_index","magnitude","description","unused"]
		for field: String in record.keys():
			if field not in allowed: record.erase(field)
		by_id[record.id] = record; block.structure.roots[0].append(record.id)
		if record.type == "model": block.structure.model_references.append({"model_id":record.model_id,"description":record.get("description","")})
		if record.has("action"):
			var fields := ["kind","target","axis","duration","magnitude"] if record.type == "model" else ["kind","target"]
			for field: String in record.action.keys():
				if field not in fields: record.action.erase(field)
	var envelope: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(host.controller.mods.root.path_join("Overrides/rat-kiting-layout.json")))
	var data: Dictionary = envelope.entries[0].value.data
	var block_ref := "packs/pursuit.review#pursuit-room"
	data.placements[0].block = block_ref
	for group: Array in [data.population.sources,data.get("treasure",[]),data.arrivals.landings]:
		for source: Dictionary in group:
			if source.get("placement") != "placement-00001": continue
			source.guard.block = block_ref; source.guard.erase("payload_sha256")
			if source in data.population.sources:
				var r: Dictionary = by_id[source.record]
				source.guard.parameters.action = r.get("action",r.get("unused_action",{})).duplicate(true)
	for index in crowd_count-2:
		var record: Dictionary = by_id["record-00113"].duplicate(true)
		record.id = "pursuit-"+str(index+3)
		record.transform.position = [1280+index*56,-539,320]
		block.records.append(record); block.structure.roots[0].append(record.id)
		var source: Dictionary = data.population.sources.filter(func(s: Dictionary): return s.record == "record-00113")[0].duplicate(true)
		source.record = record.id; source.guard.transform = record.transform.duplicate(true)
		source.selection.id = "dungeon-skeleton" if index == 1 and fixture.get("crowd_skeleton",false) else "dungeon-rat"
		source.provenance = {"source":"Disposable pursuit-density reproduction; copied source marker and original room geometry","qualification":"Authored additional marker, not an original vanilla spawn or player route reproduction"}
		data.population.sources.append(source)
	if stair_course:
		# Spread lanes isolate stair pursuit cost; the flat room retains the
		# clustered crowd. Every capsule still chooses the same real player target.
		var positions := [[1120,-611,1040],[1120,-611,1088],[1120,-611,1136],[1120,-611,1184],[1120,-611,1232]]
		for index in crowd_count:
			var id: String = tracked_records()[index]
			var source: Dictionary = data.population.sources.filter(func(s: Dictionary): return s.record == id)[0]
			var record: Dictionary = block.records.filter(func(r: Dictionary): return r.id == id)[0]
			record.transform.position = positions[index]; record.transform.rotation = [0,-512,0]
			source.guard.transform = record.transform.duplicate(true)
		by_id["record-00201"].transform.position = [1360,-851,1200]
		for landing: Dictionary in data.arrivals.landings:
			if landing.id == "rat-room-review":
				landing.guard.transform = by_id["record-00201"].transform.duplicate(true); landing.forward = [1,0,0]
	else:
		# Start on the established running orbit, rather than running radially
		# out of its centre through five incoming pursuers during scheduler warmup.
		by_id["record-00201"].transform.position = [1532,-539,280]
		for landing: Dictionary in data.arrivals.landings:
			if landing.id == "rat-room-review": landing.guard.transform = by_id["record-00201"].transform.duplicate(true)
	var reason: String = adapter.validate_record("pursuit-room",adapter.value("block",block))
	check("authored crowd block validates", "",reason)
	if not reason.is_empty(): return false
	var package := manifest("pursuit.review")
	package.capabilities = ["data.layout-inputs-v1"]; package.content = ["block.json"]
	var folder: String = host.controller.mods.root.path_join("Mods/PursuitReview")
	write(folder.path_join("mod.json"),JSON.stringify(package))
	write(folder.path_join("block.json"),JSON.stringify({"domain":"layout.inputs","path":"packs/pursuit.review","operation":"add","entries":[{"id":"pursuit-room","value":adapter.value("block",block)}]}))
	# Rebind source guards to the equivalent authored record interpretation. The
	# resource bytes and actual secret-door mechanics are retained.
	var secrets: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_layouts.json")).entries[0].value.secrets
	for secret: Dictionary in secrets:
		if secret.has("motion") and secret.key.begins_with("placement-00001/"):
			var record: Dictionary = JSON.parse_string(JSON.stringify(by_id[secret.key.get_slice("/",1)]))
			record.door_metadata = {"classification":"authored-rdb-door-tags-v1","description":record.get("description",""),"candidate":record.model_id != 72100 and record.get("description","") in ["DOR","DDR","NEW","CAV"]}
			secret.motion.record_sha256 = preload("res://scripts/data/variant_resolution.gd").digest(record)
		for contact: Dictionary in secret.sweep_contacts:
			if not contact.key.begins_with("placement-00001/"): continue
			var record: Dictionary = JSON.parse_string(JSON.stringify(by_id[contact.key.get_slice("/",1)]))
			record.door_metadata = {"classification":"authored-rdb-door-tags-v1","description":record.get("description",""),"candidate":record.model_id != 72100 and record.get("description","") in ["DOR","DDR","NEW","CAV"]}
			contact.record_sha256 = preload("res://scripts/data/variant_resolution.gd").digest(record)
	write(host.controller.mods.root.path_join("Overrides/pursuit-mechanisms.json"),JSON.stringify({"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"secrets":secrets}}]}))
	write(host.controller.mods.root.path_join("Overrides/rat-kiting-layout.json"),JSON.stringify(envelope))
	host.controller.mods.rescan()
	host.controller.mods.edit("pursuit.review","toggle")
	return true
func check_inventory(inventory: Array) -> void:
	check("classic inventory retains unchanged border markers",17,inventory.size())
	check("effective crowd declares additional authored markers",40+crowd_count,core.world.population.state.sources.size())
func population_checks() -> void:
	check("crowd retains full resident population",baseline_population_count()+crowd_count-2,core.enemies._actors.size())
	check("crowd has actual independently constructed bodies",baseline_population_count()+crowd_count-2,core.enemies.placement._bodies.size())
	check("crowd releases construction work",{},core.enemies._operations)

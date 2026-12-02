extends "res://scripts/session/native_local_provider.gd"
## Fresh authored M2 entry alongside the existing qualified native-load provider.
## Owners retain facts; this coordinator retains only captured work and receipts.
const Scenario = preload("res://scripts/data/m2_scenarios.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _entry := {}
var _m2_scope := ""
var _lighting: Node3D
var _light: OmniLight3D
var timings := {}

func scenario() -> Dictionary:
	return lifecycle().actors.definitions.query(Scenario.DOMAIN,"catalog",Scenario.KEY)
func selection() -> Dictionary:
	var read := scenario()
	return {"schema":"m2-scenario-selection-v1","key":Scenario.KEY,"content":lifecycle().actors.definitions.content_ticket(),"definition":Hash.digest(read.record)} if read.ok else {}
func fresh_active() -> bool: return not _m2_scope.is_empty() and _m2_scope == lifecycle().snapshot().session
func _current(ticket: Dictionary, phase: String) -> bool:
	return lifecycle().provider == self and lifecycle().ticket() == ticket and lifecycle().snapshot().phase == phase
func prepare(ticket: Dictionary, intent: Dictionary) -> Dictionary:
	if intent.get("selection",{}).get("schema") != "m2-scenario-selection-v1": return super.prepare(ticket,intent)
	if intent.mode != "new" or intent.selection != selection(): return unavailable("The selected M2 scenario is missing or changed. Return to title and select again.")
	_entry = {"ticket":ticket.duplicate(true),"scenario":scenario().record.value.duplicate(true),"started":Time.get_ticks_usec()}
	call_deferred("_prepare_m2",ticket.duplicate(true))
	return {"pending":true}
func _prepare_m2(ticket: Dictionary) -> void:
	if not _current(ticket,"preflight") or _entry.get("ticket") != ticket: return
	var shell: RefCounted = _shell.get_ref()
	var v: Dictionary = _entry.scenario
	var request := {"id":ticket.id,"requester":"CORE-m2-entry","session":ticket.scope,"core_ticket":ticket.duplicate(true),"content_ticket":lifecycle().actors.definitions.content_ticket(),"preparation":"m2-opening-v1","layout":v.layout,"arrival":{"route":v.route,"kind":"opening","doorway":""}}
	var result: Dictionary = shell.dungeon_assembly.begin(request)
	var layout: Dictionary = result.get("ticket",{})
	while result.get("kind") == "staging":
		if not _current(ticket,"preflight"): return
		result = shell.dungeon_assembly.step(layout)
		if result.get("kind") == "staging": await shell.host.get_tree().process_frame
	if result.get("kind") == "staged": result = await shell.dungeon_assembly.finish(layout)
	if not _current(ticket,"preflight"): return
	if not result.get("collision_ready",false):
		lifecycle().complete_preflight(ticket,result); return
	_entry.layout = result.ticket.duplicate(true)
	# Required early context comes from declared inputs, never a rendered mesh.
	var input: Dictionary = shell.dungeon_assembly.layouts.location_inputs(shell.dungeon_assembly.registry,v.layout)
	if not input.ok:
		lifecycle().complete_preflight(ticket,input); return
	_entry.definition = Hash.digest(input.data)
	_entry.layout_inputs = input.data.duplicate(true)
	timings = {"preparation_usec":Time.get_ticks_usec()-int(_entry.started),"layout_serial":layout.serial,"content":request.content_ticket}
	lifecycle().complete_preflight(ticket,{"ok":true,"scenario":v.duplicate(true),"layout":_entry.layout.duplicate(true)})

func initialize_baseline(ticket: Dictionary) -> Dictionary:
	if lifecycle().last_intent.get("selection",{}).get("schema") != "m2-scenario-selection-v1": return super.initialize_baseline(ticket)
	if _entry.is_empty() or not _current(ticket,"baseline") or not lifecycle().layout_operation_owns(_entry.ticket): return unavailable("Captured fresh scenario required.")
	var core := lifecycle()
	var now: Dictionary = core.calendar.fresh_actor_clock(ticket)
	if not now.ok: return now
	var actor: Dictionary = core.actors.fresh(ticket.scope,ticket,Scenario.captured_actor(_entry.scenario),now.clock,[])
	if not actor.ok: return actor
	return {"ok":true,"services":[core.actors.service_binding(ticket.scope)]}

func initialize(ticket: Dictionary, prepared: Dictionary) -> Dictionary:
	if prepared.get("scenario") != _entry.get("scenario") or prepared.get("layout") != _entry.get("layout"): return unavailable("Captured fresh entry changed.")
	call_deferred("_initialize_m2",ticket.duplicate(true))
	return {"pending":true}
func _initialize_m2(ticket: Dictionary) -> void:
	if not _current(ticket,"initializing"): return
	var core := lifecycle()
	var shell: RefCounted = _shell.get_ref()
	var v: Dictionary = _entry.scenario
	var result: Dictionary = shell.dungeon_assembly.activate(_entry.layout)
	if result.ok:
		await shell.host.get_tree().physics_frame
		if not _current(ticket,"initializing"): return
		var state := {"schema":core.world.FRESH_DUNGEON,"layout":v.layout,"location":v.location,"definition":_entry.definition,"area":{"kind":"dungeon"},"visit":{"id":"m2-visit-"+ticket.scope,"entered_ms":core.calendar.query().timestamp,"reset_due_after_departure":false,"reset_eligible_ms":0},"weather":{"schema":"local-static-weather-v1","id":"m2-interior","revision":1,"provenance":v.provenance.duplicate(true)},"access":{"revision":1,"permitted":true,"barriers":[]},"ownership":{"revision":1,"claims":[]},"knowledge":{"discovered":true,"label":"Privateer's Hold — M2 opening block","map_records":[]},"variants":[],"claims":[]}
		result = core.world.initialize_fresh(self,ticket,state,_entry.layout)
	if result.ok:
		var candidate: Dictionary = shell.dungeon_assembly.marker_candidate(_entry.layout,v.route)
		var physical := {"intent":"doorway","mode":"standing","transport":"foot","effects":[],"fall_history":{},"velocity":Vector3.ZERO,"posture":"standing"}
		var checked: Dictionary = shell.placement.validate(candidate,physical)
		result = shell.placement.commit(candidate,checked,core.world.entry_access) if checked.kind in ["exact","corrected"] else {"ok":false,"reason":"M2 capsule placement failed: "+str(checked.get("reason",checked.kind))}
	if result.get("placement_committed",false):
		motion = preload("res://scripts/session/native_local_motion.gd").new(core,shell)
		result = motion.bind(ticket.scope,v.actor.actor)
		if result.ok: result = shell.ground.bind(ticket.scope,v.actor.actor,motion,motion.traits,motion)
		if result.ok: result = shell.prepare_fresh_entry(self,ticket,v.actor.actor,_entry.layout)
		if result.ok:
			_m2_scope = ticket.scope
			_prepare_lighting(v.lighting)
			var actor: Dictionary = core.actors.service_binding(ticket.scope); actor.player_actor = v.actor.actor
			timings.entry_usec = Time.get_ticks_usec()-int(_entry.started)
			core.complete_readiness(ticket,{"ok":true,"services":[actor,shell.ground.service_binding(ticket.scope),motion.time_binding(),motion.trait_binding()]})
			return
	if _current(ticket,"initializing"): core.complete_readiness(ticket,{"ok":false,"reason":result.get("reason","Required fresh readiness failed.")})

func _prepare_lighting(policy: Dictionary) -> void:
	var shell: RefCounted = _shell.get_ref()
	_lighting = Node3D.new(); _lighting.name = "M2Presentation"
	var environment := WorldEnvironment.new(); environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.012,0.01,0.008)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.65,0.61,0.54)
	environment.environment.ambient_light_energy = policy.ambient
	_lighting.add_child(environment); shell.host.add_child(_lighting)
	_light = OmniLight3D.new(); _light.light_color = Color(1,0.85,0.67)
	_light.light_energy = policy.energy; _light.omni_range = policy.range
	shell.view.camera.add_child(_light)
func cancel_preparation(ticket: Dictionary) -> void:
	if _entry.get("ticket") == ticket: _entry.clear()
	super.cancel_preparation(ticket)
func cleanup(ticket: Dictionary, scope: String) -> Dictionary:
	if scope == _m2_scope and not scope.is_empty():
		if is_instance_valid(_lighting): _lighting.free()
		if is_instance_valid(_light): _light.free()
		_m2_scope = ""
	return super.cleanup(ticket,scope)
func save_capture_boundary(scope: String) -> Dictionary:
	return unavailable("M2 walking sessions gain dungeon save/load in P2.") if fresh_active() else super.save_capture_boundary(scope)

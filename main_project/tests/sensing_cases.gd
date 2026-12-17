extends "res://tests/enemy_construction_cases.gd"
const Sense = preload("res://scripts/data/sensing_policy.gd")
var core: RefCounted
var sensing: RefCounted
var provider: RefCounted
var scope := ""
var loc: Node
var layout_ticket := {}
var observer := ""
var other := ""
var player_body: CharacterBody3D
var sensory_trace: Array = []
var frame_hold := 0

class Capabilities:
	extends "res://tests/controlled_session_provider.gd"
	var contexts := {}
	var relations := {}
	var outcomes := {}
	var missing := false
	func initialize_baseline(_ticket: Dictionary) -> Dictionary: return {"pending":true}
	func perception_context(r: Dictionary) -> Dictionary:
		if missing: return {"ok":false}
		return {"ok":true,"active":true,"speed_fraction":0.0,"invisibility":false,"chameleon":false,"shadow":false,"counter":false,"alternate":"none","noise":false,"dungeon":"course-dungeon","provenance":"controlled capabilities; real MAGIC/MOVE classifier pending"}.merged(contexts.get(r.observer+":"+r.target,{}),true)
	func perception_relation(r: Dictionary) -> Dictionary:
		if missing: return {"ok":false}
		return {"ok":true,"allowed":true,"hostile":true,"ally":false,"suppressed_observer":false,"suppressed_target":false,"protection":false,"quest_allowed":true,"provenance":"controlled relationship restrictions; FACT/QUEST/MAGIC pending"}.merged(relations.get(r.observer+":"+r.target,{}),true)
	func perception_outcome(r: Dictionary) -> Dictionary: return outcomes.get(r.id,{"ok":false}).duplicate(true)

class Marker:
	extends Node
	var candidate := {}
	var locations: Node
	func marker_candidate(ticket: Dictionary, route: String, _index: int) -> Dictionary:
		return candidate.duplicate(true) if candidate.get("ticket") == ticket and candidate.get("route") == route else {}
	func placement_space(ticket: Dictionary) -> PhysicsDirectSpaceState3D: return locations.placement_space(ticket)

func step(ns := 62500000) -> Dictionary:
	# Remove only this fixture's hold while synchronously accounting an interval.
	core.gates.release(frame_hold,"sensing-fixture")
	var packet: Dictionary = core.calendar_interval(shell_owner,ns)
	var clock: Dictionary = core.calendar.ordinary(shell_owner,packet)
	var result: Dictionary = sensing.advance(packet) if clock.ok else clock
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	return result
var shell_owner: RefCounted
func create_capabilities() -> RefCounted: return Capabilities.new()
func configure_services() -> void: pass
func validate_course_publication(_controller: RefCounted) -> void: pass
func mutation(callback: Callable) -> void:
	callback.call()
	await loc.get_tree().physics_frame
	await loc.get_tree().physics_frame
func move_target(position: Vector3) -> void:
	await mutation(func(): player_body.position = position)
func face(actor: String, direction: Vector3) -> void:
	core.enemies.placement._bodies[actor].node.basis = Basis.looking_at(direction,Vector3.UP)
func count_draws() -> int: return int(core.randomness.snapshot().sources["npc-perception"].logical_count)
func view() -> Dictionary: return sensing.projection(scope,observer)
func remember(label: String) -> void:
	var v := view()
	var destination: Dictionary = v.get("destination",{})
	var track: Dictionary = v.get("track",{})
	sensory_trace.append({"label":label,"target":v.get("target"),"sense":destination.get("sense","none"),"precision":destination.get("precision","none"),"position":str(destination.get("position",destination.get("centre","none"))),"remaining_ns":track.get("remaining",0),"prior":track.get("prior",false),"reason":track.get("reason","")})

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	sandbox = fixture.sandbox
	shell_owner = shell.session_shell
	core = shell_owner.core
	sensing = core.sensing
	var controller: RefCounted = shell.controller
	controller.settings.effective["startup/show_setup"] = true
	publish_course(controller.mods)
	# This course exercises independent contributors and removal. Stock
	# shared alert is verified by the Privateer's Hold rest course.
	write(controller.mods.root.path_join("Overrides/alert-mode.json"),JSON.stringify({"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":{"encounters":{"alert_mode":"contributors"}}}]}))
	var package_path: String = controller.mods.root.path_join("Mods/NPC/mod.json")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(package_path))
	package.capabilities.append("data."+Sense.VERSION)
	package.content.append("sensing.json")
	package.content.append_array(["extra-senses.json","zz-sense-mappings.json"])
	write(package_path,JSON.stringify(package))
	var baseline_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	# This course isolates ordinary hearing and unobstructed Stealth.
	# Guarantee both illusion gates pass for the exact two-roll delivery check.
	baseline_policy.stealth_requires_clear_path = true
	baseline_policy.chameleon_percent = 100
	var presence: Dictionary = baseline_policy.duplicate(true)
	presence.alternate = "presence"
	presence.chameleon_percent = 100
	presence.provenance = {"source":"controlled explicit through-wall presence; ordinary concealment still applies"}
	var noise: Dictionary = baseline_policy.duplicate(true)
	noise.noise_acquisition = true
	noise.shadow_percent = 0
	noise.provenance = {"source":"controlled explicit acoustic noise acquisition; ordinary concealment still applies"}
	# Reordered complete replacement intentionally removes stock. Map every shipped
	# and course-added archetype by ID, including additions from derived courses.
	write(controller.mods.root.path_join("Mods/NPC/extra-senses.json"),JSON.stringify({"domain":Sense.DOMAIN,"path":"policies","operation":"replace","entries":[{"id":"course-noise","value":noise},{"id":"course-sight","value":baseline_policy},{"id":"course-presence","value":presence}]}))
	var archetypes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries
	archetypes += JSON.parse_string(FileAccess.get_file_as_string(controller.mods.root.path_join("Mods/NPC/slots.json"))).entries
	var mappings: Array = []
	for entry in archetypes:
		if entry.value.kind == "archetype": mappings.append({"id":entry.id,"value":{"sensing":"course-presence" if entry.id == "course-custom" else ("course-noise" if entry.id == "course-watch" else "course-sight")}})
	write(controller.mods.root.path_join("Mods/NPC/zz-sense-mappings.json"),JSON.stringify({"domain":EnemyData.DOMAIN,"path":"catalog","operation":"patch","entries":mappings}))
	write(controller.mods.root.path_join("Mods/NPC/sensing.json"),JSON.stringify({"domain":Sense.DOMAIN,"path":"policies","operation":"patch","entries":[{"id":"course-sight","value":{"visible_bonus":11,"sight_range":20}}]}))
	write(controller.mods.root.path_join("Overrides/sensing.json"),JSON.stringify({"domain":Sense.DOMAIN,"path":"policies","operation":"patch","entries":[{"id":"course-sight","value":{"visible_bonus":10}}]}))
	controller.mods.rescan()
	controller.mods.edit("npc.course","toggle")
	var started := Time.get_ticks_usec()
	controller.select_folder(fixture.classic_source)
	evidence.complete_composition_prepare_usec = Time.get_ticks_usec()-started
	check("sensing full composition prepares",true,controller.prepared_content.get("ok",false))
	if not controller.prepared_content.get("ok",false):
		evidence.issues = controller.prepared_content.get("issues",[])
		return result(fixture)
	validate_course_publication(controller)
	var slots_path: String = controller.mods.root.path_join("Mods/NPC/slots.json")
	var slots_original := FileAccess.get_file_as_string(slots_path)
	var legacy_slots: Dictionary = JSON.parse_string(slots_original)
	var omitted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	omitted.erase("sensing")
	legacy_slots.entries.append({"id":"course-legacy-sensing","value":omitted})
	write(slots_path,JSON.stringify(legacy_slots)); controller.mods.rescan(); controller.check_content()
	check("sensing legacy omission blocks publication without stock",true,not controller.prepared_content.get("ok",false) and controller.providers.definitions.content_ticket() == -1 and controller.prepared_content.get("issues",[]).any(func(i: Dictionary): return i.get("target") == "stock" and i.reason == "Required sensing policy absent."))
	write(slots_path,slots_original)
	write(controller.mods.root.path_join("Mods/NPC/sensing.json"),JSON.stringify({"domain":Sense.DOMAIN,"path":"policies","operation":"patch","entries":[{"id":"course-sight","value":{"full_cone_degrees":361}}]}))
	controller.mods.rescan()
	controller.check_content()
	check("sensing invalid override blocks publication",[false,-1],[controller.prepared_content.get("ok",false),controller.providers.definitions.content_ticket()])
	write(controller.mods.root.path_join("Mods/NPC/sensing.json"),JSON.stringify({"domain":Sense.DOMAIN,"path":"policies","operation":"patch","entries":[{"id":"course-sight","value":{"visible_bonus":11,"sight_range":20}}]}))
	controller.mods.rescan()
	controller.check_content()
	check("sensing repaired policy prepares",true,controller.prepared_content.get("ok",false))
	check("sensing publication commits",true,controller.continue_to_menu("run").ok)
	var registry: RefCounted = controller.providers.definitions
	check("sensing complete replacement has no stock",false,registry.query(Sense.DOMAIN,"policies","stock").ok)
	var policy: Dictionary = registry.query(Sense.DOMAIN,"policies","course-sight").record
	check("sensing loose override wins",[10.0,"@loose"],[float(policy.value.visible_bonus),policy.fields.visible_bonus.provider])
	check("sensing package provenance retained",true,policy.contributors.any(func(c: Dictionary): return c.provider == "npc.course"))
	var invalid: Dictionary = policy.value.duplicate(true)
	invalid.erase("classic_scale")
	check("sensing missing policy field rejects",false,Sense.new().validate_record("bad",invalid).is_empty())
	invalid = policy.value.duplicate(true); invalid.hearing_radius = 0
	check("sensing invalid uncertainty rejects",false,Sense.new().validate_record("bad",invalid).is_empty())
	invalid = policy.value.duplicate(true); invalid.alternate = "omniscient"
	check("sensing unsupported alternate rejects",false,Sense.new().validate_record("bad",invalid).is_empty())
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archetypes.json")).entries.filter(func(e: Dictionary): return e.id == "course-monster")[0].value.duplicate(true)
	legacy.erase("sensing")
	check("sensing legacy archetype remains valid",true,EnemyData.new().validate_record("legacy",legacy).is_empty() and EnemyData.sensing_id(legacy) == "stock")
	var legacy_graph: Dictionary = {EnemyData.DOMAIN+":catalog":{"records":{"legacy":{"value":legacy,"identity":{},"winner":{}}}}}
	check("sensing omitted legacy mapping still requires stock",true,EnemyData.new().validate_references(legacy_graph).any(func(i: Dictionary): return i.target == "stock" and i.reason == "Required sensing policy absent."))
	legacy.sensing = "absent-profile"
	var missing: Dictionary = {EnemyData.DOMAIN+":catalog":{"records":{"legacy":{"value":legacy,"identity":{},"winner":{}}}}}
	check("sensing missing typed profile reference rejects",true,EnemyData.new().validate_references(missing).any(func(i: Dictionary): return i.target == "absent-profile"))
	var formula = preload("res://scripts/rule/stealth_formula.gd").new()
	check("stealth signed floor",-2,formula.calculate({"distance":0.025,"classic_scale":0.025,"skill":-1}))
	check("stealth distance quantization",50,formula.calculate({"distance":12.824,"classic_scale":0.025,"skill":50}))
	check("stealth hundred raw",100,formula.calculate({"distance":25.6,"classic_scale":0.025,"skill":50}))
	check("stealth zero scale rejects",false,formula.valid_input({"distance":1,"classic_scale":0,"skill":50}))
	var bytes := PackedByteArray()
	bytes.resize(32)
	var independent: Dictionary = preload("res://scripts/rule/seed_derivation.gd").derive(bytes,"npc-perception")
	var vector: Array = []
	for index in 6: vector.append("%08x" % independent.source.raw().value)
	check("sensing independent purpose vector",["6c882f59","e99271e4","6310963d","a8c6d68c","40cbc7e4","85e8b5b8"],vector)
	core.randomness._material_provider = fixed_material
	provider = create_capabilities()
	var unbound := preload("res://scripts/npc/sensing.gd").new(core)
	check("sensing omitted provider remains unavailable",true,unbound.bind("controlled-omission",[]).ok and unbound.projection("controlled-omission","missing").get("kind") == "perception_provider_unavailable")
	check("sensing duplicate providers reject",false,unbound.bind("controlled-duplicate",[{"npc_perception":true},{"npc_perception":true}]).ok)
	check("sensing missing required methods reject",false,unbound.bind("controlled-methods",[{"npc_perception":true,"owner":"NPC","lifetime":"session","ready":true,"provider":self}]).ok)
	_entry = provider
	provider.hold_readiness = true
	core.provider = provider
	core.startup_route_changed("main_menu")
	check("sensing entry awaits CHAR","pending",core.request({"id":"sensing-session","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	var original: Dictionary = core.ticket()
	var capture: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured("player")
	capture.skills.erase("added-skill")
	check("sensing real CHAR player",true,core.actors.fresh(scope,original,capture,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[]).ok)
	var actor_service: Dictionary = core.actors.service_binding(scope)
	actor_service.player_actor = "player"
	provider.services = [actor_service,core.items.service_binding(),{"role":"sensing-course","owner":"NPC","provider":provider,"lifetime":"session","ready":true,"required":true,"npc_perception":true,"enemy_contexts":{"authored":["valid","alternative","class","watch","custom"]}}]
	if provider.has_method("movement_context"): provider.services[-1].npc_movement = true
	configure_services()
	check("sensing baseline admitted",true,core.complete_baseline(original,{"ok":true,"services":provider.services}))
	loc = shell_owner.dungeon_assembly
	var geometry_request := request(loc,"packs/npc.course#course")
	geometry_request.area = {"kind":"exterior"}
	geometry_request.core_ticket = original
	var assembled: Dictionary = await assemble(loc,geometry_request)
	check("sensing real LOC ready",true,assembled.get("ok",false))
	if not assembled.get("ok",false): evidence.assembly = assembled; return result(fixture)
	layout_ticket = assembled.ticket
	check("sensing LOC activation commits",true,loc.activate(layout_ticket).get("activated",false))
	# A controlled marker supplies the entry anchor; production MOVE validates and
	# commits the real player capsule against the ready LOC physics space.
	var marker := Marker.new()
	marker.locations = loc
	shell.add_child(marker)
	var door := {"position":Vector3(5,0,-4),"normal":Vector3.FORWARD,"points":[Vector3(3,0,-4),Vector3(7,3,-4)]}
	var body: Node3D = shell_owner.placement
	marker.candidate = {"route_intent_bound":true,"ticket":layout_ticket,"route":"sensing-entry","handoff_id":"sensing-player-entry","activation_session":scope,"frame":"dungeon-geometry-metres-v1","position":Vector3(5,0,-10),"forward":Vector3.BACK,"pose_kind":"controlled-sole","desired_context":{"doorway_side":"interior","space":"sensing-course"},"entrance":door,"exit":door,"return":{},"marker":{},"placement_policy":body.baseline_policy()}
	body.assembly = marker
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	var physical: Dictionary = preload("res://tests/placement_cases.gd").new().physical()
	var validated: Dictionary = body.validate(marker.candidate,physical)
	check("sensing player placement validates","exact",validated.get("kind"))
	var placed: Dictionary = body.commit(marker.candidate,validated,func(v: Dictionary): return {"ok":true,"handoff_id":v.handoff_id})
	check("sensing player capsule commits",true,placed.get("placement_committed",false))
	player_body = body._actor
	check("sensing real owners become ready",true,core.complete_readiness(core.ticket(),{"ok":true,"services":provider.services}) and core.snapshot().ready)
	body.assembly = loc
	marker.free()
	if not core.snapshot().ready or player_body == null: return result(fixture)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("sensing empty roster alert needs no profile",true,sensing.alert(scope,"course-dungeon").ok and not sensing.alert(scope,"course-dungeon").active)
	check("sensing random purpose not granted to capabilities",false,core.randomness.source(scope,provider,"npc-perception").ok)
	var first: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"sense-one","context":"authored","slot":"valid","archetype":"course-monster","layout_ticket":layout_ticket})
	var second: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"sense-two","context":"authored","slot":"class","archetype":"course-class","layout_ticket":layout_ticket})
	check("sensing registered observers",true,first.ok and second.ok)
	if not first.ok or not second.ok: evidence.construction = [first,second]; return result(fixture)
	observer = first.actor; other = second.actor
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	core.gates.release(frame_hold,"sensing-fixture")
	var unsettled: Dictionary = core.calendar_interval(shell_owner,62500000)
	var before_unsettled := count_draws()
	check("sensing uncommitted clock interval rejects","clock_interval_unsettled",sensing.advance(unsettled).get("kind"))
	check("sensing uncommitted interval consumes nothing",[0,before_unsettled],[sensing._elapsed,count_draws()])
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("sensing initial step settles",true,step().ok)
	check("sensing infighting default off",false,sensing.infighting)
	check("sensing targets actual player","player",view().target)
	check("sensing exact accepted sight","sight",view().track.observation.sense)
	check("sensing replacement profile reaches observation",true,sensing._profiles[observer] == policy.value and view().track.observation.sense == "sight")
	check("sensing sight supplies exact position","exact",view().destination.precision)
	check("sensing intent never grants hit",false,view().attack_authorized)
	check("sensing contributor scoped",[true,false],[sensing.alert(scope,"course-dungeon").active,sensing.alert(scope,"other-dungeon").active])
	remember("accepted sight")
	await geometry_checks(shell)
	await cadence_checks(shell)
	await eligibility_checks(shell)
	await memory_checks(shell)
	await settings_checks(shell)
	if DisplayServer.get_name() != "headless": await render_sensing(shell)
	var random_before: Dictionary = core.randomness.snapshot()
	started = Time.get_ticks_usec()
	for index in 1000: sensing.projection(scope,observer)
	evidence.sensing_point_queries = {"count":1000,"usec":Time.get_ticks_usec()-started}
	check("sensing query purity",random_before,core.randomness.snapshot())
	evidence.trace = sensory_trace
	evidence.publication_timings = registry.timings.duplicate(true)
	var old_packet: Dictionary = core._calendar_current.duplicate(true)
	var replacement := request(loc,"packs/npc.course#course")
	replacement.area = {"kind":"exterior"}
	var replaced: Dictionary = await assemble(loc,replacement)
	check("sensing geometry replacement commits",true,replaced.get("ok",false))
	check("sensing old geometry actors retire",false,sensing.projection(scope,observer).ok)
	check("sensing geometry retirement clears tracks",true,sensing._tracks.is_empty())
	check("sensing scoped alert survives residency",true,sensing.alert(scope,"course-dungeon").active)
	core.gates.release(frame_hold,"sensing-fixture")
	check("sensing old geometry interval rejects",false,sensing.advance(old_packet).ok)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("sensing empty roster interval settles without stock",true,core.enemies.sensory_roster(scope).is_empty() and step().ok)
	core.gates.release(frame_hold,"sensing-fixture")
	core.request({"id":"retire-sensing","mode":"return","origin":scope})
	core.confirm(core.ticket(),true)
	check("sensing old scope retires",false,sensing.projection(scope,observer).ok)
	check("sensing retention clears",true,sensing._tracks.is_empty() and sensing._alerts.is_empty() and sensing._practice_cursor == 0 and sensing._practice_pending.is_empty())
	return result(fixture)

func blocker(position: Vector3, dimensions: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	loc._live.add_child(body)
	body.global_position = position
	return body

func geometry_checks(shell: Control) -> void:
	var original: Vector3 = player_body.position
	var last_visual: Dictionary = view().track.visual.duplicate(true)
	var wall := blocker(Vector3(12,1.5,-7.5),Vector3(32,3,0.3))
	await mutation(func(): pass)
	check("sensing wall interval settles",true,step().ok)
	check("sensing wall blocks fresh sight",last_visual,view().track.visual)
	check("sensing wall blocks hearing",last_visual,view().track.observation)
	remember("solid wall rejects sight and hearing")
	check("sensing LOC ordinary door classification",true,loc.register_acoustic_door(layout_ticket,wall))
	check("sensing door hearing settles",true,step().ok)
	check("sensing hearing is approximate","area",view().track.observation.precision)
	check("sensing hearing through ordinary door","hearing",view().track.observation.sense)
	check("sensing hearing preserves exact history",last_visual,view().track.visual)
	var area: Dictionary = view().track.observation
	check("sensing hearing area contains source",true,area.centre.distance_to(player_body.position) <= area.radius)
	check("sensing area contains no exact position",false,area.has("position"))
	var third: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"sense-third","context":"authored","slot":"watch","archetype":"course-watch","layout_ticket":layout_ticket})
	check("sensing fresh observer registered",true,third.ok)
	if third.ok:
		await mutation(func(): face(third.actor,Vector3(5,0,-10)-Vector3(23,0,-5)))
		step()
		var fresh: Dictionary = sensing.projection(scope,third.actor)
		check("sensing hearing cannot acquire",true,fresh.track.observation.is_empty() and not fresh.track.prior)
		provider.contexts[third.actor+":player"] = {"noise":true}
		step()
		check("sensing explicit mod noise acquires","hearing",sensing.projection(scope,third.actor).track.observation.get("sense"))
		core.enemies.cancel(provider,scope,"sense-third")
		provider.contexts.erase(third.actor+":player")
	var presence_actor: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"sense-presence","context":"authored","slot":"custom","archetype":"course-custom","layout_ticket":layout_ticket})
	check("sensing explicit alternate observer registers",true,presence_actor.ok)
	if presence_actor.ok:
		provider.contexts[presence_actor.actor+":player"] = {"alternate":"presence","chameleon":true}
		await mutation(func(): pass)
		step()
		var projection: Dictionary = sensing.projection(scope,presence_actor.actor)
		check("sensing explicit presence accepted","presence",projection.track.observation.get("precision"))
		check("sensing modded illusion chance uses published policy",100,projection.track.illusion.get("roll",{}).get("chance"))
		check("sensing presence has no destination",true,projection.destination.is_empty() and not projection.track.observation.has("position") and not projection.track.observation.has("centre"))
		core.enemies.cancel(provider,scope,"sense-presence")
		provider.contexts.erase(presence_actor.actor+":player")
	remember("door hearing area preserves last sight")
	wall.free()
	await mutation(func(): pass)
	step()
	face(observer,Vector3.RIGHT)
	check("sensing exact cone boundary excludes",false,sensing._geometry(observer,"player").visible)
	face(observer,Vector3.FORWARD)
	await move_target(Vector3(5,original.y,-25))
	check("sensing strict sight range excludes",false,sensing._geometry(observer,"player").visible)
	await move_target(original)
	face(observer,Vector3.FORWARD)
	var raw: Dictionary = sensing._geometry(observer,"player")
	check("sensing open raw visibility",true,raw.visible)
	provider.contexts[observer+":player"] = {"invisibility":true}
	step()
	check("sensing raw visibility differs from detection",true,sensing._geometry(observer,"player").visible and view().track.reason == "concealed-or-no-clue")
	provider.contexts[observer+":player"] = {"invisibility":true,"counter":true}
	step()
	check("sensing current counter permits sight","sight",view().track.observation.sense)
	wall = blocker(Vector3(12,1.5,-7.5),Vector3(32,3,0.3))
	await mutation(func(): pass)
	var visual: Dictionary = view().track.visual.duplicate(true)
	step()
	check("sensing counter cannot bypass wall",visual,view().track.visual)
	wall.free()
	await mutation(func(): pass)
	provider.contexts.clear()
	var excluded: Array[RID] = []
	check("sensing stale geometry path rejects",false,loc.sensory_path({},Vector3.ZERO,Vector3.ONE,excluded,false).ok)
	var before: Dictionary = core.randomness.snapshot()
	provider.missing = true
	check("sensing missing required provider unavailable","provider_unavailable",step().get("kind"))
	check("sensing missing provider cannot draw",before,core.randomness.snapshot())
	provider.missing = false
	step()

func cadence_checks(_shell: Control) -> void:
	var unrelated_before: Dictionary = core.randomness.snapshot().sources
	var original_player: Vector3 = player_body.position
	var original_other: Vector3 = core.enemies.placement._bodies[other].node.position
	await move_target(Vector3(5,original_player.y,-30.4))
	await mutation(func(): core.enemies.placement._bodies[other].node.position = Vector3(6,original_other.y,-5))
	# Behind the observer but unobstructed: explicit fallback clue, no sight/hearing.
	face(observer,Vector3.BACK)
	face(other,Vector3.BACK)
	provider.contexts[observer+":player"] = {"chameleon":true,"invisibility":true}
	provider.contexts[other+":player"] = {"chameleon":true,"invisibility":true}
	var before := count_draws()
	step()
	check("sensing invisibility categorical no draws",before,count_draws())
	provider.contexts[observer+":player"] = {"chameleon":true}
	provider.contexts[other+":player"] = {"chameleon":true}
	# An odd minute skips slow-player rolls; current time comes from real TIME.
	core.gates.release(frame_hold,"sensing-fixture")
	var now: int = core.calendar.query().timestamp
	@warning_ignore("integer_division")
	var minute: int = now/60000
	var advance_ms: int = (minute+1)*60000-now if minute%2 == 0 else 0
	if advance_ms > 0:
		# Ordinary eligible time at the current calendar rate, rather than forging TIME.
		var packet: Dictionary = core.calendar_interval(shell_owner,int(ceil(float(advance_ms)*1000000.0/12.0)))
		core.calendar.ordinary(shell_owner,packet)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	step()
	var t: Dictionary = sensing.history(scope,observer,"player").track
	check("sensing odd minute skips slow roll",false,t.stealth.has("minute"))
	check("sensing unusable odd fallback draws no illusion",before,count_draws())
	var illusion_before := count_draws()
	# Multiple intervals within the same illusion window reuse its one pair draw.
	step(1)
	check("sensing retained illusion window reuses",illusion_before,count_draws())
	step(625000000)
	check("sensing missed windows no catchup storm",true,count_draws()-illusion_before <= 2)
	var paused: Dictionary = core.randomness.snapshot()
	var elapsed: int = sensing._elapsed
	check("sensing paused interval rejects",false,sensing.advance(core._calendar_current).ok)
	check("sensing pause preserves elapsed and draws",[elapsed,paused],[sensing._elapsed,core.randomness.snapshot()])
	# Reach the next even game minute and force genuine fallback opportunities.
	provider.contexts.clear()
	provider.contexts[observer+":player"] = {"shadow":true,"chameleon":true}
	provider.contexts[other+":player"] = {"shadow":true,"chameleon":true}
	core.gates.release(frame_hold,"sensing-fixture")
	now = core.calendar.query().timestamp
	@warning_ignore("integer_division")
	minute = now/60000
	advance_ms = (minute+1)*60000-now if minute%2 != 0 else 0
	if advance_ms > 0:
		var packet: Dictionary = core.calendar_interval(shell_owner,int(ceil(float(advance_ms)*1000000.0/12.0)))
		core.calendar.ordinary(shell_owner,packet)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	var practice_before: int = core.actors.activity_projection(scope,"player").practice.stealth
	var even_before := count_draws()
	sensing.faults.practice_ack = true
	var outcome := step()
	check("sensing practice acknowledgement retained","practice_ack_pending",outcome.get("kind"))
	var rolled := count_draws()
	check("sensing eligible window exact pair draw count",4,rolled-even_before)
	var practice_after: int = core.actors.activity_projection(scope,"player").practice.stealth
	check("sensing cross observer practice once",practice_before+1,practice_after)
	core.gates.release(frame_hold,"sensing-fixture")
	sensing.faults.clear()
	check("sensing same packet recovers acknowledgement",true,sensing.advance(core._calendar_current.duplicate(true)).ok)
	check("sensing acknowledgement retry no reroll",rolled,count_draws())
	check("sensing acknowledgement retry no practice",practice_after,core.actors.activity_projection(scope,"player").practice.stealth)
	check("sensing duplicate settled packet stable",true,sensing.advance(core._calendar_current.duplicate(true)).ok)
	var changed_packet: Dictionary = core._calendar_current.duplicate(true)
	changed_packet.elapsed_ns += 1
	check("sensing changed interval identity rejects",false,sensing.advance(changed_packet).ok)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	step(1)
	check("sensing usable same window reuses assigned rolls",rolled,count_draws())
	step(625000000)
	check("sensing usable missed windows draw once per pair",rolled+2,count_draws())
	var retained: Dictionary = sensing.history(scope,observer,"player").track.stealth
	step()
	check("sensing minute roll retained",retained,sensing.history(scope,observer,"player").track.stealth)
	var family: String = sensing.history(scope,observer,"player").track.illusion.family
	check("sensing family precedence","chameleon",family)
	provider.contexts[observer+":player"] = {"speed_fraction":0.75,"chameleon":true}
	provider.contexts[other+":player"] = {"invisibility":true}
	# A new even minute makes this a bypass test rather than a same-minute cache test.
	core.gates.release(frame_hold,"sensing-fixture")
	now = core.calendar.query().timestamp
	@warning_ignore("integer_division")
	minute = now/60000
	var next_even: int = minute+(2 if minute%2 == 0 else 1)
	var fast_packet: Dictionary = core.calendar_interval(shell_owner,int(ceil(float(next_even*60000-now)*1000000.0/12.0)))
	core.calendar.ordinary(shell_owner,fast_packet)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	var bypass_practice: int = core.actors.activity_projection(scope,"player").practice.stealth
	step()
	check("sensing prior fast bypass does not reroll stealth",[retained,bypass_practice],[sensing.history(scope,observer,"player").track.stealth,core.actors.activity_projection(scope,"player").practice.stealth])
	var wall := blocker(Vector3(12,1.5,-7.5),Vector3(32,3,0.3))
	await mutation(func(): pass)
	var observation: Dictionary = sensing.history(scope,observer,"player").track.observation.duplicate(true)
	step()
	check("sensing cover blocks prior fast tracking",observation,sensing.history(scope,observer,"player").track.observation)
	wall.free()
	await mutation(func(): pass)
	provider.contexts.clear()
	face(observer,Vector3.FORWARD); face(other,Vector3.FORWARD)
	await move_target(original_player)
	await mutation(func(): core.enemies.placement._bodies[other].node.position = original_other)
	step()
	var unrelated_after: Dictionary = core.randomness.snapshot().sources
	check("sensing keeps other random streams unchanged",[unrelated_before.combat,unrelated_before.progression,unrelated_before.loot,unrelated_before.quest,unrelated_before["npc-generation"]],[unrelated_after.combat,unrelated_after.progression,unrelated_after.loot,unrelated_after.quest,unrelated_after["npc-generation"]])

func eligibility_checks(_shell: Control) -> void:
	check("sensing off forbids unrelated enemy",false,sensing._eligible(observer,other))
	check("sensing self excluded",false,sensing._eligible(observer,observer))
	check("sensing stale actor excluded",false,sensing._eligible(observer,"missing-actor"))
	check("sensing setting enables infighting",true,sensing.apply_settings({"npc/infighting":true}))
	check("sensing different team permitted",true,sensing._eligible(observer,other))
	var score: Dictionary = sensing.candidate_score(scope,observer,"player")
	check("sensing baseline score formula",maxf(0,30.0-score.distance)+10.0*int(score.raw_visible),score.score)
	provider.relations[observer+":"+other] = {"suppressed_target":true}
	check("sensing target suppression applies",false,sensing._eligible(observer,other))
	provider.relations[observer+":"+other] = {"suppressed_observer":true}
	check("sensing observer suppression applies",false,sensing._eligible(observer,other))
	provider.relations[observer+":"+other] = {"quest_allowed":false}
	check("sensing quest restriction applies",false,sensing._eligible(observer,other))
	provider.relations[observer+":"+other] = {"protection":true}
	check("sensing protected actor excluded",false,sensing._eligible(observer,other))
	check("sensing protection leaves other relationship",true,sensing._eligible(observer,"player"))
	sensing.apply_settings({"npc/infighting":false})
	provider.relations[observer+":"+other] = {"ally":true}
	check("sensing ally exception while off",true,sensing._eligible(observer,other))
	provider.relations.clear()
	var clue := {"session":scope,"sense":"settled-impact","precision":"area","centre":Vector3(9,1,-6),"radius":3.0,"simulation_ns":sensing._elapsed,"game_minute":int(core.calendar.query().timestamp/60000)}
	provider.outcomes["hit-one"] = {"ok":true,"session":scope,"id":"hit-one","settled":true,"victim":observer,"attacker":other,"clue":clue,"provenance":"controlled attributed settled hostile contact; not real COMBAT"}
	core.gates.release(frame_hold,"sensing-fixture")
	var retaliation: Dictionary = sensing.hostile_outcome(provider,"hit-one")
	check("sensing local retaliation accepted",true,retaliation.ok)
	check("sensing hidden attacker clue remains area","area",view().destination.precision)
	check("sensing hidden retaliation no live position",false,view().destination.has("position"))
	remember("local retaliation retains impact area")
	check("sensing retaliation duplicate exact",retaliation,sensing.hostile_outcome(provider,"hit-one"))
	check("sensing unbound outcome rejects",false,sensing.hostile_outcome(self,"hit-one").ok)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	check("sensing retaliation changes no team",["course-neutral","course-enemies"],[core.enemies.sensory_actor(scope,observer).team,core.enemies.sensory_actor(scope,other).team])
	check("sensing local response no reciprocal escalation",false,sensing._retaliation.get(other,{}).has(observer))
	provider.relations[observer+":"+other] = {"protection":true}
	check("sensing relationship change notification",true,sensing.relationships_changed(provider,scope,1).ok)
	check("sensing relationship change invalidates immediately",true,view().target != other)
	check("sensing relationship notification retry",true,sensing.relationships_changed(provider,scope,1).ok)
	check("sensing stale relationship notification rejects",false,sensing.relationships_changed(provider,scope,0).ok)
	step()
	check("sensing relationship reevaluation drops protected target",true,view().target != other)
	provider.relations.clear()
	await scoring_checks()
	provider.relations[observer+":player"] = {"hostile":false}
	sensing.relationships_changed(provider,scope,2)
	core.gates.release(frame_hold,"sensing-fixture")
	sensing.remove_contributor(provider,scope,"course-dungeon",observer)
	provider.outcomes["local-player-contact"] = {"ok":true,"session":scope,"id":"local-player-contact","settled":true,"victim":observer,"attacker":"player","clue":{},"provenance":"controlled attributed settled player contact; not real COMBAT"}
	check("sensing player retaliation establishes local hostility",true,sensing.hostile_outcome(provider,"local-player-contact").ok)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	step()
	check("sensing local hostile sight contributes alert",true,observer in sensing.alert(scope,"course-dungeon").contributors)
	provider.relations.clear()

func scoring_checks() -> void:
	var extra: Dictionary = core.enemies.request(provider,{"session":scope,"operation":"sense-score","context":"authored","slot":"custom","archetype":"course-custom","layout_ticket":layout_ticket})
	check("sensing scoring actor registered",true,extra.ok)
	if not extra.ok: return
	var extra_actor: String = extra.actor
	var original: Vector3 = core.enemies.placement._bodies[other].node.position
	var y: float = core.enemies.placement._bodies[observer].node.position.y
	await mutation(func():
		core.enemies.placement._bodies[other].node.position = Vector3(4,y,-10)
		core.enemies.placement._bodies[extra_actor].node.position = Vector3(6,y,-10))
	provider.relations[observer+":player"] = {"quest_allowed":false}
	sensing.apply_settings({"npc/infighting":true})
	check("sensing untargeted enemy bonus",5.0,sensing.candidate_score(scope,observer,extra_actor).score-sensing.candidate_score(scope,observer,other).score)
	step()
	step()
	var scores := [sensing.candidate_score(scope,observer,other),sensing.candidate_score(scope,observer,extra_actor)]
	check("sensing equal geometric score",scores[0].score,scores[1].score)
	provider.relations[observer+":"+other] = {"quest_allowed":false}
	provider.relations[observer+":"+extra_actor] = {"quest_allowed":false}
	step()
	check("sensing no eligible candidate clears target","",view().target)
	provider.relations.erase(observer+":"+other)
	provider.relations.erase(observer+":"+extra_actor)
	step()
	var stable: Array = [other,extra_actor]
	stable.sort()
	check("sensing unassigned tie uses stable identity",stable[0],view().target)
	var incumbent: String = view().target
	step()
	check("sensing exact tie retains current",incumbent,view().target)
	# Raise the other candidate's priority with a real controlled physical pose.
	var challenger: String = extra_actor if incumbent == other else other
	await mutation(func(): core.enemies.placement._bodies[challenger].node.position = Vector3(5,y,-7))
	step()
	check("sensing higher score switches target",challenger,view().target)
	remember("higher score switches target")
	sensing.apply_settings({"npc/infighting":false})
	# The earlier settled local retaliation is still eligible; the unrelated actor is not.
	check("sensing off drops unrelated acquisition",true,view().target != extra_actor)
	core.enemies.cancel(provider,scope,"sense-score")
	check("sensing confirmed removal clears only its contribution",true,extra_actor not in sensing.alert(scope,"course-dungeon").contributors and other in sensing.alert(scope,"course-dungeon").contributors)
	await mutation(func(): core.enemies.placement._bodies[other].node.position = original)
	provider.relations.clear()

func memory_checks(_shell: Control) -> void:
	# Make only the player eligible so visual history has an unambiguous source.
	provider.relations[observer+":"+other] = {"quest_allowed":false}
	step()
	check("sensing player reacquired","player",view().target)
	var original: Vector3 = player_body.position
	await move_target(original+Vector3(0.1,0,0))
	step(100000000)
	sensing.apply_settings({"npc/enhanced_combat_ai":true})
	var wall := blocker(Vector3(12,1.5,-7.5),Vector3(32,3,0.3))
	await mutation(func(): pass)
	step(100000000)
	var prediction: Dictionary = view().destination
	check("sensing bounded prediction after sight loss","prediction",prediction.get("sense"))
	var samples: Dictionary = view().track.visual.duplicate(true)
	await move_target(original+Vector3(9,0,-4))
	step(100000000)
	check("sensing hidden movement adds no visual sample",samples,view().track.visual)
	check("sensing prediction bounded distance",true,view().destination.position.distance_to(samples.position) <= 4.001)
	loc.register_acoustic_door(layout_ticket,wall)
	step(1)
	check("sensing newer hearing precedes visual prediction","area",view().destination.get("precision"))
	wall.free()
	wall = blocker(Vector3(12,1.5,-7.5),Vector3(32,3,0.3))
	await mutation(func(): pass)
	step(1000000001)
	check("sensing prediction expires to retained clue",true,view().destination.get("sense") != "prediction")
	step(int(view().track.remaining))
	check("sensing active pursuit expires",true,view().destination.is_empty())
	check("sensing prior survives pursuit expiry",true,view().track.prior)
	remember("pursuit expired; lifetime encounter retained")
	var contributors: Array = sensing.alert(scope,"course-dungeon").contributors
	check("sensing independent alert contributors",true,observer in contributors and other in contributors)
	core.gates.release(frame_hold,"sensing-fixture")
	check("sensing removal one contributor",true,sensing.remove_contributor(provider,scope,"course-dungeon",observer).ok)
	check("sensing other alert contribution survives",[true,[other]],[sensing.alert(scope,"course-dungeon").active,sensing.alert(scope,"course-dungeon").contributors])
	check("sensing other dungeon isolated",false,sensing.alert(scope,"another-dungeon").active)
	var refreshed: int = sensing._alerts["course-dungeon"][other].minute
	var now: int = core.calendar.query().timestamp
	var boundary_ms: int = (refreshed+480)*60000
	var packet: Dictionary = core.calendar_interval(shell_owner,int(ceil(float(boundary_ms-now)*1000000.0/12.0)))
	check("sensing alert real clock advances",true,core.calendar.ordinary(shell_owner,packet).ok)
	check("sensing alert strict 480 boundary retained",true,sensing.alert(scope,"course-dungeon").active)
	packet = core.calendar_interval(shell_owner,5000000000)
	core.calendar.ordinary(shell_owner,packet)
	check("sensing alert expires after 480 minutes",false,sensing.alert(scope,"course-dungeon").active)
	frame_hold = core.gates.acquire("sensing-fixture","",["simulation"])
	wall.free()
	await mutation(func(): pass)
	await move_target(original)
	provider.relations.clear()
	sensing.apply_settings({"npc/enhanced_combat_ai":false})
	step()

func settings_checks(shell: Control) -> void:
	var settings: RefCounted = shell.controller.settings
	shell.show_npc_settings()
	check("sensing stock preference control present",true,shell.panel.find_child("infighting",true,false) != null)
	# Invoke the actual stock signal handler, including live owner application.
	var toggle: CheckBox = shell.panel.find_child("infighting",true,false)
	if toggle != null: toggle.button_pressed = true
	check("sensing stock handler applies infighting",true,sensing.infighting and settings.effective["npc/infighting"])
	sensing.faults.settings_reject = true
	if toggle != null: toggle.button_pressed = false
	check("sensing rejected preference keeps effective",true,sensing.infighting and settings.effective["npc/infighting"])
	sensing.faults.clear()
	if toggle != null: toggle.button_pressed = false
	check("sensing stock handler disables infighting",false,sensing.infighting or settings.effective["npc/infighting"])
	check("sensing invalid preference rejected",false,sensing.apply_settings({"npc/infighting":"yes"}))
	settings.adapter.faults.settings_stage = true
	var failed: Dictionary = shell.apply_npc_setting("npc/infighting",true)
	check("sensing failed save is reported",false,failed.ok)
	check("sensing failed save retains live application",true,sensing.infighting and settings.effective["npc/infighting"])
	settings.adapter.faults.clear()
	check("sensing save retry succeeds",true,settings.save_accepted().ok)
	var reload := preload("res://scripts/startup/settings_owner.gd").new(settings.adapter,settings.path.get_base_dir())
	reload.declare("npc/infighting",false,TYPE_BOOL,"live")
	reload.declare("npc/enhanced_combat_ai",false,TYPE_BOOL,"live")
	check("sensing persisted preference reload",true,reload.initialize().ok and reload.effective["npc/infighting"])

func render_sensing(shell: Control) -> void:
	var hud_hold: int = core.gates.acquire("sensing-render-review",scope,["hud"])
	var hidden: Array[CanvasItem] = []
	for child in shell.get_children():
		if child is CanvasItem and child.visible: hidden.append(child); child.hide()
	var camera := Camera3D.new()
	core.enemies.placement.add_child(camera)
	camera.position = Vector3(14,16,12)
	camera.look_at(Vector3(-4,0,-9))
	camera.current = true
	for mesh in loc.find_children("*","MeshInstance3D",true,false):
		var ground := StandardMaterial3D.new()
		ground.albedo_color = Color(0.18,0.23,0.27)
		ground.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = ground
	for node in [core.enemies.placement._bodies[observer].node,core.enemies.placement._bodies[other].node,player_body]:
		var mesh := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.3; capsule.height = 1.8
		mesh.mesh = capsule
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.SKY_BLUE if node == player_body else Color.SEA_GREEN
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override = material
		node.add_child(mesh)
	var panel := PanelContainer.new()
	panel.position = Vector2(20,20)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.025,0.035,0.05,0.94)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: background.set_content_margin(side,12)
	panel.add_theme_stylebox_override("panel",background)
	var label := Label.new()
	label.text = "IMP-020 · Sensing and target intent\nReal CHAR / MOVE / LOC / TIME / RULE; controlled concealment / relationships\nGreen: NPC capsules · blue: player\n"
	for item in sensory_trace: label.text += "\n%s\nTarget %s · %s/%s · %s\nPrior %s · pursuit %.2f s · %s\n" % [item.label,item.target,item.sense,item.precision,item.position,str(item.prior),float(item.remaining_ns)/1e9,item.reason]
	label.text += "\nNo movement, hit, casting, native SAVE or rest authority."
	label.add_theme_font_size_override("font_size",15)
	panel.add_child(label)
	shell.add_child(panel)
	for index in 3: await shell.get_tree().process_frame
	RenderingServer.force_draw(false)
	var capture := shell.get_viewport().get_texture().get_image()
	check("sensing rendered diagnostic available",false,capture.is_empty())
	check("sensing rendered diagnostic saved",OK,capture.save_png(sandbox.path_join("sensing-course.png")))
	panel.free()
	camera.free()
	core.gates.release(hud_hold,"sensing-render-review")
	for child in hidden:
		if is_instance_valid(child): child.show()
func result(fixture: Dictionary) -> Dictionary:
	if provider != null: provider.services.clear()
	return {"ok":checks.all(func(c: Dictionary): return c.expected == c.actual),"checks":checks,"count":checks.size(),"fixture":"npc-sensing-v1","engine":Engine.get_version_info(),"display":DisplayServer.get_name(),"inputs":fixture.get("inputs",{}),"observations":evidence}

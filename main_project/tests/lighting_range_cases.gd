extends RefCounted
## Marker-only test arrival in the real throne gallery. AV-only view samples
## under a simulation hold leave the physical actor and geometry untouched.
const Stats = preload("res://scripts/performance/collector.gd")
const Sampler = preload("res://tests/held_view_sampler.gd")
const Held = preload("res://tests/lighting_view_cases.gd")
const Rig = preload("res://scripts/av/dungeon_lighting.gd")
const LightData = preload("res://scripts/data/dungeon_lighting.gd")
const TARGET := "placement-00001/record-00202"
const OWNER := "DEV-gallery-lighting"
const NEAR := "placement-00001/record-00305"
const GALLERY := Vector3(40,27.20334,-36)
const TORCH := Vector3(42.575,27.25,-2.125)

static func install(t: RefCounted, mods: RefCounted) -> void:
	t.core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
		var material := PackedByteArray()
		material.resize(32)
		material[0] = 12
		return preload("res://scripts/rule/seed_derivation.gd").validate_material(material)
	preload("res://tests/ph_border_slopes.gd").install_markers(t,mods,{"gallery":[Vector3(40,25.675,-32),Vector3.BACK]})
	t.check("isolated gallery arrival profile",true,mods.save_profile().ok)

static func _aim(t: RefCounted, rig: Rig, eye: Vector3, at: Vector3) -> void:
	var d := (at-eye).normalized()
	t.shell.view.place_origin(eye)
	var facing := {"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))}
	t.check("commit facing "+str(eye),true,t.shell.view.place_facing(rig.scope,facing))

static func _difference(before: Image, after: Image) -> Dictionary:
	var brighter := 0
	var darker := 0
	var peak := 0.0
	for y in range(2,after.get_height(),4):
		for x in range(2,after.get_width(),4):
			var delta := after.get_pixel(x,y).get_luminance()-before.get_pixel(x,y).get_luminance()
			brighter += int(delta > 0.04)
			darker += int(delta < -0.04)
			peak = maxf(peak,delta)
	return {"brighter":brighter,"darker":darker,"peak":peak}

static func _compare(t: RefCounted, rig: Rig, prior: Rig, label: String) -> void:
	var view: RefCounted = t.shell.view
	var composition: Node = t.host.controller.providers.view_composition
	var pose: Transform3D = view.camera.global_transform
	var report := {"eye":str(view.committed_eye),"degrees":str(view.facing),"old":prior._active.keys(),
		"stock":rig._active.keys(),"eligible":rig._nearby.size()}
	t.observations[label] = report
	if DisplayServer.get_name() == "headless": return
	var images := {}
	# Reverse the timed pair to expose order and warmup effects.
	var modes := ["old","stock","stock","old"] if label == "gallery" else ["old","stock"]
	for mode: String in modes:
		rig.visible = mode == "stock"
		prior.visible = mode == "old"
		await t.frames(5)
		var active := Held._visible(t,rig if rig.visible else prior)
		t.check(label+" no other lights or shadows "+mode,true,active.other.is_empty() and active.shadows.is_empty() and active.active.size() == report[mode].size())
		if label == "gallery":
			var block := await Sampler.measure(composition.world)
			report[mode+("_repeat" if images.has(mode) else "_timing")] = block
			t.check("warmed world, completed draws and no shadows "+mode,true,block.ok and block.shadow_calls.total == 0 and block.warmup_shadow_calls.max() == 0)
		if not images.has(mode): images[mode] = await t._capture(label+"-"+mode)
		t.check(label+" same camera "+mode,true,view.camera.global_transform == pose)
		if not t.result().ok: return
	prior.hide()
	rig.show()
	report.change = _difference(images.old,images.stock)
	t.check(label+" visible lift on the same surfaces",true,report.change.brighter > 40)
	if label == "gallery":
		# Keep the billboard, every other light and the actual camera unchanged.
		var target: OmniLight3D = rig._active[TARGET]
		target.hide()
		await t.frames(4)
		var control: Image = await t._capture("gallery-without-far-light")
		target.show()
		report.isolated = _difference(control,images.stock)
		t.check("masonry lit by the far emitter alone",true,report.isolated.brighter > 20 and report.isolated.peak > 0.12)

static func _turns(t: RefCounted, rig: Rig) -> void:
	var view: RefCounted = t.shell.view
	var start: Vector2 = view.facing
	var original := rig._active.duplicate()
	var forward: Vector3 = rig._forward
	var valid := true
	var changes := []
	var intervals := []
	var callbacks := []
	var previous := 0
	var old := original.keys()
	var rendered := DisplayServer.get_name() != "headless"
	if rendered: await t.frames(12)
	for delta in [1,-1,0,4,8,12,16,20,24,28,32,36,40,44,48,52,56,60,90,135,180,0,-90,0,-4,0]:
		var begin := Time.get_ticks_usec()
		var placed: bool = view.place_facing(rig.scope,{"version":1,"yaw":start.x+delta,"pitch":start.y})
		callbacks.append(Time.get_ticks_usec()-begin)
		valid = valid and placed and view.committed_eye == GALLERY and rig._active.has(NEAR)
		if abs(delta) <= 1:
			valid = valid and rig._active.has(TARGET)
			if changes.size() < 3: valid = valid and rig._active == original and rig._forward == forward
		if delta == 180: valid = valid and not rig._active.has(TARGET)
		var ids := rig._active.keys() if rig._pending.is_empty() else rig._pending.keys()
		changes.append({"angle":delta,"target":ids.has(TARGET),"replacements":ids.filter(func(id): return id not in old).size()})
		old = ids
		if rendered:
			await RenderingServer.frame_post_draw
			var stamp := Time.get_ticks_usec()
			if previous: intervals.append(stamp-previous)
			previous = stamp
	t.check("still turns, small aim, offscreen proximity and reversal",true,valid)
	t.observations.turns = {"trace":changes,"callback_us":Stats.stats(callbacks,"us","elapsed")}
	if rendered: t.observations.turns.draw_us = Stats.stats(intervals,"us","elapsed")
	if not t.result().ok: return
	# The far emitter used to drop in a single frame near this angle. Move
	# through its eviction and return, holding each pose for the short blend.
	var transitions := []
	for angle in [20,36,48,36,20,0]:
		view.place_facing(rig.scope,{"version":1,"yaw":start.x+angle,"pitch":start.y})
		var energies := []
		for frame in 24:
			var light: OmniLight3D = rig._active.get(TARGET)
			energies.append(light.light_energy if light else 0.0)
			valid = valid and rig._active.size() <= rig._pool.size()
			if not rig.is_processing(): break
			await t.host.get_tree().process_frame
		transitions.append({"angle":angle,"energies":energies})
		valid = valid and rig._pending.is_empty() and not rig.is_processing()
	t.observations.blends = transitions
	var out: Array = transitions[2].energies
	t.check("bounded gradual eviction, return and idle release",true,valid and out.front() > 0 and out.back() == 0 and out.any(func(e): return e > 0 and e < out.front()) and transitions.back().energies.back() == out.front())

static func run(t: RefCounted, rig: Rig, ticket: Dictionary) -> void:
	var view: RefCounted = t.shell.view
	var eye: Vector3 = view.committed_eye
	t.observations.start = {"eye":str(eye),"facing":str(view.facing),"selected":rig._active.keys()}
	t.check("checked arrival faces distant torch before motion",true,eye.distance_to(Vector3(40,27.2,-32)) < 0.12 and rig._active.has(TARGET))
	if not t.result().ok: return
	var inputs: Dictionary = t.shell.dungeon_assembly.dungeon_light_sources(ticket)
	var profile: Dictionary = t.host.controller.providers.definitions.query(LightData.DOMAIN,LightData.PATH,LightData.STOCK).record.value
	var legacy: Dictionary = t.References.legacy(profile)
	t.check("previous profile remains valid","",LightData.new().validate_record(LightData.STOCK,legacy))
	if not t.result().ok: return
	var hold: int = t.core.gates.acquire(OWNER,rig.scope,["simulation","input","save"])
	# Only the light pool changes. Keep the active world's environment and camera.
	var prior := Rig.new()
	prior.prepare(legacy,inputs)
	prior.get_child(0).free()
	prior.hide()
	rig.get_parent().add_child(prior)
	prior.bind_view(view)
	await _route(t,rig,prior)
	if t.result().ok:
		var eight := Rig.new()
		eight.prepare(profile.merged({"light_limit":8},true),inputs)
		eight.update_direction(-view.camera.global_basis.z)
		eight.update_anchor(view.committed_eye)
		t.observations.stairs.eight = eight._active.keys()
		t.check("view priority alone at eight still misses far-wall light",false,eight._active.has("placement-00001/record-00221"))
		eight.free()
	prior.free()
	rig.show()
	view.place_origin(eye)
	t.check("release gallery hold",true,t.core.gates.release(hold,OWNER))

static func _route(t: RefCounted, rig: Rig, prior: Rig) -> void:
	var view: RefCounted = t.shell.view
	var target: OmniLight3D = rig._active[TARGET]
	t.check("source, flat and DFU initial radius",true,target.get_meta("fixture") == "placement-00001/record-00106" and is_equal_approx(target.omni_range,6.375))
	var position := target.global_position
	var space: PhysicsDirectSpaceState3D = t.shell.placement._actor.get_world_3d().direct_space_state
	var excluded: Array[RID] = [t.shell.placement._actor.get_rid()]
	var ray := PhysicsRayQueryParameters3D.create(GALLERY,TORCH,1,excluded)
	t.check("checked clear gallery sightline",true,space.intersect_ray(ray).is_empty())
	if not t.result().ok: return
	var route := []
	var retained_light: OmniLight3D
	for z in [-16,-19,-20,-26,-32,-36,-40,-44,-40,-36]:
		var anchor := Vector3(GALLERY.x,GALLERY.y,z)
		_aim(t,rig,anchor,TORCH)
		var distance := anchor.distance_to(position)
		route.append({"eye":str(anchor),"facing":str(view.facing),"distance":distance,"legacy":prior._active.has(TARGET),"stock":rig._active.has(TARGET)})
		t.check("far torch retained along gallery "+str(z),true,rig._active.has(TARGET))
		if z == -19:
			t.check("old light in fade before eviction",true,prior._active.has(TARGET) and distance > 16.25)
			if t.result().ok and DisplayServer.get_name() != "headless":
				retained_light = prior._active[TARGET].duplicate()
		if z == -20:
			t.check("old loss inside fade",true,not prior._active.has(TARGET) and distance < 21.25)
			if retained_light != null:
				# A nearby skeleton can fully cover the measured patch in this
				# old eviction control. Mask actors for these two frames only.
				var actors: Node3D = t.shell.enemy_visuals
				var was_visible := actors.visible
				actors.hide()
				rig.hide()
				prior.show()
				await t.frames(4)
				var lost: Image = await t._capture("evicted")
				prior.add_child(retained_light)
				await t.frames(4)
				var retained: Image = await t._capture("retained")
				retained_light.free()
				actors.visible = was_visible
				prior.hide()
				rig.show()
				t.observations.eviction = _difference(lost,retained)
				t.check("loss visible before outer fade ended",true,t.observations.eviction.brighter > 40)
	t.observations.route = route
	if not t.result().ok: return
	if DisplayServer.get_name() != "headless": t.observations.settings = Held._settings(t.host.controller.providers.view_composition)
	await _compare(t,rig,prior,"gallery")
	if not t.result().ok: return
	await _turns(t,rig)
	if not t.result().ok: return
	_aim(t,rig,Vector3(39,27.20334,-25.6),Vector3(24,20,-25.6))
	t.check("both far walls and nearer pillar lights across floors",true,["00014","00221","00219","00012"].all(func(id): return rig._active.has("placement-00001/record-"+id)))
	if t.result().ok: await _compare(t,rig,prior,"stairs")

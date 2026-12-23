extends Node3D
const AudioSchedule = preload("res://scripts/av/enemy_audio_schedule.gd")
## Presentation only: no collider, gameplay RNG, owner writes or animation callbacks.
signal recovery(actor: String, result: Dictionary)
var core: RefCounted
var resources := preload("res://scripts/av/enemy_visual_resources.gd").new()
var instances := {}
var failures := {}
var enabled := true
var collision_overlay := false
var _scope := ""
var _binding_stamp := {} # Current NPC/CORE binding generation, not pose/AI state.
var _binding_epoch := 0 # Invalidates an in-progress scan after a consumer callback.
var _pose_stamp := {}
var _pose_snapshot := {} # Borrowed internally, read-only; released on invalidation.
var _pose_versions := {} # Matches only the current snapshot, never past poses.
var _pose_revision := -1 # Complete stock snapshot of current, directly owned bodies.
var _generation := 0
var _packet := -1
var _cue_provider: WeakRef
var _controlled_cues := false
var preferences: RefCounted
var playback: Node # Existing AV local-audio owner; no gameplay hearing authority.
var _audio_rng := RandomNumberGenerator.new()
var measure_process := false # Focused fixture diagnostics; no owner/native facts.
var process_costs := {} # Latest presentation callback only; no history.
var modulation_updates := 0 # Latest render's native alpha writes, opt-in only.
func bind(owner: RefCounted, providers: RefCounted) -> void:
	core = owner; resources.definitions = providers.definitions; resources.classic = providers.classic; resources.media = providers.media
	preferences = providers.get("combat_preferences")
	core.physical.attach_visuals(self)
	core.health_effects.applied.connect(_health_applied)
	core.retiring.connect(retire_scope)
	core.corpses.changed.connect(_corpse_changed)
	core.enemies.actor_defeated.connect(_silence_defeated)
	var entropy := Crypto.new().generate_random_bytes(8)
	_audio_rng.seed = int(entropy.decode_u64(0)) if entropy.size() == 8 else 0
func _health_applied(event: Dictionary) -> void:
	# A current, committed MAGIC result drives presentation only. Delivery owns
	# once-only notification; this adds no cue receipt/history or gameplay effect.
	if event.get("session") != _scope or event.get("action") != "damage" or event.get("pool","health") != "health" or int(event.get("actual",0)) <= 0 or not core.health_effects.outcome_current(event) or not instances.has(event.target): return
	if not core.enemies.visual_actor(_scope,event.target).ok: return
	instances[event.target].cue = "death" if event.death else "hurt"
	instances[event.target].cue_ns = 0
func _stop_audio(actor: String) -> void:
	if is_instance_valid(playback):
		for kind in ["move","bark","attack"]: playback.stop_source("creature:"+actor+":"+kind)
func _silence_defeated(fact: Dictionary) -> void:
	if fact.session != _scope: return
	_stop_audio(fact.actor)
	if instances.has(fact.actor): instances[fact.actor].erase("audio")
func _corpse_changed(_fact: Dictionary) -> void:
	_binding_epoch += 1; _binding_stamp.clear()
	_clear_poses()
func retire_scope(scope: String) -> void:
	if scope != _scope: return
	_generation += 1
	for actor: String in instances:
		instances[actor].erase("audio")
		_stop_audio(actor); instances[actor].root.free()
	instances.clear(); failures.clear(); resources.clear(); _scope = ""; _packet = -1; _cue_provider = null
	process_costs.clear()
	modulation_updates = 0
	_binding_epoch += 1; _binding_stamp.clear()
	_clear_poses()
func retry() -> void:
	failures.clear(); _binding_epoch += 1; _binding_stamp.clear()
	_clear_poses()
func bind_cues(provider: Object, controlled := false) -> bool:
	# Only composition may select one explicit provider. Cue packets carry the
	# exact visual token; they cannot mutate CHAR or COMBAT in this consumer.
	if not is_instance_valid(provider) or (_cue_provider != null and _cue_provider.get_ref() != provider): return false
	_cue_provider = weakref(provider); _controlled_cues = controlled; return true
func token(actor: String) -> Dictionary:
	if not instances.has(actor): return {}
	return {"session":_scope,"actor":actor,"content":resources._ticket,"layout_ticket":instances[actor].binding.layout_ticket.duplicate(true),"generation":_generation}
func cue(provider: Object, packet: Dictionary) -> Dictionary:
	if _cue_provider == null or _cue_provider.get_ref() != provider or not preload("res://scripts/data/enemy_archetypes.gd").keys(packet,["token","id","state","provenance"]) or not packet.token is Dictionary or not packet.id is String or packet.id.is_empty() or packet.state not in ["hurt","death"] or not packet.provenance is String or packet.provenance.is_empty(): return {"ok":false,"kind":"invalid_cue"}
	var actor: String = packet.token.get("actor","")
	if packet.token != token(actor) or not core.enemies.visual_actor(_scope,actor).ok: return {"ok":false,"kind":"stale_cue"}
	var instance: Dictionary = instances[actor]
	if instance.cue_ids.has(packet.id): return {"ok":true,"duplicate":true}
	if instance.cue_ids.size() >= 256: return {"ok":false,"kind":"cue_capacity"}
	instance.cue_ids[packet.id] = true
	instance.cue = packet.state; instance.cue_ns = 0
	return {"ok":true,"controlled":_controlled_cues,"omitted":packet.state == "death" and instance.profile.value.death == "omit"}
static func orientation(forward: Vector3, toward_camera: Vector3) -> int:
	var a := Vector3(forward.x,0,forward.z)
	var b := Vector3(toward_camera.x,0,toward_camera.z)
	if a.length_squared() < 0.000001 or b.length_squared() < 0.000001: return 0
	# 0 front, 2 camera on actor's left, 4 rear, 6 actor's right.
	# Half-sector ties go toward the next positive sector, explicitly stable.
	# Unity's +Z-forward reference maps to Godot -Z-forward; reverse the cross
	# sign so an observer on the actor's left selects unmirrored record 2.
	var angle := atan2(a.cross(b).y,a.dot(b))
	var sector := angle/(PI/4.0)
	var half_sector := snappedf(sector,0.5)
	if absf(sector-half_sector) < 0.000001: sector = half_sector
	return posmod(int(floor(sector+0.5)),8)
static func frame_index(direction: Dictionary, state: String, phase: float, attack: Dictionary) -> int:
	var count: int = direction.images.size()
	if state == "attack" and attack.has("image_slot"): return attack.image_slot
	if state in ["attack","cast","bow","winged-attack","winged-cast"]:
		var strike: int = direction.strike
		if attack.elapsed_ns < attack.windup_ns:
			return mini(strike-1,int(float(attack.elapsed_ns)/float(attack.windup_ns)*strike))
		return mini(count-1,strike+int(clampf(float(attack.elapsed_ns-attack.windup_ns)/maxf(1,float(attack.recovery_ns)),0,1)*(count-strike)))
	return mini(count-1,int(clampf(phase,0,0.999999)*count))
## Deduplicated current presentation identities, before combat binding.
func impact_models() -> Array:
	var models := {}
	for instance: Dictionary in instances.values():
		var id: String = instance.binding.get("physical","")
		if not id.is_empty(): models[id] = true
	return models.keys()

## Ask for the assigned spell IDs once, before reveal. Do not bind an
## enemy spellbook, sample an AI choice or start any voice.
func resident_cues(scope: String) -> Dictionary:
	var spells := {}
	var voices := {}
	for actor: String in instances:
		var instance: Dictionary = instances[actor]
		var audio: Dictionary = instance.profile.value.get("audio",{})
		for key in ["move","bark","attack"]:
			if audio.has(key): voices[JSON.stringify(audio[key])] = audio[key]
		var assignment: Dictionary = core.enemies.spell_assignment(scope,actor)
		if assignment.ok:
			for spell: String in assignment.spells: spells[spell] = true
	return {"spells":spells.keys(),"clips":voices.values()}

func synchronize(native_packet: Dictionary = {}, prepared: RefCounted = null) -> void:
	if core == null or (not core.snapshot().ready and not core.fresh_entry_current(core.provider,native_packet) and not core.completion.participant_current(core.provider,native_packet,"presentation")): return
	if prepared != null and not core.fresh_entry_current(core.provider,native_packet) and not (core.crossing_current(native_packet) and core.world.visit.delivering(native_packet,prepared)): return
	var scope: String = core.snapshot().session
	if _scope != scope:
		retire_scope(_scope); _scope = scope; _generation += 1
	var stamped: bool = core.enemies.has_method("visual_stamp")
	var stamp: Dictionary = core.enemies.visual_stamp(scope) if stamped else {}
	if not stamp.is_empty() and stamp == _binding_stamp: return
	_clear_poses()
	_binding_epoch += 1
	var binding_epoch := _binding_epoch
	var batched: bool = core.enemies.has_method("visual_roster")
	var bindings: Dictionary = core.enemies.visual_roster(scope) if batched else {}
	var roster: Array = bindings.keys() if batched else core.enemies.sensory_roster(scope)
	roster.sort()
	for actor in instances.keys():
		# A defeated actor can retain its visual while corpse preparation is pending;
		# the living roster alone must not retire that existing presentation early.
		var fresh: Dictionary = bindings[actor] if batched and bindings.has(actor) else core.enemies.visual_actor(scope,actor)
		if not fresh.ok or fresh != instances[actor].binding or core.corpses.current(scope,actor):
			instances[actor].erase("audio")
			_stop_audio(actor)
			instances[actor].root.free(); instances.erase(actor); failures.erase(actor); _generation += 1
	for actor in failures.keys():
		if actor not in roster: failures.erase(actor)
	for actor in roster:
		if instances.has(actor) or failures.has(actor): continue
		var binding: Dictionary = bindings[actor] if batched else core.enemies.visual_actor(scope,actor)
		if not binding.ok or binding.profile == "none": continue
		var generation := _generation
		var profile := resources.profile(binding.profile,prepared)
		# Synchronous today. Preserve this check if loading becomes asynchronous.
		if generation != _generation or binding != core.enemies.visual_actor(scope,actor) or resources._ticket != binding.content: continue
		if not profile.ok:
			failures[actor] = profile; recovery.emit(actor,profile); continue
		var root := Node3D.new(); root.name = "EnemyVisual"
		var sprite := Sprite3D.new(); sprite.name = "ClassicSprite"
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if profile.value.get("spectral",false) else SpriteBase3D.ALPHA_CUT_DISCARD
		if profile.value.get("no_shadow",false): sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.alpha_scissor_threshold = 0.5
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if profile.value.sampling == "nearest" else BaseMaterial3D.TEXTURE_FILTER_LINEAR
		sprite.shaded = false; sprite.double_sided = true
		root.add_child(sprite)
		var overlay := MeshInstance3D.new(); overlay.name = "DebugCollisionOverlay"; overlay.mesh = CapsuleMesh.new()
		var material := StandardMaterial3D.new(); material.albedo_color = Color(0.2,0.7,1,0.2); material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		overlay.material_override = material; overlay.hide(); root.add_child(overlay)
		add_child(root)
		# Tree-entry notifications are an engine callback boundary too. Retirement
		# during attachment must not publish an instance that cleanup never saw.
		if generation != _generation or binding != core.enemies.visual_actor(scope,actor) or resources._ticket != binding.content:
			root.free(); continue
		instances[actor] = {"root":root,"sprite":sprite,"overlay":overlay,"binding":binding,"profile":profile,"phase":0.0,"state":"idle","last_sole":Vector3.INF,"cue":"","cue_ns":0,"cue_ids":{},"direction":0,"image":""}
		if profile.value.has("audio") and not core.corpses.current(scope,actor):
			# Hydration binds current awareness silently. No acquisition/attack cue
			# is replayed because this presentation instance was reconstructed.
			_bind_audio(actor,instances[actor])
	# Resource/tree/recovery callbacks may replace/retire bindings during a scan.
	# Publish the shortcut only after the same owner generation is still current.
	if not stamp.is_empty() and _scope == scope and binding_epoch == _binding_epoch and core.enemies.visual_stamp(scope) == stamp: _binding_stamp = stamp
func advance(packet: Dictionary) -> void:
	# Invoked after settled owner work. Exact repeats and holds add no visual time.
	if core == null or not core.calendar.ordinary_interval_settled(packet) or not core.calendar_interval_current(packet) or packet.interval == _packet: return
	_packet = packet.interval
	synchronize()
	var poses := _poses()
	var audible: bool = is_instance_valid(playback) and core.snapshot().ready and core.gates.simulation()
	for actor in instances:
		var instance: Dictionary = instances[actor]
		var pose: Dictionary = poses[actor]
		if not pose.ok: continue
		var sole: Vector3 = pose.position-Vector3.UP*float(pose.shape.height)*0.5
		var moving: bool = instance.last_sole.is_finite() and sole.distance_squared_to(instance.last_sole) > 0.00000001
		instance.last_sole = sole
		var state := "move" if moving else "idle"
		if instance.profile.value.states.has("winged") and core.movement.winged(actor): state = "winged"
		if instance.state != state: instance.phase = 0.0
		instance.state = state
		if audible and instance.has("audio"): _advance_audio(actor,instance,pose,moving,int(packet.elapsed_ns))
		var directions: Array = instance.profile.value.states[state].directions
		var duration: float = float(directions[0].images.size())/float(instance.profile.value.states[state].fps)
		instance.phase = fposmod(instance.phase+float(packet.elapsed_ns)/1e9/duration,1.0)
		if not instance.cue.is_empty():
			instance.cue_ns += int(packet.elapsed_ns)
			if instance.cue == "hurt" and float(instance.cue_ns)/1e9 >= float(instance.profile.value.states.hurt.directions[0].images.size())/float(instance.profile.value.states.hurt.fps): instance.cue = ""

func _custom_attack_id(actor: String) -> String:
	var attack: Dictionary = core.combat.presentation(_scope,actor)
	return attack.get("id","") if attack.get("active",false) else ""

func _bind_audio(actor: String, instance: Dictionary) -> void:
	var policy: Dictionary = instance.profile.value.audio
	var needs := AudioSchedule.needs(policy)
	# Defeat or retirement during a custom read cancels this binding too.
	instance.audio = {"needs":needs}
	var active := ""
	if core.combat.get_script() == preload("res://scripts/combat/enemy_attacks.gd"):
		if needs.attack: active = core.combat.presentation_attack_id(_scope,actor)
	else: active = _custom_attack_id(actor)
	if not instance.has("audio") or not is_same(instance.audio.needs,needs): return
	var target := ""
	if needs.target or (needs.radius_squared == 0.0 and core.sensing.get_script() != preload("res://scripts/npc/sensing.gd")):
		target = core.sensing.presentation_target(_scope,actor)
	if not instance.has("audio") or not is_same(instance.audio.needs,needs): return
	instance.audio = AudioSchedule.initial(policy,_audio_rng,target,active)
	instance.audio.needs = needs

func _advance_audio(actor: String, instance: Dictionary, pose: Dictionary, moving: bool, ns: int) -> void:
	if not instance.has("audio"): return # Confirmed death can precede remains readiness.
	var state: Dictionary = instance.audio
	if not state.has("remaining_ns"): return # Binding in progress.
	var needs: Dictionary = state.needs
	var target := ""
	if needs.target or (needs.radius_squared == 0.0 and core.sensing.get_script() != preload("res://scripts/npc/sensing.gd")):
		target = core.sensing.presentation_target(_scope,actor)
		if not is_same(instance.get("audio"),state): return
	var active := ""
	if core.combat.get_script() == preload("res://scripts/combat/enemy_attacks.gd"):
		if needs.attack: active = core.combat.presentation_attack_id(_scope,actor)
	else:
		active = _custom_attack_id(actor)
		if not is_same(instance.get("audio"),state): return
	var due: bool = state.remaining_ns <= ns
	var near: bool = due and needs.radius_squared > 0.0 and is_instance_valid(playback.listener) and pose.position.distance_squared_to(playback.listener.global_position) < needs.radius_squared
	# Expired distant attract timers stay eligible. Legacy movement resets
	# the timer even when the selected clip is silent.
	var cues: Array
	if near or (due and needs.radius_squared == 0.0 and moving) or active != state.attack or target != state.target:
		cues = AudioSchedule.advance(instance.profile.value.audio,state,ns,near,moving,target,active,_audio_rng)
	else:
		state.remaining_ns = 0 if due else state.remaining_ns-ns
	var enabled_voices: bool = preferences == null or preferences.value(preferences.VOICES)
	if not is_same(instance.get("audio"),state): return
	if not enabled_voices:
		for kind in ["move","bark","attack"]: playback.stop_source("creature:"+actor+":"+kind)
		return
	# Only current cue cursors and active playback exist. Each bounded source ID
	# is reused, and the audio owner drops it when playback finishes.
	for kind: String in cues:
		if not is_same(instance.get("audio"),state): return
		var policy: Dictionary = instance.profile.value.audio
		playback.play_enemy(_scope,"creature:"+actor+":"+kind,policy[kind],policy.profile,pose.position)
func _process(_delta: float) -> void:
	if not measure_process: synchronize(); render(); return
	var start := Time.get_ticks_usec()
	synchronize()
	var synchronized := Time.get_ticks_usec()
	render()
	process_costs = {"sync_usec":synchronized-start,"render_usec":Time.get_ticks_usec()-synchronized,"modulation_updates":modulation_updates}
func _poses() -> Dictionary:
	var placement: Node = core.enemies.placement
	var stamp: Dictionary = placement.presentation_stamp(_scope) if placement.has_method("presentation_stamp") else {}
	if not _pose_stamp.is_empty() and _pose_snapshot.size() != instances.size(): _clear_poses()
	if not stamp.is_empty() and stamp == _pose_stamp: return _pose_snapshot
	var previous := _pose_snapshot
	var previous_versions := _pose_versions
	var previous_revision := _pose_revision
	var previous_context := _pose_stamp.duplicate(); previous_context.erase("revision")
	_clear_poses()
	var epoch := _binding_epoch
	var generation := _generation
	var result := {}; var versions := {}
	var revision := -1
	var stock: bool = stamp.has("membership") and placement.get_script() == preload("res://scripts/move/actor_placement.gd")
	if stock:
		# Only MOVE's stock membership fence covers removal and reparenting.
		# Binding and scope changes clear this snapshot before synchronization.
		var context := stamp.duplicate(); context.erase("revision")
		var requested := {}
		if previous_revision >= 0 and previous_context == context:
			result = previous.duplicate()
			for actor: String in placement.presentation_changes(_scope,previous_revision):
				if instances.has(actor): requested[actor] = instances[actor].binding.layout_ticket
		else:
			requested = _requested_poses()
		revision = stamp.revision
		if not requested.is_empty():
			var current: Dictionary = placement.presentation_versions(_scope,requested)
			result.merge(placement.sensory_poses(_scope,requested),true)
			for actor: String in requested:
				if current.get(actor,-1) < 0 or not result[actor].ok:
					revision = -1
					break
	elif not stamp.is_empty() and placement.has_method("presentation_versions") and placement.has_method("sensory_poses"):
		var requested := _requested_poses()
		versions = placement.presentation_versions(_scope,requested)
		var context := stamp.duplicate(); context.erase("revision")
		var same_context := context == previous_context
		var changed := {}
		for actor: String in requested:
			var version: int = versions.get(actor,-1)
			if same_context and version >= 0 and previous_versions.get(actor,-1) == version and previous.has(actor): result[actor] = previous[actor]
			else: changed[actor] = requested[actor]
		if not changed.is_empty(): result.merge(placement.sensory_poses(_scope,changed))
	else: result = _read_poses()
	# Provider callbacks must not publish a snapshot from a replaced scope/binding.
	if (not stamp.is_empty() and (not stock or revision >= 0)
			and epoch == _binding_epoch and generation == _generation
			and is_instance_valid(placement) and placement.presentation_stamp(_scope) == stamp
			and epoch == _binding_epoch and generation == _generation and core.enemies.placement == placement):
		_pose_snapshot = result; _pose_stamp = stamp; _pose_versions = versions; _pose_revision = revision
	return result
func _clear_poses() -> void:
	_pose_stamp = {}; _pose_snapshot = {}; _pose_versions = {}; _pose_revision = -1
func _read_poses() -> Dictionary:
	var requested := _requested_poses()
	if core.enemies.placement.has_method("sensory_poses"): return core.enemies.placement.sensory_poses(_scope,requested)
	var result := {}
	for actor: String in requested: result[actor] = core.enemies.placement.sensory_pose(_scope,actor,requested[actor])
	return result
func _requested_poses() -> Dictionary:
	var requested := {}
	for actor: String in instances: requested[actor] = instances[actor].binding.layout_ticket
	return requested
func render() -> void:
	if measure_process: modulation_updates = 0
	var camera := preload("res://scripts/av/view_camera.gd").resolve(get_viewport())
	if camera == null: return
	var epoch := _binding_epoch
	var generation := _generation
	var poses := _poses()
	if epoch != _binding_epoch or generation != _generation or instances.is_empty(): return
	var casting: Object = core.casting
	var stock_casting: bool = casting.get_script() == preload("res://scripts/magic/casting.gd")
	for actor: String in instances:
		var instance: Dictionary = instances[actor]
		var pose: Dictionary = poses[actor]
		var concealment: Dictionary = core.timed_effects.utility.concealment(actor)
		if epoch != _binding_epoch or generation != _generation: return
		var root: Node3D = instance.root
		var sprite: Sprite3D = instance.sprite
		var omitted: bool = pose.ok and instance.cue == "death" and instance.profile.value.death == "omit"
		var visible_now: bool = enabled and pose.ok and not concealment.invisibility and not omitted
		if root.visible != visible_now:
			root.visible = visible_now
			if epoch != _binding_epoch or generation != _generation: return
		# Compare native Color values, including their float32 alpha precision.
		# Keep current RGB and fresh concealment reads; unchanged ordinary actors
		# must not resubmit the sprite color every draw.
		var current_color := sprite.modulate
		var desired_color := current_color
		desired_color.a = 0.3 if concealment.chameleon else 1.0
		if current_color != desired_color:
			sprite.modulate = desired_color
			if measure_process: modulation_updates += 1
		if not pose.ok: continue
		var sole: Vector3 = pose.position-Vector3.UP*float(pose.shape.height)*0.5
		if root.global_position != sole: root.global_position = sole
		var overlay: MeshInstance3D = instance.overlay
		if overlay.visible != collision_overlay:
			overlay.visible = collision_overlay
			if epoch != _binding_epoch or generation != _generation: return
		if collision_overlay:
			var capsule: CapsuleMesh = overlay.mesh
			if capsule.radius != pose.shape.radius: capsule.radius = pose.shape.radius
			if capsule.height != pose.shape.height: capsule.height = pose.shape.height
			var center := Vector3(0,float(pose.shape.height)*0.5,0)
			if overlay.position != center: overlay.position = center
		var states: Dictionary = instance.profile.value.states
		var attack: Dictionary = core.combat.presentation(_scope,actor)
		if epoch != _binding_epoch or generation != _generation: return
		var state: String = "attack" if attack.get("active",false) else instance.state
		var cast: Dictionary
		if stock_casting:
			cast = casting.sprite_timing(_scope,actor)
		else:
			var custom: Dictionary = core.casting.presentation(actor)
			if epoch != _binding_epoch or generation != _generation: return
			cast = custom.cast if custom.get("visible",false) else {}
		if not cast.is_empty():
			attack = cast
			state = "cast" if states.has("cast") else "attack"
		var bow: Dictionary = core.enemy_spells.bow_presentation(_scope,actor)
		if epoch != _binding_epoch or generation != _generation: return
		if bow.get("active",false):
			attack = bow
			state = "bow" if states.has("bow") else "attack"
		var living_state := state
		if not instance.cue.is_empty(): state = instance.cue
		# Classic hurt frames include baked-in blood. Without an authored clean
		# alternative use the ordinary living pose; keep attack timing/priority.
		if state == "hurt" and preferences != null and not preferences.value(preferences.BLOOD) and instance.profile.value.get("hurt_blood",true): state = living_state
		if epoch != _binding_epoch or generation != _generation: return
		if omitted: continue
		var phase: float = instance.phase
		if states.has("transform") and state != "death":
			var progress: float = core.movement.wing_phase(actor)
			if progress == 1.0:
				state = "winged-attack" if not attack.is_empty() and living_state in ["attack","cast","bow"] else "winged"
				if not cast.is_empty() and states.has("winged-cast"): state = "winged-cast"
			elif progress >= 0.0:
				state = "transform"
				phase = progress
		var value: Dictionary = states[state]
		var direction := 0 if value.directions.size() == 1 else orientation(pose.forward,camera.global_position-pose.position)
		var sequence: Dictionary = value.directions[direction]
		if state in ["hurt","death"]: phase = minf(0.999999,float(instance.cue_ns)/1e9*float(value.fps)/value.directions[0].images.size())
		var index := frame_index(sequence,state,phase,attack)
		var id: String = sequence.images[index]
		# Size and pivot belong to the image ID, mirror to the sequence. Even
		# the same image in the same sector can flip on a state transition.
		instance.direction = direction
		if instance.image != id or sprite.flip_h != sequence.mirror:
			var image: Dictionary = instance.profile.images[id]
			if sprite.texture != image.texture: sprite.texture = image.texture
			if sprite.flip_h != sequence.mirror: sprite.flip_h = sequence.mirror
			var pixels: Vector2 = image.texture.get_size()
			sprite.pixel_size = image.size.y/pixels.y*float(instance.profile.value.scale)
			sprite.scale = Vector3(image.size.x/pixels.x/(image.size.y/pixels.y),1,1)
			var pivot: Vector2 = image.pivot
			if sequence.mirror: pivot.x = 1.0-pivot.x
			sprite.offset = Vector2((0.5-pivot.x)*pixels.x,(pivot.y-0.5)*pixels.y)
			instance.image = id

func release_cue(owner: Object, actor: String, id: String) -> void:
	if _cue_provider != null and _cue_provider.get_ref() == owner and instances.has(actor):
		instances[actor].cue_ids.erase(id) # Playback is independent of delivery dedup.

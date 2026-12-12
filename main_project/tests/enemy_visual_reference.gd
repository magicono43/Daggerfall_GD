extends RefCounted
## Former renderer's unconditional property calculations, checked against the
## actual current-frame native Sprite3D values. Render-camera interpolation is
## real-time, so cross-process hashes sampled before a draw are not this oracle.
## Separate polar angles, not the renderer's cross/dot implementation.
static func sector(forward: Vector3, toward: Vector3) -> int:
	if Vector2(forward.x,forward.z).length_squared() < 0.000001 or Vector2(toward.x,toward.z).length_squared() < 0.000001: return 0
	var delta := atan2(-toward.x,-toward.z)-atan2(-forward.x,-forward.z)
	var shifted := delta*8.0/TAU+0.5
	if absf(shifted-roundf(shifted)) < 0.000001: shifted = roundf(shifted)
	return posmod(floori(shifted),8)

static func frame(sequence: Dictionary, state: String, phase: float, timing: Dictionary) -> int:
	var count: int = sequence.images.size()
	if state not in ["attack","cast","bow"]: return mini(count-1,floori(phase*count))
	var strike: int = sequence.strike
	var since: int = timing.elapsed_ns-timing.windup_ns
	if since < 0: return floori(float(timing.elapsed_ns)*strike/timing.windup_ns)
	return mini(count-1,strike+floori(float(since)*(count-strike)/maxi(1,timing.recovery_ns)))

func verify(visuals: Node3D) -> Dictionary:
	visuals.render()
	var camera: Camera3D = preload("res://scripts/av/view_camera.gd").resolve(visuals.get_viewport())
	if camera == null: return {"ok":false,"kind":"missing_camera","samples":0}
	# Independent live owner reads must catch a stale AV snapshot too.
	var poses: Dictionary = visuals._read_poses()
	var expected := Sprite3D.new()
	var samples := 0; var difference := {}
	for actor: String in visuals.instances:
		var instance: Dictionary = visuals.instances[actor]
		var pose: Dictionary = poses[actor]
		var sprite: Sprite3D = instance.sprite
		var flags: Dictionary = visuals.core.timed_effects.utility.concealment(actor)
		var omitted: bool = pose.ok and instance.cue == "death" and instance.profile.value.death == "omit"
		var visible: bool = visuals.enabled and pose.ok and not flags.invisibility and not omitted
		var alpha := Color(1,1,1,0.3 if flags.chameleon else 1.0).a
		samples += 1
		if difference.is_empty() and (instance.root.visible != visible or sprite.modulate.a != alpha):
			difference = {"actor":actor,"expected":[visible,alpha],"actual":[instance.root.visible,sprite.modulate.a]}
		if not pose.ok: continue
		var attack: Dictionary = visuals.core.combat.presentation(visuals._scope,actor)
		var state: String = "attack" if attack.get("active",false) else instance.state
		var cast: Dictionary = visuals.core.casting.presentation(actor)
		if cast.visible:
			attack = cast.cast
			state = "cast" if instance.profile.value.states.has("cast") else "attack"
		var bow: Dictionary = visuals.core.enemy_spells.bow_presentation(visuals._scope,actor)
		if bow.active:
			attack = bow
			state = "bow" if instance.profile.value.states.has("bow") else "attack"
		if omitted: continue
		var suppressed: bool = instance.cue == "hurt" and instance.profile.value.get("hurt_blood",true) and visuals.preferences != null and not visuals.preferences.value(visuals.preferences.BLOOD)
		if not instance.cue.is_empty() and not suppressed: state = instance.cue
		var value: Dictionary = instance.profile.value.states[state]
		var direction := sector(pose.forward,camera.global_position-pose.position)
		var sequence: Dictionary = value.directions[direction]
		var phase: float = instance.phase
		if state in ["hurt","death"]: phase = minf(0.999999,float(instance.cue_ns)/1e9*float(value.fps)/value.directions[0].images.size())
		var id: String = sequence.images[frame(sequence,state,phase,attack)]
		var image: Dictionary = instance.profile.images[id]
		expected.texture = image.texture; expected.flip_h = sequence.mirror
		var pixels: Vector2 = image.texture.get_size()
		expected.pixel_size = image.size.y/pixels.y*float(instance.profile.value.scale)
		expected.scale = Vector3(image.size.x/pixels.x/(image.size.y/pixels.y),1,1)
		var pivot: Vector2 = image.pivot
		if sequence.mirror: pivot.x = 1.0-pivot.x
		expected.offset = Vector2((0.5-pivot.x)*pixels.x,(pivot.y-0.5)*pixels.y)
		var before := [pose.position-Vector3.UP*float(pose.shape.height)*0.5,visible,id,direction,expected.texture,expected.flip_h,expected.pixel_size,expected.scale,expected.offset]
		var actual := [instance.root.global_position,instance.root.visible,instance.image,instance.direction,sprite.texture,sprite.flip_h,sprite.pixel_size,sprite.scale,sprite.offset]
		if before != actual and difference.is_empty(): difference = {"actor":actor,"expected":str(before),"actual":str(actual)}
	expected.free()
	return {"ok":difference.is_empty(),"samples":samples,"difference":difference}

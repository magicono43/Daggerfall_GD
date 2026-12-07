extends RefCounted
## Former renderer's unconditional property calculations, checked against the
## actual current-frame native Sprite3D values. Render-camera interpolation is
## real-time, so cross-process hashes sampled before a draw are not this oracle.
const Visuals = preload("res://scripts/av/enemy_visuals.gd")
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
		if not pose.ok: continue
		var attack: Dictionary = visuals.core.combat.presentation(visuals._scope,actor)
		var state: String = "attack" if attack.get("active",false) else instance.state
		if not instance.cue.is_empty(): state = instance.cue
		if state == "hurt" and visuals.preferences != null and not visuals.preferences.value(visuals.preferences.BLOOD) and instance.profile.value.get("hurt_blood",true): state = "attack" if attack.get("active",false) else instance.state
		if state == "death" and instance.profile.value.death == "omit": continue
		var value: Dictionary = instance.profile.value.states[state]
		var direction := Visuals.orientation(pose.forward,camera.global_position-pose.position)
		var sequence: Dictionary = value.directions[direction]
		var phase: float = instance.phase
		if state in ["hurt","death"]: phase = minf(0.999999,float(instance.cue_ns)/1e9*float(value.fps)/value.directions[0].images.size())
		var id: String = sequence.images[Visuals.frame_index(sequence,state,phase,attack)]
		var image: Dictionary = instance.profile.images[id]
		expected.texture = image.texture; expected.flip_h = sequence.mirror
		var pixels: Vector2 = image.texture.get_size()
		expected.pixel_size = image.size.y/pixels.y*float(instance.profile.value.scale)
		expected.scale = Vector3(image.size.x/pixels.x/(image.size.y/pixels.y),1,1)
		var pivot: Vector2 = image.pivot
		if sequence.mirror: pivot.x = 1.0-pivot.x
		expected.offset = Vector2((0.5-pivot.x)*pixels.x,(pivot.y-0.5)*pixels.y)
		var sprite: Sprite3D = instance.sprite
		var before := [pose.position-Vector3.UP*float(pose.shape.height)*0.5,visuals.enabled,id,direction,expected.texture,expected.flip_h,expected.pixel_size,expected.scale,expected.offset]
		var actual := [instance.root.global_position,instance.root.visible,instance.image,instance.direction,sprite.texture,sprite.flip_h,sprite.pixel_size,sprite.scale,sprite.offset]
		samples += 1
		if before != actual and difference.is_empty(): difference = {"actor":actor,"expected":str(before),"actual":str(actual)}
	expected.free()
	return {"ok":difference.is_empty(),"samples":samples,"difference":difference}

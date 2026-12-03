extends AudioStreamPlayer
## The existing death sequence owns admission and presentation-clock lifetime.
var scope := ""
var outcome := "not-requested"
var playback: Node3D
func present(session: String, resource: String, _access: RefCounted) -> bool:
	if not scope.is_empty(): return false
	scope = session; outcome = "unavailable"
	if resource.is_empty() or not is_instance_valid(playback): return false
	var point: Vector3 = playback.listener.global_position if is_instance_valid(playback.listener) else Vector3.ZERO
	var result: Dictionary = playback.play(session,"player-death",int(resource.trim_prefix("classic-ordinal-")),"interface",point,Callable(),false,1.0,true)
	outcome = "submitted" if result.ok else "unavailable"
	return result.ok
func retire(session: String) -> void:
	if scope != session: return
	if is_instance_valid(playback): playback.stop_source("player-death")
	scope = ""

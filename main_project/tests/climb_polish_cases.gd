extends SceneTree
## Independent intent and qualified-decoration boundaries from player feedback.
const Climb = preload("res://scripts/move/climbing.gd")
const Solidity = preload("res://scripts/data/geometry_solidity.gd")
var failed := false
func check(label: String, actual: bool) -> void:
	failed = failed or not actual
	print("PASS " if actual else "FAIL ",label)
func _initialize() -> void:
	for angle: float in [0,14,16,45,85]:
		var forward := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(angle))
		check("approach "+str(angle)+" degrees",Climb.entry_intent(Vector2(0,-1),forward,Vector3.BACK,15) == (angle < 15))
	check("facing wall while sliding diagonally is not climb intent",not Climb.entry_intent(Vector2(1,-1).normalized(),Vector3.FORWARD,Vector3.BACK,15))
	check("backward input cannot initiate climbing",not Climb.entry_intent(Vector2(0,1),Vector3.FORWARD,Vector3.BACK,15))
	check("steep pillar bevel uses horizontal approach angle",Climb.entry_intent(Vector2(0,-1),Vector3.FORWARD,Vector3(0,0.42,0.9075).normalized(),15))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/solidity.json")).entries[0].value
	check("published solidity policy validates",Solidity.reason(policy).is_empty())
	var record := {"model_id":42534}
	var model := {"kind":"classic","bounds":AABB(Vector3.ZERO,Vector3(1,2,0)),"provenance":{"sha256":policy.models["42534"]}}
	check("qualified thin banner is decoration",Solidity.decoration(policy,record,model))
	check("graph targets remain solid",not Solidity.decoration(policy,record,model,true))
	var changed := record.duplicate(true); changed.action = {"kind":1}
	check("action banners remain owner-qualified solids",not Solidity.decoration(policy,changed,model))
	changed = record.duplicate(true); changed.unused_action = {"kind":250}
	check("retained unknown actions keep collision",not Solidity.decoration(policy,changed,model))
	changed = record.duplicate(true); changed.resource = {"provider":"mod"}
	check("authored resource overrides keep their collision",not Solidity.decoration(policy,changed,model))
	changed = record.duplicate(true); changed.model_id = 55003
	check("thin doors and other unlisted geometry remain solid",not Solidity.decoration(policy,changed,model))
	var replacement := model.duplicate(true); replacement.kind = "replacement"
	check("replacement geometry is not reclassified",not Solidity.decoration(policy,record,replacement))
	replacement = model.duplicate(true); replacement.provenance.sha256 = "0".repeat(64)
	check("changed classic bytes are not reclassified",not Solidity.decoration(policy,record,replacement))
	replacement = model.duplicate(true); replacement.bounds.size.z = 0.2
	check("thicker geometry keeps solid volume",not Solidity.decoration(policy,record,replacement))
	var malformed := policy.duplicate(true); malformed.maximum_thickness = -0.1
	check("malformed solidity tuning rejects",not Solidity.reason(malformed).is_empty())
	quit(1 if failed else 0)

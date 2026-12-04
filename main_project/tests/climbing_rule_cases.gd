extends SceneTree
## Independent arithmetic vectors; no simulation, draws or owner substitution.
class Traits extends RefCounted:
	var enhanced := false
	func climbing_traits(_context: Dictionary) -> Dictionary: return {"ok":true,"revision":1,"enhanced":enhanced}
class Motion extends RefCounted:
	var traits_owner := Traits.new()
func _initialize() -> void:
	var formula := preload("res://scripts/rule/climbing_formula.gd").new()
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/climb.json")).entries[0].value
	var failed := false
	for row: Array in [[20,50,true,true,50,102],[-100,-20,false,false,70,71],[95,200,false,false,40,107],[0,0,false,false,20,24],[10,25,false,true,50,62]]:
		var input := {"profile":p,"climbing":row[0],"luck":row[1],"khajiit":row[2],"enhanced":row[3],"base":row[4]}
		var actual := formula.calculate(input)
		var passed: bool = formula.valid_input(input) and actual == row[5]
		print("PASS " if passed else "FAIL ","RULE-011 ",row," actual ",actual)
		failed = failed or not passed
	var extended := p.duplicate(true); extended.minimum_skill = -100; extended.maximum_skill = 200
	var extended_input := {"profile":extended,"climbing":200,"luck":100,"khajiit":false,"enhanced":false,"base":20}
	failed = failed or not formula.valid_input(extended_input) or formula.calculate(extended_input) != 110
	var malformed := extended_input.duplicate(true); malformed.luck = true
	failed = failed or formula.valid_input(malformed)
	malformed = extended_input.duplicate(true); malformed.profile.maximum_skill = -101
	failed = failed or formula.valid_input(malformed)
	malformed = extended_input.duplicate(true); malformed.luck = -9223372036854775807-1
	var rejects_minimum := not formula.valid_input(malformed)
	failed = failed or not rejects_minimum
	print("PASS signed minimum integer rejected" if rejects_minimum else "FAIL signed minimum integer accepted outside declared domain")
	var motion := Motion.new()
	var climb := preload("res://scripts/move/climbing.gd").new(motion); climb.policy = p
	var ordinary: Dictionary = climb.speed({"reference_metres_per_second":3.0},{"revision":1})
	failed = failed or climb.speed({"reference_metres_per_second":3.0},{"revision":2}).ok
	motion.traits_owner.enhanced = true
	var enhanced_speed: Dictionary = climb.speed({"reference_metres_per_second":3.0},{"revision":1})
	failed = failed or not ordinary.ok or not enhanced_speed.ok or ordinary.value != 1.0 or enhanced_speed.value != 2.0
	print("PASS controlled qualified enhancement doubles standing-Walk/3 exactly once" if ordinary.get("value") == 1.0 and enhanced_speed.get("value") == 2.0 else "FAIL controlled speed projection")
	print("PASS explicit domains, extended intermediate limits and saturated interpolation" if not failed else "FAIL arithmetic/domain course")
	quit(1 if failed else 0)

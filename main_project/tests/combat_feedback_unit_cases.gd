extends SceneTree
const K = preload("res://scripts/rule/knockback.gd")
const View = preload("res://scripts/av/first_person_visuals.gd")
const Feedback = preload("res://scripts/av/combat_feedback.gd")
const Model = preload("res://scripts/av/first_person_model.gd")
const Codec = preload("res://scripts/data/replacement_codec.gd")
const Course = preload("res://tests/combat_feedback_cases.gd")
var checks: Array = []
var failed := false
func check(name: String, expected: Variant, actual: Variant) -> void:
	checks.append({"name":name,"expected":expected,"actual":actual})
	if expected != actual: failed = true
func _initialize() -> void:
	var visual: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/first_person.json")).entries[0].value
	check("stock visual schema","",preload("res://scripts/data/first_person_visuals.gd").new().validate_record("stock",visual))
	var bad := visual.duplicate(true); bad.profiles.dagger.file = "WEAPO..\\escape.CIF"
	check("weapon source traversal rejected",true,not preload("res://scripts/data/first_person_visuals.gd").new().validate_record("stock",bad).is_empty())
	bad = visual.duplicate(true); bad.sway.amplitude = 0.5
	check("unbounded sway rejected",true,not preload("res://scripts/data/first_person_visuals.gd").new().validate_record("stock",bad).is_empty())
	check("invalid sway phase weights rejected",true,not preload("res://scripts/data/first_person_visuals.gd").sway_reason({"amplitude":0.01,"response":8,"phase_weights":{"idle":1,"windup":2,"recovery":1}}).is_empty())
	var feedback: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/feedback.json")).entries[0].value
	check("stock feedback schema","",preload("res://scripts/data/combat_feedback.gd").new().validate_record("stock",feedback))
	var movement: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value
	check("stock movement schema","",preload("res://scripts/data/npc_movement.gd").new().validate_record("stock",movement))
	var p: Dictionary = movement.knockback
	var additive := p.duplicate(); additive.combination = "additive"
	check("unsupported additive combination rejected",true,not K.reason(additive).is_empty())
	var proposed := K.propose(20,350,Vector3(0,1,-1),"ground",p)
	check("ground impulse horizontal",Vector3.FORWARD,proposed.direction)
	check("damage weight relationship",true,absf(proposed.strength-40.0*400.0/(550.0*3.95)) < 0.000001)
	var tuned := p.duplicate(); tuned.strength_factor = 80.0; tuned.maximum = 100.0
	check("authored force coefficient changes proposal",true,absf(K.propose(20,350,Vector3.FORWARD,"ground",tuned).strength-2.0*proposed.strength) < 0.000001)
	check("zero mass rejected",false,K.propose(20,0,Vector3.FORWARD,"ground",p).ok)
	check("vertical ground direction omitted","no-direction",K.propose(20,350,Vector3.UP,"ground",p).kind)
	check("air retains vertical direction",Vector3.UP,K.propose(20,350,Vector3.UP,"air",p).direction)
	check("swim retains vertical direction",Vector3.UP,K.propose(20,350,Vector3.UP,"aquatic",p).direction)
	check("zero delivered physical gives no impulse",0.0,K.propose(0,350,Vector3.FORWARD,"ground",p).strength)
	var one := K.integrate(proposed.strength,0.2,p)
	var half := K.integrate(proposed.strength,0.1,p)
	var second := K.integrate(half.remaining,0.1,p)
	check("force integral partition invariant",true,absf(one.distance-half.distance-second.distance) < 0.0000001 and absf(one.remaining-second.remaining) < 0.0000001)
	var a := {"elapsed_ns":199,"marker_ns":200,"duration_ns":500,"cancelled":false,"phase":"windup"}
	check("pose before commitment",1,View.sample(a,5,2))
	a.elapsed_ns = 200; a.phase = "recovery"
	check("pose at commitment",2,View.sample(a,5,2))
	a.elapsed_ns = 499
	check("skipped render samples recovery",4,View.sample(a,5,2))
	check("clip samples captured progression",true,View.progress(a,0.4) > 0.99)
	a.cancelled = true
	check("cancelled visual has no strike pose",0,View.sample(a,5,2))
	for kind in ["miss","zero","ineffective","interrupted"]:
		check("settled "+kind,kind,Feedback.classification({"kind":kind,"actual_loss":0,"death":false}))
	check("prevention distinct","prevention",Feedback.classification({"kind":"positive","actual_loss":0,"restored":20,"death":false}))
	check("lethal injury distinct","lethal-injury",Feedback.classification({"kind":"positive","actual_loss":20,"death":true}))
	check("authored heavy threshold changes classification",true,Feedback.heavy(1,8,1,8) and not Feedback.heavy(1,8))
	var bytes := preload("res://tests/combat_feedback_fixture.gd").animated_fixture()
	check("existing static GLB remains qualified",true,Codec.decode(FileAccess.get_file_as_bytes("res://content/media/verification/triangle.glb.bytes"),"static-glb-v1","model").ok)
	check("static export rejects animation",false,Codec.decode(bytes,"static-glb-v1","model").ok)
	var model := Codec.decode(bytes,"animated-view-glb-v1","model")
	check("animated export decoded",true,model.ok)
	check("excess view nodes rejected",false,Codec.decode(preload("res://tests/combat_feedback_fixture.gd").animated_fixture(256),"animated-view-glb-v1","model").ok)
	if model.ok:
		var viewport := Model.new(); root.add_child(viewport); viewport.build(model,70)
		check("declared clip samples",true,viewport.sample("strike",0.5,{"position":[0,0,-1],"rotation":[0,0,0],"scale":[1,1,1]},Vector2.ZERO))
		check("continuous transform interpolation",Vector3(0.5,0,0),viewport.nodes[0].position)
		check("missing clip rejected",false,viewport.sample("absent",0.5,{"position":[0,0,-1],"rotation":[0,0,0],"scale":[1,1,1]},Vector2.ZERO))
		viewport.free()
	print(JSON.stringify({"schema":"combat-feedback-unit-v1","ok":not failed,"count":checks.size(),"checks":checks}))
	quit(1 if failed else 0)

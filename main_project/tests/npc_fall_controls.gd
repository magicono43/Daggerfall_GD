extends RefCounted
## Pure motor/control boundaries in a disposable world. The PH stages exercise
## actual strike and landed HP delivery under the same published rules.
var t: RefCounted
func box(scene: Node3D, position: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider); scene.add_child(body); body.position = position
	return body

func run(test: RefCounted) -> void:
	t = test
	var scene := Node3D.new()
	t.host.get_tree().root.add_child(scene)
	box(scene,Vector3(-3,0,0),Vector3(6,1,6))
	box(scene,Vector3(2,-2,0),Vector3(4,1,6))
	box(scene,Vector3(2,-8,0),Vector3(4,1,6))
	box(scene,Vector3(-2,1.5,0),Vector3(0.2,2,2))
	var body := CharacterBody3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.9; shape.radius = 0.32
	var collision := CollisionShape3D.new()
	collision.shape = shape; body.add_child(collision); scene.add_child(body)
	var motor := preload("res://scripts/move/npc_kinematic_motor.gd").new()
	scene.add_child(motor); motor.configure(body,collision,null,{})
	var surface: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries[0].value.surface
	var air: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/air.json")).entries[0].value
	await t.host.get_tree().physics_frame
	await t.host.get_tree().physics_frame
	body.position = Vector3(-0.2,1.46,0)
	var weak := motor.forced_segment(body.position,Vector3.RIGHT*0.1,surface,false,0.0)
	t.check("weak impulse remains supported",true,weak.ok and not weak.get("airborne",false))
	var blocked := motor.forced_segment(body.position,Vector3.LEFT*2,surface,false,0.0)
	t.check("wall blocks forced travel without a fall",true,blocked.ok and blocked.position.x > -1.6 and not blocked.get("airborne",false))
	var other := CharacterBody3D.new()
	var other_shape := CollisionShape3D.new()
	other_shape.shape = shape
	other.add_child(other_shape)
	other.position = Vector3(-1.1,1.46,0)
	scene.add_child(other)
	await t.host.get_tree().physics_frame
	var occupied := motor.forced_segment(body.position,Vector3.LEFT*1.2,surface,false,0.0)
	t.check("other capsule blocks without shove",true,occupied.ok and occupied.position.x >= other.position.x+shape.radius*2-0.001 and other.position == Vector3(-1.1,1.46,0))
	t.check("AI refuses same ledge","unsafe_drop",motor.ground_route(body.position,Vector3.RIGHT*0.6,surface).get("kind"))
	var plan := motor.forced_segment(body.position,Vector3.RIGHT*0.6,surface,false,0.0)
	t.check("clear push leaves support",true,plan.ok and plan.get("airborne",false) and plan.position.y == body.position.y)
	if plan.ok:
		motor.perform(plan,surface)
		var stop := motor.forced_segment(body.position,Vector3.ZERO,surface,true,5.0)
		t.check("sweep hits intervening platform",true,stop.ok and not stop.airborne and absf(stop.position.y+0.55)<0.02)
		if stop.ok:
			var distance: float = body.position.y-stop.position.y
			t.check("two metre fall harmless",0.0,damage(air,distance))
	var p := preload("res://scripts/move/npc_falls.gd").new(t.core)
	p._policy = air
	var plain := {"slow_fall":false,"levitation":false}
	var slow := {"slow_fall":true,"slow_fall_speed":1.0,"levitation":false}
	var hover := {"slow_fall":false,"levitation":true}
	for i in 2:
		var from := Vector3(0,10.95,0)
		var request := {"session":"control","actor":"test","sequence":i+1,"from":from}
		var result := {"airborne":false,"shape":{"height":1.9},"position":from-Vector3.UP*8,"path":[from,from-Vector3.UP*8]}
		p.descent("test",10,0.05,plain)
		p.active.test.velocity.y = -15
		var protected := p.descent("test",5,0.05,slow)
		t.check("active Slow Fall caps speed",true,protected.speed <= 1.0)
		t.check("overlapping levitation stops descent",0.0,p.descent("test",5,0.05,hover).drop)
		p.descent("test",5,0.05,slow)
		if i == 1: p.descent("test",4,0.05,plain)
		p.performed(request,result,0.0)
		t.check("protected or fresh expiry segment "+str(i),true,absf(p.pending.distance-(0.0 if i == 0 else 2.0)) < 0.001 and p.pending.protected == (i == 0) and p.active.is_empty())
		p.pending.clear()
	var start := Vector3(0,7.355,0)
	var contact := Vector3(0,0.952,0)
	var separated: Vector3 = contact+Vector3.UP*surface.contact_gap
	p.descent("test",start.y-0.95,0.05,plain)
	p.performed({"session":"control","actor":"test","sequence":3,"from":start},
		{"shape":{"height":1.9},"airborne":false,"position":separated,"path":[start,contact,separated]},0.0)
	t.check("physical touchdown precedes separation",true,absf(p.pending.distance-(start.y-contact.y))<0.00001 and p.pending.position == separated)
	t.check("separation cannot remove one HP at threshold",7.0,damage(air,p.pending.distance))
	for row: Array in [[5.0,0.0],[5.1,0.0],[5.25,1.0],[7.0,10.0]]:
		t.check("landing threshold "+str(row[0]),row[1],damage(air,row[0]))
	scene.free()

func damage(policy: Dictionary, distance: float) -> float:
	var rule := preload("res://scripts/rule/air_formulas.gd").new()
	var input := {"profile":policy,"distance":distance}
	t.check("validated landing input "+str(distance),true,rule.valid_input("move.landing-damage",input))
	return rule.damage(input)

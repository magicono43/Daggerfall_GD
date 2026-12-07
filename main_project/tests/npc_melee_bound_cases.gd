extends SceneTree
const Contact = preload("res://scripts/combat/melee_contact.gd")
func _init() -> void:
	var failures := []; var checks := 0
	# Independently compare the cheap bound with the existing surface inventory,
	# including cap heights, large coordinates and exact reach boundaries.
	for size: Vector2 in [Vector2(0.3,0.85),Vector2(0.32,1.9),Vector2(1.0,4.0)]:
		for offset: Vector3 in [Vector3.ZERO,Vector3(1000,1000,-1000)]:
			for displacement: Vector3 in [Vector3(1,0,0),Vector3(2.0+size.x,0,0),Vector3(2.0+size.x+0.01,0,0),Vector3(4,0,0),Vector3(0,4,0),Vector3(1,1,1),Vector3(0.1,0,0)]:
				var pose := {"position":offset+displacement,"shape":{"radius":size.x,"height":size.y}}
				var reachable: bool = Contact.contacts(offset,pose).any(func(p: Vector3): return p.distance_squared_to(offset) <= 4.0)
				checks += 1
				if reachable and Contact.beyond_reach(offset,pose,2.0): failures.append({"size":str(size),"offset":str(offset),"displacement":str(displacement)})
	var far := {"position":Vector3(50,0,0),"shape":{"radius":0.3,"height":0.85}}
	checks += 1
	if not Contact.beyond_reach(Vector3.ZERO,far,2.0): failures.append("far target should reject")
	print(JSON.stringify({"suite":"npc-melee-bound","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

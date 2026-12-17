extends SceneTree
## Live ITEM selection, ordered contact probes and best-effort impact art.
const SCOPE := "swing"
var checks := 0
var failures := []
var core := SessionLifecycle.new()

class Items extends "res://scripts/item/construction_owner.gd":
	var inspected := []
	func inspect(scope: String, id: Dictionary) -> Dictionary:
		inspected.append(id.number)
		return super.inspect(scope,id)

class Selector extends "res://scripts/combat/player_contacts.gd":
	var bodies := []
	var rays := []
	var blocked := 0
	func _actor(_id: String) -> Dictionary:
		return {"ok":true,"exists":true,"eligible":true,"living":true,"category":"enemy","components":bodies}
	func _ray(_aim: Dictionary, _p: Dictionary, to: Vector3, _central := false) -> Dictionary:
		rays.append(to)
		return {"ok":true,"blocked":rays.size() <= blocked}

func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})

func equipment() -> bool:
	var items := Items.new(core)
	items._scope = SCOPE
	var gear: RefCounted = items.equipment
	var slots := {}
	gear._actors.player = {"revision":4,"layout":"mod","items":slots}
	for i in range(1,9):
		var id := {"category":"item","number":str(i)}
		var key: String = items.collections._key(id)
		var role := "two-handed" if i == 8 else "armor"
		slots[key] = {"id":id,"hand_role":role}
		items._possessions[key] = {"id":id,"condition":70,"revision":1,"profile":role,"kind":"weapon" if i == 8 else "armor","category":"item","material":"silver","state":{"enchanted":false}}
		gear._profiles["mod-"+role] = {"kind":"item","categories":{"item":[]},"materials":["silver"],"hand_role":role,"protection":"cover","durability":"durable"}
	gear._profiles.cover = {"coverage":["body"]}
	var selected := {"kind":"weapon","id":slots["item:8"].id.duplicate()}
	var result: Dictionary = gear.combat_sources(SCOPE,"player",selected)
	check("one inspection across eight slots",["8"],items.inspected)
	if not result.ok:
		check("live weapon",true,result)
		return false
	result.weapon.id.number = "9"
	var blade: Dictionary = items._possessions["item:8"]
	blade.condition = 26; blade.revision += 1; blade.state.enchanted = true
	result = gear.combat_sources(SCOPE,"player",selected)
	check("fresh detached original after wear",["8",26,2,true],[result.weapon.id.number,result.weapon.condition,result.weapon.revision,result.weapon.enchanted])
	items.inspected.clear()
	var armor: Dictionary = gear.combat_sources(SCOPE,"player",selected,"body")
	check("overlap still rejected","ambiguous_combat_armor",armor.get("kind"))
	items._possessions["item:1"].profile = "mail"
	gear._profiles["mod-mail"] = gear._profiles["mod-armor"].merged({"protection":"body"},true)
	gear._profiles.body = {"coverage":["body"]}
	gear._profiles.cover.coverage = ["head"]
	items.inspected.clear()
	armor = gear.combat_sources(SCOPE,"player",selected,"body")
	check("coverage still visits every equipped item",[true,8,"1"],[armor.ok,items.inspected.size(),armor.get("armor",{}).get("id",{}).get("number")])
	items.condition._pending.player = {}
	check("pending still blocks", "equipment_recovery_required",gear.combat_sources(SCOPE,"player",selected).kind)
	items.condition._pending.clear()
	blade.condition = 0
	check("break invalidates", "combat_source_unusable",gear.combat_sources(SCOPE,"player",selected).kind)
	blade.condition = 10
	slots["item:8"].hand_role = "shield"
	check("changed role invalidates", "combat_source_unusable",gear.combat_sources(SCOPE,"player",selected).kind)
	slots.erase("item:8")
	check("another slot cannot replace captured identity","captured_weapon_absent",gear.combat_sources(SCOPE,"player",selected).kind)
	items.dispose()
	return true

func contact() -> bool:
	var selector := Selector.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25; capsule.height = 1.5
	var t := Transform3D(Basis(Vector3.UP,0.3),Vector3(0.0,0.0,-1.6))
	var shape := {"id":"z","transform":t,"shape":capsule}
	selector.bodies = [shape,shape.merged({"id":"a"},true)]
	var aim := {"origin":Vector3.ZERO,"forward":Vector3.FORWARD}
	var p := {"eligibility":["enemy"],"reach":2.25,"radius":0.28,"samples":[{"yaw":0,"pitch":0,"frame":0},{"yaw":7,"pitch":0,"frame":2}]}
	var first := selector.contact("test",aim,p,0)
	check("clear nearest, component and sample ties",["a",0,1],[first.contact.component,first.contact.sample,selector.rays.size()])
	check("both sets of nine rings",576,selector._surface.size())
	var initial := selector.rays.duplicate()
	selector.rays.clear(); selector.blocked = 4
	var next := selector.contact("test",aim,p,0)
	check("four classified obstructions then one exposed witness",[true,5,initial[0],next.contact.point],[next.found,selector.rays.size(),selector.rays[0],selector.rays[4]])
	var prefix := selector.rays.duplicate()
	selector.rays.clear(); selector.blocked = 10000
	check("solid wall ends in a miss",false,selector.contact("test",aim,p,0).found)
	check("blocked and partial traversal agree",prefix,selector.rays.slice(0,5))
	var sorted := true
	for i in range(1,selector.rays.size()):
		if selector.rays[i].length() < selector.rays[i-1].length(): sorted = false
	check("nearest first across both components",true,sorted)
	selector.rays.clear(); selector.blocked = 0
	selector.bodies = [shape]
	shape.transform.origin = Vector3(0.43,0,-1.6)
	capsule.radius = 0.08
	check("changed geometry misses earlier sample",false,selector.contact("test",aim,p,0).found)
	p.samples[1].yaw = -7
	var later := selector.contact("test",aim,p,2)
	check("authored later sample hits",[true,1],[later.found,later.get("contact",{}).get("sample")])
	shape.transform.origin = Vector3(0,0,-4)
	check("moved out of reach",false,selector.contact("test",aim,p,2).found)
	selector.retire()
	check("shape preparation released",0,selector._surface.size())
	return true

const Course = preload("res://tests/player_contact_course.gd")

class NativeWorld extends Course.World:
	func contact_context(r: Dictionary) -> Dictionary:
		return {"ok":true,"context":r.context,"synchronized":true,"space":scene.get_world_3d().direct_space_state,"exclude":[]}

func geometry() -> bool:
	var scene := Course.new()
	root.add_child(scene); scene.reset()
	var world := NativeWorld.new(core,core,scene,scene)
	world.scene = scene
	var selector := preload("res://scripts/combat/player_contacts.gd").new()
	if not selector.bind(SCOPE,world).ok: return false
	var aim := {"origin":Vector3.ZERO,"forward":Vector3.FORWARD,"context":{"fixture":1}}
	var p := {"eligibility":["enemy"],"reach":2.25,"radius":0.25,"samples":[{"yaw":0,"pitch":0,"frame":0}],"cap":0,"blocking":{"closed":true,"open":false,"moving":false}}
	scene.add_target("gap",Vector3(0,0,-1.8),0.4)
	scene.add_surface("bar",Vector3(0,0,-0.8),Vector3(0.07,3,0.1))
	await physics_frame; await physics_frame
	var through: Dictionary = selector.acquire(aim,p)
	check("blocked middle leaves an exposed edge",true,through.ok and through.initial.size() == 1 and absf(through.initial[0].point.x) > 0.07)
	scene.add_surface("wall",Vector3(0,0,-0.7),Vector3(3,3,0.08))
	await physics_frame; await physics_frame
	var wall: Dictionary = selector.acquire(aim,p)
	check("new wall stops all rays",true,wall.ok and wall.initial.is_empty() and wall.central.target == "wall")
	scene.reset()
	var sphere := SphereShape3D.new(); sphere.radius = 0.31
	var box := BoxShape3D.new(); box.size = Vector3(1.0,1.0,0.6)
	scene.primitive_target("sphere",Vector3(0,0,-2.55),sphere)
	scene.primitive_target("box",Vector3(0.5,0,-1.3),box)
	scene.reverse_roster = true
	await physics_frame; await physics_frame
	var fresh: Dictionary = selector.acquire(aim,p)
	check("new shapes keep nearest order",["box","sphere"],fresh.initial.map(func(v): return v.actor))
	p.cap = 1
	check("authored cap follows full selection","box",selector.acquire(aim,p).initial[0].actor)
	selector.retire()
	scene.free()
	return true

class Resources extends RefCounted:
	var media: RefCounted:
		get: return self
	var definitions: RefCounted:
		get: return self
	var ready := false
	var attempts := 0
	func query(_domain: String, _path: String, id: String) -> Dictionary:
		return {"ok":true,"record":{"identity":{"record":id},"value":{"kind":"model","model":"monster"}}}
	func export_resource(_provider: String, key: String, _kind: String) -> Dictionary:
		attempts += 1
		if not ready and key == "last": return {"ok":false,"kind":"missing-frame"}
		return {"ok":true,"resource":{"image":Image.create(4,4,false,Image.FORMAT_RGBA8)}}

func effects() -> bool:
	var feedback := preload("res://scripts/av/combat_feedback.gd").new()
	var resources := Resources.new()
	feedback.core = core; feedback.providers = resources; feedback._scope = SCOPE
	var p := {"record":-1,"required":true,"images":[{"provider":"new","key":"first"},{"provider":"new","key":"last"}]}
	feedback._policy = {"models":{"monster":"custom"},"profiles":{"custom":{"blood":p}}}
	feedback.prepare_resident_effects(SCOPE,["a","b"])
	check("no partial animation, diagnostics or hold during entry",[2,{},0,{}],[resources.attempts,feedback._blood_frames,feedback._required_hold,feedback.diagnostics])
	feedback._spawn_blood("actual",p,Vector3.ZERO)
	check("required failure only on actual contact",true,feedback._required_hold != 0 and feedback.diagnostics.has("required-recovery"))
	resources.ready = true
	check("over preparation budget stays lazy",false,feedback._load_blood(p,16).ok)
	check("on-demand load still works",2,feedback._load_blood(p).frames.size())
	feedback.prepare_resident_effects(SCOPE,["a","b"])
	check("complete retry deduplicates source",1,feedback._blood_frames.size())
	feedback.retire(SCOPE)
	check("retire releases preparation and hold",[{},0],[feedback._blood_frames,feedback._required_hold])
	feedback.free()
	return true

func run() -> void:
	core._state.merge({"session":SCOPE,"status":"alive","ready":true},true)
	core._snapshot_view = {}; core.gates.session = SCOPE; core.gates.ready = true
	core.player_actor = "player"
	core.actors._actors.player = {"record":{"session":SCOPE,"content":1,"revision":1,"current":{"health":20,"fatigue":30}},"derived":{"limits":{},"units":{}}}
	core.physical._scope = SCOPE; core.physical._provider = weakref(self)
	check("completed equipment checks",true,equipment())
	if failures.is_empty(): check("completed contact checks",true,contact())
	if failures.is_empty(): check("completed geometry checks",true,await geometry())
	if failures.is_empty(): check("completed feedback checks",true,effects())
	core.dispose()
	print(JSON.stringify({"suite":"player-hit-preparation","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

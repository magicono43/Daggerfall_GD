extends SceneTree
## Current visual identity reuse must invalidate on owner/CORE changes, remains,
## explicit retry and an owner change during the scan. Poses are never reused.
var checks := 0
var failures := []
class Definitions extends RefCounted:
	var content := 1
	func content_ticket() -> int: return content
class Actors extends RefCounted:
	var definitions := Definitions.new()
class Gates extends RefCounted:
	var safe := true
class Remains extends RefCounted:
	signal changed(fact: Dictionary)
	var active := false
	func current(_scope: String, _actor: String) -> bool: return active
class NPCs extends RefCounted:
	var revision := 1
	var reads := 0
	var change_during_read := false
	var during_read: Callable
	var binding := {"ok":true,"actor":"enemy","profile":"none"}
	func visual_stamp(scope: String) -> Dictionary: return {"scope":scope,"revision":revision}
	func visual_roster(_scope: String) -> Dictionary:
		reads += 1
		if change_during_read: revision += 1; change_during_read = false
		if during_read.is_valid():
			var callback := during_read; during_read = Callable(); callback.call()
		return {}
	func visual_actor(_scope: String, _actor: String) -> Dictionary: return binding.duplicate(true)
class Owners extends RefCounted:
	var actors := Actors.new()
	var gates := Gates.new()
	var corpses := Remains.new()
	var enemies := NPCs.new()
	var version := 1
	var held := false
	func snapshot() -> Dictionary: return {"ready":true,"session":"course","version":version}
	func busy() -> bool: return held
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func run() -> void:
	var owner := Owners.new()
	var npc := preload("res://scripts/npc/enemy_construction.gd").new(owner)
	var stamp: Dictionary = npc.visual_stamp("course")
	check("wrong scope cannot provide a stamp",{},npc.visual_stamp("other"))
	stamp.revision = 99
	check("stamp is detached",0,npc.visual_stamp("course").revision)
	var before: Dictionary = npc.visual_stamp("course")
	owner.version += 1
	check("CORE state transition changes stamp",true,before != npc.visual_stamp("course"))
	before = npc.visual_stamp("course"); owner.gates.safe = false
	check("recovery safety change changes stamp",true,before != npc.visual_stamp("course"))
	before = npc.visual_stamp("course"); owner.held = true
	check("CORE operation change changes stamp",true,before != npc.visual_stamp("course"))
	before = npc.visual_stamp("course"); owner.actors.definitions.content += 1
	check("content replacement changes stamp",true,before != npc.visual_stamp("course"))
	var visuals := preload("res://scripts/av/enemy_visuals.gd").new()
	visuals.core = owner; visuals._scope = "course"
	owner.corpses.changed.connect(visuals._corpse_changed)
	var pending := Node3D.new(); visuals.add_child(pending)
	visuals.instances.enemy = {"binding":owner.enemies.binding.duplicate(true),"root":pending}
	visuals.synchronize(); visuals.synchronize()
	check("unchanged visual setup needs one directory scan",1,owner.enemies.reads)
	check("pending defeated visual remains present",true,visuals.instances.has("enemy"))
	owner.enemies.revision += 1; visuals.synchronize()
	check("changed owner generation rescans",2,owner.enemies.reads)
	owner.corpses.active = true; owner.corpses.changed.emit({"actor":"enemy"}); visuals.synchronize()
	check("current corpse invalidates shortcut",3,owner.enemies.reads)
	check("corpse removes old visual",false,visuals.instances.has("enemy"))
	visuals.retry(); visuals.synchronize()
	check("explicit retry invalidates shortcut",4,owner.enemies.reads)
	owner.enemies.revision += 1; owner.enemies.change_during_read = true; visuals.synchronize()
	check("mid-scan owner change cannot publish a stale shortcut",true,visuals._binding_stamp != owner.enemies.visual_stamp("course"))
	visuals.synchronize()
	check("fresh subsequent scan publishes current shortcut",owner.enemies.visual_stamp("course"),visuals._binding_stamp)
	visuals.retry()
	owner.enemies.during_read = func(): owner.corpses.changed.emit({"actor":"enemy"})
	visuals.synchronize()
	check("mid-scan corpse callback cannot publish a stale shortcut",{},visuals._binding_stamp)
	visuals.synchronize()
	check("scan after corpse callback publishes current shortcut",owner.enemies.visual_stamp("course"),visuals._binding_stamp)
	visuals.retire_scope("course")
	check("retirement releases current stamp",{},visuals._binding_stamp)
	visuals.free()
	print(JSON.stringify({"suite":"enemy-visual-revision","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

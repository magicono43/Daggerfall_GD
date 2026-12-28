extends SceneTree
## Purpose/lifetime boundary: full blockers batch pure MOVE reads; early tactical
## queries read only their actors. Overrides and callback freshness stay live.
const Geometry = preload("res://scripts/combat/magic_contact_world.gd")
var checks := 0
var failures := []
class Player extends RefCounted:
	var position := Vector3(0,1,-10)
	var ready := true
	var reads := 0
	func prepared_player_queries() -> bool: return true
	func ground_context(_scope: String) -> Dictionary: return {"ok":ready,"ticket":{"id":1}}
	func sensory_pose(_scope: String, _ticket: Dictionary) -> Dictionary:
		reads += 1
		return NPCPlacement.pose(position)
class NPCPlacement extends RefCounted:
	var points := {}
	var bulk := true
	var point_reads := 0
	var batch_reads := 0
	var missing := ""
	func prepared_contact_queries() -> bool: return bulk
	static func pose(position: Vector3) -> Dictionary: return {"ok":true,"position":position,"eye":position+Vector3.UP*0.63,"forward":Vector3.FORWARD,"shape":{"radius":0.3,"height":1.8},"rid":RID()}
	func sensory_pose(_scope: String, actor: String, _ticket: Dictionary) -> Dictionary:
		point_reads += 1
		return pose(points[actor]) if actor != missing else {"ok":false}
	func sensory_poses(_scope: String, requested: Dictionary) -> Dictionary:
		batch_reads += 1
		var out := {}
		for actor: String in requested:
			if actor != missing: out[actor] = pose(points[actor])
		return out
class NPCs extends RefCounted:
	var placement := NPCPlacement.new()
	var roster_reads := 0
	func sensory_roster(_scope: String) -> Array: roster_reads += 1; return placement.points.keys()
	func sensory_actor(_scope: String, actor: String, _readonly := false) -> Dictionary: return {"ok":placement.points.has(actor)}
class Assembly extends RefCounted:
	var space: PhysicsDirectSpaceState3D
	func placement_space(_ticket: Dictionary) -> PhysicsDirectSpaceState3D: return space
class Casting extends RefCounted:
	signal started(event: Dictionary)
	signal released(event: Dictionary)
	var world: RefCounted
	func delivery_policy(_spell := "") -> Dictionary: return {"speed":10.0,"radius":0.1,"touch_radius":0.1,"touch_reach":3.0,"area_radius":4.0}
class Sense extends RefCounted:
	var enhanced := false
	var callback: Callable
	func spell_observation(_scope: String, _actor: String, _target: String) -> Dictionary:
		if callback.is_valid(): callback.call()
		return {"ok":true,"eligible":true,"velocity":Vector3.ZERO}
	func visible_ally(_scope: String, _actor: String, _other: String) -> Dictionary: return {"ok":true,"ally":false,"visible":false}
class Core extends RefCounted:
	var player_actor := "player"
	var enemies := NPCs.new()
	var casting := Casting.new()
	var sensing := Sense.new()
	func snapshot() -> Dictionary: return {"session":"course","ready":true}
class Shell extends RefCounted:
	var core := Core.new()
	var placement := Player.new()
	var dungeon_assembly := Assembly.new()
class CustomWorld extends "res://scripts/combat/magic_contact_world.gd":
	var calls := 0
	func context() -> Dictionary: calls += 1; return super.context()
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func _init() -> void: call_deferred("run")
func reset(shell: Shell) -> void:
	shell.core.enemies.roster_reads = 0; shell.core.enemies.placement.point_reads = 0; shell.core.enemies.placement.batch_reads = 0; shell.placement.reads = 0
func run() -> void:
	var holder := Node3D.new(); root.add_child(holder)
	var shell := Shell.new(); shell.dungeon_assembly.space = holder.get_world_3d().direct_space_state
	for i in 42: shell.core.enemies.placement.points["npc-"+str(i)] = Vector3.ZERO+Vector3.UP if i == 0 else Vector3(50+i,1,50)
	var world := Geometry.new(shell); shell.core.casting.world = world
	var full := world.context()
	check("full current composition includes player and 42 NPCs",43,full.poses.size())
	check("one explicit MOVE batch",1,shell.core.enemies.placement.batch_reads)
	check("batch avoids individual actor space resolutions",0,shell.core.enemies.placement.point_reads)
	check("each full current blocker remains excluded from world-only sweep",43,full.exclude.size())
	shell.core.enemies.placement.bulk = false; reset(shell)
	var legacy := world.context()
	check("non-opted provider keeps all individual reads",42,shell.core.enemies.placement.point_reads)
	check("batch and individual current facts agree",legacy.poses,full.poses)
	shell.core.enemies.placement.bulk = true; shell.core.enemies.placement.missing = "npc-41"
	check("missing required batch pose fails explicitly",false,world.context().ok)
	shell.core.enemies.placement.missing = ""; shell.placement.ready = false
	check("retired player/geometry context fails explicitly",false,world.context().ok)
	shell.placement.ready = true; reset(shell)
	var tactics := preload("res://scripts/npc/spellcasting.gd").new(shell.core); tactics._scope = "course"
	var policy := {"ranged":{"minimum":6.0,"maximum":51.2,"yaw":22.5},"close":{"yaw":90.0},"lead":{"enabled":false},"ally_risk":"visible-blocker"}
	check("stock composition opts into pure tactical queries",true,world.prepared_tactical_queries())
	check("self aim stays eligible",true,tactics._aim("npc-0","npc-0","self",{},policy).eligible)
	check("self aim does not query full roster",0,shell.core.enemies.roster_reads)
	check("self aim reads one actual actor",1,shell.core.enemies.placement.point_reads)
	reset(shell); shell.placement.position = Vector3(0,1,-2)
	check("out-of-range ranged aim remains ineligible",false,tactics._aim("npc-0","player","ranged",{},policy).eligible)
	check("range rejection does not query unrelated blockers",0,shell.core.enemies.roster_reads)
	reset(shell); shell.placement.position = Vector3(0,1,-10)
	check("qualified ranged lane remains eligible",true,tactics._aim("npc-0","player","ranged",{},policy).eligible)
	check("qualified lane collects all current blockers once",1,shell.core.enemies.roster_reads)
	reset(shell)
	shell.core.sensing.callback = func(): shell.placement.position = Vector3(0,1,-60)
	check("pose mutation during observation cannot reuse earlier range",false,tactics._aim("npc-0","player","ranged",{},policy).eligible)
	check("callback retirement does not build a stale lane",0,shell.core.enemies.roster_reads)
	shell.core.sensing.callback = Callable(); shell.placement.position = Vector3(0,1,-1.5); reset(shell)
	check("actual close contact remains eligible",true,tactics._aim("npc-0","player","close",{"target":"touch"},policy).eligible)
	check("close contact constructs one complete contact view",1,shell.core.enemies.roster_reads)
	var custom := CustomWorld.new(shell); shell.core.casting.world = custom; reset(shell)
	check("derived world is not silently opted into new queries",false,custom.prepared_tactical_queries())
	check("custom self query preserves ordinary dispatch",true,tactics._aim("npc-0","npc-0","self",{},policy).eligible)
	check("custom full context override called",1,custom.calls)
	check("custom self query retains complete roster",1,shell.core.enemies.roster_reads)
	var rules = preload("res://scripts/data/spell_delivery.gd")
	for bad: Dictionary in [{"speed":0},{"radius":NAN},{"lifetime_ms":1.1},{"pierce":17},{"turn_degrees":INF},{"pass":["self"]},{"shape":"unbounded"},{"recipients":["enemy","enemy"]}]:
		check("reject "+str(bad),true,rules.check(bad)!="")
	var p := {"shape":"sphere","area_radius":2,"caster":true,"recipients":["self"],"field":{"entry":false,"pulse_ms":100,"duration_ms":200,"cooldown_ms":0,"anchor":"fixed","loss":"freeze","stack":"replace"}}
	check("legal grid","",rules.check(p))
	for interval in [-1,0,50,130,200]:
		p.field.pulse_ms = interval
		check("invalid cadence "+str(interval),true,rules.check(p)!="")
	for bad: Dictionary in [{"pierce":1,"turn_degrees":10},{"effects":{"unknown":["enemy"]}},{"area_radius":3},{"distribution":"split"},{"touch_reach":1}]:
		check("conflict "+str(bad),true,rules.compatible(bad,{"target":"projectile","effects":[]},{})!="")
	holder.free(); shell.core.casting.world = null
	print(JSON.stringify({"suite":"magic-contact-queries","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

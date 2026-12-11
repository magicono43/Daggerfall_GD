extends SceneTree
## Actual tactical loop and membership admission; controlled pure assignments.
const Spells = preload("res://scripts/npc/spellcasting.gd")
var checks := 0
var failures := []
class Casting extends RefCounted:
	signal started(event: Dictionary)
	signal released(event: Dictionary)
class Enemies extends RefCounted:
	var pure := true
	var alive := {"rat":true,"bat":true,"new":true}
	var reads := []
	var assignments := 0
	var on_read: Callable
	func _prepared_residency_queries(_core: RefCounted) -> bool: return pure
	func sensory_members(_scope: String, requested: Array) -> Array: return requested.filter(func(actor: String): return alive.get(actor,false))
	func sensory_actor(_scope: String, actor: String, _readonly := false) -> Dictionary:
		reads.append(actor)
		if on_read.is_valid(): on_read.call(actor)
		return {"ok":alive.get(actor,false)}
	func spell_assignment(_scope: String, _actor: String) -> Dictionary:
		assignments += 1
		return {"ok":true,"policy":"none"}
class Calendar extends RefCounted:
	func ordinary_interval_settled(_packet: Dictionary) -> bool: return true
class Relevance extends RefCounted:
	var actors := ["rat","bat"]
	func scheduled(_scope: String, _packet: Dictionary) -> Array: return actors.duplicate()
class Sense extends RefCounted:
	var _last_packet := {"session":"course","interval":1,"elapsed_ns":16666667}
	var relevance := Relevance.new()
class Core extends RefCounted:
	var casting := Casting.new()
	var enemies := Enemies.new()
	var sensing := Sense.new()
	var calendar := Calendar.new()
	var provider := RefCounted.new()
	func snapshot() -> Dictionary: return {"session":"course","ready":true}
	func busy() -> bool: return false
	func calendar_interval_current(_packet: Dictionary) -> bool: return true
class CustomSpells extends Spells: pass
func _init() -> void: call_deferred("run")
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func interval(spells: RefCounted, actors: Array) -> Dictionary:
	spells._scope = "course"; spells._operation = {"actors":actors,"index":0}
	return spells._run()
func run() -> void:
	var core := Core.new(); var spells := Spells.new(core)
	spells._provider = weakref(core.provider); spells._bindings = {"rat":{"ok":true,"policy":"none"},"bat":{"ok":true,"policy":"none"}}
	spells.measure_updates = true
	check("pure disabled assignments settle without tactical work",true,interval(spells,["rat","bat"]).ok)
	check("no repeated unused per-actor availability packets",[],core.enemies.reads)
	check("disabled assignments make no cadence or intent state",{},spells._states)
	check("latest diagnostic identifies disabled skip",[true,true],[spells.update_measurements.rat.skipped,spells.update_measurements.bat.skipped])
	core.enemies.pure = false
	check("custom query owner retains original loop",true,interval(spells,["rat","bat"]).ok)
	check("custom owner gets both fresh availability queries",["rat","rat","bat","bat"],core.enemies.reads)
	core.enemies.reads.clear(); core.enemies.pure = true
	var custom := CustomSpells.new(core); custom._bindings = spells._bindings.duplicate(true)
	check("derived tactical owner retains original loop",true,interval(custom,["rat","bat"]).ok)
	check("derived tactical owner is not implicitly opted in",["rat","rat","bat","bat"],core.enemies.reads)
	core.enemies.reads.clear()
	check("unknown assignment uses real admission",true,interval(spells,["new"]).ok)
	check("first use reads current availability twice",["new","new"],core.enemies.reads)
	check("first use resolves its actual published assignment",1,core.enemies.assignments)
	core.enemies.reads.clear(); interval(spells,["new"])
	check("next interval can use the immutable disabled assignment",[],core.enemies.reads)
	for pending: String in ["state","claim","decision"]:
		if pending == "state": spells._states.rat = {"intent":{}}
		elif pending == "claim": spells._claims.rat = true
		else: spells._decision = {"actor":"rat"}
		core.enemies.reads.clear(); interval(spells,["rat"])
		check("unfinished "+pending+" keeps full current checks",["rat","rat"],core.enemies.reads)
		spells._states.clear(); spells._claims.clear(); spells._decision.clear()
	core.enemies.alive.rat = false; core.enemies.reads.clear()
	check("ordinary interval prunes a disabled actor that became unavailable",true,spells.advance(core.sensing._last_packet).ok)
	check("unavailable assignment is released before the optional skip",false,spells._bindings.has("rat"))
	check("stale scheduled actor cannot use the old disabled proof",["rat"],core.enemies.reads)
	spells._bindings.bat = {"ok":true,"policy":"none"}; core.enemies.alive.bat = false
	core.enemies.reads.clear()
	core.enemies.on_read = func(actor: String):
		if actor == "missing": spells.actor_unavailable("course","bat")
	check("a prior callback can retire the next assignment",true,interval(spells,["missing","bat"]).ok)
	check("removed later binding receives fresh failure checks",["missing","bat"],core.enemies.reads)
	check("retired assignment stays released",false,spells._bindings.has("bat"))
	core.enemies.on_read = Callable()
	spells.retire_scope("course")
	check("session retirement releases disabled bindings and diagnostics",[{},{}],[spells._bindings,spells.update_measurements])
	print(JSON.stringify({"suite":"npc-disabled-spell-queries","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

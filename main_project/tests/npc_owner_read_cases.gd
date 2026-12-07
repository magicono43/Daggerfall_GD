extends "res://tests/stealth_lifetime_cases.gd"
class MovingRoster extends Roster:
	var reads := 0
	func movement_actor(scope: String, actor: String, _dimensions_only := false) -> Dictionary:
		reads += 1
		return sensory_actor(scope,actor).merged({"body":{"radius":0.3,"height":0.85},"movement":"stock","level":1},true)
class GeometryView extends "res://scripts/loc/dungeon_assembly.gd":
	var valid := true
	func _view(ticket: Dictionary) -> Dictionary:
		return {"actor_environment":{"water":"dry","bounds":{"minimum":[-2,-3,-4],"maximum":[5,6,7]},"provenance":{"source":"controlled qualified LOC view"}}} if valid and ticket == {"id":1} else {}
func run() -> void:
	setup("reads")
	core.actors._actors["watch-a"].record.progression.actual_level = 7
	var vital: Dictionary = core.actors.perception_capabilities("reads","watch-a")
	var compact: Dictionary = core.actors.movement_capabilities("reads","watch-a")
	check("compact CHAR read preserves current living/definition facts",[vital.living,vital.content,vital.revision],[compact.living,compact.content,compact.revision])
	check("compact CHAR read uses actual progression",7,compact.level)
	core.actors._actors["watch-a"].record.progression.actual_level = 8
	check("next CHAR query sees a changed actual level",8,core.actors.movement_capabilities("reads","watch-a").level)
	core.actors._actors["watch-a"].record.progression.actual_level = "bad"
	check("malformed progression still rejects",false,core.actors.movement_capabilities("reads","watch-a").ok)
	core.actors._actors["watch-a"].record.progression.actual_level = 8
	check("stale scope still rejects",false,core.actors.movement_capabilities("old","watch-a").ok)
	core.actors._actors["watch-a"].record.content = 2
	check("stale definitions still reject",false,core.actors.movement_capabilities("reads","watch-a").ok)
	core.actors._actors["watch-a"].record.content = 1
	var roster := MovingRoster.new(); core.enemies = roster
	var read: Dictionary = sensing.movement_read("reads","watch-a")
	check("movement bundle preserves the ordinary current intent",sensing.movement_intent("reads","watch-a"),read.intent)
	check("movement bundle obtains one NPC binding",1,roster.reads)
	check("movement bundle has current CHAR level rather than old assignment",8,read.vital.level)
	core.actors._actors["watch-a"].record.current.health = 0
	read = sensing.movement_read("reads","watch-a")
	check("dead actor supplies no movement intent",[false,false],[read.vital.living,read.intent.ok])
	core.world._state = {"layout":"room"}; core.world._ticket = {"id":1}
	check("WORLD identity point read agrees with current layout",true,core.world.layout_ticket_matches("room",{"id":1}))
	check("WORLD point read rejects another binding",false,core.world.layout_ticket_matches("room",{"id":2}))
	core.world._state.clear()
	check("WORLD point read rejects a retired layout",false,core.world.layout_ticket_matches("room",{"id":1}))
	var geometry := GeometryView.new()
	var full := geometry.actor_environment({"id":1}); var narrow := geometry.actor_environment_facts({"id":1})
	check("compact LOC read preserves exact environment facts",[full.ok,full.water,full.bounds],[narrow.ok,narrow.water,narrow.bounds])
	check("compact LOC read omits copied ticket and provenance",["ok","water","bounds"],narrow.keys())
	geometry.valid = false
	check("next LOC read rejects retired geometry",false,geometry.actor_environment_facts({"id":1}).ok)
	geometry.free(); drop()
	await process_frame
	print(JSON.stringify({"suite":"npc-owner-reads","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

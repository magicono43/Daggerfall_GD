extends SceneTree
## One pure pair snapshot must preserve continuous observations and existing
## decision clocks. Unsupported providers/target domains use ordinary callbacks.
var checks := 0
var failures := []
class Core extends RefCounted:
	var player_actor := "player"
class Sense extends "res://scripts/npc/sensing.gd":
	var allowed := true
	var visible := true
	var acoustic := false
	var malformed := ""
	var reads := []
	var geometry_reads := 0
	var change_domain := false
	func _actor(actor: String) -> Dictionary:
		return {"ok":true,"player":actor == "player","layout_ticket":{"id":1},"team":"enemy"}
	func formula_operation_current(_op: Dictionary) -> bool: return true
	func _geometry(_a: String, _b: String, _observation_only := false, _read: Variant = null) -> Dictionary:
		geometry_reads += 1
		return {"ok":true,"distance":100.0,"visible":visible,"acoustic":acoustic,"clue_clear":visible,"position":Vector3(4+geometry_reads,0,0),"ticket":{"id":1}}
	func _call(method: String, _request: Dictionary) -> Dictionary:
		reads.append(method)
		var relation := {"ok":true,"allowed":allowed,"hostile":true,"ally":false,"suppressed_observer":false,"suppressed_target":false,"protection":false,"quest_allowed":true,"provenance":"controlled pure facts"}
		var context := {"ok":true,"active":true,"speed_fraction":1.0,"invisibility":false,"chameleon":false,"shadow":false,"counter":false,"alternate":"none","noise":true,"dungeon":"room","provenance":"controlled pure facts"}
		if malformed == "relation": relation.erase("ok")
		if malformed == "context": context.ok = "true"
		if method == "perception_relation": return relation
		if method == "perception_context": return context
		if change_domain: _retaliation.observer = {"other":{}}
		return {"ok":true,"relation":relation,"context":context}
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func make_sense(core: Core) -> Sense:
	var s := Sense.new(core); s._scope = "course"; s._paired_perception = true
	s._bounded_candidates = true; s._candidate_targets = ["player"]
	s._policy = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	s._profiles.observer = s._policy
	return s
func ordinary(s: Sense, reassess: bool) -> Dictionary:
	var invalidated := s._invalidate_targets(["observer"])
	if not invalidated.ok: return invalidated
	var eligible := s._eligibility("observer","player")
	if not eligible.ok: return eligible
	if not eligible.eligible: s._targets.erase("observer"); return {"ok":true}
	var g := s._geometry("observer","player",true); g.hostile = eligible.hostile
	if s._targets.get("observer","") != "player":
		var track := s._track("observer","player"); track.visual_sequence = false; track.previous_visual = {}
	s._targets.observer = "player"
	var r := s._observe("observer","player",g,1)
	if reassess: s._next_reassessment.observer = s._elapsed+int(s._policy.reassessment_ns)
	return r
func _init() -> void: call_deferred("run")
func run() -> void:
	var core := Core.new(); var paired := make_sense(core); var legacy := make_sense(core)
	check("declared single target can pair",true,paired._can_pair("observer"))
	for i in 6:
		for s: Sense in [paired,legacy]:
			s._elapsed += 16666667
			s.visible = i != 2 and i != 3; s.acoustic = i == 2; s.allowed = i != 4
		var reassess: bool = i in [0,4]
		check("paired interval succeeds "+str(i),true,paired._observe_pair("observer",1,reassess).ok)
		check("ordinary interval succeeds "+str(i),true,ordinary(legacy,reassess).ok)
		check("complete observations and memory agree "+str(i),legacy._tracks,paired._tracks)
		check("current targets agree "+str(i),legacy._targets,paired._targets)
		check("timed reassessment cursor agrees "+str(i),legacy._next_reassessment,paired._next_reassessment)
	check("continuous geometry sampled on every eligible interval",5,paired.geometry_reads)
	check("one provider call per interval",6,paired.reads.size())
	check("ordinary path needs more provider calls",true,legacy.reads.size() > paired.reads.size())
	paired._retaliation.observer = {"other":{}}
	check("retaliation outside domain keeps ordinary path",false,paired._can_pair("observer"))
	paired._retaliation.clear(); paired._candidate_targets.append("other")
	check("broader mod domain keeps ordinary path",false,paired._can_pair("observer"))
	paired._candidate_targets = ["player"]; paired._paired_perception = false
	check("provider opt-out keeps ordinary path",false,paired._can_pair("observer"))
	paired._paired_perception = true; paired.malformed = "relation"
	check("missing nested relation flag rejects",false,paired._observe_pair("observer",1,false).ok)
	paired.malformed = "context"
	check("nonboolean nested context flag rejects",false,paired._observe_pair("observer",1,false).ok)
	paired.malformed = ""; paired.change_domain = true
	check("changed target domain during pure callback cannot use stale facts","perception_pair_changed",paired._observe_pair("observer",1,false).kind)
	print(JSON.stringify({"suite":"npc-pair-sensing","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

extends SceneTree
const V = preload("res://scripts/data/first_person_visuals.gd")
const Registry = preload("res://scripts/data/definition_registry.gd")
const Physical = preload("res://scripts/data/physical_combat.gd")
const Rule = preload("res://scripts/rule/physical_hit.gd")
var checks: Array = []
class FaultAdapter:
	extends RefCounted
	var mode := "record-error"
	func declaration() -> Dictionary: return {"id":"guard-probe","domain":"guard.probe","reference_domains":["guard.probe"],"operations":["add"],"required_resources":["probe"]}
	func patch_record(_previous: Dictionary, value: Dictionary) -> Dictionary: return {"ok":true,"value":value}
	func bundled_contributions() -> Array: return [{"file":"probe.json","bytes":JSON.stringify({"domain":"guard.probe","path":"probe","operation":"add","entries":[{"id":"sample","value":{}}]}).to_utf8_buffer()}]
	func validate_record(_id: String, _v: Dictionary) -> Variant:
		if mode == "record-error": push_error("CONTROLLED_MOD_RECORD_VALIDATOR_FAILURE")
		return false if mode == "record-type" else ""
	func validate_references(_resources: Dictionary) -> Variant:
		if mode == "reference-error": push_error("CONTROLLED_MOD_REFERENCE_VALIDATOR_FAILURE")
		return false if mode == "reference-type" else []
class GuardRegistry:
	extends Registry
	func collect_loose(_storage: StartupStorageAdapter, _root: String, _relative := "") -> Dictionary: return {"ok":true,"files":[]}
class EmptyMods:
	extends RefCounted
	var adapter: StartupStorageAdapter
	var root := "controlled-empty-mod-root"
	var revision := 1
	var selected := "guard"
	func planning_input() -> Dictionary: return {}
	func available() -> Dictionary: return {}
	func validate_dependencies() -> Dictionary: return {"ok":true,"order":[]}
func check(name: String, expected: Variant, actual: Variant) -> void: checks.append({"name":name,"expected":expected,"actual":actual})
func _initialize() -> void:
	var visual: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/first_person.json")).entries[0].value
	var data := V.new()
	check("legacy stock visual schema","",data.validate_record("stock",visual))
	for value in [false,7,"invalid",[],null]:
		for reverse in [false,true]:
			var bad := visual.duplicate(true); var p: Dictionary = bad.profiles.dagger.duplicate(true); p.fallback = "target"
			bad.sources = {"natural":"broken"}; bad.profiles = {"target":value,"broken":p} if reverse else {"broken":p,"target":value}
			var registry := Registry.new(); registry.register_adapter(data,"",[])
			var applied := registry.apply_contribution({},JSON.stringify({"domain":V.DOMAIN,"path":"profiles","operation":"add","entries":[{"id":"stock","value":bad}]}).to_utf8_buffer(),{"provider":"unit.fixture","file":"visual.json"})
			check("scalar fallback rejects %s %s" % [typeof(value),reverse],false,applied.ok)
	var extended := visual.duplicate(true)
	var p: Dictionary = extended.profiles.dagger
	var alignment := {}; var offset := {}
	for index in V.CLASSIC_DIRECTIONS.size(): alignment[V.CLASSIC_DIRECTIONS[index]] = p.alignment[index]; offset[V.CLASSIC_DIRECTIONS[index]] = p.offset[index]
	p.directions["up-left"] = 6; alignment["up-left"] = "center"; offset["up-left"] = 0.1
	p.alignment = alignment; p.offset = offset; p.mirror_left.append("up-left")
	check("additional classic keyed anchors accepted","",data.validate_record("stock",extended))
	var invalid := extended.duplicate(true); invalid.profiles.dagger.offset.erase("up-left")
	check("missing added anchor rejects",true,not data.validate_record("stock",invalid).is_empty())
	invalid = visual.duplicate(true); invalid.profiles.dagger.directions["up-left"] = 6
	check("added direction cannot index legacy anchor tail",true,not data.validate_record("stock",invalid).is_empty())
	var clips := {"idle":"strike","up-left":"strike"}; var sequences := {"idle":[{"provider":"unit.fixture","key":"image"}],"up-left":[{"provider":"unit.fixture","key":"image"}]}
	var model := {"kind":"model","asset":{"provider":"unit.fixture","key":"model"},"clips":clips,"fov":90,"strike":0.4,"placements":{"left":{"position":[0,0,-1],"rotation":[0,0,0],"scale":[1,1,1]},"right":{"position":[0,0,-1],"rotation":[0,0,0],"scale":[1,1,1]}},"required":false}
	check("additional model clip accepted","",V.media_profile(model))
	var sprite := {"kind":"sprite","sequences":sequences,"strike":0.4,"placements":{"left":{"anchor":[0.2,0.8],"scale":1,"mirror":false},"right":{"anchor":[0.8,0.8],"scale":1,"mirror":true}},"required":false}
	check("additional sprite sequence accepted","",V.media_profile(sprite))
	var oversized := clips.duplicate()
	for index in 65: oversized["direction-"+str(index)] = "strike"
	model.clips = oversized
	check("direction budget enforced",true,not V.media_profile(model).is_empty())
	model.clips = {"up-left":"strike"}
	check("idle binding remains required",true,not V.media_profile(model).is_empty())
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/physical.json")).entries.filter(func(e: Dictionary): return e.id == "stock")[0].value
	for preference in ["stronger-average","weapon","natural"]:
		policy.source_preference = preference
		check("declared preference "+preference,"",Physical.new().validate_record("stock",policy))
	policy.erase("source_preference")
	check("legacy physical policy remains valid","",Physical.new().validate_record("stock",policy))
	policy.source_preference = "add-a-second-hit"
	check("unsupported preference rejects",true,not Physical.new().validate_record("stock",policy).is_empty())
	check("default stronger average",true,Rule.prefer_natural([3,6],[12,12],true).natural)
	check("default ties retain weapon",false,Rule.prefer_natural([12,12],[12,12],true).natural)
	check("weapon preference keeps weaker weapon",false,Rule.prefer_natural([3,6],[12,12],true,"weapon").natural)
	check("natural preference chooses weaker natural",true,Rule.prefer_natural([12,12],[3,3],true,"natural").natural)
	check("natural policy cannot invent absent component",false,Rule.prefer_natural([12,12],[],false,"natural").natural)
	check("invalid ranges reject under weapon preference",false,Rule.prefer_natural([9,1],[3,3],true,"weapon").ok)
	check("unknown runtime preference rejects",false,Rule.prefer_natural([3,6],[12,12],true,"unknown").ok)
	var guard := GuardRegistry.new(); var adapter := FaultAdapter.new(); guard.register_adapter(adapter,"",[])
	var mods := EmptyMods.new()
	for mode in ["record-error","record-type","reference-error","reference-type","valid"]:
		adapter.mode = mode
		var result := guard.prepare(mods)
		check("registry fail-closed "+mode,mode == "valid",result.ok)
		check("registry does not publish during preparation "+mode,-1,guard.content_ticket())
	var ok := checks.all(func(c: Dictionary): return c.expected == c.actual)
	print(JSON.stringify({"ok":ok,"count":checks.size(),"checks":checks,"expected_controlled_errors":2}))
	quit(0 if ok else 1)

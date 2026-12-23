extends SceneTree
## Authored JSON and native classic records share the same integral axis enum.
const Actions = preload("res://scripts/data/mechanism_actions.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var checks := 0
var failures := []
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":str(expected),"actual":str(actual)})
func issue(axis: Variant, changed_record := false, changed_resource := false) -> String:
	var record := {"action":{"kind":8,"axis":axis}}
	var motion := {"family":"rotation","record_sha256":Hash.digest(record),"resource_sha256":"resource"}
	if changed_record: record.action.kind = 1
	return Actions.binding_reason({"motion":motion},{"record":record,"geometry_provenance":{"sha256":"changed" if changed_resource else "resource"}})
func _init() -> void:
	for axis in range(1,7):
		check("classic integral axis "+str(axis),"",issue(axis))
		var translation := {"action":{"kind":1,"axis":axis}}
		var spec := {"motion":{"family":"translation","axis":Actions.DISPLACEMENT[axis-1].map(func(n): return float(n)),
			"record_sha256":Hash.digest(translation),"resource_sha256":"mesh"}}
		var binding := {"record":translation,"geometry_provenance":{"sha256":"mesh"}}
		check("source translation "+str(axis),"",Actions.binding_reason(spec,binding))
		spec.motion.axis = Actions.DISPLACEMENT[axis%6]
		check("wrong displacement "+str(axis),"Unsupported source action/axis mapping.",Actions.binding_reason(spec,binding))
		var authored: Variant = JSON.parse_string(str(axis))
		check("JSON axis is a float "+str(axis),TYPE_FLOAT,typeof(authored))
		check("authored integral axis "+str(axis),"",issue(authored))
	for kind in range(2,8):
		check("directional distance byte "+str(kind),[2,1,4,3,6,5][kind-2],Actions.translation_axis({"kind":kind,"axis":24}))
	for invalid: Variant in [0,7,-1,1.5,"5",null]:
		check("invalid axis rejects "+str(invalid),"Unsupported source action/axis mapping.",issue(invalid))
	check("changed source guard still rejects","Required motion source/resource guard changed.",issue(5.0,true))
	check("changed resource guard still rejects","Required motion source/resource guard changed.",issue(5.0,false,true))
	print(JSON.stringify({"suite":"mechanism-action-axis","ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

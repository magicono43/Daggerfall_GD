extends RefCounted
## Trusted package-attested UI registration; never loads a mod script path.
const CONTRACT = "automap-view-v1"
const TARGETS = preload("res://scripts/ui/automap_view.gd").TARGETS
var _staged: Array = []
var _factories = {}
var _places := {}
var _sealed = false

func available_places(provider: String) -> bool:
	return provider == "stock.place-maps" or _places.has(provider)
func stage(provider: String, version: String, factory: Callable) -> Dictionary:
	if _sealed: return {"ok":false,"kind":"registration_closed"}
	if provider in ["stock.automap-v1","stock.place-maps"]: return {"ok":false,"kind":"reserved_provider","provider":provider}
	_staged.append({"provider":provider,"version":version,"factory":factory}); return {"ok":true}
func available(provider: String) -> bool: return provider == "stock.automap-v1" or _factories.has(provider)
func prepare(mods: RefCounted) -> Dictionary:
	_sealed = true
	_factories.clear()
	_places.clear()
	for entry: Dictionary in _staged:
		if not mods.formula_provider(entry.provider,entry.version).ok or available_places(entry.provider) or _factories.has(entry.provider) or not entry.factory.is_valid() or not entry.factory.is_standard() or not entry.factory.get_object() is RefCounted or entry.factory.get_bound_arguments_count() != 0 or entry.factory.get_unbound_arguments_count() != 0: return {"ok":false,"kind":"invalid_automap_view","provider":entry.provider}
		var valid = false
		for method: Dictionary in entry.factory.get_object().get_method_list():
			if method.name == entry.factory.get_method(): valid = method.args.is_empty() and method["return"].type == TYPE_OBJECT and method["return"].class_name == &"Control" and (int(method.flags)&METHOD_FLAG_VARARG) == 0
		if not valid: return {"ok":false,"kind":"invalid_automap_factory","provider":entry.provider}
		_factories[entry.provider] = entry.factory
		var probe = create(entry.provider,false,true)
		if not probe.ok: return probe
		if probe.get("places",false):
			_places[entry.provider] = entry.factory
			_factories.erase(entry.provider)
		probe.view.free()
	return {"ok":true}
func create(provider: String, places := false, staging := false) -> Dictionary:
	if not (_places.has(provider) if places else available(provider)): return {"ok":false,"kind":"unavailable_automap_view","provider":provider}
	var monitor = preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var candidate: Variant = preload("res://scripts/ui/automap_view.gd").new() if provider == "stock.automap-v1" else (_places if places else _factories)[provider].call()
	OS.remove_logger(monitor)
	if not monitor.errors.is_empty() or not candidate is Control:
		if candidate is Control and candidate.get_parent() == null and not candidate.is_inside_tree(): candidate.free()
		return {"ok":false,"kind":"invalid_automap_view","provider":provider}
	if candidate.get_parent() != null or candidate.is_inside_tree() or candidate.is_queued_for_deletion(): return {"ok":false,"kind":"automap_view_requires_fresh_instance","provider":provider}
	if places or (staging and candidate.has_method("display") and not candidate.has_method("bind")):
		return _check_places(candidate,provider,monitor)
	for method in ["bind","open","active","close","back","refresh","route","retire","capabilities"]:
		if not candidate.has_method(method): candidate.free(); return {"ok":false,"kind":"incompatible_automap_view","provider":provider}
	var expected = {"bind":[[TYPE_OBJECT],TYPE_NIL],"open":[[],TYPE_DICTIONARY],"active":[[],TYPE_BOOL],"close":[[],TYPE_NIL],"back":[[],TYPE_NIL],"refresh":[[],TYPE_NIL],"route":[[TYPE_OBJECT],TYPE_BOOL],"retire":[[TYPE_STRING],TYPE_NIL],"capabilities":[[],TYPE_DICTIONARY]}
	for method: Dictionary in candidate.get_method_list():
		if not expected.has(method.name): continue
		var signature: Array = expected[method.name]
		var types: Array = method.args.map(func(arg): return arg.type)
		if types != signature[0] or method["return"].type != signature[1] or not method.default_args.is_empty() or (int(method.flags)&METHOD_FLAG_VARARG) != 0:
			candidate.free(); return {"ok":false,"kind":"incompatible_automap_signature","provider":provider}
		if method.name in ["bind","route"] and method.args[0].class_name != (&"RefCounted" if method.name == "bind" else &"InputEvent"):
			candidate.free(); return {"ok":false,"kind":"incompatible_automap_object_argument","provider":provider}
	OS.add_logger(monitor)
	var capabilities: Variant = candidate.capabilities()
	OS.remove_logger(monitor)
	if not is_instance_valid(candidate): return {"ok":false,"kind":"invalid_automap_view","provider":provider}
	if candidate.get_parent() != null or candidate.is_inside_tree() or candidate.is_queued_for_deletion(): return {"ok":false,"kind":"automap_view_requires_fresh_instance","provider":provider}
	if not monitor.errors.is_empty() or capabilities != {"contract":CONTRACT,"targets":TARGETS}:
		candidate.free(); return {"ok":false,"kind":"incompatible_automap_targets","provider":provider}
	return {"ok":true,"view":candidate}
func _check_places(candidate: Control, provider: String, monitor: RefCounted) -> Dictionary:
	var valid := 0
	for method: Dictionary in candidate.get_method_list():
		if not method.default_args.is_empty() or int(method.flags)&METHOD_FLAG_VARARG: continue
		if method.name == &"capabilities" and method.args.is_empty() and method["return"].type == TYPE_DICTIONARY: valid |= 1
		if method.name == &"display" and method.args.size()==1 and method.args[0].type==TYPE_DICTIONARY and method["return"].type == TYPE_BOOL: valid |= 2
	if valid==3:
		OS.add_logger(monitor)
		var capabilities: Variant = candidate.capabilities()
		OS.remove_logger(monitor)
		if is_instance_valid(candidate) and candidate.get_parent()==null and not candidate.is_queued_for_deletion() and monitor.errors.is_empty() and capabilities=={"contract":"place-map-view-v1","targets":["town","region","world"]}:
			return {"ok":true,"view":candidate,"places":true}
	if is_instance_valid(candidate) and candidate.get_parent()==null: candidate.free()
	return {"ok":false,"kind":"incompatible_place_view","provider":provider}

func dispose() -> void: _staged.clear(); _factories.clear(); _places.clear()




extends RefCounted
## Trusted package-attested UI registration; never loads a mod script path.
const CONTRACT := "character-sheet-view-v1"
const TARGETS := ["name","level","gold","health","affiliations","primary","major","minor","miscellaneous","inventory","spellbook","log","history","exit","attribute/strength","attribute/intelligence","attribute/willpower","attribute/agility","attribute/endurance","attribute/personality","attribute/speed","attribute/luck","level/progress","level/requirements","level/claim","level/allocation","level/confirm","level/discard","level/defer","level/reconcile"]
var _staged: Array = []
var _factories := {}
var _sealed := false
func stage(provider: String, version: String, factory: Callable) -> Dictionary:
	if _sealed: return {"ok":false,"kind":"registration_closed"}
	_staged.append({"provider":provider,"version":version,"factory":factory}); return {"ok":true}
func available(provider: String) -> bool: return provider == "stock.character-v1" or _factories.has(provider)
func prepare(mods: RefCounted) -> Dictionary:
	_sealed = true; _factories.clear()
	for entry: Dictionary in _staged:
		if not mods.formula_provider(entry.provider,entry.version).ok or _factories.has(entry.provider) or not entry.factory.is_valid() or not entry.factory.is_standard() or not entry.factory.get_object() is RefCounted or entry.factory.get_bound_arguments_count() != 0 or entry.factory.get_unbound_arguments_count() != 0: return {"ok":false,"kind":"invalid_character_view","provider":entry.provider}
		var valid := false
		for method: Dictionary in entry.factory.get_object().get_method_list():
			if method.name == entry.factory.get_method(): valid = method.args.is_empty() and method["return"].type == TYPE_OBJECT and method["return"].class_name == &"Control" and (int(method.flags)&METHOD_FLAG_VARARG) == 0
		if not valid: return {"ok":false,"kind":"invalid_character_factory","provider":entry.provider}
		_factories[entry.provider] = entry.factory
		var probe := create(entry.provider)
		if not probe.ok: return probe
		probe.view.free()
	return {"ok":true}
func create(provider: String) -> Dictionary:
	if not available(provider): return {"ok":false,"kind":"unavailable_character_view","provider":provider}
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	OS.add_logger(monitor)
	var candidate: Variant = load("res://scripts/ui/character_sheet_view.gd").new() if provider == "stock.character-v1" else _factories[provider].call()
	OS.remove_logger(monitor)
	if not monitor.errors.is_empty() or not candidate is Control:
		if candidate is Control and candidate.get_parent() == null and not candidate.is_inside_tree(): candidate.free()
		return {"ok":false,"kind":"invalid_character_view","provider":provider}
	if candidate.get_parent() != null or candidate.is_inside_tree() or candidate.is_queued_for_deletion(): return {"ok":false,"kind":"character_view_requires_fresh_instance","provider":provider}
	for method in ["bind","open","active","close","back","refresh","route","retire","capabilities"]:
		if not candidate.has_method(method): candidate.free(); return {"ok":false,"kind":"incompatible_character_view","provider":provider}
	var expected := {"bind":[[TYPE_OBJECT],TYPE_NIL],"open":[[],TYPE_DICTIONARY],"active":[[],TYPE_BOOL],"close":[[],TYPE_NIL],"back":[[],TYPE_NIL],"refresh":[[],TYPE_NIL],"route":[[TYPE_OBJECT],TYPE_BOOL],"retire":[[TYPE_STRING],TYPE_NIL],"capabilities":[[],TYPE_DICTIONARY]}
	for method: Dictionary in candidate.get_method_list():
		if not expected.has(method.name): continue
		var signature: Array = expected[method.name]
		var types: Array = method.args.map(func(arg): return arg.type)
		if types != signature[0] or method["return"].type != signature[1] or not method.default_args.is_empty() or (int(method.flags)&METHOD_FLAG_VARARG) != 0:
			candidate.free(); return {"ok":false,"kind":"incompatible_character_signature","provider":provider}
		if method.name in ["bind","route"] and method.args[0].class_name != (&"RefCounted" if method.name == "bind" else &"InputEvent"):
			candidate.free(); return {"ok":false,"kind":"incompatible_character_object_argument","provider":provider}
	OS.add_logger(monitor)
	var capabilities: Variant = candidate.capabilities()
	OS.remove_logger(monitor)
	if not is_instance_valid(candidate): return {"ok":false,"kind":"invalid_character_view","provider":provider}
	if candidate.get_parent() != null or candidate.is_inside_tree() or candidate.is_queued_for_deletion(): return {"ok":false,"kind":"character_view_requires_fresh_instance","provider":provider}
	if not monitor.errors.is_empty() or capabilities != {"contract":CONTRACT,"targets":TARGETS}:
		candidate.free(); return {"ok":false,"kind":"incompatible_character_targets","provider":provider}
	return {"ok":true,"view":candidate}
func dispose() -> void: _staged.clear(); _factories.clear()

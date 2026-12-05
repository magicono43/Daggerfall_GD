extends RefCounted
## Trusted, package-attested whole drawing-view replacement. No script path loading.
const CONTRACT := "hud-view-v1"
const TARGETS = preload("res://scripts/data/hud_profiles.gd").TARGETS
var _staged: Array = []
var _factories := {}
var _sealed := false
func stage(provider: String, version: String, factory: Callable) -> Dictionary:
	if _sealed: return {"ok":false,"kind":"registration_closed"}
	_staged.append({"provider":provider,"version":version,"factory":factory}); return {"ok":true}
func available(provider: String) -> bool: return provider == "stock.minimal-hud-v1" or _factories.has(provider)
func prepare(mods: RefCounted) -> Dictionary:
	_sealed = true; _factories.clear()
	for entry: Dictionary in _staged:
		if not mods.formula_provider(entry.provider,entry.version).ok or _factories.has(entry.provider) or not entry.factory.is_valid() or not entry.factory.is_standard() or not entry.factory.get_object() is RefCounted or entry.factory.get_bound_arguments_count() != 0 or entry.factory.get_unbound_arguments_count() != 0: return {"ok":false,"kind":"invalid_hud_view","provider":entry.provider}
		var valid := false
		for method: Dictionary in entry.factory.get_object().get_method_list():
			if method.name == entry.factory.get_method(): valid = method.args.is_empty() and method["return"].type == TYPE_OBJECT and method["return"].class_name == &"Control" and (int(method.flags)&METHOD_FLAG_VARARG) == 0
		if not valid: return {"ok":false,"kind":"invalid_hud_factory","provider":entry.provider}
		_factories[entry.provider] = entry.factory
		var probe := create(entry.provider)
		if not probe.ok: return probe
		probe.view.free()
	return {"ok":true}
func create(provider: String) -> Dictionary:
	if not available(provider): return {"ok":false,"kind":"unavailable_hud_view","provider":provider}
	var candidate: Variant = preload("res://scripts/ui/minimal_hud_canvas.gd").new() if provider == "stock.minimal-hud-v1" else _factories[provider].call()
	if not candidate is Control: return {"ok":false,"kind":"invalid_hud_view","provider":provider}
	if candidate.get_parent() != null or candidate.is_inside_tree(): return {"ok":false,"kind":"hud_view_requires_fresh_instance","provider":provider}
	var signature := false
	for method: Dictionary in candidate.get_method_list():
		if method.name == "present": signature = method.args.size() == 1 and method.args[0].type == TYPE_DICTIONARY and method["return"].type == TYPE_NIL and method.default_args.is_empty() and (int(method.flags)&METHOD_FLAG_VARARG) == 0
	if not signature or not candidate.has_method("capabilities") or candidate.capabilities() != {"contract":CONTRACT,"targets":TARGETS}:
		candidate.free(); return {"ok":false,"kind":"incompatible_hud_targets","provider":provider}
	return {"ok":true,"view":candidate}
func dispose() -> void: _staged.clear(); _factories.clear()

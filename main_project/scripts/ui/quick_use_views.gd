extends RefCounted
## Host registrations only, attested by the selected package and version.
## No script is loaded from a DATA path. Each opening requires a fresh surface.
const Surface = preload("res://scripts/ui/quick_use_surface.gd")
const Profile = preload("res://scripts/data/quick_use_profile.gd")
const Monitor = preload("res://scripts/rule/formula_error_monitor.gd")
var _staged := []
var _factories := {}
var _sealed := false

func stage(provider: String, version: String, factory: Callable) -> Dictionary:
	if _sealed or provider == Profile.STOCK: return {"ok":false,"kind":"registration_closed"}
	_staged.append({"provider":provider,"version":version,"factory":factory})
	return {"ok":true}

func available(provider: String) -> bool:
	return provider == Profile.STOCK or _factories.has(provider)

func _valid(factory: Callable) -> bool:
	if not factory.is_valid() or not factory.is_standard() or not factory.get_object() is RefCounted or factory.get_bound_arguments_count() or factory.get_unbound_arguments_count(): return false
	for method: Dictionary in factory.get_object().get_method_list():
		if method.name == factory.get_method():
			return method.args.is_empty() and method["return"].type == TYPE_OBJECT and method["return"].class_name == &"Control" and (int(method.flags)&METHOD_FLAG_VARARG) == 0
	return false

func prepare(mods: RefCounted) -> Dictionary:
	_sealed = true
	_factories.clear()
	for entry: Dictionary in _staged:
		if not mods.formula_provider(entry.provider,entry.version).ok or available(entry.provider) or not _valid(entry.factory):
			_factories.clear()
			return {"ok":false,"kind":"invalid_quick_use_factory","provider":entry.provider}
		_factories[entry.provider] = entry.factory
		var probe := create(entry.provider)
		if not probe.ok:
			_factories.clear()
			return probe
		probe.view.free()
	return {"ok":true}

func create(provider: String) -> Dictionary:
	var refused := {"ok":false,"kind":"invalid_quick_use_view","provider":provider}
	if provider == Profile.STOCK: return {"ok":true,"view":Surface.new()}
	if not available(provider) or not _factories[provider].is_valid(): return refused
	var monitor := Monitor.new()
	OS.add_logger(monitor)
	var candidate: Variant = _factories[provider].call()
	var valid: bool = is_instance_valid(candidate) and candidate is Surface and candidate.capabilities() == {"contract":Surface.CONTRACT,"targets":Surface.TARGETS}
	OS.remove_logger(monitor)
	if not is_instance_valid(candidate) or not candidate is Control or candidate.get_parent() != null or candidate.is_inside_tree() or candidate.is_queued_for_deletion(): return refused
	if not valid or not monitor.errors.is_empty():
		candidate.free()
		return refused
	return {"ok":true,"view":candidate}

func dispose() -> void:
	_staged.clear()
	_factories.clear()

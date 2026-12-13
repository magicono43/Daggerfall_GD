extends RefCounted
## Inventory-only factory registration. Like RULE's controlled registrations,
## this attests package identity/order; it never loads package executable code.
const CONTRACT := "inventory-view-v1"
# Stock implementation joins the session script load, after registration.
var stock: Script
var _staged: Array = []
var _factories := {}
var _owners := {}
var _sealed := false

func stage(provider: String, version: String, factory: Callable) -> Dictionary:
	if _sealed: return {"ok":false,"kind":"registration_closed"}
	_staged.append({"provider":provider,"version":version,"factory":factory})
	_owners[provider] = factory.get_object()
	return {"ok":true,"stage":"unvalidated"}
func prepare(mods: RefCounted) -> Dictionary:
	_sealed = true
	var candidate := {}
	for entry: Dictionary in _staged:
		var eligible: Dictionary = mods.formula_provider(entry.provider,entry.version)
		if not eligible.ok or candidate.has(entry.provider) or not _signature(entry.factory):
			_factories.clear()
			return {"ok":false,"kind":"invalid_inventory_view","reason":"Inventory replacement requires a selected package/version and an unbound (RefCounted) -> RefCounted factory.","provider":entry.provider}
		candidate[entry.provider] = entry.factory
	_factories = candidate
	return {"ok":true}
func _signature(callback: Callable) -> bool:
	if not callback.is_valid() or not callback.is_standard() or callback.get_bound_arguments_count() != 0 or callback.get_unbound_arguments_count() != 0 or not callback.get_object() is RefCounted: return false
	for method: Dictionary in callback.get_object().get_method_list():
		if method.name == callback.get_method(): return method.args.size() == 1 and method.args[0].type == TYPE_OBJECT and method.args[0].class_name == &"RefCounted" and method["return"].type == TYPE_OBJECT and method["return"].class_name == &"RefCounted" and method.default_args.is_empty() and (int(method.flags)&METHOD_FLAG_VARARG) == 0
	return false
func available(provider: String) -> bool:
	return provider == "stock.inventory-v1" or _factories.has(provider)
func create(provider: String, shell: RefCounted) -> Dictionary:
	if not available(provider): return {"ok":false,"kind":"unavailable_inventory_view"}
	if provider == "stock.inventory-v1" and stock == null: stock = load("res://scripts/ui/inventory_view.gd")
	var view: Variant = stock.new(shell) if provider == "stock.inventory-v1" else _factories[provider].call(shell)
	if not view is RefCounted: return {"ok":false,"kind":"inventory_view_failure","provider":provider}
	for method in ["bind","open","active","render","render_quantity","close","cancel_quantity","dispose"]:
		if not view.has_method(method):
			if view.has_method("dispose"): view.dispose()
			return {"ok":false,"kind":"inventory_view_contract","provider":provider}
	return {"ok":true,"view":view}

## The typed native method is an opt-in capability, separate from the ordinary
## view contract. Preflight may construct/dispose an unbound candidate, but must
## never call bind_native or publish it into the outgoing session.
func create_native(provider: String, shell: RefCounted) -> Dictionary:
	var created := create(provider,shell)
	if not created.ok: return created
	if created.view == shell.inventory_view:
		# A qualification probe must never dispose or rebind the installed view.
		return {"ok":false,"kind":"unsupported_native_inventory_view","provider":provider,"reason":"Native inventory preparation requires a fresh unbound view."}
	if not native_signature(created.view):
		created.view.dispose()
		return {"ok":false,"kind":"unsupported_native_inventory_view","provider":provider,"reason":"Selected inventory view lacks the native binding contract."}
	return created

static func native_signature(view: RefCounted) -> bool:
	for method: Dictionary in view.get_method_list():
		if method.name != "bind_native": continue
		if method.args.size() != 3 or method["return"].type != TYPE_DICTIONARY or not method.default_args.is_empty() or (int(method.flags)&METHOD_FLAG_VARARG) != 0: return false
		return method.args[0].type == TYPE_OBJECT and method.args[0].class_name == &"Object" and method.args[1].type == TYPE_DICTIONARY and method.args[2].type == TYPE_DICTIONARY
	return false
func dispose() -> void:
	_staged.clear()
	_factories.clear()
	_owners.clear()

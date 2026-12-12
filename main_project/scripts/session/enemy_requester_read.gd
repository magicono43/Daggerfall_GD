extends RefCounted
## CORE-backed current read only; no construction/mutation authority. The NPC
## binding owns this handle and releases it on replacement/removal/retirement.
var _core: WeakRef
var _script: Script
var _source: WeakRef
var _id: int
var _scope: String
var _context: String
var _slot: String
var _binding: Dictionary
var _slots: Dictionary
func _init(core: RefCounted, source: Object, scope: String, context: String, slot: String, binding: Dictionary) -> void:
	_core = weakref(core); _script = core.get_script(); _source = weakref(source)
	_id = source.get_instance_id(); _scope = scope; _context = context; _slot = slot
	_binding = binding; _slots = binding.contexts[context]
func current() -> bool:
	var c: RefCounted = _core.get_ref()
	return c != null and c.get_script() == _script and is_instance_valid(_source.get_ref()) and c._state.session == _scope and c._state.ready and c.gates.safe and not c.busy() and is_same(c._enemy_requesters.get(_id),_binding) and _binding.owner.get_ref() == _source.get_ref() and is_same(_binding.contexts.get(_context),_slots) and _slots.has(_slot)

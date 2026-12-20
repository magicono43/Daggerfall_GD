extends RefCounted
## One destination preparation lease. A streaming provider may wait for cells
## before submitting the same exact LOC request and completion. Only WORLD can
## switch residency. All preparation, including cancellation, is ticket-local.
var _assembly: Node
var _layout := {}
var _lease := {}

func begin(assembly: Node, lease: Dictionary, request: Dictionary, complete: Callable) -> void:
	_assembly = assembly
	_lease = lease.duplicate(true)
	var result: Dictionary = assembly.begin(request)
	_layout = result.get("ticket",{})
	while result.get("kind") == "staging":
		result = assembly.step(_layout)
		if result.get("kind") == "staging":
			await assembly.get_tree().process_frame
			if _lease.is_empty(): return
	if result.get("kind") == "staged": result = await assembly.finish(_layout)
	if not _lease.is_empty() and complete.is_valid(): complete.call(_lease.duplicate(true),result)

func release(lease: Dictionary, committed: bool) -> void:
	if _lease.is_empty() or _lease != lease: return
	_lease = {}
	if not committed and not _layout.is_empty() and is_instance_valid(_assembly): _assembly.cancel(_layout)
	_layout = {}
	_assembly = null

extends RefCounted
## NPC-owned immutable setup views with live admission checks. Consumers borrow
## them only until a callback/commit; physical poses always come from MOVE.
var _owner: WeakRef
var _script: Script
var _scope: String
var _actor: String
var actor: String:
	get: return _actor
var _operation: String
var _resident: Dictionary
var _state: Dictionary
var _definitions: RefCounted
var _content: int
var content: int:
	get: return _content
var _requester: RefCounted
var _activation: bool
var _sensory: Dictionary
var _movement: Dictionary
var sensory: Dictionary:
	get: return _sensory
var movement: Dictionary:
	get: return _movement
func _init(owner: RefCounted, scope: String, id: String, resident: Dictionary, state: Dictionary, requester: RefCounted) -> void:
	_owner = weakref(owner); _script = owner.get_script(); _scope = scope; _actor = id
	_resident = resident; _state = state; _operation = resident.request.operation
	_definitions = owner._core.get_ref().actors.definitions; _content = state.content; _requester = requester; _activation = resident.activated
	_sensory = owner._sensory_actor_view(scope,id,true)
	_sensory.player = false; _sensory.make_read_only()
	var body := {"height":resident.body.height,"radius":resident.body.radius}; body.make_read_only()
	_movement = _sensory.merged({"movement":resident.archetype.get("movement","stock"),"attack":resident.archetype.get("attack","stock"),"physical":resident.archetype.get("physical",""),"level":int(resident.assignment.level),"body":body},true)
	_movement.erase("player")
	_movement.make_read_only()
func retire() -> void:
	_owner = null; _resident = {}; _state = {}; _definitions = null; _requester = null; _sensory = {}; _movement = {}
func current() -> bool:
	if _owner == null: return false
	var a: RefCounted = _owner.get_ref()
	if a == null or a.get_script() != _script or a._actors.get(_actor) != _operation or a._defeated.has(_actor) or a._banished.has(_actor): return false
	var c: RefCounted = a._core.get_ref()
	if c == null or c.enemies != a or c.actors.definitions != _definitions or _definitions.content_ticket() != _content: return false
	# Request/actor headers are immutable after stock resident publication. Their
	# owner replaces the record to change bindings; retain those identity checks.
	if not is_same(a._residents.get(_operation),_resident) or not _resident.available or _resident.activated != _activation: return false
	if not is_same(a._operations.get(_operation,_resident),_state) or _state.content != _content or _state.phase != "committed": return false
	return (_requester != null and _requester.current()) or a.persistence.native_scope_current(_scope)

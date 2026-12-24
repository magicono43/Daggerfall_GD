extends RefCounted
## Fixed domain calls. No command can select a method or a script.
var core: WeakRef
var shell: WeakRef

func _init(owner: RefCounted) -> void:
	core = weakref(owner)

func context(request: Dictionary, policy: Dictionary, now: int) -> String:
	# No authority for offers or external prerequisites until their owners bind.
	if not request.offer.is_empty() or not request.prerequisites.is_empty(): return "unavailable_context"
	if request.giver.is_empty():
		return "ready" if policy.giver=="giverless" and request.faction==0 else "missing_giver"
	var person: Dictionary = core.get_ref().placed_people.quest_person(request.giver)
	if person.get("faction") != request.faction: return "invalid_giver"
	if person.loaded or policy.attachment=="deferred": return "ready"
	return "waiting" if policy.attachment=="wait" and request.wait else "unloaded"

func supports(command: String) -> bool:
	return command=="@quest:say" and shell!=null and shell.get_ref()!=null

func resource(value: Dictionary) -> bool:
	return value.kind in ["variable","global","clock","every"] or (value.kind=="person" and value.get("selector")=="giver")

func update_resources(_state: Dictionary, _model: Dictionary) -> bool:
	# Variables and explicit giver bindings are current facts. Globals and
	# objectives must be read at their exact authored position.
	return true

func predicate(scope: String, arg: Dictionary, minimum: int) -> Dictionary:
	return core.get_ref().items.quest_units(scope,arg.type,arg.value,minimum)

## A reply must identify the operation and the session that requested it.
## An unrecognized response never supplies permission to issue another write.
static func decision(op: Dictionary, result: Dictionary) -> String:
	if result.get("id")!=op.id or result.get("session")!=op.session: return "uncertain"
	if result.get("kind")=="rejected" and not result.has("receipt"): return "rejected"
	if result.get("kind")!="committed": return "uncertain"
	if op.get("command")=="@quest:give" and result.get("receipt")==null: return "uncertain"
	return "committed"

func available(work: Dictionary) -> bool:
	if work.kind=="uncertain" and not can_reconcile(work): return false
	if work.phase=="cleanup": return supports("cleanup-"+work.owner)
	var command: String = work.get("command","")
	if command in ["@quest:give","@quest:say"]: return supports(command)
	return true

func can_reconcile(_work: Dictionary) -> bool:
	return false

func disposition(_id: int) -> bool:
	# The admitted stock subset holds no external quest item or site.
	return true

func effect(operation: Dictionary, _reconcile: bool) -> Dictionary:
	var refusal := {"id":operation.id,"session":operation.session,"kind":"rejected"}
	if _reconcile: return {"kind":"uncertain"}
	if operation.command!="@quest:say" or shell==null: return refusal
	var view: RefCounted = shell.get_ref()
	if view==null or not view.windows.top().is_empty(): return refusal
	var prompt: String = view.show_prompt({"dungeon":true,"kind":"information","hide_hud":true,"quest":operation.id,
		"text":"\n".join(operation.lines),"responses":["ok"]},_dismiss.bind(operation.session))
	return refusal if prompt.is_empty() else {"id":operation.id,"session":operation.session,"kind":"committed","break":true}

func _dismiss(reply: Dictionary, scope: String) -> Dictionary:
	var view: RefCounted = shell.get_ref()
	return {"ok":view!=null and core.get_ref().gates.session==scope and view.windows.top().get("id")==reply.prompt}

func release(_receipt: Dictionary) -> void:
	pass

func compatible_work(work: Dictionary) -> bool:
	# Stock Say is synchronous and never reports an ambiguous commit.
	return work.kind=="rejected"

func compatible_cleanup(_work: Dictionary) -> bool:
	return false

func compatible(_receipt: Dictionary) -> bool:
	return false

func cleanup(_op: Dictionary, _reconcile: bool) -> Dictionary:
	return {"id":_op.id,"session":_op.session,"kind":"uncertain" if _reconcile else "rejected"}

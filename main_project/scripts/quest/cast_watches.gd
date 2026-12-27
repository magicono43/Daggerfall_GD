extends RefCounted
## One fresh event per waiting task. The first required effect is the index
## key. Other required effects are an unordered subset of that same release.
var _runtime: WeakRef
var waiting := {}
var receiving := false

func _init(runtime: RefCounted) -> void:
	_runtime = weakref(runtime)

func register(q: RefCounted, add: bool) -> void:
	for i in q.definition.model.tasks.size():
		var task: Dictionary = q.definition.model.tasks[i]
		if task.has("cast_event"): watch(q,i,add)

func watch(q: RefCounted, i: int, add: bool) -> void:
	var t: Dictionary = q.definition.model.tasks[i]
	var s: Dictionary = q.state.tasks[t.id]
	var key: String = t.cast_event.source+"/"+t.cast_event.filter+"/"+t.cast_event.ids[0]
	var slot := [q.state.instance,i]
	if add and not s.dropped and s.claim.is_empty() and q.state.closing.is_empty():
		if not waiting.has(key): waiting[key] = {}
		waiting[key][slot] = true
	elif waiting.has(key):
		waiting[key].erase(slot)
		if waiting[key].is_empty(): waiting.erase(key)

func receive(owner: RefCounted, fact: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	if receiving or r==null or r.core().quests!=r or owner==null or owner!=r.core().casting or not owner.delivering_cast(fact): return false
	if not r.current() or fact.session!=r.scope or fact.source not in ["player-learned","player-item"] or fact.actor!=r.core().player_actor: return false
	receiving = true
	var keys := [fact.source+"/spell/"+fact.spell]
	for effect in fact.effects: keys.append(fact.source+"/effects/"+effect)
	for key in keys:
		if not waiting.has(key): continue
		for slot in waiting[key].keys():
			r.count("cast_candidates")
			var q: RefCounted = r._instances[slot[0]]
			var task: Dictionary = q.definition.model.tasks[slot[1]]
			if task.cast_event.filter=="effects" and not fact.effects.has_all(task.cast_event.ids): continue
			watch(q,slot[1],false)
			if not q.state.closing.is_empty(): continue
			q.claim(slot[1],{"cast":fact.cast})
			r._wake(slot[0])
	receiving = false
	return true

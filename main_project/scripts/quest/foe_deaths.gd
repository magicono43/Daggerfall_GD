extends RefCounted
## Resource writes only. Authored tasks run later in the normal QUEST pass.
var _runtime: WeakRef

func _init(r: RefCounted) -> void:
	_runtime = weakref(r)

func bound(owner: RefCounted, key: Array, actor: String) -> void:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if owner!=c.enemies.quest or not r._busy or owner.actors.get(actor)!=key: return
	var q: RefCounted = r._instances[key[0]]
	q.state.foes[c.quest_members.roles[key]] = actor

func injury(owner: RefCounted, loss: Dictionary) -> void:
	var r: RefCounted = _runtime.get_ref()
	if r.scope!=loss.session: return
	var c: RefCounted = r.core()
	if owner!=c.actors or loss.before<=loss.after: return
	var key: Array = c.enemies.quest.actors.get(loss.actor,[])
	if key.is_empty() or not r.current(): return
	var q: RefCounted = r._instances.get(key[0])
	var role: String = c.quest_members.roles.get(key,"")
	if q==null or q.state.foes.get(role)!=loss.actor or q.state.injuries.has(role): return
	var b: Dictionary = q.definition.model.resources[role].bound
	q.state.injuries[role] = loss.revision
	if b.has("injured"):
		q._assign(b.injured,true,{})
		r._wake(key[0])

## A monotone milestone latch sampled here orders equal world timestamps.
## The identity survives CHAR collapsing its live lethal transaction.
func capture(owner: RefCounted, s: Dictionary, key: Array) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if owner!=c.corpses or not r.current() or r.scope!=s.session or c.enemies.quest.actors.get(s.actor)!=key: return {}
	var q: RefCounted = r._instances.get(key[0])
	var role: String = c.quest_members.roles.get(key,"")
	if q==null or q.state.foes.get(role)!=s.actor: return {}
	var source: Dictionary = c.actors.death_source(s.session,s.actor,s.event)
	if source.is_empty(): return {}
	var o: Dictionary = q.groups.get(role,{})
	var eligible := qualifies(o,q.state.reached,source.attribution.source,c.player_actor)
	var fact := {"actor":s.actor,"event":s.event.duplicate(),"corpse":s.corpse,"source":source,"eligible":eligible,"committed":false}
	q.state.defeats[role] = fact
	return {"session":s.session,"character":r._character,"ticket":r._ticket,"key":key.duplicate(),"role":role,
		"actor":s.actor,"event":s.event.duplicate(),"corpse":s.corpse,"source":source.duplicate(true),"eligible":eligible}

static func qualifies(o: Dictionary, reached: Dictionary, source: String, player: String) -> bool:
	return (not o.has("after") or reached.has(o.after)) and (o.get("credit","any")=="any" or source==player)

static func count(o: Dictionary, defeats: Dictionary) -> int:
	var total := 0
	for role in o.members:
		var death: Dictionary = defeats.get(role,{})
		if death.get("committed",false) and death.eligible: total += 1
	return total

func _resolve(owner: RefCounted, p: Dictionary) -> RefCounted:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if owner!=c.corpses or not owner.quest_provider(r,r.scope) or not r.current() or r._busy or c._save_capture: return null
	var s: Dictionary = owner._deaths.get(p.get("actor"),{})
	if not owner._busy or s.is_empty() or s.ready or not s.has("quest") or s.quest.is_empty(): return null
	if s.work.size()>=s.required.size() or p.get("phase")!=s.required[s.work.size()]: return null
	if p!=s.quest.merged({"phase":p.get("phase"),"revision":s.revision}) or p.session!=r.scope or p.character!=r._character or c.saves.current_character()!=p.character or p.ticket!=r._ticket: return null
	if c.enemies.quest.actors.get(p.actor)!=p.key or c.quest_members.roles.get(p.key)!=p.role or p.corpse!=s.corpse or p.event!=s.event: return null
	if c.actors.death_source(p.session,p.actor,p.event)!=p.source: return null
	var q: RefCounted = r._instances.get(p.key[0])
	if q==null or q.state.foes.get(p.role)!=p.actor: return null
	var d: Dictionary = q.state.defeats.get(p.role,{})
	if d.get("actor")!=p.actor or d.event!=p.event or d.corpse!=p.corpse or d.source!=p.source or d.eligible!=p.eligible: return null
	return q

func submit(owner: RefCounted, p: Dictionary) -> Dictionary:
	var runtime: RefCounted = _runtime.get_ref()
	if owner!=runtime.core().corpses or not owner._busy: return {"status":"failed"}
	if runtime._busy or not runtime.core().items._operation.is_empty():
		return {"status":"pending","request":p.duplicate(true)}
	var q := _resolve(owner,p)
	if q==null: return {"status":"failed","request":p}
	var r: RefCounted = _runtime.get_ref()
	var d: Dictionary = q.state.defeats[p.role]
	match p.phase:
		"first-injury":
			if not q.state.injuries.has(p.role): return {}
		"killed":
			if not d.committed:
				d.committed = true
				var o: Dictionary = q.groups.get(p.role,{})
				if not o.is_empty():
					if not d.eligible: q._assign(o.alternative,true,{})
					elif count(o,q.state.defeats)==o.target: q._assign(o.killed,true,{})
				r._wake(p.key[0])
		"original-items":
			if not d.committed: return {}
			for item: String in q.drops.get(p.role,[]):
				if not r.core().items.quest.original(self,q,item,p): return {}
		_: return {}
	return {"status":"acknowledged","request":p.duplicate(true)}

func acknowledged(owner: RefCounted, p: Dictionary, reply: Dictionary) -> bool:
	if reply!={"status":"acknowledged","request":p}: return false
	var q := _resolve(owner,p)
	if q==null: return false
	if p.phase=="first-injury": return q.state.injuries.has(p.role)
	if not q.state.defeats[p.role].committed: return false
	if p.phase=="original-items":
		for item: String in q.drops.get(p.role,[]):
			if not _runtime.get_ref().core().items.quest.on_body(q,item,p.actor): return false
	return p.phase in ["killed","original-items"]

func settled(q: RefCounted) -> bool:
	var c: RefCounted = _runtime.get_ref().core()
	for d: Dictionary in q.state.defeats.values():
		var s: Dictionary = c.corpses.association(d.actor)
		if not d.committed or s.get("corpse")!=d.corpse or not s.ready: return false
	return true

func compatible(v: Dictionary) -> bool:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	var live: RefCounted = r._instances.get(v.instance)
	for field in ["reached","injuries","defeats"]:
		if v[field]!=(live.state[field] if live!=null else {}): return false
	for role in v.foes:
		var actor: String = v.foes[role]
		var s: Dictionary = c.corpses.association(actor)
		if v.defeats.has(role)!= (not s.is_empty()): return false
		if s.is_empty(): continue
		var d: Dictionary = v.defeats[role]
		if d.actor!=actor or d.event!=s.event or d.corpse!=s.corpse or d.source!=c.actors.death_source(r.scope,actor,s.event): return false
		if s.ready and not d.committed: return false
	return true

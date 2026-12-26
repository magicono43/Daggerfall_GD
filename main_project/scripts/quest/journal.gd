extends RefCounted
## Read-only Journal projection. A picker selection is a request only after
## its own input hold closes and the original provider is still current.
const Text = preload("res://scripts/save/presentation.gd")
const DEFAULTS := {
	"notice":"Quest #{number:string:plain} needs attention. Open your Journal.",
	"paused":"Quest suspended",
	"resource":"A required part of this quest is unavailable.",
	"message":"A message could not be shown.",
	"inventory":"Your belongings could not be checked.",
	"uncertain":"The last action could not be confirmed.",
	"closing":"The final task could not be completed.",
	"cleanup":"The quest has ended. Some work is unfinished.",
	"child":"A related quest could not start.",
	"cancel":"A related quest must be settled first.",
	"action":"A required action could not be completed.",
	"pending":"Waiting for confirmation.",
	"wait":"Keep playing and check back later.",
	"choose":"Continue to choose an action.",
	"abandon":"Abandon quest",
	"check":"Check result",
	"retry":"Retry","cancel_action":"Cancel"
}
var _runtime: WeakRef
var pending := {}
var _serial := 0

func _init(runtime: RefCounted) -> void:
	_runtime = weakref(runtime)

func reset() -> void:
	pending = {}
	_serial += 1

func label(key: String, values := {}) -> String:
	var r: RefCounted = _runtime.get_ref()
	var view: RefCounted = r.ports.shell.get_ref()
	var locale: String = view.host.controller.providers.presentation.locale
	var lookup := "quest."+key
	if key=="retry": lookup = key
	if key=="cancel_action": lookup = "cancel"
	return Text.text(r._registry,locale,lookup,DEFAULTS[key],values,"recovery")

func _reason(f: Dictionary) -> String:
	match f.get("blocked",f.kind):
		"uncertain": return "uncertain"
		"activation_failed": return "child"
		"cancel_refused": return "cancel"
		"inventory_unavailable": return "inventory"
		"resource_unavailable","global_unavailable","faction_unavailable": return "resource"
	if f.phase=="cleanup": return "cleanup"
	if f.get("command") in ["@quest:say","@quest:prompt","@quest:promptmulti","@quest:notice","@quest:journal"]: return "message"
	return "closing" if f.phase=="finalization" else "action"

func _status(id: int, lines: Array, controls: Dictionary, strings: Dictionary) -> void:
	var r: RefCounted = _runtime.get_ref()
	var work: Dictionary = r.episodes.fault(id)
	if work.is_empty(): return
	var options: Array = r.episodes.actions(id)
	var keys := ["cleanup"] if work.phase=="cleanup" else ["paused",_reason(work)]
	if work.phase=="cleanup" and work.kind=="uncertain": keys.append("uncertain")
	if options.is_empty(): keys.append("pending" if r.episodes.attempts.has(id) else "wait")
	keys.append_array(options)
	for key: String in keys:
		if not strings.has(key): strings[key] = label(key)
		if key in options:
			var code := "%s/%d"%[key,id]
			controls[code] = {"token":r.episodes.control(id),"action":key,"label":"#%d  %s"%[id,strings[key]]}
		else: lines.append(strings[key])
	if not options.is_empty():
		var names := []
		for action: String in options: names.append(strings[action])
		lines.append(" / ".join(names))

func open() -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	if not r._eligible() or r._busy or r.ports.shell==null or not pending.is_empty(): return {"ok":false}
	var view: RefCounted = r.ports.shell.get_ref()
	if view==null or not view.windows.top().is_empty(): return {"ok":false}
	var lines := []
	var controls := {}
	var strings := {}
	var titles := {}
	for q: RefCounted in r._instances.values():
		var meta: Dictionary = q.definition.metadata
		var title: String = r.Words.title(r,q.state.definition,meta.name if meta.title.is_empty() else meta.title)
		titles[title] = titles.get(title,0)+1
	for id: int in r._instances:
		var q: RefCounted = r._instances[id]
		var rows: Array = r.deadlines(id)
		if rows.is_empty() and q.state.journal.is_empty() and q.state.fault.is_empty(): continue
		var meta: Dictionary = q.definition.metadata
		var title: String = r.Words.title(r,q.state.definition,meta.name if meta.title.is_empty() else meta.title)
		lines.append(title+(" #"+str(id) if titles[title]>1 or not q.state.fault.is_empty() else ""))
		_status(id,lines,controls,strings)
		for row: Dictionary in rows: lines.append(row.text)
		for msg in q.state.journal: lines.append(r.Words.historical(r,q.definition,q.state.earned[msg],r.Words.locale(r)))
	for record: Dictionary in r._outcomes.values():
		lines.append(r.Words.title(r,record.definition,record.title)+" #"+str(record.instance))
		var read: Dictionary = r.Catalog.read(r._registry,r._ticket,"definition",record.definition)
		if read.ok:
			for msg in record.journal: lines.append(r.Words.historical(r,read.value,record.earned[msg],r.Words.locale(r)))
			if not record.message.is_empty(): lines.append(r.Words.historical(r,read.value,record.final_entry,r.Words.locale(r)))
		else:
			lines.append_array(record.entries)
			if not record.message.is_empty(): lines.append(record.summary)
		_status(record.instance,lines,controls,strings)
	if lines.is_empty(): return {"ok":false}
	if controls.is_empty():
		_serial += 1
		var id: String = view.show_prompt({"dungeon":true,"kind":"information","hide_hud":true,
			"quest":"deadlines","text":"\n".join(lines),"responses":["ok"]},
			_respond.bind(_serial,r.scope,{},weakref(r.core().provider)))
		return {"ok":not id.is_empty()}
	lines.append(label("choose"))
	var labels := [label("cancel_action")]
	for option: Dictionary in controls.values(): labels.append(option.label)
	_serial += 1
	var prompt: String = view.show_prompt({"dungeon":true,"kind":"information","hide_hud":true,
		"quest":"recovery","text":"\n".join(lines),"responses":["cancel"]+controls.keys(),"labels":labels},
		_respond.bind(_serial,r.scope,controls,weakref(r.core().provider)))
	return {"ok":not prompt.is_empty()}

func _respond(reply: Dictionary, serial: int, session: String, controls: Dictionary, owner: WeakRef) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	if serial!=_serial or session!=r.scope or not pending.is_empty(): return {"ok":false}
	var view: RefCounted = r.ports.shell.get_ref()
	if view==null or view.windows.top().get("id")!=reply.prompt: return {"ok":false}
	_serial += 1
	if controls.has(reply.response):
		pending = {"serial":_serial,"session":session,"generation":view.windows.context_generation+1}
		call_deferred("_dispatch",_serial,controls[reply.response],owner)
	return {"ok":true}

func _dispatch(serial: int, choice: Dictionary, owner: WeakRef) -> void:
	if pending.get("serial")!=serial: return
	var ticket := pending
	pending = {}
	var r: RefCounted = _runtime.get_ref()
	if r==null or ticket.session!=r.scope or not r.current() or r.ports.shell==null: return
	var view: RefCounted = r.ports.shell.get_ref()
	if view==null or view.windows.context_generation!=ticket.generation or not view.windows.top().is_empty(): return
	r.retry(owner.get_ref(),choice.token,choice.action)

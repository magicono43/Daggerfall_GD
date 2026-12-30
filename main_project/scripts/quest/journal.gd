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
const CAPTIONS := {
	"active": "Active Quests",
	"history": "Finished Quests",
	"messages": "Messages",
	"move_head": "Move entry",
	"move": "Do you want to change the position of this entry?",
	"move_hint": "(It will be moved to before the next entry clicked)",
	"remove_head": "Delete entry",
	"remove_hint": "(It will be deleted permanently and cannot be restored)",
	"unknown_place": "an unknown location",
	"header": "{time:string:plain} on {day:string:plain}{ordinal:string:plain} of {month:string:plain}, 3E{year:string:plain} in {place:string:plain}:",
	"notebook": "Notebook",
	"objective": "Objective",
	"success": "Success",
	"failure": "Failure",
	"abandoned": "Abandoned",
	"search": "Search",
	"clear": "Clear",
	"results": "Search results",
	"empty": "No entries.",
	"no_match": "No matches.",
	"add": "Add",
	"edit": "Edit",
	"delete": "Delete",
	"enter": "Enter your note:",
	"remove": "Are you sure you want to remove this entry?",
	"save": "Save",
	"yes": "Yes",
	"no": "No",
	"invalid": "Enter 1 to 70 characters on one line.",
	"full": "Your notebook is full.",
	"changed": "This note has changed. Cancel and reopen it.",
	"map": "Show on Map",
	"unavailable": "This place is unavailable.",
	"unknown": "You don't know this location.",
	"moved": "This location has changed.",
	"recover": "Actions",
	"confirm": "Abandon this quest?",
	"category": "Next category",
	"back": "Back",
	"exit": "Exit",
	"next": "Next page",
	"previous": "Previous page",
	"open": "Open",
	"cancel": "Cancel",
	"find": "Find",
	"stock": "Use default journal",
	"repair": "Journal layout unavailable."
}
var revision := 0
var _locale := ""
var _labels := {}
var view: Control
var _runtime: WeakRef
var pending := {}
var _serial := 0

func _init(runtime: RefCounted) -> void:
	_runtime = weakref(runtime)

func reset() -> void:
	if is_instance_valid(view): view.retire()
	view = null
	_labels.clear()
	revision += 1
	pending = {}
	_serial += 1

func label(key: String, values := {}) -> String:
	var r: RefCounted = _runtime.get_ref()
	var view: RefCounted = r.ports.shell.get_ref()
	var locale: String = view.host.controller.providers.presentation.locale
	if locale!=_locale:
		_locale = locale
		_labels.clear()
	var lookup := "quest."+key
	if key=="retry": lookup = key
	if key=="cancel_action": lookup = "cancel"
	if not values.is_empty(): return Text.text(r._registry,locale,lookup,DEFAULTS[key],values,"recovery")
	if not _labels.has(lookup): _labels[lookup] = Text.text(r._registry,locale,lookup,DEFAULTS[key],{},"recovery")
	return _labels[lookup]

func _reason(f: Dictionary) -> String:
	match f.get("blocked",f.kind):
		"uncertain": return "uncertain"
		"activation_failed": return "child"
		"cancel_refused": return "cancel"
		"inventory_unavailable": return "inventory"
		"resource_unavailable","global_unavailable","faction_unavailable","climate_unavailable": return "resource"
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

func caption(key: String) -> String:
	var r: RefCounted = _runtime.get_ref()
	var locale: String = r.Words.locale(r)
	if locale!=_locale:
		_locale = locale
		_labels.clear()
	var lookup := "journal."+key
	if not _labels.has(lookup): _labels[lookup] = Text.text(r._registry,locale,lookup,CAPTIONS[key],{},"recovery")
	return _labels[lookup]

func open(tab := "active", sheet: Control = null, builtin := false) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if r!=c.quests or r._busy or r.ports.shell==null or not pending.is_empty() or is_instance_valid(view): return {"ok":false}
	var shell: RefCounted = r.ports.shell.get_ref()
	if shell==null or c.busy() or c._save_capture or c.world.crossing.busy() or c.rest.active() or c.travel.active() or c.snapshot().status!="alive": return {"ok":false}
	if sheet!=null:
		if shell.character_view!=sheet or not sheet.active() or c.actors.rewards.active(): return {"ok":false}
	elif not shell.windows.top().is_empty() or not c.gates.gameplay_input(): return {"ok":false}
	if tab not in ["active","notebook"] or not r._bind(c.provider,c.gates.session): return {"ok":false}
	view = preload("res://scripts/ui/journal_view.gd").new()
	shell.host.add_child(view)
	var opened: Dictionary = view.browse(shell,self,tab,sheet,builtin)
	if not opened.ok and is_instance_valid(view): view.retire()
	if opened.get("kind")=="layout" and not builtin:
		_serial += 1
		var labels := [caption("cancel"),caption("stock")]
		shell.show_prompt({"dungeon":true,"kind":"quest-choice","hide_hud":true,"quest":"journal",
			"responses":["cancel","stock"],"labels":labels,"problem":caption("repair")+" "+opened.provider},
			_fallback.bind(_serial,r.scope,tab,sheet.layer if sheet!=null else ""))
	return opened

func _fallback(reply: Dictionary, serial: int, session: String, tab: String, parent: String) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	if serial!=_serial or session!=r.scope or not r.current(): return {"ok":false}
	var shell: RefCounted = r.ports.shell.get_ref()
	if shell.windows.top().get("id")!=reply.prompt: return {"ok":false}
	_serial += 1
	if reply.response=="stock": call_deferred("_stock",_serial,session,tab,parent,shell.windows.context_generation+1)
	return {"ok":true}

func _stock(serial: int, session: String, tab: String, parent: String, generation: int) -> void:
	var r: RefCounted = _runtime.get_ref()
	if serial!=_serial or session!=r.scope or not r.current(): return
	var shell: RefCounted = r.ports.shell.get_ref()
	if shell.windows.context_generation==generation and shell.windows.top().get("id","")==parent:
		open(tab,shell.character_view if parent!="" else null,true)

func current(session: String, character: String, ticket: int) -> bool:
	var r: RefCounted = _runtime.get_ref()
	return r!=null and r.scope==session and r._character==character and r._ticket==ticket and r.current() and r.core().notebook.current(session,character)

# Index only public identities. The header, individual update and terminal
# summary have separate anchors, even with identical titles and timestamps.
func keys(tab: String) -> Array:
	var r: RefCounted = _runtime.get_ref()
	var result := []
	if tab=="messages":
		var hud: Control = r.ports.shell.get_ref().gameplay_hud
		for id in hud.notices.message_ids(r.scope): result.append([tab,id,"message"])
		return result
	if tab=="notebook":
		for id in r.core().notebook.ids(r.scope,r._character): result.append([tab,id,"note"])
		for index in r.core().world.readables.annotations(): result.append([tab,index,"map"])
		return result
	if tab not in ["active","history"]: return result
	var active := tab=="active"
	# The backbone's step 0 supersedes the introductory log. Use the
	# single earned payload while 999 awaits its real campaign owner.
	var plan = preload("res://scripts/quest/startup_plan.gd")
	var mission: bool = r._flags.get("dfu:await-quest-257",false)
	if active and mission:
		var id: int = r._latest.get(plan.STORY,0)
		if id==0:
			for q in r._instances.values():
				if q.state.definition==plan.STORY:
					id = q.state.instance
					break
		if id!=0:
			var state: Dictionary = r._instances[id].state if r._instances.has(id) else r._outcomes[id]
			if state.earned.has("1010"): result.append([tab,id,"mission"])
	for id in (r._instances if active else r._outcomes):
		var s: Dictionary = r._instances[id].state if active else r._outcomes[id]
		var moved: bool = mission and s.definition==plan.STORY
		if active and not r.rewards.active.has(id) and not r.rewards.public_lines.has(id) and (s.journal.is_empty() or (moved and s.journal==["1010"])) and s.fault.is_empty() and not s.clocks.keys().any(func(clock): return r._instances[id].definition.model.resources[clock].has("display")): continue
		result.append([tab,id,"title"])
		for msg in s.journal:
			if not moved or msg!="1010": result.append([tab,id,msg])
		if not active and s.message!="": result.append([tab,id,"summary"])
	return result

func record(key: Array, words: Dictionary, searching := false) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var row := {"key":key.duplicate(),"text":"","search":"","actions":{},"linked":false}
	if key.size()!=3 or not key[1] is int or not key[2] is String: return row
	var id: int = key[1]
	var msg: String = key[2]
	if key[0]=="messages":
		if msg=="message" and not searching:
			row.text = r.ports.shell.get_ref().gameplay_hud.notices.message(r.scope,id)
		return row
	if key[0]=="notebook":
		if msg=="note":
			var note: Dictionary = r.core().notebook.entry(r.scope,r._character,id)
			if note.is_empty(): return row
			row.text = note.text
			if not searching:
				# A paused page can share headers. Drop the cache with the page.
				if not words.has(note.created): words[note.created] = {}
				var places: Dictionary = words[note.created]
				if not places.has(note.place):
					var locale: String = r.Words.locale(r)
					var fields: Dictionary = r.core().status_info.note_fields(r._registry,locale,note,words)
					if fields.is_empty(): return row
					if fields.place=="": fields.place = caption("unknown_place")
					places[note.place] = Text.text(r._registry,locale,"journal.header",CAPTIONS.header,fields,"recovery")
				row.header = places[note.place]
		elif msg=="map":
			row.text = r.core().world.readables.annotation(id).get("note","")
			row.linked = row.text!=""
		row.search = row.text
		return row
	if key[0] not in ["active","history"]: return row
	var active: bool = key[0]=="active" and r._instances.has(id)
	if not active and (not r._outcomes.has(id) or (key[0]=="active" and msg!="mission")): return row
	if msg=="mission": msg = "1010"
	var s: Dictionary = r._instances[id].state if active else r._outcomes[id]
	if msg!="title" and not s.earned.has(msg) and not (msg=="summary" and not active and s.message!=""): return row
	var d := {}
	if active: d = r._instances[id].definition
	elif msg!="title":
		if not words.has(s.definition):
			words[s.definition] = r.Catalog.read(r._registry,r._ticket,"journal",s.definition).get("value",{})
		d = words[s.definition]
	if msg!="title":
		var entry: Dictionary = s.final_entry if msg=="summary" else s.earned[msg]
		row.text = r.Words.historical(r,d,entry,r.Words.locale(r))
		row.search = row.text
		row.linked = entry.has("link")
		return row
	var title: String = d.metadata.title if active else s.title
	if title=="": title = d.metadata.name
	row.search = r.Words.title(r,s.definition,title)
	if searching:
		row.text = row.search
		return row
	var lines := [row.search+" #"+str(id)]
	if not active: lines.append(caption(s.status))
	_status(id,lines,row.actions,{})
	r.rewards.present(id,lines,row.actions)
	if active and s.closing.is_empty():
		for objective in s.objectives.values():
			lines.append(caption("objective")+"\n"+r.Words.historical(r,d,s.earned[objective],r.Words.locale(r)))
		for clock in r.deadlines(id):
			if clock.status=="running": row.timed = true
			lines.append(clock.text)
	row.text = "\n".join(lines)
	return row

func map_request(key: Array) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	var c: RefCounted = r.core()
	if not r.current() or key.size()!=3 or not key[1] is int or not key[2] is String or not is_instance_valid(view) or not view.valid_parent(): return {}
	var id: int = key[1]
	var link := {}
	if key[0]=="notebook" and key[2]=="map":
		var mark: Dictionary = c.world.readables.annotation(id)
		if mark.is_empty(): return {}
		link = {"site":mark.site.local,"identity":mark.site,"region":mark.region,"pixel":mark.pixel,"precision":"exact","building":[]}
	elif key[0] in ["active","history"]:
		var s: Dictionary = r._outcomes.get(id,{}) if key[0]=="history" else (r._instances[id].state if r._instances.has(id) else {})
		link = s.get("earned",{}).get(key[2],{}).get("link",{}).duplicate(true)
	if link.is_empty() or view.anchor()!=key or view.results: return {}
	var site: Dictionary = c.world.discovery.site(r.scope,link.site)
	if site.get("precision","none")=="none": return {"reason":"unknown"}
	if link.get("identity",site.site)!=site.site or link.region!=site.region: return {"reason":"moved"}
	# DATA JSON coordinates and QUEST's integer pair must compare as
	# coordinates, independent of numeric Variant storage.
	if site.has("pixel") and (site.pixel[0]!=link.pixel[0] or site.pixel[1]!=link.pixel[1]): return {"reason":"moved"}
	if not link.building.is_empty():
		if c.world.discovery.building(r.scope,link.building).get("precision")!="exact": return {"reason":"unknown"}
		if link.building[0]!=link.site or link.building[1]!=link.layout: return {"reason":"moved"}
	if site.precision!="exact" or link.precision=="partial":
		link = {"site":link.site,"precision":"partial","region":link.region,"building":[]}
	return link.merged({"session":r.scope,"character":r._character,"ticket":r._ticket,"entry":key.duplicate(),"layer":view.layer})

func attests(request: Dictionary) -> bool:
	if not request.get("entry") is Array or not request.has("site"): return false
	return request==map_request(request.entry)

func choose(parent: Control, controls: Dictionary) -> void:
	if parent!=view or not parent.current() or controls.is_empty(): return
	var r: RefCounted = _runtime.get_ref()
	var labels := [label("cancel_action")]
	for option: Dictionary in controls.values(): labels.append(option.label)
	_serial += 1
	parent.shell.show_prompt({"dungeon":true,"kind":"quest-choice","hide_hud":true,"quest":"recovery","reward":controls.values().any(func(o):return o.action in ["pay","claim","refuse"]),
		"responses":["cancel"]+controls.keys(),"labels":labels},
		_respond.bind(_serial,r.scope,controls.duplicate(true),weakref(r.core().provider)))

func _respond(reply: Dictionary, serial: int, session: String, controls: Dictionary, owner: WeakRef) -> Dictionary:
	var r: RefCounted = _runtime.get_ref()
	if serial!=_serial or session!=r.scope or not pending.is_empty(): return {"ok":false}
	var view: RefCounted = r.ports.shell.get_ref()
	if view==null or view.windows.top().get("id")!=reply.prompt: return {"ok":false}
	_serial += 1
	if controls.has(reply.response):
		pending = {"serial":_serial,"session":session,"generation":view.windows.context_generation+1}
		call_deferred("_released",_serial,controls[reply.response],owner)
	return {"ok":true}

func _released(serial: int, choice: Dictionary, owner: WeakRef) -> void:
	if pending.get("serial")!=serial: return
	var generation: int = pending.generation
	pending = {}
	if not is_instance_valid(view) or not view.current() or view.shell.windows.context_generation!=generation: return
	if choice.action=="abandon": view.confirm_abandon(choice)
	else: commit(view,choice,owner)

func commit(parent: Control, choice: Dictionary, owner: WeakRef) -> void:
	if parent!=view or not parent.current(): return
	var r: RefCounted = _runtime.get_ref()
	_serial += 1
	var shell: RefCounted = parent.shell
	var serial := _serial
	pending = {"serial":serial,"session":r.scope,"generation":shell.windows.context_generation+1+int(parent.sheet_layer!="")}
	var sheet: String = parent.sheet_layer
	parent.close()
	if sheet!="" and shell.windows.top().get("id")==sheet: shell.character_view.close()
	call_deferred("_dispatch",serial,choice,owner)

func _dispatch(serial: int, choice: Dictionary, owner: WeakRef) -> void:
	if pending.get("serial")!=serial: return
	var ticket := pending
	pending = {}
	var r: RefCounted = _runtime.get_ref()
	if r==null or ticket.session!=r.scope or not r.current() or r.ports.shell==null: return
	var view: RefCounted = r.ports.shell.get_ref()
	if view==null or view.windows.context_generation!=ticket.generation or not view.windows.top().is_empty(): return
	if choice.action in ["claim","pay","refuse"]: r.rewards.submit(owner.get_ref(),choice.token,choice.action)
	else: r.retry(owner.get_ref(),choice.token,choice.action)

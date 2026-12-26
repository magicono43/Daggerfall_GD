extends RefCounted
## Personal, literal text only. IDs never recycle within a character branch.
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
const VERSION := "personal-notes-v1"
const RECORD := "base/notebook"
const MAX_ID := 9007199254740991
const LIMIT := 70
var _core: WeakRef
var _scope := ""
var _character := ""
var _last := 0
var revision := 0
var _rows := {}
var _link := {}

func _init(c: RefCounted) -> void:
	_core = weakref(c)

func retire(session: String) -> void:
	if session!=_scope: return
	_scope = ""
	_character = ""
	revision = 0
	_last = 0
	_rows.clear()
	_link.clear()

static func valid(text: Variant) -> bool:
	if not text is String or text.length()>LIMIT or text.strip_edges().is_empty(): return false
	for i in text.length():
		var n: int = text.unicode_at(i)
		if n<32 or (n>=127 and n<=159) or n in [0x2028,0x2029] or (n>=0x202a and n<=0x202e): return false
	return true

func current(session: String, character: String) -> bool:
	var c: RefCounted = _core.get_ref()
	return c!=null and c.session_matches(session) and c.gates.ready and character!="" and character==c.saves.current_character() and (_scope=="" or (_scope==session and _character==character))

func ids(session: String, character: String) -> Array:
	return _rows.keys() if current(session,character) else []

func read(session: String, character: String, id: int) -> String:
	return _rows.get(id,"") if current(session,character) else ""

func change(view: Control, token: Dictionary, text: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not is_instance_valid(view) or not current(token.get("session",""),token.get("character","")) or c.busy() or c._save_capture or c.world.crossing.busy() or c.quests.journal.view!=view or not view.editing(token) or token.revision!=revision:
		return {"ok":false,"kind":"changed"}
	var id: int = token.id
	if token.action not in ["add","edit","delete"] or (id==0)!=(token.action=="add") or (id!=0 and not _rows.has(id)): return {"ok":false,"kind":"changed"}
	if token.action!="delete" and not valid(text): return {"ok":false,"kind":"invalid"}
	if revision>=MAX_ID or (id==0 and _rows.size()>=32768): return {"ok":false,"kind":"full"}
	_scope = token.session
	_character = token.character
	if id==0:
		_last += 1
		id = _last
	if token.action=="delete": _rows.erase(id)
	else: _rows[id] = text
	revision += 1
	return {"ok":true,"id":id}

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"invalid_notebook","reason":reason}

func save_revision(session: String) -> String:
	return session+"/"+str(revision)

func save_capture(request: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c._save_capture or not current(request.session,request.identity.character): return fail("Notebook character changed.")
	return {"ok":true,"payload":snapshot(request.identity.character,c.player_actor)}

func snapshot(character: String, actor: String) -> Dictionary:
	var rows := []
	for id: int in _rows: rows.append({"id":id,"text":_rows[id]})
	return {"schema":VERSION,"character":character,"actor":actor,"revision":revision,"last":_last,"notes":rows}

func save_validate(p: Dictionary) -> Dictionary:
	if p.size()!=6 or p.get("schema")!=VERSION or not IDs.valid_id(p.get("actor")) or not Bundle.IDs.valid(p.get("character")) or not p.get("notes") is Array or p.notes.size()>32768:
		return fail("Invalid personal notebook.")
	if not p.get("revision") is int or not p.get("last") is int or p.last<0 or p.last>p.revision or p.revision>MAX_ID or p.revision<2*p.last-p.notes.size() or (p.last==0 and p.revision!=0):
		return fail("Invalid notebook revision.")
	var previous := 0
	for row: Variant in p.notes:
		if not row is Dictionary or row.size()!=2 or not row.get("id") is int or row.id<=previous or row.id>p.last or not valid(row.get("text")): return fail("Invalid note identity, order or text.")
		previous = row.id
	return {"ok":true}

func save_validate_links(payloads: Dictionary) -> Dictionary:
	if payloads[RECORD].actor!=payloads["base/character"].player: return fail("Notebook actor changed.")
	return {"ok":true}

func save_restore_dependencies(p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[{"participant":"base/character","scope":"character","kind":"actor","id":p.actor}],"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked

func save_reconstruct(packet: Dictionary) -> Dictionary:
	if not _core.get_ref().reconstruction.participant_current(self,packet): return fail("Stale notebook restore.")
	if packet.phase=="hydrate" and _scope=="" and save_validate(packet.payload).ok:
		_scope = packet.ticket.scope
		_character = packet.payload.character
		revision = packet.payload.revision
		_last = packet.payload.last
		for row in packet.payload.notes: _rows[row.id] = row.text
		_link = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase=="link" and packet.ticket==_link:
		_link.clear()
		return {"ok":true,"request":packet,"linked":true}
	return fail("Invalid notebook restore phase.")

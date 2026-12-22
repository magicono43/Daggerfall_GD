extends RefCounted
## MAGIC owns the current anchor and one genuinely unfinished paid interaction.
## Destination records are not snapshots of character or destination gameplay.
const VERSION := "magic-recall-native-v1"
const D = preload("res://scripts/magic/definitions.gd")
const Context = preload("res://scripts/save/native_context.gd")
const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const Hash = preload("res://scripts/data/variant_resolution.gd")
var _core: WeakRef
var _scope := ""
var _anchor := {}
var _serial := 0
var _pending := {}
var _hold := 0
var _published := {}
signal changed()
signal arrival_resolved(session: String, result: Dictionary)
func _init(core: RefCounted) -> void: _core = weakref(core)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"recall_unavailable","reason":reason}
func bind(scope: String) -> void: _scope = scope
func retire(scope: String) -> void:
	if scope != _scope: return
	_close(); _anchor.clear(); _serial = 0; _scope = ""; _published.clear()
func open(payload: Dictionary, target: String, entry: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if payload.get("session") != _scope or target != c.player_actor or payload.caster != target or not c.casting.effect_request_current(payload): return fail("Recall requires the actual paid self-cast player adapter.")
	var token := {"session":_scope,"actor":target,"cast":payload.cast}
	if not _pending.is_empty(): return {"ok":true,"kind":"choice","actual":0} if _pending.token == token else fail("Another Recall interaction is unfinished.")
	var model: Dictionary = c.health_effects.model(entry.effect)
	if not model.ok: return model
	_pending = {"token":token,"policy":model.value.recall.duplicate(true),"effect":entry.effect,"signature":Hash.digest(model.value)}
	_hold = c.gates.acquire_menu_pause("recall-choice",_scope,["save"])
	changed.emit()
	return {"ok":true,"kind":"choice","actual":0}
func choice_projection() -> Dictionary:
	return {"ok":true,"active":not _pending.is_empty(),"token":_pending.get("token",{}).duplicate(true),"anchor":_anchor.duplicate(true)}
func current_anchor() -> Dictionary: return _anchor.duplicate(true)
func choose(token: Dictionary, action: String) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _pending.is_empty() or _pending.get("phase") == "arriving" or token != _pending.token or _scope != c.snapshot().session or action not in ["anchor","teleport","cancel"]: return fail("Exact current Recall choice required.")
	var result := {"ok":true,"kind":"canceled"}
	if action == "anchor":
		result = _capture()
	elif action == "teleport":
		if _anchor.is_empty(): result = fail("No Recall anchor has been set.").merged({"feedback":"missing"})
		else:
			var world: Dictionary = c.world.projection(_scope)
			if not world.ok: result = world
			elif world.state.layout != _anchor.layout: result = fail("Recall to another location is currently unavailable. Your anchor remains set.").merged({"feedback":"location"})
			else:
				_pending.phase = "arriving"
				result = c.world.crossing.recall(self,_anchor)
				if result.get("kind") == "pending" or _pending.is_empty(): return result
				if _pending.get("token") != token or _scope != c.snapshot().session: return fail("The Recall arrival's session retired.")
				return arrived(c.world.crossing,_anchor,result,false)
	_close()
	return result
func arrived(owner: Object, anchor: Dictionary, result: Dictionary, deferred: bool) -> Dictionary:
	if owner != _core.get_ref().world.crossing or not arrival_current(anchor): return fail("Retired Recall choice.")
	if result.ok and _pending.policy.consume: _anchor.clear()
	result.feedback = "arrived" if result.ok else "blocked"
	_close()
	if deferred: arrival_resolved.emit(_scope,result.duplicate(true))
	return result

func arrival_current(anchor: Dictionary) -> bool:
	return not _pending.is_empty() and _pending.get("phase") == "arriving" and _pending.token.session == _scope and _scope == _core.get_ref().snapshot().session and not _anchor.is_empty() and anchor == _anchor
func _capture() -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if _serial >= 9007199254740990: return fail("Recall anchor identity exhausted; old anchor retained.")
	var world: Dictionary = c.world.projection(_scope)
	var pose: Dictionary = c.placement.ground_context(_scope)
	if not world.ok: return world
	if not pose.ok: return pose
	var ground: RefCounted = c.placement._ground_owner.get_ref()
	var facing: Dictionary = ground.view.capture_facing(_scope)
	if not facing.ok: return fail("Current authoritative facing unavailable; old anchor retained.")
	facing.erase("ok")
	var candidate: Dictionary = Plain.normalize({"id":"anchor-"+str(_serial+1),"actor":c.player_actor,"layout":world.state.layout,"frame":Frame.FRAME,"position":Context.vector(pose.position-c.world.spatial.translation),"facing":facing,"effect":_pending.effect,"signature":_pending.signature})
	if not _valid_anchor(candidate): return fail("Captured destination is invalid; old anchor retained.")
	_serial += 1; _anchor = candidate
	return {"ok":true,"kind":"anchor-set","anchor":candidate.duplicate(true)}
func _close() -> void:
	_pending.clear()
	var held := _hold; _hold = 0
	if held != 0: _core.get_ref().gates.release(held,"recall-choice")
	changed.emit()
static func _valid_anchor(a: Dictionary) -> bool:
	if not D.keys(a,["id","actor","layout","frame","position","facing","effect","signature"]) or not D.IDs.valid_id(a.id) or not D.IDs.valid_id(a.actor) or not a.layout is String or a.layout.is_empty() or a.frame != Frame.FRAME or not Context.finite_vector(a.position,Frame.MAX_LOCAL_METRES) or not D.IDs.valid_id(a.effect) or not a.signature is String or a.signature.length() != 64: return false
	return D.keys(a.facing,["version","yaw","pitch"]) and a.facing.version == 1 and (a.facing.yaw is float or a.facing.yaw is int) and (a.facing.pitch is float or a.facing.pitch is int) and is_finite(float(a.facing.yaw)) and is_finite(float(a.facing.pitch)) and absf(a.facing.yaw) <= 180.0 and absf(a.facing.pitch) <= 89.0
func save_revision(_session: String) -> String: return Hash.digest([_anchor,_serial,_pending])
func save_capture(request: Dictionary) -> Dictionary:
	if not _core.get_ref()._save_capture or request.get("session") != _scope or not _pending.is_empty(): return fail("Unfinished Recall choice/arrival blocks native capture.")
	return {"ok":true,"payload":{"schema":VERSION,"serial":_serial,"anchor":_anchor.duplicate(true)}}
func save_validate(p: Dictionary) -> Dictionary:
	if not Plain.plain(p) or not D.keys(p,["schema","serial","anchor"]) or p.schema != VERSION or not D.N.integer(p.serial,0,9007199254740990) or not p.anchor is Dictionary: return fail("Current native Recall schema required.")
	if not p.anchor.is_empty():
		if not _valid_anchor(p.anchor) or p.anchor.id != "anchor-"+str(int(p.serial)): return fail("Invalid current anchor identity/frame/pose.")
		var read: Dictionary = _core.get_ref().health_effects.model(p.anchor.effect)
		if not read.ok or Hash.digest(read.value) != p.anchor.signature: return fail("Required Recall definition/profile changed; explicit configuration recovery required.")
	return {"ok":true}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/recall",{})
	if p.get("schema") != VERSION: return fail("Current native Recall participant required.")
	if not p.anchor.is_empty() and p.anchor.actor != payloads.get("base/character",{}).get("player"): return fail("Recall anchor belongs to another actor.")
	return {"ok":true}
func save_restore_dependencies(p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[] if p.anchor.is_empty() else [{"participant":"base/character","scope":"character","kind":"actor","id":p.anchor.actor}],"later":[]}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact current Recall reconstruction required.")
	if packet.phase == "hydrate":
		var checked := save_validate(packet.payload)
		if not checked.ok or not _anchor.is_empty() or not _pending.is_empty(): return fail("Clean compatible Recall owner required.")
		_scope = packet.ticket.scope; _serial = int(packet.payload.serial); _anchor = packet.payload.anchor.duplicate(true); _published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link" and _published == packet.ticket:
		_published.clear(); return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported Recall reconstruction phase.")

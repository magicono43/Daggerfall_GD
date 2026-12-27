extends RefCounted
## ECON-009/019. Membership in coverage establishes a known account and
## empty property facts, never permission to visit, trade or use storage.
const Geo = preload("res://scripts/data/geography_inputs.gd")
const Money = preload("res://scripts/data/item_capacity_tender.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const Maps = preload("res://scripts/world/place_maps.gd")
const RECORD := "base/economy"
const VERSION := "regional-accounts-v1"
const MAX_AMOUNT := 9007199254740991 # Exact native JSON integer domain.
var _core: WeakRef
var _scope := ""
var _data: RefCounted
var _ticket := -1
var _facts := {}
var _linked := false
var revision := 0

func _init(core: RefCounted) -> void:
	_core = weakref(core)

func retire(scope: String) -> void:
	if scope != _scope: return
	_scope = ""
	_data = null
	_ticket = -1
	_linked = false
	_facts.clear()
	revision = 0

static func failure(reason: String, kind := "invalid_economy") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

# The implicit domain is geography.inputs and local is path#record.
# Saving local -> originating package retains the entire definition key.
func _baseline(character: Variant) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var data: RefCounted = core.items.definitions
	if data == null or data != core.actors.definitions or not IDs.valid(character):
		return failure("A published character and monetary policy are required.")
	var ticket: int = data.content_ticket()
	var regions: Dictionary = data.point_query(Geo.DOMAIN,{"op":"region-origins"})
	var money: Dictionary = data.query(Money.DOMAIN,"profiles","baseline-money")
	if ticket < 0 or not regions.ok or not money.ok or ticket != data.content_ticket():
		return failure("Regional accounts require the current map and currency.")
	var policy: Dictionary = money.record.value
	if policy.get("kind") != "money" or not policy.get("unit") is String or policy.unit.is_empty():
		return failure("Unsupported regional accounting unit.")
	var coverage: Variant = regions.get("origins")
	if not coverage is Dictionary or coverage.is_empty() or coverage.size() > 65536:
		return failure("Incomplete regional account coverage.")
	for key in coverage:
		if not Geo.valid_ref(key) or not coverage[key] is String or coverage[key].is_empty():
			return failure("Invalid regional account identity.")
	coverage.sort()
	return {"ok":true,"payload":{"schema":VERSION,"character":character,"unit":policy.unit,
		"coverage":coverage,"balances":{},"property":{}}}

func _install(scope: String, facts: Dictionary, linked: bool) -> void:
	_scope = scope
	_data = _core.get_ref().items.definitions
	_ticket = _data.content_ticket()
	_facts = facts.duplicate(true)
	_facts.balances.sort()
	_linked = linked
	revision = 1

func _bound(scope: String, character: String) -> bool:
	var core: RefCounted = _core.get_ref()
	return not scope.is_empty() and _scope == scope and _data == core.items.definitions and _data == core.actors.definitions and _ticket == _data.content_ticket() and character == _facts.character and core.snapshot().session == scope

func ready(scope: String, character: String) -> bool:
	return _linked and _bound(scope,character) and _core.get_ref().world.discovery.belongs_to(scope,character)

func initialize(owner: Object, ticket: Dictionary, character: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.fresh_entry_current(owner,ticket) or not owner.has_method("accounts_current") or not owner.accounts_current(ticket,character):
		return failure("Complete the starting grants before preparing regional accounts.")
	if not core.actors.save_characters.reserved(owner,ticket,character) or not core.world.discovery.belongs_to(ticket.scope,character):
		return failure("Regional accounts require the current fresh character.")
	if not _scope.is_empty():
		return {"ok":true} if ready(ticket.scope,character) else failure("Regional accounts already bound.")
	var candidate := _baseline(character)
	if not candidate.ok: return candidate
	if not core.fresh_entry_current(owner,ticket) or not owner.accounts_current(ticket,character) or not core.world.discovery.belongs_to(ticket.scope,character):
		return failure("Fresh character changed during account preparation.")
	_install(ticket.scope,candidate.payload,true)
	return {"ok":true}

func _read(scope: String, character: String) -> Dictionary:
	if _scope.is_empty(): return failure("Regional accounts unavailable.","unavailable")
	var core: RefCounted = _core.get_ref()
	if not ready(scope,character) or not core.snapshot().ready or core.busy():
		return failure("Regional accounts changed.","stale")
	return {"ok":true,"character":character,"revision":revision,"unit":_facts.unit}

func account(scope: String, character: String, region: String) -> Dictionary:
	var result := _read(scope,character)
	if not result.ok: return result
	if not _facts.coverage.has(region): return failure("Unknown account region.","unknown_region")
	result.region = _identity(region)
	result.deposit = _facts.balances.get(region,0)
	result.debt = 0
	result.loan = null
	result.due = null
	result.defaulted = false
	return result

func property(scope: String, character: String) -> Dictionary:
	var result := _read(scope,character)
	if result.ok:
		result.homes = []
		result.ship = null
		result.storage = []
	return result

func _identity(key: String) -> Dictionary:
	return {"domain":Geo.DOMAIN,"local":key,"record":key.get_slice("#",1),"package":_facts.coverage[key]}

func status(scope: String, character: String, locale: String) -> Dictionary:
	var result := _read(scope,character)
	if not result.ok: return result
	result.rows = []
	for key: String in _facts.balances:
		var region := Geo.resolve_identity(_data,_identity(key))
		if not region.ok or region.record.value.kind != "region": return failure("Account region unavailable.")
		var label: String = Maps.localized(region.record.value.data,locale).name
		result.rows.append({"region":key,"label":label,"deposit":_facts.balances[key],"debt":0,"due":null})
	return result

func save_revision(scope: String) -> String:
	return str(revision) if scope == _scope and _linked else ""

func save_capture(request: Dictionary) -> Dictionary:
	if not _core.get_ref()._save_capture or not ready(request.session,request.identity.character):
		return failure("Current settled character accounts required.")
	return {"ok":true,"payload":_facts.duplicate(true)}

func save_validate(payload: Dictionary) -> Dictionary:
	var base := _baseline(payload.get("character"))
	if not base.ok: return base
	if not payload.get("balances") is Dictionary or not payload.get("coverage") is Dictionary or not payload.get("property") is Dictionary:
		return failure("Regional balances required.")
	for key in payload.balances:
		var amount: Variant = payload.balances[key]
		if not base.payload.coverage.has(key) or not amount is int or amount <= 0 or amount > MAX_AMOUNT:
			return failure("Invalid regional balance.")
	base.payload.balances = payload.balances
	if payload != base.payload: return failure("Incompatible accounts, property, currency or region origins.")
	return {"ok":true}

func save_restore_dependencies(_payload: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[],"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return failure("Stale account restore.")
	var character: String = packet.selection.reference.identity.character
	if packet.phase == "hydrate" and _scope.is_empty() and packet.payload.character == character and save_validate(packet.payload).ok:
		_install(packet.ticket.scope,packet.payload,false)
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link" and not _linked and _bound(packet.ticket.scope,character):
		_linked = true
		return {"ok":true,"request":packet,"linked":true}
	return failure("Incompatible regional account restore.")

extends RefCounted
## ITEM authority: possessions, collection collaborators and versioned SAVE participant.
const Data = preload("res://scripts/data/item_construction.gd")
const Formula = preload("res://scripts/rule/item_formulas.gd")
const IDs = preload("res://scripts/item/identity_allocator.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
var definitions: RefCounted
var _core: WeakRef
var _allocator := IDs.new()
var _possessions: Dictionary = {}
var _receipts: Dictionary = {}
var _contexts: Dictionary = {}
var _operation: Dictionary = {}
var _scope := ""
var _serial := 0
var _fresh_inventory := {}
var _ordinary_proof := {}
var encounter_scans := 0
var quest := preload("res://scripts/item/quest_custody.gd").new(self)

## QUEST-006 only reads carried units. Use current membership once, without
## copying possessions or disclosing protected state to the caller.
func quest_units(scope: String, kind: String, selector: String, minimum: int) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if scope != _scope or scope != c.gates.session or kind not in ["category","exact"] or minimum <= 0:
		return {"ok":false,"kind":"invalid_objective"}
	var binding: Dictionary = c.interactions.player_inventory_context(scope,c.player_actor)
	if not binding.ok: return binding
	var inventory: Dictionary = collections._container(binding.requester.get_ref(),binding.context,binding.context.inventory)
	if not inventory.ok: return inventory
	var now: int = c.calendar.query().timestamp
	var count := 0
	for key: String in collections._members.get(collections._key(binding.context.inventory),{}):
		var item: Dictionary = _possessions[key]
		count += objective_units(item,kind,selector,now)
		if count >= minimum: break
	return {"ok":true,"value":count >= minimum}

static func objective_units(item: Dictionary, kind: String, selector: String, now: int) -> int:
	if item.definition.get("domain") != "item-spell.inputs" or item.state.quest or not item.state.bindings.is_empty(): return 0
	if item.state.expiry != 0 and item.state.expiry <= now: return 0
	var key: String = item.category if kind == "category" else item.definition.record
	return item.quantity if key == selector else 0

## Narrow read capability for MAGIC-011. Uses stable template identity and actual
## custody; names, equipment appearance and the entire source catalog grant none.
func spellbook_access(scope: String, actor: String, templates: Array) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	if scope != _scope or scope != c.snapshot().session or actor != c.player_actor: return {"ok":false,"allowed":false,"reason":"Current ITEM spellbook access is unavailable."}
	var binding: Dictionary = c.interactions.player_inventory_context(scope,actor)
	if not binding.ok: return {"ok":false,"allowed":false,"reason":"The actor's admitted inventory is unavailable."}
	var inventory: Dictionary = collections._container(binding.requester.get_ref(),binding.context,binding.context.inventory)
	if not inventory.ok: return {"ok":false,"allowed":false,"reason":"The actor's admitted inventory is unavailable."}
	for key: String in collections._members.get(collections._key(binding.context.inventory),{}):
		var record: Dictionary = _possessions[key]
		var source: Dictionary = record.get("definition",{})
		if source.get("domain") == "item-spell.inputs" and source.get("record") in templates: return {"ok":true,"allowed":true,"reason":""}
	return {"ok":true,"allowed":false,"reason":"A spellbook item is required. Knowledge remains available for inspection."}

## The reservation lives only across this synchronous owner handoff. A provider
## that yields owns the exact unfinished work, never blanket permission to mutate.
var _using := {}

## One ordered, detached read per opening or relevant change. Only eligible
## item identities, observable properties and disclosed labels leave ITEM.
## In particular a potion payload and a hidden power never enter the page.
func quick_choices(scope: String, actor: String, locale: String) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	var binding: Dictionary = core.interactions.player_inventory_context(scope,actor)
	if not binding.ok: return binding
	var context_: Dictionary = binding.context
	var owner: Object = binding.requester.get_ref()
	var read: Dictionary = collections.projection(owner,context_,context_.inventory)
	if not read.ok: return read
	var generation: int = core.interactions.player_inventory_binding()
	var rows := []
	for r: Dictionary in read.entries:
		if not r.state.enchanted and r.kind != "potion": continue
		if not special_record(r) or not collections.access(owner,context_,r).ok: continue
		if r.kind=="potion" and not dose_allowed(r): continue
		var facts: Dictionary = enchantments.used_disclosure(r) if r.state.enchanted else utility.disclosure(r,locale)
		if not facts.ok or not facts.get("applicable",false): continue
		var target := {"session":scope,"actor":actor,"binding":generation,"inventory":context_.inventory.duplicate(true),
			"context":context_.context,"id":r.id.duplicate(true),"item_revision":r.revision,
			"quantity":r.quantity,"use_action":"enchantment" if r.state.enchanted else "potion","content":definitions.content_ticket()}
		var row := {"target":target,"name":facts.name,"quantity":r.quantity}
		if r.state.enchanted:
			row.condition = r.condition
			row.maximum = r.maximum_condition
			if r.state.knowledge.identity:
				row.details = facts.details
				if r.kind in ["weapon","armor"]:
					row.material_display = {"definition":r.definition,"profile":r.profile,"kind":r.kind,"category":r.category,"material":r.material}
		rows.append(row)
	return {"ok":true,"rows":rows,"owner":binding.requester,"binding":generation,"serial":_serial,"revision":quick_revision()}

## Conservative invalidation for visible inventory rows, including condition
## and light progress. This never authorizes an action on a captured item.
func dose_allowed(record: Dictionary) -> bool:
	if record.state.knowledge.get("identity",false): return true
	var read := definition(record.profile)
	return read.ok and not read.record.value.special.get("require_identification",false)

func inventory_revision() -> int:
	return _serial

## A burning light updates progress every live interval. It can advance
## only its own captured revision and only over uninterrupted burn ticks.
func quick_revision() -> int:
	return _serial - light.progress_steps

func quick_target(target: Dictionary, revision: int, serial: int) -> Dictionary:
	if target.content != definitions.content_ticket() or revision != quick_revision(): return {}
	var current := target.duplicate(true)
	if light.active == _id_key(current.id): current.item_revision += _serial-serial
	return current

func use_item(owner: Object, target: Dictionary, action := "", shell: RefCounted = null) -> Dictionary:
	if not is_instance_valid(owner): return fail("A current inventory is required.","stale_session")
	var core: RefCounted = _core.get_ref()
	if not core.health_effects.potions.capture_ready() and not core.health_effects.potions.retry_current(target):
		return core.health_effects.potions.pending_notice()
	if not _using.is_empty() or not _operation.is_empty(): return fail("Finish the current item action.","opening")
	_using = {"owner":weakref(owner),"target":target.duplicate(true),"spent":false}
	if shell != null: _using.shell = weakref(shell)
	var resolved := resolve_use(owner,target,action)
	if resolved.ok and resolved.window != "spellbook":
		var c: RefCounted = _core.get_ref()
		var r: Dictionary = resolved.record
		if r.state.quest and not quest.can_report(r,"@quest:used"):
			_using.clear()
			return fail("Finish the pending quest action.","busy")
		match resolved.window:
			"quest":
				resolved = {"ok":true,"kind":"intercepted"} if quest.report(r,"@quest:used") else fail("Another item action is pending.","busy")
			"reader","recipe","map":
				resolved = c.world.readables.use(shell,owner,target,resolved) if shell != null and c._calendar_owner != null and c._calendar_owner.get_ref() == shell else fail("Reading is unavailable.")
				if r.state.quest and resolved.ok: quest.report(r,"@quest:used")
			"drug","potion":
				resolved = preload("res://scripts/magic/potion_use.gd").drink(c,owner,target,r)
			"light","refuel":
				resolved = light.use(owner,target,r,shell)
			"enchantment":
				resolved = enchantments.use(target.actor,r)
			_: resolved = fail("This item action is unavailable.","unsupported_use")
	_using.clear()
	return resolved

func use_current(owner: Object, target: Dictionary) -> bool:
	return not _using.is_empty() and not _using.spent and _using.owner.get_ref() == owner and _using.target == target and _scope == target.session

## The same admission for Inventory, G and the final pre-delivery fence.
## Resolve remote facts first. Access callbacks may close the window, rebind
## the requester or change the unit, so compare live state afterwards.
func potion_access(owner: Object, target: Dictionary, record: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var stale := fail("Select an available potion.","stale_item")
	if not target.get("session") is String or not target.get("actor") is String or target.has("merchant"): return stale
	for field in ["binding","content","quantity","item_revision"]:
		if not target.get(field) is int: return stale
	var binding: Dictionary = c.interactions.player_inventory_context(target.session,target.actor)
	if not binding.ok or binding.requester.get_ref() != owner: return stale
	var carried: bool = target.inventory == binding.context.inventory and target.context == binding.context.context
	var source := {}
	if not carried:
		if target.get("remote") != true:
			return fail("Take this potion before drinking it.","retrieve_before_use")
		source = c.interactions.potion_source(owner,target)
		if source.is_empty(): return fail("Take this potion before drinking it.","retrieve_before_use")
	elif target.get("remote",false): return stale
	if not is_instance_valid(owner) or c.busy() or c._save_capture or _scope != target.session or c.player_actor != target.actor: return stale
	if target.get("binding") != c.interactions.player_inventory_binding() or target.get("content") != definitions.content_ticket(): return stale
	if target.get("quantity") != record.quantity or record.quantity < 1 or record.revision != target.item_revision or record.id != target.id: return stale
	var key := _id_key(record.id)
	if _possessions.get(key) != record or not collections._members.get(_id_key(target.inventory),{}).has(key): return stale
	if record.custody.context != target.context or record.custody.container != target.inventory or record.state.quest or record.state.provenance.has("merchandise") or not record.state.bindings.is_empty(): return stale
	if outdoor.held(key) or coatings.locked(record.id) or utility.identification_pending(record.id) or not condition.mutation_status({},record).ok:
		return fail("Finish the pending item action first.","required_followup_pending")
	if _using.has("shell"):
		var shell: RefCounted = _using.shell.get_ref()
		if shell == null or not shell.item_window_current(target,"inventory" if target.has("remote") else "magic_item"): return stale
	return {"ok":true,"source":source}

## Only the exact checked dose/map may be retired. Publication is callback-free:
## decreasing the load has no acquisition, tender or destination admission.
func consume_use(owner: Object, target: Dictionary) -> Dictionary:
	var drinking: bool = owner == _core.get_ref().health_effects.potions and owner.spending(target)
	if not drinking and not use_current(owner,target):
		return fail("No matching item action.","stale_item")
	var key := _id_key(target.id)
	var r: Dictionary = _possessions.get(key,{})
	if r.is_empty() or r.kind not in ["drug","potion","map"] or r.revision != target.item_revision or r.custody.context != target.context or r.custody.get("container") != target.inventory:
		return fail("The selected unit is no longer available.","stale_item")
	if r.kind == "potion" and (not drinking or r.quantity != target.quantity): return fail("No committed drink.","stale_item")
	if not _using.is_empty(): _using.spent = true
	retire_used_unit(key)
	return {"ok":true,"committed":true,"kind":"consumed"}

func retire_used_unit(key: String) -> void:
	if key == light.active: light.retire()
	var r: Dictionary = _possessions[key]
	var container := _id_key(r.custody.container)
	if r.quantity > 1:
		r.quantity -= 1
		r.revision += 1
	else:
		collections._members[container].erase(key)
		collections._ordered[container].erase(key)
		_possessions.erase(key)
		utility.retire_identity(key)
		condition._profiles.erase(key)
		condition._episodes.erase(key)
	collections._containers[container].revision += 1
	collections._serial += 1
	_serial += 1
	_ordinary_proof.clear()

## Resolution is read-only. No probing a handler by calling it, or falling
## through to an unrelated behavior after rejection, cancellation or payment.
func resolve_use(owner: Object, target: Dictionary, action := "") -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	var scope: String = str(target.get("session",""))
	var actor: String = str(target.get("actor",""))
	var binding: Dictionary = core.interactions.player_inventory_context(scope,actor)
	if not binding.ok or binding.requester.get_ref() != owner or core.busy() or core._save_capture:
		return fail("The selected inventory is no longer available.","stale_session")
	if target.has("binding") and target.binding != core.interactions.player_inventory_binding():
		return fail("The selected inventory is no longer available.","stale_session")
	# An explicit choice on a dual-purpose unit survives callers that omit
	# the optional action. A conflicting second choice cannot change it.
	if target.has("use_action"):
		if not target.use_action is String or target.use_action.is_empty() or (not action.is_empty() and action != target.use_action):
			return fail("This item has no available use action.","unsupported_use")
		action = target.use_action
	if not target.get("id") is Dictionary:
		return fail("Select an item to use.","invalid_selection")
	var found := inspect(scope,target.id)
	if not found.ok: return found
	var item: Dictionary = found.record
	if item.revision != target.get("item_revision") or item.custody.get("container") != target.get("inventory") or item.custody.context != target.get("context"):
		return fail("The selected item has changed or moved. Select it again.","stale_item")
	var access: Dictionary = collections.access(owner,{"session":scope,"context":target.context},item)
	if not access.ok: return fail("The selected item is no longer accessible.",access.get("kind","unauthorized"))
	if utility.identification_pending(item.id):
		return fail("Finish identifying this item first.","required_followup_pending")
	if item.state.quest and target.inventory==binding.context.inventory and quest.current(item):
		var policy: String = quest.links[_id_key(item.id)].use
		if policy=="intercept" and action=="": return {"ok":true,"action":"quest","window":"quest","record":item,"inventory":"stay"}
		if policy=="read" and action in ["","reader"]:
			return {"ok":true,"action":"reader","window":"reader","record":item,"payload":item.state.contents,"inventory":"stay"}
	if item.state.quest or not item.state.bindings.is_empty():
		return fail("This item requires its own use behavior.","unsupported_use")
	if not ordinary_encounter_record(item):
		if not special_record(item): return fail("This item requires its own use behavior.","unsupported_use")
		var carried: bool = target.inventory == binding.context.inventory and target.context == binding.context.context
		if item.kind == "potion":
			var admission := potion_access(owner,target,item)
			if not admission.ok: return admission
		elif not carried:
			if item.kind not in ["book","recipe"]: return fail("Take this item before using it.","retrieve_before_use")
			if not core.interactions.read_lease_current(owner,target): return fail("This item is no longer accessible.","stale_world_access")
		if item.kind in ["drug","potion"] and not dose_allowed(item): return fail("Identify this item before using it.","unidentified")
		var window: String = {"book":"reader","recipe":"recipe","map":"map","potion":"potion","drug":"drug"}.get(item.kind,"")
		if item.kind == "oil": window = "refuel"
		if item.state.resources.has("fuel"): window = "light"
		if item.state.enchanted and (window.is_empty() or action == "enchantment") and enchantments.can_use(item): window = "enchantment"
		if window.is_empty() or (not action.is_empty() and action != window): return fail("This item has no available use action.","unsupported_use")
		return {"ok":true,"action":window,"window":window,"record":item,"payload":item.state.contents,"inventory":"stay"}
	var profile := definition(item.profile)
	var declared: Dictionary = profile.get("record",{}).get("value",{})
	var default_action: String = declared.get("default_action",Data.OPEN_SPELLBOOK) if declared.get("kind") == "spellbook" else "none"
	if default_action == "none" or (not action.is_empty() and action != default_action):
		return fail("This item has no available use action.","unsupported_use")
	match default_action:
		Data.OPEN_SPELLBOOK:
			if item.kind != "spellbook" or item.definition.domain != "item-spell.inputs" or item.definition.record != declared.template:
				return fail("The selected item is not a qualified spellbook.","unsupported_use")
			if target.inventory != binding.context.inventory or target.context != binding.context.context:
				return fail("Take this spellbook before using it.","retrieve_before_use")
			return {"ok":true,"action":Data.OPEN_SPELLBOOK,"window":"spellbook","inventory":"yield","template":declared.template}
	return fail("The selected item action is unavailable.","unsupported_use")

static func initialize_contents(record: Dictionary, v: Dictionary) -> void:
	match record.kind:
		"drug","ingredient","potion","recipe": Data.ALCHEMY.apply(record,v)
		"book","map": Data.READABLES.apply(record,v)
		"oil": record.state.contents = {"substance":v.special.substance,"volume":int(v.special.volume)}
		"light","religious":
			if v.has("special"): record.state.resources = Data.LIGHT.initial(v.special)

## Only constructor-backed states, never arbitrary semantic records. This
## same predicate guards movement, reset, encounter readiness and restore.
func special_record(r: Dictionary) -> bool:
	var s: Dictionary = r.state
	if s.quest or not s.bindings.is_empty() or r.category == "semantic": return false
	if (s.summoned or s.expiry != 0) and not s.enchanted: return false
	if not s.enchanted and r.kind not in Data.SPECIAL_TYPES: return false
	var read := _profile(r.profile)
	if not read.ok or read.profile.get("type") != r.kind or read.key != r.definition: return false
	if r.quantity != 1 and read.profile.identity != "stack": return false
	if r.kind in ["light","religious"]:
		if read.profile.has("special"):
			if not Data.LIGHT.valid(r,read.profile.special): return false
		elif s.resources.keys().any(func(k): return k in ["lit","progress_ms","progress_ns","fuel"]): return false
	if r.kind == "oil":
		var bottle: Dictionary = read.profile.special
		if not N.integer(s.contents.get("volume"),0 if bottle.empty == "retain" else 1,int(bottle.volume)): return false
	if r.kind in ["light","oil"] and s.enchanted: return false
	if s.enchanted: return enchantments.validate(r)
	# Plain jewelry can be worn too. Equipment validates the actual slot
	# and native_state joins every equipped flag to its unique arrangement.
	if s.equipped and r.kind != "accessory": return false
	var origin: Dictionary = stock.origin(r)
	if s.provenance!=origin: return false
	var expected := r.duplicate(true)
	expected.state = preload("res://scripts/data/item_collections.gd").ordinary_state()
	expected.state.equipped = s.equipped
	expected.state.provenance = origin
	initialize_contents(expected,read.profile)
	if r.kind == "oil": expected.state.contents.volume = s.contents.volume
	if r.kind in ["drug","potion"] and s.knowledge.get("identity") == true: expected.state.knowledge.identity = true
	if expected.state.resources.has("fuel"):
		for field in expected.state.resources: expected.state.resources[field] = s.resources[field]
	return expected.state == s and expected.value == r.value

## Cached by ITEM publication revision; sensing asks this point query frequently.
## It proves absence of unsupported ITEM effect/quest sources, not MAGIC success.
func ordinary_encounter_state(scope: String) -> Dictionary:
	if scope != _scope or scope.is_empty(): return {"ok":false}
	if _ordinary_proof.get("revision") == _serial: return _ordinary_proof.duplicate()
	encounter_scans += 1
	for key in _possessions:
		var record: Dictionary = _possessions[key]
		if record.state.quest and quest.current(record): continue
		if not ordinary_encounter_record(record) and not utility.qualified_record(record): return {"ok":false,"kind":"unsupported_encounter_possession"}
	_ordinary_proof = {"ok":true,"revision":_serial}
	return _ordinary_proof.duplicate()

static func ordinary_encounter_record(record: Dictionary) -> bool:
	var s: Dictionary = record.get("state",{})
	if s.has("coating") and not preload("res://scripts/data/item_collections.gd").coating_shape(record): return false
	var supported: bool = record.get("kind") in ["weapon","armor","clothing","ammo","spellbook"] or (record.get("kind") == "money" and record.get("money",{}).get("form") in ["coin","letter"])
	return supported and s.get("quest") == false and s.get("enchanted") == false and s.get("summoned") == false and s.get("expiry") == 0 and s.get("bindings",{}).is_empty() and s.get("contents",{}).is_empty() and s.get("resources",{}).is_empty()
var collections: RefCounted
var capacity: RefCounted
var money: RefCounted
var persistence: RefCounted
var condition: RefCounted
var loot: RefCounted
var equipment: RefCounted
var utility: RefCounted
var light := Data.LIGHT.new(self)
var coatings := preload("res://scripts/item/weapon_coatings.gd").new(self)
var enchantments := preload("res://scripts/item/enchantments.gd").new(self)
var stock := preload("res://scripts/item/merchant_stock.gd").new(self)
var visit_custody := preload("res://scripts/item/visit_custody.gd").new(self)
var outdoor := preload("res://scripts/item/outdoor_drops.gd").new(self)
var ammunition: RefCounted
var bow_restore: RefCounted

func _init(core: SessionLifecycle) -> void:
	_core = weakref(core)
	loot = preload("res://scripts/item/loot_assignment.gd").new(self)
	collections = preload("res://scripts/item/collections.gd").new(self)
	capacity = preload("res://scripts/item/capacity.gd").new(self)
	money = preload("res://scripts/item/money.gd").new(self)
	persistence = preload("res://scripts/item/persistence.gd").new(self)
	condition = preload("res://scripts/item/condition.gd").new(self)
	equipment = preload("res://scripts/item/equipment.gd").new(self)
	utility = preload("res://scripts/item/magic_utility.gd").new(self)
	ammunition = preload("res://scripts/item/ammunition.gd").new(self)
	bow_restore = preload("res://scripts/item/bow_restore.gd").new(self)
	core.retiring.connect(ammunition.retire)

## Durable requester identity comes from CORE-validated exclusive custody claims.
## Runtime Objects authorize a call, but never identify a retained operation.
func operation_key(owner: Object, request: Dictionary) -> String:
	var binding: Dictionary = _contexts.get(owner.get_instance_id(),{})
	var declared: Dictionary = binding.get("contexts",{}).get(request.get("context"),{})
	if declared.is_empty():
		var access: Dictionary = _core.get_ref().interactions.authorization(owner,request)
		if access.ok: declared = access.value
	return str(declared.get("custody",""))+":"+str(request.get("context",""))+":"+str(request.get("request",""))

func service_binding() -> Dictionary:
	return {"role":"item-construction","owner":"ITEM","lifetime":"session","required":true,"ready":true,"provider":self,"formula_hooks":Formula.HOOKS.duplicate(),"random_purposes":["loot"]}

static func empty_inventory_context(v: Dictionary) -> bool:
	return v.get("pool") is Array and v.pool.is_empty() and ordinary_inventory_context(v)

static func ordinary_inventory_context(v: Dictionary) -> bool:
	if not v.get("pool") is Array or (not v.pool.is_empty() and not Data.keys(v.pool)): return false
	if v.has("money"):
		var ops := ["custody","tender"] if v.get("custody")=="m2-player" and v.has("capacity") else ["custody"]
		if not v.money is Dictionary or v.money.get("operations")!=ops or v.money.get("provider")!="builtin.physical-coins-v1" or v.money.get("letters")!=(["merchant-letter"] if ops.has("tender") else []): return false
	return v.size() == 7+int(v.has("capacity"))+int(v.has("money")) and Data.Paths.valid_id(v.get("id","")) and v.get("worn") == false and v.get("copy") == false and v.get("collections") == {"provider":"builtin.ordinary-v1","types":[]} and v.get("equipment") == {"contract":"equipment-transition-v1","actor":v.get("id"),"layout":"stock","provider":"builtin.walking-inventory-v1"} and (not v.has("capacity") or v.capacity == carried_encounter_binding(v.get("id",""))) and Data.Paths.valid_id(v.get("custody",""))

func fresh_inventory_current(scope: String) -> bool:
	var core: RefCounted = _core.get_ref()
	return not _fresh_inventory.is_empty() and scope == _scope and core.fresh_entry_current(core.provider,_fresh_inventory.ticket)

func fresh_inventory_actor(owner: Object, scope: String) -> String:
	return _fresh_inventory.declaration.id if owner == _core.get_ref().provider and fresh_inventory_current(scope) else ""

func release_fresh_inventory(owner: Object, ticket: Dictionary) -> Dictionary:
	if not _core.get_ref().fresh_entry_current(owner,ticket) or _fresh_inventory.get("ticket") != ticket or not _fresh_inventory.get("result",{}).get("ok",false): return fail("Unfinished fresh inventory delivery.")
	_fresh_inventory.clear()
	return {"ok":true}

static func carried_encounter_binding(actor: String) -> Dictionary:
	return {"kind":"carried","actor":actor,"profile":"baseline-capacity","access":"baseline-access","wagon":"","exit":""}

func fresh_enemy_service(owner: Object, ticket: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.fresh_entry_current(owner,ticket): return {"ok":false}
	var binding: Dictionary = _contexts.get(core.enemies.get_instance_id(),{})
	return {"ok":true,"service":{"role":"m2-npc-inventory","owner":"NPC","lifetime":"session","ready":true,"required":true,"provider":core.enemies,"item_contexts":binding.get("contexts",{}).values().duplicate(true)}}

## Only the captured fresh entry may deliver its explicit pre-M3 setup. The
## initialization record lives until the provider binds the resulting view.
func initialize_fresh_inventory(owner: Object, ticket: Dictionary, declaration: Dictionary, kit := {}) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if not core.fresh_entry_current(owner,ticket) or not ordinary_inventory_context(declaration): return fail("Exact fresh ordinary-inventory declaration required.")
	var Kit = preload("res://scripts/data/slice_item_kit.gd")
	var created: bool = kit.get("schema") == preload("res://scripts/item/starting_inventory.gd").SCHEMA
	if created and (not owner.has_method("starting_inventory_current") or not owner.starting_inventory_current(ticket,kit)): return fail("Unbound starting inventory.")
	if (kit.is_empty() and declaration.pool != []) or (not kit.is_empty() and ((not created and not Kit.reason(kit).is_empty()) or declaration.pool != Kit.pool(kit))): return fail("Captured kit must match the declared construction pool.")
	if not kit.is_empty() and not declaration.has("capacity"): return fail("Fresh slice possessions require actual carried-capacity admission.")
	if not _fresh_inventory.is_empty():
		return _fresh_inventory.result.duplicate(true) if _fresh_inventory.ticket == ticket and _fresh_inventory.declaration == declaration and _fresh_inventory.kit == kit else fail("Fresh inventory already initialized with different inputs.")
	if not _possessions.is_empty() or not collections._containers.is_empty() or not equipment._actors.is_empty(): return fail("Fresh inventory requires an empty ITEM scope.")
	var services := [service_binding(),{"role":"walking-inventory","owner":"LOC","lifetime":"session","required":true,"ready":true,"provider":owner,"item_contexts":[declaration.duplicate(true)]}]
	var bound := bind_services(ticket.scope,services)
	if not bound.ok: return bound
	_fresh_inventory = {"ticket":ticket.duplicate(true),"declaration":declaration.duplicate(true),"kit":kit.duplicate(true),"result":fail("Fresh inventory initialization incomplete.")}
	# Validate the complete captured outfit before allocating any possession.
	# Previews consume no random draws or item identities and never heal state.
	var previews := []
	for entry: Dictionary in kit.get("entries",[]):
		var request: Dictionary = Kit.construction(entry).merged({"session":ticket.scope,"context":declaration.id,"request":"slice-preview-"+entry.id})
		var checked := preview(owner,request)
		if not checked.ok: return checked
		previews.append(checked.record)
	var coins := []
	var supplies := []
	for entry: Dictionary in kit.get("supplies",[]):
		var checked := _fresh_spellbook(entry.profile,declaration)
		if not checked.ok: return checked
		supplies.append(checked.record); previews.append(checked.record)
	for entry: Dictionary in kit.get("coins",[]):
		var checked: Dictionary = money.prepare_fresh_coin(owner,ticket,entry,declaration)
		if not checked.ok: return checked
		coins.append(checked.record); previews.append(checked.record)
	var made: Dictionary = collections.execute(owner,{"session":ticket.scope,"context":declaration.id,"request":"fresh-empty-inventory","action":"create","name":"inventory"})
	if not made.ok: return made
	var view := {"session":ticket.scope,"context":declaration.id,"actor":declaration.id,"layout":"stock","inventory":made.collection.id.duplicate(true)}
	var arranged: Dictionary = equipment.initialize_empty(owner,ticket,view)
	if not arranged.ok: return arranged
	var plan := {}
	for index in previews.size():
		var candidate: Dictionary = previews[index].duplicate(true)
		candidate.custody = {"owner":declaration.custody,"context":declaration.id,"container":view.inventory}
		plan["fresh-preview-"+str(index)] = candidate
	var admission: Dictionary = capacity.validate(owner,{"session":ticket.scope,"context":declaration.id},plan)
	if not admission.ok: return admission
	if not kit.is_empty():
		for entry: Dictionary in kit.entries:
			var request: Dictionary = Kit.construction(entry).merged({"session":ticket.scope,"context":declaration.id,"request":"slice-kit-"+kit.id+"-"+entry.id})
			var item := construct(owner,request)
			if not item.ok: return item
			# The admitted kit and construction definition prove the grant.
			# A disposable entry name is not a property of the liquid.
			if not created and item.record.kind not in ["light","oil"]:
				_possessions[_id_key(item.record.id)].state.provenance.merge({"slice-kit":kit.id,"slice-entry":entry.id})
			var insertion := {"session":ticket.scope,"context":declaration.id,"request":"slice-insert-"+entry.id,"action":"insert","id":item.record.id,"quantity":item.record.quantity,"destination":view.inventory,"mode":"automatic"}
			var inserted: Dictionary = collections.execute(owner,insertion)
			if not inserted.ok: return inserted
			# Construction and insertion are accepted here. Current ITEM facts carry
			# identity/condition/custody; no completed grant receipt goes into SAVE.
			var accepted := accept_inventory_grant(owner,request,insertion)
			if not accepted.ok: return accepted
			if created and entry.has("slot"):
				var worn: Dictionary = equipment.dress(owner,ticket,view,item.record.id,entry.slot)
				if not worn.ok: return worn
	# Capacity admitted equipment, supplies and coin mass before any allocation.
	for index in supplies.size():
		var record: Dictionary = supplies[index].duplicate(true)
		var allocated: Dictionary = _allocator.allocate("stack")
		if not allocated.ok: return allocated
		record.id = allocated.id
		_possessions[_id_key(record.id)] = record
		var insertion := {"session":ticket.scope,"context":declaration.id,"request":"slice-supply-insert-"+kit.supplies[index].id,"action":"insert","id":record.id,"quantity":1,"destination":view.inventory,"mode":"automatic"}
		var inserted: Dictionary = collections.execute(owner,insertion)
		if not inserted.ok: return inserted
		collections.release_delivery(owner,insertion)
	# Capacity admitted the complete outfit and coin mass before any allocation.
	for index in coins.size():
		var record: Dictionary = coins[index].duplicate(true)
		var allocated: Dictionary = _allocator.allocate(record.identity_category)
		if not allocated.ok: return allocated
		record.id = allocated.id
		_possessions[_id_key(record.id)] = record
		var insertion := {"session":ticket.scope,"context":declaration.id,"request":"slice-coin-insert-"+kit.coins[index].id,"action":"insert","id":record.id,"quantity":record.quantity,"destination":view.inventory,"mode":"automatic"}
		var inserted: Dictionary = collections.execute(owner,insertion)
		if not inserted.ok: return inserted
		collections.release_delivery(owner,insertion)
	if created:
		# No continuing permission to construct or reissue the initial grants.
		services[1].item_contexts[0].pool = []
		_contexts[owner.get_instance_id()].contexts[declaration.id].pool = []
	_fresh_inventory.result = {"ok":true,"view":view,"services":services}
	collections.release_delivery(owner,{"session":ticket.scope,"context":declaration.id,"request":"fresh-empty-inventory","action":"create","name":"inventory"})
	return _fresh_inventory.result.duplicate(true)

## This creates only a mundane carried access item, not readable-book behavior,
## equipment, spells, enchantments or a general semantic grant interface.
func _fresh_spellbook(profile: String, declaration: Dictionary) -> Dictionary:
	var read := _profile(profile)
	if not read.ok or read.profile.kind not in ["spellbook","utility-supply"]: return fail("Required qualified supply profile unavailable.")
	var base: Dictionary = read.base
	var microkg: int = int(float(base.baseWeight)*500000)
	var kind: String = "spellbook" if read.profile.kind == "spellbook" else read.profile.supply.type
	var state: Dictionary = preload("res://scripts/data/item_collections.gd").ordinary_state()
	if read.profile.kind == "utility-supply":
		for field: String in read.profile.supply.knowledge: state.knowledge[field] = false
	return {"ok":true,"record":{"definition":read.key,"profile":profile,"stack_type":kind,"kind":kind,"category":"semantic","material":"","style":"","dye":"","condition":int(base.hitPoints),"maximum_condition":int(base.hitPoints),"value":int(base.basePrice),"weight_nanokg":microkg*1000,"weight_kg":float(microkg)/1000000.0,"state":state,"quantity":1,"identity_category":"stack","custody":{"owner":declaration.custody,"context":declaration.id},"revision":1,"pending_consumers":["contents-runtime","capacity","save"]}}

func bind_services(scope: String, services: Array) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	var pending := {}
	var custody_claims := {}
	var capacity_claims := {}
	var equipment_claims := {}
	var own_service := false
	for service: Dictionary in services:
		if service.get("provider") == self: own_service = service == service_binding()
		if not service.has("item_contexts"): continue
		if service.lifetime != "session" or service.get("ready") != true or not is_instance_valid(service.get("provider")) or not service.item_contexts is Array: return fail("Malformed item requester binding.")
		var owner: Object = service.provider
		if pending.has(owner.get_instance_id()): return fail("Duplicate requester binding.")
		var contexts := {}
		for raw: Variant in service.item_contexts:
			if not raw is Dictionary: return fail("Complete requester declaration required.")
			var retained_corpse: bool = raw.get("pool") == [] and raw.get("worn") == false and raw.get("copy") == false and raw.get("custody") == raw.get("id") and not raw.has("equipment") and not raw.has("capacity") and not raw.has("loot") and core != null and owner == core.enemies and core.corpses.read_context(scope,raw.get("id",""))
			var empty_source: bool = owner == core.enemies and core.enemies.resident_context_current(scope,raw)
			var world_custody: bool = owner == core.world and (core.world.fixtures.context_current(raw) or core.world.piles.context_current(raw) or core.world.treasure.context_current(raw))
			if raw.size() not in [5,6,7,8,9,10] or not Data.Paths.valid_id(raw.get("id","")) or not Data.Paths.valid_id(raw.get("custody","")) or (not Data.keys(raw.get("pool")) and not retained_corpse and not empty_source and not world_custody and not (owner == core.provider and empty_inventory_context(raw))) or typeof(raw.get("worn")) != TYPE_BOOL or typeof(raw.get("copy")) != TYPE_BOOL or contexts.has(raw.id): return fail("Complete unique context/custody/pool/worn/copy declaration required.")
			for field in raw:
				if field not in ["id","custody","pool","worn","copy","collections","capacity","money","equipment","loot"]: return fail("Unknown requester field.")
			if raw.has("loot") and (not raw.has("collections") or raw.has("capacity") or not loot.binding_valid(owner,raw.loot)): return fail("Explicit world loot source profiles and completion participant required.")
			if raw.has("equipment") and (not raw.has("collections") or not equipment.binding_valid(owner,raw.equipment)): return fail("Complete equipment transition participant required.")
			if raw.has("equipment"):
				if equipment_claims.has(raw.equipment.actor): return fail("One equipment inventory context per actor required.")
				equipment_claims[raw.equipment.actor] = true
			if raw.has("collections"):
				if not raw.has("collections") or not collections.binding_valid(owner,raw.collections): return fail("Complete collection provider contract required.")
			if raw.has("capacity") and (not raw.has("collections") or not capacity.binding_valid(owner,raw.capacity)): return fail("Complete capacity binding required.")
			if raw.has("capacity"):
				var storage_claim: String = raw.capacity.kind+":"+(raw.capacity.actor if raw.capacity.kind == "carried" else raw.capacity.wagon)
				if capacity_claims.has(storage_claim): return fail("One authoritative storage per actor/wagon required.")
				capacity_claims[storage_claim] = true
			if raw.has("money") and (not raw.has("collections") or not money.binding_valid(owner,raw.money)): return fail("Complete money binding required.")
			var claim: String = raw.custody+":"+raw.id
			if custody_claims.has(claim): return fail("Conflicting initial custody authority.")
			custody_claims[claim] = true
			for profile in raw.pool:
				var read := definition(profile)
				if not read.ok or read.record.value.kind not in ["template","spellbook","utility-supply"]: return fail("Unsupported explicit construction/supply pool.")
			contexts[raw.id] = raw.duplicate(true)
		pending[owner.get_instance_id()] = {"owner":weakref(owner),"contexts":contexts}
	if not pending.is_empty() and not own_service: return fail("Requesters require composed ITEM service.")
	_contexts = pending
	_scope = scope
	return {"ok":true}

func fail(reason: String, kind := "invalid_construction") -> Dictionary:
	return {"ok":false,"kind":kind,"reason":reason}

func bind_world_collection(owner: Object, scope: String, value: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.world or scope != _scope or not (core.world.piles.context_current(value) or core.world.fixtures.context_current(value)) or not money.binding_valid(owner,value.money): return fail("Current WORLD collection admission required.")
	var id: int = owner.get_instance_id()
	if not _contexts.has(id): _contexts[id] = {"owner":weakref(owner),"contexts":{}}
	if _contexts[id].contexts.has(value.id): return fail("WORLD custody already claimed.")
	_contexts[id].contexts[value.id] = value.duplicate(true)
	return {"ok":true}

## Fresh source admission is bounded by WORLD's exact CORE new-visit work.
func bind_dungeon_treasure(owner: Object, scope: String, value: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.world or scope != _scope or not core.visit_entry_current(core.provider,core.world.treasure._entry) or not core.world.treasure.context_current(value) or not collections.binding_valid(owner,value.collections) or not money.binding_valid(owner,value.money) or not loot.binding_valid(owner,value.loot): return fail("Actual fresh dungeon source admission required.")
	var id: int = owner.get_instance_id()
	if not _contexts.has(id): _contexts[id] = {"owner":weakref(owner),"contexts":{}}
	if _contexts[id].contexts.has(value.id): return fail("Source already admitted.")
	_contexts[id].contexts[value.id] = value.duplicate(true)
	return {"ok":true}

func settle_dungeon_treasure(owner: Object, scope: String, value: Dictionary) -> Dictionary:
	var core: RefCounted = _core.get_ref()
	if owner != core.world or scope != _scope or not core.visit_entry_current(core.provider,core.world.treasure._entry) or not core.world.treasure.context_valid(value) or not _contexts.get(owner.get_instance_id(),{}).get("contexts",{}).has(value.id): return fail("Exact dungeon publication required.")
	var work: Dictionary = core.world.treasure._work
	if work.is_empty() or value != core.world.treasure.context(work.record.id,work.record.profile) or not loot._assigned.has(value.id+":"+value.id+":"+value.id+":"+work.request.generation): return fail("Complete ITEM assignment required before custody.")
	_contexts[owner.get_instance_id()].contexts[value.id] = value.duplicate(true)
	return {"ok":true}

func release_world_collection(owner: Object, scope: String, id: String, container: Dictionary) -> Dictionary:
	if owner != _core.get_ref().world or scope != _scope or not _contexts.get(owner.get_instance_id(),{}).get("contexts",{}).has(id): return fail("Current WORLD collection release required.")
	if not container.is_empty():
		var key: String = _id_key(container)
		var c: Dictionary = collections._containers.get(key,{})
		if c.get("context") != id or c.get("owner") != id or not collections._members.get(key,{}).is_empty(): return fail("Nonempty WORLD collection cannot be released.")
		for delivery: Dictionary in collections._receipts.values():
			if delivery.input.get("destination") == container or delivery.input.get("context") == id: return fail("Collection delivery is unfinished.")
		if utility._expiry_cache.serial == _serial: utility._expiry_cache.serial += 1
		if not id.begins_with("fixture-"): outdoor.release_pile(id)
		collections._containers.erase(key); collections._members.erase(key); collections._ordered.erase(key)
	_contexts[owner.get_instance_id()].contexts.erase(id)
	_serial += 1
	if _contexts[owner.get_instance_id()].contexts.is_empty(): _contexts.erase(owner.get_instance_id())
	_ordinary_proof.clear()
	return {"ok":true}

## Narrow dynamic construction custody for an admitted NPC operation. Existing
## requester, collection and equipment bindings are preserved. This does not
## authorize arbitrary equipment participants or pretend to be an inventory.
func bind_enemy_constructor(owner: RefCounted, scope: String, actor: String, gear: Array, layout := "", loot_profiles: Array = []) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if core == null or owner != core.enemies or scope != _scope or not core.formula_owner_valid(scope,self,"item.value") or not Data.Paths.valid_id(actor) or (gear.is_empty() and loot_profiles.is_empty()): return fail("Current composed NPC/ITEM custody required.","unauthorized")
	if not core.enemies.construction_current(scope,actor): return fail("Admitted NPC actor required.","unauthorized")
	# Resolve player-specific templates and the coin grant together before
	# publishing the context. NPC supplies only its independently chosen gear.
	var pool := gear.duplicate()
	var binding := {}
	if not loot_profiles.is_empty():
		if not loot.binding_valid(owner,loot_profiles): return fail("Invalid enemy loot policy.")
		binding = money.custody_binding(definitions)
		for profile: String in loot_profiles:
			var required: Dictionary = loot.required_templates(profile,scope)
			if not required.ok: return required
			for template: String in required.pool:
				if template not in pool: pool.append(template)
			if not required.coin.is_empty() and required.coin not in binding.coins: binding.coins.append(required.coin)
		binding.operations.append("loot")
		if not money.binding_valid(owner,binding): return fail("Required NPC money authority unavailable.")
	# Loot pools overlap across actors. Only the locked stock query can
	# share template-kind checks within the current return transaction.
	var inputs: Variant = visit_custody._construction_inputs()
	for profile in pool:
		if inputs != null and inputs.templates.has(profile): continue
		var read := definition(profile)
		if not read.ok or read.record.value.kind != "template": return fail("Required enemy ITEM template unavailable.")
		if inputs != null: inputs.templates[profile] = true
	var id := owner.get_instance_id()
	var collection_binding := {"provider":"builtin.ordinary-v1","types":[]}
	if not collections.binding_valid(owner,collection_binding): return fail("Required NPC collection participant unavailable.")
	var equipment_binding := {"contract":"equipment-transition-v1","actor":actor,"layout":layout,"provider":"npc.initial-loadout-v1"}
	if not layout.is_empty() and not equipment.binding_valid(owner,equipment_binding): return fail("Required NPC equipment map unavailable.")
	if not _contexts.has(id): _contexts[id] = {"owner":weakref(owner),"contexts":{}}
	var contexts: Dictionary = _contexts[id].contexts
	if contexts.has(actor):
		for profile in pool:
			if profile not in contexts[actor].pool: contexts[actor].pool.append(profile)
	else:
		contexts[actor] = {"id":actor,"custody":actor,"pool":pool,"worn":not layout.is_empty(),"copy":false,"collections":collection_binding}
		if not layout.is_empty(): contexts[actor].equipment = equipment_binding
	if not loot_profiles.is_empty():
		contexts[actor].loot = loot_profiles.duplicate()
		contexts[actor].money = binding
	return {"ok":true}

## The constructor has consumed initial ITEM deliveries. Keep current possessions,
## custody/equipment and assigned-loot facts; release construction processing.
func settle_enemy_construction(owner: Object, scope: String, actor: String) -> Dictionary:
	if owner != _core.get_ref().enemies or scope != _scope: return fail("Current NPC owner required.")
	if equipment.contribution_status(scope,actor).get("pending",false): return fail("Finish initial equipment delivery.")
	for key: String in collections._receipts.keys():
		var r: Dictionary = collections._receipts[key].input
		if r.get("session") == scope and r.get("context") == actor: collections.release_delivery(owner,r)
	for key: String in equipment._receipts.keys():
		var r: Dictionary = equipment._receipts[key].input
		if r.get("session") == scope and r.get("context") == actor:
			var released: Dictionary = equipment.release_delivery(owner,r)
			if not released.ok: return released
	for records: Dictionary in [_receipts,_generation]:
		for key: String in records.keys():
			if records[key].input.get("session") == scope and records[key].input.get("context") == actor: records.erase(key)
	var context: Dictionary = _contexts.get(owner.get_instance_id(),{}).get("contexts",{}).get(actor,{})
	if not context.is_empty():
		context.pool = []
		if context.has("money"): context.money.operations = ["custody"]
	return {"ok":true}

## Only the retained confirmed-death coordinator may extend NPC custody. No
## construction/copy/loot grants are added, including for valid empty actors.
func bind_corpse_destination(owner: RefCounted, scope: String, actor: String, corpse: String) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	if owner != core.enemies or scope != _scope or not core.corpses.current(scope,actor) or core.corpses.projection(scope,actor).corpse != corpse: return fail("Confirmed death association required.","unauthorized")
	var id := owner.get_instance_id()
	if not _contexts.has(id): _contexts[id] = {"owner":weakref(owner),"contexts":{}}
	for context in [actor,corpse]:
		if not _contexts[id].contexts.has(context): _contexts[id].contexts[context] = {"id":context,"custody":context,"pool":[],"worn":false,"copy":false,"collections":{"provider":"builtin.ordinary-v1","types":[]}}
	if _contexts[id].contexts[actor].has("money"):
		_contexts[id].contexts[corpse].money = _contexts[id].contexts[actor].money.duplicate(true)
	return {"ok":true}

func definition(id: String) -> Dictionary:
	return definitions.query(Data.DOMAIN,"profiles",id) if definitions != null else fail("Definitions unavailable.")

func context(owner: Object, request: Dictionary) -> Dictionary:
	return _authorize_context(owner,request,true)

## Freshness fences need the live decision only. Keep the public detached
## projection and any derived authority's own dispatch intact.
func context_current(owner: Object, request: Dictionary) -> bool:
	if get_script().resource_path != "res://scripts/item/construction_owner.gd": return context(owner,request).ok
	return _authorize_context(owner,request,false).ok

func _authorize_context(owner: Object, request: Dictionary, project: bool) -> Dictionary:
	if visit_custody.paused(): return fail("Visit preparation owns ITEM custody.","busy")
	var core: SessionLifecycle = _core.get_ref()
	if core != null and not core._plain_data(request,true): return fail("Plain detached request values required.")
	var fresh: bool = not _fresh_inventory.is_empty() and core.fresh_entry_current(owner,_fresh_inventory.ticket) and request.get("context") == _fresh_inventory.declaration.id
	if core == null or not is_instance_valid(owner) or request.get("session") != _scope or _scope.is_empty() or (not fresh and not core.formula_owner_valid(_scope,self,"item.value")): return fail("Current ready ITEM session required.","stale_session")
	var binding: Dictionary = _contexts.get(owner.get_instance_id(),{})
	if not core.interactions.guard(owner,request): return fail("Original world target is no longer accessible.","stale_world_access")
	if binding.is_empty() or binding.owner.get_ref() != owner or not binding.contexts.has(request.get("context")):
		if stock.authorized(owner,request):
			var source: Dictionary = _contexts.get(core.world.get_instance_id(),{}).get("contexts",{}).get(request.context,{})
			if source.get("custody")==request.context: return {"ok":true,"value":source.duplicate(true)}
		var access: Dictionary = core.interactions.authorization(owner,request)
		return access if access.ok else fail("Explicit owner context required.","unauthorized")
	if owner == core.enemies and not core.enemies.item_request_current(_scope,request) and not condition.combat_request_current(owner,request): return fail("NPC construction context has ended or only retained acknowledgment is permitted.","stale_session")
	if owner==core.world and request.get("context","").begins_with("fixture-") and request.has("action") and request!=stock.publishing and (request.action!="create" or request.context!=core.world.fixtures.creating): return fail("Furniture transfers require the active MOVE lease.","unauthorized")
	if owner == core.world and request.get("context","").begins_with("treasure-") and not core.world.treasure.request_current(request): return fail("Dungeon generation boundary has ended.","stale_session")
	if owner == core.world and request.has("action") and outdoor.has_clock(request.get("context","")):
		return fail("Existing outdoor custody requires the current MOVE permit.","unauthorized")
	if not project: return {"ok":true}
	return {"ok":true,"value":binding.contexts[request.context].duplicate(true)}

func formula_operation_current(value: Dictionary) -> bool:
	return not _operation.is_empty() and value == _operation and value.session == _scope

func _begin(request: Dictionary) -> bool:
	if not _operation.is_empty() or visit_custody.paused(): return false
	if not coatings.pending.is_empty() and (request.get("actor") == coatings.pending.request.actor or coatings.locked(request.get("id"))): return false
	_serial += 1
	_operation = {"session":_scope,"serial":_serial,"request":request.get("request","")}
	return true

func prepare_encounter_wear(next: Dictionary) -> void:
	# _begin reserves a revision before capacity reads. Only the one-unit
	# nonbreaking path proves both sides eligible before those callbacks.
	if _operation.get("serial") != _serial or _ordinary_proof.get("revision") != _serial-1: return
	if ordinary_encounter_record(next) or utility.qualified_record(next):
		_ordinary_proof.revision = _serial

func _end(result: Dictionary, qualified_wear := false) -> Dictionary:
	if not qualified_wear or _operation.get("serial") != _serial or _ordinary_proof.get("revision") != _serial:
		_ordinary_proof.clear() # A commit can follow an admission-time proof.
	_operation.clear()
	return result

func _formula(hook: String, value: Dictionary) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	return core.formulas.invoke(hook,value,core,self,_scope,_operation)

func _profile(id: String) -> Dictionary:
	var inputs: Variant = visit_custody._construction_inputs()
	if inputs != null and inputs.profiles.has(id): return inputs.profiles[id].duplicate(true)
	var read := definition(id)
	if not read.ok or read.record.value.kind not in ["template","spellbook","utility-supply"]: return fail("Required construction profile unavailable.")
	var base: Dictionary = definitions.query("item-spell.inputs","catalog",read.record.value.template)
	if not base.ok: return base
	var result := {"ok":true,"profile":read.record.value,"key":base.record.identity,"base":base.record.value.data}
	if read.record.value.get("type") == "potion":
		result.public_bottle = Data.ALCHEMY.public_bottle(read.record)
	if inputs != null: inputs.profiles[id] = result.duplicate(true)
	return result

## Preserve detached selector and coefficient inputs across formula calls.
## No generated choice, calculation or authorization is shared.
func _modifier(id: String) -> Dictionary:
	var inputs: Variant = visit_custody._construction_inputs()
	if inputs != null and inputs.modifiers.has(id): return inputs.modifiers[id].duplicate(true)
	var read := definition(id)
	if inputs != null and read.ok: inputs.modifiers[id] = read.duplicate(true)
	return read

func _calculate(request: Dictionary, authorization: Dictionary) -> Dictionary:
	for field in request:
		if field not in ["session","context","request","profile","body","category","material","style","dye","quantity","condition"]: return fail("Unknown construction field: "+field)
	if request.get("profile") not in authorization.pool: return fail("Profile outside authorized pool.","unauthorized")
	var loaded := _profile(request.profile)
	if not loaded.ok: return loaded
	var p: Dictionary = loaded.profile
	if p.kind != "template": return fail("Mundane supplies use the checked fresh-inventory grant boundary.","unsupported")
	var policy_read := _modifier("policy")
	if not policy_read.ok: return policy_read
	var policy: Dictionary = policy_read.record.value
	var category: Variant = request.get("category")
	var body: Variant = request.get("body")
	if body not in p.bodies or not category is String or not p.styles.has(category): return fail("Unsupported body/category.")
	if (p.type == "weapon" and category != "weapon") or (p.type in ["clothing","ammo"] and category != "neutral"): return fail("Incompatible category.")
	var mode: String = "material" if category == "weapon" or (p.type == "ammo" and not p.materials.is_empty()) else str(policy.categories.get(category,{}).get("mode","neutral"))
	var coefficients := {"value":1,"weight":4,"condition":4}
	var dye: String = p.default_dye
	if mode == "material":
		var material_id: Variant = request.get("material")
		if not material_id is String or material_id not in p.materials: return fail("Explicit compatible material required.")
		var material := _modifier(material_id)
		if not material.ok or material.record.value.kind != "material": return fail("Unsupported material/provider.")
		coefficients = material.record.value.coefficients
		dye = material.record.value.dye
	elif request.has("material"): return fail("Material incompatible with neutral/category profile.")
	elif p.type == "armor": dye = policy.categories[category].dye
	var style: Variant = request.get("style","default")
	var ordered_styles: Array = p.styles[category].keys()
	ordered_styles.sort()
	if style == "default": style = ordered_styles[0]
	if not style is String or not p.styles[category].has(style): return fail("Unsupported explicit style.")
	if request.has("dye") and not request.dye is String: return fail("Typed dye required.")
	dye = request.get("dye",dye)
	if dye not in p.dyes: return fail("Unsupported explicit dye.")
	var quantity: Variant = request.get("quantity")
	if not N.integer(quantity,1,2147483647): return fail("Explicit supported quantity required.")
	var calculated := {}
	for field in ["value","weight","condition"]:
		var base: int = int(loaded.base.basePrice) if field == "value" else (int(round(float(loaded.base.baseWeight)*1000000)) if field == "weight" else int(loaded.base.hitPoints))
		var result := _formula("item."+field,{"base":base,"mode":mode,"coefficients":coefficients})
		if not result.ok: return result
		calculated[field] = result.value
	var condition: Variant = request.get("condition",calculated.condition)
	if not N.integer(condition,0,calculated.condition) or (request.has("condition") and not authorization.worn): return fail("Unauthorized/invalid worn condition.")
	var appearance := {"provider":p.visual.provider,"archive":int(p.visual.archives[body]),"record":int(p.visual.record)+int(p.styles[category][style]),"variant":int(p.styles[category][style]),"dye_adapter":policy.dye_adapters[dye].duplicate(true)}
	var record := {"definition":loaded.key,"profile":request.profile,"kind":p.type,"category":category,"material":request.get("material",""),"body":body,"style":style,"dye":dye,"quantity":int(quantity),"condition":int(condition),"maximum_condition":calculated.condition,"value":calculated.value,"weight_nanokg":int(calculated.weight)*1000,"weight_kg":float(calculated.weight)/1000000.0,"visual":appearance,"identity_category":p.identity,"pending_consumers":["combat","equipment","save"],"state":preload("res://scripts/data/item_collections.gd").ordinary_state(),"stack_type":"arrow" if p.type == "ammo" else p.type}
	initialize_contents(record,p)
	if loaded.get("public_bottle",false): record.state.knowledge.identity = true
	if quantity > 1:
		var eligibility: Dictionary = collections._policy(record)
		if not eligibility.ok: return eligibility
		if not eligibility.eligible: return fail("Ineligible multiple quantity.")
	return {"ok":true,"record":record}

## One order selection. No general grant context. Checked construction
## and collection admission share one pending ID and publication boundary.
func order_choices(owner: RefCounted, visit: RefCounted, info: Dictionary) -> Dictionary:
	var c: SessionLifecycle = _core.get_ref()
	if owner!=c.factions.membership.orders or not owner.authorized(visit,info): return fail("Unauthorized order.")
	var lease: Dictionary = c.item_random_source(self,_scope)
	if not lease.ok: return fail("Loot unavailable.")
	var count: Dictionary = lease.source.bounded(4)
	if not count.ok: return fail("Loot unavailable.")
	var pieces := []
	var pool: Array = info.policy.pieces
	for i in 3+count.value:
		var draw: Dictionary = {"ok":true,"value":0} if pool.size()==1 else lease.source.bounded(pool.size())
		if not draw.ok: return fail("Loot unavailable.")
		pieces.append(pool[draw.value])
	return {"ok":true,"pieces":pieces}

func order_preview(profile: String, material: String) -> Dictionary:
	var c: SessionLifecycle = _core.get_ref()
	var doll: Dictionary = definitions.query("item.equipment","profiles","paperdoll-stock")
	var actor: Dictionary = c.actors.projection(_scope,c.player_actor)
	if not doll.ok or not actor.ok: return fail("Unavailable armor body.")
	var identity: Dictionary = actor.record.identity
	var body: String = identity.gender+"-"+str(doll.record.value.morphologies.get(identity.race,""))
	var request := {"session":_scope,"context":c.player_actor,"request":"order-preview","profile":profile,
		"category":"plate","material":material,"quantity":1,"body":body}
	if not _begin(request): return fail("Busy.","busy")
	var result := _calculate(request,{"pool":[profile],"worn":false})
	if not result.ok or result.record.kind!="armor": return _end(fail("Incompatible armor."))
	return _end(result)

func deliver_order_armor(owner: RefCounted) -> Dictionary:
	var c: SessionLifecycle = _core.get_ref()
	if owner!=c.factions.membership.orders or not c.factions.membership.busy: return fail("Unauthorized order.")
	var selected: Dictionary = owner.delivery_current()
	if not selected.ok: return selected
	var player: Dictionary = c.interactions.player_inventory_context(_scope,c.player_actor)
	var doll: Dictionary = definitions.query("item.equipment","profiles","paperdoll-stock")
	var actor: Dictionary = c.actors.projection(_scope,c.player_actor)
	if not player.ok or player.requester.get_ref()!=c.provider or not doll.ok or not actor.ok: return fail("Unavailable carried inventory.")
	var identity: Dictionary = actor.record.identity
	var body: String = identity.gender+"-"+str(doll.record.value.morphologies.get(identity.race,""))
	var request := {"session":_scope,"context":player.context.context,"request":"order-armor","profile":selected.profile,
		"category":"plate","material":selected.material,"quantity":1,"body":body}
	if not _begin(request): return fail("Busy.","busy")
	var calculated := _calculate(request,{"pool":[selected.profile],"worn":false})
	if not calculated.ok: return _end(calculated)
	var record: Dictionary = calculated.record
	if record.kind!="armor" or record.identity_category!="item": return _end(fail("Incompatible armor."))
	var admission := {"session":_scope,"context":request.context,"request":request.request,"action":"insert","destination":player.context.inventory,"quantity":1,"mode":"no_stack"}
	var target: Dictionary = collections._container(c.provider,admission,admission.destination)
	if not target.ok: return _end(target)
	record.id = {"category":"item","number":"pending-0"}
	record.revision = 1
	record.custody = {"owner":target.record.owner,"context":request.context,"container":admission.destination}
	var plan := {_id_key(record.id):record}
	return _end(collections._commit(c.provider,admission,plan,["item"],"insert",Callable(),owner.delivery_current))

func preview(owner: Object, request: Dictionary) -> Dictionary:
	var auth := context(owner,request)
	if not auth.ok: return auth
	if not _begin(request): return fail("Operation busy.","busy")
	return _end(_calculate(request,auth.value))

func construct(owner: Object, request: Dictionary) -> Dictionary:
	var auth := context(owner,request)
	if not auth.ok: return auth
	if not Data.Paths.valid_id(request.get("request","")): return fail("Stable construction request required.")
	var key: String = operation_key(owner,request)
	if collections.request_claimed(key): return fail("Conflicting collection operation identity.","request_conflict")
	if _receipts.has(key):
		if _receipts[key].input != request: return fail("Request identity reused with changed inputs.","request_conflict")
		if not _possessions.has(_id_key(_receipts[key].outcome.record.id)): return fail("Committed possession has retired; no regrant.","missing_or_retired")
		return _receipts[key].outcome.duplicate(true)
	if not _begin(request): return fail("Operation busy.","busy")
	var calculated := _calculate(request,auth.value)
	if not calculated.ok: return _end(calculated)
	# Recheck after selected callbacks. No publication or allocation on stale scope.
	if not context_current(owner,request): return _end(fail("Obsolete construction.","stale_session"))
	var allocated := _allocator.allocate(calculated.record.identity_category)
	if not allocated.ok: return _end(allocated)
	var record: Dictionary = calculated.record
	record.id = allocated.id
	record.custody = {"owner":auth.value.custody,"context":request.context}
	record.revision = 1
	_possessions[_id_key(record.id)] = record
	var outcome := {"ok":true,"record":record.duplicate(true),"request":request.request,"session":_scope}
	_receipts[key] = {"input":request.duplicate(true),"outcome":outcome.duplicate(true)}
	return _end(outcome)

## The same requester has received the constructed item and its full
## insertion. Keep both outcomes available for retry until this handoff.
func accept_inventory_grant(owner: Object, request: Dictionary, insertion: Dictionary) -> Dictionary:
	if not _operation.is_empty(): return fail("Operation busy.","busy")
	if not context_current(owner,request): return fail("Current grant requester required.","unauthorized")
	var key := operation_key(owner,request)
	var grant: Dictionary = _receipts.get(key,{})
	if grant.is_empty() or grant.input != request or insertion.get("action") != "insert" \
			or insertion.get("session") != _scope or insertion.get("context") != request.context \
			or insertion.get("id") != grant.outcome.record.id or insertion.get("quantity") != grant.outcome.record.quantity:
		return fail("Exact construction and full quantity required.","request_conflict")
	if not collections._accept_insert(owner,insertion):
		return fail("Original completed insertion required.","request_conflict")
	_receipts.erase(key)
	return {"ok":true}

static func _id_key(id: Dictionary) -> String:
	return str(id.get("category",""))+":"+str(id.get("number",""))

func inspect(scope: String, id: Dictionary) -> Dictionary:
	if scope != _scope or scope.is_empty(): return fail("Stale item scope.","stale_session")
	if id.size() != 2 or id.get("category") not in ["item","stack"] or not IDs.valid(id.get("number")): return fail("Invalid typed identity.")
	return {"ok":true,"record":_possessions[_id_key(id)].duplicate(true)} if _possessions.has(_id_key(id)) else fail("Missing or retired possession.","missing_or_retired")

func modify(owner: Object, request: Dictionary, id: Dictionary, changes: Dictionary) -> Dictionary:
	if coatings.locked(id): return fail("Pending weapon exposure.","busy")
	if not _operation.is_empty(): return fail("Operation busy.","busy")
	var auth := context(owner,request)
	if not auth.ok: return auth
	var found := inspect(request.session,id)
	if not found.ok: return found
	if not collections.access(owner,request,found.record).ok: return fail("Foreign custody.","unauthorized")
	var record: Dictionary = found.record
	# Cosmetics preserve all equipment/CHAR contributions. Armor may change its
	# supported visual facts while equipped only at a settled equipment boundary.
	if record.category == "semantic" or not ordinary_encounter_record(record): return fail("Special-state appearance owner required.","unsupported")
	if record.state.equipped and (record.kind != "armor" or not equipment.cosmetic_current(record)): return fail("Settled armor appearance owner required.","unsupported")
	var loaded := _profile(record.profile)
	if not loaded.ok: return loaded
	for field in changes:
		if field not in ["body","style","dye"]: return fail("Only supported appearance modifications; material transformation is unavailable.")
	var candidate := record.merged(changes,true)
	if candidate.body not in loaded.profile.bodies or candidate.dye not in loaded.profile.dyes or not loaded.profile.styles[record.category].has(candidate.style): return fail("Unsupported appearance.")
	if candidate == record: return {"ok":true,"record":record.duplicate(true)}
	var policy := definition("policy")
	if not policy.ok: return policy
	candidate.visual = {"provider":loaded.profile.visual.provider,"archive":int(loaded.profile.visual.archives[candidate.body]),"variant":int(loaded.profile.styles[record.category][candidate.style]),"record":int(loaded.profile.visual.record)+int(loaded.profile.styles[record.category][candidate.style]),"dye_adapter":policy.record.value.dye_adapters[candidate.dye].duplicate(true)}
	candidate.revision += 1
	_possessions[_id_key(id)] = candidate.duplicate(true)
	return {"ok":true,"record":candidate.duplicate(true)}

func copy_possession(owner: Object, request: Dictionary, id: Dictionary) -> Dictionary:
	if not _operation.is_empty(): return fail("Operation busy.","busy")
	var auth := context(owner,request)
	if not auth.ok: return auth
	if not auth.value.copy or not Data.Paths.valid_id(request.get("request","")): return fail("Copy authorization and request required.","unauthorized")
	var key: String = operation_key(owner,request)
	var input := request.duplicate(true).merged({"source":id.duplicate(true)})
	if collections.request_claimed(key): return fail("Conflicting collection operation identity.","request_conflict")
	if _receipts.has(key):
		if _receipts[key].input != input: return fail("Conflicting copy identity.","request_conflict")
		if not _possessions.has(_id_key(_receipts[key].outcome.record.id)): return fail("Copied possession has retired.","missing_or_retired")
		return _receipts[key].outcome.duplicate(true)
	var found := inspect(request.session,id)
	if not found.ok: return found
	var record: Dictionary = found.record
	if not collections.access(owner,request,record).ok or record.profile not in auth.value.pool: return fail("Copy outside authorized custody/pool.","unauthorized")
	if record.category == "semantic" or record.get("state",{}) != preload("res://scripts/data/item_collections.gd").ordinary_state(): return fail("Special-state copy grant unavailable.","unsupported")
	var allocated := _allocator.allocate(record.identity_category)
	if not allocated.ok: return allocated
	record.id = allocated.id
	record.revision = 1
	record.custody = {"owner":auth.value.custody,"context":request.context}
	_possessions[_id_key(record.id)] = record.duplicate(true)
	var outcome := {"ok":true,"record":record.duplicate(true),"session":_scope,"request":request.request}
	_receipts[key] = {"input":input,"outcome":outcome.duplicate(true)}
	return outcome

## Initial construction custody only. Collection removal/consumption follows in
## increment 2; this identity endpoint cannot transfer or insert anything.
func retire_identity(owner: Object, request: Dictionary, id: Dictionary) -> Dictionary:
	if not _operation.is_empty(): return fail("Operation busy.","busy")
	var auth := context(owner,request)
	if not auth.ok: return auth
	var found := inspect(request.session,id)
	if not found.ok: return found
	if not collections.access(owner,request,found.record).ok: return fail("Foreign custody.","unauthorized")
	if found.record.custody.has("container") or found.record.category == "semantic" or found.record.state != preload("res://scripts/data/item_collections.gd").ordinary_state(): return fail("Use checked collection removal.","unsupported")
	_possessions.erase(_id_key(id))
	return {"ok":true,"retired":id.duplicate(true)}

func recalculate(owner: Object, request: Dictionary, id: Dictionary) -> Dictionary:
	var auth := context(owner,request)
	if not auth.ok: return auth
	var found := inspect(request.session,id)
	if not found.ok: return found
	var record: Dictionary = found.record
	if record.category == "semantic": return fail("Semantic property provider required.","unsupported")
	if not collections.access(owner,request,record).ok: return fail("Foreign custody.","unauthorized")
	if not _begin(request): return fail("Operation busy.","busy")
	var input := {"session":request.session,"context":request.context,"request":request.get("request",""),"profile":record.profile,"body":record.body,"category":record.category,"style":record.style,"dye":record.dye,"quantity":record.quantity,"condition":record.condition}
	if not record.material.is_empty(): input.material = record.material
	# Recalculation of an accessible existing possession is a query, not a new
	# construction grant. A transfer may place it outside this context's grant pool.
	var query_authorization: Dictionary = auth.value.duplicate(true)
	query_authorization.worn = true
	if record.profile not in query_authorization.pool: query_authorization.pool.append(record.profile)
	var calculated := _calculate(input,query_authorization)
	if not calculated.ok: return _end(calculated)
	# Query only. Reconstruct from original DATA bases while retaining every owned
	# fact, including current condition. Never replace the item with its template.
	for key in ["value","weight_kg","maximum_condition","visual"]: record[key] = calculated.record[key]
	return _end({"ok":true,"record":record.duplicate(true)})

func retire_scope(scope: String) -> void:
	_ordinary_proof.clear()
	if _scope != scope: return
	encounter_scans = 0
	quest.retire()
	_fresh_inventory.clear()
	_using.clear()
	persistence.retire_publication(scope)
	_scope = ""
	_possessions.clear()
	_receipts.clear()
	_contexts.clear()
	_operation.clear()
	_generation.clear()
	stock.retire()
	loot.retire()
	outdoor.retire()
	light.retire()
	coatings.pending.clear()
	enchantments.retire()
	collections.retire()
	capacity.retire()
	money.retire()
	equipment.retire()
	condition.retire()
	utility.retire()
	_allocator = IDs.new() # Empty replacement scope; prepared hydration restores saved high water.

func dispose() -> void:
	retire_scope(_scope)
	definitions = null

func counters() -> Dictionary:
	return {"identities":_allocator.projection(),"possessions":_possessions.size(),"receipts":_receipts.size(),"generations":_generation.size()}

var _generation: Dictionary = {}

func generation_projection(owner: Object, request: Dictionary) -> Dictionary:
	var auth := context(owner,request)
	if not auth.ok: return auth
	var key: String = operation_key(owner,request)
	return {"ok":true,"generation":_generation.get(key,{}).duplicate(true)}

func generate(owner: Object, request: Dictionary) -> Dictionary:
	var auth := context(owner,request)
	if not auth.ok: return auth
	# NPC already chose a template for this slot. The custody pool also
	# includes other slots and loot, which must never enter this draw.
	var grant: Dictionary = auth.value
	if request.has("profile"):
		if owner != _core.get_ref().enemies or request.profile not in grant.pool: return fail("NPC template outside its construction grant.","unauthorized")
		grant = grant.merged({"pool":[request.profile]},true)
	if request.size() != (6 if request.has("profile") else 5) or not Data.Paths.valid_id(request.get("request","")) or not N.integer(request.get("level"),-1000000,1000000) or not request.get("body") is String: return fail("Explicit bounded level/body/context/request required.")
	var key: String = operation_key(owner,request)
	if collections.request_claimed(key): return fail("Conflicting collection operation identity.","request_conflict")
	if _generation.has(key) and _generation[key].input != request: return fail("Conflicting generation request.","request_conflict")
	if not _begin(request): return fail("Operation busy.","busy")
	if not _generation.has(key): _generation[key] = {"input":request.duplicate(true),"decisions":{},"draws":{},"terminal":{}}
	var state: Dictionary = _generation[key]
	if not state.terminal.is_empty(): return _end(state.terminal.duplicate(true))
	var prepared := prepare_generated(request,grant,state,false)
	if not prepared.ok: return _end(prepared)
	_operation.clear()
	var result := construct(owner,prepared.explicit)
	if result.ok: state.terminal = result.duplicate(true)
	return result

## Detached calculation shared by one-item construction and atomic loot batches.
## Caller owns the ITEM operation lock; this never allocates or publishes.
func prepare_generated(request: Dictionary, authorization: Dictionary, state: Dictionary, calculate_result := true) -> Dictionary:
	var core: SessionLifecycle = _core.get_ref()
	# Explicit mundane supplies are not random equipment-generation candidates.
	var generation_pool := []
	var inputs: Variant = visit_custody._construction_inputs()
	for id: String in authorization.pool:
		if inputs != null and inputs.templates.has(id):
			generation_pool.append(id)
			continue
		var candidate := definition(id)
		if not candidate.ok: return candidate
		if candidate.record.value.kind == "template": generation_pool.append(id)
	if generation_pool.is_empty(): return fail("No supported random equipment profiles in this custody.","unsupported")
	var lease: Dictionary = core.item_random_source(self,_scope)
	if not lease.ok: return lease
	var selected: Dictionary = state.decisions
	if not selected.has("profile"):
		var draw := _draw(state,"template",generation_pool.size(),lease.source)
		if not draw.ok: return draw
		selected.profile = generation_pool[draw.value]
	var loaded := _profile(selected.profile)
	if not loaded.ok: return loaded
	var p: Dictionary = loaded.profile
	if request.body not in p.bodies: return fail("Selected template does not support requested body; no resampling.")
	var policy_read := _modifier("policy")
	if not policy_read.ok: return policy_read
	var policy: Dictionary = policy_read.record.value
	if not selected.has("category"):
		if p.type == "armor":
			var draw := _draw(state,"category",100,lease.source)
			if not draw.ok: return draw
			var index := _formula("item.category",{"raw":draw.value,"level":int(request.level),"policy":policy.selector})
			if not index.ok: return index
			if index.value < 0 or index.value >= policy.selector.categories.size(): return fail("Selected category mapping invalid.")
			selected.category = policy.selector.categories[index.value]
		else: selected.category = "weapon" if p.type == "weapon" else "neutral"
	if not p.styles.has(selected.category): return fail("Unsupported generated category; no resampling.")
	var material_mode: bool = selected.category == "weapon" or policy.categories.get(selected.category,{}).get("mode") == "material"
	if material_mode and not selected.has("material"):
		var draw := _draw(state,"material",256,lease.source)
		if not draw.ok: return draw
		var index := _formula("item.material",{"raw":draw.value,"level":int(request.level),"policy":policy.selector})
		if not index.ok: return index
		if index.value < 0 or index.value >= policy.selector.materials.size(): return fail("Selected material mapping invalid.")
		selected.material = policy.selector.materials[index.value]
	if not selected.has("style"):
		var styles: Array = p.styles[selected.category].keys()
		styles.sort()
		var draw := _draw(state,"style",styles.size(),lease.source)
		if not draw.ok: return draw
		selected.style = styles[draw.value]
	if p.type == "clothing" and not selected.has("dye"):
		var draw := _draw(state,"dye",policy.clothing_dyes.size(),lease.source)
		if not draw.ok: return draw
		selected.dye = policy.clothing_dyes[draw.value]
	if not selected.has("quantity"):
		if p.type == "ammo":
			var draw := _draw(state,"quantity",int(policy.generation.ammo_max)-int(policy.generation.ammo_min)+1,lease.source)
			if not draw.ok: return draw
			selected.quantity = draw.value+int(policy.generation.ammo_min)
		else: selected.quantity = 1
	var explicit := selected.duplicate(true).merged({"session":request.session,"context":request.context,"request":request.request,"body":request.body})
	if not calculate_result: return {"ok":true,"explicit":explicit}
	var result := _calculate(explicit,authorization)
	if result.ok: result.explicit = explicit
	return result

func _draw(state: Dictionary, field: String, bound: int, source: RefCounted) -> Dictionary:
	if state.draws.has(field): return {"ok":true,"value":state.draws[field]}
	# Single supported choice needs no entropy. Later retries reuse every raw draw.
	var draw: Dictionary = {"ok":true,"value":0} if bound == 1 else source.bounded(bound)
	if draw.get("ok",false): state.draws[field] = draw.value
	return draw

func distribution(owner: Object, request: Dictionary, level: int) -> Dictionary:
	var auth := context(owner,request)
	if not auth.ok: return auth
	if level < -1000000 or level > 1000000: return fail("Unsupported generation level.")
	if not _begin(request): return fail("Operation busy.","busy")
	var read := definition("policy")
	if not read.ok: return _end(read)
	var policy: Dictionary = read.record.value.selector
	var materials := {}
	var categories := {}
	for raw in 256:
		var result := _formula("item.material",{"raw":raw,"level":level,"policy":policy})
		if not result.ok: return _end(result)
		if result.value < 0 or result.value >= policy.materials.size(): return _end(fail("Unmapped material selector output."))
		var id: String = policy.materials[result.value]
		materials[id] = int(materials.get(id,0))+1
	for raw in 100:
		var result := _formula("item.category",{"raw":raw,"level":level,"policy":policy})
		if not result.ok: return _end(result)
		if result.value < 0 or result.value >= policy.categories.size(): return _end(fail("Unmapped category selector output."))
		var id: String = policy.categories[result.value]
		categories[id] = int(categories.get(id,0))+1
	return _end({"ok":true,"materials":materials,"material_denominator":256,"categories":categories,"category_denominator":100,"mode":"enumerated-selected-hooks"})

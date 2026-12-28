extends RefCounted
## Real ITEM, MAGIC and CHAR in the focused PH visit. The fixture changes
## only Identify chance, to make the one paid batch deterministic.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Magic = preload("res://scripts/data/magic_loot.gd")
const Zip = preload("res://scripts/save/stored_zip.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
var actor: String
var scope: String
var c: RefCounted
var ids := {}

## The active magnitude belongs only to MAGIC while equipped. Compare the
## cold result directly with the writer generation, then follow its ITEM
## and CHAR links without relying on a second stored copy of the roll.
static func verify_restored(h: RefCounted) -> void:
	var core: RefCounted = h.core
	var player: String = core.player_actor
	var catalog: RefCounted = core.saves.publication_catalog()
	var selected: Dictionary = catalog.selected(h.expected[h.stage].identity)
	h.check("Held-power source generation available",true,selected.ok)
	if not selected.ok: return
	var source: Dictionary = Zip.decode(FileAccess.get_file_as_bytes(catalog.root.path_join(selected.reference.file)))
	h.check("Held-power source generation has active effects",true,source.get("entries",{}).has("base/active-effects.json"))
	if not source.get("entries",{}).has("base/active-effects.json"): return
	var saved: Dictionary = Plain.new().decode(source.entries["base/active-effects.json"]).value
	var before: Array = saved.states.get(player,{}).values().filter(func(row): return row.origin.kind == "equipment" and row.effect == "fortify-strength")
	var actual: Dictionary = core.timed_effects.persistence.capture_state()
	h.check("Exactly one equipped Strength source saved",1,before.size())
	if before.size() != 1: return
	var row: Dictionary = before[0]
	var active: Dictionary = actual.states.get(player,{}).get(row.id,{})
	h.check("Original held roll, phase and deadline reconstructed",true,row == active)
	var ring: Dictionary = core.items._possessions.get(row.origin.item,{})
	h.check("Held source still wears the exact ring",true,not ring.is_empty() and ring.state.equipped and ring.state.provenance.power == row.origin.power and not ring.state.resources.has("held-power"))
	var character: Dictionary = core.actors.projection(core.snapshot().session,player).record
	var contributions: Array = character.get("magic_modifiers",{}).get("contributions",[])
	h.check("Strength contribution retains the declared magnitude",true,contributions.has({"id":row.id,"kind":"attribute","target":"strength","value":int(row.power)}))

static func install(mods: RefCounted) -> bool:
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_spells.json")).entries
	var spell: Dictionary = entries.filter(func(row): return row.id == "starter-identify")[0]
	spell.value.effects[0].settings.chance = {"base":100,"plus":0,"per_level":1}
	var patch := [{"id":spell.id,"value":{"effects":spell.value.effects}}]
	return Mods._put(mods.root.path_join("Overrides/identify.json"),Mods.envelope("magic.definitions","catalog","patch",patch))

func record(power: String) -> Dictionary:
	return c.items.inspect(scope,ids[power]).get("record",{})

func _error(h: RefCounted, label: String, result: Dictionary) -> bool:
	h.check(label,true,result.get("ok",false))
	if not result.get("ok",false):
		h.observations.power_failure = result
		return true
	return false

func _identify(h: RefCounted, dose := {}) -> bool:
	var book: Dictionary = c.magic.browse(scope,actor)
	if _error(h,"Current player spell list",book): return false
	var entries: Array = book.entries.filter(func(row): return row.spell == "starter-identify")
	h.check("Actual learned Identify",1,entries.size())
	if entries.size() != 1: return false
	var capture: Dictionary = c.magic.capture(scope,actor,entries[0].id)
	if _error(h,"Actual Identify selection",capture): return false
	var ready: Dictionary = c.casting.ready(c.magic,capture.intent)
	if _error(h,"Ready Identify",ready): return false
	var request := {"session":scope,"actor":actor,"ready":ready.handoff,"origin":"coordinator","sequence":1}
	if _error(h,"Cast Identify",c.casting.attempt(c.provider,request)): return false
	for i in 180:
		await h.frames(1)
		if h.shell.windows.top().get("data",{}).get("kind") == "identify": break
	var top: Dictionary = h.shell.windows.top()
	h.check("Identify choice opens","identify",top.get("data",{}).get("kind"))
	if top.get("data",{}).get("kind") != "identify": return false
	var choices: Array = top.data.choices.filter(func(row): return row.item == ids["regular-014"])
	h.check("Wand appears once",1,choices.size())
	if choices.size() != 1: return false
	var selected := [choices[0].id]
	if not dose.is_empty():
		var potion: Array = top.data.choices.filter(func(row): return row.item == dose)
		h.check("Exact remaining potion offered",1,potion.size())
		if potion.size() != 1: return false
		selected.append(potion[0].id)
	if h.stage == "special-powers":
		var other: Array = top.data.choices.filter(func(row): return row.item == ids.get("regular-013"))
		h.check("Both identical wand bases have separate Identify keys",true,other.size() == 1 and not selected.has(other[0].id))
		if other.size() != 1: return false
		selected.append(other[0].id)
		var flame: Array = top.data.choices.filter(func(row): return row.item == ids.get("regular-030"))
		if flame.size() != 1: return false
		selected.append(flame[0].id)
	var identified: Dictionary = h.shell.respond_object_choice(top,selected)
	if _error(h,"Paid Identify on exact wand",identified): return false
	h.shell.sync_magic_choices()
	top = h.shell.windows.top()
	if top.get("data",{}).get("kind") == "identify":
		if _error(h,"Dismiss remaining Identify offers",h.shell.respond_object_choice(top,[],true)): return false
	for i in 120:
		await h.frames(1)
		if not c.casting.casting(actor): break
	return true

func _use(h: RefCounted) -> bool:
	var powers: RefCounted = c.items.enchantments
	var wand := record("regular-014")
	h.check("Unknown item hides power",false,powers.disclosure(wand).get("info","").contains("Light"))
	h.check("Stock allows trying the still unidentified power",true,powers.can_use(wand) and not wand.state.knowledge.identity)
	if h.stage == "special-powers":
		var carried: RefCounted = h.shell.inventory_view
		if _error(h,"Inspect unrecognized wand",h.shell.open_inventory()): return false
		await h.frames(2)
		carried.set_mode("info")
		await h.frames(2)
		if _error(h,"Hidden Info uses stock projection",carried.activate(carried._capture(wand,carried.context))): return false
		h.check("Info withholds exact power",false,carried.feedback.contains("Light") or carried.feedback.contains("Shining"))
		carried.dismiss_feedback()
		carried.close()
		await h.frames(2)
	if not await _identify(h): return false
	wand = record("regular-014")
	h.check("Identify reveals only selected power",true,powers.disclosure(wand).get("info","").contains("Light") and not record("regular-035").state.knowledge.identity)
	if not powers.can_use(wand): return false
	h.check("Activation requires current ITEM dispatch",false,powers.use(actor,wand).ok)
	var last: Dictionary = c.casting._last.duplicate(true)
	var mana: int = c.actors.vital_projection(scope,actor).current.magicka
	var inv: RefCounted = h.shell.inventory_view
	for cancel in [true,false]:
		if _error(h,"Open Inventory for wand",h.shell.open_inventory()): return false
		await h.frames(2)
		if cancel:
			inv.set_mode("info")
			await h.frames(2)
			if _error(h,"Identified Info uses stock projection",inv.activate(inv._capture(wand,inv.context))): return false
			await h.frames(2)
			h.check("Confirmed Light and actual condition",true,inv.feedback.contains("Light") and inv.feedback.contains("1500"))
			if h.rendered:
				# Physics ticks can precede the deferred UI draw. Await the same
				# rendered capture boundary as the other inventory popups.
				await h.capture(h.host,"power-info")
				h.check("Rendered Power Info has visible dismissal",true,inv.buttons.has("notice/dismiss") and inv.buttons["notice/dismiss"].is_visible_in_tree())
			inv.dismiss_feedback()
			await h.frames(2)
		inv.set_mode("use")
		await h.frames(2)
		var response: Dictionary = inv.activate(inv._capture(wand,inv.context))
		if _error(h,"Use wand from carried grid",response): return false
		h.check("Unreleased selection is free",wand.condition,record("regular-014").condition)
		if not response.has("handoff"): return false
		if cancel:
			if _error(h,"Cancel before automatic release",c.casting.cancel(scope,actor,response.handoff)): return false
			await h.frames(2)
			h.check("Cancellation is free",wand.condition,record("regular-014").condition)
	for i in 180:
		await h.frames(1)
		if not c.casting.casting(actor) and not c.casting.readied(actor): break
	var amount := 7 if h.stage == "special-mod" else 10
	h.check("One committed power cost",int(wand.condition)-amount,record("regular-014").condition)
	h.check("Item cast leaves recast intact",last,c.casting._last)
	h.check("Item cast does not spend magicka",mana,c.actors.vital_projection(scope,actor).current.magicka)
	h.check("Real Light delivered",true,c.timed_effects._states.get(actor,{}).values().any(func(r): return r.effect == "light" and r.spell == "classic-spell-004"))
	h.check("No outstanding item payment",true,c.items.condition._combat_requests.is_empty() and c.casting._work.is_empty())
	if record("regular-014").condition == wand.condition:
		h.observations.power_failure = c.casting.last_result
		return false
	if h.stage == "special-powers":
		if not await _projectile(h): return false
		return await _burning_source(h)
	return true

## A dual-purpose base has independent fuel and power. Ordinary burning must
## not invalidate an unpaid selection, mask other changes or douse on payment.
func _burning_source(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	if _error(h,"Open inventory for enchanted candle",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("use")
	await h.frames(2)
	var row := record("regular-030")
	var lit: Dictionary = inv.activate(inv._capture(row,inv.context))
	h.check("Normal Use lights just the physical candle","lit",lit.get("kind"))
	if not lit.ok or not await h.dismiss_light_notice(): return false
	var source := record("regular-030")
	h.check("No power cost on ignition",row.condition,source.condition)
	var target: Dictionary = inv._capture(source,inv.context)
	target["use_action"] = "enchantment"
	var ready: Dictionary = inv.activate(target)
	if _error(h,"Deliberately select the candle's other action",ready): return false
	if not ready.has("handoff") or ready.automatic: return false
	await h.frames(3)
	var burning := record("regular-030")
	h.check("Fuel clock advances during aim",true,burning.revision > source.revision and burning.state.resources != source.state.resources)
	var checked: Dictionary = c.casting.validate_native(c.casting.native_state(),c.magic._actors)
	if _error(h,"Burning source remains valid through aim",checked): return false
	var attempt: Dictionary = c.casting.attempt(c.provider,{"session":scope,"actor":actor,"ready":ready.handoff,"origin":"coordinator","sequence":1})
	if _error(h,"Release from the same lit candle",attempt): return false
	for i in 180:
		await h.frames(1)
		if not c.casting.casting(actor) and not c.casting.readied(actor): break
	var paid := record("regular-030")
	h.check("Lit power spends only condition",[row.condition-10,1,20],[paid.condition,paid.state.resources.lit,paid.state.resources.fuel])
	if _error(h,"Reopen enchanted light",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("use")
	await h.frames(2)
	var off: Dictionary = inv.activate(inv._capture(record("regular-030"),inv.context))
	h.check("Ordinary douse after release","doused",off.get("kind"))
	if not off.ok or not await h.dismiss_light_notice(): return false
	if _error(h,"Relight to test exhaustion",inv.activate(inv._capture(record("regular-030"),inv.context))): return false
	if not await h.dismiss_light_notice(): return false
	var another: Dictionary = inv._capture(record("regular-030"),inv.context)
	another["use_action"] = "enchantment"
	if _error(h,"Aim before exhaustion",inv.activate(another)): return false
	await h.frames(2)
	var notice: Dictionary = c.items.light.advance(c.calendar_interval(h.shell,400000000000))
	h.check("Exhaustion clears only unpaid readiness",true,not notice.is_empty() and record("regular-030").is_empty() and not c.casting.readied(actor) and c.items.light.active.is_empty())
	await h.frames(2)
	return true

func _projectile(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	# Controlled condition just before final use. The real release callback
	# exposes a flight even if the next physics step immediately hits a wall.
	var row: Dictionary = c.items._possessions[c.items._id_key(ids["regular-013"])]
	row.condition = 10
	row.revision += 1
	if _error(h,"Open inventory for Force Bolt",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("use")
	await h.frames(2)
	var ready: Dictionary = inv.activate(inv._capture(record("regular-013"),inv.context))
	if _error(h,"Select targeted charged wand",ready): return false
	await h.frames(2)
	h.check("Targeted readiness preserves last ten points",10,record("regular-013").condition)
	if _error(h,"Readied power can be captured",c.casting.validate_native(c.casting.native_state(),c.magic._actors)): return false
	var observed := []
	var released := func(event: Dictionary):
		if event.actor == actor: observed.append(c.casting.native_state())
	c.casting.released.connect(released)
	var request := {"session":scope,"actor":actor,"ready":ready.handoff,"origin":"coordinator","sequence":1}
	var attempt: Dictionary = c.casting.attempt(c.provider,request)
	if attempt.ok:
		for i in 180:
			await h.frames(1)
			if not c.casting.casting(actor) and not c.casting.readied(actor): break
	c.casting.released.disconnect(released)
	if _error(h,"Deliberately release Force Bolt",attempt): return false
	h.check("Exactly one paid item flight",1,observed.size())
	if observed.size() != 1: return false
	var snapshot: Dictionary = observed[0]
	h.check("Original unit retired while released flight remains",true,record("regular-013").is_empty() and snapshot.flights.size() == 1)
	if snapshot.flights.size() != 1: return false
	if _error(h,"Independent flight and paid recovery validate",c.casting.validate_native(snapshot,c.magic._actors)): return false
	var shot: Dictionary = snapshot.flights.values()[0].payload
	h.check("Force Bolt preserves both ordered terms",["damage-health","paralysis"],shot.selection.settings.effects.map(func(entry): return entry.effect))
	shot.selection.source.cost += 1
	h.check("Native changed charge rejected",false,c.casting.validate_native(snapshot,c.magic._actors).ok)
	h.check("Other wand survives the broken duplicate",1490,record("regular-014").condition)
	return true

func _ring(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	if _error(h,"Open Inventory for ring",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	var original := record("regular-035")
	var agility: int = c.actors.attribute_projection(scope,actor,"agility").raw
	var rolled := 0
	for index in 3:
		var ring := record("regular-035")
		var slot := "ring-first" if index == 1 else ""
		if _error(h,"Toggle held ring "+str(index),inv.activate(inv._capture(ring,inv.context,slot))): return false
		await h.frames(2)
		var next := record("regular-035")
		var held: Array = c.timed_effects._states.get(actor,{}).values().filter(func(r): return r.origin.kind == "equipment" and r.effect == "fortify-strength")
		h.check("Linked held source count "+str(index),0 if index == 1 else 1,held.size())
		h.check("Equipped state "+str(index),index != 1,next.state.equipped)
		if h.stage=="special-powers":
			h.check("Released equip and unequip boons refresh by unit",agility+(1 if index==0 else 3),c.actors.attribute_projection(scope,actor,"agility").raw)
		if index == 1:
			h.check("Removal is free and freezes power",true,next.condition == ring.condition and next.state.resources.get("held-power") == rolled)
		else:
			if held.size() != 1: return false
			if index == 0: rolled = held[0].power
			h.check("Re-equip keeps the same roll",rolled,held[0].power)
			h.check("Real equip payment",true,next.condition < ring.condition and next.condition > 0)
	h.check("Ring cannot be deliberately used",false,c.items.enchantments.can_use(original))
	if h.stage == "special-powers":
		# An explicit slot-to-slot adjustment is a single equipment operation,
		# distinct from the stock grid's remove-then-equip action above.
		var current := record("regular-035")
		var owner: Object = inv.requester.get_ref()
		var request: Dictionary = inv.context.duplicate(true)
		request.erase("remote")
		request.erase("world_access")
		var before: Dictionary = c.timed_effects._states[actor].duplicate(true)
		var cursor: Dictionary = c.randomness.snapshot().sources
		request.merge({"request":"paired-slot-adjustment","action":"equip","id":current.id,"item_revision":current.revision,"equipment_revision":inv._equipment.revision,"slot":"ring-second","displace":true},true)
		if _error(h,"Move equipped ring to other slot",c.items.equipment.execute(owner,request)): return false
		if _error(h,"Release adjustment delivery",c.items.equipment.release_delivery(owner,request)): return false
		var linked: Array = before.values().filter(func(r): return r.origin.get("item") == c.items._id_key(current.id))
		h.check("Only the moved unit changes placement",true,linked.size() == 1 and linked[0].origin.slot == "ring-first")
		for r: Dictionary in linked: r.origin.slot = "ring-second"
		h.check("Slot change preserves the existing contribution",true,before == c.timed_effects._states[actor])
		h.check("Slot change has no activation charge",current.condition,record("regular-035").condition)
		h.check("Slot change has no activation draw",true,cursor == c.randomness.snapshot().sources)
	var timed: RefCounted = c.timed_effects.persistence
	if _error(h,"Validate current held contribution",timed.save_validate(timed.capture_state())): return false
	inv.close()
	await h.frames(2)
	return true

func run(h: RefCounted) -> bool:
	c = h.core
	actor = c.player_actor
	scope = c.snapshot().session
	var access: Dictionary = c.items.utility._access(actor)
	if _error(h,"Magic fixture has carried inventory",access): return false
	for row: Dictionary in c.items.collections._records(access.inventory):
		if row.state.enchanted: ids[row.state.provenance.enchantment] = row.id
	var present := ids.has_all(["regular-014","regular-035","regular-027","regular-018"])
	h.check("Four distinct source powers",true,present)
	if not present: return false
	if h.stage == "special-powers": _negative_cases(h)
	for id in range(10,46):
		var power: Dictionary = c.items.enchantments.profile("regular-%03d" % id)
		if _error(h,"Construct resolved profile "+str(id),power): return false
		for entry: Dictionary in power.powers:
			if not entry.spell.is_empty():
				var spell: Dictionary = c.magic.definition(entry.spell)
				if _error(h,"Executable regular payload "+str(id),c.health_effects.compatibility(spell.spell)): return false
				if _error(h,"Casting model for regular payload "+str(id),c.casting.quote(actor,spell.spell)): return false
	if not await _use(h): return false
	if not await _ring(h): return false
	if h.stage == "special-powers":
		if not await _continuous(h): return false
		if not await _combat(h): return false
		return await _artifacts(h)
	return true

func _negative_cases(h: RefCounted) -> void:
	# Detached resolved rows. Validate the omittable field, not whichever
	# contributor happened to supply the latest unrelated field.
	var before: Dictionary = c.randomness.snapshot().sources
	var row: Dictionary = c.items.loot.definition("regular-014","magic-power").record
	var source: Dictionary = c.items.definitions.query("item-spell.inputs","catalog",row.value.source).record
	var spell: String = row.value.powers[0].spell
	var inputs := {row.value.source:source,spell:c.items.definitions.query("item-spell.inputs","catalog",spell).record}
	h.check("Resolved power matches exact spell source",{},Magic._profile_issue(row,inputs))
	row.fields.price = {"provider":"later","token":"price"}
	row.fields.powers = {"provider":"broken","token":"powers"}
	row.value.powers[0].cost = int(source.value.data.uses)+1
	h.check("Excess debit points to powers contribution","powers",Magic._profile_issue(row,inputs).get("token"))
	row.value.powers[0].cost = 10
	row.value.powers.append(row.value.powers[0].duplicate(true))
	h.check("Unschedulable repeated use is rejected",false,Magic.reason(row.value).is_empty())
	row.value.use_schedule = "shared-release"
	h.check("group cannot invent an original slot",false,Magic._profile_issue(row,inputs).is_empty())
	row.value.powers.back().added = true
	h.check("explicit ordered extension accepted",true,Magic.reason(row.value).is_empty() and Magic._profile_issue(row,inputs).is_empty())
	row.value.powers.back().spell = "missing-added-spell"
	h.check("missing added member points to powers","powers",Magic._profile_issue(row,inputs).get("token"))
	row.value.events = {"breaks":{"trigger":"breaks"}}
	h.check("Recursive break rejected",false,Magic.reason(row.value).is_empty())
	row.value.erase("events")
	row.value.powers[0].charges = {"maximum":2,"debit":3,"minutes":1}
	h.check("Charge debit exceeds maximum",false,Magic.reason(row.value).is_empty())
	row.value.powers[0].erase("charges")
	row.value.erase("use_schedule")
	row.value.powers.pop_back()
	source.fields.data = {"provider":"broken","token":"source"}
	source.value.data.type = 1
	h.check("An artifact is never substituted","source",Magic._profile_issue(row,inputs).get("token"))
	var record_copy := record("regular-014")
	record_copy.state.provenance.power = "changed"
	h.check("Changed fingerprint rejected",false,c.items.enchantments.validate(record_copy))
	var power: Dictionary = c.items.loot.definition("regular-014","magic-power").record
	h.check("Detached changes never publish",10,power.value.powers[0].cost)
	var weapon := record("regular-027")
	var inv: RefCounted = h.shell.inventory_view
	var hidden: Dictionary = inv._name_facts(weapon)
	h.check("Undiscovered weapon hides material and enchantment",true,hidden.material.is_empty() and not hidden.name.contains("Cursing"))
	weapon.state.knowledge.identity = true
	var disclosed: Dictionary = inv._name_facts(weapon)
	h.check("Known power uses localized weapon format",true,not disclosed.material.is_empty() and disclosed.name.contains(disclosed.material) and disclosed.name.contains("Cursing"))
	h.check("Name cache cannot identify another unit",hidden,inv._name_facts(record("regular-027")))
	h.check("No live entropy consumed by validation",true,before == c.randomness.snapshot().sources)

## Resume at the numeric boundary with controlled D0 and an actual current
## source. CONTACT and the hit roll are outside this focused phase proof.
func _contact(h: RefCounted, target: String, index: int, amount: int) -> Dictionary:
	var physical: RefCounted = c.physical
	var id := "regular-power-contact-"+str(index)
	var layout: Dictionary = c.world._ticket
	var pose: Dictionary = c.enemies.placement.sensory_pose(scope,target,layout)
	var item: Dictionary = c.items.equipment.player_hand_source(scope,actor,"right")
	if not pose.ok or not item.ok or item.source.kind != "weapon": return {"ok":false,"kind":"missing-contact-source"}
	var hp: int = c.actors.vital_projection(scope,target).current.health
	var request := {"session":scope,"operation":id,"attack":id,"actor":actor,"target":target,"source":item.source,"direction":"left","elapsed_ms":500,"layout":layout,"origin":"player","contact":{"point":pose.position},"aim":{"forward":Vector3.FORWARD,"origin":h.shell.placement.snapshot().position}}
	var number := {"kind":"positive" if amount > 0 else "zero","D0":amount,"critical":false,"part":"chest"}
	var component := {"id":"weapon","numeric":{"result":number},"draws":{},"hooks":{},"phase":"payload","outcomes":{},"requests":{},"Dp":amount,"source_broken":false,"trace":["numeric"]}
	physical._targets[id] = {"id":id,"request":request.duplicate(true),"attacker":physical.model(actor),"defender":physical.model(target),"slots":[{"active":true,"id":"weapon"}],"weapon_power":true,"next":0,"component":component,"components":[],"shared_part":"","faults":{},"hold":0,"complete":false,"stop_attack":false,"termination":"","trace":[]}
	if index == 3:
		physical.faults["after_strike"] = true
		var lost: Dictionary = physical.resolve(request)
		physical.faults.erase("after_strike")
		h.check("Lost paid strike acknowledgement","physical_phase_ack_lost",lost.get("kind"))
	var scans: int = c.items.encounter_scans
	var start := Time.get_ticks_usec()
	var result: Dictionary = physical.resolve(request)
	if not h.observations.has("settle_usec"): h.observations.settle_usec = {}
	h.observations.settle_usec[id] = Time.get_ticks_usec()-start
	if not h.observations.has("settle_scans"): h.observations.settle_scans = {}
	h.observations.settle_scans[id] = c.items.encounter_scans-scans
	if index == 1: h.check("Paid contact reuses qualified possessions",true,c.items.encounter_scans-scans <= 1)
	if not result.ok: return result
	h.check("Same contact retry "+id,true,result == physical.resolve(request))
	var released: Dictionary = physical.release_target(c.player_combat,id)
	if not released.ok: return released
	if result.receipt.components.is_empty(): return {"ok":false,"kind":"no-components","detail":result.receipt.termination}
	h.observations[id] = {"source":item.source.id,"target":target,"before":hp,"after":c.actors.vital_projection(scope,target).current.health,"paralyzed":c.timed_effects.statuses(target).paralyzed,"termination":result.receipt.termination,"trace":result.receipt.components[0].trace}
	return {"ok":true,"component":result.receipt.components[0]}

func _combat(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	var target := ""
	for candidate: String in c.enemies.sensory_roster(scope):
		if c.actors.vital_projection(scope,candidate).get("current",{}).get("health",0) > 20:
			target = candidate
			break
	h.check("Living recipient for strike course",true,not target.is_empty())
	if target.is_empty(): return false
	for pair in [["regular-027",12],["regular-018",11]]:
		var id: String = pair[0]
		# The only synthetic ITEM precondition. Subsequent wear, payment and
		# destruction must commit through the ordinary owners.
		var current: Dictionary = c.items._possessions[c.items._id_key(ids[id])]
		current.condition = pair[1]
		current.revision += 1
		if _error(h,"Open Inventory for "+id,h.shell.open_inventory()): return false
		await h.frames(2)
		inv.set_mode("equip")
		await h.frames(2)
		if _error(h,"Equip actual weapon "+id,inv.activate(inv._capture(record(id),inv.context,"right-hand"))): return false
		inv.close()
		await h.frames(3)
		if id == "regular-027":
			var zero := _contact(h,target,0,0)
			if _error(h,"Settle zero D0",zero): return false
			h.check("Zero D0 costs neither physical nor magic wear",12,record(id).condition)
			var hit := _contact(h,target,1,5)
			if _error(h,"Settle paid strike",hit): return false
			h.check("Ordered wear then strike then damage",["numeric","payload","wear","strike","physical","reaction"],hit.component.trace)
			h.check("One physical and ten enchantment points",1,record(id).condition)
			h.check("Physical impact survives strike paralysis",5,hit.component.actual_loss)
			# Hold the same status for both roles even on a resisted strike.
			var flags: Dictionary = c.timed_effects._live[target].status
			var saved: bool = flags.paralyzed
			flags.paralyzed = true
			var attacking: Dictionary = c.physical._living(target)
			var receiving: Dictionary = c.physical._living(target,false,true)
			flags.paralyzed = saved
			h.check("Paralysis blocks attacking only",[false,true],[attacking.get("eligible"),receiving.get("eligible")])
			var broken := _contact(h,target,2,5)
			if _error(h,"Physical wear can break before payment",broken): return false
			h.check("Pre-strike break skips power","broken-live-source",broken.component.outcomes.get("strike",{}).get("kind"))
			h.check("Physical damage survives source break",5,broken.component.actual_loss)
		else:
			var hit := _contact(h,target,3,5)
			if _error(h,"Settle final vampiric payment",hit): return false
			h.check("Vampiric payment broke the original",true,hit.component.outcomes.get("strike",{}).get("powers",[]).any(func(p): return p.applied == 10 and p.broke and p.kind == "vampiric"))
			h.check("Final physical damage still settles",5,hit.component.actual_loss)
		h.check("Original broken source retired "+id,true,record(id).is_empty() and not c.items.equipment._actors[actor].items.has(c.items._id_key(ids[id])))
		h.check("No retained combat wear "+id,true,c.items.condition._combat_requests.is_empty())
	return true

func _artifacts(h: RefCounted) -> bool:
	var rules = preload("res://scripts/magic/artifact_combat.gd")
	for team in ["vermin","spriggans","bears","tigers","spiders","scorpions"]:
		h.check("Namira excludes "+team,0,rules.retaliation(team,5))
	h.check("odd Daedra and undead",[2,10],[rules.retaliation("daedra",5),rules.retaliation("undead",5)])
	var inv: RefCounted = h.shell.inventory_view
	if _error(h,"Open artifact inventory",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	for pair in [["namira","ring-first"],["star","amulet-first"],["razor","right-hand"]]:
		var item := record("artifact-"+pair[0])
		if _error(h,"Wear "+pair[0],inv.activate(inv._capture(item,inv.context,pair[1]))): return false
		await h.frames(2)
	inv.close()
	await h.frames(3)
	if not _npc(h): return false
	var profile: Dictionary = c.object_spells.model("soul-trap")
	var target := ""
	for candidate: String in c.enemies.sensory_roster(scope):
		if c.object_spells.souls.eligible(candidate,profile.value).eligible and c.actors.vital_projection(scope,candidate).current.health>4:
			target = candidate
			break
	h.check("eligible live soul",true,not target.is_empty())
	if target.is_empty(): return false
	var key: String = c.items._id_key(ids["artifact-star"])
	for i in 5:
		var hp: int = c.actors.vital_projection(scope,target).current.health
		if hp<1: break
		var before: int = record("artifact-razor").condition
		var contact := _contact(h,target,10+i,1)
		if _error(h,"Razor contact",contact): return false
		var strike: Dictionary = contact.component.outcomes.strike
		var ordinary: int = contact.component.outcomes.wear.results[0].applied
		h.check("ordinary wear plus only accepted special cost",before-ordinary-int(strike.get("cost",0)),record("artifact-razor").condition)
		if strike.kind=="resisted": continue
		h.check("captured HP and paid attempt",hp,strike.get("cost"))
		h.check("one lethal result",true,contact.component.death and contact.component.actual_loss==0)
		break
	h.check("automatic capture without a mark",true,c.items.utility._stored.has(key))
	if not c.items.utility._stored.has(key): return false
	if _error(h,"Open Star",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("use")
	await h.frames(2)
	var star := record("artifact-star")
	var release: Dictionary = inv.activate(inv._capture(star,inv.context,"amulet-first"))
	h.check("release stored soul","star-release",release.get("kind"))
	h.check("reusable empty Star",true,not c.items.utility._stored.has(key) and record("artifact-star").condition==star.condition)
	inv.dismiss_feedback()
	inv.close()
	await h.frames(2)
	return await _mace(h)

func _mace(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	if _error(h,"Open Mace",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	if _error(h,"Equip the Mace",inv.activate(inv._capture(record("artifact-molag"),inv.context,"right-hand"))): return false
	inv.close()
	await h.frames(3)
	var strength: int = c.actors.attribute_projection(scope,actor,"strength").raw
	var index := 20
	var touched := {}
	var capacity: int = c.actors.vital_projection(scope,actor).maximum.magicka
	var branches := {}
	for target: String in c.enemies.sensory_roster(scope):
		var v: Dictionary = c.actors.vital_projection(scope,target)
		if not v.ok or v.current.health<=5: continue
		var pool := "magicka" if v.current.magicka>0 else "strength"
		if branches.has(pool): continue
		var victim: int = c.actors.attribute_projection(scope,target,"strength").raw
		var previous: int = record("artifact-molag").condition
		index += 1
		var contact := _contact(h,target,index,5)
		if _error(h,"Mace delivery",contact): return false
		var strike: Dictionary = contact.component.outcomes.strike
		h.check("Mace pays only after save",previous-1-int(strike.get("cost",0)),record("artifact-molag").condition)
		if strike.kind=="resisted": continue
		h.check("Mace branch",pool,strike.get("pool"))
		if not strike.has("actual"): return false
		if pool=="strength":
			h.check("gain equals live victim loss",victim-c.actors.attribute_projection(scope,target,"strength").raw,c.actors.attribute_projection(scope,actor,"strength").raw-strength)
			touched = {"actor":target,"after":victim-strike.actual}
		else:
			h.check("settled magicka loss",strike.actual,v.current.magicka-c.actors.vital_projection(scope,target).current.magicka)
		branches[pool] = strike.actual
		if branches.size()==2: break
	h.observations.mace_transfers = branches
	h.check("Mace live transfer",true,branches.has_all(["strength","magicka"]) and branches.strength>0 and branches.magicka>0)
	var rows: Array = c.timed_effects._states.get(actor,{}).values().filter(func(r): return r.origin.get("trigger")=="molag")
	h.check("one accumulated 12 minute effect",true,rows.size()==1 and rows[0].expires_ms==c.calendar.query().timestamp+720000)
	if rows.size()!=1 or touched.is_empty(): return false
	var saved: RefCounted = c.timed_effects.persistence
	h.check("Mace native contribution",true,saved.save_validate(saved.capture_state()).ok)
	# Controlled ordinary TIME input, no movement or additional attacks.
	var settled: Dictionary = h.shell.ground.retry_activity()
	if _error(h,"Settle before transfer clock",settled): return false
	var started := Time.get_ticks_usec()
	for second in 60:
		var advanced: Dictionary = c.advance_calendar_frame(h.shell,1.0)
		if not advanced.ok:
			_error(h,"Advance transfer lifetime",advanced)
			return false
		if second==58: h.check("live at 11:48",true,c.timed_effects._states[actor].has(rows[0].id))
	h.observations.mace_due_usec = Time.get_ticks_usec()-started
	h.check("exact transfer endpoint",rows[0].expires_ms,c.calendar.query().timestamp)
	h.check("source clears while Mace still equipped",true,not c.timed_effects._states.get(actor,{}).has(rows[0].id) and record("artifact-molag").state.equipped)
	h.check("wielder capacity and Strength reconciled",[capacity,strength],[c.actors.vital_projection(scope,actor).maximum.magicka,c.actors.attribute_projection(scope,actor,"strength").raw])
	h.check("victim loss remains",touched.after,c.actors.attribute_projection(scope,touched.actor,"strength").raw)
	# A nearly exhausted Mace can still deal ordinary physical damage.
	# The same wearer has no active transfer after the deadline above.
	var worn: Dictionary = c.items._possessions[c.items._id_key(ids["artifact-molag"])]
	worn.condition = 4
	worn.revision += 1
	var candidate := ""
	for target: String in c.enemies.sensory_roster(scope):
		if c.actors.vital_projection(scope,target).current.health>10:
			candidate = target
			break
	if candidate.is_empty(): return false
	var victim_before: Dictionary = c.actors.vital_projection(scope,candidate).current.duplicate()
	var raw: int = c.actors.attribute_projection(scope,candidate,"strength").raw
	var rejected := _contact(h,candidate,29,5)
	if _error(h,"Settle underfunded Mace hit",rejected): return false
	var denied: Dictionary = rejected.component.outcomes.strike
	h.observations.mace_refusal = denied
	h.check("insufficient Mace pays ordinary wear only",true,record("artifact-molag").condition==3 and denied.kind in ["resisted","insufficient-condition"])
	h.check("no drain or benefit on refusal",true,c.actors.attribute_projection(scope,candidate,"strength").raw==raw and c.actors.vital_projection(scope,candidate).current.magicka==victim_before.magicka and not c.timed_effects._states.get(actor,{}).values().any(func(r):return r.origin.get("trigger")=="molag"))
	return await _wabbajack(h)

func _wabbajack(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	if _error(h,"Open Wabbajack",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	if _error(h,"Equip Wabbajack",inv.activate(inv._capture(record("artifact-wabbajack"),inv.context,"right-hand"))): return false
	inv.close()
	await h.frames(3)
	var index := 50
	h.observations.forms = []
	for target: String in c.enemies.sensory_roster(scope):
		var resident: Dictionary = c.enemies._residents[c.enemies._actors[target]]
		var origin: String = resident.request.archetype
		var inventory: Dictionary = resident.get("inventory",{}).duplicate(true)
		var old: Dictionary = c.actors._actors[target]
		if old.record.current.health<=2: continue
		var deficit: int = old.derived.limits.health-old.record.current.health
		index += 1
		# Controlled admission through the real mark owner. A transform
		# must keep this mark saveable, including its original expiry.
		var trap: Dictionary = c.magic.definition("starter-soul-trap")
		var marks: RefCounted = c.object_spells.souls
		var old_mark := {}
		if origin=="dungeon-rat" and marks.eligible(target,c.object_spells.model("soul-trap").value).eligible:
			var admission: Dictionary = marks.admit({"caster":c.player_actor,"selection":{"spell":"starter-soul-trap","entry":"trial-soul","fingerprint":trap.fingerprint},"power":{"level":1},"cast":"trial-mark"},trap.spell.effects[0],target,"trial-mark",0)
			if _error(h,"Admit before form change",admission): return false
			old_mark = marks._marks[target].values()[0].duplicate(true)
		var first := _contact(h,target,index,1)
		if _error(h,"Wabbajack delivery",first): return false
		var strike: Dictionary = first.component.outcomes.strike
		h.observations.forms.append([origin,strike])
		if strike.kind!="transformed": continue
		var live: Dictionary = c.actors._actors[target]
		h.check("Different live monster",true,live.record.career!=origin and live.record.career==strike.form)
		h.check("Same inventory",inventory,resident.get("inventory",{}))
		h.check("Same encounter",target,c.enemies._residents[resident.request.operation].actor)
		h.check("Deficit then primary once",maxi(0,live.derived.limits.health-deficit-1),live.record.current.health)
		h.check("No added cost",0,strike.cost)
		h.check("retained mark exercised on the transformed target",true,not old_mark.is_empty())
		if not old_mark.is_empty():
			var changed: Dictionary = marks._marks[target][old_mark.id]
			h.check("different form resolves its own soul",c.object_spells.model("soul-trap").value.options.souls.get(resident.archetype.body),changed.soul)
			h.check("form keeps original mark order, chance and phase",old_mark.merged({"soul":changed.soul,"soul_signature":changed.soul_signature},true),changed)
			var claim := {"schema":c.object_spells.persistence.VERSION,"serial":c.object_spells._serial,"prepared":{},"soul_serial":marks._serial,"marks":marks._marks.duplicate(true)}
			var links := {"base/object-spells":claim,"base/character":{"player":c.player_actor,"records":c.actors._actors},"base/time":{"timestamp":str(c.calendar.query().timestamp)},"base/npc":{"records":c.enemies._residents,"actors":c.enemies._actors}}
			h.check("form and current soul pass native link validation",true,c.object_spells.persistence.save_validate_links(links).ok)
			claim.marks[target][old_mark.id] = old_mark
			h.check("old soul cannot replace the new body link",false,c.object_spells.persistence.save_validate_links(links).ok)
		if live.record.current.health<2: continue
		index += 1
		var again := _contact(h,target,index,1)
		if _error(h,"Repeated Wabbajack",again): return false
		h.check("No second transformation","already-transformed",again.component.outcomes.strike.kind)
		if not await _actual_attack(h,target): return false
		return await _protected_razor(h)
	h.check("Living transformed actor",true,false)
	return false

func _actual_attack(h: RefCounted, target: String) -> bool:
	var move: Node = h.shell.placement
	var events := []
	var on_component := func(event: Dictionary):
		if event.actor==actor and event.target==target:
			var part: Dictionary = event.component
			events.append({"health":part.physical,"at_contact":c.actors.vital_projection(scope,target).current.health,"D0":part.D0,"Dp":part.Dp,"loss":part.actual_loss,"kind":part.kind,"draws":part.draws,"trace":part.trace,"strike":part.outcomes.get("strike",{})})
	c.physical.component_settled.connect(on_component)
	if not c.player_combat.drawn_intent():
		var ready: Dictionary = c.player_combat.request_ready()
		h.check("draw equipped staff",true,ready.ok)
		await h.frames(80)
	h.observations.gesture = []
	var starting_hp: int = c.actors.vital_projection(scope,target).current.health
	for tick in 480:
		if c.player_combat.readiness().get("available",false): break
		await h.frames(1)
	h.observations.before_swing = [c.snapshot(),c.player_combat.readiness(),c.gates._holds.duplicate(true),h.shell.windows.top()]
	for attempt in 12:
		if c.enemies._defeated.has(target) or c.snapshot().status!="alive": break
		var lane: Vector3 = move._actor.position-Vector3.UP*(move._shape.shape.height*0.5+0.01)
		preload("res://tests/ph_stronghold_cases.gd").place(h,target,lane,0.92)
		h.aim(c.enemies.placement._bodies[target].node.global_position)
		await h.frames(2)
		var admitted: Dictionary = c.player_combat.admit("left")
		h.observations.gesture.append(admitted)
		if not admitted.ok: break
		for frame in 240:
			await h.frames(1)
			if c.player_combat._active.is_empty(): break
		await h.frames(4)
		if events.any(func(e): return e.loss>0): break
	c.physical.component_settled.disconnect(on_component)
	h.observations.real_contact = events
	var hit: Array = events.filter(func(e): return e.loss>0 and e.D0>0 and e.strike.get("kind")=="already-transformed")
	h.check("player swing generated a real enchanted strike",true,not hit.is_empty())
	if hit.is_empty(): return false
	h.check("real Dp reduces target HP",int(hit[0].health.before)-int(hit[0].loss),hit[0].at_contact)
	h.check("loss persists after contact",true,c.actors.vital_projection(scope,target).current.health<=hit[0].at_contact and hit[0].at_contact<starting_hp)
	return true

func _protected_razor(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	if _error(h,"Open protected Razor",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	if _error(h,"Equip Razor against Shield",inv.activate(inv._capture(record("artifact-razor"),inv.context,"right-hand"))): return false
	inv.close()
	await h.frames(3)
	# Control just the starting Shield and D0. The real save, protection
	# and two health intakes must still be resolved in order.
	var timed: RefCounted = c.timed_effects
	var target := ""
	for candidate: String in c.enemies.sensory_roster(scope):
		if c.enemies._residents[c.enemies._actors[candidate]].request.archetype=="dungeon-rat" and c.actors.vital_projection(scope,candidate).current.health>2 and timed._states.get(candidate,{}).is_empty():
			target = candidate
			break
	if target=="": return false
	var hp: int = c.actors.vital_projection(scope,target).current.health
	var model: Dictionary = timed.model("shield").value
	timed._serial += 1
	var id := "timed-"+str(timed._serial)
	var row := {"id":id,"order":timed._serial,"caster":target,"spell":"enemy-shield","component":0,"effect":"shield","variant":"shield.default","source":"controlled-shield","power":100,"percentage":100,"origin":{"kind":"spell","bundle":"shield-test","level":1},"model":model,"signature":preload("res://scripts/data/variant_resolution.gd").digest_plain(model),"expires_ms":c.calendar.query().timestamp+60000,"expires_fraction":0,"shield":{"starting":100,"remaining":100}}
	if _error(h,"Set up protected target",timed._publish(target,{id:row},"controlled-shield")): return false
	for i in 10:
		var previous: int = record("artifact-razor").condition
		var remaining: int = timed._states[target][id].shield.remaining
		var result := _contact(h,target,100+i,1)
		if _error(h,"Protected strike",result): return false
		var strike: Dictionary = result.component.outcomes.strike
		var cost: int = 0 if strike.kind=="resisted" else hp
		var wear: int = result.component.outcomes.wear.results[0].applied
		h.check("ordinary and accepted wear persist through Shield",previous-wear-cost,record("artifact-razor").condition)
		h.check("both distinct damage intakes reach Shield",remaining-1-cost,timed._states[target][id].shield.remaining)
		h.check("Shield keeps victim alive",hp,c.actors.vital_projection(scope,target).current.health)
		if cost>0:
			h.check("accepted lethal attempt paid once",true,strike.kind=="razor" and strike.cost==hp and strike.vital.applied==0 and not result.component.death)
			return true
	return false

func _npc(h: RefCounted) -> bool:
	var archer := ""
	for entry: Dictionary in c.world.population.state.sources.values():
		if entry.archetype == "dungeon-thief" and entry.status == "assigned":
			archer = entry.actor
			break
	h.check("Living archer present",true,not archer.is_empty())
	if archer.is_empty(): return false
	var policy: Dictionary = c.archery.policy()
	if _error(h,"Current bow policy",policy): return false
	var bow: Dictionary = c.items.equipment.npc_bow(scope,archer,policy.value)
	if _error(h,"Actual NPC bow",bow) or not bow.available: return false
	# Isolated fixture only. Keep the actor's actual possession and apply the
	# regular template before COMBAT captures offense. No native save follows.
	var key: String = c.items._id_key(bow.weapon.id)
	var enchanted: Dictionary = c.items.enchantments.apply(c.items._possessions[key],"regular-018")
	if _error(h,"Apply regular source to NPC bow",enchanted): return false
	enchanted.record.revision += 1
	c.items._possessions[key] = enchanted.record
	bow = c.items.equipment.npc_bow(scope,archer,policy.value)
	var physical: RefCounted = c.physical
	var shot: Dictionary = physical.capture_arrow(c.archery,archer,bow.source,policy.value)
	if _error(h,"Capture NPC enchanted arrow offense",shot): return false
	var id := "regular-power-npc"
	var request := {"session":scope,"operation":id,"attack":id,"actor":archer,"target":actor,"source":bow.source,"captured":shot.captured,"direction":"","elapsed_ms":500,"layout":c.world._ticket,"origin":"enemy","contact":{"point":h.shell.placement.snapshot().position},"aim":{}}
	var number := {"kind":"positive","D0":5,"critical":false,"part":"chest"}
	var component := {"id":"weapon","numeric":{"result":number},"draws":{},"hooks":{},"phase":"payload","outcomes":{},"requests":{},"Dp":5,"source_broken":false,"trace":["numeric"]}
	physical._targets[id] = {"id":id,"request":request.duplicate(true),"attacker":shot.captured.model,"defender":physical.model(actor),"slots":[{"active":true,"id":"weapon"}],"weapon_power":true,"next":0,"component":component,"components":[],"shared_part":"","faults":{},"hold":0,"complete":false,"stop_attack":false,"termination":"","trace":[]}
	var result: Dictionary = physical.resolve(request)
	if _error(h,"Settle exact original NPC bow",result): return false
	h.check("NPC vampiric strike cost",1489,c.items.inspect(scope,bow.weapon.id).record.condition)
	h.check("retaliation after physical impact",1495,record("artifact-namira").condition)
	h.check("retaliation not another attack","namira",result.receipt.components[0].outcomes.reaction.get("kind"))
	return not _error(h,"Release original bow contact",physical.release_target(c.archery,id))

func _continuous(h: RefCounted) -> bool:
	var inv: RefCounted = h.shell.inventory_view
	var present := ids.has_all(["regular-022","regular-029"])
	h.check("Defensive and skill powers available",true,present)
	if not present: return false
	var skill: int = c.actors.magic_context(scope,actor,["dragonish"]).skills.dragonish
	var timed: RefCounted = c.timed_effects
	if _error(h,"Open Inventory for continuous sources",h.shell.open_inventory()): return false
	await h.frames(2)
	inv.set_mode("equip")
	await h.frames(2)
	for id in ["regular-022","regular-029"]:
		if _error(h,"Equip "+id,inv.activate(inv._capture(record(id),inv.context))): return false
		await h.frames(2)
	var counter: RefCounted = c.health_effects.counter
	# Toggle only the restriction projection, synchronously, without an
	# intervening frame. Held sources must not be dispelled by silence.
	var wand := record("regular-014")
	inv.set_mode("use")
	await h.frames(2)
	var flags: Dictionary = timed._live[actor].status
	var was_silent: bool = flags.silenced
	flags.silenced = true
	var blocked: Dictionary = inv.activate(inv._capture(wand,inv.context))
	flags.silenced = was_silent
	h.check("Silence blocks deliberate item release","silenced",blocked.get("kind"))
	h.check("No wear on blocked activation",wand.condition,record("regular-014").condition)
	inv.dismiss_feedback()
	inv.set_mode("equip")
	await h.frames(2)
	h.check("Eligible destruction ward",100,counter.chance(actor,"spell-absorption",{"school":"destruction"},false).percent)
	h.check("Ward cannot absorb forbidden self spell",0,counter.chance(actor,"spell-absorption",{"school":"destruction"},true).percent)
	h.check("Dragonish receives declared skill bonus",skill+15,c.actors.magic_context(scope,actor,["dragonish"]).skills.dragonish)
	if _error(h,"Active continuous state validates",timed.persistence.save_validate(timed.persistence.capture_state())): return false
	if _error(h,"Remove just bracelet",inv.activate(inv._capture(record("regular-029"),inv.context,"bracelet-first"))): return false
	await h.frames(2)
	h.check("Skill removal is source scoped",skill,c.actors.magic_context(scope,actor,["dragonish"]).skills.dragonish)
	inv.close()
	await h.frames(2)
	# Place a real equipped source just before its last wear tick. The
	# real TIME owner must dispatch it and retire exactly that source.
	var ring: Dictionary = c.items._possessions[c.items._id_key(ids["regular-035"])]
	ring.condition = 1
	ring.revision += 1
	var active: Array = timed._states[actor].values().filter(func(row): return row.origin.get("item") == c.items._id_key(ring.id))
	if active.size() != 1: return false
	active[0].expires_ms = int(c.calendar.query().timestamp)+10
	timed._reindex(actor)
	for i in 30:
		await h.frames(1)
		if record("regular-035").is_empty(): break
	h.check("Final scheduled wear retires the ring",true,record("regular-035").is_empty())
	h.check("Cleanup removes exactly the ring contribution",false,timed._states.get(actor,{}).has(active[0].id))
	h.check("Independent paid Light persists",true,timed._states.get(actor,{}).values().any(func(r): return r.effect == "light"))
	h.check("Ward survives other source break",100,counter.chance(actor,"spell-absorption",{"school":"destruction"},false).percent)
	return record("regular-035").is_empty()

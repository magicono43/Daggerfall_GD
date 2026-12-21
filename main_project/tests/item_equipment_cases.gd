extends "res://tests/item_construction_cases.gd"
const EquipmentData = preload("res://scripts/data/item_equipment.gd")
const InventoryInput = preload("res://tests/inventory_input.gd")
var core: SessionLifecycle
var controlled: RefCounted
var storage := {}
var sequence := 0
var sources := preload("res://tests/controlled_actor_source.gd").new()
var actor_ticket := {}
var view_factory := ViewFactory.new()

class ViewFactory:
	extends RefCounted
	var calls := 0
	var fail_create := false
	func create(shell: RefCounted) -> RefCounted:
		calls += 1
		return null if fail_create else preload("res://scripts/ui/inventory_view.gd").new(shell)

class ProtectionParticipant:
	extends "res://scripts/char/equipment_protection.gd"
	var fail_before := false
	var lose_ack := false
	func commit(session: String, actor: String, revision: int, contributions: Dictionary, policy: Dictionary) -> Dictionary:
		if fail_before: return {"ok":false,"kind":"controlled_failure"}
		var result := super.commit(session,actor,revision,contributions,policy)
		return {"ok":false,"kind":"controlled_lost_ack"} if result.ok and lose_ack else result

class Participant:
	extends "res://tests/controlled_session_provider.gd"
	var items: RefCounted
	var actors: RefCounted
	var revision := 1
	var veto := false
	var fail_prepare := false
	var fail_delivery := false
	var condition_outcomes := {}
	var condition_phases := {}
	var condition_order: Array = []
	var condition_fail := ""
	var condition_lost_ack := ""
	var condition_power := false
	var condition_veto := false
	var condition_reenter := Callable()
	var condition_reentry := {}
	var changed := false
	var reenter := Callable()
	var reentry_result := {}
	var deliveries := {}
	var preparations := 0
	var applications := 0
	var initial_shields := 0
	var remote_limit := 0
	var admission_sample := {} # Enabled only by the Inventory population case.
	var capacity_bonus := 100000 # Controlled headroom, not a stock gameplay value.
	var review_items: Array = []
	var powers := preload("res://tests/controlled_equipment_powers.gd").new()
	var changed_material := ""
	func cleanup(ticket: Dictionary, session: String) -> Dictionary:
		var result := super.cleanup(ticket,session)
		if result.get("ok",false): powers.retire()
		return result
	func equipment_source_prepare(_r: Dictionary) -> Dictionary:
		return {"ok":true,"material":changed_material} if not changed_material.is_empty() else {"ok":false,"kind":"admission_rejected"}
	func equipment_powers_prepare(r: Dictionary) -> Dictionary: return powers.prepare(r)
	func equipment_powers_complete(r: Dictionary) -> Dictionary: return powers.complete(r)
	func equipment_powers_capture(_r: Dictionary) -> Dictionary: return {"ok":true,"state":powers.capture()}
	func equipment_powers_reconstruct_prepare(r: Dictionary) -> Dictionary:
		var candidate := preload("res://tests/controlled_equipment_powers.gd").new()
		candidate.scope = r.session
		var checked: Dictionary = candidate.reconstruct(r.restoration)
		if not checked.ok: return {"ok":false,"kind":"incompatible_provider_state"}
		var expected: Array = r.powers.keys(); expected.sort()
		var actual: Array = candidate.sources.get(r.actor,{}).keys(); actual.sort()
		if expected != actual: return {"ok":false,"kind":"incompatible_provider_state"}
		for item in r.powers:
			var ids: Array = []
			for power: Dictionary in r.powers[item]:
				ids.append(power.id)
				if candidate.sources[r.actor][item].get(power.id,{}).get("provider") != power.provider: return {"ok":false,"kind":"incompatible_provider_state"}
			var present: Array = candidate.sources[r.actor][item].keys(); present.sort(); ids.sort()
			if present != ids: return {"ok":false,"kind":"incompatible_provider_state"}
		for actor in candidate.sources:
			if actor != r.actor and candidate.sources[actor] != powers.sources.get(actor,{}): return {"ok":false,"kind":"incompatible_provider_state"}
		return {"ok":true}
	func equipment_powers_reconstruct(r: Dictionary) -> Dictionary:
		if powers.receipts.has(r.operation): return {"ok":powers.receipts[r.operation] == JSON.stringify(r,"",true).sha256_text()}
		var checked := equipment_powers_reconstruct_prepare(r)
		if not checked.ok: return checked
		var restored: Dictionary = powers.reconstruct(r.restoration)
		if not restored.ok: return {"ok":false,"kind":"incompatible_provider_state"}
		powers.receipts[r.operation] = JSON.stringify(r,"",true).sha256_text()
		return {"ok":true}
	func initialize_baseline(_ticket: Dictionary) -> Dictionary:
		powers = preload("res://tests/controlled_equipment_powers.gd").new()
		return {"pending":true}
	func bindings() -> Array:
		var contexts := []
		for actor in ["player","companion"]:
			contexts.append({"id":actor,"custody":"equipment-review","pool":["dfu-item-113","dfu-item-115","dfu-item-109","dfu-item-141","dfu-item-131","dfu-item-102"],"worn":true,"copy":true,"collections":{"provider":"builtin.ordinary-v1","types":[]},"equipment":{"contract":"equipment-transition-v1","actor":actor,"layout":"stock" if actor == "player" else "custom","provider":"controlled.equipment-v1","removal_providers":["controlled.curse-v1"]}})
		contexts.append({"id":"remote","custody":"equipment-review","pool":["dfu-item-113","dfu-item-131"],"worn":true,"copy":true,"collections":{"provider":"builtin.ordinary-v1","types":[]}})
		for entry in contexts:
			if entry.has("equipment"):
				entry.equipment["power_providers"] = ["controlled.powers-v1"]
				entry.equipment["property_provider"] = "controlled.properties-v1"
				entry.equipment["condition_participants"] = ["controlled.breaks-v1","controlled.protected-v1"]
				entry.equipment["condition_providers"] = {"wear":"controlled.combat-v1","repair":"controlled.repair-v1","charge":"controlled.magic-v1","maximum":"controlled.properties-v1","profile":"controlled.properties-v1"}
			if entry.id == "player": entry.capacity = {"kind":"carried","actor":"player","profile":"baseline-capacity","access":"baseline-access","wagon":"","exit":""}
			if entry.id == "player": entry.pool.append_array(review_items)
		var actor_binding: Dictionary = actors.service_binding(items._scope if not items._scope.is_empty() else actors._actors.player.record.session)
		actor_binding.player_actor = "player"
		return [items.service_binding(),actor_binding,{"role":"equipment-review","owner":"DEV","lifetime":"session","required":true,"ready":true,"provider":self,"item_contexts":contexts}]
	func collection_now() -> int: return 0
	func collection_revision() -> int: return revision
	func collection_intake(_r: Dictionary) -> Dictionary: return {"ok":false,"kind":"unsupported"}
	func collection_state(_r: Dictionary) -> Dictionary: return {"ok":true}
	func collection_admission_context_only(r: Dictionary) -> bool:
		return r.collection.context == "player"
	func collection_admit(r: Dictionary) -> Dictionary:
		if not admission_sample.is_empty():
			admission_sample.calls += 1
			admission_sample.entries += r.get("before",[]).size()+r.get("after",[]).size()
			if admission_sample.get("stale_once",false):
				admission_sample.stale_once = false
				revision += 1
		if remote_limit > 0 and r.collection.context == "remote":
			var total := 0
			for entry: Dictionary in r.after: total += entry.quantity
			if total > remote_limit: return {"ok":false,"kind":"admission_rejected"}
		return {"ok":true}
	func condition_reconstruct_prepare(_r: Dictionary) -> Dictionary: return {"ok":true}
	func condition_prepare(r: Dictionary) -> Dictionary:
		if condition_outcomes.get(r.outcome,{}) != r.request: return {"ok":false,"kind":"unauthorized_outcome"}
		if condition_veto: return {"ok":false,"kind":"protected_break_rejected"}
		return {"ok":true,"contract":"item-condition-v1","participants":r.requirements,"phase":"committed-power" if condition_power and r.action == "wear" else ("physical-wear" if r.action == "wear" else r.action)}
	func condition_phase(r: Dictionary) -> Dictionary:
		if condition_fail == r.delivery: return {"ok":false,"kind":"controlled_failure"}
		var key: String = r.operation+":"+r.delivery
		if not condition_phases.has(key):
			condition_phases[key] = r.duplicate(true)
			condition_order.append(r.delivery)
			if r.delivery == "breaks" and condition_reenter.is_valid():
				condition_reentry = condition_reenter.call()
				condition_reenter = Callable()
		if condition_lost_ack == r.delivery: return {"ok":false,"kind":"controlled_lost_ack"}
		return {"ok":true}

	func equipment_prepare(r: Dictionary) -> Dictionary:
		preparations += 1
		if reenter.is_valid():
			var callback := reenter
			reenter = Callable()
			reentry_result = callback.call()
		if changed: revision += 1
		if fail_prepare: return {"ok":false,"kind":"provider_failure"}
		if veto and not r.removal.is_empty(): return {"ok":false,"kind":"removal_resisted","reason":"Hidden provider metadata must not reach UI."}
		# Deliberately controlled timing, not stock gameplay durations. Nonweapon
		# timings are explicit and never index a weapon table.
		return {"ok":true,"contract":"equipment-transition-v1","timing":{"left":{"outgoing_ms":17,"incoming_ms":23},"right":{"outgoing_ms":19,"incoming_ms":29}},"provenance":"controlled-timing-only"}
	func equipment_complete(r: Dictionary) -> Dictionary:
		if not deliveries.has(r.operation):
			deliveries[r.operation] = r.duplicate(true)
			applications += 1
			if r.action == "equip" and r.hand_role == "shield": initial_shields += 1
		if fail_delivery: return {"ok":false,"kind":"provider_failure"}
		return {"ok":true}
	func item_capacity_context(_r: Dictionary) -> Dictionary:
		return {"ok":true,"revision":revision,"modifiers":[{"source":"controlled-headroom","kg":capacity_bonus}],"wagon":{}}

func request(context_id := "player") -> Dictionary:
	sequence += 1
	return {"session":scope,"context":context_id,"request":"equipment-case-"+str(sequence)}
func view_context(actor := "player") -> Dictionary:
	return {"session":scope,"context":actor,"actor":actor,"layout":"stock" if actor == "player" else "custom","inventory":storage[actor]}
func equipment(actor := "player") -> Dictionary:
	return item_owner.equipment.projection(controlled,view_context(actor))
func grant_request(profile: String, actor: String, quantity: int, condition := -1) -> Dictionary:
	var r := request(actor).merged({"profile":profile,"body":"male-human","category":"neutral" if profile in ["dfu-item-141","dfu-item-131"] else ("plate" if int(profile.trim_prefix("dfu-item-")) in range(102,113) else "weapon"),"quantity":quantity,"style":"default"})
	if profile not in ["dfu-item-141","dfu-item-131"]: r.material = "steel"
	if condition >= 0: r.condition = condition
	return r
func grant(profile := "dfu-item-113", actor := "player", quantity := 1, condition := -1) -> Dictionary:
	var r := grant_request(profile,actor,quantity,condition)
	var made: Dictionary = item_owner.construct(controlled,r)
	if not made.ok: return made
	var insertion := request(actor).merged({"action":"insert","id":made.record.id,"quantity":quantity,"destination":storage[actor],"mode":"no_stack"})
	var inserted: Dictionary = item_owner.collections.execute(controlled,insertion)
	return item_owner.inspect(scope,made.record.id) if inserted.ok else inserted
func command(record: Dictionary, action := "equip", slot := "", displace := true, actor := "player") -> Dictionary:
	return request(actor).merged(view_context(actor),true).merged({"action":action,"id":record.id,"item_revision":record.revision,"equipment_revision":equipment(actor).revision,"slot":slot,"displace":displace},true)
func execute(record: Dictionary, action := "equip", slot := "", displace := true, actor := "player") -> Dictionary:
	return item_owner.equipment.execute(controlled,command(record,action,slot,displace,actor))
func inspect(record: Dictionary) -> Dictionary:
	return item_owner.inspect(scope,record.id).record
func snapshot() -> Dictionary:
	return {"possessions":item_owner._possessions.duplicate(true),"equipment":item_owner.equipment._actors.duplicate(true),"counters":item_owner.counters(),"deliveries":controlled.applications,"randomness":core.randomness.snapshot()}

# The controlled bronze material copies steel construction. Supply the same
# explicit equivalence to the current presentation and physical validators.
func bronze_mappings(root: String) -> void:
	for file in ["first_person","physical"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/"+file+".json"))
		var patches := []
		for entry: Dictionary in data.entries:
			if entry.id not in ["stock","dfu-item-113"]: continue
			var fields := {}
			for field in ["materials","ranks","material_accuracy","material_damage"]:
				if entry.value.has(field):
					var mapping: Dictionary = entry.value[field]
					fields[field] = mapping.merged({"bronze":mapping.steel})
			patches.append({"id":entry.id,"value":fields})
		write(root.path_join("Overrides/equipment-"+file+".json"),JSON.stringify({"domain":data.domain,"path":"profiles","operation":"patch","entries":patches}))

func run(shell: Control, fixture: Dictionary) -> Dictionary:
	sandbox = fixture.sandbox
	var use_only: bool = fixture.get("stage") == "item-use-refusal"
	var controller: RefCounted = shell.controller
	check("removal provider declared before publication",true,controller.providers.declare_item_removal_provider("controlled.curse-v1").ok)
	check("power provider declared before publication",true,controller.providers.declare_item_power_provider("controlled.powers-v1").ok and controller.providers.declare_item_power_provider("controlled.unbound-v1").ok)
	check("inventory factory staged through registration",true,controller.providers.stage_inventory_view("equipment.test","1.0.0",view_factory.create).ok)
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/equipment.json"))
	if not use_only and not fixture.get("inventory_review",false): preload("res://tests/item_equipment_mod_cases.gd").new().publication(self,controller)
	# Exercise a complete package replacement, followed by the existing captured
	# loose patches, through the actual main-menu publication path.
	# The complete replacement must also retain the current accessory maps
	# required by wearable magic pools. Follow the adapter's shipped order.
	var bundled_equipment := []
	for source: Dictionary in EquipmentData.new().bundled_contributions():
		bundled_equipment.append_array(JSON.parse_string(source.bytes.get_string_from_utf8()).entries)
	# The custom construction fixture below supplies a disclosed weapon material.
	# Keep its name explicit in this complete replacement, like its other maps.
	for entry: Dictionary in bundled_equipment:
		if entry.id == "weapon-display": entry.value.materials["bronze"] = {"collection":"weapon-materials","key":"bronze"}
	var view_profile := {}
	for entry: Dictionary in original.entries:
		if entry.id == "stock-view": view_profile = entry.value.duplicate(true)
	if not fixture.get("inventory_review",false): view_profile.actions.quantity = "Move Quantity"
	view_profile.provider = "equipment.test"
	if not fixture.get("inventory_review",false): view_profile.pane_order = ["equipment","accessories","carried","actions","remote"]
	if not fixture.get("inventory_review",false): view_profile.inventory = {"hide_equipped":false,"show_all":true,"default_category":"all"}
	write(controller.mods.root.path_join("Overrides/inventory-view.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-view","value":view_profile}]}))
	var stock: Dictionary = original.entries[0].value.duplicate(true)
	var custom := stock.duplicate(true)
	custom.slots["rune-first"] = {"label":"First rune","region":"accessory","hand":"none"}
	custom.slots["rune-second"] = {"label":"Second rune","region":"accessory","hand":"none"}
	var dagger: Dictionary
	var clothing: Dictionary
	var custom_armor: Dictionary
	for entry: Dictionary in original.entries:
		if entry.id == "stock-dfu-item-113": dagger = entry.value.duplicate(true)
		if entry.id == "stock-dfu-item-141": clothing = entry.value.duplicate(true)
		if entry.id == "stock-dfu-item-102": custom_armor = entry.value.duplicate(true)
	if not fixture.get("inventory_review",false): dagger.placements.reverse() # Dedicated mod qualification only.
	dagger.materials["bronze"] = ["forbidden_material/iron"]
	# This mod extends a physical dependency, so it must publish its protection
	# value too; added materials never inherit a coincidentally named baseline.
	var dagger_protection: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/protection.json")).entries.filter(func(e: Dictionary): return e.id == dagger.protection)[0].value.duplicate(true)
	dagger_protection.values.weapon["bronze"] = 0
	write(controller.mods.root.path_join("Overrides/equipment-protection.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":dagger.protection,"value":dagger_protection}]}))
	if not fixture.get("inventory_review",false):
		var composition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/protection.json")).entries[0].value.duplicate(true)
		composition.composition = "lowest"
		write(controller.mods.root.path_join("Overrides/equipment-composition.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"protection-policy","value":composition}]}))
	var companion_dagger := dagger.duplicate(true)
	companion_dagger.layout = "custom"
	custom_armor.layout = "custom"
	custom_armor["powers"] = [{"id":"ward","provider":"controlled.powers-v1","readiness":"equipped","reactivation":"genuine-cycle"},{"id":"glow","provider":"controlled.powers-v1","readiness":"ready","reactivation":"genuine-cycle"}]
	clothing.layout = "custom"
	clothing.protection = "controlled-protection"
	clothing["powers"] = [{"id":"comfort","provider":"controlled.powers-v1","readiness":"equipped","reactivation":"genuine-cycle"}]
	clothing["removal"] = {"provider":"controlled.curse-v1","forced":"recovery-required","feedback":"resisted"}
	clothing.placements = [{"slot":"rune-first","reserves":["rune-first","rune-second"],"conflicts":[]}]
	var package := manifest("equipment.test")
	package.content = ["equipment.json","construction.json"] if fixture.get("inventory_review",false) else ["equipment.json","stack.json","construction.json"]
	package.capabilities = ["data.item-equipment-v1","data.item-collections-v1","data.item-construction-v1"]
	package.capabilities.append("text-catalog-v1"); package.content.append("bronze-name.csv")
	var root: String = controller.mods.root.path_join("Mods/Equipment")
	var inventory_mods: RefCounted
	if fixture.get("stage") == "inventory-stress" and fixture.inputs.get("mod_review",false):
		inventory_mods = load("res://tests/inventory_mod_cases.gd").new()
		if not inventory_mods.install(self,controller,package,root,view_profile,int(fixture.inputs.items)): return terminal(fixture)
	write(root.path_join("bronze-name.csv"),"schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value\ntext-catalog-v1,text-token-v1,weapon-materials,en,bronze,add,en,false,false,,false,Bronze\n")
	if not fixture.get("inventory_review",false):
		package.content.append("reverse-conflicts.json")
		var reverse_armor: Dictionary = original.entries.filter(func(e: Dictionary): return e.id == "stock-dfu-item-102")[0].value.duplicate(true)
		reverse_armor.placements[0].conflicts = ["left-hand"]
		write(root.path_join("reverse-conflicts.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-102","value":reverse_armor}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	var additions := [{"id":"custom","value":custom},{"id":"custom-dfu-item-141","value":clothing},{"id":"custom-dfu-item-113","value":companion_dagger},{"id":"custom-dfu-item-102","value":custom_armor}]
	additions.append({"id":"controlled-protection","value":{"schema":"item-equipment-v1","kind":"protection","provenance":{"source":"Explicit controlled mod overlap fixture, not stock gameplay"},"coverage":["chest"],"dependencies":["category","material"],"values":{"neutral":{"none":-5}}}})
	var condition_base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/condition.json")).entries[0].value
	var condition_breaks: Dictionary = condition_base.duplicate(true)
	condition_breaks.breaks = "controlled.breaks-v1"
	additions.append({"id":"controlled-break-condition","value":condition_breaks})
	var condition_charge: Dictionary = condition_base.duplicate(true)
	condition_charge.charge = "energy"
	condition_charge.charge_maximum = 20
	additions.append({"id":"controlled-charge-condition","value":condition_charge})
	var condition_charge_destroy: Dictionary = condition_charge.duplicate(true)
	condition_charge_destroy.charge_fate = "destroy"
	additions.append({"id":"controlled-charge-destroy","value":condition_charge_destroy})
	var condition_protected: Dictionary = condition_breaks.duplicate(true)
	condition_protected.protected = "participant"
	condition_protected.protection_provider = "controlled.protected-v1"
	additions.append({"id":"controlled-protected-condition","value":condition_protected})
	var protected_mapping: Dictionary = original.entries.filter(func(e: Dictionary): return e.id == "stock-dfu-item-115")[0].value.duplicate(true)
	protected_mapping.layout = "custom"
	protected_mapping.hand_role = "none"
	protected_mapping.condition = "controlled-protected-condition"
	protected_mapping.removal = {"provider":"controlled.curse-v1","forced":"compatible-break","feedback":"resisted"}
	protected_mapping.placements = [{"slot":"rune-first","reserves":["rune-first","rune-second"],"conflicts":[]}]
	protected_mapping.powers = [{"id":"protected-comfort","provider":"controlled.powers-v1","readiness":"equipped","reactivation":"genuine-cycle"}]
	additions.append({"id":"custom-dfu-item-115","value":protected_mapping})
	var retained_artifact: Dictionary = condition_base.duplicate(true)
	retained_artifact.classification = "artifact"
	retained_artifact.fate = "retain"
	additions.append({"id":"controlled-retained-artifact","value":retained_artifact})
	var homogeneous: Dictionary = condition_base.duplicate(true)
	homogeneous.representation = "homogeneous-per-unit-v1"
	additions.append({"id":"controlled-homogeneous","value":homogeneous})
	companion_dagger.condition = "controlled-homogeneous"
	additions[2].value = companion_dagger
	var nondurable: Dictionary = original.entries.filter(func(e: Dictionary): return e.id == "stock-dfu-item-141")[0].value.duplicate(true)
	nondurable.layout = "custom"
	nondurable.profile = "dfu-item-131"
	nondurable.durability = "non-durable"
	nondurable.condition = "non-durable-condition"
	additions.append({"id":"custom-dfu-item-131","value":nondurable})
	var unbound: Dictionary = original.entries.filter(func(e: Dictionary): return e.id == "stock-dfu-item-109")[0].value.duplicate(true)
	unbound.layout = "custom"
	unbound["powers"] = [{"id":"unbound-ward","provider":"controlled.unbound-v1","readiness":"equipped","reactivation":"genuine-cycle"}]
	additions.append({"id":"custom-dfu-item-109","value":unbound})
	var construction: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/construction.json"))
	var bronze := {}
	var dagger_construction := {}
	for entry: Dictionary in construction.entries:
		if entry.id == "steel": bronze = entry.value.duplicate(true)
		if entry.id == "dfu-item-113": dagger_construction = entry.value.duplicate(true)
	dagger_construction.materials.append("bronze")
	bronze_mappings(controller.mods.root)
	write(root.path_join("construction.json"),JSON.stringify({"domain":"item.construction","path":"profiles","operation":"add","entries":[{"id":"bronze","value":bronze}]}))
	write(controller.mods.root.path_join("Overrides/equipment-construction.json"),JSON.stringify({"domain":"item.construction","path":"profiles","operation":"patch","entries":[{"id":"dfu-item-113","value":dagger_construction}]}))
	var invalid := custom.duplicate(true)
	invalid.slots["extra-hand"] = {"label":"Forbidden extra hand","region":"body","hand":"right"}
	if not fixture.get("inventory_review",false):
		check("extra hand schema rejects",false,EquipmentData.new().validate_record("custom",invalid).is_empty())
		check("nonrestriction ability cannot masquerade as career prohibition",false,EquipmentData.traits(["expertise/short_blade"]))
	write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"replace","entries":bundled_equipment+additions}))
	write(root.path_join("stack.json"),JSON.stringify({"domain":"item.collections","path":"policies","operation":"patch","entries":[] if fixture.get("inventory_review",false) else [{"id":"weapon","value":{"eligible":true}}]}))
	var invalid_dagger := companion_dagger.duplicate(true)
	invalid_dagger.condition = "missing-condition-profile"
	invalid_dagger.materials.bronze = ["forbidden_material/irno"]
	var invalid_additions := additions.duplicate(true)
	invalid_additions[2].value = invalid_dagger
	invalid_additions[4].value.values.neutral = {"iron":-5} # Valid shape, missing actual none dependency.
	# Loose overrides are captured once per application. Repair a package input,
	# while the separate valid stock loose override proves its retained precedence.
	write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"replace","entries":bundled_equipment+invalid_additions}))
	write(controller.mods.root.path_join("Overrides/equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-113","value":dagger}]}))
	controller.mods.rescan()
	controller.mods.edit("equipment.test","toggle")
	if use_only or fixture.get("inventory_review",false):
		write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"replace","entries":bundled_equipment+additions}))
		write(controller.mods.root.path_join("Overrides/equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-113","value":dagger}]}))
		controller.mods.rescan()
		controller.mods.save_profile()
		controller.settings.apply({"startup/show_setup":false})
	controller.select_folder(fixture.classic_source)
	if inventory_mods != null and not inventory_mods.recover(self,controller): return terminal(fixture)
	if not use_only and not fixture.get("inventory_review",false):
		check("invalid equipment package rejects atomically",false,controller.prepared_content.ok)
		check("invalid candidate publishes nothing",-1,controller.providers.definitions.content_ticket())
		check("unknown career mapping rejects package",true,controller.prepared_content.get("issues",[]).any(func(issue: Dictionary): return str(issue).contains("forbidden_material/irno")))
		check("invalid condition reference rejects package",true,controller.prepared_content.get("issues",[]).any(func(issue: Dictionary): return str(issue).contains("condition profile missing")))
		check("invalid protection mapping rejects package",true,controller.prepared_content.get("issues",[]).any(func(issue: Dictionary): return str(issue).contains("protection dependency mapping")))
		write(root.path_join("equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"replace","entries":bundled_equipment+additions}))
		write(controller.mods.root.path_join("Overrides/equipment.json"),JSON.stringify({"domain":EquipmentData.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock-dfu-item-113","value":dagger}]}))
		controller.mods.rescan()
	var started := Time.get_ticks_usec()
	var published: Dictionary = controller.continue_to_menu("run")
	if not published.ok: observations.publication_failure = {"reason":published.get("reason"),"issues":published.get("issues",[])}
	observations.complete_preparation_usec = Time.get_ticks_usec()-started
	check("complete composition publishes equipment",true,published.ok)
	if not published.ok: return terminal(fixture)
	core = shell.session_shell.core
	core.formulas = controller.providers.formulas
	item_owner = core.items
	controlled = Participant.new()
	if fixture.get("inventory_review",false): controlled.review_items = ["dfu-item-202","dfu-item-190","dfu-item-124","dfu-item-107","dfu-item-191","dfu-item-192"]
	controlled.items = item_owner
	controlled.actors = core.actors
	core.provider = controlled
	core.startup_route_changed("main_menu")
	check("equipment controlled baseline pending","pending",core.request({"id":"equipment-session","mode":"new","origin":""}).kind)
	scope = core.snapshot().session
	actor_ticket = core.ticket()
	for actor in ["player","companion"]:
		var capture: Dictionary = preload("res://tests/actor_state_cases.gd").new().captured(actor)
		if fixture.get("inventory_review",false):
			capture.identity.portrait = "classic-00"
			if actor == "player": capture.identity.race = "dark-elf"
		capture.skills.erase("added-skill")
		# Captured custom-career facts are owned by CHAR. The alternate actor
		# proves actor-specific source selection rather than a global-player test.
		capture.choices.custom_career = {"traits":["forbidden_weaponry/short_blade","forbidden_armor/chain"] if actor == "companion" else []}
		check("CHAR initializes "+actor,true,core.actors.fresh(scope,core.ticket(),capture,{"provider":"controlled-clock-v1","unit":"game-millisecond","instant":0},[{"id":"controlled-source","provider":sources}]).ok)
	core.complete_baseline(core.ticket(),{"ok":true,"services":controlled.bindings()})
	check("real equipment requester ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return terminal(fixture)
	for actor in ["player","companion","remote"]:
		storage[actor] = item_owner.collections.execute(controlled,request(actor).merged({"action":"create","name":"inventory"})).collection.id
	if use_only:
		var row := grant()
		check("carried unsupported item granted",true,row.ok)
		if row.ok: await ui_cases(shell,row.record)
		var report := terminal(fixture)
		report.stage = fixture.stage
		report.downstream = "Controlled player and customized Inventory Use only."
		return report
	if fixture.get("stage") == "inventory-stress" and fixture.get("inventory_review",false):
		check("Inventory stress completed",true,await load("res://tests/inventory_stress_cases.gd").new().run(self,shell,int(fixture.inputs.items),inventory_mods))
		var report := terminal(fixture)
		report.downstream = "Stock Inventory with controlled equipment participants and carry headroom."
		return report
	if fixture.get("inventory_review",false): return await review(shell,fixture)
	preload("res://tests/item_equipment_mod_cases.gd").new().placement(self)
	owner_cases()
	protection_power_cases()
	preload("res://tests/item_condition_cases.gd").new().run(self)
	performance_cases()
	await ui_cases(shell)
	var condition_cases := preload("res://tests/item_condition_cases.gd").new()
	condition_cases.h = self
	var condition_stale: Dictionary = condition_cases.request(grant("dfu-item-113","companion",1,1).record,"wear",1,"","companion")
	var stale := command(grant().record)
	controlled.fail_delivery = true
	check("session retirement starts with retained partial transition","recovery_required",item_owner.equipment.execute(controlled,stale).kind)
	var retired_from_gate := {"done":false}
	var retire_at_cleanup: bool = DisplayServer.get_name() != "headless"
	observations["condition_retirement_gate"] = "cleanup" if retire_at_cleanup else "outer"
	var retire_observer := func() -> void:
		if retired_from_gate.done or not item_owner.condition.pending("companion"): return
		if retire_at_cleanup and not item_owner.equipment._pending.has("companion"): return
		retired_from_gate.done = true
		core.request({"id":"end-equipment-session","mode":"return","origin":scope})
		core.confirm(core.ticket(),true)
	core.gates.changed.connect(retire_observer)
	check("condition gate observer retirement rejects stale continuation","stale_session",item_owner.condition.execute(controlled,condition_stale).get("kind","unexpected-success"))
	core.gates.changed.disconnect(retire_observer)
	check("condition retired session rejects callbacks","stale_session",item_owner.condition.execute(controlled,condition_stale).kind)
	check("condition retirement clears all scoped receipts",true,retired_from_gate.done and item_owner.condition._receipts.is_empty() and item_owner.condition._pending.is_empty() and item_owner.condition._retired.is_empty() and item_owner.condition._episodes.is_empty() and item_owner.condition._profiles.is_empty() and item_owner.condition._outcomes.is_empty())
	condition_cases.h = null
	check("retired equipment request rejects","stale_session",item_owner.equipment.execute(controlled,stale).kind)
	check("retirement clears equipment references",true,item_owner.equipment._actors.is_empty())
	check("retirement clears CHAR protection",true,core.actors.protection._actors.is_empty())
	check("retirement clears controlled MAGIC sources",true,controlled.powers.sources.is_empty())
	check("retirement clears unfinished contribution receipts",true,item_owner.equipment._pending.is_empty() and item_owner.equipment._receipts.is_empty())
	var result := terminal(fixture)
	result.downstream = "Real DATA/MOD/CORE/CHAR/ITEM and stock UI handlers; explicit controlled timing/removal participant. Combat/MAGIC/native equipment restore and physical device acceptance remain open."
	return result

func review(shell: Control, fixture: Dictionary) -> Dictionary:
	controlled.capacity_bonus = 0 # Normal review displays actual CHAR capacity.
	controlled.revision += 1
	var shirt := review_item("dfu-item-202","purple","0")
	var pants := review_item("dfu-item-190","light-brown","1")
	var mace := review_item("dfu-item-124","steel","default")
	var helm := review_item("dfu-item-107","steel","5")
	var inner := review_item("dfu-item-191","red","0")
	var outer := review_item("dfu-item-192","blue","0")
	var leather := review_item("dfu-item-102","leather","default","leather")
	var chain := review_item("dfu-item-102","chain","default","chain")
	var plate := review_item("dfu-item-102","steel","default")
	execute(mace,"equip","right-hand")
	execute(shirt)
	execute(pants)
	var shield: Dictionary = grant("dfu-item-109").record
	execute(shield,"equip","left-hand")
	var dagger: Dictionary = grant().record
	grant("dfu-item-115")
	grant("dfu-item-109")
	var stack: Dictionary = grant("dfu-item-131","player",8).record
	for index in 35: grant("dfu-item-141")
	grant("dfu-item-113","remote")
	var ui: RefCounted = shell.session_shell
	check("review binds stock owner",true,ui.bind_inventory(controlled,view_context().merged({"remote":{"context":"remote","inventory":storage.remote}})).ok)
	check("review opens stock inventory",true,ui.open_inventory().ok)
	ui.inventory_view.notice = "Controlled review: ITEM possessions and stock UI are real. Timing/removal participants are controlled; combat, powers and native equipment restore remain pending."
	if not fixture.get("review_smoke",false):
		ui.inventory_view.category = "equipment"
		ui.inventory_view.mode = "equip"
		ui.inventory_view._focus = "mode-equip"
	await shell.get_tree().process_frame
	if fixture.get("review_smoke",false):
		AudioServer.set_bus_mute(0,true) # Only this disposable smoke process; human preview stays audible.
		var stock: RefCounted = ui.inventory_view
		check("stock inventory defaults to weapons and armor","equipment",stock.category)
		check("stock inventory omits All filter",false,stock.buttons.has("filter-all"))
		check("stock equipment hidden without changing custody",true,not stock.buttons.has("item-carried-item-"+mace.id.number) and inspect(mace).custody.container == storage.player)
		var sound: RefCounted = shell.controller.providers.creation_art
		stock.open_quantity(stock.selection)
		await shell.get_tree().process_frame
		check("review missing selection has readable feedback",true,stock.feedback.contains("Select a current item"))
		ui.options()
		await shell.get_tree().process_frame
		var clicks: int = sound.click_submissions
		stock.buttons["mode-equip"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
		await shell.get_tree().process_frame
		check("review actual equip control",true,inspect(dagger).state.equipped)
		check("equipped grid item disappears",false,stock.buttons.has("item-carried-item-"+dagger.id.number))
		stock.buttons["mode-equip"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["slot-right-hand"].pressed.emit()
		await shell.get_tree().process_frame
		check("review actual Equip unequip control",false,inspect(dagger).state.equipped)
		check("unequipped item returns to grid",true,stock.buttons.has("item-carried-item-"+dagger.id.number))
		check("review stock handlers submit click sounds",4,sound.click_submissions-clicks)
		var item_button: Button = stock.buttons["item-carried-item-"+dagger.id.number]
		check("review compact grid has two columns",2,item_button.get_parent().get_parent().columns)
		check("review compact cell dimensions",Vector2(25,19),item_button.size)
		var icons: Array = item_button.get_children().filter(func(child): return child is TextureRect)
		check("review actual item icon present",true,not icons.is_empty())
		check("review item icon fits cell",true,not icons.is_empty() and icons[0].position.x >= 0 and icons[0].position.y >= 0 and icons[0].get_rect().end.x <= 25 and icons[0].get_rect().end.y <= 19)
		stock.buttons["filter-misc"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["scroll-carried1"].pressed.emit()
		await shell.get_tree().process_frame
		check("review compact arrow scrolls",true,stock._scrollers.carried.scroll_vertical > 0)
		var last: Button
		for key: String in stock.buttons:
			if key.begins_with("item-carried-"): last = stock.buttons[key]
		last.grab_focus()
		for frame in 3: await shell.get_tree().process_frame
		check("review keyboard focus scrolls last item into view",true,stock._scrollers.carried.scroll_vertical > 19)
		var scrolled: int = stock._scrollers.carried.scroll_vertical
		var selected: Dictionary = stock.selection.duplicate(true)
		var before_mode: int = stock._generation
		stock.buttons["mode-info"].pressed.emit()
		await shell.get_tree().process_frame
		check("mode retains both panes, selection, scroll and focus",[before_mode,selected,scrolled,true],[stock._generation,stock.selection,stock._scrollers.carried.scroll_vertical,is_instance_valid(last) and last.has_focus()])
		if not is_instance_valid(last): return terminal(fixture)
		var unchanged := snapshot()
		var right := InputEventMouseButton.new(); right.button_index = MOUSE_BUTTON_RIGHT; right.pressed = true
		last.gui_input.emit(right)
		await shell.get_tree().process_frame
		check("review item quantity handler opens dialog","inventory-quantity",ui.windows.top().window)
		stock.buttons["mode-remove"].pressed.emit()
		check("covered mode control cannot change the quantity action",["info","split"],[stock.mode,stock.quantity_draft.quantity_action])
		stock.buttons.cancel.pressed.emit()
		await shell.get_tree().process_frame
		check("review quantity cancel restores inventory","inventory",ui.windows.top().window)
		check("review quantity cancel preserves owner state",unchanged,snapshot())
		stock.buttons["filter-equipment"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["mode-use"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
		await shell.get_tree().process_frame
		var refusal: Dictionary = item_owner.resolve_use(controlled,stock.selection)
		check("review unsupported item reaches ITEM","unsupported_use",refusal.get("kind"))
		check("review owner rejection uses readable popup",true,stock.feedback == refusal.get("reason") and stock.feedback.contains("no available use action") and stock.buttons.has("notice/dismiss"))
		check("review notice blocks underlying controls",true,stock.buttons["mode-equip"].disabled)
		stock.buttons["mode-equip"].pressed.emit()
		check("disabled mode does not bypass the refusal","use",stock.mode)
		await capture(shell,"inventory-review-message")
		ui.options()
		await shell.get_tree().process_frame
		check("review Back dismisses notice without closing inventory",true,stock.active() and stock.feedback.is_empty())
		check("review rejected Use preserves owner state",unchanged,snapshot())
		stock.buttons["mode-remove"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-"+stack.id.category+"-"+stack.id.number].grab_focus()
		await shell.get_tree().process_frame
		var quantity_click := InputEventMouseButton.new(); quantity_click.button_index = MOUSE_BUTTON_RIGHT; quantity_click.pressed = true
		stock.buttons["item-carried-"+stack.id.category+"-"+stack.id.number].gui_input.emit(quantity_click)
		await shell.get_tree().process_frame
		check("review transfer quantity exposes explicit fitting",true,stock.buttons.has("fitting"))
		controlled.remote_limit = 3 # Existing one plus two admitted units.
		stock.buttons.fitting.pressed.emit()
		await shell.get_tree().process_frame
		check("review fitting commits owner quantity",6,inspect(stack).quantity)
		check("review fitting reports moved and remainder",true,stock.feedback.contains("moved 2; remainder 6"))
		ui.options()
		await shell.get_tree().process_frame
		controlled.remote_limit = 0
		stock.buttons["filter-equipment"].pressed.emit()
		await shell.get_tree().process_frame
		check("review classic category handler","equipment",stock.category)
		stock.buttons["mode-equip"].pressed.emit()
		await shell.get_tree().process_frame
		stock.buttons["item-carried-item-"+dagger.id.number].grab_focus()
		await shell.get_tree().process_frame
		await capture(shell,"inventory-review")
		check("review action column readable",true,stock.buttons["mode-equip"].get_global_rect().size.x >= 60)
		observations.classic_exit = {"bottom":stock.buttons.exit.get_global_rect().end.y,"viewport":shell.get_viewport_rect().end.y,"source_size":str(stock.buttons.exit.size),"minimum":str(stock.buttons.exit.get_combined_minimum_size())}
		check("review exit fits viewport",true,stock.buttons.exit.get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		var window := shell.get_window()
		var original_size: Vector2i = window.size
		window.size = Vector2i(960,600)
		for frame in 3: await shell.get_tree().process_frame
		check("review resized classic frame fits",true,stock.buttons.exit.get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		await capture(shell,"inventory-review-resized")
		window.size = original_size
		for frame in 3: await shell.get_tree().process_frame
		await paperdoll_review(shell,stock,mace,shield,helm,inner,outer)
		await inventory_refinements(shell,stock,[leather,chain,plate],mace,shirt,helm,dagger,stack)
		await inventory_actions_review(shell,stock,dagger)
		await inventory_hands_review(shell,stock,dagger,mace)
		await inventory_hover_review(shell,stock,leather,stack)
		await inventory_quantity_review(shell,stock,stack)
		await inventory_condition_review(shell,stock)
		stock.close()
		await shell.get_tree().process_frame
	if fixture.get("condition_review",false) and not fixture.get("review_smoke",false): await inventory_condition_review(shell,ui.inventory_view,true)
	var result := terminal(fixture)
	result["review_smoke"] = fixture.get("review_smoke",false)
	result["human_pass"] = false
	result.downstream = "Disposable stock inventory review; controlled initialization/timing/removal only."
	return result

func review_item(profile: String, dye: String, style: String, armor_category := "plate") -> Dictionary:
	var definition: Dictionary = item_owner.definitions.query("item.construction","profiles",profile).record.value
	var r: Dictionary = request("player").merged({"profile":profile,"body":"female-elf","category":"neutral" if definition.type == "clothing" else (armor_category if definition.type == "armor" else "weapon"),"style":style,"dye":dye,"quantity":1})
	if r.category in ["plate","weapon"]: r.material = "steel"
	var made: Dictionary = item_owner.construct(controlled,r)
	if not made.ok: push_error("Review construction failed: "+str(made)); return {}
	item_owner.collections.execute(controlled,request("player").merged({"action":"insert","id":made.record.id,"quantity":1,"destination":storage.player,"mode":"no_stack"}))
	return item_owner.inspect(scope,made.record.id).record

func inventory_refinements(shell: Control, stock: RefCounted, armor: Array, mace: Dictionary, shirt: Dictionary, helm: Dictionary, dagger: Dictionary, arrows: Dictionary) -> void:
	var audio: RefCounted = shell.controller.providers.inventory_art
	var all_clips := true
	var hashes := {}
	for key in preload("res://scripts/data/equipment_sounds.gd").KEYS:
		var clip: Dictionary = audio.media.resolve("inventory.equip."+key,"audio")
		all_clips = all_clips and clip.ok and clip.get("resource",{}).get("stream") is AudioStreamWAV and clip.resource.stream.data.size() > 0
		if clip.ok: hashes[key] = preload("res://scripts/data/actor_input_formats.gd").sha256(clip.resource.stream.data)
	check("all thirteen equipment audio families decode",true,all_clips)
	var distinct := {}
	for key in ["leather","chain","plate","short-blade","mace"]: distinct[hashes.get(key,"")] = true
	check("stock equipment families use distinct samples",5,distinct.size())
	observations.equip_sound_hashes = hashes
	check("blade sound routing","short-blade",audio.equip_sound(inspect(dagger),"stock"))
	check("mace sound routing","mace",audio.equip_sound(inspect(mace),"stock"))
	check("clothing sound routing","clothing",audio.equip_sound(inspect(shirt),"stock"))
	check("helm keeps plate sound even for leather","plate",audio.equip_sound({"kind":"armor","profile":helm.profile,"category":"leather"},"stock"))
	check("shield keeps plate sound even for leather","plate",audio.equip_sound({"kind":"armor","profile":"dfu-item-109","category":"leather"},"stock"))
	var bad: Dictionary = item_owner.definitions.query("item.equipment","profiles","equip-sounds").record.value.duplicate(true)
	bad.clips.leather = "not-an-ordinal"
	check("invalid equipment audio selector rejects",true,not preload("res://scripts/data/equipment_sounds.gd").validate("equip-sounds",bad).is_empty())
	var original_view: Dictionary = stock._presentation.duplicate(true)
	var legacy: Dictionary = original_view.duplicate(true); legacy.erase("inventory"); legacy.provider = "stock.inventory-v1"
	legacy.actions.info = "Examine"
	check("legacy complete view definitions remain valid","",shell.controller.providers.item_equipment.validate_record("stock-view",legacy))
	stock._presentation = legacy
	check("legacy view replacement retains display defaults",{"hide_equipped":false,"show_all":true,"default_category":"all"},stock.inventory_options())
	stock.refresh()
	await shell.get_tree().process_frame
	var native_generation: int = stock._generation
	stock.buttons["mode-info"].pressed.emit()
	await shell.get_tree().process_frame
	check("customized view repaints the selected native label",true,not stock._classic and stock._generation > native_generation and stock.buttons["mode-info"].text == "> Examine")
	stock._presentation = original_view
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	check("returning to stock restores the classic controls",true,stock._classic and stock.mode == "equip")
	bad = original_view.duplicate(true); bad.provider = "stock.inventory-v1"; bad.inventory.default_category = "all"
	check("hidden All cannot be the default category",true,not shell.controller.providers.item_equipment.validate_record("stock-view",bad).is_empty())
	var unchanged := snapshot()
	for record in [inspect(dagger),inspect(armor[0]),inspect(shirt)]:
		var eligible: Dictionary = item_owner.collections.eligibility(controlled,request("player"),record.id)
		check("stock gear cannot stack "+record.kind,false,eligible.eligible)
		var input: Dictionary = request("player").merged({"profile":record.profile,"body":record.body,"category":record.category,"style":record.style,"dye":record.dye,"quantity":2})
		if record.category in ["plate","weapon"]: input.material = record.material
		check("stock multiple gear quantity rejects "+record.kind,false,item_owner.construct(controlled,input).ok)
	check("denied gear stacks preserve owner state",unchanged,snapshot())
	check("ordinary arrows remain stackable",true,item_owner.collections.eligibility(controlled,request("player"),arrows.id).eligible)
	var identical: Dictionary = item_owner.construct(controlled,request("player").merged({"profile":dagger.profile,"body":dagger.body,"category":dagger.category,"material":dagger.material,"style":dagger.style,"dye":dagger.dye,"quantity":1}))
	var inserted: Dictionary = item_owner.collections.execute(controlled,request("player").merged({"action":"insert","id":identical.record.id,"quantity":1,"destination":storage.player,"mode":"automatic"}))
	check("automatic insertion keeps identical weapons separate",true,inserted.ok and item_owner.inspect(scope,identical.record.id).ok and inspect(dagger).quantity == 1 and item_owner.inspect(scope,identical.record.id).record.quantity == 1)
	var before_mode: int = stock._generation
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	check("mode refreshes rows after an external ITEM insertion",true,stock._generation > before_mode and stock.buttons.has("item-carried-item-"+identical.record.id.number))
	var previous := {}
	for index in armor.size():
		var record: Dictionary = inspect(armor[index])
		var button_key: String = "item-carried-item-"+record.id.number
		stock.buttons[button_key].pressed.emit()
		await shell.get_tree().process_frame
		check("committed armor equip sound "+record.category,["leather","chain","plate"][index],audio.last_equip_sound)
		check("equipped armor hidden from grid "+record.category,false,stock.buttons.has(button_key))
		if not previous.is_empty(): check("displaced armor returns to grid "+record.category,true,stock.buttons.has("item-carried-item-"+previous.id.number))
		previous = record
	# The stock handler acknowledges delivery immediately. The same row is
	# stale even before repaint and cannot replay the transition or its audio.
	var target: Dictionary = stock._capture(inspect(armor[0]),stock.context)
	var count_before: int = audio.equip_submissions
	check("equipment sound original operation commits",true,stock.activate(target).ok)
	var committed := snapshot()
	check("equipment sound duplicate rejects released row","stale_item",stock.activate(target).get("kind"))
	check("duplicate retains committed equipment state",true,committed == snapshot())
	check("duplicate equipment outcome sounds once",count_before+1,audio.equip_submissions)
	stock.dismiss_feedback()
	await shell.get_tree().process_frame
	target = stock._capture(inspect(armor[0]),stock.context)
	count_before = audio.equip_submissions
	check("equipment no-op stays unchanged","unchanged",stock.activate(target).kind)
	check("equipment no-op is silent",count_before,audio.equip_submissions)
	await shell.get_tree().process_frame
	controlled.fail_prepare = true
	unchanged = snapshot()
	target = stock._capture(inspect(armor[1]),stock.context)
	check("equipment rejected transition stays rejected",false,stock.activate(target).ok)
	check("equipment rejection is silent",count_before,audio.equip_submissions)
	check("equipment rejection preserves bindings",unchanged,snapshot())
	controlled.fail_prepare = false
	await shell.get_tree().process_frame
	stock.dismiss_feedback()
	await shell.get_tree().process_frame
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	stock.buttons["slot-chest"].pressed.emit()
	await shell.get_tree().process_frame
	check("unequip does not play an equip sound",count_before,audio.equip_submissions)
	# Exercise actual engine input, retaining focus while changing only its ink.
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	var key := InputEventKey.new(); key.keycode = KEY_TAB; key.pressed = true
	Input.parse_input_event(key)
	await shell.get_tree().process_frame
	key = key.duplicate(); key.pressed = false; Input.parse_input_event(key)
	check("keyboard restores visible inventory focus",true,stock.navigation_focus and stock.buttons["mode-equip"].get_theme_stylebox("focus") is StyleBoxFlat)
	await capture(shell,"inventory-keyboard-focus")
	var pointer := InputEventMouseButton.new(); pointer.button_index = MOUSE_BUTTON_LEFT; pointer.pressed = true
	pointer.position = stock.buttons["mode-equip"].get_global_rect().get_center()
	Input.parse_input_event(pointer)
	await shell.get_tree().process_frame
	pointer = pointer.duplicate(); pointer.pressed = false; Input.parse_input_event(pointer)
	await shell.get_tree().process_frame
	check("mouse click removes focus border",true,not stock.navigation_focus and stock.buttons["mode-equip"].get_theme_stylebox("focus") is StyleBoxEmpty)
	check("mouse retains usable keyboard focus",true,shell.get_viewport().gui_get_focus_owner() != null)
	await capture(shell,"inventory-stock-refined")
	observations.audio_smoke_muted = true

func paperdoll_review(shell: Control, stock: RefCounted, mace: Dictionary, shield: Dictionary, helm: Dictionary, inner: Dictionary, outer: Dictionary) -> void:
	var art: RefCounted = shell.controller.providers.inventory_art
	check("paper doll uses actual CHAR identity","dark-elf",core.actors.appearance_projection(scope,"player").race)
	check("paper doll retired scope rejected",false,core.actors.appearance_projection("retired","player").ok)
	check("paper doll produced composed control",true,stock._pane_nodes.has("paperdoll"))
	if not stock._pane_nodes.has("paperdoll"):
		observations.paperdoll_failure = art.paperdoll(core,stock.context,stock._equipment)
		return
	var doll: Control = stock._pane_nodes.paperdoll
	var pose: Dictionary = doll.pose
	var baseline_pixels: PackedByteArray = pose.image.get_data()
	check("paper doll morphology comes from actor","female-elf",pose.morphology)
	check("paper doll native canvas",Vector2i(110,184),pose.image.get_size())
	var before := snapshot()
	var builds: int = art.doll_compositor.builds
	art.paperdoll(core,stock.context,stock._equipment)
	check("paper doll refresh reuses committed arrangement",builds,art.doll_compositor.builds)
	check("paper doll rendering is owner-pure",before,snapshot())
	stock.set_mode("info")
	await shell.get_tree().process_frame
	stock.buttons["slot-shirt"].grab_focus()
	var confirm := InputEventJoypadButton.new(); confirm.button_index = JOY_BUTTON_A; confirm.pressed = true
	check("paper doll controller confirms a real slot target",true,stock.shell.route_controls(confirm))
	confirm.pressed = false; stock.shell.route_controls(confirm)
	check("paper doll controller inspection preserves owners",before,snapshot())
	stock.dismiss_feedback()
	await shell.get_tree().process_frame
	var resources := []
	var policy: Dictionary = item_owner.definitions.query("char.career","policy","stock").record.value
	for race in policy.races:
		for gender in ["male","female"]:
			var appearance: Dictionary = policy.races[race].appearance[gender]
			var checked := true
			for source in [art.doll_source(appearance.body),art.doll_source(appearance.clothed),art.doll_source(appearance.heads,0),art.doll_source(appearance.background)]: checked = checked and source.ok
			resources.append(checked)
	check("paper doll all sixteen body mappings decode",true,resources.size() == 16 and resources.all(func(ok): return ok))
	var worker := preload("res://scripts/av/paperdoll_compositor.gd").new(art)
	worker._surface = Image.create(4,4,false,Image.FORMAT_RGBA8); worker._hits.resize(16); worker._hits.fill(-1); worker._origin = Vector2i(200,8)
	var blue := Image.create(2,2,false,Image.FORMAT_RGBA8); blue.fill(Color.BLUE)
	worker.blit({"image":blue,"offset":Vector2i(201,9)},0)
	var clear := Image.create(1,1,false,Image.FORMAT_RGBA8)
	worker.blit({"image":clear,"offset":Vector2i(202,10),"mask":PackedByteArray([1])},1)
	check("paper doll erasure clears underlying pixels",0.0,worker._surface.get_pixel(2,2).a)
	check("paper doll erasure clears hit ownership",-1,worker._hits[10])
	var red := Image.create(1,1,false,Image.FORMAT_RGBA8); red.fill(Color.RED)
	worker.blit({"image":red,"offset":Vector2i(201,9)},1)
	check("paper doll later visible layer owns hit",1,worker._hits[5])
	check("paper doll source origin aligns pixels",Color.RED,worker._surface.get_pixel(1,1))
	var translucent := Image.create(1,1,false,Image.FORMAT_RGBA8); translucent.fill(Color(1,0,0,0.5))
	worker.blit({"image":translucent,"offset":Vector2i(202,9)},2)
	var blended: Color = worker._surface.get_pixel(2,1)
	check("paper doll translucent replacements retain lower layers",true,absf(blended.r-0.5) < 0.01 and absf(blended.b-0.5) < 0.01 and blended.a == 1)
	worker.dispose()
	var schema := preload("res://scripts/data/item_paperdoll.gd")
	var bad: Dictionary = pose.policy.duplicate(true); bad.focus_regions.head = [109,0,10,10]
	check("paper doll invalid focus region rejects",true,not schema.validate("paperdoll-stock",bad).is_empty())
	bad = pose.policy.duplicate(true); bad["size"] = [-1,184]
	check("paper doll invalid canvas rejects",true,not schema.validate("paperdoll-stock",bad).is_empty())
	var identity: Dictionary = core.actors.appearance_projection(scope,"player")
	var incompatible := identity.duplicate(); incompatible.portrait = "unmapped-portrait"
	var resolver := preload("res://scripts/av/paperdoll_compositor.gd").new(art)
	check("paper doll never substitutes an unknown portrait",false,resolver.build(core,stock.context,stock._equipment,incompatible).ok)
	resolver.dispose()
	observations.short_shirt_source_offsets = []
	for record in [52,54]:
		var source: Dictionary = shell.controller.providers.classic.inventory_icon_source(237,record)
		observations.short_shirt_source_offsets.append({"record":record,"offset":[source.pixels.offset_x,source.pixels.offset_y]})
	check("paper doll real helmet equips",true,execute(helm).ok)
	stock.refresh()
	await shell.get_tree().process_frame
	check("paper doll displays committed physical head protection","9",stock._pane_nodes["protection-head"].text)
	check("protection labels never intercept equipment clicks",Control.MOUSE_FILTER_IGNORE,stock._pane_nodes["protection-head"].mouse_filter)
	doll = stock._pane_nodes.paperdoll; pose = doll.pose
	var helm_view := inspect(helm).duplicate(true); helm_view.visual.archive = 246
	var helmet_pixels: Dictionary = art.item_icon(helm_view)
	check("paper doll real helmet carries erasure mask",true,helmet_pixels.mask.count(1) > 0)
	var erased := false
	var offset: Vector2i = helmet_pixels.offset-Vector2i(200,8)
	for i in helmet_pixels.mask.size():
		if helmet_pixels.mask[i] == 0: continue
		var p := offset+Vector2i(i%helmet_pixels.image.get_width(),i/helmet_pixels.image.get_width())
		if p.x >= 0 and p.y >= 0 and p.x < 110 and p.y < 184 and art.doll_compositor._surface.get_pixelv(p).a == 0: erased = true
	check("paper doll real helmet erases underlying head pixels",true,erased)
	await capture(shell,"inventory-paperdoll-helmet")
	execute(inspect(helm),"unequip")
	check("paper doll first cloak equips",true,execute(inner,"equip","cloak-first").ok)
	check("paper doll second cloak equips",true,execute(outer,"equip","cloak-second").ok)
	stock.refresh()
	await shell.get_tree().process_frame
	pose = stock._pane_nodes.paperdoll.pose
	check("paper doll second cloak selects only its interior","cloak-second",pose.interior)
	check("paper doll both cloak exteriors remain layers",true,"cloak-first" in pose.draw_order and "cloak-second" in pose.draw_order)
	check("paper doll cloak exterior skips interior record",true,pose.entries.any(func(entry): return entry.id == inner.id and entry.record == 22) and pose.entries.any(func(entry): return entry.id == outer.id and entry.record == 31))
	await capture(shell,"inventory-paperdoll-cloaks")
	execute(inspect(outer),"unequip")
	stock.refresh()
	await shell.get_tree().process_frame
	check("paper doll remaining cloak recovers its interior","cloak-first",stock._pane_nodes.paperdoll.pose.interior)
	execute(inspect(inner),"unequip")
	stock.refresh()
	await shell.get_tree().process_frame
	check("paper doll removal rebuild restores unobscured artwork",baseline_pixels,stock._pane_nodes.paperdoll.pose.image.get_data())
	check("paper doll source removal restores actual head label","0",stock._pane_nodes["protection-head"].text)
	# Render and click an actual visible mace pixel through the stock GUI path.
	execute(inspect(mace),"equip","right-hand")
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	doll = stock._pane_nodes.paperdoll; pose = doll.pose
	var index := -1
	for i in pose.entries.size():
		if pose.entries[i].id == mace.id: index = i
	var pixel: int = pose.hits.find(index) if index >= 0 else -1
	check("paper doll visible item has hit pixels",true,pixel >= 0)
	if pixel >= 0:
		var old_callback: Callable = doll.item_activated.get_connections()[0].callable
		var point := Vector2(pixel%110,pixel/110)+Vector2(0.5,0.5)
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.pressed = true; event.position = doll.get_global_transform_with_canvas()*point
		Input.parse_input_event(event)
		await shell.get_tree().process_frame
		event = event.duplicate(); event.pressed = false; Input.parse_input_event(event)
		await shell.get_tree().process_frame
		check("paper doll pixel click removes whole committed item",false,inspect(mace).state.equipped)
		before = snapshot(); old_callback.call(index)
		check("paper doll stale pixel callback cannot replay",before,snapshot())
	# Leave a readable, deliberately controlled general-inventory outfit for review.
	execute(inspect(mace),"equip","right-hand")
	execute(inspect(shield),"equip","left-hand")
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	stock.buttons["mode-equip"].grab_focus()
	await shell.get_tree().process_frame
	observations.paperdoll = {"builds":art.doll_compositor.builds,"last_build_usec":stock._pane_nodes.paperdoll.pose.build_usec,"layers":stock._pane_nodes.paperdoll.pose.layers}
	await capture(shell,"inventory-paperdoll")
func owner_cases() -> void:
	check("missing transition participant rejects binding",false,item_owner.equipment.binding_valid(RefCounted.new(),{"contract":"equipment-transition-v1","actor":"player","layout":"stock","provider":"unavailable.v1"}))
	var decoded: Dictionary = preload("res://scripts/char/preset_career.gd").equipment_restrictions({"weapon_armor_shields":1153,"forbidden_materials":2})
	check("shared imported career restriction interpretation",["forbidden_weaponry/short_blade","forbidden_armor/chain","forbidden_shield/round","forbidden_material/steel"],decoded.restrictions)
	var first: Dictionary = grant().record
	var second: Dictionary = grant().record
	var r := command(first)
	var equipped: Dictionary = item_owner.equipment.execute(controlled,r)
	check("mod automatic order reaches owner","left-hand",equipped.items.values()[0].slot)
	var once: int = controlled.applications
	check("exact retry retains outcome",equipped,item_owner.equipment.execute(controlled,r))
	check("retry cannot repeat participant",once,controlled.applications)
	check("changed retry conflicts","request_conflict",item_owner.equipment.execute(controlled,r.merged({"slot":"right-hand"},true)).kind)
	check("construction cannot reuse equipment operation","request_conflict",item_owner.construct(controlled,request().merged({"request":r.request,"profile":"dfu-item-113","body":"male-human","category":"weapon","material":"steel","quantity":1,"style":"default"},true)).kind)
	check("second automatic paired slot","equip",execute(second).kind)
	check("two committed items",2,equipment().items.size())
	var before := snapshot()
	var blocked: Dictionary = grant("dfu-item-115").record
	before = snapshot()
	check("indirect hand displacement denied","displacement_denied",execute(blocked,"equip","",false).kind)
	check("denied plan preserves complete state",before,snapshot())
	check("explicit incompatible slot rejects","incompatible_slot",execute(blocked,"equip","head").kind)
	check("two handed complete displacement",true,execute(blocked).ok)
	check("two handed reserves both slots",["right-hand","left-hand"],equipment().items.values()[0].reserves)
	check("displaced possessions retained",true,item_owner.inspect(scope,first.id).ok and item_owner.inspect(scope,second.id).ok)
	check("valid same arrangement no op","unchanged",execute(inspect(blocked)).kind)
	check("whole two handed removal",true,execute(inspect(blocked),"unequip","left-hand").ok)
	check("all reservations released",0,equipment().items.size())
	var stack: Dictionary = grant("dfu-item-113","player",3).record
	check("equip separates exactly one unit",true,execute(stack).ok)
	check("split original remainder retained",2,inspect(stack).quantity)
	check("equipped singleton count",1,item_owner.inspect(scope,equipment().items.values()[0].id).record.quantity)
	var broken: Dictionary = grant("dfu-item-113","player",1,0).record
	before = snapshot()
	check("broken admission rejects","broken",execute(broken).kind)
	check("broken rejection preserves state",before,snapshot())
	var custom_item: Dictionary = grant("dfu-item-141","companion").record
	check("custom multi slot equipment",true,execute(custom_item,"equip","",true,"companion").ok)
	check("custom layout uses both reservations",["rune-first","rune-second"],equipment("companion").items.values()[0].reserves)
	check("committed projection hides removal provider",false,str(equipment("companion")).contains("controlled.curse"))
	var replacement: Dictionary = grant("dfu-item-141","companion").record
	check("multi slot displacement commits whole item",true,execute(replacement,"equip","",true,"companion").ok)
	check("displaced multi slot item retained unequipped",false,inspect(custom_item).state.equipped)
	check("multi slot replacement owns all reservations",replacement.id,equipment("companion").items.values()[0].id)
	custom_item = replacement
	check("actual companion career projection",["forbidden_weaponry/short_blade","forbidden_armor/chain"],core.actors.equipment_projection(scope,"companion").restrictions)
	check("actor inventory cannot cross authorize","unauthorized",item_owner.equipment.execute(controlled,command(custom_item,"unequip","",true,"companion").merged({"actor":"player"},true)).kind)
	controlled.veto = true
	before = snapshot()
	var vetoed := execute(inspect(custom_item),"unequip","rune-second",true,"companion")
	check("controlled removal veto","removal_resisted",vetoed.kind)
	check("removal veto keeps whole arrangement",before,snapshot())
	check("veto feedback hides exact metadata",false,str(vetoed).contains("Hidden provider metadata"))
	controlled.veto = false
	check("custom whole removal",true,execute(inspect(custom_item),"unequip","rune-second",true,"companion").ok)
	var companion_weapon: Dictionary = grant("dfu-item-113","companion").record
	before = snapshot()
	check("actual actor career rejects equip","career_restriction",execute(companion_weapon,"equip","",true,"companion").kind)
	check("career rejection preserves both actors",before,snapshot())
	check("forced removal explicitly requires recovery","required_equipment_recovery",item_owner.equipment.forced_removal_status(controlled,view_context("companion"),custom_item.id,"break").kind)
	var unsupported: Dictionary = grant("dfu-item-131","player",7).record
	before = snapshot()
	check("unsupported stack equipment rejects before split","missing_equipment_definition",execute(unsupported).kind)
	check("unsupported split preserves quantity identity",before,snapshot())
	var bronze_request := request().merged({"profile":"dfu-item-113","body":"male-human","category":"weapon","material":"bronze","style":"default","quantity":1})
	var bronze_item: Dictionary = item_owner.construct(controlled,bronze_request)
	check("custom material constructs through published profile",true,bronze_item.ok)
	check("custom material inserts",true,item_owner.collections.execute(controlled,request().merged({"action":"insert","id":bronze_item.record.id,"quantity":1,"destination":storage.player,"mode":"no_stack"})).ok)
	check("explicit custom material mapping reaches admission",true,execute(inspect(bronze_item.record)).ok)
	var incoming: Dictionary = grant().record
	controlled.fail_prepare = true
	before = snapshot()
	check("prepare provider failure rejects","provider_failure",execute(incoming).kind)
	check("prepare failure preserves state",before,snapshot())
	controlled.fail_prepare = false
	controlled.changed = true
	before = snapshot()
	check("changed provider input rejects","stale_admission",execute(incoming).kind)
	check("changed input preserves state",before,snapshot())
	controlled.changed = false
	controlled.reenter = func():
		sources.revision += 1
		var actor: Dictionary = core.actors.projection(scope,"player")
		return core.actors.reconcile(scope,{},"player",actor.record.revision,actor.record.content)
	before = snapshot()
	check("actor changes invalidate staged equipment","stale_admission",execute(incoming).kind)
	check("stale actor plan preserves ITEM",before,snapshot())
	controlled.reenter = func(): return execute(incoming)
	check("outer equipment succeeds",true,execute(incoming).ok)
	check("provider reentry rejects","busy",controlled.reentry_result.kind)
	var shield: Dictionary = grant("dfu-item-109").record
	controlled.fail_delivery = true
	r = command(shield)
	check("failed delivery retains commitment","recovery_required",item_owner.equipment.execute(controlled,r).kind)
	check("pending participant gates gameplay observation",false,core.gates.simulation())
	once = controlled.applications
	check("pending transition blocks next change","recovery_required",execute(inspect(incoming),"unequip").kind)
	controlled.fail_delivery = false
	check("retry recovers acknowledgment only",true,item_owner.equipment.execute(controlled,r).ok)
	check("recovery cannot repeat timing",once,controlled.applications)
	check("acknowledged transition releases its gate",true,core.gates.simulation())
	check("shield initially selects once",1,controlled.initial_shields)
	check("shield transition explicitly selects opposite hand","right",controlled.deliveries[item_owner.operation_key(controlled,r)].initial_hand_selection)
	check("shield no op adds no selection","unchanged",execute(inspect(shield)).kind)
	check("shield selection remains once",1,controlled.initial_shields)
	check("equipment capture explicitly gated","unsupported_equipment_restore",item_owner.persistence.capture(controlled,scope).kind)
	var transfer := request().merged({"action":"transfer","id":shield.id,"quantity":1,"destination":storage.remote,"mode":"automatic"})
	check("collection cannot bypass equipment owner","required_equipment_transition",item_owner.collections.execute(controlled,transfer).kind)
	nonmetal_owner_cases()
	remote_equipment_cases()
	var doll_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/paperdoll.json")).entries[0].value
	var old_policy := doll_policy.duplicate(true); old_policy.erase("hand_order")
	check("legacy paper doll retains source hand order",true,preload("res://scripts/data/item_paperdoll.gd").validate("paperdoll-stock",old_policy).is_empty())
	var bad_order := doll_policy.duplicate(true); bad_order.hand_order = ["left-hand","left-hand"]
	check("duplicate paper doll hand order rejects",true,not preload("res://scripts/data/item_paperdoll.gd").validate("paperdoll-stock",bad_order).is_empty())
	bad_order.hand_order = ["left-hand","right-hand","extra-hand"]
	check("extra paper doll hand layer rejects",true,not preload("res://scripts/data/item_paperdoll.gd").validate("paperdoll-stock",bad_order).is_empty())

func remote_command(record: Dictionary) -> Dictionary:
	return command(record).merged({"source":{"context":"remote","inventory":storage.remote}},true)
func remote_equipment_cases() -> void:
	var remote: Dictionary = grant("dfu-item-113","remote",2).record
	var r := remote_command(remote)
	var before := snapshot()
	controlled.capacity_bonus = -int(core.actors.capacity_projection(scope,"player").kg)
	controlled.revision += 1
	check("remote equip rejects actual carry capacity","admission_rejected",item_owner.equipment.execute(controlled,r).kind)
	check("remote capacity rejection preserves both owners",before,snapshot())
	controlled.capacity_bonus = 100000
	controlled.revision += 1
	controlled.fail_prepare = true
	check("remote equip preparation rejects before pickup",false,item_owner.equipment.execute(controlled,r).ok)
	check("remote preparation rejection preserves custody",before,snapshot())
	controlled.fail_prepare = false
	var wrong := r.duplicate(true); wrong.source.context = "player"
	check("remote equip mismatched context rejects","unauthorized",item_owner.equipment.execute(controlled,wrong).kind)
	var admitted: Dictionary = item_owner.equipment.execute(controlled,r)
	check("remote equip commits one atomic operation",true,admitted.ok)
	check("remote stack remainder stays remote",[1,storage.remote],[inspect(remote).quantity,inspect(remote).custody.container])
	var incoming: Dictionary = controlled.deliveries[item_owner.operation_key(controlled,r)].incoming
	check("remote equipped singleton belongs to carried collection",[1,true,storage.player],[inspect(incoming).quantity,inspect(incoming).state.equipped,inspect(incoming).custody.container])
	before = snapshot()
	check("remote equip exact retry retains result",admitted,item_owner.equipment.execute(controlled,r))
	check("remote equip retry preserves committed owners",before,snapshot())
	check("remote remainder returns through normal transfer",true,item_owner.collections.execute(controlled,request("remote").merged({"action":"transfer","id":remote.id,"quantity":1,"destination":storage.player,"mode":"no_stack"})).ok)

func nonmetal_armor(category: String, actor := "player") -> Dictionary:
	var made: Dictionary = item_owner.construct(controlled,request(actor).merged({"profile":"dfu-item-102","body":"male-human","category":category,"quantity":1,"style":"default"}))
	if not made.ok: push_error("Nonmetal fixture construction failed: "+str(made)); return {}
	item_owner.collections.execute(controlled,request(actor).merged({"action":"insert","id":made.record.id,"quantity":1,"destination":storage[actor],"mode":"no_stack"}))
	return item_owner.inspect(scope,made.record.id).record

func nonmetal_owner_cases() -> void:
	var leather := nonmetal_armor("leather")
	var chain := nonmetal_armor("chain")
	check("nonmetal armor preserves no-metal construction",["",""],[leather.material,chain.material])
	check("real leather armor admission succeeds",true,execute(leather).ok)
	check("real chain armor admission succeeds",true,execute(chain).ok)
	var restricted := nonmetal_armor("chain","companion")
	var before := snapshot()
	check("nonmetal armor retains actual career restrictions","career_restriction",execute(restricted,"equip","",true,"companion").kind)
	check("nonmetal career rejection preserves owners",before,snapshot())
	var definitions: RefCounted = item_owner.definitions
	var broken: Dictionary = definitions.query("item.equipment","profiles","stock-dfu-item-102").record.value.duplicate(true)
	broken.materials.erase("none")
	var resources := {"item.equipment:profiles":{"records":{"stock":{"value":definitions.query("item.equipment","profiles","stock").record.value},"stock-dfu-item-102":{"value":broken}}},"item.construction:profiles":{"records":{"policy":{"value":definitions.query("item.construction","profiles","policy").record.value},"dfu-item-102":{"value":definitions.query("item.construction","profiles","dfu-item-102").record.value}}},"char.career:policy":{"records":{"stock":{"value":definitions.query("char.career","policy","stock").record.value}}}}
	check("nonmetal mapping omission rejects before publication",true,EquipmentData.new().validate_references(resources).any(func(issue): return str(issue.reason).contains("requires explicit none")))
func protection_power_cases() -> void:
	var armor: Dictionary = grant("dfu-item-102","companion").record
	var shirt: Dictionary = grant("dfu-item-141","companion").record
	var magic: RefCounted = controlled.powers
	check("power armor equips through actual coordinator",true,execute(armor,"equip","",true,"companion").ok)
	check("second power source equips through coordinator",true,execute(shirt,"equip","",true,"companion").ok)
	var projection: Dictionary = core.actors.protection.projection(scope,"companion")
	var armor_key: String = item_owner.collections._key(armor.id)
	var shirt_key: String = item_owner.collections._key(shirt.id)
	check("modded overlap uses published lowest policy",55,projection.values.chest)
	var stock_policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/protection.json")).entries[0].value
	check("stock signed sum composes independent sources",50,preload("res://scripts/data/equipment_protection.gd").compose(projection.sources,stock_policy).chest)
	check("multi slot contribution has one source",2,projection.sources.size())
	var unbound_item: Dictionary = grant("dfu-item-109","companion").record
	var before_unbound := snapshot()
	check("unbound required power participant rejects","required_participant",execute(unbound_item,"equip","",true,"companion").kind)
	check("missing power participant preserves complete ITEM",before_unbound,snapshot())
	var once: int = magic.activations
	check("ordinary power is independent of attack readiness",true,magic.sources.companion[armor_key].ward.eligible)
	check("explicit ready power waits for its provider",false,magic.sources.companion[armor_key].glow.eligible)
	var retained: Dictionary = magic.capture()
	check("scoped dispel accepts actual power",true,magic.suppress("companion",armor_key,"ward").ok)
	magic.sources.companion[armor_key].ward.charges = 2
	magic.sources.companion[armor_key].ward.cooldown = 123
	var preserved: Dictionary = magic.sources.companion[armor_key].ward.duplicate(true)
	var refresh: Dictionary = request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision})
	check("source refresh uses checked reconciliation",true,item_owner.equipment.reconcile(controlled,refresh).ok)
	check("refresh does not activate powers",once,magic.activations)
	check("refresh preserves suppression resources expiry",preserved,magic.sources.companion[armor_key].ward)
	check("dispel leaves unrelated power active",false,magic.sources.companion[armor_key].glow.suppressed)
	check("dispel leaves ordinary armor intact",55,core.actors.protection.projection(scope,"companion").values.chest)
	check("refresh retry retains outcome",true,item_owner.equipment.reconcile(controlled,refresh).ok)
	check("refresh retry cannot activate",once,magic.activations)
	retained = magic.capture()
	check("controlled provider reconstructs retained state",true,magic.reconstruct(retained).ok)
	check("controlled reconstruction retains full facts",retained,magic.capture())
	var invalid: Dictionary = retained.duplicate(true)
	invalid.sources.companion[armor_key].ward.charges = -1
	check("malformed resource reconstruction rejects",false,magic.reconstruct(invalid).ok)
	check("rejected reconstruction leaves full facts",retained,magic.capture())
	var owner_retained: Dictionary = item_owner.equipment.retention(controlled,view_context("companion"))
	check("ITEM captures source and owner retention",true,owner_retained.ok)
	var reconstruct: Dictionary = request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision,"retained":owner_retained.snapshot})
	check("owner reconstruction uses actual coordinator",true,item_owner.equipment.reconcile(controlled,reconstruct).ok)
	check("coordinated reconstruction preserves suppressed resources",preserved,magic.sources.companion[armor_key].ward)
	check("coordinated reconstruction never reactivates",once,magic.activations)
	check("coordinated reconstruction retry is retained",true,item_owner.equipment.reconcile(controlled,reconstruct).ok)
	controlled.changed_material = "iron"
	var property_request := request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision,"source_change":{"id":armor.id,"revision":inspect(armor).revision,"provider":"controlled.properties-v1"}})
	var property_before := inspect(armor).duplicate(true)
	check("material maximum decrease clamps current condition",true,item_owner.equipment.reconcile(controlled,property_request).ok and inspect(armor).condition == mini(property_before.condition,inspect(armor).maximum_condition))
	check("material conversion preserves identity custody and resources",[property_before.id,property_before.custody,property_before.state],[inspect(armor).id,inspect(armor).custody,inspect(armor).state])
	controlled.changed_material = "elven"
	property_request = request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision,"source_change":{"id":armor.id,"revision":inspect(armor).revision,"provider":"controlled.properties-v1"}})
	check("authorized material change commits through ITEM",true,item_owner.equipment.reconcile(controlled,property_request).ok)
	check("material refresh uses published dependency",45,core.actors.protection.projection(scope,"companion").values.chest)
	check("material refresh preserves suppressed resources",preserved,magic.sources.companion[armor_key].ward)
	check("material refresh does not activate",once,magic.activations)
	check("material refresh retains item identity",armor.id,inspect(armor).id)
	check("material refresh exact retry is retained",true,item_owner.equipment.reconcile(controlled,property_request).ok)
	var stale_properties: Dictionary = request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision,"source_change":{"id":armor.id,"revision":1,"provider":"controlled.properties-v1"}})
	check("stale material input rejects","stale_item",item_owner.equipment.reconcile(controlled,stale_properties).kind)
	stale_properties.source_change.revision = inspect(armor).revision
	stale_properties.source_change.provider = "missing.provider"
	check("missing material authority rejects","required_property_provider",item_owner.equipment.reconcile(controlled,stale_properties).kind)
	controlled.changed_material = "steel"
	property_request = request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision,"source_change":{"id":armor.id,"revision":inspect(armor).revision,"provider":"controlled.properties-v1"}})
	check("second material refresh has no equip cycle",true,item_owner.equipment.reconcile(controlled,property_request).ok)
	controlled.changed_material = ""
	var cold_snapshot: Dictionary = item_owner.equipment.retention(controlled,view_context("companion")).snapshot
	var cold_hold: int = core.gates.acquire("controlled-reconstruction",scope,["simulation","input"])
	controlled.powers = preload("res://tests/controlled_equipment_powers.gd").new()
	controlled.powers.scope = scope
	magic = controlled.powers
	var cold_char := preload("res://scripts/char/equipment_protection.gd").new(core.actors)
	cold_char._actors = core.actors.protection._actors.duplicate(true)
	cold_char._actors.erase("companion")
	core.actors.protection = cold_char
	var cold_request := request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision,"retained":cold_snapshot})
	check("cold contribution reconstruction uses real interfaces",true,item_owner.equipment.reconcile(controlled,cold_request).ok)
	check("cold reconstruction retains suppression resources expiry",preserved,magic.sources.companion[armor_key].ward)
	check("cold reconstruction retains activation receipt count",once,magic.activations)
	check("cold CHAR reconstruction derives physical sources",55,core.actors.protection.projection(scope,"companion").values.chest)
	core.gates.release(cold_hold,"controlled-reconstruction")
	retained = magic.capture()
	magic.reject = true
	var before := snapshot()
	check("power admission rejection preserves arrangement","admission_rejected",execute(inspect(shirt),"unequip","",true,"companion").kind)
	check("power admission rejection preserves all ITEM facts",before,snapshot())
	check("power admission rejection preserves MAGIC facts",retained,magic.capture())
	magic.reject = false
	magic.lose_ack = true
	var remove := command(inspect(shirt),"unequip","",true,"companion")
	check("lost power acknowledgment retains partial commitment","recovery_required",item_owner.equipment.execute(controlled,remove).kind)
	check("pending protection projection gates consumers","recovery_required",core.actors.protection.projection(scope,"companion").kind)
	var pending: Dictionary = item_owner.equipment.retention(controlled,view_context("companion")).snapshot
	check("pending retention includes unfinished power phase",false,pending.pending.powers_delivered)
	check("pending retention includes committed bindings",equipment("companion").items,pending.items)
	check("source removal preserves other source",true,magic.sources.companion.has(armor_key))
	check("source removal removes only departing power",false,magic.sources.companion.has(shirt_key))
	var removals: int = magic.removals
	magic.lose_ack = false
	check("lost power acknowledgment recovers unfinished phases",true,item_owner.equipment.execute(controlled,remove).ok)
	check("lost acknowledgment recovery does not remove twice",removals,magic.removals)
	check("remaining physical source survives removal",55,core.actors.protection.projection(scope,"companion").values.chest)
	var reject_pending := request("companion").merged(view_context("companion"),true).merged({"equipment_revision":equipment("companion").revision,"retained":pending})
	check("native pending reconstruction stays gated","unsupported_equipment_restore",item_owner.equipment.reconcile(controlled,reject_pending).kind)
	check("surviving suppressed power remains suppressed",preserved,magic.sources.companion[armor_key].ward)
	check("independent released effect survives source cleanup",true,magic.released.has("independent-test-effect"))
	check("genuine source unequip succeeds",true,execute(inspect(armor),"unequip","",true,"companion").ok)
	check("genuine source reequip succeeds",true,execute(inspect(armor),"equip","",true,"companion").ok)
	check("genuine cycle reactivates suppressed power",false,magic.sources.companion[armor_key].ward.suppressed)
	check("genuine cycle cannot refill source charges",2,magic.sources.companion[armor_key].ward.charges)
	var pure: Dictionary = core.actors.protection.projection(scope,"companion")
	check("repeated protection queries never accumulate",pure,core.actors.protection.projection(scope,"companion"))
	var policy: Dictionary = pure.policy.duplicate(true)
	policy.composition = "lowest"
	check("mod composition replacement uses declared arithmetic",55,preload("res://scripts/data/equipment_protection.gd").compose(pure.sources,policy).chest)
	check("mod composition profile passes actual DATA validator","",EquipmentData.new().validate_record("protection-policy",policy))
	policy.composition = "unapproved"
	check("unknown composition profile rejects DATA",true,not EquipmentData.new().validate_record("protection-policy",policy).is_empty())
	var missing_profile: Dictionary = item_owner.definitions.query("item.equipment","profiles","stock-dfu-item-102").record.value.duplicate(true)
	missing_profile.erase("protection")
	check("missing protection declaration rejects DATA",true,not EquipmentData.new().validate_record("stock-dfu-item-102",missing_profile).is_empty())
	policy.composition = "lowest"
	check("unqualified CHAR protection mutation rejects","unauthorized",core.actors.protection.commit(scope,"companion",0,{},policy).kind)
	var actual_protection: RefCounted = core.actors.protection
	var controlled_protection := ProtectionParticipant.new(core.actors)
	controlled_protection._actors = actual_protection._actors.duplicate(true)
	core.actors.protection = controlled_protection
	controlled_protection.fail_before = true
	var failure_request := command(inspect(armor),"unequip","",true,"companion")
	check("CHAR failure retains actual binding commitment","recovery_required",item_owner.equipment.execute(controlled,failure_request).kind)
	var activation_count: int = magic.activations
	var removal_count: int = magic.removals
	check("CHAR failure retains completed MAGIC phase",true,item_owner.equipment.retention(controlled,view_context("companion")).snapshot.pending.powers_delivered)
	controlled_protection.fail_before = false
	controlled_protection.lose_ack = true
	check("CHAR lost acknowledgment remains recovery","recovery_required",item_owner.equipment.execute(controlled,failure_request).kind)
	controlled_protection.lose_ack = false
	check("CHAR retry completes unfinished acknowledgment",true,item_owner.equipment.execute(controlled,failure_request).ok)
	check("CHAR recovery never repeats MAGIC work",[activation_count,removal_count],[magic.activations,magic.removals])
	check("CHAR recovery rebuilds protection without accumulation",100,core.actors.protection.projection(scope,"companion").values.chest)
	actual_protection._actors = controlled_protection._actors.duplicate(true)
	core.actors.protection = actual_protection
	magic.fail_before = true
	var before_activation: int = magic.activations
	var power_failure := command(inspect(shirt),"equip","",true,"companion")
	check("power precommit failure retains binding commitment","recovery_required",item_owner.equipment.execute(controlled,power_failure).kind)
	check("power precommit failure cannot activate",before_activation,magic.activations)
	magic.fail_before = false
	check("power precommit failure recovers outstanding work",true,item_owner.equipment.execute(controlled,power_failure).ok)
	check("power recovery activates eligible source once",before_activation+1,magic.activations)
	check("power recovery projection is coherent",95,core.actors.protection.projection(scope,"companion").values.chest)
	var protection_owner: RefCounted = core.actors.protection
	core.actors.protection = null
	var before_missing := snapshot()
	check("missing CHAR participant rejects before commitment","required_participant",execute(inspect(armor),"equip","",true,"companion").kind)
	check("missing CHAR participant preserves complete ITEM",before_missing,snapshot())
	core.actors.protection = protection_owner

func performance_cases() -> void:
	var made := true
	var started := Time.get_ticks_usec()
	for index in 250: made = grant("dfu-item-141").ok and made
	observations.inventory_250_grants_usec = Time.get_ticks_usec()-started
	check("realistic carried inventory prepared",true,made)
	var before := snapshot()
	started = Time.get_ticks_usec()
	var queried := true
	for index in 1000: queried = equipment().ok and queried
	observations.equipment_1000_queries_usec = Time.get_ticks_usec()-started
	observations.equipment_cached_records = item_owner.equipment._profiles.size()
	check("bounded equipment point queries succeed",true,queried)
	check("point queries preserve authoritative state",before,snapshot())
func unsupported_use(shell: Control, stock: RefCounted, target: Dictionary) -> void:
	var before := snapshot()
	check("Use binds the admitted player","player",core.player_actor)
	check("Use rejects a mismatched player","stale_session",stock.shell.use_inventory_item(controlled,target.merged({"actor":"companion"},true)).get("kind"))
	var result: Dictionary = stock.activate(target)
	check("unsupported use reports missing action","unsupported_use",result.get("kind"))
	await shell.get_tree().process_frame
	var dismiss: Button = stock.buttons.get("notice/dismiss")
	check("unsupported use explains refusal",true,stock.feedback == result.get("reason") and stock.feedback.contains("no available use action") and is_instance_valid(dismiss))
	if not is_instance_valid(dismiss): return
	stock.buttons["mode-equip"].pressed.emit()
	check("unsupported use blocks underlying controls",true,stock.mode == "use" and stock.buttons["mode-equip"].disabled)
	if DisplayServer.get_name() == "headless":
		dismiss.pressed.emit()
	else:
		for frame in 2: await shell.get_tree().process_frame
		for down in [true,false]:
			var click := InputEventMouseButton.new()
			click.position = dismiss.get_global_rect().get_center()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			shell.get_viewport().push_input(click,true)
	await shell.get_tree().process_frame
	check("unsupported use dismissal restores controls",true,stock.active() and stock.feedback.is_empty() and stock.notice != result.get("reason") and not stock.buttons["mode-equip"].disabled)
	check("unsupported use preserves custody and state",true,before == snapshot())

func ui_cases(shell: Control, use_row := {}) -> void:
	var ui: RefCounted = shell.session_shell
	var binding := view_context().merged({"remote":{"context":"remote","inventory":storage.remote}})
	check("stock inventory binds actual owner",true,ui.bind_inventory(controlled,binding).ok)
	check("published replacement factory reaches stock handlers",1,view_factory.calls)
	if ui.inventory_view == null: return
	if not await InventoryInput.prepare(self,shell): return
	observations.inventory_accepted = InventoryInput.direct_press(ui)
	check("stock inventory opens normal input window",true,ui.inventory_view.active())
	if not ui.inventory_view.active():
		observations.failed_open = {"input":InventoryInput.snapshot(shell),"reason":ui.message}
		return
	if shell.fixture.get("check_focus",false): await InventoryInput.check_open_menu(self,shell)
	check("stock inventory owns pause",false,core.gates.simulation())
	check("stock inventory owns input",false,core.gates.gameplay_input())
	await shell.get_tree().process_frame
	ui.render()
	await shell.get_tree().process_frame
	var stock: RefCounted = ui.inventory_view
	check("stock modes are real controls",true,stock.buttons.has("mode-equip") and stock.buttons.has("mode-transfer") and stock.buttons.has("quantity"))
	if not stock.buttons.has("quantity"): return
	check("published inventory options retain mod overrides",["all",true,false],[stock.category,stock.buttons.has("filter-all"),stock._presentation.inventory.hide_equipped])
	check("published UI edit reaches stock control","Move Quantity",stock.buttons.quantity.text.replace("\n"," "))
	check("open inventory rejects context rebinding","inventory_context_busy",ui.bind_inventory(controlled,binding).kind)
	if not use_row.is_empty():
		stock.mode = "use"
		ui.render()
		await unsupported_use(shell,stock,stock._capture(inspect(use_row),binding))
		return
	var accessory_before := snapshot()
	var sound: RefCounted = shell.controller.providers.creation_art
	var accessory_clicks: int = sound.click_submissions
	for action in ["info","equip","remove","use"]:
		stock.mode = action
		stock.buttons["slot-ring-first"].pressed.emit()
	check("native empty accessory preserves owners and feedback",true,accessory_before == snapshot() and stock.feedback.is_empty())
	check("native empty accessory submits only click sounds",4,sound.click_submissions-accessory_clicks)
	var row: Dictionary = grant().record
	var target: Dictionary = stock._capture(row,binding)
	var before := snapshot()
	stock.select(target)
	check("selection is pure",before,snapshot())
	stock.mode = "equip"
	check("stock equip handler reaches ITEM",true,stock.activate(target).ok)
	# A retained stale target cannot act on the replacement arrangement.
	ui.render()
	check("modded inventory can show equipped grid items",true,stock.buttons.has("item-carried-"+row.id.category+"-"+row.id.number))
	check("stale stock row rejects","stale_ui",stock.activate(target).kind)
	stock.mode = "transfer"
	row = grant("dfu-item-113","player",4).record
	target = stock._capture(row,binding)
	check("separate quantity prompt opens","applied",stock.open_quantity(target).kind)
	before = snapshot()
	stock.cancel_quantity()
	check("quantity cancellation preserves state",before,snapshot())
	ui.render()
	target = stock._capture(inspect(row),binding)
	controlled.remote_limit = 2
	before = snapshot()
	check("whole stock transfer rejects atomically","admission_rejected",stock.activate(target).kind)
	check("whole failure leaves custody and quantities",before,snapshot())
	check("whole failure opens no automatic picker",true,stock.quantity_draft.is_empty())
	check("explicit rejected quantity prompt opens","applied",stock.open_quantity(target).kind)
	var old_prompt: String = stock.quantity_draft.prompt
	before = snapshot()
	check("exact quantity rejects atomically","admission_rejected",stock.submit_quantity(4,false,old_prompt).kind)
	check("rejected quantity keeps original draft",target.id,stock.quantity_draft.id)
	check("rejected quantity changes no ITEM state",before,snapshot())
	check("old quantity response cannot resolve replacement","stale_prompt",stock.submit_quantity(1,false,old_prompt).kind)
	stock.cancel_quantity()
	controlled.remote_limit = 0
	check("ordinary transfer succeeds whole",true,stock.activate(target).ok)
	check("ordinary transfer moved full stack",storage.remote,inspect(row).custody.container)
	row = grant("dfu-item-113","player",4).record
	ui.render()
	stock.mode = "transfer"
	target = stock._capture(row,binding)
	controlled.remote_limit = 6
	check("explicit fitting quantity prompt opens","applied",stock.open_quantity(target).kind)
	var fitted: Dictionary = stock.submit_quantity(4,true)
	check("explicit fitting moves only admitted quantity",2,fitted.fitting.quantity)
	check("explicit fitting retains original remainder",2,inspect(row).quantity)
	controlled.remote_limit = 0
	ui.render()
	target = stock._capture(inspect(row),binding)
	check("exact success prompt opens","applied",stock.open_quantity(target).kind)
	stock.mode = "info" # A covered draft retains its original action.
	check("exact quantity succeeds atomically","transfer",stock.submit_quantity(1).kind)
	check("exact quantity preserves remainder",1,inspect(row).quantity)
	stock.mode = "info"
	var local_stack: Dictionary = grant("dfu-item-113","player",3).record
	ui.render()
	target = stock._capture(local_stack,binding)
	check("local split quantity opens explicitly","applied",stock.open_quantity(target).kind)
	check("stock local split uses collection owner",true,stock.submit_quantity(1).ok)
	check("local split retains original remainder",2,inspect(local_stack).quantity)
	stock.mode = "use"
	ui.render()
	target = stock._capture(inspect(row),binding)
	await unsupported_use(shell,stock,target)
	if DisplayServer.get_name() != "headless":
		ui.render()
		await shell.get_tree().process_frame
		stock.buttons["mode-transfer"].pressed.emit()
		await shell.get_tree().process_frame
		stock.select(stock._capture(inspect(row),binding))
		stock.buttons.quantity.grab_focus()
		stock.buttons.quantity.pressed.emit()
		await shell.get_tree().process_frame
		ui.options()
		await shell.get_tree().process_frame
		check("rendered quantity returns parent focus",true,stock.buttons.quantity.has_focus())
		stock.buttons["mode-info"].grab_focus()
		var joy := InputEventJoypadButton.new()
		joy.button_index = JOY_BUTTON_A
		joy.pressed = true
		check("rendered controller confirms stock mode",true,ui.route_controls(joy))
		check("rendered controller uses stock handler","info",stock.mode)
		joy.pressed = false
		ui.route_controls(joy)
		await capture(shell,"stock-inventory")
		check("rendered stock controls visible",true,stock.buttons["mode-equip"].is_visible_in_tree())
		before = snapshot()
		stock.mode = "info"
		target = stock._capture(inspect(row),binding)
		check("native Info handler opens inspection","inspected",stock.activate(target).kind)
		await shell.get_tree().process_frame
		check("native Info displays shared parchment",true,stock.buttons.has("notice/dismiss") and stock.buttons["mode-equip"].disabled)
		check("native Info preserves authoritative state",before,snapshot())
		await capture(shell,"inventory-native-info")
		stock.buttons["notice/dismiss"].pressed.emit()
		await shell.get_tree().process_frame
		check("native Info dismiss restores controls",true,stock.active() and stock.feedback.is_empty() and not stock.buttons["mode-equip"].disabled)
		check("rendered native focus present",true,shell.get_viewport().gui_get_focus_owner() != null)
		check("rendered action column readable",true,stock.buttons["mode-equip"].size.x >= 120)
		check("rendered exit fits viewport",true,stock.buttons.exit.get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		check("rendered inventory panes scroll",true,stock._scrollers.carried.get_v_scroll_bar().max_value > stock._scrollers.carried.size.y)
		var window := shell.get_window()
		var original_size: Vector2i = window.size
		window.size = Vector2i(960,600)
		for frame in 3: await shell.get_tree().process_frame
		check("rendered resized page fits viewport",true,stock._pane_nodes.actions.get_parent().get_parent().get_global_rect().end.y <= shell.get_viewport_rect().end.y)
		check("rendered resized action column readable",true,stock.buttons["mode-equip"].size.x >= 120)
		await capture(shell,"stock-inventory-resized")
		window.size = original_size
		for frame in 3: await shell.get_tree().process_frame
	await inventory_condition_review(shell,stock)
	stock.close()
	check("inventory close restores window",true,ui.windows.top().is_empty())
	view_factory.fail_create = true
	before = snapshot()
	check("failed replacement factory preserves previous view","inventory_view_failure",ui.bind_inventory(controlled,binding).kind)
	check("failed replacement keeps owner state",before,snapshot())
	check("failed replacement keeps prior binding",true,stock == ui.inventory_view)
	view_factory.fail_create = false
	ui.windows.no_ui_pause = true
	ui.open_inventory()
	check("live UI retains input gate",false,core.gates.gameplay_input())
	check("live UI suppresses ordinary pause",true,core.gates.simulation())
	stock.close()
	ui.windows.no_ui_pause = false

func inventory_actions_review(shell: Control, stock: RefCounted, dagger: Dictionary) -> void:
	stock.set_mode("remove")
	await shell.get_tree().process_frame
	var before := snapshot()
	stock.buttons["slot-right-hand"].pressed.emit()
	await shell.get_tree().process_frame
	check("Remove ignores paper doll equipment",before,snapshot())
	check("classic button hover has no highlight",0.0,stock.buttons["mode-remove"].get_theme_stylebox("hover").bg_color.a)
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
	await shell.get_tree().process_frame
	var slot: String = ""
	for entry: Dictionary in stock._equipment.items.values():
		if entry.id == dagger.id: slot = entry.slot
	stock.buttons["slot-"+slot].pressed.emit()
	await shell.get_tree().process_frame
	check("Equip paper doll click returns worn item",false,inspect(dagger).state.equipped)
	stock.buttons["mode-remove"].pressed.emit()
	await shell.get_tree().process_frame
	stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
	await shell.get_tree().process_frame
	check("Remove sends carried item to remote",storage.remote,inspect(dagger).custody.container)
	stock.buttons["mode-equip"].pressed.emit()
	await shell.get_tree().process_frame
	controlled.capacity_bonus = -int(core.actors.capacity_projection(scope,"player").kg)
	controlled.revision += 1
	before = snapshot()
	stock.buttons["item-remote-item-"+dagger.id.number].pressed.emit()
	await shell.get_tree().process_frame
	check("remote Equip UI obeys carry capacity",before,snapshot())
	check("remote Equip rejection shows parchment",true,stock.buttons.has("notice/dismiss"))
	stock.dismiss_feedback()
	await shell.get_tree().process_frame
	controlled.capacity_bonus = 100000; controlled.revision += 1
	stock.buttons["item-remote-item-"+dagger.id.number].pressed.emit()
	await shell.get_tree().process_frame
	check("remote Equip UI transfers and equips",[storage.player,true],[inspect(dagger).custody.container,inspect(dagger).state.equipped])
	check("remote Equip removes remote grid entry",false,stock.buttons.has("item-remote-item-"+dagger.id.number))
	stock.set_mode("info")
	await shell.get_tree().process_frame
	before = snapshot()
	for entry: Dictionary in stock._equipment.items.values():
		if entry.id == dagger.id: slot = entry.slot
	stock.buttons["slot-"+slot].pressed.emit()
	await shell.get_tree().process_frame
	check("Info displays item parchment popup",true,stock.buttons.has("notice/dismiss") and stock.feedback.contains("Dagger") and stock.feedback.contains("Weight:") and stock.feedback.contains("Condition:"))
	check("Info expands supported macros without raw metadata",true,not stock.feedback.contains("%mat") and not stock.feedback.contains("%wdm") and not stock.feedback.contains("bindings"))
	check("Info popup preserves owners",before,snapshot())
	check("Info popup blocks underlying modes",true,stock.buttons["mode-remove"].disabled)
	await capture(shell,"inventory-item-info")
	stock.close()
	await shell.get_tree().process_frame
	check("Info Back dismisses popup only",true,stock.active() and stock.feedback.is_empty())
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	await capture(shell,"inventory-actions-refined")

func equipped_slot(record: Dictionary) -> String:
	for entry: Dictionary in equipment().items.values():
		if entry.id == record.id: return entry.slot
	return ""
func clear_hands() -> void:
	for entry: Dictionary in equipment().items.values():
		if entry.hand_role != "none": execute(item_owner.inspect(scope,entry.id).record,"unequip",entry.slot)
func inventory_hands_review(shell: Control, stock: RefCounted, dagger: Dictionary, mace: Dictionary) -> void:
	clear_hands()
	stock.set_mode("equip")
	await shell.get_tree().process_frame
	stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
	await shell.get_tree().process_frame
	check("stock dagger chooses main hand when both empty","right-hand",equipped_slot(dagger))
	stock.buttons["item-carried-item-"+mace.id.number].pressed.emit()
	await shell.get_tree().process_frame
	check("stock weapon uses free off hand","left-hand",equipped_slot(mace))
	var replacement: Dictionary = grant().record
	stock.refresh()
	await shell.get_tree().process_frame
	stock.buttons["item-carried-item-"+replacement.id.number].pressed.emit()
	await shell.get_tree().process_frame
	check("stock full hands replace main hand","right-hand",equipped_slot(replacement))
	check("stock full hands preserve off hand","left-hand",equipped_slot(mace))
	check("stock replacement returns displaced main weapon",false,inspect(dagger).state.equipped)
	clear_hands()
	stock.refresh()
	await shell.get_tree().process_frame
	stock.buttons["item-carried-item-"+mace.id.number].pressed.emit()
	await shell.get_tree().process_frame
	check("stock mace chooses main hand when both empty","right-hand",equipped_slot(mace))
	stock.buttons["item-carried-item-"+dagger.id.number].pressed.emit()
	await shell.get_tree().process_frame
	var art: RefCounted = shell.controller.providers.inventory_art
	var pose: Dictionary = stock._pane_nodes.paperdoll.pose
	check("off hand draws above main hand",true,pose.draw_order.find("left-hand") > pose.draw_order.find("right-hand"))
	var right: Dictionary
	var left: Dictionary
	for layer: Dictionary in art.doll_compositor._layers:
		if layer.slot == "right-hand": right = layer
		if layer.slot == "left-hand": left = layer
	var overlap := 0
	var correct := true
	for y in pose.image.get_height():
		for x in pose.image.get_width():
			var point := Vector2i(x,y)
			var rp: Vector2i = point-(right.image.offset-art.doll_compositor._origin)
			var lp: Vector2i = point-(left.image.offset-art.doll_compositor._origin)
			if not Rect2i(Vector2i.ZERO,right.image.image.get_size()).has_point(rp) or not Rect2i(Vector2i.ZERO,left.image.image.get_size()).has_point(lp): continue
			if right.image.image.get_pixelv(rp).a == 0 or left.image.image.get_pixelv(lp).a == 0: continue
			if right.image.mask[rp.y*right.image.image.get_width()+rp.x] != 0 or left.image.mask[lp.y*left.image.image.get_width()+lp.x] != 0: continue
			overlap += 1
			correct = correct and pose.hits[y*pose.image.get_width()+x] == left.index
	check("real overlapping hand pixels belong to off hand",true,overlap > 0 and correct)
	observations.hand_overlap_pixels = overlap
	var sound: RefCounted = shell.controller.providers.creation_art
	var clicks: int = sound.click_submissions
	var quiet := true
	for action in ["info","equip","remove","use"]:
		stock.set_mode(action)
		await shell.get_tree().process_frame
		var before := snapshot()
		stock.buttons["slot-ring-first"].pressed.emit()
		await shell.get_tree().process_frame
		quiet = quiet and before == snapshot() and stock.feedback.is_empty()
	check("empty accessory targets do nothing in all modes",true,quiet)
	check("empty accessory targets retain click sounds",4,sound.click_submissions-clicks)
	stock.category = "misc"; stock.set_mode("equip")
	for frame in 3: await shell.get_tree().process_frame
	var rail: VScrollBar = stock._pane_nodes["rail-carried"]
	check("carried scrollbar centers in classic channel",166.625,rail.position.x+rail.size.x/2)
	var remote: VScrollBar = stock._pane_nodes["rail-remote"]
	check("remote scrollbar centers in classic channel",264.625,remote.position.x+remote.size.x/2)
	check("long inventory exposes scrollbar",true,rail.visible)
	rail.value = rail.max_value-rail.page
	await shell.get_tree().process_frame
	check("centered scrollbar still scrolls inventory",int(rail.value),stock._scrollers.carried.scroll_vertical)
	await capture(shell,"inventory-centered-scrollbar")
	stock.category = "equipment"; stock.refresh()
	for frame in 3: await shell.get_tree().process_frame
	await capture(shell,"inventory-hand-order")
	var captured := Image.load_from_file(sandbox.path_join("inventory-hand-order.png"))
	check("hand preview capture contains rendered window",true,captured != null and captured.get_pixelv(Vector2i(stock.buttons["mode-equip"].get_global_rect().get_center())).v > 0.1)

func inventory_hover_review(shell: Control, stock: RefCounted, armor: Dictionary, arrows: Dictionary) -> void:
	check("classic window omits MOVE and QTY",true,not stock.buttons.has("mode-transfer") and not stock.buttons.has("quantity"))
	var before := snapshot()
	stock.buttons["item-carried-item-"+armor.id.number].mouse_entered.emit()
	var label: Label = stock._pane_nodes["hover-details"]
	check("hover armor displays labeled physical details",true,label.text.contains("Leather Cuirass") and label.text.contains("Condition: New") and label.text.contains("Weight:") and label.text.ends_with(" kg"))
	check("hover uses scaled default classic font",["Daggerfall FONT0003",Vector2(0.43,0.43),7],[label.get_theme_font("font").font_name,label.scale,label.get_theme_font_size("font_size")])
	check("hover details fit full info panel",true,label.position == Vector2(225,145) and absf(label.size.y*label.scale.y-32) < 0.1)
	for frame in 3: await shell.get_tree().process_frame
	await capture(shell,"inventory-hover-armor")
	stock._focus = "filter-equipment"
	var shown: String = label.text
	stock.refresh()
	for frame in 3: await shell.get_tree().process_frame
	check("last hovered item survives refresh",shown,stock._pane_nodes["hover-details"].text)
	stock.buttons["item-carried-"+arrows.id.category+"-"+arrows.id.number].mouse_entered.emit()
	label = stock._pane_nodes["hover-details"]
	check("arrow hover shows total stack weight",true,label.text.contains("Weight: %.2f kg" % (inspect(arrows).weight_kg*inspect(arrows).quantity)))
	check("arrow hover omits condition",false,label.text.contains("Condition:"))
	check("hover presentation preserves owners",before,snapshot())
	for frame in 3: await shell.get_tree().process_frame
	await capture(shell,"inventory-hover-arrows")
	var policy: Dictionary = item_owner.definitions.query("item.equipment","profiles","item-info").record.value
	var old := policy.duplicate(true); old.erase("condition_labels")
	check("legacy info policy keeps compatible schema",true,EquipmentData.new().validate_record("item-info",old).is_empty())
	var bad := policy.duplicate(true); bad.condition_labels.reverse()
	check("unordered condition display bands reject",true,not EquipmentData.new().validate_record("item-info",bad).is_empty())
	bad = policy.duplicate(true); bad.condition_labels.pop_back()
	check("incomplete condition display bands reject",true,not EquipmentData.new().validate_record("item-info",bad).is_empty())
	stock.buttons["item-carried-"+arrows.id.category+"-"+arrows.id.number].grab_focus()
	await shell.get_tree().process_frame
	var key := InputEventKey.new(); key.keycode = KEY_F10; key.shift_pressed = true; key.pressed = true
	Input.parse_input_event(key)
	await shell.get_tree().process_frame
	check("classic keyboard quantity remains reachable",true,stock.shell.windows.top().get("window") == "inventory-quantity")
	key = key.duplicate(); key.pressed = false; Input.parse_input_event(key)
	stock.shell.options()
	await shell.get_tree().process_frame
	var pad := InputEventJoypadButton.new(); pad.button_index = JOY_BUTTON_X; pad.pressed = true
	Input.parse_input_event(pad)
	await shell.get_tree().process_frame
	check("classic controller quantity remains reachable",true,stock.shell.windows.top().get("window") == "inventory-quantity")
	pad = pad.duplicate(); pad.pressed = false; Input.parse_input_event(pad)
	stock.shell.options()
	await shell.get_tree().process_frame
	check("quantity shortcuts leave hover owners unchanged",before,snapshot())

func inventory_condition_review(shell: Control, stock: RefCounted, human := false) -> void:
	if not stock.feedback.is_empty(): stock.dismiss_feedback()
	var cases := preload("res://tests/item_condition_cases.gd").new()
	cases.h = self
	var item: Dictionary = grant("dfu-item-113","player",1,4).record
	execute(item)
	stock.refresh()
	await shell.get_tree().process_frame
	check("stock controlled wear changes actual source",true,cases.apply(item,"wear",1).ok and inspect(item).condition == 3)
	stock.notice = "Controlled condition review: wear 4 to 3. Repair and wear authorization are test providers."
	stock.hovered = stock._capture(inspect(item),view_context())
	stock.refresh()
	await shell.get_tree().process_frame
	stock.mode = "info"
	var described: Dictionary = stock.activate(stock._capture(inspect(item),view_context()))
	check("stock Info discloses actual condition",true,described.kind == "inspected" and stock.feedback.contains("3 / "+str(inspect(item).maximum_condition)))
	stock.feedback_message("Controlled condition review\n"+stock.feedback)
	if DisplayServer.get_name() != "headless": await capture(shell,"inventory-condition-worn")
	if human: await shell.get_tree().create_timer(2.0).timeout
	stock.dismiss_feedback()
	check("stock controlled break uses owner",true,cases.apply(item,"wear",3).ok)
	await shell.get_tree().process_frame
	check("stock genuine break shows concise notice","An item has broken.",stock.feedback)
	check("stock broken source leaves paper doll",false,inspect(item).state.equipped)
	stock.feedback_message("Controlled condition review\n"+stock.feedback)
	if DisplayServer.get_name() != "headless": await capture(shell,"inventory-condition-broken")
	if human: await shell.get_tree().create_timer(2.0).timeout
	stock.dismiss_feedback()
	cases.apply(item,"wear",1)
	await shell.get_tree().process_frame
	check("stock rebuild cannot repeat break notice","",stock.feedback)
	check("stock controlled repair updates actual source",true,cases.apply(item,"repair",4).ok and inspect(item).condition == 4)
	stock.hovered = stock._capture(inspect(item),view_context())
	stock.notice = "Controlled condition review complete: same item repaired to 4. No repair service, price or combat gameplay is supplied."
	stock.refresh()
	await shell.get_tree().process_frame
	stock.activate(stock._capture(inspect(item),view_context()))
	stock.feedback_message("Controlled condition review\n"+stock.feedback)
	if DisplayServer.get_name() != "headless": await capture(shell,"inventory-condition-repaired")
	if not human: stock.dismiss_feedback()
	cases.h = null

func inventory_quantity_review(shell: Control, stock: RefCounted, arrows: Dictionary) -> void:
	stock.set_navigation(false)
	controlled.capacity_bonus = 0; controlled.revision += 1
	stock._focus = "filter-equipment"; stock.refresh()
	for frame in 3: await shell.get_tree().process_frame
	var capacity: Dictionary = item_owner.capacity.projection(controlled,{"session":scope,"context":"player"},storage.player)
	var q: float = float(capacity.accounting.quantum_nanokg)/1000000000.0
	var carry: Label = stock._pane_nodes["carry-readout"]
	check("carry text uses resolved current and max","%.2f / %s" % [capacity.load*q,str(capacity.capacity*q).trim_suffix(".0")],carry.text)
	check("carry text is white",Color("eee8cd"),carry.get_theme_color("font_color"))
	check("carry text fits backpack header",true,carry.get_theme_font("font").get_string_size(carry.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x*carry.scale.x <= 54.01)
	var row: Button = stock.buttons["item-carried-"+arrows.id.category+"-"+arrows.id.number]
	var count: Label
	for child in row.get_children():
		if child is Label and child.has_meta("stack_count"): count = child
	check("stack count uses default classic font","Daggerfall FONT0003",count.get_theme_font("font").font_name)
	check("stack count uses compact DFU text scale",0.75,count.scale.x)
	check("stack count occupies bottom right",true,count.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and count.position.y >= 10 and count.position.x+count.size.x*count.scale.x <= row.size.x)
	await capture(shell,"inventory-carry-stacks")
	stock.set_mode("info") # Explicit local split, not a remote transfer.
	await shell.get_tree().process_frame
	row = stock.buttons["item-carried-"+arrows.id.category+"-"+arrows.id.number]
	row.grab_focus()
	await shell.get_tree().process_frame
	var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_RIGHT; event.pressed = true
	row.gui_input.emit(event)
	await shell.get_tree().process_frame
	var prompt: String = stock.quantity_draft.prompt
	check("quantity prompt uses native text entry",true,stock._quantity is LineEdit and stock._quantity.has_focus())
	check("quantity text entry stays inline with prompt",true,stock._quantity.size.y <= 12.1 and stock._quantity.position.y == 6)
	check("quantity prompt preserves visible inventory",true,stock._pane_nodes.has("paperdoll") and stock.buttons["mode-equip"].disabled)
	var before := snapshot()
	for invalid in ["","0","-1","1.5","2e1","1 2","999999999999999999999","999"]:
		stock._quantity.text = invalid
		stock._quantity.text_submitted.emit(invalid)
		check("numeric entry rejects "+("empty" if invalid.is_empty() else invalid),"invalid_quantity",stock.submit_quantity_text(invalid,prompt).kind)
	check("invalid numeric entry preserves owners and prompt",true,before == snapshot() and stock.quantity_draft.prompt == prompt)
	stock._quantity.text = "2"
	stock._quantity.text_changed.emit("2")
	stock._quantity.select_all()
	check("numeric paste rejects embedded newline",false,stock._quantity.call("paste_candidate","1\n2").ok)
	check("rejected numeric paste preserves text","2",stock._quantity.text)
	check("valid numeric paste remains editable",true,stock._quantity.call("paste_candidate","2").ok)
	for frame in 3: await shell.get_tree().process_frame
	await capture(shell,"inventory-quantity-entry")
	stock.cancel_quantity(prompt)
	await shell.get_tree().process_frame
	check("text entry cancellation preserves owners",before,snapshot())
	stock.open_quantity(stock._capture(inspect(arrows),stock.context))
	await shell.get_tree().process_frame
	check("old numeric callback cannot resolve new prompt","stale_prompt",stock.submit_quantity_text("2",prompt).kind)
	var current: String = stock.quantity_draft.prompt
	controlled.remote_limit = 1
	stock.quantity_draft.quantity_action = "transfer"
	before = snapshot()
	stock._quantity.text = "2"; stock._quantity.text_submitted.emit("2")
	await shell.get_tree().process_frame
	check("numeric transfer rejection retains editable draft",true,stock.quantity_draft.get("raw_text") == "2" and stock.quantity_draft.prompt != current and stock._quantity.text == "2")
	check("numeric rejection preserves original owners",before,snapshot())
	controlled.remote_limit = 0
	stock.cancel_quantity()
	await shell.get_tree().process_frame
	stock.set_mode("info")
	await shell.get_tree().process_frame
	stock.open_quantity(stock._capture(inspect(arrows),stock.context))
	await shell.get_tree().process_frame
	var prior_quantity: int = inspect(arrows).quantity
	stock._quantity.text = "2"
	var confirm := InputEventJoypadButton.new(); confirm.button_index = JOY_BUTTON_A; confirm.pressed = true
	stock.shell.route_controls(confirm)
	confirm = confirm.duplicate(); confirm.pressed = false; stock.shell.route_controls(confirm)
	await shell.get_tree().process_frame
	check("controller confirms typed split through owner",prior_quantity-2,inspect(arrows).quantity)
	check("typed split returns to inventory",true,stock.active() and stock.quantity_draft.is_empty())
	stock.open_quantity(stock._capture(inspect(arrows),stock.context))
	await shell.get_tree().process_frame
	prior_quantity = inspect(arrows).quantity
	stock._quantity.text = "1"
	var enter := InputEventKey.new(); enter.keycode = KEY_ENTER; enter.pressed = true
	Input.parse_input_event(enter)
	await shell.get_tree().process_frame
	enter = enter.duplicate(); enter.pressed = false; Input.parse_input_event(enter)
	await shell.get_tree().process_frame
	check("Enter confirms typed split through owner",prior_quantity-1,inspect(arrows).quantity)
	check("Enter returns focus to inventory",true,stock.active() and stock.quantity_draft.is_empty())
	stock.set_mode("equip")
	for frame in 3: await shell.get_tree().process_frame

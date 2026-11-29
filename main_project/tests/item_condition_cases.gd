extends RefCounted
## Controlled COMBAT/MAGIC/repair authorization; real ITEM/CHAR/CORE boundaries.
var h: RefCounted
func request(record: Dictionary, action := "wear", amount := 1, profile := "", actor := "player") -> Dictionary:
	var r: Dictionary = h.request(actor).merged(h.view_context(actor),true)
	r.merge({"id":record.id,"item_revision":h.inspect(record).revision,"equipment_revision":h.equipment(actor).revision,"action":action,"amount":amount,"profile":profile,"provider":{"wear":"controlled.combat-v1","repair":"controlled.repair-v1","charge":"controlled.magic-v1","maximum":"controlled.properties-v1","profile":"controlled.properties-v1"}[action],"outcome":"authorized-"+r.request})
	h.controlled.condition_outcomes[r.outcome] = r.duplicate(true)
	return r
func apply(record: Dictionary, action := "wear", amount := 1, profile := "", actor := "player") -> Dictionary:
	return h.item_owner.condition.execute(h.controlled,request(record,action,amount,profile,actor))
func run(harness: RefCounted) -> void:
	h = harness
	var nested := {"entered":false,"token":0}
	var observer := func() -> void:
		if nested.entered: return
		nested.entered = true
		nested.token = h.core.gates.acquire("controlled-nested-gate",h.scope,["simulation"])
	h.core.gates.changed.connect(observer)
	var original: int = h.core.gates.acquire("controlled-original-gate",h.scope,["simulation"])
	h.core.gates.changed.disconnect(observer)
	var original_released: bool = h.core.gates.release(original,"controlled-original-gate")
	var nested_released: bool = h.core.gates.release(nested.token,"controlled-nested-gate")
	h.check("condition nested gate notification preserves owner token",true,original_released and nested_released and original != nested.token)
	var owner: RefCounted = h.item_owner.condition
	var item: Dictionary = h.grant("dfu-item-113","player",1,5).record
	var r := request(item)
	var before: Dictionary = h.snapshot()
	h.check("condition negative wear rejects","invalid_request",owner.execute(h.controlled,r.merged({"amount":-1},true)).kind)
	h.check("condition unauthorized outcome rejects","unauthorized_outcome",owner.execute(h.controlled,r.merged({"amount":2},true)).kind)
	h.check("condition rejection preserves owners",before,h.snapshot())
	var zero := apply(item,"wear",0)
	h.check("condition zero wear is no-op",true,zero.ok and h.inspect(item).condition == 5 and h.inspect(item).revision == item.revision)
	h.check("condition source equips",true,h.execute(h.inspect(item)).ok)
	r = request(item,"wear",2)
	var paid: Dictionary = owner.execute(h.controlled,r)
	h.check("condition wear applies checked amount",3,h.inspect(item).condition)
	h.check("condition duplicate retains outcome",paid,owner.execute(h.controlled,r))
	h.check("condition original outcome cannot be spent under new request","outcome_conflict",owner.execute(h.controlled,r.merged({"request":r.request+"-replay"},true)).kind)
	h.check("condition changed retry conflicts","request_conflict",owner.execute(h.controlled,r.merged({"amount":1},true)).kind)
	h.check("condition stale source rejects","stale_item",owner.execute(h.controlled,request(item).merged({"item_revision":item.revision},true)).kind)
	r = request(item,"wear",2147483647)
	var public_request: Dictionary = h.command(h.inspect(item))
	public_request.request = r.request+"-cleanup"
	var public_outcome: Dictionary = h.item_owner.equipment.execute(h.controlled,public_request)
	var broken: Dictionary = owner.execute(h.controlled,r)
	h.check("condition cleanup preserves public operation receipts",true,public_outcome.ok and h.item_owner.equipment.execute(h.controlled,public_request) == public_outcome)
	h.check("condition excess wear saturates",true,broken.ok and broken.new_break and h.inspect(item).condition == 0)
	h.check("condition ordinary break retains custody",true,h.inspect(item).custody.container == h.storage.player and not h.inspect(item).state.equipped)
	h.check("condition break removes complete source",false,h.equipment().items.has(h.item_owner.collections._key(item.id)))
	h.check("condition broken source unusable","broken",owner.usable(h.scope,item.id).kind)
	h.check("condition break retry does not repeat",broken,owner.execute(h.controlled,r))
	var feedback_count: int = h.controlled.condition_phases.size()
	var repeated_zero := apply(item,"wear",10)
	h.check("condition wear at zero retains existing episode",true,repeated_zero.ok and not repeated_zero.new_break and repeated_zero.episode == broken.episode)
	h.check("condition zero wear cannot repeat feedback",feedback_count,h.controlled.condition_phases.size())
	h.check("condition broken equip rejects","broken",h.execute(h.inspect(item)).kind)
	h.check("condition authorized repair succeeds",true,apply(item,"repair",3).ok and h.inspect(item).condition == 3)
	var first: String = broken.episode
	broken = apply(item,"wear",3)
	h.check("condition repaired source creates later episode",true,broken.ok and broken.episode != first)
	var maximum: int = h.inspect(item).maximum_condition
	h.check("condition maximum increase never refills",true,apply(item,"maximum",maximum+1).ok and h.inspect(item).condition == 0)
	apply(item,"repair",5)
	h.check("condition positive maximum decrease clamps",true,apply(item,"maximum",2).ok and h.inspect(item).condition == 2)
	h.check("condition zero maximum requires migration","required_condition_migration",apply(item,"maximum",0).kind)
	var stack: Dictionary = h.grant("dfu-item-113","player",3,5).record
	h.check("condition unsupported stack preserves resources","unsupported_condition_stack",apply(stack,"wear",2).kind)
	h.check("condition stack rejection preserves quantity",3,h.inspect(stack).quantity)
	h.check("condition unavailable provider rejects","required_condition_provider",owner.execute(h.controlled,request(item).merged({"provider":"absent.owner"},true)).kind)
	# Actual partial cleanup, including owner commitment with lost acknowledgment.
	item = h.grant("dfu-item-113","player",1,2).record
	h.execute(item)
	h.controlled.fail_delivery = true
	r = request(item,"wear",2)
	var failed: Dictionary = owner.execute(h.controlled,r)
	h.check("condition partial cleanup retains recovery","recovery_required",failed.kind)
	h.check("condition partial cleanup gates source","recovery_required",owner.usable(h.scope,item.id).kind)
	h.check("condition pending save explicitly blocks","unsupported_condition_restore",h.item_owner.persistence.capture(h.controlled,h.scope).kind)
	h.check("condition pending repair cannot rearm","recovery_required",apply(item,"repair",2).kind)
	h.check("condition pending equipment cannot replace","recovery_required",h.execute(h.grant().record).kind)
	h.check("condition pending protection is gated","recovery_required",h.core.actors.protection.projection(h.scope,"player").kind)
	h.controlled.fail_delivery = false
	h.check("condition cleanup retry completes",true,owner.execute(h.controlled,r).ok)
	h.check("condition settled repair rearms",true,apply(item,"repair",2).ok)
	# Explicit retained magic fate/profile, separate from generic fixture powers.
	h.check("condition explicit enchanted profile applies",true,apply(item,"profile",0,"enchanted-condition").ok)
	h.execute(h.inspect(item))
	h.controlled.condition_power = true
	h.controlled.condition_order.clear()
	h.controlled.condition_lost_ack = "payload"
	r = request(item,"wear",2)
	h.check("condition committed power lost ack recovers","recovery_required",owner.execute(h.controlled,r).kind)
	h.check("condition paid payload retains bindings until completion",true,h.inspect(item).state.equipped and h.equipment().items.has(h.item_owner.collections._key(item.id)))
	h.check("condition payload precedes feedback",["payload"],h.controlled.condition_order.duplicate(true))
	h.controlled.condition_lost_ack = ""
	var retired: Dictionary = owner.execute(h.controlled,r)
	h.check("condition enchanted default retires identity",true,retired.ok and retired.retired and not h.item_owner.inspect(h.scope,item.id).ok)
	h.check("condition payload acknowledgment does not replay",["payload","feedback"],h.controlled.condition_order.duplicate(true))
	h.check("condition destroyed repair cannot resurrect","retired_item",owner.execute(h.controlled,request_retired(item,"repair")).kind)
	h.check("condition retired identity remains historical",true,owner._retired.has(h.item_owner.collections._key(item.id)))
	h.controlled.condition_power = false
	# Feedback is independently idempotent after cleanup; its failure holds CORE.
	item = h.grant("dfu-item-113","player",1,1).record
	h.controlled.condition_lost_ack = "feedback"
	r = request(item)
	h.check("condition feedback lost ack remains pending","recovery_required",owner.execute(h.controlled,r).kind)
	feedback_count = h.controlled.condition_phases.size()
	h.check("condition feedback recovery blocks repair","recovery_required",apply(item,"repair",1).kind)
	h.controlled.condition_lost_ack = ""
	h.check("condition feedback retry completes once",true,owner.execute(h.controlled,r).ok and feedback_count == h.controlled.condition_phases.size())
	var charged: Dictionary = h.grant("dfu-item-113","player",1,10).record
	h.check("condition explicit charge model initializes once",true,apply(charged,"profile",5,"controlled-charge-condition").ok)
	var charge_result := apply(charged,"charge",2)
	h.check("condition separate charge spending succeeds",true,charge_result.ok and charge_result.applied == 2 and charge_result.remaining == 3 and h.inspect(charged).state.resources.energy == 3 and h.inspect(charged).condition == 10)
	apply(charged,"wear",2)
	apply(charged,"repair",2)
	h.check("condition repair cannot refill charges",3,h.inspect(charged).state.resources.energy)
	h.check("condition charge overspend rejects","insufficient_resource",apply(charged,"charge",4).kind)
	h.check("condition exhausted charges retain physical condition",true,apply(charged,"charge",3).ok and h.inspect(charged).condition == 10)
	h.check("condition repeated model cannot recharge","invalid_request",apply(charged,"profile",5,"controlled-charge-condition").kind)
	var exhausted: Dictionary = h.grant("dfu-item-113","player",1,10).record
	apply(exhausted,"profile",1,"controlled-charge-destroy")
	var phases_before: int = h.controlled.condition_phases.size()
	h.check("condition explicit charge exhaustion retires",true,apply(exhausted,"charge",1).retired)
	h.check("condition charge exhaustion is not physical break",phases_before,h.controlled.condition_phases.size())
	var payload_source: Dictionary = h.grant("dfu-item-113","player",1,1).record
	apply(payload_source,"profile",0,"controlled-break-condition")
	h.controlled.condition_order.clear()
	h.controlled.condition_fail = "breaks"
	r = request(payload_source)
	h.check("condition declared Breaks failure retains phase","recovery_required",owner.execute(h.controlled,r).kind)
	h.check("condition Breaks prevents premature repair","recovery_required",apply(payload_source,"repair",1).kind)
	h.controlled.condition_fail = ""
	h.controlled.condition_reenter = func() -> Dictionary: return owner.execute(h.controlled,r)
	h.controlled.condition_lost_ack = "breaks"
	h.check("condition Breaks lost ack retains commitment","recovery_required",owner.execute(h.controlled,r).kind)
	h.check("condition Breaks recursion is bounded","busy",h.controlled.condition_reentry.kind)
	feedback_count = h.controlled.condition_phases.size()
	h.controlled.condition_lost_ack = ""
	h.check("condition Breaks retry finishes without replay",true,owner.execute(h.controlled,r).ok and h.controlled.condition_phases.size() == feedback_count+1)
	h.check("condition physical break stops later live power","broken",owner.usable(h.scope,payload_source.id).kind)
	var protected: Dictionary = h.grant("dfu-item-115","companion",1,1).record
	h.controlled.veto = false
	h.check("condition protected multi-slot equips",true,h.execute(protected,"equip","",true,"companion").ok)
	var key: String = h.item_owner.collections._key(protected.id)
	var released: Dictionary = h.controlled.powers.released.duplicate(true)
	var surviving: Dictionary = h.controlled.powers.sources.companion.duplicate(true)
	surviving.erase(key)
	h.controlled.condition_veto = true
	h.check("condition protection owner rejects before wear","protected_break_rejected",apply(protected,"wear",1,"","companion").kind)
	h.check("condition protected rejection preserves source",1,h.inspect(protected).condition)
	h.controlled.condition_veto = false
	h.controlled.condition_fail = "protected"
	r = request(protected,"wear",1,"","companion")
	h.check("condition protection failure keeps recovery","recovery_required",owner.execute(h.controlled,r).kind)
	h.controlled.condition_fail = ""
	h.controlled.powers.lose_ack = true
	h.check("condition MAGIC cleanup lost ack recovers","recovery_required",owner.execute(h.controlled,r).kind)
	var removals: int = h.controlled.powers.removals
	h.controlled.powers.lose_ack = false
	h.check("condition MAGIC acknowledgment skips cleanup replay",true,owner.execute(h.controlled,r).ok and h.controlled.powers.removals == removals)
	h.check("condition multi-slot break clears entire binding",false,h.equipment("companion").items.has(key))
	h.check("condition break preserves other suppressed sources",surviving,h.controlled.powers.sources.companion.duplicate(true))
	h.check("condition source cleanup preserves released effects",released,h.controlled.powers.released.duplicate(true))
	var artifact: Dictionary = h.grant("dfu-item-113","player",1,1).record
	apply(artifact,"profile",0,"controlled-retained-artifact")
	h.check("condition mod artifact fate retains broken identity",true,apply(artifact).ok and h.item_owner.inspect(h.scope,artifact.id).ok and h.inspect(artifact).condition == 0)
	var nondurable: Dictionary = h.grant("dfu-item-131","companion").record
	h.check("condition explicit non-durable wear rejects","non_durable",apply(nondurable,"wear",1,"","companion").kind)
	h.check("condition non-durable zero is not broken",true,owner.usable(h.scope,nondurable.id).ok)
	var homogeneous: Dictionary = h.grant("dfu-item-113","companion",3,5).record
	h.check("condition homogeneous per-unit wear is supported",true,apply(homogeneous,"wear",2,"","companion").ok and h.inspect(homogeneous).condition == 3 and h.inspect(homogeneous).quantity == 3)
	h.check("condition stack break needs explicit splitting","unsupported_condition_stack",apply(homogeneous,"wear",3,"","companion").kind)
	var configured := apply(homogeneous,"profile",0,"controlled-homogeneous","companion")
	var split: Dictionary = h.item_owner.collections.execute(h.controlled,h.request("companion").merged({"action":"split","id":homogeneous.id,"quantity":1}))
	var separated := {}
	for change: Dictionary in split.get("changes",[]):
		if change.status == "new": separated = h.item_owner.inspect(h.scope,change.id).record
	h.observations["condition_split"] = {"configured":configured,"source_provenance":h.inspect(homogeneous).state.provenance.duplicate(true),"separated_provenance":separated.get("state",{}).get("provenance",{}).duplicate(true)}
	h.check("condition explicit profile travels with split identity",true,split.ok and not separated.is_empty() and owner.profile(h.view_context("companion"),separated).id == "controlled-homogeneous" and separated.state.provenance.get("condition-profile") == "controlled-homogeneous")
	var plain: Dictionary = h.grant("dfu-item-113","companion",1,3).record
	var moved: Dictionary = h.item_owner.collections.execute(h.controlled,h.request("companion").merged({"action":"transfer","id":separated.id,"quantity":1,"destination":h.storage.remote,"mode":"no_stack"}))
	var incompatible: Dictionary = h.item_owner.collections.execute(h.controlled,h.request("companion").merged({"action":"transfer","id":plain.id,"quantity":1,"destination":h.storage.remote,"mode":"target","target":separated.id}))
	h.check("condition differing explicit selections cannot merge",true,moved.ok and incompatible.kind == "incompatible" and h.inspect(plain).quantity == 1 and h.inspect(separated).quantity == 1)
	h.check("condition explicit profile copy stays gated","unsupported",h.item_owner.copy_possession(h.controlled,h.request("remote"),separated.id).get("kind","unexpected-success"))
	h.item_owner.collections.execute(h.controlled,h.request("remote").merged({"action":"transfer","id":separated.id,"quantity":1,"destination":h.storage.companion,"mode":"no_stack"}))
	var cold: RefCounted = preload("res://scripts/item/condition.gd").new(h.item_owner)
	var retained: Dictionary = owner.retention(h.controlled,h.view_context())
	h.check("condition retention includes episode receipts",true,retained.ok and not retained.snapshot.episodes.is_empty() and not retained.snapshot.retired.is_empty())
	feedback_count = h.controlled.condition_phases.size()
	h.check("condition cold owner reconstruction succeeds",true,cold.reconstruct(h.controlled,h.view_context(),retained.snapshot).ok)
	h.check("condition cold reconstruction never delivers payload",feedback_count,h.controlled.condition_phases.size())
	h.check("condition cold zero remains broken","broken",cold.usable(h.scope,payload_source.id).kind)
	h.check("condition cold destroyed identity remains retired","retired_item",cold.usable(h.scope,exhausted.id).kind)
	h.check("condition cold reconstruction preserves receipts",retained.snapshot.receipts,cold._receipts.duplicate(true))
	var pending_snapshot: Dictionary = retained.snapshot.duplicate(true)
	pending_snapshot.pending = "unfinished-owner"
	var pending_cold: RefCounted = preload("res://scripts/item/condition.gd").new(h.item_owner)
	h.check("condition unsupported cold pending rejects","unsupported_pending_condition_restore",pending_cold.reconstruct(h.controlled,h.view_context(),pending_snapshot).kind)
	var wrong_records: Dictionary = retained.snapshot.duplicate(true)
	wrong_records.records[h.item_owner.collections._key(payload_source.id)].condition = 1
	h.check("condition cold cannot manufacture repair","incompatible_condition_records",pending_cold.reconstruct(h.controlled,h.view_context(),wrong_records).kind)
	var wear: GDScript = preload("res://scripts/rule/item_wear.gd")
	var policy: Dictionary = h.item_owner.equipment.definition("physical-wear").value
	var source := {"id":{"category":"item","number":"1"},"revision":1}
	var shield := {"id":{"category":"item","number":"2"},"revision":2,"coverage":["head"]}
	var armor := {"id":{"category":"item","number":"3"},"revision":3}
	var resolved: Dictionary = wear.resolve(policy,10,"head",source,shield,armor,{})
	h.check("condition RULE routes covering shield instead of armor",["item:1","item:2"],resolved.targets.keys())
	h.check("condition RULE approved positive damage formula",1,resolved.targets["item:1"].amount)
	resolved = wear.resolve(policy,1,"feet",source,shield,armor,{"item:1":19,"item:3":20})
	h.check("condition RULE independent retained fallback",[1,0],[resolved.targets["item:1"].amount,resolved.targets["item:3"].amount])
	h.check("condition RULE missing retained draw rejects","required_retained_wear_draw",wear.resolve(policy,1,"head",source,shield,armor,{}).kind)
	h.check("condition RULE zero damage has no targets",{},wear.resolve(policy,0,"head",source,shield,armor,{}).targets)
	h.check("condition RULE natural hits cause no baseline wear",{},wear.resolve(policy,10,"head",{},shield,armor,{}).targets)
	var inspected := {"owners":h.snapshot(),"condition":owner.retention(h.controlled,h.view_context()).snapshot}
	for iteration in 5:
		owner.retention(h.controlled,h.view_context())
		h.equipment()
		h.inspect(item)
	h.check("condition inspection cannot mutate",inspected,{"owners":h.snapshot(),"condition":owner.retention(h.controlled,h.view_context()).snapshot})
	# Pure profile validation and mod resource semantics.
	var validator := preload("res://scripts/data/item_condition.gd")
	var definition: Dictionary = h.item_owner.equipment.definition("artifact-condition").value
	h.check("condition artifact explicit default destroys","destroy",definition.fate)
	definition.fate = "retain"
	h.check("condition mod retained artifact validates","",validator.validate(definition))
	definition.warning_percent = 101
	h.check("condition malformed warning rejects",false,validator.validate(definition).is_empty())
	h = null

func request_retired(item: Dictionary, action: String) -> Dictionary:
	var r: Dictionary = h.request().merged(h.view_context(),true)
	r.merge({"id":item.id,"item_revision":1,"equipment_revision":h.equipment().revision,"action":action,"amount":1,"profile":"","provider":"controlled.repair-v1","outcome":"authorized-"+r.request})
	h.controlled.condition_outcomes[r.outcome] = r.duplicate(true)
	return r

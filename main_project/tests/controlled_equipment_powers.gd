extends RefCounted
## Controlled MAGIC participant. Values/resources are fixture inputs, never stock powers.
var sources := {}
var incumbents := {} # Item-owned resource history survives unequip/reactivation.
var receipts := {}
var activations := 0
var removals := 0
var fail_before := false
var lose_ack := false
var reject := false
var scope := ""
var released := {"independent-test-effect":{"expires":9000}}

func prepare(_r: Dictionary) -> Dictionary:
	return {"ok":not reject,"kind":"admission_rejected"}

func complete(r: Dictionary) -> Dictionary:
	if not scope.is_empty() and scope != r.session: return {"ok":false,"kind":"stale_session"}
	if receipts.has(r.operation):
		if receipts[r.operation] != JSON.stringify(r,"",true).sha256_text(): return {"ok":false,"kind":"request_conflict"}
		return {"ok":not lose_ack}
	if fail_before: return {"ok":false,"kind":"provider_failure"}
	scope = r.session
	var actor: Dictionary = sources.get(r.actor,{})
	var next := {}
	for item in r.powers:
		next[item] = {}
		for power: Dictionary in r.powers[item]:
			# Each genuine departing/arriving source gets its cycle once. Refresh
			# never activates, refills, unsuppresses or restarts expiry.
			var arriving: bool = r.action == "equip" and not r.incoming.is_empty() and item == r.incoming.id.category+":"+r.incoming.id.number
			if actor.get(item,{}).has(power.id) and not arriving: next[item][power.id] = actor[item][power.id].duplicate(true)
			else:
				var previous: Dictionary = actor.get(item,{}).get(power.id,incumbents.get(r.actor,{}).get(item,{}).get(power.id,{}))
				next[item][power.id] = previous.duplicate(true) if not previous.is_empty() else {"suppressed":false,"charges":7,"cooldown":0,"expires":7000,"eligible":power.readiness == "equipped","provider":power.provider}
				next[item][power.id].suppressed = false
				if next[item][power.id].eligible: activations += 1
	if not incumbents.has(r.actor): incumbents[r.actor] = {}
	for item in actor:
		incumbents[r.actor][item] = actor[item].duplicate(true)
		for power in actor[item]:
			if not next.get(item,{}).has(power): removals += 1
	sources[r.actor] = next
	receipts[r.operation] = JSON.stringify(r,"",true).sha256_text()
	return {"ok":not lose_ack}

func suppress(actor: String, item: String, power: String) -> Dictionary:
	if not sources.get(actor,{}).get(item,{}).has(power): return {"ok":false}
	sources[actor][item][power].suppressed = true
	return {"ok":true}

func capture() -> Dictionary:
	return {"schema":"controlled-equipment-powers-v1","sources":sources.duplicate(true),"incumbents":incumbents.duplicate(true),"receipts":receipts.duplicate(true),"scope":scope,"activations":activations,"removals":removals,"released":released.duplicate(true)}

func reconstruct(value: Dictionary) -> Dictionary:
	if value.size() != 8 or value.get("schema") != "controlled-equipment-powers-v1" or value.get("scope") != scope or not value.get("sources") is Dictionary or not value.get("incumbents") is Dictionary or not value.get("receipts") is Dictionary or not value.get("released") is Dictionary: return {"ok":false,"kind":"incompatible_provider_state"}
	for table in ["sources","incumbents"]:
		for actor in value[table]:
			if not value[table][actor] is Dictionary: return {"ok":false}
			for item in value[table][actor]:
				if not value[table][actor][item] is Dictionary: return {"ok":false}
				for power in value[table][actor][item]:
					var state: Variant = value[table][actor][item][power]
					if not state is Dictionary or state.size() != 6 or typeof(state.get("suppressed")) != TYPE_BOOL or typeof(state.get("eligible")) != TYPE_BOOL or not state.get("provider") is String: return {"ok":false}
					for field in ["charges","cooldown","expires"]:
						if not preload("res://scripts/data/actor_input_formats.gd").integer(state.get(field),0,9007199254740991): return {"ok":false}
	sources = value.sources.duplicate(true)
	incumbents = value.incumbents.duplicate(true)
	receipts = value.receipts.duplicate(true)
	released = value.released.duplicate(true)
	activations = value.activations
	removals = value.removals
	return {"ok":true}

func retire() -> void:
	sources.clear()
	incumbents.clear()
	receipts.clear()
	scope = "retired"

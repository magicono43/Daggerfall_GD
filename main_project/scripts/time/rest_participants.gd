extends RefCounted
## Session-scoped checked collaborators; not a general event/plugin bus.
const IDs = preload("res://scripts/mod/package_library.gd")
const N = preload("res://scripts/time/calendar.gd")
var scope := ""
var entries := {}
var inventory: Array = []
var _calling := false
var _missing_required := false
var _epoch := 0
func fail() -> Dictionary: return {"ok":false,"kind":"failed","reason":"unverified"}
func bind(session: String, services: Array) -> Dictionary:
	if _calling: return fail()
	var candidate := {}
	var enabled: Array = []
	for service: Dictionary in services:
		enabled.append({"role":service.role,"owner":service.owner,"due_work":service.get("calendar_due_work",false),"rest":service.get("rest_participant",{})})
		if not service.has("rest_participant"):
			if service.owner in ["MAGIC","QUEST","ECON","LAW"] and service.get("required",false): return fail()
			continue
		var d: Variant = service.rest_participant
		if not d is Dictionary or d.size() != 5 or not IDs.valid_id(d.get("id")) or candidate.has(d.id) or not N.integer(d.get("version"),1,N.MAX) or typeof(d.get("required")) != TYPE_BOOL or d.get("fallback") not in ["allow","block"] or not d.get("roles") is Array or d.roles.is_empty(): return fail()
		var provider: Object = service.provider
		if service.lifetime != "session" or not service.ready or not is_instance_valid(provider) or not provider.has_method("rest_current"): return fail()
		var seen := []
		for role in d.roles:
			if role in seen: return fail()
			seen.append(role)
			var methods: Array = []
			match role:
				"guard": methods = ["rest_query"]
				"checkpoint":
					if service.owner != "CHAR" or not d.required: return fail()
					methods = ["rest_apply_end","rest_end_outcome","rest_release_end"]
				"reroll":
					if service.owner not in ["MAGIC","ITEM"] or not d.required: return fail()
					methods = ["rest_apply_end","rest_end_outcome","rest_release_end"]
				"observer": methods = ["rest_observe"]
				_: return fail()
			for method in methods:
				if not provider.has_method(method): return fail()
		candidate[d.id] = {"provider":weakref(provider),"declaration":d.duplicate(true)}
	# Exactly one authoritative owner per future end purpose.
	for purpose in ["checkpoint","reroll"]:
		if candidate.values().filter(func(e): return purpose in e.declaration.roles).size() > 1: return fail()
	scope = session; entries = candidate; inventory = enabled; _missing_required = false; _epoch += 1
	return {"ok":true}
func call_checked(id: String, method: String, packet: Dictionary) -> Dictionary:
	if _calling or not entries.has(id) or packet.get("session") != scope: return fail()
	var entry: Dictionary = entries[id]
	var provider: Object = entry.provider.get_ref()
	if not is_instance_valid(provider): return fail()
	var monitor := preload("res://scripts/rule/formula_error_monitor.gd").new()
	var epoch := _epoch
	_calling = true; OS.add_logger(monitor)
	var current: Variant = provider.call("rest_current",scope,entry.declaration.version)
	var result: Variant
	if typeof(current) == TYPE_BOOL and current:
		var detached := packet.duplicate(true); detached.make_read_only()
		result = provider.call(method,detached)
		current = provider.call("rest_current",packet.session,entry.declaration.version)
	OS.remove_logger(monitor); _calling = false
	if not monitor.errors.is_empty() or not result is Dictionary or typeof(current) != TYPE_BOOL or not current or packet.session != scope or not entries.has(id) or epoch != _epoch: return fail()
	return {"ok":true,"value":result.duplicate(true)}
func guards(packet: Dictionary, policy: Dictionary) -> Dictionary:
	if _missing_required: return fail()
	var blocked: Array = []
	var restrictions := {"health_allowed":true,"fatigue_allowed":true,"magicka_allowed":true}
	var cutoff := -1
	var sorted: Array = entries.keys(); sorted.sort()
	var epoch := _epoch
	for id: String in sorted:
		var declaration: Dictionary = entries[id].declaration
		if "guard" not in declaration.roles: continue
		var called := call_checked(id,"rest_query",packet)
		if epoch != _epoch or packet.session != scope: return fail()
		var v: Dictionary = called.get("value",{})
		var valid: bool = called.ok and v.get("kind") in ["allowed","blocked","failed"] and N.integer(v.get("revision"),1,N.MAX) and policy.reasons.has(v.get("reason")) and N.integer(v.get("cutoff"),-1,N.MAX)
		if valid and v.has("recovery"):
			valid = v.recovery is Dictionary
			if valid:
				for key in v.recovery:
					if not restrictions.has(key) or typeof(v.recovery[key]) != TYPE_BOOL: valid = false; break
		if not valid or v.get("kind") == "failed":
			if declaration.required: return fail()
			if declaration.fallback == "block": blocked.append("restricted")
			continue
		if v.kind == "blocked": blocked.append(v.reason)
		if v.cutoff >= 0:
			if v.cutoff <= packet.timestamp and v.kind == "allowed": return fail()
			if cutoff < 0 or v.cutoff < cutoff: cutoff = v.cutoff
		for key in v.get("recovery",{}): restrictions[key] = restrictions[key] and v.recovery[key]
	blocked.sort_custom(func(a,b): return policy.reasons[a].priority > policy.reasons[b].priority if policy.reasons[a].priority != policy.reasons[b].priority else a < b)
	return {"ok":true,"kind":"allowed" if blocked.is_empty() else "blocked","reason":"complete" if blocked.is_empty() else blocked[0],"cutoff":cutoff,"recovery":restrictions}
func end_actions(checkpoint: bool, reroll: bool) -> Array:
	var actions: Array = []
	var sorted: Array = entries.keys(); sorted.sort()
	for purpose in ["checkpoint","reroll"]:
		if not (checkpoint if purpose == "checkpoint" else reroll): continue
		for id: String in sorted:
			if purpose in entries[id].declaration.roles: actions.append({"id":id,"purpose":purpose})
	return actions
func observe(event: String, projection: Dictionary) -> void:
	for id: String in entries.keys():
		if entries.has(id) and "observer" in entries[id].declaration.roles:
			var packet := projection.duplicate(true); packet.event = event
			call_checked(id,"rest_observe",packet) # Informational failure cannot repeat work.
func retire(session: String) -> void:
	if scope == session: entries.clear(); inventory.clear(); scope = ""; _epoch += 1

## Rebind only LOC's validated guard. No unrelated rest provider or pending
## checkpoint can be displaced by loading another location.
func switch_mechanisms(session: String, service: Dictionary) -> void:
	if _calling or session != scope: return
	entries.erase("loc-mechanisms")
	inventory = inventory.filter(func(e): return e.rest.get("id") != "loc-mechanisms")
	if not service.is_empty():
		entries["loc-mechanisms"] = {"provider":weakref(service.provider),"declaration":service.rest_participant.duplicate(true)}
		inventory.append({"role":service.role,"owner":service.owner,"due_work":false,"rest":service.rest_participant.duplicate(true)})
	_epoch += 1

func remove(owner: Object, session: String, id: String) -> bool:
	if _calling or session != scope or not entries.has(id) or entries[id].provider.get_ref() != owner: return false
	_missing_required = _missing_required or entries[id].declaration.required
	entries.erase(id); _epoch += 1
	return true

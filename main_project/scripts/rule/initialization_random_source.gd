extends "res://scripts/rule/random_source.gd"
## Revoked when the original covered entry finishes/cancels. No generator access.
var _owner: RefCounted
var _ticket: Dictionary
var _scope: String
var _permit: Callable
var _purpose: String
func _init(owner: RefCounted, ticket: Dictionary, scope: String, permit: Callable, purpose := "npc-generation") -> void:
	_owner = owner; _ticket = ticket.duplicate(true); _scope = scope; _permit = permit
	_purpose = purpose
func raw() -> Dictionary:
	var result: Dictionary = _owner.initialization_draw(_ticket,_scope,_permit,false,0,_purpose)
	if result.ok: raw_count += 1
	return result
func bounded(bound: Variant) -> Dictionary:
	var result: Dictionary = _owner.initialization_draw(_ticket,_scope,_permit,true,bound,_purpose)
	if result.ok: raw_count += result.raw_requests; logical_count += 1
	return result

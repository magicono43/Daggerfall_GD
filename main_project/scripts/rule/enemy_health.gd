extends RefCounted
## RULE-019 numeric construction. NPC owns the returned partial/settled state.
## No source, scope, actor, operation history or implicit randomness lives here.
const N = preload("res://scripts/data/actor_input_formats.gd")
const MAX_LEVEL := 4096
const MAX_HP := 1000000
const MAX_HEALTH := 1000000000

static func reason(profile: Variant) -> String:
	if not profile is Dictionary: return "Explicit health profile required."
	match profile.get("mode"):
		"class":
			if profile.size() != 3 or not N.integer(profile.get("level"),1,MAX_LEVEL) or not N.integer(profile.get("hp_per_level"),1,MAX_HP): return "Unsupported class level/HP/work domain."
			if 10+int(profile.level)*int(profile.hp_per_level) > MAX_HEALTH: return "Class maximum health exceeds supported domain."
		"monster":
			if profile.size() != 3 or not N.integer(profile.get("minimum"),1,MAX_HEALTH) or not N.integer(profile.get("maximum"),1,MAX_HEALTH) or profile.minimum > profile.maximum: return "Positive ordered monster health bounds required."
		_: return "Unsupported health construction policy."
	return ""

static func begin(profile: Dictionary) -> Dictionary:
	var invalid := reason(profile)
	if not invalid.is_empty(): return {"ok":false,"kind":"invalid_health","reason":invalid}
	return {"ok":true,"state":{"schema":"enemy-health-v1","profile":profile.duplicate(true),"rolls":[],"total":10 if profile.mode == "class" else 0,"settled":false}}

## Exactly one logical draw per call, including singleton ranges. A failed
## source leaves the caller's prior state intact. Retain each successful state
## before any external callback; retries continue from that state.
static func step(state: Dictionary, source: RefCounted) -> Dictionary:
	if not valid_state(state): return {"ok":false,"kind":"invalid_health_state"}
	if state.settled: return {"ok":true,"state":state.duplicate(true),"unchanged":true}
	if source == null or not source.has_method("bounded"): return {"ok":false,"kind":"source_unavailable"}
	var p: Dictionary = state.profile
	var lower: int = 1 if p.mode == "class" else int(p.minimum)
	var width: int = int(p.hp_per_level) if p.mode == "class" else int(p.maximum)-lower+1
	var draw: Variant = source.bounded(width)
	if not draw is Dictionary or draw.get("ok") != true: return {"ok":false,"kind":"source_unavailable"}
	if not N.integer(draw.get("value"),0,width-1): return {"ok":false,"kind":"invalid_random_result"}
	var next := state.duplicate(true)
	var roll := lower+int(draw.value)
	next.rolls.append(roll)
	next.total += roll
	next.settled = next.rolls.size() == (int(p.level) if p.mode == "class" else 1)
	return {"ok":true,"state":next}

## Current assigned maximum, without a completed roll tree.
static func valid_assignment(value: Variant, level: int, profile: Dictionary) -> bool:
	if not value is Dictionary or value.size() != 2 or value.get("schema") != "enemy-health-assigned-v1" or not N.integer(value.get("total"),1,MAX_HEALTH): return false
	return (value.total >= 10+level and value.total <= 10+level*int(profile.hp_per_level)) if profile.mode == "class" else (value.total >= profile.minimum and value.total <= profile.maximum)

static func valid_state(state: Variant) -> bool:
	if not state is Dictionary or state.size() != 5 or state.get("schema") != "enemy-health-v1" or not reason(state.get("profile")).is_empty() or not state.get("rolls") is Array or typeof(state.get("settled")) != TYPE_BOOL: return false
	var p: Dictionary = state.profile
	var count: int = int(p.level) if p.mode == "class" else 1
	if state.rolls.size() > count: return false
	var total := 10 if p.mode == "class" else 0
	for roll in state.rolls:
		if not N.integer(roll,1 if p.mode == "class" else int(p.minimum),int(p.hp_per_level) if p.mode == "class" else int(p.maximum)): return false
		total += int(roll)
	return N.integer(state.get("total"),0,MAX_HEALTH) and state.total == total and state.settled == (state.rolls.size() == count)

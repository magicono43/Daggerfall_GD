extends RefCounted
## RULE-020. The caller has already captured the eligible minute and context.
## Even probabilities zero and one spend exactly one bounded logical draw.
static func gate(source: RefCounted, policy: Dictionary) -> Dictionary:
	var roll: Dictionary = source.bounded(int(policy.denominator))
	if not roll.ok: return roll
	return {"ok":true,"roll":roll.value,"passed":roll.value < int(policy.numerator)}

## DFU RandomEncounters.ChooseRandomEnemy uses inclusive zero-based level
## windows. Keep repeated entries as weights and preserve unavailable positions.
static func candidates(table: Array, level: int, roll: int) -> Array:
	var low := level-3
	var high := level+3
	if roll > 80:
		low = 0
		high = level+1
		if roll > 95: high = level+2 if level <= 5 else table.size()-1
	if low < 0:
		low = 0
		high = 5
	if high >= table.size():
		high = table.size()-1
		low = maxi(0,high-5)
	var result := []
	for i in range(low,high+1):
		if table[i] != "": result.append(table[i])
	return result

static func select(source: RefCounted, table: Array, level: int) -> Dictionary:
	var roll: Dictionary = source.bounded(100)
	if not roll.ok: return roll
	var choices := candidates(table,level,int(roll.value)+1)
	if choices.is_empty(): return {"ok":true,"archetype":""}
	var pick: Dictionary = source.bounded(choices.size())
	if not pick.ok: return pick
	return {"ok":true,"archetype":choices[pick.value]}

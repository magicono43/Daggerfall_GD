extends RefCounted
## Dry random markers only. DFU 1.1.1 RDBLayout, Copyright Daggerfall
## Workshop, MIT (DFU_LICENSE.txt). Both ends of each window are inclusive.
const Random = preload("res://scripts/rule/classic_random.gd")
const COLUMNS := 20
const SLOTS := 256

static func classic_range(level: int, percentile: int) -> Vector2i:
	var low := level-3
	var high := level+3
	if percentile > 80:
		low = 0
		high = level+2 if percentile > 95 and level <= 5 else level+1
	if low < 0: return Vector2i(0,5)
	if high > 19: return Vector2i(14,19)
	return Vector2i(low,high)

static func alternate_range(level: int) -> Vector2i:
	var base := int(COLUMNS*clampf(level/20.0,0.0,1.0))
	return Vector2i(maxi(0,base-4),mini(19,base+4))

static func fallback_slot(source: RefCounted) -> Dictionary:
	var roll: Dictionary = source.bounded(6)
	if not roll.ok: return roll
	return {"ok":true,"value":int(roll.value)+1}

## DFU reseeds each block identically. Share the one local result across the
## visit's placements. Slot zero is generated even though flag zero uses 1..6.
static func classic_columns(location_id: int, level: int) -> PackedByteArray:
	var rng := Random.create(location_id)
	var columns := PackedByteArray()
	columns.resize(SLOTS)
	for i in SLOTS:
		var bounds := classic_range(level,rng.range_value(1,100,true).value)
		columns[i] = rng.range_value(bounds.x,bounds.y,true).value
	return columns

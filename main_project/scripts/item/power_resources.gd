extends RefCounted
## ITEM's per-unit resources are unsigned 31-bit integers. Split the absolute
## calendar deadline into days and milliseconds within the day. Nothing runs
## on idle frames or on re-equipping. The member index is signature-bound.
const Numbers = preload("res://scripts/magic/definitions.gd")
const DAY := 86400000
const LIMIT := 2147483647 * DAY

static func validate(rule: Variant) -> bool:
	return Numbers.keys(rule,["maximum","debit","minutes"]) and Numbers.N.integer(rule.maximum,1,1000000) and Numbers.N.integer(rule.debit,1,int(rule.maximum)) and Numbers.N.integer(rule.minutes,0,10080)

static func initialize(p: Dictionary, resources: Dictionary) -> void:
	for i in p.powers.size():
		if not p.powers[i].has("charges"): continue
		resources["charges-"+str(i)] = p.powers[i].charges.maximum
		resources["ready-day-"+str(i)] = 0
		resources["ready-ms-"+str(i)] = 0

static func deadline(resources: Dictionary, i: int) -> int:
	return int(resources["ready-day-"+str(i)])*DAY+int(resources["ready-ms-"+str(i)])

static func valid(p: Dictionary, resources: Dictionary) -> bool:
	for i in p.powers.size():
		if not p.powers[i].has("charges"): continue
		var rule: Dictionary = p.powers[i].charges
		var count: Variant = resources.get("charges-"+str(i))
		if not Numbers.N.integer(count,0,rule.maximum) or (int(rule.maximum)-int(count))%int(rule.debit)!=0: return false
		if not Numbers.N.integer(resources.get("ready-day-"+str(i)),0,2147483646) or not Numbers.N.integer(resources.get("ready-ms-"+str(i)),0,DAY-1): return false
		if (deadline(resources,i)>0)!=(count<rule.maximum and rule.minutes>0): return false
	for key: String in resources:
		if not is_resource(key): continue
		var i := int(key.get_slice("-",key.get_slice_count("-")-1))
		if i<0 or i>=p.powers.size() or not p.powers[i].has("charges") or key not in ["charges-"+str(i),"ready-ms-"+str(i),"ready-day-"+str(i)]: return false
	return true

static func is_resource(key: String) -> bool:
	return key.begins_with("charges-") or key.begins_with("ready-")

## Native link validation follows the ordinary record/shape check. A
## completed debit can only have been made at or before the saved clock.
static func valid_at(p: Dictionary, resources: Dictionary, now: int) -> bool:
	for i in p.powers.size():
		if not p.powers[i].has("charges"): continue
		if deadline(resources,i)-now>int(p.powers[i].charges.minutes)*60000: return false
	return true

static func available(record: Dictionary, power: Dictionary, i: int, now: int) -> bool:
	if not power.has("charges"): return true
	var r: Dictionary = record.state.resources
	return r["charges-"+str(i)]>=power.charges.debit and now>=deadline(r,i) and now<LIMIT-int(power.charges.minutes)*60000

static func debit(record: Dictionary, power: Dictionary, i: int, now: int) -> bool:
	if not available(record,power,i,now): return false
	if power.has("charges"):
		var r: Dictionary = record.state.resources
		var end: int = now+int(power.charges.minutes)*60000 if power.charges.minutes>0 else 0
		r["charges-"+str(i)] -= int(power.charges.debit)
		r["ready-day-"+str(i)] = end/DAY
		r["ready-ms-"+str(i)] = end%DAY
	return true

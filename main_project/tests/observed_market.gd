extends "res://scripts/econ/market.gd"
## Only transport faults and observations. Production code owns every roll.
var failure := 0
var checks := []
var trace := []
var lost := false
var dropped := false
var powers_match := true

func assign(req: Dictionary) -> Dictionary:
	var politics: RefCounted = _core.get_ref().factions.politics
	powers_match = powers_match and politics.power[req.province]==req.power and politics.power[req.merchant]==req.merchant_power and politics.revision==req.revision
	var reply := super.assign(req)
	if reply.is_empty(): return {}
	trace.append([req.at,req.index,req.region,req.power,req.merchant_power,req.revision,req.previous,reply.value])
	if req.at==failure and req.index==1 and not lost:
		lost = true
		return {}
	return reply

func outcome(req: Dictionary) -> Dictionary:
	var c: RefCounted = _core.get_ref()
	var view: Dictionary = c.factions.regional(req.session,req.region)
	checks.append(c.calendar.pending() and c.factions.capture_blocked() and not view.market.ready and view.market.value==req.previous and not c.gates.gameplay_input() and req.revision==view.revision and c.factions.politics.diplomacy>req.at)
	return super.outcome(req)

func release(req: Dictionary) -> Dictionary:
	var reply := super.release(req)
	if lost and not dropped:
		dropped = true
		return {}
	return reply

func released(req: Dictionary) -> Dictionary:
	if dropped and checks.size()==1: checks.append(held.is_empty() and req.at==failure and req.index==1)
	return super.released(req)

extends "res://tests/m2_activity_cases.gd"
var consequence_stage := ""
func run(h: Control, fixture: Dictionary) -> Dictionary:
	consequence_stage = fixture.stage
	var selected := fixture.duplicate(true)
	selected.stage = "activity-reader" if consequence_stage == "consequences-reader" else "activity-writer"
	var r: Dictionary = await super.run(h,selected)
	r.stage = consequence_stage
	return r
func before_encounter() -> Dictionary: return {}
func encounter_probe(opponent: String) -> bool:
	var handled: bool = await super.encounter_probe(opponent)
	check_settled()
	return handled
func check_settled() -> void:
	for name in ["_attacks","_targets","_issued","_costs","_practice","_wear_issued","_impulse_issued","_cue_results"]:
		check("completed physical work released "+name,0,core.physical.get(name).size())
	check("completed player attacks released",0,core.player_combat._receipts.size())
	check("completed enemy attacks released",0,core.combat._outcomes.size())
	check("retaliation delivery receipts released",0,core.sensing._outcomes.size())
	check("knockback delivery receipts released",0,core.movement._impulse_receipts.size())
	for id: String in core.actors._actors:
		var record: Dictionary = core.actors._actors[id].record
		check("completed CHAR attacks released "+id,0,record.get("combat",{}).get("attacks",{}).size())
		check("acknowledged health receipts released "+id,0,record.get("vitals",{}).get("receipt_count",0))
	check("air snapshot has no landing history",false,shell.placement.air.snapshot().has("outcomes"))
	var saved: Dictionary = melee_snapshot()
	check("physical save uses current state schema","physical-native-v2",saved.rules.payload.owners.physical.schema)
	check("player save uses current state schema","player-attacks-native-v2",saved.rules.payload.owners.player.schema)
	for key in ["attacks","targets","issued","costs","practice","wear","cues","impulses"]:
		check("physical save contains no "+key,false,saved.rules.payload.owners.physical.has(key))
	for key in ["receipts","transitions","active"]:
		check("player save contains no "+key,false,saved.rules.payload.owners.player.has(key))
	var bad: Dictionary = saved.rules.payload.owners.physical.duplicate(true)
	bad["targets"] = {}
	check("native physical format rejects history fields",false,core.physical.native_validate(bad).ok)

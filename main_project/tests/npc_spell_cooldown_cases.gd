extends SceneTree
## Small owner check. The room and native courses exercise real providers.
const Tactics = preload("res://scripts/data/npc_spellcasting.gd")
const Combat = preload("res://scripts/combat/enemy_attacks.gd")
const NPC = preload("res://scripts/npc/spellcasting.gd")
const Magic = preload("res://scripts/magic/casting.gd")

var checks := 0
var failures := []

func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":expected,"actual":actual})

func _init() -> void:
	var adapter := Tactics.new()
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
	check("stock tactics","",adapter.validate_record("stock-caster",policy))
	check("shared routes",["close","self"],policy.melee_cooldown)
	check("ranged odds unaffected",40,int(policy.ranged.odds.denominator))
	check("area self uses close","close",NPC._category("area-self"))
	check("area at range uses ranged","ranged",NPC._category("area-range"))
	for value: Variant in [["self"],["close"],[],["self","close"]]:
		policy.melee_cooldown = value
		check("supported membership "+str(value),"",adapter.validate_record("other",policy))
	for value: Variant in [null,1,true,"self",["self","self"],["area-self"],["ranged"],["bow"],["melee"],[1]]:
		policy.melee_cooldown = value
		check("reject "+str(value),false,adapter.validate_record("other",policy).is_empty())
	policy.erase("melee_cooldown")
	check("legacy full policy keeps independent odds","",adapter.validate_record("other",policy))
	var attack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
	var context := {"level":1,"adjustment":0}
	for adjustment in [-900,-450,0,450,900]:
		context.adjustment = adjustment
		var expected := roundi((2250.0+450+adjustment)*1e9/980.0)-12500000
		check("level one reflex "+str(adjustment),expected,Combat._remaining_after_start(attack,context,750,12500000))
	context.level = 100
	check("zero interval clamps",0,Combat._remaining_after_start(attack,context,0,1))
	attack.interval_min = 400
	attack.level_factor = 0
	attack.interval_divisor = 1000
	context.adjustment = 0
	check("override and fractional remainder",387500000,Combat._remaining_after_start(attack,context,0,12500000))
	print(JSON.stringify({"suite":"npc-spell-cooldown","checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

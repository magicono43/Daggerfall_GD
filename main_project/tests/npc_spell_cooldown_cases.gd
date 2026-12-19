extends SceneTree
## Small owner check. The room and native courses exercise real providers.
const Tactics = preload("res://scripts/data/npc_spellcasting.gd")
const Combat = preload("res://scripts/combat/enemy_attacks.gd")
const NPC = preload("res://scripts/npc/spellcasting.gd")
const Magic = preload("res://scripts/magic/casting.gd")
const Definitions = preload("res://scripts/magic/definitions.gd")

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
	check_lanes()
	check_providers()
	print(JSON.stringify({"suite":"npc-spell-cooldown","checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

func check_lanes() -> void:
	var pose := {"position":Vector3(0,0,5),"shape":{"height":1.8,"radius":0.3}}
	var direct := Vector3(0,0,10)
	var predicted := Vector3(4,0,10)
	check("blocker on current lane during lead",true,NPC._crosses_lane(pose,Vector3.ZERO,predicted,direct,true,0.45))
	pose.position = Vector3(2,0,5)
	check("blocker on predicted lane",true,NPC._crosses_lane(pose,Vector3.ZERO,predicted,direct,true,0.45))
	check("off-lane body",false,NPC._crosses_lane(pose,Vector3.ZERO,direct,direct,false,0.45))
	check("larger authored projectile reaches same body",true,NPC._crosses_lane(pose,Vector3.ZERO,direct,direct,false,1.8))
	pose.position = Vector3.ZERO
	check("initial overlap",true,NPC._crosses_lane(pose,Vector3.ZERO,direct,direct,false,0.45))

func check_providers() -> void:
	# Isolated adapter. Never unregister a live package from the real game.
	var adapter := Definitions.new()
	var provider: RefCounted = RefCounted.new()
	adapter._ticket = 7
	adapter._providers = {"review.one":{"owner":weakref(provider),"version":"1.0.0"}}
	adapter._index = {"summaries":{"review-spell":{"ok":true,"fingerprint":"a","requirements":{"review.one":"1.0.0"}}}}
	var request := {"op":"check-book","fingerprints":{"review-spell":"a"}}
	check("live book",true,adapter.point_query(7,request).ok)
	check("stale publication rejected","unpublished_magic",adapter.point_query(6,request).get("kind"))
	request.fingerprints["review-spell"] = "b"
	check("replacement fingerprint rejected","incompatible_spell",adapter.point_query(7,request).get("kind"))
	request.fingerprints["review-spell"] = "a"
	provider = null
	check("expired provider rejected on same ticket","unavailable_provider",adapter.point_query(7,request).get("kind"))

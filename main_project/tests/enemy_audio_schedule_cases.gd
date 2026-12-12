extends SceneTree
const Schedule = preload("res://scripts/av/enemy_audio_schedule.gd")
var checks := []
var failures := []
func check(label: String, expected: Variant, actual: Variant) -> void:
	checks.append({"scenario":label,"expected":expected,"actual":actual})
	if expected != actual: failures.append(label)
func _initialize() -> void:
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/enemy_audio.json")).entries.filter(func(e: Dictionary): return e.id == "classic-15-male")[0].value.audio
	var rng := RandomNumberGenerator.new(); rng.seed = 8021208
	var state := Schedule.initial(policy,rng,"player","restored-attack")
	check("fresh attract delay stays within source interval",true,state.remaining_ns >= 3000000000 and state.remaining_ns <= 9000000000)
	check("hydrated current attack is silent",[],Schedule.advance(policy,state,0,true,false,"player","restored-attack",rng))
	state.remaining_ns = 3000000000
	check("idle attract waits for its deadline",[],Schedule.advance(policy,state,2999999999,true,false,"","",rng))
	var cue := Schedule.advance(policy,state,1,true,false,"","",rng)
	check("stationary unalerted skeleton makes one timed cue",1,cue.size())
	check("idle cue uses source move or bark",true,cue[0] in ["move","bark"])
	state.remaining_ns = 3000000000
	check("distant enemy advances timer without sounding",[],Schedule.advance(policy,state,10000000000,false,false,"","",rng))
	check("outside-radius expired timer is bounded",0,state.remaining_ns)
	check("approaching listener receives due idle cue",1,Schedule.advance(policy,state,0,true,false,"","",rng).size())
	var attacks := 0
	for index in 128:
		state.remaining_ns = 9000000000
		var id := "attack-"+str(index)
		var emitted := Schedule.advance(policy,state,0,true,false,"player",id,rng)
		if "attack" in emitted: attacks += 1
		var entropy: int = rng.state
		check("same active attempt never rerolls "+str(index),[],Schedule.advance(policy,state,0,true,false,"player",id,rng))
		check("same attempt preserves cosmetic RNG "+str(index),entropy,rng.state)
	check("chance admits and omits attacks",true,attacks > 32 and attacks < 96)
	var kinds := {"move":0,"bark":0}
	for index in 128:
		state.remaining_ns = 0
		cue = Schedule.advance(policy,state,0,true,false,"","",rng)
		kinds[cue[0]] += 1
	check("source idle mixture includes movement and favored bark",true,kinds.move > 0 and kinds.bark > kinds.move)
	var human: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/enemy_audio.json")).entries.filter(func(e: Dictionary): return e.id == "classic-138-male")[0].value.audio
	state = Schedule.initial(human,rng,"","")
	for index in 8: check("stock human stays silent walking or idle "+str(index),[],Schedule.advance(human,state,9000000000,true,index%2 == 0,"player","",rng))
	var human_attacks := 0
	for index in 128:
		if "attack" in Schedule.advance(human,state,0,true,false,"player","attack-"+str(index),rng): human_attacks += 1
	check("human combat grunt is occasional rather than a movement cue",true,human_attacks > 0 and human_attacks < 64)
	human.move = 243; human.bark = 244; human.attack = 245; human.attack_chance = {"numerator":1,"denominator":1}
	state = Schedule.initial(human,rng,"",""); state.remaining_ns = 0
	check("human voices can be enabled explicitly by data",["bark","move","attack"],Schedule.advance(human,state,0,true,true,"player","one",rng))
	var legacy := policy.duplicate(true); legacy.erase("attract"); legacy.erase("attack_chance")
	state = Schedule.initial(legacy,rng,"",""); state.remaining_ns = 0
	check("existing authored legacy schedule remains available",["bark","move","attack"],Schedule.advance(legacy,state,0,true,true,"player","one",rng))
	check("legacy defaults",{"radius_squared":0.0,"target":true,"attack":true},Schedule.needs(legacy))
	legacy.bark = -1; legacy.attack = -1
	check("silent edges need neither owner",{"radius_squared":0.0,"target":false,"attack":false},Schedule.needs(legacy))
	policy.attack_chance.numerator = 0
	check("zero chance needs no attack read",false,Schedule.needs(policy).attack)
	check("timed bark needs no target",false,Schedule.needs(policy).target)
	print(JSON.stringify({"suite":"enemy-audio-schedule","ok":failures.is_empty(),"count":checks.size(),"checks":checks,"failures":failures,"attack_cues":attacks,"human_attack_cues":human_attacks,"idle_kinds":kinds}))
	quit(0 if failures.is_empty() else 1)

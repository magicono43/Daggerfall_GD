extends "res://tests/ph_human_combat_cases.gd"
## DATA-only mod. Compress three strikes into one ordinary TIME update.
const Policy = preload("res://scripts/rule/enemy_melee_policy.gd")
const Data = preload("res://scripts/data/enemy_attacks.gd")
const View = preload("res://scripts/av/enemy_visuals.gd")
var custom := {"id":"fast-three","weight":1,"frame_ns":10000000,"frames":[4,5,0,0,1,2,3,4,5,0],"markers":[1,5,8]}

func before_population_prepare(_fixture: Dictionary) -> bool:
	write(host.controller.mods.root.path_join("Overrides/combo.json"),JSON.stringify({"domain":Data.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"human-blade","value":{"sequences":[custom]}}]}))
	# A stand-in with three natural rolls, still using the stock one-marker profile.
	var slots := []
	for component in ["first","second","third"]:
		slots.append({"id":component,"active":true,"range":[1,1]})
	write(host.controller.mods.root.path_join("Overrides/natural.json"),JSON.stringify({"domain":"combat.physical","path":"profiles","operation":"patch","entries":[{"id":"dungeon-rat","value":{"components":slots}}]}))
	return true

func verify_profiles() -> void:
	var data := Data.new()
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries
	var profiles := {}
	for e in entries: profiles[e.id] = e.value
	check("ordinary single contact unchanged",false,profiles.stock.has("sequences"))
	var groups := {
		"human-blade":[[130,133,134,135,136,137,138,139],["44*500","4*5001*234*50","01*234*50"],[33,33,34]],
		"human-bow":[[141,142],["34*50","01*234*5"],[50,50]],
		"human-caster":[[128,132],["01*3210","0*540","01*3210*540"],[33,33,34]],
		"orc":[[7],["4*50","012*34*50"],[50,50]],
		"orc-shaman":[[21],["0*450","01*3210*450","01*32*3210","0*45*450","01*3210"],[20,20,20,20,20]]}
	for name: String in groups:
		var group: Array = groups[name]
		var p: Dictionary = profiles[name]
		check("valid profile "+name,"",data.validate_record(name,p))
		var counts := []
		for sequence in p.sequences: counts.append(0)
		for draw in 100:
			var choice := Policy.choose(p.sequences,draw)
			counts[p.sequences.find(choice)] += 1
		check("choice distribution "+name,group[2],counts)
		for mobile in group[0]:
			for variant in (["male","female"] if mobile >= 128 else ["male"]):
				var id := "classic-"+str(mobile)+"-"+str(variant)
				var read: Dictionary = core.items.definitions.query("av.enemy-visuals","catalog",id)
				check("art "+id,true,read.ok)
				if not read.ok: continue
				var match_all := true
				for direction in read.record.value.states.attack.directions:
					var encoded := []
					for sequence in p.sequences:
						var text := ""
						for index in sequence.frames.size():
							if float(index) in sequence.markers: text += "*"
							var slot := View.frame_index(direction,"attack",0.0,{"image_slot":int(sequence.frames[index])})
							text += direction.images[slot].get_slice("-",3)
						encoded.append(text)
					if encoded != group[1]: observations.mismatch = [id,encoded,group[1]]
					match_all = match_all and encoded == group[1]
				check("all orientations match DFU "+id,true,match_all)
	for change in [{"markers":[0]},{"markers":[1,1]},{"markers":[2,1]},{"markers":[10]},{"weight":0},{"frames":[0,-1]},{"frame_ns":0},{"markers":[1.5]}]:
		var invalid: Dictionary = profiles.stock.merged({"sequences":[custom.merged(change,true)]})
		check("invalid sequence "+str(change),true,not data.validate_record("invalid",invalid).is_empty())
	check("no duplicate sequence names",true,not data.validate_record("dup",profiles.stock.merged({"sequences":[custom,custom]})).is_empty())
	check("half speed doubles captured duration",160000000,Policy.timing(profiles.stock,50,25,custom).frame_ns*8)

func windup(scope: String) -> Dictionary:
	for i in 600:
		await tick(1,1.0/120)
		var state: Dictionary = core.combat.presentation(scope,pinned)
		if state.get("active",false): return state
		if not core.gates.simulation(): break
	return {}

func population_gameplay() -> void:
	verify_profiles()
	var scope: String = core.snapshot().session
	var placement: Node = shell.placement
	placement._actor.position = PLAYER+Vector3.UP*(placement._shape.shape.height*0.5+0.01)
	placement._state.position = placement._actor.position
	pinned = core.world.population.state.sources.values().filter(func(s): return s.get("archetype") == "dungeon-thief").front().actor
	core.physical.component_settled.connect(_contact)
	var first := await windup(scope)
	check("mod chooses compressed triple","fast-three",first.get("sequence"))
	if first.is_empty(): return
	var attack: Dictionary = core.combat._states[pinned].attack
	check("one option consumes no extra RNG",false,attack.draws.has("sequence"))
	check("active save rejected","unfinished_native_enemy_attack",core.combat.native_capture().get("kind"))
	var hold: int = core.gates.acquire("combo-pause",scope,["simulation","input"])
	await tick(1,0.12)
	check("ordinary pause freezes schedule",first,core.combat.presentation(scope,pinned))
	core.gates.release(hold,"combo-pause")
	core.physical.faults.after_numeric = true
	await tick(1,0.12)
	core.physical.faults.clear()
	check("lost acknowledgement stops on first marker",true,not shell._attack_recovery_packet.is_empty() and attack.cursor == 1 and attack.pending.get("operation") == first.id)
	if shell._attack_recovery_packet.is_empty(): return
	var packet: Dictionary = shell._attack_recovery_packet.duplicate(true)
	var retry: Dictionary = shell.retry_enemy_attacks()
	check("same TIME packet resumes",true,retry.ok)
	var hits := contacts.filter(func(e): return e[3] == first.id)
	check("all crossed contacts settle once",[first.id,first.id+"-m2",first.id+"-m3"],hits.map(func(e): return e[10]))
	var after: Dictionary = core.randomness.snapshot()
	check("same interval acknowledged",true,core.combat.advance(packet).ok)
	check("no extra delivery",3,contacts.size())
	check("no replay draws",after,core.randomness.snapshot())
	check("no receipts after recovery",true,not core.combat.result(scope,first.id).ok and core.physical._targets.is_empty())
	check("released attack can save",true,core.combat.native_capture().ok)
	if not retry.ok: return
	var second := await windup(scope)
	check("next admission",true,not second.is_empty())
	if second.is_empty(): return
	await tick(1,0.02)
	check("first marker reached",1,core.combat.presentation(scope,pinned).get("markers_committed"))
	var remaining: int = core.combat._states[pinned].remaining_ns
	var cancel: Dictionary = core.combat.cancel_protected_target(core.sensing,scope,pinned,core.player_actor)
	await tick(1,0.12)
	check("protected target cancels remaining two strikes",true,cancel.ok and contacts.filter(func(e): return e[3] == second.id).size() == 1 and not core.combat.presentation(scope,pinned).get("active",false))
	check("interval retained without reroll",remaining-120000000,core.combat._states[pinned].remaining_ns)
	var thief := pinned
	place_enemy(thief,PLAYER+LANE*6.4)
	pinned = core.world.population.state.sources.values().filter(func(s): return s.get("archetype") == "dungeon-rat").front().actor
	var rat_body: Dictionary = core.enemies.placement._bodies[pinned]
	var home: Vector3 = rat_body.node.global_position-Vector3.UP*(rat_body.body.height*0.5+0.01)
	var natural := await windup(scope)
	check("natural windup has no combo",true,not natural.is_empty() and not natural.has("sequence"))
	if natural.is_empty(): return
	await tick(9,0.05)
	var rolls := contacts.filter(func(e): return e[3] == natural.id)
	check("three natural components share one marker and operation",[natural.id,natural.id,natural.id],rolls.map(func(e): return e[10]))
	place_enemy(pinned,home)
	pinned = thief
	# Keep pressure on the same target through a real lethal contact.
	for i in 900:
		await tick(1,0.1)
		if not core.gates.simulation(): break
	check("death closes combat without stale decision",true,core.snapshot().status == "dead" and shell._attack_recovery_packet.is_empty() and core.physical._targets.is_empty())
	core.physical.component_settled.disconnect(_contact)
	observations.combo = {"contacts":contacts,"message":shell.message,"retry":retry,"status":core.snapshot().status}
	pinned = ""

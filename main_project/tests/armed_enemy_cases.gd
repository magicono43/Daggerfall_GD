extends RefCounted
## Single-contact controls. Only the combat stream during the marker step
## is scripted. Geometry, publication, equipment, formula and HP owners are real.
const Rule = preload("res://scripts/rule/physical_hit.gd")
const KITS := {"bare":0,"weak":114,"tie":113,"strong":118,"iron":118,"thief":118,"hands":0,"centaur":124,"rat":0}

class Rolls extends "res://scripts/rule/random_source.gd":
	var values := []
	var bounds := []
	func bounded(bound: Variant) -> Dictionary:
		bounds.append(bound)
		logical_count += 1
		var value: int = values.pop_front() if not values.is_empty() else 0
		raw_count += 1
		return {"ok":value < bound,"value":value,"raw_requests":1}

func configure(t, root: String) -> void:
	# Undo the old player's 12-point dagger and guaranteed gate. Keep the
	# fixture's controlled providers and single-marker course geometry.
	var patch := {"domain":"combat.physical","path":"profiles","operation":"patch","entries":[
		{"id":"dfu-item-114","value":{"range":[1,4]}},{"id":"course-humanoid","value":{"minimum_rank":1}},
		{"id":"dungeon-rat","value":{"strike":"none"}}]}
	t.write(root.path_join("physical.json"),JSON.stringify(patch))
	var identity: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/char/identity.json")).entries[0].value
	var reflex: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("reflex.json")))
	reflex.entries[0].value.reflexes = identity.reflexes
	t.write(root.path_join("reflex.json"),JSON.stringify(reflex))
	var path := root.path_join("settlement-archetypes.json")
	var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var rows: Array = definitions.entries
	var base: Dictionary = rows.filter(func(e): return e.id == "settlement-ordinary")[0].value
	var loadout: Dictionary = rows.filter(func(e): return e.id == "settlement-loadout")[0].value
	var models := {}
	for file in ["dungeon_enemies","stronghold"]:
		for entry in JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/"+file+".json")).entries:
			if entry.value.kind == "archetype": models[entry.id] = entry.value
	for id: String in KITS:
		var model := "dungeon-"+str({"hands":"thief","thief":"thief","centaur":"centaur","rat":"rat"}.get(id,"orc"))
		var actor := base.duplicate(true)
		var reference: Dictionary = models[model]
		for field in ["attributes","setup","level","health","policy","base_armor","physical"]:
			actor[field] = reference[field]
		if model == "dungeon-orc":
			actor.health = {"mode":"monster","minimum":31,"maximum":31}
		if KITS[id] != 0:
			actor.loadout = "kit-"+id
			var kit := loadout.duplicate(true)
			kit.entries[0].profile = "dfu-item-"+str(KITS[id])
			if id == "iron": kit.entries[0].parameters.material = "iron"
			rows.append({"id":actor.loadout,"value":kit})
		rows.append({"id":"settlement-"+id,"value":actor})
		for row in rows:
			if row.value.kind == "slot": row.value.archetypes.append("settlement-"+id)
	t.write(path,JSON.stringify(definitions))

func exercise(t, shell: Control) -> void:
	t.physical.component_settled.connect(t.on_component)
	t.motion_facts.source_index = 1
	t.observations.strikes = {}
	for preference in ["stronger-average","natural","weapon"]:
		t.check("inactive first "+preference,false,Rule.prefer_natural([1,4],[99,99],false,preference).natural)
		t.check("absent first "+preference,false,Rule.prefer_natural([1,4],[],false,preference).natural)
	# Values are zero-based. Body, optional gate, critical, accuracy, damage.
	for row in [
		["bare","monster",[1,6],0,[0,0,99,0,5],6],
		["weak","monster",[1,6],0,[0,0,99,0,5],6],
		["tie","weapon",[1,6],8,[0,99,0,5],14],
		["strong","weapon",[1,12],8,[0,99,0,0],9],
		["strong","weapon",[1,12],8,[0,0,0,11],20],
		["strong","weapon",[1,12],8,[0,99,99],0,"miss"],
		["bare","monster",[1,6],0,[0,99],0,"gate-failed"],
		["iron","weapon",[1,12],8,[],0,"ineffective"],
		["thief","weapon",[1,12],-1,[0,99,0,11],11],
		["hands","humanoid",[4,8],0,[0,99,0,4],8],
		["centaur","monster",[5,15],0,[0,0,99,0,10],15],
		["rat","monster",[1,4],0,[0,0,99,0,3],4]]:
		if not await strike(t,shell,row): return
	for phase in ["prevented","dead"]:
		t.effects.prevention = "success" if phase == "prevented" else "none"
		t.check("leave five HP "+phase,true,t.effects.apply("player","damage","health",26).ok)
		t.release_effect_requests()
		if not await strike(t,shell,["strong","weapon",[1,12],8,[0,99,0,0],9],phase): return
	t.observations.armed_completed = true

func strike(t, shell: Control, row: Array, phase := "") -> bool:
	var label := str(row[0])+" "+str(row[5])+" "+str(row[4])+phase
	var actor: Dictionary = t.spawn(row[0])
	t.check("spawn "+label,true,actor.ok)
	if not actor.ok:
		t.observations.failure = actor
		return false
	await shell.get_tree().physics_frame
	await shell.get_tree().physics_frame
	t.received.clear()
	t.controlled.enemy_enabled = true
	var active := {}
	for i in 100:
		var result: Dictionary = t.update_enemy()
		if not result.ok:
			t.observations.failure = result
			break
		active = t.core.combat._states.get(actor.actor,{}).get("attack",{})
		if not active.is_empty(): break
	t.check("windup "+label,weapon_or_natural(row[1]),active.get("intent",{}).get("source",{}).get("kind"))
	if active.is_empty(): return false
	var before: int = t.health("player")
	var stream: Dictionary = t.core.randomness._active.sources
	var original: RefCounted = stream.combat
	var fixed := Rolls.new()
	fixed.values = row[4].duplicate()
	stream.combat = fixed
	var result: Dictionary = t.update_enemy(800000000)
	stream.combat = original
	t.controlled.enemy_enabled = false
	t.check("single delivery "+label,[true,1],[result.ok,t.received.size()])
	if not result.ok or t.received.size() != 1:
		t.observations.failure = result
		return false
	var e: Dictionary = t.received[0]
	var c: Dictionary = e.component
	var n: Dictionary = c.numeric
	var after: int = t.health("player")
	t.observations.strikes[label] = {"before":before,"after":after,"bounds":fixed.bounds,"event":e}
	t.check("route "+label,[row[1],row[2],row[3],0,0],[n.input.route,n.input.range,n.input.strength,n.input.supplied_damage,n.input.backstab])
	t.check("draws "+label,row[4],n.draws.values())
	t.check("no extra draws "+label,row[4].size(),fixed.bounds.size())
	var applied := mini(before,row[5])
	t.check("result "+label,[row[6] if row.size() > 6 else "positive",row[5],row[5],applied,applied],[c.kind,c.D0,c.Dp,c.actual_loss,before-after+c.restored])
	if not phase.is_empty():
		t.check("lethal "+label,[5,phase,phase == "dead",phase == "prevented"],[before,c.physical.phase,c.death,after > 0])
	t.check("weapon hooks "+label,row[1] == "weapon" and c.kind == "positive",n.hooks.has("combat.weapon-damage"))
	t.check("wear eligibility "+label,int(row[1] == "weapon" and c.D0 > 0),c.outcomes.wear.get("results",[]).size())
	t.check("no hidden dose "+label,false,c.outcomes.payload.has("spent"))
	t.check("released "+label,true,t.physical._targets.is_empty() and t.physical._issued.is_empty() and t.core.items.condition._combat_requests.is_empty())
	if phase == "dead": return true
	t.clear_actors()
	t.check("restore fixed defender "+label,true,t.effects.apply("player","heal","health",1000000).ok)
	t.release_effect_requests()
	return true

static func weapon_or_natural(route: String) -> String:
	return "weapon" if route == "weapon" else "natural"

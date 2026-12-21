extends RefCounted
## PH-08/16. Independent DFU and external career expectations.
const Archetypes = preload("res://scripts/data/enemy_archetypes.gd")
const Timeline = preload("res://scripts/rule/enemy_melee_policy.gd")
const Hit = preload("res://scripts/rule/physical_hit.gd")
const Lane = preload("res://tests/ph_stronghold_cases.gd")
# Mobile, team, language, weight, Speed, raw armor, fixed level (0 = player),
# HP range or class die, attack, table, map chance, move sound (-1 = human).
const TYPES := {
	"knight":[145,"knights-and-mages","etiquette",350,45,12,0,[18],"human-warrior","T",1,-1],
	"barbarian":[143,"criminals","etiquette",350,50,12,0,[25],"human-warrior","T",0,-1],
	"centaur":[8,"centaurs","centaurian",1200,70,6,5,[14,46],"centaur","C",1,139],
	"orc-warlord":[24,"orcs","orcish",700,50,0,16,[20,90],"orc-warlord","T",2,186],
	"spellsword":[129,"knights-and-mages","etiquette",350,45,12,0,[12],"spellsword","P",1,-1],
	"wraith":[23,"undead","none",0,85,0,15,[30,90],"wraith","I",1,183],
	"vampire":[28,"undead","etiquette",400,100,-2,19,[28,154],"vampire","Q",3,198]
}
const TIERS := [[15,19],[20,21,29],[5,6,20,23,29],[7,46],[7,9,13,57,62],[7,9,13,32,57],[7,9,13,27,29,32,57]]
const WINDOWS := {
	"human-warrior":[[33,"012345",[2]],[33,"553210",[3]],[34,"0012210",[3]]],
	"centaur":[[50,"01112332112334",[5,10]],[50,"01112334",[5]]],
	"orc-warlord":[[33,"450",[1]],[33,"0123350450",[2,8]],[34,"012345",[2,5]]],
	"spellsword":[[33,"543210",[3]],[33,"012210",[2]],[34,"012345",[2]]],
	"wraith":[[100,"0123",[3]]],"vampire":[[100,"012345",[4]]]
}

static func grants(kind: String, level: int) -> Array:
	var ids: Array = {"vampire":[47],"wraith":[26,29]}.get(kind,[])
	if kind == "spellsword": ids = TIERS[mini(floori(level/3.0),6)]
	return ids.map(func(n): return "classic-spell-%03d" % n)

static func sources(t: RefCounted) -> void:
	var extractor := preload("res://tools/build_enemy_visual_catalog.gd")
	var source := "ID = 24, PrimaryAttackAnimFrames3 = new int[] { 0, 1, -1, 2, 3, 4 -1, 5, 0, 4, -1, 5, 0 }"
	t.check("C# subtraction and two contacts",[0,1,-1,2,3,3,5,0,4,-1,5,0],extractor.sequence(source,"PrimaryAttackAnimFrames3"))
	t.check("authored integer preserved",41,extractor.sequence(source.replace("4 -1","41"),"PrimaryAttackAnimFrames3")[5])
	var reg: RefCounted = t.host.controller.providers.definitions
	var art := preload("res://scripts/av/enemy_visual_resources.gd").new()
	art.definitions = reg
	art.classic = t.host.controller.providers.classic
	for kind: String in TYPES:
		var x: Array = TYPES[kind]
		var id := "dungeon-"+kind
		var a: Dictionary = reg.query("npc.archetypes","catalog",id).record.value
		var b: Dictionary = reg.query("npc.archetypes","catalog",a.body).record.value
		var key: String = "class-%02d" % (x[0]-128) if x[6] == 0 else "enemy-%03d" % x[0]
		var career: Dictionary = reg.query("actor.inputs","catalog",key).record.value
		t.check(key+" bytes",career.input.sha256,a.provenance.career_sha256)
		var attributes := []
		for attr in ["strength","intelligence","willpower","agility","endurance","personality","speed","luck"]: attributes.append(int(a.attributes[attr]))
		t.check(key+" attributes",career.data.attributes.map(func(n): return int(n)),attributes)
		t.check(id+" resolved",x.slice(1,6),[a.team,b.language,int(b.base_weight_classic),int(a.attributes.speed),int(a.base_armor)])
		t.check(id+" health",x[7],[int(a.health.hp_per_level)] if x[6] == 0 else [int(a.health.minimum),int(a.health.maximum)])
		if x[6] == 0: t.check(id+" class die",int(career.data.hit_points_per_level),int(a.health.hp_per_level))
		for level in range(1,26):
			t.check(id+" grants at "+str(level),grants(kind,level),Archetypes.spells_at(a,level))
		var loot: Dictionary = reg.query("item.loot","catalog",id+"-loot").record.value
		var table: Dictionary = reg.query("item.loot","catalog",loot.table).record.value
		t.check(id+" table and supplements",[{"T":"project-t-ordinary","C":"project-c-ordinary"}.get(x[9],x[9]),[x[10],3,2]],[table.classic_key,loot.stages.map(func(s): return int(s.chance))])
		if x[9] == "I": t.check("empty gold and special pools",true,table.gold.map(func(n): return int(n)) == [0,0] and table.chances.MI == 2 and table.chances.RL == 5)
		if x[9] == "P": t.check("books",10,int(table.chances.BK))
		if x[9] == "Q": t.check("clothes",35,int(table.chances.CL))
		var policy: Dictionary = reg.query("combat.enemy-attacks","profiles",x[8]).record.value
		var draw := 0
		for sequence: Array in WINDOWS[x[8]]:
			var actual := Timeline.choose(policy.sequences,draw)
			var frames := "".join(actual.frames.map(func(i): return str(int(i))))
			var times := Timeline.timing(policy,x[4],x[4],actual)
			t.check(id+" sequence "+str(draw),true,actual.weight == sequence[0] and frames == sequence[1] and actual.markers.map(func(n): return int(n)) == sequence[2] and
				Timeline.choose(policy.sequences,draw+sequence[0]-1) == actual and times.windup_ns == sequence[2][0]*100000000 and
				times.recovery_ns+times.windup_ns == frames.length()*100000000)
			draw += sequence[0]
		var profile := art.profile(a.visual)
		t.check(id+" all directions, frames and pivots decode",true,profile.ok)
		if not profile.ok: t.observations.failure = profile; return
		var states: Dictionary = profile.value.states
		var mirrors := [false,false,true,false,false,true,false,true] if kind == "wraith" else [false,false,false,false,false,true,true,true]
		t.check(id+" mirrored movement",mirrors,states.move.directions.map(func(d): return d.mirror))
		t.check(id+" distinct releases",[kind in ["knight","barbarian"],kind in ["wraith","vampire","spellsword"]],[states.has("bow"),states.has("cast")])
		audio(t,id,profile.value.audio,x[11])
		for clip in ([390] if x[11] < 0 else range(x[11],x[11]+3)):
			t.check(id+" sound "+str(clip),true,art.classic.decode_sound({"ordinal":clip}).ok)
		if x[1] == "undead":
			var model: Dictionary = reg.query("combat.physical","profiles",a.physical).record.value
			t.check(id+" silver threshold and unarmed",["ineffective","eligible","bypass",[]],
				[Hit.material("weapon",1,int(model.minimum_rank),true).kind,Hit.material("weapon",2,int(model.minimum_rank),true).kind,
				Hit.material("humanoid",null,int(model.minimum_rank),true).kind,model.weapon_rules])
		if kind == "wraith":
			var movement: Dictionary = reg.query("npc.movement","profiles",a.movement).record.value
			var force := preload("res://scripts/rule/knockback.gd")
			t.check("no invented Wraith mass","ineligible",force.propose(20,b.base_weight_classic,Vector3.RIGHT,"air",movement.knockback).kind)
			var other: Dictionary = reg.query("npc.movement","profiles","flying-doors").record.value
			t.check("other flyers still move","proposed",force.propose(20,100,Vector3.RIGHT,"air",other.knockback).kind)
			var image_id: String = profile.images.keys().front()
			var plain := art.image(image_id)
			t.check("spectral override cache separation",true,profile.value.spectral and profile.value.no_shadow and plain.texture != profile.images[image_id].texture)
			var sprite: Image = art.classic.mobile_image(278,0,0,true).resource.image
			var pixels := sprite.get_data()
			var alpha := {}
			for i in range(3,pixels.size(),4): alpha[pixels[i]] = true
			t.check("Wraith transparent background and translucent body",true,alpha.has(0) and alpha.has(180))
	t.observations.decodes = art.decodes
	recipes(t,reg)

static func audio(t: RefCounted, id: String, policy: Dictionary, move: int) -> void:
	var schedule := preload("res://scripts/av/enemy_audio_schedule.gd")
	var clips := [-1,-1,390,5] if move < 0 else [move,move+1,move+2,2]
	t.check(id+" voice and attack odds",clips,[int(policy.move),int(policy.bark),int(policy.attack),int(policy.attack_chance.denominator)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var state := schedule.initial(policy,rng,"","")
	var delay: int = state.remaining_ns
	var early := schedule.advance(policy,state,delay-1,true,true,"player","",rng)
	var due := schedule.advance(policy,state,1,true,true,"player","",rng)
	t.check(id+" attract edge",true,early.is_empty() and (due.is_empty() if move < 0 else delay >= 3000000000 and delay <= 9000000000 and due in [["move"],["bark"]]))
	var heard := 0
	var repeated := 0
	for i in 32:
		heard += schedule.advance(policy,state,0,true,false,"player",str(i),rng).size()
		repeated += schedule.advance(policy,state,0,true,false,"player",str(i),rng).size()
	t.check(id+" attack cue only on admitted edge",true,policy.attack_chance.numerator == 1 and heard > 0 and heard < 32 and repeated == 0)

# SPELLS.STD byte index, stable suffix, range, element, components, RULE-018 at 80.
const RECIPES := [
	[6,5,"self","magic",["invisibility-normal"],27],
	[7,6,"projectile","fire",["damage-health"],24],
	[8,7,"touch","shock",["damage-health"],19],
	[10,9,"self","magic",["free-action"],5],
	[14,13,"area-range","fire",["damage-health"],22],
	[16,15,"projectile","cold",["damage-health"],49],
	[20,19,"area-range","cold",["damage-health"],70],
	[22,20,"self","magic",["spell-resistance"],99],
	[23,21,"touch","magic",["silence"],76],
	[25,23,"area-self","fire",["damage-health"],42],
	[27,25,"projectile","magic",["damage-magicka"],64],
	[28,26,"projectile","magic",["silence"],114],
	[29,27,"area-self","poison",["damage-health"],50],
	[31,29,"projectile","shock",["damage-health"],37],
	[34,32,"touch","magic",["damage-magicka","paralysis"],80],
	[50,46,"touch","magic",["paralysis"],81],
	[51,47,"projectile","magic",["damage-fatigue-over-time"],58],
	[53,49,"touch","magic",["damage-fatigue-over-time"],39],
	[60,57,"self","magic",["cure-poison"],46],
	[67,62,"touch","magic",["transfer-fatigue"],63],
	[75,67,"touch","magic",["damage-fatigue-over-time"],37]
]

static func recipes(t: RefCounted, reg: RefCounted) -> void:
	t.observations.recipes = {}
	var policy: Dictionary = reg.query("magic.casting","profiles","default").record.value.value
	for row: Array in RECIPES:
		var read: Dictionary = reg.point_query("magic.definitions",{"op":"classic","legacy":row[0],"require_provider":false})
		var id := "classic-spell-%03d" % row[1]
		t.check("source identity "+id,id,read.get("id"))
		if not read.ok: continue
		var spell: Dictionary = read.spell
		var models := {}
		var skills := {}
		for e: Dictionary in spell.effects:
			models[e.effect] = reg.query("magic.casting","profiles",e.effect).record.value.value
			skills[models[e.effect].school] = 80
		var quote := preload("res://scripts/rule/spell_cost.gd").quote(spell,models,skills,policy)
		t.check("ordered effects and cost "+id,row.slice(2),[spell.target,spell.element,spell.effects.map(func(e): return e.effect),quote.get("cost")])
		if row[1] not in [25,49,67]:
			var purpose: Dictionary = reg.query("npc.spellcasting","profiles",id).record.value
			t.check(id+" AI purpose","buff-self" if row[2] == "self" else "harm",purpose.purpose)
		t.observations.recipes[id] = [spell.name,spell.effects,quote.get("cost")]
	var incomplete: Dictionary = reg.point_query("magic.definitions",{"op":"classic","legacy":79,"require_provider":false})
	t.check("Indulcet remains rejected as a whole",true,not incomplete.ok and incomplete.source == "classic-spell-071" and incomplete.slot == 1)

## Only practice input is controlled. Use the real skill conversion, reward roll,
## allocation, revision and CHAR derived-stat commit. Never write a level field.
static func advance(t: RefCounted, level: int) -> void:
	var a: RefCounted = t.core.actors
	var player: String = t.core.player_actor
	var sheet: Control = t.shell.character_view
	var count := 0
	t.shell.ground.retry_activity()
	var opened: Dictionary = sheet.open()
	if not opened.ok: t.check("level sheet opens",true,opened); return
	for next in range(int(a._actors[player].record.progression.actual_level)+1,level+1):
		var record: Dictionary = a._actors[player].record
		for i in 5:
			if not record.progression.pending.is_empty(): break
			var summary: Dictionary = a.advancement.inspect(record)
			if not summary.ok: t.check("CHAR advancement ready",true,summary); return
			var ids := []
			for group in summary.view.selected.values(): ids.append_array(group)
			var counters: Dictionary = record.progression.practice.duplicate()
			for id in ids: counters[id] = summary.view.requirements[id].raw
			var gain: Dictionary = a.advancement._check(record,counters,ids)
			if not gain.ok: t.check("practice applied",true,gain); return
			record.revision += 1
			count += 1
		t.check("real earned level "+str(next),true,not record.progression.pending.is_empty())
		if record.progression.pending.is_empty(): return
		var draft: Dictionary = a.rewards.begin(sheet.scope,sheet.layer,next)
		t.check("reward allocated "+str(next),true,draft.ok)
		if not draft.ok: t.observations.failure = draft; break
		for i in draft.remaining:
			draft = a.rewards.request(draft.ticket,"spend",["strength","endurance","agility","intelligence"][(i+next)%4])
			if not draft.ok: t.check("reward spend",true,draft); return
		var confirmed: Dictionary = a.rewards.request(draft.ticket,"confirm")
		if not confirmed.ok: t.check("reward confirm",true,confirmed); return
		t.check("real confirmed level "+str(next),next,a.enemy_generation_context(t.core.snapshot().session,player).level)
		if not t.result().ok: break
	sheet.close()
	t.observations.earned = {"level":level,"conversions":count,"progression":a._actors[player].record.progression.duplicate(true)}

static func resident(t: RefCounted, r: Dictionary, pose: Dictionary) -> void:
	var id: String = r.request.archetype
	var kind := id.trim_prefix("dungeon-")
	var x: Array = TYPES[kind]
	var facts: Dictionary = t.encounter_facts(r.actor)
	t.observations.arrival = facts
	var level: int = x[6] if x[6] else t.player_level
	t.check("actual team, art and attack",[x[1],"classic-%d-male" % x[0],x[8]],[r.archetype.team,t.core.enemies.visual_actor(t.core.snapshot().session,r.actor).profile,r.archetype.attack])
	t.check("living CHAR assignment",[level,r.assignment.health.total],[r.assignment.level,facts.health.health])
	t.check("dry placement",true,r.body.water == "dry" and r.body.locomotion == ("flying" if kind == "wraith" else "ground") and is_equal_approx(pose.shape.height,r.body.height) and is_equal_approx(pose.shape.radius,r.body.radius))
	var scope: String = t.core.snapshot().session
	var body: Dictionary = t.core.enemies.utility_actor(scope,r.actor)
	var m: Dictionary = t.core.movement.profile(r.actor).value
	var stats: Dictionary = t.core.actors.movement_capabilities(scope,r.actor)
	t.check("Speed and door policies",[x[4],true,true],[int(stats.speed),m.open_doors,m.bash_doors])
	t.check("concealment counters",["invisibility","chameleon","shadow"] if x[1] == "undead" else [],body.counters)
	t.check("keyed loot and quality",[id+"-loot","fixed" if t.modded_roster else "player-level"],[r.loot_result.profile,r.loadout.quality])
	var character: Dictionary = t.core.actors._actors[r.actor].record
	var protection: Dictionary = t.core.actors.protection.projection(scope,r.actor)
	t.check("each protected part respects natural armor",true,protection.ok and protection.values.size() == Hit.PARTS.size() and protection.values.values().all(func(value): return value <= 5*x[5]))
	var skill := mini(100,level*5+30)
	t.check("class and monster skills",[skill,skill if facts.grants.is_empty() else 80],[character.skills["hand-to-hand"],character.skills.destruction])
	if kind in ["centaur","orc-warlord"]:
		var sources: Dictionary = t.core.items.equipment.attack_sources(scope,r.actor)
		var offered: Dictionary = t.core.provider.encounter.movement_attack_source({"session":scope,"actor":r.actor,"target":t.core.player_actor,"sources":sources.sources})
		t.check("own actual weapon offered",true,offered.ok and offered.source.kind == "weapon")
		if not offered.ok or offered.source.kind != "weapon": return
		var weapon: Dictionary = t.core.items.equipment.combat_sources(scope,r.actor,offered.source).weapon
		var bounds: Array = t.core.physical.definition(weapon.profile,"weapon").value.range
		var first := [5,15] if kind == "centaur" else [5,50]
		var captured: Dictionary = t.core.physical.capture_source(scope,r.actor,offered.source)
		var expected := "natural" if floori((bounds[0]+bounds[1])/2.0) < floori((first[0]+first[1])/2.0) else "weapon"
		t.check("weapon versus actual first natural component",expected,captured.source.kind)
		t.observations.preference = [weapon.profile,bounds,first,captured.source.kind]
	var rows: Array = t.possessions_of(r)
	if x[1] != "undead":
		t.check("equipped weapon",true,rows.any(func(i): return i.kind == "weapon" and i.state.equipped))
	if kind in ["knight","barbarian"]:
		t.check("finite bow",true,rows.any(func(i): return i.profile == "dfu-item-129") and rows.any(func(i): return i.profile == "dfu-item-131" and i.quantity >= 8))
	if t.modded_roster:
		t.check("loose name and installed silver weapon",true,r.archetype.public_name == "Sentinel" and rows.any(func(i): return i.state.equipped and i.profile == "dfu-item-122" and i.material == "silver"))
	t.check("level-specific spellbook",["classic-spell-047"] if t.modded_roster else grants(kind,level),facts.grants.map(func(g): return g[1]))
	if not facts.grants.is_empty(): t.check("unspent first cadence",0,facts.cadence.get("phase_ns",-1))

static func begin_measure(t: RefCounted, actor: String) -> void:
	t.host.set_physics_process(false)
	t.core.enemy_spells.measure_updates = true
	t.observations.first = {"actor":actor,"before":t.shell.enemy_visuals.resources.decodes,"frames":[]}

static func first_update(t: RefCounted, actor: String) -> void:
	var report: Dictionary = t.observations.first
	var ai: RefCounted = t.core.enemy_spells
	for i in 8:
		await t.host.get_tree().physics_frame
		var started := Time.get_ticks_usec()
		t.host._physics_process(1.0/60.0)
		var duration := Time.get_ticks_usec()-started
		if not t.core.gates.simulation(): continue
		var sample: Dictionary = ai.update_measurements.get(actor,{}).duplicate(true)
		report.frames.append([duration,sample])
		if sample.has("queries") or i >= 5: break
	ai.measure_updates = false
	report.after = t.shell.enemy_visuals.resources.decodes
	t.check("first simulation interval",true,not report.frames.is_empty())
	t.host.set_physics_process(true)

static func check_air(t: RefCounted, actor: String) -> void:
	var c: RefCounted = t.core
	var placement: Node = c.enemies.placement
	var scope: String = c.snapshot().session
	var pose: Dictionary = placement.sensory_pose(scope,actor,c.world._ticket)
	var sole: Vector3 = pose.position-Vector3.UP*pose.shape.height/2
	var space: PhysicsDirectSpaceState3D = placement.assembly.placement_space(c.world._ticket)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(sole-Vector3.UP*0.01,sole+Vector3.DOWN*4))
	t.check("restored 1.5 m flying lift",true,not hit.is_empty() and absf(sole.y-hit.position.y-1.5) < 0.01)
	var surface: Dictionary = c.movement.profile(actor).value.surface
	var trial := func(d: Vector3): return placement.probe_motion(c.movement,scope,actor,c.world._ticket,d,surface,"air")
	t.check("airborne clearance",true,trial.call(Vector3.DOWN*0.1).ok)
	var floor_probe: Dictionary = trial.call(Vector3.DOWN*3)
	t.check("cannot fly through floor",true,not floor_probe.ok or floor_probe.position.y > pose.position.y-1.55)
	t.check("clearance tests leave MOVE pose unchanged",pose.position,placement.projection(scope,actor).position)
	# A closed original door must stop the entire capsule. Restore the
	# actual arrival before advancing the first live interval.
	var mechanisms: Node = t.shell.dungeon_assembly.mechanism_owner()
	var door: Dictionary = mechanisms._states["placement-00001/record-00094"]
	var centre: Vector3 = door.node.global_transform*door.centre
	var normal: Vector3 = door.node.global_basis.z.normalized()
	var b: Dictionary = placement._bodies[actor]
	var original: Transform3D = b.node.global_transform
	b.node.global_position = centre-normal*1.5
	b.position = b.node.global_position
	placement._index_body(actor); placement._invalidate_pose(actor)
	var closed: Dictionary = trial.call(normal*3.0)
	t.check("air collision at closed source door",true,not door.open and (not closed.ok or (closed.position-centre).dot(normal) < -0.3))
	t.observations.air_obstruction = [door.open,closed.get("kind",""),str(closed.get("position"))]
	b.node.global_transform = original
	b.position = original.origin
	placement._index_body(actor); placement._invalidate_pose(actor)

static func face(t: RefCounted, actor: String) -> void:
	var view: RefCounted = t.shell.view
	var point: Vector3 = t.core.enemies.placement.projection(t.core.snapshot().session,actor).position
	var d: Vector3 = (point-view.camera.global_position).normalized()
	view.place_facing(t.core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))})

## Only after checking the ordinary placement (and, for writers, the cold load),
## use a clear PH lane. Leave gating, target acquisition, draws, payment, flight,
## component settlement and presentation to the live owners.
static func fight(t: RefCounted, actor: String) -> void:
	var c: RefCounted = t.core
	var scope: String = c.snapshot().session
	var r: Dictionary = c.enemies._residents[c.enemies._actors[actor]]
	var kind: String = r.request.archetype.trim_prefix("dungeon-")
	var bow := kind in ["knight","barbarian"]
	var caster: bool = not c.enemies.spell_assignment(scope,actor).spells.is_empty()
	var ammo := func():
		var total := 0
		for item in t.possessions_of(r):
			if item.profile == "dfu-item-131": total += int(item.quantity)
		return total
	var arrows: int = ammo.call()
	t.host.set_physics_process(false)
	if kind == "wraith":
		var pose: Dictionary = c.enemies.placement.projection(scope,actor)
		var prior: String = t.observations.restored.position
		t.observations.air_position = str(pose.position)
		t.check("air pursuit advances the restored pose",true,str(pose.position) != prior)
		if DisplayServer.get_name() != "headless":
			face(t,actor)
			await t.capture(t.host,"ambient-wraith-pursuit")
	var player := Vector3(16,38.4,-19.2)
	var movement: Node = t.shell.placement
	movement._actor.position = player+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
	movement._state.position = movement._actor.position
	t.shell.view.place_origin(player+Vector3.UP*1.55)
	var events := {"tick":0,"starts":[],"paid":[],"arrows":[],"cues":[],"contacts":[],"frames":[],"voices":{},"resolutions":[]}
	t.observations.combat = events
	var cast_event := func(event: Dictionary, paid: bool):
		if event.actor != actor: return
		var spell: String = c.casting._casts[actor].selection.spell
		var row := [events.tick,spell,event.get("cost",0),event.get("spent",0),c.actors.vital_projection(scope,actor).current.magicka,event.cast]
		if paid: events.paid.append(row)
		else: events.starts.append(row)
	var start := cast_event.bind(false)
	var release := cast_event.bind(true)
	var cue := func(e: Dictionary):
		if e.caster == actor: events.cues.append([events.tick,e.kind,e.spell])
	var arrow := func(e: Dictionary):
		if e.actor == actor and e.kind == "release": events.arrows.append(events.tick)
	var melee := func(e: Dictionary):
		if e.actor == actor and e.target == c.player_actor:
			events.contacts.append([events.tick,e.component.id,e.component.kind,e.component.actual_loss,e.operation])
	var resolved := func(e: Dictionary):
		if e.get("caster") == actor: events.resolutions.append(e.duplicate(true))
	c.casting.started.connect(start)
	c.casting.released.connect(release)
	c.casting.presentation_cue.connect(cue)
	c.archery.presentation_cue.connect(arrow)
	c.physical.component_settled.connect(melee)
	c.health_effects.resolved.connect(resolved)
	var av: Node = t.shell.enemy_visuals
	var done := -1
	var captured := false
	var state := "bow" if bow else "cast" if caster else "attack"
	var offset := 5.5 if caster or bow else 0.94
	for i in 540:
		events.tick = i+1
		Lane.place(t,actor,player,offset)
		if i <= 2: face(t,actor)
		await t.tick(1,1.0/60.0)
		if not c.gates.simulation() or c.sensing.protects(actor,c.player_actor): break
		var attack: Dictionary = c.combat.presentation(scope,actor)
		var drawing: bool = c.enemy_spells.bow_presentation(scope,actor).get("active",false)
		var casting: bool = not c.casting.sprite_timing(scope,actor).is_empty()
		var active: bool = drawing if bow else casting if caster else attack.get("active",false)
		if active and av.instances.has(actor):
			av.render()
			var instance: Dictionary = av.instances[actor]
			var image_id: String = instance.image
			if events.frames.is_empty() or events.frames.back()[1] != image_id:
				events.frames.append([events.tick,image_id,instance.direction,attack.get("sequence",""),attack.get("image_slot")])
				var seq: Dictionary = instance.profile.value.states[state].directions[instance.direction]
				t.check(kind+" "+state+" frame "+str(events.tick),true,image_id in seq.images)
				if not caster and not bow: t.check("COMBAT slot drives AV",seq.images[attack.image_slot],image_id)
			if not captured and (events.frames.size() >= 2 or (kind == "wraith" and i >= 2)) and DisplayServer.get_name() != "headless":
				captured = true
				await t.capture(t.host,"ambient-"+kind+"-"+state)
		for key: String in t.shell.local_audio.voices:
			if key.begins_with("creature:"+actor+":"): events.voices.get_or_add(key,events.tick)
		if done < 0:
			if bow and not events.arrows.is_empty(): done = i+16
			elif caster and events.cues.any(func(e): return e[1] == "impact"): done = i+10
			elif not caster and not bow and not events.contacts.is_empty() and not active: done = i
		if done >= 0 and i >= done: break
	c.casting.started.disconnect(start)
	c.casting.released.disconnect(release)
	c.casting.presentation_cue.disconnect(cue)
	c.archery.presentation_cue.disconnect(arrow)
	c.physical.component_settled.disconnect(melee)
	c.health_effects.resolved.disconnect(resolved)
	events.sight = c.sensing.spell_observation(scope,actor,c.player_actor)
	events.pacified = c.sensing.protects(actor,c.player_actor)
	events.status = c.enemy_spells.last_result
	t.check("live "+kind+" "+state,true,not events.frames.is_empty())
	if bow:
		t.check("paid finite arrow",true,not events.arrows.is_empty() and arrows-ammo.call() == events.arrows.size())
	elif caster:
		t.check("payment and impact",true,not events.paid.is_empty() and done >= 0)
		if t.modded_roster: t.check("installed Sleep replaces starter tier",true,not events.paid.is_empty() and events.paid[0][1] == "classic-spell-047")
		for e: Array in events.paid:
			var begins: Array = events.starts.filter(func(s): return s[5] == e[5])
			t.check("actual debit "+e[1],true,begins.size() == 1 and e[2] > 0 and e[3] == e[2] and begins[0][4]-e[4] == e[3])
			t.check("release cue "+e[1],true,events.cues.any(func(row): return row == [e[0],"release",e[1]]))
	else: t.check("live physical settlement",true,not events.contacts.is_empty())
	if t.stage == "encounter-poison":
		var coated: Array = t.possessions_of(r).filter(func(i): return i.state.has("coating"))
		t.check("Centaur preferred natural contact",true,t.observations.preference.back() == "natural" and events.contacts.any(func(e): return e[1] == "first" and e[2] == "positive"))
		t.check("natural attack leaves equipped poison intact",true,coated.size() == 1 and coated[0].state.equipped and coated[0].state.coating.effect == "inflict-poison-moonseed" and not c.conditions._states.has(c.player_actor))
	if kind == "vampire" and t.result().ok: await materials(t,actor,player)
	t.host.set_physics_process(true)
	if t.result().ok:
		await t.fight_and_inspect(actor,kind)
		if t.result().ok and kind in ["spellsword","orc-warlord"]: await retrieve(t,actor,r)

## Production kit, inventory and swing. Control only distance and sight line.
static func materials(t: RefCounted, actor: String, player: Vector3) -> void:
	var c: RefCounted = t.core
	var pc: RefCounted = c.player_combat
	var scope: String = c.snapshot().session
	var messages := []
	var contacts := []
	t.observations.material = {"texts":messages,"contacts":contacts}
	var heard := func(value: String): messages.append(value)
	var hit := func(e: Dictionary):
		if e.actor == c.player_actor and e.target == actor: contacts.append([e.component.kind,e.component.actual_loss])
	c.physical.component_settled.connect(hit)
	t.shell.combat_feedback.ineffective_material.connect(heard)
	for material in ["steel","silver",""]:
		Lane.place(t,actor,player,5.5)
		t.key(KEY_B,true); await t.tick(1,0.05); t.key(KEY_B,false); await t.tick(1,0.05)
		t.shell.render()
		var view: RefCounted = t.shell.inventory_view
		t.check("kit inventory "+material,true,view.active())
		if not view.active():
			t.observations.failure = [t.pools(),pc.readiness(),c.snapshot()]
			break
		view.buttons["mode-equip"].pressed.emit(); t.shell.render()
		if view._equipment.items.values().any(func(e): return "right-hand" in e.reserves):
			view.buttons["slot-right-hand"].pressed.emit(); t.shell.render()
		if not material.is_empty():
			var rows: Array = c.items.collections._records(view.context.inventory).filter(func(i): return i.profile == "dfu-item-113" and i.material == material)
			t.check(material+" dagger in actual kit",1,rows.size())
			if rows.size() != 1: view.close(); break
			var id: Dictionary = rows[0].id
			view.buttons["item-carried-"+id.category+"-"+id.number].grab_focus()
			await t.frames(2)
			view.buttons["slot-right-hand"].pressed.emit(); t.shell.render()
			t.check(material+" equipped",true,c.items.inspect(scope,id).record.state.equipped)
		if not view.feedback.is_empty(): view.dismiss_feedback()
		view.buttons.exit.pressed.emit(); t.shell.render()
		await t.frames(2)
		await t.tick(2,1.0/60.0)
		for i in 10:
			if c.gates.gameplay_input(): break
			await t.tick(1,1.0/60.0)
		if not pc._drawn:
			var readied: Dictionary = pc.request_ready()
			if not readied.ok: t.observations.failure = [readied,c.gates._holds,t.shell.windows.top(),pc.readiness()]; t.check("draw weapon",true,false); break
		for i in 100:
			Lane.place(t,actor,player,5.5)
			await t.tick(1,0.05)
			var ready: Dictionary = pc.readiness()
			if ready.get("available",false): break
		var before: int = c.actors.vital_projection(scope,actor).current.health
		var index := contacts.size()
		Lane.place(t,actor,player,0.83)
		face(t,actor)
		var swing: Dictionary = pc.admit("left")
		t.check("admitted swing "+material,true,swing.ok)
		if not swing.ok: t.observations.failure = [swing,pc.readiness(),c.snapshot(),c.gates.simulation()]; break
		for i in 120:
			Lane.place(t,actor,player,0.83)
			await t.tick(1,1.0/60.0)
			if not pc._unfinished(): break
		Lane.place(t,actor,player,5.5)
		await t.tick(3,1.0/60.0)
		t.check("one contact "+material,index+1,contacts.size())
		if contacts.size() != index+1: break
		if material == "steel":
			t.check("no fallback damage",["ineffective",0,before],[contacts[-1][0],contacts[-1][1],c.actors.vital_projection(scope,actor).current.health])
			if DisplayServer.get_name() != "headless": await t.capture(t.host,"ambient-material")
		else: t.check("eligible contact "+material,true,contacts[-1][0] != "ineffective")
		t.check("only steel reports once",["The material of the weapon you are using is ineffective."],messages)
		if not t.result().ok: break
	c.physical.component_settled.disconnect(hit)
	t.shell.combat_feedback.ineffective_material.disconnect(heard)

static func retrieve(t: RefCounted, actor: String, r: Dictionary) -> void:
	var c: RefCounted = t.core
	var scope: String = c.snapshot().session
	var access: Dictionary = c.corpses.access(scope,actor)
	var rows: Array = c.items.collections.projection(c.enemies,{"session":scope,"context":access.corpse},access.container).entries
	var original: Array = rows.filter(func(i): return i.kind == "weapon" and i.quantity == 1)
	t.check("surviving original weapon",true,not original.is_empty())
	if original.is_empty(): return
	var grab := preload("res://tests/ph_visit_checks.gd").new()
	if not await grab._take(t,access.corpse,original[0]): return
	c.corpses.retry_preparations(scope)
	var left: Array = c.items.collections.projection(c.enemies,{"session":scope,"context":access.corpse},access.container).entries
	t.check("picked item never regenerates",true,left.size()+1 == rows.size() and left.all(func(i): return i.id != original[0].id) and t.possessions_of(r).is_empty())
	t.observations.retrieved = original[0].id

## Two independent authors. A supplies the bad field, B changes a different
## field on the same record. All files live only under the disposable root.
static func overrides(t: RefCounted, folder: String, package: Dictionary, invalid: bool) -> void:
	package.capabilities.append("data.npc-archetypes-v1")
	package.content.append("actors.json")
	var entries := []
	var loose := []
	if invalid:
		package.capabilities.append("data.enemy-attacks-v1")
		package.content.append("frames.json")
		entries = [
			{"id":"dungeon-knight","value":{"attack":"missing-attack"}},
			{"id":"dungeon-wraith","value":{"movement":"door-capable"}},
			{"id":"dungeon-vampire-loadout","value":{"loot":{"profile":"absent-key","level":1,"body":"male-human"}}},
			{"id":"dungeon-spellsword","value":{"spells":{"mode":"class-tiers","tiers":[["classic-spell-071"]],"entries":[]}}}
		]
		for row in entries: loose.append({"id":row.id,"value":{"provenance":{"source":"retained loose edit"}}})
		var attack := {"domain":"combat.enemy-attacks","path":"profiles","operation":"patch","entries":[
			{"id":"orc-warlord","value":{"sequences":[{"id":"bad","weight":100,"frame_ns":100000000,"frames":[0,41],"markers":[1]}]}}]}
		t.write(folder.path_join("Mods/Encounter/frames.json"),JSON.stringify(attack))
		attack.entries[0].value = {"reach":2.5}
		t.write(folder.path_join("Overrides/reach.json"),JSON.stringify(attack))
	else:
		entries = [
			{"id":"dungeon-spellsword","value":{"spells":{"mode":"class-tiers","tiers":[["classic-spell-047"]],"entries":[]}}},
			{"id":"dungeon-spellsword-loadout","value":{"quality":"fixed","entries":[{"id":"custom-blade","mode":"fixed","profile":"dfu-item-122","parameters":{"category":"weapon","material":"silver","body":"male-human","style":"0","quantity":1},"equipped":true,"required":true}]}}
		]
		loose = [{"id":"dungeon-spellsword","value":{"public_name":"Sentinel"}}]
	var patch := {"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":entries}
	t.write(folder.path_join("Mods/Encounter/actors.json"),JSON.stringify(patch))
	patch.entries = loose
	t.write(folder.path_join("Overrides/names.json"),JSON.stringify(patch))

static func reject(t: RefCounted) -> void:
	var ctrl: RefCounted = t.host.controller
	var issues: Array = ctrl.prepared_content.get("issues",[])
	t.observations.diagnostics = issues
	t.check("no partial definitions",true,not ctrl.prepared_content.ok and ctrl.providers.definitions.content_ticket() < 0)
	if ctrl.prepared_content.ok: return
	for id in ["missing-attack","door-capable","absent-key","classic-spell-071","orc-warlord"]:
		var failures := issues.filter(func(i): return i.get("target") == id)
		var file := "frames.json" if id == "orc-warlord" else "actors.json"
		var path: String = {"missing-attack":"catalog#dungeon-knight","door-capable":"catalog#dungeon-wraith","absent-key":"catalog#dungeon-vampire-loadout","classic-spell-071":"catalog#dungeon-spellsword","orc-warlord":"profiles#orc-warlord"}[id]
		t.check(id+" diagnostic record",true,not failures.is_empty() and failures.all(func(i): return i.get("referring",{}).get("local") == path))
		t.check(id+" reports the referring field provider",true,not failures.is_empty() and failures.all(func(i): return i.get("provider",{}).get("file") == file and i.provider.provider == "rest.encounters"))
	var folder: String = ctrl.mods.root.path_join("Mods/Encounter")
	var actors := {"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-knight","value":{"attack":"human-warrior"}}]}
	t.write(folder.path_join("actors.json"),JSON.stringify(actors))
	var frames := {"domain":"combat.enemy-attacks","path":"profiles","operation":"patch","entries":[{"id":"orc-warlord","value":{"sequences":[{"id":"repaired","weight":100,"frame_ns":100000000,"frames":[0,3],"markers":[1]}]}}]}
	var malformed: Dictionary = frames.duplicate(true)
	malformed.entries[0].value.sequences[0].markers = [0,1]
	t.write(folder.path_join("frames.json"),JSON.stringify(malformed))
	ctrl.mods.rescan(); ctrl.check_content()
	var invalid: Array = ctrl.prepared_content.get("issues",[])
	t.observations.marker = invalid
	t.check("marker definition fails at source",true,not ctrl.prepared_content.ok and ctrl.providers.definitions.content_ticket() < 0 and invalid.any(func(i): return i.get("provider",{}).get("file") == "frames.json" and "markers" in i.get("reason","")))
	t.write(folder.path_join("frames.json"),JSON.stringify(frames))
	ctrl.mods.rescan(); ctrl.check_content()
	t.check("correction recovers full candidate",true,ctrl.prepared_content.ok)
	if not ctrl.prepared_content.ok: t.observations.failure = ctrl.prepared_content; return
	var candidate: Dictionary = ctrl.providers.definitions.candidate_domains(ctrl.prepared_content.ticket,["npc.archetypes","combat.enemy-attacks"])
	t.check("corrected candidate available",true,candidate.ok)
	if not candidate.ok: return
	var a: Dictionary = candidate.resources["npc.archetypes:catalog"].records["dungeon-knight"]
	var strike: Dictionary = candidate.resources["combat.enemy-attacks:profiles"].records["orc-warlord"]
	t.check("preserve independent edits from B",["human-warrior","retained loose edit","repaired",2.5],[a.value.attack,a.value.provenance.source,strike.value.sequences[0].id,strike.value.reach])

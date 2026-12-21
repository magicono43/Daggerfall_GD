extends RefCounted
## Independent DFU opening and return oracle. Read the selected MAPS record and effective
## RDB objects. Never take expected types or coordinates from the PH profile.
const Maps = preload("res://scripts/data/layout_placements.gd")
const Marker = preload("res://scripts/rule/dungeon_marker.gd")
const TABLE := [
	"dungeon-warrior", "dungeon-rogue", "dungeon-rat", "dungeon-grizzly-bear", "dungeon-archer",
	"dungeon-nightblade", "dungeon-bat", "dungeon-spellsword", "dungeon-centaur", "dungeon-knight",
	"dungeon-warrior", "dungeon-rogue", "dungeon-barbarian", "dungeon-orc-warlord", "dungeon-archer",
	"dungeon-wraith", "dungeon-spellsword", "dungeon-orc-shaman", "dungeon-warrior", "dungeon-vampire"
]
const VECTORS := {
	1:[[1,2,1,4,2,3],0,5], 2:[[1,2,1,4,2,3],0,6], 5:[[5,5,8,3,5,3],1,9],
	6:[[6,6,9,4,6,4],2,10], 16:[[16,14,19,14,16,14],12,19], 17:[[15,11,15,18,16,17],13,19],
	19:[[15,16,15,18,16,17],15,19], 20:[[15,16,15,18,16,17],16,19], 4096:[[15,16,15,18,16,17],16,19]
}
const Seeds = preload("res://scripts/rule/seed_derivation.gd")
const Fixed := {0:"rat",1:"imp",3:"bat",7:"orc",15:"skeleton",138:"thief",141:"archer"}
const HumanStronghold := ["warrior","rogue","rat","grizzly-bear","archer","nightblade"]
const Attributes := ["strength","intelligence","willpower","agility","endurance","personality","speed","luck"]

static func install(t: RefCounted) -> bool:
	var mods: RefCounted = t.host.controller.mods
	for file: String in ["mod.json","population.json"]:
		t.write(mods.root.path_join("Mods/StrongholdNightblade/"+file),FileAccess.get_file_as_string("res://tests/fixtures/StrongholdNightblade/"+file))
	if t.stage in ["nightblade-spell","high-mapped"]:
		# Exercise the opt-in spell lane separately. DFU gives a usable bow
		# priority even when the actor knows ranged magic (EnemyMotor).
		var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
		var ranged: Dictionary = policy.ranged
		ranged.odds = {"numerator":1,"denominator":1}
		var priority := {"order":["ranged","bow","close","self","melee"],"ranged":ranged}
		t.write(mods.root.path_join("Overrides/cold-first.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":priority}]}))
	mods.rescan()
	mods.edit("stronghold.nightblade","toggle")
	var enabled: bool = mods.pending().entries.any(func(e): return e.id == "stronghold.nightblade" and e.enabled)
	t.check("optional Nightblade package enabled in disposable profile",true,enabled)
	return enabled

# Independent low 31 bits, inclusive modulus and band arithmetic.
static func columns(seed: int, level: int) -> Array:
	var result := []
	for i in 256:
		seed = (1103515245*seed+12345)%2147483648
		var r := 1+(seed >> 16)%100
		var first := 0
		var last := level+1
		if r > 95 and level <= 5: last = level+2
		elif r <= 80:
			first = maxi(0,level-3)
			last = 5 if level < 3 else level+3
		if last >= 20:
			first = 14
			last = 19
		seed = (1103515245*seed+12345)%2147483648
		result.append(first+(seed >> 16)%(last-first+1))
	return result

static func opening_slots(seed: int) -> Array:
	return columns(seed,1).slice(0,7).map(func(i): return TABLE[i].trim_prefix("dungeon-"))

class Choice extends RefCounted:
	var index := 0
	var bounds := []
	func bounded(bound: int) -> Dictionary:
		bounds.append(bound)
		return {"ok":true,"value":index}

# No stock PH source has flag 0 or 255. Use the live locked definitions
# with an isolated WORLD assignment and an observable bounded source.
class EdgeFlags extends "res://scripts/world/dungeon_population.gd":
	var draw := Choice.new()
	var actors: RefCounted
	func core() -> RefCounted: return self
	func population_random_source(owner: Object, scope: String) -> Dictionary:
		return {"ok":owner == self and scope == "edge","source":draw}
	func select_flag(flag: int, alternate: bool) -> Array:
		state = {"context":{"level":16},"sources":{}}
		_entry = {"scope":"edge"}
		_work = {}
		draw.bounds.clear()
		alternate_random_enemy_selection = alternate
		var source := {"declaration":{"selection":{"kind":"profile","id":"ground-melee-baseline"},"guard":{"parameters":{"flags":flag}}}}
		var result := _select(source,{})
		if not result.ok: return [result]
		var first: Dictionary = _work.duplicate(true)
		var retry := _select(source,{})
		return [_work.slot_index,_work.archetype,draw.bounds.duplicate(),retry.ok and first == _work]

static func rules(t: RefCounted, profile: Dictionary) -> void:
	t.check("stock ordered marker table",TABLE,profile.candidates)
	t.check("stock rest shares IDs only",TABLE,t.core.actors.definitions.query("time.rest","policies","dungeon").record.value.encounters.tables["2"])
	t.check("guarded MAPDITEM.017 header seed",50050,int(profile.classic_candidates.location_id))
	for level: int in VECTORS:
		var expected := columns(50050,level)
		t.check("independent source columns L%d" % level,VECTORS[level][0],expected.slice(1,7))
		var actual := Marker.classic_columns(50050,level)
		t.check("all 256 slots including 0 and 255 L%d" % level,true,expected == Array(actual))
		t.check("alternate L%d" % level,Vector2i(VECTORS[level][1],VECTORS[level][2]),Marker.alternate_range(level))
	var ranges := {
		1:[[0,5],[0,2],[0,2],[0,3]],5:[[2,8],[0,6],[0,6],[0,7]],
		6:[[3,9],[0,7],[0,7],[0,7]],16:[[13,19],[0,17],[0,17],[0,17]],
		18:[[14,19],[0,19],[0,19],[0,19]],19:[[14,19],[14,19],[14,19],[14,19]]
	}
	for level: int in ranges:
		for i in 4:
			var r: int = [80,81,95,96][i]
			var span := Marker.classic_range(level,r)
			t.check("classic L%d percentile %d" % [level,r],ranges[level][i],[span.x,span.y])
	t.check("rest still uses its own L6 exception",TABLE,preload("res://scripts/rule/dungeon_encounter.gd").candidates(TABLE,6,96))
	for index in 6:
		var source := Choice.new()
		source.index = index
		t.check("zero flag maps once to dry slot",index+1,Marker.fallback_slot(source).value)
		t.check("zero flag bound",[6],source.bounds)
	var adapter := preload("res://scripts/data/enemy_archetypes.gd").new()
	var policy := adapter.population_policy(profile,false,16)
	t.check("maximum classic flag",[TABLE[columns(50050,16)[255]]],adapter.population_choices(policy,255))
	t.check("outside dry table refused",[],adapter.population_choices(policy,256))
	var probe := EdgeFlags.new(t.core.world)
	probe.actors = t.core.actors
	probe.draw.index = 5
	t.check("WORLD classic fallback and retry",[6,TABLE[14],[6],true],probe.select_flag(0,false))
	t.check("WORLD final positive flag",[255,TABLE[columns(50050,16)[255]],[],true],probe.select_flag(255,false))
	for flag in [0,255]:
		t.check("WORLD alternate ignores flag %d" % flag,[-1,TABLE[17],[8],true],probe.select_flag(flag,true))
	var tiers := [[15,19],[20,21,29],[5,6,20,23,29],[7,46],[7,9,13,57,62],[7,9,13,32,57],[7,9,13,27,29,32,57]]
	var night: Dictionary = t.core.actors.definitions.query("npc.archetypes","catalog","dungeon-nightblade").record.value
	for level in range(1,23):
		t.check("Nightblade spell book L%d" % level,tiers[mini(6,level/3)].map(func(n): return "classic-spell-%03d" % n),adapter.spells_at(night,level))

## After the unchanged room timing window, compare every returned actor to
## the raw object at its own placement and record.
static func check_classic_return(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var dry := columns(50050,1)
	var raw: Dictionary = t.shell.dungeon_assembly._committed.bindings
	for s: Dictionary in c.world.population.state.sources.values():
		var key: String = s.identity.placement+"/"+s.identity.record
		var record: Dictionary = raw[key].record
		var fixed: bool = record.texture.record == 16
		var index := -1 if fixed else int(record.flags)
		var id: String = "dungeon-"+Fixed[int(record.magnitude)&255] if fixed else TABLE[dry[index]]
		var live: Dictionary = c.enemies._residents.get(c.enemies._actors.get(s.actor,""),{}).get("request",{})
		t.check("L1 return "+key,["assigned",index,id,s.id,id],[s.status,s.slot_index,s.archetype,live.get("slot"),live.get("archetype")])
	t.check("classic opening and return type draws",0,c.randomness.snapshot().sources["npc-population"].logical_count)

static func independent_choices(t: RefCounted, records: Dictionary) -> Dictionary:
	# DFU AlternateRandomEnemySelection uses one fresh choice per dry marker.
	# Replay the project's labelled stream off-line in placement/record order,
	# independent of WORLD assignment order, actor IDs and the candidate list.
	var snapshot: Dictionary = t.core.randomness.snapshot()
	var material: String = snapshot.material_hex
	t.check("fresh population fixture seed",("01" if t.stage == "stronghold" else "00")+"00".repeat(31),material)
	var rng: RefCounted = Seeds.derive(material.hex_decode(),"npc-population").source
	var keys := records.keys()
	keys.sort()
	var choices := {}
	for key: String in keys:
		if records[key].texture.record == 15:
			choices[key] = HumanStronghold[rng.bounded(HumanStronghold.size()).value]
	t.check("one independent draw per random marker",17,snapshot.sources["npc-population"].logical_count)
	t.observations.initialization_material_hex = material
	t.observations.expected_border = choices
	return choices

static func verify_media(t: RefCounted, element: String) -> void:
	var av: Node = t.shell.spell_presentation
	var spell := "classic-spell-015" if element == "cold" else "classic-spell-006"
	var selected: Dictionary = av.profile(spell,element)
	t.check("spell presentation mapping "+spell,true,not selected.is_empty())
	if selected.is_empty(): return
	for phase: String in ["flight","impact"]:
		var key := JSON.stringify(selected.value[phase].source)
		t.check("assigned classic "+element+" "+phase+" ready before cast",true,av._resources.get(key,{}).get("ok",false))
	t.observations.prepared_spell_pixels = av.prepared_pixels

static func verify(t: RefCounted, inventory: Array, careers: Dictionary) -> void:
	verify_media(t,"fire")
	if t.stage != "inventory": verify_media(t,"cold")
	var population: Dictionary = t.core.world.population.state
	t.check("fresh HumanStronghold level",[1,2],[population.context.level,int(population.context.dungeon_type)])
	var maps: Dictionary = t.shell.dungeon_assembly.layouts.classic.read_record("MAPS.BSA",{"ordinal":17*4+1})
	t.check("selected MAPDITEM.017",true,maps.ok)
	if not maps.ok: return
	var dungeon := Maps.dungeon(maps.bytes,50049,maps.source)
	t.check("exterior directory key finds dungeon",true,dungeon.ok and dungeon.present and dungeon.placements.size() == 5)
	if not dungeon.ok or not dungeon.present or dungeon.placements.size() != 5: return
	t.check("interior location",50050,dungeon.header.location_id)
	var records := {}
	for m: Dictionary in inventory: records[m.identity.placement+"/"+m.identity.record] = m.record
	var package: bool = t.stage.begins_with("nightblade")
	var mapped: bool = package or t.stage == "inventory"
	t.check("population preference at entry",t.stage != "inventory",t.core.world.population.alternate_random_enemy_selection)
	var profile: Dictionary = t.core.actors.definitions.query("npc.archetypes","catalog","ground-melee-baseline").record
	if t.stage == "inventory":
		rules(t,profile.value)
		verify_bindings(t,profile.value)
		preload("res://tests/ph_marker_placement.gd").verify(t)
	var dry := []
	var choices := {}
	var expected := {"rat":11,"imp":3,"bat":6,"orc":1,"skeleton":3,"thief":3,"archer":4,"rogue":1,"grizzly-bear":2,"warrior":3,"nightblade":5}
	if mapped:
		dry = opening_slots(dungeon.header.location_id)
		t.check("classic level one land slots",["warrior","rogue","rat","rogue","archer","rat","grizzly-bear"],dry)
		expected = {"rat":14,"imp":3,"bat":6,"orc":1,"skeleton":3,"thief":3,"archer":6,"rogue":4,"grizzly-bear":2}
		if package:
			dry[3] = "nightblade"
			expected.merge({"rogue":3,"nightblade":1},true)
			t.check("package owns resolved slots","stronghold.nightblade",profile.fields.candidates.provider)
			t.check("legacy flag patch owns inferred correlation","stronghold.nightblade",profile.fields.correlation.provider)
			t.check("mapped profile keeps original flags","classic-flags",profile.value.correlation)
			t.check("legacy patch replaces both branches",[],profile.value.classic_candidates)
		t.check("positive flag bindings draw nothing",0,t.core.randomness.snapshot().sources["npc-population"].logical_count)
	else:
		t.check("independent source profile","source",profile.value.correlation)
		t.check("six equal HumanStronghold opening positions",TABLE.slice(0,6),preload("res://scripts/data/enemy_archetypes.gd").population_policy(profile.value,true,1).candidates)
		choices = independent_choices(t,records)
		if t.stage == "stronghold":
			expected.merge({"rat":10,"rogue":3,"warrior":5,"nightblade":2},true)
	var space: PhysicsDirectSpaceState3D = t.shell.dungeon_assembly.placement_space(t.core.world._ticket)
	var placements := {}
	var totals := {}
	var single := ""
	for s: Dictionary in population.sources.values():
		var key: String = s.identity.placement+"/"+s.identity.record
		var raw: Dictionary = records.get(key,{})
		t.check("actual RDB source "+key,true,not raw.is_empty() and s.status == "assigned")
		if raw.is_empty() or s.status != "assigned": return
		records.erase(key)
		var border: bool = raw.texture.record == 15
		var index := int(raw.flags) if border and mapped else -1
		var kind: String = Fixed.get(int(raw.magnitude)&255,"unknown")
		if border: kind = dry[index] if mapped else choices[key]
		t.check("DFU occupant "+key,["dungeon-"+kind,index],[s.archetype,s.slot_index])
		if border and raw.flags == 3: single = s.id
		var assigned: String = s.archetype.trim_prefix("dungeon-")
		totals[assigned] = totals.get(assigned,0)+1
		var grid: Array = dungeon.placements[int(s.identity.placement.right(5))-1].grid
		var p: Array = raw.transform.position
		var marker := Vector3(grid[0]*2048+p[0],-p[1],-grid[1]*2048-p[2])*0.025
		var body: Dictionary = t.core.enemies.placement._bodies[s.actor]
		var actual: Vector3 = body.node.global_position
		var delta := actual-marker
		t.check("no lateral correction "+key,true,Vector2(delta.x,delta.z).length() < 0.001)
		if body.body.locomotion == "flying":
			t.check("original flight elevation "+key,true,absf(delta.y) < 0.001)
		else:
			var feet := actual.y-float(body.body.height)*0.5
			var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(marker,marker+Vector3.DOWN*4.0,1,[body.node.get_rid()]))
			var clearance: float = feet-floor_hit.position.y if not floor_hit.is_empty() else INF
			t.check("feet at first floor "+key,true,absf(clearance) < 0.02)
		placements[key] = [assigned,marker,actual]
		if assigned in ["rogue","nightblade","grizzly-bear","warrior"]: verify_actor(t,s,assigned,careers)
	t.observations.opening_positions = placements
	t.check("no unassigned RDB markers",{},records)
	t.check("opening totals",expected,totals)
	t.check("singleton flag exists",false,single.is_empty())
	if single.is_empty(): return
	var wrong := population.duplicate(true)
	wrong.sources[single].archetype = "dungeon-rat" if mapped else "dungeon-orc"
	t.check("wrong mapped singleton fails restore" if mapped else "out-of-pool border actor fails restore",false,t.core.world.population.validate(wrong,t.core.world._state).ok)
	wrong = population.duplicate(true)
	wrong.sources[single].slot_index = -1 if mapped else 3
	t.check("changing saved selection mode fails restore",false,t.core.world.population.validate(wrong,t.core.world._state).ok)

static func verify_bindings(t: RefCounted, profile: Dictionary) -> void:
	var adapter := preload("res://scripts/data/enemy_archetypes.gd").new()
	var custom := []
	for flag in range(1,7):
		custom.append({"flag":flag,"archetype":"dungeon-"+opening_slots(50050)[flag]})
	custom[2].archetype = "dungeon-nightblade"
	var patched := adapter.patch_record(profile,{"classic_candidates":custom})
	t.check("valid mod replaces only classic bindings","",adapter.validate_record("custom",patched.value))
	t.check("mod default binding",custom,adapter.population_policy(patched.value,false,16).candidates)
	t.check("mod retains independent choices",TABLE.slice(12,20),adapter.population_policy(patched.value,true,16).candidates)
	var invalid: Dictionary = patched.value.duplicate(true)
	invalid.classic_candidates[2].archetype = "dungeon-orc"
	t.check("mod binding outside pool rejected",false,adapter.validate_record("custom",invalid).is_empty())
	invalid = patched.value.duplicate(true)
	invalid.classic_candidates[2].flag = 1
	t.check("duplicate classic flag rejected",false,adapter.validate_record("custom",invalid).is_empty())
	invalid.classic_candidates.pop_back()
	t.check("incomplete classic slots rejected",false,adapter.validate_record("custom",invalid).is_empty())

static func verify_actor(t: RefCounted, s: Dictionary, kind: String, careers: Dictionary) -> void:
	var id: String = {"rogue":"class-08","nightblade":"class-05","grizzly-bear":"enemy-004","warrior":"class-16"}[kind]
	var source: Dictionary = careers[id]
	t.check("selected career "+id,true,source.ok)
	if not source.ok: return
	var data: Dictionary = source.record.value.data
	var actor: Dictionary = t.core.actors._actors[s.actor].record
	var stats := Attributes.map(func(key): return int(actor.attributes[key]))
	t.check("classic attributes "+s.actor,data.attributes.map(func(value): return int(value)),stats)
	var resident: Dictionary = t.core.enemies._residents[t.core.enemies._actors[s.actor]]
	var assigned: Dictionary = t.core.enemies.spell_assignment(t.core.snapshot().session,s.actor)
	if kind == "grizzly-bear":
		t.check("bear level, armor and body weight",[4,6,1000],[resident.assignment.level,int(resident.archetype.base_armor),int(resident.body.base_weight_classic)])
		var model: Dictionary = t.core.physical.definition(s.archetype,"model").value
		t.check("bear natural hits",[[1,8],[1,8],[1,10]],model.components.filter(func(c): return c.active).map(func(c): return [int(c.range[0]),int(c.range[1])]))
		t.check("no rat disease","none",model.strike)
		return
	t.check("class hit die "+s.actor,int(data.hit_points_per_level),int(resident.archetype.health.hp_per_level))
	t.check("assigned class spells "+s.actor,["classic-spell-015","classic-spell-019"] if kind == "nightblade" else [],assigned.spells)
	t.check("class bow route "+s.actor,"stock",assigned.archery)
	var carried: Array = t.core.items.collections._records(resident.inventory)
	t.check("class bow and arrows "+s.actor,true,carried.any(func(i): return i.profile == "dfu-item-129") and carried.any(func(i): return i.profile == "dfu-item-131" and i.quantity >= 8))

static func place(t: RefCounted, actor: String, player: Vector3, offset: float) -> void:
	var owner: Node = t.core.enemies.placement
	var b: Dictionary = owner._bodies[actor]
	var position := player+Vector3(offset,float(b.body.height)*0.5+0.01,offset)
	b.node.global_position = position
	b.position = position
	b.node.look_at(Vector3(player.x,position.y,player.z))
	owner._index_body(actor)
	owner._invalidate_pose(actor)
	t.core.sensing.relevance.wake(actor)

static func combat_in_lane(t: RefCounted) -> void:
	# Only after validating the actual sources, use the established upper
	# corridor as a clear lane. Leave decisions and costs with live owners.
	var player := Vector3(16,38.4,-19.2)
	var movement: Node = t.shell.placement
	movement._actor.position = player+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
	movement._state.position = movement._actor.position
	var sources: Array = t.core.world.population.state.sources.values()
	var kinds := ["rogue","warrior","grizzly-bear"] if t.stage == "stronghold" else ["nightblade"]
	for kind: String in kinds:
		var actors := sources.filter(func(s): return s.archetype == "dungeon-"+kind)
		t.check("controlled seed supplies "+kind,true,not actors.is_empty())
		if actors.is_empty(): return
		if kind == "grizzly-bear":
			await bear_attack(t,actors[0].actor,player)
		else:
			# Respect actual first-contact language checks. A pacified human
			# must stay peaceful. Use another assigned human for the shot.
			var tested := false
			for source: Dictionary in actors:
				if await ranged_attack(t,source.actor,kind,player):
					tested = true
					break
			t.check("hostile "+kind+" available for the ranged check",true,tested)

static func ranged_attack(t: RefCounted, actor: String, kind: String, player: Vector3) -> bool:
	var owner: Node = t.core.enemies.placement
	var original: Transform3D = owner._bodies[actor].node.global_transform
	var releases := []
	var observe := func(event: Dictionary):
		if event.actor == actor: releases.append([t.core.casting._casts[actor].selection.spell,event.get("spent",0)])
	var arrow := func(event: Dictionary):
		if event.actor == actor and event.kind == "release": releases.append(["arrow",0])
	t.core.archery.presentation_cue.connect(arrow)
	t.core.casting.released.connect(observe)
	# Each stock bow opportunity has only a 1-in-32 release gate. Record
	# the actual wait and draws without changing the odds or forcing a shot.
	var before: Dictionary = t.core.randomness.snapshot().sources
	var ticks := 0
	for i in 360:
		ticks += 1
		place(t,actor,player,6.4)
		await t.tick(1,1.0/60.0)
		if not releases.is_empty() or not t.core.gates.simulation() or t.core.sensing.protects(actor,t.core.player_actor): break
	var after: Dictionary = t.core.randomness.snapshot().sources
	var peaceful: bool = t.core.sensing.protects(actor,t.core.player_actor)
	t.observations[kind+"_"+actor] = {"ticks":ticks,"releases":releases,"peaceful":peaceful,
		"combat_draws":after.combat.logical_count-before.combat.logical_count,
		"tactical_draws":after["npc-tactics"].logical_count-before["npc-tactics"].logical_count,
		"sight":t.core.sensing.spell_observation(t.core.snapshot().session,actor,t.core.player_actor)}
	t.core.archery.presentation_cue.disconnect(arrow)
	t.core.casting.released.disconnect(observe)
	if peaceful or kind != "nightblade":
		var b: Dictionary = owner._bodies[actor]
		b.node.global_transform = original
		b.position = original.origin
		owner._index_body(actor)
		owner._invalidate_pose(actor)
		if peaceful:
			t.check("pacified "+actor+" does not shoot",[],releases)
			return false
		t.check(kind.capitalize()+" releases an arrow",[["arrow",0]],releases)
		return true
	t.observations.nightblade_releases = releases
	t.observations.nightblade_sight = t.core.sensing.spell_observation(t.core.snapshot().session,actor,t.core.player_actor)
	t.check("Nightblade grants reached MAGIC",true,t.core.magic.initialized(t.core.snapshot().session,actor))
	if t.stage == "tier-spell":
		t.check("spell-first override releases paid tier five magic",true,releases.any(func(r): return r[0] in ["classic-spell-007","classic-spell-009","classic-spell-013","classic-spell-032","classic-spell-057"] and r[1] > 0))
	elif t.stage == "nightblade-spell":
		t.check("loose priority releases paid cold spell",true,releases.any(func(r): return r[0] in ["classic-spell-015","classic-spell-019"] and r[1] > 0))
	else:
		t.check("Nightblade uses bow before cold magic",[["arrow",0]],releases)
	return true

static func bear_attack(t: RefCounted, actor: String, player: Vector3) -> void:
	var contacts := []
	var observe := func(event: Dictionary):
		if event.actor == actor and event.target == t.core.player_actor:
			contacts.append([event.component.id,event.component.kind,event.component.actual_loss,event.operation])
	t.core.physical.component_settled.connect(observe)
	for i in 360:
		place(t,actor,player,0.94)
		await t.tick(1,1.0/60.0)
		if not contacts.is_empty() or not t.core.gates.simulation(): break
	t.core.physical.component_settled.disconnect(observe)
	t.observations.bear_contacts = contacts
	t.check("bear resolves three separate components",["first","second","third"],contacts.map(func(c): return c[0]))
	t.check("one natural attack",true,not contacts.is_empty() and contacts.all(func(c): return c[3] == contacts.front()[3]))

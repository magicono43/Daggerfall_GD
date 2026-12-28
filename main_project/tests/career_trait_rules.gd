extends RefCounted
## Selected stock options and focused owner checks share the opening player's
## published DATA and services. No mutation of the live career.
const Traits = preload("res://scripts/char/career_traits.gd")
const Created = preload("res://scripts/char/created_player.gd")
const Preset = preload("res://scripts/char/preset_career.gd")
const Rest = preload("res://scripts/char/rest_recovery.gd")
const Air = preload("res://scripts/rule/air_formulas.gd")
const Stats = preload("res://scripts/rule/actor_formulas.gd")
const Hit = preload("res://scripts/rule/physical_hit.gd")
const Physical = preload("res://scripts/data/physical_combat.gd")
const Saving = preload("res://scripts/rule/effect_health_math.gd")
const Magic = preload("res://scripts/magic/health_effects.gd")
const Counter = preload("res://scripts/magic/countermagic.gd")
const Passives = preload("res://scripts/magic/career_passives.gd")
const World = preload("res://scripts/world/local_session.gd")
const DAY := 86400000
const HOUR := 3600000
var config: Dictionary
var combat: Dictionary
var save: Dictionary
var sun: Dictionary
var dark: Dictionary
var temple: Dictionary
var checked := []

var fixture: RefCounted
var core: RefCounted
var scope: String

func check(label: String, expected: Variant, actual: Variant) -> void:
	fixture.check(label,expected,actual)

func run(course: RefCounted) -> bool:
	fixture = course
	core = course.core
	scope = core.snapshot().session
	var sound: Node = course.shell.local_audio
	var profile: Dictionary = sound.profile("creature-voice")
	var cue: Dictionary = sound.play_enemy(scope,"trait-call",161,"creature-voice",course.shell.view_camera.global_position+Vector3.RIGHT*18)
	check("Acute Hearing: current enemy voice admitted",true,cue.ok)
	if not cue.ok: return false
	var heard: Dictionary = sound.voices["trait-call"].profile
	check("Acute Hearing: 16m to 20m for enemy only",[16.0,20.0,16.0],[profile.far_metres,heard.far_metres,sound.profile("creature-voice").far_metres])
	check("Acute Hearing: 18m audible",true,sound.falloff(18,heard) > 0 and sound.falloff(18,profile) == 0)
	sound.stop_source("trait-call")
	var rest: Dictionary = core.actors.rest.context(scope,"player",{},"darkness")
	check("Rapid Healing and no spell point regeneration",true,rest.ok and rest.rapid == "darkness" and rest.no_magicka)
	return cases()

func read(domain: String, path: String, id: String) -> Dictionary:
	var result: Dictionary = core.actors.definitions.query(domain,path,id)
	if not result.ok: return {}
	return result.record.value

func cases() -> bool:
	config = read("magic.definitions","catalog","career-passives")
	combat = Physical.runtime(read("combat.physical","profiles","stock"))
	save = read("magic.health","profiles","default").get("value",{}).get("save",{})
	var policy := read("char.career","policy","stock")
	var numeric := read("actor.baseline","policy","player")
	var view: Dictionary = core.actors.projection(scope,"player")
	if not view.ok or policy.is_empty() or numeric.is_empty() or config.is_empty() or combat.is_empty() or save.is_empty(): return false
	sun = Passives.exposure(13*HOUR,World.exposure({"kind":"exterior"}),config)
	dark = Passives.exposure(13*HOUR,World.exposure({"kind":"dungeon"}),config)
	temple = Passives.exposure(13*HOUR,World.exposure({"kind":"building","building_type":"temple"}),config)
	var custom: Dictionary = view.record.choices.custom_career.duplicate(true)
	# One legal career per option. 16 HP/level keeps even the most negative
	# single disadvantage within the advancement slider.
	for id: String in policy.traits:
		custom.traits = [id]
		var prepared := Created.custom_career(core.actors.definitions,numeric,custom)
		if not prepared.ok:
			check("legal isolated option "+id,true,prepared.get("reason","missing"))
			return false
		var option: Dictionary = policy.traits[id]
		var flags: Dictionary = prepared.record.value.data.flags
		var count: int = fixture.checks.size()
		match option.category:
			"critical_weakness","low_tolerance","resistance","immunity":
				defense(id,option,flags)
			"expertise","bonus_to_hit","phobia","adrenaline_rush":
				fighting(id,option,custom)
			"forbidden_weaponry","forbidden_armor","forbidden_shield","forbidden_material":
				equipment(id,option)
			"athleticism":
				athletics(id)
			"rapid_healing","no_spell_point_regeneration":
				recovery(id,option,custom)
			"spell_absorption":
				var mask := int(flags.spell_absorption)
				check(id+" light, dark, wrong school",[option.target != "darkness",option.target != "light",false],
					[Counter.absorbs("destruction",mask,true),Counter.absorbs("destruction",mask,false),Counter.absorbs("illusion",mask,true)])
			"increased_magery":
				var ratio: Dictionary = prepared.multiplier
				check(id+" capacity at 61 intelligence",floori(61.0*float(option.target)),Stats.new().magicka({"value":61,"numerator":ratio.numerator,"denominator":ratio.denominator}))
			"acute_hearing","regenerate_health","damage","light_powered_magery","darkness_powered_magery":
				environmental(id,option,custom)
		if fixture.checks.size() == count:
			check("missing case for "+id,true,false)
			return false
		checked.append(id)
	check("all stock career options",90,checked.size())
	fixture.observations.traits = checked
	joined()
	return true

func empty_defense() -> Dictionary:
	return {"immunity":0,"resistance":0,"low_tolerance":0,"critical_weakness":0}

func defense(id: String, option: Dictionary, flags: Dictionary) -> void:
	var elements := {"fire":"fire","frost":"cold","magic":"magic","shock":"shock","poison":"poison","disease":"magic","paralysis":"magic"}
	var profile := {"action":option.target,"save_type":option.target}
	var bits := Magic.save_flags(profile,elements[option.target])
	var empty := empty_defense()
	var context := {"racial":empty,"career":flags,"willpower":0,"biography":0}
	var score := Saving.save_score(context,bits,save,0)
	var expected := int({"immunity":100,"resistance":75,"critical_weakness":5,"low_tolerance":25}[option.category])
	var unrelated := Saving.save_score(context,8 if option.target != "fire" else 32,save,0)
	check(id+" saving throw, immunity and unrelated attack",[expected,expected == 100,50],[score.score,score.early,unrelated.score])

func fighting(id: String, option: Dictionary, custom: Dictionary) -> void:
	var a := Traits.combat(custom,{})
	a.level = 7
	if option.category == "adrenaline_rush":
		a.maximum = 80
		a.health = 9
		a.improved = false
		var low := Hit.adrenaline(a,combat.numeric)
		a.health = 10
		check(id+" strict one-eighth threshold",[5,0],[low,Hit.adrenaline(a,combat.numeric)])
	elif option.category == "expertise":
		var skills := {"short_blade":"short-blade","long_blade":"long-blade","hand_to_hand":"hand-to-hand","axe":"axe","blunt":"blunt-weapon","missile":"archery"}
		var skill: String = skills[option.target]
		check(id+" accuracy and damage at level seven",{"hit":7,"damage":3},Hit.proficiency(skill,a,combat.offense))
		check(id+" unrelated weapon",{"hit":0,"damage":0},Hit.proficiency("axe" if skill != "axe" else "archery",a,combat.offense))
	else:
		var other := "animals" if option.target != "animals" else "undead"
		var bonus := Hit.group_damage(a,option.target,combat.offense)
		var damage := Hit.ordinary_damage("weapon",10,0,0,0,bonus,true,[])
		check(id+" signed level damage and unrelated target",[17 if option.category == "bonus_to_hit" else 3,0],[damage.value,Hit.group_damage(a,other,combat.offense)])

func equipment(id: String, option: Dictionary) -> void:
	var target: String = option.target
	var item := 113
	var material := "iron"
	var category := "weapon"
	var packed := 0
	var metals := 0
	match option.category:
		"forbidden_weaponry":
			packed = 1 << ["short_blade","long_blade","hand_to_hand","axe","blunt","missile"].find(target)
			item = {"short_blade":113,"long_blade":118,"hand_to_hand":0,"axe":127,"blunt":115,"missile":129}[target]
		"forbidden_shield":
			var offset := ["buckler","round","kite","tower"].find(target)
			item = 109+offset
			packed = 1 << (offset+9)
			category = "plate"
		"forbidden_armor":
			item = 102
			packed = 1 << (["leather","chain","plate"].find(target)+6)
			category = target
			if target != "plate": material = "none"
		"forbidden_material":
			material = target
			metals = 1 << ["iron","steel","silver","elven","dwarven","mithril","adamantium","ebony","orcish","daedric"].find(target)
	var decoded := Preset.equipment_restrictions({"weapon_armor_shields":packed,"forbidden_materials":metals})
	check(id+" preset bit",[id],decoded.restrictions)
	if item == 0:
		check(id+" visible in actual career",true,id in core.actors.equipment_projection(scope,"player").restrictions)
		return
	var mapping := read("item.equipment","profiles","stock-dfu-item-"+str(item))
	var data := {"category":category,"material":material,"condition":10,"maximum_condition":10}
	var service: RefCounted = core.items.equipment
	var denied: Dictionary = service._admission({},data,mapping,decoded)
	var allowed: Dictionary = service._admission({},data,mapping,{"restrictions":[]})
	check(id+" actual ITEM admission",["career_restriction",true],[denied.get("kind"),allowed.ok])

func athletics(id: String) -> void:
	var actual: Dictionary = core.actors.native_ground_traits(scope,"player")
	var input := {"jumping":50,"athleticism":actual.athleticism,"improved_athleticism":false,"enhanced":false,"crouched":false,"profile":read("move.air","policy","player")}
	var air := Air.new()
	var impulse := air.impulse(input)
	input.athleticism = false
	check(id+" stronger jump",true,is_equal_approx(impulse-air.impulse(input),0.45))
	var a: RefCounted = core.actors
	var begin: Dictionary = a._begin(scope,{},"player")
	if not begin.ok:
		check("activity fixture",true,begin)
		return
	var ready: Dictionary = a.activity.prepare()
	var rate: Dictionary = a.activity.rate(100,actual) if ready.ok else ready
	a._end(rate)
	check(id+" ten percent less fatigue",90,rate.get("value"))

func recovery(id: String, option: Dictionary, custom: Dictionary) -> void:
	var traits := Rest.recovery_traits(custom,{})
	var record: Dictionary = core.actors.projection(scope,"player").record
	var a: RefCounted = core.actors
	var begin: Dictionary = a._begin(scope,{},"player")
	if not begin.ok:
		check("recovery fixture",true,begin)
		return
	var prepared: Dictionary = a.activity.prepare()
	var rates := []
	if prepared.ok:
		for side in ["light","darkness"]:
			var context := {"ok":true,"revision":record.revision,"rapid":traits.rapid,"environment":side,
				"health_allowed":true,"fatigue_allowed":true,"magicka_allowed":true,"no_magicka":traits.no_magicka}
			var result: Dictionary = a.activity.recovery_rates(record,context,record.revision)
			if result.ok: rates.append(result.rates)
	a._end(prepared)
	if rates.size() != 2:
		check(id+" hourly inputs",2,rates.size())
		return
	if option.category == "no_spell_point_regeneration":
		check(id+" both environments",[0,0],[rates[0].magicka,rates[1].magicka])
	else:
		var expected := []
		var d: Dictionary = a.projection(scope,"player").derived
		for side in ["light","darkness"]:
			var bonus := 100 if option.target in ["general",side] else 60
			expected.append(maxi(1,int(d.attributes.endurance.live/10)-5+int((d.skills.medical.live+bonus)*d.limits.health/1000)))
		check(id+" actual hourly light and darkness",expected,[rates[0].health,rates[1].health])

func environmental(id: String, option: Dictionary, custom: Dictionary) -> void:
	var traits := Traits.passives(custom,{})
	if id == "acute_hearing":
		check(id+" CLASS and custom",Traits.passives({},{"ability_spell_points":1}),traits)
		return
	if option.category in ["light_powered_magery","darkness_powered_magery"]:
		var active := 100 if option.target.begins_with("unable") else 33
		var daylight: bool = option.category == "darkness_powered_magery"
		var indoors := Passives.magery(traits,dark,config)
		var outside := Passives.magery(traits,sun,config)
		check(id+" indoor and outdoor penalties",[0,active] if daylight else [active,0],[indoors,outside])
		check(id+" modifier order and zero override",0 if active == 100 else 78,Traits.capacity(101,10,maxi(indoors,outside)))
		return
	var amounts := []
	for env in [sun,dark,temple,dark]:
		var pulses := Passives.health(traits,env,amounts.size() == 3,true,config)
		var amount := 0
		for pulse: Dictionary in pulses: amount += pulse.amount if pulse.heal else -pulse.amount
		amounts.append(amount)
	var expected := {"light":[1,0,1,0],"darkness":[0,1,0,1],"general":[1,1,1,1],"immersed":[0,0,0,1],
		"sunlight":[-12,0,0,0],"holy_places":[0,0,-12,0]}
	check(id+" daytime outside, PH, temple, swimming",expected[option.target],amounts)

func joined() -> void:
	var base := World.exposure({"kind":"exterior"})
	var day := []
	for time in [6*HOUR-1,6*HOUR,18*HOUR-1,18*HOUR]:
		day.append(Passives.exposure(time,base,config).light)
	check("dawn inclusive, dusk exclusive",[false,true,true,false],day)
	var night := Passives.exposure(23*HOUR,base,config)
	check("night outside is dark for all three predicates",true,not night.sun and not night.light and not night.regen_light)
	var pose := preload("res://scripts/move/placement_authority.gd").new()
	pose._actor_scope = scope
	pose._state = {"physical":{"mode":"swimming"}}
	var wet := Traits.passives({"traits":["regenerate_health/immersed"]},{})
	check("MOVE swim mode enables immersed regeneration",1,Passives.health(wet,dark,pose.swimming(scope),true,config).size())
	check("stale swimming source rejected",false,pose.swimming("retired"))
	pose._state.physical.mode = "standing"
	check("standing in water is insufficient",0,Passives.health(wet,dark,pose.swimming(scope),true,config).size())
	pose.free()
	var prison := Passives.exposure(12*HOUR,World.exposure({"kind":"exterior","prison":true}),config)
	check("unresolved custody requires an owner",false,prison.ok)
	for sheltered in [false,true]:
		var context := World.exposure({"kind":"exterior","prison":true,"sheltered":sheltered})
		var actual := Passives.exposure(12*HOUR,context,config)
		check("custody shelter "+str(sheltered),true,actual.light and actual.sun!=sheltered)
	check("also holy for Fighters Trainer, ordinary building safe",true,World.exposure({"kind":"building","faction":849}).holy and not World.exposure({"kind":"building"}).holy)
	var both := Traits.passives({"traits":["regenerate_health/general","regenerate_health/light","damage/sunlight"]},{})
	check("regeneration before sunlight, no stacking",["career-regeneration","career-sunlight"],Passives.health(both,sun,true,true,config).map(func(p): return p.id))
	check("full health never banks regeneration",[],Passives.health(both,dark,false,false,config))
	check("same preset ability mask",both,Traits.passives({},{"ability_spell_points":16,"regeneration":9}))
	var preset := Traits.combat({},{"attack_modifier":129,"weapon_armor_shields":4<<16,"ability_spell_points":4})
	check("preset attack and hand expertise",Traits.combat({"traits":["bonus_to_hit/undead","phobia/animals","expertise/hand_to_hand","adrenaline_rush"]},{}),preset)
	var rapid := Rest.recovery_traits({"traits":["rapid_healing/light","rapid_healing/darkness"]},{})
	check("combined rapid predicates work in either order","general",rapid.rapid)
	var raw := {"current":{"magicka":23},"maximum":{"magicka":30}}
	check("absorb full component only, self cost limited",[true,false,false],[Counter.refund_fits(raw,7,false,0),Counter.refund_fits(raw,8,false,0),Counter.refund_fits(raw,7,true,6)])
	check("spell flags and explicit condition masks",[3,64,4],[Magic.save_flags({"action":"paralysis"},"magic"),Magic.save_flags({"action":"disease","save_type":"disease"},"magic"),Magic.save_flags({"action":"poison","save_type":"poison"},"poison")])
	var defenses := empty_defense()
	var context := {"racial":defenses,"career":defenses.duplicate(),"willpower":0,"biography":0}
	context.career.resistance = 3
	check("shared resistance counted once",75,Saving.save_score(context,3,save,0).score)
	context.career.resistance = 1
	context.career.low_tolerance = 2
	check("distinct tolerances both apply",50,Saving.save_score(context,3,save,0).score)
	check("disease with spell save adds disease to element",66,Magic.save_flags({"action":"disease","save_type":"spell"},"magic"))
	for action in ["disease","paralysis"]:
		var bit := 64 if action == "disease" else 1
		context.career = empty_defense()
		context.racial = empty_defense()
		context.racial.immunity = bit
		check(action+" racial hard immunity",true,Saving.hard_immune(context,action))
		context.career.low_tolerance = bit
		check(action+" matching low tolerance removes hard block",false,Saving.hard_immune(context,action))
		context.career = empty_defense()
		context.career.critical_weakness = bit
		check(action+" matching critical weakness removes hard block",false,Saving.hard_immune(context,action))
		context.career = empty_defense()
		context.career.immunity = bit
		context.racial.immunity = 0
		check(action+" career hard immunity before main save",true,Saving.hard_immune(context,action))
	for id in ["dungeon-orc","dungeon-centaur","dungeon-orc-warlord"]:
		check("DFU Human affinity excludes "+id,"none",read("combat.physical","profiles",id).group)
	check("real animal, human and undead groups",["animals","humanoid","undead"],["dungeon-rat","dungeon-thief","dungeon-skeleton"].map(func(id): return read("combat.physical","profiles",id).group))
	var invalid := config.duplicate()
	invalid.interval_minutes = 0
	check("invalid passive cadence rejected",true,not preload("res://scripts/magic/definitions.gd").new().validate_record("career-passives",invalid).is_empty())
	holy_references()
	bare_hands()
	deadlines()

func holy_references() -> void:
	var definitions := preload("res://scripts/magic/definitions.gd").new()
	var registry: RefCounted = core.actors.definitions
	var key := "magic.definitions:catalog"
	var row: Dictionary = registry.query("magic.definitions","catalog","career-passives").record
	var input := {key:{"domain":"magic.definitions","path":"catalog","records":{"career-passives":row}}}
	check("stock holy policy requests no geographic rows",[],definitions.reference_targets("geography.inputs",input))
	var broken := preload("res://tests/catalog_projection_faults.gd").fault(input,"magic.definitions")
	var narrow: Dictionary = registry.reference_projection(broken,definitions.declaration())
	var errors := definitions.holy_site_issues(narrow)
	check("missing holy site reported identically",definitions.holy_site_issues(broken),errors)
	check("missing site attributed to override",true,errors.size() == 1 and errors[0].omittable and errors[0].token == "test-missing-holy-site")
	check("test fault left source untouched",[],row.value.holy_interiors)

func bare_hands() -> void:
	var a: RefCounted = core.player_combat
	var switched: bool = a.source().source.kind != "natural"
	if switched: a.request_hand()
	if not a.drawn_intent(): a.request_ready()
	var ready: Dictionary = a.readiness()
	check("forbidden Hand-to-Hand leaves bare fists available",true,ready.ok and ready.source.kind == "natural" and ready.available)
	if ready.ok and ready.source.kind == "natural" and ready.available:
		var result: Dictionary = a.admit("left")
		check("DFU bare-fist attack admitted",true,result.ok)
		if result.ok: a.cancel("test-complete")
	if a.drawn_intent(): a.request_ready()
	if switched: a.request_hand()

func deadlines() -> void:
	var schedule := Passives.new(core.timed_effects)
	schedule._period = 240000
	schedule._policy = config
	schedule._site = World.exposure({"kind":"exterior"})
	schedule._traits = Traits.passives({},{"ability_spell_points":256})
	schedule.schedule_after(6*HOUR-1)
	check("exact dawn boundary",6*HOUR,schedule.next_ms)
	schedule.schedule_after(6*HOUR)
	check("no repeat at dawn",18*HOUR,schedule.next_ms)
	schedule.schedule_after(18*HOUR)
	check("re-evaluate incoming season at midnight",DAY,schedule.next_ms)
	schedule.schedule_after(DAY)
	check("next dawn after dusk",DAY+6*HOUR,schedule.next_ms)
	schedule._outdoor_hours = [7,17,16,8]
	schedule.schedule_after(DAY)
	check("new season moves the next dawn",DAY+7*HOUR,schedule.next_ms)
	schedule._site = World.exposure({"kind":"dungeon"})
	schedule.schedule_after(0)
	check("no indoor magery polling",Passives.Calendar.MAX,schedule.next_ms)
	var planner: RefCounted = core.timed_effects
	var next: int = planner.career.next_ms
	var samples := {}
	for label in ["before","due"]:
		var request := {"reason":"eligible-simulation","endpoint":next-1 if label == "before" else next}
		var started := Time.get_ticks_usec()
		var due := 0
		for n in 1000:
			if planner.calendar_next_due(request).kind == "due": due += 1
		samples[label] = {"usec":Time.get_ticks_usec()-started,"queries":1000,"due":due}
		check("deadline lookups "+label,0 if label == "before" else 1000,due)
	fixture.observations.timing = samples
	check("pure deadline queries retain no dispatch",true,planner.career.next_ms == next and planner.calendar_facade._route.is_empty())

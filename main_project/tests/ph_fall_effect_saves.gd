extends RefCounted
## A single uninterrupted reference course and three independent native saves.
## Only the delivery and lifetimes of the initial effects are controlled.
const Hash = preload("res://scripts/data/variant_resolution.gd")
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Equal = preload("res://scripts/data/actor_input_formats.gd")
const DURATIONS := {"paralysis":60000,"levitation":3000,"slow-fall":9000}

static func install(t: RefCounted) -> void:
	var root: String = t.host.controller.mods.root.path_join("Overrides")
	var policy := {"gravity":18.0,"metres_per_reference_unit":0.8,"maximum_downward_speed":6.75}
	t.write(root.path_join("fall-air.json"),JSON.stringify({"domain":"move.air","path":"policy","operation":"patch","entries":[{"id":"player","value":policy}]}))
	var patches := []
	for file in ["movement_models","timed"]:
		var profiles: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/"+file+".json")).entries
		for entry: Dictionary in profiles:
			if not DURATIONS.has(entry.id): continue
			var profile: Dictionary = entry.value.value
			match entry.id:
				"levitation": profile.traversal.speed = 5.25
				"slow-fall": profile.traversal.speed = 1.375
				"paralysis": profile.maximum_units = 99999
			patches.append({"id":entry.id,"value":{"value":profile}})
	t.write(root.path_join("fall-magic.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":patches}))

func start(t: RefCounted) -> bool:
	var timed: RefCounted = t.core.timed_effects
	var now: int = t.core.calendar.query().timestamp
	var records := {}
	for name: String in DURATIONS:
		var model: Dictionary = timed.model(name)
		t.check("published "+name,true,model.ok)
		if not model.ok: return false
		var p: Dictionary = model.value
		match name:
			"levitation": t.check("custom levitation",5.25,p.traversal.speed)
			"slow-fall": t.check("custom slow fall",1.375,p.traversal.speed)
			"paralysis": t.check("custom paralysis",99999,p.maximum_units)
		timed._serial += 1
		var id := "timed-"+str(timed._serial)
		records[id] = {"id":id,"order":timed._serial,"caster":t.opponent,"spell":"fixture-"+name,
			"component":0,"effect":name,"variant":name+".default","source":Hash.digest([t.opponent,name]),
			"power":1,"percentage":100,"origin":{"kind":"spell","bundle":"fixture-"+name,"level":1},
			"model":p,"signature":Hash.digest(p),"expires_ms":now+DURATIONS[name],"expires_fraction":0}
	var applied: Dictionary = timed._publish(t.opponent,records,"fixture-flight")
	t.check("published timed records",true,applied.ok)
	return applied.ok

func sample(t: RefCounted) -> Dictionary:
	var position: Vector3 = t.core.enemies.placement._bodies[t.opponent].node.global_position
	return {"point":[position.x,position.y,position.z],"hp":t.hp(),"clock":str(t.core.calendar.query().timestamp),
		"rows":t.core.movement.falls.native_rows(),"effects":t.core.timed_effects.persistence.capture_state().states}

func writer(t: RefCounted) -> void:
	if not start(t): return
	var initial := sample(t)
	var expected := {"actor":t.opponent,"effect_saves":[]}
	t.observations.samples = []
	var elapsed := 0
	for phase in ["hover","slow","terminal"]:
		var ticks: int = {"hover":4,"slow":29,"terminal":71}[phase]
		if phase == "terminal":
			# Two uncapped ticks after Slow Fall expires at tick 45.
			await t.tick(49-elapsed)
			var speed: float = t.core.movement.falls.native_rows().get(t.opponent,{}).get("down_speed",0.0)
			await t.tick()
			var next: float = t.core.movement.falls.native_rows().get(t.opponent,{}).get("down_speed",0.0)
			t.observations.ramp = [speed,next]
			t.check("custom gravity in metres per second squared",true,absf((next-speed)*60-18.0*0.8)<0.0001)
			elapsed = 50
		await t.tick(ticks-elapsed)
		elapsed = ticks
		var state := sample(t)
		var row: Dictionary = state.rows.get(t.opponent,{})
		t.observations.samples.append([phase,state.clock,state.point,row,state.effects.get(t.opponent,{}).keys()])
		var ready := false
		match phase:
			"hover": ready = row.is_empty() and state.point == initial.point and state.effects.get(t.opponent,{}).size() == 3
			"slow": ready = is_equal_approx(row.get("down_speed",0.0),1.375) and state.effects.get(t.opponent,{}).size() == 2
			"terminal": ready = is_equal_approx(row.get("down_speed",0.0),5.4) and state.effects.get(t.opponent,{}).size() == 1
		t.check(phase+" before impact",true,ready and t.landings.is_empty() and state.hp == initial.hp)
		if not ready: return
		var identity: Dictionary = await t.save_named(phase)
		if identity.is_empty(): return
		t.check(phase+" capture leaves state unchanged",true,state == sample(t))
		expected.effect_saves.append({"identity":identity,"state":state,"tick":ticks,"phase":phase})
		t.close_picker()
	expected.outcome = await land(t,elapsed)
	if expected.outcome.is_empty(): return
	var result: Dictionary = expected.outcome
	var peak: float = expected.effect_saves[2].state.rows[t.opponent].peak
	t.check("only unprotected fall counts",true,peak < expected.effect_saves[1].state.rows[t.opponent].peak and absf(result.distance-(peak-result.floor_y)/0.8)<0.0001)
	t.check("scaled landing charged once",true,result.damage == int(5*(result.distance-5)) and result.hp == initial.hp-result.damage and result.damage > 0)
	t.write(t.sandbox.path_join("population-expected.json"),Bundle.json_bytes(expected).get_string_from_utf8())

func land(t: RefCounted, elapsed: int) -> Dictionary:
	for i in 150:
		await t.tick()
		elapsed += 1
		if not t.landings.is_empty(): break
	await t.tick(6)
	var falls: RefCounted = t.core.movement.falls
	t.check("one landing, transient state released",true,t.landings.size() == 1 and falls.active.is_empty() and falls.pending.is_empty())
	if t.landings.size() != 1: return {}
	var event: Dictionary = t.landings[0]
	var outcome := {"tick":elapsed,"floor_y":event.impact_base,"distance":event.distance,"damage":event.damage,"hp":t.hp()}
	t.observations.get_or_add("results",[]).append(outcome)
	return outcome

func reader(t: RefCounted, expected: Dictionary) -> void:
	if t.stage == "fall-changed":
		var current: Dictionary = t.core.actors.definitions.query("move.air","policy","player")
		var slow: Dictionary = t.core.timed_effects.model("slow-fall")
		t.check("replacement gravity published",19.0,current.record.value.gravity)
		t.check("replacement slow fall published",1.5,slow.value.traversal.speed)
		if current.record.value.gravity != 19.0 or slow.value.traversal.speed != 1.5: return
		# The last slot has no Slow Fall contribution left. It must reach
		# MOVE's own policy check even though the same mods are installed.
		for save: Dictionary in expected.effect_saves:
			if save.phase == "hover": continue
			await t.load_slot(save.identity)
			var outcome: Dictionary = t.core._receipts.get(t.core.last_intent.id,{}).get("result",{})
			var reason := "invalid_timed_native" if save.phase == "slow" else "invalid_native_movement"
			t.check(save.phase+" rejects incompatible provider",["Failed",reason,false],[outcome.get("kind"),outcome.get("failure_kind"),t.core.snapshot().ready])
			if t.core.snapshot().ready: break
		return
	var observer := func(e: Dictionary):
		if e.actor == t.opponent: t.landings.append(e)
	t.core.movement.falls.landed.connect(observer)
	for save: Dictionary in expected.effect_saves:
		t.landings.clear()
		await t.load_slot(save.identity)
		t.check(save.phase+" cold entry ready",true,t.core.snapshot().ready)
		if not t.core.snapshot().ready: break
		var restored := sample(t)
		t.check(save.phase+" restored pose, HP, fall and live timers",true,Equal.equal_input(restored,save.state) and t.landings.is_empty())
		var result := await land(t,int(save.tick))
		t.check(save.phase+" same impact tick, height, distance, damage and HP",true,Equal.equal_input(result,expected.outcome))
		await t.return_title()
	t.core.movement.falls.landed.disconnect(observer)

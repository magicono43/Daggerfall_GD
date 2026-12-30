extends "res://tests/magic_timed_cases.gd"
## Real paid casting/typed CHAR operations; pool setup and published data only
## are controlled. Fatigue exhaustion has its separate production-owner course.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-resource-v1"; return r
func install_timed() -> void:
	var requested := stage
	if stage == "invalid": stage = "resource-invalid"
	super.install_timed(); stage = requested
	var root: String = host.controller.mods.root.path_join("Mods/Resources")
	var package := manifest("resource.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["spells.json","scenario.json","costs.json","models.json","policy.json"]
	package.capabilities = ["data.magic-definitions-v1","data.m2-scenario-v1","data.magic-casting-v1","data.magic-health-v1"]
	var extra := []
	if stage=="transfer":
		package.capabilities.append("data.magic-timed-v1")
		package.content.append("pulses.json")
		var variants := []
		for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/resource_timed_models.json")).entries:
			if row.id not in ["regenerate-magicka","damage-magicka-over-time"]: continue
			var rule: Dictionary = row.value.value
			rule.pulse.magnitude = "fixed"
			rule.pulse.defense = "save-each-pulse" if row.id=="damage-magicka-over-time" else "full-after-admission"
			rule.recipients = "living-others"
			variants.append({"id":row.id,"value":{"value":rule}})
			extra.append(authored("external-"+row.id,"projectile","magic",[timed_component(row.id,1,3)]))
		write(root.path_join("pulses.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":variants}))
		package.capabilities.append("data.magic-attribute-v1")
		package.content.append("linked.json")
		var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/attribute_models.json")).entries.filter(func(e): return e.id=="transfer-agility")[0].value.value
		profile.recipients = "living-others"
		profile.dispellable = false
		profile.healable = false
		profile.link = {"minutes":1,"metres":20,"clock":"calendar","endpoints":"player-from-enemy","range":"admission","end":"deadline-or-endpoint","budget":"equal","source":"released","power":"after-defense","pause":"freeze","transition":"while-resident"}
		write(root.path_join("linked.json"),JSON.stringify({"domain":"magic.attribute","path":"profiles","operation":"patch","entries":[{"id":"transfer-agility","value":{"value":profile}}]}))
		extra.append(authored("resource-link","projectile","magic",[component("transfer-agility",3)]))
	for spec in [["resource-hit-fatigue","damage-fatigue",3],["resource-heal-fatigue","heal-fatigue",5],["resource-hit-magicka","damage-magicka",12],["resource-heal-magicka","heal-magicka",12],["resource-unsafe-fatigue","damage-fatigue",15625001]]:
		extra.append(authored(spec[0],"self","magic",[component(spec[1],spec[2])]))
	for spec in [["resource-transfer-health","transfer-health",8],["resource-transfer-fatigue","transfer-fatigue",2],["resource-transfer-magicka","transfer-magicka",12]]:
		extra.append(authored(spec[0],"projectile","magic",[component(spec[1],spec[2])]))
	extra.append(authored("resource-transfer-receiver-bundle","projectile","magic",[component("transfer-health",8),component("transfer-health",8)]))
	for pool in ["fatigue","magicka"]:
		extra.append(authored("resource-regenerate-"+pool,"self","magic",[timed_component("regenerate-"+pool,3,5)]))
		extra.append(authored("resource-periodic-damage-"+pool,"self","magic",[timed_component("damage-"+pool+"-over-time",2,5)]))
	var models := []
	if stage in ["mod","invalid"]:
		var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/resource_health_models.json")).entries.filter(func(e: Dictionary): return e.id == "heal-fatigue")[0].value
		var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/resource_spells.json")).entries.filter(func(e: Dictionary): return e.id == "heal-fatigue")[0].value
		template.value.unit = "display-points"
		if stage == "invalid": template.value.unit = "guessed-points"
		models.append({"id":"resource-custom-fatigue","value":template})
		definition.variants = ["resource-custom-fatigue.default"]; definition.label = "Renamed resource repair"
		extra.append({"id":"resource-custom-fatigue","value":definition})
		extra.append(authored("resource-custom-fatigue-spell","self","magic",[component("resource-custom-fatigue",3)]))
		if stage == "mod": write(host.controller.mods.root.path_join("Overrides/resource-units.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"resource-custom-fatigue","value":{"value":template.value.merged({"unit":"internal-64"},true)}}]}))
	if stage == "mod":
		var transfer_profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/resource_health_models.json")).entries.filter(func(e: Dictionary): return e.id == "transfer-health")[0].value.value
		transfer_profile.transfer.denominator = 2
		package.content.append("transfer-policy.json")
		write(root.path_join("transfer-policy.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"transfer-health","value":{"value":transfer_profile}}]}))
	if stage == "basic":
		package.capabilities.append_array(["data.npc-archetypes-v1","data.npc-spellcasting-v1"])
		package.content.append_array(["resource-ai.json","resource-actor.json"])
		var ai: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
		# The test shaman has no bow. Shared stock tactics must still serve archers.
		ai.order = ["self","bow"]; ai["self"].odds = {"numerator":1,"denominator":1}
		write(root.path_join("resource-ai.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[{"id":"stock-caster","value":ai}]}))
		write(root.path_join("resource-actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":["resource-heal-fatigue","resource-regenerate-magicka"]}}}]}))
		package.content.append("resource-purposes.json")
		var purposes := []
		for id in ["resource-heal-fatigue","resource-regenerate-magicka"]: purposes.append({"id":id,"value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"buff-self","provenance":{"fixture":"Actual autonomous selected-pool recovery with full health"}}})
		write(root.path_join("resource-purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":purposes}))
	var costs := []
	for row: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/resource_costs.json")).entries:
		var price: Dictionary = row.value.duplicate(true)
		for part: Dictionary in price.value.components.values(): part.a = 0; part.b = 1; part.offset = 0
		costs.append({"id":row.id,"value":{"value":price.value}})
	if stage in ["mod","invalid"]:
		package.content.append("custom-cost.json")
		write(root.path_join("custom-cost.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":[{"id":"resource-custom-fatigue","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"restoration","components":{"magnitude":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Custom resource units, ordinary minimum payment"}}}]}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":costs}))
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"add","entries":models}))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/health.json")).entries[0].value.value
	policy.save.minimum = 0; policy.save.maximum = 0
	write(root.path_join("policy.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":policy,"provenance":{"fixture":"Explicit zero save score isolates authoritative loss/gain and units; real save still draws"}}}]}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":extra}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for spell: Dictionary in extra:
		if spell.value.kind == "spell": grants.append({"spell":spell.id,"source":"resource-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "resource.fixture" and e.enabled): host.controller.mods.edit("resource.fixture","toggle")
func entry_state(previous: Dictionary, current: Dictionary, reason: String) -> void:
	super.entry_state(previous,current,reason)
	if not observations.has("entry_trace"): observations["entry_trace"] = []
	observations.entry_trace.append({"phase":current.phase,"reason":reason})
func value(actor: String, pool: String) -> int: return int(core.actors.vital_projection(core.snapshot().session,actor).current[pool])
func maximum(actor: String, pool: String) -> int: return int(core.actors.vital_projection(core.snapshot().session,actor).maximum[pool])
func resource_cast(spell: String, refill_mana := false) -> bool:
	if refill_mana: refill()
	var began := begin_spell(spell)
	check("real resource cast begins "+spell,true,began.ok)
	if not began.ok: observations[spell] = began; return false
	var released := tick(200)
	check("real resource cast releases "+spell,true,released.ok)
	if not released.ok: observations[spell] = released; return false
	check("resource recovery settles "+spell,true,tick(100).ok)
	return true
func retry_stock() -> bool:
	core.gates.release(hold,"casting-test"); hold = 0; shell.retry_magic_timing()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return core.casting._work.is_empty() and core.casting._step.is_empty() and shell.message.is_empty()
func face_npc() -> String:
	var roster: Array = core.enemies.sensory_roster(core.snapshot().session)
	if roster.is_empty(): return ""
	var npc: String = roster[0]; var ctx: Dictionary = core.casting.world.context()
	var direction: Vector3 = (ctx.poses[npc].position-ctx.poses[core.player_actor].eye).normalized()
	check("resource shot uses actual view authority",true,shell.view.place_facing(core.snapshot().session,{"version":1,"yaw":rad_to_deg(atan2(direction.x,-direction.z)),"pitch":-rad_to_deg(asin(clampf(direction.y,-1,1)))}))
	return npc
func clear_effects() -> void:
	var ids: Array = core.timed_effects._states.get(core.player_actor,{}).keys()
	if not ids.is_empty(): selected_remove(ids,"resource-clear-"+str(core.timed_effects._revision))
func advance_to(timestamp: int) -> bool:
	for i in 600:
		var clock: Dictionary = core.calendar.query()
		if int(clock.timestamp) >= timestamp: return true
		var ms: int = clampi(ceili(float(timestamp-int(clock.timestamp))*1000000.0/float(clock.rate_units)),1,1000)
		var step := tick(ms)
		if not step.ok: observations.time_failure = step; return false
	return false
func basic_checks() -> void:
	var actor: String = core.player_actor
	set_pool(actor,"fatigue",1000); refill(); var hp: int = health()
	var heal_choice: Dictionary = selection(actor,"resource-heal-fatigue")
	check("resource buff-self AI uses selected fatigue deficit",true,core.health_effects.ai_useful(core.snapshot().session,actor,actor,heal_choice.settings,{"purpose":"buff-self"}).useful)
	await resource_cast("resource-hit-fatigue")
	check("fatigue display magnitude converts exactly once",808,value(actor,"fatigue"))
	check("fatigue damage leaves health unchanged",hp,health())
	check("actual damage event uses internal fatigue units","internal-64",outcomes.back().unit)
	check("actual damage event reports exact typed loss",192,outcomes.back().actual)
	await resource_cast("resource-heal-fatigue",true)
	check("fatigue healing uses the same single conversion",1128,value(actor,"fatigue"))
	set_pool(actor,"fatigue",maximum(actor,"fatigue")); var count: int = outcomes.size()
	check("resource buff-self AI rejects full selected pool",false,core.health_effects.ai_useful(core.snapshot().session,actor,actor,heal_choice.settings,{"purpose":"buff-self"}).useful)
	await resource_cast("resource-heal-fatigue",true)
	check("full fatigue discards excess healing",maximum(actor,"fatigue"),value(actor,"fatigue"))
	check("full fatigue reports truthful zero gain",0,outcomes.back().actual)
	check("ordinary zero gain still emits one real outcome",count+1,outcomes.size())
	set_pool(actor,"magicka",30); var actual_mana: int = mana(); await resource_cast("resource-hit-magicka")
	check("cast payment precedes magicka damage",actual_mana-5-12,mana())
	check("magicka damage never changes health",hp,health())
	set_pool(actor,"magicka",10); await resource_cast("resource-hit-magicka")
	check("magicka damage saturates at zero without health loss",0,mana())
	check("zero magicka remains living",hp,health())
	var harm_choice: Dictionary = selection(actor,"resource-hit-magicka")
	var utility_draws: Dictionary = core.randomness.snapshot().sources.magic
	check("resource AI skips empty selected pool",false,core.health_effects.ai_useful(core.snapshot().session,actor,actor,harm_choice.settings,{"purpose":"harm"}).useful)
	check("resource AI assigns no defensive or magnitude draws",utility_draws,core.randomness.snapshot().sources.magic)
	set_pool(actor,"magicka",10); await resource_cast("resource-heal-magicka")
	check("magicka recovery caps current pool after real cost",17,mana())
	shell.vitals_view.refresh()
	if not await open_labeled_details(): return
	check("stock vitals handler opens exact details","vitals_details",shell.windows.top().get("window"))
	check("presentation projects authoritative fatigue scale",64,core.actors.presentation_projection(core.snapshot().session,actor).fatigue_scale)
	check("stock fatigue details use displayed points","Fatigue  100 / 100",shell.vitals_view._details.get_child(1).text)
	set_pool(actor,"fatigue",1); shell.vitals_view.refresh()
	check("one internal fatigue unit stays visible","Fatigue  0.015625 / 100",shell.vitals_view._details.get_child(1).text)
	check("fatigue formatting leaves authoritative current unchanged",1,value(actor,"fatigue"))
	check("fatigue formatting preserves internal pool bar ratio",true,is_equal_approx(shell.vitals_view._bars.fatigue.value,100.0/6400.0))
	set_pool(actor,"fatigue",maximum(actor,"fatigue")); shell.vitals_view.refresh()
	if DisplayServer.get_name() != "headless": await frames(3); await shot("resource-pool-details")
	shell.vitals_view.close_details()
	restore_game_cursor()
	set_pool(actor,"magicka",10); var before: int = mana()
	check("oversized fatigue can be inspected/readied",true,begin_spell("resource-unsafe-fatigue").ok)
	var draws: Dictionary = core.randomness.snapshot().sources.magic
	tick(200)
	check("unsafe converted amount is rejected before debit",before,mana())
	check("unsafe converted amount draws no magnitude",draws,core.randomness.snapshot().sources.magic)
	check("unsafe request publishes no cast payload",{},core.health_effects._pending)
	await autonomous_recovery_checks()
func autonomous_recovery_checks() -> void:
	var npc: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	set_pool(npc,"health",maximum(npc,"health")); set_pool(npc,"fatigue",maximum(npc,"fatigue")-64); set_pool(npc,"magicka",20)
	for i in 160:
		var step := tick(50)
		if not step.ok: observations.resource_ai_failure = step; break
		var fatigue := outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == npc and e.pool == "fatigue" and e.action == "heal" and e.actual == 64)
		var magicka := outcomes.any(func(e: Dictionary): return e.caster == npc and e.target == npc and e.pool == "magicka" and e.get("periodic",false) and e.actual == 3)
		if fatigue and magicka: break
	check("autonomous resource AI intervals settle",false,observations.has("resource_ai_failure"))
	check("autonomous resource AI heals fatigue despite full health",maximum(npc,"fatigue"),value(npc,"fatigue"))
	check("autonomous resource AI selects actual magicka regeneration",true,core.timed_effects._states.get(npc,{}).values().any(func(r: Dictionary): return r.effect == "regenerate-magicka"))
	check("autonomous resource casts pay both ordinary costs",13,value(npc,"magicka"))
	var count: int = ai_starts.filter(func(e: Dictionary): return e.actor == npc).size()
	tick(1000)
	check("resource AI avoids full-pool and early source recast",count,ai_starts.filter(func(e: Dictionary): return e.actor == npc).size())
	check("resource AI leaves health unchanged",maximum(npc,"health"),value(npc,"health"))
	observations.resource_ai_starts = ai_starts.filter(func(e: Dictionary): return e.actor == npc)
func linked_checks(npc: String) -> void:
	var actor: String = core.player_actor
	var session: String = core.gates.session
	var victim: int = core.actors.attribute_projection(session,npc,"agility").live
	var receiver: int = core.actors.attribute_projection(session,actor,"agility").live
	refill()
	check("link begins",true,begin_spell("resource-link").ok)
	check("link releases projectile",true,tick(200).ok)
	core.health_effects.transfer.faults.after_target = true
	var delivered := tick(1000)
	check("link receiver waits for recovery",false,delivered.ok)
	check("link loss is applied once",victim-3,core.actors.attribute_projection(session,npc,"agility").live)
	if delivered.ok:
		core.health_effects.transfer.faults.clear()
		return
	check("receiver resumes through common delivery",true,retry_stock())
	check("no duplicate linked harm",victim-3,core.actors.attribute_projection(session,npc,"agility").live)
	check("same linked budget",receiver+3,core.actors.attribute_projection(session,actor,"agility").live)
	var persist: RefCounted = core.timed_effects.persistence
	var saved: Dictionary = persist.capture_state()
	var valid: Dictionary = persist.save_validate(saved)
	observations.link_validation = valid
	check("both live endpoints validate",true,valid.ok)
	if not saved.states.has(actor): return
	var linked: Array = saved.states[actor].values().filter(func(r): return r.origin.kind=="link")
	if linked.is_empty(): return
	saved.states.erase(npc)
	check("missing link endpoint refused",false,persist.save_validate(saved).ok)
	check("link reaches shared deadline",true,advance_to(int(linked.front().expires_ms)))
	check("victim temporary penalty ends",victim,core.actors.attribute_projection(session,npc,"agility").live)
	check("caster temporary bonus ends",receiver,core.actors.attribute_projection(session,actor,"agility").live)

func pulse_defense_checks(npc: String) -> void:
	for effect in ["damage-magicka-over-time","regenerate-magicka"]:
		var recurring: bool = effect=="damage-magicka-over-time"
		face_npc()
		set_pool(npc,"magicka",3 if recurring else 0)
		if not await resource_cast("external-"+effect,true): return
		check("external pulse reaches recipient "+effect,true,tick(1000).ok)
		var rows: Array = core.timed_effects._states.get(npc,{}).values().filter(func(r):return r.effect==effect)
		check("one periodic incumbent "+effect,1,rows.size())
		if rows.is_empty(): return
		var r: Dictionary = rows.front().duplicate(true)
		check("admission and initial intake "+effect,2 if recurring else 1,value(npc,"magicka"))
		var persist: RefCounted = core.timed_effects.persistence
		var saved: Dictionary = persist.capture_state()
		check("periodic source preflight "+effect,true,persist.save_validate(saved).ok)
		if recurring:
			saved.states[npc][r.id].periodic.save_origin = "potion"
			check("external dose substitution refused",false,persist.save_validate(saved).ok)
			core.health_effects.periodic.faults.after_intake = true
		var draws: int = core.randomness.snapshot().sources.magic.logical_count
		var advanced := advance_to(core.timed_effects._pulse_due(r))
		check("only assigned recurring intake waits",not recurring,advanced)
		if recurring:
			core.gates.release(hold,"casting-test")
			var resumed: Dictionary = shell.retry_calendar_settlement()
			hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
			check("resume accepted recurring intake",true,resumed.ok)
		check("one save only on recurring policy "+effect,int(recurring),int(core.randomness.snapshot().sources.magic.logical_count)-draws)
		check("one scheduled intake "+effect,1 if recurring else 2,value(npc,"magicka"))
		check("policy expires normally "+effect,true,advance_to(core.timed_effects._due(r)))
		check("released pulse work "+effect,true,core.health_effects.periodic.work.is_empty() and not core.timed_effects._states.get(npc,{}).has(r.id))

func transfer_checks() -> void:
	var actor: String = core.player_actor; var npc := face_npc()
	if npc.is_empty(): check("resident transfer recipient exists",true,false); return
	await linked_checks(npc)
	await pulse_defense_checks(npc)
	face_npc()
	set_pool(npc,"fatigue",1000); set_pool(actor,"fatigue",1000)
	await resource_cast("resource-transfer-fatigue",true); check("fatigue projectile resolves",true,tick(1000).ok)
	check("fatigue transfer target loses exactly128 internal units",872,value(npc,"fatigue"))
	check("fatigue transfer receiver gains internal units without anotherx64",1128,value(actor,"fatigue"))
	set_pool(npc,"fatigue",100); set_pool(actor,"fatigue",1000); face_npc()
	await resource_cast("resource-transfer-fatigue",true); tick(1000)
	check("unsupported NPC fatigue depletion mutates no target pool",100,value(npc,"fatigue"))
	check("unsupported NPC fatigue depletion creates no receiver gain",1000,value(actor,"fatigue"))
	check("unsupported NPC fatigue depletion is explicit","unsupported-npc-fatigue-depletion",resolutions.back().reason)
	set_pool(npc,"fatigue",1000); set_pool(actor,"fatigue",maximum(actor,"fatigue")-2); face_npc()
	await resource_cast("resource-transfer-fatigue",true); tick(1000)
	check("full receiver does not reduce target attack",872,value(npc,"fatigue"))
	check("transfer discards gain beyond receiver capacity",maximum(actor,"fatigue"),value(actor,"fatigue"))
	set_pool(npc,"magicka",3); set_pool(actor,"magicka",10); face_npc()
	await resource_cast("resource-transfer-magicka"); tick(1000)
	check("modded magicka transfer saturates target",0,value(npc,"magicka"))
	check("modded magicka transfer gains only actual loss after cast payment",8,mana())
	set_pool(npc,"health",40); set_pool(actor,"health",20); face_npc(); refill()
	check("paired transfer begins before injected callback loss",true,begin_spell("resource-transfer-health").ok)
	check("paired transfer releases projectile",true,tick(200).ok)
	core.health_effects.transfer.faults.after_target = true
	check("target commitment can precede technical pair recovery",false,tick(1000).ok)
	check("target loss is already committed once",32,value(npc,"health"))
	check("receiver has not gained before paired recovery",20,health())
	var rng: Dictionary = core.randomness.snapshot().sources.magic
	check("unfinished pair blocks native capture",false,core.health_effects.capture_ready())
	check("exact pair recovery settles through stock handler",true,retry_stock())
	check("paired retry does not repeat target loss",32,value(npc,"health"))
	check("paired retry restores only retained actual loss",28,health())
	check("paired retry repeats no magic rolls",rng,core.randomness.snapshot().sources.magic)
	check("paired recovery releases target and gain receipts",0,core.actors._actors[actor].record.vitals.receipt_count)
	check("paired recovery releases processing tree",{},core.health_effects._pending)
	set_pool(npc,"health",40); set_pool(actor,"health",20); face_npc(); refill()
	check("gain acknowledgement failure cast begins",true,begin_spell("resource-transfer-health").ok)
	check("gain acknowledgement failure releases",true,tick(200).ok)
	core.health_effects.transfer.faults.after_gain = true
	check("committed receiver gain can await exact recovery",false,tick(1000).ok)
	check("receiver gain already committed once",28,health())
	check("target loss settled before receiver gain",32,value(npc,"health"))
	rng = core.randomness.snapshot().sources.magic
	check("gain acknowledgement retries through stock handler",true,retry_stock())
	check("gain retry cannot heal twice",28,health())
	check("gain retry cannot damage twice",32,value(npc,"health"))
	check("gain retry draws no new rolls",rng,core.randomness.snapshot().sources.magic)
	check("completed gain releases all CHAR receipts",0,core.actors._actors[actor].record.vitals.receipt_count)
	# One real paid bundle proves both boundaries: the first target loss is already
	# committed when its receiver retires; its second entry must reject before loss.
	var scope: String = core.snapshot().session
	check("NPC transfer grants replace through real book owner",true,core.magic.release_npc(core.provider,scope,npc).ok)
	check("NPC transfer grant admitted",true,core.magic.initialize_npc(core.provider,scope,npc,[{"spell":"resource-transfer-receiver-bundle","source":"resource-receiver-boundary","protected":false}]).ok)
	set_pool(npc,"magicka",maximum(npc,"magicka")); set_pool(actor,"health",40)
	var ctx: Dictionary = core.casting.world.context()
	var aim := {"origin":ctx.poses[npc].eye,"direction":(ctx.poses[actor].position-ctx.poses[npc].eye).normalized()}
	check("real NPC transfer readies",true,npc_selection(npc,"resource-transfer-receiver-bundle",aim).ok)
	check("real NPC transfer begins",true,attempt_cast(npc).ok)
	check("real NPC transfer releases",true,tick(200).ok)
	check("receiver flight remains in real geometry before impact",true,not core.casting._flights.is_empty())
	core.health_effects.transfer.faults.after_target = true
	check("first bundle entry retains actual target loss",false,tick(1000).ok)
	check("first target loss commits before receiver retirement",32,health())
	var resident: Dictionary = core.enemies._residents[core.enemies._actors[npc]]
	check("actual NPC owner cancels receiver representation","cancelled",core.enemies.cancel(resident.owner.get_ref(),scope,resident.request.operation).kind)
	check("released transfer finishes without receiver",true,retry_stock())
	check("retired receiver gains no recovery","receiver-retired",outcomes.back().receiver_kind)
	check("retired receiver reports truthful zero gain",0,outcomes.back().gain)
	check("later entry rejects absent receiver before additional target mutation",32,health())
	check("absent receiver has explicit normal resolution","receiver-unavailable",resolutions.back().kind)
	check("absent receiver releases current delivery",{},core.health_effects._pending)
func periodic_checks() -> void:
	var actor: String = core.player_actor
	set_pool(actor,"fatigue",1000); set_pool(actor,"magicka",20)
	await resource_cast("resource-regenerate-fatigue")
	await resource_cast("resource-regenerate-magicka")
	check("fatigue regeneration applies initial typed gain",1192,value(actor,"fatigue"))
	check("magicka regeneration accounts real cost and initial gain",13,mana())
	var rows: Array = core.timed_effects._states.get(actor,{}).values()
	check("separate pool sources remain independently active",2,rows.size())
	var next: int = rows.map(func(r: Dictionary): return core.timed_effects._pulse_due(r)).min()
	var mana_before: int = mana(); var fatigue_before: int = value(actor,"fatigue")
	check("next resource pulses use actual chronological dispatcher",true,advance_to(next))
	check("next fatigue pulse converts once",fatigue_before+192,value(actor,"fatigue"))
	check("next magicka pulse reaches its own pool",mana_before+3,mana())
	var phase: int = core.timed_effects._states[actor].values().filter(func(r: Dictionary): return r.model.pool == "fatigue")[0].periodic.next_ms
	fatigue_before = value(actor,"fatigue"); await resource_cast("resource-regenerate-fatigue",true)
	check("compatible recast adds no immediate regeneration",fatigue_before,value(actor,"fatigue"))
	check("compatible recast preserves next pulse",phase,core.timed_effects._states[actor].values().filter(func(r: Dictionary): return r.model.pool == "fatigue")[0].periodic.next_ms)
	check("resource timed capture validates units/power",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)
	var oversized: Dictionary = core.timed_effects.persistence.capture_state()
	var invalid_row: Dictionary = oversized.states[actor].values().filter(func(r: Dictionary): return r.model.pool == "fatigue")[0]
	invalid_row.periodic.magnitude.base_min = 15625001; invalid_row.periodic.magnitude.base_max = 15625001
	invalid_row.periodic.fixed_raw = 15625001; invalid_row.power = 15625001
	check("native rejects periodic raw power unsafe after fatigue conversion",false,core.timed_effects.persistence.save_validate(oversized).ok)
	clear_effects()
	set_pool(actor,"fatigue",1000); set_pool(actor,"magicka",25)
	await resource_cast("resource-periodic-damage-fatigue"); await resource_cast("resource-periodic-damage-magicka")
	check("ongoing fatigue damage initial payload converts once",872,value(actor,"fatigue"))
	check("ongoing magicka damage initial payload follows both paid costs",13,mana())
	rows = core.timed_effects._states[actor].values()
	next = rows.map(func(r: Dictionary): return core.timed_effects._pulse_due(r)).min()
	check("ongoing resource damage uses genuine scheduled pulse",true,advance_to(next))
	check("ongoing fatigue next payload converts once",744,value(actor,"fatigue"))
	check("ongoing magicka next payload changes its own current pool",11,mana())
	clear_effects()
func terminal_transfer_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var npc: String = core.enemies.sensory_roster(scope)[0]
	check("terminal transfer previous NPC book releases",true,core.magic.release_npc(core.provider,scope,npc).ok)
	check("terminal transfer real NPC grant",true,core.magic.initialize_npc(core.provider,scope,npc,[{"spell":"resource-transfer-health","source":"terminal-resource-pair","protected":false}]).ok)
	set_pool(actor,"health",3); set_pool(npc,"health",10); set_pool(npc,"magicka",maximum(npc,"magicka"))
	var ctx: Dictionary = core.casting.world.context()
	var aim := {"origin":ctx.poses[npc].eye,"direction":(ctx.poses[actor].position-ctx.poses[npc].eye).normalized()}
	check("terminal NPC transfer readies through shared caster",true,npc_selection(npc,"resource-transfer-health",aim).ok)
	check("terminal NPC transfer deliberately begins",true,attempt_cast(npc).ok)
	check("terminal NPC transfer releases real projectile",true,tick(200).ok)
	var hit := tick(1000)
	observations.terminal_transfer = {"result":hit,"state":core.snapshot(),"pending":core.health_effects._pending.duplicate(true)}
	check("terminal transfer releases actual player death without recovery loop",true,hit.ok)
	check("terminal transfer confirms actual CORE player death","dead",core.snapshot().status)
	check("terminal transfer performs no new heal after session terminal",10,value(npc,"health"))
	check("terminal transfer releases current MAGIC delivery",{},core.health_effects._pending)
	check("terminal transfer leaves no outstanding target vital receipt",0,core.actors._actors[actor].record.vitals.receipt_count)
	if not outcomes.is_empty():
		check("terminal transfer retains truthful actual target loss",3,outcomes.back().actual)
		check("terminal transfer reports settled death",true,outcomes.back().death)
		check("terminal transfer explicitly classifies receiver lifetime","session-terminal",outcomes.back().receiver_kind)
	else: check("terminal transfer still publishes its real outcome",true,false)
func mod_checks() -> void:
	var actor: String = core.player_actor
	set_pool(actor,"fatigue",1000); await resource_cast("resource-custom-fatigue-spell",true)
	check("loose unit override reaches actual custom effect",1003,value(actor,"fatigue"))
	check("custom unit override preserves precedence","@loose",core.magic.definitions.query("magic.health","profiles","resource-custom-fatigue").record.winner.provider)
	var detached: Dictionary = core.health_effects.model("resource-custom-fatigue"); detached.value.pool = "health"
	check("resolved resource model is detached","fatigue",core.health_effects.model("resource-custom-fatigue").value.pool)
	if host.fixture.get("measure_queries",false):
		var started_usec := Time.get_ticks_usec(); var builds: int = host.controller.providers.magic_data.builds
		var rolls: Dictionary = core.randomness.snapshot(); var custom: Dictionary = selection(actor,"resource-custom-fatigue-spell")
		for i in 1000: core.health_effects.compatibility(custom.settings)
		observations.resource_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started_usec,"index_builds":host.controller.providers.magic_data.builds,"composition":"Complete current adapters/classic catalog; real resource effect, detached resolved models and cost fingerprints"}
		check("resource point compatibility never rebuilds DATA catalog",builds,host.controller.providers.magic_data.builds)
		check("resource point queries draw no gameplay RNG",rolls,core.randomness.snapshot())
	var npc := face_npc()
	if npc.is_empty(): check("mod transfer has real recipient",true,false); return
	set_pool(npc,"health",40); set_pool(actor,"health",20)
	await resource_cast("resource-transfer-health",true); tick(1000)
	check("declared mod ratio preserves actual target loss",32,value(npc,"health"))
	check("declared mod ratio floors recovery in matching pool units",24,health())
	set_pool(npc,"health",3); set_pool(actor,"health",20); face_npc()
	await resource_cast("resource-transfer-health",true); tick(1000)
	check("overkill transfer reports authoritative actual loss",3,outcomes.back().actual)
	check("overkill ratio uses actual three points and floors once",21,health())
	check("overkill health consequence is settled",true,outcomes.back().death)
func native_checks(reader := false) -> void:
	if not reader:
		set_pool(core.player_actor,"fatigue",1000); set_pool(core.player_actor,"magicka",20)
		await resource_cast("resource-regenerate-fatigue"); await resource_cast("resource-regenerate-magicka")
		var expected := current_timed_facts()
		if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
		var slot := await save_named("Resource regeneration")
		check("real resource native snapshot commits",true,not slot.is_empty())
		if slot.is_empty(): observations.save_failure = {"state":core.snapshot(),"message":shell.message}; return
		expected["identity"] = slot; write(sandbox.path_join("resource-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
		if shell.save_picker.active(): shell.save_picker.back()
		if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	var expected: Dictionary = preload("res://scripts/save/bounded_json.gd").normalize(JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("resource-native-expected.json"))))
	_native_origin = core.snapshot().session; _pause_native = true
	var count: int = outcomes.size(); await load_slot(expected.identity); expected.erase("identity")
	check("resource native restore reaches ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("native restores exact current sources/pools/practice without fresh pulse",expected,current_timed_facts())
	check("native emits no startup resource mutation",count,outcomes.size())
	var rows: Array = core.timed_effects._states.get(core.player_actor,{}).values()
	var next: int = rows.map(func(r: Dictionary): return core.timed_effects._pulse_due(r)).min()
	var fatigue_before: int = value(core.player_actor,"fatigue"); var mana_before: int = mana()
	check("restored pulse proceeds through real dispatcher",true,advance_to(next))
	check("restored fatigue gain retains units once",fatigue_before+192,value(core.player_actor,"fatigue"))
	check("restored magicka gain uses current pool",mana_before+3,mana())
	clear_effects()
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete resource content validates",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		observations.publication_failure = host.controller.prepared_content
		check("unsupported resource unit rejects explicitly",true,str(host.controller.prepared_content).contains("input unit"))
		check("invalid resource candidate publishes no partial catalog",true,host.controller.providers.magic_data._index.is_empty())
		return result()
	if not host.controller.prepared_content.ok: observations.publication_failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved); core.casting.started.connect(started)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage == "native-reader": await native_checks(true); return result()
	start_scenario(); await wait_entry(); await frames(3)
	check("ordinary PH enters with resource owners",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message}; return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	match stage:
		"basic": await basic_checks()
		"transfer": await transfer_checks()
		"terminal": terminal_transfer_checks()
		"periodic": await periodic_checks()
		"mod": await mod_checks()
		"native": await native_checks()
	observations.outcomes = outcomes.duplicate(true); observations.resolutions = resolutions.duplicate(true)
	if hold != 0: core.gates.release(hold,"casting-test"); hold = 0
	if not core.snapshot().session.is_empty(): await return_title()
	return result()

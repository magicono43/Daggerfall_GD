extends "res://tests/magic_timed_cases.gd"
## Real publication, geometry, paid casts and health owners. Controlled consumers
## isolate COMBAT/MOVE intake and a lost prevention callback; they do not replace MAGIC.
var physical := DamageConsumer.new()
var falling := DamageConsumer.new()
var prevention := Prevention.new()
var captured_hands := {}
class DamageConsumer:
	extends RefCounted
	var core: WeakRef
	var caller := ""
	var serial := 0
	var request := {}
	func vital_operation_current(r: Dictionary) -> bool: return request == r
	func hit(actor: String, amount: int, cause := "hit") -> Dictionary:
		var c: RefCounted = core.get_ref(); var v: Dictionary = c.actors.vital_projection(c.snapshot().session,actor)
		serial += 1
		request = {"schema":"vital-intake-v1","session":c.snapshot().session,"actor":actor,"caller":caller,"operation":"defense-hit-"+str(serial),"content":v.content,"revision":v.revision,"pool":"health","unit":"points","action":"damage","amount":amount,"attribution":{"source":"controlled-defense-attacker","cause":cause,"component":"fixture"}}
		return c.actors.vital_intake(self,request)
	func retry() -> Dictionary: return core.get_ref().actors.vital_intake(self,request)
	func release() -> Dictionary:
		var a: RefCounted = core.get_ref().actors
		var r: Dictionary = a.acknowledge_vital(self,request)
		if r.ok: r = a.release_vital(self,request)
		if r.ok: request.clear()
		return r
class Prevention:
	extends RefCounted
	var core: WeakRef
	var lose := false
	var last := {}
	var probes := {}
	func lethal_sources(context: Dictionary) -> Dictionary:
		last = context.duplicate(true)
		var c: RefCounted = core.get_ref()
		probes = {"prepare":c.timed_effects.shields.prepare(c.actors,context.event,"MAGIC"),"commit":c.timed_effects.shields.commit(c.actors,context.event)}
		c.timed_effects.shields.cancel(c.actors,context.event)
		if lose: lose = false; return {"ok":false,"reason":"Controlled unavailable catalog"}
		return {"ok":true,"provider":"defense-test-prevention","revision":1,"sources":[{"id":"controlled-life","revision":1,"priority":0}]}
	func lethal_evaluate(_context: Dictionary) -> Dictionary: return {"ok":true,"source":"controlled-life","revision":1,"success":true,"receipt":{"assigned":true}}
	func lethal_consume(_context: Dictionary) -> Dictionary: return {"ok":true,"source":"controlled-life","revision":1,"receipt":{"settled":true}}
	func release_lethal_event(_request: Dictionary) -> Dictionary: return {"ok":true}
class DefenseEntry:
	extends "res://tests/magic_health_cases.gd".HealthEntry
	var physical: RefCounted
	var falling: RefCounted
	var prevention: RefCounted
	func _install_laboratory() -> void:
		super._install_laboratory()
		_inventory_services = _inventory_services.filter(func(s: Dictionary): return not s.has("death_prevention"))
		_inventory_services.append_array([
			{"role":"defense-physical-fixture","owner":"COMBAT","lifetime":"session","ready":true,"required":true,"provider":physical,"vital_intake":"defense-physical"},
			{"role":"defense-fall-fixture","owner":"MOVE","lifetime":"session","ready":true,"required":true,"provider":falling,"vital_intake":"defense-fall"},
			{"role":"defense-prevention-fixture","owner":"CHAR","lifetime":"session","ready":true,"required":true,"provider":prevention,"death_prevention":"defense-test-prevention"}])
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-defense-v1"; return r
func resistance(effect: String, chance: int, units := 6) -> Dictionary:
	return {"effect":effect,"variant":effect+".default","settings":{"duration":{"base":units,"plus":0,"per_level":1},"chance":{"base":chance,"plus":0,"per_level":1}}}
func periodic_component(effect: String, amount: int, units: int) -> Dictionary: return timed_component(effect,amount,units)
func periodic_rows() -> Array: return core.timed_effects._states.get(core.player_actor,{}).values().filter(func(r: Dictionary): return r.has("periodic"))
func advance_to(timestamp: int) -> bool:
	for i in 600:
		var clock: Dictionary = core.calendar.query()
		if int(clock.timestamp) >= timestamp: return true
		var ms: int = clampi(ceili(float(timestamp-int(clock.timestamp))*1000000.0/float(clock.rate_units)),1,1000)
		var step := tick(ms)
		if not step.ok: observations.time_failure = step; return false
	return false
func install_timed() -> void:
	super.install_timed()
	var root: String = host.controller.mods.root.path_join("Mods/Defenses")
	var package := manifest("defense.fixture")
	package.dependencies = [{"id":"timed.fixture","version":"1.0.0"}]
	package.content = ["spells.json","scenario.json","costs.json","health.json","models.json","actor.json"]
	package.capabilities = ["data.magic-definitions-v1","data.m2-scenario-v1","data.magic-casting-v1","data.magic-health-v1","data.magic-timed-v1","data.npc-archetypes-v1"]
	var extra := [authored("defense-self-hit","self","fire",[component("defense-hit",7)]),authored("defense-npc-fire","projectile","fire",[component("defense-hit",7)])]
	for element in ["fire","cold","poison","shock","magic"]:
		extra.append(authored("defense-full-"+element,"self","magic",[resistance("resist-"+element,100)]))
		extra.append(authored("defense-npc-"+element+"-bolt","projectile",element,[component("defense-hit",7)]))
	extra.append(authored("defense-fire-a","self","magic",[resistance("resist-fire",30)]))
	extra.append(authored("defense-fire-b","self","magic",[resistance("resist-fire",40)]))
	extra.append(authored("defense-low-fire","self","magic",[resistance("resist-fire",1)]))
	extra.append(authored("defense-small-refill","self","magic",[timed_component("shield",3,6)]))
	extra.append(authored("defense-dot","self","fire",[periodic_component("damage-health-over-time",2,3)]))
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/definitions.json")).entries.filter(func(e: Dictionary): return e.id == "lesser-damage-health")[0].value
	definition.variants = ["defense-hit.default"]; definition.targets = Magic.TARGETS
	extra.append({"id":"defense-hit","value":definition})
	write(root.path_join("health.json"),JSON.stringify({"domain":"magic.health","path":"profiles","operation":"add","entries":[{"id":"defense-hit","value":{"schema":"magic-health-v1","kind":"effect","value":{"action":"damage","school":"destruction","recipients":"living-any","save_modifier":-10000},"provenance":{"fixture":"Normal save still rolls; modifier ensures observable retained damage"}}}]}))
	var costs := [{"id":"defense-hit","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"destruction","components":{"magnitude":{"offset":0,"a":0,"b":0}},"fixed":0},"provenance":{"fixture":"Affordable real payment"}}}]
	var models := []
	if stage == "resistance":
		package.content.append("cheap-resistance.json")
		var cheap := []
		for element in ["fire","cold","poison","shock","magic"]:
			cheap.append({"id":"resist-"+element,"value":{"value":{"school":"alteration","components":{"duration":{"offset":0,"a":0,"b":1},"chance":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Affordable maximum-strength resistance; actual minimum cost/payment still applies"}}})
		write(root.path_join("cheap-resistance.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":cheap}))
	if stage in ["review","invalid"]: install_review_defenses(root,package,extra,models,costs)
	if stage == "feedback-mod": preload("res://tests/shield_feedback_cases.gd").install(self,root,package)
	write(root.path_join("models.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":models}))
	write(root.path_join("costs.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"add","entries":costs}))
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":extra}))
	var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for spell: Dictionary in extra:
		if spell.value.kind == "spell": grants.append({"spell":spell.id,"source":"defense-fixture","protected":false})
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	var assigned := ["enemy-shield","enemy-resist-fire"]
	if stage == "resistance":
		var purposes := []
		for element in ["fire","cold","poison","shock","magic"]:
			var id: String = "defense-npc-"+element+"-bolt"; assigned.append(id)
			purposes.append({"id":id,"value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"harm","provenance":{"fixture":"Real assigned elemental attack through the shared enemy caster"}}})
		package.content.append("bolt-purposes.json"); package.capabilities.append("data.npc-spellcasting-v1")
		write(root.path_join("bolt-purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":purposes}))
	write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit","tiers":[],"entries":assigned}}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package))
	host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "defense.fixture" and e.enabled): host.controller.mods.edit("defense.fixture","toggle")
func install_review_defenses(root: String, package: Dictionary, extra: Array, models: Array, costs: Array) -> void:
	var template: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/defense_models.json")).entries[0].value
	var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/defense_spells.json")).entries[0].value
	for spec in [["review-coverage","extend"],["review-independent","independent"],["review-best","strongest"]]:
		var id: String = spec[0]; var p: Dictionary = template.duplicate(true); var d: Dictionary = definition.duplicate(true)
		p.value.stacking = spec[1]; p.value.timing = "calendar-seconds"
		if id == "review-coverage": p.value.shield.coverage = ["physical"]; p.value.shield.refill = "none"; p.value.shield.depletion = "retain"; p.value.shield.priority = -10
		if stage == "invalid" and id == "review-coverage": p.value.shield.coverage = ["everything"]
		d.variants = [id+".default"]; d.label = "Renamed mod ward"
		models.append({"id":id,"value":p}); extra.append({"id":id,"value":d})
		costs.append({"id":id,"value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"alteration","components":{"duration":{"offset":0,"a":0,"b":1},"magnitude":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Affordable data-only custom Shield models"}}})
	for spec in [["coverage","review-coverage",9,60],["independent","review-independent",3,60],["best-weak","review-best",3,60],["best-strong","review-best",7,6]]:
		extra.append(authored("review-"+spec[0]+"-spell","self","magic",[timed_component(spec[1],spec[2],spec[3])]))
	extra.append(authored("review-cap-fill","self","magic",[timed_component("review-independent",1,10000),timed_component("review-independent",1,10000),timed_component("review-independent",1,10000)]))
	extra.append(authored("review-cap-edge","self","magic",[timed_component("review-independent",1,10000),timed_component("review-independent",1,10000)]))
	var resist_model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/defense_models.json")).entries[1].value
	var resist_def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/defense_spells.json")).entries.filter(func(e: Dictionary): return e.id == "resist-fire")[0].value
	resist_model.value.element = "cold"; resist_model.value.stacking = "independent"; resist_def.variants = ["review-ward.default"]; resist_def.label = "Mod ward"
	models.append({"id":"review-ward","value":resist_model}); extra.append({"id":"review-ward","value":resist_def})
	costs.append({"id":"review-ward","value":{"schema":"magic-casting-v1","kind":"effect","value":{"school":"alteration","components":{"duration":{"offset":0,"a":0,"b":1},"chance":{"offset":0,"a":0,"b":1}},"fixed":0},"provenance":{"fixture":"Affordable custom resistance"}}})
	extra.append(authored("review-ward-spell","self","magic",[resistance("review-ward",40)]))
	# A real loose contribution wins over the custom package model.
	write(host.controller.mods.root.path_join("Overrides/defense-element.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"review-ward","value":{"value":resist_model.value.merged({"element":"shock"},true)}}]}))
	package.content.append("purposes.json"); package.capabilities.append("data.npc-spellcasting-v1")
	write(root.path_join("purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[{"id":"review-coverage-spell","value":{"schema":"npc-spellcasting-v1","kind":"spell","purpose":"buff-self","provenance":{"fixture":"Custom identity through actual NPC purpose validation"}}}]}))
func cast_checked(spell: String) -> bool:
	if DisplayServer.get_name() == "headless" or spell not in ["starter-shield","starter-resist-fire"]: return super.cast_checked(spell)
	shell.focus_changed(true)
	refill(); var begun := begin_spell(spell)
	check("actual defense cast begins "+spell,true,begun.ok)
	if not begun.ok: observations[spell] = begun; return false
	check("actual defense windup advances",true,tick(120).ok)
	await frames(2)
	if not captured_hands.has(spell): await shot(spell+"-casting-hands"); captured_hands[spell] = true
	check("defense uses the shared animated HUD hands",3,shell.first_person_visuals.casting_hands.sampled_frame)
	check("actual defense payload releases",true,tick(80).ok); check("actual defense recovery settles",true,tick(100).ok)
	return true
func clear_defenses() -> void:
	var ids: Array = core.timed_effects._states.get(core.player_actor,{}).keys()
	if not ids.is_empty(): selected_remove(ids,"clear-defenses-"+str(core.timed_effects._revision))
func basic_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	if not await cast_checked("starter-shield"): return
	var rows := effect_rows("shield")
	check("real Shield cast creates one pool",1,rows.size())
	if rows.is_empty(): return
	check("captured level creates finite capacity",{"starting":25,"remaining":25},rows[0].shield)
	if DisplayServer.get_name() != "headless":
		await cast_checked("starter-resist-fire")
		shell.vitals_view.refresh(); shell.vitals_view.open_details(); await frames(3); await shot("defense-active-pools"); shell.vitals_view.close_details()
	var before: int = health(); var revision: int = core.timed_effects._revision
	var out: Dictionary = physical.hit(actor,0)
	check("zero damage spends no capacity",revision,core.timed_effects._revision); check("zero damage releases",true,physical.release().ok)
	out = physical.hit(actor,7)
	check("physical damage is fully absorbed",before,health()); check("outcome discloses post-Shield damage",{"absorbed":7,"damage":0,"category":"physical"},out.get("shield",{}))
	check("exact hit redelivery is identical",out,physical.retry()); check("exact hit consumes only once",18,effect_rows("shield")[0].shield.remaining)
	check("current CHAR receipt validates",true,preload("res://scripts/char/vital_records.gd").valid(core.actors._actors[actor].record))
	check("physical result released",true,physical.release().ok)
	out = falling.hit(actor,6,"fall"); check("fall damage uses the same pool",12,effect_rows("shield")[0].shield.remaining); check("fall category disclosed","fall",out.get("shield",{}).get("category")); check("fall result released",true,falling.release().ok)
	await cast_checked("defense-self-hit")
	check("real spell damage reaches central Shield",5,effect_rows("shield")[0].shield.remaining); check("spell fully absorbed before CHAR health",before,health())
	var old_due: int = effect_rows("shield")[0].expires_ms
	await cast_checked("starter-shield")
	check("compatible refill caps at original capacity",{"starting":25,"remaining":25},effect_rows("shield")[0].shield)
	check("compatible Shield recast extends lifetime",old_due+360000,int(effect_rows("shield")[0].expires_ms))
	check("Shield is not a maximum-health modifier",false,core.actors._actors[actor].record.has("magic_modifiers"))
	set_pool(actor,"health",before-1); check("explicit pool spending bypasses Shield",25,effect_rows("shield")[0].shield.remaining)
	out = physical.hit(actor,30); check("partial absorption applies only remainder",before-6,health()); check("depletion removes the source",[],effect_rows("shield")); check("depleted result releases",true,physical.release().ok)
	await cast_checked("starter-shield"); await cast_checked("defense-dot")
	check("actual periodic damage consumes Shield",23,effect_rows("shield")[0].shield.remaining)
	var dot: Dictionary = periodic_rows()[0].duplicate(true)
	check("next periodic damage settles",true,advance_to(int(dot.periodic.next_ms)))
	check("scheduled damage spends the same pool once",21,effect_rows("shield")[0].shield.remaining)
	check("scheduled phase advances despite Shield consumption",int(dot.periodic.sequence)+1,int(periodic_rows()[0].periodic.sequence))
	clear_defenses(); await cast_checked("starter-shield")
	refill(); check("protected spell retry starts",true,begin_spell("defense-self-hit").ok)
	core.health_effects.faults.after_intake = true
	check("protected committed intake can lose acknowledgement",false,tick(200).ok)
	check("lost acknowledgement already spent Shield once",18,effect_rows("shield")[0].shield.remaining)
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	core.gates.release(hold,"casting-test"); hold = 0; shell.retry_magic_timing(); hold = core.gates.acquire("casting-test",scope,["simulation"])
	check("protected spell retry does not spend twice",18,effect_rows("shield")[0].shield.remaining); check("protected spell retry does not reroll",draws,int(core.randomness.snapshot().sources.magic.logical_count))
	check("protected spell retry releases work",true,core.health_effects._pending.is_empty()); check("protected spell recovery settles",true,tick(100).ok)
	clear_defenses(); await cast_checked("starter-shield")
	set_pool(actor,"health",5); prevention.lose = true
	out = physical.hit(actor,40)
	check("lost prevention catalog suspends lethal settlement",false,out.ok)
	check("pending lethal resolution changes no health",5,health()); check("pending lethal resolution spends no Shield",25,effect_rows("shield")[0].shield.remaining)
	check("pending Shield cannot be captured",false,core.timed_effects.capture_ready())
	check("prevention sees resolved incoming damage",15,prevention.last.get("shield",{}).get("damage"))
	check("foreign prevention callback cannot prepare a different Shield category",false,prevention.probes.prepare.ok)
	check("foreign prevention callback cannot commit the Shield plan",false,prevention.probes.commit.ok)
	var original: Dictionary = physical.request.duplicate(true); physical.request.amount += 1
	check("changed lethal retry rejects",false,physical.retry().ok); physical.request = original
	check("changed intent preserves the original Shield plan",25,effect_rows("shield")[0].shield.remaining)
	out = physical.retry(); check("exact lethal retry settles prevention",true,out.ok and out.phase == "prevented")
	check("lethal retry spends Shield once",[],effect_rows("shield")); check("lethal terminal retry is identical",out,physical.retry())
	check("terminal lethal record validates",true,core.actors.lethal.valid(core.actors._actors[actor].record)); check("prevention result releases",true,physical.release().ok)
	check("fulfilled Shield work leaves no plan",{},core.timed_effects.shields._pending)
	await cast_checked("starter-shield"); await cast_checked("starter-resist-fire")
	check("disclosed current defense facts are valid",true,preload("res://scripts/char/vitals_view.gd").groups_valid(core.timed_effects.disclosed_effects(scope,actor)))
	await until_expiry(); check("defenses expire without lingering sources",true,core.timed_effects._states.is_empty())
func resistance_checks() -> void:
	var actor: String = core.player_actor
	await cast_checked("defense-fire-a"); await cast_checked("defense-fire-b")
	check("eligible same-element contributions add",70,core.timed_effects.elemental_chance(actor,"fire")); check("resistance does not leak into another element",0,core.timed_effects.elemental_chance(actor,"cold"))
	for element in ["fire","cold","poison","shock","magic"]: await cast_checked("defense-full-"+element)
	for element in ["fire","cold","poison","shock","magic"]: check("matching contributions clamp "+element,100,core.timed_effects.elemental_chance(actor,element))
	var npc: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	check("real assigned NPC book contains elemental attacks",true,not selection(npc,"defense-npc-fire-bolt").is_empty())
	var ctx: Dictionary = core.casting.world.context(); var origin: Vector3 = ctx.poses[npc].eye
	var aim := {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	for element in ["fire","cold","poison","shock","magic"]:
		var before: int = health(); var count: int = outcomes.size()
		ctx = core.casting.world.context(); origin = ctx.poses[npc].eye
		aim = {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
		check("shared NPC readiness "+element,true,npc_selection(npc,"defense-npc-"+element+"-bolt",aim).ok)
		check("shared NPC actual casting "+element,true,attempt_cast(npc).ok)
		check("elemental projectile release "+element,true,tick(200).ok)
		var draws: int = core.randomness.snapshot().sources.magic.logical_count
		check("elemental projectile impact "+element,true,tick(1000).ok)
		check("one cancellation draw per incoming effect "+element,draws+1,int(core.randomness.snapshot().sources.magic.logical_count))
		check("matching resistance cancels actual damage "+element,before,health()); check("cancellation produces no damage commit "+element,count,outcomes.size())
	check("resisted payloads release processing",{},core.health_effects._pending)
	clear_defenses()
	await cast_checked("defense-low-fire")
	var before: int = health(); var count: int = outcomes.size()
	ctx = core.casting.world.context(); origin = ctx.poses[npc].eye
	aim = {"origin":origin,"direction":(ctx.poses[actor].position-origin).normalized()}
	check("failed cancellation attack prepares",true,npc_selection(npc,"defense-npc-fire-bolt",aim).ok); check("failed cancellation attack starts",true,attempt_cast(npc).ok); check("failed cancellation projectile releases",true,tick(200).ok)
	var draws: int = core.randomness.snapshot().sources.magic.logical_count
	core.health_effects.faults.after_intake = true
	check("failed cancellation reaches real intake before retry",false,tick(1000).ok)
	observations.fallback_impact = {"flights":str(core.casting._flights),"casts":str(core.casting._casts),"pending":str(core.health_effects._pending),"message":shell.message,"origin":str(origin),"target":str(ctx.poses[actor].position)}
	check("failed cancellation proceeds to one save and two magnitude draws",draws+4,int(core.randomness.snapshot().sources.magic.logical_count))
	check("failed cancellation permits actual damage",true,health() < before)
	before = health(); draws = core.randomness.snapshot().sources.magic.logical_count
	check("incoming defense retry settles",true,core.casting.retry_timing().ok)
	check("incoming defense retry preserves health",before,health()); check("incoming defense retry preserves assigned cancellation and save",draws,int(core.randomness.snapshot().sources.magic.logical_count)); check("retried impact has one outcome",count+1,outcomes.size())
	clear_defenses()
func defense_npc_checks() -> void:
	var npc: String = core.enemies.sensory_roster(core.snapshot().session)[0]
	var before: int = core.actors.vital_projection(core.snapshot().session,npc).current.magicka
	for i in 120:
		var step := tick(50)
		if not step.ok: observations.ai_failure = step; break
		if core.timed_effects.elemental_chance(npc,"fire") > 0 and core.timed_effects._states.get(npc,{}).values().any(func(r: Dictionary): return r.model.action == "shield"): break
	check("actual AI chooses Shield",true,ai_starts.any(func(e: Dictionary): return e.spell == "enemy-shield"))
	check("actual AI chooses fire resistance",true,ai_starts.any(func(e: Dictionary): return e.spell == "enemy-resist-fire"))
	check("AI choices produce actual NPC defenses",2,core.timed_effects._states.get(npc,{}).size())
	check("enemy pays through shared casting",true,core.actors.vital_projection(core.snapshot().session,npc).current.magicka < before)
	var starts: int = ai_starts.size()
	for i in 5: check("covered AI interval settles",true,tick(50).ok)
	check("AI avoids refreshing healthy long defenses",starts,ai_starts.size())
	var out := physical.hit(npc,100); check("enemy health damage consumes its Shield",true,out.has("shield")); check("enemy damage result releases",true,physical.release().ok)
	observations.ai_starts = ai_starts.duplicate(true)
func defense_native_checks(reader := false) -> void:
	if not reader:
		check("current visit prepared before native capture",true,core.automap.ensure().ok)
		await cast_checked("starter-shield"); await cast_checked("starter-resist-fire")
		physical.hit(core.player_actor,9); check("native damage result releases",true,physical.release().ok)
		refill() # Reserve magicka for the real damaging cast after load.
		var expected := current_timed_facts()
		check("settled defense native state validates",true,core.timed_effects.persistence.save_validate(expected.effects).ok)
		var bad: Dictionary = expected.effects.duplicate(true); bad.states[core.player_actor].values()[0].shield.remaining = 999
		check("native cannot inflate Shield beyond initial capacity",false,core.timed_effects.persistence.save_validate(bad).ok)
		if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
		var slot := await save_named("Shield and elemental resistance")
		check("actual defense native snapshot commits",true,not slot.is_empty())
		if slot.is_empty(): observations.save_failure = {"message":shell.message,"state":core.snapshot()}; return
		expected["identity"] = slot; write(sandbox.path_join("defense-native-expected.json"),JSON.stringify(preload("res://scripts/save/bounded_json.gd").normalize(expected),"",true,true))
		if shell.save_picker.active(): shell.save_picker.back()
		if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	var expected: Dictionary = preload("res://scripts/save/bounded_json.gd").normalize(JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("defense-native-expected.json"))))
	_native_origin = core.snapshot().session; _pause_native = true
	var count: int = outcomes.size(); await load_slot(expected.identity); expected.erase("identity")
	check("native defense restore is ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.restore_failure = {"state":core.snapshot(),"message":shell.message}; return
	check("native restores exact defense facts without refill",expected,current_timed_facts()); check("native replays no completed cast",count,outcomes.size())
	check("restored pool keeps spent capacity",16,effect_rows("shield")[0].shield.remaining)
	# Reconstruction binds ordinary production services, so exercise its actual
	# shared MAGIC consumer rather than the writer's disposable damage provider.
	var before: int = health()
	check("restored real damaging spell starts",true,begin_spell("defense-self-hit").ok)
	check("restored real damaging spell releases",true,tick(200).ok); check("restored spell recovery settles",true,tick(100).ok)
	check("restored Shield absorbs further spell damage",before,health()); check("restored current pool decrements",9,effect_rows("shield")[0].shield.remaining)
func review_checks() -> void:
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var detached: Dictionary = core.timed_effects.model("review-coverage")
	detached.value.shield.coverage.clear()
	check("model queries detach validated nested policy",["physical"],core.timed_effects.model("review-coverage").value.shield.coverage)
	detached = core.health_effects.model("review-coverage"); detached.value.shield.coverage.clear()
	check("shared executor model query also detaches policy",["physical"],core.health_effects.model("review-coverage").value.shield.coverage)
	await cast_checked("review-coverage-spell")
	var before: int = health()
	await cast_checked("defense-self-hit"); check("mod coverage excludes magical damage",before-7,health()); check("excluded damage spends no custom capacity",9,effect_rows("review-coverage")[0].shield.remaining)
	physical.hit(actor,5); physical.release(); await cast_checked("review-coverage-spell")
	check("mod none-refill preserves spent pool",4,effect_rows("review-coverage")[0].shield.remaining)
	physical.hit(actor,10); physical.release()
	check("mod retain-depletion keeps the timed fact",0,effect_rows("review-coverage")[0].shield.remaining)
	check("retained depleted pool is ineffective",[],core.timed_effects.effective_ids(core.timed_effects._states[actor]))
	check("native retains explicitly empty pool",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)
	var due: int = effect_rows("review-coverage")[0].expires_ms
	check("advance retained pool to warning",true,advance_to(due-1000))
	var intent := selection(actor,"review-coverage-spell")
	check("AI avoids extending an empty non-refilling pool",false,core.health_effects.ai_useful(scope,actor,actor,intent.settings,{"purpose":"buff-self"},intent).useful)
	clear_defenses(); await cast_checked("review-independent-spell"); await cast_checked("review-independent-spell")
	var ids: Array = core.timed_effects._states[actor].keys(); physical.hit(actor,5); physical.release()
	check("independent pools consume in stable creation order",[ids[1]],core.timed_effects._states[actor].keys()); check("remaining independent pool preserves remainder",1,effect_rows("review-independent")[0].shield.remaining)
	clear_defenses(); await cast_checked("review-best-weak-spell"); await cast_checked("review-best-strong-spell")
	physical.hit(actor,5); physical.release()
	var strong: Dictionary = effect_rows("review-best").filter(func(r: Dictionary): return r.power == 7)[0]
	check("strongest starting capacity wins",2,strong.shield.remaining)
	check("suppressed weaker pool is unspent",3,effect_rows("review-best").filter(func(r: Dictionary): return r.power == 3)[0].shield.remaining)
	check("strongest source expires chronologically",true,advance_to(int(strong.expires_ms)))
	physical.hit(actor,3); physical.release(); check("weaker source resumes after expiry",[],effect_rows("review-best"))
	await cast_checked("review-ward-spell"); await cast_checked("review-ward-spell")
	check("loose resistance element reaches actual custom execution",80,core.timed_effects.elemental_chance(actor,"shock")); check("package element is replaced",0,core.timed_effects.elemental_chance(actor,"cold"))
	check("resolved custom winner preserves provenance","@loose",core.magic.definitions.query("magic.timed","profiles","review-ward").record.winner.provider)
	check("native custom identity and strength validate",true,core.timed_effects.persistence.save_validate(core.timed_effects.persistence.capture_state()).ok)
	clear_defenses()
	for i in 42:
		if not await cast_checked("review-cap-fill"): return
	await cast_checked("review-cap-edge")
	check("real casts fill bounded current source domain",128,core.timed_effects._states[actor].size())
	intent = selection(actor,"review-cap-fill")
	check("AI does not cast a new pool into full source domain",false,core.health_effects.ai_useful(scope,actor,actor,intent.settings,{"purpose":"buff-self"},intent).useful)
	var state: Dictionary = core.timed_effects.persistence.capture_state(); var draws: Dictionary = core.randomness.snapshot(); var builds: int = host.controller.providers.magic_data.builds
	var started_usec := Time.get_ticks_usec()
	for i in 1000:
		core.timed_effects.model("review-independent"); core.timed_effects.elemental_chance(actor,"shock")
	observations.point_queries = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-started_usec,"contributions":128,"composition":"Complete adapters and current classic catalog; actual independent cast sources"}
	check("defense reads rebuild no catalog",builds,host.controller.providers.magic_data.builds); check("defense reads draw no RNG",draws,core.randomness.snapshot()); check("defense reads change no current source",state,core.timed_effects.persistence.capture_state())
	clear_defenses()
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_timed()
	host.controller.select_folder(input.classic_source)
	check("complete current defense content validates",stage != "invalid",host.controller.prepared_content.ok)
	if stage == "invalid":
		observations.publication_failure = host.controller.prepared_content
		check("unsupported custom Shield coverage rejects explicitly",true,str(host.controller.prepared_content).contains("Complete supported Shield"))
		check("invalid candidate publishes no partial magic catalog",true,host.controller.providers.magic_data._index.is_empty())
		return result()
	if not host.controller.prepared_content.ok: observations.publication_failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("save" if stage in ["native","native-reader"] else "run"); host.render(); shell.synchronize_startup()
	physical.core = weakref(core); physical.caller = "defense-physical"; falling.core = weakref(core); falling.caller = "defense-fall"
	prevention.core = weakref(core)
	core.provider = DefenseEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.provider.physical = physical; core.provider.falling = falling; core.provider.prevention = prevention
	core.health_effects.applied.connect(observe); core.health_effects.resolved.connect(resolved); core.casting.started.connect(started)
	core.state_changed.connect(entry_state); core.state_changed.connect(hold_native)
	if stage == "native-reader": await defense_native_checks(true)
	else:
		start_scenario(); await wait_entry(); await frames(3)
		check("normal PH enters with isolated defense encounter",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.entry_failure = {"state":core.snapshot(),"message":shell.message,"reason":observations.get("entry_reason","")}; return result()
		hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
		match stage:
			"basic": await basic_checks()
			"feedback","feedback-mod": await preload("res://tests/shield_feedback_cases.gd").new().run(self)
			"resistance": await resistance_checks()
			"npc": await defense_npc_checks()
			"native": await defense_native_checks()
			"review": await review_checks()
	observations.outcomes = outcomes.duplicate(true); observations.resolutions = resolutions.duplicate(true)
	if hold != 0: core.gates.release(hold,"casting-test"); hold = 0
	if core.snapshot().ready: await return_title()
	check("scope retirement releases all Shield plans",{},core.timed_effects.shields._pending)
	return result()
